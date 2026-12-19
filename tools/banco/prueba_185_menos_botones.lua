-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.5 (encontrar 8): Mis misiones con menos botones repetidos.
-- «Misiones cerca» salía dos veces en la misma página cuando no tenías nada listo: en la línea delgada de arriba y
-- otra vez, plegada, en «Más para tus misiones». Con algo listo, arriba va «Entregar lo listo» y el de abajo es el
-- único «Misiones cerca».
PRUEBA_AREA("1.8.5 mis misiones, menos botones")
JUGADOR_TOXIC()
local REGISTRO = { { cab = "Bosque de Elwynn" }, { 52, "Protege la frontera" }, { 106, "Joven amor" } }
local porId, ORDEN = {}, {}
for i, e in ipairs(REGISTRO) do if e[1] then porId[e[1]] = i ORDEN[#ORDEN + 1] = e[1] end end
local lista = {}
local QL = C_QuestLog
QL.IsOnQuest = function(q) return porId[q] ~= nil end
QL.ReadyForTurnIn = function(q) return lista[q] == true end
QL.IsComplete = function(q) return lista[q] == true end
QL.IsFailed = function() return false end
QL.GetQuestObjectives = function(q)
  local ok = lista[q] == true
  return porId[q] and { { text = "Colmillos: " .. (ok and 8 or 3) .. "/8", type = "item", finished = ok, numFulfilled = ok and 8 or 3, numRequired = 8 } } or {}
end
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
local function pensar() for _ = 1, 400 do RUN_TIMERS(1) end end
local function abrir()
  N.Emitir("SHOW_OPTIONS", "rutas")
  RUN_TIMERS(3) pensar()
  Ru.VerMas(true)
  RUN_TIMERS(3) pensar()
end
-- cuántos «Misiones cerca» se ven: la línea delgada de arriba, la tarjeta de arriba o una de «Más para tus misiones»
local function cuantos()
  local ui = Ru.PaginaUI
  local n, donde = 0, {}
  for _, e in ipairs(ui.otras and ui.otras.elementos or {}) do
    if e:IsShown() and e.Titulo and e.Titulo:GetText() == "Misiones cerca" then n = n + 1 donde[#donde + 1] = "más" end
  end
  local l = ui.linea
  if l and l:IsShown() and l.Boton and l.Boton:IsShown() and l.Boton.Texto and l.Boton.Texto:GetText() == "Misiones cerca" then n = n + 1 donde[#donde + 1] = "linea" end
  return n, table.concat(donde, "+")
end

PASO("sin nada listo, «Misiones cerca» sale una sola vez", function()
  abrir()
  local n, donde = cuantos()
  REVISA(n == 1, "sin nada listo salen " .. n .. " «Misiones cerca» (" .. donde .. ") y debe salir 1")
  print("MEDIDA MISIONES CERCA sin listas: " .. n .. " (" .. donde .. ")")
end)

PASO("con algo listo, el de «Más para tus misiones» es el único", function()
  lista[52] = true
  FIRE_EVENT("QUEST_LOG_UPDATE") RUN_TIMERS(3) pensar()
  abrir()
  local n, donde = cuantos()
  REVISA(n == 1 and donde == "más", "con una lista salen " .. n .. " (" .. donde .. ") y debe ser 1, el de «Más»")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
