-- Banco (1.8.4): bolsas y banco llenos, como los de una sesión larga (la mochila de 16 y cuatro bolsas de 18, 3 casillas libres; el banco con 28 y dos bolsas).
-- Se llama ANTES de entrar:  BOLSAS184.Poner(libresMochila)
BOLSAS184 = rawget(_G, "BOLSAS184") or {}
local B184 = BOLSAS184
local function datos(id) local q = (id % 5 == 0) and 0 or 1 return { "Objeto " .. id, q, 20, 3 + id % 40 } end
local function enlace(id) return "|cffffffff|Hitem:" .. id .. "::::::::|h[Objeto " .. id .. "]|h|r" end
local function idDe(x) return tonumber(x) or tonumber(tostring(x):match("item:(%d+)")) end
local TAM = { [0] = 16, [1] = 18, [2] = 18, [3] = 18, [4] = 18, [-1] = 28, [5] = 18, [6] = 18 }
local B = {}
B184.Bolsas = B
local k = 0
function B184.Poner(libresMochila)
  C_Item.GetItemInfo = function(x)
    local id = idDe(x) if not id then return nil end
    local o = datos(id)
    return o[1], enlace(id), o[2], 10, 1, "Tipo", "Subtipo", o[3], "", 134400, o[4], 7, 0
  end
  GetItemInfo = C_Item.GetItemInfo
  for b in pairs(TAM) do B[b] = {} end
  k = 0
  for b, n in pairs(TAM) do
    B[b] = {}
    for s = 1, n do
      if not (b == 0 and s > n - (libresMochila or 0)) then
        k = k + 1
        B[b][s] = { itemID = 3000 + k, stackCount = 1, quality = datos(3000 + k)[2], hyperlink = enlace(3000 + k) }
      end
    end
  end
  C_Container.GetContainerNumSlots = function(b) return TAM[b] or 0 end
  C_Container.GetContainerItemInfo = function(b, s) local t = B[b] return t and t[s] or nil end
  C_Container.GetContainerItemLink = function(b, s) local t = B[b] local i = t and t[s] return i and i.hyperlink end
  C_Container.GetContainerItemID = function(b, s) local t = B[b] local i = t and t[s] return i and i.itemID end
  C_Container.GetContainerNumFreeSlots = function(b)
    local t = B[b] if not t then return 0, 0 end
    local n = 0 for s = 1, TAM[b] or 0 do if not t[s] then n = n + 1 end end return n, 0
  end
  C_Container.CalculateTotalNumberOfFreeBagSlots = function() local n = 0 for b = 0, 4 do n = n + C_Container.GetContainerNumFreeSlots(b) end return n end
  CalculateTotalNumberOfFreeBagSlots = C_Container.CalculateTotalNumberOfFreeBagSlots
end
