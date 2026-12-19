-- Alfa - Rutas: lo que se sabe sin armar el índice (toxic3000 / La Jauría). GPL-3.0.
-- 1.3.2
--
-- Lo que necesita saber «dónde» desde el principio, sin el índice de misiones:
--   * a quién se entrega una misión y dónde está (la piedra de hogar a
--     tiempo, Hogar.lua, con Vuelta.Listas(true));
--   * a qué enemigos pide matar o de quién sale lo que pide, y dónde andan
--     («Sube al nivel N»: dónde rinde más, Nivel.lua).
-- 1.4.6: de los datos propios de Alfa (AlfaDatos, Alfa_Nucleo/DatosPropios.lua;
-- se cargan solos, fuera de combate, la primera vez que hacen falta).
-- 1.5.0: solo de ellos (lo de Forever que aún no aprendieron no sale: nil).
--
--   Ligero.Listo() -> bool
--   Ligero.Entrega(qid, desde, todo) -> punto { map, x, y, f, kind, id, name } | nil
--       (sin desde: desde tu lugar; 1.4.8. todo, 1.5.9: lo de Lg.DelJuego)
--   Ligero.Enemigos(qid) -> { { npc | obj, nombre, spawns = { { map, x, y, f } } }, ... }
--       (obj: un objeto del mundo que suelta lo que pide o que pide usar; 1.4.7)
--   Ligero.Nivel(qid) -> nivel de la misión | nil
--   Ligero.Fuente(qid) -> "alfa" | nil

local ADDON, M = ...
local Lg = {}
M.Ligero = Lg

local type, ipairs, tonumber, pcall, rawget = type, ipairs, tonumber, pcall, rawget
local sqrt = math.sqrt

local MAX_FUENTES = 3 -- de quién sale un objeto: los que más lo sueltan

local function CP() return AlfaNucleo.Cliente end

local function AD() return rawget(_G, "AlfaDatos") end

local function propios()
	local D = AD()
	return D and D.Cargar and D.Cargar() and D or nil
end

function Lg.Listo()
	return propios() ~= nil
end

-- La misión en los datos propios de Alfa (o nil: Forever, o el paquete no está).
local function propia(qid)
	local D = propios()
	local m = D and D.Mision(tonumber(qid))
	return m, D
end

-- "alfa" | nil: de dónde sale lo que se sabe de esa misión.
function Lg.Fuente(qid)
	if propia(qid) then return "alfa" end
	return nil
end

local function vector(x, y)
	local cv = rawget(_G, "CreateVector2D")
	if type(cv) == "function" then return cv(x, y) end
	return { x = x, y = y, GetXY = function(v) return v.x, v.y end }
end

-- 1.5.0 (C31): un punto de un mapa en el mundo, siempre por el juego
-- (C_Map.GetWorldPosFromMapPos). Las coordenadas «de la época clásica» (f = "e")
-- eran del motor (sus marcos de zona); ya no se convierten: sin el juego, nil.
local function mundo(map, x, y, f)
	if f == "e" then return nil end
	local C = rawget(_G, "C_Map")
	if not (C and C.GetWorldPosFromMapPos and map and x and y) then return nil end
	local ok, c, pos = pcall(C.GetWorldPosFromMapPos, map, vector(x / 100, y / 100))
	if not (ok and c and (type(pos) == "table" or type(pos) == "userdata")) then return nil end
	if issecretvalue and (issecretvalue(c) or issecretvalue(pos)) then return nil end
	local wx, wy
	if pos.GetXY then wx, wy = pos:GetXY() else wx, wy = pos.x, pos.y end
	if type(wx) == "number" and type(wy) == "number" then return c, wx, wy end
	return nil
end
Lg.Mundo = mundo -- (el banco)

-- El nombre: el del juego o lo que Alfa aprendió de Forever (AlfaDatos.Nombre).
local function nombreDe(ref)
	local D = AD()
	if D and D.Nombre and type(ref) == "number" and ref ~= 0 then
		local ok, n = pcall(D.Nombre, ref > 0 and "pnj" or "objeto_mundo", ref > 0 and ref or -ref)
		if ok and type(n) == "string" and n ~= "" then return n end
		if D.PedirNombre then pcall(D.PedirNombre, ref > 0 and "pnj" or "objeto_mundo", ref > 0 and ref or -ref) end
	end
	return nil
end

-- Con los datos propios: el lugar más cercano a `desde` de cada PNJ u objeto.
-- 1.4.7 (R12/C1): cada lugar trae su propio punto del mundo (c, wx, wy). Antes
-- se emparejaba Lugares[i] con Mundo[i], pero Lugares se salta los puntos que
-- no caen en ningún mapa: con uno saltado, cada lugar medía la distancia del
-- siguiente y la entrega «más cercana» salía en la otra punta.
local function entregaPropia(m, D, desde)
	local dc, dx, dy
	if desde then dc, dx, dy = mundo(desde.map, desde.x, desde.y, desde.f) end
	local mejor, md
	for _, ref in ipairs(m.fin) do
		for _, p in ipairs(D.Lugares(ref)) do
			local d = 1e9
			if dc and p.c and p.wx and p.wy then
				if p.c == dc then d = sqrt((p.wx - dx) ^ 2 + (p.wy - dy) ^ 2) else d = 1e8 end
			end
			if not md or d < md then
				md = d
				mejor = { map = p.map, x = p.x, y = p.y, kind = ref > 0 and "npc" or "object", id = ref > 0 and ref or -ref, ref = ref }
			end
		end
	end
	if mejor then mejor.name = nombreDe(mejor.ref) mejor.ref = nil end
	return mejor
end

-- 1.4.8 (C28): sin `desde`, tu lugar (antes salía la primera aparición del
-- PNJ, que podía estar en la otra punta del mundo).
local function aqui()
	local Cp = CP()
	local ok, mapa, x, y = pcall(Cp and Cp.PosicionEnMapa or function() end)
	if ok and mapa and type(x) == "number" and type(y) == "number" then return { map = mapa, x = x, y = y } end
	return nil
end
Lg.Aqui = aqui

function Lg.Entrega(qid, desde, todo)
	if desde == nil then desde = aqui() end
	local m, D = propia(qid)
	if m and #m.fin > 0 then
		local p = entregaPropia(m, D, desde)
		if p then return p end
	end
	-- 1.5.5: sin datos (las de Forever), lo que marca el juego para una ya lista
	-- (la vuelta para entregar, Vuelta.lua, y la piedra a tiempo, Hogar.lua)
	local Cp = CP()
	local okL, lista = pcall(function() return Cp and Cp.ListaParaEntregar and Cp.ListaParaEntregar(tonumber(qid)) end)
	if okL and lista and Lg.DelJuego then return Lg.DelJuego(qid, todo) end
	return nil
end

function Lg.Nivel(qid)
	local m = propia(qid)
	if m and type(m.nivel) == "number" and m.nivel > 0 then return m.nivel end
	return nil
end

-- 1.4.7 (C24): también los objetos del mundo: los que sueltan lo que pide
-- (cofres, plantas, cajas: Fuentes(item).obj) y los que pide usar (objetivo de
-- tipo 3). Esos van con obj = id (y sin npc: no son enemigos ni dan XP).
local function enemigosPropios(m, D)
	local out, vistos = {}, {}
	local function sumar(ref)
		if type(ref) ~= "number" or ref == 0 or vistos[ref] then return end
		vistos[ref] = true
		local s = {}
		for _, p in ipairs(D.Lugares(ref)) do s[#s + 1] = { map = p.map, x = p.x, y = p.y } end
		if #s == 0 then return end
		if ref > 0 then
			out[#out + 1] = { npc = ref, nombre = nombreDe(ref), spawns = s }
		else
			out[#out + 1] = { obj = -ref, nombre = nombreDe(ref), spawns = s }
		end
	end
	local ob = m.objetivos
	for i = 1, #ob, 3 do
		local tipo, id = ob[i], ob[i + 1]
		if type(id) == "number" and id > 0 then
			if tipo == 1 then
				sumar(id)
			elseif tipo == 2 then
				local f = D.Fuentes(id)
				for k = 1, f and math.min(#f.pnj, MAX_FUENTES) or 0 do sumar(f.pnj[k].id) end
				for k = 1, f and math.min(#f.obj, MAX_FUENTES) or 0 do
					local o = f.obj[k].id
					if type(o) == "number" and o > 0 then sumar(-o) end
				end
			elseif tipo == 3 then
				sumar(-id)
			end
		end
	end
	return out
end

function Lg.Enemigos(qid)
	local m, D = propia(qid)
	if m then return enemigosPropios(m, D) end
	return {}
end

---------------------------------------------------------------------------
-- 1.5.5: el respaldo del juego, para las misiones que los datos de Alfa no
-- traen (las propias de Forever, id 30000 o más). Antes solo «Llévame»
-- (IrMision.lua) lo usaba; ahora también la flecha de la guía (MotorPasos.lua,
-- P.Lugar) y, con ella, el aro «úsalo ya» del objeto de misión.
--   Lg.DelJuego(qid) -> { map, x, y } (0-100) | nil
--       1) C_QuestLog.GetNextWaypoint(qid): el siguiente punto que da el juego;
--       2) C_QuestLog.GetQuestsOnMap del mapa donde estás (y del que lo
--          contiene): la marca de la misión en el mapa (su zona de objetivos
--          o, lista, quien la recibe).
--       3) 1.5.9, con todo (lo que pides con un clic: «Entregar lo listo»): su marca en los
--          mapas de las demás zonas, y lo que Alfa sabe de las historias de Forever. Antes, una
--          lista para entregar en otra zona se quedaba fuera: «no sé dónde se entrega».
--       El punto trae fijo = true si es de verdad su lugar (una marca), no una parada del camino (1).
--   Lg.OlvidarJuego()  (lo llaman los cambios del registro, de zona y de puntos)
-- Costo: una pregunta por misión y una lista por mapa, guardadas 30 s (o hasta
-- que el juego avisa que algo cambió); lo que no tiene punto también se guarda.
-- Nunca dentro de una mazmorra; todo con pcall y N.LeerNumero (secretos fuera).
---------------------------------------------------------------------------
local DURA_JUEGO = 30
local porMision, porMapa = {}, {}
Lg.consultasJuego = 0 -- (el banco: cuántas veces se le preguntó al juego)

local function ahora() return GetTime and GetTime() or 0 end
local function leer(v) return AlfaNucleo.LeerNumero(v, nil) end

function Lg.OlvidarJuego()
	for k in pairs(porMision) do porMision[k] = nil end
	for k in pairs(porMapa) do porMapa[k] = nil end
end

local function enInstancia()
	local f = rawget(_G, "IsInInstance")
	if type(f) ~= "function" then return false end
	local ok, dentro = pcall(f)
	return ok and dentro == true
end

-- La lista de marcas de misiones de un mapa (guardada por mapa).
local function marcasDe(QL, mapa)
	local e = porMapa[mapa]
	local t = ahora()
	if e and t - e.t < DURA_JUEGO then return e.l end
	local l = {}
	Lg.consultasJuego = Lg.consultasJuego + 1
	local ok, lista = pcall(QL.GetQuestsOnMap, mapa)
	for _, x in ipairs(ok and type(lista) == "table" and lista or {}) do
		if type(x) == "table" then
			local id, px, py = leer(x.questID), leer(x.x), leer(x.y)
			if id and px and py and (px > 0 or py > 0) then l[id] = { map = mapa, x = px * 100, y = py * 100 } end
		end
	end
	porMapa[mapa] = { t = t, l = l }
	return l
end

local function preguntar(qid)
	local QL = rawget(_G, "C_QuestLog")
	if type(QL) ~= "table" then return nil end
	if type(QL.GetNextWaypoint) == "function" then
		Lg.consultasJuego = Lg.consultasJuego + 1
		local ok, mapa, x, y = pcall(QL.GetNextWaypoint, qid)
		if ok then mapa, x, y = leer(mapa), leer(x), leer(y) end
		if ok and mapa and x and y and (x > 0 or y > 0) then return { map = mapa, x = x * 100, y = y * 100 } end
	end
	local CM = rawget(_G, "C_Map")
	if type(QL.GetQuestsOnMap) == "function" and type(CM) == "table" and type(CM.GetBestMapForUnit) == "function" then
		local okM, mapa = pcall(CM.GetBestMapForUnit, "player")
		mapa = okM and leer(mapa) or nil
		local vistos = 0
		while mapa and vistos < 2 do
			local p = marcasDe(QL, mapa)[qid]
			if p then return { map = p.map, x = p.x, y = p.y, fijo = true } end
			vistos = vistos + 1
			-- (y el mapa que lo contiene: de un pueblo a su zona)
			local info = type(CM.GetMapInfo) == "function" and select(2, pcall(CM.GetMapInfo, mapa)) or nil
			mapa = type(info) == "table" and leer(info.parentMapID) or nil
			if mapa == 0 then mapa = nil end
		end
	end
	return nil
end

-- 1.5.9: los mapas de zona de los continentes (una vez).
local mapasZona
local function zonas()
	if mapasZona then return mapasZona end
	local CM = rawget(_G, "C_Map")
	if type(CM) ~= "table" or type(CM.GetMapChildrenInfo) ~= "function" then return {} end
	local out, ya = {}, {}
	local function hijos(mapa, tipo)
		local ok, l = pcall(CM.GetMapChildrenInfo, mapa, tipo)
		local ids = {}
		for _, i in ipairs(ok and type(l) == "table" and l or {}) do
			local id = type(i) == "table" and leer(i.mapID)
			if id and not ya[id] then ya[id] = true ids[#ids + 1] = id end
		end
		return ids
	end
	local conts = hijos(947, 2)
	for _, c in ipairs({ 1414, 1415 }) do if not ya[c] then ya[c] = true conts[#conts + 1] = c end end
	for _, c in ipairs(conts) do
		for _, z in ipairs(hijos(c, 3)) do out[#out + 1] = z end
	end
	if #out > 0 then mapasZona = out end
	return out
end

-- 1.8.2 (la flecha perdida): la misión que sigues se busca aquí cada vez que el juego avisa de sus marcas, también en
-- pelea (QUEST_POI_UPDATE llega al matar), y recorrer todas las zonas son ~50 preguntas en un cuadro. Se recuerda dónde
-- se halló cada misión (Lg.OlvidarJuego no lo borra) y se mira primero ese mapa: una pregunta. Solo si ya no está ahí
-- se recorren las zonas; en pelea no: vale lo último hallado, por TIBIO s (luego se vuelve a mirar).
local ultimaZona = {}
local TIBIO = 3
local function enPelea()
	local f = rawget(_G, "InCombatLockdown")
	return type(f) == "function" and f() == true
end
local function enOtraZona(qid)
	local QL = rawget(_G, "C_QuestLog")
	if type(QL) == "table" and type(QL.GetQuestsOnMap) == "function" then
		local u = ultimaZona[qid]
		if u then
			local p = marcasDe(QL, u.map)[qid]
			if p then
				ultimaZona[qid] = p
				return { map = p.map, x = p.x, y = p.y, fijo = true }
			end
			if enPelea() then return { map = u.map, x = u.x, y = u.y, fijo = true, tibio = true } end
		end
		for _, z in ipairs(zonas()) do
			local p = marcasDe(QL, z)[qid]
			if p then
				ultimaZona[qid] = p
				return { map = p.map, x = p.x, y = p.y, fijo = true }
			end
		end
	end
	-- Las historias de Forever que Alfa leyó del juego (dónde se entregan).
	local D = AD()
	if D and D.ZonasMision and D.EnMapa then
		for _, z in ipairs(D.ZonasMision(qid)) do
			if z.objetivo == "entrega" then
				local m, x, y = D.EnMapa(z.c, z.wx, z.wy, nil, z.mapa)
				if m then return { map = m, x = x, y = y, fijo = true } end
			end
		end
	end
	return nil
end

function Lg.DelJuego(qid, todo)
	qid = tonumber(qid)
	if not qid or enInstancia() then return nil end
	local e = porMision[qid]
	local t = ahora()
	if not (e and t - e.t < DURA_JUEGO and (not todo or e.todo)) then
		local p = preguntar(qid)
		if todo and not (p and p.fijo) then p = enOtraZona(qid) or p end
		-- (lo último hallado, en pelea: se guarda solo TIBIO s)
		e = { t = (p and p.tibio) and (t - DURA_JUEGO + TIBIO) or t, p = p or false, todo = todo and true or nil }
		porMision[qid] = e
	end
	local p = e.p
	if not p then return nil end
	return { map = p.map, x = p.x, y = p.y, fijo = p.fijo }
end

if AlfaNucleo and AlfaNucleo.Evento then
	for _, ev in ipairs({ "QUEST_POI_UPDATE", "WAYPOINT_UPDATE", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "QUEST_ACCEPTED",
		"QUEST_REMOVED", "QUEST_TURNED_IN" }) do
		pcall(AlfaNucleo.Evento, ev, Lg.OlvidarJuego)
	end
end
-- (un objetivo cumplido mueve la marca del juego a quien la recibe)
if M.AlDiario then M.AlDiario("ligeroJuego", Lg.OlvidarJuego) end
