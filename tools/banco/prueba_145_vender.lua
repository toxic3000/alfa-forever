-- Prueba de la 1.4.5 (mejora 21 del plan 1.4.4): el panel «Precio sugerido»
-- (Alfa_Comercio/Vender.lua) no se sale de la pantalla en un monitor chico.
-- Antes se pegaba siempre por fuera a la derecha de la subasta; con la subasta
-- a la derecha de una pantalla de 1024 quedaba fuera.
PRUEBA_AREA("1.4.5 precio sugerido")
PRUEBA_ENTRAR()
local Co = NS_OF("Alfa_Comercio")
local HIERRO = 3575

local function abrir(x)
  local AH = rawget(_G, "AuctionHouseFrame") or CreateFrame("Frame", "AuctionHouseFrame", UIParent)
  AH:ClearAllPoints()
  AH:SetSize(800, 540)
  AH:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x, -80)
  AH.CommoditiesSellFrame = AH.CommoditiesSellFrame or CreateFrame("Frame", nil, AH)
  AH.ItemSellFrame = AH.ItemSellFrame or CreateFrame("Frame", nil, AH)
  AH.ItemSellFrame:Hide()
  AH:Show()
  AH.CommoditiesSellFrame:Show()
  function AH.CommoditiesSellFrame:GetItem() return { id = HIERRO } end
  function AH.CommoditiesSellFrame:GetUnitPrice() return 1150 end
  C_Item.GetItemID = C_Item.GetItemID or function(loc) return loc and loc.id end
  C_Item.DoesItemExist = C_Item.DoesItemExist or function(loc) return loc ~= nil end
  FIRE_EVENT("AUCTION_HOUSE_SHOW")
  RUN_TIMERS(3)
  return AH
end

local function cerrar(AH)
  FIRE_EVENT("AUCTION_HOUSE_CLOSED")
  RUN_TIMERS(2)
  AH:Hide()
end

PASO("en una pantalla de 1024, con la subasta a la derecha, el panel cabe", function()
  local Ve = Co.Vender
  REVISA(Ve ~= nil, "no encuentro Comercio/Vender.lua") if not Ve then return end
  PANTALLA_SIMULADA(1024, 768)
  local AH = abrir(220)
  local p = Ve.Panel()
  REVISA(p and p:IsShown(), "no salió el panel de precio sugerido")
  if p and p:IsShown() then
    local l, r = p:GetLeft() or 0, p:GetRight() or 0
    REVISA(r <= 1024 + 0.5 and l >= -0.5, ("el panel se sale de la pantalla: de %d a %d (pantalla de 1024)"):format(l, r))
  end
  cerrar(AH)
end)

PASO("con lugar a la derecha sigue a la derecha, como siempre", function()
  local Ve = Co.Vender
  if not Ve then return end
  PANTALLA_SIMULADA(1920, 1080)
  local AH = abrir(10)
  local p = Ve.Panel()
  REVISA(p and p:IsShown() and (p:GetLeft() or 0) >= (AH:GetRight() or 0), "con lugar, el panel no va a la derecha de la subasta")
  cerrar(AH)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
