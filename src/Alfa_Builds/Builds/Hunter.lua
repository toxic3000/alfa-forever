-- Alfa - Builds del cazador (toxic3000 / La Jauría). GPL-3.0.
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
M.Clase("HUNTER", function() return {
	clase = "HUNTER",
	nombre = L["Cazador"],
	especialidades = {
		beastmastery = { nombre = L["Dominio de bestias"], indice = 1, icono = 19574, rol = "dps" },
		marksmanship = { nombre = L["Puntería"], indice = 2, icono = 1310687, rol = "dps" },
		survival = { nombre = L["Supervivencia"], indice = 3, icono = 1310533, rol = "dps" },
	},
	recomendados = { solo = "beastmastery-solo-equilibrado" },
	-- Dónde está cada talento de los builds en el árbol clásico
	-- (rama, fila, columna aproximada, rangos). Si Forever le cambió el hechizo y el
	-- nombre, Arbol.lua lo busca ahí. Lo escribe tools/talentos.py.
	posiciones = {
		[19151] = { "survival", 1, 2, 3 },
		[19159] = { "survival", 2, 2, 2 },
		[19168] = { "survival", 6, 1, 5 },
		[19228] = { "survival", 2, 3, 5 },
		[19255] = { "survival", 3, 2, 5 },
		[19263] = { "survival", 3, 3, 1 },
		[19290] = { "survival", 4, 2, 3 },
		[19295] = { "survival", 1, 3, 5 },
		[19306] = { "survival", 5, 2, 1 },
		[19370] = { "survival", 5, 1, 3 },
		[19376] = { "survival", 4, 1, 2 },
		[19386] = { "survival", 7, 1, 1 },
		[19416] = { "marksmanship", 1, 2, 5 },
		[19426] = { "marksmanship", 2, 2, 5 },
		[19434] = { "marksmanship", 3, 1, 1 },
		[19454] = { "marksmanship", 3, 2, 5 },
		[19461] = { "marksmanship", 5, 2, 3 },
		[19485] = { "marksmanship", 4, 2, 5 },
		[19498] = { "marksmanship", 3, 3, 3 },
		[19503] = { "marksmanship", 5, 1, 1 },
		[19506] = { "marksmanship", 7, 1, 1 },
		[19507] = { "marksmanship", 6, 1, 5 },
		[19549] = { "beastmastery", 2, 2, 5 },
		[19552] = { "beastmastery", 1, 1, 5 },
		[19572] = { "beastmastery", 4, 1, 2 },
		[19574] = { "beastmastery", 7, 1, 1 },
		[19577] = { "beastmastery", 5, 2, 1 },
		[19578] = { "beastmastery", 5, 1, 2 },
		[19583] = { "beastmastery", 1, 2, 5 },
		[19590] = { "beastmastery", 5, 3, 2 },
		[19596] = { "beastmastery", 3, 2, 1 },
		[19598] = { "beastmastery", 4, 2, 5 },
		[19609] = { "beastmastery", 2, 3, 3 },
		[19616] = { "beastmastery", 3, 3, 5 },
		[19621] = { "beastmastery", 6, 1, 5 },
		[24293] = { "survival", 1, 1, 3 },
	},
	builds = {
		{
			id = "beastmastery-solo-equilibrado", spec = "beastmastery", objetivo = "solo", estilo = "equilibrado",
			titulo = L["Dominio de bestias para subir"],
			resumen = L["Tu mascota hace gran parte del trabajo y aguanta los golpes: la forma más fácil y segura de subir con cazador."],
			talentos = {
				{ 19552, 5, "Improved Aspect of the Hawk" },
				{ 19609, 3, "Thick Hide" },
				{ 19549, 2, "Improved Aspect of the Monkey" },
				{ 19616, 5, "Unleashed Fury" },
				{ 19598, 5, "Ferocity" },
				{ 19577, 1, "Intimidation" },
				{ 19590, 2, "Bestial Discipline" },
				{ 19578, 2, "Spirit Bond" },
				{ 19621, 5, "Frenzy" },
				{ 19574, 1, "Bestial Wrath" },
				{ 19596, 1, "Bestial Swiftness" },
				{ 19583, 5, "Endurance Training" },
				{ 19572, 2, "Improved Mend Pet" },
				{ 19416, 5, "Efficiency" },
				{ 19426, 5, "Lethal Shots" },
				{ 19434, 1, "Aimed Shot" },
				{ 19498, 1, "Hawk Eye" },
			},
			stats = { "agi", "rdps", "crit", "hit", "ap", "sta" },
			consejos = {
				L["Deja que tu mascota empiece la pelea y dispara cuando el monstruo la esté atacando."],
				L["Dale de comer a tu mascota para que esté contenta y pegue más."],
			},
		},
		{
			id = "marksmanship-solo-equilibrado", spec = "marksmanship", objetivo = "solo", estilo = "equilibrado",
			titulo = L["Puntería para subir"],
			resumen = L["Mucho daño con tu arma a distancia: disparos fuertes antes de que el monstruo llegue."],
			talentos = {
				{ 19416, 5, "Efficiency" },
				{ 19426, 5, "Lethal Shots" },
				{ 19434, 1, "Aimed Shot" },
				{ 19498, 3, "Hawk Eye" },
				{ 19454, 1, "Improved Arcane Shot" },
				{ 19485, 5, "Mortal Shots" },
				{ 19503, 1, "Scatter Shot" },
				{ 19461, 3, "Barrage" },
				{ 19454, 2 },
				{ 19507, 5, "Ranged Weapon Specialization" },
				{ 19506, 1, "Trueshot Aura" },
				{ 19454, 5 },
				{ 19552, 5, "Improved Aspect of the Hawk" },
				{ 19583, 5, "Endurance Training" },
				{ 19616, 5, "Unleashed Fury" },
				{ 19609, 2, "Thick Hide" },
			},
			stats = { "agi", "rdps", "crit", "hit", "rap", "int" },
			consejos = {
				L["Busca siempre el arco, arma de fuego o ballesta con más daño por segundo."],
				L["Mantén al monstruo lejos: tu mascota lo detiene mientras disparas."],
			},
		},
		{
			id = "survival-solo-equilibrado", spec = "survival", objetivo = "solo", estilo = "equilibrado",
			titulo = L["Supervivencia para subir"],
			resumen = L["Trampas, golpes cuerpo a cuerpo de emergencia y mucha agilidad: el cazador más difícil de atrapar."],
			talentos = {
				{ 24293, 3, "Monster Slaying" },
				{ 19151, 2, "Humanoid Slaying" },
				{ 19159, 2, "Savage Strikes" },
				{ 19228, 3, "Improved Wing Clip" },
				{ 19255, 5, "Survivalist" },
				{ 19263, 1, "Deterrence" },
				{ 19290, 3, "Surefooted" },
				{ 19151, 3 },
				{ 19370, 3, "Killer Instinct" },
				{ 19306, 1, "Counterattack" },
				{ 19376, 1, "Trap Mastery" },
				{ 19168, 5, "Lightning Reflexes" },
				{ 19386, 1, "Wyvern Sting" },
				{ 19295, 5, "Deflection" },
				{ 19552, 5, "Improved Aspect of the Hawk" },
				{ 19583, 5, "Endurance Training" },
				{ 19616, 5, "Unleashed Fury" },
			},
			stats = { "agi", "crit", "rdps", "hit", "sta", "ap" },
			consejos = {
				L["Pon una trampa antes de empezar la pelea y lleva al monstruo hacia ella."],
				L["Si te alcanzan, usa tus golpes cuerpo a cuerpo y aléjate otra vez."],
			},
		},
	},
} end)
