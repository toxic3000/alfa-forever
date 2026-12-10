-- Prueba de la 1.4.3: comercio.
--
-- Toxic: «que las funcionalidades de las pestañas de subasta y demás no se
-- vean afectadas». Aquí se abren la subasta (con sus pestañas Comprar, Vender
-- y Subastas), el comerciante (Comerciante / Recompra) y el buzón (Buzón /
-- Enviar) en varias resoluciones y escalas, y se revisa punto por punto que
-- nada de Alfa (con ratón o dibujado) caiga encima de una pestaña o un botón
-- del juego. Luego, cada mejora de Comercio del plan con su paso.
PRUEBA_AREA("1.4.3 comercio")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local Co = NS_OF("Alfa_Comercio")

local avisoReal = K.Aviso
local avisos = {}
K.Aviso = function(o) avisos[#avisos + 1] = o return avisoReal(o) end
local function avisoCon(id) for i = #avisos, 1, -1 do if avisos[i].id == id then return avisos[i] end end end
local function limpiar() avisos = {} end

-- Pone globales por un rato y las devuelve.
local function con(t, fn)
  local antes = {}
  for k, v in pairs(t) do antes[k] = { v = rawget(_G, k) } rawset(_G, k, v) end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do rawset(_G, k, a.v) end
  if not ok then error(e, 0) end
end

---------------------------------------------------------------------------
-- 0. Las ventanas del juego, con sus pestañas y botones
---------------------------------------------------------------------------
local function boton(nombre, padre, w, h)
  local b = rawget(_G, nombre) or CreateFrame("Button", nombre, padre)
  b:SetSize(w, h)
  b:Show()
  return b
end

local AHapi = type(rawget(_G, "C_AuctionHouse")) == "table" and rawget(_G, "C_AuctionHouse") or {}
rawset(_G, "C_AuctionHouse", AHapi)
for _, f in ipairs({ "ReplicateItems", "GetNumReplicateItems", "GetReplicateItemInfo" }) do
  if type(rawget(AHapi, f)) ~= "function" then rawset(AHapi, f, function() return 0 end) end
end

-- k: la escala de la interfaz (los marcos del juego miden k veces más en pantalla).
-- raros: pestañas con nombres que Alfa no conoce (y sin AH.Tabs): Forever podría
-- llamarlas distinto; aun así nada de Alfa debe caer encima.
local function armarSubasta(k, x, y, raros)
  local AH = rawget(_G, "AuctionHouseFrame") or CreateFrame("Frame", "AuctionHouseFrame", UIParent)
  AH:ClearAllPoints()
  AH:SetSize(800 * k, 538 * k)
  AH:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x, y)
  AH:SetFrameStrata("HIGH")
  AH.Tabs = {}
  local prev
  local nombres = raros and { "FvAHPestanaA", "FvAHPestanaB", "FvAHPestanaC" } or { "AuctionHouseFrameBuyTab", "AuctionHouseFrameSellTab", "AuctionHouseFrameAuctionsTab" }
  for _, n in ipairs(raros and { "AuctionHouseFrameBuyTab", "AuctionHouseFrameSellTab", "AuctionHouseFrameAuctionsTab" } or { "FvAHPestanaA", "FvAHPestanaB", "FvAHPestanaC" }) do
    local v = rawget(_G, n)
    if v then v:Hide() end
  end
  for i, n in ipairs(nombres) do
    local t = boton(n, AH, (raros and 210 or 110) * k, 32 * k)
    t:ClearAllPoints()
    if prev then t:SetPoint("LEFT", prev, "RIGHT", 2 * k, 0) else t:SetPoint("TOPLEFT", AH, "BOTTOMLEFT", 20 * k, 2 * k) end
    AH.Tabs[i] = t
    prev = t
  end
  -- Lo de abajo, dentro de la ventana: comprar, el dinero.
  local b = boton("AuctionHouseFrameBuyoutButton", AH, 140 * k, 22 * k)
  b:ClearAllPoints()
  b:SetPoint("BOTTOMRIGHT", AH, "BOTTOMRIGHT", -8 * k, 6 * k)
  local m = boton("AuctionHouseFrameMoney", AH, 160 * k, 20 * k)
  m:ClearAllPoints()
  m:SetPoint("BOTTOMLEFT", AH, "BOTTOMLEFT", 10 * k, 6 * k)
  AH:Show()
  local w = { AH.Tabs[1], AH.Tabs[2], AH.Tabs[3], b }
  if raros then AH.Tabs = nil end
  return AH, w
end

local function armarComerciante(k, x, y)
  local MF = rawget(_G, "MerchantFrame") or CreateFrame("Frame", "MerchantFrame", UIParent)
  MF:ClearAllPoints()
  MF:SetSize(338 * k, 424 * k)
  MF:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x, y)
  MF.selectedTab = 1
  local t1 = boton("MerchantFrameTab1", MF, 90 * k, 32 * k)
  t1:ClearAllPoints()
  t1:SetPoint("TOPLEFT", MF, "BOTTOMLEFT", 0, 2 * k)
  local t2 = boton("MerchantFrameTab2", MF, 90 * k, 32 * k)
  t2:ClearAllPoints()
  t2:SetPoint("LEFT", t1, "RIGHT", 2 * k, 0)
  local rep = boton("MerchantRepairAllButton", MF, 36 * k, 36 * k)
  rep:ClearAllPoints()
  rep:SetPoint("BOTTOMRIGHT", MF, "BOTTOMRIGHT", -90 * k, 30 * k)
  MF:Show()
  return MF, { t1, t2, rep }
end

local function armarBuzon(k, x, y)
  local MF = rawget(_G, "MailFrame") or CreateFrame("Frame", "MailFrame", UIParent)
  MF:ClearAllPoints()
  MF:SetSize(338 * k, 424 * k)
  MF:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x, y)
  local t1 = boton("MailFrameTab1", MF, 80 * k, 32 * k)
  t1:ClearAllPoints()
  t1:SetPoint("TOPLEFT", MF, "BOTTOMLEFT", 11 * k, 2 * k)
  local t2 = boton("MailFrameTab2", MF, 80 * k, 32 * k)
  t2:ClearAllPoints()
  t2:SetPoint("LEFT", t1, "RIGHT", 2 * k, 0)
  local SF = rawget(_G, "SendMailFrame") or CreateFrame("Frame", "SendMailFrame", MF)
  SF:SetAllPoints(MF)
  local env = boton("SendMailMailButton", SF, 80 * k, 22 * k)
  env:ClearAllPoints()
  env:SetPoint("BOTTOMRIGHT", MF, "BOTTOMRIGHT", -8 * k, 6 * k)
  MF:Show()
  return MF, { t1, t2, env }
end

local function cruzan(a, b)
  local al, ab, aw, ah = a:GetRect()
  local bl, bb, bw, bh = b:GetRect()
  if not (al and bl) or aw <= 0 or ah <= 0 or bw <= 0 or bh <= 0 then return false end
  return al < bl + bw - 0.5 and bl < al + aw - 0.5 and ab < bb + bh - 0.5 and bb < ab + ah - 0.5
end

local function esRegion(f) local k = rawget(f, "_kind") return k == "Texture" or k == "FontString" or k == "Line" end
local function seDibuja(r)
  if not r:IsVisible() or RATON_ALFA(r) <= 0.02 then return false end
  if rawget(r, "_kind") == "FontString" then return tostring(rawget(r, "_text") or "") ~= "" end
  local tex = rawget(r, "_tex") or rawget(r, "_atlas")
  return tex ~= nil and tex ~= ""
end

local ESTRATOS = { WORLD = 0, BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6,
  FULLSCREEN_DIALOG = 7, TOOLTIP = 8 }
local function estrato(f)
  local x = f
  for _ = 1, 40 do
    if not x then break end
    local s = rawget(x, "_strata")
    if s then return ESTRATOS[s] or 3 end
    x = rawget(x, "_parent")
  end
  return 3
end

-- Lo de Alfa que cae sobre un botón del juego: lo que toma su clic (punto por
-- punto) y lo que se dibuja encima. -> lista de textos
-- Lya (su globo, de Alfa_Lya) puede quedar sobre una ventana chica en una
-- pantalla chica: es de otro módulo y se mueve; aquí solo se anota.
local NOTAS = {}
local function tapan(widgets, momento)
  local out = {}
  local real = out
  out = setmetatable({}, { __newindex = function(t, k, v)
    -- (el borde del minimapa: en el banco el minimapa no tiene lugar y cae abajo a la
    -- izquierda; en el juego va arriba a la derecha y en el estrato LOW)
    if tostring(v):find("MinimapaEstilo", 1, true) then return end
    -- (1.5.0: lo mismo el lobo del minimapa, hijo de Minimap: en el banco cae abajo a la
    -- izquierda, en (-21, -21), donde la pestaña de un comerciante a ×1,6 se sale de la pantalla)
    if tostring(v):find("< Minimap <", 1, true) then return end
    if tostring(v):find("AlfaLya", 1, true) then NOTAS[#NOTAS + 1] = v else rawset(real, #real + 1, v) end
  end })
  for _, w in ipairs(widgets) do
    local nombre = w:GetName() or "?"
    local l, b, ww, hh = w:GetRect()
    for gx = 0.1, 0.91, 0.2 do
      for gy = 0.2, 0.81, 0.3 do
        local f = RATON_ARRIBA(l + ww * gx, b + hh * gy, "clic")
        if f and f ~= w and RATON_DE_ALFA(f) then
          out[#out + 1] = ("%s: el clic en %s va a %s"):format(momento, nombre, RATON_NOMBRE(f))
          break
        end
      end
    end
    for _, r in ipairs(ALL_FRAMES()) do
      if esRegion(r) and rawget(r, "_parent") and RATON_DE_ALFA(rawget(r, "_parent")) and seDibuja(r)
        and estrato(r) >= estrato(w) and cruzan(r, w) then
        out[#out + 1] = ("%s: %s se dibuja encima de %s"):format(momento, RATON_NOMBRE(rawget(r, "_parent")), nombre)
        break
      end
    end
  end
  return real
end

local CASOS = {
  { 1920, 1080, 1, 16, -104 }, { 1920, 1080, 0.64, 16, -104 }, { 1280, 720, 0.9, 0, -60 },
  { 1024, 768, 1.2, 0, -40 }, { 3840, 2160, 1.5, 40, -200 }, { 2560, 1080, 1, 300, -300 },
  -- Pestañas anchas que no se llaman como Alfa espera: la barra no cabe a su lado.
  { 1920, 1080, 1, 16, -104, raros = true }, { 1280, 720, 1.6, 0, -20, raros = true },
}

PASO("0a. La subasta: nada de Alfa tapa sus pestañas ni sus botones", function()
  A.Set("comercio.boton", true)
  A.Set("comercio.vender", true)
  for _, c in ipairs(CASOS) do
    PANTALLA_SIMULADA(c[1], c[2])
    local AH, w = armarSubasta(c[3], c[4], c[5], c.raros)
    FIRE_EVENT("AUCTION_HOUSE_SHOW")
    TIEMPO(1)
    local barra = Co.Barra and Co.Barra()
    REVISA(barra and barra:IsShown(), ("%dx%d ×%.2f: la barra de Alfa no salió"):format(c[1], c[2], c[3]))
    -- Con mensaje (la barra se estira con su texto) y quieta.
    for _, p in ipairs(tapan(w, ("%dx%d ×%.2f"):format(c[1], c[2], c[3]))) do REVISA(false, p) end
    FIRE_EVENT("AUCTION_HOUSE_CLOSED")
    AH:Hide()
    TIEMPO(0.5)
  end
  PANTALLA_SIMULADA(1920, 1080)
end)

PASO("0b. El comerciante: nada de Alfa tapa sus pestañas ni el botón de reparar", function()
  for _, c in ipairs(CASOS) do
    PANTALLA_SIMULADA(c[1], c[2])
    local MF, w = armarComerciante(c[3], c[4], c[5])
    FIRE_EVENT("MERCHANT_SHOW")
    TIEMPO(1)
    for _, p in ipairs(tapan(w, ("%dx%d ×%.2f"):format(c[1], c[2], c[3]))) do REVISA(false, p) end
    FIRE_EVENT("MERCHANT_CLOSED")
    MF:Hide()
    TIEMPO(0.5)
  end
  PANTALLA_SIMULADA(1920, 1080)
end)

PASO("0c. El buzón: ni «Tomar todo» ni «Mandar a tu alt» tapan sus pestañas", function()
  local Bz, En = Co.Buzon, Co.Envios
  En.Cambiar("Brisa", "hierbas")
  for _, c in ipairs(CASOS) do
    PANTALLA_SIMULADA(c[1], c[2])
    local MF, w = armarBuzon(c[3], c[4], c[5])
    con({ GetInboxNumItems = function() return 0 end, CheckInbox = function() end }, function()
      FIRE_EVENT("MAIL_SHOW")
      Bz.Tomar() -- las cartas aún no llegan: la placa «Cargando…» con «Parar»
      TIEMPO(1)
      REVISA(Bz.Placa() and Bz.Placa():IsShown(), "la placa del buzón no salió")
      REVISA(En.Placa() and En.Placa():IsShown(), "la placa de «Mandar a tu alt» no salió")
      for _, p in ipairs(tapan(w, ("%dx%d ×%.2f"):format(c[1], c[2], c[3]))) do REVISA(false, p) end
      Bz.Tomar()
      TIEMPO(1)
      -- Solo «Mandar a tu alt» (sin la de tomar las cartas).
      REVISA(not (Bz.Placa() and Bz.Placa():IsShown()), "la placa del buzón no se fue al parar")
      for _, p in ipairs(tapan(w, ("%dx%d ×%.2f (solo enviar)"):format(c[1], c[2], c[3]))) do REVISA(false, p) end
      FIRE_EVENT("MAIL_CLOSED")
    end)
    MF:Hide()
    TIEMPO(0.5)
  end
  En.Borrar("Brisa")
  PANTALLA_SIMULADA(1920, 1080)
end)

---------------------------------------------------------------------------
-- Objetos de mentiras (C_Item.GetItemInfo) para lo que sigue.
---------------------------------------------------------------------------
local OBJ = {
  [159] = { "Agua refrescante", 1, 0, 0, 20 },
  [2512] = { "Flecha tosca", 1, 6, 2, 200 },
  [2589] = { "Paño de lino", 1, 7, 5, 20 },
  [2772] = { "Mena de hierro", 1, 7, 7, 20 },
  [765] = { "Hojaplata", 1, 7, 9, 20 },
  [4540] = { "Pan duro", 1, 0, 0, 20 },
  [2934] = { "Trozo de cuero roto", 0, 15, 0, 20, 7 },
  [6270] = { "Patrón: túnica azul", 2, 9, 2, 1 },
  [6271] = { "Patrón: capa roja", 2, 9, 2, 1 },
}
local CIfalso = {}
for k, v in pairs(C_Item) do CIfalso[k] = v end
CIfalso.GetItemInfo = function(id)
  id = tonumber(tostring(id):match("(%d+)") or id)
  local o = OBJ[id]
  if not o then return nil end
  -- nombre, link, calidad, nivel, nivelMin, tipo, subtipo, pila, equipar, icono, venta, clase, subclase
  return o[1], "|cffffffff|Hitem:" .. id .. "::|h[" .. o[1] .. "]|h|r", o[2], 5, 1, "x", "y", o[5], "", 134400, o[6] or 10, o[3], o[4]
end
CIfalso.GetItemID = function(loc) return type(loc) == "table" and loc.id or nil end
rawset(_G, "C_Item", CIfalso)

PASO("3. «Comprar» compra paquetes enteros, nunca de más, y respeta el tope de oro por visita", function()
  local Rp = Co.Reponer
  local compras, dinero = {}, 10000000
  local VENDE = {
    { id = 2512, precio = 10, por = 200 },  -- flechas: de 200 en 200 (10c el paquete)
    { id = 159, precio = 25, por = 5 },     -- agua de 5 en 5
  }
  local MF = rawget(_G, "MerchantFrame") or CreateFrame("Frame", "MerchantFrame", UIParent)
  MF.selectedTab = 1
  MF:Show()
  local tengo = { [2512] = 0, [159] = 3 }
  local enBolsas = Co.EnBolsas
  Co.EnBolsas = function(id) return tengo[id] or 0 end
  con({
    C_MerchantFrame = { GetItemInfo = function(i) local v = VENDE[i] return v and { name = OBJ[v.id][1], price = v.precio, stackCount = v.por, numAvailable = -1, hasExtendedCost = false } end },
    GetMoney = function() return dinero end,
    GetMerchantNumItems = function() return #VENDE end,
    GetMerchantItemID = function(i) return VENDE[i] and VENDE[i].id end,
    GetMerchantItemMaxStack = function(i) return VENDE[i].id == 2512 and 1000 or 20 end,
    BuyMerchantItem = function(i, n) compras[#compras + 1] = { i, n } dinero = dinero - VENDE[i].precio * n / VENDE[i].por end,
  }, function()
    Rp.Poner(2512, 1000)
    Rp.Poner(159, 20)
    FIRE_EVENT("MERCHANT_SHOW")
    local plan = Rp.Plan()
    local por = {}
    for _, p in ipairs(plan) do por[p.id] = p.objetos end
    REVISA(por[2512] == 1000, "flechas: pidió " .. tostring(por[2512]) .. " (quieres 1000)")
    -- Agua: te faltan 17; de 5 en 5 son 15 (no 20: nunca de más).
    REVISA(por[159] == 15, "agua: pidió " .. tostring(por[159]) .. " de 17 que faltan (paquetes de 5)")
    Rp.Comprar(plan)
    for _, c in ipairs(compras) do
      local v = VENDE[c[1]]
      REVISA(c[2] % v.por == 0, ("compró %d de %s: no es un paquete entero"):format(c[2], OBJ[v.id][1]))
    end
    -- Un paquete más grande que todo lo que pediste: uno solo.
    Rp.Poner(2512, 50)
    tengo[2512] = 0
    compras = {}
    plan = Rp.Plan()
    for _, p in ipairs(plan) do por[p.id] = p.objetos end
    REVISA(por[2512] == 200, "con 50 flechas pedidas y paquetes de 200 debía comprar un paquete: " .. tostring(por[2512]))
    -- El tope por visita: 1o, y el agua cuesta 5c cada una.
    A.Set("comercio.reponerTope", 0)
    REVISA(Rp.Tope() == nil, "en 0 debía ser sin tope")
    A.Set("comercio.reponerTope", 1)
    VENDE[2].precio = 5000 -- 50p el paquete de 5
    Rp.Quitar(2512)
    tengo[159] = 0
    FIRE_EVENT("MERCHANT_SHOW")
    plan = Rp.Plan()
    local costo = 0
    for _, p in ipairs(plan) do costo = costo + p.costo end
    REVISA(costo <= 10000, "pasó el tope de 1o por visita: " .. costo)
    Rp.Comprar(plan)
    local plan2 = Rp.Plan()
    REVISA(#plan2 == 0, "después de gastar el tope todavía ofrece comprar más en la misma visita")
    limpiar()
    Rp.Ofrecer()
    FIRE_EVENT("MERCHANT_CLOSED")
  end)
  A.Set("comercio.reponerTope", 10)
  Rp.Quitar(159) Rp.Quitar(2512)
  Co.EnBolsas = enBolsas
  MF:Hide()
end)

PASO("4. Tus subastas: el precio por unidad sin adivinar (commodity o pila)", function()
  local Su = Co.Subastas
  local AHapi = rawget(_G, "C_AuctionHouse")
  local esComm = { [2772] = true, [6270] = false }
  AHapi.GetItemKeyInfo = function(k) local c = esComm[k.itemID] if c == nil then return nil end return { itemID = k.itemID, isCommodity = c } end
  -- La mena es «commodity»: 1100 es por unidad, aunque Alfa crea que vale 50.
  Co.Anotar(2772, 50, 10, 1, time())
  REVISA(Su.Unidad(2772, 1100, 5, { itemID = 2772 }) == 1100, "commodity: no tomó buyoutAmount por unidad")
  -- Un objeto suelto (no commodity) en pila: el total entre la cantidad.
  REVISA(Su.Unidad(6270, 1000, 4, { itemID = 6270 }) == 250, "pila de un objeto suelto: no dividió el total")
  -- Sin saber, como lo pide PostItem: el total.
  REVISA(Su.Unidad(9999, 900, 3, { itemID = 9999 }) == 300, "sin saber, no lo tomó como total de la pila")
  -- Al publicar: el gancho seguro anota el precio tal como lo pusiste.
  AHapi.PostCommodity = function() return false end
  AHapi.PostItem = function() end
  FIRE_EVENT("AUCTION_HOUSE_SHOW")
  TIEMPO(0.2)
  AHapi.PostCommodity({ id = 2772 }, 1, 20, 1234)
  REVISA(Su.UltimoPrecio(2772) == 1234, "al publicar un commodity no anotó 1234 c/u: " .. tostring(Su.UltimoPrecio(2772)))
  AHapi.PostItem({ id = 6270 }, 1, 2, nil, 5000)
  REVISA(Su.UltimoPrecio(6270) == 2500, "al publicar 2 por 5000 no anotó 2500 c/u: " .. tostring(Su.UltimoPrecio(6270)))
  -- La subasta ocupada (lo que pediste tú): Alfa no pide tus subastas encima.
  local pedidas = 0
  AHapi.QueryOwnedAuctions = function() pedidas = pedidas + 1 end
  AHapi.IsThrottledMessageSystemReady = function() return false end
  REVISA(Su.Pedir() == false and pedidas == 0, "pidió tus subastas con la subasta ocupada")
  AHapi.IsThrottledMessageSystemReady = function() return true end
  FIRE_EVENT("AUCTION_HOUSE_THROTTLED_MESSAGE_SENT")
  REVISA(Su.Pedir() == false, "pidió tus subastas justo después de un mensaje tuyo")
  TIEMPO_CORTO(3.5)
  REVISA(Su.Pedir() == true and pedidas == 1, "no pidió tus subastas con la subasta libre")
  FIRE_EVENT("AUCTION_HOUSE_AUCTION_CREATED")
  TIEMPO(2)
  REVISA(pedidas == 1, "volvió a pedir solo al publicar (podía comerse tu siguiente publicación)")
  FIRE_EVENT("AUCTION_HOUSE_CLOSED")
end)

-- Lo que pesa una tabla guardada (más o menos como SavedVariables).
local function pesa(v)
  local t = type(v)
  if t == "string" then return #v + 3 end
  if t == "number" then return #tostring(v) end
  if t ~= "table" then return 5 end
  local n = 2
  for k, x in pairs(v) do n = n + pesa(k) + pesa(x) + 6 end
  return n
end

PASO("12. Precios: el historial ocupa menos y se lee igual; lo del reino «?» se junta cuando llega el reino", function()
  local d = Co.Datos()
  local guardado = d.reinos
  local f = A.Compat.GetPlayerFaction()
  local ahora = Co.Ahora()
  local hoy = math.floor(ahora / 86400)
  -- 3000 objetos con 10 días de historial a la vieja usanza.
  local r = { p = {}, h = {} }
  for i = 1, 3000 do
    local partes = {}
    for k = 9, 0, -1 do partes[#partes + 1] = (hoy - k) .. ":" .. (1000 + i + k) end
    r.p[100000 + i] = { 1000 + i, ahora, 5, 1 }
    r.h[100000 + i] = table.concat(partes, ",")
  end
  d.reinos = { ["Forever-" .. f] = r }
  -- (1.7.0, E4: solo lo que te importa lleva historia; aquí, los 3000 son tuyos)
  local idsAntes = AlfaBolsas and AlfaBolsas.IdsCuenta
  local mios = {}
  for i = 1, 3000 do mios[100000 + i] = true end
  if AlfaBolsas then AlfaBolsas.IdsCuenta = function() return mios end end
  if Co.OlvidarRelevantes then Co.OlvidarRelevantes() end
  local antes = pesa(r.h)
  local viejo = Co.LeerHistoria(r.h[100001])
  Co.Podar(ahora)
  local despues = pesa(r.h)
  local nuevo = Co.LeerHistoria(r.h[100001])
  print(("  historial de 3000 objetos: %.0f KB antes, %.0f KB después (%d %% menos)"):format(antes / 1024, despues / 1024, math.floor((1 - despues / antes) * 100 + 0.5)))
  REVISA(despues < antes * 0.8, "el historial no adelgazó: " .. antes .. " -> " .. despues)
  REVISA(#nuevo == #viejo and nuevo[1][1] == viejo[1][1] and nuevo[#nuevo][1] == viejo[#viejo][1] and nuevo[#nuevo][2] == viejo[#viejo][2],
    "el historial compacto no se lee igual que el viejo")
  local _, bajo, prom, alto = Co.Vender.Historial(100001)
  REVISA(bajo and alto and prom, "la ayuda al subastar no lee el historial compacto")
  if AlfaBolsas then AlfaBolsas.IdsCuenta = idsAntes end
  if Co.OlvidarRelevantes then Co.OlvidarRelevantes() end
  -- El reino llega tarde: lo de «?» se junta al abrir la subasta.
  d.reinos = { ["?-" .. f] = { p = { [2589] = { 77, ahora, 5, 1 } }, h = { [2589] = hoy .. ":77" } } }
  local real = N.Reino
  N.Reino = function() return nil, false end
  REVISA(Co.JuntarSiHace() == 0, "juntó sin saber el reino")
  N.Reino = function() return "Forever", true end
  FIRE_EVENT("AUCTION_HOUSE_SHOW")
  FIRE_EVENT("AUCTION_HOUSE_CLOSED")
  REVISA(d.reinos["?-" .. f] == nil and d.reinos["Forever-" .. f] and d.reinos["Forever-" .. f].p[2589], "al llegar el reino no se juntaron los precios de «?»")
  N.Reino = real
  d.reinos = guardado
end)

PASO("13. Las fotos viejas de tus subastas y tus últimos precios se limpian con fecha", function()
  local d = Co.Datos()
  local ahora = Co.Ahora()
  d.subastas = d.subastas or {}
  d.subastas["Viejo-Forever"] = { t = ahora - 30 * 86400, lista = { { id = 1, q = 1 } } }
  d.subastas["Nuevo-Forever"] = { t = ahora - 86400, lista = { { id = 1, q = 1 } } }
  local r = Co.Reino()
  r.mio = r.mio or {}
  r.mio[424242] = { 100, ahora - 90 * 86400 }
  r.mio[434343] = { 100, ahora }
  r.p[434343] = { 10, ahora, 1, 1 }
  Co.Podar(ahora)
  REVISA(d.subastas["Viejo-Forever"] == nil, "la foto de hace 30 días de tus subastas se quedó")
  REVISA(d.subastas["Nuevo-Forever"] ~= nil, "se borró la foto de ayer")
  REVISA(r.mio[424242] == nil and r.mio[434343], "el último precio de hace 90 días se quedó (o se fue el de hoy)")
  d.subastas["Nuevo-Forever"] = nil
end)

PASO("18. Lo pesado de Comercio no corre al entrar: va al abrir la subasta o un comerciante", function()
  -- (el banco corre al instante todos los relojes, también el de los 10 minutos:
  -- aquí se mira justo al entrar, sin correrlos)
  Co.ReiniciarPodado()
  FIRE_EVENT("PLAYER_LOGIN")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, true)
  REVISA(not Co.Podado(), "podó los precios al entrar (debía esperar a la subasta o al comerciante)")
  FIRE_EVENT("AUCTION_HOUSE_SHOW")
  REVISA(Co.Podado(), "al abrir la subasta no empezó la limpieza")
  REVISA(Co.PodarLuego() == false, "la limpieza corrió dos veces en la sesión")
  FIRE_EVENT("AUCTION_HOUSE_CLOSED")
  TIEMPO(1)
end)

PASO("51. Vender los grises y reparar con un clic, con resumen", function()
  local Gr = Co.Grises
  -- 1.4.8: la venta y la reparación solas ya son de Alfa (Alfa_Comodidades),
  -- no del motor: se apagan con sus ajustes (antes se tapaba A.QoL.On).
  local function solas(si)
    A.Set("qol.sellJunk", si)
    A.Set("qol.autoRepair", si)
  end
  solas(false)
  local bolsas = { [0] = { [1] = { itemID = 2934, quality = 0, stackCount = 3 }, [2] = { itemID = 2589, quality = 1, stackCount = 5 } } }
  local vendidos, reparado = {}, false
  local dinero = 50000
  local MF = rawget(_G, "MerchantFrame")
  MF:Show()
  con({
    C_Container = {
      GetContainerNumSlots = function(b) return b == 0 and 4 or 0 end,
      GetContainerItemInfo = function(b, s) return bolsas[b] and bolsas[b][s] end,
      UseContainerItem = function(b, s) local x = bolsas[b][s] vendidos[#vendidos + 1] = x.itemID bolsas[b][s] = nil dinero = dinero + 7 * x.stackCount end,
    },
    CanMerchantRepair = function() return true end,
    GetRepairAllCost = function() return reparado and 0 or 4500, not reparado end,
    RepairAllItems = function() reparado = true dinero = dinero - 4500 end,
    GetMoney = function() return dinero end,
  }, function()
    limpiar()
    FIRE_EVENT("MERCHANT_SHOW")
    TIEMPO(1.5)
    local o = avisoCon("comercio.grises")
    REVISA(o and o.acciones and o.acciones[1], "al abrir el comerciante no salió «Vender y reparar»")
    REVISA(#vendidos == 0 and not reparado, "vendió o reparó sin tu clic")
    REVISA(o and tostring(o.texto):find("3", 1, true), "el aviso no dice cuántos grises hay: " .. tostring(o and o.texto))
    if o and o.acciones then o.acciones[1].alClic() end
    TIEMPO(1)
    REVISA(#vendidos == 1 and vendidos[1] == 2934, "no vendió solo el gris (vendió " .. #vendidos .. ")")
    REVISA(reparado, "no reparó")
    -- 1.5.6 (L1/N10): la venta es la única de Alfa: una línea en el chat con lo vendido y lo reparado.
    local CA = rawget(_G, "AlfaComodidades")
    local linea = CA and CA.LineaVenta and Co.Grises.ultimo and CA.LineaVenta(Co.Grises.ultimo) or ""
    REVISA(linea:find("Repar", 1, true) and linea:find("Vend", 1, true), "no salió el resumen de lo que ganaste y pagaste: " .. linea)
    -- Con Alfa haciéndolo solo, no se ofrece nada.
    solas(nil)
    bolsas[0][1] = { itemID = 2934, quality = 0, stackCount = 1 }
    limpiar()
    FIRE_EVENT("MERCHANT_CLOSED")
    FIRE_EVENT("MERCHANT_SHOW")
    TIEMPO(1.5)
    REVISA(not avisoCon("comercio.grises"), "lo ofreció aunque el motor ya vende y repara solo")
    FIRE_EVENT("MERCHANT_CLOSED")
  end)
  solas(nil)
  MF:Hide()
end)

PASO("54. La lista de un oficio por tramos: se rearma sola al terminar el tramo", function()
  local Ls, Li = Co.ListaSola, Co.Lista
  local rank = 1
  local compat = A.Compat.GetSkillRank
  local compat__cl = AlfaNucleo.Cliente.RangoOficio
  A.Compat.GetSkillRank = function(l) if l == 197 then return rank, 75 end return nil end
  AlfaNucleo.Cliente.RangoOficio = A.Compat.GetSkillRank -- puente 1.4.8
  Li.Vaciar()
  local ok, hasta = Ls.Armar(197)
  REVISA(ok and hasta and hasta < 300, "no armó la lista de Sastrería hasta el fin del tramo: " .. tostring(hasta))
  local m = Li.Metas()[1]
  REVISA(m and m.sola and m.hasta == hasta, "la meta no quedó marcada «sola»")
  limpiar()
  rank = hasta
  FIRE_EVENT("SKILL_LINES_CHANGED")
  TIEMPO(2)
  m = Li.Metas()[1]
  REVISA(m and m.hasta and m.hasta > hasta, "al terminar el tramo no se rearmó con el siguiente: " .. tostring(m and m.hasta))
  REVISA(avisoCon("comercio.listaSola"), "no avisó «¡Tramo listo!»")
  Li.Vaciar()
  A.Compat.GetSkillRank = compat
  AlfaNucleo.Cliente.RangoOficio = compat__cl -- puente 1.4.8
end)

PASO("55. La receta que buscas: aviso en la subasta y con un comerciante", function()
  local Rb = Co.RecetasBuscadas
  REVISA(Rb.Poner(6271), "no se pudo anotar la receta")
  limpiar()
  FIRE_EVENT("AUCTION_HOUSE_SHOW")
  Co.Anotar(6271, 12000, 1, 2)
  TIEMPO(2)
  local o = avisoCon("comercio.recetaSubasta")
  REVISA(o and tostring(o.texto):find("Patrón", 1, true), "no avisó que la receta está en la subasta: " .. tostring(o and o.texto))
  limpiar()
  Co.Anotar(6271, 11000, 1, 2)
  TIEMPO(2)
  REVISA(not avisoCon("comercio.recetaSubasta"), "avisó dos veces en la misma visita")
  FIRE_EVENT("AUCTION_HOUSE_CLOSED")
  local MF = rawget(_G, "MerchantFrame")
  MF:Show()
  con({
    C_MerchantFrame = { GetItemInfo = function() return { name = "Patrón: capa roja", price = 2500, stackCount = 1, numAvailable = 1 } end },
    GetMerchantNumItems = function() return 1 end,
    GetMerchantItemID = function() return 6271 end,
  }, function()
    limpiar()
    FIRE_EVENT("MERCHANT_SHOW")
    TIEMPO(1)
    local c = avisoCon("comercio.recetaComerciante")
    REVISA(c and tostring(c.texto):find("le quedan 1", 1, true), "con el comerciante no avisó de la receta: " .. tostring(c and c.texto))
    FIRE_EVENT("MERCHANT_CLOSED")
  end)
  MF:Hide()
  -- Ya la tienes: sale sola.
  local enBolsas = Co.EnBolsas
  Co.EnBolsas = function(id) return id == 6271 and 1 or 0 end
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  Co.EnBolsas = enBolsas
  REVISA(not Rb.Buscada(6271), "al tenerla en tus bolsas no salió de las recetas que buscas")
end)

PASO("56. El precio sugerido dice si va subiendo o bajando", function()
  local r = Co.Reino()
  local hoy = math.floor(Co.Ahora() / 86400)
  r.h[765] = (hoy - 3) .. ":100,+1:100,+1:100,+1:140"
  r.p[765] = { 140, Co.Ahora(), 10, 1 }
  local t, tono = Co.TextoTendencia(765)
  REVISA(t and t:find("subiendo", 1, true) and tono == "exito", "no dice que va subiendo: " .. tostring(t))
  r.h[765] = (hoy - 3) .. ":100,+1:100,+1:100,+1:80"
  t = Co.TextoTendencia(765)
  REVISA(t and t:find("bajando", 1, true), "no dice que va bajando: " .. tostring(t))
  r.h[765] = (hoy - 1) .. ":100,+1:80"
  REVISA(Co.TextoTendencia(765) == nil, "con 2 días ya dijo una tendencia (hacen falta 3)")
  local p, fecha, tend = AlfaComercio.Precio(765)
  REVISA(p == 140 and fecha and tend, "AlfaComercio.Precio no da precio, fecha y tendencia")
end)

PASO("57. El buzón sugiere qué mandar a tu personaje con el oficio", function()
  local En = Co.Envios
  local d = Co.Datos()
  d.recetas = d.recetas or {}
  local rk = Co.ClaveReino()
  d.recetas["Brisa-Forever"] = { rk = rk, nombre = "Brisa", profs = { Alquimia = 60 },
    r = { [2330] = { n = "Poción menor de sanación", o = 118, q = 1, r = { 765, 1, 2447, 1 }, p = "Alquimia" } } }
  Co.RecetasCambiaron()
  local sug = En.Sugeridas()
  REVISA(sug.Brisa and sug.Brisa.ids[765], "no sugirió mandarle a Brisa la hojaplata que usan sus recetas")
  REVISA(En.Resumen(sug.Brisa):find("Alquimia", 1, true), "el resumen no dice para qué oficio: " .. En.Resumen(sug.Brisa))
  -- Con tu propia lista para Brisa, manda la tuya.
  En.Cambiar("Brisa", "telas")
  REVISA(En.Sugeridas().Brisa == nil, "con tu lista para Brisa siguió sugiriendo")
  En.Borrar("Brisa")
  d.recetas["Brisa-Forever"] = nil
  Co.RecetasCambiaron()
end)

PASO("60. Tu oro por hora: cazando, recolectando y pescando", function()
  local Oh = Co.OroHora
  Oh.Reiniciar()
  local dinero = 1000
  con({ GetMoney = function() return dinero end }, function()
    FIRE_EVENT("PLAYER_MONEY")
    FIRE_EVENT("LOOT_OPENED")
    dinero = dinero + 500
    FIRE_EVENT("PLAYER_MONEY")
    FIRE_EVENT("LOOT_CLOSED")
    TIEMPO_CORTO(2)
    dinero = dinero + 9999 -- una venta: no cuenta
    FIRE_EVENT("PLAYER_MONEY")
  end)
  local f1 = rawget(_G, "LOOT_ITEM_SELF") or "Recibes botín: %s."
  local f2 = rawget(_G, "LOOT_ITEM_SELF_MULTIPLE") or "Recibes botín: %sx%d."
  rawset(_G, "LOOT_ITEM_SELF", f1) rawset(_G, "LOOT_ITEM_SELF_MULTIPLE", f2)
  FIRE_EVENT("CHAT_MSG_LOOT", f2:format("|cffffffff|Hitem:765::|h[Hojaplata]|h|r", 4))
  FIRE_EVENT("CHAT_MSG_LOOT", f1:format("|cffffffff|Hitem:2589::|h[Paño de lino]|h|r"))
  local P = rawget(_G, "AlfaPesca")
  local activo = P and P.Activo
  if P then P.Activo = function() return true end end
  FIRE_EVENT("CHAT_MSG_LOOT", f1:format("|cffffffff|Hitem:4540::|h[Pan duro]|h|r"))
  if P then P.Activo = activo end
  TIEMPO_CORTO(120)
  local o = AlfaComercio.OroPorHora()
  REVISA(o and o.porHora > 0, "AlfaComercio.OroPorHora no dio nada")
  REVISA(o and o.recoleccion > 0 and o.caza > 0, "no separó cazando y recolectando")
  REVISA(not P or (o and o.pesca > 0), "lo pescado no contó como pesca")
  REVISA(o and o.total < 9999, "contó la venta al comerciante como oro ganado: " .. tostring(o and o.total))
end)

PASO("API. AlfaComercio.Vendedor dice cuánto cuesta y dónde lo compraste", function()
  local MF = rawget(_G, "MerchantFrame")
  MF:Show()
  con({
    C_MerchantFrame = { GetItemInfo = function() return { name = "Hilo", price = 10, stackCount = 1, numAvailable = -1 } end },
    GetMerchantNumItems = function() return 1 end,
    GetMerchantItemID = function() return 2320 end,
    UnitName = function(u) if u == "npc" then return "Gharash" end return "Lobato" end,
  }, function()
    FIRE_EVENT("MERCHANT_SHOW")
    TIEMPO(1)
  end)
  local c, donde = AlfaComercio.Vendedor(2320)
  REVISA(c == 10 and tostring(donde):find("Gharash", 1, true), "AlfaComercio.Vendedor no dio 10 y dónde: " .. tostring(c) .. " " .. tostring(donde))
  FIRE_EVENT("MERCHANT_CLOSED")
  MF:Hide()
end)

PASO("0d. (nota) lo de otros módulos que cayó sobre una ventana del juego", function()
  for i = 1, math.min(4, #NOTAS) do print("NOTA (otro módulo): " .. NOTAS[i]) end
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
