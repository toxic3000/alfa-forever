-- Prueba de la 1.8.7 (bolsas, mejora 1): abrir y cerrar al comerciante no repite el análisis de tus bolsas.
--
-- Lo que midió el juego de Toxic: BANKFRAME/MERCHANT tras un cambio daban cuadros de 28-35 ms; cerrar al comerciante
-- invalidaba el análisis (el consejo de Comercio de cada objeto) aunque tus bolsas no cambiaron. Revisa:
--   1. con el análisis al día, MERCHANT_SHOW y MERCHANT_CLOSED no lo repiten (antes, 2 análisis más);
--   2. un cambio de verdad (BAG_UPDATE_DELAYED, p. ej. al vender) sí lo repite: nada queda viejo.
-- Falla con la 1.8.6 (S.analisis sube con cada visita al comerciante).
PRUEBA_AREA("1.8.7 comerciante sin repetir")
dofile("tools/banco/equipo177.lua")
dofile("tools/banco/bolsas187.lua")
B187.Llenar({ libres = 2 })
PRUEBA_ENTRAR()
local N = AlfaNucleo
local S = NS_OF("Alfa_Bolsas").Sugerencias

PASO("1. abrir y cerrar al comerciante no repite el análisis", function()
  TIEMPO(40) -- (pasa la base de la entrada)
  AlfaBolsas.LoPrimero(true)
  local n0 = S.analisis or 0
  REVISA(n0 > 0, "el análisis no corrió")
  FIRE_EVENT("MERCHANT_SHOW")
  TIEMPO(4)
  AlfaBolsas.LoPrimero()
  REVISA(S.ComercianteAbierto() == true, "Bolsas no supo que el comerciante se abrió")
  FIRE_EVENT("MERCHANT_CLOSED")
  TIEMPO(4)
  AlfaBolsas.LoPrimero()
  REVISA(S.ComercianteAbierto() == false, "Bolsas no supo que el comerciante se cerró")
  print(string.format("BOLSAS análisis por una visita al comerciante: %d (antes, 2)", (S.analisis or 0) - n0))
  REVISA((S.analisis or 0) == n0, string.format("la visita al comerciante repitió el análisis %d veces", (S.analisis or 0) - n0))
end)

PASO("2. un cambio de verdad sí lo repite", function()
  local n0 = S.analisis or 0
  BANCO_BOLSAS[4][14] = nil
  FIRE_EVENT("BAG_UPDATE", 4)
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  TIEMPO(4)
  local g = AlfaBolsas.LoPrimero()
  REVISA((S.analisis or 0) > n0, "tras un cambio en las bolsas el análisis quedó viejo")
  REVISA(g ~= nil, "no hay nada que soltar")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
