-- Alfa - Núcleo: Alfa aprende Forever (1.4.7): quién da y recibe cada misión, dónde están los PNJ y qué sueltan. toxic3000 / La Jauría. GPL-3.0.
--
-- Forever tiene misiones, PNJ y botín que las bases de VMaNGOS y CMaNGOS no
-- traen (o que cambió). Alfa los aprende mientras juegas, solo de lo que el
-- juego te enseña a ti:
--   QUEST_DETAIL      quién da la misión (UnitGUID("npc"): PNJ u objeto del
--                     mundo, su id) y dónde estás (al mundo, C_Map)
--   QUEST_ACCEPTED    su nivel y sus objetivos (C_QuestLog)
--   QUEST_PROGRESS    los objetos que pide (con su id)
--   QUEST_COMPLETE /  quién la recibe, la experiencia y el dinero
--   QUEST_TURNED_IN
--   LOOT_OPENED       de quién es el botín (GetLootSourceInfo) y qué soltó
--   el blanco y el ratón   PNJ de Forever (id >= 200000) o que no están en
--                     las bases: su nombre y, si está cerca, su lugar
--   comerciante, instructor, banco, maestro de vuelo: su papel
-- Cadenas: si entregas A y el mismo PNJ te ofrece B enseguida, B va después de A.
--
-- 1.4.9:
--   C6  las misiones que las bases traen sin «quién la da» (unas 100): lo que
--       aprendes (quién te la dio, el objeto que la empieza o, si la tomaste
--       sin hablar con nadie, dónde estabas: m.l) llena AD.Mision.
--   C7  al hablar con un PNJ (GOSSIP_SHOW, QUEST_GREETING, comerciante,
--       instructor...) que las bases ponen en otro lado (más allá de su radio
--       + Ap.LEJOS yardas), su lugar de verdad se aprende y AD.Mundo lo suma a
--       los de las bases. Si las bases aciertan, no se guarda nada.
--
-- Reglas: todo valor del juego se pregunta antes con N.Secreto; nada en
-- combate ni dentro de instancias (salvo contar el botín: 1.7.0, Ap.AlBotin); topes (MAX); lo guardado es compacto
-- (AlfaNucleoDB.aprende) y sin nombres de jugadores.
--
-- Lo que llega de la manada (Alfa_Manada/Aprende.lua) entra con
-- Ap.DeLaManada y vale solo cuando dos lobos distintos dicen lo mismo, o si
-- tú ya lo viste (entonces no cambia nada).
--
-- 1.5.5 (lo del juego gana a lo clásico cuando chocan):
--   * AD.Mundo: lo que viste va primero; un PNJ que las bases ponen en un solo lugar y tú
--     encontraste en otro (C7) se queda solo con el tuyo (Forever lo movió).
--   * AD.Fuentes, AD.FuentesDe y AD.Botin: lo que viste caer y las bases no traen se suma; con
--     Ap.BOTIN_SEGURO aperturas o más, tu % manda (Ap.BotinPorObjeto, Ap.FuentesConLoVisto).
--
-- AlfaDatos (DatosPropios.lua) busca en sus bases y luego aquí:
--   AD.DeLoAprendido(tipo, id, campo)   ("pnj"/"objeto_mundo", "nombre") y ("mision", nil)
--   AD.Mision / AD.Mundo / AD.Pnj / AD.ObjetoMundo / AD.Fuentes / AD.Botin:
--     si las bases no lo tienen, lo aprendido, con fuente = "aprendido"
--   AD.ConRol / AD.Siguientes / AD.ObjetivosDeObjeto / AD.ObjetivosDePnj:
--     lo de las bases más lo aprendido
--
-- API (N.Aprende = Ap):
--   Ap.Datos() -> la tabla guardada         Ap.Cuantos() -> { misiones, pnj, objetos, botin }
--   Ap.Mision(qid) -> registro como AD.Mision (fuente = "aprendido") | nil
--   Ap.Lugares(ref) -> { { c, wx, wy, r }, ... }   (ref: PNJ > 0, objeto < 0)
--   Ap.Nombre(ref) -> texto | nil           Ap.Roles(id) -> { rol = true }
--   Ap.AlAprender(fn)   fn(tipo, id, dato): algo nuevo que viste tú ("m", "p", "o")
--   Ap.DeLaManada(tipo, id, dato, de) -> "nuevo" | "visto" | "espera" | nil
--   Ap.Olvidar()        (para el banco y «Olvidar lo aprendido»)
--
-- Formato guardado (v = 1):
--   m[qid] = { d = ref que la da, r = ref que la recibe, n = nivel, x = xp,
--              l = { c, wx, wy } dónde la tomaste sin hablar con nadie (1.4.9, C6),
--              o = dinero (cobre), a = la anterior (cadena), i = objeto que la empieza,
--              ob = { tipo, id, cuantos, ... } (1 matar, 2 juntar, 3 usar; id 0 = no se sabe),
--              f = 1 (lo viste tú) | 2 (lo dijeron dos lobos), t = time() }
--   p[npc] = { { c, wx, wy }, ... (hasta 5, a 30 yd), n = nombre, ro = "vibg" (papeles), f, t }
--   o[obj] = { { c, wx, wy }, ..., f, t }
--   1.5.3 (Subir Desuello, las bestias de Forever), en p[npc] además:
--     ct = tipo de criatura (UnitCreatureType: 1 bestia, 2 dragonante, 7 humanoide...),
--     l1, l2 = el nivel más bajo y más alto que le viste, rk = rango (0 normal, 1 élite,
--     2 élite rara, 3 jefe, 4 rara: los números de las bases), ds = 1 si la desollaste
--     (el botín que abriste justo después de tu hechizo de Desuello era suyo).
--     Ap.Criatura(id), Ap.Info(id) (como AD.Info), Ap.Desollables() (como AD.Desollables),
--     Ap.AlDesollar(fn): fn() cada vez que desuellas algo (Alfa_Recoleccion/Desuello.lua).
--     1.5.4: desollable = solo lo que se desolló (ds = 1, tuyo o de dos lobos). Una bestia
--     que solo viste va aparte, «por confirmar»: Ap.PorConfirmar(), AD.DesollablesPorConfirmar()
--     (con las del paquete, campo 10 = 2), Ap.EsDesollable(id) -> "si" | "quizas" | nil.
--     1.5.5: ds = 0 si no se dejó desollar (el error del juego en FALLOS_NO_DESUELLA cuerpos
--     distintos, o dos lobos; nd = cuántos cuerpos fallaron): Ap.EsDesollable -> "no", sale de la
--     caza (ni desollable ni por confirmar). Lo desollado (ds = 1) siempre manda. Ap.AlError.
--     Un registro viejo sin estos campos sigue sirviendo igual.
--     1.7.2 (25): fa = 1 la vio un personaje de la Alianza, 2 de la Horda, 3 de los dos (a la otra facción no se le
--     ofrece). Y lo que un personaje te OFRECE al hablarle se aprende aunque no la tomes (Ap.AlOferta: quién la da, su
--     nivel; y quién recibe la que ya tienes lista).
--     Ap.IdsMisiones() = las aprendidas que las bases no traen y se sabe dónde empiezan: AD.Ids y AD.Cada las suman,
--     y con eso salen en el mapa y en «Tu ruta» (26).
--     re = 1 si se puede repetir (esas no entran en la lista: saldrían siempre).
--     1.8.1 (punto 9): rw = { objeto, ... } lo que da fijo y ch = { objeto, ... } lo de elegir, solo lo que las bases no
--     dicen (la ventana de la misión y lo que el juego te pone en las bolsas al entregarla). Ap.RecompensasDe(item);
--     AD.FuentesDe y AD.Mision lo suman; la manada lo comparte (Red g, tipo w).
--     En p[npc]: ho = 1 si la puedes pelear. Lo que llama un jugador (tótems, mascotas) ya no se anota.
--   b[ref] = { k = veces que se abrió, [itemID] = veces que salió }
--   1.7.2 (24): bm[ref] = lo que abrió tu hermandad (Alfa_Nucleo/AprendeBotin.lua: Ap.BotinJunto suma los dos)
--   j[clave] = { s = { [firma] = true }, n, t }   lo que dijo la manada, esperando a otro lobo
--   1.7.9 (60): bi[mapa] = { [npc] = veces } las criaturas que abriste dentro de una mazmorra o banda (mapa = el 8.º
--     valor de GetInstanceInfo; si llega en secreto no se anota). AD.EnemigosDeZona("m<mapa>") las suma a su lista:
--     las bases no traen a todos los de Forever. Ap.RefsMazmorra(mapa), Ap.MapasMazmorra(); topes en Ap.MAX_BI.
--   1.5.5 (H2), en p[npc] además: ve = { itemID, ... } lo que le viste vender (MERCHANT_SHOW:
--     GetMerchantItemID) y las bases no dicen; un PNJ de Forever, todo. Sin precios ni textos.
--     Ap.AlComerciante(), Ap.VendeDe(npc), Ap.VendedoresDe(item), Ap.CuantosVende();
--     AD.Vende y AD.VendedoresDe lo suman; la manada lo comparte (Red g, tipo v).
--   1.5.6 (F1), en m[qid] además: zo = { [k] = { { c, wx, wy }, ... } } dónde se cumple el
--     objetivo k (0 = la zona del mapa del juego); lo aprende del registro de misiones (aunque
--     la tomaras antes de Alfa) y del avance de cada objetivo, que también dice su id (el PNJ
--     que cayó, el objeto que recibiste). La manada lo comparte (Red g, tipos q y z).
--     Ap.RevisarRegistro(), Ap.RevisarAvance(), Ap.LugaresObjetivo(qid, k); AD.Mision de una
--     misión aprendida trae lugaresObjetivo = { [k] = { { c, wx, wy, r }, ... } }.
--   1.5.6 (F4): el puente de las mazmorras de Forever con la manada (Red g, tipos j y k):
--     Ap.Compartir(tipo, id, dato) y Ap.AlMazmorra({ Sabe, Guardar }) (Alfa_Mazmorras/Aprender.lua).

local _, N = ...

local type, pairs, ipairs, pcall, rawget, tostring, tonumber, next = type, pairs, ipairs, pcall, rawget, tostring, tonumber, next
local floor, sqrt, min, format, sort = math.floor, math.sqrt, math.min, string.format, table.sort

local Ap = {}
N.Aprende = Ap

Ap.MAX = { m = 3000, p = 3000, o = 1500, b = 1500, puntos = 5, objetosBotin = 40, j = 600 }
Ap.JUNTOS = 30       -- yardas: dos puntos más cerca son el mismo lugar
Ap.CADENA = 90       -- segundos entre entregar A y que el mismo PNJ ofrezca B
Ap.ESPERA_DIAS = 14  -- lo que dijo un solo lobo se olvida a los 14 días
Ap.PNJ_FOREVER = 200000
Ap.LEJOS = 40        -- 1.4.9 (C7): yardas más allá del radio de las bases para corregir un lugar

local function secreto(v) return N.Secreto(v) end
local function leer(v) if secreto(v) then return nil end return v end
local function numero(v) return N.LeerNumero(v) end
local function ahora() return (rawget(_G, "time") and time()) or 0 end
local function reloj() return (rawget(_G, "GetTime") and GetTime()) or 0 end

local function devolver(ok, ...)
	if not ok then return nil end
	return ...
end
local function llamar(nombre, ...)
	local f = rawget(_G, nombre)
	if type(f) ~= "function" then return nil end
	return devolver(pcall(f, ...))
end

local function api(tabla, nombre)
	local t = rawget(_G, tabla)
	local f = type(t) == "table" and t[nombre]
	return type(f) == "function" and f or nil
end

---------------------------------------------------------------------------
-- Lo guardado
---------------------------------------------------------------------------
local db
function Ap.Datos()
	local d = N.Datos("aprende")
	if d ~= db then
		db = d
		d.v = d.v or 1
		for _, k in ipairs({ "m", "p", "o", "b", "j", "bi" }) do
			if type(d[k]) ~= "table" then d[k] = {} end
		end
	end
	return d
end

local cuentas -- cache de Ap.Cuantos
local function contar(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
function Ap.Cuantos()
	if cuentas then return cuentas end
	local d = Ap.Datos()
	cuentas = { misiones = contar(d.m), pnj = contar(d.p), objetos = contar(d.o), botin = contar(d.b) }
	return cuentas
end

-- 1.5.5 (H2): cuántos comerciantes tienen lo que venden anotado (r.ve).
function Ap.CuantosVende()
	local n = 0
	for _, r in pairs(Ap.Datos().p) do
		if type(r) == "table" and type(r.ve) == "table" and r.ve[1] then n = n + 1 end
	end
	return n
end

local oyentes = {}
function Ap.AlAprender(fn) if type(fn) == "function" then oyentes[#oyentes + 1] = fn end end
local function avisar(tipo, id, dato)
	for _, fn in ipairs(oyentes) do pcall(fn, tipo, id, dato) end
end

-- 1.5.3: un lugar nuevo de un PNJ u objeto: AlfaDatos.Lugares lo vuelve a preguntar
-- (antes guardaba «ninguno» toda la sesión para lo que las bases no tienen).
local function olvidarLugar(ref)
	local AD_ = rawget(_G, "AlfaDatos")
	if type(AD_) == "table" and type(AD_.OlvidarLugares) == "function" then pcall(AD_.OlvidarLugares, ref) end
end
Ap.AlAprender(function(tipo, id)
	if tipo == "p" then olvidarLugar(id) elseif tipo == "o" then olvidarLugar(-(tonumber(id) or 0)) end
end)

function Ap.Olvidar()
	local d = N.Datos("aprende")
	for k in pairs(d) do d[k] = nil end
	db, cuentas = nil, nil
	Ap.OlvidarBotin()
	Ap.vendeVersion = (Ap.vendeVersion or 0) + 1 -- 1.5.5 (H2)
	Ap.recompensasVersion = (Ap.recompensasVersion or 0) + 1 -- 1.8.1
	Ap.Datos()
end

---------------------------------------------------------------------------
-- Cuándo se puede aprender
---------------------------------------------------------------------------
local function enCombate()
	if N.SiJuego(rawget(_G, "InCombatLockdown")) then return true end
	return N.SiJuego(rawget(_G, "UnitAffectingCombat"), "player")
end

local function enInstancia()
	if N.EnInstancia and N.EnInstancia() then return true end
	return N.SiJuego(rawget(_G, "IsInInstance"))
end

function Ap.PuedeAprender()
	if enCombate() then return false, "combate" end
	if enInstancia() then return false, "instancia" end
	return true
end

---------------------------------------------------------------------------
-- Lo que da el juego
---------------------------------------------------------------------------
local strsplit = rawget(_G, "strsplit")

-- GUID -> "pnj" | "objeto", id   (nada si es secreto o de un jugador)
function Ap.DeGuid(g)
	if type(g) ~= "string" or secreto(g) then return nil end
	local tipo, id
	if type(strsplit) == "function" then
		local t = { strsplit("-", g) }
		tipo, id = t[1], tonumber(t[6])
	else
		tipo, id = g:match("^(%a+)%-[^-]*%-[^-]*%-[^-]*%-[^-]*%-(%d+)")
		id = tonumber(id)
	end
	if not id or id <= 0 then return nil end
	if tipo == "Creature" or tipo == "Vehicle" then return "pnj", id end
	if tipo == "GameObject" then return "objeto", id end
	return nil
end

Ap.CORCHO = 35591 -- el corcho de pescar: lo lanzas tú, no es de ningún lugar ni «suelta» nada

local function refDeGuid(g)
	local tipo, id = Ap.DeGuid(g)
	if tipo == "pnj" then return id end
	if tipo == "objeto" and id ~= Ap.CORCHO then return -id end
	return nil
end

local function vector(x, y)
	local cv = rawget(_G, "CreateVector2D")
	if type(cv) == "function" then return cv(x, y) end
	return { x = x, y = y, GetXY = function(v) return v.x, v.y end }
end

local function xy(p)
	if type(p) ~= "table" then return nil end
	local x, y
	if type(p.GetXY) == "function" then
		local ok, a, b = pcall(p.GetXY, p)
		if ok then x, y = a, b end
	else
		x, y = p.x, p.y
	end
	x, y = numero(x), numero(y)
	if not (x and y) then return nil end
	return x, y
end

-- Tu lugar en el mundo: c (el continente del servidor), wx, wy (enteros) | nil.
function Ap.MiLugar()
	local C = rawget(_G, "C_Map")
	if type(C) ~= "table" or type(C.GetBestMapForUnit) ~= "function" or type(C.GetWorldPosFromMapPos) ~= "function" then return nil end
	local ok, ui = pcall(C.GetBestMapForUnit, "player")
	ui = ok and numero(ui) or nil
	if not ui then return nil end
	local ok2, pos = pcall(C.GetPlayerMapPosition, ui, "player")
	local x, y = xy(ok2 and pos or nil)
	if not x then return nil end
	local ok3, c, mundo = pcall(C.GetWorldPosFromMapPos, ui, vector(x, y))
	if not ok3 then return nil end
	c = numero(c)
	local wx, wy = xy(mundo)
	if not (c and wx) then return nil end
	return c, floor(wx + 0.5), floor(wy + 0.5)
end

local function nombreDe(unidad)
	local n = llamar("UnitName", unidad)
	n = leer(n)
	if type(n) ~= "string" or n == "" or #n > 60 then return nil end
	return n
end

---------------------------------------------------------------------------
-- Guardar
---------------------------------------------------------------------------
local function tope(tabla, que)
	if cuentas and cuentas[que] then return cuentas[que] end
	return contar(tabla)
end

local function nuevoRegistro(d, k, id, max, que)
	local r = d[k][id]
	if r then return r, false end
	if tope(d[k], que) >= max then return nil end
	r = { f = 1, t = ahora() }
	d[k][id] = r
	if cuentas then cuentas[que] = (cuentas[que] or 0) + 1 end
	return r, true
end

-- Un punto más en el lugar de un PNJ u objeto: true si es un lugar nuevo.
local function anotarPunto(r, c, wx, wy)
	if not (c and wx and wy) then return false end
	for i = 1, #r do
		local p = r[i]
		if p[1] == c and sqrt((p[2] - wx) ^ 2 + (p[3] - wy) ^ 2) <= Ap.JUNTOS then return false end
	end
	if #r >= Ap.MAX.puntos then table.remove(r, 1) end
	r[#r + 1] = { c, wx, wy }
	return true
end

local lugarDeTabla

local function lugarDe(tipo, id, c, wx, wy, nombre, f)
	local d = Ap.Datos()
	local k, que = (tipo == "pnj") and "p" or "o", (tipo == "pnj") and "pnj" or "objetos"
	local r, esNuevo = nuevoRegistro(d, k, id, Ap.MAX[k], que)
	if not r then return false end
	if esNuevo then r.f = f or 1 elseif not f then r.f = 1 end
	local nuevoLugar = anotarPunto(r, c, wx, wy)
	if nombre and tipo == "pnj" then r.n = nombre end
	if nuevoLugar then r.t = ahora() end
	return nuevoLugar or esNuevo, r
end

-- 1.4.9 (C6): { c, wx, wy } guardado -> { c, wx, wy, r, fuente } | nil
lugarDeTabla = function(l)
	if type(l) ~= "table" or not (tonumber(l[1]) and tonumber(l[2]) and tonumber(l[3])) then return nil end
	return { c = l[1], wx = l[2], wy = l[3], r = Ap.JUNTOS, fuente = "aprendido" }
end

-- 1.7.2 (26): el juego no dice desde qué nivel se puede tomar. En las misiones clásicas, lo normal (la mediana) es cinco
-- antes que el suyo: sin esto se le ofrecía a cualquiera. tools/datos.py usa lo mismo (NIVEL_ANTES).
Ap.ANTES_DE_NIVEL = 5
-- 1.7.2 (26): ¿de verdad va después de otra (m.a)? Una de nivel 23 que se tomó tras entregar una de nivel 30 no es su
-- continuación: las dos las da el mismo personaje. Tenerla por cadena la escondía a quien no hubiera hecho la otra.
function Ap.VaDespues(m)
	if type(m) ~= "table" or not m.a then return false end
	local antes = Ap.Datos().m[m.a]
	local na, n = type(antes) == "table" and tonumber(antes.n) or nil, tonumber(m.n)
	if not na then
		local f = Ap.Base and Ap.Base.Mision
		local ok, b = pcall(f or function() end, m.a)
		na = ok and type(b) == "table" and tonumber(b.nivel) or nil
	end
	return not (na and n and na > n)
end

local RAZAS_DE_BANDO = { 1 + 4 + 8 + 64, 2 + 16 + 32 + 128 } -- (la máscara de toda la facción, como en las bases)
function Ap.Mision(qid)
	qid = tonumber(qid)
	local d = Ap.Datos()
	local m = qid and d.m[qid]
	if type(m) ~= "table" then return nil end
	local objetivos = {}
	for i, v in ipairs(type(m.ob) == "table" and m.ob or {}) do objetivos[i] = v end
	-- 1.5.6 (F1): dónde se cumple cada objetivo (k = 0: la zona del mapa del juego).
	local lugaresObjetivo
	if type(m.zo) == "table" then
		for k in pairs(m.zo) do
			local l = Ap.LugaresObjetivo and Ap.LugaresObjetivo(qid, k) or {}
			if #l > 0 then lugaresObjetivo = lugaresObjetivo or {} lugaresObjetivo[k] = l end
		end
	end
	return {
		lugaresObjetivo = lugaresObjetivo,
		id = qid, fuente = "aprendido",
		nivel = m.n, min = m.n and m.n > 0 and math.max(1, m.n - Ap.ANTES_DE_NIVEL) or nil, razas = RAZAS_DE_BANDO[tonumber(m.fa) or 0], clases = nil,
		inicio = m.d and { m.d } or {}, fin = m.r and { m.r } or {},
		conObjeto = m.i and { m.i } or {}, antes = Ap.VaDespues(m) and { m.a } or {}, activaAntes = {},
		exclusiva = nil, objetivos = objetivos, area = nil, oficio = {}, limite = nil, entregaObj = {},
		xp = m.x, dinero = m.o, visto = (m.f or 1) == 1,
		lugarInicio = lugarDeTabla(m.l),
		recompensas = Ap.ConCuantos(m.rw), elegir = Ap.ConCuantos(m.ch), -- (1.8.1)
	}
end
-- 1.8.1: { id, ... } -> { { id, n = 1 }, ... } (la forma de AD.Mision)
function Ap.ConCuantos(l)
	local out = {}
	for i, v in ipairs(type(l) == "table" and l or {}) do out[i] = { id = v, n = 1 } end
	return out
end

function Ap.Lugares(ref)
	ref = tonumber(ref)
	if not ref or ref == 0 then return {} end
	local d = Ap.Datos()
	local r = ref > 0 and d.p[ref] or d.o[-ref]
	local out = {}
	for i = 1, #(type(r) == "table" and r or {}) do
		local p = r[i]
		out[#out + 1] = { c = p[1], wx = p[2], wy = p[3], r = Ap.JUNTOS, fuente = "aprendido" }
	end
	return out
end

function Ap.Nombre(ref)
	ref = tonumber(ref)
	local r = ref and ref > 0 and Ap.Datos().p[ref]
	return type(r) == "table" and r.n or nil
end

local ROLES = { v = "vende", i = "instructor", b = "banquero", g = "vuelo", p = "posadero" }
Ap.ROLES = ROLES
function Ap.Roles(id)
	local r = Ap.Datos().p[tonumber(id) or 0]
	local out = {}
	for l in tostring(type(r) == "table" and r.ro or ""):gmatch("%a") do
		if ROLES[l] then out[ROLES[l]] = true end
	end
	return out
end

---------------------------------------------------------------------------
-- 1.5.3: las criaturas de Forever (tipo, niveles, rango y si se desuellan)
---------------------------------------------------------------------------
Ap.CLASIF = { normal = 0, trivial = 0, minus = 0, elite = 1, rareelite = 2, worldboss = 3, rare = 4 }

-- info: { ct, nivel (o l1, l2), rk, ds } -> cambió (bool), registro | false
function Ap.AnotarCriatura(id, info, f)
	id = tonumber(id)
	if not id or id <= 0 or type(info) ~= "table" then return false end
	local r, esNuevo = nuevoRegistro(Ap.Datos(), "p", id, Ap.MAX.p, "pnj")
	if not r then return false end
	if esNuevo then r.f = f or 1 end
	local cambio = esNuevo
	local ct = tonumber(info.ct)
	if ct and ct >= 1 and ct <= 15 and ct == floor(ct) and r.ct ~= ct and not (f == 2 and r.ct) then r.ct, cambio = ct, true end
	local niveles = { tonumber(info.nivel) or false, tonumber(info.l1) or false, tonumber(info.l2) or false }
	for i = 1, 3 do
		local n = niveles[i]
		if n and n >= 1 and n <= 100 and n == floor(n) then
			if not r.l1 or n < r.l1 then r.l1, cambio = n, true end
			if not r.l2 or n > r.l2 then r.l2, cambio = n, true end
		end
	end
	local rk = tonumber(info.rk)
	if rk and rk >= 0 and rk <= 4 and rk == floor(rk) and r.rk ~= rk and not (f == 2 and r.rk) then r.rk, cambio = rk, true end
	if tonumber(info.ds) == 1 and r.ds ~= 1 then r.ds, cambio = 1, true end
	-- 1.5.5: «no se deja desollar» (ds = 0) solo si nadie la ha desollado: lo desollado manda.
	if tonumber(info.ds) == 0 and r.ds == nil then r.ds, cambio = 0, true end
	if cambio then r.t = ahora() end
	return cambio, r
end

-- -> { ct, l1, l2, rk, ds } (lo que se sabe; para la manada) | nil
function Ap.Criatura(id)
	local r = Ap.Datos().p[tonumber(id) or 0]
	if type(r) ~= "table" or not (r.ct or r.l1 or r.ds) then return nil end
	return { ct = r.ct, l1 = r.l1, l2 = r.l2, rk = r.rk, ds = r.ds }
end

-- ¿Se desuella? 1.5.4: solo lo que de verdad se desolló (tú, o dos lobos de la
-- manada). Una bestia que solo viste queda «por confirmar»: en el clásico casi
-- todas se desuellan, pero Forever puede tener las suyas que no.
-- -> "si" | "quizas" | "no" (1.5.5) | nil
-- 1.5.5: ds = 0 (alguien la intentó desollar y el juego dijo que no se deja) -> "no".
local function desollable(r)
	if r.ds == 1 then return "si" end
	if r.ds == 0 then return "no" end
	if r.ct == 1 then return "quizas" end
	return nil
end
Ap.EsDesollable = function(id)
	local r = Ap.Datos().p[tonumber(id) or 0]
	return type(r) == "table" and desollable(r) or nil
end

-- Como AlfaDatos.Info (DatosPropios.lua), para lo que las bases no traen.
-- (1.5.4: desollable solo si se desolló; una bestia vista, porConfirmar = true)
function Ap.Info(npc)
	npc = tonumber(npc)
	local r = npc and Ap.Datos().p[npc]
	if type(r) ~= "table" or not (r.ct or r.l1 or r.ds) then return nil end
	local d = desollable(r)
	return { id = npc, rango = r.rk or 0, nivelMin = r.l1 or 0, nivelMax = r.l2 or r.l1 or 0, banderas = 0, reaparece = 0, es = {},
		tipoCriatura = r.ct, desollable = d == "si", desollableSeguro = d == "si", porConfirmar = d == "quizas",
		noSeDesuella = d == "no", fuente = "aprendido" }
end

local function lista(cual)
	local out = {}
	for id, r in pairs(Ap.Datos().p) do
		if type(id) == "number" and type(r) == "table" and r.l1 and desollable(r) == cual then
			out[#out + 1] = { id = id, nivelMin = r.l1, nivelMax = r.l2 or r.l1, tipo = r.ct, rango = r.rk or 0, aprendido = true,
				seguro = cual == "si", porConfirmar = cual == "quizas" or nil }
		end
	end
	sort(out, function(a, b) return a.id < b.id end)
	return out
end

-- Como AlfaDatos.Desollables: las que aprendiste y de verdad se desollaron.
-- -> { { id, nivelMin, nivelMax, tipo, rango, aprendido, seguro } }
function Ap.Desollables() return lista("si") end

-- 1.5.4: las bestias que viste y nadie ha desollado todavía (porConfirmar = true).
function Ap.PorConfirmar() return lista("quizas") end

-- Lo que el juego dice de una criatura que ves (nada si es secreto).
local function criaturaDe(unidad)
	local _, ct = llamar("UnitCreatureType", unidad)
	local cl = leer(llamar("UnitClassification", unidad))
	return { ct = numero(ct), nivel = numero((llamar("UnitLevel", unidad))), rk = type(cl) == "string" and Ap.CLASIF[cl] or nil }
end
Ap.CriaturaDe = criaturaDe

-- Tu hechizo de Desuello (todos sus rangos; otro con el mismo nombre en tu idioma también).
Ap.HECHIZOS_DESUELLO = { [8613] = true, [8617] = true, [8618] = true, [10768] = true }
local nombreDesuello
function Ap.EsDesuello(spell)
	spell = numero(spell)
	if not spell then return false end
	local v = Ap.HECHIZOS_DESUELLO[spell]
	if v ~= nil then return v end
	local f = api("C_Spell", "GetSpellName")
	if not f then return false end
	if nombreDesuello == nil then
		local ok, n = pcall(f, 8613)
		n = ok and leer(n) or nil
		nombreDesuello = type(n) == "string" and n ~= "" and n or false
	end
	local ok, n = pcall(f, spell)
	n = ok and leer(n) or nil
	v = nombreDesuello and n == nombreDesuello or false
	Ap.HECHIZOS_DESUELLO[spell] = v
	return v
end

Ap.VENTANA_DESUELLO = 3 -- s entre terminar el hechizo y abrir el botín
local desollado = -100
local alDesollar = {}
function Ap.AlDesollar(fn) if type(fn) == "function" then alDesollar[#alDesollar + 1] = fn end end
-- UNIT_SPELLCAST_SUCCEEDED del jugador.
function Ap.AlLanzar(_, unidad, _, spell)
	if secreto(unidad) or unidad ~= "player" or not Ap.EsDesuello(spell) then return end
	desollado = reloj()
	for _, fn in ipairs(alDesollar) do pcall(fn) end
end

-- 1.5.5: «no se deja desollar». Cuando intentas Desuello sobre un cuerpo que no se
-- desuella, el juego lo dice con su propio error (SPELL_FAILED_TARGET_UNSKINNABLE, en
-- UI_ERROR_MESSAGE): ese cuerpo (tu blanco o el del ratón, muerto) cuenta como un fallo.
-- Con Ap.FALLOS_NO_DESUELLA cuerpos distintos (y nadie la ha desollado), la criatura
-- queda ds = 0 y sale de la caza. «Tu habilidad es muy baja» (SPELL_FAILED_LOW_CASTLEVEL)
-- es otra cosa: esa sí se desuella. Un cuerpo que tú ya desollaste da el mismo error
-- (ya no tiene piel): no cuenta. Nada de globos (tooltips).
Ap.FALLOS_NO_DESUELLA = 2
Ap.ERROR_NO_DESUELLA = "SPELL_FAILED_TARGET_UNSKINNABLE"
local pelados, nPelados = {}, 0   -- GUID -> true: cuerpos que desollaste (esta sesión)
local fallados, nFallados = {}, 0 -- GUID -> true: cuerpos que no se dejaron (una vez cada uno)
function Ap.Pelado(g)
	if type(g) ~= "string" or secreto(g) then return end
	if nPelados > 300 then pelados, nPelados = {}, 0 end
	if not pelados[g] then pelados[g], nPelados = true, nPelados + 1 end
end

local function esNoSeDesuella(tipo, mensaje)
	local global = rawget(_G, Ap.ERROR_NO_DESUELLA)
	mensaje = leer(mensaje)
	if type(global) == "string" and global ~= "" and mensaje == global then return true end
	local nombre = leer((llamar("GetGameMessageInfo", numero(tipo))))
	return nombre == Ap.ERROR_NO_DESUELLA
end

-- El cuerpo sobre el que lo intentaste: tu blanco o el del ratón, muerto y criatura.
local function cuerpo()
	for _, u in ipairs({ "target", "mouseover" }) do
		local g = llamar("UnitGUID", u)
		if type(g) == "string" and not secreto(g) and N.SiJuego(rawget(_G, "UnitIsDead"), u) then
			local tipo, id = Ap.DeGuid(g)
			if tipo == "pnj" then return g, id end
		end
	end
	return nil
end

-- UI_ERROR_MESSAGE(tipo, mensaje). -> "fallo" | "no" (ya quedó marcada) | nil
function Ap.AlError(_, tipo, mensaje)
	if not Ap.PuedeAprender() or not esNoSeDesuella(tipo, mensaje) then return nil end
	local g, id = cuerpo()
	if not g or pelados[g] or fallados[g] then return nil end
	-- (como lo desollado: solo lo de Forever o lo que las bases no tienen)
	if id < Ap.PNJ_FOREVER and Ap.EnLasBases(id) then return nil end
	local r0 = Ap.Datos().p[id]
	if type(r0) == "table" and r0.ds == 1 then return nil end
	-- (el paquete ya dice que alguien la desolló: lo desollado manda)
	local AD_ = rawget(_G, "AlfaDatos")
	if AD_ and AD_.Listo and AD_.Listo() and AD_.Info then
		local ok, inf = pcall(AD_.Info, id)
		if ok and type(inf) == "table" and inf.desollable then return nil end
	end
	if nFallados > 300 then fallados, nFallados = {}, 0 end
	fallados[g], nFallados = true, nFallados + 1
	local r = nuevoRegistro(Ap.Datos(), "p", id, Ap.MAX.p, "pnj")
	if not r then return nil end
	r.f = r.f or 1
	r.nd = math.min(Ap.FALLOS_NO_DESUELLA, (tonumber(r.nd) or 0) + 1)
	if r.nd < Ap.FALLOS_NO_DESUELLA then return "fallo" end
	if Ap.AnotarCriatura(id, { ds = 0 }) then avisar("c", id, Ap.Criatura(id)) end
	return "no"
end

---------------------------------------------------------------------------
-- Las misiones
---------------------------------------------------------------------------
local ultimaEntrega -- { qid, ref, t }: para las cadenas
local porEntregar   -- { qid, ref }: QUEST_COMPLETE, esperando QUEST_TURNED_IN

-- -> registro, esNuevo, qid | nil
local function misionNueva(qid)
	qid = numero(qid)
	if not qid or qid <= 0 or qid > 1000000 then return nil end
	local m, esNuevo = nuevoRegistro(Ap.Datos(), "m", qid, Ap.MAX.m, "misiones")
	return m, esNuevo, qid
end

local function npc()
	return refDeGuid(llamar("UnitGUID", "npc"))
end

-- 1.7.2 (25): de qué bando es quien la vio (1 Alianza, 2 Horda, 3 los dos). -> cambió (bool)
local function anotarBando(m)
	local f = leer(llamar("UnitFactionGroup", "player"))
	local b = (f == "Alliance" and 1) or (f == "Horde" and 2) or nil
	local va = tonumber(m.fa) or 0
	if not b or va == b or va == 3 then return false end
	m.fa = va == 0 and b or 3
	return true
end
Ap.AnotarBando = anotarBando

function Ap.AlDetalle(_, itemInicio)
	Ap.CerrarRegalo() -- (1.8.1: otra misión de por medio: lo que llegue ya no es de la que entregaste)
	if not Ap.PuedeAprender() then return end
	local m, esNuevo, qid = misionNueva(llamar("GetQuestID"))
	if not m then return end
	local ref = npc()
	local cambio = esNuevo
	anotarBando(m)
	if ref and m.d ~= ref then m.d, cambio = ref, true end
	local item = numero(itemInicio)
	if not ref and item and item > 0 and m.i ~= item then m.i, cambio = item, true end
	if ref then
		local c, wx, wy = Ap.MiLugar()
		local tipo = ref > 0 and "pnj" or "objeto"
		local nuevo = lugarDe(tipo, ref > 0 and ref or -ref, c, wx, wy, ref > 0 and nombreDe("npc") or nil)
		if nuevo then avisar(ref > 0 and "p" or "o", ref > 0 and ref or -ref, { c = c, wx = wx, wy = wy }) end
	end
	-- La cadena: el mismo PNJ que acaba de recibir A ofrece B.
	local u = ultimaEntrega
	if ref and u and u.ref == ref and u.qid ~= qid and reloj() - u.t <= Ap.CADENA and not m.a then
		m.a, cambio = u.qid, true
	end
	m.f = 1
	if Ap.AprenderRecompensas(qid, m) then cambio = true end -- (1.8.1)
	if cambio then m.t = ahora() avisar("m", qid, m) end
end

---------------------------------------------------------------------------
-- 1.8.1 (datos, punto 9): lo que da cada misión, del juego
-- La ventana de una misión enseña lo que da: al ofrecértela (QUEST_DETAIL) y al entregarla (QUEST_COMPLETE), lo fijo
-- (GetNumQuestRewards, GetQuestItemLink("reward", i)) y lo de elegir (GetNumQuestChoices, "choice"). Y al entregarla, lo
-- que el juego te pone en las bolsas en ese momento (LOOT_ITEM_PUSHED_SELF en Ap.REGALO_SEGUNDOS, sin otra misión de
-- por medio): lo que la ventana no enseñaba (el saco de dormir). Solo números, y solo lo que las bases no dicen de esa
-- misión. En m[qid]: rw = { objeto, ... } (fijo), ch = { objeto, ... } (a elegir), hasta Ap.MAX_RECOMPENSAS cada uno.
--   Ap.AprenderRecompensas(qid, m?) -> aprendió algo (bool)   (lo llaman AlDetalle y AlCompletar)
--   Ap.RecompensasDe(item) -> { mision = { qid... }, elegir = { qid... } }   (solo leer)
--   Ap.ObjetosDeMisiones() -> { [item] = true }   lo que alguna misión aprendida da
--   Ap.recompensasVersion   sube con cada recompensa aprendida (memoria de AlfaRuta.CadenaDeObjeto)
-- AD.FuentesDe(item) ya las trae (mision, elegir y aprendidas = { [qid] = true }); la manada las comparte (Red g, w).
---------------------------------------------------------------------------
Ap.MAX_RECOMPENSAS = 10
Ap.REGALO_SEGUNDOS = 3
Ap.recompensasVersion = 0
local trasEntregar -- { qid, t }: lo que el juego te pone en las bolsas justo al entregarla

-- Los objetos de la ventana de la misión: tipo "reward" | "choice". -> { id, ... }
local function idsDeLaVentana(tipo, cuantos)
	local out = {}
	local n = numero(llamar(cuantos))
	for i = 1, min(n or 0, Ap.MAX_RECOMPENSAS) do
		local id = N.IdDeEnlace and N.IdDeEnlace(leer(llamar("GetQuestItemLink", tipo, i)))
		if not id then id = numero((select(6, llamar("GetQuestItemInfo", tipo, i)))) end
		if id and id > 0 and id < 100000000 then out[#out + 1] = id end
	end
	return out
end

-- Lo que las bases ya dicen que da (fijo o a elegir). nil: sin el paquete no se sabe.
local function enLasBases(qid)
	local AD_ = rawget(_G, "AlfaDatos")
	local f = Ap.Base and Ap.Base.Mision
	if not (f and AD_ and AD_.Listo and AD_.Listo()) then return nil end
	local ok, r = pcall(f, qid)
	local ya = {}
	if ok and type(r) == "table" then
		for _, x in ipairs(r.recompensas or {}) do ya[x.id] = true end
		for _, x in ipairs(r.elegir or {}) do ya[x.id] = true end
	end
	return ya
end

local function esta(l, v)
	for _, x in ipairs(type(l) == "table" and l or {}) do if x == v then return true end end
	return false
end
-- Lo nuevo de `ids` (ni en las bases, ni en lo que ya sabías de esa misión).
local function nuevos(m, ids, ya)
	local out = {}
	for _, id in ipairs(ids) do
		if not (ya and ya[id]) and not (m and (esta(m.rw, id) or esta(m.ch, id))) and not esta(out, id) then out[#out + 1] = id end
	end
	return out
end
local function sumar(m, campo, ids)
	if #ids == 0 then return false end
	local l = type(m[campo]) == "table" and m[campo] or {}
	local cambio = false
	for _, id in ipairs(ids) do
		if #l < Ap.MAX_RECOMPENSAS then l[#l + 1] = id cambio = true end
	end
	if cambio then m[campo] = l end
	return cambio
end
local function recompensaNueva(qid, m)
	Ap.recompensasVersion = Ap.recompensasVersion + 1
	if Ap.OlvidarIndices then Ap.OlvidarIndices() end
	avisar("w", qid, { rw = m.rw, ch = m.ch })
end

function Ap.AprenderRecompensas(qid, m)
	qid = numero(qid)
	if not qid then return false end
	local fijos, elegir = idsDeLaVentana("reward", "GetNumQuestRewards"), idsDeLaVentana("choice", "GetNumQuestChoices")
	if #fijos == 0 and #elegir == 0 then return false end
	m = m or Ap.Datos().m[qid]
	local ya = enLasBases(qid)
	fijos, elegir = nuevos(m, fijos, ya), nuevos(m, elegir, ya)
	if #fijos == 0 and #elegir == 0 then return false end
	if not m then
		m = misionNueva(qid)
		if not m then return false end
		m.f = 1
	end
	local a, b = sumar(m, "rw", fijos), sumar(m, "ch", elegir)
	if not (a or b) then return false end
	m.t = ahora()
	recompensaNueva(qid, m)
	return true
end

-- Lo que el juego te pone en las bolsas («Recibes objeto: X», no «Recibes botín»).
local patronesRegalo
local function regaloPropio(texto)
	if not patronesRegalo then
		patronesRegalo = {}
		for _, g in ipairs({ "LOOT_ITEM_PUSHED_SELF", "LOOT_ITEM_PUSHED_SELF_MULTIPLE" }) do
			local fmt = rawget(_G, g)
			if type(fmt) == "string" and fmt ~= "" then
				local s = fmt:gsub("%%%d*%$?s", "\1"):gsub("%%%d*%$?d", "\2")
				s = s:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1"):gsub("\1", "(.+)"):gsub("\2", "(%%d+)")
				patronesRegalo[#patronesRegalo + 1] = "^" .. s
			end
		end
	end
	for _, p in ipairs(patronesRegalo) do if texto:find(p) then return true end end
	return false
end

-- -> aprendió algo (bool)
function Ap.AlRegalo(texto)
	local t = trasEntregar
	if not t or secreto(texto) or type(texto) ~= "string" then return false end
	if reloj() - t.t > Ap.REGALO_SEGUNDOS then trasEntregar = nil return false end
	if not (Ap.PuedeAprender() and regaloPropio(texto)) then return false end
	local id = N.IdDeEnlace and N.IdDeEnlace(texto)
	if not id or id <= 0 then return false end
	local m = Ap.Datos().m[t.qid]
	local ids = nuevos(m, { id }, enLasBases(t.qid))
	if #ids == 0 then return false end
	if not m then
		m = misionNueva(t.qid)
		if not m then return false end
		m.f = 1
	end
	if not sumar(m, "rw", ids) then return false end
	m.t = ahora()
	recompensaNueva(t.qid, m)
	return true
end
function Ap.CerrarRegalo() trasEntregar = nil end

function Ap.RecompensasDe(item)
	local i = Ap.Indices()
	item = tonumber(item) or 0
	return { mision = i.dan[item] or {}, elegir = i.elegir[item] or {} }
end
function Ap.ObjetosDeMisiones()
	local i = Ap.Indices()
	local out = {}
	for item in pairs(i.dan) do out[item] = true end
	for item in pairs(i.elegir) do out[item] = true end
	return out
end

local function objetivos(qid)
	local f = api("C_QuestLog", "GetQuestObjectives")
	if not f then return nil end
	local ok, lista = pcall(f, qid)
	if not ok or type(lista) ~= "table" or secreto(lista) then return nil end
	local TIPOS = { monster = 1, item = 2, object = 3 }
	local out = {}
	for _, o in ipairs(lista) do
		if type(o) == "table" then
			local t = TIPOS[leer(o.type)]
			local cuantos = numero(o.numRequired)
			if t and cuantos and cuantos > 0 and cuantos < 1000 then
				out[#out + 1] = t
				out[#out + 1] = 0
				out[#out + 1] = cuantos
			end
		end
	end
	return #out > 0 and out or nil
end

local function nivelDe(qid)
	local idx = api("C_QuestLog", "GetLogIndexForQuestID")
	local info = api("C_QuestLog", "GetInfo")
	if idx and info then
		local ok, i = pcall(idx, qid)
		i = ok and numero(i) or nil
		if i then
			local ok2, t = pcall(info, i)
			if ok2 and type(t) == "table" and not secreto(t) then
				local n = numero(t.level)
				if n and n > 0 and n <= 100 then return n end
			end
		end
	end
	return nil
end

-- 1.7.2 (26): lo que un personaje te ofrece al hablarle (la charla o el saludo con varias misiones). De las que las
-- bases no traen se apunta quién la da, dónde y su nivel, aunque no la tomes; y de la que ya llevas lista, quién la
-- recibe. Antes solo se aprendía la que abrías.
local function oferta(qid, nivel, recibe, repetible)
	qid = numero(qid)
	if not qid or Ap.MisionEnLasBases(qid) then return false end
	local ref = npc()
	if not ref then return false end
	local m, esNuevo
	m, esNuevo, qid = misionNueva(qid)
	if not m then return false end
	local cambio = esNuevo
	if anotarBando(m) then cambio = true end
	if recibe then
		if m.r ~= ref then m.r, cambio = ref, true end
	else
		if m.d ~= ref then m.d, cambio = ref, true end
		nivel = numero(nivel)
		if nivel and nivel > 0 and nivel <= 100 and not m.n then m.n, cambio = nivel, true end
		if N.Si(repetible) then m.re = 1 end
	end
	m.f = 1
	local c, wx, wy = Ap.MiLugar()
	local nuevo = lugarDe(ref > 0 and "pnj" or "objeto", ref > 0 and ref or -ref, c, wx, wy, ref > 0 and nombreDe("npc") or nil)
	if nuevo then avisar(ref > 0 and "p" or "o", ref > 0 and ref or -ref, { c = c, wx = wx, wy = wy }) end
	if cambio then m.t = ahora() avisar("m", qid, m) end
	return cambio
end
function Ap.AlOferta(saludo)
	-- (con una lista delante eliges tú: lo que tomes ahora no es «la que sigue» de la que entregaste)
	ultimaEntrega = nil
	if not Ap.PuedeAprender() then return 0 end
	local n = 0
	if saludo then
		for i = 1, min(numero(llamar("GetNumAvailableQuests")) or 0, 20) do
			local r = { llamar("GetAvailableQuestInfo", i) } -- (esTrivial, frecuencia, esRepetible, esLegendaria, misión)
			if oferta(r[5], llamar("GetAvailableLevel", i), false, r[3]) then n = n + 1 end
		end
		return n
	end
	for _, que in ipairs({ "GetAvailableQuests", "GetActiveQuests" }) do
		local f = api("C_GossipInfo", que)
		local ok, lista = pcall(f or function() end)
		if ok and type(lista) == "table" and not secreto(lista) then
			for i = 1, min(#lista, 20) do
				local e = lista[i]
				if type(e) == "table" and not secreto(e) then
					local activa = que == "GetActiveQuests"
					if not activa or N.Si(e.isComplete) then
						if oferta(e.questID, e.questLevel, activa, e.repeatable) then n = n + 1 end
					end
				end
			end
		end
	end
	return n
end

-- Las aprendidas que las bases no traen y se sabe dónde empiezan (para AD.Ids y AD.Cada). -> { qid, ... } en orden
local idsMision
function Ap.IdsMisiones()
	if idsMision then return idsMision end
	local l = {}
	local deBases = Ap.Base and Ap.Base.Mision
	for qid, m in pairs(Ap.Datos().m) do
		if type(qid) == "number" and type(m) == "table" and (m.d or m.l) and m.re ~= 1 and not (deBases and deBases(qid)) then
			local lugar = m.l and true or (m.d and #Ap.Lugares(m.d) > 0)
			if lugar then l[#l + 1] = qid end
		end
	end
	sort(l)
	-- (sin las bases cargadas no se sabe cuáles no traen: esa lista no se guarda)
	local AD_ = rawget(_G, "AlfaDatos")
	if AD_ and AD_.Listo and AD_.Listo() then idsMision = l end
	return l
end
function Ap.OlvidarIdsMisiones() idsMision = nil end

-- QUEST_ACCEPTED(questID) en Forever; (índice, questID) en los clientes viejos.
function Ap.AlAceptar(_, a, b)
	Ap.CerrarRegalo() -- (1.8.1)
	if not Ap.PuedeAprender() then return end
	local m, esNuevo, qid = misionNueva(numero(b) or numero(a))
	if not m then return end
	local cambio = esNuevo
	anotarBando(m)
	local n = nivelDe(qid)
	if n and m.n ~= n then m.n, cambio = n, true end
	local ob = objetivos(qid)
	if ob and not m.ob then m.ob, cambio = ob, true end
	-- 1.4.9 (C6): tomada sin hablar con nadie (la diste por compartida, por
	-- entrar a un lugar o por un objeto) y sin «quién la da» en las bases ni en
	-- lo aprendido: se guarda dónde estabas.
	if not m.d and not m.i and not m.l and not Ap.ConQuienDa(qid) then
		local c, wx, wy = Ap.MiLugar()
		if c then m.l, cambio = { c, wx, wy }, true end
	end
	if cambio then m.t = ahora() avisar("m", qid, m) end
end

-- 1.4.9 (C6): ¿las bases ya dicen quién la da (o con qué objeto empieza)?
-- Sin el paquete cargado no se sabe: se responde que sí (nada se guarda de más).
function Ap.ConQuienDa(qid)
	local AD_ = rawget(_G, "AlfaDatos")
	if not (AD_ and AD_.Listo and AD_.Listo()) then return true end
	local f = (Ap.Base and Ap.Base.Mision) or AD_.Mision
	local ok, r = pcall(f, qid)
	if not ok or type(r) ~= "table" then return false end
	return (#(r.inicio or {}) > 0) or (#(r.conObjeto or {}) > 0)
end

-- QUEST_PROGRESS: los objetos que pide, con su id (van en los objetivos de juntar).
function Ap.AlProgreso()
	if not Ap.PuedeAprender() then return end
	local qid = numero(llamar("GetQuestID"))
	local m = qid and Ap.Datos().m[qid]
	if type(m) ~= "table" then return end
	local n = numero(llamar("GetNumQuestItems")) or 0
	local items = {}
	for i = 1, math.min(n, 6) do
		local link = leer(llamar("GetQuestItemLink", "required", i))
		local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
		local _, _, cuantos = llamar("GetQuestItemInfo", "required", i)
		cuantos = numero(cuantos)
		if id and cuantos and cuantos > 0 then items[#items + 1] = { id, cuantos } end
	end
	if #items == 0 then return end
	local ob = type(m.ob) == "table" and m.ob or {}
	local nuevo, j = {}, 1
	local cambio = false
	for i = 1, #ob - 2, 3 do
		if ob[i] == 2 and items[j] then
			nuevo[#nuevo + 1], nuevo[#nuevo + 2], nuevo[#nuevo + 3] = 2, items[j][1], items[j][2]
			if ob[i + 1] ~= items[j][1] then cambio = true end
			j = j + 1
		else
			nuevo[#nuevo + 1], nuevo[#nuevo + 2], nuevo[#nuevo + 3] = ob[i], ob[i + 1], ob[i + 2]
		end
	end
	for k = j, #items do
		nuevo[#nuevo + 1], nuevo[#nuevo + 2], nuevo[#nuevo + 3] = 2, items[k][1], items[k][2]
		cambio = true
	end
	if cambio then m.ob, m.t = nuevo, ahora() avisar("m", qid, m) end
end

function Ap.AlCompletar()
	if not Ap.PuedeAprender() then porEntregar = nil return end
	local qid = numero(llamar("GetQuestID"))
	if not qid then return end
	local ref = npc()
	porEntregar = { qid = qid, ref = ref, x = numero(llamar("GetRewardXP")), o = numero(llamar("GetRewardMoney")) }
	Ap.AprenderRecompensas(qid) -- (1.8.1)
end

function Ap.AlEntregar(_, qid, xp, dinero)
	qid = numero(qid)
	local p = porEntregar
	porEntregar = nil
	trasEntregar = nil
	if not qid or not Ap.PuedeAprender() then return end
	trasEntregar = { qid = qid, t = reloj() } -- (1.8.1: lo que el juego te pone en las bolsas ahora es de ella)
	local ref = p and p.qid == qid and p.ref or nil
	if ref then ultimaEntrega = { qid = qid, ref = ref, t = reloj() } end
	-- Sin saber quién la recibe (no hubo QUEST_COMPLETE), solo se completa
	-- una misión que ya se conocía: nada nuevo por cada entrega suelta.
	if not ref and not Ap.Datos().m[qid] then return end
	local m, esNuevo = misionNueva(qid)
	if not m then return end
	m.f = 1
	local cambio = esNuevo
	if ref and m.r ~= ref then m.r, cambio = ref, true end
	xp = numero(xp) or (p and p.qid == qid and p.x) or nil
	dinero = numero(dinero) or (p and p.qid == qid and p.o) or nil
	-- Al nivel máximo el juego da 0 de experiencia: eso no es lo que da la misión.
	if xp and xp > 0 and xp < 1000000 and m.x ~= xp then m.x, cambio = xp, true end
	if dinero and dinero >= 0 and dinero < 100000000 and m.o ~= dinero then m.o, cambio = dinero, true end
	if ref and ref > 0 then
		local c, wx, wy = Ap.MiLugar()
		local nuevo = lugarDe("pnj", ref, c, wx, wy, nil)
		if nuevo then avisar("p", ref, { c = c, wx = wx, wy = wy }) end
	end
	m.f = 1
	if cambio then m.t = ahora() avisar("m", qid, m) end
end

---------------------------------------------------------------------------
-- 1.5.6 (F1): lo que se aprende del registro de misiones. Antes solo al hablar,
-- tomar o entregar: una misión de Forever que ya llevabas al instalar (o que
-- tomaste sin Alfa) no dejaba ni su nivel. Ahora, fuera de combate y en partes,
-- por cada misión del registro que las bases no traen (las de Forever):
--   * al entrar y con cada cambio del registro: su nivel (C_QuestLog.GetInfo),
--     sus objetivos (tipo y cuántos, GetQuestObjectives) y la zona donde el mapa
--     del juego pone sus objetivos (C_QuestLog.GetQuestsOnMap del mapa donde
--     estás, mientras no está lista: zo[0]);
--   * al avanzar un objetivo: qué fue (el PNJ que cayó, PARTY_KILL; el objeto
--     que recibiste, CHAT_MSG_LOOT) y dónde estabas (zo[k]). El id se da por
--     bueno cuando Ap.VOTOS avances dicen lo mismo (uno, si el objetivo pide uno).
-- Solo números: ni títulos ni los textos de los objetivos. Un id que ya sabías
-- no cambia (lo tuyo manda). Guardado en m[qid] además:
--   zo = { [k] = { { c, wx, wy }, ... } }   k = el objetivo (0 = la zona del mapa del juego)
--   Ap.RevisarRegistro() -> cuántas misiones mira   Ap.RevisarAvance()
--   Ap.LugaresObjetivo(qid, k) -> { { c, wx, wy, r, fuente }, ... }   Ap.Seguidas() -> { [qid] = ... }
---------------------------------------------------------------------------
Ap.MISION_FOREVER = 30000
Ap.VOTOS = 2
Ap.POR_PASO = 3      -- misiones por cuadro al revisar el registro
Ap.MAX_RECIENTES = 40
Ap.MAX_OBJETIVOS = 8

local seguidas = {}  -- qid -> { t = GetTime de la última mirada, [k] = { tipo, n } }
local nSeguidas = 0
local recientes = {} -- { tipo = 1 | 2, id, n, t, c, wx, wy } lo que cayó o recibiste (en memoria)
local votos = {}     -- "qid:k" -> { [id] = n }
function Ap.Seguidas() return seguidas end

local TIPOS_OBJETIVO = { monster = 1, item = 2, object = 3 }

-- ¿Las bases traen la misión? Sin el paquete cargado, las de Forever no (por su número).
function Ap.MisionEnLasBases(qid)
	qid = tonumber(qid)
	if not qid then return true end
	local AD_ = rawget(_G, "AlfaDatos")
	if AD_ and AD_.Listo and AD_.Listo() then
		local f = (Ap.Base and Ap.Base.Mision) or AD_.Mision
		local ok, r = pcall(f, qid)
		if not (ok and type(r) == "table" and r.fuente ~= "aprendido") then return false end
		-- (1.7.2: una de Forever que vino en el paquete sin saber qué hay que matar o juntar se sigue aprendiendo)
		return qid < Ap.MISION_FOREVER or not Ap.SinSaber(r.objetivos)
	end
	return qid < Ap.MISION_FOREVER
end
-- ¿algún objetivo sin su PNJ u objeto? (id 0: Forever no lo dice)
function Ap.SinSaber(ob)
	for i = 2, #(ob or {}), 3 do if ob[i] == 0 then return true end end
	return false
end

-- Los objetivos del juego -> { { tipo, n, cuantos }, ... } | nil
local function objetivosDelJuego(qid)
	local f = api("C_QuestLog", "GetQuestObjectives")
	if not f then return nil end
	local ok, lista = pcall(f, qid)
	if not ok or type(lista) ~= "table" or secreto(lista) then return nil end
	local out = {}
	for i, o in ipairs(lista) do
		if i > Ap.MAX_OBJETIVOS then break end
		if type(o) == "table" then
			out[i] = { tipo = TIPOS_OBJETIVO[leer(o.type)] or 0, n = numero(o.numFulfilled) or 0, cuantos = numero(o.numRequired) or 0 }
		end
	end
	return out
end

-- Tu misión del registro: { qid, nivel } de cada una (sin las cabeceras).
local function registro()
	local nf, info = api("C_QuestLog", "GetNumQuestLogEntries"), api("C_QuestLog", "GetInfo")
	if not (nf and info) then return {} end
	local ok, n = pcall(nf)
	n = ok and numero(n) or 0
	local out = {}
	for i = 1, math.min(n, 60) do
		local ok2, t = pcall(info, i)
		if ok2 and type(t) == "table" and not secreto(t) and not N.Si(t.isHeader) then
			local q = numero(t.questID)
			if q and q > 0 and q <= 1000000 then out[#out + 1] = { qid = q, nivel = numero(t.level) } end
		end
	end
	return out
end

local function lugarObjetivo(m, k, c, wx, wy)
	if not (c and wx and wy) then return false end
	if type(m.zo) ~= "table" then m.zo = {} end
	local l = m.zo[k]
	if type(l) ~= "table" then l = {} m.zo[k] = l end
	return anotarPunto(l, c, wx, wy)
end

-- La zona donde el mapa del juego pone tus misiones de aquí (sin terminar) -> { [qid] = { c, wx, wy } }
local function zonasDelMapa()
	local C = rawget(_G, "C_Map")
	local f = api("C_QuestLog", "GetQuestsOnMap")
	if not (f and type(C) == "table" and type(C.GetBestMapForUnit) == "function" and type(C.GetWorldPosFromMapPos) == "function") then return {} end
	local ok, ui = pcall(C.GetBestMapForUnit, "player")
	ui = ok and numero(ui) or nil
	if not ui then return {} end
	local ok2, lista = pcall(f, ui)
	if not ok2 or type(lista) ~= "table" or secreto(lista) then return {} end
	local completa = api("C_QuestLog", "IsComplete")
	local out = {}
	for _, e in ipairs(lista) do
		local q = type(e) == "table" and numero(e.questID) or nil
		local x = type(e) == "table" and numero(e.x) or nil
		local y = type(e) == "table" and numero(e.y) or nil
		if q and x and y and x > 0 and y > 0 and x < 1 and y < 1 and not (completa and N.SiJuego(completa, q)) then
			local ok3, c, mundo = pcall(C.GetWorldPosFromMapPos, ui, vector(x, y))
			c = ok3 and numero(c) or nil
			local wx, wy = xy(ok3 and mundo or nil)
			if c and wx then out[q] = { c, floor(wx + 0.5), floor(wy + 0.5) } end
		end
	end
	return out
end

-- Una misión del registro: lo que falta saber. -> cambió (bool)
local function aprenderDelRegistro(qid, nivel, zonas)
	if Ap.MisionEnLasBases(qid) then
		if seguidas[qid] then seguidas[qid], nSeguidas = nil, nSeguidas - 1 end
		return false
	end
	local m, esNuevo = misionNueva(qid)
	if not m then return false end
	local cambio = esNuevo
	if esNuevo then m.f = 1 end
	anotarBando(m)
	if nivel and nivel > 0 and nivel <= 100 and m.n ~= nivel then m.n, cambio = nivel, true end
	local obs = objetivosDelJuego(qid)
	if obs and not m.ob then
		local ob = {}
		for _, o in ipairs(obs) do
			if o.tipo > 0 and o.cuantos > 0 and o.cuantos < 1000 then ob[#ob + 1], ob[#ob + 2], ob[#ob + 3] = o.tipo, 0, o.cuantos end
		end
		if #ob > 0 then m.ob, cambio = ob, true end
	end
	local z = zonas and zonas[qid]
	if z and lugarObjetivo(m, 0, z[1], z[2], z[3]) then
		cambio = true
		avisar("z", qid, { k = 0, c = z[1], wx = z[2], wy = z[3] })
	end
	-- Lo que se sigue: el avance de cada objetivo (para saber qué fue y dónde).
	local s = seguidas[qid]
	if not s then s = { t = reloj() } seguidas[qid] = s nSeguidas = nSeguidas + 1 end
	for k, o in ipairs(obs or {}) do
		if not s[k] then s[k] = { tipo = o.tipo, n = o.n } end
	end
	if cambio then m.t = ahora() avisar("m", qid, m) end
	return cambio
end

-- El registro, en partes (Ap.POR_PASO misiones por cuadro), fuera de combate e instancias.
local cola, enCola = {}, false
local function paso()
	enCola = false
	if not Ap.PuedeAprender() then cola = {} return end
	local zonas = zonasDelMapa()
	for _ = 1, Ap.POR_PASO do
		local e = table.remove(cola, 1)
		if not e then break end
		pcall(aprenderDelRegistro, e.qid, e.nivel, zonas)
	end
	if #cola > 0 and N.Una then
		enCola = true
		N.Una("nucleo.aprende.registro", 0.05, paso, { fueraDeCombate = true })
	end
end
Ap.PasoRegistro = paso

function Ap.RevisarRegistro()
	if not Ap.PuedeAprender() then return 0 end
	local lista = registro()
	local hay = {}
	for _, e in ipairs(lista) do hay[e.qid] = true end
	-- (lo que ya no está en tu registro deja de seguirse)
	local fuera = {}
	for q in pairs(seguidas) do if not hay[q] then fuera[#fuera + 1] = q end end
	for _, q in ipairs(fuera) do seguidas[q], nSeguidas = nil, nSeguidas - 1 end
	cola = lista
	if not enCola then paso() end
	return #lista
end

-- PARTY_KILL / CHAT_MSG_LOOT: lo que cayó o recibiste, solo mientras hay algo que aprender.
local function anotarReciente(tipo, id, cuantos)
	if nSeguidas <= 0 or not id then return end
	local c, wx, wy = Ap.MiLugar()
	if #recientes >= Ap.MAX_RECIENTES then table.remove(recientes, 1) end
	recientes[#recientes + 1] = { tipo = tipo, id = id, n = cuantos or 1, t = reloj(), c = c, wx = wx, wy = wy }
end

function Ap.AlMatar(_, quien, guid)
	if secreto(quien) or secreto(guid) then return end
	local tipo, id = Ap.DeGuid(guid)
	if tipo == "pnj" then anotarReciente(1, id, 1) end
end

local patronesBotin
local function botinPropio(texto)
	if not patronesBotin or #patronesBotin == 0 then
		patronesBotin = {}
		for _, g in ipairs({ "LOOT_ITEM_SELF", "LOOT_ITEM_SELF_MULTIPLE", "LOOT_ITEM_PUSHED_SELF", "LOOT_ITEM_PUSHED_SELF_MULTIPLE" }) do
			local fmt = rawget(_G, g)
			if type(fmt) == "string" and fmt ~= "" then
				local s = fmt:gsub("%%%d*%$?s", "\1"):gsub("%%%d*%$?d", "\2"):gsub("|1[^;]*;[^;]*;", "\3")
				s = s:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1"):gsub("\1", "(.+)"):gsub("\2", "(%%d+)"):gsub("\3", ".-")
				patronesBotin[#patronesBotin + 1] = "^" .. s
			end
		end
	end
	for _, p in ipairs(patronesBotin) do if texto:find(p) then return true end end
	return false
end

function Ap.AlRecibir(_, texto)
	if Ap.AlRegalo(texto) then return end -- (1.8.1: lo que te dio la misión que acabas de entregar)
	if nSeguidas <= 0 or secreto(texto) or type(texto) ~= "string" then return end
	if not botinPropio(texto) then return end
	local id = tonumber(texto:match("|Hitem:(%d+)"))
	local cuantos = tonumber(texto:match("|h|r[^%d]*(%d+)")) or 1
	if id then anotarReciente(2, id, cuantos) end
end

-- El objetivo k avanzó d: lo que cayó (o recibiste) desde la última mirada. -> id | nil, puntos
local function quien(tipo, desde, d)
	local cuenta, puntos = {}, {}
	for _, r in ipairs(recientes) do
		if r.tipo == tipo and r.t >= desde - 1 then
			cuenta[r.id] = (cuenta[r.id] or 0) + (r.n or 1)
			puntos[r.id] = puntos[r.id] or {}
			if r.c then local p = puntos[r.id] p[#p + 1] = r end
		end
	end
	local elegido
	for id, n in pairs(cuenta) do
		if n >= d then
			if elegido then return nil, nil end -- (dos posibles: no se adivina)
			elegido = id
		end
	end
	return elegido, elegido and puntos[elegido] or nil
end

local function votar(qid, k, id, basta)
	local clave = qid .. ":" .. k
	local v = votos[clave]
	if not v then v = {} votos[clave] = v end
	v[id] = (v[id] or 0) + 1
	return v[id] >= (basta and 1 or Ap.VOTOS)
end

function Ap.RevisarAvance()
	if nSeguidas <= 0 then return end
	if not Ap.PuedeAprender() then
		if N.FueraDeCombate and enCombate() then N.FueraDeCombate("nucleo.aprende.avance", Ap.RevisarAvance) end
		return
	end
	local qids = {}
	for q in pairs(seguidas) do qids[#qids + 1] = q end
	for _, qid in ipairs(qids) do
		local s = seguidas[qid]
		local obs = s and objetivosDelJuego(qid)
		local m = obs and Ap.Datos().m[qid]
		if type(m) == "table" then
			local cambio, idNuevo = false, false
			local c0, x0, y0
			for k, o in ipairs(obs) do
				local antes = s[k]
				if not antes then
					s[k] = { tipo = o.tipo, n = o.n }
				elseif o.n > antes.n then
					local d = o.n - antes.n
					antes.n = o.n
					local ob = type(m.ob) == "table" and m.ob or nil
					local i = 3 * k - 1
					local id, puntos
					if o.tipo == 1 or o.tipo == 2 then id, puntos = quien(o.tipo, s.t, d) end
					if id and ob and ob[i - 1] == o.tipo and ob[i] == 0 and votar(qid, k, id, o.cuantos == 1) then
						ob[i], cambio, idNuevo = id, true, true
					end
					-- Dónde: donde cayó lo que contó, o donde estabas al avanzar.
					local puso = false
					for _, p in ipairs(puntos or {}) do
						if lugarObjetivo(m, k, p.c, p.wx, p.wy) then puso = true avisar("z", qid, { k = k, c = p.c, wx = p.wx, wy = p.wy }) end
					end
					if not puntos or not puntos[1] then
						if not c0 then c0, x0, y0 = Ap.MiLugar() end
						if lugarObjetivo(m, k, c0, x0, y0) then puso = true avisar("z", qid, { k = k, c = c0, wx = x0, wy = y0 }) end
					end
					cambio = cambio or puso
				end
			end
			s.t = reloj()
			if cambio then
				m.t = ahora()
				if Ap.OlvidarIndices then Ap.OlvidarIndices() end
				if idNuevo then
					local copia = {}
					for j, v in ipairs(m.ob) do copia[j] = v end
					avisar("q", qid, { ob = copia })
				end
			end
		end
	end
end

function Ap.LugaresObjetivo(qid, k)
	local m = Ap.Datos().m[tonumber(qid) or 0]
	local l = type(m) == "table" and type(m.zo) == "table" and m.zo[tonumber(k) or 0]
	local out = {}
	for _, p in ipairs(type(l) == "table" and l or {}) do
		if type(p) == "table" and tonumber(p[1]) and tonumber(p[2]) and tonumber(p[3]) then
			out[#out + 1] = { c = p[1], wx = p[2], wy = p[3], r = Ap.RADIO_OBJETIVO, fuente = "aprendido" }
		end
	end
	return out
end
Ap.RADIO_OBJETIVO = 60

---------------------------------------------------------------------------
-- 1.5.6 (F4): las mazmorras de Forever. Alfa_Mazmorras/Aprender.lua aprende sus
-- jefes (encuentro, PNJ, orden, lugar en el plano) y lo que sueltan al jugarlas;
-- aquí solo el puente con la manada (Red g, Alfa_Manada/Aprende.lua):
--   Ap.Compartir("j", mapa, { enc, npc, orden, ui, x, y, total, final })   un jefe
--   Ap.Compartir("k", npc, { ve = { objeto, ... } })                       lo que soltó
--   Ap.Compartir("e", mapa, { ui, x, y })                                  (1.5.7, H5) su entrada: el mapa de
--                                                                          la zona y el punto en décimas de %
--   Ap.AlMazmorra({ Sabe = fn(parte, id, dato) -> bool, Guardar = fn(parte, id, dato) -> bool })
--     parte: "jefe" | "lugar" | "final" | "botin" (dato.item) | "entrada"
-- Lo de la manada vale con dos lobos distintos (o si ya lo sabías), como lo demás.
---------------------------------------------------------------------------
local mazmorras
function Ap.AlMazmorra(t) if type(t) == "table" then mazmorras = t end end
function Ap.Compartir(tipo, id, dato)
	if (tipo == "j" or tipo == "k" or tipo == "e") and tonumber(id) and type(dato) == "table" then avisar(tipo, tonumber(id), dato) end
end

---------------------------------------------------------------------------
-- El botín
---------------------------------------------------------------------------
local abiertos, nAbiertos = {}, 0 -- GUID -> true: un cuerpo se cuenta una vez
-- 1.7.0 (D3, docs/PLAN-1.7.0.md): el botín se cuenta también dentro de mazmorras y en combate (lo que
-- sueltan los bichos de una mazmorra, «visto por ti»: las bases no traen todo y Forever cambia cosas).
-- Lo demás de esta función (el lugar donde abriste, la piel) sigue solo fuera de las dos: dentro de una
-- instancia las coordenadas son de la instancia. Una ventana con algo secreto (en una mazmorra el
-- juego puede esconder los GUID y los enlaces) no cuenta nada: contar la mitad torcería los %.
function Ap.AlBotin()
	local todo = Ap.PuedeAprender()
	local n = numero(llamar("GetNumLootItems")) or 0
	if n <= 0 then return end
	local d = Ap.Datos()
	-- 1.5.3: el botín justo después de tu hechizo de Desuello es una piel: esa criatura se desuella.
	local deDesuello = todo and reloj() - desollado <= Ap.VENTANA_DESUELLO
	if deDesuello then desollado = -100 end
	local fuentes = {} -- ref -> { item = true }
	local mapaDentro -- 1.7.9 (60): nil = sin preguntar todavía; false = afuera o en secreto
	for slot = 1, math.min(n, 40) do
		local crudo = llamar("GetLootSlotLink", slot)
		if secreto(crudo) then return end
		local link = crudo
		local item = type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil
		local r = { llamar("GetLootSourceInfo", slot) }
		for i = 1, #r, 2 do
			local g = r[i]
			if secreto(g) then return end
			local ref = refDeGuid(g)
			if ref then
				fuentes[g] = fuentes[g] or { ref = ref }
				if item then fuentes[g][item] = true end
			end
		end
	end
	local c, wx, wy
	if deDesuello then
		for g, f in pairs(fuentes) do
			Ap.Pelado(g) -- (1.5.5: ese cuerpo ya no tiene piel: su error no cuenta como «no se deja»)
			local ref = f.ref
			if ref > 0 and (ref >= Ap.PNJ_FOREVER or not Ap.EnLasBases(ref)) then
				local cambio = Ap.AnotarCriatura(ref, { ds = 1 })
				if cambio then avisar("c", ref, Ap.Criatura(ref)) end
			end
		end
	end
	for g, f in pairs(fuentes) do
		if not abiertos[g] then
			if nAbiertos > 400 then abiertos, nAbiertos = {}, 0 end
			abiertos[g], nAbiertos = true, nAbiertos + 1
			local ref = f.ref
			local b, esNuevo = d.b[ref], false
			if not b and tope(d.b, "botin") < Ap.MAX.b then
				b, esNuevo = { k = 0 }, true
				d.b[ref] = b
				if cuentas then cuentas.botin = (cuentas.botin or 0) + 1 end
			end
			if b then
				b.k = (b.k or 0) + 1
				local distintos = 0
				for k in pairs(b) do if k ~= "k" then distintos = distintos + 1 end end
				for item in pairs(f) do
					if type(item) == "number" and (b[item] or distintos < Ap.MAX.objetosBotin) then
						if not b[item] then distintos = distintos + 1 end
						b[item] = (b[item] or 0) + 1
					end
				end
				Ap.Abierto(ref) -- (1.5.5: lo aprendido entra en AD.Fuentes/Botin; 1.7.2: y sale a la hermandad)
			end
			-- Un objeto del mundo (o un PNJ de Forever) se aprende donde lo abriste (fuera de instancias
			-- y de combate: 1.7.0).
			if todo and (ref < 0 or ref >= Ap.PNJ_FOREVER or not Ap.EnLasBases(ref)) then
				if not c then c, wx, wy = Ap.MiLugar() end
				local tipo = ref > 0 and "pnj" or "objeto"
				local nuevo = lugarDe(tipo, ref > 0 and ref or -ref, c, wx, wy, nil)
				if nuevo then avisar(ref > 0 and "p" or "o", ref > 0 and ref or -ref, { c = c, wx = wx, wy = wy }) end
			end
			if esNuevo then avisar("b", ref, b) end
			-- 1.7.9 (60): dentro de una mazmorra, de qué mazmorra es (para su lista de enemigos).
			if ref > 0 then
				if mapaDentro == nil then mapaDentro = Ap.MapaMazmorra() or false end
				if mapaDentro then Ap.AnotarEnMazmorra(mapaDentro, ref) end
			end
		end
	end
end

---------------------------------------------------------------------------
-- 1.7.9 (60): las criaturas que abriste en cada mazmorra
---------------------------------------------------------------------------
-- «Lo que cae donde estoy» dentro de una mazmorra solo sumaba las criaturas de las bases (en el juego de
-- Toxic, 6 de las 8 que venció): lo que se abre dentro ya contaba su botín, pero no de qué mazmorra era.
Ap.MAX_BI = { mapas = 120, porMapa = 120 }

-- El mapa de la mazmorra o banda donde estás (8.º valor de GetInstanceInfo) | nil (afuera, otra
-- instancia o en secreto).
function Ap.MapaMazmorra()
	local dentro, tipo = llamar("IsInInstance")
	if secreto(dentro) or secreto(tipo) or dentro ~= true then return nil end
	if tipo ~= "party" and tipo ~= "raid" then return nil end
	local r = { llamar("GetInstanceInfo") }
	local mapa = numero(r[8])
	if not mapa or mapa <= 0 then return nil end
	return floor(mapa)
end

function Ap.AnotarEnMazmorra(mapa, npc)
	mapa, npc = tonumber(mapa), tonumber(npc)
	if not (mapa and npc and npc > 0) then return false end
	local bi = Ap.Datos().bi
	local l = bi[mapa]
	if not l then
		if contar(bi) >= Ap.MAX_BI.mapas then return false end
		l = {}
		bi[mapa] = l
	end
	if not l[npc] and contar(l) >= Ap.MAX_BI.porMapa then return false end
	l[npc] = (tonumber(l[npc]) or 0) + 1
	return true
end

-- Ap.RefsMazmorra(mapa) -> { { id, n = veces }, ... } de la que más abriste a la que menos
function Ap.RefsMazmorra(mapa)
	local l = Ap.Datos().bi[tonumber(mapa) or 0]
	local out = {}
	for npc, n in pairs(type(l) == "table" and l or {}) do
		if type(npc) == "number" and npc > 0 then out[#out + 1] = { id = npc, n = tonumber(n) or 1 } end
	end
	sort(out, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.id < b.id end)
	return out
end

-- Ap.MapasMazmorra() -> { mapa, ... } donde abriste algo
function Ap.MapasMazmorra()
	local out = {}
	for mapa, l in pairs(Ap.Datos().bi) do
		if type(mapa) == "number" and type(l) == "table" and next(l) then out[#out + 1] = mapa end
	end
	sort(out)
	return out
end

---------------------------------------------------------------------------
-- El blanco y el ratón: PNJ de Forever o que las bases no tienen
---------------------------------------------------------------------------
local AD = rawget(_G, "AlfaDatos")
local base = {} -- las funciones de AlfaDatos antes de envolverlas

-- ¿Las bases tienen ese PNJ (ref > 0) u objeto (ref < 0)? Sin el paquete cargado, sí (no se sabe).
function Ap.EnLasBases(ref)
	if not (AD and AD.Listo and AD.Listo()) then return ref > 0 and ref < Ap.PNJ_FOREVER end
	local f = base.Mundo or AD.Mundo
	local ok, l = pcall(f, ref)
	return ok and type(l) == "table" and #l > 0
end

-- 1.7.2 (25): lo que llamó un jugador (tótem, mascota, montura, esbirro) no vive en ningún lado: anotarlo ponía, por
-- ejemplo, un tótem de chamán como criatura de las Tierras Altas.
Ap.CT_TOTEM, Ap.CT_MASCOTA = 11, 12 -- (los números de UnitCreatureType)
function Ap.Invocada(unidad)
	if N.SiJuego(rawget(_G, "UnitPlayerControlled"), unidad) then return true end
	local _, ct = llamar("UnitCreatureType", unidad)
	ct = numero(ct)
	return ct == Ap.CT_TOTEM or ct == Ap.CT_MASCOTA
end

local vistos, nVistos = {}, 0 -- GUID -> true (una vez por sesión)
function Ap.AlVerUnidad(unidad)
	if not Ap.PuedeAprender() then return end
	local g = llamar("UnitGUID", unidad)
	if type(g) ~= "string" or secreto(g) or vistos[g] then return end
	local tipo, id = Ap.DeGuid(g)
	if tipo ~= "pnj" then return end
	if N.SiJuego(rawget(_G, "UnitIsPlayer"), unidad) then return end
	if Ap.Invocada(unidad) then return end
	if nVistos > 500 then vistos, nVistos = {}, 0 end
	vistos[g], nVistos = true, nVistos + 1
	if id < Ap.PNJ_FOREVER and Ap.EnLasBases(id) then return end
	local nombre = nombreDe(unidad)
	-- Su lugar solo si está cerca (28 yardas): el tuyo es casi el suyo.
	local c, wx, wy
	if N.SiJuego(rawget(_G, "CheckInteractDistance"), unidad, 4) then c, wx, wy = Ap.MiLugar() end
	local r = Ap.Datos().p[id]
	-- 1.5.3: su tipo (¿bestia?), su nivel y su rango, para Subir Desuello.
	local info = criaturaDe(unidad)
	local nueva = not r or (info.ct and r.ct ~= info.ct) or (info.rk and r.rk ~= info.rk)
		or (info.nivel and (not r.l1 or info.nivel < r.l1 or info.nivel > (r.l2 or 0)))
	if not c and r and r.n == nombre and not nueva then return end
	local nuevo = lugarDe("pnj", id, c, wx, wy, nombre)
	if nuevo and c then avisar("p", id, { c = c, wx = wx, wy = wy }) end
	if N.SiJuego(rawget(_G, "UnitCanAttack"), "player", unidad) then
		local p = Ap.Datos().p[id]
		if type(p) == "table" then p.ho = 1 end -- (1.7.2, 27: un enemigo de la zona aunque aún no lo abras)
	end
	if Ap.AnotarCriatura(id, info) then avisar("c", id, Ap.Criatura(id)) end
end

-- 1.4.9 (C7): ¿las bases ya lo ponen aquí? (dentro de su radio + Ap.LEJOS).
-- -> true (aciertan), false (lo ponen en otro lado), nil (no lo tienen / no se sabe)
function Ap.BasesAciertan(ref, c, wx, wy)
	local AD_ = rawget(_G, "AlfaDatos")
	if not (c and wx and wy and AD_ and AD_.Listo and AD_.Listo()) then return nil end
	local f = (Ap.Base and Ap.Base.Mundo) or AD_.Mundo
	local ok, l = pcall(f, ref)
	if not ok or type(l) ~= "table" or #l == 0 then return nil end
	for _, p in ipairs(l) do
		if p.c == c and sqrt((p.wx - wx) ^ 2 + (p.wy - wy) ^ 2) <= (tonumber(p.r) or 0) + Ap.LEJOS then return true end
	end
	return false
end

-- 1.4.9 (C7): hablas con un PNJ (charla, saludo de misiones, comerciante...):
-- si las bases no lo tienen o lo ponen en otro lado, se aprende dónde está.
-- -> true si se aprendió un lugar nuevo
function Ap.AlHablar()
	if not Ap.PuedeAprender() then return false end
	local ref = npc()
	if not ref then return false end
	local c, wx, wy = Ap.MiLugar()
	if not c then return false end
	if Ap.BasesAciertan(ref, c, wx, wy) == true then return false end
	local tipo, id = ref > 0 and "pnj" or "objeto", ref > 0 and ref or -ref
	local nuevo, r = lugarDe(tipo, id, c, wx, wy, ref > 0 and nombreDe("npc") or nil)
	if r and Ap.BasesAciertan(ref, c, wx, wy) == false then r.cor = 1 end -- (corrige a las bases)
	if nuevo then
		if Ap.OlvidarIndices then Ap.OlvidarIndices() end
		avisar(ref > 0 and "p" or "o", id, { c = c, wx = wx, wy = wy })
	end
	return nuevo and true or false
end

-- Comerciante, instructor, banquero, maestro de vuelo, posadero.
function Ap.AlPapel(letra)
	if not Ap.PuedeAprender() or not ROLES[letra] then return end
	local ref = npc()
	if not ref or ref <= 0 then return end
	local c, wx, wy = Ap.MiLugar()
	-- 1.4.9 (C7): si las bases ya lo ponen aquí, solo se anota su papel (sin punto).
	local acierta = Ap.BasesAciertan(ref, c, wx, wy)
	if acierta == true then c, wx, wy = nil, nil, nil end
	local nuevo, r = lugarDe("pnj", ref, c, wx, wy, nombreDe("npc"))
	if r and acierta == false then r.cor = 1 end
	if not r then return end
	local ro = tostring(r.ro or "")
	if not ro:find(letra, 1, true) then r.ro = ro .. letra nuevo = true end
	if nuevo and c then avisar("p", ref, { c = c, wx = wx, wy = wy }) end
end

---------------------------------------------------------------------------
-- 1.5.5 (H2): lo que vende cada comerciante en Forever. Al abrir su ventana
-- (MERCHANT_SHOW) se anotan los ids de lo que vende y las bases no dicen
-- (r.ve, en el registro del PNJ; nada de precios, existencias ni textos). Un
-- PNJ de Forever (id >= Ap.PNJ_FOREVER), todo; uno de las bases, solo lo nuevo
-- (y solo con el paquete cargado: sin él no se sabe qué es nuevo, se anota la
-- próxima vez). Se suma, nunca se quita (lo de temporada vuelve).
--   Ap.VendeDe(npc) -> { objeto, ... }   Ap.VendedoresDe(item) -> { npc, ... }
--   AD.Vende(npc) y AD.VendedoresDe(item) lo suman (envolver(), abajo); lo de la
--   manada llega por Ap.DeLaManada("v", npc, { ve = { objeto, ... } }, de).
---------------------------------------------------------------------------
Ap.MAX.vende = 80 -- objetos por comerciante
Ap.vendeVersion = 0

local function objetosDelComerciante()
	local n = numero(llamar("GetMerchantNumItems"))
	if not n or n <= 0 then return nil end
	local out, ya = {}, {}
	for i = 1, math.min(n, 200) do
		local id = numero(llamar("GetMerchantItemID", i))
		if not id then
			local link = leer(llamar("GetMerchantItemLink", i))
			id = type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil
		end
		if id and id > 0 and not ya[id] then ya[id] = true out[#out + 1] = id end
	end
	sort(out)
	return out
end

-- Lo que las bases ya dicen que vende -> { [objeto] = true } | nil (sin el paquete: no se sabe)
local function vendeEnLasBases(ref)
	local AD_ = rawget(_G, "AlfaDatos")
	if not (AD_ and AD_.Listo and AD_.Listo()) then return nil end
	local f = (Ap.Base and Ap.Base.Vende) or AD_.Vende
	if type(f) ~= "function" then return nil end
	local ok, l = pcall(f, ref)
	local t = {}
	for _, v in ipairs(ok and type(l) == "table" and l or {}) do if type(v) == "table" and v.id then t[v.id] = true end end
	return t
end

-- Suma objetos a r.ve (sin repetir, con tope). -> cuántos entraron
local function sumarVende(r, ids)
	local ve = type(r.ve) == "table" and r.ve or {}
	local ya = {}
	for _, i in ipairs(ve) do ya[i] = true end
	local n = 0
	for _, i in ipairs(ids) do
		if not ya[i] and #ve < Ap.MAX.vende then ve[#ve + 1] = i ya[i] = true n = n + 1 end
	end
	if n > 0 then
		sort(ve)
		r.ve = ve
		Ap.vendeVersion = (Ap.vendeVersion or 0) + 1
	end
	return n
end

-- -> cuántos objetos nuevos se anotaron (0: nada nuevo; false: no se pudo)
function Ap.AlComerciante()
	Ap.AlPapel("v")
	if not Ap.PuedeAprender() then return false end
	local ref = npc()
	if not ref or ref <= 0 then return false end
	local lista = objetosDelComerciante()
	if not lista or #lista == 0 then return false end
	local bases = vendeEnLasBases(ref)
	if not bases and ref < Ap.PNJ_FOREVER then return false end
	local nuevos = {}
	for _, id in ipairs(lista) do if not (bases and bases[id]) then nuevos[#nuevos + 1] = id end end
	if #nuevos == 0 then return 0 end
	local d = Ap.Datos()
	local r = d.p[ref]
	if type(r) ~= "table" then
		r = nuevoRegistro(d, "p", ref, Ap.MAX.p, "pnj")
		if not r then return false end
	end
	local n = sumarVende(r, nuevos)
	if n > 0 then
		local copia = {}
		for i, v in ipairs(r.ve) do copia[i] = v end
		avisar("v", ref, { ve = copia })
	end
	return n
end

function Ap.VendeDe(ref)
	local r = Ap.Datos().p[tonumber(ref) or 0]
	local out = {}
	for i, v in ipairs(type(r) == "table" and type(r.ve) == "table" and r.ve or {}) do out[i] = v end
	return out
end

local vendedoresIdx, vendedoresVersion
function Ap.VendedoresDe(item)
	if not vendedoresIdx or vendedoresVersion ~= Ap.vendeVersion then
		local t = {}
		for id, r in pairs(Ap.Datos().p) do
			if type(r) == "table" and type(r.ve) == "table" then
				for _, i in ipairs(r.ve) do
					local l = t[i]
					if not l then l = {} t[i] = l end
					l[#l + 1] = id
				end
			end
		end
		for _, l in pairs(t) do sort(l) end
		vendedoresIdx, vendedoresVersion = t, Ap.vendeVersion
	end
	local out = {}
	for i, v in ipairs(vendedoresIdx[tonumber(item) or 0] or {}) do out[i] = v end
	return out
end

---------------------------------------------------------------------------
-- Lo que llega de la manada: vale con dos lobos o si ya lo viste tú
---------------------------------------------------------------------------
-- Una firma corta de quien lo dijo (nunca su nombre en lo guardado).
local function firma(de)
	local s, h = tostring(de or ""), 5381
	for i = 1, #s do h = (h * 33 + s:byte(i)) % 4294967296 end
	return h
end
Ap.Firma = firma

local function esperar(clave, de)
	local d = Ap.Datos()
	local j = d.j[clave]
	if not j then
		local n = contar(d.j)
		if n >= Ap.MAX.j then
			-- Lugar: se va lo más viejo.
			local viejo, tv
			for k, x in pairs(d.j) do
				local t = type(x) == "table" and x.t or 0
				if not tv or t < tv then viejo, tv = k, t end
			end
			if viejo then d.j[viejo] = nil end
		end
		j = { s = {}, n = 0, t = ahora() }
		d.j[clave] = j
	end
	local f = firma(de)
	if not j.s[f] then j.s[f], j.n = true, (j.n or 0) + 1 end
	return j.n
end

-- Lo que esperaba a otro lobo y ya caducó.
function Ap.Podar()
	local d, t = Ap.Datos(), ahora()
	local claves = {}
	for k in pairs(d.j) do claves[#claves + 1] = k end
	for _, k in ipairs(claves) do
		local x = d.j[k]
		if type(x) ~= "table" or t - (tonumber(x.t) or 0) > Ap.ESPERA_DIAS * 86400 then d.j[k] = nil end
	end
	-- 1.7.2: los tótems y las mascotas que se anotaron antes, y el corcho de pescar.
	local fuera = {}
	for id, r in pairs(d.p) do
		if type(r) == "table" and (r.ct == Ap.CT_TOTEM or r.ct == Ap.CT_MASCOTA) and not r.ro then fuera[#fuera + 1] = id end
	end
	for _, id in ipairs(fuera) do d.p[id] = nil end
	if d.o[Ap.CORCHO] or d.b[-Ap.CORCHO] then d.o[Ap.CORCHO], d.b[-Ap.CORCHO] = nil, nil Ap.OlvidarBotin() end
	if #fuera > 0 then cuentas = nil Ap.OlvidarIndices() end
end

local function celda(v) return floor((tonumber(v) or 0) / Ap.JUNTOS + 0.5) end

-- tipo "m": dato = { d, r, n, x, o, a } (lo que se sepa); "p"/"o": { c, wx, wy }.
-- -> "nuevo" (se guardó), "visto" (ya lo tenías), "espera" (falta otro lobo) o nil.
function Ap.DeLaManada(tipo, id, dato, de)
	id = tonumber(id)
	if not id or id <= 0 or type(dato) ~= "table" or de == nil then return nil end
	local d = Ap.Datos()
	if tipo == "p" or tipo == "o" then
		local c, wx, wy = tonumber(dato.c), tonumber(dato.wx), tonumber(dato.wy)
		if not (c and wx and wy) then return nil end
		local r = (tipo == "p" and d.p or d.o)[id]
		if type(r) == "table" then
			for i = 1, #r do
				local p = r[i]
				if p[1] == c and sqrt((p[2] - wx) ^ 2 + (p[3] - wy) ^ 2) <= Ap.JUNTOS then return "visto" end
			end
		end
		local clave = format("%s:%d:%d:%d:%d", tipo, id, c, celda(wx), celda(wy))
		if esperar(clave, de) < 2 then return "espera" end
		d.j[clave] = nil
		local ok = lugarDe(tipo == "p" and "pnj" or "objeto", id, c, wx, wy, nil, 2)
		if Ap.OlvidarIndices then Ap.OlvidarIndices() end
		if ok then olvidarLugar(tipo == "p" and id or -id) end
		return ok and "nuevo" or nil
	elseif tipo == "m" then
		local m = d.m[id]
		local resultado = "visto"
		for _, k in ipairs({ "d", "r", "n", "x", "o", "a" }) do
			local v = tonumber(dato[k])
			if v and v ~= 0 then
				if type(m) == "table" and m[k] ~= nil then
					-- Lo tuyo manda: lo que viste no lo cambia la manada.
				else
					local clave = format("m:%d:%s:%d", id, k, v)
					if esperar(clave, de) >= 2 then
						d.j[clave] = nil
						if not m then
							m = nuevoRegistro(d, "m", id, Ap.MAX.m, "misiones")
							if not m then return nil end
							m.f = 2
						end
						m[k] = v
						resultado = "nuevo"
					elseif resultado ~= "nuevo" then
						resultado = "espera"
					end
				end
			end
		end
		if resultado == "nuevo" and Ap.OlvidarIndices then Ap.OlvidarIndices() end
		return resultado
	elseif tipo == "c" then
		-- 1.5.3: una criatura de Forever (tipo, niveles, rango, si se desuella).
		-- (1.5.5: ds = 0, dos lobos a los que no se les dejó desollar)
		local ds = tonumber(dato.ds)
		local info = { ct = tonumber(dato.ct), l1 = tonumber(dato.l1), l2 = tonumber(dato.l2), rk = tonumber(dato.rk),
			ds = (ds == 1 or ds == 0) and ds or nil }
		if not (info.ct or info.l1 or info.ds) then return nil end
		local r = d.p[id]
		if type(r) == "table" and r.ds == 1 and info.ds == 0 then info.ds = nil end -- (lo desollado manda)
		if type(r) == "table" and (not info.ct or r.ct == info.ct) and (not info.ds or r.ds == info.ds)
			and (not info.l1 or (r.l1 and r.l1 <= info.l1)) and (not info.l2 or (r.l2 and r.l2 >= info.l2)) then
			return "visto"
		end
		local clave = format("c:%d:%s:%s:%s:%s:%s", id, tostring(info.ct or ""), tostring(info.l1 or ""), tostring(info.l2 or ""),
			tostring(info.rk or ""), tostring(info.ds or ""))
		if esperar(clave, de) < 2 then return "espera" end
		d.j[clave] = nil
		local cambio = Ap.AnotarCriatura(id, info, 2)
		return cambio and "nuevo" or "visto"
	elseif tipo == "v" then
		-- 1.5.5 (H2): lo que vende un comerciante (dato.ve = { objeto, ... }). Vale con dos lobos
		-- que digan la misma lista (la firma de la lista), o si ya lo sabías (tú o las bases).
		local ids, ya = {}, {}
		for _, v in ipairs(type(dato.ve) == "table" and dato.ve or {}) do
			v = tonumber(v)
			if v and v > 0 and v == floor(v) and not ya[v] then ya[v] = true ids[#ids + 1] = v end
		end
		if #ids == 0 then return nil end
		sort(ids)
		local r = d.p[id]
		local tuyos = {}
		for _, v in ipairs(type(r) == "table" and type(r.ve) == "table" and r.ve or {}) do tuyos[v] = true end
		local bases = vendeEnLasBases(id) or {}
		local faltan = {}
		for _, v in ipairs(ids) do if not (tuyos[v] or bases[v]) then faltan[#faltan + 1] = v end end
		if #faltan == 0 then return "visto" end
		local clave = format("v:%d:%d", id, firma(table.concat(ids, ",")))
		if esperar(clave, de) < 2 then return "espera" end
		d.j[clave] = nil
		if type(r) ~= "table" then
			r = nuevoRegistro(d, "p", id, Ap.MAX.p, "pnj")
			if not r then return nil end
			r.f = 2
		end
		return sumarVende(r, faltan) > 0 and "nuevo" or "visto"
	elseif tipo == "w" then
		-- 1.8.1 (punto 9): lo que da una misión (dato.rw fijo, dato.ch a elegir). Vale con dos lobos que digan la misma
		-- lista; solo suma lo que no sabías (tú o las bases).
		local function lista(l)
			local out = {}
			for _, v in ipairs(type(l) == "table" and l or {}) do
				v = tonumber(v)
				if v and v > 0 and v < 100000000 and v == floor(v) and not esta(out, v) then out[#out + 1] = v end
			end
			sort(out)
			return out
		end
		local rw, ch = lista(dato.rw), lista(dato.ch)
		if (#rw == 0 and #ch == 0) or #rw > Ap.MAX_RECOMPENSAS or #ch > Ap.MAX_RECOMPENSAS or id > 1000000 then return nil end
		local m = d.m[id]
		local ya = enLasBases(id)
		local frw, fch = nuevos(m, rw, ya), nuevos(m, ch, ya)
		if #frw == 0 and #fch == 0 then return "visto" end
		local clave = format("w:%d:%d", id, firma(table.concat(rw, ",") .. ";" .. table.concat(ch, ",")))
		if esperar(clave, de) < 2 then return "espera" end
		d.j[clave] = nil
		if type(m) ~= "table" then
			m = nuevoRegistro(d, "m", id, Ap.MAX.m, "misiones")
			if not m then return nil end
			m.f = 2
		end
		local a, b = sumar(m, "rw", frw), sumar(m, "ch", fch)
		if not (a or b) then return "visto" end
		Ap.recompensasVersion = Ap.recompensasVersion + 1
		if Ap.OlvidarIndices then Ap.OlvidarIndices() end
		return "nuevo"
	elseif tipo == "q" then
		-- 1.5.6 (F1): los objetivos de una misión con sus ids (dato.ob = { tipo, id, cuantos, ... }).
		-- Vale con dos lobos que digan la misma lista; solo llena los ids que no sabías.
		local ob = type(dato.ob) == "table" and dato.ob or {}
		if #ob < 3 or #ob % 3 ~= 0 or #ob > 3 * Ap.MAX_OBJETIVOS then return nil end
		local m = d.m[id]
		local mio = type(m) == "table" and type(m.ob) == "table" and m.ob or nil
		local falta = not mio
		for i = 2, #ob, 3 do
			if (tonumber(ob[i]) or 0) > 0 and (not mio or (mio[i - 1] == ob[i - 1] and (mio[i] or 0) == 0)) then falta = true end
		end
		if not falta then return "visto" end
		local clave = format("q:%d:%s", id, table.concat(ob, ","))
		if esperar(clave, de) < 2 then return "espera" end
		d.j[clave] = nil
		if not m then
			m = nuevoRegistro(d, "m", id, Ap.MAX.m, "misiones")
			if not m then return nil end
			m.f = 2
		end
		if not mio then
			local copia = {}
			for i, v in ipairs(ob) do copia[i] = tonumber(v) or 0 end
			m.ob = copia
		else
			for i = 2, #ob, 3 do
				if mio[i - 1] == ob[i - 1] and (mio[i] or 0) == 0 and (tonumber(ob[i]) or 0) > 0 then mio[i] = tonumber(ob[i]) end
			end
		end
		if Ap.OlvidarIndices then Ap.OlvidarIndices() end
		return "nuevo"
	elseif tipo == "z" then
		-- 1.5.6 (F1): un lugar del objetivo k de una misión (k = 0: la zona del mapa del juego).
		local k, c, wx, wy = tonumber(dato.k), tonumber(dato.c), tonumber(dato.wx), tonumber(dato.wy)
		if not (k and k >= 0 and k <= Ap.MAX_OBJETIVOS and c and wx and wy) then return nil end
		local m = d.m[id]
		local l = type(m) == "table" and type(m.zo) == "table" and m.zo[k]
		for _, p in ipairs(type(l) == "table" and l or {}) do
			if p[1] == c and sqrt((p[2] - wx) ^ 2 + (p[3] - wy) ^ 2) <= Ap.JUNTOS then return "visto" end
		end
		local clave = format("z:%d:%d:%d:%d:%d", id, k, c, celda(wx), celda(wy))
		if esperar(clave, de) < 2 then return "espera" end
		d.j[clave] = nil
		if type(m) ~= "table" then
			m = nuevoRegistro(d, "m", id, Ap.MAX.m, "misiones")
			if not m then return nil end
			m.f = 2
		end
		return lugarObjetivo(m, k, c, wx, wy) and "nuevo" or "visto"
	elseif tipo == "j" or tipo == "k" or tipo == "e" then
		-- 1.5.6 (F4): lo de las mazmorras de Forever (Alfa_Mazmorras/Aprender.lua decide qué sabe).
		if not (mazmorras and type(mazmorras.Sabe) == "function" and type(mazmorras.Guardar) == "function") then return nil end
		local partes
		if tipo == "e" then
			-- 1.5.7 (H5): la entrada (dos lobos que la vieron en el mismo lugar: celdas de 2 %).
			local ui, x, y = tonumber(dato.ui), tonumber(dato.x), tonumber(dato.y)
			if not (ui and x and y) then return nil end
			partes = { { "entrada", format("e:%d:%d:%d:%d", id, ui, floor(x / 20), floor(y / 20)) } }
		elseif tipo == "j" then
			local enc = tonumber(dato.enc)
			if not enc then return nil end
			partes = {}
			if tonumber(dato.npc) then partes[#partes + 1] = { "jefe", format("j:%d:%d:%d", id, enc, tonumber(dato.npc)) } end
			if tonumber(dato.ui) and tonumber(dato.x) and tonumber(dato.y) then
				partes[#partes + 1] = { "lugar", format("jl:%d:%d:%d:%d", enc, tonumber(dato.ui), floor(tonumber(dato.x) / 50), floor(tonumber(dato.y) / 50)) }
			end
			if tonumber(dato.final) then partes[#partes + 1] = { "final", format("jf:%d:%d:%d", id, tonumber(dato.final), tonumber(dato.total) or 0) } end
		else
			partes = {}
			for _, it in ipairs(type(dato.ve) == "table" and dato.ve or {}) do
				it = tonumber(it)
				if it and it > 0 then partes[#partes + 1] = { "botin", format("k:%d:%d", id, it), it } end
			end
		end
		if #partes == 0 then return nil end
		local resultado = "visto"
		for _, p in ipairs(partes) do
			local copia = {}
			for k2, v in pairs(dato) do copia[k2] = v end
			copia.item = p[3]
			local ok, sabe = pcall(mazmorras.Sabe, p[1], id, copia)
			if not (ok and sabe) then
				if esperar(p[2], de) >= 2 then
					d.j[p[2]] = nil
					local bien, guardo = pcall(mazmorras.Guardar, p[1], id, copia)
					if bien and guardo then resultado = "nuevo" end
				elseif resultado ~= "nuevo" then
					resultado = "espera"
				end
			end
		end
		return resultado
	end
	return nil
end

---------------------------------------------------------------------------
-- AlfaDatos: las bases primero, luego lo aprendido
---------------------------------------------------------------------------
local function agregarSin(lista, extra)
	local ya = {}
	for _, v in ipairs(lista) do ya[v] = true end
	for _, v in ipairs(extra) do if not ya[v] then lista[#lista + 1] = v ya[v] = true end end
	return lista
end

-- Índices de lo aprendido (se rehacen cuando algo cambia).
local idx
Ap.AlAprender(function() idx = nil Ap.OlvidarIdsMisiones() end)
local function indicesAprendidos()
	if idx then return idx end
	local d = Ap.Datos()
	local r = { da = {}, recibe = {}, siguientes = {}, objeto = {}, pnj = {}, roles = {}, dan = {}, elegir = {} }
	local function poner(t, k, v) t[k] = t[k] or {} t[k][#t[k] + 1] = v end
	for qid, m in pairs(d.m) do
		if type(m) == "table" then
			if m.d then poner(r.da, m.d, qid) end
			if m.r then poner(r.recibe, m.r, qid) end
			if Ap.VaDespues(m) then poner(r.siguientes, m.a, qid) end
			-- 1.8.1 (punto 9): lo que da (fijo y a elegir)
			for _, i in ipairs(type(m.rw) == "table" and m.rw or {}) do poner(r.dan, i, qid) end
			for _, i in ipairs(type(m.ch) == "table" and m.ch or {}) do poner(r.elegir, i, qid) end
			local o = type(m.ob) == "table" and m.ob or {}
			for i = 1, #o - 2, 3 do
				if o[i + 1] and o[i + 1] > 0 then
					if o[i] == 1 then poner(r.pnj, o[i + 1], qid) elseif o[i] == 2 then poner(r.objeto, o[i + 1], qid) end
				end
			end
		end
	end
	for id, p in pairs(d.p) do
		if type(p) == "table" and type(p.ro) == "string" then
			for l in p.ro:gmatch("%a") do if ROLES[l] then poner(r.roles, ROLES[l], id) end end
		end
	end
	for _, t in pairs(r) do for _, l in pairs(t) do sort(l) end end
	idx = r
	return r
end
Ap.Indices = indicesAprendidos
function Ap.OlvidarIndices() idx = nil Ap.OlvidarIdsMisiones() end

local function envolver()
	AD = rawget(_G, "AlfaDatos")
	if type(AD) ~= "table" or AD.aprendeEnvuelto then return end
	AD.aprendeEnvuelto = true
	for _, k in ipairs({ "Mision", "Mundo", "Pnj", "ObjetoMundo", "Fuentes", "Botin", "ConRol", "Siguientes",
		"ObjetivosDeObjeto", "ObjetivosDePnj", "Olvidar", "DaMisiones", "RecibeMisiones", "PideObjeto", "Info", "Desollables",
		"DesollablesPorConfirmar", "FuentesDe", "Vende", "VendedoresDe", "Ids", "Cada" }) do
		base[k] = AD[k]
	end
	Ap.Base = base

	-- 1.5.3 (Subir Desuello): las criaturas de Forever que aprendiste.
	if base.Info then
		AD.Info = function(npc)
			local r = base.Info(npc)
			if r then
				-- 1.5.5: el paquete la trae por confirmar y en el juego no se dejó desollar
				if r.porConfirmar and Ap.EsDesollable(npc) == "no" then
					local copia = {}
					for k, v in pairs(r) do copia[k] = v end
					copia.porConfirmar, copia.noSeDesuella = false, true
					return copia
				end
				-- 1.5.4: lo desollaste en Forever aunque las bases digan que no (o que está por confirmar)
				if not r.desollable and Ap.EsDesollable(npc) == "si" then
					local copia = {}
					for k, v in pairs(r) do copia[k] = v end
					copia.desollable, copia.desollableSeguro, copia.porConfirmar = true, true, false
					return copia
				end
				return r
			end
			return Ap.Info(npc)
		end
	end
	if base.Desollables then
		AD.Desollables = function()
			local b = base.Desollables() or {}
			local extra = Ap.Desollables()
			if #extra == 0 then return b end
			local out, ya = {}, {}
			for i, v in ipairs(b) do out[i] = v ya[v.id] = true end
			for _, v in ipairs(extra) do if not ya[v.id] then out[#out + 1] = v end end
			return out
		end
		-- 1.5.4: las bestias por confirmar (las del paquete, campo 10 = 2, y las que viste),
		-- sin las que ya se sabe que se desuellan.
		AD.DesollablesPorConfirmar = function()
			local ya, out = {}, {}
			for _, v in ipairs(AD.Desollables() or {}) do ya[v.id] = true end
			local function sumar(l)
				for _, v in ipairs(l or {}) do
					-- (1.5.5: sin las que no se dejaron desollar)
					if not ya[v.id] and Ap.EsDesollable(v.id) ~= "no" then
						ya[v.id] = true
						v.porConfirmar = true
						out[#out + 1] = v
					end
				end
			end
			if base.DesollablesPorConfirmar then sumar(base.DesollablesPorConfirmar()) end
			sumar(Ap.PorConfirmar())
			return out
		end
	end

	AD.DeLoAprendido = function(tipo, id, campo)
		id = tonumber(id)
		if not id then return nil end
		if campo == "nombre" then
			if tipo == "pnj" then return Ap.Nombre(id) end
			return nil
		end
		if tipo == "mision" and campo == nil then return Ap.Mision(id) end
		if (tipo == "pnj" or tipo == "objeto_mundo") and campo == "lugares" then
			return Ap.Lugares(tipo == "pnj" and id or -id)
		end
		return nil -- ("mazmorra", "jefes": dentro de instancias Alfa no aprende)
	end

	if base.Mision then
		AD.Mision = function(qid)
			local r = base.Mision(qid)
			if r then
				local m = Ap.Datos().m[tonumber(qid) or 0]
				if type(m) ~= "table" then return r end
				if m.x and not r.xp then r.xp = m.x end
				-- 1.4.9 (C6): lo que las bases no dicen de quién la da (o la recibe),
				-- de lo aprendido; en una copia (el registro de las bases no cambia).
				local sinDa = #(r.inicio or {}) == 0 and #(r.conObjeto or {}) == 0
				local sinRecibe = #(r.fin or {}) == 0
				-- 1.7.2 (25): y qué hay que matar o juntar en una de Forever, si tú ya lo sabes.
				if type(m.ob) == "table" and #m.ob == #(r.objetivos or {}) and Ap.SinSaber(r.objetivos) and not Ap.SinSaber(m.ob) then
					local c = {}
					for k, v in pairs(r) do c[k] = v end
					r, c.objetivos = c, { unpack(m.ob) }
				end
				-- 1.8.1 (punto 9): y lo que viste que da y las bases no dicen (Forever lo cambió)
				if (type(m.rw) == "table" and m.rw[1]) or (type(m.ch) == "table" and m.ch[1]) then
					local c = {}
					for k, v in pairs(r) do c[k] = v end
					local rw, ch = {}, {}
					for i, x in ipairs(r.recompensas or {}) do rw[i] = x end
					for i, x in ipairs(r.elegir or {}) do ch[i] = x end
					for _, x in ipairs(Ap.ConCuantos(m.rw)) do rw[#rw + 1] = x end
					for _, x in ipairs(Ap.ConCuantos(m.ch)) do ch[#ch + 1] = x end
					r, c.recompensas, c.elegir = c, rw, ch
				end
				if (sinDa and (m.d or m.i or m.l)) or (sinRecibe and m.r) then
					local c = {}
					for k, v in pairs(r) do c[k] = v end
					c.aprendido = {}
					if sinDa and m.d then c.inicio, c.aprendido.inicio = { m.d }, true end
					if sinDa and not m.d and m.i then c.conObjeto, c.aprendido.conObjeto = { m.i }, true end
					if sinDa and m.l then c.lugarInicio = lugarDeTabla(m.l) end
					if sinRecibe and m.r then c.fin, c.aprendido.fin = { m.r }, true end
					return c
				end
				return r
			end
			return Ap.Mision(qid)
		end
	end
	if base.Mundo then
		AD.Mundo = function(ref)
			local r = base.Mundo(ref)
			if type(r) == "table" and #r > 0 then
				-- 1.4.9 (C7): más los lugares aprendidos que las bases no tienen
				-- (lejos de todos los suyos): Forever lo movió o lo puso en otro lado.
				ref = tonumber(ref)
				local d = Ap.Datos()
				local a = ref and (ref > 0 and d.p[ref] or d.o[-ref])
				if type(a) ~= "table" or not a[1] then return r end
				local extra
				for i = 1, #a do
					local p = a[i]
					local cerca = false
					for _, b in ipairs(r) do
						if b.c == p[1] and sqrt((b.wx - p[2]) ^ 2 + (b.wy - p[3]) ^ 2) <= (tonumber(b.r) or 0) + Ap.LEJOS then cerca = true break end
					end
					if not cerca then
						extra = extra or {}
						extra[#extra + 1] = { c = p[1], wx = p[2], wy = p[3], r = Ap.JUNTOS, fuente = "aprendido" }
					end
				end
				if not extra then return r end
				-- 1.5.5 (lo del juego gana): lo que viste en Forever va primero; y si las bases lo
				-- ponen en un solo lugar (un PNJ único) y tú lo encontraste en otro, Forever lo movió:
				-- su lugar de las bases ya no cuenta.
				local out = {}
				for _, v in ipairs(extra) do out[#out + 1] = v end
				if ref > 0 and #r == 1 then return out end
				for _, v in ipairs(r) do out[#out + 1] = v end
				return out
			end
			local l = Ap.Lugares(ref)
			if #l > 0 then return l end
			return r or {}
		end
	end
	local function conAprendido(f, ref)
		return function(id)
			local r = f and f(id)
			id = tonumber(id)
			if not id or id <= 0 then return r end
			local ix = indicesAprendidos()
			local k = ref(id)
			if not r then
				local lugares = Ap.Lugares(k)
				local da, recibe = ix.da[k], ix.recibe[k]
				if #lugares == 0 and not da and not recibe then return nil end
				local out = {}
				for _, p in ipairs(lugares) do
					local ui, x, y
					if AD.EnMapa then ui, x, y = AD.EnMapa(p.c, p.wx, p.wy) end
					if ui then out[#out + 1] = { map = ui, x = x, y = y, r = p.r } end
				end
				r = { id = id, lugares = out, mundo = lugares, da = {}, recibe = {}, fuente = "aprendido" }
			end
			-- (las bases arman el registro con los lugares aprendidos de AD.Mundo)
			local m1 = type(r.mundo) == "table" and r.mundo[1]
			if type(m1) == "table" and m1.fuente == "aprendido" then r.fuente = "aprendido" end
			agregarSin(r.da, ix.da[k] or {})
			agregarSin(r.recibe, ix.recibe[k] or {})
			if k > 0 then
				r.nombre = r.nombre or Ap.Nombre(k)
				local roles = Ap.Roles(k)
				if next(roles) then r.roles = roles end
			end
			return r
		end
	end
	AD.Pnj = conAprendido(base.Pnj, function(id) return id end)
	AD.ObjetoMundo = conAprendido(base.ObjetoMundo, function(id) return -id end)

	AD.ConRol = function(rol)
		local r = base.ConRol and base.ConRol(rol) or {}
		local ix = indicesAprendidos()
		local extra = {}
		if rol == "da" or rol == "recibe" then
			for ref in pairs(ix[rol]) do if ref > 0 then extra[#extra + 1] = ref end end
		else
			for _, id in ipairs(ix.roles[rol] or {}) do extra[#extra + 1] = id end
		end
		agregarSin(r, extra)
		sort(r)
		return r
	end
	AD.Siguientes = function(qid)
		local r = base.Siguientes and base.Siguientes(qid) or {}
		return agregarSin(r, indicesAprendidos().siguientes[tonumber(qid) or 0] or {})
	end
	AD.ObjetivosDeObjeto = function(item)
		local r = base.ObjetivosDeObjeto and base.ObjetivosDeObjeto(item) or {}
		return agregarSin(r, indicesAprendidos().objeto[tonumber(item) or 0] or {})
	end
	AD.ObjetivosDePnj = function(id)
		local r = base.ObjetivosDePnj and base.ObjetivosDePnj(id) or {}
		return agregarSin(r, indicesAprendidos().pnj[tonumber(id) or 0] or {})
	end
	-- 1.7.2 (26): la lista de misiones, con las aprendidas: de ahí salen el color del mapa, «Tu ruta» y la Enciclopedia.
	-- (una lista aparte: la de las bases es de solo lectura; se rehace cuando se aprende otra)
	local conMias, deMias, deBases
	local function idsConLoAprendido(l)
		local mias = Ap.IdsMisiones()
		if #mias == 0 then return l end
		if conMias and deMias == mias and deBases == l then return conMias end
		local out = {}
		for i = 1, #l do out[i] = l[i] end
		for _, q in ipairs(mias) do out[#out + 1] = q end
		sort(out)
		conMias, deMias, deBases = out, mias, l
		return out
	end
	if base.Ids then
		AD.Ids = function(tipo)
			local l = base.Ids(tipo)
			return tipo == "misiones" and idsConLoAprendido(l) or l
		end
	end
	if base.Cada then
		AD.Cada = function(tipo, fn, campo)
			if tipo ~= "misiones" or campo ~= nil or type(fn) ~= "function" then return base.Cada(tipo, fn, campo) end
			local paro
			base.Cada(tipo, function(q) paro = fn(q) == true return paro end)
			if paro or not AD.Listo() then return end
			for _, q in ipairs(Ap.IdsMisiones()) do if fn(q) == true then return end end
		end
	end
	-- 1.4.8 (R18): los índices nuevos de las bases, con lo aprendido.
	AD.DaMisiones = function(ref)
		local r = base.DaMisiones and base.DaMisiones(ref) or {}
		return agregarSin(r, indicesAprendidos().da[tonumber(ref) or 0] or {})
	end
	AD.RecibeMisiones = function(ref)
		local r = base.RecibeMisiones and base.RecibeMisiones(ref) or {}
		return agregarSin(r, indicesAprendidos().recibe[tonumber(ref) or 0] or {})
	end
	AD.PideObjeto = function(item)
		local r = base.PideObjeto and base.PideObjeto(item) or {}
		return agregarSin(r, indicesAprendidos().objeto[tonumber(item) or 0] or {})
	end

	-- El botín aprendido: % = veces que salió / veces que se abrió.
	local function botinDe(ref)
		local b = Ap.BotinJunto(ref) -- (1.7.2: lo tuyo y lo de tu hermandad, AprendeBotin.lua)
		if not b then return nil end
		local out = {}
		for item, n in pairs(b.n) do
			if not (b.solo and b.solo[item]) then out[#out + 1] = { id = item, pct = floor(n * 1000 / b.k + 0.5) / 10, fuente = "aprendido" } end
		end
		if #out == 0 then return nil end
		sort(out, function(a, c) if a.pct ~= c.pct then return a.pct > c.pct end return a.id < c.id end)
		return out
	end
	Ap.BotinDe = botinDe

	-- 1.5.5 (lo del juego gana): lo que viste caer en Forever se junta con lo de las bases. Lo
	-- que ellas no traen (Forever lo agregó) se suma; y con Ap.BOTIN_SEGURO aperturas o más, tu %
	-- manda sobre el suyo. Con menos, el de las bases (unas pocas aperturas mienten mucho).
	-- Lo de las bases nunca cambia: se da una copia (fuente = "aprendido" en lo que viene de ti).
	Ap.BOTIN_SEGURO = 10
	-- (1.7.2: Ap.BotinPorObjeto vive en AprendeBotin.lua, con lo de tu hermandad)
	-- lista = { { id, pct }, ... }; visto = { [id] = { pct, k } } -> copia con lo aprendido | nil (nada cambia)
	local function juntarBotin(lista, visto)
		if not visto or not next(visto) then return nil end
		local out, ya, cambio = {}, {}, false
		for i, p in ipairs(lista or {}) do
			local v = visto[p.id]
			ya[p.id] = true
			local pb = tonumber(p.pct) or 0
			-- (un % negativo de las bases es «solo con la misión»: se respeta el signo)
			if v and v.k >= Ap.BOTIN_SEGURO and v.pct ~= math.abs(pb) then
				local c = {}
				for k, x in pairs(p) do c[k] = x end
				c.pct = pb < 0 and -v.pct or v.pct
				c.antes = math.abs(pb) -- (1.9.5: lo de las bases, para lo que solo cae con la misión: Alfa_Rutas/Rinde.lua)
				c.fuente = "aprendido"
				out[i] = c
				cambio = true
			else
				out[i] = p
			end
		end
		for id, v in pairs(visto) do
			if not ya[id] and v.pct > 0 and not v.solo then -- (1.7.2: solo = lo dijo una sola persona y no tú)
				out[#out + 1] = { id = id, pct = v.pct, fuente = "aprendido" }
				cambio = true
			end
		end
		if not cambio then return nil end
		sort(out, function(a, c)
			local pa, pc = math.abs(a.pct or 0), math.abs(c.pct or 0)
			if pa ~= pc then return pa > pc end
			return a.id < c.id
		end)
		return out
	end
	-- Las fuentes de un objeto (AD.Fuentes / AD.FuentesDe) con lo que viste caer.
	local function fuentesConLoVisto(r, item)
		if type(r) ~= "table" then return r end
		local l = Ap.BotinPorObjeto()[tonumber(item) or 0]
		if not l then return r end
		local pnj, obj = {}, {}
		for ref, v in pairs(l) do
			if ref > 0 then pnj[ref] = v else obj[-ref] = v end
		end
		local np, no = juntarBotin(r.pnj, pnj), juntarBotin(r.obj, obj)
		if not (np or no) then return r end
		local c = {}
		for k, x in pairs(r) do c[k] = x end
		c.pnj, c.obj = np or r.pnj, no or r.obj
		c.conAprendido = true
		return c
	end
	Ap.FuentesConLoVisto = fuentesConLoVisto
	AD.Botin = function(npcId)
		local r = base.Botin and base.Botin(npcId)
		npcId = tonumber(npcId)
		if r then
			local b = Ap.BotinJunto(npcId)
			if not b then return r end
			local visto = {}
			for item, n in pairs(b.n) do
				visto[item] = { pct = floor(n * 1000 / b.k + 0.5) / 10, k = b.k, solo = b.solo and b.solo[item] }
			end
			return juntarBotin(r, visto) or r
		end
		return npcId and botinDe(npcId) or nil
	end
	if base.FuentesDe then
		-- 1.8.1 (punto 9): con las misiones que viste que lo dan (Ap.RecompensasDe); un objeto de Forever que el
		-- catálogo no trae sale solo con ellas (fuente = "aprendido"). aprendidas = { [qid] = true }: las que dijo el juego.
		local function conMisiones(r, item)
			local a = Ap.RecompensasDe(item)
			if #a.mision == 0 and #a.elegir == 0 then return r end
			local c = { aprendidas = {} }
			if type(r) == "table" then for k, v in pairs(r) do c[k] = v end
			else c.pnj, c.obj, c.vende, c.dentro, c.fabrica, c.pesca, c.fuente = {}, {}, {}, {}, {}, {}, "aprendido" end
			local mision, elegir, ya = {}, {}, {}
			for _, q in ipairs(c.mision or {}) do mision[#mision + 1] = q ya[q] = true end
			for _, q in ipairs(c.elegir or {}) do elegir[#elegir + 1] = q ya[q] = true end
			for _, q in ipairs(a.mision) do if not ya[q] then mision[#mision + 1] = q c.aprendidas[q], ya[q] = true, true end end
			for _, q in ipairs(a.elegir) do if not ya[q] then elegir[#elegir + 1] = q c.aprendidas[q], ya[q] = true, true end end
			c.mision, c.elegir = mision, elegir
			return c
		end
		AD.FuentesDe = function(item)
			return conMisiones(fuentesConLoVisto(base.FuentesDe(item), item), item)
		end
	end
	AD.Fuentes = function(item)
		local r = base.Fuentes and base.Fuentes(item)
		if r then return fuentesConLoVisto(r, item) end
		item = tonumber(item)
		if not item then return nil end
		local out = { pnj = {}, obj = {}, vende = {}, fuente = "aprendido" }
		for ref, v in pairs(Ap.BotinPorObjeto()[item] or {}) do
			if not v.solo then
				if ref > 0 then out.pnj[#out.pnj + 1] = { id = ref, pct = v.pct } else out.obj[#out.obj + 1] = { id = -ref, pct = v.pct } end
			end
		end
		if #out.pnj == 0 and #out.obj == 0 then return nil end
		return out
	end
	-- 1.5.5 (H2): lo que viste vender a cada comerciante en Forever se suma a lo de las bases.
	AD.Vende = function(npcId)
		local r = base.Vende and base.Vende(npcId)
		local l = Ap.VendeDe(npcId)
		if #l == 0 then return r end
		local out, ya = {}, {}
		for i, v in ipairs(type(r) == "table" and r or {}) do out[i] = v if type(v) == "table" then ya[v.id] = true end end
		for _, i in ipairs(l) do
			if not ya[i] then out[#out + 1] = { id = i, maximo = 0, fuente = "aprendido" } end
		end
		return out
	end
	if base.VendedoresDe then
		AD.VendedoresDe = function(item)
			local r = base.VendedoresDe(item) or {}
			local extra = Ap.VendedoresDe(item)
			if #extra == 0 then return r end
			local out = {}
			for i, v in ipairs(r) do out[i] = v end
			return agregarSin(out, extra)
		end
	end
	AD.Olvidar = function(...)
		idx = nil
		if base.Olvidar then return base.Olvidar(...) end
	end
end
Ap.Envolver = envolver
envolver()

---------------------------------------------------------------------------
-- Los eventos (cada uno protegido: un error aquí no corta a nadie)
---------------------------------------------------------------------------
local function oir(ev, fn)
	if N.Evento then N.Evento(ev, function(...) pcall(fn, ...) end) end
end
oir("QUEST_DETAIL", function(_, item) Ap.AlDetalle(nil, item) end)
oir("QUEST_ACCEPTED", function(_, a, b) Ap.AlAceptar(nil, a, b) end)
oir("QUEST_PROGRESS", function() Ap.AlProgreso() end)
oir("QUEST_COMPLETE", function() Ap.AlCompletar() end)
oir("QUEST_TURNED_IN", function(_, q, x, o) Ap.AlEntregar(nil, q, x, o) end)
oir("LOOT_OPENED", function() Ap.AlBotin() end)
-- 1.5.9: con «Botín rápido» (de fábrica), al abrirse la ventana ya no queda nada que leer: se lee antes.
oir("LOOT_READY", function() Ap.AlBotin() end)
oir("UI_ERROR_MESSAGE", function(_, tipo, mensaje) Ap.AlError(nil, tipo, mensaje) end) -- 1.5.5
-- 1.5.3: tu hechizo de Desuello (solo los del jugador: N.DeUnidad).
if N.DeUnidad then
	N.DeUnidad("UNIT_SPELLCAST_SUCCEEDED", "player", function(_, unidad, cast, spell) pcall(Ap.AlLanzar, nil, unidad, cast, spell) end)
end
-- 1.5.0 (O51): tu objetivo y el ratón, por el oído común (N.AlVerUnidad; sin placas, como antes).
if N.AlVerUnidad then
	N.AlVerUnidad("nucleo.aprende", function(unit) Ap.AlVerUnidad(unit) end, { placa = false, enCombate = true })
end
-- 1.5.5 (H2): su papel y lo que vende; lo que el juego no tenía listo al abrir llega con
-- MERCHANT_UPDATE (como Comercio/Precios.lua): se vuelve a leer, una vez por ráfaga.
local conComerciante = false
oir("MERCHANT_SHOW", function() conComerciante = true Ap.AlComerciante() end)
oir("MERCHANT_CLOSED", function() conComerciante = false end)
oir("MERCHANT_UPDATE", function()
	if conComerciante and N.UnaSiNo then
		N.UnaSiNo("nucleo.aprende.comerciante", 0.5, function() if conComerciante then pcall(Ap.AlComerciante) end end)
	end
end)
oir("TRAINER_SHOW", function() Ap.AlPapel("i") end)
oir("BANKFRAME_OPENED", function() Ap.AlPapel("b") end)
oir("TAXIMAP_OPENED", function() Ap.AlPapel("g") end)
oir("CONFIRM_BINDER", function() Ap.AlPapel("p") end)
oir("GOSSIP_SHOW", function() Ap.AlHablar() end)      -- 1.4.9 (C7)
oir("QUEST_GREETING", function() Ap.AlHablar() end)   -- 1.4.9 (C7)
oir("GOSSIP_SHOW", function() Ap.AlOferta() end)      -- 1.7.2 (26)
oir("QUEST_GREETING", function() Ap.AlOferta(true) end)
-- 1.5.6 (F1): el registro de misiones (al entrar, al cambiar de zona y con cada
-- misión que entra o sale) y el avance de sus objetivos (una mirada por ráfaga).
local function revisarRegistroPronto(seg)
	if N.UnaSiNo then N.UnaSiNo("nucleo.aprende.registroPronto", seg or 2, function() pcall(Ap.RevisarRegistro) end, { fueraDeCombate = true }) end
end
oir("PLAYER_ENTERING_WORLD", function() revisarRegistroPronto(12) end)
oir("ZONE_CHANGED_NEW_AREA", function() revisarRegistroPronto(4) end)
oir("QUEST_ACCEPTED", function() revisarRegistroPronto(2) end)
oir("QUEST_REMOVED", function() revisarRegistroPronto(2) end)
oir("PARTY_KILL", function(_, quien, guid) Ap.AlMatar(nil, quien, guid) end)
oir("CHAT_MSG_LOOT", function(_, texto) Ap.AlRecibir(nil, texto) end)
local function avancePronto()
	if nSeguidas > 0 and N.UnaSiNo then N.UnaSiNo("nucleo.aprende.avance", 0.4, function() pcall(Ap.RevisarAvance) end) end
end
oir("QUEST_LOG_UPDATE", avancePronto)
oir("QUEST_WATCH_UPDATE", avancePronto)
if N.AlConectar then N.AlConectar(function() pcall(Ap.Podar) pcall(Ap.PodarBotin) end) end
