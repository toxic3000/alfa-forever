-- banco: BANCO_FIEL=1
-- Prueba de la 1.6.2 (pedido de Toxic tras jugarla): «hay misiones en cavernas; me manda rutas que luego son
-- montañas y voy por arriba, pero eran montañas con cuevas: que me avise y que sea más preciso».
--
-- El camino de la flecha que acaba bajo tierra (otro piso de terreno a más de 15 yd encima: el cerro sobre la mina
-- o la cueva) lleva su entrada (V.CuevaDe, Senderos.lua); la flecha lo dice bajo la meta («En una cueva: la flecha
-- va a la entrada»; ya dentro, «Ya en la cueva») y un aviso, una vez por destino, dice a cuántas yardas está la
-- entrada. En una ciudad bajo tierra (Forjaz) no se habla de cuevas. Falla con la 1.6.2 anterior (sin V.CuevaDe).
PRUEBA_AREA("1.6.2 cuevas")
local format, sqrt = string.format, math.sqrt

JUGADOR_TOXIC()
local cam = CAMINANTE({ c = 0, wx = -8805, wy = 515, fps = 30, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local V = N.Viaje
local P = V._p
RELOJ_CONTADO(0.01)

-- { mapa, x, y, altura (AlfaDatos), salida x, y, qué } (los de prueba_162_pisos: vetas y hierbas bajo un cerro)
local CASOS = {
  { 0, -11259.0, 1500.0, 39.0, -11312, 1554, "veta de cobre, Páramos de Poniente" },
  { 0, -7818.0, -2632.0, 174.0, -7754, -2696, "veta de oro, Las Estepas Ardientes" },
  { 1, -9234.0, -4042.0, -39.0, -9221, -3971, "veta, Tanaris" },
}

PASO("un camino que acaba en una mina o una cueva lleva su entrada, en el camino antes del destino", function()
  REVISA(type(V.CuevaDe) == "function", "no hay V.CuevaDe")
  local malos = {}
  for _, k in ipairs(CASOS) do
    local c, x, y, alt, sx, sy, que = k[1], k[2], k[3], k[4], k[5], k[6], k[7]
    OLVIDAR_CAMINOS()
    cam:Poner(c, sx, sy, true)
    P.sincrono = true
    local ok, pts, yd = pcall(V.Sendero, c, sx, sy, x, y, nil, nil, alt)
    P.sincrono = nil
    local cv = ok and pts and V.CuevaDe(pts)
    local linea = format("%s: %s", que, cv and format("entrada en %.0f, %.0f, a %.0f yd por el camino de %.0f (dentro: %s)",
      cv.x, cv.y, cv.yardas or -1, yd or -1, tostring(cv.dentro)) or ("sin entrada" .. (ok and pts and "" or (": sin camino " .. tostring(pts)))))
    print("MIDE [cuevas] " .. linea)
    -- (la entrada puede estar más lejos del destino que tú: estás encima, en el cerro, y la boca de la mina queda a
    -- 180 yd; justo lo que pasaba en el juego)
    local bien = cv and not cv.dentro and cv.yardas and yd and cv.yardas > 0 and cv.yardas < yd
    if not bien then malos[#malos + 1] = linea end
    if P.Senderos and P.Senderos.Olvidar then P.Senderos.Olvidar(true) end
  end
  REVISA(#malos == 0, format("%d de %d sin su entrada (el primero: %s)", #malos, #CASOS, tostring(malos[1])))
end)

PASO("sobre el terreno no hay cueva: el camino a un lugar al aire libre no lleva entrada", function()
  OLVIDAR_CAMINOS()
  cam:Poner(0, -9000, -100, true)
  P.sincrono = true
  local ok, pts = pcall(V.Sendero, 0, -9000, -100, -9100, -60)
  P.sincrono = nil
  REVISA(ok and pts, "sin camino en Elwynn")
  REVISA(not V.CuevaDe(pts), "un camino de Elwynn al aire libre dice que acaba en una cueva")
end)

-- La flecha: la línea bajo la meta y el aviso, una vez
local avisos = {}
local K = N.Kit
local avisoViejo = K.Aviso
K.Aviso = function(o) avisos[#avisos + 1] = o return avisoViejo(o) end

PASO("la flecha lo dice bajo la meta y avisa una vez, con las yardas hasta la entrada", function()
  local k = CASOS[1]
  OLVIDAR_CAMINOS()
  cam:Poner(k[1], k[5], k[6], true)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  cam:Andar(1, "quieto")
  avisos = {}
  cam:Destino({ c = k[1], wx = k[2], wy = k[3], z = k[4], nombre = "La veta" })
  cam:Andar(3, "quieto")
  local g = V.CaminoFlecha()
  local cv = g and g.pts and V.CuevaDe(g.pts)
  print("MIDE [cuevas] flecha:", g and g.fuente, g and g.estado, cv and format("entrada a %.0f yd", cv.yardas or -1) or "sin entrada")
  REVISA(cv and not cv.dentro, "el camino de la flecha no lleva su entrada")
  local linea = V.Flecha().LineaCueva()
  print("MIDE [cuevas] bajo la meta:", tostring(linea))
  REVISA(linea and linea:find("cueva"), "la flecha no dice que es en una cueva")
  local de = 0
  for _, a in ipairs(avisos) do if a.id == "viaje.cueva" then de = de + 1 print("MIDE [cuevas] aviso:", a.texto) end end
  REVISA(de == 1, format("avisos de la cueva: %d (debe ser 1)", de))
  -- otro camino al mismo destino (se rehace al moverte) no vuelve a avisar
  OLVIDAR_CAMINOS()
  cam:Andar(3, "quieto")
  de = 0
  for _, a in ipairs(avisos) do if a.id == "viaje.cueva" then de = de + 1 end end
  REVISA(de == 1, format("al rehacer el camino avisó otra vez (%d)", de))
end)

PASO("en Forjaz (bajo la montaña, pero ciudad) no se habla de cuevas", function()
  OLVIDAR_CAMINOS()
  cam:Poner(0, -4920, -950, true)
  cam.adentro = true
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  cam:Andar(1, "quieto")
  avisos = {}
  cam:Destino({ c = 0, wx = -4762.0, wy = -1189.0, z = 509.0, mapa = 1455, x = 50, y = 50, nombre = "Cocina" })
  cam:Andar(3, "quieto")
  local linea = V.Flecha().LineaCueva()
  local de = 0
  for _, a in ipairs(avisos) do if a.id == "viaje.cueva" then de = de + 1 end end
  REVISA(not linea and de == 0, format("en Forjaz dice «%s» y %d avisos", tostring(linea), de))
  cam.adentro = nil
end)

PRUEBA_FIN()
