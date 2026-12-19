-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.5 (recuadro, mejoras 3 y 4): dos avisos de misiones que se iban solos sin que nadie los tocara.
--
-- Toxic, 12 al 19/12 (leer_juego.py, «Los que más se van solos»): «Guardé tu guía» se fue solo 1 de 2 veces y «Antes de
-- abandonarla» (rutas.cadena) 1 de 1. El primero repetía lo que acabas de hacer tú (cerrar el recuadro con la ×); el
-- segundo salía por cualquier cadena, aunque solo abriera una misión más, junto a la pregunta del propio juego.
--   A1  «Guardé tu guía» sale la primera vez (te dice cómo volver) y después ya no: lo cerraste tú
--   A2  «Antes de abandonarla» solo sale si la cadena vale (2 o más misiones, o un premio): una de poco valor, nada
dofile("tools/banco/ruta170.lua")
PRUEBA_AREA("1.8.5 avisos callados")
local T = R170
local N = T.Entrar()
local Ru, K = T.Ru, N.Kit
local Rs, Ch, Ca = Ru.Rastreador, Ru.Cadenas, Ru.Cadena
local avisos = {}
local av, pl = K.Aviso, K.PorLya
K.Aviso = function(o) avisos[#avisos + 1] = o return nil end
K.PorLya = function() return false end

PASO("A1: «Guardé tu guía» solo la primera vez", function()
  N.Datos(Ru.ID or "rutas").ocultoDicho = nil
  Rs.Mostrar()
  local n0 = #avisos
  for _ = 1, 3 do
    Rs.OcultarConAviso()
    Rs.Mostrar()
  end
  local dichos = 0
  for i = n0 + 1, #avisos do if tostring(avisos[i].titulo):find("Guardé tu guía", 1, true) then dichos = dichos + 1 end end
  print("   avisos «Guardé tu guía» tras 3 cierres: " .. dichos)
  REVISA(dichos == 1, "debía salir 1 vez y salió " .. dichos)
end)

PASO("A2: «Antes de abandonarla» solo si la cadena vale", function()
  local QL = C_QuestLog
  local sig, de = Ch.Siguiente, Ca.De
  local get = QL.GetAbandonQuest
  Ch.Siguiente = function() return 9201, "La segunda" end
  -- una cadena de 1 misión más, sin premio: no vale un aviso
  Ca.De = function() return { lista = { { qid = 9200, estado = "esta" }, { qid = 9201, estado = "falta" } }, premio = {} } end
  QL.GetAbandonQuest = function() return 9200 end
  local n0 = #avisos
  Ch.AlAbandonar()
  REVISA(#avisos == n0, "una cadena de poco valor avisa («" .. tostring(avisos[#avisos] and avisos[#avisos].titulo) .. "»)")
  -- una de 2 misiones más: sí, y se queda (importante)
  Ca.De = function() return { lista = { { qid = 9300, estado = "esta" }, { qid = 9301, estado = "falta" }, { qid = 9302, estado = "falta" } }, premio = {} } end
  QL.GetAbandonQuest = function() return 9300 end
  Ch.Siguiente = function() return 9301, "La tercera" end
  Ch.AlAbandonar()
  local o = avisos[#avisos]
  REVISA(#avisos == n0 + 1 and o and tostring(o.titulo):find("valiosa", 1, true), "la valiosa no avisa")
  REVISA(o and o.importante == "siempre" and (o.duracion or 0) >= 14, "la valiosa no se queda")
  QL.GetAbandonQuest = get
  Ch.Siguiente, Ca.De = sig, de
end)

K.Aviso, K.PorLya = av, pl
PRUEBA_FIN()
