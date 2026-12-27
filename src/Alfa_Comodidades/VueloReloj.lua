-- Alfa - Comodidades: el cronómetro de vuelo (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- Mientras vas en grifo (o en murciélago, o en hipogrifo), una barrita arriba
-- dice a dónde vas y cuánto falta, con una línea de avance abajo. Es la misma
-- barra de siempre (AlfaFlightTimer, ajustes maps.flightTimer y maps.timerPos),
-- ahora hecha por Alfa:
--   * al elegir el destino en el mapa de vuelo (TakeTaxiNode, enganchado con
--     hooksecurefunc, nunca reemplazado) se anota de dónde a dónde;
--   * al despegar (N.Cliente.EnVuelo) empieza la cuenta; al bajar, se acaba;
--   * lo que dura: lo medido por la red de viaje de Alfa (N.Viaje.TiempoVuelo, de
--     la cuenta; 1.5.8: una sola cuenta, lo que mide este cronómetro va ahí
--     también), si no lo que este personaje midió en ese mismo vuelo (se aprende
--     al aterrizar a menos de 300 yd del destino, de 5 s a 1 h) y si no una
--     estimación por los vuelos que conoces (con «~»). Sin nada, la cuenta sube;
--   * un /reload en el aire sigue la cuenta.
-- 1.9.2: también de dónde sales, el tiempo total junto al que falta, y sobre la
-- línea tú (el ícono) y las escalas (Vuelo.Linea). Al pasar el ratón, la lista.
-- Guardado (de cada personaje): AlfaNucleoCharDB.vuelos.tiempos[«de>a»] = s y
-- .ahora = { from, to, fromName, toName, started }; la migración 7
-- (Alfa_Nucleo/Raros.lua) copió ahí lo del motor (AlfaCharDB.flightTimes/flightNow),
-- que aquí solo se lee si aún no se copió.
-- Avisa FLIGHT_STARTED(destino, total) y FLIGHT_ENDED(destino, segundos).
-- Mientras el motor siga cargado, su barra manda y esta calla (nunca dos).
-- Alfa_Comodidades/Vuelo.lua cuelga de esta barra por su nombre (la parada
-- siguiente de un vuelo con escalas).
--
-- Costo: un marco oculto que late cinco veces por segundo solo entre elegir
-- el destino y aterrizar; el texto se rehace solo al cambiar el segundo.

local ADDON, M = ...
local N, L = M.N, M.L
local K = N.Kit

local type, pairs, ipairs, tonumber, rawget, pcall = type, pairs, ipairs, tonumber, rawget, pcall
local floor, max, min, huge, lower = math.floor, math.max, math.min, math.huge, string.lower

local LATIDO = 0.2
local ABORDAR = 10        -- segundos entre elegir el destino y estar en el aire
local TOPE = 3600         -- un vuelo guardado vale una hora
local VELOCIDAD = 30      -- yardas por segundo del grifo
local POR_ESCALA = 2      -- despegar y aterrizar

local VR = {}
M.VueloReloj = VR

-- Los ajustes de siempre, solo si nadie los registró antes.
do
	local faltan = {}
	if N.AjusteDeFabrica("maps.flightTimer") == nil then faltan.flightTimer = true end
	if next(faltan) then N.Fabrica("maps", faltan) end
end

local function hayMotor()
	local B = rawget(_G, "AlfaBase")
	local f = type(B) == "table" and rawget(B, "MotorTiene")
	if type(f) ~= "function" then return false end
	local ok, si = pcall(f, "Maps")
	return ok and si == true
end
VR.HayMotor = hayMotor

local function legible(v) return M.Legible(v) end
local function prendido() return N.Ajuste("maps.flightTimer") and true or false end
local function ahora() return (GetTime and GetTime()) or 0 end
local function reloj()
	local Cl = N.Cliente
	local t = Cl and Cl.Ahora and Cl.Ahora()
	if type(t) == "number" then return t end
	return (time and time()) or 0
end
local function enElAire()
	local Cl = N.Cliente
	if Cl and Cl.EnVuelo then
		local ok, si = pcall(Cl.EnVuelo)
		return ok and N.Leer(si, false) == true
	end
	-- (en el juego puede llegar secreto: N.Leer antes de compararlo)
	return UnitOnTaxi and N.Leer(UnitOnTaxi("player"), false) == true or false
end

local MIN_VUELO, MAX_VUELO = 5, 3600
local LLEGASTE = 300 -- yardas del destino: el tiempo se aprende

local function vuelos()
	local d = N.DatosPersonaje("vuelos")
	if type(d.tiempos) ~= "table" then d.tiempos = {} end
	return d
end
VR.Datos = vuelos

-- Lo del motor (1.4.x), solo para leer mientras la migración 7 no lo copió.
local function delMotor(campo)
	local s = rawget(_G, "AlfaCharDB")
	return type(s) == "table" and s[campo] or nil
end

---------------------------------------------------------------------------
-- Cuánto dura un vuelo
---------------------------------------------------------------------------

-- La clave de un vuelo: «12>4» por sus maestros de vuelo o, sin ellos, por nombres.
function VR.Clave(a, b, na, nb)
	if a and b then return a .. ">" .. b end
	if na and nb then return lower(na) .. ">" .. lower(nb) end
	return nil
end

-- Lo que este personaje midió de ese vuelo.
local function medido(a, b, na, nb)
	local k = VR.Clave(a, b, na, nb)
	if not k then return nil end
	local s = vuelos().tiempos[k]
	if s == nil then
		local t = delMotor("flightTimes")
		s = type(t) == "table" and t[k] or nil
	end
	return type(s) == "number" and s > 0 and s or nil
end

-- 1.5.8 (planificador): una sola cuenta de vuelos. Lo que mide el cronómetro (por sus maestros de
-- vuelo) va también a la red de viaje (N.Viaje.Anotar: AlfaDB.alfaViaje.vuelos, de la cuenta), que es
-- lo que leen la ruta, la flecha y este cronómetro (VR.Duracion); la red no lo cuenta dos veces.
local function aLaRed(a, b, seg, migrado)
	local V = N.Viaje
	a, b = tonumber(a), tonumber(b)
	if not (a and b and V and type(V.Anotar) == "function") then return false end
	local ok, si = pcall(V.Anotar, "vuelo", { a = a, b = b, segundos = seg, migrado = migrado })
	return ok and si == true
end

function VR.Aprender(a, b, na, nb, seg)
	local k = VR.Clave(a, b, na, nb)
	if not k or type(seg) ~= "number" or seg < MIN_VUELO or seg > MAX_VUELO then return false end
	vuelos().tiempos[k] = floor(seg + 0.5)
	aLaRed(a, b, seg)
	return true
end

-- Una vez por personaje: lo que este cronómetro ya había medido pasa a la red de viaje.
function VR.PasarALaRed()
	local d = vuelos()
	if d.enLaRed then return 0 end
	local V = N.Viaje
	if not (V and type(V.Anotar) == "function") then return 0 end
	local n = 0
	for k, s in pairs(d.tiempos) do
		local a, b
		if type(k) == "string" then a, b = k:match("^(%d+)>(%d+)$") end
		if a and b and type(s) == "number" and aLaRed(a, b, s, true) then n = n + 1 end
	end
	d.enLaRed = true
	return n
end

-- Por los vuelos que conoces: el camino más corto entre maestros de vuelo
-- (cada tramo, sus yardas a la velocidad del grifo más su escala).
function VR.Estimar(a, b)
	a, b = tonumber(a), tonumber(b)
	if not (a and b) or a == b then return nil end
	local V = rawget(_G, "AlfaViaje")
	local P = type(V) == "table" and V._p
	local red = P and P.Red and P.Red()
	local vuelos = type(red) == "table" and red.vuelos
	if type(vuelos) ~= "table" or not vuelos[a] then return nil end
	local conocidos = V.NodosConocidos and V.NodosConocidos() or {}
	local filtrar = next(conocidos) ~= nil
	local dist, hecho = { [a] = 0 }, {}
	while true do
		local u, mejor = nil, huge
		for id, d in pairs(dist) do
			if not hecho[id] and d < mejor then u, mejor = id, d end
		end
		if not u then return nil end
		if u == b then return floor(mejor + 0.5) end
		hecho[u] = true
		for v, yardas in pairs(vuelos[u] or {}) do
			if not hecho[v] and type(yardas) == "number" and (not filtrar or conocidos[v] or v == b) then
				local alt = mejor + yardas / (V.VUELO or VELOCIDAD) + POR_ESCALA
				if not dist[v] or alt < dist[v] then dist[v] = alt end
			end
		end
	end
end

-- segundos, "medido" | "estimado"  (nil sin nada)
function VR.Duracion(a, b, na, nb)
	-- (1.5.8: primero la cuenta de la red de viaje, la misma que usan la ruta y la flecha)
	local V = N.Viaje
	if V and V.TiempoVuelo and a and b then
		local ok, s, deVerdad = pcall(V.TiempoVuelo, a, b)
		s = ok and legible(s) or nil
		if type(s) == "number" and s > 0 and deVerdad then return floor(s + 0.5), "medido" end
	end
	local m = medido(a, b, na, nb)
	if m then return m, "medido" end
	local e = VR.Estimar(a, b)
	if e then return e, "estimado" end
	if V and V.TiempoVuelo and a and b then
		local ok, s = pcall(V.TiempoVuelo, a, b)
		s = ok and legible(s) or nil
		if type(s) == "number" and s > 0 then return floor(s + 0.5), "estimado" end
	end
	return nil
end

---------------------------------------------------------------------------
-- La barra
---------------------------------------------------------------------------
local ANCHO = 260
local MARGEN = 12 -- de la línea a los lados
local ICONO = 16
local marco
local ranuras, actual = {}, nil
local elegido   -- { a, b, na, nb, en }   elegido, aún en tierra
local vuelo     -- elegido + inicio, total, fuente
local visto, vistoEstado

local function formato(seg)
	seg = floor(seg or 0)
	if seg >= 3600 then return ("%d:%02d:%02d"):format(floor(seg / 3600), floor(seg % 3600 / 60), seg % 60) end
	return ("%d:%02d"):format(floor(seg / 60), seg % 60)
end
VR.Formato = formato

local function posicion()
	local p = N.Ajuste("maps.timerPos")
	marco:ClearAllPoints()
	if type(p) == "table" and type(p[1]) == "string" then
		marco:SetPoint(p[1], UIParent, p[1], tonumber(p[2]) or 0, tonumber(p[3]) or 0)
	else
		marco:SetPoint("TOP", UIParent, "TOP", 0, -140)
	end
end

-- Tres renglones (a dónde vas y el tiempo, la línea contigo, de dónde sales), a
-- la medida de tu letra: con la letra grande no se enciman. Sin saber de dónde
-- sales, dos. Cada renglón se ancla por su centro (un texto vacío no lo mueve).
local function acomodar(f)
	local alto1 = max(K.Tamano("cuerpo"), K.Tamano("numero")) * 1.2
	local alto3 = K.Tamano("pequeno") * 1.2
	local y1 = floor(6 + alto1 / 2 + 0.5)
	local y2 = floor(y1 + alto1 / 2 + ICONO / 2 + 0.5)
	local y3 = floor(y2 + ICONO / 2 + alto3 / 2 + 0.5)
	f.Total:ClearAllPoints()
	f.Total:SetPoint("RIGHT", f, "TOPRIGHT", -MARGEN, -y1)
	f.Dest:ClearAllPoints()
	f.Dest:SetPoint("LEFT", f, "TOPLEFT", MARGEN, -y1)
	f.Dest:SetPoint("RIGHT", f.Time, "LEFT", -8, 0)
	f.Progress:ClearAllPoints()
	f.Progress:SetPoint("LEFT", f, "TOPLEFT", MARGEN, -y2)
	f.Progress:SetPoint("RIGHT", f, "TOPRIGHT", -MARGEN, -y2)
	f.Origen:ClearAllPoints()
	f.Origen:SetPoint("LEFT", f, "TOPLEFT", MARGEN, -y3)
	f.Origen:SetPoint("RIGHT", f, "TOPRIGHT", -MARGEN, -y3)
	f:SetHeight(f.conOrigen and floor(y3 + alto3 / 2 + 6 + 0.5) or y2 + ICONO / 2 + 4)
end

local function armar()
	if marco or hayMotor() or not K then return marco end
	local padre = type(N.Capa) == "table" and N.Capa or UIParent
	local f = CreateFrame("Frame", "AlfaFlightTimer", padre)
	f:SetSize(ANCHO, 54) -- (el alto lo pone acomodar)
	f:SetFrameStrata("MEDIUM")
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:RegisterForDrag("LeftButton")
	local moviendo = false
	f:SetScript("OnDragStart", function(self)
		if N.ArrastreBloqueado and N.ArrastreBloqueado() then return end
		moviendo = true
		self:StartMoving()
	end)
	f:SetScript("OnDragStop", function(self)
		if not moviendo then return end
		moviendo = false
		self:StopMovingOrSizing()
		local cx, cy = self:GetCenter()
		local ux, uy = UIParent:GetCenter()
		local us = UIParent:GetEffectiveScale()
		local s = (self:GetEffectiveScale() or 1) / ((us and us > 0) and us or 1)
		if cx and ux then N.PonerAjuste("maps.timerPos", { "CENTER", floor(cx * s - ux + 0.5), floor(cy * s - uy + 0.5) }) end
	end)
	f:EnableMouse(true)
	f.caja = K.Caja(f, { fondo = "panel", borde = "lineaFuerte", corte = K.CORTE.panel })
	f.Total = K.Texto(f, "pequeno", "textoTenue")
	f.Total:SetJustifyH("RIGHT")
	f.Time = K.Texto(f, "numero", "texto")
	f.Time:SetPoint("RIGHT", f.Total, "LEFT", 0, 0)
	f.Time:SetJustifyH("RIGHT")
	f.Dest = K.Texto(f, "cuerpo", "texto")
	f.Progress = K.Progreso(f, { alto = 3, fondo = "linea" })
	-- Encima de la línea: las escalas y tú.
	f.Encima = CreateFrame("Frame", nil, f)
	f.Encima:SetAllPoints(f.Progress)
	f.Encima:SetFrameLevel(K.num(f.Progress:GetFrameLevel(), 1) + 2)
	f.Icono = K.Icono(f.Encima, "icon-fly", ICONO, "texto", "OVERLAY") -- (sobre la línea de acento, el del texto)
	f.Marcas = {}
	f.Origen = K.Texto(f, "pequeno", "textoTenue")
	K.Pintar(f, acomodar) -- (y otra vez si cambia el tamaño de la letra)
	f:SetScript("OnEnter", function(self) M.Seguro(VR.Globo, self) end)
	f:SetScript("OnLeave", function(self) K.OcultarInfo(self) end)
	f.Place = posicion
	marco = f
	posicion()
	f:Hide()
	return f
end
VR.Marco = function() return marco end
VR.Armar = armar -- (para el banco)

-- La línea: hasta dónde vas y las escalas (nunca hacia atrás en el mismo vuelo).
local function pintarLinea(porReloj)
	local V = M.Vuelo
	local avance, escalas
	if V and V.Linea then avance, escalas = V.Linea() end
	local va = max(vuelo.avance or 0, min(1, avance or porReloj))
	-- Solo se guarda lo que dice tu posición: tras un /reload en el aire, el primer
	-- cuadro va con el reloj, que puede ir adelantado.
	if avance then vuelo.avance = va end
	marco.Progress:Set(va)
	local ancho = ANCHO - 2 * MARGEN
	marco.Icono:ClearAllPoints()
	marco.Icono:SetPoint("CENTER", marco.Encima, "LEFT", floor(ancho * va + 0.5), 0)
	local n = escalas and #escalas or 0
	for i = 1, n do
		local m = marco.Marcas[i]
		if not m then
			m = K.Plano(marco.Encima, "textoTenue", "ARTWORK", 2)
			m:SetSize(3, 9)
			marco.Marcas[i] = m
		end
		local e = escalas[i]
		if m.alfaDonde ~= e.donde then
			m.alfaDonde = e.donde
			m:ClearAllPoints()
			m:SetPoint("CENTER", marco.Encima, "LEFT", floor(ancho * e.donde + 0.5), 0)
		end
		if m.alfaPasada ~= e.pasada then
			m.alfaPasada = e.pasada
			K.ColorPlano(m, e.pasada and "acento" or "textoTenue")
		end
		m:Show()
	end
	for i = n + 1, #marco.Marcas do marco.Marcas[i]:Hide() end
end

-- Al pasar el ratón: de dónde a dónde y las escalas en orden.
function VR.Globo(f)
	if not vuelo then return end
	local V = M.Vuelo
	local _, escalas
	if V and V.Linea then _, escalas = V.Linea() end
	local t = {}
	if vuelo.na then t[#t + 1] = vuelo.na end
	for _, e in ipairs(escalas or {}) do t[#t + 1] = e.nombre end
	if vuelo.nb then t[#t + 1] = vuelo.nb end
	if #t > 0 then K.MostrarInfo(f, L["En vuelo"], table.concat(t, "  ›  ")) end
end

local function pintar()
	if not marco then return end
	if not (vuelo and prendido()) then
		marco:Hide()
		return
	end
	local paso = ahora() - vuelo.inicio
	local estado, seg
	if vuelo.total then
		local falta = vuelo.total - paso
		if falta <= 0 then estado, seg = "tarde", 0 else estado, seg = vuelo.fuente, floor(falta + 0.5) end
	else
		estado, seg = "sube", floor(paso)
	end
	pintarLinea(vuelo.total and paso / vuelo.total or 0)
	if seg ~= visto or estado ~= vistoEstado then
		visto, vistoEstado = seg, estado
		if estado == "tarde" then
			marco.Time:SetText(L["aterrizando"])
		elseif estado == "estimado" then
			marco.Time:SetText("~" .. formato(seg))
		else
			marco.Time:SetText(formato(seg))
		end
		marco.Total:SetText(vuelo.total and estado ~= "tarde" and " / " .. formato(vuelo.total) or "")
	end
	if not marco:IsShown() then
		marco.Dest:SetText(vuelo.nb or L["En vuelo"])
		marco.Origen:SetText(vuelo.na and L["Desde %s"]:format(vuelo.na) or "")
		marco.conOrigen = vuelo.na and true or false
		acomodar(marco)
		marco:Show()
	end
end

local function guardar()
	local d = vuelos()
	if vuelo then
		d.ahora = { from = vuelo.a, to = vuelo.b, fromName = vuelo.na, toName = vuelo.nb,
			started = reloj() - floor(ahora() - vuelo.inicio) }
	else
		d.ahora = nil
	end
end

-- ¿Bajaste en el destino? (sin saber dónde está, sí)
local function enDestino()
	local V = N.Viaje
	local n = vuelo.b and V and V.Nodo and V.Nodo(vuelo.b)
	if type(n) ~= "table" or not n.c then return true end
	local Cl = N.Cliente
	local c, x, y
	if Cl and Cl.PosicionJugador then c, x, y = Cl.PosicionJugador() end
	if not c then return true end
	if c ~= n.c then return false end
	return ((x - n.wx) ^ 2 + (y - n.wy) ^ 2) <= LLEGASTE * LLEGASTE
end

local function despegar(v)
	vuelo = v
	vuelo.inicio = vuelo.inicio or ahora()
	vuelo.total, vuelo.fuente = VR.Duracion(v.a, v.b, v.na, v.nb)
	visto, vistoEstado = nil, nil
	guardar()
	N.Emitir("FLIGHT_STARTED", vuelo.nb, vuelo.total)
end

local function aterrizar()
	local paso = ahora() - vuelo.inicio
	local destino = vuelo.nb
	if enDestino() then VR.Aprender(vuelo.a, vuelo.b, vuelo.na, vuelo.nb, paso) end
	vuelo = nil
	guardar()
	if marco then marco:Hide() end
	N.Emitir("FLIGHT_ENDED", destino, paso)
end

local motor = CreateFrame("Frame")
motor:Hide()
local acumulado = 0
local function latir()
	local arriba = enElAire()
	if vuelo then
		if arriba then pintar() else aterrizar() end
	elseif arriba then
		despegar(elegido or {})
		elegido = nil
		pintar()
	elseif elegido and ahora() - elegido.en > ABORDAR then
		elegido = nil
	end
	if not (vuelo or elegido) then motor:Hide() end
end
motor:SetScript("OnUpdate", function(_, dt)
	acumulado = acumulado + dt
	if acumulado < LATIDO then return end
	acumulado = 0
	M.Seguro(latir)
end)
local function despertar()
	if hayMotor() then return end
	acumulado = LATIDO
	motor:Show()
end
VR.Latir = latir -- (para el banco)

---------------------------------------------------------------------------
-- El mapa de vuelo
---------------------------------------------------------------------------
local function corto(nombre)
	if type(nombre) ~= "string" or nombre == "" then return nil end
	return nombre:match("^([^,]+),") or nombre
end

local function leerRanuras()
	for k in pairs(ranuras) do ranuras[k] = nil end
	actual = nil
	local C, mapa = rawget(_G, "C_TaxiMap"), rawget(_G, "GetTaxiMapID")
	if not (type(C) == "table" and type(C.GetAllTaxiNodes) == "function" and type(mapa) == "function") then return end
	local okM, id = pcall(mapa)
	id = okM and legible(id) or nil
	if type(id) ~= "number" then return end
	local ok, lista = pcall(C.GetAllTaxiNodes, id)
	lista = ok and legible(lista) or nil
	if type(lista) ~= "table" then return end
	local Enum_ = rawget(_G, "Enum")
	local ACTUAL = type(Enum_) == "table" and type(Enum_.FlightPathState) == "table" and Enum_.FlightPathState.Current
	for _, info in ipairs(lista) do
		if type(info) == "table" then
			local s, n = legible(info.slotIndex), legible(info.nodeID)
			if type(s) == "number" then
				local r = { id = type(n) == "number" and n or nil, nombre = corto(legible(info.name)) }
				ranuras[s] = r
				if (ACTUAL ~= nil and legible(info.state) == ACTUAL) then actual = r end
			end
		end
	end
	if not actual and NumTaxiNodes and TaxiNodeGetType then
		for i = 1, legible(NumTaxiNodes()) or 0 do
			if legible(TaxiNodeGetType(i)) == "CURRENT" then actual = ranuras[i] break end
		end
	end
end

local function alTomar(slot)
	if hayMotor() or not prendido() then return end
	slot = legible(slot)
	local r = slot and ranuras[slot]
	if not r then
		leerRanuras()
		r = slot and ranuras[slot]
	end
	if not r and TaxiNodeName and slot then
		local n = corto(legible(TaxiNodeName(slot)))
		if n then r = { nombre = n } end
	end
	if not r then return end
	elegido = { a = actual and actual.id, na = actual and actual.nombre, b = r.id, nb = r.nombre, en = ahora() }
	despertar()
end
VR.AlTomar = alTomar -- (para el banco)

if TakeTaxiNode and hooksecurefunc then
	hooksecurefunc("TakeTaxiNode", function(slot) M.Seguro(alTomar, slot) end)
end

N.Evento("TAXIMAP_OPENED", function() if not hayMotor() then M.Seguro(leerRanuras) end end)

local function revisar()
	if hayMotor() then return end
	if vuelo or elegido or enElAire() then despertar() end
end
for _, ev in ipairs({ "PLAYER_CONTROL_LOST", "PLAYER_CONTROL_GAINED", "PLAYER_ENTERING_WORLD" }) do
	N.Evento(ev, revisar)
end

N.Escuchar("SETTING_CHANGED", function(ruta)
	if not marco then return end
	if ruta == "maps.flightTimer" or ruta == "maps" or ruta == "" then pintar() end
	if ruta == "maps.timerPos" or ruta == "maps" or ruta == "" then posicion() end
end)

N.AlConectar(function()
	pcall(VR.PasarALaRed) -- (1.5.8: una sola cuenta de vuelos)
	if hayMotor() then return end
	armar()
	-- Un /reload en el aire: la cuenta sigue desde la salida guardada.
	local d = vuelos()
	local g = d.ahora
	if g == nil then g = delMotor("flightNow") end
	if type(g) == "table" and enElAire() and type(g.started) == "number" then
		local hace = reloj() - g.started
		if hace >= 0 and hace < TOPE then
			despegar({ a = g.from, b = g.to, na = g.fromName, nb = g.toName, inicio = ahora() - hace })
			pintar()
		end
	else
		d.ahora = nil
	end
	revisar()
end)

-- Para los demás: a dónde vas, cuánto falta (nil sin saber) y de dónde sale el tiempo.
function VR.EnCurso()
	if not vuelo then return nil end
	local falta = vuelo.total and vuelo.total - (ahora() - vuelo.inicio)
	return vuelo.nb, falta, vuelo.fuente
end
