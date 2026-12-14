-- Prueba de la 1.7.8 (mejora 30): el mapa de Alfa dentro de una mazmorra de Forever, sin mapa del juego.
--
-- Forever no trae mapas de instancia (CLAUDE.md 1.5.7): dentro, C_Map.GetBestMapForUnit da nil y el
-- banco siempre daba un mapa. Las capas, los pines, el trayecto y las marcas del mapa propio suponían
-- uno. Esta escena entra a una mazmorra como la del juego (MAZMORRA_SECRETA, nombres y globos en
-- secreto) SIN mapa, abre y cierra el mapa de Alfa y el del juego fuera y dentro de una pelea, y pinta
-- los pines del mapa del juego; luego sale. Nada debe tronar, nada se bloquea en la pelea
-- (SetPassThroughButtons de los pines espera a salir: Pines.lua `pasarDerecho`) y el ratón queda libre.
PRUEBA_AREA("1.7.8 mapa sin mapa")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")
local V = Mu and Mu.Ventana
local bloqueos0 = #(rawget(_G, "BLOQUEOS_BANCO") or {})

local m, mapa0, lock
local function pelea(si)
  if si then
    FIRE_EVENT("PLAYER_REGEN_DISABLED")
    InCombatLockdown = function() return true end
  else
    InCombatLockdown = lock
    FIRE_EVENT("PLAYER_REGEN_ENABLED")
  end
end

PASO("entrar a la mazmorra sin mapa del juego", function()
  lock = InCombatLockdown
  mapa0 = C_Map.GetBestMapForUnit
  m = MAZMORRA_SECRETA({ nombre = "El Reposo de Yunquemar", enemigo = "Guardián de Yunquemar", zona = true })
  C_Map.GetBestMapForUnit = function() return nil end
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  TIEMPO(2)
end)

PASO("el mapa de Alfa abre y cierra dentro, fuera de pelea", function()
  if not REVISA(type(V) == "table" and type(V.Abrir) == "function", "no existe el mapa de Alfa (Mundo/Ventana.lua)") then return end
  local ok, e = pcall(V.Abrir)
  REVISA(ok, "abrir el mapa de Alfa truena sin mapa del juego: " .. tostring(e))
  TIEMPO(1)
  if V.Alternar then pcall(V.Alternar) end
  TIEMPO(1)
end)

PASO("el mapa del juego con los pines de Alfa, dentro y en pelea", function()
  local W = rawget(_G, "WorldMapFrame")
  if W and W.Show then
    W:Show()
    if W.SetMapID then pcall(W.SetMapID, W, 1453) end
    FIRE_EVENT("WORLD_MAP_OPEN")
    TIEMPO(1)
    pelea(true)
    -- (en plena pelea se piden pines nuevos: los del grupo, el raro, la meta)
    if W.SetMapID then pcall(W.SetMapID, W, 1426) end
    FIRE_EVENT("PLAYER_TARGET_CHANGED")
    TIEMPO(2)
    if V and V.Abrir then local ok, e = pcall(V.Abrir) REVISA(ok, "abrir el mapa de Alfa en pelea truena: " .. tostring(e)) end
    TIEMPO(1)
    pelea(false)
    TIEMPO(2)
    W:Hide()
  end
  if V and V.Cerrar then pcall(V.Cerrar) end
  local b = #(rawget(_G, "BLOQUEOS_BANCO") or {}) - bloqueos0
  REVISA(b == 0, b .. " acciones bloqueadas en la pelea con el mapa (" .. tostring((BLOQUEOS_BANCO or {})[bloqueos0 + 1]) .. ")")
end)

PASO("salir de la mazmorra", function()
  if m then m.Salir() end
  C_Map.GetBestMapForUnit = mapa0
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  TIEMPO(2)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
