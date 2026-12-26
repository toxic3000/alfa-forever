-- Foto de la 1.9.1 para el cartel: el medidor de daño al pelear solo (la entrada es la de prueba_191_medidor_solo.lua).
--   BANCO_FOTO_ESCALA=2 python -I tools/escena.py galeria191_medidor.lua  ->  tools/banco/shot-191-medidor.png
local pasos = 0
local function step(nombre, fn)
  pasos = pasos + 1
  local antes = #ERRORS
  local ok, e = xpcall(fn, debug.traceback)
  if not ok then NOTE("paso " .. nombre, e) end
  if #ERRORS > antes then
    print("FALLA EN: " .. nombre)
    for i = antes + 1, #ERRORS do print("   " .. tostring(ERRORS[i]):sub(1, 700)) end
  end
end
local function falla(msg) NOTE("medidor solo 1.9.1", msg) end

-- Combate, grupo, banda e instancia, a mano.
local combate, grupo, banda, instancia = false, false, false, false
InCombatLockdown = function() return combate end
UnitAffectingCombat = function() return combate end
IsInGroup = function() return grupo or banda end
IsInRaid = function() return banda end
IsInInstance = function() return instancia, instancia and "party" or "none" end

FIRE_EVENT("PLAYER_LOGIN")
FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
RUN_TIMERS(8)
print("errores al entrar:", #ERRORS)

local A, N = Alfa, AlfaNucleo
local K = N.Kit
local M = NS_OF("Alfa_Combate")
local V, D = M.Ventana, M.Medidor

local function marco() return rawget(_G, "AlfaCombateMedidor") end
local function aLaVista() local f = marco() return f and f:IsShown() or false end
local function evento(ev) FIRE_EVENT(ev) RUN_TIMERS(2) end

-- El medidor del juego, con 8 fuentes (tú en el 7.º lugar).
Enum.DamageMeterType = { DamageDone = 0, Dps = 1, HealingDone = 2, Hps = 3, DamageTaken = 7 }
Enum.DamageMeterSessionType = { Overall = 0, Current = 1, Expired = 2 }
local fuentes = {}
for i = 1, 8 do
  fuentes[i] = { name = (i == 7 and "Lobato" or ("Lobo" .. i)), isLocalPlayer = i == 7, totalAmount = 10000 - i * 1000,
    amountPerSecond = 500 - i * 40, classFilename = "WARRIOR" }
end
C_DamageMeter = {
  IsDamageMeterAvailable = function() return true, "" end,
  GetCombatSessionFromType = function() return { combatSources = fuentes, maxAmount = 9000, totalAmount = 36000 } end,
  GetCombatSessionFromID = function() return { combatSources = {} } end,
  GetAvailableCombatSessions = function() return {} end,
  GetSessionDurationSeconds = function() return 83 end,
}
GetCVar = function(n) if n == "damageMeterEnabled" then return "1" end return "0" end


fuentes = { { name = "Lobato", isLocalPlayer = true, totalAmount = 8342, amountPerSecond = 201, classFilename = "WARRIOR" } }
SNAPSHOTS = SNAPSHOTS or {}
combate = true
FIRE_EVENT("PLAYER_REGEN_DISABLED")
RUN_TIMERS(2)
local f = marco()
if aLaVista() then
  f:SetAlpha(1)
  local entries, x, y, w, h = DUMP(f)
  SNAPSHOTS["191-medidor"] = { entries = entries, l = x, b = y, w = w, h = h }
else falla("no salió") end
print(("PRUEBA: foto del medidor 1.9.1, %d pasos, errores: %d"):format(pasos, #ERRORS))
PRUEBA_FIN()
