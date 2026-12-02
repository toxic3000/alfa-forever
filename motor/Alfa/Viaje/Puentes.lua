-- Alfa - Viaje: el destino de la flecha, también en TomTom y en el punto del juego (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- Escrito desde cero para la 1.5.0 (el motor de antes lo hacía y se fue con él). Tres
-- ajustes de la flecha que el jugador ya tenía:
--   nav.tomtom (sí de fábrica)  con TomTom cargado, el destino de Alfa se copia como un
--                               punto de TomTom (no se guarda entre sesiones). Al cambiar
--                               o quitar el destino, Alfa quita SU punto; los puntos que
--                               puso el jugador nunca se tocan.
--   nav.useTomTomArrow          con TomTom cargado (y la copia prendida): la flecha de
--                               TomTom guía y la de Alfa se aparta mientras caminas
--                               derecho al destino. En un viaje con tramos (otro
--                               continente, barcos, vuelos), la tarjeta del viaje y la
--                               placa de llegada siguen siendo de Alfa.
--   nav.blizzardWaypoint        el punto del propio juego (C_Map.SetUserWaypoint), solo en
--                               mapas que lo aceptan; se quita solo si sigue siendo el de Alfa.
-- Se usa la API pública de TomTom (AddWaypoint, RemoveWaypoint, SetCrazyArrow), cada
-- llamada en pcall: sin TomTom, o si TomTom cambia, Alfa sigue igual. Nada se rehace
-- si el destino no cambió; en combate se espera a que termine.
--
--   N.Viaje.Puentes() -> { tomtom = uid | nil, juego = bool, apartada = bool }   (lo de ahora)

local V, B = AlfaViaje, AlfaBase
local P = V._p

local type, pcall, rawget, tonumber = type, pcall, rawget, tonumber

local Pu = {}
P.Puentes = Pu

local mio            -- el punto de TomTom que puso Alfa (lo que devolvió AddWaypoint)
local enJuego        -- el punto del juego que puso Alfa: { mapa, x, y }
local puesto = false -- el destino que ya se copió (false: ninguno todavía)
local pendiente = false

local function tomtom()
	local t = rawget(_G, "TomTom")
	if type(t) == "table" and type(t.AddWaypoint) == "function" then return t end
	return nil
end

local function enCombate() return P.EnCombate and P.EnCombate() or false end

-- El destino en coordenadas del mapa del juego (0-1). -> mapa, x, y | nil
local function enMapaDelJuego(t)
	local mapa = tonumber(t and t.map)
	if not mapa then return nil end
	local Cl = P.Cl()
	local c, wx, wy = V.MundoDestino()
	if c and Cl and Cl.MundoAMapa then
		local ok, x, y = pcall(Cl.MundoAMapa, c, wx, wy, mapa)
		if ok and type(x) == "number" and type(y) == "number" and x >= 0 and x <= 100 and y >= 0 and y <= 100 then
			return mapa, x / 100, y / 100
		end
	end
	-- (un punto en las coordenadas del juego ya viene así)
	if t.f ~= "e" and tonumber(t.x) and tonumber(t.y) then return mapa, t.x / 100, t.y / 100 end
	return nil
end

---------------------------------------------------------------------------
-- TomTom
---------------------------------------------------------------------------
local function quitarTomTom()
	if not mio then return end
	local t = tomtom()
	if t and type(t.RemoveWaypoint) == "function" then pcall(t.RemoveWaypoint, t, mio) end
	mio = nil
end

local function ponerTomTom(t)
	local tt = tomtom()
	if not (tt and B.Ajuste("nav.tomtom")) then return end
	local mapa, x, y = enMapaDelJuego(t)
	if not mapa then return end
	local ok, uid = pcall(tt.AddWaypoint, tt, mapa, x, y, {
		title = type(t.label) == "string" and t.label or nil,
		persistent = false, minimap = true, world = true, from = "Alfa",
	})
	if ok and uid then
		mio = uid
		if B.Ajuste("nav.useTomTomArrow") and type(tt.SetCrazyArrow) == "function" then
			pcall(tt.SetCrazyArrow, tt, uid, V.RADIO or 10, t.label)
		end
	end
end

---------------------------------------------------------------------------
-- El punto del juego (el de clic en el mapa del juego)
---------------------------------------------------------------------------
local function quitarJuego()
	if not enJuego then return end
	local M = rawget(_G, "C_Map")
	-- (solo si el punto del juego sigue siendo el de Alfa: uno que puso el jugador después se queda)
	if M and M.GetUserWaypoint and M.ClearUserWaypoint then
		local ok, p = pcall(M.GetUserWaypoint)
		local pos = ok and type(p) == "table" and p.position
		local px, py
		if type(pos) == "table" then
			if type(pos.GetXY) == "function" then px, py = pos:GetXY() else px, py = pos.x, pos.y end
		end
		if ok and type(p) == "table" and p.uiMapID == enJuego[1] and type(px) == "number" and type(py) == "number"
			and math.abs(px - enJuego[2]) < 1e-4 and math.abs(py - enJuego[3]) < 1e-4 then
			pcall(M.ClearUserWaypoint) -- trampa: ok (del juego)
		end
	end
	enJuego = nil
end

local function ponerJuego(t)
	if not B.Ajuste("nav.blizzardWaypoint") then return end
	local M = rawget(_G, "C_Map")
	if not (M and M.SetUserWaypoint) then return end
	local mapa, x, y = enMapaDelJuego(t)
	if not mapa then return end
	if M.CanSetUserWaypointOnMap then
		local ok, si = pcall(M.CanSetUserWaypointOnMap, mapa)
		if not (ok and si == true) then return end
	end
	local U = rawget(_G, "UiMapPoint")
	local punto
	if type(U) == "table" and type(U.CreateFromCoordinates) == "function" then
		local ok, p = pcall(U.CreateFromCoordinates, mapa, x, y)
		punto = ok and p or nil
	end
	if not punto then
		local cv = rawget(_G, "CreateVector2D")
		local v = type(cv) == "function" and cv(x, y) or { x = x, y = y }
		punto = { uiMapID = mapa, position = v }
	end
	if pcall(M.SetUserWaypoint, punto) then
		enJuego = { mapa, x, y }
		local ST = rawget(_G, "C_SuperTrack")
		if type(ST) == "table" and type(ST.SetSuperTrackedUserWaypoint) == "function" then pcall(ST.SetSuperTrackedUserWaypoint, true) end
	end
end

---------------------------------------------------------------------------
-- Al día con el destino de la flecha
---------------------------------------------------------------------------
function Pu.AlDia(forzar)
	local t = V.DestinoActual()
	if t == puesto and not forzar then return end
	if enCombate() then pendiente = true return end
	pendiente = false
	puesto = t
	quitarTomTom()
	quitarJuego()
	if t then
		ponerTomTom(t)
		ponerJuego(t)
	end
end

-- (Viaje.lua lo llama cada vez que cambia el destino)
-- (1.5.1: forzar = el mismo destino se movió: V.Mover)
P.AlCambiarDestino = function(forzar) Pu.AlDia(forzar) end

if B.Evento then
	B.Evento("PLAYER_REGEN_ENABLED", function() if pendiente then Pu.AlDia(true) end end)
	-- (al salir del juego: los puntos de Alfa no se quedan en TomTom)
	B.Evento("PLAYER_LOGOUT", function() quitarTomTom() end)
end
if B.Escuchar then
	B.Escuchar("SETTING_CHANGED", function(ruta)
		if ruta == "nav.tomtom" or ruta == "nav.useTomTomArrow" or ruta == "nav.blizzardWaypoint" or ruta == "" or ruta == "nav" then
			Pu.AlDia(true)
		end
	end)
end

-- La flecha de Alfa se aparta (Nav/Arrow.lua lo pregunta en cada muestra) mientras la de
-- TomTom guía: caminando derecho a un destino que TomTom tiene. Un viaje con tramos, no.
local Ar = V.Flecha and V.Flecha()
if type(Ar) == "table" then
	Ar.Apartada = function(conRuta)
		return mio ~= nil and not conRuta and B.Ajuste("nav.useTomTomArrow") == true and B.Ajuste("nav.tomtom") == true and tomtom() ~= nil
	end
end

function V.Puentes()
	return { tomtom = mio, juego = enJuego ~= nil, apartada = Ar and Ar.Apartada and Ar.Apartada(false) or false }
end
