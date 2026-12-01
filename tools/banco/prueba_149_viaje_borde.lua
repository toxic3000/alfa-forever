-- Prueba de la 1.4.9: la navegación propia en los bordes (AlfaViaje = N.Viaje).
--
-- Lo que no debe fallar nunca, aunque el viaje sea raro:
--   * un maestro de vuelo que no conoces: se camina a él y se vuela desde ahí
--     (si está en tu continente), pero nunca se vuela HACIA él;
--   * la otra facción: ni sus vuelos ni sus barcos;
--   * en combate: nada pesado (lo guardado sí; lo nuevo, «combate»), y el
--     paquete no se carga en combate;
--   * la velocidad en secreto (mazmorras, combate): 7 yd/s, sin errores;
--   * sin forma de llegar (un mapa sin datos, uno de Forever): nil, «sinRuta»;
--   * un mapa solo de Forever que se aprendió: ya se llega;
--   * /reload a medio vuelo: lo medido sigue (el vuelo en curso está guardado);
--     a medio viaje: la red se vuelve a cargar y la ruta sale igual;
--   * dentro de una mazmorra: se sale por su portal;
--   * la piedra de hogar: solo si está lista y ahorra (como siempre);
--   * un mago: su hechizo de viaje cuando conviene;
--   * sin el motor: N.Viaje guarda su propio destino (lo de la 1.5.0);
--   * una ráfaga de preguntas en un cuadro: el tope de ms («ocupado»).
PRUEBA_AREA("1.4.9 viaje (bordes)")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local V = N.Viaje
local P = V._p
local Cl = AlfaBase.Cliente
local Nav = A.Nav

local function fijar(t, campos, fn)
  local viejos = {}
  for k, v in pairs(campos) do viejos[k] = rawget(t, k); rawset(t, k, v) end
  local ok, e = pcall(fn)
  for k in pairs(campos) do rawset(t, k, viejos[k]) end
  if not ok then error(e, 0) end
end
local function p(c, x, y) return { c = c, wx = x, wy = y } end
local function tipos(tramos)
  local t = {}
  for _, l in ipairs(tramos or {}) do t[#t + 1] = l.tipo end
  return table.concat(t, ",")
end
local function conocer(lista)
  local d = P.Personaje()
  d.conocidos = {}
  for _, id in ipairs(lista) do d.conocidos[id] = true end
  P.version = P.version + 1
  P.Olvidar()
end
local function nodosDe(tramos)
  local out = {}
  for _, t in ipairs(tramos or {}) do for _, id in ipairs(t.nodos or {}) do out[#out + 1] = id end end
  return out
end

V.Cargar()
local red = P.Red()

PASO("Un maestro de vuelo que no conoces: se vuela desde él, nunca hacia él", function()
  -- Horda que solo conoce Orgrimmar (23): de Orgrimmar al Cruce no hay vuelo (no conoce El Cruce).
  conocer({ 23 })
  local t = V.Ruta(p(1, 1677.6, -4315.7), p(1, -405.3, -2645.3))
  REVISA(t, "sin ruta")
  for _, id in ipairs(nodosDe(t)) do REVISA(id == 23 or P.Conocidos()[id], "voló hacia un maestro que no conoce: " .. id) end
  local ultimo = t and t[#t]
  REVISA(not (t and t[#t - 1] and t[#t - 1].tipo == "vuelo" and t[#t - 1].nodos[#t[#t - 1].nodos] == 25), "voló hacia El Cruce sin conocerlo")
  -- Conoce El Cruce pero no Orgrimmar: camina al maestro de Orgrimmar (de su continente) y vuela desde ahí.
  conocer({ 25 })
  t = V.Ruta(p(1, 1600, -4400), p(1, -405.3, -2645.3))
  REVISA(t and tipos(t):find("vuelo", 1, true), "no voló desde el maestro de Orgrimmar (sin conocerlo, se aprende ahí): [" .. tipos(t) .. "]")
end)

PASO("La otra facción: ni sus vuelos ni sus barcos", function()
  fijar(_G, { UnitFactionGroup = function() return "Horde", "Horda" end }, function()
    local todos = {}
    for _, n in ipairs(red.lista) do todos[#todos + 1] = n.id end
    conocer(todos) -- aunque «conociera» todos, solo valen los suyos
    local t = V.Ruta(p(0, -8840.6, 489.7), p(1, -3615.5, -4467.3)) -- de Ventormenta a Theramore
    REVISA(t, "sin ruta")
    for _, id in ipairs(nodosDe(t)) do
      local n = red.nodos[id]
      REVISA(n.faccion ~= 1, "la Horda voló por un maestro de la Alianza: " .. id)
    end
    for _, l in ipairs(t or {}) do
      if l.transporte then
        for _, x in ipairs(red.transportes) do
          if x.id == l.transporte then REVISA(x.faccion ~= 1, "la Horda tomó un barco de la Alianza: " .. x.id) end
        end
      end
    end
  end)
end)

PASO("En combate: lo guardado sí, lo nuevo no; el paquete no se carga", function()
  conocer({ 23, 25, 22 })
  local a, b = p(1, 1677.6, -4315.7), p(1, -1197.2, 29.7)
  local s = V.Estimar(a, b)
  REVISA(s, "sin estimación fuera de combate")
  fijar(_G, { InCombatLockdown = function() return true end }, function()
    REVISA(V.Estimar(a, b) == s, "en combate no contestó lo guardado")
    local n, m = V.Estimar(a, p(1, -400, -2600))
    REVISA(n == nil and m == "combate", "en combate calculó una ruta nueva: " .. tostring(n) .. " " .. tostring(m))
    local _, mc = V.Camino(1, -405, -2645, -1051, -3653)
    REVISA(mc == "combate" or P.caminos, "en combate armó la red a pie")
  end)
  -- El paquete: en combate no se carga (y se intenta de nuevo al salir).
  P.OlvidarCarga() LOADED["Alfa_Viajes"] = nil -- como un /reload: el paquete vuelve a cargar
  fijar(_G, { InCombatLockdown = function() return true end }, function()
    REVISA(not V.Cargar() and V.Motivo() == "COMBATE", "el paquete se cargó en combate")
    local n, m = V.Estimar(a, b)
    REVISA(n == nil and m == "sinDatos", "sin paquete en combate debía decir sinDatos: " .. tostring(m))
  end)
  REVISA(V.Cargar(), "al salir de combate el paquete no cargó: " .. tostring(V.Motivo()))
  red = P.Red()
  conocer({ 23, 25, 22 })
  REVISA(V.Estimar(a, b) == s, "después de volver a cargar la ruta cambió")
end)

PASO("La velocidad en secreto: 7 yd/s, sin errores", function()
  fijar(_G, { GetUnitSpeed = function() return SECRETO(0), SECRETO(14), SECRETO(14), SECRETO(4) end }, function()
    REVISA(P.Velocidad() == 7, "con la velocidad en secreto no usó 7 yd/s: " .. tostring(P.Velocidad()))
  end)
  fijar(_G, { GetUnitSpeed = function() return 0, 9.8, 9.8, 4 end }, function()
    REVISA(P.Velocidad() == 9.8, "no leyó la velocidad del juego (montado)")
  end)
  fijar(_G, { GetUnitSpeed = function() return 0, 0, 0, 0 end }, function()
    REVISA(P.Velocidad() == 7, "con velocidad 0 (parado, aturdido) no usó 7 yd/s")
  end)
  -- La ruta desde ti usa tu velocidad.
  fijar(Cl, { PosicionJugador = function() return 1, -600, -4250 end }, function()
    local d = V.Destino(1411, 50, 50, "Durotar")
    fijar(Cl, { MapaAMundo = function() return 1, 300, -4700 end }, function()
      fijar(_G, { GetUnitSpeed = function() return 0, 14, 14, 4 end }, function()
        P.Olvidar()
        local t = V.Ruta()
        REVISA(t and t[1] and t[1].tipo == "pie" and math.abs(t[1].segundos - 90) <= 2, "a 14 yd/s la caminata no tardó la mitad: " .. tostring(t and t[1] and t[1].segundos))
      end)
    end)
    V.Soltar()
  end)
end)

-- 1.5.3: la Isla Zephras (2991) ya tiene sus naves (prueba_153_zephras.lua): el mapa de Forever sin
-- datos de aquí es uno inventado (lo próximo que traiga Forever).
local FOREVER = 2992
PASO("Sin forma de llegar: nil, sinRuta (también a un mapa de Forever sin datos)", function()
  local n, m = V.Estimar(p(1, 1677.6, -4315.7), p(FOREVER, 2263, 771))
  REVISA(n == nil and m == "sinRuta", "a un mapa sin datos no dijo sinRuta: " .. tostring(m))
  n, m = V.Estimar(p(FOREVER, 2263, 771), p(1, 1677.6, -4315.7))
  REVISA(n == nil and m == "sinRuta", "desde un mapa sin datos no dijo sinRuta")
  n, m = V.Estimar(p(1, 0, 0), {})
  REVISA(n == nil and m == "punto", "un destino sin lugar no dijo punto")
  REVISA(V.Camino(nil) == nil, "un camino sin puntos no dio nil")
end)

PASO("Un mapa solo de Forever que aprendiste: ya se llega", function()
  local d = P.Cuenta()
  local antes = #d.saltos
  d.saltos[#d.saltos + 1] = { a = p(1, -6937.6, -4881.1), b = p(FOREVER, 2263, 771), visto = 2, viaje = 75, f = 3 }
  P.RedCambio()
  local t, m = V.Ruta(p(1, -7162.1, -3845.9), p(FOREVER, 2300, 800))
  REVISA(t and tipos(t):find("aprendido", 1, true), "al mapa de Forever no hay ruta aprendida: " .. tostring(m) .. " [" .. tipos(t) .. "]")
  -- Solo de ida: la vuelta no existe hasta verla.
  local n = V.Estimar(p(FOREVER, 2300, 800), p(1, -7162.1, -3845.9))
  REVISA(n == nil, "un salto aprendido de ida se usó de vuelta")
  while #d.saltos > antes do table.remove(d.saltos) end
  P.RedCambio()
end)

PASO("/reload a medio vuelo: lo medido sigue", function()
  local ahora = 1700200000
  local vuelo = true
  local pos = p(1, 1677.6, -4315.7)
  fijar(P, { Servidor = function() return ahora end }, function()
    fijar(Cl, { PosicionJugador = function() return pos.c, pos.wx, pos.wy end, EnVuelo = function() return vuelo end }, function()
      -- Despegó (lo dejó guardado el mapa de vuelo) y luego /reload: lo de Lua se pierde, AlfaCharDB no.
      P.Personaje().enVuelo = { a = 23, b = 22, pedido = ahora, t0 = ahora }
      ahora = ahora + 120
      -- Tras el /reload, todavía en el aire: no se cierra.
      FIRE_EVENT("PLAYER_CONTROL_GAINED")
      REVISA(P.Personaje().enVuelo ~= nil, "el vuelo en curso se cerró en el aire")
      ahora = ahora + 107
      vuelo = false
      pos = p(1, -1197.2, 29.7)
      FIRE_EVENT("PLAYER_CONTROL_GAINED")
      REVISA(V.Aprendido().vuelos["23:22"] == 227, "el vuelo medido tras /reload no es el de verdad: " .. tostring(V.Aprendido().vuelos["23:22"]))
    end)
  end)
  -- A medio viaje: lo guardado y la red se pierden; la ruta sale igual.
  conocer({ 23, 22 })
  local antes = V.Estimar(p(1, 1600, -4400), p(1, -1197.2, 29.7))
  P.OlvidarCarga() LOADED["Alfa_Viajes"] = nil -- como un /reload: el paquete vuelve a cargar
  REVISA(V.Cargar(), "no volvió a cargar")
  red = P.Red()
  conocer({ 23, 22 })
  REVISA(V.Estimar(p(1, 1600, -4400), p(1, -1197.2, 29.7)) == antes, "tras /reload la ruta cambió")
  P.Cuenta().vuelos["23:22"] = nil
  P.medidosArmados = nil
end)

PASO("Dentro de una mazmorra: se sale por su portal", function()
  local t, m = V.Ruta(p(36, -14.4, -393.4), p(0, -9050.9, 445.5)) -- de Las Minas de la Muerte a Ventormenta
  REVISA(t and t[1] and (t[1].tipo == "portal" or (t[2] and t[2].tipo == "portal")), "no salió por el portal: " .. tostring(m) .. " [" .. tipos(t) .. "]")
  local t2 = V.Ruta(p(0, -11208.5, 1685.3), p(36, -110.8, -1009.2)) -- a un jefe adentro
  REVISA(t2 and tipos(t2):find("portal", 1, true), "no entró por el portal: [" .. tipos(t2) .. "]")
end)

PASO("La piedra de hogar: solo si está lista y ahorra; el mago, su hechizo", function()
  conocer({ 23 })
  local lejos = p(1, -1197.2, 29.7)
  local d = P.Personaje()
  d.piedra = { c = 1, wx = 1630, wy = -4440, nombre = "Orgrimmar" }
  local lista = true
  fijar(Cl, { PosicionJugador = function() return 1, -3147.4, -2842.2 end, -- Brackenwall
    CuantosObjetos = function(id) return (id == 6948 or id == 17031) and 1 or 0 end,
    ConoceHechizo = function() return false end }, function()
    fijar(_G, { C_Container = { GetItemCooldown = function() return lista and 0 or GetTime(), lista and 0 or 3600, 1 end } }, function()
      P.Olvidar()
      local t = V.Ruta(nil, p(1, 1677.6, -4315.7))
      REVISA(t and t[1].tipo == "piedra", "lejos de casa y con la piedra lista, no la usó: [" .. tipos(t) .. "]")
      lista = false
      P.Olvidar()
      t = V.Ruta(nil, p(1, 1677.6, -4315.7))
      REVISA(t and not tipos(t):find("piedra", 1, true), "usó la piedra en recarga")
      lista = true
      P.Olvidar()
      local corto = V.Ruta(nil, p(1, -3100, -2800))
      REVISA(corto and not tipos(corto):find("piedra", 1, true), "usó la piedra para un viaje corto")
      -- Desde otro punto (no tú) nunca hay piedra.
      t = V.Ruta(p(1, -3147.4, -2842.2), p(1, 1677.6, -4315.7))
      REVISA(t and not tipos(t):find("piedra", 1, true), "usó la piedra en un viaje que no sale de ti")
      -- Una misión con tiempo: nada de piedra.
      fijar(_G, { GetQuestTimers = function() return 300 end }, function()
        P.Olvidar()
        local tq = V.Ruta(nil, p(1, 1677.6, -4315.7))
        REVISA(tq and not tipos(tq):find("piedra", 1, true), "con una misión con tiempo usó la piedra")
      end)
      -- El mago: Teletransporte: Orgrimmar (3567) con su runa.
      d.piedra = nil
      fijar(Cl, { ConoceHechizo = function(id) return id == 3567 end, RecargaHechizo = function() return 0, 0 end }, function()
        P.Olvidar()
        local tm = V.Ruta(nil, p(1, 1469.9, -4221.5))
        REVISA(tm and tm[1].tipo == "hechizo" and tm[1].hechizo == 3567, "el mago no usó su hechizo de viaje: [" .. tipos(tm) .. "]")
      end)
    end)
  end)
  d.piedra = nil
  P.Olvidar()
end)

PASO("Sin el motor: N.Viaje guarda su propio destino", function()
  local avisos = 0
  local h = N.Escuchar("WAYPOINT_CHANGED", function() avisos = avisos + 1 end)
  fijar(AlfaBase, { NavDelMotor = function() return nil end }, function()
    local t = V.Destino(1453, 40, 60, "Propio", { retener = true })
    REVISA(type(t) == "table" and V.DestinoActual() == t and t.persistent, "sin motor no guardó el destino")
    REVISA(V.DestinoPropio(), "sin motor, DestinoPropio no dijo que sí")
    REVISA(V.Mover(t, 1453, 41, 61) and t.x == 41, "sin motor no movió el destino")
    local v = V.Empezar(t, "Algo", "Lugar")
    REVISA(v and V.ViajeActual() == v, "sin motor no empezó el viaje")
    -- (1.5.0: al terminar o soltar, la flecha vuelve al punto de la guía, si hay)
    REVISA(V.Terminar(true) and V.ViajeActual() == nil and V.DestinoActual() ~= t and not V.DestinoPropio(), "sin motor no terminó el viaje")
    local otro = V.Destino(1453, 40, 60, "Otro")
    V.Soltar()
    REVISA(V.DestinoActual() ~= otro and not V.DestinoPropio(), "sin motor no soltó el destino")

    REVISA(V.Sostener(1453, 1, 1, "Cuerpo") and V.Retenido(), "sin motor no sostuvo el punto")
    V.DejarDeSostener()
    REVISA(not V.Retenido(), "sin motor no dejó de sostener")
  end)
  N.Soltar(h)
  REVISA(avisos >= 4, "sin motor no avisó WAYPOINT_CHANGED: " .. avisos)
end)

PASO("Una ráfaga de preguntas en un cuadro: el tope de ms", function()
  local t = 0
  fijar(P, { Reloj = function() t = t + 3 return t end }, function()
    P.Olvidar()
    local ocupado = 0
    for i = 1, 20 do
      local _, m = V.Estimar(p(1, 1677.6, -4315.7), p(1, -1197.2 + i * 50, 29.7), { presupuesto = true })
      if m == "ocupado" then ocupado = ocupado + 1 end
    end
    REVISA(ocupado > 0, "20 preguntas de 3 ms en el mismo cuadro no toparon")
    -- Sin presupuesto (los de Alfa que comparan) siempre contesta.
    local s = V.Estimar(p(1, 1677.6, -4315.7), p(1, -900, 29.7))
    REVISA(s ~= nil, "sin presupuesto no contestó")
  end)
end)

PRUEBA_FIN()
