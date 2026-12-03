-- Análisis 1.5.7 (contenido y pendientes): ECO-B11, «dos interruptores para Ponte esto».
-- Apagas en Comodidades «Ofrecerme piezas mejores» (qol.wearOffer, «nada se pone sin
-- tu clic»). ¿Deja de salir «Ponte esto»? Y una pieza a la que dijiste «Esta no»,
-- ¿vuelve a ofrecerse? Solo mide: no falla.
--   ALFA_DIST=dist157-contenido python -I tools/escena.py analisis157_contenido_ponte.lua
PRUEBA_AREA("análisis 1.5.7 Ponte esto con dos interruptores")
local B = { [0] = {} }
local function enlace(id) return "|cff1eff00|Hitem:" .. id .. "::::::::|h[Pieza " .. id .. "]|h|r" end
C_Container.GetContainerNumSlots = function(b) return b == 0 and 16 or 0 end
C_Container.GetContainerItemInfo = function(b, s) local t = B[b] return t and t[s] or nil end
C_Container.GetContainerItemLink = function(b, s) local t = B[b] local i = t and t[s] return i and i.hyperlink end
C_Container.GetContainerItemID = function(b, s) local t = B[b] local i = t and t[s] return i and i.itemID end
C_Container.GetContainerNumFreeSlots = function(b) return b == 0 and 10 or 0, 0 end
C_Item.GetItemInfoInstant = function(x)
  local id = tonumber(x) or tonumber(tostring(x):match("item:(%d+)"))
  return id, "Armadura", "Cuero", "INVTYPE_CHEST", 134400, 4, 2
end
PRUEBA_ENTRAR()
local N, K = AlfaNucleo, AlfaNucleo.Kit
local avisos = {}
local avisoReal = K.Aviso
K.Aviso = function(o) if o and o.titulo then avisos[#avisos + 1] = o.titulo end return avisoReal(o) end
-- Un equipo de Alfa que dice «es mejor» de toda pieza (lo que importa aquí es quién la ofrece).
N.Equipo = N.Equipo or {}
N.Equipo.Activo = function() return true end
N.Equipo.EsMejora = function() return true, nil, 12 end
N.Equipo.Comparar = function() return { ranura = 5 } end
N.Equipo.Flecha = function() return true end
local function llega(id, s)
  B[0][s] = { itemID = id, stackCount = 1, quality = 2, hyperlink = enlace(id) }
  FIRE_EVENT("BAG_UPDATE", 0) FIRE_EVENT("BAG_UPDATE_DELAYED")
  TIEMPO(3)
end
local function ponte()
  local n = 0 for _, t in ipairs(avisos) do if t == "Ponte esto" then n = n + 1 end end
  return n
end

PASO("con los dos prendidos (de fábrica)", function()
  TIEMPO(3)
  avisos = {}
  llega(7001, 1)
  print(("qol.wearOffer=%s bolsas.ponteEsto=%s · «Ponte esto» salió %d vez/veces"):format(
    tostring(N.Ajuste("qol.wearOffer")), tostring(N.Ajuste("bolsas.ponteEsto")), ponte()))
end)

PASO("apagas «Ofrecerme piezas mejores» (Comodidades)", function()
  N.PonerAjuste("qol.wearOffer", false)
  TIEMPO(1)
  avisos = {}
  llega(7002, 2)
  print(("qol.wearOffer=%s bolsas.ponteEsto=%s · «Ponte esto» salió %d vez/veces (lo esperado al apagarlo: 0)"):format(
    tostring(N.Ajuste("qol.wearOffer")), tostring(N.Ajuste("bolsas.ponteEsto")), ponte()))
end)

PASO("una pieza a la que dijiste «Esta no», con el de Comodidades apagado", function()
  local q = AlfaCharDB and AlfaCharDB.qol
  if type(q) == "table" then q.wearDeclined = q.wearDeclined or {} q.wearDeclined[7003] = true end
  avisos = {}
  llega(7003, 3)
  print(("pieza rechazada antes («Esta no») · «Ponte esto» salió %d vez/veces (lo esperado: 0)"):format(ponte()))
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(2) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
