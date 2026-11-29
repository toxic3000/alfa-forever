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
-- 1.5.0 (oleada 3): archivo propio de Alfa (antes UI/Dungeons.lua).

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
