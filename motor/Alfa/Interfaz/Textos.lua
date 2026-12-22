-- Alfa - Textos de la interfaz propia del motor (toxic3000 / La Jauría). GPL-3.0.
--
-- La clave es el texto en español; aquí va su inglés. En el juego se leen con
-- ns.T(texto) (Theme.T): en español sale la clave, en inglés este texto, y en
-- los demás idiomas la traducción del núcleo (src/Alfa_Nucleo/Idiomas), que
-- tools/textos.py arma a partir de este archivo. Se carga antes del tema
-- (Alfa.toc, parche de tools/parches.py); aquí `M` es el espacio del motor.
local _, M = ...

M.EN = {
	-- 1.7.1: el clic en la flecha (Nav/Arrow.lua)
	["Al más cercano"] = "To the nearest",
	["Clic: va a lo más cercano. Otro clic, a lo que sigue."] = "Click: goes to the nearest one. Click again for the next one.",
	-- 1.7.1 (ruido): el cuadro de un objeto o una criatura, con dos líneas de Alfa (Base/Ganchos.lua)
	["Mayús: más"] = "Shift: more",
	-- 1.4.1: el elevador con la voz y la tarjeta de Alfa (Nav/Arrow.lua)
	["Toma el elevador hacia %s"] = "Take the elevator %s",
	["En el elevador hacia %s"] = "On the elevator going %s",
	["¡El elevador ya está aquí! Sale en %s"] = "The elevator is here! It leaves in %s",
	["Elevador hacia %s"] = "Elevator going %s",
	["Ve al elevador"] = "Go to the elevator",
	["Esperando el elevador"] = "Waiting for the elevator",
	["¡El elevador ya está aquí!"] = "The elevator is here!",
	["el elevador"] = "the elevator",
	["Al elevador"] = "To the elevator",
	["¡Ya casi llegas!"] = "Almost there!",
	["arriba"] = "up",
	["abajo"] = "down",
	-- 1.4.0 (bugs): «Reiniciar sesión» de los PE por hora (parche de QoL/Options.lua)
	["Listo: tus PE por hora empiezan de cero."] = "Done: your XP per hour starts from zero.",
	-- 1.4.0 (interfaz): «Restablecer todos los ajustes» (UI/Options.lua)
	["Restablecer espera a que termine el combate."] = "Reset waits for combat to end.",
	["Atajo: %s"] = "Shortcut: %s",
	["Listo: %d ajustes volvieron a como venían. Tus guías y tu avance siguen igual."] = "Done: %d settings went back to how they came. Your guides and progress are the same.",
	-- Ventana principal: secciones, cabecera y pie
	["Hoy"] = "Today",
	["Sus capas, tus marcadores y sus ajustes."] = "Its layers, your markers and its settings.",
	["El mapa de Alfa"] = "Alfa's map",
	["Esconder"] = "Hide",
	["Cambiar"] = "Change",
	["Modo Zen: esconder todo menos la flecha"] = "Zen mode: hide everything but the arrow",
	["Mostrar u ocultar el medidor de daño"] = "Show or hide the damage meter",
	["En tus bolsas: Alt + clic derecho sobre el objeto."] = "In your bags: Alt + right-click the item.",
	["Poner o quitar el candado a un objeto"] = "Lock or unlock an item",
	["Ver qué talento sigue"] = "See which talent is next",
	["Abrir el mapa de Alfa"] = "Open Alfa's map",
	["¿Qué quieres hacer?"] = "What do you want to do?",
	["Mostrar u ocultar la flecha"] = "Show or hide the arrow",
	["Mostrar o esconder mi guía"] = "Show or hide my guide",
	["Llévame a…"] = "Take me to...",
	["Ir"] = "Go",
	["Acciones"] = "Actions",
	["Abrir Alfa"] = "Open Alfa",
	["30 min sin avisos"] = "30 min without alerts",
	["Mazmorras y raros"] = "Dungeons and rares",
	["Ayudas automáticas"] = "Automatic help",
	["Cómo voy"] = "My progress",
	["Mis oficios"] = "My trades",
	["Mi manada"] = "My pack",
	["Grupo y curación"] = "Group & healing",
	["Mi personaje"] = "My character",
	["Vender y subastar"] = "Sell and auction",
	["Pescar"] = "Fish",
	["Juntar"] = "Gather",
	["Oficios y oro"] = "Trades and gold",
	["Lo que sigo"] = "What I follow",
	["Mis misiones"] = "My quests",
	["Aventura"] = "Adventure",
	["Personaje"] = "Character",
	["Mundo"] = "World",
	["Oficios"] = "Trades",
	["Manada"] = "Pack",
	["Entendido"] = "Got it",
	["Ajustes"] = "Settings",
	["Buscar ajustes"] = "Search settings",
	["Buscar «%s» en la Enciclopedia"] = "Search \"%s\" in the Encyclopedia",
	-- 1.5.0 (arreglos): el buscador de guías, sin «Codex» (UI/Picker.lua)
	["%s  ·  %d más en la Enciclopedia para «%s»"] = "%s  ·  %d more in the Encyclopedia for \"%s\"",
	["Nivel %d"] = "Level %d",
	["Nivel máximo"] = "Maximum level",
	["%d %% de experiencia"] = "%d %% experience",
	["%d %% descansada"] = "%d %% rested",
	["abrir o cerrar esta ventana"] = "open or close this window",
	["mostrar u ocultar la ventana de guía"] = "show or hide the guide window",
	-- 1.3.2: Ajustes (UI/Options.lua)
	["Minimapa y coordenadas"] = "Minimap and coordinates",
	["%d más"] = "%d more",
	["Ver todos"] = "Show all",
	["Mostrar u ocultar la ventana de guía"] = "Show or hide the guide window",

	-- Botón del minimapa
	["Clic: abrir o cerrar la ventana de Alfa"] = "Click: open or close the Alfa window",
	["Alfa está oculto: clic para mostrarlo y abrir su ventana"] = "Alfa is hidden: click to show it and open its window",
	-- 1.3.7: la campanita (UI/Options.lua) y «Lo que sigues» (Alfa_Rutas/EnCurso.lua)
	["Avisos"] = "Notices",
	["Clic: ver tus avisos"] = "Click: see your notices",
	["clic en el número rojo para verlos"] = "click the red number to see them",
	["Lo que sigues"] = "What you're following",
	["Ya sigues 6 guías: clic para ver lo que sigues y quitar alguna"] = "You're following 6 guides: click to see what you're following and remove one",

	-- El menú de Alfa (1.3.2): el mismo en el ícono, la lista de addons y el menú Esc
	["Volver"] = "Back",
	["Abrir la ventana de Alfa"] = "Open the Alfa window",
	["Cerrar la ventana de Alfa"] = "Close the Alfa window",
	["Acomodar la pantalla"] = "Arrange your screen",
	["Dos pantallas"] = "Two screens",
	["Reparar mi pantalla"] = "Repair my screen", -- 1.4.0
	["30 min de calma"] = "30 min of quiet", -- 1.4.7 (U27): la calma (Alfa_Nucleo/Momentos.lua)
	["Quitar la calma"] = "End quiet time",
	["Ventana de guía"] = "Guide window",
	["Ocultar la flecha"] = "Hide the arrow",
	["Medidor de daño"] = "Damage meter", -- 1.3.7: el menú de Alfa
	["Mostrar la flecha"] = "Show the arrow",
	["Mostrar Alfa"] = "Show Alfa",
	["Ocultar Alfa"] = "Hide Alfa",
	["Reportar un problema"] = "Report a problem",
	["Un botón «Alfa» en el menú Esc, como el ícono del minimapa: clic, abre la ventana de Alfa; clic derecho, el menú de Alfa."] = "An «Alfa» button in the Esc menu, like the minimap icon: click opens the Alfa window; right-click, Alfa's menu.",

	-- Aventura > Tu guía
	["Tu guía"] = "Your guide",
	["La guía que sigues, tu paso de ahora y todo lo de las guías a un clic."] = "The guide you follow, your step now and everything about guides one click away.",
	["Guía actual"] = "Current guide",
	["Paso %d de %d"] = "Step %d of %d",
	["Paso %d"] = "Step %d",
	["Elegir una guía"] = "Choose a guide",
	["Terminaste esta guía. Elige la siguiente para seguir subiendo."] = "You finished this guide. Choose the next one to keep levelling.",
	["Todavía no sigues ninguna guía. Elige una y Alfa te lleva paso a paso, con la flecha y la ruta."] = "You are not following a guide yet. Choose one and Alfa takes you step by step, with the arrow and the route.",
	["A un clic"] = "One click away",
	["Mostrar la ventana de guía"] = "Show the guide window",
	["Ocultar la ventana de guía"] = "Hide the guide window",
	["Muéstrala u ocúltala. También con su tecla o con /alfa guia."] = "Show or hide it. Also with its key or /alfa guia.",
	["Elegir otra guía"] = "Choose another guide",
	["Todas las guías por zona y nivel, con la que Alfa te sugiere para ti."] = "Every guide by zone and level, with the one Alfa suggests for you.",
	["Buscador"] = "Lookup",
	["Cómo conseguir cualquier objeto, misión o PNJ, y qué guía te lleva ahí."] = "How to get any item, quest or NPC, and which guide takes you there.",
	["Diario de mazmorras"] = "Dungeon journal",
	["Jefes, botín y la entrada de cada mazmorra y banda."] = "Bosses, loot and the entrance of every dungeon and raid.",

	-- Ajustes > Apariencia
	["Grafito"] = "Graphite",
	["Noche"] = "Night",
	["Pizarra"] = "Slate",
	["Verde de La Jauría"] = "La Jauría green",
	["El tono de los fondos: Grafito es el de Alfa, Noche el más oscuro y Pizarra un gris neutro."] = "The tone of the backgrounds: Graphite is Alfa's own, Night the darkest and Slate a neutral grey.",
	["La letra del aspecto (Inter en el de Alfa, Fira Sans en Halo, la del juego en los demás) o la que elijas."] = "The skin's font (Inter in Alfa's own look, Fira Sans in Halo, the game's in the others) or one you choose.",

	-- Ajustes > Guía > Flecha y rutas (sin nombrar otros addons)
	["La flecha sigue caminos por el suelo alrededor de acantilados, agua y muros, con los mapas para caminar de Alfa. Apagado: apunta directo a cada parada."] = "The arrow follows paths on the ground around cliffs, water and walls, on Alfa's walking maps. Off: it points straight at each stop.",
	["El camino a la meta en el mapa del mundo y el minimapa: una línea o puntos donde caminas, líneas donde vuelas, navegas o montas, y los tramos que siguen más tenues."] = "The way to the goal on the world map and the minimap: a line or dots where you walk, lines where you fly, sail or ride, the legs after this one fainter.",

	-- Ajustes > Integraciones > Puntos de ruta (Nav/Journey.lua, parche)
	["Puntos de ruta"] = "Waypoints",
	["Otros addons pueden poner puntos de ruta"] = "Let other addons set waypoints",
	["Los puntos de ruta que ponen otros addons, y el comando /way, apuntan la flecha de Alfa. Un addon que espere los ajustes de otro addon de puntos de ruta puede no funcionar con esto encendido."] = "Waypoints other addons set, and /way, point Alfa's arrow. An addon that expects another waypoint addon's settings may not work with this on.",

	-- Equipo: escalas de estadísticas (Gear/Options.lua, Gear/Pawn.lua, UI/GearScales.lua; parches)
	["Importa una cadena de escala de estadísticas y usa, renombra, exporta o borra las escalas que tienes."] = "Import a stat scale string, and use, rename, export or delete the scales you have.",
	["Una flecha verde en cada objeto de tus bolsas que es una mejora para tu especialización."] = "A green arrow on each item in your bags that is an upgrade for your spec.",
	["Escala de estadísticas"] = "Stat scale",
	["Pega primero una cadena de escala de estadísticas."] = "Paste a stat scale string first.",
	["Ese texto es demasiado largo para una cadena de escala."] = "That text is too long for a scale string.",
	["Eso no es una cadena de escala de estadísticas. Empieza con ( Pawn: v1: \"Nombre\": ..."] = "That is not a stat scale string. It starts with ( Pawn: v1: \"Name\": ...",
	["Solo se admite la versión 1 de la cadena de escala."] = "Only version 1 of the scale string is supported.",
	["Esa cadena no trae ninguna estadística que Alfa puntúe."] = "That string has no stat Alfa scores.",
	["Pega una cadena de escala de estadísticas (Ctrl+V), la que copiaste desde donde la compartieron."] = "Paste a stat scale string (Ctrl+V), the one you copied from where it was shared.",
	["Ya está seleccionada: cópiala con Ctrl+C (Cmd+C en Mac) y pégala donde importes escalas, o compártela."] = "Selected for you: copy it with Ctrl+C (Cmd+C on a Mac), then paste it wherever you import scales, or share it.",
	["Todavía no tienes escalas propias. Pega una cadena de escala arriba."] = "No custom scales yet. Paste a scale string above.",

	-- Calidad de vida (QoL/Options.lua, parches)
	["Oculta el rastreador del juego a la derecha de la pantalla, con sus misiones, logros y profesiones. No con la interfaz de mando."] = "Hides the game's tracker on the right of the screen, with its quests, achievements and professions. Not with the gamepad interface.",
	["El objeto que usa el paso actual, o el objeto de misión que junta, brilla en tus bolsas. Un objeto que necesita un paso más adelante lleva un candado, para que no lo vendas."] = "The item the current step uses, or a quest item it collects, glows in your bags. An item a later step needs gets a lock, so you don't sell it.",

	-- Actualizaciones e instalación (UI/UpdateCard.lua, Core/Update.lua, Core/Data.lua; parches)
	["Actualízalo con la app de CurseForge o con el zip más reciente y luego reinicia el juego."] = "Update it with the CurseForge app or the latest zip, then restart the game or /reload.",
	["No se conoce ningún Alfa más reciente. La app de CurseForge o la página de versiones lo dicen con seguridad."] = "No newer Alfa is known. The CurseForge app or the releases page say for sure.",
	["Tu instalación está mezclada o incompleta (%s). Cierra el juego, borra todas las carpetas de Alfa en Interface/AddOns e instala Alfa de nuevo con la app de CurseForge o el zip más reciente (no \"Source code\")."] = "Your install is mixed or incomplete (%s). Close the game, delete every Alfa folder in Interface/AddOns and install Alfa again with the CurseForge app or the latest zip (not \"Source code\").",
	-- Créditos y licencias (UI/Options.lua, Acerca de)
	["Créditos y licencias"] = "Credits and licenses",
	["Alfa lo hace toxic3000 para La Jauría. Es software libre (GPL-3.0) y su código está en github.com/toxic3000/alfa-forever."] = "Alfa is made by toxic3000 for La Jauría. It is free software (GPL-3.0) and its source is at github.com/toxic3000/alfa-forever.",
	["Alfa usa código y datos de estos proyectos libres, con sus avisos de autor y sus licencias incluidos en cada carpeta:"] = "Alfa uses code and data from these free projects, with their copyright notices and licenses included in each folder:",
	["• Polestar, de The Polestar authors (GPL-3.0): el motor de guías, navegación y datos (github.com/fitzforge/polestar)."] = "• Polestar, by The Polestar authors (GPL-3.0): the guide, navigation and data engine (github.com/fitzforge/polestar).",
	["• Shortest Path Forever, de Cillian Berragan (GPL-3.0-or-later): la navegación y los servicios cercanos."] = "• Shortest Path Forever, by Cillian Berragan (GPL-3.0-or-later): navigation and nearby services.",
	["• pfQuest, de shagu (MIT): datos de misiones, PNJ y objetos."] = "• pfQuest, by shagu (MIT): quest, NPC and object data.",
	["• GatherLite, de Wuild (MIT): la base de nodos de recolección."] = "• GatherLite, by Wuild (MIT): the gathering node database.",
	["• VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB (GPL-3.0): los datos propios de Alfa (misiones, PNJ y objetos), solo números y lugares."] = "• VMaNGOS (GPL-2.0 or later) and CMaNGOS Classic-DB (GPL-3.0): Alfa's own data (quests, NPCs and items), numbers and places only.",
	["• OpenMap, de OpenMap contributors (MIT): la lógica del mapa continuo y las máscaras de territorio."] = "• OpenMap, by OpenMap contributors (MIT): the seamless map logic and territory masks.",
	["• TerrainWorldMap, de Dramacydal (MIT): la tabla de mosaicos del terreno del mapa."] = "• TerrainWorldMap, by Dramacydal (MIT): the map terrain tile table.",
	["• Letras Inter, Fira Sans y Open Sans (SIL Open Font License 1.1)."] = "• Inter, Fira Sans and Open Sans typefaces (SIL Open Font License 1.1).",
	["Alfa no está afiliado a esos proyectos ni ellos lo respaldan; gracias a todos por compartir su trabajo."] = "Alfa is not affiliated with or endorsed by those projects; thanks to all of them for sharing their work.",
	["World of Warcraft, Warcraft y Blizzard Entertainment son marcas de Blizzard Entertainment, Inc. El arte del juego y del mapa es de Blizzard. Alfa no está afiliado a Blizzard. Discord es marca de Discord Inc."] = "World of Warcraft, Warcraft and Blizzard Entertainment are trademarks of Blizzard Entertainment, Inc. The game and map art belong to Blizzard. Alfa is not affiliated with Blizzard. Discord is a trademark of Discord Inc.",
	-- Avisos de viaje y de raros con la voz de La Jauría (1.2.4: Nav/Alerts.lua, Rares/Toast.lua)
	["La manada viaja"] = "The pack travels",
	["El barco a %s ya viene"] = "The boat to %s is coming",
	["El zepelín a %s ya viene"] = "The zeppelin to %s is coming",
	["El tranvía a %s ya viene"] = "The tram to %s is coming",
	["Prepárate: llega en %s"] = "Get ready: it arrives in %s",
	["¡Tierra a la vista: %s!"] = "Land ahoy: %s!",
	["La manada desembarca en %s"] = "The pack goes ashore in %s",
	["¡Ya llegó! Vamos, manada"] = "We're here! Let's go, pack",
	["Lya olfateó un raro"] = "Lya sniffed out a rare",
	["Lya encontró un tesoro"] = "Lya found a treasure",
	["El alfa de La Jauría anda cerca"] = "La Jauría's alpha is nearby",
	["Ir de caza"] = "Go hunt",
	["Ir por él"] = "Go get it",
	["Su ficha"] = "Its page",
	["Seleccionarlo"] = "Target it",
	["Dejarlo ir"] = "Let it go",
	["Toca «Seleccionarlo» otra vez, o usa el botón de raros."] = "Tap \"Target it\" again, or use the rare button.",
	-- Aviso de misiones en el chat (1.2.5)
	["¡Misión completada: %s!"] = "Quest complete: %s!",
	["Una línea con el enlace de la misión cuando completas sus objetivos, otra cuando está lista para entregar y otra al entregarla. En grupo la ve todo el grupo, con o sin Alfa; solo, sale en tu chat. Nunca en banda."] = "A line with the quest's link when you finish its objectives, another when it's ready to turn in and another when you turn it in. In a party everyone sees it, Alfa or not; solo, it shows in your chat. Never in a raid.",
	-- 1.2.5: el «?» de cada página
	["Pregúntale a Lya"] = "Ask Lya",
	-- 1.2.5: la ayuda del aviso al grupo
	["Manda al chat del grupo una línea con el enlace de la misión cuando completas sus objetivos, otra cuando está lista para entregar y otra al entregarla; todo el grupo la ve, con o sin Alfa. Apagado, esas líneas solo te salen a ti. Nunca en banda."] = "Sends a line with the quest's link to party chat when you finish its objectives, another when it's ready to turn in and another when you turn it in; the whole party sees it, Alfa or not. Off, those lines show only for you. Never in a raid.",
	-- 1.2.7: el anuncio animado
	["¡Tierra a la vista! La manada desembarca en %s"] = "Land ahoy! The pack goes ashore in %s",
	["Clic: ir de caza"] = "Click: go hunt",
	-- 1.2.8: Acerca de Alfa (UI/Options.lua)
	["La historia de Alfa y de La Jauría, el Discord, los comandos y los créditos."] = "The story of Alfa and La Jauría, the Discord, the commands and the credits.",
	["La historia de Alfa"] = "The story of Alfa",
	["Alfa nació en La Jauría, la comunidad de Toxic (toxic3000) en WoW Forever: un solo addon con todo lo que la manada necesita para jugar, con un solo estilo."] = "Alfa was born in La Jauría, the WoW Forever community of Toxic (toxic3000): one addon with everything the pack needs to play, all with one look.",
	["Lya, la loba negra que te acompaña, está en memoria de la perrita de Toxic. Te platica de cada zona, te da consejos y, claro, le encantan las salchichas."] = "Lya, the black wolf at your side, is in memory of Toxic's dog. She tells you about every zone, gives you tips and, of course, loves sausages.",
	["Por dentro, Alfa está construido sobre Polestar, de fitzforge y The Polestar authors (GPL-3.0): su motor de guías, flecha y datos. Alfa lo adapta, le suma sus propios módulos y sigue siendo libre."] = "Under the hood, Alfa is built on Polestar, by fitzforge and The Polestar authors (GPL-3.0): its guide, arrow and data engine. Alfa adapts it, adds its own modules and stays free.",
	["La Jauría en Discord"] = "La Jauría on Discord",
	["Ven a jugar con la manada, pregunta lo que quieras o cuéntanos si algo falla. Haz clic en el cuadro y cópialo con Ctrl+C (Cmd+C en Mac)."] = "Come play with the pack, ask anything or tell us when something breaks. Click the box and copy it with Ctrl+C (Cmd+C on a Mac).",
	["• Los datos que trae Polestar también vienen de QuestieDB, Efficient Games (CC BY 4.0), VMaNGOS, CMaNGOS y Factoruide (GPL) y de ForeverLevelingBiS de Thunder (MIT); sus avisos están en cada LICENSE-DATA.txt."] = "• The data Polestar ships also comes from QuestieDB, Efficient Games (CC BY 4.0), VMaNGOS, CMaNGOS and Factoruide (GPL) and from ForeverLevelingBiS by Thunder (MIT); their notices are in each LICENSE-DATA.txt.",
	["• El logo, el lobo, Lya y los módulos propios de Alfa son de toxic3000 / La Jauría (GPL-3.0)."] = "• The logo, the wolf, Lya and Alfa's own modules are by toxic3000 / La Jauría (GPL-3.0).",
	-- 1.2.8: Estrellas guía son los créditos de Polestar (UI/Thanks.lua, parches; UI/Options.lua)
	["Quienes apoyan, construyen y reportan errores de Polestar, el motor en el que se basa Alfa."] = "The supporters, contributors and bug reporters of Polestar, the engine Alfa is built on.",
	["Quienes apoyan y construyen Polestar, el motor en el que se basa Alfa."] = "The people who support and build Polestar, the engine Alfa is built on.",
	["Gracias a quienes apoyan y construyen Polestar, el motor de Alfa"] = "Thank you to everyone who supports and builds Polestar, Alfa's engine",
	["Polestar es de código abierto:"] = "Polestar is open source:",
	["Gracias por hacer posible el motor de Alfa."] = "Thank you for making Alfa's engine possible.",
	-- 1.2.8: Buscar en todo Alfa (UI/Options.lua)
	["En todo Alfa"] = "Across Alfa",
	["Lugares"] = "Places",
	["Clic: la flecha te lleva. Mayús+clic: verlo en el mapa."] = "Click: the arrow takes you. Shift+click: see it on the map.",
	["Misiones"] = "Quests",
	["Raros"] = "Rares",
	["PNJ"] = "NPCs",
	["Abrir su ficha en la Enciclopedia"] = "Open its page in the Encyclopedia",
	["Poner la flecha hasta ahí"] = "Point the arrow there",
	-- 1.2.9: la llegada de la flecha (Nav/Arrow.lua) y el paso de nivel (parche de Core/Engine.lua)
	["Llegaste"] = "You made it",
	["Busca por aquí"] = "Search around here",
	["Siguiente lugar"] = "Next spot",
	["%s en total"] = "%s total", -- 1.3.7: el tiempo del viaje en la flecha (Rutas)
	["≈ %s a pie"] = "≈ %s on foot", -- 1.3.7c: la flecha, sin moverte (mundo)
	["≈ %s montado"] = "≈ %s mounted",
	-- 1.3.3: la placa de la piedra de hogar (Nav/Arrow.lua, pintarPiedra)
	["Usa tu piedra de hogar"] = "Use your Hearthstone",
	["Usa tu piedra de hogar: te lleva a tu posada."] = "Use your Hearthstone: it takes you to your inn.",
	["Vuelves a %s: entregas 1 misión y te ahorras %d min caminando."] = "You go back to %s: you turn in 1 quest and save %d min of walking.",
	["Vuelves a %s: entregas %d misiones y te ahorras %d min caminando."] = "You go back to %s: you turn in %d quests and save %d min of walking.",
	["Vuelves a %s y te ahorras %d min caminando."] = "You go back to %s and save %d min of walking.",
	["Vuelves a %s."] = "You go back to %s.",
	["Después: %s"] = "Then: %s",
	["Tu piedra está lista."] = "Your Hearthstone is ready.",
	["Tu piedra está lista en %d min."] = "Your Hearthstone is ready in %d min.",
	["No traes tu piedra de hogar."] = "You don't have your Hearthstone.",
	["Llegas en unos %d min"] = "You get there in about %d min",
	["%d de %d"] = "%d of %d",
	["Sube al nivel %d"] = "Reach level %d",
	["Sube al nivel %d: te falta %d %%"] = "Reach level %d: %d%% to go",
	["Sube al nivel %d: te faltan %s de experiencia"] = "Reach level %d: %s experience to go",
	["Sube al nivel"] = "Reach level",
	["%d (%d%% de la barra)"] = "%d (%d%% of the bar)",
	-- 1.3.6: la ventana de Alfa y su buscador
	["Clic: pregúntale a Lya"] = "Click: ask Lya",
	["Buscar en Alfa"] = "Search Alfa",
	["Más"] = "More", -- 1.9.1 (39)
	["Páginas que no has abierto"] = "Pages you have not opened",
	["Páginas de Alfa"] = "Alfa pages",
	["Abrir"] = "Open",
	["Escribe un poco más para buscar."] = "Type a little more to search.",
	["No encontré «%s» en Alfa."] = "I didn't find \"%s\" in Alfa.",
	["Preguntarle a Lya por «%s»"] = "Ask Lya about \"%s\"",
	["Esconder todo Alfa"] = "Hide all of Alfa",
	["Alfa quedó escondido. Para volver: clic en el lobo del minimapa o escribe /alfa."] = "Alfa is hidden. To bring it back: click the wolf on the minimap or type /alfa.",
	["pregúntale a Lya cómo funciona Alfa"] = "ask Lya how Alfa works",
	["vuelve a ver el recorrido por Alfa"] = "watch the tour of Alfa again",
	["mueve con el ratón lo que Alfa pone en pantalla"] = "move what Alfa puts on screen with the mouse",
	["cuéntanos si algo falla"] = "tell us if something breaks",
	["cuánta memoria y procesador usa Alfa"] = "how much memory and CPU Alfa uses",
	-- 1.3.7e: Planes (Alfa_Rutas/EnCurso.lua, PaginaPlanes.lua) y el tope de 12 guías
	["Planes"] = "Plans",
	["sigues %s guías"] = "following %s guides",
	["%d pestañas más"] = "%d more tabs",
	["Clic: elegir una"] = "Click: choose one",
	["Ya sigues %d guías y todas están fijadas: clic para ver tus planes"] = "You're following %d guides and they're all pinned: click to see your plans",
	-- 1.3.8 (avisos): el mensaje de un viaje en la flecha (Nav/Arrow.lua) y a bordo (Nav/Alerts.lua)
	["Toma el barco a %s"] = "Take the boat to %s",
	["Toma el zepelín a %s"] = "Take the zeppelin to %s",
	["Toma el tranvía a %s"] = "Take the tram to %s",
	["Cruza el portal a %s"] = "Step through the portal to %s",
	["Vuela a %s"] = "Fly to %s",
	["Habla con el maestro de vuelo"] = "Talk to the flight master",
	["En el barco a %s"] = "On the boat to %s",
	["En el zepelín a %s"] = "On the zeppelin to %s",
	["En el tranvía a %s"] = "On the tram to %s",
	["¡El barco ya está en el muelle! Sale en %s"] = "The boat is at the dock! It leaves in %s",
	["¡El zepelín ya está en la torre! Sale en %s"] = "The zeppelin is at the tower! It leaves in %s",
	["¡El tranvía ya está en el andén! Sale en %s"] = "The tram is at the platform! It leaves in %s",
	["sale en %s"] = "leaves in %s",
	["Si lo pierdes, el siguiente sale en %s"] = "If you miss it, the next one leaves in %s",
	["Hora aproximada: aún nadie lo ha medido"] = "Rough time: nobody has timed it yet",
	["Llegas en %s"] = "You arrive in %s",
	["¡Tierra a la vista! Llegas en %s"] = "Land ahoy! You arrive in %s",
	["¡Ya se ve la torre! Bajas en %s"] = "The tower is in sight! You step off in %s",
	["Ya casi llegamos: %s"] = "Almost there: %s",
	["%d misión lista para entregar"] = "%d quest ready to turn in",
	["%d misiones listas para entregar"] = "%d quests ready to turn in",
	-- 1.3.9 (bandos): la tarjeta del viaje y la flecha mínima (Nav/Arrow.lua)
	["Barco a %s"] = "Boat to %s",
	["Zepelín a %s"] = "Zeppelin to %s",
	["Tranvía a %s"] = "Tram to %s",
	["Portal a %s"] = "Portal to %s",
	["Vuelo a %s"] = "Flight to %s",
	["Ve al muelle"] = "Head to the dock",
	["Ve a la torre"] = "Head to the tower",
	["Ve al andén"] = "Head to the platform",
	["Ve al portal"] = "Head to the portal",
	["Ve con el maestro de vuelo"] = "Head to the flight master",
	["Esperando en el muelle"] = "Waiting at the dock",
	["Esperando en la torre"] = "Waiting at the tower",
	["Esperando en el andén"] = "Waiting on the platform",
	["Cruza el portal"] = "Step through the portal",
	["¡El barco ya está aquí!"] = "The boat is here!",
	["¡El zepelín ya está aquí!"] = "The zeppelin is here!",
	["¡El tranvía ya está aquí!"] = "The tram is here!",
	["el muelle"] = "the dock",
	["la torre"] = "the tower",
	["el andén"] = "the platform",
	["el portal"] = "the portal",
	["el maestro de vuelo"] = "the flight master",
	["¡Tierra a la vista!"] = "Land ahoy!",
	["¡Llegando al andén!"] = "Pulling into the platform!",
	["A bordo"] = "On board",
	["llegas en"] = "arriving in",
	["zarpa en"] = "departs in",
	["sale en"] = "leaves in",
	["de vuelo"] = "flight",
	["Sale cada ~%d min"] = "Leaves every ~%d min",
	["Mide el horario: espéralo aquí una vez"] = "Time it: wait for it here once",
	["Lo cruzas y llegas al momento"] = "Step through and you're there at once",
	["Tú"] = "You",
	["llegas en %s"] = "arriving in %s",
	["Flecha mínima"] = "Minimal arrow",
	["Solo la flecha y la distancia: sin la meta, sin el tiempo y sin la tarjeta del camino al muelle."] = "Just the arrow and the distance: no goal, no time and no card on the way to the dock.",
	-- 1.4.0 (agente mundo): la flecha de cada personaje y los horarios de La Jauría (Nav/Arrow.lua)
	["Flecha de cada personaje"] = "Arrow per character",
	["Horario medido por %s, de La Jauría"] = "Timed by %s, from La Jauría",
	["Cerrar"] = "Close",
	["Tarjeta de viaje compacta"] = "Compact travel card",
	["Barcos, zepelines, vuelos y portales en dos renglones; el detalle al pasar el ratón. Se cierra con su X o con clic derecho."] = "Boats, zeppelins, flights and portals in two lines; the details on mouseover. Close it with its X or a right-click.",
	["Clic derecho o la X: cerrarla"] = "Right-click or the X: close it",
	["Al muelle"] = "To the dock",
	["A la torre"] = "To the tower",
	["Al andén"] = "To the platform",
	["Al portal"] = "To the portal",
	["Maestro de vuelo"] = "Flight master",
	["Cada personaje recuerda dónde pusiste la flecha, su tamaño y si la escondiste. Apagado: la misma flecha para toda la cuenta."] = "Each character remembers where you put the arrow, its size and whether you hid it. Off: one arrow for the whole account.",
	-- 1.4.0 (revisión): una guía de otro tramo pedida en combate (Core/Guides.lua, parche)
	["Los pasos de esta guía se leen al salir de combate."] = "This guide's steps are read in once you leave combat.",
}

-- 1.4.3 (86): la búsqueda de Alfa encuentra comandos y atajos (UI/Options.lua)
M.EN["Comandos"] = "Commands"
M.EN["Atajos de teclado"] = "Key bindings"
M.EN["Sin tecla"] = "No key"
M.EN["Dejarlo escrito en tu chat: pulsa Enter para usarlo"] = "Leave it typed in your chat: press Enter to use it"
M.EN["Abrir tus atajos para cambiarla"] = "Open your key bindings to change it"

-- 1.4.3 (UX-A6): el clic derecho de la lista de pasos (UI/StepList.lua)
M.EN["Clic derecho: empezar desde este paso o restablecer la guía"] = "Right-click: start from this step or reset the guide"

-- 1.4.8 (F, U31): la marca de las misiones nuevas de Forever sin «Codex» (UI/Options.lua)
M.EN["Una marquita de infinito junto al nombre de las misiones que agregó Forever: en la guía, en «Mientras estás aquí», en el buscador y al pasar el ratón por una misión."] = "A small infinity mark beside the name of quests Forever added: in the guide, in While you're here, in the search and when you hover a quest."


-- 1.5.0 (paquete 2): la tarjeta de un raro, el lobo del minimapa y el chat de tus misiones
-- (Rares/Toast.lua, Maps/MinimapButton.lua, Quests/PartyChat.lua): textos propios en vez de los del motor
M.EN["Nivel %s"] = "Level %s"
M.EN["Raro de élite"] = "Rare elite"
M.EN["Raro"] = "Rare"
M.EN["Tesoro"] = "Treasure"
M.EN["A la vista"] = "In sight"
M.EN["Aparición conocida %s"] = "Known spawn %s"
M.EN["Otra facción: saluda desde una distancia segura"] = "Other faction: wave from a safe distance"
M.EN["Saluda con el botón de raro"] = "Say hi with the rare button"
M.EN["Ve a saludar"] = "Go say hi"
M.EN["¡El fundador de Alfa está cerca!"] = "Alfa's founder is nearby!"
M.EN["Saludar"] = "Wave"
M.EN["La tarjeta no puede seleccionar durante un combate. Usa el botón de raro o su tecla (%s)."] = "The card can't target during a fight: use the rare button or its key (%s)."
M.EN["La tarjeta no puede seleccionar durante un combate. Usa el botón de raro."] = "The card can't target during a fight: use the rare button."
M.EN["%s está lista para entregar"] = "%s is ready to turn in"
M.EN["consiguió %s, que inicia %s"] = "looted %s, which starts %s"
M.EN["Alfa le contó a tu grupo en el chat cómo van tus misiones (Ajustes > Misiones > Grupo, para cambiarlo)."] = "Alfa told your party in chat how your quests are going (Settings > Quests > Group, to change it)."
M.EN["Clic derecho: menú"] = "Right-click: menu"
M.EN["Arrastrar: moverlo alrededor del minimapa"] = "Drag: move it around the minimap"
M.EN["Lo que cambiaste"] = "What you changed"
M.EN["Los ajustes que ya no están como venían, juntos, y volver a como venía con un clic."] = "The settings that are no longer as they came, together, and back to how they came in one click."
M.EN["Los ajustes que ya no están como venían. Cámbialos aquí mismo, o vuélvelos todos a como venían."] = "The settings that are no longer as they came. Change them right here, or put them all back as they came."
M.EN["Todo está como venía: no has cambiado ningún ajuste."] = "Everything is as it came: you haven't changed any setting."
M.EN["Volver a como venía"] = "Back to how it came"
M.EN["¿Volver todo a como venía?"] = "Put everything back as it came?"
M.EN["%d ajuste vuelve a como venía. Si te arrepientes, «Deshacer» lo regresa."] = "%d setting goes back to how it came. If you change your mind, «Undo» brings it back."
M.EN["%d ajustes vuelven a como venían. Si te arrepientes, «Deshacer» los regresa."] = "%d settings go back to how they came. If you change your mind, «Undo» brings them back."
M.EN["Mismo tamaño que las otras ventanas"] = "Same size as the other windows"
M.EN["Esta ventana y las demás ventanas de Alfa usan un solo tamaño: mover uno mueve el otro. Apagado, cada una lleva el suyo."] = "This window and Alfa's other windows share one size: moving one moves the other. Off, each keeps its own."
-- 1.7.7 (recuadro: la tarjeta de raros con el botón guardado)
M.EN["La tarjeta no puede seleccionar durante un combate. Usa la tecla del botón de raro (%s)."] = "The card can't target during combat. Use the rare button's key (%s)."
M.EN["La tarjeta no puede seleccionar durante un combate. Al terminar, clic aquí."] = "The card can't target during combat. Click here when it's over."
---------------------------------------------------------------------------
-- 1.5.0 (paquete 2): el traductor de la interfaz propia, en la base de Alfa.
--   AlfaBase.T(es) -> el texto en el idioma del cliente
-- La clave es el español; en inglés sale M.EN (de arriba y de los otros
-- archivos de Interfaz), en los demás idiomas el diccionario del núcleo en
-- cuanto existe. Un texto que no es clave vuelve tal cual. Es lo mismo que
-- hacía el tema del motor (Theme.T), sin pasar por él.
---------------------------------------------------------------------------
do
	local B = AlfaBase
	local dic -- la tabla de AlfaNucleo.Textos, una vez cargado el núcleo
	local ES = { esMX = true, esES = true }
	local EN = { enUS = true, enGB = true }
	-- 1.5.8 (integración): el paquete de tu idioma antes de que exista el núcleo. En el juego Alfa_Idioma
	-- carga ANTES que Alfa (OptionalDeps), así que mientras carga el motor ya se sabe tu idioma, pero el
	-- diccionario del núcleo todavía no existe: lo que la ventana nombra al cargar (sus páginas, pestañas y
	-- secciones: «Tu guía», «Acerca de», «Lo que cambiaste») salía en INGLÉS en alemán, francés, etc., y los
	-- módulos, que llegan después, ya en tu idioma (pestañas partidas en dos). Ahora se lee el mismo paquete
	-- que leerá el núcleo (Alfa_Textos_<idioma>, el que carga Alfa_Nucleo/CargaIdioma.lua; aquí se pide una
	-- sola vez si aún no está): la misma traducción al cargar y al usar.
	local paquetes, pedido = nil, {}
	local function paquete(loc)
		if type(loc) ~= "string" or ES[loc] or EN[loc] then return nil end
		local todos = rawget(_G, "AlfaNucleoIdiomas")
		local d = type(todos) == "table" and todos[loc] or nil
		if d == nil and not pedido[loc] then
			pedido[loc] = true
			-- (1.8.2 (1): por B.CargarPaquete, medido como los demás paquetes)
			if type(B) == "table" and B.CargarPaquete then B.CargarPaquete("Alfa_Textos_" .. loc) end
			todos = rawget(_G, "AlfaNucleoIdiomas")
			d = type(todos) == "table" and todos[loc] or nil
		end
		paquetes = d
		return type(d) == "table" and d or nil
	end
	if type(B) == "table" then
		-- 1.5.0 (oleada 3): el inglés de la interfaz propia (lo lee el buscador de la ventana).
		B.Ingles = M.EN
		function B.T(es)
			if type(es) ~= "string" or es == "" then return es end
			if not dic then
				local Nu = rawget(_G, "AlfaNucleo")
				if type(Nu) == "table" and type(Nu.Textos) == "function" then dic = Nu.Textos(M.EN or {}) end
			end
			if dic then return dic[es] end
			local loc = GetLocale and GetLocale()
			if ES[loc] then return es end
			local d = paquetes or paquete(loc)
			local v = type(d) == "table" and d[es] or nil
			if v ~= nil then return v end
			local en = M.EN
			return (type(en) == "table" and en[es]) or es
		end
	end
end

