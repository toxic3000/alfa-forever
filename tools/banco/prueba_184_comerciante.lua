-- banco: BANCO_FIEL=1
-- banco: BANCO_CUENTA_COPIA=cuenta_actual
-- 1.8.4 (momentos, 6): al hablar con un comerciante con las bolsas llenas, «Lo que llevas vale…» calculaba de un jalón tus
-- bolsas (8 ms) y lo que Bolsas ve seguro de vender (20 ms): un cuadro de ~33 ms (x2). Ahora cada cálculo va en su cuadro.
--   KPI: el cuadro más largo de la tarjeta, de 33 a ~22 ms (PC x2); la tarjeta dice lo mismo.
PRUEBA_AREA("1.8.4 comerciante por partes")
BANCO_MOMENTOS = true
dofile("tools/banco/lento.lua")
dofile("tools/banco/bolsas184.lua")
BOLSAS184.Poner(3)
JUGADOR_TOXIC()
LENTO.Instalar()
ENTRAR_FIEL({ asentado = true })
FIRE_EVENT("BAG_UPDATE", 0) FIRE_EVENT("BAG_UPDATE_DELAYED") CUADROS_JUEGO(3, 60)
local Av = NS_OF("Alfa_Comercio").AlVender
PASO("la tarjeta sale y ningún cuadro del reparto pasa de 25 ms", function()
  local antes = Av.Visita().tarjetas
  LENTO.Reiniciar() LENTO.Etiquetar("comerciante")
  FIRE_EVENT("MERCHANT_SHOW")
  CUADROS_JUEGO(4, 60)
  local peor = 0
  for _, c in ipairs(LENTO.Largos(0, 40)) do
    if not c.que:find("MERCHANT_SHOW", 1, true) and c.d > peor then peor = c.d end
  end
  for _, c in ipairs(LENTO.Largos(0, 5)) do print(string.format("   %.1f %s", c.d, c.que:sub(1, 40))) end
  print(string.format("cuadro del reparto: %.1f ms; tarjetas %d -> %d", peor, antes, Av.Visita().tarjetas))
  REVISA(peor <= 25, string.format("el reparto costó %.0f ms en un cuadro (x%g)", peor, LENTO.factor))
end)
PRUEBA_FIN()
