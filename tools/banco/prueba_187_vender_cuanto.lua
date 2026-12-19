-- Prueba de la 1.8.7 (bolsas, mejora 9): el botón «Vender» de tu ventana de bolsas dice cuánto te dan, antes de vender.
--   1. con el comerciante abierto y chatarra en las bolsas, el cuadro del botón trae «Te dan unos <precio>»;
--   2. es la misma suma que vende de verdad (S.ChatarraAhora); sin chatarra no hay línea de precio.
-- Falla con la 1.8.6 (el cuadro solo decía qué se vende).
PRUEBA_AREA("1.8.7 vender cuanto")
dofile("tools/banco/equipo177.lua")
dofile("tools/banco/bolsas187.lua")
B187.Llenar({ libres = 2 })
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Bo = NS_OF("Alfa_Bolsas")
local S, V = Bo.Sugerencias, Bo.Ventana

PASO("1. el botón dice cuánto te dan", function()
  TIEMPO(40)
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  TIEMPO(3)
  FIRE_EVENT("MERCHANT_SHOW")
  V.MostrarBolsas(true)
  TIEMPO(4)
  local c = V.Ventana("bolsas").Consejo
  REVISA(c:IsShown(), "no sale la franja")
  local lista, valor = S.ChatarraAhora()
  REVISA(#lista > 0 and valor > 0, "la escena no tiene chatarra que vender")
  local t, x = c.Vender.alfaInfo[1](c.Vender)
  print("BOLSAS botón: " .. tostring(t) .. " | " .. tostring(x))
  REVISA(type(x) == "string" and x:find(N.Dinero(valor, true), 1, true), "el cuadro de «Vender» no dice cuánto te dan")
end)

PASO("2. sin chatarra no hay línea de precio", function()
  for b = 0, 4 do
    for s, c in pairs(BANCO_BOLSAS[b]) do if c.itemID % 4 == 3 then BANCO_BOLSAS[b][s] = nil end end
  end
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  TIEMPO(4)
  local c = V.Ventana("bolsas").Consejo
  local t, x = c.Vender.alfaInfo[1](c.Vender)
  REVISA(type(x) == "string" and not x:find("Te dan", 1, true), "sin chatarra, el cuadro igual promete un precio: " .. tostring(x))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
