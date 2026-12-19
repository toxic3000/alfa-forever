-- banco: BANCO_FIEL=1
-- 1.8.4 (extras 4, 5 y 6): tres cosas que Alfa le preguntaba al juego una y otra vez en el mismo cuadro (sesión corta: la hora del
-- servidor 1 079 veces, si el minimapa gira 270, tu velocidad 570 desde tres lugares). Ahora se pregunta una vez por cuadro.
--   KPI: llamadas al juego en 300 preguntas dentro de un mismo cuadro: GetServerTime de 300 a 1, GetCVar de 100 a 1, GetUnitSpeed de 400 a 1.
PRUEBA_AREA("1.8.4 una pregunta por cuadro")
BANCO_SIN_GUARDAR = false -- (el banco por omisión no guarda lo leído de bolsas ni de velocidad; aquí sí)
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local V = AlfaViaje
local cuenta = { hora = 0, cvar = 0, vel = 0 }
do
  local s0, c0, v0 = GetServerTime, GetCVar, GetUnitSpeed
  GetServerTime = function(...) cuenta.hora = cuenta.hora + 1 return s0 and s0(...) or 1700000000 end
  GetCVar = function(k, ...) if k == "rotateMinimap" then cuenta.cvar = cuenta.cvar + 1 end return c0 and c0(k, ...) end
  GetUnitSpeed = function(...) cuenta.vel = cuenta.vel + 1 return v0 and v0(...) or 7, 7 end
end
local t = 5000
GetTime = function() return t end -- (un cuadro fijo: nada avanza entre pregunta y pregunta)
local function otroCuadro() t = t + 0.02 end

PASO("la hora del servidor, una vez por cuadro", function()
  otroCuadro() cuenta.hora = 0
  local h
  for _ = 1, 300 do h = V._p.Servidor() end
  print("GetServerTime en 300 preguntas:", cuenta.hora)
  REVISA(cuenta.hora <= 1, "GetServerTime se llamó " .. cuenta.hora .. " veces en un mismo cuadro")
  REVISA(type(h) == "number" and h > 0, "la hora del servidor se perdió")
  otroCuadro() cuenta.hora = 0 V._p.Servidor()
  REVISA(cuenta.hora == 1, "en el cuadro siguiente se debía volver a preguntar")
end)

PASO("si el minimapa gira, una vez por cuadro", function()
  local Pn = NS_OF("Alfa_Mundo").Pines
  REVISA(Pn and Pn.VistaMinimapa, "falta Pn.VistaMinimapa")
  if not (Pn and Pn.VistaMinimapa) then return end
  otroCuadro() cuenta.cvar = 0
  for _ = 1, 100 do Pn.VistaMinimapa() end
  print("GetCVar(rotateMinimap) en 100 vistas:", cuenta.cvar)
  REVISA(cuenta.cvar <= 1, "GetCVar se llamó " .. cuenta.cvar .. " veces en un mismo cuadro")
end)

PASO("tu velocidad, una vez por cuadro y para todos", function()
  REVISA(V.LeerRapidez and V.Moviendote, "falta V.LeerRapidez / V.Moviendote")
  if not (V.LeerRapidez and V.Moviendote) then return end
  otroCuadro() cuenta.vel = 0
  for _ = 1, 100 do V.Moviendote() V.LeerRapidez() V.VelocidadAhora() end
  print("GetUnitSpeed en 300 preguntas:", cuenta.vel)
  REVISA(cuenta.vel <= 1, "GetUnitSpeed se llamó " .. cuenta.vel .. " veces en un mismo cuadro")
end)
PRUEBA_FIN()
