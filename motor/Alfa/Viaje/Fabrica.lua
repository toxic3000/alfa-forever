-- Alfa - Viaje: los valores de fábrica de la flecha, la ruta y el mapa (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- Hasta la 1.4.9 estos ajustes (nav.* y maps.*) solo los registraba el motor;
-- la flecha, el botón del minimapa, los avisos y Alfa_Mundo los leen por la
-- misma ruta. Aquí se registran los mismos valores, para que sigan igual sin el
-- motor. Carga antes que él: si el motor sigue en el armado, vuelve a poner
-- los mismos valores (nada cambia para nadie). Lo guardado no se toca.

local B = AlfaBase
if type(B) ~= "table" or type(B.Fabrica) ~= "function" then return end

-- Solo lo que nadie registró todavía (otro archivo de Alfa pudo ponerlo antes).
local function faltantes(seccion, t)
	local f, falta = B.AjusteDeFabrica, {}
	for k, v in pairs(t) do
		if type(f) ~= "function" or f(seccion .. "." .. k) == nil then falta[k] = v end
	end
	if next(falta) ~= nil then B.Fabrica(seccion, falta) end
end

-- La flecha y el camino.
faltantes("nav", {
	arrow = true, arrowScale = 1, arrowAlpha = 1, arrowEta = true,
	hideArrowWithGuide = false, arrivalSound = true, distanceUnit = "yards",
	arrowColor = false, arrowNearColor = false,
	-- los pines y la línea en el mapa del juego y el minimapa (Alfa_Mundo)
	worldPins = true, minimapPins = true, minimapRoute = true, trailDots = true,
	mapIcons = "skin", minimapIconSize = 1, upcomingPins = false,
	routeLines = true, lineStyle = "line", lineWidth = 4, dotColor = "route", minimapRouteAlpha = 1,
	minimapLineSize = 0.5, minimapDotsSize = 0.8, minimapSparkleSize = 1.5, minimapRouteSize = 1,
	sparkleIntensity = 0.75, sparkleDensity = 5, sparkleSubtlety = 0.35, sparkleSize = 14,
	sparkleFlow = 0.5, sparkleMax = 140, sparkleColor = "gold", sparkleLater = false,
	-- clic en el mapa, menú de lo cercano, botón de viaje, TomTom
	mapPlan = true, nearbyMenu = true, nearbyButton = true, castPrompt = true,
	tomtom = true, useTomTomArrow = false, blizzardWaypoint = false,
	-- la ruta
	travel = true, detourCaption = false, teleports = true, shareTransit = false,
	navRouting = true, routeStyle = "balanced",
})

-- El mapa del juego y el minimapa.
faltantes("maps", {
	zoneLevels = true, coords = true, minimapCoords = false,
	minimapButton = true, minimapButtonAngle = 225,
	reveal = "tint", dungeonPins = false, taxiPins = true, dockPins = true, innPins = false,
	travelMinimap = false, flightTimer = true, timerPos = false, trackerPos = false,
	servicePins = false, serviceMinimap = false,
})
