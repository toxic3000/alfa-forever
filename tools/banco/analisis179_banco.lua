-- Análisis de la 1.7.9 (mejora 24): abrir el banco lleno, con el reloj de la máquina.
-- En el juego: «BANKFRAME_OPENED #8» de 35 ms. Aquí: el banco con dos pestañas llenas (98 casillas cada una), cada
-- oyente de BANKFRAME_OPENED que pasa de 6 ms (B.AlLento) y lo que tarda cada cuadro hasta que se termina de pintar.
local reloj = PERFIL_RELOJ or os.clock
debugprofilestop = function() return reloj() * 1000 end
local PESTANAS = tonumber(os.getenv and os.getenv("BANCO_PESTANAS") or "") or 2
for b = 6, 5 + PESTANAS do
  BANCO_TAM[b] = 98
  BANCO_BOLSAS[b] = {}
  for s = 1, 98 do
    local id = ({ 2589, 2592, 4306, 2770, 2771, 774, 818, 1210, 2447, 765, 785, 2449 })[(s + b) % 12 + 1]
    BANCO_BOLSAS[b][s] = { itemID = id, stackCount = (s % 20) + 1, quality = 1, isLocked = false, isBound = false,
      iconFileID = 134400, hyperlink = "|cffffffff|Hitem:" .. id .. "::::::::|h[Objeto " .. id .. "]|h|r" }
  end
end
C_Bank = C_Bank or {}
C_Bank.FetchNumPurchasedBankTabs = function() return PESTANAS end
C_Bank.FetchMaxNumBankTabs = function() return 6 end
PRUEBA_ENTRAR()
local N = AlfaNucleo
local B = N.Base
local lentos = {}
local alLento = B.AlLento
B.AlLento = function(ev, i, ms)
  lentos[#lentos + 1] = ("%s #%s %.1f ms"):format(tostring(ev), tostring(i), ms)
  if alLento then return alLento(ev, i, ms) end
end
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
local partes = {}
local function medir(t, k, nombre)
  local f = t[k]
  t[k] = function(...)
    local a = reloj()
    local r1, r2, r3 = f(...)
    partes[#partes + 1] = ("%s %.1f"):format(nombre, (reloj() - a) * 1000)
    return r1, r2, r3
  end
end
medir(Bo.Datos, "TodoElBanco", "D.TodoElBanco")
medir(V, "MostrarBanco", "V.MostrarBanco")
medir(V, "MostrarBolsas", "V.MostrarBolsas")
local function abrir()
  lentos = {}
  partes = {}
  abierta = true
  BF:Show()
  local t0 = reloj()
  FIRE_EVENT("BANKFRAME_OPENED")
  local t1 = reloj()
  local cuadros, peor = {}, 0
  for i = 1, 40 do
    local a = reloj()
    CUADROS_JUEGO(1 / 60, 60)
    local d = (reloj() - a) * 1000
    cuadros[#cuadros + 1] = ("%.1f"):format(d)
    if d > peor then peor = d end
  end
  print(("BANCO evento %.1f ms; cuadros: %s"):format((t1 - t0) * 1000, table.concat(cuadros, " ", 1, 12)))
  print(("BANCO peor cuadro %.1f ms; visible %s"):format(peor, tostring(V.BancoVisible())))
  for _, l in ipairs(lentos) do print("BANCO lento " .. l) end
  print("BANCO partes: " .. table.concat(partes, "; "))
  partes = {}
end
for _ = 1, 3 do
  abrir()
  C_Bank.CloseBankFrame()
  if V.BancoVisible() then V.CerrarBanco() end
  TIEMPO(2)
end
PRUEBA_FIN()
