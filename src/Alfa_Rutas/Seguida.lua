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
--
-- 1.7.7 (mejora 2): la historia sigue sola. Al entregar la que seguías, Alfa se acuerda de las que abre
-- (Cadenas.Siguientes) unos minutos (Se.CADENA_SEG): si tomas una, la flecha la sigue sola, sin abrirte el recuadro
-- ni cerrar tus ventanas (Se.Seguir con { solo = true }: nunca N.EmpezarRuta fuera de un clic tuyo). Mientras no la
-- tomas, el recuadro dice cuál sigue en una línea (Se.Cadena). Alfa nunca toma una misión por ti.
--   Se.Seguir(qid, p, op)   op.solo: solo la flecha y el recuadro cambian (no se abre ni se cierra nada)
--   Se.Cadena() -> { de, siguientes = { qid, ... } } | nil   lo que abre la que entregaste, mientras dura

local ADDON, M = ...
local L, N = M.L, M.N
local Se = {}
M.Seguida = Se

local type, ipairs, tonumber, pcall = type, ipairs, tonumber, pcall
local format = string.format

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
-- 1.7.9 (4): lo que llama al motor de guías va protegido (N.Intentar anota la falla): la bandera `poniendo`
-- se apaga siempre; antes, un error en medio la dejaba prendida y la misión ya no se soltaba ni cambiaba hasta /reload.
-- (luego, 1.9.1: nadie espera de un clic: la flecha, en el cuadro que sigue)
local function quitar(luego)
	local d = datos()
	if not d or poniendo then return false end
	poniendo = true
	M.GuiaP.flechaLuego = luego
	local Gu = M.Guia
	local ok = N.Intentar("rutas.seguida.quitar", function()
		local a = Gu.Actual()
		local arriba = a ~= nil and a.id == ID
		olvidar()
		local i = pestana(ID)
		if i then Gu.CerrarPestana(i, true) end
		if arriba or not Gu.Actual() then
			local k = d.antes and pestana(d.antes)
			if k then Gu.ElegirPestana(k) end
		end
	end)
	if not ok then olvidar() end
	poniendo = false
	M.GuiaP.flechaLuego = nil
	if M.GuiaP.Flecha then
		if luego then N.Despues(0, function() M.GuiaP.Flecha() end) else M.GuiaP.Flecha() end
	end
	-- (en «Tu ruta», lo que cambió mientras tanto: entregas, misiones nuevas)
	if d.antes == M.Guias.IdEspecial("hacer") and M.Hacer.Revisar then N.Despues(0.5, M.Hacer.Revisar) end
	return true
end

function Se.Dejar() return quitar() end

function Se.Seguir(qid, p, op)
	qid = tonumber(qid)
	local Cp, Gu = CP(), M.Guia
	if not (qid and Cp and Cp.EnMision and Cp.EnMision(qid)) then return false, "noEsta" end
	local a = Gu.Actual()
	local antes = Se.Antes(a and a.id)
	poniendo = true
	-- 1.7.9 (4): protegido; la bandera se apaga pase lo que pase (ver quitar()).
	local ok, i, motivo = N.Intentar("rutas.seguida", function()
		M.Guias.Olvidar(ID)
		if Gu.MisionOmitida(qid) then Gu.OmitirMision(qid, false) end
		local def = M.Guias.Def(ID, M.TituloMision(qid), pasos(qid, p), { zone = p and p.map or nil })
		if M.Guias.Instalar(def) then
			-- (1.7.7, mejora 2: con op.solo, Guias.Abrir no llama a M.Empezar —no abre el recuadro ni cierra tus ventanas—)
			-- (1.7.9, 27: nunca lo llama: lo de abajo pide M.Empezar({ mision = true }), que respeta el recuadro cerrado)
			return M.Guias.Abrir(ID, { solo = true })
		end
	end)
	poniendo = false
	if not ok then i, motivo = nil, "error" end
	if not i then
		if not pestana(ID) then olvidar() end
		return false, motivo
	end
	M.Personaje().seguida = { mision = qid, antes = antes }
	M.Hacer.SoltarDestino() -- (la flecha, de la misión: lo que habías puesto a mano se suelta)
	if M.GuiaP.Flecha then M.GuiaP.Flecha() end
	if not (type(op) == "table" and op.solo) then M.Empezar({ mision = true }) end
	return true
end

---------------------------------------------------------------------------
-- Cuándo se acaba
---------------------------------------------------------------------------

-- Entregada, o fuera de tu registro: al siguiente cuadro (el motor aún está contando).
local revisar
revisar = function()
	local d = datos()
	if not d then return end
	if CP().EnMision(d.mision) then return end
	-- 1.9.1 (15): 53 ms en el juego al entregarla: el paquete de tu guía (11), armar sus pasos, cambiar de guía y pintar,
	-- todo en un cuadro. Ahora el paquete y sus pasos van en uno (si no estaban), y volver a ella en el que sigue.
	local P = M.GuiaP
	local id = d.antes
	if type(id) == "string" and P.guias and not (P.guias[id] and P.guias[id].pasos) and not P.EnCombate() then
		N.Intentar("rutas.seguida.traer", function()
			if P.Cargar(id) then N.Despues(0, function() P.Pasos(id) N.Despues(0, revisar) end) else quitar(true) end
		end)
		return
	end
	quitar(true)
end
local function luego(_, qid)
	local d = datos()
	if d and tonumber(qid) == d.mision then
		if N.AbrirEntrada then N.AbrirEntrada(1) end -- (1.9.1, 15: el recuadro y el mapa se repintan en otros cuadros)
		N.Despues(0.05, revisar)
	end
end
N.Evento("QUEST_REMOVED", luego)

-- 1.7.7 (mejora 2): lo que abre la que entregaste (solo en memoria: unos minutos).
-- 1.7.9 (37): se tomó 0 veces en 4 días: solo era una línea del recuadro por 120 s y Toxic juega con el recuadro
-- cerrado. Ahora dura hasta que cambias de zona o 10 min (Se.CADENA_SEG) y, con el recuadro cerrado, va en un aviso
-- que se va al tomarla. Se cuentan las ofrecidas y las tomadas (N.Uso, «recuadro»), y aparte las entregas de una
-- misión de Forever de la que Alfa no sabe qué abre (cadenaSinDatos).
-- 1.7.9 (30): sin historia, la más cercana de tu registro (Se.Cercana, Se.CERCANA_SEG): una línea en el recuadro o un
-- aviso corto con «Seguirla». Nada se toma solo: seguirla es tu clic. Nunca en la pelea ni si queda al otro lado del mar.
--   Se.Cercana() -> { de, qid, seg } | nil      Se.SeguirCercana()   (tu clic)
Se.CADENA_SEG = 600
Se.CERCANA_SEG = 90
local cadena -- { de = qid, siguientes = { qid, ... }, hasta = segundos, aviso }
local cercana -- { de, qid, seg, hasta, aviso }
local function ahora() return GetTime and GetTime() or 0 end
local function contar(clave) if M.Rastreador and M.Rastreador.Uso then M.Rastreador.Uso(clave) end end
local function repintar() if M.Rastreador and M.Rastreador.Luego then M.Rastreador.Luego() end end
local function recuadroVisible() return AlfaRuta and AlfaRuta.RecuadroVisible and AlfaRuta.RecuadroVisible() or false end
local function cerrarAviso(x) if x and type(x.aviso) == "table" and x.aviso.Cerrar then N.Intentar("rutas.seguida", x.aviso.Cerrar, x.aviso, x.turno) end end
local function soltarCadena() cerrarAviso(cadena) cadena = nil end
local function soltarCercana() cerrarAviso(cercana) cercana = nil end
function Se.Cadena()
	if cadena and ahora() > cadena.hasta then soltarCadena() end
	return cadena
end
function Se.Cercana()
	local va = Se.Actual()
	if cercana and (ahora() > cercana.hasta or not CP().EnMision(cercana.qid) or (va and va ~= cercana.de)) then soltarCercana() end
	return cercana
end
if N.SirveSi then
	N.SirveSi("rutas.cadena", function() return Se.Cadena() ~= nil end)
	N.SirveSi("rutas.cercana", function() return Se.Cercana() ~= nil end)
end
local function enPelea() return InCombatLockdown and InCombatLockdown() and true or false end

-- (un aviso guardado: el marco se reutiliza, Cerrar(turno) solo cierra el suyo)
local function guardarAviso(x, a)
	if type(a) == "table" then x.aviso, x.turno = a, a.turno end
end

local function ofrecerCadena()
	local c = Se.Cadena()
	if not c then return end
	contar("cadenaOfrecida")
	if recuadroVisible() then repintar() return end
	local q = c.siguientes[1]
	local a = M.Aviso(format(L["La historia sigue: %s"], M.Citar(M.TituloMision(q))), L["Tómala y la flecha la sigue sola."], {
		icono = "ic-huella", lya = false, sirve = "rutas.cadena", dato = c.de, clave = "rutas.cadena" })
	guardarAviso(c, a)
end

function Se.SeguirCercana()
	local c = Se.Cercana()
	if not c then return false end
	local q = c.qid
	soltarCercana()
	contar("cercanaTomada")
	local ok = AlfaRuta and AlfaRuta.LlevameMision and AlfaRuta.LlevameMision(q)
	repintar()
	return ok and true or false
end

local function ofrecerCercana(de)
	local va = Se.Actual()
	if enPelea() or (va and va ~= de) or Se.Cadena() then return end -- (la entregada aún puede estar soltándose)
	local Ir = M.IrMision
	local l = Ir and Ir.Cercanas and Ir.Cercanas({ sin = de, mismoContinente = true, porDistancia = true, tope = 1 }) or {}
	local x = l[1]
	if not x then return end
	cercana = { de = de, qid = x.qid, seg = x.seg, hasta = ahora() + Se.CERCANA_SEG }
	contar("cercanaOfrecida")
	if recuadroVisible() then repintar() return end
	local a = M.Aviso(Se.TextoCercana(cercana), nil, {
		icono = "ic-flecha", lya = false, sirve = "rutas.cercana", dato = x.qid, clave = "rutas.cercana", duracion = 12,
		accion = { texto = L["Seguirla"], alClic = function() Se.SeguirCercana() end } })
	guardarAviso(cercana, a)
end
-- «La más cercana: X (a 2 min)»
function Se.TextoCercana(c)
	c = c or Se.Cercana()
	if not c then return nil end
	return format(L["La más cercana: %s (a %s)"], M.Citar(M.TituloMision(c.qid)), N.Duracion(math.max(60, tonumber(c.seg) or 0), true))
end

N.Evento("QUEST_TURNED_IN", function(ev, qid)
	local d = datos()
	qid = tonumber(qid)
	if d and qid == d.mision then
		local Ch = M.Cadenas
		local sig = Ch and Ch.Siguientes and Ch.Siguientes(qid) or {}
		soltarCadena()
		soltarCercana()
		cadena = #sig > 0 and { de = qid, siguientes = sig, hasta = ahora() + Se.CADENA_SEG } or nil
		if cadena then
			N.Despues(0.2, ofrecerCadena)
		else
			if qid >= 30000 then contar("cadenaSinDatos") end -- (de Forever: Alfa no sabe qué abre)
			-- (al segundo: la entregada ya salió del registro y volviste a tu guía)
			N.Despues(1, function() ofrecerCercana(qid) end)
		end
		N.Despues(Se.CADENA_SEG + 1, function() if Se.Cadena() == nil then repintar() end end)
		N.Despues(Se.CERCANA_SEG + 1, function() if Se.Cercana() == nil then repintar() end end)
	end
	luego(ev, qid)
end)
-- Cambiaste de zona: lo que abrió la que entregaste ya no se ofrece (ni la más cercana de allá).
N.Evento("ZONE_CHANGED_NEW_AREA", function()
	if cadena or cercana then soltarCadena() soltarCercana() repintar() end
end)
-- La tomaste: la flecha la sigue (si no sigues otra cosa elegida por ti en ese rato).
N.Evento("QUEST_ACCEPTED", function(_, a, b)
	local c = Se.Cadena()
	if not c then return end
	local qid = tonumber(b) or tonumber(a) -- (el juego da (índice, misión) o solo la misión)
	for _, q in ipairs(c.siguientes) do
		if q == qid or q == tonumber(a) then
			soltarCadena()
			contar("cadenaTomada")
			N.Despues(0.1, function()
				if datos() then return end -- (ya elegiste otra en estos segundos)
				local ok = Se.Seguir(q, nil, { solo = true })
				if ok then contar("cadenaSola") end
				repintar()
			end)
			return
		end
	end
end)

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
-- 1.7.9 (5): con una entrada lenta (las de Toxic tardan hasta 10 s) el registro de misiones puede no haber llegado a
-- los 5 s: «no estás en la misión» soltaba la que seguías. Se espera a que el registro traiga misiones (o a que la
-- que sigues ya esté), revisando cada segundo, con tope de Se.ESPERA_REGISTRO s; con el registro vacío nunca se suelta.
Se.ESPERA_REGISTRO = 60
local function registroListo()
	local d = datos()
	local Cp = CP()
	if not (d and Cp) then return true end
	if Cp.EnMision and Cp.EnMision(d.mision) then return true end
	local l = Cp.MisionesDelDiario and Cp.MisionesDelDiario()
	return type(l) == "table" and #l > 0
end
Se.RegistroListo = registroListo
local function alEntrar(desde)
	local t = GetTime and GetTime() or 0
	if not registroListo() then
		if t - desde < Se.ESPERA_REGISTRO then N.Despues(1, function() alEntrar(desde) end)
		else otra() end -- (sin registro: lo de la guía sí se revisa; la misión no se suelta)
		return
	end
	revisar()
	otra()
	if not datos() and pestana(ID) then M.Guia.CerrarPestana(pestana(ID), true) end
end
N.AlConectar(function()
	local desde = GetTime and GetTime() or 0
	N.Despues(5, function() alEntrar(desde) end)
end)

AlfaRuta = type(rawget(_G, "AlfaRuta")) == "table" and rawget(_G, "AlfaRuta") or {}
AlfaRuta.MisionSeguida = Se.Actual
