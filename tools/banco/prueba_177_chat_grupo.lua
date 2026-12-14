-- banco: BANCO_CHAT=1
-- Prueba de la 1.7.7 (mejora 8): al grupo, solo lo que les sirve.
--
-- Con «Contarle a mi grupo cómo van mis misiones» prendido, al chat del grupo salía TODO (desconocidos leían tu
-- diario). Ahora al grupo solo sale lo de misiones que alguien más también lleva; lo tuyo sale solo en tu chat. Si el
-- juego no sabe (secreto o sin respuesta), como antes: nunca se calla sin saber.
PRUEBA_AREA("1.7.7 al grupo, solo lo que sirve")
PRUEBA_ENTRAR()
local N = AlfaNucleo

local mandados = {}
C_ChatInfo.SendChatMessage = function(texto, canal) mandados[#mandados + 1] = { texto = texto, canal = canal } end
local antesGrupo, antesMiembros = IsInGroup, GetNumSubgroupMembers
IsInGroup = function() return true end
GetNumSubgroupMembers = function() return 1 end
local lleva = function(_, q) return q == 601 end
C_QuestLog.IsUnitOnQuest = function(u, q) return lleva(u, q) end
N.PonerAjuste("party.chat", true)
N.PonerAjuste("party.chatOnlyNeeded", false)
FIRE_EVENT("GROUP_ROSTER_UPDATE")
RUN_TIMERS(3)

local function soltar(ids)
  local Cg = AlfaBase.ChatGrupo
  for _, q in ipairs(ids) do Cg.Lista("[Misión " .. q .. "]", q) end
  Cg.SoltarListas()
  for _ = 1, 20 do RUN_TIMERS(1) end
end
local function alGrupo(q)
  for _, m in ipairs(mandados) do if m.texto:find("Misión " .. q, 1, true) then return true end end
  return false
end

PASO("1. Cinco listas; party1 solo lleva la 601: al grupo solo la 601", function()
  local Cg = AlfaBase.ChatGrupo
  REVISA(Cg and Cg.QuienLleva, "falta Cg.QuienLleva (PartyChat.lua)")
  local antes = #CHAT_LINEAS(1)
  soltar({ 601, 602, 603, 604, 605 })
  REVISA(alGrupo(601), "la 601 (que party1 también lleva) no salió al grupo")
  local otras = 0
  for _, q in ipairs({ 602, 603, 604, 605 }) do if alGrupo(q) then otras = otras + 1 end end
  REVISA(otras == 0, "salieron al grupo " .. otras .. " misiones que nadie más lleva")
  REVISA(#CHAT_LINEAS(1) >= antes + 4, "lo que no salió al grupo no salió en tu chat")
end)

PASO("2. Si el juego no sabe (secreto), como antes", function()
  mandados = {}
  lleva = function() return SECRETO(false) end
  soltar({ 606, 607 })
  REVISA(alGrupo(606) and alGrupo(607), "con un secreto se calló: debía salir al grupo como antes")
end)

PASO("3. «¡Misión completada!» usa a quien la llevaba al quedar lista", function()
  local Cg = AlfaBase.ChatGrupo
  mandados = {}
  lleva = function(_, q) return q == 608 end
  soltar({ 608, 609 })
  REVISA(alGrupo(608) and not alGrupo(609), "(lista) al grupo debía salir solo la 608")
  REVISA((Cg.Cuentas.solo or 0) >= 5, "no cuenta lo que fue solo a tu chat")
  -- Al entregarla, party1 ya no la lleva (la entregó también): cuenta quién la llevaba al quedar lista.
  GetQuestLink = function(q) return "|cffffff00|Hquest:" .. q .. ":10|h[Misión " .. q .. "]|h|r" end
  lleva = function() return false end
  mandados = {}
  FIRE_EVENT("QUEST_TURNED_IN", 608, 100, 0)
  FIRE_EVENT("QUEST_TURNED_IN", 609, 100, 0)
  for _ = 1, 20 do RUN_TIMERS(1) end
  local completada608, completada609 = false, false
  for _, m in ipairs(mandados) do
    if m.texto:find("completada", 1, true) and m.texto:find("Misión 608", 1, true) then completada608 = true end
    if m.texto:find("completada", 1, true) and m.texto:find("Misión 609", 1, true) then completada609 = true end
  end
  REVISA(completada608, "«¡Misión completada!» de la 608 (que party1 llevaba) no salió al grupo")
  REVISA(not completada609, "«¡Misión completada!» de la 609 (que nadie más llevaba) salió al grupo")
end)

PASO("el ratón sigue siendo del jugador", function()
  IsInGroup, GetNumSubgroupMembers = antesGrupo, antesMiembros
  TIEMPO(5) RATON_LIMPIO("al final")
end)

PRUEBA_FIN()
