-- banco: BANCO_FIEL=1
-- 1.8.4 (extra): ¿qué evento suelto cuesta más en una PC lenta (x2)? Dispara cada uno y dice el peor cuadro.
PRUEBA_AREA("1.8.4 análisis de eventos")
BANCO_MOMENTOS = true
dofile("tools/banco/lento.lua")
dofile("tools/banco/bolsas184.lua")
BOLSAS184.Poner(3)
JUGADOR_TOXIC()
LENTO.Instalar()
ENTRAR_FIEL({ asentado = true })
local lista = {
  { "BANKFRAME_OPENED" }, { "BANKFRAME_CLOSED" }, { "MERCHANT_SHOW" }, { "MERCHANT_CLOSED" }, { "MAIL_SHOW" }, { "MAIL_CLOSED" },
  { "TRADE_SKILL_SHOW" }, { "AUCTION_HOUSE_SHOW" }, { "GOSSIP_SHOW" }, { "QUEST_GREETING" }, { "QUEST_DETAIL" }, { "QUEST_COMPLETE" },
  { "QUEST_ACCEPTED", 1, 100 }, { "QUEST_TURNED_IN", 100, 100, 100 }, { "QUEST_LOG_UPDATE" }, { "LOOT_OPENED" }, { "LOOT_CLOSED" },
  { "PLAYER_EQUIPMENT_CHANGED", 16, false }, { "UNIT_INVENTORY_CHANGED", "player" }, { "ZONE_CHANGED_NEW_AREA" }, { "ZONE_CHANGED" },
  { "PLAYER_MONEY" }, { "CHAT_MSG_LOOT", "Recibes botín: x" }, { "PLAYER_DEAD" }, { "PLAYER_ALIVE" }, { "PLAYER_UNGHOST" },
  { "UPDATE_SHAPESHIFT_FORM" }, { "SKILL_LINES_CHANGED" }, { "TRAINER_SHOW" }, { "TAXIMAP_OPENED" }, { "TAXIMAP_CLOSED" },
  { "GROUP_ROSTER_UPDATE" }, { "PLAYER_TARGET_CHANGED" }, { "PLAYER_REGEN_DISABLED" }, { "PLAYER_REGEN_ENABLED" },
  { "ACTIONBAR_SLOT_CHANGED", 1 }, { "SPELLS_CHANGED" }, { "CHARACTER_POINTS_CHANGED" }, { "UPDATE_FACTION" },
  { "BAG_UPDATE_DELAYED" }, { "PLAYER_ENTERING_WORLD", false, false }, { "ITEM_LOCK_CHANGED", 1, 1 }, { "CRAFT_SHOW" },
  { "PLAYER_LEVEL_UP", 12 }, { "COMBAT_LOG_EVENT_UNFILTERED" }, { "UNIT_AURA", "player" }, { "UNIT_SPELLCAST_SUCCEEDED", "player", "", 0 },
}
local filas = {}
PASO("cada evento por su cuenta", function()
  for _, e in ipairs(lista) do
    LENTO.Reiniciar() LENTO.Etiquetar(e[1])
    pcall(function() FIRE_EVENT(table.unpack(e)) end)
    CUADROS_JUEGO(4, 60)
    local peor, q = LENTO.Peor(0)
    filas[#filas + 1] = { e[1], peor, q }
  end
  table.sort(filas, function(a, b) return a[2] > b[2] end)
  for i = 1, 14 do local f = filas[i] if f then print(string.format("%6.1f ms  %s   %s", f[2], f[1], tostring(f[3]))) end end
end)
PRUEBA_FIN()
