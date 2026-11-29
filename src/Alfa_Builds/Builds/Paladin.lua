-- Alfa - Builds del paladín (toxic3000 / La Jauría). GPL-3.0.
--
-- Orden de talentos de Alfa, armado con los datos de talentos de VMaNGOS/CMaNGOS:
-- los hechizos, rangos y ramas salen de VMaNGOS (GPL-2.0 o posterior, ver
-- CREDITOS.md) y el orden lo escribió Alfa para subir solo. Cada talento:
-- { spellID, rango hasta el que se sube, nombre en inglés }. Los textos en
-- español son de Alfa. Archivo generado: se rehace con
-- `python -I tools/talentos.py` (no se edita a mano la lista de talentos).

local ADDON, M = ...
local L = M.L

-- 1.5.0 (O74): la tabla se arma solo si es tu clase (Datos.lua, M.Clase).
M.Clase("PALADIN", function() return {
	clase = "PALADIN",
	nombre = L["Paladín"],
	especialidades = {
		holy = { nombre = L["Sagrado"], indice = 1, icono = 1310911, rol = "sanador" },
		protection = { nombre = (L["Protección [paladín]"]:gsub(" %[.-%]$", "")), indice = 2, icono = 20925, rol = "tanque" },
		retribution = { nombre = L["Reprensión"], indice = 3, icono = 1310735, rol = "dps" },
	},
	recomendados = { solo = "retribution-solo-equilibrado" },
	-- Dónde está cada talento de los builds en el árbol clásico
	-- (rama, fila, columna aproximada, rangos). Si Forever le cambió el hechizo y el
	-- nombre, Arbol.lua lo busca ahí. Lo escribe tools/talentos.py.
	posiciones = {
		[5923] = { "holy", 6, 1, 5 },
		[9452] = { "retribution", 3, 1, 3 },
		[20042] = { "retribution", 1, 1, 5 },
		[20049] = { "retribution", 6, 1, 5 },
		[20060] = { "retribution", 2, 3, 5 },
		[20066] = { "retribution", 7, 1, 1 },
		[20096] = { "protection", 3, 4, 5 },
		[20101] = { "retribution", 1, 2, 5 },
		[20111] = { "retribution", 5, 1, 3 },
		[20117] = { "retribution", 3, 2, 5 },
		[20127] = { "protection", 1, 2, 5 },
		[20138] = { "protection", 1, 1, 5 },
		[20143] = { "protection", 2, 3, 5 },
		[20148] = { "protection", 3, 3, 3 },
		[20174] = { "protection", 2, 2, 2 },
		[20177] = { "protection", 5, 2, 5 },
		[20189] = { "protection", 2, 1, 3 },
		[20196] = { "protection", 6, 1, 5 },
		[20205] = { "holy", 2, 1, 5 },
		[20210] = { "holy", 4, 1, 5 },
		[20216] = { "holy", 5, 1, 1 },
		[20217] = { "protection", 3, 1, 1 },
		[20218] = { "retribution", 5, 2, 1 },
		[20224] = { "holy", 2, 2, 5 },
		[20237] = { "holy", 3, 1, 3 },
		[20244] = { "holy", 4, 2, 2 },
		[20257] = { "holy", 1, 2, 5 },
		[20262] = { "holy", 1, 1, 5 },
		[20335] = { "retribution", 2, 2, 3 },
		[20359] = { "holy", 5, 2, 3 },
		[20375] = { "retribution", 3, 3, 1 },
		[20468] = { "protection", 3, 2, 3 },
		[20473] = { "holy", 7, 1, 1 },
		[20911] = { "protection", 5, 1, 1 },
		[20925] = { "protection", 7, 1, 1 },
		[25956] = { "retribution", 2, 1, 2 },
		[26022] = { "retribution", 3, 4, 2 },
		[26573] = { "holy", 3, 2, 1 },
	},
	builds = {
		{
			id = "holy-solo-equilibrado", spec = "holy", objetivo = "solo", estilo = "equilibrado", armas = "escudo",
			titulo = L["Sagrado para subir"],
			resumen = L["El sanador de los paladines: curas fuertes y mucha armadura, ideal para grupos."],
			talentos = {
				{ 20262, 5, "Divine Strength" },
				{ 20224, 5, "Improved Seal of Righteousness" },
				{ 26573, 1, "Consecration" },
				{ 20257, 5, "Divine Intellect" },
				{ 20210, 5, "Illumination" },
				{ 20216, 1, "Divine Favor" },
				{ 20359, 3, "Lasting Judgement" },
				{ 5923, 5, "Holy Power" },
				{ 20473, 1, "Holy Shock" },
				{ 20205, 5, "Spiritual Focus" },
				{ 20237, 3, "Healing Light" },
				{ 20244, 2, "Improved Blessing of Wisdom" },
				{ 20138, 5, "Improved Devotion Aura" },
				{ 20143, 5, "Toughness" },
			},
			stats = { "heal", "int", "mp5", "spellCrit", "sta" },
			consejos = {
				L["En grupo, cura al tanque antes que a nadie."],
				L["Lleva siempre un sello puesto aunque estés curando."],
			},
		},
		{
			id = "protection-solo-equilibrado", spec = "protection", objetivo = "solo", estilo = "equilibrado", armas = "escudo",
			titulo = (L["Protección para subir [paladín]"]:gsub(" %[.-%]$", "")),
			resumen = L["Escudo y luz sagrada: un tanque muy resistente que recupera su propio maná."],
			talentos = {
				{ 20138, 5, "Improved Devotion Aura" },
				{ 20143, 5, "Toughness" },
				{ 20127, 5, "Redoubt" },
				{ 20148, 3, "Shield Specialization" },
				{ 20217, 1, "Blessing of Kings" },
				{ 20189, 3, "Precision" },
				{ 20911, 1, "Blessing of Sanctuary" },
				{ 20177, 5, "Reckoning" },
				{ 20174, 2, "Guardian's Favor" },
				{ 20925, 1, "Holy Shield" },
				{ 20196, 5, "One-Handed Weapon Specialization" },
				{ 20468, 3, "Improved Righteous Fury" },
				{ 20096, 5, "Anticipation" },
				{ 20262, 5, "Divine Strength" },
				{ 20257, 2, "Divine Intellect" },
			},
			stats = { "sta", "defense", "armor", "block", "sp", "int" },
			consejos = {
				L["Mantén Furia recta encendida cuando tanquees."],
				L["Junta varios monstruos: tus golpes sagrados alcanzan a todos."],
			},
		},
		{
			id = "retribution-solo-equilibrado", spec = "retribution", objetivo = "solo", estilo = "equilibrado", armas = "2h",
			titulo = L["Reprensión para subir"],
			resumen = L["Arma de dos manos, sellos y juicios: el paladín que mejor sube en solitario."],
			talentos = {
				{ 20101, 5, "Benediction" },
				{ 25956, 2, "Improved Judgement" },
				{ 20060, 3, "Deflection" },
				{ 20375, 1, "Seal of Command" },
				{ 20117, 5, "Conviction" },
				{ 9452, 3, "Vindication" },
				{ 20060, 4 },
				{ 20111, 3, "Two-Handed Weapon Specialization" },
				{ 20218, 1, "Sanctity Aura" },
				{ 20060, 5 },
				{ 20049, 5, "Vengeance" },
				{ 20066, 1, "Repentance" },
				{ 20335, 3, "Improved Seal of the Crusader" },
				{ 26022, 2, "Pursuit of Justice" },
				{ 20042, 5, "Improved Blessing of Might" },
				{ 20262, 5, "Divine Strength" },
				{ 20257, 5, "Divine Intellect" },
			},
			stats = { "str", "dps", "crit", "hit", "agi", "int" },
			consejos = {
				L["Busca el arma de dos manos más lenta y fuerte: tus sellos pegan con ella."],
				L["Usa el juicio y vuelve a poner tu sello enseguida."],
			},
		},
	},
} end)
