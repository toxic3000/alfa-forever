-- Alfa - Viaje: el seguidor de la flecha (1.5.8). toxic3000 / La Jauría. GPL-3.0.
--
-- Cómo sigue la flecha un camino a pie (una polilínea en yardas del mundo), como lo haría
-- quien camina. Hasta la 1.5.7 la flecha apuntaba al «punto i» del camino y lo soltaba solo al
-- pisarlo: caminando junto al camino (un sendero paralelo, una pradera, cortando una curva)
-- apuntaba hacia atrás casi la mitad del tiempo, y al salirte te mandaba al punto más cercano
-- del camino viejo, que podía quedar detrás. Ahora:
--   * tu PROYECCIÓN sobre el camino: el tramo más cercano en los próximos VENTANA yd; uno más
--     adelante gana solo si está HISTERESIS yd más cerca (las dos patas de una horquilla no se
--     pelean) o si es el que sigue al que ya pasaste. Nunca hacia atrás: lo caminado no vuelve.
--   * la MIRA: el punto más lejano del camino a MIRA_LEJOS yd de ti o menos y MIRA_ADELANTE yd
--     de tu proyección o menos, mientras el camino de tu proyección a él sea casi una recta (PASILLO;
--     1.5.9: el camino ya viene alisado y cada esquina suya rodea algo, una casa o un barranco: cortarla
--     es mandarte a la pared). En una esquina de verdad (más de ESQUINA grados, medida sobre
--     ESQUINA_TRAMO yd de cada lado) se queda en la esquina hasta que estás a CORTE yd de ella.
--   * fuera del camino (más de FUERA_MIRA yd): adelante de tu proyección, en diagonal (tanto como lo
--     que te separa del camino, entre ADELANTE_FUERA y FUERA_TOPE yd). A un lado del camino la mira se
--     aleja contigo (DIAGONAL): la flecha te devuelve a unos 45° hacia adelante, nunca de lado.
--   * en campo abierto, a VISTA_MIN-VISTA_MAX yd del camino: el punto más lejano adelante (hasta
--     VISTA_ADELANTE yd) al que se va derecho (la vista la da quien llama: el buscador); mientras
--     se ve no hace falta otro camino; se sostiene VISTA_SOSTEN yd sin volver a mirar.
--   * a más de PEDIR yd del camino (sin vista), pide otro.
-- Un camino que llega tarde (se pidió desde donde estabas hace unos segundos) te ALCANZA: tu
-- proyección empieza donde vas, no en su inicio.
-- Son ideas de siempre (seguir por proyección, mirar adelante, histéresis), escritas aquí desde
-- la descripción de docs/notas-1.5.8/analisis-anterior.md (§4-5): nada copiado de otro addon.
--
--   Sg.Nuevo(pts) -> st          pts = { x1, y1, x2, y2, ... } (no se modifica ni se copia)
--   Sg.Alcanzar(st, x, y, hasta) tu proyección en los primeros `hasta` yd del camino
--   Sg.Paso(st, x, y, vista, ahora) -> miraX, miraY, yardas, fuera, pedir
--       vista(x1, y1, x2, y2) -> true si se va derecho (puede ser nil: sin vista)
--   Sg.PuntoEn(st, u) -> x, y   el punto a u yardas del principio
--   st.s (yardas caminadas sobre el camino), st.k (tramo), st.sigue (el punto con que sigue la
--   línea desde ti), st.d (yardas de ti al camino), st.total, st.mu (la mira, en yardas del camino)
-- Nada de tablas nuevas por muestra: Sg.Paso solo hace cuentas.

local V = AlfaViaje
local P = V._p

local sqrt, floor, min, max, huge = math.sqrt, math.floor, math.min, math.max, math.huge

local Sg = {}
P.Seguidor = Sg

local VENTANA = 60          -- yd de camino adelante donde se busca tu proyección
local HISTERESIS = 4        -- yd: un tramo más adelante (no el que sigue) gana solo si está así de más cerca
local MIRA_LEJOS = 35       -- yd: la mira, a lo más así de lejos de ti
local MIRA_ADELANTE = 45    -- yd: y a lo más así de adelante de tu proyección
local PASILLO = 2           -- yd: (1.5.9) el camino de tu proyección a la mira, así de derecho: la flecha no corta esquinas
local PASILLO_ANCHO = 20    -- yd: y si vas a APARTE yd o más del camino, así de cerca de la recta de ti a la mira (hasta la
local APARTE = 12           -- 1.5.8, siempre: cortaba la esquina de cada casa, cueva y barranco y apuntaba a la pared)
local ESQUINA = 60          -- grados: una esquina de verdad
local ESQUINA_TRAMO = 15    -- yd de cada lado para medir el giro (la escalera de celdas de 8,3 yd no cuenta)
local LLEGA_MIRA = 3         -- yd: (1.5.9) así de cerca de la mira, ya llegaste a ella
local CORTE = 10            -- yd: en una esquina, la mira la pasa cuando estás así de cerca
local FUERA_MIRA = 35       -- yd: más lejos del camino, la mira va ADELANTE_FUERA yd adelante de tu proyección
local ADELANTE_FUERA = 10
local FUERA_TOPE = 60       -- yd adelante, a lo más, con la mira fuera del camino
local DIAGONAL = 1.45       -- la mira, a lo más DIAGONAL veces lo que te separa del camino (~45° adelante)
local PEDIR = 25            -- yd: a más, pide otro camino (sin vista)
local VISTA_MIN, VISTA_MAX = 10, 100 -- yd del camino: se busca la vista recta
local VISTA_ADELANTE = 150  -- yd de camino adelante, a lo más
local VISTA_PASO = 25       -- yd entre los puntos que se prueban (de lejos a cerca)
local VISTA_SOSTEN = 12     -- yd que caminas sin volver a mirar
local VISTA_CADA = 0.5      -- s entre una mirada y otra
local VISTA_GANA = 10       -- yd: (1.5.9) la vista guía solo si llega así de más adelante que la mira deslizante
local ALCANZAR_TOL = 6      -- yd: al alcanzarte, el tramo más adelantado así de cerca del más cercano
local FALTA_MENOS = 0.95    -- y derecho, a lo menos esta parte de lo que es por el camino
local FALTA_ATAJO = 150     -- yd de camino adelante que cuentan para «lo que falta» (de ti derecho a uno de sus puntos)
Sg.PEDIR, Sg.VENTANA, Sg.FUERA_MIRA, Sg.MIRA_LEJOS = PEDIR, VENTANA, FUERA_MIRA, MIRA_LEJOS

local COS_ESQUINA = math.cos(ESQUINA * math.pi / 180)

---------------------------------------------------------------------------
-- Ayudantes
---------------------------------------------------------------------------
local function dist(x1, y1, x2, y2)
	local dx, dy = x2 - x1, y2 - y1
	return sqrt(dx * dx + dy * dy)
end

-- Tu proyección sobre el tramo j (del punto j al j+1): t (0-1), distancia, x, y
local function sobreTramo(pts, j, x, y)
	local ax, ay = pts[2 * j - 1], pts[2 * j]
	local bx, by = pts[2 * j + 1], pts[2 * j + 2]
	local vx, vy = bx - ax, by - ay
	local l2 = vx * vx + vy * vy
	local t = 0
	if l2 > 0 then
		t = ((x - ax) * vx + (y - ay) * vy) / l2
		if t < 0 then t = 0 elseif t > 1 then t = 1 end
	end
	local qx, qy = ax + vx * t, ay + vy * t
	return t, dist(x, y, qx, qy), qx, qy
end

-- Distancia del punto (x, y) a la recta de (ax, ay) a (bx, by) (el segmento).
local function aSegmento(x, y, ax, ay, bx, by)
	local vx, vy = bx - ax, by - ay
	local l2 = vx * vx + vy * vy
	local t = 0
	if l2 > 0 then
		t = ((x - ax) * vx + (y - ay) * vy) / l2
		if t < 0 then t = 0 elseif t > 1 then t = 1 end
	end
	return dist(x, y, ax + vx * t, ay + vy * t)
end

-- El punto a u yardas del principio; desde el tramo k0 (adelante). -> x, y, tramo
local function puntoEn(st, u, k0)
	local pts, ac, n = st.pts, st.ac, st.n
	if n < 2 or u <= 0 then return pts[1], pts[2], 1 end
	if u >= st.total then return pts[2 * n - 1], pts[2 * n], n - 1 end
	local k = k0 or 1
	if k < 1 then k = 1 end
	if ac[k] > u then k = 1 end
	while k < n - 1 and ac[k + 1] < u do k = k + 1 end
	local largo = ac[k + 1] - ac[k]
	local t = largo > 0 and (u - ac[k]) / largo or 0
	local ax, ay = pts[2 * k - 1], pts[2 * k]
	return ax + (pts[2 * k + 1] - ax) * t, ay + (pts[2 * k + 2] - ay) * t, k
end
Sg.PuntoEn = puntoEn

-- Las esquinas de verdad: el giro entre los ESQUINA_TRAMO yd de antes y los de después de cada
-- punto (así la escalera de celdas no cuenta y una curva cerrada sí).
local function esquinas(st)
	local esq = {}
	local pts, ac, n = st.pts, st.ac, st.n
	for v = 2, n - 1 do
		local u = ac[v]
		local bx, by = pts[2 * v - 1], pts[2 * v]
		local ax, ay = puntoEn(st, u - ESQUINA_TRAMO, max(1, v - 8))
		local cx, cy = puntoEn(st, u + ESQUINA_TRAMO, v)
		local ix, iy, ox, oy = bx - ax, by - ay, cx - bx, cy - by
		local li, lo = sqrt(ix * ix + iy * iy), sqrt(ox * ox + oy * oy)
		if li > 0.5 and lo > 0.5 and (ix * ox + iy * oy) / (li * lo) < COS_ESQUINA then esq[v] = true end
	end
	return esq
end

-- Los tramos que te regresan (doblan más de 100° respecto al de antes): las dos patas de una horquilla.
local COS_VUELTA = math.cos(100 * math.pi / 180)
local function vueltas(st)
	local vu = {}
	local pts = st.pts
	for j = 2, st.n - 1 do
		local ax, ay = pts[2 * j - 1] - pts[2 * j - 3], pts[2 * j] - pts[2 * j - 2]
		local bx, by = pts[2 * j + 1] - pts[2 * j - 1], pts[2 * j + 2] - pts[2 * j]
		local l = sqrt((ax * ax + ay * ay) * (bx * bx + by * by))
		if l <= 0 or (ax * bx + ay * by) / l < COS_VUELTA then vu[j] = true end
	end
	return vu
end

---------------------------------------------------------------------------
-- Un camino
---------------------------------------------------------------------------
function Sg.Nuevo(pts)
	local n = floor(#pts / 2)
	local ac = { 0 }
	for k = 2, n do
		ac[k] = ac[k - 1] + dist(pts[2 * k - 3], pts[2 * k - 2], pts[2 * k - 1], pts[2 * k])
	end
	local st = { pts = pts, n = n, ac = ac, total = ac[n] or 0, k = 1, s = 0, sigue = n >= 2 and 2 or 1,
		qx = pts[1], qy = pts[2], d = 0, mu = 0, vistaEn = -huge }
	st.esq = esquinas(st)
	st.vuelta = vueltas(st)
	return st
end

-- Tu proyección en los primeros `hasta` yardas: el tramo más adelantado de los que quedan a
-- ALCANZAR_TOL yd del más cercano (un camino que se pidió desde otro lugar, o que primero te
-- regresa a donde se pidió, empieza donde vas).
function Sg.Alcanzar(st, x, y, hasta)
	local pts, ac, n = st.pts, st.ac, st.n
	st.vista = nil
	if n < 2 then st.k, st.s, st.d = 1, 0, dist(x, y, pts[1], pts[2]) return end
	hasta = hasta or VENTANA
	local dmin = huge
	for j = 1, n - 1 do
		if ac[j] > hasta then break end
		local _, d = sobreTramo(pts, j, x, y)
		if d < dmin then dmin = d end
	end
	local bj, bt, bd, bx, by = 1, 0, huge, pts[1], pts[2]
	for j = 1, n - 1 do
		if ac[j] > hasta then break end
		local t, d, qx, qy = sobreTramo(pts, j, x, y)
		if d <= dmin + ALCANZAR_TOL then bj, bt, bd, bx, by = j, t, d, qx, qy end
	end
	st.k, st.s, st.qx, st.qy, st.d = bj, ac[bj] + bt * (ac[bj + 1] - ac[bj]), bx, by, bd
	st.sigue = bj + 1
end

-- Tu proyección, adelante desde la de antes (nunca atrás).
local function proyectar(st, x, y)
	local pts, ac, n = st.pts, st.ac, st.n
	if n < 2 then
		st.d = dist(x, y, pts[1], pts[2])
		return
	end
	local k, s = st.k, st.s
	local t, d, qx, qy = sobreTramo(pts, k, x, y)
	local largo = ac[k + 1] - ac[k]
	local u = ac[k] + t * largo
	if u < s then
		-- (lo caminado no vuelve: tu proyección se queda donde iba)
		u = s
		t = largo > 0 and (s - ac[k]) / largo or 1
		qx = pts[2 * k - 1] + (pts[2 * k + 1] - pts[2 * k - 1]) * t
		qy = pts[2 * k] + (pts[2 * k + 2] - pts[2 * k]) * t
		d = dist(x, y, qx, qy)
	end
	local bj, bt, bd, bu, bx, by = k, t, d, u, qx, qy
	for j = k + 1, n - 1 do
		if ac[j] - s > VENTANA then break end
		local tj, dj, xj, yj = sobreTramo(pts, j, x, y)
		-- (el tramo que sigue al que ya pasaste gana con estar igual de cerca; uno más allá, con HISTERESIS)
		-- (1.5.9: o si dobla sin regresarte: cortaste la esquina, ya vas por el que sigue)
		local falta = (j == bj + 1 and (bt >= 0.999 or not st.vuelta[j])) and 0 or HISTERESIS
		if dj + falta <= bd then
			bj, bt, bd, bx, by = j, tj, dj, xj, yj
			bu = ac[j] + tj * (ac[j + 1] - ac[j])
		end
	end
	st.k, st.s, st.qx, st.qy, st.d = bj, bu, bx, by, bd
end

-- ¿El camino de tu proyección a la mira (a u yardas, en (cx, cy)) cabe en el pasillo? Los puntos del
-- camino entre tu proyección y la mira: cerca de él, a PASILLO yd de la recta de tu proyección a ella
-- (por donde va el camino: nada de cortar esquinas); aparte, a PASILLO_ANCHO yd de la recta de ti a ella.
local function enPasillo(st, x, y, cx, cy, hastaV)
	local pts = st.pts
	local ax, ay, tope = st.qx, st.qy, PASILLO
	if st.d >= APARTE then ax, ay, tope = x, y, PASILLO_ANCHO end
	for w = st.k + 1, hastaV do
		if aSegmento(pts[2 * w - 1], pts[2 * w], ax, ay, cx, cy) > tope then return false end
	end
	return true
end

-- La mira deslizante. -> x, y, u (yardas del camino)
local function mirar(st, x, y)
	local pts, ac, n = st.pts, st.ac, st.n
	local s = st.s
	-- (a un lado del camino, la mira se aleja contigo: siempre unos 45° hacia adelante, nunca de lado)
	local lejos = max(MIRA_LEJOS, st.d * DIAGONAL)
	local uMax = min(st.total, s + max(MIRA_ADELANTE, lejos))
	local mx, my, mu = st.qx, st.qy, s
	local v = st.k + 1
	local antesU = s
	while v <= n do
		local u = ac[v]
		local fin = u >= uMax
		local cu = fin and uMax or u
		local cx, cy
		if fin then cx, cy = puntoEn(st, cu, v - 1) else cx, cy = pts[2 * v - 1], pts[2 * v] end
		-- (los puntos del camino entre tu proyección y esta mira: hasta v-1)
		if dist(x, y, cx, cy) <= lejos and enPasillo(st, x, y, cx, cy, v - 1) then
			mx, my, mu = cx, cy, cu
			if fin then break end
			-- (una esquina de verdad: la mira se queda en ella hasta que estás a CORTE yd)
			if st.esq[v] and u - s > CORTE then break end
		else
			-- en este tramo: lo más lejos que todavía vale (por mitades)
			local lo, hi = antesU, cu
			for _ = 1, 6 do
				local mid = (lo + hi) * 0.5
				local px, py = puntoEn(st, mid, v - 1)
				if dist(x, y, px, py) <= lejos and enPasillo(st, x, y, px, py, v - 1) then
					lo, mx, my, mu = mid, px, py, mid
				else
					hi = mid
				end
			end
			break
		end
		antesU = u
		v = v + 1
	end
	return mx, my, mu
end

-- La vista recta en campo abierto: el punto más lejano adelante al que se va derecho. -> x, y, u | nil
local function buscarVista(st, x, y, vista)
	local s, total = st.s, st.total
	local tope = min(total, s + VISTA_ADELANTE)
	local u = tope
	local k = st.k
	while u > s + 5 do
		local cx, cy, kk = puntoEn(st, u, k)
		if vista(x, y, cx, cy) then return cx, cy, u, kk end
		if u == tope and tope < s + VISTA_ADELANTE then
			-- (el final del camino estaba más cerca: de ahí, de VISTA_PASO en VISTA_PASO)
			u = s + floor((tope - s - 0.001) / VISTA_PASO) * VISTA_PASO
		else
			u = u - VISTA_PASO
		end
	end
	return nil
end

---------------------------------------------------------------------------
-- Una muestra
---------------------------------------------------------------------------
function Sg.Paso(st, x, y, vista, ahora)
	proyectar(st, x, y)
	local d = st.d
	local mx, my, mu
	local conVista, porMira = false, false
	-- En campo abierto, cerca del camino pero no encima: lo más lejos adelante que se ve.
	if vista and d >= VISTA_MIN and d <= VISTA_MAX and st.n >= 2 then
		local vh = st.vista
		ahora = ahora or 0
		if vh and vh.u > st.s + 1 and dist(x, y, vh.x0, vh.y0) < VISTA_SOSTEN then
			conVista = true
		elseif ahora - st.vistaEn >= VISTA_CADA then
			st.vistaEn = ahora
			local cx, cy, cu, kk = buscarVista(st, x, y, vista)
			if cx then
				vh = vh or {}
				vh.x, vh.y, vh.u, vh.k, vh.x0, vh.y0 = cx, cy, cu, kk, x, y
				-- (1.5.9: una vista corta, que no llega más adelante que la mira deslizante, no guía: sostenida
				-- VISTA_SOSTEN yd se queda de lado o atrás. Sí vale para no pedir otro camino: lo ves.)
				local _, _, mu0 = mirar(st, x, y)
				vh.corta = d <= FUERA_MIRA and cu < mu0 + VISTA_GANA
				st.vista = vh
				conVista = true
			else
				st.vista = nil
			end
		elseif vh and vh.u > st.s + 1 then
			-- (entre una mirada y otra, la de antes)
			conVista = true
		end
		if conVista and vh.corta and d <= FUERA_MIRA then
			porMira = true
		elseif conVista then
			mx, my, mu = vh.x, vh.y, vh.u
		end
	else
		st.vista = nil
	end
	if conVista and not porMira then
		st.sigue = min(st.n, (st.vista.k or st.k) + 1)
	elseif d > FUERA_MIRA then
		-- lejos del camino: adelante de tu proyección en diagonal (tanto como lo que te separa de él,
		-- entre ADELANTE_FUERA y FUERA_TOPE yd), nunca atrás
		mu = min(st.total, st.s + min(FUERA_TOPE, max(ADELANTE_FUERA, d)))
		mx, my = puntoEn(st, mu, st.k)
		st.sigue = min(st.n, st.k + 1)
	else
		mx, my, mu = mirar(st, x, y)
		-- (1.5.9: la mira quedó encima de ti con camino por delante —un camino que va y vuelve: una escalera, un
		-- zigzag—: ya llegaste a ella, tu proyección avanza hasta ahí. Antes la flecha se quedaba en ese punto.)
		if mu > st.s + 1 and mu < st.total and dist(x, y, mx, my) < LLEGA_MIRA then
			local _, _, k = puntoEn(st, mu, st.k)
			st.k, st.s, st.qx, st.qy, st.d = k, mu, mx, my, dist(x, y, mx, my)
			d = st.d
			mx, my, mu = mirar(st, x, y)
		end
		st.sigue = min(st.n, st.k + 1)
	end
	st.mu = mu
	-- Lo que falta: lo menos de «derecho a un punto del camino de adelante (tu proyección o uno de sus
	-- puntos a FALTA_ATAJO yd o menos) + lo que queda de él desde ahí». No depende de a dónde mire la
	-- flecha (la mira, la vista y el «fuera» se turnan): cambia a lo más lo que caminas, nunca salta, y
	-- baja mientras te acercas aunque vayas junto al camino.
	local pts, ac, total = st.pts, st.ac, st.total
	local yardas = d + (total - st.s)
	for v = st.k + 1, st.n do
		if ac[v] - st.s > FALTA_ATAJO then break end
		-- (1.5.9: derecho, pero nunca mucho menos que por el camino: doblando una esquina o bajando una escalera
		-- decía la mitad de lo que faltaba, la recta a través de la pared)
		local c = max(dist(x, y, pts[2 * v - 1], pts[2 * v]), (ac[v] - st.s) * FALTA_MENOS) + (total - ac[v])
		if c < yardas then yardas = c end
	end
	return mx, my, yardas, d, (d > PEDIR and not conVista)
end
