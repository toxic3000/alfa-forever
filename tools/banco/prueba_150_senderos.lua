-- Prueba de la 1.5.0 (bug de Toxic en el juego, 30/11/2026): «la flecha sigue algo medio
-- mal, siento que no marca bien por dónde ir, te manda por lugares que no son».
--
-- La 1.5.0 caminaba por la red de bots de CMaNGOS (Caminos.lua: ~600 puntos por continente,
-- uno cada ~170 yd, y en línea recta entre ellos): la flecha cruzaba cerros, te regresaba al
-- camino o te metía al agua. Ahora camina por el mapa a pie propio de Alfa (Senderos.lua +
-- src/Alfa_Senderos_Este y _Kalimdor, de tools/senderos.py: el terreno, el agua, los
-- edificios y objetos del juego instalado), uno por continente y solo el de donde estás.
--   1. Los Humedales → «El diplomático desaparecido» (Puerto de Menethil): la flecha sigue un
--      camino de los Senderos (no la red vieja), que entra por la puerta de la muralla y no
--      cruza la bahía: más largo que la recta, nunca el doble; la flecha apunta a su primer
--      punto, no derecho a la meta.
--   2. Solo se carga el paquete del continente de la ruta (Kalimdor no, estando en el Este).
--      (1.5.7: cada continente va en franjas, una por paquete: solo las de ese continente que la
--      ruta pide, cada una una vez)
--   3. Aldea Pezuña de Sangre → Cima del Trueno (Kalimdor): sube por el elevador (los
--      elevadores no están en el terreno: Alfa los une con su lista de Alfa_Viajes).
--   4. Forjaz con la altura del destino: llega al piso de la ciudad (z 501), no a la cima de la
--      montaña de encima.
--   5. Lo que cuesta: cada búsqueda en pocos ms por cuadro; el paquete del Este carga una vez.
--   5b. Al entrar, un camino muy largo (3300 yd) no se busca entero en plena entrada: la flecha usa
--      la red de antes y pasados 30 s toma el de Senderos. (1.5.8: sin «después» ni la red: tras la
--      pantalla de carga, nunca la red y luego el camino de Senderos; ver el paso)
--   6. Sin el paquete (apagado o borrado), la flecha sigue con la red de antes, sin errores.
-- Falla con HEAD: no hay Senderos (V.FuenteCamino no existe; la flecha va por la red vieja).
PRUEBA_AREA("1.5.0 senderos")
local f = io.open("tools/banco/serie150_comun.lua", "rb") assert(loadstring(f:read("*a"), "@serie150_comun.lua"))() f:close()
-- Quién carga cada paquete de Senderos (desde que entras).
local cargados, quien = {}, {}
if C_AddOns and C_AddOns.LoadAddOn then
  local orig = C_AddOns.LoadAddOn
  C_AddOns.LoadAddOn = function(n, ...)
    if type(n) == "string" and n:find("^Alfa_Senderos") then
      cargados[n] = (cargados[n] or 0) + 1
      quien[n] = quien[n] or debug.traceback("", 2):sub(1, 700)
    end
    return orig(n, ...)
  end
end
PRUEBA_ENTRAR()
local alEntrar = {}
for n, t in pairs(quien) do alEntrar[n] = true print("al entrar se cargó " .. n) end
local N = AlfaNucleo
local V = N.Viaje
local Cl = N.Cliente
local VP = V and V._p
local format, sqrt, abs, atan2 = string.format, math.sqrt, math.abs, math.atan2 or math.atan

REVISA(V and VP, "falta N.Viaje")
REVISA(V and type(V.FuenteCamino) == "function" and type(V.Sendero) == "function",
  "no hay Senderos: la flecha camina por la red de bots de CMaNGOS (en línea recta entre ~600 puntos)")
if not (V and type(V.Sendero) == "function") then PRUEBA_FIN() return end
local Se = VP.Senderos

UnitFactionGroup = function() return "Alliance", "Alianza" end
UnitLevel = function() return 34 end
local yo = { c = 0, wx = -3426.8, wy = -1224.9 } -- Los Humedales 20.2, 46.4
Cl.PosicionJugador = function() return yo.c, yo.wx, yo.wy end
Cl.EnInstancia = function() return false end
local rumbo = 0
Cl.Orientacion = function() return rumbo end

local function largo(pts)
  local l = 0
  for k = 1, #pts - 3, 2 do l = l + sqrt((pts[k + 2] - pts[k]) ^ 2 + (pts[k + 3] - pts[k + 1]) ^ 2) end
  return l
end

-- Pregunta hasta que la búsqueda termina (en el juego, un pedazo por cuadro).
local function sendero(c, x1, y1, x2, y2, z2)
  local pts, info
  for _ = 1, 400 do
    pts, info = V.Sendero(c, x1, y1, x2, y2, nil, nil, z2)
    if pts or info ~= "buscando" then break end
    RUN_TIMERS(1)
  end
  return pts, info
end


PASO("1. Los Humedales → Puerto de Menethil: la flecha va por los Senderos, entra por la puerta", function()
  if VP.Olvidar then VP.Olvidar() end
  local META = { c = 0, wx = -3823, wy = -828 }
  V.Destino(1437, 10, 60, "El diplomático desaparecido", { mundo = META })
  -- la flecha muestrea, pide su camino y lo sigue
  local estado, d, angulo
  for _ = 1, 60 do
    estado, d, angulo = V.Muestra()
    RUN_TIMERS(1)
    if V.FuenteCamino() == "senderos" and VP.S and VP.S.camino and VP.S.camino.pts then break end
    TIEMPO_CORTO(0.5)
  end
  REVISA(V.FuenteCamino() == "senderos", "la flecha no usó los Senderos: " .. tostring(V.FuenteCamino()))
  local ca = VP.S and VP.S.camino
  local pts = ca and ca.pts
  REVISA(pts and #pts >= 6, "la flecha no tiene un camino con vueltas: " .. tostring(pts and #pts))
  if pts then
    local recto = sqrt((META.wx - yo.wx) ^ 2 + (META.wy - yo.wy) ^ 2)
    local l = largo(pts)
    REVISA(l > recto * 1.05 and l < recto * 1.6, format("el camino mide %.0f yd (la recta, %.0f): o cruza la bahía o da vueltas", l, recto))
    -- pasa por la puerta de la muralla de Menethil (el puente de la entrada, ~(-3680, -840))
    local cerca = math.huge
    for k = 1, #pts - 1, 2 do cerca = math.min(cerca, sqrt((pts[k] + 3680) ^ 2 + (pts[k + 1] + 840) ^ 2)) end
    REVISA(cerca < 45, format("el camino no entra por la puerta de la muralla (pasa a %.0f yd)", cerca))
    -- la flecha apunta al punto del camino que sigue, no derecho a la meta
    estado, d, angulo = V.Muestra()
    local ax, ay = pts[ca.i], pts[ca.i + 1]
    local esperado = atan2(ay - yo.wy, ax - yo.wx)
    local function dif(a, b) local x = (a - b) % (2 * math.pi) if x > math.pi then x = x - 2 * math.pi end return abs(x) end
    REVISA(angulo and dif(angulo, esperado) < 0.05, format("la flecha no apunta a su camino (%.2f contra %.2f)", angulo or -1, esperado))
    -- 1.5.8 (integración): antes «el primer punto del camino no está en la línea recta» (> 8,6°). El
    -- buscador nuevo alisa el camino (va derecho entre celdas mientras se pueda) y su primer punto queda a
    -- 5° de la recta, 82 yd adelante hacia el camino de tierra: es el mismo camino bueno (por la puerta de la
    -- muralla, arriba), solo que ya no empieza con un quiebre. Lo que se cuida —que la flecha siga un camino
    -- que se aparta de la recta, no derecho a la meta— se mide con el camino entero: su punto más lejano de
    -- la recta (la puerta queda a ~93 yd de ella) y la flecha apuntando a su punto que sigue (arriba).
    local ux, uy = META.wx - yo.wx, META.wy - yo.wy
    local ul = sqrt(ux * ux + uy * uy)
    local aparte = 0
    for k = 1, #pts - 1, 2 do
      aparte = math.max(aparte, abs(((pts[k] - yo.wx) * uy - (pts[k + 1] - yo.wy) * ux) / ul))
    end
    REVISA(aparte > 50, format("el camino no se aparta de la línea recta (lo más lejos, %.0f yd): no se ve que la flecha lo siga", aparte))
  end
  local med = V.SenderosMedidas()
  REVISA(med.halladas >= 1, "ninguna búsqueda terminó")
end)

PASO("2. Solo el paquete del continente donde estás, una vez", function()
  REVISA(V.SenderosListos(0), "no cargó Alfa_Senderos_Este")
  -- (1.5.7: en franjas: ninguna del Este al entrar en Kalimdor; cada franja, una vez)
  local este, mas = 0, {}
  for n, veces in pairs(cargados) do
    if n:find("^Alfa_Senderos_Este") then
      este = este + 1
      REVISA(not alEntrar[n], "al entrar (en Kalimdor) ya cargó el paquete de los Reinos del Este: " .. n)
    end
    if veces > 1 then mas[#mas + 1] = n .. " " .. veces end
  end
  REVISA(este >= 1, "la ruta por los Humedales no cargó ninguna franja del Este")
  REVISA(#mas == 0, "un paquete se pidió más de una vez: " .. table.concat(mas, ", "))
end)

PASO("3. Aldea Pezuña de Sangre → Cima del Trueno: por el elevador", function()
  local pts, info = sendero(1, -2340, -380, -1280, 120)
  REVISA(pts, "sin camino a Cima del Trueno: " .. tostring(info))
  REVISA(V.SenderosListos(1), "no cargó Alfa_Senderos_Kalimdor")
  if pts then
    local cerca = math.huge
    for k = 1, #pts - 1, 2 do cerca = math.min(cerca, sqrt((pts[k] + 1297) ^ 2 + (pts[k + 1] - 187) ^ 2)) end
    REVISA(cerca < 30, format("el camino no pasa por el elevador de Cima del Trueno (a %.0f yd)", cerca))
    REVISA(info < 1172 * 1.4, format("el camino a Cima del Trueno mide %.0f yd (la recta, 1172)", info))
  end
end)

PASO("4. Forjaz con la altura del destino: el piso que pide (la Gran Fundición tiene dos)", function()
  -- (-4912, -929): el piso de la fundición (z 483) y el anillo de arriba (z 502), los dos de la ciudad
  for _, z in ipairs({ 502, 483 }) do
    local pts, info = sendero(0, -5020, -830, -4912, -929, z)
    REVISA(pts, format("sin camino a la Gran Fundición (z %d): %s", z, tostring(info)))
    local _, _, capa, mz = V.SenderoMeta()
    REVISA(mz and abs(mz - z) <= 8, format("pidiendo el piso z %d llegó a z %s (capa %s)", z, tostring(mz), tostring(capa)))
  end
end)

PASO("5. Lo que cuesta", function()
  local med = V.SenderosMedidas()
  REVISA((med.cargar or 0) < 1500, format("cargar los paquetes tomó %.0f ms", med.cargar or 0))
  local t0 = os.clock()
  local pts = sendero(0, -9464, 24, -8913, -133) -- Villadorada → Abadía de Villanorte
  local ms = (os.clock() - t0) * 1000
  REVISA(pts, "sin camino de Villadorada a la Abadía")
  REVISA(ms < 400, format("una búsqueda de 600 yd tomó %.0f ms en el banco", ms))
end)

PASO("5b. Tras una pantalla de carga, un camino muy largo: nunca la red, y la flecha toma el de Senderos", function()
  -- 1.5.8 (integración): antes, al entrar, la búsqueda se cortaba a 2 500 nodos 30 s («después») y la flecha
  -- seguía la red de los bots: era la causa raíz 2 del plan (8,5 veces la recta tras cada pantalla de carga).
  -- El buscador nuevo no corta nada: busca por niveles, repartido con su presupuesto por cuadro (eso lo
  -- cuidan prueba_150_carga_entrada 2b y prueba_158_*, con el reloj fiel). Lo que esta prueba sigue cuidando:
  -- tras la pantalla de carga la flecha NUNCA sigue la red de antes y luego toma el camino de Senderos.
  -- (entras lejos de tu guía: 3300 yd por tierra en Los Baldíos)
  yo.c, yo.wx, yo.wy = 1, 46, -4606
  if VP.Olvidar then VP.Olvidar() end
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  V.Destino(1413, 50, 50, "Muy lejos", { mundo = { c = 1, wx = -2380, wy = -2383 } })
  local vioRed, vioSenderos = 0, false
  for _ = 1, 140 do
    V.Muestra()
    RUN_TIMERS(1)
    local g = V.CaminoFlecha and V.CaminoFlecha()
    if g and g.fuente == "red" then vioRed = vioRed + 1 end
    if V.FuenteCamino() == "senderos" and VP.S.camino and VP.S.camino.pts then vioSenderos = true break end
    TIEMPO_CORTO(0.5)
  end
  REVISA(vioRed == 0, format("tras la pantalla de carga la flecha siguió la red de los bots (%d muestras)", vioRed))
  REVISA(vioSenderos, "la flecha no tomó el camino de Senderos: " .. tostring(V.FuenteCamino()))
  local ca = VP.S.camino
  if vioSenderos and ca and ca.pts then
    local recto = sqrt((-2380 - 46) ^ 2 + (-2383 + 4606) ^ 2)
    REVISA(largo(ca.pts) < recto * 1.6, format("el camino de Senderos mide %.0f yd (la recta, %.0f)", largo(ca.pts), recto))
  end
  yo.c, yo.wx, yo.wy = 0, -3426.8, -1224.9
end)

PASO("6. Sin el paquete, la red de antes (sin errores)", function()
  Se.Olvidar()
  BANCO_SIN_ADDON = BANCO_SIN_ADDON or {}
  BANCO_SIN_ADDON.Alfa_Senderos_Este = "apagado"
  local antes = #ERRORS
  local pts, info
  for _ = 1, 50 do
    pts, info = V.Camino(0, -3426.8, -1224.9, -3823, -828)
    if pts or info ~= "preparando" then break end
    RUN_TIMERS(1)
  end
  REVISA(V.FuenteCamino() == "red", "sin el paquete no volvió a la red de antes: " .. tostring(V.FuenteCamino()))
  REVISA(#ERRORS == antes, "errores sin el paquete")
  BANCO_SIN_ADDON.Alfa_Senderos_Este = nil
  Se.Olvidar()
end)

PRUEBA_FIN()
