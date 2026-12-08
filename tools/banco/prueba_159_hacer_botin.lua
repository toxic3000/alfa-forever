-- Prueba de la 1.5.9 (equipo hacer): con «Botín rápido» (así viene), Alfa aprende lo que sueltan.
-- En los datos de Toxic, de todo lo cazado desde la 1.4.7, Alfa solo había anotado 9 cuerpos: oía nada
-- más LOOT_OPENED, y para entonces Botín rápido (LOOT_READY) puede haberse llevado todo.
PRUEBA_AREA("1.5.9 aprender el botín")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local CUERPO = "Creature-0-4382-0-27-223344-0000112233"
local quedan = 0
GetNumLootItems = function() return quedan end
GetLootSlotLink = function(s) return s <= quedan and "|cnIQ1:|Hitem:2592::::::::35:::::::::|h[Paño de lana]|h|r" or nil end
GetLootSourceInfo = function(s) if s <= quedan then return CUERPO, 1 end end
LootSlot = function() end -- (el servidor contesta después: las ranuras se vacían entre los dos avisos)
local function b() local d = AlfaNucleoDB.aprende return d and d.b and d.b[223344] end

PASO("Botín rápido se lo lleva todo y aun así se anota", function()
  REVISA(AlfaComodidades and N.Ajuste("qol.fastLoot") ~= false, "Botín rápido no viene prendido")
  quedan = 2
  FIRE_EVENT("LOOT_READY", true)
  quedan = 0 -- (Botín rápido ya se llevó todo)
  FIRE_EVENT("LOOT_OPENED", true)
  FIRE_EVENT("LOOT_CLOSED")
  RUN_TIMERS(2)
  REVISA(b() and b().k == 1 and b()[2592] == 1, "no anotó el cuerpo")
end)

PASO("un cuerpo se cuenta una vez, aunque el juego avise dos", function()
  quedan = 2
  FIRE_EVENT("LOOT_READY", true)
  quedan = 2
  FIRE_EVENT("LOOT_READY", true)
  FIRE_EVENT("LOOT_OPENED", true)
  REVISA(b() and b().k == 1, "contó el mismo cuerpo " .. tostring(b() and b().k) .. " veces")
end)
PRUEBA_FIN()
