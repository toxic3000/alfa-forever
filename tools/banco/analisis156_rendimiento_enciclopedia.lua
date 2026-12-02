-- Análisis 1.5.6 (rendimiento): abrir la Enciclopedia la primera vez, tarea por tarea.
-- banco: BANCO_FIEL=1
-- banco: BANCO_PERFIL=1
--
-- analisis156_rendimiento_tirones.lua vio que abrir la Enciclopedia deja ~2 s de cuadros con 8 ms
-- de Alfa y llamadas sueltas de 22-54 ms (reloj Alfa_Enciclopedia\Base.lua:98 y Nombres.lua:178).
-- Aquí, cada paso de cada tarea (M.Tarea) medido: el más largo, cuántos y su basura; y los
-- pedazos de Nombres. Con el juego fiel (el presupuesto de 7-8 ms por cuadro usa el reloj de verdad).
local clock = os.clock
PRUEBA_ENTRAR()
local M = NS_OF("Alfa_Enciclopedia")
local med = {}
local function envolver(nombre, paso)
  if type(paso) ~= "function" then return paso end
  return function(...)
    local m0, t0 = collectgarbage("count"), clock()
    local r1, r2 = paso(...)
    local dt, kb = clock() - t0, collectgarbage("count") - m0
    local x = med[nombre] or { n = 0, t = 0, max = 0, kb = 0, kbmax = 0 }
    med[nombre] = x
    x.n, x.t, x.kb = x.n + 1, x.t + dt, x.kb + kb
    if dt > x.max then x.max, x.kbmax = dt, kb end
    return r1, r2
  end
end
do
  local tarea0 = M.Tarea
  M.Tarea = function(nombre, paso, fin, primero) return tarea0(nombre, envolver(nombre, paso), envolver(nombre .. ":fin", fin), primero) end
  -- Nombres.lua: su reloj (los nombres que llegan y reordenar los catálogos)
  local Nm = M.Nombres or rawget(M, "Nm")
  if type(Nm) == "table" then
    for k, v in pairs(Nm) do if type(v) == "function" then Nm[k] = envolver("Nombres." .. k, v) end end
  end
end
collectgarbage("collect")
collectgarbage("stop")
local m0, t0 = collectgarbage("count"), clock()
SlashCmdList.ALFA("enciclopedia")
local clic = (clock() - t0) * 1000
local cuadros = 0
for _ = 1, 60 do RUN_TIMERS(5) TIEMPO_CORTO(0.3) cuadros = cuadros + 1 end
local ms, kb = (clock() - t0) * 1000, collectgarbage("count") - m0
collectgarbage("restart")
print(string.format("ENCICLOPEDIA primera vez: clic %.0f ms; hasta quieto %.0f ms, %.0f KB asignados", clic, ms, kb))
local l = {}
for k, x in pairs(med) do l[#l + 1] = { k, x } end
table.sort(l, function(a, b) return a[2].max > b[2].max end)
for _, e in ipairs(l) do
  local x = e[2]
  print(string.format("  TAREA %-12s pasos %4d  total %7.1f ms  paso más largo %6.1f ms (%6.0f KB)  basura %7.0f KB",
    e[1], x.n, x.t * 1000, x.max * 1000, x.kbmax, x.kb))
end
local Tr = AlfaNucleo.Tarea
if Tr and Tr.Medidas then
  local mm = Tr.Medidas()
  print(string.format("  N.Tarea: %d cuadros con trabajo, %.0f ms, el cuadro más cargado %.1f ms", mm.cuadros, mm.ms, mm.max))
end
-- Otra vez (cerrar y abrir): lo que cuesta la segunda.
local w = rawget(_G, "AlfaEnciclopediaVentana")
if w and w.Hide then w:Hide() end
RUN_TIMERS(5)
collectgarbage("collect")
local t1 = clock()
SlashCmdList.ALFA("enciclopedia")
local clic2 = (clock() - t1) * 1000
for _ = 1, 10 do RUN_TIMERS(5) TIEMPO_CORTO(0.3) end
print(string.format("ENCICLOPEDIA segunda vez: clic %.0f ms; con 10 vueltas %.0f ms", clic2, (clock() - t1) * 1000))
collectgarbage("collect") collectgarbage("collect")
print(string.format("MEMORIA viva con la Enciclopedia abierta: %.1f MB", collectgarbage("count") / 1024))
print("errors: " .. #ERRORS)
