-- Alfa - Comodidades: el nivel antes del título de cada misión (1.5.0, oleada 3). toxic3000 / La Jauría. GPL-3.0.
--
-- qol.questLevels (de fábrica, sí): «[12] Limpieza del campamento kobold»
-- («[24+]» si es élite) donde el juego escribe el título de una misión sin su
-- nivel. El diario y el rastreador de Forever ya lo ponen solos; faltan:
--   * la charla de un PNJ (las misiones que tiene y las que llevas):
--     GossipAvailableQuestButtonMixin.Setup / GossipActiveQuestButtonMixin.Setup;
--   * el saludo de quien da varias misiones (QuestFrameGreetingPanel al mostrarse);
--   * el título de la misión abierta (QuestInfo_Display, QuestInfoTitleHeader).
-- Todo con ganchos que corren después del juego (hooksecurefunc / HookScript):
-- nunca lo contaminan y solo cambian el texto de letreros comunes, así que vale
-- también en combate. Un nivel que el juego ya puso no se repite; un título que
-- con el nivel pasaría a dos renglones en una lista fija se deja como estaba.
-- Al apagarlo, se devuelve el texto que el juego había puesto.
-- El nivel: el que trae esa lista del juego, si no C_QuestLog.GetQuestDifficultyLevel,
-- si no el de los datos de Alfa (solo si ya están cargados). Élite: C_QuestLog.IsEliteQuest.
-- Un número o un texto secreto = no se sabe: el título se queda como está.
--
--   Nv.Prefijo(q, nivel) -> "[12] " | "[12+] " | nil
--   Nv.Poner(letrero, q, nivel, tipo)   (el banco)

local ADDON, M = ...
local N = M.N
local Md = M.MisionesDatos

local type, pcall, rawget, tostring, tonumber, find, sub = type, pcall, rawget, tostring, tonumber, string.find, string.sub
local max = math.max

local Nv = {}
M.MisionesNivel = Nv

local CHARLA, SALUDO, DETALLE = 1, 2, 3
local debil = { __mode = "k" }
local mision = setmetatable({}, debil) -- letrero -> misión que el juego escribió
local nivelDe = setmetatable({}, debil) -- letrero -> nivel que dio su lista (o false)
local tipoDe = setmetatable({}, debil)
local original = setmetatable({}, debil) -- letrero -> texto del juego
local nuestro = setmetatable({}, debil) -- letrero -> texto que puso Alfa

local function legible(v)
	if v == nil or (N.Secreto and N.Secreto(v)) then return nil end
	return v
end

local function encendido()
	return Md.Manda() and N.Ajuste("qol.questLevels") ~= false
end

local function nivelDeMision(q, dado)
	dado = tonumber(legible(dado))
	if dado and dado > 0 then return dado end
	local QL = rawget(_G, "C_QuestLog")
	if QL and QL.GetQuestDifficultyLevel then
		local ok, n = pcall(QL.GetQuestDifficultyLevel, q)
		n = ok and tonumber(legible(n)) or nil
		if n and n > 0 then return n end
	end
	local d = rawget(_G, "AlfaDatos")
	if type(d) == "table" and d.Listo and d.Listo() and d.Mision then
		local ok, m = pcall(d.Mision, q)
		local n = ok and type(m) == "table" and tonumber(m.nivel) or nil
		if n and n > 0 then return n end
	end
	return nil
end

local function elite(q)
	local QL = rawget(_G, "C_QuestLog")
	if not (QL and QL.IsEliteQuest) then return false end
	local ok, si = pcall(QL.IsEliteQuest, q)
	return ok and legible(si) == true
end

function Nv.Prefijo(q, nivel)
	q = tonumber(q)
	if not q or q <= 0 then return nil end
	local n = nivelDeMision(q, nivel)
	if not n then return nil end
	return "[" .. tostring(n) .. (elite(q) and "+" or "") .. "] ", n
end

-- Colores, íconos y enlaces al principio de un título: el nivel va después,
-- justo antes de las palabras.
local DELANTE = { "^|c%x%x%x%x%x%x%x%x", "^|cn[%w_]+:", "^|A.-|a", "^|T.-|t", "^|H.-|h.-|h", "^ +" }
local function dondeEmpieza(t)
	local p, otra = 1, true
	while otra do
		otra = false
		for _, patron in ipairs(DELANTE) do
			local _, e = find(t, patron, p)
			if e then p, otra = e + 1, true break end
		end
	end
	return p
end

local function rehacer(letrero, tipo)
	if tipo == CHARLA then
		if letrero.Resize then pcall(letrero.Resize, letrero) end
	elseif tipo == SALUDO then
		local icono = letrero.Icon
		local alto = (letrero.GetTextHeight and letrero:GetTextHeight() or 0) + 2
		letrero:SetHeight(max(alto, icono and icono:GetHeight() or 0))
	end
end

local function aplicar(letrero)
	local q = mision[letrero]
	if not q or not encendido() then return end
	local t = legible(letrero:GetText())
	if type(t) ~= "string" or t == "" or t == nuestro[letrero] then return end
	local pre, n = Nv.Prefijo(q, nivelDe[letrero] or nil)
	if not pre then return end
	if find(t, "[" .. n .. "]", 1, true) or find(t, "[" .. n .. "+]", 1, true) then return end
	local p = dondeEmpieza(t)
	local nuevo = p == 1 and (pre .. t) or (sub(t, 1, p - 1) .. pre .. sub(t, p))
	letrero:SetText(nuevo)
	original[letrero], nuestro[letrero] = t, nuevo
	rehacer(letrero, tipoDe[letrero])
end

local function devolver(letrero)
	local suyo = nuestro[letrero]
	if suyo and legible(letrero:GetText()) == suyo then
		letrero:SetText(original[letrero])
		rehacer(letrero, tipoDe[letrero])
	end
	nuestro[letrero], original[letrero] = nil, nil
end

-- El juego acaba de escribir el título de la misión q en este letrero.
function Nv.Poner(letrero, q, nivel, tipo)
	if not letrero then return end
	nuestro[letrero], original[letrero] = nil, nil
	q = tonumber(legible(q))
	if not q or q <= 0 then
		mision[letrero] = nil
		return
	end
	mision[letrero], nivelDe[letrero], tipoDe[letrero] = q, tonumber(legible(nivel)) or false, tipo
	aplicar(letrero)
end

---------------------------------------------------------------------------
-- Dónde lo escribe el juego
---------------------------------------------------------------------------
local function enCharla(boton, info)
	if type(info) ~= "table" then return end
	Nv.Poner(boton, info.questID, info.questLevel, CHARLA)
end

local function enSaludo()
	local panel = rawget(_G, "QuestFrameGreetingPanel")
	local lista = panel and panel.titleButtonPool
	if not (lista and lista.EnumerateActive) then return end
	for boton in lista:EnumerateActive() do
		local q
		local i = boton.GetID and boton:GetID()
		if boton.isActive == 1 or boton.isActive == true then
			q = GetActiveQuestID and GetActiveQuestID(i)
		elseif GetAvailableQuestInfo then
			q = select(5, GetAvailableQuestInfo(i))
		end
		Nv.Poner(boton, q, nil, SALUDO)
	end
end

local function enDetalle(plantilla)
	local titulo = rawget(_G, "QuestInfoTitleHeader")
	if not (titulo and type(plantilla) == "table" and type(plantilla.elements) == "table") then return end
	local conTitulo = false
	for _, e in ipairs(plantilla.elements) do
		if e == rawget(_G, "QuestInfo_ShowTitle") then conTitulo = true break end
	end
	if not conTitulo then return end
	local q
	local QL = rawget(_G, "C_QuestLog")
	if plantilla.questLog and QL and QL.GetSelectedQuest then q = QL.GetSelectedQuest()
	elseif GetQuestID then q = GetQuestID() end
	Nv.Poner(titulo, q, nil, DETALLE)
end

local enganchado = {}
local function engancharMixin(nombre)
	local mx = rawget(_G, nombre)
	if enganchado[nombre] or type(mx) ~= "table" or type(mx.Setup) ~= "function" or not hooksecurefunc then return end
	enganchado[nombre] = true
	hooksecurefunc(mx, "Setup", function(boton, info) pcall(enCharla, boton, info) end)
end

local function enganchar()
	engancharMixin("GossipAvailableQuestButtonMixin")
	engancharMixin("GossipActiveQuestButtonMixin")
	if not enganchado.saludo then
		local panel = rawget(_G, "QuestFrameGreetingPanel")
		if panel and panel.HookScript then
			enganchado.saludo = true
			panel:HookScript("OnShow", function() pcall(enSaludo) end)
		end
	end
	if not enganchado.detalle and hooksecurefunc and rawget(_G, "QuestInfo_Display") then
		enganchado.detalle = true
		hooksecurefunc("QuestInfo_Display", function(plantilla) pcall(enDetalle, plantilla) end)
	end
end

N.AlConectar(function() if Md.Manda() then enganchar() end end)
N.Evento("ADDON_LOADED", function() if Md.Manda() then enganchar() end end)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta ~= "qol.questLevels" and ruta ~= "qol.questDB" then return end
	if encendido() then
		enganchar()
		for letrero in pairs(mision) do aplicar(letrero) end
	else
		for letrero in pairs(nuestro) do devolver(letrero) end
	end
end)
