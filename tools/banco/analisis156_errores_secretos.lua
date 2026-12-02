-- Análisis 1.5.6 (área «errores»): cuántos errores por valores secretos se
-- tragan los pcall de Alfa en un recorrido de pelea, grupo y mazmorra.
--
-- En el juego, un error de un valor secreto dentro de un pcall no llega a
-- «/alfa errores» ni al cuadro de errores del juego: la función se corta a
-- medias y el jugador solo ve que «no hace nada». La prueba de secretos
-- (prueba_140_secretos.lua) cuenta solo los errores que llegan a ERRORS; esta
-- cuenta TODOS los que se lanzan (envolviendo `error`, que es por donde el
-- banco hace tronar un secreto: api.lua `truena`), y dice dónde.
-- Solo mide: no cambia nada de Alfa.
PRUEBA_AREA("analisis 1.5.6 errores: secretos tragados")
local A, N = Alfa, AlfaNucleo
if N.Entrando then N.Entrando = function() return false end end

---------------------------------------------------------------------------
-- 0. El espía: cada error de secreto que se lanza, con el primer archivo de
--    Alfa de la pila. Los que llegan a ERRORS se cuentan aparte.
---------------------------------------------------------------------------
local lanzados, sitios, orden = 0, {}, {}
local error0 = error
local function sitioAlfa()
  for nivel = 3, 40 do
    local i = debug.getinfo(nivel, "Sl")
    if not i then break end
    local s = i.source or ""
    if s:find("^@Alfa") then return s:sub(2) .. ":" .. tostring(i.currentline) end
  end
  return "?"
end
error = function(msg, nivel, ...)
  if type(msg) == "string" and msg:find("secret value (banco)", 1, true) then
    lanzados = lanzados + 1
    local s = sitioAlfa()
    if not sitios[s] then sitios[s] = { n = 0, msg = msg:match("attempt to [%w ]+") or msg:sub(1, 60) } orden[#orden + 1] = s end
    sitios[s].n = sitios[s].n + 1
  end
  return error0(msg, (nivel or 1) + 1, ...)
end

---------------------------------------------------------------------------
-- 1. Las funciones del juego que el banco no tenía (las mismas de
--    prueba_140_secretos.lua: tú, un compañero en party1 y un enemigo).
---------------------------------------------------------------------------
local function falta(nombre, fn) if rawget(_G, nombre) == nil then rawset(_G, nombre, fn) end end
local hayGrupo = false
local function esGrupo(u) return hayGrupo and (u == "party1" or u == "raid1") end
falta("UnitIsDead", function() return false end)
falta("UnitIsGhost", function() return false end)
falta("UnitCanAttack", function(_, u) return u == "target" end)
falta("UnitCanAssist", function(_, u) return u ~= "target" end)
falta("UnitIsFriend", function(_, u) return u ~= "target" end)
falta("UnitIsEnemy", function(_, u) return u == "target" end)
falta("UnitReaction", function(_, u) return u == "target" and 2 or 5 end)
falta("UnitIsConnected", function() return true end)
falta("UnitIsPlayer", function(u) return u == "player" or esGrupo(u) end)
falta("UnitInParty", function(u) return esGrupo(u) end)
falta("UnitInRaid", function(u) return u == "raid1" and hayGrupo and 1 or nil end)
falta("UnitIsGroupLeader", function(u) return u == "player" end)
falta("UnitIsGroupAssistant", function() return false end)
falta("UnitGroupRolesAssigned", function() return "DAMAGER" end)
falta("UnitInRange", function() return true, true end)
falta("UnitIsTapDenied", function() return false end)
falta("UnitIsVisible", function() return true end)
falta("UnitIsPVP", function() return false end)
falta("UnitClassification", function(u) return u == "target" and "rare" or "normal" end)
falta("UnitCreatureType", function(u) return u == "target" and "Bestia" or nil, u == "target" and 1 or nil end)
falta("UnitCreatureFamily", function() return nil end)
falta("UnitPowerType", function() return 1, "RAGE" end)
falta("UnitHealth", function() return 900 end)
falta("UnitHealthMax", function() return 1000 end)
falta("UnitHealthPercent", function() return 0.9 end)
falta("UnitPower", function() return 40 end)
falta("UnitPowerMax", function() return 100 end)
falta("UnitPowerPercent", function() return 0.4 end)
falta("UnitGetIncomingHeals", function() return 0 end)
falta("UnitThreatSituation", function() return 1 end)
falta("UnitDetailedThreatSituation", function() return false, 1, 60, 60, 1000 end)
falta("UnitCastingInfo", function(u)
  if u == "player" then return "Piedra de hogar", "", 134414, 1000, 11000, false, "c1", false, 8690 end
  return "Bola de fuego", "", 135812, 1000, 3000, false, "c2", false, 133
end)
falta("UnitChannelInfo", function() return nil end)
falta("GetComboPoints", function() return 2 end)
falta("GetRaidTargetIndex", function() return nil end)
falta("UnitSex", function() return 2 end)
falta("UnitRace", function() return "Orco", "Orc", 2 end)
falta("UnitFullName", function(u) return UnitName(u) end)
falta("UnitOnTaxi", function() return false end)
falta("UnitIsAFK", function() return false end)
falta("UnitIsDND", function() return false end)
falta("UnitAffectingCombat", function() return false end)
falta("UnitIsCharmed", function() return false end)
falta("UnitInVehicle", function() return false end)
falta("UnitPlayerControlled", function(u) return u == "player" or esGrupo(u) end)
falta("GetInstanceInfo", function() return "Las Minas de la Muerte", "party", 1, "Normal", 5, 0, false, 36 end)
falta("UnitIsUnit", function(a, b) return a == b end)
local exists0, name0, guid0 = UnitExists, UnitName, UnitGUID
UnitExists = function(u) return u == "player" or u == "target" or esGrupo(u) or exists0(u) end
UnitName = function(u)
  if u == "target" then return "Lobo sarnoso", nil end
  if esGrupo(u) then return "Nimzy", nil end
  return name0(u)
end
UnitGUID = function(u)
  if u == "target" then return "Creature-0-4372-0-17-3825-0000123456" end
  if esGrupo(u) then return "Player-1-0002" end
  return guid0(u)
end

local SECRETAS = { "UnitIsAFK", "UnitIsDND", "UnitOnTaxi", "UnitIsDeadOrGhost", "UnitIsDead", "UnitIsGhost",
  "UnitAffectingCombat", "UnitIsUnit", "UnitInRange", "UnitIsConnected", "UnitHealth", "UnitHealthMax",
  "UnitHealthPercent", "UnitPower", "UnitPowerMax", "UnitPowerPercent", "UnitPowerType", "UnitName", "UnitFullName",
  "UnitGUID", "UnitClass", "UnitClassBase", "UnitRace", "UnitSex", "UnitLevel", "UnitCreatureType",
  "UnitCreatureFamily", "UnitClassification", "UnitGroupRolesAssigned", "UnitInRaid", "UnitIsGroupLeader",
  "UnitIsGroupAssistant", "UnitThreatSituation", "UnitDetailedThreatSituation", "UnitCastingInfo", "UnitChannelInfo",
  "UnitIsTapDenied", "UnitGetIncomingHeals", "GetUnitSpeed", "GetComboPoints", "GetRaidTargetIndex",
  "UnitCanAttack", "UnitCanAssist", "UnitIsFriend", "UnitIsEnemy", "UnitReaction", "UnitIsPVP", "UnitIsCharmed",
  "UnitPlayerControlled", "IsInInstance", "GetInstanceInfo" }
local function prender() SECRETOS_PRENDER(SECRETAS) end
local function apagar() SECRETOS_APAGAR() end
local function pinta() for _ = 1, 3 do RUN_TIMERS(2) end end

local enCombate = false
local icl = InCombatLockdown
InCombatLockdown = function() return enCombate end

FIRE_EVENT("PLAYER_LOGIN")
FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
RUN_TIMERS(5)

local tramos = {}
local function tramo(nombre, fn)
  local l0, e0 = lanzados, #ERRORS
  local ok, err = xpcall(fn, debug.traceback)
  if not ok then NOTE("tramo " .. nombre, err) end
  tramos[#tramos + 1] = { nombre, lanzados - l0, #ERRORS - e0 }
end

prender()
print("CONTROL secreto:", issecretvalue(UnitHealth("player")), pcall(function() return UnitHealth("player") + 1 end), lanzados, "cargados:", tostring(rawget(_G,"AlfaRuta") ~= nil), tostring(rawget(_G,"AlfaCombate") ~= nil), tostring(rawget(_G,"AlfaCuracion") ~= nil))
tramo("entrar y objetivo", function()
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, true)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  FIRE_EVENT("PLAYER_TARGET_CHANGED")
  FIRE_EVENT("UPDATE_MOUSEOVER_UNIT")
  FIRE_EVENT("NAME_PLATE_UNIT_ADDED", "nameplate1")
  pinta()
end)
tramo("pelea sola (vida, poder, auras, lanzamientos)", function()
  enCombate = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  for _, u in ipairs({ "player", "target" }) do
    FIRE_EVENT("UNIT_HEALTH", u)
    FIRE_EVENT("UNIT_MAXHEALTH", u)
    FIRE_EVENT("UNIT_POWER_UPDATE", u, "MANA")
    FIRE_EVENT("UNIT_AURA", u, { isFullUpdate = true })
    FIRE_EVENT("UNIT_SPELLCAST_START", u, "Cast-1", 133)
    FIRE_EVENT("UNIT_THREAT_LIST_UPDATE", u)
  end
  FIRE_EVENT("PLAYER_TARGET_CHANGED")
  FIRE_EVENT("SPELL_UPDATE_COOLDOWN")
  NOW = NOW + 5
  pinta()
  FIRE_EVENT("LOOT_READY", false)
  FIRE_EVENT("LOOT_OPENED", false)
  FIRE_EVENT("BAG_UPDATE", 0)
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  pinta()
  enCombate = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  pinta()
end)
tramo("en grupo", function()
  hayGrupo = true
  local ig, gn = IsInGroup, GetNumGroupMembers
  IsInGroup = function() return true end
  GetNumGroupMembers = function() return 2 end
  FIRE_EVENT("GROUP_ROSTER_UPDATE")
  FIRE_EVENT("UNIT_CONNECTION", "party1", true)
  FIRE_EVENT("PARTY_LEADER_CHANGED")
  enCombate = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  FIRE_EVENT("UNIT_HEALTH", "party1")
  FIRE_EVENT("UNIT_AURA", "party1", { isFullUpdate = true })
  pinta()
  enCombate = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  pinta()
  IsInGroup, GetNumGroupMembers = ig, gn
  hayGrupo = false
  FIRE_EVENT("GROUP_ROSTER_UPDATE")
  pinta()
end)
tramo("mazmorra con jefe", function()
  local ii, ig, gn = IsInInstance, IsInGroup, GetNumGroupMembers
  IsInInstance = function() return SECRETO(true), SECRETO("party") end
  IsInGroup = function() return true end
  GetNumGroupMembers = function() return 5 end
  hayGrupo = true
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  FIRE_EVENT("GROUP_ROSTER_UPDATE")
  enCombate = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  FIRE_EVENT("ENCOUNTER_START", 1, "Jefe", 1, 5)
  FIRE_EVENT("UNIT_HEALTH", "boss1")
  pinta()
  FIRE_EVENT("ENCOUNTER_END", 1, "Jefe", 1, 5, 1)
  enCombate = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  pinta()
  IsInInstance, IsInGroup, GetNumGroupMembers = ii, ig, gn
  hayGrupo = false
  FIRE_EVENT("GROUP_ROSTER_UPDATE")
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  pinta()
end)
tramo("morir y volver", function()
  FIRE_EVENT("PLAYER_DEAD")
  FIRE_EVENT("PLAYER_ALIVE")
  FIRE_EVENT("PLAYER_UNGHOST")
  pinta()
end)
tramo("abrir cada página", function()
  local PAGINAS = { "inicio", "rutas", "enciclopedia", "builds", "bolsas", "manada", "mazmorras", "mundo",
    "pesca", "lya", "vista", "comodidades", "comercio", "recoleccion", "combate", "curacion", "bienvenida", "questing" }
  for _, id in ipairs(PAGINAS) do
    if A and A.Fire then A.Fire("SHOW_OPTIONS", id) end
    pinta()
  end
end)
tramo("un minuto de reloj", function()
  for _ = 1, 12 do NOW = NOW + 5 RUN_TIMERS(5) end
end)
apagar()
InCombatLockdown = icl
error = error0

print("== SECRETOS: lanzados por tramo (lanzados / los que llegaron a ERRORS)")
for _, t in ipairs(tramos) do print(("   %-45s %4d / %d"):format(t[1], t[2], t[3])) end
print(("== SECRETOS: %d lanzados en total; %d llegaron a ERRORS; sitios distintos: %d"):format(lanzados, #ERRORS, #orden))
table.sort(orden, function(a, b) return sitios[a].n > sitios[b].n end)
for _, s in ipairs(orden) do print(("   %5dx  %s  (%s)"):format(sitios[s].n, s, sitios[s].msg)) end
local apagadas = N.TareasApagadas and N.TareasApagadas() or {}
print("== TAREAS APAGADAS por fallar: " .. #apagadas)
for _, t in ipairs(apagadas) do print("   " .. tostring(t.clave) .. ": " .. tostring(t.err):sub(1, 160)) end
local errs = N.Errores and N.Errores() or {}
print("== /alfa errores tendría: " .. #errs)
for _, e in ipairs(errs) do print("   " .. tostring(e.n) .. "x " .. tostring(e.msg):sub(1, 180)) end
PRUEBA_FIN()
