-- banco: BANCO_FIEL=1
-- banco: BANCO_MOMENTOS=1
-- Prueba de la 1.7.7 (mejora 7): la tarjeta del comerciante, una vez por rato.
--
-- El 12/12 Toxic iba y venía al pueblo: «Lo que llevas vale…» salió 5 veces entre las 19:43 y las 20:28, la cerró con
-- la X tres veces en 7 minutos y Alfa le preguntó «¿Callo estos?». La primera vez es noticia; la quinta, eco.
--   1. Cinco visitas en 45 minutos con lo mismo en la bolsa: 3 tarjetas como mucho (antes, 5).
--   2. Vuelves con algo nuevo para vender (lo que cazaste): sale, aunque no hayan pasado los 20 minutos.
--   3. Pasados 20 minutos, sale otra vez; cambiar de comerciante a subasta también.
--   4. Callada, «Vender lo del comerciante» sigue a un clic en «Lo que me perdí» mientras la ventana está abierta,
--      y deja de servir al cerrarla.
--   5. Un precio de la subasta que cambia no cuenta como algo nuevo.
PRUEBA_AREA("1.7.7 comerciante")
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
  [2589] = { "Paño de lino", 13, 7, 20, 1 },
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
local function tarjetas()
  local n = 0
  for _, d in ipairs(dichos) do if d.id == "comercio.alVender" then n = n + 1 end end
  return n
end
local vendido
local venderAntes = AlfaComodidades.Vender
AlfaComodidades.Vender = function(lista, op) vendido = { lista = lista, op = op } return true end
local function llenar(conLino)
  bolsa = {}
  poner(1, 4306, 20) poner(2, 5637, 3) poner(3, 7073, 4)
  if conLino then poner(4, 2589, 12) end
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  RUN_TIMERS(2)
end
-- Una visita: abrir, esperar la tarjeta, cerrar.
local function visita(ev, cerrar)
  FIRE_EVENT(ev)
  RUN_TIMERS(4)
  if cerrar ~= false then
    FIRE_EVENT(ev == "MERCHANT_SHOW" and "MERCHANT_CLOSED" or "AUCTION_HOUSE_CLOSED")
    RUN_TIMERS(1)
  end
end
local function minutos(m) NOW = NOW + m * 60 end
local function perdida()
  for _, e in ipairs(N.Perdidos and N.Perdidos() or {}) do
    if type(e) == "table" and e.origen == "comercio.alVender" then return e end
  end
end

PASO("cinco visitas en 45 minutos con lo mismo: tres tarjetas como mucho", function()
  if Av.Olvidar then Av.Olvidar() end
  llenar()
  dichos = {}
  for i = 1, 5 do
    visita("MERCHANT_SHOW")
    if i < 5 then minutos(9) end
  end
  print(string.format("  KPI 7: %d tarjetas en 5 visitas en 36 minutos (antes, 5)", tarjetas()))
  REVISA(tarjetas() >= 1, "la primera visita no dio la tarjeta")
  REVISA(tarjetas() <= 3, "salieron " .. tarjetas() .. " tarjetas en 45 minutos con lo mismo en la bolsa")
end)

PASO("vuelves con algo nuevo: sale aunque no pasaran los 20 minutos", function()
  if Av.Olvidar then Av.Olvidar() end
  llenar()
  dichos = {}
  visita("MERCHANT_SHOW")
  minutos(5)
  visita("MERCHANT_SHOW")
  REVISA(tarjetas() == 1, "a los 5 minutos, con lo mismo, salieron " .. tarjetas())
  minutos(5)
  llenar(true) -- (cazaste y traes paño de lino)
  visita("MERCHANT_SHOW")
  REVISA(tarjetas() == 2, "con algo nuevo para vender no salió (" .. tarjetas() .. ")")
end)

PASO("a los 20 minutos sale otra vez; en la subasta también", function()
  if Av.Olvidar then Av.Olvidar() end
  llenar()
  dichos = {}
  visita("MERCHANT_SHOW")
  minutos(21)
  visita("MERCHANT_SHOW")
  REVISA(tarjetas() == 2, "pasados 20 minutos no volvió a salir (" .. tarjetas() .. ")")
  minutos(1)
  visita("AUCTION_HOUSE_SHOW")
  REVISA(tarjetas() == 3, "al ir de comerciante a subasta no salió (" .. tarjetas() .. ")")
end)

PASO("callada, vender sigue a un clic mientras la ventana está abierta", function()
  if Av.Olvidar then Av.Olvidar() end
  if N.OlvidarPerdidos then N.OlvidarPerdidos() end
  llenar()
  dichos, vendido = {}, nil
  visita("MERCHANT_SHOW")
  minutos(3)
  local ds = rawget(N, "dichosSesion")
  if type(ds) == "table" then ds.bolsasLlenas = nil end
  visita("MERCHANT_SHOW", false)
  REVISA(tarjetas() == 1 and Av.Visita().callada, "la segunda visita no se calló")
  ds = rawget(N, "dichosSesion")
  REVISA(type(ds) == "table" and ds.bolsasLlenas, "callada, el aviso de bolsas llenas puede repetir lo de vender (una sola voz)")
  local e = perdida()
  if REVISA(e, "callada, «Vender lo del comerciante» no quedó en «Lo que me perdí»") then
    local ac = N.AccionPerdido and N.AccionPerdido(e)
    if REVISA(ac and ac.alClic, "en «Lo que me perdí» no trae el botón de vender") then
      ac.alClic()
      REVISA(vendido and #vendido.lista == 1 and vendido.lista[1][3] == 5637, "el clic no vende lo del comerciante")
    end
  end
  FIRE_EVENT("MERCHANT_CLOSED")
  RUN_TIMERS(1)
  REVISA(not perdida(), "con la ventana cerrada sigue ofreciendo vender")
end)

PASO("un precio que cambia no cuenta como algo nuevo", function()
  if Av.Olvidar then Av.Olvidar() end
  llenar()
  dichos = {}
  visita("MERCHANT_SHOW")
  minutos(4)
  CoM.Anotar(4306, 1400, 30, 1)
  visita("MERCHANT_SHOW")
  REVISA(tarjetas() == 1, "un cambio de precio volvió a sacar la tarjeta (" .. tarjetas() .. ")")
end)

AlfaComodidades.Vender = venderAntes
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
