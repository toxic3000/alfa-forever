-- Serie 1.5.0: lo que comparten sus escenas (tools/serie150.py las corre todas).
--
-- Cada escena lo carga al empezar:
--   assert(loadfile("tools/banco/serie150_comun.lua"))()
-- y usa, además de comun.lua (PASO, REVISA, TIEMPO, PRUEBA_ENTRAR...):
--
--   SERIE.Combate(si)           entra o sale de la pelea como el juego: InCombatLockdown,
--                               UnitAffectingCombat y PLAYER_REGEN_DISABLED/ENABLED
--   SERIE.bloqueos              lo que el juego habría bloqueado («Alfa se ha bloqueado...»):
--                               un marco seguro tocado en pelea, una función restringida sin
--                               clic, algo protegido en pelea (ordenar bolsas, aprender un
--                               talento, mover la pantalla, abrir una ventana del juego)
--   SERIE.pesadoEnCombate       paquetes de Alfa cargados en plena pelea (regla de Alfa)
--   SERIE.enviados              cada mensaje que salió de Alfa (chat, addon, club, susurro)
--   SERIE.avisos                cada aviso que vio el jugador (K.Aviso) { titulo, texto }
--   SERIE.chat                  cada línea que Alfa escribió en tu chat
--   SERIE.Textos(raiz)          los textos a la vista bajo raiz (o en toda la pantalla)
--   SERIE.Hay(textos, trozo)    si algún texto lleva ese trozo (sin colores)
--   SERIE.Limpio(s)             el texto sin colores ni íconos
--   SERIE.Fin()                 la línea «ESCENARIO» y PRUEBA_FIN()
--
-- Lo que mira es lo que el jugador ve o lo que queda guardado; nunca el interior
-- de un módulo, salvo para preparar la escena.

SERIE = SERIE or {}
local S = SERIE
S.bloqueos, S.pesadoEnCombate, S.enviados, S.avisos, S.chat = {}, {}, {}, {}, {}
S.combate = false

local function pila() return debug.traceback("", 3) end
local function bloqueo(que)
  S.bloqueos[#S.bloqueos + 1] = que
  NOTE("ADDON_ACTION_BLOCKED", que .. pila())
end
-- ¿Lo llamó Alfa? (la escena misma puede llamar lo que quiera para preparar)
local function deAlfa()
  for nivel = 3, 12 do
    local i = debug.getinfo(nivel, "S")
    if not i then return false end
    local s = i.source or ""
    if s:find("^@Alfa") then return true end
    if s == "@drive.lua" or s == "@serie150_comun.lua" then return false end
  end
  return false
end
S.DeAlfa = deAlfa

---------------------------------------------------------------------------
-- El juego pasa un punto del mundo a su mapa (C_Map.GetMapPosFromWorldPos): el
-- banco no lo tiene; aquí sale de los marcos del banco (marcos.lua: los medidos en
-- el juego, tools/mapas.json). El mapa más chico que contiene el punto, como el juego.
---------------------------------------------------------------------------
do
  local Cl = rawget(_G, "AlfaBase") and AlfaBase.Cliente
  local marcos = Cl and Cl.MARCOS_ERA
  local CONTINENTES = { [947] = true, [1414] = true, [1415] = true }
  local function dentro(m, wx, wy)
    local x = (wy - m.left) / (m.right - m.left)
    local y = (wx - m.top) / (m.bottom - m.top)
    return x, y, x >= 0 and x <= 1 and y >= 0 and y <= 1
  end
  local function vec(x, y) return { x = x, y = y, GetXY = function(v) return v.x, v.y end } end
  if type(marcos) == "table" and not rawget(C_Map, "GetMapPosFromWorldPos") then
    C_Map.GetMapPosFromWorldPos = function(c, pos, mapa)
      local wx, wy = pos.x, pos.y
      if type(pos.GetXY) == "function" then wx, wy = pos:GetXY() end
      if mapa then
        local m = rawget(marcos, mapa)
        if not (m and m.c == c) then return nil end
        local x, y = dentro(m, wx, wy)
        return mapa, vec(x, y)
      end
      local mejor, area, bx, by
      for id, m in pairs(marcos) do
        if type(id) == "number" and not CONTINENTES[id] and type(m) == "table" and m.c == c then
          local x, y, si = dentro(m, wx, wy)
          local a = math.abs((m.right - m.left) * (m.bottom - m.top))
          if si and (not area or a < area) then mejor, area, bx, by = id, a, x, y end
        end
      end
      if not mejor then return nil end
      return mejor, vec(bx, by)
    end
    SERIE_MAPAS_DEL_BANCO = true
  end
  -- y al revés: un punto de un mapa (0-1) en el mundo
  if type(marcos) == "table" then
    C_Map.GetWorldPosFromMapPos = function(mapa, pos)
      local m = rawget(marcos, mapa)
      if not (m and pos) then return nil end
      local x, y = pos.x, pos.y
      if type(pos.GetXY) == "function" then x, y = pos:GetXY() end
      return m.c, vec(m.top + (m.bottom - m.top) * y, m.left + (m.right - m.left) * x)
    end
  end
end

---------------------------------------------------------------------------
-- La pelea
---------------------------------------------------------------------------
InCombatLockdown = function() return S.combate end
local uac = UnitAffectingCombat
UnitAffectingCombat = function(u, ...)
  if u == "player" then return S.combate end
  return uac(u, ...)
end
function S.Combate(si)
  si = si and true or false
  if si == S.combate then return end
  S.combate = si
  if si then
    FIRE_EVENT("PLAYER_REGEN_DISABLED")
    FIRE_EVENT("PLAYER_ENTER_COMBAT")
  else
    FIRE_EVENT("PLAYER_LEAVE_COMBAT")
    FIRE_EVENT("PLAYER_REGEN_ENABLED")
  end
end

---------------------------------------------------------------------------
-- Lo que el juego bloquearía (como prueba_140_dia, para toda la serie)
---------------------------------------------------------------------------
local seguros = setmetatable({}, { __mode = "k" })
local creaFrame = CreateFrame
CreateFrame = function(kind, name, parent, template, ...)
  local f = creaFrame(kind, name, parent, template, ...)
  if type(template) == "string" and template:find("Secure", 1, true) then seguros[f] = true end
  return f
end
S.EsSeguro = function(f) return seguros[f] == true end
local mt = getmetatable(creaFrame("Frame"))
local indice0 = mt.__index
local PROTEGIDAS = { SetAttribute = true, Show = true, Hide = true, SetPoint = true, ClearAllPoints = true,
  SetSize = true, SetWidth = true, SetHeight = true, SetParent = true, SetShown = true, EnableMouse = true,
  SetAllPoints = true, SetScale = true }
local envoltura = {}
mt.__index = function(t, k)
  local v = indice0(t, k)
  if type(v) ~= "function" or not PROTEGIDAS[k] or not seguros[t] then return v end
  envoltura[k] = envoltura[k] or function(self, ...)
    if S.combate and seguros[self] then bloqueo(k .. " en un marco seguro en pelea (" .. tostring(rawget(self, "_name")) .. ")") end
    return v(self, ...)
  end
  return envoltura[k]
end
-- El mundo y la pantalla (Escritorio): en pelea, protegidos.
for _, f in ipairs({ WorldFrame, UIParent }) do
  if f then seguros[f] = true end
end

-- Funciones restringidas (HasRestrictions): nunca sin un clic del jugador.
local function restringida(nombre)
  return function() if deAlfa() then bloqueo(nombre .. " llamada por Alfa sin un clic") end end
end
SetRaidTarget = restringida("SetRaidTarget")
C_Club = C_Club or {}
C_Club.SendCharacterInvitation = restringida("C_Club.SendCharacterInvitation")
PurchaseBankTab = restringida("PurchaseBankTab")

-- Protegidas en pelea: Alfa debe esperar a que acabe.
S.hechoTrasPelea = {}
local function enPelea(nombre, real)
  return function(...)
    if S.combate and deAlfa() then bloqueo(nombre .. " en pelea") return end
    S.hechoTrasPelea[nombre] = (S.hechoTrasPelea[nombre] or 0) + 1
    if real then return real(...) end
  end
end
S.ProtegidaEnPelea = enPelea
ShowUIPanel = enPelea("ShowUIPanel", rawget(_G, "ShowUIPanel"))
HideUIPanel = enPelea("HideUIPanel", rawget(_G, "HideUIPanel"))
LearnTalent = enPelea("LearnTalent", rawget(_G, "LearnTalent"))
C_Container = C_Container or {}
C_Container.SortBags = enPelea("C_Container.SortBags", C_Container.SortBags)
C_Container.SortBankBags = enPelea("C_Container.SortBankBags", C_Container.SortBankBags)
C_Container.PickupContainerItem = enPelea("C_Container.PickupContainerItem", C_Container.PickupContainerItem)
PickupContainerItem = enPelea("PickupContainerItem", rawget(_G, "PickupContainerItem"))
C_VideoOptions = C_VideoOptions or {}
C_VideoOptions.SetGameWindowSize = enPelea("C_VideoOptions.SetGameWindowSize", rawget(C_VideoOptions, "SetGameWindowSize"))
RestartGx = enPelea("RestartGx", rawget(_G, "RestartGx"))

-- Cargar un paquete de Alfa en pelea: el juego lo deja, la regla de Alfa no («nada pesado en combate»).
local CA = C_AddOns
local carga0 = CA.LoadAddOn
S.cargados = {}
CA.LoadAddOn = function(n, ...)
  if S.combate and deAlfa() and not LOADED[n] then
    S.pesadoEnCombate[#S.pesadoEnCombate + 1] = tostring(n)
    NOTE("PESADO EN PELEA", "Alfa cargó " .. tostring(n) .. " en plena pelea" .. pila())
  end
  local ok, por = carga0(n, ...)
  if ok then S.cargados[#S.cargados + 1] = tostring(n) end
  return ok, por
end
LoadAddOn = CA.LoadAddOn

---------------------------------------------------------------------------
-- Lo que sale de Alfa hacia otros
---------------------------------------------------------------------------
local function anotar(que) return function(...) if deAlfa() then S.enviados[#S.enviados + 1] = que .. ": " .. table.concat({ tostring((select(1, ...))), tostring((select(2, ...))), tostring((select(3, ...))) }, " | ") end end end
SendChatMessage = anotar("SendChatMessage")
C_ChatInfo.SendAddonMessage = anotar("SendAddonMessage")
C_ChatInfo.SendAddonMessageLogged = anotar("SendAddonMessageLogged")
BNSendWhisper = anotar("BNSendWhisper")
C_Club.SendMessage = anotar("C_Club.SendMessage")

---------------------------------------------------------------------------
-- Lo que ve el jugador
---------------------------------------------------------------------------
function S.Limpio(s)
  s = tostring(s or "")
  s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|H.-|h(.-)|h", "%1")
  return s
end
local function bajo(f, raiz)
  if not raiz then return true end
  local p = f
  for _ = 1, 60 do
    if p == raiz then return true end
    p = rawget(p, "_parent")
    if not p then return false end
  end
  return false
end
function S.Textos(raiz)
  local out = {}
  for _, f in ipairs(ALL_FRAMES()) do
    if rawget(f, "_kind") == "FontString" and f:IsVisible() and bajo(f, raiz) then
      local t = rawget(f, "_text")
      if t and t ~= "" then out[#out + 1] = S.Limpio(t) end
    end
  end
  return out
end
-- Las cadenas de texto a la vista, con su marco (para revisar tamaños)
function S.Letreros(raiz)
  local out = {}
  for _, f in ipairs(ALL_FRAMES()) do
    if rawget(f, "_kind") == "FontString" and f:IsVisible() and bajo(f, raiz) and (rawget(f, "_text") or "") ~= "" then out[#out + 1] = f end
  end
  return out
end
-- Un clic como el del jugador: el botón a la vista que muestra ese texto (el texto
-- exacto primero; si no, el que lo contiene). -> el botón, o nil si no hay ninguno
local function clicable(f)
  local p = f
  for _ = 1, 8 do
    p = rawget(p, "_parent")
    if not p then return nil end
    local sc = rawget(p, "_scripts")
    if (sc and (sc.OnClick or sc.OnMouseUp or sc.OnMouseDown)) or rawget(p, "alClic") then return p end
  end
  return nil
end
function S.Boton(trozo, raiz)
  local exacto, parecido
  for _, f in ipairs(S.Letreros(raiz)) do
    local t = S.Limpio(rawget(f, "_text"))
    local b = (t == trozo or t:find(trozo, 1, true)) and clicable(f)
    if b and b:IsVisible() and b:IsEnabled() ~= false then
      if t == trozo then exacto = exacto or b else parecido = parecido or b end
    end
  end
  return exacto or parecido
end
function S.Clic(trozo, raiz, boton)
  local b = S.Boton(trozo, raiz)
  if not b then return nil end
  local sc = rawget(b, "_scripts")
  if sc and sc.OnClick then b:Click(boton or "LeftButton")
  elseif sc and (sc.OnMouseDown or sc.OnMouseUp) then
    if sc.OnMouseDown then sc.OnMouseDown(b, boton or "LeftButton") end
    if sc.OnMouseUp then sc.OnMouseUp(b, boton or "LeftButton") end
  elseif rawget(b, "alClic") then b.alClic(b) end
  return b
end

function S.Hay(textos, trozo)
  for _, t in ipairs(textos) do if t:find(trozo, 1, true) then return t end end
  return nil
end

-- Los avisos y el chat de Alfa (se instalan cuando el Kit existe: tras cargar los módulos).
function S.Escuchar()
  local N = rawget(_G, "AlfaNucleo")
  local K = N and N.Kit
  if K and K.Aviso and K.Aviso ~= S._envuelto then
    local aviso0 = K.Aviso
    S._aviso = aviso0
    S._envuelto = function(o, ...)
      local r = aviso0(o, ...)
      if r then
        local t = type(o) == "table" and o or { texto = o }
        S.avisos[#S.avisos + 1] = { titulo = S.Limpio(t.titulo), texto = S.Limpio(t.texto), pedido = t.pedido }
      end
      return r
    end
    K.Aviso = S._envuelto
  end
  for i = 1, NUM_CHAT_WINDOWS or 1 do
    local cf = rawget(_G, "ChatFrame" .. i)
    if cf and rawget(cf, "AddMessage") ~= rawget(cf, "_serieChat") then
      local am = cf.AddMessage
      local w = function(self, m, ...)
        S.chat[#S.chat + 1] = S.Limpio(m)
        return am(self, m, ...)
      end
      rawset(cf, "AddMessage", w)
      rawset(cf, "_serieChat", w)
    end
  end
end

-- Entrar escucha antes y después (lo que se engancha al entrar queda debajo de la escucha)
local entrar0 = PRUEBA_ENTRAR
PRUEBA_ENTRAR = function(...)
  S.Escuchar()
  entrar0(...)
  S.Escuchar()
end

-- Cuántas veces sale un trozo en avisos y chat
function S.Dicho(trozo)
  local n = 0
  for _, a in ipairs(S.avisos) do
    if (a.titulo .. " " .. a.texto):find(trozo, 1, true) then n = n + 1 end
  end
  for _, l in ipairs(S.chat) do if l:find(trozo, 1, true) then n = n + 1 end end
  return n
end

function S.Escenario(n, nombre)
  S.n, S.nombre = n, nombre
  PRUEBA_AREA("serie 1.5.0 " .. tostring(n))
end
function S.Fin(extra)
  print(("ESCENARIO %s: %s%s, %d bloqueos, %d errores"):format(tostring(S.n), tostring(S.nombre), extra and (" (" .. extra .. ")") or "", #S.bloqueos, #ERRORS))
  PRUEBA_FIN()
end

-- Copia honda (para comparar lo guardado antes y después)
function S.Copia(t, visto)
  if type(t) ~= "table" then return t end
  visto = visto or {}
  if visto[t] then return visto[t] end
  local c = {}
  visto[t] = c
  for k, v in pairs(t) do c[k] = S.Copia(v, visto) end
  return c
end
-- Cada hoja de una tabla como «ruta = valor»
function S.Hojas(t, pref, out)
  out = out or {}
  for k, v in pairs(t or {}) do
    local r = (pref and (pref .. ".") or "") .. tostring(k)
    if type(v) == "table" then S.Hojas(v, r, out) else out[r] = v end
  end
  return out
end
