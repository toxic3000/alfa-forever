-- Prueba de la 1.8.7 (bolsas, mejora 10): la flecha verde de «esto te sirve» en lo que cae al saquear.
--   1. al abrir el botín, la pieza que te sirve trae su flecha; el material y el oro, no;
--   2. al llevarte la pieza (LOOT_SLOT_CLEARED) o cerrar el botín, la flecha se va; con gear.bagArrows apagado, ninguna.
-- Falla con la 1.8.6 (no había flechas en el botín).
PRUEBA_AREA("1.8.7 flechas botin")
dofile("tools/banco/equipo177.lua")
dofile("tools/banco/bolsas187.lua")
Q177.Objeto(4100, "INVTYPE_CHEST", 4, 2, 20, { ITEM_MOD_STRENGTH_SHORT = 9, ITEM_MOD_STAMINA_SHORT = 9 })
Q177.Objeto(4101, "", 7, 5, 1, {})
local BOTIN = { [1] = 4100, [2] = 4101, [3] = false } -- (la 3 es oro: sin enlace)
LOOTFRAME_NUMBUTTONS = 4
local LF = CreateFrame("Frame", "LootFrame", UIParent)
LF:SetSize(200, 200)
for i = 1, 4 do
  local b = CreateFrame("Button", "LootButton" .. i, LF)
  b:SetSize(37, 37)
  b:SetPoint("TOPLEFT", LF, "TOPLEFT", 10, -40 * i)
  b.slot = i
end
GetLootSlotLink = function(i) local id = BOTIN[i] return id and Q177.Enlace(id) or nil end
LF:Hide()
PRUEBA_ENTRAR()
local N = AlfaNucleo

local function flechas()
  local out = {}
  for i = 1, 4 do
    local b = _G["LootButton" .. i]
    local n = 0
    for _, r in ipairs({ b:GetRegions() }) do
      if r.GetObjectType and r:GetObjectType() == "Texture" and r:IsShown() and tostring(r:GetTexture() or ""):find("com%-subir") then n = n + 1 end
    end
    out[i] = n
  end
  return out
end

PASO("1. la pieza que te sirve trae su flecha", function()
  TIEMPO(40)
  LF:Show()
  FIRE_EVENT("LOOT_OPENED")
  TIEMPO(1)
  local f = flechas()
  print("BOTIN: " .. table.concat(f, ","))
  REVISA(f[1] == 1, "la pieza que te sirve no trae flecha")
  REVISA(f[2] == 0 and f[3] == 0, "el material o el oro traen flecha")
end)

PASO("2. al llevártela o cerrar, se va; apagado, ninguna", function()
  BOTIN[1] = false
  FIRE_EVENT("LOOT_SLOT_CLEARED", 1)
  TIEMPO(1)
  REVISA(flechas()[1] == 0, "la flecha se quedó tras llevarte la pieza")
  BOTIN[1] = 4100
  FIRE_EVENT("LOOT_SLOT_CHANGED", 1)
  TIEMPO(1)
  REVISA(flechas()[1] == 1, "la flecha no volvió con la pieza")
  N.Set("gear", "bagArrows", false)
  FIRE_EVENT("LOOT_OPENED")
  TIEMPO(1)
  local f = flechas()
  REVISA(f[1] + f[2] + f[3] + f[4] == 0, "con las flechas apagadas siguen saliendo: " .. table.concat(f, ","))
  N.Set("gear", "bagArrows", nil)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
