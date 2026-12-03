-- banco: BANCO_FIEL=1
-- Prueba de la 1.5.8: el plan del viaje (equipo 4, planificador). Con los datos de verdad
-- (Alfa_Viajes del juego instalado y el mapa a pie medido) y un humano guerrero 35 de la Alianza
-- (el personaje de Toxic) salvo donde se dice.
--
-- Lo que vio Toxic (02/12/2026) y los análisis de la 1.5.8 (docs/notas-1.5.8/analisis-*.md):
--   1. Forever tiene 7 maestros de vuelo y 22 vuelos que Alfa no tenía: donde el juego vuela, Alfa
--      caminaba (Villa del Lago al puerto del este, Vista Eterna al monte Hyjal). Ventormenta estaba a 13,6 yd.
--   2. Alfa nunca anotó un vuelo: al aterrizar (PLAYER_CONTROL_GAINED) el juego aún dice «en el grifo»
--      y Aprende.lua se iba sin volver a mirar; quedaba enVuelo sin cerrar (su WTF). El cronómetro de
--      Comodidades sí los medía, aparte: dos cuentas que no se hablaban.
--   3. «Pueblo enemigo: Gadgetzan» (un pueblo neutral, con maestro de vuelo de cada facción).
--   4. El plan contaba toda caminata como la recta x1,25 («10 min a pie» de Theramore a Gadgetzan) y,
--      con la caminata medida larga, armaba «camina al maestro de vuelo» + «camina» (a 170° del camino).
-- Con HEAD (la 1.5.7) fallan los pasos 1 a 6.
PRUEBA_AREA("1.5.8 planificador")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local N = AlfaNucleo
local V = N.Viaje
local VP = V and V._p
local Cl = N.Cliente
local format, abs, sqrt, floor = string.format, math.abs, math.sqrt, math.floor

REVISA(V and VP and V.Cargar and V.Cargar(), "no cargó Alfa_Viajes: " .. tostring(V and V.Motivo and V.Motivo()))
if not (V and VP and V.Listo and V.Listo()) then PRUEBA_FIN() return end
local red = VP.Red()
if VP.Anclas then VP.Anclas(true) end -- (las caminatas medidas, de una vez: en el juego van en pedazos)

local function p(c, x, y) return { c = c, wx = x, wy = y } end
local yo = p(1, 0, 0)
rawset(Cl, "PosicionJugador", function() return yo.c, yo.wx, yo.wy end)
rawset(Cl, "MiPosicionMundo", function() return yo.c, yo.wx, yo.wy end)
rawset(Cl, "EnInstancia", function() return false end)
local enTaxi = false
rawset(Cl, "EnVuelo", function() return enTaxi end)
UnitOnTaxi = function() return enTaxi end

local function conocidos(lista)
  local k = {}
  for _, id in ipairs(lista) do k[id] = true end
  AlfaCharDB.alfaViaje.conocidos = k
  if VP.Olvidar then VP.Olvidar() end
end
local function describir(r)
  local l = {}
  for _, t in ipairs(r or {}) do
    l[#l + 1] = format("%s %ds%s", tostring(t.tipo), t.segundos or -1, t.tipo == "pie" and format(" %dyd(%s)", t.yardas or -1, tostring(t.medida)) or "")
  end
  return table.concat(l, " | ")
end
local function dosAPie(r)
  for i = 2, #(r or {}) do
    if r[i].tipo == "pie" and r[i - 1].tipo == "pie" then return true end
  end
  return false
end
local function tiene(r, tipo)
  for _, t in ipairs(r or {}) do if t.tipo == tipo then return t end end
  return nil
end

---------------------------------------------------------------------------
PASO("1. Los maestros de vuelo y los vuelos de Forever están (del juego instalado)", function()
  for _, id in ipairs({ 559, 3203, 3205, 3242, 3274, 3275, 3276 }) do
    REVISA(red.nodos[id] ~= nil, "falta el maestro de vuelo de Forever " .. id)
  end
  REVISA(red.vuelos[5] and red.vuelos[5][3276], "falta el vuelo Villa del Lago (5) > puerto del este (3276)")
  REVISA(red.vuelos[52] and red.vuelos[52][3242], "falta el vuelo Vista Eterna (52) > monte Hyjal (3242)")
  REVISA(red.vuelos[3203] and red.vuelos[3203][21], "falta el vuelo 3203 > Kargath (21)")
  local v = red.nodos[2]
  REVISA(v and abs(v.wx - -8832.8) < 1 and abs(v.wy - 478.6) < 1,
    "Ventormenta (2) no está donde lo pone el juego: " .. tostring(v and format("%.1f, %.1f", v.wx, v.wy)))
  -- Quien conoce los vuelos de Forever vuela (antes caminaba 468 y 548 s).
  conocidos({ 5, 3276, 52, 3242 })
  local r = V.Ruta(p(0, -9429.1, -2231.4), p(0, -9104.1, -4830.5), { faccion = 1, conocidos = { [5] = true, [3276] = true } })
  print("PRUEBA: Villa del Lago > 3276: " .. describir(r))
  REVISA(tiene(r, "vuelo"), "de Villa del Lago al puerto del este (3276, conocido) no vuela: " .. describir(r))
  r = V.Ruta(p(1, 6799.2, -4742.4), p(1, 4393.5, -2836.4), { faccion = 1, conocidos = { [52] = true, [3242] = true } })
  print("PRUEBA: Vista Eterna > 3242: " .. describir(r))
  REVISA(tiene(r, "vuelo"), "de Vista Eterna al monte Hyjal (3242, conocido) no vuela: " .. describir(r))
end)

---------------------------------------------------------------------------
-- Un vuelo de Punta de Nijel (37) a Theramore (32), como el de Toxic el 02/12 (307 s).
local NIJEL, THERAMORE = red.nodos[37], red.nodos[32]
local reloj = 1796266171
local servidor = VP.Servidor
-- (el reloj del servidor avanza con el del banco: RUN_TIMERS(1) es 1 s)
local function volar(aunEnTaxi, conReloj)
  AlfaDB.alfaViaje.vuelos = {}
  AlfaCharDB.alfaViaje.enVuelo = nil
  yo.c, yo.wx, yo.wy = NIJEL.c, NIJEL.wx, NIJEL.wy
  local base = NOW
  VP.Servidor = function() return reloj + floor(NOW - base) end
  GetTaxiMapID = function() return 1414 end
  C_TaxiMap = C_TaxiMap or {}
  C_TaxiMap.GetAllTaxiNodes = function()
    return {
      { nodeID = 37, slotIndex = 1, state = 0, name = "Nijel", position = { x = 0.5, y = 0.5 } },
      { nodeID = 32, slotIndex = 2, state = 1, name = "Theramore", position = { x = 0.6, y = 0.7 } },
    }
  end
  GetNumRoutes = function() return 0 end
  local VR = NS_OF("Alfa_Comodidades").VueloReloj
  FIRE_EVENT("TAXIMAP_OPENED")
  VP.AlTomar(2)
  if conReloj and VR and VR.AlTomar then VR.AlTomar(2) end
  NOW = NOW + 1
  enTaxi = true
  FIRE_EVENT("PLAYER_CONTROL_LOST")
  if conReloj and VR and VR.Latir then VR.Latir() end
  NOW = NOW + 307
  yo.c, yo.wx, yo.wy = THERAMORE.c, THERAMORE.wx, THERAMORE.wy
  enTaxi = aunEnTaxi
  FIRE_EVENT("PLAYER_CONTROL_GAINED")
  -- el juego deja de decir «en el grifo» un poco después (2 s)
  RUN_TIMERS(2)
  enTaxi = false
  if conReloj and VR and VR.Latir then VR.Latir() end
  RUN_TIMERS(4)
  VP.Servidor = servidor
  return AlfaDB.alfaViaje.vuelos["37:32"], AlfaCharDB.alfaViaje.enVuelo
end

PASO("2. Al aterrizar con el juego aún diciendo «en el grifo», el vuelo se anota y enVuelo se cierra", function()
  local v, abierto = volar(true, false)
  print("PRUEBA: vuelo 37>32 anotado: " .. tostring(v and v.s) .. " · enVuelo: " .. tostring(abierto))
  REVISA(v and abs(v.s - 307) <= 3, "el vuelo de Punta de Nijel a Theramore no quedó anotado (la 1.5.7 nunca anotó uno)")
  REVISA(abierto == nil, "enVuelo quedó sin cerrar (como en el WTF de Toxic)")
  local s = VP.Sonda and VP.Sonda()
  REVISA(s and (tonumber(s.aterrizajes) or 0) >= 1 and (tonumber(s.alEvento) or 0) >= 1,
    "la sonda del aterrizaje (/alfa viaje) no contó que el juego aún decía «en el grifo»")
end)

PASO("3. Una sola cuenta de vuelos: el cronómetro y la red anotan el mismo vuelo una vez", function()
  local VR = NS_OF("Alfa_Comodidades").VueloReloj
  REVISA(VR and VR.Duracion, "no está el cronómetro de vuelo (VueloReloj)")
  local antes = N.Ajuste and N.Ajuste("maps.flightTimer")
  local v = volar(false, true)
  print("PRUEBA: vuelo 37>32 con el cronómetro: " .. tostring(v and v.s) .. " (" .. tostring(v and v.n) .. " vez)")
  REVISA(v and v.n == 1, "el mismo vuelo se contó " .. tostring(v and v.n) .. " veces (debe ser 1)")
  local s = V.TiempoVuelo and V.TiempoVuelo(37, 32)
  local d, fuente
  if VR and VR.Duracion then d, fuente = VR.Duracion(37, 32) end
  REVISA(s and d and abs(s - d) <= 1 and fuente == "medido",
    format("el cronómetro (%s, %s) y la red (%s) no dicen lo mismo del vuelo", tostring(d), tostring(fuente), tostring(s)))
  -- Lo que el cronómetro midió antes (por personaje) pasa a la red una vez.
  AlfaDB.alfaViaje.vuelos = {}
  local dv = VR.Datos()
  dv.tiempos["12>4"], dv.tiempos["Lejos>Cerca"], dv.enLaRed = 140, 90, nil
  local n = VR.PasarALaRed and VR.PasarALaRed() or 0
  REVISA(n >= 1 and AlfaDB.alfaViaje.vuelos["12:4"] and AlfaDB.alfaViaje.vuelos["12:4"].s == 140,
    "lo medido por el cronómetro (12>4) no pasó a la red de viaje")
  REVISA(VR.PasarALaRed() == 0, "lo del cronómetro pasó dos veces")
  if antes ~= nil and N.PonerAjuste then N.PonerAjuste("maps.flightTimer", antes) end
end)

PASO("4. Al entrar, un vuelo viejo que ya no está en el aire se cierra", function()
  REVISA(VP.CerrarVueloViejo, "falta el cierre del vuelo viejo al entrar")
  if not VP.CerrarVueloViejo then return end
  AlfaCharDB.alfaViaje.enVuelo = { a = 37, b = 32, pedido = 1796266171, t0 = 1796266172 }
  enTaxi = false
  VP.CerrarVueloViejo()
  REVISA(AlfaCharDB.alfaViaje.enVuelo == nil, "el enVuelo del WTF de Toxic sigue abierto al entrar")
  -- (un /reload en el aire lo conserva)
  AlfaCharDB.alfaViaje.enVuelo = { a = 37, b = 32, pedido = VP.Servidor() - 20, t0 = VP.Servidor() - 19 }
  enTaxi = true
  VP.CerrarVueloViejo()
  REVISA(AlfaCharDB.alfaViaje.enVuelo ~= nil, "un /reload volando perdió el vuelo en curso")
  enTaxi = false
  AlfaCharDB.alfaViaje.enVuelo = nil
end)

---------------------------------------------------------------------------
PASO("5. Gadgetzan es neutral: ni «Pueblo enemigo» ni rodeo de los Senderos", function()
  local S = VP.S
  REVISA(S and S.PuebloEnemigo, "falta S.PuebloEnemigo")
  if not (S and S.PuebloEnemigo) then return end
  local THERA, DIRGE = p(1, -3825.4, -4516.6), p(1, -7168.27, -3850.27)
  local aviso = S.PuebloEnemigo({ from = THERA, to = DIRGE })
  print("PRUEBA: Theramore > Dirge (Alianza): " .. tostring(aviso))
  REVISA(aviso == nil, "una caminata a Gadgetzan avisa «" .. tostring(aviso) .. "» (Gadgetzan es neutral)")
  REVISA(red.nodos[40] and red.nodos[40].neutral, "el maestro de vuelo de la Horda de Gadgetzan (40) no es de un pueblo neutral")
  REVISA(red.nodos[40] and red.nodos[40].neutralDatos and red.nodos[39].neutralDatos,
    "Gadgetzan no viene marcado neutral en los datos (Alfa_Viajes/Nodos.lua, «N» de tools/viajes.py)")
  REVISA(red.nodos[13] and not red.nodos[13].neutral and red.nodos[14] and not red.nodos[14].neutral,
    "Molino Tarren y Costasur (a 790 yd) salieron neutrales: son de bandos enemigos")
  for _, id in ipairs({ 18, 19, 52, 53, 67, 68, 72, 73, 74, 75, 3274, 3275 }) do
    REVISA(red.nodos[id] and red.nodos[id].neutral, "el maestro de vuelo " .. id .. " no es de un pueblo neutral")
  end
  -- (los pueblos de verdad enemigos siguen avisando)
  local cruce = S.PuebloEnemigo({ from = p(1, -400, -2400), to = p(1, -500, -2800) })
  REVISA(cruce ~= nil, "pasar por la Encrucijada con la Alianza ya no avisa (es un pueblo de la Horda)")
  local Se = rawget(V, "_se") or (VP.Se)
  local en = V.Senderos and V.Senderos().EnemigosPara or (rawget(_G, "AlfaSenderos") and AlfaSenderos.EnemigosPara)
  if type(en) == "function" then
    local set = en({ mapa = 1, x1 = THERA.wx, y1 = THERA.wy, x2 = -6000, y2 = -3500 })
    local n = 0
    for _ in pairs(set or {}) do n = n + 1 end
    print("PRUEBA: bloques de pueblos enemigos de Theramore a Tanaris: " .. n)
  end
end)

---------------------------------------------------------------------------
-- Las caminatas de verdad.
local THERA_VUELO, DIRGE = p(1, -3825.4, -4516.6), p(1, -7168.27, -3850.27)
PASO("6. El plan cuenta lo que de verdad se camina (Theramore > Dirge Hojágil)", function()
  conocidos({ 2, 4, 5, 6, 7, 8, 12, 14, 16, 19, 26, 27, 28, 32, 37, 80 })
  if VP.OlvidarCaminatas then VP.OlvidarCaminatas() end
  yo.c, yo.wx, yo.wy = THERA_VUELO.c, THERA_VUELO.wx, THERA_VUELO.wy
  local r = V.Ruta(THERA_VUELO, DIRGE, { faccion = 1 })
  local rec = RECTA(THERA_VUELO, DIRGE)
  print(format("PRUEBA: Theramore > Dirge: %s (recta %d yd)", describir(r), rec))
  local pie = r and r[#r]
  REVISA(r and #r == 1 and pie.tipo == "pie", "de Theramore a Dirge (sin el vuelo de Gadgetzan) no es una caminata: " .. describir(r))
  REVISA(pie and pie.yardas and pie.yardas >= rec * 1.35,
    format("la caminata cuenta %s yd: la recta x1,25 (%d); el mapa a pie mide ~1,5 veces la recta", tostring(pie and pie.yardas), floor(rec * 1.25)))
  REVISA(pie and pie.medida and pie.medida ~= "recta", "la caminata de Theramore a Dirge no salió de lo medido: " .. tostring(pie and pie.medida))
  local y, m
  if V.Caminata then y, m = V.Caminata(THERA_VUELO, DIRGE) end
  REVISA(y and pie and abs(y - pie.yardas) <= 2, format("V.Caminata (%s, %s) no dice lo que el plan", tostring(y), tostring(m)))
  -- Con el vuelo de Gadgetzan conocido, vuela (3 min).
  conocidos({ 32, 39 })
  r = V.Ruta(THERA_VUELO, DIRGE, { faccion = 1, conocidos = { [32] = true, [39] = true } })
  print("PRUEBA: Theramore > Dirge con 39: " .. describir(r))
  REVISA(tiene(r, "vuelo"), "con el vuelo de Gadgetzan conocido no vuela: " .. describir(r))
end)

PASO("7. Lo que mide la flecha manda; nunca dos caminatas seguidas", function()
  conocidos({ 2, 4, 5, 6, 7, 8, 12, 14, 16, 19, 26, 27, 28, 32, 37, 80 })
  if VP.OlvidarCaminatas then VP.OlvidarCaminatas() end
  -- La flecha midió por el mapa a pie 5000 yd de Theramore a Dirge: el plan dice ese tiempo.
  local medida = 5000
  if V.AnotarCaminata then V.AnotarCaminata(1, THERA_VUELO.wx, THERA_VUELO.wy, DIRGE.wx, DIRGE.wy, medida, "senderos") end
  local r = V.Ruta(THERA_VUELO, DIRGE, { faccion = 1, velocidad = 7 })
  local pie = r and r[#r]
  print("PRUEBA: con lo medido por la flecha: " .. describir(r))
  REVISA(pie and pie.tipo == "pie" and abs(pie.yardas - medida) <= 5 and abs(pie.segundos - medida / 7) <= 2,
    "el plan no dice lo que mide la flecha (5000 yd, 714 s): " .. describir(r))
  REVISA(V.Segundos and pie and abs(V.Segundos(medida, { velocidad = 7 }) - pie.segundos) <= 1,
    "el tiempo del plan y el de la flecha (V.Segundos) no son el mismo")
  if VP.OlvidarCaminatas then VP.OlvidarCaminatas() end
  -- Ventormenta, a ~65 yd del maestro de vuelo, a la Abadía de Villa del Norte, con la caminata directa
  -- medida muy larga (el «rodeo» de la 1.5.1): antes salía «camina al grifo» + «camina» (escena `desvio`
  -- de analisis-envivo.md: la flecha a 62 yd del grifo, a 170° del camino bueno).
  local SW, ABADIA = p(0, -8780, 520), p(0, -8914, -137)
  local rodeoAntes = VP.Rodeo
  VP.Rodeo = function() return 3 end
  yo.c, yo.wx, yo.wy = SW.c, SW.wx, SW.wy
  if VP.Olvidar then VP.Olvidar() end
  local antes = V.DestinoActual
  V.DestinoActual = function() return { map = 1429, x = 50, y = 50, f = "e" } end
  local mundo = V.MundoDestino
  V.MundoDestino = function() return ABADIA.c, ABADIA.wx, ABADIA.wy end
  local okR, rr = pcall(V.Ruta, nil, ABADIA, { real = true, flecha = true })
  V.DestinoActual, V.MundoDestino, VP.Rodeo = antes, mundo, rodeoAntes
  r = okR and rr or nil
  print("PRUEBA: Ventormenta > Abadía con la caminata medida x3: " .. describir(r))
  REVISA(r and not dosAPie(r), "el plan arma dos caminatas seguidas («camina al grifo»): " .. describir(r))
  -- Y en ningún plan de esta prueba (Ventormenta > Dirge, el caso de Toxic).
  local MENETHIL_POSADA = p(0, -3809, -829)
  r = V.Ruta(p(0, -8840.6, 489.7), DIRGE, { faccion = 1, piedra = false })
  print("PRUEBA: Ventormenta > Dirge (sin piedra): " .. describir(r))
  REVISA(r and not dosAPie(r), "Ventormenta > Dirge trae dos caminatas seguidas: " .. describir(r))
end)

PASO("9. Las caminatas medidas se arman en pedazos (nada pesado en un cuadro)", function()
  if not (VP.OlvidarAnclas and VP.Anclas) then REVISA(false, "falta P.Anclas") return end
  VP.OlvidarAnclas()
  local v0 = VP.version
  REVISA(VP.Anclas() == nil, "las caminatas medidas se armaron de golpe en la primera pregunta")
  for _ = 1, 30 do if VP.Anclas() then break end RUN_TIMERS(1) end
  local an = VP.Anclas()
  REVISA(an and an.d and next(an.d) ~= nil, "las caminatas medidas no terminaron de armarse")
  REVISA(VP.version > v0, "al terminar de armarse, el plan no se vuelve a preguntar (P.version)")
  print(format("PRUEBA: caminatas medidas armadas en %.1f ms en total", VP.medidas.anclas or -1))
end)

PASO("8. /alfa confirmar trae lo que se revisa en el juego", function()
  local hay = {}
  for _, q in ipairs(N.PuntosConfirmar and N.PuntosConfirmar() or {}) do hay[q.id] = true end
  REVISA(hay["rutas.vuelosAnotados"] and hay["rutas.caminataDeVerdad"], "faltan los puntos del planificador en /alfa confirmar")
  -- /alfa viaje dice tus vuelos medidos y lo que vio la sonda al aterrizar
  local B = AlfaBase
  local dicho, escribir = {}, B.Escribir
  B.Escribir = function(s) dicho[#dicho + 1] = tostring(s) end
  local ok = pcall(VP.EscribirVuelos or error)
  B.Escribir = escribir
  print("PRUEBA: /alfa viaje: " .. tostring(dicho[1]))
  REVISA(ok and dicho[1] and dicho[1]:find("Vuelos medidos", 1, true), "/alfa viaje no dice los vuelos medidos")
end)

PRUEBA_FIN()
