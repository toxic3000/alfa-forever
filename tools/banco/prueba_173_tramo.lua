-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.3 (4): «Tu ruta» cuenta el primer tramo por el camino real.
--
-- De una parada a otra, lo que va de la parada a la salida de su pedazo del mapa a pie se contaba en línea recta. Con un cerro
-- en medio se quedaba corto: de -1511, -2170 a -2087, -2029 decía 641 yd y se caminan 1306. Por eso Alfa metía sola a tu
-- ruta, «de paso», las misiones de la Cala de Faldir, y son de 8 a 12 minutos más.
--   1. los casos medidos: lo que cuenta es lo que se camina, en los dos sentidos
--   2. en pares de misiones al azar, casi ninguno se queda corto (9 de 120 antes)
--   3. a una saliente se llega dejándose caer: no cuenta la vuelta de salir
--   4. con prisa, un viaje ya preguntado no se pregunta otra vez; sin prisa, sí
PRUEBA_AREA("1.7.3 el primer tramo")
local fmt, sqrt = string.format, math.sqrt
dofile("tools/banco/ruta170.lua")
local T = R170
local N = T.Entrar()
local V, Cr = N.Viaje, T.Ru.Cerrar
local P = V._p
P.Anclas(true)
AlfaDatos.Cargar()

local function par(c, x1, y1, x2, y2)
  P.sincrono = true
  V.MedirCaminatas(c, x2, y2, { { x1, y1 }, finos = true })
  local dice, exacto = V.CostoCaminar(c, x1, y1, x2, y2)
  P.sincrono = nil
  return dice, exacto
end
local function fino(c, x1, y1, x2, y2)
  local pts = CAMINO_BUENO({ c = c, wx = x1, wy = y1 }, { c = c, wx = x2, wy = y2 })
  return pts and LARGO(pts) or nil
end

PASO("1. los casos medidos, en los dos sentidos", function()
  for _, k in ipairs({ { 0, -1511, -2170, -2087, -2029 }, { 0, -2086, -2029, -1510, -2171 }, { 0, 1627, 277, -7, -899 }, { 1, -956, 252, 124, 1236 } }) do
    local dice, exacto = par(unpack(k))
    local son = fino(unpack(k))
    REVISA(exacto == true and son and dice >= son * 0.8 and dice <= son * 1.4, fmt("de %.0f, %.0f a %.0f, %.0f dice %.0f yd (medido: %s) y son %.0f",
      k[2], k[3], k[4], k[5], dice or -1, tostring(exacto), son or -1))
  end
end)

PASO("2. pares de misiones al azar: casi ninguno se queda corto", function()
  local lug = { [0] = {}, [1] = {} }
  AlfaDatos.Cada("misiones", function(id)
    local ok, m = pcall(AlfaDatos.Mision, id)
    local nivel = ok and m and (m.nivel or m.level)
    if nivel and nivel >= 20 and nivel <= 45 then
      for _, r in ipairs(m.inicio or {}) do
        local l = AlfaDatos.Lugares(r)
        local p = l and l[1]
        local c, x, y = p and (p.c or p.mapa or p[1]), p and (p.wx or p.x or p[2]), p and (p.wy or p.y or p[3])
        if lug[c] and type(x) == "number" then lug[c][#lug[c] + 1] = { x, y } end
      end
    end
  end)
  math.randomseed(173)
  local casos = {}
  for c = 0, 1 do
    local n, i = #lug[c], 0
    while n > 10 and i < 60 do
      local a, b = lug[c][math.random(n)], lug[c][math.random(n)]
      local d = sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2)
      if d > 300 and d < 2500 then i = i + 1 casos[#casos + 1] = { c, a[1], a[2], b[1], b[2] } end
    end
  end
  local dijo, n, cortos, peor = {}, 0, 0, ""
  for i, k in ipairs(casos) do dijo[i] = { par(unpack(k)) } end
  for i, k in ipairs(casos) do
    local son = fino(unpack(k))
    if son and dijo[i][2] == true then
      n = n + 1
      if dijo[i][1] < son * 0.75 then
        cortos = cortos + 1
        peor = fmt("%.0f, %.0f a %.0f, %.0f: %.0f y son %.0f", k[2], k[3], k[4], k[5], dijo[i][1], son)
      end
    end
  end
  print(fmt("TRAMOS %d medidos; cortos de más de 25 %%: %d", n, cortos))
  REVISA(n >= 100, "solo se midieron " .. n)
  REVISA(cortos <= 3, fmt("%d de %d se quedan cortos más de 25 %% (tope 3): %s", cortos, n, peor))
end)

PASO("3. a una saliente se llega dejándose caer", function()
  local dice, exacto = par(0, -876, -3902, -2357, -2423) -- (bajo el Puente Thandol)
  local son = fino(0, -876, -3902, -2357, -2423)
  REVISA(exacto == true and son and dice <= son * 1.3, fmt("dice %.0f yd (medido: %s) y son %.0f", dice or -1, tostring(exacto), son or -1))
end)

PASO("4. con prisa, un viaje se pregunta una vez", function()
  local est, n = V.Estimar, 0
  V.Estimar = function(...) n = n + 1 return est(...) end
  local a, b = { map = 1417, x = 46, y = 47 }, { map = 1429, x = 42, y = 65 }
  Cr.Prisa(60)
  Cr.Medidor({ a, b }, nil, function() end)
  local una = n
  Cr.Medidor({ a, b }, nil, function() end)
  REVISA(una > 0, "la prueba necesita un viaje que se pregunte")
  REVISA(n == una, fmt("con prisa lo preguntó otra vez (%d y luego %d)", una, n - una))
  Cr.Prisa(nil)
  Cr.Medidor({ a, b }, nil, function() end)
  V.Estimar = est
  REVISA(n > una, "sin prisa usó lo de antes")
end)
PRUEBA_FIN()
