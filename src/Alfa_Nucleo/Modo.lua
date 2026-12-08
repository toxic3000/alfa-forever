-- Alfa - Núcleo: Alfa sencillo o completo (1.2.9). toxic3000 / La Jauría.
-- GPL-3.0.
--
-- 1.5.9 (pedido de Toxic): «Sencillo» trae el menú completo. Esconde ajustes
-- (las páginas de N.AVANZADAS, que siguen en el buscador y con su comando),
-- nunca actividades: antes quitaba Oficios, Mazmorras y Manada a quien
-- empezaba. Y salen menos avisos: los marcados K.Aviso({ detalle = true }).
-- «Completo» es todo Alfa. El ajuste es bienvenida.modo (Alfa_Bienvenida lo
-- registra; sin ella, Alfa es completo).
--
--   N.Modo() -> "sencillo" | "completo"     N.Sencillo() -> bool
--   N.AVANZADAS[clave de página] = true       N.PaginaVisible(clave) -> bool
--
-- La barra del motor pregunta N.PaginaVisible por cada página (listed, en
-- motor/Alfa/UI/Options.lua); con «Completo» todas salen.

local _, N = ...

function N.Modo()
	local m = N.Ajuste and N.Ajuste("bienvenida.modo")
	return m == "sencillo" and "sencillo" or "completo"
end
function N.Sencillo() return N.Modo() == "sencillo" end

local function opciones() return N.Ventana end

-- 1.3.2: las páginas avanzadas del motor (para autores de guías y quien usa
-- mando u otros addons) no salen en Ajustes con Alfa sencillo; siguen ahí con
-- su comando, la búsqueda o «Completo».
N.AVANZADAS = { recorder = true, guidepacks = true, integrations = true, gamepad = true, thanks = true,
	-- 1.3.6: con Alfa sencillo, Ajustes deja Estilo y sonido, Comodidades (lo
	-- de cada día, a propósito desde la 1.3.2), Misiones y Acerca de. La guía,
	-- la apariencia fina, el mapa y el descubrimiento siguen en el buscador,
	-- con su comando y en «Completo».
	guide = true, appearance = true, map = true, discovery = true }

function N.PaginaVisible(clave)
	if not N.Sencillo() or type(clave) ~= "string" then return true end
	return not N.AVANZADAS[clave]
end

-- La barra de la ventana de Alfa pregunta N.PaginaVisible por cada página
-- (motor/Alfa/UI/Options.lua, listed): sin páginas a la vista, una sección
-- no sale, y elegir una sección abre una de sus páginas a la vista.
-- (Hasta la primera ola de la 1.2.9 el núcleo envolvía la barra; ya no hace falta.)
N.EnvolverBarra = function() return true end

local function repintarBarra()
	local O = opciones()
	if O and O.frame and O.frame.IsShown and O.frame:IsShown() and O.RefreshNav then pcall(O.RefreshNav) end
end

if N.Escuchar then
	N.Escuchar("SETTING_CHANGED", function(ruta)
		if ruta == "bienvenida.modo" or ruta == "bienvenida" or ruta == "" then repintarBarra() end
	end)
end
