-- Alfa - Rutas: el mejor orden de las paradas (1.7.0, R1). toxic3000 / La Jauría. GPL-3.0.
--
-- Aceptar, hacer y entregar, mezclados como salga más corto: tomar tres, entregar dos, tomar
-- otras tres y entregar todas... lo que tarde menos. Antes cada ruta iba a lo más cercano, por
-- zonas, y se retocaba: 12 % más tiempo que la mejor posible; esta, 2 % (y 0,2 % si los tiempos
-- fueran exactos). Medido en tools/banco/analisis170_orden.lua: 48 rutas en 12 pueblos.
--
--   Optimo.Ordenar(paradas, desde, costo, op?) -> orden (números de parada), segundos de camino
--       paradas   las de Plan.PasosDe: { inP, outP, deps = { paradas que van antes }, ocupa = 1 (toma una
--                 misión) | -1 (la entrega) | nil }
--       costo(a, b) -> segundos entre dos puntos
--       op.ceder  para repartirlo en el fondo       op.ancho  cuántos caminos a medias se guardan
--       op.cupo   cuántas misiones más caben en tu diario (nil: no importa)
--   Optimo.Segundos(orden, paradas, desde, costo) -> segundos de ese orden
--   Optimo.Meter(orden, paradas, desde, costo)  las paradas que le faltan, donde menos alargan el camino
--   Optimo.Cumple(orden, paradas) -> bool      (cada parada va después de las suyas)
--
-- Cómo: se avanza parada por parada desde donde estás. De todos los caminos a medias que ya
-- pasaron por las mismas paradas y están en el mismo lugar, solo sirve el más corto; y de los
-- que llevan las mismas paradas hechas, se guardan los ANCHO que pintan mejor (lo que llevan
-- más lo menos que les puede faltar). Con pocas paradas eso los revisa todos: es el mejor sin
-- más. Al final, a los que acaban en lugares distintos se les mueven tramos, por si quedó algo.
--
-- Al llegar con alguien se hace todo lo que se puede ahí (entregar y tomar no cuestan camino).

local ADDON, M = ...
local Op = {}
M.Optimo = Op

local type, ipairs, tonumber = type, ipairs, tonumber
local min, max, huge = math.min, math.max, math.huge
local sort = table.sort

local ANCHO = 60         -- caminos a medias que se guardan por nivel (el doble no mejora y tarda el doble)
local REPASOS, LARGO = 12, 8 -- al final: cuántos caminos enteros se repasan y de cuántas paradas es el tramo más largo que se mueve
local MISMO = 1          -- segundos: de una parada a otra, es el mismo lugar
local LEJISIMOS = 7200   -- segundos: sin medida
local POR_NUMERO = 48    -- paradas que caben en un número (2^53 exacto)
local TOPE = POR_NUMERO * 2
Op.ANCHO, Op.TOPE = ANCHO, TOPE

local UNO, DOS = {}, {}
for i = 1, POR_NUMERO do UNO[i], DOS[i] = 2 ^ (i - 1), 2 ^ i end
for i = POR_NUMERO + 1, TOPE do UNO[i], DOS[i] = UNO[i - POR_NUMERO], DOS[i - POR_NUMERO] end

local function nada() end
local function segundos(v)
	v = tonumber(v)
	if not v or v ~= v or v > LEJISIMOS then return LEJISIMOS end
	return v < 0 and 0 or v
end

-- Los costos, cada uno una vez: ini[i] (desde donde estás) y entre[i][j].
local function medir(paradas, desde, costo, ceder)
	local n = #paradas
	local ini, entre = {}, {}
	for i, s in ipairs(paradas) do
		ini[i] = desde and s.inP and segundos(costo(desde, s.inP)) or 0
		local fila = {}
		local sal = s.outP or s.inP
		for j = 1, n do
			if i ~= j then
				local en = paradas[j].inP
				fila[j] = sal and en and segundos(costo(sal, en)) or 0
			end
		end
		entre[i] = fila
		ceder()
	end
	return ini, entre
end

function Op.Segundos(orden, paradas, desde, costo)
	local t, antes = 0, desde
	for _, i in ipairs(orden) do
		local s = paradas[i]
		if antes and s.inP then t = t + segundos(costo(antes, s.inP)) end
		antes = s.outP or s.inP or antes
	end
	return t
end

function Op.Cumple(orden, paradas)
	local pos = {}
	for k, i in ipairs(orden) do pos[i] = k end
	for k, i in ipairs(orden) do
		for _, d in ipairs(paradas[i].deps or {}) do
			if paradas[d] and (pos[d] or huge) >= k then return false end
		end
	end
	return true
end

-- Sin mover lo que ya iba (la ruta en marcha que suma una misión: Ajustar.lua).
function Op.Meter(orden, paradas, desde, costo)
	local pos = {}
	local function numerar() for k, i in ipairs(orden) do pos[i] = k end end
	numerar()
	local algo = true
	while algo do
		algo = false
		for i, s in ipairs(paradas) do
			local desdeK, lista = 1, not pos[i]
			for _, d in ipairs(lista and s.deps or {}) do
				if not pos[d] then lista = false break end
				desdeK = max(desdeK, pos[d] + 1)
			end
			if lista then
				local hastaK = #orden + 1
				for k = #orden, 1, -1 do
					for _, d in ipairs(paradas[orden[k]].deps or {}) do if d == i then hastaK = k end end
				end
				local mejorK, mejorC
				for k = desdeK, max(desdeK, hastaK) do
					local a, b = k > 1 and paradas[orden[k - 1]] or nil, orden[k] and paradas[orden[k]] or nil
					local de = a and (a.outP or a.inP) or desde
					local c = de and segundos(costo(de, s.inP)) or 0
					if b then c = c + segundos(costo(s.outP or s.inP, b.inP)) - (de and segundos(costo(de, b.inP)) or 0) end
					if not mejorC or c < mejorC then mejorK, mejorC = k, c end
				end
				table.insert(orden, mejorK, i)
				numerar()
				algo = true
			end
		end
	end
	return orden
end

-- Las dependencias que de verdad se pueden cumplir: fuera las repetidas, las de sí misma y las
-- que se muerden la cola (A pide a B y B a A: un dato malo no deja la ruta a medias).
local function dependencias(paradas)
	local n = #paradas
	local deps = {}
	for i = 1, n do
		local vistas, l = {}, {}
		for _, d in ipairs(paradas[i].deps or {}) do
			if d ~= i and paradas[d] and not vistas[d] then vistas[d] = true l[#l + 1] = d end
		end
		deps[i] = l
	end
	local hechas, quedan = {}, n
	while quedan > 0 do
		local avance = false
		for i = 1, n do
			if not hechas[i] then
				local lista = true
				for _, d in ipairs(deps[i]) do if not hechas[d] then lista = false break end end
				if lista then hechas[i], quedan, avance = true, quedan - 1, true end
			end
		end
		if not avance then
			-- un círculo: la primera que espera se suelta de lo que no llega
			for i = 1, n do
				if not hechas[i] then
					local l = {}
					for _, d in ipairs(deps[i]) do if hechas[d] then l[#l + 1] = d end end
					deps[i] = l
					break
				end
			end
		end
	end
	return deps
end

-- Los lugares: paradas a un paso una de otra (el mismo PNJ, o dos que están juntos).
local function lugares(n, entre)
	local de, grupos = {}, {}
	for i = 1, n do
		if not de[i] then
			local g = { i }
			de[i] = #grupos + 1
			for j = i + 1, n do
				if not de[j] and entre[i][j] <= MISMO and entre[j][i] <= MISMO then
					de[j] = de[i]
					g[#g + 1] = j
				end
			end
			grupos[#grupos + 1] = g
		end
	end
	return de, grupos
end

-- Un repaso: mover un tramo de paradas seguidas a otro lugar mientras ahorre camino.
local function repasar(orden, ini, entre, deps, ceder)
	local n = #orden
	local usa = {} -- [d] = { las que la esperan }
	for i = 1, n do usa[i] = usa[i] or {} end
	for i = 1, n do for _, d in ipairs(deps[i]) do local l = usa[d] l[#l + 1] = i end end
	local pos = {}
	local function numerar() for k = 1, n do pos[orden[k]] = k end end
	numerar()
	local function va(a, b) -- de la parada a (0: donde estás) a la b (nil: nada)
		if not b then return 0 end
		if a == 0 then return ini[b] end
		return entre[a][b]
	end
	for _ = 1, 4 do
		local cambio = false
		for largo = 1, min(LARGO, n - 1) do
			local k = 1
			while k + largo - 1 <= n do
				local a, z = orden[k], orden[k + largo - 1]
				local antes, sigue = k > 1 and orden[k - 1] or 0, orden[k + largo]
				local quita = va(antes, a) + va(z, sigue) - va(antes, sigue)
				-- Hasta dónde se puede mover el tramo sin pasar a una que lo espera o a una que espera.
				local desdeK, hastaK = 1, n - largo + 1
				for q = k, k + largo - 1 do
					for _, d in ipairs(deps[orden[q]]) do
						if pos[d] < k then desdeK = max(desdeK, pos[d] + 1) end
					end
					for _, u in ipairs(usa[orden[q]]) do
						if pos[u] > k + largo - 1 then hastaK = min(hastaK, pos[u] - largo) end
					end
				end
				-- (y al revés, si ninguna de las del tramo espera a otra del tramo)
				local alReves = largo > 1 and 0 or nil
				for q = k + 1, alReves and k + largo - 1 or 0 do
					for _, d in ipairs(deps[orden[q]]) do if pos[d] >= k then alReves = nil break end end
					if not alReves then break end
					alReves = alReves + entre[orden[q]][orden[q - 1]] - entre[orden[q - 1]][orden[q]]
				end
				local mejorK, mejorG, vuelta = nil, 0.5, false
				for destino = desdeK, hastaK do
					-- (el lugar `destino` en la lista ya sin el tramo)
					local p, s
					if destino < k then p, s = destino > 1 and orden[destino - 1] or 0, orden[destino]
					elseif destino == k then p, s = antes, sigue
					else p, s = orden[destino + largo - 1], orden[destino + largo] end
					local sin = quita + va(p, s)
					local g = destino ~= k and sin - va(p, a) - va(z, s) or 0
					if g > mejorG then mejorK, mejorG, vuelta = destino, g, false end
					if alReves then
						g = sin - va(p, z) - va(a, s) - alReves
						if g > mejorG then mejorK, mejorG, vuelta = destino, g, true end
					end
				end
				if mejorK then
					local tramo = {}
					for _ = 1, largo do tramo[#tramo + 1] = table.remove(orden, k) end
					for q = 1, largo do table.insert(orden, mejorK + q - 1, tramo[vuelta and largo + 1 - q or q]) end
					numerar()
					cambio = true
				end
				k = k + 1
			end
			ceder()
		end
		if not cambio then break end
	end
	return orden
end

local function porF(a, b) return a.f < b.f end

function Op.Ordenar(paradas, desde, costo, op)
	local n = type(paradas) == "table" and #paradas or 0
	if n == 0 then return {}, 0 end
	local ceder = op and op.ceder or nada
	local ancho = op and tonumber(op.ancho) or ANCHO
	local ini, entre = medir(paradas, desde, costo, ceder)
	if n == 1 then return { 1 }, ini[1] end
	local deps = dependencias(paradas)
	-- Lo más cercano que ya se pueda, y el repaso: con más paradas de las que caben (nunca en el juego: tu diario no llega).
	local function aLoCercano()
		local orden, hechas, aqui = {}, {}, 0
		for _ = 1, n do
			local bi, bc
			for i = 1, n do
				if not hechas[i] then
					local si = true
					for _, d in ipairs(deps[i]) do if not hechas[d] then si = false break end end
					local c = si and (aqui == 0 and ini[i] or entre[aqui][i])
					if si and (not bi or c < bc) then bi, bc = i, c end
				end
			end
			hechas[bi], aqui = true, bi
			orden[#orden + 1] = bi
			ceder()
		end
		repasar(orden, ini, entre, deps, ceder)
		return orden, Op.Segundos(orden, paradas, desde, costo)
	end
	if n > TOPE then return aLoCercano() end
	local lugarDe, grupos = lugares(n, entre)
	-- Lo menos que cuesta llegar a cada lugar (desde cualquier otro): la cuenta de lo que falta.
	local menos = {}
	for p, g in ipairs(grupos) do
		local m = huge
		for _, j in ipairs(g) do
			m = min(m, ini[j])
			for i = 1, n do if lugarDe[i] ~= p then m = min(m, entre[i][j]) end end
		end
		menos[p] = m < huge and m or 0
	end
	local cupo = op and tonumber(op.cupo) or nil
	if cupo then -- (con sitio de sobra no hay nada que contar)
		local toma = 0
		for i = 1, n do if paradas[i].ocupa == 1 then toma = toma + 1 end end
		if toma <= cupo then cupo = nil end
	end
	local falta = 0
	for p = 1, #grupos do falta = falta + menos[p] end
	local function hecha(i, x, y)
		if i <= POR_NUMERO then return x % DOS[i] >= UNO[i] end
		return y % DOS[i] >= UNO[i]
	end
	local function sePuede(i, x, y, libres)
		if hecha(i, x, y) then return false end
		if libres and (paradas[i].ocupa or 0) > libres then return false end
		local ds = deps[i]
		for k = 1, #ds do if not hecha(ds[k], x, y) then return false end end
		return true
	end
	local function trasHacer(i, libres) return libres and libres - (paradas[i].ocupa or 0) end
	-- [cuántas llevas] = { lista = { camino a medias... }, por = { [lugar] = { [hechas] = camino } } }
	-- camino = { a, b (las hechas, en dos números), u (la última), g (lo que lleva), f (g + lo que falta),
	--            h (lo que falta, a lo menos), padre, hizo = { paradas de este paso }, libres (en tu diario) }
	local niveles = { [0] = { lista = { { a = 0, b = 0, u = 0, g = 0, h = falta, f = falta, libres = cupo } } } }
	-- De `e` a la parada i: y ya que estás ahí, todo lo que se pueda en ese mismo lugar.
	local function seguir(e, lleva, i)
		local x, y, libres, hizo, cuantas = e.a, e.b, trasHacer(i, e.libres), { i }, 1
		if i <= POR_NUMERO then x = x + UNO[i] else y = y + UNO[i] end
		local p = lugarDe[i]
		local g = grupos[p]
		local ultima, gasto = i, e.g + (e.u == 0 and ini[i] or entre[e.u][i])
		local completo = true
		if #g > 1 then
			local otra = true
			while otra do
				otra = false
				for k = 1, #g do
					local j = g[k]
					if sePuede(j, x, y, libres) then
						if j <= POR_NUMERO then x = x + UNO[j] else y = y + UNO[j] end
						libres = trasHacer(j, libres)
						gasto = gasto + entre[ultima][j]
						ultima, cuantas, otra = j, cuantas + 1, true
						hizo[cuantas] = j
					end
				end
			end
			for k = 1, #g do if not hecha(g[k], x, y) then completo = false break end end
		end
		local h = completo and e.h - menos[p] or e.h
		local nv = niveles[lleva + cuantas]
		if not nv then nv = { lista = {}, por = {} } niveles[lleva + cuantas] = nv end
		local porP = nv.por[p]
		if not porP then porP = {} nv.por[p] = porP end
		local clave = n > POR_NUMERO and (x .. ":" .. y) or x
		local ya = porP[clave]
		if ya and gasto >= ya.g then return end
		if not ya then
			ya = { a = x, b = y }
			porP[clave] = ya
			nv.lista[#nv.lista + 1] = ya
		end
		ya.u, ya.g, ya.h, ya.f, ya.padre, ya.hizo, ya.libres = ultima, gasto, h, gasto + h, e, hizo, libres
	end
	local vueltas = 0
	for lleva = 0, n - 1 do
		local nivel = niveles[lleva]
		local lista = nivel and nivel.lista
		if lista and #lista > ancho then sort(lista, porF) end
		for c = 1, lista and min(#lista, ancho) or 0 do
			local e = lista[c]
			local algo = false
			for i = 1, n do
				if sePuede(i, e.a, e.b, e.libres) then algo = true seguir(e, lleva, i) end
			end
			if not algo and e.libres then
				-- El diario lleno y nada que entregar: se sigue como si cupiera (mejor una ruta que ninguna).
				e.libres = nil
				for i = 1, n do if sePuede(i, e.a, e.b, nil) then seguir(e, lleva, i) end end
			end
			vueltas = vueltas + 1
			if vueltas % 4 == 0 then ceder() end
		end
		niveles[lleva] = nil -- (los de donde salió alguno siguen vivos por él)
	end
	-- Los caminos enteros (uno por lugar donde se puede acabar): se repasan los mejores y gana el más corto.
	local enteros = niveles[n] and niveles[n].lista or {}
	if #enteros == 0 then return aLoCercano() end
	sort(enteros, function(x, y) return x.g < y.g end)
	local orden, gasto
	for k = 1, min(#enteros, REPASOS) do
		local tramos, e = {}, enteros[k]
		while e do tramos[#tramos + 1] = e.hizo or {} e = e.padre end
		local o, g = {}, enteros[k].g
		for q = #tramos, 1, -1 do for _, i in ipairs(tramos[q]) do o[#o + 1] = i end end
		if not cupo then -- (con el diario justo, el repaso podría tomar una que no cabe)
			repasar(o, ini, entre, deps, ceder)
			g = ini[o[1]]
			for q = 2, n do g = g + entre[o[q - 1]][o[q]] end
		end
		if not gasto or g < gasto - 0.01 then orden, gasto = o, g end
	end
	return orden, gasto
end
