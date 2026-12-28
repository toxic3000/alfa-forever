-- Prueba de la 1.8.3 (mejora 17): de dónde vino y a dónde se fue su oro.
--
-- N.Oro contaba el oro de la sesión pero no lo separaba, y la subasta y el correo quedaban fuera de lo que se veía. Ahora
-- cada cambio cae en una parte (N.Oro.Parte) y la sesión las suma: misiones, botín, ventas al comerciante, subasta y
-- correo; y en lo que se fue, reparar, entrenar, vuelos y compras.
--   P1 una tarde: botín, misión, venta al comerciante, una venta de la subasta tomada del buzón, oro de tu otro
--      personaje, reparar, entrenar, un vuelo y una compra: cada cobre cae en su parte
--   P2 lo explicado: la suma de las partes es todo lo que entró y todo lo que salió (el KPI: 100 %)
--   P3 se dice (tarjeta de la sesión, /alfa sesion y el resumen al cerrar) y cabe
-- Con el código de antes N.Oro no tiene Parte ni la sesión las partes: falla.
PRUEBA_AREA("1.8.3 oro por partes")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local In = NS_OF("Alfa_Inicio")
local Co = NS_OF("Alfa_Comercio")
local S = In.Sesion

local dinero = 1000000
GetMoney = function() return dinero end
local function cambia(n)
  dinero = dinero + n
  FIRE_EVENT("PLAYER_MONEY")
end

PASO("P1: cada cambio cae en su parte", function()
  REVISA(N.Oro and type(N.Oro.Parte) == "function", "N.Oro no sabe de dónde viene cada cambio")
  if not (N.Oro and N.Oro.Parte) then return end
  N.Oro.Leer()
  FIRE_EVENT("PLAYER_MONEY")
  local a = S.Estado()
  local g0 = {}
  for k, v in pairs(a.gana or {}) do g0[k] = v end
  -- un cuerpo: 30 de plata
  FIRE_EVENT("LOOT_OPENED") cambia(3000) FIRE_EVENT("LOOT_CLOSED") TIEMPO(3)
  -- una misión: 15 de plata
  FIRE_EVENT("QUEST_TURNED_IN", 99001, 500, 1500) cambia(1500) TIEMPO(3)
  -- el comerciante: vendes por 7 de plata y compras por 2
  FIRE_EVENT("MERCHANT_SHOW") cambia(700) cambia(-200) FIRE_EVENT("MERCHANT_CLOSED") TIEMPO(3)
  -- la subasta: tomas del buzón la carta de una venta (5 de oro) y 10 de oro de tu otro personaje
  FIRE_EVENT("MAIL_SHOW")
  -- (1.9.4: la espera la da la carta, no lo anotado en «Tu semana»: puja 52 000, comisión 2 000)
  GetInboxNumItems = function() return 1, 1 end
  GetInboxHeaderInfo = function() return nil, nil, "Subasta", "Venta", 50000, 0, 30, 0 end
  GetInboxInvoiceInfo = function() return "seller", "Hierro", "x", 52000, 52000, 0, 2000, 0, 0, 0, 5 end
  Co.RevisarCarta(1)
  cambia(50000)
  cambia(100000)
  FIRE_EVENT("MAIL_CLOSED") TIEMPO(5)
  -- reparar (20 de plata), entrenar (1 de oro), un vuelo (3 de plata)
  FIRE_EVENT("MERCHANT_SHOW") N.Oro.Pista("reparar") cambia(-2000) FIRE_EVENT("MERCHANT_CLOSED") TIEMPO(5)
  FIRE_EVENT("TRAINER_SHOW") cambia(-10000) FIRE_EVENT("TRAINER_CLOSED") TIEMPO(5)
  FIRE_EVENT("TAXIMAP_OPENED") cambia(-300) FIRE_EVENT("TAXIMAP_CLOSED") TIEMPO(5)
  local e = S.Estado()
  local function d(t, k) return ((e[t] or {})[k] or 0) - (t == "gana" and g0[k] or 0) end
  local gana = { botin = 3000, mision = 1500, venta = 700, subasta = 50000, correo = 100000 }
  for k, v in pairs(gana) do REVISA(d("gana", k) == v, format("«%s» contó %d (son %d)", k, d("gana", k), v)) end
  local gasta = { reparar = 2000, entrenar = 10000, vuelo = 300, compra = 200 }
  for k, v in pairs(gasta) do REVISA(d("gasta", k) == v, format("gastar en «%s» contó %d (son %d)", k, d("gasta", k), v)) end
end)

PASO("P2: lo explicado es todo (la subasta y el correo dentro)", function()
  if not (N.Oro and N.Oro.Parte) then return end
  local e = S.Estado()
  local suma = 0
  for _, v in pairs(e.gana or {}) do suma = suma + v end
  local sale = 0
  for _, v in pairs(e.gasta or {}) do sale = sale + v end
  -- (1.9.4: lo de tus ventas va en `subasta`, ya no dentro de `correo`)
  local entro = e.ganado + e.correo + (e.subasta or 0)
  REVISA(suma == entro, format("las partes que entraron suman %d y el oro que entró es %d", suma, entro))
  REVISA(sale == e.gastado, format("las partes que salieron suman %d y se gastó %d", sale, e.gastado))
  local explicado, todo = S.OroExplicado(e)
  print(format("MEDIDA OROEXPLICADO %d de %d (%d%%)", explicado, todo, todo > 0 and math.floor(explicado / todo * 100) or 0))
  REVISA(explicado == todo, "algo quedó en «otros»: " .. (todo - explicado) .. " cobre")
end)

PASO("P3: se dice, y cabe", function()
  if not (N.Oro and N.Oro.Parte) then return end
  local e = S.Estado()
  local t = S.OroPartes(e)
  REVISA(t and t:find("subasta", 1, true) and t:find("reparar", 1, true), "no dice la subasta ni lo que se fue en reparar: " .. tostring(t))
  REVISA(t and #t <= 200, "pasa de 200 letras: " .. tostring(t and #t))
  local tj = In.Portada and In.P and In.P.TarjetaSesion and In.P.TarjetaSesion(e)
  if tj then REVISA(tj.ayuda:find("subasta", 1, true), "la tarjeta de la sesión no lo dice") end
  print("  " .. tostring(t))
end)

PRUEBA_FIN("1.8.3 oro por partes")
