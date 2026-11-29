"""El orden de talentos de los builds de Alfa (1.5.0, oleada 3, F).

Uso:
  python -I tools/talentos.py              revisa los builds y reescribe la lista
                                           `talentos` de src/Alfa_Builds/Builds/<Clase>.lua
  python -I tools/talentos.py --revisar    revisa sin escribir: cada build es válido y los
                                           archivos están al día (lo usa tools/prueba.py)
  python -I tools/talentos.py --informe    el plan nivel por nivel de cada build

De dónde sale (docs/LEGAL.md, regla 3): el orden de cada build lo escribió Alfa
(abajo, BUILDS), pensando en subir solo: daño y economía de maná, ira o energía
primero, aguante después, y el talento grande de cada rama en cuanto su fila se abre.
Los hechizos de cada talento, sus rangos y la rama a la que pertenecen salen de
VMaNGOS (GPL-2.0 o posterior; `skill_line_ability` + `spell_template` del parche
1.12.1, en fuentes/vmangos/mundo.sqlite, `python -I tools/fuentes.py`). La fila de
cada talento y sus flechas (ARBOLES) son la forma del árbol del juego, escrita aquí a
mano y comprobada contra esos datos (cada talento existe en su rama con exactamente
los rangos que dice). Nada de las listas de Polestar ni de otro addon o sitio.

Sin fuentes/ (otra máquina) la revisión usa tools/talentos.json, que guarda los
hechizos resueltos la última vez que se generó.

Reglas que se revisan:
  - un punto por nivel desde el 10: el punto n se gasta al nivel 9 + n, 51 al 60;
  - la fila f de una rama pide 5·(f-1) puntos ya gastados en esa rama;
  - el talento de una flecha pide su previo con todos sus rangos;
  - ningún rango pasa del máximo, y los rangos suben sin saltos;
  - la rama del build es la que más puntos lleva y llega a su talento de la fila 7.

El archivo Lua: solo se cambian la cabecera, la lista `talentos` de cada build (por
su id), el bloque `posiciones` de la clase (spell -> rama, fila, columna aproximada y
rangos de cada talento que usa un build: Arbol.lua lo usa para encontrar en el árbol
de Forever un talento que cambió de hechizo y de nombre) y se quita
`fuente = "motor"`; lo demás (títulos, resúmenes, consejos,
estadísticas) se queda como está. Finales de línea CRLF. Determinista.
"""
import json
import pathlib
import sqlite3
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
BUILDS_DIR = RAIZ / "src" / "Alfa_Builds" / "Builds"
BASE = RAIZ / "fuentes" / "vmangos" / "mundo.sqlite"
CACHE = RAIZ / "tools" / "talentos.json"
PARCHE = 5875          # 1.12.1, el último parche de VMaNGOS
NIVEL_INICIAL = 10     # el primer punto de talento
PUNTOS = 51            # puntos al nivel 60

CABECERA = (
    "-- Orden de talentos de Alfa, armado con los datos de talentos de VMaNGOS/CMaNGOS:\r\n"
    "-- los hechizos, rangos y ramas salen de VMaNGOS (GPL-2.0 o posterior, ver\r\n"
    "-- CREDITOS.md) y el orden lo escribió Alfa para subir solo. Cada talento:\r\n"
    "-- { spellID, rango hasta el que se sube, nombre en inglés }. Los textos en\r\n"
    "-- español son de Alfa. Archivo generado: se rehace con\r\n"
    "-- `python -I tools/talentos.py` (no se edita a mano la lista de talentos).\r\n"
)

# ---------------------------------------------------------------------------
# La forma de cada árbol: rama -> (línea de habilidad de VMaNGOS, talentos).
# Cada talento: (fila, nombre en inglés, rangos, previo o None).
# ---------------------------------------------------------------------------

ARBOLES = {
    "MAGE": {
        "arcane": (237, [
            (1, "Arcane Subtlety", 2, None), (1, "Arcane Focus", 5, None), (1, "Improved Arcane Missiles", 5, None),
            (2, "Wand Specialization", 2, None), (2, "Magic Absorption", 5, None), (2, "Arcane Concentration", 5, None),
            (3, "Magic Attunement", 2, None), (3, "Improved Arcane Explosion", 3, None), (3, "Arcane Resilience", 1, None),
            (4, "Improved Mana Shield", 2, None), (4, "Improved Counterspell", 2, None), (4, "Arcane Meditation", 3, None),
            (5, "Presence of Mind", 1, None), (5, "Arcane Mind", 5, None),
            (6, "Arcane Instability", 3, "Presence of Mind"),
            (7, "Arcane Power", 1, "Arcane Instability"),
        ]),
        "fire": (8, [
            (1, "Improved Fireball", 5, None), (1, "Impact", 5, None),
            (2, "Ignite", 5, None), (2, "Flame Throwing", 2, None), (2, "Improved Fire Blast", 3, None),
            (3, "Incinerate", 2, None), (3, "Improved Flamestrike", 3, None), (3, "Pyroblast", 1, None), (3, "Burning Soul", 2, None),
            (4, "Improved Scorch", 3, None), (4, "Improved Fire Ward", 2, None), (4, "Master of Elements", 3, None),
            (5, "Critical Mass", 3, None), (5, "Blast Wave", 1, "Pyroblast"),
            (6, "Fire Power", 5, None),
            (7, "Combustion", 1, "Critical Mass"),
        ]),
        "frost": (6, [
            (1, "Frost Warding", 2, None), (1, "Improved Frostbolt", 5, None), (1, "Elemental Precision", 3, None),
            (2, "Ice Shards", 5, None), (2, "Frostbite", 3, None), (2, "Improved Frost Nova", 2, None), (2, "Permafrost", 3, None),
            (3, "Piercing Ice", 3, None), (3, "Cold Snap", 1, None), (3, "Improved Blizzard", 3, None),
            (4, "Arctic Reach", 2, None), (4, "Frost Channeling", 3, None), (4, "Shatter", 5, "Improved Frost Nova"),
            (5, "Ice Block", 1, None), (5, "Improved Cone of Cold", 3, None),
            (6, "Winter's Chill", 5, None),
            (7, "Ice Barrier", 1, "Ice Block"),
        ]),
    },
    "WARLOCK": {
        "affliction": (355, [
            (1, "Suppression", 5, None), (1, "Improved Corruption", 5, None),
            (2, "Improved Curse of Weakness", 3, None), (2, "Improved Drain Soul", 2, None),
            (2, "Improved Life Tap", 2, None), (2, "Improved Drain Life", 5, None),
            (3, "Improved Curse of Agony", 3, None), (3, "Fel Concentration", 5, None), (3, "Amplify Curse", 1, None),
            (4, "Grim Reach", 2, None), (4, "Nightfall", 2, None), (4, "Improved Drain Mana", 2, None),
            (5, "Siphon Life", 1, None), (5, "Curse of Exhaustion", 1, "Amplify Curse"),
            (5, "Improved Curse of Exhaustion", 4, "Curse of Exhaustion"),
            (6, "Shadow Mastery", 5, "Siphon Life"),
            (7, "Dark Pact", 1, None),
        ]),
        "demonology": (354, [
            (1, "Improved Healthstone", 2, None), (1, "Improved Imp", 3, None), (1, "Demonic Embrace", 5, None),
            (2, "Improved Health Funnel", 2, None), (2, "Improved Voidwalker", 3, None), (2, "Fel Intellect", 5, None),
            (3, "Improved Succubus", 3, None), (3, "Fel Domination", 1, None), (3, "Fel Stamina", 5, None),
            (4, "Master Summoner", 2, "Fel Domination"), (4, "Unholy Power", 5, None),
            (5, "Improved Enslave Demon", 5, None), (5, "Demonic Sacrifice", 1, None), (5, "Improved Firestone", 2, None),
            (6, "Master Demonologist", 5, "Unholy Power"),
            (7, "Soul Link", 1, "Demonic Sacrifice"), (7, "Improved Spellstone", 2, None),
        ]),
        "destruction": (593, [
            (1, "Improved Shadow Bolt", 5, None), (1, "Cataclysm", 5, None),
            (2, "Bane", 5, None), (2, "Aftermath", 5, None),
            (3, "Improved Firebolt", 2, None), (3, "Improved Lash of Pain", 2, None), (3, "Devastation", 5, None), (3, "Shadowburn", 1, None),
            (4, "Intensity", 2, None), (4, "Destructive Reach", 2, None), (4, "Improved Searing Pain", 5, None),
            (5, "Pyroclasm", 2, "Intensity"), (5, "Improved Immolate", 5, None), (5, "Ruin", 1, "Devastation"),
            (6, "Emberstorm", 5, None),
            (7, "Conflagrate", 1, "Improved Immolate"),
        ]),
    },
    "PRIEST": {
        "discipline": (613, [
            (1, "Unbreakable Will", 5, None), (1, "Wand Specialization", 5, None),
            (2, "Silent Resolve", 5, None), (2, "Improved Power Word: Fortitude", 2, None),
            (2, "Improved Power Word: Shield", 3, None), (2, "Martyrdom", 2, None),
            (3, "Inner Focus", 1, None), (3, "Meditation", 3, None),
            (4, "Improved Inner Fire", 3, None), (4, "Mental Agility", 5, None), (4, "Improved Mana Burn", 2, None),
            (5, "Mental Strength", 5, None), (5, "Divine Spirit", 1, "Inner Focus"),
            (6, "Force of Will", 5, None),
            (7, "Power Infusion", 1, "Divine Spirit"),
        ]),
        "holy": (56, [
            (1, "Healing Focus", 2, None), (1, "Improved Renew", 3, None), (1, "Holy Specialization", 5, None),
            (2, "Spell Warding", 5, None), (2, "Divine Fury", 5, None),
            (3, "Holy Nova", 1, None), (3, "Blessed Recovery", 3, None), (3, "Inspiration", 3, None),
            (4, "Holy Reach", 2, None), (4, "Improved Healing", 3, None), (4, "Searing Light", 2, None),
            (5, "Improved Prayer of Healing", 2, None), (5, "Spirit of Redemption", 1, None), (5, "Spiritual Guidance", 5, None),
            (6, "Spiritual Healing", 5, None),
            (7, "Lightwell", 1, "Spirit of Redemption"),
        ]),
        "shadow": (78, [
            (1, "Spirit Tap", 5, None), (1, "Blackout", 5, None),
            (2, "Shadow Affinity", 3, None), (2, "Improved Shadow Word: Pain", 2, None), (2, "Shadow Focus", 5, None),
            (3, "Improved Psychic Scream", 2, None), (3, "Improved Mind Blast", 5, None), (3, "Mind Flay", 1, None),
            (4, "Improved Fade", 2, None), (4, "Shadow Reach", 3, None), (4, "Shadow Weaving", 5, None),
            (5, "Silence", 1, None), (5, "Vampiric Embrace", 1, "Mind Flay"),
            (5, "Improved Vampiric Embrace", 2, "Vampiric Embrace"),
            (6, "Darkness", 5, None),
            (7, "Shadowform", 1, "Vampiric Embrace"),
        ]),
    },
    "ROGUE": {
        "assassination": (253, [
            (1, "Improved Eviscerate", 3, None), (1, "Remorseless Attacks", 2, None), (1, "Malice", 5, None),
            (2, "Ruthlessness", 3, None), (2, "Murder", 2, None), (2, "Improved Slice and Dice", 3, None),
            (3, "Relentless Strikes", 1, None), (3, "Improved Expose Armor", 2, None), (3, "Lethality", 5, "Malice"),
            (4, "Vile Poisons", 5, None), (4, "Improved Poisons", 5, None),
            (5, "Cold Blood", 1, None), (5, "Improved Kidney Shot", 3, None),
            (6, "Seal Fate", 5, "Cold Blood"),
            (7, "Vigor", 1, None),
        ]),
        "combat": (38, [
            (1, "Improved Gouge", 3, None), (1, "Improved Sinister Strike", 2, None), (1, "Lightning Reflexes", 5, None),
            (2, "Improved Backstab", 3, None), (2, "Deflection", 5, None), (2, "Precision", 5, None),
            (3, "Endurance", 2, None), (3, "Riposte", 1, "Deflection"), (3, "Improved Sprint", 2, None),
            (4, "Improved Kick", 2, None), (4, "Dagger Specialization", 5, None),
            (4, "Dual Wield Specialization", 5, "Precision"),
            (5, "Mace Specialization", 5, None), (5, "Blade Flurry", 1, None),
            (5, "Sword Specialization", 5, None), (5, "Fist Weapon Specialization", 5, None),
            (6, "Weapon Expertise", 2, "Blade Flurry"), (6, "Aggression", 3, None),
            (7, "Adrenaline Rush", 1, None),
        ]),
        "subtlety": (39, [
            (1, "Master of Deception", 5, None), (1, "Opportunity", 5, None),
            (2, "Sleight of Hand", 2, None), (2, "Elusiveness", 2, None), (2, "Camouflage", 5, None),
            (3, "Initiative", 3, None), (3, "Ghostly Strike", 1, None), (3, "Improved Ambush", 3, None),
            (4, "Setup", 3, None), (4, "Improved Sap", 3, None), (4, "Serrated Blades", 3, None),
            (5, "Heightened Senses", 2, None), (5, "Preparation", 1, None), (5, "Dirty Deeds", 2, None),
            (5, "Hemorrhage", 1, "Serrated Blades"),
            (6, "Deadliness", 5, None),
            (7, "Premeditation", 1, "Preparation"),
        ]),
    },
    "HUNTER": {
        "beastmastery": (50, [
            (1, "Improved Aspect of the Hawk", 5, None), (1, "Endurance Training", 5, None),
            (2, "Improved Eyes of the Beast", 2, None), (2, "Improved Aspect of the Monkey", 5, None),
            (2, "Thick Hide", 3, None), (2, "Improved Revive Pet", 2, None),
            (3, "Pathfinding", 2, None), (3, "Bestial Swiftness", 1, None), (3, "Unleashed Fury", 5, None),
            (4, "Improved Mend Pet", 2, None), (4, "Ferocity", 5, None),
            (5, "Spirit Bond", 2, None), (5, "Intimidation", 1, None), (5, "Bestial Discipline", 2, None),
            (6, "Frenzy", 5, "Ferocity"),
            (7, "Bestial Wrath", 1, "Intimidation"),
        ]),
        "marksmanship": (163, [
            (1, "Improved Concussive Shot", 5, None), (1, "Efficiency", 5, None),
            (2, "Improved Hunter's Mark", 5, None), (2, "Lethal Shots", 5, None),
            (3, "Aimed Shot", 1, None), (3, "Improved Arcane Shot", 5, None), (3, "Hawk Eye", 3, None),
            (4, "Improved Serpent Sting", 5, None), (4, "Mortal Shots", 5, "Lethal Shots"),
            (5, "Scatter Shot", 1, None), (5, "Barrage", 3, None), (5, "Improved Scorpid Sting", 3, None),
            (6, "Ranged Weapon Specialization", 5, None),
            (7, "Trueshot Aura", 1, None),
        ]),
        "survival": (51, [
            (1, "Monster Slaying", 3, None), (1, "Humanoid Slaying", 3, None), (1, "Deflection", 5, None),
            (2, "Entrapment", 5, None), (2, "Savage Strikes", 2, None), (2, "Improved Wing Clip", 5, None),
            (3, "Clever Traps", 2, None), (3, "Survivalist", 5, None), (3, "Deterrence", 1, None),
            (4, "Trap Mastery", 2, None), (4, "Surefooted", 3, None), (4, "Improved Feign Death", 2, None),
            (5, "Killer Instinct", 3, None), (5, "Counterattack", 1, "Deterrence"),
            (6, "Lightning Reflexes", 5, None),
            (7, "Wyvern Sting", 1, None),
        ]),
    },
    "DRUID": {
        "balance": (574, [
            (1, "Improved Wrath", 5, None), (1, "Nature's Grasp", 1, None),
            (1, "Improved Nature's Grasp", 4, "Nature's Grasp"),
            (2, "Improved Entangling Roots", 3, None), (2, "Improved Moonfire", 5, None),
            (2, "Natural Weapons", 5, None), (2, "Natural Shapeshifter", 3, None),
            (3, "Improved Thorns", 3, None), (3, "Omen of Clarity", 1, "Natural Weapons"), (3, "Nature's Reach", 2, None),
            (4, "Vengeance", 5, "Improved Moonfire"), (4, "Improved Starfire", 5, None),
            (5, "Nature's Grace", 1, None), (5, "Moonglow", 3, None),
            (6, "Moonfury", 5, None),
            (7, "Moonkin Form", 1, None),
        ]),
        "feral": (134, [
            (1, "Ferocity", 5, None), (1, "Feral Aggression", 5, None),
            (2, "Feral Instinct", 5, None), (2, "Brutal Impact", 2, None), (2, "Thick Hide", 5, None),
            (3, "Feline Swiftness", 2, None), (3, "Feral Charge", 1, None), (3, "Sharpened Claws", 3, None),
            (4, "Improved Shred", 2, None), (4, "Predatory Strikes", 3, None),
            (4, "Blood Frenzy", 2, "Sharpened Claws"), (4, "Primal Fury", 2, "Sharpened Claws"),
            (5, "Savage Fury", 2, None), (5, "Faerie Fire (Feral)", 1, None),
            (6, "Heart of the Wild", 5, None),
            (7, "Leader of the Pack", 1, None),
        ]),
        "restoration": (573, [
            (1, "Improved Mark of the Wild", 5, None), (1, "Furor", 5, None),
            (2, "Improved Healing Touch", 5, None), (2, "Nature's Focus", 5, None), (2, "Improved Enrage", 2, None),
            (3, "Reflection", 3, None), (3, "Insect Swarm", 1, None), (3, "Subtlety", 5, None),
            (4, "Tranquil Spirit", 5, None), (4, "Improved Rejuvenation", 3, None),
            (5, "Nature's Swiftness", 1, None), (5, "Gift of Nature", 5, None), (5, "Improved Tranquility", 2, None),
            (6, "Improved Regrowth", 5, None),
            (7, "Swiftmend", 1, None),
        ]),
    },
    "PALADIN": {
        "holy": (594, [
            (1, "Divine Strength", 5, None), (1, "Divine Intellect", 5, None),
            (2, "Spiritual Focus", 5, None), (2, "Improved Seal of Righteousness", 5, None),
            (3, "Healing Light", 3, None), (3, "Consecration", 1, None),
            (3, "Improved Lay on Hands", 2, None), (3, "Unyielding Faith", 2, None),
            (4, "Illumination", 5, None), (4, "Improved Blessing of Wisdom", 2, None),
            (5, "Divine Favor", 1, "Illumination"), (5, "Lasting Judgement", 3, None),
            (6, "Holy Power", 5, None),
            (7, "Holy Shock", 1, "Divine Favor"),
        ]),
        "protection": (267, [
            (1, "Improved Devotion Aura", 5, None), (1, "Redoubt", 5, None),
            (2, "Precision", 3, None), (2, "Guardian's Favor", 2, None), (2, "Toughness", 5, None),
            (3, "Blessing of Kings", 1, None), (3, "Improved Righteous Fury", 3, None),
            (3, "Shield Specialization", 3, "Redoubt"), (3, "Anticipation", 5, None),
            (4, "Improved Hammer of Justice", 3, None), (4, "Improved Concentration Aura", 3, None),
            (5, "Blessing of Sanctuary", 1, None), (5, "Reckoning", 5, None),
            (6, "One-Handed Weapon Specialization", 5, None),
            (7, "Holy Shield", 1, "Blessing of Sanctuary"),
        ]),
        "retribution": (184, [
            (1, "Improved Blessing of Might", 5, None), (1, "Benediction", 5, None),
            (2, "Improved Judgement", 2, None), (2, "Improved Seal of the Crusader", 3, None), (2, "Deflection", 5, None),
            (3, "Vindication", 3, None), (3, "Conviction", 5, None), (3, "Seal of Command", 1, None),
            (3, "Pursuit of Justice", 2, None),
            (4, "Eye for an Eye", 2, None), (4, "Improved Retribution Aura", 2, None),
            (5, "Two-Handed Weapon Specialization", 3, None), (5, "Sanctity Aura", 1, None),
            (6, "Vengeance", 5, "Conviction"),
            (7, "Repentance", 1, None),
        ]),
    },
    "SHAMAN": {
        "elemental": (375, [
            (1, "Convection", 5, None), (1, "Concussion", 5, None),
            (2, "Earth's Grasp", 2, None), (2, "Elemental Warding", 3, None), (2, "Call of Flame", 3, None),
            (3, "Elemental Focus", 1, None), (3, "Reverberation", 5, None), (3, "Call of Thunder", 5, None),
            (4, "Improved Fire Totems", 2, None), (4, "Eye of the Storm", 3, None), (4, "Elemental Devastation", 3, None),
            (5, "Storm Reach", 2, None), (5, "Elemental Fury", 1, None),
            (6, "Lightning Mastery", 5, None),
            (7, "Elemental Mastery", 1, None),
        ]),
        "enhancement": (373, [
            (1, "Ancestral Knowledge", 5, None), (1, "Shield Specialization", 5, None),
            (2, "Guardian Totems", 2, None), (2, "Thundering Strikes", 5, None),
            (2, "Improved Ghost Wolf", 2, None), (2, "Improved Lightning Shield", 3, None),
            (3, "Enhancing Totems", 2, None), (3, "Two-Handed Axes and Maces", 1, None), (3, "Anticipation", 5, None),
            (4, "Flurry", 5, "Thundering Strikes"), (4, "Toughness", 5, None),
            (5, "Improved Weapon Totems", 2, None), (5, "Elemental Weapons", 3, None), (5, "Parry", 1, None),
            (6, "Weapon Mastery", 5, None),
            (7, "Stormstrike", 1, None),
        ]),
        "restoration": (374, [
            (1, "Improved Healing Wave", 5, None), (1, "Tidal Focus", 5, None),
            (2, "Improved Reincarnation", 2, None), (2, "Ancestral Healing", 3, None), (2, "Totemic Focus", 5, None),
            (3, "Nature's Guidance", 3, None), (3, "Healing Focus", 5, None),
            (3, "Totemic Mastery", 1, None), (3, "Healing Grace", 3, None),
            (4, "Restorative Totems", 5, None), (4, "Tidal Mastery", 5, None),
            (5, "Healing Way", 3, None), (5, "Nature's Swiftness", 1, None),
            (6, "Purification", 5, None),
            (7, "Mana Tide Totem", 1, None),
        ]),
    },
}

# Donde la base no basta para contar rangos, con su razón. Cada caso se revisó a
# mano en la base; si la base cambia y el caso deja de hacer falta, la revisión lo dice.
#   "spell": el primer rango del talento (los demás hechizos con su nombre son efectos)
#   "rangos": lo que la base muestra, aunque el árbol tenga más (o menos) rangos
EXCEPCIONES = {
    ("DRUID", "Feline Swiftness"): {"spell": 17002, "rangos": 1,
        "razon": "sus dos rangos (17002, 24866) no llevan «Rank N» en la base"},
    ("WARLOCK", "Master Demonologist"): {"spell": 23785, "rangos": 1,
        "razon": "los rangos (23785, 23822-23825) no llevan «Rank N»; los otros hechizos con el nombre son sus efectos"},
    ("WARLOCK", "Emberstorm"): {"rangos": 2,
        "razon": "la base solo trae los rangos 1 y 2 (17954, 17955); el árbol tiene 5"},
    ("PRIEST", "Improved Prayer of Healing"): {"rangos": 3,
        "razon": "la base guarda los 3 rangos de un parche viejo; en el 1.12 son 2"},
}

# El archivo Lua de cada clase.
ARCHIVOS = {
    "DRUID": "Druid.lua", "HUNTER": "Hunter.lua", "MAGE": "Mage.lua", "PALADIN": "Paladin.lua",
    "PRIEST": "Priest.lua", "ROGUE": "Rogue.lua", "SHAMAN": "Shaman.lua", "WARLOCK": "Warlock.lua",
}

# ---------------------------------------------------------------------------
# Los builds de Alfa: id -> (clase, rama, [(talento, rango hasta el que se sube), ...]).
# Un punto por nivel desde el 10; la suma de saltos de rango es 51.
# ---------------------------------------------------------------------------

BUILDS = {
    # --- Mago ---------------------------------------------------------------
    # Arcano: maná que no se acaba (Concentración arcana, Meditación) y el
    # Poder arcano al 40; luego la Escarcha que frena y enfría.
    "arcane-solo-equilibrado": ("MAGE", "arcane", [
        ("Arcane Subtlety", 2), ("Arcane Focus", 3), ("Arcane Concentration", 5),
        ("Improved Arcane Explosion", 3), ("Wand Specialization", 2), ("Arcane Meditation", 3),
        ("Improved Arcane Missiles", 2), ("Presence of Mind", 1), ("Arcane Mind", 5),
        ("Arcane Instability", 3), ("Improved Arcane Missiles", 3), ("Arcane Power", 1),
        ("Improved Frostbolt", 5), ("Elemental Precision", 3), ("Improved Frost Nova", 2),
        ("Permafrost", 3), ("Piercing Ice", 3), ("Cold Snap", 1), ("Ice Shards", 3),
    ]),
    # Fuego: Bola de fuego más rápida, Ignición y Piroexplosión para abrir; el
    # maná vuelve con Maestro de elementos; Combustión al 40.
    "fire-solo-equilibrado": ("MAGE", "fire", [
        ("Improved Fireball", 5), ("Ignite", 5), ("Pyroblast", 1), ("Incinerate", 2),
        ("Flame Throwing", 2), ("Master of Elements", 3), ("Improved Fire Blast", 2),
        ("Blast Wave", 1), ("Critical Mass", 3), ("Improved Fire Blast", 3), ("Fire Power", 5),
        ("Combustion", 1), ("Improved Scorch", 3), ("Impact", 5), ("Burning Soul", 2),
        ("Improved Flamestrike", 3), ("Improved Fire Ward", 2),
        ("Elemental Precision", 3), ("Frost Warding", 2),
    ]),
    # Escarcha: Descarga de escarcha más rápida y crítica, Nova que deja
    # congelado (Hacerse añicos) y Barrera de hielo al 40; todo en la rama.
    "frost-solo-equilibrado": ("MAGE", "frost", [
        ("Improved Frostbolt", 5), ("Ice Shards", 5), ("Piercing Ice", 3), ("Improved Frost Nova", 2),
        ("Cold Snap", 1), ("Shatter", 5), ("Ice Block", 1), ("Frost Channeling", 3),
        ("Permafrost", 3), ("Arctic Reach", 2), ("Ice Barrier", 1), ("Improved Blizzard", 3),
        ("Elemental Precision", 3), ("Improved Cone of Cold", 3), ("Frostbite", 3),
        ("Winter's Chill", 5), ("Frost Warding", 2), ("Arcane Subtlety", 1),
    ]),
    # --- Brujo --------------------------------------------------------------
    # Aflicción: Corrupción instantánea, maná de Transfusión de vida y Drenar
    # alma, Ocaso para Descargas gratis; Pacto oscuro al 40; luego aguante.
    "affliction-solo-equilibrado": ("WARLOCK", "affliction", [
        ("Improved Corruption", 5), ("Improved Life Tap", 2), ("Improved Drain Soul", 2),
        ("Improved Drain Life", 1), ("Improved Curse of Agony", 3), ("Amplify Curse", 1),
        ("Fel Concentration", 1), ("Nightfall", 2), ("Grim Reach", 2), ("Fel Concentration", 2),
        ("Siphon Life", 1), ("Improved Drain Life", 5), ("Shadow Mastery", 5), ("Dark Pact", 1),
        ("Demonic Embrace", 5), ("Improved Voidwalker", 3), ("Improved Health Funnel", 2),
        ("Fel Stamina", 5), ("Unholy Power", 5),
    ]),
    # Demonología: más aguante para ti y para tu demonio, Sacrificio y Vínculo
    # de alma al 40; la Corrupción de Aflicción para matar mientras aguantas.
    "demonology-solo-equilibrado": ("WARLOCK", "demonology", [
        ("Demonic Embrace", 5), ("Improved Voidwalker", 3), ("Improved Health Funnel", 2),
        ("Fel Domination", 1), ("Fel Stamina", 5), ("Unholy Power", 5), ("Demonic Sacrifice", 1),
        ("Master Summoner", 2), ("Improved Healthstone", 1), ("Master Demonologist", 5),
        ("Soul Link", 1), ("Improved Corruption", 5), ("Improved Life Tap", 2),
        ("Improved Drain Soul", 2), ("Improved Drain Life", 1), ("Improved Curse of Agony", 3),
        ("Fel Intellect", 5), ("Improved Healthstone", 2), ("Amplify Curse", 1),
    ]),
    # Destrucción: Descarga de las Sombras más rápida (Perdición) y que pega
    # crítico (Devastación, Ruina), menos coste (Cataclismo); Conflagrar al 41.
    "destruction-solo-equilibrado": ("WARLOCK", "destruction", [
        ("Improved Shadow Bolt", 5), ("Bane", 5), ("Devastation", 5), ("Shadowburn", 1),
        ("Intensity", 2), ("Destructive Reach", 2), ("Ruin", 1), ("Cataclysm", 5),
        ("Improved Immolate", 5), ("Conflagrate", 1), ("Emberstorm", 5),
        ("Demonic Embrace", 5), ("Improved Imp", 3), ("Fel Intellect", 5), ("Improved Health Funnel", 1),
    ]),
    # --- Sacerdote ----------------------------------------------------------
    # Disciplina: varita y Escudo mejor primero, maná con Meditación y Agilidad
    # mental, Infusión de poder al 40; luego la Sombra para pegar.
    "discipline-solo-equilibrado": ("PRIEST", "discipline", [
        ("Wand Specialization", 5), ("Improved Power Word: Shield", 3), ("Martyrdom", 2),
        ("Inner Focus", 1), ("Meditation", 3), ("Improved Power Word: Fortitude", 1),
        ("Mental Agility", 5), ("Divine Spirit", 1), ("Mental Strength", 5), ("Force of Will", 4),
        ("Power Infusion", 1), ("Force of Will", 5), ("Spirit Tap", 5),
        ("Improved Shadow Word: Pain", 2), ("Shadow Focus", 3), ("Mind Flay", 1),
        ("Improved Mind Blast", 4), ("Shadow Focus", 5), ("Improved Mind Blast", 5),
        ("Improved Power Word: Fortitude", 2),
    ]),
    # Sagrado: Castigo más rápido y crítico (Furia divina, Especialización),
    # Nova sagrada y Luz abrasadora para pegar; Pozo de luz al 40; luego maná.
    "holy-solo-equilibrado": ("PRIEST", "holy", [
        ("Holy Specialization", 5), ("Divine Fury", 5), ("Holy Nova", 1), ("Inspiration", 3),
        ("Healing Focus", 1), ("Searing Light", 2), ("Holy Reach", 2), ("Improved Renew", 1),
        ("Spirit of Redemption", 1), ("Spiritual Guidance", 5), ("Spiritual Healing", 4),
        ("Lightwell", 1), ("Spiritual Healing", 5), ("Wand Specialization", 5),
        ("Improved Power Word: Shield", 3), ("Martyrdom", 2), ("Inner Focus", 1),
        ("Meditation", 3), ("Improved Power Word: Fortitude", 1), ("Mental Agility", 4),
    ]),
    # Sombra: Toque espiritual para no descansar, Tortura mental y Abrazo
    # vampírico para curarte pegando; Forma de las Sombras al 40.
    "shadow-solo-equilibrado": ("PRIEST", "shadow", [
        ("Spirit Tap", 5), ("Improved Shadow Word: Pain", 2), ("Shadow Focus", 3), ("Mind Flay", 1),
        ("Shadow Focus", 5), ("Improved Mind Blast", 2), ("Shadow Weaving", 5), ("Vampiric Embrace", 1),
        ("Improved Mind Blast", 5), ("Shadow Reach", 1), ("Darkness", 5), ("Shadowform", 1),
        ("Improved Vampiric Embrace", 2), ("Shadow Reach", 3), ("Wand Specialization", 5),
        ("Improved Power Word: Shield", 3), ("Improved Power Word: Fortitude", 2), ("Inner Focus", 1),
        ("Meditation", 3), ("Martyrdom", 2),
    ]),
    # --- Pícaro -------------------------------------------------------------
    # Asesinato: críticos (Malicia, Letalidad) que dan puntos (Sello del
    # destino) y más energía (Vigor) al 40; luego Combate para aguantar.
    "assassination-solo-equilibrado": ("ROGUE", "assassination", [
        ("Malice", 5), ("Ruthlessness", 3), ("Murder", 2), ("Relentless Strikes", 1),
        ("Lethality", 5), ("Improved Poisons", 5), ("Cold Blood", 1), ("Improved Slice and Dice", 3),
        ("Seal Fate", 5), ("Vigor", 1), ("Improved Eviscerate", 3), ("Remorseless Attacks", 2),
        ("Improved Sinister Strike", 2), ("Lightning Reflexes", 3), ("Precision", 5), ("Deflection", 5),
    ]),
    # Combate: Golpe siniestro barato, Precisión, dos armas y Aluvión de
    # acero; Subidón de adrenalina al 40; luego Asesinato para los críticos.
    "combat-solo-equilibrado": ("ROGUE", "combat", [
        ("Improved Sinister Strike", 2), ("Lightning Reflexes", 3), ("Precision", 5), ("Deflection", 5),
        ("Dual Wield Specialization", 5), ("Blade Flurry", 1), ("Sword Specialization", 5),
        ("Weapon Expertise", 2), ("Lightning Reflexes", 5), ("Adrenaline Rush", 1), ("Aggression", 3),
        ("Riposte", 1), ("Endurance", 2), ("Malice", 5), ("Murder", 2), ("Improved Slice and Dice", 3),
        ("Relentless Strikes", 1), ("Lethality", 3),
    ]),
    # Sutileza: Hemorragia con críticos que pegan más (Mortandad) y
    # Premeditación al 40; luego Asesinato (Malicia, Letalidad).
    "subtlety-solo-equilibrado": ("ROGUE", "subtlety", [
        ("Opportunity", 5), ("Sleight of Hand", 2), ("Camouflage", 3), ("Ghostly Strike", 1),
        ("Initiative", 3), ("Elusiveness", 1), ("Serrated Blades", 3), ("Setup", 3), ("Hemorrhage", 1),
        ("Preparation", 1), ("Dirty Deeds", 2), ("Deadliness", 5), ("Premeditation", 1),
        ("Elusiveness", 2), ("Camouflage", 5), ("Heightened Senses", 1), ("Malice", 5), ("Murder", 2), ("Ruthlessness", 3),
        ("Relentless Strikes", 1), ("Lethality", 5),
    ]),
    # --- Cazador ------------------------------------------------------------
    # Bestias: tu mascota pega más (Furia desatada, Ferocidad, Frenesí) y
    # Cólera de las bestias al 40; luego Puntería para los disparos.
    "beastmastery-solo-equilibrado": ("HUNTER", "beastmastery", [
        ("Improved Aspect of the Hawk", 5), ("Thick Hide", 3), ("Improved Aspect of the Monkey", 2),
        ("Unleashed Fury", 5), ("Ferocity", 5), ("Intimidation", 1), ("Bestial Discipline", 2),
        ("Spirit Bond", 2), ("Frenzy", 5), ("Bestial Wrath", 1), ("Bestial Swiftness", 1),
        ("Endurance Training", 5), ("Improved Mend Pet", 2), ("Efficiency", 5), ("Lethal Shots", 5),
        ("Aimed Shot", 1), ("Hawk Eye", 1),
    ]),
    # Puntería: disparos más baratos (Eficiencia) y críticos que pegan más
    # (Disparos mortales); Aura de disparo certero al 40; luego la mascota.
    "marksmanship-solo-equilibrado": ("HUNTER", "marksmanship", [
        ("Efficiency", 5), ("Lethal Shots", 5), ("Aimed Shot", 1), ("Hawk Eye", 3),
        ("Improved Arcane Shot", 1), ("Mortal Shots", 5), ("Scatter Shot", 1), ("Barrage", 3),
        ("Improved Arcane Shot", 2), ("Ranged Weapon Specialization", 5), ("Trueshot Aura", 1),
        ("Improved Arcane Shot", 5), ("Improved Aspect of the Hawk", 5), ("Endurance Training", 5),
        ("Unleashed Fury", 5), ("Thick Hide", 2),
    ]),
    # Supervivencia: más daño (Matanza), más vida (Superviviente), Picadura de
    # dracoleón al 40; luego la mascota y el Aspecto del halcón.
    "survival-solo-equilibrado": ("HUNTER", "survival", [
        ("Monster Slaying", 3), ("Humanoid Slaying", 2), ("Savage Strikes", 2), ("Improved Wing Clip", 3),
        ("Survivalist", 5), ("Deterrence", 1), ("Surefooted", 3), ("Humanoid Slaying", 3),
        ("Killer Instinct", 3), ("Counterattack", 1), ("Trap Mastery", 1), ("Lightning Reflexes", 5),
        ("Wyvern Sting", 1), ("Deflection", 5), ("Improved Aspect of the Hawk", 5),
        ("Endurance Training", 5), ("Unleashed Fury", 5),
    ]),
    # --- Druida -------------------------------------------------------------
    # Equilibrio: Cólera más rápida, Fuego lunar que pega crítico y Venganza;
    # Forma de lechúcico lunar al 40; luego Furor y Marca de lo Salvaje.
    "balance-solo-equilibrado": ("DRUID", "balance", [
        ("Improved Wrath", 5), ("Improved Moonfire", 5), ("Nature's Reach", 2),
        ("Improved Entangling Roots", 3), ("Vengeance", 5), ("Nature's Grace", 1), ("Moonglow", 3),
        ("Improved Starfire", 1), ("Moonfury", 5), ("Moonkin Form", 1), ("Improved Starfire", 5),
        ("Nature's Grasp", 1), ("Natural Weapons", 5), ("Omen of Clarity", 1), ("Furor", 5),
        ("Improved Mark of the Wild", 4),
    ]),
    # Feral: Furor primero (energía al cambiar de forma), garras que pegan
    # crítico y más daño felino; Líder de la manada al 45.
    "feral-solo-equilibrado": ("DRUID", "feral", [
        ("Furor", 5), ("Ferocity", 5), ("Thick Hide", 5), ("Sharpened Claws", 3),
        ("Feline Swiftness", 2), ("Predatory Strikes", 3), ("Blood Frenzy", 2),
        ("Faerie Fire (Feral)", 1), ("Savage Fury", 2), ("Primal Fury", 2), ("Heart of the Wild", 5),
        ("Leader of the Pack", 1), ("Improved Shred", 2), ("Feral Charge", 1), ("Feral Instinct", 5),
        ("Feral Aggression", 5), ("Brutal Impact", 2),
    ]),
    # Restauración: Furor, Enjambre de insectos para pegar, curas baratas;
    # Alivio presto al 40; luego Equilibrio para matar más rápido.
    "restoration-solo-equilibrado": ("DRUID", "restoration", [
        ("Furor", 5), ("Improved Healing Touch", 5), ("Insect Swarm", 1), ("Reflection", 3),
        ("Nature's Focus", 1), ("Improved Rejuvenation", 3), ("Tranquil Spirit", 2),
        ("Nature's Swiftness", 1), ("Gift of Nature", 5), ("Improved Regrowth", 4), ("Swiftmend", 1),
        ("Improved Regrowth", 5), ("Improved Wrath", 5), ("Improved Moonfire", 5),
        ("Nature's Reach", 2), ("Improved Entangling Roots", 3), ("Vengeance", 4),
    ]),
    # --- Paladín ------------------------------------------------------------
    # Sagrado: Fuerza divina y Sello de rectitud mejor para pegar,
    # Consagración; Choque sagrado al 40; luego aguante de Protección.
    "holy-solo-equilibrado@PALADIN": ("PALADIN", "holy", [
        ("Divine Strength", 5), ("Improved Seal of Righteousness", 5), ("Consecration", 1),
        ("Divine Intellect", 5), ("Illumination", 5), ("Divine Favor", 1), ("Lasting Judgement", 3),
        ("Holy Power", 5), ("Holy Shock", 1), ("Spiritual Focus", 5), ("Healing Light", 3),
        ("Improved Blessing of Wisdom", 2), ("Improved Devotion Aura", 5), ("Toughness", 5),
    ]),
    # Protección: armadura y bloqueo (Devoción, Reducto), Santuario y Escudo
    # sagrado al 40; luego Fuerza divina para pegar.
    "protection-solo-equilibrado": ("PALADIN", "protection", [
        ("Improved Devotion Aura", 5), ("Toughness", 5), ("Redoubt", 5), ("Shield Specialization", 3),
        ("Blessing of Kings", 1), ("Precision", 3), ("Blessing of Sanctuary", 1), ("Reckoning", 5),
        ("Guardian's Favor", 2), ("Holy Shield", 1), ("One-Handed Weapon Specialization", 5),
        ("Improved Righteous Fury", 3), ("Anticipation", 5), ("Divine Strength", 5), ("Divine Intellect", 2),
    ]),
    # Reprensión: maná (Bendición), Sello de orden y críticos (Convicción,
    # Venganza); Arrepentimiento al 40; luego Fuerza e Intelecto divinos.
    "retribution-solo-equilibrado": ("PALADIN", "retribution", [
        ("Benediction", 5), ("Improved Judgement", 2), ("Deflection", 3), ("Seal of Command", 1),
        ("Conviction", 5), ("Vindication", 3), ("Deflection", 4), ("Two-Handed Weapon Specialization", 3),
        ("Sanctity Aura", 1), ("Deflection", 5), ("Vengeance", 5), ("Repentance", 1),
        ("Improved Seal of the Crusader", 3), ("Pursuit of Justice", 2), ("Improved Blessing of Might", 5),
        ("Divine Strength", 5), ("Divine Intellect", 5),
    ]),
    # --- Chamán -------------------------------------------------------------
    # Elemental: hechizos baratos (Convección) que pegan más (Concusión) y
    # críticos de Rayo; Maestría elemental al 40; luego Mejora.
    "elemental-solo-equilibrado": ("SHAMAN", "elemental", [
        ("Concussion", 5), ("Convection", 5), ("Call of Thunder", 5), ("Elemental Devastation", 3),
        ("Elemental Focus", 1), ("Call of Flame", 1), ("Elemental Fury", 1), ("Storm Reach", 2),
        ("Call of Flame", 3), ("Lightning Mastery", 5), ("Elemental Mastery", 1), ("Reverberation", 5),
        ("Elemental Warding", 3), ("Eye of the Storm", 3), ("Ancestral Knowledge", 5),
        ("Improved Ghost Wolf", 2), ("Improved Lightning Shield", 2),
    ]),
    # Mejora: más maná, críticos que dan Ráfaga y un arma grande; Ataque de
    # tormenta al 40; luego Elemental para los choques.
    "enhancement-solo-equilibrado": ("SHAMAN", "enhancement", [
        ("Ancestral Knowledge", 5), ("Thundering Strikes", 5), ("Two-Handed Axes and Maces", 1),
        ("Improved Ghost Wolf", 2), ("Enhancing Totems", 2), ("Flurry", 5), ("Elemental Weapons", 3),
        ("Improved Lightning Shield", 2), ("Weapon Mastery", 5), ("Stormstrike", 1), ("Parry", 1),
        ("Toughness", 5), ("Improved Weapon Totems", 2), ("Concussion", 5), ("Convection", 5),
        ("Call of Flame", 2),
    ]),
    # Restauración: curas más baratas y críticas, Presteza de la naturaleza;
    # Tótem de marea de maná al 40; luego Mejora con escudo.
    "restoration-solo-equilibrado@SHAMAN": ("SHAMAN", "restoration", [
        ("Tidal Focus", 5), ("Totemic Focus", 5), ("Nature's Guidance", 3), ("Ancestral Healing", 2),
        ("Tidal Mastery", 5), ("Nature's Swiftness", 1), ("Healing Way", 3), ("Totemic Mastery", 1),
        ("Purification", 5), ("Mana Tide Totem", 1), ("Improved Healing Wave", 5),
        ("Ancestral Knowledge", 5), ("Shield Specialization", 5), ("Improved Lightning Shield", 3),
        ("Improved Ghost Wolf", 2),
    ]),
}


def id_de_build(clave):
    """'holy-solo-equilibrado@PALADIN' -> 'holy-solo-equilibrado' (el id del Lua)."""
    return clave.split("@", 1)[0]


# ---------------------------------------------------------------------------
# Datos de VMaNGOS
# ---------------------------------------------------------------------------

def resolver_base():
    """-> {clase: {nombre: {"spell": id, "rangos": n}}} desde la base, o None si no está."""
    if not BASE.exists():
        return None
    con = sqlite3.connect(f"file:{BASE}?mode=ro", uri=True)
    sal = {}
    for clase, ramas in ARBOLES.items():
        sal[clase] = {}
        for rama, (linea, talentos) in ramas.items():
            filas = con.execute(
                """select distinct s.entry, s.name, s.nameSubtext, s.attributes & 64 from skill_line_ability a
                   join spell_template s on s.entry = a.spell_id
                   where a.skill_id = ? and a.build = ?
                     and s.build = (select max(build) from spell_template t where t.entry = s.entry)""",
                (linea, PARCHE)).fetchall()
            for _, nombre, _, _ in talentos:
                propias = sorted((e, sub or "", bool(pas)) for e, n, sub, pas in filas if n == nombre)
                # Un rango con dos hechizos (el talento y su efecto, como Vindication 9452 y
                # 67): el talento es el pasivo (atributo 0x40).
                rangos = {}
                for e, sub, pasivo in propias:
                    if sub.startswith("Rank "):
                        try:
                            k = int(sub[5:])
                        except ValueError:
                            continue
                        if k not in rangos or (pasivo and not rangos[k][1]):
                            rangos[k] = (e, pasivo)
                rangos = {k: v[0] for k, v in rangos.items()}
                if rangos:
                    sal[clase][nombre] = {"spell": rangos[min(rangos)], "rangos": len(rangos),
                                          "primero": min(rangos), "rama": rama}
                elif propias:
                    sal[clase][nombre] = {"spell": propias[0][0], "rangos": 1, "primero": 1, "rama": rama}
                ex = EXCEPCIONES.get((clase, nombre))
                if ex and "spell" in ex and nombre in sal[clase]:
                    if any(e == ex["spell"] for e, _, _ in propias):
                        sal[clase][nombre]["spell"] = ex["spell"]
                    else:
                        sal[clase][nombre]["spell_falta"] = ex["spell"]
    con.close()
    return sal


def cargar_datos():
    """-> (datos, de_donde) con los hechizos resueltos: la base si está, si no talentos.json."""
    d = resolver_base()
    if d is not None:
        return d, "base"
    if CACHE.exists():
        return json.loads(CACHE.read_text(encoding="utf-8")), "cache"
    return None, None


# ---------------------------------------------------------------------------
# Revisión
# ---------------------------------------------------------------------------

def revisar_arboles(datos):
    """Cada talento de ARBOLES existe en su rama con los rangos que dice."""
    problemas = []
    for clase, ramas in sorted(ARBOLES.items()):
        vistos = {}
        for rama, (_, talentos) in ramas.items():
            nombres = {t[1] for t in talentos}
            for fila, nombre, maximo, previo in talentos:
                if nombre in vistos:
                    problemas.append(f"{clase}: «{nombre}» está en {vistos[nombre]} y en {rama}")
                vistos[nombre] = rama
                if not 1 <= fila <= 7:
                    problemas.append(f"{clase}/{rama}: «{nombre}» en la fila {fila}")
                if previo is not None:
                    pt = next((t for t in talentos if t[1] == previo), None)
                    if pt is None:
                        problemas.append(f"{clase}/{rama}: el previo de «{nombre}» («{previo}») no está en la rama")
                    elif pt[0] > fila:
                        problemas.append(f"{clase}/{rama}: el previo de «{nombre}» está en una fila de abajo")
                d = datos.get(clase, {}).get(nombre) if datos else None
                if datos is None:
                    continue
                if d is None:
                    problemas.append(f"{clase}/{rama}: «{nombre}» no está en la rama del juego (VMaNGOS)")
                    continue
                if d.get("rama") != rama:
                    problemas.append(f"{clase}/{rama}: «{nombre}» es de la rama {d.get('rama')}")
                if d.get("spell_falta"):
                    problemas.append(f"{clase}/{rama}: «{nombre}»: el hechizo {d['spell_falta']} de EXCEPCIONES no está en la rama")
                ex = EXCEPCIONES.get((clase, nombre))
                if d.get("primero", 1) != 1:
                    problemas.append(f"{clase}/{rama}: «{nombre}» no tiene rango 1 en el juego")
                elif ex is not None:
                    if d["rangos"] != ex["rangos"]:
                        problemas.append(f"{clase}/{rama}: «{nombre}» ya tiene {d['rangos']} rangos en la base; "
                                         f"revisa EXCEPCIONES ({ex['razon']})")
                elif maximo > 1 and d["rangos"] != maximo:
                    problemas.append(f"{clase}/{rama}: «{nombre}» tiene {d['rangos']} rangos en el juego, no {maximo}")
            del nombres
    return problemas


def jugar(clave):
    """Juega el build punto por punto. -> (picks, problemas). picks: [(nivel, nombre, rango, rama)]."""
    clase, rama_build, plan = BUILDS[clave]
    ramas = ARBOLES[clase]
    donde = {}
    for rama, (_, talentos) in ramas.items():
        for t in talentos:
            donde[t[1]] = (rama, t)
    problemas, picks = [], []
    rangos = {}
    gastado = {r: 0 for r in ramas}
    for nombre, hasta in plan:
        if nombre not in donde:
            problemas.append(f"{clave}: «{nombre}» no es un talento de {clase}")
            continue
        rama, (fila, _, maximo, previo) = donde[nombre]
        actual = rangos.get(nombre, 0)
        if hasta <= actual:
            problemas.append(f"{clave}: «{nombre}» {hasta} no sube (ya va en {actual})")
            continue
        if hasta > maximo:
            problemas.append(f"{clave}: «{nombre}» {hasta} pasa del máximo ({maximo})")
        for r in range(actual + 1, hasta + 1):
            nivel = NIVEL_INICIAL + len(picks)
            if gastado[rama] < 5 * (fila - 1):
                problemas.append(f"{clave}: «{nombre}» al nivel {nivel}: la fila {fila} pide "
                                 f"{5 * (fila - 1)} puntos en {rama} y hay {gastado[rama]}")
            if previo is not None:
                pmax = next(t[2] for t in ramas[rama][1] if t[1] == previo)
                if rangos.get(previo, 0) < pmax:
                    problemas.append(f"{clave}: «{nombre}» al nivel {nivel} sin «{previo}» completo")
            picks.append((nivel, nombre, r, rama))
            gastado[rama] += 1
            rangos[nombre] = r
    if len(picks) != PUNTOS:
        problemas.append(f"{clave}: {len(picks)} puntos, no {PUNTOS} (el último al nivel {NIVEL_INICIAL + len(picks) - 1})")
    if gastado and max(gastado, key=lambda r: (gastado[r], r == rama_build)) != rama_build:
        problemas.append(f"{clave}: la rama con más puntos no es {rama_build}: {gastado}")
    fila7 = [t[1] for t in ramas[rama_build][1] if t[0] == 7]
    if not any(rangos.get(n) for n in fila7):
        problemas.append(f"{clave}: no llega a la fila 7 de {rama_build}")
    return picks, problemas


def revisar_builds():
    problemas = []
    for clave in BUILDS:
        problemas += jugar(clave)[1]
    return problemas


# ---------------------------------------------------------------------------
# El archivo Lua
# ---------------------------------------------------------------------------

def lineas_talentos(clave, datos):
    """Las líneas Lua de la lista `talentos` (con su sangría)."""
    clase, _, plan = BUILDS[clave]
    vistos, sal = set(), []
    for nombre, hasta in plan:
        spell = datos[clase][nombre]["spell"]
        if nombre in vistos:
            sal.append(f"\t\t\t\t{{ {spell}, {hasta} }},")
        else:
            vistos.add(nombre)
            sal.append(f"\t\t\t\t{{ {spell}, {hasta}, \"{nombre}\" }},")
    return sal


MARCA_POSICIONES = "\t-- Dónde está cada talento de los builds en el árbol clásico"


def posicion(clase, nombre):
    """-> (rama, fila, columna, rangos) de un talento. La columna es su lugar en la fila
    según ARBOLES (de izquierda a derecha, aproximada): Arbol.lua solo la usa para
    desempatar dos huecos iguales de la misma fila."""
    for rama, (_, talentos) in ARBOLES[clase].items():
        cuenta = {}
        for fila, n, maximo, _ in talentos:
            cuenta[fila] = cuenta.get(fila, 0) + 1
            if n == nombre:
                return rama, fila, cuenta[fila], maximo
    raise KeyError(f"{clase}: «{nombre}» no está en ARBOLES")


def lineas_posiciones(clase, datos):
    """El bloque `posiciones` de la clase: spell -> { rama, fila, columna, rangos }, de cada
    talento que usa algún build (por si Forever le cambió el hechizo y el nombre)."""
    usados = {}
    for clave, (c, _, plan) in BUILDS.items():
        if c == clase:
            for nombre, _ in plan:
                usados[datos[clase][nombre]["spell"]] = posicion(clase, nombre)
    sal = [MARCA_POSICIONES,
           "\t-- (rama, fila, columna aproximada, rangos). Si Forever le cambió el hechizo y el",
           "\t-- nombre, Arbol.lua lo busca ahí. Lo escribe tools/talentos.py.",
           "\tposiciones = {"]
    for spell in sorted(usados):
        rama, fila, col, maximo = usados[spell]
        sal.append(f"\t\t[{spell}] = {{ \"{rama}\", {fila}, {col}, {maximo} }},")
    sal.append("\t},")
    return sal


def rehacer(texto, clase, datos):
    """-> el texto nuevo del archivo de la clase (CRLF), o lanza ValueError."""
    lineas = texto.replace("\r\n", "\n").split("\n")
    # Cabecera: desde la línea 3 (tras el título y la línea vacía de comentario)
    # hasta la línea anterior a la primera que no es comentario.
    if not lineas[0].startswith("-- Alfa - Builds"):
        raise ValueError(f"{clase}: la primera línea no es el título de Alfa")
    fin = 1
    while fin < len(lineas) and lineas[fin].startswith("--"):
        fin += 1
    cab = CABECERA.replace("\r\n", "\n").rstrip("\n").split("\n")
    lineas = [lineas[0], "--"] + cab + lineas[fin:]
    # Fuera `fuente = "motor"` (no lo lee nadie: decía que el orden venía del motor).
    lineas = [l for l in lineas if l.strip() != 'fuente = "motor",']
    # Las posiciones de los talentos, justo antes de `builds = {` (se rehacen enteras).
    if MARCA_POSICIONES in lineas:
        a = lineas.index(MARCA_POSICIONES)
        b = next(n for n in range(a, len(lineas)) if lineas[n] == "\t},")
        del lineas[a:b + 1]
    i = next((n for n, l in enumerate(lineas) if l == "\tbuilds = {"), None)
    if i is None:
        raise ValueError(f"{clase}: no está `builds = {{`")
    lineas = lineas[:i] + lineas_posiciones(clase, datos) + lineas[i:]
    # La lista de talentos de cada build, por su id.
    claves = [k for k, v in BUILDS.items() if v[0] == clase]
    for clave in claves:
        bid = id_de_build(clave)
        i = next((n for n, l in enumerate(lineas) if f'id = "{bid}"' in l), None)
        if i is None:
            raise ValueError(f"{clase}: no está el build {bid}")
        j = next((n for n in range(i, len(lineas)) if lineas[n].strip() == "talentos = {"), None)
        if j is None:
            raise ValueError(f"{clase}: el build {bid} no tiene `talentos = {{`")
        sangria = lineas[j][:len(lineas[j]) - len(lineas[j].lstrip())]
        k = next((n for n in range(j + 1, len(lineas)) if lineas[n] == sangria + "},"), None)
        if k is None:
            raise ValueError(f"{clase}: la lista de talentos de {bid} no cierra")
        lineas = lineas[:j + 1] + lineas_talentos(clave, datos) + lineas[k:]
    return "\r\n".join(lineas)


def generar(datos, escribir):
    """-> lista de archivos que no están al día (y los escribe si `escribir`)."""
    atrasados = []
    for clase, archivo in sorted(ARCHIVOS.items()):
        ruta = BUILDS_DIR / archivo
        viejo = ruta.read_bytes().decode("utf-8")
        nuevo = rehacer(viejo, clase, datos)
        if nuevo != viejo:
            atrasados.append(archivo)
            if escribir:
                ruta.write_bytes(nuevo.encode("utf-8"))
    return atrasados


def guardar_cache(datos):
    usados = {}
    for clase, ramas in sorted(ARBOLES.items()):
        usados[clase] = {}
        for rama, (_, talentos) in ramas.items():
            for t in talentos:
                if t[1] in datos.get(clase, {}):
                    usados[clase][t[1]] = datos[clase][t[1]]
    texto = json.dumps(usados, ensure_ascii=False, indent=1, sort_keys=True) + "\n"
    if not CACHE.exists() or CACHE.read_bytes().decode("utf-8").replace("\r\n", "\n") != texto:
        CACHE.write_bytes(texto.encode("utf-8"))


def revisar():
    """-> lista de problemas (vacía si todo bien). Lo usa tools/prueba.py."""
    datos, de_donde = cargar_datos()
    problemas = revisar_arboles(datos) + revisar_builds()
    if datos is None:
        problemas.append("sin fuentes/vmangos/mundo.sqlite ni tools/talentos.json: python -I tools/fuentes.py")
        return problemas
    if problemas:
        return problemas
    try:
        for a in generar(datos, escribir=False):
            problemas.append(f"Builds/{a} no está al día: python -I tools/talentos.py")
    except (ValueError, KeyError) as e:
        problemas.append(f"no se pudo rehacer: {e}")
    if de_donde == "base" and CACHE.exists():
        guardado = json.loads(CACHE.read_text(encoding="utf-8"))
        for clase, t in datos.items():
            for nombre, d in t.items():
                g = guardado.get(clase, {}).get(nombre)
                if g is not None and g != d:
                    problemas.append(f"tools/talentos.json atrasado ({clase} «{nombre}»): python -I tools/talentos.py")
                    break
    return problemas


def informe():
    for clave in BUILDS:
        picks, _ = jugar(clave)
        print(f"== {clave} ({BUILDS[clave][0]})")
        for nivel, nombre, r, rama in picks:
            print(f"  {nivel:2d}  {rama:13s} {nombre} {r}")


def main(argv):
    if "--informe" in argv:
        informe()
        return 0
    if "--revisar" in argv:
        problemas = revisar()
        for p in problemas:
            print("TALENTOS", p)
        print(f"TALENTOS: {len(BUILDS)} builds, {len(problemas)} problemas")
        return 1 if problemas else 0
    datos, de_donde = cargar_datos()
    if de_donde != "base":
        print("Falta fuentes/vmangos/mundo.sqlite: python -I tools/fuentes.py")
        return 1
    problemas = revisar_arboles(datos) + revisar_builds()
    for p in problemas:
        print("TALENTOS", p)
    if problemas:
        print(f"TALENTOS: {len(problemas)} problemas; no se escribió nada")
        return 1
    guardar_cache(datos)
    atrasados = generar(datos, escribir=True)
    print(f"TALENTOS: {len(BUILDS)} builds bien; reescritos: {', '.join(atrasados) or 'ninguno'}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
