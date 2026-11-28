-- Alfa - Lya: un consejo para cada jefe (1.4.3, 75). toxic3000 / La Jauría.
-- GPL-3.0.
--
--   Dentro de una mazmorra de grupo, cuando no hay pelea (al entrar y después
--   de vencer a un jefe), Lya te dice cuál sigue y un consejo corto para tu
--   papel: «Sigue Rebobinador (2 de 5). …». Uno por jefe y por entrada; nunca
--   en combate (lo cuida Cerebro, y aquí se espera a salir de la pelea).
--   De dónde sale (todo con guardas, sin tocar Alfa_Mazmorras):
--     * el jefe que sigue: AlfaMazmorras.Dentro() (su contrato);
--     * el consejo: AlfaMazmorras.ConsejoJefe(key, n, papel) si existe (los
--       consejos por jefe de Mazmorras); si no, uno de Lya para tu papel y
--       para el jefe final.
--   Tu papel: el del buscador de grupo (UnitGroupRolesAssigned) o, si no hay,
--   por tu clase (un sacerdote cura; lo demás, daño).
--   Ajustes: lya.mazmorras (el de siempre) y lya.jefes (de fábrica, sí).
--
--   Je.Revisar() -> true si habló   Je.Papel() -> "tanque" | "cura" | "dano"
--   Je.Consejo(dentro, papel) -> texto   Je.Olvidar() (nueva entrada)

local ADDON, M = ...
local N = AlfaNucleo
local A = N.A
local L = M.L
local ID = M.ID

local type, tonumber, tostring, pcall, rawget, format, random = type, tonumber, tostring, pcall, rawget, string.format, math.random

local Je = {}
M.Jefes = Je

A.RegisterDefaults(ID, { jefes = true })

local function leer(v) if issecretvalue and issecretvalue(v) then return nil end return v end
local function encendido() return N.Get(ID, "mazmorras") ~= false and N.Get(ID, "jefes") ~= false end

local function enCombate()
	if InCombatLockdown and InCombatLockdown() then return true end
	if UnitAffectingCombat then return leer(UnitAffectingCombat("player")) == true end
	return false
end

local function enGrupo()
	if not IsInInstance then return false end
	local ok, dentro, tipo = pcall(IsInInstance)
	return ok and leer(dentro) == true and leer(tipo) == "party"
end

local CURAN = { PRIEST = true }
function Je.Papel()
	if UnitGroupRolesAssigned then
		local ok, r = pcall(UnitGroupRolesAssigned, "player")
		r = ok and leer(r) or nil
		if r == "TANK" then return "tanque" end
		if r == "HEALER" then return "cura" end
		if r == "DAMAGER" then return "dano" end
	end
	local clase = nil
	if UnitClass then clase = select(2, UnitClass("player")) end
	return CURAN[leer(clase)] and "cura" or "dano"
end

local GENERICOS = {
	tanque = {
		"Jálalo tú y ponlo de espaldas al grupo. Que nadie le pegue antes que tú.",
		"Tómalo con calma: espera a que tu sanador tenga maná antes de jalar.",
		"Muévelo lo menos posible y aléjalo de los que andan sueltos.",
	},
	cura = {
		"Cuida al tanque primero, pero no te olvides del grupo: si alguien jala, sálvalo y que aprenda.",
		"Quédate lejos y a la vista de todos. Si te falta maná, dilo antes de jalar.",
		"No te pares junto al jefe: desde lejos curas mejor y te pegan menos.",
	},
	dano = {
		"Deja que el tanque lo tome unos segundos antes de pegarle con todo.",
		"Si ves algo en el piso, sal de ahí: vale más vivo que con más daño.",
		"Pégale de lado o por la espalda, nunca de frente, y cuida tu amenaza.",
	},
	final = {
		"Es el último: con este se acaba la mazmorra. ¡Todos con todo!",
		"El jefe final. Revisen maná y vida antes de jalar, y a celebrar después.",
	},
}

local function deMazmorras(key, n, papel)
	local Mz = rawget(_G, "AlfaMazmorras")
	if not (type(Mz) == "table" and type(Mz.ConsejoJefe) == "function") then return nil end
	local ok, t = pcall(Mz.ConsejoJefe, key, n, papel)
	t = ok and leer(t) or nil
	if type(t) == "table" then t = t.texto or t[1] end
	return type(t) == "string" and t ~= "" and t or nil
end

function Je.Consejo(t, papel)
	local j = t.jefe
	local c = deMazmorras(t.key, j.n, papel)
	if c then return c end
	local lista = (j.final and GENERICOS.final) or GENERICOS[papel] or GENERICOS.dano
	return L[lista[(tonumber(j.n) or random(#lista)) % #lista + 1]]
end

local function dentro()
	local Mz = rawget(_G, "AlfaMazmorras")
	if not (type(Mz) == "table" and type(Mz.Dentro) == "function") then return nil end
	local ok, t = pcall(Mz.Dentro)
	if not ok or type(t) ~= "table" or type(t.jefe) ~= "table" then return nil end
	return t
end

local dichos = {} -- marca -> true, en esta entrada
function Je.Olvidar() dichos = {} end

function Je.Revisar()
	if not encendido() or not enGrupo() or enCombate() then return false end
	local t = dentro()
	if not t then return false end
	local j = t.jefe
	local marca = tostring(t.key or "?") .. ":" .. tostring(j.n or "?")
	if dichos[marca] then return false end
	local Ce = M.Cerebro
	if not (Ce and Ce.Decir) then return false end
	local nombre = type(leer(j.nombre)) == "string" and j.nombre or L["el siguiente jefe"]
	local cuenta = (tonumber(j.n) and tonumber(t.total)) and format(L[" (%d de %d)"], j.n, t.total) or ""
	local texto = format(L["Ahora sigue %s%s. %s"], nombre, cuenta, Je.Consejo(t, Je.Papel()))
	local ok, por = Ce.Decir({ texto = texto, enMazmorra = true, cara = "atenta", segundos = 12, lineas = 4, ancho = 340,
		acciones = type(t.abrir) == "function" and { { texto = L["Ver sus consejos"], fn = function() N.FueraDeCombate("lya.jefes.abrir", t.abrir) end } } or nil })
	if ok == true then
		dichos[marca] = true
		return true
	end
	-- No pudo (otro globo, muy pronto): lo vuelve a intentar al ratito.
	local seg = Ce.Reintento and Ce.Reintento(por)
	if seg then N.Una("lya.jefes", math.min(seg, 45), Je.Revisar) end
	return false
end

local function pronto(seg) N.Una("lya.jefes", seg or 3, Je.Revisar) end

A.RegisterEvent("PLAYER_ENTERING_WORLD", function()
	if enGrupo() then
		Je.Olvidar()
		pronto(25) -- después del consejo de la entrada (Momentos.lua)
	end
end)
A.RegisterEvent("PLAYER_REGEN_ENABLED", function() if enGrupo() then pronto(4) end end)
A.RegisterEvent("ENCOUNTER_END", function() if enGrupo() then pronto(6) end end)
A.RegisterEvent("BOSS_KILL", function() if enGrupo() then pronto(6) end end)
