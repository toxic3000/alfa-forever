-- banco: BANCO_FIEL=1
-- Prueba de aceptación de la 1.5.8 (equipo 7, banco): caminatas largas, a caballo y con el cuadro ocupado.
--
-- Lo que pasaba en la 1.5.7: una búsqueda larga se tiraba si te alejabas 66 yd de donde empezó;
-- a caballo y a 30 cuadros por segundo, Thelsamar -> Menethil no tenía camino en 40 s (5 búsquedas,
-- 2 halladas y tiradas) y Theramore -> Gadgetzan tardaba 26,7 s (la 1.4.6: 6,1 s). Con el resto de
-- Alfa usando 6 ms del cuadro, a pie, 22,8 s. Mientras, la flecha derecho por las montañas.
--
-- Aquí el jugador sigue la flecha cuadro a cuadro, a 30 cuadros por segundo, con el reloj fiel
-- (docs/notas-1.5.8/analisis-anterior.md y analisis-envivo.md traen las cifras de la 1.4.6):
--   a) Thelsamar -> Menethil a caballo (11,2 yd/s): camino a los 12 s o antes, ninguna búsqueda
--      tirada, a lo más 2 búsquedas
--   b) Theramore -> Dirge Hojágil a caballo: camino a los 7 s o antes (la 1.4.6: 6,1 s), nada tirado
--   c) Theramore -> Dirge a pie, con el resto de Alfa gastando 6 ms de cada cuadro: 9 s o antes
-- En los tres: nunca la red de los bots, y la línea del mapa y el minimapa = lo que sigue la flecha.
-- Mide tiempos: va en SOLAS de tools/prueba.py.
PRUEBA_AREA("1.5.8 montado")
local format = string.format

-- (un enano de la Alianza que no conoce ningún vuelo: estas caminatas no tienen vuelo que
-- las gane, como las midieron los análisis; con los vuelos de Toxic, Thelsamar -> Menethil es volar)
JUGADOR({ bando = "Alianza", raza = "Enano", clase = "WARRIOR", nivel = 40, vuelos = {} })
local THELSAMAR = { c = 0, wx = -5377.91, wy = -2973.91 }   -- la posada de Thelsamar (Loch Modan)
local MENETHIL = { c = 0, wx = -3827.93, wy = -831.90, nombre = "Posada de Menethil" }
local THERAMORE = { c = 1, wx = -3825.4, wy = -4516.6 }     -- el maestro de vuelo de Theramore
local DIRGE = { c = 1, wx = -7167.6, wy = -3848.15, nombre = "Dirge Hojágil" }

local cam = CAMINANTE({ c = THELSAMAR.c, wx = THELSAMAR.wx, wy = THELSAMAR.wy, fps = 30, vel = VEL_MONTADO })
ENTRAR_FIEL({ asentado = true })

local function revisar(nombre, m, tope, maxBusq)
  REVISA(m.primerCamino and m.primerCamino <= tope, format("%s: la flecha tardó %s en tener su camino (tope %d s)", nombre,
    m.primerCamino and format("%.1f s", m.primerCamino) or "más de lo que duró la prueba", tope))
  REVISA(m.busquedas.dejadas == 0, format("%s: %d búsquedas se tiraron sin terminar", nombre, m.busquedas.dejadas))
  if maxBusq then
    REVISA(m.busquedas.empezadas <= maxBusq, format("%s: %d búsquedas (tope %d)", nombre, m.busquedas.empezadas, maxBusq))
  end
  REVISA((m.porFuente.red or 0) == 0, format("%s: la flecha siguió la red de los bots %.1f s", nombre, m.porFuente.red or 0))
  local nl = m.linea.igual + m.linea.recta + m.linea.otra + m.linea.nada
  REVISA(m.linea.otra + m.linea.nada <= 0.02 * nl, format("%s: la línea del mapa no es lo que sigue la flecha en %d de %d muestras",
    nombre, m.linea.otra + m.linea.nada, nl))
  local nm = m.mini.igual + m.mini.recta + m.mini.otra + m.mini.nada
  REVISA(m.mini.otra + m.mini.nada <= 0.02 * nm, format("%s: el minimapa no dibuja lo que sigue la flecha en %d de %d muestras",
    nombre, m.mini.otra + m.mini.nada, nm))
end

PASO("a) Thelsamar -> Menethil a caballo, 30 cuadros/s", function()
  cam:Destino(MENETHIL)
  cam:Andar(40, "flecha")
  revisar("Thelsamar -> Menethil a caballo", cam:Informe("Thelsamar -> Menethil a caballo"), 12, 2)
end)

PASO("b) Theramore -> Dirge Hojágil a caballo, 30 cuadros/s", function()
  OLVIDAR_CAMINOS()
  cam:Poner(THERAMORE.c, THERAMORE.wx, THERAMORE.wy, true)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  cam.vel = VEL_MONTADO
  RUN_TIMERS(5)
  cam:Destino(DIRGE)
  cam:Andar(40, "flecha")
  revisar("Theramore -> Dirge a caballo", cam:Informe("Theramore -> Dirge a caballo"), 7, 2)
end)

PASO("c) Theramore -> Dirge Hojágil a pie, el resto de Alfa gasta 6 ms de cada cuadro", function()
  OLVIDAR_CAMINOS()
  cam:Poner(THERAMORE.c, THERAMORE.wx, THERAMORE.wy, true)
  cam.vel, cam.otrosMs = VEL_PIE, 6
  RUN_TIMERS(125) -- (lo hallado en b no vale: pasaron más de 2 minutos)
  cam:Destino(DIRGE)
  cam:Andar(40, "flecha")
  cam.otrosMs = 0
  revisar("Theramore -> Dirge a pie con el cuadro ocupado", cam:Informe("Theramore -> Dirge a pie, 6 ms ocupados"), 9, 2)
end)

PASO("el ratón sigue siendo del jugador", function() RATON_LIMPIO("al final") end)
PRUEBA_FIN("1.5.8 montado")
