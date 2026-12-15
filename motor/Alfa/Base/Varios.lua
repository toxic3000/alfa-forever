-- Alfa - Base: lo pequeño que todo Alfa comparte (1.4.7). toxic3000 / La Jauría. GPL-3.0.
--
--   N.Escribir(...)               una línea en el chat con «Alfa:» delante (1.7.7: por la salida única,
--                                 N.LineaChat; la respuesta a un /alfa sale en la pestaña donde lo escribiste)
--   N.Sonido(sonido, canal, flecha) -> lo que dio el juego, false si calló
--                                 (número: PlaySound; texto: PlaySoundFile). Con
--                                 Alfa oculto no suena; flecha = true: suena
--                                 mientras la flecha se quede al ocultar.
--   N.Comillas(nombre)            "“Tu lugar en el mundo”" con las comillas del idioma
--   N.NombreReputacion(n)         1 (Odiado) .. 8 (Exaltado), como lo escribe el juego
--   N.NombreCalidad(q)            0 (Pobre) .. 6 (Artefacto), como lo escribe el juego
--   N.DISCORD                     la invitación al Discord de La Jauría
--
-- 1.4.8: lo oculto (N.Oculto, N.Ocultar...) es propio de Alfa: Capa.lua.

local B = AlfaBase
local type, tostring, select, ipairs = type, tostring, select, ipairs

local PREFIJO = "|cff8be04eAlfa|r: "

-- 1.7.7 (mejora 10): UNA sola salida para todo lo que Alfa escribe en tu chat (nadie más llama
-- DEFAULT_CHAT_FRAME:AddMessage: lo revisa tools/trampas.py).
--   N.LineaChat(texto, para)   una línea tal cual (sin «Alfa:»). para:
--       nil | "respuesta"  la ventana donde escribiste el /alfa que corre ahora (si sigue abierta); si no, General
--       "misiones"         tus líneas de misiones yendo solo: la pestaña que elegiste (Comodidades/Pestanas.lua); si no, General
--       "general"          siempre General
--   N.VentanaChat(para) -> la ventana de chat que toca
--   N.DestinoChat(para, fn)    quien sabe a dónde va «para» (fn() -> ventana | nil)
--   B.ConRespuestaEn(ventana, fn, ...)   corre fn con las respuestas yendo a esa ventana
-- Solo AddMessage en ventanas abiertas (a la vista o en el dock); nunca se reemplaza el de una ventana del juego.
local respuesta -- la ventana del /alfa que corre ahora (la caja del juego la pasa: ChatFrameEditBox.lua:271)
local destinos = {}
local function abierta(cf)
	if type(cf) ~= "table" or type(cf.AddMessage) ~= "function" then return false end
	if cf.isDocked then return true end
	return type(cf.IsShown) ~= "function" or cf:IsShown() and true or false
end
function B.DestinoChat(para, fn)
	if type(para) == "string" then destinos[para] = type(fn) == "function" and fn or nil end
end
function B.VentanaChat(para)
	local general = rawget(_G, "DEFAULT_CHAT_FRAME")
	if para == "general" then return general end
	if para == "misiones" then
		local fn = destinos.misiones
		if fn then
			local ok, cf = pcall(fn)
			if ok and abierta(cf) then return cf end
		end
		return general
	end
	if respuesta and abierta(respuesta) then return respuesta end
	return general
end
function B.LineaChat(texto, para)
	local cf = B.VentanaChat(para)
	if cf and cf.AddMessage then cf:AddMessage(texto) end
end
-- 1.7.7 (mejora 9): deja `texto` escrito en tu caja del chat (tú eliges el canal y das Intro; nunca se manda
-- solo). Primero ChatFrameUtil.OpenChat (el juego lo tiene siempre); ChatFrame_OpenChat solo existe con la
-- opción vieja loadDeprecationFallbacks. No es protegido: responde a tu clic también en pelea. -> true si quedó
function B.AbrirChat(texto, cf)
	if type(texto) ~= "string" then return false end
	local U = rawget(_G, "ChatFrameUtil")
	local abrir = type(U) == "table" and rawget(U, "OpenChat") or nil
	if type(abrir) == "function" and pcall(abrir, texto, cf) then return true end
	local viejo = rawget(_G, "ChatFrame_OpenChat")
	if type(viejo) == "function" and pcall(viejo, texto, cf) then return true end
	return false
end

function B.ConRespuestaEn(cf, fn, ...)
	local antes = respuesta
	respuesta = abierta(cf) and cf or nil
	local r = { pcall(fn, ...) }
	respuesta = antes
	if not r[1] then error(r[2], 0) end
	return unpack(r, 2)
end

function B.Escribir(...)
	local n = select("#", ...)
	local partes = {}
	for i = 1, n do partes[i] = tostring((select(i, ...))) end
	B.LineaChat(PREFIJO .. table.concat(partes, " "))
end

B.DISCORD = "https://discord.gg/hUNjA6BJwh"

function B.Sonido(sonido, canal, flecha)
	local oculto = B.Oculto()
	if flecha then
		if oculto and not B.OcultoConFlecha() then return false end
	elseif oculto then
		return false
	end
	return B.TocarSonido(sonido, canal)
end

-- 1.5.9: el juego tiene dos timbres. Un archivo (por su ruta o por su número
-- de archivo, que siempre pasa del medio millón: el aullido, la campana del
-- muelle) suena con PlaySoundFile; un SOUNDKIT (números chicos), con PlaySound.
-- Un archivo pedido a PlaySound no suena ni avisa: así se quedó mudo el lobo.
local PRIMER_ARCHIVO = 500000
function B.EsArchivoDeSonido(sonido)
	return type(sonido) == "string" or (type(sonido) == "number" and sonido >= PRIMER_ARCHIVO)
end

function B.TocarSonido(sonido, canal)
	local tocar = PlaySound
	if B.EsArchivoDeSonido(sonido) then tocar = PlaySoundFile end
	if not tocar then return false end
	return tocar(sonido, canal)
end

-- Las comillas de cada idioma vienen en la traducción «quote marks: “%s”»
-- (deDE „…“, frFR « … », ruRU «…», zhTW 「…」). Un nombre que ya trae las suyas
-- se queda así; nil y "" vuelven igual.
local PROPIAS = { '"', "\226\128\156", "\226\128\157", "\226\128\158", "\194\171", "\194\187",
	"\227\128\140", "\227\128\141", "\227\128\142", "\227\128\143" }
local MOLDE = "\226\128\156%s\226\128\157"
function B.Comillas(nombre)
	if type(nombre) ~= "string" or nombre == "" then return nombre end
	for _, q in ipairs(PROPIAS) do
		if nombre:find(q, 1, true) then return nombre end
	end
	local molde = B.Traducir and B.Traducir("quote marks: " .. MOLDE) or nil
	return (type(molde) == "string" and molde or MOLDE):format(nombre)
end

-- Términos del juego en sus propias palabras (nil si el cliente no los tiene).
function B.NombreReputacion(n)
	if type(n) ~= "number" then return nil end
	local clave = "FACTION_STANDING_LABEL" .. n
	if type(_G[clave]) ~= "string" then return nil end
	return GetText and GetText(clave, UnitSex and UnitSex("player")) or _G[clave]
end

-- El nombre de una calidad de objeto en tu idioma (el texto del juego
-- ITEM_QUALITY<n>_DESC: «Poco común», «Raro»...), o nil.
function B.NombreCalidad(q)
	local nombre = type(q) == "number" and rawget(_G, "ITEM_QUALITY" .. tostring(q) .. "_DESC") or nil
	return (type(nombre) == "string" and nombre ~= "") and nombre or nil
end

-- 1.7.9 (6): hasta `n` letras de `s` sin partir una letra de varios bytes (una con acento, la cirílica, la china):
-- cortar por bytes (s:sub(1, n)) dejaba un pedazo suelto al final y salía un cuadrito roto. Con `puntos`, «…» al
-- final si se cortó. Un texto que no es texto (o un secreto) vuelve tal cual. El único cortador de textos que se ven.
--   N.Cortar(s, n, puntos) -> texto
function B.Cortar(s, n, puntos)
	if issecretvalue and issecretvalue(s) then return s end
	if type(s) ~= "string" then return s end
	n = tonumber(n) or 0
	if #s <= n then return s end -- (n bytes ya son n letras o menos)
	local out, k, cortado = {}, 0, false
	for c in s:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
		if k >= n then cortado = true break end
		k = k + 1
		out[k] = c
	end
	local r = table.concat(out)
	if cortado and puntos then r = r .. "\226\128\166" end
	return r
end

B.Publicar("Escribir", "Sonido", "Comillas", "NombreReputacion", "NombreCalidad", "DISCORD", "LineaChat", "VentanaChat",
	"DestinoChat", "AbrirChat", "Cortar")

-- 1.5.6 (R4/R7): ¿algo de Alfa se anima ahora a la vista? (la intro del lobo, las notas
-- de versión, un anuncio grande). Lo pesado que puede esperar (cargar el mapa a pie,
-- armar la ventana de Alfa) espera a que no: un saltito encima de una animación se nota
-- mucho más que el mismo saltito con el juego quieto. N.HayAnimacion() en los módulos.
local ANIMADOS = { "AlfaIntro", "AlfaNotasVersion", "AlfaAnuncio", "AlfaAnuncioChico" }
function B.HayAnimacion()
	for i = 1, #ANIMADOS do
		local f = rawget(_G, ANIMADOS[i])
		if type(f) == "table" and type(f.IsVisible) == "function" and f:IsVisible() then return true end
	end
	return false
end
B.Publicar("HayAnimacion")
