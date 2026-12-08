-- banco: BANCO_FIEL=1
-- 1.5.9 (bugs, nº 4): el botón de hacer lugar en tus bolsas. El segundo clic siempre hace algo (te
-- pone el objeto en el cursor o te dice por qué no). Antes, si lo que proponía no era gris, nada.
PRUEBA_AREA("hacer lugar")
JUGADOR_TOXIC()
local calidad, cursor, pelea = 0, nil, false
NUM_BAG_SLOTS = 4
C_Container.GetContainerNumSlots = function(b) return b == 0 and 16 or 0 end
C_Container.GetContainerNumFreeSlots = function(b) return b == 0 and 1 or 0, 0 end
C_Container.GetContainerItemInfo = function(b, s)
  if b == 0 and s == 3 and not cursor then return { itemID = 777777, quality = calidad, stackCount = 1, hasNoValue = true, hyperlink = "|cffffffff|Hitem:777777::::::|h[Cosa]|h|r" } end
end
C_Container.GetContainerItemQuestInfo = function() return { isQuestItem = false } end
C_Container.PickupContainerItem = function(b, s) cursor = "item" end
GetCursorInfo = function() return cursor end
CursorHasItem = function() return cursor ~= nil end
PRUEBA_ENTRAR()
local N = AlfaNucleo
RUN_TIMERS(10)
local dijo = {}
N.Imprimir = function(t) dijo[#dijo + 1] = tostring(t) end

local function clic()
  local b = rawget(_G, "AlfaBagButton")
  if not REVISA(b ~= nil, "no salió el botón") then return end
  FIRE(b, "PostClick", "LeftButton", false)
end

PASO("gris o no, el segundo clic te lo pone en el cursor", function()
  for _, c in ipairs({ 0, 1, 2 }) do
    calidad, cursor, dijo = c, nil, {}
    AlfaBolsas.LoPrimero = function() return { id = 777777, nombre = "Cosa", cantidad = 1, valor = 0, tirar = true, chatarra = c == 0 }, "tirar" end
    FIRE_EVENT("BAG_UPDATE_DELAYED")
    RUN_TIMERS(1)
    clic()
    REVISA(cursor == nil, "calidad " .. c .. ": el primer clic ya lo tomó")
    clic()
    REVISA(cursor == "item" and #dijo == 1, "calidad " .. c .. ": el segundo clic no hizo nada (" .. #dijo .. " mensajes)")
    cursor = nil
    RUN_TIMERS(10)
  end
end)

PASO("si no se puede, te dice por qué", function()
  calidad, cursor, dijo = 1, nil, {}
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  RUN_TIMERS(1)
  clic()
  GetCursorInfo = function() return "spell" end -- traes otra cosa en el cursor
  clic()
  REVISA(cursor == nil and #dijo == 1, "con otra cosa en el cursor no dijo nada")
  GetCursorInfo = function() return cursor end
  RUN_TIMERS(10)
  dijo = {}
  clic()
  InCombatLockdown = function() return pelea end
  pelea = true
  clic()
  REVISA(cursor == nil and #dijo == 1, "en la pelea no dijo nada")
  pelea = false
end)

PRUEBA_FIN()
