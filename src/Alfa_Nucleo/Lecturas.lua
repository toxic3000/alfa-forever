-- Alfa - Núcleo: lecturas comunes de otras áreas de Alfa, sin el motor (1.5.0).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Hoy, Lya y La Jauría leían del motor la lista de mazmorras. Ahora la piden
-- aquí: primero a Alfa_Mazmorras (AlfaMazmorras.Lista, si la ofrece) y, si no,
-- a lo que Alfa_Mazmorras ya guardó de cada una (N.Datos("mazmorras").entradas).
--
--   N.Mazmorras() -> { { key, nombre, zona, min, max, tipo, jefes, capital }, ... }
--       zona: el mapa donde está la entrada; tipo: "dungeon" | "raid";
--       jefes: cuántos (o nil); capital: "A" | "H" | nil (su entrada está en
--       una capital de ese bando: la Horda no entra a las Mazmorras de
--       Ventormenta ni la Alianza a la Sima Ígnea)
--   N.MazmorraEnemiga(key) -> bool   su entrada está en la capital del otro bando
--
-- Nunca carga datos ni pide nada en combate (devuelve lo de antes o una lista vacía).

local _, N = ...

local type, pairs, ipairs, pcall, rawget, tonumber, tostring = type, pairs, ipairs, pcall, rawget, tonumber, tostring
local sort = table.sort

-- Las mazmorras que se entran desde una capital (lo sabe cualquiera que juegue).
local CAPITAL = { ["stormwind-stockade"] = "A", ["the-hall-of-thanes"] = "A", ["ragefire-chasm"] = "H" }
N.MAZMORRA_CAPITAL = CAPITAL

local function texto(v)
	if type(v) ~= "string" or v == "" or (N.Secreto and N.Secreto(v)) then return nil end
	return v
end

local cache, cacheDe

local function deMazmorras()
	local Mz = rawget(_G, "AlfaMazmorras")
	local f = type(Mz) == "table" and Mz.Lista
	if type(f) ~= "function" then return nil end
	local ok, l = pcall(f)
	if not ok or type(l) ~= "table" or #l == 0 then return nil end
	local out = {}
	for _, d in ipairs(l) do
		if type(d) == "table" and type(d.key) == "string" then
			out[#out + 1] = { key = d.key, nombre = texto(d.nombre) or d.key, zona = tonumber(d.zona), min = tonumber(d.min),
				max = tonumber(d.max) or tonumber(d.min), tipo = d.tipo == "raid" and "raid" or "dungeon", jefes = tonumber(d.jefes),
				capital = CAPITAL[d.key] }
		end
	end
	return out
end

local function guardadas()
	local okD, dm = pcall(N.Datos, "mazmorras")
	local e = okD and type(dm) == "table" and dm.entradas
	if type(e) ~= "table" then return {} end
	local out = {}
	for key, x in pairs(e) do
		if type(key) == "string" and type(x) == "table" then
			local jefes = x.jefes
			if type(jefes) == "table" then jefes = #jefes end
			out[#out + 1] = { key = key, nombre = texto(x.nombre) or key, zona = tonumber(x.m) or tonumber(x.mapa), min = tonumber(x.min),
				max = tonumber(x.max) or tonumber(x.min), tipo = x.tipo == "raid" and "raid" or "dungeon", jefes = tonumber(jefes),
				capital = CAPITAL[key] }
		end
	end
	return out
end

function N.Mazmorras()
	local enCombate = InCombatLockdown and InCombatLockdown()
	if enCombate then return cache or {} end
	local lista = deMazmorras()
	local de = lista and "mazmorras" or "guardadas"
	-- Lo guardado cambia solo al visitar la página de mazmorras: se relee cada vez
	-- que algo lo pide, pero ordenado una sola vez por lista nueva.
	lista = lista or guardadas()
	sort(lista, function(a, b)
		local x, y = a.min or 999, b.min or 999
		if x ~= y then return x < y end
		return tostring(a.key) < tostring(b.key)
	end)
	cache, cacheDe = lista, de
	return lista
end

function N.MazmorraEnemiga(key, lado)
	local c = CAPITAL[key]
	if not c then return false end
	if lado == nil then
		local f = UnitFactionGroup and UnitFactionGroup("player")
		lado = f == "Alliance" and "A" or f == "Horde" and "H" or nil
	end
	return lado ~= nil and lado ~= c
end

-- (para el banco: de dónde salió la última lista)
function N.MazmorrasDe() return cacheDe end
