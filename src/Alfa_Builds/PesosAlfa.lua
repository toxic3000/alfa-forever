-- Alfa - Builds: los pesos de estadísticas de Alfa (toxic3000 / La Jauría). GPL-3.0.
--
-- Escritos a mano por Alfa (1.4.8) con lo que se sabe del juego clásico, sin
-- copiar escalas de ninguna web ni de ningún addon. La unidad de cada rama es
-- su estadística principal (1 punto de fuerza, de agilidad, de poder de
-- hechizos o de sanación vale 1) y lo demás va en relación con ella. Las
-- razones, clase por clase, están en docs/notas-1.4.8/d.md («Los pesos de Alfa»).
--
-- Claves: str agi sta int spi armor health mana · ap (poder de ataque, cuerpo a
-- cuerpo y a distancia) rap (solo a distancia) · sp (daño y sanación con
-- hechizos) heal (solo sanación) · crit hit (1 = 1 %) spellCrit spellHit ·
-- mp5 hp5 (cada 5 s) · defense dodge parry block blockValue · dps (arma cuerpo a
-- cuerpo) rdps (arma a distancia).
--
-- Lo lee N.Equipo (Puntaje.lua): E.Pesos(clase, rama, nivel).

local ADDON, M = ...
local P = {}
M.PesosAlfa = P

-- Las ramas de cada clase en el orden de sus pestañas de talentos, y la que se
-- usa sin puntos (para subir de nivel).
P.RAMAS = {
	WARRIOR = { "arms", "fury", "protection", fabrica = "arms" },
	PALADIN = { "holy", "protection", "retribution", fabrica = "retribution" },
	HUNTER = { "beastmastery", "marksmanship", "survival", fabrica = "beastmastery" },
	ROGUE = { "assassination", "combat", "subtlety", fabrica = "combat" },
	PRIEST = { "discipline", "holy", "shadow", fabrica = "shadow" },
	SHAMAN = { "elemental", "enhancement", "restoration", fabrica = "enhancement" },
	MAGE = { "arcane", "fire", "frost", fabrica = "frost" },
	WARLOCK = { "affliction", "demonology", "destruction", fabrica = "affliction" },
	DRUID = { "balance", "feral", "restoration", fabrica = "feral" },
}

-- Rol de cada rama (cambia cómo pesa el nivel: un tanque o un sanador no
-- busca golpe como quien pega).
P.ROL = {
	protection = "tanque", holy = "sanador", discipline = "sanador", restoration = "sanador",
}

-- Bases compartidas: una rama copia la de su familia y cambia lo suyo.
local FUERZA_2M = { str = 1, ap = 0.5, agi = 0.6, sta = 0.4, crit = 11, hit = 9, dps = 7, armor = 0.02, hp5 = 1, health = 0.04 }
local AGILIDAD = { agi = 1, str = 0.55, ap = 0.5, crit = 10, hit = 11, dps = 4.5, sta = 0.3, armor = 0.01, hp5 = 0.8, health = 0.03 }
local TIRADOR = { agi = 1, rap = 0.4, ap = 0.4, crit = 9, hit = 9, rdps = 4, int = 0.3, sta = 0.35, dps = 0.3, str = 0.05, mp5 = 0.5, armor = 0.01, mana = 0.02, health = 0.03 }
local HECHIZOS = { sp = 1, int = 0.5, spi = 0.35, spellHit = 10, spellCrit = 8, sta = 0.3, mp5 = 0.7, mana = 0.03, health = 0.03 }
local SANAR = { heal = 1, sp = 1, int = 0.9, spi = 0.5, mp5 = 1.7, spellCrit = 6, sta = 0.3, mana = 0.05, health = 0.03, armor = 0.005 }
local ESCUDO = { sta = 1, armor = 0.06, defense = 1.2, dodge = 13, parry = 11, block = 8, blockValue = 0.5, str = 0.5, agi = 0.6, hit = 6, dps = 1.5, health = 0.1, hp5 = 1.2 }

local function con(base, cambios)
	local t = {}
	for k, v in pairs(base) do t[k] = v end
	for k, v in pairs(cambios or {}) do t[k] = v or nil end
	return t
end

P.BASE = {
	WARRIOR = {
		arms = con(FUERZA_2M),
		fury = con(FUERZA_2M, { agi = 0.65, sta = 0.35, crit = 12, hit = 11, dps = 5, armor = 0.015 }),
		protection = con(ESCUDO, { str = 0.6, agi = 0.7, dps = 2 }),
	},
	PALADIN = {
		holy = con(SANAR, { spi = 0.3, mp5 = 1.8, spellCrit = 7 }),
		protection = con(ESCUDO, { sp = 0.4, int = 0.3, dodge = 12, parry = 10, blockValue = 0.6 }),
		retribution = con(FUERZA_2M, { agi = 0.5, crit = 10, hit = 8, dps = 6.5, int = 0.3, sp = 0.25, mp5 = 0.4, armor = 0.015, hp5 = false }),
	},
	HUNTER = {
		beastmastery = con(TIRADOR),
		marksmanship = con(TIRADOR, { crit = 10, rdps = 4.5 }),
		survival = con(TIRADOR, { agi = 1.1, crit = 10, sta = 0.4 }),
	},
	ROGUE = {
		assassination = con(AGILIDAD, { crit = 12, dps = 3.5 }),
		combat = con(AGILIDAD),
		subtlety = con(AGILIDAD, { crit = 9, hit = 9, dps = 4, sta = 0.4 }),
	},
	PRIEST = {
		discipline = con(SANAR, { spi = 0.7, spellCrit = 5, sta = 0.35 }),
		holy = con(SANAR, { spi = 0.8, mp5 = 1.6 }),
		shadow = con(HECHIZOS, { int = 0.5, spi = 0.6, spellCrit = 6, sta = 0.45, mp5 = 0.8 }),
	},
	SHAMAN = {
		elemental = con(HECHIZOS, { int = 0.55, spi = 0.2, spellCrit = 9, mp5 = 0.9, sta = 0.35 }),
		enhancement = con(FUERZA_2M, { agi = 0.55, crit = 10, dps = 6.5, int = 0.25, sta = 0.35, mp5 = 0.3, armor = 0.01, hp5 = false }),
		restoration = con(SANAR, { spi = 0.25, mp5 = 1.9 }),
	},
	MAGE = {
		arcane = con(HECHIZOS, { int = 0.6, spi = 0.5 }),
		fire = con(HECHIZOS, { spellCrit = 9 }),
		frost = con(HECHIZOS, { sta = 0.4 }),
	},
	WARLOCK = {
		affliction = con(HECHIZOS, { sta = 0.5, int = 0.35, spi = 0.4, spellCrit = 4, mp5 = 0.5 }),
		demonology = con(HECHIZOS, { sta = 0.6, int = 0.35, spi = 0.35, spellCrit = 4, mp5 = 0.5 }),
		destruction = con(HECHIZOS, { sta = 0.4, int = 0.4, spi = 0.25, spellCrit = 9, mp5 = 0.5 }),
	},
	DRUID = {
		balance = con(HECHIZOS, { int = 0.55, spi = 0.35, spellHit = 9, mp5 = 0.9, sta = 0.35 }),
		-- En forma de gato o de oso el arma no pega: su DPS no vale nada.
		feral = { str = 1, agi = 1, ap = 0.5, crit = 10, hit = 9, sta = 0.5, armor = 0.03, dodge = 6, defense = 0.4, hp5 = 1, health = 0.05 },
		restoration = con(SANAR, { int = 0.8, spi = 0.7, mp5 = 1.6, spellCrit = 4 }),
	},
}

-- 1.7.7 (32): golpes instantáneos con el arma por segundo de cada rama (sin contar los blancos): cuánto pesa la
-- velocidad del arma de la mano principal (Puntaje.lua, porVelocidad). Cuentas de Alfa con lo que hace cada rama en el
-- clásico, a mano y cortas: armas, Golpe mortal cada 6 s y Torbellino cada 10 s (≈ 0,27; con la ira que alcanza, 0,25);
-- furia, Torbellino (0,1); reprensión, el Sello de mando, que pega con el arma (≈ 0,1); mejora, Golpe de tormenta cada
-- 20 s (0,05). Las demás ramas no pegan con la velocidad del arma.
P.GOLPES = { arms = 0.25, fury = 0.1, retribution = 0.1, enhancement = 0.05 }

-- El nivel cambia lo que importa: subiendo, el golpe casi siempre entra (los
-- monstruos son de tu nivel) y el aguante te salva de más peleas; en el 60,
-- contra jefes, el golpe y el crítico pesan entero.
local function porNivel(clave, nivel, rol)
	if nivel < 20 then
		if clave == "hit" or clave == "spellHit" then return 0.5 end
		if clave == "crit" or clave == "spellCrit" then return 0.8 end
		if clave == "sta" or clave == "hp5" then return rol == "tanque" and 1 or 1.25 end
		if clave == "mp5" then return 0.8 end
	elseif nivel < 40 then
		if clave == "hit" or clave == "spellHit" then return 0.75 end
		if clave == "sta" then return rol == "tanque" and 1 or 1.1 end
	end
	return 1
end

local cache = {}

-- -> tabla de pesos (no cambiarla) | nil si la clase o la rama no se conocen.
function P.De(clase, rama, nivel)
	local porClase = clase and P.BASE[clase]
	local base = porClase and rama and porClase[rama]
	if not base then return nil end
	nivel = tonumber(nivel) or 60
	local tramo = nivel < 20 and 1 or nivel < 40 and 2 or 3
	local k = clase .. ":" .. rama .. ":" .. tramo
	local hit = cache[k]
	if hit then return hit end
	local rol = P.ROL[rama]
	local t = {}
	for s, v in pairs(base) do t[s] = v * porNivel(s, nivel, rol) end
	t.golpes = P.GOLPES[rama]
	cache[k] = t
	return t
end

function P.Ramas(clase) return clase and P.RAMAS[clase] or nil end
