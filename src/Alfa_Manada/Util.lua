-- Alfa - La Jauría: piezas comunes del módulo (nombres, posiciones,
-- distancias, tiempos, susurros e invitaciones). toxic3000 / La Jauría. GPL-3.0.
--
-- Nombres en Forever: los personajes llevan apellido ("Ana Smith"). Los
-- remitentes de los mensajes de addon llegan como "Ana Smith" (o con
-- "-Reino" si son de otro reino), y la lista de la hermandad puede traerlos
-- con el reino ("Ana Smith-CAMWOWUS1Realm2PvP") o con guion ("Ana-Smith").
-- U.Clave los deja en una sola forma para compararlos: sin el reino cuando
-- es el propio o uno de los reinos numerados de Forever, en minúsculas y con
-- un solo espacio entre las partes (de dónde viene la idea: CREDITOS.md).
--
-- Toda llamada al juego se comprueba antes y lo que llega "secreto" (en
-- combate o en mazmorras) se trata como desconocido.

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)

M.ID = "manada"
M.L = L

local U = {}
M.U = U

local type, tonumber, tostring, pcall = type, tonumber, tostring, pcall
local floor, sqrt = math.floor, math.sqrt

---------------------------------------------------------------------------
-- Valores secretos
---------------------------------------------------------------------------

function U.Secreto(v)
	return type(v) ~= "nil" and issecretvalue ~= nil and issecretvalue(v) and true or false
end

-- El valor, o nil si es secreto.
function U.Leer(v)
	if U.Secreto(v) then return nil end
	return v
end

-- Un número legible, o nil.
local function numero(v)
	v = U.Leer(v)
	return type(v) == "number" and v or nil
end
U.Numero = numero

-- Un texto legible no vacío, o nil.
local function texto(v)
	v = U.Leer(v)
	return type(v) == "string" and v ~= "" and v or nil
end
U.Texto = texto

-- (1.3.1) Hasta `n` letras de `s`, sin partir una letra de varios bytes (una
-- con acento, la cirílica, la china...): cortar por bytes dejaba un pedazo
-- suelto al final y la letra salía rota.
function U.Cortar(s, n)
	if type(s) ~= "string" then return s end
	n = tonumber(n) or 0
	if #s <= n then return s end
	local out, k = {}, 0
	for c in s:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
		k = k + 1
		if k > n then break end
		out[k] = c
	end
	return table.concat(out)
end

-- (1.3.1) Olvida de `t` (clave -> GetTime) lo que tiene más de `edad`
-- segundos: los frenos por persona no crecen sin fin.
-- (1.4.4) Con `campo`, cada entrada es una tabla y su hora va en x[campo]
-- (U.Podar(piden, BUSCAR, nil, "at")): sin él, una tabla se borraba siempre.
function U.Podar(t, edad, ahora, campo)
	if type(t) ~= "table" then return end
	ahora = ahora or (GetTime and GetTime() or 0)
	for k, x in pairs(t) do
		local at = x
		if campo then at = type(x) == "table" and x[campo] or nil end
		if type(at) ~= "number" or ahora - at > edad then t[k] = nil end
	end
end

---------------------------------------------------------------------------
-- Nombres
---------------------------------------------------------------------------

local miReinoCache
local function miReino()
	if miReinoCache then return miReinoCache end
	local r
	if GetNormalizedRealmName then
		local ok, v = pcall(GetNormalizedRealmName)
		if ok then r = texto(v) end
	end
	if not r and GetRealmName then
		local ok, v = pcall(GetRealmName)
		if ok then r = texto(v) end
	end
	if not r then return "" end
	miReinoCache = (r:gsub("[%s%-']", "")):lower()
	return miReinoCache
end

-- Si el cliente usa apellidos (Forever): el nombre completo del jugador
-- tiene un espacio.
local conApellidos
local function usaApellidos()
	if conApellidos ~= nil then return conApellidos end
	local C = N.Cliente
	local ok, full = pcall(C.NombreCompleto, "player")
	full = ok and texto(full) or nil
	if not full then return false end
	conApellidos = full:find(" ", 1, true) ~= nil
	return conApellidos
end

-- Quita "-Reino" cuando el reino es el propio o uno de Forever.
local function sinReino(nombre)
	local base, sufijo = nombre:match("^(.-)%-([^%-%s]+)$")
	if base and base ~= "" then
		local s = sufijo:lower():gsub("'", "")
		if s:find("^camwow") or s == miReino() then return base end
	end
	return nombre
end

-- La forma de comparar un nombre: "ana smith". nil si no se puede leer.
function U.Clave(nombre)
	nombre = texto(nombre)
	if not nombre then return nil end
	local n = sinReino(nombre)
	n = n:gsub("[%s%-]+", " "):gsub("^ ", ""):gsub(" $", "")
	if n == "" then return nil end
	return n:lower()
end

-- El nombre para mostrar: sin el reino propio, y "Ana Smith" aunque llegue
-- como "Ana-Smith" en Forever.
function U.Mostrar(nombre)
	nombre = texto(nombre)
	if not nombre then return "?" end
	local n = sinReino(nombre)
	if usaApellidos() and not n:find(" ", 1, true) then n = n:gsub("%-", " ") end
	return n
end

-- El nombre para susurrar o invitar: como lo da el juego, sin el reino
-- propio (Ambiguate "none").
function U.Destino(nombre)
	nombre = texto(nombre)
	if not nombre then return nil end
	if Ambiguate then
		local ok, v = pcall(Ambiguate, nombre, "none")
		if ok and texto(v) then return v end
	end
	return nombre
end

-- Para comparar textos sin mayúsculas ni acentos ("La Jauría" = "la jauria").
local ACENTOS = {
	["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u", ["ü"] = "u", ["ñ"] = "n",
	["Á"] = "a", ["É"] = "e", ["Í"] = "i", ["Ó"] = "o", ["Ú"] = "u", ["Ü"] = "u", ["Ñ"] = "n",
}
function U.Plegar(s)
	s = texto(s)
	if not s then return "" end
	s = s:gsub("[\195][\128-\191]", function(c) return ACENTOS[c] or c end)
	return (s:lower():gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""))
end

-- En mayúsculas, también las letras con acento ("Lo más cerca" -> "LO MÁS
-- CERCA"): string.upper solo cambia las de ASCII.
function U.Mayus(s)
	s = tostring(s or ""):upper()
	return (s:gsub("\195([\160-\190])", function(c)
		local b = c:byte()
		if b == 183 then return "\195" .. c end -- ÷
		return "\195" .. string.char(b - 32)
	end))
end

-- Mi propia clave.
function U.MiClave()
	local C = N.Cliente
	local ok, full = pcall(C.NombreCompleto, "player")
	full = ok and texto(full) or nil
	if not full and UnitName then
		local ok2, n = pcall(UnitName, "player")
		full = ok2 and texto(n) or nil
	end
	return U.Clave(full)
end

---------------------------------------------------------------------------
-- Clases
---------------------------------------------------------------------------

-- El color de una clase ("WARRIOR"), legible sobre la ventana: r, g, b.
function U.ColorClase(file)
	local T = N.Kit
	local r, g, b
	if type(file) == "string" and file ~= "" then
		local ok, cr, cg, cb = pcall(T.ColorClase, file)
		if ok and type(cr) == "number" then r, g, b = cr, cg, cb end
	end
	if not r then return 0.85, 0.85, 0.85 end
	return r, g, b
end

-- El mismo color, ajustado para leerse como texto.
function U.ColorTexto(file)
	local r, g, b = U.ColorClase(file)
	local T = N.Kit
	local ok, lr, lg, lb = pcall(T.Legible, r, g, b)
	if ok and type(lr) == "number" then return lr, lg, lb end
	return r, g, b
end

-- El nombre de la clase en el idioma del cliente.
function U.NombreClase(file)
	if type(file) ~= "string" or file == "" then return nil end
	local t = LOCALIZED_CLASS_NAMES_MALE
	if type(t) == "table" and type(t[file]) == "string" then return t[file] end
	return nil
end

---------------------------------------------------------------------------
-- Mapas y posiciones (x, y en 0-100, como Alfa.Nav)
---------------------------------------------------------------------------

local ZONA = 3 -- Enum.UIMapType.Zone

-- La zona (no la cueva ni el pueblo) de un mapa.
-- La zona y el nombre de un mapa no cambian: se guardan la primera vez
-- (La Jauría los pide por persona cada pocos segundos; 1.2.0).
local zonaDe, nombreDe = {}, {}

function U.ZonaDe(map)
	if type(map) ~= "number" or not (C_Map and C_Map.GetMapInfo) then return map end
	local ya = zonaDe[map]
	if ya then return ya end
	local pedido = map
	for _ = 1, 12 do
		local ok, info = pcall(C_Map.GetMapInfo, map)
		if not ok or type(info) ~= "table" then break end
		local t = numero(info.mapType) or ZONA
		local parent = numero(info.parentMapID)
		if t <= ZONA or not parent or parent == 0 then break end
		map = parent
	end
	zonaDe[pedido] = map
	return map
end

function U.NombreMapa(map)
	if type(map) ~= "number" then return nil end
	local ya = nombreDe[map]
	if ya then return ya end
	local C = N.Cliente
	local ok, name = pcall(C.NombreMapa, map)
	if ok and texto(name) then
		nombreDe[map] = name
		return name
	end
	return nil
end

-- 1.4.3 (16): lo social de La Jauría (la Red, avisarme cuando se conecte, la
-- vuelta del reloj) no corre en una banda ni en un combate grande (Núcleo,
-- Sistema.lua). -> true, motivo | false
function U.SocialEnPausa()
	if type(N.SocialEnPausa) ~= "function" then return false end
	local ok, si, motivo = pcall(N.SocialEnPausa)
	if not ok then return false end
	return si and true or false, motivo
end

function U.EnInstancia()
	if not IsInInstance then return false end
	local ok, dentro = pcall(IsInInstance)
	if not ok then return false end
	dentro = U.Leer(dentro)
	return dentro and true or false
end

-- Dónde estoy: map, x, y (0-100); nil en instancias o si el juego no lo da.
function U.MiPosicion()
	if U.EnInstancia() then return nil end
	local C = N.Cliente
	local ok, map, x, y = pcall(C.PosicionEnMapa)
	if not ok then return nil end
	map, x, y = numero(map), numero(x), numero(y)
	if not (map and x and y) then return nil end
	return map, x, y
end

-- Dónde está una unidad del grupo (el juego solo lo da para tu grupo).
function U.PosUnidad(unit)
	local C = N.Cliente
	local ok, map, x, y = pcall(C.PosicionUnidad, unit)
	if not ok then return nil end
	map, x, y = numero(map), numero(x), numero(y)
	if not (map and x and y) then return nil end
	return map, x, y
end

-- Un punto del mapa en yardas del mundo: continente, wx, wy.
function U.AlMundo(map, x, y)
	if not (map and x and y) then return nil end
	local C = N.Cliente
	local ok, c, wx, wy = pcall(C.MapaAMundo, map, x, y)
	if not ok then return nil end
	c, wx, wy = numero(c), numero(wx), numero(wy)
	if not (c and wx and wy) then return nil end
	return c, wx, wy
end

-- Yardas de mí a un punto; nil si no se puede medir (otro continente, sin
-- posición). La segunda respuesta dice "otro" cuando está en otro continente.
-- Mi punto en el mundo, una vez por cuadro (una lista larga mide muchas
-- distancias seguidas).
local yo = { t = -1 }
local function miMundo()
	local t = U.Ahora()
	if yo.t ~= t then
		yo.t = t
		local m, mx, my = U.MiPosicion()
		yo.c, yo.wx, yo.wy = nil, nil, nil
		if m then yo.c, yo.wx, yo.wy = U.AlMundo(m, mx, my) end
	end
	return yo.c, yo.wx, yo.wy
end

function U.Distancia(map, x, y)
	local c2, wx2, wy2 = U.AlMundo(map, x, y)
	if not c2 then return nil end
	local c1, wx1, wy1 = miMundo()
	if not c1 then return nil end
	if c1 ~= c2 then return nil, "otro" end
	local dx, dy = wx2 - wx1, wy2 - wy1
	return sqrt(dx * dx + dy * dy)
end

-- "230 yd" (o metros, según el ajuste del motor).
function U.TextoDistancia(yd)
	if type(yd) ~= "number" then return nil end
	local ok, s = pcall(N.Viaje.Distancia, yd)
	if ok and type(s) == "string" then return s end
	return ("%d yd"):format(floor(yd + 0.5))
end

---------------------------------------------------------------------------
-- Tiempos
---------------------------------------------------------------------------

function U.Ahora()
	return GetTime and GetTime() or 0
end

-- Segundos del servidor (sirve entre sesiones).
function U.Reloj()
	local C = N.Cliente
	local ok, t = pcall(C.Ahora)
	if ok and type(t) == "number" then return t end
	return time and time() or 0
end

-- "ahora", "hace 12 s", "hace 3 min", "hace 2 h", "hace 4 días".
function U.Hace(seg)
	seg = tonumber(seg)
	if not seg then return nil end
	if seg < 5 then return L["ahora"] end
	if seg < 60 then return L["hace %d s"]:format(floor(seg)) end
	if seg < 3600 then return L["hace %d min"]:format(floor(seg / 60)) end
	if seg < 86400 then return L["hace %d h"]:format(floor(seg / 3600)) end
	local d = floor(seg / 86400)
	if d == 1 then return L["hace 1 día"] end
	return L["hace %d días"]:format(d)
end

---------------------------------------------------------------------------
-- Hermandad
---------------------------------------------------------------------------

function U.EnHermandad()
	if not IsInGuild then return false end
	local ok, v = pcall(IsInGuild)
	return ok and U.Leer(v) and true or false
end

function U.NombreHermandad()
	if not (U.EnHermandad() and GetGuildInfo) then return nil end
	local ok, name = pcall(GetGuildInfo, "player")
	return ok and texto(name) or nil
end

-- Si estoy en la hermandad del clan (Clan.lua: hermandad).
function U.EnElClan()
	local mine = U.NombreHermandad()
	local clan = M.Clan and M.Clan.hermandad
	return mine ~= nil and type(clan) == "string" and U.Plegar(mine) == U.Plegar(clan)
end

-- Un texto del clan en el idioma del cliente (Clan.lua: en).
function U.TextoClan(campo)
	local c = M.Clan or {}
	if not N.espanol and type(c.en) == "table" and c.en[campo] ~= nil then return c.en[campo] end
	return c[campo]
end

---------------------------------------------------------------------------
-- Cuenta
---------------------------------------------------------------------------

-- Las cuentas de prueba (y las restringidas) no pueden enviar mensajes de
-- addon ni usar canales propios.
function U.CuentaDePrueba()
	for _, fn in ipairs({ IsTrialAccount or false, IsVeteranTrialAccount or false, IsRestrictedAccount or false }) do
		if fn then
			local ok, v = pcall(fn)
			if ok and U.Leer(v) then return true end
		end
	end
	return false
end

---------------------------------------------------------------------------
-- Susurrar e invitar (siempre por un clic de quien juega)
---------------------------------------------------------------------------

-- Abre el cuadro de chat con un susurro a `nombre` y, si se da, el texto ya
-- escrito: quien juega lo lee y lo envía con Intro. Nunca se envía solo.
function U.Susurrar(nombre, mensaje)
	local destino = U.Destino(nombre)
	if not destino then return false end
	-- Solo se abre el cuadro con "/w nombre texto" (1.2.0): el propio cuadro
	-- lo convierte en susurro. Alfa ya no toca sus atributos (SetChatType,
	-- SetTellTarget), que quedaban marcados y podían bloquear después un
	-- /cast o /target escrito ahí en combate.
	local texto = "/w " .. destino .. " " .. (mensaje or "")
	-- 1.7.7 (mejora 9): una sola forma de dejar algo en tu caja del chat (N.AbrirChat, motor/Alfa/Base/Varios.lua)
	return N.AbrirChat and N.AbrirChat(texto) or false
end

function U.Invitar(nombre)
	local destino = U.Destino(nombre)
	if not destino then return false end
	if C_PartyInfo and C_PartyInfo.InviteUnit then
		return pcall(C_PartyInfo.InviteUnit, destino) and true or false
	end
	if InviteUnit then return pcall(InviteUnit, destino) and true or false end
	return false
end

-- Si alguien (por nombre) ya está en mi grupo.
function U.EnMiGrupo(nombre)
	local destino = U.Destino(nombre)
	if not destino then return false end
	for _, fn in ipairs({ UnitInParty or false, UnitInRaid or false }) do
		if fn then
			local ok, v = pcall(fn, destino)
			v = ok and U.Leer(v) or nil
			if v then return true end
		end
	end
	return false
end

-- Avisos en el chat con el prefijo de Alfa.
function U.Decir(...)
	N.Imprimir(...)
end

---------------------------------------------------------------------------
-- 1.3.9 (93): los avisos de La Jauría, con un solo estilo y sin duplicados.
-- Todos los archivos de La Jauría pasan por aquí: la firma de la manada
-- (Kit/Firmas.lua: su color, su ícono chico y su sonido), su ícono si no
-- trae otro, y el mismo mensaje (título y texto) no sale dos veces en
-- REPETIDO segundos, ni si otro canal (Lya, un anuncio) acaba de decirlo.
--   U.Aviso(o) -> lo que da K.Aviso, o nil si era repetido
--   U.AvisosDados() -> { [clave] = momento }   (para las pruebas)
---------------------------------------------------------------------------
local REPETIDO = 120
local dados = {}
function U.Aviso(o)
	if type(o) ~= "table" then return nil end
	-- 1.4.0 (56): lo de un lobo que silenciaste no sale (o.de, o el remitente
	-- del mensaje que se está leyendo: Red.lua).
	local Ca = M.Callados
	if Ca and Ca.Esta then
		local de = o.de or (M.Red and M.Red.De and M.Red.De())
		if de and Ca.Esta(de) then Ca.Contar() return nil end
	end
	o.de = nil
	o.modulo = o.modulo or "manada"
	o.icono = o.icono or "ic-manada"
	local titulo, texto = o.titulo, o.texto
	local legible = not (N.Secreto and (N.Secreto(titulo) or N.Secreto(texto)))
	local clave = legible and (tostring(titulo or "") .. "|" .. tostring(texto or "")) or nil
	local ahora = U.Ahora()
	-- (1.7.0: o.repetir = un pedido que se responde con un clic, «X pide entrar a tu guarida»: si lo
	-- vuelve a pedir, sale otra vez.)
	if clave and not o.repetir then
		local antes = dados[clave]
		if antes and ahora - antes < REPETIDO then return nil end
		if N.YaSeVio and type(titulo) == "string" and N.YaSeVio(titulo .. (type(texto) == "string" and (" " .. texto) or ""), REPETIDO, "aviso") then return nil end
		for k, t in pairs(dados) do if ahora - t > REPETIDO * 2 then dados[k] = nil end end
		dados[clave] = ahora
	end
	local K = N.Kit
	if K and K.Aviso then return K.Aviso(o) end
	U.Decir((titulo or "") .. (texto and (" " .. texto) or ""))
	return nil
end
function U.AvisosDados() return dados end

---------------------------------------------------------------------------
-- (1.3.2) Un solo reloj para La Jauría
---------------------------------------------------------------------------
-- Las tareas de La Jauría que se repiten cada 10 s o más (guaridas, plano,
-- citas, mentor, tablón, botín...) eran 13 tareas del reloj de Alfa. Ahora
-- son una (N.Cada "manada.reloj", cada BASE segundos) que corre cada una a
-- su hora. Las de igual período se reparten entre vueltas distintas (las de
-- un minuto no corren todas en el mismo segundo): la primera vez de una
-- tarea llega a lo más su período después de anotarla, como con N.Cada.
--   M.Cada(clave, seg, fn)   fn(dt) cada seg segundos (otra con la misma clave la reemplaza)
--   M.Quitar(clave) ; M.Tareas() -> { { clave, cada, veces, fallos, propia, dormida } }
-- 1.7.9 (80): la manada descansa cuando nadie más usa Alfa. Si en M.SILENCIO
-- segundos no se oyó a ningún lobo (Red.lua, R.Callada), solo corren las tareas
-- propias (las que no esperan a nadie: M.PROPIAS, o M.Cada(..., { propia = true }));
-- las demás duermen sin perder su vuelta y despiertan con el primer mensaje
-- (R.OirLobo llama a M.Despertar: corren en la vuelta siguiente).
--   M.Calladas() -> true si la manada duerme   M.Dormidas() -> cuántas tareas duermen
local BASE = 10
M.PROPIAS = {
	["manada.citaRecordar"] = true,  -- tu cita a su hora (la propusiste tú)
	["manada.rezagados"] = true,     -- tu grupo, del juego (no de la Red)
	["manada.vigilarCalma"] = true,  -- a quien vigilas, del chat del sistema
	["manada.salirGrupo"] = true,    -- salir del grupo tras abrir tu guarida
	-- (revisión 1.7.9) Estas tampoco esperan a nadie: tus metas de la semana (peces y
	-- mazmorras solo se revisan aquí), tus hazañas, y olvidar al lobo que dejó de
	-- hablar (OLVIDA = 900 s, Gente.lua: callada a los 600 s, si durmiera no se olvidaría nunca).
	["manada.logros"] = true,
	["manada.hazanas"] = true,
	["manada.limpieza"] = true,
}
local MAX_FALLOS = 5
local tareas, ordenTareas = {}, {}

-- La vuelta de una tarea: el tramo de su período en que cae `ahora`, corrido
-- por su desfase. Corre una vez por tramo, en la primera vuelta del reloj que
-- cae en él: cada `cada` segundos, aunque el juego se trabe un rato.
local function tramo(t, ahora) return floor((ahora + t.desfase) / t.cada) end

function M.Calladas()
	local R = M.Red
	return R and type(R.Callada) == "function" and R.Callada() == true or false
end
local function propia(t) return t.propia or M.PROPIAS[t.clave] or false end

local function latir(dt)
	local ahora = U.Ahora()
	-- 1.4.3 (16): en una banda o en un combate grande, ninguna tarea corre; cada
	-- una corre en la primera vuelta con calma (su tramo sigue pendiente).
	if U.SocialEnPausa() then return end
	local calladas = M.Calladas()
	-- (El banco corre el reloj de una vez, sin esperar: entonces corren todas,
	-- como corrían las tareas sueltas con N.Reloj.Adelantar.)
	local adelantado = (tonumber(dt) or BASE) < BASE / 2
	for _, t in ipairs(ordenTareas) do
		local n = tramo(t, ahora)
		-- (1.7.9, 80: dormida, su tramo sigue pendiente: corre en cuanto se oye a alguien)
		if tareas[t.clave] == t and (adelantado or n ~= t.tramo) and not (calladas and not propia(t)) then
			if not adelantado then t.tramo = n end
			local ok, err = pcall(t.fn, ahora - (t.ultima or ahora))
			t.ultima, t.veces = ahora, t.veces + 1
			if ok then
				t.fallos = 0
			else
				t.fallos = t.fallos + 1
				N.Error(err)
				if t.fallos >= MAX_FALLOS then M.Quitar(t.clave) end
			end
		end
	end
end

function M.Cada(clave, seg, fn, op)
	seg = math.max(BASE, BASE * floor((tonumber(seg) or BASE) / BASE + 0.5))
	local t = tareas[clave]
	if not t then
		t = { clave = clave, veces = 0, fallos = 0 }
		tareas[clave] = t
		ordenTareas[#ordenTareas + 1] = t
	end
	-- Su lugar entre las de igual período: cada una en otra vuelta.
	local iguales = 0
	for _, x in ipairs(ordenTareas) do
		if x ~= t and tareas[x.clave] == x and x.cada == seg then iguales = iguales + 1 end
	end
	t.fn, t.cada, t.desfase = fn, seg, (iguales * BASE) % seg
	t.propia = type(op) == "table" and op.propia and true or nil
	t.tramo, t.ultima = tramo(t, U.Ahora()), U.Ahora()
	if not N.HayTarea("manada.reloj") then N.Cada("manada.reloj", BASE, latir) end
	return clave
end

function M.Quitar(clave)
	local t = tareas[clave]
	if not t then return false end
	tareas[clave] = nil
	for i = #ordenTareas, 1, -1 do if ordenTareas[i] == t then table.remove(ordenTareas, i) end end
	return true
end

function M.Tareas()
	local out = {}
	local calladas = M.Calladas()
	for _, t in ipairs(ordenTareas) do
		out[#out + 1] = { clave = t.clave, cada = t.cada, veces = t.veces, fallos = t.fallos,
			propia = propia(t) and true or false, dormida = calladas and not propia(t) }
	end
	return out
end
function M.Dormidas()
	if not M.Calladas() then return 0 end
	local n = 0
	for _, t in ipairs(ordenTareas) do if tareas[t.clave] == t and not propia(t) then n = n + 1 end end
	return n
end
-- Se oyó a alguien tras el silencio: las dormidas corren en la vuelta siguiente (no esperan su período).
local despertando = false
function M.Despertar()
	if despertando then return end
	despertando = true
	N.Despues(1, function() despertando = false latir(BASE) end)
end

---------------------------------------------------------------------------
-- 1.5.0: lo que La Jauría leía del módulo de raros del motor, propio.
---------------------------------------------------------------------------
-- El fundador de Alfa y de La Jauría (el saludo del cazador de raros).
U.FUNDADOR = "Toxic Darunia"

-- Los raros que viste (de la cuenta, en este reino): la misma tabla guardada
-- de siempre (AlfaDB.rares.history[reino], { [clave] = { kind, name, map, x,
-- y, t, dead } }). Solo se lee: nunca se crea ni se cambia desde aquí.
-- -> tabla | nil
function U.HistorialRaros()
	-- 1.5.0 (oleada 3): el de Alfa (Alfa_Nucleo/Raros.lua: el del motor mientras
	-- siga, el propio de AlfaNucleoDB.raros después; la migración 7 lo copió).
	local Ra = rawget(_G, "AlfaRaros")
	if type(Ra) == "table" and type(Ra.Historial) == "function" then
		local ok, h = pcall(Ra.Historial)
		if ok and type(h) == "table" then return next(h) ~= nil and h or nil end
	end
	local db = rawget(_G, "AlfaDB")
	local raros = type(db) == "table" and rawget(db, "rares")
	local h = type(raros) == "table" and raros.history
	if type(h) ~= "table" then return nil end
	local reino = GetRealmName and GetRealmName()
	if type(reino) ~= "string" or (issecretvalue and issecretvalue(reino)) or reino == "" then reino = "?" end
	local t = h[reino]
	return type(t) == "table" and t or nil
end
