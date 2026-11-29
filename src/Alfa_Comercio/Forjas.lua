-- Alfa - Comercio: las forjas y los yunques que ya usaste (1.4.5, plan 12).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Antes «A la forja» de un plan llevaba al instructor de Minería (casi siempre
-- hay una forja al lado). Ahora Alfa aprende dónde está cada forja y cada
-- yunque cuando fundes o forjas con éxito ahí, y el plan te lleva a la más
-- cercana que conoces. Todo sale del juego, nada de otros addons ni de webs:
--   UNIT_SPELLCAST_SUCCEEDED (player, spellID de la receta),
--   C_TradeSkillUI.GetProfessionInfoByRecipeID(spellID) -> ProfessionInfo
--     (profession: Enum.Profession.Mining = 6, Blacksmithing = 1),
--   C_TradeSkillUI.GetRecipeRequirements(spellID) -> { { name, met, type } }
--     (type 0 = Enum.RecipeRequirementType.SpellFocus: la forja, el yunque),
--   C_Map.GetBestMapForUnit / GetPlayerMapPosition / GetWorldPosFromMapPos.
-- Solo se lee y se anota; nada se llama en combate ni toca marcos del juego.
--
--   Fo.Aprender(spellID) -> tipo | nil   (lo llama el evento; y las pruebas)
--   Fo.Lista(tipo) -> { { mapa, x, y, nombre, veces, dia, faccion }, ... }
--   Fo.Cercana(tipo) -> { mapa, x, y, nombre, distancia (yardas) | nil } | nil
--   AlfaComercio.Forjas(tipo) / AlfaComercio.ForjaCercana(tipo)   tipo: "forja" | "yunque"

local _, M = ...
local N = AlfaNucleo
local L = M.L

local type, ipairs, pairs, pcall, floor, sqrt = type, ipairs, pairs, pcall, math.floor, math.sqrt

local Fo = {}
M.Forjas = Fo

Fo.TOPE = 40          -- lugares por tipo
Fo.JUNTAS = 1.5       -- en el mismo mapa, más cerca que esto (0-100) es la misma
local MINERIA, HERRERIA = 6, 1
local FOCO = 0        -- Enum.RecipeRequirementType.SpellFocus

local function secreto(v) return issecretvalue and issecretvalue(v) end

local function datos()
	local d = M.Datos()
	d.forjas = type(d.forjas) == "table" and d.forjas or {}
	return d.forjas
end

local function lista(tipo)
	local f = datos()
	if type(f[tipo]) ~= "table" then f[tipo] = {} end
	return f[tipo]
end

local function TS() local t = rawget(_G, "C_TradeSkillUI") return type(t) == "table" and t or nil end

-- El oficio de una receta: "forja" (Minería), "yunque" (Herrería) | nil
local function tipoDe(spellID)
	local t = TS()
	if not (t and type(t.GetProfessionInfoByRecipeID) == "function") then return nil end
	local ok, info = pcall(t.GetProfessionInfoByRecipeID, spellID)
	if not (ok and type(info) == "table") then return nil end
	local p = info.profession
	if secreto(p) then return nil end
	local id = info.professionID
	local padre = info.parentProfessionID
	if p == MINERIA or id == 186 or padre == 186 then return "forja" end
	if p == HERRERIA or id == 164 or padre == 164 then return "yunque" end
	return nil
end

-- -> nombre del foco | false (la receta dice que no pide foco) | nil (no se sabe)
local function foco(spellID)
	local t = TS()
	if not (t and type(t.GetRecipeRequirements) == "function") then return nil end
	local ok, reqs = pcall(t.GetRecipeRequirements, spellID)
	if not (ok and type(reqs) == "table") then return nil end
	for _, r in ipairs(reqs) do
		if type(r) == "table" and r.type == FOCO and not secreto(r.name) then
			return type(r.name) == "string" and r.name ~= "" and r.name or true
		end
	end
	return false
end

local function faccion()
	local f = UnitFactionGroup and UnitFactionGroup("player")
	return (not secreto(f) and type(f) == "string") and f or nil
end

local function hoy() return floor((time and time() or 0) / 86400) end

function Fo.Aprender(spellID)
	if type(spellID) ~= "number" or secreto(spellID) then return nil end
	if InCombatLockdown and InCombatLockdown() then return nil end
	local tipo = tipoDe(spellID)
	if not tipo then return nil end
	local nombre = foco(spellID)
	if nombre == false then return nil end           -- esta receta no pide forja ni yunque
	if nombre == nil or nombre == true then nombre = tipo == "forja" and L["Forja"] or L["Yunque"] end
	local m, x, y = M.MiLugar()
	if not m then return nil end
	local l = lista(tipo)
	local fac = faccion()
	for _, e in ipairs(l) do
		if e[1] == m and (e[2] - x) ^ 2 + (e[3] - y) ^ 2 < Fo.JUNTAS ^ 2 then
			e.c, e.t, e.n = (e.c or 1) + 1, hoy(), nombre
			e.f = e.f or fac
			return tipo
		end
	end
	l[#l + 1] = { m, x, y, n = nombre, c = 1, t = hoy(), f = fac }
	-- Tope: se va la menos usada (y entre ellas, la más vieja).
	while #l > Fo.TOPE do
		local peor
		for i, e in ipairs(l) do
			local p = l[peor]
			if i < #l and (not p or (e.c or 1) < (p.c or 1) or ((e.c or 1) == (p.c or 1) and (e.t or 0) < (p.t or 0))) then peor = i end
		end
		table.remove(l, peor or 1)
	end
	return tipo
end

function Fo.Lista(tipo)
	local out = {}
	for _, e in ipairs(lista(tipo)) do
		out[#out + 1] = { mapa = e[1], x = e[2], y = e[3], nombre = e.n, veces = e.c or 1, dia = e.t, faccion = e.f }
	end
	return out
end

-- Del mapa a coordenadas del mundo (continente, x, y) con el juego.
local function mundo(m, x, y)
	local CM = rawget(_G, "C_Map")
	if not (type(CM) == "table" and CM.GetWorldPosFromMapPos and CreateVector2D) then return nil end
	local ok, c, pos = pcall(CM.GetWorldPosFromMapPos, m, CreateVector2D(x / 100, y / 100))
	if not (ok and c and type(pos) == "table") then return nil end
	local wx, wy
	if pos.GetXY then wx, wy = pos:GetXY() else wx, wy = pos.x, pos.y end
	if type(wx) ~= "number" or type(wy) ~= "number" then return nil end
	return c, wx, wy
end

-- La más cercana de las tuyas (de tu facción) en tu continente; si el juego no
-- da coordenadas del mundo, la del mismo mapa. -> lugar | nil
function Fo.Cercana(tipo)
	local m, x, y = M.MiLugar()
	if not m then return nil end
	local c, wx, wy = mundo(m, x, y)
	local fac = faccion()
	local mejor, md
	for _, e in ipairs(Fo.Lista(tipo)) do
		if not (fac and e.faccion and e.faccion ~= fac) then
			local d
			local c2, x2, y2 = mundo(e.mapa, e.x, e.y)
			if c and c2 and c2 == c then
				d = sqrt((x2 - wx) ^ 2 + (y2 - wy) ^ 2)
			elseif e.mapa == m and not c then
				d = sqrt((e.x - x) ^ 2 + (e.y - y) ^ 2) -- (en el mapa; sin yardas)
				e.sinYardas = true
			end
			if d and (not md or d < md) then mejor, md = e, d end
		end
	end
	if not mejor then return nil end
	mejor.distancia = not mejor.sinYardas and md or nil
	mejor.sinYardas = nil
	return mejor
end

-- Cada hechizo tuyo pasa por aquí: lo que no es de Minería ni de Herrería se
-- recuerda para no volver a preguntarle al juego; en combate, nada.
local noEs = {}
-- 1.4.7 (O50): solo los hechizos del jugador (N.DeUnidad): en grupo o en banda
-- el juego ni llama a Alfa por los de los demás.
local function alLanzar(_, unit, _, spellID)
	if unit ~= "player" or secreto(spellID) or type(spellID) ~= "number" or noEs[spellID] then return end
	if InCombatLockdown and InCombatLockdown() then return end
	local ok, tipo = pcall(Fo.Aprender, spellID)
	if ok and not tipo and not tipoDe(spellID) then noEs[spellID] = true end
end
Fo.AlLanzar = alLanzar -- (para el banco)
if not (N.DeUnidad and N.DeUnidad("UNIT_SPELLCAST_SUCCEEDED", "player", alLanzar)) then N.Evento("UNIT_SPELLCAST_SUCCEEDED", alLanzar) end

AlfaComercio = type(rawget(_G, "AlfaComercio")) == "table" and rawget(_G, "AlfaComercio") or {}
AlfaComercio.Forjas = function(tipo) return Fo.Lista(tipo == "yunque" and "yunque" or "forja") end
AlfaComercio.ForjaCercana = function(tipo) return Fo.Cercana(tipo == "yunque" and "yunque" or "forja") end

if N.Confirmar then
	N.Confirmar("comercio", {
		{ id = "forja", area = L["Comercio"], titulo = L["Alfa aprende tus forjas y yunques"],
			texto = L["1. Funde una barra en una forja (o forja algo en un yunque).\n2. Vete lejos, escribe /alfa conseguir 10 barras de cobre y toca «A la forja».\nFunciona si: la flecha te lleva a esa forja (la más cercana que ya usaste) y no al instructor de Minería."] },
	})
end
