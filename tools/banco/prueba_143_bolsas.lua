-- Prueba de la 1.4.3: Bolsas.
--
-- Bug de Toxic en el juego real (el más importante de la versión): «Cuando
-- quieres comprar una casilla en el banco, se solapan las pestañas y no puedes
-- comprarla. Literalmente tienes que quitar el add-on para poder comprar la
-- casilla del banco y luego volverlo a activar.»
--   * con «Comprar» de Alfa, la ventana de banco de Alfa (estrato HIGH, en el
--     mismo lugar) se quedaba encima del banco del juego: sus pestañas y su
--     botón de compra, tapados;
--   * C_Bank.PurchaseBankTab es restringida: si el banco del juego llega tocado
--     por Alfa (lo metió en un marco oculto antes de abrirlo), el juego puede
--     bloquear la compra (ADDON_ACTION_BLOCKED) y Alfa no ofrecía nada.
-- Aquí el banco del juego es de mentira (BankFrame con su botón de comprar y
-- sus pestañas, C_Bank): la compra se bloquea si BankFrame no estaba con su
-- padre de siempre al abrir la visita o Alfa lo tocó durante ella.
-- Y las mejoras: 52 (bolsas por uso), 53 (el banco de todos tus personajes,
-- buscable), AlfaBolsas.EnBanco (para Rutas, 34) y la poda de personajes
-- viejos (13).
PRUEBA_AREA("1.4.3 bolsas")

---------------------------------------------------------------------------
-- El banco del juego, de mentira
---------------------------------------------------------------------------

local BF = CreateFrame("Frame", "BankFrame", UIParent)
BF:SetSize(386, 430)
BF:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
BF:SetFrameStrata("MEDIUM")
BF:Hide()
BF.Comprar = CreateFrame("Button", "BankFramePurchaseButton", BF)
BF.Comprar:SetSize(120, 22)
BF.Comprar:SetPoint("BOTTOM", BF, "BOTTOM", 0, 40)
BF.Tab1 = CreateFrame("Button", "BankFrameTab1", BF)
BF.Tab1:SetSize(80, 30)
BF.Tab1:SetPoint("TOPLEFT", BF, "BOTTOMLEFT", 10, 4)
BF.Tab2 = CreateFrame("Button", "BankFrameTab2", BF)
BF.Tab2:SetSize(80, 30)
BF.Tab2:SetPoint("LEFT", BF.Tab1, "RIGHT", 4, 0)

-- Lo que Alfa le hace a BankFrame (desde un archivo de Alfa).
local toques = {}
for _, m in ipairs({ "SetParent", "SetFrameStrata", "SetFrameLevel", "SetPoint", "ClearAllPoints", "SetAlpha", "SetScale", "EnableMouse", "Hide", "Show" }) do
  local orig = BF[m]
  rawset(BF, m, function(self, ...)
    local i = debug.getinfo(2, "S")
    local src = (i and i.short_src or "?"):gsub("\\", "/")
    if (src:find("^Alfa") or src:find("/Alfa", 1, true)) and not src:find("tools/banco", 1, true) then toques[#toques + 1] = m end
    return orig(self, ...)
  end)
end

local visita = { abierta = false, contaminada = false }
local compradas, maximo = 2, 6
local bloqueos, compras = 0, 0
C_Bank = C_Bank or {}
C_Bank.FetchMaxNumBankTabs = function() return maximo end
C_Bank.FetchNumPurchasedBankTabs = function() return compradas end
C_Bank.FetchNextPurchasableBankTabData = function() return { tabCost = 100000, canAfford = true } end
C_Bank.HasMaxBankTabs = function() return compradas >= maximo end
C_Bank.CanPurchaseBankTab = function() return compradas < maximo end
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
  -- Tocado de antes: no está con su padre de siempre al abrir.
  visita.contaminada = BF:GetParent() ~= UIParent
  BF:Show() -- (ShowUIPanel del juego)
  FIRE_EVENT("BANKFRAME_OPENED")
  TIEMPO(1)
end
local function cerrarBanco()
  C_Bank.CloseBankFrame()
  TIEMPO(2)
end

-- ¿Qué toma el clic en el centro de un marco del juego?
local function arriba(f)
  local x, y = f:GetCenter()
  return RATON_ARRIBA(x, y, "clic")
end

-- El jugador pulsa el botón de comprar del banco del juego.
local function pulsarComprar()
  if not (BF:IsVisible() and visita.abierta) then return "no se ve" end
  if arriba(BF.Comprar) ~= BF.Comprar then return "tapado" end
  if visita.contaminada or #toques > 0 then
    bloqueos = bloqueos + 1
    FIRE_EVENT("ADDON_ACTION_BLOCKED", "Alfa_Bolsas", "C_Bank.PurchaseBankTab()")
    TIEMPO(1)
    return "bloqueado"
  end
  compradas = compradas + 1
  compras = compras + 1
  FIRE_EVENT("BANK_TABS_CHANGED", 0)
  TIEMPO(1)
  return "comprado"
end

---------------------------------------------------------------------------

PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local B = NS_OF("Alfa_Bolsas")
local D, V, R, Bc = B.Datos, B.Ventana, B.Reemplazo, B.Banco

local avisos, impresos = {}, {}
local avisoReal = K.Aviso
K.Aviso = function(o) avisos[#avisos + 1] = o return {} end
local imprimirReal = N.Imprimir
N.Imprimir = function(...) impresos[#impresos + 1] = table.concat({ tostringall and tostringall(...) or tostring((...)) }, " ") end
local function todoLoDicho()
  local t = {}
  for _, o in ipairs(avisos) do t[#t + 1] = tostring(o.titulo or "") .. " " .. tostring(o.texto or "") end
  for _, s in ipairs(impresos) do t[#t + 1] = s end
  return table.concat(t, " || ")
end
local function limpiar() avisos, impresos = {}, {} end

-- ¿Algún marco de Alfa a la vista cae encima del banco del juego?
local function alfaEncima()
  local l, b, w, h = BF:GetRect()
  local out = {}
  for _, f in ipairs(ALL_FRAMES()) do
    if RATON_DE_ALFA(f) and f:IsVisible() and f:IsMouseEnabled() and RATON_ALFA(f) > 0.05 then
      local fl, fb, fw, fh = f:GetRect()
      if fw > 0 and fh > 0 and fl < l + w and fl + fw > l and fb < b + h and fb + fh > b then
        local x, n = f, nil
        for _ = 1, 10 do if not x then break end n = n or x:GetName() x = rawget(x, "_parent") end
        out[#out + 1] = tostring(n or "?")
      end
    end
  end
  return out
end

PASO("el banco de Alfa toma el lugar del de Blizzard", function()
  local r = D.Actual()
  r.bancoVisto = time()
  R.Aplicar()
  TIEMPO(1)
  REVISA(BF:GetParent() ~= UIParent, "Alfa no tomó el banco del juego (prueba mal armada)")
  abrirBanco()
  REVISA(V.BancoVisible(), "no salió el banco de Alfa")
end)

-- 1.5.0 (bug del juego real, «Alfa_Bolsas se ha bloqueado de una acción...»): antes
-- «Comprar» hacía aparecer el banco del juego con la visita abierta (lo cambiaba de
-- padre) y su OnShow corría con la mancha de Alfa: la compra quedaba bloqueada y
-- usar una poción, prohibido (prueba_150_bolsas_mancha.lua). Ahora Alfa no lo toca:
-- la casilla se compra en la visita siguiente, la del juego.
PASO("«Comprar» con el banco de Alfa abierto: no toca el banco del juego y pide la visita del juego", function()
  limpiar()
  local n = #toques
  Bc.Comprar()
  TIEMPO(1)
  REVISA(visita.abierta, "comprar cerró la visita al banco")
  REVISA(#toques == n, "Alfa tocó el banco del juego con la visita abierta: " .. table.concat(toques, ", ", n + 1))
  REVISA(BF:GetParent() ~= UIParent, "Alfa hizo aparecer el banco del juego con la visita abierta")
  local dicho = todoLoDicho()
  REVISA(dicho:find("vuelve a hablar con el banquero", 1, true), "no dijo que volviera con el banquero: " .. dicho)
  REVISA(type(R.JuegoPedido) == "function" and R.JuegoPedido(), "la siguiente visita no quedó con el banco del juego")
end)

PASO("Bug de Toxic: si el juego bloquea la compra, Alfa ofrece el banco del juego sin Alfa", function()
  R.UsarJuego(false)
  limpiar()
  FIRE_EVENT("ADDON_ACTION_BLOCKED", "Alfa_Bolsas", "C_Bank.PurchaseBankTab()")
  TIEMPO(1)
  local dicho = todoLoDicho()
  REVISA(dicho:find("vuelve a hablar con el banquero", 1, true), "no ofreció volver con el banquero: " .. dicho)
  REVISA(type(R.JuegoPedido) == "function" and R.JuegoPedido(), "la siguiente visita no quedó con el banco del juego")
end)

PASO("la siguiente visita: el banco del juego sin ningún toque de Alfa, y la compra pasa", function()
  cerrarBanco()
  REVISA(BF:GetParent() == UIParent, "con el banco cerrado, BankFrame no volvió a su padre")
  limpiar()
  abrirBanco()
  REVISA(not visita.contaminada, "la visita empezó con BankFrame tocado")
  REVISA(#toques == 0, "Alfa tocó BankFrame en la visita sin Alfa: " .. table.concat(toques, ", "))
  REVISA(not V.BancoVisible(), "salió el banco de Alfa en la visita del juego")
  REVISA(#alfaEncima() == 0, "marcos de Alfa encima del banco del juego: " .. table.concat(alfaEncima(), ", "))
  local que = pulsarComprar()
  REVISA(que == "comprado", "la compra no pasó: " .. tostring(que))
  local dicho = todoLoDicho()
  REVISA(dicho:find("Casilla comprada", 1, true), "no avisó la casilla comprada: " .. dicho)
  cerrarBanco()
  REVISA(not R.JuegoPedido(), "el banco del juego se quedó pedido después de comprar")
  REVISA(BF:GetParent() ~= UIParent, "después de comprar, Alfa no volvió a tomar el banco")
  abrirBanco()
  REVISA(V.BancoVisible(), "la visita de después no volvió al banco de Alfa")
  cerrarBanco()
end)

PASO("«Usar el banco del juego»: el botón de la ventana y /alfa banco juego", function()
  -- Desde la ventana de banco de Alfa, con el banquero.
  abrirBanco()
  local f = V.Ventana("banco")
  REVISA(f.BancoJuego and f.BancoJuego:IsShown(), "la ventana de banco de Alfa no tiene el botón «Banco del juego»")
  limpiar()
  if f.BancoJuego then
    local fn = f.BancoJuego:GetScript("OnClick")
    if fn then fn(f.BancoJuego, "LeftButton") end
  end
  TIEMPO(1)
  -- (1.5.0: con la visita abierta no hace aparecer el banco del juego: lo deja pedido)
  REVISA(visita.abierta and BF:GetParent() ~= UIParent, "el botón hizo aparecer el banco del juego con la visita abierta")
  REVISA(R.JuegoPedido(), "el botón no pidió el banco del juego para la próxima visita")
  REVISA(todoLoDicho():find("vuelve a hablar con el banquero", 1, true), "el botón no dijo que volviera con el banquero: " .. todoLoDicho())
  cerrarBanco()
  -- Sin compra: se usa una vez y vuelve solo.
  abrirBanco()
  REVISA(#toques == 0 and not V.BancoVisible(), "la visita pedida no fue la del juego")
  cerrarBanco()
  REVISA(not R.JuegoPedido(), "el pedido no se gastó con la visita")
  -- Por comando.
  limpiar()
  A.RunCommand("banco juego")
  REVISA(R.JuegoPedido(), "/alfa banco juego no pidió el banco del juego")
  REVISA(todoLoDicho():find("banco del juego", 1, true), "/alfa banco juego no dijo nada: " .. todoLoDicho())
  cerrarBanco()
  abrirBanco()
  REVISA(#toques == 0 and not V.BancoVisible(), "/alfa banco juego: la visita no fue la del juego")
  cerrarBanco()
end)

PASO("las bolsas de Alfa se apartan del banco del juego", function()
  R.UsarJuego(true)
  cerrarBanco()
  -- Las bolsas, movidas encima del lugar del banco.
  local f = V.Ventana("bolsas")
  D.Raiz().ui.posBolsas = { x = -(1920 - 380), y = 500 }
  V.MostrarBolsas(false)
  V.Colocar(f)
  abrirBanco()
  V.MostrarBolsas(true)
  TIEMPO(1)
  REVISA(#alfaEncima() == 0, "las bolsas de Alfa quedaron encima del banco del juego: " .. table.concat(alfaEncima(), ", "))
  cerrarBanco()
  V.MostrarBolsas(false)
  D.Raiz().ui.posBolsas = nil
  V.Colocar(f)
end)

PASO("con un banco de Alfa abierto de otro personaje, cerrar no cierra la visita del juego", function()
  R.UsarJuego(true)
  abrirBanco()
  V.MostrarBanco(nil)
  TIEMPO(1)
  REVISA(#alfaEncima() == 0, "el banco de Alfa salió encima del banco del juego: " .. table.concat(alfaEncima(), ", "))
  V.CerrarBanco()
  REVISA(visita.abierta, "cerrar la ventana de Alfa cerró la visita del banco del juego")
  cerrarBanco()
end)

---------------------------------------------------------------------------
-- 52: bolsas por uso
---------------------------------------------------------------------------

PASO("52: la vista por uso (misión, oficio, vender, equipar)", function()
  local U = B.Uso
  REVISA(U and U.De, "no hay Uso.lua")
  if not (U and U.De) then return end
  local O = B.Objetos
  local function de(rec, e) return U.De({ rec = rec, e = e, cat = O.Categoria(rec, e, 0) }) end
  REVISA(de({ i = 1, q = 1, mision = true }, { clase = 12 }) == "mision", "un objeto de misión no va «para misión»")
  REVISA(de({ i = 2, q = 1 }, { clase = 7, subclase = 5 }) == "oficio", "el lino no va «para oficio»")
  REVISA(de({ i = 3, q = 0 }, { clase = 15, subclase = 0 }) == "vender", "la chatarra no va «para vender»")
  REVISA(de({ i = 4, q = 2 }, { clase = 4, subclase = 1, ranura = "INVTYPE_HEAD" }) == "equipar", "un yelmo no va «para equipar»")
  REVISA(B.VISTAS and B.VISTAS.uso, "la vista «uso» no está entre las vistas")
  N.Set("bolsas", "vista", "uso")
  V.MostrarBolsas(true)
  local f = V.Ventana("bolsas")
  for _ = 1, 60 do local fn = f:GetScript("OnUpdate") if not fn then break end fn(f, 0.02) end
  REVISA(f.Vistas.uso, "la cabecera no tiene el botón de la vista por uso")
  V.MostrarBolsas(false)
  N.Set("bolsas", "vista", "categorias")
end)

---------------------------------------------------------------------------
-- 53 y la API para Rutas: el banco de todos tus personajes
---------------------------------------------------------------------------

local function enlace(id, nombre) return "|cffffffff|Hitem:" .. id .. "::::::::|h[" .. nombre .. "]|h|r" end

PASO("53 y 34: AlfaBolsas.EnBanco y buscar en los bancos de todos", function()
  local yo = D.Actual()
  yo.banco = { [6] = { n = 28, [1] = { i = 2589, c = 7, l = enlace(2589, "Lino"), q = 1 } } }
  yo.v = (yo.v or 0) + 1
  D.Raiz().personajes["Brisa-Reino"] = { nombre = "Brisa", reino = "Reino", faccion = yo.faccion, visto = time() - 86400, v = 1,
    bolsas = { [0] = { n = 16, [1] = { i = 2589, c = 4, l = enlace(2589, "Lino"), q = 1 } } },
    banco = { [6] = { n = 28, [2] = { i = 2589, c = 5, l = enlace(2589, "Lino"), q = 1 } } } }
  REVISA(type(AlfaBolsas.EnBanco) == "function", "no hay AlfaBolsas.EnBanco")
  if type(AlfaBolsas.EnBanco) ~= "function" then return end
  local n, quien = AlfaBolsas.EnBanco(2589)
  REVISA(n == 12, "EnBanco no suma los bancos (7 + 5): " .. tostring(n))
  REVISA(type(quien) == "table" and quien.Brisa == 5, "EnBanco no dice cuánto tiene Brisa en su banco")
  local mio = quien and (quien[yo.nombre] or 0)
  REVISA(mio == 7, "EnBanco no dice lo de tu banco: " .. tostring(mio))
  REVISA(AlfaBolsas.EnBanco(99999) == 0, "un objeto que nadie tiene no da 0")
  -- solo bancos
  local res = B.Todos.Buscar("lino", { donde = "banco" })
  REVISA(#res == 1 and res[1].total == 12, "buscar en los bancos cuenta lo de las bolsas: " .. tostring(res[1] and res[1].total))
  limpiar()
  A.RunCommand("banco lino")
  REVISA(todoLoDicho():find("Brisa", 1, true), "/alfa banco lino no dice quién lo tiene: " .. todoLoDicho())
end)

---------------------------------------------------------------------------
-- 13: poda de personajes viejos
---------------------------------------------------------------------------

PASO("13: se olvidan los personajes que no entran hace más de un año (nunca el actual)", function()
  REVISA(type(D.Podar) == "function", "no hay D.Podar")
  if type(D.Podar) ~= "function" then return end
  local p = D.Raiz().personajes
  p["Viejo-Reino"] = { nombre = "Viejo", visto = time() - 400 * 86400 }
  p["Reciente-Reino"] = { nombre = "Reciente", visto = time() - 30 * 86400 }
  D.Actual().visto = time() - 900 * 86400 -- (aunque el actual se vea viejo)
  local n = D.Podar()
  REVISA(n == 1 and p["Viejo-Reino"] == nil, "no olvidó al personaje de hace 400 días")
  REVISA(p["Reciente-Reino"] ~= nil, "olvidó a uno de hace 30 días")
  REVISA(D.Actual() and p[D.Clave()] ~= nil, "olvidó al personaje actual")
  -- tope de personajes
  for i = 1, 80 do p["Alt" .. i .. "-Reino"] = { nombre = "Alt" .. i, visto = time() - i * 3600 } end
  D.Podar()
  local cuantos = 0
  for _ in pairs(p) do cuantos = cuantos + 1 end
  REVISA(cuantos <= D.TOPE_PERSONAJES, "pasa del tope de personajes: " .. cuantos)
  REVISA(p[D.Clave()] ~= nil and p["Alt1-Reino"] ~= nil and p["Alt80-Reino"] == nil, "el tope no quitó a los más viejos")
  D.Actual().visto = time()
end)

K.Aviso = avisoReal
N.Imprimir = imprimirReal

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() V.MostrarBolsas(false) V.CerrarBanco() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
