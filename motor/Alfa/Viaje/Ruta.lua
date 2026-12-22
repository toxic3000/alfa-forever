-- Alfa - Viaje: el buscador de rutas propio (1.4.9). toxic3000 / La Jauría. GPL-3.0.
--
-- Dijkstra sobre una red chica que se arma para cada pregunta (~70 puntos):
-- el inicio y el final, los maestros de vuelo de tu facción (los que conoces;
-- uno que no conoces en el continente del inicio o del final se puede caminar y
-- volar desde ahí, nunca volar hacia él), los muelles de barcos, zepelines y el
-- tranvía, los portales que sirven para esta pregunta (los de entrar al lugar
-- del final y los de salir del lugar del inicio; Darnassus siempre), la posada
-- de tu piedra de hogar y los hechizos de viaje de tu clase.
--   a pie: lo que de verdad se camina (1.5.8), a tu velocidad (7 yd/s de fábrica;
--     Ruta() lee la tuya del juego, N.LeerNumero de GetUnitSpeed). De mejor a peor:
--       1. lo que la flecha ya midió por el mapa a pie (V.AnotarCaminata) para esa caminata;
--       2. el costo rápido del buscador, si lo hay (V.CostoCaminar), para las caminatas
--          que salen de ti o llegan al destino;
--       3. la tabla de caminatas medidas fuera del juego por el mapa a pie (Alfa_Viajes/
--          Andar.lua, tools/andar.py) entre maestros de vuelo, muelles, portales, posadas...;
--          un punto cerca de esos lugares toma su rodeo (las yardas de verdad / la recta);
--       4. la recta x1,25 (una caminata corta, o sin nada medido cerca).
--     Nunca dos caminatas seguidas (1.5.8): ir a pie a un maestro de vuelo para seguir a pie
--     al destino no es otro camino (antes, con la caminata directa medida larga, el plan
--     salía «camina al grifo» a 170° del camino). Un plan que no es la caminata directa
--     lleva un vuelo, un barco, un portal, la piedra o un hechizo.
--   vuelo: las yardas del vuelo a 30 yd/s + 2 s por escala, o lo medido al volar
--   barco, zepelín, tranvía: la espera (lo medido de sus salidas, si no la mitad
--     de su período) + el viaje (lo medido, si no un tercio del período)
--   portal: 5 s (la pantalla de carga)
--   piedra de hogar: 15 s, solo si está lista, si el camino sin ella pasa de
--     3 min y ahorra 2 min o más (como siempre); hechizos de clase: 10 s si
--     ahorran 1 min y una quinta parte del camino
-- Nada pesado en combate: en combate solo se contesta lo que ya está guardado.
-- Cada respuesta se guarda 5 s por (celda de 25 yd del inicio, final, lo que
-- sabes); una ráfaga de preguntas en el mismo cuadro tiene un tope de ms
-- (op.presupuesto) y contesta nil, "ocupado" al pasarlo.
--
--   V.Ruta(desde, hasta, op) -> tramos | nil, motivo     (sin nada: de ti al destino de la flecha)
--   V.Estimar(desde, hasta, op) -> segundos | nil, motivo
--     desde/hasta: { c, wx, wy } o { map, x, y, f } (0-100); desde = nil: tú
--     op = { velocidad, piedra (false: sin ella), soloAPie, presupuesto, faccion, conocidos }
--   tramo = { tipo = "pie"|"vuelo"|"barco"|"zepelin"|"tranvia"|"portal"|"piedra"|"hechizo"|"aprendido",
--             kind (como el motor: walk, fly, boat, zeppelin, tram, portal, hearth, teleport),
--             desde, hasta (= from, to: { c, wx, wy }), segundos (= seconds), resto (= rest),
--             yardas, nodos (vuelo: los ids de cada escala), transporte (id), espera, portal (id),
--             hechizo (id), objeto (la piedra: 6948),
--             a pie (1.5.8): recta (yardas en línea recta), medida ("medido"|"rapido"|"tabla"|"recta":
--             de dónde salen sus yardas) }
--   1.5.8 (planificador; contrato en docs/notas-1.5.8/planificador.md):
--   V.Caminata(desde, hasta) -> yardas, medida | nil   lo que se camina de desde a hasta (mismo continente),
--       con lo mismo que usa el plan (sin buscar: al instante). desde = nil: tú.
--   V.AnotarCaminata(c, x1, y1, x2, y2, yardas[, fuente]) -> cambia
--       la flecha halló el camino a pie de (x1, y1) a (x2, y2) y mide `yardas`: el plan lo usa para esa
--       caminata (y las que salen y llegan cerca) durante 10 min. cambia = true si es muy distinto de lo
--       que el plan suponía (vale la pena volver a planear: un vuelo o un barco podría ganar).
--   motivos: "sinDatos" (el paquete no está), "combate", "ocupado", "punto" (no se sabe dónde),
--            "sinRuta" (no hay forma de llegar)

local V, B = AlfaViaje, AlfaBase
local P = V._p

local type, pairs, ipairs, tonumber, rawget, pcall, select = type, pairs, ipairs, tonumber, rawget, pcall, select
local sqrt, floor, huge, max = math.sqrt, math.floor, math.huge, math.max
local format = string.format

local A_PIE = 7            -- yd/s, corriendo sin montura
local VEL_MIN, VEL_MAX = 4, 14
local RODEO = 1.25         -- una línea recta no se camina: x1,25 (sin nada medido)
local VUELO = 30           -- yd/s por la ruta del grifo
local ESCALA = 2           -- s por escala (despegar, aterrizar)
local PORTAL = 5           -- s: la pantalla de carga
local PIEDRA, PIEDRA_AHORRO, PIEDRA_MINIMO = 15, 120, 180
-- 1.5.9: lo que pesa subirse a un grifo (hablarle al maestro, escoger, bajarte): no cuenta como tiempo, pero un
-- vuelo que ahorra menos que esto no vale la pena y se camina.
local SUBIR = 30
local HECHIZO, HECHIZO_AHORRO, HECHIZO_PARTE = 10, 60, 0.2
local VIAJE_PERIODO = 0.33 -- el viaje de un barco: un tercio de su período (si nadie lo midió)
local CORTO = 15           -- yardas: un primer tramo a pie más corto se quita
local PIEDRA_ID = 6948
V.VELOCIDAD, V.RODEO, V.VUELO = A_PIE, RODEO, VUELO

-- Tipos de punto
local INICIO, FIN, TAXI, MUELLE, ENTRADA, SALIDA, POSADA, MAGIA = 1, 2, 3, 4, 5, 6, 7, 8
-- Cómo se llega a un punto
local PIE, VUELA, VIAJA, CRUZA, PIEDRA_V, HECHIZO_V = 1, 2, 3, 4, 5, 6

local function permitido(mascara, faccion)
	return mascara == nil or mascara == 3 or faccion == 0 or mascara == faccion
end

---------------------------------------------------------------------------
-- 1.5.8 (planificador): lo que de verdad se camina
---------------------------------------------------------------------------
-- Antes toda caminata valía la recta x1,25: el plan decía «10 min a pie» de Theramore a
-- Gadgetzan cuando el camino de la flecha medía más, y nunca veía que un vuelo o un barco
-- convenía. Ahora, de mejor a peor (arriba, en la cabecera): lo que midió la flecha, el costo
-- rápido del buscador, la tabla de Andar.lua (tools/andar.py) y la recta x1,25.
local CORTA = 400          -- yardas en recta: una caminata más corta va a la recta x1,25
local CERCA_ANCLA = 700    -- yardas: un punto así de cerca de un lugar de la tabla toma su rodeo
local CERCA_PARTE, CERCA_MIN = 0.2, 150 -- ...y no más lejos que esta parte de la caminata (ni que CERCA_MIN)
local ANCLAS_CERCA = 3     -- cuántos lugares de la tabla se miran alrededor de un punto
local FACTOR_MAX = 6       -- un rodeo de la tabla más largo que esto (veces la recta) no se cree
local MEDIDA_SALE, MEDIDA_LLEGA = 150, 60 -- yardas: lo medido vale para una caminata que sale y llega así de cerca
local MEDIDA_EDAD = 600    -- s: lo medido por la flecha vale 10 min
local MEDIDAS_TOPE = 8
local MEDIDA_IGUAL = 50    -- yardas: una medida nueva así de parecida a la que ya estaba no cambia nada
local CAMBIA_YD, CAMBIA_PARTE = 300, 0.25 -- lo medido es «muy distinto» de lo supuesto: vale volver a planear
local SIN_CAMINO = 3       -- veces la recta: una caminata que el buscador dice que no se une (otra zona)
local SIN_CAMINO_SALE = 2500 -- yardas: que de aquí no se camina allá vale para todo lo de aquí (la copa entera de Teldrassil)
local MEDIR_YD = 4000      -- yardas: lo que el buscador mide en el fondo hacia ti y hacia el destino (V.MedirCaminatas)
local MEDIR_TOPE = 40      -- lugares por medida
local MEDIR_OTRA, MEDIR_LEJOS = 60, 500 -- s y yardas: otra medida hacia ti, a lo más cada minuto y si te moviste
P.caminatasVersion = 0

local function recta(x1, y1, x2, y2)
	local dx, dy = x2 - x1, y2 - y1
	return sqrt(dx * dx + dy * dy)
end

-- Lo que midió la flecha (V.AnotarCaminata): { c, x1, y1, x2, y2, yardas, recta, en, fuente }
local medidas = {}
P.Medidas_ = medidas -- (para el banco y /alfa viaje)

-- Una medida que sirve para la caminata de (x1, y1) a (x2, y2) en `lista`. -> yardas, fuente | nil
local function medidaEn(lista, c, x1, y1, x2, y2, rec, ahora)
	if not lista then return nil end
	local mejor, md
	for i = #lista, 1, -1 do
		local m = lista[i]
		if ahora - m.en > MEDIDA_EDAD then
			if lista == medidas then table.remove(lista, i) end
		elseif m.c == c then
			local ds, dl = recta(x1, y1, m.x1, m.y1), recta(x2, y2, m.x2, m.y2)
			local sale = m.fuente == "sinCamino" and SIN_CAMINO_SALE or MEDIDA_SALE
			if ds <= sale and dl <= MEDIDA_LLEGA and (not md or ds + dl < md) then mejor, md = m, ds + dl end
		end
	end
	if not mejor then return nil end
	-- (saliendo un poco más cerca o más lejos: el mismo rodeo, más lo que cambió la recta)
	local y = mejor.yardas + (rec - mejor.recta)
	return (y > rec and y or rec), mejor.fuente
end

-- La tabla (Andar.lua, armada en pedazos por Datos.lua: P.Anclas() = { x, y, c, porC, clave, d[i][j] = yardas, i < j }).
local function claveDe(c, x, y) return format("%d:%d:%d", c, floor(x * 10 + 0.5), floor(y * 10 + 0.5)) end
P.ClaveAncla = claveDe

-- Los lugares de la tabla de un punto: él mismo si lo es, si no los ANCLAS_CERCA más cercanos a
-- CERCA_ANCLA yardas. -> { i, ... } | false, exacto
local function anclasCerca(an, c, x, y)
	local i = an.clave[claveDe(c, x, y)]
	if i then return { i }, true end
	local l = an.porC[c]
	if not l then return false, false end
	local out, ds = {}, {}
	local lejos = CERCA_ANCLA * CERCA_ANCLA
	for k = 1, #l do
		local j = l[k]
		local dx, dy = an.x[j] - x, an.y[j] - y
		local d = dx * dx + dy * dy
		if d <= lejos then
			local n = #out
			if n < ANCLAS_CERCA or d < ds[n] then
				local p = n < ANCLAS_CERCA and n + 1 or n
				while p > 1 and ds[p - 1] > d do out[p], ds[p] = out[p - 1], ds[p - 1] p = p - 1 end
				out[p], ds[p] = j, d
			end
		end
	end
	return out[1] and out or false, false
end

-- Lo medido entre dos lugares (va una sola vez, en el de número menor)
local function entre(d, a, b)
	if a > b then a, b = b, a end
	local da = d[a]
	return da and da[b]
end

-- Las yardas de (x1, y1) a (x2, y2) por la tabla. -> yardas | nil
local function porTabla(an, A1, e1, A2, e2, x1, y1, x2, y2, rec)
	if not (A1 and A2) then return nil end
	local d = an.d
	if e1 and e2 then
		local y = entre(d, A1[1], A2[1])
		if y then return y > rec and y or rec end
	end
	if rec < CORTA then return nil end
	-- El rodeo de la pareja de lugares más cercana (sus yardas / su recta), aplicado a esta recta. Un lugar
	-- solo hace de punta si está cerca en proporción a la caminata (CERCA_PARTE de su recta): uno a 700 yd
	-- de una caminata de 1100 puede estar al otro lado de una sierra (el maestro de vuelo de Bosque Vil
	-- para un punto de Costa Oscura: 9354 yd de rodeo que no son los de ese punto).
	local lim = rec * CERCA_PARTE
	if lim < CERCA_MIN then lim = CERCA_MIN elseif lim > CERCA_ANCLA then lim = CERCA_ANCLA end
	local f, md = nil, nil
	for _, a in ipairs(A1) do
		local ax, ay = an.x[a], an.y[a]
		local dsa = recta(x1, y1, ax, ay)
		if dsa <= lim then
			for _, b in ipairs(A2) do
				local y = a ~= b and entre(d, a, b)
				local bx, by = an.x[b], an.y[b]
				local dsb = recta(x2, y2, bx, by)
				if y and dsb <= lim then
					local r = recta(ax, ay, bx, by)
					if r >= CORTA then
						local dd = dsa + dsb
						if not md or dd < md then f, md = y / r, dd end
					end
				end
			end
		end
	end
	if not f then return nil end
	if f > FACTOR_MAX then f = FACTOR_MAX elseif f < 1 then f = 1 end
	return rec * f
end

-- El camino que ya sigue (o siguió) la flecha hacia (x2, y2), del buscador (V.PedirCamino con leer:
-- nunca busca): si salió de cerca de (x1, y1), sus yardas son las de verdad. -> yardas | nil
local function deLaFlecha(c, x1, y1, x2, y2, rec)
	local f = rawget(V, "PedirCamino")
	if type(f) ~= "function" then return nil end
	local ok, r = pcall(f, c, x1, y1, x2, y2, { leer = true })
	if not (ok and type(r) == "table" and r.estado == "listo" and type(r.yardas) == "number" and type(r.desde) == "table") then return nil end
	local dx, dy = tonumber(r.desde.x), tonumber(r.desde.y)
	if not (dx and dy) or recta(x1, y1, dx, dy) > MEDIDA_SALE then return nil end
	local tx, ty = tonumber(r.tx) or x2, tonumber(r.ty) or y2
	if recta(x2, y2, tx, ty) > MEDIDA_LLEGA then return nil end
	local y = r.yardas + (rec - recta(dx, dy, tx, ty))
	return y > rec and y or rec
end

-- Lo que se camina de (x1, y1) a (x2, y2) en el continente c.
--   A1/e1, A2/e2: los lugares de la tabla de cada punta (nil: buscarlos); rapido: preguntar al
--   buscador (lo que siguió la flecha y su costo rápido; "ini": la caminata sale de ti, "fin": llega al
--   destino); extra: medidas solo de esta pregunta (P.Rodeo).
-- -> yardas, medida ("medido" | "flecha" | "rapido" | "sinCamino" | "tabla" | "recta"), recta
local function caminata(red, c, x1, y1, x2, y2, A1, e1, A2, e2, rapido, extra, ahora)
	local rec = recta(x1, y1, x2, y2)
	ahora = ahora or P.Ahora()
	local y, de = medidaEn(extra, c, x1, y1, x2, y2, rec, ahora)
	if not y then y, de = medidaEn(medidas, c, x1, y1, x2, y2, rec, ahora) end
	if y then return y, de == "sinCamino" and de or "medido", rec end
	local alMenos = 0 -- (1.7.2: el buscador midió hasta ahí y no llegó)
	if rapido then
		y = deLaFlecha(c, x1, y1, x2, y2, rec)
		if y then return y, "flecha", rec end
		-- El costo rápido del buscador (docs/notas-1.5.8/buscador.md §6): exacto si ya lo midió hacia esa
		-- llegada (V.MedirCaminatas); lo que sale de ti se le pregunta hacia ti (caminar es de ida y vuelta).
		local f = rawget(V, "CostoCaminar")
		if type(f) == "function" then
			local ok, r, exacto, sin
			if rapido == "ini" then ok, r, exacto, sin = pcall(f, c, x2, y2, x1, y1)
			else ok, r, exacto, sin = pcall(f, c, x1, y1, x2, y2) end
			if ok and type(sin) == "number" then alMenos = sin end
			if ok and type(r) == "number" and exacto == true and r >= 0 and r < huge then
				return (r > rec and r or rec), "rapido", rec
			elseif ok and r == nil and exacto == "sinCamino" and rec >= CORTA then
				-- (no se une a pie: que gane un vuelo o un barco si lo hay; si no, se camina igual)
				return rec * SIN_CAMINO, "sinCamino", rec
			end
		end
	end
	local an = red and P.Anclas and P.Anclas()
	if an and rec >= 1 then
		if A1 == nil then A1, e1 = anclasCerca(an, c, x1, y1) end
		if A2 == nil then A2, e2 = anclasCerca(an, c, x2, y2) end
		y = porTabla(an, A1, e1, A2, e2, x1, y1, x2, y2, rec)
		if y then return (y > alMenos and y or alMenos), "tabla", rec end
	end
	return (rec * RODEO > alMenos and rec * RODEO or alMenos), "recta", rec
end
P.Caminata = caminata

---------------------------------------------------------------------------
-- El plan (puro: todo lo que necesita viene en q)
--   q = { c, wx, wy, hasta = { c, wx, wy }, velocidad, faccion, conocidos, clase,
--         piedra = { c, wx, wy } | nil, hechizos = { { id, c, wx, wy } } | nil, soloAPie, ahora,
--         extra = { medidas de esta pregunta } | nil }
---------------------------------------------------------------------------
-- 1.5.0 (oleada 3, B): lo que el jugador saltó con «Saltar este tramo» (V.SaltarTramo):
-- un muelle o un portal por su id («t»/«p»), un maestro de vuelo («n»), la piedra o un
-- hechizo («h»). Solo para el destino de ahora (P.Evitar lo olvida al cambiarlo).
local NADA = {}

local function planear(red, q)
	local vc, vx, vy, vt, vref, vz = {}, {}, {}, {}, {}, {}
	local n = 0
	local function poner(t, c, x, y, ref)
		n = n + 1
		vc[n], vx[n], vy[n], vt[n], vref[n] = c, x, y, t, ref
		return n
	end
	local hasta = q.hasta
	poner(INICIO, q.c, q.wx, q.wy)
	poner(FIN, hasta.c, hasta.wx, hasta.wy)
	local faccion = q.faccion or 0
	local conocidos = q.conocidos or {}
	local taxiV, aprender = {}, {}
	local soloAPie = q.soloAPie
	local evitar = q.evitar or NADA
	if not soloAPie then
		for _, nd in ipairs(red.lista) do
			if permitido(nd.faccion, faccion) and (not nd.clase or nd.clase == q.clase) and not evitar["n" .. nd.id] then
				if conocidos[nd.id] or nd.clase then
					taxiV[nd.id] = poner(TAXI, nd.c, nd.wx, nd.wy, nd)
				elseif nd.c == q.c or nd.c == hasta.c then
					local v = poner(TAXI, nd.c, nd.wx, nd.wy, nd)
					taxiV[nd.id], aprender[v] = v, true
				end
			end
		end
	end
	local viajaA, viajaCosto, deTransporte, lado = {}, {}, {}, {}
	if not soloAPie then
		for _, t in ipairs(red.transportes) do
			if permitido(t.faccion, faccion) and not evitar["t" .. tostring(t.id)] then
				local va = poner(MUELLE, t.a.c, t.a.wx, t.a.wy, t)
				local vb = poner(MUELLE, t.b.c, t.b.wx, t.b.wy, t)
				vz[va], vz[vb] = t.a.z, t.b.z -- (1.5.5: el piso donde se aborda: la caminata llega a ese)
				viajaA[va] = vb
				if not t.soloIda then viajaA[vb] = va end
				deTransporte[va], deTransporte[vb] = t, t
				lado[va], lado[vb] = "a", "b"
			end
		end
		for _, t in ipairs(red.portales) do
			local a, b = t.a, t.b
			-- Los que sirven aquí: entrar al lugar (mazmorra) donde está el final, salir del
			-- lugar donde está el inicio, o de un punto de afuera a otro (Darnassus).
			local afueraA, afueraB = a.c == 0 or a.c == 1, b.c == 0 or b.c == 1
			local sirve = (afueraA and afueraB) or (not afueraB and b.c == hasta.c and a.c ~= hasta.c)
				or (not afueraA and a.c == q.c and b.c ~= q.c)
			if sirve and not evitar["p" .. tostring(t.id)] then
				local va = poner(ENTRADA, a.c, a.wx, a.wy, t)
				local vb = poner(SALIDA, b.c, b.wx, b.wy, t)
				viajaA[va], viajaCosto[va], deTransporte[va] = vb, PORTAL, t
			end
		end
	end
	local posadaV = not soloAPie and q.piedra and not evitar.piedra and poner(POSADA, q.piedra.c, q.piedra.wx, q.piedra.wy, q.piedra) or nil
	local magiaV = {}
	for _, h in ipairs(not soloAPie and q.hechizos or {}) do
		local cerca = P.Yardas(h.c, h.wx, h.wy, q.c, q.wx, q.wy)
		if not (cerca and cerca < 400) and not evitar["h" .. tostring(h.id or h.hechizo)] then
			magiaV[poner(MAGIA, h.c, h.wx, h.wy, h)] = h
		end
	end

	-- 1.5.8: lo que se camina entre dos puntos (arriba). Los lugares de la tabla de cada punto se
	-- buscan una vez; al buscador se le pregunta lo que sale de ti y lo que llega al destino.
	local an = P.Anclas and P.Anclas()
	local anc, exa = {}, {}
	local function anclasDe(i)
		local a = anc[i]
		if a == nil then
			if an then a, exa[i] = anclasCerca(an, vc[i], vx[i], vy[i]) else a = false end
			anc[i] = a
		end
		return a, exa[i]
	end
	local ahora = P.Ahora()
	local function aPie(u, v)
		local A1, e1 = anclasDe(u)
		local A2, e2 = anclasDe(v)
		local rapido = (v == 2 and "fin") or (u == 1 and "ini") or false
		return caminata(red, vc[u], vx[u], vy[u], vx[v], vy[v], A1, e1, A2, e2, rapido, q.extra, ahora)
	end

	-- Dijkstra (n es chico: buscar el menor recorriendo la lista sale más barato que un montículo).
	-- 1.5.8: cada punto tiene dos estados: s = i (llegaste en vuelo, barco, portal... o es el inicio:
	-- de aquí se puede caminar) y s = i + n (llegaste caminando: de aquí solo se toma algo). Así nunca
	-- salen dos caminatas seguidas.
	local n2 = n + n
	local tiempo, costo, via, de, listo, ydVia, comoVia = {}, {}, {}, {}, {}, {}, {}
	-- 1.9.1 (13): en qué maestro te subiste: un vuelo que da la vuelta y te deja ahí mismo no es un viaje (en Forjaz, con el
	-- destino «sin camino a pie», ganaba «vuela de Forjaz a Forjaz», 214 s: así se volvía a caminar desde el mismo lugar)
	local sube = {}
	for i = 1, n2 do tiempo[i], costo[i] = huge, huge end
	tiempo[1], costo[1] = 0, 0
	local velocidad = q.velocidad or A_PIE
	local vuelos, medidos = red.vuelos, q.medidos or {}
	local espera = q.espera
	local function relajar(s, t, seg, extra, como, yd, medida)
		local tt = tiempo[s] + seg
		local cc = costo[s] + seg + (extra or 0)
		if cc < costo[t] then
			costo[t], tiempo[t], de[t], via[t] = cc, tt, s, como
			sube[t] = como == VUELA and (via[s] == VUELA and sube[s] or (s > n and s - n or s)) or nil
			ydVia[t], comoVia[t] = yd, medida
		end
	end
	local fin
	while true do
		local s, mejor = nil, huge
		for i = 1, n2 do
			if not listo[i] and costo[i] < mejor then s, mejor = i, costo[i] end
		end
		if not s then break end
		local u = s > n and s - n or s
		if u == 2 then fin = s break end
		listo[s] = true
		local cu = vc[u]
		-- A pie: a todo punto del mismo continente al que se llega caminando (si no llegaste caminando).
		if s <= n then
			for v = 2, n do
				if v ~= u and not listo[v + n] and vc[v] == cu then
					local tv = vt[v]
					if tv ~= POSADA and tv ~= MAGIA and tv ~= SALIDA then
						local yd, medida = aPie(u, v)
						relajar(s, v + n, yd / velocidad, nil, PIE, yd, medida)
					end
				end
			end
		end
		local tu = vt[u]
		if tu == TAXI then
			local nd = vref[u]
			local salen = vuelos[nd.id]
			local m = medidos[nd.id]
			local subio = via[s] == VUELA and sube[s] or u
			local subir = via[s] ~= VUELA and SUBIR or nil -- (una escala del mismo vuelo no es subirse otra vez)
			if salen then
				for b, y in pairs(salen) do
					local v = taxiV[b]
					if v and v ~= subio and not aprender[v] and not listo[v] then
						relajar(s, v, (m and m[b]) or (y / VUELO + ESCALA), subir, VUELA)
					end
				end
			end
			-- Lo medido de un vuelo con escalas (de a hasta b directo) también vale.
			if m then
				for b, sg in pairs(m) do
					local v = taxiV[b]
					if v and v ~= subio and not aprender[v] and not listo[v] and not (salen and salen[b]) then relajar(s, v, sg, subir, VUELA) end
				end
			end
		elseif viajaA[u] then
			local v = viajaA[u]
			if not listo[v] then
				local seg = viajaCosto[u]
				if not seg then
					local t = deTransporte[u]
					local w, r = nil, nil
					if espera then w, r = espera(t, lado[u], tiempo[s]) end
					seg = (w or t.periodo / 2) + (r or P.ViajeDe(t, lado[u]) or t.periodo * VIAJE_PERIODO)
				end
				relajar(s, v, seg, nil, vt[u] == ENTRADA and CRUZA or VIAJA)
			end
		end
		if u == 1 then
			if posadaV then relajar(1, posadaV, PIEDRA, q.margenPiedra, PIEDRA_V) end
			for v, h in pairs(magiaV) do relajar(1, v, HECHIZO, q.margenHechizo, HECHIZO_V) end
		end
	end
	if not fin then return nil, "sinRuta" end

	-- La cadena, en tramos (los vuelos seguidos van en un solo tramo).
	local cadena = { fin }
	while cadena[#cadena] ~= 1 do cadena[#cadena + 1] = de[cadena[#cadena]] end
	local orden = {}
	for i = #cadena, 1, -1 do orden[#orden + 1] = cadena[i] end
	local function vert(s) return s > n and s - n or s end
	local function lugar(i) return { c = vc[i], wx = vx[i], wy = vy[i], z = vz[i] } end
	local tramos = {}
	local i = 1
	while i < #orden do
		local su = orden[i]
		local u = vert(su)
		local como = via[orden[i + 1]]
		local j = i + 1
		if como == VUELA then
			while j < #orden and via[orden[j + 1]] == VUELA do j = j + 1 end
		end
		local sh = orden[j]
		local hacia = vert(sh)
		local t = { desde = lugar(u), hasta = lugar(hacia), segundos = floor(tiempo[sh] - tiempo[su] + 0.5) }
		if como == PIE then
			t.tipo, t.kind = "pie", "walk"
			t.yardas = floor((ydVia[sh] or 0) + 0.5)
			t.recta = floor((P.Yardas(vc[u], vx[u], vy[u], vc[hacia], vx[hacia], vy[hacia]) or 0) + 0.5)
			t.medida = comoVia[sh]
		elseif como == VUELA then
			t.tipo, t.kind = "vuelo", "fly"
			local nodos = {}
			for k = i, j do nodos[#nodos + 1] = vref[vert(orden[k])].id end
			t.nodos = nodos
			-- 1.4.9 (C53): un vuelo de A a C es UN vuelo (el grifo pasa solo por
			-- B): si alguien lo midió de punta a punta, eso dura, no la suma de
			-- sus escalas estimadas.
			local m = medidos[nodos[1]]
			local sg = m and m[nodos[#nodos]]
			if #nodos > 2 and sg then t.segundos, t.medido = floor(sg + 0.5), true
			elseif #nodos == 2 and sg then t.medido = true end
		elseif como == VIAJA then
			local tr = deTransporte[u]
			t.tipo = tr.tipo
			t.kind = tr.tipo == "zepelin" and "zeppelin" or tr.tipo == "tranvia" and "tram" or "boat"
			t.transporte, t.lado = tr.id, lado[u]
			if espera then t.espera = espera(tr, lado[u], tiempo[su]) end
			t.espera = t.espera or floor(tr.periodo / 2 + 0.5)
			-- 1.5.4: una ronda dando la vuelta (de b a a) para antes en otros muelles: quédate a bordo.
			if lado[u] == "b" and tr.pasaPor and tr.pasaPor[1] then t.pasaPor = tr.pasaPor end
		elseif como == CRUZA then
			t.tipo, t.kind, t.portal = "portal", "portal", deTransporte[u].id
		elseif como == PIEDRA_V then
			t.tipo, t.kind, t.objeto = "piedra", "hearth", PIEDRA_ID
		elseif como == HECHIZO_V then
			t.tipo, t.kind, t.hechizo = "hechizo", "teleport", magiaV[hacia].id
		end
		if t.tipo == "aprendido" then t.kind = "boat" end
		if vt[hacia] == FIN then t.final = true end
		t.from, t.to = t.desde, t.hasta
		tramos[#tramos + 1] = t
		i = j
	end
	-- Un primer tramo a pie hasta donde ya estás es ruido.
	while #tramos > 1 and tramos[1].tipo == "pie" and (tramos[1].yardas or 0) < CORTO * RODEO do
		table.remove(tramos, 1)
	end
	local resto = 0
	for k = #tramos, 1, -1 do
		tramos[k].resto, tramos[k].rest = resto, resto
		tramos[k].seconds = tramos[k].segundos
		resto = resto + tramos[k].segundos
	end
	return tramos, nil, costo[fin]
end
P.Planear = planear

local function total(tramos)
	return tramos and tramos[1] and (tramos[1].segundos + tramos[1].resto) or 0
end
P.Total = total

---------------------------------------------------------------------------
-- Lo que sabe el personaje (lo pone Aprende.lua; aquí, de respaldo)
---------------------------------------------------------------------------
-- 1.4.9 (C50): la velocidad de carrera de V.Velocidad (Velocidad.lua: la del
-- juego si se lee, si no la aprendida para tu estado; nunca un secreto).
local function velocidad()
	local v = V.Velocidad and V.Velocidad() or nil
	if type(v) ~= "number" or v <= 0 then v = A_PIE end
	-- 1.5.0 (oleada 3): «a pie o en montura» de Rutas (Rutas/Montura.lua) puede
	-- pedir que el camino se piense a pie o montado: V.VelocidadDePlan(v) -> v.
	local plan = rawget(V, "VelocidadDePlan")
	if type(plan) == "function" then
		local ok, v2 = pcall(plan, v)
		if ok and type(v2) == "number" and v2 > 0 then v = v2 end
	end
	-- (1.9.1, 14: tu paso de verdad, con lo que te detienes en el camino: el plan y la flecha cuentan igual)
	-- (los topes van antes: después de tu paso, el plan contaría otra velocidad que la flecha)
	if v < VEL_MIN then v = VEL_MIN elseif v > VEL_MAX then v = VEL_MAX end
	if P.Cumple then v = v / P.Cumple.Factor() end
	return v
end
P.Velocidad = velocidad

local function clase()
	local f = rawget(_G, "UnitClass")
	if type(f) ~= "function" then return nil end
	local ok, _, archivo = pcall(f, "player")
	if not ok or P.Cl().Secreto(archivo) then return nil end
	return type(archivo) == "string" and archivo or nil
end

local function fantasma()
	local f = rawget(_G, "UnitIsGhost")
	if type(f) ~= "function" then return false end
	local ok, v = pcall(f, "player")
	if not ok or (v ~= nil and issecretvalue and issecretvalue(v)) then return false end
	return v and true or false
end

-- Una misión con tiempo corre: nada de piedra ni hechizos (como siempre).
local function conTiempo()
	local f = rawget(_G, "GetQuestTimers")
	if type(f) ~= "function" then return false end
	local ok, a = pcall(f)
	if not ok or P.Cl().Secreto(a) then return false end
	return a ~= nil
end

local function recargaLista(inicio, dur)
	inicio, dur = P.Numero(inicio), P.Numero(dur)
	if not (inicio and dur) then return false end
	if dur <= 1.5 then return true end -- la recarga global no cuenta
	return inicio + dur <= P.Ahora()
end

local function piedraLista()
	local Cl = P.Cl()
	if not (Cl and Cl.CuantosObjetos) or Cl.CuantosObjetos(PIEDRA_ID) <= 0 then return false end
	local C = rawget(_G, "C_Container")
	local fn = (C and C.GetItemCooldown) or rawget(_G, "GetItemCooldown")
	if type(fn) ~= "function" then return false end
	local ok, inicio, dur = pcall(fn, PIEDRA_ID)
	return ok and recargaLista(inicio, dur)
end
P.PiedraLista = piedraLista

local function hechizosListos()
	local red = P.Red()
	local Cl = P.Cl()
	if not (red and Cl and Cl.ConoceHechizo) then return nil end
	local out = nil
	for _, h in ipairs(red.hechizos) do
		if Cl.ConoceHechizo(h.id) and (h.reactivo == 0 or (Cl.CuantosObjetos and Cl.CuantosObjetos(h.reactivo) > 0)) then
			local ok, inicio, dur = true, 0, 0
			if Cl.RecargaHechizo then ok, inicio, dur = pcall(Cl.RecargaHechizo, h.id) end
			if ok and recargaLista(inicio or 0, dur or 0) then
				out = out or {}
				out[#out + 1] = h
			end
		end
	end
	return out
end

---------------------------------------------------------------------------
-- Preguntas
---------------------------------------------------------------------------
local GUARDA_S, CELDA, TOPE_GUARDADAS = 5, 25, 64
local guardadas, ordenGuardadas = {}, {}
local cuadro, gastado = nil, 0
local PRESUPUESTO_MS = 8
P.version = 0 -- sube cuando cambia lo que sabes (un vuelo nuevo, lo medido): las guardadas no valen

function P.Olvidar()
	guardadas, ordenGuardadas = {}, {}
	P.rutaPropia = nil
end

local function guardar(clave, valor, motivo)
	if guardadas[clave] == nil then
		if #ordenGuardadas >= TOPE_GUARDADAS then guardadas[table.remove(ordenGuardadas, 1)] = nil end
		ordenGuardadas[#ordenGuardadas + 1] = clave
	end
	guardadas[clave] = { en = P.Ahora(), v = valor, m = motivo }
end

-- La pregunta armada para el plan: -> q | nil, motivo
local function pregunta(desde, hasta, op)
	op = op or {}
	local red = P.Red()
	if not red then return nil, "sinDatos" end
	local c, wx, wy = P.Mundo(desde)
	if not c then return nil, "punto" end
	local hc, hx, hy = P.Mundo(hasta)
	if not hc then return nil, "punto" end
	local soloAPie = op.soloAPie or (desde == nil and fantasma())
	-- 1.5.1: «Planear el viaje» apagado (nav.travel): la flecha camina derecho a la meta,
	-- sin vuelos, barcos, portales ni piedra (solo la ruta de la flecha: op.flecha).
	if op.flecha and B.Ajuste and B.Ajuste("nav.travel") == false then soloAPie = true end
	local q = {
		c = c, wx = wx, wy = wy, hasta = { c = hc, wx = hx, wy = hy },
		velocidad = op.velocidad or (desde == nil and op.real and velocidad()) or A_PIE,
		faccion = op.faccion or P.Faccion(),
		conocidos = op.conocidos or (P.Conocidos and P.Conocidos()) or {},
		medidos = P.Medidos and P.Medidos() or nil,
		espera = P.Espera,
		clase = clase(),
		soloAPie = soloAPie,
		evitar = desde == nil and P.Evitar and P.Evitar() or nil,
	}
	-- 1.5.1: la caminata directa que los Senderos midieron más larga que la recta
	-- (P.Rodeo, de Seguir.lua): con ella, un vuelo puede ganarle a caminar.
	-- 1.5.8: es una medida más (como V.AnotarCaminata) de la caminata de ti al destino; ya no
	-- se salta la caminata directa (Dijkstra la esquivaba yendo a pie a un punto cercano).
	if desde == nil and not soloAPie and P.Rodeo then
		local f = P.Rodeo(c, wx, wy, hc, hx, hy)
		if type(f) == "number" and f > 0 and c == hc then
			local r = recta(wx, wy, hx, hy)
			q.extra = { { c = c, x1 = wx, y1 = wy, x2 = hx, y2 = hy, yardas = r * f, recta = r, en = P.Ahora() } }
			q.rodeo = f
		end
	end
	if desde == nil and not soloAPie and op.piedra ~= false and not conTiempo() then
		if piedraLista() and P.SitioPiedra then q.piedra = P.SitioPiedra() end
		-- 1.5.1: «Teletransportes de tu clase» (nav.teleports) apagado: sin hechizos de viaje
		if not (B.Ajuste and B.Ajuste("nav.teleports") == false) then q.hechizos = hechizosListos() end
	end
	return q, nil, red
end

-- 1.5.8: con op.conocidos (el banco, quien pregunta por otro) la clave también los cuenta: antes la
-- ruta guardada 5 s no miraba ese campo y una pregunta con otros vuelos conocidos daba la de antes.
local function firmaConocidos(op)
	local k = op and op.conocidos
	if type(k) ~= "table" then return 0 end
	local s, n = 0, 0
	for id, si in pairs(k) do
		if si and type(id) == "number" then s, n = s + id * (id % 97 + 1), n + 1 end
	end
	return s * 1000 + n
end

-- (1.5.8: lo que el buscador midió en el fondo, V.CostosVersion, también cambia la respuesta)
local function costosVersion()
	local f = rawget(V, "CostosVersion")
	if type(f) ~= "function" then return 0 end
	local ok, n = pcall(f)
	return ok and tonumber(n) or 0
end

local function clave(q, desde, op)
	local p = q.piedra and 1 or 0
	local h = q.hechizos and #q.hechizos or 0
	return format("%d:%d:%d>%d:%.0f:%.0f:%d:%d:%d:%d:%.1f:%.1f:%d:%d:%d:%d", q.c, floor(q.wx / CELDA), floor(q.wy / CELDA),
		q.hasta.c, q.hasta.wx, q.hasta.wy, q.faccion, p, h, desde == nil and 1 or 0, q.velocidad, q.rodeo or 0,
		P.version + (q.soloAPie and 1e6 or 0) + (q.evitar and (P.evitarVersion or 0) * 1e7 or 0),
		P.caminatasVersion, firmaConocidos(op), costosVersion())
end

-- 1.5.8: que el buscador mida en el fondo (V.MedirCaminatas, no urgente) lo que se camina de los lugares
-- de la red hasta el destino y hasta ti: al terminar, el plan lo usa (exacto) y se vuelve a preguntar
-- (P.version: el mismo camino conserva su avance). Una vez por destino; hacia ti, a lo más cada minuto
-- y si te moviste. Nada en combate.
local medidasPedidas, medidaTi = {}, { en = -huge }
local function pedirMedidas(red, q)
	local f = rawget(V, "MedirCaminatas")
	if type(f) ~= "function" or P.EnCombate() or q.soloAPie then return end
	local function lugares(c, x, y, otro)
		local l, d = {}, {}
		local function poner(p)
			if p and p.c == c then
				local r = recta(x, y, p.wx, p.wy)
				if r <= MEDIR_YD and r >= 30 then l[#l + 1], d[#l + 1] = { p.wx, p.wy }, r end
			end
		end
		for _, nd in ipairs(red.lista) do poner(nd) end
		for _, t in ipairs(red.transportes) do poner(t.a) poner(t.b) end
		for _, t in ipairs(red.portales) do poner(t.a) poner(t.b) end
		poner(otro)
		if #l > MEDIR_TOPE then
			local orden = {}
			for i = 1, #l do orden[i] = i end
			table.sort(orden, function(a, b) return d[a] < d[b] end)
			local corta = {}
			for i = 1, MEDIR_TOPE do corta[i] = l[orden[i]] end
			l = corta
		end
		return l
	end
	local function listo(_, _, _, bien) if bien ~= false then P.version = (P.version or 0) + 1 end end
	local h = q.hasta
	local k = format("%d:%d:%d", h.c, floor(h.wx / CELDA), floor(h.wy / CELDA))
	if not medidasPedidas[k] then
		medidasPedidas[k] = true
		local yo = { c = q.c, wx = q.wx, wy = q.wy }
		B.Intentar("viaje.medirDestino", f, h.c, h.wx, h.wy, lugares(h.c, h.wx, h.wy, yo), listo)
	end
	local ahora = P.Ahora()
	local m = medidaTi
	if ahora - m.en >= MEDIR_OTRA and not (m.c == q.c and recta(q.wx, q.wy, m.x, m.y) < MEDIR_LEJOS) then
		m.en, m.c, m.x, m.y = ahora, q.c, q.wx, q.wy
		B.Intentar("viaje.medirTi", f, q.c, q.wx, q.wy, lugares(q.c, q.wx, q.wy, nil), listo)
	end
end

-- El plan completo: sin piedra ni hechizos, y con ellos solo si de veras ayudan.
local function plan(red, q)
	local piedra, hechizos = q.piedra, q.hechizos
	q.piedra, q.hechizos = nil, nil
	local tramos, motivo = planear(red, q)
	local sin = tramos and total(tramos) or huge
	if (piedra or hechizos) then
		q.piedra, q.hechizos = piedra, hechizos
		q.margenPiedra, q.margenHechizo = 0, 0
		local con = planear(red, q)
		if con then
			local tc = total(con)
			local usa
			for _, t in ipairs(con) do if t.tipo == "piedra" or t.tipo == "hechizo" then usa = t.tipo end end
			local vale = false
			if usa == "piedra" then
				vale = sin >= PIEDRA_MINIMO and sin - tc >= PIEDRA_AHORRO
			elseif usa == "hechizo" then
				vale = sin - tc >= max(HECHIZO_AHORRO, sin * HECHIZO_PARTE)
			end
			if vale or not tramos then return con end
		end
	end
	return tramos, motivo
end

local function responder(desde, hasta, op, cual)
	local q, motivo, red = pregunta(desde, hasta, op)
	if not q then return nil, motivo end
	local k = clave(q, desde, op) .. cual
	local g = guardadas[k]
	if g and P.Ahora() - g.en < GUARDA_S then return g.v, g.m end
	if P.EnCombate() then return nil, "combate" end
	local ahora = P.Ahora()
	if cuadro ~= ahora then cuadro, gastado = ahora, 0 end
	if op and op.presupuesto and gastado >= PRESUPUESTO_MS then return nil, "ocupado" end
	local t0 = P.Reloj()
	local tramos, m = plan(red, q)
	local ms = P.Reloj() - t0
	gastado = gastado + ms
	P.medidas[cual] = ms
	local v = tramos
	if cual == "estimar" then v = tramos and total(tramos) or nil end
	guardar(k, v, m)
	if desde == nil and op and op.flecha then pedirMedidas(red, q) end
	return v, m
end

function V.Ruta(desde, hasta, op)
	if desde == nil and hasta == nil then
		local t = V.DestinoActual()
		if not t then return nil, "sinDestino" end
		local r, m = responder(nil, t, op or { real = true, flecha = true }, "ruta")
		P.rutaPropia = r
		return r, m
	end
	return responder(desde, hasta, op, "ruta")
end

-- op también puede ser el «budgeted» de Nav.EstimateTravel (true = con tope de ms), y
-- sinPiedra su «noHearth»: así un Nav.EstimateTravel(a, b, true, true) se cambia por nombre.
function V.Estimar(desde, hasta, op, sinPiedra)
	if type(op) ~= "table" then op = { presupuesto = op and true or nil } end
	if sinPiedra then
		local o = {}
		for k, v in pairs(op) do o[k] = v end
		o.piedra = false
		op = o
	end
	return responder(desde, hasta, op, "estimar")
end

-- Para V.Tramos() sin motor: la última ruta propia al destino.
function P.RutaPropia() return P.rutaPropia end

---------------------------------------------------------------------------
-- 1.5.8 (planificador): lo que se camina, para quien lo pregunte (la flecha mientras busca,
-- el rastreador, Hoy), con la misma cuenta que el plan; y lo que mide la flecha, para el plan.
---------------------------------------------------------------------------
function V.Caminata(desde, hasta, alFinal)
	local c, x1, y1 = P.Mundo(desde)
	local hc, x2, y2 = P.Mundo(hasta)
	if not (c and hc) or c ~= hc then return nil end
	local red = V.Listo and V.Listo() and P.Red() or nil
	local y, m = caminata(red, c, x1, y1, x2, y2, nil, nil, nil, nil, desde == nil or alFinal and "fin" or false, nil)
	return y, m
end

function V.AnotarCaminata(c, x1, y1, x2, y2, yardas, fuente)
	c, x1, y1, x2, y2, yardas = tonumber(c), tonumber(x1), tonumber(y1), tonumber(x2), tonumber(y2), tonumber(yardas)
	if not (c and x1 and y1 and x2 and y2 and yardas) or yardas < 0 or yardas == huge then return false end
	local ahora = P.Ahora()
	local rec = recta(x1, y1, x2, y2)
	if yardas < rec then yardas = rec end
	-- Lo que el plan suponía sin esta medida (la tabla o la recta; una medida de antes, igual).
	local red = V.Listo and V.Listo() and P.Red() or nil
	local antes = caminata(red, c, x1, y1, x2, y2, nil, nil, nil, nil, false, nil, ahora)
	-- La de antes para la misma caminata se va; una casi igual no cambia nada (ni la versión).
	for i = #medidas, 1, -1 do
		local m = medidas[i]
		if m.c == c and recta(x1, y1, m.x1, m.y1) <= MEDIDA_SALE and recta(x2, y2, m.x2, m.y2) <= MEDIDA_LLEGA then
			if math.abs((m.yardas - m.recta) - (yardas - rec)) <= MEDIDA_IGUAL then
				m.x1, m.y1, m.x2, m.y2, m.yardas, m.recta, m.en = x1, y1, x2, y2, yardas, rec, ahora
				return false
			end
			table.remove(medidas, i)
		end
	end
	medidas[#medidas + 1] = { c = c, x1 = x1, y1 = y1, x2 = x2, y2 = y2, yardas = yardas, recta = rec, en = ahora,
		fuente = type(fuente) == "string" and fuente or nil }
	while #medidas > MEDIDAS_TOPE do table.remove(medidas, 1) end
	P.caminatasVersion = P.caminatasVersion + 1
	local dif = math.abs(yardas - antes)
	return dif >= CAMBIA_YD and dif >= antes * CAMBIA_PARTE
end

-- (el banco: olvidar lo medido)
function P.OlvidarCaminatas()
	for i = #medidas, 1, -1 do medidas[i] = nil end
	P.caminatasVersion = P.caminatasVersion + 1
end
