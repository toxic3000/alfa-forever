-- Alfa - Comodidades: el recordatorio de equitación (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- Al llegar al nivel 40 sin saber montar (o al 60 sin la equitación de
-- oficial), una sola vez por escalón y personaje, un aviso: dónde está tu
-- instructor de equitación, cuánto cuesta (10 % menos si eres Honorable con
-- tu ciudad) y «Llévame». Brujo y paladín de la Alianza: su primera montura
-- sale de una misión de su clase, así que el aviso lo dice (sin pedir oro).
-- Mismo ajuste de siempre (qol.ridingReminder) y las mismas marcas por
-- personaje (AlfaCharDB.flags.ridingReminder40/60, ridingArrow40/60).
--
-- El instructor sale de los datos de Alfa (AlfaDatos.Instructores(1): los que
-- enseñan a montar), el de tu lado más cerca de ti; si los datos no están, el
-- aviso sale sin «Llévame». Avisa RIDING_DUE(aviso) y, mientras no te alcance
-- el oro, RIDING_MONEY al cambiar tu dinero (como antes).
--
--   AlfaComodidades.Montar() -> { escalon, costo, sabe, entrenador = { npc, c, wx, wy, mapa, x, y } | nil, clase }
--   AlfaComodidades.CostoMontar(escalon, faccion) -> cobre

local ADDON, M = ...
local N, L = M.N, M.L
local K = N.Kit

local type, pairs, ipairs, tonumber, rawget, pcall = type, pairs, ipairs, tonumber, rawget, pcall
local floor, sqrt = math.floor, math.sqrt

local Mt = {}
M.Montar = Mt

local EQUITACION = 762            -- la línea de oficio de Equitación
local COSTO = { 1000000, 10000000 } -- 100 o y 1000 o
local HONORABLE = 6 -- (la reacción del juego: 6 = Honorable)
-- La facción de la ciudad de cada raza (la que da el descuento).
local CIUDAD = { Orc = 76, Troll = 530, Tauren = 81, Scourge = 68, Human = 72, NightElf = 69, Dwarf = 47, Gnome = 54 }
local CIUDAD_CIELO = { Alliance = 2779, Horde = 2778 }
-- La última misión de la montura de clase (si ya está hecha, al instructor como todos).
local DE_CLASE = { WARLOCK = 4490, PALADIN = 4486 }

local function Ca() return M.Calidad end
local function Cl() return N.Cliente or {} end
local function llamar(f, ...)
	if type(f) ~= "function" then return nil end
	local ok, a, b, c = pcall(f, ...)
	if ok then return a, b, c end
	return nil
end

local function marcas()
	local s = rawget(_G, "AlfaCharDB")
	if type(s) ~= "table" then
		s = {}
		AlfaCharDB = s
	end
	if type(s.flags) ~= "table" then s.flags = {} end
	return s.flags
end

function Mt.Escalon(nivel)
	nivel = N.LeerNumero(nivel, 0) -- (un nivel secreto: tonumber lo deja secreto)
	if nivel >= 60 then return 2 end
	if nivel >= 40 then return 1 end
	return nil
end

function Mt.Sabe(escalon)
	local rango, tope = llamar(Cl().RangoOficio, EQUITACION)
	rango, tope = N.LeerNumero(rango, 0), N.LeerNumero(tope, 0)
	if escalon == 2 then return tope >= 150 or rango >= 150 end
	return rango > 0
end

local function faccionCiudad(info)
	if type(info) ~= "table" then return nil end
	if info.race == "Skyborne" then return CIUDAD_CIELO[info.faction or ""] end
	return CIUDAD[info.race or ""]
end

function Mt.Costo(escalon, faccion)
	local base = COSTO[escalon] or COSTO[1]
	local rep = faccion and N.LeerNumero((llamar(Cl().Reputacion, faccion)))
	if rep and rep >= HONORABLE then return floor(base * 0.9 + 0.5) end
	return base
end

local function claseQueda(info, escalon)
	if escalon ~= 1 or type(info) ~= "table" then return nil end
	local q = DE_CLASE[info.class or ""]
	if not q then return nil end
	if info.class == "PALADIN" and info.faction ~= "Alliance" then return nil end
	if llamar(Cl().MisionHecha, q) then return nil end
	return info.class
end

-- El instructor de equitación de tu lado más cerca (de los datos de Alfa).
function Mt.Entrenador(info)
	local AD = rawget(_G, "AlfaDatos")
	if not (type(AD) == "table" and AD.Instructores and AD.Listo and AD.Listo()) then return nil end
	local lado = type(info) == "table" and (info.faction == "Alliance" and "A" or info.faction == "Horde" and "H") or nil
	local c, x, y = llamar(Cl().PosicionJugador)
	local mejor, dm
	for _, npc in ipairs(llamar(AD.Instructores, 1) or {}) do
		local i = AD.Info and AD.Info(npc)
		if not (lado and i and i.lado and i.lado ~= lado) then
			for _, p in ipairs(AD.Mundo and AD.Mundo(npc) or {}) do
				local d
				if c and p.c == c and x and y then d = sqrt((p.wx - x) ^ 2 + (p.wy - y) ^ 2) else d = 1e9 end
				if not dm or d < dm then mejor, dm = { npc = npc, c = p.c, wx = p.wx, wy = p.wy }, d end
			end
		end
	end
	if mejor and AD.EnMapa then mejor.mapa, mejor.x, mejor.y = AD.EnMapa(mejor.c, mejor.wx, mejor.wy) end
	return mejor
end

function Mt.Estado()
	local info = llamar(Cl().Jugador) or {}
	local esc = Mt.Escalon(info.level or (UnitLevel and UnitLevel("player")))
	if not esc then return nil end
	local clase = claseQueda(info, esc)
	local fac = faccionCiudad(info)
	-- (1.9.4: lo que de verdad cobra, si Alfa ya lo leyó en el maestro: Alfa_Rutas/Dia40.lua)
	local R = rawget(_G, "AlfaRuta")
	local real = esc == 1 and type(R) == "table" and llamar(R.CostoEquitacion) or nil
	return {
		escalon = esc, sabe = Mt.Sabe(esc), clase = clase, faccion = fac,
		costo = clase and 0 or real or Mt.Costo(esc, fac), entrenador = Mt.Entrenador(info),
	}
end

---------------------------------------------------------------------------
-- El aviso
---------------------------------------------------------------------------
local AVISO = { "ridingReminder40", "ridingReminder60" }
local FLECHA = { "ridingArrow40", "ridingArrow60" }
local esperandoOro = {}

local function dinero() return N.LeerNumero((llamar(Cl().Dinero))) or N.LeerNumero(GetMoney and GetMoney()) or 0 end

local function oyeOro()
	local hay = next(esperandoOro) ~= nil
	if hay then N.Evento("PLAYER_MONEY", Mt.AlOro) else N.QuitarEvento("PLAYER_MONEY", Mt.AlOro) end
end

function Mt.Resuelto(esc)
	marcas()[FLECHA[esc] or ""] = true
	esperandoOro[esc] = nil
	oyeOro()
end

function Mt.AlOro()
	for esc in pairs(esperandoOro) do
		if marcas()[FLECHA[esc]] or Mt.Sabe(esc) then esperandoOro[esc] = nil end
	end
	oyeOro()
	if next(esperandoOro) then N.Emitir("RIDING_MONEY") end
end

local function llevar(e, esc)
	Mt.Resuelto(esc)
	local V = N.Viaje
	if not (e and e.mapa and V and V.Destino) then return end
	local nombre = rawget(_G, "AlfaDatos") and AlfaDatos.Nombre and AlfaDatos.Nombre("pnj", e.npc)
	V.Destino(e.mapa, e.x, e.y, nombre or L["Tu instructor de equitación"])
end

local function avisar(t)
	local titulo = t.escalon == 2 and L["Ya puedes aprender equitación de oficial"] or L["Ya puedes aprender a montar"]
	local texto
	if t.clase then
		texto = L["Tu primera montura viene de una misión de tu clase. Pregúntale a tu instructor de clase."]
	else
		local oro = N.Dinero and N.Dinero(t.costo) or (GetCoinTextureString and GetCoinTextureString(t.costo)) or tostring(t.costo)
		texto = (L["Cuesta %s con tu instructor de equitación."]):format(oro)
		if dinero() < t.costo then texto = texto .. " " .. L["Todavía no te alcanza el oro."] end
	end
	local o = { titulo = titulo, texto = texto, icono = "ic-lobo", origen = "comodidades", importante = true }
	if t.entrenador and t.entrenador.mapa then
		o.accion = { texto = L["Llévame"], alClic = function() llevar(t.entrenador, t.escalon) end }
	else
		o.donde = L["Tu instructor de equitación"] -- 1.8.3 (48): lo importante dice qué hacer o dónde verlo
	end
	if K and K.Aviso then K.Aviso(o) else N.Imprimir(titulo .. ": " .. texto) end
end

function Mt.Revisar(nivel)
	local C = Ca()
	if not (C and C.Activa("ridingReminder")) then return end
	local esc = Mt.Escalon(nivel or (UnitLevel and UnitLevel("player")))
	if not esc then return end
	local f = marcas()
	if f[FLECHA[esc]] or Mt.Sabe(esc) then
		esperandoOro[esc] = nil
		oyeOro()
		return
	end
	local t = Mt.Estado()
	if not t then return end
	if not f[AVISO[esc]] then
		f[AVISO[esc]] = true
		local e = t.entrenador
		N.Emitir("RIDING_DUE", { tier = esc, cost = t.costo, classKind = t.clase, factionID = t.faccion,
			trainer = e and { npc = e.npc, map = e.mapa, x = e.x, y = e.y } or nil })
		avisar(t)
	end
	if not t.clase and not esperandoOro[esc] then
		esperandoOro[esc] = true
		oyeOro()
	end
end

local function revisarLuego(nivel)
	local F = N.FueraDeCombate
	if F then F("comodidades.montar", function() M.Seguro(Mt.Revisar, nivel) end)
	else M.Seguro(Mt.Revisar, nivel) end
end

N.Evento("PLAYER_LEVEL_UP", function(_, nivel) revisarLuego(N.LeerNumero(nivel)) end)
N.AlConectar(function()
	-- Un poco después de entrar: los datos y el oficio ya están.
	N.Una("comodidades.montarEntrar", 8, function() revisarLuego() end)
end)

---------------------------------------------------------------------------
-- Para los demás
---------------------------------------------------------------------------
AlfaComodidades.Montar = function() return Mt.Estado() end
AlfaComodidades.CostoMontar = function(esc, fac) return Mt.Costo(tonumber(esc) or 1, fac) end
