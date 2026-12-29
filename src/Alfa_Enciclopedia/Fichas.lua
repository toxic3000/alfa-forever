-- Alfa - Enciclopedia: lo que dice la ficha de cada cosa (toxic3000 / La Jauría).
-- GPL-3.0.
--
-- Cada función arma un modelo (solo datos, sin marcos) que Ventana.lua
-- dibuja. Una sección sin datos no se agrega: la ficha nunca muestra algo
-- vacío. Las fuentes las ordena Alfa (M.Lk.Sources, Datos.lua: lo que puedes
-- hacer primero, luego lo más cerca de ti), con los datos de Alfa (AlfaDatos).
--
--   F.Construir(kind, id) -> ficha | nil
--   ficha = { kind, id, icono = { objeto, calidad } | { ic, tono }, sobre, titulo, color = { r, g, b },
--             subtitulo, insignias = { { texto, tono } }, mejor = { sobre, titulo, texto, ir },
--             datos = { titulo, filas = { { etiqueta, valor } } }, nota,
--             acciones = { guiar = fn, mapa = { punto, ... }, ruta = fn, vincular = fn },
--             secciones = { { clave, titulo, filas, total } } }
--   fila  = { icono, titulo, color, texto, valor, tenue, ir = { kind, id }, punto = { map, x, y, f, nombre, icono },
--             guia = { kind, id, fila de M.Lk.Sources } }

local ADDON, M = ...
local L, K, N = M.L, M.K, M.N
local F = {}
M.F = F
local I = M.Indices

local type, tonumber, tostring, ipairs, pairs, pcall = type, tonumber, tostring, ipairs, pairs, pcall
local floor, max, min, format = math.floor, math.max, math.min, string.format
local sort, concat = table.sort, table.concat
local SEP = M.SEP

-- (una ficha que se pide desde fuera carga los datos si faltan; nunca en combate)
local function Base() return (M.Datos()) end
local function Lk() return M.Lk end
local function AD() return rawget(_G, "AlfaDatos") end

-- 1.5.0 (C8): lo que viste tú: «visto por ti: 3 de 40» (AlfaDatos.Visto). 1.7.2 (24): si tu hermandad sumó lo suyo, se dice.
local function cuantoSeVio(n, k, lobos)
	return format((lobos or 0) > 0 and L["visto por tu hermandad: %d de %d"] or L["visto por ti: %d de %d"], n or 0, k)
end
local function vistoTexto(ref, item)
	local D = AD()
	local ok, v = false, nil
	if D and D.Visto then ok, v = pcall(D.Visto, ref) end
	if not (ok and type(v) == "table" and (v.abiertos or 0) > 0) then return nil end
	if item then return cuantoSeVio(v.objetos[item], v.abiertos, v.lobos) end
	return N.Plural(v.abiertos, L["lo abriste %d vez"], L["lo abriste %d veces"])
end
F.VistoTexto = vistoTexto

-- Si ya armaste una ruta propia en la página Ruta (sus datos de cuenta,
-- N.Datos("rutas").rutas, solo se leen).
local function tienesRuta()
	local d = N.Datos and N.Datos("rutas")
	return type(d) == "table" and type(d.rutas) == "table" and next(d.rutas) ~= nil
end

-- Por qué una fuente no es para ti todavía (los códigos de M.Lk, en palabras de Alfa).
local POR_QUE = {
	faction = L["De la otra facción"], race = L["No es para tu raza"], class = L["No es para tu clase"],
	level = L["Aún no tienes el nivel"], done = L["Ya la hiciste"], reputation = L["Te falta reputación"],
	profession = L["Te falta la profesión"], retired = L["Ya no se consigue"], pre = L["Antes necesitas otra misión"],
}
F.POR_QUE = POR_QUE

local function viaje(seg)
	seg = tonumber(seg)
	if not seg then return nil end
	if seg < 60 then return L["a menos de 1 min"] end
	local m = floor(seg / 60 + 0.5)
	if m < 60 then return format(L["a %d min"], m) end
	return format(L["a %d h %d min"], floor(m / 60), m % 60)
end
F.Viaje = viaje

local function unir(...)
	local t = {}
	for i = 1, select("#", ...) do
		local v = select(i, ...)
		if v and v ~= "" then t[#t + 1] = v end
	end
	return concat(t, SEP)
end
F.Unir = unir

local function nivelTexto(a, b)
	if not a then return nil end
	if b and b ~= a then return format(L["Nivel %d–%d"], a, b) end
	return format(L["Nivel %d"], a)
end

local function punto(map, x, y, f, nombre, icono, z)
	if not (map and x and y) then return nil end
	return { map = map, x = x, y = y, f = f, nombre = nombre, icono = icono, z = z }
end

local function colorObjeto(id)
	local C = Base()
	local q
	if C then
		local ok, r = pcall(C.Item, id)
		q = ok and r and r.quality
	end
	if not q then
		local ok, v = pcall(C_Item.GetItemQualityByID, id)
		q = ok and v or nil
	end
	local r, g, b = M.ColorCalidad(q)
	return r and { r, g, b } or nil, q
end

local function filaObjeto(id, texto, valor)
	local color, q = colorObjeto(id)
	return { icono = { objeto = id, calidad = q }, titulo = M.Nombre("item", id), color = color, texto = texto, valor = valor,
		ir = { kind = "item", id = id } }
end

local function filaMision(id, texto)
	local C = Base()
	local q = C and C.Quest(id)
	local hecha = N.Cliente.MisionHecha(id)
	return { icono = { ic = "ic-misiones", tono = hecha and "exito" or "oro" }, titulo = q and q.title or M.Nombre("quest", id),
		color = "mision", texto = unir(q and q.level and format(L["Nivel %d"], q.level) or nil, hecha and L["hecha"] or nil, texto),
		tenue = hecha or nil, ir = { kind = "quest", id = id } }
end

local function seccion(f, clave, titulo, filas, extra)
	if not (filas and #filas > 0) then return end
	local s = { clave = clave, titulo = titulo, filas = filas, total = #filas }
	if extra then for k, v in pairs(extra) do s[k] = v end end
	f.secciones[#f.secciones + 1] = s
	return s
end

local function nueva(kind, id)
	return { kind = kind, id = id, insignias = {}, secciones = {}, acciones = {} }
end

-- Para las fichas de Coleccion.lua y Legado.lua.
F.Nueva, F.Seccion, F.Punto, F.FilaObjeto, F.FilaMision = nueva, seccion, punto, filaObjeto, filaMision
F.NivelTexto = nivelTexto

-- Lugares para "Ver en el mapa": los de las filas, sin repetir y con tope.
local function puntosDe(secciones, tope)
	local out, visto = {}, {}
	for _, s in ipairs(secciones) do
		for _, fl in ipairs(s.filas) do
			local p = fl.punto
			if p and not fl.tenue then
				local clave = p.map .. ":" .. floor(p.x) .. ":" .. floor(p.y)
				if not visto[clave] then
					visto[clave] = true
					out[#out + 1] = p
					if #out >= (tope or 30) then return out end
				end
			end
		end
	end
	-- Si todo estaba atenuado, los atenuados.
	if #out == 0 then
		for _, s in ipairs(secciones) do
			for _, fl in ipairs(s.filas) do
				if fl.punto and #out < (tope or 30) then out[#out + 1] = fl.punto end
			end
		end
	end
	return out
end
F.PuntosDe = puntosDe

---------------------------------------------------------------------------
-- Los bancos de peces (1.5.0: lo dicen los datos de Alfa, AD.ObjetoMundoInfo)
---------------------------------------------------------------------------
local function esPesca(objeto)
	local D = AD()
	if not (D and D.ObjetoMundoInfo and objeto) then return false end
	local ok, x = pcall(D.ObjetoMundoInfo, objeto)
	return ok and type(x) == "table" and x.clase == "pesca" or false
end
F.EsPesca = esPesca

---------------------------------------------------------------------------
-- Objetos
---------------------------------------------------------------------------
local ICONO_MAPA = {
	vendor = "map:vendor", drop = "map:kill", object = "map:loot", quest = "map:quest-available", craft = "map:trainer-profession",
	rep = "map:vendor", pvp = "map:battlemaster", gift = "map:target", spawn = "map:target", start = "map:quest-available",
	["end"] = "map:quest-turnin", entrance = "map:dungeon",
}
F.ICONO_MAPA = ICONO_MAPA

local function lugarDe(r, nombre)
	return punto(r.map, r.x, r.y, r.f, nombre or r.label, ICONO_MAPA[r.type])
end

-- Una fuente (M.Lk.Sources) -> fila de la ficha, y la sección a la que va.
local function filaFuente(r, kind, id)
	local C = Base()
	local src = type(r.src) == "table" and r.src or {}
	local fl = { tenue = not r.available or nil, guia = r.guideable and { kind = kind, id = id, fila = r } or nil }
	local lugar = (r.zone or (r.map and M.Zona(r.map))) and M.Lugar(r.map, r.x, r.y) or nil
	local clave = r.type
	if r.type == "drop" then
		local npc = src.npc and C.Npc(src.npc)
		fl.icono = { ic = npc and npc.rare and "ic-raros" or "ic-personajes", tono = npc and npc.boss and "mazmorra" or "acento" }
		fl.titulo, fl.color = r.label, "pnj"
		fl.valor = M.Porcentaje(r.chance)
		fl.ir = src.npc and { kind = "npc", id = src.npc } or nil
		if r.instance then
			clave = "instancia"
			local inst = C.Instance(r.instance)
			fl.texto = unir(inst and inst.name, npc and npc.boss and L["jefe"] or nil)
			fl.icono = { ic = "ic-mazmorra", tono = "mazmorra" }
		else
			fl.texto = unir(npc and nivelTexto(npc.level, npc.levelMax), lugar, npc and npc.rare and L["raro"] or nil, npc and npc.elite and L["élite"] or nil)
		end
		fl.texto = unir(fl.texto, src.npc and vistoTexto(src.npc, id) or nil)
		fl.orden = -(r.chance or 0)
	elseif r.type == "jefe" then
		-- 1.7.9: lo que cayó en tus bandas
		clave = "instancia"
		local inst = C.Instance(r.instance)
		local Maz = rawget(_G, "AlfaMazmorras")
		local v = type(Maz) == "table" and Maz.QuienLoSolto and Maz.QuienLoSolto(id) or nil
		fl.icono = { ic = "ic-mazmorra", tono = "mazmorra" }
		fl.titulo, fl.color = r.label or L["Sin saber de qué jefe"], "pnj"
		fl.texto = unir(inst and inst.name, v and v.n > 0 and format(L["visto en %d de %d veces"], v.n, math.max(v.k, v.n)) or nil)
		fl.orden = 0
	elseif r.type == "vendor" then
		fl.icono = { ic = "ic-comercio", tono = "acento" }
		fl.titulo, fl.color = r.label, "pnj"
		fl.valor = r.price and r.price > 0 and N.Dinero(r.price, true) or nil
		fl.texto = unir(lugar, src.limited and L["pocas unidades, se reabastece con el tiempo"] or nil)
		fl.ir = src.npc and { kind = "npc", id = src.npc } or nil
	elseif r.type == "quest" then
		local q = src.quest and C.Quest(src.quest)
		fl.icono = { ic = "ic-misiones", tono = "oro" }
		fl.titulo, fl.color = r.label, "mision"
		fl.texto = unir(q and q.level and format(L["Nivel %d"], q.level), lugar, src.choice and L["a elegir"] or nil)
		-- 1.3.8: una recompensa de misión es segura (si no es a elegir).
		if not src.choice then fl.valor = M.Porcentaje(100) end
		fl.ir = src.quest and { kind = "quest", id = src.quest } or nil
	elseif r.type == "craft" then
		fl.icono = { ic = "ic-oficios", tono = "acento" }
		local prof = M.NombreProfesion(src.skillLine)
		fl.titulo = src.skill and src.skill > 0 and format(L["%s (%d)"], prof, src.skill) or prof
		local rec = I.Receta(src.spell)
		if rec then
			fl.texto = format(L["Se aprende con %s"], M.Nombre("item", rec))
			fl.ir = { kind = "item", id = rec }
		elseif lugar then
			fl.texto = format(L["Lo enseña un instructor en %s"], lugar)
		else
			fl.texto = L["Lo enseña un instructor de la profesión"]
		end
	elseif r.type == "object" then
		local pez = src.object and esPesca(src.object)
		clave = pez and "pesca" or "object"
		fl.icono = { ic = pez and "ic-pesca" or "ic-recoleccion", tono = "acento" }
		fl.titulo = r.label
		fl.valor = M.Porcentaje(r.chance)
		fl.texto = lugar
		fl.ir = src.object and { kind = "object", id = src.object } or nil
		fl.texto = unir(fl.texto, src.object and vistoTexto(-src.object, id) or nil)
		fl.orden = -(r.chance or 0)
	elseif r.type == "fishing" then
		-- 1.5.0 (R31): dónde se pesca (el área y el nivel de Pesca que pide).
		clave = "pesca"
		fl.icono = { ic = "ic-pesca", tono = "acento" }
		fl.titulo = r.label or L["Pesca"]
		fl.valor = M.Porcentaje(r.chance)
		fl.texto = r.skill and r.skill > 0 and format(L["Pide Pesca %d"], r.skill) or nil
		fl.orden = -(r.chance or 0)
	elseif r.type == "container" then
		local color, q
		if src.item then color, q = colorObjeto(src.item) end
		fl.icono = { objeto = src.item, calidad = q }
		fl.titulo, fl.color = r.label, color
		fl.valor = M.Porcentaje(r.chance)
		fl.ir = src.item and { kind = "item", id = src.item } or nil
		fl.orden = -(r.chance or 0)
	elseif r.type == "rep" then
		fl.icono = { ic = "ic-manada", tono = "acento" }
		fl.titulo = r.label
		fl.texto = unir(src.standing and format(L["Con reputación %s"], M.NombreReputacion(src.standing) or "") or nil,
			src.npc and M.Nombre("npc", src.npc) or nil, lugar)
		fl.ir = src.npc and { kind = "npc", id = src.npc } or nil
	elseif r.type == "pvp" then
		fl.icono = { ic = "ic-alerta", tono = "peligro" }
		fl.titulo = src.rank and format(L["Rango de honor %d"], src.rank) or L["Honor"]
		fl.texto = unir(src.npc and M.Nombre("npc", src.npc) or nil, lugar)
		fl.ir = src.npc and { kind = "npc", id = src.npc } or nil
	elseif r.type == "gift" then
		fl.icono = { ic = "ic-personajes", tono = "acento" }
		fl.titulo, fl.color = r.label, "pnj"
		fl.texto = lugar
		fl.ir = src.npc and { kind = "npc", id = src.npc } or nil
	elseif r.type == "world" then
		fl.icono = { ic = "ic-mundo", tono = "acento" }
		fl.titulo = L["Cualquier criatura de su nivel"]
		fl.texto = src.minLevel and src.maxLevel and format(L["Criaturas de nivel %d a %d"], src.minLevel, src.maxLevel) or nil
	else
		return nil
	end
	if r.map and r.x then fl.punto = lugarDe(r) end
	-- 1.8.1 (punto 8): una misión con previas que te faltan se puede hacer: no va tenue, dice cuántas y su
	-- «Guíame» va a la primera que te falta (r.primera, Datos.lua).
	if r.why == "pre" and r.faltan then
		fl.tenue = nil
		fl.texto = unir(N.Plural(r.faltan, L["Te falta %d misión antes"], L["Te faltan %d misiones antes"]), fl.texto)
		if r.travel then fl.viaje = viaje(r.travel) end
	elseif fl.tenue then
		fl.texto = unir(POR_QUE[r.why] or L["Todavía no es para ti"], fl.texto)
	elseif r.travel and r.type ~= "craft" and clave ~= "instancia" then
		-- El viaje solo en las fuentes que se recorren.
		fl.viaje = viaje(r.travel)
	end
	return fl, clave
end
F.FilaFuente = filaFuente -- (1.8.1: el banco)

local SECCIONES_OBJETO = {
	{ "vendor", L["Se vende en"] },
	{ "drop", L["Lo sueltan"] },
	{ "instancia", L["En mazmorras y bandas"] },
	{ "quest", L["Recompensa de misión"] },
	{ "craft", L["Se fabrica"] },
	{ "pesca", L["Se pesca"] },
	{ "object", L["En el mundo"] },
	{ "container", L["Dentro de"] },
	{ "rep", L["Por reputación"] },
	{ "pvp", L["Por honor (JcJ)"] },
	{ "gift", L["Te lo da un PNJ"] },
	{ "world", L["Botín del mundo"] },
}

-- Las estadísticas del catálogo de Alfa, en un orden fijo.
local STATS = {
	{ "armor", L["Armadura"] }, { "str", L["Fuerza"] }, { "agi", L["Agilidad"] }, { "sta", L["Aguante"] },
	{ "int", L["Intelecto"] }, { "spi", L["Espíritu"] }, { "ap", L["Poder de ataque"] }, { "rap", L["Poder de ataque a distancia"] },
	{ "crit", L["Golpe crítico"], "%" }, { "hit", L["Golpe"], "%" }, { "defense", L["Defensa"] }, { "dodge", L["Esquiva"], "%" },
	{ "parry", L["Parada"], "%" }, { "block", L["Bloqueo"], "%" }, { "sp", L["Poder con hechizos"] }, { "heal", L["Sanación"] },
	{ "mp5", L["Maná cada 5 s"] }, { "hp5", L["Salud cada 5 s"] },
}

local function estadisticas(rec)
	if not (rec and type(rec.stats) == "table") then return nil end
	local filas = {}
	local s = rec.stats
	if type(s.dps) == "number" and s.dps > 0 then
		filas[#filas + 1] = { L["Daño por segundo"], M.Decimal(s.dps) }
		if rec.speed then filas[#filas + 1] = { L["Velocidad"], M.Decimal(rec.speed / 1000, 2) .. " s" } end
	end
	for _, d in ipairs(STATS) do
		local v = s[d[1]]
		if type(v) == "number" and v ~= 0 then filas[#filas + 1] = { d[2], (v > 0 and d[1] ~= "armor" and "+" or "") .. v .. (d[3] or "") } end
	end
	if #filas == 0 then return nil end
	return { titulo = L["Estadísticas"], filas = filas }
end

-- "Arma · Espada de una mano" y la línea de debajo.
local function tipoTexto(kind, cls, sb)
	if kind == "mount" then return L["Montura"] end
	if kind == "pet" then return L["Mascota"] end
	if kind == "recipe" then
		local s = cls == 9 and sb and M.Cat.NombreSubtipo(9, sb)
		return s and (L["Receta"] .. SEP .. s) or L["Receta"]
	end
	if not cls or cls < 0 then return L["Objeto"] end
	local t = M.Cat.NombreTipo(cls)
	local s = sb and sb >= 0 and M.Cat.NombreSubtipo(cls, sb)
	if s and s ~= t then return t .. SEP .. s end
	return t
end

---------------------------------------------------------------------------
-- 1.8.1 (punto 7): «Cómo conseguirlo», la cadena de misiones que te lo da. Todo sale de AlfaRuta.CadenaDeObjeto(item)
-- (Alfa_Rutas/CadenaObjeto.lua): aquí no se recalcula nada. Un renglón por misión, de lo ya hecho (arriba, con su
-- palomita) a la que te lo da; abajo «Seguir esta cadena» (AlfaRuta.Desbloquear de la que te lo da: un plan con cada
-- misión que te falta, en orden; el recuadro y la flecha lo siguen y al terminar vuelves a lo de antes) y, si otra
-- misión también lo da, «Otra forma: ...», que cambia a esa cadena. Nada repetido: con la cadena, las filas de misión
-- y de bando de «Cómo se consigue» (Origen.lua; lo demás, como vendedores o botín, se queda) y la sección «Recompensa
-- de misión» no salen, y «Lo mejor para ti» tampoco si era esa misión.
--   F.Cadena(f, id) -> la opción que se ve | nil     F.cadenaVista[id] = qué opción se ve (la de «Otra forma»)
---------------------------------------------------------------------------
F.cadenaVista = {}
F.CADENA_VISIBLES = 12 -- renglones a la vista; con más, «Ver todas»
local ICONO_PASO = {
	hecha = { "check", "exito" }, registro = { "record", "acento" }, falta = { "skin-ring", "neutro" },
	nivel = { "skin-ring", "aviso" }, no = { "cross", "peligro" },
}
local TONO_NOTA = { nivel = "aviso", no = "peligro" }

local function cadenaDe(id)
	local R = rawget(_G, "AlfaRuta")
	if not (type(R) == "table" and type(R.CadenaDeObjeto) == "function") then return nil end
	local ok, r = N.Intentar("enciclopedia.cadena", R.CadenaDeObjeto, id)
	if not (ok and type(r) == "table" and r.estado == "listo" and type(r.opciones) == "table" and r.opciones[1]) then return nil end
	return r
end

local function tituloMision(q)
	local C = Base()
	local x = C and C.Quest and C.Quest(q)
	return x and x.title or M.Nombre("quest", q)
end

local function estadoPaso(p)
	if p.estado == "hecha" then return L["hecha"] end
	if p.estado == "registro" then return L["en tu registro"] end
	if p.estado == "nivel" then return N.Plural(p.faltaNivel or 1, L["te falta %d nivel"], L["te faltan %d niveles"]) end
	if p.estado == "no" then return p.razon or L["No la puedes hacer"] end
	return L["te falta"]
end

local function filaPaso(p)
	local ic = ICONO_PASO[p.estado] or ICONO_PASO.falta
	return { icono = { ic = ic[1], tono = ic[2] }, titulo = tituloMision(p.qid), color = "mision",
		texto = unir(p.nivel and format(L["nivel %d"], p.nivel) or nil, p.zona and M.Zona(p.zona) or nil, estadoPaso(p)),
		textoTono = TONO_NOTA[p.estado], ir = { kind = "quest", id = p.qid } }
end

-- Lo que te falta de una opción (las de «Otra forma»): las suyas, o las que no están hechas.
local function faltanDe(o)
	if o.faltan then return o.faltan end
	local n = 0
	for _, p in ipairs(o.pasos or {}) do if p.estado ~= "hecha" then n = n + 1 end end
	return n
end

local function otraForma(o)
	local cuantas = N.Plural(max(1, faltanDe(o)), L["%d misión"], L["%d misiones"])
	local zona = o.zona and M.Zona(o.zona) or nil
	local t = zona and format(L["Otra forma: %s en %s"], cuantas, zona) or format(L["Otra forma: %s"], cuantas)
	if not o.puede then t = unir(t, o.razon or L["No la puedes hacer"]) end
	return t
end

function F.Cadena(f, id)
	local r = cadenaDe(id)
	if not r then return nil end
	local ops = r.opciones
	local cual = F.cadenaVista[id]
	if not (cual and ops[cual]) then cual = 1 end
	local op = ops[cual]
	-- Lo hecho de antes, junto (con muchas, solo la última a la vista)
	local hechas = 0
	for _, p in ipairs(op.pasos) do if p.estado == "hecha" then hechas = hechas + 1 end end
	local juntas = hechas > 2 and hechas - 1 or 0
	local filas, k = {}, 0
	if juntas > 0 then
		filas[1] = { icono = { ic = "check", tono = "exito" }, titulo = N.Plural(juntas, L["%d misión hecha antes"], L["%d misiones hechas antes"]), tenue = true }
	end
	for _, p in ipairs(op.pasos) do
		if p.estado == "hecha" then k = k + 1 end
		if p.estado ~= "hecha" or k > juntas then
			local fl = filaPaso(p)
			-- (la que te lo da: seguro, o a elegir; lo decía la fila de «Recompensa de misión», 1.3.8)
			if p.da then fl.valor = op.elegir and L["a elegir"] or M.Porcentaje(100) end
			filas[#filas + 1] = fl
		end
	end
	local s = { clave = "cadena", titulo = L["Cómo conseguirlo"], filas = filas, total = #filas, cuenta = "",
		visibles = min(#filas, F.CADENA_VISIBLES) }
	if op.puede then
		local qid = op.mision
		s.boton = { texto = L["Seguir esta cadena"],
			ayuda = L["El recuadro y la flecha te llevan misión por misión; al terminar, vuelves a lo que hacías."],
			alClic = function()
				local R = rawget(_G, "AlfaRuta")
				if type(R) == "table" and type(R.Desbloquear) == "function" then R.Desbloquear(qid) end
			end }
	end
	if #ops > 1 then
		local sig = cual % #ops + 1
		s.otra = { texto = otraForma(ops[sig]), alClic = function() F.cadenaVista[id] = sig end }
	end
	-- Nada repetido: la cadena dice lo de las misiones (Origen.lua marca su fila con .cat)
	for i = #f.secciones, 1, -1 do
		local x = f.secciones[i]
		if x.clave == "quest" then
			table.remove(f.secciones, i)
		elseif x.clave == "origen" then
			-- (y la del bando: la insignia de arriba ya lo dice y sus zonas son las de la cadena)
			for j = #x.filas, 1, -1 do
				local c = x.filas[j].cat
				if c == "mision" or c == "serie" or c == "bando" then table.remove(x.filas, j) end
			end
			x.total = #x.filas
			if #x.filas == 0 then table.remove(f.secciones, i) end
		end
	end
	-- (la primera de todas: lo que queda de «Cómo se consigue», otras formas que no son misiones, va después)
	table.insert(f.secciones, 1, s)
	-- Arriba, en la línea de abajo del nombre: «Recompensa de misión · nivel N»
	local da = op.pasos[#op.pasos]
	f.subtitulo = unir(L["Recompensa de misión"], da and da.nivel and format(L["nivel %d"], da.nivel) or nil, f.subtitulo)
	-- y si te sirve (N.Equipo, Alfa_Builds): «Mejora +12 % para Armas»
	local E = N.Equipo
	if E and E.EsMejora and E.Rama and E.TextoGanancia and (not E.Activo or E.Activo()) then
		local ok, si, _, pct = N.Intentar("enciclopedia.mejora", E.EsMejora, id)
		if ok and si and pct then
			local _, rama = E.Rama()
			local gana = E.TextoGanancia(pct)
			if gana and rama then table.insert(f.insignias, 1, { format(L["Mejora %s para %s"], gana, rama), "exito" }) end
		end
	end
	return op
end

-- 1.8.1 (punto 9): un objeto de Forever que el juego conoce y nadie ha visto salir de ningún lado (el saco de dormir):
-- su ficha con lo que sí se sabe (lo que hace, del juego) y «aún no sé de dónde sale». Al verlo salir de una misión,
-- Alfa lo aprende (Alfa_Nucleo/Aprende.lua) y esta ficha ya trae sus fuentes.
function F.ObjetoSinFuente(id)
	local C = Base()
	local r = C and C.DelJuego and C.DelJuego(id)
	if not r then return nil end
	local f = nueva("item", id)
	f.icono = { objeto = id, calidad = r.calidad }
	f.titulo = M.Nombre("item", id)
	local cr, cg, cb = M.ColorCalidad(r.calidad)
	f.color = cr and { cr, cg, cb } or nil
	f.sobre = tipoTexto("item", r.clase, r.subclase)
	f.insignias[#f.insignias + 1] = { L["Aún no sé de dónde sale"], "neutro" }
	local hace
	local CI = rawget(_G, "C_Item")
	if type(CI) == "table" and CI.GetItemSpell then
		local ok, nombre = pcall(CI.GetItemSpell, id)
		if ok then hace = N.Texto(nombre) end
	end
	if hace then f.datos = { titulo = L["Lo que sabe Alfa"], filas = { { L["Al usarlo"], hace } } } end
	f.nota = L["Si lo consigues de una misión, Alfa lo aprende y se lo cuenta a tu manada."]
	f.acciones.vincular = function() return F.Vincular("item", id) end
	return f
end

function F.Objeto(id)
	local C = Base()
	local rec = C and C.Item(id)
	if not rec then return F.ObjetoSinFuente(id) end
	local kind = rec.kind or "item"
	local f = nueva(kind, id)
	local cls, sb, iv, rq, il, allow, dbrec = M.Cat.DatosRapidos(id, kind)
	local req = rq or rec.reqLevel
	f.icono = { objeto = id, calidad = rec.quality }
	f.titulo = rec.name
	local r, g, b = M.ColorCalidad(rec.quality)
	f.color = r and { r, g, b } or nil
	f.sobre = tipoTexto(kind, cls, sb)
	local partes = {}
	local ranura = iv and iv > 0 and M.Cat.NombreRanura(iv)
	if ranura then partes[#partes + 1] = ranura end
	if il and il > 0 then partes[#partes + 1] = format(L["Nivel de objeto %d"], il) end
	if req and req > 1 then partes[#partes + 1] = format(L["Requiere nivel %d"], req) end
	if rec.reqSkill then
		partes[#partes + 1] = format(L["Requiere %s (%d)"], M.NombreProfesion(rec.reqSkill), rec.reqSkillRank or 1)
	end
	f.subtitulo = unir(unpack(partes))

	-- Insignias: lo que tienes, si te sirve, si ya no se consigue.
	if rec.status == "retired" then f.insignias[#f.insignias + 1] = { L["Ya no se consigue"], "peligro" }
	elseif rec.status == "nosource" and not M.SabidoAparte(id) then f.insignias[#f.insignias + 1] = { L["Sin fuente conocida"], "neutro" } end
	local tienes = N.Cliente.CuantosObjetos and N.Cliente.CuantosObjetos(id, true)
	if type(tienes) == "number" and tienes > 0 then f.insignias[#f.insignias + 1] = { format(L["Tienes %d"], tienes), "exito" } end
	-- ¿Te sirve? N.Equipo (Alfa_Builds) decide por clase, armadura y armas.
	local E = N.Equipo
	if dbrec and (cls == 2 or cls == 4) and iv and iv > 0 and E and E.Usable then
		local ok, puede, motivo, desde = pcall(E.Usable, dbrec)
		if ok then
			local herramienta = cls == 2 and (sb == 20 or sb == 14)
			local si = (puede or herramienta or motivo == "skill") and not (type(desde) == "number" and desde > M.MiNivel())
			f.insignias[#f.insignias + 1] = si and { L["Puedes usarlo"], "exito" } or { L["No lo puedes usar todavía"], "aviso" }
		end
	end
	if dbrec and dbrec.unique then f.insignias[#f.insignias + 1] = { L["Único"], "neutro" } end
	f.datos = estadisticas(dbrec)
	-- Monturas y mascotas: si ya la tienes y qué pide (Coleccion.lua).
	if (kind == "mount" or kind == "pet") and M.Col then M.Col.Enriquecer(f, rec, kind, id) end

	N.Respiro() -- (1.9.1, 26)
	-- De dónde sale (M.Lk ordena: lo que puedes primero, lo más cerca).
	local lista = {}
	local L2 = Lk()
	if L2 and L2.Sources then
		local ok, l = N.LlamarCediendo(L2.Sources, kind, id)
		if ok and type(l) == "table" then lista = l end
	end
	local grupos = {}
	for _, fr in ipairs(lista) do
		N.Respiro()
		local fl, clave = filaFuente(fr, kind, id)
		if fl then
			grupos[clave] = grupos[clave] or {}
			grupos[clave][#grupos[clave] + 1] = fl
		end
	end
	for _, d in ipairs(SECCIONES_OBJETO) do
		local filas = grupos[d[1]]
		if filas then
			-- El botín, por probabilidad (lo que puedes hacer, primero).
			if d[1] == "drop" or d[1] == "instancia" or d[1] == "object" or d[1] == "pesca" or d[1] == "container" then
				local pos = {}
				for k, fl in ipairs(filas) do pos[fl] = k end
				sort(filas, function(a, b)
					if (a.tenue or false) ~= (b.tenue or false) then return not a.tenue end
					if (a.orden or 0) ~= (b.orden or 0) then return (a.orden or 0) < (b.orden or 0) end
					return pos[a] < pos[b]
				end)
			end
			-- 1.5.5 (H2): con muchos comerciantes, los más cercanos a la vista y «y N más» (M.Lk:
			-- lista.vendedoresOcultos) que los arma todos al pedirlos.
			local extra
			local ocultos = d[1] == "vendor" and tonumber(lista.vendedoresOcultos) or 0
			if ocultos > 0 then
				extra = { ocultas = ocultos, cuenta = #filas + ocultos, visibles = #filas,
					alMas = function() if L2.VerTodosVendedores then L2.VerTodosVendedores(kind, id) end end }
			end
			seccion(f, d[1], d[2], filas, extra)
		end
	end
	N.Respiro() -- (1.9.1, 26)
	-- 1.3.8: cómo se consigue y de qué facción es (Origen.lua): sus insignias y su sección, primero.
	if M.Origen then
		local okO, e = N.LlamarCediendo(M.Origen.Ficha, f, kind, id, rec, lista)
		if not okO then N.Error(e) end
	end
	N.Respiro() -- (1.9.1, 26)
	-- 1.8.1 (punto 7): la cadena de misiones (después de Origen: le quita lo que ella ya dice)
	local cadena = F.Cadena(f, id)

	N.Respiro() -- (1.9.1, 26)
	-- Lo que se sabe al revés (cuando el índice está listo).
	if I.Listo("objetos") then
		local dentro = {}
		for _, v in ipairs(I.Contiene(id)) do
			local oid, p = M.Desempacar(v)
			local fl = filaObjeto(oid, nil, M.Porcentaje(p))
			fl.orden = -(p or 0)
			dentro[#dentro + 1] = fl
		end
		sort(dentro, function(a, b) return (a.orden or 0) < (b.orden or 0) end)
		seccion(f, "contiene", L["Lo que hay dentro"], dentro)
	else
		f.nota = L["Preparando lo que contiene… la ficha se completa sola."]
	end
	if I.Listo("misiones") then
		local empieza = {}
		for _, q in ipairs(I.EmpiezaItem(id)) do empieza[#empieza + 1] = filaMision(q) end
		seccion(f, "empieza", L["Empieza una misión"], empieza)
		local piden = {}
		for _, q in ipairs(I.PideItem(id)) do N.Respiro() piden[#piden + 1] = filaMision(q) end
		seccion(f, "pide", L["Lo piden estas misiones"], piden)
	end

	N.Respiro() -- (1.9.1, 26)
	-- Lo mejor para ti: la mejor fuente (lo que puedes, lo más cerca).
	local mejor
	if L2 and L2.BestSource then mejor = L2.BestSource(lista) end
	if mejor then
		local fl = filaFuente(mejor, kind, id)
		if fl then f.mejor = { sobre = L["Lo mejor para ti"], titulo = fl.titulo, texto = unir(fl.texto, fl.valor, fl.viaje), ir = fl.ir, icono = fl.icono and fl.icono.ic } end
		-- (1.8.1: lo mejor es una misión y la cadena ya la dice, con su botón)
		if cadena and mejor.type == "quest" then f.mejor = nil end
	end

	f.acciones.guiar = (mejor or F.EsRecoleccion(kind, id)) and function(dueno) return F.Guiar(kind, id, mejor, dueno, true) end or nil
	f.acciones.mapa = puntosDe(f.secciones)
	-- "Quiero este objeto" tiene un botón: Agregar a Mis planes (Alfa_Rutas,
	-- una meta "conseguir este objeto" en tu plan de ahora). Agregar a mi
	-- ruta (un tramo de la ruta que armas en la página Ruta, que manda a
	-- elegir el objeto aquí) sale solo si ya tienes una ruta, o si no hay
	-- Mis planes: sin ruta crearía una que no pediste.
	local P = rawget(_G, "AlfaPlanes")
	local conPlanes = type(P) == "table" and type(P.AgregarObjeto) == "function"
	if conPlanes then
		f.acciones.plan = function() return P.AgregarObjeto(id) end
	end
	if type(AlfaRuta) == "table" and type(AlfaRuta.AgregarObjeto) == "function" and (not conPlanes or tienesRuta()) then
		f.acciones.ruta = function() return AlfaRuta.AgregarObjeto(id) end
		f.acciones.rutaAyuda = L["Un tramo más en la ruta que armas en Misiones: Alfa elige el camino para conseguirlo."]
	end
	-- 1.2.9: a la lista de compras de Alfa_Comercio (si está).
	local C = rawget(_G, "AlfaComercio")
	if type(C) == "table" and type(C.Lista) == "table" and type(C.Lista.Agregar) == "function" then
		f.acciones.compra = function() return C.Lista.Agregar(id, 1) end
		-- 1.4.3 (UX-B13): cuántas ya pediste (el botón lo dice).
		f.acciones.compraCuantas = function()
			local metas = type(C.Lista.Metas) == "function" and C.Lista.Metas() or nil
			for _, m in ipairs(type(metas) == "table" and metas or {}) do
				if type(m) == "table" and m.id == id and not m.oficio then return tonumber(m.n) or 1 end
			end
			return 0
		end
	end
	f.acciones.vincular = function() return F.Vincular("item", id) end
	return f
end

---------------------------------------------------------------------------
-- PNJ y raros
---------------------------------------------------------------------------
local function filasLugares(lista, nombre, icono, kind, id)
	local out = {}
	for _, r in ipairs(lista) do
		if r.map and r.x then
			local fl = { icono = { ic = "ic-mapa", tono = "acento" }, titulo = M.Zona(r.map) or L["Zona sin nombre"],
				texto = unir(M.Coords(r.x, r.y), r.travel and viaje(r.travel) or nil), punto = punto(r.map, r.x, r.y, r.f, nombre, icono),
				tenue = r.hostile or nil, guia = r.guideable and { kind = kind, id = id, fila = r } or nil, ir = { kind = "zone", id = r.map } }
			out[#out + 1] = fl
		end
	end
	return out
end

local function filasVende(id)
	local C = Base()
	local out = {}
	for _, oid in ipairs(I.Vende(id)) do
		local rec = C.Item(oid)
		local precio, limitado
		for _, s in ipairs(rec and rec.sources or {}) do
			if s.type == "vendor" and s.npc == id then precio, limitado = s.cost, s.limited end
		end
		local fl = filaObjeto(oid, limitado and L["pocas unidades, se reabastece con el tiempo"] or nil, precio and precio > 0 and N.Dinero(precio, true) or nil)
		out[#out + 1] = fl
	end
	sort(out, function(a, b) return (a.titulo or "") < (b.titulo or "") end)
	return out
end

local function filasSuelta(lista, ref)
	local out = {}
	for _, v in ipairs(lista) do
		local oid, p = M.Desempacar(v)
		local fl = filaObjeto(oid, ref and vistoTexto(ref, oid) or nil, M.Porcentaje(p))
		fl.orden = -(p or 0)
		out[#out + 1] = fl
	end
	sort(out, function(a, b)
		if (a.orden or 0) ~= (b.orden or 0) then return (a.orden or 0) < (b.orden or 0) end
		return (a.titulo or "") < (b.titulo or "")
	end)
	return out
end

-- 1.7.0 (M7): todo lo que suelta una criatura (Alfa_Datos_Botin: AlfaDatos.SueltaConLoVisto), no solo
-- lo que sale al revés de «quién suelta cada objeto»: cada objeto con su %, cuántos deja, lo que vale
-- y lo que viste tú; lo que cae al azar, por calidad; su piel y lo que se le roba; y, al matarla,
-- lo que deja. El paquete se carga aquí (nunca en combate: entonces se dice y llega al salir).
local CALIDAD = { [0] = L["Gris al azar"], L["Blanco al azar"], L["Verde al azar"], L["Azul al azar"], L["Morado al azar"], L["Naranja al azar"] }
local function valorDe(id)
	local C = rawget(_G, "AlfaComercio")
	if not (type(C) == "table" and type(C.Valor) == "function") then return nil end
	local ok, v = pcall(C.Valor, id)
	return ok and type(v) == "table" and tonumber(v.neto) and v.neto > 0 and v.neto or nil
end
local function filaBotin(o, ref, pct)
	local a, b = tonumber(o.min) or 1, tonumber(o.max) or 1
	local cuantos = b > 1 and (a == b and format("×%d", a) or format("×%d-%d", a, b)) or nil
	local valor = not o.mision and valorDe(o.id) or nil
	local visto = type(o.visto) == "table" and (o.visto.k or 0) > 0 and cuantoSeVio(o.visto.n, o.visto.k, o.visto.lobos)
		or (ref and vistoTexto(ref, o.id)) or nil
	local p = pct or (AD().PctBotin and AD().PctBotin(o)) or o.pct
	return filaObjeto(o.id, unir(o.mision and L["de misión"] or nil, cuantos, valor and format(L["vale %s"], N.Dinero(valor, true)) or nil, visto),
		M.Porcentaje(p))
end
local function seccionesBotin(f, id)
	local D = AD()
	if not (D and D.SueltaConLoVisto) then return false end
	if not (D.BotinListo and D.BotinListo()) and not D.CargarBotin() then
		if D.MotivoBotin and D.MotivoBotin() == "COMBATE" then
			f.nota = L["Todo lo que suelta llega al salir de la pelea."]
			D.ConBotin("enciclopedia.ficha", function() if M.V and M.V.RehacerFicha then M.V.RehacerFicha() end end)
		end
		return false
	end
	local r = D.SueltaConLoVisto(id)
	if not r then return false end
	local filas = {}
	for _, o in ipairs(r.objetos) do N.Respiro() filas[#filas + 1] = filaBotin(o, nil) end
	seccion(f, "suelta", L["Suelta"], filas)
	local azar = {}
	for _, m in ipairs(r.mundo or {}) do
		azar[#azar + 1] = { icono = { ic = "ic-bolsas", tono = "acento" }, titulo = CALIDAD[m.calidad] or CALIDAD[2],
			texto = (m.nivelMax or 0) > 0 and (m.nivelMin == m.nivelMax and format(L["Nivel %d"], m.nivelMax) or format(L["de nivel %d a %d"], m.nivelMin, m.nivelMax)) or nil,
			valor = M.Porcentaje(m.pct) }
	end
	seccion(f, "azar", L["Además, al azar (como casi todas de su nivel)"], azar)
	local piel = {}
	for _, o in ipairs(r.desuello or {}) do N.Respiro() piel[#piel + 1] = filaBotin(o, nil, o.pct) end
	seccion(f, "desuello", L["Al desollarla"], piel)
	-- (lo que se roba, solo a quien puede robar)
	local okC, _, clase = false, nil, nil
	if UnitClass then okC, _, clase = pcall(UnitClass, "player") end
	if okC and N.Leer(clase) == "ROGUE" then
		local robo = {}
		for _, o in ipairs(r.robo or {}) do robo[#robo + 1] = filaBotin(o, nil, o.pct) end
		seccion(f, "robo", L["Al robarle"], robo)
	end
	-- Al matarla: el promedio y sus monedas (aprox.: las bases), y cuántos cuerpos llevas.
	local datos = {}
	local pm = D.PorMuerte and D.PorMuerte(id)
	if pm and pm.total >= 1 then datos[#datos + 1] = { L["Deja en promedio"], "~" .. N.Dinero(pm.total, true) } end
	if r.oro and (r.oro.max or 0) > 0 then
		datos[#datos + 1] = { L["En monedas"], r.oro.min == r.oro.max and N.Dinero(r.oro.max, true)
			or (N.Dinero(r.oro.min or 0, true) .. " - " .. N.Dinero(r.oro.max, true)) }
	end
	if (r.lobos or 0) > 0 and (r.juntos or 0) > 0 then datos[#datos + 1] = { L["Cuerpos abiertos por tu hermandad"], tostring(r.juntos) }
	elseif (r.vistos or 0) > 0 then datos[#datos + 1] = { L["Cuerpos que abriste"], tostring(r.vistos) } end
	if #datos > 0 then f.alMatar = datos end
	if #filas > 0 or #azar > 0 or #piel > 0 then
		f.nota = L["Los % son aproximados: de los datos de Alfa y de lo que viste tú."]
	end
	return #filas > 0
end
F.SeccionesBotin = seccionesBotin

-- 1.5.0: el historial de raros de tu reino (solo se lee: M.Base.HistorialRaros).
local function ultimaVez(kind, id)
	local h = M.Base.HistorialRaros()
	local e = type(h) == "table" and h[(kind == "treasure" and "treasure:" or "rare:") .. tostring(id)]
	if not (type(e) == "table" and e.t) then return nil end
	local ahora = N.Cliente.Ahora and N.Cliente.Ahora() or time()
	local hace = max(0, ahora - e.t)
	local cuando
	if hace < 3600 then cuando = format(L["hace %d min"], max(1, floor(hace / 60)))
	elseif hace < 86400 then cuando = format(L["hace %d h"], floor(hace / 3600))
	else cuando = N.Plural(floor(hace / 86400), L["hace %d día"], L["hace %d días"]) end
	return cuando, e
end

function F.Pnj(id, kindPedido)
	local C = Base()
	local npc = C and C.Npc(id)
	-- 1.7.0 (M7): una de Forever que Alfa no tiene en sus datos, pero de la que ya viste el botín (o
	-- la tienes en el blanco: M.nombresPnj): su ficha corta en vez de «Sin datos».
	if not npc then
		local D = AD()
		local ok, r = false, nil
		if D and D.SueltaConLoVisto then ok, r = pcall(D.SueltaConLoVisto, id) end
		if not (ok and r) and not M.nombresPnj[id] then return nil end
		npc = { id = id, name = M.Nombre("npc", id), spawns = {}, roles = {} }
	end
	local kind = npc.rare and "rare" or (kindPedido == "rare" and "rare" or "npc")
	local f = nueva(kind, id)
	f.icono = { ic = npc.rare and "ic-raros" or (npc.boss and "ic-mazmorra" or "ic-personajes"), tono = npc.rare and "raro" or (npc.boss and "mazmorra" or "acento") }
	f.titulo, f.color = npc.name, "pnj"
	f.sobre = npc.boss and L["Jefe"] or npc.rare and (npc.elite and L["Raro élite"] or L["Raro"]) or npc.elite and L["Élite"] or L["PNJ"]
	local inst = npc.instance and C.Instance(npc.instance)
	f.subtitulo = unir(nivelTexto(npc.level, npc.levelMax), M.NombreBando(npc.faction), inst and inst.name,
		not N.espanol and npc.subName or nil)
	local mio = M.MiBando()
	if npc.faction and npc.faction ~= "AH" and mio and not npc.faction:find(mio, 1, true) then
		f.insignias[#f.insignias + 1] = { L["De la otra facción"], "aviso" }
	end
	for _, rol in ipairs(npc.roles or {}) do
		local n = M.NombreRol(rol)
		if n and #f.insignias < 5 then f.insignias[#f.insignias + 1] = { n, "acento" } end
	end

	N.Respiro() -- (1.9.1, 26)
	-- 1.7.0 (M7): primero lo que suelta (es lo que se pregunta de una criatura); debajo, dónde hay más.
	local conBotin = seccionesBotin(f, id)

	N.Respiro() -- (1.9.1, 26)
	-- Dónde está (M.Lk lo ordena por lo cerca que te queda).
	local lugares = {}
	local L2 = Lk()
	if L2 and L2.Sources then
		local ok, l = N.LlamarCediendo(L2.Sources, kind, id)
		if ok and type(l) == "table" then lugares = l end
	end
	local icono = npc.rare and "map:rare" or "map:target"
	local filas = filasLugares(lugares, npc.name, icono, kind, id)
	if #filas > 0 then
		local primero = filas[1]
		f.mejor = { sobre = L["Lo más cerca de ti"], titulo = primero.titulo, texto = primero.texto, icono = "ic-mapa", punto = primero.punto }
		seccion(f, "lugares", L["Dónde está"], filas)
	elseif inst then
		seccion(f, "lugares", L["Dónde está"], { { icono = { ic = "ic-mazmorra", tono = "mazmorra" }, titulo = inst.name,
			texto = L["Dentro de la mazmorra"], ir = { kind = "instance", id = inst.key } } })
	end

	-- 1.5.7 (oficios, C1; integración): un cazador ve lo que su mascota aprende al domar esta
	-- bestia (Alfa_Builds/Domar.lua). Solo con los datos de Alfa ya cargados: la ficha no los pide.
	local ensena = rawget(_G, "AlfaBuilds")
	ensena = type(ensena) == "table" and type(ensena.LoQueEnsena) == "function" and ensena.LoQueEnsena or nil
	local D = AD()
	local okClase, _, clase = false, nil, nil
	if ensena and UnitClass then okClase, _, clase = pcall(UnitClass, "player") end
	if ensena and okClase and N.Leer(clase) == "HUNTER" and D and type(D.Listo) == "function" and D.Listo() then
		local ok, lista = pcall(ensena, id)
		local filas = {}
		for _, h in ipairs(ok and type(lista) == "table" and lista or {}) do
			if type(h) == "table" and h.nombre then
				filas[#filas + 1] = { icono = { ic = "ic-talentos", tono = "acento" }, titulo = h.nombre,
					texto = h.rango and format(L["Rango %d"], h.rango) or nil }
			end
		end
		seccion(f, "domar", L["Al domarla, tu mascota aprende"], filas)
	end

	N.Respiro() -- (1.9.1, 26)
	-- Si es raro: la última vez que lo vieron en este reino.
	if kind == "rare" then
		local cuando, e = ultimaVez("rare", id)
		if cuando then
			f.datos = { titulo = L["Visto por última vez"], filas = { { L["Cuándo"], cuando }, e.map and { L["Dónde"], M.Lugar(e.map, e.x, e.y) or "?" } or nil } }
		end
	end

	if f.alMatar then
		f.datos = f.datos or { titulo = L["Al matarla"], filas = {} }
		for _, x in ipairs(f.alMatar) do f.datos.filas[#f.datos.filas + 1] = x end
		f.alMatar = nil
	end

	if I.Listo("objetos") then
		seccion(f, "vende", L["Vende"], filasVende(id))
		local suelta = not conBotin and I.Suelta(id) or {}
		if #suelta > 0 then
			seccion(f, "suelta", L["Suelta"], filasSuelta(suelta, id))
			conBotin = true
		end
	elseif not conBotin then
		f.nota = f.nota or L["Preparando lo que vende y suelta… la ficha se completa sola."]
	end
	N.Respiro() -- (1.9.1, 26)
	-- El botín destacado de un raro (el Codex lo trae aunque el índice no esté).
	if not conBotin and npc.loot and #npc.loot > 0 then
		local filas2 = {}
		for k = 1, #npc.loot do filas2[k] = filaObjeto(npc.loot[k]) end
		seccion(f, "suelta", L["Suelta"], filas2)
	end
	if I.Listo("misiones") then
		local da, recibe, matar = {}, {}, {}
		for _, q in ipairs(I.DaNpc(id)) do N.Respiro() da[#da + 1] = filaMision(q) end
		for _, q in ipairs(I.RecibeNpc(id)) do N.Respiro() recibe[#recibe + 1] = filaMision(q) end
		for _, q in ipairs(I.PideMatar(id)) do matar[#matar + 1] = filaMision(q) end
		seccion(f, "da", L["Misiones que da"], da)
		seccion(f, "recibe", L["Misiones que recibe"], recibe)
		seccion(f, "matar", L["Misiones que piden derrotarlo"], matar)
	end

	F.UnoDeEstos(f, id)
	f.acciones.guiar = #filas > 0 and function(dueno) return F.Guiar(kind, id, nil, dueno) end or nil
	f.acciones.mapa = puntosDe(f.secciones)
	return f
end

-- 1.5.0 (C21): los que salen «uno de estos» (pool de las bases): en el mismo
-- lugar aparece uno de los del grupo, no todos a la vez. ref: PNJ > 0, objeto < 0.
function F.UnoDeEstos(f, ref)
	local D = AD()
	local ok, p = false, nil
	if D and D.Pool then ok, p = pcall(D.Pool, ref) end
	if not (ok and type(p) == "table" and type(p.miembros) == "table" and #p.miembros > 1) then return end
	local filas = {}
	for _, otro in ipairs(p.miembros) do
		if otro ~= ref and #filas < 12 then
			local kind = otro > 0 and "npc" or "object"
			local oid = otro > 0 and otro or -otro
			filas[#filas + 1] = { icono = { ic = otro > 0 and "ic-personajes" or "ic-recoleccion", tono = "acento" },
				titulo = M.Nombre(kind, oid), color = otro > 0 and "pnj" or nil, ir = { kind = kind, id = oid } }
		end
	end
	local s = seccion(f, "pool", L["Sale uno de estos"], filas)
	if s then
		s.cuenta = p.tope and p.tope > 1 and format(L["%d a la vez"], p.tope) or nil
		f.insignias[#f.insignias + 1] = { L["Uno de varios"], "neutro" }
	end
end

---------------------------------------------------------------------------
-- Objetos del mundo y tesoros (cofres, vetas, bancos de peces)
---------------------------------------------------------------------------
function F.Cosa(id, kindPedido)
	local C = Base()
	local obj = C and C.Object(id)
	if not obj then return nil end
	local kind = obj.treasure and "treasure" or (kindPedido or "object")
	local f = nueva(kind, id)
	local pez = esPesca(id)
	f.icono = { ic = obj.treasure and "ic-raros" or (pez and "ic-pesca" or "ic-recoleccion"), tono = obj.treasure and "raro" or "acento" }
	f.titulo = obj.name
	f.sobre = obj.treasure and L["Tesoro"] or (pez and L["Banco de peces"] or L["Objeto del mundo"])
	local lugares = {}
	local L2 = Lk()
	if L2 and L2.Sources then
		local ok, l = pcall(L2.Sources, kind == "treasure" and "treasure" or "object", id)
		if ok and type(l) == "table" then lugares = l end
	end
	local filas = filasLugares(lugares, obj.name, obj.treasure and "map:treasure" or "map:loot", kind == "treasure" and "treasure" or "object", id)
	if #filas > 0 then
		f.mejor = { sobre = L["Lo más cerca de ti"], titulo = filas[1].titulo, texto = filas[1].texto, icono = "ic-mapa", punto = filas[1].punto }
		seccion(f, "lugares", L["Dónde está"], filas)
	end
	local da = {}
	if I.Listo("objetos") then
		da = filasSuelta(I.Da(id), -id)
	elseif obj.loot and #obj.loot > 0 then
		for k = 1, #obj.loot do da[k] = filaObjeto(obj.loot[k]) end
		f.nota = L["Preparando lo que da… la ficha se completa sola."]
	end
	seccion(f, "da", pez and L["Lo que se pesca aquí"] or L["Lo que da"], da)
	if I.Listo("misiones") then
		local qs = {}
		for _, q in ipairs(I.DaObjeto(id)) do qs[#qs + 1] = filaMision(q) end
		seccion(f, "misiones", L["Misiones que empiezan aquí"], qs)
	end
	if kind == "treasure" then
		local cuando, e = ultimaVez("treasure", id)
		if cuando then f.datos = { titulo = L["Visto por última vez"], filas = { { L["Cuándo"], cuando }, e.map and { L["Dónde"], M.Lugar(e.map, e.x, e.y) or "?" } or nil } } end
	end
	F.UnoDeEstos(f, -id)
	f.acciones.guiar = #filas > 0 and function() return F.Guiar(kind == "treasure" and "treasure" or "object", id) end or nil
	f.acciones.mapa = puntosDe(f.secciones)
	return f
end

---------------------------------------------------------------------------
-- Misiones
---------------------------------------------------------------------------
local function quienPara(q)
	local L2 = Lk()
	local ok, para = pcall(L2.QuestFor, q)
	if not (ok and type(para) == "table") then return nil end
	local partes = {}
	for _, r in ipairs(para.races or {}) do partes[#partes + 1] = M.RAZAS[r] or r end
	for _, c in ipairs(para.classes or {}) do partes[#partes + 1] = M.NombreClase(c) end
	if #partes == 0 then return nil end
	return format(L["Solo %s"], concat(partes, ", "))
end

-- Quién da o recibe una misión (PNJ u objeto), en su lugar más cercano a ti;
-- los del otro bando, atenuados.
local function filasExtremo(ext, tipo)
	local C, L2 = Base(), Lk()
	local out = {}
	if type(ext) ~= "table" then return out end
	local desde = M.Aqui()
	local p = L2 and L2.PlayerInfo and L2.PlayerInfo()
	local icono = tipo == "start" and "ic-misiones" or "ic-exito"
	local function agregarFila(kind, ent)
		if not ent then return end
		local s, t
		if L2 and L2.Nearest and ent.spawns then s, t = L2.Nearest(ent.spawns, desde, true) end
		local otro = kind == "npc" and ent.faction and p and L2.SideOK and not L2.SideOK(ent.faction, p)
		out[#out + 1] = { icono = { ic = kind == "npc" and icono or "ic-recoleccion", tono = "oro" }, titulo = ent.name, color = kind == "npc" and "pnj" or nil,
			texto = unir(otro and L["De la otra facción"] or nil, s and M.Lugar(s.map, s.x, s.y) or nil, t and viaje(t) or nil),
			tenue = otro or nil, ir = { kind = kind, id = ent.id },
			punto = s and punto(s.map, s.x, s.y, s.f, ent.name, ICONO_MAPA[tipo], s.z) or nil }
	end
	for _, n in ipairs(ext.npc or {}) do agregarFila("npc", C.Npc(n)) end
	for _, o in ipairs(ext.object or {}) do agregarFila("object", C.Object(o)) end
	local pos = {}
	for k, fl in ipairs(out) do pos[fl] = k end
	sort(out, function(a, b)
		if (a.tenue or false) ~= (b.tenue or false) then return not a.tenue end
		return pos[a] < pos[b]
	end)
	return out
end

-- Misiones previas sin hacer (todas las de `pre` y una de `preAny`).
local function previasAbiertas(q)
	local Cp = N.Cliente
	for _, p in ipairs(q.pre or {}) do
		if not Cp.MisionHecha(p) then return true end
	end
	local any = q.preAny or {}
	if #any > 0 then
		for _, p in ipairs(any) do if Cp.MisionHecha(p) then return false end end
		return true
	end
	return false
end

local OBJETIVO_TEXTO = {
	kill = L["Derrota a %s"], item = L["Consigue %s"], object = L["Usa %s"], talk = L["Habla con %s"],
}

-- 1.3.7: la experiencia de una misión a tu nivel, como la da el juego: toda
-- hasta 5 niveles arriba de la misión, luego 80/60/40/20 % y 10 % desde 10
-- arriba (M.Lk.Share, la regla del juego clásico), redondeada como el juego
-- (a 5, o a 50 arriba de 1000). -> xp | nil, gris
function F.XPTuya(q, nivel)
	if type(q) ~= "table" or type(q.xp) ~= "number" or q.xp <= 0 then return nil end
	nivel = nivel or M.MiNivel()
	local Lv = M.Lk
	local maximo = Lv.MAX_LEVEL()
	local gris = false
	local Cl = N.Cliente
	if type(q.level) == "number" and Cl and Cl.Trivial then
		local ok, g = pcall(Cl.Trivial, q.level, nivel)
		gris = ok and g == true
	end
	if nivel >= maximo then return 0, gris end
	local parte = 1
	if Lv and Lv.Share and type(q.level) == "number" then
		local ok, s = pcall(Lv.Share, nivel, q.level)
		if ok and type(s) == "number" then parte = s end
	end
	local xp = q.xp * parte
	local paso = xp >= 1000 and 50 or 5
	xp = floor(xp / paso + 0.5) * paso
	return max(paso, xp), gris
end

function F.Mision(id)
	local C = Base()
	local q = C and C.Quest(id)
	if not q then return nil end
	local f = nueva("quest", id)
	f.icono = { ic = "ic-misiones", tono = "oro" }
	f.titulo, f.color = q.title, "mision"
	f.sobre = L["Misión"]
	f.subtitulo = unir(q.level and format(L["Nivel %d"], q.level), q.minLevel and q.minLevel ~= q.level and format(L["desde el nivel %d"], q.minLevel) or nil,
		q.zone and M.Zona(q.zone) or nil)

	-- ¿La puedes tomar?
	local L2 = Lk()
	local hecha = N.Cliente.MisionHecha(id)
	local tienes = N.Cliente.EnMision and N.Cliente.EnMision(id)
	local R = type(AlfaRuta) == "table" and AlfaRuta or nil
	local bloqueada
	if hecha then f.insignias[#f.insignias + 1] = { L["Ya la hiciste"], "exito" }
	elseif tienes then f.insignias[#f.insignias + 1] = { L["En tu registro"], "acento" }
	else
		local why
		if L2 and L2.QuestBlock and L2.PlayerInfo then
			local ok, w = pcall(L2.QuestBlock, q, L2.PlayerInfo())
			why = ok and w or nil
		end
		if not why and previasAbiertas(q) then why = "pre" end
		-- Si no se puede, la ruta de Alfa lo explica mejor ("Antes: «...»",
		-- "Disponible a nivel 20"); decide la regla de M.Lk.QuestBlock.
		local texto = why and (POR_QUE[why] or L["Todavía no es para ti"]) or nil
		if why and R and type(R.Disponible) == "function" then
			local ok, si, porque = pcall(R.Disponible, id)
			if ok and si == false and type(porque) == "string" and porque ~= "" then texto = porque end
		end
		if why then
			f.insignias[#f.insignias + 1] = { texto, "aviso" }
			bloqueada = why ~= "faction" and why ~= "race" and why ~= "class" and why ~= "done"
		else
			f.insignias[#f.insignias + 1] = { L["Puedes tomarla"], "exito" }
		end
	end
	if R and not hecha and type(R.EnPlan) == "function" then
		local ok, en = pcall(R.EnPlan, id)
		if ok and en then f.insignias[#f.insignias + 1] = { L["En tu plan"], "acento", "ic-ruta" } end
	end
	local side = q.faction or (L2 and L2.QuestSide and L2.QuestSide(q))
	if side == "A" or side == "H" then f.insignias[#f.insignias + 1] = { M.NombreBando(side), "neutro" } end
	local para = quienPara(q)
	if para then f.insignias[#f.insignias + 1] = { para, "neutro" } end

	local datos = {}
	if q.xp and q.xp > 0 then
		datos[#datos + 1] = { L["Experiencia"], M.Miles(q.xp) }
		-- 1.3.7: lo que te da a ti, a tu nivel (más de 5 niveles arriba de la
		-- misión da menos), y si ya está gris.
		local tuya, gris = F.XPTuya(q)
		if tuya and not hecha then
			if tuya == 0 then
				datos[#datos + 1] = { L["A tu nivel"], L["Ya no da experiencia (estás en el nivel máximo)"] }
			elseif tuya < q.xp then
				datos[#datos + 1] = { L["A tu nivel"], format(L["%s (menos, porque ya la pasaste)"], M.Miles(tuya)) }
			else
				datos[#datos + 1] = { L["A tu nivel"], format(L["%s, completa"], M.Miles(tuya)) }
			end
		end
		if gris and not hecha then f.insignias[#f.insignias + 1] = { L["Gris para ti"], "neutro" } end
	end
	if q.repFaction and q.repStanding then
		datos[#datos + 1] = { L["Reputación necesaria"], unir(M.Nombre("faction", q.repFaction), M.NombreReputacion(q.repStanding)) }
	end
	if #datos > 0 then f.datos = { titulo = L["Datos"], filas = datos } end

	-- Quién la da y dónde se entrega.
	local da = filasExtremo(q.start, "start")
	for _, it in ipairs(q.start and q.start.item or {}) do da[#da + 1] = filaObjeto(it, L["Empieza al usar este objeto"]) end
	local entrega = filasExtremo(q["end"], "end")
	seccion(f, "da", L["Quién la da"], da)

	-- Qué hay que hacer.
	local obj = {}
	for _, o in ipairs(q.objectives or {}) do
		local nombre, ir, icono
		if o.type == "kill" and o.id then
			nombre, ir, icono = M.Nombre("npc", o.id), { kind = "npc", id = o.id }, { ic = "ic-personajes", tono = "peligro" }
		elseif o.type == "item" and o.id then
			nombre, ir, icono = M.Nombre("item", o.id), { kind = "item", id = o.id }, { objeto = o.id }
		elseif o.type == "object" and o.id then
			nombre, ir, icono = M.Nombre("object", o.id), { kind = "object", id = o.id }, { ic = "ic-recoleccion", tono = "acento" }
		elseif o.type == "talk" and o.id then
			nombre, ir, icono = M.Nombre("npc", o.id), { kind = "npc", id = o.id }, { ic = "ic-personajes", tono = "acento" }
		end
		local titulo
		if nombre and OBJETIVO_TEXTO[o.type] then
			titulo = format(OBJETIVO_TEXTO[o.type], nombre)
		else
			titulo = o.text or L["Completa el objetivo"]
			icono = icono or { ic = "ic-exito", tono = "acento" }
		end
		obj[#obj + 1] = { icono = icono, titulo = titulo, valor = o.count and o.count > 1 and ("\195\151" .. o.count) or nil, ir = ir,
			punto = o.map and punto(o.map, o.x, o.y, o.f, titulo, "map:target") or nil, texto = o.map and M.Lugar(o.map, o.x, o.y) or nil }
	end
	seccion(f, "objetivos", L["Qué hay que hacer"], obj)
	seccion(f, "entrega", L["Dónde se entrega"], entrega)

	local premios = {}
	for _, it in ipairs(q.rewards or {}) do premios[#premios + 1] = filaObjeto(it) end
	seccion(f, "premios", L["Recompensas"], premios)
	local elegir = {}
	for _, it in ipairs(q.choices or {}) do elegir[#elegir + 1] = filaObjeto(it) end
	seccion(f, "elegir", L["Eliges una"], elegir)

	-- Antes y después.
	local antes = {}
	for _, p in ipairs(q.pre or {}) do antes[#antes + 1] = filaMision(p, not N.Cliente.MisionHecha(p) and L["pendiente"] or nil) end
	if q.preAny and #q.preAny > 0 then
		for _, p in ipairs(q.preAny) do antes[#antes + 1] = filaMision(p, L["basta una de estas"]) end
	end
	seccion(f, "antes", L["Antes necesitas"], antes)
	local despues = {}
	local ok, sig = pcall(C.FollowUps, id)
	if ok and type(sig) == "table" then
		for _, s in ipairs(sig) do despues[#despues + 1] = filaMision(s.id) end
	end
	seccion(f, "despues", L["Después sigue"], despues)

	local giver = da[1]
	if giver and not hecha then
		f.mejor = { sobre = L["Para empezar"], titulo = giver.titulo, texto = giver.texto, icono = "ic-misiones", punto = giver.punto, ir = giver.ir }
	end
	f.acciones.guiar = not hecha and (#da > 0 or #entrega > 0) and function() return F.Guiar("quest", id) end or nil
	f.acciones.mapa = puntosDe(f.secciones)
	f.acciones.vincular = function() return F.Vincular("quest", id) end
	-- Cerrar mis misiones (el plan de Alfa_Rutas que las termina y entrega):
	-- agregarla o quitarla, y qué falta para tomarla.
	if R and not hecha and type(R.AgregarMision) == "function" then
		local okP, enPlan = pcall(function() return type(R.EnPlan) == "function" and R.EnPlan(id) end)
		enPlan = okP and enPlan
		if enPlan and type(R.QuitarMision) == "function" then
			f.acciones.ruta, f.acciones.rutaTexto = function() return R.QuitarMision(id) end, L["Quitar de Terminar mis misiones"]
		elseif not enPlan then
			f.acciones.ruta, f.acciones.rutaTexto = function() return R.AgregarMision(id) end, L["Agregar a Terminar mis misiones"]
			f.acciones.rutaAyuda = L["Entra en el plan que termina y entrega tus misiones por el camino más corto, con lo que pide antes."]
		end
	end
	if R and bloqueada and type(R.Desbloquear) == "function" then
		f.acciones.desbloquear = function() return R.Desbloquear(id) end
	end
	return f
end

---------------------------------------------------------------------------
-- Zonas
---------------------------------------------------------------------------
local ROL_ICONO = { flightmaster = "map:flightmaster", innkeeper = "map:inn", banker = "map:bank", auctioneer = "map:auction",
	repair = "map:repair", stablemaster = "map:stable", battlemaster = "map:battlemaster", spirithealer = "map:ankh",
	weapon = "map:trainer-weapon", trainer = "map:trainer-profession" }

-- 1.7.1: los enemigos de una zona: primero los que puedes cazar, los de tu nivel antes que los fáciles.
local TOPE_ZONA = 50
local function filasEnemigos(zona)
	local D, nivel = AD(), M.MiNivel()
	local t = {}
	for _, e in ipairs(zona.enemigos) do
		N.Respiro()
		local info = D.Info and D.Info(e.id)
		local lo = info and info.nivelMin or 0
		local alto = D.Alto and D.Alto(e.id) and true or false
		t[#t + 1] = { e = e, info = info, alto = alto, lejos = math.abs(lo - nivel) }
	end
	sort(t, function(a, b)
		if a.alto ~= b.alto then return not a.alto end
		if a.lejos ~= b.lejos then return a.lejos < b.lejos end
		if a.e.n ~= b.e.n then return a.e.n > b.e.n end
		return a.e.id < b.e.id
	end)
	local out = {}
	for k = 1, min(#t, TOPE_ZONA) do
		N.Respiro()
		local x = t[k]
		local r = x.info and x.info.rango or 0
		out[k] = { icono = { ic = r == 2 and "ic-raros" or r == 4 and "ic-raros" or "ic-personajes", tono = (r == 2 or r == 4) and "raro" or "acento" },
			titulo = M.Nombre("npc", x.e.id), color = "pnj", tenue = x.alto or nil,
			texto = unir(x.info and x.info.nivelMin > 0 and nivelTexto(x.info.nivelMin, x.info.nivelMax) or nil,
				format(L["%d en la zona"], x.e.n), (r == 1 or r == 2) and L["élite"] or nil, x.alto and L["muy fuerte para ti"] or nil),
			valor = (x.e.deja or 0) >= 1 and "~" .. N.Dinero(x.e.deja, true) or nil, ir = { kind = "npc", id = x.e.id } }
	end
	return out
end

function F.Zona(id)
	local C = Base()
	local z = C and C.Zone(id)
	local nombre = M.Zona(id) or (z and z.name)
	if not nombre then return nil end
	local f = nueva("zone", id)
	f.icono = { ic = "ic-mapa", tono = "acento" }
	f.titulo = nombre
	f.sobre = L["Zona"]
	local lo, hi = M.NivelesZona(id)
	f.subtitulo = lo and nivelTexto(lo, hi) or nil
	if lo then
		local nivel = M.MiNivel()
		if nivel >= lo and nivel <= (hi or lo) then f.insignias[#f.insignias + 1] = { L["Para tu nivel"], "exito" }
		elseif lo > nivel + 3 then f.insignias[#f.insignias + 1] = { L["Peligrosa para tu nivel"], "aviso" }
		elseif hi and hi < nivel - 5 then f.insignias[#f.insignias + 1] = { L["Por debajo de tu nivel"], "neutro" } end
	end
	-- 1.2.7: Lya cuenta algo de la zona (sus datos curiosos, AlfaLya.DatoDeZona).
	local Lya = rawget(_G, "AlfaLya")
	if type(Lya) == "table" and type(Lya.DatoDeZona) == "function" then
		local ok, dato = pcall(Lya.DatoDeZona, id)
		if ok and type(dato) == "string" and dato ~= "" then
			f.mejor = { sobre = L["Lya te cuenta"], titulo = nombre, texto = dato, icono = "ic-lobo" }
		end
	end
	local pendiente = {}
	-- Lo que la zona necesita y aún no está: se prepara ya (la ficha se rehace sola).
	if not I.Listo("misiones") then I.PrepararMisiones() end
	if not I.RarosListos() then I.PrepararRaros() end
	if not I.ServiciosListos() then I.PrepararServicios() end

	local mazmorras = {}
	for _, inst in ipairs(I.MazmorrasDeZona(id)) do
		local lv = inst.levels
		mazmorras[#mazmorras + 1] = { icono = { ic = "ic-mazmorra", tono = "mazmorra" }, titulo = inst.name, color = "mazmorra",
			texto = unir(inst.kind == "raid" and L["Banda"] or L["Mazmorra"], lv and lv[1] and nivelTexto(lv[1], lv[#lv]) or nil),
			ir = { kind = "instance", id = inst.key },
			punto = inst.entrance and punto(inst.entrance.map, inst.entrance.x, inst.entrance.y, inst.entrance.f, inst.name, "map:dungeon") or nil }
	end
	seccion(f, "mazmorras", L["Mazmorras y bandas"], mazmorras)
	N.Respiro() -- (2.0.0 (8): la de una zona se armaba entera en un cuadro, 17 ms con sus misiones y su botín)

	-- 1.7.1: lo que sueltan sus enemigos (de lo que más deja a lo que menos) y quiénes son.
	local Zn = M.BotinZona
	local zona = Zn.Listo(id)
	if zona then
		if #zona.enemigos > 0 then
			local filas = {}
			for _, o in ipairs(Zn.Ordenados(zona, TOPE_ZONA)) do
				N.Respiro()
				filas[#filas + 1] = filaObjeto(o.id, unir(o.mision and L["de misión"] or nil, Zn.DeQuien(o)), M.Porcentaje(o.pct))
			end
			local s = seccion(f, "caeAqui", L["Lo que sueltan sus enemigos"], filas)
			if s then s.cuenta = zona.total end
			seccion(f, "enemigos", L["Enemigos de la zona"], filasEnemigos(zona))
			f.acciones.botinZona = { zona = id, orden = "probable" }
			f.nota = L["Los % son aproximados: de los datos de Alfa y de lo que viste tú."]
		end
	elseif AD() and AD().EnemigosDeZona then
		Zn.Preparar(id)
		if Zn.Preparando(id) then pendiente[#pendiente + 1] = L["el botín de la zona"]
		elseif AD().MotivoBotin and AD().MotivoBotin() == "COMBATE" then f.nota = L["Todo lo que suelta llega al salir de la pelea."] end
	end

	if I.Listo("misiones") then
		local qs, tuyas = {}, 0
		for _, q in ipairs(I.PorZona(id)) do
			N.Respiro()
			local fl = filaMision(q)
			if I.MisionParaMi(q) then tuyas = tuyas + 1 else fl.tenue = true end
			qs[#qs + 1] = fl
		end
		-- Las que puedes tomar, primero.
		local pos = {}
		for k, fl in ipairs(qs) do pos[fl] = k end
		sort(qs, function(a, b)
			if (a.tenue or false) ~= (b.tenue or false) then return not a.tenue end
			return pos[a] < pos[b]
		end)
		local s = seccion(f, "misiones", L["Misiones"], qs)
		if s and tuyas > 0 then s.cuenta = format(L["%d para ti"], tuyas) end
	else
		pendiente[#pendiente + 1] = L["misiones"]
	end
	if I.RarosListos() then
		local raros, tesoros = {}, {}
		for _, r in ipairs(I.RarosDeZona(id)) do
			N.Respiro()
			local nombreR = M.Nombre(r.kind, r.id)
			local fl = { icono = { ic = "ic-raros", tono = "raro" }, titulo = nombreR, color = r.kind == "rare" and "pnj" or nil,
				texto = r.nivel and format(L["Nivel %d"], r.nivel) or nil, ir = { kind = r.kind, id = r.id } }
			if r.kind == "rare" then raros[#raros + 1] = fl else tesoros[#tesoros + 1] = fl end
		end
		seccion(f, "raros", L["Raros"], raros)
		seccion(f, "tesoros", L["Tesoros"], tesoros)
	else
		pendiente[#pendiente + 1] = L["raros"]
	end
	if I.ServiciosListos() then
		local serv = I.Servicios(id) or {}
		local filas = {}
		for _, rol in ipairs(I.SERVICIOS) do
			for _, npcId in ipairs(serv[rol] or {}) do
				N.Respiro()
				local npc = C.Npc(npcId)
				local s
				for _, sp in ipairs(npc and npc.spawns or {}) do if sp.map == id then s = s or sp end end
				if npc and s then
					filas[#filas + 1] = { icono = { ic = "ic-personajes", tono = "acento" }, titulo = npc.name, color = "pnj",
						texto = unir(M.NombreRol(rol), M.Coords(s.x, s.y)), ir = { kind = "npc", id = npcId },
						punto = punto(s.map, s.x, s.y, s.f, npc.name, ROL_ICONO[rol]) }
				end
			end
		end
		seccion(f, "servicios", L["Servicios"], filas)
	else
		pendiente[#pendiente + 1] = L["servicios"]
	end
	if #pendiente > 0 then f.nota = format(L["Preparando %s… la ficha se completa sola."], concat(pendiente, ", ")) end
	f.acciones.mapa = puntosDe(f.secciones, 40)
	f.acciones.mapaZona = id
	-- 1.3.7: a un clic, la guía de esta zona y (si estás aquí) su circuito.
	local gid = F.GuiaDeZona(id)
	if gid then f.acciones.guiaZona = function() return F.AbrirGuia(gid) end end
	local R = type(AlfaRuta) == "table" and AlfaRuta or nil
	if R and type(R.Circuito) == "function" and F.EstasEn(id) then
		f.acciones.circuito = function()
			local ok, e = pcall(R.Circuito)
			if not ok then return false, tostring(e) end
			return true, L["Armé el circuito de la zona: sigue la flecha."]
		end
	end
	return f
end

-- 1.3.7: la guía de subir de nivel de una zona (la que te queda mejor por
-- nivel). 1.5.0: de las guías de Alfa (AlfaGuia.Lista, el motor de guías propio;
-- sin él, ninguna). -> id | nil
local function Guias() local G = rawget(_G, "AlfaGuia") return type(G) == "table" and G or nil end
function F.GuiaDeZona(mapa)
	local G = Guias()
	if not (G and type(G.Lista) == "function" and type(mapa) == "number") then return nil end
	local nivel = M.MiNivel()
	local mejor, dist
	-- 1.5.1: solo las de subir de nivel que te sirven (tu facción, raza y clase; antes
	-- salía la de la otra facción) y con los niveles que traen las fichas (desde/hasta).
	local ok, lista = pcall(G.Lista, { categoria = "nivel", paraMi = true })
	for _, g in ipairs(ok and type(lista) == "table" and lista or {}) do
		if type(g) == "table" and g.id and (g.zona == mapa or g.zone == mapa) then
			local lo = tonumber(g.desde) or tonumber(g.min) or 1
			local hi = tonumber(g.hasta) or tonumber(g.max) or lo
			local d = nivel < lo and (lo - nivel) or (nivel > hi and (nivel - hi) or 0)
			if not mejor or d < dist then mejor, dist = g.id, d end
		end
	end
	return mejor
end

-- 1.3.7: sin lugar para otra guía, el aviso de Rutas con «Ver lo que sigues»
-- (Alfa_Rutas/EnCurso.lua); sin él, el texto de siempre.
local function sinLugar()
	local R = rawget(_G, "AlfaRuta")
	if type(R) == "table" and type(R.AvisoLleno) == "function" then R.AvisoLleno() return nil end
	return L["Ya tienes seis guías abiertas: cierra una y vuelve a intentar."]
end

-- Abre una guía de Alfa (AlfaGuia): en su pestaña si ya está, o en una nueva.
function F.AbrirGuia(gid)
	local G = Guias()
	if not (G and gid) then return false, L["Ahora no puedo armar la guía. Prueba en un momento; si sigue, cuéntanos con /alfa reportar."] end
	if InCombatLockdown() then
		-- 1.4.8 (U26): la guía se abre al terminar la pelea (abrirla es tu clic).
		N.FueraDeCombate("enciclopedia.abrirGuia", function()
			local _, msg = F.AbrirGuia(gid)
			if msg then N.Imprimir(msg) end
		end)
		return true, L["Te llevo en cuanto termine la pelea."]
	end
	-- 1.5.1: abierta y activa (G.Abrir; sin él, AbrirPestana con activar). El motor
	-- dice que no con nil y su motivo, nunca con false: antes salía «Guía abierta»
	-- aunque no hubiera lugar o no se activara.
	local ok, i, motivo
	if type(G.Abrir) == "function" then ok, i, motivo = pcall(G.Abrir, gid)
	elseif type(G.AbrirPestana) == "function" then ok, i, motivo = pcall(G.AbrirPestana, gid, true)
	else return false, L["Ahora no puedo armar la guía. Prueba en un momento; si sigue, cuéntanos con /alfa reportar."] end
	if not ok then return false, L["No pude armar la guía. Prueba otra vez en un momento; si sigue, cuéntanos con /alfa reportar."] end
	if not i then
		if motivo == "pestanas" then return false, sinLugar() end
		if motivo == "combate" then return true, L["Te llevo en cuanto termine la pelea."] end
		return false, L["No pude armar la guía. Prueba otra vez en un momento; si sigue, cuéntanos con /alfa reportar."]
	end
	F.Empezar()
	return true, L["Guía abierta en una pestaña nueva: sigue la flecha."]
end

-- ¿Estás en esa zona (o en una parte de ella)?
function F.EstasEn(mapa)
	local Cl = N.Cliente
	local ok, aqui = pcall(function() return Cl and Cl.PosicionEnMapa and Cl.PosicionEnMapa() end)
	aqui = ok and aqui or nil
	if type(aqui) ~= "number" then return false end
	if aqui == mapa then return true end
	local Cm = rawget(_G, "C_Map")
	local info = Cm and Cm.GetMapInfo and Cm.GetMapInfo(aqui)
	return type(info) == "table" and info.parentMapID == mapa
end


---------------------------------------------------------------------------
-- Lo que se abre desde una fila o desde fuera
---------------------------------------------------------------------------
function F.Construir(kind, id)
	if M.ES_OBJETO[kind] then return F.Objeto(tonumber(id)) end
	if kind == "npc" or kind == "rare" then return F.Pnj(tonumber(id), kind) end
	if kind == "object" or kind == "treasure" then return F.Cosa(tonumber(id), kind) end
	if kind == "quest" then return F.Mision(tonumber(id)) end
	if kind == "zone" then return F.Zona(tonumber(id)) end
	if kind == "mountspell" and M.Col then return M.Col.FichaHechizo(tonumber(id)) end
	if kind == "guia" then
		local g = M.FICHAS_GUIA and M.FICHAS_GUIA[id]
		return g and g() or nil
	end
	return nil
end

-- "Guíame" (1.5.0, propio): un mineral o una hierba, a sus zonas (Recolección);
-- una misión de tu registro, con «Llévame» de la ruta; lo demás, la flecha al
-- lugar más cercano de la fuente elegida (`fila`) o de la mejor para ti.
local MOTIVO = {
	nosource = L["No se conoce de dónde sale."],
	nolocation = L["No se sabe en qué lugar está."],
	combat = L["Te llevo en cuanto termine la pelea."],
}

-- Al empezar a seguir algo: la ventana de seguimiento a la vista y las de
-- Alfa (esta también) se cierran (N.EmpezarRuta del núcleo; sin él, la guía).
local function empezar()
	-- 1.3.7: con «Cerrar al darle Guíame» apagado, la Enciclopedia se queda abierta.
	if N.Ajuste and N.Ajuste("enciclopedia.cerrarAlGuiar") == false then
		if N.PonerAjuste then N.PonerAjuste("ui.shown", true) end
		return
	end
	if N.EmpezarRuta then
		local ok = pcall(N.EmpezarRuta)
		if ok then return end
	end
	if N.PonerAjuste then N.PonerAjuste("ui.shown", true) end
end
F.Empezar = empezar

-- 1.4.1: ¿un mineral o una hierba que se recolecta? (va por zonas, no a un punto)
function F.EsRecoleccion(kind, id)
	if kind ~= "item" then return false end
	local AR = rawget(_G, "AlfaRecoleccion")
	if not (type(AR) == "table" and type(AR.GruposDe) == "function") then return false end
	local ok, g = pcall(AR.GruposDe, id)
	return ok and type(g) == "table" and #g > 0 or false
end

-- 1.5.1: las fuentes para elegir con «Guíame» (ya ordenadas por Lk: lo que puedes
-- y lo que menos tarda, camino y espera juntos): hasta 5 con lugar.
-- -> { { fila, texto, icono }, ... }
local ICONO_FUENTE = { drop = "ic-personajes", vendor = "ic-comercio", quest = "ic-misiones", object = "ic-recoleccion" }
function F.OpcionesGuiar(lista)
	local out = {}
	for _, r in ipairs(lista or {}) do
		if #out >= 5 then break end
		if (r.available or (r.why == "pre" and r.faltan)) and r.map and r.x and r.y and r.guideable then
			local partes = { r.labelIr or r.label or "?" }
			if r.zone then partes[#partes + 1] = r.zone end
			if r.chance and r.chance < 100 then partes[#partes + 1] = M.Porcentaje(r.chance) end
			if r.travel and r.travel >= 3600 then
				partes[#partes + 1] = L["en otro continente"]
			elseif r.score then
				partes[#partes + 1] = format(L["unos %d min para tenerlo"], math.max(1, math.floor(r.score / 60 + 0.5)))
			end
			out[#out + 1] = { fila = r, texto = table.concat(partes, " · "), icono = ICONO_FUENTE[r.type] or "ic-flecha" }
		end
	end
	return out
end

-- El menú solo vale cuando de verdad hay que elegir: dos o más botines (o cofres)
-- con su probabilidad y la mejor sin ganar con holgura (la segunda tarda menos del
-- doble). Comerciantes, misiones o una fuente clara: directo, como siempre.
F.HOLGURA = 2
function F.ValeMenu(ops)
	local azar = 0
	for _, o in ipairs(ops or {}) do
		local r = o.fila
		if (r.type == "drop" or r.type == "object") and r.chance and r.chance < 100 then azar = azar + 1 end
	end
	if azar < 2 then return false end
	local a, b = ops[1].fila.score, ops[2] and ops[2].fila.score
	if not (a and b) then return false end
	return b <= a * F.HOLGURA
end

-- porOmision: fila es solo la mejor fuente que eligió la ficha (no una que
-- tocaste en la lista): un mineral o una hierba va por zonas igual (1.4.1:
-- antes esa «mejor fuente» lo mandaba siempre al mismo punto).
function F.Guiar(kind, id, fila, dueno, porOmision)
	if porOmision and fila and F.EsRecoleccion(kind, id) then fila = nil end
	local L2 = Lk()
	if InCombatLockdown() then
		-- 1.4.8 (U26): «Guíame» en combate te lleva al terminar la pelea.
		N.FueraDeCombate("enciclopedia.guiar", function()
			-- Sin el botón (dueno): al terminar no sale un menú de golpe; va al lugar recomendado.
			local _, msg = F.Guiar(kind, id, fila, nil, porOmision)
			if msg then N.Imprimir(msg) end
		end)
		return true, L["Te llevo en cuanto termine la pelea."]
	end
	-- 1.3.9 (oficios): un mineral o una hierba va a la mejor zona por tu nivel y
	-- facción, con una ruta por sus puntos (Recolección, Llevar.lua), no a un punto suelto.
	local AR = rawget(_G, "AlfaRecoleccion")
	-- 1.4.1 (Toxic): con el botón a la mano, antes eliges a dónde: «Cerca de
	-- ti», «El lugar recomendado» u otra zona, cada una con lo lejos que está.
	if kind == "item" and not fila and dueno and type(AR) == "table" and type(AR.Elegir) == "function"
		and type(AR.Opciones) == "function" then
		local okO, ops = pcall(AR.Opciones, id)
		if okO and type(ops) == "table" and #ops > 1 then
			local okE = pcall(AR.Elegir, id, dueno, function(si) if si then empezar() end end)
			if okE then return true end
		end
	end
	if kind == "item" and not fila and type(AR) == "table" and type(AR.Llevar) == "function" then
		local okR, si = pcall(AR.Llevar, id)
		if okR and si then
			empezar()
			return true
		end
	end
	-- Una misión: si ya la llevas, la ruta te lleva a lo que falta o a quien la recibe.
	if kind == "quest" and not fila then
		local R = rawget(_G, "AlfaRuta")
		if N.Cliente.EnMision and N.Cliente.EnMision(id) and type(R) == "table" and type(R.LlevameMision) == "function" then
			local okL, si = pcall(R.LlevameMision, id)
			if okL and si then empezar() return true end
		end
	end
	if fila and fila.type == "quest" and type(fila.src) == "table" and fila.src.quest and not fila.map then
		return F.Guiar("quest", fila.src.quest, nil, dueno)
	end
	-- 1.8.1 (punto 8): la primera de la cadena que te falta ya está en tu registro: a lo que le falta a ella
	-- (lo de arriba), no con quien te la dio.
	if fila and fila.type == "quest" and fila.primera and N.Cliente.EnMision and N.Cliente.EnMision(fila.primera) then
		return F.Guiar("quest", fila.primera, nil, dueno)
	end
	local lista = L2.Sources(kind == "rare" and "rare" or kind, id)
	-- 1.5.1: con el botón a la mano y varias fuentes con lugar, eliges (la mejor
	-- primero: camino más lo que tarda en caer), cada una con su probabilidad.
	if porOmision and dueno and M.ES_OBJETO[kind] then
		local ops = F.OpcionesGuiar(lista)
		local K = N.Kit
		if F.ValeMenu(ops) and K and K.Menu then
			local items = {}
			for k, o in ipairs(ops) do items[k] = { valor = k, icono = o.icono, texto = o.texto } end
			local okM = pcall(K.Menu, dueno, items, nil, function(k)
				local o = ops[k]
				if not o then return end
				local _, msg = F.Guiar(kind, id, o.fila)
				if msg then N.Imprimir(msg) end
			end, 420)
			if okM then return true end
		end
	end
	local r = fila or L2.BestSource(lista)
	if not r then return false, #lista == 0 and MOTIVO.nosource or MOTIVO.nolocation end
	if not (r.map and r.x and r.y) then return false, MOTIVO.nolocation end
	local nombre = r.labelIr or r.label or M.Nombre(kind, id)
	local V = M.V
	if V and V.Flecha then V.Flecha({ map = r.map, x = r.x, y = r.y, f = r.f, z = r.z, nombre = nombre }, true) end
	empezar()
	-- 1.5.9: si no es de tu nivel, lo avisa antes de salir (Alfa_Rutas/Peligro.lua).
	local R = rawget(_G, "AlfaRuta")
	if type(R) == "table" and type(R.AvisarRiesgo) == "function" then
		N.Intentar("enciclopedia.riesgo", R.AvisarRiesgo, { { mapa = r.map, x = r.x, y = r.y, npc = r.type == "drop" and type(r.src) == "table" and r.src.npc or nil } },
			{ clave = (M.ES_OBJETO[kind] and "objeto" or tostring(kind)) .. ":" .. tostring(id), otra = M.ES_OBJETO[kind] and function()
				local m = L2.BestSource(L2.Sources(kind, id))
				if m and m.alta == 0 and m.map and (m.map ~= r.map or m.x ~= r.x) then F.Guiar(kind, id, m) else R.SinOtra() end
			end or nil })
	end
	return true, format(L["Te llevo a %s: sigue la flecha."], nombre)
end

-- El enlace en el chat: el del juego, o uno armado con el nombre que da el juego.
function F.Enlace(kind, id)
	if M.ES_OBJETO[kind] or kind == "item" then
		local link = N.Cliente.EnlaceObjeto(id)
		if link then return link end
		N.Cliente.PedirObjeto(id)
		local _, q = colorObjeto(id)
		local hex = "ffffffff"
		if C_Item and C_Item.GetItemQualityColor then
			local ok, _, _, _, h = pcall(C_Item.GetItemQualityColor, q or 1)
			if ok and type(h) == "string" and #h == 8 then hex = h end
		end
		return format("|c%s|Hitem:%d::::::::|h[%s]|h|r", hex, id, M.Nombre("item", id))
	end
	if kind == "quest" then
		local C = Base()
		local q = C and C.Quest(id)
		return format("|cffffff00|Hquest:%d:%d|h[%s]|h|r", id, q and q.level or 0, q and q.title or M.Nombre("quest", id))
	end
	return nil
end

function F.Vincular(kind, id)
	local link = F.Enlace(kind, id)
	if not link then return false, L["Esto no se puede vincular."] end
	local U = ChatFrameUtil
	if U and type(U.InsertLink) == "function" and U.InsertLink(link) then return true end
	if type(ChatEdit_InsertLink) == "function" and ChatEdit_InsertLink(link) then return true end
	-- 1.7.7 (mejora 9): si no había caja abierta, la abre con el enlace (N.AbrirChat, la única forma)
	if N.AbrirChat and N.AbrirChat(link) then return true end
	return false, L["No se encontró el chat."]
end
