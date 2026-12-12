-- Prueba de la 1.5.0 (paquete 5): la navegación sin el motor.
--
-- Toxic: «Alfa independiente: sin Polestar». La flecha, el destino, la ruta,
-- los horarios y los avisos de transporte son de Alfa (motor/Alfa/Viaje y
-- motor/Alfa/Nav) aunque el motor siga cargado en el banco. Se revisa:
--   1. el puente ya no le pide nada al Nav del motor para navegar (ni su
--      muestra, ni su caminata, ni sus horarios, ni sus nombres);
--   2. el destino es de Alfa: la guía, lo puesto a mano y lo sostenido, en
--      capas; lo que el código del motor le pide a su Nav va a N.Viaje;
--   3. los pueblos de la otra facción en el camino: el aviso, una vez;
--   4. los horarios propios (lo medido en el muelle sobre el período): la
--      cuenta, la llegada, a bordo y el renglón «Sale en 1:20»;
--   5. los elevadores: con tu destino en otro piso, la flecha va al elevador
--      y dice arriba o abajo; el piso del destino (no se llega desde abajo);
--   6. los viajes «follow» (seguir a alguien) no terminan al llegar;
--   7. los avisos de transporte: su tarjeta propia y el aviso en el muelle;
--   8. los horarios de la manada con lo de Alfa (versión 2; la del motor no se lee);
--   9. lo que el personaje ya sabía (sus vuelos) se lee de lo guardado;
--  10. la cuenta de una misión con tiempo en la flecha (del juego);
--  11. buscar otro camino a pie no deja basura (las mismas tablas);
--  12. /alfa way y /alfa arrow sin el motor; 13. el ratón sigue siendo del jugador.
PRUEBA_AREA("1.5.0 flecha sin motor")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local B = AlfaBase
local V = N.Viaje
local P = V and V._p
local S = P and P.S
local Cl = B.Cliente
local Arrow = V and V.Flecha and V.Flecha()

PASO("1. el puente no navega con el motor", function()
  for _, k in ipairs({ "MuestraDirecta", "PisoDelMotor", "MotorCaminaA", "HorariosDelMotor", "TransporteDelMotor", "LugarDelMotor" }) do
    REVISA(rawget(B, k) == nil, "el puente todavía le pide al motor: AlfaBase." .. k)
  end
  REVISA(type(V.Guia) == "function" and type(V.PonerGuia) == "function", "falta la guía en capas de N.Viaje (V.Guia, V.PonerGuia)")
  REVISA(type(V.AlRepaso) == "function", "falta el repaso de cada segundo de N.Viaje (V.AlRepaso)")
  REVISA(V.Avisos and V.Avisos.Revisar, "faltan los avisos de transporte propios (V.Avisos)")
end)

-- Sin la navegación propia (el código de antes) no hay nada más que revisar: se dice y se termina.
if not (V and V.PonerGuia and V.AlRepaso and V.Avisos and S and S.PuebloEnemigo) then
  PRUEBA_FIN("150_flecha")
  return
end


PASO("2. el destino de Alfa, en capas; el motor le pide a N.Viaje", function()
  P.OlvidarDestino()
  local guia = { map = 1411, x = 30, y = 30, label = "Paso de la guía", kind = "goto", stepIndex = 3, goalIndex = 1 }
  B.Emitir("WAYPOINT_CHANGED", guia)
  REVISA(V.DestinoActual() == guia, "el punto de la guía no llegó a la flecha")
  local mio = V.Destino(1411, 40, 40, "A mano")
  REVISA(V.DestinoActual() == mio and V.DestinoPropio(), "lo puesto a mano no quedó encima de la guía")
  -- La guía cambia de punto debajo: lo puesto a mano sigue.
  local guia2 = { map = 1411, x = 31, y = 31, label = "Otro punto", kind = "goto", stepIndex = 3, goalIndex = 2 }
  B.Emitir("WAYPOINT_CHANGED", guia2)
  REVISA(V.DestinoActual() == mio, "el punto nuevo de la guía pisó lo puesto a mano")
  -- Otro paso y hace más de 2 minutos que no te acercas: lo puesto a mano se suelta (1.5.5, NAV6).
  NOW = NOW + 200
  B.Emitir("ALFA_GUIA_PASO", 4, "paso")
  REVISA(V.DestinoActual() == guia2, "al cambiar de paso no volvió a la guía: " .. tostring(V.DestinoActual() and V.DestinoActual().label))
  -- Retenido: sigue aunque cambie el paso.
  local ret = V.Destino(1411, 41, 41, "Retenido", { retener = true })
  NOW = NOW + 200
  B.Emitir("ALFA_GUIA_PASO", 5, "paso")
  REVISA(V.DestinoActual() == ret, "lo retenido se soltó al cambiar de paso")
  -- Borrar: la guía queda apartada hasta que diga otro punto.
  V.Borrar()
  REVISA(V.DestinoActual() == nil, "tras borrar, la guía volvió sola")
  B.Emitir("WAYPOINT_CHANGED", guia)
  REVISA(V.DestinoActual() == guia, "un punto nuevo de la guía no volvió tras borrar")
  -- Sostener: encima de todo.
  local sos = V.Sostener(1411, 10, 10, "Tu cuerpo")
  V.Destino(1411, 50, 50, "Debajo")
  REVISA(V.DestinoActual() == sos and V.Retenido(), "lo sostenido no quedó encima")
  V.DejarDeSostener()
  REVISA(V.DestinoActual() ~= sos, "al dejar de sostener no volvió lo de abajo")
  -- Lo que el código del motor le pide a su Nav va a N.Viaje.
  local Nav = A.Nav
  if Nav and Nav.SetTarget then
    local t = Nav.SetTarget(1411, 60, 60, "Desde el motor")
    REVISA(t and V.DestinoActual() == t and Nav.GetTarget() == t, "Nav.SetTarget del motor no fue al destino de Alfa")
  end
  V.Soltar()
  P.OlvidarDestino()
end)

PASO("3. un pueblo de la otra facción en el camino", function()
  local red = P.Red()
  REVISA(red and red.lista, "no está la red de viaje")
  if not red then return end
  local alianza
  for _, n in ipairs(red.lista) do if n.faccion == 1 and n.c == 0 then alianza = n break end end
  REVISA(alianza, "no hay un maestro de vuelo de la Alianza en la red")
  if not alianza then return end
  CON(P, { Faccion = function() return 2 end }, function()
    local leg = { kind = "walk", from = { c = 0, wx = alianza.wx - 200, wy = alianza.wy }, to = { c = 0, wx = alianza.wx + 200, wy = alianza.wy + 50 } }
    local aviso = S.PuebloEnemigo(leg)
    REVISA(type(aviso) == "string" and aviso ~= "", "la caminata por un pueblo de la Alianza no avisa")
    local lejos = { kind = "walk", from = { c = 0, wx = alianza.wx + 2000, wy = alianza.wy }, to = { c = 0, wx = alianza.wx + 3000, wy = alianza.wy } }
    REVISA(S.PuebloEnemigo(lejos) == nil, "avisa de un pueblo que queda lejos del camino")
    -- La flecha lo toma una sola vez por tramo.
    local antes = { S.legs, S.ci, S.version, S.avisoDicho }
    leg.aviso = aviso
    S.legs, S.ci, S.version = { leg }, 1, S.version + 1
    REVISA(S.TakeWarning() == aviso, "la flecha no recibe el aviso al empezar la caminata")
    REVISA(S.TakeWarning() == nil, "el aviso se repite en el mismo tramo")
    S.legs, S.ci, S.version, S.avisoDicho = antes[1], antes[2], antes[3], antes[4]
  end)
  CON(P, { Faccion = function() return 1 end }, function()
    local leg = { kind = "walk", from = { c = 0, wx = alianza.wx - 200, wy = alianza.wy }, to = { c = 0, wx = alianza.wx + 200, wy = alianza.wy } }
    REVISA(S.PuebloEnemigo(leg) == nil, "un pueblo de tu facción sale como enemigo")
  end)
end)

PASO("4. los horarios propios: la cuenta, la llegada, a bordo", function()
  local X = V.Horarios()
  local red = P.Red()
  local t = red and red.transportes[1]
  REVISA(t, "no hay transportes en la red")
  if not t then return end
  local d = P.Cuenta()
  local guardado = d.barcos[t.id]
  d.barcos[t.id] = nil
  local ahora = X.Now()
  local espera, _, medido = X.NextDeparture("boat", { id = t.id, propio = t.id }, ahora, "a")
  REVISA(not medido and math.abs(espera - t.periodo / 2) < 0.01, "sin medir no da la espera promedio (medio período)")
  REVISA(X.Caption("boat", { id = t.id }, ahora, "a") == nil, "sin medir sale una cuenta inventada")
  -- Medido: salió hace 10 s (la próxima es una vuelta menos 10 s).
  V.Anotar("barco", { id = t.id, lado = "a", salida = ahora - 10, viaje = 200 })
  espera, _, medido = X.NextDeparture("boat", { id = t.id }, ahora, "a")
  REVISA(medido and math.abs(espera - (t.periodo - 10)) < 1, "con la salida medida no cuenta bien: " .. tostring(espera))
  local llega, sale = X.NextArrival("boat", { id = t.id }, ahora, "a")
  REVISA(llega and sale and llega < sale, "la llegada no va antes de la salida")
  local cap = X.Caption("boat", { id = t.id }, ahora, "a")
  REVISA(type(cap) == "string" and cap:find("%d+:%d%d"), "el renglón del horario no dice la cuenta: " .. tostring(cap))
  -- Otro reino: lo medido allá no vale aquí.
  CON(_G, { GetRealmName = function() return "OtroReino" end }, function()
    local _, _, m2 = X.NextDeparture("boat", { id = t.id }, ahora, "a")
    REVISA(not m2, "lo medido en otro reino cuenta aquí")
  end)
  -- A bordo: cuánto falta.
  local antes = { S.legs, S.ci, S.abordo, S.abordoEn, S.salioEn }
  -- (1.5.1: el viaje cuenta desde que el barco salió del muelle: S.salioEn)
  S.legs, S.ci, S.abordo, S.abordoEn, S.salioEn = { { kind = "boat", transport = { id = t.id }, to = { name = "Muelle" }, seconds = 300, viaje = 200 } }, 1, true, P.Ahora() - 80, P.Ahora() - 50
  local r = X.Riding()
  REVISA(r and r.kind == "boat" and math.abs(r.arriveIn - 150) < 1 and r.dock == "Muelle", "a bordo no dice cuánto falta")
  S.legs, S.ci, S.abordo, S.abordoEn, S.salioEn = antes[1], antes[2], antes[3], antes[4], antes[5]
  d.barcos[t.id] = guardado
  P.version = (P.version or 0) + 1
  P.Olvidar()
end)

PASO("5. los elevadores y el piso del destino", function()
  local red = P.Red()
  local e
  for _, x in ipairs(red and red.elevadores or {}) do if x.c == 1 and x.arriba - x.abajo > 50 then e = x break end end
  REVISA(e, "la red no trae los elevadores (Cima del Trueno)")
  if not e then return end
  local z = e.abajo
  local meta = { label = "Arriba", map = 1, x = 0, y = 0 }
  CON(V, { DestinoActual = function() return meta end, MundoDestino = function() return 1, e.wx + 60, e.wy + 30, e.arriba + 2 end,
    Altura = function() return z end }, function()
    CON(Cl, { PosicionJugador = function() return 1, e.wx + 20, e.wy end, EnInstancia = function() return false end, EnVuelo = function() return false end }, function()
      local st, d, _, dn, dw = V.Muestra()
      REVISA(st == "travel", "con el destino arriba la flecha no guía: " .. tostring(st))
      REVISA(V.Piso() == "up", "no dice que hay que subir: " .. tostring(V.Piso()))
      REVISA(dn and math.abs(dn - (-20)) < 1 and math.abs(dw) < 1, "la flecha no va al elevador")
      -- Ya arriba: derecho al destino.
      z = e.arriba
      st = V.Muestra()
      REVISA(V.Piso() == nil, "arriba sigue diciendo que subas")
    end)
  end)
  -- El piso del destino: justo encima no se llega.
  local llegadas = 0
  local h = B.Escuchar("NAV_ARRIVED", function() llegadas = llegadas + 1 end)
  local meta2 = { label = "Piso de arriba", map = 1, x = 0, y = 0, r = 8 }
  CON(V, { DestinoActual = function() return meta2 end, MundoDestino = function() return 1, 500, 500, 40 end, Altura = function() return 10 end }, function()
    CON(Cl, { PosicionJugador = function() return 1, 502, 500 end, EnInstancia = function() return false end, EnVuelo = function() return false end }, function()
      local st = V.Muestra()
      REVISA(st == "travel" and V.Piso() == "up" and llegadas == 0, "un piso abajo del destino ya cuenta como llegar: " .. tostring(st))
    end)
  end)
  B.Soltar(h)
end)

PASO("6. un viaje «follow» no termina al llegar", function()
  P.OlvidarDestino()
  local t = V.Destino(1411, 20, 20, "Ana")
  local v = V.Empezar(t, "Ana", "La Jauría", "follow")
  REVISA(v and v.ends == "follow", "el viaje no quedó como «follow»")
  B.Emitir("NAV_ARRIVED", t)
  RUN_TIMERS(1)
  REVISA(V.ViajeActual() == v, "seguir a alguien terminó al llegar")
  local t2 = V.Destino(1411, 21, 21, "Herrero")
  local v2 = V.Empezar(t2, "Herrero", "Servicio")
  B.Emitir("NAV_ARRIVED", t2)
  RUN_TIMERS(1)
  REVISA(V.ViajeActual() == nil and not V.DestinoPropio(), "un viaje a un lugar no terminó al llegar")
  P.OlvidarDestino()
end)

PASO("7. los avisos de transporte: su tarjeta y el muelle", function()
  local Av = V.Avisos
  CON(B, { Ajuste = function(r) if r == "bienvenida.anuncios" then return false end return B.AjusteDeFabrica and B.AjusteDeFabrica(r) end }, function()
    Av.Muestra("boat", "Isla Theramore")
  end)
  local f = rawget(_G, "AlfaAlert")
  REVISA(f and f:IsShown(), "sin los anuncios grandes no salió la tarjeta")
  if f then
    REVISA(f.Sobre and f.Titulo and f.Cuando and f.Huella and f.Insignia, "a la tarjeta le falta una pieza")
    REVISA((f.Titulo:GetText() or ""):find("Isla Theramore", 1, true), "la tarjeta no dice a dónde va el barco")
    f:Hide()
  end
  REVISA(Av.Toca(28, 30) and not Av.Toca(40, 30) and not Av.Toca(20, 30), "el momento del aviso no es el de siempre")
end)

PASO("8. los horarios de la manada con lo de Alfa", function()
  local Mu = NS_OF and NS_OF("Alfa_Mundo")
  local Ho = Mu and Mu.Horarios
  REVISA(Ho and Ho.VERSION == 2, "los horarios de la manada no son los de Alfa (versión 2)")
  if not Ho then return end
  REVISA(Ho.Leer({ "S", "1", "lift-freewind-post:1:2" }) == nil, "un mensaje con el formato del motor se leyó")
  REVISA(Ho.Leer({ "S", "2", "176231:a:1700000000:300" }) ~= nil, "un mensaje propio no se lee")
end)

PASO("9. los vuelos que ya conocías, de lo guardado", function()
  local d = P.Personaje()
  local antes = { d.delMotor, d.conocidos }
  d.delMotor, d.conocidos = nil, {}
  AlfaCharDB.flags = AlfaCharDB.flags or {}
  local viejo = AlfaCharDB.flags.taxi
  AlfaCharDB.flags.taxi = { [23] = true, [25] = true }
  CON(P, { Motor = function() error("le preguntó al motor") end }, function()
    P.HeredarDelMotor()
  end)
  REVISA(d.conocidos[23] and d.conocidos[25] and d.delMotor, "no leyó los vuelos que ya conocías de lo guardado")
  AlfaCharDB.flags.taxi = viejo
  d.delMotor, d.conocidos = antes[1], antes[2]
  P.version = (P.version or 0) + 1
end)

PASO("10. la cuenta de una misión con tiempo", function()
  REVISA(Arrow and Arrow.TextoTiempo, "falta la cuenta de las misiones con tiempo en la flecha")
  if not (Arrow and Arrow.TextoTiempo) then return end
  CON(_G, { GetQuestTimers = function() return 240, 90 end }, function()
    local t = Arrow.TextoTiempo()
    REVISA(type(t) == "string" and t:find("1:30", 1, true), "no dice lo que le queda a la que termina primero: " .. tostring(t))
  end)
  CON(_G, { GetQuestTimers = function() return nil end }, function()
    REVISA(Arrow.TextoTiempo() == nil, "sin misiones con tiempo sale una cuenta")
  end)
end)

PASO("11. otro camino a pie no deja basura", function()
  P.sincrono = true
  P.PrepararCaminos()
  P.sincrono = nil
  local buf = {}
  -- (1.5.0, Senderos: con el paquete del continente la búsqueda es un A* sobre celdas, en
  -- pedazos; se espera a que termine. La misma salida y llegada se reusan sin buscar.)
  for _ = 1, 200 do
    local pts, info = V.Camino(1, -405.3, -2645.3, -1051.4, -3653.8, buf)
    if pts or info ~= "preparando" then break end
    RUN_TIMERS(1)
  end
  local med = V.SenderosMedidas and V.SenderosMedidas()
  collectgarbage("collect")
  collectgarbage("stop")
  local a = collectgarbage("count")
  for i = 1, 30 do V.Camino(1, -405.3 + i * 0.1, -2645.3, -1051.4, -3653.8, buf) end
  local kb = collectgarbage("count") - a
  collectgarbage("restart")
  print(("CAMINO: 30 veces desde el mismo lugar, %.1f KB de basura"):format(kb))
  REVISA(#buf >= 4, "el camino no se escribió en la tabla dada")
  REVISA(kb < 40, ("30 caminos desde el mismo lugar dejaron %.0f KB de basura (tope 40)"):format(kb))
  -- Desde otros lugares: cada salida nueva es una búsqueda; cada una deja poco (tablas reusadas).
  local antes = med and med.buscadas or 0
  collectgarbage("collect")
  collectgarbage("stop")
  a = collectgarbage("count")
  for i = 1, 30 do
    for _ = 1, 50 do
      local pts, info = V.Camino(1, -405.3 + i, -2645.3, -1051.4, -3653.8, buf)
      if pts or info ~= "preparando" then break end
      RUN_TIMERS(1)
    end
  end
  kb = collectgarbage("count") - a
  collectgarbage("restart")
  local nuevas = med and (med.buscadas - antes) or 30
  print(("CAMINO: 30 lugares, %d búsquedas, %.1f KB de basura"):format(nuevas, kb))
  REVISA(kb < 40 + 100 * math.max(1, nuevas), ("%d búsquedas nuevas dejaron %.0f KB de basura (tope 100 KB cada una)"):format(nuevas, kb))
end)

PASO("12. /alfa way y /alfa arrow sin el motor", function()
  local leer = P.LeerPunto2
  REVISA(leer, "falta /alfa way propio")
  if not leer then return end
  local x, y, n = leer("45.5 30.2 Campamento")
  REVISA(x == 45.5 and y == 30.2 and n == "Campamento", "no lee «45.5 30.2 Campamento»")
  x, y = leer("45,5 30,2")
  REVISA(x == 45.5 and y == 30.2, "no lee la coma decimal en las dos")
  x, y = leer("45,30")
  REVISA(x == 45 and y == 30, "no lee «45,30»")
  REVISA(leer("45,5 30") == nil, "adivinó una coma decimal en una sola")
  REVISA(leer("150 20") == nil, "aceptó una coordenada de más de 100")
  P.OlvidarDestino()
  CON(Cl, { PosicionEnMapa = function() return 1411, 50, 50 end }, function()
    B.CorrerComando("way 12 34 Aquí")
  end)
  local t = V.DestinoActual()
  REVISA(t and t.map == 1411 and t.x == 12 and t.y == 34, "/alfa way no puso la flecha")
  B.CorrerComando("way")
  REVISA(V.DestinoActual() ~= t, "/alfa way sin nada no la quitó")
  P.OlvidarDestino()
end)

PASO("13. el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)


PRUEBA_FIN("150_flecha")
