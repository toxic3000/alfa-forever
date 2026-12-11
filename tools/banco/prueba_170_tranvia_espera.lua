-- Prueba de la 1.7.0: esperar el tranvía (o el barco) no es ir en él.
--
-- Lo que le pasó a Toxic (11/12): en Forjaz, esperando el tranvía a Ventormenta en el andén, salió
-- «Ya casi llegamos: Ventormenta». El andén es otro mapa del juego (369, que no cuenta como instancia):
-- al cruzar la puerta, Alfa se creía lejos del muelle, o sea «ya zarpó», y al minuto anunciaba la llegada.
--   1. parado en el andén cinco minutos: ni a bordo ni un aviso de llegada
--   2. el tranvía sale de verdad: a bordo, lo que falta baja y el aviso sale una vez, cerca del final
--   3. de Ventormenta a Forjaz, igual (el andén de allá es el otro extremo del túnel)
--   4. irte caminando de la puerta o de un muelle no es zarpar, y la flecha te vuelve a llevar
--   5. un barco que sí se mueve contigo parado, sí
--   6. la piedra de hogar usada en el muelle no es ir en el barco
--   7. cruzar la puerta no se aprende como la salida del tranvía (y lo mal aprendido no se usa)
PRUEBA_AREA("1.7.0 tranvia")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local V = N.Viaje
local Cl = N.Cliente
local VP = V._p
local S = VP.S
local X = V.Horarios()
local Av = NS_OF("Alfa").NavAlerts or (NS_OF("Alfa").ns and NS_OF("Alfa").ns.NavAlerts)
local format, abs = string.format, math.abs

UnitFactionGroup = function() return "Alliance", "Alianza" end
UnitLevel = function() return 34 end
local FORJAZ, VENTORMENTA = { c = 0, wx = -4840.3, wy = -1330.5 }, { c = 0, wx = -8346.5, wy = 514 }
local yo = { c = 0, wx = -4840.3, wy = -1300 }
local velocidad = 0
Cl.PosicionJugador = function() return yo.c, yo.wx, yo.wy end
Cl.EnInstancia = function() return false end -- (Map.db2: el 369 tiene InstanceType 0)
Cl.Orientacion = function() return 0 end
GetUnitSpeed = function() return velocidad, 7 end
NOW = NOW + 40

local function a(c, wx, wy) yo.c, yo.wx, yo.wy = c, wx, wy end
-- Pasan los segundos con la flecha a la vista; `mover(dt)` te mueve.
local function pasan(seg, mover, cada)
  local i = 0
  while i < seg do
    NOW = NOW + 0.5
    i = i + 0.5
    if mover then mover(0.5) end
    V.Muestra()
    if cada then cada(i) end
  end
end
local function tramo() local l, i = V.Tramos() return l and l[i] end
local function limpio()
  VP.OlvidarDestino()
  S.legs, S.para, S.camino, S.llego, S.sucio, S.ci = nil, nil, nil, nil, false, 1
  S.abordo, S.salioEn, S.caminoEn = false, nil, nil
  velocidad = 0
  VP.Olvidar()
end
local function aBordo() return X.Riding(X.Now()) end

PASO("1. En el andén de Forjaz, esperando: ni a bordo ni bienvenida", function()
  limpio()
  a(0, FORJAZ.wx + 5, FORJAZ.wy + 5)
  V.Destino(1453, 60, 60, "Ventormenta", { mundo = { c = 0, wx = -8860, wy = 600 } })
  pasan(2)
  local t = tramo()
  REVISA(t and t.kind == "tram", "desde la puerta de Forjaz el viaje no lleva el tranvía: " .. tostring(t and t.kind))
  a(369, 69.2, 10.4) -- la puerta
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  velocidad = 7
  pasan(6, function(dt) yo.wx = math.max(12, yo.wx - 7 * dt) end) -- caminas al borde del andén
  velocidad = 0
  local mal
  pasan(300, nil, function(s) if not mal and aBordo() then mal = s end end)
  REVISA(not mal, "esperando en el andén, a los " .. tostring(mal) .. " s Alfa te da por subido al tranvía")
  t = tramo()
  REVISA(t and t.kind == "tram", "tras cinco minutos en el andén la flecha soltó el tranvía: " .. tostring(t and t.kind))
  -- Algo nuevo que sabe Alfa, o soltar el control: desde el túnel no hay ruta que planear, el viaje se queda.
  VP.version = VP.version + 1
  pasan(2)
  FIRE_EVENT("PLAYER_CONTROL_GAINED")
  pasan(4)
  t = tramo()
  REVISA(t and t.kind == "tram", "en el andén, planear otra vez soltó el tranvía: " .. tostring(t and t.kind))
end)

PASO("2. El tranvía sale: a bordo y lo que falta baja hasta llegar", function()
  local antes, subio, aviso
  pasan(70, function(dt) yo.wy = math.min(2490, yo.wy + 2480 / 70 * dt) end, function(s)
    local r = aBordo()
    if r then
      subio = subio or s
      REVISA(r.kind == "tram", "a bordo de otra cosa: " .. tostring(r.kind))
      REVISA(not antes or r.arriveIn <= antes + 0.01, "lo que falta del tranvía sube en vez de bajar")
      antes = r.arriveIn
      if r.arriveIn <= 20 then aviso = aviso or s end
    end
  end)
  REVISA(subio and subio <= 10, "con el tranvía en marcha no vas a bordo: " .. tostring(subio))
  REVISA(aviso and aviso >= 40 and aviso <= 62, "los 20 s antes de bajar no caen al final del viaje: " .. tostring(aviso))
  REVISA(antes and antes <= 5, "al llegar todavía falta viaje: " .. tostring(antes))
  a(0, VENTORMENTA.wx, VENTORMENTA.wy)
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  pasan(3)
  local t = tramo()
  REVISA(not aBordo() and not (t and t.kind == "tram"), "ya en Ventormenta la flecha sigue en el tranvía")
end)

PASO("3. De Ventormenta a Forjaz, igual", function()
  limpio()
  a(0, VENTORMENTA.wx, VENTORMENTA.wy)
  V.Destino(1455, 60, 60, "Forjaz", { mundo = { c = 0, wx = -4900, wy = -1200 } })
  pasan(2)
  local t = tramo()
  REVISA(t and t.kind == "tram", "desde Ventormenta el viaje no lleva el tranvía: " .. tostring(t and t.kind))
  a(369, 67.8, 2491)
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  pasan(120)
  REVISA(not aBordo(), "esperando en el andén de Ventormenta vas a bordo")
  pasan(35, function(dt) yo.wy = yo.wy - 2480 / 70 * dt end)
  local r = aBordo()
  REVISA(r and r.arriveIn > 30 and r.arriveIn < 50, "a medio túnel no falta medio viaje: " .. tostring(r and r.arriveIn))
  -- Te regresas: otra vez en el andén de salida.
  yo.wy = 2480
  pasan(2)
  REVISA(not aBordo(), "de vuelta en el andén sigues a bordo")
end)

PASO("4. Irte caminando de la puerta no es zarpar", function()
  limpio()
  a(0, FORJAZ.wx + 5, FORJAZ.wy + 5)
  V.Destino(1453, 60, 60, "Ventormenta", { mundo = { c = 0, wx = -8860, wy = 600 } })
  pasan(2)
  REVISA(S.abordo, "en la puerta no se dio por llegado al muelle")
  velocidad = 7
  local mal
  pasan(60, function(dt) yo.wx = yo.wx + 7 * dt end, function() mal = mal or aBordo() end)
  velocidad = 0
  REVISA(not mal, "te fuiste caminando por Forjaz y Alfa te da por subido al tranvía")
end)

local function barco(mundo2)
  limpio()
  a(0, -3426.8, -1224.9)
  local t = V.Destino(1413, 50, 50, "Kalimdor", { mundo = { c = 1, wx = -2380, wy = -2383 } })
  S.legs = {
    { kind = "boat", from = { c = 0, wx = yo.wx + 10, wy = yo.wy }, to = mundo2 or { c = 1, wx = -3900, wy = -4600 }, seconds = 200,
      viaje = 150, espera = 50, rest = 100, transport = { id = 1 }, side = "a", label = "Toma el barco" },
    { kind = "walk", from = { c = 1, wx = -3900, wy = -4600 }, to = { c = 1, wx = -2380, wy = -2383 }, seconds = 100, rest = 0 },
  }
  S.ci, S.para, S.pver, S.sucio, S.planEn, S.desde = 1, t, VP.version, false, VP.Ahora(), VP.Ahora()
  pasan(2)
  REVISA(S.abordo, "en el muelle no se dio por llegado al barco")
end

PASO("4b. Montado, del muelle a una tienda lejos: tampoco", function()
  barco()
  velocidad = 14
  local mal
  pasan(20, function(dt) yo.wx = yo.wx + 14 * dt end, function() mal = mal or aBordo() end)
  REVISA(not mal, "te fuiste a caballo del muelle y Alfa te da por subido al barco")
  REVISA(not (S.abordo and S.ci == 1), "a 280 yd del muelle, a caballo, la flecha sigue esperando el barco")
end)

PASO("5. El barco se mueve contigo parado (o caminando en cubierta): a bordo", function()
  barco()
  pasan(20, function(dt) yo.wx = yo.wx + 20 * dt end)
  REVISA(aBordo(), "el barco zarpó contigo parado y no vas a bordo")
  barco()
  velocidad = 2.5
  pasan(20, function(dt) yo.wx = yo.wx + 20 * dt end)
  REVISA(aBordo(), "el barco zarpó contigo caminando en cubierta y no vas a bordo")
  -- Sin que el juego diga tu velocidad (en pelea llega secreta): por lo rápido que va.
  barco()
  velocidad = nil
  pasan(20, function(dt) yo.wx = yo.wx + 28 * dt end)
  REVISA(aBordo(), "sin leer tu velocidad, el barco ya lejos no cuenta")
  velocidad = 0
end)

PASO("6. La piedra de hogar en el muelle no es ir en el barco", function()
  barco()
  a(0, -8860, 600)
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  local mal
  pasan(10, nil, function() mal = mal or aBordo() end)
  REVISA(not mal, "usaste la piedra en el muelle y Alfa te da por subido al barco")
  -- El barco que sí cruza el mar: pantalla de carga, ya en el otro continente y lejos del muelle.
  barco()
  pasan(10, function(dt) yo.wx = yo.wx + 20 * dt end)
  a(1, -3000, -5200)
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  pasan(3)
  REVISA(aBordo(), "tras la pantalla de carga del barco ya no vas a bordo")
end)

PASO("7. Cruzar la puerta no se aprende como la salida del tranvía", function()
  limpio()
  local red = VP.Red()
  local tren
  for _, t in ipairs(red.transportes) do if t.tipo == "tranvia" then tren = t end end
  REVISA(tren, "no está el tranvía en la red")
  if not tren then return end
  local lado = abs(tren.a.wx - FORJAZ.wx) < 100 and "a" or "b"
  local otroLado = lado == "a" and "b" or "a"
  local va = V.Aprendido().barcos[tren.id]
  REVISA(not va, "el tranvía ya venía aprendido")
  local function quieto(seg) for _ = 1, seg / 2 do NOW = NOW + 2 VP.Muestra() end end
  a(0, FORJAZ.wx, FORJAZ.wy) quieto(10)
  a(369, 12, 10) quieto(60)
  a(0, VENTORMENTA.wx, VENTORMENTA.wy) quieto(10)
  va = V.Aprendido().barcos[tren.id]
  REVISA(not (va and (va.a or va.b)), "la puerta se aprendió como la salida del tranvía")
  -- Lo que se aprendió mal antes (o llega de un lobo con otra versión): no se usa.
  V.Anotar("barco", { id = tren.id, lado = lado, salida = VP.Servidor(), viaje = 400 }, true)
  local _, viaje, medido = X.NextDeparture("tram", tren.id, X.Now(), lado)
  REVISA(not medido and viaje < 120, format("se usa un horario del tranvía medido en la puerta (viaje %s, medido %s)", tostring(viaje), tostring(medido)))
  REVISA(X.NextArrival("tram", tren.id, X.Now(), otroLado) == nil, "«El tranvía ya viene» sale sin saberlo")
end)

PRUEBA_FIN()
