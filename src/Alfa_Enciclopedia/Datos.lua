-- Alfa - Enciclopedia: sus datos, de AlfaDatos y del juego (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- Hasta la 1.4.9 la Enciclopedia leía las bases del motor (su Codex, su base de
-- objetos y su buscador). Desde la 1.5.0 todo sale de los datos propios de Alfa
-- (AlfaDatos: Alfa_Datos y, a pedido, Alfa_Datos_Objetos; números de VMaNGOS y
-- CMaNGOS) y del propio juego, que da los nombres en tu idioma. Este archivo arma
-- los registros que leen las fichas, el catálogo y los índices (la misma forma de
-- siempre, para que la ventana no cambie) y ordena las fuentes para ti.
--
--   M.Datos() -> B | nil, motivo     carga los datos (nunca en combate)
--   M.DatosListos() -> B | nil       ya cargados, sin cargarlos
--   B.Item(id) / B.Npc(id) / B.Object(id) / B.Quest(id) / B.Spell(id) / B.Faction(id)
--   B.Instance(mapa) / B.Zone(id) / B.FollowUps(qid) / B.WithRole(rol) / B.Each(kind, fn) / B.Meta()
--   M.Lk (las fuentes para ti): Sources(kind, id), BestSource(lista), Nearest(lugares, desde),
--     PlayerInfo(), SideOK(lado, p), QuestSide(q), QuestBlock(q, p), QuestFor(q), ProfessionName(linea),
--     Subtitle(kind, id), Share(nivel, nivelMision), MAX_LEVEL()
--   M.Nombre(kind, id) (Base.lua) pide al juego el nombre que aún no sabe.
--
-- Los nombres nunca vienen de un paquete: los da el juego (C_Item, C_QuestLog, el
-- globo de cada criatura, C_Spell, C_Map) o lo que Alfa aprendió en Forever.

local ADDON, M = ...
local N, L = M.N, M.L

local type, tonumber, tostring, ipairs, pairs, pcall, rawget, setmetatable = type, tonumber, tostring, ipairs, pairs, pcall, rawget, setmetatable
local floor, min, max, sqrt, format = math.floor, math.min, math.max, math.sqrt, string.format
local sort = table.sort

local B = {}
M.Base = B
local Lk = {}
M.Lk = Lk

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
local MOTIVO = { COMBATE = "combat", DISABLED = "disabled", DEP_DISABLED = "disabled", MISSING = "missing", VACIO = "missing" }

-- -> B | nil, motivo ("combat" | "disabled" | "missing" | "error")
function M.Datos()
	local D = AD()
	if not (D and D.Cargar) then return nil, "missing" end
	-- 1.5.0 (rendimiento): el catálogo de objetos (~2 MB) ya no se carga aquí, en el
	-- cuadro en que se abre la ventana: lo carga el armado del catálogo de objetos
	-- (Catalogo.lua, AlfaDatos.PrepararIds) en un cuadro suyo, o quien lea un objeto.
	if D.Listo() then return B end
	if enCombate() then return nil, "combat" end
	if not D.Cargar() then
		local m = D.Motivo and D.Motivo()
		return nil, MOTIVO[m or ""] or (m and "error") or "missing"
	end
	return B
end

function M.DatosListos()
	local D = AD()
	if D and D.Listo and D.Listo() then return B end
	return nil
end

-- ¿Está el catálogo de objetos? (sin él, no hay objetos, monturas ni mascotas)
function M.ObjetosListos()
	local D = AD()
	return D and D.ObjetosListos and D.ObjetosListos() or false
end

---------------------------------------------------------------------------
-- Ayudas
---------------------------------------------------------------------------
local ES_CONTINENTE = { [0] = true, [1] = true }
local CLASE_ARCHIVO = { [1] = "WARRIOR", [2] = "PALADIN", [3] = "HUNTER", [4] = "ROGUE", [5] = "PRIEST", [7] = "SHAMAN",
	[8] = "MAGE", [9] = "WARLOCK", [11] = "DRUID" }
local RAZA_ARCHIVO = { [1] = "Human", [2] = "Orc", [3] = "Dwarf", [4] = "NightElf", [5] = "Scourge", [6] = "Tauren",
	[7] = "Gnome", [8] = "Troll" }
local ALIANZA, HORDA = 1 + 4 + 8 + 64, 2 + 16 + 32 + 128
B.CLASE_ARCHIVO, B.RAZA_ARCHIVO = CLASE_ARCHIVO, RAZA_ARCHIVO

local function conBit(m, b) return m and m > 0 and floor(m / b) % 2 == 1 or false end
B.ConBit = conBit

-- Los lugares de AlfaDatos como los lee la ficha: { map, x, y, z }
-- 1.5.8 (integración, del equipo 5): en un continente la altura viene en `alt` (en `z`, solo dentro de una
-- instancia): «Guíame» la pasa a la flecha, como la guía y «Llévame», y el buscador llega al piso del PNJ
-- (Forjaz, Entrañas: la ciudad, no la montaña ni las ruinas de encima).
local function lugares(ref)
	local D = AD()
	local out = {}
	for _, l in ipairs(D and llamar(D.Lugares, ref) or {}) do
		out[#out + 1] = { map = l.map, x = l.x, y = l.y, z = l.z or l.alt }
	end
	return out
end
B.Lugares = lugares

-- El mapa de instancia donde está (si todos sus puntos están dentro de una).
local function instanciaDe(ref)
	local D = AD()
	local m = D and llamar(D.Mundo, ref)
	local c = type(m) == "table" and m[1] and m[1].c
	if c and not ES_CONTINENTE[c] and D.Mazmorra and llamar(D.Mazmorra, c) then return c end
	-- 1.7.9: un jefe al que hay que llamar (Ragnaros) no tiene lugar en los datos: el de su banda, por su lista de jefes.
	if not c and D and type(ref) == "number" and ref > 0 and D.Mazmorras and D.JefesMazmorra then
		if not B.jefesDe then
			local t = {}
			for _, mapa in ipairs(llamar(D.Mazmorras) or {}) do
				for _, j in ipairs(llamar(D.JefesMazmorra, mapa) or {}) do if j.npc then t[j.npc] = mapa end end
			end
			if next(t) then B.jefesDe = t end
			return t[ref]
		end
		return B.jefesDe[ref]
	end
	return nil
end
B.InstanciaDe = instanciaDe

-- Un registro cuyo nombre se pide al leerlo (llega del juego cuando llega).
local function conNombre(r, kind, id)
	return setmetatable(r, { __index = function(_, k)
		if k == "name" or k == "title" then return M.Nombre(kind, id) end
		return nil
	end })
end

local cache = setmetatable({}, { __mode = "v" })
local tienda = {} -- npc -> { [objeto] = true } con existencias limitadas
function B.Olvidar() cache = setmetatable({}, { __mode = "v" }) tienda = {} end

---------------------------------------------------------------------------
-- Objetos
---------------------------------------------------------------------------
local KIND = { mount = "mount", pet = "pet", recipe = "recipe", tabard = "tabard" }
B.KIND_DE_GRUPO = KIND

local function precioEn(D, item, o)
	local info = D.ObjetoInfo and llamar(D.ObjetoInfo, item)
	if info and (info.compra or 0) > 0 then return floor(info.compra / max(1, info.porCompra or 1) + 0.5) end
	return o and o.compra and o.compra > 0 and o.compra or nil
end

-- Lo que tiene cada comerciante con existencias limitadas (una vez por comerciante).
local function limitado(D, npc, item)
	local t = tienda[npc]
	if not t then
		t = {}
		for _, v in ipairs(D.Vende and llamar(D.Vende, npc) or {}) do
			if (v.maximo or 0) > 0 then t[v.id] = true end
		end
		tienda[npc] = t
	end
	return t[item] == true
end

local function fuentesDe(D, id, o)
	local out = {}
	local f = D.FuentesDe and llamar(D.FuentesDe, id)
	if not f and D.Fuentes then
		-- (sin el catálogo: los objetos de misión de Alfa_Datos)
		local g = llamar(D.Fuentes, id)
		if g then f = { pnj = g.pnj, obj = g.obj, vende = g.vende } end
	end
	-- 1.7.9: lo que cayó en tus bandas, por encuentro (Alfa_Mazmorras/BotinJefe.lua)
	local Maz = rawget(_G, "AlfaMazmorras")
	local v = type(Maz) == "table" and Maz.QuienLoSolto and llamar(Maz.QuienLoSolto, id)
	-- (cuántas veces, al pintarlo: cambia con cada derrota y esta ficha se queda en memoria)
	if v then out[1] = { type = "jefe", mapa = v.mapa, enc = v.enc } end
	if not f then return out end
	for _, p in ipairs(f.pnj or {}) do out[#out + 1] = { type = "drop", npc = p.id, chance = p.pct } end
	for _, p in ipairs(f.obj or {}) do out[#out + 1] = { type = "object", object = p.id, chance = p.pct } end
	-- 1.5.5 (H2): los comerciantes con lo que Alfa vio vender en Forever (AlfaDatos.VendedoresDe).
	local vende = f.vende
	local todos = D.VendedoresDe and llamar(D.VendedoresDe, id)
	if type(todos) == "table" and #todos > #(vende or {}) then vende = todos end
	local precio = (vende and vende[1]) and precioEn(D, id, o) or nil
	for _, v in ipairs(vende or {}) do
		out[#out + 1] = { type = "vendor", npc = v, cost = precio, limited = limitado(D, v, id) or nil,
			faction = o and o.repFaccion, standing = o and o.repRango }
	end
	for _, q in ipairs(f.mision or {}) do out[#out + 1] = { type = "quest", quest = q } end
	for _, q in ipairs(f.elegir or {}) do out[#out + 1] = { type = "quest", quest = q, choice = true } end
	for _, c in ipairs(f.dentro or {}) do out[#out + 1] = { type = "container", item = c.id, chance = c.pct } end
	for _, s in ipairs(f.fabrica or {}) do
		local r = D.Receta and llamar(D.Receta, s)
		out[#out + 1] = { type = "craft", spell = s, skillLine = r and r.oficio, skill = r and r.rango, recipe = r and r.ensena,
			reagents = r and r.reactivos }
	end
	for _, p in ipairs(f.pesca or {}) do out[#out + 1] = { type = "fishing", area = p.area, chance = p.pct } end
	if f.mundo then out[#out + 1] = { type = "world", minLevel = f.mundo.min, maxLevel = f.mundo.max } end
	return out
end

-- 1.7.9: un objeto que los datos no traen (lo de Forever), como lo describe el juego. nil: el juego tampoco lo sabe
-- todavía (se le pide; no se guarda: la próxima vez se vuelve a preguntar).
function B.DelJuego(id)
	local C = rawget(_G, "C_Item")
	if not C then return nil end
	local cls, sb, iv = M.Cat.Instantaneo(id)
	if not cls then
		if C.RequestLoadItemDataByID then pcall(C.RequestLoadItemDataByID, id) end
		return nil
	end
	local _, _, q, il, rq = llamar(C.GetItemInfo, id)
	return { clase = cls, subclase = sb, inv = iv, calidad = tonumber(q), ilvl = tonumber(il), req = tonumber(rq) or 0, juego = true }
end

-- 1.8.1 (punto 9): ¿alguna misión que Alfa vio en Forever lo da? (N.Aprende; un objeto de Forever que el catálogo no trae)
local recompensasVistas = 0
local function deMision(id)
	local Ap = N.Aprende
	if not (Ap and Ap.RecompensasDe) then return false end
	local r = llamar(Ap.RecompensasDe, id)
	return type(r) == "table" and (#(r.mision or {}) > 0 or #(r.elegir or {}) > 0)
end

function B.Item(id)
	id = tonumber(id)
	if not id then return nil end
	-- (1.8.1: Alfa aprendió lo que da una misión: las fichas de objetos ya armadas se rehacen)
	local Ap = N.Aprende
	if Ap and (Ap.recompensasVersion or 0) ~= recompensasVistas then
		recompensasVistas = Ap.recompensasVersion or 0
		for k in pairs(cache) do if k:sub(1, 2) == "i:" then cache[k] = nil end end
	end
	local clave = "i:" .. id
	if cache[clave] then return cache[clave] end
	local D = AD()
	local o = D and D.Objeto and llamar(D.Objeto, id)
	local delJuego, vio = not o, nil
	if delJuego then
		local Maz = rawget(_G, "AlfaMazmorras")
		vio = D and type(Maz) == "table" and Maz.QuienLoSolto and llamar(Maz.QuienLoSolto, id) or nil
		o = (vio or (D and deMision(id))) and B.DelJuego(id) or nil
	end
	if not o then return nil end
	local r = {
		id = id, kind = KIND[o.grupo] or "item", quality = type(vio) == "table" and vio.q or o.calidad, reqLevel = o.req, req = o.req, ilvl = o.ilvl,
		reqSkill = (o.oficio or 0) > 0 and o.oficio or nil, reqSkillRank = o.rango,
		repFaction = (o.repFaccion or 0) > 0 and o.repFaccion or nil, repStanding = o.repRango,
		spell = (o.hechizo or 0) > 0 and o.hechizo or nil, inv = o.inv, class = o.clase, subclass = o.subclase,
		allow = o.clases, races = o.razas, unique = o.unico, stats = o.stats, speed = (o.velocidad or 0) > 0 and o.velocidad or nil,
		startsQuest = (o.empieza or 0) > 0 and o.empieza or nil,
	}
	r.sources = fuentesDe(D, id, o)
	if #r.sources == 0 then r.status = "nosource" end
	conNombre(r, "item", id)
	if not (delJuego and not o.calidad) then cache[clave] = r end
	return r
end
function B.OlvidarItem(id) cache["i:" .. tostring(id)] = nil end

-- Lo que la ficha muestra de un objeto sin pedir nada (clase, subclase, ranura...).
function B.ObjetoRapido(id)
	local D = AD()
	return D and D.Objeto and llamar(D.Objeto, tonumber(id)) or nil
end

---------------------------------------------------------------------------
-- PNJ
---------------------------------------------------------------------------
local RANGO_ELITE = { [1] = true, [2] = true }
local RANGO_RARO = { [2] = true, [4] = true }

local function rolesDe(info)
	local out = {}
	if not info then return out end
	local es = info.es or {}
	if es.vende then out[#out + 1] = "vendor" end
	if es.repara then out[#out + 1] = "repair" end
	if es.vuelos then out[#out + 1] = "flightmaster" end
	if es.posada then out[#out + 1] = "innkeeper" end
	if es.banco then out[#out + 1] = "banker" end
	if es.subasta then out[#out + 1] = "auctioneer" end
	if es.establos then out[#out + 1] = "stablemaster" end
	if conBit(info.banderas, 2048) then out[#out + 1] = "battlemaster" end
	if conBit(info.banderas, 32) then out[#out + 1] = "spirithealer" end
	local e = info.entrenador
	if es.entrena and e then
		if e.tipo == 0 and CLASE_ARCHIVO[e.clase or 0] then out[#out + 1] = "class:" .. CLASE_ARCHIVO[e.clase] end
		if e.tipo ~= 0 then out[#out + 1] = "trainer" end
	end
	return out
end
B.RolesDe = rolesDe

-- 1.8.4 (3): ¿ya está armado? (la lista lo pregunta para no armar de un jalón todas sus filas)
function B.NpcListo(id) return cache["n:" .. tostring(tonumber(id))] ~= nil end

function B.Npc(id)
	id = tonumber(id)
	if not id then return nil end
	local clave = "n:" .. id
	if cache[clave] then return cache[clave] end
	local D = AD()
	if not D then return nil end
	local info = D.Info and llamar(D.Info, id)
	local l = lugares(id)
	if not info and #l == 0 then
		-- (uno de Forever que Alfa aprendió: solo con su nombre o sus misiones)
		local p = D.Pnj and llamar(D.Pnj, id)
		-- (1.7.9: o un jefe al que hay que llamar: sin lugar, pero en la lista de su banda)
		if not p and not instanciaDe(id) then return nil end
	end
	local rango = info and info.rango or 0
	local r = {
		id = id, level = info and info.nivelMin or nil, levelMax = info and info.nivelMax or nil,
		elite = RANGO_ELITE[rango] or nil, rare = RANGO_RARO[rango] or nil,
		boss = (rango == 3 or (D.Botin and llamar(D.Botin, id) ~= nil) or (B.jefesDe and B.jefesDe[id] ~= nil)) or nil,
		faction = info and info.lado or nil, spawns = l, instance = instanciaDe(id), roles = rolesDe(info),
	}
	local b = D.Botin and llamar(D.Botin, id)
	if b and #b > 0 then
		r.loot = {}
		for k = 1, min(8, #b) do r.loot[k] = b[k].id end
	end
	conNombre(r, "npc", id)
	-- (sin lugares en el mapa pero con puntos en el mundo: el juego aún no pasa
	-- puntos a mapas; no se guarda, la próxima vez se pregunta otra vez)
	if #l > 0 or not llamar(D.Mundo, id) or #llamar(D.Mundo, id) == 0 then cache[clave] = r end
	return r
end

---------------------------------------------------------------------------
-- Objetos del mundo (cofres, vetas, hierbas, bancos de peces)
---------------------------------------------------------------------------
function B.Object(id)
	id = tonumber(id)
	if not id then return nil end
	local clave = "o:" .. id
	if cache[clave] then return cache[clave] end
	local D = AD()
	if not D then return nil end
	local l = lugares(-id)
	local info = D.ObjetoMundoInfo and llamar(D.ObjetoMundoInfo, id)
	if #l == 0 and not info then
		local p = D.ObjetoMundo and llamar(D.ObjetoMundo, id)
		if not p then return nil end
	end
	local r = { id = id, spawns = l, clase = info and info.clase or nil, treasure = info and info.clase == "cofre" or nil }
	conNombre(r, "object", id)
	if #l > 0 or not llamar(D.Mundo, -id) or #llamar(D.Mundo, -id) == 0 then cache[clave] = r end
	return r
end

---------------------------------------------------------------------------
-- Misiones
---------------------------------------------------------------------------
local function separar(refs)
	local npc, obj = {}, {}
	for _, x in ipairs(refs or {}) do
		if x > 0 then npc[#npc + 1] = x elseif x < 0 then obj[#obj + 1] = -x end
	end
	return npc, obj
end

-- La zona de una misión: el mapa donde la dan (o donde se hace, o se entrega).
local function zonaDe(m)
	for _, lista in ipairs({ m.inicio or {}, m.fin or {} }) do
		for _, ref in ipairs(lista) do
			local l = lugares(ref)
			if l[1] then return l[1].map end
		end
	end
	if type(m.lugarInicio) == "table" and m.lugarInicio.map then return m.lugarInicio.map end
	return nil
end

function B.Quest(id)
	id = tonumber(id)
	if not id then return nil end
	local clave = "q:" .. id
	if cache[clave] then return cache[clave] end
	local D = AD()
	local m = D and D.Mision and llamar(D.Mision, id)
	if not m then return nil end
	local da, daObj = separar(m.inicio)
	local recibe, recibeObj = separar(m.fin)
	local r = {
		id = id, level = (m.nivel or 0) > 0 and m.nivel or nil, minLevel = (m.min or 0) > 0 and m.min or nil,
		faction = D.Lado and llamar(D.Lado, id) or nil, races = (m.razas or 0) > 0 and m.razas or nil,
		classes = (m.clases or 0) > 0 and m.clases or nil,
		start = { npc = da, object = daObj, item = m.conObjeto or {} }, ["end"] = { npc = recibe, object = recibeObj },
		objectives = {}, pre = {}, preAny = {}, rewards = {}, choices = {}, xp = (m.xp or 0) > 0 and m.xp or nil,
		money = (m.dinero or 0) > 0 and m.dinero or nil, limit = m.limite, area = m.area,
	}
	local o = m.objetivos or {}
	for k = 1, #o - 2, 3 do
		local t = o[k] == 1 and "kill" or o[k] == 2 and "item" or o[k] == 3 and "object" or nil
		if t then r.objectives[#r.objectives + 1] = { type = t, id = o[k + 1], count = o[k + 2] } end
	end
	for _, p in ipairs(m.antes or {}) do if p > 0 then r.pre[#r.pre + 1] = p end end
	for _, g in ipairs(m.antesUna or {}) do for _, p in ipairs(g) do r.preAny[#r.preAny + 1] = p end end
	for _, x in ipairs(m.recompensas or {}) do r.rewards[#r.rewards + 1] = x.id end
	for _, x in ipairs(m.elegir or {}) do r.choices[#r.choices + 1] = x.id end
	r.rep = m.rep
	r.zone = zonaDe(m)
	conNombre(r, "quest", id)
	cache[clave] = r
	return r
end

function B.FollowUps(id)
	local D = AD()
	local out = {}
	for _, q in ipairs(D and D.Siguientes and llamar(D.Siguientes, id) or {}) do out[#out + 1] = { id = q } end
	return out
end

---------------------------------------------------------------------------
-- Hechizos (las monturas de clase), facciones, instancias y zonas
---------------------------------------------------------------------------
-- Las monturas de clase: el hechizo y su clase (lo demás lo dice el juego).
B.MONTURAS_CLASE = { [5784] = "WARLOCK", [23161] = "WARLOCK", [13819] = "PALADIN", [23214] = "PALADIN" }

function B.Spell(id)
	id = tonumber(id)
	if not id then return nil end
	local clase = B.MONTURAS_CLASE[id]
	local nombre = M.Nombre("mountspell", id)
	if not clase and nombre == tostring(id) then return nil end
	return { id = id, kind = "mount", class = clase, name = nombre }
end

-- El bando de una facción con reputación (las de las ciudades y los campos de batalla).
local LADO_FACCION = { [72] = "Alliance", [47] = "Alliance", [54] = "Alliance", [69] = "Alliance", [730] = "Alliance",
	[890] = "Alliance", [509] = "Alliance", [471] = "Alliance", [2779] = "Alliance",
	[76] = "Horde", [81] = "Horde", [68] = "Horde", [530] = "Horde", [729] = "Horde", [889] = "Horde", [510] = "Horde", [2778] = "Horde" }
function B.Faction(id)
	id = tonumber(id)
	if not id then return nil end
	local D = AD()
	local nombre = D and llamar(D.Nombre, "faccion", id)
	return { id = id, name = nombre or format(L["Facción %d"], id), side = LADO_FACCION[id] }
end

-- Una mazmorra o banda por su mapa de instancia.
function B.Instance(mapa)
	mapa = tonumber(mapa)
	local D = AD()
	local z = mapa and D and D.Mazmorra and llamar(D.Mazmorra, mapa)
	if not z then
		-- 1.7.9: las de Forever, que las bases no traen: su nombre (lo da el juego) y si es banda
		local Maz = rawget(_G, "AlfaMazmorras")
		local x = mapa and type(Maz) == "table" and Maz.DeForever and llamar(Maz.DeForever, mapa)
		local banda
		if x then banda = x.banda elseif mapa and type(Maz) == "table" and Maz.Bandas then banda = (llamar(Maz.Bandas) or {})[mapa] end
		if banda == nil then return nil end
		return { key = x and Maz.Clave(mapa) or mapa, map = mapa, name = M.Nombre("instance", mapa), kind = banda and "raid" or "dungeon",
			levels = x and x.nivel and { x.nivel, x.nivel } or nil }
	end
	local e = D.EntradaMazmorra and llamar(D.EntradaMazmorra, mapa)
	local AM = rawget(_G, "AlfaMazmorras")
	local clave = AM and type(AM.Clave) == "function" and llamar(AM.Clave, mapa) or mapa
	return { key = clave, map = mapa, name = M.Nombre("instance", mapa), kind = z.tipo,
		levels = z.min and { z.min, z.max or z.min } or nil, entrance = e }
end

function B.Zone(id)
	local n = M.Zona(id)
	return n and { id = id, name = n } or nil
end

---------------------------------------------------------------------------
-- Las listas de cada grupo (para el catálogo y los índices)
---------------------------------------------------------------------------
local listas = {}
function B.OlvidarListas() listas = {} end

-- Todos los ids de un tipo de AlfaDatos, en orden (solo números: rápido).
local function idsDe(tipo)
	local D = AD()
	local out = {}
	if not D then return out end
	if tipo == "catalogo" then
		if D.CadaObjeto then D.CadaObjeto(function(i) out[#out + 1] = i end) end
	elseif D.Cada then
		D.Cada(tipo, function(i) out[#out + 1] = i end)
	end
	return out
end
B.IdsDe = idsDe

-- Las zonas del juego (los continentes y sus zonas, del propio C_Map).
local function zonas()
	local Cm = rawget(_G, "C_Map")
	local out, visto = {}, {}
	if not (Cm and Cm.GetMapChildrenInfo) then return out end
	local tipoZona = Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
	for _, raiz in ipairs({ 946, 947 }) do
		for _, z in ipairs(llamar(Cm.GetMapChildrenInfo, raiz, tipoZona, true) or {}) do
			if type(z) == "table" and z.mapID and not visto[z.mapID] then
				visto[z.mapID] = true
				out[#out + 1] = z.mapID
			end
		end
	end
	sort(out)
	return out
end
B.Zonas = zonas

-- B.Each(kind, fn(id))   fn -> false para (como el de antes)
function B.Each(kind, fn)
	if type(fn) ~= "function" then return end
	local D = AD()
	if not D then return end
	local lista = listas[kind]
	if not lista then
		lista = {}
		if kind == "item" or kind == "mount" or kind == "pet" or kind == "recipe" or kind == "tabard" then
			for _, i in ipairs(idsDe("catalogo")) do
				local o = llamar(D.Objeto, i)
				if o and (KIND[o.grupo] or "item") == kind then lista[#lista + 1] = i end
			end
		elseif kind == "npc" or kind == "rare" then
			for _, i in ipairs(idsDe("pnj")) do
				local info = llamar(D.Info, i)
				local raro = info and RANGO_RARO[info.rango] or false
				if (kind == "rare") == raro then lista[#lista + 1] = i end
			end
		elseif kind == "object" or kind == "treasure" then
			for _, i in ipairs(idsDe("objetos_mundo")) do
				local info = kind == "treasure" and llamar(D.ObjetoMundoInfo, i)
				if kind == "object" or (info and info.clase == "cofre") then lista[#lista + 1] = i end
			end
		elseif kind == "quest" then
			lista = idsDe("misiones")
		elseif kind == "instance" then
			lista = D.Mazmorras and llamar(D.Mazmorras) or {}
		elseif kind == "zone" then
			lista = zonas()
		elseif kind == "spell" then
			for sid in pairs(B.MONTURAS_CLASE) do lista[#lista + 1] = sid end
			sort(lista)
		end
		if #lista > 0 then listas[kind] = lista end
	end
	for k = 1, #lista do
		if fn(lista[k], M.NombreSiSe(kind == "spell" and "mountspell" or kind, lista[k])) == false then return end
	end
end

-- Los PNJ con un oficio: { id, ... } (los arma una vez; el catálogo de PNJ los
-- deja listos al armarse).
local roles
function B.PonerRoles(t) roles = t end
function B.WithRole(rol)
	if not roles then
		local D = AD()
		roles = {}
		for _, i in ipairs(D and idsDe("pnj_info") or {}) do
			for _, r in ipairs(rolesDe(llamar(D.Info, i))) do
				local l = roles[r]
				if not l then l = {} roles[r] = l end
				l[#l + 1] = i
			end
		end
	end
	return roles[rol] or {}
end

-- Cuántos hay de cada grupo (para la página): solo si ya se armaron.
function B.Meta()
	local c = {}
	local alguno = false
	for k, l in pairs(listas) do c[k] = #l alguno = true end
	local Cat = M.Cat
	if Cat then
		for _, t in ipairs(M.TIPOS) do
			local col = Cat.Col(t.clave)
			if col then
				alguno = true
				for _, k in ipairs(t.kinds) do c[k] = nil end
				c[t.kinds[1]] = col.n
			end
		end
	end
	return alguno and { counts = c } or nil
end

---------------------------------------------------------------------------
-- M.Lk: las fuentes para ti (de lo que puedes hacer a lo que no, y lo más
-- cerca primero)
---------------------------------------------------------------------------
local A_PIE = 7            -- yardas por segundo (solo sin N.Viaje)
local OTRO_CONTINENTE = 3600

function Lk.MAX_LEVEL()
	local f = rawget(_G, "GetMaxPlayerLevel")
	local n = f and N.LeerNumero(llamar(f)) or nil
	return (type(n) == "number" and n > 0) and n or 60
end

-- La parte de la experiencia de una misión a tu nivel (como el juego clásico):
-- toda hasta 5 niveles arriba de la misión; luego 80, 60, 40, 20 % y desde 10 arriba, 10 %.
function Lk.Share(nivel, nivelMision)
	nivel, nivelMision = tonumber(nivel), tonumber(nivelMision)
	if not (nivel and nivelMision) then return 1 end
	local d = nivel - nivelMision
	if d <= 5 then return 1 end
	if d == 6 then return 0.8 end
	if d == 7 then return 0.6 end
	if d == 8 then return 0.4 end
	if d == 9 then return 0.2 end
	return 0.1
end

function Lk.PlayerInfo()
	local Cl = N.Cliente
	local p = Cl and Cl.Jugador and Cl.Jugador() or {}
	local raza = UnitRace and N.LeerNumero((select(3, UnitRace("player")))) or nil
	local clase = UnitClass and N.LeerNumero((select(3, UnitClass("player")))) or nil
	local f = p.faction
	return { level = p.level or 1, side = f == "Alliance" and "A" or f == "Horde" and "H" or nil,
		race = p.race, raceId = raza, class = p.class, classId = clase }
end

function Lk.SideOK(lado, p)
	if not lado or lado == "AH" or lado == "HA" then return true end
	p = p or Lk.PlayerInfo()
	return not p.side or lado == p.side
end

function Lk.QuestSide(q)
	if type(q) ~= "table" then return nil end
	if q.faction then return q.faction end
	local r = q.races
	if type(r) == "number" and r > 0 then
		local a, h = false, false
		for b = 0, 7 do
			local bit = 2 ^ b
			if conBit(r, bit) then if ALIANZA % (bit * 2) >= bit then a = true else h = true end end
		end
		if a and not h then return "A" end
		if h and not a then return "H" end
	end
	return nil
end

-- Por qué no la puedes tomar: "faction" | "race" | "class" | "done" | "level" | nil
function Lk.QuestBlock(q, p)
	if type(q) ~= "table" then return nil end
	p = p or Lk.PlayerInfo()
	local side = Lk.QuestSide(q)
	if side and p.side and side ~= p.side then return "faction" end
	if type(q.races) == "number" and q.races > 0 and p.raceId and p.raceId <= 8 and not conBit(q.races, 2 ^ (p.raceId - 1)) then return "race" end
	if type(q.classes) == "number" and q.classes > 0 and p.classId and not conBit(q.classes, 2 ^ (p.classId - 1)) then return "class" end
	local Cl = N.Cliente
	if q.id and Cl and Cl.MisionHecha and Cl.MisionHecha(q.id) then return "done" end
	if q.minLevel and p.level and q.minLevel > p.level then return "level" end
	return nil
end

-- Para quién es (si es solo de unas razas o clases): { races = { archivo }, classes = { archivo } } | nil
function Lk.QuestFor(q)
	if type(q) ~= "table" then return nil end
	local out = { races = {}, classes = {} }
	local r, c = q.races, q.classes
	if type(r) == "number" and r > 0 and r ~= ALIANZA and r ~= HORDA and r ~= ALIANZA + HORDA then
		for id = 1, 8 do if conBit(r, 2 ^ (id - 1)) then out.races[#out.races + 1] = RAZA_ARCHIVO[id] end end
	end
	if type(c) == "number" and c > 0 and c ~= 1535 and c ~= 1503 then
		for id = 1, 11 do
			if CLASE_ARCHIVO[id] and conBit(c, 2 ^ (id - 1)) then out.classes[#out.classes + 1] = CLASE_ARCHIVO[id] end
		end
		if #out.classes >= 9 then out.classes = {} end
	end
	if #out.races == 0 and #out.classes == 0 then return nil end
	return out
end

function Lk.ProfessionName(linea)
	local Cl = N.Cliente
	local n = Cl and Cl.NombreOficio and llamar(Cl.NombreOficio, linea)
	return type(n) == "string" and n ~= "" and n or nil
end

-- Segundos de un punto a otro en línea recta (otro continente: una hora).
-- 1.5.5 (NAV11): con la cuenta única de N.Viaje (V.SegundosEntre: la recta × su rodeo, a tu
-- paso de verdad), la misma que la flecha, el mapa y el rastreador. Antes: la recta / 7.
local function alMundo(p)
	local Cl = N.Cliente
	if not (Cl and Cl.MapaAMundo and type(p) == "table" and p.map and p.x and p.y) then return nil end
	local c, wx, wy = llamar(Cl.MapaAMundo, p.map, p.x, p.y, p.f)
	if type(c) ~= "number" or type(wx) ~= "number" or type(wy) ~= "number" then return nil end
	return c, wx, wy
end
Lk.AlMundo = alMundo
-- Los segundos por yarda en recta de N.Viaje (V.Segundos es lineal: yardas × rodeo / tu paso):
-- se preguntan una vez por cuadro, no por cada lugar de cada fila.
local porYarda, porYardaEn
local function segundosPorYarda()
	local ahora = GetTime and GetTime() or 0
	if porYarda and porYardaEn == ahora then return porYarda end
	local V = N.Viaje
	local s = type(V) == "table" and type(V.Segundos) == "function" and N.LeerNumero((llamar(V.Segundos, 1000, { recta = true }))) or nil
	porYarda, porYardaEn = (s and s > 0) and s / 1000 or 1 / A_PIE, ahora
	return porYarda
end
local function segundosEntre(c, x1, y1, x2, y2)
	return sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) * segundosPorYarda()
end
Lk.SegundosEntre = segundosEntre
local function viaje(desde, hasta)
	local c1, x1, y1 = alMundo(desde)
	local c2, x2, y2 = alMundo(hasta)
	if not (c1 and c2) then return nil end
	if c1 ~= c2 then return OTRO_CONTINENTE end
	return segundosEntre(c1, x1, y1, x2, y2)
end
Lk.Viaje = viaje

-- -> el lugar más cercano, segundos | nil (sin tu lugar: el primero)
-- (1.5.5: tu lugar al mundo una sola vez, no una por cada lugar)
function Lk.Nearest(spawns, desde)
	if type(spawns) ~= "table" or not spawns[1] then return nil end
	if not desde then return spawns[1], nil end
	local c0, x0, y0 = alMundo(desde)
	if not c0 then return spawns[1], nil end
	local mejor, dm, otro
	for _, s in ipairs(spawns) do
		N.Respiro() -- (1.9.1: una veta tiene cientos de lugares)
		local c, x, y = alMundo(s)
		if c == c0 then
			local d = (x - x0) ^ 2 + (y - y0) ^ 2
			if not dm or d < dm then mejor, dm = s, d end
		elseif c and not otro then
			otro = s
		end
	end
	if mejor then return mejor, sqrt(dm) * segundosPorYarda() end
	if otro then return otro, OTRO_CONTINENTE end
	return spawns[1], nil
end

-- Una fila de fuente: { type, src, label, map, x, y, f, z, zone, travel, available, why, chance,
--   price, guideable, instance }
local function fila(tipo, src, label)
	return { type = tipo, src = src, label = label, available = true, chance = src and src.chance or nil }
end
local function ubicar(r, spawns, desde)
	local s, t = Lk.Nearest(spawns, desde)
	if s then
		r.map, r.x, r.y, r.z = s.map, s.x, s.y, s.z
		r.zone = M.Zona(s.map)
		r.travel = t
		r.guideable = true
	end
end
local function bloquear(r, why) r.available, r.why = false, why end

local function rangoOficio(linea)
	local Cl = N.Cliente
	local r = Cl and Cl.RangoOficio and llamar(Cl.RangoOficio, linea)
	return tonumber(r)
end

-- 1.5.5 (H2): con muchos comerciantes (el agua: 192) la ficha armaba una fila por cada uno
-- (230 filas, 22-33 ms al abrirla). Ahora se arman los Lk.VENDEDORES más cercanos a ti (los de tu
-- lado primero; en recta, con los lugares de AlfaDatos.Mundo, sin armar su ficha) y los demás
-- quedan en la cuenta: «y N más» los arma todos al pedirlos (Lk.VerTodosVendedores). Con hasta
-- Lk.VENDEDORES + Lk.HOLGURA, todos de una vez.
Lk.VENDEDORES, Lk.HOLGURA = 8, 2
local todosVendedores = {} -- "kind:id" -> true: pediste verlos todos
function Lk.VerTodosVendedores(kind, id, si)
	local clave = tostring(kind) .. ":" .. tostring(id)
	todosVendedores[clave] = si ~= false or nil
	if Lk.ResetSources then Lk.ResetSources(clave) end
end
function Lk.TodosVendedores(kind, id) return todosVendedores[tostring(kind) .. ":" .. tostring(id)] == true end

-- De las fuentes «vendor», las que se arman (un conjunto) y cuántas quedan fuera.
local function vendedoresCercanos(fuentes, desde, p)
	local lista = {}
	for _, s in ipairs(fuentes) do if s.type == "vendor" then lista[#lista + 1] = s end end
	if #lista <= Lk.VENDEDORES + Lk.HOLGURA then return nil, 0 end
	local D = AD()
	local c0, x0, y0 = alMundo(desde)
	local dist, pos = {}, {}
	for i, s in ipairs(lista) do
		pos[s] = i
		if c0 and D and D.Mundo then
			local dm
			for _, w in ipairs(llamar(D.Mundo, s.npc) or {}) do
				if w.c == c0 and w.wx and w.wy then
					local d = (w.wx - x0) ^ 2 + (w.wy - y0) ^ 2
					if not dm or d < dm then dm = d end
				end
			end
			dist[s] = dm
		end
	end
	sort(lista, function(a, b)
		local da, db = dist[a], dist[b]
		if (da ~= nil) ~= (db ~= nil) then return da ~= nil end
		if da and db and da ~= db then return da < db end
		return pos[a] < pos[b]
	end)
	-- De los más cercanos, los de tu lado (el lado solo se pregunta a los que se recorren);
	-- si no alcanzan, los que siguen.
	local lado = p and p.side
	local elegidos, n = {}, 0
	for _, s in ipairs(lista) do
		if n >= Lk.VENDEDORES then break end
		local i2 = lado and D and D.Info and llamar(D.Info, s.npc)
		if not (type(i2) == "table" and i2.lado and i2.lado ~= lado) then elegidos[s], n = true, n + 1 end
	end
	for _, s in ipairs(lista) do
		if n >= Lk.VENDEDORES then break end
		if not elegidos[s] then elegidos[s], n = true, n + 1 end
	end
	return elegidos, #lista - n
end
Lk.VendedoresCercanos = vendedoresCercanos

-- 1.8.1 (punto 8): la cadena de una misión que da el objeto, de la única cuenta (AlfaRuta.CadenaDeObjeto,
-- Rutas/CadenaObjeto.lua). -> la opción de esa misión | nil (Rutas apagado o sin datos)
local function cadenaDe(item, qid)
	local R = rawget(_G, "AlfaRuta")
	local c = type(R) == "table" and llamar(R.CadenaDeObjeto, item) or nil
	if type(c) ~= "table" then return nil end
	for _, o in ipairs(c.opciones or {}) do if o.mision == qid then return o end end
	return nil
end
Lk.CadenaDe = cadenaDe

local function filasObjeto(id, p, desde, todos)
	local rec = B.Item(id)
	local out = {}
	if not rec then return out end
	local elegidos, ocultos = nil, 0
	if not todos then elegidos, ocultos = vendedoresCercanos(rec.sources or {}, desde, p) end
	N.Respiro()
	out.vendedoresOcultos = ocultos > 0 and ocultos or nil
	for _, s in ipairs(rec.sources or {}) do
		N.Respiro() -- (1.9.1, 26: al abrir su ficha, entre fuente y fuente)
		local t = s.type
		local r
		if t == "vendor" and elegidos and not elegidos[s] then
			t = nil -- (fuera de los más cercanos: «y N más»)
		end
		if t == "drop" then
			local n = B.Npc(s.npc)
			r = fila("drop", s, M.Nombre("npc", s.npc))
			r.instance = n and n.instance or nil
			if n and not r.instance then ubicar(r, n.spawns, desde) end
			if n and n.instance then
				local i = B.Instance(n.instance)
				local e = i and i.entrance
				if e then r.map, r.x, r.y, r.zone, r.travel, r.guideable = e.map, e.x, e.y, M.Zona(e.map), viaje(desde, e), true end
			end
		elseif t == "jefe" then
			-- 1.7.9: si los datos ya dicen qué jefe lo suelta, con su %, sobra
			local conPct = false
			for _, x in ipairs(rec.sources) do
				local n = x.type == "drop" and B.Npc(x.npc)
				if n and n.instance == s.mapa then conPct = true end
			end
			if not conPct then
				local Maz = rawget(_G, "AlfaMazmorras")
				r = fila("jefe", s, s.enc > 0 and Maz and llamar(Maz.NombreJefeVisto, s.mapa, s.enc) or nil)
				r.instance = s.mapa
			end
		elseif t == "vendor" then
			local n = B.Npc(s.npc)
			r = fila("vendor", s, M.Nombre("npc", s.npc))
			r.price = s.cost
			if n then ubicar(r, n.spawns, desde) end
			if n and not Lk.SideOK(n.faction, p) then bloquear(r, "faction") end
			if rec.reqSkill and (rangoOficio(rec.reqSkill) or 0) < (rec.reqSkillRank or 0) then bloquear(r, "profession") end
			if s.faction and s.faction > 0 then
				local okR, st = pcall(N.Cliente.Reputacion or function() return nil end, s.faction)
				-- (el juego da la reacción, 1-8; la base pide el rango, 0-7)
				if okR and type(st) == "number" and s.standing and st < s.standing + 1 then bloquear(r, "reputation") end
			end
		elseif t == "quest" then
			local q = B.Quest(s.quest)
			r = fila("quest", s, M.Nombre("quest", s.quest))
			if q then
				-- 1.8.1 (punto 8): con previas que te faltan no está «disponible»: dice cuántas y «Guíame» te lleva a
				-- la primera que te falta (antes, con quien da la última).
				local o = cadenaDe(id, s.quest)
				local ir = q
				if o and o.puede and o.primera and o.primera ~= s.quest and (o.faltan or 0) > 1 then
					r.faltan, r.primera = o.faltan - 1, o.primera
					r.labelIr = M.Nombre("quest", o.primera)
					ir = B.Quest(o.primera) or q
				end
				local da = {}
				for _, x in ipairs(ir.start.npc) do local n = B.Npc(x) for _, l in ipairs(n and n.spawns or {}) do da[#da + 1] = l end end
				for _, x in ipairs(ir.start.object) do local ob = B.Object(x) for _, l in ipairs(ob and ob.spawns or {}) do da[#da + 1] = l end end
				ubicar(r, da, desde)
				local why = Lk.QuestBlock(q, p)
				if why then bloquear(r, why) elseif r.faltan then bloquear(r, "pre") end
			end
			r.chance = not s.choice and 100 or nil
		elseif t == "object" then
			local o = B.Object(s.object)
			r = fila("object", s, M.Nombre("object", s.object))
			if o then ubicar(r, o.spawns, desde) end
			-- (1.7.9: el cofre de un jefe dice su banda)
			r.instance = M.BotinJefe.DeCofre(s.object)
		elseif t == "container" then
			r = fila("container", s, M.Nombre("item", s.item))
		elseif t == "craft" then
			r = fila("craft", s, M.NombreProfesion(s.skillLine))
			local tengo = rangoOficio(s.skillLine)
			if s.skillLine and not tengo then bloquear(r, "profession") end
		elseif t == "fishing" then
			local D = AD()
			r = fila("fishing", s, D and llamar(D.Nombre, "area", s.area) or L["Pesca"])
			local pz = D and D.Pesca and llamar(D.Pesca, s.area)
			r.skill = pz and pz.nivel or nil
		elseif t == "world" then
			r = fila("world", s, L["Cualquier criatura de su nivel"])
		end
		if r then out[#out + 1] = r end
	end
	return out
end

local function filasLugares(spawns, desde, p, lado)
	local out = {}
	for _, s in ipairs(spawns or {}) do
		local r = { type = "spawn", map = s.map, x = s.x, y = s.y, z = s.z, zone = M.Zona(s.map), travel = viaje(desde, s),
			available = true, guideable = true, hostile = (lado and not Lk.SideOK(lado, p)) or nil }
		out[#out + 1] = r
	end
	return out
end

-- 1.5.1: lo que tarda conseguirlo de verdad: el camino más lo que tardas en que
-- caiga (matanzas o aperturas esperadas = 100 / probabilidad, unos POR_INTENTO
-- segundos cada una). Un enemigo cercano con 0,3 % ya no le gana a uno con 40 %.
-- Lo que se compra o da una misión (sin probabilidad o 100 %) no suma espera.
Lk.POR_INTENTO = 20 -- segundos por enemigo (pelear y saquear) o por cofre
function Lk.Espera(r)
	local c = type(r) == "table" and tonumber(r.chance) or nil
	if not c or c >= 100 then return 0 end
	if c <= 0 then return OTRO_CONTINENTE * 10 end
	if r.type ~= "drop" and r.type ~= "object" and r.type ~= "container" and r.type ~= "fishing" then return 0 end
	return (100 / c) * Lk.POR_INTENTO
end
function Lk.Puntaje(r)
	if type(r) ~= "table" or not r.travel then return nil end
	return r.travel + Lk.Espera(r)
end

-- 1.5.9 (la regla de nivel de Alfa, AlfaDatos.Alto): 0 de tu nivel; el nivel de la criatura si te queda
-- alta o es de élite; 1 en tierra del otro bando y 100 si casi nunca cae (van después de lo tuyo).
function Lk.Alta(r)
	local D = AD()
	if type(r) ~= "table" or not (D and D.Alto) or (r.type ~= "drop" and r.type ~= "object") or r.instance then return 0 end
	local n = r.type == "drop" and type(r.src) == "table" and llamar(D.Alto, r.src.npc) or nil
	if n then return n end
	if Lk.Espera(r) > (D.PACIENCIA or 3600) then return 100 end
	return r.map and llamar(D.TierraAjena, r.map) and 1 or 0
end

local function ordenar(lista)
	local pos = {}
	for k, r in ipairs(lista) do
		pos[r] = k
		r.score = Lk.Puntaje(r)
		r.alta = Lk.Alta(r)
	end
	sort(lista, function(a, b)
		if a.available ~= b.available then return a.available end
		if a.alta ~= b.alta then return a.alta < b.alta end
		local ta, tb = a.score, b.score
		if ta and tb and ta ~= tb then return ta < tb end
		if (ta ~= nil) ~= (tb ~= nil) then return ta ~= nil end
		local ca, cb = a.chance or 0, b.chance or 0
		if ca ~= cb then return ca > cb end
		return pos[a] < pos[b]
	end)
	return lista
end
Lk.Ordenar = ordenar

-- Lookup.Sources de antes, propio: kind "item" | "mount" | "pet" | "recipe" | "tabard",
-- "npc" | "rare", "object" | "treasure", "quest". -> lista, entidad
local recientes, cuandoRecientes = {}, {}
function Lk.Sources(kind, id)
	local clave = tostring(kind) .. ":" .. tostring(id)
	local ahora = GetTime and GetTime() or 0
	if recientes[clave] and ahora - (cuandoRecientes[clave] or 0) < 5 then return recientes[clave] end
	local p, desde = Lk.PlayerInfo(), M.Aqui()
	local lista
	if M.ES_OBJETO[kind] then
		lista = filasObjeto(id, p, desde, todosVendedores[clave])
	elseif kind == "npc" or kind == "rare" then
		local n = B.Npc(id)
		lista = filasLugares(n and n.spawns, desde, p, n and n.faction)
	elseif kind == "object" or kind == "treasure" then
		local o = B.Object(id)
		lista = filasLugares(o and o.spawns, desde, p, nil)
	elseif kind == "quest" then
		local q = B.Quest(id)
		local da = {}
		for _, x in ipairs(q and q.start.npc or {}) do local n = B.Npc(x) for _, l in ipairs(n and n.spawns or {}) do da[#da + 1] = l end end
		-- 1.5.1: también la empieza un objeto del mundo (un cartel, un libro)
		for _, x in ipairs(q and q.start.object or {}) do local o = B.Object(x) for _, l in ipairs(o and o.spawns or {}) do da[#da + 1] = l end end
		lista = filasLugares(da, desde, p, nil)
	else
		lista = {}
	end
	ordenar(lista)
	recientes[clave], cuandoRecientes[clave] = lista, ahora
	return lista
end
function Lk.ResetSources(clave)
	if clave then recientes[clave], cuandoRecientes[clave] = nil, nil return end
	recientes, cuandoRecientes = {}, {}
end

-- La mejor de una lista ya ordenada: la primera que puedes, con lugar si hay;
-- si ninguna es para ti todavía, la primera con lugar (la ficha la dice tenue).
function Lk.BestSource(lista)
	local primera, conLugar
	for _, r in ipairs(lista or {}) do
		if r.available then
			if r.map then return r end
			primera = primera or r
		elseif r.map then
			conLugar = conLugar or r
		end
	end
	return primera or conLugar or (lista and lista[1])
end

-- Una línea corta de dónde sale (para Builds y los cuadros): «Lo suelta X (20 %)».
function Lk.Subtitle(kind, id)
	local r = Lk.BestSource(Lk.Sources(kind or "item", id))
	if not r then return nil end
	if r.type == "drop" then return format(L["Lo suelta %s"], r.label or "?") .. (r.chance and (" (" .. M.Porcentaje(r.chance) .. ")") or "") end
	if r.type == "vendor" then return format(L["Lo vende %s"], r.label or "?") end
	if r.type == "quest" then return format(L["Misión: %s"], r.label or "?") end
	if r.type == "craft" then return format(L["Se fabrica (%s)"], r.label or "?") end
	if r.type == "object" then return r.label end
	return nil
end

-- El historial de raros de este reino (lo que anota el aviso de raros; solo se lee).
function B.HistorialRaros()
	-- 1.5.0 (oleada 3): el de Alfa (Alfa_Nucleo/Raros.lua; la migración 7 copió el del motor).
	local Ra = rawget(_G, "AlfaRaros")
	if type(Ra) == "table" and type(Ra.Historial) == "function" then
		local ok, h = pcall(Ra.Historial)
		if ok and type(h) == "table" then return next(h) ~= nil and h or nil end
	end
	local db = rawget(_G, "AlfaDB")
	local h = type(db) == "table" and type(db.rares) == "table" and type(db.rares.history) == "table" and db.rares.history or nil
	if not h then return nil end
	local reino = GetRealmName and GetRealmName()
	if type(reino) ~= "string" or N.Secreto(reino) or reino == "" then reino = "?" end
	return type(h[reino]) == "table" and h[reino] or nil
end
