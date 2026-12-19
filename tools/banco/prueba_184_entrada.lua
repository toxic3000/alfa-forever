-- banco: BANCO_FIEL=1
-- banco: BANCO_CUENTA_COPIA=cuenta_actual
-- 1.8.4 (momentos, 5): al entrar, Comodidades armaba sus ~40 partes (chat, mapa, bolsas, barras...) todas en el mismo cuadro
-- de PLAYER_LOGIN. Ahora van unos 6 ms por cuadro, en el mismo orden.
--   KPI: el evento PLAYER_LOGIN al entrar, de 72 a 50 ms (PC x2).
PRUEBA_AREA("1.8.4 entrada por partes")
BANCO_MOMENTOS = true
if os.getenv("ALFA_JUNTAS") then BANCO_COMODIDADES_JUNTAS = true end
dofile("tools/banco/lento.lua")
JUGADOR_TOXIC()
LENTO.Instalar()
LENTO.Reiniciar()
ENTRAR_FIEL({ asentado = true })
PASO("entrar", function()
  local pl = LENTO.PeorEvento.PLAYER_LOGIN or 0
  print(string.format("PLAYER_LOGIN: %.1f ms; cuadro mas largo %.1f", pl, (LENTO.Peor(0))))
  REVISA(pl <= 60, string.format("PLAYER_LOGIN costó %.0f ms (x%g)", pl, LENTO.factor))
end)
PRUEBA_FIN()
