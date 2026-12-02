-- Alfa - Núcleo: tu posición, una vez por cuadro (1.5.6, R8). toxic3000 / La Jauría. GPL-3.0.
--
-- La cara para los módulos de lo que guarda la base (motor/Alfa/Base/Cliente.lua,
-- Cl.MiPosicion / Cl.MiPosicionMundo): la primera pregunta de cada cuadro va al
-- juego y las demás leen lo guardado, sin crear tablas nuevas.
--
--   N.MiPosicion()       -> mapa, x, y (0-100, tu mejor mapa) | nil
--   N.MiPosicionMundo()  -> continente, wx, wy (yardas del mundo: wx al norte,
--                           wy al oeste; afuera de instancias sale de UnitPosition) | nil
--   N.PreguntasPosicion() -> mapa, mundo: cuántas veces se le preguntó de verdad
--                           al juego desde que entraste (para medir)
--
-- Las dos pasan por Cl.PosicionEnMapa / Cl.PosicionJugador (no las guardan en
-- local), así que una escena del banco que cambie esas funciones las sigue viendo.
-- Para la posición de otra unidad (la manada, el grupo) sigue N.Cliente.PosicionUnidad(u).

local N = AlfaNucleo
local B = N.Base
local Cl = (type(B) == "table" and B.Cliente) or N.Cliente

function N.MiPosicion()
	if not (Cl and Cl.PosicionEnMapa) then return nil end
	return Cl.PosicionEnMapa()
end

function N.MiPosicionMundo()
	if not (Cl and Cl.PosicionJugador) then return nil end
	return Cl.PosicionJugador()
end

function N.PreguntasPosicion()
	local p = Cl and Cl.POSICION_PREGUNTAS
	if type(p) ~= "table" then return 0, 0 end
	return p.mapa or 0, p.mundo or 0
end

-- Al cambiar de zona, de piso o de mundo a la mitad de un cuadro: lo guardado
-- de ese cuadro ya no sirve.
if Cl and Cl.OlvidarPosicion and N.Evento then
	local olvidar = function() Cl.OlvidarPosicion() end
	for _, ev in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS",
		"NEW_WMO_CHUNK" }) do
		N.Evento(ev, olvidar)
	end
end
