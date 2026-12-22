-- Alfa - Viaje: la ruta que sigue la flecha (1.4.9, paquete E). toxic3000 / La Jauría. GPL-3.0.
--
-- Hasta la 1.4.8 la flecha seguía los tramos del planificador del motor
-- (Nav/Travel.lua). Desde aquí sigue los de Alfa: N.Viaje.Ruta() decide por
-- dónde ir (a pie, en vuelo, barco, zepelín, tranvía, portal, la piedra o tu
-- hechizo de viaje) y este archivo lo sigue tramo por tramo, como lo hacía el
-- motor (mismas distancias y mismas reglas, para que nada se vea distinto):
--   * a pie hasta el fin del tramo (12 yd; 40 yd si ahí se toma un barco,
--     un zepelín o el tranvía), por la red a pie de Alfa (V.Camino) si la hay;
--   * en el maestro de vuelo, «Vuela a ...» hasta despegar (alejarte 90 yd
--     sin volar vuelve a planear; al aterrizar se planea desde ahí);
--   * en el muelle, a bordo a 60 yd; llegar a 120 yd del otro lado (o del
--     final de un portal, de tu posada con la piedra) pasa al tramo siguiente;
--   * cada 3 s caminando se vuelve a preguntar (lo guardado sale casi gratis)
--     y, si llevas 30 s y 50 yd desde el último plan, se toma la respuesta
--     nueva solo si va por OTRO camino (el mismo camino conserva su avance);
--   * un /reload a medio viaje sigue donde ibas (AlfaCharDB.alfaViaje.sigue).
-- 1.5.0: todo es de Alfa, sin el motor. Las caminatas van por la red a pie
-- propia, con sus elevadores (Elevadores.lua: «Toma el elevador hacia
-- arriba») y el aviso de los pueblos de la otra facción por donde pasas; los
-- horarios son los que Alfa midió en cada muelle (o lo que te pasó la
-- manada) sobre el período de las bases; los nombres, los del juego y los
-- aprendidos. Sin respuesta de Alfa (sin su paquete, en combate al cambiar
-- de destino lejos, sin saber dónde estás) la flecha apunta derecho al destino.
--
--   V.Muestra() -> estado, yardas, ángulo, norte, oeste, medido   (lo que Nav.Sample daba)
--   V.EstadoOculto(estado) -> bool    V.Piso() -> "up" | "down" | nil
--   V.Seguimiento() -> el viaje que sigue la flecha: { Active, CurrentLeg, NextLeg,
--                      CurrentLabel, Remaining, TakeWarning, PlaceName, version }
--                      (los nombres del motor: la flecha lo lee igual venga de quien venga)
--   V.Fuente() -> "propio" | nil  (la última muestra; "propio" siempre que hay destino)
--   V.Horarios() -> { Now, NextDeparture, NextArrival, Riding, Caption }  (Horarios.lua)
--   V.NombreLugar(p) -> el nombre de un extremo de tramo | nil
--   V.Trazos() -> { { kind, puntos = { c, x, y, x, y, ... }, actual }, ... }  (para dibujar la ruta)
--   V.TiempoVuelo(a, b) -> segundos, medido | nil   (C53: lo medido de punta a punta manda)
--   V.Portales() -> { { id, a, b, nivel }, ... } | nil  (los portales a pie de la red)
--   V.OtroLugar = { disponible, ir }   (quien guía la flecha con su ruta propia: el clic en la flecha)
-- Mensaje: ALFA_VIAJE_RUTA (tramos, actual) al planear o pasar de tramo.

local V, B = AlfaViaje, AlfaBase
local P = V._p

local type, pairs, ipairs, tonumber, rawget, pcall, next = type, pairs, ipairs, tonumber, rawget, pcall, next
local sqrt, floor, atan2, pi, max, min, huge, abs = math.sqrt, math.floor, math.atan2 or math.atan, math.pi, math.max, math.min, math.huge, math.abs
local format = string.format

local REACH, REACH_MUELLE = 12, 40 -- yardas: llegaste al fin de una caminata (a un muelle, más holgado)
local BOARD, LEAVE, DOCK_ARRIVE = 60, 90, 120
local REVISAR, REPLAN_AFTER, REPLAN_MOVED = 3, 30, 50

local GUARDA = 1800     -- s: un viaje guardado vale tras un /reload si es así de reciente
local PIEDRA_ID = 6948
local RIDES = { boat = true, zeppelin = true, tram = true }
local TWO_PI = 2 * pi
local TUNEL = { mapa = 369, forjaz = 10, ventormenta = 2490, anden = 150 } -- el del tranvía: sus dos andenes (wy) y hasta dónde es andén
V.TUNEL = TUNEL -- (1.7.2: /alfa confirmar, con o sin flecha)

-- (version empieza lejos de las del motor: la flecha compara versiones al pasar de una a otra)
local S = { version = 1000000, ci = 1, revisado = 0, planEn = -huge }
P.S = S

local function wrap(a)
	a = a % TWO_PI
	if a > pi then a = a - TWO_PI end
	return a
end

local function yardas(c1, x1, y1, c2, x2, y2)
	if c1 ~= c2 or not (x1 and y1 and x2 and y2) then return huge end
	local dx, dy = x1 - x2, y1 - y2
	return sqrt(dx * dx + dy * dy)
end

local function toward(px, py, ax, ay)
	local dn, dw = ax - px, ay - py
	local Cl = P.Cl()
	local f = Cl and Cl.Orientacion and Cl.Orientacion()
	local angle = f and wrap(atan2(dw, dn) - f) or nil
	return sqrt(dn * dn + dw * dw), angle, dn, dw
end

local function T(es) return P.T(es) end
local EN_RECTA = { recta = true } -- (1.5.5: V.Segundos sin una tabla nueva en cada muestra)

---------------------------------------------------------------------------
-- Nombres (las bases no traen textos): lo aprendido del juego, el maestro de
-- vuelo como lo nombra el juego y, si no, la zona del lugar.
---------------------------------------------------------------------------
local function corto(n)
	if type(n) ~= "string" or (issecretvalue and issecretvalue(n)) or n == "" then return nil end
	return n:match("^([^,]+),") or n:match("^(.-)\239\188\140") or n
end

-- La zona de un punto del mundo, como la nombra el juego (el mapa del
-- continente y la zona en ese lugar: C_Map.GetMapInfoAtPosition). Lo último
-- que se intenta: «Vuelo a Los Baldíos» antes que no decir a dónde.
local CONTINENTE = { [0] = 1415, [1] = 1414 }
local function zonaDe(p)
	local ui = type(p) == "table" and CONTINENTE[p.c]
	local M = rawget(_G, "C_Map")
	local Cl = P.Cl()
	if not (ui and M and type(M.GetMapInfoAtPosition) == "function" and Cl and Cl.MundoAMapa) then return nil end
	local x, y = Cl.MundoAMapa(p.c, p.wx, p.wy, ui)
	if not (x and y) then return nil end
	local ok, info = pcall(M.GetMapInfoAtPosition, ui, x / 100, y / 100)
	local n = ok and type(info) == "table" and info.mapID ~= ui and info.name or nil
	if type(n) ~= "string" or (issecretvalue and issecretvalue(n)) or n == "" then return nil end
	return n
end
S.ZonaDe = zonaDe

local function nombreNodo(id)
	local n = V.Nodo(id)
	local nombre = n and n.nombre
	if (type(nombre) ~= "string" or nombre == "") and n then nombre = zonaDe(n) end
	return corto(nombre)
end

local function zonaDelDestino()
	local z = V.ZonaDestino()
	return type(z) == "string" and z ~= "" and z or nil
end

function V.NombreLugar(p)
	if type(p) ~= "table" then return nil end
	local n = p.name or p.nombre
	if type(n) == "string" and n ~= "" then return n end
	return nil
end

local function transporteDe(id)
	local red = P.Red()
	for _, t in ipairs(red and red.transportes or {}) do if t.id == id then return t end end
	return nil
end

local function otroLado(l) return l == "a" and "b" or "a" end

-- 1.5.5: el nombre de una parada por su área del juego (AreaTable, lo arma tools/viajes.py del
-- terreno): C_Map.GetAreaInfo en tu idioma (N.Cliente.NombreArea). Sin textos en el paquete.
local function areaDe(t, lado)
	local area = type(t) == "table" and (lado == "a" and t.areaA or lado == "b" and t.areaB) or nil
	local Cl = area and P.Cl()
	local n = Cl and Cl.NombreArea and Cl.NombreArea(area) or nil
	if type(n) ~= "string" or (issecretvalue and issecretvalue(n)) or n == "" then return nil end
	return n
end
S.AreaDe = areaDe
V.NombreParada = function(t, lado) return areaDe(t, lado) end

local function nombreHechizo(id)
	local C = rawget(_G, "C_Spell")
	local ok, n = false, nil
	if C and C.GetSpellName then ok, n = pcall(C.GetSpellName, id) end
	if not (ok and type(n) == "string") then
		local f = rawget(_G, "GetSpellInfo")
		if type(f) == "function" then ok, n = pcall(f, id) end
	end
	if ok and type(n) == "string" and not (issecretvalue and issecretvalue(n)) and n ~= "" then return n end
	return nil
end

---------------------------------------------------------------------------
-- De los tramos de V.Ruta a los de la flecha: los campos del motor (kind,
-- from, to, label, seconds, rest, transport, side, place, saved...) encima de
-- los propios, con sus nombres y su instrucción, como los decía el motor.
---------------------------------------------------------------------------
local TOMA = { boat = "Toma el barco a %s", zeppelin = "Toma el zepelín a %s", tram = "Toma el tranvía a %s", portal = "Toma el portal a %s" }
local TOMA_SOLO = { boat = "Toma el barco", zeppelin = "Toma el zepelín", tram = "Toma el tranvía", portal = "Toma el portal" }
local CAMINA_A = { fly = "Camina hasta el maestro de vuelo", boat = "Camina hasta el barco", zeppelin = "Camina hasta la torre del zepelín",
	tram = "Camina hasta el Tranvía Subterráneo", portal = "Camina hasta el portal" }
S.TEXTOS = { TOMA = TOMA, TOMA_SOLO = TOMA_SOLO, CAMINA_A = CAMINA_A }

-- (1.5.5: con la altura donde se aborda, si la red la sabe: Senderos camina a ese piso)
local function punto(p) return { c = p.c, wx = p.wx, wy = p.wy, z = p.z } end

-- ¿Una caminata pasa por un pueblo de la otra facción? Los pueblos son sus
-- maestros de vuelo (la red de viaje: los de una sola facción); se mira la
-- recta del tramo, a ENEMIGO yardas. -> el aviso | nil
local ENEMIGO = 250
local function cercaDelTramo(x, y, ax, ay, bx, by)
	local dx, dy = bx - ax, by - ay
	local l2 = dx * dx + dy * dy
	local k = l2 > 0 and ((x - ax) * dx + (y - ay) * dy) / l2 or 0
	if k < 0 then k = 0 elseif k > 1 then k = 1 end
	local px, py = ax + dx * k - x, ay + dy * k - y
	return sqrt(px * px + py * py)
end
-- 1.5.8 (seguidor, con el planificador): un pueblo con maestro de vuelo de tu bando (o de los dos)
-- cerca, o neutral, nunca es «enemigo» (Gadgetzan, Bahía del Botín, Vista Eterna, el puerto del
-- este: antes «Pueblo enemigo: Gadgetzan» por su maestro de vuelo de la Horda). Lo marca Datos.lua
-- (n.neutral, P.PuebloEnemigo); si la red no lo trae, se mira aquí (una vez por red y bando).
local NEUTRAL_CERCA = 400 -- yd: así de cerca de un maestro de vuelo de tu bando, el pueblo es de los dos
local neutralesDe = setmetatable({}, { __mode = "k" }) -- [red] = { faccion, [nodo] = true }
local function esEnemigo(red, n, otro)
	if n.faccion ~= otro or n.neutral then return false end
	if type(P.PuebloEnemigo) == "function" then
		local ok, si = pcall(P.PuebloEnemigo, n, otro)
		if ok and not si then return false end
	end
	-- (y lo propio, por si la red no trae las marcas: los dos tienen que decir «enemigo»)
	local cache = neutralesDe[red]
	if not (cache and cache.otro == otro) then
		cache = { otro = otro }
		neutralesDe[red] = cache
		local lista = red.lista or {}
		for _, e in ipairs(lista) do
			if e.faccion == otro and e.wx then
				for _, m in ipairs(lista) do
					if m ~= e and m.c == e.c and m.faccion ~= otro and m.wx and yardas(e.c, e.wx, e.wy, m.c, m.wx, m.wy) <= NEUTRAL_CERCA then
						cache[e] = true
						break
					end
				end
			end
		end
	end
	return not cache[n]
end
S.EsPuebloEnemigo = esEnemigo

local function puebloEnemigo(leg)
	local f = P.Faccion()
	local red = P.Red()
	local a, b = leg.from, leg.to
	if f == 0 or not red or a.c ~= b.c then return nil end
	local otro = 3 - f
	local mejor, md
	for _, n in ipairs(red.lista or {}) do
		if n.c == a.c and esEnemigo(red, n, otro) then -- 1.5.8: Gadgetzan es neutral (Datos.lua y esEnemigo)
			local d = cercaDelTramo(n.wx, n.wy, a.wx, a.wy, b.wx, b.wy)
			if d <= ENEMIGO and (not md or d < md) then mejor, md = n, d end
		end
	end
	if not mejor then return nil end
	local nombre = nombreNodo(mejor.id)
	return nombre and format(T("Pueblo enemigo: %s"), nombre) or T("Pasas por un pueblo enemigo")
end
S.PuebloEnemigo = puebloEnemigo

local function adaptar(tramos, objetivo)
	local legs = {}
	for i, t in ipairs(tramos) do
		local leg = {}
		for k, v in pairs(t) do leg[k] = v end
		leg.from, leg.to = punto(t.desde), punto(t.hasta)
		leg.desde, leg.hasta = leg.from, leg.to
		legs[i] = leg
	end
	for i, leg in ipairs(legs) do
		local kind = leg.kind
		if kind == "fly" then
			local nodos = leg.nodos or {}
			leg.from.nodo, leg.to.nodo = nodos[1], nodos[#nodos]
			leg.from.name, leg.to.name = nombreNodo(nodos[1]), nombreNodo(nodos[#nodos])
			leg.stops = nodos
			leg.label = leg.to.name and format(T("Vuela a %s"), leg.to.name) or T("Vuela")
		elseif RIDES[kind] then
			local propio, lado = leg.transporte, leg.lado
			leg.transport = { id = propio, propio = propio }
			leg.side = lado
			leg.viaje = (leg.seconds or 0) - (leg.espera or 0)
			-- (1.5.4: el nombre de un muelle de una ronda es el de su parada: P.ClaveDe)
			local tr = transporteDe(propio)
			local function clave(l) return tr and P.ClaveDe(tr, l) or P.ClaveMuelle(propio, l) end
			-- (1.5.5: sin haber pisado el muelle, el área del juego de la parada: tr.areaA/areaB)
			leg.from.name = P.NombreAprendido(clave(lado)) or areaDe(tr, lado) or zonaDe(leg.from)
			leg.to.name = P.NombreAprendido(clave(otroLado(lado))) or areaDe(tr, otroLado(lado)) or zonaDe(leg.to)
				or (i == #legs - 1 or i == #legs) and zonaDelDestino() or nil
			leg.label = leg.to.name and format(T(TOMA[kind]), leg.to.name) or T(TOMA_SOLO[kind])
			-- 1.5.4: una ronda que para antes en otro muelle (Menethil > Costasur > Auberdine):
			-- sus nombres, para que la flecha diga «quédate a bordo».
			if type(leg.pasaPor) == "table" and leg.pasaPor[1] and tr then
				local nombres = {}
				local o = tr.sigue
				for _, p in ipairs(leg.pasaPor) do
					while o and not (o.b.c == p.c and o.b.wx == p.wx and o.b.wy == p.wy) do o = o.sigue end
					nombres[#nombres + 1] = (o and (P.NombreAprendido(P.ClaveDe(o, "b")) or areaDe(o, "b"))) or zonaDe(p) or nil
				end
				leg.paradas = nombres[1] and nombres or nil
				leg.paraEnMedio = #leg.pasaPor
			end
		elseif kind == "portal" then
			leg.transport = { id = leg.portal, propio = leg.portal }
			leg.to.name = zonaDe(leg.to) or zonaDelDestino()
			leg.label = leg.to.name and format(T(TOMA.portal), leg.to.name) or T(TOMA_SOLO.portal)
		elseif kind == "hearth" then
			local posada = V.Posada()
			local lugar = posada and posada.nombre
			if type(lugar) ~= "string" or lugar == "" then lugar = nil end
			leg.place, leg.item = lugar, PIEDRA_ID
			leg.to.name = lugar
			leg.label = lugar and format(T("Piedra de hogar a %s"), lugar) or T("Usa tu piedra de hogar")
		elseif kind == "teleport" then
			leg.spell = leg.hechizo
			local n = nombreHechizo(leg.hechizo)
			leg.label = n and format(T("Lanza %s"), n) or T("Usa tu hechizo de viaje")
		end
	end
	-- Las caminatas: a dónde van (el maestro de vuelo, el muelle, el portal) o la
	-- meta, y si pasan por un pueblo de la otra facción (lo dice la flecha al empezar).
	for i, leg in ipairs(legs) do
		if leg.kind == "walk" then
			leg.aviso = puebloEnemigo(leg)
			local sig = legs[i + 1]
			if sig then
				leg.label = T(CAMINA_A[sig.kind] or "Camina")
				leg.radius = RIDES[sig.kind] and REACH_MUELLE or REACH
			else
				leg.label = objetivo and objetivo.label or nil
			end
		end
	end
	return legs
end

-- Lo que la piedra (o un hechizo) ahorra, en el primer tramo: «Piedra de hogar a X: ahorra 9 min».
local function ahorro(legs, objetivo)
	local primero = legs[1]
	if not (primero and (primero.kind == "hearth" or primero.kind == "teleport")) then return end
	local total = primero.seconds + primero.rest
	local sin = V.Estimar(nil, objetivo, { piedra = false, real = true })
	if type(sin) ~= "number" or sin <= total then return end
	local saved = sin - total
	primero.saved = saved
	local m = floor(saved / 60)
	if m >= 1 and primero.label then primero.label = format(T("%s: ahorra %d min"), primero.label, m) end
end

---------------------------------------------------------------------------
-- El plan
---------------------------------------------------------------------------
local function guardar()
	local d = P.Personaje and P.Personaje()
	if not d then return end
	local t = S.para
	if not (S.legs and t) then d.sigue = nil return end
	local copia = {}
	for i, leg in ipairs(S.legs) do
		local l = {}
		for k, v in pairs(leg) do
			if type(v) ~= "function" then l[k] = v end
		end
		copia[i] = l
	end
	d.sigue = { map = t.map, x = t.x, y = t.y, label = t.label, legs = copia, ci = S.ci, abordo = S.abordo or nil,
		en = P.Servidor(), desde = P.Servidor() - (P.Ahora() - (S.desde or P.Ahora())),
		salio = S.salioEn and (P.Servidor() - (P.Ahora() - S.salioEn)) or nil }
end

-- 1.8.2 (32): el mapa a pie, listo antes (Senderos.lua, Se.Prever). Lo que la flecha pedirá con este plan: la franja de
-- donde estás, las de las puntas de la caminata de ahora y de la que sigue (la que va tras el barco, el portal, el vuelo o
-- la piedra) y el grafo de puertas del continente de las que son largas (Buscador.lua: lo corto se busca sin puertas). Se
-- carga en el fondo antes de que la flecha lo pida; nada del resto del continente. Una lista que se reusa.
local prever, nPrever = {}, 0
local function puntoPrever(c, x, largo)
	if not (c and x) then return end
	prever[nPrever + 1], prever[nPrever + 2], prever[nPrever + 3] = c, x, largo or false
	nPrever = nPrever + 3
end
local function caminataPrever(leg, c, x, y)
	local a, b = leg.from, leg.to
	if not c and a then c, x, y = a.c, a.wx, a.wy end
	if not (b and c == b.c and x) then return end
	local largo = yardas(c, x, y, b.c, b.wx, b.wy) >= (P.Buscador and P.Buscador.CORTA or 1200)
	puntoPrever(c, x, largo)
	puntoPrever(b.c, b.wx, largo)
end
local function preverMapa()
	local Se = P.Senderos
	if not (Se and Se.Prever) then return end
	nPrever = 0
	local pc, px, py = P.Mundo(nil)
	puntoPrever(pc, px)
	local legs, ci = S.legs, S.ci or 1
	local leg = legs and legs[ci]
	if leg and leg.kind == "walk" then caminataPrever(leg, pc, px, py) end
	for j = ci + 1, legs and #legs or 0 do
		if legs[j].kind == "walk" then caminataPrever(legs[j]) break end
	end
	for k = #prever, nPrever + 1, -1 do prever[k] = nil end
	Se.Prever(prever)
end

local function avisar()
	S.version = S.version + 1
	preverMapa()
	-- 1.5.8: el camino a pie y su búsqueda se quedan: si la caminata de ahora es la misma (el
	-- mismo destino y fin de tramo), la flecha sigue el camino que ya iba bien (antes cada plan
	-- nuevo lo tiraba y se buscaba otra vez: en el caso «corredor», dos búsquedas de 11 s); si es
	-- otra, porCamino los suelta (deEsta).
	S.caminoEn = nil -- (1.5.0, Senderos: un destino o tramo nuevo pide su camino sin esperar)
	if B.Emitir then
		B.Emitir("ALFA_VIAJE_RUTA", S.legs, S.legs and S.ci or nil)
		-- (los botones del paso, Alfa_Comodidades/Botones.lua, despiertan con este: la piedra de un tramo)
		B.Emitir("FLIGHT_MARK_CHANGED")
	end

end

-- Un /reload a medio viaje: el viaje guardado, si es al mismo destino y reciente.
local function recuperar(t)
	local d = P.Personaje and P.Personaje()
	local g = d and d.sigue
	if not (type(g) == "table" and t and g.map == t.map and g.x == t.x and g.y == t.y and type(g.legs) == "table" and g.legs[1]) then return false end
	local edad = P.Servidor() - (tonumber(g.en) or 0)
	if edad < 0 or edad > GUARDA then return false end
	S.legs, S.ci = g.legs, tonumber(g.ci) or 1
	if S.ci > #S.legs then return false end
	S.abordo = g.abordo and true or false
	S.abordoEn = S.abordo and (P.Ahora() - max(0, P.Servidor() - (tonumber(g.desde) or P.Servidor()))) or nil
	S.salioEn = S.abordo and tonumber(g.salio) and (P.Ahora() - max(0, P.Servidor() - tonumber(g.salio))) or nil

	S.limite = S.abordo and P.Ahora() + 2 * ((S.legs[S.ci].seconds or 0) + 60) or nil
	S.desde = P.Ahora() - max(0, P.Servidor() - (tonumber(g.desde) or P.Servidor()))
	S.planEn = P.Ahora()
	local pc, px, py = P.Mundo(nil)
	S.planC, S.planX, S.planY = pc, px, py
	return true
end

-- 1.5.9: otro destino en plena pelea (la última presa de la misión con otra encima): el viaje no se
-- planea en combate, pero si queda a EN_PELEA yd o menos, una sola caminata: la flecha va por el mapa a pie
-- (su búsqueda, 1 ms por cuadro) en vez de derecho por la pared. Al salir de la pelea, el plan de siempre.
local EN_PELEA = 1500 -- yd
local SOLO_CAMINAR = { recta = true, estado = "pie" }
local function soloCaminar()
	local pc, px, py = P.Mundo(nil)
	local tc, tx, ty, tz = V.MundoDestino()
	local d = pc and tc and yardas(pc, px, py, tc, tx, ty) or huge
	if d > EN_PELEA then return nil end
	-- 1.8.6 (flecha, 2): la cuenta de todo Alfa (V.Segundos, a TU paso a pie), no un 7 yd/s de fábrica
	local seg = floor((V.Segundos(d, SOLO_CAMINAR) or d * 1.25 / 7) + 0.5)
	return { { tipo = "pie", kind = "walk", desde = { c = pc, wx = px, wy = py }, hasta = { c = tc, wx = tx, wy = ty, z = tz },
		yardas = floor(d * 1.25 + 0.5), recta = floor(d + 0.5), segundos = seg, seconds = seg, resto = 0, rest = 0, final = true } }
end

-- 1.7.2 (23): ya estás en el túnel del tranvía (otro mapa del juego) y el plan no lo traía: la flecha decía «vuela» y tú
-- te subiste. Desde ahí solo se le ocurría mandarte a salir por la puerta más cercana, la de donde venías. Ahora el viaje
-- es el tranvía, desde el andén donde estás, y lo que sigue del otro lado. Si lo tuyo queda más cerca saliendo por donde
-- entraste, la puerta de siempre. (Cruzar la puerta es una pantalla de carga: S.sucio ya pide pensar otra vez.)
-- -> tramos | nil
local function desdeElTunel(t)
	local pc, _, py = P.Mundo(nil)
	if pc ~= TUNEL.mapa or not py or (B.Ajuste and B.Ajuste("nav.travel") == false) then return nil end
	local red, tr = P.Red and P.Red(), nil
	for _, x in ipairs(red and red.transportes or {}) do if x.tipo == "tranvia" then tr = x end end
	if not tr then return nil end
	local enVentormenta = abs(py - TUNEL.ventormenta) < abs(py - TUNEL.forjaz)
	local lado = (tr.a.wx < -6600) == enVentormenta and "a" or "b"
	local aqui, alla = tr[lado], tr[lado == "a" and "b" or "a"]
	local function de(p) return V.Ruta({ c = p.c, wx = p.wx, wy = p.wy }, t, { real = true }) end
	local r, aca = de(alla), de(aqui)
	if not (r and r[1]) then return nil end
	local falta = P.Total(r)
	if aca and P.Total(aca) <= falta then return nil end
	local espera = floor(tr.periodo / 2 + 0.5)
	local seg = espera + (P.ViajeDe(tr, lado) or floor(tr.periodo + 0.5))
	local out = { { tipo = "tranvia", kind = "tram", transporte = tr.id, lado = lado, desde = aqui, hasta = alla, espera = espera,
		segundos = seg, seconds = seg, resto = falta, rest = falta } }
	for _, x in ipairs(r) do out[#out + 1] = x end
	return out
end

local function planear(t)
	S.planes = (S.planes or 0) + 1
	S.enPelea = nil
	-- 1.5.1: con el mismo destino (otra vez por lo aprendido, al aterrizar...) la llegada
	-- se conserva: no vuelve a sonar ni a avisar NAV_ARRIVED estando ahí.
	if S.para ~= t then S.llego = nil end
	S.para, S.sucio, S.otraVez, S.pver = t, false, nil, P.version
	S.planEn, S.revisado = P.Ahora(), P.Ahora()
	S.abordo, S.limite, S.salioEn, S.despegue = false, nil, nil, nil
	S.avance, S.enTunel, S.paso, S.dejo, S.carga = nil, nil, nil, nil, nil
	local antes = S.legs
	S.legs, S.ci, S.motivo = nil, 1, nil
	if not t then
		if antes then avisar() end
		-- (al entrar, antes de que la guía ponga su destino: lo guardado espera)
		if not S.recuperar then guardar() end
		return
	end
	if S.recuperar then
		S.recuperar = false
		if recuperar(t) then avisar() return end
	end
	local r, m = V.Ruta()
	S.motivo = m
	if not r and m == "combate" then
		r = soloCaminar()
		S.enPelea = r ~= nil or nil
	end
	r = desdeElTunel(t) or r
	if r then
		S.legs = adaptar(r, t)
		ahorro(S.legs, t)
		S.desde = P.Ahora()
		local pc, px, py = P.Mundo(nil)
		S.planC, S.planX, S.planY = pc, px, py
	end
	if antes or S.legs then avisar() end
	guardar()
end
S.Planear = function() planear(V.DestinoActual()) end

local function avanzar()
	-- (1.7.2: bajas de un transporte en un lugar de altura sabida: ese es tu piso. Saliendo del tranvía en Ventormenta, la
	-- flecha te creía en el techo de la estación; bajando de un zepelín, al pie de la torre)
	local deja = S.legs and S.legs[S.ci]
	if deja and RIDES[deja.kind] and deja.to and deja.to.z and P.Piso and P.Piso.Bajaste then P.Piso.Bajaste(deja.to) end
	S.ci = S.ci + 1
	S.abordo, S.limite, S.salioEn, S.despegue = false, nil, nil, nil
	S.avance, S.enTunel, S.paso, S.dejo, S.carga = nil, nil, nil, nil, nil
	S.desde = P.Ahora()
	avisar()
	guardar()
end

-- ¿Van por el mismo camino? Los mismos vuelos, barcos, portales y piedra, en orden
-- (las caminatas entre ellos se siguen solas), desde el tramo i de a y el 1 de b.
local function mismoCamino(a, i, b)
	local j = 1
	while true do
		while a[i] and a[i].kind == "walk" do i = i + 1 end
		while b[j] and b[j].kind == "walk" do j = j + 1 end
		local x, y = a[i], b[j]
		if not (x and y) then return x == y end
		if x.kind ~= y.kind or yardas(x.to.c, x.to.wx, x.to.wy, y.to.c, y.to.wx, y.to.wy) > 1 then return false end
		i, j = i + 1, j + 1
	end
end

-- 1.5.9: lo que falta siguiendo con el plan de ahora, con lo que hoy se sabe de cada caminata (el plan se hizo
-- con lo de entonces): segundos.
local function faltaCon(legs, i)
	local s = 0
	for k = i, #legs do
		local leg = legs[k]
		-- (la de ahora sale de ti; la última llega al destino)
		local yd
		if leg.kind == "walk" then yd = V.Caminata(k > i and leg.from or nil, leg.to, k == #legs) end
		s = s + (yd and V.Segundos(yd) or leg.seconds or 0)
	end
	return s
end

-- Caminando: lo de ahora otra vez (guardado 5 s por celda: casi gratis); otro camino se toma, el mismo conserva el avance.
-- 1.5.9: a medio camino se toma otro solo si ahorra CAMBIAR segundos contra seguir con el que llevas. Antes bastaba
-- un segundo: «vuela a…», a los 30 s «a pie» y a los 60 s otra vez «vuela a…».
local CAMBIAR = 45
-- 1.7.2 (21): el mismo camino con las caminatas ya medidas. Antes el plan se quedaba con lo supuesto al empezar («1499 yd
-- a pie» al aterrizar, cuando la medida de un segundo después decía otra cosa) hasta llegar a ese tramo.
local function refrescar(legs, i, r)
	if #legs - i + 1 ~= #r then return end
	for k = 1, #r do if legs[i + k - 1].kind ~= r[k].kind then return end end
	for k = 1, #r do
		local a, b = legs[i + k - 1], r[k]
		if b.kind == "walk" then
			a.yardas, a.recta, a.medida, a.segundos, a.seconds = b.yardas, b.recta, b.medida, b.segundos, b.seconds
		end
		a.resto, a.rest = b.resto, b.rest
	end
end
local function rehacer(t, pc, px, py)
	S.rehechos = (S.rehechos or 0) + 1
	local r = V.Ruta()
	if not r then return end
	S.planEn, S.planC, S.planX, S.planY = P.Ahora(), pc, px, py
	if mismoCamino(S.legs, S.ci, r) then return refrescar(S.legs, S.ci, r) end
	local nuevo = 0
	for _, x in ipairs(r) do nuevo = nuevo + (x.segundos or x.seconds or 0) end
	if S.legs[S.ci] and faltaCon(S.legs, S.ci) - nuevo < CAMBIAR then return end
	S.legs, S.ci = adaptar(r, t), 1
	ahorro(S.legs, t)
	S.abordo, S.limite, S.desde, S.salioEn, S.despegue = false, nil, P.Ahora(), nil, nil
	avisar()
	guardar()
end

function S.Revisar(t)
	if t == nil then t = V.DestinoActual() end
	-- 1.5.9: en combate no se planea (V.Ruta no contesta): el plan que llevas se queda hasta que termine. Antes un
	-- aturdimiento (PLAYER_CONTROL_GAINED) o una medida del fondo a media pelea te dejaban sin viaje.
	-- (1.7.0: ni en el túnel del tranvía, que es otro mapa: desde ahí no hay ruta y la flecha soltaba el viaje)
	local espera = t == S.para and S.legs and (P.EnCombate() or S.enTunel)
	if t ~= S.para or (S.sucio and not espera) then return planear(t) end
	if (S.pver ~= P.version or S.otraVez) and not S.salioEn and not espera then
		S.otraVez = nil
		-- 1.5.1: cambió lo que sabes (un vuelo, un horario medido o que te pasó la
		-- manada): con el mismo destino se pregunta otra vez, pero el mismo camino
		-- conserva su avance (antes se planeaba entero: la flecha volvía al primer
		-- tramo y sonaba otra vez la llegada).
		S.pver = P.version
		if not S.legs then return planear(t) end
		local pc, px, py = P.Mundo(nil)
		if pc then rehacer(t, pc, px, py) end
		return
	end
	if not t then return end
	if S.enPelea and not P.EnCombate() then return planear(t) end
	local ahora = P.Ahora()
	if not S.legs then
		-- Sin respuesta antes (en combate, sin saber dónde estabas, el paquete por cargar): otra vez, cada tanto.
		if ahora - S.planEn >= REVISAR then planear(t) end
		return
	end
	local leg = S.legs[S.ci]
	if not (leg and leg.kind == "walk") or ahora - S.revisado < REVISAR then return end
	S.revisado = ahora
	if ahora - S.planEn < REPLAN_AFTER or P.EnCombate() then return end
	local pc, px, py = P.Mundo(nil)
	if pc and yardas(pc, px, py, S.planC, S.planX, S.planY) > REPLAN_MOVED then rehacer(t, pc, px, py) end
end

---------------------------------------------------------------------------
-- Lo que la flecha lee (con los nombres del motor: Nav.travel)
---------------------------------------------------------------------------
function S.Active() return S.legs ~= nil and #S.legs > 1 and S.ci <= #S.legs end
function S.CurrentLeg() return S.legs and S.legs[S.ci] end
function S.NextLeg() return S.legs and S.legs[S.ci + 1] end
function S.PlaceName(p) return V.NombreLugar(p) end
-- El aviso de la caminata de ahora (un pueblo enemigo en el camino), una sola
-- vez por tramo y por plan: la flecha lo enseña unos segundos al empezar.
function S.TakeWarning()
	local leg = S.legs and S.legs[S.ci]
	if not (leg and leg.kind == "walk" and leg.aviso) then return nil end
	local clave = S.version * 1000 + S.ci
	if S.avisoDicho == clave then return nil end
	S.avisoDicho = clave
	return leg.aviso
end

function S.CurrentLabel()
	local leg = S.legs and S.legs[S.ci]
	if not leg then return nil end
	if RIDES[leg.kind] and leg.transport then
		local X = V.Horarios()
		local ok, cap = pcall(X.Caption, leg.kind, leg.transport.id, X.Now(), leg.side)
		if ok and type(cap) == "string" and cap ~= "" then
			return leg.label and (leg.label .. "\n" .. cap) or cap
		end
	end
	return leg.label
end

-- Segundos al destino desde aquí (como Travel.Remaining): `dist` = yardas a lo que apunta la flecha caminando.
function S.Remaining(dist, medido)
	local leg = S.legs and S.legs[S.ci]
	if not leg then return nil end
	local aqui = leg.seconds or 0
	if leg.kind == "walk" then
		-- (1.5.5, NAV11: la cuenta de todo Alfa; en recta, lo que de veras se camina; 1.5.8: mientras la
		-- flecha busca, las veces que la caminata del plan es la recta, S.factorRecta de porCamino)
		local f = not medido and S.factorRecta or nil
		if dist and f then aqui = V.Segundos(dist * f) or aqui
		elseif dist then aqui = V.Segundos(dist, not medido and EN_RECTA or nil) or aqui end
	elseif leg.kind == "fly" then
		-- 1.5.1: un vuelo cuenta desde que despegas (antes, desde que llegabas al maestro de vuelo)
		if S.despegue then aqui = aqui - (P.Ahora() - S.despegue) end
	elseif RIDES[leg.kind] and S.salioEn then
		-- 1.5.1: ya en camino, lo que falta del viaje (sin la espera)
		local viaje = tonumber(leg.viaje)
		if not (viaje and viaje > 0) then viaje = aqui end
		aqui = S.avance and viaje * (1 - S.avance) or viaje - (P.Ahora() - S.salioEn)
	else
		aqui = aqui - (P.Ahora() - (S.desde or P.Ahora()))
	end
	if aqui < 0 then aqui = 0 end
	return aqui + (leg.rest or 0)
end

---------------------------------------------------------------------------
-- A dónde apunta (como Travel.Aim): -> "walk" | "instruction" | nil, c, x, y, quedan
---------------------------------------------------------------------------
-- 1.5.8 (equipo 3, «una sola verdad»): una caminata por el mapa a pie de Alfa. El camino lo da
-- el buscador (V.PedirCamino: una búsqueda por destino que nunca se tira; sin él, V.Camino de
-- antes) y lo sigue el seguidor (Seguidor.lua: tu proyección, la mira deslizante, la vista recta,
-- nunca hacia atrás). Lo que sigue la flecha se publica con su versión (V.CaminoFlecha,
-- V.CaminoVersion y el mensaje ALFA_VIAJE_CAMINO): la línea del mapa de Alfa, la del mapa del
-- juego, el minimapa, el rastreador y Hoy dibujan y dicen SOLO eso. Antes:
--   * la línea se quedaba con el primer camino de la caminata (Seguir reusaba la misma tabla y
--     Trayecto solo miraba si cambiaba la tabla): la flecha por Senderos (4 384 yd) y la línea por
--     la red de los bots (29 982 yd) en la captura de Toxic;
--   * mientras buscaba, la línea dibujaba la red de los bots y la flecha iba derecho;
--   * la flecha apuntaba al «punto i» y, junto al camino, hacia atrás casi la mitad del tiempo;
--   * fuera del camino, al punto más cercano del camino viejo (podía quedar detrás);
--   * una búsqueda larga se tiraba si te movías 66 yd (cada 2 s se preguntaba desde tu lugar);
--   * rehacer el plan (un rodeo, un vuelo aprendido) tiraba el camino que ya iba bien.
-- Mientras busca: recta al fin de la caminata («buscando»; la forma de la ruta en cuanto el
-- buscador la tenga). Sin camino: recta («sinCamino») y se reintenta pasados REINTENTO_SIN s y
-- REINTENTO_YD_SIN yd. La red de los bots solo si mide RED_MAX veces la recta o menos.
---------------------------------------------------------------------------
local Sg = P.Seguidor
local RECAMINO = 1          -- s: entre dos preguntas desde tu lugar (te saliste del camino)
local REINTENTO_SIN, REINTENTO_YD_SIN = 15, 25 -- tras un fallo: s y yardas que te moviste
local REINTENTO_LEJOS = 60  -- yd: tan lejos del fallo, se vuelve a pedir sin esperar
local MIRAR_PEDIDO = 0.25   -- s: (con el buscador de antes) cada cuánto se mira una pregunta en vuelo
local ESPERA_PAQUETE = 4    -- s: con el paquete del mapa a pie por llegar (al entrar), se vuelve a pedir
local RED_MAX = 1.6         -- la red de los bots, solo si mide así de veces la recta o menos
local FUERA_RED = 160       -- yd: con la red de los bots (burda), más holgado antes de pedir otro camino
local BAJA_AVISO = 30       -- yd: (1.5.10) así de cerca de donde se salta, la flecha lo dice
local BAJA_JUNTO, BAJA_TOPE = 12, 8 -- yd, s: caminando junto a una bajada todo esto sin bajar, no se puede
local CAMBIO_YD = 1         -- yd: un fin de caminata así de cerca es la misma caminata
-- (1.5.0, Senderos: «fuera» se mide contra el tramo del camino, no contra su punto)
local SIN_CAMINO = { lejos = true, sinDatos = true, punto = true, sinCamino = true }

-- Lo que te separa del tramo (bx, by) -> (ax, ay) del camino (o del punto, sin tramo).
local function alTramo(px, py, bx, by, ax, ay, d)
	if not (bx and by) then return d end
	local vx, vy = ax - bx, ay - by
	local l2 = vx * vx + vy * vy
	if l2 <= 0 then return d end
	local t = ((px - bx) * vx + (py - by) * vy) / l2
	if t < 0 then t = 0 elseif t > 1 then t = 1 end
	local qx, qy = bx + vx * t - px, by + vy * t - py
	return sqrt(qx * qx + qy * qy)
end
S.AlTramo = alTramo

local function largoDe(pts)
	local l = 0
	for k = 1, #pts - 3, 2 do
		local dx, dy = pts[k + 2] - pts[k], pts[k + 3] - pts[k + 1]
		l = l + sqrt(dx * dx + dy * dy)
	end
	return l
end

---------------------------------------------------------------------------
-- Lo que sigue la flecha, publicado (el contrato: docs/notas-1.5.8/seguidor.md)
--   V.CaminoFlecha() -> g | nil   (alias V.Geometria)
--       g = { version, c, pts (nunca se modifica), fuente, estado, tx, ty,
--             sigue, miraX, miraY, yardas, fuera (vivos: cambian con cada muestra) }
--   V.CaminoVersion() -> n     sube cada vez que cambia la polilínea (no al avanzar sobre ella)
--   Mensaje ALFA_VIAJE_CAMINO (version), en el mismo cuadro.
---------------------------------------------------------------------------
local geo, geoVer = nil, 1
function V.CaminoVersion() return geoVer end
function V.CaminoFlecha() return geo end
V.Geometria = V.CaminoFlecha -- (el nombre que pidió el banco)

local function publicar(g)
	geoVer = geoVer + 1
	if g then g.version = geoVer end
	geo = g
	S.geo, S.geoTocada = g, true
	if B.Emitir then B.Intentar("viaje.camino", B.Emitir, "ALFA_VIAJE_CAMINO", geoVer) end
end
S.Publicar = publicar

-- La flecha va derecho (buscando, sin camino, con los caminos apagados...): eso se publica.
local function publicarRecta(pc, px, py, tx, ty, estado)
	local g = geo
	if not (g and g.fuente == "recta" and g.estado == estado and g.c == pc and g.tx == tx and g.ty == ty) then
		publicar({ c = pc, pts = { px, py, tx, ty }, fuente = "recta", estado = estado, tx = tx, ty = ty })
		g = geo
	end
	S.geoTocada = true
	g.sigue, g.miraX, g.miraY, g.fuera = 2, tx, ty, 0
	g.yardas = yardas(pc, px, py, pc, tx, ty)
end
S.PublicarRecta = publicarRecta

-- ¿Es de esta caminata? (el mismo destino y el mismo fin de tramo)
-- 1.9.1 (9): el mismo lugar puesto otra vez (la guía lo repite: otra tabla) es la misma caminata, si va al mismo piso.
-- Antes se tiraban el camino y su búsqueda y se pedía otra vez el mismo destino (13 veces en 57 min de juego).
local MISMO_PISO = 4 -- yd de altura
local function deEsta(x, pc, to, tz)
	if not (x.c == pc and abs(x.tx - to.wx) < CAMBIO_YD and abs(x.ty - to.wy) < CAMBIO_YD) then return false end
	if x.para == nil or x.para == S.para then return true end
	if (x.tz == nil) ~= (tz == nil) or (tz and abs(x.tz - tz) > MISMO_PISO) then return false end
	x.para = S.para
	return true
end

-- 1.9.1 (9): las últimas caminatas que la flecha dejó por otro destino (tu cuerpo, un paso de la guía que va y viene):
-- al volver a una, sigue con su pedido, sin pedirlo otra vez. DEJADAS como mucho (el buscador recuerda pocos).
local DEJADAS = 3
local dejadas = {}
local function dejarBusca()
	local bu = S.busca
	if bu and bu.r and not bu.r.soltado then
		for k = #dejadas, 1, -1 do if dejadas[k].r == bu.r then table.remove(dejadas, k) end end
		table.insert(dejadas, 1, bu)
		dejadas[DEJADAS + 1] = nil
	end
	S.busca, S.enBusqueda = nil, false
end
local function retomarBusca(pc, px, py, to, tz, aviso)
	if not V.RetomarCamino then return nil end
	for k = 1, #dejadas do
		local bu = dejadas[k]
		if deEsta(bu, pc, to, tz) then
			table.remove(dejadas, k)
			if bu.r.estado == "fallo" then return nil end
			-- (su camino salía de otro lado: aquí ya no sirve; se pide y busca desde ti, sin ir en recta mientras)
			if V.RehariaCamino and not bu.r.trabajo and V.RehariaCamino(bu.r, px, py) then return nil end
			if not V.RetomarCamino(bu.r, aviso) then return nil end
			-- (lo que estuvo dejada no cuenta como tiempo de hallarlo)
			bu.ver, bu.visto = nil, nil
			if not bu.hallado then bu.en, bu.tDatos, bu.tPelea, bu.tBusca = P.Ahora(), nil, nil, nil end
			S.busca = bu
			return bu
		end
	end
	return nil
end

-- Un camino nuevo para la flecha: el seguidor te alcanza sobre él (empieza donde vas: si se pidió
-- desde otro lugar, en lo que caminaste desde ahí más su ventana).
local function tomarCamino(leg, pts, fuente, estado, pc, px, py, dx, dy, r)
	local to = leg.to
	local st = Sg.Nuevo(pts)
	local caminado = (dx and dy) and yardas(pc, px, py, pc, dx, dy) or 0
	Sg.Alcanzar(st, px, py, caminado + Sg.VENTANA)
	local ca = { pts = pts, fuente = fuente, estado = estado, sg = st, c = pc, tx = to.wx, ty = to.wy, para = S.para,
		r = r, largo = st.total, i = 2 * st.sigue - 1, en = P.Ahora() }
	S.camino = ca
	publicar({ c = pc, pts = pts, fuente = fuente, estado = estado, tx = to.wx, ty = to.wy, sigue = st.sigue })
	ca.geo = geo
	S.caminos, S.pedidosSin, S.fallosSeguidos = (S.caminos or 0) + 1, 0, 0
	return ca
end

-- Sin camino (honesto): recta, y se reintenta pasado un rato y unos pasos.
-- (cada fallo seguido de la misma caminata dobla la espera y los pasos, hasta 8 veces: una
-- búsqueda que no halla nada es de las caras, y no se repite en bucle)
-- Tu altura y si estás bajo techo (para «cambiaste de piso», «saliste del edificio»).
local function pisoYTecho()
	local z = V.Altura and V.Altura() or nil
	local Se = P.Senderos
	local adentro = Se and Se.Adentro and Se.Adentro()
	return z, adentro
end

local function sinCamino(pc, px, py, motivo, to)
	if S.camino ~= false and P.Atorado then
		P.Atorado.Contar("sinCamino")
		-- 1.8.6 (3): de dónde a dónde no hubo camino (se guarda con las medidas; tools/leer_juego.py lo enseña)
		if to and P.Atorado.AnotarSin then P.Atorado.AnotarSin(pc, px, py, to.wx, to.wy, motivo) end
	end
	S.camino = false
	S.fallosSeguidos = (S.fallosSeguidos or 0) + 1
	S.falloEn, S.falloC, S.falloX, S.falloY, S.falloMotivo = P.Ahora(), pc, px, py, motivo
	S.falloZ, S.falloAdentro = pisoYTecho()
end

-- ¿Ya toca volver a pedirlo tras un fallo?
local function reintentarFallo(pc, px, py, ahora)
	local k = 2 ^ min(max(0, (S.fallosSeguidos or 1) - 1), 3)
	local lejos = yardas(pc, px, py, S.falloC, S.falloX, S.falloY)
	return lejos >= REINTENTO_LEJOS * k or (ahora - (S.falloEn or -huge) >= REINTENTO_SIN * k and lejos >= REINTENTO_YD_SIN * k)
end

-- 1.5.8 (integración; lo que cuidaba NAV3 de la 1.5.5, prueba_155_seguir): tras un fallo, lo que cambia la
-- respuesta SIN moverte también vuelve a pedir el camino, sin esperar sus 15 s ni sus 25 yd: saliste o
-- entraste a un edificio, cambiaste de piso (FALLO_PISO yd de altura), o el fallo fue de paso (un error,
-- no «sin camino» ni «lejos», que desde el mismo lugar dan lo mismo) y pasaron FALLO_SEG s (dobla con cada
-- fallo seguido, como lo demás). -> "techo" | "piso" | "tiempo" | nil
local FALLO_PISO, FALLO_SEG = 6, 20
local FALLO_DE_FONDO = { sinCamino = true, lejos = true, redLarga = true, sinDatos = true } -- (desde el mismo lugar, lo mismo)
local function senalFallo(ahora)
	if not S.falloC then return nil end
	local z, adentro = pisoYTecho()
	if adentro ~= nil and S.falloAdentro ~= nil and adentro ~= S.falloAdentro then return "techo" end
	if z and S.falloZ and abs(z - S.falloZ) >= FALLO_PISO then return "piso" end
	local k = 2 ^ min(max(0, (S.fallosSeguidos or 1) - 1), 3)
	if not FALLO_DE_FONDO[S.falloMotivo] and ahora - (S.falloEn or huge) >= FALLO_SEG * k then return "tiempo" end
	return nil
end

-- La red de los bots que mide más de RED_MAX veces la recta no guía la flecha (sus huecos: el Gran
-- Elevador, Theramore → Gadgetzan por Desolace, 8,5 veces la recta).
local function redLarga(pts, pc, x1, y1, to)
	local recto = yardas(pc, x1, y1, to.c, to.wx, to.wy)
	return recto > 0 and largoDe(pts) > recto * RED_MAX
end

-- 1.5.1: vuelo contra caminar con el largo de verdad. Una caminata sola cuyo camino por
-- los Senderos mide más de RODEO_VUELO veces la recta (un cerro, una bahía) se vuelve a
-- planear una vez con ese largo (P.Rodeo lo da a Ruta.lua): si un vuelo o un barco gana,
-- la flecha lo dice. (1.5.8: solo con el PRIMER camino fino del destino; antes también con el
-- de después de salirte, y el plan se rehacía a media caminata: «Camina al maestro de vuelo».)
local RODEO_VUELO, RODEO_MIN = 1.6, 200 -- veces la recta; yardas de recta como mínimo
local rodeo -- { para, c, wx, wy (la llegada), sc, sx, sy (la salida), f }
function P.Rodeo(c, wx, wy, hc, hx, hy)
	local r = rodeo
	if not r or r.c ~= hc or r.sc ~= c then return nil end
	if yardas(hc, hx, hy, r.c, r.wx, r.wy) > 5 or yardas(c, wx, wy, r.sc, r.sx, r.sy) > 150 then return nil end
	return r.f
end
function P.AlCaminoNuevo(leg, ca, pc, px, py)
	if ca.fuente ~= "senderos" or not (S.legs and #S.legs == 1 and leg == S.legs[1]) then return end
	if B.Ajuste and B.Ajuste("nav.travel") == false then return end
	if S.rodeoMirado == S.para then return end -- (1.5.8: el primer camino del destino, nada más)
	S.rodeoMirado = S.para
	if rodeo and rodeo.para == S.para then return end -- (una vez por destino)
	local to = leg.to
	local recto = yardas(pc, px, py, to.c, to.wx, to.wy)
	local largo = ca.largo or (ca.resto and ca.resto[1])
	if not (recto >= RODEO_MIN and largo and largo > recto * RODEO_VUELO) then return end
	rodeo = { para = S.para, c = to.c, wx = to.wx, wy = to.wy, sc = pc, sx = px, sy = py, f = largo / recto }
	S.otraVez = true
end
function P.OlvidarRodeo() rodeo = nil S.rodeoMirado = nil end

---------------------------------------------------------------------------
-- 1.5.5 (NAV3): la red de antes es el último recurso (1.5.8: y solo si es corta, RED_MAX). Un
-- camino de la red que salió por un fallo se vuelve a pedir a los Senderos cuando algo puede
-- cambiar su respuesta:
--   * te moviste REINTENTO_YD desde donde se pidió (otra salida);
--   * cambiaste de piso (tu altura, REINTENTO_PISO yd) o entraste o saliste (bajo techo);
--   * pasaron REINTENTO_SEG, solo si el fallo fue de paso (combate, la entrada, un error):
--     desde el mismo lugar, «sin camino» y «lejos» dan lo mismo.
-- Antes de buscar de veras se les pregunta sin buscar (op.leer): si ya saben que de ahí no
-- hay camino (su memoria de fallos) o ya lo están buscando, se espera otra señal. Cada vez
-- que vuelve a fallar, las yardas y la espera se doblan (hasta REINTENTO_TOPE veces): nada de
-- búsquedas en bucle. Nunca en combate, ni en el repaso sin flecha, y a lo más una revisión
-- cada REINTENTO_MIRAR s (unas restas: nada por cuadro).
--   S.red = { tc, tx, ty (a dónde), c, x, y, z, adentro (de dónde y cómo), en, veces, motivo }
--   S.reintentos: cuántas veces se volvió a pedir (para /alfa viaje y el banco)
---------------------------------------------------------------------------
local REINTENTO_YD, REINTENTO_SEG, REINTENTO_PISO = 60, 20, 6
local REINTENTO_TOPE, REINTENTO_MIRAR = 8, 0.5
local DE_FONDO = { sinCamino = true, lejos = true } -- (los fallos que no cambian sin moverte)
local SOLO_LEER = { leer = true }

-- ¿Los Senderos ya saben algo de esta pregunta, sin buscar? -> "camino" | motivo | nil (no saben)
local function senderosSaben(pc, px, py, to, tz)
	local f = V.Sendero
	if type(f) ~= "function" then return "sinDatos" end
	local ok, pts, info = pcall(f, pc, px, py, to.wx, to.wy, nil, nil, tz, SOLO_LEER)
	if not ok then return "sinDatos" end
	if pts then return "camino" end
	if info == "sinCache" then return nil end
	return info or "sinDatos"
end
S.SenderosSaben = senderosSaben

-- Se tomó la red (o volvió a salir la red tras volver a pedir): de dónde, cómo y por qué.
local function anotarRed(to, tz, pc, px, py)
	local r = S.red
	if not (r and r.tc == to.c and abs(r.tx - to.wx) < 1 and abs(r.ty - to.wy) < 1) then
		r = { tc = to.c, tx = to.wx, ty = to.wy, veces = 0 }
		S.red = r
	elseif r.pidiendo then
		r.veces = r.veces + 1
	end
	r.pidiendo = nil
	r.c, r.x, r.y = pc, px, py
	r.z, r.adentro = pisoYTecho()
	r.en = P.Ahora()
	r.mirarEn = r.en + REINTENTO_MIRAR
	r.motivo = senderosSaben(pc, px, py, to, tz)
end

-- ¿Ya toca volver a pedirle el camino a los Senderos? -> true (pídelo ya)
local function reintentarRed(to, tz, pc, px, py, ahora)
	local r = S.red
	if not r or r.pidiendo or ahora < (r.mirarEn or 0) then return false end
	r.mirarEn = ahora + REINTENTO_MIRAR
	local k = 2 ^ min(r.veces, 3)
	if k > REINTENTO_TOPE then k = REINTENTO_TOPE end
	local z, adentro = pisoYTecho()
	local senal
	if adentro ~= nil and r.adentro ~= nil and adentro ~= r.adentro then
		senal = "techo"
	elseif z and r.z and abs(z - r.z) >= REINTENTO_PISO then
		senal = "piso"
	elseif yardas(pc, px, py, r.c, r.x, r.y) >= REINTENTO_YD * k then
		senal = "lejos"
	elseif not DE_FONDO[r.motivo] and ahora - r.en >= REINTENTO_SEG * k then
		senal = "tiempo"
	end
	if not senal then return false end
	local saben = senderosSaben(pc, px, py, to, tz)
	if saben ~= nil and saben ~= "camino" then
		-- (lo saben: de aquí tampoco, o ya lo buscan; desde aquí se espera otra señal)
		r.c, r.x, r.y, r.z, r.adentro, r.en = pc, px, py, z, adentro, ahora
		if saben ~= "buscando" then r.motivo = saben end
		return false
	end
	r.pidiendo, r.senal = true, senal
	S.reintentos = (S.reintentos or 0) + 1
	return true
end
S.ReintentarRed = reintentarRed

-- ¿Por dónde camina la flecha ahora? -> "senderos" | "forma" | "red" | nil (derecho), y si la red
-- es por un fallo, cuántas veces se volvió a pedir (para /alfa viaje).
function V.CaminoDeLaFlecha()
	local ca = S.camino
	if not ca then return nil end
	return ca.fuente, S.red and S.red.veces or nil, S.reintentos or 0
end

---------------------------------------------------------------------------
-- Pedir y mirar el camino (el adaptador: el único lugar que habla con el buscador)
---------------------------------------------------------------------------
-- El buscador avisa al cambiar (alCambiar): la muestra que sigue lo mira sin esperar.
local function alCambiar() S.caminoEn = nil end

-- 1.5.8 (integración, pedido del planificador: docs/notas-1.5.8/planificador.md, contrato): la caminata
-- que la flecha ya tiene por el mapa a pie se le dice al plan (V.AnotarCaminata, una vez por camino): el
-- plan cuenta esas yardas para esa caminata, y si difieren mucho de lo que suponía (300 yd y 25 %) se
-- rehace una vez (S.sucio): así un vuelo o un barco puede ganarle a una caminata que resultó larga, y el
-- plan, la flecha, el rastreador y Hoy dicen el mismo tiempo.
-- 1.7.2 (21): «lo que suponía» es lo que dice el plan (leg.yardas), no solo la recta: con un costo rápido que se quedó
-- corto (1358 yd por 1958), la recta se parecía a lo medido y el plan seguía diciendo lo corto.
local DIFIERE_YD, DIFIERE, SALES = 300, 0.25, 60
local function anotarCaminata(leg, ca, pc, px, py, dx, dy)
	local f = rawget(V, "AnotarCaminata")
	if type(f) ~= "function" or not ca or ca.anotada or not ca.largo then return end
	ca.anotada = true
	local to = leg.to
	local ok, cambia = pcall(f, pc, dx or px, dy or py, to.wx, to.wy, ca.largo, "flecha")
	local de, dice = leg.from, leg.yardas
	if ok and not cambia and de and dice and leg == (S.legs and S.legs[S.ci])
		and yardas(pc, dx or px, dy or py, de.c, de.wx, de.wy) <= SALES then
		local dif = abs(ca.largo - dice)
		cambia = dif >= DIFIERE_YD and dif >= dice * DIFIERE
	end
	if ok and cambia == true then S.otraVez = true end
end

-- 1.5.9: el buscador supo al instante que de aquí allá no se camina (de lo alto de Teldrassil al continente; más lejos
-- de lo que se mide): el plan se entera y toma el portal, el barco o el grifo, en vez de ir derecho al barranco. Solo
-- entre tierras grandes (las zonas del mapa a pie van de la más grande a la más chica): en una roca suelta o con el
-- destino en un hueco, «sin camino» no dice nada del viaje.
local TIERRA_GRANDE, LEJOS_SIN, POR_SIN = 6, 400, 3
local function tierraGrande(c, x, y)
	local Se = P.Senderos
	for _, n in ipairs(Se.Cercanos(c, x, y, 4) or {}) do
		local z = Se.ZonaDe(c, n[1], n[2], n[3])
		if z and z <= TIERRA_GRANDE then return true end
	end
	return false
end
local function anotarSinCamino(r, pc, px, py, to)
	local f = rawget(V, "AnotarCaminata")
	if type(f) ~= "function" or r.motivo ~= "sinCamino" or not r.alInstante then return end
	local recto = yardas(pc, px, py, pc, to.wx, to.wy)
	if not recto or recto < LEJOS_SIN or not (tierraGrande(pc, px, py) and tierraGrande(pc, to.wx, to.wy)) then return end
	local ok, cambia = pcall(f, pc, px, py, to.wx, to.wy, recto * POR_SIN, "sinCamino")
	if ok and cambia == true then S.otraVez = true end
end

-- 1.5.8 (integración, pedido del planificador): mientras la flecha va derecho buscando (o sin camino),
-- el tiempo cuenta lo que se camina según el plan (V.Caminata: lo medido, la tabla del mapa a pie), no
-- la recta × 1,25. Las veces que es la recta (factor = caminata / recta) se miden a lo más cada
-- ESTIMA_SEG s o al moverte ESTIMA_YD yd (la tabla se recorre); en medio, el factor por la recta de
-- ahora (baja contigo). La distancia que enseña la flecha sigue siendo la recta (es a donde apunta).
-- (sin basura de más: una sola tabla para la cuenta y otra para la pregunta, que se reusan;
-- prueba_145_opt cuenta la basura de la flecha en un minuto, y sin paquete la flecha va derecho todo ese rato)
local ESTIMA_SEG, ESTIMA_YD = 10, 100
local CAMINATA_VALE = { medido = true, flecha = true, rapido = true, tabla = true }
local estimaHasta = {}
local function factorBusca(pc, px, py, to, ahora)
	local f = rawget(V, "Caminata")
	if type(f) ~= "function" then return nil end
	local e = S.estima
	if not e then e = {} S.estima = e end
	if not (e.en and e.c == pc and e.tx == to.wx and e.ty == to.wy and ahora - e.en < ESTIMA_SEG
		and yardas(pc, px, py, pc, e.x, e.y) < ESTIMA_YD) then
		local recto = yardas(pc, px, py, pc, to.wx, to.wy)
		estimaHasta.c, estimaHasta.wx, estimaHasta.wy = pc, to.wx, to.wy
		local ok, yd, medida = pcall(f, nil, estimaHasta) -- (nil: tú, con el costo rápido del buscador)
		local factor
		if ok and CAMINATA_VALE[medida] and type(yd) == "number" and recto and recto >= 1 and yd >= recto then
			factor = yd / recto
		end
		e.c, e.tx, e.ty, e.x, e.y, e.en, e.factor, e.medida = pc, to.wx, to.wy, px, py, ahora, factor, ok and medida or nil
	end
	return e.factor
end

-- Con el buscador de la 1.5.8 (V.PedirCamino: docs/notas-1.5.8/buscador.md).
-- (1.8.2, 33: `hasta`, el tramo del camino por donde vas: estar junto a lo ya caminado es seguir en él; ver V.RehariaCamino)
local function pedirNuevo(pc, px, py, to, tz, otraVez, hasta)
	local ok, r = pcall(V.PedirCamino, pc, px, py, to.wx, to.wy, { z2 = tz, urgente = true, alCambiar = alCambiar, otraVez = otraVez,
		hasta = hasta })
	if ok and type(r) == "table" then return r end
	return nil
end

-- 1.8.2 (33): lo que el buscador lleva contado (Senderos.lua, Se.medidas): `buscadas` sube con cada búsqueda que
-- empieza y `pedidos` con cada destino nuevo. Así se sabe, sin preguntarle nada más, si volver a pedir buscó algo.
local function medBuscador()
	local m = P.Senderos and P.Senderos.medidas
	return m and m.buscadas or 0, m and m.pedidos or 0
end

-- 1.9.1 (8): te saliste del camino: ¿ya toca buscar otro? Solo si lo vas a seguir: caminas hacia la flecha. Si vas a otra
-- cosa (tras una presa, a recoger, a pelear) o estás quieto, cada búsqueda caducaba a los 25 yd (62 de las 66 vueltas de
-- la sesión del 21/12): se espera a que voltees, y mientras la flecha apunta a su camino. Si te vas de veras por otro
-- lado, a los OTRO_LADO yd de donde te saliste se busca igual (peleando, no).
local OTRO_LADO = 120
local function quiereOtro(r, px, py)
	local At, g = P.Atorado, geo
	if not (At and At.VaHacia and g) or At.VaHacia(px, py, g.miraX, g.miraY) then return true end
	local de = S.salioDesde
	if not de or de.r ~= r or de.version ~= r.version then
		S.salioDesde = { r = r, version = r.version, x = px, y = py }
		return false
	end
	if P.EnCombate() then return false end
	return sqrt((px - de.x) ^ 2 + (py - de.y) ^ 2) >= OTRO_LADO
end

local function caminoNuevo(leg, pc, px, py, tz, ahora)
	local to = leg.to
	local bu = S.busca
	local ca = S.camino
	local puede = not S.sinBuscar
	-- (1.9.1: su camino ya se tomó y se tiró: no se queda esperando una versión que no llegará)
	-- (mientras busca, `ca` también es nil y se sigue con ella: solo si ya contestó)
	-- (y si la soltaron al cambiar lo que rodeas, V.SoltarTodos, ya nadie la busca: se pide otra)
	if bu and (bu.r.soltado or (ca == nil and bu.ver == bu.r.version and (bu.r.estado == "fallo" or bu.r.pts))) then bu, S.busca = nil, nil end
	if not bu then
		if not puede then return end
		bu = retomarBusca(pc, px, py, to, tz, alCambiar) -- (1.9.1, 9)
	end
	if not bu then
		local _, pedidos0 = medBuscador()
		local r = pedirNuevo(pc, px, py, to, tz)
		if not r then return end
		bu = { r = r, c = pc, tx = to.wx, ty = to.wy, tz = tz, para = S.para, en = ahora }
		S.busca = bu
		S.pedidoEn = ahora
		if P.Atorado then
			P.Atorado.Contar("buscas") -- (1.8.0: medidas de la flecha, Atorado.lua)
			-- (1.8.2, 33: un destino que el buscador ya tenía: el plan se rehízo y se pidió otra vez el mismo lugar)
			if select(2, medBuscador()) == pedidos0 then P.Atorado.Contar("reDestino") end
		end
	end
	local r = bu.r
	-- (buscando de verdad: «buscando el camino…»; esperando el paquete o la pelea, no)
	S.enBusqueda = r.estado == "buscando" and r.motivo == nil
	-- 1.8.1 (punto 15): de qué se fue el tiempo hasta hallarlo (At.Hallado): esperando el mapa a pie (su paquete, o el
	-- rato tras una pantalla de carga), en pelea (el buscador va a 1 ms por cuadro o espera) o buscando de verdad.
	-- Antes se medía todo junto: «7 s el peor» no decía si fue buscar o esperar.
	if not bu.hallado then
		local antes = bu.visto or bu.en
		if antes and ahora > antes then
			local q = bu.que or "tBusca"
			bu[q] = (bu[q] or 0) + (ahora - antes)
		end
		bu.visto = ahora
		bu.que = (r.motivo == "combate" or P.EnCombate()) and "tPelea"
			or ((r.motivo == "esperando" or (V.EsperaDatos and V.EsperaDatos(r))) and "tDatos") or "tBusca"
	end
	-- Otra vez desde tu lugar: te saliste del camino (sin vista), o tras un fallo, pasado su rato.
	if puede and ahora - (S.pedidoEn or -huge) >= RECAMINO then
		-- 1.8.2 (33): te saliste, y se pide otra vez solo si el buscador de veras buscaría desde aquí (V.RehariaCamino): no
		-- si vas junto a lo ya caminado (regresaste por el camino: la flecha ya te lleva hacia adelante) ni si ya lo rehace.
		-- Antes se pedía cada RECAMINO s y en el banco 22 de cada 27 veces no buscaba nada; en el juego de Toxic, 4,5
		-- vueltas por camino. Cerca de una parte de más adelante (cortaste una vuelta) ahora sí busca desde ti.
		local salio = ca and ca.pedir and not r.rehaciendo
		if not salio then S.salioDesde = nil end
		local hasta = ca and ca.sg and ca.pts == r.pts and (2 * ca.sg.k - 1) or nil
		if salio and V.RehariaCamino then
			if ahora - (S.salioMirado or -huge) < RECAMINO then salio = false
			else
				S.salioMirado = ahora
				salio = V.RehariaCamino(r, px, py, hasta) and quiereOtro(r, px, py)
			end
		end
		local otra = salio
			or (r.estado == "fallo" and ahora >= (tonumber(r.reintento) or huge) and S.falloC and reintentarFallo(pc, px, py, ahora))
		-- (1.5.8: tras un fallo, salir de un edificio, cambiar de piso o un fallo de paso: otra vez, sin moverte)
		local senal = not otra and r.estado == "fallo" and senalFallo(ahora) or nil
		if otra or senal then
			S.pedidoEn = ahora
			if senal then S.reintentos = (S.reintentos or 0) + 1 end
			-- 1.8.2 (33): por qué vuelve a buscar, y si de veras buscó (Atorado.lua, las medidas)
			local por = senal and "reSenal" or salio and "reSalio" or "reFallo"
			local buscadas0 = medBuscador()
			if P.Atorado then P.Atorado.Contar("rebuscas") P.Atorado.Contar(por) end
			local r2 = pedirNuevo(pc, px, py, to, tz, senal ~= nil, hasta)
			if P.Atorado and medBuscador() == buscadas0 then P.Atorado.Contar("reVacias") end
			if r2 and r2 ~= r then bu.r, bu.ver, r = r2, nil, r2 end
			-- (la misma `r` que vuelve a buscar: su versión sube al terminar; si no busca, la señal se gasta)
			if senal and r.estado == "fallo" and not r.trabajo then
				S.falloZ, S.falloAdentro = pisoYTecho()
				S.falloEn = ahora
			end
		end
	end
	if r.version == bu.ver then return end
	bu.ver = r.version
	local e, pts = r.estado, r.pts
	if (e == "listo" or e == "forma" or e == "fallo") and type(pts) == "table" and #pts >= 4 then
		if ca and ca.pts == pts then return end
		local fuente = r.fuente or (e == "forma" and "forma" or "senderos")
		local desde = r.desde
		local dx, dy = desde and (desde.x or desde[1]), desde and (desde.y or desde[2])
		if fuente == "red" and redLarga(pts, pc, dx or px, dy or py, to) then
			if not (ca and ca.pts) then sinCamino(pc, px, py, "redLarga", to) end
			return
		end
		ca = tomarCamino(leg, pts, fuente, e, pc, px, py, dx, dy, r)
		ca.tz = tz
		if fuente == "red" then anotarRed(to, tz, pc, px, py) else S.red = nil end
		-- (1.8.0: cuánto tardó en hallarlo, desde que se pidió; un camino por cada cambio)
		if P.Atorado then
			if not bu.hallado and bu.en then bu.hallado = true P.Atorado.Hallado(ahora - bu.en, bu.tDatos, bu.tPelea, bu.tBusca) end
			P.Atorado.Contar("caminos")
		end
		if e == "listo" and P.AlCaminoNuevo then P.AlCaminoNuevo(leg, ca, pc, px, py) end
		if e == "listo" and fuente == "senderos" then anotarCaminata(leg, ca, pc, px, py, dx, dy) end
	elseif e == "fallo" then
		-- (un camino que ya iba bien se sigue aunque rehacerlo desde ti falle)
		if not (ca and ca.pts) then
			sinCamino(pc, px, py, r.motivo, to)
			anotarSinCamino(r, pc, px, py, to)
		end
	elseif ca == false then
		-- (se volvió a buscar tras el fallo: «buscando» otra vez)
		S.camino = nil
	end
end

-- Con el buscador de la 1.5.7 (V.Camino): una pregunta en vuelo se sigue mirando DESDE DONDE SE
-- PIDIÓ (así la búsqueda no se tira al moverte: antes, a 66 yd de su salida, empezaba otra), y el
-- camino que llega tarde te alcanza.
local function caminoViejo(leg, pc, px, py, tz, ahora)
	local to = leg.to
	if S.sinBuscar or P.EnCombate() then return end
	local ca = S.camino
	local bu = S.busca
	if not bu then
		local pedir = false
		if ca == nil then
			pedir = ahora >= (S.esperaHasta or -huge)
		elseif ca == false then
			pedir = reintentarFallo(pc, px, py, ahora)
		elseif ca.reintento and ahora >= ca.reintento then
			pedir = true
		elseif ca.pedir then
			-- (si la pregunta de antes desde fuera no dio otro camino, desde ahí mismo se espera el
			-- doble cada vez; desde otro lugar, REINTENTO_YD_SIN yd más allá, es otra pregunta)
			local otroLugar = yardas(pc, px, py, pc, S.pedidoX, S.pedidoY) >= REINTENTO_YD_SIN
			pedir = ahora - (S.pedidoEn or -huge) >= RECAMINO * (otroLugar and 1 or 2 ^ min(S.pedidosSin or 0, 4))
		elseif ca.fuente == "red" and reintentarRed(to, tz, pc, px, py, ahora) then
			pedir = true
		end
		if not pedir then return end
		bu = { c = pc, x1 = px, y1 = py, tx = to.wx, ty = to.wy, para = S.para }
		S.busca, S.pedidoEn, S.pedidoX, S.pedidoY = bu, ahora, px, py
		S.caminoEn = nil
		-- (de dónde se pidió cada camino de esta caminata: ver «reuso» abajo)
		local og = S.origenes
		if not (og and og.para == S.para and og.tx == to.wx and og.ty == to.wy) then
			og = { para = S.para, tx = to.wx, ty = to.wy }
			S.origenes = og
		end
		if #og >= 8 then table.remove(og, 1) end
		og[#og + 1] = { px, py }
	end
	if S.caminoEn ~= nil and ahora - S.caminoEn < MIRAR_PEDIDO then return end
	S.caminoEn = ahora
	S.enBusqueda = false
	local pts, motivo = V.Camino(pc, bu.x1, bu.y1, to.wx, to.wy, nil, tz)
	-- El buscador de la 1.5.7 contesta a una pregunta cercana (66 yd, 120 s) con el camino que ya
	-- tenía y tu lugar pegado al principio: de ti DE REGRESO a donde se pidió aquel. Ese primer
	-- tramo se quita (nunca hacia atrás): queda el camino de antes y el seguidor te alcanza en él.
	local ox, oy
	if pts and #pts >= 6 and abs(pts[1] - bu.x1) < 0.5 and abs(pts[2] - bu.y1) < 0.5 then
		local og = S.origenes
		for j = 1, og and #og - 1 or 0 do
			local o = og[j]
			if abs(pts[3] - o[1]) < 0.5 and abs(pts[4] - o[2]) < 0.5 then ox, oy = o[1], o[2] break end
		end
		if ox then
			local sin = {}
			for k = 3, #pts do sin[k - 2] = pts[k] end
			pts = sin
			-- (si es el mismo que ya sigue la flecha, no hay camino nuevo: se sigue ese)
			if ca and ca.pts and #ca.pts == #pts and abs(ca.pts[1] - pts[1]) < 0.5 and abs(ca.pts[2] - pts[2]) < 0.5
				and abs(ca.pts[#pts - 1] - pts[#pts - 1]) < 0.5 then
				S.busca = nil
				S.pedidosSin = (S.pedidosSin or 0) + 1
				return
			end
		end
	end
	if pts and #pts >= 4 then
		S.busca = nil
		if ox then bu.x1, bu.y1 = ox, oy end -- (el camino es del lugar de aquella pregunta: te alcanza desde ahí)
		local fuente = V.FuenteCamino and V.FuenteCamino() or "senderos"
		if ca and ca.pts and fuente == "red" and ca.fuente ~= "red" then -- (no se cambia un camino por la red)
			S.pedidosSin = (S.pedidosSin or 0) + 1
			return
		end
		if fuente == "red" and redLarga(pts, pc, bu.x1, bu.y1, to) then
			if V.SenderosPendiente and V.SenderosPendiente(pc) then
				-- (el paquete o la entrada: se vuelve a pedir en un rato; mientras, recta)
				S.esperaHasta = ahora + ESPERA_PAQUETE
				if ca == false then S.camino = nil end
			elseif not (ca and ca.pts) then
				sinCamino(pc, px, py, "redLarga", to)
			end
			return
		end
		ca = tomarCamino(leg, pts, fuente, "listo", pc, px, py, bu.x1, bu.y1, nil)
		if fuente == "red" then
			if V.SenderosPendiente and V.SenderosPendiente(pc) then ca.reintento = ahora + ESPERA_PAQUETE
			else anotarRed(to, tz, pc, px, py) end
		else
			S.red = nil
			if P.AlCaminoNuevo then P.AlCaminoNuevo(leg, ca, pc, px, py) end
		end
	elseif motivo == "preparando" or motivo == "buscando" then
		-- (sigue buscando: se mira otra vez)
		S.enBusqueda = true
	elseif pts or SIN_CAMINO[motivo] then
		S.busca = nil
		if ca and ca.pts then S.pedidosSin = (S.pedidosSin or 0) + 1 else sinCamino(pc, px, py, motivo, to) end
	else
		-- (en combate, el paquete por cargar...: se vuelve a pedir en un rato)
		S.busca = nil
		S.esperaHasta = ahora + ESPERA_PAQUETE
		if ca == false then S.camino = nil end
	end
end

-- La vista recta del seguidor (campo abierto): la del buscador; sin ella, la de antes (celdas
-- abiertas de la capa 0, Se.Derecho). Nunca en combate.
local vistaC
local function vistaRecta(x1, y1, x2, y2)
	local f = V.VistaRecta
	if type(f) == "function" then
		local ok, si = pcall(f, vistaC, x1, y1, x2, y2)
		return ok and si == true
	end
	local Se = P.Senderos
	if not (Se and Se.Derecho and Se.Celda) then return false end
	local R1, C1 = Se.Celda(x1, y1)
	local R2, C2 = Se.Celda(x2, y2)
	local ok, si = pcall(Se.Derecho, vistaC, R1, C1, R2, C2)
	return ok and si == true
end

local function porCamino(leg, pc, px, py)
	local to = leg.to
	if to.c ~= pc then return nil end
	-- 1.5.1: «Caminar por caminos de verdad» (nav.navRouting) apagado: derecho a cada parada.
	if B.Ajuste and B.Ajuste("nav.navRouting") == false then
		publicarRecta(pc, px, py, to.wx, to.wy, "apagado")
		return nil
	end
	local ahora = P.Ahora()
	-- (1.5.0, Senderos: con la altura del destino, el piso de llegada: la ciudad bajo la montaña, no su cima)
	local tz = tonumber(to.z)
	if not tz and S.legs and leg == S.legs[#S.legs] then tz = select(4, V.MundoDestino()) end
	-- Lo de otra caminata (otro destino u otro fin de tramo) ya no vale; rehacer el plan con la misma
	-- caminata sí conserva el camino y la búsqueda (1.5.8: antes cada plan nuevo los tiraba).
	local ca = S.camino
	if ca and ca.tx and not deEsta(ca, pc, to, tz) then ca = nil S.camino, S.fallosSeguidos = nil, 0 end
	if ca == false and not (S.falloC == pc and S.falloPara == S.para and S.falloTx == to.wx and S.falloTy == to.wy) then
		ca = nil
		S.camino, S.fallosSeguidos = nil, 0
	end
	if S.busca and not deEsta(S.busca, pc, to, tz) then dejarBusca() end
	-- (1.5.8, integración: los fallos seguidos son de ESTA caminata: los de otro destino no doblan su espera;
	-- antes un destino sin camino a pie hacía esperar 8 veces más los reintentos del siguiente)
	if ca == nil and (S.fallosSeguidos or 0) > 0
		and not (S.falloC == pc and S.falloPara == S.para and S.falloTx == to.wx and S.falloTy == to.wy) then
		S.fallosSeguidos = 0
	end
	if type(V.PedirCamino) == "function" then
		caminoNuevo(leg, pc, px, py, tz, ahora)
	else
		caminoViejo(leg, pc, px, py, tz, ahora)
	end
	ca = S.camino
	if ca == false then S.falloPara, S.falloTx, S.falloTy = S.para, to.wx, to.wy end
	if not (ca and ca.pts and #ca.pts >= 4) then
		-- (sin camino todavía: «buscando» si el buscador busca; «espera» si espera algo: el paquete del
		-- mapa a pie, salir de la pelea, otra pregunta en un rato)
		publicarRecta(pc, px, py, to.wx, to.wy, ca == false and "sinCamino" or (S.enBusqueda and "buscando" or "espera"))
		-- (el tiempo, lo que se camina según el plan: S.Remaining)
		S.factorRecta = factorBusca(pc, px, py, to, ahora)
		return nil
	end
	-- (un camino puesto desde fuera, sin seguidor todavía: el banco, una prueba)
	if not ca.sg then
		ca.sg = Sg.Nuevo(ca.pts)
		Sg.Alcanzar(ca.sg, px, py, Sg.VENTANA)
		ca.c, ca.tx, ca.ty, ca.para, ca.largo = pc, to.wx, to.wy, S.para, ca.sg.total
		ca.fuente, ca.estado = ca.fuente or "senderos", ca.estado or "listo"
	end
	if geo == nil or ca.geo ~= geo then
		publicar({ c = pc, pts = ca.pts, fuente = ca.fuente, estado = ca.estado, tx = to.wx, ty = to.wy })
		ca.geo = geo
	end
	vistaC = pc
	local mx, my, yd, fuera, pide = Sg.Paso(ca.sg, px, py, not P.EnCombate() and vistaRecta or nil, ahora)
	-- (la red de los bots es burda, recta entre sus puntos: se pide otra cosa a FUERA_RED yd, y si no,
	-- cuando reintentarRed lo dice)
	if pide and ca.fuente == "red" and fuera <= FUERA_RED then pide = false end
	-- (la forma de la ruta —rectas entre puertas— no se vuelve a pedir: su camino fino ya viene)
	if pide and ca.fuente == "forma" and fuera <= FUERA_RED then pide = false end
	ca.pedir = pide or nil
	-- (lo de antes, para quien lo lea: el punto que sigue y si te saliste)
	ca.i, ca.fuera = 2 * ca.sg.sigue - 1, pide or nil
	local g = geo
	S.geoTocada = true
	g.sigue, g.miraX, g.miraY, g.yardas, g.fuera = ca.sg.sigue, mx, my, yd, fuera
	if P.Cumple then P.Cumple.Paso(pc, to.wx, to.wy, yd, ahora) end -- (1.9.1, 14: lo prometido contra lo real)
	-- 1.5.10: aquí adelante se baja (saltar al agua, dejarte caer): la flecha lo dice (avisoCamino en Arrow.lua)
	local bajas = V.BajadasDe and V.BajadasDe(ca.pts)
	g.baja = nil
	if bajas then
		for k = max(1, ca.sg.sigue - 1), min(ca.sg.n, ca.sg.sigue + 3) do
			if bajas[k] and yardas(pc, px, py, pc, ca.pts[2 * k - 1], ca.pts[2 * k]) <= BAJA_AVISO then
				g.baja = bajas[k]
				-- (y si llevas BAJA_TOPE s caminando junto a ella sin bajar, no se puede: otro camino)
				local bx, by = ca.pts[2 * k - 1], ca.pts[2 * k]
				if yardas(pc, px, py, pc, bx, by) <= BAJA_JUNTO then
					local dt = ahora - (ca.bajaEn or ahora)
					if ca.bajaX and dt > 0 and dt < 1 and yardas(pc, px, py, pc, ca.bajaX, ca.bajaY) / dt > 1 then
						ca.bajaSeg = (ca.bajaSeg or 0) + dt
					end
					ca.bajaEn, ca.bajaX, ca.bajaY = ahora, px, py
					if (ca.bajaSeg or 0) > BAJA_TOPE and P.Senderos and P.Senderos.VetarBajadas then
						P.Senderos.VetarBajadas(pc, bx, by, 3)
						if ca.r and V.SoltarCamino then V.SoltarCamino(ca.r) end
						S.camino, S.busca = nil, nil
					end
				end
				break
			end
		end
	end
	-- 1.8.0 (cerros y cuevas): antes de entrar a la cueva o de una cuesta empinada, la flecha lo dice (avisoCamino en
	-- Arrow.lua, después de las bajadas)
	g.avisa = nil
	if not g.baja and P.Atorado then g.avisa = P.Atorado.AvisoAdelante(ca) end
	-- 1.8.0: ¿caminas hacia la flecha sin avanzar? Ese tramo se cierra un rato y se busca otro (Atorado.lua)
	if S.camino == ca and P.Atorado then P.Atorado.Paso(leg, ca, pc, px, py, mx, my, yd, fuera, ahora) end
	return mx, my, yd
end
S.PorCamino = porCamino

-- 1.5.1: un tramo de piedra o de hechizo que no tomaste (te fuiste caminando, o la
-- piedra sigue lista pasado un minuto): ese tramo se deja fuera para este destino y se
-- planea de nuevo (antes «Piedra de hogar a X» se quedaba todo el camino).
local PIEDRA_LEJOS, PIEDRA_ESPERA = 90, 60 -- yardas; segundos
local claveEvitar -- (abajo, con «Saltar este tramo»)
local function piedraOlvidada(leg, pc, px, py)
	local from = leg.from
	local lejos = from and from.c == pc and yardas(pc, px, py, from.c, from.wx, from.wy) > PIEDRA_LEJOS
	local tarde = P.Ahora() - (S.desde or P.Ahora()) > PIEDRA_ESPERA
	if tarde and leg.kind == "hearth" and P.PiedraLista and not P.PiedraLista() then tarde = false end
	if not (lejos or tarde) then return false end
	local k = claveEvitar(leg)
	if k then
		local ev = P.Evitar()
		ev[k] = true
		P.evitarVersion = P.evitarVersion + 1
	end
	S.sucio = true
	return true
end

---------------------------------------------------------------------------
-- 1.7.0: ¿ya vas en él o sigues esperando? Antes bastaba con estar lejos del muelle: en el
-- andén del tranvía (otro mapa del juego, el 369, que no cuenta como instancia) Alfa te daba
-- por zarpado al cruzar la puerta y al minuto anunciaba «Ya casi llegamos: Ventormenta» con
-- Toxic todavía esperando en Forjaz. Igual al irte caminando del muelle, o con la piedra.
--   * el tranvía: por dónde vas del túnel (tu lugar en el mapa 369); el andén no es ir en él
--   * un barco o un zepelín: te alejas del muelle más rápido de lo que caminas (tu velocidad
--     no cuenta la del barco), o ya pasó la pantalla de carga a la mitad del mar
--   * si te alejas con tus pies (o tu montura), no zarpaste: el viaje se vuelve a planear
---------------------------------------------------------------------------
local AJENO, VECES, SALTO, SIN_LEER = 4, 3, 45, 17 -- yd/s de más que no son tuyas; segundos seguidos; un brinco; sin leer tu velocidad
local CARGA_MAR = 3000 -- yd: la pantalla de carga de un barco te deja así de cerca del otro muelle

local function soltarMuelle()
	S.abordo, S.abordoEn, S.limite, S.salioEn, S.avance, S.enTunel = false, nil, nil, nil, nil, nil
	S.sucio = true
end

local function zarpo(v)
	if S.salioEn == v then return end
	S.salioEn = v
	guardar()
end

local function tuVelocidad()
	local f = rawget(_G, "GetUnitSpeed")
	if type(f) ~= "function" then return nil end
	local ok, v = pcall(f, "player")
	return ok and P.Numero(v) or nil
end

local function llegasteAlMuelle(leg)
	S.abordo, S.abordoEn = true, P.Ahora()
	S.limite = P.Ahora() + 2 * ((leg.seconds or 0) + 60)
	guardar()
end

-- Dónde vas del túnel: 0 en el andén de salida, 1 en el de llegada.
local function delTunel(leg, py)
	local largo = TUNEL.ventormenta - TUNEL.forjaz
	local deVentormenta = (leg.from.wx or 0) < -6600
	local va = (deVentormenta and TUNEL.ventormenta - py or py - TUNEL.forjaz) / largo
	return max(0, min(1, va)), va * largo > TUNEL.anden
end

-- 1.7.1 (P2): para /alfa confirmar, una vez por viaje: ¿el andén del juego está donde Alfa cree? Esperaste en
-- él y el tranvía se fue contigo (true), o Alfa te da «a bordo» estando quieto (false). Si ya ibas en marcha
-- (un /reload a medio túnel), no dice nada.
local function sondaTunel(lejos, py)
	local s = S.sondaTunel
	if not s then S.sondaTunel = { en = P.Ahora(), py = py, lejos = lejos } return end
	if s.dicho then return end
	local espera, bien = P.Ahora() - s.en, nil
	if not s.lejos then
		if not lejos then return end
		bien = true
	elseif abs(py - s.py) <= 5 then
		if espera < 10 then return end
		bien = false
	end
	s.dicho = true
	if bien ~= nil and B.Emitir then B.Intentar("viaje.sondaTunel", B.Emitir, "ALFA_TRANVIA", bien, espera) end
end

-- Quién te mueve, de un segundo a otro: true (el barco), false (tú) o nil (todavía no se sabe).
local function pisar(px, py)
	local m = S.paso or {}
	m.en, m.x, m.y, m.v, m.si, m.no = P.Ahora(), px, py, tuVelocidad(), 0, 0
	S.paso = m
end
local function teMueve(px, py)
	local ahora, v = P.Ahora(), tuVelocidad()
	local m = S.paso
	if not m then pisar(px, py) return nil end
	if v and (not m.v or v > m.v) then m.v = v end
	local dt = ahora - m.en
	local dx, dy = px - m.x, py - m.y
	local d = sqrt(dx * dx + dy * dy)
	if d > 2 * SALTO and d > SALTO * dt then return true end
	if dt < 1 then return nil end
	local r = d / dt
	if m.v and r > m.v + AJENO or not m.v and r > SIN_LEER then m.si, m.no = m.si + 1, 0
	elseif m.v and m.v > 1 and r > 1 then m.si, m.no = 0, m.no + 1
	else m.si, m.no = 0, 0 end
	m.en, m.x, m.y, m.v = ahora, px, py, v
	if m.si >= VECES then return true end
	if m.no >= VECES then return false end
	return nil
end

-- En el tramo de un barco, un zepelín o el tranvía, a d yardas del muelle de salida.
local function enElMuelle(leg, pc, px, py, d)
	local carga = S.carga
	S.carga, S.enTunel = nil, nil
	if leg.kind == "tram" then
		if pc == TUNEL.mapa then
			if not S.abordo then llegasteAlMuelle(leg) end
			S.enTunel = true
			local va, lejos = delTunel(leg, py)
			S.avance = va
			zarpo(lejos and (S.salioEn or P.Ahora()) or nil)
			sondaTunel(lejos, py)
			return
		end
		S.avance, S.sondaTunel = nil, nil
		zarpo(nil)
		if d <= BOARD then
			if not S.abordo then llegasteAlMuelle(leg) end
		elseif d > LEAVE or S.abordo and P.Ahora() > (S.limite or huge) then
			soltarMuelle()
		end
		return
	end
	if carga and d > LEAVE then
		-- Tras una pantalla de carga: el barco te deja en el mar del otro continente, cerca de su muelle.
		local to = leg.to
		if pc == leg.from.c or yardas(pc, px, py, to.c, to.wx, to.wy) > CARGA_MAR then return soltarMuelle() end
		zarpo(S.salioEn or P.Ahora())
	end
	if d <= BOARD then
		-- (de vuelta en el muelle: el barco no había salido)
		S.dejo = nil
		pisar(px, py)
		zarpo(nil)
		if not S.abordo then llegasteAlMuelle(leg)
		elseif P.Ahora() > (S.limite or huge) then S.sucio = true end
	elseif not S.abordo then
		if d > LEAVE then S.sucio = true end
	elseif P.Ahora() > (S.limite or huge) then
		S.sucio = true
	elseif not S.salioEn then
		S.dejo = S.dejo or P.Ahora()
		local mueve = teMueve(px, py)
		if mueve and d > LEAVE then
			zarpo(S.dejo)
		elseif mueve == false and d > 2 * LEAVE then
			soltarMuelle()
		end
	end
end

function S.Apuntar(pc, px, py)
	if not S.Active() then return nil end
	local legs = S.legs
	while legs[S.ci] do
		local leg = legs[S.ci]
		local kind = leg.kind
		if kind == "walk" then
			if S.ci == #legs then return nil end
			local to = leg.to
			local d = yardas(pc, px, py, to.c, to.wx, to.wy)
			-- (el camino por la red a pie lo pone V.Muestra, solo si guía Alfa)
			if d > (leg.radius or REACH) then return "walk", to.c, to.wx, to.wy end
			avanzar()
		elseif kind == "fly" then
			local from = leg.from
			if yardas(pc, px, py, from.c, from.wx, from.wy) > LEAVE then S.sucio = true end
			return "instruction", from.c, from.wx, from.wy
		else
			local to = leg.to
			if yardas(pc, px, py, to.c, to.wx, to.wy) <= DOCK_ARRIVE then
				avanzar()
			elseif kind == "hearth" or kind == "teleport" then
				piedraOlvidada(leg, pc, px, py)
				return "instruction", to.c, to.wx, to.wy
			else
				local from = leg.from
				local d = yardas(pc, px, py, from.c, from.wx, from.wy)
				if RIDES[kind] then
					enElMuelle(leg, pc, px, py, d)
				elseif not S.abordo and d <= BOARD then
					S.abordo = true
					S.abordoEn = P.Ahora()
					S.limite = P.Ahora() + 2 * ((leg.seconds or 0) + 60)
					guardar()
				elseif S.abordo and not S.salioEn and d > LEAVE then
					-- 1.5.1: a bordo y lejos del muelle: el barco ya salió (antes se contaba el
					-- viaje desde que llegabas a esperar: «¡Tierra a la vista!» en el muelle).
					-- (más allá de LEAVE, no BOARD: ir a un vendedor junto al muelle no es zarpar)
					S.salioEn = P.Ahora()
					guardar()
				elseif S.salioEn and d <= BOARD then
					-- (de vuelta en el muelle: el barco no había salido)
					S.salioEn = nil
					guardar()
				elseif S.abordo and P.Ahora() > (S.limite or huge) then
					S.sucio = true
				elseif not S.abordo and d > LEAVE then
					S.sucio = true
				end
				return "instruction", from.c, from.wx, from.wy
			end
		end
	end
	return nil
end

---------------------------------------------------------------------------
-- La muestra de la flecha (lo que daba Nav.Sample)
---------------------------------------------------------------------------
local OCULTOS = { none = true, instance = true, taxi = true, unknown = true }
function V.EstadoOculto(estado) return OCULTOS[estado] or false end

-- El piso del destino ("up" | "down" | nil): cerca de él, con su altura (z)
-- y la tuya (V.Altura, si el juego la da), si quedó arriba o abajo de ti.
local PISO_CERCA, PISO_ALTO = 20, 6 -- yardas: así de cerca se mira; así de alto es un piso
local piso
function V.Piso() return piso end
function V.Fuente() return P.fuente end

local function pisoDe(d)
	local _, _, _, tz = V.MundoDestino()
	if not (tz and d and d <= PISO_CERCA) then return nil end
	local z = V.Altura and V.Altura() or nil
	if not z then return nil end
	if tz - z > PISO_ALTO then return "up" end
	if z - tz > PISO_ALTO then return "down" end
	return nil
end

-- 1.5.0: los elevadores (Cima del Trueno, Entrañas, el Gran Elevador...). Si tu
-- destino está en otro piso (su altura y la tuya, si el juego las da) y un
-- elevador une los dos pisos cerca de ti y del destino, la flecha va al
-- elevador y dice arriba o abajo (el mismo glifo del piso). -> elevador, sube | nil
local ELEV_RADIO, ELEV_PISO, ELEV_META = 300, 8, 25 -- yardas: cerca; tu piso; el piso del destino
local function elevadorPara(pc, px, py, tx, ty)
	local _, _, _, tz = V.MundoDestino()
	local z = tz and V.Altura and V.Altura()
	if not (z and tz) or abs(tz - z) < 2 * PISO_ALTO then return nil end
	local red = P.Red()
	local lista = red and red.elevadores
	if not (lista and lista[1]) then return nil end
	local sube = tz > z
	local mejor, md
	for i = 1, #lista do
		local e = lista[i]
		if e.c == pc then
			local yo, meta = yardas(pc, px, py, pc, e.wx, e.wy), yardas(pc, tx, ty, pc, e.wx, e.wy)
			local desde, hasta = sube and e.abajo or e.arriba, sube and e.arriba or e.abajo
			if yo <= ELEV_RADIO and meta <= ELEV_RADIO and abs(z - desde) <= ELEV_PISO and abs(tz - hasta) <= ELEV_META
				and (not md or yo + meta < md) then
				mejor, md = e, yo + meta
			end
		end
	end
	return mejor, sube
end
S.ElevadorPara = elevadorPara

-- Derecho al destino (o por la red a pie en el último tramo), con la llegada:
-- el sonido y NAV_ARRIVED, una vez por llegada (alejarte la vuelve a armar).
local function directa(t, pc, px, py)
	piso = nil
	local tc, tx, ty = V.MundoDestino()
	if not tc then return "unknown" end
	if not pc then return "nopos" end
	if pc ~= tc then return "far" end
	-- (1.5.5: hacia dónde acaba lo que dice la flecha: el destino; UltimaMuestra lo da a Hoy)
	S.haciaN, S.haciaO = tx - px, ty - py
	local e, sube = elevadorPara(pc, px, py, tx, ty)
	if e then
		piso = sube and "up" or "down"
		local d1, a1, dn1, dw1 = toward(px, py, e.wx, e.wy)
		-- (1.5.8: lo que sigue la flecha es eso: derecho al elevador; y de ahí sale el rumbo)
		S.PublicarRecta(pc, px, py, e.wx, e.wy, "elevador")
		S.haciaN, S.haciaO = dn1, dw1
		return "travel", d1 + yardas(pc, e.wx, e.wy, tc, tx, ty), a1, dn1, dw1
	end
	local d, a, dn, dw = toward(px, py, tx, ty)
	local area = tonumber(t.area)

	if area and area > 0 then d = d > area and d - area or 0 end
	local r = t.r or V.RADIO
	-- (un piso arriba o abajo del destino todavía no es llegar: Entrañas, cuevas, torres)
	piso = pisoDe(d)
	if S.llego == t then
		if d > r + max(5, r * 0.5) or piso then S.llego = nil end
	elseif d <= r and not piso then
		S.llego = t
		if P.Cumple then P.Cumple.Llego(tc, tx, ty, P.Ahora()) end
		-- (el repaso sin flecha a la vista no suena: solo avisa que llegaste)
		if not S.sinBuscar and B.Ajuste and B.Ajuste("nav.arrivalSound") and B.SonidoDelMotor then
			B.Intentar("flecha.sonidoLlegada", B.SonidoDelMotor, (SOUNDKIT and SOUNDKIT.MAP_PING) or 3175, "SFX", true)
		end
		if B.Emitir then B.Intentar("flecha.llegaste", B.Emitir, "NAV_ARRIVED", t) end
	end
	if S.llego == t then
		S.geoTocada = true -- (llegaste: la línea se queda como iba)
		return t.search and "search" or "arrived", d, a, dn, dw
	end
	if not (area and area > 0) and S.legs and S.legs[#S.legs] then
		local ax, ay, quedan = porCamino(S.legs[#S.legs], pc, px, py)
		if ax then
			local _, a2, dn2, dw2 = toward(px, py, ax, ay)
			-- (1.5.8: el rumbo de Hoy y el rastreador, hacia donde apunta la flecha)
			S.haciaN, S.haciaO = dn2, dw2
			return "travel", quedan, a2, dn2, dw2, true
		end
	else
		-- (1.5.8: derecho al destino: un objetivo de zona, o sin plan todavía)
		S.PublicarRecta(pc, px, py, tx, ty, (area and area > 0) and "area" or "buscando")
	end
	return "travel", d, a, dn, dw
end

local function sinPosicion()
	local Cl = P.Cl()
	if Cl and Cl.EnInstancia and Cl.EnInstancia() then return "instance" end
	if Cl and Cl.EnVuelo and Cl.EnVuelo() then return "taxi" end
	return nil
end

local function muestraCruda()
	S.haciaN, S.haciaO = nil, nil
	S.factorRecta = nil -- (1.5.8: solo vale mientras la caminata de esta muestra va derecho buscando)
	-- (C50) tu velocidad en este estado, a lo más una vez por segundo
	local ahora = P.Ahora()
	if ahora - (S.velEn or -1) >= 1 then
		S.velEn = ahora
		if P.AnotarVelocidad then P.AnotarVelocidad() end
		-- (1.5.1: para «mirar adelante» en el camino según tu velocidad)
		local v = V.VelocidadAhora and V.VelocidadAhora()
		if type(v) == "number" and v > 0 then S.velocidad = v end
	end
	S.muestraEn = ahora
	local t = V.DestinoActual()
	S.Revisar(t)
	if not t then
		P.fuente, piso = nil, nil
		return "none"
	end
	P.fuente = "propio"
	local oculto = sinPosicion()
	if oculto == "taxi" and not S.despegue then
		local leg = S.legs and S.legs[S.ci]
		if leg and leg.kind == "fly" then S.despegue = ahora end
	end
	if oculto then piso = nil return oculto end
	local pc, px, py = P.Mundo(nil)
	-- Solo caminar (o sin ruta todavía): derecho al destino.
	if not S.Active() then return directa(t, pc, px, py) end
	if not pc then
		piso = nil
		local leg = S.legs[S.ci]
		if leg and leg.kind ~= "walk" then return "instruction" end
		return "nopos"
	end
	local modo, ac, ax, ay = S.Apuntar(pc, px, py)
	if modo == nil then return directa(t, pc, px, py) end
	piso = nil
	if ac == pc and ax and ay then S.haciaN, S.haciaO = ax - px, ay - py end
	if modo == "instruction" then
		if ac == pc then return "instruction", toward(px, py, ax, ay) end
		return "instruction"
	end
	if ac ~= pc then return "far" end
	-- Por la red a pie de Alfa, si la hay (si no, derecho).
	local cx, cy, quedan = porCamino(S.legs[S.ci], pc, px, py)
	if cx then ax, ay = cx, cy end
	local d, a, dn, dw = toward(px, py, ax, ay)
	-- (1.5.8: el rumbo de Hoy y el rastreador es hacia donde apunta la flecha, no al fin del tramo:
	-- antes decía «al sur» con la flecha al oeste)
	S.haciaN, S.haciaO = dn, dw
	return "travel", quedan or d, a, dn, dw, quedan ~= nil
end

---------------------------------------------------------------------------
-- 1.5.5 (NAV4, NAV12): lo que dice la flecha, para quien dice lo mismo (Hoy, la ficha del
-- mapa, el rastreador). Antes cada uno sacaba su cuenta: la flecha 2494 yd y 6 min por el
-- camino, la ficha 2350 yd y 1 min 44 s, el rastreador y Hoy 584 yd (la recta) y 1 min 23 s.
--   V.Muestra()  la muestra de siempre; además anota la última (nada más: unas asignaciones)
--   V.FlechaEnsena(yardas, segundos)  lo que la flecha (o su tarjeta) acaba de pintar:
--       segundos = número, o false si no enseña tiempo; nil = no lo sabe
--   V.UltimaMuestra([vigente]) -> estado, yardas, medido, segundos, norte, oeste, edad | nil
--       la última muestra si tiene menos de `vigente` s (V.MUESTRA_VIGENTE). Con la flecha a
--       la vista, las yardas y el tiempo son los que ella pintó (así todos cambian a la vez
--       que ella, sin costo de más); si no, los de la muestra con V.SegundosFlecha. norte,
--       oeste: de ti hacia donde apunta la flecha (1.5.8; antes, hacia el destino o el fin del
--       tramo: el rastreador decía «al sur» con la flecha al oeste).
--       Otro destino (WAYPOINT_CHANGED) la olvida.
--   V.SegundosFlecha(yardas, medido) -> segundos | nil   como los cuenta la flecha: con tramos,
--       lo que falta de toda la ruta (Seguimiento.Remaining); caminando sola, a tu paso.
-- Si alguien cambia V.Muestra (otro addon, el banco), V.UltimaMuestra la envuelve una vez
-- para seguir anotando (lo que hacía Trayecto.lua por su cuenta).
---------------------------------------------------------------------------
V.MUESTRA_VIGENTE = 3   -- s: el repaso sin flecha muestrea cada 1-2 s
local ENSENA_ATRAS = 0.5 -- s: lo pintado vale si no es más viejo que esto contra la muestra (la tarjeta pinta cada 0,25 s)
local ult = { t = -huge }
local ensena = { t = -huge }

local function anotar(est, dist, a, dn, dw, medido, ...)
	ult.t, ult.est, ult.dist, ult.medido = P.Ahora(), est, dist, medido and true or false
	ult.dn, ult.dw, ult.para = S.haciaN, S.haciaO, V.DestinoActual()
	return est, dist, a, dn, dw, medido, ...
end

-- (1.5.8: una muestra sin caminata a pie — sin destino, en un vuelo, en el muelle, en otro
-- continente, ya llegaste — deja de publicar camino: la línea no dibuja una caminata que no hay)
local function sinCaminata(...)
	if not S.geoTocada and V.CaminoFlecha() ~= nil then S.Publicar(nil) end
	return ...
end
function V.Muestra()
	S.geoTocada = false
	return anotar(sinCaminata(muestraCruda()))
end
local propia = V.Muestra

local envueltas = setmetatable({}, { __mode = "k" })
local function vigilarMuestra()
	local m = rawget(V, "Muestra")
	if m == propia or type(m) ~= "function" or envueltas[m] then return end
	local orig = m
	local envoltura = function(...) return anotar(orig(...)) end
	envueltas[envoltura] = true
	V.Muestra = envoltura
end

function V.FlechaEnsena(yd, segundos)
	ensena.t, ensena.yardas = P.Ahora(), P.Numero(yd)
	if segundos == false then ensena.segundos = false else ensena.segundos = P.Numero(segundos) end
end

function V.SegundosFlecha(yd, medido)
	yd = P.Numero(yd)
	if not yd then return nil end
	local T = V.Seguimiento and V.Seguimiento()
	if type(T) == "table" and T.Active and T.Active() and T.Remaining then
		local ok, s = pcall(T.Remaining, yd, medido)
		if ok and type(s) == "number" then return s end
	end
	-- (caminando sola: a tu paso, como la flecha parada; en recta, × 1,25: lo que de veras se camina)
	-- (1.5.8: mientras la flecha busca, las veces que la caminata del plan es la recta: S.factorRecta)
	local f = not medido and S.factorRecta or nil
	if f then return V.Segundos(yd * f) end
	return V.Segundos(yd, not medido and EN_RECTA or nil)
end

-- 1.5.8 (integración): las veces que la caminata del plan es la recta mientras la flecha va derecho buscando su
-- camino (nil: no busca, o el plan no sabe más que la recta). Para el tiempo de la flecha sin tramos (Arrow.lua).
function V.FactorRecta() return S.factorRecta end

function V.UltimaMuestra(vigente)
	vigilarMuestra()
	local ahora = P.Ahora()
	vigente = tonumber(vigente) or V.MUESTRA_VIGENTE
	if not ult.est or ahora - ult.t > vigente then return nil end
	local yd, seg = ult.dist, nil
	if ult.est == "travel" then
		if ahora - ensena.t <= vigente and ensena.t >= ult.t - ENSENA_ATRAS then
			if ensena.yardas then yd = ensena.yardas end
			seg = ensena.segundos
		end
		if seg == nil and type(yd) == "number" then seg = V.SegundosFlecha(yd, ult.medido) end
	end
	return ult.est, yd, ult.medido, seg, ult.dn, ult.dw, ahora - ult.t
end

-- (otro destino: lo de antes ya no vale; el mismo que se mueve o cambia de nombre, sí)
function P.OlvidarMuestra() ult.t, ult.est, ult.para, ensena.t = -huge, nil, nil, -huge end
B.Escuchar("WAYPOINT_CHANGED", function()
	if V.DestinoActual() ~= ult.para then P.OlvidarMuestra() end
end)

-- El viaje que sigue la flecha ahora (con los nombres de siempre: Active, CurrentLeg...).
function V.Seguimiento() return S end

-- Los tramos que sigue la flecha y el de ahora.
function V.Tramos()
	if S.legs then return S.legs, S.ci, "propio" end
	return nil
end

---------------------------------------------------------------------------
-- 1.5.0 (oleada 3, B): «Saltar este tramo». Un vuelo, barco, zepelín, tranvía,
-- portal, piedra o hechizo se deja fuera y el resto del viaje se planea sin él
-- (desde donde estás); una caminata se da por hecha y la flecha pasa al
-- siguiente. Lo saltado vale para este destino: con otro, se olvida.
--   V.PuedeSaltarTramo() -> true | nil     V.SaltarTramo() -> true, kind | nil, motivo
---------------------------------------------------------------------------
local evitar, evitarPara = {}, nil
P.evitarVersion = 0

function P.Evitar()
	local t = V.DestinoActual()
	if evitarPara ~= t then
		if next(evitar) ~= nil then
			for k in pairs(evitar) do evitar[k] = nil end
			P.evitarVersion = P.evitarVersion + 1
		end
		evitarPara = t
	end
	return evitar
end

-- La clave de lo que se deja fuera, según el tramo (la de Ruta.lua).
function claveEvitar(leg)
	local k = leg.kind
	if k == "fly" then
		local n = leg.from and leg.from.nodo or (leg.nodos and leg.nodos[1])
		return n and ("n" .. n) or nil
	elseif RIDES[k] then
		local id = leg.transport and leg.transport.id or leg.transporte
		return id ~= nil and ("t" .. tostring(id)) or nil
	elseif k == "portal" then
		local id = leg.transport and leg.transport.id or leg.portal
		return id ~= nil and ("p" .. tostring(id)) or nil
	elseif k == "hearth" then
		return "piedra"
	elseif k == "teleport" then
		local id = leg.spell or leg.hechizo
		return id ~= nil and ("h" .. tostring(id)) or nil
	end
	return nil
end

-- 1.5.0 (serie de pruebas, escenario 3): «a bordo» empieza a BOARD yardas del muelle, o
-- sea, en cuanto llegas a esperar. Mientras sigues en el muelle (no ha salido) todavía
-- puedes no tomarlo; ya en camino, no.
local function yaSalio(leg)
	if not S.abordo then return false end
	local from = leg and leg.from
	if not (from and from.c and from.wx and from.wy) then return true end
	local pc, px, py = P.Mundo(nil)
	return not pc or yardas(pc, px, py, from.c, from.wx, from.wy) > BOARD
end

function V.PuedeSaltarTramo()
	local leg = S.Active() and S.CurrentLeg()
	if not leg or yaSalio(leg) then return nil end
	return leg.kind == "walk" or claveEvitar(leg) ~= nil or nil
end

function V.SaltarTramo()
	if not S.Active() then return nil, "sinViaje" end
	local leg = S.CurrentLeg()
	if not leg then return nil, "sinViaje" end
	if yaSalio(leg) then return nil, "abordo" end
	S.abordo = false
	if leg.kind == "walk" then
		avanzar()
		return true, "walk"
	end
	local k = claveEvitar(leg)
	if not k then return nil, "sinClave" end
	local ev = P.Evitar()
	ev[k] = true
	P.evitarVersion = P.evitarVersion + 1
	S.sucio = true
	S.Revisar()
	return true, leg.kind
end

-- El texto del menú de la flecha (para quien arma el menú: Alfa_Rutas/Flecha.lua).
function V.TextoSaltarTramo()
	local leg = S.CurrentLeg()
	return T(leg and leg.kind == "walk" and "Dar este tramo por hecho" or "Saltar este tramo")
end

B.Comando("skipleg", function()
	local ok, motivo = V.SaltarTramo()
	if not ok then B.Escribir(T(motivo == "abordo" and "Ya vas a bordo: este tramo no se puede saltar." or "La flecha no va por un viaje con tramos.")) end
end, T("Salta el tramo de ahora del viaje y planea el resto sin él"), true)

---------------------------------------------------------------------------
-- Los horarios de Alfa: cada barco, zepelín y tranvía tiene su período (las
-- bases de los servidores) y Alfa mide en el muelle cuándo sale (Aprende.lua,
-- o lo que te pasó un lobo de tu hermandad: Alfa_Mundo/Horarios.lua). Con una
-- salida medida, la cuenta es exacta: la próxima es esa más vueltas enteras
-- del período. Sin nada medido, la espera promedio (medio período).
--   X.Now() -> segundos del servidor
--   X.NextDeparture(kind, id, now, side) -> espera, viaje, medido
--   X.NextArrival(kind, id, now, side)   -> llega en, sale en, true | nil (solo medido)
--   X.Riding(now) -> { kind, route, dock, arriveIn } | nil   (a bordo: cuánto falta)
--   X.Caption(kind, id, now, side) -> «Sale en 1:20» | nil
---------------------------------------------------------------------------
local X = {}
-- Lo que un transporte se queda atracado antes de salir (segundos): la
-- llegada que avisan los avisos es la salida menos esto.
local ATRACADO = { boat = 25, zeppelin = 25, tram = 10 }
X.ATRACADO = ATRACADO

function X.Now() return P.Servidor() end

local function transporte(id)
	if type(id) == "table" then id = id.propio or id.id end
	if id == nil then return nil end
	return transporteDe(id) or transporteDe(tonumber(id))
end

function X.NextDeparture(kind, id, now, side)
	local t = transporte(id)
	if not t then return nil end
	local despues = now and (now - X.Now()) or 0
	local ew, er = P.Espera(t, side, despues)
	local viaje = er or P.ViajeDe(t, side) or t.periodo / 3
	if ew then return ew, viaje, true end
	return t.periodo / 2, viaje, false
end

function X.NextArrival(kind, id, now, side)
	local espera, _, medido = X.NextDeparture(kind, id, now, side)
	if not (espera and medido) then return nil end
	local atracado = ATRACADO[kind] or 20
	return espera - atracado, espera, true
end

function X.Riding(now)
	-- 1.5.1: «a bordo» cuenta desde que el barco salió (te alejaste del muelle a
	-- bordo: S.salioEn); esperando en el muelle no se va en camino (así sale «El
	-- barco ya viene» y no «¡Tierra a la vista!» en el muelle de salida).
	local leg = S.abordo and S.salioEn and S.legs and S.legs[S.ci]
	if not (leg and RIDES[leg.kind]) then return nil end
	local viaje = leg.viaje
	if not (type(viaje) == "number" and viaje > 0) then viaje = leg.seconds or 0 end
	local pasado = P.Ahora() - S.salioEn
	local falta = viaje - pasado
	if leg.kind == "tram" and S.avance then falta = viaje * (1 - S.avance) end -- (1.7.0: por dónde vas del túnel)
	if falta < 0 then falta = 0 end
	local id = leg.transport and leg.transport.id
	return { kind = leg.kind, route = id, dock = leg.to and leg.to.name or nil, arriveIn = falta }
end

local function mmss(s)
	s = floor((s or 0) + 0.5)
	if s < 0 then s = 0 end
	return format("%d:%02d", floor(s / 60), s % 60)
end

function X.Caption(kind, id, now, side)
	if not RIDES[kind] then return nil end
	local espera, _, medido = X.NextDeparture(kind, id, now, side)
	if not (espera and medido) then return nil end
	return format(T("Sale en %s"), mmss(espera))
end
function V.Horarios() return X end

---------------------------------------------------------------------------
-- Para dibujar la ruta (Alfa_Mundo y la 1.5.0): cada tramo con sus puntos.
-- 1.5.8 (una sola verdad): la caminata de ahora son los puntos de lo que sigue la flecha
-- (V.CaminoFlecha), con `sigue` (el punto con que sigue la línea desde ti, vivo en
-- V.CaminoFlecha().sigue), `flecha` (su versión) y `buscando` (va derecho buscando: tenue). Las
-- caminatas de después, lo que el buscador ya sabe sin buscar; si no, la recta. Nunca la red de
-- los bots (antes se dibujaba mientras la flecha buscaba: la vuelta de 30 000 yd por media Kalimdor).
-- Cada tramo: { kind, puntos = { c, x1, y1, x2, y2, ... }, actual, flecha, sigue, buscando, fin }; todos los puntos
-- son del continente c salvo el último si viene `fin` (1.8.1: un barco a otro continente).
---------------------------------------------------------------------------
local LEER = { leer = true }
-- Lo que el buscador ya sabe de una caminata, sin buscar ni cargar nada | nil
local function leerCamino(c, x1, y1, x2, y2, tz)
	if type(V.PedirCamino) == "function" then
		local ok, r = pcall(V.PedirCamino, c, x1, y1, x2, y2, { leer = true, z2 = tz })
		if ok and type(r) == "table" and type(r.pts) == "table" and #r.pts >= 4 and r.fuente ~= "red" then return r.pts end
		return nil
	end
	if type(V.Sendero) ~= "function" then return nil end
	local ok, pts = pcall(V.Sendero, c, x1, y1, x2, y2, nil, nil, tz, LEER)
	return ok and type(pts) == "table" and #pts >= 4 and pts or nil
end

function V.Trazos()
	local legs, ci = S.legs, S.ci
	if not legs then return nil end
	local sinRuteo = B.Ajuste and B.Ajuste("nav.navRouting") == false
	local out = {}
	for i = ci, #legs do
		local leg = legs[i]
		local f, t = leg.from, leg.to
		local pts
		local g = i == ci and V.CaminoFlecha() or nil
		if g and not (leg.kind == "walk" and g.c == t.c and abs(g.tx - t.wx) < CAMBIO_YD and abs(g.ty - t.wy) < CAMBIO_YD) then g = nil end
		if leg.kind == "fly" and leg.stops then
			pts = { f.c }
			for _, id in ipairs(leg.stops) do
				local n = V.Nodo(id)
				if n then pts[#pts + 1] = n.wx pts[#pts + 1] = n.wy end
			end
		elseif g then
			-- (la caminata de ahora: lo que sigue la flecha, tal cual)
			pts = { g.c }
			local gp = g.pts
			for k = 1, #gp do pts[k + 1] = gp[k] end
		elseif leg.kind == "walk" and f.c == t.c then
			-- 1.5.1: solo lo que ya se sabe: dibujar la ruta nunca empieza una búsqueda (antes
			-- reiniciaba la de la flecha cada 0,5-2 s), ni carga el paquete de otro continente.
			local camino
			if i ~= ci and not P.EnCombate() and not sinRuteo then
				local tz = tonumber(t.z)
				if not tz and i == #legs then tz = select(4, V.MundoDestino()) end
				camino = leerCamino(f.c, f.wx, f.wy, t.wx, t.wy, tz)
			end
			pts = { f.c }
			for _, v in ipairs(camino or { f.wx, f.wy, t.wx, t.wy }) do pts[#pts + 1] = v end
		else
			pts = { f.c, f.wx, f.wy, t.wx, t.wy }
		end
		-- 1.8.1 (un solo camino): `fin`, el continente del último punto. Un barco o un zepelín de un continente a otro
		-- llega a otro continente; antes su muelle de llegada se dibujaba con las yardas del de salida: una raya o
		-- puntos desde el muelle tierra adentro (Menethil hacia el este, en los tres mapas).
		out[#out + 1] = { kind = leg.kind, puntos = pts, actual = i == ci, flecha = g and g.version or nil,
			sigue = g and g.sigue or nil, buscando = g and g.fuente == "recta" and g.estado ~= "listo" or nil,
			fin = t.c ~= pts[1] and t.c or nil }
	end
	return out
end

-- Los portales a pie de la red de Alfa (para Alfa_Mundo/Entradas.lua y quien
-- quiera la lista entera): { { id, a = { c, wx, wy }, b = { c, wx, wy }, nivel }, ... }
-- (una copia; nil sin el paquete de viajes).
function V.Portales()
	local red = P.Red()
	if not red then return nil end
	local out = {}
	for i, t in ipairs(red.portales) do
		out[i] = { id = t.id, a = punto(t.a), b = punto(t.b), nivel = t.nivel }
	end
	return out
end

-- 1.5.0 (oleada 3): lo que Alfa_Mundo pinta en el mapa del juego (puntos de
-- vuelo, muelles, posadas), solo los de tu facción y los neutrales (y de tu
-- clase): copias, nil sin el paquete de viajes.
--   V.LugaresDeViaje() -> { vuelos = { { id, c, wx, wy, faccion, conocido, destinos = { id, ... } } },
--       transportes = { { id, tipo, a, b, periodo, viaje } }, posadas = { { id, c, wx, wy } } }
function V.LugaresDeViaje()
	local red = P.Red()
	if not red then return nil end
	local faccion = P.Faccion and P.Faccion() or 0
	local conocidos = P.Conocidos and P.Conocidos() or {}
	local clase = select(2, UnitClass and UnitClass("player"))
	local function deja(m) return m == nil or m == 3 or faccion == 0 or m == faccion end
	local out = { vuelos = {}, transportes = {}, posadas = {} }
	for _, nd in ipairs(red.lista) do
		if deja(nd.faccion) and (not nd.clase or nd.clase == clase) then
			local destinos = {}
			for b in pairs(red.vuelos[nd.id] or {}) do destinos[#destinos + 1] = b end
			table.sort(destinos)
			out.vuelos[#out.vuelos + 1] = { id = nd.id, c = nd.c, wx = nd.wx, wy = nd.wy, faccion = nd.faccion,
				conocido = conocidos[nd.id] and true or false, destinos = destinos }
		end
	end
	for _, t in ipairs(red.transportes) do
		if deja(t.faccion) then
			-- (1.5.4: de una ronda, `ronda` y `sigue`: la parada que viene después de b; sus
			-- pines van solo en el lado a, donde sale cada par: uno por muelle)
			-- (1.5.5: con el nombre de cada parada, si se sabe: el que se aprendió en el muelle o el
			-- de su área del juego; Alfa_Rutas/Barcos.lua y Alfa_Mundo/PinesViaje.lua lo leen como name)
			local function conNombre(q, tt, l)
				q.name = P.NombreAprendido(P.ClaveDe(tt, l)) or areaDe(tt, l)
				return q
			end
			out.transportes[#out.transportes + 1] = { id = t.id, tipo = t.tipo, a = conNombre(punto(t.a), t, "a"),
				b = conNombre(punto(t.b), t, "b"), periodo = t.periodo, viaje = t.viaje, ronda = t.ronda,
				sigue = t.sigue and conNombre(punto(t.sigue.b), t.sigue, "b") or nil }
		end
	end
	for _, p in ipairs(red.posadas) do out.posadas[#out.posadas + 1] = { id = p.id, c = p.c, wx = p.wx, wy = p.wy } end
	return out
end

-- 1.4.9 (C53): cuánto dura un vuelo de a hasta b: lo medido de punta a punta
-- (un vuelo con escalas es UN vuelo: el grifo pasa solo), si no la ruta directa.
function V.TiempoVuelo(a, b)
	a, b = tonumber(a), tonumber(b)
	if not (a and b) then return nil end
	local m = P.Medidos and P.Medidos()[a]
	if m and m[b] then return m[b], true end
	local red = P.Red()
	local y = red and red.vuelos[a] and red.vuelos[a][b]
	if y then return y / (V.VUELO or 30) + 2, false end
	return nil
end

---------------------------------------------------------------------------
-- Eventos: al aterrizar, tras una pantalla de carga (salvo a bordo) y al
-- entrar (un /reload a medio viaje), el plan se rehace.
---------------------------------------------------------------------------
S.recuperar = true
B.AlCargar(function()
	B.Evento("PLAYER_CONTROL_GAINED", function() S.sucio = true end)
	B.Evento("PLAYER_ENTERING_WORLD", function()
		local leg = S.legs and S.legs[S.ci]
		if S.abordo and leg and RIDES[leg.kind] then S.carga = true else S.sucio = true end -- (1.7.0: enElMuelle mira si fue el barco)
	end)
end)

---------------------------------------------------------------------------
-- 1.5.0: el repaso de cada segundo mientras hay destino (lo que hacía el
-- reloj del Nav del motor): la flecha escondida no tiene OnUpdate, y así
-- vuelve sola al bajar del grifo, al salir de una mazmorra o tras un barco a
-- otro continente; los avisos de transporte miran aquí si ya llega el barco.
-- Sin destino no corre nada.
--   V.AlRepaso(fn)   fn() una vez por segundo mientras haya destino
---------------------------------------------------------------------------
do
	local repasos, reloj = {}, nil
	function V.AlRepaso(fn)
		if type(fn) == "function" then repasos[#repasos + 1] = fn end
	end
	local function repasar()
		if not V.DestinoActual() then
			if reloj then reloj:Cancel() reloj = nil end
			return
		end
		for i = 1, #repasos do B.LlamarProtegido(repasos[i]) end
	end
	function P.Repaso()
		local hay = V.DestinoActual() ~= nil
		if hay and not reloj and B.Repetidor then
			reloj = B.Repetidor(1, repasar)
		elseif not hay and reloj then
			reloj:Cancel()
			reloj = nil
		end
	end
	B.Escuchar("WAYPOINT_CHANGED", function() P.Repaso() end)
end

-- 1.5.1: el viaje avanza aunque la flecha no se vea (apagada, escondida con Alfa o con
-- la guía cerrada): antes solo la flecha a la vista pedía V.Muestra, y con ella oculta los
-- viajes de «Llévame» nunca terminaban, el tramo no pasaba al siguiente y tras un /reload
-- el viaje volvía a empezar. Si nadie tomó una muestra en el último segundo y medio, el
-- repaso la toma (sin buscar caminos a pie ni sonar: nadie lo ve).
local SIN_MUESTRA = 1.5
V.AlRepaso(function()
	if P.Ahora() - (S.muestraEn or -huge) < SIN_MUESTRA then return end
	S.sinBuscar = true
	local ok, err = pcall(V.Muestra)
	S.sinBuscar = nil
	if not ok then error(err, 0) end
end)
