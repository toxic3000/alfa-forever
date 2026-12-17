-- Prueba de la 1.8.0 (plan, punto 16): «Cerrar mis misiones» no relee el registro.
--
-- En la 1.7.9 (notas de seguimiento, mejora 33) se vio que, en una misma ráfaga, Alfa_Rutas/Cerrar.lua
-- recorría el registro de misiones entero 14 veces: cuatro de sus funciones le preguntaban al juego cada
-- vez. Desde la 1.7.9 el Diario del núcleo lee una vez por ráfaga y comparte lo leído (N.DiarioMisiones).
-- Aquí: Cerrar.lua lee el registro una vez y lo guarda hasta el siguiente aviso del juego; sus cuentas
-- siguen bien y una misión nueva se ve en cuanto llega el aviso (nunca queda atrasado).
BANCO_CERRAR_GUARDA = true
PRUEBA_AREA("1.8.0 cerrar mis misiones, sin releer el registro")
PRUEBA_ENTRAR()
local N = AlfaNucleo

-- El registro de mentira: 12 misiones; la 9004 lista para entregar.
local LOG, ORDEN = {}, {}
local function poner(q, objs) if not LOG[q] then ORDEN[#ORDEN + 1] = q end LOG[q] = { objs = objs } end
local function obj(texto, lleva, pide) return { text = texto .. ": " .. lleva .. "/" .. pide, type = "monster", finished = lleva >= pide, numFulfilled = lleva, numRequired = pide } end
for q = 9001, 9012 do poner(q, { obj("Kobold", 1, 8) }) end
LOG[9004].objs[1] = obj("Kobold", 8, 8)
local QL = C_QuestLog
local deCerrar = 0
-- Quién lee: el primer archivo de Alfa en la pila (saltando Cliente.lua, que lee por otros).
local function quienLee()
  for linea in debug.traceback():gmatch("[^\n]+") do
    local archivo = linea:match("^%s*(Alfa[%w_]*[/\\][^:]+%.lua):")
    if archivo and not archivo:find("Cliente%.lua$") then return archivo end
  end
  return "?"
end
QL.GetNumQuestLogEntries = function()
  if quienLee():find("Rutas[/\\]Cerrar%.lua$") then deCerrar = deCerrar + 1 end
  return #ORDEN, #ORDEN
end
QL.GetInfo = function(i) local q = ORDEN[i] return q and { questID = q, title = "Misión " .. q, isHeader = false, isHidden = false, level = 10 } or nil end
QL.IsOnQuest = function(q) return LOG[q] ~= nil end
QL.GetQuestObjectives = function(q) return LOG[q] and LOG[q].objs or {} end
QL.IsComplete = function(q)
  local m = LOG[q]
  if not m then return false end
  for _, o in ipairs(m.objs) do if not o.finished then return false end end
  return true
end
QL.ReadyForTurnIn = QL.IsComplete
QL.GetLogIndexForQuestID = function(q) for i, x in ipairs(ORDEN) do if x == q then return i end end return nil end
QL.GetTitleForQuestID = function(q) return LOG[q] and ("Misión " .. q) or nil end

local function rafaga(n)
  for _ = 1, n or 5 do FIRE_EVENT("QUEST_LOG_UPDATE") end
  for _ = 1, 12 do TIEMPO_CORTO(0.25) RUN_TIMERS(1) end
end

PASO("1. Contar las listas y lo que entra a un plan lee el registro una vez", function()
  FIRE_EVENT("PLAYER_ENTERING_WORLD")
  rafaga(5)
  REVISA(type(N.DiarioMisiones()) == "table", "el Diario del núcleo no leyó el registro")
  local Cr = NS_OF("Alfa_Rutas").Cerrar
  REVISA(Cr ~= nil, "no hay Cerrar en Alfa_Rutas")
  if not Cr then return end
  deCerrar = 0
  local listas = Cr.ListasAhora()
  local quedan = Cr.QuedanParaPlan()
  local alDia = Cr.AlDia()
  REVISA(listas == 1, "debía contar 1 misión lista para entregar y contó " .. tostring(listas))
  REVISA(type(quedan) == "number", "«cuántas entran a un plan» no dio un número: " .. tostring(quedan))
  REVISA(alDia ~= nil, "Cr.AlDia no respondió")
  REVISA(deCerrar <= 1, "Cerrar.lua leyó el registro entero " .. deCerrar .. " veces (una basta)")
  print(string.format("   LECTURAS DE CERRAR.LUA: %d (listas %s, quedan %s)", deCerrar, tostring(listas), tostring(quedan)))
end)

PASO("2. Revisar tus misiones para el plan lee el registro una vez y ve las 12", function()
  local Cr = NS_OF("Alfa_Rutas").Cerrar
  if not Cr then return end
  deCerrar = 0
  local lista
  Cr.Revisar(function(l) lista = l end)
  for _ = 1, 40 do TIEMPO_CORTO(0.25) RUN_TIMERS(1) if lista then break end end
  lista = lista or Cr.Lista()
  REVISA(type(lista) == "table" and #lista == 12, "la revisión no vio las 12 misiones: " .. tostring(type(lista) == "table" and #lista or lista))
  REVISA(deCerrar <= 1, "al revisar, Cerrar.lua leyó el registro entero " .. deCerrar .. " veces (una basta)")
end)

PASO("3. Una misión nueva en el registro: tras la ráfaga, Cerrar la ve", function()
  local Cr = NS_OF("Alfa_Rutas").Cerrar
  if not Cr then return end
  REVISA(Cr.ListasAhora() == 1, "antes de la nueva debía contar 1 lista")
  poner(9013, { obj("Lobo", 5, 5) })
  -- Al momento del aviso (sin esperar a que el Diario lea), Cerrar ya no usa lo guardado.
  FIRE_EVENT("QUEST_ACCEPTED", 9013)
  REVISA(Cr.ListasAhora() == 2, "justo tras el aviso debía contar 2 listas y contó " .. tostring(Cr.ListasAhora()))
  rafaga(3)
  REVISA(Cr.ListasAhora() == 2, "tras la ráfaga debía contar 2 listas y contó " .. tostring(Cr.ListasAhora()))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
