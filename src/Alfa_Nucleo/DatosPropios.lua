-- Alfa - Núcleo: los datos propios de Alfa en el juego (1.4.6). toxic3000 / La Jauría. GPL-3.0.
--
-- Fase 3 de docs/PLAN-SIN-POLESTAR.md, primera parte: Alfa_Datos (src/Alfa_Datos,
-- lo arma tools/datos.py desde VMaNGOS y CMaNGOS) trae misiones, PNJ, objetos del
-- mundo y de dónde sale cada objeto de misión. Es un paquete aparte que se carga
-- la primera vez que algo lo pide (nunca en combate) y se lee por líneas: cada
-- registro se arma la primera vez que se usa.
-- Los lugares vienen en coordenadas del mundo y el propio juego los pasa a cada
-- mapa (C_Map.GetMapPosFromWorldPos): así cada punto cae en la zona que dice el
-- juego, sin tablas de mapas de nadie.
--
--   AlfaDatos.Cargar() -> bool           (carga el paquete; en combate, false)
--   AlfaDatos.Listo() -> bool            (ya cargado)
--   AlfaDatos.Mision(qid) -> { nivel, min, razas, clases, inicio, fin, conObjeto, antes,
--       activaAntes, exclusiva, objetivos = { tipo, id, cuantos, ... }, area, oficio,
--       limite, entregaObj } | nil       (inicio/fin: PNJ > 0, objeto del mundo < 0;
--                                         tipo 1 matar, 2 juntar, 3 usar)
--   AlfaDatos.Lugares(ref) -> { { map, x, y, r, c, wx, wy }, ... }   (ref: PNJ > 0, objeto < 0;
--       map = uiMapID y x, y de 0 a 100, como el resto de Alfa; r en yardas;
--       c, wx, wy: el mismo punto en el mundo)
--   AlfaDatos.Mundo(ref) -> { { c, wx, wy, r }, ... }       (los mismos, en el mundo)
--   AlfaDatos.Fuentes(itemID) -> { pnj = { { id, pct } }, obj = { { id, pct } }, vende = { id, ... } } | nil
--   AlfaDatos.Botin(npcID) -> { { id, pct, mision }, ... } | nil   (solo jefes; 1.4.6, mapa)
--   AlfaDatos.JefeDeEncuentro(encuentro) -> npcID | nil   (el número de ENCOUNTER_START)
--   AlfaDatos.Cuantos(tipo) -> número de registros ("misiones", "pnj", "objetos_mundo", "objetos", "botin", "encuentros",
--       "pnj_info", "objetos_info", "vende")
-- 1.4.8:
--   AlfaDatos.Info(npc) -> { id, rango, nivelMin, nivelMax, banderas, entrenador = { tipo, clase } | nil,
--       reaparece (s), es = { misiones, vende, vuelos, entrena, posada, banco, subasta, establos, repara } } | nil   (R16)
--   AlfaDatos.ObjetoInfo(item) -> { id, clase, subclase, tipo ("reactivo" | "municion" | "comida" | "agua" | nil),
--       compra, venta, porCompra, pila } | nil                                                      (R17)
--   AlfaDatos.Vende(npc) -> { { id, maximo }, ... } | nil   (maximo 0 = sin límite)              (R17)
--   AlfaDatos.DaMisiones(ref) / AlfaDatos.RecibeMisiones(ref) / AlfaDatos.PideObjeto(item) -> { qid, ... }   (R18)
--   AlfaDatos.PrepararIndices(fn) -> true si ya estaban; si no, los arma en lotes (fuera de
--       combate, pocos ms por cuadro) y llama fn() al terminar                                     (R18)
--   AlfaDatos.Esquema() -> la versión del formato del paquete cargado (C5)
--   AlfaDatos.Medir(tipo, ids) -> { ms, kb, hallados }  (R14: lo que cuesta buscar, para el banco)
--   Mision(qid).antesUna = { { qid, ... }, ... }  (C17: basta una de cada grupo)
-- /alfa datos: si el paquete está y, con un PNJ en el blanco, a cuántas yardas lo
-- ponen los datos de Alfa de donde lo tienes (para revisar los datos en el juego).

local _, N = ...
local L = N.Kit and N.Kit.L or N.Textos(N.EN)

local type, pcall, rawget, tonumber, tostring, pairs = type, pcall, rawget, tonumber, tostring, pairs
local sqrt, floor, format, gmatch = math.sqrt, math.floor, string.format, string.gmatch
local min = math.min
local bit = rawget(_G, "bit")

local AD = {}
AlfaDatos = AD
N.DatosPropios = AD

AD.ADDON = "Alfa_Datos"

-- 1.4.7: crudo[tipo] era todo el texto y la primera consulta armaba un índice con
-- una copia de cada línea (en PNJ, 600 KB copiados y ~40 ms de una sola vez).
-- 1.4.8 (R14/C4): cada bloque se guarda tal como vino (las líneas ya vienen en
-- orden de id: tools/datos.py) y se busca dentro con una búsqueda binaria por
-- bytes (unos 20 string.find de una línea); si un bloque no está en orden (lo
-- aprendido, uno editado a mano), con un string.find del id. Lo hallado queda en
-- una caché con tope; nada se copia. Medido en el banco (AD.Medir): ver
-- docs/notas-1.4.8/g.md.
-- 1.4.9 (O17): lo hallado ya no es una copia de la línea: es dónde está (el
-- bloque y el byte donde empieza), un número; la línea se saca del bloque al
-- pedirla. Y la caché es fija: un anillo de TOPE_LINEAS por tipo (se va la
-- más vieja), en vez de vaciarse entera al llenarse.
local crudo = {}   -- tipo -> { bloque, ... } (cada bloque empieza y termina con "\n")
local cache = setmetatable({}, { __mode = "v" }) -- "tipo:id" -> registro armado
local lineas = {}  -- tipo -> { [id] = posición | false } (con tope: TOPE_LINEAS)
local nLineas = {} -- tipo -> cuántas hay en lineas[tipo]
local anillos = {} -- tipo -> { i = la última puesta, [1..TOPE_LINEAS] = id }
local POS = 16777216 -- posición = bloque * POS + byte (un bloque pesa menos de 16 MB)
local ids = {}     -- tipo -> { id, ... } en orden (para Cada y Cuantos; solo números)
local TOPE_LINEAS = 3000
local cargado, intentado = false, false
local motivo = nil -- 1.4.7 (C3): por qué no está cargado (lo que dijo LoadAddOn)
local esquema = nil -- 1.4.8 (C5): el formato del paquete (D.Agregar("esquema", "2"))

-- 1.4.8 (C5): el formato que sabe leer este Alfa. Un paquete de otro (un zip
-- viejo mezclado con uno nuevo) no se usa: sus campos dirían otra cosa.
-- 1.4.9: 3 (pnj_fiesta y obj_fiesta, R19).
AD.ESQUEMA = 3

-- 1.4.7 (R13): un paquete a medias (un archivo que falta o no cargó) no vale:
-- se exigen todos sus tipos. Uno nuevo de tools/datos.py se agrega aquí.
AD.TIPOS = { "misiones", "pnj", "objetos_mundo", "objetos", "botin", "encuentros", "pnj_info", "objetos_info", "vende",
	"pnj_fiesta", "obj_fiesta" }
local function faltan()
	local out = {}
	for _, t in ipairs(AD.TIPOS) do if not crudo[t] then out[#out + 1] = t end end
	return out
end
AD.Faltan = faltan

local function revisarCarga()
	cargado = #faltan() == 0 and esquema == AD.ESQUEMA
	if cargado then motivo = nil end
end

-- Lo llaman los archivos del paquete.
function AD.Agregar(tipo, texto)
	if type(tipo) ~= "string" or type(texto) ~= "string" then return end
	if tipo == "esquema" then
		esquema = tonumber(texto:match("%d+"))
		revisarCarga()
		return
	end
	local b = crudo[tipo]
	if not b then b = {} crudo[tipo] = b end
	-- (que empiece y termine con salto de línea: así "\n<id>\t" vale para la primera y la última)
	if texto:sub(1, 1) ~= "\n" then texto = "\n" .. texto end
	if texto:sub(-1) ~= "\n" then texto = texto .. "\n" end
	b[#b + 1] = texto
	lineas[tipo], nLineas[tipo], ids[tipo], anillos[tipo] = nil, nil, nil, nil
	revisarCarga()
end
function AD.Esquema() return esquema end

local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

function AD.Listo() return cargado end

-- 1.4.7 (C3): los motivos de LoadAddOn con los que vale volver a intentar
-- cuando otro addon carga (una dependencia que llega tarde) o tras «Activar».
local REINTENTAR = { DISABLED = true, DEP_DISABLED = true, DEP_MISSING = true, DEP_NOT_DEMAND_LOADED = true,
	DEP_LOADABLE = true, NOT_DEMAND_LOADED = true, ERROR = true, SIN_RESPUESTA = true }

local function alCargarPaquete()
	-- 1.4.8 (R18): en cuanto carga, los índices al revés se arman en lotes.
	if C_Timer and C_Timer.After then C_Timer.After(1, function() if cargado then AD.PrepararIndices() end end) end
end

function AD.Cargar()
	if cargado then return true end
	if enCombate() then
		motivo = motivo or "COMBATE"
		return false
	end
	if intentado then return false end
	intentado = true
	local C = rawget(_G, "C_AddOns")
	local f = (C and C.LoadAddOn) or rawget(_G, "LoadAddOn")
	if type(f) ~= "function" then motivo = "SIN_API" return false end
	local ok, cargo, razon = pcall(f, AD.ADDON)
	if cargado then
		motivo = nil
		alCargarPaquete()
	elseif not ok then
		motivo = "ERROR"
	elseif cargo then
		if #faltan() == 0 and esquema ~= AD.ESQUEMA then motivo = "ESQUEMA"
		else motivo = next(crudo) and "INCOMPLETO" or "VACIO" end
	else
		motivo = type(razon) == "string" and razon ~= "" and razon or "SIN_RESPUESTA"
	end
	return cargado
end

-- -> código, texto para el jugador (nil si está cargado o no se ha intentado).
-- Códigos: los de LoadAddOn (MISSING, DISABLED, CORRUPT, INTERFACE_VERSION,
-- DEP_*...) y los de Alfa: COMBATE, INCOMPLETO (faltan tipos), VACIO, ERROR,
-- SIN_API, SIN_RESPUESTA.
function AD.Motivo()
	if cargado or not motivo then return nil end
	local m = motivo
	if m == "COMBATE" then return m, L["Los datos de Alfa se cargan al salir de combate."] end
	if m == "MISSING" or m == "VACIO" then return m, L["No encontré el paquete Alfa_Datos: reinstala Alfa."] end
	if m == "DISABLED" then return m, L["El paquete Alfa_Datos está apagado en tu lista de addons: actívalo y Alfa sabrá más de misiones, PNJ y lugares."] end
	if m == "INCOMPLETO" then return m, format(L["El paquete Alfa_Datos llegó a medias (falta: %s): reinstala Alfa."], table.concat(faltan(), ", ")) end
	if m == "ESQUEMA" then return m, L["El paquete Alfa_Datos es de otra versión de Alfa: reinstala Alfa."] end
	if m == "INTERFACE_VERSION" or m == "INCOMPATIBLE" then return m, L["El paquete Alfa_Datos es de otra versión del juego: reinstala Alfa."] end
	if m:find("^DEP_") then return m, L["Al paquete Alfa_Datos le falta otra parte de Alfa encendida: reinstala Alfa completo."] end
	return m, format(L["El juego no cargó el paquete Alfa_Datos (%s): reinstala Alfa."], m)
end

-- Activarlo en la lista de addons y cargarlo ya (es a pedido: no hace falta recargar).
function AD.Activar()
	local C = rawget(_G, "C_AddOns")
	local en = (C and C.EnableAddOn) or rawget(_G, "EnableAddOn")
	if type(en) ~= "function" then return false end
	local yo = UnitName and UnitName("player")
	if not (type(yo) == "string" and pcall(en, AD.ADDON, yo)) then pcall(en, AD.ADDON) end
	intentado = false
	return AD.Cargar()
end

-- Para el banco y para volver a intentar tras un /reload a medias.
function AD.Olvidar()
	crudo, cache, cargado, intentado, motivo, esquema = {}, setmetatable({}, { __mode = "v" }), false, false, nil, nil
	lineas, nLineas, ids, anillos = {}, {}, {}, {}
	if AD.OlvidarIndices then AD.OlvidarIndices() end
end

-- 1.4.7 (C3): si el paquete carga por otro lado, o cuando otro addon termina
-- de cargar y el motivo era de los que se arreglan solos, se vuelve a intentar
-- (la próxima vez que algo lo pida).
do
	local f = CreateFrame("Frame")
	f:RegisterEvent("ADDON_LOADED")
	f:SetScript("OnEvent", function(_, _, nombre)
		if cargado then return end
		if nombre == AD.ADDON then
			if #faltan() > 0 and next(crudo) then motivo = "INCOMPLETO"
			elseif esquema ~= AD.ESQUEMA and next(crudo) then motivo = "ESQUEMA" end
			return
		end
		if motivo and REINTENTAR[motivo] then intentado = false end
	end)
end

local find, sub, match = string.find, string.sub, string.match

-- (R14) la línea de `id` en un bloque en orden: búsqueda binaria por bytes.
-- -> byte donde empieza el resto de la línea | false (no está) | nil (el bloque no está en orden aquí)
local function binaria(b, id)
	local lo, hi = 1, #b - 1
	local vueltas = 0
	while lo <= hi do
		vueltas = vueltas + 1
		if vueltas > 64 then return nil end
		local mid = floor((lo + hi) / 2)
		local q = find(b, "\n", mid, true)
		if not q or q > hi then
			hi = mid - 1
		else
			local i, resto = match(b, "^(%d+)\t()", q + 1)
			i = tonumber(i)
			if not i then return nil end -- (una entrada rara: que busque find)
			if i == id then return resto end
			if i < id then lo = q + 1 else hi = mid - 1 end
		end
	end
	return false
end

-- (R14) la misma con string.find (bloques fuera de orden).
local function directa(b, id)
	local s = "\n" .. id .. "\t"
	local a = find(b, s, 1, true)
	if not a then return false end
	return a + #s
end

-- -> la posición (bloque * POS + byte) | false
local function buscarLinea(tipo, id)
	local bloques = crudo[tipo]
	if not bloques then return false end
	for i = 1, #bloques do
		local r = binaria(bloques[i], id)
		if r == nil or r == false then
			-- (sin orden, o no estaba: find lo confirma; casi siempre «no está»
			-- es de lo propio de Forever, y la caché recuerda que no está)
			r = directa(bloques[i], id)
		end
		if r then return i * POS + r end
	end
	return false
end

-- El resto de la línea que está en esa posición (se saca del bloque).
local function textoEn(tipo, pos)
	local b = crudo[tipo] and crudo[tipo][floor(pos / POS)]
	if not b then return nil end
	local a = pos % POS
	local fin = find(b, "\n", a, true)
	return sub(b, a, (fin or (#b + 1)) - 1)
end

local function linea(tipo, id)
	id = tonumber(id)
	if not id or not AD.Cargar() then return nil end
	if id < 1 or id ~= floor(id) then return nil end
	local c = lineas[tipo]
	if not c then c = {} lineas[tipo], nLineas[tipo] = c, 0 end
	local v = c[id]
	if v == nil then
		v = buscarLinea(tipo, id)
		-- (O17) el anillo: al llenarse, se va la más vieja (no todas)
		local o = anillos[tipo]
		if not o then o = { i = 0 } anillos[tipo] = o end
		o.i = o.i % TOPE_LINEAS + 1
		local vieja = o[o.i]
		if vieja ~= nil and c[vieja] ~= nil then c[vieja] = nil nLineas[tipo] = nLineas[tipo] - 1 end
		o[o.i] = id
		c[id] = v
		nLineas[tipo] = nLineas[tipo] + 1
	end
	if not v then return nil end
	return textoEn(tipo, v)
end
-- (para el banco) cuántas posiciones guarda la caché de un tipo y su tope
function AD.CacheLineas(tipo) return nLineas[tipo] or 0, TOPE_LINEAS end

-- Los ids de un tipo, en orden (solo números: para Cada y Cuantos).
local function idsDe(tipo)
	local l = ids[tipo]
	if l then return l end
	l = {}
	local visto = {}
	for _, b in ipairs(crudo[tipo] or {}) do
		for i in gmatch(b, "\n(%d+)\t") do
			i = tonumber(i)
			if i and not visto[i] then visto[i] = true l[#l + 1] = i end
		end
	end
	table.sort(l)
	ids[tipo] = l
	return l
end

function AD.Cuantos(tipo)
	if not AD.Cargar() then return 0 end
	return #idsDe(tipo)
end

-- (R14) lo que cuesta buscar: ids = { id, ... } (o los primeros 500 del tipo).
-- -> { ms, kb, hallados } (ms con debugprofilestop u os.clock; kb de memoria
-- de Lua que quedó ocupada). Para el banco y /alfa datos medir.
function AD.Medir(tipo, lista)
	if not AD.Cargar() then return nil end
	lista = type(lista) == "table" and lista or nil
	if not lista then
		lista = {}
		local l = idsDe(tipo)
		for i = 1, min(500, #l) do lista[i] = l[i] end
	end
	lineas[tipo], nLineas[tipo], anillos[tipo] = nil, nil, nil
	local reloj = rawget(_G, "debugprofilestop")
	local os_ = rawget(_G, "os")
	local function ahora()
		if type(reloj) == "function" then local v = reloj() if v and v > 0 then return v end end
		if os_ and os_.clock then return os_.clock() * 1000 end
		return 0
	end
	collectgarbage("collect")
	local kb0 = collectgarbage("count")
	local t0 = ahora()
	local hallados = 0
	for _, id in ipairs(lista) do if linea(tipo, id) then hallados = hallados + 1 end end
	local ms = ahora() - t0
	local kb = collectgarbage("count") - kb0
	return { ms = ms, kb = kb, hallados = hallados, n = #lista }
end

local function campos(s)
	local out, i = {}, 0
	for c in gmatch(s .. ";", "([^;]*);") do
		i = i + 1
		out[i] = c
	end
	return out
end

local function numeros(s)
	local out = {}
	if type(s) ~= "string" then return out end
	for n in gmatch(s, "[^,]+") do
		local v = tonumber(n)
		if v then out[#out + 1] = v end
	end
	return out
end

local function num(s) return tonumber(s) end

function AD.Mision(qid)
	local clave = "m:" .. tostring(qid)
	if cache[clave] then return cache[clave] end
	local s = linea("misiones", qid)
	if not s then return nil end
	local c = campos(s)
	-- 1.4.8 (C17): antesUna = grupos de «basta una de estas» (campo 16, «a,b/c,d»).
	local una = {}
	if type(c[16]) == "string" and c[16] ~= "" then
		for g in gmatch(c[16], "[^/]+") do
			local l = numeros(g)
			if #l > 0 then una[#una + 1] = l end
		end
	end
	local r = {
		id = tonumber(qid),
		nivel = num(c[1]), min = num(c[2]), razas = num(c[3]), clases = num(c[4]),
		inicio = numeros(c[5]), fin = numeros(c[6]), conObjeto = numeros(c[7]),
		antes = numeros(c[8]), activaAntes = numeros(c[9]), exclusiva = num(c[10]),
		objetivos = numeros(c[11]), area = num(c[12]), oficio = numeros(c[13]),
		limite = num(c[14]), entregaObj = numeros(c[15]), antesUna = una,
	}
	cache[clave] = r
	return r
end

function AD.Mundo(ref)
	ref = tonumber(ref)
	if not ref or ref == 0 then return {} end
	local clave = "w:" .. ref
	if cache[clave] then return cache[clave] end
	local s = linea(ref > 0 and "pnj" or "objetos_mundo", ref > 0 and ref or -ref)
	local out = {}
	if s then
		for c, x, y, r in gmatch(s, "(%-?%d+),(%-?%d+),(%-?%d+),(%d+)") do
			out[#out + 1] = { c = tonumber(c), wx = tonumber(x), wy = tonumber(y), r = tonumber(r) }
		end
	end
	cache[clave] = out
	return out
end

local function vector(x, y)
	local cv = rawget(_G, "CreateVector2D")
	if type(cv) == "function" then return cv(x, y) end
	return { x = x, y = y, GetXY = function(v) return v.x, v.y end }
end

-- Un punto del mundo en su mapa: uiMapID, x, y (0-100) | nil. Lo decide el juego.
function AD.EnMapa(c, wx, wy)
	local C = rawget(_G, "C_Map")
	if not (C and C.GetMapPosFromWorldPos) then return nil end
	local ok, ui, pos = pcall(C.GetMapPosFromWorldPos, c, vector(wx, wy))
	if not ok or type(ui) ~= "number" or type(pos) ~= "table" then return nil end
	local x, y
	if type(pos.GetXY) == "function" then x, y = pos:GetXY() else x, y = pos.x, pos.y end
	if type(x) ~= "number" or type(y) ~= "number" then return nil end
	return ui, floor(x * 1000 + 0.5) / 10, floor(y * 1000 + 0.5) / 10
end

function AD.Lugares(ref)
	ref = tonumber(ref)
	if not ref then return {} end
	local clave = "l:" .. ref
	if cache[clave] then return cache[clave] end
	local out = {}
	local mundo = AD.Mundo(ref)
	for _, p in ipairs(mundo) do
		local ui, x, y = AD.EnMapa(p.c, p.wx, p.wy)
		-- 1.4.7 (R12): cada lugar lleva su punto del mundo (c, wx, wy): los que
		-- no caen en ningún mapa se saltan y Lugares[i] ya no es Mundo[i].
		if ui then out[#out + 1] = { map = ui, x = x, y = y, r = p.r, c = p.c, wx = p.wx, wy = p.wy } end
	end
	-- 1.4.7 (C2): una lista vacía con puntos en el mundo es que el juego aún
	-- no pasa puntos a mapas (C_Map no responde al entrar): no se guarda, así
	-- la próxima vez se vuelve a preguntar.
	if #out > 0 or #mundo == 0 then cache[clave] = out end
	return out
end

function AD.Fuentes(item)
	local clave = "o:" .. tostring(item)
	if cache[clave] then return cache[clave] end
	local s = linea("objetos", item)
	if not s then return nil end
	local c = campos(s)
	local r = { pnj = {}, obj = {}, vende = numeros(c[3]) }
	local a = numeros(c[1])
	for i = 1, #a - 1, 2 do r.pnj[#r.pnj + 1] = { id = a[i], pct = a[i + 1] } end
	local b = numeros(c[2])
	for i = 1, #b - 1, 2 do r.obj[#r.obj + 1] = { id = b[i], pct = b[i + 1] } end
	cache[clave] = r
	return r
end

-- 1.4.6 (mapa): lo que suelta un jefe -> { { id, pct, mision }, ... } | nil
-- (de más probable a menos; mision = objeto de una misión). Solo jefes
-- (rango de jefe o los que cierran un encuentro de mazmorra). Los nombres y los
-- íconos los da el juego (C_Item), nunca el paquete.
function AD.Botin(npc)
	npc = tonumber(npc)
	if not npc then return nil end
	local clave = "b:" .. npc
	if cache[clave] then return cache[clave] end
	local s = linea("botin", npc)
	if not s then return nil end
	local a, r = numeros(s), {}
	for i = 1, #a - 1, 2 do
		local p = a[i + 1]
		r[#r + 1] = { id = a[i], pct = p < 0 and -p or p, mision = p < 0 or nil }
	end
	cache[clave] = r
	return r
end

-- El PNJ que cierra un encuentro de mazmorra (el número de ENCOUNTER_START /
-- ENCOUNTER_END) -> npcID | nil.
function AD.JefeDeEncuentro(encuentro)
	local s = linea("encuentros", encuentro)
	return s and tonumber(s:match("^(%d+)")) or nil
end

---------------------------------------------------------------------------
-- 1.4.9 (R19/C19): PNJ y objetos del mundo que solo salen en una fiesta del
-- año (game_event_creature/gameobject de las bases, solo los de un evento con
-- número de fiesta del juego: 141 Festival de Invierno, 324 Halloween...).
--   AD.Fiesta(ref) -> { fiesta, ... } | nil   (ref: PNJ > 0, objeto del mundo < 0)
--   AD.EsDeFiesta(ref) -> bool
-- Solo números: el nombre de la fiesta lo da el juego.
---------------------------------------------------------------------------
function AD.Fiesta(ref)
	ref = tonumber(ref)
	if not ref or ref == 0 then return nil end
	local clave = "f:" .. ref
	if cache[clave] then return cache[clave] end
	local s = linea(ref > 0 and "pnj_fiesta" or "obj_fiesta", ref > 0 and ref or -ref)
	if not s then return nil end
	local r = numeros(s)
	if #r == 0 then return nil end
	cache[clave] = r
	return r
end
function AD.EsDeFiesta(ref) return AD.Fiesta(ref) ~= nil end

---------------------------------------------------------------------------
-- 1.4.8 (R16): lo que dice la plantilla de un PNJ.
---------------------------------------------------------------------------
local BANDERAS = { misiones = 2, vende = 4, vuelos = 8, entrena = 16, posada = 128, banco = 256,
	subasta = 4096, establos = 8192, repara = 16384 }
AD.BANDERAS = BANDERAS
local function conBandera(f, b)
	if not f or f <= 0 then return false end
	return floor(f / b) % 2 == 1 -- (b es una potencia de 2: sin depender de bit)
end
function AD.Info(npc)
	npc = tonumber(npc)
	if not npc then return nil end
	local clave = "i:" .. npc
	if cache[clave] then return cache[clave] end
	local s = linea("pnj_info", npc)
	if not s then return nil end
	local c = campos(s)
	local f = num(c[4]) or 0
	local r = { id = npc, rango = num(c[1]) or 0, nivelMin = num(c[2]) or 0, nivelMax = num(c[3]) or 0,
		banderas = f, reaparece = num(c[7]) or 0, es = {} }
	if r.nivelMax < r.nivelMin then r.nivelMax = r.nivelMin end
	for nombre, b in pairs(BANDERAS) do r.es[nombre] = conBandera(f, b) end
	if r.es.entrena then r.entrenador = { tipo = num(c[5]) or 0, clase = num(c[6]) } end
	cache[clave] = r
	return r
end

---------------------------------------------------------------------------
-- 1.4.8 (R17): los objetos de todos los días y lo que vende cada comerciante.
---------------------------------------------------------------------------
local TIPO_OBJETO = { "reactivo", "municion", "comida", "agua" } -- (1-4: tools/datos.py)
function AD.ObjetoInfo(item)
	item = tonumber(item)
	if not item then return nil end
	local clave = "j:" .. item
	if cache[clave] then return cache[clave] end
	local s = linea("objetos_info", item)
	if not s then return nil end
	local c = campos(s)
	local r = { id = item, clase = num(c[1]) or 0, subclase = num(c[2]) or 0, tipo = TIPO_OBJETO[num(c[3]) or 0],
		compra = num(c[4]) or 0, venta = num(c[5]) or 0, porCompra = num(c[6]) or 1, pila = num(c[7]) or 1 }
	cache[clave] = r
	return r
end
function AD.Vende(npc)
	npc = tonumber(npc)
	if not npc then return nil end
	local clave = "v:" .. npc
	if cache[clave] then return cache[clave] end
	local s = linea("vende", npc)
	if not s then return nil end
	local a, r = numeros(s), {}
	for i = 1, #a - 1, 2 do r[#r + 1] = { id = a[i], maximo = a[i + 1] } end
	cache[clave] = r
	return r
end

---------------------------------------------------------------------------
-- 1.4.7: lo que piden los módulos que dejan el Codex del motor. Todo sale de
-- las bases (y, cuando Alfa_Nucleo/Aprende.lua lo llene, de lo aprendido en
-- Forever: AD.DeLoAprendido(tipo, id, campo)). Nunca en combate: AD.Cargar()
-- no carga el paquete en una pelea y entonces todo da vacío.
--
--   AD.Cada(tipo, fn)            fn(id) por cada registro ("misiones", "pnj",
--                                "objetos_mundo", "objetos", "botin"); fn -> true para
--   AD.Pnj(id) / AD.ObjetoMundo(id) -> { id, lugares, mundo, da = {qid}, recibe = {qid} } | nil
--   AD.ConRol(rol) -> { id, ... }   "da", "recibe" (misiones) o "vende" (objetos)
--   AD.Siguientes(qid) -> { qid, ... }   las que la piden antes (cadena)
--   AD.Lado(qid) -> "A" | "H" | nil (las dos)
--   AD.Elegible(qid, jugador) -> bool, motivo   jugador = { nivel, raza, clase, hecha = fn(qid) }
--                                (sin jugador: el tuyo, del juego)
--   AD.NivelGris(nivel) -> el nivel más alto que es gris para ese nivel (fórmula clásica)
--   AD.ObjetivosDeObjeto(item) / AD.ObjetivosDePnj(npc) -> { qid, ... }
--   AD.MasCerca(ref, mapa, x, y) -> { map, x, y, r }, distancia (en puntos 0-100) | nil
--   AD.MejorFuente(item) -> { tipo = "pnj" | "objeto" | "vende", id, pct } | nil
--   AD.Mazmorra(id) -> { id, jefes = { npcID, ... } } | nil   (la entrada llega con su paquete)
--   AD.Nombre(tipo, id) -> texto | nil   ("objeto", "mision": del juego; "pnj",
--                                "objeto_mundo": lo aprendido). Nunca del paquete.
---------------------------------------------------------------------------

function AD.Cada(tipo, fn)
	if type(fn) ~= "function" or not AD.Cargar() then return end
	local l = idsDe(tipo)
	for i = 1, #l do
		if fn(l[i]) == true then return end
	end
end

-- Índices al revés. 1.4.8 (R18): se arman en lotes (AD.PrepararIndices: unos
-- pocos ms por cuadro, nunca en combate) en cuanto el paquete carga; si alguien
-- los pide antes de que terminen, se terminan de una vez (como antes).
local alReves
local armando -- { r, fase, i, lista, oyentes } mientras se arman en lotes
local PRESUPUESTO_MS, POR_LOTE = 4, 250
function AD.OlvidarIndices() alReves, armando = nil, nil end
local function agregar(t, k, v)
	local l = t[k]
	if not l then l = {} t[k] = l end
	l[#l + 1] = v
end
local function nuevoIndice()
	return { da = {}, recibe = {}, siguientes = {}, objeto = {}, pnj = {}, vende = {}, exclusivas = {} }
end
local function deMision(r, qid)
	local m = AD.Mision(qid)
	if not m then return end
	for _, ref in ipairs(m.inicio) do agregar(r.da, ref, qid) end
	for _, ref in ipairs(m.fin) do agregar(r.recibe, ref, qid) end
	for _, a in ipairs(m.antes) do agregar(r.siguientes, a < 0 and -a or a, qid) end
	for _, g in ipairs(m.antesUna or {}) do
		for _, a in ipairs(g) do agregar(r.siguientes, a, qid) end
	end
	if m.exclusiva and m.exclusiva > 0 then agregar(r.exclusivas, m.exclusiva, qid) end
	local o = m.objetivos
	for i = 1, #o - 1, 3 do
		if o[i] == 1 then agregar(r.pnj, o[i + 1], qid) elseif o[i] == 2 then agregar(r.objeto, o[i + 1], qid) end
	end
end
local function deObjeto(r, item)
	local f = AD.Fuentes(item)
	for _, v in ipairs(f and f.vende or {}) do r.vende[v] = true end
end
-- Un paso de la tarea: hasta `tope` registros (o el presupuesto). -> true al terminar
local function avanzar(t, tope, reloj, sigue)
	local t0 = reloj and reloj() or nil
	local hechos = 0
	while true do
		local lista = t.fase == 1 and idsDe("misiones") or idsDe("objetos")
		local i = t.i + 1
		if i > #lista then
			if t.fase == 1 then t.fase, t.i = 2, 0
			else return true end
		else
			t.i = i
			if t.fase == 1 then deMision(t.r, lista[i]) else deObjeto(t.r, lista[i]) end
			hechos = hechos + 1
			if tope and hechos >= tope then return false end
			if t0 and hechos % 25 == 0 and (reloj() - t0 >= PRESUPUESTO_MS or (sigue and not sigue())) then return false end
		end
	end
end
local function terminarIndices(t)
	alReves = t.r
	armando = nil
	for _, fn in ipairs(t.oyentes) do
		local ok, err = pcall(fn)
		if not ok and geterrorhandler then geterrorhandler()(err) end
	end
end
local function lote()
	local t = armando
	if not t then return end
	if enCombate() then
		if C_Timer and C_Timer.After then C_Timer.After(1, lote) end
		return
	end
	local reloj = rawget(_G, "debugprofilestop")
	-- 1.4.9 (O12): el presupuesto del cuadro es de todos (N.Tarea, Reloj.lua).
	local Tr = N.Tarea
	local tt = Tr and Tr.Abrir() or nil
	local sigue = Tr and function() return Tr.Sigue(tt) end or nil
	local ok, fin = pcall(avanzar, t, POR_LOTE, type(reloj) == "function" and reloj or nil, sigue)
	if Tr then Tr.Cerrar(tt) end
	if not ok then
		armando = nil
		if geterrorhandler then geterrorhandler()(fin) end
		return
	end
	if fin then terminarIndices(t) return end
	t.lotes = t.lotes + 1
	if C_Timer and C_Timer.After then C_Timer.After(0, lote) else lote() end
end
-- -> true si ya estaban (fn corre al momento); false si quedan por armar (fn al terminar)
function AD.PrepararIndices(fn)
	if alReves then
		if type(fn) == "function" then fn() end
		return true
	end
	if not AD.Cargar() then return false end
	if not armando then
		armando = { r = nuevoIndice(), fase = 1, i = 0, oyentes = {}, lotes = 0 }
		if C_Timer and C_Timer.After then C_Timer.After(0, lote) end
	end
	if type(fn) == "function" then armando.oyentes[#armando.oyentes + 1] = fn end
	return false
end
function AD.IndicesListos() return alReves ~= nil end
function AD.LotesIndices() return armando and armando.lotes or nil end
local function indices()
	if alReves then return alReves end
	if not AD.Cargar() then return nil end
	-- (lo que faltaba se termina de una vez: quien pregunta necesita la respuesta ya)
	local t = armando or { r = nuevoIndice(), fase = 1, i = 0, oyentes = {}, lotes = 0 }
	armando = t
	avanzar(t, nil, nil)
	terminarIndices(t)
	return alReves
end

local function copia(l)
	local out = {}
	for i = 1, #(l or {}) do out[i] = l[i] end
	return out
end

local function lugarDe(ref)
	local mundo = AD.Mundo(ref)
	if #mundo == 0 then return nil end
	local r = indices()
	return { id = ref < 0 and -ref or ref, lugares = AD.Lugares(ref), mundo = mundo,
		da = copia(r and r.da[ref]), recibe = copia(r and r.recibe[ref]) }
end

function AD.Pnj(id)
	id = tonumber(id)
	if not id or id <= 0 then return nil end
	return lugarDe(id)
end

function AD.ObjetoMundo(id)
	id = tonumber(id)
	if not id or id <= 0 then return nil end
	return lugarDe(-id)
end

function AD.ConRol(rol)
	local r = indices()
	if not r then return {} end
	local out = {}
	if rol == "da" or rol == "recibe" then
		for ref in pairs(r[rol]) do if ref > 0 then out[#out + 1] = ref end end
	elseif rol == "vende" then
		for ref in pairs(r.vende) do out[#out + 1] = ref end
	end
	table.sort(out)
	return out
end

function AD.Siguientes(qid)
	local r = indices()
	return copia(r and r.siguientes[tonumber(qid) or 0])
end

-- 1.4.8 (R18): quién da y quién recibe (ref: PNJ > 0, objeto del mundo < 0) y
-- qué misiones piden juntar un objeto.
function AD.DaMisiones(ref)
	local r = indices()
	return copia(r and r.da[tonumber(ref) or 0])
end
function AD.RecibeMisiones(ref)
	local r = indices()
	return copia(r and r.recibe[tonumber(ref) or 0])
end
function AD.PideObjeto(item)
	local r = indices()
	return copia(r and r.objeto[tonumber(item) or 0])
end

-- Máscaras de raza clásicas: Humano 1, Enano 4, Elfo de la noche 8, Gnomo 64 /
-- Orco 2, No-muerto 16, Tauren 32, Trol 128.
local ALIANZA, HORDA = 1 + 4 + 8 + 64, 2 + 16 + 32 + 128
local function tiene(mascara, b) return bit and bit.band(mascara, b) ~= 0 or false end

function AD.Lado(qid)
	local m = AD.Mision(qid)
	local r = m and m.razas
	if not r or r == 0 or not bit then return nil end
	local a, h = tiene(r, ALIANZA), tiene(r, HORDA)
	if a and not h then return "A" end
	if h and not a then return "H" end
	return nil
end

local function jugadorDelJuego()
	local nivel = UnitLevel and N.LeerNumero(UnitLevel("player"))
	local raza, clase
	if UnitRace then raza = N.LeerNumero((select(3, UnitRace("player")))) end
	if UnitClass then clase = N.LeerNumero((select(3, UnitClass("player")))) end
	local Q = rawget(_G, "C_QuestLog")
	local hecha = Q and Q.IsQuestFlaggedCompleted and function(q) return N.Si(Q.IsQuestFlaggedCompleted(q)) end
	-- 1.4.8 (C17): en tu diario (para las que solo se toman con otra activa).
	local Cl = N.Cliente
	local activa = (Cl and Cl.EnMision) and function(q) return Cl.EnMision(q) and true or false end
		or (Q and Q.IsOnQuest and function(q) return N.Si(Q.IsOnQuest(q)) end) or nil
	return { nivel = nivel, raza = raza, clase = clase, hecha = hecha, activa = activa }
end

function AD.Elegible(qid, jugador)
	local m = AD.Mision(qid)
	if not m then return false, "sinDatos" end
	local j = type(jugador) == "table" and jugador or jugadorDelJuego()
	if j.hecha and j.hecha(m.id) then return false, "hecha" end
	if m.min and j.nivel and j.nivel < m.min then return false, "nivel" end
	if bit and m.razas and m.razas > 0 and j.raza and not tiene(m.razas, 2 ^ (j.raza - 1)) then return false, "raza" end
	if bit and m.clases and m.clases > 0 and j.clase and not tiene(m.clases, 2 ^ (j.clase - 1)) then return false, "clase" end
	if j.hecha then
		for _, a in ipairs(m.antes) do
			if a > 0 and not j.hecha(a) then return false, "antes" end
		end
		-- 1.4.8 (C17): de cada grupo «una de», basta una hecha.
		for _, g in ipairs(m.antesUna or {}) do
			local alguna = false
			for _, a in ipairs(g) do if j.hecha(a) then alguna = true break end end
			if not alguna then return false, "antes" end
		end
		-- y en un grupo excluyente (ExclusiveGroup > 0), hecha una ya no salen las otras.
		if m.exclusiva and m.exclusiva > 0 then
			local r = indices()
			for _, otra in ipairs(r and r.exclusivas[m.exclusiva] or {}) do
				if otra ~= m.id and j.hecha(otra) then return false, "excluida" end
			end
		end
	end
	-- 1.4.8 (C17): las que solo se toman con otra en el diario.
	if j.activa and #(m.activaAntes or {}) > 0 then
		local alguna = false
		for _, a in ipairs(m.activaAntes) do if j.activa(a) then alguna = true break end end
		if not alguna then return false, "activa" end
	end
	return true
end

function AD.NivelGris(nivel)
	nivel = tonumber(nivel) or 0
	if nivel <= 5 then return 0 end
	if nivel <= 39 then return nivel - floor(nivel / 10) - 5 end
	if nivel <= 59 then return nivel - floor(nivel / 5) - 1 end
	return nivel - 9
end

function AD.ObjetivosDeObjeto(item)
	local r = indices()
	return copia(r and r.objeto[tonumber(item) or 0])
end

function AD.ObjetivosDePnj(npc)
	local r = indices()
	return copia(r and r.pnj[tonumber(npc) or 0])
end

function AD.MasCerca(ref, mapa, x, y)
	if type(x) ~= "number" or type(y) ~= "number" then return nil end
	local mejor, dm
	for _, l in ipairs(AD.Lugares(ref)) do
		if l.map == mapa then
			local d = sqrt((l.x - x) ^ 2 + (l.y - y) ^ 2)
			if not dm or d < dm then mejor, dm = l, d end
		end
	end
	return mejor, dm
end

function AD.MejorFuente(item)
	local f = AD.Fuentes(item)
	if not f then return nil end
	local mejor
	for _, p in ipairs(f.pnj) do
		if not mejor or (p.pct or 0) > mejor.pct then mejor = { tipo = "pnj", id = p.id, pct = p.pct or 0 } end
	end
	for _, o in ipairs(f.obj) do
		if not mejor or (o.pct or 0) > mejor.pct then mejor = { tipo = "objeto", id = o.id, pct = o.pct or 0 } end
	end
	-- Comprarlo es seguro: gana a cualquier botín que no sea seguro.
	if f.vende[1] and not (mejor and mejor.pct >= 100) then mejor = { tipo = "vende", id = f.vende[1], pct = 100 } end
	return mejor
end

function AD.Mazmorra(id)
	id = tonumber(id)
	if not id then return nil end
	local jefes = {}
	-- (los encuentros por mazmorra y su entrada llegan con su paquete; hoy solo
	-- se sabe el jefe de cada encuentro: AD.JefeDeEncuentro)
	local aprendido = type(AD.DeLoAprendido) == "function" and AD.DeLoAprendido("mazmorra", id, "jefes")
	if type(aprendido) == "table" then jefes = copia(aprendido) end
	if #jefes == 0 then return nil end
	return { id = id, jefes = jefes }
end

local function delJuego(tipo, id)
	if tipo == "objeto" then
		local C = rawget(_G, "C_Item")
		local f = C and C.GetItemNameByID
		if type(f) == "function" then
			local ok, s = pcall(f, id)
			if ok and type(s) == "string" and not N.Secreto(s) and s ~= "" then return s end
		end
	elseif tipo == "mision" then
		local Q = rawget(_G, "C_QuestLog")
		local f = Q and Q.GetTitleForQuestID
		if type(f) == "function" then
			local ok, s = pcall(f, id)
			if ok and type(s) == "string" and not N.Secreto(s) and s ~= "" then return s end
		end
	end
	return nil
end

function AD.Nombre(tipo, id)
	id = tonumber(id)
	if not id or type(tipo) ~= "string" then return nil end
	local s = delJuego(tipo, id)
	if s then return s end
	if type(AD.DeLoAprendido) == "function" then
		local ok, v = pcall(AD.DeLoAprendido, tipo, id, "nombre")
		if ok and type(v) == "string" and v ~= "" then return v end
	end
	return nil
end

---------------------------------------------------------------------------
-- /alfa datos
---------------------------------------------------------------------------
local function idDelBlanco()
	local g = UnitGUID and UnitGUID("target")
	if type(g) ~= "string" or (issecretvalue and issecretvalue(g)) then return nil end
	local tipo, _, _, _, _, id = strsplit("-", g)
	if tipo ~= "Creature" then return nil end
	return tonumber(id)
end

-- Yardas entre tu lugar y el punto más cercano de los datos para ese PNJ (en tu mismo mapa).
function AD.RevisarBlanco()
	local id = idDelBlanco()
	if not id then return nil, "sinBlanco" end
	local C = rawget(_G, "C_Map")
	local ui = C and C.GetBestMapForUnit and C.GetBestMapForUnit("player")
	local pos = ui and C.GetPlayerMapPosition and C.GetPlayerMapPosition(ui, "player")
	if not pos then return id, "sinLugar" end
	local px, py
	if type(pos.GetXY) == "function" then px, py = pos:GetXY() else px, py = pos.x, pos.y end
	if type(px) ~= "number" or (issecretvalue and issecretvalue(px)) then return id, "sinLugar" end
	local ok, c, mundo = pcall(C.GetWorldPosFromMapPos, ui, vector(px, py))
	if not ok or not mundo then return id, "sinLugar" end
	local yx, yy
	if type(mundo.GetXY) == "function" then yx, yy = mundo:GetXY() else yx, yy = mundo.x, mundo.y end
	local mejor
	for _, p in ipairs(AD.Mundo(id)) do
		if p.c == c then
			local d = sqrt((p.wx - yx) ^ 2 + (p.wy - yy) ^ 2) - (p.r or 0)
			if not mejor or d < mejor then mejor = d end
		end
	end
	-- Y el mismo punto pasado al mapa por el juego (la conversión que usa Alfa).
	local enMapa
	for _, l in ipairs(AD.Lugares(id)) do
		if l.map == ui then
			local d = sqrt((l.x - px * 100) ^ 2 + (l.y - py * 100) ^ 2)
			if not enMapa or d < enMapa then enMapa = d end
		end
	end
	return id, mejor and math.max(0, floor(mejor + 0.5)) or nil, enMapa
end

function AD.Comando()
	if not AD.Cargar() then
		-- 1.4.7 (C3): el motivo que dio el juego; apagado, con «Activar».
		local m, texto = AD.Motivo()
		if not texto then texto = enCombate() and L["Los datos de Alfa se cargan al salir de combate."] or L["No encontré el paquete Alfa_Datos: reinstala Alfa."] end
		local K = N.Kit
		if (m == "DISABLED" or m == "DEP_DISABLED") and K and K.Aviso then
			K.Aviso({ titulo = L["Los datos de Alfa"], texto = texto, icono = "ic-info", lya = false,
				acciones = { { texto = L["Activar"], alClic = function()
					if AD.Activar() then
						K.Aviso({ titulo = L["Los datos de Alfa"], texto = L["Listo: activados y cargados."], icono = "ic-exito", lya = false })
					else
						local _, t2 = AD.Motivo()
						N.Imprimir(t2 or texto)
					end
				end } } })
		else
			N.Imprimir(texto)
		end
		return
	end
	N.Imprimir(format(L["Datos de Alfa: %d misiones, %d PNJ y %d objetos del mundo."],
		AD.Cuantos("misiones"), AD.Cuantos("pnj"), AD.Cuantos("objetos_mundo")))
	local id, yd, enMapa = AD.RevisarBlanco()
	if not id then
		N.Imprimir(L["Pon un PNJ en el blanco y escribe /alfa datos otra vez para revisar dónde lo tienen los datos."])
	elseif yd == "sinLugar" then
		N.Imprimir(L["Aquí el juego no dice dónde estás: prueba afuera."])
	elseif not yd then
		N.Imprimir(format(L["Los datos de Alfa no tienen a ese PNJ (%d) en este continente."], id))
	else
		N.Imprimir(format(L["Los datos de Alfa ponen a ese PNJ (%d) a %d yardas de ti%s."], id, yd,
			enMapa and format(L[" (en tu mapa, a %.1f puntos)"], enMapa) or L[" (pero no en tu mapa)"]))
	end
end

if N.Comando then
	N.Comando("datos", function() AD.Comando() end, L["los datos propios de Alfa: cuántos hay y dónde pone a tu blanco"])
end
