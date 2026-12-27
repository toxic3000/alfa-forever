-- Alfa - Comodidades: la siguiente parada del vuelo. GPL-3.0.
--
-- El cronómetro de vuelo ya muestra, mientras vuelas, el destino, el tiempo que
-- falta y la barra de progreso (AlfaFlightTimer, ajuste maps.flightTimer: el de
-- VueloReloj.lua desde la 1.5.0; el del motor mientras siga cargado). Lo que
-- le falta es la parada intermedia: en un vuelo con escalas, una línea bajo
-- su recuadro dice cuál es la siguiente y cuánto falta para llegar a ella.
--
-- Al elegir el destino (TakeTaxiNode, enganchado con hooksecurefunc, nunca
-- reemplazado) se leen los tramos de la ruta con GetNumRoutes y
-- TaxiGetNodeSlot, y de cada escala su maestro de vuelo (C_TaxiMap.
-- GetAllTaxiNodes del mapa de vuelo abierto) y su nombre (TaxiNodeName).
-- En el aire, la parada siguiente es el final del tramo más cercano a tu
-- posición (N.Cliente.PosicionJugador y el lugar de cada maestro de vuelo en
-- la red de viaje de Alfa, N.Viaje.Nodo), sin volver nunca atrás. Sin
-- posiciones se muestran las escalas en orden.
-- 1.4.9: lo que dura cada tramo lo dice N.Viaje.TiempoVuelo (lo medido al volar,
-- o las yardas del vuelo a la velocidad del grifo), una vez al despegar; el
-- tiempo es una estimación ("~").

local ADDON, M = ...
local N, L = M.N, M.L
local K = N.Kit

local legible = M.Legible
local sqrt, max, min, floor = math.sqrt, math.max, math.min, math.floor

local VELOCIDAD = 30 -- yardas por segundo, la del grifo (sin N.Viaje, para estimar en línea recta)
local PAUSA = 2      -- segundos por escala: despegar y aterrizar
local TICK = 0.5
local VIGENCIA = 3600 -- un viaje guardado vale una hora (un /reload en el aire)

local viaje   -- { origen = nodo, paradas = { nodo, ... }, tramo = n, t = time() }
local marco, ticker

local function activo()
	return M.Get("vueloParada") and N.Ajuste("maps.flightTimer") and true or false
end

---------------------------------------------------------------------------
-- La ruta elegida en el mapa de vuelo
---------------------------------------------------------------------------

local function corto(nombre)
	if type(nombre) ~= "string" or nombre == "" then return nil end
	return nombre:match("^([^,]+),") or nombre
end

-- Los maestros de vuelo del mapa de vuelo abierto, por ranura: { [ranura] = { id, nombre } }.
local function ranuras()
	local out = {}
	local C, mapa = rawget(_G, "C_TaxiMap"), rawget(_G, "GetTaxiMapID")
	if not (type(C) == "table" and type(C.GetAllTaxiNodes) == "function" and type(mapa) == "function") then return out end
	local okM, id = pcall(mapa)
	id = okM and legible(id) or nil
	if type(id) ~= "number" then return out end
	local ok, lista = pcall(C.GetAllTaxiNodes, id)
	lista = ok and legible(lista) or nil
	if type(lista) ~= "table" then return out end
	for _, info in ipairs(lista) do
		if type(info) == "table" then
			local s, n = legible(info.slotIndex), legible(info.nodeID)
			if type(s) == "number" then out[s] = { id = type(n) == "number" and n or nil, nombre = legible(info.name) } end
		end
	end
	return out
end

local function nodo(slot, deRanura)
	slot = legible(slot)
	if not slot then return nil end
	local r = deRanura and deRanura[slot]
	local id, nombre = r and r.id, r and r.nombre
	if TaxiNodeName then
		local propio = legible(TaxiNodeName(slot))
		if type(propio) == "string" and propio ~= "" then nombre = propio end
	end
	local n = { id = id, nombre = corto(nombre) }
	local V = N.Viaje
	local t = id and V and V.Nodo and V.Nodo(id)
	if type(t) == "table" then n.c, n.wx, n.wy = t.c, t.wx, t.wy end
	return n
end

local function conLugar(n)
	return n and n.c and n.wx and n.wy
end

-- Segundos del tramo a -> b: lo que dice la red de viaje de Alfa del vuelo entre
-- esos dos maestros (N.Viaje.TiempoVuelo: lo medido al volar, o las yardas del
-- vuelo a la velocidad del grifo); si no sabe, la línea recta. nil sin lugares.
-- (Integración 1.4.9: no N.Viaje.Estimar, que planea el mejor camino entre dos
-- puntos —a pie, a caballo—: para dos escalas a 300 yd daba 54 s en vez de los
-- ~14 s del grifo, y las escalas no avanzaban a tiempo.)
local function estimarTramo(a, b)
	if not (conLugar(a) and conLugar(b) and a.c == b.c) then return nil end
	local V = N.Viaje
	if V and V.TiempoVuelo and a.id and b.id then
		local ok, s = pcall(V.TiempoVuelo, a.id, b.id)
		s = ok and legible(s) or nil
		if type(s) == "number" and s > 0 then return s end
	end
	local dx, dy = a.wx - b.wx, a.wy - b.wy
	return sqrt(dx * dx + dy * dy) * 1.15 / VELOCIDAD + PAUSA
end
M.VueloEstimarTramo = estimarTramo -- (para el banco)

local function guardar()
	local d = N.DatosPersonaje(M.ID)
	d.viaje = viaje
end

local function alTomar(slot)
	if not activo() then return end
	viaje = nil
	if not (GetNumRoutes and TaxiGetNodeSlot) then return guardar() end
	local tramos = tonumber(legible(GetNumRoutes(slot))) or 0
	if tramos < 2 then return guardar() end -- sin escalas: el motor ya muestra el destino
	local deRanura = ranuras()
	local v = { origen = nodo(TaxiGetNodeSlot(slot, 1, true), deRanura), paradas = {}, tramo = 1, t = time and time() or 0 }
	for i = 1, tramos do
		local p = nodo(TaxiGetNodeSlot(slot, i, false), deRanura)
		if not (p and p.nombre) then return guardar() end
		v.paradas[i] = p
	end
	-- Lo que dura cada tramo, una sola vez (en el aire solo se lee).
	for i, p in ipairs(v.paradas) do
		p.seg = estimarTramo(i == 1 and v.origen or v.paradas[i - 1], p)
	end
	viaje = v
	guardar()
end

if TakeTaxiNode and hooksecurefunc then
	hooksecurefunc("TakeTaxiNode", function(slot) M.Seguro(alTomar, slot) end)
end

---------------------------------------------------------------------------
-- En el aire
---------------------------------------------------------------------------

local function conPosicion(n)
	return n and n.c and n.wx and n.wy
end

-- El tramo en el que vas (1..#paradas) y cuánto llevas de él (0..1).
-- 1.4.8 (C52): un tramo sin lugar (una parada que los datos no ubican) o en
-- otro continente se salta; antes dejaba sin saber dónde ibas en todo el
-- viaje. Sin ningún tramo con lugar: nil (y se sigue por el tiempo).
local function dondeVoy(v, yo)
	local mejor, fraccion, menor = nil, 0, math.huge
	for k = v.tramo, #v.paradas do
		local a = k == 1 and v.origen or v.paradas[k - 1]
		local b = v.paradas[k]
		if conPosicion(a) and conPosicion(b) and a.c == yo.c and b.c == yo.c then
			local ax, ay = b.wx - a.wx, b.wy - a.wy
			local largo = ax * ax + ay * ay
			local t = 0
			if largo > 0 then t = max(0, min(1, ((yo.wx - a.wx) * ax + (yo.wy - a.wy) * ay) / largo)) end
			local px, py = a.wx + ax * t, a.wy + ay * t
			local dx, dy = yo.wx - px, yo.wy - py
			local dist = dx * dx + dy * dy
			if dist < menor then mejor, fraccion, menor = k, t, dist end
		end
	end
	if not mejor then return nil end
	return mejor, fraccion
end
M.VueloDondeVoy = dondeVoy -- (para el banco)

-- Segundos de un tramo, o nil si no se puede saber (sin datos ni posiciones).
-- Lo que se estimó al despegar (b.seg); un viaje guardado de antes de la 1.4.9
-- lo estima la primera vez y lo guarda en la parada.
local function segundosTramo(a, b)
	if not (a and b) then return nil end
	if type(b.seg) == "number" and b.seg > 0 then return b.seg end
	local s = estimarTramo(a, b)
	if s then b.seg = s end
	return s
end

-- Sin tu posición: el tramo en el que vas según el tiempo desde que despegaste
-- (nunca hacia atrás). -> tramo, fracción o nil
local function porTiempo(v)
	local t0 = tonumber(v.t)
	local ahora = time and time() or nil
	if not (t0 and ahora and t0 > 0) then return nil end
	local pasado = max(0, ahora - t0)
	local acumulado = 0
	for k = 1, #v.paradas do
		local a = k == 1 and v.origen or v.paradas[k - 1]
		local seg = segundosTramo(a, v.paradas[k])
		if not seg or seg <= 0 then return nil end
		if pasado < acumulado + seg or k == #v.paradas then
			if k < v.tramo then return v.tramo, 0 end
			return k, max(0, min(1, (pasado - acumulado) / seg))
		end
		acumulado = acumulado + seg
	end
	return nil
end
M.VueloPorTiempo = porTiempo -- (para el banco)

local function miPosicion()
	local Cl = N.Cliente
	if not (Cl and Cl.PosicionJugador) then return nil end
	local ok, c, wx, wy = pcall(Cl.PosicionJugador)
	if not (ok and c and wx and wy) then return nil end
	return { c = c, wx = wx, wy = wy }
end

local function enElAire()
	local Cl = N.Cliente
	return Cl and Cl.EnVuelo and Cl.EnVuelo() or false
end

-- 1.9.2: el tramo y cuánto llevas de él: por tu posición y, sin ella, por el
-- reloj. Una ruta que se dobla sobre sí misma pasa cerca de un tramo de más
-- adelante: si la posición salta más de SALTO del viaje por delante del reloj,
-- manda el reloj (como el tramo nunca retrocede, un salto falso se quedaba).
local SALTO = 0.35
local function recorrido(v, k, fraccion)
	local total, llevas = 0, 0
	for i = 1, #v.paradas do
		local seg = segundosTramo(i == 1 and v.origen or v.paradas[i - 1], v.paradas[i])
		if not seg or seg <= 0 then return nil end
		if i < k then llevas = llevas + seg elseif i == k then llevas = llevas + seg * (fraccion or 0) end
		total = total + seg
	end
	return llevas / total
end
local function enCual(v)
	local yo = miPosicion()
	local k, fraccion
	if yo then k, fraccion = dondeVoy(v, yo) end
	if k == v.tramo then return k, fraccion end
	local kt, ft = porTiempo(v)
	if not k then return kt, ft end
	if kt and k > kt then
		local a, b = recorrido(v, k, fraccion), recorrido(v, kt, ft)
		if a and b and a - b > SALTO then return kt, ft end
	end
	return k, fraccion
end

-- 1.9.2: para la línea del cronómetro: por dónde vas (0..1 de todo el viaje) y
-- cada escala intermedia { nombre, donde = 0..1, pasada }, repartidas por lo que
-- dura cada tramo. nil en un vuelo directo, con el ajuste apagado o si falta el
-- tiempo de algún tramo (la línea sigue entonces con el reloj, sin marcas).
local linea = {}
local function lineaDelViaje()
	local v = viaje
	if not (v and activo()) then return nil end
	local n = #v.paradas
	if n < 2 then return nil end
	local total = 0
	for k = 1, n do
		local seg = segundosTramo(k == 1 and v.origen or v.paradas[k - 1], v.paradas[k])
		if not seg or seg <= 0 then return nil end
		total = total + seg
	end
	local k, fraccion = enCual(v)
	k = max(k or 1, v.tramo)
	local llevas, avance = 0, 0
	for i = 1, n do
		local seg = v.paradas[i].seg
		if i == k then avance = (llevas + seg * (fraccion or 0)) / total end
		llevas = llevas + seg
		if i < n then
			local e = linea[i] or {}
			linea[i] = e
			e.nombre, e.donde, e.pasada = v.paradas[i].nombre, llevas / total, i < k
		end
	end
	for i = #linea, n, -1 do linea[i] = nil end
	return avance, linea
end

local function lugar(nombre)
	return "|c" .. K.Hex("place") .. nombre .. "|r"
end

local function mostrar(texto, tiempo)
	if not marco then return end
	marco.Texto:SetText(texto)
	marco.Tiempo:SetText(tiempo or "")
	marco:Show()
end

local function ocultar()
	if marco then marco:Hide() end
end

local function actualizar()
	local v = viaje
	if not (v and activo() and enElAire()) then return ocultar() end
	-- 1.3.7 (160): sin posiciones, el reloj: con lo que tarda cada tramo
	-- (lo que estimó N.Viaje al despegar) se sabe en cuál vas, y las escalas avanzan.
	local k, fraccion = enCual(v)
	if not k then
		-- Sin posiciones ni tiempos: las escalas que faltan en orden, sin el destino final.
		local nombres = {}
		for i = v.tramo, #v.paradas - 1 do nombres[#nombres + 1] = lugar(v.paradas[i].nombre) end
		if #nombres == 0 then return ocultar() end
		return mostrar(L["Escalas:"] .. " " .. table.concat(nombres, "  ›  "))
	end
	v.tramo = k
	if k >= #v.paradas then return ocultar() end -- el siguiente es el destino: ya lo muestra el motor
	local a = k == 1 and v.origen or v.paradas[k - 1]
	local b = v.paradas[k]
	local seg = segundosTramo(a, b)
	if not seg then return mostrar(L["Siguiente parada:"] .. " " .. lugar(b.nombre)) end
	local falta = seg * (1 - (fraccion or 0))
	mostrar(L["Siguiente parada:"] .. " " .. lugar(b.nombre), "~" .. N.Duracion(falta))
end

---------------------------------------------------------------------------
-- La línea bajo el recuadro del motor
---------------------------------------------------------------------------

local function construir(base)
	marco = CreateFrame("Frame", "AlfaComodidadesParada", base)
	marco:SetHeight(24)
	marco:SetPoint("TOPLEFT", base, "BOTTOMLEFT", 0, -3)
	marco:SetPoint("TOPRIGHT", base, "BOTTOMRIGHT", 0, -3)
	-- 1.4.9: vestida con el Kit (la caja de una ventana chica: el fondo y la
	-- línea del recuadro del motor; en Clásico WoW, el marco del juego).
	marco.caja = K.Caja(marco, { fondo = "fondo", borde = "lineaFuerte", corte = K.CORTE.chico, rol = "ventana" })
	local punto = K.TexturaAspecto(marco, "ARTWORK", "chevron-right", "accent")
	punto:SetSize(12, 12)
	punto:SetPoint("LEFT", marco, "LEFT", 12, 0)
	marco.Tiempo = K.TextoAspecto(marco, "number", "textDim")
	marco.Tiempo:SetPoint("RIGHT", marco, "RIGHT", -10, 0)
	marco.Tiempo:SetJustifyH("RIGHT")
	marco.Texto = K.TextoAspecto(marco, "small", "textDim")
	marco.Texto:SetPoint("LEFT", punto, "RIGHT", 6, 0)
	marco.Texto:SetPoint("RIGHT", marco.Tiempo, "LEFT", -8, 0)
	marco:Hide()
end

local function arrancar()
	if ticker then return end
	actualizar()
	ticker = N.Ticker("comodidades.vuelo", TICK, actualizar)
end

local function parar()
	if ticker then ticker:Cancel() end
	ticker = nil
	ocultar()
	if not enElAire() then
		viaje = nil
		guardar()
	end
end

local enganchada = false
local function engancharBarra()
	if enganchada then return end
	local base = rawget(_G, "AlfaFlightTimer")
	if not (type(base) == "table" and base.HookScript) then return end
	enganchada = true
	construir(base)
	base:HookScript("OnShow", function() M.Seguro(arrancar) end)
	base:HookScript("OnHide", function() M.Seguro(parar) end)
	if base:IsShown() then arrancar() end
end

N.AlConectar(function()
	-- Un /reload en el aire: el viaje guardado sigue si es reciente.
	local d = N.DatosPersonaje(M.ID)
	local v = d.viaje
	local ahora = time and time() or 0
	-- Un viaje guardado viejo o dañado se descarta entero (1.2.0): el tramo es
	-- un número y cada parada una tabla con su nombre.
	local sano = type(v) == "table" and type(v.paradas) == "table" and type(v.tramo) == "number"
	if sano then
		for _, p in ipairs(v.paradas) do
			if type(p) ~= "table" or type(p.nombre) ~= "string" then sano = false break end
		end
	end
	if sano and enElAire() and ahora - (tonumber(v.t) or 0) < VIGENCIA then
		viaje = v
	else
		d.viaje = nil
	end
	engancharBarra()
end)
-- 1.5.0: la barra del temporizador de vuelo se busca por su nombre (sin el
-- motor); si aún no existe al entrar, se vuelve a buscar al despegar.
N.Evento("PLAYER_CONTROL_LOST", function() if not enganchada then engancharBarra() end end)

M.AlCambiar({ "vueloParada" }, function()
	if not activo() then ocultar() elseif ticker then actualizar() end
end)

-- Para pruebas.
M.Vuelo = { AlTomar = alTomar, DondeVoy = dondeVoy, Actualizar = actualizar, PorTiempo = porTiempo, Linea = lineaDelViaje, Viaje = function() return viaje end }
