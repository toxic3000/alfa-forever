-- Alfa - Rutas: lo que Rutas lee de los datos de Alfa y del juego (1.5.0, oleada 3).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Hasta la 1.4.9 Rutas leía las bases del motor (su Codex, su base de misiones,
-- su buscador de fuentes y su tabla de niveles). Desde la 1.5.0 todo sale de
-- AlfaDatos (src/Alfa_Nucleo/DatosPropios.lua: números de VMaNGOS y CMaNGOS) y
-- del juego, que da los nombres en tu idioma. Aquí se arman los registros con
-- la forma que leen el índice, los planes y las vistas (title, level, start,
-- end, objectives...), para que nada de lo de arriba cambie de cara.
--
--   BD.Listo() -> bool                    los datos ya están (sin cargarlos)
--   BD.Cargar() -> ok, motivo             los carga (nunca en combate): "combat" | "missing" | "disabled"
--   BD.Mision(qid) -> q | nil             { id, title*, level, minLevel, xp, zone, start = { npc, object, item },
--                                           end = { npc, object }, objectives = { { type, id, count } },
--                                           rewards, choices, pre, preAny, races, classes, faction, limit }
--   BD.Pnj(id) -> { id, name*, level, elite, rare, boss, faction, instance, spawns, dentro } | nil
--   BD.ObjetoMundo(id, clase?) -> { id, name*, instance, spawns, dentro } | nil
--       (instance: el mapa de la mazmorra donde está; entonces spawns = {} y sus lugares en dentro)
--   BD.Objeto(item, catalogo) -> { id, name*, quality, sources = { { type, npc|object, chance } } } | nil
--       (catalogo: también lo que no es de misión, del catálogo de Alfa; lo carga fuera de combate)
--   BD.Nombre(kind, id) -> texto | nil    ("quest" | "npc" | "object" | "item"; lo que falta se pide al juego)
--   BD.CadaMision(fn(qid))                BD.ConRol(rol, ceder?) -> { npc, ... } ("innkeeper", "banker"..., "class:MAGE",
--                                         "trainer:186")    BD.Each("object", fn(id)) (los objetos del mundo con info)
--   BD.Cerca(lugares, desde) -> lugar, segundos       (el que tardas menos en línea recta)
--   BD.FinDe(refs, desde, p) -> { npc|object, name, spawn, travel, hostile, faction } | nil
--   BD.Altura(kind, id, p) -> z | nil     (la del lugar de los datos a 15 yd de p)
--   BD.ParaQuien(q) -> { races = { archivo }, classes = { archivo } } | nil
--   BD.MazmorraDeMision(qid) -> clave, nombre, mapa | nil     BD.EntradaMazmorra(clave) -> { map, x, y } | nil
--   (* = se lee al pedirlo: el juego lo da cuando lo da)
--
-- La experiencia (una sola regla, la misma de tools/guias.py; la revisa tools/prueba_datos.py):
--   XP.Parte(nivel, nivelMision) -> 0.1 .. 1     XP.Enemigo(nivel, nivelEnemigo, elite) -> xp
--   XP.Nivel(n) -> la experiencia de ese nivel al siguiente      XP.Max() -> el nivel más alto

local ADDON, M = ...
local N, L = M.N, M.L

local type, tonumber, tostring, ipairs, pairs, pcall, rawget, setmetatable, select =
	type, tonumber, tostring, ipairs, pairs, pcall, rawget, setmetatable, select
local floor, min = math.floor, math.min

local BD = {}
M.BD = BD
local XP = {}
M.XP = XP

local function AD() local d = rawget(_G, "AlfaDatos") return type(d) == "table" and d or nil end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function llamar(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a, b, c, d = pcall(fn, ...)
	if ok then return a, b, c, d end
	return nil
end

---------------------------------------------------------------------------
-- Cargar
---------------------------------------------------------------------------
local MOTIVO = { DISABLED = "disabled", DEP_DISABLED = "disabled", MISSING = "missing", VACIO = "missing" }

function BD.Listo()
	local D = AD()
	return D and D.Listo and D.Listo() and true or false
end

function BD.Cargar()
	local D = AD()
	if not (D and D.Cargar) then return false, "missing" end
	if D.Listo() then return true end
	if enCombate() then return false, "combat" end
	if D.Cargar() then return true end
	local m = D.Motivo and D.Motivo()
	return false, MOTIVO[m or ""] or "missing"
end

---------------------------------------------------------------------------
-- Nombres (del juego; lo que aún no sabe se le pide)
---------------------------------------------------------------------------
local TIPO = { quest = "mision", npc = "pnj", object = "objeto_mundo", item = "objeto" }

function BD.Nombre(kind, id)
	local D = AD()
	local t = TIPO[kind]
	id = tonumber(id)
	if not (D and t and id) then return nil end
	local n = llamar(D.Nombre, t, id)
	if type(n) == "string" and n ~= "" then return n end
	if t ~= "objeto_mundo" and D.PedirNombre then llamar(D.PedirNombre, t, id) end
	return nil
end

local function conNombre(r, kind, id)
	return setmetatable(r, { __index = function(_, k)
		if k == "name" or k == "title" then return BD.Nombre(kind, id) end
		return nil
	end })
end

---------------------------------------------------------------------------
-- Registros
---------------------------------------------------------------------------
local cache = setmetatable({}, { __mode = "v" })
function BD.Olvidar() cache = setmetatable({}, { __mode = "v" }) end

local function lugares(ref)
	local D = AD()
	local out = {}
	for _, l in ipairs(D and llamar(D.Lugares, ref) or {}) do
		-- (1.5.8, destinos: z también en un continente, la de un piso que no es el terreno —AlfaDatos
		-- alt—: Ciudades, «Llévame a la misión» y las guías se la dan a la flecha)
		out[#out + 1] = { map = l.map, x = l.x, y = l.y, z = l.z or l.alt, r = l.r }
	end
	return out
end
BD.Lugares = lugares

-- El mapa de instancia donde está (sus puntos del mundo caen en una mazmorra).
local function instanciaDe(ref)
	local D = AD()
	local w = D and llamar(D.Mundo, ref)
	local c = type(w) == "table" and w[1] and w[1].c
	if c and c ~= 0 and c ~= 1 and D.Mazmorra and llamar(D.Mazmorra, c) then return c end
	return nil
end

local function guardar(clave, r, ref)
	-- (sin lugares en el mapa pero con puntos en el mundo: el juego aún no pasa
	-- puntos a mapas; no se guarda y la próxima vez se pregunta otra vez)
	local D = AD()
	local w = D and llamar(D.Mundo, ref)
	if #r.spawns > 0 or r.dentro or not w or #w == 0 then cache[clave] = r end
end

-- rango de AlfaDatos: 0 normal, 1 élite, 2 raro élite, 3 jefe, 4 raro
function BD.Pnj(id)
	id = tonumber(id)
	if not id or id <= 0 then return nil end
	local clave = "n:" .. id
	if cache[clave] then return cache[clave] end
	local D = AD()
	if not (D and D.Listo and D.Listo()) then return nil end
	local info = llamar(D.Info, id)
	local l = lugares(id)
	if not info and #l == 0 and not llamar(D.Pnj, id) then return nil end
	local rango = info and info.rango or 0
	-- (dentro de una mazmorra, sus lugares van en `dentro`: spawns son los de afuera,
	-- donde la flecha puede llevar; así nada manda al plano de adentro desde fuera)
	local inst = instanciaDe(id)
	local r = conNombre({
		id = id, level = info and info.nivelMin or nil, levelMax = info and info.nivelMax or nil,
		elite = (rango == 1 or rango == 2) or nil, rare = (rango == 2 or rango == 4) or nil, boss = rango == 3 or nil,
		faction = info and info.lado or nil, spawns = inst and {} or l, dentro = inst and l or nil, instance = inst,
	}, "npc", id)
	guardar(clave, r, id)
	return r
end

-- 1.7.1 (L3): `clase` (opcional: "buzon", "cofre"...) = solo si es de esa clase, y se mira antes de armar sus lugares: la
-- primera «Por ciudad» armaba los ~1 000 objetos del mundo para quedarse con unos cuantos buzones.
function BD.ObjetoMundo(id, clase)
	id = tonumber(id)
	if not id or id <= 0 then return nil end
	if clase then
		local D = AD()
		local i = D and llamar(D.ObjetoMundoInfo, id)
		if not i or i.clase ~= clase then return nil end
	end
	local clave = "o:" .. id
	if cache[clave] then return cache[clave] end
	local D = AD()
	if not (D and D.Listo and D.Listo()) then return nil end
	local l = lugares(-id)
	if #l == 0 and not llamar(D.ObjetoMundo, id) then return nil end
	local inst = instanciaDe(-id)
	local info = llamar(D.ObjetoMundoInfo, id)
	local r = conNombre({ id = id, spawns = inst and {} or l, dentro = inst and l or nil, instance = inst,
		clase = info and info.clase or nil, mailbox = (info and info.clase == "buzon") or nil }, "object", id)
	guardar(clave, r, -id)
	return r
end

local function calidad(item)
	local CI = rawget(_G, "C_Item")
	local q = CI and N.LeerNumero(llamar(CI.GetItemQualityByID, item))
	if q then return q end
	local D = AD()
	local o = D and D.ObjetosListos and D.ObjetosListos() and llamar(D.Objeto, item)
	return o and o.calidad or nil
end
BD.Calidad = calidad

function BD.Objeto(item, catalogo)
	item = tonumber(item)
	if not item then return nil end
	local D = AD()
	if not (D and D.Listo and D.Listo()) then return nil end
	local f = llamar(D.Fuentes, item)
	if not f and D.FuentesDe then
		if catalogo and D.CargarObjetos and not (D.ObjetosListos and D.ObjetosListos()) and not enCombate() then llamar(D.CargarObjetos) end
		if D.ObjetosListos and D.ObjetosListos() then f = llamar(D.FuentesDe, item) end
	end
	if not f then return nil end
	local r = { id = item, sources = {} }
	for _, p in ipairs(f.pnj or {}) do r.sources[#r.sources + 1] = { type = "drop", npc = p.id, chance = p.pct, antes = p.antes } end
	for _, p in ipairs(f.obj or {}) do r.sources[#r.sources + 1] = { type = "object", object = p.id, chance = p.pct } end
	for _, v in ipairs(f.vende or {}) do r.sources[#r.sources + 1] = { type = "vendor", npc = v } end
	return setmetatable(r, { __index = function(_, k)
		if k == "name" then return BD.Nombre("item", item) end
		if k == "quality" then return calidad(item) end
		return nil
	end })
end

local function separar(refs)
	local npc, obj = {}, {}
	for _, x in ipairs(refs or {}) do
		if x > 0 then npc[#npc + 1] = x elseif x < 0 then obj[#obj + 1] = -x end
	end
	return npc, obj
end

-- La zona de una misión: el mapa donde la dan (o donde se entrega).
local function zonaDe(m)
	for _, lista in ipairs({ m.inicio or {}, m.fin or {} }) do
		for _, ref in ipairs(lista) do
			local D = AD()
			local l = D and llamar(D.Lugares, ref)
			if type(l) == "table" and l[1] then return l[1].map end
		end
	end
	return nil
end

local OBJETIVO = { "kill", "item", "object" } -- (1 matar, 2 juntar, 3 usar: AlfaDatos)

function BD.Mision(qid)
	qid = tonumber(qid)
	if not qid then return nil end
	local clave = "q:" .. qid
	if cache[clave] then return cache[clave] end
	local D = AD()
	if not (D and D.Listo and D.Listo()) then return nil end
	local m = llamar(D.Mision, qid)
	if not m then return nil end
	local da, daObj = separar(m.inicio)
	local recibe, recibeObj = separar(m.fin)
	local r = {
		id = qid, level = (m.nivel or 0) > 0 and m.nivel or nil, minLevel = (m.min or 0) > 0 and m.min or nil,
		races = (m.razas or 0) > 0 and m.razas or nil, classes = (m.clases or 0) > 0 and m.clases or nil,
		faction = llamar(D.Lado, qid), limit = (m.limite or 0) > 0 and m.limite or nil,
		start = { npc = da, object = daObj, item = m.conObjeto or {} }, ["end"] = { npc = recibe, object = recibeObj },
		objectives = {}, pre = {}, preAny = {}, rewards = {}, choices = {},
		xp = (m.xp or 0) > 0 and m.xp or nil, money = (m.dinero or 0) > 0 and m.dinero or nil,
	}
	local o = m.objetivos or {}
	for k = 1, #o - 2, 3 do
		local t = OBJETIVO[o[k]]
		if t then r.objectives[#r.objectives + 1] = { type = t, id = o[k + 1], count = o[k + 2] } end
	end
	for _, p in ipairs(m.antes or {}) do if p > 0 then r.pre[#r.pre + 1] = p end end
	for _, g in ipairs(m.antesUna or {}) do for _, p in ipairs(g) do r.preAny[#r.preAny + 1] = p end end
	for _, x in ipairs(m.recompensas or {}) do r.rewards[#r.rewards + 1] = x.id end
	for _, x in ipairs(m.elegir or {}) do r.choices[#r.choices + 1] = x.id end
	r.zone = zonaDe(m)
	conNombre(r, "quest", qid)
	-- 1.5.6 (integración): lo aprendido de una misión de Forever crece mientras juegas (F1: ya
	-- desde tu registro al entrar, antes de saber quién la da o quién la recibe). Guardado, el
	-- registro de antes se quedaba toda la sesión y «Cerrar mis misiones» decía «No sé dónde se
	-- entrega» aunque Alfa ya lo hubiera aprendido (prueba_humedales). Se arma cada vez: son pocas.
	-- (1.7.2: y las de Forever que ya vienen en el paquete también crecen)
	local Ap = N.Aprende
	if m.fuente ~= "aprendido" and qid < (Ap and Ap.MISION_FOREVER or 30000) then cache[clave] = r end
	return r
end

function BD.CadaMision(fn)
	local D = AD()
	if type(fn) ~= "function" or not (D and D.Cada and D.Listo and D.Listo()) then return end
	D.Cada("misiones", function(q) return fn(q) == true end)
end

-- Los PNJ con un papel: los de servicio por las banderas de su plantilla; «class:MAGE»
-- (los instructores de esa clase) y «trainer:<línea>» (los que enseñan ese oficio,
-- AlfaDatos.Oficio: los instructores de cada rango).
local ROL = { innkeeper = "posada", flightmaster = "vuelos", vendor = "vende", repair = "repara", banker = "banco",
	auctioneer = "subasta", stablemaster = "establos", trainer = "entrena" }
local CLASE_NUM = { WARRIOR = 1, PALADIN = 2, HUNTER = 3, ROGUE = 4, PRIEST = 5, SHAMAN = 7, MAGE = 8, WARLOCK = 9, DRUID = 11 }
local porRol = {}
-- 1.7.1 (L3): `ceder` (opcional) = desde una tarea de fondo, la pasada por las ~7 900 criaturas en pedacitos (y sin pcall
-- alrededor: Lua 5.1 no cede dentro). La primera «Por ciudad» eran 0,1 s de una vez.
function BD.ConRol(rol, ceder)
	if porRol[rol] then return porRol[rol] end
	local D = AD()
	if not (D and D.Listo and D.Listo() and D.Cada) then return {} end
	local out = {}
	local clase = type(rol) == "string" and rol:match("^class:(%u+)$")
	local linea = type(rol) == "string" and tonumber(rol:match("^trainer:(%d+)$"))
	if clase then
		if ceder and D.PrepararInstructores then D.PrepararInstructores(ceder) end
		out = llamar(D.Instructores, 0, CLASE_NUM[clase] or 0) or {}
	elseif linea then
		local o = D.Oficio and llamar(D.Oficio, linea)
		local visto = {}
		for _, r in ipairs(o and o.rangos or {}) do
			for _, npc in ipairs(r) do if not visto[npc] then visto[npc] = true out[#out + 1] = npc end end
		end
	else
		local bandera = ROL[rol]
		if not bandera then return {} end
		-- (1.7.1: de una sola pasada para todos los papeles, sin armar la ficha de cada criatura)
		local l = D.Papel and D.Papel(bandera, ceder)
		if not l then return {} end
		for _, id in ipairs(l) do out[#out + 1] = id end
	end
	porRol[rol] = out
	return out
end

-- BD.Each("object", fn(id)): los objetos del mundo que los datos describen (buzones,
-- cofres, vetas...: AlfaDatos obj_info). Otro tipo: nada.
function BD.Each(kind, fn)
	local D = AD()
	if kind ~= "object" or type(fn) ~= "function" or not (D and D.Cada and D.Listo and D.Listo()) then return end
	D.Cada("obj_info", function(id) return fn(id) == true end)
end

---------------------------------------------------------------------------
-- Dónde (en línea recta, como siempre: aquí se comparan cientos de lugares)
---------------------------------------------------------------------------
function BD.Cerca(spawns, desde)
	if type(spawns) ~= "table" or not spawns[1] then return nil end
	if not desde then return spawns[1], nil end
	local mejor, t
	for _, s in ipairs(spawns) do
		if s.map and s.x and s.y then
			local v = M.LineaRecta(desde, s)
			if v and (not t or v < t) then mejor, t = s, v end
		end
	end
	if mejor then return mejor, t end
	return spawns[1], nil
end

local function ladoBien(lado, p)
	if not lado then return true end
	local f = p and p.faction
	local mio = (f == "Alliance" and "A") or (f == "Horde" and "H") or nil
	return not mio or mio == lado
end
BD.LadoBien = ladoBien

local function antes(a, b)
	if not a then return true end
	return b.travel ~= nil and (a.travel == nil or b.travel < a.travel)
end

-- Quien da o recibe una misión, el más cercano de tu lado (uno del otro lado
-- solo si no hay otro, marcado hostile con su faction).
function BD.FinDe(refs, desde, p)
	if type(refs) ~= "table" then return nil end
	local mejor, otro
	for _, id in ipairs(refs.npc or {}) do
		local n = BD.Pnj(id)
		local s, t
		if n then s, t = BD.Cerca(n.spawns, desde) end
		if s then
			local c = { npc = id, name = n.name, spawn = s, travel = t }
			if ladoBien(n.faction, p) then
				if antes(mejor, c) then mejor = c end
			else
				c.faction = n.faction
				if antes(otro, c) then otro = c end
			end
		end
	end
	for _, id in ipairs(refs.object or {}) do
		local o = BD.ObjetoMundo(id)
		local s, t
		if o then s, t = BD.Cerca(o.spawns, desde) end
		if s then
			local c = { object = id, name = o.name, spawn = s, travel = t }
			if antes(mejor, c) then mejor = c end
		end
	end
	if mejor then return mejor end
	if otro then otro.hostile = true end
	return otro
end

-- La altura del lugar de los datos que queda a 15 yd del punto p (para la flecha en varios pisos).
local ALTURA_YD = 15
function BD.Altura(kind, id, p)
	if not (p and p.map and p.x and p.y) then return nil end
	local r = (kind == "npc" and BD.Pnj(id)) or (kind == "object" and BD.ObjetoMundo(id)) or nil
	if not r then return nil end
	local mejor, dm
	for _, s in ipairs(r.spawns) do
		if s.z and s.map == p.map then
			local d = M.Yardas(p, s) -- (1.5.5: las yardas de verdad; antes segundos × 7)
			if d and d <= ALTURA_YD and (not dm or d < dm) then mejor, dm = s.z, d end
		end
	end
	return mejor
end

local CLASE_ARCHIVO = { [1] = "WARRIOR", [2] = "PALADIN", [3] = "HUNTER", [4] = "ROGUE", [5] = "PRIEST", [7] = "SHAMAN",
	[8] = "MAGE", [9] = "WARLOCK", [11] = "DRUID" }
local RAZA_ARCHIVO = { [1] = "Human", [2] = "Orc", [3] = "Dwarf", [4] = "NightElf", [5] = "Scourge", [6] = "Tauren",
	[7] = "Gnome", [8] = "Troll" }
local ALIANZA, HORDA = 1 + 4 + 8 + 64, 2 + 16 + 32 + 128
local function conBit(m, b) return m and m > 0 and floor(m / b) % 2 == 1 or false end

-- Para quién es una misión si es solo de unas razas o clases.
function BD.ParaQuien(q)
	if type(q) ~= "table" then return nil end
	local out = { races = {}, classes = {} }
	local r, c = q.races, q.classes
	if type(r) == "number" and r > 0 and r ~= ALIANZA and r ~= HORDA and r ~= ALIANZA + HORDA then
		for id = 1, 8 do if conBit(r, 2 ^ (id - 1)) then out.races[#out.races + 1] = RAZA_ARCHIVO[id] end end
	end
	if type(c) == "number" and c > 0 then
		for id = 1, 11 do
			if CLASE_ARCHIVO[id] and conBit(c, 2 ^ (id - 1)) then out.classes[#out.classes + 1] = CLASE_ARCHIVO[id] end
		end
		if #out.classes >= 9 then out.classes = {} end
	end
	if #out.races == 0 and #out.classes == 0 then return nil end
	return out
end

---------------------------------------------------------------------------
-- Mazmorras (AlfaDatos + AlfaMazmorras: la misma clave de siempre)
---------------------------------------------------------------------------
local porMision, mapaDe -- [qid] = mapa ; [clave] = mapa
-- (1.7.3: ceder, desde una tarea: una mazmorra por pedazo; de un jalón, la primera vez, eran ~10 ms en el juego)
local function indiceMazmorras(ceder)
	if porMision then return true end
	local D = AD()
	if not (D and D.Listo and D.Listo() and D.Mazmorras and D.Mazmorra) then return false end
	local AM = rawget(_G, "AlfaMazmorras")
	local misiones, mapas = {}, {}
	for _, mapa in ipairs(llamar(D.Mazmorras) or {}) do
		local z = llamar(D.Mazmorra, mapa)
		for _, q in ipairs(z and z.misiones or {}) do
			if not misiones[q] then misiones[q] = mapa end
		end
		local clave = AM and type(AM.Clave) == "function" and llamar(AM.Clave, mapa) or nil
		mapas[clave or mapa] = mapa
		if ceder then ceder() end
	end
	porMision, mapaDe = misiones, mapas
	return true
end
function BD.PrepararMazmorras(ceder) indiceMazmorras(ceder) end
function BD.OlvidarMazmorras() porMision, mapaDe = nil, nil end

local function claveDe(mapa)
	local AM = rawget(_G, "AlfaMazmorras")
	return AM and type(AM.Clave) == "function" and llamar(AM.Clave, mapa) or mapa
end

local function nombreMazmorra(clave, mapa)
	local AM = rawget(_G, "AlfaMazmorras")
	for _, d in ipairs(AM and type(AM.Lista) == "function" and llamar(AM.Lista) or {}) do
		if d.key == clave and type(d.nombre) == "string" then return d.nombre end
	end
	local D = AD()
	local n = D and llamar(D.Nombre, "instancia", mapa)
	return type(n) == "string" and n or tostring(clave)
end

function BD.MazmorraDeMision(qid)
	qid = tonumber(qid)
	if not (qid and indiceMazmorras()) then return nil end
	local mapa = porMision[qid]
	if not mapa then return nil end
	-- (1.9.6: si es de una sola parte del Monasterio Escarlata o de La Masacre, esa: la flecha va a su puerta)
	local AM = rawget(_G, "AlfaMazmorras")
	local clave = AM and type(AM.ClaveDeMision) == "function" and llamar(AM.ClaveDeMision, mapa, qid) or claveDe(mapa)
	return clave, nombreMazmorra(clave, mapa), mapa
end

function BD.EntradaMazmorra(clave)
	if clave == nil then return nil end
	local AM = rawget(_G, "AlfaMazmorras")
	for _, d in ipairs(AM and type(AM.Lista) == "function" and llamar(AM.Lista) or {}) do
		local e = d.key == clave and d.entrada
		if type(e) == "table" and e.map and e.x and e.y then return { map = e.map, x = e.x, y = e.y, f = e.f } end
	end
	-- (1.9.6: la mazmorra entera, que ya no va en la lista: su puerta más cercana)
	local en = AM and type(AM.EntradaDe) == "function" and llamar(AM.EntradaDe, clave)
	if type(en) == "table" and en.map and en.x and en.y then return { map = en.map, x = en.x, y = en.y, f = en.f } end
	local D = AD()
	local mapa = indiceMazmorras() and mapaDe[clave] or tonumber(clave)
	local e = mapa and D and llamar(D.EntradaMazmorra, mapa)
	if type(e) == "table" and e.map then return { map = e.map, x = e.x, y = e.y } end
	return nil
end

---------------------------------------------------------------------------
-- La experiencia (las fórmulas clásicas del juego; la tabla de niveles es la de
-- las bases, player_xp_for_level). La misma regla que tools/guias.py
-- (factor_mision, xp_muerte, gris, diferencia_cero): tools/prueba_datos.py
-- compara las dos.
---------------------------------------------------------------------------
XP.NIVEL = { 400, 900, 1400, 2100, 2800, 3600, 4500, 5400, 6500, 7600, 8800, 10100, 11400, 12900, 14400, 16000,
	17700, 19400, 21300, 23200, 25200, 27300, 29400, 31700, 34000, 36400, 38900, 41400, 44300, 47400, 50800, 54500,
	58600, 62800, 67100, 71600, 76100, 80800, 85700, 90700, 95800, 101000, 106300, 111800, 117500, 123200, 129100,
	135100, 141200, 147500, 153900, 160400, 167100, 173900, 180800, 187900, 195000, 202300, 209800, 217400 }
-- (nivel tope del tramo, diferencia con la que un enemigo ya no da nada)
XP.CERO = { { 7, 5 }, { 9, 6 }, { 11, 7 }, { 15, 8 }, { 19, 9 }, { 29, 11 }, { 39, 12 }, { 44, 13 }, { 49, 14 },
	{ 54, 15 }, { 59, 16 } }
XP.PARTE = { [6] = 0.8, [7] = 0.6, [8] = 0.4, [9] = 0.2 }

function XP.Max()
	local f = rawget(_G, "GetMaxPlayerLevel")
	local n = f and N.LeerNumero(llamar(f)) or nil
	return (type(n) == "number" and n > 0) and n or 60
end

function XP.Nivel(n)
	n = tonumber(n)
	return n and XP.NIVEL[floor(n)] or nil
end

-- La parte de la experiencia de una misión a tu nivel: toda hasta 5 niveles
-- arriba de la misión; luego 80, 60, 40, 20 % y desde 10 arriba, 10 %.
function XP.Parte(nivel, nivelMision)
	nivel, nivelMision = tonumber(nivel), tonumber(nivelMision)
	if not (nivel and nivelMision) then return 1 end
	local d = floor(nivel) - floor(nivelMision)
	if d <= 5 then return 1 end
	return XP.PARTE[d] or 0.1
end

local function gris(n)
	local D = AD()
	if D and D.NivelGris then return D.NivelGris(n) end
	if n <= 5 then return 0 end
	if n <= 39 then return n - floor(n / 10) - 5 end
	if n <= 59 then return n - floor(n / 5) - 1 end
	return n - 9
end
XP.Gris = gris

local function cero(n)
	for _, t in ipairs(XP.CERO) do if n <= t[1] then return t[2] end end
	return 17
end

-- Lo que da matar a un enemigo de nivel `m` siendo de nivel `l` (élite: el doble).
function XP.Enemigo(l, m, elite)
	l, m = tonumber(l), tonumber(m)
	if not (l and m) then return 0 end
	l, m = floor(l), floor(m + 0.5)
	local base = l * 5 + 45
	local xp
	if m >= l then xp = base * (1 + 0.05 * min(m - l, 4))
	elseif m <= gris(l) then xp = 0
	else xp = base * (1 - (l - m) / cero(l)) end
	if elite then xp = xp * 2 end
	return xp
end

-- Un punto de la red de viaje ({ c, wx, wy } o ya con { map, x, y }) en su mapa del
-- juego: una copia { map, x, y, c, wx, wy, name } | nil (el juego aún no lo ubica).
function BD.EnMapa(p)
	if type(p) ~= "table" then return nil end
	local nombre = p.nombre or p.name
	if p.map and p.x and p.y then
		return { map = p.map, x = p.x, y = p.y, f = p.f, c = p.c, wx = p.wx, wy = p.wy, name = nombre }
	end
	local D = AD()
	if not (p.c and p.wx and p.wy and D and type(D.EnMapa) == "function") then return nil end
	local mapa, x, y = llamar(D.EnMapa, p.c, p.wx, p.wy)
	if not mapa then return nil end
	return { map = mapa, x = x, y = y, c = p.c, wx = p.wx, wy = p.wy, name = nombre }
end

-- Yardas en línea recta entre dos puntos (otro continente: muy lejos) | nil.
-- (1.5.5, NAV11: las yardas de verdad; antes los segundos de M.LineaRecta × 7)
BD.MUY_LEJOS = 25200
function BD.Distancia(a, b)
	local yd, otro = M.Yardas(a, b)
	if otro then return BD.MUY_LEJOS end
	return yd
end
