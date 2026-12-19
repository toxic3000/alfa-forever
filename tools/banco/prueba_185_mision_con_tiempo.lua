-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.5 (encontrar 3): una misión con tiempo dice cuánto le queda en su renglón de Mis misiones.
-- Antes la cuenta atrás solo se veía en la flecha y en el recuadro; en la lista de Mis misiones, nada.
PRUEBA_AREA("1.8.5 misión con tiempo")
JUGADOR_TOXIC()
local ELWYNN = "Bosque de Elwynn"
local REGISTRO = { { cab = ELWYNN }, { 52, "Protege la frontera" }, { 106, "Joven amor" } }
local porId, ORDEN = {}, {}
for i, e in ipairs(REGISTRO) do if e[1] then porId[e[1]] = i ORDEN[#ORDEN + 1] = e[1] end end
local QL = C_QuestLog
QL.IsOnQuest = function(q) return porId[q] ~= nil end
QL.ReadyForTurnIn = function() return false end
QL.IsComplete = function() return false end
QL.IsFailed = function() return false end
QL.GetQuestObjectives = function(q) return porId[q] and { { text = "Colmillos: 3/8", type = "item", finished = false, numFulfilled = 3, numRequired = 8 } } or {} end
QL.GetNumQuestLogEntries = function() return #REGISTRO, #ORDEN end
QL.GetLogIndexForQuestID = function(q) return porId[q] end
QL.IsQuestFlaggedCompleted = function() return false end
QL.GetTitleForQuestID = function(q) return porId[q] and REGISTRO[porId[q]][2] or nil end
QL.GetQuestDifficultyLevel = function() return 30 end
QL.GetInfo = function(i)
  local e = REGISTRO[i]
  if not e then return nil end
  if e.cab then return { title = e.cab, isHeader = true, isHidden = false, level = 0 } end
  return { questID = e[1], title = e[2], isHeader = false, isHidden = false, level = 30 }
end
QL.GetNextWaypoint = nil
PRUEBA_ENTRAR()
FIEL_POSICION_MAPA(1429, 0.45, 0.5)
FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
FIRE_EVENT("QUEST_LOG_UPDATE")
RUN_TIMERS(3)
AlfaDatos.Cargar()
local N = AlfaNucleo
local Ru = NS_OF("Alfa_Rutas")
local C = AlfaComodidades
local quedan = 240
C.TiempoMision = function(q) if q == 52 then return quedan end return nil end

local function pensar() for _ = 1, 400 do RUN_TIMERS(1) end end
local function textos()
  local out = {}
  local ui = Ru.PaginaUI
  for _, g in ipairs(ui and ui.grupos or {}) do
    for _, e in ipairs(g.rej and g.rej.elementos or {}) do
      if e:IsShown() then out[#out + 1] = tostring(e.Titulo and e.Titulo:GetText()) .. " :: " .. tostring(e.Texto and e.Texto:GetText()) end
    end
  end
  return table.concat(out, " | ")
end
local function fila(trozo)
  for _, g in ipairs(Ru.PaginaUI and Ru.PaginaUI.grupos or {}) do
    for _, e in ipairs(g.rej and g.rej.elementos or {}) do
      if e:IsShown() and tostring(e.Titulo and e.Titulo:GetText()):find(trozo, 1, true) then return tostring(e.Texto and e.Texto:GetText()) end
    end
  end
end

PASO("la misión con tiempo dice cuánto le queda; la otra, nada", function()
  N.Emitir("SHOW_OPTIONS", "rutas")
  RUN_TIMERS(3) pensar()
  local con, sin = fila("Protege la frontera"), fila("Joven amor")
  REVISA(con and con:find("Quedan 4 min", 1, true), "el renglón de la misión con tiempo no dice «Quedan 4 min»: " .. tostring(con) .. "  (" .. textos() .. ")")
  REVISA(sin and not sin:find("Quedan", 1, true), "la otra misión dice que le queda tiempo: " .. tostring(sin))
end)

PASO("mientras corre el reloj, la página se repinta sola (cada 15 s, no cada segundo)", function()
  quedan = 100
  local antes = fila("Protege la frontera")
  N.Emitir("QUEST_TIMER") RUN_TIMERS(1)
  RUN_TIMERS(20) N.Emitir("QUEST_TIMER") RUN_TIMERS(3) pensar()
  local ahora = fila("Protege la frontera")
  REVISA(ahora and ahora:find("Quedan 2 min", 1, true), "la cuenta no se puso al día: antes «" .. tostring(antes) .. "», ahora «" .. tostring(ahora) .. "»")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
