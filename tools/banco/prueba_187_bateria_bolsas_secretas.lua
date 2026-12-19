-- banco: BANCO_FIEL=1
-- Batería de la 1.8.7 (bolsas): las bolsas llenas DENTRO de una mazmorra de Forever, donde el juego da en secreto los
-- enlaces (y los textos) de lo que llevas y de lo que vende el comerciante. Lo que nunca debe pasar:
--   1. abrir las bolsas, mirar lo primero que soltar y el aviso: sin errores (Lua no compara un secreto con «»);
--   2. cambios en las bolsas y un comerciante a media mazmorra: sin errores y sin cuadros largos;
--   3. salir de la mazmorra: todo vuelve a ver los enlaces.
PRUEBA_AREA("1.8.7 bateria bolsas secretas")
dofile("tools/banco/equipo177.lua")
dofile("tools/banco/bolsas187.lua")
B187.Llenar({ libres = 1 })
MERCHANT_ITEMS_PER_PAGE = 4
local MF = CreateFrame("Frame", "MerchantFrame", UIParent)
MF.page, MF.selectedTab = 1, 1
for i = 1, 4 do
  local b = CreateFrame("Button", "MerchantItem" .. i .. "ItemButton", MF)
  b:SetSize(37, 37)
end
GetMerchantItemLink = function(i) return SECRETO and SECRETO(Q177.Enlace(3000 + i)) or nil end
function MerchantFrame_UpdateMerchantInfo() end
MF:Hide()
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Bo = NS_OF("Alfa_Bolsas")
local S, V = Bo.Sugerencias, Bo.Ventana
local reloj = PERFIL_RELOJ or os.clock
local peor = 0
local function cuadros(seg)
  for _ = 1, math.floor(seg * 60) do
    local a = reloj()
    CUADRO_JUEGO(1 / 60)
    peor = math.max(peor, (reloj() - a) * 1000)
  end
end
local m

PASO("1. dentro de la mazmorra, con los enlaces en secreto", function()
  cuadros(10)
  m = MAZMORRA_SECRETA({})
  -- (los enlaces de tus bolsas llegan en secreto, como el nombre de lo que vende el comerciante)
  for b = 0, 4 do
    for _, c in pairs(BANCO_BOLSAS[b]) do c.hyperlink = SECRETO(c.hyperlink) end
  end
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  cuadros(4)
  V.MostrarBolsas(true)
  cuadros(4)
  local g = AlfaBolsas.LoPrimero(true)
  local texto = AlfaBolsas.TextoAviso()
  REVISA(type(texto) == "string" and texto ~= "", "el aviso no dice nada con los enlaces en secreto")
  REVISA(g ~= nil, "con los enlaces en secreto no hay nada que soltar")
  local c = V.Ventana("bolsas").Consejo
  REVISA(c:IsShown(), "no sale la franja con los enlaces en secreto")
end)

PASO("2. cambios y un comerciante a media mazmorra", function()
  for i = 1, 10 do
    FIRE_EVENT("BAG_UPDATE", i % 5)
    FIRE_EVENT("BAG_UPDATE_DELAYED")
    cuadros(0.2)
  end
  FIRE_EVENT("MERCHANT_SHOW")
  MF:Show()
  MerchantFrame_UpdateMerchantInfo()
  cuadros(3)
  FIRE_EVENT("MERCHANT_CLOSED")
  MF:Hide()
  cuadros(3)
  print(string.format("BOLSAS secretas: el cuadro más largo %.0f ms (tope 150)", peor))
  REVISA(peor <= 150, string.format("un cuadro pasó de 150 ms: %.0f", peor))
end)

PASO("3. al salir de la mazmorra todo vuelve a verse", function()
  m.Salir()
  for b = 0, 4 do
    for _, c in pairs(BANCO_BOLSAS[b]) do c.hyperlink = Q177.Enlace(c.itemID) end
  end
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  cuadros(4)
  local g = AlfaBolsas.LoPrimero(true)
  REVISA(g ~= nil and type(g.nombre) == "string", "afuera, lo primero que soltar no trae nombre")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
