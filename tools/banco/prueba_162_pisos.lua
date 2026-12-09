-- banco: BANCO_FIEL=1
-- Prueba de la 1.6.2: la flecha llega al piso del destino cuando la celda de encima es terreno.
--
-- Lo que pasaba (docs/notas-1.6.2/rodeos.md): el mapa a pie solo guarda la altura de las celdas con más de un
-- piso; las de un solo piso son «terreno» de altura desconocida. Con la altura del destino, la llegada
-- (Se.Cercanos) se quedaba con el primer anillo que tuviera terreno: si lo tuyo estaba en una mina o una cueva
-- bajo una celda de terreno, y el piso de la mina en la celda de al lado, la flecha llegaba ARRIBA, al cerro
-- (de 30 a 68 yd sobre la veta, en estos casos) o no hallaba camino. Ahora el terreno espera un anillo a un piso
-- conocido a 8 yd o menos que tenga el cerro encima (otro piso de su celda, de terreno, más de 15 yd arriba).
--
-- Casos de verdad (tools/senderos_medir.py llegadas: vetas y hierbas en minas y cuevas, con la altura de
-- AlfaDatos igual a la de VMaNGOS): se pide el camino como la flecha (V.Sendero con la altura) y se mira a qué
-- altura llega (V.SenderoMeta). Falla con la 1.6.1.
PRUEBA_AREA("1.6.2 pisos de llegada")
local format, abs = string.format, math.abs

JUGADOR_TOXIC()
local cam = CAMINANTE({ c = 0, wx = -8805, wy = 515, fps = 60, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local V = N.Viaje
local P = V._p

-- { mapa, objeto, x, y, z de verdad, altura de AlfaDatos, salida x, y }
local CASOS = {
  { 0, -1731, -11259.0, 1500.0, 39.5, 39.0, -11312, 1554, "veta de cobre, Páramos de Poniente" },
  { 0, -1734, -7818.0, -2632.0, 174.3, 174.0, -7754, -2696, "veta de oro, Las Estepas Ardientes" },
  { 0, -1628, -2808.0, -2242.0, 16.3, 16.0, -2913, -2271, "hierba, Los Humedales" },
  { 1, -2047, -9234.0, -4042.0, -39.3, -39.0, -9221, -3971, "veta, Tanaris" },
}

PASO("la flecha llega al piso de la veta o la hierba, no al cerro de encima", function()
  local malos = {}
  for _, k in ipairs(CASOS) do
    local c, id, x, y, z, alt, sx, sy, que = k[1], k[2], k[3], k[4], k[5], k[6], k[7], k[8], k[9]
    OLVIDAR_CAMINOS()
    cam:Poner(c, sx, sy, true)
    P.sincrono = true
    local ok, pts, info = pcall(V.Sendero, c, sx, sy, x, y, nil, nil, alt)
    P.sincrono = nil
    local zLlega = ok and pts and select(4, V.SenderoMeta()) or nil
    local linea = format("%s (%d): z %.0f, llega a z %s", que, id, z, zLlega and format("%.0f", zLlega) or ("sin camino: " .. tostring(info)))
    print("MIDE [pisos] " .. linea)
    if not zLlega or abs(zLlega - z) > 15 then malos[#malos + 1] = linea end
    if P.Senderos and P.Senderos.Olvidar then P.Senderos.Olvidar(true) end
  end
  REVISA(#malos == 0, format("%d de %d llegan a otro piso (el primero: %s)", #malos, #CASOS, tostring(malos[1])))
end)

PASO("sin terreno encima nada cambia: Forjaz sigue llegando al cuarto del PNJ", function()
  -- (el instructor de Cocina de Forjaz, 5159: la celda del PNJ es la montaña; lo resolvía «otra llegada»)
  OLVIDAR_CAMINOS()
  cam:Poner(0, -4920, -950, true)
  cam.adentro = true
  P.sincrono = true
  local ok, pts = pcall(V.Sendero, 0, -4920, -950, -4762.0, -1189.0, nil, nil, 509.0)
  P.sincrono = nil
  local zLlega = ok and pts and select(4, V.SenderoMeta()) or nil
  print(format("MIDE [pisos] Forjaz, Cocina (5159): llega a z %s", tostring(zLlega and math.floor(zLlega + 0.5))))
  REVISA(zLlega and abs(zLlega - 509.5) <= 15, format("Forjaz: llega a z %s (el PNJ está a 509)", tostring(zLlega)))
end)

PRUEBA_FIN()
