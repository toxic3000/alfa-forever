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
--   N.Oculto() / N.Ocultar(si)    Alfa oculto (el interruptor por personaje)
--   N.OcultoConFlecha() / N.OcultarConFlecha(si)   «la flecha se queda al ocultar»
--
-- En la 1.4.7 lo oculto es todavía el del motor (el puente pone B.LeerOculto y
-- compañía); sin el motor, Alfa nunca está oculto. En la 1.4.8 será propio.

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

function B.Oculto()
	local leer = B.LeerOculto
	return leer and leer() and true or false
end
function B.Ocultar(si)
	local poner = B.PonerOculto
	if poner then poner(si and true or false) end
end
function B.OcultoConFlecha()
	local leer = B.LeerConFlecha
	return leer and leer() and true or false
end
function B.OcultarConFlecha(si)
	local poner = B.PonerConFlecha
	if poner then poner(si and true or false) end
end

function B.Sonido(sonido, canal, flecha)
	local oculto = B.Oculto()
	if flecha then
		if oculto and not B.OcultoConFlecha() then return false end
	elseif oculto then
		return false
	end
	if type(sonido) == "string" then
		if not PlaySoundFile then return false end
		return PlaySoundFile(sonido, canal)
	end
	if not PlaySound then return false end
	return PlaySound(sonido, canal)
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

function B.NombreCalidad(q)
	if type(q) ~= "number" then return nil end
	local s = _G["ITEM_QUALITY" .. q .. "_DESC"]
	if type(s) == "string" and s ~= "" then return s end
	return nil
end

B.Publicar("Escribir", "Sonido", "Comillas", "NombreReputacion", "NombreCalidad", "DISCORD",
	"Oculto", "Ocultar", "OcultoConFlecha", "OcultarConFlecha")
