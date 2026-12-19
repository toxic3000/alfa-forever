-- Alfa - Viaje: la navegación propia de Alfa (1.4.9). toxic3000 / La Jauría. GPL-3.0.
--
-- AlfaViaje (V, en los módulos N.Viaje) dice a dónde vas y cómo llegar: la red
-- de viaje propia (src/Alfa_Viajes, la arma tools/viajes.py desde VMaNGOS y
-- CMaNGOS; se carga la primera vez que algo pide una ruta, nunca en combate),
-- lo que el juego dice al jugar (los vuelos que conoces, cuánto dura cada vuelo,
-- cuándo sale cada barco, lo que solo tiene Forever: Aprende.lua) y un buscador
-- de rutas propio (Ruta.lua: a pie, en vuelo, en barco, zepelín y tranvía, por
-- portales, con la piedra de hogar y los hechizos de viaje de clase).
-- Carga con la base (Viaje\Viaje.xml va en Alfa.toc justo después de
-- Base\Base.xml) y no usa nada del motor.
--
-- 1.5.0: el destino de la flecha es de Alfa (la guía, lo puesto a mano y lo
-- sostenido, abajo). Mientras el motor siga cargado, el puente le pasa a
-- N.Viaje lo que su código pide a Nav (motor/Alfa/Base/Puente.lua): un solo
-- destino para todos. Firmas: docs/notas-1.4.9/base.md y docs/notas-1.5.0/mundo.md.
--
-- Destino (lo de la flecha)
--   V.Destino(mapa, x, y, etiqueta, op, parada, z, aviso) -> el destino | false
--       (x, y en 0-100; op: el marco «e» de las guías, o una tabla
--        { marco, parada, z, aviso, retener }; lo demás como Nav.SetTarget)
--   V.DestinoActual() -> el destino | nil        V.DestinoPropio() -> bool (puesto a mano)
--   V.Soltar()   (suelta el destino puesto; la flecha vuelve a la guía)
--   V.Borrar()   (lo quita y descarta el punto de la guía hasta el siguiente paso)
--   V.Retener(d) -> bool (sigue aunque la guía cambie de paso)   V.Retenido() -> bool
--   V.Sostener(mapa, x, y, etiqueta, marco) / V.DejarDeSostener()   (encima de todo: el camino al cuerpo)
--   V.Mover(d, mapa, x, y) -> bool      V.ZonaDestino() -> nombre | nil
--   V.MundoDestino() -> c, wx, wy, z     V.Desfase() -> norte, oeste (yardas) | nil
--   V.DistanciaDestino() -> yardas | nil V.OtroPunto(i) -> bool (el siguiente lugar de un objetivo)
--   V.Empezar(d, nombre, etiqueta, termina) -> viaje | nil   V.Terminar(llegaste) -> bool
--   V.ViajeActual() -> { target, name, label, ends, inside } | nil   V.VolverALaGuia() -> bool
--   V.Tramos() -> tramos, actual   (los que sigue la flecha ahora)
--   V.TramoAhora() -> { haz, toma, kind, caminando } | nil   (1.5.9, Nav/Arrow.lua: lo que dice la tarjeta del viaje)
--   V.EnCamino([t]) -> bool   (1.5.5: vas hacia lo puesto a mano; la guía no lo suelta)
--   V.UltimaMuestra() / V.SegundosFlecha(yd, medido) / V.FlechaEnsena(yd, s)   (1.5.5, Seguir.lua:
--       lo que dice la flecha, para Hoy y el mapa)   V.Segundos / V.SegundosEntre (Velocidad.lua)
-- Rutas (propias)
--   V.Ruta([desde, hasta, op]) -> tramos | nil, motivo   V.Estimar(desde, hasta, op) -> segundos | nil, motivo
--   V.Nodo(id) -> nodo | nil     V.NodosConocidos() -> { [id] = true }   V.NodosPorAprender(c, out) -> out
--   V.Posada() -> { c, wx, wy, nombre } | nil      V.Camino(c, x1, y1, x2, y2) -> puntos, yardas | nil, motivo
--   V.Distancia(yardas, op) -> «120 yd» (o metros, según nav.distanceUnit)
--   V.Cargar() / V.Listo() / V.Motivo()            V.Aprendido() / V.Anotar(tipo, datos)
--   V.Medidas() -> { ruta, estimar, cargar, red } (ms: lo último que costó)

local ADDON = ...
local B = AlfaBase

local V = {}
AlfaViaje = V
B.Viaje = V
B.Publicar("Viaje")

-- Lo de adentro (los demás archivos de Viaje/ y el banco): no es para los módulos.
local P = { medidas = {} }
V._p = P

local type, tonumber, pcall, rawget, floor, sqrt, ipairs = type, tonumber, pcall, rawget, math.floor, math.sqrt, ipairs
local format = string.format

V.RADIO = 8 -- yardas: el radio de llegada de siempre (el de las guías)
V.MOVER_REPLANEA = 25 -- yardas: un destino movido (V.Mover) así de lejos rehace la ruta

---------------------------------------------------------------------------
-- Ayudantes
---------------------------------------------------------------------------
function P.Cl() return B.Cliente end

-- Un número legible (ni secreto ni NaN) o nil: N.LeerNumero si el núcleo ya está.
function P.Numero(v)
	local N = rawget(_G, "AlfaNucleo")
	if type(N) == "table" and type(N.LeerNumero) == "function" then return N.LeerNumero(v) end
	if v ~= nil and issecretvalue and issecretvalue(v) then return nil end
	v = tonumber(v)
	if v == nil or v ~= v then return nil end
	return v
end

function P.Reloj() return debugprofilestop and debugprofilestop() or 0 end
function P.Ahora() return GetTime and GetTime() or 0 end
-- 1.8.4 (extra 4): la hora del servidor se pregunta una vez por cuadro (cambia cada segundo; los muestreos y los barcos la
-- pedían 1 079 veces en una sesión corta).
local servT, servV
function P.Servidor()
	local ahora = GetTime and GetTime() or nil
	if ahora and servT == ahora and servV then return servV end
	local t = GetServerTime and P.Numero(GetServerTime())
	t = t or (time and time()) or 0
	servT, servV = ahora, t
	return t
end

function P.Yardas(c1, x1, y1, c2, x2, y2)
	if c1 ~= c2 or not (x1 and y1 and x2 and y2) then return nil end
	local dx, dy = x1 - x2, y1 - y2
	return sqrt(dx * dx + dy * dy)
end

function P.EnCombate()
	local Cl = P.Cl()
	return Cl and Cl.EnCombate and Cl.EnCombate() or false
end

-- 1 Alianza, 2 Horda, 0 si el juego no dice.
function P.Faccion()
	local Cl = P.Cl()
	local f = Cl and Cl.Faccion and Cl.Faccion()
	return f == "Alliance" and 1 or f == "Horde" and 2 or 0
end

-- Un punto en el mundo: { c, wx, wy } tal cual, { map, x, y, f } por el juego, nil = el jugador.
function P.Mundo(p)
	local Cl = P.Cl()
	if p == nil then
		if not (Cl and Cl.PosicionJugador) then return nil end
		return Cl.PosicionJugador()
	end
	if type(p) ~= "table" then return nil end
	if p.c and p.wx and p.wy then return p.c, p.wx, p.wy end
	if p.map and p.x and p.y and Cl and Cl.MapaAMundo then return Cl.MapaAMundo(p.map, p.x, p.y, p.f) end
	return nil
end

---------------------------------------------------------------------------
-- El destino de la flecha (1.5.0: todo de Alfa, sin preguntarle al motor).
--
-- Tres capas, de abajo arriba; la flecha va a la de más arriba que haya:
--   guia      el punto que dice la guía (lo avisa con WAYPOINT_CHANGED: un punto
--             que no es «manual»; o V.PonerGuia(p)); se va con el paso
--   propio    uno puesto a mano (V.Destino: un clic en el mapa, «Llévame», un
--             servicio...); al cambiar de paso o de guía se suelta, salvo que
--             se haya retenido (V.Retener) o vayas en camino (1.5.5: P.GuiaAvanzo,
--             abajo: entonces termina al llegar)
--   sostenido uno encima de todo (V.Sostener: el camino a tu cuerpo) hasta
--             V.DejarDeSostener; lo de abajo sigue cambiando sin que se vea
-- «Borrar» quita el propio y deja el de la guía apartado hasta que la guía diga otro.
-- Cada cambio que se ve avisa WAYPOINT_CHANGED(destino) (salvo el que avisó la
-- misma guía: ese ya lo oyeron todos) y olvida las rutas guardadas.
--
-- La guía que puso un punto también puede dar, si los tiene:
--   G.Vista(i) -> la vista del paso (goals[j]: t, progress, xpLeft, level)
--   G.OtroPunto(t, i) -> bool (otro lugar de un área)   G.Guia() -> la guía
-- V.Guia(t) -> esa tabla | nil: AlfaGuia si el punto es suyo (AlfaGuia.EsMiDestino);
-- si no, mientras el motor de guías siga, lo suyo por nombre (B.GuiaDelMotor,
-- motor/Alfa/Base/Puente.lua). V.Destino(..., { paso = i, meta = j }) marca de qué
-- paso y meta es un punto (para la placa de llegada: «4 de 6», «Sube al nivel 30»).
---------------------------------------------------------------------------
local guia, propio, sostenido, viaje = nil, nil, nil, nil
local apartado = false -- el punto de la guía, quitado con V.Borrar hasta que cambie
local diciendo = false -- WAYPOINT_CHANGED que sale de aquí (no es de la guía)
local actual -- lo que la flecha sigue ahora

local function delMotor()
	local f = B.GuiaDelMotor
	local E = type(f) == "function" and f() or nil
	return type(E) == "table" and E or nil
end
local function deGuia(t)
	local G = rawget(_G, "AlfaGuia")
	if type(G) == "table" and t ~= nil and type(G.EsMiDestino) == "function" and G.EsMiDestino(t) then return G end
	return delMotor() or (type(G) == "table" and G or nil)
end
V.Guia = deGuia

local function calcular()
	return sostenido or propio or (not apartado and guia) or nil
end

local function avisar(t)
	if not B.Emitir then return end
	diciendo = true
	local ok, err = pcall(B.Emitir, "WAYPOINT_CHANGED", t)
	diciendo = false
	if not ok then error(err, 0) end
end

-- Vuelve a decidir; `decir` = avisar a todos si cambió lo que se ve.
local function aplicar(decir)
	local nuevo = calcular()
	-- (sostenido: lo de abajo cambia sin que nada se vea ni suene dos veces)
	if sostenido and nuevo == actual then return end
	local cambio = nuevo ~= actual
	actual = nuevo
	if cambio or decir then P.Olvidar() end
	if decir then avisar(actual) end
	-- 1.5.0: los puentes (Puentes.lua: otra flecha y el punto del juego) siguen al destino
	if cambio and P.AlCambiarDestino then B.Intentar("viaje.puentes", P.AlCambiarDestino) end
end
P.AplicarDestino = aplicar

local function mismoPunto(a, b)
	return a ~= nil and b ~= nil and a.map == b.map and a.x == b.x and a.y == b.y
		and a.stepIndex == b.stepIndex and a.goalIndex == b.goalIndex
end

-- La guía dice su punto (o nil: el paso no tiene lugar).
function V.PonerGuia(p)
	if p ~= nil and type(p) ~= "table" then return end
	if apartado and not mismoPunto(p, guia) then apartado = false end
	guia = p
	if propio then return end
	-- (lo dijo la guía: todos lo oyeron ya; aquí solo cambia lo que sigue la flecha)
	aplicar(false)
end
function V.PuntoDeGuia() return guia end

if B.Escuchar then
	B.Escuchar("WAYPOINT_CHANGED", function(p)
		-- Otro destino que no es el del viaje: el viaje terminó, sin decir nada.
		if viaje and not V.ViajeActual() and B.Emitir then B.Emitir("NAV_TRIP", nil) end
		if diciendo then return end
		-- Un punto «manual» que no salió de aquí lo puso alguien que aún no usa N.Viaje: se toma como propio.
		if type(p) == "table" and p.kind == "manual" then
			if p ~= actual then
				propio = p
				if P.Marcha then P.Marcha(p) end -- (1.5.5, NAV6: desde cuándo)
				aplicar(false)
			end
			return
		end
		V.PonerGuia(p)
	end)
	-- Otro paso u otra guía (AlfaGuia, Alfa_Rutas/MotorPasos.lua y Motor.lua): P.GuiaAvanzo, abajo (NAV6).
	B.Escuchar("ALFA_GUIA_PASO", function() P.GuiaAvanzo() end)
	B.Escuchar("ALFA_GUIA", function() P.GuiaAvanzo() end)
	-- Llegaste a donde ibas de viaje: la flecha vuelve a la guía (ya pintada la llegada).
	B.Escuchar("NAV_ARRIVED", function(t)
		-- (1.5.5: llegaste alguna vez: ya no vas en camino; si la guía avanzó mientras ibas, termina)
		local m = P.Marcha(t, false)
		if m then m.llego = true end
		if viaje and viaje.target == t and viaje.ends == "arrive" then
			local fn = function() if viaje and viaje.target == t then V.Terminar(true) end end
			if B.Despues then B.Despues(0, fn) else fn() end
			return
		end
		if m and m.guiaAvanzo and t == propio and not t.persistent then
			local fn = function() P.SoltarAMano(t, "llegaste") end
			if B.Despues then B.Despues(0, fn) else fn() end
		end
	end)
end

---------------------------------------------------------------------------
-- 1.5.5 (NAV6): la flecha vuelve a la guía. Desde la 1.5.0 nadie emitía STEP_CHANGED ni
-- GUIDE_CHANGED (los del motor viejo) y lo que ponía otro módulo («Llévame», «Guíame», un
-- clic en el mapa, un pin) nunca le devolvía la flecha a la guía: la guía pasaba al paso
-- siguiente y la flecha seguía en el lugar de antes. Ahora se oyen los de la guía propia
-- (ALFA_GUIA_PASO: otro paso; ALFA_GUIA: otra guía). La regla, para lo que puso otro módulo
-- (lo de la guía lo maneja ella; lo retenido —seguir a un lobo— y lo sostenido —el camino
-- a tu cuerpo— nunca se sueltan así):
--   1. La guía avanza y ya no vas hacia allá (ya llegaste alguna vez, o lo pusiste hace más
--      de EN_CAMINO s y en los últimos EN_CAMINO s no te acercaste ACERCA yd): se suelta y
--      la flecha vuelve a la guía, sin decir nada (como pasaba con el motor viejo).
--   2. La guía avanza y vas en camino (un «Llévame» en curso): se queda. Al llegar, termina
--      («En X: la flecha vuelve a la guía.»); si dejas de ir (EN_CAMINO s sin acercarte),
--      también («La flecha vuelve a la guía.»).
--   3. Si la guía no avanza, lo puesto a mano se queda aunque llegues (una ruta para juntar,
--      «Siguiente lugar»). 1.5.9: hasta que te vas: ya llegaste y te alejas SE_VA yd (o tomas un
--      vuelo), se suelta callado. Antes un punto del mapa te llamaba de regreso para siempre.
-- «Acercarte» se mide con lo que dice la flecha (V.UltimaMuestra): ACERCA yd menos que lo
-- mejor del tramo de ahora; pasar al tramo siguiente, ir en vuelo o esperar en el muelle
-- también cuentan. Se mira en el repaso de cada segundo (unas restas).
--   V.EnCamino([t]) -> bool   (lo puesto a mano de ahora, si no se da otro)
---------------------------------------------------------------------------
local EN_CAMINO, ACERCA, SE_VA = 120, 15, 80 -- s; yardas
local marcha = setmetatable({}, { __mode = "k" }) -- destino -> { puesto, mejor, tramo, acercoEn, llego, guiaAvanzo }

function P.Marcha(t, crear)
	if type(t) ~= "table" then return nil end
	local m = marcha[t]
	if not m and crear ~= false then
		m = { puesto = P.Ahora() }
		marcha[t] = m
	end
	return m
end

local function esDeLaGuia(t)
	if type(t) ~= "table" then return false end
	if t.f == "guia" then return true end
	local G = rawget(_G, "AlfaGuia")
	if type(G) == "table" and type(G.EsMiDestino) == "function" then
		local ok, si = pcall(G.EsMiDestino, t)
		return ok and si and true or false
	end
	return false
end

function P.EnCamino(t)
	local m = marcha[t]
	if not m or m.llego then return false end
	local ahora = P.Ahora()
	if ahora - m.puesto < EN_CAMINO then return true end
	return m.acercoEn ~= nil and ahora - m.acercoEn < EN_CAMINO
end
function V.EnCamino(t) return P.EnCamino(t or propio) end

-- Suelta lo puesto a mano `t` (si sigue siendo el de ahora); `por`: "llegaste" | "dejaste" | nil (callado).
function P.SoltarAMano(t, por)
	if t == nil or t ~= propio then return false end
	local eraViaje = viaje ~= nil and viaje.target == t
	propio, viaje = nil, nil
	aplicar(true)
	if eraViaje and B.Emitir then B.Emitir("NAV_TRIP", nil) end
	if B.Escribir then
		if por == "llegaste" then
			B.Escribir(format(P.T("En %s: la flecha vuelve a la guía."), tostring(t.label or "")))
		elseif por == "dejaste" then
			B.Escribir(P.T("La flecha vuelve a la guía."))
		end
	end
	return true
end

function P.GuiaAvanzo()
	local t = propio
	if not t or t.persistent or esDeLaGuia(t) then return end
	if P.EnCamino(t) then
		P.Marcha(t).guiaAvanzo = true
		return
	end
	P.SoltarAMano(t)
end

-- El repaso de cada segundo (Seguir.lua: V.AlRepaso): ¿vas hacia lo puesto a mano?
function P.SeguirMarcha()
	local t = propio
	if not t or actual ~= t or esDeLaGuia(t) then return end
	local m = P.Marcha(t)
	local ahora = P.Ahora()
	local est, yd
	if V.UltimaMuestra then est, yd = V.UltimaMuestra() end
	local S = P.S
	local tramo = S and S.para == t and S.ci or 0
	if est == "taxi" or est == "instruction" then
		m.acercoEn = ahora
	elseif est == "travel" and type(yd) == "number" then
		if m.mejor == nil or m.tramo ~= tramo then
			if m.tramo ~= nil and m.tramo ~= tramo then m.acercoEn = ahora end
			m.tramo, m.mejor = tramo, yd
		elseif yd < m.mejor - ACERCA then
			m.mejor, m.acercoEn = yd, ahora
		end
	end
	if t.persistent then return end
	if m.guiaAvanzo and not P.EnCamino(t) then P.SoltarAMano(t, m.llego and "llegaste" or "dejaste") return end
	-- (un viaje tiene su propio final: V.Empezar)
	if m.llego and not (viaje and viaje.target == t)
		and (est == "taxi" or (est == "travel" and type(yd) == "number" and yd > SE_VA)) then P.SoltarAMano(t) end
end
if B.AlConectar then
	B.AlConectar(function()
		if guia then return end
		local G = delMotor()
		local f = G and G.Destino
		if type(f) == "function" then
			local ok, p = pcall(f)
			if ok and type(p) == "table" then V.PonerGuia(p) end
		end
	end)
end

local function opciones(op, parada, z, aviso)
	local marco, retener, paso, meta = op, nil, nil, nil
	if type(op) == "table" then
		marco = op.marco or op.f
		parada = op.parada or op.stop or parada
		z = op.z or z
		aviso = op.aviso or op.warning or aviso
		retener = op.retener
		paso, meta = tonumber(op.paso), tonumber(op.meta)
	end
	if type(marco) ~= "string" then marco = nil end
	return marco, parada, z, aviso, retener, paso, meta
end

-- El texto de «Destino» cuando nadie le puso nombre.
local function sinNombre() return P.T("Destino") end

function V.Destino(mapa, x, y, etiqueta, op, parada, z, aviso)
	local marco, retener, paso, meta
	marco, parada, z, aviso, retener, paso, meta = opciones(op, parada, z, aviso)
	mapa, x, y = tonumber(mapa), tonumber(x), tonumber(y)
	if not (mapa and x and y) then return false end
	propio = {
		map = mapa, x = x, y = y, f = marco, label = (type(etiqueta) == "string" and etiqueta ~= "") and etiqueta or sinNombre(),
		kind = "manual", stop = type(parada) == "string" and parada or nil,
		z = type(z) == "number" and z or nil, warning = type(aviso) == "string" and aviso ~= "" and aviso or nil,
		r = V.RADIO, persistent = retener and true or nil,
		stepIndex = paso or (guia and guia.stepIndex) or nil, goalIndex = meta,
	}
	-- 1.5.0 (bug de Toxic, la flecha a Colina del Centinela desde Los Humedales): quien
	-- ya sabe el punto en el mundo (la guía: { c, wx, wy } de sus datos) lo da con
	-- op.mundo y la ruta va ahí, sin ir y volver por el mapa (P.Mundo lo prefiere).
	local w = type(op) == "table" and op.mundo
	if type(w) == "table" and tonumber(w.c) and tonumber(w.wx) and tonumber(w.wy) then
		propio.c, propio.wx, propio.wy = tonumber(w.c), tonumber(w.wx), tonumber(w.wy)
	end
	-- 1.5.0 (paridad con la 1.4.6: «Tabernero Grosk», no «Posadero»): un destino que
	-- es un PNJ (op.pnj) se llama como él. Si el juego aún no sabe su nombre, va lo que
	-- es mientras llega (la etiqueta dada) y se cambia solo al llegar (AlfaDatos.AlNombre).
	local pnj = type(op) == "table" and tonumber(op.pnj) or nil
	if pnj then
		propio.npc = pnj
		local n = P.NombrePnj(pnj)
		if n then propio.label = n else P.EsperarNombre(propio, pnj) end
		-- 1.8.0 (cerros y cuevas): la meta a su altura cuando el dato existe. Quien no la dio (Recolección, Desuello) y
		-- da su PNJ: la de los datos de Alfa en ese lugar, solo si ya están cargados (aquí no se carga nada)
		if not propio.z and propio.c then propio.z = P.AlturaPnj(pnj, propio.c, propio.wx, propio.wy) end
	end
	viaje = nil
	-- 1.5.5 (NAV6): desde cuándo y si vas hacia allá (abajo, P.SeguirMarcha en el repaso)
	P.Marcha(propio)
	if not P.marchaOyendo and V.AlRepaso then
		P.marchaOyendo = true
		V.AlRepaso(function() P.SeguirMarcha() end)
	end
	aplicar(true)
	return propio
end

-- 1.8.0: la altura de un PNJ en ese lugar (AlfaDatos.Altura), sin cargar los datos -> z | nil
function P.AlturaPnj(id, c, wx, wy)
	local AD = rawget(_G, "AlfaDatos")
	if not (type(AD) == "table" and type(AD.Altura) == "function" and type(AD.Listo) == "function" and AD.Listo()) then return nil end
	local ok, z = pcall(AD.Altura, id, c, wx, wy)
	return ok and type(z) == "number" and z or nil
end

---------------------------------------------------------------------------
-- El nombre de un PNJ (del juego o de lo aprendido: AlfaDatos.Nombre)
---------------------------------------------------------------------------
local esperando = setmetatable({}, { __mode = "k" }) -- destino -> id del PNJ
local oyendo, repasando = false, false
function P.NombrePnj(id)
	local AD = rawget(_G, "AlfaDatos")
	if not (type(AD) == "table" and type(AD.Nombre) == "function") then return nil end
	local ok, n = pcall(AD.Nombre, "pnj", id)
	if ok and type(n) == "string" and not (issecretvalue and issecretvalue(n)) and n ~= "" then return n end
	return nil
end
-- Cambia la etiqueta de un destino (y el nombre de su viaje, si lo tiene) y avisa si se ve.
function V.Renombrar(t, nombre)
	if type(t) ~= "table" or type(nombre) ~= "string" or nombre == "" then return false end
	local antes = t.label
	t.label = nombre
	esperando[t] = nil
	if viaje and viaje.target == t and (viaje.name == nil or viaje.name == antes) then viaje.name = nombre end
	if t == actual then avisar(t) end
	return true
end
function P.EsperarNombre(t, id)
	local AD = rawget(_G, "AlfaDatos")
	if not (type(AD) == "table" and type(AD.PedirNombre) == "function") then return end
	esperando[t] = id
	if not oyendo and type(AD.AlNombre) == "function" then
		oyendo = true
		AD.AlNombre(function(tipo, pid, nombre)
			if tipo ~= "pnj" then return end
			for d, i in pairs(esperando) do
				if i == pid then V.Renombrar(d, nombre) end
			end
		end)
	end
	B.Intentar("viaje.pedirNombre", AD.PedirNombre, "pnj", id)
	-- (la cola de AlfaDatos se rinde tras unos intentos; si el servidor tarda más, el
	-- repaso de la flecha vuelve a mirar cada 3 s mientras ese destino se vea, un rato)
	if not repasando and type(V.AlRepaso) == "function" then
		repasando = true
		local tic = 0
		V.AlRepaso(function()
			local d = actual
			local pid = d and esperando[d]
			if not pid then return end
			tic = tic + 1
			if tic % 3 ~= 0 then return end
			d.intentosNombre = (d.intentosNombre or 0) + 1
			if d.intentosNombre > 20 then esperando[d] = nil return end
			local n = P.NombrePnj(pid)
			if n then V.Renombrar(d, n) end
		end)
	end
end

function V.DestinoActual() return actual end
function V.DestinoPropio() return propio ~= nil and actual == propio end

function V.Soltar()
	if not propio then return end
	propio, viaje = nil, nil
	aplicar(true)
end

-- 1.5.0 (bug de Toxic, «la flecha no se sincroniza con la ruta»): suelta ESE destino
-- propio aunque otro esté encima (lo sostenido de Comodidades/Fantasma.lua): al
-- revivir, la flecha al cuerpo de Lya quedaba debajo y salía al dejar de sostener.
function V.SoltarEste(t)
	if t == nil or t ~= propio then return false end
	propio, viaje = nil, nil
	aplicar(true)
	return true
end

function V.Borrar()
	propio, viaje = nil, nil
	apartado = guia ~= nil
	aplicar(true)
end

function V.Retener(t)
	if t == nil or t ~= propio then return false end
	t.persistent = true
	return true
end

function V.Retenido() return sostenido ~= nil end

function V.Sostener(mapa, x, y, etiqueta, marco)
	mapa, x, y = tonumber(mapa), tonumber(x), tonumber(y)
	if not (mapa and x and y) then return nil end
	sostenido = { map = mapa, x = x, y = y, f = type(marco) == "string" and marco or nil,
		label = (type(etiqueta) == "string" and etiqueta ~= "") and etiqueta or sinNombre(), kind = "manual", r = V.RADIO }
	actual = nil -- (otro punto encima: se ve aunque lo de abajo sea igual)
	aplicar(true)
	return sostenido
end

function V.DejarDeSostener()
	if not sostenido then return end
	sostenido = nil
	aplicar(true)
end

function V.Mover(t, mapa, x, y)
	mapa, x, y = tonumber(mapa), tonumber(x), tonumber(y)
	if not (t and mapa and x and y and t == propio and actual == propio) then return false end
	local c0, x0, y0 = P.Mundo(t)
	t.map, t.x, t.y = mapa, x, y
	t.c, t.wx, t.wy = nil, nil, nil -- (el punto del mundo era del lugar de antes)
	P.Olvidar()
	-- 1.5.1: el mismo destino en otro lugar («Siguiente lugar», seguir a un lobo): la ruta
	-- se planea otra vez hacia ahí (antes seguía yendo al punto de antes) y TomTom y el
	-- punto del juego se mueven con él.
	-- (un lobo que se mueve poco no rehace la ruta cada 3 s: solo si se movió MOVER_REPLANEA yd)
	local S = P.S
	if S and S.para == t then
		local c1, x1, y1 = P.Mundo(t)
		local d = P.Yardas(c0, x0, y0, c1, x1, y1)
		if not d or d >= V.MOVER_REPLANEA then S.sucio = true end
	end
	if P.AlCambiarDestino then B.Intentar("viaje.puentes", P.AlCambiarDestino, true) end
	avisar(t)
	return true
end

function V.ZonaDestino()
	local t = actual
	local Cl = P.Cl()
	if not t then return nil end
	local n = Cl and Cl.NombreMapa and Cl.NombreMapa(t.map)
	if type(n) == "string" and n ~= "" then return n end
	return type(t.zoneName) == "string" and t.zoneName or nil
end

-- (la flecha pregunta varias veces por muestra: el lugar del destino en el
-- mundo se calcula una vez por destino y por mapa, x, y; nada por cuadro)
local enMundo = { }
function V.MundoDestino()
	local t = actual
	if not t then return nil end
	local m = enMundo
	if m.t ~= t or m.map ~= t.map or m.x ~= t.x or m.y ~= t.y or m.f ~= t.f then
		m.t, m.map, m.x, m.y, m.f = t, t.map, t.x, t.y, t.f
		m.c, m.wx, m.wy = P.Mundo(t)
	end
	if not m.c then return nil end
	return m.c, m.wx, m.wy, type(t.z) == "number" and t.z or nil
end
-- (al cambiar los marcos del mapa o en el banco: se vuelve a calcular)
function P.OlvidarMundoDestino() enMundo.t = nil end


function V.Desfase()
	local c, wx, wy = V.MundoDestino()
	local pc, px, py = P.Mundo(nil)
	if not (c and pc) or c ~= pc then return nil end
	return wx - px, wy - py
end

function V.DistanciaDestino()
	local dn, dw = V.Desfase()
	if not dn then return nil end
	return sqrt(dn * dn + dw * dw)
end

-- Otro lugar de lo que hace falta (un área con varios `spots` o, desde la 1.7.1, cualquier bicho u objeto de la meta): lo
-- decide la guía. V.HayOtroPunto() -> bool, sin mover nada.
function V.HayOtroPunto()
	local t = actual
	if not t then return false end
	if t.spots then return true end
	local G = deGuia(t)
	local f = G and G.HayOtroPunto
	if type(f) ~= "function" then return false end
	local ok, si = pcall(f, t)
	return ok and si and true or false
end
function V.OtroPunto(i)
	local t = actual
	if not t then return false end
	local G = deGuia(t)

	local f = G and G.OtroPunto
	if type(f) ~= "function" then return false end
	local ok, si = pcall(f, t, i)
	return ok and si and true or false
end

-- Un viaje: un punto puesto a mano que termina al llegar (o al entrar o salir de
-- una mazmorra, con termina = "instance"; nunca solo con "follow": seguir a alguien
-- de la manada, que se mueve); la flecha vuelve entonces a la guía.
local TERMINA = { instance = "instance", follow = "follow" }
local function enInstancia()
	local Cl = P.Cl()
	return Cl and Cl.EnInstancia and Cl.EnInstancia() and true or false
end

function V.Empezar(t, nombre, etiqueta, termina)
	if not (t and t == propio and actual == propio) then return nil end
	viaje = { target = t, name = nombre or t.label, label = etiqueta, ends = TERMINA[termina] or "arrive",

		inside = enInstancia() }
	if B.Emitir then B.Emitir("NAV_TRIP", viaje) end
	return viaje
end

function V.ViajeActual()
	if viaje and not (propio and viaje.target == propio and actual == propio) then viaje = nil end
	return viaje
end

function V.Terminar(llegaste)
	local v = V.ViajeActual()
	if not v then return false end
	viaje = nil
	V.Soltar()
	if B.Escribir then
		B.Escribir(llegaste and format(P.T("En %s: la flecha vuelve a la guía."), tostring(v.name or "")) or P.T("La flecha vuelve a la guía."))
	end
	if B.Emitir then B.Emitir("NAV_TRIP", nil) end
	return true
end

function V.VolverALaGuia()
	if V.Terminar() then return true end
	if not (propio and actual == propio) then return false end
	V.Soltar()
	if B.Escribir then B.Escribir(P.T("La flecha vuelve a la guía.")) end
	return true
end

-- Tras una pantalla de carga o un cambio de zona: el viaje a una mazmorra
-- termina al cruzar su portal (entrar, o salir si empezó adentro).
if B.Evento then
	local function situacion()
		local v = V.ViajeActual()
		if v and v.ends == "instance" and enInstancia() ~= v.inside then V.Terminar(true) end
	end
	for _, ev in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA" }) do B.Evento(ev, situacion) end
end

-- (para el banco: todo de vuelta a como al entrar)
function P.OlvidarDestino()
	guia, propio, sostenido, viaje, actual, apartado = nil, nil, nil, nil, nil, false
end

-- V.Tramos(): en Seguir.lua (1.4.9, E): los tramos que sigue la flecha, los de Alfa primero.

---------------------------------------------------------------------------
-- Distancias como las lee el jugador (nav.distanceUnit: yardas o metros)
---------------------------------------------------------------------------
local YARDA = 0.9144
function V.Distancia(yardas, op)
	yardas = P.Numero(yardas)
	if not yardas then return "" end
	local T = P.T
	local paso = op and op.round or op and op.redondeo or 1
	local unidad = B.Ajuste and B.Ajuste("nav.distanceUnit")
	if unidad == "metres" then
		local m = yardas * YARDA
		local n = floor(m / paso + 0.5) * paso
		if n >= 1000 then return format(T("%.1f km"), m / 1000) end
		return format(T("%d m"), n)
	end
	if op and op.compact and yardas >= 1000 then return format(T("%.1fk yd"), yardas / 1000) end
	return format(T("%d yd"), floor(yardas / paso + 0.5) * paso)
end

-- Un texto en el idioma del jugador (la clave en español; el inglés en Textos.lua).
local textos
function P.T(es)
	if type(es) ~= "string" then return es end
	local N = rawget(_G, "AlfaNucleo")
	if not textos and type(N) == "table" and type(N.Textos) == "function" then textos = N.Textos(V.EN or {}) end
	if textos then return textos[es] or es end
	local loc = GetLocale and GetLocale() or "esMX"
	if loc == "esMX" or loc == "esES" then return es end
	return (V.EN and V.EN[es]) or es
end

---------------------------------------------------------------------------
-- Lo que costó (para /alfa viaje y el banco)
---------------------------------------------------------------------------
function V.Medidas()
	local m = P.medidas
	return { ruta = m.ruta, estimar = m.estimar, cargar = m.cargar, red = m.red, caminos = m.caminos, nodos = m.nodos }
end
