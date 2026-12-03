-- Análisis 1.5.8 (envivo), en la 1.4.6 (Polestar): los mismos casos que analisis158_envivo_caminar.lua, cuadro a
-- cuadro, con el reloj de verdad para el presupuesto del buscador (Path.clock) y C_Timer.After(0) en el cuadro
-- siguiente (aquí mismo: el banco de la 1.4.6 no tiene reloj fiel).
-- ENVIVO_CASO = theramore | theramore30 | theramoreMontado | ventormenta | desvio | todos
PRUEBA_AREA("análisis 1.5.8 envivo en la 1.4.6")
local CASO = (os and os.getenv and os.getenv("ENVIVO_CASO")) or "todos"
local reloj = os.clock
-- El descompresor del juego (C_EncodingUtil), con zlib de Python; su costo no cuenta en el reloj del buscador
-- (en el juego es código nativo). El bloque binario pasa a Python en base64 (lupa solo pasa texto).
local mockMs = 0
do
  local abc = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  local A = {}
  for i = 1, 64 do A[i - 1] = abc:sub(i, i) end
  local byte, concat, floor = string.byte, table.concat, math.floor
  local function b64(s)
    local out, n = {}, 0
    for i = 1, #s, 3 do
      local a, b, c = byte(s, i, i + 2)
      local v = a * 65536 + (b or 0) * 256 + (c or 0)
      n = n + 1
      out[n] = A[floor(v / 262144) % 64] .. A[floor(v / 4096) % 64] .. (b and A[floor(v / 64) % 64] or "=") .. (c and A[v % 64] or "=")
    end
    return concat(out)
  end
  C_EncodingUtil = {
    DecodeBase64 = function(s) local t0 = reloj() local r = PY_B64(s) mockMs = mockMs + (reloj() - t0) * 1000 return r end,
    DecompressString = function(s) local t0 = reloj() local r = PY_INFLATE(b64(s)) mockMs = mockMs + (reloj() - t0) * 1000 return r end,
  }
  Enum = Enum or {}
  Enum.CompressionMethod = Enum.CompressionMethod or { Zlib = 0, Deflate = 1 }
end
PRUEBA_ENTRAR()
local ns = NS_OF("Alfa")
local Nav = ns.Nav
local C = ns.Compat
local format, sqrt, floor, max, abs, atan2, pi = string.format, math.sqrt, math.floor, math.max, math.abs, math.atan2, math.pi
local reloj = os.clock

UnitFactionGroup = function() return "Alliance", "Alianza" end
UnitLevel = function() return 35 end
UnitRace = function() return "Humano", "Human", 1 end
local yo = { c = 1, wx = -3825.4, wy = -4516.6 }
C.GetPlayerWorldPosition = function() return yo.c, yo.wx, yo.wy end
C.GetPlayerFacing = function() return 0 end
C.IsInInstance = function() return false end
C.IsOnTaxi = function() return false end
IsIndoors = function() return false end
local mundos = {}
local m2w = C.MapToWorld
C.MapToWorld = function(m, x, y, f)
  local w = mundos[m]
  if w then return w.c, w.wx, w.wy end
  return m2w(m, x, y, f)
end

-- Cuadros: C_Timer.After con su espera de verdad, uno por cuadro (como el juego).
local cola = {}
local function programar(s, fn, t) t = t or {} t.fn, t.cuando = fn, NOW + (tonumber(s) or 0) cola[#cola + 1] = t return t end
C_Timer.After = function(s, fn) programar(s, fn) end
C_Timer.NewTimer = function(s, fn) local t = programar(s, fn) t.Cancel = function(self) self.cancelado = true end return t end
C_Timer.NewTicker = function(s, fn, n)
  local t = { intervalo = tonumber(s) or 1, veces = n }
  t.Cancel = function(self) self.cancelado = true end
  t.IsCancelled = function(self) return self.cancelado end
  return programar(s, fn, t)
end
local function correrCola()
  local lista = cola
  cola = {}
  for _, t in ipairs(lista) do
    if not t.cancelado then
      if t.cuando <= NOW + 1e-6 then
        local ok, e = pcall(t.fn, t)
        if not ok then print("ERROR timer", e) end
        if t.intervalo and not t.cancelado then programar(t.intervalo, t.fn, t) end
      else
        cola[#cola + 1] = t
      end
    end
  end
end

-- El buscador con el reloj de verdad (en el banco, debugprofilestop da 0: sin presupuesto).
NOW = NOW + 60
-- (el banco cargó Alfa_Nav antes de que hubiera descompresor: se vuelve a cargar con él)
AlfaPathData = nil
Alfa_NavEngine = nil
for _, n in ipairs({ "Alfa_Nav", "Alfa_Nav_Kalimdor", "Alfa_Nav_EK" }) do LOADED[n] = false end
PY_LOAD_ADDON("Alfa_Nav")
Nav.Path = nil
local function motor()
  local P = Nav.Path
  if not P then
    -- (lo carga Walk al primer pedido; aquí, ya)
    local A = rawget(_G, "Alfa_NavEngine")
    if not A and ns.Data and ns.Data.Pack then pcall(ns.Data.Pack, "Alfa_Nav") A = rawget(_G, "Alfa_NavEngine") end
    if A then Nav.Path = A P = A end
  end
  return P
end
local P = motor()
local NNS = NS_OF("Alfa_Nav")
if NNS and NNS.Path then NNS.Path.clock = function() return reloj() * 1000 - mockMs end end
print("MIDE motor de Polestar:", P and "sí" or "NO", "Path.budget", NNS and NNS.Path and NNS.Path.budget)
do
  local D = rawget(_G, "AlfaPathData")
  local ks = {}
  for k, v in pairs(type(D) == "table" and D or {}) do ks[#ks + 1] = tostring(k) .. (type(v) == "table" and v.part and ("(part " .. tostring(v.part) .. ")") or "") end
  print("MIDE AlfaPathData:", type(D), table.concat(ks, ","), "HasData(1)", NNS.Path.HasData and NNS.Path.HasData(1), "LOADED Alfa_Nav", LOADED and LOADED["Alfa_Nav"], "Kalimdor", LOADED and LOADED["Alfa_Nav_Kalimdor"])
end

local function caminoBueno(desde, meta)
  -- (de una vez: sin presupuesto)
  local hecho, pts
  local NP = NNS.Path
  local ck = NP.clock
  NP.clock = function() return 0 end
  P.Find(desde.c, { x = desde.wx, y = desde.wy }, { x = meta.wx, y = meta.wy }, function(points, why) hecho, pts = true, points if not points then print('MIDE   sin camino:', why) end end, false)
  for _ = 1, 5000 do if hecho then break end NOW = NOW + 0.016 correrCola() end
  NP.clock = ck
  local out = {}
  for _, p in ipairs(pts or {}) do out[#out + 1] = p.x out[#out + 1] = p.y end
  return out
end

local function correr(o)
  if Nav.ClearTarget then Nav.ClearTarget() end
  yo.c, yo.wx, yo.wy = o.desde.c, o.desde.wx, o.desde.wy
  local bueno, idx = nil, 3
  if o.modo == "camino" or o.modo == "paralelo" then bueno = caminoBueno(o.desde, o.meta) print(format("MIDE [%s] camino bueno: %d puntos", o.nombre, #bueno / 2)) end
  mundos[o.meta.mapa] = o.meta
  Nav.SetTarget(o.meta.mapa, 50, 50, o.nombre)
  local dt = 1 / (o.fps or 60)
  local t0 = NOW
  local acum = 0
  local est, dist, dn, dw, medido = nil, nil, 0, 0, false
  local visto, primero, peor = nil, nil, 0
  local tiempos = { camino = 0, recta = 0 }
  local desviado
  for k = 1, floor((o.seg or 60) / dt) do
    NOW = NOW + dt
    local t = NOW - t0
    local c0 = reloj()
    correrCola()
    acum = acum + dt
    if acum >= 0.1 then
      acum = 0
      local e2, d2, _, n2, w2, m2 = Nav.Sample()
      est, dist, medido = e2, d2, m2
      if n2 and w2 then dn, dw = n2, w2 end
    end
    peor = max(peor, (reloj() - c0) * 1000)
    tiempos[medido and "camino" or "recta"] = tiempos[medido and "camino" or "recta"] + dt
    local foto = format("%s %s", tostring(est), medido and "camino" or "recta")
    if medido and not primero then primero = t end
    local T = Nav.travel
    local leg = T and T.Active and T.Active() and T.CurrentLeg and T.CurrentLeg()
    local lg = leg and format("%s→(%.0f,%.0f)", tostring(leg.kind), leg.to and leg.to.wx or 0, leg.to and leg.to.wy or 0) or "-"
    if lg ~= o.legVisto then o.legVisto = lg print(format("MIDE [%s] t=%5.1f tramo: %s (siguiente %s)", o.nombre, t, lg, tostring(T and T.NextLeg and T.NextLeg() and T.NextLeg().kind))) end
    if foto ~= visto then
      print(format("MIDE [%s] t=%5.1f flecha %s · %s yd · tú en (%.0f, %.0f)", o.nombre, t, foto, tostring(dist and floor(dist)), yo.wx, yo.wy))
      visto = foto
    end
    if o.detalle and k % floor(0.5 / dt) == 0 then
      local ang = atan2(dw, dn)
      local bang
      if bueno and bueno[idx] then bang = atan2(bueno[idx + 1] - yo.wy, bueno[idx] - yo.wx) end
      local err = bang and abs(((ang - bang + pi) % (2 * pi)) - pi) * 180 / pi or nil
      print(format("MIDE [%s] t=%5.1f tú (%.0f, %.0f) · flecha %s %s yd %s · error contra el camino bueno %s°", o.nombre, t,
        yo.wx, yo.wy, tostring(est), tostring(dist and floor(dist)), medido and "camino" or "recta", err and floor(err) or "-"))
    end
    local paso = (o.vel or 7) * dt
    if o.desvio and t >= o.desvio.en and t < o.desvio.en + o.desvio.por then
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
    local atras, de60 = 0, 0
    for _, e in ipairs(o.err) do if e >= 90 then atras = atras + 1 end if e >= 60 then de60 = de60 + 1 end end
    print(format("MIDE [%s] PARALELO a %d yd: error mediano %.0f°, p90 %.0f°; >=60° en %d de %d muestras, >=90° (hacia atrás) en %d",
      o.nombre, o.offset or 30, o.err[floor(#o.err / 2) + 1] or 0, o.err[floor(#o.err * 0.9) + 1] or 0, de60, #o.err, atras))
  end
  print(format("MIDE [%s] RESUMEN %.0f s a %d fps, %.1f yd/s: por camino %.0f s, recta %.0f s; primer camino a los %s s; peor cuadro %.1f ms",
    o.nombre, o.seg or 60, o.fps or 60, o.vel or 7, tiempos.camino, tiempos.recta, primero and format("%.1f", primero) or "NUNCA", peor))
end

local THERAMORE = { c = 1, wx = -3825.4, wy = -4516.6 }
local DIRGE = { c = 1, wx = -7167.6, wy = -3848.15, mapa = 99901 }
local MERCADERES = { c = 0, wx = -8830, wy = 640 }
local ABADIA = { c = 0, wx = -8902, wy = -113, mapa = 99902 }
local function caso(n) return CASO == "todos" or CASO == n end
if caso("sondeo") then
  PASO("sondeo", function()
    for _, par in ipairs({ { THERAMORE, DIRGE, "theramore" }, { MERCADERES, ABADIA, "ventormenta" } }) do
      local t0 = reloj()
      local b = caminoBueno(par[1], par[2])
      local yd = 0
      for k = 1, #b - 3, 2 do yd = yd + sqrt((b[k + 2] - b[k]) ^ 2 + (b[k + 3] - b[k + 1]) ^ 2) end
      print(format("MIDE sondeo %s: %d puntos, %.0f yd, %.0f ms", par[3], #b / 2, yd, (reloj() - t0) * 1000))
    end
    mundos[DIRGE.mapa] = DIRGE
    Nav.SetTarget(DIRGE.mapa, 50, 50, "x")
    local T = Nav.travel
    print("MIDE travel activo:", T and T.Active and T.Active())
    if T and T.legs then for i, l in ipairs(T.legs) do print("MIDE  tramo", i, l.kind, l.label, l.to and l.to.wx, l.to and l.to.wy) end end
  end)
end
if caso("theramore") then PASO("theramore", function() correr({ nombre = "theramore", desde = THERAMORE, meta = DIRGE, fps = 60, vel = 7, seg = 60, modo = "flecha" }) end) end
if caso("theramore30") then PASO("theramore30", function() correr({ nombre = "theramore30", desde = THERAMORE, meta = DIRGE, fps = 30, vel = 7, seg = 60, modo = "flecha" }) end) end
if caso("theramoreMontado") then PASO("theramoreMontado", function() correr({ nombre = "theramoreMontado", desde = THERAMORE, meta = DIRGE, fps = 30, vel = 11.2, seg = 60, modo = "flecha" }) end) end
if caso("ventormenta") then PASO("ventormenta", function() correr({ nombre = "ventormenta", desde = MERCADERES, meta = ABADIA, fps = 60, vel = 7, seg = 40, modo = "flecha" }) end) end
if caso("desvio") then PASO("desvio", function() correr({ nombre = "desvio", desde = MERCADERES, meta = ABADIA, fps = 60, vel = 7, seg = 45, modo = "camino", desvio = { en = 12, por = 8 }, detalle = true }) end) end
if caso("paralelo") then
  for _, off in ipairs({ 15, 30, 40 }) do
    PASO("paralelo" .. off, function() correr({ nombre = "paralelo" .. off, desde = THERAMORE, meta = DIRGE, fps = 60, vel = 7, seg = 50, modo = "paralelo", offset = off }) end)
  end
end
if caso("paraleloBarrens") then
  local ENC = { c = 1, wx = -441.8, wy = -2596.1 }
  local TRIN = { c = 1, wx = -956, wy = -3754, mapa = 99903 }
  for _, off in ipairs({ 0, 15, 30, 40 }) do
    PASO("barrens paralelo " .. off, function() correr({ nombre = "barrens" .. off, desde = ENC, meta = TRIN, fps = 60, vel = 7, seg = 60, modo = "paralelo", offset = off }) end)
  end
end
PRUEBA_FIN()
