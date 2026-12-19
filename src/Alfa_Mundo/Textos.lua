-- Alfa - Mundo: textos en inglés (el español es el idioma principal). GPL-3.0.
local _, M = ...

M.EN = {
	-- 1.5.1 (mapa): servicios, pasos que siguen, «Seguirme» y la última vista
	["Seguirme"] = "Follow me",
	["El mapa va tras de ti mientras caminas. Se apaga solo al arrastrar el mapa."] = "The map follows you as you walk. It turns off by itself when you drag the map.",
	["Buzón"] = "Mailbox",
	["Banco"] = "Bank",
	["Casa de subastas"] = "Auction house",
	["Establos"] = "Stables",
	["Lo que sigue: %d"] = "Coming up: %d",
	["Paso %d de la guía"] = "Guide step %d",
	["Los buzones, el banco, la casa de subastas y los establos de tu zona. Clic: la flecha te lleva."] = "Mailboxes, the bank, the auction house and the stables in your zone. Click: the arrow takes you there.",
	["Al reabrir el mapa pronto, volver a donde lo dejé"] = "When I reopen the map soon, go back to where I left it",
	["Si lo cierras y lo vuelves a abrir antes de tres minutos, el mapa queda donde lo estabas mirando. Si no, se abre sobre ti."] = "If you close it and open it again within three minutes, the map stays where you were looking. Otherwise it opens on you.",
	-- 1.5.0 (oleada 3, B1): los raros y tesoros en el mapa (RarosPines.lua)
	["Tesoro"] = "Treasure",
	["Lo viste hace %s."] = "You saw it %s ago.",
	["Clic: su ficha"] = "Click: its card",
	["Mayús+clic: la flecha hasta ahí"] = "Shift-click: point the arrow there",
	-- 1.4.0 (diario): mejoras del día a día
	["Llévame"] = "Take me there",
	["Un vuelo que no conoces"] = "A flight path you don't know",
	["A %d yd está %s. Háblale al maestro de vuelo para aprender el vuelo: luego te ahorra el camino."] = "%d yd away is %s. Talk to the flight master to learn the flight path: it saves you the walk later.",
	["Avisar al pasar cerca de un vuelo que no conoces"] = "Tell me when I pass near a flight path I don't know",
	-- 1.3.8 (mundo): Toma el grifo, peligros del camino, misiones por color, la pausa, Lya y tu hora, festejos, busco grupo, la ficha y compartir
	["Misiones por color"] = "Quests by color",
	["Quien te da misiones en tu zona que ya puedes tomar: verde fácil, amarillo buena, naranja difícil y rojo peligrosa para tu nivel. Se arman al abrir el mapa de Alfa."] = "Quest givers in your zone you can take now: green easy, yellow good, orange hard and red dangerous for your level. Built when you open Alfa's map.",
	["Fácil"] = "Easy",
	["Buena para ti"] = "Good for you",
	["Difícil"] = "Hard",
	["Peligrosa"] = "Dangerous",
	["Misión %d"] = "Quest %d",
	["Nivel %d · %s"] = "Level %d · %s",
	["¿Qué misiones me quedan bien aquí?"] = "Which quests suit me here?",
	["En el mapa de Alfa, la capa «Misiones por color» marca a quien te da misiones en tu zona: verde fácil, amarillo buena, naranja difícil y rojo peligrosa para tu nivel."] = "On Alfa's map, the \"Quests by color\" layer marks quest givers in your zone: green easy, yellow good, orange hard and red dangerous for your level.",
	-- Página y módulo
	["Mundo"] = "World",
	-- 1.3.6
	["El mapa de Alfa: el mundo entero, tus marcadores y capas"] = "Alfa's map: the whole world, your markers and layers",
	["Tu mapa"] = "Your map",
	["El mundo entero en un mapa"] = "The whole world on one map",
	["Todo Azeroth en un solo lienzo: acerca con la rueda, arrastra para moverte y pon tus marcadores con clic derecho."] = "All of Azeroth on one canvas: zoom with the wheel, drag to move around and place your markers with a right-click.",
	["Tu tecla del mapa (%s) lo abre."] = "Your map key (%s) opens it.",
	["Para abrirlo con la tecla del mapa, enciende «Abrir el mapa de Alfa con la tecla del mapa» abajo."] = "To open it with the map key, turn on \"Open Alfa's map with the map key\" below.",
	["%s abre este mapa"] = "%s opens this map",
	["La tecla del mapa abre este mapa"] = "The map key opens this map",
	["1 marcador"] = "1 marker",
	["%d marcadores"] = "%d markers",
	["Abrir el mapa"] = "Open the map",
	["Ir al mapa del juego"] = "Go to the game's map",
	["El mapa a tu gusto"] = "The map your way",
	["Activar el modo limpio"] = "Turn on clean mode",
	["Salir del modo limpio"] = "Leave clean mode",
	["%d capas ocultas. Al salir vuelven como estaban."] = "%d layers hidden. Leaving brings them back as they were.",
	["Encendido"] = "On",
	["Apagado"] = "Off",
	["Todo lo que se pinta en tus mapas, en un solo lugar. Lo de otros módulos de Alfa también llega aquí."] = "Everything drawn on your maps, in one place. What Alfa's other modules add shows up here too.",
	["%d de %d encendidas"] = "%d of %d on",
	["Elegir capas"] = "Choose layers",
	["Borrar todos"] = "Delete all",
	["¿Borrar todos tus marcadores?"] = "Delete all your markers?",
	["Se borran los %d marcadores de todos tus personajes. No se puede deshacer."] = "All %d markers are deleted for all your characters. This cannot be undone.",
	["Clic en uno: el mapa de Alfa va hasta él. «Seguir» pone la flecha y la ruta; la huella del grupo lo comparte con quien use Alfa."] = "Click one: Alfa's map goes to it. \"Follow\" sets the arrow and the route; the pack's paw shares it with whoever uses Alfa.",
	["Clic en uno: el mapa de Alfa va hasta él. «Seguir» pone la flecha y la ruta."] = "Click one: Alfa's map goes to it. \"Follow\" sets the arrow and the route.",
	["El mapa de Alfa"] = "Alfa's map",
	["Abrir el mapa de Alfa con la tecla del mapa"] = "Open Alfa's map with the map key",
	["La tecla del mapa (M) abre el de Alfa; en él, un botón te lleva al del juego. Apágalo y vuelve a abrir el del juego. También puedes darle su tecla en Opciones > Teclado > Alfa."] = "The map key (M) opens Alfa's map; a button there takes you to the game's. Turn it off and M opens the game's again. You can also give it its own key in Options > Keybindings > Alfa.",
	["Botones de Alfa en el mapa del juego"] = "Alfa's buttons on the game's map",
	["Junto a la lupa del mapa del juego: las capas, el modo limpio y «Mapa de Alfa» para cambiar al de Alfa."] = "Next to the game map's magnifying glass: layers, clean mode and \"Alfa's map\" to switch to Alfa's.",
	["Marcadores con Mayús+clic derecho en el mapa del juego"] = "Markers with Shift-right-click on the game's map",
	["El clic derecho solo sigue alejando el mapa del juego, como siempre."] = "A plain right-click still zooms the game's map out, as always.",
	["Recibir marcadores de tu grupo"] = "Receive markers from your group",
	["Lo que comparte alguien de tu grupo con Alfa llega a tus marcadores, con su nombre, y te avisa para seguirlo."] = "What someone in your group shares with Alfa lands in your markers, with their name, and lets you know so you can follow it.",
	["Capas en la lupa del mapa del juego"] = "Layers in the game map's magnifying glass",
	["El menú de la lupa del mapa del juego tiene también todas las capas de Alfa."] = "The game map's magnifying glass menu also lists every Alfa layer.",
	["Cómo se ven las zonas sin descubrir"] = "How undiscovered areas look",
	["Ocultas como en el juego, reveladas, o reveladas con un tono más frío para saber dónde no has estado."] = "Hidden as in the game, revealed, or revealed in a cooler tint so you know where you have not been.",
	["Ocultas"] = "Hidden",
	["Reveladas"] = "Revealed",
	["Reveladas con otro tono"] = "Revealed and tinted",
	["Más detalle al acercar el mapa"] = "More detail as you zoom in on the map",
	["Qué se pinta en tus mapas"] = "What your maps show",
	["El mapa de Alfa, el del juego y el minimapa. Si algo te estorba, apágalo aquí; los otros módulos de Alfa agregan sus capas a esta misma lista."] = "Alfa's map, the game's and the minimap. If something is in the way, turn it off here; Alfa's other modules add their layers to this same list.",
	["Cómo se usa"] = "How to use it",
	["Rueda del ratón: acercar o alejar donde está el cursor. Arrastrar: mover el mapa (al soltar rápido sigue un poco). Doble clic: acercar."] = "Mouse wheel: zoom in or out where the cursor is. Drag: move the map (let go fast and it glides a little). Double-click: zoom in.",
	["Clic derecho (o Mayús+clic): un marcador ahí. Ctrl+clic: la flecha y la ruta te llevan ahí sin guardar nada."] = "Right-click (or Shift-click): a marker there. Ctrl-click: the arrow and the route take you there without saving anything.",
	["Clic en un marcador: su ficha (cambiarlo, compartirlo, borrarlo o seguirlo). Mayús+clic: seguirlo de una vez. Clic derecho en cualquier otro pin: seguirlo o guardarlo como marcador."] = "Click a marker: its card (change, share, delete or follow it). Shift-click: follow it right away. Right-click any other pin: follow it or save it as a marker.",
	["/alfa mapa abre el mapa, /alfa limpio cambia el modo limpio y /alfa mundo abre esta página."] = "/alfa mapa opens the map, /alfa limpio switches clean mode and /alfa mundo opens this page.",
	["Abre o cierra el mapa de Alfa"] = "Opens or closes Alfa's map",
	["Abrir o cerrar el mapa de Alfa"] = "Open or close Alfa's map",
	["Cambia el modo limpio del mapa"] = "Switches the map's clean mode",
	["Modo limpio encendido: solo tú, tu grupo, tus marcadores y la guía."] = "Clean mode on: only you, your group, your markers and the guide.",
	["Modo limpio apagado: tus capas volvieron como estaban."] = "Clean mode off: your layers are back as they were.",

	-- Grupos
	["Lo esencial"] = "The essentials",
	["Tus marcadores"] = "Your markers",
	["Guía"] = "Guide",
	["Misiones"] = "Quests",
	["Raros y tesoros"] = "Rares and treasures",
	["Viaje y servicios"] = "Travel and services",
	["Zonas"] = "Zones",
	["Otros"] = "Other",

	-- Capas
	["Tu grupo"] = "Your group",
	["Tus compañeros de grupo y de banda en el mapa de Alfa."] = "Your party and raid members on Alfa's map.",
	["Siguiente paso de la guía"] = "The guide's next step",
	["El destino de la flecha, su camino y las otras metas del paso, en el mapa."] = "The arrow's target, its way there and the step's other goals, on the map.",
	["Línea de la ruta"] = "Route line",
	["El camino hasta el destino dibujado en el mapa."] = "The way to the target drawn on the map.",
	["Pasos que siguen, numerados"] = "Numbered steps ahead",
	["Un pin pequeño con su número donde te llevan los próximos pasos."] = "A small numbered pin where the next steps take you.",
	["La guía en el minimapa"] = "The guide on the minimap",
	["El destino de la flecha y sus zonas en el minimapa."] = "The arrow's target and its areas on the minimap.",
	["Ruta en el minimapa"] = "Route on the minimap",
	["La línea del camino también en el minimapa."] = "The route line on the minimap too.",
	["Enciende primero la guía en el minimapa."] = "Turn on the guide on the minimap first.",
	["Misiones que puedes aceptar"] = "Quests you can accept",
	["Un signo de exclamación sobre quien te da misiones de tu nivel."] = "An exclamation mark over whoever offers quests at your level.",
	["Dónde entregar"] = "Where to turn in",
	["Un signo de interrogación sobre quien recibe una misión ya lista."] = "A question mark over whoever takes a finished quest.",
	["Objetivos de tus misiones"] = "Your quest objectives",
	["Zonas de enemigos, objetos y lugares de las misiones de tu registro."] = "Enemy areas, items and places for the quests in your log.",
	["Misiones en el minimapa"] = "Quests on the minimap",
	["Los mismos marcadores de misiones en el minimapa."] = "The same quest markers on the minimap.",
	["Necesita la base de misiones (página Misiones)."] = "Needs the quest database (Questing page).",
	["Raros en el mapa"] = "Rares on the map",
	["Cada lugar conocido donde aparece un enemigo raro."] = "Every known spot where a rare enemy appears.",
	["Tesoros en el mapa"] = "Treasures on the map",
	["Cada cofre o tesoro conocido."] = "Every known chest or treasure.",
	["Raros en el minimapa"] = "Rares on the minimap",
	["Los raros también en el minimapa."] = "Rares on the minimap too.",
	["Tesoros en el minimapa"] = "Treasures on the minimap",
	["Los tesoros también en el minimapa."] = "Treasures on the minimap too.",
	["Los raros están apagados (página Descubrimiento)."] = "Rares are turned off (Discovery page).",
	["Entradas de mazmorras"] = "Dungeon entrances",
	["Cada entrada de mazmorra y banda con su rango de niveles. Clic: su página; Mayús+clic: la flecha te lleva."] = "Every dungeon and raid entrance with its level range. Click: its page; Shift-click: the arrow takes you there.",
	["Entradas y salidas"] = "Entrances and exits",
	["Salidas de zona"] = "Zone exits",
	["Por dónde se pasa a otra zona (caminos, pasos, túneles y puertas), con una flecha hacia ella y su rango de niveles. Se ven al acercarte a una zona."] = "Where you cross into another zone (roads, passes, tunnels and gates), with an arrow toward it and its level range. They show up as you zoom into a zone.",
	["Portales"] = "Portals",
	["Los portales a pie que puedes usar, con a dónde llevan."] = "The walk-in portals you can use, with where they lead.",
	["Hacia %s"] = "To %s",
	["Hacia %s (niv. %s)"] = "To %s (lvl %s)",
	["Portal a %s"] = "Portal to %s",
	["En el mapa de Alfa, clic: seguirla con la flecha o guardarla como marcador."] = "On Alfa's map, click: follow it with the arrow or save it as a marker.",
	["Puntos de vuelo"] = "Flight points",
	["Los maestros de vuelo de tu facción y los neutrales: verdes si ya los conoces, ámbar con «?» si te falta descubrirlos. Clic: seguirlo con la flecha."] = "Flight masters of your faction and neutral ones: green when known, amber with \"?\" when you still have to discover them. Click: follow it with the arrow.",
	["Barcos, zepelines y tranvía"] = "Boats, zeppelins and tram",
	["Muelles y torres de zepelín, con a dónde van."] = "Docks and zeppelin towers, with where they go.",
	["Posadas"] = "Inns",
	["Posaderos; se marca el de tu piedra de hogar."] = "Innkeepers; your Hearthstone's is marked.",
	["Servicios"] = "Services",
	["Buzones, entrenadores, banco, subasta, reparar…"] = "Mailboxes, trainers, bank, auction house, repairs...",
	["Iconos de viaje en el minimapa"] = "Travel icons on the minimap",
	["Vuelos, barcos y posadas también en el minimapa."] = "Flights, boats and inns on the minimap too.",
	["Servicios en el minimapa"] = "Services on the minimap",
	["Los servicios también en el minimapa."] = "Services on the minimap too.",
	["Enciende primero los servicios."] = "Turn on services first.",
	["Zonas sin descubrir"] = "Undiscovered areas",
	["Muestra lo que aún no exploras, con un tono más frío para distinguirlo."] = "Shows what you have not explored yet, in a cooler tint to tell it apart.",
	["Niveles de zona"] = "Zone levels",
	["El rango de niveles de cada zona, con color según tu nivel."] = "Each zone's level range, coloured for your level.",
	["Nombres de zona"] = "Zone names",
	["El nombre de cada zona sobre el mapa de Alfa."] = "Each zone's name on Alfa's map.",
	["Coordenadas en el mapa"] = "Coordinates on the map",
	["Tu posición y la del cursor bajo el mapa."] = "Your position and the cursor's under the map.",
	["Coordenadas en el minimapa"] = "Coordinates on the minimap",
	["Tu posición en la parte de abajo del minimapa."] = "Your position at the bottom of the minimap.",
	["Se queda en el modo limpio."] = "Stays in clean mode.",
	["En los mapas"] = "On the maps",
	["Tus marcadores en el mapa de Alfa y en el del juego."] = "Your markers on Alfa's map and on the game's.",
	["En el minimapa"] = "On the minimap",
	["Tus marcadores también en el minimapa, cuando estás cerca."] = "Your markers on the minimap too, when you are close.",

	-- Panel de capas
	["Capas del mapa"] = "Map layers",
	["Cerrar"] = "Close",
	["Modo limpio"] = "Clean mode",
	["%d capas ocultas. Apágalo para volver a verlas."] = "%d layers hidden. Turn it off to see them again.",
	["Solo tú, tu grupo, tus marcadores y el siguiente paso de la guía."] = "Only you, your group, your markers and the guide's next step.",
	["Un clic y queda solo lo esencial: tú, tu grupo, tus marcadores y el siguiente paso de la guía."] = "One click leaves only the essentials: you, your group, your markers and the guide's next step.",
	["Más opciones"] = "More options",
	["Abrir el mapa de Alfa"] = "Open Alfa's map",

	-- Ventana del mapa
	["Mapa del mundo"] = "World map",
	["Azeroth"] = "Azeroth",
	["Ajustes del mapa"] = "Map settings",
	-- 1.3.6
	["El estilo del mapa (terreno como el minimapa, o el arte clásico) y la página Mundo, con todas las opciones del mapa."] = "The map style (terrain like the minimap, or the classic art) and the World page, with all the map options.",
	-- 1.3.6
	["Más opciones en la página Mundo"] = "More options on the World page",
	-- 1.5.0: el estilo terreno volvió (los mosaicos del minimapa, como en la 1.4.6)
	["Estilo del mapa"] = "Map style",
	["Terreno, como el minimapa"] = "Terrain, like the minimap",
	["Clásico, el arte pintado del juego"] = "Classic, the game's painted art",
	["Este cliente no carga los mosaicos del minimapa: se ve el arte pintado."] = "This client does not load the minimap tiles: the painted art is shown.",
	["Terreno: al acercarte se ve el suelo real del minimapa, con sus montañas, ríos y tonos. Clásico: solo el mapa pintado del juego."] = "Terrain: zooming in shows the minimap's real ground, with its mountains, rivers and tones. Classic: only the game's painted map.",
	["Llévame a… (vuelo, posada, banco)"] = "Take me to... (flight, inn, bank)",
	["Abre el mapa del juego en esta misma zona. En combate el mapa del juego no se abre desde Alfa."] = "Opens the game's map on this same zone. In combat the game's map does not open from Alfa.",
	["Deja solo lo esencial: tú, tu grupo, tus marcadores y el siguiente paso de la guía."] = "Leaves only the essentials: you, your group, your markers and the guide's next step.",
	["Elige qué se ve en el mapa: guía, misiones, raros, viajes, zonas y lo que agregan otros módulos."] = "Choose what the map shows: guide, quests, rares, travel, zones and what other modules add.",
	["Tu lista: síguelos con la flecha, compártelos con el grupo, cámbialos o bórralos."] = "Your list: follow them with the arrow, share them with your group, change or delete them.",
	["Centrar en mí"] = "Center on me",
	["Aquí el juego no da tu posición (por ejemplo, dentro de una mazmorra)."] = "The game gives no position here (inside a dungeon, for example).",
	["Este cliente no da el arte del mapa"] = "This client gives no map art",
	["No se puede dibujar el mapa continuo. El mapa del juego sigue funcionando con todas las capas de Alfa."] = "The seamless map cannot be drawn. The game's map still works with all of Alfa's layers.",
	["Acercar"] = "Zoom in",
	["Alejar"] = "Zoom out",
	["Rueda: zoom  \194\183  Arrastra: mover  \194\183  Clic derecho: marcador  \194\183  Ctrl+clic: llévame"] = "Wheel: zoom  \194\183  Drag: move  \194\183  Right-click: marker  \194\183  Ctrl-click: take me there",
	["Niveles %s"] = "Levels %s",
	["Nivel %s"] = "Level %s",
	["Tú"] = "You",
	["Cursor"] = "Cursor",
	["Destino"] = "Target",
	["%s (%s)"] = "%s (%s)",
	["Ahí no hay ninguna zona: pon el marcador sobre tierra."] = "There is no zone there: place the marker on land.",
	["Cambiar el tamaño"] = "Resize",
	["Con la interfaz de mando el mapa del juego se abre con su tecla."] = "With the gamepad interface the game's map opens with its own key.",
	["En combate el mapa del juego no se abre desde Alfa: usa el de Alfa."] = "In combat the game's map does not open from Alfa: use Alfa's.",

	-- Mapa del juego
	["Alfa: capas del mapa"] = "Alfa: map layers",
	["Capas de Alfa: elige qué se ve en el mapa"] = "Alfa's layers: choose what the map shows",
	["Modo limpio: solo tú, tu grupo, tus marcadores y la guía"] = "Clean mode: only you, your group, your markers and the guide",
	["Mapa de Alfa"] = "Alfa's map",
	["Capas de Alfa"] = "Alfa layers", -- 1.3.2: el mismo nombre en la lupa, el botón y el panel
	["Cambia al mapa de Alfa en esta zona: todo el mundo en un solo mapa, con zoom y tus marcadores."] = "Switches to Alfa's map on this zone: the whole world on one map, with zoom and your markers.",

	-- Marcadores
	["Huella"] = "Paw print",
	["Lobo"] = "Wolf",
	["Cofre"] = "Chest",
	["Peligro"] = "Danger",
	["Misión"] = "Quest",
	["Mazmorra"] = "Dungeon",
	["Enemigo raro"] = "Rare enemy",
	["Recurso"] = "Resource",
	["Pesca"] = "Fishing",
	["Oro"] = "Gold",
	["Comercio"] = "Trade",
	["Posada"] = "Inn",
	["Verde de la manada"] = "Pack green",
	["Ámbar"] = "Amber",
	["Rojo"] = "Red",
	["Naranja"] = "Orange",
	["Arena"] = "Sand",
	["Azul"] = "Blue",
	["Violeta"] = "Violet",
	["Lavanda"] = "Lavender",
	["Blanco"] = "White",
	["Lugar desconocido"] = "Unknown place",
	["Marcador"] = "Marker",
	["Marcador borrado"] = "Marker deleted",
	["Deshacer"] = "Undo",
	["Ahí no se puede poner la flecha."] = "The arrow cannot be set there.",
	["La ruta te lleva a %s. La flecha está apagada: enciéndela en Ajustes > Guía para verla."] = "The route takes you to %s. The arrow is turned off: turn it on in Settings > Guide to see it.",
	["La flecha te lleva a %s."] = "The arrow takes you to %s.",
	["Únete a un grupo para compartir tus marcadores."] = "Join a group to share your markers.",
	["Las cuentas de prueba no pueden compartir: el juego no lo permite."] = "Trial accounts cannot share: the game does not allow it.",
	["Dentro de una instancia el juego no deja compartir: sale solo cuando salgas."] = "Inside an instance the game does not allow sharing: it goes out on its own when you leave.",
	["Este cliente no deja compartir marcadores."] = "This client does not allow sharing markers.",
	["%s se compartirá con tu grupo al salir de la instancia."] = "%s will be shared with your group when you leave the instance.",
	["Compartiste %s con tu grupo."] = "You shared %s with your group.",
	["El juego no dejó compartir el marcador ahora. Prueba en un momento."] = "The game did not let the marker be shared right now. Try again in a moment.",
	["%s compartió un marcador"] = "%s shared a marker",
	["Compartido por %s"] = "Shared by %s",
	["La flecha te lleva aquí."] = "The arrow takes you here.",
	["Clic: opciones  \194\183  Mayús+clic: seguir"] = "Click: options  \194\183  Shift-click: follow",
	["Seguir (flecha y ruta)"] = "Follow (arrow and route)",
	["Guardar como marcador"] = "Save as a marker",

	-- Ficha de un marcador
	["Nuevo marcador"] = "New marker",
	["Nombre del marcador"] = "Marker name",
	["Ícono"] = "Icon",
	["Color"] = "Colour",
	["Borrar"] = "Delete",
	["Compartir con el grupo"] = "Share with the group",
	["Quien use Alfa en tu grupo lo recibe y puede seguirlo."] = "Whoever uses Alfa in your group receives it and can follow it.",
	["Guardar"] = "Save",
	["Seguir"] = "Follow",
	["Guardar y seguir"] = "Save and follow",
	["Marcador puesto: %s."] = "Marker placed: %s.",
	["de %s"] = "from %s",

	-- Lista de marcadores
	["Cambiar o borrar"] = "Change or delete",
	["Ver en el mapa de Alfa"] = "See it on Alfa's map",
	["Dejar"] = "Stop",
	["Buscar por nombre, zona o quién lo mandó"] = "Search by name, zone or who sent it",
	["Ninguno coincide"] = "No match",
	["Prueba con otra palabra."] = "Try another word.",
	["Todavía no tienes marcadores"] = "You have no markers yet",
	["Haz clic derecho (o Mayús+clic) en el mapa donde quieras uno: le pones nombre, ícono y color, y la flecha te lleva cuando quieras."] = "Right-click (or Shift-click) the map where you want one: give it a name, an icon and a colour, and the arrow takes you there whenever you like.",
	["Abre el mapa y haz clic derecho (o Mayús+clic) donde quieras uno: le pones nombre, ícono y color, y la flecha te lleva cuando quieras. En el mapa del juego, Mayús+clic derecho."] = "Open the map and right-click (or Shift-click) where you want one: give it a name, an icon and a colour, and the arrow takes you there whenever you like. On the game's map, Shift-right-click.",
	["Clic en uno: el mapa va hasta él. Clic derecho en el mapa: uno nuevo."] = "Click one: the map goes to it. Right-click the map: a new one.",

	-- Tu camino en el mapa (Trayecto.lua, 1.2.1)
	["Tu camino [mapa]"] = "Your way",
	["Clic: el mapa muestra todo el camino, de ti al destino."] = "Click: the map shows the whole way, from you to the destination.",
	["En vuelo a %s"] = "Flying to %s",
	["tu destino"] = "your destination",
	["%d yd"] = "%d yd",
	["Tu vuelo en el mapa"] = "Your flight on the map",
	["Mientras vuelas en grifo, la línea de tu viaje en el mapa de Alfa: por dónde vas y dónde aterrizas."] = "While you fly on a gryphon, your trip's line on Alfa's map: where you are and where you land.",
	-- 1.2.9: lo que te falta en tu zona (Descubrir.lua)
	["tu zona"] = "your zone",
	["Por descubrir"] = "Undiscovered",
	["Un rincón de %s que todavía no pisas."] = "A corner of %s you haven't set foot in yet.",
	["Descubrir aquí te dio %d de experiencia la última vez."] = "Discovering here gave you %d experience last time.",
	["Descubrirlo te da experiencia."] = "Discovering it gives you experience.",
	["Maestro de vuelo"] = "Flight master",
	["Te falta este vuelo: háblale al maestro de vuelo para aprenderlo."] = "You're missing this flight path: talk to the flight master to learn it.",
	["Clic: la flecha te lleva."] = "Click: the arrow takes you there.",
	["¿Qué me falta por explorar en esta zona?"] = "What's left to explore in this zone?",
	["En el mapa de Alfa, la capa «Por descubrir» marca los rincones de tu zona que no has pisado, y «Vuelos que te faltan» los maestros de vuelo que aún no conoces. Clic en un vuelo y la flecha te lleva."] = "On Alfa's map, the \"Undiscovered\" layer marks the corners of your zone you haven't visited, and \"Missing flight paths\" the flight masters you don't know yet. Click a flight path and the arrow takes you there.",
	["Vuelos que te faltan"] = "Missing flight paths",
	["Los maestros de vuelo de tu zona que todavía no conoces, resaltados. Clic: la flecha te lleva."] = "The flight masters in your zone you don't know yet, highlighted. Click: the arrow takes you there.",
	["Los rincones de tu zona que todavía no pisas, con la experiencia que da descubrirlos."] = "The corners of your zone you haven't visited yet, with the experience discovering them gives.",
	-- 1.3.0: los peligros de tu zona (Peligros.lua) y el modo explorador
	["Peligros"] = "Dangers",
	["Los élites y los raros de tu zona que te pueden ganar: en rojo los que te pasan por mucho. Se arman al abrir el mapa de Alfa."] = "The elites and rares in your zone that can beat you: in red the ones far above your level. They're gathered when you open Alfa's map.",
	["Raro élite"] = "Elite rare",
	["Raro"] = "Rare",
	["Élite"] = "Elite",
	["Criatura peligrosa"] = "Dangerous creature",
	["%s, nivel %s"] = "%s, level %s",
	["Muy peligroso para tu nivel: mejor con grupo o rodéalo."] = "Very dangerous for your level: better with a group, or go around it.",
	["Pega fuerte: ve con cuidado y con la vida llena."] = "It hits hard: be careful and go in at full health.",
	["¿Qué es peligroso en esta zona?"] = "What's dangerous in this zone?",
	["En el mapa de Alfa, la capa «Peligros» marca los élites y los raros de tu zona que te pueden ganar: en rojo los que te pasan por mucho. Se arma al abrir el mapa."] = "On Alfa's map, the \"Dangers\" layer marks the elites and rares in your zone that can beat you: in red the ones far above your level. It's gathered when you open the map.",
	["Modo explorador"] = "Explorer mode",
	["Tu zona"] = "Your zone",
	["¡Explorada completa!"] = "Fully explored!",
	["Te falta 1 rincón."] = "1 corner left.",
	["Te faltan %d rincones."] = "%d corners left.",
	["%d de %d rincones"] = "%d of %d corners",
	["Sal a explorar"] = "Go explore",
	["Aquí verás cuánto llevas descubierto de cada zona de tu continente."] = "Here you'll see how much of each zone on your continent you've discovered.",
	["%d de %d zonas completas"] = "%d of %d zones complete",
	-- 1.3.7: los atajos del mapa la primera vez, y los plurales
	["Así se usa el mapa de Alfa"] = "How to use Alfa's map",
	["Clic derecho: pon un marcador ahí."] = "Right-click: put a marker there.",
	["Ctrl+clic: la flecha te lleva ahí."] = "Ctrl+click: the arrow takes you there.",
	["Rueda: acerca y aleja. Arrastra para moverte."] = "Wheel: zoom in and out. Drag to move around.",
	["Entendido"] = "Got it",
	["%d capa oculta. Al salir vuelve como estaba."] = "%d layer hidden. It comes back as it was when you leave.",
	["%d capa oculta. Apágalo para volver a verla."] = "%d layer hidden. Turn it off to see it again.",
	["Se borra tu marcador, el de todos tus personajes. No se puede deshacer."] = "Your marker is deleted, for all your characters. This can't be undone.",
	["En esta página, cuánto llevas descubierto de cada zona de tu continente y lo que te falta."] = "On this page, how much of each zone on your continent you've discovered and what's left.",
	-- 1.3.7c: tu camino de hoy (Rastro.lua) y la distancia de los pines (DistanciaPines.lua)
	["Tu camino de hoy"] = "Your trail today",
	["Por dónde pasaste hoy en puntitos (tenues los de la mañana) y una huella donde empezaste. Ayer, apenas marcado, y los tramos que la flecha rodea porque te atoraste."] = "Where you walked today as little dots (the morning's faded) and a footprint where you started. Yesterday barely marked, and the stretches the arrow goes around because you got stuck.",
	["La distancia en el cuadro de los pines"] = "Distance in pin tooltips",
	["Al pasar el ratón por un pin del minimapa o de los mapas: a cuántas yardas está y hacia dónde."] = "When you hover a pin on the minimap or the maps: how many yards away it is and in which direction.",
	["Aquí mismo"] = "Right here",
	["A %s, %s"] = "%s %s",
	["al norte"] = "north",
	["al noroeste"] = "northwest",
	["al oeste"] = "west",
	["al suroeste"] = "southwest",
	["al sur"] = "south",
	["al sureste"] = "southeast",
	["al este"] = "east",
	["al noreste"] = "northeast",
	-- 1.3.9 (bandos): buscar un lugar, la leyenda y la nota de un marcador
	["Buscar un lugar"] = "Find a place",
	["Buscar un lugar y leyenda"] = "Find a place and legend",
	["Escribe una zona, una ciudad o uno de tus marcadores y el mapa va hasta ahí. Sin escribir nada, la leyenda: qué pinta cada capa."] = "Type a zone, a city or one of your markers and the map goes there. With nothing typed, the legend: what each layer draws.",
	["Una zona, una ciudad o un marcador"] = "A zone, a city or a marker",
	["Leyenda del mapa"] = "Map legend",
	["%d lugar"] = "%d place",
	["%d lugares"] = "%d places",
	["Se ve"] = "Shown",
	["Oculta"] = "Hidden",
	["Continente"] = "Continent",
	["Zona"] = "Zone",
	["Ciudad"] = "City",
	["Tu marcador"] = "Your marker",
	["Ningún lugar con ese nombre"] = "No place with that name",
	["Prueba con otra palabra o con parte del nombre."] = "Try another word or part of the name.",
	["Una nota (opcional)"] = "A note (optional)",
	-- 1.4.0 (agente mundo)
	["Tu destino"] = "Your destination",
	["Entrenador de tu clase"] = "Your class trainer",
	["Entrenador de %s"] = "%s trainer",
	["Vende comida y agua"] = "Sells food and water",
	["Repara tu equipo"] = "Repairs your gear",
	["¿Dónde entreno y dónde compro agua?"] = "Where do I train and buy water?",
	["En el mapa de Alfa, «Tus entrenadores» marca al de tu clase y a los de tus oficios en tu zona, y «Comida, agua y reparación» a quien te vende provisiones y te repara. Clic en uno y la flecha te lleva."] = "On Alfa's map, \"Your trainers\" marks your class trainer and your professions' trainers in your zone, and \"Food, water and repairs\" who sells you supplies and repairs your gear. Click one and the arrow takes you there.",
	["Escribe a quién o a dónde: /alfa ir <nombre>."] = "Type who or where: /alfa ir <name>.",
	["En combate no busco: en cuanto termine la pelea te llevo."] = "Not during combat: as soon as the fight ends I'll take you.",
	["No encontré «%s». Prueba con parte del nombre, o elige en «Llévame a…»."] = "I couldn't find \"%s\". Try part of the name, or pick it in \"Take me to...\".",
	["¿Cómo llego con alguien sin saber dónde está?"] = "How do I reach someone without knowing where they are?",
	["Escribe /alfa ir y su nombre (un PNJ, una zona, una ciudad o uno de tus marcadores): la flecha te lleva al más cercano."] = "Type /alfa ir and its name (an NPC, a zone, a city or one of your markers): the arrow takes you to the nearest one.",
	["%d peligros aquí"] = "%d dangers here",
	["Tus entrenadores"] = "Your trainers",
	["El entrenador de tu clase y los de tus oficios en tu zona. Clic: la flecha te lleva."] = "Your class trainer and your professions' trainers in your zone. Click: the arrow takes you.",
	["Comida, agua y reparación"] = "Food, water and repairs",
	["Quien te vende comida y agua y quien te repara el equipo en tu zona. Clic: la flecha te lleva."] = "Who sells you food and water and who repairs your gear in your zone. Click: the arrow takes you.",
	["Horarios de barcos con La Jauría"] = "Boat timetables with La Jauría",
}
-- 1.4.2: «Limpiar mapa» en el mapa de la M
M.EN["Limpiar mapa"] = "Clean map"
M.EN["Ver todo"] = "Show all"
M.EN["Escondí %d tipos de íconos de Alfa. Un clic y vuelven como estaban."] = "I hid %d kinds of Alfa icons. One click and they come back as they were."
M.EN["Esconde los íconos de Alfa que no son esenciales: quedan tú, tu grupo, tus marcadores y la guía. Un clic más y vuelven."] = "Hides Alfa's non-essential icons: you, your group, your markers and the guide stay. One more click and they come back."

-- 1.4.3: experiencia de usuario (área uxb)
M.EN["Borrar la búsqueda"] = "Clear the search"

-- 1.4.9: los niveles de zona de Alfa (Niveles.lua) y el nombre de un oficio sin nombre (Servicios.lua)
M.EN["tu oficio"] = "your profession"
M.EN["Ya calculé los niveles de cada zona. Escribe /alfa niveles otra vez para verlos."] = "I worked out the level range of every zone. Type /alfa niveles again to see them."
M.EN["Estoy calculando los niveles de cada zona con los datos de Alfa; tardo unos segundos. Abre el mapa de Alfa si no avanza."] = "I'm working out the level range of every zone from Alfa's data; it takes a few seconds. Open Alfa's map if it doesn't move along."
M.EN["No sé los niveles de esta zona."] = "I don't know this zone's levels."
M.EN["%s: niveles %d-%d."] = "%s: levels %d-%d."

-- 1.5.0 (paquete 5, Mundo): niveles del juego, raros con su reloj (R54), salidas de la red a pie, mapas de otra versión (C13)
M.EN["%s: %d-%d (el juego dice %s)"] = "%s: %d-%d (the game says %s)"
M.EN["Lo viste caer hace %s: vuelve en ~%s."] = "You saw it fall %s ago: back in ~%s."
M.EN["Lo viste caer hace %s: ya pudo volver."] = "You saw it fall %s ago: it may be back already."
M.EN["Lo viste caer hace %s."] = "You saw it fall %s ago."
M.EN["Suele volver en ~%s."] = "It usually comes back in ~%s."
M.EN["Raros de tu zona"] = "Rares in your zone"
M.EN["Los raros de tu zona con cada cuánto suelen volver y, si viste caer a uno, cuánto le falta. Se arman al abrir el mapa de Alfa."] = "The rares in your zone, how often they usually come back and, if you saw one fall, how long it has left. Built when you open Alfa's map."
M.EN["Se arman con los caminos de Alfa, que se cargan solos la primera vez que pides una ruta o abres el mapa de Alfa."] = "Built from Alfa's paths, which load on their own the first time you ask for a route or open Alfa's map."
M.EN["Dibuja el arte completo de cada zona recortado a su forma, cuando esta versión de Alfa trae esa forma. Sin ella el mapa sigue completo, solo más suave entre zona y zona."] = "Draws each zone's full art cut to its shape, when this version of Alfa brings that shape. Without it the map is still whole, just softer between zones."
M.EN["El juego cambió de versión"] = "The game has a new version"
M.EN["Los mapas que Alfa midió son de la versión anterior. Medirlos otra vez toma unos segundos y deja los lugares justos."] = "The maps Alfa measured are from the previous version. Measuring them again takes a few seconds and keeps places exact."
M.EN["Medir los mapas"] = "Measure the maps"

-- 1.5.0 (oleada 3, B4): el mapa del juego y el minimapa sin el motor (destino, ruta, vuelos, barra, clic)
M.EN["Lugar %d de %d"] = "Spot %d of %d"
M.EN["También aparece aquí"] = "It also spawns here"
M.EN["Clic para buscar aquí después"] = "Click to search here next"
M.EN["Ruta del viaje, paso %d de %d"] = "Travel route, step %d of %d"
M.EN["otro lado"] = "the other side"
M.EN["Maestro de vuelo, ya lo conoces"] = "Flight master, known"
M.EN["Maestro de vuelo, aún no lo descubres"] = "Flight master, not discovered yet"
M.EN["Neutral"] = "Neutral"
M.EN["Vuelos desde aquí"] = "Flights from here"
M.EN["(sin descubrir)"] = "(not discovered)"
M.EN["Barco a %s"] = "Boat to %s"
M.EN["Zepelín a %s"] = "Zeppelin to %s"
M.EN["Tranvía a %s"] = "Deeprun Tram to %s"
M.EN["Desde %s"] = "From %s"
M.EN["Duración del viaje"] = "Ride"
M.EN["Sale más o menos cada"] = "Departs about every"
M.EN["Tu piedra de hogar está aquí"] = "Your Hearthstone is bound here"
M.EN["%s %d, %d"] = "%s %d, %d"
M.EN["No hay ruta hasta ese lugar."] = "No route can be planned to that spot."
M.EN["Llévame a…"] = "Take me to..."
M.EN["Más…"] = "More…"
M.EN["Hechizo de viaje"] = "Travel spell"
M.EN["Clic: lánzalo para el siguiente tramo del viaje"] = "Click: cast it for the next leg of the trip"
-- 1.5.0 (oleada 3, B7): tus misiones en el mapa (MisionesMapa.lua)
M.EN["Misión n.º %d"] = "Quest #%d"
M.EN["Entregar: «%s»"] = "Turn in: \"%s\""
-- 1.5.7 (oficios): especializaciones, domar, reputación en Mis planes, ¿qué oficio elijo? y botones
M.EN["Ya está lo más cerca que se ve nítido."] = "It's already as close as it stays sharp."
M.EN["Ya está lo más lejos: ves todo el mundo."] = "It's already as far as it goes: you see the whole world."
M.EN["Aquí estás: el mapa ya está centrado en ti."] = "Here you are: the map is already centered on you."
-- 1.5.8 (bordes): la costa del mapa en /alfa confirmar (Lienzo.lua)
M.EN["La costa del mapa, sin cuadros negros"] = "The map's coast, with no black squares"
M.EN["En el mapa de Alfa, mira Kalimdor de lejos y luego la costa de Feralas de cerca.\nFunciona si: la orilla es suave, sin bloques negros ni rayas rectas en el agua o entre los cuadros."] = "On Alfa's map, look at Kalimdor from afar and then at Feralas' coast up close.\nIt works if: the shore is smooth, with no black blocks or straight lines in the water or between the tiles."
-- 1.7.2 (38): el botón de cada página vacía
M.EN["Marcar donde estoy"] = "Mark where I am"

-- 1.7.9 (las 80 mejoras: errores, optimización, seguimiento, mapa, filtrados, interfaz y Lya)
M.EN["Nada de esto en %s, que sepa Alfa."] = "Nothing of this in %s, as far as Alfa knows."
M.EN["Nada de esto en esta zona, que sepa Alfa."] = "Nothing of this in this zone, as far as Alfa knows."
M.EN["Nada aquí · ver"] = "Nothing here · show"
M.EN["Plegar"] = "Collapse"
M.EN["A %s, %s (~%s)"] = "%s away, %s (~%s)"
M.EN["~%s de viaje (%s)"] = "~%s trip (%s)"
M.EN["~%s de viaje"] = "~%s trip"
M.EN["en barco"] = "by boat"
M.EN["en zepelín"] = "by zeppelin"
M.EN["en tranvía"] = "by tram"
M.EN["por portal"] = "by portal"
M.EN["Clic: el mapa te enseña dónde está"] = "Click: the map shows you where it is"
M.EN["En pelea no busco: inténtalo al terminar."] = "I don't search during a fight: try again when it's over."
M.EN["Todavía no sé dónde está."] = "I don't know where that is yet."
M.EN["Una zona, un PNJ, una mazmorra o «45 60»"] = "A zone, an NPC, a dungeon or \"45 60\""
M.EN["Peligros rojos en el minimapa"] = "Red dangers on the minimap"
M.EN["Los élites que te pasan por 3 niveles o más, también en el minimapa: los 5 más cercanos, tenues."] = "Elites 3 or more levels above you, on the minimap too: the 5 closest, faded."
M.EN["Quien te da misiones que ya puedes tomar, del color de lo difícil que son: verde fácil, amarillo buena, naranja difícil y rojo peligrosa."] = "Who gives quests you can take now, colored by how hard they are: green easy, yellow good, orange hard and red dangerous."
M.EN["Los raros de tu zona: cada cuánto suelen volver, el que viste hace poco brilla y, si viste caer a uno, cuánto le falta."] = "Your zone's rares: how often they come back, the one you saw recently glows and, if you saw one die, how long until it returns."
M.EN["En el mapa, la capa «Misiones que puedes aceptar» marca a quien te da misiones en tu zona: verde fácil, amarillo buena, naranja difícil y rojo peligrosa para tu nivel."] = "On the map, the \"Quests you can accept\" layer marks who gives quests in your zone: green easy, yellow good, orange hard and red dangerous for your level."
M.EN["Caíste aquí a las %s."] = "You fell here at %s."
M.EN["Caíste aquí hoy."] = "You fell here today."
M.EN["Te tumbó: %s."] = "What took you down: %s."
M.EN["Dónde caíste hoy"] = "Where you fell today"
M.EN["Una calavera tenue donde caíste, con la hora y qué te tumbó. Las de otros días de la semana salen más chicas."] = "A faint skull where you fell, with the time and what took you down. Skulls from other days this week are smaller."
-- 1.8.6 (mapa): los tramos que la flecha rodea y las caídas de la semana
M.EN["Caíste aquí %d veces esta semana (la última, el %s)."] = "You fell here %d times this week (the last on %s)."
M.EN["Caíste aquí el %s."] = "You fell here on %s."
M.EN["Aquí caíste %d veces esta semana."] = "You fell here %d times this week."
M.EN["Esta semana has caído aquí %d veces."] = "You have fallen here %d times this week."
M.EN["Aquí te atoraste"] = "You got stuck here"
M.EN["La flecha lo rodea %d min más."] = "The arrow goes around it for %d more min."
M.EN["Clic: ya puedo pasar, que la flecha lo use otra vez."] = "Click: I can pass now, let the arrow use it again."
M.EN["Tramos abiertos"] = "Paths reopened"
M.EN["La flecha vuelve a usar esos tramos."] = "The arrow uses those paths again."
M.EN["Abrir el mapa del juego"] = "Open the game's map"
M.EN["Capas de Alfa en el mapa del juego"] = "Alfa layers on the game's map"
-- 1.8.3 (23): el mapa, con lo que se usa
M.EN["Más"] = "More"
M.EN["Modo limpio, tus marcadores, seguirme, el mapa del juego y el estilo del mapa."] = "Clean mode, your markers, follow me, the game map and the map style."
