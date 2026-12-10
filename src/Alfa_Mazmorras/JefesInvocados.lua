-- Alfa - Mazmorras: los jefes que no están puestos desde el principio (1.7.0, M5; toxic3000 / La Jauría).
-- Armado por tools/botin.py desde VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB (GPL-3.0): no se edita
-- a mano. Solo números: dónde los invoca un guion de la visita o el PNJ u objeto del que salen (yardas de
-- la instancia, como UnitPosition dentro). GPL-3.0.
--   M.JEFES_INVOCADOS[mapa] = { { npc | 0, encuentro, wx, wy, z }, ... }
local _, M = ...

M.JEFES_INVOCADOS = {
	[36] = {
		{ 643, 162, -309, -509, 57 }, -- vmangos: PNJ 642
	},
	[43] = {
		{ 3654, 592, 151, 263, -104 }, -- vmangos: generic_scripts
	},
	[90] = {
		{ 7361, 379, -515, -139, -152 }, -- vmangos: PNJ 7998
	},
	[109] = {
		{ 8443, 492, -467, 276, -91 }, -- vmangos: objeto 148418
	},
	[129] = {
		{ 7355, 434, 2552, 857, 51 }, -- vmangos: objeto 148917
	},
	[209] = {
		{ 7273, 594, 1665, 1188, -3 }, -- vmangos: event_scripts
		{ 7275, 599, 1884, 1202, 9 }, -- cmangos: dbscripts_on_event
		{ 7796, 598, 1882, 1201, 9 }, -- cmangos: dbscripts_on_event
	},
	[229] = {
		{ 10264, 277, 76, -335, 92 }, -- vmangos: objeto 175245
		{ 10268, 273, -194, -338, 64 }, -- vmangos: PNJ 10220
		{ 10584, 271, -24, -392, 49 }, -- cmangos: dbscripts_on_event
	},
	[230] = {
		{ 9537, 238, 914, -148, -50 }, -- vmangos: objeto 164911
	},
	[289] = {
		{ 10506, 451, 310, 93, 102 }, -- cmangos: dbscripts_on_go_use
	},
	[309] = {
		{ 14515, 791, -11541, -1628, 41 }, -- vmangos: event_scripts
		{ 15083, 788, -11901, -1907, 65 }, -- vmangos: gameobject_scripts
	},
	[329] = {
		{ 10813, 478, 3416, -3045, 137 }, -- vmangos: PNJ 10812
	},
	[409] = {
		{ 12018, 671, 757, -1181, -119 }, -- vmangos: objeto 179703
	},
	[469] = {
		{ 11583, 617, -7588, -1262, 482 }, -- vmangos: PNJ 10162
	},
	[531] = {
		{ 15517, 716, -9188, 2092, -64 }, -- vmangos: PNJ 15957
	},
	[533] = {
		{ 0, 692, 2524, -2951, 246 }, -- vmangos: PNJ 16062
		{ 15989, 702, 3523, -5237, 138 }, -- vmangos: objeto 181356
	},
}
