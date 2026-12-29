-- Alfa - Mazmorras: consejos por jefe para principiantes (toxic3000 / La Jauría). GPL-3.0.
-- Maraudon (maraudon). Formato en LEEME.md.
-- 1.9.6: escrito desde las bases libres del proyecto (docs/LEGAL.md). hz = los números de las habilidades en que se
-- apoya cada consejo. Fuente: VMaNGOS (creature_spells y creature_ai_events) y CMaNGOS (creature_ai_scripts y
-- creature_template_spells); la de cada jefe, junto a su nombre. Lo comprueba tools/consejos_fuente.py.
local _, M = ...
M.Consejos = M.Consejos or {}

M.Consejos["maraudon"] = {
	general = {
		{ "Es larga y tiene dos entradas, que se juntan adentro.",
			"It is long and has two entrances that meet inside." },
		{ "Hay veneno desde los primeros jefes: ayuda llevar a alguien que lo quite.",
			"There is poison from the first bosses on: it helps to bring someone who can cure it.", hz = { 21687 } },
	},
	[13282] = { -- Noxxion (CMaNGOS)
		{ "Se deshace y suelta varias crías: mátenlas con ataques en área.",
			"He breaks apart into several spawns: kill them with area attacks.", hz = { 21707 } },
		{ "Envenena a los que están cerca: quita el veneno.",
			"He poisons everyone nearby: cure the poison.", rol = "cura", hz = { 21687 } },
		{ "Suelta una nube de esporas a su alrededor: si peleas de lejos, no te acerques.",
			"He releases a spore cloud around him: ranged players, stay away.", rol = "dano", hz = { 21547 } },
	},
	[12258] = { -- Razorlash (VMaNGOS y CMaNGOS)
		{ "Golpea también a los que están junto a ti: llévalo aparte del grupo.",
			"It also hits those next to you: keep it apart from the group.", rol = "tanque", hz = { 11427 } },
		{ "Da golpes extra y deja una herida que sangra: cuida la vida del tanque.",
			"It lands extra hits and leaves a bleeding wound: watch the tank's health.", rol = "cura", hz = { 3391, 15976 } },
	},
	[12236] = { -- Lord Vyletongue (VMaNGOS y CMaNGOS)
		{ "Aturde a los que están cerca y se aleja de un salto: síguelo.",
			"He stuns those nearby and blinks away: follow him.", rol = "tanque", hz = { 7964, 21655 } },
		{ "Dispara a varios a la vez: sepárense.",
			"He shoots several players at once: spread out.", hz = { 21390 } },
	},
	[12225] = { -- Celebras the Cursed (CMaNGOS)
		{ "Interrumpe sus rayos de naturaleza.",
			"Interrupt his nature bolts.", rol = "dano", hz = { 21807 } },
		{ "Llama a tres ayudantes: júntalos contigo.",
			"He calls three helpers: gather them on you.", rol = "tanque", hz = { 21968 } },
		{ "Sus raíces atrapan a un jugador: se quitan con disipar magia.",
			"His roots trap one player: a magic dispel removes them.", rol = "cura", hz = { 12747 } },
		{ "Su tormenta daña y frena a los que están cerca: aléjense de él hasta que acabe.",
			"His storm hurts and slows everyone nearby: move away until it ends.", hz = { 21793 } },
	},
	[12203] = { -- Landslide (CMaNGOS)
		{ "Aturde a los que están cerca y saca pedruscos: mátenlos antes de seguir con él.",
			"He stuns those nearby and summons shardlings: kill them before going back to him.", hz = { 21808 } },
		{ "Te lanza lejos: ponte con la espalda en la pared.",
			"He knocks you away: stand with your back to a wall.", rol = "tanque", hz = { 18670 } },
	},
	[13601] = { -- Tinkerer Gizlock (VMaNGOS y CMaNGOS)
		{ "Echa fuego hacia el frente: voltéalo para que no queme a los demás.",
			"He breathes fire in front of him: turn him away from the group.", rol = "tanque", hz = { 21833 } },
		{ "Avienta bombas que dañan a los que están juntos: sepárense.",
			"He throws bombs that hurt players standing together: spread out.", hz = { 9143 } },
		{ "Su bomba de luz hace huir a las mascotas.",
			"His flash bomb makes pets flee.", rol = "dano", hz = { 29419 } },
	},
	[13596] = { -- Rotgrip (VMaNGOS y CMaNGOS)
		{ "Su mordida quita vida y lo cura a él, y además deja sangrando: que el tanque no se quede sin curaciones.",
			"His bite steals health and leaves a bleed: keep the tank healed.", hz = { 16495, 15976 } },
	},
	[12201] = { -- Princess Theradras (VMaNGOS y CMaNGOS)
		{ "Su rugido hace huir a los que están cerca: cura desde lejos.",
			"Her roar makes everyone nearby flee: heal from a distance.", rol = "cura", hz = { 21869 } },
		{ "Levanta polvo a su alrededor, que daña y empuja: salgan de ahí y vuelvan cuando acabe.",
			"She raises dust around her that hurts and knocks back: get out and return when it ends.", hz = { 21909 } },
		{ "Avienta rocas a cualquiera: ten lista una curación para el que no es tanque.",
			"She throws boulders at anyone: keep a heal ready for players other than the tank.", rol = "cura", hz = { 21832 } },
	},
}
