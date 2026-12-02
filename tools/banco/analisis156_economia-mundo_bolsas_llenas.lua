-- Análisis 1.5.6 (economía y mundo): qué ve el jugador mientras sus bolsas se llenan
-- (de 6 casillas libres a 0). Solo mide: avisos, líneas de chat y el botón de hacer lugar.
--   ALFA_DIST=dist156-economia-mundo BANCO_FIEL=1 python -I tools/escena.py analisis156_economia-mundo_bolsas_llenas.lua
PRUEBA_AREA("análisis 1.5.6 bolsas que se llenan")
local OBJ = {}
local function datos(id)
  local q = (id % 5 == 0) and 0 or 1
  return { "Objeto " .. id, q, 20, 3 + id % 40 }
end
local function enlace(id) return "|cffffffff|Hitem:" .. id .. "::::::::|h[Objeto " .. id .. "]|h|r" end
local function idDe(x) return tonumber(x) or tonumber(tostring(x):match("item:(%d+)")) end
C_Item.GetItemInfo = function(x)
  local id = idDe(x) if not id then return nil end
  local o = datos(id)
  return o[1], enlace(id), o[2], 10, 1, "Tipo", "Subtipo", o[3], "", 134400, o[4], 7, 0
end
GetItemInfo = C_Item.GetItemInfo
local TAM = { [0] = 16, [1] = 16 }
local B = { [0] = {}, [1] = {} }
local function poner(libres)
  local n = 32 - libres
  local i = 0
  for b = 0, 1 do
    B[b] = {}
    for s = 1, 16 do
      i = i + 1
      if i <= n then B[b][s] = { itemID = 3000 + i, stackCount = 1, quality = datos(3000 + i)[2], hyperlink = enlace(3000 + i) } end
    end
  end
end
poner(8)
C_Container.GetContainerNumSlots = function(b) return TAM[b] or 0 end
C_Container.GetContainerItemInfo = function(b, s) local t = B[b] return t and t[s] or nil end
C_Container.GetContainerItemLink = function(b, s) local t = B[b] local i = t and t[s] return i and i.hyperlink end
C_Container.GetContainerItemID = function(b, s) local t = B[b] local i = t and t[s] return i and i.itemID end
C_Container.GetContainerNumFreeSlots = function(b)
  local t = B[b] if not t then return 0, 0 end
  local n = 0 for s = 1, TAM[b] or 0 do if not t[s] then n = n + 1 end end return n, 0
end
C_Container.CalculateTotalNumberOfFreeBagSlots = function() local n = 0 for b = 0, 1 do n = n + C_Container.GetContainerNumFreeSlots(b) end return n end
CalculateTotalNumberOfFreeBagSlots = C_Container.CalculateTotalNumberOfFreeBagSlots

PRUEBA_ENTRAR()
local N, K = AlfaNucleo, AlfaNucleo.Kit
local avisos, lineas = {}, {}
local avisoReal = K.Aviso
K.Aviso = function(o) avisos[#avisos + 1] = (o and (o.titulo or o.id)) or "?" return avisoReal(o) end
local impReal = N.Imprimir
N.Imprimir = function(...) lineas[#lineas + 1] = tostring((...)) return impReal(...) end
local Bo = NS_OF("Alfa_Bolsas")
for _, libres in ipairs({ 6, 4, 3, 2, 1, 0 }) do
  PASO("bolsas con " .. libres .. " libres", function()
    avisos, lineas = {}, {}
    poner(libres)
    FIRE_EVENT("BAG_UPDATE", 0) FIRE_EVENT("BAG_UPDATE", 1) FIRE_EVENT("BAG_UPDATE_DELAYED")
    TIEMPO(3)
    local boton = rawget(_G, "AlfaBagButton")
    local franja = Bo.Sugerencias and Bo.Sugerencias.Estado and Bo.Sugerencias.Estado()
    print(("%d libres: %d avisos [%s] · %d líneas · botón hacer lugar %s · franja «llenas» %s"):format(libres, #avisos,
      table.concat(avisos, " | "), #lineas, boton and boton:IsShown() and "A LA VISTA" or "no", franja and franja.lleno and "sí" or "no"))
  end)
end
PASO("el ratón sigue siendo del jugador", function() TIEMPO(2) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
