-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.2 (23): el tranvía de Forjaz, con lo que dice el juego.
--
--   1. el horario: de cada andén sale uno cada 71,7 s y el viaje son 59 s (TransportAnimation del juego instalado); antes
--      Alfa decía 120 s entre trenes, y 2 min 22 s de puerta a puerta que son unos 2 min
--   2. la flecha llega a la puerta de Ventormenta (z 92) y no al techo de la estación (z 122), también viniendo de fuera
--   3. al salir del tranvía sabe que estás en ese piso
--   4. si la flecha decía «vuela» y te subes al tranvía, el viaje pasa a ser el tranvía desde el andén, y
--      `rutas.tranvia` de /alfa confirmar se marca sola al salir
--   5. si lo tuyo queda de este lado, en el túnel no te manda al otro
PRUEBA_AREA("1.7.2 tranvia")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local V = N.Viaje
local Cl = N.Cliente
local P = V._p
local S = P.S
local format, abs = string.format, math.abs

UnitFactionGroup = function() return "Alliance", "Alianza" end
UnitLevel = function() return 34 end
local yo = { c = 0, wx = -4850, wy = -1200 }
local velocidad = 0
Cl.PosicionJugador = function() return yo.c, yo.wx, yo.wy end
Cl.EnInstancia = function() return false end
Cl.Orientacion = function() return 0 end
GetUnitSpeed = function() return velocidad, 7 end
NOW = NOW + 40

local function a(c, wx, wy) yo.c, yo.wx, yo.wy = c, wx, wy end
local function pasan(seg, mover)
  for _ = 1, seg * 2 do
    NOW = NOW + 0.5
    if mover then mover(0.5) end
    V.Muestra()
  end
end
local function tramo() local l, i = V.Tramos() return l and l[i] end
local function limpio()
  P.OlvidarDestino()
  S.legs, S.para, S.camino, S.llego, S.sucio, S.ci = nil, nil, nil, nil, false, 1
  S.abordo, S.salioEn, S.caminoEn, S.sondaTunel = false, nil, nil, nil
  velocidad = 0
  P.Olvidar()
end
local function estado(id) for _, p in ipairs(N.PuntosPorProbar()) do if p.id == id then return p.estado end end end

V.Cargar()
local red = P.Red()
local tranvia
for _, t in ipairs(red.transportes) do if t.tipo == "tranvia" then tranvia = t end end

PASO("1. El horario del juego", function()
  REVISA(tranvia, "no hay tranvía en la red de viaje")
  REVISA(abs(tranvia.periodo - 71.7) < 1, "de un andén sale uno cada 71,7 s y Alfa cree que cada " .. tostring(tranvia.periodo))
  REVISA(tranvia.viaje >= 80 and tranvia.viaje <= 95, "de la puerta a la otra, sin la espera, son unos 88 s: " .. tostring(tranvia.viaje))
end)

PASO("2. La puerta de Ventormenta, no su techo", function()
  P.sincrono = true
  limpio()
  a(0, -9460, 60) -- Villadorada
  V.Destino(1455, 60, 60, "Forjaz", { mundo = { c = 0, wx = -4900, wy = -1200 } })
  pasan(1)
  local l = V.Tramos()
  local puerta
  for i, t in ipairs(l or {}) do if t.kind == "tram" then puerta = l[i - 1] and l[i - 1].to end end
  REVISA(puerta and puerta.z, "la caminata a la puerta no lleva su altura")
  local pts = V.Sendero(0, yo.wx, yo.wy, puerta.wx, puerta.wy, nil, nil, puerta.z)
  local _, _, _, z = V.SenderoMeta()
  REVISA(pts and z and abs(z - 96.6) <= 8, "la flecha llega a z " .. tostring(z) .. " y la puerta está a 97")
  a(0, -5585, -500) -- Kharanos
  pts = V.Sendero(0, yo.wx, yo.wy, tranvia.b.wx, tranvia.b.wy, nil, nil, tranvia.b.z)
  _, _, _, z = V.SenderoMeta()
  REVISA(pts and z and abs(z - 508.2) <= 8, "en Forjaz llega a z " .. tostring(z) .. " y la puerta está a 508")
end)

PASO("3. Al salir en Ventormenta, en el piso de la estación", function()
  limpio()
  a(0, -4838, -1328)
  V.Destino(1453, 60, 60, "Ventormenta", { mundo = { c = 0, wx = -8832, wy = 622 } })
  pasan(2)
  REVISA(tramo() and tramo().kind == "tram", "desde la puerta de Forjaz el viaje no lleva el tranvía")
  a(369, 69.2, 10.4)
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  pasan(20)
  pasan(60, function(dt) yo.wy = math.min(2490, yo.wy + 42 * dt) end)
  a(0, -8354.2, 524.1) -- (donde deja la salida: areatrigger 2171)
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  pasan(3)
  local R, C, k = V.MiPiso()
  local z = R and P.Senderos.AlturaDe(0, R, C, k)
  REVISA(z and abs(z - 91.8) <= 8, "al salir del tranvía la flecha te cree a z " .. tostring(z) .. " y estás a 92")
  REVISA(tramo() and tramo().kind == "walk", "al salir no sigue la caminata al destino")
end)

-- Conoces el vuelo de Forjaz a Ventormenta y sales de junto al maestro de vuelo.
local function queDigaVuela()
  limpio()
  AlfaCharDB.alfaViaje = AlfaCharDB.alfaViaje or {}
  AlfaCharDB.alfaViaje.conocidos = { [2] = true, [6] = true }
  P.Olvidar()
  a(0, -4821, -1155)
  V.Destino(1453, 60, 60, "Ventormenta", { mundo = { c = 0, wx = -8840, wy = 480 } })
  pasan(2)
end

PASO("4. La flecha decía «vuela» y te subiste al tranvía", function()
  N.Probado("rutas.tranvia", nil)
  queDigaVuela()
  local vuela
  for _, t in ipairs(V.Tramos() or {}) do vuela = vuela or t.kind == "fly" end
  REVISA(vuela, "junto al maestro de vuelo el plan ya no vuela: el caso no prueba nada")
  a(369, 69.2, 10.4)
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  velocidad = 7
  pasan(6, function(dt) yo.wx = math.max(12, yo.wx - 7 * dt) end)
  velocidad = 0
  local t = tramo()
  REVISA(t and t.kind == "tram", "en el andén la flecha se quedó sin viaje: " .. tostring(t and t.kind))
  pasan(30)
  REVISA(estado("rutas.tranvia") == nil, "esperando en el andén ya se marcó")
  pasan(20, function(dt) yo.wy = yo.wy + 42 * dt end)
  REVISA(estado("rutas.tranvia") == "si", "el tranvía salió y no se marcó sola: " .. tostring(estado("rutas.tranvia")))
  pasan(40, function(dt) yo.wy = math.min(2490, yo.wy + 42 * dt) end)
  a(0, -8354.2, 524.1)
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  pasan(3)
  t = tramo()
  REVISA(t and t.kind == "walk" and abs(t.to.wx + 8840) < 1, "al salir no te recoge: " .. tostring(t and t.kind))
end)

PASO("5. Lo tuyo queda de este lado: el túnel no te manda al otro", function()
  limpio()
  a(0, -4821, -1155)
  V.Destino(1455, 60, 60, "Forjaz", { mundo = { c = 0, wx = -4900, wy = -960 } })
  pasan(2)
  a(369, 69.2, 10.4)
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  pasan(6)
  local t = tramo()
  REVISA(not (t and t.kind == "tram"), "el banco está en Forjaz y te manda a Ventormenta")
end)

PRUEBA_FIN("1.7.2 tranvia")
