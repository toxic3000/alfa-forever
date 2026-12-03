-- Prueba de la 1.4.9 (paquete E): C70, la escena del tiempo que dice la
-- flecha («≈ 2 min a pie», «≈ 1 min montado», «45 s» al acercarte), y C50,
-- una sola velocidad de verdad (N.Viaje.Velocidad, aprendida por estado).
--   1. Parado a pie: el estimado a tu paso (la velocidad de carrera del juego).
--   2. Montado: una vez visto tu paso montado (la épica: 14 yd/s), el estimado
--      parado y montado es el tuyo, no el de una montura de fábrica (11,2).
--   3. IsMounted en secreto (combate, mazmorra): nada truena; sale «a pie».
--   4. GetUnitSpeed en secreto: la velocidad aprendida para tu estado.
--   5. Caminando hacia el destino: el tiempo sale de cuánto te acercas.
--   6. Un salto (la piedra, un portal: de golpe 600 yd más cerca): la velocidad
--      de cierre empieza de cero (C49) y no sale un tiempo absurdo.
--   7. Nadando y en forma de viaje: cada estado guarda su velocidad.
PRUEBA_AREA("1.4.9 tiempo de la flecha")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local V = N and N.Viaje
local P = V and V._p
local Cl, C, Nav = AlfaBase.Cliente, A.Compat, A.Nav
local Arrow = Nav and Nav.arrow

local POS = { c = 1, wx = 300, wy = -4700 }
local juego = { ahora = 0, correr = 7, montado = false, nada = false, forma = nil }
local guarda = {}
local function poner(t, k, v) guarda[#guarda + 1] = { t, k, rawget(t, k) } rawset(t, k, v) end
poner(Cl, "PosicionJugador", function() return POS.c, POS.wx, POS.wy end)
poner(C, "GetPlayerWorldPosition", function() return POS.c, POS.wx, POS.wy end)
poner(_G, "GetPlayerFacing", function() return 0 end)
poner(_G, "GetUnitSpeed", function() return juego.ahora, juego.correr, 7, 4.72 end)
poner(_G, "IsMounted", function() return juego.montado end)
poner(_G, "IsSwimming", function() return juego.nada end)
poner(_G, "GetShapeshiftFormID", function() return juego.forma end)
-- 1.5.0 (puente): sin el motor, el último tramo va por la red a pie de Alfa;
-- aquí se mide el tiempo en línea recta (el jugador camina derecho al destino).
poner(V, "Camino", function() return nil, "prueba" end)
-- 1.5.8 (integración): el seguidor ya no pregunta a V.Camino sino a V.PedirCamino, y mientras busca dice
-- «· buscando el camino…» junto al tiempo (y lo cuenta con la caminata del plan, no con la recta × 1,25).
-- Lo que esta prueba mide es el tiempo en línea recta: «Caminar por caminos de verdad» apagado
-- (nav.navRouting), la flecha derecho a cada parada, sin aviso, como en la 1.4.9.
local B = AlfaBase
local rutear0 = B.Ajuste("nav.navRouting")
B.PonerAjuste("nav.navRouting", false)


-- puente 1.5.0: sin Polestar, los marcos de N.Cliente (del juego; en el banco, tools/banco/marcos.lua).
local ERA = type(A) == "table" and rawget(A, "MapFrames") and A.MapFrames.era or AlfaBase.Cliente.MARCOS_ERA
local function aMapa(c, wx, wy)
  local mejor, area
  for mapa, b in pairs(ERA) do
    if b.c == c then
      local y = (wx - b.top) / (b.bottom - b.top) * 100
      local x = (wy - b.left) / (b.right - b.left) * 100
      if x >= 0 and x <= 100 and y >= 0 and y <= 100 then
        local a = math.abs((b.bottom - b.top) * (b.right - b.left))
        if not area or a < area then mejor, area = { mapa, x, y }, a end
      end
    end
  end
  if mejor then return mejor[1], mejor[2], mejor[3] end
end

local function muestras(n, seg)
  for _ = 1, n or 1 do
    NOW = NOW + (seg or 0.3)
    if Arrow.frame:IsShown() then FIRE(Arrow.frame, "OnUpdate", seg or 0.3) else Arrow:Refresh() end
  end
end
local function eta() return Arrow.etaText:IsShown() and Arrow.etaText:GetText() or nil end
local function dur(s) return N.Duracion(s, s >= 120) end

local DESTINO = { 1, -600, -4250 } -- en Durotar, a ~1000 yd (solo caminar)
local function aDestino()
  local mapa, x, y = aMapa(DESTINO[1], DESTINO[2], DESTINO[3])
  local t = V.Destino(mapa, x, y, "Prueba del tiempo", "e")
  Arrow:OnTarget(t)
  return t
end
local function distancia()
  local dx, dy = DESTINO[2] - POS.wx, DESTINO[3] - POS.wy
  return math.sqrt(dx * dx + dy * dy)
end
-- El estimado de pie o montado: floor(dist / paso + 0.5), como en Arrow.lua.
-- (1.5.5, NAV11: aquí la flecha va en línea recta, sin un camino medido: × 1,25, lo que de
-- veras se camina, como la ficha del mapa, el rastreador y la flecha con tramos)
local function esperado(paso, montado)
  local secs = math.floor(distancia() * (V.RODEO or 1.25) / paso + 0.5)
  return (montado and "≈ %s montado" or "≈ %s a pie"):format(dur(secs))
end

PASO("C50: N.Viaje.Velocidad existe y sabe tu estado", function()
  REVISA(V and V.Velocidad and V.VelocidadAhora and V.EstadoMovimiento, "falta N.Viaje.Velocidad (una sola velocidad de verdad)")
  if not (V and V.Velocidad) then return end
  REVISA(V.EstadoMovimiento() == "pie", "parado a pie no dice «pie»: " .. tostring(V.EstadoMovimiento()))
  REVISA(V.Velocidad() == 7, "a pie no es 7 yd/s: " .. tostring(V.Velocidad()))
  REVISA(Arrow.Velocidad() == 7, "la velocidad de la tarjeta no es la de N.Viaje")
end)

PASO("1. Parado a pie: el estimado a tu paso", function()
  aDestino()
  muestras(3)
  REVISA(Arrow.GetMode() == "travel", "la flecha no está en camino: " .. tostring(Arrow.GetMode()))
  REVISA(eta() == esperado(7, false), "parado a pie: «" .. tostring(eta()) .. "», se esperaba «" .. esperado(7, false) .. "»")
end)

PASO("2. Montado: tu montura (la épica que se vio), no la de fábrica", function()
  if not V.Velocidad then return end
  juego.montado, juego.correr, juego.ahora = true, 14, 14
  P.AnotarVelocidad()
  REVISA(V.Velocidad("montado") == 14, "no aprendió tu paso montado: " .. tostring(V.Velocidad("montado")))
  juego.ahora = 0
  -- (parado y montado, con la velocidad del juego en secreto: lo aprendido)
  SECRETOS_PRENDER({ "GetUnitSpeed" })
  muestras(3)
  SECRETOS_APAGAR()
  REVISA(eta() == esperado(14, true), "parado y montado: «" .. tostring(eta()) .. "», se esperaba «" .. esperado(14, true) .. "» (con 14 yd/s)")
  juego.montado, juego.correr = false, 7
end)

PASO("3. IsMounted en secreto: nada truena y sale «a pie»", function()
  juego.montado = true
  SECRETOS_PRENDER({ "IsMounted" })
  local antes = #ERRORS
  muestras(3)
  SECRETOS_APAGAR()
  juego.montado = false
  REVISA(#ERRORS == antes, "con IsMounted en secreto hubo errores")
  REVISA(eta() == esperado(7, false), "con IsMounted en secreto: «" .. tostring(eta()) .. "»")
end)

PASO("4. GetUnitSpeed en secreto: la velocidad aprendida para tu estado", function()
  if not V.Velocidad then return end
  SECRETOS_PRENDER({ "GetUnitSpeed" })
  local v = V.Velocidad()
  local ahora = V.VelocidadAhora()
  local se = V.Moviendote()
  SECRETOS_APAGAR()
  REVISA(v == 7 and ahora == 7, "en secreto a pie no dio lo aprendido (7): " .. tostring(v) .. " " .. tostring(ahora))
  REVISA(se == nil, "en secreto, «¿te mueves?» debía ser «no sé» (nil)")
end)

PASO("5. Caminando: el tiempo sale de cuánto te acercas", function()
  juego.ahora = 7
  for _ = 1, 12 do
    local d = distancia()
    POS.wx = POS.wx + (DESTINO[2] - POS.wx) / d * 7 * 0.3
    POS.wy = POS.wy + (DESTINO[3] - POS.wy) / d * 7 * 0.3
    muestras(1, 0.3)
  end
  local vel = Arrow.VelocidadCierre()
  REVISA(vel > 5 and vel < 9, "la velocidad de cierre no es tu paso: " .. tostring(vel))
  local t = eta()
  REVISA(t and not t:find("≈", 1, true), "caminando, el tiempo no salió de la velocidad de cierre: " .. tostring(t))
  juego.ahora = 0
end)

PASO("6. Un salto: de golpe 600 yd más cerca, la velocidad de cierre empieza de cero", function()
  local d = distancia()
  POS.wx = POS.wx + (DESTINO[2] - POS.wx) / d * 600
  POS.wy = POS.wy + (DESTINO[3] - POS.wy) / d * 600
  muestras(1, 0.3)
  local vel = Arrow.VelocidadCierre()
  REVISA(vel == 0, "tras el salto la velocidad de cierre no volvió a cero: " .. tostring(vel))
  local t = eta()
  REVISA(t == esperado(7, false), "tras el salto el tiempo no es el estimado a tu paso: «" .. tostring(t) .. "»")
end)

PASO("7. Nadando y en forma de viaje: cada estado su velocidad", function()
  if not V.Velocidad then return end
  juego.nada, juego.correr = true, 4.72
  P.AnotarVelocidad()
  REVISA(V.EstadoMovimiento() == "nadando" and V.Velocidad("nadando") == 4.72, "nadando no guardó su velocidad")
  juego.nada, juego.forma, juego.correr = false, 3, 9.8
  P.AnotarVelocidad()
  REVISA(V.EstadoMovimiento() == "forma" and V.Velocidad("forma") == 9.8, "en forma de viaje no guardó su velocidad")
  juego.forma, juego.correr = nil, 7
  REVISA(V.Velocidad("montado") == 14 and V.Velocidad("pie") == 7, "un estado pisó lo de otro")
end)

V.Soltar()
for i = #guarda, 1, -1 do local g = guarda[i] rawset(g[1], g[2], g[3]) end
B.PonerAjuste("nav.navRouting", rutear0 ~= false)
PRUEBA_FIN("149_eta")
