-- Alfa - Base: lo pequeño que todo Alfa comparte (1.4.7). toxic3000 / La Jauría. GPL-3.0.
--
--   N.Escribir(...)               una línea en el chat con «Alfa:» delante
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

function B.Escribir(...)
	local n = select("#", ...)
	local partes = {}
	for i = 1, n do partes[i] = tostring((select(i, ...))) end
	DEFAULT_CHAT_FRAME:AddMessage(PREFIJO .. table.concat(partes, " "))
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

B.Publicar("Escribir", "Sonido", "Comillas", "NombreReputacion", "NombreCalidad", "DISCORD")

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
