-- Prueba de la 1.8.7 (bolsas, mejora 4): la flecha verde de «esto te sirve» también en lo que vende el comerciante.
--   1. al abrir al comerciante, la pieza que es mejor que lo que llevas trae su flecha; lo demás no;
--   2. al pasar de página, las flechas siguen a lo que hay en cada botón (nada se queda en el botón equivocado);
--   3. en «Recompra» (otra pestaña) no hay flechas, y con gear.bagArrows apagado, ninguna.
-- Falla con la 1.8.6 (no había flechas en el comerciante).
PRUEBA_AREA("1.8.7 flechas comerciante")
dofile("tools/banco/equipo177.lua")
dofile("tools/banco/bolsas187.lua")
-- El comerciante de mentira: 4 cosas en la página 1 (una pieza de pecho que te sirve, una que no) y 2 en la 2.
local VENDE = { 4000, 4001, 4002, 4003, 4004, 4005 }
Q177.Objeto(4000, "INVTYPE_CHEST", 4, 2, 20, { ITEM_MOD_STRENGTH_SHORT = 9, ITEM_MOD_STAMINA_SHORT = 9 })
Q177.Objeto(4001, "", 7, 5, 1, {})
Q177.Objeto(4002, "INVTYPE_CHEST", 4, 2, 60, { ITEM_MOD_STRENGTH_SHORT = 9 }) -- de nivel 60: aún no
Q177.Objeto(4003, "", 7, 5, 1, {})
Q177.Objeto(4004, "INVTYPE_LEGS", 4, 2, 20, { ITEM_MOD_STRENGTH_SHORT = 7, ITEM_MOD_STAMINA_SHORT = 7 })
Q177.Objeto(4005, "", 7, 5, 1, {})
MERCHANT_ITEMS_PER_PAGE = 4
local MF = CreateFrame("Frame", "MerchantFrame", UIParent)
MF:SetSize(300, 400)
MF.page, MF.selectedTab = 1, 1
for i = 1, 4 do
  local b = CreateFrame("Button", "MerchantItem" .. i .. "ItemButton", MF)
  b:SetSize(37, 37)
  b:SetPoint("TOPLEFT", MF, "TOPLEFT", 10, -40 * i)
end
GetMerchantItemLink = function(i) local id = VENDE[i] return id and Q177.Enlace(id) or nil end
function MerchantFrame_UpdateMerchantInfo() end -- (el juego la llama al abrir y al cambiar de página)
MF:Hide()
PRUEBA_ENTRAR()
local N = AlfaNucleo
local C = AlfaComodidades

local function flechas()
  local out = {}
  for i = 1, 4 do
    local b = _G["MerchantItem" .. i .. "ItemButton"]
    local vistas = {}
    for _, r in ipairs({ b:GetRegions() }) do
      if r.GetObjectType and r:GetObjectType() == "Texture" and r.IsShown and r:IsShown() and tostring(r:GetTexture() or ""):find("com%-subir") then
        vistas[#vistas + 1] = r
      end
    end
    out[i] = #vistas
  end
  return out
end
local function juego(pag, tab)
  MF.page, MF.selectedTab = pag, tab or 1
  MF:Show()
  MerchantFrame_UpdateMerchantInfo()
  TIEMPO(1)
end

PASO("1. la pieza que te sirve trae su flecha", function()
  TIEMPO(40)
  FIRE_EVENT("MERCHANT_SHOW")
  juego(1)
  local f = flechas()
  print("COMERCIANTE página 1: " .. table.concat(f, ","))
  REVISA(f[1] == 1, "la pieza que te sirve no trae flecha")
  REVISA(f[2] == 0 and f[4] == 0, "un material trae flecha")
  REVISA(f[3] == 0, "una pieza de nivel 60 trae flecha ahora")
end)

PASO("2. al pasar de página, cada flecha sigue a su botón", function()
  juego(2)
  local f = flechas()
  print("COMERCIANTE página 2: " .. table.concat(f, ","))
  REVISA(f[1] == 1, "las piernas de la página 2 no traen flecha")
  REVISA(f[2] == 0, "el botón 2 de la página 2 quedó con flecha")
  juego(1)
  REVISA(flechas()[1] == 1 and flechas()[2] == 0, "al volver a la página 1 las flechas quedaron mal")
end)

PASO("3. en «Recompra» y con el ajuste apagado, ninguna", function()
  juego(1, 2)
  local f = flechas()
  REVISA(f[1] + f[2] + f[3] + f[4] == 0, "en «Recompra» hay flechas: " .. table.concat(f, ","))
  N.Set("gear", "bagArrows", false)
  juego(1, 1)
  f = flechas()
  REVISA(f[1] + f[2] + f[3] + f[4] == 0, "con las flechas apagadas siguen saliendo: " .. table.concat(f, ","))
  N.Set("gear", "bagArrows", nil)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
