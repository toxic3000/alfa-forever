-- Prueba de la 1.9.1 (huecos): lo que Comodidades hace en las ventanas del juego.
--   La recompensa que se pone sola, la línea «Conviene más» del globo, el nivel en el título de las misiones (charla,
--   saludo y ficha) y la marca del mapa de vuelo con sus escalas.
PRUEBA_AREA("1.9.1 comodidades en las ventanas del juego")
-- Lo que el juego ya tiene al entrar: las ventanas que Alfa engancha.
QuestInfo_ShowTitle = function() end
QuestInfoTitleHeader = UIParent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
QuestInfoTitleHeader:SetFont("Fonts\\FRIZQT__.TTF", 12, "")
QuestInfo_Display = function() end
GetQuestReward = function() end
GossipAvailableQuestButtonMixin = { Setup = function(self, info) self:SetText(info.title) end }
GossipActiveQuestButtonMixin = { Setup = function(self, info) self:SetText(info.title) end }
QuestFrameGreetingPanel = CreateFrame("Frame", "QuestFrameGreetingPanel", UIParent)
QuestFrameGreetingPanel:Hide()
PRUEBA_ENTRAR()
local N = AlfaNucleo
local MC = NS_OF("Alfa_Comodidades")

local dichos = {}
local imprimir = N.Imprimir
N.Imprimir = function(...) dichos[#dichos + 1] = table.concat({ ... }, " ") return imprimir(...) end
local function dicho(t) for _, x in ipairs(dichos) do if x:find(t, 1, true) then return true end end return false end

local function enlace(id) return "|cff1eff00|Hitem:" .. id .. "::::::::|h[Pieza " .. id .. "]|h|r" end
local function idDe(l) return tonumber(tostring(l):match("item:(%d+)")) end

PASO("la recompensa que eliges se pone sola al llegar, si es mejora", function()
  local puesto, tengo, pedidas = { [5] = enlace(900) }, {}, {}
  local mejora = { [901] = 25, [902] = false }
  N.PonerAjuste("qol.rewardEquip", true)
  TIEMPO(1)
  CON(N.Equipo, {
    EsMejora = function(l) local p = mejora[idDe(l)] if p then return true, 10, p end return false end,
    Comparar = function() return { ranura = 5, usable = true, puntos = 20, viejo = 10 } end,
    Info = function() return { inv = 5 } end, Activo = function() return true end,
  }, function()
    CON(N.Cliente, { CuantosObjetos = function(id) return tengo[id] or 0 end }, function()
      CON(_G, {
        GetQuestItemLink = function(tipo, i) return enlace(tipo == "choice" and (i == 1 and 901 or 902) or 903) end,
        GetNumQuestRewards = function() return 0 end,
        GetInventoryItemLink = function(_, r) return puesto[r] end,
      }, function()
        CON(C_Item, { EquipItemByName = function(l, r) pedidas[#pedidas + 1] = idDe(l) .. "@" .. r puesto[r] = l FIRE_EVENT("PLAYER_EQUIPMENT_CHANGED", r, false) end }, function()
          GetQuestReward(1)
          FIRE_EVENT("BAG_UPDATE_DELAYED") TIEMPO(1)
          REVISA(#pedidas == 0, "se la quiso poner antes de que llegara")
          tengo[901] = 1
          FIRE_EVENT("BAG_UPDATE_DELAYED") TIEMPO(1)
          REVISA(table.concat(pedidas, " ") == "901@5", "no se la puso en su ranura: " .. table.concat(pedidas, " "))
          REVISA(dicho("Te puse ") and dicho("Pieza 901") and dicho("25"), "no dijo lo que te puso y cuánto gana")
          -- (la que no es mejora se queda en la bolsa)
          pedidas = {}
          GetQuestReward(2) tengo[902] = 1
          FIRE_EVENT("BAG_UPDATE_DELAYED") TIEMPO(1)
          REVISA(#pedidas == 0, "se puso una que no es mejora")
          -- (con Mayús, tampoco)
          CON(MC.Calidad, { Mayus = function() return true end }, function() GetQuestReward(1) end)
          tengo[901] = 2
          FIRE_EVENT("BAG_UPDATE_DELAYED") TIEMPO(1)
          REVISA(#pedidas == 0, "con Mayús se la puso igual")
        end)
      end)
    end)
  end)
  N.PonerAjuste("qol.rewardEquip", nil)
end)

PASO("el globo de una recompensa a elegir dice cuál conviene", function()
  local Mj = MC.Mejoras
  local delta = { [921] = 4, [922] = 9 }
  local usable = { [921] = true, [922] = true }
  CON(_G, { AlfaDatos = { Mision = function(q) return q == 77 and { elegir = { { id = 921 }, { id = 922 }, { id = 923 } } } or nil end, ObjetosListos = function() return true end,
    FuentesDe = function(id) return id >= 921 and id <= 923 and { elegir = { 77 } } or {} end } }, function()
    CON(N.Equipo, { EsMejora = function(x) local d = delta[idDe(x)] return d ~= nil, d end,
      Comparar = function(x) return { usable = usable[idDe(x)] or false, puntos = idDe(x) } end }, function()
      CON(N.Cliente, { NombreObjeto = function(id) return "Pieza " .. id end, TituloMision = function(q) return "La misión " .. q end }, function()
        local a, b = Mj.LineaEleccion(922)
        REVISA(a == "La mejor elección" and b == "La misión 77", "la mejor no lo dice: " .. tostring(a) .. " " .. tostring(b))
        a, b = Mj.LineaEleccion(921)
        REVISA(a == "Conviene más" and b == "Pieza 922", "la otra no dice cuál conviene: " .. tostring(a) .. " " .. tostring(b))
        REVISA(Mj.LineaEleccion(930) == nil, "inventó una línea para algo que no es recompensa")
        -- (cambió tu equipo: se vuelve a juzgar)
        delta[922] = nil
        N.Emitir("ALFA_EQUIPO")
        REVISA(Mj.LineaEleccion(921) == "La mejor elección", "tu equipo cambió y sigue diciendo lo de antes")
      end)
    end)
  end)
end)

PASO("el nivel en el título: charla, saludo y ficha; apagado, el del juego", function()
  CON(C_QuestLog, { GetQuestDifficultyLevel = function(q) return ({ [11] = 12, [12] = 24, [13] = 8 })[q] end, IsEliteQuest = function(q) return q == 12 end }, function()
    local function letrero() return CreateFrame("Button", nil, UIParent) end
    local charla, activa = letrero(), letrero()
    GossipAvailableQuestButtonMixin.Setup(charla, { title = "Limpieza del campamento", questID = 11, questLevel = 12 })
    GossipActiveQuestButtonMixin.Setup(activa, { title = "|cff000000El jefe|r", questID = 12 })
    REVISA(charla:GetText() == "[12] Limpieza del campamento", "la charla: " .. tostring(charla:GetText()))
    REVISA(activa:GetText() == "|cff000000[24+] El jefe|r", "la élite, con su color: " .. tostring(activa:GetText()))
    GossipAvailableQuestButtonMixin.Setup(charla, { title = "[12] Ya lo trae", questID = 11, questLevel = 12 })
    REVISA(charla:GetText() == "[12] Ya lo trae", "lo puso dos veces: " .. charla:GetText())
    -- (el saludo de quien da varias)
    local a, b = letrero(), letrero()
    a:SetID(1) a.isActive = 1 a:SetText("La que llevas")
    b:SetID(1) b.isActive = 0 b:SetText("La nueva")
    local lista = { a, b }
    QuestFrameGreetingPanel.titleButtonPool = { EnumerateActive = function() local i = 0 return function() i = i + 1 return lista[i] end end }
    CON(_G, { GetActiveQuestID = function() return 11 end, GetAvailableQuestInfo = function() return false, 0, false, false, 13 end }, function() QuestFrameGreetingPanel:Show() end)
    REVISA(a:GetText() == "[12] La que llevas" and b:GetText() == "[8] La nueva", "el saludo: " .. a:GetText() .. " / " .. b:GetText())
    -- (la ficha de la misión)
    QuestInfoTitleHeader:SetText("Limpieza")
    CON(_G, { GetQuestID = function() return 11 end }, function() QuestInfo_Display({ elements = { QuestInfo_ShowTitle, 0, 0 } }) end)
    REVISA(QuestInfoTitleHeader:GetText() == "[12] Limpieza", "la ficha: " .. tostring(QuestInfoTitleHeader:GetText()))
    N.PonerAjuste("qol.questLevels", false)
    REVISA(a:GetText() == "La que llevas" and QuestInfoTitleHeader:GetText() == "Limpieza" and activa:GetText() == "|cff000000El jefe|r", "al apagarlo no volvió el título del juego")
    N.PonerAjuste("qol.questLevels", nil)
    REVISA(a:GetText() == "[12] La que llevas", "al prenderlo otra vez no volvió el nivel")
    QuestFrameGreetingPanel:Hide()
  end)
end)

PASO("el mapa de vuelo: la marca sobre el destino y la línea de sus escalas", function()
  local MV = MC.MapaVuelo
  local TF = CreateFrame("Frame", "TaxiFrame", UIParent)
  local ruta = CreateFrame("Frame", "TaxiRouteMap", TF)
  ruta:SetSize(300, 300) ruta:SetPoint("CENTER")
  local SITIOS = { { 50, 50 }, { 120, 90 }, { 200, 240 } }
  for i, p in ipairs(SITIOS) do
    local b = CreateFrame("Button", "TaxiButton" .. i, ruta)
    b:SetID(i) b:SetSize(12, 12) b:SetPoint("CENTER", ruta, "BOTTOMLEFT", p[1], p[2])
  end
  local trazos = {}
  local nombres = { "Orgrimmar, Durotar", "Encrucijada, Los Baldíos", "Cima del Trueno, Mulgore" }
  local ids = { { nodeID = 23, slotIndex = 1 }, { nodeID = 25, slotIndex = 2 }, { nodeID = 22, slotIndex = 3 } }
  local destino = 22
  CON(_G, {
    GetTaxiMapID = function() return 1414 end, NumTaxiNodes = function() return 3 end, TaxiNodeName = function(i) return nombres[i] end,
    TaxiNodeGetType = function() return "REACHABLE" end, TaxiNodeCost = function() return 150 end,
    GetNumRoutes = function(s) return s == 3 and 2 or 1 end,
    TaxiGetNodeSlot = function(s, k, desde) if s == 3 then return desde and k or k + 1 end return desde and 1 or s end,
    DrawLine = function(l, _, x1, y1, x2, y2) trazos[#trazos + 1] = { l = l, t = table.concat({ x1, y1, x2, y2 }, ",") } end,
    C_TaxiMap = { GetAllTaxiNodes = function() return ids end },
  }, function()
    CON(N.Viaje, { Tramos = function() return { { kind = "walk" }, { kind = "fly", nodos = { 23, 25, destino } } }, 1 end }, function()
      FIRE_EVENT("TAXIMAP_OPENED") TIEMPO(1)
      REVISA(MV.Marcado() == 3, "no marcó el destino de la ruta: " .. tostring(MV.Marcado()))
      local marca
      for _, h in ipairs({ TaxiButton3:GetChildren() }) do if h.Nombre then marca = h end end
      REVISA(marca and marca:IsShown() and marca.Nombre:GetText() == "Cima del Trueno", "la marca no está sobre Cima del Trueno")
      REVISA(#trazos == 2 and trazos[1].t == "50,50,120,90" and trazos[2].t == "120,90,200,240", "las escalas: " .. #trazos)
      -- (pasar sobre otro nodo quita la nuestra; al salir vuelve)
      FIRE(TaxiButton2, "OnEnter")
      REVISA(not trazos[1].l:IsShown() and not trazos[2].l:IsShown(), "sobre otro nodo siguen nuestras escalas")
      FIRE(TaxiButton2, "OnLeave")
      REVISA(trazos[1].l:IsShown() and MV.Dibujada() == 3, "al salir del nodo no volvieron")
      -- (la ruta cambia con el mapa abierto)
      destino = 25
      N.Emitir("ALFA_VIAJE_RUTA")
      REVISA(MV.Marcado() == 2 and marca:GetParent() == TaxiButton2 and marca.Nombre:GetText() == "Encrucijada", "la ruta cambió y la marca no")
      REVISA(trazos[1].l:IsShown() and not trazos[2].l:IsShown(), "quedó una escala del vuelo de antes")
      -- (sin la lista del juego, por el nombre)
      ids = {}
      CON(N.Viaje, { Tramos = function() return { { kind = "fly", to = { id = 22, name = "Cima del Trueno" } } }, 1 end }, function() N.Emitir("ALFA_VIAJE_RUTA") end)
      REVISA(MV.Marcado() == 3, "sin la lista de nodos no lo halló por su nombre: " .. tostring(MV.Marcado()))
      FIRE_EVENT("TAXIMAP_CLOSED")
      REVISA(not marca:IsShown() and not trazos[1].l:IsShown() and MV.Marcado() == nil, "al cerrar el mapa quedó la marca")
    end)
  end)
  TF:Hide()
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
