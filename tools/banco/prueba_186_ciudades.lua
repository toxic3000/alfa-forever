-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.6 (flecha, batería): la flecha en Orgrimmar, Cima del Trueno y Darnassus.
--
-- Las tres de la Horda y los elfos que la 1.5.8 no miró (prueba_158_ciudades hizo Ventormenta, Forjaz y Entrañas):
-- a cada instructor, comerciante, banquero, posadero y maestro de vuelo (61 PNJ, su altura de VMaNGOS en
-- tools/banco/referencia/ciudades186.lua) se pide el camino como la flecha, desde adentro de la ciudad (la
-- posada y el maestro de vuelo) y desde afuera (el bicho más cerca de la ciudad), con el destino como lo da la guía.
--   * todos tienen camino (nada de «sin camino» ni «lejos»)
--   * el camino acaba a 12 yd o menos del PNJ (no «cerca de la ciudad»), y a 25 yd de su altura como mucho
--     (una ciudad con pisos: no llegas a la azotea ni al sótano de al lado)
--   * el camino no da vueltas absurdas: no pasa de 6 veces la recta + 150 yd (una ciudad con torres y fosos da vueltas de verdad: el maestro de vuelo de Orgrimmar está a 60 yd de altura)
-- BANCO_FALLA_CIUDADES=1 mete un error a propósito (un PNJ puesto 400 yd fuera de la ciudad) para ver que esta prueba falla.
PRUEBA_AREA("1.8.6 ciudades")
local format, floor, abs, sqrt = string.format, math.floor, math.abs, math.sqrt

JUGADOR_TOXIC()
local cam = CAMINANTE({ c = 1, wx = 1630, wy = -4380, fps = 60, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local V = N.Viaje
local P = V._p
local AD = rawget(_G, "AlfaDatos")
if AD and AD.Cargar then AD.Cargar() end

local PNJ, FUERA = {}, {}
do
  local f = io.open("tools/banco/referencia/ciudades186.lua", "rb")
  local src = f and f:read("*a")
  if f then f:close() end
  local fn = src and loadstring(src, "@ciudades186.lua")
  if fn then PNJ, FUERA = fn() end
end
if os.getenv("BANCO_FALLA_CIUDADES") then
  -- (un error de verdad: este PNJ está en otra parte del mapa; la prueba debe decirlo)
  PNJ[#PNJ + 1] = { "Orgrimmar", 3324, "instructor", 1844.2 + 400, -4353.6, -14.8 }
end

local function destino(id, x, y)
  local mejor, dm
  for _, l in ipairs(AD and AD.Lugares and AD.Lugares(id) or {}) do
    if l.c == 1 and l.wx then
      local d = (l.wx - x) ^ 2 + (l.wy - y) ^ 2
      if not dm or d < dm then mejor, dm = l, d end
    end
  end
  if not mejor or dm > 40 * 40 then return { wx = x, wy = y }, "sin lugar en AlfaDatos" end
  local z = mejor.alt or mejor.z
  if not z and AD.Altura then z = AD.Altura(id, 1, mejor.wx, mejor.wy) end
  return { wx = mejor.wx, wy = mejor.wy, z = z }
end

local function camino(x1, y1, adentro, d)
  cam:Poner(1, x1, y1, true)
  cam.adentro = adentro
  P.sincrono = true
  local ok, pts, info = pcall(V.Sendero, 1, x1, y1, d.wx, d.wy, nil, nil, d.z)
  P.sincrono = nil
  local zLlega = ok and pts and select(4, V.SenderoMeta()) or nil
  if not ok then return nil, tostring(pts) end
  return pts, info, zLlega
end

-- Desde dónde: la posada y el maestro de vuelo de cada ciudad (adentro) y el bicho de afuera
local DESDE = {}
for _, p in ipairs(PNJ) do
  local c = p[1]
  DESDE[c] = DESDE[c] or { adentro = {} }
  if (p[3] == "posadero" or p[3] == "volador") and #DESDE[c].adentro < 2 then
    local a = DESDE[c].adentro
    a[#a + 1] = { p[4], p[5], true }
  end
end
for c, f in pairs(FUERA) do
  DESDE[c] = DESDE[c] or { adentro = {} }
  DESDE[c].afuera = { f[1], f[2], false }
end

local fallas, cuenta = {}, {}
PASO("cada PNJ de servicio, desde adentro y desde afuera", function()
  REVISA(#PNJ >= 150, format("la lista de PNJ de las ciudades no cargó (%d)", #PNJ))
  local t0 = os.clock()
  for _, p in ipairs(PNJ) do
    local ciudad, id, tipo, x, y, zPnj = p[1], p[2], p[3], p[4], p[5], p[6]
    local d, sinLugar = destino(id, x, y)
    local desde = {}
    for i, a in ipairs(DESDE[ciudad].adentro) do desde["adentro" .. i] = a end
    desde.afuera = DESDE[ciudad].afuera
    for lado, s in pairs(desde) do
      local pts, info, zLlega = camino(s[1], s[2], s[3], d)
      local c = cuenta[ciudad] or { n = 0, sin = 0, lejos = 0, alto = 0, largo = 0 }
      cuenta[ciudad] = c
      c.n = c.n + 1
      local que = format("%s %d (%s) desde %s", tipo, id, ciudad, lado)
      local l = fallas[ciudad] or {}
      fallas[ciudad] = l
      if not pts then
        c.sin = c.sin + 1
        l[#l + 1] = que .. ": sin camino (" .. tostring(info) .. ")"
      else
        local n = #pts
        local ex, ey = pts[n - 1], pts[n]
        local fin = sqrt((ex - x) ^ 2 + (ey - y) ^ 2)
        if fin > 12 then
          c.lejos = c.lejos + 1
          l[#l + 1] = format("%s: el camino acaba a %.0f yd del PNJ", que, fin)
        end
        if zLlega and abs(zLlega - zPnj) > 25 then
          c.alto = c.alto + 1
          l[#l + 1] = format("%s: llega a otro piso (z %.0f; el PNJ está a %.0f)", que, zLlega, zPnj)
        end
        local recta = sqrt((s[1] - x) ^ 2 + (s[2] - y) ^ 2)
        if type(info) == "number" and info > recta * 6 + 150 then
          c.largo = c.largo + 1
          l[#l + 1] = format("%s: camino de %.0f yd para una recta de %.0f", que, info, recta)
        end
      end
    end
    if P.Senderos and P.Senderos.Olvidar then P.Senderos.Olvidar(true) end
  end
  for _, ciudad in ipairs({ "Orgrimmar", "Cima del Trueno", "Darnassus" }) do
    local c = cuenta[ciudad] or { n = 0, sin = 0, lejos = 0, alto = 0, largo = 0 }
    print(format("MIDE [ciudades186] %s: %d caminos, sin camino %d, acaba lejos del PNJ %d, a otro piso %d, demasiado largo %d",
      ciudad, c.n, c.sin, c.lejos, c.alto, c.largo))
    local l = fallas[ciudad] or {}
    for i = 1, math.min(#l, 6) do print("MIDE [ciudades186]   " .. l[i]) end
    REVISA(#l == 0, format("%s: %d caminos mal (el primero: %s)", ciudad, #l, tostring(l[1])))
  end
  print(format("MIDE [ciudades186] %.1f s de CPU", os.clock() - t0))
end)

-- (la torre de Orgrimmar es una rampa en espiral: la flecha apunta a la siguiente esquina y, medida contra la tangente
-- 20 yd adelante, 4 % de las muestras «miran atrás» sin ser un error; el tope es 6 %)
-- Caminando: de la torre del maestro de vuelo (Orgrimmar, 60 yd de altura) al instructor del Cañón de la Sombra, de la
-- posada de Darnassus a un instructor y de afuera de Cima del Trueno a su banquero: llega siguiendo la flecha.
local VIAJES = {
  { "Orgrimmar", 3328, "instructor", "volador" },
  { "Darnassus", false, "instructor", "afuera" },
  { "Cima del Trueno", false, "banquero", "afuera" },
}
PASO("caminando detrás de la flecha en cada ciudad", function()
  for _, v in ipairs(VIAJES) do
    OLVIDAR_CAMINOS()
    local ciudad, meta = v[1], nil
    for _, p in ipairs(PNJ) do
      if p[1] == ciudad and ((v[2] and p[2] == v[2]) or (not v[2] and p[3] == v[3])) then meta = p break end
    end
    local s
    if v[4] == "afuera" then s = DESDE[ciudad].afuera else
      for _, p in ipairs(PNJ) do if p[1] == ciudad and p[3] == v[4] then s = { p[4], p[5], true } break end end
    end
    REVISA(meta and s, format("%s: falta el PNJ o el punto de salida", ciudad))
    if meta and s then
      cam.adentro = s[3]
      cam:Poner(1, s[1], s[2], true)
      local d = destino(meta[2], meta[4], meta[5])
      cam:Destino({ c = 1, wx = d.wx, wy = d.wy, z = d.z, nombre = ciudad, pnj = meta[2] })
      local llego = cam:Andar(240, "flecha")
      local m = cam:Informe(ciudad .. ": a pie")
      print(format("MIDE [ciudades186] %s: %s en %.0f s, atrás %d de %d muestras", ciudad, llego and "llegó" or "no llegó", m.tiempo or 0, m.atras or 0, #(m.errores or {})))
      REVISA(llego, format("%s: no llegó al %s %d en 240 s siguiendo la flecha", ciudad, meta[3], meta[2]))
      REVISA(#m.errores > 0 and m.atras <= 0.06 * #m.errores, format("%s: la flecha apuntó hacia atrás en %d de %d muestras", ciudad, m.atras, #m.errores))
    end
  end
end)

PASO("el ratón sigue siendo del jugador", function() RATON_LIMPIO("al final") end)
PRUEBA_FIN("1.8.6 ciudades")
