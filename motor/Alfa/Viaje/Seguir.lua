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
-- Mientras el motor siga aquí, lo que Alfa todavía no sabe hacer sale del
-- motor (el puente, motor/Alfa/Base/Puente.lua): si el motor camina al MISMO
-- lugar que Alfa (el mismo maestro de vuelo, el mismo muelle, el destino),
-- la caminata la guía él (sus caminos medidos, los elevadores, puertas,
-- puentes y túneles con su letrero, los pueblos enemigos); los horarios de
-- los barcos (Nav/Transit.lua) y los nombres de los lugares que el juego no
-- da. Si Alfa no tiene respuesta (sin su paquete, en combate al cambiar de
-- destino, sin saber dónde estás), la flecha sigue la del motor como antes.
--
--   V.Muestra() -> estado, yardas, ángulo, norte, oeste, medido   (lo que Nav.Sample daba)
--   V.EstadoOculto(estado) -> bool    V.Piso() -> "up" | "down" | nil
--   V.Seguimiento() -> el viaje que sigue la flecha: { Active, CurrentLeg, NextLeg,
--                      CurrentLabel, Remaining, TakeWarning, PlaceName, version }
--                      (los nombres del motor: la flecha lo lee igual venga de quien venga)
--   V.Fuente() -> "propio" | "motor" | nil  (quién guió la última muestra)
--   V.Horarios() -> { Now, NextDeparture, NextArrival, Riding, Caption } (lo de Nav/Transit.lua)
--   V.NombreLugar(p) -> el nombre de un extremo de tramo | nil
--   V.Trazos() -> { { kind, puntos = { c, x, y, x, y, ... }, actual }, ... }  (para dibujar la ruta)
--   V.TiempoVuelo(a, b) -> segundos, medido | nil   (C53: lo medido de punta a punta manda)
--   V.Portales() -> { { id, a, b, nivel }, ... } | nil  (los portales a pie de la red)
--   V.OtroLugar = { disponible, ir }   (quien guía la flecha con su ruta propia: el clic en la flecha)
-- Mensaje: ALFA_VIAJE_RUTA (tramos, actual) al planear o pasar de tramo.

local V, B = AlfaViaje, AlfaBase
local P = V._p

local type, pairs, ipairs, tonumber, rawget, pcall, next = type, pairs, ipairs, tonumber, rawget, pcall, next
local sqrt, floor, atan2, pi, max, huge = math.sqrt, math.floor, math.atan2 or math.atan, math.pi, math.max, math.huge
local format = string.format

local REACH, REACH_MUELLE = 12, 40 -- yardas: llegaste al fin de una caminata (a un muelle, más holgado)
local BOARD, LEAVE, DOCK_ARRIVE = 60, 90, 120
local REVISAR, REPLAN_AFTER, REPLAN_MOVED = 3, 30, 50
local MISMO_LUGAR = 60  -- yardas: el motor camina «al mismo lugar» que Alfa
local RODEO = V.RODEO or 1.25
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

---------------------------------------------------------------------------
-- Nombres (las bases no traen textos): lo aprendido del juego, el maestro de
-- vuelo como lo nombra el juego y, mientras esté, el motor (el puente).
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
	if type(nombre) ~= "string" or nombre == "" then
		nombre = B.LugarDelMotor and B.LugarDelMotor("fly", nil, nil, nil, id) or nil
	end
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

local function punto(p) return { c = p.c, wx = p.wx, wy = p.wy } end

-- S.propios[id del motor] = { t = transporte propio, lado } (para los horarios aprendidos).
S.propios = {}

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
			local tp = transporteDe(propio)
			local eid, eside, nf, nt
			if B.TransporteDelMotor then eid, eside, nf, nt = B.TransporteDelMotor(kind, leg.from, leg.to) end
			leg.transport = { id = eid or propio, propio = propio }
			leg.side = eid and eside or lado
			if eid and tp then S.propios[eid] = { t = tp, lado = lado } end
			leg.from.name = P.NombreAprendido(P.ClaveMuelle(propio, lado)) or corto(nf) or zonaDe(leg.from)
			leg.to.name = P.NombreAprendido(P.ClaveMuelle(propio, otroLado(lado))) or corto(nt) or zonaDe(leg.to)
				or (i == #legs - 1 or i == #legs) and zonaDelDestino() or nil
			leg.label = leg.to.name and format(T(TOMA[kind]), leg.to.name) or T(TOMA_SOLO[kind])
		elseif kind == "portal" then
			leg.transport = { id = leg.portal, propio = leg.portal }
			local n = B.LugarDelMotor and B.LugarDelMotor("portal", leg.to.c, leg.to.wx, leg.to.wy) or nil
			leg.to.name = corto(n) or zonaDe(leg.to) or zonaDelDestino()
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
	-- Las caminatas: a dónde van (el maestro de vuelo, el muelle, el portal) o la meta.
	for i, leg in ipairs(legs) do
		if leg.kind == "walk" then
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
		en = P.Servidor(), desde = P.Servidor() - (P.Ahora() - (S.desde or P.Ahora())) }
end

local function avisar()
	S.version = S.version + 1
	S.camino = nil
	if B.Emitir then B.Emitir("ALFA_VIAJE_RUTA", S.legs, S.legs and S.ci or nil) end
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
	S.limite = S.abordo and P.Ahora() + 2 * ((S.legs[S.ci].seconds or 0) + 60) or nil
	S.desde = P.Ahora() - max(0, P.Servidor() - (tonumber(g.desde) or P.Servidor()))
	S.planEn = P.Ahora()
	local pc, px, py = P.Mundo(nil)
	S.planC, S.planX, S.planY = pc, px, py
	return true
end

local function planear(t)
	S.planes = (S.planes or 0) + 1
	S.para, S.sucio, S.pver = t, false, P.version
	S.planEn, S.revisado = P.Ahora(), P.Ahora()
	S.abordo, S.limite = false, nil
	S.llego = nil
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
	S.abordo, S.limite = false, nil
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
	S.abordo, S.limite, S.desde = false, nil, P.Ahora()
	avisar()
	guardar()
end

function S.Revisar(t)
	if t == nil then t = V.DestinoActual() end
	if t ~= S.para or S.sucio or (S.pver ~= P.version and not S.abordo) then return planear(t) end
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
function S.TakeWarning() return nil end -- (los pueblos enemigos: del motor, cuando camina al mismo lugar)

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
		if dist then aqui = dist * (medido and 1 or RODEO) / V.Velocidad() end
	else
		aqui = aqui - (P.Ahora() - (S.desde or P.Ahora()))
		if aqui < 0 then aqui = 0 end
	end
	return aqui + (leg.rest or 0)
end

---------------------------------------------------------------------------
-- A dónde apunta (como Travel.Aim): -> "walk" | "instruction" | nil, c, x, y, quedan
---------------------------------------------------------------------------
-- Una caminata por la red a pie de Alfa: el punto del camino que sigue (unas
-- yardas adelante) y lo que queda por el camino. Sin red (o en combate) derecho.
local ADELANTE, FUERA, RECAMINO = 20, 160, 2 -- yardas; yardas fuera del camino; s entre caminos nuevos
local function porCamino(leg, pc, px, py)
	local to = leg.to
	if to.c ~= pc then return nil end
	local ca = S.camino
	-- (nunca en combate; y a lo más uno cada RECAMINO s: un camino es una búsqueda)
	if (ca == nil or (ca and ca.fuera)) and not P.EnCombate() and P.Ahora() - (S.caminoEn or -huge) >= RECAMINO then
		S.caminoEn = P.Ahora()
		local pts = V.Camino(pc, px, py, to.wx, to.wy)
		-- (la red a pie se arma en pedazos la primera vez: mientras, derecho)
		if pts and #pts >= 4 then
			-- Lo que queda desde cada punto hasta el final, una vez (nada por muestra).
			local resto, n = {}, #pts
			resto[n - 1] = 0
			for k = n - 3, 1, -2 do resto[k] = resto[k + 2] + yardas(pc, pts[k], pts[k + 1], pc, pts[k + 2], pts[k + 3]) end
			ca = { pts = pts, i = 3, resto = resto }
		elseif pts then
			ca = false
		end
		S.camino = ca
	end
	if not ca or ca.fuera then return nil end
	local pts, resto = ca.pts, ca.resto
	local n = #pts
	local i = ca.i
	-- Adelante mientras el punto esté cerca o el siguiente quede más cerca.
	while i < n - 1 do
		local d = yardas(pc, px, py, pc, pts[i], pts[i + 1])
		local d2 = yardas(pc, px, py, pc, pts[i + 2], pts[i + 3])
		if d > ADELANTE and d2 >= d then break end
		i = i + 2
	end
	ca.i = i
	local ax, ay = pts[i], pts[i + 1]
	local d = yardas(pc, px, py, pc, ax, ay)
	-- Te saliste del camino: derecho mientras tanto, y otro desde donde estés.
	if d > FUERA then ca.fuera = true return nil end
	return ax, ay, d + (resto[i] or 0)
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
				return "instruction", to.c, to.wx, to.wy
			else
				local from = leg.from
				local d = yardas(pc, px, py, from.c, from.wx, from.wy)
				if not S.abordo and d <= BOARD then
					S.abordo = true
					S.limite = P.Ahora() + 2 * ((leg.seconds or 0) + 60)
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

-- El piso ("up" | "down" | nil) lo dice el motor en su muestra: se le pregunta
-- solo cuando la flecha lo lee (piso = "motor"), no en cada muestra.
local piso
function V.Piso()
	if piso == "motor" then return B.PisoDelMotor and B.PisoDelMotor() or nil end
	return piso
end
function V.Fuente() return P.fuente end

local function delMotor(Nv)
	P.fuente = "motor"
	piso = "motor"
	return Nv.Sample()
end

-- Sin motor: derecho al destino, con la llegada (el sonido y NAV_ARRIVED, una vez por llegada).
local function directaPropia(t, pc, px, py)
	piso = nil
	local tc, tx, ty = V.MundoDestino()
	if not tc then return "unknown" end
	if not pc then return "nopos" end
	if pc ~= tc then return "far" end
	local d, a, dn, dw = toward(px, py, tx, ty)
	local area = tonumber(t.area)
	if area and area > 0 then d = d > area and d - area or 0 end
	local r = t.r or V.RADIO
	if S.llego == t then
		if d > r + max(5, r * 0.5) then S.llego = nil end
	elseif d <= r then
		S.llego = t
		if B.Ajuste and B.Ajuste("nav.arrivalSound") and B.SonidoDelMotor then
			pcall(B.SonidoDelMotor, (SOUNDKIT and SOUNDKIT.MAP_PING) or 3175, "SFX", true)
		end
		if B.Emitir then pcall(B.Emitir, "NAV_ARRIVED", t) end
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

-- ¿El motor camina al mismo lugar que Alfa (el fin de la caminata de ahora o,
-- en el último tramo, el destino)? Se decide una vez por tramo de Alfa y por
-- versión de la ruta del motor: nada que recorrer en cada muestra.
local function delega(Nv, modo)
	if not B.MotorCaminaA then return false end
	local Tm = Nv.travel
	local ev = type(Tm) == "table" and Tm.version or nil
	if S.delegaV ~= ev or S.delegaS ~= S.version or S.delegaCi ~= S.ci or S.delegaM ~= modo then
		local leg = S.legs and S.legs[S.ci]
		local fin = (modo == "walk" and leg) and leg.to or nil
		local fc, fx, fy
		if fin then fc, fx, fy = fin.c, fin.wx, fin.wy else fc, fx, fy = V.MundoDestino() end
		S.delega = fc ~= nil and B.MotorCaminaA(fc, fx, fy, MISMO_LUGAR) or false
		S.delegaV, S.delegaS, S.delegaCi, S.delegaM = ev, S.version, S.ci, modo
	end
	return S.delega
end

-- El último tramo (o una ruta que es solo caminar): con el motor, su muestra
-- (la de siempre si camina al mismo lugar; si no, derecho al destino).
local function ultimo(Nv, t, pc, px, py)
	if Nv then
		if delega(Nv, nil) then return delMotor(Nv) end
		P.fuente = "propio"
		if B.MuestraDirecta then
			local s, d, a, dn, dw, m = B.MuestraDirecta()
			piso = "motor"
			if s == "instruction" then s = "nopos" end
			return s, d, a, dn, dw, m
		end
	end
	P.fuente = "propio"
	local Cl = P.Cl()
	if Cl and Cl.EnInstancia and Cl.EnInstancia() then return "instance" end
	if Cl and Cl.EnVuelo and Cl.EnVuelo() then return "taxi" end
	if not pc then pc, px, py = P.Mundo(nil) end
	return directaPropia(t, pc, px, py)
end

function V.Muestra()
	local Nv = P.Motor()
	-- (C50) tu velocidad en este estado, a lo más una vez por segundo
	local ahora = P.Ahora()
	if ahora - (S.velEn or -1) >= 1 then
		S.velEn = ahora
		if P.AnotarVelocidad then P.AnotarVelocidad() end
	end
	local t = V.DestinoActual()
	S.Revisar(t)
	if not t then
		P.fuente, piso = nil, nil
		return "none"
	end
	-- Sin respuesta de Alfa: la del motor, como antes.
	if not S.legs and Nv then return delMotor(Nv) end
	-- Solo caminar: el último tramo (la muestra del motor ya mira instancia, vuelo y posición).
	if not S.Active() then return ultimo(Nv, t) end
	-- Guía el motor esta caminata (lo de antes sigue valiendo): su muestra; lo
	-- de Alfa (¿llegaste al fin del tramo?) se mira cuatro veces por segundo.
	if Nv and S.delega and S.delegaM == "walk" and S.delegaS == S.version and S.delegaCi == S.ci
		and ahora - (S.apuntaEn or -1) < 0.25 then
		local Tm = Nv.travel
		if type(Tm) == "table" and S.delegaV == Tm.version then return delMotor(Nv) end
	end
	S.apuntaEn = ahora
	P.fuente = "propio"
	local Cl = P.Cl()
	if Cl and Cl.EnInstancia and Cl.EnInstancia() then return "instance" end
	if Cl and Cl.EnVuelo and Cl.EnVuelo() then return "taxi" end
	local pc, px, py = P.Mundo(nil)
	if not pc then
		local leg = S.legs[S.ci]
		if leg and leg.kind ~= "walk" then piso = nil return "instruction" end
		if Nv then return delMotor(Nv) end
		return "nopos"
	end
	local modo, ac, ax, ay = S.Apuntar(pc, px, py)
	if modo == nil then return ultimo(Nv, t, pc, px, py) end
	-- Caminando: si el motor camina al mismo lugar, su detalle.
	if Nv and modo == "walk" and delega(Nv, modo) then return delMotor(Nv) end
	P.fuente = "propio"
	piso = nil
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

-- El viaje que sigue la flecha ahora (el de Alfa o, si guía el motor, el suyo).
function V.Seguimiento()
	if P.fuente == "motor" or not S.legs then
		local Nv = P.Motor()
		local Tm = Nv and Nv.travel
		if type(Tm) == "table" then return Tm end
	end
	return S
end

-- Los tramos que sigue la flecha y el de ahora.
function V.Tramos()
	if S.legs and P.fuente ~= "motor" then return S.legs, S.ci, "propio" end
	local Nv = P.Motor()
	if Nv and Nv.GetRoute then
		local legs, ci = Nv.GetRoute()
		return legs, ci, "motor"
	end
	if S.legs then return S.legs, S.ci, "propio" end
	return nil
end

---------------------------------------------------------------------------
-- Los horarios (lo de Nav/Transit.lua): los del motor mientras esté (sus
-- avistamientos); lo que Alfa midió en el muelle cuando el motor no tiene
-- hora; y, sin nada, la espera promedio (medio período).
---------------------------------------------------------------------------
local X = {}
local function motorX()
	local f = B.HorariosDelMotor
	local E = f and f() or nil
	return type(E) == "table" and E or nil
end

function X.Now()
	local E = motorX()
	if E and E.Now then return E.Now() end
	return P.Servidor()
end

local function propioDe(id)
	local o = S.propios[id]
	if o then return o.t, o.lado end
	if type(id) == "table" then id = id.propio or id.id end
	local t = type(id) == "number" and transporteDe(id) or nil
	return t, nil
end

function X.NextDeparture(kind, id, now, side)
	if type(id) == "table" then id = id.id end
	local E = motorX()
	local w, r, timed
	if E and E.NextDeparture and type(id) == "string" then
		w, r, timed = E.NextDeparture(kind, id, now, side)
		if w and timed then return w, r, true end
	end
	local t, lado = propioDe(id)
	if t then
		local despues = now and (now - X.Now()) or 0
		local ew, er = P.Espera(t, lado or side, despues)
		if ew then return ew, er or r or t.viaje or t.periodo / 3, true end
		if w then return w, r, false end
		return t.periodo / 2, t.viaje or t.periodo / 3, false
	end
	return w, r, timed
end

function X.NextArrival(kind, id, now, side)
	if type(id) == "table" then id = id.id end
	local E = motorX()
	if E and E.NextArrival and type(id) == "string" then return E.NextArrival(kind, id, now, side) end
	return nil
end

function X.Riding(now)
	local E = motorX()
	if E and E.Riding then return E.Riding(now) end
	return nil
end

function X.Caption(kind, id, now, side)
	if type(id) == "table" then id = id.id end
	local E = motorX()
	if E and E.Caption and type(id) == "string" then return E.Caption(kind, id, now, side) end
	return nil
end
function V.Horarios() return X end

---------------------------------------------------------------------------
-- Para dibujar la ruta (Alfa_Mundo y la 1.5.0): cada tramo con sus puntos.
---------------------------------------------------------------------------
function V.Trazos()
	local legs, ci = S.legs, S.ci
	if not legs then return nil end
	local out = {}
	for i = ci, #legs do
		local leg = legs[i]
		local f, t = leg.from, leg.to
		local pts
		if leg.kind == "fly" and leg.stops then
			pts = { f.c }
			for _, id in ipairs(leg.stops) do
				local n = V.Nodo(id)
				if n then pts[#pts + 1], pts[#pts + 1] = n.wx, n.wy end
			end
		elseif leg.kind == "walk" and f.c == t.c then
			local camino = i == ci and S.camino and S.camino.pts or nil
			if not camino and not P.EnCombate() and P.caminos then camino = V.Camino(f.c, f.wx, f.wy, t.wx, t.wy) end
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
