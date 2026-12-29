-- Alfa - Recolección: textos en inglés para clientes que no son esMX/esES.
-- El español es el idioma principal y va en el código, dentro de L["..."].

local _, M = ...

M.EN = {
	-- 1.4.2 (economía)
	["Con %s %d te dan puntos: %s."] = "With %s %d these give you points: %s.",
	["Lo verde (%s) a veces."] = "The green ones (%s) sometimes.",
	["A subir %s"] = "Let's level %s",
	["Atenuar lo que recolectaste hace poco"] = "Dim what you gathered recently",
	["Subir %s"] = "Level %s",
	["O deja que Alfa te lleve a la zona donde más subes tu oficio."] = "Or let Alfa take you to the zone where you level your profession the most.",
	["Un nodo que recolectaste en los últimos minutos se ve tenue en el mapa y el minimapa (aún no vuelve), y su cuadro dice hace cuánto."] = "A node you gathered in the last few minutes looks dim on the map and minimap (it hasn't come back yet), and its tooltip says how long ago.",
	["Uso: /alfa recoleccion [ruta [mineria|hierbas|pesca|tesoros] | subir [mineria|hierbas] | guiar | parar | mapa | minimapa]"] = "Usage: /alfa recoleccion [ruta [mineria|hierbas|pesca|tesoros] | subir [mineria|hierbas] | guiar | parar | mapa | minimapa]",
	["Lo recolectaste hace un momento: aún no vuelve."] = "You gathered it a moment ago: it hasn't come back yet.",
	["Lo recolectaste hace %d minuto: puede que aún no vuelva."] = "You gathered it %d minute ago: it may not be back yet.",
	["Lo recolectaste hace %d minutos: puede que aún no vuelva."] = "You gathered it %d minutes ago: it may not be back yet.",
	["Clic: la flecha te lleva aquí. Mayús+clic: una ruta por todos los de este recurso en la zona."] = "Click: the arrow takes you here. Shift+click: a route through all of this resource in the zone.",
	["Ruta de %s: %s"] = "%s route: %s",
	["Tu personaje no tiene ese oficio. Te lo enseña un instructor de profesión."] = "Your character doesn't have that profession. A profession trainer teaches it.",
	["Tu oficio ya está al máximo. ¡Bien hecho!"] = "Your profession is already maxed. Well done!",
	["No encontré una zona de tu facción con lo que te da puntos."] = "I couldn't find a zone of your faction with what gives you points.",
	-- 1.4.0 (diario): mejoras del día a día
	["Llévame"] = "Take me there",
	["¡%s %d!"] = "%s %d!",
	["Ya puedes minar %s."] = "You can now mine %s.",
	["Ya puedes recoger %s."] = "You can now gather %s.",
	["«Llévame» te lleva a la zona más cercana de tu nivel."] = "\"Take me there\" leads you to the nearest zone for your level.",
	["Te falta la herramienta"] = "You're missing the tool",
	["Necesitas %s en tus bolsas. Tienes uno en el banco: sácalo la próxima vez que pases."] = "You need %s in your bags. You have one in the bank: take it out next time you're there.",
	["Necesitas %s en tus bolsas. Lo venden los comerciantes de suministros de oficios en las ciudades y los pueblos grandes."] = "You need %s in your bags. Trade supplies vendors sell it in cities and large towns.",
	["Avisar al poder recolectar algo nuevo"] = "Tell me when I can gather something new",
	["Avisar si te falta el pico o el cuchillo"] = "Tell me if I'm missing the pick or the knife",
	["Al subir Minería o Herboristería al nivel de otro recurso, o Desuello cuando tu zona de caza ya casi no da puntos, un aviso con «Llévame» a la zona que te conviene."] = "When Mining or Herbalism reaches the level of a new resource, or Skinning when your hunting zone barely gives points anymore, a notice with \"Take me there\" to the zone that suits you.",
	["Si el juego no te deja minar o desollar por la herramienta, Alfa te dice qué falta y dónde se compra."] = "If the game won't let you mine or skin because of the tool, Alfa tells you what's missing and where to buy it.",
	["Recolección"] = "Gathering",
	["Minería"] = "Mining",
	["Hierbas"] = "Herbs",
	["Bancos de peces"] = "Fishing pools",
	["Tesoros"] = "Treasures",
	["Herboristería"] = "Herbalism",
	["Pesca"] = "Fishing",

	-- Cuadro de información de un nodo
	["Requiere %s (%d)"] = "Requires %s (%d)",
	["(tienes %d)"] = "(you have %d)",
	["Lo recolectaste 1 vez"] = "You gathered it once",
	["Lo recolectaste %d veces"] = "You gathered it %d times",
	["última: %s"] = "last: %s",
	["Todavía no lo recolectas"] = "Not gathered yet",
	["De la base de datos incluida"] = "From the included database",
	["%d nodos en esta zona del mapa"] = "%d nodes in this part of the map",
	["y %d recursos más"] = "and %d more resources",
	["Los recolectaste %d veces en total"] = "You gathered them %d times in all",
	["Clic: la flecha te lleva aquí."] = "Click: the arrow takes you here.",
	["%s y %d más"] = "%s and %d more",
	["Lugar conocido: el punto del rastreo del juego dice si ahora hay algo."] = "Known location: the game's tracking dot tells whether something is there now.",

	-- Ruta de farmeo
	["No sé en qué zona estás."] = "Your zone is unknown.",
	["No hay nodos conocidos en esta zona."] = "No known nodes in this zone.",
	["Hacen falta al menos 3 lugares distintos de ese recurso en la zona."] = "A route needs at least 3 different spots of that resource in the zone.",
	["Ruta %d/%d: %s"] = "Route %d/%d: %s",
	-- 1.3.6
	["La flecha ya no sigue tu ruta para juntar."] = "The arrow no longer follows your gathering route.",
	["%d paradas · %s · unos %d min a pie (%d montado)"] = "%d stops · %s · about %d min on foot (%d mounted)",
	["Qué recolectar"] = "What to gather",
	["El tipo de nodos que une la ruta."] = "The kind of nodes the route links.",
	["Recurso"] = "Resource",
	["Todos los de ese tipo, o solo uno (por ejemplo, solo cobre). Entre paréntesis, cuántos hay en tu zona."] = "All of that kind, or just one (for example, only copper). In brackets, how many are in your zone.",
	["Todos"] = "All",
	["Crear ruta"] = "Create route",
	["Ruta lista en %s: %s"] = "Route ready in %s: %s",
	["Guiarme"] = "Guide me",
	["Detener"] = "Stop",
	["Ver en el mapa"] = "Show on the map",
	["Borrar"] = "Delete",

	-- Ajustes
	["Dónde se ven"] = "Where they show",
	["En el mapa del mundo"] = "On the world map",
	["En el minimapa"] = "On the minimap",
	["Los nodos que tienes cerca. El punto del rastreo del juego dice si ahora hay algo ahí."] = "The nodes near you. The game's tracking dot tells whether something is there now.",
	["Tamaño en el mapa"] = "Size on the map",
	["Tamaño en el minimapa"] = "Size on the minimap",
	["Qué se ve"] = "What shows",
	["Filones y depósitos de mineral."] = "Mineral veins and deposits.",
	["Las plantas de herboristería."] = "Herbalism plants.",
	["Bancos y restos flotantes donde pescar."] = "Pools and floating wreckage to fish in.",
	["Cofres, baúles y almejas que se abren."] = "Chests, footlockers and clams you can open.",
	["Ocultar lo de profesiones que no tienes"] = "Hide what your professions can't gather",
	["Sin Minería no ves filones; sin Herboristería, hierbas; sin Pesca, bancos. Los tesoros siempre se ven."] = "Without Mining you see no veins; without Herbalism, no herbs; without Fishing, no pools. Treasures always show.",
	["Solo lo que ya puedes recolectar"] = "Only what you can gather now",
	["Esconde lo que pide más habilidad de la que tienes. Sin esto se ve gris y tenue."] = "Hides what needs more skill than you have. Without this it shows grey and faded.",
	["Juntar nodos cercanos al alejar"] = "Group nearby nodes when zoomed out",
	["Los nodos que se pisarían en pantalla van en un solo pin con su cantidad. Al acercar el mapa se separan."] = "Nodes that would overlap on screen share one pin with their count. Zoom in and they split.",
	["Usar la base de datos incluida"] = "Use the included database",
	["Los nodos que trae Alfa. Sin esto solo ves los que tú descubriste."] = "The nodes Alfa ships with. Without it you only see the ones you found.",

	-- Resumen e historial
	["Zona %d"] = "Zone %d",
	["y %d más"] = "and %d more",
	["en %s"] = "in %s",
	["%s por hora"] = "%s per hour",
	["Esta sesión, por recurso"] = "This session, by resource",
	["Lo que obtuviste en esta sesión"] = "What you got this session",
	["Por zona (este personaje)"] = "By zone (this character)",
	["Sesiones anteriores"] = "Earlier sessions",

	-- Datos
	["Borrar lo que descubrí"] = "Delete what I found",
	["¿Borrar lo que descubriste?"] = "Delete what you found?",
	["Borrar el historial"] = "Delete the history",
	["¿Borrar el historial?"] = "Delete the history?",
	["Se borran las sesiones, las zonas y los objetos de este personaje. No se puede deshacer."] = "This character's sessions, zones and items are deleted. This can't be undone.",
	["La base incluida trae %s lugares en %d zonas. Tú descubriste %s."] = "The included database has %s spots in %d zones. You found %s.",

	-- Módulo y comandos
	-- 1.3.6
	["Minas, hierbas, pesca y tesoros, con rutas para juntar"] = "Mining, herbs, fishing and treasures, with gathering routes",
	-- 1.3.6
	["Todavía no tienes una ruta"] = "You don't have a route yet",
	["Alfa arma una con lo que puedes juntar en tu zona y la flecha te lleva de punto en punto."] = "Alfa builds one from what you can gather in your zone, and the arrow takes you from spot to spot.",
	["Crear una ruta aquí"] = "Create a route here",
	["Nodos visibles."] = "Nodes shown.",
	["Nodos ocultos."] = "Nodes hidden.",
	-- 1.3.6
	["Abre Recolección. Con «ruta», crea y sigue una ruta para juntar en tu zona."] = "Opens Gathering. With \"ruta\", creates and follows a gathering route in your zone.",

	-- Página (Kit)
	["Calculando la vuelta más corta…"] = "Working out the shortest loop…",
	["Alfa ordena las paradas para que no camines de más. Tarda unos segundos y no traba el juego."] = "Alfa orders the stops so you don't walk more than needed. It takes a few seconds and doesn't stall the game.",
	["Calculando"] = "Working",
	["Siguiendo tu ruta de %s"] = "Following your %s route",
	["%s. La flecha te lleva a la parada %d; al llegar o recolectar ahí pasa sola a la siguiente."] = "%s. The arrow takes you to stop %d; once you arrive or gather there it moves on to the next one.",
	["En camino"] = "On the way",
	["Parada %d de %d"] = "Stop %d of %d",
	["Tu ruta de %s en %s está lista"] = "Your %s route in %s is ready",
	["Pulsa Guiarme y la flecha te lleva de parada en parada desde la más cercana."] = "Press Guide me and the arrow takes you from stop to stop, starting with the closest.",
	["Lista"] = "Ready",
	["Borrar la ruta"] = "Delete the route",
	["Aquí no hay nodos que recolectar"] = "Nothing to gather here",
	["Dentro de mazmorras y ciudades no hay nodos. Sal al mundo y tu ruta se arma en un clic."] = "Dungeons and cities have no nodes. Head out into the world and your route is one click away.",
	["Sin zona"] = "No zone",
	["Pocos lugares de %s en %s"] = "Few %s spots in %s",
	["Una ruta necesita al menos 3 lugares que tu habilidad alcance. Elige otro tipo o recurso abajo, o recolecta aquí: Alfa anota cada nodo que encuentras."] = "A route needs at least 3 spots your skill can reach. Pick another kind or resource below, or gather here: Alfa records every node you find.",
	["1 lugar"] = "1 spot",
	["%d lugares"] = "%d spots",
	["Arma una ruta de %s en %s"] = "Build a %s route in %s",
	["Une los %d lugares que tu habilidad alcanza en una vuelta corta, la dibuja en el mapa y la flecha te lleva de parada en parada."] = "Links the %d spots your skill can reach in a short loop, draws it on the map, and the arrow takes you from stop to stop.",
	["Tipo"] = "Kind",
	["Recolectado"] = "Gathered",
	["Por hora"] = "Per hour",
	["Cargando…"] = "Loading…",
	["Todavía no recolectas nada"] = "Nothing gathered yet",
	["Mina, herboriza, pesca en un banco o abre un cofre: aquí verás cuánto, qué te dio cada nodo y en qué zona."] = "Mine, pick herbs, fish a pool or open a chest: here you'll see how much, what each node gave you and in which zone.",
	["Los nodos de la zona que miras, con su nombre, nivel y cuántas veces los recolectaste al pasar el ratón. Clic en uno: la flecha te lleva."] = "The nodes of the zone you are looking at; hover one for its name, level and how often you gathered it. Click one: the arrow takes you there.",
	["En el mapa"] = "On the map",
	["Tus datos"] = "Your data",
	["Lo que conoce Alfa"] = "What Alfa knows",
	["Se quitan los nodos que anotaste al recolectar y cuántas veces los recolectaste. La base incluida se queda. No se puede deshacer."] = "The nodes you recorded while gathering, and how often you gathered them, are removed. The included database stays. This can't be undone.",
	["Tu historial"] = "Your history",
	["Las sesiones, las zonas y los objetos de este personaje."] = "This character's sessions, zones and items.",
	["Esta sesión"] = "This session",
	["Uso: /alfa recoleccion [ruta [mineria|hierbas|pesca|tesoros] | guiar | parar | mapa | minimapa]"] = "Usage: /alfa recoleccion [ruta [mineria|hierbas|pesca|tesoros] | guiar | parar | mapa | minimapa]",
	-- Sin profesión de recolección
	["Aprende Minería o Herboristería"] = "Learn Mining or Herbalism",
	["Tu personaje todavía no recolecta. Con Minería o Herboristería, Alfa une las minas o las hierbas de tu zona en una vuelta corta. Te las enseña un instructor de profesión."] = "Your character doesn't gather yet. With Mining or Herbalism, Alfa links the mines or herbs in your zone into a short loop. A profession trainer teaches them.",
	["Sin profesión"] = "No profession",
	["Instructor de Minería"] = "Mining trainer",
	["Instructor de Herboristería"] = "Herbalism trainer",
	["Pregúntale a un guardia de la ciudad por el instructor de la profesión."] = "Ask a city guard for the profession trainer.",
	-- Mapa continuo (1.1.8)
	["Varios puntos juntos: acércate en el mapa para verlos."] = "Several spots together: zoom in on the map to see them.",
	-- 1.3.7
	["Los recolectaste %d vez en total"] = "You gathered them %d time in total",
	["Nodos en el mapa del mundo: visibles."] = "Nodes on the world map: shown.",
	["Nodos en el mapa del mundo: ocultos."] = "Nodes on the world map: hidden.",
	["Nodos en el minimapa: visibles."] = "Nodes on the minimap: shown.",
	["Nodos en el minimapa: ocultos."] = "Nodes on the minimap: hidden.",
}

-- 1.3.9 (oficios): «Llévame» a un material y los puntos vacíos
M.EN["Aquí no hay ahora; voy al siguiente (%d de %d)."] = "Nothing here right now; on to the next one (%d of %d)."
M.EN["Voy al siguiente (%d de %d)."] = "On to the next one (%d of %d)."
M.EN["Mejor para tu nivel: %s, %d puntos, nivel %d–%d."] = "Best for your level: %s, %d spots, level %d–%d."
M.EN["La mejor zona: %s, %d puntos."] = "The best zone: %s, %d spots."
M.EN["%s sale a veces en lugar de %s: aquí hay %d."] = "%s sometimes spawns instead of %s: there are %d here."
M.EN["Ruta a %s"] = "Route to %s"
M.EN["No encontré ese recurso en las zonas de tu facción."] = "I couldn't find that resource in your faction's zones."

-- 1.4.0 (plan 73): la ruta corta de los pasos de juntar (Junta.lua)
M.EN["Ruta corta en %s"] = "Short route in %s"
M.EN["%d paradas cerca de ti, empezando por la más cercana. Al terminar el paso, la flecha vuelve a tu guía."] = "%d stops near you, starting with the closest. When the step is done, the arrow goes back to your guide."
M.EN["Guiar los pasos de juntar con una ruta corta"] = "Guide gathering steps with a short route"
M.EN["Cuando tu guía pide juntar un mineral o una hierba, la flecha te lleva por las vetas más cercanas de una zona de tu nivel, empezando por la más cercana."] = "When your guide asks you to gather an ore or an herb, the arrow takes you through the closest nodes in a zone for your level, starting with the nearest."
M.EN["El más cercano está a %s de ti."] = "The closest one is %s from you."

-- 1.4.0 (oficios)
M.EN["Oro estimado"] = "Estimated gold"
M.EN["≈ %s por hora"] = "≈ %s per hour"
-- 1.4.1: elegir a dónde ir por un material
M.EN["En otro continente: barco o vuelo (cuesta oro)"] = "On another continent: boat or flight (costs gold)"
M.EN["%s: quizá te convenga volar (cuesta oro)"] = "%s: you may want to fly (costs gold)"
M.EN["%s, unos %d min a pie"] = "%s, about %d min on foot"
M.EN["nivel %d–%d"] = "level %d–%d"
M.EN["%d puntos"] = "%d spots"
M.EN["Cerca de ti"] = "Near you"
M.EN["Cerca de ti y recomendado"] = "Near you and recommended"
M.EN["El lugar recomendado"] = "The recommended place"
M.EN["Otra zona"] = "Another zone"
M.EN["Guíame"] = "Guide me" -- 1.4.1

-- 1.4.3 (oro: Un plan para conseguir…, recolección y pesca)
M.EN["La de más nodos"] = "The one with the most nodes"
M.EN["Según lo que has visto, vuelve en unos %d minuto."] = "From what you've seen, it comes back in about %d minute."
M.EN["Según lo que has visto, vuelve en unos %d minutos."] = "From what you've seen, it comes back in about %d minutes."
M.EN["Cada vuelta: unos %d min montado, con lo que tardas en recoger. Pasas por unos %d lugares por hora (no todos tienen nodo a la vez)."] = "Each lap: about %d min mounted, counting gathering. You pass about %d spots per hour (not all have a node at once)."
M.EN["Si la acabas antes de %d min, los primeros aún no vuelven: date otra vuelta por la zona o haz otra cosa."] = "If you finish before %d min, the first ones won't be back yet: loop around the zone or do something else."
M.EN["Tu vuelta de %s en %s"] = "Your %s loop in %s"
M.EN["%d lugares de tu nivel (lo que todavía te da puntos) en una vuelta cerrada: Alfa te dice cuánto tarda y cuántos nodos por hora deja."] = "%d spots at your level (what still gives you points) in a closed loop: Alfa tells you how long it takes and how many nodes per hour it gives."
M.EN["Vuelta de mi nivel"] = "Loop for my level"
M.EN["Uso: /alfa recoleccion [ruta [mineria|hierbas|pesca|tesoros] | subir [mineria|hierbas] | vuelta [mineria|hierbas] | guiar | parar | mapa | minimapa]"] = "Usage: /alfa recoleccion [ruta [mineria|hierbas|pesca|tesoros] | subir [mineria|hierbas] | vuelta [mineria|hierbas] | guiar | parar | mapa | minimapa]"

-- 1.4.3: experiencia de usuario (área uxb)
M.EN["Llévame al banco"] = "Take me to the bank"
M.EN["¿Dónde la compro?"] = "Where do I buy it?"

-- 1.4.9: a tu velocidad de verdad (C50) y la espera al terminar la pelea (U26)
M.EN["%s, unos %d min montado"] = "%s, about %d min mounted"
M.EN["Te llevo en cuanto termine la pelea."] = "I'll take you there as soon as the fight is over."

-- 1.5.0: el catálogo propio (Catalogo.lua: los nombres de cada recurso) y lo nuevo sin el motor
M.EN["Filón de cobre"] = "Copper Vein"
M.EN["Filón de estaño"] = "Tin Vein"
M.EN["Filón de incendicita"] = "Incendicite Mineral Vein"
M.EN["Filón de plata"] = "Silver Vein"
M.EN["Depósito de sangrita inferior"] = "Lesser Bloodstone Deposit"
M.EN["Depósito de hierro"] = "Iron Deposit"
M.EN["Filón de indurio"] = "Indurium Mineral Vein"
M.EN["Filón de oro"] = "Gold Vein"
M.EN["Depósito de mitril"] = "Mithril Deposit"
M.EN["Depósito de veraplata"] = "Truesilver Deposit"
M.EN["Depósito de hierro negro"] = "Dark Iron Deposit"
M.EN["Filón pequeño de torio"] = "Small Thorium Vein"
M.EN["Filón de torio de Hakkari"] = "Hakkari Thorium Vein"
M.EN["Filón de torio enriquecido"] = "Rich Thorium Vein"
M.EN["Trozo pequeño de obsidiana"] = "Small Obsidian Chunk"
M.EN["Trozo grande de obsidiana"] = "Large Obsidian Chunk"
M.EN["Flor de paz"] = "Peacebloom"
M.EN["Hojaplata"] = "Silverleaf"
M.EN["Raíz de tierra"] = "Earthroot"
M.EN["Marregal"] = "Mageroyal"
M.EN["Brezospina"] = "Briarthorn"
M.EN["Alga estranguladora"] = "Stranglekelp"
M.EN["Hierba cardenal"] = "Bruiseweed"
M.EN["Acérita salvaje"] = "Wild Steelbloom"
M.EN["Musgo de tumba"] = "Grave Moss"
M.EN["Sangrerregia"] = "Kingsblood"
M.EN["Vidarraíz"] = "Liferoot"
M.EN["Pálida"] = "Fadeleaf"
M.EN["Espina de oro"] = "Goldthorn"
M.EN["Mostacho de Khadgar"] = "Khadgar's Whisker"
M.EN["Invernalia"] = "Wintersbite"
M.EN["Flor de fuego"] = "Firebloom"
M.EN["Loto cárdeno"] = "Purple Lotus"
M.EN["Lágrimas de Arthas"] = "Arthas' Tears"
M.EN["Solea"] = "Sungrass"
M.EN["Carolina"] = "Blindweed"
M.EN["Champiñón fantasma"] = "Ghost Mushroom"
M.EN["Gromsanguina"] = "Gromsblood"
M.EN["Sansam dorado"] = "Golden Sansam"
M.EN["Hojasueño"] = "Dreamfoil"
M.EN["Salviargenta de montaña"] = "Mountain Silversage"
M.EN["Flor de plaga"] = "Plaguebloom"
M.EN["Setelo"] = "Icecap"
M.EN["Loto negro"] = "Black Lotus"
M.EN["Cofre maltrecho"] = "Battered Chest"
M.EN["Cofre macizo"] = "Solid Chest"
M.EN["Cofre maltrecho grande"] = "Large Battered Chest"
M.EN["Cofre macizo grande"] = "Large Solid Chest"
M.EN["Cofre grande reforzado con mitril"] = "Large Mithril Bound Chest"
M.EN["Caja fuerte de la Alianza"] = "Alliance Strongbox"
M.EN["Baúl maltrecho"] = "Battered Footlocker"
M.EN["Baúl empapado"] = "Waterlogged Footlocker"
M.EN["Baúl abollado"] = "Dented Footlocker"
M.EN["Baúl mohoso"] = "Mossy Footlocker"
M.EN["Baúl Escarlata"] = "Scarlet Footlocker"
M.EN["Almeja gigante"] = "Giant Clam"
M.EN["Montón de tierra de Un'Goro"] = "Un'Goro Dirt Pile"
M.EN["Desechos flotantes"] = "Floating Debris"
M.EN["Banco de pez salvia"] = "Sagefish School"
M.EN["Restos flotantes"] = "Floating Wreckage"
M.EN["Banco de boquerón aceitoso"] = "Oily Blackmouth School"
M.EN["Ahí no los has visto aún: salen de los datos de Alfa."] = "You haven't seen them there yet: they come from Alfa's data."
M.EN["sin ver aún"] = "not seen yet"
M.EN["No sé dónde queda un banco desde aquí: pregúntale a un guardia de la ciudad."] = "I don't know where a bank is from here: ask a city guard."
M.EN["Banco"] = "Bank"
M.EN["Instructor de %s"] = "%s trainer"
-- 1.5.2 (Subir Desuello, Desuello.lua)
M.EN["Desuello"] = "Skinning"
M.EN["Subir Desuello"] = "Level Skinning"
M.EN["Sube tu Desuello"] = "Level your Skinning"
M.EN["Desuello %d"] = "Skinning %d"
M.EN["La zona con más criaturas que todavía te dan puntos, de tu facción y tu nivel. La flecha te lleva a donde hay más juntas."] = "The zone with the most creatures that still give you points, for your faction and level. The arrow takes you to where most of them are together."
M.EN["Alfa busca la zona con más criaturas que todavía te dan puntos, de tu facción y tu nivel, y la flecha te lleva a donde hay más juntas."] = "Alfa finds the zone with the most creatures that still give you points, for your faction and level, and the arrow takes you to where most of them are together."
M.EN["Tu personaje no tiene Desuello. Te lo enseña un instructor de profesión; necesitas también un cuchillo de desollar."] = "Your character doesn't have Skinning. A profession trainer teaches it; you also need a skinning knife."
M.EN["Los datos de Alfa no están listos. Intenta de nuevo en un momento, fuera de combate."] = "Alfa's data isn't ready. Try again in a moment, out of combat."
M.EN["No encontré una zona de tu facción con criaturas que te den puntos."] = "I couldn't find a zone for your faction with creatures that give you points."
M.EN["Con Desuello %d te dan puntos las criaturas de nivel %d."] = "With Skinning %d, level %d creatures give you points."
M.EN["Con Desuello %d te dan puntos las criaturas de nivel %d a %d."] = "With Skinning %d, creatures of level %d to %d give you points."
M.EN["Aquí: %s."] = "Here: %s."
M.EN["La flecha va donde hay %d juntas."] = "The arrow goes where %d of them are together."
M.EN["Bestias para desollar en %s"] = "Creatures to skin in %s"
-- 1.5.3 (la vuelta de caza y el aviso al cambiar de color, Desuello.lua)
M.EN["Una vuelta por %d cotos: al desollar %d en uno, la flecha te lleva al siguiente. Clic en la flecha para saltar uno."] = "A hunting loop through %d spots: after you skin %d at one, the arrow takes you to the next. Click the arrow to skip one."
M.EN["Coto %d de %d: bestias para desollar en %s"] = "Spot %d of %d: creatures to skin in %s"
M.EN["Buena caza aquí. Vamos al siguiente coto (%d de %d)."] = "Good hunting here. On to the next spot (%d of %d)."
M.EN["Aquí ya no queda mucho. Vamos al siguiente coto (%d de %d)."] = "Not much left here. On to the next spot (%d of %d)."
M.EN["Voy al siguiente coto (%d de %d)."] = "On to the next spot (%d of %d)."
M.EN["Paraste la vuelta de caza."] = "You stopped the hunting loop."
M.EN["La flecha ya no sigue tu vuelta de caza."] = "The arrow is no longer following your hunting loop."
M.EN["Parar la vuelta"] = "Stop the loop"
M.EN["nivel %d"] = "level %d"
M.EN["En %s ya casi nada te da puntos. Ahora te conviene %s (criaturas de %s)."] = "Almost nothing in %s gives you points anymore. %s suits you better now (creatures of %s)."
M.EN["Ya te dan puntos criaturas nuevas. Ahora te conviene %s (criaturas de %s)."] = "New creatures give you points now. %s suits you better (creatures of %s)."
-- 1.5.4 (desollables de verdad y la vuelta en el mapa, Desuello.lua)
M.EN["Algunas de aquí nadie las ha desollado todavía: si una no se deja, sigue con las demás."] = "Nobody has skinned some of these yet: if one can't be skinned, move on to the others."
M.EN["Unas %d criatura juntas."] = "About %d creature together."
M.EN["Unas %d criaturas juntas."] = "About %d creatures together."
M.EN["La flecha va aquí ahora."] = "The arrow is heading here now."
M.EN["Clic: la flecha va a este coto."] = "Click: send the arrow to this spot."
-- 1.5.5 (qué hay en la zona aunque el juego no sepa los nombres, Desuello.lua)
M.EN["Aquí hay bestias de nivel %d."] = "Beasts of level %d here."
M.EN["Aquí hay bestias de nivel %d a %d."] = "Beasts of level %d to %d here."
M.EN["Aquí hay criaturas de nivel %d."] = "Creatures of level %d here."
M.EN["Aquí hay criaturas de nivel %d a %d."] = "Creatures of level %d to %d here."
-- 1.5.5 (nunca una vuelta por «0 lugares», Llevar.lua)
M.EN["Aún no conozco lugares de %s donde se pueda armar una vuelta. Cuando los veas, Alfa los recuerda."] = "I don't know any spots for %s to make a loop yet. Once you see some, Alfa will remember them."
M.EN["En %s aún no conozco lugares de esto: te llevo a %s, que sí tiene."] = "I don't know any spots for this in %s yet: I'm taking you to %s, which has some."

-- 1.5.7 (memoria): quién te enseña Desuello (P8, Recoleccion.lua y Desuello.lua)
M.EN["Instructores"] = "Trainers"
M.EN["Instructor de Desuello"] = "Skinning trainer"
-- 1.7.2 (38): el botón de cada página vacía
M.EN["Ver mis oficios"] = "See my professions"
-- 1.8.3 (oro): oro, el 40 y tus oficios
M.EN["+%d min: %s"] = "+%d min: %s"
M.EN["Sumar"] = "Add"
-- 1.8.7 (comercio: juntar)
M.EN["Lo que da vale unos %s cada uno."] = "What it gives is worth about %s each."
-- 1.9.8 (10): Deteccion.lua
M.EN["Lo que sacas de una veta o una hierba entra a tu historial"] = "What you get from a vein or an herb goes into your history"
M.EN["Mina una veta o junta una hierba."] = "Mine a vein or gather an herb."
