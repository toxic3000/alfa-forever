-- Prueba de la 1.8.7 (bolsas, mejora 3): si el juego aún no da el precio de lo que llevas, Alfa no dice «no llevas
-- nada que convenga vender» (era mentira: no sabía): lo pide al juego y lo dice.
--   1. bolsas llenas y 20 objetos sin precio aún: el análisis los cuenta (sinPrecio) y los pide;
--   2. el aviso y la franja abierta no dicen «nada que convenga vender» mientras falten precios;
--   3. al llegar los precios (GET_ITEM_INFO_RECEIVED), ya hay qué soltar.
-- Falla con la 1.8.6 (decía «guarda algo en el banco» con las bolsas llenas de basura sin leer).
PRUEBA_AREA("1.8.7 precio sin leer")
dofile("tools/banco/equipo177.lua")
dofile("tools/banco/bolsas187.lua")
B187.Llenar({ libres = 1 })
-- todo lo gris (id % 4 == 3) está sin precio por ahora
for b = 0, 4 do
  for _, c in pairs(BANCO_BOLSAS[b]) do if c.itemID % 4 == 3 then B187.PorSalir(c.itemID) end end
end
-- y solo hay gris y materiales (nada que se pueda vender sin precio)
for b = 0, 4 do
  for s, c in pairs(BANCO_BOLSAS[b]) do
    if c.itemID % 4 ~= 3 then BANCO_BOLSAS[b][s] = B187.Casilla(c.itemID - c.itemID % 4 + 3) ; B187.Registrar(c.itemID - c.itemID % 4 + 3); B187.PorSalir(c.itemID - c.itemID % 4 + 3) end
  end
end
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Bo = NS_OF("Alfa_Bolsas")
local S = Bo.Sugerencias
local pedidos = 0
do
  local Cl = N.Cliente
  local f = Cl.PedirObjeto
  Cl.PedirObjeto = function(id, ...) if B187.SIN[id] then pedidos = pedidos + 1 end return f(id, ...) end
end

PASO("1. el análisis cuenta y pide lo que no tiene precio", function()
  TIEMPO(40)
  S.Invalidar()
  local est = S.Estado()
  print(string.format("BOLSAS sin precio: %s, pedidos %d, primero %s", tostring(est.sinPrecio), pedidos, tostring(est.primero and est.primero.nombre)))
  REVISA((est.sinPrecio or 0) >= 20, "el análisis no cuenta los objetos sin precio: " .. tostring(est.sinPrecio))
  REVISA(pedidos >= 20, "no se pidieron al juego los objetos sin precio: " .. pedidos)
end)

PASO("2. no dice «nada que vender» mientras falten precios", function()
  local texto = AlfaBolsas.TextoAviso()
  print("BOLSAS aviso: " .. texto)
  REVISA(not texto:find("guarda algo en el banco", 1, true), "el aviso dice que no hay nada que vender sin saber los precios")
  REVISA(texto:find("precio", 1, true), "el aviso no dice que aún lee los precios: " .. texto)
end)

PASO("3. al llegar los precios, ya hay qué soltar", function()
  B187.SIN = {}
  for id in pairs(B187.IDS) do FIRE_EVENT("GET_ITEM_INFO_RECEIVED", id, true) end
  TIEMPO(4)
  S.Invalidar()
  local est = S.Estado()
  REVISA((est.sinPrecio or 0) == 0, "siguen contando precios sin leer: " .. tostring(est.sinPrecio))
  REVISA(est.primero ~= nil, "con los precios a la vista no hay nada que soltar")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
