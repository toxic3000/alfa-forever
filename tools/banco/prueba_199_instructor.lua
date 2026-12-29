-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.9: la parada de entrenar de la ruta la cumple su instructor de clase, no cualquiera.
--
-- El de montar y el maestro de armas abren la misma ventana que el de clase: hablar con ellos daba la parada por hecha y
-- Alfa ya no lo llevaba con el suyo. La ciudad ya lo distinguía (1.9.8); la ruta, no.
PRUEBA_AREA("1.9.9 instructor")
dofile("tools/banco/ruta170.lua")
R170.Poner({ 691, 642, 651 })
local quien
UnitGUID = function(u) if u == "npc" then return quien and ("Creature-0-1-0-0-" .. quien .. "-0000000001") or nil end return "Player-1-1" end
IsTradeskillTrainer = function() return false end
GetMoney = function() return 500000 end
C_Container.GetContainerNumFreeSlots = function(b) return b == 0 and 14 or 0, 0 end
local N = R170.Entrar()
local T, Ru = R170, R170.Ru
N.Viaje._p.sincrono = true
local H, Md, Cb = Ru.Hacer, Ru.Mandados, Ru.CercaBuscar
AlfaBolsas.Venta = function() return 0, 0 end
N.PorAprender = function() return 3, 20000, true end
local lugares = Cb.Lugares
Cb.Lugares = function(t, ...)
  local yo = Ru.Aqui()
  if t == "class" then return { { map = yo.map, x = yo.x + 1, y = yo.y, kind = "npc", id = 5113 } } end
  return lugares(t, ...)
end
local function enRuta()
  Md.Olvidar()
  H._.instalarLuego(H.Armar({ cerca = true }, function() end), function() end)
  T.Correr() Md.Revisar()
end
local function pendiente() for _, e in ipairs(Md.Pendientes()) do if e.entrenar then return true end end return false end
local function habla(id) quien = id FIRE_EVENT("TRAINER_SHOW") FIRE_EVENT("TRAINER_CLOSED") RUN_TIMERS(3) T.Correr() end

PASO("con el de montar o el de armas la parada sigue pendiente", function()
  enRuta()
  if not REVISA(pendiente(), "la prueba necesita la parada de entrenar en la ruta") then return end
  habla(4732)
  REVISA(pendiente(), "el instructor de montar la dio por hecha")
  if not pendiente() then enRuta() end
  habla(13084)
  REVISA(pendiente(), "el maestro de armas la dio por hecha")
end)
PASO("con el suyo se marca; sin saber con quién habló, también", function()
  if not pendiente() then enRuta() end
  habla(5113)
  REVISA(not pendiente(), "con su instructor de guerrero la parada sigue")
  H.Terminar(true)
  enRuta()
  REVISA(pendiente(), "la segunda ruta no la trae")
  habla(nil)
  REVISA(not pendiente(), "sin saber con quién habló se queda para siempre")
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
