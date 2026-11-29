-- Alfa - Viaje: los textos de la navegación propia (1.4.9). toxic3000 / La Jauría. GPL-3.0.
--
-- La clave es el texto en español; aquí va su inglés. En el juego se leen con
-- P.T(texto) (Viaje.lua): en español la clave, en inglés esto y en los demás
-- idiomas la traducción del núcleo (textos/<idioma>/Alfa_1.4.9-base.json, que
-- tools/textos.py junta en src/Alfa_Nucleo/Idiomas). tools/textos.py lee M.EN:
-- en el juego AlfaViaje ya existe y la tabla va ahí (el espacio del motor no se toca).
local _, M = ...

local EN = {
	["%d yd"] = "%d yd",
	["%d m"] = "%d m",
	["%.1f km"] = "%.1f km",
	["%.1fk yd"] = "%.1fk yd",
	-- /alfa viaje
	["La ruta de Alfa hasta el destino de la flecha y lo que costó calcularla"] = "Alfa's route to the arrow's destination and what it took to work it out",
	["No hay destino en la flecha."] = "The arrow has no destination.",
	["Sin ruta: %s."] = "No route: %s.",
	["Ruta de Alfa: %s en total (calculada en %.1f ms)."] = "Alfa's route: %s in all (worked out in %.1f ms).",
	["A pie, %s"] = "On foot, %s",
	["En vuelo, %d escalas"] = "Flying, %d stops",
	["En barco"] = "By boat",
	["En zepelín"] = "By zeppelin",
	["En tranvía"] = "By tram",
	["Por el portal"] = "Through the portal",
	["Con la piedra de hogar"] = "With the Hearthstone",
	["Con tu hechizo de viaje"] = "With your travel spell",
	["Por donde ya viajaste"] = "The way you travelled before",
	["faltan los datos de viaje de Alfa"] = "Alfa's travel data is missing",
	["en combate"] = "in combat",
	["no sé dónde estás"] = "I don't know where you are",
	["no hay forma de llegar"] = "there is no way to get there",
	-- 1.4.9 (E): lo que dice la flecha en cada tramo de la ruta de Alfa (Seguir.lua)
	["Vuela a %s"] = "Fly to %s",
	["Vuela"] = "Fly",
	["Toma el barco a %s"] = "Take the boat to %s",
	["Toma el zepelín a %s"] = "Take the zeppelin to %s",
	["Toma el tranvía a %s"] = "Take the tram to %s",
	["Toma el portal a %s"] = "Take the portal to %s",
	["Toma el barco"] = "Take the boat",
	["Toma el zepelín"] = "Take the zeppelin",
	["Toma el tranvía"] = "Take the tram",
	["Toma el portal"] = "Take the portal",
	["Camina hasta el maestro de vuelo"] = "Walk to the flight master",
	["Camina hasta el barco"] = "Walk to the boat",
	["Camina hasta la torre del zepelín"] = "Walk to the zeppelin tower",
	["Camina hasta el Tranvía Subterráneo"] = "Walk to the Deeprun Tram",
	["Camina hasta el portal"] = "Walk to the portal",
	["Camina"] = "Walk",
	["Piedra de hogar a %s"] = "Hearth to %s",
	["Usa tu piedra de hogar"] = "Use your Hearthstone",
	["Lanza %s"] = "Cast %s",
	["Usa tu hechizo de viaje"] = "Use your travel spell",
	["%s: ahorra %d min"] = "%s: saves %d min",
}

local V = rawget(_G, "AlfaViaje")
if V then V.EN = EN else M.EN = EN end
