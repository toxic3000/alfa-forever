-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.1 (mejora 14): lo que la flecha promete se parece a lo que tardas.
--
-- La flecha decía las yardas entre tu paso, como si nada te detuviera; peleando y recogiendo por el camino tardas más. Aquí se
-- camina siguiendo la flecha con peleas a medio camino (inventadas, distintas en cada viaje, siempre las mismas en cada corrida)
-- y se compara el tiempo que dijo al hallar su camino con el que se tardó.
--   * desde el cuarto viaje, el error en medio es menor al 20 % y lo prometido no se queda corto siempre
--   * sin nada que lo detenga, a otro personaje no se le infla el tiempo
--   * irte por un café a medio camino, o cambiar de destino, no cuenta
--   * se guardan 24 viajes como mucho, en pocos bytes
-- Falla con la 1.9.0 (promete lo mismo siempre).
PRUEBA_AREA("1.9.1 tiempo")
local format, abs = string.format, math.abs
JUGADOR_TOXIC()
local A = { c = 1, wx = -441, wy = -2596 }
local LUGARES = { { 1, -441, -2596 }, { 1, -960, -2700 }, { 1, -600, -3300 }, { 1, -100, -3000 } }
local cam = CAMINANTE({ c = A.c, wx = A.wx, wy = A.wy, fps = 10, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = true })
local V = AlfaNucleo.Viaje
local P = V._p
RELOJ_CONTADO(0.01)

local azar = 7
local function dado(a, b) azar = (azar * 16807) % 2147483647 return a + azar % (b - a + 1) end
local ahi = 1
-- -> prometido, real (sin el café) | nil
local function viaje(pelea, cafe)
  local sig = ahi % #LUGARES + 1
  local a, b = LUGARES[ahi], LUGARES[sig]
  ahi = sig
  cam:Poner(a[1], a[2], a[3], true)
  cam:Destino({ c = b[1], wx = b[2], wy = b[3], nombre = "Viaje " .. sig })
  cam:Andar(2, "quieto")
  local g = V.CaminoFlecha()
  if not (g and g.fuente == "senderos" and g.yardas) then return nil end
  local promete, t0, resta = V.SegundosFlecha(g.yardas, true), NOW, 0
  for n = 1, 60 do
    if cam:Andar(dado(12, 24), "flecha") then return promete, NOW - t0 - resta end
    if pelea then
      CON(_G, { InCombatLockdown = function() return true end, UnitAffectingCombat = function() return true end }, function() cam:Andar(dado(5, 13), "quieto") end)
      cam:Andar(2, "quieto") -- (recoger)
    end
    if cafe and n == 2 then local t1 = NOW cam:Andar(cafe, "quieto") resta = NOW - t1 end
  end
  return nil
end
local function mediana(t) table.sort(t) return t[math.floor((#t + 1) / 2)] or 9 end
local function guardados() local g = P.Personaje().cumple return type(g) == "table" and g or {} end

PASO("peleando por el camino, desde el cuarto viaje dice la verdad", function()
  viaje(true) -- (uno de calentamiento: al llegar por primera vez la guía de Alfa pone su propio destino)
  ahi = 1
  P.Personaje().cumple = nil
  local antes, luego, cortos = {}, {}, 0
  for k = 1, 11 do
    local p, r = viaje(true)
    REVISA(p ~= nil, format("el viaje %d no llegó o no tuvo camino", k))
    if p then
      print(format("MEDIDA TIEMPO viaje %d: prometió %.0f s, tardó %.0f s (%+.0f %%)", k, p, r, (p - r) / r * 100))
      local t = k <= 3 and antes or luego
      t[#t + 1] = abs(p - r) / r
      if k > 3 and p < r then cortos = cortos + 1 end
    end
  end
  local a, l = mediana(antes), mediana(luego)
  print(format("MEDIDA TIEMPO error en medio: los 3 primeros %.0f %%, los demás %.0f %%; se quedó corto %d de %d", a * 100, l * 100, cortos, #luego))
  REVISA(l < 0.20, format("el error en medio es de %.0f %% (menos de 20)", l * 100))
  REVISA(cortos < #luego, "siempre promete menos de lo que tarda")
end)

PASO("un café o un cambio de destino no cuentan", function()
  local n0 = #guardados()
  local f0 = V.Segundos(700)
  viaje(true, 400)
  local ultimo = guardados()[#guardados()]
  print("MEDIDA TIEMPO con 400 s parado a medio camino: " .. tostring(ultimo))
  local _, _, real = tostring(ultimo):match("(%d+),(%d+),(%d+)$")
  REVISA(real and tonumber(real) < 300, "el café entró en la cuenta: " .. tostring(ultimo))
  REVISA(abs(V.Segundos(700) - f0) < f0 * 0.15, format("un viaje raro movió la cuenta de %.0f a %.0f s", f0, V.Segundos(700)))
  -- a medio camino, otro destino
  n0 = #guardados()
  local a, b, c = LUGARES[1], LUGARES[2], LUGARES[3]
  cam:Poner(a[1], a[2], a[3], true)
  cam:Destino({ c = 1, wx = b[2], wy = b[3], nombre = "Uno" })
  cam:Andar(20, "flecha")
  cam:Destino({ c = 1, wx = c[2], wy = c[3], nombre = "Otro" })
  cam:Andar(5, "flecha")
  REVISA(#guardados() == n0, "un viaje sin terminar se contó")
  ahi = 1
end)

PASO("a quien nada lo detiene no se le infla", function()
  P.Personaje().cumple = nil
  local e = {}
  for _ = 1, 6 do
    local p, r = viaje(false)
    if p then e[#e + 1] = abs(p - r) / r end
  end
  print(format("MEDIDA TIEMPO sin peleas: error en medio %.0f %%, %d viajes", mediana(e) * 100, #e))
  REVISA(#e == 6 and mediana(e) < 0.10, "sin peleas el tiempo salió mal")
end)

-- Las 10 caminatas que guardó su partida del 24/12 (lo previsto y lo que tardó), en orden.
PASO("con viajes que no se parecen, corregir no es peor que no corregir", function()
  local C = P.Cumple
  local CAMINATAS = { { 56, 183 }, { 204, 563 }, { 31, 36 }, { 24, 72 }, { 326, 849 }, { 265, 372 }, { 37, 41 }, { 19, 30 }, { 22, 24 }, { 43, 45 } }
  local con, sin, l = {}, {}, {}
  for _, x in ipairs(CAMINATAS) do
    local copia = {}
    for i, t in ipairs(l) do copia[i] = t end
    P.Personaje().cumple = copia
    con[#con + 1] = abs(x[1] * C.Factor("pie") - x[2]) / x[2]
    sin[#sin + 1] = abs(x[1] - x[2]) / x[2]
    l[#l + 1] = format("pie,%d,%d,%d", x[1], x[1], x[2])
  end
  P.Personaje().cumple = nil
  local a, b = mediana(con), mediana(sin)
  print(format("MEDIDA TIEMPO sus 10 caminatas: error en medio %.0f %%, sin corregir %.0f %%", a * 100, b * 100))
  REVISA(a <= b, format("corregir (%.0f %%) es peor que no corregir (%.0f %%)", a * 100, b * 100))
end)

PASO("guarda poco, con tope, y lo dañado no truena", function()
  local C = P.Cumple
  REVISA(C ~= nil, "no hay P.Cumple")
  if not C then return end
  P.Personaje().cumple = { "x", 5, "pie,0,0,0", "pie,100,100,150", "pie,100,100,150", "pie,100,100,150" }
  REVISA(abs(C.Factor("pie") - 1.5) < 0.01, "con renglones dañados el factor es " .. tostring(C.Factor("pie")))
  REVISA(C.Factor("montado") == 1, "lo de a pie se le contó a la montura")
  P.Personaje().cumple = nil
  local t = NOW
  for k = 1, 40 do
    for yd = 700, 0, -7 do t = t + 1 C.Paso(1, k * 10, 5, yd, t) end
  end
  local g, bytes = guardados(), 0
  for i = 1, #g do bytes = bytes + #g[i] end
  print(format("MEDIDA TIEMPO tras 40 viajes: %d guardados, %d bytes", #g, bytes))
  REVISA(#g == C.TOPE and bytes < 600, format("%d guardados, %d bytes", #g, bytes))
end)

PASO("el ratón sigue siendo del jugador", function() RATON_LIMPIO("al final") end)
PRUEBA_FIN("1.9.1 tiempo")
