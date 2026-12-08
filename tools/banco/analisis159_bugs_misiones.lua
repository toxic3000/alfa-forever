-- banco: BANCO_FIEL=1
-- docs/notas-1.5.9/retro-bugs.md, número 1: ¿quién toma y entrega las misiones de tu guía? (solo mide)
PRUEBA_AREA("retro misiones")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local N = AlfaNucleo
local G = AlfaGuia

local function linea(...) print("RETRO", ...) end

PASO("guía", function()
  RUN_TIMERS(10)
  local a = G.Actual()
  linea("guía abierta:", a and a.id, a and a.total, "vivo", (G.PasoVivo()))
  if not a then
    local s = G.Sugerencias(3)
    for _, f in ipairs(s) do linea("sugerida", f.id, f.titulo, f.desde, f.hasta) end
    if s[1] then linea("abrir", G.Abrir(s[1].id)) end
    RUN_TIMERS(10)
    a = G.Actual()
    linea("guía abierta:", a and a.id, a and a.total, "vivo", (G.PasoVivo()))
  end
end)

local quiere, noquiere
PASO("misiones de la guía", function()
  local a = G.Actual() if not a then return end
  local idx = G._p.IndiceMisiones(a)
  for q in pairs(idx) do
    if G.QuiereMision(q, "aceptar") and not quiere then quiere = q end
  end
  for q = 1, 9000 do if not idx[q] then local m = AlfaDatos.Mision(q) if m and q > 100 and not m.exclusiva then noquiere = q break end end end
  linea("de la guía:", quiere, "ajena:", noquiere)
end)

local acepto, entrego, saludo, charla = 0, 0, 0, 0
PASO("aceptar", function()
  AcceptQuest = function() acepto = acepto + 1 end
  QuestGetAutoAccept = function() return false end
  QuestFlagsPVP = function() return false end
  QuestIsDaily = function() return false end
  QuestIsWeekly = function() return false end
  C_QuestLog.IsQuestTrivial = function() return false end
  GetTitleText = function() return "Una misión" end
  IsShiftKeyDown = function() return false end
  for _, caso in ipairs({ { false, true }, { true, true }, { true, false } }) do
    N.PonerAjuste("comodidades.misiones", caso[1])
    N.PonerAjuste("behavior.autoAccept", caso[2])
    for _, q in ipairs({ quiere or 0, noquiere or 0 }) do
      GetQuestID = function() return q end
      acepto = 0
      FIRE_EVENT("QUEST_DETAIL")
      linea("aceptar todas:", tostring(caso[1]), "aceptar las de la guía:", tostring(caso[2]), q == quiere and "misión DE LA GUÍA" or "misión ajena", "-> AcceptQuest llamado", acepto, "veces")
    end
  end
end)

PASO("entregar", function()
  local mision
  N.PonerAjuste("behavior.autoAccept", true)
  N.PonerAjuste("behavior.autoTurnin", true)
  IsQuestCompletable = function() return true end
  CompleteQuest = function() entrego = entrego + 1 end
  GetNumQuestChoices = function() return 0 end
  GetQuestMoneyToGet = function() return 0 end
  GetNumQuestItems = function() return 0 end
  GetNumQuestCurrencies = function() return 0 end
  local premio = 0
  GetQuestReward = function() premio = premio + 1 end
  N.Cliente.EnMision = function(q) return true end
  local a = G.Actual()
  local idx = G._p.IndiceMisiones(a)
  for q in pairs(idx) do if G.QuiereMision(q, "entregar") and not mision then mision = q end end
  for _, si in ipairs({ false, true }) do
    N.PonerAjuste("comodidades.misiones", si)
    for _, q in ipairs({ mision, noquiere }) do
      GetQuestID = function() return q end
      entrego, premio = 0, 0
      FIRE_EVENT("QUEST_PROGRESS")
      FIRE_EVENT("QUEST_COMPLETE")
      linea("entregar todas:", tostring(si), q == mision and "misión DE LA GUÍA" or "misión ajena", "-> CompleteQuest", entrego, "GetQuestReward", premio)
    end
  end
end)

PASO("el remedio casero: apagar las de la guía y dejar todas", function()
  N.PonerAjuste("comodidades.misiones", true)
  N.PonerAjuste("behavior.autoTurnin", false)
  local premio, mision = 0
  for q in pairs(G._p.IndiceMisiones(G.Actual())) do if G.QuiereMision(q, "entregar") and not mision then mision = q end end
  GetQuestReward = function() premio = premio + 1 end
  GetQuestID = function() return mision end
  entrego = 0
  FIRE_EVENT("QUEST_PROGRESS")
  FIRE_EVENT("QUEST_COMPLETE")
  linea("entregar todas: true", "entregar las de la guía: false", "misión DE LA GUÍA", "-> CompleteQuest", entrego, "GetQuestReward", premio)
  N.PonerAjuste("behavior.autoTurnin", true)
end)

PASO("charla con dos misiones: una de la guía y otra ajena", function()
  N.PonerAjuste("comodidades.misiones", true)
  local sel = {}
  C_GossipInfo = C_GossipInfo or {}
  C_GossipInfo.GetActiveQuests = function() return {} end
  C_GossipInfo.GetOptions = function() return {} end
  C_GossipInfo.SelectAvailableQuest = function(q) sel[#sel + 1] = q end
  C_GossipInfo.SelectActiveQuest = function(q) sel[#sel + 1] = -q end
  C_GossipInfo.GetAvailableQuests = function() return { { questID = noquiere, frequency = 0 } } end
  FIRE_EVENT("GOSSIP_SHOW")
  linea("PNJ con una ajena -> elige", #sel)
  sel = {}
  N.Cliente.EnMision = function(q) return false end
  C_GossipInfo.GetAvailableQuests = function() return { { questID = noquiere, frequency = 0 }, { questID = quiere, frequency = 0 } } end
  FIRE_EVENT("GOSSIP_SHOW")
  linea("PNJ con una ajena y una de la guía -> elige", #sel)
end)

PRUEBA_FIN()
