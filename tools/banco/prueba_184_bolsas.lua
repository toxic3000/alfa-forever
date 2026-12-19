-- banco: BANCO_FIEL=1
-- 1.8.4 (extra 1): tras cada BAG_UPDATE_DELAYED, Candado, Abrir, Comodidades/Empieza y el puntaje del equipo (Builds/Puntaje.lua)
-- recorrían todas tus bolsas cada uno por su cuenta (24,7 ms sumados en el modelo). Ahora hay una sola lectura (N.BolsaInfo).
--   KPI: GetContainerItemInfo tras un cambio de bolsas (tu juego lleno), de 1 112 a 106 (un recorrido); GetContainerNumSlots de 93 a 36.
PRUEBA_AREA("1.8.4 una sola lectura de las bolsas")
BANCO_MOMENTOS = true
BANCO_SIN_GUARDAR = false -- (el banco de pruebas por omisión no guarda la lectura de las bolsas: aquí sí, que es lo que se mide)
dofile("tools/banco/lento.lua")
dofile("tools/banco/bolsas184.lua")
BOLSAS184.Poner(3)
JUGADOR_TOXIC()
LENTO.Instalar()
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local cuenta = { info = 0, num = 0, link = 0 }
do
  local i0, n0, l0 = C_Container.GetContainerItemInfo, C_Container.GetContainerNumSlots, C_Container.GetContainerItemLink
  C_Container.GetContainerItemInfo = function(...) cuenta.info = cuenta.info + 1 return i0(...) end
  C_Container.GetContainerNumSlots = function(...) cuenta.num = cuenta.num + 1 return n0(...) end
  C_Container.GetContainerItemLink = function(...) cuenta.link = cuenta.link + 1 return l0(...) end
end

PASO("el módulo comparte la lectura", function()
  REVISA(type(N.BolsaInfo) == "function" and type(N.BolsaCasillas) == "function", "falta N.BolsaInfo / N.BolsaCasillas")
end)

PASO("tras un cambio de bolsas, cada casilla se le pregunta al juego una sola vez", function()
  BOLSAS184.Bolsas[1][2] = nil -- alguien vende una cosa
  for k in pairs(cuenta) do cuenta[k] = 0 end
  FIRE_EVENT("BAG_UPDATE", 1) FIRE_EVENT("BAG_UPDATE_DELAYED")
  CUADROS_JUEGO(3, 60)
  TIEMPO(3)
  -- el puntaje del equipo lee tus bolsas cuando se lo piden
  local E = rawget(_G, "AlfaBuilds") and AlfaBuilds.Equipo or (N.Equipo)
  if E and E.Comparar then pcall(E.Comparar, "|cffffffff|Hitem:3001::::::::|h[Objeto 3001]|h|r") end
  local casillas = 16 + 18 * 4 -- (bolsas 0 a 4)
  print(string.format("preguntas por casilla tras un cambio: info %d, enlace %d, casillas-por-bolsa %d (hay %d casillas en 0-4)", cuenta.info, cuenta.link, cuenta.num, casillas))
  -- una lectura de casillas de las bolsas 0-5 como mucho (la bolsa 5 también la mira Empieza)
  REVISA(cuenta.info <= 16 + 18 * 5 + 4, "cada casilla debía leerse una sola vez y se leyó " .. cuenta.info .. " veces")
  REVISA(cuenta.link == 0, "el puntaje del equipo pidió " .. cuenta.link .. " enlaces por su cuenta")
  REVISA(cuenta.num <= 40, "el número de casillas se preguntó " .. cuenta.num .. " veces (eran 93)")
end)

PASO("con la ventana de bolsas abierta sigue siendo una sola lectura", function()
  local V = NS_OF("Alfa_Bolsas").Ventana
  V.MostrarBolsas(true)
  CUADROS_JUEGO(4, 60)
  TIEMPO(6) -- (que lo guardado de antes ya no cuente)
  for k in pairs(cuenta) do cuenta[k] = 0 end
  BOLSAS184.Bolsas[1][3] = nil
  FIRE_EVENT("BAG_UPDATE", 1) FIRE_EVENT("BAG_UPDATE_DELAYED")
  CUADROS_JUEGO(6, 60)
  print("ventana abierta: preguntas por casilla", cuenta.info)
  REVISA(cuenta.info <= 16 + 18 * 5 + 4, "con la ventana abierta se leyeron " .. cuenta.info .. " casillas (una sola vez son 106)")
end)

PASO("lo que cambió se ve (nada de lo guardado envejece)", function()
  BOLSAS184.Bolsas[2][3] = nil
  FIRE_EVENT("BAG_UPDATE", 2) FIRE_EVENT("BAG_UPDATE_DELAYED")
  REVISA(N.BolsaInfo(2, 3) == nil, "la casilla vendida sigue viéndose")
  BOLSAS184.Bolsas[2][3] = { itemID = 4242, stackCount = 1, quality = 1, hyperlink = "|cffffffff|Hitem:4242::::::::|h[X]|h|r" }
  FIRE_EVENT("BAG_UPDATE", 2) FIRE_EVENT("BAG_UPDATE_DELAYED")
  local i = N.BolsaInfo(2, 3)
  REVISA(i and i.itemID == 4242, "el objeto nuevo no se ve")
end)
PRUEBA_FIN()
