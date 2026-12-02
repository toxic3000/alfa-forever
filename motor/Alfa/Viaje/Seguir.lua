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
-- de destino, sin saber dónde estás) la flecha apunta derecho al destino.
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
	if type(n) ~= "string" or n == "" or (issecretvalue and issecretvalue(n)) then return nil end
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
	if type(n) ~= "string" or n == "" or (issecretvalue and issecretvalue(n)) then return nil end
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
	if type(n) ~= "string" or n == "" or (issecretvalue and issecretvalue(n)) then return nil end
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
	if ok and type(n) == "string" and n ~= "" and not (issecretvalue and issecretvalue(n)) then return n end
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
local function puebloEnemigo(leg)
	local f = P.Faccion()
	local red = P.Red()
	local a, b = leg.from, leg.to
	if f == 0 or not red or a.c ~= b.c then return nil end
	local otro = 3 - f
	local mejor, md
	for _, n in ipairs(red.lista or {}) do
		if n.c == a.c and n.faccion == otro then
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

local function avisar()
	S.version = S.version + 1
	S.camino = nil
	S.caminoEn = nil -- (1.5.0, Senderos: un destino o tramo nuevo pide su camino sin esperar)
	S.red = nil -- (1.5.5, NAV3: lo que no tuvo camino era de la caminata de antes)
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

local function planear(t)
	S.planes = (S.planes or 0) + 1
	-- 1.5.1: con el mismo destino (otra vez por lo aprendido, al aterrizar...) la llegada
	-- se conserva: no vuelve a sonar ni a avisar NAV_ARRIVED estando ahí.
	if S.para ~= t then S.llego = nil end
	S.para, S.sucio, S.pver = t, false, P.version
	S.planEn, S.revisado = P.Ahora(), P.Ahora()
	S.abordo, S.limite, S.salioEn, S.despegue = false, nil, nil, nil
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
	S.ci = S.ci + 1
	S.abordo, S.limite, S.salioEn, S.despegue = false, nil, nil, nil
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

-- Caminando: lo de ahora otra vez (guardado 5 s por celda: casi gratis); otro camino se toma, el mismo conserva el avance.
local function rehacer(t, pc, px, py)
	S.rehechos = (S.rehechos or 0) + 1
	local r = V.Ruta()
	if not r then return end
	S.planEn, S.planC, S.planX, S.planY = P.Ahora(), pc, px, py
	if mismoCamino(S.legs, S.ci, r) then return end
	S.legs, S.ci = adaptar(r, t), 1
	ahorro(S.legs, t)
	S.abordo, S.limite, S.desde, S.salioEn, S.despegue = false, nil, P.Ahora(), nil, nil
	avisar()
	guardar()
end

function S.Revisar(t)
	if t == nil then t = V.DestinoActual() end
	if t ~= S.para or S.sucio then return planear(t) end
	if S.pver ~= P.version and not S.salioEn then
		-- 1.5.1: cambió lo que sabes (un vuelo, un horario medido o que te pasó la
		-- manada): con el mismo destino se pregunta otra vez, pero el mismo camino
		-- conserva su avance (antes se planeaba entero: la flecha volvía al primer
		-- tramo y sonaba otra vez la llegada).
		S.pver = P.version
		if not S.legs or P.EnCombate() then return planear(t) end
		local pc, px, py = P.Mundo(nil)
		if pc then rehacer(t, pc, px, py) end
		return
	end
	if not t then return end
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
		-- (1.5.5, NAV11: la cuenta de todo Alfa; en recta, lo que de veras se camina)
		if dist then aqui = V.Segundos(dist, not medido and EN_RECTA or nil) or aqui end
	elseif leg.kind == "fly" then
		-- 1.5.1: un vuelo cuenta desde que despegas (antes, desde que llegabas al maestro de vuelo)
		if S.despegue then aqui = aqui - (P.Ahora() - S.despegue) end
	elseif RIDES[leg.kind] and S.salioEn then
		-- 1.5.1: ya en camino, lo que falta del viaje (sin la espera)
		local viaje = tonumber(leg.viaje)
		if not (viaje and viaje > 0) then viaje = aqui end
		aqui = viaje - (P.Ahora() - S.salioEn)
	else
		aqui = aqui - (P.Ahora() - (S.desde or P.Ahora()))
	end
	if aqui < 0 then aqui = 0 end
	return aqui + (leg.rest or 0)
end

---------------------------------------------------------------------------
-- A dónde apunta (como Travel.Aim): -> "walk" | "instruction" | nil, c, x, y, quedan
---------------------------------------------------------------------------
-- Una caminata por la red a pie de Alfa: el punto del camino que sigue (unas
-- yardas adelante) y lo que queda por el camino. Sin red (o en combate) derecho.
local ADELANTE, FUERA, RECAMINO = 20, 45, 2 -- yardas; yardas fuera del camino; s entre caminos nuevos
local FUERA_RED = 160 -- yardas: con la red de antes (burda, en línea recta entre sus puntos), más holgado
-- (1.5.0, Senderos: «fuera» se mide contra el tramo del camino, no contra su punto: los
-- Senderos alisan en tramos rectos largos y estar a mitad de uno no es salirse)
local SIN_CAMINO = { lejos = true, sinDatos = true, punto = true }
-- 1.5.1: un camino que no se encontró se vuelve a pedir pasado este rato (antes, en
-- una caminata sola, nunca: la flecha se quedaba derecho todo el viaje).
local REINTENTO_SIN = 20
-- 1.5.1: «mirar adelante» según tu velocidad: un punto del camino cuenta como
-- alcanzado a ALCANCE_S segundos de ti (entre ALCANCE_MIN y ADELANTE yardas).
local ALCANCE_S, ALCANCE_MIN = 1.4, 8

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

-- ¿Ya vas pasando el punto (ax, ay)? Tu proyección sobre el tramo que sigue (ax, ay) ->
-- (bx, by) cae más allá de su inicio, y vas cerca de ese tramo. (1.5.1: antes se avanzaba
-- si el punto siguiente quedaba más cerca en línea recta, y en las curvas cerradas la
-- flecha se saltaba la vuelta y apuntaba a través del cerro.)
local function pasando(px, py, ax, ay, bx, by)
	local vx, vy = bx - ax, by - ay
	local l2 = vx * vx + vy * vy
	if l2 <= 0 then return true end
	local k = ((px - ax) * vx + (py - ay) * vy) / l2
	if k <= 0 then return false end
	return alTramo(px, py, ax, ay, bx, by, 0) <= FUERA * 0.5
end

local function alcance()
	local v = S.velocidad or 7
	local r = v * ALCANCE_S
	if r < ALCANCE_MIN then r = ALCANCE_MIN elseif r > ADELANTE then r = ADELANTE end
	return r
end

-- El punto del camino más cercano a ti (mientras llega un camino nuevo tras salirte):
-- -> x, y, yardas que quedan desde ahí
local function masCercano(ca, pc, px, py)
	local pts, resto = ca.pts, ca.resto
	local mejor, md = nil, huge
	for k = 1, #pts - 1, 2 do
		local d = yardas(pc, px, py, pc, pts[k], pts[k + 1])
		if d < md then mejor, md = k, d end
	end
	if not mejor then return nil end
	-- (uno adelante si ya lo vas pasando)
	if pts[mejor + 2] and pasando(px, py, pts[mejor], pts[mejor + 1], pts[mejor + 2], pts[mejor + 3]) then mejor = mejor + 2 end
	return pts[mejor], pts[mejor + 1], yardas(pc, px, py, pc, pts[mejor], pts[mejor + 1]) + (resto[mejor] or 0)
end

-- 1.5.1: vuelo contra caminar con el largo de verdad. Una caminata sola cuyo camino por
-- los Senderos mide más de RODEO_VUELO veces la recta (un cerro, una bahía) se vuelve a
-- planear una vez con ese largo (P.Rodeo lo da a Ruta.lua): si un vuelo o un barco gana,
-- la flecha lo dice.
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
	if rodeo and rodeo.para == S.para then return end -- (una vez por destino)
	local to = leg.to
	local recto = yardas(pc, px, py, to.c, to.wx, to.wy)
	local largo = ca.resto and ca.resto[1]
	if not (recto >= RODEO_MIN and largo and largo > recto * RODEO_VUELO) then return end
	rodeo = { para = S.para, c = to.c, wx = to.wx, wy = to.wy, sc = pc, sx = px, sy = py, f = largo / recto }
	S.sucio = true
end
function P.OlvidarRodeo() rodeo = nil end

---------------------------------------------------------------------------
-- 1.5.5 (NAV3): la red de antes es el último recurso. Antes, si los Senderos fallaban una
-- vez («sin camino» desde un piso equivocado, «lejos» por su tope), la flecha seguía la red
-- de antes (mediana 1,49 veces la recta, p90 3,17) hasta salirse 160 yd de ella, y nunca se
-- volvía a preguntar a los Senderos (salvo con su paquete aún por cargar). Ahora un camino
-- de la red que salió por un fallo se vuelve a pedir a los Senderos cuando algo puede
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

local function pisoYTecho()
	local z = V.Altura and V.Altura() or nil
	local Se = P.Senderos
	local adentro = Se and Se.Adentro and Se.Adentro()
	return z, adentro
end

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

-- ¿Por dónde camina la flecha ahora? -> "senderos" | "red" | nil (derecho), y si la red es
-- por un fallo, cuántas veces se volvió a pedir (para /alfa viaje).
function V.CaminoDeLaFlecha()
	local ca = S.camino
	if not ca then return nil end
	return ca.fuente, S.red and S.red.veces or nil, S.reintentos or 0
end

local function porCamino(leg, pc, px, py)
	local to = leg.to
	if to.c ~= pc then return nil end
	-- 1.5.1: «Caminar por caminos de verdad» (nav.navRouting) apagado: derecho a cada parada.
	if B.Ajuste and B.Ajuste("nav.navRouting") == false then return nil end
	local ca = S.camino
	-- (el repaso sin flecha a la vista: nada de buscar caminos que nadie ve; 1.5.5: el que la
	-- flecha ya tenía sí se sigue, para que Hoy y el mapa digan lo que queda por el camino)
	if S.sinBuscar and not (ca and not ca.fuera) then return nil end
	-- (nunca en combate; y a lo más uno cada RECAMINO s: un camino es una búsqueda)
	-- (1.5.0, Senderos: un camino de la red de antes mientras el paquete del continente llega
	-- se vuelve a pedir a los pocos segundos)
	local ahora = P.Ahora()
	-- (1.5.0, Senderos: con la altura del destino, el piso de llegada: la ciudad bajo la montaña, no su cima)
	local tz = tonumber(to.z)
	if not tz and S.legs and leg == S.legs[#S.legs] then tz = select(4, V.MundoDestino()) end
	local otraVez = ca and ca.reintento and ahora >= ca.reintento
	-- 1.5.5 (NAV3): la red por un fallo de los Senderos se vuelve a pedir con criterio (arriba).
	if ca and not otraVez and not ca.fuera and ca.fuente == "red" and not S.sinBuscar and not P.EnCombate()
		and reintentarRed(to, tz, pc, px, py, ahora) then
		ca.reintento, otraVez = ahora, true
	end
	local sinHace = ca == false and ahora - (S.caminoEn or -huge) >= REINTENTO_SIN
	if not S.sinBuscar and (ca == nil or sinHace or (ca and (ca.fuera or otraVez))) and not P.EnCombate() and ahora - (S.caminoEn or -huge) >= RECAMINO then
		S.caminoEn = ahora
		-- (1.5.0: las mismas tablas cada vez: fuera del camino se busca otro cada
		-- 2 s y antes cada uno dejaba sus tablas; V.Trazos da una copia)
		-- (1.5.1: el camino viejo sigue en S.camino mientras llega el nuevo: otra tabla)
		local buf = (ca and ca.pts == S.bufPts) and S.bufPts2 or S.bufPts
		local pts, motivo = V.Camino(pc, px, py, to.wx, to.wy, buf, tz)
		-- (la red a pie se arma en pedazos la primera vez: mientras, derecho)
		if pts and #pts >= 4 then
			if pts ~= S.bufPts then S.bufPts2, S.bufPts = S.bufPts, pts end
			-- Lo que queda desde cada punto hasta el final, una vez (nada por muestra).
			local resto, n = S.bufResto or {}, #pts
			S.bufResto = resto
			for k in pairs(resto) do resto[k] = nil end
			resto[n - 1] = 0
			for k = n - 3, 1, -2 do resto[k] = resto[k + 2] + yardas(pc, pts[k], pts[k + 1], pc, pts[k + 2], pts[k + 3]) end
			ca = S.bufCa or {}
			S.bufCa = ca
			ca.pts, ca.i, ca.resto, ca.fuera = pts, 3, resto, nil
			ca.reintento = nil
			ca.fuente = V.FuenteCamino and V.FuenteCamino() or nil
			if ca.fuente == "red" and V.SenderosPendiente and V.SenderosPendiente(pc) then
				ca.reintento = P.Ahora() + 4
			elseif ca.fuente == "red" then
				-- 1.5.5 (NAV3): la red por un fallo de los Senderos: se anota para volver a pedir
				anotarRed(to, tz, pc, px, py)
			else
				S.red = nil
			end
			if P.AlCaminoNuevo then P.AlCaminoNuevo(leg, ca, pc, px, py) end
		elseif pts or SIN_CAMINO[motivo] then
			-- (1.5.0: sin camino por la red, derecho hasta el próximo tramo; 1.5.1: se vuelve
			-- a pedir pasados REINTENTO_SIN segundos)
			ca = false
		end
		S.camino = ca
	end
	if not ca then return nil end
	-- 1.5.1: fuera del camino, mientras llega el nuevo, al punto más cercano del de antes.
	if ca.fuera then return masCercano(ca, pc, px, py) end
	local pts, resto = ca.pts, ca.resto
	local n = #pts
	local i = ca.i
	local llega = alcance()
	-- Adelante mientras el punto esté a tu alcance o ya lo vayas pasando.
	while i < n - 1 do
		local d = yardas(pc, px, py, pc, pts[i], pts[i + 1])
		if d > llega and not pasando(px, py, pts[i], pts[i + 1], pts[i + 2], pts[i + 3]) then break end
		i = i + 2
	end
	ca.i = i
	local ax, ay = pts[i], pts[i + 1]
	local d = yardas(pc, px, py, pc, ax, ay)
	-- Te saliste del camino: al más cercano del de antes mientras tanto, y otro desde donde estés.
	if alTramo(px, py, pts[i - 2], pts[i - 1], ax, ay, d) > (ca.fuente == "senderos" and FUERA or FUERA_RED) then
		ca.fuera = true
		return masCercano(ca, pc, px, py)
	end
	return ax, ay, d + (resto[i] or 0)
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
				if not S.abordo and d <= BOARD then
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
		-- (el repaso sin flecha a la vista no suena: solo avisa que llegaste)
		if not S.sinBuscar and B.Ajuste and B.Ajuste("nav.arrivalSound") and B.SonidoDelMotor then
			B.Intentar("flecha.sonidoLlegada", B.SonidoDelMotor, (SOUNDKIT and SOUNDKIT.MAP_PING) or 3175, "SFX", true)
		end
		if B.Emitir then B.Intentar("flecha.llegaste", B.Emitir, "NAV_ARRIVED", t) end
	end
	if S.llego == t then return t.search and "search" or "arrived", d, a, dn, dw end
	if not (area and area > 0) and S.legs and S.legs[#S.legs] then
		local ax, ay, quedan = porCamino(S.legs[#S.legs], pc, px, py)
		if ax then
			local _, a2, dn2, dw2 = toward(px, py, ax, ay)
			return "travel", quedan, a2, dn2, dw2, true
		end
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
--       oeste: de ti a donde acaban esas yardas (el destino o el fin del tramo a pie).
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

function V.Muestra() return anotar(muestraCruda()) end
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
	return V.Segundos(yd, not medido and EN_RECTA or nil)
end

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
---------------------------------------------------------------------------
local LEER = { leer = true }
function V.Trazos()
	local legs, ci = S.legs, S.ci
	if not legs then return nil end
	local sinRuteo = B.Ajuste and B.Ajuste("nav.navRouting") == false
	local out = {}
	for i = ci, #legs do
		local leg = legs[i]
		local f, t = leg.from, leg.to
		local pts
		if leg.kind == "fly" and leg.stops then
			pts = { f.c }
			for _, id in ipairs(leg.stops) do
				local n = V.Nodo(id)
				if n then pts[#pts + 1] = n.wx pts[#pts + 1] = n.wy end
			end
		elseif leg.kind == "walk" and f.c == t.c then
			local camino = i == ci and S.camino and S.camino.pts or nil
			-- 1.5.1: solo lo que ya se sabe (lo hallado por la flecha, o la red de antes):
			-- dibujar la ruta nunca empieza una búsqueda (antes reiniciaba la de la flecha cada
			-- 0,5-2 s), ni carga el paquete de otro continente; con la altura del destino.
			if not camino and not P.EnCombate() and not sinRuteo then
				local tz = tonumber(t.z)
				if not tz and i == #legs then tz = select(4, V.MundoDestino()) end
				camino = V.Camino(f.c, f.wx, f.wy, t.wx, t.wy, nil, tz, LEER)
			end
			pts = { f.c }
			for _, v in ipairs(camino or { f.wx, f.wy, t.wx, t.wy }) do pts[#pts + 1] = v end
		else
			pts = { f.c, f.wx, f.wy, t.wx, t.wy }
		end
		out[#out + 1] = { kind = leg.kind, puntos = pts, actual = i == ci }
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
		if not (S.abordo and leg and RIDES[leg.kind]) then S.sucio = true end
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
