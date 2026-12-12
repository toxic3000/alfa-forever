-- Alfa - Rutas: la misión que eliges es la que sigues (1.7.1). toxic3000 / La Jauría. GPL-3.0.
--
-- Elegir una misión (su renglón en Misiones, «Alfa: llévame» en el registro, «La misión más cerca», una ficha de la
-- Enciclopedia) movía solo la flecha: el recuadro seguía con tu guía, y al terminarla nadie decía «ahora entrégala».
-- Ahora la misión es lo que sigues: una guía especial («mision», Guias.lua) de dos pasos, lo que pide y su entrega. El
-- recuadro, la flecha, el mapa y /reload son los de siempre. Al entregarla (o si la abandonas o dejas de seguirla),
-- vuelves a la guía o la ruta que llevabas, donde iba.
--
-- Es de paso: hay una a la vez, elegir otra la cambia, abrir una guía la quita, y no ocupa lugar entre tus guías
-- (AlfaGuia.SIN_CUPO): elegir una misión nunca te cierra nada.
--
--   Se.Seguir(qid, p) -> true | false, motivo    p: su lugar (IrMision.lua), por si los datos no lo traen
--   Se.Actual() -> qid | nil                     la que sigues
--   Se.Antes(id) -> id                           la guía de abajo, si `id` es la de la misión elegida (Hacer, Recoger)
--   Se.Dejar()                                   deja de seguirla (sigue en tu registro)

local ADDON, M = ...
local L, N = M.L, M.N
local Se = {}
M.Seguida = Se

local type, ipairs, tonumber = type, ipairs, tonumber

local ID = M.Guias.IdEspecial("mision")
M.Guia.SIN_CUPO[ID] = true

local function CP() return N.Cliente end

-- { mision = qid, antes = la guía que llevabas | nil } | nil (por personaje)
local function datos()
	local d = M.Personaje().seguida
	return type(d) == "table" and tonumber(d.mision) and d or nil
end

local function pestana(id)
	for i, t in ipairs((M.Guia.Pestanas())) do if t.id == id then return i end end
	return nil
end

function Se.Actual()
	local d = datos()
	return d and d.mision or nil
end

function Se.Antes(id)
	if id ~= ID then return id end
	local d = datos()
	return d and d.antes or nil
end

-- Quien la da o la recibe, si es uno solo: con su nombre (y si son varios, el motor elige al más cercano).
local function quien(g, refs)
	local r = type(refs) == "table" and #refs == 1 and tonumber(refs[1]) or nil
	if r and r > 0 then g.npc = r elseif r then g.object = -r end
	return g
end

-- Lo que pide y su entrega. El lugar lo elige el motor cada vez que mira (lo más cerca de lo que falta); el que trae
-- IrMision (p) solo entra si el motor no sabe ninguno.
local function pasos(qid, p)
	local AD = rawget(_G, "AlfaDatos")
	local m = type(AD) == "table" and AD.Mision and AD.Mision(qid) or nil
	local lista = CP().ListaParaEntregar(qid)
	local hacer = { t = "complete", quest = qid, cerca = true }
	local entregar = quien({ t = "turnin", quest = qid }, m and m.fin)
	local ahora = lista and entregar or hacer
	if p and p.map and not M.GuiaP.Lugar(M.Guias.AMeta(ahora), M.GuiaP.Aqui()) then
		ahora.map, ahora.x, ahora.y, ahora.f, ahora.z = p.map, p.x, p.y, p.f, p.z
	end
	return { { goals = { hacer } }, { goals = { entregar } } }
end

local poniendo = false

local function olvidar()
	M.Personaje().seguida = nil
	local esp = M.Personaje().especiales
	if type(esp) == "table" then esp.mision = nil end
end

-- Fuera: su pestaña se cierra y, si era la de arriba, vuelves a la que llevabas.
local function quitar()
	local d = datos()
	if not d or poniendo then return false end
	poniendo = true
	local Gu = M.Guia
	local a = Gu.Actual()
	local arriba = a ~= nil and a.id == ID
	olvidar()
	local i = pestana(ID)
	if i then Gu.CerrarPestana(i, true) end
	if arriba or not Gu.Actual() then
		local k = d.antes and pestana(d.antes)
		if k then Gu.ElegirPestana(k) end
	end
	poniendo = false
	if M.GuiaP.Flecha then M.GuiaP.Flecha() end
	-- (en «Tu ruta», lo que cambió mientras tanto: entregas, misiones nuevas)
	if d.antes == M.Guias.IdEspecial("hacer") and M.Hacer.Revisar then N.Despues(0.5, M.Hacer.Revisar) end
	return true
end

function Se.Dejar() return quitar() end

function Se.Seguir(qid, p)
	qid = tonumber(qid)
	local Cp, Gu = CP(), M.Guia
	if not (qid and Cp and Cp.EnMision and Cp.EnMision(qid)) then return false, "noEsta" end
	local a = Gu.Actual()
	local antes = Se.Antes(a and a.id)
	poniendo = true
	M.Guias.Olvidar(ID)
	if Gu.MisionOmitida(qid) then Gu.OmitirMision(qid, false) end
	local def = M.Guias.Def(ID, M.TituloMision(qid), pasos(qid, p), { zone = p and p.map or nil })
	local i, motivo
	if M.Guias.Instalar(def) then i, motivo = M.Guias.Abrir(ID) end
	poniendo = false
	if not i then
		if not pestana(ID) then olvidar() end
		return false, motivo
	end
	M.Personaje().seguida = { mision = qid, antes = antes }
	M.Hacer.SoltarDestino() -- (la flecha, de la misión: lo que habías puesto a mano se suelta)
	if M.GuiaP.Flecha then M.GuiaP.Flecha() end
	M.Empezar()
	return true
end

---------------------------------------------------------------------------
-- Cuándo se acaba
---------------------------------------------------------------------------

-- Entregada, o fuera de tu registro: al siguiente cuadro (el motor aún está contando).
local function revisar()
	local d = datos()
	if not d then return end
	if not CP().EnMision(d.mision) then quitar() end
end
local function luego(_, qid)
	local d = datos()
	if d and tonumber(qid) == d.mision then N.Despues(0.05, revisar) end
end
N.Evento("QUEST_TURNED_IN", luego)
N.Evento("QUEST_REMOVED", luego)

-- Abriste otra guía, o cerraste su pestaña: lo que sigues es eso.
local function otra()
	if poniendo or not (datos() and N.Conectado()) then return end
	N.Despues(0.05, function()
		if poniendo or not datos() then return end
		local a = M.Guia.Actual()
		if not (a and a.id == ID) then quitar() end
	end)
end
N.Escuchar("ALFA_GUIA", otra)
N.Escuchar("ALFA_GUIA_PESTANAS", otra)

-- Al entrar: la entregaste desde otro lado, o su guía ya no está.
N.AlConectar(function()
	N.Despues(5, function()
		revisar()
		otra()
		if not datos() and pestana(ID) then M.Guia.CerrarPestana(pestana(ID), true) end
	end)
end)

AlfaRuta = type(rawget(_G, "AlfaRuta")) == "table" and rawget(_G, "AlfaRuta") or {}
AlfaRuta.MisionSeguida = Se.Actual
