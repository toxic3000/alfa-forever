-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.5 (recuadro, mejora 2): dos caídas en el mismo paso, dos salidas con un clic.
--
-- Toxic, 13/12: 24 muertes en un día, casi todas en los mismos pasos de su guía. Alfa ya contaba DÓNDE caes; ahora
-- cuenta EN QUÉ PASO. A la segunda caída en el mismo paso, la línea del recuadro dice «Caíste 2 veces en este paso» con
-- «Pedir grupo» (deja el mensaje escrito en tu chat; tú das Intro) y «Saltarla» (la misión del paso, con su Deshacer).
-- Nada se hace solo. Con el código de antes no hay nada de esto: falla.
--   M1  una caída no dice nada; la segunda en el mismo paso sí
--   M2  «Pedir grupo» escribe el mensaje de esa misión (nunca lo manda); «Saltarla» omite esa misión
--   M3  en grupo no ofrece pedir uno; dentro de una mazmorra no cuenta
--   M4  otro paso cuenta aparte, y al dejar el paso la línea se va
dofile("tools/banco/ruta170.lua")
PRUEBA_AREA("1.8.5 caídas en el paso")
local T = R170
T.Poner({ { 322, true }, { 691, false }, { 642, false } })
local N = T.Entrar()
local Ru, K = T.Ru, N.Kit
local Rs, Gu, Mu = Ru.Rastreador, Ru.Guia, Ru.Muertes
Rs.Mostrar()
N.Datos("comodidades").teclaPasoRespuesta = "no"
Rs.PASO_LEJOS = 1e9 -- («Para ti» en el recuadro es otra sugerencia: aquí no)
local function pintar() Rs.Pintar() RUN_TIMERS(1) end
local function linea()
  local d = Rs.AvisoDeAhora()
  return d and tostring(d.titulo) or nil, d
end
local function cae()
  TIEMPO(12)
  FIRE_EVENT("PLAYER_DEAD")
  RUN_TIMERS(2)
end
local enGrupo = false
IsInGroup = function() return enGrupo end
local instancia = false
IsInInstance = function() return instancia, instancia and "party" or "none" end

PASO("M1: una caída no dice nada; la segunda en el mismo paso sí", function()
  REVISA(Mu and Mu.Cuenta, "no existe Rutas/Muertes.lua")
  if not Mu then return end
  Mu.Olvidar()
  local g, i = Gu.Actual(), Gu.PasoVivo()
  if not REVISA(g and type(i) == "number", "la escena no tiene paso vivo") then return end
  print("   guía " .. tostring(g.id) .. ", paso vivo " .. tostring(i))
  cae()
  local t = linea()
  REVISA(Mu.Cuenta(g.id, i) == 1, "no contó la caída: " .. tostring(Mu.Cuenta(g.id, i)))
  REVISA(not (t and t:find("Caíste", 1, true)), "con una sola caída ya lo dice: " .. tostring(t))
  cae()
  local t2, d = linea()
  print("   " .. tostring(t2))
  -- (1.9.4: el paso tiene una misión abierta: la cuenta es de la misión, y así lo dice)
  REVISA(t2 and t2:find("Caíste 2 veces en esta misión", 1, true), "con 2 caídas no lo dice: " .. tostring(t2))
  REVISA(d and not d.texto and not d.ahora, "no es una sola línea")
  REVISA(d and type(d.cerrar) == "function", "no se puede cerrar con la X")
  -- (una caída que repite el mismo PLAYER_DEAD al instante no cuenta doble)
  FIRE_EVENT("PLAYER_DEAD") RUN_TIMERS(2)
  REVISA(Mu.Cuenta(g.id, i) == 2, "un PLAYER_DEAD repetido contó de más: " .. tostring(Mu.Cuenta(g.id, i)))
end)

PASO("M2: «Pedir grupo» escribe el mensaje; «Saltarla» omite la misión", function()
  if not Mu then return end
  local t, d = linea()
  if not REVISA(d, "no hay línea") then return end
  print("   uno: " .. tostring(d.uno and d.uno[1]) .. " · dos: " .. tostring(d.dos and d.dos[1]))
  REVISA(d.uno and d.uno[1] == "Pedir grupo", "falta «Pedir grupo»")
  REVISA(d.dos and d.dos[1] == "Saltarla", "falta «Saltarla»")
  local pedido
  local esc = N.PedirGrupo.Escribir
  N.PedirGrupo.Escribir = function(o) pedido = o return true end
  if d.uno then d.uno[2]() end
  N.PedirGrupo.Escribir = esc
  REVISA(pedido and tonumber(pedido.qid), "«Pedir grupo» no escribió el mensaje de una misión")
  local omitida
  local om = Gu.OmitirMision
  Gu.OmitirMision = function(q, si) omitida = q return om(q, si) end
  if d.dos then d.dos[2]() end
  Gu.OmitirMision = om
  REVISA(omitida and omitida == (pedido and pedido.qid), "«Saltarla» no omitió la misma misión que pedía grupo: " .. tostring(omitida))
end)

PASO("M3: en grupo no ofrece pedir uno; dentro de una mazmorra no cuenta", function()
  if not Mu then return end
  T.Poner({ { 322, true }, { 691, false }, { 642, false } }) T.Diario() RUN_TIMERS(3)
  Mu.Olvidar()
  local g, i = Gu.Actual(), Gu.PasoVivo()
  if not REVISA(g and type(i) == "number", "sin paso vivo") then return end
  enGrupo = true
  cae() cae()
  local _, d = linea()
  if REVISA(d and tostring(d.titulo):find("Caíste", 1, true), "en grupo tampoco avisa") then
    REVISA(not (d.uno and d.uno[1] == "Pedir grupo") and not (d.dos and d.dos[1] == "Pedir grupo"), "en grupo ofrece pedir grupo")
  end
  enGrupo = false
  Mu.Olvidar()
  instancia = true
  cae() cae() cae()
  REVISA(Mu.Cuenta(g.id, i) == 0, "dentro de una mazmorra cuenta: " .. tostring(Mu.Cuenta(g.id, i)))
  instancia = false
end)

PASO("M4: otro paso cuenta aparte, y al dejar el paso la línea se va", function()
  if not Mu then return end
  T.Poner({ { 322, true }, { 691, false }, { 642, false } }) T.Diario() RUN_TIMERS(3)
  Mu.Olvidar()
  local g, i = Gu.Actual(), Gu.PasoVivo()
  if not REVISA(g and type(i) == "number", "sin paso vivo") then return end
  cae() cae()
  local t = linea()
  REVISA(t and t:find("Caíste", 1, true), "no avisa")
  REVISA(Mu.Cuenta(g.id, i + 1) == 0, "otro paso trae cuenta")
  -- dejas el paso (omitido): la línea ya no sirve
  Gu.Omitir(i) RUN_TIMERS(2) pintar()
  local t2 = linea()
  REVISA(not (t2 and t2:find("Caíste", 1, true)), "al dejar el paso sigue diciendo «Caíste»: " .. tostring(t2))
end)

PRUEBA_FIN()
