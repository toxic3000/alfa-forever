-- Prueba de la 1.9.1 (35): lo que se abre lleva una marca en el objeto, sin aviso.
--
-- Hasta la 1.9.0, una almeja o una receta que llegaba sacaba un aviso con su botón (en la 1.7.8 ya hubo que frenarlo).
--   A1  diez almejas en diez peleas y una receta: 0 avisos (antes 2)
--   A2  en tus bolsas, la marca está en lo que se abre y en la receta que ya puedes aprender, y en nada más
--   A3  en pelea no se lee nada: la marca sale al terminar
--   A4  la abres: la marca se va. Con candado no se marca. Apagado el ajuste, ninguna marca
--   A5  con las bolsas del juego también se marca
PRUEBA_AREA("1.9.1 por abrir, una marca")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
if N.Entrando then N.Entrando = function() return false end end
local Bo = NS_OF("Alfa_Bolsas")
local Ab = Bo.Abrir

local bolsas = { [0] = {}, [1] = {}, [2] = {}, [3] = {}, [4] = {} }
local function olvidar() if N.BolsasOlvidar then N.BolsasOlvidar() end end
C_Container.GetContainerNumSlots = function(b) return b == 0 and 16 or 0 end
C_Container.GetContainerNumFreeSlots = function(b) return b == 0 and 8 or 0, 0 end
C_Container.GetContainerItemInfo = function(b, s) return bolsas[b] and bolsas[b][s] end
C_Container.GetContainerItemID = function(b, s) local i = bolsas[b] and bolsas[b][s] return i and i.itemID end
C_Container.GetContainerItemLink = function(b, s) local i = bolsas[b] and bolsas[b][s] return i and i.hyperlink end
local function objeto(id, n, extra)
  local t = { itemID = id, stackCount = n or 1, quality = 1, iconFileID = 134400, hyperlink = "|cffffffff|Hitem:" .. id .. "::::::::|h[Objeto " .. id .. "]|h|r" }
  for k, v in pairs(extra or {}) do t[k] = v end
  return t
end
local instOrig = C_Item.GetItemInfoInstant
C_Item.GetItemInfoInstant = function(id) if id == 2555 then return id, "", "", "", 0, 9, 3 end return instOrig(id) end
ITEM_SPELL_KNOWN = "Ya lo conoces"
C_TooltipInfo = C_TooltipInfo or {}
local tipOrig = C_TooltipInfo.GetBagItem
C_TooltipInfo.GetBagItem = function(b, s)
  local i = bolsas[b] and bolsas[b][s]
  if i and i.itemID == 2555 then return { lines = { { leftText = "Receta: Poción", leftColor = { r = 1, g = 1, b = 1 } } } } end
  return tipOrig and tipOrig(b, s) or nil
end

local pelea = false
local icl = InCombatLockdown
InCombatLockdown = function() return pelea or (icl and icl()) or false end
local avisos = {}
local avisoReal = K.Aviso
K.Aviso = function(o)
  local r = avisoReal(o)
  if r and type(o) == "table" and type(o.id) == "string" and o.id:find("^bolsas%.porAbrir") then avisos[#avisos + 1] = o.titulo end
  return r
end
local function cambio() olvidar() FIRE_EVENT("BAG_UPDATE", 0) FIRE_EVENT("BAG_UPDATE_DELAYED") end
local function bombear(w)
  for _ = 1, 80 do
    local fn = w:GetScript("OnUpdate")
    if not fn then break end
    fn(w, 0.02)
  end
end
-- casilla -> true, de lo marcado en la ventana de Alfa
local function marcadas()
  local w = Bo.Ventana.Ventana("bolsas")
  TIEMPO(1)
  bombear(w)
  local out, n = {}, 0
  for b, ent in pairs(w.puestos or {}) do
    local p = Bo.Botones.Partes[b]
    if p and p.abrir and p.abrir:IsShown() then out[ent.casilla] = true n = n + 1 end
  end
  return out, n
end

bolsas[0][1] = objeto(2589, 5)
cambio()
TIEMPO(8)

PASO("A1: diez almejas en diez peleas y una receta: ningún aviso", function()
  for k = 1, 10 do
    pelea = true FIRE_EVENT("PLAYER_REGEN_DISABLED")
    TIEMPO(5)
    pelea = false FIRE_EVENT("PLAYER_REGEN_ENABLED")
    bolsas[0][2] = objeto(5523, k, { hasLoot = true })
    if k == 5 then bolsas[0][3] = objeto(2555) end
    cambio()
    TIEMPO(12)
  end
  print("MEDIDA AVISOS por abrir y por aprender: " .. #avisos)
  REVISA(#avisos == 0, #avisos .. " avisos: " .. table.concat(avisos, " | "))
end)

PASO("A2: la marca, en la almeja y en la receta, y en nada más", function()
  REVISA(Ab.Marca ~= nil, "no hay marca de lo que se abre")
  Bo.Ventana.MostrarBolsas(true)
  local m, n = marcadas()
  REVISA(m[2] and m[3], "la almeja o la receta no llevan su marca")
  REVISA(n == 2, "hay " .. n .. " marcas (eran 2)")
  print("MEDIDA MARCAS " .. n)
end)

PASO("A3: en pelea no se lee nada; al terminar sale", function()
  if not Ab.Marca then return end
  pelea = true FIRE_EVENT("PLAYER_REGEN_DISABLED")
  bolsas[0][4] = objeto(5524, 1, { hasLoot = true })
  cambio()
  TIEMPO(4)
  REVISA(Ab.Marca(0, 4) == nil, "leyó las bolsas en plena pelea")
  pelea = false FIRE_EVENT("PLAYER_REGEN_ENABLED")
  TIEMPO(3)
  REVISA(Ab.Marca(0, 4) == "abrir", "al terminar la pelea no marcó lo nuevo")
  local m = marcadas()
  REVISA(m[4], "la ventana no pintó la marca nueva")
end)

PASO("A4: abierta, sin marca; con candado y con el ajuste apagado, tampoco", function()
  if not Ab.Marca then return end
  bolsas[0][2] = nil
  cambio()
  local m = marcadas()
  REVISA(not m[2] and m[3], "la marca de la almeja abierta se quedó (o se fue la de la receta)")
  Bo.Candado.Poner(5524, bolsas[0][4].hyperlink, true)
  cambio()
  m = marcadas()
  REVISA(not m[4], "marcó algo con candado")
  Bo.Set("porAbrir", false)
  local _, n = marcadas()
  REVISA(n == 0, "con el ajuste apagado quedan " .. n .. " marcas")
  Bo.Set("porAbrir", true)
  _, n = marcadas()
  REVISA(n == 1, "al prenderlo otra vez hay " .. n .. " marcas (era 1)")
end)

PASO("A5: con las bolsas del juego, la misma marca", function()
  if not Ab.Juego then REVISA(false, "no marca en las bolsas del juego") return end
  local R = Bo.Reemplazo
  local act, bot, de = R.Activo, Bo.Candado.BotonesJuego, Bo.Candado.BolsaDe
  local lista = {}
  for s = 1, 6 do
    local b = CreateFrame("Button", nil, UIParent)
    b:SetSize(37, 37)
    b:SetID(s)
    lista[s] = b
  end
  R.Activo = function() return false end
  Bo.Candado.BotonesJuego = function() return lista end
  Bo.Candado.BolsaDe = function() return 0 end
  local n = Ab.Juego()
  R.Activo, Bo.Candado.BotonesJuego, Bo.Candado.BolsaDe = act, bot, de
  REVISA(n == 1, "en las bolsas del juego hay " .. tostring(n) .. " marcas (era 1: la receta)")
end)

PASO("el ratón sigue siendo del jugador", function() Bo.Ventana.MostrarBolsas(false) TIEMPO(3) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
