-- Alfa - Núcleo: lo importante, en voz alta (1.4.3, mejora 83). toxic3000 /
-- La Jauría. GPL-3.0.
--
-- Opcional y apagado de fábrica (nucleo.voz): los avisos importantes de Alfa
-- (prioridad 1 y 2: «bolsas llenas», «tu equipo se rompe», «te atacan») los lee
-- la voz del propio juego (texto a voz de las opciones de accesibilidad,
-- C_VoiceChat.SpeakText; no tiene restricciones: referencia/.../VoiceChatDocumentation.lua).
-- Sin la voz del juego (un cliente que no la trae) no hace nada.
--   N.Hablar(texto [, o]) -> bool    o.forzar: aunque el ajuste esté apagado (el botón «Probar»)
--   N.HayVoz() -> bool
-- Una misma frase no se repite en 60 s, y nunca dos en menos de 4 s. Se lee
-- sin los códigos de color, íconos ni enlaces.

local _, N = ...
local A = N.A

local type, pairs, pcall, tostring, tonumber, rawget = type, pairs, pcall, tostring, tonumber, rawget

if A and A.RegisterDefaults then A.RegisterDefaults("nucleo", { voz = false, vozVelocidad = 0, vozVolumen = 100 }) end

local REPETIR, ESPACIO = 60, 4
local dichas, ultima = {}, -1e9

local function api()
	local V = rawget(_G, "C_VoiceChat")
	if type(V) == "table" and type(V.SpeakText) == "function" then return V end
	return nil
end

-- La voz que eligió el jugador en las opciones del juego, o la primera.
local function voz(V)
	local S = rawget(_G, "C_TTSSettings")
	if type(S) == "table" and type(S.GetVoiceOptionID) == "function" then
		local ok, id = pcall(S.GetVoiceOptionID, 0)
		if ok and type(id) == "number" then return id end
	end
	if type(V.GetTtsVoices) == "function" then
		local ok, lista = pcall(V.GetTtsVoices)
		if ok and type(lista) == "table" and type(lista[1]) == "table" and type(lista[1].voiceID) == "number" then return lista[1].voiceID end
	end
	return 0
end

function N.HayVoz() return api() ~= nil end

-- Sin |c..|r, |T..|t, |H..|h ni |A..|a: lo que se ve, no los códigos.
local function limpio(t)
	t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|A.-|a", "")
	t = t:gsub("|H.-|h(.-)|h", "%1"):gsub("|n", " "):gsub("\n", ". "):gsub("%s+", " ")
	return (t:match("^%s*(.-)%s*$"))
end
N.TextoParaVoz = limpio

function N.Hablar(texto, o)
	if type(texto) ~= "string" or (issecretvalue and issecretvalue(texto)) then return false end
	o = type(o) == "table" and o or {}
	if not o.forzar and not (A.Get and A.Get("nucleo.voz")) then return false end
	local V = api()
	if not V then return false end
	texto = limpio(texto)
	if texto == "" then return false end
	local ahora = GetTime and GetTime() or 0
	if not o.forzar then
		if ahora - ultima < ESPACIO then return false end
		if dichas[texto] and ahora - dichas[texto] < REPETIR then return false end
	end
	local id = voz(V)
	local vel = tonumber(A.Get("nucleo.vozVelocidad")) or 0
	local vol = tonumber(A.Get("nucleo.vozVolumen")) or 100
	-- (la forma de ahora: voiceID, text, rate, volume, overlap; la de antes
	-- llevaba el destino en tercer lugar)
	local ok = pcall(V.SpeakText, id, texto, vel, vol, false)
	if not ok then
		local destino = Enum and Enum.VoiceTtsDestination and Enum.VoiceTtsDestination.LocalPlayback or 1
		ok = pcall(V.SpeakText, id, texto, destino, vel, vol)
	end
	if ok then
		dichas[texto] = ahora
		ultima = ahora
		for k, t in pairs(dichas) do if ahora - t > REPETIR then dichas[k] = nil end end
	elseif N.AnotarError then
		N.AnotarError("Interface/AddOns/Alfa_Nucleo/Voz.lua: C_VoiceChat.SpeakText no respondió", nil)
	end
	return ok
end

-- Los avisos importantes (Kit/Ventanas.lua dispara ALFA_AVISO con su o).
if A and A.On then
	A.On("ALFA_AVISO", function(o)
		if type(o) ~= "table" or not (A.Get and A.Get("nucleo.voz")) then return end
		local p = o.alfaPrioridad or (o.importante and 2) or 3
		if type(p) ~= "number" or p > 2 then return end
		local t = o.titulo
		if type(o.texto) == "string" and o.texto ~= "" then t = (type(t) == "string" and t ~= "" and (t .. ". ") or "") .. o.texto end
		if type(t) == "string" then N.Hablar(t) end
	end)
end
