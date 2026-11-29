-- Alfa - Comodidades: en una mazmorra, solo sus misiones a la vista (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- Con qol.instanceTrack (prendido de fábrica): al entrar a una mazmorra o
-- banda que Alfa conoce, la lista de misiones que sigue el juego (las que se
-- ven bajo el minimapa) se queda solo con las de esa instancia; al salir,
-- vuelve exactamente la de antes, en su orden. Fuera de ahí no cambia nada.
--
-- La instancia: N.Cliente.EnInstancia ("party" o "raid") y su mapa
-- (N.Cliente.MapaInstancia); sus misiones, las de los datos de Alfa
-- (AlfaDatos.Mazmorra(mapa).misiones). Lo que seguías antes se guarda por
-- personaje (AlfaCharDB.qol.instanceTrack = { key, watched = { misión, ... } },
-- el mismo lugar de siempre), así un /reload dentro lo devuelve igual. Se
-- filtra una vez por instancia y sesión: lo que sigas a mano adentro se queda
-- hasta salir. Una instancia sin misiones en los datos se deja como está; sin
-- los datos (en combate no se cargan) se vuelve a intentar al acabar.

local ADDON, M = ...
local N = M.N

local type, ipairs, pairs, rawget, pcall = type, ipairs, pairs, rawget, pcall

local MM = {}
M.MisionesMazmorra = MM

local aplicada        -- la instancia ya filtrada en esta sesión
local reintentar = false

local function Ca() return M.Calidad end
local function legible(v) return M.Legible(v) end
local function Cl() return N.Cliente or {} end

local function api()
	local Q = rawget(_G, "C_QuestLog")
	if type(Q) == "table" and Q.GetNumQuestWatches and Q.GetQuestIDForQuestWatchIndex and Q.AddQuestWatch and Q.RemoveQuestWatch then return Q end
	return nil
end

function MM.Seguidas()
	local out, Q = {}, api()
	if not Q then return out end
	for i = 1, legible(Q.GetNumQuestWatches()) or 0 do
		local q = legible(Q.GetQuestIDForQuestWatchIndex(i))
		if type(q) == "number" and q > 0 then out[#out + 1] = q end
	end
	return out
end

local function diarioListo()
	local Q = rawget(_G, "C_QuestLog")
	return type(Q) == "table" and Q.GetNumQuestLogEntries and (legible(Q.GetNumQuestLogEntries()) or 0) > 0 or false
end

local function enMision(q)
	local f = Cl().EnMision
	if type(f) ~= "function" then return false end
	local ok, si = pcall(f, q)
	return ok and si == true
end

-- "fuera" | "dentro", mapa, { misiones } | "sinSaber"
local function donde()
	local dentro, tipo = false, nil
	local f = Cl().EnInstancia
	if type(f) == "function" then dentro, tipo = f() end
	if not dentro or (tipo ~= "party" and tipo ~= "raid") then return "fuera" end
	local mapa = Cl().MapaInstancia and Cl().MapaInstancia()
	local AD = rawget(_G, "AlfaDatos")
	if not (mapa and type(AD) == "table" and AD.Mazmorra) then return "sinSaber" end
	if AD.Listo and not AD.Listo() then
		if InCombatLockdown and InCombatLockdown() then return "sinSaber" end
		if AD.Cargar and not AD.Cargar() then return "sinSaber" end
	end
	local m = AD.Mazmorra(mapa)
	if type(m) ~= "table" then return "dentro", mapa, {} end
	return "dentro", mapa, m.misiones or {}
end

local function guardado()
	local s = Ca().Estado()
	return type(s.instanceTrack) == "table" and s.instanceTrack or nil
end
MM.Guardado = guardado

local function devolver(g)
	local lista = type(g.watched) == "table" and g.watched or {}
	local Q = api()
	if not Q then return true end
	if #lista > 0 and not diarioListo() then return false end
	for _, q in ipairs(MM.Seguidas()) do Q.RemoveQuestWatch(q) end
	for _, q in ipairs(lista) do
		if type(q) == "number" and enMision(q) then Q.AddQuestWatch(q) end
	end
	return true
end

local function filtrar(lista)
	local Q = api()
	if not Q then return end
	local de = {}
	for _, q in ipairs(lista) do de[q] = true end
	for _, q in ipairs(MM.Seguidas()) do
		if not de[q] then Q.RemoveQuestWatch(q) end
	end
	local ya = {}
	for _, q in ipairs(MM.Seguidas()) do ya[q] = true end
	for _, q in ipairs(lista) do
		if not ya[q] and enMision(q) then Q.AddQuestWatch(q) end
	end
end

function MM.Actualizar()
	reintentar = false
	local C = Ca()
	if not (C and C.Manda("instanceTrack")) then return end
	local s = C.Estado()
	local g = guardado()
	local lugar, mapa, lista = donde()
	local prendido = C.On("instanceTrack")
	if lugar == "sinSaber" and prendido then
		reintentar = true
		return
	end
	if lugar ~= "dentro" or not prendido then
		aplicada = nil
		if g then
			if devolver(g) then s.instanceTrack = nil else reintentar = true end
		end
		return
	end
	if aplicada == mapa then return end
	local unicas, vistas = {}, {}
	for _, q in ipairs(lista) do
		if type(q) == "number" and not vistas[q] then vistas[q] = true unicas[#unicas + 1] = q end
	end
	if #unicas == 0 then return end
	if not g then
		g = { key = mapa, watched = MM.Seguidas() }
		s.instanceTrack = g
	end
	g.key = mapa
	aplicada = mapa
	filtrar(unicas)
end

local function pronto() N.UnaSiNo("comodidades.misionesMazmorra", 0.5, function() M.Seguro(MM.Actualizar) end) end
MM.Pronto = pronto

N.Evento("PLAYER_ENTERING_WORLD", pronto)
N.Evento("ZONE_CHANGED_NEW_AREA", pronto)
local function otraVez() if reintentar then pronto() end end
N.Evento("PLAYER_REGEN_ENABLED", otraVez)
N.Evento("QUEST_LOG_UPDATE", otraVez)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == "qol.instanceTrack" or ruta == "qol" or ruta == "" then pronto() end
end)
N.AlConectar(pronto)
