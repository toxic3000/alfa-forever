-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.5 (recuadro, mejora 1): «¡Lista para entregar!» es una línea del recuadro cuando lo ves.
--
-- Toxic, 12 al 19/12: el aviso «¡Lista para entregar!» solo se tocó 1 de 4 veces; las otras 3 se fue solo. Con el
-- recuadro a la vista ya es el lugar donde miras: la misión lista pasa a ser su línea de sugerencia («X está lista ·
-- Llévame a entregarla»), una sola, que se queda hasta que la entregas y se va con su X. Con el recuadro plegado o
-- escondido, el aviso sale como siempre (nadie se queda sin saberlo).
--   L1  recuadro a la vista: 0 avisos y una línea con «Llévame a entregarla» (antes: 1 aviso que se iba solo)
--   L2  recuadro plegado: el aviso sale como antes
--   L3  la línea se queda mientras la misión siga lista, y se va al entregarla
--   L4  la X la quita, y otra misión lista la trae de nuevo
dofile("tools/banco/ruta170.lua")
PRUEBA_AREA("1.8.5 lista como línea")
local T = R170
T.Poner({ 322, 691, 642 })
local N = T.Entrar()
local Ru, K = T.Ru, N.Kit
local Rs, La = Ru.Rastreador, Ru.ListaAviso
Rs.Mostrar()
-- (la guía no entrega estas: son «tomadas por tu cuenta»)
AlfaRuta.EsDeMiRuta = function() return false end
Ru.Lineas = Ru.Lineas -- (con el código de antes no existe: la escena lo dice)

local function conAvisos(fn)
  local avisos = {}
  local av, pl = K.Aviso, K.PorLya
  K.Aviso = function(o) avisos[#avisos + 1] = o return nil end
  K.PorLya = function() return false end
  local ok, e = pcall(fn)
  K.Aviso, K.PorLya = av, pl
  if not ok then error(e, 0) end
  return avisos
end
local function listas(av)
  local n = 0
  for _, a in ipairs(av) do if tostring(a.titulo):find("Lista para entregar", 1, true) or tostring(a.titulo):find("listas para entregar", 1, true) then n = n + 1 end end
  return n
end
local function pintar() Rs.Pintar() RUN_TIMERS(1) end
local function linea()
  local d = Rs.AvisoDeAhora()
  return d and tostring(d.titulo) or nil, d
end

TIEMPO(10) -- pasado el rato de entrar (solo se aprende)
La.Revisar()

PASO("L1: con el recuadro a la vista, la misión lista es una línea y no un aviso", function()
  REVISA(Ru.Lineas and La.ALaVista, "no existe Rutas/Lineas.lua")
  local av = conAvisos(function() T.Terminar(691) RUN_TIMERS(3) end)
  local t, d = linea()
  print("   avisos: " .. listas(av) .. " · línea: " .. tostring(t))
  REVISA(listas(av) == 0, "salió el aviso «¡Lista para entregar!» con el recuadro a la vista")
  REVISA(t and t:find("está lista", 1, true), "el recuadro no dice que está lista: " .. tostring(t))
  REVISA(d and d.uno and d.uno[1] == "Llévame a entregarla", "la línea no trae «Llévame a entregarla»")
  REVISA(d and not d.texto and not d.ahora, "no es una sola línea")
end)

PASO("L2: con el recuadro plegado, el aviso sale como antes", function()
  if not Ru.Lineas then return end
  Rs.Plegar(true) pintar()
  local av = conAvisos(function() T.Terminar(642) RUN_TIMERS(3) end)
  Rs.Plegar(false) pintar()
  REVISA(listas(av) == 1, "plegado, el aviso no salió (" .. listas(av) .. ")")
end)

PASO("L3: se queda mientras siga lista y se va al entregarla", function()
  if not Ru.Lineas then return end
  Ru.Lineas.Olvidar()
  local av = conAvisos(function() T.Entregar(642) T.Entregar(691) RUN_TIMERS(3) end)
  local t = linea()
  REVISA(not (t and t:find("está lista", 1, true)), "después de entregar sigue diciendo «está lista»: " .. tostring(t))
end)

PASO("L4: la X la quita, y otra misión lista la trae de nuevo", function()
  if not Ru.Lineas then return end
  T.Poner({ 322, 691, 642 }) T.Diario() RUN_TIMERS(3)
  conAvisos(function() T.Terminar(322) RUN_TIMERS(3) end)
  local t, d = linea()
  if not REVISA(t and t:find("está lista", 1, true), "no hay línea que cerrar: " .. tostring(t)) then return end
  d.cerrar()
  local t2 = linea()
  REVISA(not (t2 and t2:find("está lista", 1, true)), "la X no la quitó")
  conAvisos(function() T.Terminar(642) RUN_TIMERS(3) end)
  local t3 = linea()
  REVISA(t3 and t3:find("lista", 1, true), "otra misión lista no la trajo de nuevo: " .. tostring(t3))
end)

PRUEBA_FIN()
