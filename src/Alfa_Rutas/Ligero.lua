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
--   Ligero.Entrega(qid, desde) -> punto { map, x, y, f, kind, id, name } | nil
--       (sin desde: desde tu lugar; 1.4.8)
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

function Lg.Entrega(qid, desde)
	if desde == nil then desde = aqui() end
	local m, D = propia(qid)
	if m and #m.fin > 0 then
		local p = entregaPropia(m, D, desde)
		if p then return p end
	end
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
