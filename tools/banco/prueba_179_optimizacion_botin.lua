-- Prueba de la 1.7.9 (mejora 23): el botín de la mazmorra carga bajo la pantalla de carga.
--
-- En las tres sesiones de mazmorra del 14/12 el paquete Alfa_Datos_Botin se cargó con la pantalla ya quitada (30-36 ms
-- de tirón: lo pedía el plano con sus enemigos). Ahora, al entrar a una mazmorra con el plano con enemigos prendido,
-- se carga mientras sigue la pantalla de carga (PLAYER_ENTERING_WORLD llega antes de LOADING_SCREEN_DISABLED).
-- Afuera, con el plano sin enemigos o en pelea, nada cambia.
PRUEBA_AREA("1.7.9 optimizacion, botin")
local adentro, pelea = false, false
IsInInstance = function() if adentro then return true, "party" end return false, "none" end
GetInstanceInfo = function()
  if adentro then return "Las Minas de la Muerte", "party", 1, "Normal", 5, 0, false, 36, 5 end
  return "Reinos del Este", "none", 0, "", 0, 0, false, 0, 0
end
InCombatLockdown = function() return pelea end
PRUEBA_ENTRAR()
local N = AlfaNucleo
local AD = rawget(_G, "AlfaDatos")

-- (cuándo se pidió el paquete: con la pantalla puesta o ya quitada)
local cargas = {}
local CA = C_AddOns
local carga = CA.LoadAddOn
CA.LoadAddOn = function(nombre, ...)
  if nombre == "Alfa_Datos_Botin" then cargas[#cargas + 1] = N.PantallaDeCarga() and "pantalla" or "a la vista" end
  return carga(nombre, ...)
end
local listo = false
local botinListo = AD.BotinListo
AD.BotinListo = function() return listo end

local function viaje(dentro)
  adentro = dentro
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  FIRE_EVENT("LOADING_SCREEN_ENABLED")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  FIRE_EVENT("LOADING_SCREEN_DISABLED")
  TIEMPO(1)
end

PASO("afuera no se carga solo", function()
  viaje(false)
  REVISA(#cargas == 0, "se cargó el botín al llegar a una zona de afuera")
end)

PASO("con el plano sin enemigos, o en pelea, no se carga al entrar", function()
  if not REVISA(AD.BotinAlEntrar, "no existe AlfaDatos.BotinAlEntrar") then return end
  N.PonerAjuste("mazmorras.planoEnemigos", false)
  FIRE_EVENT("LOADING_SCREEN_ENABLED")
  adentro = true
  REVISA(not AD.BotinAlEntrar(), "se cargó con el plano sin enemigos")
  N.PonerAjuste("mazmorras.planoEnemigos", true)
  pelea = true
  REVISA(not AD.BotinAlEntrar(), "se cargó en plena pelea")
  pelea = false
  FIRE_EVENT("LOADING_SCREEN_DISABLED")
  REVISA(not AD.BotinAlEntrar(), "se cargó con la pantalla ya quitada")
  REVISA(#cargas == 0, "se pidió el paquete en un caso que no tocaba")
  adentro = false
end)

PASO("al entrar a una mazmorra se carga con la pantalla de carga puesta", function()
  if not REVISA(AD.BotinAlEntrar, "no existe AlfaDatos.BotinAlEntrar") then return end
  viaje(true)
  REVISA(cargas[1] == "pantalla", "el botín no se cargó bajo la pantalla de carga: " .. tostring(cargas[1]))
end)

PRUEBA_FIN()
