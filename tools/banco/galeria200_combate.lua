-- banco: BANCO_FIEL=1
-- Foto de la 2.0.0 para el cartel: la tarjeta de tu caída, con quién te tumbó, su nivel y cuántos iban por ti (1.9.7).
-- La arma Alfa con una caída del banco: el medidor da los golpes sin el nombre de la criatura (como en el juego) y la lista de
-- la pelea (Quienes.lua) pone quiénes eran. La entrada es la de prueba_197_quien_tumbo.lua.
SNAPSHOTS = SNAPSHOTS or {}
local function SNAP(name, root) local e, l, b, w, h = DUMP(root) SNAPSHOTS[name] = { entries = e, l = l, b = b, w = w, h = h } end
PRUEBA_AREA("foto de la caída 2.0.0")
Enum.DamageMeterType = { DamageDone = 0, DamageTaken = 7, Deaths = 9 }
Enum.DamageMeterSessionType = { Overall = 0, Current = 1, Expired = 2 }
local golpes = {
  { spellID = 6603, totalAmount = 1214, creatureName = "", isDeadly = true, overkillAmount = 9 },
}
C_DamageMeter = {
  IsDamageMeterAvailable = function() return true, "" end,
  GetCombatSessionFromType = function() return { combatSources = {}, maxAmount = 0, totalAmount = 0 } end,
  GetCombatSessionFromID = function() return { combatSources = {} } end,
  GetCombatSessionSourceFromType = function(_, tipo) return { combatSpells = tipo == 7 and golpes or {} } end,
  GetAvailableCombatSessions = function() return {} end,
  GetSessionDurationSeconds = function() return 30 end,
}
local cvar = GetCVar
GetCVar = function(n) if n == "damageMeterEnabled" then return "1" end return cvar(n) end
C_Spell = C_Spell or {}
C_Spell.GetSpellName = function(id) return ({ [585] = "Castigo", [6603] = "Autoataque" })[id] end
PRUEBA_ENTRAR()
local N, K = AlfaNucleo, AlfaNucleo.Kit
local reloj = time()
time = function(t) if t then return os.time(t) end return reloj end
local muerto, combate = false, false
local E = {} -- los que van por ti: unidad -> { n, nv, id }
UnitExists = function(u) return u == "player" or E[u] ~= nil end
UnitIsDead = function(u) return u == "player" and muerto end
UnitIsDeadOrGhost = UnitIsDead
UnitIsGhost = function() return false end
UnitCanAttack = function(_, u) return E[u] ~= nil and not muerto end
UnitIsPlayer = function(u) return u == "player" end
UnitName = function(u) if u == "player" then return "Lobato" end return E[u] and E[u].n end
UnitLevel = function(u) if u == "player" then return 28 end return E[u] and E[u].nv end
UnitClassification = function() return "normal" end
UnitReaction = function() return 2 end
UnitGUID = function(u) if u == "player" then return "Player-1-1" end return E[u] and ("Creature-0-1-0-0-1-" .. E[u].id) end
UnitThreatSituation = function(_, u) return E[u] and 3 or nil end
UnitIsUnit = function(a, b) return a == b end
InCombatLockdown = function() return combate end
UnitAffectingCombat = function(u) return u == "player" and combate end
IsInGroup = function() return false end
IsInInstance = function() return false, "none" end
C_NamePlate = { GetNamePlateForUnit = function() return nil end, GetNamePlates = function() return {} end }

local tarjeta
local aviso = K.Aviso
K.Aviso = function(o)
  local mia = type(o) == "table" and o.id == "combate.caida"
  if mia then o.lya = false end
  local r = aviso(o)
  if mia then tarjeta = r print("   " .. tostring(o.texto):gsub("\n", " / ")) end
  return r
end
local function cae()
  E.nameplate1 = { n = "Tunelador Hierro Negro", nv = 29, id = 1 }
  E.nameplate2 = { n = "Enano Hierro Negro", nv = 28, id = 2 }
  combate = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  for u in pairs(E) do FIRE_EVENT("UNIT_THREAT_LIST_UPDATE", u) end
  muerto, combate = true, false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  FIRE_EVENT("PLAYER_DEAD")
  E = {}
  RUN_TIMERS(5)
end
PASO("la tarjeta de la caída", function()
  if N.Leccion then N.Leccion("caida") end -- (la primera caída trae la lección; aquí, la de siempre, con su consejo)
  cae()
  REVISA(type(tarjeta) == "table" and tarjeta.IsShown ~= nil, "no salió la tarjeta")
  if type(tarjeta) ~= "table" then return end
  if not tarjeta:IsShown() then tarjeta:Show() end
  TIEMPO_CORTO(0.6)
  tarjeta:SetAlpha(1)
  SNAP("200-combate", tarjeta)
end)
PRUEBA_FIN()
