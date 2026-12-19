-- Prueba de la 1.8.5 (recuadro, mejora 8): la tarjeta de élite ya no es un callejón sin salida.
--
-- «Ojo: X es de élite. Mejor no ir sin compañía: puede salir caro.» salía con un solo botón, «Entendido», cuando no hay
-- lobos de la manada cerca: te avisaba del peligro y no te dejaba hacer nada. Ahora ofrece «Pedir grupo» (deja el
-- mensaje con el enlace de la misión escrito en tu caja del chat; tú das Intro, nada se manda solo) y deja «Entendido»
-- de segundo botón. Con la manada cerca sigue «Llamar a la manada». Sin misión (un paso suelto), solo «Entendido».
PRUEBA_AREA("1.8.5 élite: pedir grupo")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Ru = NS_OF("Alfa_Rutas")
local Gr = Ru.Grupo

local puede = false
Gr.PuedeLlamar = function() return puede end
local titulo = Ru.TituloMision
Ru.TituloMision = function(q) if q == 999555 then return "La cueva del ogro" end return titulo(q) end
IsInGroup = function() return false end

local function tarjeta(mision)
  Gr.Reiniciar()
  local v = { index = 1, objetivos = { { mision = mision, estado = "abierta", grupo = { kind = "elite" }, texto = "La cueva del ogro" } } }
  return Gr.Aviso(v, 1)
end

PASO("E1: sin manada cerca, «Pedir grupo» y «Entendido»", function()
  puede = false
  local d = tarjeta(999555)
  if not REVISA(d, "no sale la tarjeta de élite") then return end
  print("   " .. tostring(d.titulo) .. " · " .. tostring(d.uno and d.uno[1]) .. " · " .. tostring(d.dos and d.dos[1]))
  REVISA(d.uno and d.uno[1] == "Pedir grupo", "el primer botón no es «Pedir grupo»: " .. tostring(d.uno and d.uno[1]))
  REVISA(d.dos and d.dos[1] == "Entendido", "falta «Entendido»")
  local pedido
  local esc = N.PedirGrupo.Escribir
  N.PedirGrupo.Escribir = function(o) pedido = o return true end
  d.uno[2]()
  N.PedirGrupo.Escribir = esc
  REVISA(pedido and pedido.qid == 999555, "«Pedir grupo» no escribió el mensaje de esa misión")
end)

PASO("E2: con la manada cerca sigue «Llamar a la manada»; sin misión, solo «Entendido»", function()
  puede = true
  local d = tarjeta(999555)
  REVISA(d and d.uno and d.uno[1] == "Llamar a la manada", "con la manada cerca ya no ofrece llamarla")
  puede = false
  local d2 = tarjeta(nil)
  REVISA(d2 == nil or (d2.uno and d2.uno[1] == "Entendido" and not d2.dos), "sin misión ofrece pedir grupo de qué")
end)

Ru.TituloMision = titulo
PRUEBA_FIN()
