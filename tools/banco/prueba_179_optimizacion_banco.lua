-- Prueba de la 1.7.9 (mejora 24): abrir el banco sin trabarse.
--
-- En el juego, abrir el banco dio 35 ms en un oyente de BANKFRAME_OPENED: la ventana del banco de Alfa
-- (Bolsas/Ventana.lua) leía y pintaba todas las casillas en el mismo oyente (su OnShow). Ahora el banco en vivo se
-- lee desde el cuadro siguiente, unos contenedores por cuadro (V.BANCO_POR_CUADRO), y si cierras a medias se corta.
-- Se cuenta cuántas casillas del banco se leen (C_Container.GetContainerItemInfo) en el oyente y en cada cuadro.
PRUEBA_AREA("1.7.9 optimizacion, banco")
for b = 6, 8 do
  BANCO_TAM[b] = 98
  BANCO_BOLSAS[b] = {}
  for s = 1, 98 do
    local id = ({ 2589, 2592, 4306, 2770, 2771, 774 })[(s + b) % 6 + 1]
    BANCO_BOLSAS[b][s] = { itemID = id, stackCount = (s % 20) + 1, quality = 1, isLocked = false, isBound = false,
      iconFileID = 134400, hyperlink = "|cffffffff|Hitem:" .. id .. "::::::::|h[Objeto " .. id .. "]|h|r" }
  end
end
C_Bank = C_Bank or {}
C_Bank.FetchNumPurchasedBankTabs = function() return 3 end
C_Bank.FetchMaxNumBankTabs = function() return 6 end
PRUEBA_ENTRAR()
-- (el banco del juego, de mentira: como en prueba_143_bolsas)
local BF = CreateFrame("Frame", "BankFrame", UIParent)
BF:SetSize(386, 430)
BF:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
BF:Hide()
local abierta = false
C_Bank.CloseBankFrame = function()
  if not abierta then return end
  abierta = false
  BF:Hide()
  FIRE_EVENT("BANKFRAME_CLOSED")
end
BF:SetScript("OnHide", function() C_Bank.CloseBankFrame() end)
TIEMPO(1)
local Bo = NS_OF("Alfa_Bolsas")
local V = Bo.Ventana

local lecturas = 0
local CC = C_Container
local info = CC.GetContainerItemInfo
rawset(CC, "GetContainerItemInfo", function(b, s)
  if b >= 6 and b <= 8 then lecturas = lecturas + 1 end
  return info(b, s)
end)

local function abrir()
  abierta = true
  BF:Show()
  lecturas = 0
  FIRE_EVENT("BANKFRAME_OPENED")
  return lecturas
end
local function cerrar()
  C_Bank.CloseBankFrame()
  if V.BancoVisible() then V.CerrarBanco() end
  TIEMPO(2)
end

-- (la primera visita es la del juego: Alfa toma el banco desde la segunda)
abrir()
cerrar()

PASO("el oyente de BANKFRAME_OPENED no lee el banco lleno de un jalón", function()
  local enOyente = abrir()
  print("PRUEBA: casillas del banco leídas en el oyente: " .. enOyente)
  REVISA(V.BancoVisible(), "no se abrió el banco de Alfa")
  REVISA(enOyente < 98, "el oyente leyó " .. enOyente .. " casillas del banco (tres pestañas llenas: 294, dos lecturas por casilla)")
  local peor, total = 0, enOyente
  for _ = 1, 30 do
    lecturas = 0
    CUADROS_JUEGO(1 / 60, 60)
    if lecturas > peor then peor = lecturas end
    total = total + lecturas
  end
  print(("PRUEBA: después, como mucho %d por cuadro (%d en total)"):format(peor, total))
  REVISA(peor < 2 * 294, "un cuadro leyó todo el banco de un jalón (" .. peor .. " lecturas, dos por casilla)")
  REVISA(total >= 2 * 294, "no se leyó todo el banco: " .. total)
  local f = rawget(_G, "AlfaBolsasBanco")
  REVISA(f and f.colocados and next(f.colocados) ~= nil, "el banco de Alfa no pintó sus casillas")
  cerrar()
end)

PASO("si cierras a medias, se corta", function()
  abrir()
  CUADROS_JUEGO(1 / 60, 60)
  cerrar()
  lecturas = 0
  CUADROS_JUEGO(0.5, 60)
  REVISA(lecturas == 0, "con el banco cerrado se siguieron leyendo " .. lecturas .. " casillas")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(2) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
