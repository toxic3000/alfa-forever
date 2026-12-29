-- Alfa - Textos de la 1.5.6 «calidad» (equipo 8). toxic3000 / La Jauría. GPL-3.0.
-- Mismo formato que Textos.lua: la clave es el texto en español y aquí va su inglés.
-- Los usan UI/Options.lua (el pie y el Discord), Alfa_Nucleo/Errores.lua (la caja
-- negra) y Alfa_Nucleo/Medidas.lua (/alfa rendimiento), con AlfaBase.T.
-- Se carga después de Textos.lua (Alfa.toc): se agrega a M.EN.
local _, M = ...
M.EN = M.EN or {}
local EN = M.EN

-- N9: «Recargar» pregunta antes (UI/Options.lua)
EN["¿Recargar la interfaz?"] = "Reload the interface?"
EN["El juego vuelve a cargar tus addons y verás la pantalla de carga unos segundos. Tus ajustes y tu avance se quedan como están."] = "The game reloads your addons and you'll see the loading screen for a few seconds. Your settings and progress stay as they are."

-- C2: la caja negra de /alfa errores (Alfa_Nucleo/Errores.lua)
EN["%d falla en silencio"] = "%d silent failure"
EN["%d fallas en silencio"] = "%d silent failures"
EN["%d bloqueo del juego"] = "%d action blocked by the game"
EN["%d bloqueos del juego"] = "%d actions blocked by the game"
EN["Las fallas en silencio son cosas que Alfa intentó y no salieron (no te avisó para no interrumpirte); los bloqueos, lo que el juego no le dejó hacer. Las dos le sirven a Toxic para arreglarlo."] = "Silent failures are things Alfa tried that didn't work out (it didn't tell you so it wouldn't interrupt you); blocks are what the game didn't let it do. Both help Toxic fix it."

-- R10: las medidas de cada entrada en /alfa rendimiento (Alfa_Nucleo/Medidas.lua)
EN["Tus últimas entradas, medidas por el juego:"] = "Your last logins, as the game measured them:"
EN["%s · Alfa %s: tardó %d ms en cargar y %d ms en arrancar"] = "%s · Alfa %s: took %d ms to load and %d ms to start"
EN["su momento más pesado: %d ms (%s); %d momentos de más de 50 ms"] = "its heaviest moment: %d ms (%s); %d moments over 50 ms"
-- 1.8.1 (navegación, punto 15): la flecha en /alfa rendimiento (Alfa_Nucleo/Medidas.lua)
EN["la flecha halló %d caminos en %.1f s de promedio; el peor, %.1f s: %.1f esperando el mapa a pie, %.1f en pelea y %.1f buscando"] = "the arrow found %d paths in %.1f s on average; the worst, %.1f s: %.1f waiting for the walking map, %.1f in combat and %.1f searching"

-- 1.5.6 (pedido del equipo 7): «Minimapa y coordenadas» es una sección de la pestaña «Pantalla»
-- de Comodidades (UI/Options.lua); el nombre de la pestaña, el mismo que el del módulo.
EN["Pantalla"] = "Screen"

-- 1.5.6 (A2, pedido del equipo 1): el grupo «Objetos» de «Buscar en todo Alfa» (UI/Options.lua)
EN["Objetos"] = "Items"

-- 1.5.7 (memoria): lo que más pesaba de Alfa en cada entrada (Alfa_Nucleo/Medidas.lua, H5)
EN["lo que más pesaba: %s"] = "what weighed the most: %s"
EN["lo que más pesaba: %s; al salir, %.1f MB en total"] = "what weighed the most: %s; on logout, %.1f MB in total"

-- 1.5.9 (memoria): la memoria a lo largo de la sesión y los tirones (Alfa_Nucleo/Medidas.lua)
EN["su memoria en la sesión: %s"] = "its memory over the session: %s"
EN["lo que más creció: %s, de %.1f a %.1f MB"] = "what grew the most: %s, from %.1f to %.1f MB"
EN["su trabajo de fondo más largo: %d ms (%s)"] = "its longest background job: %d ms (%s)"
EN["%d ms (%s) a los %d min"] = "%d ms (%s) at %d min"
EN["sus tirones: %s"] = "its hitches: %s"

-- 1.7.1 (ligera): qué pasaba en el tirón más largo de la última sesión (/alfa rendimiento, Alfa_Nucleo/Medidas.lua)
EN["en el más largo: %s"] = "in the longest one: %s"
EN["el cuadro duró %d ms"] = "the frame took %d ms"
EN["tocaste «%s»"] = "you clicked “%s”"
EN["pantalla de carga"] = "loading screen"
EN["en pelea"] = "in combat"
EN["la memoria subió %.1f MB"] = "memory went up %.1f MB"
EN["se limpiaron %.1f MB de memoria"] = "%.1f MB of memory were cleaned up"
EN["también: %s"] = "also: %s"
EN["el juego no está midiendo los cuadros"] = "the game isn't measuring frames"
EN["llevas %d de 20 min"] = "%d of 20 min so far"
EN["El trabajo de fondo más largo tardó %.1f ms (%s)."] = "The longest background work took %.1f ms (%s)."
EN["Un cuadro de %d ms sin causa, a los %d min."] = "A %d ms frame with no known cause, %d min in."
EN["En %d min, ningún trabajo de fondo pasó de 8 ms."] = "In %d min, no background work went over 8 ms."
EN["El tirón más largo con causa: %d ms (%s)."] = "The longest stutter with a known cause: %d ms (%s)."
EN["Alfa sin tirones mientras juegas"] = "Alfa without stutters while you play"
EN["Juega 20 minutos o más, como siempre: Alfa se mide sola y lo marca aquí."] = "Play for 20 minutes or more, as always: Alfa measures itself and marks it here."

-- 1.7.7 (chat: mejora 8, /alfa rendimiento)
EN["Tus líneas de misiones en grupo: %d al grupo, %d solo en tu chat (nadie más la llevaba) y %d sin saberlo."] = "Your quest lines in a group: %d to the group, %d only in your chat (nobody else had it) and %d unknown."

-- 1.7.8 (18: la sonda de secretos, Alfa_Nucleo/Medidas.lua)
EN["Lo que el juego esconde en las mazmorras"] = "What the game hides in dungeons"
EN["Entra a una mazmorra y juega un rato: Alfa anota qué le llega escondido, sin nombres."] = "Go into a dungeon and play for a while: Alfa notes what reaches it hidden, without names."
EN["%d lugares anotados"] = "%d places noted"

-- 1.7.9 (la memoria al salir, sin la basura: Alfa_Nucleo/Medidas.lua)
EN["al salir había %.1f MB de basura que el juego aún no recogía (no cuenta como crecimiento)"] = "when you logged out there were %.1f MB of garbage the game had not collected yet (it does not count as growth)"

-- 1.7.9 (las 80 mejoras: errores, optimización, seguimiento, mapa, filtrados, interfaz y Lya)
EN["Nv %d · %s"] = "Lv %d · %s"
EN["Nv %d"] = "Lv %d"
EN["Tus misiones"] = "Your quests"
EN["Buscar también en las misiones"] = "Also search quests"
EN["Lo busco en cuanto termine la pelea."] = "I'll search as soon as the fight is over."
EN["En tus bolsas y banco"] = "In your bags and bank"
EN["Clic: te llevo. Mayús+clic: su ficha."] = "Click: I'll take you. Shift+click: its page."
EN["Carga los datos de Alfa una vez y busca también en misiones, PNJ y objetos."] = "Loads Alfa's data once and also searches quests, NPCs and items."
EN["Lo que viste la última vez en tus bolsas y bancos. Clic: abrir Bolsas."] = "What you had the last time you looked in your bags and banks. Click: open Bags."
EN["Lo que llevas en tus bolsas. Clic: abrir Bolsas."] = "What you carry in your bags. Click: open Bags."

-- 2.0.0: el modo ligero solo y de qué está hecha la memoria del Núcleo (Alfa_Nucleo/Cuadros.lua e Inventario.lua)
EN["Modo ligero: entró solo, tu juego va a unos %d cuadros por segundo."] = "Light mode: it turned on by itself, your game runs at about %d frames per second."
EN["Modo ligero: entró solo un rato y ya salió, tu juego se recuperó."] = "Light mode: it turned on by itself for a while and is off again, your game recovered."
EN["Modo ligero: en automático, sin hacer falta (unos %d cuadros por segundo)."] = "Light mode: on automatic, not needed (about %d frames per second)."
EN["el texto de los datos del juego"] = "the text of the game data"
EN["las fichas ya leídas"] = "the pages already read"
EN["los índices para encontrarlas"] = "the indexes to find them"
EN["las ventanas que has abierto y lo demás %.1f MB"] = "the windows you've opened and everything else %.1f MB"
EN["De qué está hecho el Núcleo (estimado): %s."] = "What the Core is made of (estimated): %s."
