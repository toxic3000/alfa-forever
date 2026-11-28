-- Prueba de la 1.4.4: economía (arreglos de la revisión de la 1.4.3).
--
-- 1. La limpieza de precios cede el cuadro y mientras tanto la subasta anota
--    precios nuevos: «invalid key to 'next'» al abrir la subasta.
-- 2. El tope de «¿Siempre a la mano?» olvidaba los materiales básicos (id bajo)
--    en vez de lo que hace más que no compras.
-- 3. Dos recolecciones seguidas del mismo nodo vivo (o del mismo banco de
--    peces) contaban como «volvió»: reaparición de 1 minuto, pines tenues mal.
-- 4. Con la escala de la ventana de Alfa distinta de 1, «hacerse a un lado» del
--    banco del juego la dejaba otra vez encima.
-- 5. Quien abre el comerciante con Mayús (para que no venda solo) ya no veía
--    «¿Vendo los grises y reparo?»: el aviso sale 1 s después y ya la soltó.
PRUEBA_AREA("1.4.4 econ")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local Co = NS_OF("Alfa_Comercio")
local Rc = NS_OF("Alfa_Recoleccion")
local B = NS_OF("Alfa_Bolsas")

local avisoReal = K.Aviso
local avisos = {}
K.Aviso = function(o) avisos[#avisos + 1] = o return avisoReal(o) end
local function avisoCon(id) for i = #avisos, 1, -1 do if avisos[i].id == id then return avisos[i] end end end

local function con(t, fn)
  local antes = {}
  for k, v in pairs(t) do antes[k] = { v = rawget(_G, k) } rawset(_G, k, v) end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do rawset(_G, k, a.v) end
  if not ok then error(e, 0) end
end

PASO("1. La limpieza de precios no se rompe si la subasta anota mientras cede", function()
  local DIA = 86400
  local ahora = Co.Ahora()
  local r = Co.Reino()
  -- 1000 precios viejos (de hace 100 días): todos se deben ir.
  for id = 100000, 100999 do Co.Anotar(id, 50, 1, 1, ahora - 100 * DIA, r) end
  local cederReal = Co.Ceder
  Co.Ceder = function() coroutine.yield() end
  local co = coroutine.create(function() return Co.Podar(ahora, true) end)
  local ok, err = coroutine.resume(co)
  local nuevo = 300000
  local vueltas = 0
  while ok and coroutine.status(co) ~= "dead" and vueltas < 200 do
    -- Mientras cede, la subasta encuentra cosas nuevas.
    for _ = 1, 150 do Co.Anotar(nuevo, 75, 2, 2, ahora, r) nuevo = nuevo + 1 end
    ok, err = coroutine.resume(co)
    vueltas = vueltas + 1
  end
  Co.Ceder = cederReal
  REVISA(ok, "error de Lua al limpiar precios con la subasta abierta: " .. tostring(err))
  REVISA(coroutine.status(co) == "dead", "la limpieza quedó a medias")
  local viejos, nuevos = 0, 0
  for id = 100000, 100999 do if r.p[id] then viejos = viejos + 1 end end
  for id = 300000, nuevo - 1 do if r.p[id] then nuevos = nuevos + 1 end end
  REVISA(viejos == 0, "quedaron " .. viejos .. " precios viejos sin limpiar")
  REVISA(nuevos == nuevo - 300000, "se perdieron precios recién vistos en la subasta: " .. nuevos .. " de " .. (nuevo - 300000))
  for id = 300000, nuevo - 1 do r.p[id] = nil if r.h then r.h[id] = nil end end
end)

PASO("2. El tope de «¿Siempre a la mano?» olvida lo que hace más que no compras", function()
  local yo = N.DatosPersonaje(Co.ID)
  yo.reponerVistos = {}
  local v = yo.reponerVistos
  -- Los materiales básicos (id bajo) los compraste hoy; lo de id alto, hace mucho.
  for id = 1, 60 do v[id] = { 1, 2000000000 + id } end
  for id = 50000, 50139 do v[id] = { 1, 1000 + id } end
  Co.Podar(Co.Ahora(), false)
  local quedan, basicos = 0, 0
  for id in pairs(v) do quedan = quedan + 1 end
  for id = 1, 60 do if v[id] then basicos = basicos + 1 end end
  REVISA(quedan == 150, "el tope no dejó 150: " .. quedan)
  REVISA(basicos == 60, "olvidó lo que compraste hoy (los materiales básicos): quedan " .. basicos .. " de 60")
  yo.reponerVistos = {}
end)

PASO("3. Recolectar dos veces seguidas el mismo nodo no dice que volvió", function()
  local R = Rc.R
  local reloj = 1700000000
  local realTime = time
  time = function(t) if t then return realTime(t) end return reloj end
  -- Hierbas juntas: el mismo nodo cada 70 s, cuatro veces.
  local g = Rc.porClave.peacebloom
  for _ = 1, 4 do
    R.Registrar(g, 1429, 0.5511, 0.3322, 1618)
    reloj = reloj + 70
  end
  local seg, medido = R.Reaparece("peacebloom", 480)
  REVISA(not medido, "cuatro recolecciones seguidas dicen que la flor de paz vuelve en " .. tostring(seg) .. " s")
  -- Un banco de peces se pesca varias veces sin irse.
  local gp = Rc.porClave.fish_pool_sagefish
  for _ = 1, 4 do
    R.Registrar(gp, 1429, 0.2011, 0.7022, 180656)
    reloj = reloj + 300
  end
  local _, medidoP = R.Reaparece("fish_pool_sagefish", 480)
  REVISA(not medidoP, "pescar en el mismo banco cuenta como que el banco volvió")
  -- Lo medido mal con la versión de antes (1 minuto) ya no se usa.
  local D = N.Datos("recoleccion")
  D.reaparicion = D.reaparicion or {}
  D.reaparicion.earthroot = { n = 5, min = 75, suma = 400 }
  local _, medidoV = R.Reaparece("earthroot", 480)
  REVISA(not medidoV, "lo medido mal antes (75 s) sigue mandando en los pines")
  time = realTime
end)

PASO("4. Con otra escala, las bolsas de Alfa se apartan del banco del juego", function()
  local V = B.Ventana
  -- El banco del juego (escala 1), arriba a la izquierda.
  local banco = CreateFrame("Frame", nil, UIParent)
  banco:SetSize(386, 430)
  banco:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
  banco:Show()
  local bl, _, bw = banco:GetRect()
  local f = V.Ventana("bolsas")
  V.MostrarBolsas(true)
  for _, caso in ipairs({ { 0.8, 100 }, { 0.8, 360 }, { 1.3, 300 } }) do
    local s, izq = caso[1], caso[2]
    -- La ventana de Alfa con su escala: su GetRect va en sus unidades (en
    -- pantalla mide s veces lo que dice).
    rawset(f, "GetEffectiveScale", function() return s end)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", izq / s, 900 / s)
    V.ApartarDe(banco)
    local l, _, w = f:GetRect()
    l, w = l * s, w * s
    REVISA(l >= bl + bw or l + w <= bl, string.format("escala %.1f: las bolsas quedaron encima del banco del juego (de %d a %d; el banco de %d a %d)", s, l, l + w, bl, bl + bw))
    REVISA(l + w <= 1920 + 1, string.format("escala %.1f: las bolsas se salieron de la pantalla (%d)", s, l + w))
  end
  rawset(f, "GetEffectiveScale", nil)
  if V.Recolocar then V.Recolocar() end
  V.MostrarBolsas(false)
  banco:Hide()
end)

PASO("5. Abrir el comerciante con Mayús ofrece «¿Vendo los grises y reparo?»", function()
  local MF = rawget(_G, "MerchantFrame") or CreateFrame("Frame", "MerchantFrame", UIParent)
  local bolsas = { [0] = { [1] = { itemID = 2934, quality = 0, stackCount = 3 } } }
  local vendidos = {}
  local mayus = true
  local antesShift = IsShiftKeyDown
  IsShiftKeyDown = function() return mayus end
  local Q = A.QoL
  local on = Q and Q.On
  if Q then Q.On = function(k) if k == "sellJunk" or k == "autoRepair" then return true end return on(k) end end
  local ok, e = pcall(con, {
    C_Container = {
      GetContainerNumSlots = function(b) return b == 0 and 4 or 0 end,
      GetContainerItemInfo = function(b, s) return bolsas[b] and bolsas[b][s] end,
      UseContainerItem = function(b, s) vendidos[#vendidos + 1] = bolsas[b][s].itemID bolsas[b][s] = nil end,
    },
    CanMerchantRepair = function() return true end,
    GetRepairAllCost = function() return 4500, true end,
    RepairAllItems = function() end,
    GetMoney = function() return 50000 end,
  }, function()
    avisos = {}
    MF:Show()
    FIRE_EVENT("MERCHANT_SHOW") -- abre con Mayús: el motor no vende ni repara
    TIEMPO_CORTO(0.3)
    mayus = false -- y la suelta
    TIEMPO(1.5)
    REVISA(#vendidos == 0, "con Mayús, vendió solo")
    local o = avisoCon("comercio.grises")
    REVISA(o and o.acciones and o.acciones[1], "abriste con Mayús y no salió «¿Vendo los grises y reparo?»")
    FIRE_EVENT("MERCHANT_CLOSED")
    MF:Hide()
  end)
  IsShiftKeyDown = antesShift
  if Q then Q.On = on end
  if not ok then error(e, 0) end
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
