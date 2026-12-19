-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.2 (mejora 38): donde caes seguido.
--
-- Toxic (guerrero 38, solo) cayó 20 veces el 11/12 y 24 el 13/12, varias en los mismos lugares. El mapa ya marcaba
-- dónde caíste hoy (Alfa_Mundo/Rastro.lua, capa «Dónde caíste hoy»), pero lo olvidaba al día siguiente. Ahora las
-- caídas se guardan 7 días aparte (el mapa de hoy sigue igual) y, si el camino de la flecha pasa cerca de un lugar
-- donde caíste 2 veces o más, el recuadro lo dice en una línea: «Aquí caíste 3 veces». Se cuenta cuántas caídas fueron
-- donde ya habías caído (el KPI).
-- Con el código de antes no se guarda nada al cambiar de día ni sale la línea: falla.
PRUEBA_AREA("1.8.2 donde caes")
JUGADOR({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = 38,
  vuelos = { 2, 4, 5, 6, 7, 8, 12, 14, 16, 19, 26, 27, 28, 32, 37, 80 },
  piedra = { c = 0, wx = -3809, wy = -829, nombre = "Mesón Aguahonda" } })
FIEL_POSICION(0, -3795, -836)
ENTRAR_FIEL({ asentado = true })
FIEL_POSICION(0, -3795, -836)
local N = AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")
local Ra = Mu.Rastro
local Rs = NS_OF("Alfa_Rutas").Rastreador
local V = N.Viaje
-- 1.8.5: dos caídas en el mismo paso de la guía son otra línea del recuadro (prueba_185_muertes); aquí, solo el lugar.
local Mu185 = NS_OF("Alfa_Rutas").Muertes
if Mu185 then Mu185.VECES = 1e9 end

local function caer(c, x, y)
  FIEL_POSICION(c, x, y)
  TIEMPO(0.2)
  FIRE_EVENT("PLAYER_DEAD")
  TIEMPO(0.2)
  FIRE_EVENT("PLAYER_ALIVE")
  FIRE_EVENT("PLAYER_UNGHOST")
end
local function otroDia(dias)
  local d = N.DatosPersonaje("mundo")
  if d.rastro then d.rastro.dia = "2001-01-01" end
  -- lo de la semana, más viejo
  local s = d.caidasSemana
  for _, p in ipairs(s and s.l or {}) do p[4] = p[4] - (dias or 1) * 86400 end
  FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
  RUN_TIMERS(1)
end
-- El camino que publica la flecha (el contrato de N.Viaje.CaminoFlecha: puntos del mundo, x norte, y oeste).
local camino
local cf, cv = V.CaminoFlecha, V.CaminoVersion
V.CaminoFlecha = function() return camino or cf() end
V.CaminoVersion = function() return camino and camino.version or cv() end
local ver = 1000
local function ponerCamino(pts, sigue)
  ver = ver + 1
  camino = { version = ver, c = 0, pts = pts, sigue = sigue or 1, fuente = "senderos", estado = "camino" }
end

PASO("las caídas de ayer siguen: el mapa de hoy empieza limpio, pero la semana las guarda", function()
  local d = N.DatosPersonaje("mundo")
  d.caidasSemana = nil
  caer(0, -3600, -900)
  caer(0, -3610, -905)
  REVISA(#Ra.Caidas() == 2, "el mapa de hoy no anotó las dos caídas (" .. #Ra.Caidas() .. ")")
  otroDia(1)
  REVISA(#Ra.Caidas() == 0, "el mapa de hoy no empezó limpio")
  REVISA(type(Ra.CaidasSemana) == "function", "las caídas no se guardan fuera del día (falta Ra.CaidasSemana)")
  if type(Ra.CaidasSemana) ~= "function" then return end
  REVISA(#Ra.CaidasSemana() == 2, "al cambiar de día se perdieron las caídas de ayer (" .. #Ra.CaidasSemana() .. ")")
end)

PASO("más de 7 días: se olvidan", function()
  if type(Ra.CaidasSemana) ~= "function" then return REVISA(false, "falta Ra.CaidasSemana") end
  otroDia(7)
  REVISA(#Ra.CaidasSemana() == 0, "las caídas de hace 8 días siguen (" .. #Ra.CaidasSemana() .. ")")
end)

PASO("el camino pasa por donde caíste 3 veces: una línea en el recuadro", function()
  if type(Ra.CaidasSemana) ~= "function" then return REVISA(false, "falta Ra.CaidasSemana") end
  caer(0, -3600, -900)
  caer(0, -3620, -895)
  otroDia(1)
  caer(0, -3605, -910)
  FIEL_POSICION(0, -3795, -836)
  TIEMPO(0.2)
  local l = Ra.LugaresDeCaida()
  REVISA(#l == 1 and l[1].n == 3, "las 3 caídas no salen como un solo lugar: " .. #l .. " lugares")
  -- del muelle hacia el norte, pasando a 20 yd del lugar
  ponerCamino({ -3795, -836, -3700, -880, -3610, -880, -3500, -880 })
  local d = Rs.AvisoDeAhora()
  if not REVISA(d and d.titulo, "el recuadro no dice nada del lugar donde caíste") then return end
  print("   " .. tostring(d.titulo))
  REVISA(d.titulo == "En tu camino caíste 3 veces", "dice: " .. tostring(d.titulo))
  REVISA(d.texto == nil and d.ahora == nil, "no es una línea (lleva texto o va arriba como pregunta)")
  -- ya junto al lugar: «Aquí»
  FIEL_POSICION(0, -3612, -890)
  TIEMPO(0.2)
  ponerCamino({ -3612, -890, -3500, -880 })
  d = Rs.AvisoDeAhora()
  REVISA(d and d.titulo == "Aquí caíste 3 veces", "junto al lugar dice: " .. tostring(d and d.titulo))
  -- la X la calla para ese lugar
  if d and d.cerrar then d.cerrar() end
  d = Rs.AvisoDeAhora()
  REVISA(not (d and d.titulo and d.titulo:find("caíste", 1, true)), "después de cerrarla vuelve a salir")
  if Rs.OlvidarCerradas then Rs.OlvidarCerradas() end
end)

PASO("un camino que no pasa por ahí, o una sola caída: nada", function()
  if type(Ra.CaidasSemana) ~= "function" then return REVISA(false, "falta Ra.CaidasSemana") end
  FIEL_POSICION(0, -3795, -836)
  TIEMPO(0.2)
  ponerCamino({ -3795, -836, -3795, -600, -3700, -500 })
  local d = Rs.AvisoDeAhora()
  REVISA(not (d and d.titulo and d.titulo:find("caíste", 1, true)), "avisa con un camino que no pasa por ahí: " .. tostring(d and d.titulo))
  -- ya pasaste el lugar (la flecha va en el último tramo)
  ponerCamino({ -3795, -836, -3610, -880, -3400, -880, -3300, -880 }, 4)
  d = Rs.AvisoDeAhora()
  REVISA(not (d and d.titulo and d.titulo:find("caíste", 1, true)), "avisa de un lugar que ya quedó atrás")
  caer(0, -3000, -500)
  ponerCamino({ -3100, -500, -2900, -500 })
  d = Rs.AvisoDeAhora()
  REVISA(not (d and d.titulo and d.titulo:find("caíste", 1, true)), "avisa con una sola caída")
end)

PASO("el KPI: caídas donde ya habías caído", function()
  local s = N.DatosPersonaje("mundo").caidasSemana
  REVISA(s and s.n == 6 and s.rep == 3, "no cuenta las caídas repetidas: " .. tostring(s and s.n) .. " caídas, " .. tostring(s and s.rep) .. " repetidas")
  -- y pesa poco
  local bytes = 0
  for _, p in ipairs(s and s.l or {}) do bytes = bytes + 40 end
  REVISA(bytes < 2000, "la semana pesa de más")
end)

V.CaminoFlecha, V.CaminoVersion = cf, cv
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
