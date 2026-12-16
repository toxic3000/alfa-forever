-- banco: BANCO_FIEL=1
-- banco: BANCO_COMPARA_SECRETOS=1
-- Prueba de la 1.7.9: el botín por jefe con todo en secreto, sin C_LootHistory, en plena pelea, y sin guardar nunca
-- el nombre de nadie.
PRUEBA_AREA("1.7.9 botín por jefe, secretos")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local N = AlfaNucleo
if not REVISA(AlfaMazmorras.BotinJefeVisto, "no se anota el botín por jefe") then PRUEBA_FIN() return end
AlfaDatos.Cargar()
local function anotados() local n = 0 for _ in pairs(N.Datos("mazmorras").porEncuentro or {}) do n = n + 1 end return n end
local ENLACE = "|cnIQ4:|Hitem:241001::::::::60:::::|h[Pieza]|h|r"

PASO("todo secreto: no truena ni apunta nada", function()
  local m = FIEL_MAZMORRA(409)
  local H = rawget(_G, "C_LootHistory")
  C_LootHistory = { GetSortedDropsForEncounter = function() return { { itemHyperlink = SECRETO(ENLACE), startTime = SECRETO(5) } } end,
    GetAllEncounterInfos = function() return { { encounterID = SECRETO(672), encounterName = SECRETO("Alguien") } } end,
    GetLootHistoryTime = function() return SECRETO(9) end }
  FIRE_EVENT("ENCOUNTER_END", SECRETO(672), SECRETO("Alguien"), 9, 40, SECRETO(1))
  FIRE_EVENT("BOSS_KILL", SECRETO(672), SECRETO("Alguien"))
  FIRE_EVENT("LOOT_HISTORY_UPDATE_DROP", SECRETO(672), SECRETO(1))
  FIRE_EVENT("ENCOUNTER_LOOT_RECEIVED", SECRETO(672), SECRETO(241001), SECRETO(ENLACE), 1, SECRETO("Fulanito"), "MAGE")
  FIRE_EVENT("CHAT_MSG_LOOT", SECRETO("Fulanito recibe botín: " .. ENLACE))
  TIEMPO(12)
  REVISA(anotados() == 0, "apuntó algo con números secretos")
  FIRE_EVENT("LOOT_HISTORY_UPDATE_DROP", 672, 1)
  TIEMPO(3)
  REVISA(anotados() == 0, "apuntó un objeto de un enlace secreto")
  C_LootHistory = H
  m.Salir()
end)

PASO("sin C_LootHistory", function()
  local H = rawget(_G, "C_LootHistory")
  rawset(_G, "C_LootHistory", false)
  local m = FIEL_MAZMORRA(409)
  TIEMPO(12)
  FIRE_EVENT("ENCOUNTER_END", 672, "Jefe", 9, 40, 1)
  FIRE_EVENT("LOOT_HISTORY_UPDATE_DROP", 672, 1)
  TIEMPO(3)
  local v = AlfaMazmorras.BotinJefeVisto(409, 672)
  REVISA(v and v.k == 1, "sin historial no contó la derrota")
  m.Salir()
  rawset(_G, "C_LootHistory", H)
end)

PASO("en pelea solo se apunta; se lee al salir, sin nombres de nadie", function()
  local J = dofile("tools/banco/jefes179.lua")
  J.Entrar(409)
  local lecturas, pelea = 0, true
  local f0, ic = C_LootHistory.GetSortedDropsForEncounter, InCombatLockdown
  C_LootHistory.GetSortedDropsForEncounter = function(...) if pelea then lecturas = lecturas + 1 end return f0(...) end
  InCombatLockdown = function() return pelea end
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  J.Vencer(663, { { 241002, 4 } })
  FIRE_EVENT("ENCOUNTER_LOOT_RECEIVED", 663, 241002, J.Enlace(241002), 1, "Fulanito", "MAGE")
  FIRE_EVENT("CHAT_MSG_LOOT", "Fulanito recibe botín: " .. J.Enlace(241005) .. ".")
  TIEMPO(8)
  REVISA(lecturas == 0 and not AlfaMazmorras.BotinJefeVisto(409, 663), "leyó el historial en plena pelea")
  pelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  TIEMPO(8)
  InCombatLockdown = ic
  local v = AlfaMazmorras.BotinJefeVisto(409, 663)
  REVISA(v and v.objetos[1] and v.objetos[1].id == 241002 and v.objetos[1].n == 1, "al salir de la pelea no lo leyó")
  local function buscar(t, hondo)
    for k, x in pairs(t) do
      REVISA(type(k) ~= "string" or not k:find("Fulanito", 1, true), "guardó el nombre de alguien")
      REVISA(type(x) ~= "string", "guardó un texto: " .. tostring(x))
      if type(x) == "table" and hondo < 6 then buscar(x, hondo + 1) end
    end
  end
  buscar(N.Datos("mazmorras").porEncuentro, 0)
end)
PRUEBA_FIN()
