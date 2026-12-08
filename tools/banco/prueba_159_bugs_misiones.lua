-- banco: BANCO_FIEL=1
-- 1.5.9 (bugs, nº 1): Alfa toma y entrega solas las misiones de tu guía. De la 1.5.0 a la 1.5.8 no
-- lo hacía nadie: el que podía se apartaba creyendo que lo hacía otro. Con la guía de verdad y los
-- eventos que manda el juego al hablar con alguien (nada de piezas de mentira).
PRUEBA_AREA("misiones de la guía")
JUGADOR_TOXIC()

-- El juego, en la ventana de una misión
local J = { q = 0, acepto = 0, completo = 0, premio = 0, elige = 0, oro = 0, mayus = false, pvp = false, repetible = {}, en = {}, sel = {} }
local function secreto0() J.acepto, J.completo, J.premio, J.elegido, J.sel = 0, 0, 0, nil, {} end
GetQuestID = function() return J.q end
AcceptQuest = function() J.acepto = J.acepto + 1 end
DeclineQuest = function() FIRE_EVENT("QUEST_FINISHED") end
CompleteQuest = function() J.completo = J.completo + 1 end
GetQuestReward = function(i) J.premio = J.premio + 1 J.elegido = i end
QuestGetAutoAccept = function() return false end
QuestFlagsPVP = function() return J.pvp end
QuestIsDaily = function() return false end
QuestIsWeekly = function() return false end
IsQuestCompletable = function() return true end
GetNumQuestChoices = function() return J.elige end
GetQuestMoneyToGet = function() return J.oro end
GetNumQuestItems = function() return 0 end
GetNumQuestCurrencies = function() return 0 end
GetTitleText = function() return "Una misión" end
IsShiftKeyDown = function() return J.mayus end
C_QuestLog = C_QuestLog or {}
C_QuestLog.IsQuestTrivial = function() return false end
C_QuestLog.IsRepeatableQuest = function(q) return J.repetible[q] == true end

PRUEBA_ENTRAR()
local N, G = AlfaNucleo, AlfaGuia
local C = N.Cliente
local enMision = C.EnMision
C.EnMision = function(q) if J.en[q] ~= nil then return J.en[q] end return enMision(q) end
C.Mayus = function() return J.mayus end

local deAqui, deLejos, entregar, ajena
PASO("con una guía de nivel abierta", function()
  RUN_TIMERS(10)
  if not G.Actual() then G.Abrir("a/humano/4") RUN_TIMERS(10) end
  local a = G.Actual()
  REVISA(a and G.PasoVivo(), "no hay guía abierta con un paso vivo")
  local vivo = G.PasoVivo()
  local idx = G._p.IndiceMisiones(a)
  for i = vivo, a.total do
    for _, o in ipairs(a.pasos[i].objetivos) do
      local q = o.mision
      if q and G.QuiereMision(q, o.tipo) then
        local d = AlfaDatos.Mision(q) or {}
        if o.tipo == "aceptar" and not d.exclusiva and not C.EnMision(q) then
          if i <= vivo + 25 and not deAqui and not G._p.Grupo(q) and (d.limite or 0) == 0 then deAqui = q end
          if i > vivo + 120 and not deLejos then deLejos = q end
        end
        if o.tipo == "entregar" and not entregar and q ~= deAqui then entregar = q end
      end
    end
  end
  for q = 101, 9000 do if not idx[q] then local m = AlfaDatos.Mision(q) if m and not m.exclusiva then ajena = q break end end end
  print("PRUEBA: guía", a.id, "paso", vivo, "toma", deAqui, "más adelante", deLejos, "entrega", entregar, "ajena", ajena)
  REVISA(deAqui and deLejos and entregar and ajena, "no encontré misiones para la prueba")
  REVISA(N.Ajuste("behavior.autoAccept") == true and N.Ajuste("behavior.autoTurnin") == true, "de fábrica no vienen prendidos los dos")
end)

local function detalle(q) secreto0() J.q = q FIRE_EVENT("QUEST_DETAIL") return J.acepto end
local function entrega(q) secreto0() J.q = q J.en[q] = true FIRE_EVENT("QUEST_PROGRESS") FIRE_EVENT("QUEST_COMPLETE") return J.completo, J.premio end

PASO("la toma, como sea que tengas «todas»", function()
  for _, todas in ipairs({ false, true }) do
    N.PonerAjuste("comodidades.misiones", todas)
    REVISA(detalle(deAqui) == 1, "con «todas» en " .. tostring(todas) .. " tomó la de la guía " .. J.acepto .. " veces, no una")
  end
  N.PonerAjuste("comodidades.misiones", false)
  N.PonerAjuste("behavior.autoAccept", false)
  REVISA(detalle(deAqui) == 0, "con todo apagado la tomó")
  N.PonerAjuste("behavior.autoAccept", true)
end)

PASO("la entrega (una recompensa, o ninguna)", function()
  for _, todas in ipairs({ false, true }) do
    N.PonerAjuste("comodidades.misiones", todas)
    local c, p = entrega(entregar)
    REVISA(c == 1 and p == 1, "con «todas» en " .. tostring(todas) .. ": " .. c .. " entregas y " .. p .. " premios, no 1 y 1")
  end
  N.PonerAjuste("comodidades.misiones", false)
  N.PonerAjuste("behavior.autoTurnin", false)
  local c, p = entrega(entregar)
  REVISA(c == 0 and p == 0, "con todo apagado la entregó")
  N.PonerAjuste("behavior.autoTurnin", true)
end)

PASO("con Mayús, todo queda en tus manos", function()
  J.mayus = true
  REVISA(detalle(deAqui) == 0, "con Mayús la tomó")
  J.en[deAqui] = true FIRE_EVENT("QUEST_FINISHED") RUN_TIMERS(2) J.en[deAqui] = nil -- (la tomaste tú)
  FIRE_EVENT("QUEST_ACCEPTED", deAqui)
  local c, p = entrega(entregar)
  REVISA(c == 0 and p == 0, "con Mayús la entregó")
  J.mayus = false
end)

PASO("lo que siempre decides tú", function()
  J.elige = 3
  local c, p = entrega(entregar)
  REVISA(c == 1 and p == 0, "con tres premios para elegir: " .. c .. " y " .. p .. " (el premio lo eliges tú)")
  J.elige = 1
  entrega(entregar)
  REVISA(J.premio == 1 and J.elegido == 1, "con un premio no lo tomó")
  J.elige = 0
  J.repetible[entregar] = true
  c, p = entrega(entregar)
  REVISA(c == 0 and p == 0, "entregó sola una que se repite")
  J.repetible[entregar] = nil
  J.pvp = true
  REVISA(detalle(deAqui) == 0, "tomó sola una de jugador contra jugador")
  J.pvp = false
  FIRE_EVENT("QUEST_ACCEPTED", deAqui) -- (la tomaste y...)
  J.oro = 500
  c, p = entrega(entregar)
  REVISA(c == 0 and p == 0, "entregó sola una que cuesta oro")
  J.oro = 0
  FIRE_EVENT("QUEST_ACCEPTED", entregar)
end)

PASO("ni lo de muy adelante ni lo ajeno", function()
  REVISA(detalle(deLejos) == 0, "tomó una de más de cien pasos adelante (llena tu bitácora)")
  REVISA(detalle(ajena) == 0, "tomó una que no es de la guía con «todas» apagado")
  N.PonerAjuste("comodidades.misiones", true)
  REVISA(N.Ajuste("ruta.soloRuta") == true and detalle(ajena) == 0, "con «solo las de mi ruta» tomó una ajena")
  N.PonerAjuste("ruta.soloRuta", false)
  REVISA(detalle(ajena) == 1, "con «todas» y sin «solo mi ruta» no tomó una ajena")
  REVISA(detalle(deAqui) == 1, "con «todas» y sin «solo mi ruta» no tomó la de la guía")
  N.PonerAjuste("ruta.soloRuta", true)
  N.PonerAjuste("comodidades.misiones", false)
end)

PASO("quien tiene varias: primero entrega, luego toma la de la guía", function()
  C_GossipInfo = C_GossipInfo or {}
  local act, dis = {}, {}
  C_GossipInfo.GetOptions = function() return {} end
  C_GossipInfo.GetActiveQuests = function() return act end
  C_GossipInfo.GetAvailableQuests = function() return dis end
  C_GossipInfo.SelectAvailableQuest = function(q) J.sel[#J.sel + 1] = q end
  C_GossipInfo.SelectActiveQuest = function(q) J.sel[#J.sel + 1] = -q end
  for _, todas in ipairs({ false, true }) do
    N.PonerAjuste("comodidades.misiones", todas)
    act, dis = {}, { { questID = ajena, frequency = 0 }, { questID = deAqui, frequency = 0 } }
    secreto0() FIRE_EVENT("GOSSIP_SHOW")
    REVISA(#J.sel == 1 and J.sel[1] == deAqui, "con «todas» en " .. tostring(todas) .. " eligió " .. tostring(J.sel[1]) .. ", no la de la guía")
    act = { { questID = entregar, isComplete = true, frequency = 0 } }
    secreto0() FIRE_EVENT("GOSSIP_SHOW")
    REVISA(#J.sel == 1 and J.sel[1] == -entregar, "con «todas» en " .. tostring(todas) .. " no entregó primero")
    act = { { questID = entregar, isComplete = false, frequency = 0 } }
    secreto0() FIRE_EVENT("GOSSIP_SHOW")
    REVISA(J.sel[1] == deAqui, "abrió una que aún no terminas")
  end
  N.PonerAjuste("comodidades.misiones", false)
  J.mayus = true
  secreto0() FIRE_EVENT("GOSSIP_SHOW")
  REVISA(#J.sel == 0, "con Mayús eligió")
  J.mayus = false
  -- la ventana de saludo
  GetNumActiveQuests = function() return 0 end
  GetNumAvailableQuests = function() return 2 end
  GetActiveTitle = function() return "x", false end
  GetAvailableQuestInfo = function(i) return false, 0, false, false, i == 2 and deAqui or ajena end
  SelectAvailableQuest = function(i) J.sel[#J.sel + 1] = i end
  secreto0() FIRE_EVENT("QUEST_GREETING")
  REVISA(#J.sel == 1 and J.sel[1] == 2, "en la ventana de saludo no eligió la de la guía")
  act, dis = {}, {}
  GetNumAvailableQuests = function() return 0 end
end)

PASO("la que rechazas o abandonas no se vuelve a tomar sola", function()
  J.mayus = true
  detalle(deAqui)
  DeclineQuest()
  J.mayus = false
  RUN_TIMERS(3)
  REVISA(detalle(deAqui) == 0, "la rechazaste y la tomó la siguiente vez")
  J.mayus = true detalle(deAqui) J.mayus = false
  FIRE_EVENT("QUEST_ACCEPTED", deAqui) -- la tomas tú
  REVISA(detalle(deAqui) == 1, "la tomaste tú y Alfa ya no la ayuda nunca más")
  J.en[deAqui] = true
  FIRE_EVENT("QUEST_ACCEPTED", deAqui)
  J.en[deAqui] = false -- la abandonas
  FIRE_EVENT("QUEST_REMOVED", deAqui)
  RUN_TIMERS(3)
  REVISA(detalle(deAqui) == 0, "la abandonaste y la tomó la siguiente vez")
  -- «La tomo otra vez» en el rastreador
  local g = G._p.DeGuia(G.Actual().id, true)
  g.tomadas = { [deAqui] = true }
  REVISA(G.ResponderPerdida(deAqui, "volver"), "«La tomo otra vez» no contestó")
  REVISA(detalle(deAqui) == 1, "dijiste «La tomo otra vez» y no la toma")
  -- entregar no es abandonar
  J.en[entregar] = false
  FIRE_EVENT("QUEST_REMOVED", entregar) FIRE_EVENT("QUEST_TURNED_IN", entregar, 100, 0)
  RUN_TIMERS(3)
  local c = entrega(entregar)
  REVISA(c == 1, "entregarla contó como abandonarla")
end)

PASO("una incompleta que cierras con «Adiós» se entrega sola cuando la terminas", function()
  IsQuestCompletable = function() return false end
  J.q = entregar
  FIRE_EVENT("QUEST_PROGRESS")
  DeclineQuest()
  IsQuestCompletable = function() return true end
  local c = entrega(entregar)
  REVISA(c == 1, "la dejó de lado")
end)

PRUEBA_FIN()
