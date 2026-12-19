-- Prueba de la 1.8.7 (C2 y batería): la subasta con 200 objetos.
--
-- Lo peor que puede pasar en una casa de subastas: 200 subastas tuyas puestas (el tope del juego), 20 ya vendidas y
-- los precios de 200 objetos anotados. Se revisa que:
--   1. Alfa cuenta las 200 (antes se quedaba en 120: faltaban 80 en «Tus subastas», en el valor y en «Tienes N»).
--   2. La visita no manda mensajes de más a la subasta: una sola petición de tus subastas, nada de buscar ni publicar.
--   3. Nada se crea de más: ni un marco nuevo al leer, resumir y preguntar por cada objeto.
--   4. Leer y preguntar por los 200 objetos tarda poco (el juego no se traba al pasar el ratón por tus bolsas).
--   5. Sin errores y sin cuadros de aviso de sobra.
PRUEBA_AREA("1.8.7 la subasta con 200 objetos")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Co = NS_OF("Alfa_Comercio")
local Su = Co.Subastas

local BASE = 30000
local pedidas, mensajes = 0, 0
local MIAS = {}
C_AuctionHouse = C_AuctionHouse or {}
for _, f in ipairs({ "ReplicateItems", "GetNumReplicateItems", "GetReplicateItemInfo" }) do C_AuctionHouse[f] = C_AuctionHouse[f] or function() end end
C_AuctionHouse.QueryOwnedAuctions = function() pedidas = pedidas + 1 mensajes = mensajes + 1 end
for _, f in ipairs({ "SendBrowseQuery", "SendSearchQuery", "SendSellSearchQuery", "PostItem", "PostCommodity", "PlaceBid", "StartCommoditiesPurchase", "ConfirmCommoditiesPurchase" }) do
  C_AuctionHouse[f] = function() mensajes = mensajes + 1 end
end
C_AuctionHouse.GetOwnedAuctions = function() return MIAS end
C_AuctionHouse.GetItemKeyInfo = function(k) return { itemID = k and k.itemID, isCommodity = false } end

local ahora = time()
for i = 1, 200 do
  local id = BASE + i
  Co.Anotar(id, 1000 + i, 5, 1, ahora)
  MIAS[i] = { auctionID = i, itemKey = { itemID = id }, itemLink = "|Hitem:" .. id .. "|h[Cosa " .. i .. "]|h",
    status = (i % 10 == 0) and 1 or 0, quantity = 1 + (i % 3), timeLeftSeconds = (i % 10 == 0) and 0 or (3600 * (1 + i % 40)),
    buyoutAmount = 1200 + i }
end

local marcos = 0
local crear = CreateFrame
CreateFrame = function(...) marcos = marcos + 1 return crear(...) end

PASO("Alfa cuenta las 200 y no pide de más", function()
  FIRE_EVENT("AUCTION_HOUSE_SHOW")
  TIEMPO(2)
  FIRE_EVENT("OWNED_AUCTIONS_UPDATED")
  TIEMPO(1)
  local r = Su.Resumen()
  REVISA(r.activas + r.vendidas == 200, string.format("Alfa cuenta %d de las 200 subastas (%d activas, %d vendidas)", r.activas + r.vendidas, r.activas, r.vendidas))
  REVISA(r.vendidas == 20 and r.activas == 180, "20 vendidas y 180 activas")
  REVISA(pedidas <= 1, "se pidió la lista de tus subastas " .. pedidas .. " veces (una sola)")
  REVISA(mensajes <= 1, "la visita mandó " .. mensajes .. " mensajes a la subasta (uno solo)")
  print(string.format("KPI subasta 200: subastas contadas 120 -> %d; mensajes %d", r.activas + r.vendidas, mensajes))
end)

PASO("preguntar por cada objeto es rápido y no crea marcos", function()
  local t0, antes = os.clock(), marcos
  local suma = 0
  for i = 1, 200 do suma = suma + Su.EnSubasta(BASE + i) end
  Su.Resumen() Su.Todas()
  local ms = (os.clock() - t0) * 1000
  REVISA(suma == 180 + (function() local s = 0 for i = 1, 200 do if i % 10 ~= 0 then s = s + (1 + i % 3) - 1 end end return s end)(), "las cantidades en venta suman bien (" .. suma .. ")")
  REVISA(marcos == antes, (marcos - antes) .. " marcos nuevos al preguntar")
  REVISA(ms < 60, string.format("200 preguntas tardaron %.1f ms (tope 60)", ms))
  print(string.format("KPI subasta 200: 200 preguntas %.1f ms", ms))
end)

PASO("otra visita no vuelve a anunciar lo ya contado", function()
  local p = Su.PorCobrar()
  local n0 = p.n
  FIRE_EVENT("AUCTION_HOUSE_CLOSED")
  FIRE_EVENT("AUCTION_HOUSE_SHOW")
  TIEMPO(2)
  FIRE_EVENT("OWNED_AUCTIONS_UPDATED")
  TIEMPO(1)
  REVISA(Su.PorCobrar().n == n0, "las 20 vendidas se contaron otra vez (" .. Su.PorCobrar().n .. " en vez de " .. n0 .. ")")
  REVISA(pedidas <= 2 and mensajes <= 2, "dos visitas, " .. mensajes .. " mensajes")
end)

PASO("el ratón sigue siendo del jugador", function() CreateFrame = crear TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
