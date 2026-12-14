-- banco: BANCO_FIEL=1
-- banco: BANCO_MOMENTOS=1
-- Prueba de la 1.7.0 (E7): qué vender, en el momento.
--
-- Antes, hablando con un comerciante, saber qué venderle y qué guardar para la subasta pedía
-- abrir Alfa e ir a «Vender y subastar». Aquí, una tarjeta al abrir:
--   1. Con el comerciante: qué va a él, qué a la subasta y qué guardar, con «Vender lo del comerciante».
--   2. Una sola tarjeta por visita (el KPI) y nada en combate.
--   3. El botón vende solo lo suyo, con tu clic y por la venta única: ni lo gris, ni lo de la subasta,
--      ni lo que tiene candado.
--   4. En la subasta, la tarjeta no ofrece vender al comerciante.
--   5. Apagado el ajuste, no sale; sin nada que decir, tampoco.
--   6. Una sola voz: si ofrece vender, el aviso de bolsas llenas no lo repite.
PRUEBA_AREA("1.7.0 vender en el momento")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
if N.Entrando then N.Entrando = function() return false end end
local CoM = NS_OF("Alfa_Comercio")
local Av = CoM.AlVender
if not REVISA(Av and type(Av.Mostrar) == "function", "no hay tarjeta de qué vender al abrir el comerciante (AlVender)") then return PRUEBA_FIN() end

local OBJ = {
  [4306] = { "Paño de seda", 150, 7, 20, 1 },
  [5637] = { "Colmillo grande", 75, 7, 5, 1 },
  [1205] = { "Jugo de melón", 20, 0, 20, 1 },
  [7073] = { "Colmillo roto", 6, 15, 5, 0 }, -- gris
}
local function info(x)
  local id = type(x) == "number" and x or tonumber(tostring(x):match("item:(%d+)") or tostring(x):match("^(%d+)$"))
  local o = id and (OBJ[id] or { "Objeto " .. id, 60, 7, 20, 1 })
  if not o then return nil end
  return o[1], "|cffffffff|Hitem:" .. id .. "::::::::|h[" .. o[1] .. "]|h|r", o[5], 30, 1, "Varios", "Varios", o[4], "", 134400, o[2], o[3], 0, 0
end
C_Item.GetItemInfo, GetItemInfo = info, info
N.Cliente.NombreObjeto = function(id) return (info(id)) end
local bolsa = {}
local function poner(s, id, n) bolsa[s] = { itemID = id, stackCount = n, quality = OBJ[id][5], hyperlink = select(2, info(id)), isBound = false, hasNoValue = false } end
for k, v in pairs({
  GetContainerNumSlots = function(b) return b == 0 and 16 or 0 end,
  GetContainerNumFreeSlots = function(b) if b ~= 0 then return 0, 0 end local n = 0 for s = 1, 16 do if not bolsa[s] then n = n + 1 end end return n, 0 end,
  GetContainerItemInfo = function(b, s) return b == 0 and bolsa[s] or nil end,
  GetContainerItemQuestInfo = function() return { isQuestItem = false } end,
  GetContainerItemLink = function(b, s) return b == 0 and bolsa[s] and bolsa[s].hyperlink or nil end,
  GetContainerItemID = function(b, s) return b == 0 and bolsa[s] and bolsa[s].itemID or nil end,
}) do C_Container[k] = v end
GetMerchantNumItems = function() return 0 end
CanMerchantRepair = function() return false end
local r = CoM.Reino()
r.p[4306], r.h[4306] = nil, nil
CoM.Anotar(4306, 900, 30, 1)

local dichos = {}
do
  local av = K.Aviso
  K.Aviso = function(o, ...) dichos[#dichos + 1] = o return av(o, ...) end
end
local function mias()
  local out = {}
  for _, d in ipairs(dichos) do if d.id == "comercio.alVender" then out[#out + 1] = d end end
  return out
end
local vendido
local venderAntes = AlfaComodidades.Vender
AlfaComodidades.Vender = function(lista, op) vendido = { lista = lista, op = op } return true end
local function llenar()
  bolsa = {}
  poner(1, 4306, 20) poner(2, 5637, 3) poner(3, 7073, 4)
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  RUN_TIMERS(2)
end
local function abrir(ev) dichos, vendido = {}, nil FIRE_EVENT(ev) RUN_TIMERS(4) end

PASO("con el comerciante: una tarjeta que reparte lo que llevas", function()
  llenar()
  abrir("MERCHANT_SHOW")
  local t = mias()
  if not REVISA(#t == 1, "al abrir el comerciante salen " .. #t .. " tarjetas de qué vender") then return end
  local d = t[1]
  print("PRUEBA: «" .. d.titulo .. "» " .. d.texto)
  REVISA(d.texto:find("Al comerciante: Colmillo grande", 1, true), "no dice qué va al comerciante")
  REVISA(d.texto:find("A la subasta: Paño de seda", 1, true), "no dice qué va a la subasta")
  REVISA(not d.texto:find("Colmillo roto", 1, true), "cuenta lo gris (eso es de la venta sola)")
  REVISA(d.accion and d.accion.texto:find("Vender lo del comerciante", 1, true), "no trae «Vender lo del comerciante»")
  -- el botón: la venta única, solo lo suyo
  d.accion.alClic()
  if REVISA(vendido, "el botón no vende") then
    REVISA(#vendido.lista == 1 and vendido.lista[1][3] == 5637, "vende otra cosa que lo del comerciante (" .. #vendido.lista .. ")")
  end
  REVISA(N.dichosSesion and N.dichosSesion.bolsasLlenas, "no avisa a las bolsas de que ya lo dijo")
  -- una sola por visita, pase lo que pase
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  Av.Mostrar("comerciante")
  RUN_TIMERS(6)
  REVISA(#mias() == 1 and Av.Visita().tarjetas == 1, "en la misma visita salió otra vez")
  FIRE_EVENT("MERCHANT_CLOSED")
  RUN_TIMERS(2)
end)

PASO("una visita nueva, una tarjeta nueva; cerrada, nada", function()
  -- (1.7.7, mejora 7: con lo mismo en la bolsa vuelve a salir pasados 20 minutos; prueba_177_comerciante.lua)
  NOW = NOW + 21 * 60
  abrir("MERCHANT_SHOW")
  REVISA(#mias() == 1, "en la visita siguiente salen " .. #mias())
  FIRE_EVENT("MERCHANT_CLOSED")
  dichos = {}
  FIRE_EVENT("MERCHANT_SHOW")
  FIRE_EVENT("MERCHANT_CLOSED")
  RUN_TIMERS(5)
  REVISA(#mias() == 0, "con la ventana ya cerrada salió la tarjeta")
  REVISA(Av.Vender() == false and vendido == nil, "con la ventana cerrada, vende")
end)

PASO("nada en combate", function()
  CON(_G, { InCombatLockdown = function() return true end }, function()
    abrir("MERCHANT_SHOW")
    REVISA(#mias() == 0, "salió en combate")
    REVISA(Av.Vender() == false, "vende en combate")
    FIRE_EVENT("MERCHANT_CLOSED")
  end)
  RUN_TIMERS(2)
end)

PASO("en la subasta, sin botón de vender al comerciante", function()
  abrir("AUCTION_HOUSE_SHOW")
  local t = mias()
  if REVISA(#t == 1, "al abrir la subasta salen " .. #t .. " tarjetas") then
    REVISA(t[1].accion == nil, "en la subasta ofrece vender al comerciante")
    REVISA(t[1].texto:find("A la subasta: Paño de seda", 1, true), "en la subasta no dice qué publicar")
  end
  FIRE_EVENT("AUCTION_HOUSE_CLOSED")
  RUN_TIMERS(2)
end)

PASO("apagada o sin nada que decir, no sale", function()
  N.PonerAjuste("comercio.alVender", false)
  abrir("MERCHANT_SHOW")
  REVISA(#mias() == 0, "con el ajuste apagado salió")
  FIRE_EVENT("MERCHANT_CLOSED")
  N.PonerAjuste("comercio.alVender", true)
  bolsa = {}
  poner(3, 7073, 4)
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  RUN_TIMERS(2)
  abrir("MERCHANT_SHOW")
  REVISA(#mias() == 0, "solo con lo gris salió la tarjeta")
  FIRE_EVENT("MERCHANT_CLOSED")
end)

AlfaComodidades.Vender = venderAntes
PRUEBA_FIN()
