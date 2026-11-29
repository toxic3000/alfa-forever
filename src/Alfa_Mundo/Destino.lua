-- Alfa - Mundo: a dónde vas, en el mapa del juego y el minimapa (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- Tres capas de N.Pines con los nombres de siempre (Marcas.lua las pinta también
-- en el mapa de Alfa):
--   nav.target  el destino de la flecha (N.Viaje.DestinoActual), en el color de
--               la flecha, con brillo; en el minimapa, si queda lejos, pegado a
--               la orilla (capa con borde).
--   nav.route   dónde cambia el viaje de modo (maestro de vuelo, muelle, portal,
--               elevador): un punto por tramo que falta, de N.Viaje.Tramos.
--   nav.spots   los otros lugares del objetivo (t.spots), chicos; clic = buscar
--               ahí después (N.Viaje.OtroPunto).
-- Interruptores: nav.worldPins (mapa del juego) y nav.minimapPins (minimapa).
--
-- Mientras el motor siga cargado, él pinta lo suyo en el mapa del juego: estas
-- capas se publican igual (para el mapa de Alfa) pero sin superficie del juego,
-- así nada sale dos veces. Sin el motor, salen en las dos.
--
--   Ds.Actualizar()   Ds.HayMotor() -> bool

local _, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)

local type, ipairs, tonumber, pcall = type, ipairs, tonumber, pcall
local format = string.format

local Ds = {}
M.Destino = Ds

local DESTINO, RUTA, LUGARES = "nav.target", "nav.route", "nav.spots"
-- Cada tramo que termina en un paso con su glifo; los demás, la parada.
local GLIFO = { lift = "map:elevator", portal = "map:portal", boat = "map:stop", zeppelin = "map:stop", tram = "map:stop" }

function Ds.HayMotor()
	local B = rawget(_G, "AlfaBase")
	local f = type(B) == "table" and B.MotorTiene
	return type(f) == "function" and f("Nav") and true or false
end

local function viaje() return N.Viaje end

local function colorFlecha(alfa)
	local K = N.Kit
	if K and type(K.Color) == "function" then
		local ok, r, g, b = pcall(K.Color, "arrow")
		if ok and type(r) == "number" then return { r, g, b, alfa or 1 } end
	end
	return { 0.9, 0.73, 0.4, alfa or 1 }
end

-- Las superficies del juego: las de los ajustes, ninguna mientras pinta el motor.
local function superficies()
	if Ds.HayMotor() then return false, false end
	return N.Ajuste("nav.worldPins") ~= false, N.Ajuste("nav.minimapPins") ~= false
end

local function globoDestino(tip)
	local V = viaje()
	local t = V and V.DestinoActual and V.DestinoActual()
	if not t then return end
	tip:SetText(t.label or L["Destino"])
	local d = V.DistanciaDestino and V.DistanciaDestino()
	if d and V.Distancia then tip:AddLine(V.Distancia(d), 1, 1, 1) end
end

local function ponerDestino(t, mundo, mini)
	if not (t and tonumber(t.map) and tonumber(t.x) and tonumber(t.y)) then
		N.Pines.Limpiar(DESTINO)
		return
	end
	N.Pines.Capa(DESTINO, {
		{ map = t.map, x = t.x, y = t.y, f = t.f, color = colorFlecha(), glow = true, icon = "map:target",
			tooltip = globoDestino, priority = 100, label = t.label },
	}, { mundo = mundo, minimapa = mini, borde = true, escala = 1.4 })
end

local function ponerLugares(t, mundo)
	local spots = t and t.spots
	if type(spots) ~= "table" or #spots < 2 then
		N.Pines.Limpiar(LUGARES)
		return
	end
	local c = colorFlecha()
	local pines, n, nombre = {}, #spots, t.label
	for i, s in ipairs(spots) do
		if i ~= t.spot and tonumber(s.x) and tonumber(s.y) then
			local otro = s.alt and true or false
			pines[#pines + 1] = {
				map = t.map, x = s.x, y = s.y, f = t.f, color = { c[1], c[2], c[3], otro and 0.5 or 0.8 },
				icon = "map:pin-small", medal = false, size = otro and 7 or 9, priority = otro and 15 or 20,
				tooltip = function(tip)
					tip:SetText(nombre or "")
					tip:AddLine(format(L["Lugar %d de %d"], i, n), 0.7, 0.7, 0.7)
					if otro then tip:AddLine(L["También aparece aquí"], 0.7, 0.7, 0.7) end
					tip:AddLine(L["Clic para buscar aquí después"], 0.7, 0.7, 0.7)
				end,
				onClick = function(boton)
					local V = viaje()
					if boton == "LeftButton" and V and V.OtroPunto then V.OtroPunto(i) end
				end,
			}
		end
	end
	N.Pines.Capa(LUGARES, pines, { mundo = mundo, minimapa = false })
end

local function ponerRuta(mundo)
	local V = viaje()
	local tramos, ci
	if V and V.Tramos then tramos, ci = V.Tramos() end
	if type(tramos) ~= "table" or #tramos < 2 then
		N.Pines.Limpiar(RUTA)
		return
	end
	ci = tonumber(ci) or 1
	local c = colorFlecha()
	local pines = {}
	for i = ci, #tramos - 1 do
		local hasta, sig = tramos[i].to, tramos[i + 1]
		if type(hasta) == "table" and tonumber(hasta.c) and tonumber(hasta.wx) and tonumber(hasta.wy) then
			local glifo = GLIFO[sig.kind] or GLIFO[tramos[i].kind]
			local paso = format(L["Ruta del viaje, paso %d de %d"], i, #tramos)
			local etiqueta, lugar = sig.label, hasta.name
			pines[#pines + 1] = {
				c = hasta.c, wx = hasta.wx, wy = hasta.wy, color = c, priority = 50,
				icon = glifo or "map:stop", size = not glifo and 15 or nil, label = etiqueta, step = i,
				tooltip = function(tip)
					tip:SetText(etiqueta or lugar or "")
					if etiqueta and lugar then tip:AddLine(lugar, 1, 1, 1) end
					tip:AddLine(paso, 0.7, 0.7, 0.7)
				end,
			}
		end
	end
	if #pines == 0 then N.Pines.Limpiar(RUTA) return end
	N.Pines.Capa(RUTA, pines, { mundo = mundo, minimapa = false, escala = 0.9 })
end

-- Lo de la última vez (no se rehace una capa igual).
local ultimo = {}
function Ds.Actualizar(forzar)
	if not N.Pines then return end
	local V = viaje()
	local t = V and V.DestinoActual and V.DestinoActual() or nil
	local tramos, ci
	if V and V.Tramos then tramos, ci = V.Tramos() end
	local mundo, mini = superficies()
	local u = ultimo
	if not forzar and u.t == t and u.x == (t and t.x) and u.y == (t and t.y) and u.tramos == tramos and u.ci == ci
		and u.mundo == mundo and u.mini == mini and u.spot == (t and t.spot) then
		return
	end
	u.t, u.x, u.y, u.tramos, u.ci, u.mundo, u.mini, u.spot = t, t and t.x, t and t.y, tramos, ci, mundo, mini, t and t.spot
	ponerDestino(t, mundo, mini)
	ponerLugares(t, mundo)
	ponerRuta(mundo)
end

local function pronto() Ds.Actualizar(false) end
N.Escuchar("WAYPOINT_CHANGED", pronto)
N.Escuchar("ALFA_VIAJE_RUTA", pronto)
N.Escuchar("NAV_TRIP", pronto)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == "nav.worldPins" or ruta == "nav.minimapPins" or ruta == "nav.arrowColor" or ruta == "nav" or ruta == "" then
		Ds.Actualizar(true)
	end
end)
if N.Kit and N.Kit.AlCambiarEstilo then N.Kit.AlCambiarEstilo(function() Ds.Actualizar(true) end) end
N.AlConectar(function() Ds.Actualizar(true) end)
