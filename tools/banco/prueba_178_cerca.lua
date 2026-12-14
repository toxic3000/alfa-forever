-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.8 (mejora 24): «Llévame a…» busca cada fila en pedazos.
--
-- El juego midió (13/12) dos tirones de 36 y 37 ms en el temporizador de Rutas/Cerca.lua: cada fila
-- del menú buscaba su lugar de un jalón (CercaBuscar.Find sin ceder), una por cuadro. La primera vez
-- en una ciudad, «Comida y bebida» o «Vendedor» recorren cientos de vendedores (en el banco, 35 ms).
-- CercaBuscar.Find ya sabe partirse (1.7.0, `ceder`); ahora las filas van en una tarea de Rutas.
--   1. cada búsqueda de fila llega con `ceder` (en una tarea);
--   2. con el reloj de verdad, ningún pedazo de esa tarea pasa de 16 ms;
--   3. todas las filas terminan con su respuesta (ninguna se queda «buscando»), y con la página
--      cerrada a medio buscar no queda nada corriendo.
PRUEBA_AREA("1.7.8 cerca")
dofile("tools/banco/ruta170.lua")
local T = R170
debugprofilestop = function() return PERFIL_RELOJ() * 1000 end
local N = T.Entrar()
RELOJ_FIEL()
local Ru = T.Ru
local Cb, Ce = Ru.CercaBuscar, Ru.Cerca
local ms = debugprofilestop
T.Ir(1453, 0.6, 0.6) -- (una capital: muchos vendedores)

local conCeder, sinCeder = 0, 0
local find0 = Cb.Find
Cb.Find = function(tipo, linea, desde, ceder)
  if ceder then conCeder = conCeder + 1 else sinCeder = sinCeder + 1 end
  return find0(tipo, linea, desde, ceder)
end
-- El pedazo más largo de la tarea de las filas (entre dos ceder)
local peor, Ta = 0, Ru.Tareas
local lanzar = Ta.Lanzar
Ta.Lanzar = function(clave, fn, fin, avanza)
  if clave ~= "cerca:filas" then return lanzar(clave, fn, fin, avanza) end
  return lanzar(clave, function(ceder)
    local ult = ms()
    local function medir(...)
      local a = ms()
      if a - ult > peor then peor = a - ult end
      ceder(...)
      ult = ms()
    end
    local r = fn(medir)
    if ms() - ult > peor then peor = ms() - ult end
    return r
  end, fin, avanza)
end

PASO("las filas de «Vendedor» buscan en pedazos", function()
  if not REVISA(type(Ce) == "table" and type(Ce.Menu) == "function", "no existe el menú «Llévame a…»") then return end
  Ce.Menu(nil, "vendedor")
  for _ = 1, 600 do CUADRO_JUEGO(1 / 60) if conCeder + sinCeder > 0 and not (Ta.Corriendo and Ta.Corriendo("cerca:filas")) then break end end
  print(("PRUEBA: búsquedas con ceder %d, de un jalón %d, pedazo más largo %.1f ms"):format(conCeder, sinCeder, peor))
  REVISA(conCeder + sinCeder > 0, "el menú no buscó nada")
  REVISA(sinCeder == 0, sinCeder .. " filas se buscaron de un jalón (sin ceder)")
  REVISA(peor <= 16, ("un pedazo de la búsqueda tardó %.1f ms (tope 16)"):format(peor))
  local C = rawget(_G, "AlfaCercaMenu")
  local quedan = 0
  if C then
    for _, h in ipairs({ C:GetChildren() }) do if h.alfaBuscando and h:IsShown() then quedan = quedan + 1 end end
  end
  REVISA(quedan == 0, quedan .. " filas se quedaron «buscando»")
end)

PASO("cerrar a medio buscar no deja nada corriendo", function()
  if not (Ce and Ce.Menu and Ce.Cerrar) then return end
  if Cb.Olvidar then Cb.Olvidar() end
  Ce.Menu(nil, "inicio")
  CUADROS_JUEGO(0.2, 60)
  Ce.Cerrar()
  CUADROS_JUEGO(2, 60)
  REVISA(not (Ta.Corriendo and Ta.Corriendo("cerca:filas")), "la tarea de las filas siguió con el menú cerrado")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(2) RATON_LIMPIO("al final") end)

Cb.Find, Ta.Lanzar = find0, lanzar
PRUEBA_FIN()
