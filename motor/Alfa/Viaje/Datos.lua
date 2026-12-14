-- Alfa - Viaje: la red de viaje propia (1.4.9). toxic3000 / La Jauría. GPL-3.0.
--
-- Lee src/Alfa_Viajes (lo arma tools/viajes.py; formato en su cabecera y en
-- docs/notas-1.4.9/base.md). El paquete se carga la primera vez que algo pide
-- una ruta (nunca en combate) y cada archivo entrega su texto con V.Agregar.
-- La red (nodos, vuelos, transportes, portales, posadas, hechizos) se arma de una
-- vez al primer uso: son unas 600 líneas. La red a pie (Caminos.lua, ~1200
-- puntos y ~17 mil vueltas) se arma aparte, la primera vez que alguien pide un
-- camino, en pedazos de pocos ms por cuadro (P.PrepararCaminos).
--
--   V.Agregar(tipo, texto)   lo llaman los archivos del paquete
--   V.Cargar() -> bool       V.Listo() -> bool        V.Motivo() -> por qué no está
--   V.Nodo(id) -> { id, c, wx, wy, faccion, faction, clase, nombre, map, x, y } | nil
--   V.Camino(c, x1, y1, x2, y2) -> { x, y, x, y, ... }, yardas | nil, motivo

local V, B = AlfaViaje, AlfaBase
local P = V._p

local type, tonumber, pairs, ipairs, pcall, rawget = type, tonumber, pairs, ipairs, pcall, rawget
local gmatch, match, floor, sqrt, huge = string.gmatch, string.match, math.floor, math.sqrt, math.huge
local coroutine = coroutine

V.ADDON = "Alfa_Viajes"
V.ESQUEMA = 1
V.TIPOS = { "nodos", "vuelos", "transportes", "portales", "posadas", "hechizos", "puntos", "lados", "vueltas" }

local crudo, esquema = {}, nil
local cargado, intentado, motivo = false, false, nil
local red -- la red armada (P.Red)
-- 1.7.2 (6): el paquete leído y la red armada bajo la pantalla de carga, sin que nadie lo haya pedido aún (P.Precargar).
local callado, armada = false, nil

local function revisar()
	if callado then return end
	if esquema ~= V.ESQUEMA then cargado = false return end
	for _, t in ipairs(V.TIPOS) do
		if not crudo[t] then cargado = false return end
	end
	cargado = true
	motivo = nil
end

function V.Agregar(tipo, texto)
	if type(tipo) ~= "string" or type(texto) ~= "string" then return end
	if tipo == "esquema" then
		esquema = tonumber(match(texto, "%d+"))
		revisar()
		return
	end
	crudo[tipo] = texto
	red, armada = nil, nil
	revisar()
end

function V.Listo() return cargado end
function V.Motivo() return motivo end

-- Los motivos de LoadAddOn con los que vale volver a intentar más tarde.
local REINTENTAR = { DISABLED = true, DEP_DISABLED = true, DEP_MISSING = true, NOT_DEMAND_LOADED = true, ERROR = true, SIN_RESPUESTA = true }

function V.Cargar()
	if cargado then return true end
	if P.EnCombate() then
		motivo = motivo or "COMBATE"
		return false
	end
	if intentado then return false end
	intentado = true
	local t0 = P.Reloj()
	if callado then callado = false revisar() end -- (ya está en memoria)
	local C = rawget(_G, "C_AddOns")
	local f = (C and C.LoadAddOn) or rawget(_G, "LoadAddOn")
	if type(f) ~= "function" and not cargado then
		motivo = "SIN_CARGADOR"
		return false
	end
	local ok, bien, por = true, true, nil
	if not cargado then ok, bien, por = pcall(f, V.ADDON) end
	if not ok then
		motivo = "ERROR"
	elseif not cargado then
		motivo = (type(por) == "string" and por) or (bien and (esquema ~= V.ESQUEMA and "ESQUEMA" or "INCOMPLETO")) or "SIN_RESPUESTA"
	end
	P.medidas.cargar = P.Reloj() - t0
	if not cargado and REINTENTAR[motivo] then intentado = false end
	-- 1.5.0 (carga contra la 1.4.6): el paquete se carga solo cuando hace falta una ruta;
	-- quien mostraba algo sin él (los vuelos por aprender del mapa) se rehace al llegar.
	if cargado and B.Emitir then B.Intentar("viajes.listos", B.Emitir, "ALFA_VIAJES_LISTOS") end
	if cargado and P.Cuenta then
		local d = P.Cuenta()
		if d then d.usada = true end -- (1.7.2: la próxima vez, bajo la pantalla de carga)
	end
	return cargado
end

-- 1.7.2 (6): leer el paquete y armar la red (~15 ms de un jalón) mientras el juego enseña su pantalla de carga, si la vez
-- pasada se usó; antes caía en el primer segundo de juego. V.Listo() sigue en falso hasta que alguien pida V.Cargar().
-- -> bool (quedó en memoria)
function P.Precargar()
	if cargado or callado or intentado then return callado end
	local C = rawget(_G, "C_AddOns")
	local f = (C and C.LoadAddOn) or rawget(_G, "LoadAddOn")
	if type(f) ~= "function" then return false end
	callado = true
	B.Intentar("viaje.cargar", f, V.ADDON) -- (1.7.8: la falla se anota)
	local completo = esquema == V.ESQUEMA
	for _, t in ipairs(V.TIPOS) do completo = completo and crudo[t] ~= nil end
	if not completo then callado = false return false end
	local ok, r = pcall(P.ArmarRed)
	armada = ok and r or nil
	return true
end
do
	local quedan = 3 -- (si el juego no lo da con su propio addon, con los dos que siguen)
	B.Evento("ADDON_LOADED", function(_, nombre)
		if quedan == 0 or nombre == V.ADDON then return end
		if not B.Cargado() or B.Conectado() then return end
		local d = P.Cuenta and P.Cuenta()
		if not (d and d.usada) then return end
		quedan = quedan - 1
		if P.Precargar() or quedan == 0 then d.usada, quedan = nil, 0 end
	end)
end

-- El banco y /alfa viaje: vuelve a intentar desde cero.
function P.OlvidarCarga()
	crudo, esquema, cargado, intentado, motivo, red = {}, nil, false, false, nil, nil
	callado, armada = false, nil
	P.caminos, P.armandoCaminos = nil, nil
	if P.OlvidarAnclas then P.OlvidarAnclas() end -- (1.5.8)
end

---------------------------------------------------------------------------
-- La red
---------------------------------------------------------------------------
local function punto(s)
	local c, x, y = match(s or "", "^(%-?%d+),(%-?[%d.]+),(%-?[%d.]+)$")
	if not c then return nil end
	return { c = tonumber(c), wx = tonumber(x), wy = tonumber(y) }
end
P.LeerPunto = punto

local function lineas(texto, fn)
	for linea in gmatch(texto or "", "[^\n]+") do
		local id, resto = match(linea, "^(%d+)\t(.*)$")
		if id then fn(tonumber(id), resto) end
	end
end

local function partes(s)
	local t = {}
	for p in gmatch(s .. ";", "([^;]*);") do t[#t + 1] = p end
	return t
end

local function armarRed()
	local t0 = P.Reloj()
	local r = { nodos = {}, lista = {}, vuelos = {}, transportes = {}, portales = {}, posadas = {}, hechizos = {}, elevadores = {},
		ocultos = {} }
	lineas(crudo.nodos, function(id, s)
		local f = partes(s)
		local n = { id = id, c = tonumber(f[1]), wx = tonumber(f[2]), wy = tonumber(f[3]), faccion = tonumber(f[4]) or 3,
			clase = (f[5] == "D") and "DRUID" or nil, neutralDatos = (f[6] == "N") or nil } -- (1.5.8: de un pueblo neutral)
		if n.c and n.wx and n.wy then
			n.faction = n.faccion
			r.nodos[id] = n
			r.lista[#r.lista + 1] = n
		end
	end)
	lineas(crudo.vuelos, function(a, s)
		local d = {}
		for b, y in gmatch(s, "(%d+),(%d+)") do d[tonumber(b)] = tonumber(y) end
		r.vuelos[a] = d
	end)
	local KIND = { "barco", "zepelin", "tranvia" }
	local rondas = {}
	lineas(crudo.transportes, function(id, s)
		local f = partes(s)
		local a, b = punto(f[4]), punto(f[5])
		if a and b then
			local t = { id = id, tipo = KIND[tonumber(f[1])] or "barco", periodo = (tonumber(f[2]) or 0) / 1000,
				faccion = tonumber(f[3]) or 3, a = a, b = b, viaje = tonumber(f[6]) }
			-- 1.5.4: una nave de tres o más paradas (una ronda, siempre en el mismo sentido) llega
			-- en pares de una parada a la siguiente: de b a a se da la vuelta entera (f[7]).
			local vuelta, ronda = tonumber(f[7]), tonumber(f[8])
			-- 1.5.5 (opcionales al final): la altura donde se aborda en cada lado (la flecha camina a
			-- ese piso: lo alto de la torre de una nave), el área del juego de cada parada (su nombre
			-- con C_Map.GetAreaInfo, sin haberla pisado) y, si Forever lo reemplazó, la ronda que lo
			-- reemplaza: va oculto (r.ocultos) hasta que Alfa lo ve correr (Aprende.lua, «directo»).
			a.z, b.z = tonumber(f[9]), tonumber(f[10])
			t.areaA, t.areaB = tonumber(f[11]), tonumber(f[12])
			local oculto = tonumber(f[13])
			if oculto then
				t.oculto = oculto
				r.ocultos[#r.ocultos + 1] = t
			else
				if ronda and vuelta and t.viaje then
					t.ronda, t.viajeDe = ronda, { a = t.viaje, b = vuelta }
					local l = rondas[ronda]
					if not l then l = {} rondas[ronda] = l end
					l[#l + 1] = t
				end
				r.transportes[#r.transportes + 1] = t
			end
		end
	end)
	-- Los pares de una ronda: de b se sale en el par que sigue (donde b es su a: la misma
	-- salida de la nave) y de b a a se para en medio en cada parada de los otros pares.
	local function igual(p, q) return p.c == q.c and p.wx == q.wx and p.wy == q.wy end
	for _, l in pairs(rondas) do
		for _, t in ipairs(l) do
			t.hermanos = l
			for _, o in ipairs(l) do
				if o ~= t and igual(o.a, t.b) then t.sigue = o end
			end
		end
		for _, t in ipairs(l) do
			local en, o, n = {}, t.sigue, 0
			while o and o ~= t and not igual(o.b, t.a) and n < #l do
				en[#en + 1] = o.b
				o, n = o.sigue, n + 1
			end
			t.pasaPor = en -- (de b a a, en orden)
		end
	end
	lineas(crudo.portales, function(id, s)
		local f = partes(s)
		local a, b = punto(f[1]), punto(f[2])
		if a and b then r.portales[#r.portales + 1] = { id = id, a = a, b = b, nivel = tonumber(f[3]) or 0 } end
	end)
	lineas(crudo.posadas, function(id, s)
		local p = punto(s)
		if p then p.id = id r.posadas[#r.posadas + 1] = p end
	end)
	lineas(crudo.hechizos, function(id, s)
		local f = partes(s)
		local p = punto(f[1])
		if p then
			p.id, p.reactivo = id, tonumber(f[2]) or 0
			r.hechizos[#r.hechizos + 1] = p
		end
	end)
	-- 1.5.0: los elevadores (lugar, sus dos pisos y lo que tardan); un paquete viejo no los trae.
	lineas(crudo.elevadores, function(id, s)
		local f = partes(s)
		local p = punto(f[1])
		local abajo, arriba = tonumber(f[2]), tonumber(f[3])
		if p and abajo and arriba then
			p.id, p.abajo, p.arriba, p.segundos, p.objeto = id, abajo, arriba, tonumber(f[4]) or 15, tonumber(f[5])
			r.elevadores[#r.elevadores + 1] = p
		end
	end)
	-- (1.5.8: las caminatas medidas, Andar.lua, se arman aparte y en pedazos: P.Anclas)
	P.medidas.red = P.Reloj() - t0

	P.medidas.nodos = #r.lista
	return r
end

P.ArmarRed = armarRed

-- 1.5.4: lo que dura el viaje de un transporte saliendo de `lado` (una ronda: de a, a la
-- parada siguiente; de b, la vuelta entera) | nil.
function P.ViajeDe(t, lado)
	if type(t) ~= "table" then return nil end
	local d = t.viajeDe
	return d and d[lado] or t.viaje
end

-- 1.5.4: el transporte y el lado de donde de verdad sale la nave desde `lado` (en una
-- ronda, salir de b es la salida del par que sigue, de su lado a).
function P.SalidaDe(t, lado)
	if type(t) == "table" and lado == "b" and t.sigue then return t.sigue, "a" end
	return t, lado
end

-- 1.5.8 (planificador): los pueblos neutrales. Gadgetzan, Bahía del Botín, Vista Eterna, el Claro
-- de la Luna, el Bastión Cenarion, la Capilla de la Esperanza de la Luz, el Puerto de Torio y el puerto
-- del este de Forever tienen un maestro de vuelo de cada facción; antes el de la otra hacía de «pueblo
-- enemigo» (la flecha avisaba «Pueblo enemigo: Gadgetzan» y los Senderos lo rodeaban). Un maestro de
-- vuelo de una facción con otro de la otra (o de las dos) a NEUTRAL_YD yardas o menos en el mismo
-- continente es de un pueblo neutral: n.neutral = true. Quien busque pueblos enemigos
-- (Seguir.lua, Senderos.lua) usa P.PuebloEnemigo(n, otro). (Los pueblos de bandos distintos más
-- cercanos entre sí, Nethergarde y Rocal, Costasur y Molino Tarren, están a más de 600 yd.)
-- La marca viene en los datos (Nodos.lua, «N»: tools/viajes.py, la misma regla); aquí se vuelve a mirar
-- para los maestros de vuelo que Alfa aprende en el juego y un paquete viejo sin la marca.
local NEUTRAL_YD = 400
function P.MarcarNeutrales(r)
	local l = r and r.lista
	if type(l) ~= "table" then return end
	local lejos2 = NEUTRAL_YD * NEUTRAL_YD
	for i = 1, #l do
		local n = l[i]
		n.neutral = n.neutralDatos or (n.faccion == 3) or nil
		if not n.neutral and (n.faccion == 1 or n.faccion == 2) then
			for j = 1, #l do
				local o = l[j]
				if o ~= n and o.c == n.c and o.faccion ~= n.faccion and (o.faccion == 3 or o.faccion == 3 - n.faccion)
					and (o.wx - n.wx) ^ 2 + (o.wy - n.wy) ^ 2 <= lejos2 then
					n.neutral = true
					break
				end
			end
		end
	end
end

-- ¿El maestro de vuelo n es un pueblo de la facción `otro` (la que no es la tuya)? Los de un pueblo
-- neutral, no. -> bool
function P.PuebloEnemigo(n, otro)
	return type(n) == "table" and n.faccion == otro and not n.neutral and n.wx ~= nil and true or false
end

-- La red (con lo aprendido encima: Aprende.lua) | nil si el paquete no está.
function P.Red()
	if not V.Cargar() then return nil end
	if not red then
		local primera = not P.redArmada
		red, armada = armada or armarRed(), nil
		P.redArmada = true
		if P.MezclarAprendido then P.MezclarAprendido(red) end
		P.MarcarNeutrales(red)
		if primera and P.AlArmar then P.AlArmar() end
	end
	return red
end

-- Lo aprendido cambió (un nodo nuevo, un barco de Forever): se vuelve a mezclar.
function P.RedCambio()
	if red and P.MezclarAprendido then
		red = armarRed()
		P.MezclarAprendido(red)
		P.MarcarNeutrales(red)
	end
	P.Olvidar()
end

-- Un maestro de vuelo (sin texto del juego: el nombre lo pone lo aprendido).
function V.Nodo(id)
	id = tonumber(id)
	local r = id and P.Red()
	local n = r and r.nodos[id]
	if not n then return nil end
	if n.map == nil then
		n.map = false
		local C = rawget(_G, "C_Map")
		local cv = rawget(_G, "CreateVector2D")
		if C and C.GetMapPosFromWorldPos then
			local v = type(cv) == "function" and cv(n.wx, n.wy) or { x = n.wx, y = n.wy }
			local ok, ui, pos = pcall(C.GetMapPosFromWorldPos, n.c, v)
			if ok and type(ui) == "number" and type(pos) == "table" then
				local x, y
				if type(pos.GetXY) == "function" then x, y = pos:GetXY() else x, y = pos.x, pos.y end
				x, y = P.Numero(x), P.Numero(y)
				if x and y then n.map, n.x, n.y = ui, floor(x * 10000 + 0.5) / 100, floor(y * 10000 + 0.5) / 100 end
			end
		end
	end
	-- El nombre lo da el juego (el mapa del mundo lista sus maestros de vuelo), una vez por mapa.
	if not n.nombre and n.map and not P.nombresDe[n.map] then
		P.nombresDe[n.map] = true
		local T = rawget(_G, "C_TaxiMap")
		local ok, lista = false, nil
		if T and T.GetTaxiNodesForMap then ok, lista = pcall(T.GetTaxiNodesForMap, n.map) end
		for _, info in ipairs(ok and type(lista) == "table" and lista or {}) do
			local otro = type(info) == "table" and r.nodos[P.Numero(info.nodeID) or -1]
			local nombre = otro and info.name
			if nombre ~= nil and issecretvalue and issecretvalue(nombre) then nombre = nil end
			if otro and type(nombre) == "string" and nombre ~= "" then otro.nombre = nombre end
		end
	end
	n.name = n.nombre
	return n
end
P.nombresDe = {}

---------------------------------------------------------------------------
-- La red a pie (para caminos; la ruta no la necesita)
---------------------------------------------------------------------------
local TOPE_MS = 2 -- ms por cuadro al armarla (1.5.7, H3: y lo que deje el cuadro de todo Alfa, N.Tarea)
local MIN_MS = 0.5 -- 1.5.7 (H3): lo menos por cuadro aunque el resto de Alfa ya lo haya gastado
local limiteCaminos = TOPE_MS -- (los ms de este pedazo: el paso de PrepararCaminos los pone)
-- 1.5.7 (H3): el cuadro de trabajo de fondo es uno para todo Alfa (N.Tarea, Alfa_Nucleo/Reloj.lua; el
-- motor carga antes que el Núcleo: se busca al usarlo) | nil
local function tareaAlfa()
	local Nu = rawget(_G, "AlfaNucleo")
	local T = type(Nu) == "table" and Nu.Tarea
	return type(T) == "table" and type(T.Abrir) == "function" and T or nil
end

local function armarCaminos()
	local g = { c = {}, x = {}, y = {}, lados = {}, vueltas = {}, porC = {} }
	local n = 0
	local t0 = P.Reloj()
	local function ceder()
		if P.Reloj() - t0 > limiteCaminos then
			coroutine.yield()
			t0 = P.Reloj()
		end
	end
	for linea in gmatch(crudo.puntos or "", "[^\n]+") do
		local id, c, x, y = match(linea, "^(%d+)\t(%-?%d+),(%-?[%d.]+),(%-?[%d.]+)$")
		if id then
			id = tonumber(id)
			g.c[id], g.x[id], g.y[id] = tonumber(c), tonumber(x), tonumber(y)
			local l = g.porC[g.c[id]]
			if not l then l = {} g.porC[g.c[id]] = l end
			l[#l + 1] = id
			n = n + 1
			if n % 25 == 0 then ceder() end -- (1.5.7, H3: cada 25 líneas; con 200 un pedazo pasaba de 8 ms)
		end
	end
	for linea in gmatch(crudo.lados or "", "[^\n]+") do
		local a, resto = match(linea, "^(%d+)\t(.*)$")
		if a then
			a = tonumber(a)
			for b, y in gmatch(resto, "(%d+),(%d+)") do
				b, y = tonumber(b), tonumber(y)
				local la, lb = g.lados[a], g.lados[b]
				if not la then la = {} g.lados[a] = la end
				if not lb then lb = {} g.lados[b] = lb end
				la[b], lb[a] = y, y
			end
			n = n + 1
			if n % 25 == 0 then ceder() end -- (1.5.7, H3: cada 25 líneas; con 200 un pedazo pasaba de 8 ms)
		end
	end
	-- Las vueltas quedan en texto hasta que un camino las pide (P.Vuelta).
	for linea in gmatch(crudo.vueltas or "", "[^\n]+") do
		local a, b, resto = match(linea, "^(%d+)>(%d+)\t(.*)$")
		if a then
			g.vueltas[a .. ">" .. b] = resto
			n = n + 1
			if n % 50 == 0 then ceder() end
		end
	end
	return g
end

-- 1.5.0 (oleada 3, lo pidió Alfa_Mundo/Entradas.lua): la red a pie para otros módulos.
--   V.RedAPie(fn) -> { c, x, y, lados = { [a] = { [b] = yardas } } } | nil   (solo leer;
--   nil mientras se arma: fn() al terminar; en combate, lo ya armado o nil)
function V.RedAPie(fn)
	if InCombatLockdown and InCombatLockdown() then return P.caminos end
	local ok, g = pcall(P.PrepararCaminos, fn)
	return ok and g or nil
end

-- -> la red a pie | nil (todavía armándose: vuelve a preguntar; fn() al terminar)
function P.PrepararCaminos(fn)
	if P.caminos then
		if fn then fn() end
		return P.caminos
	end
	if not V.Cargar() then return nil end
	local tarea = P.armandoCaminos
	if not tarea then
		tarea = { co = coroutine.create(armarCaminos), avisar = {}, ms = 0 }
		P.armandoCaminos = tarea
	end
	if fn then tarea.avisar[#tarea.avisar + 1] = fn end
	local function paso()
		if P.armandoCaminos ~= tarea then return end
		local Tr = not P.sincrono and tareaAlfa() or nil
		limiteCaminos = Tr and Tr.Limite and Tr.Limite(TOPE_MS, MIN_MS) or TOPE_MS
		local tt = Tr and Tr.Abrir()
		local t0 = P.Reloj()
		local ok, g = coroutine.resume(tarea.co)
		tarea.ms = tarea.ms + (P.Reloj() - t0)
		if Tr then Tr.Cerrar(tt) end
		if not ok then
			P.armandoCaminos = nil
			if B.Error then B.Error(g) end
			return
		end
		if coroutine.status(tarea.co) == "dead" then
			P.caminos, P.armandoCaminos = g, nil
			P.medidas.caminos = tarea.ms
			for _, f in ipairs(tarea.avisar) do B.Intentar("viajes.caminosListos", f) end
			return
		end
		if B.PorPedazos and not P.sincrono then B.PorPedazos(paso) else paso() end
	end
	if not tarea.andando then
		tarea.andando = true
		paso()
	end
	return P.caminos
end

---------------------------------------------------------------------------
-- 1.5.8 (planificador): lo que se camina entre los lugares de la red, medido fuera del juego por el
-- mapa a pie (Andar.lua, tools/andar.py; un paquete viejo no lo trae: la recta x1,25). ~7600 caminatas:
-- armarlas de golpe eran ~25 ms en un cuadro (la primera ruta, al entrar), así que se arman en pedazos
-- de pocos ms por cuadro, como la red a pie (y nunca en combate). Mientras, el plan usa la recta x1,25;
-- al terminar sube P.version (el plan se vuelve a preguntar; el mismo camino conserva su avance).
--   P.Anclas([ya]) -> { c, x, y = { [id] }, porC = { [c] = { id... } }, clave = { [P.ClaveAncla] = id },
--                       d = { [id] = { [otro] = yardas } } (id < otro: es lo mismo de ida que de vuelta; 1.7.2, la mitad
--                       de memoria al entrar) } | nil (todavía no, o no hay)
--   ya = true: de una vez (el banco, las herramientas); P.sincrono también.
---------------------------------------------------------------------------
local anclas -- false: el paquete no las trae
local function armarAnclas(enPedazos)
	local an = { c = {}, x = {}, y = {}, porC = {}, clave = {}, d = {} }
	local t0, n = P.Reloj(), 0
	local function ceder()
		n = n + 1
		if enPedazos and n % 20 == 0 and P.Reloj() - t0 > limiteCaminos then
			coroutine.yield()
			t0 = P.Reloj()
		end
	end
	lineas(crudo.anclas, function(id, s)
		local p = punto(s)
		if p then
			an.c[id], an.x[id], an.y[id] = p.c, p.wx, p.wy
			local l = an.porC[p.c]
			if not l then l = {} an.porC[p.c] = l end
			l[#l + 1] = id
			an.clave[P.ClaveAncla(p.c, p.wx, p.wy)] = id
		end
		ceder()
	end)
	local d = an.d
	lineas(crudo.andar, function(a, s)
		local da = d[a]
		if not da then da = {} d[a] = da end
		for b, y in gmatch(s, "(%d+),(%d+)") do da[tonumber(b)] = tonumber(y) end -- (b > a: así lo escribe andar.py)
		ceder()
	end)
	return an
end

function P.Anclas(ya)
	if anclas ~= nil then return anclas or nil end
	if not (V.Listo() and crudo.anclas and crudo.andar and P.ClaveAncla) then
		if V.Listo() then anclas = false end
		return nil
	end
	if ya or P.sincrono then
		P.armandoAnclas = nil
		local t0 = P.Reloj()
		anclas = armarAnclas()
		P.medidas.anclas = P.Reloj() - t0
		return anclas
	end
	if P.armandoAnclas or P.EnCombate() then return nil end
	local tarea = { co = coroutine.create(function() return armarAnclas(true) end), ms = 0 }
	P.armandoAnclas = tarea
	local function paso()
		if P.armandoAnclas ~= tarea then return end
		if P.EnCombate() then
			if B.Despues then B.Despues(1, paso) end
			return
		end
		local Tr = tareaAlfa()
		limiteCaminos = Tr and Tr.Limite and Tr.Limite(TOPE_MS, MIN_MS) or TOPE_MS
		local tt = Tr and Tr.Abrir()
		local t0 = P.Reloj()
		local ok, an = coroutine.resume(tarea.co)
		tarea.ms = tarea.ms + (P.Reloj() - t0)
		if Tr then Tr.Cerrar(tt) end
		if not ok then
			P.armandoAnclas, anclas = nil, false
			if B.Error then B.Error(an) end
			return
		end
		if coroutine.status(tarea.co) == "dead" then
			P.armandoAnclas, anclas = nil, an
			P.medidas.anclas = tarea.ms
			P.version = (P.version or 0) + 1
			if P.Olvidar then P.Olvidar() end
			return
		end
		if B.PorPedazos then B.PorPedazos(paso) else paso() end
	end
	if B.PorPedazos then B.PorPedazos(paso) else paso() end
	return nil
end

-- 1.7.2 (21): lo que cuesta ir de un lugar de la red (maestro de vuelo, muelle, portal) a cada puerta de su pedazo del
-- mapa a pie, medido fuera del juego (Andar.lua, bloque «puertas»). Para V.MedirCaminatas, que antes contaba la recta a la
-- puerta aunque hubiera una sierra en medio. -> { [i de la puerta en g.ids] = costo, n = puertas } | nil (no es un lugar)
local PUERTAS_PASO = 2 -- (lo mismo que tools/andar.py)
local puertasDe
function P.PuertasDe(c, x, y)
	if not (V.Listo() and crudo.puertas) then return nil end
	if not puertasDe then
		puertasDe = {}
		-- (solo dónde empieza el de cada uno: se usan unos pocos)
		for pc, px, py, en in gmatch(crudo.puertas, "%d+\t(%d+),(%-?[%d%.]+),(%-?[%d%.]+);()") do
			puertasDe[P.ClaveAncla(tonumber(pc), tonumber(px), tonumber(py))] = en
		end
	end
	local k = P.ClaveAncla(c, x, y)
	local t = puertasDe[k]
	if type(t) == "number" then
		local s = match(crudo.puertas, "^[^\n]*", t)
		t = { n = 0 }
		for v in gmatch(s .. ",", "([^,]*),") do
			t.n = t.n + 1
			local v2 = tonumber(v)
			t[t.n] = v2 and v2 * PUERTAS_PASO or false
		end
		puertasDe[k] = t
	end
	return t
end

function P.OlvidarAnclas() anclas, P.armandoAnclas, puertasDe = nil, nil, nil end

-- El punto de la red a pie más cerca de (c, x, y) | nil
local function masCerca(g, c, x, y)
	local l = g.porC[c]
	if not l then return nil end
	local mejor, md = nil, huge
	for i = 1, #l do
		local id = l[i]
		local dx, dy = g.x[id] - x, g.y[id] - y
		local d = dx * dx + dy * dy
		if d < md then mejor, md = id, d end
	end
	return mejor, sqrt(md)
end

-- Los puntos del medio de a hacia b (de su vuelta guardada).
-- 1.5.0: las vueltas de un tramo se leen del texto una sola vez (antes, en
-- cada camino: con la flecha fuera del camino, uno cada 2 s y su basura).
local leidas = setmetatable({}, { __mode = "k" }) -- [g] = { [clave] = { x, y, ... } | false }
local function puntosDe(g, clave)
	local memo = leidas[g]
	if not memo then memo = {} leidas[g] = memo end
	local v = memo[clave]
	if v ~= nil then return v or nil end
	local s = g.vueltas[clave]
	if not s then memo[clave] = false return nil end
	v = {}
	for x, y in gmatch(s, "(%-?%d+),(%-?%d+)") do
		v[#v + 1] = tonumber(x)
		v[#v + 1] = tonumber(y)
	end
	memo[clave] = v
	return v
end
local function vuelta(g, a, b, out)
	local v = puntosDe(g, a .. ">" .. b)
	if v then
		for i = 1, #v do out[#out + 1] = v[i] end
		return
	end
	v = puntosDe(g, b .. ">" .. a)
	if not v then return end
	for i = #v - 1, 1, -2 do
		out[#out + 1] = v[i]
		out[#out + 1] = v[i + 1]
	end
end
-- Las tablas de la búsqueda, las mismas cada vez (se vacían al empezar).
local limpiar = rawget(_G, "wipe")
local function vaciar(t)
	if limpiar then limpiar(t) else for k in pairs(t) do t[k] = nil end end
	return t
end
local A_COSTO, A_DE, A_ABIERTO, A_HECHO, A_F = {}, {}, {}, {}, {}

local CAMINO_DIRECTO = 120 -- yardas: más cerca que esto se va derecho
local TOPE_NODOS = 4000

-- Un camino a pie por la red: { x, y, x, y, ... } (del primero al último, en yardas del mundo), yardas.
-- 1.5.0: `out` (opcional) es la tabla donde se escribe (se vacía antes): quien
-- pide caminos seguido (la flecha) no deja una tabla nueva cada vez.
local function recta(out, x1, y1, x2, y2)
	if not out then return { x1, y1, x2, y2 } end
	vaciar(out)
	out[1], out[2], out[3], out[4] = x1, y1, x2, y2
	return out
end
local A_CADENA = {}
function V.Camino(c, x1, y1, x2, y2, out)
	c, x1, y1, x2, y2 = tonumber(c), tonumber(x1), tonumber(y1), tonumber(x2), tonumber(y2)
	if not (c and x1 and y1 and x2 and y2) then return nil, "punto" end
	if type(out) ~= "table" then out = nil end
	local recto = P.Yardas(c, x1, y1, c, x2, y2)
	if recto <= CAMINO_DIRECTO then return recta(out, x1, y1, x2, y2), recto end
	if P.EnCombate() and not P.caminos then return nil, "combate" end
	local g = P.PrepararCaminos()
	if not g then return nil, P.armandoCaminos and "preparando" or "sinDatos" end
	local a, da = masCerca(g, c, x1, y1)
	local b, db = masCerca(g, c, x2, y2)
	if not (a and b) then return recta(out, x1, y1, x2, y2), recto end
	-- A* por la red (las yardas de cada lado; la línea recta como cota).
	local gx, gy = g.x, g.y
	local costo, de, abierto, hecho, f = vaciar(A_COSTO), vaciar(A_DE), vaciar(A_ABIERTO), vaciar(A_HECHO), vaciar(A_F)
	costo[a], abierto[1] = 0, a
	local tx, ty = gx[b], gy[b]
	local dx0, dy0 = gx[a] - tx, gy[a] - ty
	f[a] = sqrt(dx0 * dx0 + dy0 * dy0)
	local vistos = 0
	while #abierto > 0 do
		local mi, mf = 1, f[abierto[1]]
		for i = 2, #abierto do
			local v = f[abierto[i]]
			if v < mf then mi, mf = i, v end
		end
		local u = abierto[mi]
		abierto[mi] = abierto[#abierto]
		abierto[#abierto] = nil
		if u == b then break end
		hecho[u] = true
		vistos = vistos + 1
		if vistos > TOPE_NODOS then return nil, "lejos" end
		for v, y in pairs(g.lados[u] or {}) do
			if not hecho[v] then
				local nc = costo[u] + y
				if costo[v] == nil or nc < costo[v] then
					if costo[v] == nil then abierto[#abierto + 1] = v end
					local dx, dy = gx[v] - tx, gy[v] - ty
					costo[v], de[v], f[v] = nc, u, nc + sqrt(dx * dx + dy * dy)

				end
			end
		end
	end
	if costo[b] == nil then return recta(out, x1, y1, x2, y2), recto end
	local cadena = vaciar(A_CADENA)
	cadena[1] = b
	while cadena[#cadena] ~= a do cadena[#cadena + 1] = de[cadena[#cadena]] end
	if out then vaciar(out) else out = {} end
	out[1], out[2] = x1, y1

	for i = #cadena, 1, -1 do
		local id = cadena[i]
		out[#out + 1] = gx[id]
		out[#out + 1] = gy[id]
		local sig = cadena[i - 1]
		if sig then vuelta(g, id, sig, out) end
	end
	out[#out + 1] = x2
	out[#out + 1] = y2
	return out, da + costo[b] + db
end
