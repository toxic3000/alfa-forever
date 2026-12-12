-- Alfa - Mazmorras: dónde va cada nombre en el plano (1.7.2, punto 33). toxic3000 / La Jauría. GPL-3.0.
--
-- En los planos con muchos jefes juntos, los nombres que no cabían alrededor de su calavera se
-- escondían (uno de cada tres con el plano entero). Aquí se busca lugar para todos:
--   1. Junto a su calavera (8 lugares), en un renglón o en dos, sin tapar nada: ni otro nombre,
--      ni una calavera, ni la entrada, ni un punto rojo.
--   2. Si así no caben, al margen del plano (casi siempre sobra lugar a los lados), en dos
--      columnas, con su número y una línea guía hasta su calavera. Las guías no se cruzan.
--   3. Sin margen (el plano ya llena el recuadro), en un hueco cercano, también con su guía.
-- Solo números: no crea ni mueve marcos (eso es de MapaDentro.lua), así que el banco lo prueba solo.
--
--   Ro.Acomodar(items, muros, puntos, region) -> escondidos
--     items:  { { px, py, t (calavera), w, h (en un renglón), w2, h2 (en dos) | nil, wm, hm (al
--               margen, con su número), wm2, hm2 | nil, prioridad } }
--     muros:  { { x0, y0, x1, y1, dueno } } lo que ningún nombre tapa (calaveras, la entrada...)
--     puntos: { x1, y1, r1, x2, y2, r2, ... } los puntos rojos
--     region: { lw, lh (el plano), x0, x1, y0, y1 (hasta dónde se puede escribir) }
--   Cada item queda con: lugar ("cerca" | "margen" | "hueco" | nil), caja = { x0, y0, x1, y1 },
--     dos (en dos renglones), alinear ("LEFT" | "RIGHT" | "CENTER"), gx, gy (punta de la guía) | nil
-- Todo en las unidades del lienzo: x a la derecha, y hacia abajo.

local ADDON, M = ...
local ipairs, max, min, floor, sqrt, abs = ipairs, math.max, math.min, math.floor, math.sqrt, math.abs

local Ro = {}
M.Rotulos = Ro

local AIRE = 2        -- entre dos nombres
local SEPARA = 16     -- del borde del plano a la columna de nombres
local MIN_COLUMNA = 60 -- menos ancho que esto no es una columna
local VECINOS = { "abajo", "arriba", "derecha", "izquierda", "abajoDerecha", "abajoIzquierda", "arribaDerecha", "arribaIzquierda" }
Ro.VECINOS = VECINOS

local function choca(x0, y0, x1, y1, b) return x0 < b[3] and b[1] < x1 and y0 < b[4] and b[2] < y1 end

-- La caja de un nombre de w x h en uno de los 8 lugares de su calavera, y cómo se alinea.
local function vecino(lugar, px, py, t, w, h)
	local r = t / 2
	if lugar == "abajo" then return px - w / 2, py + r + 5, px + w / 2, py + r + 5 + h, "CENTER" end
	if lugar == "arriba" then return px - w / 2, py - r - 5 - h, px + w / 2, py - r - 5, "CENTER" end
	if lugar == "derecha" then return px + r + 11, py - h / 2, px + r + 11 + w, py + h / 2, "LEFT" end
	if lugar == "izquierda" then return px - r - 3 - w, py - h / 2, px - r - 3, py + h / 2, "RIGHT" end
	-- (las esquinas: el nombre empieza o termina en el borde de la calavera)
	local abajo = lugar == "abajoDerecha" or lugar == "abajoIzquierda"
	local y0 = abajo and py + r + 5 or py - r - 5 - h
	if lugar == "abajoDerecha" or lugar == "arribaDerecha" then return px - r, y0, px - r + w, y0 + h, "LEFT" end
	return px + r - w, y0, px + r, y0 + h, "RIGHT"
end

-- ¿Queda libre esa caja? puntos = nil: los puntos rojos no cuentan.
local function libre(x0, y0, x1, y1, muros, puestos, puntos, yo)
	for _, b in ipairs(muros) do if b.dueno ~= yo and choca(x0, y0, x1, y1, b) then return false end end
	for _, b in ipairs(puestos) do if choca(x0 - AIRE, y0 - 1, x1 + AIRE, y1 + 1, b) then return false end end
	if puntos then
		for i = 1, #puntos, 3 do
			local r = puntos[i + 2]
			local x, y = puntos[i], puntos[i + 1]
			if x + r > x0 and x - r < x1 and y + r > y0 and y - r < y1 then return false end
		end
	end
	return true
end

local function poner(it, lugar, x0, y0, x1, y1, dos, alinear, puestos)
	it.lugar, it.dos, it.alinear = lugar, dos or nil, alinear
	it.caja = { x0, y0, x1, y1 }
	puestos[#puestos + 1] = it.caja
end

-- Junto a su calavera (si en un renglón no cabe, en dos) -> bool
local function cerca(it, muros, puestos, puntos, x0, x1, y0, y1)
	for dos = 0, it.w2 and 1 or 0 do
		local w, h = it.w, it.h
		if dos == 1 then w, h = it.w2, it.h2 end
		for _, lugar in ipairs(VECINOS) do
			local a, b, c, d, al = vecino(lugar, it.px, it.py, it.t, w, h)
			if a >= x0 and c <= x1 and b >= y0 and d <= y1 and libre(a, b, c, d, muros, puestos, puntos, it) then
				poner(it, "cerca", a, b, c, d, dos == 1, al, puestos)
				it.vecino = lugar
				return true
			end
		end
	end
	return false
end

-- ¿Se cruzan el tramo a-b y el c-d?
local function lado(ax, ay, bx, by, cx, cy) return (bx - ax) * (cy - ay) - (by - ay) * (cx - ax) end
local function cruzan(ax, ay, bx, by, cx, cy, dx, dy)
	local s1, s2 = lado(ax, ay, bx, by, cx, cy), lado(ax, ay, bx, by, dx, dy)
	local s3, s4 = lado(cx, cy, dx, dy, ax, ay), lado(cx, cy, dx, dy, bx, by)
	return s1 * s2 < 0 and s3 * s4 < 0
end

-- ¿La guía pasa por encima de esa caja?
local function pisa(x1, y1, x2, y2, b)
	if max(x1, x2) < b[1] or min(x1, x2) > b[3] or max(y1, y2) < b[2] or min(y1, y2) > b[4] then return false end
	return cruzan(x1, y1, x2, y2, b[1], b[2], b[3], b[4]) or cruzan(x1, y1, x2, y2, b[1], b[4], b[3], b[2])
end

-- Una columna: cada nombre a la altura de su calavera, sin encimarse ni salirse.
local function apilar(col, y0, y1)
	local y = y0
	for _, it in ipairs(col) do
		it.my = max(y, min(it.py - it.mh / 2, y1 - it.mh))
		y = it.my + it.mh + AIRE
	end
	y = y1
	for i = #col, 1, -1 do
		local it = col[i]
		if it.my + it.mh > y then it.my = y - it.mh end
		y = it.my - AIRE
	end
	return #col == 0 or col[1].my >= y0 - 0.5
end

local function alto(col) local s = -AIRE for _, it in ipairs(col) do s = s + it.mh + AIRE end return s end
local function porAltura(a, b) if a.py ~= b.py then return a.py < b.py end return a.px < b.px end

-- Los nombres al margen: dos columnas con guía -> true, o false si no caben (y no toca nada).
local function alMargen(lista, puestos, R)
	local ancho = { izq = -SEPARA - R.x0, der = R.x1 - R.lw - SEPARA }
	local cols = { izq = {}, der = {} }
	local cabe = {}
	for _, it in ipairs(lista) do
		cabe[it] = {}
		for l, a in pairs(ancho) do
			if a >= MIN_COLUMNA then
				if it.wm <= a then cabe[it][l] = 1 elseif it.wm2 and it.wm2 <= a then cabe[it][l] = 2 end
			end
		end
		local l = it.px < R.lw / 2 and "izq" or "der"
		if not cabe[it][l] then l = l == "izq" and "der" or "izq" end
		if not cabe[it][l] then return false end
		cols[l][#cols[l] + 1] = it
	end
	local function medir(l) for _, it in ipairs(cols[l]) do it.mh = cabe[it][l] == 2 and it.hm2 or it.hm end end
	medir("izq") medir("der")
	-- (una columna llena pasa al otro lado a los que están más al centro)
	local total = R.y1 - R.y0
	for _, par in ipairs({ { "izq", "der" }, { "der", "izq" } }) do
		local de, a = par[1], par[2]
		while alto(cols[de]) > total do
			local k
			for i, it in ipairs(cols[de]) do
				if cabe[it][a] and (not k or abs(it.px - R.lw / 2) < abs(cols[de][k].px - R.lw / 2)) then k = i end
			end
			if not k then return false end
			local it = table.remove(cols[de], k)
			cols[a][#cols[a] + 1] = it
			medir(a)
			if alto(cols[a]) > total then return false end
		end
	end
	for l, col in pairs(cols) do
		table.sort(col, porAltura)
		local gx = l == "izq" and -SEPARA + 3 or R.lw + SEPARA - 3
		-- (dos guías que se cruzan cambian de renglón; cada cambio acorta las dos, así que termina)
		for _ = 1, 12 do
			if not apilar(col, R.y0, R.y1) then return false end
			local cambio = false
			for i = 1, #col do
				for j = i + 1, #col do
					local a, b = col[i], col[j]
					if cruzan(a.px, a.py, gx, a.my + a.mh / 2, b.px, b.py, gx, b.my + b.mh / 2) then
						col[i], col[j] = b, a
						cambio = true
						break
					end
				end
				if cambio then break end
			end
			if not cambio then break end
		end
		for _, it in ipairs(col) do
			local dos = cabe[it][l] == 2
			local w = dos and it.wm2 or it.wm
			local x0 = l == "izq" and -SEPARA - w or R.lw + SEPARA
			poner(it, "margen", x0, it.my, x0 + w, it.my + it.mh, dos, l == "izq" and "RIGHT" or "LEFT", puestos)
			it.gx, it.gy = gx, it.my + it.mh / 2
		end
	end
	return true
end

-- Un hueco cercano, con su guía: vueltas cada vez más anchas alrededor de la calavera.
local RADIOS = { 34, 50, 68, 88, 112, 140, 175, 215, 260, 310 }
-- limpia: su guía no pasa por otro nombre ni su nombre queda sobre otra guía.
local function enHueco(it, muros, puestos, puntos, R, guias, limpia)
	local function estorba(x0, y0, x1, y1, gx, gy)
		for _, b in ipairs(puestos) do if pisa(it.px, it.py, gx, gy, b) then return true end end
		local yo = { x0, y0, x1, y1 }
		for _, g in ipairs(guias) do if pisa(g.px, g.py, g.gx, g.gy, yo) then return true end end
		return false
	end
	for _, r in ipairs(RADIOS) do
		local mejor, costo
		for dos = 0, it.wm2 and 1 or 0 do
			local w, h = it.wm, it.hm
			if dos == 1 then w, h = it.wm2, it.hm2 end
			for k = 0, 15 do
				local ang = k * math.pi / 8
				local dx, dy = math.cos(ang), math.sin(ang)
				local cx, cy = it.px + dx * r, it.py + dy * r
				local x0 = (dx > 0.2 and cx) or (dx < -0.2 and cx - w) or cx - w / 2
				local y0 = cy - h / 2
				if x0 >= R.x0 and x0 + w <= R.x1 and y0 >= R.y0 and y0 + h <= R.y1
					and libre(x0, y0, x0 + w, y0 + h, muros, puestos, puntos, nil) then
					local al = (dx > 0.2 and "LEFT") or (dx < -0.2 and "RIGHT") or "CENTER"
					local c = dos * 8 + abs(dy) * 4
					local gx = (al == "LEFT" and x0 - 3) or (al == "RIGHT" and x0 + w + 3) or x0 + w / 2
					local gy = al ~= "CENTER" and y0 + h / 2 or (dy > 0 and y0 or y0 + h)
					if (not costo or c < costo) and not (limpia and estorba(x0, y0, x0 + w, y0 + h, gx, gy)) then
						costo = c
						mejor = { x0, y0, x0 + w, y0 + h, dos == 1, al, gx, gy }
					end
				end
			end
		end
		if mejor then
			poner(it, "hueco", mejor[1], mejor[2], mejor[3], mejor[4], mejor[5], mejor[6], puestos)
			it.gx, it.gy = mejor[7], mejor[8]
			guias[#guias + 1] = it
			return true
		end
	end
	return false
end

local function limpiar(items) for _, it in ipairs(items) do it.lugar, it.caja, it.dos, it.gx, it.gy, it.vecino = nil, nil, nil, nil, nil, nil end end
local function porPrioridad(a, b)
	if a.prioridad ~= b.prioridad then return a.prioridad < b.prioridad end
	return (a.orden or 0) < (b.orden or 0)
end

function Ro.Acomodar(items, muros, puntos, R)
	table.sort(items, porPrioridad)
	limpiar(items)
	-- 1. Todos junto a su calavera (pueden salirse del plano hacia el margen).
	local puestos, faltan = {}, {}
	for _, it in ipairs(items) do
		if not cerca(it, muros, puestos, puntos, R.x0, R.x1, R.y0, R.y1) then faltan[#faltan + 1] = it end
	end
	if #faltan == 0 then return 0 end
	-- 2. Con margen: los que caben dentro del plano se quedan ahí; los demás, a las columnas.
	if max(-R.x0, R.x1 - R.lw) >= SEPARA + MIN_COLUMNA then
		local fuera = {}
		for _ = 1, 4 do
			limpiar(items)
			puestos, faltan = {}, {}
			for _, it in ipairs(items) do
				if fuera[it] or not cerca(it, muros, puestos, puntos, -2, R.lw + 2, R.y0, R.y1) then faltan[#faltan + 1] = it end
			end
			if not alMargen(faltan, puestos, R) then break end
			-- (un nombre por el que pasa una guía también se va al margen, y se vuelve a acomodar)
			local otro = false
			for _, a in ipairs(items) do
				if a.lugar == "cerca" then
					for _, b in ipairs(faltan) do
						if pisa(b.px, b.py, b.gx, b.gy, a.caja) then fuera[a], otro = true, true break end
					end
				end
			end
			if not otro then return 0 end
		end
		-- (si al final no hubo manera de que ninguna guía pase por un nombre, así se queda)
		if #faltan > 0 and faltan[1].lugar then return 0 end
		limpiar(items)
		puestos, faltan = {}, {}
		for _, it in ipairs(items) do
			if not cerca(it, muros, puestos, puntos, R.x0, R.x1, R.y0, R.y1) then faltan[#faltan + 1] = it end
		end
	end
	-- 3. Los que faltan, en un hueco con su guía; y si no hay ninguno limpio, sobre los puntos rojos.
	local escondidos, guias = 0, {}
	for _, it in ipairs(faltan) do
		if not (enHueco(it, muros, puestos, puntos, R, guias, true) or enHueco(it, muros, puestos, puntos, R, guias)
			or cerca(it, muros, puestos, nil, R.x0, R.x1, R.y0, R.y1) or enHueco(it, muros, puestos, nil, R, guias)) then
			escondidos = escondidos + 1
		end
	end
	return escondidos
end
