-- Prueba de la 1.5.8 (equipo 3, el seguidor): lo que el jugador ve, una sola verdad.
-- banco: BANCO_FIEL=1
--
-- Lo que vio Toxic (02/12/2026, humano 35 de la Alianza, Marjal Revolcafango → Dirge Hojágil en
-- Gadgetzan, tras un /reload): la flecha «4395 yd · 10 min a pie» y la línea del mapa una vuelta
-- de 30 000 yd por media Kalimdor. Y caminando: «me manda por un lugar que no era», «da vueltas».
-- Aquí el jugador CAMINA cuadro a cuadro (60 cuadros por segundo, reloj fiel, debugprofilestop de
-- verdad), sin teletransportarse, y se revisa:
--   1. caminar junto al camino (a 15, 30 y 40 yd) nunca apunta hacia atrás;
--   2. desviarse y volver a seguir la flecha: corrige en 1-2 s y nunca te regresa;
--   3. tras un /reload en el Marjal, la línea del mapa es lo que sigue la flecha en todo momento, y
--      la flecha nunca sigue la red de los bots (la vuelta de 30 000 yd);
--   4. rehacer el plan con la misma caminata no tira el camino ni vuelve a buscar.
-- En cada caminata, cada 0,25 s, la línea del mapa (Trayecto.Caminos: el mapa de Alfa, el del juego
-- y el minimapa) contra lo que sigue la flecha. Falla con la 1.5.7 (tools/falla_antes.py).
-- SEGUIDOR_DETALLE=1 imprime cada 0,5 s lo que hace la flecha.
PRUEBA_AREA("1.5.8 el seguidor: la flecha y la línea")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local V = N.Viaje
local VP = V._p
local S = VP.S
local Se = VP.Senderos
local Cl = N.Cliente
local Mu = NS_OF("Alfa_Mundo")
local Tr = Mu and Mu.Trayecto
local format, sqrt, floor, max, min, abs, atan2, pi = string.format, math.sqrt, math.floor, math.max, math.min, math.abs, math.atan2, math.pi
local DETALLE = os and os.getenv and os.getenv("SEGUIDOR_DETALLE") ~= nil

-- Un humano de la Alianza, nivel 35 (el de Toxic).
UnitFactionGroup = function() return "Alliance", "Alianza" end
UnitLevel = function() return 35 end
UnitRace = function() return "Humano", "Human", 1 end
local yo = { c = 1, wx = -3825.4, wy = -4516.6, vel = 0 }
rawset(Cl, "PosicionJugador", function() return yo.c, yo.wx, yo.wy end)
rawset(Cl, "MiPosicionMundo", function() return yo.c, yo.wx, yo.wy end)
rawset(Cl, "EnInstancia", function() return false end)
rawset(Cl, "EnVuelo", function() return false end)
rawset(Cl, "Orientacion", function() return 0 end)
UnitPosition = function() return yo.wx, yo.wy, 0, yo.c end
GetUnitSpeed = function() return yo.vel, 7, 7, 4.72 end
IsIndoors = function() return false end
N.PonerAjuste("nav.routeLines", true)
NOW = NOW + 60
RELOJ_FIEL()
local motorFiel
for _, f in ipairs(ALL_FRAMES()) do
  local fn = rawget(f, "_scripts") and f._scripts.OnUpdate
  if fn and (debug.getinfo(fn, "S").source or ""):find("api%.lua") then motorFiel = f end
end
local Nr = N.Reloj and N.Reloj.marco

local function limpio()
  Se.Olvidar(true)
  if VP.OlvidarDestino then VP.OlvidarDestino() end
  S.legs, S.para, S.camino, S.llego, S.sucio, S.ci, S.caminoEn, S.red, S.reintentos = nil, nil, nil, nil, false, 1, nil, nil, nil
  S.busca = nil
  if VP.OlvidarMuestra then VP.OlvidarMuestra() end
  if VP.OlvidarRodeo then VP.OlvidarRodeo() end
end

local function largo(pts)
  local l = 0
  for k = 1, #pts - 3, 2 do l = l + sqrt((pts[k + 2] - pts[k]) ^ 2 + (pts[k + 3] - pts[k + 1]) ^ 2) end
  return l
end

-- El camino bueno (de una vez, sin cuadros): para el jugador que no sigue la flecha. Deja todo olvidado.
local function caminoBueno(desde, meta)
  VP.sincrono = true
  local pts = V.Sendero(desde.c, desde.wx, desde.wy, meta.wx, meta.wy)
  VP.sincrono = nil
  Se.Olvidar(true)
  return pts
end

-- Lo que sigue la flecha: { pts, fuente } | nil (derecho). (Con la 1.5.7, de S.camino.)
local function flechaSigue()
  if V.CaminoFlecha then
    local g = V.CaminoFlecha()
    if g and g.fuente == "recta" then return nil, g end
    return g, g
  end
  local ca = S.camino
  if ca and ca.pts then return { pts = ca.pts, fuente = ca.fuente } end
  return nil
end

-- ¿La línea del mapa es lo que sigue la flecha? -> "igual" | "recta" (las dos derecho) | "otra" | "nada"
local function lineaVsFlecha()
  if not (Tr and Tr.Caminos) then return "nada", 0 end
  local ok, lst = pcall(Tr.Caminos)
  local p
  for _, q in ipairs(ok and type(lst) == "table" and lst or {}) do
    if q.kind == "walk" and not q.later then p = q break end
  end
  if not p then return "nada", 0 end
  local g, todo = flechaSigue()
  local pts = (g and g.pts) or (todo and todo.pts)
  if not pts then return p.n <= 2 and "recta" or "otra", p.n end
  local n = floor(#pts / 2)
  if p.n ~= n then return "otra", p.n end
  for i = 1, n do
    if abs(p.x[i] - pts[2 * i - 1]) > 0.5 or abs(p.y[i] - pts[2 * i]) > 0.5 then return "otra", p.n end
  end
  return g and "igual" or "recta", p.n
end

-- Tu proyección sobre una polilínea (la más cercana): yardas que faltan por ella, distancia,
-- el rumbo de la polilínea ahí (norte, oeste) y las yardas desde su principio.
local function sobre(pts, x, y)
  local mejor, md, falta, rn, rw = nil, math.huge, 0, 0, 0
  local acum = 0
  local total = largo(pts)
  for k = 1, #pts - 3, 2 do
    local ax, ay, bx, by = pts[k], pts[k + 1], pts[k + 2], pts[k + 3]
    local vx, vy = bx - ax, by - ay
    local l2 = vx * vx + vy * vy
    local t = l2 > 0 and max(0, min(1, ((x - ax) * vx + (y - ay) * vy) / l2)) or 0
    local qx, qy = ax + vx * t, ay + vy * t
    local d = sqrt((x - qx) ^ 2 + (y - qy) ^ 2)
    local l = sqrt(l2)
    if d < md then md, mejor, falta, rn, rw = d, k, total - (acum + l * t), vx, vy end
    acum = acum + l
  end
  return falta, md, rn, rw, total - falta
end

local function angulo(n1, w1, n2, w2)
  return abs(((atan2(w1, n1) - atan2(w2, n2) + pi) % (2 * pi)) - pi) * 180 / pi
end

-- o = { nombre, desde, meta = { c, wx, wy, mapa, x, y }, seg, vel, entrar, fases = { { seg, modo, lado } } }
-- modos: "quieto" | "flecha" (lo que hace Toxic) | "paralelo" (junto al camino bueno, a `lado` yd) | "lado" (a un lado fijo)
local function correr(o)
  limpio()
  yo.c, yo.wx, yo.wy = o.desde.c, o.desde.wx, o.desde.wy
  local bueno = o.bueno and caminoBueno(o.desde, o.meta) or nil
  local m = { linea = { igual = 0, recta = 0, otra = 0, nada = 0 }, atras = 0, errores = {}, maxFlecha = 0,
    primerCamino = nil, f = {}, otraEn = {}, atrasEn = {} }
  if o.entrar then FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false) end
  local med = V.SenderosMedidas()
  local b0 = med.buscadas or 0
  V.Destino(o.meta.mapa, o.meta.x, o.meta.y, o.nombre, { mundo = { c = o.meta.c, wx = o.meta.wx, wy = o.meta.wy } })
  local recta = sqrt((o.meta.wx - yo.wx) ^ 2 + (o.meta.wy - yo.wy) ^ 2)
  local dt = 1 / 60
  local t0 = NOW
  local dn, dw = 0, 0
  local q = { o.desde.wx, o.desde.wy } -- (en el camino bueno, para el paralelo)
  local idx = 3
  local desvio
  local k = 0
  for _, fase in ipairs(o.fases) do
    local fin = NOW + fase[1]
    m.faseEn = m.faseEn or {}
    m.faseEn[#m.faseEn + 1] = NOW - t0
    while NOW < fin do
      k = k + 1
      NOW = NOW + dt
      local t = NOW - t0
      if motorFiel then FIRE(motorFiel, "OnUpdate", dt) end
      if Nr then FIRE(Nr, "OnUpdate", dt) end
      if k % 6 == 0 then
        local est, yd, _, n2, w2, medido = V.Muestra()
        if n2 and w2 then dn, dw = n2, w2 end
        m.est = est
        -- (la distancia que dice la flecha no sube mientras te acercas por el mismo camino)
        local gv = V.CaminoVersion and V.CaminoVersion() or (S.camino and S.camino.pts)
        -- (el caminante del banco salta de lado en las esquinas del camino bueno: lo que saltó alejándose
        -- del destino también sube la distancia, y eso no es culpa de la flecha: se descuenta)
        local lejosMeta = sqrt((o.meta.wx - yo.wx) ^ 2 + (o.meta.wy - yo.wy) ^ 2)
        local salto = m.posAntes and sqrt((yo.wx - m.posAntes[1]) ^ 2 + (yo.wy - m.posAntes[2]) ^ 2) or 0
        local seAleja = m.lejosAntes and salto > (o.vel or 7) * 0.1 * 1.5 and max(0, lejosMeta - m.lejosAntes) or 0
        if fase[2] == "paralelo" and est == "travel" and medido and m.ydAntes and m.verAntes == gv and yd > m.ydAntes + 1 + seAleja then
          m.sube = (m.sube or 0) + (yd - m.ydAntes - seAleja)
        end
        m.ydAntes, m.verAntes, m.lejosAntes = medido and yd or nil, gv, lejosMeta
        m.posAntes = m.posAntes or {}
        m.posAntes[1], m.posAntes[2] = yo.wx, yo.wy
        -- el rumbo que dicen el rastreador y Hoy (V.UltimaMuestra, 5.º y 6.º) contra la flecha
        if est == "travel" and n2 and w2 and (n2 ~= 0 or w2 ~= 0) and V.UltimaMuestra then
          local _, _, _, _, hn, hw = V.UltimaMuestra()
          m.rumbos = (m.rumbos or 0) + 1
          if not (hn and hw) or angulo(hn, hw, n2, w2) > 10 then m.rumboOtro = (m.rumboOtro or 0) + 1 end
        end
        local g = flechaSigue()
        if g then
          m.primerCamino = m.primerCamino or t
          local l = largo(g.pts)
          if l > m.maxFlecha then m.maxFlecha = l end
        end
        -- junto al camino bueno: ¿la flecha apunta hacia atrás? (solo con camino: buscando va derecho)
        if fase[2] == "paralelo" and bueno and g then
          local _, _, rn, rw = sobre(bueno, yo.wx, yo.wy)
          local e = angulo(dn, dw, rn, rw)
          m.errores[#m.errores + 1] = e
          -- (hacia atrás: más de 100° del sentido del camino; a 90° la flecha te manda derecho a él,
          -- p. ej. cuando el camino que se pidió desde tu lugar sale de lado hacia el camino de siempre)
          if e >= 100 then
            m.atras = m.atras + 1
            if #m.atrasEn < 6 then m.atrasEn[#m.atrasEn + 1] = format("%.1f s %.0f°", t, e) end
            if DETALLE then
              local _, todo = flechaSigue()
              print(format("MIDE [%s] ATRÁS t=%.1f tú (%.1f, %.1f) mira (%.1f, %.1f) fuera %.1f · rumbo flecha (%.2f, %.2f) camino bueno (%.2f, %.2f)",
                o.nombre, t, yo.wx, yo.wy, todo and todo.miraX or 0, todo and todo.miraY or 0, todo and todo.fuera or -1, dn, dw, rn, rw))
            end
          end
        end
        if bueno and o.mideFalta then
          local f, lado, _, _, u = sobre(bueno, yo.wx, yo.wy)
          -- (10 yd hacia donde apunta la flecha: ¿más adelante por el camino bueno, o de regreso?)
          local l = sqrt(dn * dn + dw * dw)
          local adelante
          if l > 0 and m.est == "travel" then
            local _, _, _, _, u2 = sobre(bueno, yo.wx + dn / l * 10, yo.wy + dw / l * 10)
            adelante = u2 - u
          end
          m.f[#m.f + 1] = { t = t, f = f, lado = lado, adelante = adelante, fase = #m.faseEn }
        end
      end
      if k % 15 == 0 then
        local lv, n = lineaVsFlecha()
        m.linea[lv] = (m.linea[lv] or 0) + 1
        if lv == "otra" and #m.otraEn < 5 then m.otraEn[#m.otraEn + 1] = format("%.1f s (%d puntos)", t, n) end
      end
      if DETALLE and k % 30 == 0 then
        local g, todo = flechaSigue()
        local e = bueno and angulo(dn, dw, select(3, sobre(bueno, yo.wx, yo.wy))) or -1
        print(format("MIDE [%s] t=%5.1f tú (%.0f, %.0f) flecha %s %s · sigue %s (%s, %s pts) fuera %s · error %.0f° · línea %s · búsquedas %d",
          o.nombre, t, yo.wx, yo.wy, tostring(m.est), tostring(todo and todo.yardas and floor(todo.yardas)),
          tostring(todo and todo.fuente), tostring(todo and todo.estado), tostring(todo and #todo.pts / 2),
          tostring(todo and todo.fuera and floor(todo.fuera)), e, (lineaVsFlecha()), (med.buscadas or 0) - b0))
      end
      -- moverse
      local paso = (o.vel or 7) * dt
      yo.vel = fase[2] == "quieto" and 0 or (o.vel or 7)
      if fase[2] == "flecha" then
        local l = sqrt(dn * dn + dw * dw)
        if l > 1 and m.est == "travel" then yo.wx, yo.wy = yo.wx + dn / l * paso, yo.wy + dw / l * paso end
      elseif fase[2] == "lado" then
        if not desvio then desvio = { n = -dw, w = dn } end
        local l = sqrt(desvio.n ^ 2 + desvio.w ^ 2)
        if l > 0 then yo.wx, yo.wy = yo.wx + desvio.n / l * paso, yo.wy + desvio.w / l * paso end
      elseif fase[2] == "paralelo" and bueno then
        local resta = paso
        while resta > 0 and idx < #bueno do
          local ax, ay = bueno[idx], bueno[idx + 1]
          local ddx, ddy = ax - q[1], ay - q[2]
          local l = sqrt(ddx * ddx + ddy * ddy)
          if l <= resta then q[1], q[2], resta, idx = ax, ay, resta - l, idx + 2
          else q[1], q[2], resta = q[1] + ddx / l * resta, q[2] + ddy / l * resta, 0 end
        end
        local tx, ty = bueno[idx] and bueno[idx] - q[1] or 0, bueno[idx] and bueno[idx + 1] - q[2] or 0
        local l = sqrt(tx * tx + ty * ty)
        local off = fase[3] or 30
        if l > 0 then yo.wx, yo.wy = q[1] - ty / l * off, q[2] + tx / l * off end
      end
      if m.est == "arrived" then break end
    end
    if m.est == "arrived" then break end
  end
  m.busquedas = (med.buscadas or 0) - b0
  m.recta = recta
  table.sort(m.errores)
  m.mediana = m.errores[floor(#m.errores / 2) + 1] or 0
  m.p90 = m.errores[floor(#m.errores * 0.9) + 1] or 0
  m.peor = m.errores[#m.errores] or 0
  print(format("MIDE [%s] la flecha: primer camino a los %s s, el más largo que siguió %.0f yd (recta %.0f); hacia atrás %d de %d muestras (mediana %.0f°, p90 %.0f°, peor %.0f°); " ..
    "la línea: igual %d, recta %d, otra %d, nada %d; búsquedas %d",
    o.nombre, m.primerCamino and format("%.1f", m.primerCamino) or "NUNCA", m.maxFlecha, recta, m.atras, #m.errores, m.mediana, m.p90, m.peor,
    m.linea.igual, m.linea.recta, m.linea.otra, m.linea.nada, m.busquedas))
  return m, bueno
end

local THERAMORE = { c = 1, wx = -3825.4, wy = -4516.6 }
local DIRGE = { c = 1, wx = -7167.6, wy = -3848.15, mapa = 1446, x = 52.6, y = 28.1 }
local ENCRUCIJADA = { c = 1, wx = -441.8, wy = -2596.1 }
local TRINQUETE = { c = 1, wx = -956, wy = -3754, mapa = 1413, x = 50, y = 50 }
local VILLADORADA = { c = 0, wx = -9465, wy = 16.8 }
local ABADIA = { c = 0, wx = -8913, wy = -133, mapa = 1429, x = 50, y = 50 }
local MARJAL = { c = 1, wx = -4364.3, wy = -4413.75 } -- 65.5 66.6, donde estaba Toxic

local function lineaIgual(m, nombre)
  REVISA(m.linea.otra == 0, format("%s: la línea del mapa dibujó otro camino que el de la flecha en %d de %d vistazos (%s)",
    nombre, m.linea.otra, m.linea.igual + m.linea.recta + m.linea.otra + m.linea.nada, table.concat(m.otraEn, ", ")))
end

PASO("1. Caminar junto al camino: la flecha nunca apunta hacia atrás", function()
  -- (en campo abierto, donde caminar junto al camino se puede: en una ciudad el caminante del banco
  -- atraviesa muros y el camino de verdad da la vuelta por la puerta)
  for _, caso in ipairs({ { "Los Baldíos", ENCRUCIJADA, TRINQUETE, { 15, 30, 40 } } }) do
    for _, lado in ipairs(caso[4]) do
      local nombre = format("%s a %d yd", caso[1], lado)
      local m = correr({ nombre = nombre, desde = caso[2], meta = caso[3], bueno = true, fases = { { 45, "paralelo", lado } } })
      REVISA(#m.errores >= 100, nombre .. ": la flecha casi no tuvo camino (" .. #m.errores .. " muestras)")
      REVISA(m.atras == 0, format("%s: la flecha apuntó hacia atrás en %d de %d muestras (p90 %.0f°: %s)", nombre, m.atras, #m.errores, m.p90,
        table.concat(m.atrasEn, ", ")))
      REVISA(m.p90 <= 80, format("%s: la flecha va muy de lado (p90 %.0f°, la 1.4.6 daba ~60°)", nombre, m.p90))
      REVISA((m.sube or 0) <= 10, format("%s: acercándote, la distancia de la flecha subió %.0f yd", nombre, m.sube or 0))
      lineaIgual(m, nombre)
    end
  end
end)

-- Sigues la flecha `en` s, te vas de lado `por` s y vuelves a seguirla `luego` s.
local function desvio(nombre, desde, meta, en, por, luego, llegar)
  local m = correr({ nombre = nombre, desde = desde, meta = meta, bueno = true, mideFalta = true,
    fases = { { en, "flecha" }, { por, "lado" }, { luego, "flecha" } } })
  local t0, lado0, minimo, sube, corrige, atras = nil, nil, nil, 0, nil, 0
  local f3 = {}
  for _, s in ipairs(m.f) do
    -- (fuera del camino, de lado o volviendo: la flecha nunca de regreso por el camino)
    if s.fase >= 2 and s.lado > 25 and s.adelante and s.adelante < -2 then atras = atras + 1 end
    if s.fase == 3 then
      if not t0 then t0, lado0, minimo = s.t, s.lado, s.f end
      if s.f < minimo then minimo = s.f end
      if s.f - minimo > sube then sube = s.f - minimo end
      f3[#f3 + 1] = s
    end
  end
  -- corrige: lo que falta por el camino baja a paso de caminata (3,5 yd en 1 s) desde ese momento
  for a = 1, #f3 do
    for b = a + 1, #f3 do
      if f3[b].t - f3[a].t >= 1 - 1e-6 then
        if f3[a].f - f3[b].f >= 3.5 then corrige = f3[a].t - t0 end
        break
      end
    end
    if corrige then break end
  end
  print(format("MIDE [%s] al volver: a %.0f yd del camino; corrige a los %s s; la flecha de regreso por el camino en %d muestras; lo más que subió lo que falta: %.0f yd; llegaste: %s",
    nombre, lado0 or -1, corrige and format("%.1f", corrige) or "NUNCA", atras, sube, tostring(m.est == "arrived")))
  REVISA(corrige and corrige <= 2, format("%s: tras desviarte, la flecha tardó %s en llevarte adelante (tope 2 s)", nombre,
    corrige and format("%.1f s", corrige) or "más de " .. luego .. " s"))
  -- (1.5.9b: hasta 1 s: el caminante del banco atraviesa lo que no se cruza y el camino nuevo puede empezar rodeándolo,
  -- unos pasos de lado; la flecha ya no corta por en medio)
  REVISA(atras <= 10, format("%s: fuera del camino, la flecha apuntó de regreso por el camino en %d muestras", nombre, atras))
  REVISA(sube <= 5, format("%s: siguiendo la flecha tras desviarte, te regresó %.0f yd por el camino", nombre, sube))
  if llegar then REVISA(m.est == "arrived", nombre .. ": siguiendo la flecha tras desviarte no llegaste") end
  lineaIgual(m, nombre)
end

PASO("2. Desviarse y volver a la flecha: corrige en 1-2 s y nunca te regresa", function()
  -- Elwynn: sigues la flecha 8 s, te vas de lado 8 s (56 yd) y la sigues hasta llegar (~90 s).
  desvio("desvío en Elwynn", VILLADORADA, ABADIA, 8, 8, 100, true)
  -- Los Baldíos: 12 s, de lado 50 yd, y 20 s más.
  desvio("desvío en Los Baldíos", ENCRUCIJADA, TRINQUETE, 12, 50 / 7, 20, false)
end)

PASO("3. Tras un /reload en el Marjal: la línea es lo que sigue la flecha, nunca la vuelta de los bots", function()
  local m = correr({ nombre = "captura", desde = MARJAL, meta = DIRGE, entrar = true, fases = { { 45, "quieto" }, { 20, "flecha" } } })
  REVISA(m.maxFlecha <= m.recta * 1.6 + 50, format("la flecha siguió un camino de %.0f yd (la recta: %.0f): la vuelta de los bots", m.maxFlecha, m.recta))
  REVISA(m.primerCamino, "la flecha nunca tuvo camino a pie")
  -- Gadgetzan es neutral (maestros de vuelo de los dos bandos): nada de «Pueblo enemigo: Gadgetzan»
  for i, leg in ipairs(S.legs or {}) do
    REVISA(not leg.aviso, format("el tramo %d (%s) avisa «%s» yendo a Gadgetzan, un pueblo neutral", i, tostring(leg.kind), tostring(leg.aviso)))
  end
  lineaIgual(m, "captura")
  REVISA(m.linea.igual > 0, "la línea nunca dibujó el camino de la flecha")
  -- el rastreador y Hoy dicen el rumbo de la flecha, no el del destino («4395 yd al sur» con la flecha al oeste)
  REVISA((m.rumboOtro or 0) == 0, format("el rumbo de Hoy y el rastreador no fue el de la flecha en %d de %d muestras", m.rumboOtro or 0, m.rumbos or 0))
  local Ru = NS_OF("Alfa_Rutas")
  local Rs = Ru and Ru.Rastreador
  if Rs and Rs.Distancia then
    local _, _, _, n2, w2 = V.Muestra()
    local txt = Rs.Distancia() or ""
    local L = { "al norte", "al noroeste", "al oeste", "al suroeste", "al sur", "al sureste", "al este", "al noreste" }
    local quiere = L[floor((((atan2(w2 or 0, n2 or 0) * 180 / pi) + 22.5) % 360) / 45) + 1]
    print(format("MIDE [captura] el rastreador: «%s» (la flecha: %s)", txt, quiere))
    REVISA(txt:find(quiere, 1, true), format("el rastreador dice «%s» y la flecha va %s", txt, quiere))
  end
end)

PASO("4. Rehacer el plan con la misma caminata no tira el camino", function()
  local m = correr({ nombre = "plan", desde = ENCRUCIJADA, meta = TRINQUETE, fases = { { 20, "flecha" } } })
  REVISA(m.primerCamino, "sin camino de la Encrucijada al Trinquete")
  local g = flechaSigue()
  local pts = g and g.pts
  local b0 = V.SenderosMedidas().buscadas or 0
  -- algo cambia el plan (un vuelo aprendido, un rodeo...): la caminata es la misma
  S.sucio = true
  for _ = 1, 20 do NOW = NOW + 0.1 if motorFiel then FIRE(motorFiel, "OnUpdate", 0.1) end V.Muestra() end
  local g2 = flechaSigue()
  REVISA(g2 and g2.pts == pts, "al rehacer el plan la flecha tiró el camino que ya iba bien")
  REVISA((V.SenderosMedidas().buscadas or 0) == b0, "al rehacer el plan se volvió a buscar el camino")
end)

limpio()
PRUEBA_FIN()
