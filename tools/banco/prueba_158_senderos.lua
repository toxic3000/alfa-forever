-- Prueba de la 1.5.8 (equipo 1, senderos): los datos del mapa a pie para el buscador por niveles.
--
-- docs/notas-1.5.8/senderos.md («Contrato»). Es una prueba de datos: lee los paquetes tal como llegan al juego
-- (PY_ADDON_FILES, el dist) en un entorno propio y los lee con su propio lector (no depende del buscador: sirve de
-- referencia del formato para quien lo lea en el juego).
--   1. El índice (SenderosPartes.lua): el grafo de puertas de cada continente, el formato 6 y los costos con los
--      que se calculó (COSTO por suelo, PENDIENTE por clase de pendiente).
--   2. El grafo de puertas de cada continente: cada pedazo se lee entero, cada cruce tiene su vuelta con el mismo
--      costo, y hay miles de puertas.
--   3. Buscar por niveles en el grafo (A* de puertas, en Lua): Theramore → Gadgetzan (Dirge, el caso de Toxic),
--      el Marjal 65,5 66,6 → Gadgetzan y Ventormenta → Villanorte tienen forma, mirando cientos de puertas (no las
--      decenas de miles de celdas del mapa fino), y cerca de lo que mide el camino fino (no la vuelta de los bots).
--   4. Los atributos de cada pedazo (pendiente, de adentro, área): en Entrañas, la celda de Eunice Burch (instructora
--      de Cocina, z −55) tiene un piso de adentro de Entrañas (área 1497) a su altura.
--   5. Ventormenta sin el suelo escondido: la celda de Stephen Ryback (instructor de Cocina, z 99,7) ya no tiene el
--      piso de z≈59 que atravesaba casas y canales (el 80 % de los caminos a PNJ de la ciudad iba por ahí).
--   6. Forjaz: los 6 PNJ «sin camino» (Daryl Riknussun, Cocina, entre ellos) tienen a una celda un piso de la ciudad a
--      su altura (su puesto es un cuartito cerrado de menos de 200 nodos: el buscador debe buscar en anillos). La
--      altura de esos pisos es la exacta (bit 3): bajo la montaña (z≈717) la de la ciudad quedaba cortada a 590.
--   7. La pendiente: hay laderas marcadas (clase 3, casi cerradas) en los dos continentes, pocas.
-- Falla con HEAD (1.5.7): sin grafo ni índice nuevo (1, 2, 3), sin atributos (4, 7) y con el suelo de z≈59 (5).
PRUEBA_AREA("1.5.8 senderos")
PRUEBA_ENTRAR()
local format, floor, sqrt, abs, byte = string.format, math.floor, math.sqrt, math.abs, string.byte
local S = rawget(_G, "AlfaSenderos")

-- Los archivos de un paquete del dist, corridos en un entorno propio: lo que mandan a Agregar / AgregarPuertas.
local function textosDe(paquete)
  local datos = PY_ADDON_FILES and PY_ADDON_FILES(paquete)
  if type(datos) ~= "string" or datos == "" then return nil end
  local pos = 1
  local function pedazo()
    local dos = datos:find(":", pos, true)
    local largo = tonumber(datos:sub(pos, dos - 1))
    local s = datos:sub(dos + 1, dos + largo)
    pos = dos + largo + 1
    return s
  end
  pedazo()
  local out = { finos = {}, puertas = {} }
  while pos <= #datos do
    local ruta, src = pedazo(), pedazo()
    if ruta:match("%.lua$") then
      local fn = assert(loadstring(src, "@" .. ruta))
      setfenv(fn, { AlfaSenderos = {
        Agregar = function(m, t) out.mapa = m for k, v in pairs(t) do out.finos[k] = v end end,
        AgregarPuertas = function(m, t, v) out.mapa, out.version = m, v for k, x in pairs(t) do out.puertas[k] = x end end,
      } })
      fn()
    end
  end
  return out
end

-- base64 -> lista de bytes
local B64 = {}
do
  local abc = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  for i = 1, 64 do B64[byte(abc, i)] = i - 1 end
end
local function bytesDe(s)
  local out, n = {}, 0
  for i = 1, #s, 4 do
    local a, b, c, d = byte(s, i, i + 3)
    local v = B64[a] * 262144 + B64[b] * 4096 + (B64[c] or 0) * 64 + (B64[d] or 0)
    out[n + 1], out[n + 2], out[n + 3] = floor(v / 65536), floor(v / 256) % 256, v % 256
    n = n + (d == 61 and (c == 61 and 1 or 2) or 3)
  end
  for k = #out, n + 1, -1 do out[k] = nil end
  return out
end
local function lector(t)
  local L = { t = t, i = 1 }
  function L.sig() local v = t[L.i] L.i = L.i + 1 return v end
  function L.varint()
    local v, f = 0, 1
    while true do
      local x = L.sig()
      v = v + (x % 128) * f
      if x < 128 then return v end
      f = f * 128
    end
  end
  return L
end

-- Un pedazo fino hasta sus atributos: -> { orden = { {cel, capa}... }, z = {[cel*8+capa] = z}, attr = {}, area = {}, sabe }
local function leerFino(texto)
  local L = lector(bytesDe(texto))
  local ver = L.sig()
  if ver ~= 4 and ver ~= 5 then return nil end
  local l0, n = {}, 0
  while n < 4096 do
    local largo, v = L.varint(), L.sig()
    for q = n + 1, n + largo do l0[q] = v end
    n = n + largo
  end
  local z, orden, extras = {}, {}, {}
  local nr, cel = L.varint(), -1
  for _ = 1, nr do
    cel = cel + L.varint()
    local cab = L.sig()
    local extra = cab % 8
    local z0
    if floor(cab / 32) % 2 == 1 then z0 = L.sig() + L.sig() * 256 - 32768 z[cel * 8] = z0 end
    local function lados() local c = L.sig() local bits = c * 6 for _ = 1, floor((bits + 7) / 8) do L.sig() end end
    if floor(cab / 16) % 2 == 1 then lados() end
    for k = 1, extra do
      L.sig()
      local dz = L.sig() - 128
      if z0 then z[cel * 8 + k] = z0 + dz end
      lados()
      extras[#extras + 1] = cel * 8 + k
    end
  end
  for c = 0, 4095 do if l0[c + 1] % 2 == 1 then orden[#orden + 1] = c * 8 end end
  for _, k in ipairs(extras) do orden[#orden + 1] = k end
  local p = { orden = orden, z = z, attr = {}, area = {}, sabe = 0, l0 = l0, hay = {} }
  for _, k in ipairs(orden) do p.hay[k] = true end
  if ver >= 5 then
    local nz = L.varint()
    for _ = 1, nz do L.varint() end
    if nz > 1 then
      local q = 0
      while q < #orden do q = q + L.varint() L.sig() end
    end
  end
  if L.t[L.i] == 0xA6 then
    L.i = L.i + 1
    local sabe = L.sig()
    p.sabe = sabe
    local function tramos(fn)
      local q = 0
      while q < #orden do
        local largo, v = L.varint(), L.sig()
        for r = q + 1, q + largo do fn(orden[r], v) end
        q = q + largo
      end
    end
    if sabe % 4 > 0 then tramos(function(k, v) p.attr[k] = v end) end
    if floor(sabe / 4) % 2 == 1 then
      local na, areas = L.varint(), {}
      for a = 1, na do areas[a] = L.varint() end
      if na == 1 then for _, k in ipairs(orden) do p.area[k] = areas[1] end
      elseif na > 1 then tramos(function(k, v) p.area[k] = areas[v + 1] end) end
    end
    if floor(sabe / 8) % 2 == 1 then
      -- (las alturas exactas de los pisos de más a más de 127 yd de la capa 0: Forjaz bajo su montaña)
      local q = -1
      for _ = 1, L.varint() do
        q = q + L.varint()
        p.z[orden[q + 1]] = L.sig() + L.sig() * 256 - 32768
      end
    end
  end
  p.fin = L.i > #L.t or L.t[L.i] == nil
  return p
end

-- El grafo de un pedazo: -> { grupos = { {ids} }, cruces = {[id] = { {id2, costo} }}, costos = {[id] = {[id2] = c}} }
local function idDe(R, C, capa) return (R * 4096 + C) * 8 + capa end
local DR = { [0] = 0, 1, 1, 1, 0, -1, -1, -1 }
local DC = { [0] = 1, 0, 1, -1, -1, 0, -1, 1 }
local function leerPuertas(texto, clave)
  local L = lector(bytesDe(texto))
  if L.sig() ~= 1 then return nil end
  local B, A = floor(clave / 64), clave % 64
  local g = { grupos = {}, cruces = {}, costos = {} }
  for _ = 1, L.varint() do
    local k, ids = L.varint(), {}
    for q = 1, k do
      local v = L.sig() + L.sig() * 256
      local capa, cel = v % 8, floor(v / 8)
      local R, C = B * 64 + floor(cel / 64), A * 64 + cel % 64
      local id = idDe(R, C, capa)
      ids[q] = id
      local cr = {}
      for _ = 1, L.sig() do
        local e = L.sig()
        local d, k2 = e % 8, floor(e / 8)
        cr[#cr + 1] = { idDe(R + DR[d], C + DC[d], k2), L.varint() / 4 }
      end
      g.cruces[id] = cr
      g.costos[id] = {}
    end
    for a = 1, k - 1 do
      for b = a + 1, k do
        local c = L.varint() / 4
        g.costos[ids[a]][ids[b]], g.costos[ids[b]][ids[a]] = c, c
      end
    end
    g.grupos[#g.grupos + 1] = ids
  end
  g.fin = L.i > #L.t
  return g
end

local CEL = 1600 / 3 / 64
local function celda(x, y) return floor(2048 - x / CEL), floor(2048 - y / CEL) end
local function centroDe(id)
  local capa = id % 8
  local rc = (id - capa) / 8
  local R, C = floor(rc / 4096), rc % 4096
  return (2048 - R - 0.5) * CEL, (2048 - C - 0.5) * CEL, R, C
end

local MAPAS = { [0] = "Alfa_Senderos_Este", [1] = "Alfa_Senderos_Kalimdor", [2991] = "Alfa_Senderos_Zephras" }

PASO("1. El índice: grafo de puertas, formato y costos", function()
  REVISA(S and type(S.PUERTAS) == "table", "AlfaSenderos.PUERTAS no está (SenderosPartes.lua sin el grafo de puertas)")
  REVISA(S and S.FORMATO == 6, "AlfaSenderos.FORMATO no es 6: " .. tostring(S and S.FORMATO))
  local P, C = S and S.PENDIENTE, S and S.COSTO
  REVISA(type(P) == "table" and P[0] == 1 and P[1] > 1 and P[2] > P[1] and P[3] > P[2],
    "AlfaSenderos.PENDIENTE no va de 1 hacia arriba")
  REVISA(type(C) == "table" and C[0] == 1 and C[2] == 3 and C[3] == 0.8, "AlfaSenderos.COSTO no es el del buscador")
  for m, base in pairs(MAPAS) do
    local pq = S and S.PUERTAS and S.PUERTAS[m]
    REVISA(pq == base .. "_Puertas", format("mapa %d sin su paquete de puertas: %s", m, tostring(pq)))
    REVISA(pq and PY_ADDON_EXISTS(pq) == "1", format("%s no está en el dist como paquete a pedido", tostring(pq)))
  end
end)

local GRAFO = {}
PASO("2. El grafo de puertas de cada continente se lee entero y es de ida y vuelta", function()
  for m, base in pairs(MAPAS) do
    local t = textosDe(base .. "_Puertas")
    REVISA(t and next(t.puertas), format("mapa %d: el paquete %s_Puertas no trae pedazos", m, base))
    if t and next(t.puertas) then
      local g = { vec = {}, n = 0, pedazos = 0, malos = 0 }
      for clave, texto in pairs(t.puertas) do
        local p = leerPuertas(texto, clave)
        g.pedazos = g.pedazos + 1
        if not (p and p.fin) then g.malos = g.malos + 1 end
        for _, ids in ipairs(p and p.grupos or {}) do
          for _, i in ipairs(ids) do
            local l = {}
            for j, c in pairs(p.costos[i]) do l[#l + 1] = { j, c } end
            for _, x in ipairs(p.cruces[i]) do l[#l + 1] = x end
            g.vec[i] = l
            g.n = g.n + 1
          end
        end
      end
      local sinVuelta = 0
      for i, l in pairs(g.vec) do
        for _, x in ipairs(l) do
          local ok = false
          for _, y in ipairs(g.vec[x[1]] or {}) do if y[1] == i and abs(y[2] - x[2]) < 1e-6 then ok = true break end end
          if not ok then sinVuelta = sinVuelta + 1 end
        end
      end
      print(format("   mapa %d: %d pedazos, %d nodos-puerta, %d mal leídos, %d pasos sin su vuelta, versión %s",
        m, g.pedazos, g.n, g.malos, sinVuelta, tostring(t.version)))
      REVISA(g.malos == 0, format("mapa %d: %d pedazos del grafo no se leen enteros", m, g.malos))
      REVISA(sinVuelta == 0, format("mapa %d: %d pasos sin su vuelta", m, sinVuelta))
      REVISA(m == 2991 or g.n > 5000, format("mapa %d: solo %d nodos-puerta", m, g.n))
      GRAFO[m] = g
    end
  end
end)

-- A* en el grafo de puertas, de la puerta más cerca de un punto a la más cerca del otro (en sus pedazos)
local function puertaCerca(g, x, y)
  local mejor, md
  for i in pairs(g.vec) do
    local cx, cy = centroDe(i)
    local d = (cx - x) ^ 2 + (cy - y) ^ 2
    if not md or d < md then mejor, md = i, d end
  end
  return mejor, md and sqrt(md)
end
local function buscarForma(g, x1, y1, x2, y2)
  local a, da = puertaCerca(g, x1, y1)
  local b, db = puertaCerca(g, x2, y2)
  if not (a and b) then return nil end
  local gx, gy = centroDe(b)
  local function h(i) local cx, cy = centroDe(i) local dx, dy = abs(cx - gx), abs(cy - gy) return 0.8 * (math.max(dx, dy) + 0.41421356 * math.min(dx, dy)) end
  local G, cerrado, abiertos, vistas = { [a] = 0 }, {}, { a }, 0
  while #abiertos > 0 do
    local k, mejor = 1, nil
    for q = 1, #abiertos do
      local f = G[abiertos[q]] + h(abiertos[q])
      if not mejor or f < mejor then k, mejor = q, f end
    end
    local u = table.remove(abiertos, k)
    if not cerrado[u] then
      cerrado[u] = true
      vistas = vistas + 1
      if u == b then return G[u], vistas, da, db end
      for _, x in ipairs(g.vec[u]) do
        local v, nc = x[1], G[u] + x[2]
        if not cerrado[v] and (not G[v] or nc < G[v] - 1e-9) then
          if not G[v] then abiertos[#abiertos + 1] = v end
          G[v] = nc
        end
      end
    end
  end
  return nil, vistas
end

PASO("3. Buscar por niveles: la forma de caminatas largas mirando pocas puertas", function()
  -- (el último número: lo más que puede costar; el camino fino sin tope mide 4 989, 4 415 y 1 481 yd, y la red de
  -- los bots daba 29 143 y 30 855 yd en los dos primeros)
  local casos = {
    { 1, "Theramore (vuelo) → Dirge, Gadgetzan", -3825.4, -4516.6, -7168.3, -3850.3, 7000 },
    { 1, "Marjal 65,5 66,6 → Dirge, Gadgetzan", -4364.3, -4413.8, -7168.3, -3850.3, 7000 },
    { 0, "Ventormenta → Abadía de Villanorte", -8621.3, 402.4, -8913, -137, 2200 },
  }
  for _, cs in ipairs(casos) do
    local g = GRAFO[cs[1]]
    REVISA(g, cs[2] .. ": sin grafo")
    if g then
      local costo, vistas, da, db = buscarForma(g, cs[3], cs[4], cs[5], cs[6])
      local recta = sqrt((cs[5] - cs[3]) ^ 2 + (cs[6] - cs[4]) ^ 2)
      print(format("   %s: costo %s (recta %.0f yd), %s puertas vistas, puertas a %.0f y %.0f yd",
        cs[2], costo and format("%.0f", costo) or "—", recta, tostring(vistas), da or -1, db or -1))
      REVISA(costo, cs[2] .. ": el grafo no los une")
      if costo then
        REVISA(costo < cs[7], format("%s: %.0f de costo (tope %d)", cs[2], costo, cs[7]))
        REVISA(vistas < 20000, format("%s: %d puertas vistas", cs[2], vistas))
      end
    end
  end
end)

-- Los pedazos finos de un mapa (todas sus franjas), sin leer: [clave] = texto
local FINOS = {}
local function finos(m)
  if FINOS[m] then return FINOS[m] end
  local out = {}
  for _, p in ipairs(S and S.PARTES and S.PARTES[m] or {}) do
    local t = textosDe(p[1])
    for k, v in pairs(t and t.finos or {}) do out[k] = v end
  end
  FINOS[m] = out
  return out
end
local LEIDOS = {}
local function pedazoDe(m, R, C)
  local clave = floor(R / 64) * 64 + floor(C / 64)
  local id = m * 4096 + clave
  if LEIDOS[id] == nil then
    local t = finos(m)[clave]
    LEIDOS[id] = t and leerFino(t) or false
  end
  return LEIDOS[id] or nil, (R % 64) * 64 + (C % 64)
end
-- Los pisos de una celda: { {capa, z|nil, attr, area} }
local function pisos(m, x, y, dR, dC)
  local R, C = celda(x, y)
  R, C = R + (dR or 0), C + (dC or 0)
  local p, cel = pedazoDe(m, R, C)
  local out = {}
  if not p then return out end
  for capa = 0, 7 do
    local k = cel * 8 + capa
    if p.hay[k] then
      out[#out + 1] = { capa, p.z[k], p.attr[k] or 0, p.area[k] }
    end
  end
  return out, p
end
local function texto(l)
  local t = {}
  for _, q in ipairs(l) do t[#t + 1] = format("capa %d z %s %s área %s", q[1], q[2] and format("%.0f", q[2]) or "?",
    floor(q[3] / 4) % 2 == 1 and "adentro" or "afuera", tostring(q[4])) end
  return table.concat(t, "; ")
end

PASO("4. Atributos: el piso de Entrañas de Eunice Burch (Cocina) es de adentro y de Entrañas", function()
  local l, p = pisos(0, 1590.5, 277.0)
  print("   Eunice Burch (z −55): " .. texto(l))
  REVISA(p and p.fin, "el pedazo de Entrañas no se lee entero")
  REVISA(p and p.sabe % 8 == 7, "el pedazo no trae sus atributos (pendiente, adentro, área): " .. tostring(p and p.sabe))
  local hay = false
  for _, q in ipairs(l) do
    if q[2] and abs(q[2] - (-55.3)) <= 8 and floor(q[3] / 4) % 2 == 1 and q[4] == 1497 then hay = true end
  end
  REVISA(hay, "la celda de Eunice Burch no tiene un piso de adentro de Entrañas (área 1497) a su altura")
end)

PASO("5. Ventormenta: sin el suelo escondido bajo la ciudad", function()
  local l = pisos(0, -8610.9, 364.6)
  print("   Stephen Ryback (z 99,7): " .. texto(l))
  local escondido, calle = false, false
  for _, q in ipairs(l) do
    if q[2] and abs(q[2] - 59) < 6 then escondido = true end
    if q[2] == nil or abs(q[2] - 99.7) <= 10 then calle = true end
  end
  REVISA(#l > 0 and not escondido, "la celda del instructor de Cocina todavía tiene el suelo de z≈59 bajo la ciudad")
  REVISA(calle, "la celda del instructor de Cocina no tiene el piso de la ciudad")
end)

PASO("6. Forjaz: a una celda de los 6 PNJ hay piso de la ciudad a su altura", function()
  local pnj = { { 5125, -5033.0, -1139.4, 505.4 }, { 5133, -4653.3, -896.5, 502.3 }, { 5152, -4653.2, -893.6, 508.9 },
    { 5159, -4761.5, -1188.6, 509.5 }, { 5160, -4766.4, -1187.0, 502.8 }, { 5170, -4605.1, -1069.3, 503.7 } }
  for _, q in ipairs(pnj) do
    local hay = false
    for dR = -1, 1 do
      for dC = -1, 1 do
        for _, s in ipairs((pisos(0, q[2], q[3], dR, dC))) do
          if s[2] and abs(s[2] - q[4]) <= 8 and s[4] == 1537 then hay = true end
        end
      end
    end
    REVISA(hay, format("PNJ %d: ningún piso de Forjaz (área 1537) a una celda y a su altura", q[1]))
  end
end)

PASO("7. La pendiente: laderas marcadas, pocas", function()
  for _, m in ipairs({ 0, 1 }) do
    local cuenta, total, pedazos = { [0] = 0, 0, 0, 0 }, 0, 0
    local n = 0
    for clave, t in pairs(finos(m)) do
      n = n + 1
      if n % 7 == 0 then -- (uno de cada 7 pedazos: basta para contar)
        local p = leerFino(t)
        if p then
          pedazos = pedazos + 1
          for _, k in ipairs(p.orden) do
            local c = (p.attr[k] or 0) % 4
            cuenta[c] = cuenta[c] + 1
            total = total + 1
          end
        end
      end
    end
    print(format("   mapa %d (%d pedazos): pendiente 0: %d · 1: %d · 2: %d · 3: %d de %d nodos", m, pedazos,
      cuenta[0], cuenta[1], cuenta[2], cuenta[3], total))
    REVISA(cuenta[3] > 0, format("mapa %d: ninguna ladera muy empinada marcada", m))
    REVISA(total > 0 and (cuenta[2] + cuenta[3]) / total < 0.05, format("mapa %d: demasiadas laderas marcadas", m))
  end
end)

PRUEBA_FIN()
