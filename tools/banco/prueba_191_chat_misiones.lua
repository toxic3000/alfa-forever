-- Prueba de la 1.9.1 (mejora 46): el chat de tus misiones (motor/Alfa/Quests/PartyChat.lua) de punta a punta (27 %).
-- El registro cambia de verdad (objetivos, lista, entregada), el objeto que inicia una misión, quién tiene Alfa, el filtro del
-- chat del grupo, los textos largos y los nombres con acentos, y lo que llega secreto.
PRUEBA_AREA("1.9.1 chat de misiones")
rawset(_G, "LOOT_ITEM_SELF", "Recibes botín: %s.")
rawset(_G, "LOOT_ITEM_SELF_MULTIPLE", "Recibes botín: %sx%d.")
local mis = {}
local function pon(q, objetivos) mis[q] = objetivos end
PRUEBA_ENTRAR()
local N, B = AlfaNucleo, AlfaBase
local Cg, Cl = B.ChatGrupo, B.Cliente
local dichas = {}
local LC = B.LineaChat
B.LineaChat = function(t, c) dichas[#dichas + 1] = t return LC(t, c) end
local function dijo(t) for _, x in ipairs(dichas) do if x:find(t, 1, true) then return true end end return false end
local lista = {}
Cl.MisionesDelDiario = function() local l = {} for q in pairs(mis) do l[#l + 1] = q end return l end
Cl.ObjetivosMision = function(q) return mis[q] end
Cl.ListaParaEntregar = function(q) return lista[q] == true end
Cl.EnMision = function(q) return mis[q] ~= nil end
Cl.TituloMision = function(q) return ({ [901] = "Pieles [de] lobo", [902] = "La carta" })[q] end
GetQuestLink = function() return nil end
N.DiarioMisiones = Cl.MisionesDelDiario
local estado = 0
N.DiarioEstado = function() return tostring(estado) end
local registro = {}
local AD = N.AlDiario
N.AlDiario = function(id, fn) registro[id] = fn return AD(id, fn) end
local grupo, banda, n = false, false, 0
IsInGroup = function(c) return c == nil and grupo end
IsInRaid = function() return banda end
GetNumSubgroupMembers = function() return n end
local function espera(s) for _ = 1, s or 8 do RUN_TIMERS(1) end end
local function diario() estado = estado + 1 if registro["motor.chatMisiones"] then registro["motor.chatMisiones"]() end espera() end
local function obj(texto, van, de) return { text = texto .. ": " .. van .. "/" .. de, numFulfilled = van, numRequired = de, finished = van >= de } end

PASO("la línea: cabe siempre y no parte una letra con acento", function()
  REVISA(Cg.LineaObjetivos("[M]", {}) == nil, "sin objetivos dijo algo")
  REVISA(Cg.LineaObjetivos("[M]", { "Pieles 5/5", "Lobos 8/8" }) == "[M] Pieles 5/5, Lobos 8/8", "dos objetivos")
  local largos = {}
  for i = 1, 30 do largos[i] = "Colmillo de jabalí número " .. i .. " 8/8" end
  local l = Cg.LineaObjetivos("[Misión]", largos)
  REVISA(l and #l <= 255 and l:find("…", 1, true), "no se corta en 255: " .. tostring(l and #l))
  for k = 0, 3 do
    local x = Cg.LineaObjetivos("[M]", { ("x"):rep(k) .. ("ñ"):rep(200) })
    REVISA(x and #x <= 255 and x:gsub("…", ""):gsub("ñ", ""):find("[\128-\255]") == nil, "partió una letra con acento")
  end
  REVISA(Cg.LineaObjetivos(("m"):rep(260), { "a" }) == nil, "un título que no cabe")
end)
PASO("el registro: aprende callado, dice el objetivo que acabas y la misión lista", function()
  banda = true FIRE_EVENT("GROUP_ROSTER_UPDATE")
  banda = false FIRE_EVENT("GROUP_ROSTER_UPDATE") -- (vuelve a escuchar, ahora con lo de esta prueba)
  espera(15)
  REVISA(registro["motor.chatMisiones"] ~= nil and Cg.PorDiario(), "no escucha el diario")
  TIEMPO(20)
  pon(901, { obj("Pieles", 1, 5), obj("Colmillos", 0, 3) })
  dichas = {}
  diario()
  REVISA(#dichas == 0, "dijo algo de una misión recién vista: " .. tostring(dichas[1]))
  pon(901, { obj("Pieles", 5, 5), obj("Colmillos", 0, 3) })
  diario()
  REVISA(dijo("Pieles") and dijo("5/5"), "no dijo el objetivo: " .. tostring(dichas[1]))
  REVISA(not dijo("Colmillos"), "dijo uno que no acabas")
  local van = #dichas
  diario()
  REVISA(#dichas == van, "lo repitió")
  pon(901, { obj("Pieles", 5, 5), obj("Colmillos", 3, 3) })
  lista[901] = true
  dichas = {}
  diario()
  REVISA(#dichas == 1, "lista para entregar: " .. #dichas .. " líneas")
  REVISA(Cg.DichaEnChat(901) and not Cg.DichaEnChat(902), "no sabe que ya se leyó")
  dichas = {}
  FIRE_EVENT("QUEST_TURNED_IN", 901, 100, 10) FIRE_EVENT("QUEST_TURNED_IN", 901, 100, 10)
  espera()
  REVISA(#dichas == 1, "la entregada salió " .. #dichas .. " veces")
  pon(901, nil) lista[901] = nil
  diario()
end)
PASO("el objeto que inicia una misión", function()
  N.PonerAjuste("party.chatLoot", true)
  B.Emitir("SETTING_CHANGED", "party.chatLoot")
  local ranuras, id, info = C_Container.GetContainerNumSlots, C_Container.GetContainerItemID, C_Container.GetContainerItemQuestInfo
  C_Container.GetContainerNumSlots = function(b) return b == 0 and 4 or 0 end
  C_Container.GetContainerItemID = function(b, r) return b == 0 and r == 2 and 7777 or nil end
  C_Container.GetContainerItemQuestInfo = function() return { questID = 902, isActive = false } end
  Cl.MisionHecha = function() return false end
  Cl.PedirMision = function() end
  dichas = {}
  local enlace = "|cffffffff|Hitem:7777::::::::10:::::|h[Una carta manchada]|h|r"
  FIRE_EVENT("CHAT_MSG_LOOT", LOOT_ITEM_SELF:format(enlace))
  espera()
  REVISA(dijo("La carta") and dijo("carta manchada"), "no dijo la misión del objeto: " .. tostring(dichas[1]))
  local van = #dichas
  FIRE_EVENT("CHAT_MSG_LOOT", LOOT_ITEM_SELF:format(enlace)) FIRE_EVENT("CHAT_MSG_LOOT", "Otro texto") espera()
  REVISA(#dichas == van, "lo dijo otra vez")
  C_Container.GetContainerNumSlots, C_Container.GetContainerItemID, C_Container.GetContainerItemQuestInfo = ranuras, id, info
  N.PonerAjuste("party.chatLoot", false)
  B.Emitir("SETTING_CHANGED", "party.chatLoot")
end)
PASO("quién del grupo tiene Alfa", function()
  grupo, n = true, 2
  Cl.NombreCompleto = function(u) return ({ party1 = "Ana-Reino", party2 = "Beto-Reino" })[u] end
  Cl.NombreRemitente = function(x) return x end
  REVISA(not Cg.TodosConAlfa(), "sin saber de nadie dijo que todos")
  FIRE_EVENT("CHAT_MSG_ADDON", "Alfa", "x", "PARTY", "Ana-Reino")
  FIRE_EVENT("CHAT_MSG_ADDON", "Otro", "x", "PARTY", "Beto-Reino")
  REVISA(not Cg.TodosConAlfa(), "contó el mensaje de otro addon")
  FIRE_EVENT("CHAT_MSG_ADDON", "Alfa", "x", "PARTY", "Beto-Reino")
  REVISA(Cg.TodosConAlfa(), "los dos tienen Alfa y no lo sabe")
  n = 1 FIRE_EVENT("GROUP_ROSTER_UPDATE") n = 2
  REVISA(not Cg.TodosConAlfa(), "se acuerda de quien se fue")
  grupo, n = false, 0
  FIRE_EVENT("GROUP_LEFT")
  REVISA(not Cg.TodosConAlfa(), "solo y dice que todos")
end)
PASO("la marca de Alfa en el chat del grupo", function()
  REVISA(Cg.Marca("hola a todos") == nil and Cg.Marca(nil) == nil, "marcó lo que no es de Alfa")
  REVISA(Cg.Local("hola"):find("hola", 1, true), "la línea local perdió el texto")
  local s = "secreto"
  local antes = issecretvalue
  issecretvalue = function(v) return v == s end
  REVISA(Cg.Marca(s) == nil, "leyó un texto secreto")
  issecretvalue = antes
end)
PASO("en banda se calla", function()
  banda, grupo = true, true
  FIRE_EVENT("GROUP_ROSTER_UPDATE")
  dichas = {}
  FIRE_EVENT("QUEST_TURNED_IN", 902, 1, 1) espera()
  REVISA(#dichas == 0, "habló en una banda")
  banda, grupo = false, false
  FIRE_EVENT("GROUP_ROSTER_UPDATE")
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
