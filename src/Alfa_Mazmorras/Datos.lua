-- Alfa - Mazmorras: datos y progreso (toxic3000 / La Jauría). GPL-3.0.
--
-- 1.5.0: el diario es propio, sin el del motor. De dónde sale cada cosa:
--   * la lista, sus niveles, entradas, jefes en orden y misiones: los datos de
--     Alfa (AlfaDatos.Mazmorra: VMaNGOS y CMaNGOS, solo números) y, para las
--     mazmorras propias de Forever, lo que Alfa aprende al jugarlas (la entrada
--     por donde entraste, los jefes que venciste);
--   * los nombres, del juego en tu idioma (GetRealZoneText de la instancia, el
--     globo de cada jefe, C_Item, C_QuestLog), nunca de un paquete;
--   * el botín de cada jefe: AlfaDatos.Botin (R41), con nombre, calidad e ícono
--     del juego;
--   * los consejos por jefe: Alfa_Mazmorras_Consejos (a pedido, O57), M.Consejos[key][id del PNJ];
--   * el progreso de este personaje: jefes vencidos (ENCOUNTER_END y
--     BOSS_KILL, que dan el id del encuentro), mazmorras hechas (su último
--     jefe de encuentro), botín obtenido (CHAT_MSG_LOOT dentro de la mazmorra, y
--     lo que ya tienes) y las pruebas por misiones entregadas (un jefe cuya
--     misión de matarlo ya entregaste está vencido).
-- Dentro de las mazmorras casi todo sobre los enemigos es secreto y no hay
-- registro de combate: aquí no se calcula nada del enemigo, solo se leen los
-- eventos de fin de encuentro y lo que el propio jugador recibe.
--
-- Datos por personaje (N.DatosPersonaje("mazmorras")):
--   hechas[key] = { veces = n, t = última vez, desde = primera, por = "jefe"|"antes"|"mision" }
--   jefes[key][idJefe] = { t = cuándo, por = "jefe"|"mision" }
--   botin[idObjeto] = { k = key, j = idJefe | nil, t = cuándo, por = "botin"|"tienes" }
--   1.5.7: vuelta / vueltaCerrada (Vuelta.lua: la vuelta de ahora, un solo registro), fantasmas157
--   (ya se juntaron los jefes fantasma de este personaje). En la cuenta: fantasmas (migración 13).
--   1.9.6: partes196 (lo del Monasterio y La Masacre ya pasó a sus partes) y parteDentro (en cuál estás): Partes.lua.
--   D.Vencido / D.Cuenta: dentro de la mazmorra donde estás, los de ESTA vuelta; D.VencidoSiempre /
--   D.CuentaSiempre: los de por vida.
-- Datos de la cuenta (N.Datos("mazmorras")):
--   entradas[key] = { mapa, m, x, y, f, nombre, min, max, tipo, jefes, ui }   -- para el
--     minimapa y para saber en qué mazmorra estás sin cargar los datos.
--     (1.9.6: de una parte de Partes.lua, además juego = el nombre de la mazmorra entera)
--   aprendidas[key] = { entrada = { m, x, y }, jefes = { [encuentro] = { npc, orden } } }  (1.5.0:
--     las de Forever, que las bases no traen). 1.5.6 (F4): mapa, total (cuántos jefes tiene),
--     final (el encuentro que cierra la vuelta), y en cada jefe n/loc (su nombre en tu idioma),
--     ui, x, y (su lugar en el plano), l1, l2 (niveles), f (1 tú, 2 la manada): D.AprenderJefe,
--     D.AprenderFinal; los aprende Aprender.lua al jugarlas.
--   vistosManada[npc] = { [itemID] = true }  (1.5.6: lo que dos lobos vieron soltar a un jefe de Forever)
--   vistos[npc] = { k = veces que abriste su botín, [itemID] = veces que salió }  (1.5.0, C8)
--
-- idJefe: el id de su PNJ como texto ("644"), "o<id>" para un cofre,
-- "e<encuentro>" para un grupo sin PNJ (Los enanos perdidos).

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)

local Pt = M.Partes -- 1.9.6: las que son varias (el Monasterio Escarlata, La Masacre)
local D = {}
M.D = D
local ID = "mazmorras"
D.ID = ID

local type, pairs, ipairs, tonumber, tostring, pcall, next = type, pairs, ipairs, tonumber, tostring, pcall, next
local floor = math.floor
local sort = table.sort
local format, lower, find, match = string.format, string.lower, string.find, string.match
local concat = table.concat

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

local function locale()
	local ok, l = pcall(GetLocale)
	return ok and type(l) == "string" and l ~= "" and l or "enUS"
end
D.Locale = locale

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
		if not ok then N.Error(err) end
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
		N.Error(err)
	end
	if texto then N.Imprimir(texto) end
end

local function prog()
	local d = N.DatosPersonaje(ID)
	if type(d.hechas) ~= "table" then d.hechas = {} end
	if type(d.jefes) ~= "table" then d.jefes = {} end
	if type(d.botin) ~= "table" then d.botin = {} end
	if not d.partes196 then Pt.Migrar(d) end -- (1.9.6: Partes.lua)
	return d
end
D.Progreso = prog

local function cuenta()
	local d = N.Datos(ID)
	if type(d.entradas) ~= "table" then d.entradas = {} end
	return d
end

---------------------------------------------------------------------------
-- 1.5.0: el diario propio (sin Alfa.Dungeons)
---------------------------------------------------------------------------

-- Las mazmorras de Alfa: el mapa de la instancia y su clave. Las claves son las
-- de siempre (tu progreso, las entradas guardadas y los consejos las usan).
local CLAVES = {
	[389] = "ragefire-chasm", [43] = "wailing-caverns", [36] = "deadmines", [33] = "shadowfang-keep",
	[48] = "blackfathom-deeps", [34] = "stormwind-stockade", [90] = "gnomeregan", [47] = "razorfen-kraul",
	[189] = "scarlet-monastery", [129] = "razorfen-downs", [70] = "uldaman", [209] = "zulfarrak",
	[349] = "maraudon", [109] = "sunken-temple", [230] = "blackrock-depths", [229] = "blackrock-spire",
	[429] = "dire-maul", [289] = "scholomance", [329] = "stratholme", [409] = "molten-core",
	[249] = "onyxias-lair", [469] = "blackwing-lair", [309] = "zulgurub", [509] = "ruins-of-ahnqiraj",
	[531] = "ahnqiraj-temple", [533] = "naxxramas",
	-- Las de Forever: las bases no las traen (lo demás, de lo aprendido y del juego).
	[2959] = "city-of-dalaran", [2998] = "excavation-site-wetlands", [2999] = "ruins-of-lordaeron", [3065] = "the-hall-of-thanes",
	[2981] = "mount-hyjal", [3052] = "barrow-deeps", -- 1.7.9: las bandas de Forever
}
local FOREVER = { [2959] = true, [2998] = true, [2999] = true, [3065] = true, [2981] = true, [3052] = true }
-- 1.7.9: las bandas de Forever. Las bases no las traen: aquí se dice que son bandas y de nivel 60. `encuentros`: los
-- números de sus jefes en orden, de las correcciones del juego instalado (docs/LEGAL.md). De 3052 el juego instalado
-- solo enseña cinco: sin lista y sin final (`abierta`), o Alfa diría «¡Completaste!» antes de tiempo.
local BANDA_FOREVER = {
	[2981] = { encuentros = { 3337, 3338, 3339, 3340, 3341, 3342, 3343, 3344, 3345, 3346, 3347, 3348, 3349 } },
	[3052] = { abierta = true },
}
D.BANDA_FOREVER = BANDA_FOREVER
local MAPA_DE = {}
for mapa, key in pairs(CLAVES) do
	MAPA_DE[key] = mapa
	for _, p in ipairs(Pt.Partes(key) or {}) do MAPA_DE[p.key] = mapa end
end
D.CLAVES, D.FOREVER = CLAVES, FOREVER

function D.MapaDe(key) return type(key) == "string" and MAPA_DE[key] or nil end
function D.ClaveDe(mapa) return CLAVES[tonumber(mapa) or 0] end

-- 1.9.6: lo de los datos para una clave: de una parte, solo lo suyo (Partes.lua).
local function mazmorraDe(AD, key)
	local mapa = MAPA_DE[key]
	local m = AD and AD.Mazmorra and mapa and AD.Mazmorra(mapa) or nil
	local p = Pt.De(key)
	return m and p and Pt.Recorta(m, p) or m
end
D.MazmorraDe = mazmorraDe

-- Los datos de Alfa (se cargan fuera de combate; en combate, nil).
local function datos()
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) ~= "table" or type(AD.Cargar) ~= "function" then return nil end
	if not (AD.Listo and AD.Listo()) and (InCombatLockdown and InCombatLockdown()) then return nil end
	local ok, si = pcall(AD.Cargar)
	return ok and si and AD or nil
end
D.Datos = datos

-- -> listo, razón ("combat" | "nodata"). Sin los datos todavía hay lista (la
-- de Alfa, con lo guardado en la cuenta): el progreso y los avisos siguen.
function D.Listo()
	if datos() then return true end
	local hay = next(cuenta().entradas) ~= nil
	if InCombatLockdown and InCombatLockdown() then return hay, "combat" end
	return hay, "nodata"
end

local lista -- la lista armada, guardada mientras no cambien los datos ni los nombres
local jefesCache = {} -- key -> { jefe, ... }
local misionesCache = {} -- key -> { mision, ... }
local porEncuentro -- encounterID -> key
local mejorMemo = {} -- key -> el mejor nivel | false (D.MejorNivel)
local enteras = {} -- (1.9.6) madre -> su fila, que no va en la lista

local function olvidarCaches()
	lista, jefesCache, misionesCache, porEncuentro = nil, {}, {}, nil
	mejorMemo, enteras = {}, {}
end
D.OlvidarCaches = olvidarCaches

local function aprendidas(key)
	local d = cuenta()
	if type(d.aprendidas) ~= "table" then d.aprendidas = {} end
	local a = d.aprendidas[key]
	if type(a) ~= "table" then a = {} d.aprendidas[key] = a end
	if type(a.jefes) ~= "table" then a.jefes = {} end
	return a
end
D.Aprendidas = aprendidas
-- (solo para leer: no crea nada en los datos guardados)
local VACIO = {}
local function jefesAprendidos(key)
	local a = cuenta().aprendidas
	local t = type(a) == "table" and type(a[key]) == "table" and a[key].jefes
	return type(t) == "table" and t or VACIO
end
local function aprendidasLeer(key)
	local a = cuenta().aprendidas
	return type(a) == "table" and type(a[key]) == "table" and a[key] or VACIO
end
D.AprendidasLeer = aprendidasLeer

-- 1.5.6 (F4): cuántos jefes tiene una mazmorra aprendida: lo que dijo el diario del
-- juego o tu vuelta más larga (a.total), o lo que la cuenta ya guardaba de antes
-- (e.jefes, de cuando el motor traía estas mazmorras); nunca menos de los que ya
-- conoces. sabido: solo si de verdad se sabe (sin contar los aprendidos: con tres
-- de cuatro, el tercero no es el último). -> n | nil
local function totalAprendido(key, sabido)
	local a = aprendidasLeer(key)
	local n = 0
	for _ in pairs(type(a.jefes) == "table" and a.jefes or VACIO) do n = n + 1 end
	local t = tonumber(a.total)
	if not t then
		local e = cuenta().entradas[key]
		t = type(e) == "table" and tonumber(e.jefes) or nil
	end
	if t and t >= n then return t end
	if sabido then return nil end
	return n > 0 and n or nil
end
D.TotalAprendido = totalAprendido

-- 1.5.6 (F4): el rango de niveles de una mazmorra aprendida, por el nivel de sus
-- jefes (UnitLevel al pelear): de 2 abajo del más bajo a 3 arriba del más alto.
local function nivelesAprendidos(key)
	local lo, hi
	for _, j in pairs(jefesAprendidos(key)) do
		if type(j) == "table" then
			local a, b = tonumber(j.l1), tonumber(j.l2) or tonumber(j.l1)
			if a and a > 0 and (not lo or a < lo) then lo = a end
			if b and b > 0 and (not hi or b > hi) then hi = b end
		end
	end
	if not lo then return nil end
	return math.max(1, lo - 2), math.min(60, (hi or lo) + 3)
end

-- El nombre de una mazmorra en tu idioma: el del juego (el mapa de la
-- instancia), el guardado en la cuenta, o su clave.
local nombreDe
function nombreDe(key, mapa)
	local parte = Pt.De(key)
	if parte then return format(L["%s: %s"], nombreDe(parte.madre, mapa), parte.nombre) end
	local AD = rawget(_G, "AlfaDatos")
	local s = AD and AD.Nombre and mapa and AD.Nombre("instancia", mapa)
	if type(s) == "string" and s ~= "" then return s end
	local es = cuenta().entradas
	local e = es[key]
	if e and type(e.nombre) == "string" then return e.nombre end
	for _, p in ipairs(Pt.Partes(key) or {}) do
		if type(es[p.key]) == "table" and type(es[p.key].juego) == "string" then return es[p.key].juego end
	end
	return key
end

-- El nombre de una zona (uiMapID), del juego.
local function nombreZona(ui)
	local C = N.Cliente
	local s = ui and C and llamar(C.NombreMapa, ui)
	return type(s) == "string" and s ~= "" and s or nil
end

-- Las entradas en los datos de la cuenta: el minimapa las pinta sin cargar
-- nada al iniciar sesión.
local function guardarEntradas(l)
	local e = cuenta().entradas
	for _, d in ipairs(l) do
		local en = d.entrance
		if type(d.key) == "string" then
			local viejo = type(e[d.key]) == "table" and e[d.key] or {}
			e[d.key] = {
				mapa = d.map, m = en and en.map or viejo.m, x = en and en.x or viejo.x, y = en and en.y or viejo.y, f = en and en.f or viejo.f,
				nombre = d.name or viejo.nombre, min = d.minLevel or viejo.min, max = d.maxLevel or viejo.max, tipo = d.kind or viejo.tipo,
				jefes = (d.jefesDeDatos and d.bosses and d.bosses > 0) and d.bosses or viejo.jefes, ui = viejo.ui,
			}
			-- 1.9.6: una parte guarda el nombre que da el juego (el de la mazmorra entera), y la entera ya no se guarda como
			-- una más (solo eran datos: el minimapa y la lupa la enseñaban además de sus partes).
			local madre = Pt.Madre(d.key)
			if madre then
				e[d.key].juego = nombreDe(madre, d.map)
				e[madre] = nil
			end
		end
	end
end

-- La entrada más cercana a ti de las que trae la mazmorra (varias alas: la
-- que te queda), si no la primera; si los datos no la tienen, la aprendida o
-- la guardada.
local function entradaDe(key, m, aqui)
	local mejor, cuanto
	for _, en in ipairs(m and m.entradas or {}) do
		if en.map and en.x and en.y then
			local p = { map = en.map, x = en.x, y = en.y }
			local s = aqui and D.Lejania and D.Lejania(aqui, p) or nil
			if not mejor or (s and (not cuanto or s < cuanto)) then mejor, cuanto = p, s end
		end
	end
	if mejor then return mejor end
	local a = cuenta().aprendidas
	local ap = type(a) == "table" and a[key] and a[key].entrada
	if type(ap) == "table" and ap.m and ap.x and ap.y then return { map = ap.m, x = ap.x, y = ap.y } end
	local e = cuenta().entradas[key]
	if type(e) == "table" and e.m and e.x and e.y then return { map = e.m, x = e.x, y = e.y, f = e.f } end
	return nil
end

-- Una fila de la lista (los mismos campos que leía la página del motor).
local function fila(mapa, key, AD)
	local m = mazmorraDe(AD, key)
	local e = cuenta().entradas[key]
	e = type(e) == "table" and e or {}
	local en = entradaDe(key, m, D.Aqui and D.Aqui() or nil)
	local lo, hi = nil, nil
	local banda = BANDA_FOREVER[mapa]
	if banda then lo, hi = 60, 60 end
	if not banda and not (m and m.min and m.min > 0) and not e.min then lo, hi = nivelesAprendidos(key) end
	local d = {
		key = key, map = mapa, forever = FOREVER[mapa] or nil,
		kind = (m and m.tipo) or (banda and "raid") or e.tipo or "dungeon",
		minLevel = (m and m.min and m.min > 0 and m.min) or e.min or lo,
		maxLevel = (m and m.max and m.max > 0 and m.max) or e.max or hi,
		players = m and m.jugadores and m.jugadores > 0 and m.jugadores or nil,
		entrance = en, zone = en and en.map or nil,
	}
	if d.minLevel and not d.maxLevel then d.maxLevel = 60 end
	d.name = nombreDe(key, mapa)
	d.zoneName = nombreZona(d.zone)
	local jefes = 0
	for _, j in ipairs(m and m.jefes or {}) do if j.encuentro then jefes = jefes + 1 end end
	-- (1.5.6, F4: las de Forever, con lo que Alfa sabe de cuántos tiene, no solo los que ya aprendió;
	-- esa cuenta no se guarda en la entrada: e.jefes es solo lo que se sabía de antes)
	if not (m and #m.jefes > 0) then jefes = totalAprendido(key) or 0 else d.jefesDeDatos = true end
	if banda and banda.encuentros and jefes < #banda.encuentros then jefes, d.jefesDeDatos = #banda.encuentros, true end
	d.bosses = jefes > 0 and jefes or e.jefes
	-- misiones por bando (para «hay N para ti»). 1.5.0 (rendimiento): se cuentan la
	-- primera vez que alguien las mira (d.quests), no al armar la lista: Hoy solo mira
	-- las de tu nivel y armar la lista entera leía cientos de misiones al abrirlo.
	if m and m.misiones and #m.misiones > 0 then
		local misiones = m.misiones
		setmetatable(d, { __index = function(t, k)
			if k ~= "quests" then return nil end
			local qa, qh = 0, 0
			for _, q in ipairs(misiones) do
				local lado = AD.Lado and AD.Lado(q)
				if not lado then
					local r = AD.Mision(q)
					local ref = r and r.inicio and r.inicio[1]
					local info = ref and ref > 0 and AD.Info and AD.Info(ref)
					lado = info and info.lado or nil
				end
				if lado ~= "H" then qa = qa + 1 end
				if lado ~= "A" then qh = qh + 1 end
			end
			local v = { A = qa, H = qh }
			rawset(t, "quests", v)
			return v
		end })
	else
		d.quests = { A = 0, H = 0 }
	end
	return d
end

function D.Lista()
	if lista then return lista end
	local AD = datos()
	local l = {}
	local function poner(mapa, key)
		local d = fila(mapa, key, AD)
		-- (sin datos ni nada guardado no se sabe ni su rango: no sale todavía)
		if d.minLevel or d.entrance or AD then l[#l + 1] = d end
	end
	for mapa, key in pairs(CLAVES) do
		-- (1.9.6: de las que son varias, cada parte; la entera no es una más)
		if Pt.Partes(key) then
			for _, p in ipairs(Pt.Partes(key)) do poner(mapa, p.key) end
		else
			poner(mapa, key)
		end
	end
	table.sort(l, function(a, b)
		local la, lb = a.minLevel or 99, b.minLevel or 99
		if la ~= lb then return la < lb end
		return a.key < b.key
	end)
	if AD then
		lista = l
		guardarEntradas(l)
	end
	return l
end

function D.Entradas() return cuenta().entradas end

function D.Info(key)
	if type(key) ~= "string" then return nil end
	for _, d in ipairs(D.Lista()) do
		if d.key == key then return d end
	end
	-- (1.9.6: la entera, para cuando no se sabe en qué parte estás)
	if Pt.Partes(key) then
		if enteras[key] then return enteras[key] end
		local AD = datos()
		local d = fila(MAPA_DE[key], key, AD)
		if AD then enteras[key] = d end
		return d
	end
	return nil
end

-- 1.9.6: de la mazmorra entera a la parte que toca: donde estás; si no, la que mejor te queda (y entre dos iguales, la que no
-- has hecho). Una parte, o una mazmorra que es una sola, es ella misma.
function D.Elegir(key)
	local partes = Pt.Partes(key)
	if not partes then return key end
	local actual = D.MazmorraActual()
	if actual == key or Pt.Madre(actual) == key then return actual end
	local nivel = D.Nivel()
	local mejor, cuanto
	for _, p in ipairs(partes) do
		local s = math.abs((D.MejorNivel(p.key) or p.min) - nivel) + (D.Hecha(p.key) and 0.5 or 0)
		if not cuanto or s < cuanto then mejor, cuanto = p.key, s end
	end
	return mejor
end

-- El nombre de una mazmorra aunque los datos no estén cargados.
function D.Nombre(key)
	local d = D.Info(key)
	if d and d.name then return d.name end
	return nombreDe(key, MAPA_DE[key])
end

-- 1.5.0: el nivel que mejor le va (dentro de su rango): uno abajo de la
-- mediana del nivel de sus jefes de encuentro (de los datos), si cae en el rango;
-- si no, la mitad del rango. nil sin rango.
-- (1.5.0, rendimiento: se recuerda por mazmorra, mejorMemo; Hoy la pregunta al pintarse)
function D.MejorNivel(key)
	local memo = mejorMemo[key]
	if memo ~= nil then return memo or nil end
	local r = D.MejorNivelSinMemo(key)
	if D.Listo() then mejorMemo[key] = r or false end
	return r
end
function D.MejorNivelSinMemo(key)
	local d = D.Info(key)
	if not (d and d.minLevel) then return nil end
	local lo, hi = d.minLevel, d.maxLevel or d.minLevel
	local AD = datos()
	local niveles = {}
	for _, j in ipairs(D.Jefes(key, true)) do
		local info = AD and AD.Info and j.npc and AD.Info(tonumber(j.npc))
		if info and info.nivelMax and info.nivelMax > 0 and not j.rol then niveles[#niveles + 1] = info.nivelMax end
	end
	sort(niveles)
	local med = niveles[floor((#niveles + 1) / 2)]
	if med and med - 1 >= lo and med - 1 <= hi then return med - 1 end
	return floor((lo + hi) / 2)
end

-- 1.5.0: lo que valen sus misiones para ti, en niveles: la experiencia de las
-- que aún puedes hacer (de tu bando, sin hacer) entre la que te falta para el
-- siguiente nivel. -> { xp, levels, maxed } | nil
function D.XPMisiones(key)
	local AD = datos()
	local m = mazmorraDe(AD, key)
	if not m then return nil end
	local nivel = D.Nivel()
	local tope = (GetMaxPlayerLevel and N.LeerNumero(GetMaxPlayerLevel())) or 60
	if nivel >= tope then return { xp = 0, levels = 0, maxed = true } end
	-- 1.9.6 (5): solo las que puedes hacer (P.Cuentan: ni grises, ni de otra clase, ni cerradas, ni de más nivel) y lo que
	-- cada una te da a TU nivel (AlfaRuta.XPMision). Antes sumaba todas las de tu bando con su experiencia entera.
	local R = rawget(_G, "AlfaRuta")
	local xp = 0
	for _, f in ipairs(M.P and M.P.Cuentan(key) or {}) do
		local mia = type(R) == "table" and R.XPMision and llamar(R.XPMision, f.q.id) or nil
		xp = xp + (tonumber(mia) or (f.q.rewards and tonumber(f.q.rewards.xp)) or 0)
	end
	local falta = UnitXPMax and N.LeerNumero(UnitXPMax("player")) or nil
	if not falta or falta <= 0 then return { xp = xp, levels = 0 } end
	return { xp = xp, levels = xp / falta }
end

-- 1.5.0: buscar una mazmorra por su nombre (en tu idioma) o su clave.
function D.Buscar(texto)
	if type(texto) ~= "string" then return nil end
	local q = lower(texto):gsub("^%s+", ""):gsub("%s+$", "")
	if q == "" then return nil end
	local guion = q:gsub("%s+", "-")
	-- (1.9.6: «Monasterio Escarlata» a secas, la parte que te toca; con su parte, esa)
	if Pt.Partes(q) or Pt.Partes(guion) then return D.Elegir(Pt.Partes(q) and q or guion) end
	for _, d in ipairs(D.Lista()) do
		if d.key == q or d.key == guion or (type(d.name) == "string" and lower(d.name) == q) then return d.key end
	end
	for _, d in ipairs(D.Lista()) do
		if type(d.name) == "string" and find(lower(d.name), q, 1, true) then
			local madre = Pt.Madre(d.key)
			return madre and find(lower(nombreDe(madre, d.map)), q, 1, true) and D.Elegir(madre) or d.key
		end
	end
	return nil
end

---------------------------------------------------------------------------
-- Los consejos: un paquete aparte que se carga la primera vez que se piden
-- los jefes (O57: al entrar al juego no se leen).
---------------------------------------------------------------------------
D.ADDON_CONSEJOS = "Alfa_Mazmorras_Consejos"
local consejosIntentado = false
function D.RecibirConsejos(t)
	if type(t) ~= "table" then return end
	M.Consejos = M.Consejos or {}
	for k, v in pairs(t) do M.Consejos[k] = v end
	jefesCache = {}
end
local function cargarConsejos()
	if M.Consejos and next(M.Consejos) then return true end
	if consejosIntentado or (InCombatLockdown and InCombatLockdown()) then return false end
	consejosIntentado = true
	if N.CargarPaquete then N.CargarPaquete(D.ADDON_CONSEJOS) end -- (1.8.2 (1): medido)
	return M.Consejos ~= nil and next(M.Consejos) ~= nil
end
D.CargarConsejos = cargarConsejos

local function consejosDe(t, j)
	if type(t) ~= "table" then return nil end
	return (j.npc and t[j.npc]) or (j.encuentro and t["e" .. j.encuentro]) or (j.objeto and t["o" .. j.objeto]) or nil
end

-- El nombre de un jefe: el del juego (su globo), el aprendido en tu idioma, o
-- el que diga su número mientras llega.
local function nombreJefe(npc)
	local AD = rawget(_G, "AlfaDatos")
	local s = npc and AD and AD.Nombre and AD.Nombre("pnj", npc)
	if s then return s end
	if npc and M.PinJefe and M.PinJefe.Nombres then
		for nombre, id in pairs(M.PinJefe.Nombres()) do
			if tonumber(id) == npc and type(nombre) == "string" then return nombre end
		end
	end
	if npc and AD and AD.PedirNombre then AD.PedirNombre("pnj", npc) end
	return nil
end
D.NombreJefe = nombreJefe

-- Las misiones de la mazmorra que tienen que ver con un jefe: matarlo, juntar lo
-- que suelta o empezar con un objeto que suelta.
local function misionesDeJefe(AD, m, npc)
	if not (AD and m and npc) then return nil end
	local botin = {}
	for _, b in ipairs(AD.Botin and AD.Botin(npc) or {}) do botin[b.id] = true end
	local out = {}
	for _, q in ipairs(m.misiones or {}) do
		local r = AD.Mision(q)
		if r then
			local como
			local o = r.objetivos or {}
			for i = 1, #o - 2, 3 do
				if o[i] == 1 and o[i + 1] == npc then como = "kill" end
				if not como and o[i] == 2 and botin[o[i + 1]] then como = "item" end
			end
			for _, it in ipairs(r.conObjeto or {}) do if not como and botin[it] then como = "starts" end end
			if como then out[#out + 1] = { id = q, how = como } end
		end
	end
	return #out > 0 and out or nil
end

-- 1.5.7 (H6): los jefes que traen los datos de una mazmorra, en orden: los de las bases
-- (AD.Mazmorra) y, en las 4 de Forever, la lista del juego instalado (AD.JefesMazmorra: su
-- número de encuentro y su orden; su PNJ, si Alfa ya lo aprendió). Los de Forever se llaman
-- por su encuentro («e3493»: idEnc), como los que Alfa aprendía en la 1.5.6. Solo números,
-- y fuera de combate (como todo AlfaDatos). -> { { npc, encuentro, idEnc }, ... }
function D.JefesDeDatos(key, AD)
	AD = AD or datos()
	local mapa = MAPA_DE[key]
	local banda = mapa and BANDA_FOREVER[mapa]
	local function deBanda()
		local l = {}
		for i, enc in ipairs(banda and banda.encuentros or VACIO) do l[i] = { encuentro = enc, idEnc = true } end
		return l
	end
	if not (AD and mapa) then return deBanda() end
	local m = mazmorraDe(AD, key)
	local out = {}
	for _, b in ipairs(m and m.jefes or VACIO) do out[#out + 1] = { npc = b.npc, encuentro = b.encuentro } end
	if FOREVER[mapa] and type(AD.JefesMazmorra) == "function" then
		local ok, jm = pcall(AD.JefesMazmorra, mapa)
		local delJuego = {}
		for _, x in ipairs(ok and type(jm) == "table" and jm or VACIO) do
			if type(x) == "table" and not x.soloJuego and not x.aprendido and tonumber(x.encuentro) then
				delJuego[#delJuego + 1] = { npc = tonumber(x.npc), encuentro = tonumber(x.encuentro), idEnc = true }
			end
		end
		-- (sin la lista del juego, lo de siempre: lo que Alfa aprendió en otras cuentas)
		if #delJuego > 0 then return delJuego end
	end
	if #out == 0 and banda then return deBanda() end
	return out
end

-- Los jefes de una mazmorra, en orden, con sus consejos. El botín se calcula
-- aparte (D.BotinDe) para que indexar los encuentros sea liviano.
--   jefe = { id, orden, nombre, npc, objeto, nivel, encuentro, rol, final, misiones, consejos, indice }
-- ligero: sin cargar el paquete de consejos (D.MejorNivel solo mira los niveles; la
-- lista se rearma con ellos la próxima vez que alguien la pida entera).
function D.Jefes(key, ligero)
	if type(key) ~= "string" then return {} end
	local c = jefesCache[key]
	-- (una lista armada en combate sin los consejos se rearma al salir: ahí se cargan)
	if c and (ligero or not (c.sinConsejos and not consejosIntentado and not (InCombatLockdown and InCombatLockdown()))) then return c end
	local AD = datos()
	local mapa = MAPA_DE[key]
	local m = mazmorraDe(AD, key)
	local conConsejos
	if ligero then conConsejos = M.Consejos ~= nil and next(M.Consejos) ~= nil else conConsejos = cargarConsejos() end
	local consejos = M.Consejos and (M.Consejos[key] or M.Consejos[Pt.Madre(key) or key])
	local out = {}
	local base = {}
	for _, b in ipairs(D.JefesDeDatos(key, AD)) do base[#base + 1] = { npc = b.npc, encuentro = b.encuentro, idEnc = b.idEnc } end
	local deDatos = #base
	-- (lo aprendido al jugarla: las de Forever, y los encuentros que la base no trae)
	local ya, npcsDatos = {}, {}
	for _, b in ipairs(base) do
		if b.encuentro then ya[b.encuentro] = true end
		if b.npc then npcsDatos[tonumber(b.npc)] = true end
	end
	local extra = {}
	local loc = locale()
	-- 1.5.7 (H6): un jefe de los datos sin PNJ (las 4 de Forever: del juego solo vienen su número y su
	-- orden) toma lo que Alfa aprendió al pelear con él: su PNJ, su nombre, su lugar y sus niveles. Su
	-- id sigue siendo «e<encuentro>» (el de lo vencido de antes).
	local apr = jefesAprendidos(key)
	for _, b in ipairs(base) do
		local a = b.encuentro and apr[b.encuentro]
		if not b.npc then b.sinNpc = true end
		if type(a) == "table" and (b.sinNpc or b.idEnc) then
			b.npc = b.npc or tonumber(a.npc)
			b.nombre = type(a.n) == "string" and a.n ~= "" and (a.loc == nil or a.loc == loc) and a.n or nil
			b.lugar = tonumber(a.ui) and tonumber(a.x) and tonumber(a.y) and { ui = tonumber(a.ui), x = tonumber(a.x), y = tonumber(a.y) } or nil
			b.nivel = tonumber(a.l2) or tonumber(a.l1)
			if b.npc then npcsDatos[b.npc] = true end
		end
	end
	for enc, a in pairs(jefesAprendidos(key)) do
		enc = tonumber(enc)
		-- 1.5.7 (H4): un encuentro aprendido con el PNJ de un jefe de los datos es ese mismo jefe con el
		-- número que da el juego de Forever (2744 en vez de 164): no es un jefe más («jefe fantasma»).
		if enc and not ya[enc] and type(a) == "table" and not (tonumber(a.npc) and npcsDatos[tonumber(a.npc)]) then
			-- 1.5.6 (F4): su nombre en tu idioma (el del encuentro, del juego), su lugar en el plano y sus niveles.
			local nom = type(a.n) == "string" and a.n ~= "" and (a.loc == nil or a.loc == loc) and a.n or nil
			local lugar = tonumber(a.ui) and tonumber(a.x) and tonumber(a.y) and { ui = tonumber(a.ui), x = tonumber(a.x), y = tonumber(a.y) } or nil
			extra[#extra + 1] = { npc = tonumber(a.npc), encuentro = enc, orden = tonumber(a.orden) or 99, nombre = nom, lugar = lugar,
				nivel = tonumber(a.l2) or tonumber(a.l1), aprendido = true }
		end
	end
	sort(extra, function(a, b) if a.orden ~= b.orden then return a.orden < b.orden end return a.encuentro < b.encuentro end)
	for _, b in ipairs(extra) do base[#base + 1] = b end
	-- 1.5.6 (F4): el jefe final. Con datos, el último de los datos (un encuentro aprendido de más
	-- no es el final). Sin datos (las de Forever), el que Alfa sabe que cierra la vuelta (a.final,
	-- del diario del juego o de tus vueltas), o el último cuando ya conoces a todos (a.total). Si
	-- no se sabe, ninguno: una primera vuelta no dice «¡Completaste!» a medias.
	local finalEnc, finalIdx
	if deDatos > 0 then
		finalIdx = deDatos
	elseif not (mapa and BANDA_FOREVER[mapa] and BANDA_FOREVER[mapa].abierta) then -- (1.7.9: sin saber cuántos son, ninguno cierra)
		local a = aprendidasLeer(key)
		finalEnc = tonumber(a.final)
		local total = totalAprendido(key, true)
		if not finalEnc and total and #extra >= total and #extra > 0 then finalIdx = #base end
	end
	for i, b in ipairs(base) do
		local info = AD and AD.Info and b.npc and AD.Info(b.npc)
		-- (1.5.6: un jefe aprendido se llama por su encuentro, que no cambia aunque su PNJ se aprenda después)
		local j = {
			id = (b.npc and not b.aprendido and not b.sinNpc and not b.idEnc) and tostring(b.npc) or ("e" .. tostring(b.encuentro)), orden = i, npc = b.npc,
			-- (el de un jefe aprendido es el que dio el juego al pelear, en tu idioma y bien escrito)
			nombre = ((b.aprendido or b.sinNpc or b.idEnc) and b.nombre) or nombreJefe(b.npc) or b.nombre, nivel = (info and info.nivelMax) or b.nivel or nil, encuentro = b.encuentro,
			misiones = misionesDeJefe(AD, m, b.npc), indice = i, aprendido = b.aprendido, lugar = b.lugar,
		}
		j.consejos = consejosDe(consejos, j)
		if i == finalIdx or (finalEnc and b.encuentro == finalEnc) then j.final = true end
		out[#out + 1] = j
	end
	-- (sin los datos no se guarda; sin los consejos, se guarda marcada)
	if not conConsejos then out.sinConsejos = true end
	if AD then jefesCache[key] = out end
	return out
end

function D.Consejos(key)
	cargarConsejos()
	local t = M.Consejos and (M.Consejos[key] or M.Consejos[Pt.Madre(key) or key])
	return type(t) == "table" and t.general or nil
end

---------------------------------------------------------------------------
-- 1.5.0: las misiones de una mazmorra, desde los datos de Alfa.
--   D.Misiones(key, lado) -> { mision, ... } (por nivel)   D.Mision(key, qid) -> mision | nil
--   mision = { id, title, level, minLevel, faction, classes, races, inside, objectives =
--     { { k = "kill"|"item"|"object", id, n } }, start, finish (= { kind, id, name, map, x, y, inside }),
--     startItem = { id, name }, chain = { ids }, rewards = { items, choice, money, xp } }
---------------------------------------------------------------------------
local CLASE_ARCHIVO = { [1] = "WARRIOR", [2] = "PALADIN", [3] = "HUNTER", [4] = "ROGUE", [5] = "PRIEST",
	[7] = "SHAMAN", [8] = "MAGE", [9] = "WARLOCK", [11] = "DRUID" }
local RAZA_ARCHIVO = { [1] = "Human", [2] = "Orc", [3] = "Dwarf", [4] = "NightElf", [5] = "Scourge", [6] = "Tauren",
	[7] = "Gnome", [8] = "Troll" }
local bit = rawget(_G, "bit")
local function deMascara(mascara, tabla)
	if not (bit and type(mascara) == "number" and mascara > 0) then return nil end
	local out = {}
	for i, archivo in pairs(tabla) do
		if bit.band(mascara, 2 ^ (i - 1)) ~= 0 then out[#out + 1] = archivo end
	end
	sort(out)
	return #out > 0 and out or nil
end

local function nombreRef(ref)
	local AD = rawget(_G, "AlfaDatos")
	if not (AD and AD.Nombre) then return nil end
	if ref > 0 then return AD.Nombre("pnj", ref) or nombreJefe(ref) end
	return AD.Nombre("objeto_mundo", -ref)
end

-- Quien da o recibe: en su lugar más cercano a ti (dentro de la instancia: inside).
local function extremo(AD, refs, mapa, aqui)
	local mejor, cuanto
	-- 1.5.1: uno con lugar le gana siempre a uno sin lugar (antes, sin saber
	-- dónde estás, el primero sin lugar se quedaba y la misión no entraba en «Prepárame»).
	local conLugar = false
	for _, ref in ipairs(refs or {}) do
		local dentro = false
		for _, w in ipairs(AD.Mundo and AD.Mundo(ref) or {}) do if w.c == mapa then dentro = true end end
		local e = { kind = ref > 0 and "npc" or "object", id = ref > 0 and ref or -ref, name = nombreRef(ref), inside = dentro or nil }
		local puesto = false
		for _, l in ipairs(AD.Lugares and AD.Lugares(ref) or {}) do
			if l.c ~= mapa then
				local s = aqui and D.Lejania(aqui, l) or nil
				if not mejor or not conLugar or (s and (not cuanto or s < cuanto)) then
					mejor, cuanto = { kind = e.kind, id = e.id, name = e.name, map = l.map, x = l.x, y = l.y }, s
					conLugar = true
				end
				puesto = true
			end
		end
		if not puesto and not mejor then mejor = e end
	end
	return mejor
end

local function cadena(AD, qid)
	local out, visto = {}, { [qid] = true }
	local function subir(q, hondo)
		if hondo > 12 then return end
		local r = AD.Mision(q)
		for _, a in ipairs(r and r.antes or {}) do
			a = a < 0 and -a or a
			if not visto[a] then
				visto[a] = true
				subir(a, hondo + 1)
				out[#out + 1] = a
			end
		end
	end
	subir(qid, 0)
	return out
end

local function misionDe(AD, key, qid, aqui)
	local r = AD.Mision(qid)
	if not r then return nil end
	local mapa = MAPA_DE[key]
	-- El bando: el de sus razas; si la misión no las pide, el de quien la da
	-- (un PNJ de un solo bando no se la da al otro).
	local lado = AD.Lado and AD.Lado(qid) or nil
	if not lado then
		local ref = r.inicio and r.inicio[1]
		local info = ref and ref > 0 and AD.Info and AD.Info(ref)
		lado = info and info.lado or nil
	end
	local q = {
		id = qid, title = AD.Nombre and AD.Nombre("mision", qid) or nil, level = r.nivel, minLevel = r.min,
		faction = lado, classes = deMascara(r.clases, CLASE_ARCHIVO),
		races = deMascara(r.razas, RAZA_ARCHIVO), objectives = {}, chain = cadena(AD, qid),
		rewards = { items = r.recompensas, choice = r.elegir, money = r.dinero, xp = r.xp },
	}
	if not q.title then
		if AD.PedirNombre then AD.PedirNombre("mision", qid) end
		q.title = format(L["Misión n.º %d"], qid)
		q.sinNombre = true
	end
	local o = r.objetivos or {}
	for i = 1, #o - 2, 3 do
		local k = o[i] == 1 and "kill" or o[i] == 2 and "item" or o[i] == 3 and "object" or nil
		if k then q.objectives[#q.objectives + 1] = { k = k, id = o[i + 1], n = o[i + 2] } end
	end
	q.start = extremo(AD, r.inicio, mapa, aqui)
	q.finish = extremo(AD, r.fin, mapa, aqui)
	q.inside = q.start and q.start.inside or nil
	local item = r.conObjeto and r.conObjeto[1]
	if item then
		local C = N.Cliente
		q.startItem = { id = item, name = C and llamar(C.NombreObjeto, item) or nil }
	end
	return q
end

function D.Misiones(key, lado)
	if type(key) ~= "string" then return {} end
	local todas = misionesCache[key]
	if not todas then
		local AD = datos()
		local m = mazmorraDe(AD, key)
		if not m then return {} end
		todas = {}
		local aqui = D.Aqui and D.Aqui() or nil
		for _, qid in ipairs(m.misiones) do
			local q = misionDe(AD, key, qid, aqui)
			if q then todas[#todas + 1] = q end
		end
		sort(todas, function(a, b)
			if (a.level or 0) ~= (b.level or 0) then return (a.level or 0) < (b.level or 0) end
			return a.id < b.id
		end)
		misionesCache[key] = todas
	end
	if not lado then return todas end
	local out = {}
	for _, q in ipairs(todas) do if not q.faction or q.faction == lado then out[#out + 1] = q end end
	return out
end

function D.Mision(key, qid)
	for _, q in ipairs(D.Misiones(key)) do if q.id == qid then return q end end
	local AD = datos()
	return AD and misionDe(AD, key, qid, D.Aqui and D.Aqui() or nil) or nil
end

-- Para quién es (clase, raza) y por qué no es para ti. -> who | nil, why ("class" | "race") | nil
function D.ParaQuien(q)
	if type(q) ~= "table" then return nil end
	local who = (q.classes or q.races) and { classes = q.classes, races = q.races } or nil
	local AD = datos()
	local ok, porque = true, nil
	if AD and AD.Elegible then ok, porque = AD.Elegible(q.id) end
	local why = (not ok and porque == "clase") and "class" or (not ok and porque == "raza") and "race" or nil
	return who, why
end

-- ¿La cierra otra de su grupo (una que ya hiciste o llevas)?
function D.Cerrada(q)
	local AD = datos()
	if not (AD and AD.Elegible and type(q) == "table") then return false end
	local ok, porque = AD.Elegible(q.id)
	return not ok and porque == "excluida"
end

-- Sus objetivos en una línea cada uno: los del juego si la llevas (con tu
-- avance), si no, los de los datos con sus nombres.
function D.TextoObjetivos(q)
	if type(q) ~= "table" then return nil end
	local C = N.Cliente
	local lista = C and llamar(C.ObjetivosMision, q.id)
	if type(lista) == "table" and #lista > 0 then
		local t = {}
		for _, o in ipairs(lista) do if type(o.text) == "string" and o.text ~= "" then t[#t + 1] = o.text end end
		if #t > 0 then return concat(t, "\n") end
	end
	local AD = rawget(_G, "AlfaDatos")
	local t = {}
	for _, o in ipairs(q.objectives or {}) do
		local nombre
		if o.k == "kill" then nombre = AD and AD.Nombre and AD.Nombre("pnj", o.id)
		elseif o.k == "item" then nombre = C and llamar(C.NombreObjeto, o.id)
		elseif o.k == "object" then nombre = AD and AD.Nombre and AD.Nombre("objeto_mundo", o.id) end
		if nombre then
			local base = o.k == "kill" and L["Derrota a %s"] or o.k == "item" and L["Consigue %s"] or L["Usa %s"]
			local linea = format(base, nombre)
			if (o.n or 1) > 1 then linea = linea .. " \195\151" .. o.n end
			t[#t + 1] = linea
		end
	end
	return #t > 0 and concat(t, "\n") or nil
end

---------------------------------------------------------------------------
-- 1.5.0: requisitos y llaves de las mazmorras (lo que sabe Alfa del juego
-- clásico: la misión que te da acceso o la llave que abre). Su estado, del
-- juego: la misión hecha o la llave en tus bolsas.
--   D.Requisitos(key, lado) -> { { id, kind = "attunement" | "key", name, quest | nil, item | nil, faction }, ... }
--   D.EstadoRequisito(r) -> { done, left }
---------------------------------------------------------------------------
local REQUISITOS = {
	["molten-core"] = { { id = "nucleo", kind = "attunement", quest = 7848 } },
	["onyxias-lair"] = { { id = "amuleto", kind = "attunement", item = 16309, quest = { A = 6502, H = 6602 } } },
	["blackwing-lair"] = { { id = "mano", kind = "attunement", quest = 7761 } },
	["blackrock-spire"] = { { id = "sello", kind = "key", item = 12344, quest = 4743 } },
	["naxxramas"] = { { id = "ciudadela", kind = "attunement", quest = { 9121, 9122, 9123 } } },
	["scholomance"] = { { id = "esqueleto", kind = "key", item = 13704, quest = { A = 5505, H = 5511 } } },
	["blackrock-depths"] = { { id = "forjasombra", kind = "key", item = 11000, quest = 3802 } },
	["stratholme"] = { { id = "ciudad", kind = "key", item = 12382 } },
	["dire-maul"] = { { id = "creciente", kind = "key", item = 18249 } },
	["maraudon"] = { { id = "cetro", kind = "item", item = 17191, quest = 7046 } },
	["scarlet-monastery"] = { { id = "escarlata", kind = "key", item = 7146 } },
	["gnomeregan"] = { { id = "taller", kind = "key", item = 6893 } },
	["zulfarrak"] = { { id = "mazo", kind = "item", item = 9240 } },
}
D.REQUISITOS = REQUISITOS

local function misionesDeReq(r, lado)
	local q = r.quest
	if type(q) == "number" then return { q } end
	if type(q) == "table" then
		if q.A or q.H then
			if lado then return { q[lado] } end
			return { q.A, q.H }
		end
		return q
	end
	return {}
end

function D.Requisitos(key, lado)
	local out = {}
	lado = lado or D.Lado()
	-- (1.9.6: la llave, solo en las partes que tienen puertas cerradas con ella)
	local parte = Pt.De(key)
	local suyos = REQUISITOS[key] or (parte and parte.llave and REQUISITOS[parte.madre]) or {}
	for _, r in ipairs(suyos) do
		local qs = misionesDeReq(r, lado)
		local C = N.Cliente
		local nombre = (r.item and C and llamar(C.NombreObjeto, r.item)) or nil
		if not nombre and qs[1] then
			local AD = rawget(_G, "AlfaDatos")
			nombre = AD and AD.Nombre and AD.Nombre("mision", qs[1]) or nil
			if not nombre and AD and AD.PedirNombre then AD.PedirNombre("mision", qs[1]) end
		end
		if not nombre and r.item and C and C.PedirObjeto then llamar(C.PedirObjeto, r.item) end
		out[#out + 1] = { id = r.id, kind = r.kind, item = r.item, quests = qs, name = nombre or L["Requisito"],
			faction = lado }
	end
	return out
end

-- -> { done = bool, left = pasos que faltan | nil }
function D.EstadoRequisito(r)
	if type(r) ~= "table" then return { done = false } end
	local C = N.Cliente
	if r.item and D.Tengo(r.item) then return { done = true, left = 0 } end
	local AD = datos()
	local hecha = false
	for _, q in ipairs(r.quests or {}) do if C and llamar(C.MisionHecha, q) == true then hecha = true end end
	if hecha then return { done = r.kind ~= "key" or not r.item, left = 0 } end
	if not (AD and r.quests and r.quests[1]) then return { done = false } end
	-- Pasos que faltan: la misión y las de antes que aún no haces.
	local falta = 0
	for _, a in ipairs(cadena(AD, r.quests[1])) do
		if not (C and llamar(C.MisionHecha, a) == true) then falta = falta + 1 end
	end
	return { done = false, left = falta + 1 }
end

-- «Guíame» a un requisito: la ruta de Alfa con lo que pide la misión (y sus
-- de antes). -> true | false, razón ("dicho": Alfa ya te dijo por qué no)
function D.GuiarRequisito(r)
	local R = rawget(_G, "AlfaRuta")
	local q = type(r) == "table" and r.quests and r.quests[1]
	if not q then return false, "nothing" end
	if InCombatLockdown and InCombatLockdown() then return false, "combat" end
	if R and type(R.Desbloquear) == "function" then
		local ok, armo, callado = pcall(R.Desbloquear, q)
		if ok and armo ~= false then return true end
		if ok and not callado then return false, "dicho" end
	end
	return false, "nothing"
end

-- 2.0.0: los accesos y llaves que te faltan al 60 (Alfa_Inicio/Tras60.lua), el que menos misiones pide primero. Solo lo que este
-- cliente conoce: la llave por su nombre, o la misión por su título; lo que no contesta se pide (una vez) y se deja fuera.
--   AlfaMazmorras.Accesos(alCambiar) -> { { key, mazmorra, nombre, llave = bool, faltan = misiones | nil, guiar() | nil }, ... }
local AL_60 = { "blackrock-spire", "scholomance", "stratholme", "dire-maul", "onyxias-lair", "molten-core", "blackwing-lair", "naxxramas" }
local esperanAcceso
local pedidas = {} -- (una llave que este cliente no conoce se pide una vez: si no, su «no existe» rehacía la ventana sin parar)
local function llegoLlave(_, bien) if bien ~= false and esperanAcceso then N.Una("mazmorras.accesos", 0.3, esperanAcceso) end end
function D.Accesos(alCambiar)
	esperanAcceso = alCambiar or esperanAcceso
	local C, lado, out = N.Cliente, D.Lado(), {}
	for i, key in ipairs(AL_60) do
		for _, r in ipairs(C and D.Requisitos(key, lado) or {}) do
			local e = D.EstadoRequisito(r)
			if not e.done then
				local q = r.quests[1]
				local nombre
				if r.item then
					nombre = llamar(C.NombreObjeto, r.item)
					if not nombre and not pedidas[r.item] then
						pedidas[r.item] = true
						llamar(C.PedirObjeto, r.item, llegoLlave)
					end
				elseif q then
					nombre = llamar(C.TituloMision, q)
					if not nombre then N.TituloMision(q) end -- (la pide; llega con ALFA_TITULO_MISION)
				end
				if nombre then
					out[#out + 1] = { key = key, mazmorra = D.Nombre(key), nombre = nombre, llave = r.kind == "key",
						faltan = e.left and e.left > 0 and e.left or nil, orden = i,
						-- (left = 0: la misión ya la hiciste y la llave no la tienes; no hay ruta que armar)
						guiar = q and e.left ~= 0 and function() return D.GuiarRequisito(r) == true end or nil }
				end
			end
		end
	end
	table.sort(out, function(a, b)
		local fa, fb = a.faltan or 99, b.faltan or 99
		if fa ~= fb then return fa < fb end
		return a.orden < b.orden
	end)
	return out
end
N.Escuchar("ALFA_TITULO_MISION", function() if esperanAcceso then N.Una("mazmorras.accesos", 0.3, esperanAcceso) end end)
AlfaMazmorras = type(rawget(_G, "AlfaMazmorras")) == "table" and rawget(_G, "AlfaMazmorras") or {}
AlfaMazmorras.Accesos = D.Accesos

-- 1.5.0: la clave de la mazmorra de un mapa de instancia (para la Enciclopedia: AlfaMazmorras.Clave).
function D.Clave(mapa) return CLAVES[tonumber(mapa) or 0] end

-- 1.5.0: el plano (uiMapID) de una mazmorra: donde los datos ponen a su primer
-- jefe (lo pasa el juego); se guarda en la cuenta para no cargar nada después.
function D.PlanoDe(key)
	local e = cuenta().entradas[key]
	if type(e) == "table" and tonumber(e.ui) then return tonumber(e.ui) end
	local AD = rawget(_G, "AlfaDatos")
	if not (AD and AD.Listo and AD.Listo()) then return nil end
	local mapa = MAPA_DE[key]
	for _, j in ipairs(D.Jefes(key)) do
		for _, l in ipairs(j.npc and AD.Lugares(tonumber(j.npc)) or {}) do
			if l.c == mapa and l.map then
				if type(e) == "table" then e.ui = l.map end
				return l.map
			end
		end
	end
	return nil
end

---------------------------------------------------------------------------
-- 1.4.9: el viaje propio. Dónde estás, qué tan lejos queda un punto y la
-- flecha (N.Cliente y N.Viaje), sin PlayerPoint, DirectTravelCost ni
-- Dungeons.GuideTo / GuideToPoint / ShowOnMap del motor.
--   D.Aqui() -> { map, x, y } | nil (dentro de una instancia el juego no la da)
--   D.Lejania(desde, hasta) -> segundos en línea recta (× el rodeo, a tu paso: N.Viaje.SegundosEntre) | nil (otro continente: D.OTRO_CONTINENTE)
--   D.Entrada(key) -> { map, x, y, f } | nil (la del diario, o la guardada en la cuenta)
--   D.Guiar(punto, etiqueta, parada, aviso, que) -> bool   D.GuiarEntrada(key) -> bool
--   D.VerEntradaEnMapa(key) -> bool
---------------------------------------------------------------------------
local A_PIE = 7 -- yardas por segundo (solo sin N.Viaje)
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

-- 1.5.5 (NAV11): con la cuenta única de N.Viaje (V.SegundosEntre: la recta × su rodeo, a tu paso
-- de verdad), la misma que la flecha y el mapa. Antes: la recta / 7. Sin N.Viaje, la de antes.
function D.Lejania(desde, hasta)
	local c1, x1, y1 = alMundo(desde)
	local c2, x2, y2 = alMundo(hasta)
	if not (c1 and c2) then return nil end
	if c1 ~= c2 then return D.OTRO_CONTINENTE end
	local V = N.Viaje
	if type(V) == "table" and type(V.SegundosEntre) == "function" then
		local ok, s = pcall(V.SegundosEntre, { c = c1, wx = x1, wy = y1 }, { c = c2, wx = x2, wy = y2 })
		s = ok and N.LeerNumero(s) or nil
		if s and s >= 0 then return s end
	end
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
-- Botín (1.5.0, R41: de los datos de Alfa, AlfaDatos.Botin, sin el Codex)
---------------------------------------------------------------------------

-- Lo que el cliente sabe de un objeto sin preguntar al servidor: su tipo.
local INVTIPO_NADA = { [""] = true, INVTYPE_NON_EQUIP_IGNORE = true, INVTYPE_NON_EQUIP = true }
local function instantaneo(id)
	if not (C_Item and C_Item.GetItemInfoInstant) then return nil end
	local _, tipo, subtipo, ranura, _, clase, subclase = llamar(C_Item.GetItemInfoInstant, id)
	return clase, subclase, ranura, tipo, subtipo
end

-- La calidad: la del juego, o la del catálogo de Alfa si ya está cargado
-- (no se carga aquí: pesa 2 MB y solo lo pide la Enciclopedia o Builds).
local function calidadDe(id)
	local C = N.Cliente
	local q = C and llamar(C.CalidadObjeto, id)
	if type(q) == "number" then return q end
	local AD = rawget(_G, "AlfaDatos")
	if AD and AD.ObjetosListos and AD.ObjetosListos() then
		local r = AD.Objeto(id)
		return r and r.calidad or nil
	end
	return nil
end

local function nivelDe(id)
	local AD = rawget(_G, "AlfaDatos")
	if AD and AD.ObjetosListos and AD.ObjetosListos() then
		local r = AD.Objeto(id)
		if r and r.req and r.req > 0 then return r.req end
	end
	if C_Item and C_Item.GetItemInfo then
		local r = { llamar(C_Item.GetItemInfo, id) }
		local n = legible(r[5])
		if type(n) == "number" and n > 0 then return n end
	end
	return nil
end

-- Un objeto es "del jefe" si es de misión, o desde poco común con el 5 % o
-- más (o épico); el resto de lo que suelta desde poco común va en "botín poco
-- probable", los EXTRA más probables. Lo de todos los días (tela, comida,
-- pociones: consumibles y materiales) y lo gris no se listan. Una calidad que el
-- juego aún no trae se pide y la página se rehace al llegar (D.Objeto).
local PROPIO, EXTRA = 5, 15
D.PROPIO, D.EXTRA = PROPIO, EXTRA

local function clasificar(lista, j)
	local principal, extra = {}, {}
	local visto = {}
	for _, b in ipairs(lista or {}) do
		local id = tonumber(b.id)
		if id and not visto[id] then
			visto[id] = true
			local clase = instantaneo(id)
			local diario = (clase == 0 or clase == 7 or clase == 5) and not b.mision
			if not diario then
				local q = calidadDe(id)
				-- (1.5.6: lo que vio la manada no trae %: cuenta como «del jefe» si es poco común o mejor)
				local pct = b.pct or ((b.manada or b.visto) and PROPIO) or 0
				local e = { id = id, chance = b.pct, calidad = q, req = nivelDe(id), jefe = j.id, mision = b.mision, visto = b.visto, manada = b.manada }
				if b.mision then
					principal[#principal + 1] = e
				elseif q == nil then
					if pct >= PROPIO then principal[#principal + 1] = e else extra[#extra + 1] = e end
				elseif q >= 4 or (q >= 2 and pct >= PROPIO) then
					principal[#principal + 1] = e
				elseif q >= 2 then
					extra[#extra + 1] = e
				end
			end
		end
	end
	local function porChance(a, b)
		local ca, cb = a.chance or 0, b.chance or 0
		if ca ~= cb then return ca > cb end
		return a.id < b.id
	end
	sort(principal, porChance)
	sort(extra, porChance)
	for i = #extra, EXTRA + 1, -1 do extra[i] = nil end
	return principal, extra
end

-- 1.5.6 (F4): el botín de un jefe que los datos no traen (las mazmorras de Forever): lo que
-- viste soltar tú (vistos[npc], al abrir su botín: % = veces que salió / veces que lo abriste)
-- y lo que dos lobos de tu manada vieron (vistosManada[npc], sin %).
-- -> { { id, pct, visto = true | manada = true }, ... } | nil
function D.BotinVisto(npc)
	npc = tonumber(npc)
	if not npc then return nil end
	local d = cuenta()
	local v = type(d.vistos) == "table" and d.vistos[npc]
	local mn = type(d.vistosManada) == "table" and d.vistosManada[npc]
	local out, ya = {}, {}
	if type(v) == "table" and tonumber(v.k) and v.k > 0 then
		for item, n in pairs(v) do
			if type(item) == "number" and tonumber(n) then
				out[#out + 1] = { id = item, pct = floor(n * 1000 / v.k + 0.5) / 10, visto = true }
				ya[item] = true
			end
		end
	end
	if type(mn) == "table" then
		for item in pairs(mn) do
			if type(item) == "number" and not ya[item] then out[#out + 1] = { id = item, manada = true } end
		end
	end
	if #out == 0 then return nil end
	sort(out, function(a, b)
		local pa, pb = a.pct or 0, b.pct or 0
		if pa ~= pb then return pa > pb end
		return a.id < b.id
	end)
	return out
end

-- -> principal, extra (listas de { id, chance, calidad, req, jefe, mision })
function D.BotinDe(key, j)
	if j.botin then return j.botin, j.extra end
	local AD = datos()
	local lista = AD and AD.Botin and j.npc and AD.Botin(tonumber(j.npc)) or nil
	-- 1.5.6 (F4): sin botín en los datos (las de Forever), el que viste tú o tu manada.
	local deVistos = false
	if (not lista or #lista == 0) and j.npc then
		lista = D.BotinVisto(j.npc)
		deVistos = lista ~= nil
	end
	-- 1.7.9: y lo que cayó en tus bandas, por encuentro (BotinJefe.lua): sin %, porque no abriste tú el cuerpo.
	local Bj = M.BotinEnc
	if j.encuentro and Bj and (not lista or #lista == 0 or deVistos) then
		local v = Bj.Visto(MAPA_DE[key], j.encuentro)
		if v and #v.objetos > 0 then
			local ya = {}
			lista = lista or {}
			for _, b in ipairs(lista) do ya[b.id] = true end
			for _, o in ipairs(v.objetos) do if not ya[o.id] then lista[#lista + 1] = { id = o.id, visto = true } end end
			deVistos = true
		end
	end
	local principal, extra = clasificar(lista, j)
	-- (sin datos, o con calidades que aún no llegan, no se guarda: se rehace; lo visto
	-- cambia con cada vuelta: tampoco)
	local completo = AD ~= nil and not deVistos
	for _, e in ipairs(principal) do if e.calidad == nil and not e.mision then completo = false end end
	for _, e in ipairs(extra) do if e.calidad == nil then completo = false end end
	if completo then j.botin, j.extra = principal, extra end
	return principal, extra
end

-- 1.5.0 (C8): lo que viste tú de cada jefe: cuántas veces abriste su botín y
-- cuántas salió cada cosa (lo anota LOOT_OPENED dentro de la mazmorra, abajo).
-- -> veces que salió, veces que lo abriste | nil
function D.Visto(npc, item)
	npc = tonumber(npc)
	local v = npc and cuenta().vistos
	local t = type(v) == "table" and v[npc]
	if type(t) ~= "table" or not tonumber(t.k) or t.k <= 0 then return nil end
	return tonumber(t[item]) or 0, t.k
end

-- Lo que el cliente sabe de un objeto, sin preguntar al servidor (si no lo
-- tiene, se le pide y se avisa al llegar):
-- -> { nombre, calidad, icono, ranura, tipo, link, req }
function D.Objeto(e)
	local C = N.Cliente
	local id = e.id
	local o = {}
	o.nombre = (C and llamar(C.NombreObjeto, id)) or e.nombre or (L["Objeto"] .. " " .. tostring(id))
	o.calidad = (C and llamar(C.CalidadObjeto, id)) or e.calidad or calidadDe(id)
	o.req = e.req or nivelDe(id)
	o.icono = C and llamar(C.IconoObjeto, id)
	o.link = C and llamar(C.EnlaceObjeto, id)
	local _, _, ranura, tipo, subtipo = instantaneo(id)
	if type(ranura) == "string" and not INVTIPO_NADA[ranura] then
		local nombre = _G[ranura]
		if type(nombre) == "string" and nombre ~= "" then o.ranura = nombre end
	end
	if type(subtipo) == "string" and subtipo ~= "" and o.ranura then
		o.tipo = subtipo
	elseif type(tipo) == "string" and tipo ~= "" then
		o.tipo = tipo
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

-- 1.9.1: el equipo cuyos datos el juego todavía no entrega (la primera vez que lo ves) no es
-- «no te sirve». Se le espera ESPERA_DATOS segundos, o hasta que el juego diga que no lo tiene.
D.ESPERA_DATOS = 10
local esperaDesde = {} -- id -> cuándo se vio sin datos | false: no va a llegar
local function esperaDatos(id)
	local CI = rawget(_G, "C_Item")
	if not CI or esperaDesde[id] == false then return false end
	if legible(llamar(CI.GetItemInfo, id)) ~= nil then return false end
	local _, _, _, ranura = llamar(CI.GetItemInfoInstant, id)
	ranura = legible(ranura)
	if type(ranura) ~= "string" or ranura == "" or ranura == "INVTYPE_NON_EQUIP_IGNORE" then return false end
	local t = GetTime()
	esperaDesde[id] = esperaDesde[id] or t
	return t - esperaDesde[id] < D.ESPERA_DATOS
end
function D.NoLlega(id) if id then esperaDesde[id] = false end end

-- -> true | false | nil; false, "espera": aún no se sabe
function D.MeSirve(id)
	local E = equipo()
	if not (E and E.Usable) then return nil end
	local C = N.Cliente
	local link = (C and llamar(C.EnlaceObjeto, id)) or id
	local jugador = llamar(E.Jugador)
	local info = llamar(E.Info, link)
	if type(info) ~= "table" then
		if esperaDatos(id) then return false, "espera" end
		return false
	end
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
	if not (E and E.QueMejora) then return false end
	if E.Activo and not llamar(E.Activo) then return false end
	local C = N.Cliente
	local link = (C and llamar(C.EnlaceObjeto, id)) or id
	local r = llamar(E.QueMejora, link) -- (1.9.9: la única cuenta)
	if type(r) ~= "table" then return false end
	if r.mejora then return true, r.pct end
	if r.luego then return false, r.pct, r.nivelMin end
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

-- 1.5.7 (P1): vencido alguna vez (lo de por vida: el modo historia, «Tu progreso»).
function D.VencidoSiempre(key, jid)
	local t = prog().jefes[key]
	local r = type(t) == "table" and t[jid]
	return type(r) == "table" and r or nil
end

-- 1.5.7 (P1): lo que cuenta ahora. Dentro de la mazmorra donde estás, los jefes vencidos EN ESTA
-- VUELTA (Vuelta.lua): al repetirla, la brújula, Hoy, la tarjeta de entrada, las marcas y el
-- consejo empiezan de cero. Afuera, los de siempre.
function D.Vencido(key, jid)
	local Vu = M.Vuelta
	if Vu and type(key) == "string" and D.MazmorraActual() == key then return Vu.Vencido(key, jid) end
	return D.VencidoSiempre(key, jid)
end

-- En modo historia, la página de un jefe se abre al vencerlo, y la mazmorra
-- entera al terminarla (o al marcarla como hecha antes).
function D.Descubierto(key, j)
	if not D.Historia() then return true end
	if D.Hecha(key) then return true end
	-- 1.7.8 (mapa): dentro de la mazmorra donde estás, sus jefes se llaman por su nombre (Toxic veía
	-- «Jefe 1, Jefe 2…» en la brújula y en el mapa): el modo historia guarda la sorpresa afuera.
	if type(key) == "string" and D.MazmorraActual() == key then return true end
	return D.VencidoSiempre(key, j.id) ~= nil
end

-- 1.5.7 (P1): dentro de la mazmorra donde estás, los de esta vuelta (Vuelta.lua); afuera, los
-- de siempre. -> vencidos, total (jefes de encuentro), aprendiendo (aún no se saben todos)
function D.Cuenta(key)
	local Vu = M.Vuelta
	if Vu and type(key) == "string" and D.MazmorraActual() == key then
		local v, total, aprendiendo = Vu.Cuenta(key)
		if not total then
			-- (sin saber cuántos tiene: los que ya conoce, como antes)
			local n = 0
			for _, j in ipairs(D.Jefes(key)) do if not j.rol then n = n + 1 end end
			total = math.max(n, v)
		end
		return v, total, aprendiendo
	end
	return D.CuentaSiempre(key)
end

-- -> vencidos, total (jefes de encuentro): los de por vida
function D.CuentaSiempre(key)
	local v, total = 0, 0
	local t = prog().jefes[key]
	local jefes = D.Jefes(key, true) -- (1.9.1: contar no pide los consejos: abrir Planes cargaba su paquete)
	if #jefes == 0 then
		local e = cuenta().entradas[key]
		total = totalAprendido(key) or (e and e.jefes) or 0
		if type(t) == "table" then for _ in pairs(t) do v = v + 1 end end
		return v, total
	end
	local aprendida = false
	for _, j in ipairs(jefes) do
		if not j.rol then
			total = total + 1
			if j.aprendido then aprendida = true end
			if type(t) == "table" and type(t[j.id]) == "table" then v = v + 1 end
		end
	end
	-- 1.5.6 (F4): en una de Forever, los que tiene aunque aún no los conozcas a todos.
	if aprendida then total = math.max(total, totalAprendido(key) or 0) end
	return v, total
end

-- -> true si es la primera vez
-- 1.5.7 (P1): un jefe que cae (o se marca a mano) estando dentro de su mazmorra cuenta también en
-- la vuelta; lo marcado «antes» o por una misión, solo en lo de por vida.
function D.MarcarJefe(key, jid, por)
	local Vu = M.Vuelta
	if Vu and (por == nil or por == "jefe") and D.MazmorraActual() == key then pcall(Vu.Vencer, key, jid) end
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
		if not D.VencidoSiempre(key, j.id) and type(j.misiones) == "table" then
			for _, q in ipairs(j.misiones) do
				if type(q) == "table" and PRUEBA[q.how] and type(q.id) == "number" and llamar(C.MisionHecha, q.id) == true then
					D.MarcarJefe(key, j.id, "mision")
					cambio = true
					break
				end
			end
		end
		if j.final and D.VencidoSiempre(key, j.id) and not D.Hecha(key) then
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
	-- 1.5.7 (H4): los jefes fantasma de antes (migración 13), con los datos ya cargados.
	if D.JuntarFantasmas then pcall(D.JuntarFantasmas) end
	for _, d in ipairs(D.Lista()) do
		N.Respiro() -- (1.7.2: son ~25 ms la primera vez: los jefes y sus misiones de cada una)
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
	for key, h in pairs(p.hechas) do
		if type(h) == "table" and not Pt.YaRepartido(key) then
			hechas = hechas + 1
			veces = veces + (h.veces or 0)
		end
	end
	for key, t in pairs(p.jefes) do
		if type(t) == "table" then for jid in pairs(t) do if not Pt.YaRepartido(key, jid) then jefes = jefes + 1 end end end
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
	-- 1.9.6: el Monasterio Escarlata y La Masacre: la parte por cuya puerta entraste (o la que dijo su jefe). Sin
	-- saberlo, la mazmorra entera.
	local entera = CLAVES[mapa]
	if Pt.Partes(entera) then return Pt.Actual(entera) or entera end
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
	-- 1.5.0: por su mapa de instancia (la lista de Alfa), sin Dungeons.ForMap.
	return CLAVES[mapa]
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

-- 1.5.6 (R3): el índice encuentro -> mazmorra y PNJ -> mazmorra, sin armar los jefes
-- de todas (antes D.Jefes de cada una, con las misiones y el botín de cada jefe:
-- 13-20 ms y 2,8 MB en el cuadro de vencer a un jefe que los datos no traen, y otra
-- vez con el siguiente porque se borraba). Sale de la línea de cada mazmorra en los
-- datos (AD.Mazmorra: solo números, ya en su caché) y de lo aprendido.
-- -> { [encuentro] = key }, { [npc] = key }
local porNpc
local function indiceEncuentros()
	if porEncuentro then return porEncuentro, porNpc or {} end
	local AD = rawget(_G, "AlfaDatos")
	local listo = type(AD) == "table" and type(AD.Listo) == "function" and AD.Listo() and type(AD.Mazmorra) == "function"
	local idx, npcs = {}, {}
	local function deUna(key)
		-- (1.5.7: con la lista del juego de las de Forever)
		for _, b in ipairs(listo and D.JefesDeDatos(key, AD) or VACIO) do
			if b.encuentro then idx[b.encuentro] = key end
			if b.npc then npcs[b.npc] = key end
		end
		for enc, a in pairs(jefesAprendidos(key)) do
			enc = tonumber(enc)
			if enc and idx[enc] == nil then idx[enc] = key end
			local npc = type(a) == "table" and tonumber(a.npc) or nil
			if npc and npcs[npc] == nil then npcs[npc] = key end
		end
	end
	for _, key in pairs(CLAVES) do
		for _, p in ipairs(Pt.Partes(key) or VACIO) do deUna(p.key) end -- (1.9.6: cada jefe, en su parte)
		if not Pt.Partes(key) then deUna(key) end
	end
	if listo then porEncuentro, porNpc = idx, npcs end
	return idx, npcs
end
D.IndiceEncuentros = indiceEncuentros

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

-- 1.5.7 (H4): el número de encuentro que da el juego de Forever, pasado al de los datos de Alfa
-- (AlfaDatos.EncuentroJuego, equipo de datos: { encuentro, npc } o el número). -> encuentro, npc | nil
local function encuentroDelJuego(encId)
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) ~= "table" or type(AD.EncuentroJuego) ~= "function" or (InCombatLockdown and InCombatLockdown()) then return nil end
	if AD.Listo and not AD.Listo() then return nil end
	local ok, r = pcall(AD.EncuentroJuego, encId)
	if not ok then return nil end
	if type(r) == "number" then return r, nil end
	if type(r) == "table" then return tonumber(r.encuentro or r.alfa or r.enc), tonumber(r.npc) end
	return nil
end
D.EncuentroDelJuego = encuentroDelJuego

-- Los PNJ que pudieron ser el jefe de un encuentro: lo que dicen los datos o se aprendió (jefesNpc),
-- el PNJ de lo aprendido en esa mazmorra y los que se vieron en boss1..5 al empezar (Aprender.lua).
local function npcsDelEncuentro(key, encId)
	local out = {}
	local function poner(n) n = tonumber(n) if n and n > 0 then out[#out + 1] = n end end
	poner(npcDelEncuentro(encId))
	local _, n2 = encuentroDelJuego(encId)
	poner(n2)
	local a = key and jefesAprendidos(key)[encId]
	if type(a) == "table" then poner(a.npc) end
	local Ap = M.Aprender
	if Ap and Ap.NpcsDe then for _, n in ipairs(Ap.NpcsDe(encId) or VACIO) do poner(n) end end
	return out
end
D.NpcsDelEncuentro = npcsDelEncuentro

local function jefePorEncuentro(key, encId, nombre)
	if not key then return nil end
	local jefes = D.Jefes(key)
	for _, j in ipairs(jefes) do
		if j.encuentro == encId then return j end
	end
	-- (1.5.7, H4: el número del juego de Forever pasado al de los datos)
	local alfa = encuentroDelJuego(encId)
	if alfa then
		for _, j in ipairs(jefes) do
			if j.encuentro == alfa then return j end
		end
	end
	for _, npc in ipairs(npcsDelEncuentro(key, encId)) do
		for _, j in ipairs(jefes) do
			if tonumber(j.npc) == npc then return j end
		end
	end
	if not secreto(nombre) and type(nombre) == "string" and nombre ~= "" then
		local n = lower(nombre)
		for _, j in ipairs(jefes) do
			if type(j.nombre) == "string" and lower(j.nombre) == n then return j end
		end
	end
	return nil
end
D.JefePorEncuentro = jefePorEncuentro

-- Las otras alas del mismo mapa de instancia (el Monasterio Escarlata, La Masacre).
local function hermanas(key)
	local out = {}
	local e = cuenta().entradas[key]
	local mapa = (type(e) == "table" and tonumber(e.mapa)) or MAPA_DE[key]
	if not mapa then return out end
	local madre = Pt.Madre(key) or key
	for _, p in ipairs(Pt.Partes(madre) or VACIO) do if p.key ~= key then out[#out + 1] = p.key end end
	if #out > 0 then return out end
	for k, x in pairs(cuenta().entradas) do
		if k ~= key and type(x) == "table" and tonumber(x.mapa) == mapa then out[#out + 1] = k end
	end
	sort(out)
	return out
end

---------------------------------------------------------------------------
-- 1.5.6 (F4): aprender un jefe de una mazmorra (las de Forever: las bases no las
-- traen). Lo llaman el fin del encuentro (aquí), Aprender.lua (al empezar la
-- pelea, el diario del juego, el botín) y la manada (f = 2: lo dijeron dos lobos).
--   info = { npc, n (su nombre en tu idioma, del juego), ui, x, y (su lugar en el
--     plano, 0-1), l1, l2 (niveles), orden, diario (el orden es el del diario) }
--   aprendidas[key].jefes[encuentro] = { npc, orden, n, loc, ui, x, y, lf, l1, l2, f, t }
-- Lo tuyo manda: lo de la manada solo llena lo que no sabías. -> registro, esNuevo, cambió
---------------------------------------------------------------------------
D.MAX_APRENDIDOS = 40
function D.AprenderJefe(key, encId, info, f)
	encId = tonumber(encId)
	if not (type(key) == "string" and MAPA_DE[key] and encId and encId > 0 and encId == floor(encId)) then return nil end
	info = type(info) == "table" and info or VACIO
	local a = aprendidas(key)
	a.mapa = MAPA_DE[key]
	local j = a.jefes[encId]
	local nuevo = false
	if type(j) ~= "table" then
		local n = 0
		for _ in pairs(a.jefes) do n = n + 1 end
		if n >= D.MAX_APRENDIDOS then return nil end
		j = { orden = tonumber(info.orden) or (n + 1), f = f or 1, t = ahora() }
		a.jefes[encId] = j
		nuevo = true
	elseif not f and j.f ~= 1 then
		j.f = 1
	end
	local cambio = nuevo
	local npc = tonumber(info.npc)
	if npc and npc > 0 and npc == floor(npc) and j.npc ~= npc and not (f == 2 and j.npc) then j.npc, cambio = npc, true end
	local nom = info.n
	if not f and not secreto(nom) and type(nom) == "string" and nom ~= "" and #nom <= 60 and j.n ~= nom then
		j.n, j.loc, cambio = nom, locale(), true
	end
	local ui, x, y = tonumber(info.ui), tonumber(info.x), tonumber(info.y)
	if ui and x and y and x >= 0 and x <= 1 and y >= 0 and y <= 1 and (not j.ui or (j.lf == 2 and not f)) then
		j.ui, j.x, j.y, j.lf, cambio = ui, floor(x * 1000 + 0.5) / 1000, floor(y * 1000 + 0.5) / 1000, f, true
	end
	for _, nv in ipairs({ tonumber(info.l1) or false, tonumber(info.l2) or false }) do
		if nv and nv >= 1 and nv <= 63 and nv == floor(nv) then
			if not j.l1 or nv < j.l1 then j.l1, cambio = nv, true end
			if not j.l2 or nv > j.l2 then j.l2, cambio = nv, true end
		end
	end
	-- (el orden del diario del juego manda sobre el de tus vueltas)
	local o = tonumber(info.orden)
	if info.diario and o and o >= 1 and o <= D.MAX_APRENDIDOS and j.orden ~= o then j.orden, j.od, cambio = o, true, true end
	if cambio then
		j.t = ahora()
		jefesCache[key], mejorMemo[key] = nil, nil
		if porEncuentro then porEncuentro[encId] = porEncuentro[encId] or key end
		if porNpc and j.npc then porNpc[j.npc] = porNpc[j.npc] or key end
		-- (la fila de la lista: cuántos jefes tiene, sin rearmar la lista entera)
		if lista then
			for _, d in ipairs(lista) do
				if d.key == key then
					local t = totalAprendido(key)
					if t and (not d.bosses or t > d.bosses) then d.bosses = t end
					if not d.minLevel then d.minLevel, d.maxLevel = nivelesAprendidos(key) end
				end
			end
		end
		D.Avisar("jefes")
	end
	return j, nuevo, cambio
end

-- 1.5.6 (F4): lo que se sabe del final de una vuelta aprendida (el diario del juego o
-- tus vueltas, Aprender.lua): cuántos jefes tiene y el encuentro del último.
-- diario: lo dijo el diario del juego (ya no lo cambian tus vueltas ni la manada).
function D.AprenderFinal(key, total, final, f, diario)
	if not (type(key) == "string" and MAPA_DE[key]) then return false end
	local banda = BANDA_FOREVER[MAPA_DE[key]]
	if banda and banda.abierta then return false end -- 1.7.9: una vuelta con los jefes que abrió el juego no dice cuántos son
	local a = aprendidas(key)
	local cambio = false
	total, final = tonumber(total), tonumber(final)
	if not (total and total >= 1 and total <= D.MAX_APRENDIDOS) then total = nil end
	if not (final and final > 0) then final = nil end
	if a.fd and not diario then return false end
	-- (una vuelta tuya con más jefes que antes, o el diario: cuántos tiene y cuál cierra)
	local manda = diario or (not f and total and (not a.total or total > a.total)) or (not f and a.ff == 2)
	if total and (manda or not a.total) and a.total ~= total then a.total, cambio = total, true end
	if final and (manda or not a.final) and a.final ~= final then a.final, a.ff, cambio = final, f, true end
	if diario and not a.fd then a.fd, cambio = true, true end
	if cambio then
		jefesCache[key] = nil
		if lista then
			for _, d in ipairs(lista) do if d.key == key and a.total and (not d.bosses or a.total > d.bosses) then d.bosses = a.total end end
		end
	end
	return cambio
end

---------------------------------------------------------------------------
-- 1.5.7 (H4): los números de encuentro del juego de Forever. En 10 mazmorras no son los de las
-- bases (las Minas: 2741-2747 contra 161-167) y Alfa aprendía un jefe nuevo por cada uno: «jefes
-- fantasma» en el camino de jefes, «4 de 9» con 7 jefes y el que de verdad cayó sin marcar.
---------------------------------------------------------------------------
-- Los PNJ de los jefes de los datos de una mazmorra -> { [npc] = true } | nil (sin datos)
local function npcsDeDatos(key)
	local AD = rawget(_G, "AlfaDatos")
	local mapa = MAPA_DE[key]
	if not (mapa and type(AD) == "table" and AD.Listo and AD.Listo() and AD.Mazmorra) then return nil end
	local ok, l = pcall(D.JefesDeDatos, key, AD)
	if not (ok and type(l) == "table" and #l > 0) then return nil end
	local out = {}
	for _, b in ipairs(l) do if tonumber(b.npc) then out[tonumber(b.npc)] = true end end
	return out
end
D.NpcsDeDatos = npcsDeDatos

-- ¿Se puede aprender este encuentro como un jefe más? En una mazmorra sin datos (Forever), sí; con
-- datos, solo si su PNJ se sabe y no es de ninguno de sus jefes (un jefe que Forever agregó).
-- Un encuentro que el juego trae y las bases no (3676 en las Minas): no es un jefe de la lista.
function D.EsSoloJuego(encId)
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) ~= "table" or type(AD.EncuentroJuego) ~= "function" or (InCombatLockdown and InCombatLockdown()) then return false end
	local ok, r = pcall(AD.EncuentroJuego, encId)
	return ok and type(r) == "table" and r.soloJuego and true or false
end

function D.PuedeAprenderJefe(key, encId)
	local datosNpc = npcsDeDatos(key)
	if not datosNpc then return true end
	if D.EsSoloJuego(encId) then return false end
	local npcs = npcsDelEncuentro(key, encId)
	if #npcs == 0 then return false end
	for _, n in ipairs(npcs) do if datosNpc[n] then return false end end
	return true
end

-- Anota que un encuentro (el número del juego) es tal PNJ: lo lee npcDelEncuentro la próxima vez.
-- Los datos de Alfa mandan (si dicen otro PNJ para ese número, no se anota).
function D.AnotarEncuentro(encId, npc)
	encId, npc = tonumber(encId), tonumber(npc)
	if not (encId and npc and encId > 0 and npc > 0) then return false end
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) == "table" and type(AD.JefeDeEncuentro) == "function" and not (InCombatLockdown and InCombatLockdown()) then
		local ok, deDatos = pcall(AD.JefeDeEncuentro, encId)
		if ok and tonumber(deDatos) then return false end
	end
	local d = cuenta()
	if type(d.jefesNpc) ~= "table" then d.jefesNpc = {} end
	if tonumber(d.jefesNpc[encId]) == npc then return false end
	if d.jefesNpc[encId] == nil then
		local n = 0
		for _ in pairs(d.jefesNpc) do n = n + 1 if n >= 400 then return false end end
	end
	d.jefesNpc[encId] = npc
	return true
end

-- Los fantasmas que ya quedaron guardados (cuentas de antes; la migración 13 lo pide una vez por
-- cuenta y cada personaje lo hace una vez): el encuentro aprendido con el PNJ de un jefe de los
-- datos se borra de lo aprendido (y se anota que ese número es ese PNJ), y lo vencido con «e<encuentro>»
-- pasa al jefe de verdad. Con los datos cargados y fuera de combate. -> cuántos se juntaron
function D.JuntarFantasmas(forzar)
	if (InCombatLockdown and InCombatLockdown()) or not datos() then return 0 end
	local d, p = cuenta(), prog()
	local n = 0
	if forzar or d.fantasmas then
		local a = type(d.aprendidas) == "table" and d.aprendidas or VACIO
		for key, x in pairs(a) do
			local datosNpc = MAPA_DE[key] and npcsDeDatos(key)
			if datosNpc and type(x) == "table" and type(x.jefes) == "table" then
				local claves = {}
				for enc in pairs(x.jefes) do claves[#claves + 1] = enc end
				for _, enc in ipairs(claves) do
					local j = x.jefes[enc]
					local npc = type(j) == "table" and tonumber(j.npc) or nil
					if npc and datosNpc[npc] then
						D.AnotarEncuentro(tonumber(enc), npc)
						x.jefes[enc] = nil
						n = n + 1
					end
				end
				jefesCache[key] = nil
			end
		end
		d.fantasmas = nil
	end
	if forzar or not p.fantasmas157 then
		for key, t in pairs(p.jefes) do
			if type(t) == "table" and npcsDeDatos(key) then
				local ids = {}
				for _, j in ipairs(D.Jefes(key)) do ids[j.id] = j end
				local claves = {}
				for jid in pairs(t) do claves[#claves + 1] = jid end
				for _, jid in ipairs(claves) do
					local enc = not ids[jid] and tonumber(tostring(jid):match("^e(%d+)$"))
					if enc then
						for _, npc in ipairs(npcsDelEncuentro(key, enc)) do
							local bueno
							for _, j in pairs(ids) do if tonumber(j.npc) == npc then bueno = j break end end
							if bueno then
								if type(t[bueno.id]) ~= "table" then t[bueno.id] = t[jid] end
								t[jid] = nil
								n = n + 1
								break
							end
						end
					end
				end
			end
		end
		p.fantasmas157 = true
	end
	if n > 0 then
		porEncuentro, porNpc = nil, nil
		D.Avisar("jefes")
	end
	return n
end

-- La migración 13 (1.5.7): juntar los jefes fantasma de antes. Al entrar todavía no hay datos
-- cargados: solo se anota y D.JuntarFantasmas lo hace en cuanto los hay (al abrir la página o
-- al entrar a una mazmorra).
if N.Migracion then N.Migracion(13, function() cuenta().fantasmas = true end) end

---------------------------------------------------------------------------
-- Fin de un encuentro: el jefe queda vencido; el último, la mazmorra hecha.
---------------------------------------------------------------------------

local recientes = {} -- encounterID -> momento (ENCOUNTER_END y BOSS_KILL llegan juntos)

-- 1.5.6 (R3): en partes. Si los datos aún no estaban cargados, se cargan en su
-- propio cuadro y lo demás va en el siguiente; el jefe se busca en la mazmorra
-- donde estás (y sus alas) o en el índice de números, nunca armando los jefes de
-- todas; lo que se le cuenta al jugador sale un momento después.
local function alVencer(encId, nombre, yaCargo)
	local AD = rawget(_G, "AlfaDatos")
	if not yaCargo and type(AD) == "table" and type(AD.Cargar) == "function" and type(AD.Listo) == "function" and not AD.Listo() then
		local function luego() N.FueraDeCombate(function() alVencer(encId, nombre, true) end) end
		N.Despues(0, function() N.FueraDeCombate(function() pcall(AD.Cargar) N.Despues(0, luego) end) end)
		return
	end
	if not D.Listo() then return end
	local key = D.MazmorraActual()
	-- (1.9.6: sin saber en qué parte estás, el jefe lo dice: se busca en cada una)
	local j = not Pt.Partes(key) and jefePorEncuentro(key, encId, nombre) or nil
	if not j and key then
		for _, k in ipairs(hermanas(key)) do
			j = jefePorEncuentro(k, encId, nombre)
			if j then key = k break end
		end
	end
	-- (por el número del encuentro o, si los datos no lo traen, por su PNJ: 1.4.9, R39)
	if not j then
		local idx, npcs = indiceEncuentros()
		local k = idx[encId]
		if not k then
			for _, npc in ipairs(npcsDelEncuentro(key, encId)) do
				k = npcs[npc]
				if k then break end
			end
		end
		if k and k ~= key then
			local x = jefePorEncuentro(k, encId, nombre)
			if x then key, j = k, x end
		end
	end
	-- 1.5.0: en una mazmorra que los datos no traen (las de Forever) o con un
	-- encuentro que no tienen, el jefe se aprende al vencerlo: su encuentro, su
	-- PNJ (si se sabe), su nombre (1.5.6) y su orden.
	-- 1.5.7 (H4): en una mazmorra con datos solo si se sabe que es un jefe que los datos no traen (su
	-- PNJ no es de ninguno de sus jefes): sin saber quién es, no se inventa un «jefe fantasma».
	local actual = D.MazmorraActual()
	if not j and actual and D.MapaDe(actual) and D.PuedeAprenderJefe(actual, encId) then
		key = actual
		local npc = npcsDelEncuentro(actual, encId)[1]
		D.AprenderJefe(key, encId, { npc = npc, n = nombre })
		j = jefePorEncuentro(key, encId, nombre)
	elseif j and (j.aprendido or (not j.npc and j.encuentro == encId)) and nombre and not j.nombre then
		-- (1.5.7: también el de un jefe de los datos que solo trae su número, los de Forever)
		D.AprenderJefe(key, encId, { n = nombre })
	end
	if not j then return end
	if Pt.De(key) and D.MazmorraActual() then Pt.Confirmar(key, "jefe") end -- (1.9.6)
	-- 1.5.7 (H4): ese número del juego es este jefe (la próxima vez se encuentra a la primera).
	if j.encuentro ~= encId and tonumber(j.npc) then D.AnotarEncuentro(encId, tonumber(j.npc)) end
	-- 1.4.8 (C43): el jefe dice en qué ala estás (para la próxima vez).
	if j.encuentro == encId and D.MapaUI then D.AprenderAla(key) end
	-- 1.5.7 (P1): cae en esta vuelta (con su número de encuentro) y en lo de por vida.
	local Vu = M.Vuelta
	if Vu and Vu.Vencer and D.MazmorraActual() == key then pcall(Vu.Vencer, key, j, encId) end
	local nuevo = D.MarcarJefe(key, j.id, "jefe")
	local final = j.final
	local primeraVez
	if final then primeraVez = D.MarcarHecha(key, "jefe", true) end
	local Ap = M.Aprender
	if Ap and Ap.AlVencer then pcall(Ap.AlVencer, key, encId, j) end
	-- 1.5.6 (N7): el nombre del jefe (el suyo, o el del encuentro que da el juego); sin
	-- ninguno, no se dice «Descubriste a ?».
	local nombreJ = (type(j.nombre) == "string" and j.nombre ~= "" and j.nombre) or nombre
	N.Una("mazmorras.vencerAviso." .. tostring(encId), 0.05, function()
		local nombreM = D.Nombre(key)
		if final then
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
		elseif nuevo and nombreJ and D.Historia() and N.Get(ID, "avisoDescubrir") then
			anunciar("jefe", key, j, nombreJ, format(L["Descubriste a %s (%s)."], nombreJ, nombreM))
		end
		D.Avisar("progreso")
	end, { fueraDeCombate = true })
end
D.AlVencer = alVencer

local function victoria(encId, nombre)
	encId = legible(encId)
	if type(encId) ~= "number" then return end
	nombre = legible(nombre)
	if type(nombre) ~= "string" or nombre == "" then nombre = nil end
	local t = GetTime and GetTime() or 0
	local antes = recientes[encId]
	if antes and t - antes < 60 then return end
	recientes[encId] = t
	-- Fuera de combate: los datos no se cargan en combate.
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
	-- 1.5.6 (R3): el índice de encuentros, listo antes del primer jefe (en otro cuadro).
	-- 1.5.7 (H4): y los jefes fantasma que quedaron de antes se juntan con los de verdad.
	if N.Despues then N.Despues(1.5, function() N.FueraDeCombate("mazmorras.indice", function() pcall(D.JuntarFantasmas) indiceEncuentros() end) end) end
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
-- 1.5.0: lo que se aprende al jugar
--   * la entrada por donde entraste (si los datos no la tienen: las de Forever,
--     o una banda que se entra desde otra instancia), al cambiar de mapa;
--   * C8: el botín que viste de cada jefe (LOOT_OPENED, una vez por cuerpo);
--   * C22: en qué piso está cada altura de la mazmorra, por los PNJ que tienes
--     en el blanco (uno con un solo lugar en la instancia: su altura es la de
--     ese piso). AlfaDatos.Lugares lo usa (AD.PisoDe) para poner cada punto en
--     el plano de su piso.
-- Nada de esto en combate ni con valores secretos.
---------------------------------------------------------------------------
local antesDeEntrar -- { map, x, y } tu lugar justo antes de la pantalla de carga
N.Evento("PLAYER_LEAVING_WORLD", function()
	local C = N.Cliente
	if C and llamar(C.EnInstancia) then antesDeEntrar = nil return end
	antesDeEntrar = D.Aqui()
end)

-- f = 2: la dijo la manada (dos lobos, Aprender.lua); la tuya manda y la de la manada no la pisa.
function D.AprenderEntrada(key, p, f)
	if not (type(key) == "string" and MAPA_DE[key] and type(p) == "table" and p.map and p.x and p.y) then return false end
	local x, y = tonumber(p.x), tonumber(p.y)
	if not (x and y and x >= 0 and x <= 100 and y >= 0 and y <= 100) then return false end
	local forever = FOREVER[MAPA_DE[key]]
	local d = D.Info(key)
	if d and d.entrance and not forever then return false end -- (los datos ya la tienen)
	local a = aprendidas(key)
	local vieja = type(a.entrada) == "table" and a.entrada or nil
	if f == 2 and vieja and vieja.f ~= 2 then return false end
	local e = { m = p.map, x = floor(x * 10 + 0.5) / 10, y = floor(y * 10 + 0.5) / 10, f = f == 2 and 2 or nil }
	local igual = vieja and vieja.m == e.m and math.abs((vieja.x or 0) - e.x) < 1 and math.abs((vieja.y or 0) - e.y) < 1 and (vieja.f == e.f)
	a.entrada = e
	lista = nil
	-- 1.5.7 (H5): la de una de Forever, para tu manada (y de ahí, con tools/aprende.py, para los datos).
	if forever and not f and not igual and M.Aprender and M.Aprender.CompartirEntrada then N.Intentar("mazmorras.aprender.CompartirEntrada", M.Aprender.CompartirEntrada, key) end
	return true
end

local function alEntrar()
	local p = antesDeEntrar
	antesDeEntrar = nil
	local C = N.Cliente
	if not (p and C and llamar(C.EnInstancia)) then return end
	local mapa = legible(llamar(C.MapaInstancia))
	local key = type(mapa) == "number" and CLAVES[mapa] or nil
	if key then D.AprenderEntrada(key, p) end
end
N.Evento("PLAYER_ENTERING_WORLD", function(_, inicial, recarga)
	Pt.AlEntrar(antesDeEntrar, inicial == true or recarga == true) -- 1.9.6: por qué puerta entraste
	alEntrar()
end)

-- C8: el botín de cada jefe que abriste.
local cuerpos = {} -- GUID -> true (una vez por cuerpo, esta sesión)
local function contarBotin()
	local C = N.Cliente
	if not (C and llamar(C.EnInstancia)) or (InCombatLockdown and InCombatLockdown()) then return end
	local key = D.MazmorraActual()
	if not key then return end
	-- 1.5.6 (F4): el cuerpo de un jefe que Alfa vio pelear (su GUID, Aprender.lua) dice su PNJ
	-- si aún no se sabía; y la lista de jefes se arma aquí si hace falta (antes solo la que ya
	-- estaba armada: en una de Forever, ninguna).
	local Ap = M.Aprender
	if Ap and Ap.AlBotin then pcall(Ap.AlBotin, key) end
	local jefes, aprendido = {}, {}
	for _, j in ipairs(D.Jefes(key) or {}) do
		if j.npc then
			jefes[tonumber(j.npc)] = true
			if j.aprendido then aprendido[tonumber(j.npc)] = true end
		end
	end
	if not next(jefes) then return end
	local n = legible(llamar(rawget(_G, "GetNumLootItems")))
	if type(n) ~= "number" or n <= 0 then return end
	local d = cuenta()
	if type(d.vistos) ~= "table" then d.vistos = {} end
	local porCuerpo = {}
	for slot = 1, math.min(n, 30) do
		local link = legible(llamar(rawget(_G, "GetLootSlotLink"), slot))
		local item = type(link) == "string" and tonumber(match(link, "item:(%d+)")) or nil
		local fuentes = { llamar(rawget(_G, "GetLootSourceInfo"), slot) }
		for i = 1, #fuentes, 2 do
			local g = legible(fuentes[i])
			local npc = M.PinJefe and M.PinJefe.NpcDeGuid and M.PinJefe.NpcDeGuid(g) or nil
			if npc and jefes[npc] and not cuerpos[g] then
				porCuerpo[g] = porCuerpo[g] or { npc = npc, items = {} }
				if item then porCuerpo[g].items[item] = true end
			end
		end
	end
	for g, c in pairs(porCuerpo) do
		cuerpos[g] = true
		local t = d.vistos[c.npc]
		if type(t) ~= "table" then t = { k = 0 } d.vistos[c.npc] = t end
		t.k = (tonumber(t.k) or 0) + 1
		local nuevos = false
		for item in pairs(c.items) do
			if not t[item] then nuevos = true end
			t[item] = (tonumber(t[item]) or 0) + 1
		end
		if M.BotinEnc then N.Intentar("mazmorras.botinCuerpo", M.BotinEnc.DelCuerpo, key, c.npc, c.items) end -- 1.7.9
		-- 1.5.6 (F4): lo que suelta un jefe de Forever, para tu manada (dos lobos lo confirman).
		if nuevos and aprendido[c.npc] and Ap and Ap.CompartirBotin then pcall(Ap.CompartirBotin, c.npc) end
		-- (lo visto cambia lo que la página enseña de ese jefe)
		for _, j in ipairs(jefesCache[key] or {}) do
			if tonumber(j.npc) == c.npc and j.aprendido then j.botin, j.extra = nil, nil end
		end
	end
	if next(porCuerpo) then D.Avisar("botin") end
end
D.ContarBotin = contarBotin
N.Evento("LOOT_OPENED", function() contarBotin() end)

-- C22: los pisos. cuenta().pisos[mapa de la instancia][plano] = { zMin, zMax }
local MARGEN_PISO = 8
function D.PisoDe(c, z)
	local t = cuenta().pisos
	local p = type(t) == "table" and t[tonumber(c) or 0]
	if type(p) ~= "table" or type(z) ~= "number" then return nil end
	local mejor, dist
	for ui, r in pairs(p) do
		if type(r) == "table" and r[1] and r[2] then
			local d = (z < r[1] and r[1] - z) or (z > r[2] and z - r[2]) or 0
			if d <= MARGEN_PISO and (not dist or d < dist) then mejor, dist = tonumber(ui), d end
		end
	end
	return mejor
end

function D.AprenderPiso(npc)
	npc = tonumber(npc)
	local C = N.Cliente
	if not npc or (InCombatLockdown and InCombatLockdown()) or not (C and llamar(C.EnInstancia)) then return false end
	local AD = rawget(_G, "AlfaDatos")
	if not (AD and AD.Listo and AD.Listo() and AD.Mundo) then return false end
	local mapa = legible(llamar(C.MapaInstancia))
	local ui = D.MapaUI()
	if type(mapa) ~= "number" or not ui then return false end
	local z
	local n = 0
	for _, w in ipairs(AD.Mundo(npc)) do
		if w.c == mapa then n = n + 1 z = w.z end
	end
	if n ~= 1 or type(z) ~= "number" then return false end
	local d = cuenta()
	if type(d.pisos) ~= "table" then d.pisos = {} end
	local p = d.pisos[mapa]
	if type(p) ~= "table" then p = {} d.pisos[mapa] = p end
	local r = p[ui]
	if type(r) ~= "table" then
		p[ui] = { z, z }
	elseif z >= r[1] and z <= r[2] then
		return false
	else
		r[1], r[2] = math.min(r[1], z), math.max(r[2], z)
	end
	if AD.OlvidarCache then AD.OlvidarCache() end
	return true
end

N.Evento("PLAYER_TARGET_CHANGED", function()
	if InCombatLockdown and InCombatLockdown() then return end
	local C = N.Cliente
	if not (C and llamar(C.EnInstancia)) then return end
	local g = legible(llamar(rawget(_G, "UnitGUID"), "target"))
	local npc = M.PinJefe and M.PinJefe.NpcDeGuid and M.PinJefe.NpcDeGuid(g) or nil
	if npc then D.AprenderPiso(npc) end
end)

do
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) == "table" and AD.PisoDe == nil then AD.PisoDe = function(c, z) return D.PisoDe(c, z) end end
end

---------------------------------------------------------------------------
-- Cachés: los nombres llegan del juego cuando los tiene (AD.AlNombre)
---------------------------------------------------------------------------
local avisoNombres
local function nombresLlegaron()
	if avisoNombres then return end
	avisoNombres = true
	local function ya()
		avisoNombres = nil
		D.Avisar("nombres")
	end
	if N.Despues then N.Despues(0.5, ya) else ya() end
end

do
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) == "table" and type(AD.AlNombre) == "function" then
		AD.AlNombre(function(tipo, id, nombre)
			local cambio = false
			if tipo == "pnj" then
				for _, js in pairs(jefesCache) do
					for _, j in ipairs(js) do
						if tonumber(j.npc) == id and j.nombre ~= nombre then j.nombre, cambio = nombre, true end
					end
				end
			elseif tipo == "mision" then
				for _, qs in pairs(misionesCache) do
					for _, q in ipairs(qs) do
						if q.id == id and q.sinNombre then q.title, q.sinNombre, cambio = nombre, nil, true end
					end
				end
			end
			if cambio then nombresLlegaron() end
		end)
	end
end
