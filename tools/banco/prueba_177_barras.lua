-- Prueba de la 1.7.7: «a veces se bugean las barras de acción y no funcionan igual» (Toxic, 13/12, guerrero).
--
-- Alfa no pagina, liga ni mueve las barras del juego. Lo único que su cuenta hace en plena pelea sobre un marco del
-- juego que vive junto a las barras es esconder el seguimiento de misiones (qol.hideQuestTracker, prendido en su
-- cuenta): ObjectiveTrackerFrame es un marco administrado de la derecha, y esconderlo desde un addon en pelea hace
-- que el juego reacomode ese lado (donde van las barras de la derecha) con código contaminado. El banco no ve la
-- contaminación; lo que sí ve, y aquí se exige, es la regla de la casa: en pelea Alfa no esconde ese marco, espera a
-- que termine (N.FueraDeCombate). Falla con la 1.7.6: el gancho de OnShow lo escondía en el acto.
--   1. Afuera, «Ocultar el seguimiento del juego» lo esconde como siempre.
--   2. Si el juego lo muestra en plena pelea (una misión que avanza), Alfa no lo toca hasta que la pelea termina.
--   3. Cambiar el ajuste en plena pelea tampoco lo toca: espera.
PRUEBA_AREA("1.7.7 barras")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Co = NS_OF("Alfa_Comodidades")
local Ju = Co and Co.Juego
if not REVISA(Ju and Ju.AplicarSeguimiento, "no hay Comodidades/Juego.lua (Ju.AplicarSeguimiento)") then return PRUEBA_FIN() end

local lista = rawget(_G, "ObjectiveTrackerFrame")
if type(lista) ~= "table" or not lista.Hide then lista = CreateFrame("Frame", "ObjectiveTrackerFrame", UIParent) end
local pelea = false
local lock = InCombatLockdown
InCombatLockdown = function() return pelea or lock() end
local enPelea = {} -- lo que Alfa le hizo en pelea
do
  local hide, show = lista.Hide, lista.Show
  lista.Hide = function(self, ...) if pelea then enPelea[#enPelea + 1] = "Hide" end return hide(self, ...) end
  lista.Show = function(self, ...) return show(self, ...) end
end
local function pelear(si)
  if si then FIRE_EVENT("PLAYER_REGEN_DISABLED") pelea = true else pelea = false FIRE_EVENT("PLAYER_REGEN_ENABLED") end
  RUN_TIMERS(2)
end

PASO("afuera se esconde como siempre", function()
  lista:Show()
  N.PonerAjuste("qol.hideQuestTracker", true) RUN_TIMERS(1)
  Ju.AplicarSeguimiento() RUN_TIMERS(1)
  REVISA(not lista:IsShown(), "fuera de pelea «Ocultar el seguimiento del juego» no lo escondió")
end)

PASO("el juego lo muestra en plena pelea: Alfa espera a que termine", function()
  enPelea = {}
  pelear(true)
  lista:Show() -- (el juego, al avanzar una misión)
  RUN_TIMERS(2)
  REVISA(#enPelea == 0, "en plena pelea Alfa escondió el seguimiento del juego (" .. #enPelea .. " veces): el juego reacomoda las barras de la derecha con código de Alfa")
  pelear(false)
  REVISA(not lista:IsShown(), "al terminar la pelea el seguimiento del juego no se escondió")
end)

PASO("cambiar el ajuste en plena pelea también espera", function()
  N.PonerAjuste("qol.hideQuestTracker", false) RUN_TIMERS(1)
  lista:Show()
  enPelea = {}
  pelear(true)
  N.PonerAjuste("qol.hideQuestTracker", true) RUN_TIMERS(2)
  REVISA(#enPelea == 0, "al prender el ajuste en plena pelea lo escondió en el acto")
  pelear(false)
  REVISA(not lista:IsShown(), "prendido en pelea, al terminar no se escondió")
  N.PonerAjuste("qol.hideQuestTracker", false) RUN_TIMERS(1)
  InCombatLockdown = lock
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
