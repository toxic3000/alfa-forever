-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.9 (errores, mejora 13): el último jefe de la mazmorra no se queda como «Jefe N».
--
-- Nombres.lua aprende el nombre de un jefe de Forever del cierre de tu copia al acabar la pelea; pero la
-- pantalla de carga vaciaba lo pendiente. Si vencías al último jefe y salías enseguida (o el cierre del juego
-- aún no lo daba por vencido), ese jefe se quedaba sin nombre para siempre. Ahora queda guardado y, al salir,
-- se completa con su PNJ conocido; /alfa confirmar lleva la cuenta (en silencio).
PRUEBA_AREA("1.7.9 errores: el nombre del último jefe")
local adentro, instancia, nombreInst = false, 3065, "El Salón de Señores Feudales"
IsInInstance = function() if adentro then return true, "party" end return false, "none" end
GetInstanceInfo = function()
  if adentro then return nombreInst, "party", 1, "Normal", 5, 0, false, instancia, 5 end
  return "Reinos del Este", "none", 0, "", 0, 0, false, 0, 0
end
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mz = NS_OF("Alfa_Mazmorras")
local SEMILLA_SALON = Mz.LUGARES_FOREVER and Mz.LUGARES_FOREVER[3065]
if SEMILLA_SALON then Mz.LUGARES_FOREVER[3065] = nil end
local D, Nm = Mz.D, Mz.Nombres
local AD = rawget(_G, "AlfaDatos")
if AD and AD.Cargar then AD.Cargar() end
local CM = C_Map
local GB = CM.GetBestMapForUnit
CM.GetBestMapForUnit = function(u) if adentro then return nil end return GB(u) end
local UP0 = UnitPosition
UnitPosition = function(u) if adentro then return nil end return UP0 and UP0(u) end
local pelea = false
InCombatLockdown = function() return pelea end
local cierre = nil
GetInstanceLockTimeRemaining = function()
  if not (adentro and cierre) then return 0, false, 0, 0 end
  local v = 0
  for _, x in ipairs(cierre) do if x[2] then v = v + 1 end end
  return 3600, false, #cierre, v
end
GetInstanceLockTimeRemainingEncounter = function(i)
  local x = adentro and cierre and cierre[i]
  if not x then return nil end
  return x[1], 0, x[2], false
end
local SALON = "the-hall-of-thanes"
local function entrar()
  adentro = true
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  TIEMPO(5)
end
local function salir()
  adentro = false
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  TIEMPO(5)
end
local function nombreDe(key, enc)
  for _, j in ipairs(D.Jefes(key) or {}) do if j.encuentro == enc then return j.nombre end end
end
-- El PNJ del cuarto jefe se supo al pelear (PinJefe lo anota), y afuera el juego da su nombre.
local NPC = 990004
local AN = AD and AD.Nombre
if AD then AD.Nombre = function(t, id, ...) if t == "pnj" and tonumber(id) == NPC then return "Señor de prueba D" end return AN(t, id, ...) end end

PASO("vences al último jefe y sales enseguida: al salir se queda con su nombre", function()
  local d = N.Datos(D.ID)
  d.entradas = d.entradas or {}
  d.entradas[SALON] = { mapa = 3065, nombre = "El Salón de Señores Feudales", jefes = 4 }
  if d.aprendidas then d.aprendidas[SALON] = nil end
  d.jefesNpc = d.jefesNpc or {}
  d.jefesNpc[3496] = NPC
  d.nombresSonda = nil
  if D.OlvidarCaches then D.OlvidarCaches() end
  cierre = { { "Señor de prueba A", true }, { "Señor de prueba B", true }, { "Señor de prueba C", true }, { "Señor de prueba D", false } }
  entrar()
  local key = D.MazmorraActual()
  if not REVISA(key == SALON, "la escena no está en el Salón: " .. tostring(key)) then return end
  REVISA(not nombreDe(key, 3496), "el cuarto jefe ya traía nombre")
  pelea = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  FIRE_EVENT("ENCOUNTER_START", 3496, SECRETO("Señor de prueba D"), 1, 5)
  FIRE_EVENT("ENCOUNTER_END", 3496, SECRETO("Señor de prueba D"), 1, 5, 1)
  pelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  TIEMPO_CORTO(0.3)
  -- (el cierre del juego todavía no lo da por vencido, y sales por la puerta)
  salir()
  TIEMPO(3)
  local nombre = nombreDe(SALON, 3496)
  print("PRUEBA: el cuarto jefe se llama: " .. tostring(nombre))
  REVISA(nombre == "Señor de prueba D", "el último jefe se quedó sin nombre al salir enseguida: " .. tostring(nombre))
  local r, det
  if Nm.Sonda then r, det = Nm.Sonda() end
  print("PRUEBA: sonda: " .. tostring(r) .. " " .. tostring(det))
  REVISA(r == "si", "/alfa confirmar no cuenta al jefe nombrado al salir")
end)

PASO("dentro, si el cierre tarda un momento, se vuelve a leer y se nombra ahí", function()
  local d = N.Datos(D.ID)
  if d.aprendidas then d.aprendidas[SALON] = nil end
  d.jefesNpc[3496] = nil
  if D.OlvidarCaches then D.OlvidarCaches() end
  cierre = { { "Señor de prueba A", true }, { "Señor de prueba B", true }, { "Señor de prueba C", false }, { "Señor de prueba D", true } }
  entrar()
  pelea = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  FIRE_EVENT("ENCOUNTER_END", 3495, SECRETO("x"), 1, 5, 1)
  pelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  TIEMPO_CORTO(0.3)
  cierre[3][2] = true -- (un momento después, el juego ya lo da por vencido)
  TIEMPO(5)
  local nombre = nombreDe(SALON, 3495)
  REVISA(nombre == "Señor de prueba C", "con el cierre tardado, el jefe no se nombró dentro: " .. tostring(nombre))
  salir()
end)

if AD then AD.Nombre = AN end
if SEMILLA_SALON then Mz.LUGARES_FOREVER[3065] = SEMILLA_SALON end
PRUEBA_FIN()
