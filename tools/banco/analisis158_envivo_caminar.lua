-- Análisis 1.5.8 (envivo): caminar de verdad con la flecha, cuadro a cuadro.
-- Solo mide (no es prueba de tools/prueba.py).
-- banco: BANCO_FIEL=1
--
-- El banco de siempre corre un pedazo de la búsqueda por cada RUN_TIMERS (1 s del juego) y el jugador
-- se teletransporta entre muestras. Aquí: el reloj fiel (cada C_Timer.After(0) en el cuadro siguiente),
-- cuadros de 1/fps s, el presupuesto de verdad (debugprofilestop real, N.Tarea con el trabajo de los
-- demás si se pide) y el jugador que CAMINA a su velocidad: siguiendo la flecha (lo que hace Toxic) o el
-- camino bueno. Cada 0,1 s una muestra de la flecha (lo que hace su OnUpdate) y se mira lo que dibuja el
-- mapa (Trayecto.Caminos: el mapa de Alfa, el del juego y el minimapa leen lo mismo).
--
-- ENVIVO_CASO = theramore | theramore30 | theramore30carga | theramoreMontado | ventormenta | desvio |
--               entrada | todos (de fábrica)
PRUEBA_AREA("análisis 1.5.8 envivo: caminar")
local CASO = (os and os.getenv and os.getenv("ENVIVO_CASO")) or "todos"
PRUEBA_ENTRAR()
local N, B = AlfaNucleo, AlfaBase
local V = N.Viaje
local VP = V._p
local S = VP.S
local Se = VP.Senderos
local Cl = N.Cliente
local Mu = NS_OF("Alfa_Mundo")
local Tr = Mu and Mu.Trayecto
local format, sqrt, floor, max, min, abs, atan2, pi = string.format, math.sqrt, math.floor, math.max, math.min, math.abs, math.atan2, math.pi
local reloj = os.clock

UnitFactionGroup = function() return "Alliance", "Alianza" end
UnitLevel = function() return 35 end
UnitRace = function() return "Humano", "Human", 1 end
local yo = { c = 1, wx = -3825.4, wy = -4516.6, vel = 0 }
rawset(Cl, "PosicionJugador", function() return yo.c, yo.wx, yo.wy end)
rawset(Cl, "MiPosicionMundo", function() return yo.c, yo.wx, yo.wy end)
rawset(Cl, "EnInstancia", function() return false end)
rawset(Cl, "EnVuelo", function() return false end)
rawset(Cl, "Orientacion", function() return 0 end)
UnitPosition = function() return yo.wx, yo.wy, 0, 1 end
GetUnitSpeed = function() return yo.vel, 7, 7, 4.72 end
IsIndoors = function() return false end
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
  if VP.OlvidarMuestra then VP.OlvidarMuestra() end
  if VP.OlvidarRodeo then VP.OlvidarRodeo() end
end

local function ocupado(ms) local t = reloj() + ms / 1000 while reloj() < t do end end

-- El camino bueno (de una vez): para el jugador que no sigue la flecha. Deja todo olvidado.
local function caminoBueno(desde, meta)
  VP.sincrono = true
  local pts, yd = V.Sendero(desde.c, desde.wx, desde.wy, meta.wx, meta.wy)
  VP.sincrono = nil
  Se.Olvidar(true)
  return pts, yd
end

-- ¿La línea del mapa es el camino que sigue la flecha? -> "igual" | "otra" | "recta" | "nada"
local function lineaVsFlecha()
  if not (Tr and Tr.Caminos) then return "sinMapa" end
  local ok, lst = pcall(Tr.Caminos)
  local p = ok and type(lst) == "table" and lst[1] or nil
  if not p then return "nada", 0 end
  local ca = S.camino
  if not (ca and ca.pts) then return (p.n <= 2 and "recta" or "otra"), p.n end
  local pts = ca.pts
  -- (mismo largo y mismo punto de en medio: el mismo camino)
  local n = #pts / 2
  local k = floor(n / 2) * 2 + 1
  if p.n == n and abs(p.x[(k + 1) / 2] - pts[k]) < 0.5 and abs(p.y[(k + 1) / 2] - pts[k + 1]) < 0.5 then return "igual", p.n end
  return "otra", p.n
end

-- o = { nombre, desde, meta = { c, wx, wy, mapa, x, y }, fps, vel, seg, modo = "flecha" | "camino" | "quieto",
--       otrosMs, desvio = { en = s, yd = 60, por = s }, entrar = bool }
local function correr(o)
  limpio()
  yo.c, yo.wx, yo.wy = o.desde.c, o.desde.wx, o.desde.wy
  local bueno
  if o.modo == "camino" or o.modo == "paralelo" then
    local yd
    bueno, yd = caminoBueno(o.desde, o.meta)
    print(format("MIDE [%s] camino bueno: %s yd, %d puntos", o.nombre, tostring(yd and floor(yd)), bueno and #bueno / 2 or 0))
  end
  local idx = 3
  if o.entrar then FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false) end
  local m0 = V.SenderosMedidas()
  local buscadas0, halladas0 = m0.buscadas or 0, m0.halladas or 0
  V.Destino(o.meta.mapa, o.meta.x, o.meta.y, o.nombre, { mundo = { c = o.meta.c, wx = o.meta.wx, wy = o.meta.wy } })
  local dt = 1 / (o.fps or 60)
  local t0 = NOW
  local tiempos = { recta = 0, senderos = 0, red = 0, otro = 0 }
  local lineaT = { igual = 0, otra = 0, recta = 0, nada = 0, sinMapa = 0 }
  local primerSend, buscadasVistas, ultimaB = nil, buscadas0, nil
  local caminoVisto, ptsVistos, fuenteVista
  local est, dist, dn, dw, medido = nil, nil, 0, 0, false
  local acum = 0
  local desviado = nil
  local peor = 0
  local lineaAntes
  local frames = floor((o.seg or 60) / dt)
  for k = 1, frames do
    NOW = NOW + dt
    local t = NOW - t0
    local c0 = reloj()
    if o.otrosMs and o.otrosMs > 0 and N.Tarea then
      local tt = N.Tarea.Abrir()
      ocupado(o.otrosMs)
      N.Tarea.Cerrar(tt)
    end
    if motorFiel then FIRE(motorFiel, "OnUpdate", dt) end
    if Nr then FIRE(Nr, "OnUpdate", dt) end
    acum = acum + dt
    if acum >= 0.1 then
      acum = 0
      local e2, d2, _, n2, w2, m2 = V.Muestra()
      est, dist, medido = e2, d2, m2
      if n2 and w2 then dn, dw = n2, w2 end
    end
    peor = max(peor, (reloj() - c0) * 1000)
    -- ¿Qué sigue la flecha?
    local ca = S.camino
    local fuente = (ca and ca.fuente) or "recta"
    if not (fuente == "senderos" or fuente == "red") then fuente = "recta" end
    tiempos[fuente] = tiempos[fuente] + dt
    if fuente == "senderos" and not primerSend then primerSend = t end
    local pts = ca and ca.pts
    if ca ~= caminoVisto or pts ~= ptsVistos or fuente ~= fuenteVista then
      print(format("MIDE [%s] t=%5.1f flecha: %s%s · %s yd · tú en (%.0f, %.0f)", o.nombre, t, fuente,
        ca and ca.fuera and " (fuera)" or "", tostring(dist and floor(dist)), yo.wx, yo.wy))
      caminoVisto, ptsVistos, fuenteVista = ca, pts, fuente
    end
    -- ¿Otro plan (versión de la ruta)?
    if S.version ~= o.versionVista then
      o.versionVista = S.version
      local partes = {}
      for i, l in ipairs(S.legs or {}) do
        partes[#partes + 1] = format("%s→(%.0f,%.0f)%s", tostring(l.kind), l.to and l.to.wx or 0, l.to and l.to.wy or 0, l.label and (" «" .. tostring(l.label) .. "»") or "")
      end
      print(format("MIDE [%s] t=%5.1f PLAN v%d (planes %d): %s", o.nombre, t, S.version, S.planes or 0, table.concat(partes, " | ")))
    end
    -- ¿Empezó otra búsqueda?
    local m = V.SenderosMedidas()
    if (m.buscadas or 0) ~= buscadasVistas then
      local b = m.ultima
      local antes = ultimaB
      local dej = antes and (antes.hecha and (antes.motivo or "hallada") or "DEJADA a medias") or "-"
      print(format("MIDE [%s] t=%5.1f búsqueda nueva #%d desde (%.0f, %.0f)%s · la de antes: %s", o.nombre, t,
        (m.buscadas or 0) - buscadas0, b and b.x1 or 0, b and b.y1 or 0,
        antes and format(" a %.0f yd de la de antes", sqrt((b.x1 - antes.x1) ^ 2 + (b.y1 - antes.y1) ^ 2)) or "", dej))
      buscadasVistas, ultimaB = m.buscadas or 0, b
    end
    -- La línea del mapa (cada 0,5 s)
    if k % floor(0.5 / dt) == 0 then
      local lv, n = lineaVsFlecha()
      lineaT[lv] = (lineaT[lv] or 0) + 0.5
      if lv ~= lineaAntes then
        print(format("MIDE [%s] t=%5.1f línea del mapa: %s (%d puntos) · flecha: %s", o.nombre, t, lv, n or 0, fuente))
        lineaAntes = lv
      end
    end
    -- Detalle cada 0,5 s: a dónde apunta la flecha contra el camino bueno
    if o.detalle and k % floor(0.5 / dt) == 0 then
      local ang = atan2(dw, dn)
      local bang
      if bueno and bueno[idx] then bang = atan2(bueno[idx + 1] - yo.wy, bueno[idx] - yo.wx) end
      local err = bang and abs(((ang - bang + pi) % (2 * pi)) - pi) * 180 / pi or nil
      local lv, n = lineaVsFlecha()
      print(format("MIDE [%s] t=%5.1f tú (%.0f, %.0f) · flecha %s %s yd %s · camino %s i=%s/%s%s · línea %s %d · error contra el camino bueno %s°",
        o.nombre, t, yo.wx, yo.wy, tostring(est), tostring(dist and floor(dist)), medido and "camino" or "recta",
        fuente, ca and ca.i or "-", pts and #pts or "-", ca and ca.fuera and " FUERA" or "", lv, n or 0, err and floor(err) or "-"))
    end
    -- Moverse
    local paso = (o.vel or 7) * dt
    yo.vel = o.modo == "quieto" and 0 or (o.vel or 7)
    if o.desvio and t >= o.desvio.en and t < o.desvio.en + o.desvio.por then
      -- a un lado del camino (perpendicular a la flecha)
      if not desviado then desviado = { dn = -dw, dw = dn } print(format("MIDE [%s] t=%5.1f te desvías %.0f s", o.nombre, t, o.desvio.por)) end
      local l = sqrt(desviado.dn ^ 2 + desviado.dw ^ 2)
      if l > 0 then yo.wx, yo.wy = yo.wx + desviado.dn / l * paso, yo.wy + desviado.dw / l * paso end
    elseif o.modo == "flecha" then
      local l = sqrt(dn * dn + dw * dw)
      if l > 1 then yo.wx, yo.wy = yo.wx + dn / l * paso, yo.wy + dw / l * paso end
    elseif (o.modo == "camino" or o.modo == "paralelo") and bueno then
      o.q = o.q or { o.desde.wx, o.desde.wy }
      local q = o.q
      local resta = paso
      while resta > 0 and idx < #bueno do
        local ax, ay = bueno[idx], bueno[idx + 1]
        local ddx, ddy = ax - q[1], ay - q[2]
        local l = sqrt(ddx * ddx + ddy * ddy)
        if l <= resta then q[1], q[2], resta, idx = ax, ay, resta - l, idx + 2
        else q[1], q[2], resta = q[1] + ddx / l * resta, q[2] + ddy / l * resta, 0 end
      end
      local off = o.modo == "paralelo" and (o.offset or 30) or 0
      local tx, ty = bueno[idx] and bueno[idx] - q[1] or 0, bueno[idx] and bueno[idx + 1] - q[2] or 0
      local l = sqrt(tx * tx + ty * ty)
      if l > 0 then yo.wx, yo.wy = q[1] - ty / l * off, q[2] + tx / l * off else yo.wx, yo.wy = q[1], q[2] end
      -- (el error contra el rumbo del camino: hacia adelante = 0°, de vuelta al camino = 90°, para atrás = 180°)
      if l > 0 and o.modo == "paralelo" and k % floor(0.5 / dt) == 0 then
        local e = abs(((atan2(dw, dn) - atan2(ty, tx) + pi) % (2 * pi)) - pi) * 180 / pi
        o.err = o.err or {}
        o.err[#o.err + 1] = e
      end
    end
    if est == "arrived" then print(format("MIDE [%s] t=%5.1f llegaste", o.nombre, t)) break end
  end
  if o.err then
    table.sort(o.err)
    local atras, de90 = 0, 0
    for _, e in ipairs(o.err) do if e >= 90 then atras = atras + 1 end if e >= 60 then de90 = de90 + 1 end end
    print(format("MIDE [%s] PARALELO a %d yd: error mediano %.0f°, p90 %.0f°; >=60° en %d de %d muestras, >=90° (hacia atrás) en %d",
      o.nombre, o.offset or 30, o.err[floor(#o.err / 2) + 1] or 0, o.err[floor(#o.err * 0.9) + 1] or 0, de90, #o.err, atras))
  end
  local m = V.SenderosMedidas()
  print(format("MIDE [%s] RESUMEN %.0f s a %d fps, %.1f yd/s, %s: la flecha siguió senderos %.0f s, red %.0f s, recta %.0f s; " ..
    "primer camino de senderos a los %s s; búsquedas %d (halladas %d); la línea: igual %.0f s, otra %.0f s, recta %.0f s; peor cuadro %.1f ms",
    o.nombre, o.seg or 60, o.fps or 60, o.vel or 7, o.modo, tiempos.senderos, tiempos.red, tiempos.recta,
    primerSend and format("%.1f", primerSend) or "NUNCA", (m.buscadas or 0) - buscadas0, (m.halladas or 0) - halladas0,
    lineaT.igual or 0, lineaT.otra or 0, lineaT.recta or 0, peor))
end

local THERAMORE = { c = 1, wx = -3825.4, wy = -4516.6 }
local DIRGE = { c = 1, wx = -7167.6, wy = -3848.15, mapa = 1446, x = 52.6, y = 28.1 }
local MERCADERES = { c = 0, wx = -8830, wy = 640 }
local ABADIA = { c = 0, wx = -8902, wy = -113, mapa = 1429, x = 50, y = 50 }
local function caso(n) return CASO == "todos" or CASO == n end

if caso("theramore") then
  PASO("theramore a pie, 60 fps, siguiendo la flecha", function()
    correr({ nombre = "theramore", desde = THERAMORE, meta = DIRGE, fps = 60, vel = 7, seg = 60, modo = "flecha" })
  end)
end
if caso("theramore30") then
  PASO("theramore a pie, 30 fps, siguiendo la flecha", function()
    correr({ nombre = "theramore30", desde = THERAMORE, meta = DIRGE, fps = 30, vel = 7, seg = 60, modo = "flecha" })
  end)
end
if caso("theramore30carga") then
  PASO("theramore a pie, 30 fps, el resto de Alfa usa 6 ms del cuadro", function()
    correr({ nombre = "theramore30carga", desde = THERAMORE, meta = DIRGE, fps = 30, vel = 7, seg = 60, modo = "flecha", otrosMs = 6 })
  end)
end
if caso("theramoreMontado") then
  PASO("theramore montado, 30 fps", function()
    correr({ nombre = "theramoreMontado", desde = THERAMORE, meta = DIRGE, fps = 30, vel = 11.2, seg = 60, modo = "flecha" })
  end)
end
if caso("ventormenta") then
  PASO("ventormenta → abadía a pie, 60 fps, siguiendo la flecha", function()
    correr({ nombre = "ventormenta", desde = MERCADERES, meta = ABADIA, fps = 60, vel = 7, seg = 40, modo = "flecha" })
  end)
end
if caso("desvio") then
  PASO("ventormenta → abadía por el camino bueno, con un desvío de 8 s a los 12 s", function()
    correr({ nombre = "desvio", desde = MERCADERES, meta = ABADIA, fps = 60, vel = 7, seg = 45, modo = "camino",
      desvio = { en = 12, por = 8 }, detalle = true })
  end)
end
if caso("desvioLargo") then
  PASO("theramore por el camino bueno, con un desvío de 10 s a los 15 s (sin cambio de plan)", function()
    correr({ nombre = "desvioLargo", desde = THERAMORE, meta = DIRGE, fps = 60, vel = 7, seg = 60, modo = "camino",
      desvio = { en = 15, por = 10 } })
  end)
end
if caso("entradaLarga") then
  PASO("theramore justo tras entrar, 120 s caminando por el camino bueno", function()
    correr({ nombre = "entradaLarga", desde = THERAMORE, meta = DIRGE, fps = 60, vel = 7, seg = 120, modo = "camino", entrar = true })
  end)
end
if caso("paralelo") then
  for _, off in ipairs({ 15, 30, 40 }) do
    PASO("theramore caminando junto al camino, a " .. off .. " yd", function()
      correr({ nombre = "paralelo" .. off, desde = THERAMORE, meta = DIRGE, fps = 60, vel = 7, seg = 50, modo = "paralelo", offset = off })
    end)
  end
end
if caso("captura") then
  PASO("la captura de Toxic: Marjal Revolcafango 65.5, 66.6 tras un /reload", function()
    correr({ nombre = "captura", desde = { c = 1, wx = -4364.3, wy = -4413.75 }, meta = DIRGE, fps = 60, vel = 0, seg = 50, modo = "quieto", entrar = true })
    local Tz = Tr and Tr.Caminos and Tr.Caminos()
    local p = Tz and Tz[1]
    if p then
      local yd = 0
      for i = 2, p.n do yd = yd + sqrt((p.x[i] - p.x[i - 1]) ^ 2 + (p.y[i] - p.y[i - 1]) ^ 2) end
      local maxN, minW = -1e9, 1e9
      for i = 1, p.n do if p.x[i] > maxN then maxN = p.x[i] end end
      print(format("MIDE [captura] la línea del mapa: %d puntos, %.0f yd, llega al norte hasta x=%.0f (tú en x=%.0f; Dirge en x=%.0f)", p.n, yd, maxN, -4364, DIRGE.wx))
    end
    local est, dist, _, _, _, medido = V.Muestra()
    print(format("MIDE [captura] la flecha: %s %s yd %s", tostring(est), tostring(dist and floor(dist)), medido and "(por camino)" or "(recta)"))
  end)
end
if caso("entrada") then
  PASO("theramore justo tras entrar (/reload): la red primero", function()
    correr({ nombre = "entrada", desde = THERAMORE, meta = DIRGE, fps = 60, vel = 0, seg = 45, modo = "quieto", entrar = true })
  end)
end

if caso("paraleloBarrens") then
  local ENC = { c = 1, wx = -441.8, wy = -2596.1 }
  local TRIN = { c = 1, wx = -956, wy = -3754, mapa = 1413, x = 50, y = 50 }
  for _, off in ipairs(os.getenv("ENVIVO_OFF") and { tonumber(os.getenv("ENVIVO_OFF")) } or { 0, 15, 30, 40 }) do
    PASO("barrens paralelo " .. off, function() correr({ nombre = "barrens" .. off, desde = ENC, meta = TRIN, fps = 60, vel = 7, seg = 60, modo = "paralelo", offset = off, detalle = os.getenv("ENVIVO_OFF") ~= nil }) end)
  end
end
PRUEBA_FIN()
