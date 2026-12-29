-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.8: tu siguiente bolsa, donde la puedes comprar.
--
-- «Tu siguiente bolsa» solo salía en la página de Bolsas y como segundo botón del aviso de bolsas llenas: frente a la subasta o
-- al comerciante que la vende nadie la nombraba. Ahora, con cualquiera de los dos abierto, sale en «¿Qué compro?» con lo que
-- cuesta por cada casilla que gana. No la más barata: la que rinde. Ni la que no puedes pagar o usar.
-- (El primer botón del aviso, en prueba_157_bolsas.)
PRUEBA_AREA("1.9.8 siguiente bolsa")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local N = AlfaNucleo
if N.Entrando then N.Entrando = function() return false end end
AlfaDatos.Cargar()
local CoM, BoM = NS_OF("Alfa_Comercio"), NS_OF("Alfa_Bolsas")
local Co = CoM.Comprar
local ORO, TAM = 680000, { 6, 8, 10, 12 }
GetMoney = function() return ORO end
BoM.CC.GetContainerNumSlots = function(b) return b == 0 and 16 or b == 5 and 4 or TAM[b] or 0 end
BoM.CC.GetContainerNumFreeSlots = function() return 1, 0 end
UnitLevel = function() return 39 end
-- (las del juego, de mentira: casillas y nivel; el precio lo pone cada paso)
local BOLSAS = { [901] = { casillas = 8, nivel = 1 }, [902] = { casillas = 14, nivel = 1 }, [903] = { casillas = 16, nivel = 1 }, [904] = { casillas = 18, nivel = 60 } }
AlfaDatos.Bolsas = function() return { 901, 902, 903, 904 } end
AlfaDatos.Bolsa = function(i) return BOLSAS[i] end
N.Cliente.NombreObjeto = function(id) return "Bolsa " .. id end
CoM.Gangas = function() return {} end
CoM.Buscados = function() return {} end
local function precio(id, cobre)
  local r = CoM.Reino()
  r.p[id], r.h[id] = nil, nil
  if cobre then CoM.Anotar(id, cobre, 5, 1) end
end
local function bolsa()
  for i, e in ipairs(Co.Lista()) do if e.fuente == "bolsa" then return e, i end end
end

PASO("cerrada la subasta, no sale", function()
  precio(901, 1000) precio(902, 2400) precio(903, 90000) precio(904, 100)
  REVISA(bolsa() == nil, "sin estar comprando ya la ofrece")
end)

PASO("con la subasta abierta, la que menos cuesta por casilla", function()
  FIRE_EVENT("AUCTION_HOUSE_SHOW")
  RUN_TIMERS(3)
  local e, i = bolsa()
  print("PRUEBA: " .. tostring(e and (e.titulo .. ": " .. e.texto)))
  if not REVISA(e, "con la subasta abierta no ofrece la siguiente bolsa") then return end
  -- la de 8 cuesta 10 de plata y da 2 (5 cada una); la de 14, 24 de plata y da 8 (3 cada una)
  REVISA(e.id == 902, "no eligió la que rinde más, sino la " .. tostring(e.id))
  REVISA(i == 1, "no va primero en la lista")
  REVISA(e.texto:find("8 casillas", 1, true) and e.texto:find("unos", 1, true) and e.texto:find(CoM.Dinero(300), 1, true), "no dice lo que gana y lo que cuesta cada casilla: " .. e.texto)
  N.Emitir("SHOW_OPTIONS", "comercio")
  RUN_TIMERS(3)
  local visto
  for _, f in ipairs(ALL_FRAMES()) do
    for _, t in pairs(f) do
      if type(t) == "table" and type(t.GetText) == "function" and f.IsVisible and f:IsVisible() and tostring(t:GetText()):find("Tu siguiente bolsa", 1, true) then visto = true end
    end
  end
  REVISA(visto, "en «Vender y subastar» no se lee")
  TIEMPO(2) -- (que acabe de aparecer)
end)

PASO("la que no puede pagar o usar no sale; sin precio, tampoco", function()
  ORO = 1500
  REVISA(bolsa() and bolsa().id == 901, "con 15 de plata debía ofrecer la de 8")
  ORO = 500
  REVISA(bolsa() == nil, "ofrece una que no puede pagar")
  ORO = 680000
  precio(901) precio(902) precio(903)
  REVISA(bolsa() == nil, "ofrece la de nivel 60 o una sin precio")
end)

PASO("la quinta ranura no se aconseja cambiar", function()
  local antes = TAM
  TAM = { 16, 16, 16, 16 } -- (la quinta sigue con 4)
  precio(902, 100) precio(903, 100)
  REVISA(bolsa() == nil, "aconseja una bolsa por la quinta ranura")
  TAM = antes
  FIRE_EVENT("AUCTION_HOUSE_CLOSED")
  RUN_TIMERS(3)
  REVISA(bolsa() == nil, "cerrada la subasta sigue saliendo")
end)

PASO("con el comerciante que la vende, su precio; con otro, nada", function()
  precio(901, 100) precio(902, 100)
  local vende = { { 903, 8000 }, { 555, 10 } }
  local CM = rawget(_G, "C_MerchantFrame") or {}
  CON(_G, {
    GetMerchantNumItems = function() return #vende end,
    GetMerchantItemID = function(i) return vende[i] and vende[i][1] end,
    C_MerchantFrame = setmetatable({ GetItemInfo = function(i)
      return vende[i] and { name = "Bolsa " .. vende[i][1], price = vende[i][2], stackCount = 1, numAvailable = -1, hasExtendedCost = false } end }, { __index = CM }),
  }, function()
    FIRE_EVENT("MERCHANT_SHOW")
    RUN_TIMERS(3)
    local e = bolsa()
    print("PRUEBA: " .. tostring(e and (e.titulo .. ": " .. e.texto)))
    REVISA(e and e.id == 903 and e.texto:find(CoM.Dinero(800), 1, true) and not e.texto:find("unos", 1, true), "no dice la bolsa del comerciante a su precio")
    vende = { { 555, 10 } }
    REVISA(bolsa() == nil, "un comerciante sin bolsas y la ofrece")
    FIRE_EVENT("MERCHANT_CLOSED")
    RUN_TIMERS(3)
  end)
end)

PASO("al final", function() RATON_LIMPIO("al final") end)
PRUEBA_FIN()
