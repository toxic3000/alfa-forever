-- banco: BANCO_FIEL=1
-- docs/notas-1.5.9/retro-bugs.md, número 4: el segundo clic de «Hacer lugar» (solo mide)
PRUEBA_AREA("retro lugar")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local N = AlfaNucleo
RUN_TIMERS(10)
local M = NS_OF("Alfa_Comodidades")
local EB = M.EspacioBolsas
local calidad
NUM_BAG_SLOTS = 4
C_Container.GetContainerNumSlots = function(b) return b == 0 and 16 or 0 end
C_Container.GetContainerNumFreeSlots = function(b) return b == 0 and 1 or 0, 0 end
C_Container.GetContainerItemInfo = function(b, s) if b == 0 and s == 3 then return { itemID = 777777, quality = calidad, stackCount = 1, hasNoValue = true, hyperlink = "|Hitem:777777|h[Cosa]|h" } end end
C_Container.GetContainerItemQuestInfo = function() return { isQuestItem = false } end
local cursor = nil
C_Container.PickupContainerItem = function(b, s) cursor = { b, s } end
GetCursorInfo = function() if cursor then return "item" end end
CursorHasItem = function() return cursor ~= nil end
for _, caso in ipairs({ { 0, true }, { 1, false } }) do
  calidad = caso[1]
  cursor = nil
  AlfaBolsas.LoPrimero = function() return { id = 777777, nombre = "Cosa", cantidad = 1, valor = 0, tirar = true, chatarra = caso[2] }, "tirar" end
  EB.Repasar()
  local a = EB.Tocar()
  local b = EB.Tocar()
  print("RETRO calidad", calidad, "1er clic:", a, "2do clic:", b, "en el cursor:", tostring(cursor ~= nil))
end
PRUEBA_FIN()
