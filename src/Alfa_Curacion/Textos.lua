-- Alfa - Curación: textos en inglés para clientes que no son esMX/esES.
-- El español es el idioma principal: aquí solo va su traducción.
local ADDON, M = ...

M.EN = {
	-- Ranuras del ratón
	["Izquierdo"] = "Left",
	["Central"] = "Middle",
	["Derecho"] = "Right",
	["Sin tecla"] = "No key",
	["Mayús"] = "Shift",
	["Ctrl"] = "Ctrl",
	["Alt"] = "Alt",
	["clic izquierdo"] = "left click",
	["clic derecho"] = "right click",
	["clic central"] = "middle click",
	["%s + %s"] = "%s + %s",

	-- Preajustes
	["Curandero"] = "Healer",
	["Solo beneficios"] = "Buffs only",
	["Básico"] = "Basic",
	["Desde cero"] = "From scratch",
	["Preajuste «%s» listo para tus clics."] = "Preset \"%s\" is ready on your clicks.",
	["Tus clics de Curación se aplican al salir de combate."] = "Your Healing clicks apply when you leave combat.",

	-- Hechizo nuevo
	["%s: %s (antes %s)"] = "%s: %s (was %s)",
	["%s: %s"] = "%s: %s",
	["Aprendiste un hechizo que le queda mejor a tus clics:"] = "You learned a spell that fits your clicks better:",
	["Hechizo nuevo para tus clics de Curación. Ábrelo en /alfa curacion."] = "New spell for your Healing clicks. Open /alfa curacion.",
	["¿Usar tu hechizo nuevo?"] = "Use your new spell?",
	["Usarlo"] = "Use it",
	["Ahora no"] = "Not now",

	-- Clic para lanzar de Blizzard
	["Sal de combate y vuelve a intentarlo."] = "Leave combat and try again.",
	["Este cliente no deja copiar tu mapa solo: se abrió la ventana de clic para lanzar de Blizzard para que lo armes ahí."] = "This client can't copy your map by itself: Blizzard's click casting window opened so you can set it up there.",
	["Este cliente no tiene el clic para lanzar de Blizzard. Tus clics funcionan en los marcos de Alfa."] = "This client has no Blizzard click casting. Your clicks work on Alfa's frames.",
	["Tu mapa del ratón está vacío: elige algo en una ranura primero."] = "Your mouse map is empty: pick something for a slot first.",
	["Listo: tu mapa también funciona en los marcos de Blizzard."] = "Done: your map also works on Blizzard's frames.",
	["%d hechizo(s) no se pueden poner en el clic para lanzar."] = "%d spell(s) can't be put on click casting.",
	["Blizzard no deja que un addon copie tu mapa. Se abrió su ventana de clic para lanzar: arma ahí los mismos clics."] = "Blizzard doesn't let an addon copy your map. Its click casting window opened: set up the same clicks there.",
	["Se cerró la ventana de clic para lanzar de Blizzard. Vuelve a pulsar «Abrir clic para lanzar» para abrirla."] = "Blizzard's click casting window closed. Press \"Open click casting\" again to open it.",
	["Blizzard no deja que un addon copie tu mapa. Abre su ventana con el botón «Abrir clic para lanzar» o escribe %s en el chat, y arma ahí los mismos clics."] = "Blizzard doesn't let an addon copy your map. Open its window with the \"Open click casting\" button or type %s in chat, and set up the same clicks there.",
	["En los marcos de Alfa manda tu mapa de clics; tus atajos de Blizzard no aplican aquí."] = "On Alfa's frames your click map is in charge; your Blizzard shortcuts don't apply here.",
	["Copiar mis atajos de Blizzard al mapa de Alfa"] = "Copy my Blizzard shortcuts to Alfa's map",
	["Listo: copié %d atajo de Blizzard a tu mapa de Alfa."] = "Done: copied %d Blizzard shortcut to your Alfa map.",
	["Listo: copié %d atajos de Blizzard a tu mapa de Alfa."] = "Done: copied %d Blizzard shortcuts to your Alfa map.",
	["Blizzard no deja que un addon copie tu mapa. Ábrelo en el menú del juego: Opciones, Clic para lanzar."] = "Blizzard doesn't let an addon copy your map. Open it from the game menu: Options, Click Casting.",

	-- Marcos
	["Desconectado"] = "Offline",
	["Fuera [desconectado]"] = "Off", -- 1.3.7: el corto, si «Desconectado» no cabe en el marco
	["Fantasma"] = "Ghost",
	["Muerto"] = "Dead",
	["Listo"] = "Done",
	["Los marcos se mueven fuera de combate."] = "Frames can be moved out of combat.",
	["Curación: arrastra para mover"] = "Healing: drag to move",
	["Marco de prueba"] = "Test frame",
	["Arrastra para mover tus marcos. Cambia el tamaño y las columnas en «Grupo y curación»."] = "Drag to move your frames. Change their size and columns in Group & healing.",
	["El modo prueba se usa fuera de combate."] = "Test mode works out of combat.",
	["Prueba con %d: arrastra para mover"] = "Test with %d: drag to move",

	-- Página: estado
	["no hace nada"] = "does nothing",
	["un hechizo"] = "a spell",
	["selecciona"] = "targets",
	["abre su menú"] = "opens their menu",
	["Banda de %d"] = "Raid of %d",
	["Grupo de %d"] = "Party of %d",
	["Sin grupo"] = "No group",
	["Los marcos de Curación están apagados"] = "Healing frames are off",
	["Enciéndelos abajo, en Marcos, para ver a tu grupo con su vida y curar con un clic."] = "Turn them on below, under Frames, to see your group's health and heal with one click.",
	["Apagados"] = "Off",
	["Modo prueba"] = "Test mode",
	["Así se verán tus marcos. Arrástralos para moverlos y cambia su tamaño abajo. Pulsa Listo cuando termines."] = "This is how your frames will look. Drag them to move them and change their size below. Press Done when you finish.",
	["Prueba"] = "Test",
	["Pasa el ratón sobre un compañero y haz clic: el izquierdo %s y el derecho %s."] = "Hover a group member and click: left %s and right %s.",
	["Estás en combate: lo que cambies se aplica al salir."] = "You're in combat: changes apply when you leave it.",
	["Listo para curar"] = "Ready to heal",
	["Listo para ayudar a tu grupo"] = "Ready to help your group",
	["%s, a tu gusto"] = "%s, your way",
	["Probar con 5"] = "Test with 5",
	["Probar con 20"] = "Test with 20",
	["Mover marcos"] = "Move frames",
	["Quitar la prueba"] = "End test",
	["Fijar marcos"] = "Lock frames",

	-- Página: tu ratón
	["Hechizo desconocido"] = "Unknown spell",
	["Hechizo del preajuste"] = "Spell from the preset",
	["Hechizo elegido por ti"] = "Spell you picked",
	["Seleccionar objetivo"] = "Target",
	["Lo marca como tu objetivo"] = "Makes them your target",
	["Menú del jugador"] = "Player menu",
	["Invitar, comerciar, susurrar…"] = "Invite, trade, whisper…",
	["Sin acción"] = "Nothing",
	["Clic para elegir"] = "Click to choose",
	["Clic: elegir qué hace."] = "Click: choose what it does.",
	["Clic derecho: dejarla sin acción."] = "Right-click: leave it empty.",
	["Tu libro no tiene hechizos para aliados"] = "Your spellbook has no spells for allies",
	["Tu ratón"] = "Your mouse",
	["Clic en una casilla para elegir qué hace sobre el compañero bajo tu ratón; clic derecho la deja sin acción. Los cambios se aplican fuera de combate."] = "Click a box to choose what it does to the group member under your mouse; right-click leaves it empty. Changes apply out of combat.",
	["Ojo: tu clic para lanzar de Blizzard usa %d de estas teclas, y ese manda también aquí. Para igualarlos, usa «Usar también en los marcos de Blizzard»."] = "Heads up: Blizzard's click casting uses %d of these clicks, and it wins here too. To match them, use \"Also use on Blizzard's frames\".",

	-- Página: preajustes
	["El izquierdo selecciona y el derecho abre el menú. Tú eliges el resto."] = "Left targets and right opens the menu. You pick the rest.",
	["El izquierdo selecciona y el derecho abre el menú: lo básico, porque tu clase no lanza hechizos sobre sus compañeros."] = "Left targets and right opens the menu: the basics, since your class doesn't cast spells on its allies.",
	["El izquierdo selecciona y el derecho abre el menú. Tus buffs para otros se suman aquí al aprenderlos."] = "Left targets and right opens the menu. Your buffs for others are added here as you learn them.",
	["El izquierdo selecciona y el derecho abre el menú."] = "Left targets and right opens the menu.",
	["Todavía no conoces sus hechizos: se llenan al aprenderlos."] = "You don't know its spells yet: they fill in as you learn them.",
	["%s (%s)"] = "%s (%s)",
	["en uso"] = "in use",
	["¿Usar «%s»?"] = "Use \"%s\"?",
	["Tus clics vuelven a los del preajuste. Lo que cambiaste a mano se pierde."] = "Your clicks go back to the preset's. What you changed by hand is lost.",
	["El clic izquierdo solo selecciona"] = "Left click only targets",
	["Para quien prefiere seleccionar con el izquierdo: la cura de ese clic pasa al botón central. Se vuelve a aplicar tu preajuste."] = "For those who like to target with left click: that click's heal moves to the middle button. Your preset is applied again.",
	["Usar también en los marcos de Blizzard"] = "Also use on Blizzard's frames",
	["Usar"] = "Use",
	["Abrir clic para lanzar"] = "Open click casting",
	["Abre la ventana de clic para lanzar de Blizzard para que armes ahí los mismos clics y cures igual en sus marcos de grupo (el juego no deja que un addon los copie)."] = "Opens Blizzard's click casting window so you can set up the same clicks there and heal the same way on its group frames (the game doesn't let an addon copy them).",
	["Preajustes listos para usar"] = "Ready-to-use presets",

	-- Página: ajustes
	["%d px"] = "%d px",
	["Marcos"] = "Frames",
	["Usar los marcos de Alfa"] = "Use Alfa's frames",
	["Tu grupo y tu banda con su vida, para curar con un clic. Se cambia fuera de combate."] = "Your party and raid with their health, to heal with one click. Changes out of combat.",
	["Verte a ti estando solo"] = "Show yourself when solo",
	["Tu propio marco aparece aunque no estés en grupo, para curarte con un clic."] = "Your own frame shows even when you're not in a group, so you can heal yourself with a click.",
	["Ocultar los marcos de grupo de Blizzard"] = "Hide Blizzard's group frames",
	["Para no ver dos veces a tu grupo. Se cambia fuera de combate."] = "So you don't see your group twice. Changes out of combat.",
	["Ancho"] = "Width",
	["Lo ancho de cada compañero."] = "How wide each member is.",
	["Alto"] = "Height",
	["Lo alto de cada compañero."] = "How tall each member is.",
	["Compañeros por columna"] = "Members per column",
	["Cuántos van en cada columna (o fila) antes de empezar otra. 5 es un grupo por columna."] = "How many go in each column (or row) before starting another. 5 is one party per column.",
	["Crecen hacia"] = "Grow toward",
	["Abajo"] = "Down",
	["La derecha"] = "The right",
	["Hacia dónde se acomodan tus compañeros."] = "Which way your group members are laid out.",
	["Orden"] = "Order",
	["Por grupo"] = "By group",
	["Por rol"] = "By role",
	["Por clase"] = "By class",
	["Por nombre"] = "By name",
	["En qué orden aparecen."] = "The order they appear in.",
	["Qué muestran"] = "What they show",
	["Color de clase"] = "Class color",
	["La barra de vida con el color de la clase de cada uno. Apagado: barra verde y el nombre con su color."] = "The health bar in each member's class color. Off: a green bar and the name in their color.",
	["Curas que van llegando"] = "Incoming heals",
	["Una franja verde clara muestra las curas que ya vienen en camino."] = "A light green strip shows heals already on their way.",
	["Amenaza"] = "Threat",
	["Una línea roja arriba avisa cuando un enemigo va por ese compañero."] = "A red line on top warns when an enemy is going after that member.",
	["Perjuicios que puedes quitar"] = "Debuffs you can remove",
	["El borde toma el color del perjuicio (magia, maldición, enfermedad o veneno) cuando tú lo puedes quitar."] = "The border takes the debuff's color (magic, curse, disease or poison) when you can remove it.",
	["Porcentaje de vida"] = "Health percent",
	["Muestra la vida en número, debajo del nombre."] = "Shows health as a number, under the name.",
	["Atenuar a quien está lejos"] = "Dim members out of range",
	["Si está fuera de tu alcance, su marco se ve más tenue."] = "If they're out of your range, their frame looks faded.",
	["Detalle al pasar el ratón"] = "Details on mouseover",
	["El cuadro del jugador al pasar el ratón. En combate no sale, para no estorbar."] = "The player's tooltip on mouseover. It doesn't show in combat, so it won't get in the way.",
	["Lugar"] = "Position",
	["Volver a su lugar"] = "Back to its place",
	["Pone los marcos donde estaban al instalar Alfa."] = "Puts the frames back where they were when Alfa was installed.",
	["Reiniciar"] = "Reset",

	-- Módulo y comando
	["Curación"] = "Healing",
	["Marcos de grupo y banda para curar con un clic, con preajustes por clase."] = "Party and raid frames to heal with one click, with presets for each class.",
	["Marcos de Curación encendidos."] = "Healing frames on.",
	["Marcos de Curación apagados."] = "Healing frames off.",
	["abre Curación (también: prueba, prueba20, mover, listo, blizzard, on, off, reiniciar)"] = "opens Healing (also: prueba, prueba20, mover, listo, blizzard, on, off, reiniciar)",
	-- Curación 1.0 (Kit y asistente)
	["lanza %s"] = "casts %s",
	["Tus marcos de curación están apagados"] = "Your healing frames are off",
	["Enciéndelos para ver a tu grupo con su vida y curar con un clic."] = "Turn them on to see your group's health and heal with a click.",
	["Encenderlos"] = "Turn them on",
	["Así se verán tus marcos. Arrástralos para moverlos y cambia su tamaño abajo, en Marcos. Pulsa Listo cuando termines."] = "This is how your frames will look. Drag them to move them and change their size below, in Frames. Press Done when finished.",
	["Recomendado"] = "Recommended",
	["Prepara tus marcos en 3 pasos"] = "Set up your frames in 3 steps",
	["Elige tus clics, acomoda tus marcos y pruébalos. Te toma un minuto."] = "Choose your clicks, place your frames and test them. It takes a minute.",
	["Empezar"] = "Start",
	["Configurar con el asistente"] = "Set up with the wizard",
	["Preajustes"] = "Presets",
	["En uso"] = "In use",
	["En uso, a tu gusto"] = "In use, your way",
	["Del preajuste"] = "From the preset",
	["Elegido por ti"] = "Chosen by you",
	["Ahora: %s."] = "Now: %s.",
	["Clic: elegir qué hace. Clic derecho: dejarla sin acción."] = "Click: choose what it does. Right-click: leave it empty.",
	["Tus clics"] = "Your clicks",
	["Prepara tus marcos de curación"] = "Set up your healing frames",
	["Tres pasos y listo"] = "Three steps and done",
	["Elige tus clics"] = "Choose your clicks",
	["Cada preajuste llena tus clics con los hechizos que ya sabes. Después cambias lo que quieras en «Grupo y curación»."] = "Each preset fills your clicks with the spells you already know. Change anything later in Group & healing.",
	["Elegido"] = "Chosen",
	["La cura de ese clic pasa al botón central."] = "That click's heal moves to the middle button.",
	["Acomoda tus marcos"] = "Place your frames",
	["Aparecen marcos de ejemplo: arrástralos a donde los quieras y ajusta su tamaño. Así se verá tu grupo."] = "Sample frames appear: drag them where you want and adjust their size. That's how your group will look.",
	["Grupo de 5"] = "Group of 5",
	["Banda de 20"] = "Raid of 20",
	["En combate no hay prueba: sal de la pelea y vuelve a este paso."] = "No test in combat: leave the fight and come back to this step.",
	["Prueba tus clics"] = "Test your clicks",
	["Así sabes qué hace cada clic antes de tu próxima pelea."] = "So you know what each click does before your next fight.",
	["Tu prueba"] = "Your test",
	["A probar"] = "Try it",
	["Este clic no hace nada. Elígele algo en Tu ratón, en «Grupo y curación»."] = "This click does nothing. Pick something for it in Your mouse, in Group & healing.",
	["Sobre tu compañero, este clic %s."] = "On your teammate, this click %s.",
	["Haz clic en un marco de ejemplo"] = "Click a sample frame",
	["Con o sin Mayús, Ctrl o Alt. No lanza nada: aquí ves qué lanzaría sobre tu compañero."] = "With or without Shift, Ctrl or Alt. Nothing is cast: here you see what it would cast on your teammate.",
	["Tus marcos están listos"] = "Your frames are ready",
	["Pasa el ratón sobre un compañero y cúralo con un clic."] = "Hover over a teammate and heal them with a click.",
	["Arrastra para mover tus marcos. Haz clic (con o sin Mayús, Ctrl o Alt) para ver qué lanzaría."] = "Drag to move your frames. Click (with or without Shift, Ctrl or Alt) to see what it would cast.",
	["abre Curación (también: asistente, prueba, prueba20, mover, listo, blizzard, on, off, reiniciar)"] = "opens Healing (also: asistente, prueba, prueba20, mover, listo, blizzard, on, off, reiniciar)",

	-- 1.3.0: curar y seleccionar, tus clics, perjuicios, buffs, tanque, maná y banda por grupos
	["Curas"] = "Heals",
	["Quitar perjuicios"] = "Remove debuffs",
	["Beneficios"] = "Buffs",
	["Revivir"] = "Revive",
	["Magia"] = "Magic",
	["Maldición"] = "Curse",
	["Enfermedad"] = "Disease",
	["Veneno"] = "Poison",
	["Usar una venda"] = "Use a bandage",
	["Otros"] = "Others",
	["Un compañero tiene %s y tú lo puedes quitar, pero ningún clic lo hace. Elige «%s» en Tus clics, en «Grupo y curación»."] = "A teammate has %s and you can remove it, but none of your clicks does. Pick \"%s\" in Your clicks, in Group & healing.",
	["%s: quítalo con %s."] = "%s: remove it with %s.",
	["%s: ningún clic lo quita."] = "%s: none of your clicks removes it.",
	["Le falta %s: dáselo con %s."] = "Missing %s: give it with %s.",
	["Le falta %s."] = "Missing %s.",
	["Maná tras la pelea"] = "Mana after the fight",
	["Maná"] = "Mana",
	["le pone una venda"] = "bandages them",
	["lanza %s y lo selecciona"] = "casts %s and targets them",
	["le pone una venda y lo selecciona"] = "bandages and targets them",
	["Ojo: puedes quitar %s, pero ningún clic lo hace. Elígelo en Tus clics."] = "Heads up: you can remove %s, but none of your clicks does. Pick it in Your clicks.",
	["La mejor de tus bolsas"] = "The best one in your bags",
	["No llevas vendas"] = "You carry no bandages",
	["Curar y seleccionar"] = "Heal and target",
	["Cada clic que cura también selecciona a ese compañero, para seguir con otro poder, un buff o quitarle una maldición o un veneno."] = "Every healing click also targets that teammate, so you can follow with another power, a buff, or remove a curse or a poison.",
	["En banda, un grupo por columna"] = "In a raid, one group per column",
	["Cada grupo de la banda en su propia columna (o fila), como en la ventana de banda. Con el orden por grupo."] = "Each raid group in its own column (or row), like the raid window. With the order by group.",
	["Ícono del tipo de perjuicio"] = "Debuff type icon",
	["Arriba a la derecha, el ícono de magia, maldición, veneno o enfermedad. Al pasar el ratón te dice qué clic lo quita."] = "Top right, the magic, curse, poison or disease icon. Hover to see which click removes it.",
	["Le falta tu buff"] = "Missing your buff",
	["Un punto azul abajo a la derecha si a ese compañero le falta el buff de tu clase. Se revisa fuera de combate."] = "A blue dot at the bottom right if that teammate is missing your class buff. Checked out of combat.",
	["Tanque en apuros"] = "Tank in trouble",
	["El marco del tanque late en rojo cuando le queda menos del 40 % de vida."] = "The tank's frame pulses red below 40% health.",
	["Maná de los curanderos"] = "Healers' mana",
	["Arriba de tus marcos, el maná de quienes curan en tu grupo. Se destaca al terminar cada pelea."] = "Above your frames, the mana of your group's healers. It stands out after every fight.",
	["¿Cómo curo y selecciono a la vez?"] = "How do I heal and target at once?",
	["En Curación, «Curar y seleccionar» viene prendido: cada clic que cura también deja a ese compañero como tu objetivo. En «Tus clics» eliges qué hace cada clic."] = "In Healing, «Heal and target» comes turned on: every click that heals also makes that teammate your target. In «Your clicks» you choose what each click does.",
	["¿Cómo le quito un veneno o una maldición a alguien?"] = "How do I remove a poison or a curse from someone?",
	["Si tu clase lo puede quitar, su marco se pinta del color del perjuicio y sale su ícono. Pasa el ratón y te digo con qué clic se quita; si ninguno lo hace, elígelo en «Tus clics»."] = "If your class can remove it, their frame takes the debuff's color and its icon shows. Hover and I'll tell you which click removes it; if none does, choose one in «Your clicks».",
	["¿Qué es el punto azul en mis marcos?"] = "What is the blue dot on my frames?",
	["Que a ese compañero le falta el buff de tu clase. Pasa el ratón sobre su marco: te digo con qué clic se lo das."] = "That teammate is missing your class buff. Hover over their frame: I'll tell you which click gives it.",
	["Tus clics:"] = "Your clicks:",
	["Al curar con un clic, ese compañero queda seleccionado para tus otros poderes."] = "When you heal with a click, that teammate stays targeted for your other powers.",
	-- 1.3.2
	["Tus marcos aparecen al entrar a un grupo"] = "Your frames show up when you join a group",
	["Mientras vas solo no hay a quién mostrar. Míralos ahora con marcos de ejemplo, o prende «Verte a ti estando solo», abajo en Marcos."] = "While you're solo there's no one to show. See them now with sample frames, or turn on \"Show yourself when solo\" below, in Frames.",
	["Ver cómo se ven"] = "See how they look",
	-- 1.3.3
	["Cuadro corto en combate"] = "Short box in combat",
	["En combate, solo lo que dice Alfa: con qué clic quitas el perjuicio de ese compañero. Sin el detalle del juego, para no estorbar."] = "In combat, only what Alfa says: which click removes that teammate's debuff. Without the game's details, so it doesn't get in the way.",
	["Tiene un perjuicio que puedes quitar:"] = "They have a debuff you can remove:",
	["Maná: quienes curaron"] = "Mana: who has healed",
	["Tras la pelea: quienes curaron"] = "After the fight: who has healed",
	-- 1.3.6: claridad para quien empieza
	["Hechizo nuevo para tus clics de Curación"] = "New spell for your Healing clicks",
	["Abrir Curación"] = "Open Healing",
	["Le falta tu hechizo de apoyo"] = "Missing your buff",
	["Un punto azul abajo a la derecha si a ese compañero le falta tu hechizo de apoyo (el que le das antes de pelear). Se revisa fuera de combate."] = "A blue dot at the bottom right if that teammate is missing your class buff. Checked out of combat.",
	["Que a ese compañero le falta tu hechizo de apoyo (el que le das antes de pelear). Pasa el ratón sobre su marco: te digo con qué clic se lo das."] = "That teammate is missing your class buff. Hover over their frame: I'll tell you which click gives it.",
	["Marcos de grupo y banda para curar con un clic."] = "Party and raid frames to heal with one click.",
	-- 1.3.7: «¿Listos?» y los apoyos del grupo (Listos.lua)
	["Entereza"] = "Fortitude",
	["Marca de lo Salvaje"] = "Mark of the Wild",
	["Intelecto Arcano"] = "Arcane Intellect",
	["Comida y bebida: %d"] = "Food and drink: %d",
	["No llevas comida ni bebida"] = "You have no food or drink",
	["Munición: %d"] = "Ammo: %d",
	["Tu equipo: %d %%"] = "Your gear: %d %%",
	["Repara: una pieza está al %d %%"] = "Repair: one piece is at %d %%",
	["%d espacio libre en tus bolsas"] = "%d free bag slot",
	["%d espacios libres en tus bolsas"] = "%d free bag slots",
	["y %d más"] = "and %d more",
	["Cerrar"] = "Close",
	["Dáselo al terminar el combate, con el botón de la placa o tu barra."] = "Give it after combat, with the button on the panel or your bar.",
	["¿Listos?"] = "Ready?",
	["Antes de jalar"] = "Before the pull",
	["Les falta %s: %s"] = "Missing %s: %s",
	["Nadie del grupo tiene hechizos de apoyo pendientes."] = "Nobody in the group is missing a buff.",
	["Dar %s a %s"] = "Give %s to %s",
	["Lo que falta en «¿Listos?»"] = "What's missing at «Ready?»",
	["Cuando alguien pregunta «¿Listos?»: tu comida, munición, equipo y espacio, y a quién le falta un hechizo de apoyo, con un botón para dar el tuyo. También con /alfa curacion listos."] = "When someone asks «Ready?»: your food, ammo, gear and bag space, and who is missing a buff, with a button to give yours. Also with /alfa curacion listos.",
	["Se puede al salir de combate."] = "You can do it after combat.",
	["abre Curación (también: asistente, prueba, prueba20, mover, listo, listos, blizzard, on, off, reiniciar)"] = "opens Healing (also: asistente, prueba, prueba20, mover, listo, listos = ready check, blizzard, on, off, reiniciar)",
	-- 1.3.7: la venda
	["Tus vendas piden más Primeros auxilios del que tienes: sube tu oficio o lleva vendas más sencillas."] = "Your bandages need more First Aid than you have: train it up or carry simpler bandages.",
	["No llevas vendas en las bolsas: el clic de venda no hace nada hasta que tengas una."] = "You have no bandages in your bags: the bandage click does nothing until you have one.",
	-- 1.3.7: la barra de recurso
	["Maná, furia o energía"] = "Mana, rage or energy",
	["Una barra delgada bajo la vida con el maná, la furia o la energía de cada uno, en su color."] = "A thin bar under the health with each one's mana, rage or energy, in its colour.",
	-- 1.3.7 (tercera vuelta): Peligro.lua
	["En peligro"] = "In danger",
	["Un velo rojo respira sobre la barra de quien baja del 35 % de vida, para verlo a la primera."] = "A breathing red veil over the bar of anyone below 35 % health, so you spot them right away.",
	-- 1.3.8: el color de los marcos (Color.lua) y el borde de «En peligro»
	["Un borde rojo suave respira alrededor de quien baja del 35 % de vida, para verlo a la primera."] = "A soft red border breathes around anyone below 35 % health, so you spot them right away.",
	["Color de los marcos"] = "Frame colour",
	["Color de la barra"] = "Bar colour",
	["Por clase: el color de la clase de cada uno, apagado para que no canse. Un solo color: el que tú elijas. Según la vida: verde, amarillo y rojo según lo que le queda."] = "By class: each one's class colour, softened so it's easy on the eyes. One colour: the one you pick. By health: green, yellow and red depending on what they have left.",
	["Un solo color"] = "One colour",
	["Según la vida"] = "By health",
	["Tu color"] = "Your colour",
	["Elegir color"] = "Pick colour",
	["El color de todas las barras con «Un solo color», con el selector de colores del juego."] = "The colour of every bar with «One colour», with the game's colour picker.",
	["Intensidad"] = "Intensity",
	["Qué tan vivo se ve el color de las barras."] = "How bright the bar colour looks.",
	["Apagado [color]"] = "Soft",
	["Normal [color]"] = "Normal",
	["Vivo [color]"] = "Vivid",
	["Así se ven"] = "How they look",
	["Llena, a media y baja (con el borde de «En peligro»)."] = "Full, half and low (with the «In danger» border).",
	["Una línea roja arriba avisa cuando un enemigo va por ese compañero; si no es el tanque, su marco brilla en naranja por fuera."] = "A red line on top warns when an enemy is going after that member; if they're not the tank, their frame glows orange around the edge.",
	-- 1.3.9 (módulos)
	["Así hace cada botón de tu ratón sobre el compañero que tienes debajo."] = "This is what each mouse button does on the party member under your cursor.",
	["Con %s apretada, así hace cada botón."] = "With %s held, this is what each button does.",
	["Mapa %d"] = "Map %d",
	["Tus clics: %s"] = "Your clicks: %s",
	["Cambiaste de talentos: puse el mapa de clics que guardaste para ellos."] = "You changed talents: I set the click map you saved for them.",
	["Listo: tus marcos ya curan con estos clics."] = "Done: your frames now heal with these clicks.",
	["Tus mapas de clics"] = "Your click maps",
	["Guardar mis clics de ahora"] = "Save my current clicks",
	["Ya tienes %d mapas guardados: borra uno para guardar otro."] = "You already have %d saved maps: delete one to save another.",
	["Usar este mapa"] = "Use this map",
	["Guardar aquí mis clics de ahora"] = "Save my current clicks here",
	["Borrar"] = "Delete",
	["¿Borrar «%s»?"] = "Delete «%s»?",
	["Tus clics de ahora se quedan como están; solo se borra este mapa guardado."] = "Your current clicks stay as they are; only this saved map is deleted.",
	["El que usas ahora. Clic: guardar aquí tus clics, o borrarlo."] = "The one you use now. Click: save your clicks here, or delete it.",
	["Clic: usar estos clics."] = "Click: use these clicks.",
	["Guarda tus clics para cada especialización (o para sanar y para pelear) y cambia entre ellos con un clic."] = "Save your clicks for each specialization (or for healing and fighting) and switch between them with one click.",
	["Un clic en uno lo usa."] = "Click one to use it.",
	["Al cambiar de talentos, Alfa pone solo el mapa que guardaste para ellos."] = "When you change talents, Alfa sets the map you saved for them on its own.",
	["Tus talentos ahora: %s."] = "Your talents now: %s.",
	["Cambiar de mapa con tus talentos"] = "Switch maps with your talents",
	["Si guardaste un mapa de clics con otros talentos, al cambiarlos Alfa pone ese mapa solo (fuera de combate)."] = "If you saved a click map with other talents, when you switch to them Alfa sets that map on its own (out of combat).",
	-- 1.4.0 (agente mundo)
	["tu hechizo de apoyo"] = "your support spell",
	["Les falta %s"] = "Missing %s",
	["Dáselo antes de pelear: cada marco con el punto azul lo necesita."] = "Give it before the fight: every frame with the blue dot needs it.",
	["Medidas según tu grupo"] = "Sizes by group",
	["Ícono de quién no lo tiene"] = "Icon for who's missing it",
	["A la izquierda de tus marcos, tu hechizo de apoyo con cuántos no lo tienen; al pasar el ratón, quiénes. Fuera de combate."] = "Left of your frames, your support spell with how many don't have it; on mouseover, who. Out of combat.",
	["Solo"] = "Solo",
	["En grupo"] = "In a group",
	["En banda"] = "In a raid",
}
M.EN["Restablecer"] = "Reset" -- 1.4.1
-- 1.4.2 (agente combate)
M.EN["Faltan por revivir"] = "Still to resurrect"
M.EN["Si sabes revivir, al terminar una pelea en grupo: quién quedó caído, con un botón para revivir a cada uno. El clic es tuyo."] = "If you can resurrect, after a group fight: who's still down, with a button to resurrect each one. The click is yours."
M.EN["tu compañero"] = "your companion"
M.EN["Revivir a %s"] = "Resurrect %s"
M.EN["%s quedó caído"] = "%s is down"
M.EN["Faltan por revivir: %d"] = "Still to resurrect: %d"
M.EN["Tu %s lo levanta."] = "Your %s brings them back."
M.EN["%s. Tu %s los levanta."] = "%s. Your %s brings them back."
M.EN["Renacer tiene una recarga larga: guárdalo para quien más falta hace."] = "Rebirth has a long cooldown: save it for whoever is needed most."
M.EN["¿A quién me falta revivir?"] = "Who do I still need to resurrect?"
M.EN["Si sabes revivir, al terminar una pelea en grupo Alfa te dice quién quedó caído, con un botón para revivir a cada uno. El clic es tuyo: Alfa nunca lanza nada solo."] = "If you can resurrect, after a group fight Alfa tells you who's still down, with a button to resurrect each one. The click is yours: Alfa never casts anything on its own."
-- 1.4.3
M.EN["A %s le falta tu %s."] = "%s is missing your %s."
M.EN["Les falta tu %s: %s."] = "Missing your %s: %s."
M.EN["Antes de pelear"] = "Before the fight"
M.EN["%s tiene poco maná (%d %%)"] = "%s is low on mana (%d %%)"
M.EN["Poco maná: %s"] = "Low mana: %s"
M.EN["Esperen a que beba antes de jalar a los siguientes."] = "Wait for them to drink before pulling the next ones."
M.EN["Avisar si un curandero queda sin maná"] = "Warn when a healer runs low on mana"
M.EN["Al terminar una pelea en grupo, si quien cura quedó bajo el 30 % de maná, un aviso para esperarlo antes de seguir."] = "After a group fight, if the healer is under 30 % mana, a notice to wait for them before moving on."
M.EN["Recordar tu hechizo de apoyo"] = "Remind me of my support spell"
M.EN["Antes de pelear, si a alguien del grupo le falta tu hechizo de apoyo, un aviso con un botón para dárselo. Nunca en combate."] = "Before fighting, if someone in your group lacks your support spell, a notice with a button to give it. Never in combat."
M.EN["%s soltó su espíritu: que vuelva a su cuerpo y lo levantas ahí."] = "%s released their spirit: once they're back at their body, you can raise them there."
M.EN["%s soltaron su espíritu: que vuelvan a su cuerpo y los levantas ahí."] = "%s released their spirits: once they're back at their bodies, you can raise them there."

-- 1.4.3: experiencia de usuario (área uxb)
M.EN["Guardé tus clics de ahora en «%s»."] = "Saved your current clicks in «%s»."
M.EN["No copié nada: tu atajo de Blizzard es una macro o un hechizo que Alfa no puede poner en un clic."] = "Nothing copied: your Blizzard binding is a macro or spell Alfa can't put on a click."
M.EN["No copié nada: tus %d atajos de Blizzard son macros o hechizos que Alfa no puede poner en un clic."] = "Nothing copied: your %d Blizzard bindings are macros or spells Alfa can't put on a click."
M.EN["No había nada nuevo que copiar: tu mapa de Alfa ya tiene tus atajos de Blizzard, o no tienes ninguno en «Clic para lanzar»."] = "Nothing new to copy: your Alfa map already has your Blizzard bindings, or you have none in «Click Casting»."
M.EN["Tus marcos de Curación volvieron a su lugar."] = "Your Healing frames are back in place."
M.EN["Tus marcos de Curación vuelven a su lugar al salir de combate."] = "Your Healing frames go back in place after combat."

-- 1.4.8 (paquete E)
M.EN["Lo abro en cuanto termine la pelea."] = "I'll open it as soon as the fight is over."
M.EN["Tu %s ya no tiene hechizo: «%s» ya no está en tu libro."] = "Your %s has no spell anymore: «%s» is no longer in your spellbook."
M.EN["Un clic de Curación se quedó sin hechizo"] = "A Healing click lost its spell"
M.EN["Elegir otro"] = "Choose another"

-- 1.4.9 (paquete F)
M.EN["Lo hago en cuanto termine la pelea."] = "I'll do it as soon as the fight is over."
M.EN["Deshacer"] = "Undo"
M.EN["Tus marcos de Curación volvieron a donde los tenías."] = "Your Healing frames went back to where you had them."
M.EN["Tus marcos de Curación vuelven a donde los tenías al salir de combate."] = "Your Healing frames go back to where you had them when combat ends."

-- 1.5.6 (equipo combate)
M.EN["Tus clics de Curación: %s"] = "Your Healing clicks: %s"
M.EN["Ahora curas: el clic izquierdo y el derecho curan a quien tienes bajo el ratón."] = "You heal now: left and right click heal whoever is under your mouse."
M.EN["Ahora no curas: el clic izquierdo selecciona y el derecho abre el menú. Tus beneficios van con Mayús y Ctrl."] = "You don't heal now: left click targets and right click opens the menu. Your buffs go on Shift and Ctrl."
M.EN["Ver mis clics"] = "See my clicks"

-- 1.7.7 (frente G: cada quien su tono)
M.EN["Por clase: el color de la clase de cada uno, y dos de la misma clase con tonos distintos. Un solo color: el que tú elijas. Según la vida: verde, amarillo y rojo según lo que le queda."] = "By class: each one's class colour, and two of the same class get different shades. One colour: the one you pick. By health: green, yellow and red depending on what they have left."
M.EN["Dos guerreros y un mago: llena, a media y baja (con el borde de «En peligro»)."] = "Two warriors and a mage: full, half and low (with the «In danger» border)."
M.EN["Cada quien su tono"] = "Everyone their own shade"
M.EN["Entra en grupo o escribe /alfa curacion prueba20: los de la misma clase llevan tonos distintos de su color."] = "Join a group or type /alfa curacion prueba20: players of the same class get different shades of their colour."
M.EN["¿Distingues a cada quien por su color, aun a dos de la misma clase?"] = "Can you tell everyone apart by colour, even two of the same class?"
M.EN["Sí, se distinguen"] = "Yes, I can tell them apart"
M.EN["No, se parecen"] = "No, they look alike"
M.EN["Tus marcos de Curación están apagados."] = "Your Healing frames are turned off."
M.EN["Tu color no es «Por clase»."] = "Your colour isn't «By class»."
M.EN["Ver con 20"] = "See with 20"
M.EN["Tu grupo en las mazmorras"] = "Your group in dungeons"
M.EN["Alfa mira solo, sin que hagas nada, si el juego esconde quién es quién en tu grupo."] = "Alfa checks on its own, without you doing anything, whether the game hides who is who in your group."
M.EN["llegó escondido %d veces"] = "came hidden %d times"
M.EN["se lee bien dentro de las mazmorras"] = "reads fine inside dungeons"
M.EN["Los colores de las clases"] = "The class colours"
M.EN["Alfa compara solo los colores de las nueve clases con los que conoce."] = "Alfa compares the colours of the nine classes with the ones it knows, on its own."
M.EN["los nueve, como siempre"] = "all nine, as always"

-- 1.7.9 (la banda por rol)
M.EN["Acomodo en banda"] = "Raid layout"
M.EN["Cómo se ordena tu banda. Solo cambia la banda: solo y en grupo siguen igual."] = "How your raid is arranged. Only the raid changes: solo and party stay the same."
M.EN["Una columna por grupo"] = "One column per group"
M.EN["Compacto"] = "Compact"
M.EN["Por rol: tanques, sanadores y daño"] = "By role: tanks, healers, damage"
M.EN["A tu medida"] = "Your own way"
M.EN["Ver con 40"] = "Preview with 40"
M.EN["Tu banda quedó por rol."] = "Your raid is now sorted by role."
M.EN["Tu banda quedó compacta."] = "Your raid is now compact."
M.EN["Tu banda quedó con una columna por grupo."] = "Your raid now has one column per group."
M.EN["Tu banda se acomoda al salir de la pelea."] = "Your raid will be rearranged when the fight ends."
M.EN["Daño (por su clase)"] = "Damage (from class)"
M.EN["Ordenar tu banda por rol"] = "Sort your raid by role"
M.EN["Solo, en grupo y en banda recuerdan sus propias medidas y su orden: ajústalos estando ahí."] = "Solo, group and raid each remember their own sizes and order: adjust them while you're there."
M.EN["abre el acomodo de tu banda (también: rol, grupos, compacta, prueba)"] = "opens your raid layout (also: rol, grupos, compacta, prueba)"
