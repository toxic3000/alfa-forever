-- Prueba de la 1.8.7 (C10, C11, C12): lo útil de «Vender y subastar», «Pescar» y «Juntar», en la ventana donde se usa.
--
-- El autor nunca abrió esas tres páginas. Lo útil de cada una sale donde el juego lo necesita:
--   C10  la subasta: lo que te queda por pieza tras la comisión, y el aviso si el comerciante da más.
--   C11  la caña: el aviso de lo que sacaste dice lo que vale.
--   C12  el mapa: el cuadro de un nodo dice lo que vale lo que da.
PRUEBA_AREA("1.8.7 en su ventana")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Co = NS_OF("Alfa_Comercio")
local Pe = NS_OF("Alfa_Pesca")
local Rc = NS_OF("Alfa_Recoleccion")
local Ve = Co.Vender
local A = Alfa

local ID = 2772
local enVenta, precio = nil, nil
local infoReal = Co.InfoObjeto
local venta = 100

C_Item.GetItemID = function(loc) return loc and loc.id end
C_Item.DoesItemExist = function(loc) return loc ~= nil end

PASO("C10: la subasta dice lo que te queda y avisa si el comerciante da más", function()
  C_AuctionHouse = C_AuctionHouse or {}
  C_AuctionHouse.ReplicateItems = C_AuctionHouse.ReplicateItems or function() end
  C_AuctionHouse.GetNumReplicateItems = C_AuctionHouse.GetNumReplicateItems or function() return 0 end
  C_AuctionHouse.GetReplicateItemInfo = C_AuctionHouse.GetReplicateItemInfo or function() return nil end
  local AH = CreateFrame("Frame", "AuctionHouseFrame", UIParent)
  AH:SetSize(800, 540)
  AH:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 10, -80)
  AH.CommoditiesSellFrame = CreateFrame("Frame", nil, AH)
  AH.ItemSellFrame = CreateFrame("Frame", nil, AH)
  AH.ItemSellFrame:Hide()
  function AH.CommoditiesSellFrame:GetItem() return enVenta end
  function AH.CommoditiesSellFrame:GetUnitPrice() return precio end
  Co.InfoObjeto = function(id) if id == ID then return { venta = venta, nivel = 1, calidad = 1, clase = 7 } end return infoReal(id) end
  local r = Co.Reino()
  Co.Anotar(ID, 1000, 10, 1, time(), r)
  FIRE_EVENT("AUCTION_HOUSE_SHOW")
  RUN_TIMERS(3)
  enVenta, precio = { id = ID }, 1000
  RUN_TIMERS(3)
  local e = Ve.Estado()
  local esperado = Co.NetoSubasta(1000)
  REVISA(e and e.neto == esperado, "el neto no es el de la comisión: " .. tostring(e and e.neto) .. " (esperaba " .. tostring(esperado) .. ")")
  local p = Ve.Panel()
  REVISA(p and p.Neto and p.Neto:IsShown() and tostring(p.Neto:GetText()):find("te quedan unos", 1, true), "el panel no dice lo que te queda: " .. tostring(p and p.Neto and p.Neto:GetText()))
  venta = 5000
  precio = 1001
  RUN_TIMERS(3)
  p = Ve.Panel()
  REVISA(tostring(p.Neto:GetText()):find("Ojo: el comerciante te da", 1, true), "con el comerciante pagando más no avisa: " .. tostring(p.Neto:GetText()))
  print("KPI C10: el panel de vender dice lo que te queda: 0 -> 1 línea (y avisa si el comerciante paga más)")
  FIRE_EVENT("AUCTION_HOUSE_CLOSED")
  RUN_TIMERS(2)
  Co.InfoObjeto = infoReal
end)

PASO("C11: lo que sacaste con la caña dice lo que vale", function()
  local PEZ = 6291
  Co.Anotar(PEZ, 700, 10, 1, time())
  Pe.MostrarCaptura({ { id = PEZ, nombre = "Pez de prueba", cantidad = 3, calidad = 1, icono = 134400 } }, nil)
  local t = rawget(_G, "AlfaPescaCaptura")
  REVISA(t and t.Texto, "no hay aviso de captura")
  local txt = t and tostring(t.Texto:GetText()) or ""
  REVISA(txt:find("vale ~", 1, true), "el aviso de la captura no dice lo que vale: " .. txt)
  print("KPI C11: aviso de captura -> " .. txt)
end)

PASO("C12: el cuadro de un nodo dice lo que vale lo que da", function()
  local P, R = Rc.P, Rc.R
  local g = Rc.porClave.tin_vein
  local gr = Rc.GRUPOS[g]
  REVISA(gr and gr.item, "el estaño no tiene objeto en el catálogo")
  if not (gr and gr.item) then return end
  Co.Anotar(gr.item, 900, 10, 1, time())
  local j = R.Registrar(g, 1437, 0.5123, 0.4321, 1732)
  local f = CreateFrame("Frame", nil, UIParent)
  P.Construir(f)
  local lineas = {}
  local add = GameTooltip.AddLine
  GameTooltip.AddLine = function(self, t, ...) lineas[#lineas + 1] = tostring(t) return add(self, t, ...) end
  P.Info(f, R.Indice(1437), j)
  GameTooltip.AddLine = add
  local todo = table.concat(lineas, " | ")
  REVISA(todo:find("vale unos", 1, true), "el cuadro del nodo no dice lo que vale: " .. todo)
  print("KPI C12: cuadro del nodo -> " .. todo)
  f:Hide()
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
