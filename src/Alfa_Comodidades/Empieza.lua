-- Alfa - Comodidades: lo que empieza una misión, en el botón del objeto (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- Con qol.questLoot (prendido de fábrica, va con qol.itemButton): un objeto de
-- tus bolsas que empieza una misión que puedes tomar ya sale en el botón del
-- objeto (AlfaQuestItemButton), brillando, hasta que lo tocas ahí o la misión
-- está en tu bitácora. Lo del paso va primero: el botón enseña uno de estos
-- solo mientras el paso no le da nada. Si hay varios, van por turnos, el que
-- llegó primero antes.
--
-- Una casilla cuenta cuando el juego dice que su objeto empieza una misión que
-- no está en tu bitácora (C_Container.GetContainerItemQuestInfo: questID sin
-- isActive) y los datos de Alfa dicen que puedes tomarla (AlfaDatos.Elegible:
-- facción, raza, clase, nivel, no hecha, lo de antes hecho). Sin los datos
-- cargados, basta con lo que dice el juego. Un objeto que pide más nivel que
-- el tuyo (GetItemInfo) se salta. El orden de llegada y los ya tocados se
-- guardan por personaje (AlfaCharDB.qol.questLoot = { seen, used, seq }, el
-- lugar de siempre); cada uno se va cuando el objeto deja tus bolsas.
-- Avisa QUEST_LOOT_CHANGED(objeto | nil) cuando cambia.
--
--   Em.Actual() -> objeto, misión | nil      Em.Usado(objeto)      Em.Revisar()
--
-- 1.7.7 (mejora 3): «Ahora no» (en el menú ⋯ del recuadro de tu guía) aparta el de ahora sin abrir su misión y pasa
-- al siguiente; «Ver lo que dejaste para después» los devuelve. Los apartados se guardan junto a los usados
-- (questLoot.aparte = { [objeto] = true }) y también se van cuando el objeto deja tus bolsas.
--   Em.AhoraNo() -> objeto | nil      Em.Apartados() -> n      Em.Volver() -> n

local ADDON, M = ...
local N = M.N
local Ca = M.Calidad

local type, pairs, pcall, rawget, tonumber = type, pairs, pcall, rawget, tonumber

local Em = {}
M.Empieza = Em

local actual, actualMision
local hallados = {}

local function num(v) return N.LeerNumero(v) end
local function cont() local C = rawget(_G, "C_Container") return type(C) == "table" and C or nil end

local function estado()
	local s = Ca.Estado()
	local t = s.questLoot
	if type(t) ~= "table" then
		t = {}
		s.questLoot = t
	end
	if type(t.seen) ~= "table" then t.seen = {} end
	if type(t.used) ~= "table" then t.used = {} end
	if type(t.seq) ~= "number" then t.seq = 0 end
	if t.aparte ~= nil and type(t.aparte) ~= "table" then t.aparte = nil end
	return t
end

local function nivelMinimo(id)
	local CI = rawget(_G, "C_Item")
	local f = (type(CI) == "table" and CI.GetItemInfo) or rawget(_G, "GetItemInfo")
	if type(f) ~= "function" then return nil end
	local ok, nombre, _, _, _, minimo = pcall(f, id)
	if not ok or nombre == nil then return nil end
	return num(minimo)
end

local function sePuedeTomar(q)
	local Cl = N.Cliente or {}
	if Cl.EnMision and Cl.EnMision(q) then return false end
	if Cl.MisionHecha and Cl.MisionHecha(q) then return false end
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) == "table" and AD.Elegible and AD.Listo and AD.Listo() then
		local ok, si, por = pcall(AD.Elegible, q)
		-- (lo de Forever que no traen los datos sí cuenta; y si nadie la da, la da esto que traes)
		if ok and si == false and por ~= "sinDatos" and por ~= "nadie" then return false end
	end
	return true
end

-- La misión que empieza lo de esa casilla y que puedes tomar ya, o nil.
local function empieza(bolsa, ranura)
	local C = cont()
	if not (C and C.GetContainerItemQuestInfo) then return nil end
	local ok, info = pcall(C.GetContainerItemQuestInfo, bolsa, ranura)
	if not ok or type(info) ~= "table" then return nil end
	local q = num(info.questID)
	if not q or q <= 0 or N.Leer(info.isActive) == true then return nil end
	return sePuedeTomar(q) and q or nil
end

local function poner(id, q)
	if id == actual and q == actualMision then return end
	actual, actualMision = id, q
	N.Emitir("QUEST_LOOT_CHANGED", id)
end

function Em.Revisar()
	if not (Ca.Manda("questLoot") and Ca.On("questLoot")) then return poner(nil, nil) end
	local C = cont()
	if not (C and C.GetContainerNumSlots and C.GetContainerItemInfo) then return poner(nil, nil) end
	for k in pairs(hallados) do hallados[k] = nil end
	local s = estado()
	local nivel = num(UnitLevel and UnitLevel("player")) or 1
	for bolsa = 0, (tonumber(rawget(_G, "NUM_BAG_SLOTS")) or 4) + 1 do
		local okN, n = pcall(C.GetContainerNumSlots, bolsa)
		for ranura = 1, okN and num(n) or 0 do
			local ok, info = pcall(C.GetContainerItemInfo, bolsa, ranura)
			local id = ok and type(info) == "table" and num(info.itemID) or nil
			if id and hallados[id] == nil then
				local minimo = nivelMinimo(id)
				local q = not (minimo and minimo > nivel) and empieza(bolsa, ranura) or nil
				hallados[id] = q or false
				if q and not s.seen[id] then
					s.seq = s.seq + 1
					s.seen[id] = s.seq
				end
			end
		end
	end
	for id in pairs(s.seen) do if not hallados[id] then s.seen[id] = nil end end
	for id in pairs(s.used) do if hallados[id] == nil then s.used[id] = nil end end
	for id in pairs(s.aparte or {}) do if hallados[id] == nil then s.aparte[id] = nil end end
	if s.aparte and next(s.aparte) == nil then s.aparte = nil end
	local mejor, mejorQ, orden
	for id, q in pairs(hallados) do
		if q and not s.used[id] and (not orden or s.seen[id] < orden) then mejor, mejorQ, orden = id, q, s.seen[id] end
	end
	poner(mejor, mejorQ)
end

function Em.Actual()
	if not (Ca.Manda("questLoot") and Ca.On("questLoot")) then return nil end
	return actual, actualMision
end

function Em.Usado(id)
	if type(id) ~= "number" then return end
	estado().used[id] = true
	Em.Revisar()
end

-- 1.7.7 (mejora 3): el de ahora, para después (sin abrir su misión). -> el objeto apartado | nil
function Em.AhoraNo()
	local id = Em.Actual()
	if not id then return nil end
	local s = estado()
	s.aparte = s.aparte or {}
	s.aparte[id] = true
	Em.Usado(id)
	return id
end

-- Cuántos apartaste que siguen en tus bolsas.
function Em.Apartados()
	local n = 0
	for id in pairs(estado().aparte or {}) do if hallados[id] ~= nil then n = n + 1 end end
	return n
end

-- Los apartados vuelven (en su orden de llegada). -> cuántos
function Em.Volver()
	local s = estado()
	local n = 0
	for id in pairs(s.aparte or {}) do
		s.used[id] = nil
		n = n + 1
	end
	s.aparte = nil
	if n > 0 then Em.Revisar() end
	return n
end

local function pronto() N.UnaSiNo("comodidades.empieza", 0.2, function() M.Seguro(Em.Revisar) end) end
for _, ev in pairs({ "BAG_UPDATE_DELAYED", "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN", "PLAYER_LEVEL_UP" }) do
	N.Evento(ev, pronto)
end
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == "qol.questLoot" or ruta == "qol" or ruta == "" then pronto() end
end)
N.AlConectar(pronto)
