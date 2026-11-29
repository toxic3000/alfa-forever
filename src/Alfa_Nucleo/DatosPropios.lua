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
--   AlfaDatos.Lugares(ref) -> { { map, x, y, r }, ... }   (ref: PNJ > 0, objeto < 0;
--       map = uiMapID y x, y de 0 a 100, como el resto de Alfa; r en yardas)
--   AlfaDatos.Mundo(ref) -> { { c, wx, wy, r }, ... }       (los mismos, en el mundo)
--   AlfaDatos.Fuentes(itemID) -> { pnj = { { id, pct } }, obj = { { id, pct } }, vende = { id, ... } } | nil
--   AlfaDatos.Botin(npcID) -> { { id, pct, mision }, ... } | nil   (solo jefes; 1.4.6, mapa)
--   AlfaDatos.JefeDeEncuentro(encuentro) -> npcID | nil   (el número de ENCOUNTER_START)
--   AlfaDatos.Cuantos(tipo) -> número de registros ("misiones", "pnj", "objetos_mundo", "objetos", "botin", "encuentros")
-- /alfa datos: si el paquete está y, con un PNJ en el blanco, a cuántas yardas lo
-- ponen los datos de Alfa de donde lo tienes (para revisar los datos en el juego).

local _, N = ...
local L = N.Kit and N.Kit.L or N.Textos(N.EN)

local type, pcall, rawget, tonumber, tostring, pairs = type, pcall, rawget, tonumber, tostring, pairs
local sqrt, floor, format, gmatch = math.sqrt, math.floor, string.format, string.gmatch

local AD = {}
AlfaDatos = AD
N.DatosPropios = AD

AD.ADDON = "Alfa_Datos"

local crudo = {}   -- tipo -> texto como vino
local indice = {}  -- tipo -> { [id] = línea }
local cache = setmetatable({}, { __mode = "v" }) -- "tipo:id" -> registro armado
local cargado, intentado = false, false

-- Lo llaman los archivos del paquete.
function AD.Agregar(tipo, texto)
	if type(tipo) ~= "string" or type(texto) ~= "string" then return end
	crudo[tipo] = (crudo[tipo] or "") .. "\n" .. texto
	indice[tipo] = nil
	cargado = true
end

local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

function AD.Listo() return cargado end

function AD.Cargar()
	if cargado then return true end
	if intentado or enCombate() then return false end
	intentado = true
	local C = rawget(_G, "C_AddOns")
	local f = (C and C.LoadAddOn) or rawget(_G, "LoadAddOn")
	if type(f) ~= "function" then return false end
	pcall(f, AD.ADDON)
	return cargado
end

-- Para el banco y para volver a intentar tras un /reload a medias.
function AD.Olvidar() crudo, indice, cache, cargado, intentado = {}, {}, setmetatable({}, { __mode = "v" }), false, false end

local function linea(tipo, id)
	id = tonumber(id)
	if not id or not AD.Cargar() then return nil end
	local ix = indice[tipo]
	if not ix then
		ix = {}
		local t = crudo[tipo]
		if t then
			for i, resto in gmatch(t, "\n(%d+)\t([^\n]*)") do ix[tonumber(i)] = resto end
		end
		indice[tipo] = ix
	end
	return ix[id]
end

function AD.Cuantos(tipo)
	if not AD.Cargar() then return 0 end
	linea(tipo, 0)
	local n = 0
	for _ in pairs(indice[tipo] or {}) do n = n + 1 end
	return n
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
	local r = {
		id = tonumber(qid),
		nivel = num(c[1]), min = num(c[2]), razas = num(c[3]), clases = num(c[4]),
		inicio = numeros(c[5]), fin = numeros(c[6]), conObjeto = numeros(c[7]),
		antes = numeros(c[8]), activaAntes = numeros(c[9]), exclusiva = num(c[10]),
		objetivos = numeros(c[11]), area = num(c[12]), oficio = numeros(c[13]),
		limite = num(c[14]), entregaObj = numeros(c[15]),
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
	for _, p in ipairs(AD.Mundo(ref)) do
		local ui, x, y = AD.EnMapa(p.c, p.wx, p.wy)
		if ui then out[#out + 1] = { map = ui, x = x, y = y, r = p.r } end
	end
	cache[clave] = out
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
		N.Imprimir(enCombate() and L["Los datos de Alfa se cargan al salir de combate."] or L["No encontré el paquete Alfa_Datos: reinstala Alfa."])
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

local A = N.A
if A and A.RegisterCommand then
	A.RegisterCommand("datos", function() AD.Comando() end, L["los datos propios de Alfa: cuántos hay y dónde pone a tu blanco"])
end
