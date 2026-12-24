-- Prueba de la 1.9.1 (pedido de Toxic): el medidor de daño también sale al pelear solo por el mundo
-- y se esconde unos 20 segundos después de la pelea. En grupo, con «Apagado», con la X o con otro
-- medidor, todo sigue como estaba.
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


-- Con el reloj fiel, cada vuelta es un segundo de juego.
RELOJ_FIEL()
local PASA = RUN_TIMERS
local function pelea(si)
  combate = si
  FIRE_EVENT(si and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
end
local function limpio()
  if combate then pelea(false) end
  PASA(40)
  N.DatosPersonaje("combate").medidorCerrado = nil
end

step("solo y sin pelear, no sale", function()
  evento("GROUP_ROSTER_UPDATE")
  if aLaVista() then falla("salió sin pelear") end
end)

step("al pelear solo sale, sin atrapar clics, y se esconde ~20 s después", function()
  pelea(true)
  PASA(1)
  if not aLaVista() then falla("no salió al pelear solo") return end
  if marco():IsMouseEnabled() then falla("en combate atrapa clics") end
  local _, porque = V.Quiere()
  if porque ~= "pelea" then falla("debía decir pelea, dijo " .. tostring(porque)) end
  PASA(60)
  if not aLaVista() then falla("se escondió a media pelea") end
  pelea(false)
  PASA(15)
  if not aLaVista() then falla("se escondió antes de tiempo") end
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  if not aLaVista() then falla("cambiar de zona lo cerró antes de tiempo") end
  PASA(8)
  if aLaVista() then falla("no se escondió a los 20 segundos") end
end)

step("otra pelea antes de los 20 s: no se esconde a la mitad", function()
  limpio()
  pelea(true) PASA(5) pelea(false) PASA(12)
  pelea(true) PASA(15)
  if not aLaVista() then falla("el reloj de la pelea de antes lo escondió") end
  pelea(false) PASA(12)
  if not aLaVista() then falla("no contó de nuevo los 20 segundos") end
  PASA(12)
  if aLaVista() then falla("ya no se escondió") end
end)

step("con el ratón encima, espera", function()
  limpio()
  pelea(true) PASA(1)
  local f = marco()
  local viejo = rawget(f, "IsMouseOver")
  f.IsMouseOver = function() return true end
  pelea(false) PASA(26)
  local sigue = aLaVista()
  f.IsMouseOver = function() return false end
  PASA(8)
  local fuera = not aLaVista()
  f.IsMouseOver = viejo
  if not sigue then falla("se escondió con el ratón encima") end
  if not fuera then falla("sin el ratón ya no se escondió") end
end)

step("la X yendo solo: no vuelve en la siguiente pelea, sí en tu próximo grupo", function()
  limpio()
  pelea(true) PASA(1) pelea(false)
  V.Cerrar()
  if aLaVista() then falla("la X no lo escondió") end
  pelea(true) PASA(1)
  if aLaVista() then falla("volvió en la siguiente pelea aunque lo cerraste") end
  pelea(false)
  grupo = true evento("GROUP_JOINED")
  if not aLaVista() then falla("no volvió en tu próximo grupo") end
  grupo = false evento("GROUP_LEFT")
  if aLaVista() then falla("al salir del grupo, sin pelear, siguió") end
  pelea(true) PASA(1)
  if not aLaVista() then falla("después del grupo ya no sale al pelear solo") end
end)

step("quien lo había cerrado antes, yendo solo, también lo ve", function()
  limpio()
  N.DatosPersonaje("combate").medidorCerrado = false
  pelea(true) PASA(1)
  if not aLaVista() then falla("lo guardado de antes lo deja escondido") end
end)

step("si lo abres tú, no se esconde solo", function()
  limpio()
  V.Alternar()
  pelea(true) PASA(3) pelea(false) PASA(40)
  if not aLaVista() then falla("escondió el que abriste tú") end
  V.Alternar()
end)

step("apagado o con otro medidor, no sale", function()
  limpio()
  M.SetOpt("medidorModo", "apagado")
  pelea(true) PASA(1)
  if aLaVista() then falla("apagado y salió") end
  pelea(false)
  M.SetOpt("medidorModo", "auto")
  limpio()
  local viejo = C_AddOns
  C_AddOns = { IsAddOnLoaded = function(n) return n == "Details" end }
  pelea(true) PASA(1)
  local salio = aLaVista()
  C_AddOns = viejo
  if salio then falla("con Details salió igual") end
end)

step("en la primera pelea, sin números todavía: sin letrero", function()
  limpio()
  local guardadas = fuentes
  fuentes = {}
  pelea(true) PASA(1)
  local f = marco()
  if not aLaVista() then falla("sin números no salió") end
  if f.Vacio:IsShown() then falla("salió el letrero de «Todavía no hay peleas» en plena pelea") end
  fuentes = guardadas
  FIRE_EVENT("DAMAGE_METER_CURRENT_SESSION_UPDATED")
  PASA(2)
  if not (f.filas[1] and f.filas[1]:IsShown()) then falla("al llegar los números no pintó tu barra") end
end)

step("con el registro del juego apagado no estorba; al llegar números, sale", function()
  limpio()
  local viejo, apagado = D.Apagado, true
  D.Apagado = function() return apagado end
  pelea(true) PASA(2)
  if aLaVista() then falla("salió sin nada que contar") end
  apagado = false
  FIRE_EVENT("DAMAGE_METER_CURRENT_SESSION_UPDATED")
  PASA(2)
  local salio = aLaVista()
  D.Apagado = viejo
  if not salio then falla("llegaron los números a media pelea y no salió") end
end)

step("se escondió atenuado: al volver sale con toda su luz", function()
  limpio()
  pelea(true) PASA(2) pelea(false) PASA(25)
  if aLaVista() then falla("no se escondió") end
  grupo = true evento("GROUP_JOINED")
  local a = marco():GetAlpha()
  grupo = false evento("GROUP_LEFT")
  if a < 0.99 then falla("en tu grupo nuevo salió apagado: " .. tostring(a)) end
end)

step("con su menú abierto, espera; al esconderse avisa a la página", function()
  limpio()
  pelea(true) PASA(2) pelea(false)
  V.Menu(marco())
  local menu = rawget(_G, "AlfaKitMenu")
  if not (menu and menu:IsShown()) then falla("no abrió su menú") return end
  local mio = menu.dueno
  -- (el ratón está en el menú: que no se cierre solo)
  local viejo = rawget(menu, "IsMouseOver")
  menu.IsMouseOver = function() return true end
  PASA(24)
  local abierto, sigue = menu:IsShown(), aLaVista()
  menu.IsMouseOver = viejo
  menu:Hide()
  local avisos, avisar = 0, M.Avisar
  M.Avisar = function() avisos = avisos + 1 return avisar() end
  PASA(8)
  M.Avisar = avisar
  if not abierto then falla("el menú se cerró: la prueba no prueba nada") end
  if not sigue then falla("se escondió con su menú abierto") end
  if aLaVista() then falla("cerrado el menú ya no se escondió") end
  if avisos == 0 then falla("la página sigue diciendo «Esconderla»") end
end)

step("«Siempre», cerrado antes yendo solo: sigue cerrado", function()
  limpio()
  M.SetOpt("medidorModo", "siempre")
  N.DatosPersonaje("combate").medidorCerrado = false
  V.Ver()
  local salio = aLaVista()
  N.DatosPersonaje("combate").medidorCerrado = nil
  M.SetOpt("medidorModo", "auto")
  V.Ver()
  if salio then falla("volvió sin grupo nuevo") end
end)

print(("PRUEBA: medidor solo 1.9.1, %d pasos, errores: %d"):format(pasos, #ERRORS))
PRUEBA_FIN()
