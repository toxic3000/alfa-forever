-- Prueba de la 1.4.0 (plan 75): un día de juego completo, como lo juega
-- cualquiera, con lo que el juego esconde en combate y en mazmorras en
-- secreto (SECRETOS_PRENDER). tools/prueba.py la corre con las demás.
--   entrar · seguir la guía · tomar y entregar misiones · «Cerrar mis
--   misiones» · viajar en barco · recolectar con ruta · combate · mazmorra ·
--   morir y revivir · bolsas (ordenar, vender) · pesca · Dos pantallas ida y
--   vuelta · /reload · salir; y los relojes corriendo un buen rato.
-- Falla con cualquier error de Lua, con una acción que el juego bloquearía
-- (ADDON_ACTION_BLOCKED: un marco protegido tocado en combate, una función
-- restringida, algo mandado solo al chat de otros) y si los marcos, los
-- ganchos o los relojes crecen de un día al siguiente (fugas).
local CL__antes = {} for k, v in pairs(AlfaNucleo.Cliente) do CL__antes[k] = v end -- 1.4.8: los módulos leen N.Cliente; lo fingido en Compat se copia ahí
local pasos = 0
local DIAS = 7
local function step(nombre, fn, ...)
  pasos = pasos + 1
  local antes = #ERRORS
  local ok, e = xpcall(fn, debug.traceback, ...)
  if not ok then NOTE("paso " .. nombre, e) end
  if #ERRORS > antes then
    print("FALLA EN: " .. nombre)
    for i = antes + 1, #ERRORS do print("   " .. tostring(ERRORS[i]):sub(1, 900)) end
  end
end
local function check(cond, msg) if not cond then NOTE("1.4.0 dia", msg) end end
local function T(n) for _ = 1, n or 2 do RUN_TIMERS(2) end end

PANTALLA_SIMULADA(3840, 1080)

---------------------------------------------------------------------------
-- El juego de mentira: lo que el banco no trae
---------------------------------------------------------------------------
local function falta(nombre, fn) if rawget(_G, nombre) == nil then rawset(_G, nombre, fn) end end
local enCombate, muerto, fantasma, adentro, enGrupo = false, false, false, false, false
local function esGrupo(u) return enGrupo and (u == "party1" or u == "raid1") end
falta("UnitIsDead", function(u) return u == "player" and muerto and not fantasma end)
falta("UnitIsGhost", function(u) return u == "player" and fantasma end)
-- (1.5.0: la muerte del jugador la lleva el juego fiel, fiel.lua: FIEL_MORIR, FIEL_LIBERAR,
-- FIEL_VOLVER_AL_CUERPO; UnitIsDead/UnitIsGhost/UnitIsDeadOrGhost dicen lo mismo que sus eventos)
if not rawget(_G, "FIEL_MORIR") then UnitIsDeadOrGhost = function(u) return u == "player" and (muerto or fantasma) end end
falta("UnitCanAttack", function(_, u) return u == "target" end)
falta("UnitCanAssist", function(_, u) return u ~= "target" end)
falta("UnitIsFriend", function(_, u) return u ~= "target" end)
falta("UnitIsEnemy", function(_, u) return u == "target" end)
falta("UnitReaction", function(_, u) return u == "target" and 2 or 5 end)
falta("UnitIsConnected", function() return true end)
falta("UnitIsPlayer", function(u) return u == "player" or esGrupo(u) end)
falta("UnitInParty", function(u) return esGrupo(u) end)
falta("UnitInRaid", function() return nil end)
falta("UnitIsGroupLeader", function(u) return u == "player" end)
falta("UnitIsGroupAssistant", function() return false end)
falta("UnitGroupRolesAssigned", function() return "DAMAGER" end)
falta("UnitInRange", function() return true, true end)
falta("UnitIsTapDenied", function() return false end)
falta("UnitIsVisible", function() return true end)
falta("UnitIsPVP", function() return false end)
falta("UnitClassification", function(u) return u == "target" and "elite" or "normal" end)
falta("UnitCreatureType", function(u) return u == "target" and "Bestia" or nil end)
falta("UnitCreatureFamily", function() return nil end)
falta("UnitPowerType", function() return 1, "RAGE" end)
falta("UnitHealth", function() return 900 end)
falta("UnitHealthMax", function() return 1000 end)
falta("UnitHealthPercent", function() return 0.9 end)
falta("UnitPower", function() return 40 end)
falta("UnitPowerMax", function() return 100 end)
falta("UnitPowerPercent", function() return 0.4 end)
falta("UnitGetIncomingHeals", function() return 0 end)
falta("UnitThreatSituation", function() return 1 end)
falta("UnitDetailedThreatSituation", function() return false, 1, 60, 60, 1000 end)
falta("UnitCastingInfo", function() return nil end)
falta("UnitChannelInfo", function() return nil end)
falta("GetComboPoints", function() return 0 end)
falta("GetRaidTargetIndex", function() return nil end)
falta("UnitIsUnit", function(a, b) return a == b end)
falta("UnitPlayerControlled", function(u) return u == "player" or esGrupo(u) end)
falta("UnitIsCharmed", function() return false end)
falta("UnitIsAFK", function() return false end)
falta("UnitIsDND", function() return false end)
falta("GetInstanceInfo", function()
  if adentro then return "Las Minas de la Muerte", "party", 1, "Normal", 5, 0, false, 36 end
  return "Kalimdor", "none", 0, "", 0, 0, false, 1
end)
UnitAffectingCombat = function(u) return u == "player" and enCombate end
InCombatLockdown = function() return enCombate end
IsInInstance = function() if adentro then return true, "party" end return false, "none" end
IsInGroup = function() return enGrupo end
GetNumGroupMembers = function() return enGrupo and (adentro and 5 or 2) or 0 end
local exists0, name0, guid0 = UnitExists, UnitName, UnitGUID
local hayObjetivo = false
UnitExists = function(u) return u == "player" or (u == "target" and hayObjetivo) or esGrupo(u) or exists0(u) end
UnitName = function(u)
  if u == "target" and hayObjetivo then return "Jabaespín guardián", nil end
  if esGrupo(u) then return "Nimzy", nil end
  return name0(u)
end
UnitGUID = function(u)
  if u == "target" and hayObjetivo then return "Creature-0-4372-0-17-3113-0000123456" end
  if esGrupo(u) then return "Player-1-0002" end
  return guid0(u)
end

-- Posición del jugador (Durotar) que cambia durante el día.
local PX, PY, MAPA = 0.52, 0.44, 1411
C_Map.GetBestMapForUnit = function() return MAPA end
C_Map.GetPlayerMapPosition = function() return { x = PX, y = PY, GetXY = function() return PX, PY end } end
local function caminar(dx, dy) PX, PY = PX + (dx or 0.01), PY + (dy or 0.005) end

-- Las misiones del registro.
local LOG, ORDEN, HECHAS = {}, {}, {}
local function poner(q, listo)
  if not LOG[q] then ORDEN[#ORDEN + 1] = q end
  LOG[q] = { listo = listo, objs = { { text = "Jabaespín: " .. (listo and 5 or 0) .. "/5", type = "monster", finished = listo, numFulfilled = listo and 5 or 0, numRequired = 5 } } }
end
local function quitar(q)
  LOG[q] = nil
  for i, x in ipairs(ORDEN) do if x == q then table.remove(ORDEN, i) break end end
end
local QL = C_QuestLog
QL.IsOnQuest = function(q) return LOG[q] ~= nil end
QL.ReadyForTurnIn = function(q) return LOG[q] ~= nil and LOG[q].listo or false end
QL.IsComplete = function(q) return LOG[q] ~= nil and LOG[q].listo or false end
QL.IsFailed = function() return false end
QL.GetQuestObjectives = function(q) return LOG[q] and LOG[q].objs or {} end
QL.GetNumQuestLogEntries = function() return #ORDEN, #ORDEN end
QL.GetInfo = function(i) local q = ORDEN[i] return q and { questID = q, title = "Misión " .. q, isHeader = false, isHidden = false, level = 23 } or nil end
QL.GetLogIndexForQuestID = function(q) for i, x in ipairs(ORDEN) do if x == q then return i end end return nil end
QL.IsQuestFlaggedCompleted = function(q) return HECHAS[q] or false end
QL.GetTitleForQuestID = function(q) return LOG[q] and ("Misión " .. q) or nil end
QL.GetQuestDifficultyLevel = function() return 23 end

-- Las bolsas: la mochila con chatarra, una poción y la caña.
local OBJ = {
  [6948] = { "Piedra de hogar", 1, 1, 0, 15, 0, "" },
  [4865] = { "Garra rota", 0, 1, 5, 15, 0, "" },
  [2589] = { "Lino", 1, 20, 2, 7, 5, "" },
  [118] = { "Poción de sanación menor", 1, 5, 1, 0, 1, "" },
  [6256] = { "Caña de pescar", 1, 1, 20, 2, 20, "INVTYPE_2HWEAPON" },
  [2775] = { "Mena de plata", 2, 20, 75, 7, 23, "" },
}
local function enlace(id)
  local o = OBJ[id]
  return "|cffffffff|Hitem:" .. id .. "::::::::|h[" .. (o and o[1] or "?") .. "]|h|r"
end
local function idDe(x) return tonumber(x) or tonumber(tostring(x):match("item:(%d+)")) end
C_Item.GetItemInfo = function(x)
  local id = idDe(x)
  local o = id and OBJ[id]
  if not o then return nil end
  return o[1], enlace(id), o[2], 20, 1, "Tipo", "Subtipo", o[3], o[7], 134400 + id % 50, o[4], o[5], o[6]
end
GetItemInfo = C_Item.GetItemInfo
local bolsa = {}
local function cosa(id, n) return { itemID = id, stackCount = n or 1, quality = OBJ[id][2], hyperlink = enlace(id), isLocked = false } end
local function llenar() bolsa = { [1] = cosa(4865), [2] = cosa(2589, 5), [3] = cosa(118, 3), [4] = cosa(6948), [5] = cosa(4865) } end
llenar()
C_Container = C_Container or {}
C_Container.GetContainerNumSlots = function(b) return b == 0 and 16 or 0 end
C_Container.GetContainerNumFreeSlots = function(b)
  if b ~= 0 then return 0, 0 end
  local libres = 0
  for s = 1, 16 do if not bolsa[s] then libres = libres + 1 end end
  return libres, 0
end
C_Container.GetContainerItemInfo = function(b, s) return b == 0 and bolsa[s] or nil end
C_Container.GetContainerItemLink = function(b, s) local i = b == 0 and bolsa[s] return i and i.hyperlink or nil end
C_Container.GetContainerItemID = function(b, s) local i = b == 0 and bolsa[s] return i and i.itemID or nil end
C_Container.GetContainerItemQuestInfo = function() return { isQuestItem = false } end
C_Container.GetContainerItemCooldown = function() return 0, 0, 0 end
local vendidos, tiendaAbierta = 0, false
C_Container.UseContainerItem = function(b, s)
  if b == 0 and bolsa[s] and tiendaAbierta then bolsa[s] = nil vendidos = vendidos + 1 end
end
C_Container.PickupContainerItem = function() end

---------------------------------------------------------------------------
-- Lo que el juego bloquearía (ADDON_ACTION_BLOCKED)
---------------------------------------------------------------------------
-- Un marco seguro (plantilla Secure*) tocado en combate: en el juego sale
-- «Alfa_X se ha bloqueado de una acción...».
local seguros = setmetatable({}, { __mode = "k" })
local creaFrame = CreateFrame
CreateFrame = function(kind, name, parent, template)
  local f = creaFrame(kind, name, parent, template)
  if type(template) == "string" and template:find("Secure", 1, true) then seguros[f] = true end
  if rastrear then origen[f] = quien() end
  return f
end
local mt = getmetatable(creaFrame("Frame"))
local indice0 = mt.__index
local PROTEGIDAS = { SetAttribute = true, Show = true, Hide = true, SetPoint = true, ClearAllPoints = true,
  SetSize = true, SetWidth = true, SetHeight = true, SetParent = true, SetShown = true, EnableMouse = true }
local cuenta = { ganchos = 0, scripts = 0 }
local ganchosPor = {} -- (con BANCO_DIA_FUGAS, el último día) quién -> cuántos ganchos nuevos
local envoltura = {}
-- Con BANCO_DIA_FUGAS=1, quién crea cada marco o textura nueva del último día.
local FUGAS = os and os.getenv and os.getenv("BANCO_DIA_FUGAS")
local NUEVOS = os and os.getenv and os.getenv("BANCO_DIA_NUEVOS")
local origen = setmetatable({}, { __mode = "k" })
local rastrear = false
local function quien()
  local s = debug.traceback("", 3)
  local out = {}
  for l in s:gmatch("[^\n]+") do
    if (l:find("Alfa", 1, true)) and not l:find("prueba_140_dia", 1, true) then out[#out + 1] = l:gsub("^%s+", "") if #out >= 7 then break end end
  end
  return table.concat(out, " < ")
end
local CREAN = { CreateTexture = true, CreateFontString = true, CreateLine = true, CreateMaskTexture = true }
mt.__index = function(t, k)
  local v = indice0(t, k)
  if type(v) ~= "function" then return v end
  if rastrear and CREAN[k] then
    return function(self, ...) local o = v(self, ...) origen[o] = quien() return o end
  end
  if k == "HookScript" then
    envoltura.HookScript = envoltura.HookScript or function(self, ...)
      cuenta.ganchos = cuenta.ganchos + 1
      if rastrear then local q = quien() ganchosPor[q] = (ganchosPor[q] or 0) + 1 end
      return v(self, ...)
    end
    return envoltura.HookScript
  end
  if PROTEGIDAS[k] and seguros[t] then
    envoltura[k] = envoltura[k] or function(self, ...)
      if enCombate and seguros[self] then NOTE("ADDON_ACTION_BLOCKED", k .. " en un marco seguro en combate (" .. tostring(rawget(self, "_name")) .. ")\n" .. debug.traceback("", 2)) end
      return v(self, ...)
    end
    return envoltura[k]
  end
  return v
end
local hsf = hooksecurefunc
hooksecurefunc = function(...)
  cuenta.ganchos = cuenta.ganchos + 1
  if rastrear then local q = quien() ganchosPor[q] = (ganchosPor[q] or 0) + 1 end
  return hsf(...)
end
-- Funciones restringidas (HasRestrictions): solo con un clic del jugador.
local function restringida(nombre)
  return function() NOTE("ADDON_ACTION_BLOCKED", nombre .. " llamada sin un clic del jugador\n" .. debug.traceback("", 2)) end
end
SetRaidTarget = restringida("SetRaidTarget")
C_Club = C_Club or {}
C_Club.SendCharacterInvitation = restringida("C_Club.SendCharacterInvitation")
-- Nada se manda solo al chat de otros (REGLAS-BLIZZARD.md, regla 3).
SendChatMessage = function(_, canal)
  NOTE("ADDON_ACTION_BLOCKED", "SendChatMessage al canal " .. tostring(canal) .. " sin pedirlo\n" .. debug.traceback("", 2))
end
-- Los tickers del juego que siguen vivos (C_Timer.NewTicker sin Cancel).
local tickers = setmetatable({}, { __mode = "k" })
local nt = C_Timer.NewTicker
C_Timer.NewTicker = function(s, fn, ...)
  local t = nt(s, fn, ...)
  tickers[t] = true
  return t
end
local function tickersVivos()
  local n = 0
  for t in pairs(tickers) do if not t.cancelled then n = n + 1 end end
  return n
end

---------------------------------------------------------------------------
-- Los secretos: lo que el juego esconde en combate y en mazmorras
---------------------------------------------------------------------------
local SECRETAS = { "UnitHealth", "UnitHealthMax", "UnitHealthPercent", "UnitPower", "UnitPowerMax", "UnitPowerPercent",
  "UnitName", "UnitGUID", "UnitLevel", "UnitClass", "UnitRace", "UnitIsUnit", "UnitInRange", "UnitIsDeadOrGhost",
  "UnitIsDead", "UnitIsGhost", "UnitAffectingCombat", "UnitThreatSituation", "UnitDetailedThreatSituation",
  "UnitCastingInfo", "UnitChannelInfo", "UnitClassification", "UnitCreatureType", "UnitReaction", "UnitCanAttack",
  "UnitIsFriend", "UnitIsEnemy", "UnitGroupRolesAssigned", "UnitIsGroupLeader", "GetUnitSpeed", "GetComboPoints",
  "GetRaidTargetIndex", "IsInInstance", "GetInstanceInfo" }
local prendidos = false
local function prender() if not prendidos then SECRETOS_PRENDER(SECRETAS) prendidos = true end end
-- 1.5.0 (C74): con BANCO_SECRETOS=azar (tools/prueba.py la corre otra vez así)
-- los secretos van prendidos todo el día y cada respuesta sale secreta o no al
-- azar: fuera de combate, al entrar, en el mapa, en las bolsas...
local function apagar() if prendidos and not SECRETOS_AZAR then SECRETOS_APAGAR() prendidos = false end end
if SECRETOS_AZAR then
  print("secretos al azar, semilla " .. tostring(SECRETOS_SEMILLA))
  prender()
end

---------------------------------------------------------------------------
-- Entrar
---------------------------------------------------------------------------
AlfaNucleoCharDB = AlfaNucleoCharDB or {}
Alfa.Hidden = Alfa.Hidden or function() return false end
if AlfaBienvenida and AlfaBienvenida.Pendiente then AlfaBienvenida.Pendiente = function() return false end end
local A, N = Alfa, AlfaNucleo
local K = N.Kit
-- puente 1.5.0: la guía del día va por el motor propio (AlfaGuia): seguirla y
-- omitir pasos es con él (el motor viejo ya no lleva las guías de Rutas).
local E = { GetGuide = function() return AlfaGuia.Actual() end, Skip = function() return AlfaGuia.Omitir() end }
local Ru = NS_OF("Alfa_Rutas")
local B = NS_OF("Alfa_Bolsas")
local Bv = NS_OF("Alfa_Bienvenida")
local Rc = NS_OF("Alfa_Recoleccion")
local Nav = NS_OF("Alfa").Nav

step("el detector de acciones bloqueadas funciona", function()
  local f = CreateFrame("Button", "PruebaDiaSeguro", UIParent, "SecureActionButtonTemplate")
  local antes = #ERRORS
  enCombate = true
  f:Show()
  f:SetAttribute("type", "macro")
  enCombate = false
  check(#ERRORS == antes + 2, "el detector de ADDON_ACTION_BLOCKED no ve un marco seguro tocado en combate")
  for i = #ERRORS, antes + 1, -1 do table.remove(ERRORS, i) end
end)

-- El mundo: cada mapa, un cuadro de 4000 yardas en su propio continente
-- (como prueba_139_oficios), desde antes de entrar.
do
  local Cp = Alfa.Compat
  Cp.MapToWorld = function(mapa, x, y) if type(mapa) ~= "number" then return nil end return mapa, (y or 0) * 40, (x or 0) * 40 end
  AlfaNucleo.Cliente.MapaAMundo = Cp.MapToWorld -- puente 1.4.8
  Cp.GetPlayerWorldPosition = function() return MAPA, PY * 4000, PX * 4000 end
  AlfaNucleo.Cliente.PosicionJugador = Cp.GetPlayerWorldPosition -- puente 1.4.8
end

step("entrar", function()
  FIRE_EVENT("ADDON_LOADED", "Alfa")
  FIRE_EVENT("PLAYER_LOGIN")
  local BvG = rawget(_G, "AlfaBienvenida")
  N.Datos("bienvenida").respondio = BvG and BvG.VERSION or 99
  N.Datos("bienvenida").versionVista = BvG and BvG.VersionAlfa and BvG.VersionAlfa() or "9.9.9"
  N.Datos("bienvenida").recorrido = true
  FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
  T(8)
  if A.UI.Options.frame then A.UI.Options.frame:Hide() end
end)

---------------------------------------------------------------------------
-- El día
---------------------------------------------------------------------------
local QA, QB = 790, 804 -- dos misiones de Durotar
local guiaId
local function guia()
  if guiaId then Ru.Guias.Abrir(guiaId) T(2) return end
  local p = {
    { title = "Ve con el PNJ", goals = { { t = "goto", map = MAPA, x = 52, y = 44, text = "Ve al Valle de los Retos" } } },
    { title = "Toma la misión", goals = { { t = "accept", quest = QA, title = "Misión " .. QA, npc = 3143, npcName = "Gornek", map = MAPA, x = 42, y = 68 } } },
    { title = "Caza", goals = { { t = "goto", map = MAPA, x = 47, y = 52, text = "Caza jabaespines" } } },
    { title = "Entrega", goals = { { t = "turnin", quest = QA, title = "Misión " .. QA, npc = 3143, npcName = "Gornek", map = MAPA, x = 42, y = 68 } } },
  }
  local id = Ru.Guias.IdRuta("prueba140-dia")
  local ok, err = Ru.Guias.Instalar(Ru.Guias.Def(id, "prueba140-dia", p))
  check(ok, "no se instaló la guía del día: " .. tostring(err))
  guiaId = id
  Ru.Guias.Abrir(id) T(3)
end

local function registro() FIRE_EVENT("QUEST_LOG_UPDATE") T(2) end

local function unDia(n)
  step("día " .. n .. ": seguir la guía y tomar una misión", function()
    guia()
    if n == 1 then check(E.GetGuide and E.GetGuide() ~= nil, "no hay guía activa") end
    for _ = 1, 4 do caminar(-0.01, 0.02) T(1) end
    poner(QA, false)
    FIRE_EVENT("QUEST_ACCEPTED", QA)
    registro()
    if E.Skip then E.Skip() end
    T(2)
  end)

  step("día " .. n .. ": combate (con secretos)", function()
    hayObjetivo = true
    FIRE_EVENT("PLAYER_TARGET_CHANGED")
    prender()
    enCombate = true
    FIRE_EVENT("PLAYER_REGEN_DISABLED")
    for _ = 1, 5 do
      for _, u in ipairs({ "player", "target" }) do
        FIRE_EVENT("UNIT_HEALTH", u)
        FIRE_EVENT("UNIT_POWER_UPDATE", u, "RAGE")
        FIRE_EVENT("UNIT_AURA", u, { isFullUpdate = true })
        FIRE_EVENT("UNIT_THREAT_LIST_UPDATE", u)
      end
      FIRE_EVENT("SPELL_UPDATE_COOLDOWN")
      NOW = NOW + 1
      T(1)
    end
    -- Abrir Alfa en plena pelea: nada que atrape clics ni toque lo protegido.
    A.Fire("SHOW_OPTIONS", "inicio")
    T(1)
    if A.UI.Options.frame then A.UI.Options.frame:Hide() end
    enCombate = false
    FIRE_EVENT("PLAYER_REGEN_ENABLED")
    apagar()
    hayObjetivo = false
    FIRE_EVENT("PLAYER_TARGET_CHANGED")
    T(3)
    -- la misión se completa y se entrega
    poner(QA, true)
    registro()
    FIRE_EVENT("QUEST_TURNED_IN", QA, 450, 300)
    quitar(QA)
    HECHAS[QA] = (n == DIAS) or nil -- (al día siguiente la vuelve a tomar)
    registro()
    if E.Skip then E.Skip() end
    T(2)
  end)

  step("día " .. n .. ": Cerrar mis misiones", function()
    poner(QB, false)
    FIRE_EVENT("QUEST_ACCEPTED", QB)
    registro()
    if AlfaRuta and AlfaRuta.CerrarTodo then AlfaRuta.CerrarTodo("dia") end
    T(6)
    local Ct = Ru.CerrarTodo
    local v = Ct and Ct.Ventana and Ct.Ventana()
    if n == 1 then check(v and v:IsShown(), "«Cerrar mis misiones» no abrió su resumen") end
    if v then v:Hide() end
    T(2)
    quitar(QB)
    registro()
  end)

  step("día " .. n .. ": viajar en barco", function()
    local X, Tr, Ar = NS_OF("Alfa").Transit, Nav.travel, Nav.arrow
    if not (X and Tr and Ar and Ar.frame) then check(n > 1, "falta la flecha o el viaje del motor") return end
    local guardaNav = {}
    for _, k in ipairs({ "Sample", "GetTarget", "HiddenWithGuide", "TomTomArrowGuides", "HandedOff", "IsHiddenState" }) do guardaNav[k] = Nav[k] end
    Nav.Sample = function() return "instruction", 0 end
    Nav.GetTarget = function() return { label = "Ve al muelle", map = 1434, x = 0.26, y = 0.73 } end
    Nav.HiddenWithGuide = function() return false end
    Nav.TomTomArrowGuides = function() return false end
    Nav.HandedOff = function() return false end
    Nav.IsHiddenState = function() return false end
    A.Set("nav.arrow", true)
    local guardaT = {}
    for _, k in ipairs({ "Active", "CurrentLeg", "NextLeg", "CurrentLabel", "Remaining" }) do guardaT[k] = Tr[k] end
    local guardaX = { Riding = X.Riding, NextDeparture = X.NextDeparture, NextArrival = X.NextArrival }
    local muelle = { name = "Bahía del Botín", c = 0, wx = 0, wy = 0, map = 1434, x = 0.26, y = 0.73 }
    local destino = { name = "Trinquete", c = 1, wx = 1, wy = 1, map = 1413, x = 0.63, y = 0.38 }
    local abordo = nil
    Tr.Active = function() return true end
    Tr.CurrentLeg = function() return { kind = "boat", label = "x", to = destino, from = muelle, transport = { id = "r1" }, side = "a", seconds = 240 } end
    Tr.NextLeg = function() return nil end
    Tr.CurrentLabel = function() return "Toma el barco a Trinquete" end
    Tr.Remaining = function() return 600 end
    X.NextDeparture = function() return 90, 240, true end
    X.NextArrival = function() return 30, 90, true end
    X.Riding = function() if abordo then return { kind = "boat", route = "r1", dock = "Trinquete", arriveIn = abordo } end return nil end
    local f = Ar.frame
    f:Hide() f:Show()
    for i = 1, 12 do
      if i == 5 then abordo = 120 end
      if i == 10 then abordo = 8 end
      NOW = NOW + 0.5
      FIRE(f, "OnUpdate", 0.5)
    end
    if n == 1 then
      local tj = Ar.Tarjeta and Ar.Tarjeta()
      check(tj ~= nil, "no salió la tarjeta del barco")
    end
    abordo = nil
    FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
    for k, fn in pairs(guardaT) do Tr[k] = fn end
    for k, fn in pairs(guardaX) do X[k] = fn end
    for k, fn in pairs(guardaNav) do Nav[k] = fn end
    FIRE(f, "OnUpdate", 0.5)
    T(2)
  end)

  step("día " .. n .. ": recolectar con ruta", function()
    local Ll = Rc and Rc.Llevar
    if Ll and Ll.Llevar and Rc.R then
      local conocido = Rc.R.EsConocido
      Rc.R.EsConocido = function() return true end -- sabes Minería
      local mapa0 = MAPA
      local pd = Ll.Pedido and Ll.Pedido(2775)
      local z = pd and Ll.Zonas({ claves = pd.claves, anfitriones = pd.anfitriones, nivel = 23, faccion = "H" })[1]
      if z then MAPA = z.mapa end
      local ok, por = Ll.Llevar(2775, { nivel = 23, faccion = "H", silencio = true })
      if n == 1 then check(ok, "Llevar(plata) falló: " .. tostring(por)) end
      for _ = 1, 50 do T(1) if not Rc.Ruta.Calculando() then break end end
      for _ = 1, 6 do caminar(0.005, 0.005) T(2) end
      Rc.R.EsConocido = conocido
      MAPA = mapa0
      FIRE_EVENT("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-9", 2575)
      bolsa[8] = cosa(2775, 2)
      FIRE_EVENT("BAG_UPDATE_DELAYED")
      T(2)
      if n == 1 then check(Rc.Ruta and Rc.Ruta.Actual and Rc.Ruta.Actual() ~= nil, "no se armó la ruta de recolección") end
      if Rc.Ruta and Rc.Ruta.Detener then Rc.Ruta.Detener() end
      T(2)
    end
  end)

  step("día " .. n .. ": mazmorra (con secretos)", function()
    adentro, enGrupo = true, true
    prender()
    FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
    FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
    FIRE_EVENT("GROUP_ROSTER_UPDATE")
    T(3)
    enCombate = true
    FIRE_EVENT("PLAYER_REGEN_DISABLED")
    FIRE_EVENT("ENCOUNTER_START", 1, "Glubtok", 1, 5)
    for _ = 1, 4 do
      FIRE_EVENT("UNIT_HEALTH", "boss1")
      FIRE_EVENT("UNIT_HEALTH", "party1")
      NOW = NOW + 2
      T(1)
    end
    FIRE_EVENT("ENCOUNTER_END", 1, "Glubtok", 1, 5, 1)
    enCombate = false
    FIRE_EVENT("PLAYER_REGEN_ENABLED")
    T(2)
    -- morir y revivir adentro (en el orden del juego: al liberar llega PLAYER_ALIVE
    -- siendo fantasma; al volver al cuerpo, solo PLAYER_UNGHOST)
    FIEL_MORIR()
    T(2)
    FIEL_LIBERAR()
    T(2)
    FIEL_VOLVER_AL_CUERPO()
    FIRE_EVENT("UNIT_AURA", "player", { isFullUpdate = true })
    T(2)
    apagar()
    adentro, enGrupo = false, false
    FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
    FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
    FIRE_EVENT("GROUP_ROSTER_UPDATE")
    T(3)
  end)

  step("día " .. n .. ": morir afuera y volver por tu cuerpo", function()
    FIEL_MORIR()
    T(2)
    FIEL_LIBERAR()
    for _ = 1, 3 do caminar(0.01, 0) T(1) end
    FIEL_VOLVER_AL_CUERPO()
    T(2)
  end)

  step("día " .. n .. ": bolsas (ordenar y vender)", function()
    llenar()
    FIRE_EVENT("BAG_UPDATE_DELAYED")
    local V = B and B.Ventana
    local w = V and V.Ventana and V.Ventana("bolsas")
    if w then
      w:Show()
      T(2)
      if w.Ordenar and w.Ordenar:IsShown() then FIRE(w.Ordenar, "OnEnter") FIRE(w.Ordenar, "OnLeave") end
      local Or = B.Ordenar
      if Or and Or.Empezar then pcall(Or.Empezar) T(3) end
    end
    -- la chatarra que el motor reconoce (como prueba_131_bolsas)
    local Q = A.QoL or {}
    A.QoL = Q
    local vendorReal = Q.Vendor
    Q.Vendor = { JunkAt = function(b, s)
      local e = b == 0 and bolsa[s]
      if e and e.quality == 0 then return e.itemID, e.stackCount, 5 end
      return nil
    end }
    A.Set("qol.sellJunk", false)
    tiendaAbierta = true
    FIRE_EVENT("MERCHANT_SHOW")
    T(2)
    local S = B and B.Sugerencias
    if S and S.VenderChatarra then S.VenderChatarra() end
    T(4)
    if n == 1 then check(vendidos > 0, "no se vendió la chatarra") end
    tiendaAbierta = false
    FIRE_EVENT("MERCHANT_CLOSED")
    Q.Vendor = vendorReal
    A.Set("qol.sellJunk", nil)
    if w then w:Hide() end
    T(2)
  end)

  step("día " .. n .. ": pesca", function()
    if AlfaPesca and AlfaPesca.Abrir then AlfaPesca.Abrir() end
    T(2)
    if n == 1 then check(AlfaPesca and AlfaPesca.Activo and AlfaPesca.Activo(), "no se abrió el modo pesca") end
    FIRE_EVENT("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-7", 7620)
    NOW = NOW + 10
    FIRE_EVENT("UNIT_SPELLCAST_CHANNEL_STOP", "player", "Cast-7", 7620)
    FIRE_EVENT("LOOT_OPENED", false)
    FIRE_EVENT("LOOT_CLOSED")
    T(2)
    if AlfaPesca and AlfaPesca.Cerrar then AlfaPesca.Cerrar() end
    T(2)
  end)

  step("día " .. n .. ": Dos pantallas ida y vuelta", function()
    local Es = Bv and Bv.Escritorio
    if not (Es and Es.Aplicar and Es.Apagar) then return end
    Es.Aplicar(Es.Geometria and Es.Geometria({ lado = "derecha", proporcion = "16:9" }) or nil)
    T(4)
    if n == 1 then check(Es.Aplicado and Es.Aplicado(), "Dos pantallas no se aplicó") end
    -- en combate nada se mueve (espera a salir)
    enCombate = true
    FIRE_EVENT("PLAYER_REGEN_DISABLED")
    T(2)
    enCombate = false
    FIRE_EVENT("PLAYER_REGEN_ENABLED")
    T(2)
    Es.Apagar(true)
    T(4)
    if n == 1 then check(not (Es.Aplicado and Es.Aplicado()), "Dos pantallas no volvió") end
  end)

  step("día " .. n .. ": abrir cada página de Alfa", function()
    for _, id in ipairs({ "inicio", "rutas", "enciclopedia", "builds", "bolsas", "manada", "mazmorras", "mundo",
      "pesca", "lya", "vista", "comodidades", "comercio", "recoleccion", "combate", "curacion", "bienvenida", "questing", "pantallas" }) do
      A.Fire("SHOW_OPTIONS", id)
      T(1)
    end
    if A.UI.Options.frame then A.UI.Options.frame:Hide() end
    T(1)
  end)

  step("día " .. n .. ": /reload", function()
    FIRE_EVENT("PLAYER_LEAVING_WORLD")
    FIRE_EVENT("PLAYER_ENTERING_WORLD", false, true)
    T(6)
    if A.UI.Options.frame then A.UI.Options.frame:Hide() end
  end)

  step("día " .. n .. ": los relojes un buen rato", function()
    for _ = 1, 30 do
      NOW = NOW + 10
      caminar(0.001, 0)
      RUN_TIMERS(3)
    end
  end)
end

---------------------------------------------------------------------------
-- Siete días: los primeros arman lo que se arma una vez y llenan las listas
-- con tope (las últimas 5 peleas, el historial...); del sexto al séptimo
-- nada debe crecer.
---------------------------------------------------------------------------
local function tareas() local n = 0 for _ in pairs(N.Reloj and N.Reloj.lista or {}) do n = n + 1 end return n end
-- 1.5.2: los nombres de las tareas, para decir cuál creció (una de una sola vez que justo
-- seguía viva al medir no es que algo crezca: por eso las tareas también piden días de más).
local function nombresTareas() local t = {} for k in pairs(N.Reloj and N.Reloj.lista or {}) do t[#t + 1] = tostring(k) end table.sort(t) return t end
-- Los OnUpdate que corren (marcos a la vista con OnUpdate): cada uno cuesta
-- en cada cuadro del juego.
local function conOnUpdate()
  local n, quienes = 0, {}
  for _, f in ipairs(ALL_FRAMES()) do
    local s = rawget(f, "_scripts")
    if s and s.OnUpdate and f.IsVisible and f:IsVisible() then
      n = n + 1
      local i = debug.getinfo(s.OnUpdate, "S")
      quienes[#quienes + 1] = (rawget(f, "_name") or "?") .. " @" .. tostring(i and i.short_src) .. ":" .. tostring(i and i.linedefined)
    end
  end
  return n, quienes
end
local function foto()
  collectgarbage("collect")
  local onu, quienes = conOnUpdate()
  return { marcos = #ALL_FRAMES(), ganchos = cuenta.ganchos, tareas = tareas(), nombres = nombresTareas(), tickers = tickersVivos(), onupdate = onu, quienes = quienes }
end
-- 1.5.0: lo que se arma una sola vez y a pedido (la placa de los anuncios, Kit/
-- Anuncio.lua) se arma antes de contar: con los secretos al azar, el primer anuncio
-- de zona podía salir hasta el último día, y armar su placa ese día no es que algo
-- crezca de un día al siguiente.
do
  local Kt = AlfaNucleo.Kit
  if Kt and Kt.Anuncio then
    pcall(Kt.Anuncio, { titulo = "Calentando", segundos = 1, prioridad = 1 })
    RUN_TIMERS(2)
    if Kt.QuitarAnuncio then pcall(Kt.QuitarAnuncio) end
  end
end
-- 1.7.6, banco: los marcos nuevos de cada día, por pieza: la página y pestaña de la ventana de Alfa o el marco con
-- nombre más cercano. Una fuga crece en la misma pieza día tras día; lo que se arma una vez (una página que
-- se terminó de armar otro día, una fila más de una lista con tope) crece una vez en cada pieza. Antes solo
-- se contaba el total, y en la revisión de la 1.7.6 cuatro piezas distintas en cuatro días seguidos (+6, +6,
-- +13, +43) parecieron una fuga. BANCO_DIA_NUEVOS=1 lo dice cada día (sin rastrear quién crea cada marco:
-- rastrear cambia el ritmo de lo que se arma por partes y lo que se arma tarde puede no salir).
local function vistasDeAlfa()
  local vistas = {}
  local O = A.UI and A.UI.Options
  if O and O.Pages and debug and debug.getupvalue then
    for k = 1, 40 do
      local nombre, v = debug.getupvalue(O.Pages, k)
      if not nombre then break end
      if nombre == "pageList" then
        for _, pg in ipairs(v) do for tn, vista in pairs(pg.views or {}) do vistas[vista] = "AlfaOptions:" .. tostring(pg.key or pg.name) .. "/" .. tostring(tn) end end
      end
    end
  end
  return vistas
end
local function piezasDe(d, desde)
  local por, porTipo, todos, vistas = {}, {}, ALL_FRAMES(), vistasDeAlfa()
  for i = desde + 1, #todos do
    local o, f, c = todos[i], todos[i], nil
    for _ = 1, 15 do
      if not f then break end
      if vistas[f] then c = vistas[f] break end
      local n = rawget(f, "_name")
      if n then c = n break end
      f = f.GetParent and f:GetParent() or nil
    end
    c = c or "(sin nombre)"
    por[c] = (por[c] or 0) + 1
    local ct = c .. " " .. tostring(rawget(o, "_kind"))
    porTipo[ct] = (porTipo[ct] or 0) + 1
  end
  if NUEVOS and d >= 2 then for c, n in pairs(porTipo) do print(("NUEVOS D%d %3d  %s"):format(d, n, c)) end end
  return por
end
-- La fuga: una pieza que creció en cada uno de los días (una lista con lo de cada día) -> «pieza (+a, +b, +c)» o nil.
local function fugaDe(dias)
  if #dias < 3 then return nil end
  local fuga = {}
  for pieza in pairs(dias[1]) do
    local cuanto, siempre = {}, true
    for _, dia in ipairs(dias) do
      if (dia[pieza] or 0) <= 0 then siempre = false break end
      cuanto[#cuanto + 1] = "+" .. dia[pieza]
    end
    if siempre then fuga[#fuga + 1] = pieza .. " (" .. table.concat(cuanto, ", ") .. ")" end
  end
  table.sort(fuga)
  return #fuga > 0 and table.concat(fuga, "; ") or nil
end
local function resumen(dias)
  local t = {}
  for k, dia in ipairs(dias) do
    local l = {}
    for pieza, n in pairs(dia) do l[#l + 1] = pieza .. " +" .. n end
    table.sort(l)
    t[#t + 1] = "día de más " .. k .. ": " .. (#l > 0 and table.concat(l, ", ") or "nada")
  end
  return table.concat(t, " · ")
end
-- (BANCO_DIA_FUGA_FALSA=1: cada día 5 texturas nuevas en el mismo marco, para ver que una fuga de verdad sigue fallando)
if os and os.getenv and os.getenv("BANCO_DIA_FUGA_FALSA") then
  local real = unDia
  unDia = function(n)
    real(n)
    local f = rawget(_G, "PruebaFugaFalsa") or CreateFrame("Frame", "PruebaFugaFalsa", UIParent)
    for _ = 1, 5 do f:CreateTexture() end
  end
end
local medidas = {}
for d = 1, DIAS do
  -- (BANCO_DIA_FUGAS=todos: quién crea marcos y ganchos cada día desde el 2.º)
  rastrear = FUGAS and (d == DIAS or (FUGAS == "todos" and d >= 2)) or false
  if rastrear then for k in pairs(ganchosPor) do ganchosPor[k] = nil end end
  local desde = #ALL_FRAMES()
  unDia(d)
  if rastrear then
    local por = {}
    local todos = ALL_FRAMES()
    for i = desde + 1, #todos do
      local o = todos[i]
      local c = origen[o] or ("(sin origen) " .. tostring(rawget(o, "_kind")))
      por[c] = (por[c] or 0) + 1
    end
    for c, n in pairs(por) do print(("FUGA D%d %3d  %s"):format(d, n, c)) end
    for c, n in pairs(ganchosPor) do print(("FUGA GANCHO D%d %3d  %s"):format(d, n, c)) end
  end
  local piezas = piezasDe(d, desde)
  medidas[d] = foto()
  medidas[d].piezas = piezas
  print(("DIA %d: %d marcos, %d ganchos, %d tareas del reloj, %d tickers vivos, %d OnUpdate corriendo"):format(d, medidas[d].marcos,
    medidas[d].ganchos, medidas[d].tareas, medidas[d].tickers, medidas[d].onupdate))
  if FUGAS and d == DIAS then for _, q in ipairs(medidas[d].quienes) do print("ONUPDATE", q) end end
end
-- 1.5.0: si el último día salieron marcos nuevos, un día más: lo que se arma una
-- sola vez y a pedido (la brújula de una mazmorra, una placa que sale por primera
-- vez; con los secretos al azar, puede tocarle al último día) ya no crece; una fuga
-- sigue creciendo y falla igual.
local extra
local piezasExtra = {} -- (1.7.6, banco: lo que salió en cada día de más, por pieza)
-- 1.5.0 (oleada 3, D): también si crecieron los ganchos: con los secretos al azar, la brújula de
-- la mazmorra (Alfa_Mazmorras/Brujula.lua, armar: una sola vez) puede armarse recién el último día
-- y pone sus ganchos (K.ConInfo, K.Movible) ese día; una fuga de verdad sigue creciendo y falla igual.
-- 1.5.0 (cierre): hasta 3 días de más. Con los secretos al azar y 8 escenas a la vez, otra pieza
-- de una sola vez (una insignia de Curación, la fila de un panel) puede caer en el día de más;
-- se sigue mientras crezca, y falla si crece los 3: una fuga crece todos los días.
local previo = medidas[DIAS]
-- (1.5.0, cierre: también los OnUpdate a la vista: un anuncio que se está animando justo al
-- medir (AlfaAnuncio, Kit/Anuncio.lua) se va solo a los segundos; con los secretos al azar
-- podía tocarle solo al último día. Una fuga sigue creciendo en los días de más y falla igual.)
local function crecio(a, b) return b.marcos > a.marcos or b.ganchos > a.ganchos or b.onupdate > a.onupdate or b.tareas > a.tareas end
if crecio(medidas[DIAS - 1], medidas[DIAS]) then
  for k = 1, 3 do
    local desde = #ALL_FRAMES()
    unDia(DIAS + k)
    local piezas = piezasDe(DIAS + k, desde)
    local f = foto()
    f.piezas = piezas
    piezasExtra[k] = piezas
    print(("DIA %d (de más): %d marcos, %d ganchos, %d tareas del reloj, %d tickers vivos, %d OnUpdate corriendo"):format(DIAS + k,
      f.marcos, f.ganchos, f.tareas, f.tickers, f.onupdate))
    extra = { a = previo, b = f }
    if not crecio(previo, f) then break end
    previo = f
  end
end
-- 1.7.6, banco: el juicio de las fugas, con lo que se vio: la revisión de la 1.7.6 falló con +6, +6, +13 y +43 en
-- cuatro días (las filas de avisos del Escritorio, una tarjeta de una página y la página de Lya, que se
-- terminaron de armar tarde); con solo el total eso era una fuga. Una fuga de verdad crece en la misma pieza.
step("el juicio de las fugas: la misma pieza día tras día, sí; piezas distintas, no", function()
  check(fugaDe({ { PruebaFuga = 5 }, { PruebaFuga = 5 }, { PruebaFuga = 5 } }) ~= nil, "no ve una fuga de 5 marcos al día en la misma pieza")
  check(fugaDe({ { PruebaFuga = 5, AlfaEscritorioMarco = 6 }, { PruebaFuga = 5 }, { PruebaFuga = 5, ["AlfaOptions:lya/"] = 43 } }) ~= nil,
    "no ve una fuga cuando otras piezas también crecen")
  local revision176 = { { AlfaEscritorioMarco = 6 }, { ["AlfaOptions:mazmorras/"] = 13 }, { ["AlfaOptions:lya/"] = 43 } }
  check(fugaDe(revision176) == nil, "cuenta como fuga lo de la revisión de la 1.7.6: " .. tostring(fugaDe(revision176)))
  -- (con la regla de antes, solo el total, sí era fuga: los tres días subió)
  local antes = true
  for _, dia in ipairs(revision176) do local n = 0 for _, x in pairs(dia) do n = n + x end if n <= 0 then antes = false end end
  check(antes, "con la regla de antes lo de la 1.7.6 no salía como fuga (el caso no es el que falló)")
  check(fugaDe({ { AlfaEscritorioMarco = 6, ["AlfaOptions:builds/"] = 401 }, { AlfaEscritorioMarco = 6 }, { AlfaBrujula = 50 } }) == nil,
    "cuenta como fuga dos filas de avisos y una página armada tarde")
end)

step("de un día al siguiente nada crece", function()
  local a, b = medidas[DIAS - 1], medidas[DIAS]
  if extra then a, b = extra.a, extra.b end
  -- 1.7.6, banco: si los marcos subieron los tres días de más, es fuga solo si una misma pieza creció los tres días.
  local subio = b.marcos - a.marcos
  if subio > 0 and #piezasExtra >= 3 then
    local fuga = fugaDe(piezasExtra)
    check(not fuga, ("los marcos crecen cada día en la misma pieza: %s (%d -> %d)"):format(tostring(fuga), a.marcos, b.marcos))
    if not fuga then print(("AVISO: los marcos subieron en los días de más (%d -> %d, +%d), cada día por piezas distintas que se arman una vez: %s"):format(a.marcos, b.marcos, subio, resumen(piezasExtra))) end
  else
    check(subio <= 0, ("los marcos crecen cada día: %d -> %d (+%d)"):format(a.marcos, b.marcos, subio))
  end
  check(b.ganchos - a.ganchos <= 0, ("los ganchos (HookScript/hooksecurefunc) crecen cada día: %d -> %d"):format(a.ganchos, b.ganchos))
  local antes, nuevas = {}, {}
  for _, k in ipairs(a.nombres or {}) do antes[k] = true end
  for _, k in ipairs(b.nombres or {}) do if not antes[k] then nuevas[#nuevas + 1] = k end end
  check(b.tareas - a.tareas <= 0, ("las tareas del reloj crecen cada día: %d -> %d (nuevas: %s)"):format(a.tareas, b.tareas, table.concat(nuevas, ", ")))
  check(b.tickers - a.tickers <= 0, ("los tickers vivos crecen cada día: %d -> %d"):format(a.tickers, b.tickers))
  check(b.onupdate - a.onupdate <= 0, ("los OnUpdate que corren crecen cada día: %d -> %d"):format(a.onupdate, b.onupdate))
end)

-- 1.4.1: tras un día entero de juego, nada de Alfa es una pared invisible
-- que se trague el clic, el arrastre de la cámara o la rueda (raton.lua).
step("el ratón sigue siendo del jugador tras el día", function()
  local o = Alfa.UI and Alfa.UI.Options and Alfa.UI.Options.frame
  if o and o:IsShown() then o:Hide() end
  RATON_ADELANTAR(15)
  local p = RATON_BARRIDO("tras el día")
  check(#p == 0, #p .. " problemas del ratón: " .. table.concat(p, " | ", 1, math.min(#p, 30)))
end)

step("salir", function()
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  FIRE_EVENT("PLAYER_LOGOUT")
end)

-- 1.5.6 (C4): con BANCO_PELEA=azar (tools/prueba.py la corre así también), cuántas
-- veces entró y salió de pelea el banco a media tarea.
if rawget(_G, "PELEA_AZAR") then
  if PELEA_AZAR_FIN then PELEA_AZAR_FIN() end
  print(("PRUEBA: pelea al azar, %d entradas y salidas, %d avisos, %d bloqueos"):format(PELEA_CAMBIOS or 0,
    PELEA_AVISOS or 0, #(rawget(_G, "BLOQUEOS_BANCO") or {})))
end
print(("PRUEBA: 1.4.0 un día de juego, %d pasos, %d errores"):format(pasos, #ERRORS))
print("errors: " .. #ERRORS)
