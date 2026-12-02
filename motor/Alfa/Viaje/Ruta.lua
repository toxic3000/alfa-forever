-- Alfa - Viaje: el buscador de rutas propio (1.4.9). toxic3000 / La Jauría. GPL-3.0.
--
-- Dijkstra sobre una red chica que se arma para cada pregunta (~70 puntos):
-- el inicio y el final, los maestros de vuelo de tu facción (los que conoces;
-- uno que no conoces en el continente del inicio o del final se puede caminar y
-- volar desde ahí, nunca volar hacia él), los muelles de barcos, zepelines y el
-- tranvía, los portales que sirven para esta pregunta (los de entrar al lugar
-- del final y los de salir del lugar del inicio; Darnassus siempre), la posada
-- de tu piedra de hogar y los hechizos de viaje de tu clase.
--   a pie: en línea recta x1,25 en el mismo continente, a tu velocidad (7 yd/s
--     de fábrica; Ruta() lee la tuya del juego, N.LeerNumero de GetUnitSpeed)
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
--             hechizo (id), objeto (la piedra: 6948) }
--   motivos: "sinDatos" (el paquete no está), "combate", "ocupado", "punto" (no se sabe dónde),
--            "sinRuta" (no hay forma de llegar)

local V, B = AlfaViaje, AlfaBase
local P = V._p

local type, pairs, ipairs, tonumber, rawget, pcall, select = type, pairs, ipairs, tonumber, rawget, pcall, select
local sqrt, floor, huge, max = math.sqrt, math.floor, math.huge, math.max
local format = string.format

local A_PIE = 7            -- yd/s, corriendo sin montura
local VEL_MIN, VEL_MAX = 4, 14
local RODEO = 1.25         -- una línea recta no se camina: x1,25
local VUELO = 30           -- yd/s por la ruta del grifo
local ESCALA = 2           -- s por escala (despegar, aterrizar)
local PORTAL = 5           -- s: la pantalla de carga
local PIEDRA, PIEDRA_AHORRO, PIEDRA_MINIMO = 15, 120, 180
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
-- El plan (puro: todo lo que necesita viene en q)
--   q = { c, wx, wy, hasta = { c, wx, wy }, velocidad, faccion, conocidos, clase,
--         piedra = { c, wx, wy } | nil, hechizos = { { id, c, wx, wy } } | nil, soloAPie, ahora }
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

	-- Dijkstra (n es chico: buscar el menor recorriendo la lista sale más barato que un montículo).
	local tiempo, costo, via, de, listo = {}, {}, {}, {}, {}
	for i = 1, n do tiempo[i], costo[i] = huge, huge end
	tiempo[1], costo[1] = 0, 0
	local velocidad = q.velocidad or A_PIE
	local porYarda = RODEO / velocidad
	local vuelos, medidos = red.vuelos, q.medidos or {}
	local espera = q.espera
	local function relajar(u, v, seg, extra, como)
		local t = tiempo[u] + seg
		local cc = costo[u] + seg + (extra or 0)
		if cc < costo[v] then
			costo[v], tiempo[v], de[v], via[v] = cc, t, u, como
		end
	end
	while true do
		local u, mejor = nil, huge
		for i = 1, n do
			if not listo[i] and costo[i] < mejor then u, mejor = i, costo[i] end
		end
		if not u or u == 2 then break end
		listo[u] = true
		local cu, xu, yu = vc[u], vx[u], vy[u]
		-- A pie: a todo punto del mismo continente al que se llega caminando.
		for v = 2, n do
			if not listo[v] and vc[v] == cu and not (u == 1 and v == 2 and q.rodeo) then
				local tv = vt[v]
				if tv ~= POSADA and tv ~= MAGIA and tv ~= SALIDA then
					local dx, dy = vx[v] - xu, vy[v] - yu
					relajar(u, v, sqrt(dx * dx + dy * dy) * porYarda, nil, PIE)
				end
			end
		end
		local tu = vt[u]
		if tu == TAXI then
			local nd = vref[u]
			local salen = vuelos[nd.id]
			local m = medidos[nd.id]
			if salen then
				for b, y in pairs(salen) do
					local v = taxiV[b]
					if v and not aprender[v] and not listo[v] then
						relajar(u, v, (m and m[b]) or (y / VUELO + ESCALA), nil, VUELA)
					end
				end
			end
			-- Lo medido de un vuelo con escalas (de a hasta b directo) también vale.
			if m then
				for b, s in pairs(m) do
					local v = taxiV[b]
					if v and not aprender[v] and not listo[v] and not (salen and salen[b]) then relajar(u, v, s, nil, VUELA) end
				end
			end
		elseif viajaA[u] then
			local v = viajaA[u]
			if not listo[v] then
				local seg = viajaCosto[u]
				if not seg then
					local t = deTransporte[u]
					local w, r = nil, nil
					if espera then w, r = espera(t, lado[u], tiempo[u]) end
					seg = (w or t.periodo / 2) + (r or P.ViajeDe(t, lado[u]) or t.periodo * VIAJE_PERIODO)
				end
				relajar(u, v, seg, nil, viajaA[u] and vt[u] == ENTRADA and CRUZA or VIAJA)
			end
		end
		-- 1.5.1: la caminata directa ya medida por los Senderos (q.rodeo: su largo
		-- de verdad contra la recta) cuesta lo que cuesta, no la recta x1,25.
		if u == 1 and q.rodeo and not listo[2] and vc[2] == cu then
			local dx, dy = vx[2] - xu, vy[2] - yu
			relajar(1, 2, sqrt(dx * dx + dy * dy) * q.rodeo / velocidad, nil, PIE)
		end
		if u == 1 then
			if posadaV then relajar(1, posadaV, PIEDRA, q.margenPiedra, PIEDRA_V) end
			for v, h in pairs(magiaV) do relajar(1, v, HECHIZO, q.margenHechizo, HECHIZO_V) end
		end
	end
	if tiempo[2] == huge then return nil, "sinRuta" end

	-- La cadena, en tramos (los vuelos seguidos van en un solo tramo).
	local cadena = { 2 }
	while cadena[#cadena] ~= 1 do cadena[#cadena + 1] = de[cadena[#cadena]] end
	local orden = {}
	for i = #cadena, 1, -1 do orden[#orden + 1] = cadena[i] end
	local function lugar(i) return { c = vc[i], wx = vx[i], wy = vy[i], z = vz[i] } end
	local tramos = {}
	local i = 1
	while i < #orden do
		local u = orden[i]
		local como = via[orden[i + 1]]
		local j = i + 1
		if como == VUELA then
			while j < #orden and via[orden[j + 1]] == VUELA do j = j + 1 end
		end
		local hacia = orden[j]
		local t = { desde = lugar(u), hasta = lugar(hacia), segundos = floor(tiempo[hacia] - tiempo[u] + 0.5) }
		if como == PIE then
			t.tipo, t.kind = "pie", "walk"
			t.yardas = floor((P.Yardas(vc[u], vx[u], vy[u], vc[hacia], vx[hacia], vy[hacia]) or 0) * RODEO + 0.5)
		elseif como == VUELA then
			t.tipo, t.kind = "vuelo", "fly"
			local nodos = {}
			for k = i, j do nodos[#nodos + 1] = vref[orden[k]].id end
			t.nodos = nodos
			-- 1.4.9 (C53): un vuelo de A a C es UN vuelo (el grifo pasa solo por
			-- B): si alguien lo midió de punta a punta, eso dura, no la suma de
			-- sus escalas estimadas.
			local m = medidos[nodos[1]]
			local s = m and m[nodos[#nodos]]
			if #nodos > 2 and s then t.segundos, t.medido = floor(s + 0.5), true
			elseif #nodos == 2 and s then t.medido = true end
		elseif como == VIAJA then
			local tr = deTransporte[u]
			t.tipo = tr.tipo
			t.kind = tr.tipo == "zepelin" and "zeppelin" or tr.tipo == "tranvia" and "tram" or "boat"
			t.transporte, t.lado = tr.id, lado[u]
			if espera then t.espera = espera(tr, lado[u], tiempo[u]) end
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
	return tramos, nil, costo[2]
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
	if v < VEL_MIN then v = VEL_MIN elseif v > VEL_MAX then v = VEL_MAX end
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
	if desde == nil and not soloAPie and P.Rodeo then q.rodeo = P.Rodeo(c, wx, wy, hc, hx, hy) end
	if desde == nil and not soloAPie and op.piedra ~= false and not conTiempo() then
		if piedraLista() and P.SitioPiedra then q.piedra = P.SitioPiedra() end
		-- 1.5.1: «Teletransportes de tu clase» (nav.teleports) apagado: sin hechizos de viaje
		if not (B.Ajuste and B.Ajuste("nav.teleports") == false) then q.hechizos = hechizosListos() end
	end
	return q, nil, red
end

local function clave(q, desde, op)
	local p = q.piedra and 1 or 0
	local h = q.hechizos and #q.hechizos or 0
	return format("%d:%d:%d>%d:%.0f:%.0f:%d:%d:%d:%d:%.1f:%.1f:%d", q.c, floor(q.wx / CELDA), floor(q.wy / CELDA),
		q.hasta.c, q.hasta.wx, q.hasta.wy, q.faccion, p, h, desde == nil and 1 or 0, q.velocidad, q.rodeo or 0,
		P.version + (q.soloAPie and 1e6 or 0) + (q.evitar and (P.evitarVersion or 0) * 1e7 or 0))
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
