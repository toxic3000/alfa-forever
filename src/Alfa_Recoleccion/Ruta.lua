-- Alfa - Recolección: la ruta de farmeo (toxic3000 / La Jauría, GPL-3.0).
--
-- En la zona elegida se juntan los nodos del tipo (o del recurso) elegido
-- en paradas (los que están a menos de JUNTAR yardas son una sola), y se
-- ordenan en una vuelta cerrada corta: primero el vecino más cercano desde
-- donde estás, después la mejora 2-opt (dar vuelta un tramo cuando eso
-- acorta la vuelta) hasta que ya no mejora. El cálculo corre en una
-- corrutina con PRESUPUESTO ms por cuadro, así nunca traba el juego.
--
-- Guiar: la flecha (N.Viaje.Destino) apunta a la parada más
-- cercana y, al llegar (o al recolectar ahí), pasa a la siguiente de la
-- vuelta. Si la flecha pasa a otra cosa (la guía, un clic en el mapa), la
-- ruta deja de guiar y sigue dibujada.
-- 1.5.5 (NAV6): la vuelta que pediste tú va retenida (N.Viaje.Retener): que la guía
-- avance ya no te la quita; la de un paso de guía (op.deGuia) sí se va con su paso.

local _, M = ...
local N = AlfaNucleo
local R = M.R
local L = N.Textos(M.EN)

local sqrt, floor, max = math.sqrt, math.floor, math.max
local ID = R.ID

local Ruta = {}
M.Ruta = Ruta

local JUNTAR = 35          -- yardas: nodos más cerca que esto son una parada
local MAX_PARADAS = 250
local PRESUPUESTO = 6      -- ms de cálculo por cuadro (1.5.7, H3: y lo que deje el cuadro de todo Alfa, N.Tarea)
local MINIMO = 0.5         -- 1.5.7 (H3): lo menos por cuadro aunque el resto de Alfa ya lo haya gastado
local LIMITE_CALCULO = 8   -- segundos como mucho
local LLEGADA = 22         -- yardas: llegaste a la parada
local RECOLECTADO = 45     -- yardas: lo que recolectas cerca de la parada cuenta como llegar
-- 1.5.5 (NAV11): lo que tardas en recorrer `yardas` (lo que se camina: la vuelta ya va por sus
-- paradas, no en recta) a tu paso de verdad en ese estado: la cuenta única de N.Viaje
-- (V.Segundos, por Llevar.lua: Ll.Segundos). Antes, aquí había otra (7 y 11,2 yd/s).
local function segundos(yardas, estado)
	local Ll = M.Llevar
	local s = Ll and Ll.Segundos and Ll.Segundos(yardas, { estado = estado })
	if type(s) == "number" and s >= 0 then return s end
	local V = N.Viaje
	s = V and V.Segundos and V.Segundos(yardas, { estado = estado })
	return type(s) == "number" and s or (tonumber(yardas) or 0) / 7
end

local ruta       -- la ruta actual (ver Ruta.Actual)
local trabajo    -- la corrutina del cálculo
local motor      -- el marco que la avanza
local vigia      -- el ticker que guía
local reloj = debugprofilestop or function() return GetTime() * 1000 end

function Ruta.Actual() return ruta end
function Ruta.Calculando() return trabajo ~= nil end

---------------------------------------------------------------------------
-- Juntar nodos en paradas
---------------------------------------------------------------------------
local function paradas(idx, b, tipo, recurso, radio)
	local celdas, lista = {}, {}
	local kx, ky = b.right - b.left, b.bottom - b.top
	for i = 1, idx.n do
		local g = idx.g[i]
		local gr = M.GRUPOS[g]
		-- 1.3.9 (oficios): recurso también puede ser un conjunto { clave = true } (la plata y
		-- las vetas de estaño y cobre donde puede salir).
		if gr.tipo == tipo and (recurso == nil or recurso == "todos" or gr.clave == recurso
			or (type(recurso) == "table" and recurso[gr.clave])) and R.ParaRuta(idx, i) then
			local wx, wy = b.top + ky * idx.y[i], b.left + kx * idx.x[i]
			local clave = floor(wx / radio) * 100000 + floor(wy / radio)
			local p = celdas[clave]
			if not p then
				p = { wx = 0, wy = 0, x = 0, y = 0, n = 0, grupos = {} }
				celdas[clave] = p
				lista[#lista + 1] = p
			end
			p.wx, p.wy, p.x, p.y, p.n = p.wx + wx, p.wy + wy, p.x + idx.x[i], p.y + idx.y[i], p.n + 1
			p.grupos[g] = (p.grupos[g] or 0) + 1
		end
	end
	for _, p in ipairs(lista) do
		p.wx, p.wy, p.x, p.y = p.wx / p.n, p.wy / p.n, p.x / p.n, p.y / p.n
		-- 1.5.0 (R56): lo que ya saliste a ver y estaba vacío pesa menos.
		p.peso = R.PesoVacio and R.PesoVacio(idx.mapa, p.wx, p.wy) or 1
		local mejor, mejorN = nil, 0
		for g, n in pairs(p.grupos) do
			if n > mejorN or (n == mejorN and g < mejor) then mejor, mejorN = g, n end
		end
		p.g = mejor
		p.grupos = nil
	end
	return lista
end

---------------------------------------------------------------------------
-- La vuelta: vecino más cercano y 2-opt, en una corrutina.
---------------------------------------------------------------------------
local inicioCuadro = 0
local limite = PRESUPUESTO -- (los ms de este pedazo: avanzarCalculo los pone; Ruta.Ordenar, los de siempre)
local function pausa()
	if reloj() - inicioCuadro > limite then coroutine.yield() end
end

local function ordenar(lista, desdeX, desdeY, desde)
	local n = #lista
	local X, Y = {}, {}
	for k = 1, n do X[k], Y[k] = lista[k].wx, lista[k].wy end
	local function d(a, b)
		local dx, dy = X[a] - X[b], Y[a] - Y[b]
		return sqrt(dx * dx + dy * dy)
	end
	-- Empieza en la parada más cercana a ti (o la primera).
	local primero, mejor = 1, math.huge
	if desdeX then
		for k = 1, n do
			local dx, dy = X[k] - desdeX, Y[k] - desdeY
			local dd = dx * dx + dy * dy
			if dd < mejor then primero, mejor = k, dd end
		end
	end
	local t, usado = { primero }, { [primero] = true }
	for paso = 2, n do
		local ult = t[paso - 1]
		local elegido, cerca = nil, math.huge
		for k = 1, n do
			if not usado[k] then
				local dd = d(ult, k)
				if dd < cerca then elegido, cerca = k, dd end
			end
		end
		t[paso] = elegido
		usado[elegido] = true
		pausa()
	end
	-- 2-opt sobre la vuelta cerrada t[1..n] -> t[1].
	-- Se detiene al no mejorar, a las 50 pasadas o a LIMITE_CALCULO segundos:
	-- la vuelta siempre es válida, solo menos pulida.
	local mejoro, pasadas = n > 3, 0
	while mejoro and pasadas < 50 and GetTime() - desde < LIMITE_CALCULO do
		mejoro = false
		pasadas = pasadas + 1
		for i = 1, n - 2 do
			local a, b = t[i], t[i + 1]
			local dab = d(a, b)
			local hasta = (i == 1) and (n - 1) or n
			for j = i + 2, hasta do
				local c, e = t[j], t[j % n + 1]
				if d(a, c) + d(b, e) < dab + d(c, e) - 0.01 then
					local lo, hi = i + 1, j
					while lo < hi do
						t[lo], t[hi] = t[hi], t[lo]
						lo, hi = lo + 1, hi - 1
					end
					b = t[i + 1]
					dab = d(a, b)
					mejoro = true
				end
			end
			pausa()
		end
	end
	local largo = 0
	for k = 1, n do largo = largo + d(t[k], t[k % n + 1]) end
	return t, largo
end

-- 1.5.3 (Desuello.lua, la vuelta de caza): el mismo orden corto para unas
-- pocas paradas ({ wx, wy }), de una vez (en una corrutina propia que se
-- termina aquí mismo: con pocas paradas no pasa de un par de ms).
-- -> orden { índices }, largo | nil
function Ruta.Ordenar(lista, desdeX, desdeY)
	if type(lista) ~= "table" or #lista == 0 then return nil end
	if #lista == 1 then return { 1 }, 0 end
	local co = coroutine.create(function() return ordenar(lista, desdeX, desdeY, GetTime()) end)
	local ok, t, largo
	repeat
		inicioCuadro, limite = reloj(), PRESUPUESTO
		ok, t, largo = coroutine.resume(co)
		if not ok then return nil end
	until coroutine.status(co) == "dead"
	return t, largo
end

local function terminar(nueva)
	trabajo = nil
	if motor then motor:Hide() end
	if nueva then ruta = nueva end
	R.Avisar("ruta")
	if Ruta.alListo then
		local fn = Ruta.alListo
		Ruta.alListo = nil
		N.LlamarProtegido(fn, ruta)
	end
end

-- 1.4.7 (O62): en combate el cálculo espera (nada pesado en combate) y sigue
-- solo al terminar la pelea: el motor de OnUpdate no se apaga, solo no avanza.
local function enCombate()
	return (InCombatLockdown and InCombatLockdown()) or N.SiJuego(rawget(_G, "UnitAffectingCombat"), "player") and true or false
end
Ruta.EnCombate = enCombate

local function avanzarCalculo()
	if not trabajo then return end
	if enCombate() then return end
	-- 1.5.7 (H3): el cuadro de trabajo de fondo es uno para todo Alfa (N.Tarea, Alfa_Nucleo/Reloj.lua)
	local Tr = N.Tarea
	limite = Tr and Tr.Limite and Tr.Limite(PRESUPUESTO, MINIMO) or PRESUPUESTO
	local tt = Tr and Tr.Abrir and Tr.Abrir()
	inicioCuadro = reloj()
	local ok, err = coroutine.resume(trabajo.co)
	if Tr and Tr.Cerrar then Tr.Cerrar(tt) end
	if not ok then
		-- El cálculo falló: la página deja de decir "Calculando…" (sin ruta nueva).
		Ruta.alListo = nil
		terminar(nil)
		error(err, 0)
	end
	if coroutine.status(trabajo.co) == "dead" then terminar(trabajo.resultado) end
end

---------------------------------------------------------------------------
-- Crear
---------------------------------------------------------------------------
-- La zona donde estás (su mapa), o nil.
function Ruta.ZonaActual()
	local mapID = R.PosicionJugador()
	return mapID
end

-- Los recursos de un tipo que hay en una zona: { { clave, nombre, cuenta }, ... }
function Ruta.RecursosEn(mapID, tipo)
	local out, porG = {}, {}
	local idx = mapID and R.IndiceSiHay(mapID)
	if not idx then return out end
	for i = 1, idx.n do
		local g = idx.g[i]
		if M.GRUPOS[g].tipo == tipo and R.ParaRuta(idx, i) then porG[g] = (porG[g] or 0) + 1 end
	end
	for g, n in pairs(porG) do out[#out + 1] = { clave = M.GRUPOS[g].clave, nombre = R.Nombre(g), cuenta = n, g = g } end
	table.sort(out, function(a, b) return a.nombre < b.nombre end)
	return out
end

-- 1.4.0 (plan 73): las `n` paradas más cercanas a (px, py), en su orden de
-- la lista (para el circuito corto).
local function lasMasCercanas(lista, n, px, py)
	if not (n and px and #lista > n) then return lista end
	local orden = {}
	for k, p in ipairs(lista) do
		local dx, dy = p.wx - px, p.wy - py
		-- (R56: una parada que suele estar vacía queda «más lejos»)
		local peso = p.peso or 1
		orden[k] = { p = p, d = (dx * dx + dy * dy) / (peso * peso) }
	end
	table.sort(orden, function(a, b) return a.d < b.d end)
	local out = {}
	for k = 1, n do out[k] = orden[k].p end
	return out
end
Ruta.MasCercanas = lasMasCercanas

-- 1.5.5 (PL13): cuántas paradas tendría la ruta de ese tipo y recurso en `mapID` (sin
-- armarla): 0 si la base de Recolección no tiene puntos ahí. Ruta.Crear pide al menos
-- Ruta.MIN_PARADAS; quien elige zona mira antes (Llevar.lua, Ll.ZonaConLugares).
Ruta.MIN_PARADAS = 3
function Ruta.Cuantos(tipo, recurso, mapID)
	if not mapID then return 0 end
	local idx = R.IndiceSiHay(mapID)
	local b = R.Limites(mapID)
	if not (idx and b) then return 0 end
	return #paradas(idx, b, tipo, recurso, JUNTAR)
end

-- Arma la ruta en la zona `mapID` (o la tuya) con el tipo y recurso
-- elegidos. alListo(ruta) cuando termina. -> true | false, motivo
-- op (1.4.0): { cerca = n (solo las n paradas más cercanas a ti), deGuia = true
-- (la pidió un paso de guía: al cambiar de paso se suelta sin decir nada) }
function Ruta.Crear(tipo, recurso, mapID, alListo, op)
	op = op or {}
	mapID = mapID or Ruta.ZonaActual()
	if not mapID then return false, L["No sé en qué zona estás."] end
	if R.CargarBase then R.CargarBase(true) end -- (O60: lo pidió el jugador: los puntos ya)
	local idx = R.IndiceSiHay(mapID)
	local b = R.Limites(mapID)
	if not (idx and b) then return false, L["No hay nodos conocidos en esta zona."] end
	local radio = JUNTAR
	local lista = paradas(idx, b, tipo, recurso, radio)
	while #lista > MAX_PARADAS do
		radio = radio * 1.5
		lista = paradas(idx, b, tipo, recurso, radio)
	end
	if #lista < Ruta.MIN_PARADAS then
		return false, L["Hacen falta al menos 3 lugares distintos de ese recurso en la zona."]
	end
	Ruta.Detener()
	local C = N.Cliente
	local c, px, py = C.PosicionJugador()
	if c ~= b.c then px, py = nil, nil end
	local total = #lista
	lista = lasMasCercanas(lista, op.cerca, px, py)
	local desde = GetTime()
	local co = coroutine.create(function()
		local t, largo = ordenar(lista, px, py, desde)
		local nueva = { mapa = mapID, c = b.c, tipo = tipo, recurso = recurso, n = #t, x = {}, y = {}, wx = {}, wy = {},
			g = {}, cuenta = {}, largo = largo, siguiente = 1, guiando = false, creada = time(),
			total = total, deGuia = op.deGuia and true or nil }
		for k, v in ipairs(t) do
			local p = lista[v]
			nueva.x[k], nueva.y[k], nueva.wx[k], nueva.wy[k], nueva.g[k], nueva.cuenta[k] = p.x, p.y, p.wx, p.wy, p.g, p.n
		end
		trabajo.resultado = nueva
	end)
	trabajo = { co = co }
	Ruta.alListo = alListo
	if not motor then
		motor = CreateFrame("Frame", nil, UIParent)
		motor:SetScript("OnUpdate", N.Protegido(avanzarCalculo))
	end
	motor:Show()
	R.Avisar("ruta")
	avanzarCalculo()
	return true
end

---------------------------------------------------------------------------
-- Guiar con la flecha del motor
---------------------------------------------------------------------------
local function etiqueta(k)
	local nombre = R.Nombre(ruta.g[k])
	if (ruta.cuenta[k] or 1) > 1 then nombre = L["%s y %d más"]:format(nombre, ruta.cuenta[k] - 1) end
	return L["Ruta %d/%d: %s"]:format(k, ruta.n, nombre)
end

local function apuntar(k)
	if not ruta or ruta.n == 0 then return end
	ruta.siguiente = k
	local V = N.Viaje
	if V and V.Destino then
		ruta.objetivo = V.Destino(ruta.mapa, ruta.x[k] * 100, ruta.y[k] * 100, etiqueta(k))
		-- 1.5.5 (NAV6, docs/notas-1.5.5/seguir.md): la flecha vuelve a la guía cuando la guía
		-- avanza y ya no vas hacia lo puesto a mano (llegaste o llevas 2 min sin acercarte): una
		-- vuelta para juntar que pediste tú se soltaba así en cuanto la guía avanzaba estando tú
		-- en un nodo. Retenida, solo la sueltas tú (Detener, otro destino). La que pidió un paso
		-- de guía (deGuia) sí se va con su paso.
		if ruta.objetivo and not ruta.deGuia and V.Retener then V.Retener(ruta.objetivo) end
	end
	R.Avisar("ruta")
end
Ruta.Apuntar = function(k) return apuntar(k) end

-- 1.3.9: el clic en la flecha (N.Viaje.OtroLugar) pasa a la
-- siguiente parada libre mientras esta ruta guía; se suelta al parar.
local gancho
gancho = {
	disponible = function()
		local V = N.Viaje
		return ruta ~= nil and ruta.guiando and ruta.objetivo ~= nil and V and V.DestinoActual and V.DestinoActual() == ruta.objetivo or false
	end,
	ir = function()
		if not (ruta and ruta.guiando) then return false end
		local k = ruta.siguiente
		ruta.vacio = ruta.vacio or {}
		ruta.vacio[k] = GetTime()
		ruta.llegada = nil
		local Ruta_ = Ruta
		local sig = Ruta_.SiguienteLibre(k)
		N.Imprimir(L["Voy al siguiente (%d de %d)."]:format(sig, ruta.n))
		Ruta_.Apuntar(sig)
		return true
	end,
}
local ganchoAntes
-- (1.5.0: la ranura de N.Viaje, la que lee la flecha: motor/Alfa/Viaje/Seguir.lua)
local function tomarGancho()
	local V = N.Viaje
	if type(V) ~= "table" then return end
	if V.OtroLugar ~= gancho then ganchoAntes = V.OtroLugar end
	V.OtroLugar = gancho
end
local function soltarGancho()
	local V = N.Viaje
	if type(V) == "table" and V.OtroLugar == gancho then V.OtroLugar = ganchoAntes end
	ganchoAntes = nil
end
Ruta.Gancho = gancho

local function parar(silencio)
	soltarGancho()
	if vigia then
		vigia:Cancel()
		vigia = nil
	end
	if not ruta then return end
	local V = N.Viaje
	if ruta.guiando and ruta.objetivo and V and V.DestinoActual and V.DestinoActual() == ruta.objetivo and V.Soltar then
		V.Soltar()
	end
	ruta.guiando, ruta.objetivo = false, nil
	if not silencio then R.Avisar("ruta") end
end

-- 1.3.9 (oficios): puntos vacíos. Al llegar a una parada (CERCA yardas) y no
-- recolectar ahí en ESPERA segundos (o si te vas sin recolectar), queda
-- «vacía» VACIO segundos (lo que tarda en volver a salir) y la flecha pasa a
-- la siguiente libre; lo que recolectas también queda así. Lo dice:
-- «Aquí no hay ahora; voy al siguiente (3 de 12)».
local VACIO, ESPERA, CERCA = 15 * 60, 8, 30
Ruta.VACIO, Ruta.ESPERA, Ruta.CERCA = VACIO, ESPERA, CERCA

-- 1.4.3 (plan 7): lo que tarda en volver ese tipo de nodo, si ya lo mediste (R.Reaparece).
local function espera(k)
	local gr = ruta.g and M.GRUPOS[ruta.g[k] or 0]
	return gr and R.Reaparece and R.Reaparece(gr.clave, VACIO) or VACIO
end
Ruta.Espera = function(k) return ruta and espera(k) or VACIO end

local function libre(k, ahora)
	local t = ruta.vacio and ruta.vacio[k]
	return not t or ahora - t >= espera(k)
end

-- La siguiente parada libre después de k (con todas vacías, la que lleva más tiempo así).
local function siguienteLibre(k)
	local ahora = GetTime()
	for paso = 1, ruta.n do
		local j = (k + paso - 1) % ruta.n + 1
		if j ~= k and libre(j, ahora) then return j end
	end
	local mejor, viejo = k % ruta.n + 1, math.huge
	for j = 1, ruta.n do
		local t = ruta.vacio and ruta.vacio[j] or 0
		if j ~= k and t < viejo then mejor, viejo = j, t end
	end
	return mejor
end
Ruta.SiguienteLibre = function(k) return ruta and siguienteLibre(k or ruta.siguiente or 1) end
function Ruta.Vacia(k)
	return ruta ~= nil and not libre(k, GetTime())
end

-- motivo: "vacio" (lo dice) | "recolectado" | nil
local function avanzar(motivo)
	if not (ruta and ruta.guiando) then return end
	local k = ruta.siguiente
	ruta.vacio = ruta.vacio or {}
	ruta.vacio[k] = GetTime()
	ruta.llegada = nil
	-- 1.5.0 (R56): se recuerda (otra vez pesa menos); recolectar ahí lo devuelve.
	if motivo == "vacio" and R.AnotarVacio then R.AnotarVacio(ruta.mapa, ruta.wx[k], ruta.wy[k])
	elseif motivo == "recolectado" and R.AnotarLleno then R.AnotarLleno(ruta.mapa, ruta.wx[k], ruta.wy[k]) end
	local sig = siguienteLibre(k)
	if motivo == "vacio" then N.Imprimir(L["Aquí no hay ahora; voy al siguiente (%d de %d)."]:format(sig, ruta.n)) end
	apuntar(sig)
end
Ruta.Avanzar = avanzar

local function vigilar()
	if not (ruta and ruta.guiando) then return parar(true) end
	local V = N.Viaje
	-- La flecha pasó a otra cosa: la ruta deja de guiar.
	if ruta.objetivo and V and V.DestinoActual and V.DestinoActual() ~= ruta.objetivo then
		ruta.objetivo = nil
		local deGuia = ruta.deGuia
		parar()
		-- 1.4.0: la que pidió un paso de guía se suelta callada al cambiar de paso.
		if not deGuia then N.Imprimir(L["La flecha ya no sigue tu ruta para juntar."]) end -- 1.3.6: sin «farmeo»
		return
	end
	local C = N.Cliente
	local c, px, py = C.PosicionJugador()
	if c and c == ruta.c then
		local k = ruta.siguiente
		local dx, dy = ruta.wx[k] - px, ruta.wy[k] - py
		local dd = dx * dx + dy * dy
		if dd <= CERCA * CERCA then
			-- Llegaste: si no recolectas aquí en un rato, está vacía (recolectando, se espera).
			local ahora = GetTime()
			if not ruta.llegada then
				ruta.llegada = ahora
			else
				local lanzando = N.SiJuego(rawget(_G, "UnitCastingInfo"), "player")
				-- 1.3.9: peleando con un bicho junto al nodo tampoco está vacío.
				local peleando = (InCombatLockdown and InCombatLockdown()) or N.SiJuego(rawget(_G, "UnitAffectingCombat"), "player")
				if lanzando or peleando then ruta.llegada = ahora
				elseif ahora - ruta.llegada >= ESPERA then avanzar("vacio") end
			end
		elseif ruta.llegada and dd > (CERCA * 1.6) * (CERCA * 1.6) then
			-- Te fuiste sin recolectar: también cuenta como vacía.
			avanzar("vacio")
		end
	end
end

-- Empieza a guiar desde la parada más cercana a ti.
function Ruta.Guiar()
	if not ruta or ruta.n == 0 or trabajo then return false end
	local C = N.Cliente
	local c, px, py = C.PosicionJugador()
	local k = ruta.siguiente or 1
	if c and c == ruta.c then
		local mejor = math.huge
		for j = 1, ruta.n do
			local dx, dy = ruta.wx[j] - px, ruta.wy[j] - py
			local dd = dx * dx + dy * dy
			if dd < mejor then k, mejor = j, dd end
		end
	end
	ruta.guiando = true
	apuntar(k)
	tomarGancho()
	if not vigia then vigia = N.Ticker("recoleccion.ruta", 0.5, vigilar) end
	-- cierra las ventanas de Alfa y muestra el seguimiento (1.4.0: no si la pidió el paso de guía que ya sigues)
	if N.EmpezarRuta and not ruta.deGuia then N.EmpezarRuta() end
	return true
end

function Ruta.Detener() parar() end

function Ruta.Borrar()
	parar(true)
	ruta = nil
	R.Avisar("ruta")
end

-- Deteccion.lua: recolectaste en (x, y) de mapID; si es la parada a la que
-- vas (o casi), pasa a la siguiente.
function Ruta.Recolectado(mapID, x, y)
	if not (ruta and ruta.guiando and mapID == ruta.mapa) then return end
	local b = R.Limites(mapID)
	if not b then return end
	local _, wx, wy = R.AlMundo(b, x, y)
	local k = ruta.siguiente
	local dx, dy = ruta.wx[k] - wx, ruta.wy[k] - wy
	if dx * dx + dy * dy <= RECOLECTADO * RECOLECTADO then avanzar("recolectado") end
end

-- Un clic en un pin del mapa: la flecha va ahí (sin ruta).
function Ruta.LlevarA(mapID, x, y, nombre)
	local V = N.Viaje
	if not (V and V.Destino and mapID and x and y) then return end
	if ruta and ruta.guiando then parar() end
	return V.Destino(mapID, x * 100, y * 100, nombre) -- (1.5.3: el destino, para quien lo sigue)
end

-- Texto de la ruta: "24 paradas · 4.2 km · ~10 min a pie (6 min montado)".
function Ruta.Resumen(r)
	r = r or ruta
	if not (r and r.n and r.n > 0) then return nil end
	local dist = N.Viaje.Distancia and N.Viaje.Distancia(r.largo) or (floor(r.largo + 0.5) .. " yd")
	local pie = max(1, floor(segundos(r.largo, "pie") / 60 + 0.5))
	local montado = max(1, floor(segundos(r.largo, "montado") / 60 + 0.5))
	return L["%d paradas · %s · unos %d min a pie (%d montado)"]:format(r.n, dist, pie, montado)
end

-- 1.4.3 (plan 58): cuánto rinde una vuelta: lo que tarda (montado, con unos
-- RECOGER s por parada) y cuántos nodos por hora te deja, sin pasarte de lo
-- que tardan en volver (R.Reaparece: lo que mediste o los 8 minutos).
-- -> texto, minutosVuelta, nodosPorHora | nil
Ruta.RECOGER = 3
function Ruta.Estimado(r)
	r = r or ruta
	if not (r and r.n and r.n > 0 and r.largo) then return nil end
	local seg = segundos(r.largo, "montado") + r.n * Ruta.RECOGER
	-- El nodo que más se repite manda en cuánto tarda la vuelta en estar lista otra vez.
	local cuantos, clave = {}, nil
	for k = 1, r.n do
		local gr = M.GRUPOS[r.g[k] or 0]
		if gr then
			cuantos[gr.clave] = (cuantos[gr.clave] or 0) + 1
			if not clave or cuantos[gr.clave] > cuantos[clave] then clave = gr.clave end
		end
	end
	local vuelve = (R.Reaparece and R.Reaparece(clave, 8 * 60)) or 8 * 60
	local ciclo = math.max(seg, vuelve)
	local porHora = floor(r.n * 3600 / ciclo + 0.5)
	local minutos = math.max(1, floor(seg / 60 + 0.5))
	local texto = L["Cada vuelta: unos %d min montado, con lo que tardas en recoger. Pasas por unos %d lugares por hora (no todos tienen nodo a la vez)."]:format(minutos, porHora)
	if seg < vuelve then
		texto = texto .. " " .. L["Si la acabas antes de %d min, los primeros aún no vuelven: date otra vuelta por la zona o haz otra cosa."]:format(floor(vuelve / 60 + 0.5))
	end
	return texto, minutos, porHora
end
