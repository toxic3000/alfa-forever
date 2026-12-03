-- Análisis 1.5.8 (envivo): la captura de Toxic del 02/12 (Marjal Revolcafango, Theramore 65.5, 66.6 →
-- Dirge Hojágil en Gadgetzan). La flecha y el rastreador decían «4395 yd al sur · ≈ 10 min a pie» (la recta)
-- y la línea del mapa de Alfa daba una vuelta por media Kalimdor sin llegar a Tanaris.
-- Solo mide (no es prueba de tools/prueba.py). Datos de verdad: Senderos de Kalimdor, la red de viaje.
-- banco: BANCO_FIEL=1
--
--  1. El plan (V.Ruta) con los vuelos que Toxic conoce (los del WTF).
--  2. Senderos de una vez (P.sincrono): ¿hay camino? nodos, ms de verdad, yardas, ¿por el corredor?
--  3. La red de antes (V.Camino de Datos.lua): por dónde va y dónde acaba.
--  4. Lo que dibuja el mapa (V.Trazos) y lo que dice la flecha (V.Muestra) mientras la búsqueda corre.
PRUEBA_AREA("análisis 1.5.8 envivo: Theramore")
PRUEBA_ENTRAR()
local N, B = AlfaNucleo, AlfaBase
local V = N.Viaje
local VP = V._p
local S = VP.S
local Se = VP.Senderos
local Cl = N.Cliente
local format, sqrt, floor, max, min = string.format, math.sqrt, math.floor, math.max, math.min
local reloj = os.clock

UnitFactionGroup = function() return "Alliance", "Alianza" end
UnitLevel = function() return 35 end
UnitRace = function() return "Humano", "Human", 1 end
local yo = { c = 1, wx = -3825.4, wy = -4516.6 } -- (el «from» del viaje guardado en el WTF, Theramore)
rawset(Cl, "PosicionJugador", function() return yo.c, yo.wx, yo.wy end)
rawset(Cl, "MiPosicionMundo", function() return yo.c, yo.wx, yo.wy end)
rawset(Cl, "EnInstancia", function() return false end)
rawset(Cl, "EnVuelo", function() return false end)
rawset(Cl, "Orientacion", function() return 0 end)
UnitPosition = function() return yo.wx, yo.wy, 0, 1 end
GetUnitSpeed = function() return 0, 7, 7, 4.72 end
IsIndoors = function() return false end
NOW = NOW + 60
local META = { c = 1, wx = -7167.6, wy = -3848.15 } -- Dirge Hojágil (el «to» del WTF)
local function recta(a, b) return sqrt((a.wx - b.wx) ^ 2 + (a.wy - b.wy) ^ 2) end
print(format("MIDE recta Theramore → Dirge: %.0f yd", recta(yo, META)))

-- Los vuelos conocidos del WTF (AlfaCharDB.alfaViaje.conocidos)
local d = AlfaCharDB and AlfaCharDB.alfaViaje
if type(d) == "table" then
  d.conocidos = { [2] = true, [4] = true, [5] = true, [6] = true, [7] = true, [8] = true, [12] = true, [14] = true,
    [16] = true, [19] = true, [26] = true, [27] = true, [28] = true, [32] = true, [37] = true, [80] = true }
end
if VP.Olvidar then VP.Olvidar() end

PASO("1. el plan", function()
  local r, m = V.Ruta(yo, META)
  print("MIDE plan:", r and #r or 0, "tramos", tostring(m))
  for i, t in ipairs(r or {}) do
    print(format("MIDE   tramo %d %s %.0f s desde (%.0f, %.0f) hasta (%.0f, %.0f)", i, tostring(t.kind), t.seconds or -1,
      t.desde and t.desde.wx or 0, t.desde and t.desde.wy or 0, t.hasta and t.hasta.wx or 0, t.hasta and t.hasta.wy or 0))
  end
end)

PASO("2. Senderos de una vez", function()
  Se.Olvidar(true)
  VP.sincrono = true
  local m0 = V.SenderosMedidas()
  local n0, c0 = m0.nodos or 0, m0.porCorredor or 0
  local t0 = reloj()
  local pts, info = V.Sendero(1, yo.wx, yo.wy, META.wx, META.wy)
  local ms = (reloj() - t0) * 1000
  local m1 = V.SenderosMedidas()
  print(format("MIDE senderos: %s · %s · nodos %d · corredor %d · %.0f ms de CPU", pts and "CAMINO" or "SIN CAMINO",
    tostring(info), (m1.nodos or 0) - n0, (m1.porCorredor or 0) - c0, ms))
  if pts then
    print(format("MIDE   %d puntos; largo/recta = %.2f", #pts / 2, (info or 0) / recta(yo, META)))
    local paso = max(1, floor(#pts / 2 / 12))
    for k = 1, #pts - 1, 2 * paso do print(format("MIDE   pt (%.0f, %.0f)", pts[k], pts[k + 1])) end
  end
  VP.sincrono = nil
end)

PASO("3. la red de antes", function()
  if VP.PrepararCaminos then for _ = 1, 60 do if VP.PrepararCaminos() then break end RUN_TIMERS(1) end end
  local red = Se.RedVieja
  local pts, yd = red(1, yo.wx, yo.wy, META.wx, META.wy)
  print(format("MIDE red de antes: %s · %s yd · %d puntos", pts and "CAMINO" or "NADA", tostring(yd and floor(yd)), pts and #pts / 2 or 0))
  if pts then
    local paso = max(1, floor(#pts / 2 / 14))
    for k = 1, #pts - 1, 2 * paso do print(format("MIDE   pt (%.0f, %.0f)", pts[k], pts[k + 1])) end
    print(format("MIDE   penúltimo (%.0f, %.0f) → último (%.0f, %.0f): %.0f yd en recta", pts[#pts - 3], pts[#pts - 2], pts[#pts - 1], pts[#pts],
      sqrt((pts[#pts - 3] - pts[#pts - 1]) ^ 2 + (pts[#pts - 2] - pts[#pts]) ^ 2)))
  end
end)

-- 4. En vivo: cuadros de 1/60 s con el reloj fiel (cada pedazo de la búsqueda en su cuadro, el presupuesto
-- de verdad). La flecha muestrea cada 0,1 s (lo que hace su OnUpdate lejos del destino).
PASO("4. en vivo: la flecha y la línea mientras la búsqueda corre", function()
  Se.Olvidar(true)
  if VP.OlvidarDestino then VP.OlvidarDestino() end
  S.legs, S.para, S.camino, S.llego, S.sucio, S.ci, S.caminoEn, S.red = nil, nil, nil, nil, false, 1, nil, nil
  RELOJ_FIEL()
  local motorFiel
  for _, f in ipairs(ALL_FRAMES()) do
    local fn = rawget(f, "_scripts") and f._scripts.OnUpdate
    if fn and (debug.getinfo(fn, "S").source or ""):find("api%.lua") then motorFiel = f end
  end
  local Nr = N.Reloj and N.Reloj.marco
  V.Destino(1446, 52.6, 28.1, "Acepta «Sorpresa de almejate»", { mundo = META })
  local t0 = NOW
  local ultimo, cpu = nil, 0
  local function linea()
    local tz = V.Trazos()
    local tr = tz and tz[1]
    local n = tr and (#tr.puntos - 1) / 2 or 0
    local fin = tr and format("(%.0f, %.0f)", tr.puntos[#tr.puntos - 1], tr.puntos[#tr.puntos]) or "-"
    return n, fin
  end
  for k = 1, 60 * 90 do
    NOW = NOW + 1 / 60
    local c0 = reloj()
    if motorFiel then FIRE(motorFiel, "OnUpdate", 1 / 60) end
    if Nr then FIRE(Nr, "OnUpdate", 1 / 60) end
    cpu = max(cpu, (reloj() - c0) * 1000)
    if k % 6 == 0 then
      local est, dist, _, _, _, medido = V.Muestra()
      local ca = S.camino
      local fuente = ca and ca.fuente or tostring(ca)
      local n, fin = linea()
      local foto = format("%s %s %s yd %s · línea %d pts acaba en %s", tostring(est), fuente, tostring(dist and floor(dist)),
        medido and "(camino)" or "(recta)", n, fin)
      if foto ~= ultimo then
        print(format("MIDE t=%5.1f s %s · búsqueda: %s", NOW - t0, foto, tostring(Se.medidas.ultima and (Se.medidas.ultima.hecha and (Se.medidas.ultima.motivo or "hallada") or "corre"))))
        ultimo = foto
      end
    end
  end
  local m = V.SenderosMedidas()
  print(format("MIDE fin: buscadas %d halladas %d nodos %d ms %.0f cedidas %s esperas %s peor pedazo %.1f ms · peor cuadro %.1f ms",
    m.buscadas or 0, m.halladas or 0, m.nodos or 0, m.ms or 0, tostring(m.cedidas), tostring(m.esperas), m.peorPedazo or 0, cpu))
end)

PRUEBA_FIN()
