-- Prueba de la 1.9.1 (mejora 48): una sesión de cuatro horas. La memoria no crece más de 5 % entre la primera y la cuarta.
-- Cada hora se hace lo mismo: caminar entre zonas, misiones que entran y salen, botín al chat, peleas, abrir las páginas más
-- usadas, las bolsas y el mapa, una muerte. La primera hora no cuenta (se arma lo que se arma una sola vez). Se mide tras
-- recoger la basura dos veces. BANCO_FUGA_FALSA=1 guarda algo cada minuto a propósito, para ver que la prueba lo pilla.
PRUEBA_AREA("1.9.1 cuatro horas")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local HORAS = tonumber(os.getenv("BANCO_HORAS")) or 4
local FUGA = os.getenv("BANCO_FUGA_FALSA") == "1"
local fuga = {}
local ZONAS = { 1429, 1432, 1437, 1436, 1433 }
local zona = ZONAS[1]
C_Map.GetBestMapForUnit = function() return zona end
-- (cuadros de medio segundo: a 0,05 s, cuatro horas son 288 000)
local function AVANZA(s) for _ = 1, s / 0.5 do CUADRO_JUEGO(0.5) end RUN_TIMERS(1) end
local registro, QL = {}, C_QuestLog
local function vivas() local o = {} for q in pairs(registro) do o[#o + 1] = q end table.sort(o) return o end
QL.GetNumQuestLogEntries = function() return #vivas(), #vivas() end
QL.GetInfo = function(i) local q = vivas()[i] return q and { questID = q, title = "Encargo " .. q, isHeader = false, isHidden = false, level = 20 } or nil end
QL.IsOnQuest = function(q) return registro[q] ~= nil end
QL.IsComplete = function(q) return registro[q] == true end
QL.GetTitleForQuestID = function(q) return registro[q] ~= nil and ("Encargo " .. q) or nil end
QL.GetQuestObjectives = function(q) return registro[q] ~= nil and { { text = "Algo: 1/5", type = "monster", finished = registro[q] == true, numFulfilled = 1, numRequired = 5 } } or {} end
local PAGINAS = { "inicio", "planes", "rutas", "combate", "enciclopedia", "ajustes" }
local function hora(h)
  for m = 1, 12 do -- (cada vuelta, 5 minutos)
    zona = ZONAS[(m - 1) % #ZONAS + 1]
    FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
    local q = 7000 + (m - 1) % 8
    registro[q] = false FIRE_EVENT("QUEST_ACCEPTED", q) FIRE_EVENT("QUEST_LOG_UPDATE") RUN_TIMERS(2)
    N.Viaje.Destino(zona, 20 + m * 5, 40, "Punto " .. m)
    for i = 1, 5 do
      FIRE_EVENT("PLAYER_REGEN_DISABLED") AVANZA(10)
      FIRE_EVENT("CHAT_MSG_LOOT", "Recibes botín: |cffffffff|Hitem:" .. (2589 + i) .. "::::::::|h[Tela]|h|r.")
      FIRE_EVENT("PLAYER_REGEN_ENABLED") FIRE_EVENT("BAG_UPDATE_DELAYED") AVANZA(20)
    end
    registro[q] = true FIRE_EVENT("QUEST_LOG_UPDATE") RUN_TIMERS(2)
    registro[q] = nil FIRE_EVENT("QUEST_TURNED_IN", q, 100, 50) FIRE_EVENT("QUEST_LOG_UPDATE") RUN_TIMERS(2)
    pcall(N.Abrir, PAGINAS[(m - 1) % #PAGINAS + 1]) RUN_TIMERS(1)
    if Alfa.UI.Options.frame then Alfa.UI.Options.frame:Hide() end
    if m == 6 then FIRE_EVENT("PLAYER_DEAD") RUN_TIMERS(6) FIRE_EVENT("PLAYER_ALIVE") FIRE_EVENT("PLAYER_UNGHOST") end
    if FUGA then for _ = 1, 3000 do fuga[#fuga + 1] = { ("x"):rep(40) .. #fuga } end end
    AVANZA(130)
  end
  if N.Viaje.Soltar then N.Viaje.Soltar() end
  TIEMPO(5)
  collectgarbage("collect") collectgarbage("collect")
  return collectgarbage("count") / 1024
end
local mb = {}
PASO("cuatro horas seguidas sin un error", function()
  local antes = #ERRORS
  for h = 1, HORAS do mb[h] = hora(h) print(("   hora %d: %.1f MB, %d marcos"):format(h, mb[h], #ALL_FRAMES())) end
  REVISA(#ERRORS == antes, (#ERRORS - antes) .. " errores en la sesión")
end)
PASO("la memoria crece menos de 5 % de la primera hora a la última", function()
  local crece = (mb[HORAS] - mb[1]) / mb[1] * 100
  print(("MEDIDA: de %.1f a %.1f MB, %+.1f %%"):format(mb[1], mb[HORAS], crece))
  REVISA(crece < 5, ("la memoria creció %.1f %%"):format(crece))
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
