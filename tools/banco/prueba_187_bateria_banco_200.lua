-- banco: BANCO_FIEL=1
-- Batería de la 1.8.7 (bolsas): el banco con 200 objetos en tres pestañas y las bolsas llenas a la vez.
--   1. abrir el banco: sin errores, el banco se ve y se pinta entero (cada objeto con su casilla);
--   2. ningún cuadro pasa de su tope (el reloj de la máquina: pilla lo que se desboca) y el evento de abrir tampoco;
--   3. abrir y cerrar el banco 5 veces no deja marcos nuevos tras el segundo ciclo (sin fugas);
--   4. «Tomar todo»/depositar no se dan aquí: solo ver; el banco cerrado no deja la ventana a la vista.
PRUEBA_AREA("1.8.7 bateria banco 200")
dofile("tools/banco/equipo177.lua")
dofile("tools/banco/bolsas187.lua")
B187.Llenar({ libres = 3 })
local puestos = B187.Banco(200, 3)
local creados = 0
do
  local cf = CreateFrame
  CreateFrame = function(...) creados = creados + 1 return cf(...) end
end
-- (el banco del juego, de mentira: como en analisis179_banco)
local BF = CreateFrame("Frame", "BankFrame", UIParent)
BF:SetSize(386, 430)
BF:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
BF:Hide()
local abierta = false
C_Bank = C_Bank or {}
C_Bank.CloseBankFrame = function()
  if not abierta then return end
  abierta = false
  BF:Hide()
  FIRE_EVENT("BANKFRAME_CLOSED")
end
BF:SetScript("OnHide", function() C_Bank.CloseBankFrame() end)
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Bo = NS_OF("Alfa_Bolsas")
local V = Bo.Ventana
local reloj = PERFIL_RELOJ or os.clock
local TOPE_MS, TOPE_EVENTO_MS = 150, 120
local peor, peorEvento = 0, 0
local function cuadros(seg)
  for _ = 1, math.floor(seg * 60) do
    local a = reloj()
    CUADRO_JUEGO(1 / 60)
    peor = math.max(peor, (reloj() - a) * 1000)
  end
end
local function abrir()
  abierta = true
  BF:Show()
  local a = reloj()
  FIRE_EVENT("BANKFRAME_OPENED")
  peorEvento = math.max(peorEvento, (reloj() - a) * 1000)
  cuadros(4)
  TIEMPO(2)
end
local function cerrar()
  C_Bank.CloseBankFrame()
  if V.BancoVisible() then V.CerrarBanco() end
  cuadros(1)
end

PASO("1. abrir el banco con 200 objetos", function()
  cuadros(10)
  REVISA(puestos == 200, "la escena no puso 200 objetos: " .. tostring(puestos))
  abrir()
  REVISA(V.BancoVisible(), "el banco de Alfa no se ve")
  local f = V.Ventana("banco")
  local pintadas = 0
  local function contar(fr, hondo)
    if hondo > 6 then return end
    for _, h in ipairs({ fr:GetChildren() }) do
      if h.IsShown and h:IsShown() then
        if h.GetObjectType and h:GetObjectType() == "ItemButton" and h:GetWidth() >= 20 and h:GetWidth() <= 60 then pintadas = pintadas + 1 end
        contar(h, hondo + 1)
      end
    end
  end
  contar(f, 0)
  print("BANCO casillas a la vista: " .. pintadas)
  REVISA(pintadas >= 200, "el banco pinta " .. pintadas .. " casillas de 200 objetos")
end)

PASO("2. ningún cuadro pasa de su tope", function()
  print(string.format("BANCO el evento de abrir %.0f ms (tope %d); el cuadro más largo %.0f ms (tope %d)", peorEvento, TOPE_EVENTO_MS, peor, TOPE_MS))
  REVISA(peorEvento <= TOPE_EVENTO_MS, string.format("abrir el banco gastó %.0f ms de un jalón (tope %d)", peorEvento, TOPE_EVENTO_MS))
  REVISA(peor <= TOPE_MS, string.format("un cuadro del banco pasó de %d ms: %.0f", TOPE_MS, peor))
end)

PASO("3. abrir y cerrar 5 veces no deja marcos nuevos", function()
  local por = {}
  cerrar()
  for ciclo = 1, 5 do
    local c0 = creados
    abrir()
    cerrar()
    por[ciclo] = creados - c0
  end
  print("BANCO marcos nuevos por ciclo " .. table.concat(por, ","))
  for ciclo = 3, 5 do REVISA(por[ciclo] == 0, "el ciclo " .. ciclo .. " creó " .. por[ciclo] .. " marcos (fuga)") end
  REVISA(not V.BancoVisible(), "con el banco cerrado, la ventana sigue a la vista")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
