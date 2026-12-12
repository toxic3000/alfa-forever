-- Prueba de la 1.5.0: la mancha del juego en las bolsas (bug del juego real).
--
-- Toxic, peleando con los Defias en la Granja de Addle con las bolsas de Alfa
-- abiertas, vio «Alfa_Bolsas se ha bloqueado de una acción disponible solo para
-- la interfaz de usuario de Blizzard» con Desactivar / Ignorar: es
-- ADDON_ACTION_FORBIDDEN. Al usar una poción con clic derecho, el código seguro de
-- Blizzard (ContainerFrameItemButton_OnClick) lee BankFrame:GetActiveBankType()
-- antes de C_Container.UseContainerItem; ese valor lo escribe el OnShow del banco
-- del juego. Si Alfa hizo aparecer el banco del juego (lo cambió de padre con la
-- visita abierta: «Comprar casilla» o «Banco del juego»), su OnShow corrió con la
-- mancha de Alfa_Bolsas, y desde ahí cada clic derecho en un objeto de cualquier
-- bolsa quedaba prohibido hasta /reload. El banco de pruebas trae la mancha
-- (mancha.lua): lo que el juego escribe lleva la de quien lo hizo correr.
--
-- Aquí, el clic derecho en una poción en plena pelea:
--   1. desde las bolsas de Alfa (con el brillo de misión y el candado puestos);
--   2. tras una visita al banco con «Comprar casilla» y con «Banco del juego»;
--   3. desde las bolsas del juego con Alfa cargado (sin reemplazarlas);
--   4. con las del juego abiertas en la pelea (la tecla B) y la pelea que acaba;
--   5. «Abrir bolsas» del Escritorio sin las bolsas de Alfa (antes llamaba
--      ToggleAllBags desde Alfa).
PRUEBA_AREA("1.5.0 bolsas: la mancha del juego")
assert(loadfile("tools/banco/mancha.lua"))()
local Mn = MANCHA

local enPelea = false
InCombatLockdown = function() return enPelea end
local uac = UnitAffectingCombat
UnitAffectingCombat = function(u, ...) if u == "player" then return enPelea end return uac(u, ...) end
local function pelea(si)
  if si then FIRE_EVENT("PLAYER_REGEN_DISABLED") enPelea = true
  else enPelea = false FIRE_EVENT("PLAYER_REGEN_ENABLED") end
end

-- La poción en la mochila (casilla 5).
local POCION = 929
BANCO_BOLSAS[0][5] = { itemID = POCION, stackCount = 3, quality = 1, isLocked = false, iconFileID = 134400,
  hyperlink = "|cffffffff|Hitem:929::::::::|h[Poción de sanación]|h|r" }

-- El banco del juego (C_Bank, como prueba_143_bolsas).
local visita = false
C_Bank = C_Bank or {}
C_Bank.FetchMaxNumBankTabs = function() return 6 end
C_Bank.FetchNumPurchasedBankTabs = function() return 2 end
C_Bank.FetchNextPurchasableBankTabData = function() return { tabCost = 100000, canAfford = true } end
C_Bank.HasMaxBankTabs = function() return false end
C_Bank.CanPurchaseBankTab = function() return true end
C_Bank.CloseBankFrame = function()
  if not visita then return end
  visita = false
  Mn.BankFrame:Hide()
  FIRE_EVENT("BANKFRAME_CLOSED")
end
local function abrirBanco()
  visita = true
  Mn.BankFrame:Show() -- (ShowUIPanel del juego, sin Alfa en la pila)
  FIRE_EVENT("BANKFRAME_OPENED")
  TIEMPO(1)
end
local function cerrarBanco() C_Bank.CloseBankFrame() TIEMPO(2) end

PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local B = NS_OF("Alfa_Bolsas")
local V, R, Bc, D = B.Ventana, B.Reemplazo, B.Banco, B.Datos

local function bombear()
  local w = V.Ventana("bolsas")
  for _ = 1, 120 do
    local fn = w and w:GetScript("OnUpdate")
    if not fn then break end
    fn(w, 0.02)
  end
end
local function vivo(bolsa, casilla)
  local w = V.Ventana("bolsas")
  local fila = w and w.vivos and w.vivos[bolsa]
  return fila and fila[casilla] or nil
end
local function sinProhibir(cuando, n0)
  REVISA(#Mn.prohibidos == n0, cuando .. ": el juego prohibiría usar la poción: " .. tostring(Mn.prohibidos[n0 + 1] and Mn.prohibidos[n0 + 1].por))
end
local function usarPocionAlfa(cuando)
  local n0 = #Mn.prohibidos
  V.MostrarBolsas(true)
  TIEMPO(1)
  bombear()
  local b = vivo(0, 5)
  REVISA(b, cuando .. ": no está la casilla de la poción en las bolsas de Alfa")
  if not b then return end
  pelea(true)
  local r = Mn.ClicDerecho(b)
  pelea(false)
  TIEMPO(1)
  sinProhibir(cuando, n0)
  REVISA(r == "usado", cuando .. ": la poción no se usó: " .. tostring(r))
end

PASO("1. la poción desde las bolsas de Alfa, en plena pelea", function()
  usarPocionAlfa("bolsas de Alfa")
end)

PASO("1b. con el brillo de misión y el candado puestos", function()
  B.Set("brilloMision", true)
  B.Set("candado", true)
  local Cd = B.Candado
  if Cd and Cd.Poner then Cd.Poner(POCION, nil, true) end
  REVISA(not Cd or Cd.Tiene(POCION), "la poción no quedó con candado")
  V.MostrarBolsas(false)
  TIEMPO(1)
  usarPocionAlfa("con brillo y candado")
  if Cd and Cd.Poner then Cd.Poner(POCION, nil, false) end
end)

PASO("2. tras «Comprar casilla» en el banco de Alfa: la poción en pelea", function()
  local r = D.Actual()
  r.bancoVisto = time()
  R.Aplicar()
  TIEMPO(1)
  REVISA(Mn.BankFrame:GetParent() ~= UIParent, "Alfa no tomó el banco del juego (prueba mal armada)")
  abrirBanco()
  REVISA(V.BancoVisible(), "no salió el banco de Alfa")
  Bc.Comprar()
  TIEMPO(1)
  REVISA(visita, "«Comprar casilla» cerró la visita")
  REVISA(R.JuegoPedido(), "«Comprar casilla» no dejó pedido el banco del juego para la próxima visita")
  cerrarBanco()
  V.MostrarBolsas(false)
  usarPocionAlfa("tras «Comprar casilla»")
  REVISA(Mn.Mancha(Mn.BankPanel, "bankType") ~= "Alfa_Bolsas", "el banco del juego quedó con la mancha de Alfa_Bolsas")
  -- La visita siguiente es la del juego (sin Alfa): limpia.
  abrirBanco()
  REVISA(Mn.BankFrame:IsVisible() and not V.BancoVisible(), "la visita pedida no fue la del juego")
  REVISA(Mn.Mancha(Mn.BankPanel, "bankType") == false, "la visita del juego no quedó limpia")
  cerrarBanco()
end)

PASO("2b. tras «Banco del juego» con la visita abierta: la poción en pelea", function()
  R.Aplicar()
  TIEMPO(1)
  abrirBanco()
  REVISA(V.BancoVisible(), "no salió el banco de Alfa")
  R.PedirJuego()
  TIEMPO(1)
  REVISA(R.JuegoPedido(), "«Banco del juego» no lo dejó pedido")
  cerrarBanco()
  V.MostrarBolsas(false)
  usarPocionAlfa("tras «Banco del juego»")
  abrirBanco()
  cerrarBanco()
end)

PASO("3. desde las bolsas del juego con Alfa cargado (sin reemplazarlas)", function()
  local n0 = #Mn.prohibidos
  V.MostrarBolsas(false)
  B.Set("reemplazar", false)
  TIEMPO(1)
  ToggleAllBags() -- (la tecla B: el juego)
  TIEMPO(1)
  REVISA(Mn.ContainerFrame:IsVisible(), "las bolsas del juego no se abrieron")
  pelea(true)
  local r = Mn.ClicDerecho(Mn.botones[5])
  pelea(false)
  sinProhibir("bolsas del juego", n0)
  REVISA(r == "usado", "la poción no se usó desde las bolsas del juego: " .. tostring(r))
  ToggleAllBags()
  B.Set("reemplazar", true)
  TIEMPO(2)
end)

PASO("4. las bolsas del juego en la pelea (B) y la pelea que acaba con ellas abiertas", function()
  -- (1.7.1: solo si el juego protegiera las casillas; si no, en pelea abren las de Alfa: prueba_171_pelea.lua)
  local protegidas = B.Botones.Protegidas
  B.Botones.Protegidas = function() return true end
  local n0 = #Mn.prohibidos
  V.MostrarBolsas(false)
  R.Aplicar()
  TIEMPO(2)
  pelea(true)
  REVISA(R.DelJuegoEnPelea and R.DelJuegoEnPelea(), "en pelea las bolsas del juego no quedaron a la mano")
  ToggleAllBags()
  REVISA(Mn.ContainerFrame:IsVisible(), "la tecla B en pelea no abrió las bolsas del juego")
  REVISA(Mn.ClicDerecho(Mn.botones[5]) == "usado", "la poción no se usó desde las bolsas del juego en pelea")
  pelea(false)
  TIEMPO(3)
  -- Las sigue cerrando el jugador; Alfa nunca las oculta con su código.
  REVISA(Mn.Mancha(Mn.ContainerFrame, "cerrada") ~= "Alfa_Bolsas", "Alfa ocultó las bolsas del juego (su OnHide corrió con la mancha de Alfa)")
  if Mn.ContainerFrame:IsShown() then ToggleAllBags() end
  TIEMPO(3)
  ToggleAllBags()
  REVISA(Mn.ClicDerecho(Mn.botones[5]) == "usado", "tras la pelea, la poción de las bolsas del juego quedó prohibida")
  ToggleAllBags()
  TIEMPO(2)
  sinProhibir("las bolsas del juego tras la pelea", n0)
  B.Botones.Protegidas = protegidas
end)

PASO("5. «Abrir bolsas» del Escritorio sin las bolsas de Alfa", function()
  local n0 = #Mn.prohibidos
  local Pn = rawget(_G, "AlfaEscritorio")
  local abrir = Pn and Pn.AbrirBolsas
  REVISA(type(abrir) == "function", "falta AlfaEscritorio.AbrirBolsas")
  if type(abrir) ~= "function" then return end
  local ab = AlfaBolsas
  AlfaBolsas = nil
  abrir()
  AlfaBolsas = ab
  TIEMPO(1)
  if Mn.ContainerFrame:IsShown() then ToggleAllBags() end
  ToggleAllBags()
  REVISA(Mn.ClicDerecho(Mn.botones[5]) == "usado", "tras «Abrir bolsas» del Escritorio, la poción de las bolsas del juego quedó prohibida")
  ToggleAllBags()
  sinProhibir("Escritorio", n0)
end)

PASO("el ratón sigue siendo del jugador", function() V.MostrarBolsas(false) TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
