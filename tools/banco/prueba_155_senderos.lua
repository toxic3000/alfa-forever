-- Prueba de la 1.5.5: costuras del mapa a pie (Senderos) y el puerto nuevo del este.
--
-- Pendiente de la 1.5.2 (docs/notas-1.5.2/senderos.md): cortes del mapa a pie que no existen en el
-- juego. El más claro: a las puertas de Forjaz, el paso entre una columna y una estatua que solo se
-- tocan por la esquina quedaba cerrado (las columnas finas de 1,04 yd solo se unían por el lado), así
-- que la entrada y un rincón de adentro eran dos zonas y la flecha usaba la red de antes. Ahora un
-- paso por la esquina une los pisos (tools/senderos_suelo.py, _diagonales); una pared de verdad tapa
-- también las esquinas y sigue cerrada.
--   1. Forjaz, de la puerta al rincón de adentro (tramo 461 → 479 de los bots): hay camino.
--   2. Forjaz, del rincón a la ciudad (479 → 724): hay camino.
--   2b. Un sendero angosto tallado en un risco (Kalimdor, la meseta del tramo 496 de los bots): la
--      pendiente de una columna fina era la del triángulo más empinado de los dos que la tocan; ahora
--      es la del triángulo donde cae su centro (tools/senderos_terreno.py, _pend_celda).
--   3. Dalaran (cerrada por su cúpula) sigue cerrada: «sinCamino» al instante.
--   4. La Muralla de Cringris sigue cerrada (pared de verdad, sin hueco): «sinCamino».
--   5. El puerto nuevo del este (zona 2548): del pueblo al muelle del barco de Puerto Bonvapor hay
--      camino a pie, corto (no da la vuelta nadando).
--   5b. Ventormenta → la Abadía de Villanorte (bug de Toxic): afuera y sin tu altura, la salida era el
--      suelo escondido bajo la ciudad (otra zona) y la flecha seguía la red de antes por Villadorada.
--      Ahora, si el piso adivinado no se une con la llegada, cuentan los otros (Senderos.lua, buscar).
--   5c. Caminatas largas (Lago Bermejo → el puerto del este; Trabalomas → Tirisfal): antes «lejos»
--      (el tope de 120 000 celdas) y la red de antes; ahora con camino (menos prisa y el corredor).
--   6. Una caminata normal (Villadorada → Abadía de Villanorte) no se alarga.
--   7. Lo que pesan los paquetes: no más de 5 % sobre la 1.5.4.
-- Falla con HEAD: los pasos 1 y 2 dicen «sinCamino» (dos zonas), el 2b «sinDatos» (la meseta no tenía
-- zona propia), el 5b «sinCamino» desde la calle de Ventormenta y el 5c «lejos».
PRUEBA_AREA("1.5.5 senderos")
local f = io.open("tools/banco/serie150_comun.lua", "rb") assert(loadstring(f:read("*a"), "@serie150_comun.lua"))() f:close()
PRUEBA_ENTRAR()
local N = AlfaNucleo
local V = N.Viaje
local VP = V and V._p
local format, sqrt = string.format, math.sqrt

REVISA(V and VP and type(V.Sendero) == "function", "falta N.Viaje o los Senderos")
if not (V and VP and type(V.Sendero) == "function") then PRUEBA_FIN() return end

UnitFactionGroup = function() return "Alliance", "Alianza" end
-- (pasa la entrada: los primeros 30 s una búsqueda larga se deja para después)
TIEMPO(32)
-- (sin viaje de la entrada: la flecha no le gana el turno a las búsquedas de la prueba)
if VP.OlvidarDestino then VP.OlvidarDestino() end
if VP.S then VP.S.legs, VP.S.camino = nil, nil end

local function sendero(c, x1, y1, x2, y2, z2)
  local pts, info
  for _ = 1, 600 do
    pts, info = V.Sendero(c, x1, y1, x2, y2, nil, nil, z2)
    if pts or info ~= "buscando" then break end
    RUN_TIMERS(1)
  end
  return pts, info
end
local function nodos() return V.SenderosMedidas().nodos or 0 end
local function recta(x1, y1, x2, y2) return sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) end

PASO("1. Forjaz: de la puerta al rincón de adentro (tramo 461 → 479 de los bots)", function()
  local antes = nodos()
  local pts, info = sendero(0, -5074, -805.2, -4840.7, -857.1)
  print(format("Forjaz 461 → 479: %s, %d celdas", tostring(info), nodos() - antes))
  REVISA(pts, "sin camino de la puerta de Forjaz al rincón de adentro: " .. tostring(info))
  if type(info) == "number" then
    -- (los bots: 290 yd)
    REVISA(info < 290 * 1.5, format("el camino mide %.0f yd (los bots, 290)", info))
  end
end)

PASO("2. Forjaz: del rincón a la ciudad (tramo 479 → 724)", function()
  local pts, info = sendero(0, -4840.7, -857.1, -4911, -1151.2)
  print(format("Forjaz 479 → 724: %s", tostring(info)))
  REVISA(pts, "sin camino del rincón de Forjaz a la ciudad: " .. tostring(info))
end)

PASO("2b. Kalimdor: el sendero que sube a la meseta (tramo 492 → 496 de los bots)", function()
  -- (arriba de la meseta, a ~187 yd de altura; abajo, al pie del risco, el suelo está a ~150)
  local pts, info = sendero(1, -226, -3906, -250.9, -4010.2, 186.7)
  -- (la celda de llegada: arriba hay celdas; con HEAD la meseta no tenía zona y la llegada era la
  -- celda con suelo más cerca, al pie del risco)
  local R, C = V.SenderoMeta()
  local d = math.huge
  if R then local cx, cy = VP.Senderos.Centro(R, C) d = recta(cx, cy, -250.9, -4010.2) end
  print(format("Meseta: %s, llega a %.0f yd de arriba", tostring(info), d))
  REVISA(pts, "sin camino por el sendero de la meseta: " .. tostring(info))
  REVISA(d < 10, format("el camino no sube a la meseta: llega a %.0f yd de arriba", d))
end)

PASO("3. Dalaran sigue cerrada por su cúpula", function()
  local antes = nodos()
  local pts, info = sendero(0, 209, 189, 270.8, 320.8, 41.9)
  local vistas = nodos() - antes
  print(format("Dalaran: %s, %d celdas", tostring(pts and "un camino" or info), vistas))
  REVISA(not pts and info == "sinCamino", "Dalaran se abrió: " .. tostring(pts and "hay camino" or info))
  REVISA(vistas == 0, format("para decir «sin camino» recorrió %d celdas", vistas))
end)

PASO("4. La Muralla de Cringris sigue cerrada (pared de verdad)", function()
  -- (de la red de bots: tramo 1246 → 1258; el punto 1258 queda del otro lado de la muralla)
  local pts, info = sendero(0, -458, 880, -719, 1479)
  print(format("Muralla: %s", tostring(pts and "un camino" or info)))
  REVISA(not pts and info == "sinCamino", "la muralla se abrió: " .. tostring(pts and "hay camino" or info))
end)

PASO("5. El puerto nuevo del este: del pueblo al muelle del barco", function()
  -- muelle del barco a Puerto Bonvapor (Alfa_Viajes/Transportes.lua, 11391): -8229,2, -5787,5 (z 6)
  local x1, y1, x2, y2 = -7929, -5779, -8229.2, -5787.5
  local pts, info = sendero(0, x1, y1, x2, y2, 6.1)
  print(format("Puerto del este: %s", tostring(info)))
  REVISA(pts, "sin camino al muelle del puerto del este: " .. tostring(info))
  if type(info) == "number" then
    REVISA(info < recta(x1, y1, x2, y2) * 1.8, format("al muelle: %.0f yd (la recta, %.0f): da la vuelta", info, recta(x1, y1, x2, y2)))
  end
end)

PASO("5b. Ventormenta → la Abadía de Villanorte (agua del Hermano Danil): por Senderos, sin bajar a Villadorada", function()
  -- Bug de Toxic (1.5.4): en la calle de Ventormenta (afuera, sin tu altura: el juego da z = 0) el
  -- piso de salida se escogía «de terreno», y en la ciudad eso es el suelo escondido bajo las calles
  -- (otra zona del mapa a pie): «sin camino» al instante y la flecha seguía la red de antes, que
  -- baja hasta Villadorada y vuelve a subir (~2,6 veces la recta).
  local antesI, antesA = rawget(_G, "IsIndoors"), V.Altura
  IsIndoors = function() return false end
  V.Altura = function() return nil end
  local ok, err = pcall(function()
    -- (la abadía: el Hermano Danil vende el agua de manantial, objeto 159; AlfaDatos, PNJ 152)
    local x2, y2 = -8902, -113
    for _, s in ipairs({ { -8830, 640, "el Distrito de Mercaderes" }, { -9000, 480, "la puerta de la ciudad" } }) do
      local pts, info = sendero(0, s[1], s[2], x2, y2)
      local r = recta(s[1], s[2], x2, y2)
      print(format("Ventormenta (%s) → Abadía: %s yd (la recta, %.0f)", s[3], tostring(info), r))
      REVISA(pts, format("sin camino a pie desde %s a la Abadía: %s (la flecha seguía la red de antes, por Villadorada)", s[3], tostring(info)))
      if type(info) == "number" then
        -- (entre las dos hay una sierra de ~250 yd de alto: el camino la rodea por el puente de
        -- Villanorte; la red de antes, por Villadorada, mide ~2,6 veces la recta)
        REVISA(info < r * 1.6, format("desde %s: %.0f yd, %.1f veces la recta", s[3], info, info / r))
      end
    end
    -- (con tu altura: una que no calza con ningún piso, entre el suelo escondido (59,5) y la calle
    -- (94,4), tomaba el más cercano, el escondido; ahora el más cercano de los que tienen camino)
    for _, z in ipairs({ 75, 94.4 }) do
      V.Altura = function() return z end
      -- (otra llegada, a unos pasos: que no reuse el camino de arriba)
      local pts, info = sendero(0, -8834, 644, x2 + 15, y2 + 10)
      print(format("Ventormenta (calle, altura %.1f) → Abadía: %s", z, tostring(info)))
      REVISA(pts, format("con la altura %.1f en la calle de Ventormenta: %s", z, tostring(info)))
    end
  end)
  IsIndoors, V.Altura = antesI, antesA
  if not ok then error(err, 0) end
end)

PASO("5c. Caminatas largas: de Lago Bermejo al puerto del este y de Trabalomas a Tirisfal", function()
  -- Análisis de navegación (docs/notas-1.5.5/analisis-navegacion.md, punto 3): 4 de 42 viajes reales
  -- llegaban al tope de la búsqueda («lejos») y la flecha seguía la red de antes entera. Ahora una
  -- caminata larga busca con menos prisa (W_LARGA) y, si aun así llega al tope, otra vez por el
  -- corredor de la red de antes, con lo que falta por ese camino como estimación.
  if VP.PrepararCaminos then for _ = 1, 60 do if VP.PrepararCaminos() then break end RUN_TIMERS(1) end end
  local m = V.SenderosMedidas()
  for _, t in ipairs({ { -9250, -2150, -8229.2, -5787.5, "Lago Bermejo → el puerto del este" },
                       { -814, -560.3, 848.6, 22.1, "Trabalomas → Tirisfal" } }) do
    local n0, c0 = m.nodos, m.porCorredor or 0
    local pts, info
    for _ = 1, 3000 do
      pts, info = V.Sendero(0, t[1], t[2], t[3], t[4])
      if pts or info ~= "buscando" then break end
      RUN_TIMERS(1)
    end
    local r = recta(t[1], t[2], t[3], t[4])
    print(format("%s: %s (la recta, %.0f), %d celdas, por el corredor: %d", t[5], tostring(info), r, m.nodos - n0, (m.porCorredor or 0) - c0))
    REVISA(pts, format("%s: %s (la flecha seguía la red de antes)", t[5], tostring(info)))
    if type(info) == "number" then
      REVISA(info < r * 1.6, format("%s: %.0f yd, %.1f veces la recta", t[5], info, info / r))
    end
  end
end)

PASO("6. Una caminata normal no se alarga (Villadorada → Abadía de Villanorte)", function()
  local antes = nodos()
  local pts, info = sendero(0, -9464, 24, -8913, -133)
  local vistas = nodos() - antes
  print(format("Villadorada → Abadía: %s yd, %d celdas", tostring(info), vistas))
  REVISA(pts, "sin camino de Villadorada a la Abadía: " .. tostring(info))
  -- (1.5.4: 735 yd por el camino; 1.5.5: 673, sube por la loma junto al puente de Villanorte)
  REVISA(type(info) == "number" and info > 600 and info < 770, format("el camino mide %s yd (1.5.4: 735; la recta, 573)", tostring(info)))
end)

PASO("7. Lo que pesan los paquetes (no más de 5 % sobre la 1.5.4)", function()
  -- (1.5.8, senderos: cada nodo lleva sus atributos —pendiente, de adentro, área y las alturas exactas—; en los
  -- continentes los compensa quitar las zonas escondidas, en Zephras no hay: ahí el tope sube a 13 %)
  local antes = { Este = { 0, 4501612 }, Kalimdor = { 1, 5368244 }, Zephras = { 2991, 177075, 1.13 } }
  for nombre, t in pairs(antes) do
    local total = 0
    -- (1.5.7: cada paquete va en franjas, cada una en su carpeta: AlfaSenderos.PARTES)
    local partes = rawget(_G, "AlfaSenderos") and AlfaSenderos.PARTES and AlfaSenderos.PARTES[t[1]] or { { "Alfa_Senderos_" .. nombre } }
    for k, p in ipairs(partes) do
      for j = (#partes > 1 and k or 1), (#partes > 1 and k or 9) do
        local fh = io.open(format("src/%s/Mapa%d_%d.lua", p[1], t[1], j), "rb")
        if not fh then break end
        total = total + #fh:read("*a")
        fh:close()
      end
    end
    print(format("Alfa_Senderos_%s: %d bytes (1.5.4: %d, %+.1f %%)", nombre, total, t[2], (total / t[2] - 1) * 100))
    REVISA(total > 0 and total <= t[2] * (t[3] or 1.05), format("el paquete %s pesa %d bytes (1.5.4: %d)", nombre, total, t[2]))
  end
end)

PRUEBA_FIN()
