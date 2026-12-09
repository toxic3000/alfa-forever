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
