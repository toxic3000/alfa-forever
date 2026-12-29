-- Alfa - Viaje: el buscador de caminos a pie (1.5.8). toxic3000 / La Jauría. GPL-3.0.
--
-- «La navegación, de raíz» (docs/PLAN-1.5.8.md, contrato en docs/notas-1.5.8/buscador.md). Antes
-- (1.5.0-1.5.7) cada pregunta de la flecha podía empezar otra búsqueda plana sobre las celdas: si te
-- movías 66 yd la de antes se tiraba (a caballo, una caminata larga nunca llegaba), al llegar tarde
-- te regresaba a donde se pidió, tras cada pantalla de carga se cortaba a 2 500 nodos y la flecha
-- seguía la red de los bots, y lo largo pasaba de 120 000 nodos y caía al «corredor» o a esa red.
-- Ahora (ideas de la 1.4.6, escritas de nuevo con lo de Alfa):
--   * UNA búsqueda por destino (la llave es la llegada): moverte nunca la tira. Si llega tarde y
--     ya no estás cerca de su camino, se rehace desde ti, sin tirar nada.
--   * POR NIVELES (Puertas.lua): primero las puertas entre pedazos (la forma de la ruta, en pocos
--     cuadros), luego el camino fino pedazo a pedazo, lo de adelante primero. Sin tope de nodos, sin
--     corredor, sin la red de los bots. Lo corto (menos de CORTA yd) se busca plano: es barato.
--   * La de la flecha es URGENTE: sus MS ms por cuadro son suyos (se anotan en N.Tarea, no se
--     recortan). Lo demás (medir caminatas para el plan) usa lo que deje N.Tarea.
--   * Fallar es honesto: estado «fallo», la flecha va recta y se reintenta a los 15 s si te moviste
--     25 yd. La red de los bots solo si mide ≤ 1,6 veces la recta.
--   * Al llegar el camino te ALCANZA donde vas (V.CaminoDesde: desde tu proyección, nunca al inicio).
--
--   V.PedirCamino(c, x1, y1, x2, y2, op) -> r          V.CaminoDesde(r, px, py, out) -> pts, yd, i
--   V.SoltarCamino(r)    V.VistaRecta(c, x1, y1, x2, y2) -> bool
--   V.RehariaCamino(r, x1, y1, hasta) -> bool   (1.8.2: ¿volver a pedirlo buscaría algo? op.hasta de V.PedirCamino)
--   V.CostoCaminar(c, x1, y1, x2, y2) -> yardas, exacto     V.MedirCaminatas(c, x2, y2, lista, fn)
--   V.CostosVersion() -> n     V.BuscadorMedidas() -> { ... }
--   (lo de antes, con el buscador nuevo por dentro) V.Sendero, V.Camino, V.FuenteCamino, V.SenderoMeta

local V, B = AlfaViaje, AlfaBase
local P = V._p
local Se = P.Senderos
local Pu = P.Puertas

local type, pairs, ipairs, next, tonumber, tostring, rawget, floor, abs, sqrt, max, min =
	type, pairs, ipairs, next, tonumber, tostring, rawget, math.floor, math.abs, math.sqrt, math.max, math.min
local coroutine = coroutine
local huge = math.huge

local Bu = {}
P.Buscador = Bu
local Ri = Se.Ritmo

local ALCANCE = 25         -- yd: así de cerca del camino estás «en él» (más lejos se rehace desde ti)
V.ALCANCE = ALCANCE
local ADELANTE_ALC = 60    -- yd: al alcanzarte, se mira desde lo ya caminado hasta esto más adelante
local CORTA = 1200         -- yd en recta: se busca plano primero, con tope (barato y exacto: de 400 a 1 000 yd la
                           -- mediana son ~1 600 nodos contra los ~8 000 de los dos árboles de la búsqueda por niveles)
local TOPE_CORTA = 1300    -- nodos de esa búsqueda plana corta (si no alcanza, por niveles). 1.9.1 (11): eran 6 000. De 55
                           -- que salen bien, 51 gastan menos de 1 100; la que no sale tiraba medio segundo antes de empezar
Bu.CORTA = CORTA           -- (1.8.2, 32: Seguir.lua carga antes las puertas de una caminata así de larga o más)
local TOPE_PLANA = 300000  -- nodos de la búsqueda plana cuando no hay puertas (un paquete de antes)
local MAX_PEDIDOS = 4      -- destinos recordados (el más viejo se suelta)
local REINTENTO_SEG, REINTENTO_YD = 15, 25 -- un fallo se vuelve a buscar pasado esto y movido esto
local RED_MAX = 1.6        -- la red de los bots solo si mide así o menos veces la recta
local MS_URGENTE, MS_PELEA, MS_FONDO_MIN = 3, 1, 0.5
local MS_PRIMERO = 3.6    -- 1.9.1 (11): mientras la flecha no tiene ningún camino que seguir (va recta), un poco más
-- 1.5.8 (integración): lo de fondo (medir caminatas para el plan: V.MedirCaminatas) toma a lo más MS_FONDO ms de
-- lo que deje N.Tarea, no el cuadro entero: tomaba los 8 ms del trabajo de fondo de todo Alfa (y con lo que se
-- pasa antes de ceder, 9: prueba_150_carga_entrada 2b) y los demás (la Enciclopedia, Rutas...) se quedaban con
-- un paso por cuadro.
local MS_FONDO = 4
local W_ARRIBA = 1.0       -- prisa en las puertas (1,0 * yardas: 1,25 veces lo admisible, que es 0,8)
local W_FINO = 1.0         -- prisa al refinar dentro de un pedazo
local W_CORTA = 1.2        -- prisa de la plana corta (la de siempre)
local PUBLICAR_FINO = 2    -- tramos finos antes de enseñar lo primero (lo que la flecha necesita)
local ESPERA_CUADROS = 2   -- cuadros que la flecha espera para cargar una franja si el de Alfa va lleno
local CERQUITA = 6         -- yd: más cerca que esto, derecho
local REHACER_SEG = 2      -- s: un camino que llega tarde se rehace desde la última pregunta si fue hace menos
                           -- (la flecha pregunta cada 0,1-2 s mientras sigue un destino; más viejo, ya nadie lo pide)
local VISTA_MAX = 150      -- yd: la vista recta no mira más lejos
local SUELTA_SEG = 30      -- s sin buscar nada: se suelta lo que sobra (pedazos lejos, puertas leídas)

local celda, centro, claveDe, idDe, deId = Se.Celda, Se.Centro, Se.ClaveDe, Se.IdDe, Se.DeId
local CEL, COSTO_MIN, ENEMIGO_EXTRA = Se.CEL, Se.COSTO_MIN, Se.ENEMIGO_EXTRA

local med = Se.medidas
med.pedidos, med.rehechas, med.tiradas, med.porNivel, med.planas, med.cortas = 0, 0, 0, 0, 0, 0
med.peorCuadro, med.formas, med.fallidas = 0, 0, 0

local function yd(x1, y1, x2, y2) return sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) end

-- Los nodos que se miran: los de la flecha en med.nodos (lo de siempre) y los de fondo (medir para el plan, un
-- destino que ya no es el de la flecha) aparte, en med.nodosFondo
local function contarNodos(vistos)
	local t = Ri.tarea
	if t and not t.urgente then
		med.nodosFondo = (med.nodosFondo or 0) + (vistos or 0)
	else
		med.nodos = med.nodos + (vistos or 0)
	end
end

---------------------------------------------------------------------------
-- Los pedidos (uno por destino)
---------------------------------------------------------------------------
local pedidos = {}   -- la lista, el más usado primero
local trabajos = {}  -- los que corren: { r, co, urgente, franja, ... }
local ultimaMeta     -- { mapa, R, C, capa } de lo último hallado (V.SenderoMeta)

local function llaveDe(c, x2, y2, z2)
	local R2, C2 = celda(x2, y2)
	local zz = z2 and floor(z2 / Se.PISO + 0.5) or "-"
	return c .. ":" .. R2 .. ":" .. C2 .. ":" .. zz, R2, C2
end

local function buscarPedido(llave)
	for k = 1, #pedidos do
		local r = pedidos[k]
		if r.llave == llave then
			if k > 1 then table.remove(pedidos, k) table.insert(pedidos, 1, r) end
			return r
		end
	end
	return nil
end

local function pararTrabajo(r)
	local t = r.trabajo
	if t then
		t.parar = true
		-- (soltar un destino a medias es la única forma de dejar una búsqueda: se cuenta)
		if not t.muerto then
			med.tiradas = med.tiradas + 1
			if t.info then t.info.hecha, t.info.motivo = true, "dejada" end
		end
		for k = #trabajos, 1, -1 do if trabajos[k] == t then table.remove(trabajos, k) end end
		r.trabajo = nil
	end
end

function V.SoltarCamino(r)
	if type(r) ~= "table" then return end
	pararTrabajo(r)
	r.meta, r.soltado = nil, true
	for k = #pedidos, 1, -1 do if pedidos[k] == r then table.remove(pedidos, k) end end
end

-- Cambió lo que dice r: nueva versión (y su aviso, fuera de la corutina: lo da el repartidor)
local function publicar(r, estado, pts, yardas, fino, fuente, motivo)
	r.estado, r.pts, r.yardas, r.fino, r.fuente, r.motivo = estado, pts, yardas, fino, fuente, motivo
	local info = r.trabajo and r.trabajo.info
	if info and (estado == "listo" or estado == "fallo") then
		info.hecha, info.motivo, info.puntos, info.yardas = true, motivo, pts, yardas
	end
	r.version = r.version + 1
	r.avisar = true
	if estado == "fallo" then
		r.reintento = P.Ahora() + (r.alInstante and 0 or REINTENTO_SEG)
		med.fallidas = med.fallidas + 1
	else
		r.reintento = nil
	end
	if estado ~= "buscando" and estado ~= "fallo" then r.rehaciendo = nil end
	-- (V.FuenteCamino: de dónde salió lo último de la flecha, para /alfa viaje y el banco; quien usa
	-- V.PedirCamino ya no pasa por V.Camino, que era quien lo ponía)
	if r.urgente then
		if estado == "listo" then Se.fuente = fuente elseif estado == "fallo" then Se.fuente = nil end
	end
end

local function avisar(r)
	if not r.avisar then return end
	r.avisar = nil
	if r.alCambiar then B.Intentar("viaje.buscador.alCambiar", r.alCambiar, r) end
end

---------------------------------------------------------------------------
-- Alcanzar al jugador: su proyección sobre el camino
---------------------------------------------------------------------------
-- La más adelantada de las que están a tu alcance (ALCANCE yd), mirando desde `desdeK` (lo ya
-- caminado) hasta ADELANTE_ALC yd más allá de la primera a tu alcance (una vuelta del camino que
-- pasa cerca más adelante no cuenta).
-- -> índice k (el tramo pts[k..k+1] -> pts[k+2..k+3]), t (0-1), yardas al camino | nil, nil, yardas
local function proyeccion(pts, px, py, desdeK)
	local n = #pts
	if n < 4 then return nil end
	local mejorK, mejorT, md = nil, 0, huge
	local recorrido, primeroEn = 0, nil
	for k = desdeK or 1, n - 3, 2 do
		local ax, ay, bx, by = pts[k], pts[k + 1], pts[k + 2], pts[k + 3]
		local vx, vy = bx - ax, by - ay
		local l2 = vx * vx + vy * vy
		local t = 0
		if l2 > 0 then
			t = ((px - ax) * vx + (py - ay) * vy) / l2
			if t < 0 then t = 0 elseif t > 1 then t = 1 end
		end
		local qx, qy = ax + vx * t - px, ay + vy * t - py
		local d = sqrt(qx * qx + qy * qy)
		-- (la más adelantada de las que están a tu alcance: nunca hacia atrás si hay una adelante)
		if d <= ALCANCE then
			mejorK, mejorT, md = k, t, d
			if not primeroEn then primeroEn = recorrido end
		elseif not mejorK and d < md then
			md = d
		end
		recorrido = recorrido + sqrt(l2)
		if primeroEn and recorrido > primeroEn + ADELANTE_ALC then break end
	end
	if mejorK then return mejorK, mejorT, md end
	return nil, nil, md
end

-- El camino de r desde ti: tu lugar, el punto del camino que sigue a tu proyección, ... la llegada.
-- -> pts, yardas, i (índice en r.pts del punto que sigue) | nil, yardas al camino
-- `lejos` (el V.Camino de antes, mientras se rehace desde ti): si estás más lejos que ALCANCE, de ti a un
-- punto del camino UNAS_YD más adelante de tu proyección (nunca al inicio viejo) y de ahí lo que sigue.
local UNAS_YD = 10
function V.CaminoDesde(r, px, py, out, lejos)
	local pts = type(r) == "table" and r.pts
	if not (pts and #pts >= 4 and px and py) then return nil end
	local k, t, d = proyeccion(pts, px, py, r.caminado or 1)
	local qx, qy
	if not k then
		if not lejos then return nil, d end
		-- (el tramo más cercano, de lo ya caminado en adelante, y UNAS_YD más allá de tu proyección)
		local md = huge
		for q = r.caminado or 1, #pts - 3, 2 do
			local ax, ay, bx, by = pts[q], pts[q + 1], pts[q + 2], pts[q + 3]
			local vx, vy = bx - ax, by - ay
			local l2 = vx * vx + vy * vy
			local tt = l2 > 0 and ((px - ax) * vx + (py - ay) * vy) / l2 or 0
			if tt < 0 then tt = 0 elseif tt > 1 then tt = 1 end
			local dd = yd(px, py, ax + vx * tt, ay + vy * tt)
			if dd < md then md, k, t = dd, q, tt end
		end
		if not k then return nil, d end
		local resta = UNAS_YD
		local ax, ay, bx, by = pts[k], pts[k + 1], pts[k + 2], pts[k + 3]
		qx, qy = ax + (bx - ax) * t, ay + (by - ay) * t
		while true do
			local bx2, by2 = pts[k + 2], pts[k + 3]
			local l = yd(qx, qy, bx2, by2)
			if l > resta or k + 4 > #pts then
				if l > 0 then qx, qy = qx + (bx2 - qx) / l * min(resta, l), qy + (by2 - qy) / l * min(resta, l) end
				break
			end
			resta = resta - l
			qx, qy = bx2, by2
			k = k + 2
		end
		t = 0
	end
	local sigue = k + 2
	-- (si la proyección cae justo en el punto que sigue, el de después)
	if t >= 0.999 and sigue + 2 <= #pts - 1 then sigue = sigue + 2 end
	if not qx then r.caminado = max(r.caminado or 1, k) end
	if out then for q = #out, 1, -1 do out[q] = nil end else out = {} end
	out[1], out[2] = px, py
	local largo = 0
	if qx then
		out[3], out[4] = qx, qy
		largo = yd(px, py, qx, qy) + yd(qx, qy, pts[sigue], pts[sigue + 1])
	else
		largo = yd(px, py, pts[sigue], pts[sigue + 1])
	end
	for q = sigue, #pts - 1, 2 do
		out[#out + 1] = pts[q]
		out[#out + 1] = pts[q + 1]
		if q > sigue then largo = largo + yd(pts[q - 2], pts[q - 1], pts[q], pts[q + 1]) end
	end
	if Se.CopiarCueva then Se.CopiarCueva(pts, out) end -- 1.6.2: la entrada de la cueva va con la copia
	return out, largo, sigue
end

-- ¿Estás cerca del camino de r? -> bool, yardas
-- 1.8.2 (33): `hasta` (el tramo pts[hasta..hasta+3] por donde va la flecha, Seguidor.lua): solo cuenta lo ya caminado y
-- ese tramo. Cerca de una parte de MÁS ADELANTE (cortaste una vuelta del camino) no es «en el camino» para la flecha: su
-- seguidor no salta hacia adelante y te mandaba de regreso a la parte de antes mientras este «sí, estás cerca» hacía
-- que pedir otro camino no buscara nada (prueba_182_rebuscas).
local function cercaDe(r, px, py, hasta)
	local pts = r.pts
	if not (pts and #pts >= 4) then return false, huge end
	if hasta then
		local md = huge
		for k = 1, min(hasta, #pts - 3), 2 do
			local ax, ay, bx, by = pts[k], pts[k + 1], pts[k + 2], pts[k + 3]
			local vx, vy = bx - ax, by - ay
			local l2 = vx * vx + vy * vy
			local t = l2 > 0 and ((px - ax) * vx + (py - ay) * vy) / l2 or 0
			if t < 0 then t = 0 elseif t > 1 then t = 1 end
			local d = yd(px, py, ax + vx * t, ay + vy * t)
			if d <= ALCANCE then return true, d end
			if d < md then md = d end
		end
		return false, md
	end
	local k, _, d = proyeccion(pts, px, py, 1)
	return k ~= nil, d
end

-- 1.8.2 (33): ¿pedir otra vez un camino ya hallado, desde (x1, y1), lo rehace desde ahí? Una sola respuesta: la usa
-- V.PedirCamino y la flecha antes de pedir (V.RehariaCamino, Seguir.lua). En el juego de Toxic la flecha «volvió a buscar»
-- 4,5 veces por camino; en el banco, 22 de cada 27 de esas vueltas no buscaban nada: pedían lo mismo otra vez.
local function rehace(r, x1, y1, hasta, ahora)
	if ahora < (r.noRehacerHasta or 0) then return false end
	-- (cerca del camino, pero desde otro piso junto a donde se buscó: bajo techo y el camino salió de
	-- afuera, o al revés; p. ej. Entrañas bajo las ruinas: se rehace desde tu piso. Caminando, entrar a un
	-- edificio lejos de la salida no cuenta)
	local ad = Se.Adentro()
	local d = r.desde
	if ad ~= nil and r.adentroSalida ~= nil and ad ~= r.adentroSalida and d and yd(d.x, d.y, x1, y1) <= ALCANCE then
		return true
	end
	return not cercaDe(r, x1, y1, hasta)
end

---------------------------------------------------------------------------
-- El trabajo de un pedido (una corutina)
---------------------------------------------------------------------------
local enemigos -- (Se.EnemigosPara, una vez por trabajo)

-- Los nodos de salida: tu piso (Piso.lua) si es de esta celda; si no, los cercanos (adentro/afuera)
local function nodosSalida(c, x1, y1)
	local Pi = P.Piso
	if Pi and Pi.NodoEn then
		-- (tu pedazo, leído aquí con el presupuesto de la búsqueda: el piso no lee a medias)
		local R0, C0 = celda(x1, y1)
		if R0 >= 0 and C0 >= 0 and R0 < 4096 and C0 < 4096 then Se.Leer(c, claveDe(R0, C0)) end
		local R, C, k = Pi.NodoEn(c, x1, y1)
		if R then
			local cx, cy = centro(R, C)
			return { { R, C, k, yd(x1, y1, cx, cy) } }, true
		end
	end
	return Se.SegunNado(c, Se.Cercanos(c, x1, y1, 4, nil, Se.Adentro())), false
end

-- Lo de la llegada (una vez por pedido): sus nodos (sin zonas escondidas) -> fin | nil
local function nodosLlegada(r)
	local fin = Se.Llegada(r.c, r.tx, r.ty, r.z2)
	return fin
end

-- La búsqueda plana (Se.Buscar) de nodos a nodos -> cadena | nil, motivo, vistos
local function plana(c, ini, fin, GR, GC, w, tope, enemigo)
	local metas = {}
	for _, n in ipairs(fin) do metas[idDe(n[1], n[2], n[3])] = true end
	local o = { mapa = c, ini = ini, metas = metas, GR = GR, GC = GC, W = w, tope = tope, enemigo = enemigo }
	local hallado, motivo, vistos = Se.Buscar(o)
	contarNodos(vistos)
	local cadena = hallado and Se.Cadena(o, hallado) or nil
	Se.SoltarBusqueda(o)
	if not cadena then return nil, motivo, vistos end
	return cadena, nil, vistos
end

-- Un árbol dentro de un pedazo (Dijkstra) desde unos nodos: el costo a cada puerta del pedazo
-- (y si llega, a una meta). -> { [id de puerta] = costo }, o (sus tablas: Se.SoltarBusqueda al acabar), metaHallada, costoMeta
local function arbol(c, ini, clave, g, metas, enemigo, alReves, medida)
	local puertas = {}
	local faltan = g and g.n or 0
	local metaId, metaG
	local idx = g and g.idx
	local o = { mapa = c, ini = ini, W = 0, dentro = clave, enemigo = enemigo, alReves = alReves, medida = medida }
	o.alCerrar = function(id, gc)
		if metas and metas[id] and not metaId then metaId, metaG = id, gc end
		if idx and idx[id] and not puertas[id] then
			puertas[id] = gc
			faltan = faltan - 1
			if faltan <= 0 and (not metas or metaId) then return true end
		end
	end
	local _, motivo, vistos = Se.Buscar(o)
	contarNodos(vistos)
	o.vistos, o.motivo = vistos, motivo
	return puertas, o, metaId, metaG
end

-- La búsqueda de arriba: de las puertas de la salida (con su costo) a las de la llegada (con lo
-- que les falta). A* sobre las puertas. -> lista de puertas (de la salida a la llegada), costo | nil
local function arriba(c, desde, hasta, GR, GC, mejor, enemigo, job)
	local G, DE, nG = Se.Prestar(), Se.Prestar(), 0
	local h = { n = 0, f = Se.Prestar(), v = Se.Prestar() }
	local function soltar()
		Se.Devolver(G, nG) Se.Devolver(DE, nG) Se.Devolver(h.f, nG) Se.Devolver(h.v, nG)
	end
	local empujar, sacar = Se.Empujar, Se.Sacar
	local function est(id)
		local R, C = deId(id)
		return W_ARRIBA * Se.Octil(R, C, GR, GC)
	end
	for id, g0 in pairs(desde) do
		G[id] = g0
		DE[id] = false
		nG = nG + 1
		empujar(h, g0 + est(id), id)
	end
	local fin, vistos = nil, 0
	mejor = mejor or huge
	local sinReloj = P.Reloj() == 0
	local cerr = Se.Estorbo and Se.Estorbo(c) -- (1.8.0: una puerta cerrada para ti cuesta lo mismo que en el fino)
	while true do
		if job.parar then soltar() return nil end
		local u, f = sacar(h)
		if not u then break end
		local gu = G[u]
		if f <= gu + est(u) + 1e-6 then
			if f >= mejor then break end
			vistos = vistos + 1
			local extra = hasta[u]
			if extra and gu + extra < mejor then mejor, fin = gu + extra, u end
			local g, i = Pu.DeNodo(c, u)
			if g then
				local a = g.ady[i]
				for q = 1, #a, 2 do
					local v, cv = a[q], a[q + 1]
					local viejo = G[v]
					-- (1.9.1: si ni sin recargos gana, no se mira si cae en un pueblo enemigo: eran casi todos)
					local gana = not viejo or gu + cv < viejo - 1e-6
					if gana and (enemigo or cerr) then
						local R2, C2 = deId(v)
						if enemigo and Se.EnemigoEn(enemigo, R2, C2) then cv = cv * (1 + ENEMIGO_EXTRA) end
						if cerr and cerr[R2 * 4096 + C2] then cv = Se.EsEvitada(c, R2, C2) and cv * (1 + Se.EVITA_VECES) or cv + Se.CIERRE_YD end
					end
					local nc = gu + cv
					if gana and (not viejo or nc < viejo - 1e-6) then
						if not viejo then nG = nG + 1 end
						G[v] = nc
						DE[v] = u
						empujar(h, nc + est(v), v)
					end
				end
			end
			-- (una puerta de ciudad tiene cientos de lados: el reloj se mira en cada una)
			if Se.EnLaBusqueda() and (sinReloj and vistos % 256 == 0 or not sinReloj and P.Reloj() - Ri.t0 > Ri.ms) then
				Se.Ceder()
			end
		end
	end
	med.puertasVistas = (med.puertasVistas or 0) + vistos
	-- (lo de la última búsqueda de arriba, para /alfa viaje y el banco)
	local nd, nh = 0, 0
	for _ in pairs(desde) do nd = nd + 1 end
	for _ in pairs(hasta) do nh = nh + 1 end
	med.arriba = { desde = nd, hasta = nh, vistos = vistos, hallada = fin ~= nil }
	if not fin then soltar() return nil, mejor end
	local lista = {}
	local id = fin
	while id do
		lista[#lista + 1] = id
		id = DE[id]
	end
	soltar()
	for a2 = 1, floor(#lista / 2) do lista[a2], lista[#lista + 1 - a2] = lista[#lista + 1 - a2], lista[a2] end
	return lista, mejor
end

-- Los puntos de la forma: tu lugar, cada puerta (su centro), la llegada
local function forma(lista, x1, y1, x2, y2)
	local pts = { x1, y1 }
	local largo = 0
	for _, id in ipairs(lista) do
		local R, C = deId(id)
		local x, y = centro(R, C)
		largo = largo + yd(pts[#pts - 1], pts[#pts], x, y)
		pts[#pts + 1], pts[#pts + 2] = x, y
	end
	largo = largo + yd(pts[#pts - 1], pts[#pts], x2, y2)
	pts[#pts + 1], pts[#pts + 2] = x2, y2
	return pts, largo
end

-- Un camino fino terminado: los puntos y lo de la llegada
local function terminarListo(r, c, cadena, x1, y1, fuente, enemigo)
	if r.trabajo then r.trabajo.fase = "alisar" r.adentroSalida = r.trabajo.adentro end
	local pts, largo = Se.Puntos(c, cadena, x1, y1, r.tx, r.ty, enemigo)
	local mR, mC, mK = deId(cadena[#cadena])
	ultimaMeta = { c, mR, mC, mK }
	r.meta = ultimaMeta
	r.desde = { x = x1, y = y1 }
	r.caminado = 1
	med.halladas = med.halladas + 1
	publicar(r, "listo", pts, largo, #pts / 2, fuente or "senderos", nil)
end

local REHACER_ESPERA = 3 -- s: si rehacer desde ti falla, se sigue con lo de antes y se espera esto
local function terminarFallo(r, motivo, alInstante)
	-- (rehacer desde tu lugar nuevo no salió: un punto sin camino, una roca suelta. El camino de
	-- antes sigue siendo bueno; se vuelve a intentar al rato)
	if r.rehaciendo and r.pts and (r.estado == "listo" or r.estado == "forma") and motivo ~= "error" then
		r.rehaciendo = nil
		r.noRehacerHasta = P.Ahora() + REHACER_ESPERA
		med.rehacerFallo = (med.rehacerFallo or 0) + 1
		local info = r.trabajo and r.trabajo.info
		if info then info.hecha, info.motivo = true, motivo end
		return
	end
	r.alInstante = alInstante and true or nil
	publicar(r, "fallo", nil, nil, nil, nil, motivo)
end

-- La búsqueda de un pedido desde (x1, y1). Corre en su corutina.
-- La llegada más cerca en alguna zona de tu salida, cuando la celda del destino no se une con ella.
--   * con la altura del destino (1.5.8, Forjaz: la celda del PNJ es la montaña de encima de su cuarto): a 3 celdas o
--     menos y SOLO en un piso de altura conocida a PISO yd o menos de la suya. Dalaran tras su cúpula y la Muralla de
--     Cringris siguen cerradas.
--   * sin ella (1.9.1, la Biblioteca del Monasterio Escarlata: el juego da el punto de la misión sin altura y su celda es
--     la montaña de debajo del edificio): solo si el destino es de un pedazo chico, de puro terreno
--     (altura desconocida: la montaña bajo el edificio) y el suelo unido está a 2 celdas o menos (25 yd). Con un piso
--     conocido ahí, está cerrado de verdad: el otro lado de la Muralla de Cringris.
-- -> lista de nodos | nil
local ZONA_CHICA = 7 -- (las zonas van de la más grande a la más chica: hasta la 6, tierras grandes, como en Seguir.lua)
local function otraLlegada(r, todos, fin)
	if #todos == 0 then return nil end
	local c, radio = r.c, 3
	if r.z2 then
		if Se.CeldaCalza(c, r.tx, r.ty, r.z2) then return nil end
	else
		radio = 2
		for _, n in ipairs(fin) do
			local zn = Se.ZonaDe(c, n[1], n[2], n[3])
			if not zn or zn < ZONA_CHICA or Se.AlturaDe(c, n[1], n[2], n[3]) then return nil end
		end
	end
	local zonas = {}
	for _, n in ipairs(todos) do
		local zn = Se.ZonaDe(c, n[1], n[2], n[3])
		if zn then zonas[zn] = true end
	end
	local fin2 = Se.CercanosEnZonas(c, r.tx, r.ty, radio, zonas, r.z2, r.z2 ~= nil)
	return #fin2 > 0 and fin2 or nil
end

local function buscarDesde(job)
	local r, x1, y1 = job.r, job.x1, job.y1
	local c = r.c
	-- 1. el paquete del mapa a pie (al entrar se espera: la flecha va recta, nunca la red)
	job.fase = "paquete"
	while not V.SenderosListos(c) do
		if not Se.Partes(c) then return terminarFallo(r, "sinDatos", true) end
		local k = Se.FranjaDe(c, x1) or 1
		if Se.Pedida(c, k) and not Se.FranjaLista(c, k) then return terminarFallo(r, "sinDatos", true) end
		if P.sincrono then
			if Se.Cargar(c, k) then break end
		end
		-- (la franja se carga en su cuadro, fuera de la búsqueda: el repartidor la carga cuando se pueda; al entrar,
		-- a los 8 s; tras un barco o un portal, a los 1,5 s. Mientras, la flecha va recta)
		r.motivo = P.EnCombate() and "combate" or "esperando"
		job.espera = true
		job.franja, job.franjaMapa = k, c
		coroutine.yield()
		job.espera = nil
	end
	r.motivo = nil
	local recto = yd(x1, y1, r.tx, r.ty)
	-- 2. salida y llegada (la de la llegada, una vez por pedido)
	job.fase = "salida"
	local ini, conPiso = nodosSalida(c, x1, y1)
	Se.CederSiToca()
	local fin = r.fin
	if not fin then fin = nodosLlegada(r) r.fin = fin Se.CederSiToca() end
	if #ini == 0 or #fin == 0 then return terminarFallo(r, "sinDatos", true) end
	local i2, f2 = Se.MismaZona(c, ini, fin)
	if not i2 and conPiso then
		-- (1.5.10: a pie no se une, pero de tu piso te puedes dejar caer hasta allá)
		-- (solo hacia la zona grande: en Forjaz, la celda del PNJ es la montaña de encima, una zona chica; lo resuelve
		-- «otra llegada», abajo)
		i2, f2 = Se.ZonaAlcanza(c, ini, fin, 1)
	end
	if not i2 and conPiso then
		-- (tu piso seguido no se une: pudo perderse; los cercanos por adentro/afuera)
		i2, f2 = Se.MismaZona(c, Se.Cercanos(c, x1, y1, 4, nil, Se.Adentro()), fin)
	end
	local todos
	if not i2 then
		-- 1.5.5: sin tu altura, el piso de salida se adivina; si no se une con la llegada, cuentan los
		-- otros pisos de ahí que sí se unen.
		todos = Se.Cercanos(c, x1, y1, 4)
		i2, f2 = Se.MismaZona(c, todos, fin)
		if i2 then job.otroPiso = true end
	end
	if not i2 and todos then
		local fin2 = otraLlegada(r, todos, fin)
		if fin2 then
			i2, f2 = Se.MismaZona(c, todos, fin2)
			if i2 then job.otraLlegada = true med.otraLlegada = (med.otraLlegada or 0) + 1 end
		end
	end
	if not i2 then i2, f2 = Se.ZonaAlcanza(c, ini, fin) end -- (1.5.10)
	-- (1.9.1: tu piso es de una zona chica, pero de otro piso de ahí se baja o se bucea hasta allá)
	if not i2 and todos then i2, f2 = Se.ZonaAlcanza(c, todos, fin) end
	if not i2 then
		med.alInstante = (med.alInstante or 0) + 1
		return terminarFallo(r, "sinCamino", true)
	end
	ini, fin = i2, f2
	-- (1.5.7, H3: los pueblos de la otra facción arman su conjunto la primera vez: en su propio pedazo)
	Se.CederSiToca()
	enemigos = Se.EnemigosPara({ mapa = c, x1 = x1, y1 = y1, x2 = r.tx, y2 = r.ty })
	Se.CederSiToca()
	local enemigo = enemigos
	local GR, GC = celda(r.tx, r.ty)
	-- 3. lo corto: plano
	if recto < CORTA then
		med.cortas = med.cortas + 1
		local cadena = plana(c, ini, fin, GR, GC, W_CORTA, TOPE_CORTA, enemigo)
		if cadena then return terminarListo(r, c, cadena, x1, y1, "senderos", enemigo) end
		if job.parar then return end
	end
	-- 4. por niveles, si hay puertas en los dos pedazos
	local R1, C1 = ini[1][1], ini[1][2]
	local cs, cg = claveDe(R1, C1), claveDe(fin[1][1], fin[1][2])
	local gs = Pu.De(c, cs)
	Se.CederSiToca()
	local gg = gs and Pu.De(c, cg)
	Se.CederSiToca()
	if gs and gg then
		med.porNivel = med.porNivel + 1
		-- lo de la llegada: el costo de cada puerta de su pedazo a la llegada (una vez por pedido)
		local metas = {}
		for _, n in ipairs(fin) do metas[idDe(n[1], n[2], n[3])] = true end
		local hasta = r.puertasMeta
		job.fase = "arbolMeta"
		if not hasta or r.puertasClave ~= cg then
			local finIni = {}
			for _, n in ipairs(fin) do finIni[#finIni + 1] = { n[1], n[2], n[3], 0 } end
			local oFin
			hasta, oFin = arbol(c, finIni, cg, gg, nil, enemigo, true)
			Se.SoltarBusqueda(oFin) -- (2.0.0: esas tablas se quedaban vivas en las medidas hasta la búsqueda que sigue)
			r.puertasMeta, r.puertasClave = hasta, cg
			local nh = 0
			for _ in pairs(hasta) do nh = nh + 1 end
			med.ultimaMeta = { clave = cg, puertas = gg.n, alcanzadas = nh, fin = #fin, vistos = oFin.vistos }
		end
		if job.parar then return end
		-- lo de la salida: el costo a cada puerta de su pedazo (y a la llegada, si es del mismo)
		job.fase = "arbolSalida"
		local desde, oIni, metaId, metaG = arbol(c, ini, cs, gs, cs == cg and metas or nil, enemigo)
		if job.parar then return end
		job.fase = "arriba"
		local lista, costo = arriba(c, desde, hasta, GR, GC, metaG, enemigo, job)
		job.fase = "refinar"
		if job.parar then return end
		if not lista and metaId then
			-- (lo directo dentro del pedazo gana)
			local cadena = Se.Cadena(oIni, metaId)
			Se.SoltarBusqueda(oIni)
			return terminarListo(r, c, cadena, x1, y1, "senderos", enemigo)
		end
		if not lista then
			Se.SoltarBusqueda(oIni)
		else
			-- la forma, al instante
			local fpts, flargo = forma(lista, x1, y1, r.tx, r.ty)
			r.desde = { x = x1, y = y1 }
			r.adentroSalida = job.adentro
			r.caminado = 1
			med.formas = med.formas + 1
			publicar(r, "forma", fpts, flargo, 1, "forma", nil)
			-- el camino fino, pedazo a pedazo (lo de adelante primero)
			local cadena = Se.Cadena(oIni, lista[1])
			Se.SoltarBusqueda(oIni)
			local tramos = 0
			for q = 2, #lista do
				if job.parar then return end
				local a, b = lista[q - 1], lista[q]
				local Ra, Ca = deId(a)
				local Rb, Cb, kb = deId(b)
				if claveDe(Ra, Ca) ~= claveDe(Rb, Cb) then
					cadena[#cadena + 1] = b
				else
					local Rr, Cr, kr = deId(a)
					local o = { mapa = c, ini = { { Rr, Cr, kr, 0 } }, metas = { [b] = true }, GR = Rb, GC = Cb, W = W_FINO,
						dentro = claveDe(Ra, Ca), enemigo = enemigo }
					local hallado, motivo, vistos = Se.Buscar(o)
					contarNodos(vistos)
					if not hallado then
						Se.SoltarBusqueda(o)
						-- (las puertas dicen que se unen y la celda no: datos de otra versión) plano desde aquí
						job.incoherente = true
						break
					end
					local n0 = #cadena
					Se.Cadena(o, hallado, cadena)
					Se.SoltarBusqueda(o)
					-- (la primera de lo nuevo es la última de antes)
					table.remove(cadena, n0 + 1)
					tramos = tramos + 1
					if tramos == PUBLICAR_FINO and q < #lista then
						-- lo primero fino: alisado, y lo demás por las puertas que faltan
						local ppts = Se.Puntos(c, cadena, x1, y1, centro(deId(cadena[#cadena])))
						local nfino = #ppts / 2
						local largo = 0
						for k = 1, #ppts - 3, 2 do largo = largo + yd(ppts[k], ppts[k + 1], ppts[k + 2], ppts[k + 3]) end
						-- (el último punto de lo fino es el centro de la puerta b: lo demás sigue)
						for k = q + 1, #lista do
							local x, y = centro(deId(lista[k]))
							largo = largo + yd(ppts[#ppts - 1], ppts[#ppts], x, y)
							ppts[#ppts + 1], ppts[#ppts + 2] = x, y
						end
						largo = largo + yd(ppts[#ppts - 1], ppts[#ppts], r.tx, r.ty)
						ppts[#ppts + 1], ppts[#ppts + 2] = r.tx, r.ty
						publicar(r, "forma", ppts, largo, nfino, "forma", nil)
					end
				end
			end
			if not job.incoherente then
				-- lo último: de la última puerta a la llegada
				local u = lista[#lista]
				local Ru, Cu, ku = deId(u)
				local o = { mapa = c, ini = { { Ru, Cu, ku, 0 } }, metas = metas, GR = GR, GC = GC, W = W_FINO,
					dentro = cg, enemigo = enemigo }
				local hallado, _, vistos = Se.Buscar(o)
				contarNodos(vistos)
				if not hallado then Se.SoltarBusqueda(o) end
				if hallado then
					local n0 = #cadena
					Se.Cadena(o, hallado, cadena)
					Se.SoltarBusqueda(o)
					table.remove(cadena, n0 + 1)
					return terminarListo(r, c, cadena, x1, y1, "senderos", enemigo)
				end
				job.incoherente = true
			end
			med.incoherentes = (med.incoherentes or 0) + 1
		end
		-- (las puertas no hallaron camino aunque las zonas se unen: se busca plano)
	end
	-- 5. plano (sin puertas en esos pedazos, o lo de arriba no alcanzó)
	if job.parar then return end
	med.planas = med.planas + 1
	-- (por qué: para /alfa viaje y el banco)
	med.porQuePlana = not gs and "sinPuertasSalida" or not gg and "sinPuertasLlegada" or job.incoherente and "incoherente"
		or "sinCaminoArriba"
	job.fase = "plana"
	local cadena, motivo = plana(c, ini, fin, GR, GC, recto >= 1200 and 1.0 or W_CORTA, TOPE_PLANA, enemigo)
	if cadena then return terminarListo(r, c, cadena, x1, y1, "senderos", enemigo) end
	if job.parar then return end
	return terminarFallo(r, motivo or "sinCamino", false)
end

---------------------------------------------------------------------------
-- El repartidor: un pedazo por cuadro de cada trabajo (la flecha primero, con lo suyo)
---------------------------------------------------------------------------
local enCuadro = false
local tick
local tickFn = function() tick() end
local function otroCuadro()
	if enCuadro then return end
	enCuadro = true
	if B.PorPedazos and not P.sincrono then B.PorPedazos(tickFn) end -- (1.7.2: uno para toda la búsqueda)
end

-- 1.5.8: nada pesado al entrar. Los ENTRANDO s tras una pantalla de carga (o mientras se anima algo de Alfa) solo
-- carga la flecha, y solo lo de su salida y su llegada (las franjas de esas filas de pedazos: las búsquedas dentro
-- de un pedazo ya no leen el de al lado) y el
-- grafo de puertas: con eso sale la forma de la ruta y el camino fino cerca de ti. Lo de en medio de una caminata
-- larga, y todo lo de fondo (medir para el plan, leer tu pedazo), espera a que pase la entrada.
local ENTRANDO = 30
local function franjaPermitida(job, mapa, k)
	if P.Ahora() - Se.Entro() >= ENTRANDO then return true end
	if not job.urgente then return false end
	if not k then return true end -- (el grafo de puertas)
	local r = job.r
	for _, x in ipairs({ job.x1 or r.tx, r.tx }) do
		if Se.FranjaDeFila(mapa, floor(floor(2048 - x / CEL) / 64)) == k then return true end
	end
	return false
end

local function cargarEsperaYa(job)
	if not Se.PuedeCargar() then return false end
	if job.franja and not franjaPermitida(job, job.franjaMapa, job.franja) then
		med.esperaEntrada = (med.esperaEntrada or 0) + 1
		return false
	end
	if job.puertas and not franjaPermitida(job, job.puertas, nil) then return false end
	local Tr = Se.Tarea()
	local espera = job.urgente and ESPERA_CUADROS or 10
	if Tr and Tr.Queda and Tr.Queda() < (Tr.TOPE or 8) * 0.5 and (job.esperaCuadros or 0) < espera then
		job.esperaCuadros = (job.esperaCuadros or 0) + 1
		return false
	end
	job.esperaCuadros = nil
	local mapa, k = job.franjaMapa, job.franja
	job.franja, job.franjaMapa = nil, nil
	if k then Se.Cargar(mapa, k) end
	-- (el grafo de puertas de un continente: también solo, en su cuadro)
	if job.puertas then
		local m = job.puertas
		job.puertas = nil
		Pu.Cargar(m)
	end
	return true
end
-- 1.8.1 (punto 15): lo de la flecha no espera los 8 s de la entrada, solo Se.ESPERA_FLECHA (Senderos.lua)
local function cargarEspera(job)
	local antes = Se.precargando
	if job.urgente and Se.PuedeCargarFlecha and Se.PuedeCargarFlecha() then Se.precargando = true end
	local si = cargarEsperaYa(job)
	Se.precargando = antes
	return si
end

-- Corre un pedazo del trabajo con `ms` ms -> ms gastados
local function correr(job, ms)
	local Tr = Se.Tarea()
	local tt = Tr and Tr.Abrir()
	Ri.co, Ri.t0, Ri.ms, Ri.tarea = job.co, P.Reloj(), ms, job
	local ok, err = coroutine.resume(job.co)
	local gasto = P.Reloj() - Ri.t0
	Ri.co, Ri.tarea = nil, nil
	-- (un error a la mitad de algo que no cede no deja la búsqueda sin ceder para siempre)
	Ri.noCeder = false
	if not ok then med.errores = (med.errores or 0) + 1 med.ultimoError = tostring(err) end
	if Tr then Tr.Cerrar(tt) end
	job.empezado = true
	if gasto > (med.peorPedazo or 0) and not P.sincrono then med.peorPedazo, med.peorFase = gasto, job.fase end
	if gasto > ms + 1 and job.fase and not P.sincrono then
		local pf = med.largosPorFase or {}
		med.largosPorFase = pf
		pf[job.fase] = (pf[job.fase] or 0) + 1
	end
	local r = job.r
	if not ok then
		if r.trabajo == job then
			r.trabajo = nil
			terminarFallo(r, "error", false)
		end
		job.muerto = true
		-- 1.8.3 (49): el error se guarda con lo que buscaba (la fase), no solo el texto: /alfa errores y leer_juego.py lo dicen
		if B.Error then B.Error(("Buscador (%s): %s"):format(tostring(job.fase or "?"), tostring(err))) end
	elseif coroutine.status(job.co) == "dead" then
		job.muerto = true
		if r.trabajo == job then r.trabajo = nil end
		-- (recién terminado: si llegó tarde y ya no estás cerca, el repartidor lo rehace desde ti)
		r.revisarTarde = true
	end
	return gasto
end

local rehacerSiToca -- abajo

tick = function()
	enCuadro = false
	if #trabajos == 0 then return end
	local t0 = P.Reloj()
	local pelea = P.EnCombate()
	local Tr = Se.Tarea()
	-- la flecha (urgente): MS ms suyos; lo demás: lo que deje N.Tarea
	local espera = Tr and Tr.Cede and Tr.Cede() -- (1.7.2: el jugador espera otra cosa; lo de fondo, después)
	local quedaU = pelea and MS_PELEA or MS_URGENTE
	local tU = 0 -- (lo de la flecha en este cuadro, sin cargas de paquetes: lo que se mide contra su presupuesto)
	for pase = 1, 2 do
		local urg = pase == 1
		for k = 1, #trabajos do
			local job = trabajos[k]
			if job and not job.muerto and (job.urgente and true or false) == urg and not job.parar then
				if urg and job.cuadro == P.Ahora() then
					-- (ya tuvo su pedazo en este cuadro, al pedirse)
				elseif job.franja or job.puertas then
					cargarEspera(job)
				elseif pelea and not job.empezado and not urg then
					-- (en pelea solo empieza la de la flecha, MS_PELEA ms por cuadro; lo demás espera a salir)
					job.r.motivo = "combate"
				else
					local ms
					if urg then
						ms = quedaU
						if not pelea and ms == MS_URGENTE and job.r.estado == "buscando" then ms = MS_PRIMERO end
					else
						ms = min(Tr and Tr.Queda and Tr.Queda() or MS_URGENTE, MS_FONDO)
						if P.Ahora() < (Se.calma or 0) then ms = min(ms, 1) end
						if pelea then ms = min(ms, MS_PELEA) end
						if espera then ms = 0 end
					end
					if ms >= MS_FONDO_MIN or (urg and ms > 0) then
						local antes = med.cargar or 0
						local g = correr(job, ms)
						if urg then
							quedaU = max(0, quedaU - g)
							-- (cargar una franja va en su cuadro y se mide aparte: med.peorCarga)
							if (med.cargar or 0) == antes then tU = tU + g end
						end
					end
				end
			end
		end
	end
	-- los terminados se van; sus avisos, fuera de la corutina
	for k = #trabajos, 1, -1 do
		local job = trabajos[k]
		if job.muerto or job.parar then table.remove(trabajos, k) end
	end
	for _, r in ipairs(pedidos) do
		if r.avisar then avisar(r) end
		if rehacerSiToca then rehacerSiToca(r) end
	end
	local gasto = P.Reloj() - t0
	-- (el cuadro de la flecha: su presupuesto; el de todo el repartidor, con lo de fondo de N.Tarea, aparte)
	if tU > med.peorCuadro then med.peorCuadro = tU end
	if gasto > (med.peorRepartidor or 0) then med.peorRepartidor = gasto end
	-- (cuántos cuadros de la flecha pasan del presupuesto: un pico suelto es la basura del juego; muchos, un tirón)
	if tU > 0 then
		med.cuadros = (med.cuadros or 0) + 1
		if tU > MS_URGENTE + 1 then med.cuadrosLargos = (med.cuadrosLargos or 0) + 1 end
	end
	if #trabajos > 0 then otroCuadro() elseif Bu.AlQuedarQuieto then Bu.AlQuedarQuieto() end
end
Bu.Tick = tick

-- 1.5.2: «sin camino» al instante: si ningún piso cerca de la salida comparte zona unida con la llegada, se
-- sabe sin buscar. Aquí sin corutina, y solo con los pedazos de las dos puntas ya leídos (nada se lee a medias).
-- -> true si de seguro no hay camino
local function sinCaminoYa(r, x1, y1)
	local c = r.c
	if not V.SenderosListos(c) then return false end
	local R1, C1 = celda(x1, y1)
	local R2, C2 = celda(r.tx, r.ty)
	if not (Se.EstaAbierto(c, claveDe(R1, C1)) and Se.EstaAbierto(c, claveDe(R2, C2))) then return false end
	local antes = Ri.noCeder
	Ri.noCeder = true
	local ok, res = B.Intentar("viaje.buscador.sinCaminoYa", function()
		local todos = Se.Cercanos(c, x1, y1, 4)
		local fin = r.fin or Se.Llegada(c, r.tx, r.ty, r.z2)
		if #todos == 0 or #fin == 0 then return false end
		if Se.MismaZona(c, todos, fin) then return false end
		-- (1.9.1: ni cuando se baja o se bucea hasta allá: esta cuenta corta no miraba las bajadas y decía «sin camino»)
		if Se.ZonaAlcanza(c, todos, fin) then return false end
		if otraLlegada(r, todos, fin) then return false end
		return true
	end)
	Ri.noCeder = antes
	return ok and res == true
end

-- Empieza (o encola) la búsqueda de r desde (x1, y1)
local function empezar(r, x1, y1)
	if r.trabajo then return end
	if sinCaminoYa(r, x1, y1) then
		med.buscadas = med.buscadas + 1
		med.alInstante = (med.alInstante or 0) + 1
		local R1i, C1i = celda(x1, y1)
		med.ultima = { mapa = r.c, x1 = x1, y1 = y1, x2 = r.tx, y2 = r.ty, R1 = R1i, C1 = C1i, hecha = true, motivo = "sinCamino" }
		r.desde = { x = x1, y = y1 }
		-- (como al rehacer: si ya había camino, se sigue con él)
		if r.pts and (r.estado == "listo" or r.estado == "forma") then
			r.noRehacerHasta = P.Ahora() + 3
			return
		end
		r.alInstante = true
		publicar(r, "fallo", nil, nil, nil, nil, "sinCamino")
		avisar(r)
		return
	end
	local job = { r = r, x1 = x1, y1 = y1, urgente = r.urgente, adentro = Se.Adentro() }
	job.co = coroutine.create(function() buscarDesde(job) end)
	r.trabajo = job
	if r.estado ~= "buscando" then r.rehaciendo = true med.rehechas = med.rehechas + 1 end
	med.buscadas = med.buscadas + 1
	-- (para /alfa viaje y el banco: de dónde a dónde fue la última; hecha y motivo al terminar)
	local R1i, C1i = celda(x1, y1)
	job.info = { mapa = r.c, x1 = x1, y1 = y1, x2 = r.tx, y2 = r.ty, R1 = R1i, C1 = C1i, hecha = false }
	med.ultima = job.info
	trabajos[#trabajos + 1] = job
	if P.sincrono then
		-- (las herramientas, sin cuadros: de una vez)
		local vueltas = 0
		while not job.muerto and vueltas < 100000 do
			vueltas = vueltas + 1
			if job.franja then
				local mapa, k = job.franjaMapa, job.franja
				job.franja, job.franjaMapa = nil, nil
				Se.Cargar(mapa, k)
			end
			if job.puertas then
				local m = job.puertas
				job.puertas = nil
				Pu.Cargar(m)
			end
			correr(job, 1e9)
			if job.espera and not V.SenderosListos(r.c) and vueltas > 3 then break end
		end
		for k = #trabajos, 1, -1 do if trabajos[k] == job then table.remove(trabajos, k) end end
		if r.trabajo == job then r.trabajo = nil end
		avisar(r)
		return
	end
	-- (la de la flecha corre su primer pedazo ya, en el cuadro en que se pide, como antes: lo corto y el «sin
	-- camino» salen sin esperar al cuadro que sigue. En este cuadro el repartidor ya no le da otro)
	-- 1.7.1 (L1): menos si se pide desde un pedazo de fondo (abrir «Tu ruta» al acabar de pensarla): sus 3 ms irían
	-- en el mismo cuadro que abrir la guía; corre en el que sigue.
	local Tr = Se.Tarea()
	local enPedazo = Tr and Tr.Dentro and Tr.Dentro() or false
	if r.urgente and not P.EnCombate() and V.SenderosListos(r.c) and not coroutine.running() and not enPedazo then
		job.cuadro = P.Ahora()
		correr(job, MS_URGENTE)
		if job.muerto then
			for k = #trabajos, 1, -1 do if trabajos[k] == job then table.remove(trabajos, k) end end
			avisar(r)
			return
		end
	end
	otroCuadro()
end

-- Un camino que llegó tarde: si la última pregunta fue hace poco y desde lejos de él, se rehace
rehacerSiToca = function(r)
	-- (solo el de la flecha y solo en el cuadro en que su búsqueda terminó: un destino que ya nadie pide no
	-- se vuelve a buscar)
	if not r.revisarTarde then return end
	r.revisarTarde = nil
	if not r.urgente or r.trabajo or not r.pts or r.estado == "fallo" then return end
	local u = r.ultima
	if not u or P.Ahora() - u.en > REHACER_SEG or u.hecho then return end
	u.hecho = true
	if r.desde and r.desde.x == u.x and r.desde.y == u.y then return end
	if not cercaDe(r, u.x, u.y) then
		-- (1.8.2, 33: una vuelta a buscar más, la de «llegó tarde»: Atorado.lua la cuenta aparte)
		if P.Atorado then P.Atorado.Contar("reTarde") end
		empezar(r, u.x, u.y)
	end
end

---------------------------------------------------------------------------
-- Lo que se pregunta
---------------------------------------------------------------------------
-- 1.8.1 (punto 15): ¿el pedido r espera datos? (el paquete del mapa a pie, una de sus franjas o el grafo de puertas
-- del continente: tras una pantalla de carga, o mientras el trabajo de fondo no deja cargar). Para medir en qué se
-- va el tiempo de la flecha (Seguir.lua): r.motivo solo dice la espera del paquete, no la de las puertas.
function V.EsperaDatos(r)
	if type(r) ~= "table" then return false end
	if r.motivo == "esperando" then return true end
	for k = 1, #trabajos do
		local job = trabajos[k]
		if job and job.r == r and not job.muerto then return (job.franja or job.puertas or job.espera) and true or false end
	end
	return false
end

-- 1.9.1 (2 y 3): cambió lo que se rodea: lo ya buscado no sirve (se pedía otra vez y volvía el camino de antes).
function V.SoltarTodos()
	local l = {}
	for i, r in ipairs(pedidos) do l[i] = r end
	for _, r in ipairs(l) do V.SoltarCamino(r) end
end

function V.PedirCamino(c, x1, y1, x2, y2, op)
	c, x1, y1, x2, y2 = tonumber(c), tonumber(x1), tonumber(y1), tonumber(x2), tonumber(y2)
	if not (c and x1 and y1 and x2 and y2) then return nil, "punto" end
	op = type(op) == "table" and op or nil
	local z2 = op and tonumber(op.z2) or nil
	local llave, R2, C2 = llaveDe(c, x2, y2, z2)
	local r = buscarPedido(llave)
	if op and op.leer then
		if not r then return nil, "sinCache" end
		return r
	end
	local ahora = P.Ahora()
	if not r then
		r = { estado = "buscando", version = 1, llave = llave, c = c, tx = x2, ty = y2, z2 = z2, R2 = R2, C2 = C2,
			urgente = not (op and op.urgente == false) }
		table.insert(pedidos, 1, r)
		med.pedidos = med.pedidos + 1
		for k = #pedidos, MAX_PEDIDOS + 1, -1 do
			local viejo = pedidos[k]
			if viejo.trabajo and viejo.urgente and k <= MAX_PEDIDOS + 2 then break end
			V.SoltarCamino(viejo)
		end
	end
	if op and op.alCambiar then r.alCambiar = op.alCambiar end
	-- (la flecha tiene UN destino: el último pedido urgente es el suyo; los demás urgentes de antes pasan
	-- a lo que deje N.Tarea y no le quitan su presupuesto)
	if not (op and op.urgente == false) then
		for _, otro in ipairs(pedidos) do
			if otro ~= r and otro.urgente then
				otro.urgente = false
				if otro.trabajo then otro.trabajo.urgente = false end
			end
		end
		r.urgente = true
		if r.trabajo then r.trabajo.urgente = true end
	end
	r.usado = ahora
	local u = r.ultima
	if not u then u = {} r.ultima = u end
	u.x, u.y, u.en, u.hecho = x1, y1, ahora, nil
	-- en vuelo: nunca se tira (al terminar, si ya no estás cerca, se rehace desde ti)
	if r.trabajo then return r end
	if r.estado == "fallo" then
		local f = r.desde
		local movido = not f or yd(f.x, f.y, x1, y1) >= REINTENTO_YD
		if r.alInstante then
			local R1, C1 = celda(x1, y1)
			movido = not r.falloR or r.falloR ~= R1 or r.falloC ~= C1
		end
		-- (1.5.8, integración: op.otraVez = quien pregunta sabe que algo cambió sin moverte —saliste de un
		-- edificio, cambiaste de piso, el fallo fue de paso—: se busca otra vez ya; ver Seguir.lua, senalFallo)
		if (ahora >= (r.reintento or 0) and movido) or (op and op.otraVez) then
			r.falloR, r.falloC = celda(x1, y1)
			r.desde = { x = x1, y = y1 }
			empezar(r, x1, y1)
		end
		return r
	end
	if r.estado == "listo" or r.estado == "forma" then
		if rehace(r, x1, y1, op and tonumber(op.hasta), ahora) then empezar(r, x1, y1) end
		return r
	end
	-- buscando sin trabajo (lo nuevo, o lo que esperó la pelea)
	if r.estado == "buscando" then
		r.desde = r.desde or { x = x1, y = y1 }
		r.falloR, r.falloC = celda(x1, y1)
		empezar(r, x1, y1)
	end
	return r
end

-- 1.8.2 (33): ¿V.PedirCamino(…, { hasta = hasta }) desde (x1, y1) buscaría algo con el pedido r? Sin buscar ni tocar
-- nada: la flecha lo pregunta antes de volver a pedir (Seguir.lua). Con uno en vuelo, no (al terminar, si ya no estás
-- cerca, se rehace solo); sin camino o buscando, lo decide quien pregunta (sus esperas tras un fallo).
function V.RehariaCamino(r, x1, y1, hasta)
	if type(r) ~= "table" or r.soltado or r.trabajo then return false end
	if r.estado ~= "listo" and r.estado ~= "forma" then return true end
	return rehace(r, x1, y1, tonumber(hasta), P.Ahora())
end

-- 1.9.1 (9): la flecha vuelve a un destino que dejó hace poco (fuiste por tu cuerpo, la guía cambió de paso y regresó)
-- con el pedido que ya tenía: vuelve a ser el suyo, sin pedir ni buscar nada. -> false si ya se soltó (hay que pedirlo)
function V.RetomarCamino(r, alCambiar)
	if type(r) ~= "table" or r.soltado then return false end
	local esta = false
	for k = 1, #pedidos do
		if pedidos[k] == r then
			table.remove(pedidos, k)
			table.insert(pedidos, 1, r)
			esta = true
			break
		end
	end
	if not esta then return false end
	for _, otro in ipairs(pedidos) do
		otro.urgente = otro == r
		if otro.trabajo then otro.trabajo.urgente = otro.urgente end
	end
	r.usado = P.Ahora()
	r.alCambiar = alCambiar or r.alCambiar
	return true
end

function Bu.Pedidos() return pedidos end

---------------------------------------------------------------------------
-- La vista recta
---------------------------------------------------------------------------
function V.VistaRecta(c, x1, y1, x2, y2)
	c, x1, y1, x2, y2 = tonumber(c), tonumber(x1), tonumber(y1), tonumber(x2), tonumber(y2)
	if not (c and x1 and y1 and x2 and y2) or not V.SenderosListos(c) then return false end
	if yd(x1, y1, x2, y2) > VISTA_MAX then return false end
	local R1, C1 = celda(x1, y1)
	local R2, C2 = celda(x2, y2)
	-- (solo con los pedazos ya leídos: la vista no lee nada en el cuadro de quien pregunta)
	if not (Se.EstaAbierto(c, claveDe(R1, C1)) and Se.EstaAbierto(c, claveDe(R2, C2))) then return false end
	local k1
	local Pi = P.Piso
	if Pi and Pi.NodoEn then
		local R, C, k = Pi.NodoEn(c, x1, y1)
		if R == R1 and C == C1 then k1 = k end
	end
	local capas = {}
	if not k1 then
		local n = Se.CapasDe(c, R1, C1, capas)
		if n == 0 then return false end
		k1 = capas[1]
	end
	local fl = Se.Bandera(c, R1, C1, k1)
	if not fl then return false end
	local tope = max(1.3, Se.CostoDe(fl))
	local n = Se.CapasDe(c, R2, C2, capas)
	for q = 1, n do
		if Se.Derecho(c, R1, C1, R2, C2, k1, capas[q], tope, enemigos) then return true end
	end
	return false
end

---------------------------------------------------------------------------
-- Lo de antes (mismo nombre, el buscador nuevo por dentro)
---------------------------------------------------------------------------
local caminoRed = V.Camino -- (la red de los bots, Datos.lua: último recurso corto)
Se.RedVieja = caminoRed

-- (el V.Sendero de antes: alTerminar(b) al terminar una búsqueda)
function V.Sendero(mapa, x1, y1, x2, y2, out, alTerminar, z2, op)
	mapa, x1, y1, x2, y2, z2 = tonumber(mapa), tonumber(x1), tonumber(y1), tonumber(x2), tonumber(y2), tonumber(z2)
	if not (mapa and x1 and y1 and x2 and y2) then return nil, "punto" end
	local leer = type(op) == "table" and op.leer
	local r, info
	if leer then
		r, info = V.PedirCamino(mapa, x1, y1, x2, y2, { z2 = z2, leer = true })
		if not r then return nil, info end
	else
		r = V.PedirCamino(mapa, x1, y1, x2, y2, { z2 = z2, alCambiar = alTerminar and function(rr)
			if rr.estado == "listo" or rr.estado == "fallo" then alTerminar(rr) end
		end or nil })
		if not r then return nil, "punto" end
	end
	if r.estado == "listo" then
		-- (lejos de él, mientras se rehace desde ti: de vuelta al camino unas yardas adelante, nunca al inicio)
		local pts, largo = V.CaminoDesde(r, x1, y1, out, not leer)
		if pts then return pts, largo end
		if leer then return nil, "sinCache" end
		return nil, "buscando"
	end
	if r.estado == "fallo" then return nil, r.motivo or "sinCamino" end
	if leer and r.estado == "forma" then return nil, "buscando" end
	-- («esperando» solo si el paquete no se puede cargar ahora: al entrar o en pelea; si su franja nada más
	-- espera su cuadro, «buscando»)
	if r.motivo == "esperando" and not leer and not Se.PuedeCargar() then return nil, "esperando" end
	return nil, "buscando"
end

local function alTerminarFlecha()
	local S = P.S
	local ca = S and S.camino
	if S and (not ca or ca.fuera or ca.reintento) then S.caminoEn = nil end
end

function V.Camino(c, x1, y1, x2, y2, out, z2, op)
	c, x1, y1, x2, y2 = tonumber(c), tonumber(x1), tonumber(y1), tonumber(x2), tonumber(y2)
	if not (c and x1 and y1 and x2 and y2) then return nil, "punto" end
	local leer = type(op) == "table" and op.leer
	local recto = yd(x1, y1, x2, y2)
	if recto <= CERQUITA then
		if leer then return nil, "sinCache" end
		if out then for q = #out, 1, -1 do out[q] = nil end else out = {} end
		out[1], out[2], out[3], out[4] = x1, y1, x2, y2
		Se.fuente = "senderos"
		return out, recto
	end
	local pts, info = V.Sendero(c, x1, y1, x2, y2, out, not leer and alTerminarFlecha or nil, z2, op)
	if pts then
		if not leer then Se.fuente = "senderos" end
		return pts, info
	end
	if leer then return nil, info == "buscando" and "sinCache" or (info or "sinCache") end
	if info == "buscando" or info == "esperando" then return nil, "preparando" end
	-- falló: la red de los bots solo si es corta (≤ RED_MAX veces la recta); si no, recta y reintento
	if caminoRed and info ~= "punto" then
		local rp, ryd = caminoRed(c, x1, y1, x2, y2, out)
		if rp and ryd and ryd <= recto * RED_MAX then
			Se.fuente = "red"
			return rp, ryd
		end
	end
	Se.fuente = nil
	return nil, info or "sinCamino"
end

-- ¿De dónde salió el último camino? "senderos" | "red" | nil (para /alfa viaje y el banco)
function V.FuenteCamino() return Se.fuente end

-- El nodo de llegada de lo último hallado: R, C, capa, altura | nil
function V.SenderoMeta()
	local m = ultimaMeta
	if not m then return nil end
	return m[2], m[3], m[4], (Se.AlturaDe(m[1], m[2], m[3], m[4]))
end

function V.BuscadorMedidas() return med end

---------------------------------------------------------------------------
-- Costo rápido de caminar (para el planificador)
---------------------------------------------------------------------------
local costos = {}       -- [llave de la llegada] = { en, c, porBloque = { [bloque] = costo }, sin = { [bloque] = true } }
local nCostos = 0
local costosVersion = 0
local ESTIMADO = 1.3    -- la recta así cuando no se ha medido
local BLOQUE_C = 4      -- celdas (33 yd): la llave de una punta medida
local MEDIR_MAX = 4000  -- yd en recta: lo más lejos que se mide

function V.CostosVersion() return costosVersion end

local function bloqueDe(x, y)
	local R, C = celda(x, y)
	return floor(R / BLOQUE_C) * 4096 + floor(C / BLOQUE_C)
end

-- -> yardas, true (medido) | yardas a ojo, false, ya se midió y no salió (1.7.0: true; 1.7.2: o las yardas que son por
-- lo menos, si no salió por lejos) | nil, motivo
function V.CostoCaminar(c, x1, y1, x2, y2)
	c, x1, y1, x2, y2 = tonumber(c), tonumber(x1), tonumber(y1), tonumber(x2), tonumber(y2)
	if not (c and x1 and y1 and x2 and y2) then return nil, "punto" end
	local recto = yd(x1, y1, x2, y2)
	local m = costos[c .. ":" .. bloqueDe(x2, y2)]
	local v = m and m.porBloque[bloqueDe(x1, y1)]
	local sin = m and m.sin and m.sin[bloqueDe(x1, y1)] or false
	if v == nil then
		-- (la otra dirección también vale: el costo es el mismo)
		m = costos[c .. ":" .. bloqueDe(x1, y1)]
		v = m and m.porBloque[bloqueDe(x2, y2)]
		sin = sin or m and m.sin and m.sin[bloqueDe(x2, y2)] or false
	end
	if v == false then return nil, "sinCamino" end
	if v then return max(v, recto), true end
	return recto * ESTIMADO, false, sin
end

-- 1.7.3: lo que se camina de un punto cualquiera a cada puerta de su pedazo y a los `otros` puntos del mismo pedazo, sin
-- salir de él. Antes era la recta: una misión del otro lado de una sierra salía a 641 yd y se caminan 1306. Cada punto se
-- busca una vez: el de una parada sirve cuando ella es la llegada y cuando es la salida de otra.
--   t = { n = puertas, clave = pedazo, g = su grafo, [i] = costo | false, a = { [bloque del otro] = costo | false } }
local puntosP, nPuntosP, armandoP = {}, 0, {}
local PUNTOS_MAX = 200
local function olvidarPuntos() puntosP, nPuntosP, armandoP = {}, 0, {} end
-- ¿Otra medida ya lo está buscando? (se hace otro mientras: buscarlo dos veces no adelanta nada)
local function ocupadoP(job, c, b)
	local llave = c .. ":" .. b
	local otro = not puntosP[llave] and armandoP[llave]
	return otro and otro ~= job and not otro.muerto and not otro.parar
end
local function delPunto(job, c, x, y, otros, todos)
	local b = bloqueDe(x, y)
	local llave = c .. ":" .. b
	local t = puntosP[llave]
	for k = 1, t and todos and #otros or 0 do
		if otros[k].b ~= b and t.a[otros[k].b] == nil then t = nil break end
	end
	if t then return t end
	armandoP[llave] = job
	local ini = {}
	for _, n in ipairs(Se.Llegada(c, x, y)) do ini[#ini + 1] = { n[1], n[2], n[3], 0 } end
	local clave = ini[1] and claveDe(ini[1][1], ini[1][2])
	local g = clave and Pu.De(c, clave)
	Se.CederSiToca()
	if not g then armandoP[llave] = nil return nil end
	t = { n = g.n, clave = clave, g = g, a = {} }
	local metas, faltan = {}, g.n
	for i = 1, g.n do t[i] = false end
	for k = 1, #otros do
		local o = otros[k]
		if o.b ~= b and t.a[o.b] == nil and claveDe(celda(o.x, o.y)) == clave then
			t.a[o.b] = false
			faltan = faltan + 1
			for _, n in ipairs(Se.Llegada(c, o.x, o.y)) do
				local id = idDe(n[1], n[2], n[3])
				metas[id] = metas[id] or {}
				metas[id][#metas[id] + 1] = o.b
			end
		end
	end
	local idx = g.idx
	-- (hacia él, como lo camina la flecha: a una saliente se llega dejándose caer, aunque salir sea dar la vuelta)
	local o = { mapa = c, ini = ini, W = 0, dentro = clave, alReves = true, medida = true }
	o.alCerrar = function(id, gc)
		local i = idx[id]
		if i and not t[i] then t[i] = gc faltan = faltan - 1 end
		for _, q in ipairs(metas[id] or Bu) do
			if not t.a[q] then t.a[q] = gc faltan = faltan - 1 end
		end
		return faltan <= 0
	end
	local _, _, vistos = Se.Buscar(o)
	contarNodos(vistos)
	Se.SoltarBusqueda(o)
	if not puntosP[llave] then
		if nPuntosP >= PUNTOS_MAX then puntosP, nPuntosP = {}, 0 end
		nPuntosP = nPuntosP + 1
	end
	puntosP[llave] = t
	armandoP[llave] = nil
	return t
end

-- Muchos a uno: el costo desde cada punto de la lista a (x2, y2), en el fondo. alTerminar(c, x2, y2, bien):
-- 1.7.0: también si no se pudo (bien = false): quien espera varias medidas ya no se queda esperando esa.
-- 1.7.3: lista.finos = true: lee el mapa a pie de cada punto aunque su franja no esté cargada (las paradas de tu ruta: todas
-- van a ser la llegada de otra); si no, solo el de los puntos con su franja ya cargada.
function V.MedirCaminatas(c, x2, y2, lista, alTerminar)
	c, x2, y2 = tonumber(c), tonumber(x2), tonumber(y2)
	if not (c and x2 and y2 and type(lista) == "table") then return false end
	local llave = c .. ":" .. bloqueDe(x2, y2)
	local r = { estado = "buscando", version = 1, c = c, tx = x2, ty = y2, llave = "medir:" .. llave, urgente = false,
		medir = true }
	local job = { r = r, urgente = false }
	job.co = coroutine.create(function()
		-- (1.5.8, integración: la franja se carga en su propio cuadro, fuera del pedazo de trabajo, como en las
		-- búsquedas de la flecha —el repartidor la carga con cargarEspera, y lo de fondo espera a que pase la
		-- entrada—. Antes Se.Cargar iba aquí dentro: ~1 MB leído en medio del pedazo, 7-9 ms de un cuadro al
		-- entrar, prueba_150_carga_entrada 2b)
		local k = Se.FranjaDe(c, x2) or 1
		while not V.SenderosListos(c) do
			if Se.Pedida(c, k) and not Se.FranjaLista(c, k) then return end
			if P.sincrono then
				if not Se.Cargar(c, k) then return end
			else
				job.franja, job.franjaMapa = k, c
				coroutine.yield()
			end
		end
		local fin = Se.Llegada(c, x2, y2)
		if #fin == 0 then return end
		local puntos = {} -- (los de la lista, con lo suyo)
		for _, pt in ipairs(lista) do
			local x, y = tonumber(pt.x or pt[1] or pt.wx), tonumber(pt.y or pt[2] or pt.wy)
			if x and y then puntos[#puntos + 1] = { x = x, y = y, b = bloqueDe(x, y) } end
		end
		local n = #puntos
		puntos[n + 1] = { x = x2, y = y2, b = bloqueDe(x2, y2) }
		-- 1.7.2 (21): lo que de verdad cuesta ir de un lugar de la red a cada puerta de su pedazo (P.PuertasDe, medido
		-- fuera del juego). Con la recta, un maestro de vuelo del otro lado de una sierra salía a 1361 yd cuando se
		-- caminan 4078 (Flama Cresta, en las Estepas Ardientes). 1.7.3: de un punto cualquiera, también (delPunto).
		local meta
		local faltaP = n + 1
		while faltaP > 0 do
			local antes = faltaP
			for k = n + 1, 1, -1 do -- (la llegada, primero)
				local p = puntos[k]
				if p.hecho or ocupadoP(job, c, p.b) then
					-- (ya está, o lo hace otra medida)
				elseif k > n then
					meta = delPunto(job, c, x2, y2, puntos, true)
					p.hecho, faltaP = true, faltaP - 1
				else
					p.cs = claveDe(celda(p.x, p.y))
					local g = Pu.De(c, p.cs)
					local t = g and P.PuertasDe and P.PuertasDe(c, p.x, p.y)
					if t and t.n == g.n then
						p.puertas = t
					elseif lista.finos or Se.FranjaLista(c, Se.FranjaDe(c, p.x) or 1) then
						t = delPunto(job, c, p.x, p.y, puntos)
						if t then p.puertas, p.cs, g = t, t.clave, t.g end
					end
					p.g = g
					p.hecho, faltaP = true, faltaP - 1
				end
				Se.CederSiToca()
			end
			if faltaP == antes then coroutine.yield() end
		end
		local cg = meta and meta.clave or claveDe(fin[1][1], fin[1][2])
		local gg = meta and meta.g or Pu.De(c, cg)
		local m = costos[llave] or { porBloque = {} }
		m.en, m.c = P.Ahora(), c
		local porBloque = m.porBloque
		for k = 1, n do
			local p = puntos[k]
			p.directo = huge
			if p.cs == cg then
				-- (los dos en el mismo pedazo: lo que se camina sin salir de él, o por sus puertas; sin saberlo, la recta)
				local d = meta and meta.a[p.b]
				if d == nil and p.b == puntos[n + 1].b then d = yd(p.x, p.y, x2, y2) end
				if d == nil then d = yd(p.x, p.y, x2, y2) * 1.1 p.aOjo = true end
				p.directo = d or huge
			end
		end
		puntos[n + 1] = nil
		-- Dijkstra hacia atrás desde la llegada sobre las puertas (hasta MEDIR_MAX en recta)
		local G, nG = Se.Prestar(), 0
		local tope = MEDIR_MAX * 1.6
		local hastaTope = false -- (se acabó por lejos, no por no haber más camino)
		if gg then
			local hasta = {}
			if meta then
				for i = 1, gg.n do if meta[i] then hasta[gg.ids[i]] = meta[i] end end
			else
				local finIni = {}
				for _, n in ipairs(fin) do finIni[#finIni + 1] = { n[1], n[2], n[3], 0 } end
				local oFin
				hasta, oFin = arbol(c, finIni, cg, gg, nil, nil, nil, true)
				Se.SoltarBusqueda(oFin)
			end
			local h = { n = 0, f = Se.Prestar(), v = Se.Prestar() }
			for id, g0 in pairs(hasta) do nG = nG + 1 G[id] = g0 Se.Empujar(h, g0, id) end
			local vistos = 0
			-- 1.7.0: se acaba al tener lo de todos los puntos pedidos (una puerta que falta ya cuesta más que
			-- lo mejor de cada uno): una ruta de misiones mide 12 lugares de 300 a 1500 yd, no 6400 a la redonda.
			local espera, faltan = {}, {} -- [pedazo] = { los puntos de ahí }
			for _, p in ipairs(puntos) do
				if p.g and p.g.n > 0 then
					p.mejor = p.directo
					local l = espera[p.cs]
					if not l then l = {} espera[p.cs] = l end
					l[#l + 1], faltan[#faltan + 1] = p, p
				end
			end
			while #faltan > 0 do
				local u, f = Se.Sacar(h)
				if not u or f > tope then hastaTope = u ~= nil break end
				if f <= G[u] + 1e-6 then
					vistos = vistos + 1
					local Ru, Cu = deId(u)
					local l = espera[claveDe(Ru, Cu)]
					if l then
						local px, py = centro(Ru, Cu)
						local _, iu = Pu.DeNodo(c, u)
						for k = 1, #l do
							local p = l[k]
							local d = p.puertas and iu and p.puertas[iu]
							if d == nil then d = yd(p.x, p.y, px, py) * 1.1 end
							local v = d and f + d
							if v and v < p.mejor then p.mejor = v end
						end
					end
					if vistos % 16 == 0 then
						for k = #faltan, 1, -1 do if faltan[k].mejor <= f then table.remove(faltan, k) end end
					end
					local g, i = Pu.DeNodo(c, u)
					if g then
						local a = g.ady[i]
						for q = 1, #a, 2 do
							local v, nc = a[q], f + a[q + 1]
							local viejo = G[v]
							if not viejo or nc < viejo - 1e-6 then
								if not viejo then nG = nG + 1 end
								G[v] = nc
								Se.Empujar(h, nc, v)
							end
						end
					end
					if vistos % 32 == 0 then Se.CederSiToca() end
				end
			end
			Se.Devolver(h.f, nG)
			Se.Devolver(h.v, nG)
		end
		-- cada punto: lo menor de (lo de él a una puerta de su pedazo + lo de esa puerta). Sin saber lo primero, la recta * 1,1
		for _, p in ipairs(puntos) do
			local mejor, g, puertas = p.directo, p.g, p.puertas
			for i = 1, g and g.n or 0 do
				local id = g.ids[i]
				local gv = G[id]
				if gv then
					local d
					if puertas then
						d = puertas[i]
						-- (en el mismo pedazo que la llegada, a ojo: si de ella a esta puerta hay mucho más que de aquí, entre
						-- los dos hay al menos esa diferencia, aunque estén pared con pared. Al revés no: lo de aquí a
						-- la puerta es sin salir del pedazo, y por fuera puede ser más corto)
						if d and p.aOjo and mejor < gv - d then mejor = gv - d end
					else
						local px, py = centro(deId(id))
						d = yd(p.x, p.y, px, py) * 1.1
					end
					if d and d + gv < mejor then mejor = d + gv end
				end
			end
			if mejor < huge then
				porBloque[p.b] = mejor
			else
				-- (1.7.2: un lugar de la red al que no se llegó en todo ese tramo queda al menos a eso)
				if not m.sin then m.sin = {} end
				m.sin[p.b] = hastaTope and puertas and tope or true
			end
			Se.CederSiToca()
		end
		Se.Devolver(G, nG)
		if not costos[llave] then nCostos = nCostos + 1 end
		costos[llave] = m
		costosVersion = costosVersion + 1
		r.listo = true
	end)
	job.alFin = function()
		if alTerminar then B.Intentar("viaje.buscador.medir", alTerminar, c, x2, y2, r.listo == true) end
		if r.listo and B.Emitir then B.Emitir("ALFA_VIAJE_COSTOS", c, x2, y2) end
	end
	-- (no es un pedido de la flecha: no va en la lista de pedidos)
	r.trabajo = job
	trabajos[#trabajos + 1] = job
	if P.sincrono then
		local vueltas = 0
		while not job.muerto and vueltas < 100000 do
			vueltas = vueltas + 1
			if job.franja then
				local mapa, k = job.franjaMapa, job.franja
				job.franja, job.franjaMapa = nil, nil
				Se.Cargar(mapa, k)
			end
			if job.puertas then
				local m = job.puertas
				job.puertas = nil
				Pu.Cargar(m)
			end
			correr(job, 1e9)
		end
		for k = #trabajos, 1, -1 do if trabajos[k] == job then table.remove(trabajos, k) end end
		job.alFin()
		return true
	end
	-- (su aviso, al terminar: el repartidor lo ve muerto)
	otroCuadro()
	Bu.porAvisar = Bu.porAvisar or {}
	Bu.porAvisar[#Bu.porAvisar + 1] = job
	return true
end

-- (los avisos de MedirCaminatas, cuando el repartidor deja de correr su trabajo)
do
	local tick0 = tick
	tick = function()
		tick0()
		local pa = Bu.porAvisar
		if pa then
			for k = #pa, 1, -1 do
				local job = pa[k]
				if job.muerto then
					table.remove(pa, k)
					job.alFin()
				end
			end
		end
	end
	Bu.Tick = tick
end

---------------------------------------------------------------------------
-- Leer un pedazo en el fondo (tu piso lo pide cuando entras a uno que nadie ha leído: así nunca se lee
-- en el cuadro de quien pregunta)
---------------------------------------------------------------------------
local leyendo = {}
function Bu.LeerFondo(c, clave)
	local id = c * 4096 + clave
	if leyendo[id] or Se.EstaAbierto(c, clave) or not V.SenderosListos(c) then return end
	leyendo[id] = true
	local r = { estado = "buscando", version = 1, c = c, llave = "leer:" .. id, urgente = false }
	local job = { r = r, urgente = false }
	job.co = coroutine.create(function()
		Se.Leer(c, clave)
		leyendo[id] = nil
	end)
	job.alFin = function() leyendo[id] = nil end
	r.trabajo = job
	trabajos[#trabajos + 1] = job
	if P.sincrono then
		while not job.muerto do correr(job, 1e9) end
		leyendo[id] = nil
		return
	end
	otroCuadro()
end
if P.Piso then P.Piso.alFaltar = function(c, clave) Bu.LeerFondo(c, clave) end end

---------------------------------------------------------------------------
-- La memoria: lo que sobra se suelta cuando no se busca nada
---------------------------------------------------------------------------
local quietoDesde
Bu.AlQuedarQuieto = function()
	quietoDesde = P.Ahora()
	if B.Despues and not P.sincrono then
		B.Despues(SUELTA_SEG + 1, function()
			if #trabajos > 0 or not quietoDesde or P.Ahora() - quietoDesde < SUELTA_SEG then return end
			Bu.Soltar()
		end)
	end
end

-- Suelta lo que no hace falta: pedazos lejos de ti, puertas leídas, lo de la llegada de pedidos viejos
function Bu.Soltar()
	local c, x, y = P.Mundo(nil)
	local quedan = {}
	if c and x and y then
		local R, C = celda(x, y)
		for dr = -64, 64, 64 do
			for dc = -64, 64, 64 do
				local R2, C2 = R + dr, C + dc
				if R2 >= 0 and C2 >= 0 and R2 < 4096 and C2 < 4096 then quedan[c * 4096 + claveDe(R2, C2)] = true end
			end
		end
	end
	local n = Se.SoltarPedazos(quedan)
	if Pu.Soltar then Pu.Soltar() end
	local ahora = P.Ahora()
	for _, r in ipairs(pedidos) do
		if not r.trabajo and ahora - (r.usado or 0) > 60 then r.puertasMeta, r.fin = nil, nil end
	end
	if nPuntosP > 0 then olvidarPuntos() end
	-- (costos de hace más de 10 min)
	for k, m in pairs(costos) do
		if ahora - (m.en or 0) > 600 then costos[k] = nil nCostos = nCostos - 1 end
	end
	med.soltados = (med.soltados or 0) + n
	return n
end

-- El banco: olvidar todo lo buscado
Se.AlOlvidar[#Se.AlOlvidar + 1] = function()
	leyendo = {}
	for _, job in ipairs(trabajos) do job.parar = true end
	pedidos, trabajos = {}, {}
	costos, nCostos = {}, 0
	olvidarPuntos()
	ultimaMeta = nil
	enCuadro = false
	Bu.porAvisar = nil
end

-- (para el banco y /alfa viaje: olvidar lo buscado sin soltar lo cargado)
function V.OlvidarCaminos() Se.Olvidar(true) end
