-- Alfa - Enciclopedia: lo común (toxic3000 / La Jauría). GPL-3.0.
--
-- 1.5.0: los datos son los propios de Alfa (AlfaDatos) y los del juego
-- (Datos.lua); los nombres, siempre del juego en tu idioma.
--   M.Codex() / M.Datos() -> datos | nil, motivo   los carga (nunca en combate)
--   M.Tarea(nombre, paso, fin)           trabajo por lotes en segundo plano
--   M.Nombre(kind, id), M.Zona(map), M.Coords(x, y), M.Porcentaje(p)
--   M.TIPOS, M.PROFESIONES, M.ROLES, M.RAZAS: los nombres que muestra Alfa

local ADDON, M = ...
local N = AlfaNucleo
M.N, M.K = N, N.Kit
M.L = N.Textos(M.EN)
M.ID = "enciclopedia"

local L = M.L
local type, tonumber, tostring, ipairs, pairs, pcall = type, tonumber, tostring, ipairs, pairs, pcall
local floor, format, max = math.floor, string.format, math.max

M.DOT = "  \194\183  "
M.SEP = " \194\183 "

---------------------------------------------------------------------------
-- 1.5.0: los datos son los de Alfa (Datos.lua: AlfaDatos y el juego). Se
-- cargan la primera vez que abres la enciclopedia (nunca al iniciar sesión ni
-- en combate). M.Codex / M.CodexListo se quedan como nombres de siempre.
---------------------------------------------------------------------------
function M.Codex() return M.Datos() end
function M.CodexListo() return M.DatosListos() end

-- Por qué no hay datos, en palabras del jugador.
-- 1.3.6: sin nombres de carpeta ni códigos; «Revisar Alfa» (Ventana.lua) ayuda con el resto.
function M.MotivoTexto(motivo)
	if motivo == "combat" then return L["Lo abro en cuanto termine la pelea."] end
	if motivo == "disabled" then return L["Los datos de la Enciclopedia están apagados. Revisa Alfa: te digo cuáles prender y cómo."] end
	if motivo == "missing" or motivo == "MISSING" then return L["Faltan los datos de la Enciclopedia: vuelve a instalar Alfa completo."] end
	if motivo == "loading" then return L["Cargando los datos…"] end
	return L["Los datos de la Enciclopedia no cargaron. Revisa Alfa: te digo qué pasa y cómo arreglarlo."]
end

---------------------------------------------------------------------------
-- Trabajo por lotes: cada paso hace un poco y devuelve true al terminar. Se
-- corre en el siguiente cuadro (C_Timer), unos milisegundos por cuadro, y se
-- detiene en combate (sigue al salir).
---------------------------------------------------------------------------
local cola = {}
local programado, pausado = false, false
local PRESUPUESTO = 7   -- ms por cuadro
local MAX_PASOS = 40    -- pasos por cuadro si el reloj no responde

local function reloj()
	local f = debugprofilestop
	if type(f) ~= "function" then return nil end
	local ok, v = pcall(f)
	return ok and type(v) == "number" and v or nil
end

local tick
-- 1.5.9 (tirones): lo que espera a que una tarea termine (pintar la lista, volver a buscar: hasta 20 ms) corre solo,
-- en el cuadro que sigue, si el de ahora ya gastó FIN_APARTE ms. Antes iba encima: en el juego de Toxic, trozos
-- de fondo de 44 a 57 ms. Mientras, la tarea sigue en M.tareas y la cola no avanza.
-- 2.0.0 (8): medido como un pedazo más del trabajo de fondo y con su nombre («origenes (fin)»): el trozo de 19 ms de
-- su sesión salió como «Base.lua:169», sin decir de quién. Si son varios los que esperaban, tras FIN_APARTE ms ya no
-- cabe otro: sigue en el cuadro que viene.
local FIN_APARTE = 3
local terminadas = {}
local function programar()
	if programado or #cola == 0 or #terminadas > 0 then return end
	programado = true
	N.Despues(0, tick)
end

-- 1.5.0 (rendimiento): el cuadro se comparte con el resto de Alfa (N.Tarea) y
-- cada paso puede preguntar M.Sigue() en su vuelta para cortar a tiempo (antes un
-- solo paso de 1500 filas se llevaba 100-400 ms de un cuadro).
local T0 -- el comienzo del pedazo de este cuadro (nil fuera del tick)
function M.Sigue()
	if not T0 then return true end
	local Tr = N.Tarea
	if Tr and Tr.Sigue then return Tr.Sigue(T0) end
	local a = reloj()
	return not (a and a - T0 >= PRESUPUESTO)
end

-- 1.5.0 (rendimiento): lo que pidió la ventana (deVentana) se pausa al cerrarla
-- y sigue al abrirla (M.Reanudar): con la Enciclopedia cerrada no corre nada
-- pesado. Lo que pidió otro módulo con la ventana cerrada («Buscar en todo Alfa»)
-- sí corre.
local function abierta() return not (M.V and M.V.Visible) or M.V.Visible() end
local function siguiente(saltar)
	local libre = abierta()
	for k = 1, #cola do
		local t = cola[k]
		if (libre or not t.deVentana) and not (saltar and saltar[t]) then return t, k end
	end
	return nil
end
function M.Reanudar() programar() end
function M.Pausadas()
	if abierta() then return 0 end
	local n = 0
	for _, t in ipairs(cola) do if t.deVentana then n = n + 1 end end
	return n
end

local avisando = false -- (ya hay un cuadro pedido para lo de `terminadas`)
local corriendoFin = nil -- (la tarea cuyo final corre ahora)
-- El nombre de un pedazo que se pasó de M.PASO_LARGO (nil si no): solo entonces se arma el texto.
local function anotarLargo(nombre, ms)
	if not (ms and ms > M.PASO_LARGO) then return nil end
	local l = M.pasosLargos
	if (l[nombre] or 0) < ms then l[nombre] = ms end
	return "Alfa_Enciclopedia «" .. tostring(nombre) .. "»"
end
-- Lo que esperaba a la tarea t, hasta FIN_APARTE ms -> su nombre si se pasó de largo. Lo que no cupo queda en t.fin.
local function correrFin(t)
	local p0 = reloj()
	local p1
	local antes = corriendoFin
	corriendoFin = t
	repeat
		local fn = table.remove(t.fin, 1)
		if fn then M.K.Llamar(fn, not t.fallo) end
		p1 = reloj()
	until #t.fin == 0 or (p0 and p1 and p1 - p0 >= FIN_APARTE)
	corriendoFin = antes
	return anotarLargo(t.nombre .. " (fin)", p0 and p1 and p1 - p0)
end
local function avisarFin()
	avisando = false
	local t = terminadas[1]
	if not t then return end
	if M.tareas[t.nombre] == t then M.tareas[t.nombre] = nil end
	local Tr = N.Tarea
	if Tr and Tr.Urgente and abierta() then Tr.Urgente("enciclopedia") end
	local t0 = Tr and Tr.Abrir and Tr.Abrir() or reloj()
	local nombre = correrFin(t)
	if Tr and Tr.Cerrar then Tr.Cerrar(t0, nombre) end
	if #t.fin == 0 then
		for j = 1, #terminadas do if terminadas[j] == t then table.remove(terminadas, j) break end end
	end
	if #terminadas > 0 then
		if not avisando then avisando = true N.Despues(0, avisarFin) end
	else
		programar()
	end
end
-- 2.0.0 (8): desde el final de una tarea, algo que sigue en su propio cuadro (pintar tras buscar). Fuera de un
-- final (lo pidió un clic), de una vez.
function M.Luego(fn)
	local t = corriendoFin
	if not t then return fn(true) end
	local l = { nombre = t.nombre .. " (luego)", fin = { fn }, fallo = t.fallo }
	terminadas[#terminadas + 1] = l
	-- (sigue contando como en marcha hasta que corra)
	if not M.tareas[l.nombre] then M.tareas[l.nombre] = l end
end
function M.EnFin() return corriendoFin ~= nil end

tick = function()
	programado = false
	if InCombatLockdown() then pausado = true return end
	if not siguiente() then return end -- (solo quedan las de la ventana, cerrada: M.Reanudar)
	local Tr = N.Tarea
	-- 1.7.0: con la ventana abierta la está esperando el jugador: lo que se arma en un rato libre espera
	if Tr and Tr.Urgente and abierta() then Tr.Urgente("enciclopedia") end
	local t0 = Tr and Tr.Abrir and Tr.Abrir() or reloj()
	T0 = t0
	local pasos = 0
	local esperan = {} -- 1.5.1: las que esperan a otro en este cuadro (las demás siguen)
	local largo, quien = 0, nil -- (1.7.9, 21: el paso más largo de este cuadro y su tarea)
	local nombreFin -- (2.0.0: el final que se pasó, si corrió aquí)
	while #cola > 0 do
		local t, k = siguiente(esperan)
		if not t then break end
		local p0 = reloj()
		local ok, listo = pcall(t.paso)
		local p1 = reloj()
		if p0 and p1 and p1 - p0 > largo then largo, quien = p1 - p0, t end
		if not ok then
			N.Error(listo)
			listo, t.fallo = true, true
		end
		-- (1.5.0: "espera" = espera a otro, p. ej. los índices de AlfaDatos que se
		-- arman en sus propios cuadros: no se le gasta el cuadro dando vueltas)
		-- (1.5.1: solo esa se salta en este cuadro; antes frenaba toda la cola)
		if listo == "espera" then esperan[t] = true listo = false end
		if listo then
			for j = 1, #cola do if cola[j] == t then table.remove(cola, j) break end end
			if #t.fin > 0 then
				local a = reloj()
				local cabe = not (a and t0 and a - t0 >= FIN_APARTE)
				if cabe then
					M.tareas[t.nombre] = nil
					nombreFin = correrFin(t)
				end
				if #t.fin > 0 then terminadas[#terminadas + 1] = t end
				-- (también lo que el final dejó para después: M.Luego)
				if #terminadas > 0 then
					if not avisando then avisando = true N.Despues(0, avisarFin) end
					break
				end
			end
			if M.tareas[t.nombre] == t then M.tareas[t.nombre] = nil end
		end
		pasos = pasos + 1
		if Tr and Tr.Sigue then
			if not Tr.Sigue(t0) then break end
		else
			local ahora = reloj()
			if t0 and ahora then
				if ahora - t0 >= PRESUPUESTO then break end
			elseif pasos >= MAX_PASOS then
				break
			end
		end
	end
	-- 1.7.9 (21): el pedazo dice qué tarea lo hizo largo (antes, «Base.lua:157» para todas: el tirón de 74 ms al
	-- tocar «Buscar en la Enciclopedia» en un jefe no decía cuál). Solo se arma el nombre si pasó de M.PASO_LARGO.
	local nombre = nombreFin or (quien and anotarLargo(quien.nombre, largo))
	if Tr and Tr.Cerrar then Tr.Cerrar(t0, nombre) end
	T0 = nil
	programar()
end
M.PASO_LARGO = 8 -- ms
M.pasosLargos = {} -- nombre de la tarea -> su paso más largo (ms), para el banco y /alfa rendimiento

M.tareas = {} -- nombre -> tarea en la cola

-- nombre: una sola a la vez por nombre (pedirla otra vez suma su `fin`).
-- 1.3.9 (20): primero = true la pone al frente de la cola (los filtros de
-- los objetos no esperan a que se armen los otros catálogos).
function M.Tarea(nombre, paso, fin, primero)
	local t = M.tareas[nombre]
	local deVentana = abierta()
	if t then
		if fin then t.fin[#t.fin + 1] = fin end
		-- (pedida otra vez con la ventana cerrada: la quiere alguien más, que corra)
		if not deVentana and t.deVentana then t.deVentana = false programar() end
		return t
	end
	t = { nombre = nombre, paso = paso, fin = { fin }, deVentana = deVentana }
	M.tareas[nombre] = t
	if primero then table.insert(cola, 1, t) else cola[#cola + 1] = t end
	programar()
	return t
end

function M.Corriendo(nombre) return M.tareas[nombre] ~= nil end

N.Evento("PLAYER_REGEN_ENABLED", function()
	if pausado then
		pausado = false
		programar()
	end
end)

---------------------------------------------------------------------------
-- Nombres y lugares (en el idioma del cliente: los da el juego)
---------------------------------------------------------------------------
-- 1.5.0: los nombres los da el juego, en tu idioma (AlfaDatos.Nombre: C_Item,
-- C_QuestLog, el globo de cada criatura, C_Spell, C_Map) o lo que Alfa aprendió;
-- nunca un paquete de nombres. Lo que el juego aún no sabe se le pide (de a
-- pocos: Nombres.lua) y mientras tanto se dice qué es, sin inventar un nombre.
local TIPO_AD = { item = "objeto", mount = "objeto", pet = "objeto", recipe = "objeto", tabard = "objeto",
	npc = "pnj", rare = "pnj", quest = "mision", object = "objeto_mundo", treasure = "objeto_mundo",
	mountspell = "hechizo", faction = "faccion", instance = "instancia" }
M.TIPO_AD = TIPO_AD
-- id -> nombre (lo que el juego ya contestó en esta sesión). 1.7.8: con tope (M.PNJ_TOPE): en una
-- sesión larga crecía con cada criatura; al pasarlo se vacía (los nombres se vuelven a pedir al juego).
M.PNJ_TOPE = 1500
local pidio = {}  -- "pnj:id" -> momento en que se le preguntó al juego
do
	local cuenta = 0
	M.nombresPnj = setmetatable({}, { __newindex = function(t, k, v)
		if v == nil then return end
		if cuenta >= M.PNJ_TOPE then
			for clave in pairs(t) do t[clave] = nil end
			cuenta = 0
			-- (1.9.1: y se olvida que ya se pidieron; si no, quedaban en «Cargando nombre…» toda la sesión)
			for clave in pairs(pidio) do if clave:sub(1, 4) == "pnj:" then pidio[clave] = nil end end
		end
		cuenta = cuenta + 1
		rawset(t, k, v)
	end })
end
local segundo, directos = 0, 0
M.ESPERA_NOMBRE = 12 -- segundos: «Cargando nombre…» antes de rendirse

-- Las guías propias (Coleccion.lua, Legado.lua): kind "guia", id -> nombre.
M.GUIAS = {}

local function AD() local d = rawget(_G, "AlfaDatos") return type(d) == "table" and d or nil end
local function reloj() return GetTime and GetTime() or 0 end

-- El nombre si ya se sabe, sin preguntarle nada al servidor. -> texto | nil
function M.NombreSiSe(kind, id)
	if id == nil then return nil end
	if kind == "zone" then return M.Zona(id) end
	if kind == "guia" then return M.GUIAS[id] end
	local t = TIPO_AD[kind]
	local D = AD()
	if not (t and D and D.Nombre) then return nil end
	id = tonumber(id)
	if not id then return nil end
	if t == "pnj" then
		local s = M.nombresPnj[id]
		if s then return s end
		-- (lo aprendido en Forever; el globo del juego solo con M.Nombre)
		if type(D.DeLoAprendido) == "function" then
			local ok, v = pcall(D.DeLoAprendido, "pnj", id, "nombre")
			if ok and type(v) == "string" and v ~= "" then return v end
		end
		return nil
	end
	-- 1.5.0 (red): un objeto que el juego no tiene en su caché no se lee aquí: leerlo
	-- (GetItemNameByID/GetItemInfo) ya es pedirlo al servidor, y armar el catálogo
	-- leía así 17 000 objetos de golpe. Se piden de a pocos (M.Nombre, Nombres.lua).
	if t == "objeto" then
		local C = rawget(_G, "C_Item")
		local f = C and C.IsItemDataCachedByID
		if type(f) == "function" then
			local okc, si = pcall(f, id)
			if okc and not si then return nil end
		end
	end
	local ok, s = pcall(D.Nombre, t, id)
	s = ok and s or nil
	if not s and kind == "mountspell" and M.Col and M.Col.NombreDiario then s = M.Col.NombreDiario(id) end
	return s
end

-- Mientras el juego no lo dice: qué es (un cofre, una hierba...) o su número.
local CLASE_OBJETO = { cofre = L["Cofre"], hierba = L["Hierba"], mineral = L["Veta de mineral"], pesca = L["Banco de peces"],
	mision = L["Objeto de misión"], buzon = L["Buzón"] }
function M.NombreProvisional(kind, id)
	local t = TIPO_AD[kind]
	if t == "objeto" then return format(L["Objeto n.º %d"], tonumber(id) or 0) end
	if t == "mision" then return format(L["Misión n.º %d"], tonumber(id) or 0) end
	if t == "pnj" then
		local cuando = pidio["pnj:" .. tostring(id)]
		if cuando and reloj() - cuando < M.ESPERA_NOMBRE then return L["Cargando nombre…"] end
		return format(L["PNJ n.º %d"], tonumber(id) or 0)
	end
	if t == "objeto_mundo" then
		local D = AD()
		local info = D and D.ObjetoMundoInfo and D.ObjetoMundoInfo(tonumber(id))
		return info and CLASE_OBJETO[info.clase] or L["Objeto del mundo"]
	end
	if t == "faccion" then return format(L["Facción %d"], tonumber(id) or 0) end
	if t == "instancia" then return L["Mazmorra"] end
	return tostring(id)
end

-- El nombre para mostrar: el del juego; si aún no lo sabe, se le pide (una
-- vez) y mientras tanto el provisional.
function M.Nombre(kind, id)
	if id == nil then return "?" end
	local s = M.NombreSiSe(kind, id)
	if s then return s end
	if kind == "zone" or kind == "guia" then return tostring(id) end
	local t = TIPO_AD[kind]
	local D = AD()
	local n = tonumber(id)
	if t and D and n then
		local clave = t .. ":" .. n
		if M.esperados then M.esperados[clave] = true end -- 1.7.2: la ficha que se está armando lo espera (Ventana.lua)
		if not pidio[clave] then
			pidio[clave] = reloj()
			if t == "pnj" then
				-- Una vez el globo del juego (si el juego ya lo conoce, contesta al
				-- momento); con muchas filas a la vez (bajando rápido por la lista), las
				-- demás van a la cola de AlfaDatos, de a pocos por segundo.
				local s0 = floor(reloj())
				if s0 ~= segundo then segundo, directos = s0, 0 end
				if directos < 10 then
					directos = directos + 1
					local ok, v = pcall(D.Nombre, "pnj", n)
					if ok and type(v) == "string" and v ~= "" then
						M.nombresPnj[n] = v
						return v
					end
				end
				-- (true: ya lo sabe y no va a avisar)
				local ok, ya = pcall(D.PedirNombre or function() end, "pnj", n)
				if ok and ya == true then
					local ok2, v = pcall(D.Nombre, "pnj", n)
					if ok2 and type(v) == "string" and v ~= "" then
						M.nombresPnj[n] = v
						return v
					end
				end
			elseif (t == "objeto" or t == "mision") and D.PedirNombre then
				pcall(D.PedirNombre, t, n)
			end
		end
	end
	return M.NombreProvisional(kind, id)
end

-- Lo que el juego contestó tarde: los PNJ de la cola de AlfaDatos.
do
	local D = AD()
	if D and D.AlNombre then
		D.AlNombre(function(tipo, id, nombre)
			if tipo == "pnj" and type(nombre) == "string" then M.nombresPnj[id] = nombre end
			if M.AlNombreLlego then M.AlNombreLlego(tipo, id, nombre) end
		end)
	end
end

function M.Zona(map)
	if not map then return nil end
	local Cp = N.Cliente
	local ok, n = pcall(Cp.NombreMapa, map)
	if ok and type(n) == "string" and n ~= "" then return n end
	return nil
end

-- 48.1, 80.5 -> "48,1 · 80,5" (con punto en inglés)
-- 1.3.8: la coma decimal en los idiomas que la usan (12,5 %), el punto en los demás.
local COMA = { esMX = true, esES = true, frFR = true, deDE = true, ruRU = true, ptBR = true }
local DEC = (N.espanol or COMA[N.locale or ""]) and "," or "."
local function decimal(v, cifras)
	local s = format(cifras == 2 and "%.2f" or "%.1f", tonumber(v) or 0)
	if DEC ~= "." then s = s:gsub("%.", DEC) end
	return s
end
M.Decimal = decimal

function M.Coords(x, y)
	if not (x and y) then return nil end
	return decimal(x) .. "  " .. decimal(y)
end

-- "Durotar (48,1  80,5)"
function M.Lugar(map, x, y)
	local z = M.Zona(map)
	local c = M.Coords(x, y)
	if z and c then return z .. " (" .. c .. ")" end
	return z or c
end

-- Mayúsculas que respetan los acentos (string.upper no toca á, é, ñ...).
local MAYUS = {
	["\195\161"] = "\195\129", ["\195\169"] = "\195\137", ["\195\173"] = "\195\141", ["\195\179"] = "\195\147",
	["\195\186"] = "\195\154", ["\195\177"] = "\195\145", ["\195\188"] = "\195\156",
}
function M.Mayus(s)
	if s == nil then return nil end
	s = tostring(s):upper()
	return (s:gsub("\195[\161\169\173\179\186\177\188]", MAYUS))
end

-- 1.3.8: el signo como se escribe en cada idioma: «12 %» en español, francés,
-- alemán y ruso; «12%» en inglés, portugués, coreano y chino.
local CON_ESPACIO = { esMX = true, esES = true, frFR = true, deDE = true, ruRU = true }
local PCT
do
	local loc = N.locale
	if not loc then local ok, l = pcall(GetLocale) loc = ok and l or "esMX" end
	PCT = (N.espanol or CON_ESPACIO[loc]) and " %" or "%"
end
M.PCT = PCT
function M.Porcentaje(p)
	p = tonumber(p)
	if not p then return nil end
	local s
	if p >= 10 then s = tostring(floor(p + 0.5))
	elseif p >= 1 then s = decimal(p)
	else s = format("%.2f", p):gsub("0+$", ""):gsub("%.$", "") if DEC ~= "." then s = s:gsub("%.", DEC) end end
	return s .. PCT
end

-- 12345 -> "12 345"
function M.Miles(n)
	local s = tostring(floor(tonumber(n) or 0))
	local out = s:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	return (out:gsub("^ ", ""))
end

-- El color de una calidad, legible sobre los paneles.
function M.ColorCalidad(q)
	local r, g, b = M.K.ColorDeCalidad(q)
	if not r then return nil end
	local T = N.Kit
	if T and type(T.Legible) == "function" then
		local ok, lr, lg, lb = pcall(T.Legible, r, g, b)
		if ok and lr then return lr, lg, lb end
	end
	return r, g, b
end

local CALIDAD = { [0] = L["Pobre"], [1] = L["Común"], [2] = L["Poco común"], [3] = L["Raro"], [4] = L["Épico"], [5] = L["Legendario"], [6] = L["Artefacto"] }
function M.NombreCalidad(q)
	local s = N.NombreCalidad and N.NombreCalidad(q)
	if type(s) == "string" and s ~= "" then return s end
	return CALIDAD[q]
end

function M.NombreReputacion(n)
	local s = N.NombreReputacion and N.NombreReputacion(n)
	if type(s) == "string" and s ~= "" then return s end
	return n and format(L["Nivel %d"], n) or nil
end

-- "A" | "H" -> nombre del bando
function M.NombreBando(f)
	if f == "A" or f == "Alliance" then return L["Alianza"] end
	if f == "H" or f == "Horde" then return L["Horda"] end
	return nil
end

-- El bando del jugador: "A" | "H" | nil
function M.MiBando()
	local f = N.Cliente.Faccion()
	return f == "Alliance" and "A" or f == "Horde" and "H" or nil
end

function M.MiNivel()
	local ok, p = pcall(N.Cliente.Jugador)
	return ok and p and tonumber(p.level) or 1
end

-- 1.4.9: dónde estás, como punto { map, x, y } (0-100) | nil, sin el motor
-- (antes A.PlayerPoint). Dentro de una instancia el juego no lo da.
function M.Aqui()
	local C = N.Cliente
	if not (C and type(C.PosicionEnMapa) == "function") then return nil end
	local ok, mapa, x, y = pcall(C.PosicionEnMapa)
	if not ok or N.Secreto(mapa) or N.Secreto(x) or N.Secreto(y) then return nil end
	if type(mapa) ~= "number" or type(x) ~= "number" or type(y) ~= "number" then return nil end
	return { map = mapa, x = x, y = y }
end

-- 1.4.9: los niveles de una zona (N.Zonas.Niveles del Núcleo), sin Maps del motor.
function M.NivelesZona(id)
	local Z = N.Zonas
	if not (Z and type(Z.Niveles) == "function") then return nil end
	local ok, lo, hi = pcall(Z.Niveles, id)
	if not ok then return nil end
	return tonumber(lo), tonumber(hi)
end

---------------------------------------------------------------------------
-- Tipos de la enciclopedia
---------------------------------------------------------------------------
M.TIPOS = {
	{ clave = "objeto", texto = L["Objetos"], icono = "ic-bolsas", kinds = { "item", "mount", "pet", "recipe", "tabard" },
		descripcion = L["Armas, armaduras, materiales, recetas y monturas: quién los suelta y quién los vende."] },
	{ clave = "montura", texto = L["Monturas"], icono = "ic-huella", kinds = { "mount" },
		descripcion = L["Todas las monturas: cómo se consigue cada una, qué pide y si ya la tienes."] },
	{ clave = "mascota", texto = L["Mascotas"], icono = "ic-lobo", kinds = { "pet" },
		descripcion = L["Todas las mascotas de compañía: dónde salen, cuánto cuestan y cuáles te faltan."] },
	{ clave = "pnj", texto = L["PNJ"], icono = "ic-personajes", kinds = { "npc" },
		descripcion = L["Dónde está cada uno, lo que vende, lo que suelta y sus misiones."] },
	{ clave = "mision", texto = L["Misiones"], icono = "ic-misiones", kinds = { "quest" },
		descripcion = L["Quién la da, qué pide, qué te dan y qué necesitas antes."] },
	{ clave = "zona", texto = L["Zonas"], icono = "ic-mapa", kinds = { "zone" },
		descripcion = L["Niveles, misiones, raros, mazmorras y servicios de cada zona."] },
	{ clave = "raro", texto = L["Raros"], icono = "ic-raros", kinds = { "rare", "treasure" },
		descripcion = L["Criaturas raras y tesoros: dónde aparecen y lo que sueltan."] },
}
M.TIPO = {}
M.TIPO_DE_KIND = {}
for _, t in ipairs(M.TIPOS) do
	M.TIPO[t.clave] = t
	-- Las monturas y mascotas también están en Objetos, pero se abren en su tipo.
	for _, k in ipairs(t.kinds) do M.TIPO_DE_KIND[k] = t.clave end
end
M.TIPO_DE_KIND.mountspell = "montura"
M.ES_OBJETO = { item = true, mount = true, pet = true, recipe = true, tabard = true }

-- Lo que pide quien abre la enciclopedia (los tipos del motor y los de Alfa).
local ALIAS = {
	item = "item", objeto = "item", mount = "mount", montura = "mount", pet = "pet", mascota = "pet",
	recipe = "recipe", receta = "recipe", tabard = "tabard", tabardo = "tabard",
	npc = "npc", pnj = "npc", quest = "quest", mision = "quest", ["misión"] = "quest",
	zone = "zone", zona = "zone", rare = "rare", raro = "rare", treasure = "treasure", tesoro = "treasure",
	object = "object", instance = "instance", mazmorra = "instance", dungeon = "instance",
	mountspell = "mountspell", guia = "guia",
}
function M.KindDe(tipo) return type(tipo) == "string" and ALIAS[tipo:lower()] or nil end

---------------------------------------------------------------------------
-- Palabras del juego en las de Alfa
---------------------------------------------------------------------------
M.PROFESIONES = {
	[171] = L["Alquimia"], [164] = L["Herrería"], [333] = L["Encantamiento"], [202] = L["Ingeniería"],
	[182] = L["Herboristería"], [165] = L["Peletería"], [186] = L["Minería"], [393] = L["Desuello"],
	[197] = L["Sastrería"], [185] = L["Cocina"], [356] = L["Pesca"], [129] = L["Primeros auxilios"],
}

function M.NombreProfesion(linea)
	if M.PROFESIONES[linea] then return M.PROFESIONES[linea] end
	-- 1.5.0: el nombre que da el juego (M.Lk, Datos.lua)
	local n = M.Lk and M.Lk.ProfessionName and M.Lk.ProfessionName(linea)
	return n or L["Profesión"]
end

local CLASES = {
	WARRIOR = L["Guerrero"], PALADIN = L["Paladín"], HUNTER = L["Cazador"], ROGUE = L["Pícaro"], PRIEST = L["Sacerdote"],
	SHAMAN = L["Chamán"], MAGE = L["Mago"], WARLOCK = L["Brujo"], DRUID = L["Druida"],
}
function M.NombreClase(archivo)
	local s = type(LOCALIZED_CLASS_NAMES_MALE) == "table" and LOCALIZED_CLASS_NAMES_MALE[archivo]
	if type(s) == "string" and s ~= "" then return s end
	return CLASES[archivo] or archivo
end

M.RAZAS = {
	Human = L["Humanos"], Orc = L["Orcos"], Dwarf = L["Enanos"], NightElf = L["Elfos de la noche"], Scourge = L["No-muertos"],
	Undead = L["No-muertos"], Tauren = L["Tauren"], Gnome = L["Gnomos"], Troll = L["Trols"], Skyborne = L["Celestes"],
}

-- Los roles de los PNJ (Codex.WithRole) que se filtran y se muestran.
M.ROLES = {
	{ clave = "vendor", texto = L["Vendedores"], uno = L["Vendedor"], icono = "map:vendor" },
	{ clave = "repair", texto = L["Reparación"], uno = L["Repara"], icono = "map:repair" },
	{ clave = "trainer", texto = L["Instructores"], uno = L["Instructor"], icono = "map:trainer-profession" },
	{ clave = "flightmaster", texto = L["Maestros de vuelo"], uno = L["Maestro de vuelo"], icono = "map:flightmaster" },
	{ clave = "innkeeper", texto = L["Posaderos"], uno = L["Posadero"], icono = "map:inn" },
	{ clave = "banker", texto = L["Banqueros"], uno = L["Banquero"], icono = "map:bank" },
	{ clave = "auctioneer", texto = L["Subastadores"], uno = L["Subastador"], icono = "map:auction" },
	{ clave = "stablemaster", texto = L["Maestros de establos"], uno = L["Maestro de establos"], icono = "map:stable" },
	{ clave = "battlemaster", texto = L["Maestros de batalla"], uno = L["Maestro de batalla"], icono = "map:battlemaster" },
	{ clave = "spirithealer", texto = L["Ángeles de la resurrección"], uno = L["Ángel de la resurrección"], icono = "map:ankh" },
	{ clave = "weapon", texto = L["Maestros de armas"], uno = L["Maestro de armas"], icono = "map:trainer-weapon" },
}
M.ROL = {}
for _, r in ipairs(M.ROLES) do M.ROL[r.clave] = r end

-- El nombre de un rol del Codex ("trainer:197", "class:MAGE", "sells:food").
function M.NombreRol(rol)
	if type(rol) ~= "string" then return nil end
	if M.ROL[rol] then return M.ROL[rol].uno end
	local linea = rol:match("^trainer:(%d+)$")
	if linea then return format(L["Instructor de %s"], M.NombreProfesion(tonumber(linea))) end
	local clase = rol:match("^class:(%u+)$")
	if clase then return format(L["Instructor de %s"], M.NombreClase(clase)) end
	return nil
end

-- Una fila de un índice inverso guarda objeto y probabilidad en un número:
-- id * 10000 + probabilidad en centésimas (0: no se sabe). Tope 99,99: el
-- 100 % (10000) se comería el id (se leería como el objeto siguiente).
function M.Empacar(id, p)
	p = tonumber(p)
	local c = p and p > 0 and floor(math.min(p, 99.99) * 100 + 0.5) or 0
	return id * 10000 + c
end
function M.Desempacar(v)
	local id = floor(v / 10000)
	local c = v % 10000
	return id, c > 0 and c / 100 or nil
end

-- 1.4.0: un secreto no es un número que se pueda usar (antes pasaba tal cual).
function M.num(v, d) if N.Secreto(v) then return d or 0 end return type(v) == "number" and v or (d or 0) end
