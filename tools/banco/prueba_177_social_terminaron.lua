-- Prueba de la 1.7.7 (mejora 15): terminaron juntos, aunque el grupo no se armara con Alfa
-- (src/Alfa_Manada/CazanContigo.lua).
--
-- Antes, «¿Salir del grupo?» solo salía si el grupo se armó con «Cazan contigo». En un grupo de desconocidos que se
-- juntó por el chat, al acabar las misiones nadie te lo ofrecía. Ahora:
--   1. entregas una que Leo llevaba contigo, pero les queda otra en común: nada
--   2. entregas la última en común: DOS MINUTOS después (no antes), un aviso con «Gracias y salir» y «Salir del grupo»
--   3. «Gracias y salir» dice «¡Gracias por el grupo!» en el chat del grupo y te saca medio segundo después
--   4. una vez por grupo; con un amigo o alguien de tu hermandad en el grupo, nada; en una instancia, nada
--   5. nada se manda al chat sin tu clic
PRUEBA_AREA("1.7.7 social terminaron")
PRUEBA_ENTRAR()
local N = AlfaNucleo
dofile("tools/banco/manada170.lua")
local T = M170
local MN = T.MN
local Cc = MN.CazanContigo

-- Leo (party1): un desconocido que se unió por el chat, sin Alfa. Lleva 101 y 102 contigo.
local enGrupo, adentro, amigo = true, false, false
local deLeo = { [101] = true, [102] = true }
local un, ue = UnitName, UnitExists
IsInGroup = function() return enGrupo end
IsInRaid = function() return false end
UnitExists = function(u) if u == "party1" then return enGrupo end return ue(u) end
UnitName = function(u) if u == "party1" then return "Leo" end return un(u) end
UnitFullName = UnitName
UnitGUID = (function(ug) return function(u) if u == "party1" then return "Player-1-00000LEO" end return ug(u) end end)(UnitGUID)
Ambiguate = function(s) return s end
C_FriendList = C_FriendList or {}
C_FriendList.IsFriend = function() return amigo end
IsGuildMember = function() return false end
IsInInstance = function() if adentro then return true, "party" end return false, "none" end
AlfaGrupo.Miembros = function() return {} end
AlfaGrupo.Hablo = function() return false end
C_QuestLog.IsUnitOnQuest = function(u, q) return u == "party1" and deLeo[q] == true end
local chat, salio = {}, 0
local function decir(t, c) chat[#chat + 1] = { t = t, c = c } end
SendChatMessage = decir
C_ChatInfo.SendChatMessage = decir
C_PartyInfo.LeaveParty = function() salio = salio + 1 enGrupo = false end
LeaveParty = C_PartyInfo.LeaveParty

local RG = NS_OF("Alfa_Rutas").RutaGrupo
local function entregar(q)
  T.log[q], deLeo[q] = nil, nil
  FIRE_EVENT("QUEST_LOG_UPDATE") -- (sin RUN_TIMERS: correría al instante la espera de dos minutos)
  if RG and RG.OlvidarRespuestas then RG.OlvidarRespuestas() end
  FIRE_EVENT("QUEST_TURNED_IN", q, 100, 0)
end
local function aviso() return T.AVISO("Terminaron juntos") end
-- (el reloj de verdad, segundo a segundo: TIEMPO y RUN_TIMERS corren al instante lo que espera)
local function esperar(s)
  BANCO_RELOJ_REAL = true
  for _ = 1, s do TIEMPO_CORTO(1) if N.Reloj.Tic then N.Reloj.Tic() end end
  BANCO_RELOJ_REAL = nil
end

FIRE_EVENT("GROUP_ROSTER_UPDATE")
T.Diario()
esperar(3)

PASO("1. les queda otra en común: nada", function()
  T.avisos = {}
  entregar(101)
  esperar(125)
  REVISA(aviso() == nil, "te ofreció salir y Leo y tú aún llevan otra misión juntos")
end)

PASO("2. la última en común: a los dos minutos, el aviso", function()
  T.avisos = {}
  entregar(102)
  esperar(60)
  REVISA(aviso() == nil, "salió antes de los dos minutos (quizá van a tomar las siguientes)")
  esperar(65)
  local a = aviso()
  if not REVISA(a, "acabaron juntos y no te ofreció salir del grupo") then return end
  local textos = {}
  for i, b in ipairs(a.acciones or {}) do textos[i] = b.texto end
  REVISA(table.concat(textos, ", ") == "Gracias y salir, Salir del grupo", "sus botones son: " .. table.concat(textos, ", "))
  REVISA(#chat == 0, "escribió en el chat sin tu clic")
end)

PASO("3. «Gracias y salir»: la línea, y luego sales", function()
  local a = aviso()
  if not a then return end
  a.acciones[1].alClic()
  REVISA(#chat == 1 and chat[1].t == "¡Gracias por el grupo!" and chat[1].c == "PARTY", "no dio las gracias en el chat del grupo")
  REVISA(salio == 0, "salió antes de que se viera la línea")
  TIEMPO(1)
  REVISA(salio == 1, "no te sacó del grupo")
end)

PASO("4. una vez por grupo; con un amigo o en una instancia, nada", function()
  -- Otro grupo (Leo vuelve): con un amigo, nada.
  enGrupo = true
  if Cc.Olvidar then Cc.Olvidar() end
  T.log[201] = { titulo = "Otra", objs = {} } deLeo[201] = true
  T.log[202] = { titulo = "Otra más", objs = {} } deLeo[202] = true
  FIRE_EVENT("GROUP_ROSTER_UPDATE") T.Diario() esperar(3)
  amigo = true
  T.avisos = {}
  entregar(201) entregar(202)
  esperar(125)
  REVISA(aviso() == nil, "te ofreció dejar un grupo con un amigo")
  amigo = false
  -- En una instancia, nada.
  T.log[206] = { titulo = "Adentro", objs = {} } deLeo[206] = true
  FIRE_EVENT("GROUP_ROSTER_UPDATE") T.Diario() esperar(3)
  adentro = true
  entregar(206)
  esperar(125)
  REVISA(aviso() == nil, "te ofreció salir dentro de una instancia")
  adentro = false
  -- Una vez por grupo.
  T.log[203] = { titulo = "Y otra", objs = {} } deLeo[203] = true
  T.log[204] = { titulo = "Y una más", objs = {} } deLeo[204] = true
  if Cc.Olvidar then Cc.Olvidar() end
  FIRE_EVENT("GROUP_ROSTER_UPDATE") T.Diario() esperar(3)
  entregar(203) entregar(204)
  esperar(125)
  REVISA(aviso(), "no salió en un grupo nuevo")
  T.avisos = {}
  T.log[205] = { titulo = "La quinta", objs = {} } deLeo[205] = true
  T.Diario() FIRE_EVENT("QUEST_ACCEPTED", 205) esperar(3)
  entregar(205)
  esperar(125)
  REVISA(aviso() == nil, "te lo preguntó dos veces en el mismo grupo")
end)

PASO("5. nada al chat sin tu clic", function()
  REVISA(#chat == 1, "escribió " .. #chat .. " líneas en el chat (solo una, la de tu clic)")
end)

-- (revisión) Lo que pedía el plan: entregar y tomar los dos la siguiente a los 30 s → nada.
PASO("6. toman juntos la siguiente a los 30 s: nada", function()
  enGrupo = true
  if Cc.Olvidar then Cc.Olvidar() end
  T.log[401] = { titulo = "La de antes", objs = {} } deLeo[401] = true
  FIRE_EVENT("GROUP_ROSTER_UPDATE") T.Diario() esperar(3)
  T.avisos = {}
  entregar(401)
  esperar(30)
  T.log[402] = { titulo = "La siguiente", objs = {} } deLeo[402] = true
  FIRE_EVENT("QUEST_LOG_UPDATE") FIRE_EVENT("QUEST_ACCEPTED", 402)
  esperar(100)
  REVISA(aviso() == nil, "te ofreció salir aunque Leo y tú ya tomaron la siguiente juntos")
end)

-- (revisión) Entregaste la última que llevabas: tu registro quedó vacío. Tampoco les queda nada en común.
PASO("7. con tu registro vacío al terminar: también sale", function()
  if Cc.Olvidar then Cc.Olvidar() end
  for q in pairs(T.log) do T.log[q], deLeo[q] = nil, nil end
  T.log[501] = { titulo = "La única", objs = {} } deLeo[501] = true
  FIRE_EVENT("GROUP_ROSTER_UPDATE") T.Diario() esperar(3)
  T.avisos = {}
  entregar(501)
  esperar(125)
  REVISA(aviso(), "entregaste la última que llevaban juntos (y ya no llevas ninguna) y no te ofreció salir")
end)

-- (revisión en contra 1.7.7) Con el chat bloqueado por el juego (C_ChatInfo.InChatMessagingLockdown), mandar la
-- línea sale como «Alfa se ha bloqueado de una acción» aunque vaya en pcall: sin la línea, y sales igual.
PASO("8. «Gracias y salir» con el chat bloqueado: sin la línea, y sales", function()
  local a = aviso()
  if not REVISA(a, "no hay aviso para probar el chat bloqueado") then return end
  local antesChat, antesSalio, antesLock = #chat, salio, C_ChatInfo.InChatMessagingLockdown
  C_ChatInfo.InChatMessagingLockdown = function() return true end
  a.acciones[1].alClic()
  TIEMPO(1)
  C_ChatInfo.InChatMessagingLockdown = antesLock
  REVISA(#chat == antesChat, "escribió en el chat del grupo con el chat bloqueado por el juego")
  REVISA(salio == antesSalio + 1, "no te sacó del grupo con el chat bloqueado")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
