-- Ayuda de las pruebas prueba_198_{visita,monton,tus_ventas,siempre}.lua (1.9.8): una subasta, un buzón y unas bolsas de mentira.
--   S198.Bolsas({ { id, cuántos [, ligado] }, ... })   lo que llevas (bolsa 0); avisa como el juego
--   S198.Precio(id, cobre [, cantidad])                el más bajo visto (sin escalera: ese es el sugerido)
--   S198.Abrir() / S198.Cerrar()                       la casa de subastas, con su pestaña de vender vacía
--   S198.Poner(id | nil)                               lo que hay puesto en la pestaña de vender
--   S198.Publicar(id, cuántos, cobre [, falla])        tu clic en publicar: el juego llama a PostCommodity; si no falla, salen de tus bolsas
--   S198.Textos(marco) -> lo que se lee en él, junto
-- Va después de PRUEBA_AREA y antes de PRUEBA_ENTRAR.
-- (en el banco los temporizadores corren al final de cada TIEMPO: lo que va de uno a una tarea por partes pide varios)
function RATO198() for _ = 1, 4 do TIEMPO(1) end end
S198 = { bolsa = {}, puesto = nil }
-- nombre, venta al comerciante, clase, pila, calidad (los precios de comerciante son de esta prueba, no del juego)
S198.OBJ = {
  [4306] = { "Paño de seda", 150, 7, 20, 1 },
  [2589] = { "Paño de lino", 13, 7, 20, 1 },
  [2772] = { "Mena de hierro", 100, 7, 20, 1 },
  [2838] = { "Piedra pesada", 60, 7, 20, 1 },
  [4234] = { "Cuero pesado", 150, 7, 20, 1 },
  [2318] = { "Cuero ligero", 15, 7, 20, 1 },
  [13057] = { "Pico de sangre", 2000, 2, 1, 3 },
  [1710] = { "Poción de sanación superior", 200, 0, 5, 1 },
  [5000] = { "Colgante viejo", 100, 4, 1, 1 },
  [5001] = { "Espaldares a rayas", 900, 4, 1, 2 },
}
local function idDe(x) return type(x) == "number" and x or tonumber(tostring(x):match("item:(%d+)") or tostring(x):match("^(%d+)$")) end
local function info(x)
  local id = idDe(x)
  local o = id and S198.OBJ[id]
  if not o then return nil end
  return o[1], "|cffffffff|Hitem:" .. id .. "::::::::|h[" .. o[1] .. "]|h|r", o[5], 30, 1, "Varios", "Varios", o[4], "", 134400, o[2], o[3], 0, 0
end
S198.Info = info
C_Item.GetItemInfo, GetItemInfo = info, info
-- (el juego solo reconoce por su nombre lo que llevas encima)
C_Item.GetItemInfoInstant = function(x)
  local id = idDe(x)
  if id then return id, "Varios", "Varios", "", 134400, S198.OBJ[id] and S198.OBJ[id][3] or 7, 0 end
  return nil
end
GetItemInfoInstant = C_Item.GetItemInfoInstant
C_Item.GetItemID = function(loc) return loc and loc.id end
C_Item.DoesItemExist = function(loc) return loc ~= nil and loc.id ~= nil end
C_Item.GetItemLink = function(loc) return loc and (loc.link or select(2, info(loc.id))) end
C_Item.GetItemCount = function(id) local n = 0 for _, c in pairs(S198.bolsa) do if c.itemID == id then n = n + c.stackCount end end return n end
for k, v in pairs({
  GetContainerNumSlots = function(b) return b == 0 and 16 or 0 end,
  GetContainerNumFreeSlots = function(b) if b ~= 0 then return 0, 0 end local n = 0 for s = 1, 16 do if not S198.bolsa[s] then n = n + 1 end end return n, 0 end,
  GetContainerItemInfo = function(b, s) return b == 0 and S198.bolsa[s] or nil end,
  GetContainerItemQuestInfo = function() return { isQuestItem = false } end,
  GetContainerItemLink = function(b, s) return b == 0 and S198.bolsa[s] and S198.bolsa[s].hyperlink or nil end,
  GetContainerItemID = function(b, s) return b == 0 and S198.bolsa[s] and S198.bolsa[s].itemID or nil end,
}) do C_Container[k] = v end
C_AuctionHouse = C_AuctionHouse or {}
C_AuctionHouse.PostItem = function() end
C_AuctionHouse.PostCommodity = function() end
C_AuctionHouse.QueryOwnedAuctions = function() end
S198.MIAS = {}
C_AuctionHouse.GetOwnedAuctions = function() return S198.MIAS end

function S198.Bolsas(l)
  S198.bolsa = {}
  for s, e in ipairs(l) do
    S198.bolsa[s] = { itemID = e[1], stackCount = e[2], quality = S198.OBJ[e[1]][5], hyperlink = select(2, info(e[1])), isBound = e[3] or false, hasNoValue = false, iconFileID = 134400 }
  end
  FIRE_EVENT("BAG_UPDATE", 0)
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  RATO198()
end
function S198.Precio(id, cobre, cantidad)
  local C = NS_OF("Alfa_Comercio")
  local r = C.Reino()
  r.p[id], r.h[id] = nil, nil
  C.Anotar(id, cobre, cantidad or 30, 1)
end
local function ventana()
  if S198.ventana then return end
  S198.ventana = true
  local AH = CreateFrame("Frame", "AuctionHouseFrame", UIParent)
  AH:SetSize(800, 538) AH:SetPoint("CENTER")
  AH.CommoditiesSellFrame = CreateFrame("Frame", nil, AH)
  AH.ItemSellFrame = CreateFrame("Frame", nil, AH)
  AH.ItemSellFrame:Hide()
  function AH.CommoditiesSellFrame:GetItem() return S198.puesto end
  function AH.CommoditiesSellFrame:GetUnitPrice() return 100 end
end
function S198.Abrir() ventana() AuctionHouseFrame:Show() FIRE_EVENT("AUCTION_HOUSE_SHOW") RATO198() end
function S198.Cerrar() FIRE_EVENT("AUCTION_HOUSE_CLOSED") AuctionHouseFrame:Hide() TIEMPO(2) end
function S198.Poner(id) S198.puesto = id and { id = id } or nil TIEMPO(2) end
function S198.Publicar(id, n, cobre, falla)
  S198.Poner(id)
  C_AuctionHouse.PostCommodity(S198.puesto, 2, n, cobre)
  S198.Poner(nil)
  if falla then return end
  for s, c in pairs(S198.bolsa) do
    if c.itemID == id and n > 0 then
      local q = math.min(n, c.stackCount)
      n, c.stackCount = n - q, c.stackCount - q
      if c.stackCount == 0 then S198.bolsa[s] = nil end
    end
  end
  FIRE_EVENT("BAG_UPDATE", 0)
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  RATO198()
end
function S198.Textos(f)
  local out = {}
  local function mira(x)
    if not (x and x.IsShown and x:IsShown()) then return end
    for _, r in ipairs({ x:GetRegions() }) do
      if r.GetText and r:IsShown() then out[#out + 1] = tostring(r:GetText() or "") end
    end
    for _, h in ipairs({ x:GetChildren() }) do mira(h) end
  end
  mira(f)
  return table.concat(out, "\n")
end
