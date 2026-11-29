-- Alfa - las mazmorras llevan a la página de Alfa (toxic3000 / La Jauría). GPL-3.0.
--
-- 1.5.0 (paquete 2): el diario de mazmorras del motor (la sección «Dungeons»
-- de su centro) ya no existe. Las mazmorras son la página de Alfa
-- (src/Alfa_Mazmorras, que toma SHOW_DUNGEON: Core/Reemplazos.lua).
--
--   AlfaBase.Mazmorras = Mz
--   Mz.Abrir(clave)     la página de esa mazmorra (nil: el inicio)
--   Mz.Entregar(clave)  la guía para entregar lo de esa mazmorra
--
-- (Este archivo puede salir del orden de carga cuando el motor salga del
-- build: hoy tapa la ventana de Polestar de igual nombre.)

local _, ns = ...
local B = AlfaBase

local Mz = {}
B.Mazmorras = Mz

local function pagina()
	local M = rawget(_G, "AlfaMazmorras")
	return type(M) == "table" and M or nil
end

function Mz.Abrir(clave)
	local Rz = B.Reemplazos
	if Rz and Rz.Llamar("SHOW_DUNGEON", { mazmorra = clave }) then return true end
	local M = pagina()
	if M and M.Abrir then M.Abrir(clave) return true end
	return false
end

-- Lo que hay que entregar tras la mazmorra: la página lo arma (o, si no sabe,
-- se abre en esa mazmorra).
function Mz.Entregar(clave)
	local M = pagina()
	if M and M.Entregar then return M.Entregar(clave) end
	return Mz.Abrir(clave)
end

---------------------------------------------------------------------------
-- COMPATIBILIDAD CON EL MOTOR (1.5.0): la ventana de guía del motor (al final
-- de una guía, «Entregar lo de la mazmorra») pide este nombre. Se va con él.
---------------------------------------------------------------------------
if type(ns.UI) == "table" then
	ns.UI.DungeonsSection = { HandIn = Mz.Entregar, Show = Mz.Abrir, Open = Mz.Abrir }
end
