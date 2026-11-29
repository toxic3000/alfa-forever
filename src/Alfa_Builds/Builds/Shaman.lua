-- Alfa - Builds del chamán (toxic3000 / La Jauría). GPL-3.0.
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
M.Clase("SHAMAN", function() return {
	clase = "SHAMAN",
	nombre = L["Chamán"],
	especialidades = {
		elemental = { nombre = L["Elemental"], indice = 1, icono = 16166, rol = "dps" },
		enhancement = { nombre = L["Mejora"], indice = 2, icono = 425336, rol = "dps" },
		restoration = { nombre = (L["Restauración [chamán]"]:gsub(" %[.-%]$", "")), indice = 3, icono = 408521, rol = "sanador" },
	},
	recomendados = { solo = "enhancement-solo-equilibrado" },
	-- Dónde está cada talento de los builds en el árbol clásico
	-- (rama, fila, columna aproximada, rangos). Si Forever le cambió el hechizo y el
	-- nombre, Arbol.lua lo busca ahí. Lo escribe tools/talentos.py.
	posiciones = {
		[16035] = { "elemental", 1, 2, 5 },
		[16038] = { "elemental", 2, 3, 3 },
		[16039] = { "elemental", 1, 1, 5 },
		[16040] = { "elemental", 3, 2, 5 },
		[16041] = { "elemental", 3, 3, 5 },
		[16089] = { "elemental", 5, 2, 1 },
		[16164] = { "elemental", 3, 1, 1 },
		[16166] = { "elemental", 7, 1, 1 },
		[16173] = { "restoration", 2, 3, 5 },
		[16176] = { "restoration", 2, 2, 3 },
		[16178] = { "restoration", 6, 1, 5 },
		[16179] = { "restoration", 1, 2, 5 },
		[16180] = { "restoration", 3, 1, 3 },
		[16182] = { "restoration", 1, 1, 5 },
		[16188] = { "restoration", 5, 2, 1 },
		[16189] = { "restoration", 3, 3, 1 },
		[16190] = { "restoration", 7, 1, 1 },
		[16194] = { "restoration", 4, 2, 5 },
		[16252] = { "enhancement", 4, 2, 5 },
		[16253] = { "enhancement", 1, 2, 5 },
		[16255] = { "enhancement", 2, 2, 5 },
		[16256] = { "enhancement", 4, 1, 5 },
		[16259] = { "enhancement", 3, 1, 2 },
		[16261] = { "enhancement", 2, 4, 3 },
		[16262] = { "enhancement", 2, 3, 2 },
		[16266] = { "enhancement", 5, 2, 3 },
		[16268] = { "enhancement", 5, 3, 1 },
		[16269] = { "enhancement", 3, 2, 1 },
		[16578] = { "elemental", 6, 1, 5 },
		[17364] = { "enhancement", 7, 1, 1 },
		[17485] = { "enhancement", 1, 1, 5 },
		[28996] = { "elemental", 2, 2, 3 },
		[28999] = { "elemental", 5, 1, 2 },
		[29062] = { "elemental", 4, 2, 3 },
		[29082] = { "enhancement", 6, 1, 5 },
		[29192] = { "enhancement", 5, 1, 2 },
		[29206] = { "restoration", 5, 1, 3 },
		[30160] = { "elemental", 4, 3, 3 },
	},
	builds = {
		{
			id = "elemental-solo-equilibrado", spec = "elemental", objetivo = "solo", estilo = "equilibrado",
			titulo = L["Elemental para subir"],
			resumen = L["Rayos y fuego desde lejos: mucho daño de golpe."],
			talentos = {
				{ 16035, 5, "Concussion" },
				{ 16039, 5, "Convection" },
				{ 16041, 5, "Call of Thunder" },
				{ 30160, 3, "Elemental Devastation" },
				{ 16164, 1, "Elemental Focus" },
				{ 16038, 1, "Call of Flame" },
				{ 16089, 1, "Elemental Fury" },
				{ 28999, 2, "Storm Reach" },
				{ 16038, 3 },
				{ 16578, 5, "Lightning Mastery" },
				{ 16166, 1, "Elemental Mastery" },
				{ 16040, 5, "Reverberation" },
				{ 28996, 3, "Elemental Warding" },
				{ 29062, 3, "Eye of the Storm" },
				{ 17485, 5, "Ancestral Knowledge" },
				{ 16262, 2, "Improved Ghost Wolf" },
				{ 16261, 2, "Improved Lightning Shield" },
			},
			stats = { "sp", "int", "spellCrit", "spellHit", "mp5" },
			consejos = {
				L["Lanza tu hechizo más fuerte primero y remata con un choque."],
				L["Pon un tótem antes de empezar la pelea."],
			},
		},
		{
			id = "enhancement-solo-equilibrado", spec = "enhancement", objetivo = "solo", estilo = "equilibrado",
			titulo = L["Mejora para subir"],
			resumen = L["Cuerpo a cuerpo con tótems y golpes elementales: el chamán que mejor sube."],
			talentos = {
				{ 17485, 5, "Ancestral Knowledge" },
				{ 16255, 5, "Thundering Strikes" },
				{ 16269, 1, "Two-Handed Axes and Maces" },
				{ 16262, 2, "Improved Ghost Wolf" },
				{ 16259, 2, "Enhancing Totems" },
				{ 16256, 5, "Flurry" },
				{ 16266, 3, "Elemental Weapons" },
				{ 16261, 2, "Improved Lightning Shield" },
				{ 29082, 5, "Weapon Mastery" },
				{ 17364, 1, "Stormstrike" },
				{ 16268, 1, "Parry" },
				{ 16252, 5, "Toughness" },
				{ 29192, 2, "Improved Weapon Totems" },
				{ 16035, 5, "Concussion" },
				{ 16039, 5, "Convection" },
				{ 16038, 2, "Call of Flame" },
			},
			stats = { "str", "dps", "crit", "hit", "agi", "int" },
			consejos = {
				L["Usa un arma lenta y fuerte: tus mejoras de arma pegan con cada golpe."],
				L["Pon tus tótems al empezar cada pelea grande."],
			},
		},
		{
			id = "restoration-solo-equilibrado", spec = "restoration", objetivo = "solo", estilo = "equilibrado", armas = "escudo",
			titulo = (L["Restauración para subir [chamán]"]:gsub(" %[.-%]$", "")),
			resumen = L["El sanador de los chamanes: curas en cadena y tótems que ayudan a todo el grupo."],
			talentos = {
				{ 16179, 5, "Tidal Focus" },
				{ 16173, 5, "Totemic Focus" },
				{ 16180, 3, "Nature's Guidance" },
				{ 16176, 2, "Ancestral Healing" },
				{ 16194, 5, "Tidal Mastery" },
				{ 16188, 1, "Nature's Swiftness" },
				{ 29206, 3, "Healing Way" },
				{ 16189, 1, "Totemic Mastery" },
				{ 16178, 5, "Purification" },
				{ 16190, 1, "Mana Tide Totem" },
				{ 16182, 5, "Improved Healing Wave" },
				{ 17485, 5, "Ancestral Knowledge" },
				{ 16253, 5, "Shield Specialization" },
				{ 16261, 3, "Improved Lightning Shield" },
				{ 16262, 2, "Improved Ghost Wolf" },
			},
			stats = { "heal", "int", "mp5", "spellCrit", "sta" },
			consejos = {
				L["En grupo, deja tus tótems de maná y de curas cerca del grupo."],
				L["En solitario, pelea con choques y cúrate entre monstruos."],
			},
		},
	},
} end)
