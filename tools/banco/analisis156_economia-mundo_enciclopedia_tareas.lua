-- Análisis 1.5.6 (economia-mundo, Enciclopedia): qué tarea de la preparación (Base.lua M.Tarea)
-- gasta más tiempo y memoria al abrirla la primera vez. Solo mide.
--   ALFA_DIST=dist156-economia-mundo BANCO_FIEL=1 python -I tools/escena.py analisis156_economia-mundo_enciclopedia_tareas.lua
PRUEBA_AREA("analisis 1.5.6 tareas")
PRUEBA_ENTRAR()
local clock = PERFIL_RELOJ or os.clock
local E = NS_OF("Alfa_Enciclopedia")
local cuenta, orden = {}, {}
local antes = E.Tarea
E.Tarea = function(nombre, paso, fin, primero)
  local envuelto = function(...)
    collectgarbage("stop")
    local m0, t0 = collectgarbage("count"), clock()
    local a, b = paso(...)
    local e = cuenta[nombre]
    if not e then e = { 0, 0, 0 } cuenta[nombre] = e orden[#orden + 1] = nombre end
    e[1], e[2], e[3] = e[1] + (clock() - t0), e[2] + collectgarbage("count") - m0, e[3] + 1
    collectgarbage("restart")
    return a, b
  end
  return antes(nombre, envuelto, fin, primero)
end
PASO("abrir y preparar", function()
  SlashCmdList.ALFA("enciclopedia")
  local n = 0
  for i = 1, 3000 do
    RUN_TIMERS(1)
    RATON_ADELANTAR(0.05, 0.05, true)
    n = i
    if next(E.tareas) == nil and i > 5 then break end
  end
  print("CUADROS hasta vaciar la cola: " .. n)
  table.sort(orden, function(a, b) return cuenta[a][1] > cuenta[b][1] end)
  for _, k in ipairs(orden) do
    local e = cuenta[k]
    print(string.format("TAREA %-28s %7.0f ms %8.0f KB x%d", k, e[1] * 1000, e[2], e[3]))
  end
end)
PRUEBA_FIN()
