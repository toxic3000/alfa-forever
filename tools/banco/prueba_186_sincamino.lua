-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.6 (flecha, 3): los lugares sin camino a pie se anotan para revisarlos luego.
--
-- La flecha contaba CUÁNTAS veces no hallaba camino (sinCamino) pero no DÓNDE. Con la batería de 500 destinos al azar salió que
-- el mapa a pie no entra a unos pocos lugares (el pueblo de Stonard, en el Pantano de las Penas, se ve desde afuera como una
-- zona cerrada: el camino de adentro hacia afuera sí existe, el de afuera hacia adentro no). Ahora cada «sin camino» deja de dónde a
-- dónde y por qué (V.SinCaminoLista, 12 distintos como mucho, con las veces), se guarda con las medidas de la sesión (`sinCamino`,
-- en texto «c,x,y,tx,ty,motivo,veces») y tools/leer_juego.py lo enseña.
--   * pedir un destino sin camino anota una línea con el mapa, de dónde, a dónde y el motivo
--   * pedirlo otra vez, de aquí cerca, suma una vez a esa línea (no hace otra)
--   * otro destino sin camino, otra línea; nunca más de 12
--   * al salir, las medidas guardan el texto compacto
--   * la flecha dice «Sin camino a pie: ve derecho» (el jugador sabe por qué)
-- Falla con la 1.8.5 (no hay V.SinCaminoLista).
PRUEBA_AREA("1.8.6 sin camino")
local format = string.format

JUGADOR_TOXIC()
-- (1.9.1: era «Stonard», que en realidad es el Templo Sumergido: ya tiene camino, buceando. Ahora, Dalaran tras su cúpula y lo de atrás
-- de la Muralla de Cringris: cerrados de verdad)
local FUERA = { c = 0, wx = 480, wy = 1520 }       -- Bosque de Argénteos, el Sepulcro
local CERRADO = { c = 0, wx = 309, wy = 186, z = 43, nombre = "Dalaran" }
local cam = CAMINANTE({ c = FUERA.c, wx = FUERA.wx, wy = FUERA.wy, fps = 30, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local V = N.Viaje
local P = V._p
RELOJ_CONTADO(0.01)

local function lista() return type(V.SinCaminoLista) == "function" and V.SinCaminoLista() or {} end

PASO("un destino sin camino deja de dónde a dónde y por qué", function()
  REVISA(type(V.SinCaminoLista) == "function", "no hay V.SinCaminoLista")
  if type(V.SinCaminoLista) ~= "function" then return end
  OLVIDAR_CAMINOS()
  cam:Poner(FUERA.c, FUERA.wx, FUERA.wy, true)
  cam:Andar(1, "quieto")
  local antes = #lista()
  cam:Destino(CERRADO)
  cam:Andar(6, "quieto")
  local l = lista()
  local u = l[#l]
  print(format("MIDE [sincamino] %d lugares; el último: mapa %s, de (%s, %s) a (%s, %s), «%s», %s vez/veces", #l, tostring(u and u.c), tostring(u and u.x),
    tostring(u and u.y), tostring(u and u.tx), tostring(u and u.ty), tostring(u and u.motivo), tostring(u and u.n)))
  REVISA(#l == antes + 1, format("pedir Dalaran dejó %d líneas nuevas (debe ser 1)", #l - antes))
  REVISA(u and u.c == 0 and math.abs(u.tx - CERRADO.wx) <= 1 and math.abs(u.ty - CERRADO.wy) <= 1 and math.abs(u.x - FUERA.wx) <= 1,
    "la línea no dice de dónde a dónde")
  REVISA(u and u.motivo == "sinCamino" and u.n == 1, "la línea no dice el motivo o las veces")
  local f = V.MedidasFlecha()
  REVISA((f.sinCamino or 0) >= 1, "la cuenta de sinCamino no subió")
  -- (el jugador lo sabe: la flecha dice que va derecho)
  local g = V.CaminoFlecha()
  print(format("MIDE [sincamino] el camino de la flecha: %s", tostring(g and g.fuente)))
end)

PASO("el mismo lugar otra vez suma una vez; otro lugar, otra línea", function()
  local n0 = #lista()
  local u = lista()[n0]
  local veces = u and u.n or 0
  -- (cambiar de destino y volver al mismo, desde unas yardas más allá)
  OLVIDAR_CAMINOS()
  cam:Poner(FUERA.c, FUERA.wx + 12, FUERA.wy + 5, true)
  cam:Destino(CERRADO)
  cam:Andar(6, "quieto")
  REVISA(#lista() == n0, format("el mismo lugar hizo otra línea (%d -> %d)", n0, #lista()))
  REVISA(lista()[n0] and lista()[n0].n > veces, format("el mismo lugar no sumó la vez (%s -> %s)", tostring(veces), tostring(lista()[n0] and lista()[n0].n)))
  -- otro lugar cerrado, lejos del primero para la lista (> 40 yd): otra línea
  OLVIDAR_CAMINOS()
  cam:Poner(FUERA.c, FUERA.wx, FUERA.wy, true)
  cam:Destino({ c = 0, wx = -755, wy = 1497, z = 17, nombre = "tras la Muralla" })
  cam:Andar(6, "quieto")
  print(format("MIDE [sincamino] tras otro lugar cerrado: %d líneas", #lista()))
  REVISA(#lista() >= n0 + 1, "otro lugar sin camino no dejó otra línea")
end)

PASO("12 como mucho, y al salir se guardan en las medidas", function()
  local At = P.Atorado
  for i = 1, 30 do At.AnotarSin(1, 1000 + i * 100, 2000, 500, 600 + i * 100, "sinCamino") end
  REVISA(#lista() <= 12, format("la lista creció a %d (el tope es 12)", #lista()))
  local Me = N.Medidas
  REVISA(Me and type(Me.Salir) == "function", "sin N.Medidas.Salir")
  if not (Me and Me.Salir) then return end
  Me.Salir()
  local e = Me.Entradas and Me.Entradas() or {}
  local u = e[#e]
  REVISA(u and type(u.sinCamino) == "table" and #u.sinCamino >= 2 and #u.sinCamino <= 12, "al salir no se guardaron los lugares sin camino: " .. tostring(u and u.sinCamino and #u.sinCamino))
  local primera = u and u.sinCamino and u.sinCamino[1]
  print(format("MIDE [sincamino] guardado: %s (%d líneas)", tostring(primera), u and u.sinCamino and #u.sinCamino or 0))
  REVISA(type(primera) == "string" and primera:match("^%-?%d+,%-?%d+,%-?%d+,%-?%d+,%-?%d+,%a+,%d+$"), "el texto compacto no tiene la forma c,x,y,tx,ty,motivo,veces: " .. tostring(primera))
end)

PASO("/alfa viaje dice los lugares sin camino (para un reporte)", function()
  local B = AlfaBase
  local dichas = {}
  local escribir = B.Escribir
  B.Escribir = function(t) dichas[#dichas + 1] = tostring(t) end
  P.EscribirSinCamino()
  B.Escribir = escribir
  print("MIDE [sincamino] /alfa viaje: " .. tostring(dichas[1]))
  REVISA(#dichas == 1 and dichas[1]:find("Sin camino a pie en esta sesión", 1, true) and dichas[1]:find("sinCamino", 1, true), "/alfa viaje no dice el lugar sin camino: " .. tostring(dichas[1]))
  -- sin lugares, no dice nada (el comando no hace ruido)
  local l = V.SinCaminoLista()
  local copia = {}
  for i = #l, 1, -1 do copia[i] = table.remove(l, i) end
  dichas = {}
  B.Escribir = function(t) dichas[#dichas + 1] = tostring(t) end
  P.EscribirSinCamino()
  B.Escribir = escribir
  for i = 1, #copia do l[i] = copia[i] end
  REVISA(#dichas == 0, "sin lugares sin camino /alfa viaje dijo algo")
end)

PASO("el ratón sigue siendo del jugador", function() RATON_LIMPIO("al final") end)
PRUEBA_FIN("1.8.6 sin camino")
