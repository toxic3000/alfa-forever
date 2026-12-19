-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.6 (flecha, 2): la velocidad que Alfa aprende de ti, sin que un momento la pise, y una sola cuenta del tiempo.
--
-- Lo que pasaba: lo aprendido para cada estado (a pie, montado) era la última lectura del juego. Un sprint, un aspecto
-- del guepardo, un frenazo o una poción de velocidad (unos segundos) cambiaban lo aprendido, y con él «cuánto tardarías
-- montado» de la tarjeta de viaje y el tiempo de cada plan. Además, el viaje en plena pelea (soloCaminar) contaba con un 7 yd/s
-- de fábrica en vez de V.Segundos.
--   * lo primero que se ve de cada estado se aprende al momento
--   * un valor distinto de unos segundos (buff, frenazo) no cambia lo aprendido ni el tiempo de un plan
--   * uno que dura 30 s seguidos sí (una montura nueva, un talento)
--   * V.Velocidad() del estado de ahora sigue siendo lo que dice el juego, buff o no
--   * el viaje en pelea cuenta con TU paso (V.Segundos), no con 7 yd/s
-- Falla con la 1.8.5.
PRUEBA_AREA("1.8.6 velocidad")
local format = string.format

JUGADOR_TOXIC()
local INICIO = { c = 0, wx = -9000, wy = -100 }
local META = { c = 0, wx = -9000, wy = 500, nombre = "Lejos" }
local cam = CAMINANTE({ c = INICIO.c, wx = INICIO.wx, wy = INICIO.wy, fps = 30, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local V = N.Viaje
local P = V._p
RELOJ_CONTADO(0.01)

-- (lo que dice el juego; la caminante lo pone según su paso: aquí lo manda la prueba)
local corre, monta = 7, false
GetUnitSpeed = function(u)
  if u == nil or u == "player" then return 0, corre, corre, 4.72 end
  return 0, 7, 7, 4.72
end
IsMounted = function() return monta end
IsSwimming = function() return false end

local function lecturas(n, v)
  corre = v
  for _ = 1, n do P.AnotarVelocidad() end
end
local function aprendida(estado) local g = P.Personaje().velocidad return g and g[estado] end

PASO("lo primero de cada estado se aprende al momento", function()
  local g = P.Personaje()
  g.velocidad = nil
  lecturas(1, 7)
  REVISA(aprendida("pie") == 7, "no aprendió los 7 yd/s a pie: " .. tostring(aprendida("pie")))
  monta = true
  lecturas(1, 11.2)
  REVISA(aprendida("montado") == 11.2, "no aprendió los 11,2 yd/s montado: " .. tostring(aprendida("montado")))
  monta = false
end)

PASO("un buff de unos segundos no cambia lo aprendido", function()
  lecturas(5, 9.1)
  print(format("MIDE [velocidad] a pie con un buff de 5 s: aprendida %s, el juego dice %s (V.Velocidad %s)", tostring(aprendida("pie")), 9.1, tostring(V.Velocidad())))
  REVISA(aprendida("pie") == 7, "un buff de 5 s cambió lo aprendido a pie: " .. tostring(aprendida("pie")))
  REVISA(V.Velocidad() == 9.1, "V.Velocidad() de ahora no dice lo que dice el juego: " .. tostring(V.Velocidad()))
  -- lo que tardarías a pie con TU paso (la tarjeta de viaje, un plan): 700 yd a 7 yd/s, no a 9,1
  local s = V.Segundos(700, { estado = "pie" })
  REVISA(s and math.abs(s - 100) < 0.01, format("700 yd a pie con tu paso deben tardar 100 s y dicen %s", tostring(s)))
  -- montado, un frenazo de 3 s
  monta = true
  lecturas(3, 5.6)
  REVISA(aprendida("montado") == 11.2, "un frenazo de 3 s montado cambió lo aprendido: " .. tostring(aprendida("montado")))
  monta = false
  corre = 7
  P.AnotarVelocidad()
  -- (volver a lo de siempre reinicia la cuenta: 29 seguidas, luego 1 igual a lo de siempre, no suman 30)
  lecturas(29, 9.1)
  lecturas(1, 7)
  lecturas(1, 9.1)
  REVISA(aprendida("pie") == 7, "29 + 1 + 1 no son 30 seguidas: no debía cambiar")
end)

PASO("lo que dura 30 s seguidos sí se aprende", function()
  lecturas(29, 8.4)
  REVISA(aprendida("pie") == 7, "con 29 lecturas ya cambió (debe esperar 30): " .. tostring(aprendida("pie")))
  lecturas(1, 8.4)
  print(format("MIDE [velocidad] a pie, 30 s seguidos a 8,4: aprendida %s", tostring(aprendida("pie"))))
  REVISA(aprendida("pie") == 8.4, "30 lecturas seguidas de 8,4 no cambiaron lo aprendido: " .. tostring(aprendida("pie")))
  -- una montura épica nueva
  monta = true
  lecturas(30, 14)
  REVISA(aprendida("montado") == 14 and P.Personaje().velocidad.epica == true, "30 lecturas a 14 no aprendieron la montura épica")
  monta = false
end)

PASO("el viaje en plena pelea cuenta con tu paso", function()
  P.Personaje().velocidad = { pie = 10 }
  corre = 10
  cam.vel = 10
  OLVIDAR_CAMINOS()
  cam:Poner(INICIO.c, INICIO.wx, INICIO.wy, true)
  cam:Andar(1, "quieto")
  local pelea = true
  CON(_G, { UnitAffectingCombat = function() return pelea end, InCombatLockdown = function() return pelea end }, function()
    cam:Destino(META)
    cam:Andar(2, "quieto")
    local legs = V.Tramos()
    local l = legs and legs[1]
    print(format("MIDE [velocidad] en pelea: %s, %s s para %s yd (a 10 yd/s con el rodeo 1,25: %d s; con 7 yd/s: %d s)",
      tostring(l and l.kind), tostring(l and l.segundos), tostring(l and l.recta), math.floor(600 * 1.25 / 10 + 0.5), math.floor(600 * 1.25 / 7 + 0.5)))
    REVISA(l and l.kind == "walk", "en pelea el viaje no es una caminata: " .. tostring(l and l.kind))
    if l and l.recta then
      local esperado = math.floor(l.recta * 1.25 / 10 + 0.5)
      REVISA(math.abs((l.segundos or 0) - esperado) <= 1, format("en pelea cuenta %s s; con TU paso (10 yd/s) son %d s (con 7 yd/s de fábrica serían %d)",
        tostring(l.segundos), esperado, math.floor(l.recta * 1.25 / 7 + 0.5)))
    end
  end)
end)

PASO("el ratón sigue siendo del jugador", function() RATON_LIMPIO("al final") end)
PRUEBA_FIN("1.8.6 velocidad")
