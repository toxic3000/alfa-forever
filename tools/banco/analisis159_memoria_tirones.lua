-- banco: BANCO_FIEL=1
-- Análisis de la 1.5.9 (memoria): qué cuadro de Alfa se pasa. Con la cuenta de verdad (BANCO_GUARDADAS), dispara cada suceso de
-- una sesión (pantalla de carga, pelea, misión, bolsas, ventanas del juego, salir...) y enseña cada oyente, reloj u OnUpdate
-- que tardó UMBRAL ms o más (en el juego de Toxic, por ~2,5: entrar son 25 ms en el banco y 62-73 allá).
PRUEBA_AREA("1.5.9 memoria, los tirones")
local UMBRAL = tonumber(os.getenv("MEMORIA_UMBRAL") or "") or 4
local format = string.format
JUGADOR_TOXIC()
local cam = CAMINANTE({ c = 0, wx = -3827.93, wy = -831.90, fps = 30, vel = VEL_MONTADO })
ENTRAR_FIEL({ asentado = true })
CUADROS_JUEGO(20, 30)
local que = "?"
local B = AlfaBase
local function up(fn, nombre) for i = 1, 80 do local n, v = debug.getupvalue(fn, i) if not n then return nil end if n == nombre then return v, i end end end
local oyentes = up(B.Evento, "oyentes")
local en = B.marcoEventos._scripts.OnEvent
for i = 1, 60 do local n = debug.getupvalue(en, i) if not n then break end if n == "LENTO" then debug.setupvalue(en, i, UMBRAL) end end
local peor = {}
local function anota(ms, quien)
  local k = que .. " | " .. quien
  if not peor[k] or ms > peor[k] then peor[k] = ms end
end
B.AlLento = function(ev, i, ms)
  local o = oyentes[ev] and oyentes[ev][i]
  local inf = o and debug.getinfo(o.fn, "S")
  anota(ms, format("evento %s #%d  %s:%s", ev, i, inf and inf.source:gsub("^@", "") or "?", tostring(inf and inf.linedefined)))
end
PERFIL_ON = true
PERFIL_RELOJ = function() return debugprofilestop() / 1000 end
local sumar = PERFIL_SUMAR
PERFIL_SUMAR = function(clave, dt, m0)
  if dt * 1000 >= UMBRAL and not clave:find("Eventos.lua") and not clave:find("api.lua") then anota(dt * 1000, clave) end
  return sumar(clave, dt, m0)
end
local function caso(nombre, fn)
  que = nombre
  local t0 = debugprofilestop()
  local ok, e = pcall(fn)
  local ms = debugprofilestop() - t0
  if not ok then print("TIRON error en " .. nombre .. ": " .. tostring(e)) end
  if ms >= UMBRAL then anota(ms, "TODO el suceso") end
  que = nombre .. " (los 4 s de después)"
  CUADROS_JUEGO(4, 30)
end
local function ev(...) local a = { ... } return function() FIRE_EVENT(unpack(a)) end end
caso("PANTALLA DE CARGA, otro continente", function() PANTALLA_DE_CARGA(1, -3825.4, -4516.6) end)
caso("PANTALLA DE CARGA, de vuelta", function() PANTALLA_DE_CARGA(0, -3827.93, -831.90) end)
for _, x in ipairs({ { "ZONE_CHANGED_NEW_AREA" }, { "ZONE_CHANGED" }, { "ZONE_CHANGED_INDOORS" }, { "PLAYER_REGEN_DISABLED" }, { "PLAYER_REGEN_ENABLED" },
  { "QUEST_ACCEPTED", 1, 285 }, { "QUEST_LOG_UPDATE" }, { "QUEST_WATCH_UPDATE", 285 }, { "UNIT_QUEST_LOG_CHANGED", "player" }, { "QUEST_TURNED_IN", 285, 1000, 100 }, { "QUEST_REMOVED", 285 },
  { "QUEST_DETAIL" }, { "QUEST_PROGRESS" }, { "QUEST_COMPLETE" }, { "QUEST_FINISHED" }, { "GOSSIP_SHOW" }, { "GOSSIP_CLOSED" },
  { "BAG_UPDATE", 0 }, { "BAG_UPDATE_DELAYED" }, { "PLAYER_MONEY" }, { "PLAYER_EQUIPMENT_CHANGED", 16, false }, { "UNIT_INVENTORY_CHANGED", "player" },
  { "PLAYER_LEVEL_UP", 36 }, { "SPELLS_CHANGED" }, { "LEARNED_SPELL_IN_TAB", 100 }, { "SKILL_LINES_CHANGED" }, { "UPDATE_FACTION" }, { "PLAYER_XP_UPDATE", "player" },
  { "TRAINER_SHOW" }, { "TRAINER_CLOSED" }, { "MERCHANT_SHOW" }, { "MERCHANT_CLOSED" }, { "BANKFRAME_OPENED" }, { "BANKFRAME_CLOSED" }, { "MAIL_SHOW" }, { "MAIL_CLOSED" },
  { "AUCTION_HOUSE_SHOW" }, { "AUCTION_HOUSE_CLOSED" }, { "TRADE_SKILL_SHOW" }, { "TRADE_SKILL_LIST_UPDATE" }, { "TRADE_SKILL_CLOSE" }, { "TAXIMAP_OPENED" }, { "TAXIMAP_CLOSED" },
  { "LOOT_READY" }, { "LOOT_OPENED" }, { "LOOT_CLOSED" }, { "GROUP_ROSTER_UPDATE" }, { "GUILD_ROSTER_UPDATE", true }, { "FRIENDLIST_UPDATE" }, { "PLAYER_DEAD" }, { "PLAYER_ALIVE" }, { "PLAYER_UNGHOST" },
  { "ENCOUNTER_START", 610, "Jefe", 1, 5 }, { "ENCOUNTER_END", 610, "Jefe", 1, 5, 1 }, { "PLAYER_TARGET_CHANGED" }, { "UPDATE_MOUSEOVER_UNIT" }, { "UNIT_AURA", "player" }, { "PLAYER_CONTROL_GAINED" },
  { "CVAR_UPDATE", "uiScale", "1" }, { "DISPLAY_SIZE_CHANGED" }, { "UI_SCALE_CHANGED" }, { "PLAYER_UPDATE_RESTING" }, { "HEARTHSTONE_BOUND" }, { "CALENDAR_UPDATE_EVENT_LIST" }, { "TIME_PLAYED_MSG", 1000000, 1000 } }) do
  caso(table.concat({ x[1] }, " "), ev(unpack(x)))
end
caso("LA M (mapa del juego)", function() if WorldMapFrame and WorldMapFrame.Show then WorldMapFrame:Show() end end)
caso("cerrar la M", function() if WorldMapFrame and WorldMapFrame.Hide then WorldMapFrame:Hide() end end)
for _, c in ipairs({ "", "mapa", "enciclopedia", "ficha", "conseguir", "rutas", "mision", "companeros", "perdi", "errores", "rendimiento", "confirmar", "bolsas", "pesca", "talentos" }) do
  caso("/alfa " .. c, function() SlashCmdList.ALFA(c) end)
end
caso("PLAYER_LOGOUT", ev("PLAYER_LOGOUT"))
local l = {}
for k, ms in pairs(peor) do l[#l + 1] = { k, ms } end
table.sort(l, function(a, b) return a[2] > b[2] end)
for i = 1, math.min(60, #l) do print(format("TIRON %6.1f ms  %s", l[i][2], l[i][1])) end
PRUEBA_FIN()
