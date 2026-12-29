-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.1 (Toxic, 25/12, con foto): «creo está mal como me da la ruta».
--
-- En las Montañas de Alterac, con «En el nombre de la Luz» (el Monasterio Escarlata), la flecha iba derecho por encima de las montañas:
-- «1752 yd, sin camino a pie». El juego da el punto de la misión sin altura y esa celda del mapa a pie es la montaña
-- de debajo del edificio (un pedazo chico, cerrado); el suelo de verdad, unido con todo, está a 6 yd.
--   * su caso: hay camino, llega a 25 yd o menos del punto y es más largo que la recta
--   * alrededor de cada entrada de mazmorra (25 puntos a 6 yd, sin altura) casi no queda «sin camino»
--   * lo cerrado de verdad sigue cerrado: Dalaran tras su cúpula y lo de atrás de la Muralla de Cringris
-- Falla con la 1.9.1 de antes (su caso va recto).
PRUEBA_AREA("1.9.1 punto suelto")
local format, sqrt = string.format, math.sqrt
JUGADOR_TOXIC()
local cam = CAMINANTE({ c = 0, wx = 1115.5, wy = -767.9, fps = 60, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local V = N.Viaje
local P = V._p
local AD = rawget(_G, "AlfaDatos")
if AD and AD.Cargar then AD.Cargar() end

local function camino(c, x1, y1, x2, y2, z)
  cam:Poner(c, x1, y1, true)
  P.sincrono = true
  local ok, pts, info = pcall(V.Sendero, c, x1, y1, x2, y2, nil, nil, z)
  P.sincrono = nil
  REVISA(ok, "error de Lua: " .. tostring(pts))
  if not ok or not pts then return nil, info end
  local n, largo = #pts, 0
  for k = 1, n - 3, 2 do largo = largo + sqrt((pts[k + 2] - pts[k]) ^ 2 + (pts[k + 3] - pts[k + 1]) ^ 2) end
  return largo, sqrt((pts[n - 1] - x2) ^ 2 + (pts[n] - y2) ^ 2)
end

PASO("de Alterac a la Biblioteca del Monasterio hay camino", function()
  local largo, fin = camino(0, 1115.5, -767.9, 2867, -826)
  print(format("MIDE [suelto] Alterac -> Monasterio: %s yd, acaba a %s yd", tostring(largo), tostring(fin)))
  REVISA(largo and largo > 1752 and fin <= 25, "sigue sin camino a pie (la flecha va derecho por las montañas)")
end)

PASO("alrededor de las entradas de mazmorra casi siempre hay camino", function()
  local pnj = { [0] = {}, [1] = {} }
  for _, id in ipairs(AD.Ids("pnj") or {}) do
    local w = AD.Mundo(id)[1]
    if w and pnj[w.c] and w.wx then pnj[w.c][#pnj[w.c] + 1] = { w.wx, w.wy } end
  end
  local n, sin, lejos, entradas, peor = 0, 0, 0, 0, {}
  local D = NS_OF("Alfa_Mazmorras").D
  for _, d in ipairs(D.Lista()) do
    local e = D.Entrada(d.key)
    local c, pos
    if e then c, pos = C_Map.GetWorldPosFromMapPos(e.map, CreateVector2D(e.x / 100, e.y / 100)) end
    if c and pnj[c] and pos then
      -- (de dónde: el PNJ más cerca a más de 150 yd que sí tenga camino a la entrada o a uno de sus puntos)
      local cerca = {}
      for _, p in ipairs(pnj[c]) do
        local d = sqrt((p[1] - pos.x) ^ 2 + (p[2] - pos.y) ^ 2)
        if d > 150 and d < 900 then cerca[#cerca + 1] = { d, p } end
      end
      table.sort(cerca, function(a, b) return a[1] < b[1] end)
      local de = cerca[math.ceil(#cerca / 2)]
      if de then
        entradas = entradas + 1
        local mal = 0
        for i = -2, 2 do for j = -2, 2 do
          local x, y = pos.x + i * 6, pos.y + j * 6
          local largo, fin = camino(c, de[2][1], de[2][2], x, y)
          n = n + 1
          if not largo then sin, mal = sin + 1, mal + 1 elseif fin > 25 then lejos = lejos + 1 end
        end end
        if mal > 0 then peor[#peor + 1] = format("%s %d de 25", tostring(d.key), mal) end
      end
    end
  end
  print(format("MIDE [suelto] %d entradas, %d puntos: %d sin camino, %d acaban lejos (%s)", entradas, n, sin, lejos, table.concat(peor, "; ")))
  REVISA(entradas >= 10, "no se probaron las entradas (" .. entradas .. ")")
  -- (1.9.6: el Monasterio y La Masacre van por partes, cada una con su puerta: de 25 a 30 entradas. El tope es la misma
  -- proporción de antes, 60 de 625; la puerta norte de La Masacre sí tiene camino; lo que casi no tiene es su alrededor.)
  REVISA(sin <= n * 60 / 625, format("%d de %d puntos junto a las mazmorras sin camino (antes 103 de 625)", sin, n))
  REVISA(lejos == 0, lejos .. " caminos acaban a más de 25 yd del punto")
end)

PASO("lo cerrado de verdad sigue cerrado", function()
  REVISA(not camino(0, 480, 1520, 309, 186, 43), "da camino a Dalaran a través de la cúpula")
  REVISA(not camino(0, -458, 880, -719, 1479), "da camino a través de la Muralla de Cringris (sin altura)")
  REVISA(not camino(0, 480, 1520, -755, 1497, 17), "da camino a través de la Muralla de Cringris")
end)
PRUEBA_FIN()
