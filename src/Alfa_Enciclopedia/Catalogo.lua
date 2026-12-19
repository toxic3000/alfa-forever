-- Alfa - Enciclopedia: el catálogo de cada tipo, la búsqueda y los filtros
-- (toxic3000 / La Jauría). GPL-3.0.
--
-- Cada tipo (objetos, PNJ, misiones, zonas, raros) es una tabla de columnas
-- (una tabla por dato), armada una vez por sesión, por lotes, la primera vez
-- que se abre la enciclopedia, con los ids de los datos de Alfa (AlfaDatos).
-- 1.5.0: cada fila guarda:
--   id     el id (objeto, PNJ, misión, zona...)
--   k      su tipo (item, mount, npc, rare, treasure, quest, zone...)
--   nom    " nombre en tu idioma", plegado (sin acentos ni mayúsculas), el que da
--          el juego; vacío mientras no lo dice (Nombres.lua lo pide y lo pone)
--   q      calidad + 1 (0: no se sabe), +10 si ya no se consigue, +20 sin fuente
--   orden  las filas por nombre (lo que aún no tiene nombre, al final)
-- Los objetos suman, en segundo plano, sus facetas (tipo, subtipo, ranura, nivel
-- y profesión, del catálogo de Alfa) y los índices al revés (Indices.lua).
--
--   Cat.Pedir(tipo, fn(ok, motivo))     arma el catálogo la primera vez
--   Cat.Listo(tipo), Cat.Total(tipo), Cat.Col(tipo), Cat.Kind(c, i), Cat.Calidad(c, i)
--   Cat.Buscar(tipo, texto, filtro, salida) -> salida, pendiente
--   Cat.Contar(texto) -> { [tipo] = n }  cuántos encuentra cada tipo
--   Cat.Facetas(), Cat.Avance(nombre), Cat.Clase(i), Cat.Subtipo(i), Cat.Inv(i), Cat.Req(i)
--   Cat.OpcionesTipo(), Cat.OpcionesSubtipo(clase), Cat.OpcionesRanura()
-- Monturas y mascotas (Coleccion.lua) suman sus filas y columnas al armar
-- (TIPO.completar) y filtran con M.Col.Filtro.

local ADDON, M = ...
local L, K = M.L, M.K
local Cat = {}
M.Cat = Cat

local type, tonumber, tostring, ipairs, pairs, pcall = type, tonumber, tostring, ipairs, pairs, pcall
local floor, max, min, format = math.floor, math.max, math.min, string.format
local find, sub, match = string.find, string.sub, string.match
local sort = table.sort

local MONTURA, MASCOTA = 100, 101 -- tipos propios para lo que el juego no separa

local col = {}      -- tipo -> columnas
local estado = {}   -- tipo -> "armando" | "listo"
local esperan = {}  -- tipo -> { fn, ... }
local avance = {}   -- nombre -> fracción 0..1

function Cat.Avance(nombre) return avance[nombre] end
function Cat.Listo(tipo) return estado[tipo] == "listo" end
function Cat.Col(tipo) return col[tipo] end
function Cat.Total(tipo) local c = col[tipo] return c and c.n or 0 end

-- 1.5.0: plegar un texto para buscar (propio): minúsculas, sin acentos (también
-- en las mayúsculas acentuadas y en cirílico) y sin signos, con un espacio al
-- principio: " pano de lino". Así se busca igual con o sin acentos.
local ACENTOS = {}
do
	local grupos = {
		a = "àáâãäåÀÁÂÃÄÅ", c = "çÇ", e = "èéêëÈÉÊË", i = "ìíîïÌÍÎÏ", n = "ñÑ", o = "òóôõöøÒÓÔÕÖØ",
		u = "ùúûüÙÚÛÜ", y = "ýÿÝ",
	}
	for base, letras in pairs(grupos) do
		for ch in letras:gmatch("[\192-\223][\128-\191]") do ACENTOS[ch] = base end
	end
	ACENTOS["\195\159"] = "ss" -- ß
end
local function minusculaCirilica(a, b)
	local n = (a:byte() - 192) * 64 + (b:byte() - 128) -- (punto de código)
	if n >= 0x410 and n <= 0x42F then n = n + 32
	elseif n == 0x401 then n = 0x451 end
	return string.char(192 + floor(n / 64), 128 + n % 64)
end
local function fold(s)
	s = tostring(s or "")
	s = s:gsub("[\195][\128-\191]", ACENTOS)
	s = s:gsub("([\208])([\128-\191])", minusculaCirilica)
	s = (" " .. s):lower():gsub("[%p%c]", " "):gsub("%s+", " ")
	return s
end
Cat.Plegar = fold

-- El nombre que ya se sabe (sin preguntar nada al servidor).
local function localName(kind, id)
	local n = M.NombreSiSe(kind, id)
	return type(n) == "string" and n ~= "" and n or nil
end
Cat.NombreLocal = localName

-- El tipo (kind) de la fila i: cada fila guarda el suyo (c.k); las que suma
-- Coleccion.lua van por tramos (c.kinds = { desde, hasta, kind }).
local function kindDe(c, i)
	local k = c.k and c.k[i]
	if k then return k end
	local ks = c.kinds
	for x = 1, #ks do
		local t = ks[x]
		if i >= (t[1] or 1) and i <= t[2] then return t[3] end
	end
	return nil
end
Cat.Kind = kindDe

-- La calidad (0..7) o nil, y si ya no se consigue ("r") o no tiene fuente ("n").
function Cat.Calidad(c, i)
	local v = c.q[i] or 0
	local q = v % 10 - 1
	local e = floor(v / 10)
	-- 1.7.2 (29): «sin fuente» solo si tampoco se sabe de otra forma ni lo viste en el juego (Sabido.lua)
	if e == 2 and M.SabidoAparte(c.id[i]) then e = 0 end
	return q >= 0 and q or nil, e == 1 and "r" or e == 2 and "n" or nil
end

---------------------------------------------------------------------------
-- Armar un catálogo (1.5.0): los ids de AlfaDatos de cada tipo, por lotes; el
-- nombre de cada fila es el que el juego ya sabe (los demás llegan después:
-- Nombres.lua los pide de a pocos y los pone en su fila).
---------------------------------------------------------------------------
local POR_PASO = 400
local RAROS = { [2] = true, [4] = true }

local function AD() return rawget(_G, "AlfaDatos") end
local function info(id) local D = AD() local ok, r = pcall(D.Info, id) return ok and r or nil end
local function objeto(id) local D = AD() local ok, r = pcall(D.Objeto, id) return ok and r or nil end
local function sinFuente(id)
	local D = AD()
	if not D.FuentesDe then return false end
	local ok, f = pcall(D.FuentesDe, id)
	return ok and f == nil
end

-- Cada tipo: sus etapas { ids = fn -> lista, clase = fn(id) -> kind, calidad | nil }
local function etapaObjetos(grupo)
	local B = M.Base
	return { datos = "catalogo", ids = function() return B.IdsDe("catalogo") end, clase = function(id)
		if M.DePrueba(id) then return nil end -- 1.7.2 (28): los de prueba no son filas (Sabido.lua)
		-- 1.5.0 (basura): solo la calidad y el grupo de su línea (AD.Campos) y si tiene
		-- fuentes (AD.Tiene), sin armar su registro: eran dos tablas por objeto.
		local D = AD()
		if D.Campos and D.Tiene then
			local calidad, g = D.Campos("catalogo", id, 3, 13)
			if calidad == nil and g == nil and not D.Tiene("catalogo", id) then return nil end
			local kind = B.KIND_DE_GRUPO[D.GRUPO and D.GRUPO[g or 0]] or "item"
			if grupo and kind ~= grupo then return nil end
			return kind, (calidad or 1) + 1 + (D.Tiene("fuentes", id) and 0 or 20)
		end
		local o = objeto(id)
		if not o then return nil end
		local kind = B.KIND_DE_GRUPO[o.grupo] or "item"
		if grupo and kind ~= grupo then return nil end
		return kind, (o.calidad or -1) + 1 + (sinFuente(id) and 20 or 0)
	end }
end
local roles -- (lo que juntan los PNJ al armarse: rol -> { id })

---------------------------------------------------------------------------
-- 1.5.6 (R2): los catálogos grandes de una sola pasada por el texto del paquete
-- (AlfaDatos.Recorrer, línea por línea, sin buscar cada id) y con lo que ya viene
-- hecho en el paquete (las monturas y mascotas: AlfaDatos.Monturas/Mascotas).
-- Antes, cada objeto eran tres búsquedas (~300 ms el de objetos, ~130 ms el de
-- monturas y el de mascotas, que recorrían los 17 700 objetos) y cada PNJ armaba su
-- ficha (15 MB de basura). Una etapa { recorrer = fn(c, poner) -> true al terminar }
-- pone sus filas ella misma (poner(id, kind, q) -> fila) y corta con M.Sigue().
---------------------------------------------------------------------------
local function empacar(cls, sb, iv) return ((cls or -1) + 2) * 10000 + ((sb or -1) + 2) * 100 + (iv or 0) end
local VACIA = {}

-- Los objetos, con tipo, ranura, nivel y profesión de cada uno (lo que armaba la tarea
-- «facetas») y si tiene fuentes (los ids de «fuentes», en orden, a la par).
local function etapaObjetosEnUna()
	local B = M.Base
	local cursor, fu, j, fin
	local CAMPOS, v = { 1, 2, 3, 4, 5, 9, 10, 13 }, {}
	local function fila(c, poner, id, blq, a, hasta)
		if M.DePrueba(id) then return end -- 1.7.2 (28): ni en la lista, ni en la búsqueda, ni en las cuentas
		local D = AD()
		local cls, sb, calidad, iv, rq, of, rg, g
		if D.CamposEnLista then
			D.CamposEnLista(blq, a, hasta, CAMPOS, v)
			cls, sb, calidad, iv, rq, of, rg, g = v[1], v[2], v[3], v[4], v[5], v[6], v[7], v[8]
		else
			cls, sb, calidad, iv, rq, of, rg, g = D.CamposEn(blq, a, hasta, 1, 2, 3, 4, 5, 9, 10, 13)
		end
		while fu[j] and fu[j] < id do j = j + 1 end
		local kind = B.KIND_DE_GRUPO[D.GRUPO and D.GRUPO[g or 0]] or "item"
		local n = poner(id, kind, (calidad or 1) + 1 + (fu[j] == id and 0 or 20))
		cls, sb, iv, rq = cls or 0, sb or 0, iv or 0, rq or 0
		if kind == "mount" then cls, sb = MONTURA, 0
		elseif kind == "pet" then cls, sb = MASCOTA, 0 end
		c.f[n], c.req[n] = empacar(cls, sb, iv), rq
		if of and of > 0 then c.skill[n] = of * 1000 + (rg or 0) end
	end
	return { datos = "catalogo", recorrer = function(c, poner)
		local D = AD()
		if not (D and D.Recorrer and D.CamposEn) then return true end
		if not fu then
			if D.PrepararIds and not D.PrepararIds("fuentes", M.Sigue) then return false end
			fu, j = D.Ids and D.Ids("fuentes") or B.IdsDe("fuentes"), 1
			c.f, c.req, c.skill = {}, {}, {}
			fin = function(id, blq, a, hasta) fila(c, poner, id, blq, a, hasta) end
		end
		cursor = D.Recorrer("catalogo", fin, cursor, M.Sigue)
		-- (el avance por lo leído: contar los ids del catálogo sería otra pasada entera en un cuadro)
		if D.AvanceRecorrer then avance["cat:objeto"] = math.min(0.95, D.AvanceRecorrer("catalogo", cursor) * 0.9) end
		return cursor == nil
	end }
end

-- Las monturas o las mascotas: la lista hecha del paquete (unos cientos).
local function etapaGrupo(kind)
	-- (paquete: su lista sale de Alfa_Datos_Objetos, 1.7.8)
	return { paquete = true, ids = function()
		local D = AD()
		return (kind == "mount" and D.Monturas and D.Monturas()) or (kind == "pet" and D.Mascotas and D.Mascotas()) or {}
	end, clase = function(id)
		if M.DePrueba(id) then return nil end -- 1.7.2 (28)
		local D = AD()
		local calidad = D.Campos("catalogo", id, 3)
		return kind, (calidad or 1) + 1 + (D.Tiene("fuentes", id) and 0 or 20)
	end }
end

-- Los PNJ (y los raros) de una pasada por pnj_info: rango, banderas y entrenador, sin armar su ficha.
local ligera = { es = {}, entrenador = {} }
local function infoLigera(blq, a, hasta)
	local D = AD()
	local rango, f, tipo, clase = D.CamposEn(blq, a, hasta, 1, 4, 5, 6)
	f = f or 0
	ligera.rango, ligera.banderas = rango or 0, f
	for nombre, b in pairs(D.BANDERAS or VACIA) do ligera.es[nombre] = f > 0 and floor(f / b) % 2 == 1 end
	-- (RolesDe solo mira al entrenador si «entrena»)
	ligera.entrenador.tipo, ligera.entrenador.clase = tipo or 0, clase
	return ligera
end
local function rolesDeLigera(l) return M.Base.RolesDe(l) end
local function etapaPnj(soloRaros)
	local cursor, fin
	return { datos = "pnj_info", recorrer = function(c, poner)
		local D = AD()
		if not (D and D.Recorrer and D.CamposEn) then return true end
		fin = fin or function(id, blq, a, hasta)
			local l = infoLigera(blq, a, hasta)
			local raro = RAROS[l.rango]
			if soloRaros then
				if raro then poner(id, "rare", 0) end
				return
			end
			for _, rol in ipairs(rolesDeLigera(l)) do
				local t = roles[rol]
				if not t then t = {} roles[rol] = t end
				t[#t + 1] = id
			end
			if not raro then poner(id, "npc", 0) end
		end
		cursor = D.Recorrer("pnj_info", fin, cursor, M.Sigue)
		return cursor == nil
	end }
end
-- Los tesoros: los objetos del mundo de clase «cofre» (obj_info, campo 2 = 1) con lugar.
local function etapaTesoros()
	local cursor, fin
	return { datos = "obj_info", recorrer = function(c, poner)
		local D = AD()
		if not (D and D.Recorrer and D.CamposEn) then return true end
		fin = fin or function(id, blq, a, hasta)
			local _, clase = D.CamposEn(blq, a, hasta, 1, 2)
			if clase == 1 and D.Tiene("objetos_mundo", id) then poner(id, "treasure", 0) end
		end
		cursor = D.Recorrer("obj_info", fin, cursor, M.Sigue)
		return cursor == nil
	end }
end

local ETAPAS = {
	objeto = function() return { etapaObjetosEnUna(), { recorrer = function(c, poner) Cat.PonerVistos(c, poner) return true end } } end,
	montura = function() return { etapaGrupo("mount") } end,
	mascota = function() return { etapaGrupo("pet") } end,
	pnj = function()
		roles = {}
		return { etapaPnj(false) }
	end,
	mision = function() return { { datos = "misiones", ids = function() return M.Base.IdsDe("misiones") end, clase = function() return "quest", 0 end } } end,
	zona = function() return { { ids = function() return M.Base.Zonas() end, clase = function() return "zone", 0 end } } end,
	raro = function() return { etapaPnj(true), etapaTesoros() } end,
}
-- (las de antes, por si el paquete no trae AlfaDatos.Recorrer: un Alfa_Nucleo viejo)
local ETAPAS_ANTES = {
	objeto = function() return { etapaObjetos(nil) } end,
	montura = function() return { etapaObjetos("mount") } end,
	mascota = function() return { etapaObjetos("pet") } end,
	pnj = function()
		roles = {}
		return { { datos = "pnj", ids = function() return M.Base.IdsDe("pnj") end, clase = function(id)
			local r = info(id)
			for _, rol in ipairs(M.Base.RolesDe(r)) do
				local l = roles[rol]
				if not l then l = {} roles[rol] = l end
				l[#l + 1] = id
			end
			if r and RAROS[r.rango] then return nil end
			return "npc", 0
		end } }
	end,
	raro = function()
		return {
			{ datos = "pnj", ids = function() return M.Base.IdsDe("pnj") end, clase = function(id)
				local r = info(id)
				if r and RAROS[r.rango] then return "rare", 0 end
				return nil
			end },
			{ datos = "objetos_mundo", ids = function() return M.Base.IdsDe("objetos_mundo") end, clase = function(id)
				local D = AD()
				local ok, x = pcall(D.ObjetoMundoInfo, id)
				if ok and x and x.clase == "cofre" then return "treasure", 0 end
				return nil
			end },
		}
	end,
}
local function etapasDe(tipo)
	local D = AD()
	local nuevas = D and D.Recorrer and D.CamposEn and D.Monturas and true
	local f = (nuevas and ETAPAS[tipo]) or ETAPAS_ANTES[tipo] or ETAPAS[tipo]
	return f and f() or {}
end

local function terminar(tipo, ok, motivo)
	estado[tipo] = ok and "listo" or nil
	local lista = esperan[tipo] or {}
	esperan[tipo] = nil
	for _, fn in ipairs(lista) do K.Llamar(fn, ok, motivo) end
	if ok and M.alCatalogo then K.Llamar(M.alCatalogo, tipo) end
	if ok and M.Nombres then M.Nombres.Empezar(tipo) end
	-- 1.5.7 (H5): armado con la ventana cerrada («Buscar en todo Alfa»): también se suelta solo
	if ok and Cat.ProgramarSoltar and not (M.V and M.V.Visible and M.V.Visible()) then Cat.ProgramarSoltar() end
end

-- El orden de base: por nombre en tu idioma. Se ordenan cadenas (rápido, en C)
-- con el número de fila al final de cada una; lo que aún no tiene nombre, al final.
local function clave(c, i)
	local s = c.nom[i] or ""
	local corte = find(s, "\1", 2, true)
	if corte then s = sub(s, corte + 1) end
	if s == "" or s == " " then s = "\255" end
	return s .. "\0" .. format("%06d", i)
end
-- 1.5.0: las claves por partes (fin = { i, claves }); -> true al tenerlas todas.
local function clavesPorPartes(c, fin)
	local claves = fin.claves
	while fin.i < c.n do
		fin.i = fin.i + 1
		claves[fin.i] = clave(c, fin.i)
		if fin.i % 512 == 0 and not M.Sigue() then return fin.i >= c.n end
	end
	return true
end
local function ordenar(c, claves)
	if not claves or #claves ~= c.n then
		claves = {}
		for i = 1, c.n do claves[i] = clave(c, i) end
	end
	local porFila = {}
	for i = 1, #claves do porFila[i] = claves[i] end
	sort(claves)
	local orden = {}
	for p = 1, #claves do orden[p] = tonumber(sub(claves[p], -6)) end
	c.orden = orden
	c.claveDe = porFila
	c.desordenado, c.cambiadas = nil, nil
end
Cat.Ordenar = ordenar

---------------------------------------------------------------------------
-- 1.5.6 (R2): ordenar por partes, sin un solo cuadro largo. Antes, el orden final
-- del catálogo de objetos (17 700 claves en un table.sort) eran ~25 ms en un cuadro,
-- y cada vez que llegaban nombres (Nombres.lua, cada 30 s) se rehacían todas las claves
-- y se volvía a ordenar entero (22-25 ms). Ahora:
--   * el primer orden: tramos de TRAMO claves ordenados con table.sort y luego mezclados
--     de dos en dos, cortando con M.Sigue();
--   * al llegar nombres: solo las filas que cambiaron (c.cambiadas) se quitan, se ordenan
--     entre ellas y se mezclan con las demás (que siguen en orden), también por partes.
-- Cat.OrdenPorPartes(c, s) -> true al terminar (c.orden y c.claveDe listos); s es su estado.
-- Cat.Reordenar(tipo, fn) pide el reordenar de un catálogo (una tarea; fn al terminar).
---------------------------------------------------------------------------
local TRAMO = 1024
local function mezclarPorPartes(s, k, cmp)
	-- s.w: ancho de los tramos ya en orden; s.de -> s.a (dos tablas que se turnan)
	while s.w < #k do
		local de, a = s.de, s.a
		local n = #k
		while s.pos <= n do
			local medio, fin = math.min(s.pos + s.w - 1, n), math.min(s.pos + 2 * s.w - 1, n)
			local i, j, o = s.mi or s.pos, s.mj or (medio + 1), s.mo or s.pos
			local cuenta = 0
			while i <= medio or j <= fin do
				local x, y = de[i], de[j]
				if j > fin or (i <= medio and not cmp(y, x)) then a[o] = x i = i + 1
				else a[o] = y j = j + 1 end
				o = o + 1
				cuenta = cuenta + 1
				if cuenta % 512 == 0 and not M.Sigue() then s.mi, s.mj, s.mo = i, j, o return false end
			end
			s.mi, s.mj, s.mo = nil, nil, nil
			s.pos = s.pos + 2 * s.w
		end
		s.de, s.a = a, de
		s.w, s.pos = s.w * 2, 1
		for x = n + 1, #s.a do s.a[x] = nil end
	end
	return true
end
local function menor(a, b) return a < b end
local function ordenPorPartes(c, s)
	if not s.claves then s.claves, s.porFila, s.i = {}, {}, 0 end
	local k = s.claves
	-- 1) las claves (una por fila)
	while s.i < c.n do
		s.i = s.i + 1
		local v = clave(c, s.i)
		k[s.i], s.porFila[s.i] = v, v
		if s.i % 512 == 0 and not M.Sigue() then return false end
	end
	-- 2) tramos ordenados
	if not s.tramos then s.tramos = 0 end
	while s.tramos * TRAMO < #k do
		local a = s.tramos * TRAMO + 1
		local b = math.min(#k, a + TRAMO - 1)
		local tmp = {}
		for x = a, b do tmp[x - a + 1] = k[x] end
		sort(tmp)
		for x = a, b do k[x] = tmp[x - a + 1] end
		s.tramos = s.tramos + 1
		if not M.Sigue() then return false end
	end
	-- 3) mezclarlos
	if not s.w then s.w, s.pos, s.de, s.a = TRAMO, 1, k, {} end
	if not mezclarPorPartes(s, k, menor) then return false end
	-- 4) el orden de filas
	local ord = s.de
	s.orden = s.orden or {}
	s.p = s.p or 0
	while s.p < #ord do
		s.p = s.p + 1
		s.orden[s.p] = tonumber(sub(ord[s.p], -6))
		if s.p % 1024 == 0 and not M.Sigue() then return false end
	end
	c.orden, c.claveDe = s.orden, s.porFila
	c.desordenado, c.cambiadas = nil, nil
	return true
end
Cat.OrdenPorPartes = ordenPorPartes

-- Reordenar tras nombres nuevos: las filas cambiadas, aparte, y mezcladas con las demás.
local function reordenPorPartes(c, s)
	local claveDe = c.claveDe
	if not (claveDe and c.orden) then
		-- (sin claves guardadas: el orden entero, por partes)
		s.todo = s.todo or {}
		return ordenPorPartes(c, s.todo)
	end
	if not s.nuevas then
		-- (las filas que recibieron nombre desde el último orden; se toman ya, las que lleguen
		-- mientras tanto quedan para el siguiente)
		s.nuevas, s.esta = c.cambiadas or {}, {}
		c.cambiadas, c.desordenado = nil, nil
		s.i = 0
	end
	-- 1) sus claves nuevas
	while s.i < #s.nuevas do
		s.i = s.i + 1
		local f = s.nuevas[s.i]
		if not s.esta[f] then
			s.esta[f] = true
			claveDe[f] = clave(c, f)
		end
		if s.i % 512 == 0 and not M.Sigue() then return false end
	end
	-- 2) las demás, en el orden de antes
	if not s.resto then s.resto, s.r = {}, 0 end
	local ord = c.orden
	while s.r < #ord do
		s.r = s.r + 1
		local f = ord[s.r]
		if not s.esta[f] then s.resto[#s.resto + 1] = f end
		if s.r % 2048 == 0 and not M.Sigue() then return false end
	end
	-- 3) las cambiadas, en orden entre ellas (pocas: de una vez; muchas: por partes)
	if not s.cambiadas then
		local l = {}
		for f in pairs(s.esta) do l[#l + 1] = f end
		s.cambiadas = l
		s.porClave = function(a, b) return claveDe[a] < claveDe[b] end
		if #l <= TRAMO then sort(l, s.porClave) s.listas = true end
	end
	if not s.listas then
		local l = s.cambiadas
		if not s.m then
			s.m = { tramos = 0 }
		end
		local m = s.m
		while m.tramos * TRAMO < #l do
			local a = m.tramos * TRAMO + 1
			local b = math.min(#l, a + TRAMO - 1)
			local tmp = {}
			for x = a, b do tmp[x - a + 1] = l[x] end
			sort(tmp, s.porClave)
			for x = a, b do l[x] = tmp[x - a + 1] end
			m.tramos = m.tramos + 1
			if not M.Sigue() then return false end
		end
		if not m.w then m.w, m.pos, m.de, m.a = TRAMO, 1, l, {} end
		if not mezclarPorPartes(m, l, s.porClave) then return false end
		s.cambiadas, s.listas = m.de, true
	end
	-- 4) mezclar las dos listas en orden
	if not s.nuevo then s.nuevo, s.x, s.y = {}, 1, 1 end
	local a, b, out = s.resto, s.cambiadas, s.nuevo
	local cuenta = 0
	while s.x <= #a or s.y <= #b do
		local fa, fb = a[s.x], b[s.y]
		if fb == nil or (fa ~= nil and claveDe[fa] <= claveDe[fb]) then out[#out + 1] = fa s.x = s.x + 1
		else out[#out + 1] = fb s.y = s.y + 1 end
		cuenta = cuenta + 1
		if cuenta % 1024 == 0 and not M.Sigue() then return false end
	end
	c.orden = out
	if c.cambiadas then c.desordenado = true end
	return true
end

function Cat.Reordenar(tipo, fn)
	local c = col[tipo]
	if not (c and (c.desordenado or c.cambiadas)) then
		if fn then K.Llamar(fn, false) end
		return false
	end
	local s = {}
	M.Tarea("orden:" .. tipo, function() return reordenPorPartes(c, s) end, function(ok) if fn then K.Llamar(fn, ok) end end)
	return true
end
function Cat.Reordenando(tipo) return M.Corriendo("orden:" .. tipo) end

-- Pone el nombre (llegado del juego) en su fila. -> true, fila si cambió
function Cat.PonerNombre(tipo, kind, id, nombre)
	local c = col[tipo]
	local f = c and c.filaDe and c.filaDe[kind]
	local i = f and f[id]
	if not i or type(nombre) ~= "string" or nombre == "" then return false end
	local nuevo = fold(nombre)
	if c.nom[i] == nuevo then return false end
	c.nom[i] = nuevo
	c.desordenado = true
	-- 1.5.6 (R2): qué filas cambiaron (para reordenar solo esas)
	local l = c.cambiadas
	if not l then l = {} c.cambiadas = l end
	l[#l + 1] = i
	return true, i
end

-- ¿Hay que esperar a los índices de AlfaDatos? (los pide si faltan; se arman en sus cuadros)
function M.EsperaIndices()
	local D = AD()
	if not (D and D.PrepararIndices and D.IndicesListos) or D.IndicesListos() then return false end
	D.PrepararIndices()
	return D.LotesIndices and D.LotesIndices() and true or false
end

-- 1.7.8 (23): el paquete del catálogo de objetos (Alfa_Datos_Objetos, ~2,5 MB) se carga en su
-- propio cuadro, fuera de la cola. Antes se cargaba dentro de un paso del catálogo, encima de lo que
-- ese cuadro ya llevaba: el paso de fondo de 39,4 ms que midió el juego en Alfa_Enciclopedia (en el
-- banco, 10 de los 15 ms del paso más largo eran esa carga). Mientras, la tarea espera («espera»: no
-- gasta el cuadro); si la carga no se pudo, sigue como antes (y dice por qué).
local DEL_PAQUETE = { catalogo = true, fuentes = true, recetas = true, oficios = true, alreves_obj = true, listas_obj = true }
local carga = { pedida = false, fallo = false }
M.CargaAparte = carga -- (para el banco)
local function paqueteAparte(D, etapas)
	if carga.fallo or not (D and D.ObjetosListos and D.CargarObjetos) or D.ObjetosListos() then return nil end
	local usa = false
	for _, et in ipairs(etapas) do if DEL_PAQUETE[et.datos] or et.paquete then usa = true break end end
	if not usa then return nil end
	if not carga.pedida then
		carga.pedida = true
		M.N.Despues(0, function()
			carga.pedida = false
			if InCombatLockdown and InCombatLockdown() then return end -- (el fondo también para en la pelea)
			if not D.CargarObjetos() and not D.ObjetosListos() then carga.fallo = true end
			M.Reanudar()
		end)
	end
	return "espera"
end

-- 1.7.9: lo de Forever que cayó en tus bandas (AlfaMazmorras.ObjetosVistos) y que el catálogo no trae: su fila, con
-- lo que el juego dice de él (tipo, ranura y nivel). -> cuántas puso
function Cat.PonerVistos(c, poner)
	local Maz = rawget(_G, "AlfaMazmorras")
	local vistos = type(Maz) == "table" and Maz.ObjetosVistos and Maz.ObjetosVistos() or {}
	-- 1.8.1 (punto 9): y lo que una misión de Forever te dio o te enseñó (N.Aprende): se busca con el nombre del juego
	local Ap = M.N.Aprende
	local deMisiones = Ap and Ap.ObjetosDeMisiones and Ap.ObjetosDeMisiones() or {}
	if next(deMisiones) then
		local todos = {}
		for id, q in pairs(vistos) do todos[id] = q end
		for id in pairs(deMisiones) do if todos[id] == nil then todos[id] = 1 end end
		vistos = todos
	end
	if not c.f then c.f, c.req, c.skill = {}, {}, {} end
	local puestos = 0
	for id, q in pairs(vistos) do
		local esta = false
		for _, t in pairs(c.filaDe) do if t[id] then esta = true end end
		if not esta and not M.DePrueba(id) then
			local r = M.Base.DelJuego(id)
			if r then
				local n = poner(id, "item", (r.calidad or q) + 1)
				c.f[n], c.req[n] = Cat.Empacar(r.clase, r.subclase, r.inv), r.req
				puestos = puestos + 1
			end
		end
	end
	return puestos
end

local RECORRER = {} -- (marca: la etapa pone sus filas ella misma)
-- Una fila nueva en un catálogo -> su número
local function ponerEn(c, id, kind, q)
	local n = c.n + 1
	c.n = n
	c.id[n], c.k[n], c.q[n] = id, kind, q or 0
	local f = c.filaDe[kind]
	if not f then f = {} c.filaDe[kind] = f end
	f[id] = n
	local nombre = localName(kind, id)
	-- (un objeto del mundo sin nombre se busca por lo que es: «cofre», «hierba»)
	if not nombre and (kind == "object" or kind == "treasure") then nombre = M.NombreProvisional(kind, id) end
	if nombre then
		c.nom[n] = fold(nombre)
	else
		c.nom[n] = ""
		-- 1.5.6: las que esperan su nombre del juego (Nombres.lua ya no recorre todo el catálogo)
		c.sinNombre[#c.sinNombre + 1] = n
	end
	return n
end

-- 1.7.9: lo visto que falta en el catálogo ya armado (cayó con la ventana abierta). -> cuántas filas puso
function Cat.SumarObjetos()
	local c = col.objeto
	if not c then return 0 end
	return Cat.PonerVistos(c, function(id, kind, q)
		local n = ponerEn(c, id, kind, q)
		-- (en su lugar del orden, sin reordenar las demás; si se están reordenando ahora, entra en el siguiente)
		local de, ord = c.claveDe, c.orden
		if de and ord and not M.Corriendo("orden:objeto") then
			de[n] = clave(c, n)
			local a, b = 1, #ord + 1
			while a < b do
				local m = floor((a + b) / 2)
				if de[ord[m]] < de[n] then a = m + 1 else b = m end
			end
			table.insert(ord, a, n)
			return n
		end
		local l = c.cambiadas
		if not l then l = {} c.cambiadas = l end
		l[#l + 1] = n
		c.desordenado = true
		return n
	end)
end

local function armar(tipo)
	local B = M.DatosListos()
	local t = M.TIPO[tipo]
	local c = { n = 0, id = {}, nom = {}, q = {}, kinds = {}, k = {}, filaDe = {}, sinNombre = {} }
	local etapas = etapasDe(tipo)
	local e, lista, i = 0, nil, 0
	local fin -- (al terminar las etapas: las claves del orden, por partes)
	avance["cat:" .. tipo] = 0
	-- Una fila nueva -> su número
	local function poner(id, kind, q) return ponerEn(c, id, kind, q) end
	return function()
		if not B then return true end
		-- 1.5.0 (rendimiento): los índices de AlfaDatos se arman en sus cuadros; si
		-- se piden antes, se terminan de una vez (100+ ms): quien los usa (los que se
		-- completan con sus registros: monturas y mascotas) los espera. Los objetos
		-- no: su lista sale antes. (1.5.6: vienen hechos en el paquete: no se espera.)
		local D = AD()
		if t.completar and M.EsperaIndices() then return "espera" end
		local aparte = paqueteAparte(D, etapas)
		if aparte then return aparte end
		local hechas = 0
		while hechas < POR_PASO do
			if not lista then
				local sig = etapas[e + 1]
				-- (los ids del tipo, leídos por partes: el catálogo de objetos son ~2 MB)
				if sig and sig.datos and not sig.recorrer and D and D.PrepararIds and not D.PrepararIds(sig.datos, M.Sigue) then return false end
				if not etapas[e + 1] and not etapas[e] then
					-- (sigue ordenando por partes: ver abajo)
				else
					e = e + 1
				end
				if not etapas[e] then
					if not fin then
						fin = {}
						if tipo == "pnj" and roles then B.PonerRoles(roles) roles = nil end
					end
					-- Un tipo puede sumar filas propias y sus datos (Coleccion.lua); por
					-- partes: devuelve false mientras le falte (1.5.0).
					if t.completar and not fin.completo then
						if t.completar(c, B) == false then return false end
						fin.completo = true
						return false
					end
					-- 1.5.6 (R2): el orden, por partes (antes, el table.sort final de las
					-- 17 700 claves en un solo cuadro: ~25 ms)
					if not ordenPorPartes(c, fin) then return false end
					col[tipo] = c
					avance["cat:" .. tipo] = 1
					return true
				end
				if etapas[e].recorrer then lista = RECORRER else lista, i = etapas[e].ids() or {}, 0 end
			end
			if lista == RECORRER then
				-- (la etapa pone sus filas y corta sola con M.Sigue())
				if not etapas[e].recorrer(c, poner) then break end
				lista = nil
			else
				i = i + 1
				local id = lista[i]
				if id == nil then
					lista = nil
				else
					local kind, q = etapas[e].clase(id)
					if kind then poner(id, kind, q) end
				end
			end
			hechas = hechas + 1
			-- (1.5.0: corta al acabarse el cuadro, no a las 400 filas)
			if hechas % 32 == 0 and not M.Sigue() then break end
		end
		if lista ~= RECORRER then
			avance["cat:" .. tipo] = lista and #lista > 0 and (e - 1 + i / #lista) / max(1, #etapas) or avance["cat:" .. tipo]
		end
		return false
	end
end

-- 1.5.7 (H5): cuándo se usó por última vez (Cat.Soltar, al final del archivo).
local usado, vecesSoltado = 0, 0
local function ahora() return GetTime and GetTime() or 0 end

-- Pide el catálogo de un tipo: fn(ok, motivo) cuando esté (enseguida si ya está).
function Cat.Pedir(tipo, fn)
	usado = ahora()
	if estado[tipo] == "listo" then return K.Llamar(fn, true) end
	local C, motivo = M.Datos()
	if not C then return K.Llamar(fn, false, motivo) end
	esperan[tipo] = esperan[tipo] or {}
	if fn then esperan[tipo][#esperan[tipo] + 1] = fn end
	if estado[tipo] == "armando" then return end
	estado[tipo] = "armando"
	M.Tarea("cat:" .. tipo, armar(tipo), function(ok) terminar(tipo, ok) end)
end

-- La fila de un id en un catálogo (búsqueda lineal: solo al abrir algo).
function Cat.FilaDe(tipo, kind, id)
	local c = col[tipo]
	if not c then return nil end
	for i = 1, c.n do
		if c.id[i] == id and (not kind or kindDe(c, i) == kind) then return i end
	end
	return nil
end

---------------------------------------------------------------------------
-- Facetas de los objetos (en segundo plano)
--   f:   (tipo + 2) * 10000 + (subtipo + 2) * 100 + tipo de inventario
--   req: nivel requerido (false hasta saberlo)
--   skill (disperso): profesión * 1000 + rango que pide
---------------------------------------------------------------------------
local EQUIPO = {
	INVTYPE_HEAD = 1, INVTYPE_NECK = 2, INVTYPE_SHOULDER = 3, INVTYPE_BODY = 4, INVTYPE_CHEST = 5, INVTYPE_WAIST = 6,
	INVTYPE_LEGS = 7, INVTYPE_FEET = 8, INVTYPE_WRIST = 9, INVTYPE_HAND = 10, INVTYPE_FINGER = 11, INVTYPE_TRINKET = 12,
	INVTYPE_WEAPON = 13, INVTYPE_SHIELD = 14, INVTYPE_RANGED = 15, INVTYPE_CLOAK = 16, INVTYPE_2HWEAPON = 17,
	INVTYPE_BAG = 18, INVTYPE_TABARD = 19, INVTYPE_ROBE = 20, INVTYPE_WEAPONMAINHAND = 21, INVTYPE_WEAPONOFFHAND = 22,
	INVTYPE_HOLDABLE = 23, INVTYPE_AMMO = 24, INVTYPE_THROWN = 25, INVTYPE_RANGEDRIGHT = 26, INVTYPE_QUIVER = 27, INVTYPE_RELIC = 28,
}
Cat.EQUIPO = EQUIPO

local facetas = { lista = false, nivel = false } -- lista: tipo y ranura; nivel: nivel y profesión
function Cat.Facetas() return facetas end

-- 1.5.0: del catálogo de objetos de Alfa (AlfaDatos.Objeto: clase, subclase,
-- ranura y nivel, sin pedir nada al servidor); si no está, lo que dice el cliente.
local function instantaneo(id)
	local f = C_Item and C_Item.GetItemInfoInstant
	if type(f) ~= "function" then return nil end
	local ok, rid, _, _, loc, _, c, s = pcall(f, id)
	if not (ok and rid) then return nil end
	return c, s, EQUIPO[loc] or 0
end
Cat.Instantaneo = instantaneo

-- Un objeto suelto (su ficha): tipo, subtipo, ranura y lo que dice el catálogo
-- (niveles, clases, estadísticas: el registro de Datos.lua).
function Cat.DatosRapidos(id, kind)
	local o = M.Base.ObjetoRapido(id)
	local cls, sb, iv, rq, il, allow
	if o then
		cls, sb, iv, rq, il, allow = o.clase, o.subclase, o.inv, o.req, o.ilvl, o.clases
	else
		cls, sb, iv = instantaneo(id)
	end
	if kind == "mount" then cls, sb = MONTURA, 0
	elseif kind == "pet" then cls, sb = MASCOTA, 0
	elseif kind == "recipe" and not cls then cls = 9 end
	return cls, sb, iv, rq, il, allow, o and M.Base.Item(id) or nil
end

local function empacar(cls, sb, iv) return ((cls or -1) + 2) * 10000 + ((sb or -1) + 2) * 100 + (iv or 0) end
Cat.Empacar = empacar
function Cat.Clase(i) local c = col.objeto local f = c and c.f and c.f[i] return f and floor(f / 10000) - 2 or -1 end
function Cat.Subtipo(i) local c = col.objeto local f = c and c.f and c.f[i] return f and floor(f / 100) % 100 - 2 or -1 end
function Cat.Inv(i) local c = col.objeto local f = c and c.f and c.f[i] return f and f % 100 or 0 end
function Cat.Req(i) local c = col.objeto return c and c.req and c.req[i] or nil end

-- Tipo, ranura, nivel y profesión de cada fila, del catálogo (rápido: un número por fila).
local function pasoFacetas()
	local c = col.objeto
	local i = 0
	c.f, c.req, c.skill = {}, {}, {}
	avance.facetas = 0
	return function()
		local hasta = min(c.n, i + 1500)
		for j = i + 1, hasta do
			if j - i > 1 and j % 64 == 0 and not M.Sigue() then hasta = j - 1 break end
			local id, kind = c.id[j], kindDe(c, j)
			-- 1.5.0 (basura): los seis números de su línea, sin armar su registro
			local D = AD()
			local o, cls, sb, iv, rq
			if D and D.Campos and D.Tiene and D.Tiene("catalogo", id) then
				local of, rg
				cls, sb, iv, rq, of, rg = D.Campos("catalogo", id, 1, 2, 4, 5, 9, 10)
				cls, sb, iv, rq = cls or 0, sb or 0, iv or 0, rq or 0
				if of and of > 0 then c.skill[j] = of * 1000 + (rg or 0) end
			else
				o = M.Base.ObjetoRapido(id)
			end
			if cls then
				-- (ya está)
			elseif o then
				cls, sb, iv, rq = o.clase, o.subclase, o.inv, o.req or 0
				if o.oficio and o.oficio > 0 then c.skill[j] = o.oficio * 1000 + (o.rango or 0) end
			else
				cls, sb, iv = instantaneo(id)
				rq = 0
			end
			if kind == "mount" then cls, sb = MONTURA, 0
			elseif kind == "pet" then cls, sb = MASCOTA, 0
			elseif kind == "recipe" and not cls then cls = 9 end
			c.f[j] = empacar(cls, sb, iv)
			c.req[j] = rq
		end
		i = hasta
		avance.facetas = c.n > 0 and i / c.n or 1
		return i >= c.n
	end
end

-- Los registros de cada objeto (sus fuentes): arma los índices inversos de
-- Indices.lua (quién lo vende, qué suelta cada quien, qué contiene).
local function pasoRegistros()
	local c = col.objeto
	local B = M.DatosListos()
	local i = 0
	avance.registros = 0
	local I = M.Indices
	if I and I.Empezar then I.Empezar() end
	return function()
		if not B then return true end
		if M.EsperaIndices() then return "espera" end
		local hasta = min(c.n, i + 120)
		for j = i + 1, hasta do
			if j - i > 1 and j % 8 == 0 and not M.Sigue() then hasta = j - 1 break end
			local id = c.id[j]
			local D = AD()
			if I and I.ObjetoFuentes and D and D.Campos and D.FuentesDe then
				-- 1.5.0 (basura): de las fuentes tal cual, sin armar el registro entero
				local g, hechizo = D.Campos("catalogo", id, 13, 14)
				local f = D.FuentesDe(id)
				if not f and D.Fuentes then f = D.Fuentes(id) end
				I.ObjetoFuentes(id, f, D.GRUPO and D.GRUPO[g or 0] == "recipe" and (hechizo or 0) > 0 and hechizo or nil)
			else
				local rec = B.Item(id)
				if rec and I and I.Objeto then I.Objeto(rec) end
			end
		end
		i = hasta
		avance.registros = c.n > 0 and i / c.n or 1
		if i >= c.n then
			if I and I.TerminarPaso and not I.TerminarPaso(M.Sigue) then return false end
			if I and I.Terminar then I.Terminar() end
			return true
		end
		return false
	end
end

-- Facetas: tipo y ranura enseguida, nivel y profesión después.
function Cat.PrepararFacetas()
	if facetas.pedidas then return end
	facetas.pedidas = true
	Cat.Pedir("objeto", function(ok)
		if not ok then facetas.pedidas = nil return end
		-- 1.5.6 (R2): el catálogo ya trae tipo, ranura, nivel y profesión de cada fila (una sola
		-- pasada: etapaObjetosEnUna) y los índices al revés vienen hechos en el paquete
		-- (Indices.lua: I.UsarHechos): nada más que armar.
		local c = col.objeto
		local I = M.Indices
		if c and c.f and c.req and I and I.UsarHechos and I.UsarHechos() then
			facetas.lista, facetas.nivel = true, true
			if M.alFacetas then K.Llamar(M.alFacetas, "lista") K.Llamar(M.alFacetas, "nivel") end
			return
		end
		-- 1.3.9 (20): al frente de la cola: tipo y ranura listos en cuanto están los objetos.
		M.Tarea("facetas", pasoFacetas(), function(bien)
			facetas.lista = bien
			if M.alFacetas then K.Llamar(M.alFacetas, "lista") end
			M.Tarea("registros", pasoRegistros(), function(bien2)
				facetas.nivel = bien2
				if M.alFacetas then K.Llamar(M.alFacetas, "nivel") end
			end)
		end, true)
	end)
end

---------------------------------------------------------------------------
-- Nombres de tipos, subtipos y ranuras
---------------------------------------------------------------------------
local NOMBRE_TIPO = {
	[0] = L["Consumibles"], [1] = L["Bolsas"], [2] = L["Armas"], [4] = L["Armaduras"], [5] = L["Componentes"],
	[6] = L["Proyectiles"], [7] = L["Materiales"], [9] = L["Recetas"], [11] = L["Carcajs"], [12] = L["De misión"],
	[13] = L["Llaves"], [15] = L["Varios"], [MONTURA] = L["Monturas"], [MASCOTA] = L["Mascotas"],
}

function Cat.NombreTipo(c)
	if NOMBRE_TIPO[c] then return NOMBRE_TIPO[c] end
	local f = C_Item and C_Item.GetItemClassInfo
	if type(f) == "function" and type(c) == "number" and c >= 0 then
		local ok, s = pcall(f, c)
		if ok and type(s) == "string" and s ~= "" then return s end
	end
	return L["Otros"]
end

local SUBTIPO = {
	[2] = { [0] = L["Hacha de una mano"], [1] = L["Hacha de dos manos"], [2] = L["Arco"], [3] = L["Arma de fuego"],
		[4] = L["Maza de una mano"], [5] = L["Maza de dos manos"], [6] = L["Arma de asta"], [7] = L["Espada de una mano"],
		[8] = L["Espada de dos manos"], [10] = L["Bastón"], [13] = L["Arma de puño"], [14] = L["Herramienta"],
		[15] = L["Daga"], [16] = L["Arrojadiza"], [18] = L["Ballesta"], [19] = L["Varita"], [20] = L["Caña de pescar"] },
	[4] = { [0] = L["Misceláneo"], [1] = L["Tela"], [2] = L["Cuero"], [3] = L["Malla"], [4] = L["Placas"],
		[6] = L["Escudo"], [7] = L["Tratado"], [8] = L["Ídolo"], [9] = L["Tótem"] },
	[9] = { [0] = L["Libro"], [1] = L["Peletería"], [2] = L["Sastrería"], [3] = L["Ingeniería"], [4] = L["Herrería"],
		[5] = L["Cocina"], [6] = L["Alquimia"], [7] = L["Primeros auxilios"], [8] = L["Encantamiento"], [9] = L["Pesca"] },
	[6] = { [2] = L["Flechas"], [3] = L["Balas"] },
	[1] = { [0] = L["Bolsa"], [1] = L["Bolsa de almas"], [2] = L["Bolsa de hierbas"], [3] = L["Bolsa de encantamiento"], [4] = L["Bolsa de ingeniería"] },
	[11] = { [2] = L["Carcaj"], [3] = L["Bolsa de munición"] },
}

function Cat.NombreSubtipo(c, s)
	local t = SUBTIPO[c]
	if t and t[s] then return t[s] end
	local f = C_Item and C_Item.GetItemSubClassInfo
	if type(f) == "function" and type(c) == "number" and type(s) == "number" and c >= 0 and s >= 0 then
		local ok, n = pcall(f, c, s)
		if ok and type(n) == "string" and n ~= "" then return n end
	end
	return nil
end

-- Las ranuras del filtro (cada una junta las del juego que se usan igual).
Cat.RANURAS = {
	{ clave = "cabeza", texto = L["Cabeza"], inv = { 1 } }, { clave = "cuello", texto = L["Cuello"], inv = { 2 } },
	{ clave = "hombros", texto = L["Hombros"], inv = { 3 } }, { clave = "espalda", texto = L["Espalda"], inv = { 16 } },
	{ clave = "pecho", texto = L["Pecho"], inv = { 5, 20 } }, { clave = "camisa", texto = L["Camisa"], inv = { 4 } },
	{ clave = "tabardo", texto = L["Tabardo"], inv = { 19 } }, { clave = "munecas", texto = L["Muñecas"], inv = { 9 } },
	{ clave = "manos", texto = L["Manos"], inv = { 10 } }, { clave = "cintura", texto = L["Cintura"], inv = { 6 } },
	{ clave = "piernas", texto = L["Piernas"], inv = { 7 } }, { clave = "pies", texto = L["Pies"], inv = { 8 } },
	{ clave = "dedo", texto = L["Dedo"], inv = { 11 } }, { clave = "abalorio", texto = L["Abalorio"], inv = { 12 } },
	{ clave = "unamano", texto = L["Una mano"], inv = { 13 } }, { clave = "dosmanos", texto = L["Dos manos"], inv = { 17 } },
	{ clave = "principal", texto = L["Mano derecha"], inv = { 21 } }, { clave = "secundaria", texto = L["Mano izquierda"], inv = { 22, 14, 23 } },
	{ clave = "distancia", texto = L["A distancia"], inv = { 15, 25, 26 } }, { clave = "reliquia", texto = L["Reliquia"], inv = { 28 } },
	{ clave = "bolsa", texto = L["Bolsa"], inv = { 18, 27 } }, { clave = "municion", texto = L["Munición"], inv = { 24 } },
}
local RANURA_DE = {}
for _, r in ipairs(Cat.RANURAS) do for _, v in ipairs(r.inv) do RANURA_DE[v] = r end end

function Cat.NombreRanura(inv)
	local r = RANURA_DE[inv]
	return r and r.texto or nil
end

---------------------------------------------------------------------------
-- Las opciones de los filtros (solo lo que hay en el catálogo)
---------------------------------------------------------------------------
-- 1.8.4 (7): las listas de los filtros recorrían los ~17 700 objetos en cada pregunta (tipo, subtipo y ranura, y otra vez
-- al elegir un tipo o al volver a «Objetos»): ~20 ms en el banco, 8 de ellos en el cuadro de cambiar de tipo. Solo
-- cambian si cambia el catálogo (otra tabla, o más filas): se arman una vez por catálogo.
local opciones = setmetatable({}, { __mode = "k" }) -- el catálogo (col.objeto) -> { n, tipo, ranura, sub = { [clase] = lista | false } }
local function opcionesDe(c)
	local o = opciones[c]
	if not o or o.n ~= c.n then o = { n = c.n, sub = {} } opciones[c] = o end
	return o
end

function Cat.OpcionesTipo()
	local c = col.objeto
	local out = { { valor = false, texto = L["Todo tipo"] } }
	if not (c and facetas.lista) then return out end
	local mem = opcionesDe(c)
	if mem.tipo then return mem.tipo end
	local cuenta = {}
	for i = 1, c.n do local v = floor(c.f[i] / 10000) - 2 cuenta[v] = (cuenta[v] or 0) + 1 end
	local lista = {}
	for v, n in pairs(cuenta) do if v >= 0 then lista[#lista + 1] = { valor = v, texto = Cat.NombreTipo(v), cuenta = n } end end
	sort(lista, function(a, b) return a.texto < b.texto end)
	for _, o in ipairs(lista) do out[#out + 1] = o end
	mem.tipo = out
	return out
end

function Cat.OpcionesSubtipo(clase)
	local c = col.objeto
	local out = { { valor = false, texto = L["Todo subtipo"] } }
	if not (c and facetas.lista and clase) then return nil end
	local mem = opcionesDe(c)
	local hecha = mem.sub[clase]
	if hecha ~= nil then return hecha or nil end
	local cuenta = {}
	for i = 1, c.n do
		local f = c.f[i]
		if floor(f / 10000) - 2 == clase then local s = floor(f / 100) % 100 - 2 cuenta[s] = (cuenta[s] or 0) + 1 end
	end
	local lista = {}
	for s, n in pairs(cuenta) do
		local nombre = s >= 0 and Cat.NombreSubtipo(clase, s)
		if nombre then lista[#lista + 1] = { valor = s, texto = nombre, cuenta = n } end
	end
	sort(lista, function(a, b) return a.texto < b.texto end)
	if #lista < 2 then mem.sub[clase] = false return nil end -- un solo subtipo: el filtro no sirve
	for _, o in ipairs(lista) do out[#out + 1] = o end
	mem.sub[clase] = out
	return out
end

function Cat.OpcionesRanura()
	local c = col.objeto
	local out = { { valor = false, texto = L["Toda ranura"] } }
	if not (c and facetas.lista) then return out end
	local mem = opcionesDe(c)
	if mem.ranura then return mem.ranura end
	local hay = {}
	for i = 1, c.n do local r = RANURA_DE[c.f[i] % 100] if r then hay[r.clave] = true end end
	for _, r in ipairs(Cat.RANURAS) do if hay[r.clave] then out[#out + 1] = { valor = r.clave, texto = r.texto } end end
	mem.ranura = out
	return out
end

Cat.NIVELES = {
	{ valor = false, texto = L["Todo nivel"] },
	{ valor = "hasta", texto = L["Hasta mi nivel"] },
	{ valor = "mio", texto = L["Para mi nivel (±3)"] },
	{ valor = "1-10", texto = "1–10", lo = 1, hi = 10 }, { valor = "11-20", texto = "11–20", lo = 11, hi = 20 },
	{ valor = "21-30", texto = "21–30", lo = 21, hi = 30 }, { valor = "31-40", texto = "31–40", lo = 31, hi = 40 },
	{ valor = "41-50", texto = "41–50", lo = 41, hi = 50 }, { valor = "51-60", texto = "51–60", lo = 51, hi = 60 },
}

-- (1.7.1: y «de aquí para arriba», que es como se busca equipo: "2+", "3+")
function Cat.OpcionesCalidad()
	local out = { { valor = false, texto = L["Toda calidad"] } }
	for q = 0, 5 do out[#out + 1] = { valor = q, texto = M.NombreCalidad(q) or tostring(q) } end
	for q = 2, 3 do out[#out + 1] = { valor = q .. "+", texto = format(L["%s o mejor"], M.NombreCalidad(q) or tostring(q)) } end
	return out
end
local function calidadMinima(v) return type(v) == "string" and tonumber(v:match("^(%d)%+$")) or nil end

-- 1.7.1: qué tan seguido cae, como mínimo, y en qué orden salen (Cat.Buscar).
Cat.MINIMOS = { { valor = false, texto = L["Toda probabilidad"] } }
for _, p in ipairs({ 1, 5, 10, 25, 50 }) do Cat.MINIMOS[#Cat.MINIMOS + 1] = { valor = p, texto = format(L["Cae %d %% o más"], p) } end
Cat.ORDENES = {
	{ valor = false, texto = L["Por nombre"] },
	{ valor = "probable", texto = L["Más probable primero"] },
	{ valor = "deja", texto = L["Lo que más deja primero"] },
}

local function rangoNivel(clave)
	if not clave then return nil end
	local nivel = M.MiNivel()
	if clave == "mio" then return max(1, nivel - 3), nivel + 3 end
	if clave == "hasta" then return 0, nivel end
	for _, n in ipairs(Cat.NIVELES) do
		if n.valor == clave then return n.lo, n.hi end
	end
	return nil
end
Cat.RangoNivel = rangoNivel

---------------------------------------------------------------------------
-- ¿Lo puede usar tu personaje? Clase y competencia (el motor de equipo),
-- nivel y profesión. Se guarda por sesión y se olvida al subir de nivel o
-- aprender algo.
---------------------------------------------------------------------------
local usable = {}
local info = {}
local habilidades = {}

local function rango(linea)
	local r = habilidades[linea]
	if r == nil then
		r = AlfaNucleo.Cliente.RangoOficio(linea) or false
		habilidades[linea] = r
	end
	return r
end

local function puedeUsar(c, i)
	local u = usable[i]
	if u ~= nil then return u end
	u = true
	local nivel = M.MiNivel()
	local f = c.f[i]
	local cls, sb, iv = floor(f / 10000) - 2, floor(f / 100) % 100 - 2, f % 100
	local req = c.req[i] or 0
	if req > nivel then u = false end
	local sk = c.skill and c.skill[i]
	if u and sk then
		local r = rango(floor(sk / 1000))
		if not r or r < sk % 1000 then u = false end
	end
	if u and (cls == 2 or cls == 4) and iv > 0 then
		local E = AlfaNucleo.Equipo
		if E and E.Usable then
			info.class, info.subclass, info.inv, info.req, info.allow = cls, sb, iv, req, 0
			local ok, puede, motivo, desde = pcall(E.Usable, info)
			if ok then
				-- Las cañas de pescar y las herramientas sirven a cualquiera; un
				-- arma que tu clase puede entrenar cuenta como usable.
				local herramienta = cls == 2 and (sb == 20 or sb == 14)
				if not puede and not herramienta and motivo ~= "skill" then u = false end
				if u and type(desde) == "number" and desde > nivel then u = false end
			end
		end
	end
	usable[i] = u
	return u
end
Cat.PuedeUsar = function(i) local c = col.objeto return c and c.f and c.req and puedeUsar(c, i) end

local function olvidar() usable, habilidades = {}, {} end
AlfaNucleo.Evento("PLAYER_LEVEL_UP", olvidar)
AlfaNucleo.Evento("SKILL_LINES_CHANGED", olvidar)

---------------------------------------------------------------------------
-- Buscar. Cada fila tiene un solo texto, " inglés" o " inglés\1 tu idioma":
-- un find por palabra la prueba en los dos idiomas.
---------------------------------------------------------------------------
local ID_EXACTO, EXACTO, PREFIJO, PALABRA, DENTRO, PALABRAS = 6, 5, 4, 3, 2, 1

local function preparar(texto)
	if type(texto) ~= "string" then return nil end
	local s = texto:gsub("^%s+", ""):gsub("%s+$", "")
	if s == "" then return nil end
	local id = tonumber(s:match("^#?(%d+)$"))
	local q = fold(s)
	if q == "" or q == " " then return id and { id = id } or nil end
	local cuerpo = sub(q, 2)
	local palabras
	if find(cuerpo, " ", 1, true) then
		palabras = {}
		for w in cuerpo:gmatch("%S+") do palabras[#palabras + 1] = w end
	end
	return { q = q, cuerpo = cuerpo, corto = #cuerpo < 2, palabras = palabras, id = id,
		qLo = "\1" .. q, preLo = "\1 " .. cuerpo, largo = #q }
end
Cat.Preparar = preparar

-- El nivel de coincidencia de la fila i (0: no coincide).
local function coincide(c, i, p)
	if p.id and c.id[i] == p.id then return ID_EXACTO end
	local q = p.q
	if not q then return 0 end
	local s = c.nom[i]
	local corte = find(s, "\1", 2, true)
	-- Exacto: el nombre en inglés o en tu idioma, entero.
	if s == q or (corte and ((corte - 1 == p.largo and find(s, q, 1, true) == 1) or (#s - corte == p.largo and find(s, p.qLo, corte, true) == corte))) then
		return EXACTO
	end
	local pos = find(s, p.cuerpo, 2, true)
	if pos == 2 or (corte and find(s, p.preLo, corte, true) == corte) then return PREFIJO end
	if p.corto then
		return find(s, q, 1, true) and PALABRA or 0
	end
	if pos then
		return find(s, q, 1, true) and PALABRA or DENTRO
	end
	local ws = p.palabras
	if ws then
		for k = 1, #ws do
			if not find(s, ws[k], 2, true) then return 0 end
		end
		return PALABRAS
	end
	return 0
end

-- 1.7.2 (30): ¿la fila i va con lo buscado (p = Cat.Preparar)? Para un nombre recién llegado.
function Cat.VaCon(tipo, i, p)
	local c = col[tipo]
	return c ~= nil and coincide(c, i, p) > 0
end

-- 1.7.9 (50): buscar y contar por partes. En el juego, buscar y contar todo el catálogo en un cuadro eran tirones
-- de 35-74 ms (al escribir y al terminar una tarea de fondo). Un trabajo (Cat.Busqueda, Cat.Cuenta) avanza con
-- :Seguir(hasta) hasta acabar o hasta que debugprofilestop() llega a `hasta` (ms); sin `hasta`, de un jalón (como
-- antes). Mira el reloj cada CADA filas.
Cat.CADA = 256
local function relojMs()
	local f = debugprofilestop
	if type(f) ~= "function" then return nil end
	local ok, t = pcall(f)
	return ok and type(t) == "number" and t or nil
end
Cat.Reloj = relojMs
local function seAcabo(hasta)
	if not hasta then return false end
	local t = relojMs()
	return t ~= nil and t >= hasta
end

-- Cuántos encuentra cada tipo listo con este texto (para las cuentas de los
-- segmentos). Sin texto, nil.
--   Cat.Cuenta(texto, ya) -> trabajo | nil    ya = { [tipo] = n } lo que ya se sabe (no se vuelve a contar)
--     trabajo:Seguir(hasta) -> true al acabar   trabajo.out = { [tipo] = n }
local Cuenta = {}
Cuenta.__index = Cuenta
function Cat.Cuenta(texto, ya)
	local p = preparar(texto)
	if not p then return nil end
	return setmetatable({ p = p, ya = ya, out = {}, t = 1 }, Cuenta)
end
function Cuenta:Seguir(hasta)
	local p, out, tipos = self.p, self.out, M.TIPOS
	while self.t <= #tipos do
		local clave = tipos[self.t].clave
		local c = col[clave]
		if self.ya and self.ya[clave] then
			out[clave] = self.ya[clave]
		elseif c then
			-- (si el catálogo cambió mientras tanto, ese tipo se cuenta otra vez)
			if self.c ~= c then self.c, self.i, self.n = c, 0, 0 end
			local i, n, total = self.i, self.n, c.n
			while i < total do
				local fin = min(total, i + Cat.CADA)
				for j = i + 1, fin do if coincide(c, j, p) > 0 then n = n + 1 end end
				i = fin
				if i < total and seAcabo(hasta) then self.i, self.n = i, n return false end
			end
			out[clave] = n
		end
		self.t, self.c = self.t + 1, nil
	end
	return true
end

function Cat.Contar(texto)
	local q = Cat.Cuenta(texto)
	if not q then return nil end
	q:Seguir(nil)
	return q.out
end

---------------------------------------------------------------------------
-- Filtros de cada tipo: fn(c, i, filtro, ctx) -> pasa
---------------------------------------------------------------------------
local FILTROS = {}

-- El % que manda en la lista: el de la criatura que conviene en la zona elegida; sin zona, el mejor de todos.
local function pctDe(c, i, ctx)
	if ctx.botin then local o = ctx.botin[c.id[i]] return o and o.pct or nil end
	local _, _, p = M.Origen.Fila(i)
	return p
end

FILTROS.objeto = function(c, i, f, ctx)
	if ctx.botin and not ctx.botin[c.id[i]] then return false end -- 1.7.1: lo que sueltan en esa zona
	if ctx.calidad then
		if (c.q[i] % 10) - 1 < ctx.calidad then return false end
	elseif f.calidad and (c.q[i] % 10) - 1 ~= f.calidad then
		return false
	end
	if f.minimo and (pctDe(c, i, ctx) or 0) < f.minimo then return false end
	-- 1.7.2 (29): solo lo que se sabe cómo conseguir (c.q >= 10: los pocos que hay que mirar con calma)
	if f.sabido and (c.q[i] or 0) >= 10 then
		local _, estado_ = Cat.Calidad(c, i)
		if estado_ then return false end
	end
	-- 1.3.8: cómo se consigue y de qué facción (Origen.lua).
	if f.origen or f.bando then
		local O = M.Origen
		local m, b = O.Fila(i)
		if not O.Pasa(m, b, f.origen, f.bando) then return false end
	end
	local fc = c.f
	if not fc then return true end
	local v = fc[i]
	if f.tipo and floor(v / 10000) - 2 ~= f.tipo then return false end
	if f.sub and floor(v / 100) % 100 - 2 ~= f.sub then return false end
	if ctx.ranuras and not ctx.ranuras[v % 100] then return false end
	if ctx.lo then
		local r = c.req[i]
		if not r or r < ctx.lo or r > ctx.hi then return false end
	end
	if f.usable and not puedeUsar(c, i) then return false end
	return true
end

FILTROS.pnj = function(c, i, f, ctx)
	if ctx.rol and not ctx.rol[c.id[i]] then return false end
	if ctx.enemigos and not ctx.enemigos[c.id[i]] then return false end
	return true
end

FILTROS.mision = function(c, i, f, ctx)
	local I = M.Indices
	if ctx.misiones and not ctx.misiones[c.id[i]] then return false end -- 1.7.9 (53): las que se toman en esa zona
	if ctx.lo then
		local lv = I.NivelFila(i)
		if not lv or lv < ctx.lo or lv > ctx.hi then return false end
	end
	if f.paraMi and not I.ParaMiFila(i) then return false end
	return true
end

FILTROS.raro = function(c, i, f, ctx)
	local kind = (f.clase or ctx.zona) and kindDe(c, i)
	if f.clase and kind ~= f.clase then return false end
	if ctx.zona and M.Indices.ZonaRaro(kind, c.id[i]) ~= ctx.zona then return false end
	return true
end

-- Monturas y mascotas: sus filtros viven en Coleccion.lua.
FILTROS.montura = function(c, i, f, ctx) return M.Col.Filtro(c, i, f, ctx) end
FILTROS.mascota = FILTROS.montura

local function contexto(tipo, f)
	if tipo == "montura" or tipo == "mascota" then return M.Col.Contexto(tipo, f) end
	local ctx = {}
	if tipo == "objeto" then
		if f.ranura then
			for _, r in ipairs(Cat.RANURAS) do
				if r.clave == f.ranura then
					ctx.ranuras = {}
					for _, v in ipairs(r.inv) do ctx.ranuras[v] = true end
				end
			end
		end
		ctx.lo, ctx.hi = rangoNivel(f.nivel)
		ctx.calidad = calidadMinima(f.calidad)
		-- 1.7.1: los objetos que sueltan los enemigos de una zona (BotinZona.lua); sin saber cuál, ninguno
		if f.zona then
			local r = M.BotinZona.Listo(f.zona)
			ctx.botin = r and r.objetos or {}
			if f.jefe then ctx.botin = M.BotinJefe.Objetos(M.BotinZona.Ref(f.zona), f.jefe) end -- 1.7.9
		end
	elseif tipo == "pnj" then
		if f.zona then
			local r = M.BotinZona.Listo(f.zona)
			ctx.enemigos = {}
			for _, e in ipairs(r and r.enemigos or {}) do ctx.enemigos[e.id] = true end
		end
		if f.rol then
			local C = M.DatosListos()
			local ids = C and C.WithRole(f.rol) or {}
			ctx.rol = {}
			for _, id in ipairs(ids) do ctx.rol[id] = true end
		end
	elseif tipo == "mision" then
		ctx.lo, ctx.hi = rangoNivel(f.nivel)
		-- 1.7.9 (53): las misiones que se toman en una zona (Indices.lua, I.PorZona); sin saber cuál, ninguna
		if f.zona then
			local ref = Cat.ZonaMision(f.zona)
			ctx.misiones = {}
			for _, id in ipairs(ref and M.Indices.PorZona(ref) or {}) do ctx.misiones[id] = true end
		end
	elseif tipo == "raro" then
		if f.miZona then
			local pp = M.Aqui()
			ctx.zona = pp and pp.map or -1
		end
	end
	return ctx
end

---------------------------------------------------------------------------
-- 1.7.9 (53): el filtro «Zona» de las misiones. Una zona es un uiMapID; "aqui", la zona donde estás (en una cueva o
-- un rincón con mapa propio, la zona que lo contiene: N.Zonas.MapaZona). Dentro de una mazmorra no se sabe: nil.
-- Las zonas son las de siempre, las ciudades y las nuevas de Forever, con sus niveles; con las misiones listas,
-- solo las que tienen alguna. Las misiones nuevas de Forever que los datos no ubican no salen en ninguna.
--   Cat.ZonaMision(ref) -> uiMapID | nil      Cat.OpcionesZonaMision() -> las del desplegable
---------------------------------------------------------------------------
Cat.CIUDADES = { 1453, 1454, 1455, 1456, 1457, 1458 }
function Cat.ZonaMision(ref)
	if ref == "aqui" then
		local Z = M.N and M.N.Zonas
		local ok, mapa = pcall(Z and Z.MapaZona or function() end)
		return ok and type(mapa) == "number" and mapa or nil
	end
	return type(ref) == "number" and ref or nil
end

function Cat.OpcionesZonaMision()
	local out = { { valor = false, texto = L["Toda zona"] }, { valor = "aqui", texto = L["Donde estoy"] } }
	local Z, I = M.N and M.N.Zonas, M.Indices
	local ids, ya = {}, {}
	local function sumar(id) if type(id) == "number" and not ya[id] then ya[id] = true ids[#ids + 1] = id end end
	for id in pairs(Z and Z.NIVELES or {}) do sumar(id) end
	for id in pairs(Z and Z.NUEVAS_FOREVER or {}) do sumar(id) end
	for _, id in ipairs(Cat.CIUDADES) do sumar(id) end
	local listas = I.MisionesListas()
	local mio = M.MiNivel() or 0
	local t = {}
	for _, id in ipairs(ids) do
		local nombre = M.Zona(id)
		if nombre and (not listas or #I.PorZona(id) > 0) then
			local lo, hi = M.NivelesZona(id)
			local nv = lo and ((hi and hi ~= lo) and format("%d-%d", lo, hi) or tostring(lo)) or nil
			t[#t + 1] = { valor = id, texto = nv and (nombre .. "  " .. nv) or nombre, nombre = nombre, lo = lo or 99,
				tuya = lo ~= nil and lo <= mio and mio <= (hi or lo) }
		end
	end
	sort(t, function(a, b)
		if a.lo ~= b.lo then return a.lo < b.lo end
		return a.nombre < b.nombre
	end)
	-- Primero las de tu nivel (como en Objetos y PNJ).
	for _, deTuyas in ipairs({ true, false }) do
		local primera = true
		for _, o in ipairs(t) do
			if o.tuya == deTuyas then
				if primera then out[#out + 1] = { separador = true } primera = false end
				out[#out + 1] = o
			end
		end
	end
	return out
end

-- ¿Este filtro necesita algo que todavía se está preparando? -> nombre | nil
local function pendienteDe(tipo, f)
	local I = M.Indices
	if f.zona and (tipo == "objeto" or tipo == "pnj") and M.BotinZona.Ref(f.zona) and not M.BotinZona.Listo(f.zona) then return "botin" end
	if tipo == "objeto" then
		if (f.tipo or f.sub or f.ranura) and not facetas.lista then return "facetas" end
		if (f.nivel or f.usable) and not facetas.nivel then return "registros" end
		local sinZona = not f.zona and (f.probable or f.orden == "probable" or f.minimo)
		if (f.origen or f.bando or sinZona) and M.Origen and not M.Origen.Listo() then return "origenes" end
	elseif tipo == "mision" then
		if (f.nivel or f.paraMi or f.zona) and not I.MisionesListas() then return "misiones" end
	elseif tipo == "raro" then
		if f.miZona and not I.RarosListos() then return "raros" end
	end
	return nil
end
Cat.Pendiente = pendienteDe

-- -> salida (filas del catálogo, en orden), pendiente (lo que falta preparar)
-- Con texto: primero lo exacto, luego lo que empieza igual, luego por
-- palabra, luego lo demás; dentro de cada grupo, por nombre (sin ordenar:
-- se reparte en cubetas recorriendo el orden de base).
local cubetas = { {}, {}, {}, {}, {}, {} }

-- 1.3.8: lo de tu facción primero. Los PNJ (y los maestros de vuelo) de la
-- otra facción van al final, en el mismo orden; con «Solo tu facción»
-- (f.bando = "mio") no salen. El bando de cada PNJ se lee de los datos una vez
-- por sesión y solo de lo que encontró la búsqueda (con más de TOPE_BANDO
-- resultados y sin pedir «Solo tu facción», queda el orden de siempre).
local bandoDe = {} -- id -> "A" | "H" | false
function Cat.BandoPnj(id)
	if id == nil then return false end
	local b = bandoDe[id]
	if b == nil then
		local C = M.DatosListos()
		local ok, n = false, nil
		if C and C.Npc then ok, n = pcall(C.Npc, id) end
		local fa = ok and type(n) == "table" and n.faction or nil
		b = (fa == "A" or fa == "H") and fa or false
		if C then bandoDe[id] = b end
	end
	return b
end
Cat.TOPE_BANDO = 4000
Cat.BANDOS_PNJ = { { valor = false, texto = L["Tu facción primero"] }, { valor = "mio", texto = L["Solo tu facción"] } }

local otros = {}
local function porBando(c, salida, n, f)
	local mio = M.MiBando and M.MiBando()
	if not mio or (n > Cat.TOPE_BANDO and f.bando ~= "mio") then return n end
	for k = #otros, 1, -1 do otros[k] = nil end
	local m = 0
	for k = 1, n do
		local i = salida[k]
		local b = Cat.BandoPnj(c.id[i])
		if b and b ~= mio then otros[#otros + 1] = i else m = m + 1 salida[m] = i end
	end
	if f.bando ~= "mio" then
		for k = 1, #otros do m = m + 1 salida[m] = otros[k] end
	end
	for k = m + 1, n do salida[k] = nil end
	for k = #otros, 1, -1 do otros[k] = nil end
	return m
end
Cat.PorBando = porBando

-- 1.7.9 (50): la búsqueda como trabajo por partes (ver Cat.Cuenta). Cat.Buscar es la misma, de un jalón.
--   Cat.Busqueda(tipo, texto, filtro, salida, propia) -> trabajo   (propia: cubetas suyas, para seguir en otro cuadro)
--     trabajo:Seguir(hasta) -> true al acabar   trabajo.salida, trabajo.pend, trabajo.c (el catálogo que recorrió)
local Busqueda = {}
Busqueda.__index = Busqueda
function Cat.Busqueda(tipo, texto, f, salida, propia)
	usado = ahora() -- (1.5.7, H5: se está usando: no se suelta)
	salida = salida or {}
	for k = #salida, 1, -1 do salida[k] = nil end
	local b = setmetatable({ tipo = tipo, salida = salida, k = 0, n = 0 }, Busqueda)
	local c = col[tipo]
	if not c then b.pend, b.listo = "catalogo", true return b end
	f = f or {}
	local pend = pendienteDe(tipo, f)
	b.pend = pend
	if pend == "botin" then b.listo = true return b end -- (1.7.1: nada mientras se junta: todo el catálogo no es la zona)
	b.c, b.f, b.filtro, b.ctx = c, f, not pend and FILTROS[tipo] or nil, contexto(tipo, f)
	-- (el orden de este momento: si se reordena mientras tanto, llega en otra tabla)
	b.p, b.orden = preparar(texto), c.orden or {}
	if b.p then
		b.cub = propia and { {}, {}, {}, {}, {}, {} } or cubetas
		for t = 1, #b.cub do local x = b.cub[t] for k = #x, 1, -1 do x[k] = nil end end
	end
	return b
end

function Busqueda:Seguir(hasta)
	if self.listo then return true end
	local c, orden, p, filtro, f, ctx, salida = self.c, self.orden, self.p, self.filtro, self.f, self.ctx, self.salida
	local k, n, total, cub = self.k, self.n, #orden, self.cub
	while k < total do
		local fin = min(total, k + Cat.CADA)
		if p then
			for j = k + 1, fin do
				local i = orden[j]
				local t = coincide(c, i, p)
				if t > 0 and (not filtro or filtro(c, i, f, ctx)) then
					local b = cub[t]
					b[#b + 1] = i
				end
			end
		else
			for j = k + 1, fin do
				local i = orden[j]
				if not filtro or filtro(c, i, f, ctx) then
					n = n + 1
					salida[n] = i
				end
			end
		end
		k = fin
		if k < total and seAcabo(hasta) then self.k, self.n = k, n return false end
	end
	self.k, self.n = k, n
	self:Acabar()
	self.listo = true
	return true
end

function Cat.Buscar(tipo, texto, f, salida)
	local b = Cat.Busqueda(tipo, texto, f, salida)
	b:Seguir(nil)
	return b.salida, b.pend
end

-- Lo que va después de recorrer: juntar las cubetas y los órdenes propios.
function Busqueda:Acabar()
	local tipo, c, f, ctx, p, salida, pend = self.tipo, self.c, self.f, self.ctx, self.p, self.salida, self.pend
	local n = self.n
	if p then
		local cub = self.cub
		for t = #cub, 1, -1 do
			local b = cub[t]
			for k = 1, #b do n = n + 1 salida[n] = b[k] b[k] = nil end
		end
	else
		-- Las misiones sin texto van por nivel (y por nombre dentro de cada nivel).
		local I = M.Indices
		if tipo == "mision" and I.MisionesListas() then
			local claves = {}
			for k = 1, n do claves[k] = (I.NivelFila(salida[k]) or 0) * 1000000 + k end
			sort(claves)
			local copia = {}
			for k = 1, n do copia[k] = salida[k] end
			for k = 1, n do salida[k] = copia[claves[k] % 1000000] end
		end
	end
	if tipo == "pnj" and not pend then n = porBando(c, salida, n, f) end
	-- 1.7.1: los enemigos de una zona, por nivel (sin nada escrito).
	if tipo == "pnj" and f.zona and not p and not pend then
		local D = rawget(_G, "AlfaDatos")
		local claves, copia = {}, {}
		for k = 1, n do
			local info = D and D.Info and D.Info(c.id[salida[k]])
			claves[k] = (info and info.nivelMin or 0) * 1000000 + k
			copia[k] = salida[k]
		end
		sort(claves)
		for k = 1, n do salida[k] = copia[claves[k] % 1000000] end
	end
	-- 1.7.1: «Lo que más deja primero»: lo que vale cada objeto por su % y por cuántas hay, en la zona elegida.
	if tipo == "objeto" and f.orden == "deja" and ctx.botin and not pend then
		local deja, lugar = {}, {}
		for k = 1, n do
			local i = salida[k]
			deja[i], lugar[i] = M.BotinZona.Rinde(ctx.botin[c.id[i]]), k
		end
		sort(salida, function(a, b)
			if deja[a] ~= deja[b] then return deja[a] > deja[b] end
			return lugar[a] < lugar[b]
		end)
	end
	-- 1.3.8: «Más probable primero» (lo que sueltan los enemigos; 1.7.1: con zona, los de esa zona).
	if tipo == "objeto" and (f.probable or f.orden == "probable") and not pend and M.Origen then
		local claves = {}
		for k = 1, n do
			local p = pctDe(c, salida[k], ctx)
			-- (en una zona, lo que solo cae con su misión va al final: sin la misión no te sirve)
			local o = ctx.botin and ctx.botin[c.id[salida[k]]]
			if o and o.mision then p = (p or 0) - 1000 end
			if o and o.orden then p = o.orden end -- (lo visto en tus bandas, sin %: lo que más cayó primero)
			claves[k] = floor((100 - min(100, p or -1)) * 100000) * 100000 + k
		end
		sort(claves)
		local copia = {}
		for k = 1, n do copia[k] = salida[k] end
		for k = 1, n do salida[k] = copia[claves[k] % 100000] end
	end
	self.n = n
	return salida, pend
end

-- 1.7.2 (30): estas filas acaban de recibir nombre: las que van con lo buscado entran en su
-- lugar de la lista (cada una, al final de su grupo de coincidencia; el orden por nombre, en el
-- siguiente reordenar), sin volver a recorrer el catálogo. -> cuántas entraron | nil (hay que
-- buscar de nuevo: con un orden propio, las posiciones no salen del nombre).
function Cat.Sumar(tipo, texto, f, salida, filas)
	local c, p = col[tipo], preparar(texto)
	f = f or {}
	if not (c and p) or tipo == "pnj" or f.orden or f.probable or pendienteDe(tipo, f) then return nil end
	local filtro, ctx = FILTROS[tipo], contexto(tipo, f)
	local esta, grupo, n = {}, {}, 0
	for k = 1, #salida do esta[salida[k]] = true end
	for _, i in ipairs(filas) do
		local t = not esta[i] and coincide(c, i, p) or 0
		if t > 0 and (not filtro or filtro(c, i, f, ctx)) then
			esta[i] = true
			local g = grupo[t]
			if not g then g = {} grupo[t] = g end
			g[#g + 1] = i
			n = n + 1
		end
	end
	-- (de abajo hacia arriba, una sola pasada: lo de un grupo menor se recorre lo que entra antes)
	local fin, mueve = #salida, n
	for t = 1, #cubetas do
		local g = grupo[t]
		if g then
			local lo, hi = 1, fin + 1 -- la primera de un grupo menor
			while lo < hi do
				local m = floor((lo + hi) / 2)
				if coincide(c, salida[m], p) >= t then lo = m + 1 else hi = m end
			end
			for k = fin, lo, -1 do salida[k + mueve] = salida[k] end
			mueve, fin = mueve - #g, lo - 1
			for j = 1, #g do salida[fin + mueve + j] = g[j] end
		end
	end
	return n
end

---------------------------------------------------------------------------
-- 1.3.9: búsqueda con errores de dedo. Cuando no hay nada igual, las filas
-- cuyas palabras se parecen a las tuyas (una letra cambiada, de más, de menos
-- o dos al revés; dos en palabras largas), en inglés o en tu idioma. Cada
-- palabra tuya de 4 letras o más tiene que parecerse a alguna del nombre (las
-- cortas, empezar igual). Solo se prueba con la primera letra igual y largos
-- parecidos: rápido aunque sean miles de nombres. Como mucho LIMITE.
--   Cat.Parecido(a, b, tope) -> true si a y b se parecen
--   Cat.Parecidos(tipo, texto, filtro, salida) -> salida, n
---------------------------------------------------------------------------
local LIMITE = 200
local byte = string.byte

-- Distancia de edición con tope (Damerau corta): true si es <= tope.
local function parecido(a, b, tope)
	local la, lb = #a, #b
	if la - lb > tope or lb - la > tope then return false end
	if a == b then return true end
	local prev2, prev, cur = {}, {}, {}
	for j = 0, lb do prev[j] = j end
	for i = 1, la do
		cur[0] = i
		local minimo = i
		local ai = byte(a, i)
		for j = 1, lb do
			local bj = byte(b, j)
			local costo = ai == bj and 0 or 1
			local v = prev[j - 1] + costo
			if prev[j] + 1 < v then v = prev[j] + 1 end
			if cur[j - 1] + 1 < v then v = cur[j - 1] + 1 end
			if i > 1 and j > 1 and ai == byte(b, j - 1) and byte(a, i - 1) == bj and prev2[j - 2] + 1 < v then v = prev2[j - 2] + 1 end
			cur[j] = v
			if v < minimo then minimo = v end
		end
		if minimo > tope then return false end
		prev2, prev, cur = prev, cur, prev2
	end
	return prev[lb] <= tope
end
Cat.Parecido = parecido

local function topeDe(w) return #w >= 8 and 2 or 1 end

-- ¿La fila s se parece a las palabras ws?
local function filaParecida(s, ws)
	for k = 1, #ws do
		local w = ws[k]
		local ok = false
		if #w < 4 then
			ok = find(s, " " .. w, 1, true) ~= nil
		else
			local tope = topeDe(w)
			local c1 = sub(w, 1, 1)
			for palabra in s:gmatch("[^%s\1]+") do
				if sub(palabra, 1, 1) == c1 and parecido(w, palabra, tope) then ok = true break end
			end
		end
		if not ok then return false end
	end
	return true
end
Cat.FilaParecida = filaParecida

-- 1.7.9 (50): también por partes (en el juego, los parecidos de todo el catálogo de objetos eran ~35 ms).
--   Cat.ParecidosPorPartes(tipo, texto, filtro, salida) -> trabajo | nil (nada que buscar)
--     trabajo:Seguir(hasta) -> true al acabar   trabajo.salida, trabajo.n
local Parecidos = {}
Parecidos.__index = Parecidos
function Cat.ParecidosPorPartes(tipo, texto, f, salida)
	salida = salida or {}
	for k = #salida, 1, -1 do salida[k] = nil end
	local c = col[tipo]
	local p = preparar(texto)
	if not (c and p and p.cuerpo and #p.cuerpo >= 4) then return nil end
	local ws = {}
	for w in p.cuerpo:gmatch("%S+") do ws[#ws + 1] = w end
	local largo = false
	for _, w in ipairs(ws) do if #w >= 4 then largo = true end end
	if not largo then return nil end
	f = f or {}
	local pend = pendienteDe(tipo, f)
	return setmetatable({ c = c, ws = ws, f = f, filtro = not pend and FILTROS[tipo] or nil, ctx = contexto(tipo, f),
		orden = c.orden or {}, salida = salida, n = 0, k = 0 }, Parecidos)
end
function Parecidos:Seguir(hasta)
	local c, ws, f, filtro, ctx, orden, salida = self.c, self.ws, self.f, self.filtro, self.ctx, self.orden, self.salida
	local k, n, total = self.k, self.n, #orden
	while k < total and n < LIMITE do
		local fin = min(total, k + Cat.CADA)
		while k < fin do
			k = k + 1
			local i = orden[k]
			if filaParecida(c.nom[i], ws) and (not filtro or filtro(c, i, f, ctx)) then
				n = n + 1
				salida[n] = i
				if n >= LIMITE then break end
			end
		end
		if k < total and n < LIMITE and seAcabo(hasta) then self.k, self.n = k, n return false end
	end
	self.k, self.n = k, n
	return true
end

function Cat.Parecidos(tipo, texto, f, salida)
	local t = Cat.ParecidosPorPartes(tipo, texto, f, salida)
	if not t then return salida or {}, 0 end
	t:Seguir(nil)
	return t.salida, t.n
end

---------------------------------------------------------------------------
-- 1.5.7 (H5, memoria): soltar los catálogos tras un rato sin usarlos. Armados
-- ocupan ~7-8 MB (el de objetos, ~5) y antes se quedaban toda la sesión aunque la
-- Enciclopedia estuviera cerrada. Ahora, a los SOLTAR_TRAS s sin usarlos (ventana
-- cerrada, nadie buscando: «Buscar en todo Alfa» también cuenta), fuera de combate,
-- se sueltan; se rearman al volver a pedirlos (por partes, ~0,3 s con los índices
-- hechos del paquete; la ventana dice «Preparando…» mientras tanto). Las filas salen
-- en el mismo orden (los mismos datos): lo que guardan otros por fila (Indices,
-- Origen) sigue valiendo. Solo los listos: uno a medio armar lo termina la ventana al
-- abrirse; uno que se reordena (llegaron nombres) se deja terminar primero.
--   Cat.Usado()  Cat.ProgramarSoltar()  Cat.Soltar() -> cuántos soltó
--   Cat.SOLTAR_TRAS (s)  Cat.Soltados() -> cuántas veces se soltó algo (para el banco)
---------------------------------------------------------------------------
Cat.SOLTAR_TRAS = 300
local N = M.N or AlfaNucleo
local function ventanaAbierta() return M.V and M.V.Visible and M.V.Visible() and true or false end
function Cat.Usado() usado = ahora() end
function Cat.Soltados() return vecesSoltado end

function Cat.Soltar()
	local n, objetos, soltados = 0, false, {}
	for tipo in pairs(col) do
		if estado[tipo] == "listo" and not M.Corriendo("orden:" .. tipo) then
			col[tipo], estado[tipo], avance["cat:" .. tipo] = nil, nil, nil
			if tipo == "objeto" then objetos = true end
			n = n + 1
			soltados[n] = tipo
		end
	end
	if n == 0 then return 0 end
	-- (los nombres que faltaban de esas filas: Nombres.lua los vuelve a pedir al rearmarse)
	if M.Nombres and M.Nombres.Empezar then
		for _, tipo in ipairs(soltados) do N.Intentar("enciclopedia.soltarNombres", M.Nombres.Empezar, tipo) end
	end
	-- (lo guardado por fila o por PNJ de esos catálogos)
	usable, habilidades, bandoDe = {}, {}, {}
	-- Los registros que AlfaDatos armó para sus fichas (un anillo de hasta 3 000, con lo del
	-- mapa): se sueltan también si el mapa de Alfa no está abierto; se rearman al pedirlos.
	local mapa = rawget(_G, "AlfaMundoMapa")
	local AD = rawget(_G, "AlfaDatos")
	if not (mapa and mapa.IsShown and mapa:IsShown()) and type(AD) == "table" and type(AD.OlvidarCache) == "function" then
		N.Intentar("enciclopedia.soltarRegistros", AD.OlvidarCache)
	end
	if objetos then facetas.lista, facetas.nivel, facetas.pedidas = false, false, nil end
	M.SoltarSabido() -- 1.7.2: los conjuntos de Sabido.lua (se rearman al pedirlos)
	vecesSoltado = vecesSoltado + 1
	if M.alSoltar then K.Llamar(M.alSoltar, n) end
	return n
end

local revisarSoltar
revisarSoltar = function()
	if ventanaAbierta() or next(col) == nil then return end -- (al cerrarla se vuelve a programar)
	local falta = Cat.SOLTAR_TRAS - (ahora() - usado)
	if falta > 1 then
		N.Una("enciclopedia.soltar", falta, revisarSoltar, { fueraDeCombate = true })
		return
	end
	-- Un reordenar que se pausó al cerrar la ventana: que termine (por partes, de fondo) y luego se suelta.
	local espera = false
	for tipo in pairs(col) do
		if M.Corriendo("orden:" .. tipo) then
			espera = true
			M.Tarea("orden:" .. tipo)
		end
	end
	Cat.Soltar()
	if espera then N.Una("enciclopedia.soltar", 30, revisarSoltar, { fueraDeCombate = true }) end
end
function Cat.ProgramarSoltar()
	if next(col) == nil or not (N and N.Una) then return end
	N.Una("enciclopedia.soltar", Cat.SOLTAR_TRAS, revisarSoltar, { fueraDeCombate = true })
end

-- 1.8.1 (punto 9): Alfa aprendió lo que da una misión de Forever: lo nuevo entra a la lista ya armada (como lo que cae
-- en tus bandas), fuera de la pelea y a lo más una vez cada 2 s.
do
	local Ap = M.N.Aprende
	if Ap and Ap.AlAprender then
		Ap.AlAprender(function(tipo)
			if tipo ~= "w" or not col.objeto then return end
			M.N.UnaSiNo("enciclopedia.recompensa", 2, function() Cat.SumarObjetos() end, { fueraDeCombate = true })
		end)
	end
end
