-- Alfa - Enciclopedia: la ficha corta del PNJ en el globo (1.5.0, R60). toxic3000 / La Jauría. GPL-3.0.
--
-- Al pasar el ratón por un PNJ (o tenerlo en el blanco), su globo suma una o dos
-- líneas tenues con lo que la Enciclopedia sabe de él: las misiones que tiene para
-- ti, lo que vende y lo mejor que suelta. Así sabes si vale la pena hablarle o
-- cazarlo sin abrir nada. Ligero a propósito: solo con los datos de Alfa ya
-- cargados (un globo nunca los carga), nunca en combate ni con un valor secreto,
-- y cada PNJ se calcula una vez (se olvida al subir de nivel o tomar/entregar una
-- misión). Ajuste: enciclopedia.fichaBlanco (de fábrica, sí).
--
--   Bl.Lineas(npc) -> { texto, ... } | nil     (para el globo y el banco)

local ADDON, M = ...
local N, L = M.N, M.L
local Bl = {}
M.Blanco = Bl

local type, tonumber, ipairs, pcall, rawget, format = type, tonumber, ipairs, pcall, rawget, string.format
local min, concat = math.min, table.concat

local cache = {}  -- npc -> { texto, ... } | false
local function olvidar() cache = {} end
for _, ev in ipairs({ "PLAYER_LEVEL_UP", "QUEST_ACCEPTED", "QUEST_TURNED_IN" }) do N.Evento(ev, olvidar) end

local function AD() local d = rawget(_G, "AlfaDatos") return type(d) == "table" and d or nil end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

local function llamar(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, r = pcall(fn, ...)
	return ok and r or nil
end

-- El id del PNJ de una unidad (nada si es un jugador, una mascota o un secreto).
function Bl.IdDe(unidad)
	local g = UnitGUID and UnitGUID(unidad)
	if type(g) ~= "string" or N.Secreto(g) then return nil end
	local tipo, _, _, _, _, id = strsplit("-", g)
	if tipo ~= "Creature" then return nil end
	return tonumber(id)
end

function Bl.Lineas(npc)
	npc = tonumber(npc)
	local D = AD()
	if not (npc and D and D.Listo and D.Listo()) then return nil end
	local c = cache[npc]
	if c ~= nil then return c or nil end
	local out = {}
	-- Las misiones que tiene para ti (con los índices de los datos ya armados).
	if D.IndicesListos and D.IndicesListos() and D.DaMisiones then
		local tuyas = 0
		for _, q in ipairs(llamar(D.DaMisiones, npc) or {}) do
			if llamar(D.Elegible, q) == true and not (N.Cliente.EnMision and N.Cliente.EnMision(q)) then tuyas = tuyas + 1 end
		end
		if tuyas > 0 then out[#out + 1] = N.Plural(tuyas, L["Tiene %d misión para ti"], L["Tiene %d misiones para ti"]) end
	end
	local partes = {}
	local vende = llamar(D.Vende, npc)
	if vende and #vende > 0 then partes[#partes + 1] = N.Plural(#vende, L["vende %d cosa"], L["vende %d cosas"]) end
	-- Lo mejor que suelta: su botín de jefe, o lo que la Enciclopedia ya juntó.
	local mejor, pct
	local b = llamar(D.Botin, npc)
	if b and b[1] then mejor, pct = b[1].id, b[1].pct end
	local I = M.Indices
	if not mejor and I and I.Listo and I.Listo("objetos") then
		for _, v in ipairs(I.Suelta(npc)) do
			local oid, p = M.Desempacar(v)
			if not pct or (p or 0) > pct then mejor, pct = oid, p end
		end
	end
	if mejor then
		local nombre = M.NombreSiSe("item", mejor)
		if nombre then partes[#partes + 1] = format(L["suelta %s"], nombre) .. (pct and (" (" .. M.Porcentaje(pct) .. ")") or "") end
	end
	if #partes > 0 then
		local s = concat(partes, M.SEP)
		out[#out + 1] = s:sub(1, 1):upper() .. s:sub(2)
	end
	-- (sin nada que decir no se guarda si falta el nombre del botín: puede llegar)
	if #out == 0 then
		if not mejor then cache[npc] = false end
		return nil
	end
	cache[npc] = out
	return out
end

local function alGlobo(globo, unidad)
	if enCombate() or N.Ajuste(M.ID .. ".fichaBlanco") == false then return end
	if not unidad or N.SiJuego(rawget(_G, "UnitIsPlayer"), unidad) then return end
	local id = Bl.IdDe(unidad)
	local lineas = id and Bl.Lineas(id)
	if not lineas then return end
	for k = 1, min(2, #lineas) do N.AgregarLinea(globo, lineas[k], nil, 0.62, 0.78, 0.62) end
end
Bl.AlGlobo = alGlobo

if N.LineasUnidad then
	N.LineasUnidad(ADDON .. ":blanco", function(globo, unidad)
		local ok, err = pcall(alGlobo, globo, unidad)
		if not ok and geterrorhandler then geterrorhandler()(err) end
	end)
end
