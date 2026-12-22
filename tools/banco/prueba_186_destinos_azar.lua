-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.6 (flecha, batería): 500 destinos al azar por continente, con semilla repetible.
--
-- De un PNJ de AlfaDatos a otro del mismo continente (los dos son lugares donde de verdad se puede estar), se pide el
-- camino a pie como lo pide la flecha. Cada uno debe terminar en una de dos: un camino que se puede seguir, o una razón
-- que la flecha sabe decir. Lo que nunca debe pasar:
--   * un error de Lua, o ni camino ni razón;
--   * un camino que no llega (acaba a más de 25 yd del destino) o que cruza el mar a pie (Teldrassil es una isla);
--   * un camino más corto que la recta (alguien atravesó una pared sin que lo notes);
--   * más de 2 % «sin camino» entre dos lugares de la misma tierra (ahí un hueco del mapa a pie).
-- La semilla: BANCO_AZAR=<n> (de fábrica 186); BANCO_DESTINOS=<n> cuántos por continente (de fábrica 500).
-- BANCO_FALLA_DESTINOS=1 mete un error a propósito (un destino fuera del mapa) para ver que la prueba lo ve.
PRUEBA_AREA("1.8.6 destinos al azar")
local format, floor, sqrt = string.format, math.floor, math.sqrt

JUGADOR_TOXIC()
local cam = CAMINANTE({ c = 0, wx = -8805, wy = 515, fps = 60, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local V = N.Viaje
local P = V._p
local AD = rawget(_G, "AlfaDatos")
if AD and AD.Cargar then AD.Cargar() end

local SEMILLA = tonumber(os.getenv("BANCO_AZAR")) or 186
local CUANTOS = tonumber(os.getenv("BANCO_DESTINOS")) or 500
-- (un generador propio: el mismo en cualquier máquina, sin depender de math.random)
local estado = SEMILLA * 2654435761 % 4294967296
local function azar(n)
  estado = (estado * 1664525 + 1013904223) % 4294967296
  return floor(estado / 4294967296 * n) + 1
end

-- Los lugares: un punto del mundo por PNJ, de su continente
local LUGARES = { [0] = {}, [1] = {} }
do
  local ids = AD.Ids("pnj") or {}
  for _, id in ipairs(ids) do
    local w = AD.Mundo(id)[1]
    if w and LUGARES[w.c] and w.wx and w.wy then
      local l = LUGARES[w.c]
      l[#l + 1] = { id, w.wx, w.wy, w.alt or w.z }
    end
  end
end

-- Teldrassil (lo de arriba del árbol, de Dolanaar a Darnassus) es una isla: solo se llega en barco o por el portal.
-- (Rut'theran, en la orilla, sí tiene camino a pie por mar abierto: el plan nunca lo usa, prefiere el barco)
local function ISLA(c, x, y)
  return c == 1 and x > 8900 and y > -100 and y < 3200
end
local MOTIVOS_BUENOS = { sinCamino = true, lejos = true, sinDatos = true, redLarga = true, sinCaminoArriba = true, esperando = true, buscando = true }

local function camino(c, a, b)
  cam:Poner(c, a[2], a[3], true)
  P.sincrono = true
  local ok, pts, info = pcall(V.Sendero, c, a[2], a[3], b[2], b[3], nil, nil, b[4])
  P.sincrono = nil
  return ok, pts, info
end

-- 1.9.1 (49): BANCO_MITAD=1|2, solo la primera o la segunda mitad de los mismos destinos (el tope de 2 % sigue sumando igual).
local MITAD = tonumber(os.getenv("BANCO_MITAD"))
local function rondas(c, nombre)
  local l = LUGARES[c]
  REVISA(#l >= 1000, format("%s: la lista de lugares no cargó (%d)", nombre, #l))
  local t0 = os.clock()
  local r = { n = 0, ok = 0, sin = 0, islas = 0, motivos = {}, mal = {}, largo = 0, recta = 0, cruce = 0 }
  for i = 1, CUANTOS do
    local a, b = l[azar(#l)], l[azar(#l)]
    if os.getenv("BANCO_FALLA_DESTINOS") and i == 7 then b = { 0, a[2] + 90000, a[3], nil } end
    if a[1] ~= b[1] and (not MITAD or (i <= CUANTOS / 2) == (MITAD == 1)) then
      r.n = r.n + 1
      local ok, pts, info = camino(c, a, b)
      local que = format("%d -> %d (%.0f, %.0f -> %.0f, %.0f)", a[1], b[1], a[2], a[3], b[2], b[3])
      if not ok then
        r.mal[#r.mal + 1] = que .. ": error de Lua: " .. tostring(pts)
      elseif pts then
        local n = #pts
        local fin = sqrt((pts[n - 1] - b[2]) ^ 2 + (pts[n] - b[3]) ^ 2)
        local recta = sqrt((a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2)
        local largo = 0
        for k = 1, n - 3, 2 do largo = largo + sqrt((pts[k + 2] - pts[k]) ^ 2 + (pts[k + 3] - pts[k + 1]) ^ 2) end
        r.ok = r.ok + 1
        r.largo, r.recta = r.largo + largo, r.recta + recta
        if fin > 25 then r.mal[#r.mal + 1] = format("%s: el camino acaba a %.0f yd del destino", que, fin) end
        -- (cruzar el mar a pie: de una isla a tierra firme no hay camino; si lo hay, atravesó el agua)
        if ISLA(c, a[2], a[3]) ~= ISLA(c, b[2], b[3]) then r.mal[#r.mal + 1] = que .. ": un camino a pie entre una isla y tierra firme" end
        if largo < recta - 2 then r.mal[#r.mal + 1] = format("%s: camino de %.0f yd, más corto que la recta (%.0f)", que, largo, recta) end
      else
        local m = tostring(info)
        if ISLA(c, a[2], a[3]) ~= ISLA(c, b[2], b[3]) then
          m = m .. " (de una isla a tierra firme: así debe ser)"
          r.islas = r.islas + 1
        else
          r.sin = r.sin + 1
          if r.sin <= 8 then r.sinLista = (r.sinLista or "") .. "\n  " .. que end
        end
        r.motivos[m] = (r.motivos[m] or 0) + 1
        if info == nil or not MOTIVOS_BUENOS[info] then r.mal[#r.mal + 1] = que .. ": sin camino y sin razón que la flecha diga (" .. m .. ")" end
      end
      if i % 25 == 0 and P.Senderos and P.Senderos.Olvidar then P.Senderos.Olvidar(true) end
    end
  end
  local motivos = {}
  for k, v in pairs(r.motivos) do motivos[#motivos + 1] = k .. " " .. v end
  table.sort(motivos)
  print(format("MIDE [azar186] %s (semilla %d): %d destinos, %d con camino (promedio %.0f yd, %.2f de la recta), %d sin camino de verdad y %d de isla a tierra (%s), %d mal, %.1f s de CPU",
    nombre, SEMILLA, r.n, r.ok, r.ok > 0 and r.largo / r.ok or 0, r.recta > 0 and r.largo / r.recta or 0, r.sin, r.islas, table.concat(motivos, ", "), #r.mal,
    os.clock() - t0))
  for i = 1, math.min(#r.mal, 6) do print("MIDE [azar186]   " .. r.mal[i]) end
  if r.sinLista then print("MIDE [azar186] sin camino:" .. r.sinLista) end
  REVISA(#r.mal == 0, format("%s: %d destinos mal (el primero: %s)", nombre, #r.mal, tostring(r.mal[1])))
  -- 1.9.0 (batería): con pocos destinos (--rapida: 150) cuatro o cinco bolsillos del mapa a pie caen juntos y pasan del 2 %; el tope de
  -- 2 % vale para 500 o más, y con menos se le da el margen de una moneda al aire (5 como mínimo).
  local topeSin = r.n >= 500 and 0.02 * r.n or math.max(0.02 * r.n, 5)
  REVISA(r.sin <= topeSin, format("%s: %d de %d destinos sin camino entre dos lugares de la misma tierra (tope %d)", nombre, r.sin, r.n, topeSin))
  return r
end

-- 1.9.1 (49): BANCO_CONTINENTE=0|1 corre solo ese (tools/prueba.py los corre a la vez); los destinos son los mismos que en fila.
local SOLO = tonumber(os.getenv("BANCO_CONTINENTE"))
if SOLO ~= 1 then PASO("500 destinos al azar en los Reinos del Este", function() rondas(0, "Reinos del Este") end)
else for _ = 1, CUANTOS * 2 do azar(1) end end
if SOLO ~= 0 then PASO("500 destinos al azar en Kalimdor", function() rondas(1, "Kalimdor") end) end
PASO("el ratón sigue siendo del jugador", function() RATON_LIMPIO("al final") end)
PRUEBA_FIN("1.8.6 destinos al azar")
