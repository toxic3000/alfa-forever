-- banco: BANCO_FIEL=1
-- Prueba de aceptación de la 1.5.8 (equipo 7, banco): las capitales con pisos.
--
-- Lo que pasaba en la 1.5.7 (docs/notas-1.5.8/analisis-caminos.md, C5): Forever no da tu altura y los
-- PNJ no traían la suya. En Ventormenta, desde las calles, el 80 % de los caminos iba por el suelo
-- escondido bajo la ciudad (z 59; las calles están a 90-100): líneas casi rectas a través de casas y
-- canales. En Forjaz 6 PNJ sin camino (el instructor de Cocina, 5159, entre ellos) y muchos llegaban
-- a la montaña de arriba. En Entrañas, el 13-19 % acababa en las ruinas de arriba (el PNJ está a -60).
--
-- Aquí, a cada instructor, comerciante, banquero y posadero de las tres (317 PNJ; su altura de verdad
-- en tools/banco/referencia/ciudades158.lua, de VMaNGOS), desde adentro y desde afuera, con el destino
-- como lo da la guía (AlfaDatos: el lugar y, si la trae, la altura), se pide el camino como la flecha y
-- se mira a qué piso llega (V.SenderoMeta):
--   * todos tienen camino (nada de «sin camino», «lejos» ni la red de los bots)
--   * Ventormenta: a los PNJ de las calles (z >= 75) nunca se llega por el suelo escondido (z < 75)
--   * Forjaz: nunca a la montaña de arriba (más de 30 yd sobre el PNJ)
--   * Entrañas: a los PNJ de abajo (z < 0) nunca se llega a las ruinas de arriba (z >= 0)
-- Y caminando: Toxic, del Distrito de Mercaderes al instructor de Cocina (5482), detrás de la flecha:
-- llega, por las calles, y la línea del mapa es lo que sigue la flecha.
PRUEBA_AREA("1.5.8 ciudades")
local format, floor, abs = string.format, math.floor, math.abs

JUGADOR_TOXIC()
local cam = CAMINANTE({ c = 0, wx = -8805, wy = 515, fps = 60, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local V = N.Viaje
local P = V._p
local AD = rawget(_G, "AlfaDatos")
if AD and AD.Cargar then AD.Cargar() end

local PNJ = {}
do
  local f = io.open("tools/banco/referencia/ciudades158.lua", "rb")
  local src = f and f:read("*a")
  if f then f:close() end
  local fn = src and loadstring(src, "@ciudades158.lua")
  PNJ = fn and fn() or {}
end

-- Desde dónde (los del análisis de caminos): adentro (IsIndoors como en el juego) y afuera
local DESDE = {
  Ventormenta = { adentro = { -8805, 515, false }, afuera = { -9050, 440, false } },
  Forjaz = { adentro = { -4920, -950, true }, afuera = { -5601, -531, false } },
  ["Entrañas"] = { adentro = { 1600, 240, true }, afuera = { 2250, 280, false } },
}

-- El destino como lo da la guía: el lugar de AlfaDatos más cercano al del PNJ, con su altura si la trae
local function destino(id, x, y)
  local mejor, dm
  for _, l in ipairs(AD and AD.Lugares and AD.Lugares(id) or {}) do
    if l.c == 0 and l.wx then
      local d = (l.wx - x) ^ 2 + (l.wy - y) ^ 2
      if not dm or d < dm then mejor, dm = l, d end
    end
  end
  if not mejor or dm > 40 * 40 then return { wx = x, wy = y }, "sin lugar en AlfaDatos" end
  local z = mejor.alt or mejor.z
  if not z and AD.Altura then z = AD.Altura(id, 0, mejor.wx, mejor.wy) end
  return { wx = mejor.wx, wy = mejor.wy, z = z }
end

-- Un camino sin cuadros, desde (x, y) con IsIndoors = adentro -> pts | nil, motivo; z de la llegada
local function camino(x1, y1, adentro, d)
  cam:Poner(0, x1, y1, true)
  cam.adentro = adentro
  P.sincrono = true
  local ok, pts, info = pcall(V.Sendero, 0, x1, y1, d.wx, d.wy, nil, nil, d.z)
  P.sincrono = nil
  local zLlega = ok and pts and select(4, V.SenderoMeta()) or nil
  local fuente = V.FuenteCamino and V.FuenteCamino()
  if not ok then return nil, tostring(pts) end
  return pts, info, zLlega, fuente
end

local fallas = {}
local function anotar(ciudad, que)
  fallas[ciudad] = fallas[ciudad] or {}
  local l = fallas[ciudad]
  l[#l + 1] = que
end

PASO("cada PNJ de servicio, desde adentro y desde afuera", function()
  REVISA(#PNJ > 300, format("la lista de PNJ de las capitales no cargó (%d)", #PNJ))
  local t0 = os.clock()
  local cuenta = {}
  for _, p in ipairs(PNJ) do
    local ciudad, id, tipo, x, y, zPnj = p[1], p[2], p[3], p[4], p[5], p[6]
    local d, sinLugar = destino(id, x, y)
    for _, lado in ipairs({ "adentro", "afuera" }) do
      local s = DESDE[ciudad][lado]
      local pts, info, zLlega = camino(s[1], s[2], s[3], d)
      local c = cuenta[ciudad .. " " .. lado] or { n = 0, sin = 0, piso = 0, cerca = 0 }
      cuenta[ciudad .. " " .. lado] = c
      c.n = c.n + 1
      local que = format("%s %d (%s, z %.0f) desde %s", tipo, id, ciudad, zPnj, lado)
      if not pts then
        c.sin = c.sin + 1
        anotar(ciudad, que .. ": sin camino (" .. tostring(info) .. ")")
      elseif zLlega then
        if abs(zLlega - zPnj) <= 15 then c.cerca = c.cerca + 1 end
        local mal
        if ciudad == "Ventormenta" and zPnj >= 75 and zLlega < 75 then mal = "por el suelo escondido"
        elseif ciudad == "Forjaz" and zLlega > zPnj + 30 then mal = "a la montaña de arriba"
        elseif ciudad == "Entrañas" and zPnj < 0 and zLlega >= 0 then mal = "a las ruinas de arriba" end
        if mal then
          c.piso = c.piso + 1
          anotar(ciudad, format("%s: llega %s (z %.0f)%s", que, mal, zLlega, sinLugar and (" · " .. sinLugar) or ""))
        end
      end
    end
    -- (cada búsqueda deja lo suyo: que no se junte memoria de 600 caminos)
    if P.Senderos and P.Senderos.Olvidar then P.Senderos.Olvidar(true) end
  end
  for _, k in ipairs({ "Ventormenta adentro", "Ventormenta afuera", "Forjaz adentro", "Forjaz afuera", "Entrañas adentro", "Entrañas afuera" }) do
    local c = cuenta[k]
    if c then
      print(format("MIDE [ciudades] %s: %d PNJ, sin camino %d, al piso equivocado %d, a 15 yd o menos de la altura del PNJ %d", k,
        c.n, c.sin, c.piso, c.cerca))
    end
  end
  print(format("MIDE [ciudades] %.1f s de CPU", os.clock() - t0))
  for _, ciudad in ipairs({ "Ventormenta", "Forjaz", "Entrañas" }) do
    local l = fallas[ciudad] or {}
    for i = 1, math.min(#l, 8) do print("MIDE [ciudades]   " .. l[i]) end
    REVISA(#l == 0, format("%s: %d caminos sin camino o a otro piso (el primero: %s)", ciudad, #l, tostring(l[1])))
  end
end)

PASO("Toxic camina del Distrito de Mercaderes al instructor de Cocina (Ventormenta)", function()
  OLVIDAR_CAMINOS()
  cam.adentro = false
  cam:Poner(0, -8805, 515, true)
  local zCocina
  for _, p in ipairs(PNJ) do if p[2] == 5482 then zCocina = p[6] end end
  local d = destino(5482, -8610.9, 364.6)
  cam:Destino({ c = 0, wx = d.wx, wy = d.wy, z = d.z, nombre = "Instructor de Cocina", pnj = 5482 })
  local llego = cam:Andar(90, "flecha")
  local m = cam:Informe("Ventormenta: a la Cocina")
  -- (1.5.9b: la llegada del camino de la flecha; V.SenderoMeta es la del último hallado, y el plan mide otros en el fondo)
  local busca = P.S and P.S.busca
  local meta = busca and busca.r and busca.r.meta
  local zLlega = meta and P.Senderos.AlturaDe(meta[1], meta[2], meta[3], meta[4]) or nil
  REVISA(llego, "Toxic no llegó al instructor de Cocina en 90 s siguiendo la flecha")
  REVISA(zLlega and zCocina and zLlega >= 75, format("el camino a la Cocina llega por el suelo escondido (z %s; el PNJ está a %.0f)",
    tostring(zLlega and floor(zLlega)), zCocina or 0))
  local nl = m.linea.igual + m.linea.recta + m.linea.otra + m.linea.nada
  REVISA(m.linea.otra + m.linea.nada <= 0.02 * nl, format("en Ventormenta la línea del mapa no es lo que sigue la flecha en %d de %d muestras",
    m.linea.otra + m.linea.nada, nl))
  REVISA(#m.errores > 0 and m.atras <= 0.02 * #m.errores, format("en Ventormenta la flecha apuntó hacia atrás de su camino en %d de %d muestras",
    m.atras, #m.errores))
end)

PASO("el ratón sigue siendo del jugador", function() RATON_LIMPIO("al final") end)
PRUEBA_FIN("1.5.8 ciudades")
