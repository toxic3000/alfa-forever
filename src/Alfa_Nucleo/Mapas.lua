-- Alfa - Núcleo: mide los mapas del juego (1.4.6). toxic3000 / La Jauría. GPL-3.0.
--
-- Fase 2 de docs/PLAN-SIN-POLESTAR.md: los datos propios de Alfa (tools/datos.py)
-- vienen en coordenadas del mundo (las de las bases de servidores) y hay que
-- pasarlas a cada mapa. Para eso hace falta, de cada mapa, su marco en el mundo
-- y, de cada continente, qué zona hay en cada punto (los marcos de las zonas se
-- enciman en los bordes: solo el juego sabe de quién es cada pedazo).
-- Hasta hoy eso salía de lo que Polestar leyó del cliente; ahora lo mide Alfa
-- en el juego, con lo que el propio juego dice:
--   C_Map.GetWorldPosFromMapPos  esquinas de cada mapa en el mundo
--   C_Map.GetMapInfoAtPosition   la zona en cada punto de un continente
--
--   /alfa mapas                  mide todo, poco a poco y fuera de combate
--   N.Mapas.Medir()              lo mismo
--   N.Mapas.Midiendo() -> bool
--   N.Mapas.AMedias() -> 0-100 | nil  (1.4.8, C10: una medición que un /reload dejó a medias)
--   N.Mapas.Marco(uiMapID) -> { c, top, left, bottom, right } | nil
--   N.Mapas.ZonaEn(filas, lado, x, y) -> uiMapID | 0   (lee la rejilla guardada)
-- Queda en AlfaNucleoDB.mapas (se escribe al salir o con /reload) y
-- tools/mapas.py lo pasa a tools/mapas.json. Solo números: ningún nombre.

local _, N = ...
local L = N.Kit and N.Kit.L or N.Textos(N.EN)

local type, pcall, pairs, rawget, tostring, tonumber, floor, min = type, pcall, pairs, rawget, tostring, tonumber, math.floor, math.min
local format, time = string.format, rawget(_G, "time")
local concat, gmatch = table.concat, string.gmatch

local Mp = {}
N.Mapas = Mp

Mp.TOPE = 3000      -- uiMapID más alto que se revisa
Mp.LADO = 400       -- celdas por lado de la rejilla de cada continente
Mp.MS = 6           -- milisegundos de trabajo por cuadro
local CLAVE = "nucleo.mapas"
local CONTINENTE, ZONA = 2, 3

local tarea -- lo que se está midiendo: { fase, id, marcos, continentes, ci, fila, rejilla }

local function vec(x, y)
	local cv = rawget(_G, "CreateVector2D")
	if type(cv) == "function" then return cv(x, y) end
	return { x = x, y = y, GetXY = function(s) return s.x, s.y end }
end

local function xy(v)
	if type(v) ~= "table" then return nil end
	if type(v.GetXY) == "function" then return v:GetXY() end
	return v.x, v.y
end

local function cmap() return rawget(_G, "C_Map") end

local function redondo(v) return floor(v * 1000 + 0.5) / 1000 end

function Mp.Marco(id)
	local C = cmap()
	if not (C and C.GetWorldPosFromMapPos) then return nil end
	local ok, c, p0 = pcall(C.GetWorldPosFromMapPos, id, vec(0, 0))
	if not ok or not c or not p0 then return nil end
	local ok2, c2, p1 = pcall(C.GetWorldPosFromMapPos, id, vec(1, 1))
	if not ok2 or c2 ~= c or not p1 then return nil end
	-- La esquina de arriba a la izquierda del mapa da (arriba, izquierda) en el mundo.
	local top, left = xy(p0)
	local bottom, right = xy(p1)
	top, left, bottom, right = tonumber(top), tonumber(left), tonumber(bottom), tonumber(right)
	if not (top and left and bottom and right) or top == bottom or left == right then return nil end
	return { c = c, top = redondo(top), left = redondo(left), bottom = redondo(bottom), right = redondo(right) }
end

-- La zona (tipo 3) en un punto de un continente: sube por los padres si el
-- juego da una mazmorra o un pedazo más chico; 0 si no hay zona.
local function zonaEn(cont, x, y)
	local C = cmap()
	local ok, info = pcall(C.GetMapInfoAtPosition, cont, x, y)
	local n = 0
	while ok and type(info) == "table" and n < 6 do
		if info.mapType == ZONA then return info.mapID or 0 end
		if info.mapType == nil or info.mapType <= CONTINENTE or not info.parentMapID then return 0 end
		ok, info = pcall(C.GetMapInfo, info.parentMapID)
		n = n + 1
	end
	return 0
end

-- Una fila de la rejilla en corto: «zona*veces,zona*veces».
local function fila(cont, j)
	local lado = Mp.LADO
	local y = (j + 0.5) / lado
	local partes, ultima, veces = {}, nil, 0
	for i = 0, lado - 1 do
		local z = zonaEn(cont, (i + 0.5) / lado, y)
		if z == ultima then
			veces = veces + 1
		else
			if ultima then partes[#partes + 1] = ultima .. "*" .. veces end
			ultima, veces = z, 1
		end
	end
	partes[#partes + 1] = tostring(ultima) .. "*" .. veces
	return concat(partes, ",")
end

function Mp.ZonaEn(filas, lado, x, y)
	if type(filas) ~= "table" then return 0 end
	lado = lado or Mp.LADO
	x, y = tonumber(x), tonumber(y)
	if not (x and y) or x < 0 or y < 0 then return 0 end
	-- 1.4.7 (C9): x = 1 o y = 1 (la orilla de abajo o la derecha) es la última
	-- casilla, como zona_en de tools/datos.py; antes se salía de la rejilla.
	local j = min(lado - 1, floor(y * lado))
	local f = filas[j + 1]
	if type(f) ~= "string" then return 0 end
	local i, cuenta = min(lado - 1, floor(x * lado)), 0
	for z, v in gmatch(f, "(%d+)%*(%d+)") do
		cuenta = cuenta + tonumber(v)
		if i < cuenta then return tonumber(z) end
	end
	return 0
end

local function guardar(t)
	AlfaNucleoDB = type(AlfaNucleoDB) == "table" and AlfaNucleoDB or {}
	local version, build = nil, nil
	if GetBuildInfo then version, build = GetBuildInfo() end
	AlfaNucleoDB.mapas = {
		cuando = type(time) == "function" and time() or 0,
		juego = tostring(version or "?") .. "." .. tostring(build or "?"),
		lado = Mp.LADO,
		marcos = t.marcos,
		rejilla = t.rejilla,
	}
end

-- 1.4.8 (C10): lo que va medido vive en AlfaNucleoDB.mapasMidiendo (el juego
-- lo guarda al recargar): tras un /reload a medias, /alfa mapas (y la entrada
-- siguiente, sola) sigue donde iba, en vez de empezar de cero. Si cambió la
-- versión del juego, se empieza de nuevo.
local function juegoActual()
	local version, build = nil, nil
	if GetBuildInfo then version, build = GetBuildInfo() end
	return tostring(version or "?") .. "." .. tostring(build or "?")
end
local FORMA = { fase = 1, id = 1, marcos = {}, continentes = {}, rejilla = {}, ci = 1, fila = 0, juego = "" }
local function guardada()
	local db = type(AlfaNucleoDB) == "table" and AlfaNucleoDB
	local t = db and db.mapasMidiendo
	if type(t) ~= "table" then return nil end
	N.Forma(t, FORMA)
	if t.juego ~= juegoActual() or (t.fase ~= 1 and t.fase ~= 2) or t.id < 1 then
		db.mapasMidiendo = nil
		return nil
	end
	return t
end
local function anotarTarea(t)
	AlfaNucleoDB = type(AlfaNucleoDB) == "table" and AlfaNucleoDB or {}
	AlfaNucleoDB.mapasMidiendo = t
end
-- -> qué tanto va (0-100), o nil si no hay una medición a medias
function Mp.AMedias()
	local t = tarea or guardada()
	if not t then return nil end
	if t.fase == 1 then return floor(50 * (t.id - 1) / Mp.TOPE) end
	local nc = math.max(1, #t.continentes)
	return min(99, 50 + floor(50 * ((t.ci - 1) + t.fila / Mp.LADO) / nc))
end

local function terminar(t)
	N.Quitar(CLAVE)
	tarea = nil
	if type(AlfaNucleoDB) == "table" then AlfaNucleoDB.mapasMidiendo = nil end
	local nm, nc = 0, #t.continentes
	for _ in pairs(t.marcos) do nm = nm + 1 end
	if nm == 0 then
		N.Imprimir(L["No pude medir los mapas: el juego no dio dónde está cada uno."])
		return
	end
	guardar(t)
	N.Imprimir(format(L["Mapas medidos: %d mapas y %d continentes. Se guardan al salir del juego o al recargar la interfaz."], nm, nc))
end

local function paso()
	local t = tarea
	if not t then return N.Quitar(CLAVE) end
	local reloj = rawget(_G, "debugprofilestop")
	local inicio = reloj and reloj() or 0
	local function queda()
		return not reloj or (reloj() - inicio) < Mp.MS
	end
	local C = cmap()
	repeat
		if t.fase == 1 then
			local id = t.id
			local info = C.GetMapInfo and C.GetMapInfo(id)
			if type(info) == "table" then
				local m = Mp.Marco(id)
				if m then
					m.tipo, m.padre = info.mapType, info.parentMapID
					t.marcos[id] = m
					if info.mapType == CONTINENTE and C.GetMapInfoAtPosition then t.continentes[#t.continentes + 1] = id end
				end
			end
			t.id = id + 1
			if t.id > Mp.TOPE then t.fase, t.ci, t.fila = 2, 1, 0 end
		else
			local cont = t.continentes[t.ci]
			if not cont then return terminar(t) end
			local r = t.rejilla[cont] or {}
			t.rejilla[cont] = r
			r[t.fila + 1] = fila(cont, t.fila)
			t.fila = t.fila + 1
			if t.fila >= Mp.LADO then t.ci, t.fila = t.ci + 1, 0 end
		end
	until not queda()
end

function Mp.Midiendo() return tarea ~= nil end

-- Para el banco: como un /reload a medias (se olvida lo de esta sesión; lo
-- guardado en AlfaNucleoDB.mapasMidiendo se queda).
function Mp.OlvidarSesion()
	N.Quitar(CLAVE)
	tarea = nil
end

function Mp.Medir()
	if tarea then
		N.Imprimir(L["Ya estoy midiendo los mapas; te aviso al terminar."])
		return false
	end
	local C = cmap()
	if not (C and C.GetMapInfo and C.GetWorldPosFromMapPos) then
		N.Imprimir(L["No pude medir los mapas: el juego no dio dónde está cada uno."])
		return false
	end
	local vieja = guardada()
	if vieja then
		tarea = vieja
		N.Imprimir(format(L["Sigo midiendo los mapas donde me quedé (%d %%)..."], Mp.AMedias() or 0))
	else
		tarea = { fase = 1, id = 1, marcos = {}, continentes = {}, rejilla = {}, ci = 1, fila = 0, juego = juegoActual() }
		N.Imprimir(L["Midiendo los mapas del juego para los datos propios de Alfa (fuera de combate, unos segundos)..."])
	end
	anotarTarea(tarea)
	N.Cada(CLAVE, 0.02, paso, { ya = true, fueraDeCombate = true })
	return true
end

-- Al entrar, una medición que quedó a medias sigue sola (sin prisa: a los 10 s).
if N.AlConectar then
	N.AlConectar(function()
		if not guardada() then return end
		if N.Una then N.Una("nucleo.mapasSeguir", 10, function() if not tarea and guardada() then Mp.Medir() end end)
		else Mp.Medir() end
	end)
end

if N.Comando then
	N.Comando("mapas", function() Mp.Medir() end, L["mide los mapas del juego para los datos propios de Alfa"])
end
