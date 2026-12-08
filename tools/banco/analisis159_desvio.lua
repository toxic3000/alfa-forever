-- banco: BANCO_FIEL=1
-- Análisis 1.5.9 (banco): por qué prueba_158_desvio a) falló 1 vez en ~12 vueltas (3 de 450 muestras de la
-- flecha a 90° o más del camino, a 30 yd de él). Solo mide (no es prueba de tools/prueba.py).
--
-- Corre el caso a) de prueba_158_desvio (junto al camino Encrucijada -> Trinquete) con lo que mueve el
-- cuadro en que llega el camino rehecho desde ti: la escala del reloj de los presupuestos (D_ESCALA: 2 = el
-- buscador rinde la mitad, como una PC ocupada), el trabajo ajeno por cuadro (D_OTROS ms), los c/s (D_FPS)
-- y el lado (D_LADOS = "30" o "15,30,40"). D_VECES: cuántas vueltas en la misma corrida. D_CONTADO = ms: el reloj
-- del buscador contado (sin azar: el mismo cuadro de llegada en cualquier PC; 0,002 y 0,01 dan el caso malo con el
-- seguidor de la 1.5.8). D_SEGUIDOR = otro Seguidor.lua encima del de dist (probar un arreglo sin tocar el motor).
-- D_VENTANA = "a,b": todas las muestras y miradas de la vista recta entre a y b s. D_DETALLE=0: solo lo malo.
-- Imprime cada camino que siguió la flecha (cuándo y desde dónde se pidió y llegó), cada pregunta al buscador
-- y, por cada muestra a 80° o más del camino, el estado del seguidor. Hallazgos: docs/notas-1.5.9/banco.md.
-- Muchas vueltas: ALFA_DIST=... python -I tools/escena.py --veces 20 --hilos 4 analisis159_desvio.lua
PRUEBA_AREA("análisis 1.5.9 desvío")
local format, floor, max, pi, sqrt = string.format, math.floor, math.max, math.pi, math.sqrt
local function env(k, d) local v = os and os.getenv and os.getenv(k) return (v and v ~= "") and v or d end
local ESCALA = tonumber(env("D_ESCALA", "1"))
local OTROS = tonumber(env("D_OTROS", "0"))
local FPS = tonumber(env("D_FPS", "60"))
local VECES = tonumber(env("D_VECES", "1"))
local LADOS = {}
for x in env("D_LADOS", "30"):gmatch("[%d%.]+") do LADOS[#LADOS + 1] = tonumber(x) end
local DETALLE = env("D_DETALLE", "1") ~= "0"
local VENTANA = {}
for x in env("D_VENTANA", ""):gmatch("[%d%.]+") do VENTANA[#VENTANA + 1] = tonumber(x) end
-- D_SEGUIDOR: otro Seguidor.lua (ruta) que se pone encima del de dist (para probar un arreglo sin tocar el motor)
local OTRO_SEGUIDOR = env("D_SEGUIDOR", nil)

JUGADOR({ bando = "Horda", raza = "Tauren", clase = "WARRIOR", nivel = 20, vuelos = {} })
local ENCRUCIJADA = { c = 1, wx = -441.8, wy = -2596.1 }
local TRINQUETE = { c = 1, wx = -956.0, wy = -3754.0, nombre = "Trinquete" }

local cam = CAMINANTE({ c = ENCRUCIJADA.c, wx = ENCRUCIJADA.wx, wy = ENCRUCIJADA.wy, fps = FPS, vel = VEL_PIE, otrosMs = OTROS })
ENTRAR_FIEL({ asentado = true })
if ESCALA ~= 1 then
  local reloj = os.clock
  debugprofilestop = function() return reloj() * 1000 * ESCALA end
end

local N = AlfaNucleo
local V = N.Viaje
local P = V._p
local S = P.S
-- D_CONTADO = ms por cada vez que el buscador mira el reloj (P.Reloj): un reloj contado, sin azar
local CONTADO = tonumber(env("D_CONTADO", "0"))
if CONTADO > 0 then
  local cuenta = 0
  P.Reloj = function() cuenta = cuenta + CONTADO return cuenta end
  print(format("ANALISIS: reloj contado, %.4f ms por mirada", CONTADO))
end
local RUTA = CAMINO_BUENO(ENCRUCIJADA, TRINQUETE)
if OTRO_SEGUIDOR then
  local f = io.open(OTRO_SEGUIDOR, "rb")
  local src = f:read("*a")
  f:close()
  local viejo = P.Seguidor
  local fn = assert(loadstring(src, "@" .. OTRO_SEGUIDOR))
  fn()
  local nuevo = P.Seguidor
  for k, v in pairs(nuevo) do viejo[k] = v end
  P.Seguidor = viejo
  print("ANALISIS: seguidor de " .. OTRO_SEGUIDOR)
end
print(format("ANALISIS: escala %.2f, otros %.1f ms, %d c/s, ruta %.0f yd", ESCALA, OTROS, FPS, LARGO(RUTA)))

-- Cada pregunta al buscador (Seguir.lua -> V.PedirCamino)
local preguntas = {}
local pedir = V.PedirCamino
V.PedirCamino = function(c, x1, y1, x2, y2, op)
  local r, m = pedir(c, x1, y1, x2, y2, op)
  if op and op.leer then return r, m end
  preguntas[#preguntas + 1] = { t = cam.t, x = x1, y = y1, estado = r and r.estado, trabajo = r and r.trabajo and true or false,
    ver = r and r.version }
  return r, m
end
local vistas = { si = 0, no = 0 }
local vr = V.VistaRecta
local vistasLog = {}
local Se = P.Senderos
V.VistaRecta = function(c, x1, y1, x2, y2)
  local si = vr(c, x1, y1, x2, y2)
  if si then vistas.si = vistas.si + 1 else vistas.no = vistas.no + 1 end
  if VENTANA[2] and cam.t >= VENTANA[1] and cam.t <= VENTANA[2] and #vistasLog < 200 then
    local R1, C1 = Se.Celda(x1, y1)
    local R2, C2 = Se.Celda(x2, y2)
    local listos = V.SenderosListos(c)
    local a1 = Se.EstaAbierto(c, Se.ClaveDe(R1, C1))
    local a2 = Se.EstaAbierto(c, Se.ClaveDe(R2, C2))
    vistasLog[#vistasLog + 1] = format("t=%.2f de (%.0f, %.0f) a (%.0f, %.0f) %.0f yd -> %s (listos %s, celdas %d,%d -> %d,%d, pedazos %s/%s, abiertos %d)", cam.t, x1, y1, x2, y2,
      sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2), tostring(si), tostring(listos), R1, C1, R2, C2, tostring(a1), tostring(a2), Se.Abiertos())
  end
  return si
end

local function estadoSeguidor()
  local ca = S.camino
  local st = ca and ca.sg
  if not st then return "sin seguidor" end
  local vh = st.vista
  return format("k=%d s=%.0f/%.0f d=%.1f mu=%.0f vista=%s sigue=%d", st.k, st.s, st.total, st.d, st.mu or -1,
    vh and format("(u=%.0f desde %.0f,%.0f)", vh.u, vh.x0, vh.y0) or "no", st.sigue)
end

local resumen = {}
for vuelta = 1, VECES do
  for _, lado in ipairs(LADOS) do
    OLVIDAR_CAMINOS()
    RUN_TIMERS(125)
    cam:Poner(ENCRUCIJADA.c, ENCRUCIJADA.wx, ENCRUCIJADA.wy, true)
    FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
    cam:Destino(TRINQUETE)
    cam:Andar(2, "quieto")
    cam:Medir()
    preguntas = {}
    vistasLog = {}
    vistas.si, vistas.no = 0, 0
    local caminos, malas, ultVer, cambios = {}, {}, nil, {}
    cam:Andar(45, "ruta", { ruta = RUTA, lado = lado, acercando = true, muestra = function(c, est, yd, r, fc)
      if fc and fc.version ~= ultVer then
        ultVer = fc.version
        cambios[#cambios + 1] = c.t
        local ca = S.camino
        local de = ca and ca.r and ca.r.desde
        caminos[#caminos + 1] = format("t=%.2f v%s %s %d pts %.0f yd, empieza (%.0f, %.0f), pedido desde %s; yo (%.0f, %.0f); %s",
          c.t, tostring(fc.version), tostring(fc.fuente), #fc.pts / 2, LARGO(fc.pts), fc.pts[1], fc.pts[2],
          de and format("(%.0f, %.0f)", de.x or de[1], de.y or de[2]) or "?", c.x, c.y, estadoSeguidor())
      end
      if est == "travel" and r then
        local g, lad = CONTRA_RUTA(RUTA, c.x, c.y, r)
        local cerca = false
        for _, tc in ipairs(cambios) do if math.abs(c.t - tc) <= 0.45 then cerca = true end end
        local enVentana = VENTANA[2] and c.t >= VENTANA[1] and c.t <= VENTANA[2]
        if g and (g >= 80 or (fc and (CONTRA_RUTA(fc.pts, c.x, c.y, r) or 0) >= 85) or (DETALLE and cerca) or enVentana) and #malas < 80 then
          local gp = fc and CONTRA_RUTA(fc.pts, c.x, c.y, r)
          local geo = V.CaminoFlecha and V.CaminoFlecha()
          malas[#malas + 1] = format("t=%.2f ruta %.0f° (a %.0f yd) su camino %s v%s mira (%.0f, %.0f) yo (%.1f, %.1f) %s", c.t, g, lad,
            gp and format("%.0f°", gp) or "?", tostring(fc and fc.version), geo and geo.miraX or 0, geo and geo.miraY or 0, c.x, c.y,
            estadoSeguidor())
        end
      end
    end })
    local m = cam:Informe(format("v%d lado %d", vuelta, lado))
    local p90 = PERCENTIL(m.erroresRuta, 0.9)
    print(format("ANALISIS v%d lado %d: atrasRuta %d de %d, p90 %.0f°, sube %.0f, contra su camino %d (p90 %.0f°), caminos %d, vista si %d no %d, preguntas %d",
      vuelta, lado, m.atrasRuta, #m.erroresRuta, p90, m.sube, m.atras, PERCENTIL(m.errores, 0.9), #caminos, vistas.si, vistas.no, #preguntas))
    -- (para tools/escena.py --veces: cada caso malo es un ERROR, con el lado en letras para juntarlos)
    local LETRAS = { [15] = "quince", [30] = "treinta", [40] = "cuarenta" }
    local ld = LETRAS[lado] or tostring(lado)
    REVISA(m.atrasRuta == 0, format("lado %s: la flecha a 90° o más de la ruta en %d muestras", ld, m.atrasRuta))
    REVISA(m.atras == 0, format("lado %s: la flecha a 90° o más de su propio camino en %d muestras", ld, m.atras))
    REVISA(p90 <= 65, format("lado %s: p90 contra la ruta %.0f° (tope 65)", ld, p90))
    REVISA(m.sube <= 10, format("lado %s: la distancia subió %.0f yd", ld, m.sube))
    if m.atrasRuta > 0 or VENTANA[2] then
      local fc = FLECHA_CAMINO()
      local q = {}
      for i = 1, math.min(#fc.pts, 24), 2 do q[#q + 1] = format("(%.0f,%.0f)", fc.pts[i], fc.pts[i + 1]) end
      print("ANALISIS   su camino: " .. table.concat(q, " "))
      q = {}
      for i = 1, math.min(#RUTA, 24), 2 do q[#q + 1] = format("(%.0f,%.0f)", RUTA[i], RUTA[i + 1]) end
      print("ANALISIS   la ruta:   " .. table.concat(q, " "))
    end
    if DETALLE or m.atrasRuta > 0 then
      for _, l in ipairs(caminos) do print("ANALISIS   camino " .. l) end
      for i, q in ipairs(preguntas) do
        if i <= 12 then
          print(format("ANALISIS   pregunta t=%.2f desde (%.1f, %.1f) -> %s v%s%s", q.t, q.x, q.y, tostring(q.estado), tostring(q.ver),
            q.trabajo and " (buscando)" or ""))
        end
      end
      for _, l in ipairs(malas) do print("ANALISIS   mala " .. l) end
      for _, l in ipairs(vistasLog) do print("ANALISIS   vista " .. l) end
    end
    resumen[#resumen + 1] = { lado = lado, atras = m.atrasRuta, p90 = p90 }
  end
end
local n = 0
for _, r in ipairs(resumen) do if r.atras > 0 then n = n + 1 end end
print(format("ANALISIS FIN: %d de %d casos con la flecha a 90° o más", n, #resumen))
PRUEBA_FIN("análisis 1.5.9 desvío")
