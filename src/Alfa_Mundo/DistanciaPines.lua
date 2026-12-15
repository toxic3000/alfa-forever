-- Alfa - Mundo: a qué distancia está cada pin (1.3.7c). toxic3000 / La
-- Jauría. GPL-3.0.
--
-- El cuadro de cualquier pin de Alfa (el minimapa, el mapa del juego y el
-- mapa de Alfa: misiones, vuelos, servicios, raros, mazmorras, la guía...)
-- termina con una línea que dice dónde queda desde ti: «A 120 yd, al
-- noreste» (en yardas o metros, como la flecha), o «Aquí mismo». 1.7.9 (mejora 48):
-- lejos (más de DP.LEJOS yardas) suma cuánto tardas, «A 900 yd, al norte (~2 min)»; en otro
-- continente dice el viaje entero, «~14 min de viaje (en barco)» (N.Viaje.TiempoHasta: el
-- buscador de rutas con su tope por cuadro; lo pensado se recuerda DP.RECUERDA segundos por pin).
--
-- Cómo: las capas de N.Pines (Pines.lua) pasan por Pines.AlPoner antes de
-- guardarse (1.5.0: solo las propias; las del motor ya no); cada pin con cuadro guarda su
-- cuadro de antes y recibe uno que lo pinta igual y agrega la línea al final
-- (se calcula al pasar el ratón: nada de trabajo mientras no lo miras). Las
-- capas de La Jauría ya dicen la distancia en su cuadro: se dejan como están.
-- Ajuste: mundo.distanciaPines (de fábrica, prendido).

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)

local type, pairs, ipairs, pcall, tonumber, tostring, rawget, setmetatable = type, pairs, ipairs, pcall, tonumber, tostring, rawget, setmetatable
local sqrt, atan2, floor, pi, format = math.sqrt, math.atan2, math.floor, math.pi, string.format

local DP = {}
M.DistanciaPines = DP

local AQUI = 12 -- yardas: más cerca, «Aquí mismo»
local LEJOS = 400 -- yardas: más lejos, también cuánto tardas
local RECUERDA = 10 -- segundos que se recuerda el viaje pensado de un pin
DP.LEJOS, DP.RECUERDA = LEJOS, RECUERDA
local viajes = setmetatable({}, { __mode = "k" }) -- pin -> { en, segundos, medio }
local MEDIOS = { barco = L["en barco"], zepelin = L["en zepelín"], tranvia = L["en tranvía"], portal = L["por portal"] }
-- Capas que ya traen su distancia (Alfa_Manada/Mapa.lua).
local SIN_LINEA = { ["manada.grupo"] = true, ["manada.jauria"] = true }
DP.SIN_LINEA = SIN_LINEA

local RUMBOS = { L["al norte"], L["al noroeste"], L["al oeste"], L["al suroeste"],
	L["al sur"], L["al sureste"], L["al este"], L["al noreste"] }

local function prendido() return N.Ajuste("mundo.distanciaPines") ~= false end

local function numero(v)
	if N.Secreto(v) then return nil end
	return type(v) == "number" and v or nil
end

-- Tu posición en yardas: c, norte, oeste (nil si no se sabe o es secreta).
local function yo()
	local C = N.Cliente
	if not (C and type(C.PosicionJugador) == "function") then return nil end
	local ok, c, x, y = pcall(M.MiMundo) -- (1.5.6, R8: una vez por cuadro)
	if not ok then return nil end
	c, x, y = numero(c), numero(x), numero(y)
	if not (c and x and y) then return nil end
	return c, x, y
end

-- Dónde está el pin en yardas: c, norte, oeste (1.5.0, C54: por N.Cliente,
-- que pregunta al juego con C_Map; nada del motor).
local function dondePin(p)
	local c, wx, wy = tonumber(p.c), tonumber(p.wx), tonumber(p.wy)
	if c and wx and wy then return c, wx, wy end
	local C = N.Cliente
	if not (C and type(C.MapaAMundo) == "function" and p.map and p.x and p.y) then return nil end
	local ok, c2, x2, y2 = pcall(C.MapaAMundo, p.map, p.x, p.y, p.f)
	if not ok then return nil end
	return tonumber(c2), tonumber(x2), tonumber(y2)
end

local function texto(yardas)
	local Fmt = N.Viaje.Distancia
	if type(Fmt) == "function" then
		local ok, s = pcall(Fmt, yardas)
		if ok and type(s) == "string" then return s end
	end
	return floor(yardas + 0.5) .. " yd"
end

local function ahora()
	local f = rawget(_G, "GetTime")
	return type(f) == "function" and f() or 0
end

local function duracion(seg)
	if type(N.Duracion) == "function" then return N.Duracion(seg, true) end
	return floor(seg / 60 + 0.5) .. " min"
end

-- Cuánto tardas a un pin de otro continente (recordado RECUERDA s por pin).
local function viajeA(p, pc, px, py)
	local t = ahora()
	local g = viajes[p]
	if g and t - g.en < RECUERDA then return g.s, g.medio end
	local V = N.Viaje
	if not (V and type(V.TiempoHasta) == "function") then return nil end
	if type(InCombatLockdown) == "function" and InCombatLockdown() then return nil end
	local ok, s, medio = pcall(V.TiempoHasta, { c = pc, wx = px, wy = py })
	if not ok then s, medio = nil, nil end
	s = numero(s)
	-- (1.7.9, revisión: sin respuesta por el tope del cuadro o por cargar no se recuerda: la
	-- siguiente vez que pases el ratón se vuelve a preguntar; antes el globo callaba 10 s)
	if not s and (medio == "ocupado" or medio == "combate" or medio == "sinDatos") then return nil end
	if not s then medio = nil end
	viajes[p] = { en = t, s = s, medio = medio }
	return s, medio
end

-- La línea de un pin: «A 120 yd, al noreste» | «Aquí mismo» | «~14 min de viaje (en barco)» | nil.
function DP.Linea(p)
	if type(p) ~= "table" then return nil end
	local c, x, y = yo()
	if not c then return nil end
	local pc, px, py = dondePin(p)
	if not (pc and px and py) then return nil end
	if pc ~= c then
		local s, medio = viajeA(p, pc, px, py)
		if not (s and s > 0) then return nil end
		local m = medio and MEDIOS[medio]
		if m then return format(L["~%s de viaje (%s)"], duracion(s), m) end
		return format(L["~%s de viaje"], duracion(s))
	end
	local dn, dw = px - x, py - y
	local d = sqrt(dn * dn + dw * dw)
	if d < AQUI then return L["Aquí mismo"] end
	local grados = atan2(dw, dn) * 180 / pi -- 0 norte, 90 oeste
	local r = RUMBOS[floor(((grados + 22.5) % 360) / 45) + 1]
	if d > LEJOS then
		local V = N.Viaje
		local ok, s = false, nil
		if V and type(V.Segundos) == "function" then ok, s = pcall(V.Segundos, d, { recta = true }) end
		s = ok and numero(s) or nil
		if s and s > 0 then return format(L["A %s, %s (~%s)"], texto(d), r, duracion(s)) end
	end
	return format(L["A %s, %s"], texto(d), r)
end

-- El cuadro de antes y, al final, la línea (gris claro, como las notas del juego).
local function envolver(p)
	local antes = p.tooltip
	if antes == nil or antes == p.alfaTipDP then return end
	local nuevo
	nuevo = function(tt)
		if type(antes) == "function" then antes(tt, p) else tt:SetText(tostring(antes)) end
		if not prendido() then return end
		local ok, linea = pcall(DP.Linea, p)
		if ok and linea and type(tt.AddLine) == "function" then tt:AddLine(linea, 0.75, 0.78, 0.82) end
	end
	-- El texto de antes se guarda: «Seguir» y «Guardar como marcador»
	-- (Marcadores.lua, nombreDePin) sacan de ahí el nombre del pin.
	p.alfaTipTexto = type(antes) == "string" and antes or nil
	p.alfaTipDP = nuevo
	p.tooltip = nuevo
end
DP.Envolver = envolver

local function envolverCapa(nombre, pins)
	if SIN_LINEA[nombre] or type(pins) ~= "table" then return end
	for _, p in pairs(pins) do
		if type(p) == "table" and p.tooltip ~= nil then envolver(p) end
	end
end

-- Las capas de Alfa (N.Pines, Pines.lua) pasan por aquí antes de guardarse.
if N.Pines and type(N.Pines.AlPoner) == "function" then
	N.Pines.AlPoner(function(nombre, pins) pcall(envolverCapa, nombre, pins) end)
end
