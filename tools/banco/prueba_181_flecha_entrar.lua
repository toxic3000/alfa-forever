-- banco: BANCO_FIEL=1
-- Prueba 1.8.1 (navegación, punto 15): al entrar al juego con una ruta, la flecha halla su camino sin esperar los 8 s
-- de la entrada. El «7,0 s el peor» del juego de Toxic (1.8.0) era esta espera: el mapa a pie se cargaba a los 8 s de
-- entrar (Senderos.lua, ESPERA_ENTRAR) y la flecha iba recta mientras (en el banco, 7,5 s: 6,5 esperando y 0,9 buscando).
-- Ahora lo de la flecha se carga a los Se.ESPERA_FLECHA s (3), fuera de pelea y nunca encima de una animación de Alfa
-- (la intro del lobo sigue mandando: con ella, la flecha espera a que acabe, como antes). La memoria es la misma (la
-- franja se cargaba igual a los 8 s): a los 12 s de entrar, ~68 MB con la 1.8.0 y con esto.
-- Falla con la 1.8.0 (tools/falla_antes.py prueba_181_flecha_entrar.lua).
PRUEBA_AREA("1.8.1 flecha al entrar")
local format = string.format
JUGADOR_TOXIC()
local N = AlfaNucleo
local V = N.Viaje
-- (sin la intro del lobo ni otra animación de Alfa: con ella la flecha espera a que acabe, a propósito; en el juego,
-- tras un /reload la intro no sale)
AlfaBase.HayAnimacion = function() return false end
local cam = CAMINANTE({ c = 1, wx = -4007 + 30, wy = -4730.3 - 40, fps = 30, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = false })

PASO("entrar con una ruta: la flecha no espera los 8 s", function()
  cam:Destino({ c = 1, wx = -7168.27, wy = -3850.27, nombre = "Dirge Hojágil", pnj = 8125 })
  local m = V.MedidasFlecha()
  local t0 = NOW
  while (m.hallados or 0) == 0 and NOW - t0 < 15 do cam:Andar(0.25, "quieto") end
  local tarda = NOW - t0
  print(format("MEDIDA ENTRAR hallado=%s en %.1f s (esperando el mapa a pie %.2f, en pelea %.2f, buscando %.2f)", tostring(m.hallados),
    tarda, m.datosSuma or -1, m.peleaSuma or -1, m.buscaSuma or -1))
  REVISA((m.hallados or 0) > 0, "la flecha no halló su camino en 15 s de entrar")
  REVISA(tarda <= 4.5, format("la flecha tardó %.1f s en hallar su camino al entrar (antes, los 8 s de la entrada)", tarda))
  REVISA((m.datosSuma or 0) > 0, "la espera del mapa a pie al entrar no se contó como espera")
  while NOW - t0 < 12 do cam:Andar(0.5, "quieto") end
  collectgarbage("collect")
  print(format("MEDIDA MEMORIA a los 12 s de entrar: %.1f MB", collectgarbage("count") / 1024))
end)

PRUEBA_FIN("1.8.1 flecha al entrar")
