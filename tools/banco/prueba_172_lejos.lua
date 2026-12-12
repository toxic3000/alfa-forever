-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.2 (21): los viajes largos de la Horda (40 medidos con analisis159b_nav_planes.lua).
--
-- 39 de 40 iban por la mejor opción. El malo: del Pantano de las Penas a las Estepas Ardientes, la flecha volaba a Flama
-- Cresta porque creía caminar 1499 yd al bajar y son 4078: 817 s por 466. La medida de un lugar al destino
-- (V.MedirCaminatas) le sumaba la recta a cualquier puerta de su pedazo del mapa a pie, aunque hubiera una sierra en medio.
--   1. cada maestro de vuelo, muelle y portal trae lo que cuesta ir de él a cada puerta de su pedazo
--   2. lo medido hacia un destino ya no se queda corto
--   3. ese viaje vuela a donde conviene
--   4. si el camino es el mismo, el plan toma lo medido: dice lo que de verdad se camina
--   6. también si lo supuesto salió del costo rápido (1358 yd) y la flecha ya midió otra cosa (1958)
PRUEBA_AREA("1.7.2 lejos")
local format, abs, sqrt = string.format, math.abs, math.sqrt
JUGADOR({ bando = "Horda", nivel = 35, vuelos = {} })
local DE, A = { c = 0, wx = -10229, wy = -3320 }, { c = 0, wx = -6767, wy = -3134 }
local cam = CAMINANTE({ c = DE.c, wx = DE.wx, wy = DE.wy, fps = 20 })
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local V = N.Viaje
local P = V._p
V.Cargar()
P.Anclas(true)
local red = P.Red()
local conoce, nodo = {}, {}
for _, nd in ipairs(red.lista) do
  nodo[nd.id] = nd
  if (nd.faccion == nil or nd.faccion == 3 or nd.faccion == 2) and not nd.clase then conoce[nd.id] = true end
end
AlfaCharDB.alfaViaje.conocidos = conoce
P.Olvidar()

-- Lo que de verdad se camina (CAMINO_BUENO empieza de cero: olvida lo medido; por eso, siempre al final)
local function aPie(c, x1, y1, x2, y2, z)
  local r = sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
  if r < 15 then return r end
  local pts = CAMINO_BUENO({ c = c, wx = x1, wy = y1 }, { c = c, wx = x2, wy = y2, z = z })
  return pts and LARGO(pts) or nil
end

PASO("1. De cada lugar a las puertas de su pedazo", function()
  if not REVISA(type(P.PuertasDe) == "function", "no hay P.PuertasDe") then return end
  local Se, Pu = P.Senderos, P.Puertas
  local con, bien = 0, 0
  for _, nd in ipairs(red.lista) do
    local t = P.PuertasDe(nd.c, nd.wx, nd.wy)
    if t then
      con = con + 1
      P.sincrono = true
      local g = Pu.De(nd.c, Se.ClaveDe(Se.Celda(nd.wx, nd.wy)))
      P.sincrono = nil
      if g and g.n == t.n then bien = bien + 1 end
    end
  end
  REVISA(con >= 60, "solo " .. con .. " maestros de vuelo lo traen")
  REVISA(bien == con, format("%d de %d no cuadran con el grafo de puertas (vuelve a correr tools/andar.py --puertas)", con - bien, con))
  REVISA(P.PuertasDe(0, -10229, -3320) == nil, "un punto cualquiera no es un lugar de la red")
end)

PASO("2. Lo medido hacia el destino no se queda corto", function()
  P.sincrono = true
  local l = {}
  for _, id in ipairs({ 70, 21 }) do l[#l + 1] = { nodo[id].wx, nodo[id].wy } end
  V.MedirCaminatas(0, A.wx, A.wy, l)
  local dijo = {}
  for _, id in ipairs({ 70, 21 }) do dijo[id] = { V.CostoCaminar(0, nodo[id].wx, nodo[id].wy, A.wx, A.wy) } end
  for _, id in ipairs({ 70, 21 }) do
    local nd, dice, exacto = nodo[id], dijo[id][1], dijo[id][2]
    local son = aPie(0, nd.wx, nd.wy, A.wx, A.wy)
    REVISA(exacto == true and son and dice >= son * 0.85 and dice <= son * 1.3,
      format("del maestro de vuelo %d dice %.0f yd (medido: %s) y son %.0f", id, dice or -1, tostring(exacto), son or -1))
  end
  P.sincrono = nil
end)

PASO("2b. Ni se pasa de largo entre vecinos, ni inventa una corta cuando queda lejísimos", function()
  P.sincrono = true
  -- el muelle de Menethil y su maestro de vuelo: 220 yd (por una puerta del pedazo a la que se llega dando la vuelta, 633)
  V.MedirCaminatas(0, -3898, -598, { { -3792.3, -783.3 } })
  local d, ex = V.CostoCaminar(0, -3792.3, -783.3, -3898, -598)
  REVISA(ex and d >= 200 and d <= 300, "de Menethil a su muelle dice " .. tostring(d) .. " (medido: " .. tostring(ex) .. ") y son 220")
  -- de Menethil a un lugar de Forjaz, 7500 yd: más de lo que se mide. El plan no puede contar la recta (1120)
  V.MedirCaminatas(0, -4830, -1200, { { -3792.3, -783.3 } })
  local sin
  d, ex, sin = V.CostoCaminar(0, -3792.3, -783.3, -4830, -1200)
  REVISA(ex == false and type(sin) == "number" and sin >= 6000, "de Menethil a Forjaz no dice que son más de 6000: " .. tostring(d) .. " " .. tostring(sin))
  P.sincrono = nil
end)

local caminatas = {}
PASO("3. El viaje vuela a donde conviene", function()
  cam:Poner(DE.c, DE.wx, DE.wy, true)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  cam:Andar(0.5, "quieto")
  cam:Destino({ c = A.c, wx = A.wx, wy = A.wy, nombre = "meta" })
  cam:Andar(6, "quieto")
  local vuela
  for _, t in ipairs(V.Tramos() or {}) do
    if t.kind == "fly" then vuela = t end
    if t.kind == "walk" then caminatas[#caminatas + 1] = { de = t.from, a = t.to, yardas = t.yardas or 0 } end
  end
  REVISA(vuela, "el viaje ya no vuela: el caso no prueba nada")
  REVISA(vuela and vuela.nodos[#vuela.nodos] ~= 70, "vuela a Flama Cresta y de ahí son 4078 yd a pie")
end)

PASO("4. El mismo camino con otra medida: el plan la toma", function()
  local S = P.S
  local leg = S.legs and S.legs[S.ci]
  if not REVISA(leg and leg.kind == "walk", "el primer tramo no es la caminata al maestro de vuelo") then return end
  local ult = S.legs[#S.legs]
  local y, resto = ult.yardas, leg.rest
  ult.yardas, ult.segundos, ult.seconds, leg.rest = 5, 1, 1, 1
  P.version = P.version + 1
  cam:Andar(1, "quieto")
  local ahora = S.legs[#S.legs]
  REVISA(ahora.yardas == y, "la última caminata se quedó con lo supuesto: " .. tostring(ahora.yardas) .. " en vez de " .. tostring(y))
  REVISA(S.legs[S.ci].rest == resto, "lo que falta se quedó con lo supuesto: " .. tostring(S.legs[S.ci].rest))
end)

PASO("5. Lo que dice que se camina es lo que se camina", function()
  local dice, son = 0, 0
  for _, t in ipairs(caminatas) do
    dice, son = dice + t.yardas, son + (aPie(t.de.c, t.de.wx, t.de.wy, t.a.wx, t.a.wy, t.a.z) or 0)
  end
  REVISA(son > 0 and abs(dice - son) <= son * 0.12, format("dice %.0f yd a pie y son %.0f", dice, son))
end)

PASO("6. El costo rápido se quedó corto y la flecha ya lo midió", function()
  OLVIDAR_CAMINOS()
  P.Olvidar()
  local costo, medir = V.CostoCaminar, V.MedirCaminatas
  V.CostoCaminar = function(c, x1, y1, x2, y2)
    if c == 0 and sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) > 1000 then return 1358, true end
    return costo(c, x1, y1, x2, y2)
  end
  V.MedirCaminatas = function() return false end -- (nada más le avisa al plan)
  cam:Poner(0, -2086, -2029, true)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  cam:Destino({ c = 0, wx = -856, wy = -1783, nombre = "meta" })
  cam:Andar(0.25, "quieto")
  local l = V.Tramos()
  REVISA(l and #l == 1 and l[1].yardas == 1358, "el caso no empieza con lo supuesto: " .. tostring(l and l[1] and l[1].yardas))
  cam:Andar(5, "quieto")
  l = V.Tramos()
  V.CostoCaminar, V.MedirCaminatas = costo, medir
  REVISA(l and l[1] and l[1].yardas >= 1850, "la flecha camina 1958 yd y el plan sigue diciendo " .. tostring(l and l[1] and l[1].yardas))
end)

PRUEBA_FIN("1.7.2 lejos")
