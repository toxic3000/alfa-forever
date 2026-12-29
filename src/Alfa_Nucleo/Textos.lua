-- Alfa - Núcleo: textos en inglés del Kit para clientes que no son esMX/esES.
-- El español es el idioma principal: aquí solo va su traducción.
local ADDON, M = ...

M.EN = {
	-- 1.5.0: una misión sin su título todavía (N.TituloMision, Diario.lua)
	["Una misión"] = "A quest",
	-- 1.5.0 (paridad con la 1.4.6): /alfa tabs, tab, where y update (Comandos.lua)
	["No sigues ninguna guía"] = "You are not following a guide",
	["Lo que sigues"] = "What you're following",
	["%d. %s (%d de %d pasos)"] = "%d. %s (%d of %d steps)",
	["No tienes la guía %s abierta: tienes %d."] = "You don't have guide %s open: you have %d.",
	["Estás en %s (mapa %s), en %s."] = "You're in %s (map %s), at %s.",
	["Hay una versión nueva de Alfa: %s"] = "There's a new version of Alfa: %s",
	["Actualízalo con la app de CurseForge o con el zip más reciente y luego reinicia el juego."] = "Update it with the CurseForge app or the latest zip, then restart the game.",
	["No se conoce ningún Alfa más reciente. La app de CurseForge o la página de versiones lo dicen con seguridad."] = "No newer Alfa is known. The CurseForge app or the releases page say for sure.",
	-- 1.5.0 (oleada 3, B1): el olfato de raros propio (Raros.lua)
	["Un raro sin nombre"] = "Unknown rare",
	["Un raro"] = "A rare",
	["rares [prueba]: abre los raros o enseña un aviso de muestra"] = "rares [test]: open Rares, or show a sample alert",
	-- 1.5.0 (oleada 3): las piezas viejas de Alfa que quedaron en AddOns (Viejas.lua)
	["Alfa está al día"] = "Alfa is up to date",
	["Quité una pieza vieja de Alfa; se va del todo al reiniciar."] = "I turned off an old piece of Alfa; it goes away for good when you restart.",
	["Quité unas piezas viejas de Alfa; se van del todo al reiniciar."] = "I turned off some old pieces of Alfa; they go away for good when you restart.",
	-- 1.5.0 (paquete 2: la paleta del Kit)
	["Grafito"] = "Graphite",
	["Noche"] = "Night",
	["Pizarra"] = "Slate",
	-- 1.4.0 (interfaz)
	["¡Lok'tar, %s!"] = "Lok'tar, %s!",
	["La Horda caza contigo hoy. Fuerza y honor."] = "The Horde hunts with you today. Strength and honor.",
	["¡Por la Alianza, %s!"] = "For the Alliance, %s!",
	["La Alianza camina contigo hoy. Luz y valor."] = "The Alliance walks with you today. Light and valor.",
	["lobo"] = "wolf",
	["Seguir"] = "Follow",
	["Tu bando"] = "Your faction",
	["Tu bando en Alfa"] = "Your faction in Alfa",
	["Así se ven la Horda y la Alianza"] = "How the Horde and the Alliance look",
	["Así se vería Alfa con cada bando. Al prenderla, Alfa se viste del tuyo al instante."] = "This is how Alfa would look with each faction. Turn it on and Alfa dresses in yours right away.",
	["Vestir a Alfa de mi bando"] = "Dress Alfa in my faction",
	["Quitar la temática"] = "Remove the theme",
	["Escuchar"] = "Listen",
	["Ver cómo se ve"] = "See how it looks",
	["Así se ven los dos bandos"] = "How both factions look",
	["La Horda en rojo sangre, bronce, hierro y madera; la Alianza en azul real, oro, plata y piedra."] = "The Horde in blood red, bronze, iron and wood; the Alliance in royal blue, gold, silver and stone.",
	["Atajo: %s"] = "Shortcut: %s",
	["Ayer"] = "Yesterday",
	["Antes"] = "Earlier",
	["El %s %d/%d"] = "%s %d/%d",
	["domingo"] = "Sunday",
	["lunes"] = "Monday",
	["martes"] = "Tuesday",
	["miércoles"] = "Wednesday",
	["jueves"] = "Thursday",
	["viernes"] = "Friday",
	["sábado"] = "Saturday",
	["Lo que Alfa te dijo, por día y por módulo"] = "What Alfa told you, by day and by module",
	-- 1.4.0 (velocidad): /alfa revisar (Revisar.lua)
	["%s: texto cortado «%s»"] = "%s: cut-off text “%s”",
	["%s: la ventana %s se sale de la pantalla"] = "%s: the window %s goes off the screen",
	["Revisar: paré porque empezó un combate. Nada cambió; vuelve a probar al terminar."] = "Check: I stopped because a fight started. Nothing changed; try again when it's over.",
	["Revisar: %d páginas revisadas, todo bien."] = "Check: %d pages checked, all good.",
	["Revisar: %d páginas revisadas, %d cosas por arreglar:"] = "Check: %d pages checked, %d things to fix:",
	["  … y %d más."] = "  … and %d more.",
	["%s: algo falló por dentro (%s)"] = "%s: something went wrong inside (%s)",
	["Revisar espera a que termine el combate."] = "Check waits for combat to end.",
	["Revisar: voy a abrir %d páginas de Alfa, una por una. No juegues mientras tanto."] = "Check: I'll open %d pages of Alfa, one by one. Don't play in the meantime.",
	["abre cada página de Alfa y te dice solo lo que falla (errores, textos cortados, ventanas fuera de la pantalla)"] = "opens every page of Alfa and tells you only what fails (errors, cut-off text, windows off the screen)",
	-- 1.3.9 (calidad): los datos técnicos del reporte (Informe.lua)
	["Módulos: %s"] = "Modules: %s",
	["apagados: %s"] = "turned off: %s",
	["Modo sencillo"] = "Simple mode",
	["Modo completo"] = "Full mode",
	["Alfa usa %.1f MB"] = "Alfa uses %.1f MB",
	["%d tareas del reloj (la que más tarda: %s)"] = "%d clock tasks (the slowest: %s)",
	["Otros addons (%d): %s"] = "Other addons (%d): %s",
	["<jugador>"] = "<player>",
	["<tu personaje>"] = "<your character>",
	["<tu reino>"] = "<your realm>",
	-- 1.3.9 (avisos): el reporte, el Centro de avisos, Lya y los errores con qué hacer
	["Apagado en el Centro de avisos"] = "Turned off in the Notification center",
	["Callado: se repetía mucho"] = "Muted: it kept repeating",
	["Así se ve un aviso de %s"] = "This is how a %s notification looks",
	["Ahora está apagado: no te saldrá hasta que lo prendas."] = "It's off right now: you won't see it until you turn it on.",
	["Con su color, su ícono y su sonido, para saber de dónde viene sin leerlo."] = "With its color, icon and sound, so you know where it comes from without reading it.",
	["Ya te lo dije %d veces: no lo repito en esta sesión."] = "I've told you %d times already: I won't repeat it this session.",
	["Seguir avisando"] = "Keep notifying",
	["Centro de avisos"] = "Notification center",
	["Callar lo que se repite"] = "Mute what repeats",
	["Un aviso que ya salió %d veces en la sesión se calla solo (queda en la campanita). «Seguir avisando» lo vuelve a prender."] = "A notification that already showed up %d times this session mutes itself (it stays in the bell). \"Keep notifying\" turns it back on.",
	["Avisos callados"] = "Muted notifications",
	["Los que se callaron en esta sesión por repetirse."] = "The ones muted this session for repeating.",
	["Reactivar todos"] = "Turn all back on",
	["Errores de Alfa"] = "Alfa errors",
	["Cuando Alfa atrapa un error suyo, un aviso chico te ofrece reportarlo. Nunca en combate."] = "When Alfa catches one of its own errors, a small notification offers to report it. Never in combat.",
	["Ruta"] = "Route",
	["Hoy"] = "Today",
	["Bolsas"] = "Bags",
	["Pesca"] = "Fishing",
	["Combate"] = "Combat",
	["Curación"] = "Healing",
	["La Jauría"] = "La Jauría",
	["Lya"] = "Lya",
	["Comercio"] = "Trade",
	["Oficios"] = "Professions",
	["Mundo"] = "World",
	["Mazmorras"] = "Dungeons",
	["Talentos"] = "Talents",
	["Ayudas automáticas"] = "Automatic help",
	["Recolección"] = "Gathering",
	["Enciclopedia"] = "Encyclopedia",
	-- Piezas
	["Buscar"] = "Search",
	["Borrar la búsqueda"] = "Clear the search",
	["Cerrar"] = "Close",
	["Aceptar"] = "OK",
	["Cancelar"] = "Cancel",
	-- Atajos de teclado
	["Pulsa una tecla…"] = "Press a key…",
	["Ya se usa: clic otra vez"] = "In use: click again",
	["Sin tecla"] = "No key",
	["El juego no aceptó esa tecla."] = "The game refused that key.",
	["Esa tecla ya tiene dueño"] = "That key is taken",
	-- 1.5.0: las teclas de Alfa sin el motor (K.Teclas)
	["otro addon"] = "another addon",
	["Haz clic otra vez para ponerla de todos modos."] = "Click again to set it anyway.",
	["La usa el mando del juego: %s."] = "The game's gamepad setup uses %s.",
	["La usa %s: %s."] = "%s uses %s.",
	["La usa «%s»."] = "Used by \"%s\".",
	["Haz clic y pulsa la tecla que quieras (Esc cancela). Clic derecho la quita."] = "Click, then press the key you want (Escape cancels). Right-click removes it.",
	-- Plantillas
	["Otras opciones"] = "Other options",
	["Nada por aquí"] = "Nothing here",
	["Prueba con otra búsqueda o quita un filtro."] = "Try another search or remove a filter.",
	["Elige algo de la lista"] = "Pick something from the list",
	["Aquí ves todo lo que hay que saber, con qué hacer después."] = "Here you see everything worth knowing, and what to do next.",
	["1 resultado"] = "1 result",
	["%d resultados"] = "%d results",
	["Atrás"] = "Back",
	["Siguiente"] = "Next",
	["Listo"] = "Done",
	["Paso %d de %d"] = "Step %d of %d",
	-- Estilos (Kit/Tokens.lua, Kit/Estilos.lua)
	["Alfa"] = "Alfa",
	["Grafito con esquinas cortadas y el verde de La Jauría. El de siempre."] = "Graphite with cut corners and La Jauría's green. The one you know.",
	["Clásico WoW"] = "Classic WoW",
	["Los marcos, fondos, botones y letras del propio juego, con títulos en oro."] = "The game's own frames, backgrounds, buttons and fonts, with gold titles.",
	["Cristal"] = "Glass",
	["Fondos transparentes para ver el mundo detrás y el color de acento que elijas."] = "See-through backgrounds that show the world behind, in the accent colour you pick.",
	["Verde de La Jauría"] = "La Jauría green",
	["Hielo"] = "Ice",
	["Lavanda"] = "Lavender",
	["Ámbar"] = "Amber",
	["Coral"] = "Coral",
	["Rosa"] = "Pink",
	["Luna"] = "Moon",
	["El color de mi clase"] = "My class colour",
	["Acento: %s"] = "Accent: %s",
	["Acento propio (elegido en Ajustes)"] = "Your own accent (picked in Settings)",
	-- 1.3.0: estilos nuevos (Kit/Tokens.lua)
	["La Jauría nocturno"] = "La Jauría Night",
	["Azul de medianoche casi negro con detalles en plata de luna. Para cazar de noche."] = "Near-black midnight blue with moon-silver touches. For hunting at night.",
	["Fogata"] = "Campfire",
	["Carbón cálido y el naranja de las brasas, como la manada junto al fuego."] = "Warm charcoal and the orange of embers, like the pack around the fire.",
	["Plata de luna"] = "Moon silver",
	["Brasa"] = "Ember",
	-- 1.3.0: «¿Qué es esto?» (Kit/Ayuda.lua)
	["¿Qué es esto?"] = "What's this?",
	["Pasa el ratón por cualquier cosa de Alfa y te digo para qué sirve. Pulsa tu tecla otra vez para terminar."] = "Hover anything in Alfa and I'll tell you what it does. Press your key again to stop.",
	["«¿Qué es esto?»: la ayuda de Alfa"] = "\"What's this?\": Alfa's help",
	-- 1.3.0: la pantalla limpia (Limpia.lua)
	["El chat"] = "The chat",
	["El minimapa"] = "The minimap",
	["Tus beneficios y perjuicios"] = "Your buffs and debuffs",
	["El menú y las bolsas del juego"] = "The game's menu and bags",
	["Las misiones del juego"] = "The game's quest tracker",
	["Las barras de acción"] = "The action bars",
	["Tu retrato y el de tu objetivo"] = "Your portrait and your target's",
	["Pantalla limpia"] = "Clean screen",
	["Solo lo esencial a la vista. Pulsa tu tecla otra vez para ver todo."] = "Only the essentials on screen. Press your key again to see everything.",
	["Solo lo esencial a la vista. Las barras y retratos se esconden al terminar el combate."] = "Only the essentials on screen. Bars and portraits hide once combat ends.",
	["Todo a la vista otra vez"] = "Everything back on screen",
	["Las barras y retratos vuelven al terminar el combate."] = "Bars and portraits come back once combat ends.",
	["Pantalla limpia: solo lo esencial"] = "Clean screen: essentials only",
	["deja a la vista solo lo esencial (otra vez: todo)"] = "shows only the essentials (again: everything)",
	-- 1.3.7 anuncios (Zonas.lua, Kit/Anuncio.lua)
	["Tierra amiga"] = "Friendly territory",
	["Tierra hostil"] = "Hostile territory",
	["Territorio en disputa"] = "Contested territory",
	["Santuario"] = "Sanctuary",
	["Zona de combate"] = "Combat zone",
	["Todos contra todos"] = "Free-for-all",
	["Llegas a"] = "Now entering",
	["Niveles %s"] = "Levels %s",
	["Nivel %s"] = "Level %s",
	["Zona peligrosa"] = "Dangerous zone",
	["Zona de nivel %s: ve con cuidado"] = "Level %s zone: tread carefully",
	["Un lugar para descansar"] = "A place to rest",
	-- 1.3.7c (mundo): el anuncio de zona
	["¡Primera vez aquí!"] = "First time here!",
	["%d de tus misiones es de aquí"] = "%d of your quests is from here",
	["%d de tus misiones son de aquí"] = "%d of your quests are from here",
	["Descansas aquí: tu experiencia de descanso se llena."] = "You rest here: your rested experience fills up.",
	["¡Descubriste un lugar nuevo!"] = "You discovered a new place!",
	["+%d de experiencia"] = "+%d experience",
	["Lya: «%s»"] = "Lya: \"%s\"",
	["Entras a una mazmorra"] = "Entering a dungeon",
	["Entras a una banda"] = "Entering a raid",
	["%d jefe"] = "%d boss",
	["%d jefes"] = "%d bosses",
	["Mazmorra de prueba"] = "Sample dungeon",
	["Un cofre escondido"] = "A hidden chest",
	["La manada anda cerca"] = "The pack is nearby",
	["Lya olfateó un raro"] = "Lya sniffed out a rare",
	["Lya encontró un tesoro"] = "Lya found a treasure",
	["Probar"] = "Try",
	["Anuncios"] = "Announcements",
	["Alfa anuncia las zonas"] = "Alfa announces zones",
	["Al llegar a una zona, su nombre en grande con el color de quién es y sus niveles, y el del juego se esconde para que no salgan dos. Nunca en grifo ni en combate."] = "When you reach a zone, its name in large letters in the colour of whoever holds it, with its levels, and the game's own is hidden so you don't get two. Never on a flight or in combat.",
	["Los rincones de cada zona"] = "Each zone's corners",
	["Al pasar a un pueblo, una mina o un lago, su nombre. Cada uno una vez cada 10 minutos."] = "When you walk into a village, a mine or a lake, its name. Each one once every 10 minutes.",
	["Rincones en chico"] = "Small corners",
	["Que el de los rincones salga pequeño y sin el lobo."] = "Show the corners' announcement small and without the wolf.",
	["Lugares que descubres"] = "Places you discover",
	["La primera vez que pisas un lugar: un destello dorado, la experiencia que ganaste y algo que Lya sabe de esa zona."] = "The first time you set foot somewhere: a golden flash, the experience you earned and something Lya knows about that zone.",
	["Ciudades y posadas"] = "Cities and inns",
	["Al llegar a donde descansas, un anuncio azul y tranquilo."] = "When you reach a place to rest, a calm blue announcement.",
	["Mazmorras y bandas"] = "Dungeons and raids",
	["Al entrar, su nombre en morado con sus niveles y sus jefes. Una vez cada 30 minutos."] = "On the way in, its name in purple with its levels and its bosses. Once every 30 minutes.",
	["Zonas peligrosas"] = "Dangerous zones",
	["Si la zona es de más nivel que tú, un aviso en rojo para que vayas con cuidado."] = "If the zone is above your level, a red warning so you tread carefully.",
	["Barcos"] = "Boats",
	["Cuando tu barco está por llegar al muelle."] = "When your boat is about to reach the dock.",
	["Zepelines"] = "Zeppelins",
	["Cuando tu zepelín está por llegar."] = "When your zeppelin is about to arrive.",
	["Tranvía"] = "Tram",
	["Cuando el tranvía subterráneo está por llegar."] = "When the underground tram is about to arrive.",
	["Raros"] = "Rares",
	["Cuando Lya olfatea un raro. En plena pelea, un ícono chico y el anuncio después."] = "When Lya sniffs out a rare. Mid-fight, a small icon and the announcement afterwards.",
	["Tesoros"] = "Treasures",
	["Cuando Lya encuentra un tesoro."] = "When Lya finds a treasure.",
	["La manada"] = "The pack",
	["Cuando el alfa de La Jauría anda cerca."] = "When La Jauría's alpha is nearby.",
	["Sonido de los anuncios"] = "Announcement sounds",
	["Cada tipo con el suyo: el mapa al llegar, el destello al descubrir, el aviso de peligro."] = "Each kind with its own: the map on arrival, the flash on discovery, the danger warning.",
	-- 1.3.7 momentos (Momentos.lua)
	["Lo que me perdí"] = "What I missed",
	["Lo que Alfa te dijo mientras no veías"] = "What Alfa told you while you weren't looking",
	["No te perdiste nada. Aquí quedan los avisos que se fueron sin que los vieras."] = "You didn't miss anything. Notices that left before you saw them stay here.",
	["Borrar todo"] = "Clear all",
	["Se acabó la calma"] = "Quiet time is over",
	["Te guardé %d cosa mientras tanto."] = "I saved %d thing for you meanwhile.",
	["Te guardé %d cosas mientras tanto."] = "I saved %d things for you meanwhile.",
	["No pasó nada importante mientras tanto."] = "Nothing important happened meanwhile.",
	["Ver lo que me perdí"] = "See what I missed",
	["No molestar"] = "Do not disturb",
	["Durante %s Alfa no te avisa nada que no sea urgente. Lo que llegue queda en «Lo que me perdí»."] = "For %s Alfa only tells you what's urgent. Everything else waits in \"What I missed\".",
	["Hasta que salgas del juego Alfa no te avisa nada que no sea urgente. Lo que llegue queda en «Lo que me perdí»."] = "Until you leave the game Alfa only tells you what's urgent. Everything else waits in \"What I missed\".",
	["Quitar la calma"] = "End quiet time",
	["no molestar: /alfa calma 30 | 60 | sesion | no"] = "do not disturb: /alfa calma 30 | 60 | sesion | no",
	["abre «Lo que me perdí»"] = "opens \"What I missed\"",
	["%d min"] = "%d min",
	["%d hora"] = "%d hour",
	["%d horas"] = "%d hours",
	["%d punto de talento"] = "%d talent point",
	["%d puntos de talento"] = "%d talent points",
	["Ver talentos"] = "See talents",
	["%d habilidad por aprender"] = "%d ability to learn",
	["%d habilidades por aprender"] = "%d abilities to learn",
	["Llévame a entrenar"] = "Take me to train",
	["ya puedes ir a %s"] = "you can now go to %s",
	["Ver la mazmorra"] = "See the dungeon",
	["¡Nivel %d!"] = "Level %d!",
	["Todos"] = "All",
	["Solo los importantes"] = "Only the important ones",
	["Ninguno [sonidos]"] = "None",
	["Sonidos de Alfa"] = "Alfa's sounds",
	["Cada aviso suena suave según su tipo. Con «Solo los importantes», lo demás sale callado."] = "Each notice plays a soft sound for its kind. With \"Only the important ones\", the rest stay silent.",
	["Con /alfa calma, Alfa no te avisa nada que no sea urgente por 30 min, 1 h o la sesión. También respeta el /dnd del juego. Lo callado queda en «Lo que me perdí»."] = "With /alfa calma, Alfa only tells you what's urgent for 30 min, 1 h or the session. It also respects the game's /dnd. What it held back waits in \"What I missed\".",
	["30 min de calma"] = "30 min of quiet",
	["Respetar el /dnd del juego"] = "Respect the game's /dnd",
	["Con /dnd (no molestar del juego), Alfa también se calla y guarda lo que te diría."] = "With /dnd (the game's do not disturb), Alfa also goes quiet and saves what it would tell you.",
	["Ver"] = "See",
	["Los avisos que se fueron sin que los vieras, con su hora. También con /alfa perdi."] = "Notices that left before you saw them, with their time. Also with /alfa perdi.",
	-- 1.3.7 la campanita (Momentos.lua: «Avisos»)
	["Avisos"] = "Notices",
	["Ver en %s"] = "See in %s",
	["Clic: ver tus avisos"] = "Click: see your notices",
	["No tienes avisos sin ver"] = "You have no unseen notices",
	["%d aviso sin ver"] = "%d unseen notice",
	["%d avisos sin ver"] = "%d unseen notices",
	["Mientras tenías la calma"] = "While you had quiet time on",
	["Mientras entrabas"] = "While you were logging in",
	["Te lo dijo Lya"] = "Lya told you",
	["no lo viste"] = "you didn't see it",
	["Visto"] = "Seen",
	["Quitar"] = "Remove",
	["Lo más nuevo va arriba."] = "The newest is at the top.",
	["Ya viste todo. Lo más nuevo va arriba."] = "You've seen everything. The newest is at the top.",
	["Lo que Alfa te dijo, con su hora"] = "What Alfa told you, with its time",
	["No hay avisos. Aquí quedan los últimos que te dio Alfa y los que se fueron sin que los vieras."] = "No notices. The latest ones Alfa gave you, and the ones that left before you saw them, stay here.",
	["Marcar todo como visto"] = "Mark all as seen",
	["Borrar"] = "Clear",
	["¿Borrar todos los avisos?"] = "Clear all notices?",
	["La lista queda vacía. Lo que Alfa te diga después vuelve a aparecer aquí."] = "The list is emptied. What Alfa tells you later shows up here again.",
	["abre tus avisos"] = "opens your notices",
	["abre tus avisos (la campanita)"] = "opens your notices (the bell)",
	["Ver mis avisos"] = "See my notices",
	["Durante %s Alfa no te avisa nada que no sea urgente. Lo que llegue queda en tus avisos (la campanita)."] = "For %s Alfa only tells you what's urgent. Everything else waits in your notices (the bell).",
	["Hasta que salgas del juego Alfa no te avisa nada que no sea urgente. Lo que llegue queda en tus avisos (la campanita)."] = "Until you leave the game Alfa only tells you what's urgent. Everything else waits in your notices (the bell).",
	["Con /alfa calma, Alfa no te avisa nada que no sea urgente por 30 min, 1 h o la sesión. También respeta el /dnd del juego. Lo callado queda en tus avisos (la campanita)."] = "With /alfa calma, Alfa only tells you what's urgent for 30 min, 1 h or the session. It also respects the game's /dnd. What it held back waits in your notices (the bell).",
	["Lo que Alfa te dijo, con su hora, y lo que se fue sin que lo vieras. También con la campanita de la ventana de Alfa o /alfa avisos."] = "What Alfa told you, with its time, and what left before you saw it. Also with the bell in the Alfa window or /alfa avisos.",
	-- 1.3.7 (tercera ronda): los filtros de la campanita
	["Sin ver"] = "Unseen",
	["Otros"] = "Others",
	["Todo tranquilo"] = "All quiet",
	-- 1.3.8 (avisos): agrupar, llegar en viaje, la zona peligrosa y «La última vez…»
	["y %d más"] = "and %d more",
	["La manada desembarca"] = "The pack goes ashore",
	["La manada baja del zepelín"] = "The pack steps off the zeppelin",
	["La manada baja del tranvía"] = "The pack steps off the tram",
	["Aterrizas en"] = "You land in",
	["Clic: llévame a una zona de mi nivel"] = "Click: take me to a zone for my level",
	["La última vez…"] = "Last time…",
	["Dejaste %d misión lista para entregar."] = "You left %d quest ready to turn in.",
	["Dejaste %d misiones listas para entregar."] = "You left %d quests ready to turn in.",
	["Tu guía «%s» iba en %d de %d pasos."] = "Your guide “%s” was at %d of %d steps.",
	["Seguir mi guía"] = "Continue my guide",
	["Ver mi ruta"] = "See my route",
	["Una carta con objetos vence en %s."] = "A letter with items expires in %s.",
	["%d día"] = "%d day",
	["%d días"] = "%d days",
	["un día"] = "a day",
	["menos de un día"] = "less than a day",
	-- 1.3.8 (oficios y ventana)
	["Llegó %s"] = "%s is here",
	["¿Le pongo a Alfa un adorno de temporada? Es un detalle chiquito en cada ventana; lo quitas en Estilo y sonido."] = "Shall I give Alfa a seasonal decoration? It's a tiny touch on each window; you can remove it in Style & sound.",
	["Prender"] = "Turn on",
	["No, gracias"] = "No, thanks",
	["Noche de Brujas"] = "Hallow's End",
	["Fiesta de Invierno"] = "Feast of Winter Veil",
	["Amor en el aire"] = "Love is in the Air",
	["Fuego del Solsticio"] = "Midsummer Fire Festival",
	-- 1.3.9 (bandos): la temática por bando (Kit/Bando.lua)
	["la Horda"] = "the Horde",
	["la Alianza"] = "the Alliance",
	["La Horda"] = "The Horde",
	["La Alianza"] = "The Alliance",
	["¿Vestimos a Alfa de tu bando?"] = "Shall we dress Alfa in your faction's colours?",
	["Los colores, el emblema y los adornos de %s en las ventanas, los anuncios, Inicio y el marcador de La Jauría. Lo cambias en Estilo y sonido."] = "The colours, emblem and trimmings of %s on the windows, the announcements, Home and La Jauría's scoreboard. You can change it in Style and sound.",
	["Sí, vístelo"] = "Yes, dress it",
	["Temática de tu bando"] = "Your faction's theme",
	["Alfa se viste de %s: colores, emblema y adornos en las ventanas, los anuncios, Inicio y el marcador."] = "Alfa dresses as %s: colours, emblem and trimmings on the windows, the announcements, Home and the scoreboard.",
	["Alfa se viste de tu bando: colores, emblema y adornos en las ventanas, los anuncios, Inicio y el marcador."] = "Alfa dresses in your faction's colours: emblem and trimmings on the windows, the announcements, Home and the scoreboard.",
}

-- 1.3.9 (interfaz): textos nuevos
M.EN["Ocultar esta sugerencia"] = "Hide this suggestion"
M.EN["«Ahora no» o «No volver a mostrar»."] = "\"Not now\" or \"Don't show again\"."
M.EN["Ahora no"] = "Not now"
M.EN["No volver a mostrar"] = "Don't show again"

-- 1.4.0 (78): los nombres en «Acomodar la pantalla» (Kit/Movible.lua)
M.EN["Los avisos de Alfa"] = "Alfa's alerts"
M.EN["Así se verá un aviso"] = "This is how an alert will look"
M.EN["Los anuncios"] = "Announcements"
M.EN["Así se verá un anuncio"] = "This is how an announcement will look"
-- 1.4.0 (77): los anuncios de muestra de la banda y del nivel 60 (Zonas.lua, «Probar»)
M.EN["Núcleo de Magma"] = "Molten Core"
M.EN["¡Nivel 60!"] = "Level 60!"
M.EN["La manada aúlla"] = "The pack howls"
M.EN["Llegaste a la cima, alfa. Lya está orgullosa de ti."] = "You reached the top, alpha. Lya is proud of you."
M.EN["Al entrar, su nombre con sus niveles y sus jefes: morado en las mazmorras y ámbar con corona en las bandas. Una vez cada 30 minutos."] = "On the way in, its name with its levels and its bosses: purple for dungeons and amber with a crown for raids. Once every 30 minutes."
-- 1.4.0 (77): el fondo de los anuncios (Zonas.lua, Ajustes > Estilo y sonido > Anuncios)
M.EN["Fondo de los anuncios"] = "Announcement background"
M.EN["Cómo se ve detrás del nombre: una placa de esquinas cortadas, una cinta de pendón, ornamentos finos a los lados, una sombra suave o nada más el texto con contorno."] = "What sits behind the name: a plate with cut corners, a pennant ribbon, fine ornaments on the sides, a soft shadow or just outlined text."
M.EN["Sin fondo"] = "No background"
M.EN["XP descansada: %d %% de un nivel"] = "Rested: %d%% of a level"
M.EN["Zona de nivel %s y tú eres %d: ve con cuidado"] = "Level %s zone and you are %d: be careful"
-- 1.4.0 (pulido)
M.EN["Tienes la calma hasta que salgas del juego."] = "Quiet mode is on until you leave the game."
M.EN["Tienes la calma: faltan %s."] = "Quiet mode is on: %s left."
M.EN["Tienes puesto el /dnd del juego: Alfa guarda lo que no es urgente."] = "You have the game's /dnd on: Alfa keeps whatever isn't urgent."
M.EN["y %d más [plural]"] = "and %d more"
M.EN["Escribe /dnd otra vez en el chat para quitarlo."] = "Type /dnd in chat again to turn it off."
M.EN["Ya viste todo."] = "You've seen everything."
M.EN["No hay avisos todavía."] = "No notices yet."
M.EN["%d comando"] = "%d command"
M.EN["%d comandos"] = "%d commands"
M.EN["Busca un comando o lo que quieres hacer"] = "Search a command or what you want to do"
M.EN["Clic en uno y queda escrito en tu chat."] = "Click one and it's typed in your chat."
M.EN["Clic: lo dejo escrito en tu chat; pulsa Enter para usarlo."] = "Click: I'll type it in your chat; press Enter to use it."
M.EN["Comandos de Alfa"] = "Alfa commands"
M.EN["Ningún comando dice eso"] = "No command says that"
M.EN["No conozco «/alfa %s». ¿Quisiste decir %s?"] = "I don't know \"/alfa %s\". Did you mean %s?"
M.EN["No conozco «/alfa %s»."] = "I don't know \"/alfa %s\"."
M.EN["Prueba con otra palabra, en español o en inglés."] = "Try another word, in Spanish or English."
M.EN["Todo lo que puedes escribir después de /alfa"] = "Everything you can type after /alfa"
M.EN["Todos los comandos: %s."] = "All commands: %s."
M.EN["Ver todos"] = "See all"
M.EN["todos los comandos de Alfa en una ventana, con buscador"] = "all of Alfa's commands in a window, with search"
M.EN["Placa"] = "Plate"
M.EN["Cinta"] = "Ribbon"
M.EN["Filigrana"] = "Filigree"
M.EN["Sombra suave"] = "Soft shadow"

-- 1.4.1: /alfa raton (Kit/Raton.lua)
M.EN["marco protegido del juego"] = "protected game frame"
M.EN["En combate no reviso el ratón: prueba al salir."] = "I don't check the mouse in combat: try once you're out."
M.EN["Bajo tu ratón: %s%s"] = "Under your mouse: %s%s"
M.EN["de Alfa"] = "from Alfa"
M.EN["Bajo tu ratón no hay nada: el clic va al mundo."] = "Nothing is under your mouse: the click goes to the world."
M.EN["Ninguna parte de Alfa tapa el ratón sin verse."] = "No part of Alfa blocks the mouse without being seen."
M.EN["Pared invisible de Alfa: %s (%dx%d)"] = "Invisible Alfa wall: %s (%dx%d)"
M.EN["Listo: ya no toman el ratón. Cuéntale a Toxic qué salió aquí arriba."] = "Done: they no longer take the mouse. Tell Toxic what showed up above."
M.EN["Escribe /alfa raton arreglar para quitarles el ratón ahora."] = "Type /alfa raton arreglar to take the mouse away from them now."
M.EN["¿quién se queda con tu clic? (y lo arregla)"] = "who is taking your click? (and fixes it)"

-- 1.4.3: lo nuevo con red (Seguro.lua), la voz (Voz.lua), el reporte (Informe.lua) y las teclas (Comandos.lua)
M.EN["Llegó en la %s."] = "Arrived in %s."
M.EN["Cambié %d ajuste."] = "I changed %d setting."
M.EN["Cambié %d ajustes."] = "I changed %d settings."
M.EN["Tienes %d segundos para deshacerlo."] = "You have %d seconds to undo it."
M.EN["Deshacer"] = "Undo"
M.EN["Listo: volvió %d ajuste a como estaba."] = "Done: %d setting went back to how it was."
M.EN["Listo: volvieron %d ajustes a como estaban."] = "Done: %d settings went back to how they were."
M.EN["Modo seguro: no había nada nuevo de la %s prendido. Todo sigue igual."] = "Safe mode: nothing new from %s was on. Everything stays the same."
M.EN["Apagué %d cosa nueva de la %s."] = "I turned off %d new thing from %s."
M.EN["Apagué %d cosas nuevas de la %s."] = "I turned off %d new things from %s."
M.EN["Modo seguro"] = "Safe mode"
M.EN["Escribe /alfa seguro otra vez para devolverlas como estaban."] = "Type /alfa seguro again to bring them back as they were."
M.EN["Lo de siempre sigue igual."] = "Everything else stays the same."
M.EN["Devolverlas"] = "Bring them back"
M.EN["Modo seguro apagado: volvió %d cosa nueva a como estaba."] = "Safe mode off: %d new thing went back to how it was."
M.EN["Modo seguro apagado: volvieron %d cosas nuevas a como estaban."] = "Safe mode off: %d new things went back to how they were."
M.EN["La %s no trae ajustes nuevos de sí o no."] = "%s brings no new on/off settings."
M.EN["Lo nuevo de la %s (lo que apaga /alfa seguro):"] = "What's new in %s (what /alfa seguro turns off):"
M.EN["apagado por el modo seguro"] = "turned off by safe mode"
M.EN["En cuanto termine la pelea lo hago."] = "I'll do it as soon as the fight ends."
M.EN["apaga de un clic lo nuevo de la última versión (otra vez: lo devuelve)"] = "turns off what's new in the latest version in one click (again: brings it back)"
M.EN["Solo lo básico"] = "Just the basics"
M.EN["Listo: la flecha, tus misiones y tus bolsas. Lo demás se calla; lo prendes cuando quieras en Ajustes."] = "Done: the arrow, your quests and your bags. The rest goes quiet; turn it on whenever you like in Settings."
M.EN["Ya tienes solo lo básico: no había nada que callar."] = "You already have just the basics: there was nothing to quiet."
M.EN["deja solo lo básico: la flecha, tus misiones y tus bolsas (con Deshacer)"] = "keeps just the basics: the arrow, your quests and your bags (with Undo)"
M.EN["Ajustes"] = "Settings"
M.EN["/alfa seguro"] = "/alfa seguro"
M.EN["1. Escribe /alfa seguro.\n2. Escríbelo otra vez.\nFunciona si: la primera vez dice cuántas cosas nuevas apagó y la segunda las devuelve, sin errores ni recargar."] = "1. Type /alfa seguro.\n2. Type it again.\nIt works if: the first time it says how many new things it turned off and the second brings them back, with no errors and no reload."
M.EN["«Solo lo básico»"] = "\"Just the basics\""
M.EN["1. En Ajustes > Estilo y sonido toca «Solo lo básico».\n2. Toca «Deshacer» en el aviso antes de 10 segundos.\nFunciona si: se callan los anuncios y avisos de más, y «Deshacer» los regresa."] = "1. In Settings > Style and sound, tap \"Just the basics\".\n2. Tap \"Undo\" on the notice within 10 seconds.\nIt works if: the extra announcements and notices go quiet, and \"Undo\" brings them back."
M.EN["Leer en voz alta"] = "Read aloud"
M.EN["1. En Ajustes > Estilo y sonido prende «Leer en voz alta lo importante».\n2. Espera un aviso importante (bolsas llenas, equipo roto).\nFunciona si: el juego lo lee con su voz, una sola vez."] = "1. In Settings > Style and sound, turn on \"Read important things aloud\".\n2. Wait for an important notice (full bags, broken gear).\nIt works if: the game reads it with its voice, just once."
M.EN["Apagar un módulo desde /alfa rendimiento"] = "Turn off a module from /alfa rendimiento"
M.EN["1. Escribe /alfa rendimiento.\n2. En «Cómo va Alfa», apaga uno que no uses y acepta recargar.\nFunciona si: al volver, ese módulo ya no está y lo demás sigue bien. Lo prendes otra vez desde la lista de addons del juego."] = "1. Type /alfa rendimiento.\n2. In \"How Alfa is doing\", turn off one you don't use and accept the reload.\nIt works if: when you're back, that module is gone and everything else works. Turn it back on from the game's addon list."
M.EN["Ajustes cambiados de fábrica (%d): %s"] = "Settings changed from default (%d): %s"
M.EN["Ajustes: todos como vienen de fábrica"] = "Settings: all as they come by default"
M.EN["Modo seguro: prendido (/alfa seguro)"] = "Safe mode: on (/alfa seguro)"
M.EN["sí"] = "yes"
M.EN["no"] = "no"
M.EN["Los comandos de Alfa"] = "Alfa's commands"
M.EN["Tu ficha de cazador"] = "Your hunter's card"
M.EN["Confirmar en el juego"] = "Confirm in the game"
M.EN["Acomodar la pantalla"] = "Arrange the screen"
M.EN["Lo que me perdí"] = "What I missed"
M.EN["Cómo va Alfa"] = "How Alfa is doing"
M.EN["Modo seguro (apagar o devolver lo nuevo)"] = "Safe mode (turn off or bring back what's new)"
M.EN["Reportar a Toxic"] = "Report to Toxic"

-- 1.4.5: experiencia (área ux)
M.EN["¡Copiado!"] = "Copied!"

-- 1.4.6: los mapas del juego (Mapas.lua)
M.EN["mide los mapas del juego para los datos propios de Alfa"] = "measures the game's maps for Alfa's own data"
M.EN["Midiendo los mapas del juego para los datos propios de Alfa (fuera de combate, unos segundos)..."] = "Measuring the game's maps for Alfa's own data (out of combat, a few seconds)..."
M.EN["Ya estoy midiendo los mapas; te aviso al terminar."] = "I'm already measuring the maps; I'll tell you when I'm done."
M.EN["No pude medir los mapas: el juego no dio dónde está cada uno."] = "I couldn't measure the maps: the game didn't say where each one is."
M.EN["Mapas medidos: %d mapas y %d continentes. Se guardan al salir del juego o al recargar la interfaz."] = "Maps measured: %d maps and %d continents. They're saved when you leave the game or reload the interface."

-- 1.4.6: los datos propios (DatosPropios.lua)
M.EN["Los datos de Alfa se cargan al salir de combate."] = "Alfa's data loads when you leave combat."
M.EN["No encontré el paquete Alfa_Datos: reinstala Alfa."] = "I couldn't find the Alfa_Datos pack: reinstall Alfa."
M.EN["Datos de Alfa: %d misiones, %d PNJ y %d objetos del mundo."] = "Alfa's data: %d quests, %d NPCs and %d world objects."
M.EN["Pon un PNJ en el blanco y escribe /alfa datos otra vez para revisar dónde lo tienen los datos."] = "Target an NPC and type /alfa datos again to check where the data puts it."
M.EN["Aquí el juego no dice dónde estás: prueba afuera."] = "Here the game doesn't say where you are: try outside."
M.EN["Los datos de Alfa no tienen a ese PNJ (%d) en este continente."] = "Alfa's data doesn't have that NPC (%d) on this continent."
M.EN["Los datos de Alfa ponen a ese PNJ (%d) a %d yardas de ti%s."] = "Alfa's data puts that NPC (%d) %d yards from you%s."
M.EN[" (en tu mapa, a %.1f puntos)"] = " (on your map, %.1f points away)"
M.EN[" (pero no en tu mapa)"] = " (but not on your map)"
M.EN["los datos propios de Alfa: cuántos hay y dónde pone a tu blanco"] = "Alfa's own data: how much there is and where it puts your target"

-- 1.4.7 (paquete G): errores, datos propios
M.EN["%d tarea de Alfa se apagó por fallar varias veces seguidas. Puedes volver a encenderla."] = "%d Alfa task was switched off after failing several times in a row. You can turn it back on."
M.EN["%d tareas de Alfa se apagaron por fallar varias veces seguidas. Puedes volver a encenderlas."] = "%d Alfa tasks were switched off after failing several times in a row. You can turn them back on."
M.EN["%d error atrapado"] = "%d error caught"
M.EN["%d errores atrapados"] = "%d errors caught"
M.EN["Toca «Copiar», luego Ctrl+C, y pégalo en tu reporte. No lleva tu nombre ni tu reino."] = "Tap \"Copy\", then Ctrl+C, and paste it in your report. It doesn't include your name or your realm."
M.EN["Todo en orden"] = "All good"
M.EN["Alfa no ha atrapado ningún error."] = "Alfa hasn't caught any errors."
M.EN["Errores atrapados"] = "Caught errors"
M.EN["Lo que falló en Alfa, para mandárselo a Toxic"] = "What went wrong in Alfa, to send to Toxic"
M.EN["Volver a encender"] = "Turn back on"
M.EN["Las volví a encender"] = "I turned them back on"
M.EN["Copiar"] = "Copy"
M.EN["Borrar la lista"] = "Clear the list"
M.EN["Lista de errores borrada"] = "Error list cleared"
M.EN["tus errores de Alfa: verlos y copiarlos para tu reporte (/alfa errores borrar los quita)"] = "your Alfa errors: see and copy them for your report (/alfa errores borrar clears them)"
M.EN["El paquete Alfa_Datos está apagado en tu lista de addons: actívalo y Alfa sabrá más de misiones, PNJ y lugares."] = "The Alfa_Datos pack is turned off in your addon list: turn it on and Alfa will know more about quests, NPCs and places."
M.EN["El paquete Alfa_Datos llegó a medias (falta: %s): reinstala Alfa."] = "The Alfa_Datos pack arrived incomplete (missing: %s): reinstall Alfa."
M.EN["El paquete Alfa_Datos es de otra versión del juego: reinstala Alfa."] = "The Alfa_Datos pack is for another version of the game: reinstall Alfa."
M.EN["Al paquete Alfa_Datos le falta otra parte de Alfa encendida: reinstala Alfa completo."] = "The Alfa_Datos pack needs another part of Alfa turned on: reinstall all of Alfa."
M.EN["El juego no cargó el paquete Alfa_Datos (%s): reinstala Alfa."] = "The game didn't load the Alfa_Datos pack (%s): reinstall Alfa."
M.EN["Los datos de Alfa"] = "Alfa's data"
M.EN["Activar"] = "Turn on"
M.EN["Listo: activados y cargados."] = "Done: turned on and loaded."
-- 1.4.8: la ventanita para copiar del Kit (K.Copiar)
M.EN["Ya está seleccionado: cópialo con Ctrl+C y luego presiona Esc."] = "Already selected: copy it with Ctrl+C, then press Esc."

-- 1.4.8 (paquete G): migraciones, duraciones, mapas, comandos, filas del Kit, datos
M.EN["%d cambio de tus ajustes de una versión nueva falló tres veces y lo dejé pendiente. Puedes reintentarlo."] = "%d change to your settings from a new version failed three times and I left it pending. You can retry it."
M.EN["%d cambios de tus ajustes de una versión nueva fallaron tres veces y los dejé pendientes. Puedes reintentarlos."] = "%d changes to your settings from a new version failed three times and I left them pending. You can retry them."
M.EN["Reintentar"] = "Retry"
M.EN["Listo: tus ajustes quedaron al día"] = "Done: your settings are up to date"
M.EN["Todavía falla"] = "Still failing"
M.EN["Copia la lista de errores y mándasela a Toxic."] = "Copy the error list and send it to Toxic."
M.EN["%d h"] = "%d h"
M.EN["%d s"] = "%d s"
M.EN["%d h %02d min"] = "%d h %02d min"
M.EN["%d min %02d s"] = "%d min %02d s"
M.EN["Sigo midiendo los mapas donde me quedé (%d %%)..."] = "I'm picking up measuring the maps where I left off (%d %%)..."
M.EN["Este pide algo más o cambia algo tuyo: te lo dejo escrito en el chat para que lo revises."] = "This one needs something more or changes something of yours: I'll leave it typed in your chat so you can check it."
M.EN["Ctrl+clic: lo uso ya."] = "Ctrl+click: use it right away."
M.EN["Ctrl+clic usa ya los que no piden nada."] = "Ctrl+click uses right away the ones that need nothing else."
M.EN["Prende «%s» para usarlo."] = "Turn on \"%s\" to use it."
M.EN["Nuevo"] = "New"
M.EN["nuevo"] = "new"
M.EN["El paquete Alfa_Datos es de otra versión de Alfa: reinstala Alfa."] = "The Alfa_Datos pack is from another version of Alfa: reinstall Alfa."

-- 1.4.9 (paquete G): teclas, interruptores, avisos y respaldos
M.EN["Ya la usa el mando: clic otra vez"] = "The gamepad uses it: click again"
M.EN["Ya la usa «%s»: clic otra vez"] = "Used by \"%s\": click again"
M.EN["Ya está como venía"] = "Already as it came"
M.EN["Este interruptor ya tiene su valor de fábrica."] = "This switch already has its default value."
M.EN["Como venía de fábrica"] = "Back to the default"
M.EN["Lo dejé prendido, como venía."] = "I turned it on, as it came."
M.EN["Lo dejé apagado, como venía."] = "I turned it off, as it came."
M.EN["Los avisos de «%s» quedan en la campanita. Los vuelves a prender en Ajustes > Estilo y sonido."] = "Notices from \"%s\" stay in the bell. Turn them back on in Settings > Style and sound."
M.EN["Callar los avisos de «%s»"] = "Mute notices from \"%s\""
M.EN["Los avisos de errores se apagan en Ajustes > Estilo y sonido."] = "Error notices are turned off in Settings > Style and sound."
M.EN["Tus datos de Alfa llegaron vacíos"] = "Your Alfa data arrived empty"
M.EN["El archivo de Alfa llegó casi vacío (el juego lo cortó o se borró). Tengo una copia del %s: tus candados, lugares de ventanas, tu ficha y tus récords."] = "Alfa's file arrived almost empty (the game cut it or it was deleted). I have a copy from %s: your locks, window spots, your character card and your records."
M.EN["El archivo de Alfa llegó casi vacío (el juego lo cortó o se borró) y no tengo copia de tus datos. Tus ajustes tienen sus propios respaldos."] = "Alfa's file arrived almost empty (the game cut it or it was deleted) and I have no copy of your data. Your settings have their own backups."
M.EN["Restaurar"] = "Restore"
M.EN["Datos restaurados"] = "Data restored"
M.EN["Volvió %d parte. Algunas cosas se ven completas al recargar la interfaz."] = "%d part came back. Some things show in full after reloading the interface."
M.EN["Volvieron %d partes. Algunas cosas se ven completas al recargar la interfaz."] = "%d parts came back. Some things show in full after reloading the interface."

-- 1.5.0 (paquete social)
M.EN["La manada viaja"] = "The pack travels"
M.EN["El barco a %s ya viene"] = "The boat to %s is coming"
M.EN["El zepelín a %s ya viene"] = "The zeppelin to %s is coming"
M.EN["El tranvía a %s ya viene"] = "The tram to %s is coming"
M.EN["Prepárate: llega en %s"] = "Get ready: it arrives in %s"
M.EN["¡Ya llegó! Vamos, manada"] = "We're here! Let's go, pack"
M.EN["Puerto de Menethil"] = "Menethil Harbor"

-- 1.5.0 (paquete 2, el armazón de la ventana: Kit/Armazon.lua)
M.EN["Versión"] = "Version"
M.EN["Escala de los menús"] = "Menu scale"
M.EN["El menú de guías y esta ventana; se aplica al soltar. Clic derecho para restablecer."] = "The guide menu and this window; applies when you let go. Right-click to reset."
M.EN["Un proyecto comunitario"] = "A community project"
M.EN["Alfa en Discord"] = "Alfa on Discord"
M.EN["Informa de problemas, pide ayuda y entérate primero de las guías nuevas."] = "Report problems, ask for help and hear about new guides first."
M.EN["Nivel %d"] = "Level %d"
M.EN["Nivel máximo"] = "Maximum level"
M.EN["%d %% de experiencia"] = "%d %% experience"
M.EN["%d %% descansada"] = "%d %% rested"

-- 1.5.0 (paquete 2): las piezas de la ventana (Kit/Piezas.lua)
M.EN["Haz clic para copiar"] = "Click to copy"
M.EN["Haz clic otra vez para confirmar"] = "Click again to confirm"
M.EN["Restablecer valor predeterminado"] = "Reset to default"
M.EN["Entendido"] = "Got it"
M.EN["¿Callo estos?"] = "Shall I hush these?"
M.EN["Cerraste tres avisos de «%s». ¿Los callo? Seguirán guardados en la campanita."] = "You closed three \"%s\" notices. Shall I hush them? They'll still be kept in the bell."
M.EN["Sí, cállalos"] = "Yes, hush them"
M.EN["No, déjalos"] = "No, keep them"
M.EN["Al entrar"] = "At login"
M.EN["Con la calma"] = "During quiet time"
M.EN["De Lya"] = "From Lya"
-- 1.5.0 (oleada 3, B6): Alfa con mando (Mando.lua)
M.EN["Equis"] = "Cross"
M.EN["Círculo"] = "Circle"
M.EN["Cuadrado"] = "Square"
M.EN["Triángulo"] = "Triangle"
M.EN["Cruceta arriba"] = "D-pad up"
M.EN["Cruceta abajo"] = "D-pad down"
M.EN["Cruceta izquierda"] = "D-pad left"
M.EN["Cruceta derecha"] = "D-pad right"
M.EN["Elegir"] = "Select"
M.EN["Moverte"] = "Move"
M.EN["Ajustar"] = "Adjust"
M.EN["De fábrica"] = "Default"
M.EN["Pestañas"] = "Tabs"
M.EN["Mando"] = "Gamepad"
M.EN["Juega Alfa con mando: sus ventanas y sus botones."] = "Play Alfa with a gamepad: its windows and its buttons."
M.EN["Navegación"] = "Navigation"
M.EN["Tu mando"] = "Your gamepad"
M.EN["Nombres de los botones"] = "Button names"
M.EN["Los nombres que Alfa da a los botones de tu mando. «Automático» los lee del mando."] = "The names Alfa shows for your gamepad's buttons. Automatic reads them off the gamepad."
M.EN["Automático"] = "Automatic"
M.EN["Xbox (A, B, X, Y)"] = "Xbox (A, B, X, Y)"
M.EN["PlayStation (figuras)"] = "PlayStation (shapes)"
M.EN["Llevar las ventanas de Alfa con el mando"] = "Navigate Alfa's windows"
M.EN["Con una ventana de Alfa abierta: la cruceta se mueve, A elige, B cierra, LB y RB cambian de pestaña, Y vuelve a lo de fábrica. Al cerrarla, el juego recupera los botones. Fuera de combate."] = "With an Alfa window open: the d-pad moves, A picks, B closes, LB and RB switch tabs, Y resets a setting. When you close it, the game gets its buttons back. Out of combat only."
M.EN["Ayuda de los botones"] = "Button hints"
M.EN["Una barra bajo la ventana dice qué hace cada botón."] = "A bar under the window says what each button does."
M.EN["Usarlo también con teclado y ratón"] = "Use with the keyboard and mouse"
M.EN["Apagado, Alfa usa el mando solo con la interfaz de mando del juego. Prendido, también con teclado y ratón, mientras el mando esté prendido en las opciones del juego y conectado."] = "Off, Alfa uses the gamepad only with the game's gamepad interface. On, also with the keyboard and mouse interface, while the gamepad is turned on in the game's options and plugged in."
-- 1.5.7 (oficios): especializaciones, domar, reputación en Mis planes, ¿qué oficio elijo? y botones
M.EN["No hay avisos callados en esta sesión."] = "No muted alerts this session."
M.EN["Ya estaba todo activo: no hay avisos callados."] = "Everything was already on: no muted alerts."
M.EN["Listo: %d aviso vuelve a sonar."] = "Done: %d alert is back on."
M.EN["Listo: %d avisos vuelven a sonar."] = "Done: %d alerts are back on."
-- 1.5.8 (destinos): la sonda del instructor de oficio (/alfa datos instructor, /alfa confirmar)
M.EN["ya lo sabes"] = "you know it"
M.EN["puedes aprenderlo"] = "you can learn it"
M.EN["aún no"] = "not yet"
M.EN["%s (%s, pide %d)"] = "%s (%s, needs %d)"
M.EN["Instructor %d: enseña %s."] = "Trainer %d: teaches %s."
M.EN["Instructor %d: no enseña ningún rango de oficio, solo recetas."] = "Trainer %d: teaches no profession rank, only recipes."
M.EN["Abre la lista de un instructor de oficio y escribe /alfa datos instructor otra vez."] = "Open a profession trainer's list and type /alfa datos instructor again."
M.EN["¿Quién enseña Cocina Artesano en Forever?"] = "Who teaches Artisan Cooking in Forever?"
M.EN["Con Cocina en 225, abre la lista completa del instructor de tu capital y escribe /alfa datos instructor.\nFunciona si: dice qué rangos enseña. Si alguno pide 200 o más, cuéntanoslo."] = "With Cooking at 225, open the full list of your capital's trainer and type /alfa datos instructor.\nIt works if: it says which ranks they teach. If any asks for 200 or more, tell us."
-- 1.5.8 (banco): el testigo de guardado (Guardado.lua, /alfa confirmar)
M.EN["¿Se guardó tu última salida?"] = "Was your last logout saved?"
M.EN["Tu última salida se guardó bien: el tiempo jugado del juego y el que guardó Alfa difieren %d s."] = "Your last logout was saved fine: the game's played time and the one Alfa saved differ by %d s."
M.EN["Alfa no vio %s de juego de este personaje: la última vez el juego se cerró sin guardar (se cayó, se cerró a la fuerza o se apagó la PC) o jugaste sin Alfa."] = "Alfa missed %s of play on this character: last time the game closed without saving (it crashed, was force-closed or the PC shut down) or you played without Alfa."
M.EN["Lo que Alfa tiene guardado es de antes de tu último juego: viene de un respaldo o de otra PC."] = "What Alfa has saved is older than your last session: it comes from a backup or another PC."
M.EN["Alfa aún no tiene con qué comparar: lo sabrá la próxima vez que entres (con «Tiempo jugado» prendido)."] = "Alfa has nothing to compare with yet: it will know next time you log in (with \"Your played time in My progress\" on)."
M.EN["Alfa lo sabe unos segundos después de entrar, cuando el juego le da tu tiempo jugado."] = "Alfa knows a few seconds after you log in, when the game gives it your played time."
M.EN["1. Juega unos minutos y sal del juego como siempre.\n2. Entra otra vez y abre /alfa confirmar.\nFunciona si: este punto dice que tu última salida se guardó bien. Si cierras el juego a la fuerza (Administrador de tareas), al volver dice cuántos minutos no vio."] = "1. Play a few minutes and log out as usual.\n2. Log in again and open /alfa confirmar.\nWorks if: this item says your last logout was saved fine. If you force-close the game (Task Manager), when you come back it says how many minutes it missed."
M.EN["Lo que Alfa guarda está sano: %d valores, %d KB."] = "What Alfa saves is healthy: %d values, %d KB."
M.EN["Alfa tiene %d cosas que el juego no puede guardar (la primera: %s, %s)."] = "Alfa has %d things the game can't save (the first: %s, %s)."
-- 1.8.9 (2, 9): lo que el guardado dice trae su botón
M.EN["Algo no se puede guardar"] = "Something can't be saved"
M.EN["Ver las fallas"] = "See the problems"
M.EN["La última vez no se guardó todo"] = "Not everything was saved last time"
M.EN["El juego se cerró antes de guardar y Alfa no vio %s de lo que jugaste. Lo que guardaste antes sigue ahí."] = "The game closed before saving and Alfa missed %s of what you played. What you saved before is still there."
M.EN["Ver qué pasó"] = "See what happened"

-- 1.5.9 (calma): Tranquilo, como viene Alfa
M.EN["Callado: Alfa está en Tranquilo"] = "Silenced: Alfa is on Quiet"
M.EN["Solo la primera vez"] = "Only the first time"
M.EN["El anuncio grande sale la primera vez que pisas una zona; después, el nombre que pone el juego. Las peligrosas, siempre."] = "The big announcement shows the first time you set foot in a zone; after that, the game's own name. Dangerous ones, always."
M.EN["Alfa ahora habla menos"] = "Alfa talks less now"
M.EN["Te avisa lo urgente, lo que pides y lo que es ahora o nunca. Lo demás te espera en Inicio y en la campanita."] = "It tells you what's urgent, what you ask for and what's now or never. The rest waits for you in Home and under the bell."
M.EN["Déjalo como estaba"] = "Leave it as it was"
M.EN["Listo: Alfa habla como antes"] = "Done: Alfa talks like before"
M.EN["Si cambias de idea: Ajustes, Estilo y sonido, «¿Cuánto ruido?»."] = "If you change your mind: Settings, Style and sound, «How much noise?»."
M.EN["Inicio"] = "Home"
-- 1.7.0 (frente E: economía)
M.EN["%s, desde el %s: %d visitas; %d de %d botones usados"] = "%s, since %s: %d visits; %d of %d buttons used"
M.EN["sin usar: %s"] = "never used: %s"
-- 1.7.1 (confirmar)
M.EN["%s y %d más"] = "%s and %d more"
M.EN["Desde el %s: entradas al juego, %d; Alfa abierta, %d. Lo que más ves: %s"] = "Since %s: times you entered the game, %d; times Alfa was opened, %d. What you look at most: %s"
M.EN["nada aún"] = "nothing yet"
M.EN["Lo que nunca abriste: %s"] = "What you never opened: %s"
M.EN["Los botones que más usas: %s"] = "The buttons you use most: %s"
M.EN["%s %d de %d"] = "%s %d of %d"
M.EN["Botones sin tocar en lo que abres: %s"] = "Untouched buttons in what you do open: %s"
M.EN["Aún no hay nada contado: abre Alfa y úsala un rato."] = "Nothing counted yet: open Alfa and use it for a while."
M.EN["qué páginas y botones de Alfa usas más y cuáles nunca (solo en tu PC)"] = "which Alfa pages and buttons you use most and which never (only on your PC)"
-- (fin de 1.7.1 confirmar)
-- 1.7.7 (barras): sondas de solo lectura (SondasJuego.lua)
M.EN["Tus barras de acción"] = "Your action bars"
M.EN["Juega como siempre, también cambiando de actitud o de forma en una pelea."] = "Play as usual, including switching stance or form during a fight."
M.EN["Una vez la barra se quedó en otra página (%s)."] = "Once the bar stayed on another page (%s)."
M.EN["%d veces la barra se quedó en otra página (la última, %s)."] = "%d times the bar stayed on another page (the last one, %s)."
M.EN["Al empezar una pelea, tu tecla %s hacía otra cosa (%s)."] = "When a fight started, your %s key did something else (%s)."
M.EN["%d cambios de barra, todos bien."] = "%d bar changes, all fine."
M.EN["Funciones viejas del juego"] = "The game's old functions"
M.EN["Nada que hacer: Alfa solo lo lee."] = "Nothing to do: Alfa only reads it."
M.EN["El juego las trae prendidas."] = "The game has them turned on."
M.EN["El juego las trae apagadas."] = "The game has them turned off."
-- (fin de 1.7.7 barras)
-- 1.7.8 (núcleo y kit: calma en las mazmorras y la tarjeta al salir, Momentos.lua)
M.EN["Calma entre peleas en mazmorras"] = "Calm between fights in dungeons"
M.EN["Dentro de una mazmorra, lo que no es urgente espera unos segundos sin pelea (o a que caiga un jefe) y no te sale entre un grupo y otro."] = "Inside a dungeon, anything that isn't urgent waits a few seconds without a fight (or for a boss to fall) and doesn't pop up between one pack and the next."
M.EN["Mientras cazabas adentro"] = "While you were hunting inside"
-- (fin de 1.7.8 núcleo y kit)

-- 1.7.9 (las 80 mejoras: errores, optimización, seguimiento, mapa, filtrados, interfaz y Lya)
M.EN["%d aviso del sistema"] = "%d system notice"
M.EN["%d avisos del sistema"] = "%d system notices"
M.EN["Tu menú, a tu medida"] = "Your menu, your way"
M.EN["En %d días no abriste estas páginas. Marca las que quieras quitar del menú: siguen en el buscador y las devuelves con un clic."] = "You haven't opened these pages in %d days. Tick the ones you want off the menu: they stay in search and come back with one click."
M.EN["%d página marcada"] = "%d page ticked"
M.EN["%d páginas marcadas"] = "%d pages ticked"
M.EN["Quitar del menú"] = "Remove from menu"
M.EN["Fuera de tu menú"] = "Off your menu"
M.EN["%s. Siguen en el buscador de la ventana."] = "%s. They're still in the window's search."
M.EN["El mapa de Alfa"] = "Alfa's map"
M.EN["la tecla"] = "the key"
M.EN["el minimapa"] = "the minimap"
M.EN["el menú Esc"] = "the Esc menu"
M.EN["el recuadro"] = "the tracker"
M.EN["el menú de Alfa"] = "Alfa's menu"
M.EN["la lista de addons"] = "the addon list"
M.EN["el botón flotante"] = "the floating button"
M.EN["los ajustes del juego"] = "the game's settings"
M.EN["otro lado"] = "somewhere else"
M.EN["la ventana de Alfa"] = "Alfa's window"
M.EN["el mapa"] = "the map"
M.EN["Cómo abres Alfa: %s"] = "How you open Alfa: %s"
M.EN["Lo que buscas (búsquedas terminadas): %s"] = "What you search for (finished searches): %s"
M.EN["Avisos: salieron %d; tocaste %d, cerraste %d, se fueron solos %d y Lya dijo %d"] = "Notices: %d shown; you clicked %d, closed %d, %d went away on their own and Lya said %d"
M.EN["Los avisos que más se van solos: %s"] = "Notices that most often go away on their own: %s"
M.EN["Lo que más memoria apartó en esta sesión: %s"] = "What took the most memory this session: %s"
M.EN["la memoria de todos tus addons en la sesión: %s"] = "the memory of all your addons this session: %s"
M.EN["lo que más tardó en cargar: %s"] = "what took longest to load: %s"
M.EN["lo que más tardó en cargar (con /reload): %s"] = "what took longest to load (after /reload): %s"
-- 1.8.2 (frente 1, la carga medida: Medidas.lua, /alfa rendimiento)
M.EN["antes de entrar, esperando al juego (no cuenta como carga): %s"] = "before entering, waiting for the game (not counted as loading): %s"
M.EN["paquetes que cargó jugando (%d): %s"] = "packages loaded while playing (%d): %s"
-- 1.8.4 (datos): /alfa rendimiento por parte, basura soltada y quién pidió cada paquete
M.EN["  %s: %.1f MB (%+.1f MB desde que entraste)"] = "  %s: %.1f MB (%+.1f MB since you logged in)"
M.EN["Listo: Alfa soltó %.1f MB de memoria que ya no ocupaba. Ahora usa %.1f MB."] = "Done: Alfa released %.1f MB of memory it no longer needed. It now uses %.1f MB."
M.EN["(lo pidió %s)"] = "(requested by %s)"
-- 1.8.2 (frente 2, «Pedir grupo»: PedirGrupo.lua)
M.EN["Busco grupo para %s en %s (nivel %d). ¡Susúrrame!"] = "LFG for %s in %s (level %d). Whisper me!"
M.EN["Busco grupo para %s en %s. ¡Susúrrame!"] = "LFG for %s in %s. Whisper me!"
M.EN["Busco grupo para %s (nivel %d). ¡Susúrrame!"] = "LFG for %s (level %d). Whisper me!"
M.EN["Busco grupo para %s. ¡Susúrrame!"] = "LFG for %s. Whisper me!"
M.EN["«Pedir grupo» escribe en tu chat"] = "«Ask for a group» writes in your chat"
M.EN["En una misión de grupo, toca «Pedir grupo»: el mensaje queda en tu caja del chat y tú lo mandas con Intro."] = "On a group quest, tap «Ask for a group»: the message is left in your chat box and you send it with Enter."
M.EN["Quedó en tu chat %d veces."] = "It was left in your chat %d times."
-- 1.8.3 (21, 45): avisos que aprenden y el talento que sigue en la tarjeta de nivel
M.EN["Dejo de avisarte de esto"] = "I'll stop telling you about this"
M.EN["No tocaste «%s» tres veces seguidas. Ya no sale; queda en «Lo que me perdí»."] = "You didn't touch “%s” three times in a row. It won't show anymore; it stays in “What I missed”."
M.EN["Volver a avisar"] = "Tell me again"
M.EN["este aviso"] = "this notice"
M.EN["Aplicar"] = "Apply"
M.EN["sigue %s"] = "next: %s"

-- 1.8.3 (47): PorVer.lua
M.EN["Estás en una mazmorra: aprieta M para ver el plano de Alfa y dime en /alfa confirmar si te sirvió."] = "You are in a dungeon: press M to see Alfa's map and tell me in /alfa confirmar if it helped."
M.EN["Con tu ventana de oficio abierta: desencanta tres cosas verdes o mejores y Alfa anota lo que sale."] = "With your profession window open: disenchant three green or better items and Alfa notes what comes out."
M.EN["Vas en grupo: si alguien lleva una misión que tú puedes tomar, pídesela en Mis misiones (/alfa confirmar)."] = "You are in a group: if someone has a quest you can take, ask for it in My quests (/alfa confirmar)."
M.EN["Vas en grupo: mira si distingues a cada quien por su color y dímelo en /alfa confirmar."] = "You are in a group: see if you can tell everyone apart by color and tell me in /alfa confirmar."
-- 1.8.3 (oro): oro, el 40 y tus oficios
M.EN["Lo que usas sin abrir su página: %s"] = "What you use without opening its page: %s"
-- 1.8.8 (frente grupo, M7): el papel que le falta a tu grupo
M.EN["un tanque"] = "a tank"
M.EN["un sanador"] = "a healer"
M.EN["Nos falta %s para %s en %s. ¡Susúrrame!"] = "We need %s for %s in %s. Whisper me!"
M.EN["Nos falta %s para %s. ¡Susúrrame!"] = "We need %s for %s. Whisper me!"
M.EN["No tocaste «%s» %d veces seguidas. Queda en «Lo que me perdí»; en una semana te lo digo otra vez."] = "You ignored \"%s\" %d times in a row. It stays in \"What I missed\"; I'll tell you again in a week."
-- 1.9.4 (medida): Sondas194.lua
M.EN["Nada que hacer: Alfa lo mira mientras juegas."] = "Nothing to do: Alfa checks it while you play."
M.EN["¿Alfa puede leer tu vida en pelea?"] = "Can Alfa read your health in combat?"
M.EN["Se leyó %d de %d veces fuera de pelea y %d de %d en pelea."] = "It was readable %d of %d times out of combat and %d of %d in combat."
M.EN["Un ícono que se aclara con tu vida escondida"] = "An icon that fades with your hidden health"
M.EN["El juego aceptó la opacidad %d veces. Falta ver cómo se ve."] = "The game accepted the opacity %d times. How it looks is still to be seen."
M.EN["El juego no la aceptó (%d veces)."] = "The game didn't accept it (%d times)."
M.EN["Habilidades que piden otra actitud"] = "Abilities that need another stance"
M.EN["Solo para guerreros."] = "Warriors only."
M.EN["En pelea, el juego no dice tu actitud."] = "In combat, the game doesn't tell your stance."
M.EN["En otra actitud, el juego dijo «se puede» %d veces, «falta ira» %d y «no se puede» %d."] = "In another stance, the game said “usable” %d times, “not enough rage” %d and “not usable” %d."
M.EN["En pelea, el juego no contesta por las habilidades de otra actitud."] = "In combat, the game doesn't answer for abilities of another stance."
M.EN["¿Se pide grupo para mazmorras por el chat?"] = "Do people look for dungeon groups in chat?"
M.EN["Nada que hacer: Alfa solo cuenta mensajes, sin guardar quién ni qué dijo."] = "Nothing to do: Alfa only counts messages; it never saves who or what they said."
M.EN["%d de %d mensajes pedían grupo."] = "%d of %d messages were looking for a group."
M.EN["¿Cabe una bolsa normal en la quinta ranura?"] = "Does a normal bag fit in the fifth slot?"
M.EN["Si ya llevas una bolsa ahí, Alfa mira de qué tipo es."] = "If you already have a bag there, Alfa checks what kind it is."
M.EN["Llevas una bolsa normal ahí."] = "You have a normal bag there."
M.EN["Una tanda completa"] = "A full batch"
M.EN["Empieza una tanda y acábala: se marca sola."] = "Start a batch and finish it: it checks itself off."
M.EN["Tandas: empezaste %d y acabaste %d."] = "Batches: you started %d and finished %d."
M.EN["Tu meta, de dos en dos niveles"] = "Your goal, two levels at a time"
M.EN["Se marca sola al abrir «Para ti»."] = "Checks itself off when you open “For you”."
M.EN["Tu meta va del nivel %d al %d."] = "Your goal goes from level %d to %d."
M.EN["El peligro que eliges"] = "The danger you choose"
M.EN["Se marca solo al elegir Tranquilo o Arriesgado en «Para ti»."] = "Checks itself off when you pick Calm or Risky in “For you”."
M.EN["Elegiste Tranquilo y Alfa lo guardó."] = "You picked Calm and Alfa saved it."
M.EN["Elegiste Arriesgado y Alfa lo guardó."] = "You picked Risky and Alfa saved it."
-- 1.9.6 (de qué vas al pedir grupo: PedirGrupo.lua)
M.EN["voy de tanque"] = "I can tank"
M.EN["voy a curar"] = "I can heal"
M.EN["voy de daño"] = "I'm damage"
M.EN["Busco grupo para %s en %s: %s (nivel %d). ¡Susúrrame!"] = "Looking for a group for %s in %s: %s (level %d). Whisper me!"
M.EN["Busco grupo para %s: %s (nivel %d). ¡Susúrrame!"] = "Looking for a group for %s: %s (level %d). Whisper me!"
