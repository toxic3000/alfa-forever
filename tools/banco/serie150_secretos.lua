-- Serie 1.5.0, escenario 5: secretos por todos lados, dentro de una mazmorra.
--
-- tools/serie150.py la corre con BANCO_SECRETOS=azar y una semilla fija (BANCO_SEMILLA):
-- cada respuesta del juego sobre nombres, vida, nivel, velocidad, si vas en grifo y lo
-- demás que el juego esconde en mazmorras sale secreta o no, al azar pero igual cada vez.
-- En una mazmorra con grupo: cada página de Alfa, la flecha, Combate (con su medidor y un
-- jefe) y Curación (sus marcos con el grupo) funcionan sin un solo error de Lua.
-- Cobertura nueva con los secretos al azar (no se probó contra HEAD con falla_antes); el resto
-- es cobertura nueva de lo de antes, con los secretos al azar.
local f = io.open("tools/banco/serie150_comun.lua", "rb") assert(loadstring(f:read("*a"), "@serie150_comun.lua"))() f:close()
local S = SERIE
S.Escenario(5, "secretos en una mazmorra")

-- En una mazmorra, con un grupo de cinco.
local GRUPO = { "party1", "party2", "party3", "party4" }
IsInInstance = function() return true, "party" end
GetInstanceInfo = function() return "Cavernas de los Lamentos", "party", 1, "Normal", 5, 0, false, 43, 5 end
IsInGroup = function() return true end
GetNumGroupMembers = function() return 5 end
local ue = UnitExists
UnitExists = function(u) if u == "player" then return true end for _, g in ipairs(GRUPO) do if u == g then return true end end return ue(u) end
UnitName = function(u) if u == "player" then return "Lobato", nil end for i, g in ipairs(GRUPO) do if u == g then return "Compa" .. i, nil end end return nil end
UnitHealth = function(u) return 800 end
UnitHealthMax = function(u) return 1000 end
UnitHealthPercent = function(u) return 0.8 end
UnitPower = function() return 50 end
UnitPowerMax = function() return 100 end
UnitLevel = function() return 20 end
UnitIsConnected = function() return true end
UnitInRange = function() return true, true end
UnitGroupRolesAssigned = function(u) return u == "party1" and "TANK" or "DAMAGER" end
GetUnitSpeed = function() return 7, 7, 7, 4.72 end
UnitOnTaxi = function() return false end
local SECRETAS = { "UnitHealth", "UnitHealthMax", "UnitHealthPercent", "UnitPower", "UnitPowerMax", "UnitName", "UnitGUID",
  "UnitLevel", "UnitEffectiveLevel", "UnitClass", "UnitRace", "UnitIsUnit", "UnitInRange", "UnitIsDeadOrGhost", "UnitAffectingCombat",
  "UnitThreatSituation", "UnitCastingInfo", "UnitChannelInfo", "UnitClassification", "UnitReaction", "UnitCanAttack",
  "UnitIsFriend", "UnitGroupRolesAssigned", "GetUnitSpeed", "UnitOnTaxi", "GetRaidTargetIndex", "IsInInstance", "GetInstanceInfo" }
REVISA(SECRETOS_AZAR, "la escena es para BANCO_SECRETOS=azar (tools/serie150.py la corre así)")
SECRETOS_PRENDER(SECRETAS)

PRUEBA_ENTRAR()
local N = AlfaNucleo
local O = N.Ventana
local errAntes = #ERRORS

PASO("1. cada página de Alfa, en la mazmorra", function()
  N.Set("curacion", "activo", true)
  FIRE_EVENT("GROUP_ROSTER_UPDATE")
  local n = 0
  for _, p in ipairs(O.Pages() or {}) do
    local k = type(p) == "table" and (p.key or p.id) or p
    O.Abrir(k)
    TIEMPO_CORTO(0.3)
    n = n + 1
  end
  O.Cerrar()
  TIEMPO(2)
  REVISA(n >= 15, "solo " .. n .. " páginas")
end)

PASO("2. la flecha y la guía con todo secreto", function()
  local V = N.Viaje
  V.Destino(1413, 46, 36, "La entrada")
  for _ = 1, 4 do TIEMPO(1) end
  REVISA(V.DestinoActual(), "la flecha perdió su destino")
  local G = rawget(_G, "AlfaGuia")
  local id = G and (G.Sugerencias(1)[1] or {}).id
  if id then G.Abrir(id) end
  for _ = 1, 4 do TIEMPO(1) end
  V.Borrar()
end)

PASO("3. una pelea con jefe: Combate y Curación", function()
  local C = rawget(_G, "AlfaCombate")
  if C and C.AlternarMedidor and not C.MedidorAbierto() then C.AlternarMedidor() end
  S.Combate(true)
  FIRE_EVENT("ENCOUNTER_START", 585, "Señor Cobrahn", 1, 5)
  for t = 1, 20 do
    for _, u in ipairs(GRUPO) do
      FIRE_EVENT("UNIT_HEALTH", u)
      FIRE_EVENT("UNIT_AURA", u)
      FIRE_EVENT("UNIT_POWER_UPDATE", u, "MANA")
    end
    FIRE_EVENT("UNIT_HEALTH", "player")
    FIRE_EVENT("UNIT_THREAT_LIST_UPDATE", "target")
    FIRE_EVENT("DAMAGE_METER_COMBAT_SESSION_UPDATED")
    TIEMPO_CORTO(0.5)
    if t % 5 == 0 then TIEMPO(1) end
  end
  if C and C.LeerMedidor then pcall(C.LeerMedidor) end
  FIRE_EVENT("ENCOUNTER_END", 585, "Señor Cobrahn", 1, 5, 1)
  S.Combate(false)
  for _ = 1, 4 do TIEMPO(1) end
  local ancla = rawget(_G, "AlfaCuracionAncla")
  REVISA(ancla and ancla:IsShown(), "los marcos de Curación no salieron con el grupo")
end)

PASO("4. ningún error de Lua con los secretos", function()
  print(("   %d respuestas del juego salieron secretas (semilla %s)"):format(SECRETOS_AL_AZAR or 0, tostring(SECRETOS_SEMILLA)))
  REVISA((SECRETOS_AL_AZAR or 0) >= 50, "casi nada salió secreto: la escena no prueba los secretos")
  REVISA(#ERRORS == errAntes, (#ERRORS - errAntes) .. " errores de Lua con los secretos")
  REVISA(#S.bloqueos == 0, "bloqueos: " .. table.concat(S.bloqueos, "; "))
end)

SECRETOS_APAGAR()
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
S.Fin(("%d secretos"):format(SECRETOS_AL_AZAR or 0))
