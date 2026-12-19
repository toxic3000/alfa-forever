-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.5 (recuadro, mejora 10): «Sigue la cadena» al entregar la penúltima es una línea del recuadro.
--
-- Al entregar la penúltima misión de una cadena, Alfa decía en un aviso «Te falta la última de 4 para terminar la
-- cadena. Al final: X.» con «Ver la cadena»; el aviso caducaba a los 60 s, leído o no. Con el recuadro a la vista es su
-- línea (3 minutos, o hasta que otra cosa la sustituya), con el mismo «Ver la cadena»; con el recuadro plegado, el aviso.
dofile("tools/banco/ruta170.lua")
PRUEBA_AREA("1.8.5 la cadena como línea")
local T = R170
local N = T.Entrar()
local Ru, K = T.Ru, N.Kit
local Rs, Ca = Ru.Rastreador, Ru.Cadena
Rs.Mostrar()
N.Datos("comodidades").teclaPasoRespuesta = "no"
Rs.PASO_LEJOS = 1e9
local avisos = {}
local av, pl = K.Aviso, K.PorLya
K.Aviso = function(o) avisos[#avisos + 1] = o return nil end
K.PorLya = function() return false end
local function pintar() Rs.Pintar() RUN_TIMERS(2) end
local function linea() local d = Rs.AvisoDeAhora() return d and tostring(d.titulo) or nil, d end
-- una cadena de 4: la tercera acaba de entregarse y falta la última
local de = Ca.De
Ca.De = function(q)
  return { lista = { { qid = 9400, estado = "hecha" }, { qid = 9401, estado = "hecha" }, { qid = 9402, estado = "hecha" }, { qid = 9403, estado = "falta" } },
    premio = {}, xp = 900, final = 9403 }
end

PASO("C1: con el recuadro a la vista, es una línea con «Ver la cadena»", function()
  REVISA(Ru.Lineas, "no existe Rutas/Lineas.lua")
  local n0 = #avisos
  Ca.AlEntregar(9402)
  pintar()
  local t, d = linea()
  print("   " .. tostring(t))
  REVISA(#avisos == n0, "salió el aviso «Sigue la cadena» con el recuadro a la vista")
  REVISA(t and t:find("Te falta la última de 4", 1, true), "el recuadro no lo dice: " .. tostring(t))
  REVISA(d and d.uno and d.uno[1] == "Ver la cadena" and not d.texto, "no es una línea con «Ver la cadena»")
end)

PASO("C2: plegado, el aviso sale como antes; la línea caduca", function()
  if not Ru.Lineas then return end
  Ru.Lineas.Olvidar()
  Rs.Plegar(true) pintar()
  local n0 = #avisos
  Ca.AlEntregar(9402)
  Rs.Plegar(false) pintar()
  REVISA(#avisos == n0 + 1 and tostring(avisos[#avisos].titulo) == "Sigue la cadena", "plegado, no salió el aviso")
  Ru.Lineas.Olvidar()
  Ca.AlEntregar(9402) pintar()
  REVISA((linea() or ""):find("Te falta la última", 1, true), "no hay línea")
  TIEMPO(Ca.LINEA_SEG + 5) pintar()
  REVISA(not (linea() or ""):find("Te falta la última", 1, true), "la línea no caduca")
end)

Ca.De = de
K.Aviso, K.PorLya = av, pl
PRUEBA_FIN()
