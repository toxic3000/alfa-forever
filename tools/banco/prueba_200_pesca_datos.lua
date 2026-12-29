-- Prueba de la 2.0.0: los datos de pesca pedidos «ya» también avisan a quien los espera.
--
-- Da.Armar() (la ventana de pesca abierta antes de que acabara la tarea) armaba la tabla con N.LlamarProtegido, que no
-- devuelve nada: ni las misiones ni la cocina se completaban y ALFA_PESCA_DATOS no salía. Falla con la 1.9.9.
PRUEBA_AREA("2.0.0 datos de pesca")
PRUEBA_ENTRAR()
local N = AlfaNucleo

PASO("armarlos de un jalón completa las misiones y avisa", function()
  local M = NS_OF("Alfa_Pesca")
  local Da = M and M.DatosAlfa
  if not REVISA(type(Da) == "table" and Da.Armar, "no hay datos de pesca") then return end
  local avisos, misiones = 0, 0
  N.Escuchar("ALFA_PESCA_DATOS", function() avisos = avisos + 1 end)
  local de = Da.Misiones
  Da.Misiones = function(...) misiones = misiones + 1 return de(...) end
  REVISA(Da.Armar(), "no quedaron armados")
  Da.Misiones = de
  REVISA(misiones == 1, "las misiones se completaron " .. misiones .. " veces")
  REVISA(avisos == 1, "se avisó " .. avisos .. " veces")
  Da.Armar()
  REVISA(avisos == 1, "pedirlos otra vez vuelve a avisar")
end)

PRUEBA_FIN()
