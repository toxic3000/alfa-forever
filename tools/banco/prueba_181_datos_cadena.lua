-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.1 (equipo de datos, puntos 7 y 8): de un objeto a las misiones que lo dan, con su cadena.
--
-- Toxic, 17/12: «si entro a la Enciclopedia y busco un objeto, que me salga la cadena de misiones que debo hacer
-- para conseguirlo». Una sola cuenta, AlfaRuta.CadenaDeObjeto(item) (Rutas/CadenaObjeto.lua), que leen la ficha del
-- objeto y la pestaña «Para ti»; y en la ficha, una misión con previas que te faltan ya no dice «disponible»: dice
-- cuántas te faltan y «Guíame» te lleva a la primera (antes, con quien da la última).
-- Misiones de verdad de las Tierras Altas de Arathi, con un guerrero de la Alianza de nivel 36 (ruta170.lua):
--   4975 (a elegir de 697): 691 -> 693 -> 694 -> 695 -> 696 -> 697, la 691 en tu registro
--   4546 (fija de 847): su cadena (655 ... 702) es solo de la Horda
--   7001 (a elegir): 1200 (Alianza) o 6561 (Horda)
PRUEBA_AREA("1.8.1 datos: la cadena de un objeto")
local candado = false
InCombatLockdown = function() return candado end
UnitAffectingCombat = function(u) return u == "player" and candado end
dofile("tools/banco/ruta170.lua")
local T = R170
T.hechas[642] = true
T.Poner({ 1275, 303, 691 })
local N = T.Entrar()
local Ru = T.Ru
local AD = rawget(_G, "AlfaDatos")
local E = NS_OF("Alfa_Enciclopedia")

local function pasos(o)
  local t = {}
  for i, p in ipairs(o and o.pasos or {}) do t[i] = p.qid .. ":" .. p.estado end
  return table.concat(t, " ")
end

PASO("la cuenta existe y en plena pelea no carga nada", function()
  local R = rawget(_G, "AlfaRuta")
  REVISA(type(R) == "table" and type(R.CadenaDeObjeto) == "function", "no existe AlfaRuta.CadenaDeObjeto: nadie sabe qué misiones dan un objeto")
  if not (R and R.CadenaDeObjeto) then return end
  REVISA(not AD.ObjetosListos(), "el catálogo de objetos ya estaba cargado (la prueba no mide nada)")
  candado = true
  local r = R.CadenaDeObjeto(4975)
  candado = false
  REVISA(r and r.estado == "espera", "en plena pelea no dijo «espera»: " .. tostring(r and r.estado))
  REVISA(not AD.ObjetosListos(), "cargó el catálogo de objetos en plena pelea")
end)

local Co = Ru.CadenaObjeto
local R = rawget(_G, "AlfaRuta") or {}
local function cadena(item) return R.CadenaDeObjeto and R.CadenaDeObjeto(item) or {} end

PASO("4975: la cadena de la primera que te falta a la que lo da", function()
  local r = cadena(4975)
  REVISA(r.estado == "listo", "no está lista: " .. tostring(r.estado))
  local o = r.mejor
  REVISA(o and o.mision == 697 and o.elegir, "la que lo da no es la 697 (a elegir): " .. tostring(o and o.mision))
  REVISA(o and o.puede and o.faltan == 6 and o.primera == 691, "faltan/primera: " .. tostring(o and o.faltan) .. " / " .. tostring(o and o.primera))
  REVISA(pasos(o) == "691:registro 693:falta 694:falta 695:falta 696:falta 697:falta", "los pasos: " .. pasos(o))
  local ult = o and o.pasos[#o.pasos]
  REVISA(ult and ult.da and ult.nivel == 39 and ult.zona == 1417, "la última no dice que lo da, su nivel o su zona")
end)

PASO("con memoria: la segunda vez no se calcula", function()
  local antes = Co.Medir()
  local a = cadena(4975)
  local b = cadena(4975)
  local despues = Co.Medir()
  REVISA(a == b, "dos cuentas distintas para lo mismo")
  REVISA(despues.calculos == antes.calculos and despues.memoria == antes.memoria + 2, "se volvió a calcular: " .. despues.calculos - antes.calculos)
end)

PASO("al entregar la primera, la cuenta se rehace sola: hecha arriba, con palomita", function()
  T.Entregar(691)
  RUN_TIMERS(3)
  local o = cadena(4975).mejor
  REVISA(o and o.primera == 693 and o.faltan == 5, "no se rehizo: " .. tostring(o and o.primera) .. " / " .. tostring(o and o.faltan))
  REVISA(pasos(o) == "691:hecha 693:falta 694:falta 695:falta 696:falta 697:falta", "los pasos: " .. pasos(o))
  REVISA(o and o.hechas == 1, "las hechas: " .. tostring(o and o.hechas))
end)

PASO("4546: si la cadena es de la otra facción, no se puede, con su razón", function()
  local r = cadena(4546)
  local o = r.mejor
  REVISA(o and o.mision == 847 and o.puede == false, "la 847 se puede: " .. tostring(o and o.puede))
  REVISA(o and type(o.razon) == "string" and o.razon ~= "", "sin razón")
  REVISA(o and o.primera == nil, "ofrece seguir una cadena imposible")
  local hay = false
  for _, p in ipairs(o and o.pasos or {}) do if p.estado == "no" and p.razon then hay = true end end
  REVISA(hay, "ningún paso dice por qué no: " .. pasos(o))
end)

PASO("7001: la de tu facción primero, la otra con su razón", function()
  local r = cadena(7001)
  REVISA(#r.opciones == 2, "opciones: " .. #r.opciones)
  REVISA(r.opciones[1] and r.opciones[1].mision == 1200 and r.opciones[1].puede, "la primera no es la 1200 de la Alianza")
  REVISA(r.opciones[2] and r.opciones[2].mision == 6561 and not r.opciones[2].puede and r.opciones[2].razon, "la 6561 de la Horda no dice por qué no")
end)

PASO("con nivel de menos, «te falta nivel» y cuánto (y al subir se rehace)", function()
  T.nivel = 26
  FIRE_EVENT("PLAYER_LEVEL_UP", 26)
  RUN_TIMERS(2)
  local o = cadena(4975).mejor
  local p = o and o.pasos[2]
  REVISA(p and p.qid == 693 and p.estado == "nivel" and p.faltaNivel == 4, "la 693: " .. pasos(o) .. " falta " .. tostring(p and p.faltaNivel))
  T.nivel = 36
  FIRE_EVENT("PLAYER_LEVEL_UP", 36)
  RUN_TIMERS(2)
  o = cadena(4975).mejor
  REVISA(o and o.pasos[2] and o.pasos[2].estado == "falta", "al subir no se rehízo: " .. pasos(o))
end)

PASO("un objeto que ninguna misión da: «sin»", function()
  local r = cadena(2589) -- (paño de lino: lo sueltan, ninguna misión lo da)
  REVISA(r.estado == "sin" and #r.opciones == 0, "estado: " .. tostring(r.estado))
end)

-- Punto 8: la ficha del objeto en la Enciclopedia
PASO("la ficha: «Te faltan N misiones antes» y no «disponible»", function()
  E.Lk.ResetSources()
  local lista = E.Lk.Sources("item", 4975)
  local fila
  for _, r in ipairs(lista) do if r.type == "quest" then fila = r end end
  REVISA(fila, "sin la misión en sus fuentes")
  if not fila then return end
  REVISA(not fila.available and fila.why == "pre" and fila.faltan == 4 and fila.primera == 693,
    "la fila: available " .. tostring(fila.available) .. " why " .. tostring(fila.why) .. " faltan " .. tostring(fila.faltan) .. " primera " .. tostring(fila.primera))
  local fl = E.F.FilaFuente and E.F.FilaFuente(fila, "item", 4975)
  REVISA(fl and not fl.tenue and tostring(fl.texto):find("Te faltan 4 misiones antes", 1, true), "el texto: " .. tostring(fl and fl.texto))
end)

PASO("«Guíame» te lleva a quien da la primera que te falta", function()
  local V = N.Viaje
  if V and V.Borrar then V.Borrar() end
  E.Lk.ResetSources()
  local fila
  for _, r in ipairs(E.Lk.Sources("item", 4975)) do if r.type == "quest" then fila = r end end
  local ok, msg = E.F.Guiar("item", 4975, fila)
  local d = V and V.DestinoActual and V.DestinoActual()
  local n = AD.Lugares(2789) -- (quien da la 693)
  local l = n and n[1]
  REVISA(ok and d and l and d.map == l.map, "«Guíame» no fue con quien da la 693: " .. tostring(msg) .. " " .. tostring(d and d.map))
  if V and V.Borrar then V.Borrar() end
end)

PRUEBA_FIN()
