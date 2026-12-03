-- Análisis 1.5.8 (caminos): ¿qué hace la flecha cuando te mueves, te sales del camino o acabas de entrar?
-- Solo mide (no es prueba de tools/prueba.py). La base (cuadros de verdad, reloj fiel, debugprofilestop real) es la de
-- analisis158_envivo_caminar.lua; aquí, los casos del área caminos:
--   salida    te sales del camino a los pocos segundos de empezar (a menos de 66 yd de donde se buscó): ¿la flecha
--             te regresa a donde empezaste? (V.Sendero reusa el camino hallado y le pone una recta a su salida)
--   mapa      /reload junto a Theramore con la guía en Dirge Hojágil: la línea del mapa contra la flecha (caso real)
--   corredor  del Campamento Revolcafango a Gadgetzan: cuánto tarda, qué enseña y qué camino da (la red de antes
--             no conoce el Gran Elevador)
--   oscila    siguiendo la flecha 90 s: búsquedas, vueltas de la flecha (> 120° de un vistazo a otro)
-- banco: BANCO_FIEL=1
--   ALFA_DIST=dist158-caminos BANCO_FIEL=1 CAMINOS_CASO=todos python -I tools/escena.py analisis158_caminos_recalcular.lua
PRUEBA_AREA("análisis 1.5.8 caminos: recalcular")
local CASO = (os and os.getenv and os.getenv("CAMINOS_CASO")) or "todos"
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
UnitPosition = function() return yo.wx, yo.wy, 0, yo.c end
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

local function largo(p)
  local l = 0
  for k = 1, #p - 3, 2 do l = l + sqrt((p[k + 2] - p[k]) ^ 2 + (p[k + 3] - p[k + 1]) ^ 2) end
  return l
end
-- Lo que falta por un camino (lista plana) desde el punto más cercano a ti
local function falta(p, x, y)
  local mejor, md, resto = nil, math.huge, 0
  local n = #p
  for k = 1, n - 3, 2 do
    local ax, ay, bx, by = p[k], p[k + 1], p[k + 2], p[k + 3]
    local vx, vy = bx - ax, by - ay
    local l2 = vx * vx + vy * vy
    local t = l2 > 0 and max(0, min(1, ((x - ax) * vx + (y - ay) * vy) / l2)) or 0
    local qx, qy = ax + vx * t, ay + vy * t
    local d = sqrt((qx - x) ^ 2 + (qy - y) ^ 2)
    if d < md then md, mejor = d, { k = k, qx = qx, qy = qy } end
  end
  if not mejor then return nil end
  resto = sqrt((p[mejor.k + 2] - mejor.qx) ^ 2 + (p[mejor.k + 3] - mejor.qy) ^ 2)
  for k = mejor.k + 2, n - 3, 2 do resto = resto + sqrt((p[k + 2] - p[k]) ^ 2 + (p[k + 3] - p[k + 1]) ^ 2) end
  return resto, md
end

-- La línea del mapa (Trayecto.Caminos, lo que leen el mapa de Alfa, el del juego y el minimapa):
-- -> "igual" (el camino de la flecha), "otra", "recta", "nada"; y su largo
local function linea()
  if not (Tr and Tr.Caminos) then return "sinMapa", 0 end
  local ok, lst = pcall(Tr.Caminos)
  local p = ok and type(lst) == "table" and lst[1] or nil
  if not p then return "nada", 0 end
  local l = 0
  for i = 2, p.n do l = l + sqrt((p.x[i] - p.x[i - 1]) ^ 2 + (p.y[i] - p.y[i - 1]) ^ 2) end
  local ca = S.camino
  if not (ca and ca.pts) then return (p.n <= 2 and "recta" or "otra"), l end
  local pts = ca.pts
  local n = #pts / 2
  local k = floor(n / 2) * 2 + 1
  if p.n == n and abs(p.x[(k + 1) / 2] - pts[k]) < 0.5 and abs(p.y[(k + 1) / 2] - pts[k + 1]) < 0.5 then return "igual", l end
  return "otra", l
end

-- o = { nombre, desde, meta, fps, vel, seg, modo = "flecha" | "quieto", desvio = { en, por }, entrar, bueno }
local function correr(o)
  limpio()
  yo.c, yo.wx, yo.wy = o.desde.c, o.desde.wx, o.desde.wy
  local bueno = o.bueno
  if o.entrar then FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false) end
  local m0 = V.SenderosMedidas()
  local buscadas0 = m0.buscadas or 0
  V.Destino(o.meta.mapa, o.meta.x, o.meta.y, o.nombre, { mundo = { c = o.meta.c, wx = o.meta.wx, wy = o.meta.wy } })
  local dt = 1 / (o.fps or 60)
  local t0 = NOW
  local est, dist, dn, dw, medido = nil, nil, 0, 0, false
  local acum, desviado = 0, nil
  local frames = floor((o.seg or 60) / dt)
  local antesAng, vueltas, caminado, atras = nil, 0, 0, 0
  local faltaAntes, tFalta = nil, 0
  local vistoCa, vistoPts, vistoFuente, vistaLinea, vistaLargo = nil, nil, nil, nil, nil
  local salidaVieja
  local tSend
  for k = 1, frames do
    NOW = NOW + dt
    local t = NOW - t0
    if motorFiel then FIRE(motorFiel, "OnUpdate", dt) end
    if Nr then FIRE(Nr, "OnUpdate", dt) end
    acum = acum + dt
    if acum >= 0.1 then
      acum = 0
      local e2, d2, _, n2, w2, m2 = V.Muestra()
      est, dist, medido = e2, d2, m2
      if n2 and w2 then dn, dw = n2, w2 end
      local ang = atan2(dw, dn)
      if antesAng and o.modo == "flecha" and not (o.desvio and t >= o.desvio.en and t < o.desvio.en + o.desvio.por) then
        local dif = abs(((ang - antesAng + pi) % (2 * pi)) - pi)
        if dif > 2 * pi / 3 then
          vueltas = vueltas + 1
          print(format("MIDE [%s] t=%5.1f la flecha da la vuelta (%.0f°) · tú (%.0f, %.0f)", o.nombre, t, dif * 180 / pi, yo.wx, yo.wy))
        end
      end
      antesAng = ang
    end
    local ca = S.camino
    local fuente = (ca and ca.fuente) or "recta"
    if ca ~= vistoCa or (ca and ca.pts) ~= vistoPts or fuente ~= vistoFuente then
      local yd = ca and ca.pts and largo(ca.pts) or nil
      print(format("MIDE [%s] t=%5.1f flecha: %s%s · camino %s yd · muestra %s yd · tú (%.0f, %.0f)", o.nombre, t, fuente,
        ca and ca.fuera and " (fuera)" or "", yd and floor(yd) or "-", tostring(dist and floor(dist)), yo.wx, yo.wy))
      if not tSend and fuente == "senderos" then tSend = t end
      -- (un camino nuevo que empieza con una recta a la salida de uno ya hallado: V.Sendero lo reusó)
      if ca and ca.pts and #ca.pts >= 6 then
        local p = ca.pts
        local ax, ay = p[3] - p[1], p[4] - p[2]
        local bx, by = p[5] - p[3], p[6] - p[4]
        local la, lb = sqrt(ax * ax + ay * ay), sqrt(bx * bx + by * by)
        if la > 5 and lb > 5 then
          local cosang = (ax * bx + ay * by) / (la * lb)
          if cosang < -0.3 then
            print(format("MIDE [%s] t=%5.1f   el camino nuevo empieza hacia atrás: %.0f yd hasta (%.0f, %.0f) y luego da la vuelta (%.0f°)",
              o.nombre, t, la, p[3], p[4], math.acos(max(-1, min(1, cosang))) * 180 / pi))
            salidaVieja = { p[3], p[4] }
          end
        end
      end
      vistoCa, vistoPts, vistoFuente = ca, ca and ca.pts, fuente
    end
    if k % floor(0.5 / dt) == 0 then
      local lv, l = linea()
      if lv ~= vistaLinea or abs((l or 0) - (vistaLargo or 0)) > 50 then
        print(format("MIDE [%s] t=%5.1f línea del mapa: %s, %.0f yd · flecha: %s", o.nombre, t, lv, l or 0, fuente))
        vistaLinea, vistaLargo = lv, l
      end
      if bueno then
        local f = falta(bueno, yo.wx, yo.wy)
        if f then
          if faltaAntes and f > faltaAntes + 3 and o.modo == "flecha" and not (o.desvio and t >= o.desvio.en and t < o.desvio.en + o.desvio.por) then
            atras = atras + (f - faltaAntes)
          end
          faltaAntes = f
        end
      end
    end
    if o.detalle and k % floor(1 / dt) == 0 then
      local f, lado = nil, nil
      if bueno then f, lado = falta(bueno, yo.wx, yo.wy) end
      local ca2 = S.camino
      local hacia = ""
      if ca2 and ca2.pts and ca2.i and ca2.pts[ca2.i] then
        hacia = format(" -> punto %d/%d (%.0f, %.0f)", (ca2.i + 1) / 2, #ca2.pts / 2, ca2.pts[ca2.i], ca2.pts[ca2.i + 1])
      end
      print(format("MIDE [%s] t=%5.1f tú (%.0f, %.0f) · %s %s yd %s · %s%s%s · por el bueno faltan %s yd, a %s yd de él",
        o.nombre, t, yo.wx, yo.wy, tostring(est), tostring(dist and floor(dist)), medido and "camino" or "recta",
        fuente, ca2 and ca2.fuera and " FUERA" or "", hacia, f and floor(f) or "-", lado and floor(lado) or "-"))
    end
    local paso = (o.vel or 7) * dt
    yo.vel = o.modo == "quieto" and 0 or (o.vel or 7)
    if o.desvio and t >= o.desvio.en and t < o.desvio.en + o.desvio.por then
      if not desviado then
        desviado = { dn = -dw, dw = dn }
        print(format("MIDE [%s] t=%5.1f te sales del camino %.0f s (a un lado) desde (%.0f, %.0f)", o.nombre, t, o.desvio.por, yo.wx, yo.wy))
      end
      local l = sqrt(desviado.dn ^ 2 + desviado.dw ^ 2)
      if l > 0 then yo.wx, yo.wy = yo.wx + desviado.dn / l * paso, yo.wy + desviado.dw / l * paso end
    elseif o.modo == "flecha" then
      local l = sqrt(dn * dn + dw * dw)
      if l > 1 then yo.wx, yo.wy = yo.wx + dn / l * paso, yo.wy + dw / l * paso caminado = caminado + paso end
    end
    if est == "arrived" then print(format("MIDE [%s] t=%5.1f llegaste", o.nombre, t)) break end
  end
  local m = V.SenderosMedidas()
  print(format("MIDE [%s] RESUMEN %.0f s: búsquedas %d, reintentos a la red %d, vueltas de la flecha %d, caminaste %.0f yd, " ..
    "de ellas hacia atrás (lo que falta por el camino bueno subió) %.0f yd; primer camino de senderos: %s s; queda %s yd por el bueno",
    o.nombre, o.seg or 60, (m.buscadas or 0) - buscadas0, S.reintentos or 0, vueltas, caminado, atras,
    tSend and format("%.1f", tSend) or "nunca", bueno and floor(falta(bueno, yo.wx, yo.wy) or -1) or "-"))
end

local function caminoBueno(desde, meta)
  VP.sincrono = true
  local pts, yd = V.Sendero(desde.c, desde.wx, desde.wy, meta.wx, meta.wy)
  VP.sincrono = nil
  Se.Olvidar(true)
  return pts, yd
end

local THERAMORE = { c = 1, wx = -3825.4, wy = -4516.6 }
local REVOLCAFANGO = { c = 1, wx = -4364.3, wy = -4413.8 } -- (Marjal Revolcafango 65.5, 66.6: la captura)
local CAMPAMENTO = { c = 1, wx = -2803, wy = -3390 }        -- (Marjal Revolcafango 46, 22)
local DIRGE = { c = 1, wx = -7167.6, wy = -3848.15, mapa = 1446, x = 52.6, y = 28.1 }
local VILLADORADA = { c = 0, wx = -9465.6, wy = 16.8 }
local ABADIA = { c = 0, wx = -8902, wy = -113, mapa = 1429, x = 50, y = 50 }
local function caso(n) return CASO == "todos" or CASO == n end

if caso("salida") then
  PASO("salida: te sales del camino a los 2 s (cerca de donde se buscó)", function()
    local bueno = caminoBueno(VILLADORADA, ABADIA)
    correr({ nombre = "salida", desde = VILLADORADA, meta = ABADIA, fps = 60, vel = 7, seg = 40, modo = "flecha",
      desvio = { en = 2, por = 8 }, bueno = bueno, detalle = true })
  end)
  PASO("salida2: te sales del camino lejos de donde se buscó (a los 20 s)", function()
    local bueno = caminoBueno(VILLADORADA, ABADIA)
    correr({ nombre = "salida2", desde = VILLADORADA, meta = ABADIA, fps = 60, vel = 7, seg = 50, modo = "flecha",
      desvio = { en = 20, por = 8 }, bueno = bueno })
  end)
end
if caso("mapa") then
  PASO("mapa: /reload junto a Theramore, la guía en Dirge Hojágil (las capturas 5 y 6)", function()
    correr({ nombre = "mapa", desde = REVOLCAFANGO, meta = DIRGE, fps = 60, vel = 0, seg = 50, modo = "quieto", entrar = true })
  end)
  PASO("mapa2: lo mismo sin /reload", function()
    correr({ nombre = "mapa2", desde = REVOLCAFANGO, meta = DIRGE, fps = 60, vel = 0, seg = 15, modo = "quieto" })
  end)
end
if caso("corredor") then
  PASO("corredor: Campamento Revolcafango -> Gadgetzan, quieto", function()
    correr({ nombre = "corredor", desde = CAMPAMENTO, meta = DIRGE, fps = 60, vel = 0, seg = 40, modo = "quieto" })
  end)
end
if caso("ventormenta") then
  -- (el caso de Toxic: en Ventormenta, a la calle de su instructor de Cocina; Forever no da tu altura e IsIndoors()
  -- es falso en las calles: el piso de salida es el suelo escondido bajo la ciudad)
  PASO("ventormenta: Distrito de Mercaderes -> instructor de Cocina (PNJ 5482), ¿por qué piso?", function()
    local yo0 = { c = 0, wx = -8805, wy = 515 }
    local META = { c = 0, wx = -8611, wy = 365, mapa = 1453, x = 50, y = 50 }
    correr({ nombre = "ventormenta", desde = yo0, meta = META, fps = 60, vel = 0, seg = 3, modo = "quieto" })
    local R, C, capa, z = V.SenderoMeta()
    local pisos = {}
    if R then
      for k = 0, 7 do
        local zz, edif = Se.AlturaDe(0, R, C, k)
        if zz then pisos[#pisos + 1] = format("capa %d z=%d%s", k, zz, edif and " (edificio)" or "") end
      end
    end
    print(format("MIDE [ventormenta] la búsqueda llegó a la capa %s, altura %s; pisos de esa celda: %s", tostring(capa), tostring(z), table.concat(pisos, ", ")))
    local ca = S.camino
    if ca and ca.pts then
      local p = ca.pts
      local partes = {}
      for k = 1, #p - 1, 2 do partes[#partes + 1] = format("(%.0f,%.0f)", p[k], p[k + 1]) end
      print("MIDE [ventormenta] puntos del camino: " .. table.concat(partes, " "))
    end
  end)
end
if caso("oscila") then
  PASO("oscila: Revolcafango -> Gadgetzan siguiendo la flecha 90 s", function()
    local bueno = caminoBueno(REVOLCAFANGO, DIRGE)
    correr({ nombre = "oscila", desde = REVOLCAFANGO, meta = DIRGE, fps = 60, vel = 7, seg = 90, modo = "flecha", bueno = bueno })
  end)
end

PRUEBA_FIN()
