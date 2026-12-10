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

-- 3. La altura de los datos (tools/datos.py, grupos con `piso`): dos vetas a 20 yd, una en la mina y otra en el cerro,
-- eran un solo lugar con una sola altura, y AlfaDatos.Altura le daba a una la de la otra (de 34 a 76 yd de error).
-- { mapa, objeto, x, y, z de verdad (VMaNGOS) } por pareja
local PAREJAS = {
  { 0, -2047, { 405.8, -3779.9, 178.1 }, { 423.7, -3795.0, 101.6 }, "veta en la mina y en el cerro (1)" },
  { 0, -1735, { -11553.7, -919.2, 70.9 }, { -11542.6, -919.2, 27.9 }, "veta en la mina y en el cerro (2)" },
  { 0, -3719, { -9572.9, -718.3, 64.7 }, { -9555.3, -718.8, 99.1 }, "veta en la mina y en el cerro (3)" },
}
PASO("cada veta trae su altura, no la de la otra veta de encima o de abajo", function()
  local AD = AlfaDatos
  AD.Cargar()
  local malos = {}
  for _, k in ipairs(PAREJAS) do
    for i = 3, 4 do
      local x, y, z = k[i][1], k[i][2], k[i][3]
      local h = AD.Altura(k[2], k[1], x, y)
      print(format("MIDE [alturas] %s (%d) en %.0f, %.0f: z %.0f, Alfa %s", k[5], k[2], x, y, z, tostring(h)))
      if h and abs(h - z) > 8 then malos[#malos + 1] = format("%s: z %.0f, Alfa %.0f", k[5], z, h) end
    end
  end
  REVISA(#malos == 0, format("%d vetas con la altura de otra (la primera: %s)", #malos, tostring(malos[1])))
end)

-- 4. El Valle de Pruebas (orco): los Escórpidos obreros (3124) sobre la meseta de la guarida, a z 74, en un grupo
-- de 25 yd, no traían altura (solo los grupos de 15 yd o menos), y la flecha llegaba al piso de la guarida, debajo
-- de ellos. Ahora un grupo de un solo piso fuera del terreno lleva su altura; y un lugar sobre el terreno, la suya
-- si otro de lo mismo cerca está a otra altura (el llano y la meseta).
PASO("los lugares de la meseta del Valle de Pruebas traen su altura", function()
  local AD = AlfaDatos
  AD.Cargar()
  local casos = {
    { 3124, -591, -4128, 74, "escórpidos sobre la guarida" },
    { 3124, -679, -4130, 36, "escórpidos del llano" },
    { -171938, -520, -4185, 77, "Manzanas de cactus de la meseta" },
    { -171938, -556, -4289, 37, "Manzanas de cactus del llano" },
  }
  local malos = {}
  for _, k in ipairs(casos) do
    local h = AD.Altura(k[1], 1, k[2], k[3])
    print(format("MIDE [meseta] %s: z %d, Alfa %s", k[5], k[4], tostring(h)))
    if not (h and abs(h - k[4]) <= 8) then malos[#malos + 1] = format("%s: Alfa %s (z %d)", k[5], tostring(h), k[4]) end
  end
  REVISA(#malos == 0, format("%d lugares sin su altura (el primero: %s)", #malos, tostring(malos[1])))
end)

-- 5. Escoger el lugar: desde Galgar (9796, z 42), las Manzanas de cactus de la meseta (56 yd en recta, z 77) se
-- caminan por la rampa (~400 yd) y las del llano (67 yd, z 37) en ~70. La guía escogía las de la meseta: ahora la
-- subida a otro piso cuenta (MotorPasos.lua, subida), con la altura de la meta donde estás.
PASO("la guía escoge las Manzanas de cactus del llano, no las de la meseta", function()
  local G = rawget(_G, "AlfaGuia")
  local Pg = G and G._p
  REVISA(Pg and Pg.Lugar and Pg.Elegir, "no hay AlfaGuia")
  if not (Pg and Pg.Lugar and Pg.Elegir) then return end
  OLVIDAR_CAMINOS()
  cam.adentro = false
  cam:Poner(1, -562, -4222, true)
  cam:Andar(1, "quieto")
  local galgar = Pg.Lugar({ tipo = "entregar", pnj = 9796 }, 1, -562, -4222) -- (llegaste con Galgar)
  REVISA(galgar and galgar.alt, "Galgar sin altura")
  local meseta = { c = 1, wx = -520, wy = -4185, r = 4, alt = 77, objeto = 171938, espera = 0 }
  local llano = { c = 1, wx = -556, wy = -4289, r = 0, alt = 37, objeto = 171938, espera = 0 }
  local p = Pg.Elegir({}, { meseta, llano }, 1, -562, -4222, true, galgar)
  print(format("MIDE [meseta] desde Galgar escoge (%.0f, %.0f)", p and p.wx or 0, p and p.wy or 0))
  REVISA(p == llano, format("escoge la meseta (%.0f, %.0f) y no el llano", p and p.wx or 0, p and p.wy or 0))
  -- (sin altura en la meseta, nada cambia: el más cercano)
  local cerca = { c = 1, wx = -540, wy = -4200, r = 0, objeto = 171938, espera = 0 }
  local q = Pg.Elegir({}, { cerca, llano }, 1, -562, -4222, true, galgar)
  REVISA(q == cerca, "sin altura no debe cobrar subida")
end)

PRUEBA_FIN()
