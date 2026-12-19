-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.2 (mejora 9): una tecla para el botón del paso.
--
-- Ningún botón del paso tenía tecla (/alfa confirmar: NO). UNA vez, en el recuadro, una línea con una tecla LIBRE
-- (nada asignado en el juego): «Ponle una tecla a este botón: Mayús + E (libre)» con «Usar esa» (la pone: SetBinding
-- y SaveBindings, fuera de la pelea), «Otra» (abre «Tus atajos» esperando la tecla) y «No» (la X). Si ya hay una tecla
-- en algún botón del paso, no sale. Con el código de antes no hay línea: falla.
--   K1  hay botón en el recuadro y ninguna tecla: la línea con una tecla libre (nunca una que ya usas)
--   K2  «Usar esa» la pone, fuera de la pelea (en la pelea espera), y no vuelve a preguntar
--   K3  «Otra» abre «Tus atajos» con esa fila esperando la tecla; «No» no vuelve a preguntar
--   K4  si ya tienes una tecla en un botón del paso, no sale
dofile("tools/banco/ruta170.lua")
R170.nivel = 37
PRUEBA_AREA("1.8.2 tecla para el paso")
local T = R170
T.bolsa[3] = { id = 4056, nombre = "Nota incinerada", mision = 624 } -- empieza una misión: su botón
local N = T.Entrar()
local Ru, Co = T.Ru, NS_OF("Alfa_Comodidades")
local Rs, Bt = Ru.Rastreador, Co.Botones
local candado, lock = false, InCombatLockdown
InCombatLockdown = function() return candado or lock() end
local function pintar() Bt.Repasar() RUN_TIMERS(2) Rs.Pintar() RUN_TIMERS(1) end

-- Las teclas del juego: lo asignado (tecla -> acción) y lo que se puso.
local asignado = { ["SHIFT-E"] = "TOGGLEAUTORUN" }
local puestas, guardadas = {}, 0
local gba, gbk, sb, sv = GetBindingAction, GetBindingKey, SetBinding, SaveBindings
GetBindingAction = function(k) return asignado[k] or "" end
GetBindingKey = function(accion)
  for k, a in pairs(asignado) do if a == accion then return k end end
  return nil
end
SetBinding = function(k, accion)
  if accion then asignado[k] = accion puestas[#puestas + 1] = { k, accion } else asignado[k] = nil end
  return true
end
SaveBindings = function() guardadas = guardadas + 1 end

local function aviso() return Rs.AvisoTecla and Rs.AvisoTecla() end

PASO("K1: la línea con una tecla libre, nunca una que ya usas", function()
  Rs.Mostrar() pintar()
  REVISA(type(Rs.AvisoTecla) == "function", "no existe Rs.AvisoTecla")
  local d = aviso()
  if not REVISA(d and d.titulo, "el recuadro no ofrece ninguna tecla") then return end
  print("   " .. tostring(d.titulo))
  REVISA(tostring(d.titulo):find("(libre)", 1, true) and tostring(d.titulo):find("Ponle una tecla", 1, true), "no dice «Ponle una tecla ... (libre)»")
  REVISA(not tostring(d.titulo):find("E (", 1, true), "ofrece Mayús + E, que ya tiene dueño")
  REVISA(d.uno and d.uno[1] == "Usar esa" and d.dos and d.dos[1] == "Otra" and type(d.cerrar) == "function", "faltan «Usar esa», «Otra» o la X")
  REVISA(not d.texto and not d.ahora, "no es una línea")
  -- y sale por el recuadro (la misma pieza de sugerencias)
  local ah = Rs.AvisoDeAhora()
  REVISA(ah and ah.titulo == d.titulo, "el recuadro no la muestra: " .. tostring(ah and ah.titulo))
end)

PASO("K2: «Usar esa» la pone, fuera de la pelea, y no vuelve a preguntar", function()
  local d = aviso()
  if not d then return REVISA(false, "no hay línea") end
  candado = true
  d.uno[2]()
  RUN_TIMERS(1)
  REVISA(#puestas == 0, "en la pelea se puso la tecla")
  candado = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED") RUN_TIMERS(2)
  REVISA(#puestas == 1 and puestas[1][2] == "CLICK AlfaQuestItemButton:LeftButton" and puestas[1][1] == "SHIFT-Q",
    "no puso la tecla libre al botón: " .. tostring(puestas[1] and (puestas[1][1] .. " " .. puestas[1][2])))
  REVISA(guardadas >= 1, "no guardó las teclas (SaveBindings)")
  Rs.OlvidarCerradas() pintar()
  REVISA(aviso() == nil, "vuelve a preguntar después de ponerla")
end)

PASO("K3: «Otra» abre Tus atajos; «No» no vuelve a preguntar", function()
  asignado["SHIFT-Q"] = nil
  N.DatosPersonaje("comodidades") -- (la respuesta es de la cuenta)
  N.Datos("comodidades").teclaPasoRespuesta = nil
  Rs.OlvidarCerradas() pintar()
  local d = aviso()
  if not REVISA(d, "no vuelve a ofrecerla para esta parte") then return end
  local abrio
  local Bv = rawget(_G, "AlfaBienvenida")
  local ab = Bv.Teclas
  Bv.Teclas = function(op) abrio = op and op.tecla end
  d.dos[2]()
  Bv.Teclas = ab
  REVISA(abrio == "CLICK AlfaQuestItemButton:LeftButton", "«Otra» no abre «Tus atajos» en esa fila: " .. tostring(abrio))
  REVISA(aviso() == nil, "vuelve a preguntar tras «Otra»")
  N.Datos("comodidades").teclaPasoRespuesta = nil
  local d2 = aviso()
  if d2 then d2.cerrar() end
  REVISA(aviso() == nil, "vuelve a preguntar tras «No»")
  N.Datos("comodidades").teclaPasoRespuesta = nil
end)

PASO("K4: con una tecla en un botón del paso, no sale; sin botón, tampoco", function()
  asignado["SHIFT-Q"] = "CLICK AlfaRareButton:LeftButton"
  REVISA(aviso() == nil, "sale con una tecla ya puesta en otro botón del paso")
  asignado["SHIFT-Q"] = nil
  REVISA(aviso() ~= nil, "no vuelve a salir al quitar la tecla")
  -- sin teclas libres: nada que ofrecer
  for _, k in ipairs(Bt.TECLAS_LIBRES) do asignado[k] = "ALGO" end
  REVISA(aviso() == nil, "ofrece una tecla sin ninguna libre")
  for _, k in ipairs(Bt.TECLAS_LIBRES) do asignado[k] = nil end
  -- sin botón en el recuadro: nada
  Rs.Ocultar() RUN_TIMERS(2)
  REVISA(aviso() == nil, "sale sin botón a la vista")
end)

GetBindingAction, GetBindingKey, SetBinding, SaveBindings = gba, gbk, sb, sv
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
