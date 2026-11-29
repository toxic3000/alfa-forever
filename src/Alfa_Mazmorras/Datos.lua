-- Alfa - Mazmorras: datos y progreso (toxic3000 / La Jauría). GPL-3.0.
--
-- Lee el diario del motor (Alfa.Dungeons: misiones, jefes, entrada), que
-- desde la 1.0 solo se ve a través de esta página (Reemplazos.lua), y le
-- suma lo que el motor no tiene:
--   * el botín de cada jefe, del Codex (Codex.Instance(key).bosses[i].items y
--     las fuentes de cada objeto, Codex.Item(id).sources: "drop" con su PNJ y
--     su probabilidad);
--   * los consejos por jefe (Consejos/*.lua, M.Consejos[key][id del PNJ]);
--   * el progreso de este personaje: jefes vencidos (ENCOUNTER_END y
--     BOSS_KILL, que dan el id del encuentro: el mismo `encounter` de las
--     páginas del motor), mazmorras hechas (su último jefe de encuentro),
--     botín obtenido (CHAT_MSG_LOOT dentro de la mazmorra, y lo que ya tienes)
--     y las pruebas por misiones entregadas (un jefe cuya misión de matarlo
--     ya entregaste está vencido).
-- Dentro de las mazmorras casi todo sobre los enemigos es secreto y no hay
-- registro de combate: aquí no se calcula nada del enemigo, solo se leen los
-- eventos de fin de encuentro y lo que el propio jugador recibe.
--
-- Datos por personaje (N.DatosPersonaje("mazmorras")):
--   hechas[key] = { veces = n, t = última vez, desde = primera, por = "jefe"|"antes"|"mision" }
--   jefes[key][idJefe] = { t = cuándo, por = "jefe"|"mision" }
--   botin[idObjeto] = { k = key, j = idJefe | nil, t = cuándo, por = "botin"|"tienes" }
-- Datos de la cuenta (N.Datos("mazmorras")):
--   entradas[key] = { mapa, m, x, y, f, nombre, min, max, tipo, jefes }   -- para el
--     minimapa y para saber en qué mazmorra estás sin cargar el Codex.
--
-- idJefe: el id de su PNJ como texto ("644"), "o<id>" para un cofre,
-- "e<encuentro>" para un grupo sin PNJ (Los enanos perdidos).

local ADDON, M = ...
local N = AlfaNucleo
local A = N.A
local L = N.Textos(M.EN)

local D = {}
M.D = D
local ID = "mazmorras"
D.ID = ID

local type, pairs, ipairs, tonumber, tostring, pcall, next = type, pairs, ipairs, tonumber, tostring, pcall, next
local floor = math.floor
local sort = table.sort
local format, lower, find, match = string.format, string.lower, string.find, string.match

---------------------------------------------------------------------------
-- Ayudas
---------------------------------------------------------------------------

local function secreto(v)
	local C = N.Cliente
	if C and C.Secreto then return C.Secreto(v) == true end
	return N.Secreto(v)
end

local function legible(v)
	if secreto(v) then return nil end
	return v
end
D.Legible = legible

local function ahora()
	local C = N.Cliente
	local t = C and C.Ahora and C.Ahora()
	if type(t) == "number" then return t end
	return time and time() or 0
end
D.Ahora = ahora

-- 1.3.7b: todo lo que da la función (antes solo 4 valores: el spellID de
-- UnitBuff, el décimo, llegaba nil).
local function llamar(fn, ...)
	if type(fn) ~= "function" then return nil end
	local r = { pcall(fn, ...) }
	if not r[1] or table.maxn(r) < 2 then return nil end
	return unpack(r, 2, table.maxn(r))
end
D.Llamar = llamar

-- Oyentes internos (la vista y la capa del minimapa): fn(que)
local oyentes = {}
function D.AlCambiar(fn) oyentes[#oyentes + 1] = fn end
function D.Avisar(que)
	for i = 1, #oyentes do
		local ok, err = pcall(oyentes[i], que)
		if not ok and geterrorhandler then geterrorhandler()(err) end
	end
end

-- Tu nivel y tu bando ("A", "H" o nil).
function D.Nivel()
	local C = N.Cliente
	local info = C and llamar(C.Jugador)
	if type(info) == "table" and type(info.level) == "number" then return info.level end
	local n = UnitLevel and legible(UnitLevel("player"))
	return type(n) == "number" and n or 1
end

function D.Lado()
	local C = N.Cliente
	local f = C and llamar(C.Faccion)
	return f == "Alliance" and "A" or f == "Horde" and "H" or nil
end

-- Lo que se le cuenta al jugador al entrar, al descubrir un jefe y al
-- terminar una mazmorra. La vista lo muestra con un aviso del Kit
-- (M.Anunciar); sin ella, una línea en el chat.
local function anunciar(tipo, key, a, b, texto)
	if M.Anunciar then
		local ok, err = pcall(M.Anunciar, tipo, key, a, b)
		if ok then return end
		if geterrorhandler then geterrorhandler()(err) end
	end
	if texto then N.Imprimir(texto) end
end

local function prog()
	local d = N.DatosPersonaje(ID)
	if type(d.hechas) ~= "table" then d.hechas = {} end
	if type(d.jefes) ~= "table" then d.jefes = {} end
	if type(d.botin) ~= "table" then d.botin = {} end
	return d
end
D.Progreso = prog

local function cuenta()
	local d = N.Datos(ID)
	if type(d.entradas) ~= "table" then d.entradas = {} end
	return d
end

---------------------------------------------------------------------------
-- El diario del motor
---------------------------------------------------------------------------

-- -> listo, razón ("off", "combat", "missing", "nodata", "motor"...)
function D.Listo()
	local Dg = A.Dungeons
	if not (Dg and Dg.Load) then return false, "motor" end
	local ok, listo, razon = pcall(Dg.Load)
	if not ok then return false, "error" end
	return listo == true, razon
end

local lista -- Dungeons.List(), guardada mientras no cambien los nombres
local jefesCache = {} -- key -> { jefe, ... }
local porEncuentro -- encounterID -> key

local function olvidarCaches()
	lista, jefesCache, porEncuentro = nil, {}, nil
end

-- Las entradas en los datos de la cuenta: el minimapa las pinta sin cargar
-- el Codex al iniciar sesión.
local function guardarEntradas(l)
	local e = cuenta().entradas
	for _, d in ipairs(l) do
		local en = d.entrance
		if type(d.key) == "string" then
			e[d.key] = {
				mapa = d.map, m = en and en.map, x = en and en.x, y = en and en.y, f = en and en.f,
				nombre = d.name, min = d.minLevel, max = d.maxLevel, tipo = d.kind, jefes = d.bosses,
			}
		end
	end
end

function D.Lista()
	if lista then return lista end
	local Dg = A.Dungeons
	local l = Dg and llamar(Dg.List)
	if type(l) ~= "table" or #l == 0 then return {} end
	lista = l
	guardarEntradas(l)
	return l
end

function D.Entradas() return cuenta().entradas end

function D.Info(key)
	if type(key) ~= "string" then return nil end
	for _, d in ipairs(D.Lista()) do
		if d.key == key then return d end
	end
	return nil
end

-- El nombre de una mazmorra aunque el Codex no esté cargado.
function D.Nombre(key)
	local d = D.Info(key)
	if d and d.name then return d.name end
	local e = cuenta().entradas[key]
	return (e and e.nombre) or key
end

local function idJefe(b, i)
	if type(b.npc) == "number" then return tostring(b.npc) end
	if type(b.object) == "number" then return "o" .. b.object end
	if type(b.encounter) == "number" then return "e" .. b.encounter end
	return "i" .. tostring(i)
end

local function consejosDe(t, b)
	if type(t) ~= "table" then return nil end
	return (b.npc and t[b.npc]) or (b.encounter and t["e" .. b.encounter]) or (b.object and t["o" .. b.object]) or nil
end

-- Los jefes de una página del motor, en orden, con sus consejos. El botín se
-- calcula aparte (D.BotinDe) para que indexar los encuentros sea liviano.
--   jefe = { id, orden, nombre, npc, objeto, nivel, encuentro, rol, final, misiones, consejos }
function D.Jefes(key)
	if type(key) ~= "string" then return {} end
	local c = jefesCache[key]
	if c then return c end
	local Dg = A.Dungeons
	local bosses = Dg and llamar(Dg.Bosses, key)
	if type(bosses) ~= "table" or #bosses == 0 then return {} end
	local consejos = M.Consejos and M.Consejos[key]
	local out, ultimo = {}, nil
	for i, b in ipairs(bosses) do
		if type(b) == "table" then
			local j = {
				id = idJefe(b, i), orden = b.order or i, nombre = b.name, npc = b.npc, objeto = b.object,
				nivel = b.level, encuentro = b.encounter, rol = b.role, misiones = b.quests,
				consejos = consejosDe(consejos, b), indice = i,
			}
			out[#out + 1] = j
			if not b.role then ultimo = j end
		end
	end
	if ultimo then ultimo.final = true end
	jefesCache[key] = out
	return out
end

function D.Consejos(key)
	local t = M.Consejos and M.Consejos[key]
	return type(t) == "table" and t.general or nil
end

---------------------------------------------------------------------------
-- 1.4.9: el viaje propio. Dónde estás, qué tan lejos queda un punto y la
-- flecha (N.Cliente y N.Viaje), sin PlayerPoint, DirectTravelCost ni
-- Dungeons.GuideTo / GuideToPoint / ShowOnMap del motor.
--   D.Aqui() -> { map, x, y } | nil (dentro de una instancia el juego no la da)
--   D.Lejania(desde, hasta) -> segundos a pie en línea recta | nil (otro continente: D.OTRO_CONTINENTE)
--   D.Entrada(key) -> { map, x, y, f } | nil (la del diario, o la guardada en la cuenta)
--   D.Guiar(punto, etiqueta, parada, aviso, que) -> bool   D.GuiarEntrada(key) -> bool
--   D.VerEntradaEnMapa(key) -> bool
---------------------------------------------------------------------------
local A_PIE = 7 -- yardas por segundo
D.OTRO_CONTINENTE = 3600

function D.Aqui()
	local C = N.Cliente
	if not (C and type(C.PosicionEnMapa) == "function") then return nil end
	local ok, mapa, x, y = pcall(C.PosicionEnMapa)
	if not ok then return nil end
	mapa, x, y = legible(mapa), legible(x), legible(y)
	if type(mapa) ~= "number" or type(x) ~= "number" or type(y) ~= "number" then return nil end
	return { map = mapa, x = x, y = y }
end

local function alMundo(p)
	local C = N.Cliente
	if not (C and type(C.MapaAMundo) == "function" and type(p) == "table" and p.map and p.x and p.y) then return nil end
	local ok, c, wx, wy = pcall(C.MapaAMundo, p.map, p.x, p.y, p.f)
	if not ok or type(c) ~= "number" or type(wx) ~= "number" or type(wy) ~= "number" then return nil end
	return c, wx, wy
end

function D.Lejania(desde, hasta)
	local c1, x1, y1 = alMundo(desde)
	local c2, x2, y2 = alMundo(hasta)
	if not (c1 and c2) then return nil end
	if c1 ~= c2 then return D.OTRO_CONTINENTE end
	local dx, dy = x2 - x1, y2 - y1
	return (dx * dx + dy * dy) ^ 0.5 / A_PIE
end

function D.Entrada(key)
	if type(key) ~= "string" then return nil end
	local d = D.Info(key)
	local en = d and d.entrance
	if type(en) == "table" and en.map and en.x and en.y then return en end
	local e = cuenta().entradas[key]
	if type(e) == "table" and e.m and e.x and e.y then return { map = e.m, x = e.x, y = e.y, f = e.f } end
	return nil
end

-- La flecha a un punto. parada "dungeon" (una entrada): un viaje que termina al
-- cruzar el portal (como el del motor), con su etiqueta `que` y el aviso de
-- entrada en tierra enemiga debajo del nombre.
function D.Guiar(punto, etiqueta, parada, aviso, que)
	local V = N.Viaje
	if not (V and type(V.Destino) == "function" and type(punto) == "table" and punto.map and punto.x and punto.y) then return false end
	local nombre = etiqueta or punto.name
	local ok, t = pcall(V.Destino, punto.map, punto.x, punto.y, nombre, punto.f, parada, nil, aviso)
	if not (ok and t) then return false end
	if parada == "dungeon" and type(V.Empezar) == "function" then pcall(V.Empezar, t, nombre, que or L["Mazmorra"], "instance") end
	return true
end

-- Las que tienen la entrada en tierra de una facción (la otra puede hacerlas,
-- pero tiene que cruzar esa tierra). capital: dentro de su capital (no es una
-- mazmorra «para tu nivel» de la otra facción). Antes Dungeons.EnemyEntrance /
-- EnemyCapital del motor; aquí con textos propios.
local TIERRA = {
	["ruins-of-lordaeron"] = { lado = "H", texto = L["Entrada en tierra de la Horda (afuera de Entrañas)"] },
	["the-hall-of-thanes"] = { lado = "A", capital = true, texto = L["Entrada en tierra de la Alianza (en Forjaz)"] },
	["ragefire-chasm"] = { lado = "H", capital = true, texto = L["Entrada en tierra de la Horda (en Orgrimmar)"] },
	["stormwind-stockade"] = { lado = "A", capital = true, texto = L["Entrada en tierra de la Alianza (en Ventormenta)"] },
}
D.TIERRA = TIERRA
-- -> el texto si la entrada queda en tierra de la otra facción (lado: "A" | "H"; nil: el tuyo) | nil
function D.EntradaEnemiga(key, lado)
	local t = type(key) == "string" and TIERRA[key]
	if not t then return nil end
	lado = lado or D.Lado()
	if not lado or lado == t.lado then return nil end
	return t.texto
end
function D.CapitalEnemiga(key, lado)
	local t = type(key) == "string" and TIERRA[key]
	return t and t.capital and (lado == "A" or lado == "H") and lado ~= t.lado or false
end

function D.GuiarEntrada(key)
	local en = D.Entrada(key)
	if not en then return false end
	local d = D.Info(key)
	return D.Guiar(en, D.Nombre(key), "dungeon", D.EntradaEnemiga(key),
		(d and d.kind == "raid") and L["Banda"] or L["Mazmorra"])
end

function D.VerEntradaEnMapa(key)
	local en = D.Entrada(key)
	local C = N.Cliente
	if not (en and C and type(C.AbrirMapa) == "function") then return false end
	return C.AbrirMapa(en.map) and true or false
end

---------------------------------------------------------------------------
-- Botín (Codex)
---------------------------------------------------------------------------

-- El jefe del Codex que corresponde al del motor: por PNJ, por cofre, o por
-- su lugar en la lista (los dos van en el mismo orden).
local function jefeCodex(lista, j)
	for _, cb in ipairs(lista) do
		if j.npc and cb.npc == j.npc then return cb end
		if j.objeto and cb.object == j.objeto then return cb end
	end
	local cb = lista[j.indice]
	if cb and not cb.npc and not cb.object and not j.npc and not j.objeto then return cb end
	return nil
end

-- Un objeto es "del jefe" cuando nadie más lo suelta (sus objetos de misión,
-- los objetos nuevos de Forever, raros pero suyos) o, desde poco común,
-- cuando él lo suelta seguido (5 % o más). El resto de lo que suelta desde
-- poco común (recetas, verdes y azules del mundo) va en "botín poco
-- probable", los EXTRA más probables. Lo común que sueltan muchos (tela,
-- comida, pociones, piedras) y lo gris no se listan.
local PROPIO, EXTRA = 5, 15

local function clasificar(cb, j)
	local principal, extra = {}, {}
	local X = A.Codex
	if not (cb and type(cb.items) == "table" and X and X.Item) then return principal, extra end
	local visto = {}
	local grupo = not j.npc and not j.objeto
	for _, id in ipairs(cb.items) do
		if type(id) == "number" and not visto[id] then
			visto[id] = true
			local rec = llamar(X.Item, id)
			if type(rec) == "table" and rec.status ~= "retired" then
				local chance, suyo, otros = nil, false, false
				for _, s in ipairs(rec.sources or {}) do
					if s.type == "drop" and j.npc and s.npc == j.npc then
						chance, suyo = s.chance, true
					elseif s.type == "object" and j.objeto and s.object == j.objeto then
						chance, suyo = s.chance, true
					else
						otros = true
					end
				end
				local q = rec.quality
				local e = { id = id, chance = chance, calidad = q, req = rec.reqLevel, nombre = rec.name, jefe = j.id }
				if grupo then
					if (q or 2) >= 2 then principal[#principal + 1] = e end
				elseif suyo then
					local seguido = type(chance) == "number" and chance >= PROPIO
					if not otros and (q == nil or q >= 1) then
						principal[#principal + 1] = e
					elseif seguido and (q == nil or q >= 2) then
						principal[#principal + 1] = e
					elseif (q or 0) >= 2 then
						extra[#extra + 1] = e
					end
				end
			end
		end
	end
	local function porChance(a, b)
		local ca, cb2 = a.chance or 0, b.chance or 0
		if ca ~= cb2 then return ca > cb2 end
		return a.id < b.id
	end
	sort(principal, porChance)
	sort(extra, porChance)
	for i = #extra, EXTRA + 1, -1 do extra[i] = nil end
	return principal, extra
end

-- -> principal, extra (listas de { id, chance, calidad, req, nombre, jefe })
function D.BotinDe(key, j)
	if j.botin then return j.botin, j.extra end
	local X = A.Codex
	local inst = X and llamar(X.Instance, key)
	local lista = type(inst) == "table" and type(inst.bosses) == "table" and inst.bosses or {}
	j.botin, j.extra = clasificar(jefeCodex(lista, j), j)
	return j.botin, j.extra
end

-- Todo el botín principal de la mazmorra, sin repetir, de mejor a peor.
function D.BotinMazmorra(key)
	local out, visto = {}, {}
	for _, j in ipairs(D.Jefes(key)) do
		local principal = D.BotinDe(key, j)
		for _, e in ipairs(principal) do
			if not visto[e.id] then
				visto[e.id] = true
				out[#out + 1] = e
			end
		end
	end
	sort(out, function(a, b)
		local qa, qb = a.calidad or 0, b.calidad or 0
		if qa ~= qb then return qa > qb end
		local ra, rb = a.req or 0, b.req or 0
		if ra ~= rb then return ra > rb end
		return a.id < b.id
	end)
	return out
end

-- Lo que el cliente sabe de un objeto, sin preguntar al servidor:
-- -> { nombre, calidad, icono, ranura, tipo, link }
local INVTIPO_NADA = { [""] = true, INVTYPE_NON_EQUIP_IGNORE = true, INVTYPE_NON_EQUIP = true }

-- El registro del objeto en el Codex del motor, solo si ya está cargado.
local function registroDelCodex(id)
	local X = A.Codex
	if not (X and X.IsLoaded and llamar(X.IsLoaded)) then return nil end
	local rec = llamar(X.Item, id)
	if type(rec) ~= "table" then return nil end
	return rec, true
end

function D.Objeto(e)
	local C = N.Cliente
	local id = e.id
	local o = {}
	local rec
	if not e.nombre then rec = registroDelCodex(id) end
	o.nombre = (C and llamar(C.NombreObjeto, id)) or e.nombre or (rec and rec.name) or (L["Objeto"] .. " " .. tostring(id))
	o.calidad = (C and llamar(C.CalidadObjeto, id)) or e.calidad or (rec and rec.quality)
	o.req = e.req or (rec and rec.reqLevel)
	o.icono = C and llamar(C.IconoObjeto, id)
	o.link = C and llamar(C.EnlaceObjeto, id)
	if C_Item and C_Item.GetItemInfoInstant then
		local _, tipo, subtipo, ranura = llamar(C_Item.GetItemInfoInstant, id)
		if type(ranura) == "string" and not INVTIPO_NADA[ranura] then
			local nombre = _G[ranura]
			if type(nombre) == "string" and nombre ~= "" then o.ranura = nombre end
		end
		if type(subtipo) == "string" and subtipo ~= "" and o.ranura then
			o.tipo = subtipo
		elseif type(tipo) == "string" and tipo ~= "" then
			o.tipo = tipo
		end
	end
	if (type(o.calidad) ~= "number" or not o.link) and C and C.PedirObjeto then llamar(C.PedirObjeto, id) end
	return o
end

-- ¿Lo tiene el personaje (bolsas, banco o puesto)?
function D.Tengo(id)
	if not C_Item then return false end
	local n = legible(llamar(C_Item.GetItemCount, id, true))
	if type(n) == "number" and n > 0 then return true end
	return legible(llamar(C_Item.IsEquippedItem, id)) == true
end

-- Piezas que cualquier clase usa sin tipo de armadura (cuello, anillos,
-- abalorios, capa, objetos que se sostienen).
local SIN_ARMADURA = { [2] = true, [11] = true, [12] = true, [16] = true, [23] = true }

-- "Lo que me sirve": equipo que tu clase puede usar, de tu mejor tipo de
-- armadura (malla a partir de 40 para guerreros, paladines, cazadores y
-- chamanes) y con algo que le sirva a tu especialización (N.Equipo.Puntuar).
-- nil: no hay consejo de equipo (Alfa - Builds apagado).
local function equipo()
	local E = N.Equipo
	if type(E) ~= "table" or type(E.Info) ~= "function" then return nil end
	return E
end
D.Equipo = equipo

-- La mejor armadura (tela 1, cuero 2, malla 3, placas 4) que tu clase puede
-- llevar a tu nivel (o al nivel que pide la pieza).
local function mejorArmadura(E, clase, nivel)
	local mejor
	for sub = 4, 1, -1 do
		if llamar(E.PuedeLlevar, clase, 4, sub) == true then mejor = sub break end
	end
	-- Malla y placas se aprenden a los 40: antes, la de un escalón menos.
	if mejor and mejor >= 3 and nivel < 40 and llamar(E.PuedeLlevar, clase, 4, mejor - 1) == true then
		mejor = mejor - 1
	end
	return mejor
end

function D.MeSirve(id)
	local E = equipo()
	if not (E and E.Usable) then return nil end
	local C = N.Cliente
	local link = (C and llamar(C.EnlaceObjeto, id)) or id
	local jugador = llamar(E.Jugador)
	local info = llamar(E.Info, link)
	if type(info) ~= "table" then return false end
	if llamar(E.Usable, info) ~= true then return false end
	if info.clase == 4 and type(info.subclase) == "number" and info.subclase >= 1 and info.subclase <= 4
		and not SIN_ARMADURA[info.inv] and type(jugador) == "table" and E.PuedeLlevar then
		local nivel = math.max(jugador.nivel or 1, info.nivelMin or 0)
		local mejor = mejorArmadura(E, jugador.clase, nivel)
		if mejor and info.subclase ~= mejor then return false end
	end
	local puntos = E.Puntuar and llamar(E.Puntuar, info)
	if type(puntos) == "number" and puntos <= 0 then return false end
	return true
end

-- La flecha de mejora (N.Equipo.EsMejora):
-- -> esMejora, porcentaje, nivel (cuando servirá más adelante)
function D.Mejora(id)
	local E = equipo()
	if not (E and E.EsMejora) then return false end
	if E.Activo and not llamar(E.Activo) then return false end
	local C = N.Cliente
	local link = (C and llamar(C.EnlaceObjeto, id)) or id
	local up, _, pct = llamar(E.EsMejora, link)
	if up == true then return true, pct end
	local r = E.Comparar and llamar(E.Comparar, link)
	local jugador = E.Jugador and llamar(E.Jugador)
	local nivel = type(jugador) == "table" and jugador.nivel or 1
	if type(r) == "table" and r.usable and type(r.delta) == "number" and r.delta > 0 and (r.nivelMin or 0) > nivel then
		return false, r.pct, r.nivelMin
	end
	return false
end

---------------------------------------------------------------------------
-- Progreso del personaje
---------------------------------------------------------------------------

function D.Historia() return N.Get(ID, "historia") and true or false end

function D.Hecha(key)
	local h = prog().hechas[key]
	return type(h) == "table" and h or nil
end

function D.Vencido(key, jid)
	local t = prog().jefes[key]
	local r = type(t) == "table" and t[jid]
	return type(r) == "table" and r or nil
end

-- En modo historia, la página de un jefe se abre al vencerlo, y la mazmorra
-- entera al terminarla (o al marcarla como hecha antes).
function D.Descubierto(key, j)
	if not D.Historia() then return true end
	if D.Hecha(key) then return true end
	return D.Vencido(key, j.id) ~= nil
end

-- -> vencidos, total (jefes de encuentro)
function D.Cuenta(key)
	local v, total = 0, 0
	local t = prog().jefes[key]
	local jefes = D.Jefes(key)
	if #jefes == 0 then
		local e = cuenta().entradas[key]
		total = e and e.jefes or 0
		if type(t) == "table" then for _ in pairs(t) do v = v + 1 end end
		return v, total
	end
	for _, j in ipairs(jefes) do
		if not j.rol then
			total = total + 1
			if type(t) == "table" and type(t[j.id]) == "table" then v = v + 1 end
		end
	end
	return v, total
end

-- -> true si es la primera vez
function D.MarcarJefe(key, jid, por)
	local p = prog()
	local t = p.jefes[key]
	if type(t) ~= "table" then
		t = {}
		p.jefes[key] = t
	end
	if type(t[jid]) == "table" then return false end
	t[jid] = { t = ahora(), por = por }
	return true
end

-- contar: una vuelta completa más (el último jefe cayó ahora).
-- -> true si es la primera vez que queda hecha
function D.MarcarHecha(key, por, contar)
	local p = prog()
	local h = p.hechas[key]
	local nueva = type(h) ~= "table"
	if nueva then
		h = { veces = 0, desde = ahora(), por = por }
		p.hechas[key] = h
	end
	if contar then
		h.veces = (h.veces or 0) + 1
		h.t = ahora()
	end
	return nueva
end

function D.Olvidar(key)
	local p = prog()
	p.hechas[key], p.jefes[key] = nil, nil
	for id, b in pairs(p.botin) do
		if type(b) == "table" and b.k == key then p.botin[id] = nil end
	end
	D.Avisar("progreso")
end

function D.OlvidarTodo()
	local d = N.DatosPersonaje(ID)
	d.hechas, d.jefes, d.botin = {}, {}, {}
	D.Avisar("progreso")
end

function D.Botin(id)
	local b = prog().botin[id]
	return type(b) == "table" and b or nil
end

function D.MarcarBotin(id, key, jid, por)
	local p = prog()
	if type(p.botin[id]) == "table" then return false end
	p.botin[id] = { k = key, j = jid, t = ahora(), por = por }
	return true
end

-- Un objeto del botín que ya tienes cuenta como obtenido.
function D.Obtenido(e, key)
	if D.Botin(e.id) then return true end
	if D.Tengo(e.id) then
		D.MarcarBotin(e.id, key, e.jefe, "tienes")
		return true
	end
	return false
end

-- Misiones que prueban un jefe vencido: matarlo, recoger lo que suelta o
-- la misión que empieza su objeto, ya entregadas por este personaje.
local PRUEBA = { kill = true, item = true, starts = true }
function D.RevisarMisiones(key)
	local C = N.Cliente
	if not (C and C.MisionHecha) then return false end
	local cambio = false
	for _, j in ipairs(D.Jefes(key)) do
		if not D.Vencido(key, j.id) and type(j.misiones) == "table" then
			for _, q in ipairs(j.misiones) do
				if type(q) == "table" and PRUEBA[q.how] and type(q.id) == "number" and llamar(C.MisionHecha, q.id) == true then
					D.MarcarJefe(key, j.id, "mision")
					cambio = true
					break
				end
			end
		end
		if j.final and D.Vencido(key, j.id) and not D.Hecha(key) then
			D.MarcarHecha(key, "mision", false)
			cambio = true
		end
	end
	return cambio
end

-- Una vez por sesión (y tras entregar misiones) al abrir la página.
local revisado = false
function D.RevisarTodo()
	if revisado then return false end
	if not D.Listo() then return false end
	revisado = true
	local cambio = false
	for _, d in ipairs(D.Lista()) do
		if D.RevisarMisiones(d.key) then cambio = true end
	end
	return cambio
end

function D.MarcarAntes(key)
	for _, j in ipairs(D.Jefes(key)) do
		if not j.rol then D.MarcarJefe(key, j.id, "antes") end
	end
	D.MarcarHecha(key, "antes", false)
	D.Avisar("progreso")
end

-- -> hechas, jefes, objetos, veces
function D.Resumen()
	local p = prog()
	local hechas, jefes, objetos, veces = 0, 0, 0, 0
	for _, h in pairs(p.hechas) do
		if type(h) == "table" then
			hechas = hechas + 1
			veces = veces + (h.veces or 0)
		end
	end
	for _, t in pairs(p.jefes) do
		if type(t) == "table" then for _ in pairs(t) do jefes = jefes + 1 end end
	end
	for _ in pairs(p.botin) do objetos = objetos + 1 end
	return hechas, jefes, objetos, veces
end

---------------------------------------------------------------------------
-- Dónde estás
---------------------------------------------------------------------------

function D.MazmorraActual()
	-- 1.3.9: fuera de una instancia, nunca (GetInstanceMapID da el del
	-- continente y podía confundirse con una mazmorra). Si el juego lo da
	-- secreto, se sigue: en las instancias es donde se esconde.
	if IsInInstance then
		local ok, dentro = pcall(IsInInstance)
		if ok and not N.Secreto(dentro) and not dentro then return nil end
	end
	local C = N.Cliente
	local mapa = C and legible(llamar(C.MapaInstancia))
	if type(mapa) ~= "number" then return nil end
	-- 1.4.8 (C43): las alas que comparten mapa de instancia (el Monasterio
	-- Escarlata, La Masacre) se separan por el mapa de la interfaz donde
	-- estás (GetBestMapForUnit): lo aprendido, y si no, sus jefes en ese plano.
	local cands = {}
	for key, e in pairs(cuenta().entradas) do
		if type(e) == "table" and e.mapa == mapa then cands[#cands + 1] = key end
	end
	if #cands == 1 then return cands[1] end
	if #cands > 1 then
		table.sort(cands)
		local ui = D.MapaUI()
		local alas = cuenta().alas
		local sabida = ui and type(alas) == "table" and alas[ui]
		if sabida then
			for _, k in ipairs(cands) do if k == sabida then return k end end
		end
		local enPlano = ui and D.EncuentrosEnPlano(ui)
		if enPlano then
			for _, k in ipairs(cands) do
				for _, j in ipairs(D.Jefes(k)) do
					if j.encuentro and enPlano[j.encuentro] then return k end
				end
			end
		end
		return cands[1]
	end
	local Dg = A.Dungeons
	local key = Dg and llamar(Dg.ForMap, mapa)
	return type(key) == "string" and key or nil
end

-- El mapa de la interfaz donde estás (el piso o el ala) | nil. Nada secreto.
function D.MapaUI()
	local CM = rawget(_G, "C_Map")
	if not (CM and CM.GetBestMapForUnit) then return nil end
	local v = legible(llamar(CM.GetBestMapForUnit, "player"))
	return type(v) == "number" and v or nil
end

-- Los encuentros (número del encuentro, no del diario) con pin en un plano:
-- -> { [encuentro] = true } | nil
function D.EncuentrosEnPlano(ui)
	local CEJ = rawget(_G, "C_EncounterJournal")
	if not (CEJ and CEJ.GetEncountersOnMap) then return nil end
	local lista = llamar(CEJ.GetEncountersOnMap, ui)
	if type(lista) ~= "table" then return nil end
	local out, alguno = {}, false
	for _, e in ipairs(lista) do
		local diario = type(e) == "table" and legible(e.encounterID)
		if type(diario) == "number" and EJ_GetEncounterInfo then
			local r = { pcall(EJ_GetEncounterInfo, diario) }
			local enc = r[1] and legible(r[8])
			if type(enc) == "number" then out[enc], alguno = true, true end
		end
	end
	return alguno and out or nil
end

-- Lo que se aprende al pelear: en este plano (ala) está esta mazmorra.
function D.AprenderAla(key)
	if type(key) ~= "string" then return end
	local ui = D.MapaUI()
	if not ui then return end
	local d = cuenta()
	if type(d.alas) ~= "table" then d.alas = {} end
	d.alas[ui] = key
end

local function indiceEncuentros()
	if porEncuentro then return porEncuentro end
	local idx = {}
	for _, d in ipairs(D.Lista()) do
		for _, j in ipairs(D.Jefes(d.key)) do
			if type(j.encuentro) == "number" then idx[j.encuentro] = d.key end
		end
	end
	if next(idx) then porEncuentro = idx end
	return idx
end

-- 1.4.9 (R39): el PNJ que cierra un encuentro, de los datos de Alfa
-- (AlfaDatos.JefeDeEncuentro; se lee fuera de combate) o de lo aprendido al
-- pelear (PinJefe.lua, mazmorras.jefesNpc). Dentro de las mazmorras el nombre
-- del encuentro puede llegar secreto: así la vuelta termina igual.
local function npcDelEncuentro(encId)
	if type(encId) ~= "number" or (InCombatLockdown and InCombatLockdown()) then return nil end
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) == "table" and type(AD.Cargar) == "function" and type(AD.JefeDeEncuentro) == "function" then
		local ok, cargado = pcall(AD.Cargar)
		if ok and cargado then
			local bien, npc = pcall(AD.JefeDeEncuentro, encId)
			if bien and tonumber(npc) then return tonumber(npc) end
		end
	end
	local t = N.Datos(ID).jefesNpc
	local v = type(t) == "table" and tonumber(t[encId])
	return v and v > 0 and v or nil
end
D.NpcDelEncuentro = npcDelEncuentro

local function jefePorEncuentro(key, encId, nombre)
	if not key then return nil end
	local jefes = D.Jefes(key)
	for _, j in ipairs(jefes) do
		if j.encuentro == encId then return j end
	end
	local npc = npcDelEncuentro(encId)
	if npc then
		for _, j in ipairs(jefes) do
			if tonumber(j.npc) == npc then return j end
		end
	end
	if type(nombre) == "string" and nombre ~= "" and not secreto(nombre) then
		local n = lower(nombre)
		for _, j in ipairs(jefes) do
			if type(j.nombre) == "string" and lower(j.nombre) == n then return j end
		end
	end
	return nil
end

---------------------------------------------------------------------------
-- Fin de un encuentro: el jefe queda vencido; el último, la mazmorra hecha.
---------------------------------------------------------------------------

local recientes = {} -- encounterID -> momento (ENCOUNTER_END y BOSS_KILL llegan juntos)

local function alVencer(encId, nombre)
	if not D.Listo() then return end
	local key = D.MazmorraActual()
	local j = jefePorEncuentro(key, encId, nombre)
	if not j then
		key = indiceEncuentros()[encId]
		j = jefePorEncuentro(key, encId, nombre)
	end
	-- 1.4.9 (R39): ni el mapa ni el encuentro dicen la mazmorra: por su PNJ.
	if not j then
		local npc = npcDelEncuentro(encId)
		if npc then
			for _, d in ipairs(D.Lista()) do
				for _, x in ipairs(D.Jefes(d.key)) do
					if tonumber(x.npc) == npc then key, j = d.key, x break end
				end
				if j then break end
			end
		end
	end
	if not j then return end
	-- 1.4.8 (C43): el jefe dice en qué ala estás (para la próxima vez).
	if j.encuentro == encId and D.MapaUI then D.AprenderAla(key) end
	local nuevo = D.MarcarJefe(key, j.id, "jefe")
	local primeraVez
	if j.final then primeraVez = D.MarcarHecha(key, "jefe", true) end
	local nombreM = D.Nombre(key)
	if j.final then
		local h = D.Hecha(key)
		local veces = h and h.veces or 1
		-- 1.3.7: cuánto tardaste en esta vuelta (Cronometro.lua): { seg, record, antes }
		local crono
		if M.Crono and M.Crono.Fin then
			local ok, r = pcall(M.Crono.Fin, key)
			if ok then crono = r end
		end
		anunciar("hecha", key, (primeraVez or veces <= 1) and 1 or veces, crono,
			format(L["¡Completaste %s!"], nombreM))
	elseif nuevo and D.Historia() and N.Get(ID, "avisoDescubrir") then
		anunciar("jefe", key, j, nil, format(L["Descubriste a %s (%s)."], j.nombre or "?", nombreM))
	end
	D.Avisar("progreso")
end

local function victoria(encId, nombre)
	encId = legible(encId)
	if type(encId) ~= "number" then return end
	nombre = legible(nombre)
	if type(nombre) ~= "string" then nombre = nil end
	local t = GetTime and GetTime() or 0
	local antes = recientes[encId]
	if antes and t - antes < 60 then return end
	recientes[encId] = t
	-- Fuera de combate: el Codex no se carga en combate.
	N.FueraDeCombate(function() alVencer(encId, nombre) end)
end

N.Evento("ENCOUNTER_END", function(_, encId, nombre, _, _, exito)
	exito = legible(exito)
	if exito ~= 1 and exito ~= true then return end
	victoria(encId, nombre)
end)

N.Evento("BOSS_KILL", function(_, encId, nombre)
	victoria(encId, nombre)
end)

---------------------------------------------------------------------------
-- Botín recibido dentro de la mazmorra (CHAT_MSG_LOOT con los textos del
-- propio cliente: "Recibes botín: %s.")
---------------------------------------------------------------------------

local function patron(fmt)
	if type(fmt) ~= "string" or fmt == "" then return nil end
	local s = fmt:gsub("%%%d*%$?s", "\1"):gsub("%%%d*%$?d", "\2")
	-- 1.3.7: los códigos de gramática del coreano («|1이;가;») valen cualquier cosa.
	s = s:gsub("|1[^;]*;[^;]*;", "\3")
	s = s:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1")
	s = s:gsub("\1", "(.+)"):gsub("\2", "(%%d+)"):gsub("\3", ".-")
	return "^" .. s
end
D.Patron = patron

-- 1.3.7: como patron(), y además en qué orden llegan los huecos: un texto
-- del juego puede traerlos cambiados de lugar ("%2$s ... %1$s"). Devuelve el
-- patrón y { [captura] = número del hueco } (1, 2, 3... en el orden del inglés).
function D.PatronOrden(fmt)
	if type(fmt) ~= "string" or fmt == "" then return nil end
	local orden, n = {}, 0
	for pos in fmt:gmatch("%%(%d*)%$?[sd]") do
		n = n + 1
		orden[n] = tonumber(pos) or n
	end
	return patron(fmt), orden
end

local patrones
local function esMio(texto)
	if not patrones then
		patrones = {}
		for _, g in ipairs({ "LOOT_ITEM_SELF", "LOOT_ITEM_SELF_MULTIPLE", "LOOT_ITEM_PUSHED_SELF", "LOOT_ITEM_PUSHED_SELF_MULTIPLE" }) do
			local p = patron(_G[g])
			if p then patrones[#patrones + 1] = p end
		end
	end
	for _, p in ipairs(patrones) do
		if find(texto, p) then return true end
	end
	return false
end

-- El jefe del que vino: el que lo suelta; si lo sueltan varios, el que
-- cayó más recientemente.
local function registrarBotin(id)
	if not D.Listo() then return end
	local key = D.MazmorraActual()
	if not key or D.Botin(id) then return end
	local mejor, cuando
	local vencidos = prog().jefes[key]
	for _, j in ipairs(D.Jefes(key)) do
		local principal, extra = D.BotinDe(key, j)
		local esta = false
		for _, lista2 in ipairs({ principal, extra }) do
			for _, e in ipairs(lista2) do
				if e.id == id then esta = true end
			end
		end
		if esta then
			local v = type(vencidos) == "table" and vencidos[j.id]
			local t = type(v) == "table" and v.t or 0
			if not mejor or t > cuando then mejor, cuando = j, t end
		end
	end
	if not mejor then return end
	if D.MarcarBotin(id, key, mejor.id, "botin") then D.Avisar("botin") end
end

N.Evento("CHAT_MSG_LOOT", function(_, texto)
	if secreto(texto) or type(texto) ~= "string" then return end
	if not esMio(texto) then return end
	local id = tonumber(match(texto, "|Hitem:(%d+)"))
	if not id then return end
	local C = N.Cliente
	if not (C and llamar(C.EnInstancia)) then return end
	N.FueraDeCombate(function() registrarBotin(id) end)
end)

---------------------------------------------------------------------------
-- Al entrar a una mazmorra: una línea en el chat (avisoEntrar)
---------------------------------------------------------------------------

local ultimaEntrada
local function avisoEntrada()
	local C = N.Cliente
	if not (C and llamar(C.EnInstancia)) then
		ultimaEntrada = nil
		return
	end
	if not D.Listo() then return end
	local key = D.MazmorraActual()
	if not key or key == ultimaEntrada then return end
	ultimaEntrada = key
	D.RevisarMisiones(key)
	D.Avisar("entrada")
	if not N.Get(ID, "avisoEntrar") then return end
	local v, total = D.Cuenta(key)
	anunciar("entrada", key, v, total, format(L["Entraste a %s."], D.Nombre(key)))
end

N.Evento("PLAYER_ENTERING_WORLD", function()
	if N.Despues then
		N.Despues(4, function() N.FueraDeCombate(avisoEntrada) end)
	end
end)

N.Evento("QUEST_TURNED_IN", function()
	revisado = false
end)

---------------------------------------------------------------------------
-- Cachés
---------------------------------------------------------------------------

N.Escuchar("CODEX_LOADED", function()
	olvidarCaches()
	D.Lista()
	D.Avisar("codex")
end)
N.Escuchar("NAMES_LOADED", function()
	olvidarCaches()
	D.Avisar("nombres")
end)
