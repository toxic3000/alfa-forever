-- Alfa - Comodidades: los textos en inglés (el español es el idioma
-- principal y va escrito en el código). GPL-3.0.

local ADDON, M = ...

M.EN = {
	-- Comodidades.lua
	["Abrir las comodidades (minimapa, cuadro de información, probador…)"] = "Open the conveniences (minimap, tooltip, dressing room...)",

	-- Cuadro.lua
	["¡Tú!"] = "You!",
	["Objetivo:"] = "Target:",
	["Rango en tu hermandad:"] = "Guild rank:",

	-- Misiones.lua
	["esta misión"] = "this quest",
	["No entregué %s: pide oro o monedas. Entrégala tú si quieres."] = "Did not turn in %s: it asks for gold or currency. Turn it in yourself if you want to.",
	["No entregué %s: pide materiales de oficio. Entrégala tú si quieres."] = "Did not turn in %s: it asks for trade goods. Turn it in yourself if you want to.",

	-- Pagina.lua: Misiones
	["Aceptar y entregar todas las misiones"] = "Accept and turn in all quests",
	["También las que no son de la guía. No toma grises ni entrega las que piden oro, monedas o materiales; si hay varias recompensas, eliges tú. Mantén Mayús para hacerlo tú."] = "Also the ones outside your guide. It won't take grey quests or turn in those that ask for gold, currency or materials; if there are several rewards, you choose. Hold Shift to do it yourself.",
	["Misiones normales"] = "Regular quests",
	["Las que se hacen una sola vez."] = "The ones you do only once.",
	["Misiones diarias"] = "Daily quests",
	["Las que se repiten cada día."] = "The ones that repeat every day.",
	["Misiones semanales"] = "Weekly quests",
	["Las que se repiten cada semana."] = "The ones that repeat every week.",
	["Entregar las completadas"] = "Turn in completed quests",
	["Apagado, solo las acepta y la entrega la haces tú."] = "Off, it only accepts them and you turn them in.",

	-- Pagina.lua: Viajes
	["Mostrar la siguiente parada"] = "Show the next stop",
	["En un vuelo con escalas, el temporizador marca cada una en su línea y debajo dice cuál sigue y cuánto falta para llegar. Necesita el temporizador de vuelo encendido."] = "On a flight with stops, the timer marks each one on its line and says below which comes next and how long until you get there. Needs the flight timer on.",

	-- Pagina.lua: Minimapa
	["Mejorar el minimapa"] = "Enhance the minimap",
	["Enciende los cambios de abajo; cada uno se puede apagar por separado. Algunos addons acomodan sus botones al cuadrado la próxima vez que entres al juego."] = "Turn on the changes below; each one can be turned off on its own. Some addons fit their buttons to the square the next time you log in.",
	["Minimapa cuadrado"] = "Square minimap",
	["El minimapa pasa de redondo a cuadrado, con un borde fino. No se recomienda junto con girar el minimapa."] = "The minimap goes from round to square, with a thin border. Not recommended with a rotating minimap.",
	["Ocultar los botones de addons"] = "Hide addon buttons",
	["Los botones de otros addons alrededor del minimapa solo aparecen al pasar el ratón por encima. El de Alfa siempre queda a la vista."] = "Other addons' buttons around the minimap only show while the pointer is over it. Alfa's always stays in view.",
	["Ocultar el menú de addons"] = "Hide the addon menu",
	["El botón con el número de addons en la esquina del minimapa solo aparece al pasar el ratón por encima, como los demás botones."] = "The button with the number of addons in the corner of the minimap only shows when you hover over it, like the other buttons.",

	-- Pagina.lua: Interfaz
	["Colores de clase en los marcos"] = "Class colours on the frames",
	["Pinta del color de la clase el fondo del nombre en tu marco y en el del objetivo cuando es un jugador."] = "Paints the name background of your frame, and of the target's when it is a player, in the class colour.",
	["En tu marco"] = "On your frame",
	["Un fondo del color de tu clase bajo tu nombre."] = "A background in your class colour under your name.",
	["En el marco del objetivo"] = "On the target's frame",
	["Si tu objetivo es un jugador, su fondo toma el color de su clase en lugar del de su reacción."] = "When your target is a player, its background takes their class colour instead of their reaction's.",
	["Ocultar los grifos de la barra de acción"] = "Hide the action bar gryphons",
	["Quita los grifos de los lados de la barra principal. Edit Mode también tiene su propia opción para esto."] = "Removes the gryphons at the sides of the main bar. Edit Mode has its own setting for this too.",
	["Cuadro de información"] = "Tooltip",
	["Mejorar el cuadro de información"] = "Enhance the tooltip",
	["Enciende los cambios de abajo en el cuadro que sale al pasar el ratón por un personaje o criatura."] = "Turns on the changes below in the tooltip you get when the pointer is over a character or creature.",
	["Mostrar a quién apunta"] = "Show the unit's target",
	["Agrega una línea con el objetivo de esa unidad; si te tiene a ti, lo dice."] = "Adds a line with that unit's target; when it is you, it says so.",
	["Mostrar el rango de tu hermandad"] = "Show your guild's ranks",
	["Para alguien de tu hermandad, agrega su rango."] = "For someone in your guild, adds their rank.",
	["Ocultarlo en combate"] = "Hide it in combat",
	["En combate no aparece el cuadro de los personajes y criaturas del mundo (el de los marcos sí)."] = "In combat, the tooltip of characters and creatures in the world does not show (the unit frames' still does).",
	["Mostrarlo con Mayús"] = "Show it with Shift",
	["Con el cuadro oculto en combate, mantén presionado Mayús para verlo."] = "While the tooltip is hidden in combat, hold Shift to see it.",
	["Probador"] = "Dressing room",
	["Mejorar el probador"] = "Enhance the dressing room",
	["Enciende los cambios de abajo en el probador (Ctrl + clic en un objeto)."] = "Turns on the changes below in the dressing room (Ctrl-click an item).",
	["Botones de objetos"] = "Item buttons",
	["A los lados del modelo, un botón por ranura: un clic oculta esa pieza y otro la vuelve a poner."] = "At the sides of the model, a button per slot: one click hides that piece and another puts it back.",
	["Control de animación"] = "Animation control",
	["Abajo del modelo, elige lo que hace tu personaje (caminar, bailar, saludar…) y páusalo."] = "Under the model, choose what your character does (walk, dance, wave...) and pause it.",
	["Cámara"] = "Camera",
	["Alejar más la cámara"] = "Zoom the camera out further",
	["Lleva al máximo la distancia de la cámara (la de Opciones > Controles). Al apagarlo vuelve la que tenías."] = "Sets the camera distance (the one in Options > Controls) to its maximum. Turning it off brings yours back.",
	["Silenciar sonidos"] = "Mute sounds",
	["Voces de error"] = "Error speech",
	["Tu personaje deja de decir \"No tengo suficiente maná\", \"Eso todavía no está listo\" y parecidas. El texto rojo sigue."] = "Your character stops saying \"Not enough mana\", \"That isn't ready yet\" and the like. The red text stays.",
	["Saludos y diálogos de los PNJ"] = "NPC greetings and dialogue",
	["Los PNJ dejan de hablar al saludarte o al darte misiones. También calla las voces de error."] = "NPCs stop talking when they greet you or give you quests. It also mutes error speech.",
	["Sonidos de mascotas"] = "Pet sounds",
	["Calla los ruidos de las mascotas, como el bostezo de los gatos de cazador."] = "Mutes pet noises, such as hunter cats yawning.",
	["Sonidos de gestos"] = "Emote sounds",
	["Calla las voces de /bailar, /reír, /aplaudir y otros gestos."] = "Mutes the voices of /dance, /laugh, /applaud and other emotes.",
	["Tu lista de sonidos"] = "Your sound list",
	-- 1.3.6
	["Para quien sabe el número de un sonido del juego: /alfa silenciar <número> lo calla y /alfa silenciar quitar <número> lo devuelve."] = "For those who know a game sound's number: /alfa silenciar <number> mutes it and /alfa silenciar quitar <number> brings it back.",
	["Ver tu lista"] = "Show your list",

	-- Probador.lua
	["Cabeza"] = "Head", ["Hombros"] = "Shoulder", ["Espalda"] = "Back", ["Pecho"] = "Chest",
	["Camisa"] = "Shirt", ["Tabardo"] = "Tabard", ["Muñecas"] = "Wrist", ["Manos"] = "Hands",
	["Cintura"] = "Waist", ["Piernas"] = "Legs", ["Pies"] = "Feet", ["Mano principal"] = "Main Hand",
	["Mano secundaria"] = "Off Hand", ["A distancia"] = "Ranged",
	["Quieto"] = "Stand", ["Caminar"] = "Walk", ["Correr"] = "Run", ["Hablar"] = "Talk",
	["Reverencia"] = "Bow", ["Saludar"] = "Wave", ["Vitorear"] = "Cheer", ["Bailar"] = "Dance",
	["Reír"] = "Laugh", ["Dormir"] = "Sleep", ["Rugir"] = "Roar", ["Arrodillarse"] = "Kneel",
	["Llorar"] = "Cry", ["Aplaudir"] = "Applaud", ["Músculos"] = "Flex", ["Señalar"] = "Point",
	["Oculto en el modelo."] = "Hidden on the model.",
	["Clic: volver a ponerlo."] = "Click: put it back on.",
	["Clic: ocultarlo en el modelo."] = "Click: hide it on the model.",
	["El modelo no lleva nada aquí."] = "The model wears nothing here.",
	["Reanudar"] = "Resume",
	["Pausa"] = "Pause",
	["Animación anterior"] = "Previous animation",
	["Animación siguiente"] = "Next animation",

	-- Sonidos.lua
	["Tu lista de sonidos está vacía. Agrega uno con /alfa silenciar <número>."] = "Your sound list is empty. Add one with /alfa silenciar <number>.",
	["Sonidos en tu lista (%d): %s"] = "Sounds on your list (%d): %s",
	["Tu lista de sonidos quedó vacía."] = "Your sound list is now empty.",
	["Uso: /alfa silenciar <número>, /alfa silenciar quitar <número>, /alfa silenciar borrar."] = "Usage: /alfa silenciar <number>, /alfa silenciar quitar <number>, /alfa silenciar borrar.",
	["Se quitó el sonido %d de tu lista."] = "Removed sound %d from your list.",
	["Se agregó el sonido %d a tu lista."] = "Added sound %d to your list.",
	-- 1.3.6
	["Silenciar un sonido del juego por su número"] = "Mute a game sound by its number",

	-- Vuelo.lua
	["Escalas:"] = "Stops:",
	["Siguiente parada:"] = "Next stop:",

	-- Pagina.lua
	["Tienes encendido «solo las misiones de mi ruta»: solo acepta las de tu ruta."] = "You have \"only my route's quests\" on: it only accepts your route's quests.",
	["Misiones"] = "Quests",
	["Viajes"] = "Travel",
	["Minimapa"] = "Minimap",
	["Marcos y barra"] = "Frames and action bar",
	["Enciende las comodidades recomendadas"] = "Turn on the recommended conveniences",
	["Colores de clase en los marcos, un cuadro de información más útil, el probador mejorado, la siguiente parada en los vuelos y sin voces de error. Cada una se apaga abajo cuando quieras."] = "Class colours on the frames, a more useful tooltip, the improved dressing room, the next stop on flights and no error voices. Each one can be turned off below whenever you like.",
	["%d de %d encendidas"] = "%d of %d on",
	["Encender las recomendadas"] = "Turn on the recommended ones",
	["Tus comodidades están listas"] = "Your conveniences are ready",
	["Tienes %d encendidas. Abajo está cada una, con lo que hace, por si quieres cambiar algo."] = "You have %d on. Each one is below, with what it does, in case you want to change something.",
	["Listo [estado]"] = "Ready",
	["Ayudas automáticas"] = "Automatic help",
	["Lo pequeño que hace el juego más cómodo: misiones, vuelos, minimapa, chat y barras con el estilo de Alfa, marcos, cuadro de información, probador, cámara y sonidos."] = "The small things that make the game more comfortable: quests, flights, minimap, chat and bars in Alfa's style, frames, tooltip, dressing room, camera and sounds.",
	-- 1.3.6
	["Tu lista de sonidos está apagada"] = "Your sound list is off",
	["Mientras esté apagada, los sonidos de tu lista se siguen oyendo."] = "While it's off, the sounds on your list can still be heard.",
	["Encenderla"] = "Turn it on",

	-- Estilo.lua
	["Igual que Alfa"] = "Same as Alfa",

	-- Pagina.lua: Estilo del chat, del minimapa y de las barras
	["«Igual que Alfa» sigue el estilo de Ajustes > Apariencia y cambia con él."] = "\"Same as Alfa\" follows the style in Settings > Appearance and changes with it.",
	["Estilo"] = "Style",
	["Estilo del chat"] = "Chat style",
	["Dar al chat el estilo de Alfa"] = "Give the chat Alfa's style",
	["Las ventanas de chat, sus pestañas y la caja para escribir toman el estilo que elijas abajo y cambian con él. Al apagarlo vuelve el chat de siempre, al momento."] = "Chat windows, their tabs and the typing box take the style you pick below and change with it. Turn it off and the usual chat comes back right away.",
	["Opacidad del fondo"] = "Background opacity",
	["Cuánto se ve el fondo de las ventanas de chat; en cero solo queda el borde."] = "How visible the chat windows' background is; at zero only the border remains.",
	["Pestañas con el estilo"] = "Styled tabs",
	["Las pestañas toman la letra y los colores del estilo; la elegida lleva la línea de acento. En Clásico WoW quedan las del juego."] = "The tabs take the style's font and colours; the selected one gets the accent line. In Classic WoW the game's own tabs stay.",
	["Caja para escribir con el estilo"] = "Styled edit box",
	["La caja donde escribes toma el estilo, con el borde de acento mientras escribes. En Clásico WoW queda la del juego."] = "The box you type in takes the style, with the accent border while you type. In Classic WoW the game's own box stays.",
	["Letra del estilo"] = "Style font",
	["El chat usa la letra de Alfa (la de Ajustes > Apariencia). El tamaño se sigue cambiando en el menú de la pestaña."] = "The chat uses Alfa's font (the one in Settings > Appearance). The size is still changed from the tab's menu.",
	["Ocultar los botones del chat"] = "Hide the chat buttons",
	["Quita la columna de botones junto al chat (menú, canales y voz). Los comandos como /s, /g o /canal siguen igual."] = "Removes the column of buttons next to the chat (menu, channels and voice). Commands such as /s, /g or /channel still work.",
	["Estilo del minimapa"] = "Minimap style",
	["Dar al minimapa el estilo de Alfa"] = "Give the minimap Alfa's style",
	["El borde del minimapa, redondo o cuadrado («Minimapa cuadrado», arriba), y la barra con la zona y la hora toman el estilo que elijas, como la ventana del mapa. Al apagarlo vuelve el de siempre."] = "The minimap's border, round or square (\"Square minimap\", above), and the bar with the zone and the time take the style you choose, like the map window. Turning it off brings back the usual one.",
	["Barra de la zona con el estilo"] = "Styled zone bar",
	["La barra con el nombre de la zona y la hora toma los colores y la letra del estilo. Los botones de rastreo, calendario y correo quedan como siempre."] = "The bar with the zone name and the time takes the style's colours and font. The tracking, calendar and mail buttons stay as usual.",
	["Estilo de las barras"] = "Bars style",
	["Dar a las barras el estilo de Alfa"] = "Give the bars Alfa's style",
	["La barra de acción, las barras extra, la de experiencia, el menú y las bolsas toman el estilo que elijas. Solo cambia su aspecto, fuera de combate; al apagarlo vuelven las del juego."] = "The action bar, the extra bars, the experience bar, the menu and the bags take the style you choose. Only their look changes, out of combat; turning it off brings back the game's own.",
	["Botones con el estilo"] = "Styled buttons",
	["Cada botón de acción con el borde y el fondo del estilo, el ícono cuadrado y la letra de Alfa en la tecla y la cuenta."] = "Each action button with the style's border and background, a square icon and Alfa's font on the key and the count.",
	["Grifos"] = "Gryphons",
	["Como están"] = "As they are",
	["Del color del estilo"] = "In the style's colour",
	["Ocultos"] = "Hidden",
	["Los grifos (o dragones) a los lados de la barra principal."] = "The gryphons (or wyverns) at the sides of the main bar.",
	["Experiencia y reputación"] = "Experience and reputation",
	["El marco de las barras de experiencia y reputación; el relleno conserva sus colores."] = "The frame of the experience and reputation bars; the fill keeps its colours.",
	["Menú y bolsas"] = "Menu and bags",
	["El marco del menú del juego y de las bolsas, abajo a la derecha."] = "The frame of the game menu and the bags, at the bottom right.",
	["Más en Calidad de vida"] = "More in Quality of Life",

	-- Formas.lua: la barra de una forma vacía
	["Felino"] = "Cat",
	["Acecho"] = "Prowl",
	["Oso"] = "Bear",
	["Lechúcico"] = "Moonkin",
	["Actitud de batalla"] = "Battle Stance",
	["Actitud defensiva"] = "Defensive Stance",
	["Actitud rabiosa"] = "Berserker Stance",
	["Sigilo"] = "Stealth",
	["Tu barra se llena al salir de combate."] = "Your bar will be filled when combat ends.",
	["Suelta lo que tienes en el cursor y vuelve a intentarlo."] = "Drop what you have on the cursor and try again.",
	["No encontré habilidades de %s que ya sepas. Arrástralas desde tu libro de hechizos con la forma puesta."] = "I found no %s abilities you already know. Drag them from your spellbook while in that form.",
	["Listo: 1 habilidad nueva en tu barra de %s."] = "Done: 1 new ability on your %s bar.",
	["Listo: %d habilidades nuevas en tu barra de %s."] = "Done: %d new abilities on your %s bar.",
	["Tu barra de %s está vacía"] = "Your %s bar is empty",
	["Al cambiar de forma, el juego usa otra barra y la de esta forma está vacía: por eso parece que desaparece. Alfa puede llenarla con las habilidades de esa forma que ya sabes."] = "When you change form, the game uses another bar, and this form's is empty: that's why it seems to vanish. Alfa can fill it with the abilities of that form you already know.",
	["Llenar mi barra"] = "Fill my bar",
	["Avisar si la barra de una forma está vacía"] = "Warn me if a form's bar is empty",
	["Al cambiar de forma o de actitud, el juego usa otra barra. Si está vacía, Alfa te avisa una vez y puede llenarla con sus habilidades, fuera de combate y sin tocar lo que ya tienes."] = "When you change form or stance, the game uses another bar. If it's empty, Alfa tells you once and can fill it with that form's abilities, out of combat and without touching what's there.",
	-- 1.2.0
	["Todas las misiones"] = "All quests",
	["Misiones automáticas"] = "Quest automation",
	-- 1.3.6
	["Detalles que hacen el juego más cómodo"] = "Little touches that make the game more comfortable",
	["Los grifos (o dragones) a los lados de la barra principal. «Del color del estilo» necesita el estilo de las barras; «Ocultos» funciona siempre."] = "The gryphons (or wyverns) on the sides of the main bar. \"In the style's color\" needs the bars style; \"Hidden\" always works.",
	-- 1.2.8: la recompensa recomendada
	["Alfa te recomienda: %s"] = "Alfa recommends: %s",
	["Es una mejora para ti."] = "It's an upgrade for you.",
	["Es la que más vale al venderla."] = "It's the one worth the most to sell.",
	["la opción %d"] = "option %d",
	["Recompensas"] = "Rewards",
	["Marcar la mejor recompensa para ti"] = "Mark the best reward for you",
	["Una huella sobre la mejor para tu clase (o la que más vale al venderla) y «Alfa te recomienda». Nunca elige por ti."] = "A paw print on the best one for your class (or the one worth the most to sell) and \"Alfa recommends\". It never picks for you.",

	-- 1.3.7: la bitácora llena (Misiones.lua, Pagina.lua)
	["Tu bitácora de misiones está llena: no tomé misiones nuevas. Entrega o abandona alguna y tómalas tú."] = "Your quest log is full: I did not take new quests. Turn in or abandon one and take them yourself.",
	["Con la bitácora llena, no aceptar y avisar"] = "With a full quest log, don't accept and let me know",
	["Con tu bitácora de misiones llena, Alfa no intenta aceptar misiones solas (el juego daría un error rojo): te avisa una vez. Entregar sigue igual."] = "With your quest log full, Alfa does not try to accept quests on its own (the game would show a red error): it tells you once. Turning in works as always.",

	-- 1.3.7: la barra de información (Info.lua)
	["Rendimiento"] = "Performance",
	["fps"] = "fps",
	["ms"] = "ms",
	["Cuadros por segundo y la latencia con el mundo. Clic: Paisaje y gráficos, para ganar fluidez."] = "Frames per second and your latency to the world. Click: Scenery and graphics, to run smoother.",
	["Oro de esta sesión"] = "Gold this session",
	["Oro"] = "Gold",
	["Ganaste %s en %s."] = "You earned %s in %s.",
	["Gastaste %s en %s."] = "You spent %s in %s.",
	["Clic: abre Inicio."] = "Click: opens Home.",
	["Durabilidad"] = "Durability",
	["Equipo"] = "Gear",
	["La pieza más gastada de lo que llevas puesto. Con poca, toca reparar. Clic: abre Inicio."] = "The most worn piece you are wearing. When it is low, time to repair. Click: opens Home.",
	["Bolsas"] = "Bags",
	["%d casilla libre en tus bolsas."] = "%d free slot in your bags.",
	["%d casillas libres en tus bolsas."] = "%d free slots in your bags.",
	["Clic: abre Bolsas."] = "Click: opens Bags.",
	["Experiencia por hora"] = "Experience per hour",
	["XP/h"] = "XP/h",
	["A tu ritmo de esta sesión: %s de experiencia por hora."] = "At your pace this session: %s experience per hour.",
	["Se calcula tras unos minutos de juego."] = "It is worked out after a few minutes of play.",
	["Clic: abre Ruta."] = "Click: opens Route.",
	["Hora"] = "Time",
	["La hora de tu computadora. Clic: abre Inicio."] = "Your computer's time. Click: opens Home.",
	["La barra de información"] = "The info bar",

	-- 1.3.7: las recargas (Recargas.lua)
	["%dh [recarga]"] = "%dh",
	["%dm [recarga]"] = "%dm",

	-- 1.3.7: tu chat (Charla.lua)
	["Alfa escondió un mensaje de spam de tu chat. Para ver lo filtrado: /alfa filtrado."] = "Alfa hid a spam message from your chat. To see what was filtered: /alfa filtrado.",
	["Ya está seleccionado: cópialo con Ctrl+C y luego presiona Esc. Nada se envía."] = "It is already selected: copy it with Ctrl+C, then press Esc. Nothing is sent.",
	["Copiar la dirección"] = "Copy the address",
	["Esta ventana de chat no tiene líneas para copiar."] = "This chat window has no lines to copy.",
	["Copiar del chat"] = "Copy from chat",
	["Tú"] = "You",
	["Tus susurros con %s"] = "Your whispers with %s",
	["Solo tú ves esto. Cópialo con Ctrl+C; Esc para cerrar."] = "Only you see this. Copy it with Ctrl+C; Esc to close.",
	["Todavía no hay susurros guardados. Se guardan mientras «Susurros a la vista» está encendido."] = "No whispers saved yet. They are saved while \"Whispers at a glance\" is on.",
	["%d línea"] = "%d line",
	["%d líneas"] = "%d lines",
	["El filtro de spam no ha escondido nada en esta sesión."] = "The spam filter has not hidden anything this session.",
	["venta de oro"] = "gold selling",
	["repetido"] = "repeated",
	["Lo que escondió el filtro de spam"] = "What the spam filter hid",
	["Solo esta sesión, lo más nuevo arriba. Nada se borró del juego: solo no salió en tu chat."] = "This session only, newest on top. Nothing was deleted from the game: it just did not show in your chat.",
	["copia las últimas líneas de tu chat (nada se envía)"] = "copies the last lines of your chat (nothing is sent)",
	["No hay susurros guardados con %s."] = "No whispers saved with %s.",
	["tus susurros guardados, por persona"] = "your saved whispers, by person",
	["lo que escondió el filtro de spam"] = "what the spam filter hid",

	-- 1.3.7: el ID en el cuadro (Ids.lua)
	["ID de PNJ"] = "NPC ID",
	["ID de objeto"] = "Item ID",
	["ID de hechizo"] = "Spell ID",
	["ID de misión"] = "Quest ID",

	-- 1.3.7: la página (Pagina.lua)
	["Barra de información"] = "Info bar",
	["Mostrar la barra de información"] = "Show the info bar",
	["Una franja chica con tus cuadros por segundo, latencia, oro de la sesión, durabilidad, bolsas, experiencia por hora y la hora. Un clic en cada dato abre su página. Arrástrala a donde quieras."] = "A small strip with your frame rate, latency, gold this session, durability, bags, experience per hour and the time. Click any of them to open its page. Drag it anywhere.",
	["Moverla"] = "Move it",
	["Probar la barra de información"] = "Try the info bar",
	["Tu chat"] = "Your chat",
	["La hora en cada línea"] = "The time on every line",
	["Cada mensaje de tu chat empieza con la hora a la que llegó. Solo lo ves tú."] = "Every message in your chat starts with the time it arrived. Only you see it.",
	["Nombres con el color de su clase"] = "Names in their class color",
	["En tu chat, el nombre de cada jugador sale del color de su clase. Al apagarlo vuelve como lo tenías."] = "In your chat, each player's name shows in their class color. Turning it off puts it back the way you had it.",
	["Las direcciones (http, www, discord.gg) se vuelven un enlace: un clic abre un cuadro para copiarla. Otro botón copia las últimas líneas del chat (/alfa copiar). Nada se envía."] = "Addresses (http, www, discord.gg) become a link: click to open a box and copy it. Another button copies the last chat lines (/alfa copiar). Nothing is sent.",
	["Susurros a la vista"] = "Whispers at a glance",
	["Guarda tus susurros por persona para leerlos después (/alfa susurros). Solo en tu computadora; Alfa nunca responde por ti."] = "Saves your whispers by person to read later (/alfa susurros). Only on your computer; Alfa never replies for you.",
	["Ver"] = "View",
	["Sonido al llegarte uno"] = "Sound when one arrives",
	["Un sonido de Alfa, distinto al del juego, cuando alguien te susurra (una vez cada pocos segundos por persona)."] = "An Alfa sound, different from the game's, when someone whispers you (once every few seconds per person).",
	["Filtro de spam"] = "Spam filter",
	["La venta de oro no sale en tu chat. Nunca se filtra a tus amigos, tu hermandad ni tu grupo. Lo escondido se puede ver (/alfa filtrado)."] = "Gold selling does not show in your chat. Your friends, guild and group are never filtered. What was hidden can be seen (/alfa filtrado).",
	["Ver lo filtrado"] = "See filtered",
	["También los mensajes repetidos"] = "Repeated messages too",
	["En los canales, la misma persona con el mismo mensaje en menos de un minuto sale una sola vez."] = "In channels, the same person with the same message within a minute shows only once.",
	["Recargas"] = "Cooldowns",
	["Números en las recargas"] = "Cooldown numbers",
	["Sobre cada botón de tus barras que espera su recarga, cuánto le falta en grande. Usa los números del juego con la letra de Alfa, así siguen en mazmorras."] = "On every action button waiting for its cooldown, how long is left, in big numbers. It uses the game's own numbers with Alfa's font, so they keep working in dungeons.",
	["Color según lo que falta"] = "Color by time left",
	["Amarillo los últimos 10 segundos y rojo los últimos 3."] = "Yellow for the last 10 seconds and red for the last 3.",
	["Destello al quedar lista"] = "Flash when ready",
	["El botón brilla un momento cuando la habilidad vuelve a estar lista (no con la recarga global)."] = "The button flashes for a moment when the ability is ready again (not for the global cooldown).",
	["Ver el ID con Mayús"] = "Show the ID with Shift",
	["Con Mayús presionada, el cuadro de un objeto, hechizo, PNJ o misión dice su número (ID), útil para reportar un error."] = "Holding Shift, the tooltip of an item, spell, NPC or quest shows its number (ID), handy for reporting a bug.",
	["Verlo siempre"] = "Always show it",
	["El ID sale siempre, sin presionar Mayús."] = "The ID always shows, without holding Shift.",

	-- 1.4.2: tu gente (Conexiones, Pedido, Pendientes, Flechas, CopiarNombre, Cuadro)
	["Invitar"] = "Invite",
	["nivel %d"] = "level %d",
	["Invitación enviada a %s."] = "Invite sent to %s.",
	["%s te pidió que lo invites, pero tu grupo está lleno."] = "%s asked you for an invite, but your group is full.",
	["%s te pidió que lo invites, pero no eres líder del grupo."] = "%s asked you for an invite, but you are not the group leader.",
	["Invité a %s a tu grupo: te lo pidió por susurro."] = "Invited %s to your group: they asked in a whisper.",
	["Te escribieron mientras peleabas"] = "Someone wrote to you while you were fighting",
	["y %d más"] = "and %d more",
	["Te escribieron mientras no estabas"] = "Someone wrote to you while you were away",
	["Responder a %s"] = "Reply to %s",
	["Ver todos"] = "See all",
	["Copiar el nombre"] = "Copy name",
	["Ya está seleccionado: cópialo con Ctrl+C y pégalo donde quieras con Ctrl+V. Esc para cerrar."] = "It's already selected: copy it with Ctrl+C and paste it anywhere with Ctrl+V. Esc to close.",
	["Tu amigo"] = "Your friend",
	["Tu amigo de Battle.net"] = "Your Battle.net friend",
	["Lo que escribiste antes, con las flechas"] = "Your earlier messages, with the arrow keys",
	["Mientras escribes en el chat, la flecha hacia arriba trae lo último que escribiste (sin Alt), y las de los lados mueven el cursor en vez de girar a tu personaje."] = "While typing in chat, the up arrow brings back what you last wrote (no Alt needed), and the side arrows move the cursor instead of turning your character.",
	["«Copiar el nombre» en el clic derecho"] = "\"Copy name\" on right-click",
	["Clic derecho en un jugador (su retrato, su nombre en el chat, tu grupo o tu hermandad) y «Copiar el nombre»: te lo deja listo para pegar, con todo y acentos."] = "Right-click a player (their portrait, their name in chat, your group or your guild) and \"Copy name\": it's ready to paste, accents and all.",
	["Tu gente"] = "Your people",
	["Quién se conecta y dónde anda"] = "Who logs in and where they are",
	["Cuando un amigo o alguien de tu hermandad se conecta, la línea de tu chat dice también su clase, su nivel, su zona y la nota que le pusiste."] = "When a friend or guild member logs in, the chat line also shows their class, level, zone and the note you gave them.",
	["Con «Invitar» a un clic"] = "With a one-click \"Invite\"",
	["Al final de esa línea, «[Invitar]»: un clic y le llega la invitación a tu grupo."] = "At the end of that line, \"[Invite]\": one click and they get your group invite.",
	["Invitar a quien te pide «inv»"] = "Invite whoever asks \"inv\"",
	["Si un amigo o alguien de tu hermandad te susurra solo «inv» (o «invítame», «invite»…), Alfa lo invita a tu grupo. No le contesta nada; en tu chat te dice lo que hizo."] = "If a friend or guild member whispers you just \"inv\" (or \"invite\", \"invite me\"…), Alfa invites them to your group. It never replies to them; your chat tells you what it did.",
	["También a quien no conoces"] = "Strangers too",
	["Invita a cualquiera que te pida «inv», no solo a tus amigos y tu hermandad. Útil cuando armas grupo en el canal."] = "Invites anyone who asks \"inv\", not just your friends and guild. Handy when you build a group in a channel.",
	["Lo que te escribieron mientras peleabas"] = "What people wrote while you were fighting",
	["Si te susurran en plena pelea o mientras estás ausente, al terminar un aviso te dice quién y qué, con «Responder» a un clic (lo envías tú)."] = "If someone whispers you mid-fight or while you are away, afterwards a notice tells you who and what, with a one-click \"Reply\" (you send it yourself).",
	["Mostrar si es tu amigo"] = "Show if they are your friend",
	["Para tus amigos, «Tu amigo» y la nota que le pusiste; también para tus amigos de Battle.net."] = "For your friends, \"Your friend\" and the note you gave them; Battle.net friends too.",
}

-- 1.4.3 (uxa): mejoras de experiencia
M.EN["Escuchar"] = "Listen"

-- 1.4.8 (paquete E)
M.EN["No te alcanza para reparar (%s)."] = "You don't have enough to repair (%s)."
M.EN["Reparé tu equipo por %s, primero con el banco de la hermandad."] = "Repaired your gear for %s, guild bank first."
M.EN["Reparé tu equipo por %s."] = "Repaired your gear for %s."
M.EN["Vendí %d cosa que no te servía por %s."] = "Sold %d thing you didn't need for %s."
M.EN["Vendí %d cosas que no te servían por %s."] = "Sold %d things you didn't need for %s."
M.EN["El objeto %d"] = "Item %d"
M.EN["%s ahora es basura: lo vendo con lo gris al hablar con un comerciante."] = "%s is junk now: I sell it with the greys when you talk to a merchant."
M.EN["%s ahora se guarda: Alfa nunca lo vende ni lo tira."] = "%s is kept now: Alfa never sells or deletes it."
M.EN["%s ya no tiene marca."] = "%s has no mark anymore."
M.EN["Marcado como basura"] = "Marked as junk"
M.EN["Marcado para guardar"] = "Marked to keep"
M.EN["Acepté la invocación de %s a %s."] = "Accepted a summon from %s to %s."
M.EN["Acepté la invocación."] = "Accepted a summon."
M.EN["Acepté la resurrección de %s."] = "Accepted a resurrection from %s."
M.EN["Entré al grupo de %s."] = "Joined %s's group."
M.EN["Rechacé la invitación al grupo de %s."] = "Declined a group invitation from %s."
M.EN["Rechacé la invitación a %s."] = "Declined an invitation to %s."
M.EN["Rechacé el duelo de %s."] = "Declined a duel from %s."
M.EN["Rechacé un duelo."] = "Declined a duel."
M.EN["No tomé %s: te da un objeto y tus bolsas están llenas. Haz espacio y tómala tú."] = "I didn't take %s: it gives you an item and your bags are full. Make room and take it yourself."
M.EN["«%s» lleva tiempo: tienes %s para terminarla."] = "«%s» is timed: you have %s to finish it."

-- 1.5.0 (paquete 4): las comodidades de la guía y el equipo, sin el motor
M.EN["Mayús y arrastra para moverlos."] = "Shift-drag to move them."
M.EN["Arrastra para moverlos."] = "Drag to move them."
M.EN["Apuntar a lo que pide el paso"] = "Target what the step asks for"
M.EN["Otro clic: el siguiente nombre."] = "Click again: the next name."
M.EN["Apuntar al raro"] = "Target the rare"
M.EN["Apuntando a: %s"] = "Targeting: %s"
M.EN["Compré %d %s por %s."] = "Bought %d %s for %s."
M.EN["Te dejé %d %s (%s) para que lo compres tú."] = "Left %d %s (%s) for you to buy."
M.EN["No te alcanza para comprar %d %s (%s)."] = "Not enough money to buy %d %s (%s)."
M.EN["Reponer"] = "Restock"
M.EN["Reponer (%s)"] = "Restock (%s)"
M.EN["Bebida"] = "Drinks"
M.EN["Comida"] = "Food"
M.EN["Munición"] = "Ammunition"
M.EN["Reponer: %s hasta %d"] = "Restock: %s up to %d"
M.EN["Nada que reponer. Escribe: /alfa restock <objeto> <cantidad>."] = "Nothing to restock. Type: /alfa restock <item> <amount>."
M.EN["Así: /alfa restock [bebida|comida|munición|<objeto>] <cantidad>"] = "Like this: /alfa restock [drink|food|ammo|<item>] <amount>"
M.EN["Reponer: ya no repongo %s"] = "Restock: no longer restocking %s"
M.EN["Lo que repones en el comerciante: bebida, comida, munición o un objeto"] = "What you restock at merchants: drink, food, ammo or an item"
M.EN["Tu piedra de hogar quedó en %s."] = "Your Hearthstone is now bound to %s."
M.EN["Tu piedra de hogar quedó en esta posada."] = "Your Hearthstone is now bound to this inn."
M.EN["Nivel %d"] = "Level %d"
M.EN["Nivel %d (%.1f %%)"] = "Level %d (%.1f %%)"
M.EN["%s XP/h"] = "%s XP/h"
M.EN["%s para subir"] = "%s to level"
M.EN["%d muerte"] = "%d kill"
M.EN["%d muertes"] = "%d kills"
M.EN["descanso %s"] = "rested %s"
M.EN["La cuenta de experiencia está apagada (Ajustes > Ayudas automáticas)."] = "The experience counter is off (Settings > Automatic help)."
M.EN["Por ahora la cuenta de experiencia la lleva la ventana de la guía."] = "For now the guide window keeps the XP count."
M.EN["Sesión: %s XP en %s (%s XP/h), %s, %s"] = "Session: %s XP in %s (%s XP/h), %s, %s"
M.EN["%d misión"] = "%d quest"
M.EN["%d misiones"] = "%d quests"
M.EN["Nivel %d: %s, %s, %s%s"] = "Level %d: %s, %s, %s%s"
M.EN[" (a medias)"] = " (partial)"
M.EN["XP por hora, cuánto falta para subir y lo que tomó cada nivel"] = "XP per hour, time to level and how long each level took"
M.EN["Guía: %d %% de este nivel"] = "Guide: %d %% of this level"
M.EN["Guía: %d (%d %%)"] = "Guide: %d (%d %%)"
M.EN["Guía: %d"] = "Guide: %d"
M.EN["Guía: %d (%d niveles)"] = "Guide: %d (%d levels)"
M.EN["Descanso reforzado: activo"] = "Boosted Rest: on"
M.EN["Descanso reforzado: %s"] = "Boosted Rest: %s"
M.EN["Descanso reforzado: no"] = "Boosted Rest: off"
M.EN["Saco de dormir listo"] = "Sleeping bag ready"
M.EN["Saco de dormir: %s"] = "Sleeping bag: %s"
M.EN["Corre a %s, tu cuerpo está adentro: %s (~%s)."] = "Run back to %s, your corpse is inside: %s (~%s)."
M.EN["Corre a tu cuerpo: %s (~%s). Con el ángel te tocarían %s de mareo."] = "Run back to your corpse: %s (~%s). The Spirit Healer would cost %s of resurrection sickness."
M.EN["Corre a tu cuerpo: %s (~%s)."] = "Run back to your corpse: %s (~%s)."
M.EN["Revive con el ángel (%s): a tu nivel no hay mareo."] = "Resurrect at the Spirit Healer (%s): no resurrection sickness at your level."
M.EN["Revive con el ángel (%s): tu cuerpo está a %s, más que %s de mareo."] = "Resurrect at the Spirit Healer (%s): your corpse is %s away, longer than %s of sickness."
M.EN["Revive con el ángel (%s)."] = "Resurrect at the Spirit Healer (%s)."
M.EN["%s (tu cuerpo está adentro)"] = "%s (your corpse is inside)"
M.EN["Tu cuerpo"] = "Your corpse"
M.EN["Espíritu sanador"] = "Spirit Healer"
M.EN["la mazmorra"] = "the dungeon"
M.EN["Ruta: vuela a %s."] = "Route: fly to %s."
M.EN["No te alcanza para volar a %s: cuesta %s."] = "Not enough money to fly to %s: it costs %s."
M.EN["mejora (ranura vacía)"] = "upgrade (empty slot)"
M.EN["igual a lo que llevas"] = "same as equipped"
M.EN["mejor"] = "upgrade"
M.EN["peor"] = "downgrade"
M.EN["desde el nivel %d"] = "from level %d"
M.EN["Misión %d"] = "Quest %d"
M.EN["La mejor elección"] = "Best pick"
M.EN["Conviene más"] = "Better pick"
M.EN["Te puse %s (%s)."] = "Wearing %s (%s)."
M.EN["Te puse %s."] = "Wearing %s."
M.EN["No tomé %s: tomarla cierra para siempre %s. Tómala tú si es la que quieres."] = "I didn't take %s: taking it closes %s for good. Take it yourself if it's the one you want."
M.EN["Uno nuevo en cada clic"] = "A new one each click"
M.EN["No"] = "Off"
M.EN["Botones"] = "Buttons"
M.EN["Botones de acción"] = "Action buttons"
M.EN["Botón del objeto de misión"] = "Quest item button"
M.EN["Un botón con el objeto que pide el paso, con su cuenta, su recarga y si estás a su alcance. Puedes ponerle tecla."] = "A button with the item the step asks for, with its count, cooldown and range. You can bind a key to it."
M.EN["Botón para apuntar"] = "Target button"
M.EN["Apunta a los bichos del paso por su nombre o, si no hay, a sus PNJ. Cada clic pasa al siguiente nombre. Puedes ponerle tecla."] = "Targets the step's mobs by name or, if there are none, its NPCs. Each click moves to the next name. You can bind a key to it."
M.EN["Ver a quién apunta"] = "Show who it targets"
M.EN["El nombre junto al botón, del color de lo que es: verde un PNJ, rojo un bicho."] = "The name beside the button, in its kind's color: green for an NPC, red for a mob."
M.EN["Decir los nombres en el chat"] = "Name new targets in chat"
M.EN["Cuando cambian los nombres del botón, una línea en tu chat. Solo tú la ves."] = "When the button's names change, one line in your chat. Only you see it."
M.EN["Botón de raros"] = "Rare button"
M.EN["Un botón que apunta al raro que Alfa vio cerca, hasta que muere o se aleja. Puedes ponerle tecla."] = "A button that targets a rare Alfa spotted nearby, until it dies or is out of sight. You can bind a key to it."
M.EN["Botón de la piedra de hogar"] = "Hearthstone button"
M.EN["Tu piedra de hogar mientras la guía dice volver con ella. Puedes ponerle tecla."] = "Your Hearthstone while the guide says to hearth. You can bind a key to it."
M.EN["Marcar a quien apuntan"] = "Mark what they target"
M.EN["El botón para apuntar y la tecla del paso le ponen un ícono de banda. En un grupo que no diriges, solo a quien no tiene uno."] = "The target button and the step key put a raid icon on it. In a party you don't lead, only on one without an icon."
M.EN["Señalar a quien apuntan"] = "Ping what they target"
M.EN["Le hacen una señal para que tu grupo lo vea. Nunca en una banda en la que no mandas."] = "They ping it so your group sees it. Never in a raid you don't lead or assist."
M.EN["Ícono en los bichos"] = "Icon on mobs"
M.EN["Ícono en los PNJ"] = "Icon on NPCs"
M.EN["Tamaño de los botones"] = "Button size"
M.EN["Dónde va el nombre"] = "Where the name goes"
M.EN["Derecha"] = "Right"
M.EN["Izquierda"] = "Left"
M.EN["Arriba"] = "Above"
M.EN["Abajo"] = "Below"
M.EN["Restablecer"] = "Reset"
M.EN["Los botones a su lugar"] = "Buttons back in place"
M.EN["Vuelven a su lugar de siempre."] = "They go back to their usual spot."
M.EN["Recompensas y equipo"] = "Rewards & gear"
M.EN["Recompensas de misión"] = "Quest rewards"
M.EN["Marcar las recompensas"] = "Mark quest rewards"
M.EN["Una flecha verde en cada mejora, un marco en la que conviene y una moneda en la que más vale al venderla."] = "A green arrow on each upgrade, a frame on the one to take and a coin on the one that sells for most."
M.EN["Tomar la mejor recompensa"] = "Take the best reward"
M.EN["La elige por ti al entregar. Mantén Mayús para elegir tú."] = "Chooses it for you when you turn in. Hold Shift to choose yourself."
M.EN["Ponerme las recompensas que son mejora"] = "Wear reward upgrades"
M.EN["Lo que te da una entrega y es mejor que lo tuyo se pone en cuanto llega a tus bolsas, fuera de combate. Mayús al entregar: nada."] = "What a turn-in gives you that beats yours goes on once it reaches your bags, out of combat. Shift at the turn-in: nothing."
M.EN["Ofrecerme piezas mejores"] = "Offer gear upgrades"
M.EN["Si una pieza de botín o de un comerciante es mejor, Alfa te la ofrece. Nada se pone sin tu clic."] = "If gear from loot or a merchant is better, Alfa offers it. Nothing goes on without your click."
M.EN["Maestros de vuelo"] = "Flight masters"
M.EN["Abrir el mapa de vuelo"] = "Open the flight map"
M.EN["Al hablar con un maestro de vuelo se abre el mapa. Mayús: la charla."] = "Talking to a flight master opens the map. Shift: the gossip."
M.EN["Marcar el destino de la ruta"] = "Mark the route's destination"
M.EN["Marca en el mapa adonde vuela la ruta. El vuelo lo eliges tú."] = "Marks where the route flies on the map. You choose the flight."
M.EN["Tomar el vuelo marcado"] = "Take the marked flight"
M.EN["Al abrirse el mapa, vuela al destino marcado. Mayús al hablar: eliges tú."] = "When the map opens, flies to the marked destination. Shift when talking: you choose."
M.EN["Piedra de hogar"] = "Hearthstone"
M.EN["Vincular la piedra en la posada de la guía"] = "Set your home at the guide's inn"
M.EN["Cuando el paso pide tu hogar y hablas con su posadero, tu piedra queda ahí. Nunca en otra posada. Mayús: nada."] = "When the step sets your home and you talk to its innkeeper, your stone is bound there. Never at another inn. Shift: nothing."
M.EN["Al morir"] = "When you die"
M.EN["¿Cuerpo o ángel?"] = "Corpse or Spirit Healer?"
M.EN["Como fantasma, la flecha te lleva a lo más rápido: tu cuerpo o el Espíritu sanador más cercano."] = "As a ghost, the arrow takes you to the faster way: your corpse or the nearest Spirit Healer."
M.EN["Charla"] = "Gossip"
M.EN["Saltar la charla de una sola opción"] = "Skip single-option gossip"
M.EN["Elige la única opción de un PNJ sin misiones. Mayús para leerla."] = "Picks the only option of an NPC without quests. Shift to read it."
M.EN["Elegir lo que pide el paso"] = "Pick what the step asks for"
M.EN["Con el PNJ del paso, elige la opción que dice la guía o abre lo que vende o lo que enseña. Mayús: eliges tú."] = "At the step's NPC, picks the option the guide names or opens its goods or training. Shift: you choose."
M.EN["Comerciantes"] = "Merchants"
M.EN["Comprar"] = "Buy"
M.EN["Comprar lo que pide la guía"] = "Buy for the guide"
M.EN["Si el paso pide comprar algo y este comerciante lo vende, lo compra después de vender y reparar. Lo opcional y lo que pase de 50 de oro lo dejas tú. Mayús: nada."] = "If the step asks you to buy something and this merchant sells it, buys it after selling and repairing. Optional buys and anything over 50 gold are left to you. Shift: nothing."
M.EN["Botón para reponer"] = "Restock button"
M.EN["Bajo la ventana del comerciante, un botón que repone hasta las cantidades de abajo (de este personaje). Nada se compra sin tu clic."] = "Under the merchant window, a button that restocks up to the amounts below (this character's). Nothing is bought without your click."
M.EN["Cuánta bebida llevar. Se compra la mejor para tu nivel."] = "How many drinks to carry. The best one for your level is bought."
M.EN["Cuánta comida llevar. Se compra la mejor para tu nivel."] = "How much food to carry. The best one for your level is bought."
M.EN["Cuántas flechas o balas para el arco, la ballesta o el arma que llevas."] = "How many arrows or shot for the bow, crossbow or gun you wear."
M.EN["Experiencia"] = "Experience"
M.EN["Cuenta de experiencia"] = "XP tracker"
M.EN["XP por hora, cuánto falta para subir y lo que te tomó cada nivel (/alfa xp)."] = "XP per hour, time to level and how long each level took (/alfa xp)."
M.EN["La meta de la guía en la barra"] = "Guide level on the XP bar"
M.EN["Una rayita en tu barra de experiencia con el nivel que quiere la guía."] = "A small mark on your XP bar with the level the guide wants."
M.EN["Descanso de la fogata"] = "Boosted Rest status"
M.EN["Cuánto te queda de Descanso reforzado y la recarga del saco de dormir."] = "How long Boosted Rest lasts and the sleeping bag's cooldown."
M.EN["Reiniciar"] = "Reset"
M.EN["Empezar la sesión de cero"] = "Start the session over"
M.EN["mejora"] = "upgrade"
M.EN["la que más vale"] = "best vendor value"
M.EN["Tomé %s (%s)."] = "Took %s (%s)."
M.EN["La mejor recompensa: %s (%s)."] = "Best reward: %s (%s)."

-- 1.5.0, oleada 3 (B3): MisionesDatos/Globo/Avisos/Nivel/Tiempo.lua
M.EN["Misión n.º %d"] = "Quest #%d"
M.EN["Matar"] = "Kill"
M.EN["Ya no está en la lista de recompra del comerciante."] = "It is no longer in the vendor's buyback list."
M.EN["No te alcanza para recomprarlo."] = "Not enough money to buy it back."
M.EN["Vendiste %s, que %s todavía pide. ¿Lo recompras por %s?"] = "You sold %s, which %s still needs. Buy it back for %s?"
M.EN["Lo pide:"] = "Needed for:"
M.EN["%s: te quedan %d minutos"] = "%s: %d minutes left"
M.EN["%s: te queda 1 minuto"] = "%s: 1 minute left"
M.EN["%s falló: se acabó el tiempo. Abandónala en tu registro y tómala otra vez."] = "%s failed: its time ran out. Abandon it in the quest log and take it again."
-- 1.5.0 (oleada 3, B2): cronómetro de vuelo, equitación, mazmorras, aire, bolsas, lo que empieza una misión, la tecla del paso, lo que pide la guía
M.EN["aterrizando"] = "landing"
M.EN["En vuelo"] = "In flight"
M.EN["Tu instructor de equitación"] = "Your riding trainer"
M.EN["Ya puedes aprender equitación de oficial"] = "You can learn journeyman riding now"
M.EN["Ya puedes aprender a montar"] = "You can learn to ride now"
M.EN["Tu primera montura viene de una misión de tu clase. Pregúntale a tu instructor de clase."] = "Your first mount comes from a class quest. Ask your class trainer."
M.EN["Cuesta %s con tu instructor de equitación."] = "It costs %s at your riding trainer."
M.EN["Todavía no te alcanza el oro."] = "You don't have enough gold yet."
M.EN["Objeto"] = "Item"
M.EN["Hacer lugar en tus bolsas"] = "Make room in your bags"
M.EN["Casillas libres: %d de %d"] = "Free slots: %d of %d"
M.EN["Lo que menos vale: %s (%s)"] = "Cheapest junk: %s (%s)"
M.EN["Dos clics lo ponen en tu cursor: suéltalo fuera de las bolsas y confirma."] = "Two clicks put it on your cursor: drop it outside your bags and confirm."
M.EN["Toca otra vez para tomarlo"] = "Press again to pick it up"
M.EN["Suelta lo que llevas en el cursor y toca otra vez."] = "Let go of what is on your cursor and press again."
M.EN["Tiré %s."] = "Destroyed %s."
M.EN["%s está en tu cursor: suéltalo fuera de las bolsas y el juego te pide confirmar para tirarlo."] = "%s is on your cursor: drop it outside your bags and the game asks you to confirm before destroying it."
M.EN["No lo vendas: lo pide el paso %d de la guía"] = "Don't sell it: guide step %d needs it"
M.EN["Para la guía: lo pide el paso %d"] = "For the guide: step %d needs it"
M.EN["Guarda para la guía: %s. Un paso de más adelante lo pide."] = "Keep for the guide: %s. A later step needs it."
M.EN["Lo que empieza una misión"] = "Quest-starting items"
M.EN["Si llevas un objeto que empieza una misión que puedes tomar, sale en el botón del objeto, brillando, mientras el paso no pida otro."] = "If you carry an item that starts a quest you can take, it shows on the item button, glowing, while the step asks for no other item."
M.EN["La tecla del paso habla y despoja"] = "Step key talks and loots"
M.EN["Con un PNJ del paso o el cadáver de uno de sus bichos, la tecla del paso interactúa; con su ventana de misión, la acepta o la entrega. Usa tu tecla de «Interactuar con el blanco»."] = "With a step NPC or the corpse of one of its mobs targeted, the step key interacts; with its quest window open, it accepts or turns in. Uses your \"Interact with target\" key."
M.EN["Que brille en tus bolsas lo que pide el paso"] = "Highlight the step's item in your bags"
M.EN["El objeto que pide el paso brilla en las bolsas de Alfa."] = "The item the step asks for glows in Alfa's bags."
M.EN["Cronómetro de vuelo"] = "Flight timer"
M.EN["Mientras vuelas, de dónde a dónde vas, cuánto falta y cuánto dura todo el vuelo. Arrástralo para moverlo."] = "While you fly: where from, where to, how long is left and how long the whole flight takes. Drag it to move it."
M.EN["Equitación"] = "Riding"
M.EN["Recordar la equitación"] = "Riding reminder"
M.EN["Al nivel 40 y al 60, dónde está tu instructor de equitación y cuánto cuesta. Una vez por personaje."] = "At levels 40 and 60, where your riding trainer is and what it costs. Once per character."
M.EN["En una mazmorra, solo sus misiones"] = "In a dungeon, only its quests"
M.EN["Dentro de una mazmorra o banda, la lista de misiones que sigues se queda con las de ahí. Al salir vuelve la de antes."] = "Inside a dungeon or raid, your tracked quests are only that instance's. Leaving brings back the list you had."
M.EN["Casi llenas"] = "Nearly full"
M.EN["Botón para hacer lugar"] = "Bag space button"
M.EN["Con las bolsas casi llenas, un botón con lo que menos vale para tirarlo con dos clics. Puedes ponerle tecla."] = "With your bags nearly full, a button with your cheapest junk to destroy it in two clicks. You can bind a key to it."
M.EN["Casi llenas con"] = "Nearly full at"
M.EN["Entrenadores"] = "Trainers"
M.EN["Hechizos"] = "Spells"
M.EN["Hechizos nuevos al subir"] = "New spells at level-up"
M.EN["Al subir de nivel, lo que tu instructor de clase tiene para ti (cuando Alfa ya lo conoce)."] = "On level-up, what your class trainer has for you (once Alfa knows them)."
M.EN["Rangos viejos en tus barras"] = "Old ranks on your bars"
M.EN["Te dice si un botón de tus barras tiene un rango viejo y lo cambia por el nuevo con un clic."] = "Tells you when a button on your bars holds an old rank and swaps in the new one with a click."
M.EN["Al nadar"] = "Swimming"
M.EN["Aire"] = "Breath"
M.EN["Avisar cuando se acaba el aire"] = "Warn when out of breath"
M.EN["Un borde rojo, un sonido y el parpadeo del juego cuando te quedan 10 y 4 segundos de aire."] = "A red screen edge, a sound and the game's taskbar flash when you have 10 and 4 seconds of breath left."
M.EN["Tu registro a la mano"] = "Your quest log at hand"
M.EN["Usar lo que pide tu registro"] = "Use what your quest log asks for"
M.EN["Lo que tus misiones piden, para los globos y los avisos de abajo. Apagado, nada de esto."] = "What your quests ask for, for the tooltips and the alerts below. Off, none of this."
M.EN["Tus misiones en los globos"] = "Your quests on tooltips"
M.EN["En el bicho, el objeto o lo que usas: la misión y lo que te falta («Matar Kobold 3/10»)."] = "On the mob, the item or what you use: the quest and what you still need (\"Kill Kobold 3/10\")."
M.EN["Nivel antes del título"] = "Level before the title"
M.EN["«[12]» antes de cada misión en la charla, el saludo y la misión abierta (el registro ya lo trae)."] = "\"[12]\" before each quest in gossip, the greeting and the open quest (the quest log already has it)."
M.EN["¿Lo recompras?"] = "Buy it back?"
M.EN["Si vendes algo que una misión todavía pide, te ofrece recomprarlo. Nada se compra sin tu clic."] = "If you sell something a quest still needs, it offers to buy it back. Nothing is bought without your click."
M.EN["Avisos de las misiones con tiempo"] = "Timed quest alerts"
M.EN["Una línea y un sonido a los 5 minutos, al minuto y si se acaba el tiempo."] = "A line and a sound at 5 minutes, at 1 minute and if time runs out."
M.EN["Marcar lo nuevo de Forever"] = "Mark what is new in Forever"
M.EN["Un ∞ pequeño tras las misiones que trajo Forever."] = "A small ∞ after the quests Forever added."
M.EN["De dónde sale"] = "Where it comes from"
M.EN["De dónde sale, en el globo"] = "Where it comes from, on the tooltip"
M.EN["Las una o dos mejores fuentes de un objeto para este personaje, con su zona o su probabilidad."] = "The one or two best sources of an item for this character, with their zone or chance."
M.EN["La montura de otros"] = "Other players' mounts"
M.EN["El nombre de la montura de otro jugador en su globo (/alfa montura)."] = "The name of another player's mount on their tooltip (/alfa montura)."
-- 1.5.0 (oleada 3, A): las comodidades que tenían su fila en la página del motor (Opciones.lua)
M.EN["Vender y reparar"] = "Sell and repair"
M.EN["Vender lo gris"] = "Sell grey items"
M.EN["Al hablar con un comerciante, vende solo lo gris de tus bolsas (lo que marcaste para guardar se queda)."] = "When you talk to a merchant, sells the grey items in your bags by itself (what you marked to keep stays)."
M.EN["Reparar solo"] = "Repair by itself"
M.EN["Al hablar con un comerciante que repara, deja tu equipo como nuevo."] = "When you talk to a merchant who repairs, your gear comes back like new."
M.EN["Con el dinero de la hermandad"] = "With guild money"
M.EN["Si tu hermandad te deja, la reparación sale de su banco; si no, de tu bolsa."] = "If your guild allows it, the repair comes from its bank; if not, from your purse."
M.EN["Marcas en tus bolsas"] = "Marks in your bags"
M.EN["Una marquita en lo que se vende solo y en lo que marcaste para guardar."] = "A small mark on what sells by itself and on what you marked to keep."
M.EN["Misiones más rápidas"] = "Faster questing"
M.EN["Texto de misión al instante"] = "Instant quest text"
M.EN["El texto de las misiones sale completo de una vez, sin escribirse letra por letra."] = "Quest text shows in full at once, without typing out letter by letter."
M.EN["Botín rápido"] = "Fast loot"
M.EN["Recoge todo el botín en cuanto abres el cuerpo, sin esperar a la ventana."] = "Picks up all the loot as soon as you open the body, without waiting for the window."
M.EN["Social"] = "Social"
M.EN["Peticiones"] = "Requests"
M.EN["Aceptar grupos de amigos y hermandad"] = "Accept groups from friends and guild"
M.EN["Una invitación a grupo de un amigo o de alguien de tu hermandad se acepta sola."] = "A group invite from a friend or a guild member is accepted by itself."
M.EN["Aceptar invocaciones"] = "Accept summons"
M.EN["Una invocación se acepta sola, fuera de combate."] = "A summon is accepted by itself, out of combat."
M.EN["Aceptar resurrecciones"] = "Accept resurrections"
M.EN["Si alguien te revive, se acepta solo (fuera de combate)."] = "If someone resurrects you, it's accepted by itself (out of combat)."
M.EN["Liberar el espíritu en campos de batalla"] = "Release spirit in battlegrounds"
M.EN["Al morir en un campo de batalla, tu espíritu vuelve solo al cementerio."] = "When you die in a battleground, your spirit goes back to the graveyard by itself."
M.EN["Bloquear"] = "Blocking"
M.EN["Rechazar duelos"] = "Decline duels"
M.EN["Los retos a duelo se rechazan solos."] = "Duel challenges are declined by themselves."
M.EN["Rechazar invitaciones de hermandad"] = "Decline guild invites"
M.EN["Las invitaciones a una hermandad se rechazan solas."] = "Guild invites are declined by themselves."
M.EN["Rechazar grupos de desconocidos"] = "Decline groups from strangers"
M.EN["Una invitación a grupo de alguien que no es tu amigo ni de tu hermandad se rechaza sola."] = "A group invite from someone who isn't your friend or in your guild is declined by itself."
M.EN["Pantalla"] = "Screen"
M.EN["Menos ruido"] = "Less noise"
M.EN["Ocultar los errores rojos"] = "Hide the red errors"
M.EN["Los avisos rojos del juego («No puedes hacer eso todavía») no salen en medio de la pantalla."] = "The game's red messages («You can't do that yet») don't show in the middle of the screen."
M.EN["Ocultar el seguimiento de misiones del juego"] = "Hide the game's quest tracker"
M.EN["El de Alfa ya te dice lo que sigue; el del juego se esconde."] = "Alfa's already tells you what's next; the game's hides."

-- 1.5.6 (equipo 7, limpieza): la venta única, un solo «Reponer», los globos con página, la pesca y los oficios de Rutas
M.EN["Alfa compara cada pieza con la tuya según tu clase y tu rama. Apagado, nada de lo de abajo."] = "Alfa compares each piece with yours for your class and spec. Off, none of the below."
M.EN["Mejora en el globo"] = "Upgrade in the tooltip"
M.EN["En el globo de cada objeto: «+12 % · Cabeza» si te sirve más que lo tuyo, o por qué no te sirve."] = "In each item's tooltip: «+12 % · Head» if it beats yours, or why it doesn't suit you."
M.EN["Flecha verde en tus bolsas"] = "Green arrow in your bags"
M.EN["Una flecha verde en lo que es mejora para ti."] = "A green arrow on what's an upgrade for you."
M.EN["«La mejor elección» en las recompensas"] = "«Best choice» on rewards"
M.EN["En una misión con recompensas a elegir, marca la que más te sirve."] = "On a quest with rewards to choose from, marks the one that suits you best."
M.EN["La recompensa que conviene, en la guía"] = "The best reward, in the guide"
M.EN["La guía te dice qué recompensa tomar al entregar."] = "The guide tells you which reward to take when you turn in."
M.EN["Comparar también con lo de tus bolsas"] = "Also compare with what's in your bags"
M.EN["Una pieza mejor que ya llevas en las bolsas cuenta como tuya."] = "A better piece you already carry in your bags counts as yours."
M.EN["Mejora mínima"] = "Minimum upgrade"
M.EN["Lo que gana menos que esto no se marca como mejora."] = "Anything that gains less than this isn't marked as an upgrade."
M.EN["Con Pawn, sus flechas"] = "With Pawn, its arrows"
M.EN["Si usas Pawn, las flechas de tus bolsas las pone él y Alfa no."] = "If you use Pawn, it puts the arrows in your bags, not Alfa."
M.EN["Comerciantes y bolsas"] = "Vendors and bags"
M.EN["Bajo la ventana del comerciante, un solo botón que repone hasta las cantidades de abajo y lo de «Siempre a la mano» de Comercio (de este personaje). Nada se compra sin tu clic."] = "Under the vendor window, a single button that restocks up to the amounts below and your «Always on hand» list from Trade (this character). Nothing is bought without your click."
M.EN["Alfa quitó de tus archivos datos viejos que ya nadie leía. Hay respaldo hasta el %s: /alfa limpieza volver los regresa."] = "Alfa removed old data nobody read anymore from your files. There's a backup until %s: /alfa limpieza volver brings it back."
M.EN["Listo: volvió lo que Alfa había limpiado de tus archivos."] = "Done: what Alfa had cleaned from your files is back."
M.EN["No hay nada que volver: no queda respaldo de la limpieza."] = "Nothing to bring back: there's no cleanup backup left."
M.EN["Datos viejos que Alfa quitó de tus archivos (y cómo regresarlos)"] = "Old data Alfa removed from your files (and how to bring it back)"
M.EN["%d cosa"] = "%d thing"
M.EN["%d cosas"] = "%d things"
M.EN["%d de %d"] = "%d of %d"
M.EN["Cerrar"] = "Close"
M.EN["Listo"] = "Done"
M.EN["Ocultar"] = "Hide"
M.EN["No, gracias"] = "No, thanks"
M.EN["Mazmorras"] = "Dungeons"
M.EN["Consejos de equipo"] = "Gear advice"
M.EN["La venta se detuvo: vendiste %d de %d."] = "Selling stopped: you sold %d of %d."
M.EN["Lo hago en cuanto termine la pelea."] = "I'll do it as soon as the fight is over."
M.EN["Lo que vendí"] = "What I sold"
M.EN["Recomprar"] = "Buy back"
M.EN["Recompré %s por %s."] = "I bought back %s for %s."
M.EN["Ver lo que vendí"] = "See what I sold"
M.EN["Ya no está en «Recompra»: el comerciante solo lo guarda mientras sigues con él."] = "It's no longer in «Buyback»: the vendor only keeps it while you're still with them."
M.EN["El comerciante solo lo guarda mientras sigues con él."] = "The vendor only keeps it while you're still with them."

-- 1.5.7 (bolsas): el botón para hacer lugar con el aviso de Bolsas (P1), una sola XP por hora (P2) y la pista de Mayús (P6)
M.EN["En combate no: hazlo al terminar la pelea."] = "Not in combat: do it once the fight is over."
M.EN["Cuando Bolsas te avisa que se están llenando, un botón con lo mismo que nombra el aviso para tirarlo con dos clics. Puedes ponerle tecla."] = "When Bags warns you they're filling up, a button with the same item the notice names, to destroy it with two clicks. You can bind a key to it."
M.EN["La experiencia por hora vuelve a contar desde ahora, en todo Alfa."] = "Experience per hour starts counting again from now, across all of Alfa."
M.EN["Listo: tu sesión de experiencia empieza de cero."] = "Done: your experience session starts from zero."
M.EN["%s XP/h ahora"] = "%s XP/h now"
M.EN["En la sesión: %s XP en %s de juego (%s XP/h), %s, %s"] = "This session: %s XP in %s of play (%s XP/h), %s, %s"
M.EN["Tu ritmo de ahora: %s de experiencia por hora (tu juego de los últimos 15 minutos, sin vuelos ni ratos ausente)."] = "Your current pace: %s experience per hour (your last 15 minutes of play, without flights or time away)."
M.EN["Al hablar con un comerciante, vende solo lo gris de tus bolsas (lo que marcaste para guardar se queda). Mayús al hablar: esa vez no vende."] = "When you talk to a vendor, sells only the grey items in your bags (what you marked to keep stays). Shift while talking: no selling that time."
M.EN["(Mayús al hablar: esta vez no vende)"] = "(Shift while talking: no selling this time)"
M.EN["¿Cómo hablo con un comerciante sin que venda lo gris?"] = "How do I talk to a vendor without selling the grey items?"
M.EN["Mantén presionado Mayús al hablar con él: esa vez no vendo nada ni reparo. La siguiente vuelve a ser como siempre."] = "Hold Shift while talking to them: that time I don't sell or repair anything. The next time it's back to usual."

-- 1.7.0: los botones de apuntar, usar y empezar una misión, dentro del recuadro de tu guía
M.EN["Empieza una misión: %s"] = "Starts a quest: %s"
M.EN["Usar: %s"] = "Use: %s"
M.EN["El objeto del paso"] = "The step's item"
M.EN["Raro cerca: %s"] = "Rare nearby: %s"
M.EN["Apuntar a %s"] = "Target %s"
M.EN["Dentro del recuadro de tu guía"] = "Inside your guide's tracker"
M.EN["Apuntar, usar el objeto y lo que empieza una misión van en el recuadro, en la línea «Ahora». Apagado (o con el recuadro cerrado), sueltos en la pantalla."] = "Target, use the item and what starts a quest go in the tracker, on the «Now» line. Off (or with the tracker closed), they float on the screen."
M.EN["Cuando van sueltos. Arrastra uno para moverlos todos."] = "When they float. Drag one to move them all."

-- 1.7.1 (ruido): el cuadro de un objeto o una criatura, con dos líneas de Alfa
M.EN["Ver siempre todas las líneas de Alfa"] = "Always show all of Alfa's lines"
M.EN["Alfa pone en el cuadro de un objeto o una criatura sus dos líneas más útiles y, con Mayús presionada, todas. Enciéndelo para verlas siempre todas."] = "Alfa adds its two most useful lines to an item's or creature's tooltip and, while you hold Shift, all of them. Turn it on to always see them all."

-- 1.7.1: el clic en la flecha también selecciona (BlancoFlecha.lua)
M.EN["Y selecciona a: %s"] = "And targets: %s"

-- 1.7.7 (chat: pestañas del chat)
M.EN["%s (ya la tienes)"] = "%s (you have it)"
M.EN["A tu manera…"] = "Your way…"
M.EN["Abrir con lo marcado (%d)"] = "Open with what's checked (%d)"
M.EN["Ahí ves solo eso; General sigue igual. Para quitarla: clic derecho en ella o «Déjalo como estaba»."] = "Only that shows there; General stays the same. To remove it: right-click it or “Leave it as it was”."
M.EN["Alfa: nueva pestaña ›"] = "Alfa: new tab ›"
M.EN["Canales"] = "Channels"
M.EN["Cerré %d pestaña de Alfa."] = "Closed %d Alfa tab."
M.EN["Cerré %d pestañas de Alfa."] = "Closed %d Alfa tabs."
M.EN["Hermandad"] = "Guild"
M.EN["La primera vez que entras a un grupo, Alfa te ofrece una pestaña del chat solo con lo que dice tu grupo. General sigue igual. El botón abre otras: hermandad, susurros, botín o a tu manera."] = "The first time you join a group, Alfa offers a chat tab with only what your group says. General stays the same. The button opens others: guild, whispers, loot or your way."
M.EN["Lo que dicen cerca de ti"] = "What people near you say"
M.EN["Marca al menos una."] = "Check at least one."
M.EN["Mi pestaña"] = "My tab"
M.EN["No hay lugar para otra pestaña: cierra una"] = "No room for another tab: close one"
M.EN["Para escribirle al grupo empieza con /p; si no, sale en /decir."] = "To talk to your group, start with /p; otherwise it goes to /say."
M.EN["Pestaña «%s» lista"] = "“%s” tab ready"
M.EN["Si tu grupo o tu hermandad escribe en una pestaña que no estás viendo, sale sobre ella cuántos mensajes llegaron. Se borra al abrirla."] = "If your group or guild writes in a tab you're not looking at, it shows how many messages arrived. It clears when you open it."
M.EN["Susurros"] = "Whispers"
M.EN["Te abro la pestaña en cuanto termine la pelea."] = "I'll open the tab as soon as the fight ends."
M.EN["Tu banda"] = "Your raid"
M.EN["Tu chat quedó como estaba"] = "Your chat is back as it was"
M.EN["Tus misiones (cuando vas solo)"] = "Your quests (when you're solo)"
M.EN["Un número en la pestaña que no ves"] = "A number on the tab you can't see"
M.EN["Una pestaña para tu grupo"] = "A tab for your group"
M.EN["Una pestaña solo para tu grupo"] = "A tab just for your group"
M.EN["pestañas del chat solo para tu grupo, tu hermandad, susurros… (/alfa pestanas volver las quita)"] = "chat tabs just for your group, guild, whispers… (/alfa pestanas volver removes them)"
M.EN["¿Te abro una pestaña solo para tu grupo? Ahí ves solo lo que dice tu grupo; General sigue igual."] = "Shall I open a tab just for your group? There you'll see only what your group says; General stays the same."
M.EN["Ábrela"] = "Open it"
M.EN["Pestañas"] = "Tabs"
M.EN["Entra a un grupo y dile «Ábrela»; luego que alguien escriba en el grupo."] = "Join a group and say “Open it”; then have someone write in the group."
M.EN["Se abrió «Grupo», pero General dejó de recibir lo del grupo."] = "“Group” opened, but General stopped getting group messages."
M.EN["«Grupo» está abierta y General sigue igual."] = "“Group” is open and General stays the same."
M.EN["Primero únete a una hermandad."] = "Join a guild first."
M.EN["Tus susurros ya salen en su propia ventana."] = "Your whispers already show in their own window."

-- 1.7.7 (recuadro: los botones van con el recuadro)
M.EN["Los botones se van con tu recuadro"] = "The buttons go with your tracker"
M.EN["Con un objeto o un enemigo del paso a la vista, cierra el recuadro con su ×. Luego ábrelo con /alfa guia."] = "With a step item or enemy in sight, close the tracker with its ×. Then open it with /alfa guia."
M.EN["¿Los botones se fueron con el recuadro y volvieron a su línea al abrirlo?"] = "Did the buttons leave with the tracker and come back to their line when you opened it?"
M.EN["Sí, van con él"] = "Yes, they go with it"
M.EN["No, se quedaron"] = "No, they stayed"
M.EN["La tecla de un botón del paso con el recuadro cerrado"] = "A step button's key with the tracker closed"
M.EN["Con el recuadro cerrado, usa la tecla que le pusiste al objeto de misión."] = "With the tracker closed, press the key you bound to the quest item."
M.EN["No tienes tecla para ningún botón del paso."] = "You have no key bound to any step button."
M.EN["La tecla usó un botón del paso con el recuadro cerrado."] = "The key used a step button with the tracker closed."
M.EN["Tus teclas de los botones del paso"] = "Your step button keys"
M.EN["%d botones del paso tienen tecla."] = "%d step buttons have a key."
M.EN["Ningún botón del paso tiene tecla: con el recuadro cerrado solo los usas abriéndolo."] = "No step button has a key: with the tracker closed you can only use them by opening it."
M.EN["Se marca sola al entrar."] = "Checks itself when you log in."
M.EN["Apuntar, usar el objeto y lo que empieza una misión van en el recuadro, en la línea «Ahora», y se guardan con él (su tecla sigue sirviendo). Apagado, sueltos en la pantalla."] = "Target, use item and quest starters sit in the tracker's “Now” line and hide with it (their keys still work). Off: loose on screen."
M.EN["El de Alfa ya te dice lo que sigue; el del juego se esconde. En una mazmorra vuelve, con solo sus misiones, si el de Alfa no está a la vista."] = "Alfa's tells you what's next; the game's is hidden. In a dungeon it comes back, with just its quests, if Alfa's isn't showing."

-- 1.7.9 (las 80 mejoras: errores, optimización, seguimiento, mapa, filtrados, interfaz y Lya)
M.EN["Tu objeto de misión, a la mano"] = "Your quest item, close at hand"
M.EN["Este paso pide usar un objeto y tu recuadro está cerrado. Ábrelo para ver su botón o ponle una tecla y úsalo sin abrirlo."] = "This step asks you to use an item and your tracker is closed. Open it to see its button, or give it a key and use it without opening it."
M.EN["Abrir el recuadro"] = "Open the tracker"
M.EN["Ponerle una tecla"] = "Give it a key"
-- 1.8.2 (13: una tarjeta al caer)
M.EN["Tu cuerpo queda adentro: al liberarte, la flecha te lleva a la entrada."] = "Your body stays inside: once you release, the arrow takes you to the entrance."
M.EN["Revive con el ángel: a tu nivel no hay mareo."] = "Resurrect at the Spirit Healer: at your level there's no sickness."
M.EN["Revive con el ángel: tu cuerpo está a %s."] = "Resurrect at the Spirit Healer: your body is %s away."
-- 1.8.2 (34, frente 1: la copia de la limpieza avisa antes de irse; Limpieza.lua)
M.EN["Una copia que se va"] = "A backup that's going away"
M.EN["El %s Alfa borra la copia de los datos viejos que quitó de tus archivos. Si los quieres de vuelta, escribe /alfa limpieza volver antes de ese día."] = "On %s Alfa deletes the backup of the old data it removed from your files. If you want it back, type /alfa limpieza volver before that day."
M.EN["Regresarlos"] = "Bring them back"
-- 1.8.2 (visual, 37: un botón para curarte)
M.EN["Curarte: %s"] = "Heal: %s"
M.EN["Curarte"] = "Heal"
M.EN["Botón para curarte"] = "Heal button"
M.EN["La mejor poción de vida o venda que llevas, junto a los botones del paso. En pelea se usa con un clic o su tecla; no se arma durante la pelea. Si no llevas nada, no se ve."] = "The best health potion or bandage you carry, next to the step buttons. In a fight use it with a click or its key; it is not set up during a fight. If you carry nothing, it is hidden."
-- 1.9.7 (10): comida y filo
M.EN["Comer: %s"] = "Eat: %s"
M.EN["En tu arma: %s"] = "On your weapon: %s"
M.EN["En tu otra arma: %s"] = "On your off-hand weapon: %s"
M.EN["Botón de comida y filo"] = "Food and weapon button"
M.EN["Fuera de pelea, lo que llevas y no traes puesto: comida que da un beneficio, y piedra, contrapeso, aceite o veneno para tu arma. Un clic por cosa. Si no llevas nada que te sirva, no se ve."] = "Out of combat, what you carry but are not using: food that gives a buff, and a stone, weightstone, oil or poison for your weapon. One click each. If you carry nothing useful, it is hidden."
-- 1.9.0 (textos, 5): el botón de volver del menú de «Para ti»
M.EN["‹ Volver"] = "‹ Back"
M.EN["la misión «%s»"] = "the quest \"%s\""
M.EN["Mejora para ahí: %s, de %s"] = "Upgrade for that slot: %s, from %s"
M.EN["Mejora para ahí: la da %s"] = "Upgrade for that slot: from %s"

-- 1.9.2: la barra de vuelo con paradas (VueloReloj.lua) y el círculo del cursor (Cursor.lua)
M.EN["Desde %s"] = "From %s"
M.EN["Cursor"] = "Cursor"
M.EN["Un círculo en el cursor"] = "A circle on the cursor"
M.EN["Un aro alrededor del cursor para no perderlo de vista. No estorba tus clics."] = "A ring around the cursor so you never lose sight of it. It doesn't get in the way of your clicks."
M.EN["Cuándo se ve"] = "When it shows"
M.EN["Todo el tiempo, solo mientras peleas o solo dentro de mazmorras y bandas."] = "All the time, only while you fight, or only inside dungeons and raids."
M.EN["Tamaño del círculo"] = "Circle size"
M.EN["Agranda o achica el círculo y sus aros."] = "Makes the circle and its rings bigger or smaller."
M.EN["Opacidad del círculo"] = "Circle opacity"
M.EN["Qué tanto se ve sobre el juego."] = "How much it stands out over the game."
M.EN["Aro de la recarga global"] = "Global cooldown ring"
M.EN["Un aro por dentro que se vacía: al terminar puedes usar la siguiente habilidad."] = "An inner ring that empties: when it's done you can use your next ability."
M.EN["Aro de lo que lanzas"] = "Cast ring"
M.EN["Un aro por fuera que se llena mientras lanzas un hechizo y se vacía mientras lo canalizas."] = "An outer ring that fills while you cast a spell and empties while you channel it."
M.EN["Siempre"] = "Always"
M.EN["Solo peleando"] = "Only in combat"
M.EN["Solo en mazmorras y bandas"] = "Only in dungeons and raids"

-- 1.9.7 (7): revive donde no te vuelvan a tumbar
M.EN["Revive a %s de tu cuerpo, donde suele estar libre, y come antes de seguir."] = "Revive %s from your body, where it's usually clear, and eat before you go on."
M.EN["Revive aquí: suele estar libre"] = "Revive here: usually clear"
