-- Prueba de la 1.5.1: navegación y flecha (equipo D).
--
-- Lo que encontró la revisión a fondo de la flecha de la 1.5.0 (cada paso falla con el
-- código de antes; tools/falla_antes.py --ver lo enseña):
--   1. «Siguiente lugar» se deshacía: la guía volvía a poner el primer lugar del área.
--   2. V.Mover (siguiente lugar, seguir a un lobo) no rehacía la ruta ni movía TomTom.
--   3. Las búsquedas de Senderos se pisaban (la flecha caminando y el dibujo de la ruta):
--      un camino largo nunca terminaba; dibujar la ruta empezaba búsquedas y cargaba el
--      paquete de otro continente.
--   4. Con la flecha apagada, un viaje («Llévame») nunca terminaba.
--   5. Barcos: «a bordo» contaba desde que llegabas a esperar al muelle.
--   6. Algo aprendido (P.version) volvía a sonar la llegada estando ahí.
--   7. Ajustes que no hacían nada: nav.travel, nav.navRouting.
--   8. «Vuelve a tu cuerpo» de Lya ponía la flecha ya vivo.
--   9. «Piedra de hogar a X» se quedaba si te ibas caminando.
--  10. En una curva cerrada del camino la flecha se saltaba la vuelta.
PRUEBA_AREA("1.5.1 navegacion")
local f = io.open("tools/banco/serie150_comun.lua", "rb") assert(loadstring(f:read("*a"), "@serie150_comun.lua"))() f:close()
PRUEBA_ENTRAR()
local N = AlfaNucleo
local B = AlfaBase
local V = N.Viaje
local Cl = N.Cliente
local VP = V and V._p
local S = VP and VP.S
local format, sqrt, abs, atan2 = string.format, math.sqrt, math.abs, math.atan2 or math.atan

UnitFactionGroup = function() return "Alliance", "Alianza" end
UnitLevel = function() return 34 end
local yo = { c = 0, wx = -3426.8, wy = -1224.9 } -- Los Humedales
Cl.PosicionJugador = function() return yo.c, yo.wx, yo.wy end
Cl.EnInstancia = function() return false end
Cl.Orientacion = function() return 0 end
-- (pasados los 30 s de la entrada: las búsquedas largas ya van enteras)
NOW = NOW + 40

local function limpio()
  if VP.OlvidarDestino then VP.OlvidarDestino() end
  S.legs, S.para, S.camino, S.llego, S.sucio, S.ci = nil, nil, nil, nil, false, 1
  S.abordo, S.salioEn, S.caminoEn = false, nil, nil
  if VP.Olvidar then VP.Olvidar() end
end
local function angDif(a, b) local x = (a - b) % (2 * math.pi) if x > math.pi then x = x - 2 * math.pi end return abs(x) end

PASO("1. «Siguiente lugar» se queda (la guía no lo regresa al primero)", function()
  limpio()
  local R = NS_OF("Alfa_Rutas")
  local G, GP = R.Guia, R.GuiaP
  REVISA(G and GP and GP.Flecha, "falta el motor de guías")
  if not (G and GP and GP.Flecha) then return end
  local meta = { indice = 1, spots = { { x = 10, y = 60 }, { x = 30, y = 70 } } }
  local antes = G.Destino
  G.Destino = function() return 1437, 10, 60, "Junta las plumas", meta, 1 end
  local ok, err = pcall(function()
    GP.Flecha()
    local t = V.DestinoActual()
    REVISA(t and t.x == 10, "la guía no puso su flecha: " .. tostring(t and t.x))
    REVISA(V.OtroPunto(), "«Siguiente lugar» no hizo nada")
    REVISA(V.DestinoActual() and V.DestinoActual().x == 30, "«Siguiente lugar» no movió la flecha")
    -- (medio segundo después: WAYPOINT_CHANGED y la guía vuelve a mirar)
    TIEMPO(1)
    GP.Flecha()
    local d = V.DestinoActual()
    REVISA(d and d.x == 30 and d.y == 70, format("la flecha regresó al primer lugar del área (%s, %s)", tostring(d and d.x), tostring(d and d.y)))
  end)
  G.Destino = antes
  if not ok then error(err, 0) end
  if GP.SinGuia then GP.SinGuia() end
end)

PASO("2. V.Mover rehace la ruta y mueve TomTom", function()
  limpio()
  local puestos = {}
  TomTom = { AddWaypoint = function(_, m, x, y) puestos[#puestos + 1] = { m, x, y } return #puestos end, RemoveWaypoint = function() end }
  local t = V.Destino(1437, 12, 58, "Un lobo", { mundo = { c = 0, wx = -3426.8 + 250, wy = -1224.9 } })
  V.Muestra()
  local legs = S.legs
  REVISA(legs and legs[#legs], "no planeó la ruta al primer lugar")
  local n0 = #puestos
  REVISA(n0 >= 1, "TomTom no recibió el destino")
  REVISA(V.Mover(t, 1437, 30, 40), "V.Mover no movió el destino")
  V.Muestra()
  local c, wx, wy = V.MundoDestino()
  local fin = S.legs and S.legs[#S.legs] and S.legs[#S.legs].to
  local d = fin and c and sqrt((fin.wx - wx) ^ 2 + (fin.wy - wy) ^ 2) or math.huge
  REVISA(d < 5, format("la ruta sigue yendo al lugar de antes (su final a %.0f yd del destino nuevo)", d))
  REVISA(#puestos > n0, "TomTom se quedó con el punto de antes")
  TomTom = nil
end)

PASO("3. Las búsquedas no se pisan: un camino largo termina aunque camines y se dibuje la ruta", function()
  limpio()
  yo.c, yo.wx, yo.wy = 1, 46, -4606 -- Los Baldíos, ~3300 yd por tierra
  if VP.PrepararCaminos then for _ = 1, 30 do if VP.PrepararCaminos() then break end RUN_TIMERS(1) end end
  local META = { c = 1, wx = -2380, wy = -2383 }
  V.Destino(1413, 50, 50, "Muy lejos", { mundo = META })
  local med = V.SenderosMedidas()
  local hallado = false
  local porTrazos = 0
  local b00 = med.buscadas
  for _ = 1, 200 do
    -- caminas hacia la meta (en el banco cada vuelta es un cuadro de búsqueda: una yarda
    -- por vuelta es más rápido que en el juego) y el mapa dibuja la ruta
    local dx, dy = META.wx - yo.wx, META.wy - yo.wy
    local l = sqrt(dx * dx + dy * dy)
    yo.wx, yo.wy = yo.wx + dx / l, yo.wy + dy / l
    V.Muestra()
    local b0 = med.buscadas
    V.Trazos() V.Trazos()
    porTrazos = porTrazos + (med.buscadas - b0)
    RUN_TIMERS(1)
    if V.FuenteCamino() == "senderos" and S.camino and S.camino.pts and S.camino.fuente == "senderos" then hallado = true break end
    TIEMPO_CORTO(0.3)
  end
  local u = med.ultima
  REVISA(hallado, format("el camino largo nunca terminó: la flecha sigue apuntando derecho (%s; %d búsquedas, la última: %s)",
    tostring(V.FuenteCamino()), med.buscadas - b00, tostring(u and (u.motivo or (u.hecha and "hecha") or "corriendo"))))
  REVISA(porTrazos == 0, porTrazos .. " búsquedas las empezó el dibujo de la ruta (V.Trazos)")
end)

PASO("4. Con la flecha apagada, el viaje termina al llegar", function()
  limpio()
  yo.c, yo.wx, yo.wy = 0, -3426.8, -1224.9
  B.PonerAjuste("nav.arrow", false)
  local t = V.Destino(1437, 21, 46, "El herrero", { mundo = { c = 0, wx = -3426.8 + 40, wy = -1224.9 } })
  V.Empezar(t, "El herrero")
  TIEMPO(2)
  REVISA(V.ViajeActual() ~= nil, "el viaje terminó antes de llegar")
  yo.wx = -3426.8 + 39
  TIEMPO(4)
  REVISA(V.ViajeActual() == nil, "con la flecha apagada el viaje no terminó al llegar")
  B.PonerAjuste("nav.arrow", true)
end)

PASO("5. Barco: esperando en el muelle no va «a bordo»; ya en camino, sí", function()
  limpio()
  yo.c, yo.wx, yo.wy = 0, -3426.8, -1224.9
  local t = V.Destino(1413, 50, 50, "Kalimdor", { mundo = { c = 1, wx = -2380, wy = -2383 } })
  S.legs = {
    { kind = "boat", from = { c = 0, wx = yo.wx + 10, wy = yo.wy }, to = { c = 1, wx = -3900, wy = -4600 }, seconds = 200, viaje = 150, espera = 50,
      rest = 100, transport = { id = 1 }, side = "a", label = "Toma el barco" },
    { kind = "walk", from = { c = 1, wx = -3900, wy = -4600 }, to = { c = 1, wx = -2380, wy = -2383 }, seconds = 100, rest = 0 },
  }
  S.ci, S.para, S.pver, S.sucio, S.planEn, S.desde = 1, t, VP.version, false, VP.Ahora(), VP.Ahora()
  V.Muestra()
  local X = V.Horarios()
  REVISA(S.abordo, "en el muelle no se dio por subido al barco")
  REVISA(X.Riding(X.Now()) == nil, "esperando en el muelle ya cuenta el viaje («¡Tierra a la vista!» en el muelle de salida)")
  NOW = NOW + 30
  V.Muestra()
  REVISA(X.Riding(X.Now()) == nil, "medio minuto en el muelle y ya «llegas en»")
  yo.wx = yo.wx + 300 -- el barco salió
  V.Muestra()
  NOW = NOW + 10
  local r = X.Riding(X.Now())
  REVISA(r and r.arriveIn and r.arriveIn > 130 and r.arriveIn <= 140, "ya en camino, lo que falta del viaje no cuenta desde que salió: " .. tostring(r and r.arriveIn))
  yo.wx = -3426.8
end)

PASO("6. Algo aprendido no vuelve a sonar la llegada", function()
  limpio()
  local llegadas = 0
  B.Escuchar("NAV_ARRIVED", function() llegadas = llegadas + 1 end)
  V.Destino(1437, 21, 46, "Aquí mero", { mundo = { c = 0, wx = yo.wx + 3, wy = yo.wy } })
  V.Muestra() V.Muestra()
  REVISA(llegadas == 1, "la llegada no sonó una vez: " .. llegadas)
  VP.version = VP.version + 1 -- (un horario que llega de la hermandad)
  V.Muestra() V.Muestra()
  REVISA(llegadas == 1, "lo aprendido volvió a sonar la llegada estando ahí: " .. llegadas)
end)

PASO("7. Planear el viaje y Caminar por caminos de verdad, apagados", function()
  limpio()
  yo.c, yo.wx, yo.wy = 0, -3426.8, -1224.9
  V.Destino(1413, 50, 50, "Kalimdor", { mundo = { c = 1, wx = -2380, wy = -2383 } })
  local con = V.Ruta()
  local hayOtro = false
  for _, l in ipairs(con or {}) do if l.kind ~= "walk" then hayOtro = true end end
  REVISA(hayOtro, "sin el ajuste, la ruta a Kalimdor no toma barco ni vuelo")
  B.PonerAjuste("nav.travel", false)
  VP.Olvidar()
  local sin = V.Ruta()
  local otro = false
  for _, l in ipairs(sin or {}) do if l.kind ~= "walk" then otro = true end end
  REVISA(not otro, "«Planear el viaje» apagado y la ruta sigue tomando barcos o vuelos")
  B.PonerAjuste("nav.travel", true)
  -- Caminar por caminos de verdad, apagado: derecho, sin buscar caminos
  limpio()
  B.PonerAjuste("nav.navRouting", false)
  local META = { c = 0, wx = -3823, wy = -828 }
  V.Destino(1437, 10, 60, "Menethil", { mundo = META })
  local antes = V.SenderosMedidas().buscadas
  local _, _, ang
  for _ = 1, 6 do _, _, ang = V.Muestra() RUN_TIMERS(1) end
  REVISA(V.SenderosMedidas().buscadas == antes, "con «Caminar por caminos de verdad» apagado la flecha sigue buscando caminos")
  local directo = atan2(META.wy - yo.wy, META.wx - yo.wx)
  REVISA(ang and angDif(ang, directo) < 0.05, "con «Caminar por caminos de verdad» apagado la flecha no apunta derecho")
  B.PonerAjuste("nav.navRouting", true)
end)

PASO("8. «Vuelve a tu cuerpo» ya vivo no pone la flecha", function()
  limpio()
  local Ly = NS_OF("Alfa_Lya")
  local Mu, Ce = Ly.Muerte, Ly.Cerebro
  REVISA(Mu and Ce, "falta Lya")
  if not (Mu and Ce) then return end
  local decir, consejo, fantasma = Ce.Decir, Mu.Consejo, UnitIsGhost
  local dicho
  Ce.Decir = function(o) dicho = o return true end
  Mu.Consejo = function() return { motor = false, choice = "healer", cuerpoYd = 300, cuerpoSeg = 40, sickness = 600, mapa = 1437, x = 30, y = 40 } end
  UnitIsGhost = function() return true end
  local ok, err = pcall(function()
    Mu.Aconsejar()
    local accion = dicho and dicho.acciones and dicho.acciones[1]
    REVISA(accion, "Lya no ofreció «Vuelve a tu cuerpo»")
    UnitIsGhost = function() return false end -- (te revivieron)
    if accion then accion.fn() end
    REVISA(not V.Retenido(), "ya vivo, «Vuelve a tu cuerpo» puso la flecha a tu cuerpo")
  end)
  Ce.Decir, Mu.Consejo, UnitIsGhost = decir, consejo, fantasma
  if V.DejarDeSostener then V.DejarDeSostener() end
  if not ok then error(err, 0) end
end)

PASO("9. «Piedra de hogar a X» no se queda si te vas caminando", function()
  limpio()
  yo.c, yo.wx, yo.wy = 0, -3426.8, -1224.9
  local t = V.Destino(1437, 30, 30, "Lejos", { mundo = { c = 0, wx = yo.wx + 900, wy = yo.wy } })
  S.legs = {
    { kind = "hearth", from = { c = 0, wx = yo.wx, wy = yo.wy }, to = { c = 0, wx = yo.wx + 2000, wy = yo.wy + 2000 }, seconds = 15, rest = 100, label = "Piedra de hogar a Villadorada" },
    { kind = "walk", from = { c = 0, wx = yo.wx + 2000, wy = yo.wy + 2000 }, to = { c = 0, wx = yo.wx + 900, wy = yo.wy }, seconds = 100, rest = 0 },
  }
  S.ci, S.para, S.pver, S.sucio, S.planEn, S.desde = 1, t, VP.version, false, VP.Ahora(), VP.Ahora()
  yo.wx = yo.wx + 120
  V.Muestra() V.Muestra()
  local leg = S.legs and S.legs[S.ci]
  REVISA(not (leg and leg.kind == "hearth"), "te fuiste caminando y la flecha sigue diciendo «Piedra de hogar»")
  yo.wx = -3426.8
end)

PASO("10. En una curva cerrada la flecha no se salta la vuelta", function()
  limpio()
  yo.c, yo.wx, yo.wy = 0, -3426.8, -1224.9
  local x0, y0 = yo.wx, yo.wy + 1
  local D = { c = 0, wx = x0 - 100, wy = y0 + 10 }
  local t = V.Destino(1437, 20, 46, "Tras la curva", { mundo = D })
  local pts = { yo.wx, yo.wy, x0 + 15, y0, x0 + 15, y0 + 10, x0, y0 + 10, D.wx, D.wy }
  local resto = {}
  resto[#pts - 1] = 0
  for k = #pts - 3, 1, -2 do resto[k] = resto[k + 2] + sqrt((pts[k + 2] - pts[k]) ^ 2 + (pts[k + 3] - pts[k + 1]) ^ 2) end
  S.legs = { { kind = "walk", from = { c = 0, wx = yo.wx, wy = yo.wy }, to = { c = 0, wx = D.wx, wy = D.wy }, seconds = 30, rest = 0 } }
  S.ci, S.para, S.pver, S.sucio, S.planEn, S.desde = 1, t, VP.version, false, VP.Ahora(), VP.Ahora()
  S.camino = { pts = pts, i = 3, resto = resto, fuente = "senderos" }
  S.caminoEn = VP.Ahora()
  local _, _, ang = V.Muestra()
  local haciaCurva = atan2(pts[4] - yo.wy, pts[3] - yo.wx)
  REVISA(ang and angDif(ang, haciaCurva) < 0.3, format("la flecha se saltó la curva: apunta a %.2f y la curva está a %.2f", ang or -9, haciaCurva))
end)

-- (revisión independiente del arreglo 3 y del 5)
local function senderoHasta(c, x1, y1, x2, y2)
  local pts, info
  for _ = 1, 400 do
    pts, info = V.Sendero(c, x1, y1, x2, y2)
    if pts or info ~= "buscando" then break end
    RUN_TIMERS(1)
  end
  return pts, info
end

PASO("11. Un camino hallado no se reusa desde otro piso ni pasado un rato", function()
  limpio()
  local med = V.SenderosMedidas()
  local adentro = false
  local antesIndoors = IsIndoors
  IsIndoors = function() return adentro end
  local ok, err = pcall(function()
    local pts = senderoHasta(0, -9464, 24, -8913, -133) -- Villadorada → Abadía de Villanorte
    local _, inf = V.Sendero(0, -9464, 24, -8913, -133)
    REVISA(pts, "sin camino de Villadorada a la Abadía: " .. tostring(inf))
    -- desde 20 yd, bajo techo (otro piso: una cueva, un sótano): se busca otra vez
    local b0 = med.buscadas
    adentro = true
    senderoHasta(0, -9464 + 20, 24, -8913, -133)
    REVISA(med.buscadas > b0, "desde bajo techo reusó el camino hallado afuera (otro piso)")
    -- 1.5.8 (integración): antes «afuera otra vez, pero pasados 3 min: se busca otra vez». El caché de 120 s
    -- de la 1.5.1 daba el camino de OTRA salida cercana (66 yd) y por eso caducaba. Con el buscador nuevo un
    -- camino es de su destino y solo se reusa desde el propio camino (a ≤ 25 yd: rehacerlo daría el mismo,
    -- docs/notas-1.5.8/buscador.md §1), así que «pasado un rato» ya no vuelve viejo nada. Lo que se sigue
    -- cuidando es lo de fondo: desde otra salida (fuera de su camino), pasados 3 min, se busca otra vez.
    adentro = false
    senderoHasta(0, -9464 + 10, 24, -8913, -133)
    local b1 = med.buscadas
    NOW = NOW + 180
    local ox, oy = -9464 + 10, 24 - 60 -- (60 yd al este de la salida: fuera del camino hallado)
    local fuera = math.huge
    for k = 1, #(pts or {}) - 3, 2 do
      local ax, ay, bx, by = pts[k], pts[k + 1], pts[k + 2], pts[k + 3]
      local vx, vy = bx - ax, by - ay
      local l2 = vx * vx + vy * vy
      local t = l2 > 0 and math.max(0, math.min(1, ((ox - ax) * vx + (oy - ay) * vy) / l2)) or 0
      fuera = math.min(fuera, math.sqrt((ax + vx * t - ox) ^ 2 + (ay + vy * t - oy) ^ 2))
    end
    REVISA(fuera > 30, string.format("la otra salida de la prueba quedó a %.0f yd del camino hallado (debe quedar fuera)", fuera))
    senderoHasta(0, ox, oy, -8913, -133)
    REVISA(med.buscadas > b1, "desde otra salida, fuera del camino hallado hace 3 min, se reusó sin volver a buscar")
  end)
  IsIndoors = antesIndoors
  if not ok then error(err, 0) end
end)

PASO("12. Lo que no tuvo camino desde adentro no bloquea al salir", function()
  limpio()
  local med = V.SenderosMedidas()
  local adentro = true
  local antesIndoors = IsIndoors
  IsIndoors = function() return adentro end
  local ok, err = pcall(function()
    -- (una llegada en alta mar: no hay camino)
    local pts, info = senderoHasta(0, -9464, 24, -9464, 4000)
    REVISA(not pts, "hay camino a alta mar: " .. tostring(info))
    adentro = false
    local b0 = med.buscadas
    senderoHasta(0, -9464 + 30, 24, -9464, 4000)
    REVISA(med.buscadas > b0, "lo que no tuvo camino desde adentro sigue bloqueado al salir (" .. tostring(info) .. ")")
  end)
  IsIndoors = antesIndoors
  if not ok then error(err, 0) end
end)

PASO("13. Barco: ir a un vendedor junto al muelle no es zarpar", function()
  limpio()
  yo.c, yo.wx, yo.wy = 0, -3426.8, -1224.9
  local muelle = { c = 0, wx = yo.wx + 10, wy = yo.wy }
  local t = V.Destino(1413, 50, 50, "Kalimdor", { mundo = { c = 1, wx = -2380, wy = -2383 } })
  S.legs = {
    { kind = "boat", from = muelle, to = { c = 1, wx = -3900, wy = -4600 }, seconds = 200, viaje = 150, espera = 50,
      rest = 100, transport = { id = 1 }, side = "a", label = "Toma el barco" },
    { kind = "walk", from = { c = 1, wx = -3900, wy = -4600 }, to = { c = 1, wx = -2380, wy = -2383 }, seconds = 100, rest = 0 },
  }
  S.ci, S.para, S.pver, S.sucio, S.planEn, S.desde = 1, t, VP.version, false, VP.Ahora(), VP.Ahora()
  local X = V.Horarios()
  V.Muestra()
  REVISA(S.abordo, "en el muelle no se dio por subido al barco")
  yo.wx = muelle.wx + 70 -- (un vendedor a 70 yd)
  V.Muestra()
  REVISA(X.Riding(X.Now()) == nil, "ir a un vendedor a 70 yd del muelle cuenta como zarpar")
  yo.wx = muelle.wx + 5
  V.Muestra()
  REVISA(X.Riding(X.Now()) == nil and not S.salioEn, "de vuelta en el muelle sigue contando el viaje")
  yo.wx = -3426.8
end)

-- (al final: olvida los paquetes de Senderos y el banco no los vuelve a cargar)
PASO("3b. Dibujar la ruta no carga el paquete de otro continente", function()
  limpio()
  yo.c, yo.wx, yo.wy = 0, -3426.8, -1224.9
  local Se = VP.Senderos
  Se.Olvidar()
  local t = V.Destino(1413, 50, 50, "En Kalimdor", { mundo = { c = 1, wx = -2380, wy = -2383 } })
  S.legs = {
    { kind = "walk", from = { c = 0, wx = yo.wx, wy = yo.wy }, to = { c = 0, wx = -3700, wy = -800 }, seconds = 60, rest = 300 },
    { kind = "boat", from = { c = 0, wx = -3700, wy = -800 }, to = { c = 1, wx = -3900, wy = -4600 }, seconds = 200, rest = 100, transport = { id = 1 } },
    { kind = "walk", from = { c = 1, wx = -3900, wy = -4600 }, to = { c = 1, wx = -2380, wy = -2383 }, seconds = 100, rest = 0 },
  }
  S.ci, S.para, S.pver, S.sucio, S.camino = 1, t, VP.version, false, nil
  local antes = V.SenderosMedidas().buscadas
  V.Trazos()
  REVISA(not V.SenderosListos(1), "dibujar la ruta cargó el paquete de Kalimdor estando en los Reinos del Este")
  REVISA(V.SenderosMedidas().buscadas == antes, "dibujar la ruta empezó una búsqueda")
  Se.Olvidar()
end)

limpio()
-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
