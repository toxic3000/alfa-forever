-- banco: BANCO_CHAT=1
-- Prueba de la 1.7.9 (mejora 33): el registro de misiones se lee una vez por ráfaga.
--
-- Con cada bicho el juego manda varios QUEST_LOG_UPDATE seguidos. Las misiones con tiempo (MisionesTiempo.lua)
-- recorrían el registro entero en CADA uno, el chat de tus misiones (PartyChat.lua) una vez más por ráfaga y el
-- Diario del núcleo otra: unas 3 lecturas (o más) por ráfaga. Ahora solo lee el Diario y los otros dos usan lo
-- que él ya leyó. Lo de siempre debe seguir: la línea de tu objetivo en el chat, «lista para entregar» y el reloj
-- de la misión con tiempo (con su aviso al fallar).
PRUEBA_AREA("1.7.9 el registro, una vez por ráfaga")
PRUEBA_ENTRAR()
local N = AlfaNucleo

-- El registro de mentira: 12 misiones; la 9001 con dos objetivos, la 9002 con tiempo.
local LOG, ORDEN = {}, {}
local function poner(q, objs) if not LOG[q] then ORDEN[#ORDEN + 1] = q end LOG[q] = { objs = objs } end
local function obj(texto, lleva, pide) return { text = texto .. ": " .. lleva .. "/" .. pide, type = "monster", finished = lleva >= pide, numFulfilled = lleva, numRequired = pide } end
poner(9001, { obj("Jabalí", 0, 3), obj("Lobo", 5, 5) })
poner(9002, { obj("Araña", 0, 4) })
for q = 9003, 9012 do poner(q, { obj("Kobold", 1, 8) }) end
local inicio, fallo = GetTime(), false
local QL = C_QuestLog
local lecturas = { diario = 0, tiempo = 0, chat = 0, otros = 0 }
local otros = {}
-- Quién lee: el primer archivo de Alfa en la pila (saltando Cliente.lua, que lee por otros).
local function quienLee()
  for linea in debug.traceback():gmatch("[^\n]+") do
    local archivo = linea:match("^%s*(Alfa[%w_]*[/\\][^:]+%.lua):")
    if archivo and not archivo:find("Cliente%.lua$") then return archivo end
  end
  return "?"
end
QL.GetNumQuestLogEntries = function()
  local a = quienLee()
  if a:find("MisionesTiempo%.lua$") then lecturas.tiempo = lecturas.tiempo + 1
  elseif a:find("PartyChat%.lua$") then lecturas.chat = lecturas.chat + 1
  elseif a:find("Nucleo[/\\]Diario%.lua$") then lecturas.diario = lecturas.diario + 1
  else lecturas.otros = lecturas.otros + 1 otros[a] = (otros[a] or 0) + 1 end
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
QL.IsFailed = function(q) return q == 9002 and fallo end
QL.GetTimeAllowed = function(q) if q == 9002 and LOG[q] then return 600, GetTime() - inicio end return nil end
QL.GetLogIndexForQuestID = function(q) for i, x in ipairs(ORDEN) do if x == q then return i end end return nil end
QL.GetTitleForQuestID = function(q) return LOG[q] and ("Misión " .. q) or nil end
GetQuestLink = function(q) return "|cffffff00|Hquest:" .. q .. ":10|h[Misión " .. q .. "]|h|r" end

local function rafaga(n)
  for _ = 1, n or 5 do FIRE_EVENT("QUEST_LOG_UPDATE") end
  for _ = 1, 12 do TIEMPO_CORTO(0.25) RUN_TIMERS(1) end
end
local function cero() for k in pairs(lecturas) do lecturas[k] = 0 end for k in pairs(otros) do otros[k] = nil end end
local function dijo(s)
  for _, l in ipairs(CHAT_LINEAS(1)) do if tostring(l.texto):find(s, 1, true) then return true end end
  return false
end

PASO("1. Al entrar, el reloj de la misión con tiempo corre", function()
  FIRE_EVENT("PLAYER_ENTERING_WORLD")
  rafaga(1)
  TIEMPO(7) -- (pasa la calma del chat: lo que ya estaba hecho no se dice)
  local Tm = NS_OF("Alfa_Comodidades").MisionesTiempo
  REVISA(Tm and Tm.Queda(9002) and Tm.Queda(9002) > 500, "la misión con tiempo no cuenta su reloj: " .. tostring(Tm and Tm.Queda(9002)))
end)

PASO("2. Una ráfaga de 5 avisos del juego: el registro se lee una sola vez", function()
  cero()
  LOG[9001].objs[1] = obj("Jabalí", 1, 3)
  rafaga(5)
  REVISA(lecturas.diario == 1, "el Diario leyó el registro " .. lecturas.diario .. " veces en una ráfaga (debía ser 1)")
  REVISA(lecturas.tiempo == 0, "las misiones con tiempo leyeron el registro entero " .. lecturas.tiempo .. " veces en la ráfaga (debían usar lo del Diario)")
  REVISA(lecturas.chat == 0, "el chat de tus misiones leyó el registro entero " .. lecturas.chat .. " veces en la ráfaga (debía usar lo del Diario)")
  local l = {}
  for a, n in pairs(otros) do l[#l + 1] = a .. " " .. n end
  table.sort(l)
  print(string.format("   LECTURAS POR RÁFAGA: Diario %d, con tiempo %d, chat %d (otros: %s)", lecturas.diario, lecturas.tiempo, lecturas.chat, table.concat(l, ", ")))
end)

PASO("3. Lo de siempre sigue: tu objetivo y «lista para entregar» en el chat", function()
  LOG[9002].objs[1] = obj("Araña", 4, 4) -- (la con tiempo: lista)
  LOG[9003].objs[1] = obj("Kobold", 3, 8) -- (otra misión avanza en la misma ráfaga)
  rafaga(4)
  TIEMPO(4)
  REVISA(dijo("Misión 9002") and dijo("lista para entregar"), "«lista para entregar» no salió en tu chat")
  LOG[9001].objs[1] = obj("Jabalí", 3, 3)
  LOG[9001].objs[2] = obj("Lobo", 5, 5)
  LOG[9004].objs[1] = obj("Kobold", 8, 8)
  rafaga(5)
  TIEMPO(4)
  REVISA(dijo("Misión 9004"), "el objetivo terminado de la 9004 no salió en tu chat")
end)

PASO("4. La misión con tiempo que falla lo dice, sin leer el registro entero", function()
  LOG[9002].objs[1] = obj("Araña", 3, 4)
  fallo = true
  cero()
  rafaga(5)
  TIEMPO(2)
  REVISA(dijo("se acabó el tiempo"), "al fallar la misión con tiempo no lo dijo")
  local Tm = NS_OF("Alfa_Comodidades").MisionesTiempo
  REVISA(Tm.Queda(9002) == nil, "la fallida sigue contando")
  REVISA(lecturas.tiempo == 0 and lecturas.chat == 0, string.format("leyeron el registro entero: con tiempo %d, chat %d", lecturas.tiempo, lecturas.chat))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
