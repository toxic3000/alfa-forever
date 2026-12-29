-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.5 (punto 9): una sola regla para la línea de sugerencia del recuadro.
--
-- Varias cosas quieren decir algo en el mismo renglón (el paso que se alarga, lo de al lado, algo de camino, vender, ir
-- lento). Antes salía la que estuviera primero en el código del recuadro o la que llegó antes, sin tope, también en la
-- pelea, y al recargar volvía lo que habías cerrado. Ahora una regla (Lineas.lua, Ln.REGLA) dice cuál gana.
dofile("tools/banco/ruta170.lua")
PRUEBA_AREA("1.9.5 la línea del recuadro")
local T = R170
local candado = false
InCombatLockdown = function() return candado end
local N = T.Entrar()
local Ru = T.Ru
local Rs, Ln = Ru.Rastreador, Ru.Lineas
Rs.Mostrar()
N.Datos("comodidades").teclaPasoRespuesta = "no"
Rs.PASO_LEJOS = 1e9
AlfaRecoleccion = nil
AlfaRuta.LlevameMision(642) -- con una misión elegida solo sale lo que va con ella
T.Correr()
local function pintar() Rs.Pintar() RUN_TIMERS(1) end
local function seVe(t) pintar() return T.Dice(T.Recuadro(), t) ~= nil end
local function poner(clase, titulo, clave) Ln.Poner(clase, { titulo = titulo, clave = clave, uno = { "Hazlo", function() end } }, function() return true end) end

PASO("cinco cosas piden la línea: sale una, la que más importa, sin importar cuál llegó antes", function()
  Ln.Olvidar()
  poner("ritmo", "Vas lento") poner("lista", "Una lista") poner("camino", "Algo de camino") poner("vender", "Toca vender") poner("alarga", "Se alarga")
  REVISA(seVe("Se alarga"), "no ganó el paso que se alarga")
  for _, t in ipairs({ "Toca vender", "Algo de camino", "Una lista", "Vas lento" }) do REVISA(not T.Dice(T.Recuadro(), t), "salieron dos a la vez: " .. t) end
  local orden = {}
  for _, t in ipairs({ "alarga", "vender", "camino", "lista", "ritmo" }) do
    orden[#orden + 1] = tostring((Rs.AvisoDeAhora() or {}).titulo)
    Ln.Quitar(t)
  end
  print("   " .. table.concat(orden, " > "))
  REVISA(table.concat(orden, ">") == "Se alarga>Toca vender>Algo de camino>Una lista>Vas lento", "el orden no es el de la regla")
end)

PASO("en la pelea no sale ninguna; al terminar, vuelve", function()
  Ln.Olvidar()
  poner("vender", "Toca vender")
  REVISA(seVe("Toca vender"), "no salió antes de la pelea")
  candado = true FIRE_EVENT("PLAYER_REGEN_DISABLED") RUN_TIMERS(1)
  REVISA(not T.Dice(T.Recuadro(), "Toca vender"), "en plena pelea la línea sigue ahí")
  poner("alarga", "Se alarga")
  REVISA(not seVe("Se alarga"), "en plena pelea salió otra")
  candado = false FIRE_EVENT("PLAYER_REGEN_ENABLED") RUN_TIMERS(1)
  REVISA(seVe("Se alarga"), "terminó la pelea y no volvió")
end)

PASO("la X la calla un buen rato, aunque vuelva a pasar o recargues; lo de otra cosa sí sale", function()
  Ln.Olvidar()
  poner("camino", "Entregar en Refugio", "camino:1")
  pintar()
  local b = Rs.Piezas().aviso
  REVISA(b.Cerrar:IsVisible(), "la línea no trae su X")
  b.Cerrar:Click()
  REVISA(not seVe("Entregar en Refugio"), "la X no la quitó")
  poner("camino", "Entregar en Refugio", "camino:1")
  REVISA(not seVe("Entregar en Refugio"), "cerrada, volvió enseguida")
  poner("camino", "Tomar en Sepulcro", "camino:2")
  REVISA(not seVe("Tomar en Sepulcro"), "acabas de decir que no y ofrece otra igual enseguida")
  TIEMPO(1300)
  REVISA(seVe("Tomar en Sepulcro"), "pasado el rato, lo de otro lugar no sale")
  poner("camino", "Entregar en Refugio", "camino:1")
  REVISA(not seVe("Entregar en Refugio"), "la que cerraste volvió a los 20 minutos")
  local c = Ru.Personaje().lineasCerradas
  REVISA(c and c["camino:1"], "no se guarda con tu personaje: al recargar volvería")
end)

PASO("la ayuda de la X dice lo que de verdad hace", function()
  Ln.Olvidar()
  poner("camino", "Entregar en Refugio", "camino:1")
  pintar()
  local x = Rs.Piezas().aviso.Cerrar
  local dijo = {}
  local K = N.Kit
  local info = K.MostrarInfo
  K.MostrarInfo = function(m, a, b) dijo = { tostring(a), tostring(b) } end
  FIRE(x, "OnEnter")
  TIEMPO(3) -- (en el recuadro el globo espera a que el raton se quede)
  FIRE(x, "OnLeave")
  K.MostrarInfo = info
  local t = table.concat(dijo, " / ")
  print("   " .. t)
  REVISA(t:find((Ln.CALLA / 3600) .. " horas", 1, true) and not t:find("sesión", 1, true), "la X dice otra cosa: " .. t)
end)

PASO("hay tope por sesión: lo que Alfa ofrece no se vuelve un goteo, y lo tuyo sigue saliendo", function()
  Ln.Olvidar()
  local n = 0
  for i = 1, 30 do
    poner("vender", "Vender " .. i, "vender:" .. i)
    local d = Rs.AvisoDeAhora()
    if d and d.titulo == "Vender " .. i then n = n + 1 end
  end
  print("   de 30 veces, salió " .. n)
  REVISA(n >= 1 and n <= 5, "ofreció vender " .. n .. " veces en la sesión")
  REVISA(not Ln.Puede("vender", "vender:99") and Ln.Puede("camino", "camino:99"), "Ln.Puede no dice la verdad")
  poner("lista", "Una lista")
  REVISA(seVe("Una lista"), "con el tope lleno ya no dice lo tuyo")
end)

PASO("en «Tu ruta» solo lo que va con ella", function()
  Ln.Olvidar()
  REVISA(Ln.Elegir({ ruta = true }) == nil, "la escena ya traía algo")
  poner("lista", "Una lista") poner("camino", "Algo de camino")
  REVISA((Ln.Elegir({ ruta = true }) or {}).titulo == "Algo de camino", "en la ruta no salió lo de camino")
  Ln.Quitar("camino")
  REVISA(Ln.Elegir({ ruta = true }) == nil, "en la ruta salió lo que no va con ella")
end)

Ln.Olvidar()
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
