-- Alfa - Mazmorras: consejos por jefe para principiantes (toxic3000 / La Jauría). GPL-3.0.
-- Zul'Farrak (zulfarrak). Formato en LEEME.md.
-- 1.9.6: escrito desde las bases libres del proyecto (docs/LEGAL.md). hz = los números de las habilidades en que se
-- apoya cada consejo. Fuente, salvo que diga otra: VMaNGOS (creature_spells y creature_ai_events) y CMaNGOS
-- (creature_ai_scripts); en una sola: 11314 y 10731, en VMaNGOS. tools/consejos_fuente.py lo comprueba contra las dos.
local _, M = ...
M.Consejos = M.Consejos or {}

M.Consejos["zulfarrak"] = {
	general = {
		{ "Varios jefes se curan o curan a los demás: decidan antes de empezar quién interrumpe.",
			"Several bosses heal themselves or others: decide who interrupts before you start.", hz = { 12491, 12039 } },
		{ "Dos jefes pegan una enfermedad que sigue haciendo daño: ayuda llevar a alguien que las quite.",
			"Two bosses inflict a disease that keeps hurting: it helps to bring someone who can cure it.", hz = { 8600 } },
	},
	[7795] = { -- Hydromancer Velratha
		{ "Se cura a la mitad de su vida: guarden una interrupción para ese momento.",
			"She heals at half health: save an interrupt for that moment.", hz = { 12491 } },
		{ "Pone un tótem que saca esqueletos: rómpanlo enseguida.",
			"She drops a totem that summons skeletons: break it right away.", rol = "dano", hz = { 11086 } },
	},
	[7273] = { -- Gahz'rilla
		{ "Congela a un jugador: quítale el hielo con disipar magia.",
			"She freezes one player solid: remove the ice with a magic dispel.", rol = "cura", hz = { 11836 } },
		{ "Su golpe lanza lejos a los que están cerca: ponte con la espalda en la pared.",
			"Her slam throws everyone nearby: stand with your back to a wall.", rol = "tanque", hz = { 11902 } },
	},
	[8127] = { -- Antu'sul
		{ "A tres cuartos y a un cuarto de su vida llama a sus crías: júntenlas y mátenlas con ataques en área.",
			"At three quarters and one quarter health he calls his broodlings: gather them and use area attacks.", hz = { 11894 } },
		{ "Rompe sus tótems: uno explota en fuego, otro te deja clavado y otro lo cura.",
			"Break his totems: one explodes in fire, one roots you and one heals him.", rol = "dano", hz = { 11314, 8376, 11899 } },
		{ "Al final se cura mucho: guarda tu mejor daño para cuando le quede poca vida.",
			"Near the end he heals a lot: save your best damage for when he is low.", rol = "dano", hz = { 11895 } },
	},
	[7272] = { -- Theka the Martyr
		{ "Pega una enfermedad fuerte: quítala rápido.",
			"He inflicts a strong disease: cure it quickly.", rol = "cura", hz = { 8600 } },
		{ "Con poca vida se transforma y los golpes ya no le hacen nada: remátenlo con hechizos.",
			"At low health he transforms and physical hits stop working: finish him with spells.", hz = { 11089 } },
	},
	[7271] = { -- Witch Doctor Zum'rah
		{ "Despierta zombis de las tumbas toda la pelea: mátenlos conforme salen.",
			"He keeps raising zombies from the graves: kill them as they come.", hz = { 10731 } },
		{ "Interrumpe su curación y sus descargas de sombra.",
			"Interrupt his heal and his shadow bolts.", rol = "dano", hz = { 12491, 12739, 15245 } },
		{ "Rompe su tótem: de ahí salen esqueletos.",
			"Break his totem: skeletons come out of it.", rol = "dano", hz = { 11086 } },
	},
	[7796] = { -- Nekrum Gutchewer
		{ "Pega una enfermedad fuerte: quien pueda curarla, que la quite rápido.",
			"He inflicts a strong disease: anyone who can cure it should do so quickly.", hz = { 8600 } },
	},
	[7275] = { -- Shadowpriest Sezz'ziz
		{ "Cura a los suyos y a sí mismo: atáquenlo primero e interrúmpanlo.",
			"He heals himself and his allies: attack him first and interrupt him.", hz = { 12039, 8362 } },
		{ "Su grito hace huir a los que están cerca: cura desde lejos.",
			"His scream makes everyone nearby flee: heal from a distance.", rol = "cura", hz = { 13704 } },
	},
	[7267] = { -- Chief Ukorz Sandscalp
		{ "Barre con su arma al frente: voltéalo para que no vea a los demás.",
			"He sweeps his weapon in front of him: turn him away from the group.", rol = "tanque", hz = { 11837, 15623 } },
		{ "Se enfurece a poco más de media vida y pega más rápido: ten lista tu mejor curación.",
			"He enrages a little above half health and hits faster: have your best heal ready.", rol = "cura", hz = { 8269 } },
	},
}
