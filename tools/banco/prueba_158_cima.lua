-- banco: BANCO_FIEL=1
-- Prueba de aceptación de la 1.5.8 (equipo 7, banco): caminatas largas sin «lejos».
--
-- Lo que pasaba en la 1.5.7 (docs/notas-1.5.8/analisis-caminos.md, C1; analisis-envivo.md): la búsqueda
-- plana con tope de 120 000 nodos no alcanzaba las caminatas largas. Encrucijada -> Cima del Trueno
-- (205 879 nodos) y Cima del Trueno -> Mojache (167 310) daban «lejos» tras 15-21 s a 30 cuadros/s y la
-- flecha seguía la red de los bots (o un «corredor» por ella), con rodeos de 2 a 8 veces.
--
-- Aquí, un tauren de la Horda a 30 cuadros por segundo, quieto 25 s (la flecha decide sola):
--   * la flecha tiene su camino de los Senderos (forma o fino) a los 12 s o antes (la 1.4.6, en
--     caminatas de 3,5-6 km: 5,6 s a 60 cuadros/s; 11 a 30)
--   * nunca la red de los bots ni «lejos»
--   * el camino mide 1,15 veces el óptimo del mapa a pie o menos (1.5.8: antes «2 veces la recta», un tope
--     imposible: el mejor camino a pie de Cima del Trueno a Mojache ya mide 2,38 veces la recta; ver abajo)
--   * la línea del mapa y el minimapa son lo que sigue la flecha
-- Mide tiempos: va en SOLAS de tools/prueba.py.
PRUEBA_AREA("1.5.8 Cima del Trueno")
local format = string.format

-- (sin vuelos conocidos: Encrucijada -> Cima del Trueno es caminar, como lo midieron los análisis)
JUGADOR({ bando = "Horda", raza = "Tauren", clase = "WARRIOR", nivel = 30, vuelos = {} })
local ENCRUCIJADA = { c = 1, wx = -441.8, wy = -2596.1 }
local CIMA = { c = 1, wx = -1197.2, wy = 29.7, nombre = "Cima del Trueno" }
local MOJACHE = { c = 1, wx = -4419.9, wy = 199.3, nombre = "Campamento Mojache" }
-- 1.5.8: el óptimo del mapa a pie sin tope, medido fuera del juego con el A* fino de Python sobre los paquetes de
-- src/ (`SP.fino_astar`, el mismo de `python -I tools/senderos_revisar.py 1 --comparar --python`; integración 02/12):
-- Encrucijada -> Cima del Trueno 4 339 yd (1,59 × la recta de 2 732) y Cima del Trueno -> Mojache 7 676 yd (2,38 × la
-- recta de 3 227: el tope de antes, 2 × la recta, ningún buscador lo cumplía). El camino de la flecha se alisa (va
-- derecho entre celdas), así que suele medir un poco MENOS que ese óptimo de centro a centro; 1,15 × deja el margen
-- de un paquete reempacado sin dejar pasar un rodeo (la red de los bots o un corredor daban de 2 a 8 veces).
local OPTIMO = { ["Encrucijada -> Cima del Trueno"] = 4339, ["Cima del Trueno -> Mojache"] = 7676 }

local cam = CAMINANTE({ c = ENCRUCIJADA.c, wx = ENCRUCIJADA.wx, wy = ENCRUCIJADA.wy, fps = 30, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = true })

local function caso(nombre, desde, meta)
  OLVIDAR_CAMINOS()
  RUN_TIMERS(125)
  cam:Poner(desde.c, desde.wx, desde.wy, true)
  cam:Destino(meta)
  local recta = RECTA(desde, meta)
  local lejos = 0
  cam:Andar(25, "quieto", { muestra = function()
    local v = AlfaNucleo.Viaje
    local m = v.SenderosMedidas and v.SenderosMedidas()
    local u = m and m.ultima
    if type(u) == "table" and u.motivo == "lejos" then lejos = lejos + 1 end
  end })
  local m = cam:Informe(nombre)
  local fc = FLECHA_CAMINO()
  REVISA(m.primerCamino and m.primerCamino <= 12, format("%s: la flecha tardó %s en tener su camino (tope 12 s)", nombre,
    m.primerCamino and format("%.1f s", m.primerCamino) or "más de 25 s"))
  REVISA((m.porFuente.red or 0) == 0, format("%s: la flecha siguió la red de los bots %.1f s", nombre, m.porFuente.red or 0))
  REVISA(lejos == 0, format("%s: el buscador dijo «lejos» (%d muestras)", nombre, lejos))
  REVISA(fc and fc.fuente ~= "red" and fc.fuente ~= "recta", format("%s: a los 25 s la flecha no sigue un camino de los Senderos (%s)",
    nombre, tostring(fc and fc.fuente)))
  local optimo = OPTIMO[nombre]
  REVISA(m.maxFlecha <= 1.15 * optimo, format("%s: la flecha siguió un camino de %.0f yd (%.2f veces el óptimo del mapa a pie, %.0f yd; %.1f veces la recta de %.0f yd)",
    nombre, m.maxFlecha, m.maxFlecha / optimo, optimo, m.maxFlecha / recta, recta))
  local nl = m.linea.igual + m.linea.recta + m.linea.otra + m.linea.nada
  REVISA(m.linea.otra + m.linea.nada <= 0.02 * nl, format("%s: la línea del mapa no es lo que sigue la flecha en %d de %d muestras",
    nombre, m.linea.otra + m.linea.nada, nl))
  local nm = m.mini.igual + m.mini.recta + m.mini.otra + m.mini.nada
  REVISA(m.mini.otra + m.mini.nada <= 0.02 * nm, format("%s: el minimapa no dibuja lo que sigue la flecha en %d de %d muestras",
    nombre, m.mini.otra + m.mini.nada, nm))
end

PASO("Encrucijada -> Cima del Trueno", function() caso("Encrucijada -> Cima del Trueno", ENCRUCIJADA, CIMA) end)
PASO("Cima del Trueno -> Campamento Mojache", function() caso("Cima del Trueno -> Mojache", CIMA, MOJACHE) end)

PASO("el ratón sigue siendo del jugador", function() RATON_LIMPIO("al final") end)
PRUEBA_FIN("1.5.8 Cima del Trueno")
