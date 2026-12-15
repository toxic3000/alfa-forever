-- banco: BANCO_RECARGA=2
-- Prueba de la 1.7.9 (errores, mejora 14): «Tu camino de hoy» no se borra a medianoche jugando.
--
-- Rastro.lua comparaba la fecha en cada revisión (cada 5 s): jugando de noche, a las 00:00 se borraba todo el
-- camino a media sesión. Ahora el día del rastro es el de tu sesión: empieza de nuevo al entrar al juego si es
-- de otro día o tras 4 h sin moverte; un /reload no lo borra.
--   vuelta 1  23:58: caminas; pasa la medianoche; sigues caminando: nada se pierde
--   vuelta 2  un /reload a las 00:05: el camino sigue; luego entras otro día: empieza de nuevo
PRUEBA_AREA("1.7.9 errores: tu camino de hoy a medianoche")
local VUELTA = tonumber(rawget(_G, "BANCO_FASE_RECARGA")) or 1
-- El reloj de la prueba: fecha local fingida.
local BASE = os.time({ year = 2026, month = 12, day = 14, hour = 23, min = 58, sec = 0 })
local corre = 0
local date0, time0 = date, time
date = function(f, t) return date0(f, t or (BASE + corre)) end
time = function(t) if t then return time0(t) end return BASE + corre end
local x, y = 1000, 2000
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")
local Ra = Mu.Rastro
Mu.MiMundo = function() return 0, x, y end
local function caminar(pasos)
  for _ = 1, pasos do
    x = x + 40
    corre = corre + 6
    Ra.Anotar()
  end
end

if VUELTA == 1 then
  PASO("vuelta 1: caminas antes y después de la medianoche y el camino sigue entero", function()
    Ra.Olvidar()
    caminar(10) -- 23:58 -> 23:59
    local antes = Ra.Puntos()
    REVISA(antes == 10, "la escena no anotó 10 puntos: " .. antes)
    corre = corre + 120 -- pasa la medianoche
    caminar(5)
    print("PRUEBA: puntos tras la medianoche: " .. Ra.Puntos() .. " (" .. date("%H:%M") .. ")")
    REVISA(Ra.Puntos() == 15, "a medianoche se borró el camino de la sesión: quedan " .. Ra.Puntos() .. " de 15")
  end)
  PRUEBA_FIN("1.7.9 camino de hoy (vuelta 1)")
  return
end

PASO("vuelta 2: un /reload pasada la medianoche no borra el camino", function()
  corre = 7 * 60
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, true)
  print("PRUEBA: puntos tras el /reload: " .. Ra.Puntos())
  REVISA(Ra.Puntos() >= 15, "el /reload borró el camino: quedan " .. Ra.Puntos())
end)

PASO("entrar al juego otro día empieza un camino nuevo", function()
  corre = 10 * 3600 -- (al día siguiente, de mañana)
  FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
  REVISA(Ra.Puntos() == 0, "entraste otro día y siguió el camino de ayer: " .. Ra.Puntos())
  caminar(3)
  REVISA(Ra.Puntos() == 3, "el camino nuevo no anotó")
end)

PASO("sin salir, tras 4 h quieto y con otra fecha, empieza de nuevo", function()
  corre = corre + 20 * 3600 -- (otro día, sin moverte)
  caminar(1)
  REVISA(Ra.Puntos() == 1, "tras un día entero quieto se juntaron dos días: " .. Ra.Puntos())
end)

date, time = date0, time0
PRUEBA_FIN("1.7.9 camino de hoy")
