-- Análisis 1.5.8 (coordenadas / transportes): la red de viaje no aprende ningún vuelo en el juego.
-- En el WTF de Toxic (02/12 20:57): AlfaDB.alfaViaje.vuelos = {} (y en el .bak del 01/12 también), mientras
-- el cronómetro de Comodidades (VueloReloj) midió 51 vuelos; el de hoy, 37>32 = 307 s, y la red dejó
-- AlfaCharDB.alfaViaje.enVuelo = { a = 37, b = 32, t0 = ... } sin cerrar. motor/Alfa/Viaje/Aprende.lua
-- (alAterrizar) se llama UNA vez en PLAYER_CONTROL_GAINED y se va si Cl.EnVuelo() (UnitOnTaxi) aún dice
-- que vas en el grifo, sin volver a mirar. En el banco UnitOnTaxi cambia cuando la escena dice; en el juego
-- (hipótesis que explica el WTF) todavía es true en ese evento.
-- Solo mide e imprime (no es prueba de tools/prueba.py).
-- Corre: ALFA_DIST=dist158-coordenadas python -I tools/escena.py analisis158_coordenadas_vuelo.lua
PRUEBA_AREA("analisis 1.5.8 coordenadas: vuelos que la red no aprende")

UnitFactionGroup = function() return "Alliance", "Alianza" end
PRUEBA_ENTRAR()

local N = AlfaNucleo
local V = N.Viaje
local VP = V._p
local Cl = N.Cliente
local format = string.format
REVISA(V.Cargar and V.Cargar() ~= false, "no cargó Alfa_Viajes")
if VP.PrepararCaminos then for _ = 1, 200 do if VP.Red and VP.Red() then break end RUN_TIMERS(1) end end
local red = VP.Red and VP.Red()
REVISA(red and red.nodos[37] and red.nodos[32], "la red no tiene los nodos 37 (Punta de Nijel) y 32 (Theramore)")

local NIJEL, THERAMORE = red.nodos[37], red.nodos[32]
local yo = { c = NIJEL.c, wx = NIJEL.wx, wy = NIJEL.wy }
rawset(Cl, "PosicionJugador", function() return yo.c, yo.wx, yo.wy end)
rawset(Cl, "MiPosicionMundo", function() return yo.c, yo.wx, yo.wy end)
local enTaxi = false
UnitOnTaxi = function() return enTaxi end
local reloj = 1796266171
GetServerTime = function() return reloj end

-- El mapa de vuelo de Punta de Nijel: 37 es donde estás (slot 1), 32 alcanzable (slot 2).
GetTaxiMapID = function() return 1414 end
C_TaxiMap = C_TaxiMap or {}
C_TaxiMap.GetAllTaxiNodes = function()
  return {
    { nodeID = 37, slotIndex = 1, state = 0, name = "Nijel", position = CreateVector2D and CreateVector2D(0.5, 0.5) or { x = 0.5, y = 0.5 } },
    { nodeID = 32, slotIndex = 2, state = 1, name = "Theramore", position = CreateVector2D and CreateVector2D(0.6, 0.7) or { x = 0.6, y = 0.7 } },
  }
end
GetNumRoutes = function() return 0 end

local function volar(variante, taxiAlAterrizar)
  local dc = AlfaDB.alfaViaje
  dc.vuelos = {}
  AlfaCharDB.alfaViaje.enVuelo = nil
  yo.c, yo.wx, yo.wy = NIJEL.c, NIJEL.wx, NIJEL.wy
  reloj = 1796266171
  FIRE_EVENT("TAXIMAP_OPENED")
  VP.AlTomar(2)                         -- (TakeTaxiNode(2): el hook de Aprende.lua)
  reloj = reloj + 1
  enTaxi = true
  FIRE_EVENT("PLAYER_CONTROL_LOST")
  -- 307 s de vuelo (lo que midió VueloReloj el 02/12), y aterriza en Theramore
  reloj = reloj + 307
  yo.c, yo.wx, yo.wy = THERAMORE.c, THERAMORE.wx, THERAMORE.wy
  enTaxi = taxiAlAterrizar
  FIRE_EVENT("PLAYER_CONTROL_GAINED")
  enTaxi = false                        -- (un instante después ya bajaste)
  NOW = NOW + 1
  RUN_TIMERS(1)
  local v = AlfaCharDB.alfaViaje.enVuelo
  print(format("MIDE %-46s vuelos aprendidos: %s · enVuelo sin cerrar: %s", variante,
    tostring(dc.vuelos["37:32"] and (dc.vuelos["37:32"].s or dc.vuelos["37:32"]) or "ninguno"),
    v and format("{ a = %s, b = %s, t0 = %s }", tostring(v.a), tostring(v.b), tostring(v.t0)) or "no"))
end

volar("banco (UnitOnTaxi ya es false en el evento):", false)
volar("juego (UnitOnTaxi aún es true en el evento):", true)
print("MIDE el WTF de Toxic se ve como la segunda línea: enVuelo { a = 37, b = 32, t0 = 1796266172 } y vuelos = {}")
