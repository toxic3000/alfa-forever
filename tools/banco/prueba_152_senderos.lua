-- Prueba de la 1.5.2: caminos completos (Senderos, el mapa a pie propio).
--
-- Pendientes de la 1.5.1 (docs/notas-1.5.1/navegacion.md):
--   · Un destino sin camino a pie desde donde estás (partes cerradas de Roca Negra, la Masacre
--     por fuera, rincones de Forjaz) costaba una búsqueda A* de hasta 120 000 celdas antes de
--     decir «sinCamino» (la 1.5.1 solo la frenaba con tiempos). Ahora cada nodo del paquete
--     sabe su zona unida (formato v5): si la salida y la llegada están en zonas distintas, la
--     respuesta es al instante y sin recorrer celdas.
--   · Isla Zephras (mapa 2991, Skyborne) no tenía Senderos (en la 1.5.0 faltó su WDT): ahora
--     tiene su propio paquete chico (Alfa_Senderos_Zephras).
--   1. Forjaz por fuera → la Gran Fundición sin altura: hay camino (por la puerta) y se halla igual.
--   2. Un destino en otra zona: «sinCamino» con 0 celdas recorridas (antes, miles).
--   3. Una caminata normal (Villadorada → Abadía de Villanorte) sigue igual: mismo largo, sin
--      recorrer más celdas que antes.
--   4. Isla Zephras: hay paquete, carga solo el suyo y halla un camino por la isla.
--   5. Lo que pesa: el paquete del Este no creció más de 5 %.
-- Falla con HEAD: el paso 2 sigue «buscando» tras 600 cuadros (una búsqueda de hasta 120 000
-- celdas) y el 4 no tiene paquete («esperando»).
PRUEBA_AREA("1.5.2 senderos")
local f = io.open("tools/banco/serie150_comun.lua", "rb") assert(loadstring(f:read("*a"), "@serie150_comun.lua"))() f:close()
local cargados = {}
if C_AddOns and C_AddOns.LoadAddOn then
  local orig = C_AddOns.LoadAddOn
  C_AddOns.LoadAddOn = function(n, ...)
    if type(n) == "string" and n:find("^Alfa_Senderos") then cargados[n] = (cargados[n] or 0) + 1 end
    return orig(n, ...)
  end
end
PRUEBA_ENTRAR()
local N = AlfaNucleo
local V = N.Viaje
local VP = V and V._p
local format, sqrt = string.format, math.sqrt

REVISA(V and VP and type(V.Sendero) == "function", "falta N.Viaje o los Senderos")
if not (V and VP and type(V.Sendero) == "function") then PRUEBA_FIN() return end
local Se = VP.Senderos

UnitFactionGroup = function() return "Alliance", "Alianza" end
-- (pasa la entrada: los primeros 30 s una búsqueda larga se deja para después)
TIEMPO(32)
-- (1.5.5: sin el viaje de la entrada: con los Senderos de la 1.5.5 su búsqueda es larga y le ganaba
-- el turno a las de la prueba)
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

PASO("1. Forjaz por fuera → la Gran Fundición: hay camino (por la puerta)", function()
  local antes = nodos()
  local pts, info = sendero(0, -5020, -830, -4912, -929, 483)
  REVISA(pts, "sin camino de la entrada de Forjaz a la Gran Fundición: " .. tostring(info))
  print(format("Forjaz: %s yd, %d celdas", tostring(info), nodos() - antes))
end)

PASO("2. Un destino en una zona que no se une con la tuya: «sin camino» al instante", function()
  -- (de la red de bots: tramo 1246 → 1258, del otro lado de la Muralla de Cringris. Hasta la 1.5.4
  -- era el rincón de Forjaz 479 → 724, que la 1.5.5 ya une: prueba_155_senderos.lua)
  local antes, buscadas = nodos(), V.SenderosMedidas().buscadas
  local t0 = os.clock()
  local pts, info = sendero(0, -458, 880, -719, 1479)
  local ms = (os.clock() - t0) * 1000
  local vistas = nodos() - antes
  print(format("sin camino: %s, %d celdas, %.0f ms", tostring(info), vistas, ms))
  REVISA(not pts and info == "sinCamino", "esperaba «sinCamino»: " .. tostring(pts and "un camino" or info))
  REVISA(vistas == 0, format("para decir «sin camino» recorrió %d celdas (debe ser al instante)", vistas))
  REVISA(V.SenderosMedidas().buscadas == buscadas + 1, "no contó la pregunta")
  -- y otra vez desde cerca: lo recuerda (sin volver a preguntar)
  local p2, i2 = sendero(0, -462, 884, -719, 1479)
  REVISA(not p2 and i2 == "sinCamino", "la segunda vez: " .. tostring(i2))
end)

PASO("3. Una caminata normal sigue igual (Villadorada → Abadía de Villanorte)", function()
  local antes = nodos()
  local pts, info = sendero(0, -9464, 24, -8913, -133)
  local vistas = nodos() - antes
  print(format("Villadorada → Abadía: %s yd, %d celdas", tostring(info), vistas))
  REVISA(pts, "sin camino de Villadorada a la Abadía: " .. tostring(info))
  -- (con HEAD, 1.5.1: 735 yd y 673 celdas; la recta mide 573: rodea los cerros. 1.5.5: 673 yd,
  -- sube por la loma junto al puente de Villanorte en vez de dar la vuelta por el camino)
  REVISA(type(info) == "number" and info > 640 and info < 770, format("el camino mide %s yd (antes 735; la recta, 573)", tostring(info)))
  REVISA(vistas > 0 and vistas <= 700, format("recorrió %d celdas (antes 673)", vistas))
end)

PASO("4. Isla Zephras (Skyborne, mapa 2991): su propio paquete y un camino por la isla", function()
  REVISA(Se.ADDONS and Se.ADDONS[2991] == "Alfa_Senderos_Zephras", "Isla Zephras no tiene paquete de Senderos")
  local pts, info = sendero(2991, 2920.8, 1354.2, 2920.8, 1704.2)
  print(format("Zephras: %s, %s", pts and (#pts / 2 .. " puntos") or "sin camino", tostring(info)))
  REVISA(pts, "sin camino por la Isla Zephras: " .. tostring(info))
  REVISA(V.SenderosListos(2991), "no cargó Alfa_Senderos_Zephras")
  REVISA((cargados.Alfa_Senderos_Zephras or 0) == 1, format("el paquete de Zephras se pidió %d veces", cargados.Alfa_Senderos_Zephras or 0))
  if type(info) == "number" then
    REVISA(info >= 350 and info < 350 * 2, format("el camino por la isla mide %.0f yd (la recta, 350)", info))
  end
end)

PASO("5. Lo que pesa el paquete del Este (las zonas casi no cuestan)", function()
  local total = 0
  -- (1.5.7: el paquete va en franjas, cada una en su carpeta: AlfaSenderos.PARTES)
  local partes = rawget(_G, "AlfaSenderos") and AlfaSenderos.PARTES and AlfaSenderos.PARTES[0] or { { "Alfa_Senderos_Este" } }
  for k, p in ipairs(partes) do
    for j = (#partes > 1 and k or 1), (#partes > 1 and k or 9) do
      local fh = io.open(format("src/%s/Mapa0_%d.lua", p[1], j), "rb")
      if not fh then break end
      total = total + #fh:read("*a")
      fh:close()
    end
  end
  print(format("Alfa_Senderos_Este: %.2f MB", total / 1e6))
  -- (1.5.5: contra la 1.5.4, 4 501 612; prueba_155_senderos.lua mide los tres paquetes)
  REVISA(total > 0 and total < 4501612 * 1.05, format("el paquete del Este pesa %d bytes (1.5.4: 4 501 612)", total))
end)

PRUEBA_FIN()
