-- Prueba de la 1.4.9: la navegación propia (AlfaViaje = N.Viaje).
--
-- Toxic: «la navegación tiene que quedar correcta, fluida en cualquier PC y
-- nunca peor que hoy». Aquí:
--   1. ~30 viajes conocidos: la ruta propia de Alfa (N.Viaje.Estimar/Ruta)
--      contra lo que estima hoy el motor (Nav.EstimateTravel, calculado aquí
--      mismo en el banco, nunca de memoria), con ±25 %, y los tramos que se
--      esperan (el zepelín de Orgrimmar a Entrañas, el tranvía de Forjaz...).
--      Unos pocos llevan «rareza»: el motor camina mucho más de lo que hay
--      (p. ej. ~1000 yd desde el maestro de vuelo de Villa Oscura hasta su
--      posada, que está a 100 yd: su medida del camino a pie en el banco); ahí
--      se revisa que Alfa no sea más lento que el motor (nunca peor) y sus tramos.
--      Los de Forever (el barco del puerto de Ventormenta) se aprenden antes,
--      como en el juego: dos viajes vistos.
--   2. El puente: Nav.SetTarget del motor y N.Viaje.Destino son lo mismo.
--   3. Lo aprendido: el mapa de vuelo (conocidos y un nodo nuevo de Forever),
--      un vuelo medido, la salida y el viaje de un barco conocido.
--   4. Distancias: N.Viaje.Distancia dice lo mismo que el motor.
--   5. Lo que cuesta: ms por ruta (sin nada guardado) y la red a pie.
PRUEBA_AREA("1.4.9 viaje")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local V = N and N.Viaje
local P = V and V._p
local Cl = AlfaBase.Cliente
local Nav = A.Nav
local reloj = PERFIL_RELOJ or os.clock

local function fijar(t, campos, fn)
  local viejos = {}
  for k, v in pairs(campos) do viejos[k] = rawget(t, k); rawset(t, k, v) end
  local ok, e = pcall(fn)
  for k in pairs(campos) do rawset(t, k, viejos[k]) end
  if not ok then error(e, 0) end
end

PASO("N.Viaje existe y carga su red propia", function()
  REVISA(type(V) == "table" and V == rawget(_G, "AlfaViaje"), "no hay N.Viaje (AlfaViaje)")
  if not V then return end
  for _, f in ipairs({ "Destino", "DestinoActual", "Soltar", "Retener", "Retenido", "Mover", "ZonaDestino", "MundoDestino",
    "Empezar", "Terminar", "ViajeActual", "Ruta", "Estimar", "Nodo", "NodosConocidos", "Distancia", "Camino" }) do
    REVISA(type(V[f]) == "function", "falta N.Viaje." .. f)
  end
  REVISA(V.Cargar(), "no cargó Alfa_Viajes: " .. tostring(V.Motivo()))
  local red = P.Red()
  REVISA(red and #red.lista >= 60, "pocos maestros de vuelo: " .. tostring(red and #red.lista))
  REVISA(red and #red.transportes >= 9, "faltan transportes")
  print(("red: %d nodos, %d transportes, %d portales, %d posadas, %d hechizos (armada en %.1f ms)"):format(#red.lista,
    #red.transportes, #red.portales, #red.posadas, #red.hechizos, P.medidas.red or 0))
end)

-- Como en el juego: estuviste parado en un muelle, la pantalla de carga, y te
-- paraste en el otro (Aprende.lua). `a`, `b`: { c, wx, wy }.
local function viajeVisto(a, b, t0)
  local ahora, pos = t0, a
  fijar(P, { Servidor = function() return ahora end }, function()
    fijar(Cl, { PosicionJugador = function() return pos.c, pos.wx, pos.wy end, EnInstancia = function() return false end }, function()
      P.Muestra() ahora = ahora + 10 P.Muestra()            -- parado en el muelle
      ahora = ahora + 30 P.AlSalirDelMundo()
      pos = { c = b.c, wx = b.wx + 900, wy = b.wy + 900 }  -- en el mar, al otro lado
      P.AlEntrarAlMundo()
      ahora = ahora + 40 pos = { c = b.c, wx = b.wx + 300, wy = b.wy + 300 } P.Muestra()
      ahora = ahora + 10 pos = b P.Muestra()
      ahora = ahora + 10 P.Muestra()                        -- parado en el otro muelle
    end)
  end)
end

local function finDe(e) return e.board or e end
local function transporteDelMotor(id)
  for _, t in ipairs(Nav.GetTravelData().transports) do if t.id == id then return t end end
end

if CON_MOTOR() then
PASO("Forever: el barco del puerto de Ventormenta se aprende viéndolo dos veces", function()
  local t = transporteDelMotor("boat-stormwind-auberdine")
  REVISA(t, "el motor del banco no trae el barco de Forever")
  if not t then return end
  local a, b = finDe(t.a), finDe(t.b)
  local antes = #P.Red().transportes
  fijar(_G, { UnitFactionGroup = function() return "Alliance", "Alianza" end }, function()
    viajeVisto(a, b, 1700000000)
    REVISA(#P.Red().transportes == antes, "un salto visto una vez ya entró a la red")
    viajeVisto(a, b, 1700001000)
    REVISA(#P.Red().transportes == antes + 1, "visto dos veces, el barco de Forever no entró a la red")
    viajeVisto(b, a, 1700002000)
    viajeVisto(b, a, 1700003000)
    REVISA(#P.Red().transportes == antes + 2, "la vuelta (de Auberdine a Ventormenta) no entró a la red")
  end)
  local s = P.Cuenta().saltos[1]
  REVISA(s and s.viaje and s.viaje >= 60 and s.viaje <= 120, "el viaje aprendido no es el visto: " .. tostring(s and s.viaje))
end)
else
  RETIRADO("el barco de Forever tomado de los datos de viaje del motor (Nav.GetTravelData)", "prueba_149_viaje.lua: «Lo aprendido» y «Lo que cuesta»; prueba_150_flecha.lua")
end

-- Los viajes: { nombre, facción, desde, hasta, tramos que debe tener, rareza del motor }
local function p(c, x, y) return { c = c, wx = x, wy = y } end
local CAMINA = "el motor del banco camina mucho más de lo que hay desde el maestro de vuelo (su medida a pie)"
local VIAJES = {
  { "Orgrimmar a Entrañas (zepelín)", "Horde", p(1, 1677.6, -4315.7), p(0, 1642.1, 239.8), { "zepelin" } },
  { "Orgrimmar a Grom'gol (zepelín)", "Horde", p(1, 1677.6, -4315.7), p(0, -12432.8, 205.2), { "zepelin" } },
  { "Entrañas a Grom'gol (zepelín)", "Horde", p(0, 1642.1, 239.8), p(0, -12432.8, 205.2), { "zepelin" } },
  { "El Cruce a Trinquete", "Horde", p(1, -405.3, -2645.3), p(1, -1051.4, -3653.8), { "vuelo" } },
  { "Orgrimmar a Cima del Trueno", "Horde", p(1, 1677.6, -4315.7), p(1, -1197.2, 29.7), { "vuelo" } },
  { "El Cruce a Bahía del Botín (barco)", "Horde", p(1, -405.3, -2645.3), p(0, -14457, 496.4), { "vuelo", "barco" } },
  { "Cima del Trueno a Entrañas", "Horde", p(1, -1197.2, 29.7), p(0, 1642.1, 239.8), { "vuelo", "zepelin" } },
  { "Orgrimmar a Molino Tarren", "Horde", p(1, 1677.6, -4315.7), p(0, -4.9, -934.9), { "zepelin", "vuelo" } },
  { "A pie por Durotar", "Horde", p(1, -600, -4250), p(1, 300, -4700), { "pie" } },
  { "De Cuevas de los Lamentos a Sima Ígnea", "Horde", p(1, -753.6, -2212.8), p(1, 1818.4, -4427.3), { "vuelo" } },
  { "Brackenwall a Stonard", "Horde", p(1, -3147.4, -2842.2), p(0, -10487.3, -3256.9), { "vuelo", "zepelin", "vuelo" } },
  { "Astillaroble a Sentencia", "Horde", p(1, 2343.6, -2569), p(0, -907.9, -3534.2), { "zepelin" } },
  { "Sepulcro a Entrañas", "Horde", p(0, 511.5, 1638.6), p(0, 1642.1, 239.8), { "vuelo" } },
  { "Campamento Mojache a Kargath", "Horde", p(1, -4461.9, 242.6), p(0, -6657.4, -2157.1), { "barco" } },
  { "Ventormenta a Forjaz", "Alliance", p(0, -9050.9, 445.5), p(0, -4821.8, -1155.4), { "vuelo" } },
  { "Forjaz a Ventormenta (tranvía)", "Alliance", p(0, -4838, -1320), p(0, -8346, 520), { "tranvia" } },
  { "Ventormenta a Darnassus (barco de Forever)", "Alliance", p(0, -9050.9, 445.5), p(1, 9947, 2500), { "aprendido", "portal" } },
  { "Menethil a Theramore (barco)", "Alliance", p(0, -3823.1, -834.5), p(1, -3615.5, -4467.3), { "barco" } },
  { "Auberdine a Darnassus", "Alliance", p(1, 6410, 527), p(1, 9947, 2500), { "vuelo", "portal" }, CAMINA },
  { "Costasur a Forjaz", "Alliance", p(0, -854.5, -576.3), p(0, -4821.8, -1155.4), { "vuelo" } },
  { "Colina del Centinela a Villa Oscura", "Alliance", p(0, -10645.9, 1179.1), p(0, -10517, -1158.4), { "vuelo" }, CAMINA },
  { "Ventormenta a Bahía del Botín", "Alliance", p(0, -9050.9, 445.5), p(0, -14457, 496.4), { "vuelo" } },
  { "Theramore a Gadgetzan", "Alliance", p(1, -3615.5, -4467.3), p(1, -7162.1, -3845.9), { "vuelo" } },
  { "Darnassus a Ventormenta (barco de Forever)", "Alliance", p(1, 9947, 2500), p(0, -9050.9, 445.5), { "portal", "aprendido" } },
  { "Astranaar a Pico del Espolón", "Alliance", p(1, 2756.6, -423.1), p(1, 2716.6, 1496.8), { "vuelo" }, CAMINA },
  { "Forjaz a Pico Nidal", "Alliance", p(0, -4821.8, -1155.4), p(0, 357.2, -2106.1), { "vuelo" }, CAMINA },
  { "Villadorada a Ventormenta, a pie", "Alliance", p(0, -9465.6, 16.8), p(0, -9050.9, 445.5), { "pie" } },
  { "Lakeshire a Nethergarde", "Alliance", p(0, -9219.4, -2149.9), p(0, -11112.2, -3435.7), { "vuelo" }, CAMINA },
  { "De Las Minas de la Muerte a Las Mazmorras", "Alliance", p(0, -11208.5, 1685.3), p(0, -8761.9, 848.6), { "vuelo" } },
  { "Menethil a Auberdine (barco)", "Alliance", p(0, -3823.1, -834.5), p(1, 6410, 527), { "barco" }, CAMINA },
}

local function conocerTodo(faccion)
  local f = faccion == "Alliance" and 1 or 2
  -- El motor: sus nodos de la facción (CharState, como al abrir el mapa de vuelo).
  -- 1.5.0: sin el motor solo queda lo de Alfa (abajo).
  if CON_MOTOR() then
    local flags = A.CharState().flags
    flags.taxi = {}
    for _, n in ipairs(Nav.GetTravelData().taxi) do
      if n.faction == 3 or n.faction == f then flags.taxi[n.id] = true end
    end
  end
  -- Alfa: los suyos.
  local d = P.Personaje()
  d.conocidos = {}
  for _, n in ipairs(P.Red().lista) do
    if n.faccion == 3 or n.faccion == f then d.conocidos[n.id] = true end
  end
  P.version = P.version + 1
  P.Olvidar()
end

local function tipos(tramos)
  local t = {}
  for _, l in ipairs(tramos or {}) do t[#t + 1] = l.tipo end
  return table.concat(t, ",")
end

-- Que los tramos tengan sentido: cada uno empieza donde acabó el anterior, sus segundos suman y no hay negativos.
local function sanos(tramos, desde, hasta)
  if not tramos or #tramos == 0 then return false, "sin tramos" end
  local suma = 0
  for i, t in ipairs(tramos) do
    if t.segundos < 0 then return false, "segundos negativos" end
    suma = suma + t.segundos
    if i > 1 then
      local a, b = tramos[i - 1].hasta, t.desde
      if a.c ~= b.c or math.abs(a.wx - b.wx) > 0.5 or math.abs(a.wy - b.wy) > 0.5 then return false, "el tramo " .. i .. " no empieza donde acabó el anterior" end
    end
    if t.resto ~= nil and i == #tramos and t.resto ~= 0 then return false, "el último tramo no termina en 0" end
  end
  if math.abs(tramos[1].segundos + tramos[1].resto - suma) > 1 then return false, "los segundos no suman" end
  local fin = tramos[#tramos].hasta
  if fin.c ~= hasta.c or math.abs(fin.wx - hasta.wx) > 0.5 then return false, "no termina en el destino" end
  return true
end

local MOTOR_ANTES = {}
if CON_MOTOR() then
PASO("~30 viajes: la ruta de Alfa contra lo que estima hoy el motor (±25 %)", function()
  local dentro, comparados, peores = 0, 0, {}
  local faccion = nil
  for _, v in ipairs(VIAJES) do
    local nombre, fac, desde, hasta, espera, rareza = v[1], v[2], v[3], v[4], v[5], v[6]
    fijar(_G, { UnitFactionGroup = function() return fac, fac end }, function()
      if faccion ~= fac then conocerTodo(fac) faccion = fac end
      local plan0, piezas = Nav.PlanRoute, nil
      Nav.PlanRoute = function(...)
        local r = { plan0(...) }
        piezas = r[1]
        return unpack(r)
      end
      local motor = Nav.EstimateTravel(desde, hasta)
      Nav.PlanRoute = plan0
      MOTOR_ANTES[nombre] = motor
      local mt = {}
      for _, l in ipairs(piezas or {}) do mt[#mt + 1] = l.kind .. ":" .. tostring(l.seconds) end
      P.Olvidar()
      local t0 = reloj()
      local seg = V.Estimar(desde, hasta)
      local ms = (reloj() - t0) * 1000
      local tramos = V.Ruta(desde, hasta)
      local tt = tipos(tramos)
      local dif = motor and seg and (seg - motor) / motor or nil
      print(("VIAJE %-44s motor %5s  Alfa %5s  %6s  %.2f ms  [%s]%s"):format(nombre, tostring(motor and math.floor(motor)), tostring(seg),
        dif and ("%+.0f%%"):format(dif * 100) or "?", ms, tt, rareza and "  (rareza del motor)" or ""))
      if os.getenv("VIAJE_DETALLE") then
        local at = {}
        for _, l in ipairs(tramos or {}) do at[#at + 1] = l.tipo .. ":" .. l.segundos end
        print("   motor: " .. table.concat(mt, " ") .. "\n   alfa:  " .. table.concat(at, " "))
      end
      REVISA(seg ~= nil, nombre .. ": Alfa no encontró ruta")
      REVISA(motor ~= nil, nombre .. ": el motor no estimó (el banco no tiene su red)")
      local ok, por = sanos(tramos, desde, hasta)
      REVISA(ok, nombre .. ": tramos sin sentido: " .. tostring(por))
      if dif then
        if rareza then
          REVISA(seg <= motor, nombre .. ": Alfa es más lento que el motor (" .. seg .. " contra " .. math.floor(motor) .. ")")
        else
          comparados = comparados + 1
          if math.abs(dif) <= 0.25 then dentro = dentro + 1 else peores[#peores + 1] = nombre end
        end
      end
      for _, k in ipairs(espera) do
        REVISA((","..tt..","):find(","..k..",", 1, true), nombre .. ": se esperaba un tramo «" .. k .. "» y salió [" .. tt .. "]")
      end
    end)
  end
  REVISA(#peores == 0, "fuera de ±25 % del motor: " .. table.concat(peores, "; "))
  REVISA(comparados >= 24, "se compararon pocos viajes: " .. comparados)
  print(("VIAJES: %d de %d dentro de ±25 %% del motor (%d con rareza del motor, ninguno más lento)"):format(dentro, comparados, #VIAJES - comparados))
end)
else
  RETIRADO("la ruta de Alfa contra la estimación del motor (±25 %)", "prueba_149_viaje.lua: «Lo aprendido» y «Lo que cuesta»; prueba_150_flecha.lua")
end

PASO("El puente: N.Viaje.Destino y Nav.SetTarget son el mismo destino", function()
  local t = V.Destino(1453, 50, 50, "Prueba", { marco = "e", retener = true, parada = "innkeeper", z = 12, aviso = "ojo" })
  REVISA(type(t) == "table" and Nav.GetTarget() == t, "el destino de N.Viaje no es el del motor")
  REVISA(t and t.f == "e" and t.stop == "innkeeper" and t.z == 12 and t.warning == "ojo", "las opciones no llegaron al motor")
  REVISA(t and t.persistent, "«retener» no retuvo el destino (Nav.KeepTarget)")
  REVISA(V.DestinoActual() == Nav.GetTarget(), "DestinoActual no es Nav.GetTarget")
  REVISA(V.DestinoPropio() == Nav.IsOverride(), "DestinoPropio no es Nav.IsOverride")
  local c1, x1, y1 = V.MundoDestino()
  local c2, x2, y2 = Nav.GetTargetWorld()
  REVISA(c1 == c2 and x1 == x2 and y1 == y2, "MundoDestino no es Nav.GetTargetWorld")
  REVISA(V.ZonaDestino() == Nav.GetTargetZoneName(), "ZonaDestino no es Nav.GetTargetZoneName")
  REVISA(V.Retenido() == Nav.IsHeld(), "Retenido no es Nav.IsHeld")
  local tr1, i1 = V.Tramos()
  local tr2, i2 = Nav.GetRoute()
  REVISA(tr1 == tr2 and i1 == i2, "Tramos no es Nav.GetRoute")
  REVISA(V.Mover(t, 1453, 51, 51) and t.x == 51, "Mover no movió el destino")
  local d = V.Destino(1453, 40, 40, "Viaje")
  local v = V.Empezar(d, "La posada", "Posada")
  REVISA(v and Nav.Trip() == v and V.ViajeActual() == v, "Empezar no es Nav.StartTrip")
  REVISA(V.Terminar(true) and Nav.Trip() == nil, "Terminar no es Nav.EndTrip")
  V.Destino(1453, 30, 30, "Otra")
  V.Soltar()
  REVISA(not Nav.IsOverride(), "Soltar no soltó el destino del motor")
  REVISA(V.Destino(nil, 1, 2) == false, "un destino sin mapa debía dar false (como Nav.SetTarget)")
end)

PASO("Lo aprendido: el mapa de vuelo, un vuelo medido y la salida de un barco", function()
  local ahora = 1700100000
  local vuelo = false
  local pos = p(1, 1677.6, -4315.7)
  fijar(P, { Servidor = function() return ahora end }, function()
    fijar(Cl, { PosicionJugador = function() return pos.c, pos.wx, pos.wy end, EnVuelo = function() return vuelo end,
      EnInstancia = function() return false end, MapaAMundo = function(m, x, y) return 1, 1000 + x, 2000 + y end }, function()
      fijar(_G, { UnitFactionGroup = function() return "Horde", "Horde" end,
        GetTaxiMapID = function() return 1411 end,
        C_TaxiMap = { GetAllTaxiNodes = function() return {
          { nodeID = 23, slotIndex = 1, state = 0, name = "Orgrimmar", position = { x = 0.4, y = 0.6 } },
          { nodeID = 25, slotIndex = 2, state = 1, name = "El Cruce", position = { x = 0.5, y = 0.7 } },
          { nodeID = 99001, slotIndex = 3, state = 1, name = "Puesto de Forever", position = { x = 0.1, y = 0.2 } },
          { nodeID = 22, slotIndex = 4, state = 2, name = "Cima del Trueno", position = { x = 0.2, y = 0.9 } },
        } end } }, function()
        P.Personaje().conocidos = {}
        P.Olvidar()
        -- Los valores del juego (TaxiMapDocumentation); el banco los da todos en 0.
        fijar(Enum, { FlightPathState = { Current = 0, Reachable = 1, Unreachable = 2 } }, function() FIRE_EVENT("TAXIMAP_OPENED", 1) end)
        local k = V.NodosConocidos()
        REVISA(k[23] and k[25] and not k[22], "el mapa de vuelo no dejó los conocidos (actual y alcanzable, no el inalcanzable)")
        REVISA(k[99001] and V.Nodo(99001) and V.Nodo(99001).nombre == "Puesto de Forever", "el nodo nuevo de Forever no se aprendió")
        local sin = V.Estimar(p(1, 1677.6, -4315.7), p(1, -441.8, -2596.1))
        -- Despega hacia El Cruce, aterriza 60 s después.
        P.AlTomar(2)
        vuelo = true
        P.AlPerderControl()
        ahora = ahora + 60
        vuelo = false
        pos = p(1, -441.8, -2596.1)
        P.AlAterrizar()
        local med = V.Aprendido().vuelos["23:25"]
        REVISA(med == 60, "el vuelo medido no se anotó: " .. tostring(med))
        local con = V.Estimar(p(1, 1677.6, -4315.7), p(1, -441.8, -2596.1))
        REVISA(con and con <= 62 and con ~= sin, "la estimación no usa lo medido: " .. tostring(sin) .. " -> " .. tostring(con))
        -- Un vuelo que aterriza lejos de su destino (otra ruta, te bajaron) no se anota.
        pos = p(1, 1677.6, -4315.7)
        P.AlTomar(2)
        vuelo = true
        P.AlPerderControl()
        ahora = ahora + 30
        vuelo = false
        P.AlAterrizar()
        REVISA(V.Aprendido().vuelos["23:25"] == 60, "un vuelo que no llegó a su destino cambió lo medido")
        REVISA(P.Personaje().enVuelo == nil, "el vuelo en curso no se cerró")
      end)
      -- La salida y el viaje de un barco conocido (Menethil - Theramore).
      local t
      for _, x in ipairs(P.Red().transportes) do if x.id == 176231 then t = x end end
      REVISA(t, "no está el barco de Menethil a Theramore")
      if not t then return end
      pos = t.a P.Muestra() ahora = ahora + 10 P.Muestra()
      local salida = ahora
      ahora = ahora + 30 pos = { c = t.a.c, wx = t.a.wx + 500, wy = t.a.wy } P.Muestra()
      ahora = ahora + 80 pos = t.b P.Muestra() ahora = ahora + 5 P.Muestra()
      local b = V.Aprendido().barcos[176231]
      REVISA(b and b.a and b.a.salida == salida, "la salida del barco no se anotó")
      REVISA(b and b.a and b.a.viaje and b.a.viaje >= 100 and b.a.viaje <= 130, "el viaje del barco no se anotó: " .. tostring(b and b.a and b.a.viaje))
      -- La espera ya no es la mitad del período: lo que falta para la próxima salida.
      local espera = P.Espera(t, "a", 0)
      REVISA(espera and espera >= 0 and espera < t.periodo, "la espera no sale de la salida vista")
    end)
  end)
end)

if CON_MOTOR() then
PASO("N.Viaje.Distancia dice lo mismo que el motor", function()
  for _, y in ipairs({ 0, 7, 120.4, 999, 1000, 2500 }) do
    REVISA(V.Distancia(y) == A.FormatDistance(y), "yardas: " .. V.Distancia(y) .. " contra " .. A.FormatDistance(y))
    REVISA(V.Distancia(y, { compact = true }) == A.FormatDistance(y, { compact = true }), "compacto: " .. y)
    REVISA(V.Distancia(y, { round = 5 }) == A.FormatDistance(y, { round = 5 }), "de 5 en 5: " .. y)
  end
  N.PonerAjuste("nav.distanceUnit", "metres")
  for _, y in ipairs({ 0, 120, 1500 }) do
    REVISA(V.Distancia(y) == A.FormatDistance(y), "metros: " .. V.Distancia(y) .. " contra " .. A.FormatDistance(y))
  end
  N.PonerAjuste("nav.distanceUnit", "yards")
end)
else
  RETIRADO("N.Viaje.Distancia contra FormatDistance del motor", "prueba_149_viaje.lua: «Lo aprendido» y «Lo que cuesta»; prueba_150_flecha.lua")
end

PASO("Lo que cuesta: una ruta sin nada guardado y la red a pie", function()
  conocerTodo("Horde")
  -- (la basura de los pasos de antes no se cobra a la ruta: se junta antes de medir)
  collectgarbage("collect")
  local peor, total, n = 0, 0, 0
  for vuelta = 1, 5 do
    for _, v in ipairs(VIAJES) do
      P.Olvidar()
      local t0 = reloj()
      fijar(_G, { UnitFactionGroup = function() return v[2], v[2] end }, function() V.Estimar(v[3], v[4]) end)
      local ms = (reloj() - t0) * 1000
      total, n = total + ms, n + 1
      if ms > peor then peor = ms end
    end
  end
  print(("CPU: ruta sin guardar %.2f ms de promedio, %.2f ms la peor (%d rutas)"):format(total / n, peor, n))
  REVISA(peor < 8, ("una ruta tardó %.1f ms (tope 8)"):format(peor))
  -- Guardada: casi nada.
  local t0 = reloj()
  for _ = 1, 200 do V.Estimar(VIAJES[1][3], VIAJES[1][4]) end
  local guardada = (reloj() - t0) * 1000 / 200
  print(("CPU: ruta guardada %.3f ms"):format(guardada))
  REVISA(guardada < 0.5, "una ruta guardada cuesta demasiado")
  -- La red a pie: se arma en pedazos (aquí de una vez) y un camino largo.
  P.caminos, P.armandoCaminos = nil, nil
  P.sincrono = true
  local t1 = reloj()
  local g = P.PrepararCaminos()
  local armar = (reloj() - t1) * 1000
  P.sincrono = nil
  REVISA(g, "la red a pie no se armó")
  -- (1.5.0, Senderos: el camino largo se busca en pedazos de pocos ms por cuadro; se mide el
  -- cuadro más pesado: cada llamada y cada pedazo que corre el reloj del juego)
  local pts, yardas, camino = nil, nil, 0
  -- El paquete de Senderos de Kalimdor se carga una vez (en el juego, solo, a los 8 s de llegar
  -- al continente): se mide aparte, con su tope.
  local Se = P.Senderos
  if Se and Se.Cargar and not V.SenderosListos(1) then
    local t4 = reloj()
    Se.precargando = true
    Se.Cargar(1)
    Se.precargando = nil
    local cargar = (reloj() - t4) * 1000
    print(("CPU: el paquete de Senderos de Kalimdor, %.1f ms (una vez)"):format(cargar))
    REVISA(cargar < 60, ("cargar el paquete de Senderos tomó %.1f ms (tope 60, una vez)"):format(cargar))
  end
  -- 1.5.8 (integración): el grafo de puertas de Kalimdor (la búsqueda por niveles) también es un paquete que
  -- se carga una vez, en su propio cuadro (~1 MB, como una franja): se mide aparte, con el mismo tope. Antes
  -- caía dentro de un RUN_TIMERS(1) de abajo y ese «cuadro» daba 17-22 ms (el camino en sí, pocos ms).
  local Pu = P.Puertas
  if Pu and Pu.Cargar and Pu.Cargado and not Pu.Cargado(1) then
    local t5 = reloj()
    Se.precargando = true
    Pu.Cargar(1)
    Se.precargando = nil
    local cargarP = (reloj() - t5) * 1000
    print(("CPU: el grafo de puertas de Kalimdor, %.1f ms (una vez)"):format(cargarP))
    REVISA(cargarP < 60, ("cargar el grafo de puertas tomó %.1f ms (tope 60, una vez)"):format(cargarP))
  end
  -- 1.5.8 (integración): con el reloj de verdad mientras busca, como en el juego. El buscador nuevo reparte su
  -- búsqueda midiendo sus ms (3 por cuadro); con el debugprofilestop del banco (siempre 0) no puede medirlos y
  -- solo cede por cuenta de nodos: un pedazo daba 17-18 ms que en el juego no existen (con el reloj, ~3 ms).
  local dps = debugprofilestop
  debugprofilestop = function() return os.clock() * 1000 end
  for _ = 1, 400 do
    local t2 = reloj()
    pts, yardas = V.Camino(1, -405.3, -2645.3, -1051.4, -3653.8)
    camino = math.max(camino, (reloj() - t2) * 1000)
    if pts or yardas ~= "preparando" then break end
    local t3 = reloj()
    RUN_TIMERS(1)
    camino = math.max(camino, (reloj() - t3) * 1000)
  end
  debugprofilestop = dps
  if type(yardas) ~= "number" then yardas = nil end
  REVISA(pts and #pts >= 6 and yardas and yardas > 1100, "el camino del Cruce a Trinquete no salió: " .. tostring(yardas))
  print(("CPU: red a pie %.1f ms en total (en pedazos de 2 ms por cuadro en el juego), un camino largo %.2f ms (%d puntos, %d yd)"):format(
    armar, camino, pts and #pts / 2 or 0, yardas or 0))
  REVISA(camino < 15, ("un camino tardó %.1f ms"):format(camino))
end)

PRUEBA_FIN()
