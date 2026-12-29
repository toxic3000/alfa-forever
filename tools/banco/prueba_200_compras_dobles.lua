-- Prueba de la 2.0.0: una compra de la subasta se anota una sola vez en «Tu semana», aunque no puedas tomarla al primer clic.
--
-- El caso: ganaste una subasta y tu bolsa está llena. Tomas su carta, el juego dice que no cabe y la carta se queda; vendes,
-- vuelves al buzón (o llega otra carta mientras) y la tomas otra vez. Antes la compra contaba dos veces, y lo que volvió sin
-- venderse también. Dos compras iguales de verdad siguen contando dos.
PRUEBA_AREA("2.0.0 compras una sola vez")
local cartas, lleno = {}, true
local function compra(n, c, q) return { "buyer", n, c, q or 1, asunto = "Subasta ganada: " .. n } end
GetInboxNumItems = function() return #cartas, #cartas end
AUCTION_EXPIRED_MAIL_SUBJECT = "Subasta vencida: %s"
GetInboxHeaderInfo = function(i)
  local c = cartas[i] if not c then return nil end
  return "i", nil, "Casa de subastas", c.asunto, 0, 0, 30, c.tomada and 0 or 1, false, false, false, false, nil
end
GetInboxInvoiceInfo = function(i)
  local c = cartas[i] if not c or c[1] == "x" then return nil end
  return c[1], c[2], "Alguien", c[3], c[3], 0, 0, 0, 0, 0, c[4]
end
local function toma(i) local c = cartas[i] if c and not lleno then c.pedida = true end end
TakeInboxMoney = function() end
TakeInboxItem = function(i) toma(i) end
AutoLootMailItem = function(i) toma(i) end
local function servidor() -- (el juego quita las cartas que sí se pudieron tomar)
  for i = #cartas, 1, -1 do if cartas[i].pedida then table.remove(cartas, i) end end
  FIRE_EVENT("MAIL_INBOX_UPDATE") RUN_TIMERS(1)
end
PRUEBA_ENTRAR()
local Co = NS_OF("Alfa_Comercio")
-- (el banco no engancha funciones del juego: el mismo gancho de Semana.lua, a mano)
for _, f in ipairs({ "TakeInboxItem", "AutoLootMailItem" }) do
  local antes = _G[f]
  _G[f] = function(i, a) antes(i, a) Co.RevisarCarta(i, f == "TakeInboxItem") end
end
local function semana() return Co.Semana(7) end
local function llega(...) for _, c in ipairs({ ... }) do table.insert(cartas, 1, c) end FIRE_EVENT("MAIL_INBOX_UPDATE") RUN_TIMERS(1) end

PASO("bolsas llenas: se intenta tres veces y cuenta una", function()
  cartas = { compra("Hierro", 52000, 20) }
  FIRE_EVENT("MAIL_SHOW") FIRE_EVENT("MAIL_INBOX_UPDATE")
  TakeInboxItem(1, 1) servidor()
  -- llega otra carta mientras: antes esto olvidaba lo ya anotado
  llega({ "x", asunto = "Subasta vencida: Tela de lino (20)" })
  TakeInboxItem(2, 1) servidor()
  -- se va a vender y vuelve
  FIRE_EVENT("MAIL_CLOSED") RUN_TIMERS(5)
  lleno = false
  FIRE_EVENT("MAIL_SHOW") FIRE_EVENT("MAIL_INBOX_UPDATE")
  TakeInboxItem(2, 1) servidor()
  local s = semana()
  print(("   compras %d, gastado %d"):format(s.compras, s.comprado))
  REVISA(#cartas == 1, "la carta no salió: la prueba no prueba nada")
  REVISA(s.compras == 1 and s.comprado == 52000, "la compra quedó " .. s.compras .. " veces (" .. s.comprado .. " de cobre)")
end)
PASO("lo que volvió sin venderse, igual", function()
  lleno = true
  TakeInboxItem(1, 1) servidor()
  FIRE_EVENT("MAIL_CLOSED") FIRE_EVENT("MAIL_SHOW") FIRE_EVENT("MAIL_INBOX_UPDATE")
  lleno = false
  TakeInboxItem(1, 1) servidor()
  REVISA(semana().vencidas == 1, "lo vencido quedó " .. semana().vencidas .. " veces")
end)
PASO("dos compras iguales de verdad cuentan dos, de una en una y seguidas", function()
  cartas = { compra("Bronce", 1000), compra("Bronce", 1000) }
  FIRE_EVENT("MAIL_SHOW") FIRE_EVENT("MAIL_INBOX_UPDATE")
  TakeInboxItem(1, 1) servidor() TakeInboxItem(1, 1) servidor()
  REVISA(semana().compras == 3, "de una en una: " .. semana().compras - 1)
  cartas = { compra("Bronce", 1000), compra("Bronce", 1000) }
  FIRE_EVENT("MAIL_SHOW") FIRE_EVENT("MAIL_INBOX_UPDATE")
  AutoLootMailItem(2) AutoLootMailItem(1) servidor()
  REVISA(semana().compras == 5, "seguidas: " .. semana().compras - 3)
  -- otra igual al rato, con el buzón ya vacío de esas
  llega(compra("Bronce", 1000)) TakeInboxItem(1, 1) servidor()
  REVISA(semana().compras == 6, "la de después no contó")
end)
PASO("cierra el buzón justo al tomarla: la siguiente igual cuenta", function()
  cartas = { compra("Bronce", 1000) }
  FIRE_EVENT("MAIL_SHOW") FIRE_EVENT("MAIL_INBOX_UPDATE")
  TakeInboxItem(1, 1) FIRE_EVENT("MAIL_CLOSED") cartas = {} RUN_TIMERS(5)
  FIRE_EVENT("MAIL_SHOW") FIRE_EVENT("MAIL_INBOX_UPDATE") RUN_TIMERS(1)
  llega(compra("Bronce", 1000)) TakeInboxItem(1, 1) servidor()
  REVISA(semana().compras == 8, "contó " .. semana().compras - 6 .. " y eran 2")
end)
PASO("el ratón sigue siendo del jugador", function() RATON_LIMPIO("al final") end)
PRUEBA_FIN()
