-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.2 (18, 19 y 20): la flecha escoge el piso por donde se llega a pie, no solo por la altura.
--
-- Cada destino, como lo da la guía (AlfaDatos: su lugar y, si la sabe, su altura), con su altura de verdad (VMaNGOS y
-- CMaNGOS). Antes, en 220 lugares de 27 261 la flecha llegaba a otro piso (tools/senderos_medir.py pisos):
--   1. hay un piso a su altura a dos pasos y llegaba al de abajo (los druidas de las Cuevas de los Lamentos, arriba)
--   2. Foggy MacKreel (2696), en su pedazo de puente roto: se llega al puente de donde se brinca, no al fondo del barranco
--   3. en una repisa: a la orilla desde donde te dejas caer
--   4. los magos del Santuario de Ventormenta: a la puerta del portal, en lo alto de la torre
--   5. en el fondo del agua: a la superficie justo encima
--   6. lo que ya estaba bien sigue igual, y un destino a otra altura en la misma celda no usa el renglón
PRUEBA_AREA("1.7.2 pisos")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local V = N.Viaje
local P = V._p
local Se = P.Senderos
local format, abs, sqrt = string.format, math.abs, math.sqrt
P.sincrono = true

-- A dónde llega el camino de (x1, y1) a (x2, y2): z del piso (nil: celda de un solo piso), x, y | false, motivo
local function llega(c, x1, y1, x2, y2, z)
  local pts, yd = V.Sendero(c, x1, y1, x2, y2, nil, nil, z)
  if not pts then return false, yd end
  local R, C, k, alto = V.SenderoMeta()
  local cx, cy = Se.Centro(R, C)
  return alto or nil, cx, cy, yd
end

-- Un destino con la altura que sabe Alfa; `punto`: a dónde hay que llegar, con su altura
local function REVISA_PISO(quien, c, desde, meta, punto)
  local z, x, y = llega(c, desde[1], desde[2], meta[1], meta[2], meta[3])
  if not REVISA(z ~= false, quien .. ": sin camino (" .. tostring(x) .. ")") then return end
  REVISA(sqrt((x - punto[1]) ^ 2 + (y - punto[2]) ^ 2) <= 14 and (not z or abs(z - punto[3]) <= 8),
    format("%s: llega a %.0f,%.0f z %s y a pie se llega por %.0f,%.0f z %d", quien, x, y, z and format("%.0f", z) or "?", punto[1], punto[2], punto[3]))
end

PASO("1. Hay un piso a su altura a dos pasos", function()
  REVISA_PISO("Nalpak (5767)", 1, { -740, -2110 }, { -797, -2037, 97 }, { -812, -2046, 97 })
  REVISA_PISO("Ebru (5768)", 1, { -740, -2110 }, { -802, -2039, 97 }, { -812, -2046, 97 })
end)

PASO("2. MacKreel: el puente de donde se brinca, no el fondo del barranco", function()
  REVISA_PISO("Foggy MacKreel (2696)", 0, { -2480, -2500 }, { -2357, -2423, 75 }, { -2329, -2420, 83 })
end)

PASO("3. En una repisa: la orilla desde donde te dejas caer", function()
  REVISA_PISO("la veta de las Estepas Ardientes", 0, { -6690, -1900 }, { -6737, -1686, 219 }, { -6679, -1679, 233 })
end)

PASO("4. El Santuario de los magos, por el portal de la torre", function()
  REVISA_PISO("Maginor Dumas (331)", 0, { -8832, 622 }, { -9012, 867, 30 }, { -9021, 879, 151 })
  REVISA_PISO("su instructora (5498)", 0, { -8832, 622 }, { -9006, 885, 30 }, { -9021, 879, 151 })
  REVISA_PISO("Haleh (10929), por la runa de Mazthoril", 1, { 5960, -4320 }, { 6110, -4189 }, { 5896, -4054, 596 })
end)

PASO("5. En el fondo del agua: la superficie de encima", function()
  REVISA_PISO("el artefacto de los Atal'ai (30854)", 0, { -10450, -3600 }, { -10383, -3773, -1 }, { -10379, -3771, 19 })
end)

PASO("6. Solo lo de la tabla: a otra altura, el piso de siempre", function()
  local antes = rawget(Se, "Llegada")
  if not REVISA(type(antes) == "function", "no hay tabla de llegadas (Se.Llegada)") then return end
  local n, clase = Se.Llegada(0, -2357, -2423, 75)
  REVISA(clase == "p" and #n == 1, "MacKreel no sale de la tabla")
  for _, z in ipairs({ 40, 110, false }) do
    local a, c1 = Se.Llegada(0, -2357, -2423, z or nil)
    local b = Se.Cercanos(0, -2357, -2423, 6, z or nil)
    local igual = #a == #b
    for i = 1, #a do igual = igual and b[i] and a[i][1] == b[i][1] and a[i][2] == b[i][2] and a[i][3] == b[i][3] end
    REVISA(igual and not c1, "con la altura " .. tostring(z) .. " en su misma celda también usa su renglón")
  end
  -- Si el mapa a pie cambia y ahí ya no hay un piso a esa altura, no cuenta
  local S0 = AlfaSenderos.LLEGADAS
  REVISA(type(S0[0]) == "string" and type(S0[1]) == "string", "faltan las llegadas de un continente")
end)

PRUEBA_FIN("1.7.2 pisos")
