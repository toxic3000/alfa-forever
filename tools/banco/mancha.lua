-- La mancha del juego (taint), lo mínimo para el clic de un objeto (1.5.0).
--
-- Bug del juego real: «Alfa_Bolsas se ha bloqueado de una acción disponible solo
-- para la interfaz de usuario de Blizzard» (con Desactivar / Ignorar) es
-- ADDON_ACTION_FORBIDDEN: el clic derecho en un objeto (una poción) corre código
-- seguro de Blizzard (ContainerFrameItemButton_OnClick, Mainline/ContainerFrame.lua
-- de referencia/) que llega a C_Container.UseContainerItem, protegida. Si en el
-- camino lee un valor que escribió Alfa, la ejecución queda manchada y el juego la
-- prohíbe. El banco no tenía mancha: esto la pone, solo para las fuentes clásicas
-- que importan aquí:
--   * lo que escribe el código del juego (un OnShow, un OnHide, un SetBagID) queda
--     con la mancha de quien lo hizo correr: si Alfa está en la pila (mostró,
--     ocultó o cambió de padre un marco del juego, o llamó ToggleAllBags), la
--     mancha es suya; si fue el jugador (la escena), no;
--   * el clic mismo llamado desde Alfa (b:Click()) ya va manchado;
--   * un campo que el clic lee (bagID, GetBagID, OnClick...) escrito por Alfa en
--     el botón del objeto;
--   * una función del juego del camino del clic que Alfa reemplazó.
--
-- Lo que trae (una escena lo carga ANTES de PRUEBA_ENTRAR, para que Alfa encuentre
-- el banco y las bolsas del juego al cargar):
--   MANCHA.Quien()                   el addon de Alfa en la pila (la ejecución manchada) | nil
--   MANCHA.Escribir(t, campo, v)     el juego escribe (con la mancha de ahora)
--   MANCHA.Leer(t, campo, lectura)   el juego lee: si estaba manchado, mancha la lectura
--   MANCHA.ClicDerecho(boton)        el clic derecho del jugador en un botón de objeto
--                                    (el de Blizzard, con su lectura) -> "usado" | "prohibido"
--   MANCHA.prohibidos                cada ADDON_ACTION_FORBIDDEN { addon, por }
--   BankFrame (con BankPanel), ContainerFrame1 (la mochila del juego, MANCHA.botones)
--   y ToggleAllBags / OpenAllBags / CloseAllBags del juego, de mentira.
MANCHA = MANCHA or {}
local Mn = MANCHA
Mn.prohibidos, Mn.usados = {}, {}

local function quien()
  for nivel = 3, 40 do
    local i = debug.getinfo(nivel, "S")
    if not i then break end
    local a = (i.source or ""):match("^@(Alfa[^\\/]*)")
    if a then return a end
  end
  return nil
end
Mn.Quien = quien

local manchas = setmetatable({}, { __mode = "k" }) -- tabla -> { campo -> addon }
-- de: el addon que mancha (nil: el de la pila ahora; false: el juego, sin mancha)
function Mn.Escribir(t, campo, v, de)
  rawset(t, campo, v)
  local a = de
  if a == nil then a = quien() end
  manchas[t] = manchas[t] or {}
  manchas[t][campo] = a or false
end
function Mn.Leer(t, campo, lectura)
  local m = manchas[t] and manchas[t][campo]
  if m and lectura and not lectura.mancha then lectura.mancha = m .. " (" .. tostring(campo) .. ")" end
  return rawget(t, campo)
end
function Mn.Mancha(t, campo) -- addon | false (lo escribió el juego) | nil (nadie lo anotó)
  local m = manchas[t]
  if m == nil then return nil end
  return m[campo]
end

-- Las funciones del juego del camino del clic, como estaban antes de Alfa.
local DEL_CLIC = { "ContainerFrameItemButton_OnClick", "MerchantFrame_ResetRefundItem", "BankUtil_IsAccountBankDepositRefundable",
  "ContainerFrame_GetExtendedPriceString", "ToggleAllBags", "OpenAllBags", "CloseAllBags" }
local originales = {}

---------------------------------------------------------------------------
-- El banco del juego (Mainline/BankFrameTemplates.lua): su OnShow elige la
-- pestaña (BankPanel:SetBankType escribe bankType) y el clic de cada objeto lee
-- BankFrame:GetActiveBankType() antes de UseContainerItem.
---------------------------------------------------------------------------
local BF = CreateFrame("Frame", "BankFrame", UIParent)
BF:SetSize(386, 430)
BF:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
BF:Hide()
local BP = CreateFrame("Frame", "BankPanel", BF)
BP:SetAllPoints(BF)
rawset(BF, "BankPanel", BP)
Mn.BankFrame, Mn.BankPanel = BF, BP
BF:SetScript("OnShow", function() Mn.Escribir(BP, "bankType", 0) end)
BF:SetScript("OnHide", function() if C_Bank and C_Bank.CloseBankFrame then C_Bank.CloseBankFrame() end end)
rawset(BF, "GetActiveBankType", function(self, lectura)
  local p = rawget(self, "BankPanel")
  return p:IsShown() and Mn.Leer(p, "bankType", lectura) or nil
end)

---------------------------------------------------------------------------
-- La mochila del juego (ContainerFrame1) con sus botones de objeto: su OnShow
-- arma cada botón (Initialize -> SetBagID, que escribe bagID si cambió); su OnHide
-- anota que se cerró (lo lee el siguiente OnShow).
---------------------------------------------------------------------------
local CF = CreateFrame("Frame", "ContainerFrame1", UIParent)
CF:SetSize(200, 200)
CF:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -20, 100)
CF:SetID(0)
CF:Hide()
Mn.ContainerFrame = CF
Mn.botones = {}
for s = 1, 16 do
  local b = CreateFrame("ItemButton", "ContainerFrame1Item" .. s, CF, "ContainerFrameItemButtonTemplate")
  b:SetSize(37, 37)
  b:SetPoint("TOPLEFT", CF, "TOPLEFT", ((s - 1) % 4) * 40, -math.floor((s - 1) / 4) * 40)
  b:SetID(s)
  Mn.Escribir(b, "GetBagID", function(self, lectura)
    local id = Mn.Leer(self, "bagID", lectura)
    if id ~= nil then return id end
    return self:GetParent():GetID()
  end, false)
  Mn.botones[s] = b
end
NUM_CONTAINER_FRAMES = 13
CF:SetScript("OnShow", function(self)
  -- Lo que se lee al abrir pasa su mancha a lo que se escribe (como el juego).
  local lectura = {}
  Mn.Leer(self, "cerrada", lectura)
  local de = quien() or (lectura.mancha and lectura.mancha:match("^(%S+)")) or nil
  for _, b in ipairs(Mn.botones) do
    if rawget(b, "bagID") ~= 0 then Mn.Escribir(b, "bagID", 0, de) end
  end
  Mn.Escribir(self, "cerrada", false, de)
end)
-- (al cerrar, los botones vuelven a su pila: el siguiente OnShow los arma otra vez)
CF:SetScript("OnHide", function(self)
  for _, b in ipairs(Mn.botones) do Mn.Escribir(b, "bagID", nil) end
  Mn.Escribir(self, "cerrada", true)
end)

ToggleAllBags = function() if CF:IsShown() then CF:Hide() else CF:Show() end end
OpenAllBags = function() CF:Show() end
CloseAllBags = function() CF:Hide() end
ToggleBackpack, OpenBackpack, CloseBackpack = ToggleAllBags, OpenAllBags, CloseAllBags

for _, n in ipairs(DEL_CLIC) do originales[n] = rawget(_G, n) or false end

---------------------------------------------------------------------------
-- El clic derecho del jugador (ContainerFrameItemButton_OnClick, sin comerciante)
---------------------------------------------------------------------------
local function prohibir(lectura)
  local addon = lectura.mancha:match("^(%S+)") or "Alfa"
  Mn.prohibidos[#Mn.prohibidos + 1] = { addon = addon, por = lectura.mancha }
  NOTE("ADDON_ACTION_FORBIDDEN", addon .. " se ha bloqueado de una acción disponible solo para la interfaz de Blizzard: UseContainerItem() (" .. lectura.mancha .. ")")
  FIRE_EVENT("ADDON_ACTION_FORBIDDEN", addon, "UseContainerItem()")
  return "prohibido"
end

local CAMPOS_DEL_CLIC = { "bagID", "OnClick", "GetBagID", "containerFrame", "GetSlotAndBagID" }
function Mn.ClicDerecho(b)
  local lectura = {}
  local a = quien()
  if a then lectura.mancha = a .. " (el clic lo hizo Alfa)" end
  -- Una función del camino que Alfa cambió.
  for n, f in pairs(originales) do
    if not lectura.mancha and (rawget(_G, n) or false) ~= f then lectura.mancha = "Alfa (reemplazó " .. n .. ")" end
  end
  -- Lo que el clic lee del botón: escrito por Alfa (en un botón de las bolsas de Alfa
  -- nadie más escribe; en uno del juego, lo de sin mancha es del juego).
  for _, k in ipairs(CAMPOS_DEL_CLIC) do
    if rawget(b, k) ~= nil and not lectura.mancha then
      local m = Mn.Mancha(b, k)
      if m == nil then
        lectura.mancha = "Alfa (escribió " .. k .. " en el botón)"
      end
    end
  end
  local bolsa
  local gb = rawget(b, "GetBagID")
  if type(gb) == "function" then bolsa = gb(b, lectura) else
    local p = b:GetParent()
    bolsa = p and p.GetID and p:GetID() or 0
  end
  local casilla = b:GetID()
  local tipo = BF.GetActiveBankType and BF:GetActiveBankType(lectura)
  if lectura.mancha then return prohibir(lectura) end
  Mn.usados[#Mn.usados + 1] = { bolsa = bolsa, casilla = casilla, tipo = tipo }
  if C_Container and C_Container.UseContainerItem then pcall(C_Container.UseContainerItem, bolsa, casilla) end
  return "usado"
end

---------------------------------------------------------------------------
-- Las ventanas del juego (UIParentPanelManager): ShowUIPanel / HideUIPanel
-- anotan en el administrador qué ventana ocupa el centro; lo que escriben lleva
-- la mancha de quien las llamó. Una ventana protegida que el juego abre después
-- (el libro de hechizos en plena pelea: MANCHA.PanelSeguro) lee ese estado: si
-- estaba manchado, el juego la prohíbe. El menú Esc (GameMenuFrame: InitButtons,
-- su botón «Volver al juego» en closeButton) y los Ajustes del juego
-- (SettingsPanel y su CloseButton) se cierran con su propio botón.
---------------------------------------------------------------------------
Mn.Paneles = {}
ShowUIPanel = function(f)
  if type(f) ~= "table" then return end
  Mn.Escribir(Mn.Paneles, "centro", f)
  f:Show()
end
HideUIPanel = function(f)
  if type(f) ~= "table" then return end
  Mn.Escribir(Mn.Paneles, "centro", nil)
  f:Hide()
end
function Mn.PanelSeguro()
  local lectura = {}
  Mn.Leer(Mn.Paneles, "centro", lectura)
  if lectura.mancha then
    local addon = lectura.mancha:match("^(%S+)") or "Alfa"
    Mn.prohibidos[#Mn.prohibidos + 1] = { addon = addon, por = lectura.mancha }
    NOTE("ADDON_ACTION_FORBIDDEN", addon .. " se ha bloqueado de una acción disponible solo para la interfaz de Blizzard: ShowUIPanel() (" .. lectura.mancha .. ")")
    return "prohibido"
  end
  return "abierto"
end

GAMEMENU_OPTIONS, BLIZZARD_STORE, RETURN_TO_GAME = "Opciones", "Tienda", "Volver al juego"
local GM = CreateFrame("Frame", "GameMenuFrame", UIParent)
GM:SetSize(200, 300)
GM:SetPoint("CENTER")
GM:Hide()
Mn.GameMenu = GM
local activos = {}
rawset(GM, "buttonPool", { EnumerateActive = function() return pairs(activos) end })
rawset(GM, "buttonTemplate", "UIPanelButtonTemplate")
local function botonMenu(texto, idx, fn)
  local b = CreateFrame("Button", nil, GM)
  b:SetSize(144, 21)
  rawset(b, "layoutIndex", idx)
  b.GetText = function() return texto end
  b:SetScript("OnClick", fn)
  return b
end
local opciones = botonMenu(GAMEMENU_OPTIONS, 1, function() HideUIPanel(GM) end)
local cerrar = botonMenu(RETURN_TO_GAME, 9, function() HideUIPanel(GM) end)
rawset(GM, "InitButtons", function(self)
  activos = { [opciones] = true, [cerrar] = true }
  rawset(self, "closeButton", cerrar)
end)
GM:SetScript("OnShow", function(self) self:InitButtons() end)

local SP = CreateFrame("Frame", "SettingsPanel", UIParent)
SP:SetSize(600, 500)
SP:SetPoint("CENTER")
SP:Hide()
local spCerrar = CreateFrame("Button", nil, SP)
spCerrar:SetSize(96, 22)
spCerrar:SetPoint("BOTTOMRIGHT", SP, "BOTTOMRIGHT", -16, 16)
spCerrar:SetScript("OnClick", function() HideUIPanel(SP) end)
rawset(SP, "CloseButton", spCerrar)
Mn.Ajustes = SP

-- El clic del jugador en un botón seguro (SecureActionButtonTemplate): el juego
-- hace su acción (type = "click": el clic del botón del juego, sin la mancha de
-- Alfa) y luego su PostClick. Antes, su PreClick.
function Mn.ClicSeguro(s, raton)
  raton = raton or "LeftButton"
  local pre = s:GetScript("PreClick")
  if pre then pre(s, raton, false) end
  local tipo = s:GetAttribute("type")
  if tipo == "click" then
    local c = s:GetAttribute("clickbutton")
    local fn = c and c:GetScript("OnClick")
    if fn then fn(c, raton, false) end
  end
  local post = s:GetScript("PostClick")
  if post then post(s, raton, false) end
end
