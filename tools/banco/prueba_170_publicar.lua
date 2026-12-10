-- Prueba de la 1.7.0 (E8): un precio realista para publicar.
--
-- Antes el precio sugerido era el más bajo visto, aunque fuera una sola subasta a la mitad de lo que
-- piden las demás. Aquí, con las subastas más baratas que viste (la escalera):
--   1. Una o dos subastas sueltas y muy baratas no cuentan: se dice el precio de las demás, y lo explica.
--   2. Si lo barato es mucho (no suelto), sí cuenta; y sin escalera, el más bajo, como antes.
--   3. Con mucho a la venta, lo avisa; y dice si va subiendo o bajando (14 días).
--   4. En ninguna parte de Alfa dice que algo «se vende rápido» (no lo sabe).
--   5. El KPI: lo que volvió sin venderse, leído de la carta del juego al tomar su objeto.
PRUEBA_AREA("1.7.0 publicar")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local CoM = NS_OF("Alfa_Comercio")
local Ve = CoM.Vender
local ID = 2589
C_Item.GetItemInfo = function(x)
  local id = type(x) == "number" and x or tonumber(tostring(x):match("item:(%d+)"))
  return "Lino", "|cffffffff|Hitem:" .. tostring(id) .. "::::::::|h[Lino]|h|r", 1, 5, 1, "Tela", "Tela", 20, "", 134400, 13, 7, 5, 0
end
GetItemInfo = C_Item.GetItemInfo
local r = CoM.Reino()
local function precio(escalera, cantidad)
  r.p[ID], r.h[ID] = nil, nil
  CoM.Anotar(ID, escalera[1] and escalera[1][1] or 100, cantidad or 30, 1)
  CoM.AnotarEscalera(ID, escalera)
end
local AH = CreateFrame("Frame", "AuctionHouseFrame", UIParent)
AH:SetSize(800, 538) AH:SetPoint("CENTER")
AH.CommoditiesSellFrame = CreateFrame("Frame", nil, AH)
AH.ItemSellFrame = CreateFrame("Frame", nil, AH)
AH.ItemSellFrame:Hide()
local enVenta, puesto = { id = ID }, 100
function AH.CommoditiesSellFrame:GetItem() return enVenta end
function AH.CommoditiesSellFrame:GetUnitPrice() return puesto end
C_Item.GetItemID = function(loc) return loc and loc.id end
C_Item.DoesItemExist = function(loc) return loc ~= nil end

PASO("una subasta suelta y muy barata no manda", function()
  precio({ { 40, 1 }, { 100, 20 }, { 102, 40 }, { 110, 20 } })
  FIRE_EVENT("AUCTION_HOUSE_SHOW")
  RUN_TIMERS(3)
  local e = Ve.Leer()
  if not REVISA(e, "el panel no lee lo que tienes en venta") then return end
  print("PRUEBA: más bajo 40 (1 suelta), las demás desde 100: sugiere " .. tostring(e.sugerido))
  REVISA(e.sugerido == 100, "sugiere el precio de una subasta suelta: " .. tostring(e.sugerido))
  RUN_TIMERS(2)
  local p = Ve.Panel()
  local d = p and p.Detalle:GetText() or ""
  print("PRUEBA: «" .. tostring(d) .. "»")
  REVISA(p and p:IsShown() and d:find("Sin contar 1", 1, true), "el panel no explica lo que no contó: " .. d)
  -- Con tu precio en 40 (siguiendo a la suelta), avisa que vas bajo.
  puesto = 40
  RUN_TIMERS(2)
  REVISA(Ve.Leer().bajo, "siguiendo a la suelta no avisa que tu precio queda bajo")
  puesto = 100
end)

PASO("dos sueltas tampoco; mucho barato, sí", function()
  precio({ { 30, 1 }, { 35, 2 }, { 100, 20 }, { 105, 40 } })
  REVISA(Ve.Leer().sugerido == 100, "con dos sueltas sugiere " .. tostring(Ve.Leer().sugerido))
  precio({ { 40, 60 }, { 100, 20 }, { 102, 40 } })
  REVISA(Ve.Leer().sugerido == 40, "con 60 baratas (no sueltas) debía sugerir 40, dice " .. tostring(Ve.Leer().sugerido))
  precio({ { 95, 1 }, { 100, 20 }, { 102, 40 } })
  REVISA(Ve.Leer().sugerido == 95, "un poco más barata sí cuenta: dice " .. tostring(Ve.Leer().sugerido))
  precio({ { 40, 1 } })
  REVISA(Ve.Leer().sugerido == 40, "sin más subastas que mirar, el más bajo, como antes")
end)

PASO("con mucho a la venta, avisa; con poco, no", function()
  precio({ { 100, 20 }, { 102, 40 }, { 110, 20 } }, 800)
  RUN_TIMERS(2)
  local e = Ve.Leer()
  REVISA(e.mucho == 800, "con 800 a la venta (pilas de 20) no avisa: " .. tostring(e.mucho))
  local p = Ve.Panel()
  print("PRUEBA: «" .. tostring(p and p.Mucho and p.Mucho:GetText()) .. "»")
  REVISA(p and p.Mucho and p.Mucho:IsShown() and p.Mucho:GetText():find("800", 1, true), "el panel no dice cuánto hay")
  precio({ { 100, 20 }, { 102, 40 }, { 110, 20 } }, 90)
  REVISA(Ve.Leer().mucho == nil, "con 90 a la venta avisa de más")
  FIRE_EVENT("AUCTION_HOUSE_CLOSED")
  RUN_TIMERS(2)
end)

PASO("nunca dice que algo se vende rápido", function()
  for clave in pairs(CoM.EN or {}) do
    REVISA(not tostring(clave):lower():find("se vende r", 1, true), "un texto dice: " .. tostring(clave))
  end
end)

PASO("el KPI: cuántas volvieron sin venderse", function()
  local cartas = {
    { asunto = "Subasta vencida: Lino (20)" },
    { asunto = "Subasta vencida: Espada corta" },
    { asunto = "Subasta cancelada: Lino (5)" },
    { asunto = "Hola" },
  }
  AUCTION_EXPIRED_MAIL_SUBJECT = "Subasta vencida: %s"
  GetInboxNumItems = function() return #cartas, #cartas end
  GetInboxHeaderInfo = function(i) local c = cartas[i] return 1, 1, "Casa de subastas", c and c.asunto, 0, 0, 29, 1, false, false, false, false, nil end
  GetInboxInvoiceInfo = function() return nil end
  local antes = CoM.Devueltas and CoM.Devueltas(30) or nil
  if not REVISA(antes, "no se mide cuántas vuelven sin venderse") then return end
  FIRE_EVENT("MAIL_SHOW")
  for i = 1, #cartas do CoM.RevisarCarta(i) end
  CoM.RevisarCarta(1) -- el segundo clic en la misma carta no suma
  CoM.AnotarMovimiento("v", "Lino", 20, 500, ID)
  CoM.AnotarMovimiento("v", "Lino", 20, 500, ID)
  local d = CoM.Devueltas(30)
  print(string.format("PRUEBA: en 30 días: %d volvieron, %d ventas (%.0f %%)", d.vencidas, d.ventas, (d.parte or 0) * 100))
  REVISA(d.vencidas - antes.vencidas == 2, "cuenta " .. (d.vencidas - antes.vencidas) .. " de 2 vencidas")
  REVISA(math.abs(d.parte - 0.5) < 1e-6, "la parte que vuelve no es 2 de 4")
  local s = CoM.Semana(7)
  for _, m in ipairs(s.lista) do REVISA(m.k ~= "x", "lo que volvió sale en la lista de ventas y compras") end
end)

PRUEBA_FIN()
