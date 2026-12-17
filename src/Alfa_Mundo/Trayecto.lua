-- Alfa - Mundo: tu camino en el mapa de Alfa (toxic3000 / La Jauría). GPL-3.0.
--
-- (1.2.1) Sobre el arte y bajo los pines del mapa continuo:
--   * la ruta de la flecha (1.5.0: la de Alfa, N.Viaje.Trazos: cada tramo con
--     sus puntos en yardas, la caminata por la red a pie de Alfa, el vuelo por
--     sus escalas), empezando donde vas, con su estilo (nav.lineStyle: la línea
--     o los puntos) y su grosor (nav.lineWidth);
--   * mientras vuelas en grifo, el vuelo que tomaste, por sus escalas, de donde
--     vas hasta donde aterrizas;
--   * el destino, con un aro que late, y arriba a la izquierda una ficha:
--     a dónde vas y cuánto falta (por el camino y en tiempo). Clic: el mapa
--     muestra todo el camino, de ti al destino.
--
-- 1.5.0: el dibujo es propio (antes las líneas y su pintor venían del motor):
-- cada tramo se pasa a la vista una vez por dibujo, se salta lo que cae fuera
-- de la ventana (más MARGEN), y cada pedazo es una línea con su contorno debajo
-- o una fila de puntos. Se redibuja al mover el mapa, al cambiar la ruta o el
-- estilo, y unas veces por segundo si te mueves. Los caminos solo se rearman
-- cuando la ruta de la flecha cambia (su versión), y lo que mide cada uno
-- (yardas acumuladas) se guarda con esa versión (C51).
--
-- Interruptores: la línea, la capa "Línea de la ruta" (nav.routeLines); el
-- vuelo, "Tu vuelo en el mapa" (mundo.vueloEnMapa). Con Alfa oculto no se
-- dibuja nada.
--
--   Tr.Crear(vista)  Tr.Colocar(cu, cv, k, vw, vh, z)  Tr.Latido()  Tr.Encuadre()
--   Tr.Caminos() -> { camino, ... }, vuelo   camino = { kind, n, c = {}, x = {}, y = {}, later, clave }
--   Tr.Camino(kind, puntos, later, clave) -> camino   (puntos = { { c, x, y }, ... })
--   Tr.Falta(caminos, c, x, y, esVuelo) -> yardas   Tr.Meta() -> c, x, y, nombre, esVuelo
--   Tr.AVista(c, wx, wy) -> x, y   Tr.Proyecciones()   Tr.Ranura(slot) -> id, nombre   Tr.AlTomar(slot)
--
-- 1.5.5 (el mapa en vivo, pedido de Toxic): la línea arranca siempre en tu marca (el mismo
-- punto que dibuja Marcas.lua con Geo.Jugador, también dentro de una ciudad con mapa propio)
-- y se recorta desde ahí al pedazo del camino más cercano aunque estés lejos de él; el
-- primer pedazo sigue a tu marca en cada cuadro (Tr.MoverInicio, desde Mc.MoverYo). La ruta se
-- rearma cuando la flecha rehace su camino (la clave lleva dónde empieza, no solo cuántos
-- puntos tiene). La ficha dice lo mismo que la flecha: la distancia y el tiempo de su última
-- muestra (N.Viaje.Muestra: lo que queda del camino), Tr.ComoLaFlecha().

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = N.Textos(M.EN)
local Geo, Lz = M.Geo, M.Lienzo

local type, ipairs, pairs, pcall, tonumber, min, max, floor, sqrt = type, ipairs, pairs, pcall, tonumber, math.min, math.max, math.floor, math.sqrt
local format = string.format

local Tr = {}
M.Trayecto = Tr

local RUTA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\Ruta\\"
local PUNTO, SUAVE, ARO = RUTA .. "punto", RUTA .. "linea-suave", RUTA .. "aro"
local ALFA_CONTORNO, ALFA_SUAVE = 0.5, 0.75
local MARGEN = 40           -- unidades de la vista que se dibujan fuera de ella
local ALCANCE = 150         -- yardas: el camino a pie empieza en ti si estás así de cerca de un pedazo
local ALCANCE_VUELO = 250   -- yardas: el vuelo
local MOVIDO = 4            -- yardas que te mueves antes de volver a dibujar
local DESPEGUE = 20         -- segundos tras elegir el vuelo en que aún se espera despegar
local VIGENCIA = 3600       -- un vuelo guardado vale una hora (un /reload en el aire)
-- Radio (unidades) sin puntos junto a una parada, al destino y a tu marca. 1.8.1 (punto 5): el aro de la meta mide 30
-- (radio 15) y un punto 6: con 10 los puntos se metían bajo el aro; bajo tu marca, igual.
local HUECO_PARADA, HUECO_META, HUECO_YO = 6, 18, 9
local FICHA_MAX = 380       -- ancho máximo de la ficha
local TOPE_TRAZOS = 700     -- pedazos por continente, a lo más
local GROSOR = { 2, 8, 4 }  -- mínimo, máximo y de fábrica de nav.lineWidth
local REVISAR_RUTA = 2      -- s: cada cuánto se mira si la caminata de la flecha ya tiene su camino
-- Colores del tema por tipo de tramo (cambian con el modo para daltonismo).
local TOKEN = { walk = "routeWalk", flight = "routeFlight", boat = "routeBoat", zeppelin = "routeZeppelin", tram = "routeTram", lift = "routeTram" }
-- Los tramos de N.Viaje que se dibujan (portal, piedra y hechizos te llevan al momento: sin línea).
local DIBUJA = { walk = "walk", fly = "flight", flight = "flight", boat = "boat", zeppelin = "zeppelin", tram = "tram", lift = "lift" }
-- nav.dotColor: un solo color para lo que se camina.
local TINTES = { white = { 1, 1, 1 }, cyan = { 0.25, 0.88, 1 }, magenta = { 1, 0.35, 0.85 } }

local raiz, vista
local duenos = {}          -- continente del juego -> marco con sus líneas
local colores, debajo = {}, { 0.02, 0.03, 0.06 }
for kind in pairs(TOKEN) do colores[kind] = { 1, 1, 1 } end
local paleta = colores
local revision, dibujada = 0, -1
local ultimo = {}          -- c, x, y de tu posición en el último dibujo
local progreso = {}        -- clave del camino -> índice del punto que sigue
local nProgreso = 0       -- (1.5.1: cuántas claves guarda; se poda, ver avanzar)
local largos = {}          -- clave del camino -> { version, n, [i] = yardas acumuladas } (C51)
local ficha, aro

local function cambio() revision = revision + 1 end
Tr.Cambio = cambio

---------------------------------------------------------------------------
-- Datos
---------------------------------------------------------------------------

local function oculto() return N.Oculto and N.Oculto() or false end

local function legible(v)
	if N.Secreto(v) then return nil end
	return v
end

-- Tu posición en yardas: c, wx, wy (nil sin ella o si es secreta).
local function yo()
	local C = N.Cliente
	if not (C and type(C.PosicionJugador) == "function") then return nil end
	local ok, c, x, y = pcall(M.MiMundo) -- (1.5.6, R8: una vez por cuadro)
	if not ok then return nil end
	c, x, y = legible(c), legible(x), legible(y)
	if type(c) ~= "number" or type(x) ~= "number" or type(y) ~= "number" then return nil end
	return c, x, y
end

local function enElAire()
	local C = N.Cliente
	return C and C.EnVuelo and C.EnVuelo() and true or false
end

-- Cada continente del mapa continuo: de yardas a unidades del lienzo.
--   x = x0 + (wy - ya) / dy * cw,  y = y0 + (wx - xa) / dx * ch
local proy = {}            -- c del juego -> proyección
local function proyecciones()
	if next(proy) then return proy end
	local C = N.Cliente
	if not (C and type(C.MapaAMundo) == "function") then return proy end
	local W, H = Lz.Tamano()
	for _, cont in ipairs(Geo.Continentes()) do
		local l, r, t, b = Geo.Rect(cont)
		local ok1, c1, xa, ya = pcall(C.MapaAMundo, cont, 0, 0)
		local ok2, c2, xb, yb = pcall(C.MapaAMundo, cont, 100, 100)
		if l and ok1 and ok2 and c1 ~= nil and c1 == c2 and type(xa) == "number" and type(ya) == "number"
			and type(xb) == "number" and type(yb) == "number" and xa ~= xb and ya ~= yb then
			proy[c1] = { c = c1, xa = xa, ya = ya, dx = xb - xa, dy = yb - ya, x0 = l * W, y0 = t * H, cw = (r - l) * W, ch = (b - t) * H }
		end
	end
	return proy
end
Tr.Proyecciones = proyecciones

-- Un punto en yardas en la vista de ahora (unidades desde su esquina).
local function aVista(c, wx, wy)
	local p = proyecciones()[c]
	local a = Lz.Ahora()
	if not (p and a and a.k and a.ox) then return nil end
	local lx = p.x0 + (wy - p.ya) / p.dy * p.cw
	local ly = p.y0 + (wx - p.xa) / p.dx * p.ch
	return a.ox + lx * a.k, a.oy + ly * a.k
end
Tr.AVista = aVista

-- 1.5.5: dónde está tu marca en la vista (Marcas.lua la pone con Geo.Jugador: tu mapa de
-- ahora, también el de una ciudad dentro de otra zona). -> x, y | nil
local yoVista = {}
function Tr.YoEnVista()
	local a = Lz.Ahora()
	if not (a and a.k and a.ox and Geo and Geo.Jugador) then return nil end
	local ok, u, v = pcall(Geo.Jugador)
	if not (ok and type(u) == "number" and type(v) == "number") then return nil end
	local W, H = Lz.Tamano()
	return a.ox + u * W * a.k, a.oy + v * H * a.k
end

-- Yardas en el mundo continuo (0..1), para encuadrar.
local function aMundo(c, wx, wy)
	local p = proyecciones()[c]
	if not p then return nil end
	local W, H = Lz.Tamano()
	return (p.x0 + (wy - p.ya) / p.dy * p.cw) / W, (p.y0 + (wx - p.xa) / p.dx * p.ch) / H
end

-- Un camino: kind, puntos { { c, x, y }, ... }; later = no es el tramo de ahora.
function Tr.Camino(kind, puntos, later, clave)
	local p = { kind = kind, c = {}, x = {}, y = {}, n = 0, later = later and true or false, clave = clave }
	for _, q in ipairs(puntos) do
		p.n = p.n + 1
		p.c[p.n], p.x[p.n], p.y[p.n] = q[1], q[2], q[3]
	end
	if not p.clave then
		p.clave = format("%s:%d:%.0f:%.0f", tostring(kind), p.n, p.x[1] or 0, p.y[p.n] or 0)
	end
	return p
end

---------------------------------------------------------------------------
-- El vuelo que tomaste
---------------------------------------------------------------------------

local vuelo -- { path, nombre, c, wx, wy (aterrizaje), t (GetTime al elegir), enAire, despegue, nodos }

-- 1.4.9: el nodo y el nombre de una ranura del mapa de vuelo, del juego
-- (C_TaxiMap.GetAllTaxiNodes da el id; TaxiNodeName, el nombre). -> id | nil, nombre | nil
local function ranura(slot)
	local id, nombre
	local mapa = GetTaxiMapID and legible(GetTaxiMapID())
	local T = rawget(_G, "C_TaxiMap")
	if mapa and T and T.GetAllTaxiNodes then
		local ok, lista = pcall(T.GetAllTaxiNodes, mapa)
		for _, info in ipairs(ok and type(lista) == "table" and lista or {}) do
			if type(info) == "table" and legible(info.slotIndex) == slot then
				id, nombre = legible(info.nodeID), legible(info.name)
				break
			end
		end
	end
	if not nombre and TaxiNodeName then
		nombre = legible(TaxiNodeName(slot))
		if nombre == "" then nombre = nil end
	end
	return tonumber(id), type(nombre) == "string" and nombre or nil
end
Tr.Ranura = ranura

local function nodoDe(slot)
	local Nav = N.Viaje
	if not (slot and Nav and Nav.Nodo) then return nil end
	local ok, id, nombre = pcall(ranura, slot)
	if not ok then return nil end
	local t = id and Nav.Nodo(id)
	if type(t) ~= "table" or not (t.c and t.wx and t.wy) then return nil end
	return id, t.c, t.wx, t.wy, type(nombre) == "string" and nombre or nil
end

local function corto(nombre)
	if type(nombre) ~= "string" or nombre == "" then return nil end
	return nombre:match("^([^,]+),") or nombre
end

local function armarVuelo(pts, nodos, nombre)
	if #pts < 2 then return nil end
	local fin = pts[#pts]
	return {
		path = Tr.Camino("flight", pts, false, "vuelo:" .. tostring(nodos[1]) .. ":" .. tostring(nodos[#nodos])),
		nombre = corto(nombre), c = fin[1], wx = fin[2], wy = fin[3], pts = pts, nodos = nodos,
	}
end

local function guardarVuelo()
	local d = N.DatosPersonaje("mundo")
	if vuelo then
		d.vuelo = { pts = vuelo.pts, nodos = vuelo.nodos, nombre = vuelo.nombre, t = time and time() or 0 }
	else
		d.vuelo = nil
	end
end

local function soltarVuelo()
	if not vuelo then return end
	vuelo = nil
	guardarVuelo()
	cambio()
end

-- Al elegir el destino en el mapa de vuelo (TakeTaxiNode, enganchado, nunca
-- reemplazado): sus escalas con GetNumRoutes y TaxiGetNodeSlot.
local function alTomar(slot)
	slot = tonumber(slot)
	if not slot then return end
	vuelo = nil
	local pts, nodos = {}, {}
	local function poner(s)
		local id, c, wx, wy = nodoDe(s)
		if not id then return false end
		pts[#pts + 1], nodos[#nodos + 1] = { c, wx, wy }, id
		return true
	end
	local tramos = GetNumRoutes and tonumber(legible(GetNumRoutes(slot))) or 0
	local bien = true
	if tramos >= 1 and TaxiGetNodeSlot then
		bien = poner(TaxiGetNodeSlot(slot, 1, true))
		for i = 1, tramos do bien = bien and poner(TaxiGetNodeSlot(slot, i, false)) end
	else
		-- Sin los tramos: del maestro de vuelo donde estás al destino.
		local actual
		if NumTaxiNodes and TaxiNodeGetType then
			for i = 1, NumTaxiNodes() or 0 do
				if TaxiNodeGetType(i) == "CURRENT" then actual = i break end
			end
		end
		bien = actual and poner(actual) and poner(slot) or false
	end
	local _, _, _, _, nombre = nodoDe(slot)
	if bien then
		vuelo = armarVuelo(pts, nodos, nombre)
		if vuelo then vuelo.t = GetTime and GetTime() or 0 end
	end
	guardarVuelo()
	cambio()
end
Tr.AlTomar = alTomar

if TakeTaxiNode and hooksecurefunc then
	hooksecurefunc("TakeTaxiNode", function(slot)
		local ok, err = pcall(alTomar, slot)
		if not ok and N.AnotarError then N.AnotarError("Alfa_Mundo: " .. tostring(err)) end
	end)
end

local function despego()
	if vuelo and not vuelo.enAire then
		vuelo.enAire, vuelo.despegue = true, GetTime and GetTime() or 0
		cambio()
	end
end

-- Despegó, aterrizó o nunca subió.
local function vigilarVuelo()
	if not vuelo then return end
	if enElAire() then
		despego()
	elseif vuelo.enAire or (GetTime and GetTime() or 0) - (vuelo.t or 0) > DESPEGUE then
		soltarVuelo()
	end
end

-- Al despegar y al aterrizar el juego te quita y te devuelve el control (aunque el
-- mapa esté cerrado: vigilarVuelo solo corre con el mapa abierto).
N.Evento("PLAYER_CONTROL_LOST", function() if vuelo then N.Despues(0.5, function() if enElAire() then despego() end end) end end)
N.Evento("PLAYER_CONTROL_GAINED", function() if vuelo and vuelo.enAire and not enElAire() then soltarVuelo() end end)

-- Un /reload en el aire: el vuelo guardado sigue si es reciente y sano.
N.AlConectar(function()
	local d = N.DatosPersonaje("mundo")
	local g = d.vuelo
	local sano = type(g) == "table" and type(g.pts) == "table" and type(g.nodos) == "table" and #g.pts >= 2
	if sano then
		for _, p in ipairs(g.pts) do
			if type(p) ~= "table" or type(p[1]) ~= "number" or type(p[2]) ~= "number" or type(p[3]) ~= "number" then sano = false break end
		end
	end
	local ahora = time and time() or 0
	if sano and enElAire() and ahora - (tonumber(g.t) or 0) < VIGENCIA then
		vuelo = armarVuelo(g.pts, g.nodos, g.nombre)
		if vuelo then
			-- (cuánto llevas en el aire: desde que lo elegiste, lo guardado)
			local hace = ahora - (tonumber(g.t) or ahora)
			vuelo.enAire, vuelo.t = true, GetTime and GetTime() or 0
			vuelo.despegue = vuelo.t - max(0, hace)
		end
	else
		d.vuelo = nil
	end
end)

local function vueloVisible()
	return vuelo ~= nil and N.Ajuste("mundo.vueloEnMapa") ~= false and not oculto()
end

---------------------------------------------------------------------------
-- La ruta de la flecha (N.Viaje.Trazos), armada una vez por versión de la ruta
---------------------------------------------------------------------------

local ruta = { firma = nil, caminos = nil, mirada = -100 }

local function versionRuta()
	local V = N.Viaje
	local S = V and V.Seguimiento and V.Seguimiento()
	return type(S) == "table" and S.version or nil
end

-- 1.5.6 (R5, C1): lo que cambia la ruta sin mirarla: su versión, el tramo de ahora y el
-- camino a pie que halló la flecha (una tabla nueva cada vez). -> version, camino, tramo, aPie
-- (aPie: sin saber el tramo, o el de ahora se camina y la flecha aún no halla su camino:
-- puede llegar después, y entonces se mira cada REVISAR_RUTA s).
-- 1.5.8 (una sola verdad): y la versión de lo que sigue la flecha (N.Viaje.CaminoVersion: sube
-- con cada camino nuevo, aunque la tabla del viaje sea la misma). Antes la flecha metía cada camino
-- nuevo en la misma tabla y la línea se quedaba con el primero: en la captura de Toxic, la flecha
-- por los Senderos (4 384 yd) y la línea por la red de los bots (29 982 yd). Con ALFA_VIAJE_CAMINO
-- (abajo) se redibuja en el mismo cuadro.
local function versionCamino()
	local V = N.Viaje
	local f = V and V.CaminoVersion
	return type(f) == "function" and f() or nil
end
local function firmaRuta()
	local V = N.Viaje
	local S = V and V.Seguimiento and V.Seguimiento()
	if type(S) ~= "table" then return nil end
	local leg = type(S.legs) == "table" and S.legs[S.ci] or nil
	local aPie = type(leg) ~= "table" or (leg.kind == "walk" and S.camino == nil)
	return S.version, S.camino, S.ci, aPie, versionCamino()
end

local function leerTrazos()
	local V = N.Viaje
	if not (V and type(V.Trazos) == "function") then return nil end
	local ok, trazos = pcall(V.Trazos)
	if not (ok and type(trazos) == "table" and #trazos > 0) then return nil end
	return trazos
end

-- La clave de un tramo: la versión, cuál es, cuántos puntos y dónde empieza y acaba
-- (1.5.5: cuando la flecha rehace su camino con los mismos puntos, antes la ruta del
-- mapa se quedaba con el viejo). Sin armar nada (1.5.6: antes se armaba la ruta entera
-- para saber si cambió).
local function claveTramo(ver, i, pts)
	local n = math.floor((#pts - 1) / 2)
	return format("ruta:%s:%d:%d:%.0f:%.0f:%.0f:%.0f", tostring(ver), i, n,
		pts[2] or 0, pts[3] or 0, pts[#pts - 1] or 0, pts[#pts] or 0)
end

-- La clave del primer tramo que se dibuja | nil
local function primeraClave(trazos, ver)
	for i, t in ipairs(trazos or {}) do
		local pts = t.puntos
		if DIBUJA[t.kind] and type(pts) == "table" and #pts >= 5 then return claveTramo(ver, i, pts) end
	end
	return nil
end

local function armarRuta(trazos, ver)
	if not trazos then return nil end
	local out = {}
	for i, t in ipairs(trazos) do
		local kind = DIBUJA[t.kind]
		local pts = t.puntos
		if kind and type(pts) == "table" and #pts >= 5 then
			local c, lista = pts[1], {}
			for k = 2, #pts - 1, 2 do lista[#lista + 1] = { c, pts[k], pts[k + 1] } end
			-- 1.8.1: el último punto, en su continente (un barco a otro continente: su muelle de llegada está allá;
			-- antes se dibujaba aquí, tierra adentro). Lo que cruza de un continente a otro no lleva raya.
			local fin = tonumber(t.fin)
			if fin and #lista > 0 then lista[#lista][1] = fin end
			local p = Tr.Camino(kind, lista, not t.actual, claveTramo(ver, i, pts))
			-- 1.5.8: la caminata que sigue la flecha (su versión): la línea sale de ti hacia el punto
			-- que ella dice (avanzar); mientras busca, tenue
			p.flecha, p.buscando = t.flecha, t.buscando and true or nil
			out[#out + 1] = p
		end
	end
	return out
end

local function rutaVisible()
	if not N.Ajuste("nav.routeLines") or oculto() then return nil end
	local V = N.Viaje
	if not (V and V.DestinoActual and V.DestinoActual()) then return nil end
	-- Se mira solo si la ruta cambió (su versión, el tramo o el camino que halló la
	-- flecha) o, cada REVISAR_RUTA s, mientras la caminata de ahora espera su camino por
	-- la red a pie (llega después, poco a poco); y se rearma solo si su clave cambió.
	-- 1.5.6 (R5, C1): antes se rearmaba entera cada 2 s aunque nada cambiara (una tabla
	-- por punto: basura en reposo con la flecha encendida).
	local ahora = GetTime and GetTime() or 0
	local ver, camino, tramo, aPie, vc = firmaRuta()
	if ruta.firma ~= ver or ruta.camino ~= camino or ruta.tramo ~= tramo or ruta.vc ~= vc
		or (aPie and ahora - ruta.mirada >= REVISAR_RUTA) or ahora < ruta.mirada then
		ruta.mirada = ahora
		ruta.camino, ruta.tramo = camino, tramo
		local trazos = leerTrazos()
		local v = ver or 0
		local firma = primeraClave(trazos, v)
		Tr.miradas = (Tr.miradas or 0) + 1 -- (para el banco)
		-- (1.5.8: otra versión de lo que sigue la flecha se rearma aunque su clave se parezca)
		if ruta.firma ~= ver or ruta.primera ~= firma or ruta.vc ~= vc then
			Tr.armadas = (Tr.armadas or 0) + 1 -- (para el banco)
			ruta.firma, ruta.primera, ruta.caminos = ver, firma, armarRuta(trazos, v)
			cambio()
		end
		ruta.vc = vc
	end
	return ruta.caminos
end

-- Lo que se dibuja, en orden: el vuelo (si vas en uno) y la ruta. Con el
-- vuelo, el tramo de vuelo de la ruta que va ahora sobra: es el mismo.
local lista = {}
local function caminos()
	for i = #lista, 1, -1 do lista[i] = nil end
	local v = vueloVisible() and vuelo or nil
	if v then lista[1] = v.path end
	local r = rutaVisible()
	if r then
		for _, p in ipairs(r) do
			if not (v and p.kind == "flight" and not p.later) then lista[#lista + 1] = p end
		end
	end
	return lista, v
end
Tr.Caminos = caminos

-- El destino: mientras vas en grifo, donde aterrizas; si no, el de la flecha.
-- -> c, wx, wy, nombre, esVuelo
local function meta()
	local v = vueloVisible() and vuelo or nil
	if v then return v.c, v.wx, v.wy, v.nombre, true end
	local r = rutaVisible()
	local Nav = N.Viaje
	if r and Nav and Nav.MundoDestino then
		local c, x, y = Nav.MundoDestino()
		if c and x and y then
			local t = Nav.DestinoActual()
			local nombre = type(t) == "table" and type(t.label) == "string" and t.label or nil
			return c, x, y, nombre, false
		end
	end
	return nil
end
Tr.Meta = meta

-- C51: yardas a lo largo de un camino, acumuladas por punto, guardadas con su
-- clave (que lleva la versión de la ruta): una ruta nueva no lee lo de otra.
local nLargos = 0
local function acumulado(path)
	local clave = path.clave or path
	local a = largos[clave]
	if a and a.n == path.n and a.de == path then return a end
	if nLargos > 64 then
		for k in pairs(largos) do largos[k] = nil end
		nLargos = 0
	end
	a = { n = path.n, de = path, [1] = 0 }
	local cs, xs, ys = path.c, path.x, path.y
	for i = 2, path.n do
		local d = 0
		if cs[i] == cs[i - 1] then
			local dx, dy = xs[i] - xs[i - 1], ys[i] - ys[i - 1]
			d = sqrt(dx * dx + dy * dy)
		end
		a[i] = a[i - 1] + d
	end
	if not largos[clave] then nLargos = nLargos + 1 end
	largos[clave] = a
	return a
end
Tr.Acumulado = acumulado

-- Lo que falta por el camino, en yardas, desde (c, x, y). En el aire, solo
-- el vuelo: la ficha habla de donde aterrizas.
local soloVuelo = {}
local function falta(caminosAhora, c, x, y, esVuelo)
	if esVuelo and caminosAhora[1] then
		soloVuelo[1] = caminosAhora[1]
		caminosAhora = soloVuelo
	end
	local total = 0
	for i, path in ipairs(caminosAhora) do
		local a = acumulado(path)
		local desde = 1
		if i == 1 then
			local k = progreso[path.clave]
			if k and c and path.c[k] == c then
				local dx, dy = path.x[k] - x, path.y[k] - y
				total = total + sqrt(dx * dx + dy * dy)
				desde = k
			elseif c and path.c[1] == c then
				local dx, dy = path.x[1] - x, path.y[1] - y
				total = total + sqrt(dx * dx + dy * dy)
			end
		end
		total = total + (a[path.n] or 0) - (a[desde] or 0)
	end
	return total
end
Tr.Falta = falta

-- Segundos que faltan. El vuelo: lo que dura (medido o estimado, N.Viaje) menos
-- lo que llevas en el aire. La ruta: lo mismo que dice la flecha.
local function segundos(esVuelo)
	local V = N.Viaje
	if not V then return nil end
	if esVuelo then
		local v = vuelo
		if not (v and v.nodos and V.TiempoVuelo) then return nil end
		local s = V.TiempoVuelo(v.nodos[1], v.nodos[#v.nodos])
		if type(s) ~= "number" then return nil end
		local llevas = v.despegue and ((GetTime and GetTime() or 0) - v.despegue) or 0
		return max(0, s - llevas)
	end
	local S = V.Seguimiento and V.Seguimiento()
	if type(S) == "table" and S.Active and S.Active() and S.Remaining and S.CurrentLeg then
		local leg = S.CurrentLeg()
		local c, x, y = yo()
		local dist
		if leg and leg.kind == "walk" and leg.to and c and leg.to.c == c then
			local dx, dy = leg.to.wx - x, leg.to.wy - y
			dist = sqrt(dx * dx + dy * dy)
		end
		local ok, s = pcall(S.Remaining, dist)
		if ok and type(s) == "number" and s >= 0 and s < 36000 then return s end
		return nil
	end
	local d = V.DistanciaDestino and V.DistanciaDestino()
	local vel = V.Velocidad and V.Velocidad()
	if type(d) == "number" and type(vel) == "number" and vel > 0 then return d * (V.RODEO or 1.25) / vel end
	return nil
end

---------------------------------------------------------------------------
-- 1.5.5: lo que dice la flecha. La ficha no calcula su propia distancia (antes
-- sumaba los tramos del dibujo y decía otra cosa que la flecha: 2350 yd contra
-- 2494): toma la última muestra de la flecha (N.Viaje.Muestra: lo que queda del
-- camino que sigue, por la red a pie si la hay) y el tiempo como ella
-- (Seguimiento.Remaining con esa distancia). Si N.Viaje da V.UltimaMuestra, esa; si
-- no, se envuelve V.Muestra para anotar lo que devolvió (pasa todo igual, nada más).
---------------------------------------------------------------------------
Tr.MUESTRA_VIGENTE = 2 -- s: una muestra más vieja ya no vale (la flecha escondida no muestrea)
local flecha = { t = -100 }
local envoltura

local function anotar(est, dist, a, dn, dw, medido, ...)
	flecha.t = GetTime and GetTime() or 0
	flecha.est, flecha.dist, flecha.medido = est, dist, medido
	return est, dist, a, dn, dw, medido, ...
end

local envueltas = setmetatable({}, { __mode = "k" }) -- (las envolturas: nunca se envuelve una envoltura)
local function envolverMuestra()
	local V = N.Viaje
	if type(V) ~= "table" or type(V.UltimaMuestra) == "function" then return end
	local actual = rawget(V, "Muestra")
	if type(actual) ~= "function" or envueltas[actual] then return end
	local orig = actual
	envoltura = function(...) return anotar(orig(...)) end
	envueltas[envoltura] = true
	V.Muestra = envoltura
end
Tr.EnvolverMuestra = envolverMuestra
envolverMuestra()

-- -> est, yardas, medido[, segundos] de la última muestra de la flecha (si es reciente) | nil
-- (1.5.5, equipo G: con V.UltimaMuestra, también el tiempo que dice la flecha: número, o
-- false si ella no dice tiempo; las yardas y el tiempo son los que pintó, al mismo ritmo)
local function muestraFlecha()
	local V = N.Viaje
	if type(V) == "table" and type(V.UltimaMuestra) == "function" then
		local ok, est, dist, medido, segs = pcall(V.UltimaMuestra)
		if ok and est then return est, dist, medido, segs end
		return nil
	end
	if (GetTime and GetTime() or 0) - flecha.t > Tr.MUESTRA_VIGENTE then return nil end
	return flecha.est, flecha.dist, flecha.medido
end

-- Lo que dice la flecha, para la ficha: yardas, segundos | nil (la flecha no está caminando).
-- Con tramos después del de ahora (un barco, un vuelo...), las yardas suman lo que miden.
function Tr.ComoLaFlecha(lst)
	local est, dist, medido, deFlecha = muestraFlecha()
	if est ~= "travel" or type(dist) ~= "number" or dist < 0 then return nil end
	local V = N.Viaje
	local yardas = dist
	for _, path in ipairs(lst or {}) do
		if path.later then
			local a = acumulado(path)
			yardas = yardas + (a[path.n] or 0)
		end
	end
	local segs
	local S = V and V.Seguimiento and V.Seguimiento()
	if deFlecha ~= nil then
		-- (1.5.5: el tiempo que dice la flecha, tal cual; false: ella no dice tiempo)
		segs = type(deFlecha) == "number" and deFlecha >= 0 and deFlecha < 36000 and deFlecha or nil
	elseif type(S) == "table" and S.Active and S.Active() and S.Remaining then
		local ok, s = pcall(S.Remaining, dist, medido)
		if ok and type(s) == "number" and s >= 0 and s < 36000 then segs = s end
	else
		local vel = V and V.Velocidad and V.Velocidad()
		if type(vel) == "number" and vel > 0 then segs = dist * (medido and 1 or (V.RODEO or 1.25)) / vel end
	end
	return yardas, segs
end

-- Lo de la ficha: como la flecha; si la flecha no dice nada (en vuelo, un barco, la flecha
-- escondida), lo de antes: el camino dibujado.
local function datosFicha(lst, c, x, y, esVuelo)
	if not esVuelo then
		local yardas, segs = Tr.ComoLaFlecha(lst)
		if yardas then return yardas, segs, true end
	end
	return falta(lst, c, x, y, esVuelo), segundos(esVuelo), false
end

---------------------------------------------------------------------------
-- Pintar: cada pedazo en una línea (con su contorno debajo) o en puntos
---------------------------------------------------------------------------

-- El estilo: "line" o "dots" (los destellos van como línea).
local function estilo()
	local e = N.Ajuste("nav.lineStyle")
	return e == "dots" and "dots" or "line"
end

local function grosor()
	local w = tonumber(N.Ajuste("nav.lineWidth")) or GROSOR[3]
	return max(GROSOR[1], min(GROSOR[2], w))
end

local function dueno(c)
	local d = duenos[c]
	if d then return d end
	d = CreateFrame("Frame", nil, raiz)
	d:EnableMouse(false)
	d:SetAllPoints(raiz)
	d.lineas, d.bordes, d.puntos = {}, {}, {}
	d.x1, d.y1, d.x2, d.y2 = {}, {}, {}, {} -- (dónde va cada línea, en la vista: para el banco)
	d.nLineas, d.nPuntos, d.usadasL, d.usadasP = 0, 0, 0, 0
	duenos[c] = d
	return d
end

local function linea(d, x1, y1, x2, y2, col, ancho, alfa)
	local i = d.nLineas + 1
	if i > TOPE_TRAZOS then return end
	d.nLineas = i
	local l, b = d.lineas[i], d.bordes[i]
	if not l then
		b = d:CreateLine(nil, "ARTWORK", nil, -1)
		l = d:CreateLine(nil, "ARTWORK")
		b:SetTexture(SUAVE)
		l:SetColorTexture(1, 1, 1, 1)
		d.lineas[i], d.bordes[i] = l, b
	end
	-- El contorno: un poco más ancho y largo, difuminado, del color del fondo.
	local dx, dy = x2 - x1, y2 - y1
	local largo = sqrt(dx * dx + dy * dy)
	local ux, uy = 0, 0
	if largo > 0 then ux, uy = dx / largo * ancho * 0.5, dy / largo * ancho * 0.5 end
	b:SetThickness(ancho * 2.2)
	b:SetVertexColor(debajo[1], debajo[2], debajo[3])
	b:SetAlpha(alfa * ALFA_SUAVE)
	b:SetStartPoint("TOPLEFT", d, x1 - ux, -(y1 - uy))
	b:SetEndPoint("TOPLEFT", d, x2 + ux, -(y2 + uy))
	b:Show()
	l:SetThickness(ancho)
	l:SetVertexColor(col[1], col[2], col[3])
	l:SetAlpha(alfa)
	l:SetStartPoint("TOPLEFT", d, x1, -y1)
	l:SetEndPoint("TOPLEFT", d, x2, -y2)
	l:Show()
	d.x1[i], d.y1[i], d.x2[i], d.y2[i] = x1, y1, x2, y2
end

-- 1.5.5: el pedazo que sale de ti sigue a tu marca en cada cuadro (Mc.MoverYo): solo se
-- mueve su punta de salida (y la de su contorno); lo demás, en el latido de siempre.
local function moverSalida(d, i, x1, y1)
	local l, b = d.lineas[i], d.bordes[i]
	local x2, y2 = d.x2[i], d.y2[i]
	if not (l and b and x2) then return end
	local ancho = d.anchoYo or grosor()
	local dx, dy = x2 - x1, y2 - y1
	local largo = sqrt(dx * dx + dy * dy)
	local ux, uy = 0, 0
	if largo > 0 then ux, uy = dx / largo * ancho * 0.5, dy / largo * ancho * 0.5 end
	b:SetStartPoint("TOPLEFT", d, x1 - ux, -(y1 - uy))
	b:SetEndPoint("TOPLEFT", d, x2 + ux, -(y2 + uy))
	l:SetStartPoint("TOPLEFT", d, x1, -y1)
	d.x1[i], d.y1[i] = x1, y1
end

function Tr.MoverInicio(x, y)
	if not (raiz and type(x) == "number" and type(y) == "number") then return end
	for _, d in pairs(duenos) do
		local i = d.desdeYo
		if i and d:IsShown() and i <= d.nLineas and (d.x1[i] ~= x or d.y1[i] ~= y) then moverSalida(d, i, x, y) end
	end
end

local function punto(d, x, y, col, tam, alfa)
	local i = d.nPuntos + 1
	if i > TOPE_TRAZOS then return end
	d.nPuntos = i
	local t = d.puntos[i]
	if not t then
		t = d:CreateTexture(nil, "ARTWORK")
		t:SetTexture(PUNTO)
		d.puntos[i] = t
	end
	t:SetSize(tam, tam)
	t:SetVertexColor(col[1], col[2], col[3])
	t:SetAlpha(alfa)
	t:ClearAllPoints()
	t:SetPoint("CENTER", d, "TOPLEFT", x, -y)
	t:Show()
end

-- Lo que sobró del dibujo anterior se esconde.
local function terminar(d)
	for i = d.nLineas + 1, d.usadasL do d.lineas[i]:Hide() d.bordes[i]:Hide() end
	for i = d.nPuntos + 1, d.usadasP do d.puntos[i]:Hide() end
	d.usadasL, d.usadasP = d.nLineas, d.nPuntos
end

local function limpiar(d)
	d.nLineas, d.nPuntos = 0, 0
	terminar(d)
	d:Hide()
end

local function recolorear()
	for kind, token in pairs(TOKEN) do
		local c = colores[kind]
		local ok, r, g, b = pcall(K.Color, token)
		if ok and type(r) == "number" then c[1], c[2], c[3] = r, g, b end
	end
	local ok, r, g, b = pcall(K.Color, "scrim")
	if ok and type(r) == "number" then debajo[1], debajo[2], debajo[3] = r, g, b end
	local tinte = TINTES[N.Ajuste("nav.dotColor")]
	if tinte then
		paleta = {}
		for kind, c in pairs(colores) do paleta[kind] = kind == "walk" and tinte or c end
	else
		paleta = colores
	end
end

-- ¿El pedazo de (x1, y1) a (x2, y2) cruza la ventana (más MARGEN)?
local function enVista(x1, y1, x2, y2, vw, vh)
	if (x1 < -MARGEN and x2 < -MARGEN) or (x1 > vw + MARGEN and x2 > vw + MARGEN) then return false end
	if (y1 < -MARGEN and y2 < -MARGEN) or (y1 > vh + MARGEN and y2 > vh + MARGEN) then return false end
	return true
end

-- El punto del primer camino que sigue a tu posición (nunca para atrás): el
-- pedazo más cercano a ti de los que quedan adelante, si estás a su alcance;
-- el camino arranca en ti y sigue desde el final de ese pedazo.
local function aSegmento(px, py, ax, ay, bx, by)
	local dx, dy = bx - ax, by - ay
	local l2 = dx * dx + dy * dy
	local t = l2 > 0 and ((px - ax) * dx + (py - ay) * dy) / l2 or 0
	if t < 0 then t = 0 elseif t > 1 then t = 1 end
	local qx, qy = ax + dx * t - px, ay + dy * t - py
	return qx * qx + qy * qy
end

-- 1.5.8: la caminata que sigue la flecha: el punto que ella dice (N.Viaje.CaminoFlecha().sigue, su
-- proyección o su vista recta), no otra cuenta. Así la línea sale de ti hacia donde va la flecha. | nil
local function sigueFlecha(first)
	local v = first.flecha
	if not v or first.later then return nil end
	local V = N.Viaje
	local f = V and V.CaminoFlecha
	local g = type(f) == "function" and f() or nil
	if not (type(g) == "table" and g.version == v) then return nil end
	local k = tonumber(g.sigue)
	if not k or k < 1 then return nil end
	if k > first.n then k = first.n end
	return k
end
Tr.SigueFlecha = sigueFlecha

local function avanzar(lst, c, x, y, esVuelo, sinTope)
	local first = lst[1]
	if not (first and c) then return nil end
	local kFlecha = not esVuelo and first.kind == "walk" and first.c[1] == c and sigueFlecha(first) or nil
	if not (esVuelo or (first.kind == "walk" and not first.later)) then return nil end
	local clave = first.clave or first
	-- 1.5.1: cada ruta nueva trae otra clave (y LineaJuego también pregunta, Tr.Avance): sin
	-- tope crecía toda la sesión. Una clave nueva con muchas guardadas: solo queda la de ahora.
	if progreso[clave] == nil then
		if nProgreso >= 8 then
			for k in pairs(progreso) do progreso[k] = nil end
			nProgreso = 0
		end
		nProgreso = nProgreso + 1
		progreso[clave] = false -- (aún sin avance: false, no un índice)
	end
	-- (1.5.8: lo que dice la flecha manda; se anota también para Tr.Falta)
	if kFlecha then
		progreso[clave] = kFlecha
		return kFlecha
	end
	local desde = progreso[clave] or 1
	local alcance = esVuelo and ALCANCE_VUELO or ALCANCE
	local mejor, md = nil, alcance * alcance
	-- En el primer punto (o aún antes): el camino sale de ahí.
	if first.c[desde] == c then
		local dx, dy = first.x[desde] - x, first.y[desde] - y
		if dx * dx + dy * dy <= md then mejor, md = desde, dx * dx + dy * dy end
	end
	for i = desde, first.n - 1 do
		if first.c[i] == c and first.c[i + 1] == c then
			local d = aSegmento(x, y, first.x[i], first.y[i], first.x[i + 1], first.y[i + 1])
			if d <= md then mejor, md = i + 1, d end
		end
	end
	if mejor and mejor > desde - 1 then progreso[clave] = mejor end
	-- 1.5.5 (el mapa en vivo): lejos del camino (dentro de una ciudad que el camino no pisa,
	-- o la flecha aún no rehace el suyo), la línea igual sale de ti: al pedazo que te queda
	-- más cerca de los que siguen (como la flecha, que va al punto más cercano). No se
	-- guarda: al volver al camino manda lo de siempre.
	if not mejor and sinTope and first.c[desde] == c then
		local md2
		for i = desde, first.n - 1 do
			if first.c[i] == c and first.c[i + 1] == c then
				local ax, ay = first.x[i], first.y[i]
				local d = aSegmento(x, y, ax, ay, first.x[i + 1], first.y[i + 1])
				if not md2 or d < md2 then
					-- (si lo más cercano es la punta de salida del pedazo, de ahí; si no, a su final)
					local ex, ey = x - ax, y - ay
					local ux, uy = first.x[i + 1] - ax, first.y[i + 1] - ay
					mejor, md2 = (ex * ux + ey * uy <= 0) and i or i + 1, d
				end
			end
		end
		if not mejor then mejor = desde end
		return mejor
	end
	return progreso[clave] or nil
end

-- 1.5.1: lo ya caminado del primer camino, para la línea del mapa del juego y del minimapa
-- (LineaJuego.lua): el índice del punto que sigue a tu posición (c, x, y en yardas) | nil.
-- Igual que en el mapa de Alfa: nunca para atrás, y nil si no vas sobre el camino.
function Tr.Avance(lst, c, x, y, esVuelo)
	if type(lst) ~= "table" or not (c and x and y) then return nil end
	local ok, desde = pcall(avanzar, lst, c, x, y, esVuelo)
	return ok and desde or nil
end

local huecoX, huecoY -- (1.8.1, punto 5) tu marca en la vista, al dibujar
local metaX, metaY    -- (1.8.1, punto 5) el aro de la meta en la vista (en vuelo, donde aterrizas)

-- Dibuja un camino en el marco del continente dc: solo sus pedazos de ese continente.
-- 1.8.1 (un solo camino): antes cada marco dibujaba todos los caminos; con una ruta de dos continentes (un barco)
-- la ruta entera salía dos veces, una encima de la otra.
local function trazar(d, dc, path, vw, vh, desde, c, x, y, esUltimo, inicio)
	local col = paleta[path.kind] or paleta.walk
	local ancho = grosor()
	-- (1.5.8: la flecha va derecho buscando su camino: la recta, tenue)
	local alfa = path.later and 0.6 or (path.buscando and 0.45 or 1)
	local puntos = estilo() == "dots"
	local ix, iy -- el punto de partida
	local i0 = 1
	if desde and c == path.c[1] then
		-- 1.5.5: donde está tu marca (inicio), no otra cuenta de tu lugar
		if inicio then ix, iy = inicio[1], inicio[2] else ix, iy = aVista(c, x, y) end
		i0 = desde
	end
	local primera = ix and not puntos and d.nLineas + 1 or nil
	local px, py = ix, iy
	local pc = ix and c or nil
	local finX, finY = aVista(path.c[path.n], path.x[path.n], path.y[path.n])
	local resto = 0 -- (puntos) lo que sobró del último pedazo
	local paso = max(8, ancho * 3)
	local hueco = esUltimo and HUECO_META or HUECO_PARADA
	-- 1.5.8: la línea siempre llega al final (antes se cortaba a los TOPE_TRAZOS pedazos: «no llega a
	-- Tanaris»). Con puntos solo se ponen los que caen en la vista; con línea, si el camino tiene más
	-- puntos que los pedazos que quedan, se toma uno de cada `salto` (y siempre el último).
	local salto = 1
	if not puntos then
		local quedan = TOPE_TRAZOS - d.nLineas
		if quedan > 0 and path.n - i0 > quedan then salto = math.ceil((path.n - i0) / quedan) end
	end
	local xMin, yMin, xMax, yMax = -MARGEN, -MARGEN, vw + MARGEN, vh + MARGEN
	local i = i0
	while i <= path.n do
		local ci = path.c[i]
		local qx, qy = aVista(ci, path.x[i], path.y[i])
		if qx and pc == ci and ci == dc and px and enVista(px, py, qx, qy, vw, vh) then
			if puntos then
				local dx, dy = qx - px, qy - py
				local largo = sqrt(dx * dx + dy * dy)
				local t = resto
				while t < largo do
					local sx, sy = px + dx * t / largo, py + dy * t / largo
					local lejos = not finX or ((sx - finX) ^ 2 + (sy - finY) ^ 2 > hueco * hueco)
					-- (1.8.1, punto 5: nada bajo tu marca ni bajo el aro de la meta)
					if lejos and huecoX and (sx - huecoX) ^ 2 + (sy - huecoY) ^ 2 <= HUECO_YO * HUECO_YO then lejos = false end
					if lejos and metaX and (sx - metaX) ^ 2 + (sy - metaY) ^ 2 <= HUECO_META * HUECO_META then lejos = false end
					if lejos and sx >= xMin and sx <= xMax and sy >= yMin and sy <= yMax then punto(d, sx, sy, col, ancho + 2, alfa) end
					t = t + paso
				end
				resto = t - largo
			else
				linea(d, px, py, qx, qy, col, ancho, alfa)
			end
		end
		-- 1.5.5: el pedazo que sale de ti (lo mueve Tr.MoverInicio con tu marca)
		if primera and i == i0 then
			d.desdeYo = d.nLineas >= primera and primera or nil
			d.anchoYo = ancho
			primera = nil
		end
		px, py, pc = qx, qy, ci
		if i >= path.n then break end
		i = i + salto
		if i > path.n then i = path.n end
	end
end

local vistaAhora = {}

local function dibujar()
	if not raiz then return end
	dibujada = revision
	local a = Lz.Ahora()
	local vw, vh = vistaAhora.vw, vistaAhora.vh
	local lst, v = caminos()
	local c, x, y = yo()
	ultimo.c, ultimo.x, ultimo.y = c, x, y
	if not (a and a.k and a.ox and vw and #lst > 0) then
		for _, d in pairs(duenos) do limpiar(d) end
		Tr.QuitarAro()
		Tr.QuitarFicha()
		return
	end
	local desde = avanzar(lst, c, x, y, v ~= nil, true)
	local ix0, iy0 = Tr.YoEnVista()
	huecoX, huecoY = ix0, iy0
	-- El destino (antes de dibujar: su aro lleva su hueco)
	local mc, mx, my, nombre, esVuelo = meta()
	metaX, metaY = nil, nil
	if mc then metaX, metaY = aVista(mc, mx, my) end
	local inicio = nil
	if ix0 then inicio = yoVista inicio[1], inicio[2] = ix0, iy0 end
	local usados = {}
	for pc in pairs(proyecciones()) do
		local pasa = false
		for _, path in ipairs(lst) do
			for i = 1, path.n do if path.c[i] == pc then pasa = true break end end
			if pasa then break end
		end
		if pasa then
			local d = dueno(pc)
			d.nLineas, d.nPuntos, d.desdeYo = 0, 0, nil
			for i, path in ipairs(lst) do
				trazar(d, pc, path, vw, vh, (i == 1 and desde) or nil, c, x, y, i == #lst, i == 1 and inicio or nil)
			end
			terminar(d)
			d:Show()
			usados[pc] = true
		end
	end
	for pc, d in pairs(duenos) do
		if not usados[pc] then limpiar(d) end
	end
	-- El destino y la ficha.
	local dx, dy
	if mc then dx, dy = aVista(mc, mx, my) end
	if dx and dx >= -20 and dy >= -20 and dx <= vw + 20 and dy <= vh + 20 then
		Tr.PonerAro(dx, dy, esVuelo)
	else
		Tr.QuitarAro()
	end
	if mc then
		local yd, sg, exacto = datosFicha(lst, c, x, y, esVuelo)
		Tr.PonerFicha(nombre, yd, sg, esVuelo, exacto)
	else
		Tr.QuitarFicha()
	end
end

---------------------------------------------------------------------------
-- El destino y la ficha
---------------------------------------------------------------------------

local function crearAro()
	local latir = M.Marcas.Latir
	aro = CreateFrame("Frame", nil, raiz)
	aro:SetSize(30, 30)
	aro:EnableMouse(false)
	aro.fijo = aro:CreateTexture(nil, "ARTWORK")
	aro.fijo:SetTexture(ARO)
	aro.fijo:SetAllPoints()
	aro.pulso = CreateFrame("Frame", nil, aro)
	aro.pulso:SetSize(30, 30)
	aro.pulso:SetPoint("CENTER")
	aro.pulso.t = aro.pulso:CreateTexture(nil, "ARTWORK")
	aro.pulso.t:SetTexture(ARO)
	aro.pulso.t:SetAllPoints()
	latir(aro.pulso, 1, 2.4, 1.6)
	aro.punto = aro:CreateTexture(nil, "OVERLAY")
	aro.punto:SetTexture(PUNTO)
	aro.punto:SetSize(9, 9)
	aro.punto:SetPoint("CENTER")
	aro:Hide()
end

-- El aro del destino: latiendo (fijo con "menos movimiento"). El punto del
-- centro solo con el vuelo: la ruta ya tiene el pin del destino.
function Tr.PonerAro(x, y, esVuelo)
	if not aro then crearAro() end
	local r, g, b = 1, 0.8, 0.3
	local ok, cr, cg, cb = pcall(K.Color, esVuelo and "success" or "accent")
	if ok and type(cr) == "number" then r, g, b = cr, cg, cb end
	aro.fijo:SetVertexColor(r, g, b, 0.9)
	aro.pulso.t:SetVertexColor(r, g, b, 1)
	aro.punto:SetVertexColor(r, g, b, 1)
	aro.punto:SetShown(esVuelo and true or false)
	local Mc = M.Marcas
	local px = Mc and Mc.AlPixel or function(v) return v end
	aro:ClearAllPoints()
	aro:SetPoint("CENTER", raiz, "TOPLEFT", px(x), -px(y))
	aro:Show()
	M.Marcas.Latiendo(aro.pulso)
end

function Tr.QuitarAro()
	if not aro then return end
	if aro.pulso.latido and aro.pulso.latido:IsPlaying() then aro.pulso.latido:Stop() end
	aro:Hide()
end

local function crearFicha()
	ficha = CreateFrame("Button", nil, vista)
	ficha:SetHeight(30)
	ficha:SetFrameLevel(vista:GetFrameLevel() + (Lz.NIVELES or 30) + 120)
	ficha:SetPoint("TOPLEFT", vista, "TOPLEFT", K.ESP.m, -K.ESP.m)
	if M.Marcas and M.Marcas.NoTapar then M.Marcas.NoTapar(ficha) end -- (1.5.0: los nombres de los pines no quedan debajo)
	ficha.caja = K.Caja(ficha, { fondo = "fondo", borde = "linea", corte = K.CORTE.control, alfaFondo = K.OPACIDAD.tarjeta })
	ficha.Icono = K.Icono(ficha, "ic-ruta", 14, "acento")
	ficha.Icono:SetPoint("LEFT", ficha, "LEFT", K.ESP.s + 2, 0)
	ficha.Nombre = K.Texto(ficha, "etiqueta", "texto")
	ficha.Nombre:SetPoint("LEFT", ficha.Icono, "RIGHT", K.ESP.s, 0)
	ficha.Datos = K.Texto(ficha, "numero", "acento")
	ficha.Datos:SetPoint("LEFT", ficha.Nombre, "RIGHT", K.ESP.s, 0)
	ficha:RegisterForClicks("LeftButtonUp")
	ficha:SetScript("OnClick", function()
		if Tr.alVerCamino then Tr.alVerCamino() end
	end)
	K.ConInfo(ficha, L["Tu camino [mapa]"], L["Clic: el mapa muestra todo el camino, de ti al destino."])
	ficha:Hide()
end

local mostrado = {}
-- (1.5.5: exacto = la distancia de la flecha: se escribe como ella, sin redondear)
-- 1.5.6 (R5, C2): con lo mismo que la vez anterior (quieto: la misma muestra de la
-- flecha) no se arma ningún texto: antes, 10 veces por segundo, basura con el mapa quieto.
function Tr.PonerFicha(nombre, yardas, segs, esVuelo, exacto)
	if not ficha then crearFicha() end
	local m = mostrado
	if ficha:IsShown() and m.titulo and m.nombreIn == nombre and m.yardas == yardas and m.segs == segs
		and m.vuelo == esVuelo and m.exacto == exacto then
		return
	end
	m.nombreIn, m.yardas, m.segs, m.exacto = nombre, yardas, segs, exacto
	local titulo = esVuelo and format(L["En vuelo a %s"], nombre or L["tu destino"]) or (nombre or L["Destino"])
	local partes = {}
	if yardas and yardas >= 1 then
		local fmt = N.Viaje and N.Viaje.Distancia
		if exacto and fmt then
			partes[#partes + 1] = fmt(floor(yardas + 0.5))
		else
			partes[#partes + 1] = fmt and fmt(yardas, { round = yardas >= 200 and 10 or 1 }) or format(L["%d yd"], floor(yardas + 0.5))
		end
	end
	if segs then
		-- 1.3.9 (74, área misiones): el tiempo como la flecha y el rastreador («12 min», no «~12:07»).
		local t = N.Duracion and N.Duracion(segs, segs >= 120) or tostring(floor(segs + 0.5))
		partes[#partes + 1] = "~" .. t
	end
	local datos = table.concat(partes, "  \194\183  ")
	if titulo ~= mostrado.titulo or datos ~= mostrado.datos or esVuelo ~= mostrado.vuelo then
		mostrado.titulo, mostrado.datos, mostrado.vuelo = titulo, datos, esVuelo
		K.SetIcono(ficha.Icono, esVuelo and "icon-fly" or "ic-ruta", esVuelo and "exito" or "acento")
		K.Escribir(ficha.Nombre, titulo)
		ficha.Datos:SetText(datos)
		-- El nombre se corta antes de que la ficha pase de FICHA_MAX.
		ficha.Nombre:SetWidth(0)
		local wd = datos ~= "" and (K.AlDia(ficha.Datos):GetStringWidth() or 0) + K.ESP.s or 0
		local libre = FICHA_MAX - (K.ESP.s + 2 + 14 + K.ESP.s) - wd - K.ESP.m
		-- (1.8.1: con 2 px de holgura; justo a su ancho, el juego a veces lo corta con «...» por redondeo)
		local wn = min(math.ceil(K.AlDia(ficha.Nombre):GetStringWidth() or 0) + 2, libre)
		ficha.Nombre:SetWidth(max(20, wn))
		ficha:SetWidth(floor(K.ESP.s + 2 + 14 + K.ESP.s + max(20, wn) + wd + K.ESP.m + 0.5))
	end
	ficha:Show()
end

function Tr.QuitarFicha()
	if ficha then ficha:Hide() end
	mostrado.titulo = nil
end

---------------------------------------------------------------------------
-- Entrada
---------------------------------------------------------------------------

function Tr.Crear(padre)
	if raiz then return raiz end
	vista = padre
	raiz = CreateFrame("Frame", nil, padre)
	raiz:SetAllPoints(padre)
	raiz:EnableMouse(false)
	-- Sobre todas las capas del lienzo y debajo de los pines (Marcas: NIVELES + 10).
	raiz:SetFrameLevel(padre:GetFrameLevel() + (Lz.NIVELES or 30) + 4)
	recolorear()
	K.AlCambiarEstilo(function()
		recolorear()
		mostrado.titulo = nil -- (la ficha se vuelve a pintar con el estilo nuevo)
		cambio()
	end)
	return raiz
end

-- Tras cada cambio de la vista (mover, zoom, tamaño).
function Tr.Colocar(cu, cv, k, vw, vh, z)
	if not raiz then return end
	vistaAhora.cu, vistaAhora.cv, vistaAhora.k, vistaAhora.vw, vistaAhora.vh, vistaAhora.z = cu, cv, k, vw, vh, z
	dibujar()
end

-- Unas veces por segundo con el mapa quieto: si cambió la ruta o el vuelo,
-- o te moviste, se vuelve a dibujar; si no, solo la ficha (el tiempo corre).
function Tr.Latido()
	if not (raiz and vistaAhora.vw) then return end
	envolverMuestra() -- (1.5.5: si alguien cambió V.Muestra, se vuelve a envolver)
	vigilarVuelo()
	rutaVisible() -- (si la ruta cambió, sube la revisión)
	local c, x, y = yo()
	local movido = c ~= ultimo.c or (x and ultimo.x and ((x - ultimo.x) ^ 2 + (y - ultimo.y) ^ 2 >= MOVIDO * MOVIDO))
	if revision ~= dibujada or movido then
		dibujar()
		return
	end
	local mc, _, _, nombre, esVuelo = meta()
	if mc and ficha and ficha:IsShown() then
		local lst = caminos()
		local yd, sg, exacto = datosFicha(lst, c, x, y, esVuelo)
		Tr.PonerFicha(nombre, yd, sg, esVuelo, exacto)
	end
end

-- El rectángulo (0..1 del mundo) de ti y el destino, con el camino: para el
-- clic en la ficha. -> u0, v0, u1, v1 | nil
function Tr.Encuadre()
	local u0, v0, u1, v1
	local function sumar(u, v)
		if not u then return end
		u0, v0 = min(u0 or u, u), min(v0 or v, v)
		u1, v1 = max(u1 or u, u), max(v1 or v, v)
	end
	local c, x, y = yo()
	if c then sumar(aMundo(c, x, y)) end
	local mc, mx, my = meta()
	if mc then sumar(aMundo(mc, mx, my)) end
	local lst = caminos()
	for _, path in ipairs(lst) do
		local paso = max(1, floor(path.n / 40))
		for i = 1, path.n, paso do sumar(aMundo(path.c[i], path.x[i], path.y[i])) end
		sumar(aMundo(path.c[path.n], path.x[path.n], path.y[path.n]))
	end
	if not u0 then return nil end
	return u0, v0, u1, v1
end

-- Para pruebas.
function Tr.Vuelo() return vuelo end
function Tr.Dibujados()
	local n = 0
	for _, d in pairs(duenos) do if d:IsShown() then n = n + d.nLineas + d.nPuntos end end
	return n
end
function Tr.Ficha() return ficha end
function Tr.Aro() return aro end
-- Las líneas dibujadas en un continente: { n, x1, y1, x2, y2 } (unidades de la vista, y hacia abajo).
-- (para el banco) cuántas claves de avance se guardan.
function Tr.CuantosAvances() return nProgreso end
function Tr.Trazos(c)
	local d = duenos[c]
	if not (d and d:IsShown()) then return nil end
	return { n = d.nLineas, x1 = d.x1, y1 = d.y1, x2 = d.x2, y2 = d.y2 }, 0
end

N.Escuchar("ALFA_VIAJE_RUTA", cambio)
-- 1.5.8: la flecha tiene otro camino (o se quedó sin él): la línea lo dibuja en el mismo cuadro.
N.Escuchar("ALFA_VIAJE_CAMINO", cambio)
local MIRAR = {
	["nav.routeLines"] = true, ["nav.lineStyle"] = true, ["nav.lineWidth"] = true, ["nav.dotColor"] = true,
	["nav"] = true, [""] = true, ["mundo.vueloEnMapa"] = true, ["ui.reduceMotion"] = true,
}
N.Escuchar("SETTING_CHANGED", function(path)
	if MIRAR[path] then
		if path == "nav.dotColor" or path == "nav" or path == "" then recolorear() end
		cambio()
	end
end)
