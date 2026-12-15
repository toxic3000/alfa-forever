-- Prueba de la 1.7.9 (mejora 21): el pedazo largo de la Enciclopedia dice qué tarea lo hizo.
--
-- En el juego, un tirón de 74 ms salió como «temporizador Enciclopedia/Base.lua:67» y otro como «Base.lua:139»: la
-- cola de la Enciclopedia corre todas sus tareas en el mismo temporizador y la causa nunca decía cuál. Ahora el cuadro
-- que pasa de M.PASO_LARGO ms se anota con el nombre de la tarea («fondo Alfa_Enciclopedia «origenes»»), y el armado
-- de los orígenes de los objetos (Origen.lua) cede cada 8 objetos en vez de hacer 40 de un jalón.
-- Reloj de mentira: cada paso cuesta lo que la prueba dice.
PRUEBA_AREA("1.7.9 optimizacion, enciclopedia")
local gasto = 0
debugprofilestop = function() return gasto end
PRUEBA_ENTRAR()
local E = NS_OF("Alfa_Enciclopedia")
local Me = AlfaNucleo.Medidas

-- (lo que el cuadro anotó como causa: M.Causa recibe cada una)
local causas = {}
local causa = Me.Causa
Me.Causa = function(que, ms) causas[#causas + 1] = { tostring(que), ms } return causa(que, ms) end

PASO("un paso largo de la cola dice el nombre de su tarea", function()
  local hecho = false
  local n = 0
  E.Tarea("prueba179:larga", function()
    n = n + 1
    gasto = gasto + 20 -- (un paso de 20 ms)
    return n >= 2
  end, function() hecho = true end)
  for _ = 1, 20 do RUN_TIMERS(1) if hecho then break end end
  REVISA(hecho, "la tarea de prueba no terminó")
  local con = false
  for _, c in ipairs(causas) do if c[1]:find("prueba179:larga", 1, true) then con = true end end
  local vistas = {}
  for i = 1, math.min(4, #causas) do vistas[i] = causas[i][1] end
  REVISA(con, "el pedazo de 20 ms no dice qué tarea fue; las causas fueron: " .. table.concat(vistas, " | "))
  REVISA(E.pasosLargos and (E.pasosLargos["prueba179:larga"] or 0) >= 19, "M.pasosLargos no anotó la tarea larga")
end)

PASO("un paso corto no se anota", function()
  causas = {}
  local hecho = false
  E.Tarea("prueba179:corta", function() gasto = gasto + 1 return true end, function() hecho = true end)
  for _ = 1, 10 do RUN_TIMERS(1) if hecho then break end end
  for _, c in ipairs(causas) do REVISA(not c[1]:find("prueba179:corta", 1, true), "se anotó un paso de 1 ms: " .. c[1]) end
end)

PASO("los orígenes de los objetos ceden antes de 40 objetos", function()
  local O = E.Origen or E.O
  if not REVISA(O and O.Resumen and O.Preparar, "no existe Alfa_Enciclopedia Origen (Resumen/Preparar)") then return end
  local resumen = O.Resumen
  local porCuadro, actual, maxCuadro = {}, 0, 0
  O.Resumen = function(...) gasto = gasto + 1 actual = actual + 1 return resumen(...) end
  local listo
  O.Preparar(function(ok) listo = ok end)
  for _ = 1, 4000 do
    actual = 0
    RUN_TIMERS(1)
    if actual > maxCuadro then maxCuadro = actual end
    if listo ~= nil then break end
  end
  O.Resumen = resumen
  print(("PRUEBA: orígenes, como mucho %d objetos por cuadro (1 ms cada uno)"):format(maxCuadro))
  REVISA(listo ~= nil, "los orígenes no terminaron")
  REVISA(maxCuadro > 0 and maxCuadro <= 16, ("un cuadro preguntó %d orígenes de un jalón (1 ms cada uno)"):format(maxCuadro))
end)

PRUEBA_FIN()
