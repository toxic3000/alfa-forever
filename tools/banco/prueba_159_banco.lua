-- banco: BANCO_FIEL=1
-- Prueba de la 1.5.9 (equipo 5, banco): que el banco mida lo correcto (docs/notas-1.5.9/banco.md).
--
-- 1. El comparador del minimapa (COMPARAR_MINIMAPA, comun.lua) entiende lo que dibujan las líneas de la flecha:
--    de ti RECTO al punto que sigue (V.CaminoFlecha().sigue: tu proyección o, en campo abierto, su vista recta
--    hasta 150 yd adelante) y de ahí el camino. En la 1.5.8 ese tramo recto contaba como «otra» (27 de 90
--    muestras a 30 yd del camino en prueba_158_desvio a). Con dibujos hechos a mano (LINEA_MINIMAPA de mentira):
--    el dibujo bueno da «igual»; otro camino, la recta a otro lado o el tramo solo (sin el camino) siguen siendo
--    «otra»; si la vista acaba de saltar a otro punto del MISMO camino, el dibujo de hace un momento vale solo si
--    se le pasa ese punto (`recientes`: el minimapa se redibuja cada 1/15 s y al moverte 1 yd).
-- 2. Caminando de verdad junto al camino a 30 yd (Encrucijada -> Trinquete, 45 s): el minimapa = la flecha en el
--    98 % de las muestras, como la línea del mapa.
-- 3. RELOJ_CONTADO: cuenta y se quita. (Que da lo mismo en cada corrida se midió: 8 de 8 procesos iguales. Dos vueltas
--    en la MISMA corrida no: la segunda encuentra cosas ya guardadas; por eso aquí no se comparan.)
-- Falla con el banco de la 1.5.8 (comun.lua de HEAD): 1 y 2 dicen «otra» y 3 no tiene RELOJ_CONTADO.
PRUEBA_AREA("1.5.9 banco")
local format = string.format

JUGADOR({ bando = "Horda", raza = "Tauren", clase = "WARRIOR", nivel = 20, vuelos = {} })
local ENCRUCIJADA = { c = 1, wx = -441.8, wy = -2596.1 }
local TRINQUETE = { c = 1, wx = -956.0, wy = -3754.0, nombre = "Trinquete" }
local cam = CAMINANTE({ c = ENCRUCIJADA.c, wx = ENCRUCIJADA.wx, wy = ENCRUCIJADA.wy, fps = 60, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = true })

PASO("1. el comparador del minimapa entiende el tramo recto de ti al punto que sigue la flecha", function()
  -- Un camino recto hacia el sur (x baja) con un punto cada 25 yd; tú a 40 yd al oeste, a la altura de su 2.º punto.
  local pts = {}
  for k = 1, 17 do pts[#pts + 1] = -25 * (k - 1) pts[#pts + 1] = 0 end
  local yo = { x = -20, y = 40 }
  local RADIO = 300
  local function fc(sigue) return { pts = pts, fuente = "senderos", sigue = sigue, version = 1 } end
  -- (lo que «dibujó» el minimapa: tramos { x1, y1, x2, y2 } del mundo; el de verdad los saca de sus líneas)
  local dibujo
  local real = LINEA_MINIMAPA
  LINEA_MINIMAPA = function() return dibujo, #dibujo, RADIO end
  local function con(d, sigue, recientes)
    dibujo = d
    local e, det = COMPARAR_MINIMAPA(fc(sigue), yo.x, yo.y, nil, nil, recientes)
    return e, det
  end
  local ok, err = pcall(function()
    -- (hasta el borde del minimapa: x = -317 está a 300 yd de ti)
    local FIN = -317
    -- a) la vista recta: de ti al 9.º punto (-200, 0), 184 yd adelante, y de ahí el camino
    local e, det = con({ { yo.x, yo.y, -200, 0 }, { -200, 0, FIN, 0 } }, 9)
    REVISA(e == "igual", "la flecha va por su vista recta y el minimapa dibuja de ti a ese punto y el camino: el banco dijo " .. e .. " (" .. tostring(det) .. ")")
    -- b) sin vista: de ti al punto que sigue a tu proyección (-25, 0) y el camino (lo de siempre: igual con los dos bancos)
    e, det = con({ { yo.x, yo.y, -25, 0 }, { -25, 0, FIN, 0 } }, 2)
    REVISA(e == "igual", "sin vista, de ti al punto que sigue y el camino: el banco dijo " .. e .. " (" .. tostring(det) .. ")")
    -- c) otro camino (uno paralelo que pasa junto a ti: la red de los bots, uno viejo): otra
    e = con({ { -20, 45, FIN, 45 } }, 9)
    REVISA(e == "otra", "el minimapa dibuja OTRO camino (paralelo, junto a ti) y el banco dijo " .. e)
    -- d) la recta a otro lado: otra
    e = con({ { yo.x, yo.y, -20, -260 } }, 9)
    REVISA(e == "otra", "el minimapa dibuja una recta a otro lado y el banco dijo " .. e)
    -- e) el tramo recto solo (de ti al 5.º punto, -100, 0), sin las 150 yd de camino que siguen dentro del minimapa: otra
    e = con({ { yo.x, yo.y, -100, 0 } }, 5)
    REVISA(e == "otra", "el minimapa dibuja solo el tramo recto (sin el camino de después) y el banco dijo " .. e)
    -- f) la vista acaba de saltar del 2.º punto al 9.º y el minimapa aún dibuja el de hace un momento: sin
    -- `recientes` es otra (el banco no lo inventa); con el 2 entre los recientes (MISMO camino), igual
    local viejo = { { yo.x, yo.y, -25, 0 }, { -25, 0, FIN, 0 } }
    e = con(viejo, 9)
    REVISA(e == "otra", "el minimapa dibuja de ti al punto de hace un momento y, sin decírselo, el banco dijo " .. e)
    e, det = con(viejo, 9, { 2 })
    REVISA(e == "igual", "el minimapa dibuja de ti al punto de hace un momento (2) y el banco dijo " .. e .. " (" .. tostring(det) .. ")")
  end)
  LINEA_MINIMAPA = real
  if not ok then error(err, 0) end
end)

local RUTA = CAMINO_BUENO(ENCRUCIJADA, TRINQUETE)
local function junto(seg)
  OLVIDAR_CAMINOS()
  RUN_TIMERS(125)
  cam:Poner(ENCRUCIJADA.c, ENCRUCIJADA.wx, ENCRUCIJADA.wy, true)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  cam:Destino(TRINQUETE)
  cam:Andar(2, "quieto")
  cam:Medir()
  cam:Andar(seg, "ruta", { ruta = RUTA, lado = 30, acercando = true })
end

PASO("2. caminando junto al camino a 30 yd, el minimapa es lo que sigue la flecha", function()
  REVISA(RUTA, "no hay camino bueno de Encrucijada a Trinquete")
  if not RUTA then return end
  junto(45)
  local m = cam:Informe("159 junto al camino a 30 yd")
  local nl = m.linea.igual + m.linea.recta + m.linea.otra + m.linea.nada
  local nm = m.mini.igual + m.mini.recta + m.mini.otra + m.mini.nada
  print(format("PRUEBA: a 30 yd del camino, línea igual %d de %d, minimapa igual %d de %d", m.linea.igual, nl, m.mini.igual, nm))
  REVISA(nl >= 80 and m.linea.otra + m.linea.nada <= 0.02 * nl, format("la línea del mapa no es lo que sigue la flecha en %d de %d muestras",
    m.linea.otra + m.linea.nada, nl))
  REVISA(nm >= 80 and m.mini.otra + m.mini.nada <= 0.02 * nm, format("el minimapa no dibuja lo que sigue la flecha en %d de %d muestras",
    m.mini.otra + m.mini.nada, nm))
end)

PASO("3. RELOJ_CONTADO cuenta las miradas del buscador y devuelve el reloj de antes", function()
  REVISA(type(RELOJ_CONTADO) == "function", "el banco no tiene RELOJ_CONTADO")
  if type(RELOJ_CONTADO) ~= "function" then return end
  local P = AlfaNucleo.Viaje._p
  local antes = P.Reloj
  local volver = RELOJ_CONTADO(0.25)
  local a, b = P.Reloj(), P.Reloj()
  REVISA(math.abs(b - a - 0.25) < 1e-9, "el reloj contado no suma lo suyo en cada mirada: " .. tostring(b - a))
  volver()
  REVISA(P.Reloj == antes, "RELOJ_CONTADO no devolvió el reloj de antes")
end)

PASO("el ratón sigue siendo del jugador", function() RATON_LIMPIO("al final") end)
PRUEBA_FIN("1.5.9 banco")
