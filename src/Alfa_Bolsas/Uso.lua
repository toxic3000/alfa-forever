-- Alfa - Bolsas: tus bolsas por uso (toxic3000 / La Jauría). GPL-3.0. 1.4.3 (52)
--
-- La cuarta vista de la ventana: en lugar de por lo que es cada objeto, por lo
-- que vas a hacer con él: para misión, para oficio, para equipar, para usar,
-- para vender y lo demás. Usa lo que Alfa ya sabe:
--   * para misión: lo que el juego marca de misión (o de la clase Misión) y lo
--     que pide una misión de tu registro (Alfa.QuestDB.ObjectivesForItem);
--   * para vender: la chatarra y lo que Sugerencias aconseja vender (sin
--     candado, que no sea mejora ni de tus misiones);
--   * para equipar: el equipo; para oficio: los materiales (O.EsMaterial, las
--     categorías Artesanía y Componentes) y lo que una receta tuya usa
--     (AlfaComercio.Usan); para usar: los consumibles.
--   U.GRUPOS -> { { clave, nombre }, ... } (en su orden)
--   U.Preparar(f) antes de pintar ;  U.De(ent) -> clave de U.GRUPOS

local ADDON, M = ...
local N, A, L = M.N, M.A, M.L
local O = M.Objetos

local type, pairs, ipairs, pcall, tonumber = type, pairs, ipairs, pcall, tonumber

local U = {}
M.Uso = U

U.GRUPOS = {
	{ clave = "mision", nombre = L["Para misión"] },
	{ clave = "oficio", nombre = L["Para oficio"] },
	{ clave = "equipar", nombre = L["Para equipar"] },
	{ clave = "usar", nombre = L["Para usar"] },
	{ clave = "vender", nombre = L["Para vender"] },
	{ clave = "resto", nombre = L["Lo demás"] },
}
U.NOMBRE = {}
for _, g in ipairs(U.GRUPOS) do U.NOMBRE[g.clave] = g.nombre end

local vender = {}   -- id -> true (lo que Sugerencias aconseja vender)
local misiones = {} -- id -> bool (cache de lo que piden tus misiones)
local usan = {}     -- id -> bool (cache: una receta tuya lo usa)

-- Una vez por pintada: lo que se aconseja vender ahora, y caches nuevos.
function U.Preparar(propio)
	for k in pairs(vender) do vender[k] = nil end
	for k in pairs(misiones) do misiones[k] = nil end
	for k in pairs(usan) do usan[k] = nil end
	local S = M.Sugerencias
	if propio and S and S.Estado then
		local ok, e = pcall(S.Estado)
		if ok and type(e) == "table" and type(e.vender) == "table" then
			for _, g in ipairs(e.vender) do if g.id then vender[g.id] = true end end
		end
	end
end

local function pideMision(id)
	local hit = misiones[id]
	if hit ~= nil then return hit end
	local q = A and A.QuestDB
	local si = false
	if type(q) == "table" and type(q.ObjectivesForItem) == "function" and not (type(q.IsRunning) == "function" and not q.IsRunning()) then
		local ok, objs = pcall(q.ObjectivesForItem, id)
		if ok and type(objs) == "table" then
			for _, o in ipairs(objs) do
				if type(o) == "table" and not o.done then si = true break end
			end
		end
	end
	misiones[id] = si
	return si
end

local function laUsaUnaReceta(id)
	local hit = usan[id]
	if hit ~= nil then return hit end
	local C = rawget(_G, "AlfaComercio")
	local si = false
	if type(C) == "table" and type(C.Usan) == "function" then
		local ok, r = pcall(C.Usan, id)
		si = ok and ((type(r) == "table" and next(r) ~= nil) or r == true or (tonumber(r) or 0) > 0) or false
	end
	usan[id] = si
	return si
end

function U.De(ent)
	local rec, e = ent and ent.rec, ent and ent.e
	if not rec then return nil end
	local cat = ent.cat or (e and O.Categoria(rec, e, ent.bolsa)) or "otros"
	if cat == "recientes" then cat = O.CategoriaFija(rec, e or {}, ent.bolsa) end
	local id = tonumber(rec.i)
	if rec.mision or cat == "misiones" or (e and e.clase == 12) or (id and pideMision(id)) then return "mision" end
	if cat == "chatarra" or (id and vender[id]) then return "vender" end
	if e and O.EsEquipo(e) then return "equipar" end
	if (e and O.EsMaterial(e)) or cat == "artesania" or cat == "reagentes" or (id and laUsaUnaReceta(id)) then return "oficio" end
	if cat == "consumibles" then return "usar" end
	return "resto"
end
