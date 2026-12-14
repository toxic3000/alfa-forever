-- El chat del juego en el banco (1.7.7, frente B: B-3, B-4 y B-9). Lo carga run.py después de api.lua y
-- antes de los addons, pero solo se prende con BANCO_CHAT=1 (en la cabecera de la escena:
-- «-- banco: BANCO_CHAT=1»): las ~300 escenas de antes no cambian.
--
-- Imita lo que Alfa usa del chat del juego, como lo hace el código de referencia/
-- (Blizzard_ChatFrameBase, 1.60.1): no es un comodín.
--   * Lo guardado del juego (chat-cache.txt): CHAT_JUEGO[i] = { nombre, tam, visible, acoplada, grupos, canales }
--     con SetChatWindowName/Shown/Docked/Size, Add/RemoveChatWindowMessages, Add/RemoveChatWindowChannel y
--     GetChatWindowInfo/Messages/Channels. Al entrar se rearma cada ventana (UPDATE_CHAT_WINDOWS); una oculta y
--     fuera del dock se cierra vacía. Sobrevive a BANCO_RECARGA (un archivo junto a lo guardado).
--   * ChatFrame1..10 con SetID, messageTypeList, channelList, AddMessageGroup (sin revisar duplicados),
--     RemoveMessageGroup, RemoveAllMessageGroups, ContainsMessageGroup, AddChannel, RemoveChannel,
--     RemoveAllChannels, ContainsChannel, Clear y AddMessage con sus líneas por ventana (cf._lineas).
--   * Las FCF_*: FCF_GetNextOpenChatWindowIndex/CanOpenNewWindow (CHAT_RESERVADAS = 3), FCF_OpenNewWindow
--     (8 grupos sin el segundo valor, la deja elegida y toma la caja: en «im» oculta la que escribías),
--     FCF_CopyChatSettings, FCF_SetWindowName, FCF_SetChatWindowFontSize, FCF_DockFrame/UnDockFrame,
--     FCF_SelectDockFrame, FCFDock_GetSelectedWindow/GetChatFrames, FCF_PopInWindow (devuelve los tipos a
--     General) y FCF_Close (HideUIPanel, oculta la pestaña y le quita todo).
--   * B-4: HideUIPanel desde Alfa en pelea con la ventana a la vista NO la oculta: llama
--     DisplayInterfaceActionBlockedMessage (un mensaje del sistema y un contador), sin ADDON_ACTION_BLOCKED,
--     como UIParentPanelManager.lua. Aquí además sale como ERROR «BLOQUEO SILENCIOSO» (salvo
--     CHAT_BLOQUEO_ES_ERROR = false, para probar el canario a propósito). FCF_ResetChatWindows desde Alfa: ERROR.
--   * ChatFrameUtil: OpenChat, GetActiveWindow, SetLastActiveWindow, Add/RemoveMessageEventFilter,
--     AddSystemMessage, InsertLink. ChatFrame_OpenChat solo con las opciones viejas (B-9: BANCO_SIN_OBSOLETAS=1
--     la quita, como loadDeprecationFallbacks apagada).
--   * ENTREGAR_CHAT(evento, texto, autor, ...): reparte a cada ventana que recibe ese tipo, corre cada filtro
--     una vez por ventana (como el juego) y luego el evento a los addons.
--   * El menú de la pestaña: Menu.ModifyMenu("MENU_FCF_TAB") y ABRIR_MENU_PESTANA(i) -> la raíz armada.
--   * GetCVar("chatStyle") = CHAT_ESTILO ("classic" | "im"), GetChannelList() de CHAT_CANALES.
--
-- Ayudas para las escenas: CHAT_LINEAS(i), CHAT_TIPOS(i), CHAT_ELEGIDA(), CHAT_ESCRIBIENDO(i | nil),
-- CHAT_BLOQUEOS_SILENCIOSOS, CHAT_CAJA_CORTADA, CHAT_ABIERTO (lo último que se dejó escrito en la caja).

if not (os and os.getenv and os.getenv("BANCO_CHAT") and os.getenv("BANCO_CHAT") ~= "0") then return end

BANCO_CHAT = true
CHAT_RESERVADAS = 3
CHAT_ESTILO = "classic"
CHAT_BLOQUEOS_SILENCIOSOS = 0
CHAT_CAJA_CORTADA = 0
CHAT_BLOQUEO_ES_ERROR = true
CHAT_ABIERTO = nil
CHAT_CANALES = { { 1, "General" }, { 2, "Comercio" }, { 5, "AlfaJauriaH" } }
local MAX = 10

---------------------------------------------------------------------------
-- Tipos y grupos (Shared/ChatTypeInfoConstants.lua, lo que importa)
---------------------------------------------------------------------------
ChatTypeGroup = {
  SYSTEM = { "CHAT_MSG_SYSTEM", "TIME_PLAYED_MSG", "PLAYER_LEVEL_CHANGED" },
  SAY = { "CHAT_MSG_SAY" }, EMOTE = { "CHAT_MSG_EMOTE", "CHAT_MSG_TEXT_EMOTE" }, YELL = { "CHAT_MSG_YELL" },
  WHISPER = { "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM", "CHAT_MSG_AFK", "CHAT_MSG_DND" },
  BN_WHISPER = { "CHAT_MSG_BN_WHISPER", "CHAT_MSG_BN_WHISPER_INFORM" },
  PARTY = { "CHAT_MSG_PARTY", "CHAT_MSG_MONSTER_PARTY" }, PARTY_LEADER = { "CHAT_MSG_PARTY_LEADER" },
  RAID = { "CHAT_MSG_RAID" }, RAID_LEADER = { "CHAT_MSG_RAID_LEADER" }, RAID_WARNING = { "CHAT_MSG_RAID_WARNING" },
  INSTANCE_CHAT = { "CHAT_MSG_INSTANCE_CHAT" }, INSTANCE_CHAT_LEADER = { "CHAT_MSG_INSTANCE_CHAT_LEADER" },
  GUILD = { "CHAT_MSG_GUILD", "GUILD_MOTD" }, OFFICER = { "CHAT_MSG_OFFICER" },
  GUILD_ACHIEVEMENT = { "CHAT_MSG_GUILD_ACHIEVEMENT", "CHAT_MSG_GUILD_ITEM_LOOTED" },
  MONSTER_SAY = { "CHAT_MSG_MONSTER_SAY" }, MONSTER_YELL = { "CHAT_MSG_MONSTER_YELL" },
  SKILL = { "CHAT_MSG_SKILL" }, LOOT = { "CHAT_MSG_LOOT" }, CURRENCY = { "CHAT_MSG_CURRENCY" },
  MONEY = { "CHAT_MSG_MONEY" }, OPENING = { "CHAT_MSG_OPENING" }, TRADESKILLS = { "CHAT_MSG_TRADESKILLS" },
  COMBAT_XP_GAIN = { "CHAT_MSG_COMBAT_XP_GAIN" }, ACHIEVEMENT = { "CHAT_MSG_ACHIEVEMENT" },
  CHANNEL = { "CHAT_MSG_CHANNEL_JOIN", "CHAT_MSG_CHANNEL_LEAVE", "CHAT_MSG_CHANNEL_NOTICE" },
}
ChatTypeInfo = {}
do
  local n = 0
  for g in pairs(ChatTypeGroup) do
    for _, ev in ipairs(ChatTypeGroup[g]) do
      local tipo = ev:gsub("^CHAT_MSG_", "")
      if not ChatTypeInfo[tipo] then n = n + 1 ChatTypeInfo[tipo] = { r = 1, g = 1, b = 1, id = n } end
    end
  end
  ChatTypeInfo.CHANNEL = ChatTypeInfo.CHANNEL or { r = 1, g = 0.75, b = 0.75, id = 900 }
end
local function grupoDeEvento(ev)
  for g, lista in pairs(ChatTypeGroup) do
    for _, e in ipairs(lista) do if e == ev then return g end end
  end
end

---------------------------------------------------------------------------
-- Lo guardado del juego (chat-cache.txt) y su archivo para BANCO_RECARGA
---------------------------------------------------------------------------
local GENERAL = { "SYSTEM", "SAY", "EMOTE", "YELL", "WHISPER", "BN_WHISPER", "PARTY", "PARTY_LEADER", "RAID",
  "RAID_LEADER", "RAID_WARNING", "INSTANCE_CHAT", "INSTANCE_CHAT_LEADER", "GUILD", "OFFICER", "GUILD_ACHIEVEMENT",
  "MONSTER_SAY", "MONSTER_YELL", "SKILL", "LOOT", "CURRENCY", "MONEY", "ACHIEVEMENT", "CHANNEL" }
local function copia(t) local o = {} for i, v in ipairs(t or {}) do o[i] = v end return o end
local function deFabrica()
  local j = {}
  j[1] = { nombre = "General", tam = 14, visible = true, acoplada = 1, grupos = copia(GENERAL), canales = { "General", "Comercio" } }
  j[2] = { nombre = "Registro de combate", tam = 14, visible = true, acoplada = 2, grupos = { "OPENING", "TRADESKILLS", "COMBAT_XP_GAIN" }, canales = {} }
  j[3] = { nombre = "Voz", tam = 14, visible = false, acoplada = false, grupos = {}, canales = {} }
  -- (como en el juego de Toxic: dos ventanas propias cerradas y vacías, «Clan» con letra 18)
  j[4] = { nombre = "Clan", tam = 18, visible = false, acoplada = false, grupos = {}, canales = {} }
  j[5] = { nombre = "Hermandad", tam = 14, visible = false, acoplada = false, grupos = {}, canales = {} }
  for i = 6, MAX do j[i] = { nombre = "", tam = 14, visible = false, acoplada = false, grupos = {}, canales = {} } end
  return j
end
local ARCHIVO = os.getenv("BANCO_GUARDADAS") and (os.getenv("BANCO_GUARDADAS") .. ".chat.lua") or nil
CHAT_JUEGO = nil
if ARCHIVO then
  local f = io.open(ARCHIVO, "r")
  if f then
    local src = f:read("*a")
    f:close()
    local fn = loadstring(src)
    if fn then local ok, t = pcall(fn) if ok and type(t) == "table" then CHAT_JUEGO = t end end
  end
end
CHAT_JUEGO = rawget(_G, "CHAT_JUEGO") or deFabrica()
CHAT_DE_FABRICA = deFabrica

function CHAT_GUARDAR()
  if not ARCHIVO then return end
  local partes = { "return {" }
  for i = 1, MAX do
    local w = CHAT_JUEGO[i]
    local function lista(t) local o = {} for _, v in ipairs(t) do o[#o + 1] = string.format("%q", v) end return "{" .. table.concat(o, ",") .. "}" end
    partes[#partes + 1] = string.format("[%d]={nombre=%q,tam=%d,visible=%s,acoplada=%s,grupos=%s,canales=%s},", i, w.nombre or "",
      tonumber(w.tam) or 14, tostring(w.visible and true or false), w.acoplada and tostring(w.acoplada) or "false", lista(w.grupos), lista(w.canales))
  end
  partes[#partes + 1] = "}"
  local f = io.open(ARCHIVO, "w")
  if f then f:write(table.concat(partes, "\n")) f:close() end
end

local function quitarDe(t, v)
  for i = #t, 1, -1 do if t[i] == v then table.remove(t, i) end end
end
function GetChatWindowInfo(i)
  local w = CHAT_JUEGO[i]
  if not w then return nil end
  return w.nombre, w.tam, 0, 0, 0, 0.25, w.visible, false, w.acoplada, false
end
function GetChatWindowMessages(i) return unpack(CHAT_JUEGO[i] and CHAT_JUEGO[i].grupos or {}) end
function GetChatWindowChannels(i)
  local out = {}
  for _, c in ipairs(CHAT_JUEGO[i] and CHAT_JUEGO[i].canales or {}) do out[#out + 1] = c out[#out + 1] = 0 end
  return unpack(out)
end
function SetChatWindowName(i, n) if CHAT_JUEGO[i] then CHAT_JUEGO[i].nombre = n or "" end end
function SetChatWindowShown(i, si) if CHAT_JUEGO[i] then CHAT_JUEGO[i].visible = si and true or false end end
function SetChatWindowDocked(i, lugar) if CHAT_JUEGO[i] then CHAT_JUEGO[i].acoplada = lugar or false end end
function SetChatWindowSize(i, t) if CHAT_JUEGO[i] then CHAT_JUEGO[i].tam = t end end
function SetChatWindowLocked() end
function SetChatWindowColor() end
function SetChatWindowAlpha() end
function SetChatWindowUninteractable() end
function AddChatWindowMessages(i, g) if CHAT_JUEGO[i] then table.insert(CHAT_JUEGO[i].grupos, g) end end
function RemoveChatWindowMessages(i, g) if CHAT_JUEGO[i] then quitarDe(CHAT_JUEGO[i].grupos, g) end end
function AddChatWindowChannel(i, c) if CHAT_JUEGO[i] then table.insert(CHAT_JUEGO[i].canales, c) return 0 end end
function RemoveChatWindowChannel(i, c) if CHAT_JUEGO[i] then quitarDe(CHAT_JUEGO[i].canales, c) end end
function GetChannelList()
  local out = {}
  for _, c in ipairs(CHAT_CANALES) do out[#out + 1] = c[1] out[#out + 1] = c[2] out[#out + 1] = false end
  return unpack(out)
end
function GetChannelName(n)
  for _, c in ipairs(CHAT_CANALES) do if c[2] == n or c[1] == n then return c[1], c[2] end end
  return 0
end

C_ChatInfo.GetNumReservedChatWindows = function() return CHAT_RESERVADAS end
C_ChatInfo.InChatMessagingLockdown = C_ChatInfo.InChatMessagingLockdown or function() return false end
do
  local C = rawget(_G, "Constants")
  if type(C) ~= "table" then C = {} rawset(_G, "Constants", C) end
  C.ChatFrameConstants = { MaxChatWindows = MAX, MaxChatChannels = 20 }
end
do
  local g0, c0 = GetCVar, C_CVar.GetCVar
  local function leer(prev, n, ...)
    if n == "chatStyle" then return CHAT_ESTILO end
    if n == "whisperMode" then return "inline" end
    return prev(n, ...)
  end
  GetCVar = function(n, ...) return leer(g0, n, ...) end
  C_CVar.GetCVar = function(n, ...) return leer(c0, n, ...) end
end

---------------------------------------------------------------------------
-- Las ventanas (ChatFrame1..10 ya existen: api.lua)
---------------------------------------------------------------------------
CHAT_FRAMES = {}
for i = 1, MAX do CHAT_FRAMES[i] = "ChatFrame" .. i end
GENERAL_CHAT_DOCK = { DOCKED_CHAT_FRAMES = {}, primary = ChatFrame1 }
local DOCK = GENERAL_CHAT_DOCK
local function marco(i) return rawget(_G, "ChatFrame" .. i) end
local function pestana(i) return rawget(_G, "ChatFrame" .. i .. "Tab") end

for i = 1, MAX do
  local cf, tab = marco(i), pestana(i)
  cf:SetID(i)
  tab:SetID(i)
  cf.editBox = rawget(_G, "ChatFrame" .. i .. "EditBox")
  if cf.editBox then cf.editBox.chatFrame = cf end
  cf.messageTypeList, cf.channelList, cf.zoneChannelList, cf._lineas = {}, {}, {}, {}
  function cf:AddMessage(m, r, g, b, id)
    self._lineas[#self._lineas + 1] = { texto = m, id = id }
    if self == ChatFrame1 then PRINTED = (rawget(_G, "PRINTED") or 0) + 1 end
  end
  function cf:GetNumMessages() return #self._lineas end
  function cf:Clear() self._lineas = {} end
  function cf:AddMessageGroup(g)
    if ChatTypeGroup[g] then table.insert(self.messageTypeList, g) AddChatWindowMessages(self:GetID(), g) end
  end
  function cf:ContainsMessageGroup(g)
    for _, v in pairs(self.messageTypeList) do if v == g then return true end end
    return false
  end
  function cf:RemoveMessageGroup(g)
    if not ChatTypeGroup[g] then return end
    for k, v in pairs(self.messageTypeList) do if v:upper() == g:upper() then self.messageTypeList[k] = nil end end
    RemoveChatWindowMessages(self:GetID(), g)
  end
  function cf:RemoveAllMessageGroups()
    for _, v in pairs(self.messageTypeList) do RemoveChatWindowMessages(self:GetID(), v) end
    self.messageTypeList = {}
  end
  function cf:ContainsChannel(c)
    for _, v in pairs(self.channelList) do if v == c then return true end end
    return false
  end
  function cf:AddChannel(c)
    local z = AddChatWindowChannel(self:GetID(), c)
    if z then
      local k = 1
      while self.channelList[k] do k = k + 1 end
      self.channelList[k], self.zoneChannelList[k] = c, z
    end
    return (GetChannelName(c))
  end
  function cf:RemoveChannel(c)
    for k, v in pairs(self.channelList) do if v:upper() == c:upper() then self.channelList[k], self.zoneChannelList[k] = nil, nil end end
    RemoveChatWindowChannel(self:GetID(), c)
  end
  function cf:RemoveAllChannels()
    for _, v in pairs(self.channelList) do RemoveChatWindowChannel(self:GetID(), v) end
    self.channelList, self.zoneChannelList = {}, {}
  end
  function cf:ReceiveAllPrivateMessages() end
  if cf.editBox then function cf.editBox:ClearHistory() end end
end

function FCF_GetChatFrameByID(i) return marco(i) end
function FCF_GetChatWindowInfo(i) return GetChatWindowInfo(i) end
function FCFDock_GetChatFrames(d) return d.DOCKED_CHAT_FRAMES end
function FCFDock_GetSelectedWindow(d) return d.selected end
function FCF_DockUpdate() end
function FCF_FadeInChatFrame() end
function FCF_SetWindowColor() end
function FCF_SetWindowAlpha() end
function FCF_SetLocked() end
function FCF_SetUninteractable() end
function FCF_CheckShowChatFrame(f) f:Show() end
function IsBuiltinChatWindow(f) return f == ChatFrame1 or f == ChatFrame2 or f == ChatFrame3 end

local function acomodarDock()
  for _, f in ipairs(DOCK.DOCKED_CHAT_FRAMES) do
    if f == DOCK.selected then f:Show() else f:Hide() end
  end
end
function FCFDock_SelectWindow(d, f)
  d.selected = f
  acomodarDock()
end
function FCF_SelectDockFrame(f)
  SELECTED_DOCK_FRAME = f
  FCFDock_SelectWindow(DOCK, f)
  FCF_DockUpdate()
end
function FCF_DockFrame(f, lugar, elegir)
  quitarDe(DOCK.DOCKED_CHAT_FRAMES, f)
  lugar = math.min(math.max(tonumber(lugar) or (#DOCK.DOCKED_CHAT_FRAMES + 1), 1), #DOCK.DOCKED_CHAT_FRAMES + 1)
  table.insert(DOCK.DOCKED_CHAT_FRAMES, lugar, f)
  f.isDocked, f.dock = 1, DOCK
  for k, w in ipairs(DOCK.DOCKED_CHAT_FRAMES) do SetChatWindowDocked(w:GetID(), k) end
  pestana(f:GetID()):Show()
  if elegir then FCF_SelectDockFrame(f) else acomodarDock() end
end
function FCF_UnDockFrame(f)
  if f == DOCK.primary or not f.isDocked then return end
  quitarDe(DOCK.DOCKED_CHAT_FRAMES, f)
  f.isDocked, f.dock = nil, nil
  SetChatWindowDocked(f:GetID(), false)
  for k, w in ipairs(DOCK.DOCKED_CHAT_FRAMES) do SetChatWindowDocked(w:GetID(), k) end
  if DOCK.selected == f then FCF_SelectDockFrame(DOCK.DOCKED_CHAT_FRAMES[1]) end
end

function FCF_IsChatWindowIndexReserved(i) return i <= C_ChatInfo.GetNumReservedChatWindows() end
function FCF_IsChatWindowIndexActive(i)
  if select(7, GetChatWindowInfo(i)) then return true end
  local f = marco(i)
  return f and f.isDocked and true or false
end
function FCF_GetNextOpenChatWindowIndex()
  for i = C_ChatInfo.GetNumReservedChatWindows() + 1, MAX do
    if not FCF_IsChatWindowIndexActive(i) then return i end
  end
  return nil
end
function FCF_CanOpenNewWindow() return FCF_GetNextOpenChatWindowIndex() ~= nil end

function FCF_SetWindowName(f, nombre, noGuardar)
  if not nombre or nombre == "" then nombre = "Chat " .. f:GetID() end
  f.name = nombre
  if not noGuardar then SetChatWindowName(f:GetID(), nombre) end
  pestana(f:GetID()):SetText(nombre)
end
function FCF_SetChatWindowFontSize(_, f, tam)
  f = f or rawget(_G, "SELECTED_CHAT_FRAME") or ChatFrame1
  local a, _, c = f:GetFont()
  f:SetFont(a, tam, c)
  SetChatWindowSize(f:GetID(), tam)
end
function FCF_CopyChatSettings(a, de)
  local _, tam = GetChatWindowInfo(de:GetID())
  FCF_SetChatWindowFontSize(nil, a, tam)
end

function FCF_OpenNewWindow(nombre, sinGrupos)
  local i = FCF_GetNextOpenChatWindowIndex()
  if not i then return end
  local f = marco(i)
  FCF_SetWindowName(f, nombre)
  f:Clear()
  f:RemoveAllMessageGroups()
  f:RemoveAllChannels()
  if not sinGrupos then
    for _, g in ipairs({ "SAY", "YELL", "GUILD", "WHISPER", "BN_WHISPER", "PARTY", "PARTY_LEADER", "CHANNEL" }) do f:AddMessageGroup(g) end
  end
  f:Show()
  pestana(i):Show()
  SetChatWindowShown(i, true)
  FCF_DockFrame(f, #DOCK.DOCKED_CHAT_FRAMES + 1, true)
  ChatFrameUtil.SetLastActiveWindow(f.editBox)
  return f, i
end
CHAT_NUEVAS = 0
do
  local abrir = FCF_OpenNewWindow
  FCF_OpenNewWindow = function(...)
    local f, i = abrir(...)
    if f then CHAT_NUEVAS = CHAT_NUEVAS + 1 end
    return f, i
  end
end

-- ¿Llama Alfa? (la pila, sin contar el banco ni el juego simulado)
local function llamaAlfa()
  for nivel = 3, 14 do
    local i = debug.getinfo(nivel, "S")
    if not i then return false end
    local s = i.source or ""
    if s:find("^@Alfa") then return true end
  end
  return false
end
-- La pila como la da el juego («Interface/AddOns/Alfa_X/archivo.lua:12: in function ...»), para que lo que la lee
-- (el canario de Errores.lua) vea quién llamó. Antes, en el banco, debugstack daba "" siempre.
do
  local antes = debugstack
  debugstack = function(inicio, cuantas)
    local out = {}
    local n = tonumber(cuantas) or 40
    for nivel = (tonumber(inicio) or 1) + 1, 60 do
      local i = debug.getinfo(nivel, "Sl")
      if not i then break end
      local s = i.source or ""
      if s:sub(1, 1) == "@" then
        out[#out + 1] = "Interface/AddOns/" .. s:sub(2) .. ":" .. tostring(i.currentline or 0) .. ": in function"
        if #out >= n then break end
      end
    end
    if #out == 0 and antes then return antes(inicio, cuantas) end
    return table.concat(out, "\n")
  end
end
local function enPelea()
  local f = rawget(_G, "InCombatLockdown")
  local ok, si = pcall(f)
  return ok and si and true or false
end
function DisplayInterfaceActionBlockedMessage()
  CHAT_BLOQUEOS_SILENCIOSOS = CHAT_BLOQUEOS_SILENCIOSOS + 1
  if CHAT_BLOQUEOS_SILENCIOSOS == 1 then ChatFrameUtil.AddSystemMessage("Acción de interfaz bloqueada por un addon.") end
end
function HideUIPanel(f)
  if not f or not f:IsShown() then return end
  if enPelea() and llamaAlfa() then
    if CHAT_BLOQUEO_ES_ERROR then NOTE("BLOQUEO SILENCIOSO", "HideUIPanel desde Alfa en pelea" .. debug.traceback("", 2)) end
    DisplayInterfaceActionBlockedMessage()
    return
  end
  f:Hide()
end
CHAT_RESET_LLAMADO = 0
function FCF_ResetChatWindows()
  CHAT_RESET_LLAMADO = CHAT_RESET_LLAMADO + 1
  if llamaAlfa() then NOTE("FCF_ResetChatWindows", "Alfa nunca debe restablecer el chat del jugador") end
end
function FCF_Close(f, otro)
  f = otro or f
  if not f or f == ChatFrame1 then return end
  FCF_UnDockFrame(f)
  HideUIPanel(f)
  pestana(f:GetID()):Hide()
  SetChatWindowShown(f:GetID(), false)
  if CHAT_ESTILO == "im" and rawget(_G, "LAST_ACTIVE_CHAT_EDIT_BOX") == f.editBox then ChatFrameUtil.SetLastActiveWindow(ChatFrame1.editBox) end
  f:RemoveAllMessageGroups()
  f:RemoveAllChannels()
end
function FCF_RestoreChatsToFrame(a, de)
  for _, g in pairs(de.messageTypeList) do a:AddMessageGroup(g) end
  for _, c in pairs(de.channelList) do a:AddChannel(c) end
end
function FCF_PopInWindow(f, otro)
  f = otro or f
  if not f or f == ChatFrame1 then return end
  FCF_RestoreChatsToFrame(ChatFrame1, f)
  FCF_Close(f)
end
-- El clic del jugador en su pestaña (izquierdo elige, central cierra).
function CHAT_CLIC_PESTANA(i, boton)
  local f = marco(i)
  if boton == "MiddleButton" then
    if not IsBuiltinChatWindow(f) then FCF_PopInWindow(pestana(i), f) end
    return
  end
  SELECTED_CHAT_FRAME = f
  if f.isDocked and DOCK.selected ~= f then FCF_SelectDockFrame(f) end
end

---------------------------------------------------------------------------
-- La caja de escribir y los filtros (ChatFrameUtil)
---------------------------------------------------------------------------
ACTIVE_CHAT_EDIT_BOX, LAST_ACTIVE_CHAT_EDIT_BOX = nil, ChatFrame1.editBox
CHAT_FILTROS = {}
ChatFrameUtil = {}
function ChatFrameUtil.GetActiveWindow() return rawget(_G, "ACTIVE_CHAT_EDIT_BOX") end
function ChatFrameUtil.SetLastActiveWindow(caja)
  local activa = rawget(_G, "ACTIVE_CHAT_EDIT_BOX")
  if CHAT_ESTILO == "im" and activa and activa ~= caja then
    CHAT_CAJA_CORTADA = CHAT_CAJA_CORTADA + 1
    ACTIVE_CHAT_EDIT_BOX = nil
  end
  LAST_ACTIVE_CHAT_EDIT_BOX = caja
end
function ChatFrameUtil.OpenChat(texto, cf)
  cf = cf or rawget(_G, "SELECTED_CHAT_FRAME") or ChatFrame1
  ACTIVE_CHAT_EDIT_BOX = cf.editBox
  CHAT_ABIERTO = texto
  return true
end
function ChatFrameUtil.InsertLink(l)
  if not rawget(_G, "ACTIVE_CHAT_EDIT_BOX") then return false end
  CHAT_ABIERTO = (rawget(_G, "CHAT_ABIERTO") or "") .. tostring(l)
  return true
end
function ChatFrameUtil.AddSystemMessage(t) ChatFrame1:AddMessage(t, 1, 1, 0, ChatTypeInfo.SYSTEM.id) end
function ChatFrameUtil.AddMessageEventFilter(ev, fn)
  CHAT_FILTROS[ev] = CHAT_FILTROS[ev] or {}
  for _, f in ipairs(CHAT_FILTROS[ev]) do if f == fn then return end end
  table.insert(CHAT_FILTROS[ev], fn)
end
function ChatFrameUtil.RemoveMessageEventFilter(ev, fn) if CHAT_FILTROS[ev] then quitarDe(CHAT_FILTROS[ev], fn) end end
function ChatFrameUtil.GetMessageEventFilters(ev) return CHAT_FILTROS[ev] end
function ChatFrameUtil.StopFlash() end
ChatFrame_AddMessageEventFilter = ChatFrameUtil.AddMessageEventFilter
ChatFrame_RemoveMessageEventFilter = ChatFrameUtil.RemoveMessageEventFilter
if os.getenv("BANCO_SIN_OBSOLETAS") and os.getenv("BANCO_SIN_OBSOLETAS") ~= "0" then
  ChatFrame_OpenChat = nil
else
  ChatFrame_OpenChat = function(t, cf) return ChatFrameUtil.OpenChat(t, cf) end
end
-- Una escena «escribe» en la caja de la ventana i (nil: suelta la caja).
function CHAT_ESCRIBIENDO(i)
  if i then ACTIVE_CHAT_EDIT_BOX = marco(i).editBox LAST_ACTIVE_CHAT_EDIT_BOX = ACTIVE_CHAT_EDIT_BOX
  else ACTIVE_CHAT_EDIT_BOX = nil end
end

-- Reparte un mensaje como el juego: a cada ventana que recibe su tipo; cada filtro una vez por ventana.
CHAT_FILTRADOS = 0
function ENTREGAR_CHAT(ev, msg, autor, ...)
  local g = grupoDeEvento(ev)
  local canal = select(7, ...) -- (arg9 del evento: el nombre del canal)
  local tipo = ev:gsub("^CHAT_MSG_", "")
  local info = ChatTypeInfo[tipo] or ChatTypeInfo.SYSTEM
  local llego = 0
  for i = 1, MAX do
    local f = marco(i)
    local activa = FCF_IsChatWindowIndexActive(i)
    local recibe = activa and ((g and f:ContainsMessageGroup(g)) or (ev == "CHAT_MSG_CHANNEL" and canal and f:ContainsChannel(canal)))
    if recibe then
      local m, a, tirar = msg, autor, false
      local extra = { ... }
      for _, fn in ipairs(CHAT_FILTROS[ev] or {}) do
        local r = { pcall(fn, f, ev, m, a, unpack(extra)) }
        if r[1] then
          if r[2] then tirar = true break end
          if r[3] ~= nil then m = r[3] end
          if r[4] ~= nil then a = r[4] end
        else
          NOTE("filtro del chat", r[2])
        end
      end
      if tirar then CHAT_FILTRADOS = CHAT_FILTRADOS + 1
      else f:AddMessage(m, info.r, info.g, info.b, info.id) llego = llego + 1 end
    end
  end
  FIRE_EVENT(ev, msg, autor, ...)
  return llego
end

---------------------------------------------------------------------------
-- El menú de la pestaña (MENU_FCF_TAB)
---------------------------------------------------------------------------
CHAT_MENUS = {}
do
  local M0 = rawget(_G, "Menu")
  if type(M0) ~= "table" then M0 = {} rawset(_G, "Menu", M0) end
  local modificar = rawget(M0, "ModifyMenu")
  M0.ModifyMenu = function(tag, fn)
    CHAT_MENUS[tag] = CHAT_MENUS[tag] or {}
    table.insert(CHAT_MENUS[tag], fn)
    if type(modificar) == "function" then pcall(modificar, tag, fn) end
  end
end
local function descripcion(texto, fn)
  local d = { texto = texto, fn = fn, hijos = {}, divisores = 0, activo = true }
  function d:CreateButton(t, f) local h = descripcion(t, f) table.insert(self.hijos, h) return h end
  function d:CreateDivider() self.divisores = self.divisores + 1 end
  function d:CreateTitle(t) return self:CreateButton(t) end
  function d:SetEnabled(si) self.activo = si and true or false end
  return d
end
function ABRIR_MENU_PESTANA(i)
  local raiz = descripcion("MENU_FCF_TAB")
  raiz:CreateButton("Cambiar nombre")
  if i == 1 then raiz:CreateButton("Nueva ventana") end
  if not IsBuiltinChatWindow(marco(i)) then raiz:CreateButton("Cerrar ventana", function() FCF_PopInWindow(pestana(i), marco(i)) end) end
  CURRENT_CHAT_FRAME_ID = i
  for _, fn in ipairs(CHAT_MENUS.MENU_FCF_TAB or {}) do
    local ok, e = pcall(fn, pestana(i), raiz, nil)
    if not ok then NOTE("menú de la pestaña", e) end
  end
  return raiz
end
function CHAT_BOTON_MENU(raiz, texto)
  for _, h in ipairs(raiz.hijos) do if h.texto == texto or (type(h.texto) == "string" and h.texto:find(texto, 1, true)) then return h end end
end

---------------------------------------------------------------------------
-- Al entrar: el juego rearma cada ventana de lo guardado (UPDATE_CHAT_WINDOWS)
---------------------------------------------------------------------------
function CHAT_REARMAR()
  DOCK.DOCKED_CHAT_FRAMES = {}
  local orden = {}
  for i = 1, MAX do
    local w, f = CHAT_JUEGO[i], marco(i)
    -- una ventana oculta y fuera del dock se cierra vacía (FloatingChatFrame.lua:484-540)
    if i > 1 and not w.visible and not w.acoplada then w.grupos, w.canales = {}, {} end
    f.messageTypeList, f.channelList, f.zoneChannelList = copia(w.grupos), copia(w.canales), {}
    f.name = w.nombre
    f:SetFont("Fonts\\ARIALN.TTF", w.tam or 14, "")
    pestana(i):SetText(w.nombre ~= "" and w.nombre or ("Chat " .. i))
    f.isDocked, f.dock = nil, nil
    if w.acoplada then orden[#orden + 1] = { i = i, lugar = tonumber(w.acoplada) or i } end
    if not w.acoplada then pestana(i):Hide() f:Hide() end
  end
  table.sort(orden, function(a, b) return a.lugar < b.lugar end)
  for _, o in ipairs(orden) do
    local f = marco(o.i)
    table.insert(DOCK.DOCKED_CHAT_FRAMES, f)
    f.isDocked, f.dock = 1, DOCK
    pestana(o.i):Show()
  end
  DOCK.selected = ChatFrame1
  SELECTED_CHAT_FRAME, SELECTED_DOCK_FRAME = ChatFrame1, ChatFrame1
  acomodarDock()
end
CHAT_REARMAR()

-- Lo que el juego guarda al salir (y con un /reload): el archivo de BANCO_RECARGA.
do
  local f = CreateFrame("Frame")
  f:RegisterEvent("PLAYER_LOGOUT")
  f:SetScript("OnEvent", function() CHAT_GUARDAR() end)
end

-- Para las escenas.
function CHAT_LINEAS(i) return marco(i)._lineas end
function CHAT_TIPOS(i)
  local t = {}
  for _, g in pairs(marco(i).messageTypeList) do t[#t + 1] = g end
  table.sort(t)
  return t
end
function CHAT_ELEGIDA() return DOCK.selected end
function CHAT_CANALES_DE(i)
  local t = {}
  for _, c in pairs(marco(i).channelList) do t[#t + 1] = c end
  table.sort(t)
  return t
end
