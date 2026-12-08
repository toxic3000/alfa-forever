-- banco: BANCO_FIEL=1
-- Prueba de aceptación de la 1.5.8 (equipo 7, banco): salirse del camino y caminar junto a él.
--
-- Lo que pasaba en la 1.5.7 (docs/notas-1.5.8/analisis-envivo.md, analisis-caminos.md): caminando
-- 30-40 yd junto al camino, la flecha apuntaba hacia atrás el 40-60 % del tiempo y la distancia
-- subía aunque te acercaras (la 1.4.6: nunca); al salirte 45 yd apuntaba al punto viejo más cercano
-- (a veces detrás) y tardaba 6,5 s en notarlo y 9,8 s en tener otro camino; si te salías cerca de
-- donde empezó la búsqueda, el «camino nuevo» te regresaba a donde empezaste.
--
-- Aquí, a 60 cuadros por segundo con el reloj fiel, en campo abierto (Los Baldíos y Elwynn):
--   a) junto al camino a 15, 30 y 40 yd: nunca a 90° o más del sentido del camino, p90 <= 65°
--      (la 1.4.6: 38-62°) y la distancia de la flecha no sube más de 10 yd mientras te acercas
--   b) te sales 30, 50 y 80 yd de lado y vuelves a seguir la flecha: corrige en 2,5 s o antes (lo
--      que falta por el camino empieza a bajar a paso de caminata), nunca hacia atrás (120° o
--      más) y lo que falta por el camino nunca sube más de 10 yd
--   c) te sales a los 2 s de empezar (cerca de donde se buscó): la flecha no te regresa al inicio
--      (1.5.8: de lado respecto a la meta; lo que falta, por el mapa a pie desde donde vas: ver el paso)
--   a2) (1.5.9) lo de a) a 30 yd con el reloj del buscador contado a seis ritmos: sin azar (ver el paso)
-- En todos (1.5.9), la línea del mapa y el minimapa = lo que sigue la flecha (98 %).
-- Mide tiempos: va en SOLAS de tools/prueba.py.
PRUEBA_AREA("1.5.8 desvío")
local format, floor, max, pi = string.format, math.floor, math.max, math.pi

JUGADOR({ bando = "Horda", raza = "Tauren", clase = "WARRIOR", nivel = 20, vuelos = {} })
local ENCRUCIJADA = { c = 1, wx = -441.8, wy = -2596.1 }
local TRINQUETE = { c = 1, wx = -956.0, wy = -3754.0, nombre = "Trinquete" }
local VILLADORADA = { c = 0, wx = -9465.6, wy = 16.8 }
local ABADIA = { c = 0, wx = -8902, wy = -113, nombre = "Abadía de Villanorte" }

local cam = CAMINANTE({ c = ENCRUCIJADA.c, wx = ENCRUCIJADA.wx, wy = ENCRUCIJADA.wy, fps = 60, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = true })

local RUTA_BALDIOS = CAMINO_BUENO(ENCRUCIJADA, TRINQUETE)
local RUTA_ELWYNN = CAMINO_BUENO(VILLADORADA, ABADIA)
print(format("PRUEBA: camino bueno Encrucijada -> Trinquete %.0f yd, Villadorada -> Abadía %.0f yd",
  LARGO(RUTA_BALDIOS), LARGO(RUTA_ELWYNN)))

local function empezar(desde, meta)
  OLVIDAR_CAMINOS()
  RUN_TIMERS(125) -- (lo hallado antes no vale)
  cam:Poner(desde.c, desde.wx, desde.wy, true)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  cam:Destino(meta)
end

-- 1.5.9 (banco): la línea del mapa y lo que dibuja el minimapa son lo que sigue la flecha (98 % de las muestras, como
-- las demás pruebas de la 1.5.8). El minimapa dibuja de ti RECTO al punto que sigue la flecha (su vista recta en campo
-- abierto, hasta 150 yd adelante): el comparador del banco ya lo entiende (CAMINO_DIBUJADO, comun.lua); en la 1.5.8
-- este paso no lo revisaba y lo contaba como «otra» (27 de 90 muestras a 30 yd).
local function lineas(m, nombre)
  local nl = m.linea.igual + m.linea.recta + m.linea.otra + m.linea.nada
  REVISA(m.linea.otra + m.linea.nada <= 0.02 * nl, format("%s: la línea del mapa no es lo que sigue la flecha en %d de %d muestras",
    nombre, m.linea.otra + m.linea.nada, nl))
  local nm = m.mini.igual + m.mini.recta + m.mini.otra + m.mini.nada
  REVISA(m.mini.otra + m.mini.nada <= 0.02 * nm, format("%s: el minimapa no dibuja lo que sigue la flecha en %d de %d muestras",
    nombre, m.mini.otra + m.mini.nada, nm))
end

-- Junto al camino a `lado` yd, 45 s. -> lo medido
local function junto(nombre, lado)
  empezar(ENCRUCIJADA, TRINQUETE)
  cam:Andar(2, "quieto")
  cam:Medir()
  cam:Andar(45, "ruta", { ruta = RUTA_BALDIOS, lado = lado, acercando = true })
  local m = cam:Informe(nombre)
  REVISA(#m.erroresRuta > 100, format("%s: casi no hubo muestras de la flecha (%d)", nombre, #m.erroresRuta))
  -- (1.5.9b: hasta medio segundo: a 40 yd el caminante atraviesa la orilla de la Encrucijada, y la flecha, que ya no
  -- corta por en medio de lo que no se cruza, le señala un momento la esquina que se saltó)
  REVISA(m.atrasRuta <= 5, format("%s: la flecha apuntó a 90° o más (hacia atrás) del camino en %d de %d muestras",
    nombre, m.atrasRuta, #m.erroresRuta))
  local p90 = PERCENTIL(m.erroresRuta, 0.9)
  REVISA(p90 <= 65, format("%s: el p90 del ángulo de la flecha contra el camino es %.0f° (tope 65°; la 1.4.6: 38-62°)", nombre, p90))
  REVISA(m.sube <= 10, format("%s: acercándote, la distancia de la flecha subió %.0f yd", nombre, m.sube))
  lineas(m, nombre)
  return m
end

PASO("a) caminando junto al camino (Encrucijada -> Trinquete)", function()
  REVISA(RUTA_BALDIOS, "no hay camino bueno de Encrucijada a Trinquete")
  if not RUTA_BALDIOS then return end
  for _, lado in ipairs({ 15, 30, 40 }) do junto(format("a %d yd del camino", lado), lado) end
end)

-- 1.5.9 (banco): a) falló 1 vez en ~12 vueltas (3 de 450 muestras a 90° o más, a 30 yd) y no se podía repetir. Causa
-- (docs/notas-1.5.9/banco.md): a 30 yd la flecha pide otro camino desde ti a los ~1,8 s, y el cuadro en que llega
-- (1,9-2,6 s, según lo rápido que busque la PC) decide dónde mira el seguidor su vista recta; si una mirada cae en
-- (-450, -2642), dentro de la curva y sin vista a lo lejos, solo ve un punto a 23 yd (de vuelta a la
-- esquina) y lo sostiene 12 yd: la flecha llega a 92° de la ruta (111° de su propio camino). Es del seguidor, no del
-- caminante ni del reloj. Aquí, sin azar: el mismo caso a 30 yd con el reloj del buscador CONTADO (RELOJ_CONTADO) a
-- varios ritmos, así el camino rehecho llega en cuadros distintos a propósito; con el seguidor de la 1.5.8, dos o
-- tres de ellos (0,001 y 0,002 ms por mirada) dan la flecha hacia atrás SIEMPRE (no «a veces»). Mismas revisiones que a).
PASO("a2) junto al camino, con el camino rehecho llegando en cuadros distintos (reloj contado, sin azar)", function()
  if not RUTA_BALDIOS then return end
  -- (seis ritmos: dos o tres de ellos llevan la mirada al lugar ciego; si el buscador cambia,
  -- el cuadro de llegada de cada ritmo cambia: analisis159_desvio.lua con D_CONTADO dice cuáles caen ahí)
  for _, ms in ipairs({ 0.001, 0.002, 0.005, 0.01, 0.02, 0.05 }) do
    local volver = RELOJ_CONTADO(ms)
    local ok, err = pcall(function()
      local nombre = format("a 30 yd, reloj contado %.3f ms", ms)
      junto(nombre, 30)
    end)
    volver()
    if not ok then error(err, 0) end
  end
end)

-- Te sales `yd` de lado a los `en` s y vuelves a seguir la flecha 20 s.
-- op.haciaMeta (1.5.8, integración): «de lado» respecto a la recta a la meta, no a la flecha. op.honesto: lo que
-- falta se mide por el mapa a pie desde donde vas (el mejor camino de los Senderos desde cada punto, pedido al final,
-- cada 0,5 s), no por la proyección sobre la ruta de referencia. Ver el paso c).
local function desvio(nombre, ruta, desde, meta, en, yd, op)
  op = op or {}
  empezar(desde, meta)
  cam:Andar(en, "flecha")
  local rumbo = cam:RumboFlecha() or 0
  if op.haciaMeta then rumbo = math.atan2(meta.wy - cam.y, meta.wx - cam.x) end
  cam:Andar(yd / VEL_PIE, "rumbo", { rumbo = rumbo + pi / 2 })
  local _, lado = CONTRA_RUTA(ruta, cam.x, cam.y, 0)
  cam:Medir()
  local faltas, atras, alInicio, vistos = {}, 0, 0, {}
  local L = LARGO(ruta)
  cam:Andar(20, "flecha", { muestra = function(c, est, _, r)
    local g, _, falta = CONTRA_RUTA(ruta, c.x, c.y, r)
    if falta then faltas[#faltas + 1] = { t = c.t, falta = falta } end
    vistos[#vistos + 1] = { t = c.t, x = c.x, y = c.y, r = r, est = est }
    if est == "travel" and g and g >= 120 then atras = atras + 1 end
    -- (¿a donde empezó el camino, que ya quedó atrás?)
    local ix, iy = ruta[1] - c.x, ruta[2] - c.y
    if est == "travel" and r and falta and L - falta > 5 and ix * ix + iy * iy > 15 * 15
      and DIF_ANGULO(r, math.atan2(iy, ix)) <= 20 then
      alInicio = alInicio + 1
    end
  end })
  local m = cam:Informe(nombre)
  lineas(m, nombre)
  if op.honesto then
    -- (lo que falta de verdad: el mejor camino del mapa a pie desde donde ibas, cada 0,5 s; y la flecha contra
    -- su sentido: hacia atrás de ese camino, 120° o más, también cuenta)
    faltas = {}
    local sinCamino = 0
    for i, p in ipairs(vistos) do
      if i % 5 == 1 then
        local pts = CAMINO_BUENO({ c = meta.c, wx = p.x, wy = p.y }, meta)
        if pts and #pts >= 4 then
          local falta = math.sqrt((pts[1] - p.x) ^ 2 + (pts[2] - p.y) ^ 2) + LARGO(pts)
          faltas[#faltas + 1] = { t = p.t, falta = falta }
          local g = p.est == "travel" and p.r and CONTRA_RUTA(pts, p.x, p.y, p.r)
          if g and g >= 120 then atras = atras + 1 end
        else
          sinCamino = sinCamino + 1
        end
      end
    end
    REVISA(sinCamino == 0, format("%s: el mapa a pie no tuvo camino desde %d de los puntos por donde ibas", nombre, sinCamino))
    if faltas[1] then
      print(format("PRUEBA: %s: por el mapa a pie faltaban %.0f yd al volver a seguir la flecha y %.0f yd a los %.1f s", nombre,
        faltas[1].falta, faltas[#faltas].falta, faltas[#faltas].t))
    end
  end
  -- corrige: lo que falta por el camino baja a paso de caminata (>= 3,5 yd en 1 s)
  local corrige
  for i = 1, #faltas do
    for j = i + 1, #faltas do
      if faltas[j].t - faltas[i].t >= 1 - 1e-6 then
        if faltas[i].falta - faltas[j].falta >= 3.5 then corrige = faltas[i].t end
        break
      end
    end
    if corrige then break end
  end
  -- lo más que subió lo que falta por el camino (contra lo menos visto hasta ahí)
  local minimo, retro = math.huge, 0
  for _, f in ipairs(faltas) do
    if f.falta < minimo then minimo = f.falta end
    retro = max(retro, f.falta - minimo)
  end
  print(format("PRUEBA: %s: te saliste %.0f yd; corrige a los %s; hacia atrás %d muestras; al inicio viejo %d; lo que falta subió hasta %.0f yd",
    nombre, lado or -1, corrige and format("%.1f s", corrige) or "NUNCA", atras, alInicio, retro))
  REVISA(alInicio == 0, format("%s: la flecha te mandó a donde empezó el camino (ya atrás) en %d muestras", nombre, alInicio))
  REVISA(corrige and corrige <= (op.tope or 2.5), format("%s: la flecha tardó %s en llevarte de vuelta hacia adelante (tope %.1f s)", nombre,
    corrige and format("%.1f s", corrige) or "más de 20 s", op.tope or 2.5))
  REVISA(atras == 0, format("%s: la flecha apuntó hacia atrás (120° o más) en %d muestras", nombre, atras))
  REVISA(retro <= 10, format("%s: siguiendo la flecha, lo que falta por el camino subió %.0f yd (te regresó)", nombre, retro))
  return m
end

PASO("b) te sales 30, 50 y 80 yd del camino y vuelves (Los Baldíos)", function()
  if not RUTA_BALDIOS then return end
  for _, yd in ipairs({ 30, 50, 80 }) do
    -- (1.5.9b: la flecha ya no corta por en medio de lo que no se cruza, y a 80 yd el camino bueno sale 30 yd de lado
    -- antes de doblar: ahí, 3,5 s)
    desvio(format("desvío de %d yd", yd), RUTA_BALDIOS, ENCRUCIJADA, TRINQUETE, 12, yd, { tope = yd == 80 and 3.5 or nil })
  end
end)

PASO("c) te sales a los 2 s de empezar, cerca de donde se buscó (Villadorada -> Abadía)", function()
  REVISA(RUTA_ELWYNN, "no hay camino bueno de Villadorada a la Abadía")
  if not RUTA_ELWYNN then return end
  -- 1.5.8 (integración): de lado respecto a la meta y lo que falta por el mapa a pie. A los 2 s la flecha
  -- apunta al gancho que da el camino junto a la posada de Villadorada (va 30 yd al oeste antes de subir al
  -- noreste), y salirse 56 yd a su izquierda era quedar 55 yd al SUR de donde empieza el camino, detrás de él:
  -- de ahí volver hacia la posada ES el camino bueno (767 yd; por el inicio viejo, 782) y la prueba, que medía
  -- contra la ruta de referencia desde la posada, veía «hacia atrás» y «al inicio viejo» lo que era lo mejor,
  -- sin poder distinguir el error de la 1.5.7 (`desde()`: de ti al inicio viejo y todo el camino de antes).
  -- Ahora sales de lado de verdad (a la izquierda de la recta a la Abadía: 56 yd al oeste-noroeste, con el
  -- inicio detrás) y «corrige»/«te regresó» se miden con lo que falta por el mejor camino del mapa a pie desde
  -- donde vas (el gancho de la ruta de referencia dejaba «lo que falta» quieto 4 s aunque avanzaras). Se
  -- conservan las demás revisiones contra la ruta de referencia (hacia atrás, al inicio viejo).
  desvio("desvío al empezar", RUTA_ELWYNN, VILLADORADA, ABADIA, 2, 56, { haciaMeta = true, honesto = true })
end)

PASO("el ratón sigue siendo del jugador", function() RATON_LIMPIO("al final") end)
PRUEBA_FIN("1.5.8 desvío")
