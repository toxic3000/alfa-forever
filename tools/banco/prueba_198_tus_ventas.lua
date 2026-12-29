-- Prueba de la 1.9.8 (3): Alfa reconoce lo que vendes.
--
-- La carta trae el nombre, no el número, y Alfa lo buscaba en tus bolsas, donde lo vendido ya no está: 166 de 248 ventas
-- sin reconocer.
--   T1 publicas, sale de tus bolsas, y al cobrar su carta la venta ya trae su objeto (y se compara con lo que Alfa decía);
--      también con el nombre con sufijo de una pieza, y por tus propias subastas aunque las publicaras sin Alfa
--   T2 lo que solo empieza igual no cuenta («Cuero» no es «Cuero ligero»), y dos objetos con el mismo nombre tampoco
--   T3 las de antes: se reconocen las de nombre inequívoco; las demás se quedan como estaban
--   T4 lo guardado tiene tope
--   T5 KPI: 100 ventas nuevas de 20 objetos, reconocidas el 95 % o más
PRUEBA_AREA("1.9.8 tus ventas")
dofile("tools/banco/subasta198.lua")
local cartas = {}
GetInboxNumItems = function() return #cartas, #cartas end
GetInboxHeaderInfo = function(i) local c = cartas[i] if not c then return nil end return "i", nil, "Casa de subastas", "Venta", c.dinero, 0, 30, 0, false, false, false, true, false end
GetInboxInvoiceInfo = function(i) local c = cartas[i] if not c then return nil end return "seller", c.n, "Alguien", c.c, c.c, 0, 0, 0, 0, 0, c.q end
JUGADOR({ bando = "Horda", raza = "Orc", clase = "WARRIOR", nivel = 39 })
PRUEBA_ENTRAR()
local Co = NS_OF("Alfa_Comercio")
local function cobrar(n, q, c)
  cartas = { { n = n, q = q, c = c, dinero = c } }
  FIRE_EVENT("MAIL_SHOW")
  Co.RevisarCarta(1)
  cartas = {}
  FIRE_EVENT("MAIL_INBOX_UPDATE")
  local l = Co.Semana(30).lista
  return l[1]
end

PASO("T1: lo que publicas se reconoce al cobrar", function()
  S198.Precio(2772, 400)
  S198.Bolsas({ { 2772, 5 } })
  S198.Abrir()
  S198.Publicar(2772, 5, 400)
  S198.Bolsas({})
  local m = cobrar("Mena de hierro", 5, 1900)
  REVISA(m and m.id == 2772, "la venta de lo que publicaste no se reconoce: " .. tostring(m and m.id))
  REVISA(m and m.v, "reconocida, no se compara con lo que Alfa decía")
  -- una pieza con sufijo: la carta trae el nombre entero
  C_AuctionHouse.PostItem({ id = 5001, link = "|cff1eff00|Hitem:5001::::::584:|h[Espaldares a rayas del mono]|h|r" }, 2, 1, nil, 5000)
  m = cobrar("Espaldares a rayas del mono", 1, 4750)
  REVISA(m and m.id == 5001, "la pieza con sufijo no se reconoce: " .. tostring(m and m.id))
  -- tus subastas de antes, leídas por Alfa
  S198.MIAS = { { auctionID = 9, itemKey = { itemID = 13057 }, itemLink = select(2, S198.Info(13057)), status = 0, quantity = 1, timeLeftSeconds = 9000, buyoutAmount = 15000 } }
  FIRE_EVENT("OWNED_AUCTIONS_UPDATED")
  TIEMPO(2)
  m = cobrar("Pico de sangre", 1, 14250)
  REVISA(m and m.id == 13057, "lo de «tus subastas» no se reconoce: " .. tostring(m and m.id))
  S198.Cerrar()
end)

PASO("T2: con duda, no se adivina", function()
  S198.Bolsas({ { 2318, 5 } }) -- Cuero ligero
  local m = cobrar("Cuero", 4, 5700)
  REVISA(m and m.id == nil, "«Cuero» se anotó como otro objeto: " .. tostring(m and m.id))
  local Tv = Co.TusVentas
  if not REVISA(Tv, "no se guarda qué fue lo que publicaste") then return end
  Tv.Aprender("Libranza", 8001) Tv.Aprender("Libranza", 8002)
  m = cobrar("Libranza", 1, 900)
  REVISA(m and m.id == nil, "dos objetos con el mismo nombre y eligió uno: " .. tostring(m and m.id))
  S198.Bolsas({})
end)
local Tv = Co.TusVentas
if not Tv then return PRUEBA_FIN() end

PASO("T3: las ventas de antes", function()
  local l = Co.Movimientos()
  for i = #l, 1, -1 do l[i] = nil end
  local t = Co.Ahora()
  local function vieja(n, id) l[#l + 1] = { t = t - 5 * 86400, k = "v", n = n, id = id, q = 10, c = 1000 } end
  vieja("Paño de seda") vieja("Paño de seda", 4306) vieja("Piedra pesada") vieja("Cosa sin rastro") vieja("Libranza")
  Co.Reino().mio = { [2838] = { 300, t } } -- a la piedra le pusiste precio
  Tv.Recuperar()
  REVISA(l[1].id == 4306, "otra venta con el mismo nombre ya decía qué era")
  REVISA(l[3].id == 2838, "le pusiste precio a la piedra y su venta sigue sin reconocer")
  REVISA(l[4].id == nil and l[5].id == nil, "se inventó el objeto de una venta sin rastro o con dos posibles")
  local con, total = Tv.Cuenta()
  REVISA(con == 3 and total == 5, "la cuenta no cuadra: " .. con .. " de " .. total)
end)

PASO("T4: con tope", function()
  for i = 1, 400 do
    if i % 50 == 0 then NOW = NOW + 60 end
    Tv.Aprender("Cosa " .. i, 20000 + i)
  end
  local n = 0
  for _ in pairs(Co.Datos().nombres) do n = n + 1 end
  REVISA(n == Tv.TOPE and n <= 300, "guarda " .. n .. " nombres")
end)

PASO("T5: cien ventas nuevas", function()
  for i = 1, 20 do S198.OBJ[990100 + i] = { "Hierba " .. i, 50, 7, 20, 1 } end
  local bien = 0
  for v = 1, 100 do
    local id = 990101 + v % 20
    C_AuctionHouse.PostCommodity({ id = id }, 2, 5, 300)
    local m = cobrar(S198.OBJ[id][1], 5, 1400 + v)
    if m and m.id == id then bien = bien + 1 end
  end
  print("MEDIDA VENTAS NUEVAS RECONOCIDAS " .. bien .. " de 100")
  REVISA(bien >= 95, "solo reconoce " .. bien .. " de 100")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
