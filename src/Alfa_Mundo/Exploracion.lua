-- Alfa - Mundo: las piezas del mapa, las que ya pisaste y las que no (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- El juego solo dice qué piezas de una zona tiene descubiertas este personaje
-- (C_MapExplorationInfo.GetExploredMapTextures): de las que faltan no hay nada que leer.
--   1.5.0  Alfa las aprendía: lo que cualquiera de tus personajes había pisado quedaba anotado en
--          la cuenta. Lo que nadie había pisado no se podía enseñar.
--   1.7.2  la lista completa de todas las zonas viene en RevelarDatos.lua (tools/revelar.py la saca
--          de las tablas del juego instalado: solo números), así que «Zonas sin descubrir: Reveladas»
--          revela de verdad. Se lee un mapa a la vez y solo cuando hace falta. Si el juego ya usa otro
--          arte en un mapa (C_Map.GetMapArtID), la lista de ese mapa no se usa: nunca se pinta lo viejo.
--          Lo aprendido que ya viene en la lista se quita de tu archivo guardado; solo se anota lo que
--          la lista no trae (una pieza que el juego agregó después), y todas las zonas se vuelven a
--          mirar solo si el juego cambió de versión.
-- Guardado (casi siempre nada): AlfaNucleoDB.mundo.piezas[mapa]["ancho:alto:x:y"] =
-- "ancho,alto,x,y,arriba,archivo,archivo...".
--
--   Ex.Aprender(mapa) -> piezas nuevas     Ex.AprenderTodo()
--   Ex.Todas(mapa) -> { pieza, ... }        Ex.Mias(mapa) -> { [clave] = true } | nil
--   Ex.Faltan(mapa) -> { pieza, ... }       pieza = { w, h, x, y, arriba, archivos = { ... }, clave }
--       (son de todos: solo se leen)
--   Ex.Avance(mapa) -> tuyas, total, true si Alfa tiene la lista completa de ese mapa | nil
--   Ex.Clave(w, h, x, y) -> texto           Ex.Mosaicos(tw, th, pieza, fn, ctx)
--       fn(ctx, archivo, x, y, w, h, derecha, abajo): cada archivo de la pieza en
--       su lugar (x, y, w, h en texeles del arte de la zona; derecha/abajo, la
--       parte que se usa del archivo, para recortarlo)

local ADDON, M = ...
local N = AlfaNucleo

local type, ipairs, pairs, pcall, tonumber, tostring, next, format, ceil = type, ipairs, pairs, pcall, tonumber, tostring, next, string.format, math.ceil
local concat, sort = table.concat, table.sort

local Ex = {}
M.Exploracion = Ex

local TOPE_ARCHIVOS = 64 -- una pieza con más archivos que esto no se guarda (algo raro)
local LADO = 256         -- lo que mide cada archivo de las piezas de RevelarDatos.lua (tools/revelar.py lo comprueba)
local LADO_MIN = 32      -- ningún archivo del juego es más chico

-- Lo aprendido en la cuenta (nil si no hay nada: no se crea por leer).
local function guardado()
	local p = N.Datos("mundo").piezas
	return type(p) == "table" and p or nil
end

local function anotar(mapa, clave, texto)
	local d = N.Datos("mundo")
	if type(d.piezas) ~= "table" then d.piezas = {} end
	local m = d.piezas[mapa]
	if type(m) ~= "table" then m = {} d.piezas[mapa] = m end
	m[clave] = texto
end

function Ex.Clave(w, h, x, y) return format("%d:%d:%d:%d", tonumber(w) or 0, tonumber(h) or 0, tonumber(x) or 0, tonumber(y) or 0) end

local function numero(v) return N.LeerNumero(v) end

---------------------------------------------------------------------------
-- La lista completa (RevelarDatos.lua), un mapa a la vez
---------------------------------------------------------------------------
-- mapa -> { arte, lista = { pieza, ... }, por = { [clave] = pieza } }. Débil: lo que nadie está
-- enseñando se suelta solo (volver a leer un mapa cuesta menos de un milisegundo).
local leidos, deDatos = setmetatable({}, { __mode = "v" }), nil

-- ¿El juego sigue usando el arte del que salieron las piezas?
local function mismoArte(mapa, arte)
	local CM = rawget(_G, "C_Map")
	local fn = type(CM) == "table" and CM.GetMapArtID
	if type(fn) ~= "function" then return true end
	local ok, id = pcall(fn, mapa)
	id = ok and numero(id) or nil
	return id == nil or id == arte
end

local function delJuego(mapa)
	local P = M.PIEZAS
	if P ~= deDatos then leidos, deDatos = setmetatable({}, { __mode = "v" }), P end
	local l = leidos[mapa]
	if l then return mismoArte(mapa, l.arte) and l or nil end -- (el arte puede cambiar jugando: una fase)
	local texto = type(P) == "table" and P[mapa]
	if type(texto) ~= "string" then return nil end
	local arte, resto = texto:match("^(%d+);(.*)$")
	arte = tonumber(arte)
	if not (arte and mismoArte(mapa, arte)) then return nil end
	l = { arte = arte, lista = {}, por = {} }
	for parte in resto:gmatch("[^;]+") do
		local w, h, x, y, ids = parte:match("^(%d+),(%d+),(%-?%d+),(%-?%d+),(.+)$")
		if w then
			local clave = concat({ w, h, x, y }, ":")
			w, h, x, y = tonumber(w), tonumber(h), tonumber(x), tonumber(y)
			local p = { w, h, x, y, arriba = false, archivos = {}, clave = clave }
			local a, n = p.archivos, 0
			for id in ids:gmatch("%d+") do n = n + 1 a[n] = tonumber(id) end
			if n == 1 then
				-- un solo número: los demás archivos de la pieza son los que le siguen
				for i = 2, ceil(w / LADO) * ceil(h / LADO) do a[i] = a[1] + i - 1 end
			end
			l.lista[#l.lista + 1], l.por[clave] = p, p
		end
	end
	leidos[mapa] = l
	return l
end

---------------------------------------------------------------------------
-- Lo que dice el juego de este personaje
---------------------------------------------------------------------------
-- -> lo explorado; {} si contesta sin nada (la documentación dice que puede no devolver nada: es justo
-- la zona que nunca has pisado); nil si el juego no puede contestar
local function leerJuego(mapa)
	local X = rawget(_G, "C_MapExplorationInfo")
	if not (type(mapa) == "number" and type(X) == "table" and type(X.GetExploredMapTextures) == "function") then return nil end
	local ok, lista = pcall(X.GetExploredMapTextures, mapa)
	if not ok then return nil end
	return type(lista) == "table" and lista or {}
end

-- Una pieza del juego -> clave, texto para guardarla | nil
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

local function aTexto(p)
	return format("%d,%d,%d,%d,%d,", p[1], p[2], p[3], p[4], p.arriba and 1 or 0) .. concat(p.archivos, ",")
end

-- Lo guardado de un mapa que la lista completa ya trae igual: fuera. -> cuántas quitó
local function podar(mapa)
	local g = guardado()
	local m, l = g and g[mapa], delJuego(mapa)
	if type(m) ~= "table" then return 0 end
	local n = 0
	if l then
		for clave, texto in pairs(m) do
			local p = l.por[clave]
			if p and aTexto(p) == texto then m[clave] = nil n = n + 1 end
		end
	end
	if next(m) == nil then
		g[mapa] = nil
		if next(g) == nil then N.Datos("mundo").piezas = nil end
	end
	return n
end

-- Lo que el juego dice de este personaje y la lista no trae se anota en la cuenta. -> nuevas
local function aprender(mapa, lista)
	local l, g = delJuego(mapa), guardado()
	local mio = g and g[mapa]
	local nuevas = 0
	for _, e in ipairs(lista) do
		local clave, texto = deJuego(e)
		if clave then
			local p = l and l.por[clave]
			if not (p and aTexto(p) == texto) and not (type(mio) == "table" and mio[clave] == texto) then
				if not (type(mio) == "table" and mio[clave]) then nuevas = nuevas + 1 end
				anotar(mapa, clave, texto)
				g = guardado()
				mio = g[mapa]
			end
		end
	end
	return nuevas
end

function Ex.Aprender(mapa)
	local lista = leerJuego(mapa)
	return lista and aprender(mapa, lista) or 0
end

local function clavesDe(lista)
	local out = {}
	for _, e in ipairs(lista) do
		if type(e) == "table" and not N.Si(e.isShownByMouseOver) then
			local w, h, x, y = numero(e.textureWidth), numero(e.textureHeight), numero(e.offsetX), numero(e.offsetY)
			if w and h and x and y then out[Ex.Clave(w, h, x, y)] = true end
		end
	end
	return out
end

-- Las claves de lo que tiene este personaje (nil si el juego no responde).
function Ex.Mias(mapa)
	local lista = leerJuego(mapa)
	return lista and clavesDe(lista) or nil
end

local function pieza(clave, texto)
	local n = {}
	for v in tostring(texto):gmatch("[^,]+") do n[#n + 1] = tonumber(v) end
	if #n < 6 then return nil end
	local p = { n[1], n[2], n[3], n[4], arriba = n[5] == 1, archivos = {}, clave = clave }
	for i = 6, #n do p.archivos[#p.archivos + 1] = n[i] end
	return p
end

-- Las de la lista completa y las aprendidas (que mandan: son lo que el juego enseña hoy), en un orden fijo.
local function juntar(mapa)
	local l, g = delJuego(mapa), guardado()
	local m = g and g[mapa]
	if type(m) ~= "table" or next(m) == nil then return l and l.lista or {} end
	local out = {}
	for clave, texto in pairs(m) do
		local p = pieza(clave, texto)
		if p then out[#out + 1] = p end
	end
	for _, p in ipairs(l and l.lista or {}) do
		if not m[p.clave] then out[#out + 1] = p end
	end
	sort(out, function(a, b) return a.clave < b.clave end)
	return out
end

-- Todas las que conoce Alfa de un mapa (las tuyas de ahora también).
function Ex.Todas(mapa)
	if type(mapa) ~= "number" then return {} end
	Ex.Aprender(mapa)
	return juntar(mapa)
end

-- Las que este personaje todavía no tiene.
function Ex.Faltan(mapa)
	local out = {}
	local lista = leerJuego(mapa) -- (una sola pregunta al juego para las dos cosas)
	if not lista then return out end
	aprender(mapa, lista)
	local mias = clavesDe(lista)
	for _, p in ipairs(juntar(mapa)) do
		if not mias[p.clave] then out[#out + 1] = p end
	end
	return out
end

-- Cuántas piezas tienes y cuántas son -> tuyas, total, ¿la lista es completa? (nil si no se sabe)
function Ex.Avance(mapa)
	local lista = leerJuego(mapa)
	if not lista then return nil end
	aprender(mapa, lista)
	local mias, todas = clavesDe(lista), juntar(mapa)
	local n = 0
	for _, p in ipairs(todas) do if mias[p.clave] then n = n + 1 end end
	return n, #todas, delJuego(mapa) ~= nil
end

-- Lo que mide de verdad el archivo de un trozo de n texeles: la potencia de 2 que lo cubre, como lo
-- cuenta el propio juego (MapExplorationDataProvider.lua).
local function ladoArchivo(n)
	local l = LADO_MIN
	while l < n do l = l * 2 end
	return l
end

-- Cada archivo de una pieza en su lugar: una pieza de w x h texeles se parte en
-- archivos de tw x th (el último de cada fila y columna, más chico), de
-- izquierda a derecha y de arriba abajo, como los pone el juego.
-- 1.7.2: el archivo de la orilla no siempre mide tw x th (uno de 100 texeles mide 128, no 256): se
-- leía la parte de otro tamaño y casi la mitad de los archivos salían estirados y cortados.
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
				fn(ctx, archivo, x + i * tw, y + j * th, ancho, alto, ancho / ladoArchivo(ancho), alto / ladoArchivo(alto))
			end
		end
	end
end

---------------------------------------------------------------------------
-- Una vez por sesión, con calma
---------------------------------------------------------------------------
-- ¿El juego es el mismo del que salió la lista? (Si no contesta, se toma como otro.)
local function mismoJuego()
	if type(M.PIEZAS_JUEGO) ~= "string" or type(GetBuildInfo) ~= "function" then return false end
	local ok, version, compilacion = pcall(GetBuildInfo)
	return ok and M.PIEZAS_JUEGO == tostring(version) .. "." .. tostring(compilacion)
end
Ex.MismoJuego = mismoJuego

-- Primero se limpia lo guardado que ya viene en la lista (una vez: después no queda nada) y, si el
-- juego cambió de versión, se miran todas las zonas del mundo. Una por cuadro, nunca en combate.
local todo
function Ex.AprenderTodo()
	if todo then return end
	local Geo = M.Geo
	if not Geo then return end
	local lista = {}
	for mapa in pairs(guardado() or {}) do lista[#lista + 1] = { podar, mapa } end
	if not mismoJuego() then
		for _, cont in ipairs(Geo.Continentes()) do
			for _, z in ipairs(Geo.Zonas(cont)) do lista[#lista + 1] = { Ex.Aprender, z.id } end
		end
	end
	todo = { lista = lista, i = 1 }
	if #lista == 0 then return end
	local function paso()
		if InCombatLockdown and InCombatLockdown() then
			N.FueraDeCombate("mundo.exploracion", function() N.PorPedazos(paso) end)
			return
		end
		local t = todo.lista[todo.i]
		if not t then return end
		todo.i = todo.i + 1
		pcall(t[1], t[2])
		return true
	end
	N.PorPedazos(paso)
end
-- (para el banco)
Ex._Podar = podar
function Ex._OtraSesion() todo = nil end

if type(N.AlConectar) == "function" then
	N.AlConectar(function() N.Despues(20, Ex.AprenderTodo) end)
end
N.Evento("MAP_EXPLORATION_UPDATED", function()
	local Ds = M.Descubrir
	local zona = Ds and Ds.Zona and Ds.Zona()
	if zona then pcall(Ex.Aprender, zona) end
end)
