-- banco: BANCO_FIEL=1
-- 1.8.4 (momentos, 2): con las bolsas casi llenas, abrir o cambiar algo en ellas recorría los ~300 pasos de tu guía y, en cada uno,
-- G.Actual() le volvía a preguntar al mapa del juego el nombre de la zona de la guía (G.Titulo): el primer BAG_UPDATE_DELAYED de la
-- sesión con 3 casillas libres costaba 2 034 ms en una PC lenta (x2). Ahora el nombre se pregunta una vez por guía.
--   KPI: llamadas al mapa al pedir 1 000 veces la guía de ahora, de 1 000 a 1; el primer BAG_UPDATE_DELAYED, de 2 034 a 34 ms (x2).
PRUEBA_AREA("1.8.4 título de la guía")
BANCO_MOMENTOS = true
dofile("tools/banco/lento.lua")
dofile("tools/banco/bolsas184.lua")
BOLSAS184.Poner(3)
JUGADOR_TOXIC()
LENTO.Instalar()
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local G = AlfaGuia
local Co = NS_OF("Alfa_Comodidades")
local PD = Co and Co.ParaDespues

PASO("la guía de ahora no le pregunta su nombre al mapa en cada llamada", function()
  local a = G.Actual()
  REVISA(a and a.total and a.total > 100, "la prueba necesita una guía larga y tiene " .. tostring(a and a.total))
  G.Actual() -- (la primera vez puede preguntar)
  LENTO.BorrarCuentas()
  for _ = 1, 1000 do G.Actual() end
  local preguntas = LENTO.Cuentas.GetMapInfo or 0
  print("llamadas al mapa en 1000 G.Actual():", preguntas)
  REVISA(preguntas <= 5, "G.Actual() le preguntó al mapa " .. preguntas .. " veces en 1000 llamadas (debía ser una)")
end)

PASO("armar lo que tus pasos piden (ParaDespues) no recorre el mapa paso por paso", function()
  REVISA(PD and PD.Olvidar and PD.Paso, "falta ParaDespues")
  if not (PD and PD.Olvidar) then return end
  PD.Olvidar()
  LENTO.BorrarCuentas()
  local ms = LENTO.Medir(PD.Paso, 1234)
  local preguntas = LENTO.Cuentas.GetMapInfo or 0
  print(string.format("ParaDespues.Paso en frío: %.1f ms (x%g), %d preguntas al mapa", ms, LENTO.factor, preguntas))
  REVISA(preguntas <= 5, "armar la lista le preguntó al mapa " .. preguntas .. " veces")
  REVISA(ms <= 10 * LENTO.factor, string.format("armar la lista tardó %.0f ms", ms))
end)

PASO("tus bolsas casi llenas: lo que sigue al primer cambio no pasa del tope en una PC lenta", function()
  -- (el primer cambio de la sesión también carga los datos de Alfa: eso es otra cosa y se mide aparte)
  LENTO.Reiniciar()
  FIRE_EVENT("BAG_UPDATE", 0) FIRE_EVENT("BAG_UPDATE_DELAYED")
  CUADROS_JUEGO(3, 60)
  print(string.format("el primer cambio de bolsas de la sesión (con la carga de datos): %.0f ms en el peor cuadro", (LENTO.Peor(0))))
  LENTO.Reiniciar()
  LENTO.Etiquetar("BAG_UPDATE_DELAYED con 3 libres")
  BOLSAS184.Bolsas[1][2] = nil -- (alguien vende una cosa)
  FIRE_EVENT("BAG_UPDATE", 1)
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  CUADROS_JUEGO(3, 60)
  LENTO.Revisar("bolsas casi llenas")
end)
PRUEBA_FIN()
