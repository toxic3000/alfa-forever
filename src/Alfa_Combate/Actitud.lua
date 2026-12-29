-- Alfa - Combate: cambiar de actitud cuando se gana algo (1.9.7, punto 5). toxic3000 / La Jauría. GPL-3.0.
--
-- Lo que pide otra actitud nunca salía en la rotación: el juego contesta «no se puede» y ya. Aquí, solo para guerreros y
-- solo por tres motivos que sí se pueden saber:
--   corta     tu objetivo lanza algo que se puede cortar y en tu actitud no tienes con qué: rabiosa, luego Zurrar;
--   huye      tu objetivo estuvo a tu alcance y se alejó (P.SeAleja): rabiosa, luego Interceptar;
--   defensa   te pegan tres o más y en tu actitud ya no queda defensa lista: batalla, luego Represalias; o defensiva, luego
--             Muro de escudo, si llevas escudo.
-- Abrumar no: fuera de su actitud el juego no dice si el enemigo esquivó. Las formas del druida tampoco: cambiar cuesta maná
-- y llegas sin ira, y no hay forma de saber si alcanza.
-- El ícono grande es la actitud; la habilidad va al lado. Nada cambia solo: son dos teclas tuyas.
-- La ira: al cambiar pierdes lo que pase de un tope. Se cuenta con lo seguro: 3 por punto de Maestría táctica (la tabla del
-- juego dice 15 con sus cinco puntos) y, si alguna vez se vio cuánto te quedó de verdad (dos cambios o más), eso. Si no
-- alcanza para la habilidad, o la ira llega en secreto y la habilidad cuesta, no sale.
-- Cada cosa se pregunta en el momento; si el juego no contesta (actitud, alcance, recarga, amenaza), no sale y ya.
-- La misma sugerencia dura Ac.VISTA s como mucho y descansa Ac.DESCANSO.
--
--   Ac.Sugerir(primera) -> { id, nombre, par, motivo = "actitud", valor = ira que pierdes } | nil
--   Ac.Forma() -> 1 batalla, 2 defensiva, 3 rabiosa | nil     Ac.Guarda() -> ira que te queda seguro, ¿se sabe?
--   Ac.Antes(id) -> el nombre de la actitud, si ahora se sugiere cambiar para usar `id` (Corte.lua)

local ADDON, M = ...
local N, K, L = M.N, M.K, M.L
local Ac = {}
M.Actitud = Ac

local type, ipairs, rawget, min, max, floor = type, ipairs, rawget, math.min, math.max, math.floor

Ac.VISTA, Ac.DESCANSO = 4, 10
Ac.TRAS_CAMBIO = 3      -- s sin sugerir otra tras cambiar (menos para cortar)
Ac.ALCANZA_CORTE = 1    -- s que le deben quedar al hechizo para llegar a cortarlo
local MAESTRIA, POR_PUNTO, PUNTOS = 12295, 3, 5
local HECHIZO = { 2457, 71, 2458 }
local DE_FORMA = { [17] = 1, [18] = 2, [19] = 3 }
local REPRESALIAS, INTIMIDADOR = 20230, 5246
-- ira: lo que cuesta en este cliente, si el juego no lo dice
local CANDIDATAS = {
	{ clave = "corta", id = 6552, forma = 3, ira = 10, alcance = true },
	{ clave = "huye", id = 20252, forma = 3, ira = 10, alcance = true },
	{ clave = "defensa", id = REPRESALIAS, forma = 1, ira = 0 },
	{ clave = "defensa", id = 871, forma = 2, ira = 0, escudo = true },
}

local function P() return M.Prioridad end

function Ac.Forma()
	local CA = rawget(_G, "C_ActionBar")
	local n = N.LeerNumero(M.Llamar(type(CA) == "table" and CA.GetBonusBarOffset or rawget(_G, "GetBonusBarOffset")))
	if n and HECHIZO[n] then return n end
	n = N.LeerNumero(M.Llamar(rawget(_G, "GetShapeshiftFormID")))
	return n and DE_FORMA[n] or nil
end

---------------------------------------------------------------------------
-- La ira que te queda
---------------------------------------------------------------------------
local function puntosMaestria()
	local B = rawget(_G, "AlfaBuilds")
	local r = type(B) == "table" and N.LeerNumero(M.Llamar(B.RangoTalento, MAESTRIA)) or nil
	return r and max(0, min(PUNTOS, r)) or nil
end

function Ac.Guarda()
	local puntos = puntosMaestria()
	local g = M.Defensas.Datos().guarda
	local visto = type(g) == "table" and g.p == (puntos or 0) and (N.LeerNumero(g.n) or 0) >= 2 and N.LeerNumero(g.v) or nil
	return max((puntos or 0) * POR_PUNTO, visto or 0), puntos ~= nil or visto ~= nil
end

local function ira() return N.LeerNumero(M.Llamar(UnitPower, "player", 1)) end

-- Lo que de verdad te quedó tras un cambio (el menor que se haya visto: nunca promete de más).
function Ac.Vio(antes, quedo)
	if not (antes and quedo) or quedo >= antes - 1 then return end
	local a, puntos = M.Defensas.Datos(), puntosMaestria() or 0
	local g = a.guarda
	if type(g) ~= "table" or g.p ~= puntos then g = { p = puntos, n = 0 } a.guarda = g end
	g.v, g.n = min(N.LeerNumero(g.v) or quedo, quedo), (N.LeerNumero(g.n) or 0) + 1
end

local iraVista, iraEn, cambioEn, formaVista
N.Evento("UPDATE_SHAPESHIFT_FORM", function()
	if M.Clase() ~= "WARRIOR" then return end
	local ahora, forma = GetTime(), Ac.Forma()
	if forma == formaVista then return end
	formaVista, cambioEn = forma, ahora
	if not (iraVista and iraEn and ahora - iraEn < 0.5) then return end
	local antes, luego = iraVista, ira()
	N.Despues(0.1, function()
		local r = ira()
		if r and luego then K.Llamar(Ac.Vio, antes, min(r, luego)) end
	end)
end)

---------------------------------------------------------------------------
-- La sugerencia
---------------------------------------------------------------------------
local conocidas -- { { c, id, nombre, actitud = { id, nombre } }, ... }
local desde, claveVista, descansa = nil, nil, {}
local sale = { par = {} }
local ultimaEn = -1

function Ac.Olvidar() conocidas = nil end

local function preparar()
	conocidas = {}
	if M.Clase() ~= "WARRIOR" then return end
	for _, c in ipairs(CANDIDATAS) do
		local sid, nombre = P().Resolver(c.id)
		local act = HECHIZO[c.forma]
		if sid and M.Conoce(act) then
			conocidas[#conocidas + 1] = { c = c, id = sid, nombre = nombre, act = act, actNombre = M.NombreHechizo(act), clave = c.clave .. c.forma }
		end
	end
end

local function costo(x)
	local lista = M.Llamar(C_Spell and C_Spell.GetSpellPowerCost, x.id)
	local uno = not M.Secreto(lista) and type(lista) == "table" and M.Legible(lista[1]) or nil
	return type(uno) == "table" and N.LeerNumero(uno.cost) or x.c.ira
end

local MOTIVO = {}
function MOTIVO.corta(x, ahora)
	local Co = M.Corte
	local l = Co and Co.Lanza("target")
	if not l or not l.seguro or (l.fin and l.fin - ahora < Ac.ALCANZA_CORTE) then return false end
	local mio = Co.Habilidad()
	return not (mio and M.Legible(M.Llamar(C_Spell and C_Spell.IsSpellUsable, mio)) == true)
end
function MOTIVO.huye(x, ahora) return P().SeAleja(ahora) and not P().Hace(INTIMIDADOR, 10) end
function MOTIVO.defensa(x)
	if (P().Encima() or 0) < 3 or M.Defensas.EsTanque() then return false end
	return not (P().Hace(REPRESALIAS, 15) or P().Hace(871, 15) or P().Hace(INTIMIDADOR, 8))
end

local function vale(x, forma, ahora, tengo, primera)
	local c = x.c
	if c.forma == forma or (descansa[x.clave] or 0) > ahora then return false end
	if c.clave ~= "corta" and cambioEn and ahora - cambioEn < Ac.TRAS_CAMBIO then return false end
	-- Lo que ya puedes hacer sin cambiar va primero: cortar o defenderte.
	if primera and primera.grupo <= 1 and (primera.motivo == "corta" or (primera.defensa and c.clave ~= "corta")) then return false end
	if not MOTIVO[c.clave](x, ahora) then return false end
	if P().Falta(x.id, x.nombre) > 0 or P().Falta(x.act, x.actNombre) > 0 then return false end
	if c.alcance and M.Legible(M.Llamar(C_Spell and C_Spell.IsSpellInRange, x.id, "target")) ~= true then return false end
	if c.escudo and M.Defensas.Escudo() ~= true then return false end
	local cuesta = costo(x)
	if cuesta > 0 and (not tengo or min(tengo, (Ac.Guarda())) < cuesta) then return false end
	return true
end

function Ac.Sugerir(primera)
	if not conocidas then preparar() end
	if #conocidas == 0 then return nil end
	local ahora = GetTime()
	if not M.EnCombate() then claveVista = nil return nil end
	local forma = Ac.Forma()
	if not forma then return nil end
	if formaVista == nil then formaVista = forma end
	local tengo = ira()
	iraVista, iraEn = tengo, ahora
	for _, x in ipairs(conocidas) do
		if vale(x, forma, ahora, tengo, primera) then
			if claveVista ~= x.clave or ahora - ultimaEn > 1 then claveVista, desde = x.clave, ahora end
			ultimaEn = ahora
			if ahora - desde > Ac.VISTA then
				descansa[x.clave], claveVista = ahora + Ac.DESCANSO, nil
			else
				local p = sale.par
				p.id, p.nombre, p.grupo, p.orden, p.resta, p.motivo = x.id, x.nombre, 1, 0, 0, x.c.clave
				sale.id, sale.nombre, sale.grupo, sale.motivo = x.act, x.actNombre, 1, "actitud"
				local guarda, seSabe = Ac.Guarda()
				sale.valor = tengo and seSabe and floor(max(0, tengo - guarda)) or 0 -- (sin saber tus talentos, no se dice número)
				return sale
			end
		end
	end
	return nil
end

function Ac.Antes(id)
	if claveVista and GetTime() - ultimaEn < 0.6 and sale.par.id == id then return sale.nombre end
	return nil
end

N.Evento("PLAYER_REGEN_DISABLED", function()
	descansa, claveVista = {}, nil
	P().NuevaPelea()
end)
