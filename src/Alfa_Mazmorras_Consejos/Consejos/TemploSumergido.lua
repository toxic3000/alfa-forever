-- Alfa - Mazmorras: consejos por jefe para principiantes (toxic3000 / La Jauría). GPL-3.0.
-- El templo de Atal'Hakkar, el Templo Sumergido (sunken-temple). Formato en LEEME.md.
-- 1.9.6: escrito desde las bases libres del proyecto (docs/LEGAL.md). hz = los números de las habilidades en que se
-- apoya cada consejo. Fuente, salvo que diga otra: VMaNGOS (creature_spells y creature_ai_events) y CMaNGOS
-- (creature_ai_scripts); en una sola: 12891, en CMaNGOS. tools/consejos_fuente.py lo comprueba contra las dos.
local _, M = ...
M.Consejos = M.Consejos or {}

-- Los cuatro dragones hacen lo mismo en las dos bases: aliento de ácido al frente y aletazo que empuja.
local DRAGON_TANQUE = { "Echa ácido y empuja hacia el frente: voltéalo lejos del grupo, con tu espalda en la pared.",
	"It breathes acid and knocks back in front of it: face it away from the group, with your back to a wall.", rol = "tanque", hz = { 12884, 12882 } }
local DRAGON_DANO = { "Pega por los lados o por atrás: al frente te alcanza su ácido.",
	"Attack from the sides or behind: its acid reaches you in front.", rol = "dano", hz = { 12884 } }

M.Consejos["sunken-temple"] = {
	general = {
		{ "Hay cuatro dragones con el mismo ataque: nadie más que el tanque se para enfrente de ellos.",
			"Four dragons share the same attack: nobody but the tank stands in front of them.", hz = { 12884, 12882 } },
	},
	[8580] = { -- Atal'alarion
		{ "Su barrida lanza hacia atrás a los de enfrente: ponte con la espalda en la pared.",
			"His sweep throws back those in front: stand with your back to a wall.", rol = "tanque", hz = { 12887 } },
		{ "Sacude el piso y aturde a los que están cerca: quédate a distancia.",
			"He shakes the ground and stuns those nearby: keep your distance.", rol = "cura", hz = { 6524 } },
	},
	[5721] = { DRAGON_TANQUE, DRAGON_DANO }, -- Dreamscythe
	[5720] = { DRAGON_TANQUE, DRAGON_DANO }, -- Weaver
	[5710] = { -- Jammal'an the Prophet
		{ "Hechiza a un jugador y lo pone de su lado: contrólenlo sin matarlo hasta que se le pase.",
			"He hexes one player into fighting for him: control that player without killing them until it ends.", hz = { 12479, 12483 } },
		{ "Rompe su tótem: deja clavados a los que están cerca.",
			"Break his totem: it roots everyone nearby.", rol = "dano", hz = { 8376 } },
		{ "Hace caer fuego en el piso: quítense de ahí.",
			"He calls fire down on the ground: get out of it.", hz = { 12468 } },
	},
	[5719] = { DRAGON_TANQUE, DRAGON_DANO }, -- Morphaz
	[5722] = { DRAGON_TANQUE, DRAGON_DANO }, -- Hazzas
	[8443] = { -- Avatar of Hakkar
		{ "Enloquece a un jugador, que ataca a los suyos: se quita con disipar magia.",
			"He drives one player insane, who attacks the group: a magic dispel removes it.", rol = "cura", hz = { 12888 } },
		{ "Te aturde y puede quitarte el arma: ten lista una defensa.",
			"He stuns you and may disarm you: keep a defensive ready.", rol = "tanque", hz = { 6607 } },
	},
	[5709] = { -- Shade of Eranikus
		{ "Duerme a un jugador: despiértalo con disipar magia; si es el tanque, primero que nada.",
			"He puts one player to sleep: wake them with a magic dispel, the tank first of all.", rol = "cura", hz = { 12890 } },
		{ "Su pisotón aturde a los que están cerca: si peleas de lejos, no te acerques.",
			"His stomp stuns those nearby: ranged players, stay away.", rol = "dano", hz = { 11876 } },
		{ "Echa ácido hacia el frente: voltéalo lejos del grupo.",
			"He breathes acid in front of him: face him away from the group.", rol = "tanque", hz = { 12891 } },
	},
}
