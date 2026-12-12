-- Alfa - Mundo: vuelos, muelles y posadas en el mapa del juego (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- Tres capas de N.Pines con los nombres de siempre, de la red de viaje de Alfa
-- (N.Viaje.LugaresDeViaje: los de tu facción y los neutrales):
--   maps.taxi   los maestros de vuelo: verdes los que conoces, ámbar con «?» los
--               que te faltan; el cuadro dice a dónde vuela cada uno y cuánto dura
--               (lo que mediste o lo que estima Alfa). Clic: la flecha te lleva.
--   maps.docks  las dos puntas de cada barco, zepelín y tranvía: a dónde va,
--               cuánto dura el viaje y cada cuánto sale.
--   maps.inns   los posaderos; el de tu piedra de hogar más grande, en verde, con aro.
-- Interruptores: maps.taxiPins, maps.dockPins, maps.innPins (en el mapa del
-- juego); maps.travelMinimap también en el minimapa. El mapa de Alfa las lee por
-- nombre (Marcas.lua) con sus propios interruptores.
--
-- Se arman al entrar (cuando la red ya está cargada), al aprender un vuelo, al
-- cambiar de posada y al cambiar sus ajustes; nunca por cuadro. Mientras el
-- motor pinte las suyas (Maps/TravelPins), estas se publican solo para el mapa
-- de Alfa.
--
--   Pv.Armar(lugares, op) -> taxi, docks, inns   (puro: para el banco)
--   Pv.Refrescar()          Pv.HayMotor() -> bool

local _, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)

local type, ipairs, pairs, pcall, tonumber, format, floor = type, ipairs, pairs, pcall, tonumber, string.format, math.floor
local lower = string.lower

local Pv = {}
M.PinesViaje = Pv

local CAPAS = {
	{ nombre = "maps.taxi", ajuste = "maps.taxiPins" },
	{ nombre = "maps.docks", ajuste = "maps.dockPins" },
	{ nombre = "maps.inns", ajuste = "maps.innPins" },
}
local TIPO = {
	barco = { texto = L["Barco a %s"], color = "routeBoat", icono = "map:boat" },
	zepelin = { texto = L["Zepelín a %s"], color = "routeZeppelin", icono = "map:zeppelin" },
	tranvia = { texto = L["Tranvía a %s"], color = "routeTram", icono = "map:tram" },
}

function Pv.HayMotor()
	local B = rawget(_G, "AlfaBase")
	local f = type(B) == "table" and B.MotorTiene
	return type(f) == "function" and f("Maps") and true or false
end

local function rgb(nombre)
	local K = N.Kit
	if K and K.Color then
		local ok, r, g, b = pcall(K.Color, nombre)
		if ok and type(r) == "number" then return r, g, b end
	end
	return 1, 1, 1
end
local function color(nombre, a)
	local r, g, b = rgb(nombre)
	return { r, g, b, a or 1 }
end

local function tiempo(seg)
	seg = floor((tonumber(seg) or 0) + 0.5)
	if seg >= 60 then return format("%d:%02d", floor(seg / 60), seg % 60) end
	return format("0:%02d", seg)
end

local function zona(p)
	-- (1.5.5: el nombre de la parada si la red lo sabe: aprendido en el muelle o su área del juego)
	local n = type(p) == "table" and p.name
	if type(n) == "string" and n ~= "" then return n end
	local E = M.Entradas
	local z = E and E.ZonaEn and p and E.ZonaEn(p.c, p.wx, p.wy) or nil
	return type(z) == "string" and z ~= "" and z or L["otro lado"]
end

local function nombreVuelo(V, id, p)
	local n = V and V.Nodo and V.Nodo(id)
	local nombre = n and (n.name or n.nombre)
	if type(nombre) == "string" and nombre ~= "" then return nombre end
	return zona(p)
end

local function tipVuelo(V, nodo, porId)
	return function(tip)
		tip:SetText(nombreVuelo(V, nodo.id, nodo), rgb("text"))
		tip:AddLine(nodo.conocido and L["Maestro de vuelo, ya lo conoces"] or L["Maestro de vuelo, aún no lo descubres"],
			rgb(nodo.conocido and "success" or "warning"))
		if nodo.faccion == 3 then tip:AddLine(L["Neutral"], rgb("textDim")) end
		local primero = true
		for _, otro in ipairs(nodo.destinos or {}) do
			local dest = porId[otro]
			local seg, medido
			if V.TiempoVuelo then seg, medido = V.TiempoVuelo(nodo.id, otro) end
			if dest and seg then
				if primero then
					tip:AddLine(" ")
					tip:AddLine(L["Vuelos desde aquí"], rgb("textDim"))
					primero = false
				end
				local nombre = nombreVuelo(V, dest.id, dest)
				if not dest.conocido then nombre = nombre .. " " .. L["(sin descubrir)"] end
				local r, g, b = rgb(dest.conocido and "text" or "textMuted")
				local dr, dg, db = rgb("textDim")
				tip:AddDoubleLine(nombre, (medido and "" or "~") .. tiempo(seg), r, g, b, dr, dg, db)
			end
		end
	end
end

local function tipMuelle(t, aqui, alla)
	return function(tip)
		local k = TIPO[t.tipo] or TIPO.barco
		-- 1.5.4: una nave de varias paradas dice también a dónde sigue (Costasur › Auberdine).
		local hacia = zona(alla)
		if t.sigue and alla == t.b then hacia = hacia .. " › " .. zona(t.sigue) end
		tip:SetText(format(k.texto, hacia), rgb("text"))
		tip:AddLine(format(L["Desde %s"], zona(aqui)), rgb("textDim"))
		local dr, dg, db = rgb("textDim")
		if tonumber(t.viaje) and t.viaje > 0 then tip:AddDoubleLine(L["Duración del viaje"], tiempo(t.viaje), dr, dg, db, dr, dg, db) end
		if tonumber(t.periodo) and t.periodo > 0 then
			tip:AddDoubleLine(L["Sale más o menos cada"], tiempo(t.periodo), dr, dg, db, dr, dg, db)
		end
		-- 1.5.6 (L5): cuándo sale de aquí, al pasar el ratón (la cuenta de N.Viaje.Horarios,
		-- la misma de los avisos y del pin con cuenta atrás de Rutas), sin rehacer la capa.
		local V = N.Viaje
		local X = V and type(V.Horarios) == "function" and V.Horarios() or nil
		local kind = (t.tipo == "zepelin" and "zeppelin") or (t.tipo == "tranvia" and "tram") or "boat"
		local lado = aqui == t.b and "b" or "a"
		local ok, texto = false, nil
		if X and type(X.Caption) == "function" then ok, texto = pcall(X.Caption, kind, t.id, nil, lado) end
		if ok and type(texto) == "string" and texto ~= "" then tip:AddLine(texto, rgb("success")) end
	end
end

local function tipPosada(p, tuya)
	return function(tip)
		tip:SetText(zona(p), rgb("text"))
		tip:AddLine(L["Posada"], rgb("textDim"))
		if tuya then tip:AddLine(L["Tu piedra de hogar está aquí"], rgb("success")) end
	end
end

local function irA(p, nombre)
	return function(boton)
		if boton ~= "LeftButton" then return end
		local V = N.Viaje
		-- (V.Nodo pasa el maestro de vuelo a su mapa con el juego: GetMapPosFromWorldPos)
		local nodo = V and V.Nodo and V.Nodo(p.id)
		if nodo and nodo.map and nodo.x and nodo.y and V.Destino then V.Destino(nodo.map, nodo.x, nodo.y, nombre) end
	end
end

-- o = { V = N.Viaje, posada = { c, wx, wy } | nil } -> taxi, docks, inns
function Pv.Armar(lugares, o)
	o = o or {}
	local V = o.V or N.Viaje
	local taxi, docks, inns = {}, {}, {}
	if type(lugares) ~= "table" then return taxi, docks, inns end
	local porId = {}
	for _, n in ipairs(lugares.vuelos or {}) do porId[n.id] = n end
	local verde, ambar = color("success"), color("warning")
	for _, n in ipairs(lugares.vuelos or {}) do
		local nombre = nombreVuelo(V, n.id, n)
		taxi[#taxi + 1] = {
			c = n.c, wx = n.wx, wy = n.wy, icon = "map:flightmaster", size = 15, minimapSize = 14,
			color = n.conocido and verde or ambar, badge = not n.conocido and "?" or nil,
			priority = n.conocido and 2 or 3, nodeID = n.id, known = n.conocido,
			tooltip = tipVuelo(V, n, porId), onClick = irA(n, nombre),
		}
	end
	for _, t in ipairs(lugares.transportes or {}) do
		local k = TIPO[t.tipo] or TIPO.barco
		local col = color(k.color)
		docks[#docks + 1] = { c = t.a.c, wx = t.a.wx, wy = t.a.wy, icon = k.icono, size = 16, color = col, priority = 1,
			transport = t.id, tooltip = tipMuelle(t, t.a, t.b) }
		-- (1.5.4: de una ronda, un pin por muelle: el lado b es el a del par que sigue)
		if not t.ronda then
			docks[#docks + 1] = { c = t.b.c, wx = t.b.wx, wy = t.b.wy, icon = k.icono, size = 16, color = col, priority = 1,
				transport = t.id, tooltip = tipMuelle(t, t.b, t.a) }
		end
	end
	local hogar = o.posada
	for _, p in ipairs(lugares.posadas or {}) do
		local tuya = false
		if type(hogar) == "table" and hogar.c == p.c then
			local dx, dy = (hogar.wx or 0) - p.wx, (hogar.wy or 0) - p.wy
			tuya = dx * dx + dy * dy < 40 * 40
		end
		inns[#inns + 1] = { c = p.c, wx = p.wx, wy = p.wy, icon = "map:inn", size = tuya and 16 or 12,
			color = color(tuya and "success" or "npc"), ring = tuya and color("success") or nil, bound = tuya,
			priority = tuya and 2 or 0, tooltip = tipPosada(p, tuya) }
	end
	return taxi, docks, inns
end

function Pv.Refrescar()
	local V, Pn = N.Viaje, N.Pines
	if not (V and V.LugaresDeViaje and Pn) then return end
	-- Nunca en combate (la red puede tener que cargarse).
	if InCombatLockdown and InCombatLockdown() then
		if N.FueraDeCombate then N.FueraDeCombate("mundo.pinesViaje", Pv.Refrescar) end
		return
	end
	local ok, lugares = pcall(V.LugaresDeViaje)
	if not (ok and lugares) then return end
	local taxi, docks, inns = Pv.Armar(lugares, { V = V, posada = V.Posada and V.Posada() or nil })
	local motor = Pv.HayMotor()
	local mini = not motor and N.Ajuste("maps.travelMinimap") and true or false
	local listas = { taxi, docks, inns }
	for i, capa in ipairs(CAPAS) do
		local mundo = not motor and N.Ajuste(capa.ajuste) and true or false
		Pn.Capa(capa.nombre, listas[i], { mundo = mundo, minimapa = mini })
	end
end

-- 1.5.0: en el reloj de Alfa con su clave (antirrebote), nada de temporizadores sueltos.
-- 1.7.2 (10): antes de la primera vez no: al entrar, el Kit avisa de su estilo y los adelantaba a medio segundo (8 ms
-- recién entrado); ya salen solos a los 8 s.
local function pronto()
	if not Pv.primera then return end
	N.UnaSiNo("mundo.pinesViaje", 0.5, Pv.Refrescar)
end
Pv._Pronto = pronto

-- Al entrar, ya sin prisa: la red se carga sola la primera vez (nunca en combate).
N.AlConectar(function() N.UnaSiNo("mundo.pinesViaje", 8, function() Pv.primera = true Pv.Refrescar() end) end)
N.Evento("TAXIMAP_OPENED", pronto)
N.Evento("PLAYER_LEVEL_UP", pronto)
N.Evento("HEARTHSTONE_BOUND", pronto)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == "maps.taxiPins" or ruta == "maps.dockPins" or ruta == "maps.innPins" or ruta == "maps.travelMinimap"
		or ruta == "maps" or ruta == "" then pronto() end
end)
if N.Kit and N.Kit.AlCambiarEstilo then N.Kit.AlCambiarEstilo(pronto) end
