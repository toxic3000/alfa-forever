-- banco: BANCO_FIEL=1
-- Análisis (1.7.3, punto 6): cuánto dura cada cuadro de la mirada de «¿Qué quieres hacer?» (hacer:mirar), con un reloj al
-- doble del de esta PC (el juego tarda ~2 veces más que el banco en esto): así el tope de 5 ms por cuadro es el del juego.
-- Primero recién entrado, sin los datos cargados; luego, desde tres lugares con el registro de Toxic. ALFA_DIST=<otra build>.
-- BANCO_RELOJ_X=2 python -I tools/escena.py analisis173_fondo.lua
PRUEBA_AREA("1.7.3 fondo")
dofile("tools/banco/ruta170.lua")
local T = R170
local ms = function() return os.clock() * 1000 end
local Ta, H
local l = {}
local function mirada(nombre)
  for k in pairs(l) do l[k] = nil end
  local n, desde = 0, NOW
  H.Opciones()
  while Ta.Corriendo("hacer:mirar") and n < 900 do
    n = n + 1
    CUADRO_JUEGO(1 / 60)
  end
  table.sort(l, function(a, b) return a > b end)
  print(string.format("MIRADA %-12s %3d cuadros (%.1f s); lo que toma la tarea en los más largos: %.1f %.1f %.1f %.1f %.1f ms", nombre, n, NOW - desde,
    l[1] or 0, l[2] or 0, l[3] or 0, l[4] or 0, l[5] or 0))
end
local N = T.Entrar()
RELOJ_FIEL()
do -- (lo que dura cada pedazo de esta tarea: de N.Tarea.Abrir a N.Tarea.Cerrar con su nombre)
  local Tr = N.Tarea
  local cerrar, abrir = Tr.Cerrar, Tr.Abrir
  local t0
  Tr.Abrir = function(...) t0 = ms() return abrir(...) end
  Tr.Cerrar = function(a, nombre, ...) if t0 and tostring(nombre):find("hacer:mirar", 1, true) then l[#l + 1] = ms() - t0 end return cerrar(a, nombre, ...) end
end
Ta, H = T.Ru.Tareas, AlfaRuta.Hacer
for _, p in ipairs({ { 1417, 0.506, 0.450 }, { 1453, 0.6, 0.6 }, { 1437, 0.105, 0.59 }, { 1413, 0.5, 0.3 } }) do
  T.Poner(T.REGISTRO) T.Ir(p[1], p[2], p[3]) T.Diario()
  CUADROS_JUEGO(3, 60)
  collectgarbage("collect")
  mirada("mapa " .. p[1])
end
PRUEBA_FIN("1.7.3 fondo")
