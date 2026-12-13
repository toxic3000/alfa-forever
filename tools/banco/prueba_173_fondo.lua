-- banco: BANCO_FIEL=1
-- 1.7.3 (6): pensar «¿Qué quieres hacer?» sin pedazos largos. En el juego de Toxic, la mirada (hacer:mirar) tomó 22,2 ms y
-- 10,7 ms en un cuadro: la primera carga de los datos se sumaba a lo demás, el instructor medía cuatro caminos seguidos y el
-- índice de mazmorras salía de un jalón.
--   El reloj de la prueba no es el de la máquina: cada camino, ficha y paquete cuesta siempre lo mismo (los ms del juego).
PRUEBA_AREA("1.7.3 fondo")
local TOPE_MS = 8
local fmt = string.format
local gasto = 0
debugprofilestop = function() return gasto end
dofile("tools/banco/ruta170.lua")
local T = R170
local N = T.Entrar()
RELOJ_FIEL()
local Ta, H = T.Ru.Tareas, AlfaRuta.Hacer
local D, V = AlfaDatos, N.Viaje
-- (Tareas.lua y Reloj.lua guardaron el reloj al cargar: el de la prueba, en su lugar)
local function conMiReloj(f)
  for i = 1, 60 do
    local n, v = debug.getupvalue(f, i)
    if not n then return false end
    if n == "reloj" and type(v) == "function" then debug.setupvalue(f, i, debugprofilestop) return true end
  end
end
REVISA(conMiReloj(Ta.Ceder), "Tareas.lua ya no tiene su reloj: la prueba no mide nada")
for _, k in ipairs({ "Limite", "Abrir", "Cerrar" }) do conMiReloj(N.Tarea[k]) end
-- (lo que tardan en el juego: un camino 2,5 ms la primera vez; una ficha 0,05; la ficha de una mazmorra 0,35)
local sabidos = {}
local est = V.Estimar
V.Estimar = function(a, b, ...)
  local k = b and fmt("%s:%.3f:%.3f:%.1f:%.1f", tostring(b.map or b.mapa or b.c), b.x or 0, b.y or 0, b.wx or 0, b.wy or 0) or "?"
  gasto = gasto + (sabidos[k] and 0.05 or 2.5)
  sabidos[k] = true
  return est(a, b, ...)
end
for k, ms in pairs({ Mision = 0.05, Mazmorra = 0.35, Info = 0.02 }) do
  local f = D[k]
  local ya = {}
  D[k] = function(id, ...) if id and not ya[id] then ya[id] = true gasto = gasto + ms end return f(id, ...) end -- (la segunda vez ya está leída)
end
-- (lo que toma la tarea en cada cuadro: de N.Tarea.Abrir a N.Tarea.Cerrar con su nombre)
local peor, cuadros, en = 0, 0, nil
do
  local Tr = N.Tarea
  local abrir, cerrar = Tr.Abrir, Tr.Cerrar
  Tr.Abrir = function(...) en = gasto return abrir(...) end
  Tr.Cerrar = function(a, nombre, ...)
    if en and tostring(nombre):find("hacer:mirar", 1, true) then
      cuadros = cuadros + 1
      if gasto - en > peor then peor = gasto - en end
    end
    return cerrar(a, nombre, ...)
  end
end
local function mirada()
  peor, cuadros = 0, 0
  local a = gasto
  H.Opciones()
  for _ = 1, 900 do
    if not Ta.Corriendo("hacer:mirar") then break end
    CUADRO_JUEGO(1 / 60)
  end
  REVISA(not Ta.Corriendo("hacer:mirar"), "la mirada no termina en 15 segundos")
  return gasto - a
end

for _, p in ipairs({ { 1417, 0.506, 0.450, "Tierras Altas de Arathi" }, { 1453, 0.6, 0.6, "Ventormenta" }, { 1413, 0.5, 0.3, "Los Baldíos" } }) do
  PASO("la mirada desde " .. p[4], function()
    T.Poner(T.REGISTRO) T.Ir(p[1], p[2], p[3]) T.Diario()
    CUADROS_JUEGO(3, 60)
    local total = mirada()
    REVISA(cuadros > 0, "no se miró nada (la prueba no mide)")
    REVISA(total > 10, fmt("la prueba casi no mide trabajo: %.1f ms", total))
    REVISA(peor <= TOPE_MS, fmt("un cuadro de la mirada toma %.1f ms (tope %d)", peor, TOPE_MS))
  end)
end

PRUEBA_FIN("1.7.3 fondo")
