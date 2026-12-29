-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.8 (rendimiento): con el banco abierto, un objeto sin datos no pone a pintar todo sin fin.
--
-- El juego a veces dice que ya tiene un objeto y no da su nombre. Alfa lo pedía en cada pintada, la respuesta vacía mandaba
-- pintar otra vez las bolsas y el banco enteros, y así cinco veces por segundo mientras estuvieran abiertos: de ahí los
-- cuadros de 331 a 709 ms de prueba_190_dia_largo. Aquí, 200 objetos en el banco y 6 de las bolsas sin datos:
--   1. a los pocos segundos de abrir ya nadie pide pintar de nuevo, y el banco se ve entero;
--   2. si los datos llegan después, su flecha de mejora sale (lo que se dejó de pedir no se pierde).
PRUEBA_AREA("1.9.8 abrir el banco")
dofile("tools/banco/equipo177.lua")
dofile("tools/banco/bolsas187.lua")
B187.Llenar({ libres = 3, sinPrecio = 6 })
B187.Banco(200, 3)
local BF = CreateFrame("Frame", "BankFrame", UIParent)
BF:SetSize(386, 430)
BF:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
BF:Hide()
local abierto = false
C_Bank = C_Bank or {}
C_Bank.CloseBankFrame = function()
  if not abierto then return end
  abierto = false
  BF:Hide()
  FIRE_EVENT("BANKFRAME_CLOSED")
end
BF:SetScript("OnHide", function() C_Bank.CloseBankFrame() end)
JUGADOR({ nivel = 37, clase = "WARRIOR", bando = "Horda", raza = "Orc" })
PRUEBA_ENTRAR()
RELOJ_FIEL()
Q177.Nivel(37)
local N = AlfaNucleo
local Bo = NS_OF("Alfa_Bolsas")
local V, B = Bo.Ventana, Bo.Botones
local E = N.Equipo
local avisos, medidas = 0, 0
N.Escuchar("ALFA_EQUIPO", function() avisos = avisos + 1 end)
do
  local medir = B.Medir
  B.Medir = function(...) medidas = medidas + 1 return medir(...) end -- (una por casilla acomodada)
end
local function cuadros(seg) for _ = 1, seg * 20 do CUADRO_JUEGO(1 / 20) end end

PASO("abierto y quieto, no se pinta otra vez", function()
  cuadros(10)
  abierto = true
  BF:Show()
  FIRE_EVENT("BANKFRAME_OPENED")
  cuadros(6)
  V.MostrarBolsas(true) -- (como quien deja las dos ventanas abiertas)
  cuadros(6)
  REVISA(V.BancoVisible() and V.BolsasVisibles(), "no se ven el banco y las bolsas de Alfa")
  local casillas = medidas
  REVISA(casillas >= 200, "no acomodó las casillas del banco: " .. casillas)
  avisos, medidas = 0, 0
  cuadros(10)
  print("PRUEBA: en 10 s con el banco quieto: " .. avisos .. " avisos de equipo y " .. medidas .. " casillas acomodadas (al abrir, " .. casillas .. ")")
  REVISA(avisos <= 1, "el equipo pide pintar " .. avisos .. " veces en 10 s sin que nada cambie")
  REVISA(medidas <= casillas, "se acomodaron " .. medidas .. " casillas en 10 s sin que nada cambie")
end)

PASO("los datos que llegan después sí cuentan", function()
  local id
  for x in pairs(B187.SIN) do if x % 4 == 0 and (not id or x < id) then id = x end end
  REVISA(id and E.Info(id) == nil, "la escena necesita una pieza sin datos")
  avisos = 0
  B187.SIN[id] = nil
  FIRE_EVENT("GET_ITEM_INFO_RECEIVED", id, true)
  cuadros(1)
  REVISA(E.Info(id) ~= nil, "la pieza ya tiene datos y Alfa sigue sin leerla")
  REVISA(avisos >= 1, "llegaron los datos y nadie pide pintar su flecha")
end)

PASO("al final", function()
  C_Bank.CloseBankFrame()
  cuadros(2)
  RATON_LIMPIO("al final")
end)
PRUEBA_FIN()
