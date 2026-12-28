-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.4 (3): tu oro de verdad.
--
-- La carta de una venta trae la puja menos la comisión MÁS el depósito que vuelve. Alfa esperaba solo lo primero, así que el
-- dinero nunca cabía en lo esperado y la venta acababa en «correo»; y con varias cartas seguidas cada una borraba la espera
-- de la anterior. En la cuenta de Toxic, 459 057 de cobre en 248 ventas de 30 días que «Oro de hoy» no vio.
--   V1 una venta: lo que te quedó es «subasta»; el depósito, aparte; nada es «ganado»
--   V2 tres cartas pedidas seguidas (dos ventas y el oro de tu otro personaje) y el dinero llega después, por separado
--   V3 lo mismo, y el dinero llega todo junto en un solo cambio
--   V4 «Tomar todo» de Alfa con cinco cartas, y la última llega con el buzón ya cerrado
--   V5 «Oro de hoy» lo dice por separado, la meta de la montura lo suma (y lo que compras no la baja) y el oro de tu otro
--      personaje no cuenta en ningún lado; tus bolsas y la sesión guardada también lo llevan
--   V6 «Listo para el 40»: tus ventas entran en tu ritmo
--   V8 el depósito no cuenta ni al pagarlo ni al volver: pagado hoy, o pagado otro día y devuelto hoy
--   V9 «por cobrar» se acaba al cobrar (el día del 40 mandaba a un buzón vacío); lo que dejas en el buzón sigue contando
--   V7 /alfa confirmar lo marca solo, con lo que decían las cartas y lo que contó
-- El buzón es como el del juego: pedir el dinero no lo trae; llega un rato después (LLEGA) y la carta se borra entonces.
local dinero = 380000 -- 38 de oro
local MIAS = {}
C_AuctionHouse = C_AuctionHouse or {}
C_AuctionHouse.PostItem = function() end
C_AuctionHouse.PostCommodity = function() end
C_AuctionHouse.QueryOwnedAuctions = function() end
C_AuctionHouse.GetOwnedAuctions = function() return MIAS end
GetMoney = function() return dinero end
local cartas, pedidas = {}, {}
local function venta(puja, deposito) -- comisión del 5 %
  local com = math.floor(puja * 0.05)
  return { tipo = "seller", objeto = "Mena de hierro", puja = puja, deposito = deposito, comision = com, dinero = puja - com + deposito }
end
local function deOtro(c) return { dinero = c } end
GetInboxNumItems = function() return #cartas, #cartas end
GetInboxHeaderInfo = function(i)
  local c = cartas[i]
  if not c then return nil end
  return "icono", nil, c.tipo and "Casa de subastas" or "Otrito", c.tipo and "Subasta exitosa" or "Oro", c.dinero, 0, 30, 0, false, false, false, true, false
end
GetInboxInvoiceInfo = function(i)
  local c = cartas[i]
  if not (c and c.tipo) then return nil end
  return c.tipo, c.objeto, "Alguien", c.puja, c.puja, c.deposito, c.comision, 0, 0, 0, 5
end
HasInboxItem = function() return false end
GetInboxItem = function() return nil end
CheckInbox = function() end
TakeInboxItem = function() end
AutoLootMailItem = function(i) if cartas[i] then pedidas[#pedidas + 1] = cartas[i] end end
TakeInboxMoney = function(i) local c = cartas[i] if c and c.dinero > 0 then pedidas[#pedidas + 1] = c end end
-- Llega el dinero de lo pedido: de una en una o todo junto.
local function LLEGA(junto)
  local l = pedidas
  pedidas = {}
  for _, c in ipairs(l) do
    dinero = dinero + c.dinero
    c.dinero = 0
    if not junto then FIRE_EVENT("PLAYER_MONEY") end
  end
  if junto then FIRE_EVENT("PLAYER_MONEY") end
  for i = #cartas, 1, -1 do if cartas[i].dinero == 0 then table.remove(cartas, i) end end
  FIRE_EVENT("MAIL_INBOX_UPDATE")
end
local function abrirBuzon(l) cartas = l FIRE_EVENT("MAIL_SHOW") FIRE_EVENT("MAIL_INBOX_UPDATE") TIEMPO(1) end

PRUEBA_AREA("1.9.4 oro de la subasta")
JUGADOR({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = 38 })
PRUEBA_ENTRAR()
local N = AlfaNucleo
local In, Co, Bo, Ru = NS_OF("Alfa_Inicio"), NS_OF("Alfa_Comercio"), NS_OF("Alfa_Bolsas"), NS_OF("Alfa_Rutas")
local S, Sh = In.Sesion, N.SuHora
local format = string.format
-- (en el banco los addons cargan antes que este buzón: se enganchan aquí las mismas dos funciones que engancha Semana.lua)
for _, f in ipairs({ "TakeInboxMoney", "AutoLootMailItem" }) do hooksecurefunc(f, function(i) Co.RevisarCarta(i) end) end
N.Oro.Leer()

local function foto()
  local e = S.Estado()
  local g = e.gana or {}
  return { ganado = e.ganado, subasta = g.subasta or 0, deposito = g.deposito or 0, correo = g.correo or 0 }
end
local function espero(que, a, quiero)
  local b = foto()
  for _, k in ipairs({ "ganado", "subasta", "deposito", "correo" }) do
    local d = b[k] - a[k]
    REVISA(d == (quiero[k] or 0), format("%s: «%s» contó %d (son %d)", que, k, d, quiero[k] or 0))
  end
end
local total, deMas = 0, 0 -- lo que debe llevar el día

PASO("V1: una venta", function()
  local a = foto()
  abrirBuzon({ venta(50000, 600) })
  TakeInboxMoney(1) TakeInboxMoney(1)
  pedidas[2] = nil -- (dos clics: el servidor da una vez)
  TIEMPO(0.5) LLEGA()
  espero("una venta", a, { subasta = 47500, deposito = 600 })
  total = total + 47500
  FIRE_EVENT("MAIL_CLOSED") TIEMPO(5)
end)

PASO("V2: tres cartas seguidas, y el dinero llega después", function()
  local a = foto()
  abrirBuzon({ venta(20000, 300), deOtro(100000), venta(8000, 100) })
  TakeInboxMoney(3) TakeInboxMoney(2) TakeInboxMoney(1)
  TIEMPO(1) LLEGA()
  espero("tres seguidas", a, { subasta = 19000 + 7600, deposito = 400, correo = 100000 })
  total = total + 26600 deMas = deMas + 100000
  FIRE_EVENT("MAIL_CLOSED") TIEMPO(5)
end)

PASO("V3: tres cartas y todo el dinero junto", function()
  local a = foto()
  abrirBuzon({ venta(20000, 300), deOtro(30000), venta(8000, 100) })
  for i = 3, 1, -1 do AutoLootMailItem(i) end
  TIEMPO(1) LLEGA(true)
  espero("todo junto", a, { subasta = 26600, deposito = 400, correo = 30000 })
  total = total + 26600 deMas = deMas + 30000
  FIRE_EVENT("MAIL_CLOSED") TIEMPO(5)
end)

PASO("V4: «Tomar todo», y la última con el buzón cerrado", function()
  local a = foto()
  abrirBuzon({ venta(10000, 50), venta(10000, 50), deOtro(5000), venta(4000, 0), venta(6000, 20) })
  REVISA(Co.Buzon.Tomar(), "«Tomar todo» no empezó")
  for _ = 1, 40 do
    TIEMPO(0.5)
    if #cartas == 1 and #pedidas > 0 then break end
    if #pedidas > 0 then LLEGA() end
    if #cartas == 0 then break end
  end
  FIRE_EVENT("MAIL_CLOSED") TIEMPO(5)
  LLEGA()
  local queda = #cartas
  REVISA(queda == 0, "quedaron " .. queda .. " cartas")
  espero("tomar todo", a, { subasta = 9500 * 2 + 3800 + 5700, deposito = 120, correo = 5000 })
  total = total + 28500 deMas = deMas + 5000
  TIEMPO(3)
end)

PASO("V5: se ve por separado y cuenta para la montura", function()
  local e = S.Estado()
  local neto, ganado, gastado, subasta = S.OroDeHoy()
  REVISA(subasta == total, format("«Oro de hoy» lleva %s de la subasta (son %d)", tostring(subasta), total))
  REVISA(ganado == e.ganado, "lo ganado ya no es lo ganado")
  REVISA(neto == ganado + total - gastado, "el neto trae el oro de tu otro personaje o el depósito que volvió: " .. tostring(neto))
  local t
  for _, x in ipairs(In.Pagina.Numeros and In.Pagina.Numeros() or {}) do if x.clave == "oro" then t = x end end
  if t then
    print("  " .. t.texto .. " | " .. t.ayuda)
    REVISA(t.texto:find("subasta", 1, true) and t.ayuda:find("subasta", 1, true), "la casilla no separa la subasta")
  end
  local tj = In.Pagina.TarjetaSesion(e)
  REVISA(tj.ayuda:find("De tus ventas en la subasta", 1, true), "«Tu sesión» no dice tus ventas: " .. tj.ayuda)
  local Mo = In.Montura
  Mo.Equitacion = function() return 0 end
  local h = Mo.Hoy()
  REVISA(h and h.llevas == ganado + total, format("la meta de la montura lleva %s (son %d)", tostring(h and h.llevas), ganado + total))
  -- comprar no baja lo que llevas
  FIRE_EVENT("MERCHANT_SHOW") dinero = dinero - 5000 FIRE_EVENT("PLAYER_MONEY") FIRE_EVENT("MERCHANT_CLOSED") TIEMPO(3)
  local h2 = Mo.Hoy()
  REVISA(h2 and h2.llevas == h.llevas, "comprar bajó lo que llevas hoy")
  local b = Bo.Sesion.Datos()
  REVISA(b.subasta == total and b.ganado == e.ganado, format("tus bolsas llevan %s de la subasta", tostring(b.subasta)))
  REVISA(table.concat(Bo.Sesion.Lineas(), "\n"):find("De la subasta", 1, true), "«Tu oro» no lo dice")
end)

PASO("V8: el depósito, ni al pagarlo ni al volver", function()
  local n0, _, g0, s0 = S.OroDeHoy()
  -- cobras hoy lo que publicaste otro día: puja 5 de oro, comisión 25 de plata, depósito 60 de plata
  abrirBuzon({ venta(50000, 6000) })
  TakeInboxMoney(1) TIEMPO(0.5) LLEGA()
  FIRE_EVENT("MAIL_CLOSED") TIEMPO(5)
  local n1, _, g1, s1 = S.OroDeHoy()
  REVISA(n1 - n0 == 47500 and s1 - s0 == 47500, format("la venta dejó 47500 y «Oro de hoy» subió %d", n1 - n0))
  total = total + 47500
  -- publicas dos cosas (el depósito sale) y luego compras una
  FIRE_EVENT("AUCTION_HOUSE_SHOW") TIEMPO(1)
  C_AuctionHouse.PostItem({}, 1, 1, 100, 200) C_AuctionHouse.PostCommodity({}, 1, 5, 100)
  dinero = dinero - 700 FIRE_EVENT("PLAYER_MONEY")
  dinero = dinero - 300 FIRE_EVENT("PLAYER_MONEY")
  local n2, _, g2 = S.OroDeHoy()
  REVISA(n2 == n1 and g2 == g1, format("publicar bajó tu oro de hoy en %d", n1 - n2))
  dinero = dinero - 2500 FIRE_EVENT("PLAYER_MONEY")
  local n3, _, g3 = S.OroDeHoy()
  REVISA(n2 - n3 == 2500 and g3 - g2 == 2500, "lo que compras en la subasta sí es gasto")
  FIRE_EVENT("AUCTION_HOUSE_CLOSED") TIEMPO(5)
  local e = S.Estado()
  REVISA(e.gasta and e.gasta.deposito == 1000 and e.gasta.subasta == 2500, "tu sesión no separa el depósito de la compra")
end)

PASO("V9: lo que falta por cobrar", function()
  local function subasta(l)
    MIAS = l
    FIRE_EVENT("AUCTION_HOUSE_SHOW") TIEMPO(2) FIRE_EVENT("OWNED_AUCTIONS_UPDATED") TIEMPO(1) FIRE_EVENT("AUCTION_HOUSE_CLOSED") TIEMPO(1)
  end
  local function vendida(id) return { auctionID = id, itemKey = { itemID = 2772 }, itemLink = "|Hitem:2772|h[Mena de hierro]|h", status = 1, quantity = 1, timeLeftSeconds = 0, buyoutAmount = 1000 } end
  REVISA(AlfaComercio.PorCobrar() == 0, "sin ventas ya había algo por cobrar: " .. tostring(AlfaComercio.PorCobrar()))
  subasta({ vendida(901), vendida(902) })
  REVISA(AlfaComercio.PorCobrar() == 2, "vendiste 2 y dice " .. tostring(AlfaComercio.PorCobrar()))
  abrirBuzon({ venta(1000, 0), venta(1000, 0) })
  REVISA(AlfaComercio.PorCobrar() == 2, "con las dos cartas en el buzón dice " .. tostring(AlfaComercio.PorCobrar()))
  TakeInboxMoney(2) TIEMPO(0.5) LLEGA()
  FIRE_EVENT("MAIL_CLOSED") TIEMPO(2)
  REVISA(AlfaComercio.PorCobrar() == 1, "dejaste una carta y dice " .. tostring(AlfaComercio.PorCobrar()))
  abrirBuzon(cartas)
  TakeInboxMoney(1)
  FIRE_EVENT("MAIL_CLOSED") LLEGA() TIEMPO(2) -- (la última llega con el buzón cerrado)
  REVISA(AlfaComercio.PorCobrar() == 0, "ya cobraste todo y sigue diciendo " .. tostring(AlfaComercio.PorCobrar()))
  subasta({ vendida(901), vendida(902) }) -- (la subasta las sigue enseñando)
  REVISA(AlfaComercio.PorCobrar() == 0, "volvió a contar las que ya cobraste")
  total = total + 950 * 2
end)

PASO("V6: tus ventas en «Listo para el 40»", function()
  local Pl = Ru.Planes
  Sh.Olvidar()
  local d = N.DatosPersonaje("suhora")
  d.v, d.zonas = 1, {}
  d.dias = { [date("%Y%m%d")] = { misiones = { s = 7200, x = 40000, c = 20000 }, caza = { s = 3600, x = 20000, c = 40000 } } }
  local r = Pl.Listo40()
  REVISA(r and r.ritmo and math.abs(r.ritmo - (60000 + total) / 3) < 1, format("tu ritmo es %s (con las ventas, %d)", tostring(r and r.ritmo), (60000 + total) / 3))
  REVISA(r and r.mejor and r.mejor.oroHora == 40000, "lo que mejor te deja cambió: " .. tostring(r and r.mejor and r.mejor.oroHora))
  REVISA(r and Pl.TextoListo40(r, 2):find("cazar", 1, true), "ya no dice qué lo acelera")
end)

PASO("V7: lo que queda para revisarlo en el juego", function()
  N.RevisarPorProbar()
  local p
  for _, x in ipairs(N.PuntosPorProbar()) do if x.id == "comercio.ventas" then p = x end end
  REVISA(p and p.estado == "si", "no se marcó solo: " .. tostring(p and p.estado))
  print("  " .. tostring(p and p.detalle))
  RATON_LIMPIO("al final")
end)
PRUEBA_FIN("1.9.4 oro de la subasta")
