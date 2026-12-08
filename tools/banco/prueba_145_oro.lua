-- Prueba de la 1.4.5: oro (banco, escalas de Comercio y planes de oro).
--
-- Mejoras del plan (docs/PLAN-1.4.4.md) que van en la 1.4.5:
--   1. Banco: si el juego bloquea C_Bank.PurchaseBankTab, /alfa errores dice
--      qué tenía tocado Alfa (antes solo se ofrecía el banco del juego).
--   5. Escala real: la barra de la subasta y las placas del buzón se vuelven a
--      colocar al cambiar la escala; si aun así cruzan algo, se anota.
--  11. Precio del comerciante con fecha, tope y lugar; Conseguir compara
--      comprar al comerciante contra la subasta y te lleva a ese comerciante.
--  12. Forjas y yunques aprendidos al fundir/forjar; «A la forja» va a la más cercana.
--  13. Tu ritmo real: solo el tiempo recolectando (no toda la sesión), por tipo.
--  14. Recetas que no abres: tu cuenta, tu manada (pregunta y respuesta) y el juego.
-- Todo sin datos de Polestar nuevos (ni Codex ni guías).
PRUEBA_AREA("1.4.5 oro")

---------------------------------------------------------------------------
-- El banco del juego, de mentira (como en prueba_143_bolsas.lua)
---------------------------------------------------------------------------
local BF = CreateFrame("Frame", "BankFrame", UIParent)
BF:SetSize(386, 430)
BF:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
BF:Hide()
BF.Comprar = CreateFrame("Button", "BankFramePurchaseButton", BF)
BF.Comprar:SetSize(120, 22)
BF.Comprar:SetPoint("BOTTOM", BF, "BOTTOM", 0, 40)

local toques = {}
for _, m in ipairs({ "SetParent", "SetFrameStrata", "SetFrameLevel", "Raise" }) do
  local orig = BF[m]
  rawset(BF, m, function(self, ...)
    local i = debug.getinfo(2, "S")
    local src = (i and i.short_src or "?"):gsub("\\", "/")
    if (src:find("^Alfa") or src:find("/Alfa", 1, true)) and not src:find("tools/banco", 1, true) then toques[#toques + 1] = m end
    if orig then return orig(self, ...) end
  end)
end
local visita = { abierta = false }
local compradas = 2
C_Bank = C_Bank or {}
C_Bank.FetchMaxNumBankTabs = function() return 6 end
C_Bank.FetchNumPurchasedBankTabs = function() return compradas end
C_Bank.FetchNextPurchasableBankTabData = function() return { tabCost = 100000, canAfford = true } end
C_Bank.HasMaxBankTabs = function() return false end
C_Bank.CanPurchaseBankTab = function() return true end
C_Bank.CloseBankFrame = function()
  if not visita.abierta then return end
  visita.abierta = false
  BF:Hide()
  FIRE_EVENT("BANKFRAME_CLOSED")
end
BF:SetScript("OnHide", function() C_Bank.CloseBankFrame() end)
local function abrirBanco()
  toques = {}
  visita.abierta = true
  BF:Show()
  FIRE_EVENT("BANKFRAME_OPENED")
  TIEMPO(1)
end

PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local B = NS_OF("Alfa_Bolsas")
local Co = NS_OF("Alfa_Comercio")
local Ru = NS_OF("Alfa_Rutas")
local Rc = NS_OF("Alfa_Recoleccion")
local Cs = Ru.Conseguir

local avisos = {}
local avisoReal = K.Aviso
K.Aviso = function(o) avisos[#avisos + 1] = o return avisoReal(o) end
local function dicho()
  local t = {}
  for _, o in ipairs(avisos) do t[#t + 1] = tostring(o.titulo or "") .. " " .. tostring(o.texto or "") end
  return table.concat(t, " || ")
end

local function con(t, fn)
  local antes = {}
  for k, v in pairs(t) do antes[k] = { v = rawget(_G, k) } rawset(_G, k, v) end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do rawset(_G, k, a.v) end
  if not ok then error(e, 0) end
end

local function errorCon(texto)
  for _, e in ipairs(N.Errores()) do
    if tostring(e.msg or ""):find(texto, 1, true) then return e end
  end
  return nil
end

local function punto(id)
  for _, p in ipairs(N.PuntosConfirmar()) do if p.id == id then return p end end
  return nil
end

-- La flecha (para ver a dónde manda «Llévame»).
local flechas = {}
A.Nav = A.Nav or {}
local setReal, tripReal = A.Nav.SetTarget, A.Nav.StartTrip
A.Nav.SetTarget = function(mapa, x, y, nombre) flechas[#flechas + 1] = { mapa = mapa, x = x, y = y, nombre = nombre } return { mapa = mapa } end
A.Nav.StartTrip = function() return true end

---------------------------------------------------------------------------
-- 1. Banco: el diagnóstico de una compra bloqueada
---------------------------------------------------------------------------
PASO("1. Si el juego bloquea la casilla del banco, /alfa errores dice qué tenía tocado Alfa", function()
  local R = B.Reemplazo
  local r = B.Datos.Actual()
  r.bancoVisto = time()
  R.Aplicar()
  TIEMPO(1)
  REVISA(BF:GetParent() ~= UIParent, "Alfa no tomó el banco del juego (prueba mal armada)")
  abrirBanco()
  B.Banco.Comprar()
  TIEMPO(1)
  -- El juego culpa a Alfa y bloquea.
  FIRE_EVENT("ADDON_ACTION_BLOCKED", "Alfa_Bolsas", "C_Bank.PurchaseBankTab()")
  TIEMPO(1)
  local e = errorCon("PurchaseBankTab")
  REVISA(e ~= nil, "el bloqueo no quedó en /alfa errores")
  local msg = e and tostring(e.msg) or ""
  REVISA(msg:find("culpa=Alfa_Bolsas", 1, true), "el diagnóstico no dice a quién culpó el juego: " .. msg)
  REVISA(msg:find("alAbrir=oculto", 1, true), "el diagnóstico no dice que BankFrame estaba en el marco oculto al abrir: " .. msg)
  -- (1.5.0: «Comprar» ya no hace aparecer el banco del juego con la visita abierta: su
  -- OnShow quedaba con la mancha de Alfa; ver prueba_150_bolsas_mancha.lua)
  REVISA(msg:find("toques=ninguno", 1, true), "Alfa tocó el banco del juego en la visita: " .. msg)
  REVISA(not msg:find("soltado", 1, true), "«Comprar» soltó el banco del juego con la visita abierta: " .. msg)
  REVISA(type(AlfaBolsas.DiagnosticoBanco) == "function" and AlfaBolsas.DiagnosticoBanco() ~= nil, "AlfaBolsas.DiagnosticoBanco no da el último")
  -- Otro bloqueo en la misma visita no repite la línea.
  FIRE_EVENT("ADDON_ACTION_BLOCKED", "Alfa_Bolsas", "C_Bank.PurchaseBankTab()")
  TIEMPO(1)
  REVISA(e and (tonumber(e.n) or 1) == 1, "el mismo bloqueo se anotó dos veces en la visita")
  REVISA(B.Reemplazo.JuegoPedido(), "ya no ofrece el banco del juego para la siguiente visita")
  REVISA(punto("bolsas.casilla") ~= nil, "falta el punto de /alfa confirmar de la casilla del banco")
  C_Bank.CloseBankFrame()
  TIEMPO(2)
  -- La siguiente visita (la del juego, limpia): si aun así bloquea, el diagnóstico lo dice.
  abrirBanco()
  REVISA(#toques == 0, "Alfa tocó BankFrame en la visita del juego: " .. table.concat(toques, ","))
  FIRE_EVENT("ADDON_ACTION_BLOCKED", "Alfa", "C_Bank.PurchaseBankTab()")
  TIEMPO(1)
  local d = AlfaBolsas.DiagnosticoBanco() or ""
  REVISA(d:find("visita=juego/limpia", 1, true) and d:find("culpa=Alfa", 1, true) and d:find("toques=ninguno", 1, true),
    "el diagnóstico de la visita limpia no lo dice: " .. d)
  C_Bank.CloseBankFrame()
  TIEMPO(2)
end)

---------------------------------------------------------------------------
-- 5. Escala real (Comercio)
---------------------------------------------------------------------------
-- Un marco de mentira con su escala: el juego da GetBottom en sus unidades
-- (pantalla / escala) y GetEffectiveScale.
local function falso(abajo, arriba, izq, der, esc, hijos)
  local f = {}
  function f:GetBottom() return abajo / esc end
  function f:GetTop() return arriba / esc end
  function f:GetLeft() return izq / esc end
  function f:GetRight() return der / esc end
  function f:GetWidth() return (der - izq) / esc end
  function f:GetHeight() return (arriba - abajo) / esc end
  function f:GetEffectiveScale() return esc end
  function f:IsShown() return true end
  function f:GetChildren() return unpack(hijos or {}) end
  function f:GetName() return "Falso" end
  return f
end

PASO("5. Las cuentas de las pestañas usan la escala de verdad (0,8 y 1,2)", function()
  for _, e in ipairs({ { 0.8, 0.64 }, { 1.2, 0.96 }, { 1.2, 1.5 } }) do
    local ui, alfa = e[1], e[2]
    local tab = falso(470, 502, 100, 200, ui)
    local ventana = falso(500, 900, 80, 700, ui, { tab })
    local propio = falso(0, 10, 0, 10, alfa)
    local bajo = Co.BajoPestanas(ventana, nil, nil, propio)
    local esperado = 30 / alfa + 4
    REVISA(math.abs(bajo - esperado) < 0.01, ("escala %.2f/%.2f: bajar %.2f, debía ser %.2f"):format(ui, alfa, bajo, esperado))
    -- Una placa justo debajo (en pantalla, de 440 a 466) no cruza; una de 460 a 480, sí.
    REVISA(not Co.CruzaAlgo(falso(440, 466, 100, 300, alfa), { tab }), "una placa bajo la pestaña dice que la cruza")
    REVISA(Co.CruzaAlgo(falso(460, 480, 100, 300, alfa), { tab }), "una placa encima de la pestaña dice que no la cruza")
  end
end)

local function armarSubasta()
  local AH = rawget(_G, "AuctionHouseFrame") or CreateFrame("Frame", "AuctionHouseFrame", UIParent)
  AH:ClearAllPoints()
  AH:SetSize(800, 538)
  AH:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -104)
  AH:SetFrameStrata("HIGH")
  AH.Tabs = {}
  local prev
  for i, n in ipairs({ "AuctionHouseFrameBuyTab", "AuctionHouseFrameSellTab", "AuctionHouseFrameAuctionsTab" }) do
    local t = rawget(_G, n) or CreateFrame("Button", n, AH)
    t:SetSize(110, 32)
    t:ClearAllPoints()
    if prev then t:SetPoint("LEFT", prev, "RIGHT", 2, 0) else t:SetPoint("TOPLEFT", AH, "BOTTOMLEFT", 20, 2) end
    t:Show()
    AH.Tabs[i] = t
    prev = t
  end
  AH:Show()
  return AH
end
local AHapi = type(rawget(_G, "C_AuctionHouse")) == "table" and rawget(_G, "C_AuctionHouse") or {}
rawset(_G, "C_AuctionHouse", AHapi)
for _, f in ipairs({ "ReplicateItems", "GetNumReplicateItems", "GetReplicateItemInfo" }) do
  if type(rawget(AHapi, f)) ~= "function" then rawset(AHapi, f, function() return 0 end) end
end

PASO("5. Al cambiar la escala se recolocan; si algo cruza una pestaña, se anota con las escalas", function()
  A.Set("comercio.boton", true)
  local AH = armarSubasta()
  FIRE_EVENT("AUCTION_HOUSE_SHOW")
  TIEMPO(1)
  local barra = Co.Barra and Co.Barra()
  REVISA(barra and barra:IsShown(), "la barra de la subasta no salió")
  REVISA(#Co.VigilarEscala() == 0, "la barra ya cruzaba una pestaña al abrir")
  -- Una pestaña cae sobre la barra (como si su escala fuera otra).
  local t = AH.Tabs[3]
  local _, by = barra:GetCenter()
  local tx = select(1, t:GetCenter())
  local bl, bb, bw, bh = barra:GetRect()
  t:ClearAllPoints()
  t:SetPoint("CENTER", UIParent, "BOTTOMLEFT", bl + bw - 60, bb + bh / 2)
  local casos = Co.VigilarEscala()
  REVISA(#casos == 1 and casos[1].donde == "subasta", "no vio que la barra cruza una pestaña")
  REVISA(errorCon("Pestanas.lua: la placa de subasta cruza") ~= nil, "no quedó en /alfa errores")
  REVISA(errorCon("ui=1.00") ~= nil, "el aviso no lleva las escalas")
  FIRE_EVENT("UI_SCALE_CHANGED")
  TIEMPO(1)
  REVISA(#Co.VigilarEscala() == 0, "tras cambiar la escala la barra sigue encima de la pestaña")
  REVISA(punto("comercio.escala") ~= nil, "falta el punto de /alfa confirmar de las escalas")
  FIRE_EVENT("AUCTION_HOUSE_CLOSED")
  AH:Hide()
  TIEMPO(1)
end)

---------------------------------------------------------------------------
-- 11. El precio del comerciante
---------------------------------------------------------------------------
local HILO = 2320
PASO("11. Comercio aprende el precio del comerciante (con lugar, fecha y tope)", function()
  con({
    GetMerchantNumItems = function() return 2 end,
    GetMerchantItemID = function(i) return i == 1 and HILO or 2678 end,
    C_MerchantFrame = { GetItemInfo = function(i) return { price = i == 1 and 10 or 50, stackCount = i == 1 and 1 or 5 } end },
    UnitName = function(u) if u == "npc" then return "Tendera Ruda" end return "Toxic" end,
    GetRealZoneText = function() return "Durotar" end,
  }, function()
    FIRE_EVENT("MERCHANT_SHOW")
    TIEMPO(1)
  end)
  local c, quien, pos = AlfaComercio.Vendedor(HILO)
  REVISA(c == 10, "no aprendió el precio: " .. tostring(c))
  REVISA(quien == "Tendera Ruda (Durotar)", "no sabe quién lo vende: " .. tostring(quien))
  REVISA(type(pos) == "table" and pos.mapa == 1411 and pos.x == 50 and pos.y == 50, "no sabe dónde estaba el comerciante")
  REVISA(AlfaComercio.Vendedor(2678) == 10, "el precio de un paquete de 5 no va por unidad")
  -- Tope: lo más viejo se va.
  local d = Co.Datos()
  local tope = Co.TOPE_COMPRAR
  Co.TOPE_COMPRAR = 4
  for i = 1, 6 do d.comprar[90000 + i] = 5 d.comprarT[90000 + i] = 100 + i end
  local quitados = Co.PodarComprar()
  REVISA(quitados == 4, "la poda quitó " .. tostring(quitados) .. " (debían ser 4)")
  REVISA(d.comprar[HILO] and d.comprar[90006] and not d.comprar[90001], "la poda no quitó lo más viejo primero")
  Co.TOPE_COMPRAR = tope
  for i = 1, 6 do d.comprar[90000 + i], d.comprarT[90000 + i] = nil, nil end
end)

PASO("11. Conseguir compara el comerciante con la subasta y te lleva a quien lo vende", function()
  REVISA(Cs.PrecioComerciante(HILO) == 10, "Conseguir no ve el precio del comerciante")
  local t = Cs.Comparar({ item = HILO, falta = 4, precio = 15 }) or ""
  REVISA(t:find("Con el comerciante", 1, true) and t:find("En la subasta", 1, true), "no compara las dos: " .. t)
  REVISA(t:find("Comprarlo al comerciante te sale más barato", 1, true), "no dice que el comerciante sale más barato: " .. t)
  local t2 = Cs.Comparar({ item = HILO, falta = 4, precio = 5 }) or ""
  REVISA(t2:find("En la subasta te sale más barato", 1, true), "no dice que la subasta sale más barata: " .. t2)
  local precio, donde = Cs.MejorCompra(HILO)
  REVISA(precio == 10 and donde == "comerciante", "lo más barato sin subasta no es el comerciante")
  local tipo, como = Cs.Como(HILO)
  REVISA(tipo == "comprar" and como == "vendedor", "un objeto que viste con un comerciante no sale como «comprar»: " .. tostring(tipo) .. "/" .. tostring(como))
  flechas = {}
  Cs.Ir({ tipo = "comprar", como = "vendedor", item = HILO, falta = 4 })
  REVISA(flechas[1] and flechas[1].mapa == 1411 and flechas[1].nombre == "Tendera Ruda (Durotar)", "«Llévame» no fue al comerciante donde lo compraste")
  local txt = Cs.TextoPaso({ tipo = "comprar", como = "vendedor", item = HILO, falta = 4, pedido = 4, bolsas = 0, banco = 0, otros = 0 })
  REVISA(txt:find("Lo vende Tendera Ruda (Durotar).", 1, true) and txt:find("Con el comerciante", 1, true), "el paso no dice quién lo vende ni cuánto: " .. txt)
end)

---------------------------------------------------------------------------
-- 12. Forjas y yunques
---------------------------------------------------------------------------
local TS = rawget(_G, "C_TradeSkillUI") or {}
rawset(_G, "C_TradeSkillUI", TS)
local reqs = {}
local profes = { [2657] = { profession = 6, professionID = 186 }, [2660] = { profession = 1, professionID = 164 }, [2538] = { profession = 5, professionID = 185 } }
TS.GetProfessionInfoByRecipeID = function(id) return profes[id] or {} end
TS.GetRecipeRequirements = function(id) return reqs[id] or {} end

PASO("12. Alfa aprende la forja al fundir y «A la forja» va a la más cercana", function()
  local Fo = Co.Forjas
  local d = Co.Datos()
  d.forjas = nil
  -- Sin forjas: como antes, al instructor de Minería.
  local txt = Cs.TextoPaso({ tipo = "fundir", item = 2840, falta = 4, pedido = 4, veces = 4, bolsas = 0, banco = 0, otros = 0 })
  REVISA(txt:find("instructor de Minería", 1, true), "sin forjas conocidas no dice lo de siempre: " .. txt)
  reqs[2657] = { { name = "Forja", met = true, type = 0 } }
  FIRE_EVENT("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-1", 2657)
  FIRE_EVENT("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-2", 2657)
  local l = AlfaComercio.Forjas("forja")
  REVISA(#l == 1 and l[1].mapa == 1411 and l[1].veces == 2 and l[1].nombre == "Forja", "no aprendió la forja (o la contó dos veces): " .. #l)
  -- Una receta de cocina o de otro (sin foco) no es una forja; la de alguien más (target) tampoco.
  FIRE_EVENT("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-3", 2538)
  FIRE_EVENT("UNIT_SPELLCAST_SUCCEEDED", "target", "Cast-4", 2657)
  REVISA(#AlfaComercio.Forjas("forja") == 1 and #AlfaComercio.Forjas("yunque") == 0, "aprendió algo que no era una forja")
  -- Herrería: el yunque.
  reqs[2660] = { { name = "Yunque", met = true, type = 0 } }
  FIRE_EVENT("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-5", 2660)
  REVISA(#AlfaComercio.Forjas("yunque") == 1, "no aprendió el yunque")
  local f = AlfaComercio.ForjaCercana("forja")
  REVISA(f and f.mapa == 1411, "no da la forja más cercana")
  txt = Cs.TextoPaso({ tipo = "fundir", item = 2840, falta = 4, pedido = 4, veces = 4, bolsas = 0, banco = 0, otros = 0 })
  REVISA(txt:find("la más cercana está en Durotar", 1, true), "el paso no dice cuál forja: " .. txt) -- (1.5.9: la zona y a cuánto)
  flechas = {}
  Cs.Ir({ tipo = "fundir", item = 2840, falta = 4 })
  REVISA(flechas[1] and flechas[1].mapa == 1411 and flechas[1].nombre == "Forja", "«A la forja» no fue a la forja aprendida")
  flechas = {}
  Cs.Ir({ tipo = "fabricar", item = 2851, falta = 1, oficio = 164 })
  REVISA(flechas[1] and flechas[1].nombre == "Yunque", "«Al yunque» no fue al yunque aprendido")
  -- En combate no se aprende.
  con({ InCombatLockdown = function() return true end }, function()
    REVISA(Fo.Aprender(2660) == nil, "aprendió una forja en combate")
  end)
  REVISA(punto("comercio.forja") ~= nil, "falta el punto de /alfa confirmar de las forjas")
end)

---------------------------------------------------------------------------
-- 13. Tu ritmo real
---------------------------------------------------------------------------
PASO("13. Tu ritmo cuenta solo el tiempo recolectando (no toda la sesión) y va por tipo", function()
  local R = Rc.R
  local P = N.DatosPersonaje(R.ID)
  local antes = P.sesiones
  -- Una sesión vieja: 10 h de juego con 30 nodos (antes: 20 min por nodo).
  P.sesiones = { { inicio = 0, fin = 36000, total = 30, tipos = {}, recursos = {}, objetos = { [2770] = 60 }, zonas = {} } }
  local seg = AlfaRecoleccion.Ritmo()
  REVISA(seg and math.abs(seg - 1200) < 1, "las sesiones viejas ya no cuentan como antes: " .. tostring(seg))
  -- Ahora se recolecta de verdad: una mina por minuto, con una pausa de una hora.
  local reloj = 50000
  local g = Rc.porClave.copper_vein
  P.sesiones = {}
  Rc.R.CerrarSesion()
  con({ time = function() return reloj end }, function()
    for i = 1, 25 do
      reloj = reloj + (i == 13 and 3600 or 60)
      R.Anotar(g, 1411)
    end
  end)
  local s = P.sesiones[#P.sesiones]
  REVISA(s and s.activo and s.activo == 23 * 60 + R.HUECO_MAX, "el tiempo recolectando no salta la pausa: " .. tostring(s and s.activo))
  local sp, por, n, porHora = AlfaRecoleccion.Ritmo("mineria")
  REVISA(sp and math.abs(sp - (23 * 60 + R.HUECO_MAX) / 24) < 0.5, "el ritmo por mina no es el medido: " .. tostring(sp))
  REVISA(porHora and porHora >= 45 and porHora <= 60, "nodos por hora fuera de lo medido: " .. tostring(porHora))
  -- Conseguir lo usa y lo dice.
  local seg2, _, tuyo, ph = Cs.Ritmo("mineria")
  REVISA(tuyo and seg2 == sp and ph == porHora, "Conseguir no usa tu ritmo de minería")
  REVISA(AlfaRecoleccion.TipoDe(2770) == "mineria" and AlfaRecoleccion.TipoDe(2447) == "hierbas", "no sabe de qué nodo sale cada cosa")
  local txt = Cs.TextoPaso({ tipo = "juntar", como = "recoleccion", item = 2770, falta = 20, pedido = 20, bolsas = 0, banco = 0, otros = 0 })
  REVISA(txt:find("a tu ritmo", 1, true) and txt:find("nodos por hora", 1, true), "el paso no dice tu ritmo: " .. txt)
  P.sesiones = antes or {}
  Rc.R.CerrarSesion()
end)

---------------------------------------------------------------------------
-- 14. Recetas que aún no abres
---------------------------------------------------------------------------
local POCION = 929
PASO("14. Lo que no sabe se dice claro, y tu manada te dice qué lleva", function()
  local Rm = Co.RecetasManada
  local d = Co.Datos()
  d.manadaRecetas = nil
  REVISA(AlfaComercio.MaterialesDe(POCION) == nil, "(prueba mal armada) ya sabía la poción")
  local txt = Cs.TextoPaso({ tipo = "conseguir", como = "botin", item = POCION, falta = 5, pedido = 5, bolsas = 0, banco = 0, otros = 0 })
  REVISA(txt:find("pregúntale a tu manada", 1, true), "no dice claro que no sabe qué lleva: " .. txt)
  -- Preguntar.
  local enviados = {}
  local Red = AlfaManada.Red
  local herm, libre = Red.EnviarHermandad, Red.EnviarLibre
  Red.EnviarHermandad = function(clave, tipo, texto) enviados[#enviados + 1] = { "GUILD", tipo, texto } return true end
  Red.EnviarLibre = function(clave, tipo, texto, destino) enviados[#enviados + 1] = { destino, tipo, texto } return true end
  con({ IsInGuild = function() return true end }, function()
    local ok = AlfaComercio.PreguntarMateriales(POCION)
    REVISA(ok, "no preguntó a la manada")
    REVISA(enviados[1] and enviados[1][1] == "GUILD" and enviados[1][2] == "f" and enviados[1][3] == "?|929", "la pregunta no salió por la hermandad")
    local ok2, motivo = AlfaComercio.PreguntarMateriales(POCION)
    REVISA(not ok2 and motivo == "espera", "preguntó dos veces seguidas")
  end)
  con({ IsInGuild = function() return false end }, function()
    local ok3, motivo, texto = AlfaComercio.PreguntarMateriales(858)
    REVISA(not ok3 and motivo == "hermandad" and texto and texto:find("hermandad", 1, true), "sin hermandad no lo dice")
  end)
  -- La respuesta de Beto.
  avisos = {}
  Rm.Oir(nil, "Beto-Reino", { "s", "929", "3447", "1", "2453,1,2450,1,3371,1" })
  local r = AlfaComercio.MaterialesDe(POCION)
  REVISA(r and r.fuente == "manada" and r.quien == "Beto" and #r.reagents == 3, "no guardó lo que dijo la manada")
  REVISA(dicho():find("Beto te dijo qué lleva", 1, true), "no avisó que llegó la respuesta: " .. dicho())
  -- Respuestas raras no se guardan.
  Rm.Oir(nil, "Malo", { "s", "777", "1", "1", "777,1" })
  Rm.Oir(nil, "Malo", { "s", "778", "1", "1", "abc" })
  REVISA(not AlfaComercio.MaterialesDe(777) and not AlfaComercio.MaterialesDe(778), "guardó una respuesta mala")
  -- El plan ya la desarma.
  -- (puente 1.5.0, oleada 3: los datos de Alfa ya traen la receta de la poción; aquí
  -- se prueba lo que Alfa no sabe, como una receta solo de Forever: sin ellos)
  local datosReal = Ru.OficiosGuia.DatosAlfa
  Ru.OficiosGuia.DatosAlfa = function() return nil end
  Cs.Indice(true)
  Ru.OficiosGuia.DatosAlfa = datosReal
  local rc = Cs.Receta(POCION)
  REVISA(rc and rc.fuente == "manada", "Conseguir no usa la receta de la manada")
  local plan = Cs.Armar(POCION, 5)
  local paso
  for _, p in ipairs(plan.pasos) do if p.item == POCION then paso = p end end
  REVISA(paso and paso.tipo == "fabricar", "la poción no sale como «Hacer»")
  local t2 = paso and Cs.TextoPaso(paso) or ""
  REVISA(t2:find("te lo dijo Beto", 1, true), "el paso no dice de dónde salió la receta: " .. t2)
  -- Contestar: tu cuenta sabe la receta de otro objeto (de cualquier personaje).
  d.catalogo = d.catalogo or {}
  d.catalogo[171] = d.catalogo[171] or {}
  d.catalogo[171][3448] = { o = 858, q = 1, r = { 2453, 1, 2452, 1, 3371, 1 } }
  enviados = {}
  Rm.Oir(nil, "Ana-Reino", { "?", "858" })
  REVISA(enviados[1] and enviados[1][1] == "Ana-Reino" and enviados[1][3] == "s|858|3448|1|2453,1,2452,1,3371,1", "no contestó lo que lleva: " .. tostring(enviados[1] and enviados[1][3]))
  Rm.Oir(nil, "Ana-Reino", { "?", "858" })
  REVISA(#enviados == 1, "contestó dos veces seguidas a la misma persona")
  Rm.Oir(nil, "Ana-Reino", { "?", "5555" })
  REVISA(#enviados == 1, "contestó algo que no sabe")
  -- Sin respuesta: lo dice.
  avisos = {}
  con({ IsInGuild = function() return true end }, function()
    NOW = NOW + 400
    AlfaComercio.PreguntarMateriales(4444)
    TIEMPO(25)
  end)
  REVISA(dicho():find("Nadie de tu manada", 1, true), "sin respuesta no dice que nadie la sabe: " .. dicho())
  Red.EnviarHermandad, Red.EnviarLibre = herm, libre
  d.catalogo[171][3448] = nil
  REVISA(punto("comercio.materialesManada") ~= nil, "falta el punto de /alfa confirmar de la manada")
end)

A.Nav.SetTarget, A.Nav.StartTrip = setReal, tripReal

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
