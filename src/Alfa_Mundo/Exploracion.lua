-- Alfa - Mundo: las piezas del mapa que Alfa ya conoce (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- El juego solo dice qué piezas de una zona tiene descubiertas este personaje
-- (C_MapExplorationInfo.GetExploredMapTextures): de las que faltan no hay
-- nada que leer. Hasta la 1.4.9 la lista completa venía de una tabla del motor;
-- ahora Alfa la aprende: cada pieza que cualquiera de tus personajes ya
-- descubrió queda anotada en la cuenta (solo números: su tamaño, su lugar y
-- los archivos del juego que la dibujan). Así «Zonas sin descubrir» y «Por
-- descubrir» enseñan, en un personaje nuevo, lo que ya exploraron los otros.
-- Lo que nadie ha pisado todavía no se puede enseñar (el mapa queda como el
-- del juego, nunca con un hueco).
--
-- Se aprende al cambiar de zona, al descubrir algo, al abrir el mapa de Alfa y,
-- una vez por sesión, poco a poco, de todas las zonas (una por cuadro, fuera de
-- combate). Guardado: AlfaNucleoDB.mundo.piezas[mapa]["ancho:alto:x:y"] =
-- "ancho,alto,x,y,arriba,archivo,archivo...".
--
--   Ex.Aprender(mapa) -> piezas nuevas     Ex.AprenderTodo()
--   Ex.Todas(mapa) -> { pieza, ... }        Ex.Mias(mapa) -> { [clave] = true } | nil
--   Ex.Faltan(mapa) -> { pieza, ... }       pieza = { w, h, x, y, arriba, archivos = { ... }, clave }
--   Ex.Clave(w, h, x, y) -> texto           Ex.Mosaicos(tw, th, pieza, fn, ctx)
--       fn(ctx, archivo, x, y, w, h, derecha, abajo): cada archivo de la pieza en
--       su lugar (x, y, w, h en texeles del arte de la zona; derecha/abajo, la
--       parte que se usa del archivo, para recortarlo)

local ADDON, M = ...
local N = AlfaNucleo

local type, ipairs, pairs, pcall, tonumber, tostring, format, ceil = type, ipairs, pairs, pcall, tonumber, tostring, string.format, math.ceil
local concat, sort = table.concat, table.sort

local Ex = {}
M.Exploracion = Ex

local TOPE_ARCHIVOS = 64 -- una pieza con más archivos que esto no se guarda (algo raro)

local function datos()
	local d = N.Datos("mundo")
	if type(d.piezas) ~= "table" then d.piezas = {} end
	return d.piezas
end

function Ex.Clave(w, h, x, y) return format("%d:%d:%d:%d", tonumber(w) or 0, tonumber(h) or 0, tonumber(x) or 0, tonumber(y) or 0) end

local function leerJuego(mapa)
	local X = rawget(_G, "C_MapExplorationInfo")
	if not (type(mapa) == "number" and type(X) == "table" and type(X.GetExploredMapTextures) == "function") then return nil end
	local ok, lista = pcall(X.GetExploredMapTextures, mapa)
	return ok and type(lista) == "table" and lista or nil
end

local function numero(v) return N.LeerNumero(v) end

-- Una pieza del juego -> clave, texto guardado | nil
local function deJuego(e)
	if type(e) ~= "table" or N.Si(e.isShownByMouseOver) then return nil end
	local w, h, x, y = numero(e.textureWidth), numero(e.textureHeight), numero(e.offsetX), numero(e.offsetY)
	local ids = e.fileDataIDs
	if not (w and h and x and y and w > 0 and h > 0 and type(ids) == "table" and #ids > 0 and #ids <= TOPE_ARCHIVOS) then return nil end
	local partes = { w, h, x, y, N.Si(e.isDrawOnTopLayer) and 1 or 0 }
	for i = 1, #ids do
		local id = numero(ids[i])
		if not id then return nil end
		partes[#partes + 1] = id
	end
	return Ex.Clave(w, h, x, y), concat(partes, ",")
end

-- Lo que el juego dice de este personaje se anota en la cuenta. -> nuevas
function Ex.Aprender(mapa)
	local lista = leerJuego(mapa)
	if not lista then return 0 end
	local d = datos()
	local nuevas = 0
	for _, e in ipairs(lista) do
		local clave, texto = deJuego(e)
		if clave then
			local m = d[mapa]
			if not m then m = {} d[mapa] = m end
			if m[clave] ~= texto then
				if m[clave] == nil then nuevas = nuevas + 1 end
				m[clave] = texto
			end
		end
	end
	return nuevas
end

-- Las claves de lo que tiene este personaje (nil si el juego no responde).
function Ex.Mias(mapa)
	local lista = leerJuego(mapa)
	if not lista then return nil end
	local out = {}
	for _, e in ipairs(lista) do
		local clave = deJuego(e)
		if clave then out[clave] = true end
	end
	return out
end

local function pieza(clave, texto)
	local n = {}
	for v in tostring(texto):gmatch("[^,]+") do n[#n + 1] = tonumber(v) end
	if #n < 6 then return nil end
	local p = { n[1], n[2], n[3], n[4], arriba = n[5] == 1, archivos = {}, clave = clave }
	for i = 6, #n do p.archivos[#p.archivos + 1] = n[i] end
	return p
end

-- Todas las que conoce Alfa de un mapa (las tuyas de ahora también), en un orden fijo.
function Ex.Todas(mapa)
	if type(mapa) ~= "number" then return {} end
	Ex.Aprender(mapa)
	local m = datos()[mapa]
	local out = {}
	for clave, texto in pairs(m or {}) do
		local p = pieza(clave, texto)
		if p then out[#out + 1] = p end
	end
	sort(out, function(a, b) return a.clave < b.clave end)
	return out
end

-- Las que conoce Alfa y este personaje todavía no.
function Ex.Faltan(mapa)
	local mias = Ex.Mias(mapa)
	local out = {}
	if not mias then return out end
	for _, p in ipairs(Ex.Todas(mapa)) do
		if not mias[p.clave] then out[#out + 1] = p end
	end
	return out
end

-- Cada archivo de una pieza en su lugar: una pieza de w x h texeles se parte en
-- archivos de tw x th (el último de cada fila y columna, más chico), de
-- izquierda a derecha y de arriba abajo, como los pone el juego.
function Ex.Mosaicos(tw, th, p, fn, ctx)
	local w, h, x, y = p[1], p[2], p[3], p[4]
	if not (tw and th and tw > 0 and th > 0 and w and h) then return end
	local cols, filas = ceil(w / tw), ceil(h / th)
	local k = 0
	for j = 0, filas - 1 do
		local alto = (j < filas - 1) and th or (h - j * th)
		for i = 0, cols - 1 do
			local ancho = (i < cols - 1) and tw or (w - i * tw)
			k = k + 1
			local archivo = p.archivos[k]
			if archivo and ancho > 0 and alto > 0 then
				fn(ctx, archivo, x + i * tw, y + j * th, ancho, alto, ancho / tw, alto / th)
			end
		end
	end
end

-- Una vez por sesión, todas las zonas del mundo (una por cuadro, nunca en combate).
local todo
function Ex.AprenderTodo()
	if todo then return end
	local Geo = M.Geo
	if not Geo then return end
	local lista = {}
	for _, cont in ipairs(Geo.Continentes()) do
		for _, z in ipairs(Geo.Zonas(cont)) do lista[#lista + 1] = z.id end
	end
	todo = { lista = lista, i = 1 }
	local function paso()
		if InCombatLockdown and InCombatLockdown() then
			N.FueraDeCombate("mundo.exploracion", function() N.Despues(0, paso) end)
			return
		end
		local id = todo.lista[todo.i]
		if not id then return end
		todo.i = todo.i + 1
		pcall(Ex.Aprender, id)
		N.Despues(0, paso)
	end
	N.Despues(0, paso)
end

if type(N.AlConectar) == "function" then
	N.AlConectar(function() N.Despues(20, Ex.AprenderTodo) end)
end
N.Evento("MAP_EXPLORATION_UPDATED", function()
	local Ds = M.Descubrir
	local zona = Ds and Ds.Zona and Ds.Zona()
	if zona then pcall(Ex.Aprender, zona) end
end)
