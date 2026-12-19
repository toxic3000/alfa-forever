-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.0 (manual y pulido, mejoras 4 a 6): lo pendiente de las versiones de antes.
--   a. revisar.py avisaba de «reinicia el juego o usa /reload» en `/alfa update` (Nucleo/Comandos.lua): un texto técnico.
--      KPI: avisos de texto técnico 1 -> 0.
--   b. BANKFRAME_OPENED gastaba 45 ms (35 ms en tu juego): armaba la ventana del banco Y la de bolsas en el mismo evento, y el
--      acomodo de 294 casillas se rehacía en cada cuadro de la creación (8 cuadros de 55 a 68 ms). Ahora las bolsas se arman
--      un cuadro después (y se muestran en otro), y la ventana se acomoda una sola vez, por partes (N.EnPedazos).
--      KPI (PC x2): el evento de abrir el banco 49 -> 23 ms; el cuadro más largo 68 -> 38 ms.
--   c. La primera apertura de la ventana de bolsas gastaba 44 ms de golpe en OnShow (acomodar). Ahora se arma desde el cuadro
--      siguiente, acomodada por partes y pintada de a 16.
--      KPI (PC x2): la llamada 44 -> 3 ms; el cuadro más largo 44 -> 26 ms.
--   Sin ocultar nunca `AlfaBolsasBanco` en vivo (el banco se cierra solo con V.CerrarBanco).
PRUEBA_AREA("1.9.0 pulido: banco, bolsas y /alfa update")
BANCO_MOMENTOS = true
dofile("tools/banco/lento.lua")
dofile("tools/banco/equipo177.lua")
dofile("tools/banco/bolsas187.lua")
B187.Llenar({ libres = 3 })
local puestos = B187.Banco(200, 3)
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
JUGADOR_TOXIC()
LENTO.Instalar()
LENTO.Reiniciar()
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local V = NS_OF("Alfa_Bolsas").Ventana
CUADROS_JUEGO(10, 60)
local F = LENTO.factor / 2 -- los topes son para una PC x2

PASO("1. La primera apertura de las bolsas: sin el golpe de golpe", function()
  LENTO.Reiniciar() LENTO.Etiquetar("bolsas")
  local llamada = LENTO.Medir(function() V.MostrarBolsas(true) end)
  CUADROS_JUEGO(6, 60)
  local peor = math.max(llamada, (LENTO.Peor(0)))
  print(string.format("MEDIDA PULIDO bolsas: la llamada %.1f ms; el cuadro más largo %.1f ms", llamada, (LENTO.Peor(0))))
  REVISA(llamada <= 12 * F, string.format("abrir las bolsas gastó %.0f ms de golpe en OnShow (tope %d)", llamada, 12 * F))
  REVISA(peor <= 34 * F, string.format("la primera apertura tuvo un cuadro de %.0f ms (tope %d)", peor, 34 * F))
  -- y quedaron pintadas todas (nada se perdió por hacerlo por partes)
  local f = V.Ventana("bolsas")
  REVISA(f.colocados ~= nil and f.armando == nil or (f.armando and f.armando.acabado), "el acomodo por partes no terminó")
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
  print("MEDIDA PULIDO bolsas a la vista:", pintadas)
  REVISA(pintadas >= 77, "las bolsas pintan " .. pintadas .. " casillas de 77 objetos")
  V.MostrarBolsas(false)
  CUADROS_JUEGO(2, 60)
end)

PASO("2. Abrir el banco: el evento y el cuadro más largo bajan; las bolsas siguen al banco", function()
  LENTO.Reiniciar() LENTO.Etiquetar("banco")
  abierta = true
  BF:Show()
  FIRE_EVENT("BANKFRAME_OPENED")
  local evento = LENTO.PeorEvento["BANKFRAME_OPENED"] or 0
  CUADROS_JUEGO(8, 60)
  TIEMPO(2)
  local peor = (LENTO.Peor(0))
  print(string.format("MEDIDA PULIDO banco: el evento %.1f ms; el cuadro más largo %.1f ms", evento, peor))
  REVISA(evento <= 33 * F, string.format("BANKFRAME_OPENED gastó %.0f ms (tope %d)", evento, 33 * F))
  REVISA(peor <= 52 * F, string.format("abrir el banco tuvo un cuadro de %.0f ms (tope %d)", peor, 52 * F))
  REVISA(V.BancoVisible(), "el banco de Alfa no se ve")
  REVISA(V.BolsasVisibles(), "las bolsas no se abrieron junto al banco")
  local f = V.Ventana("banco")
  REVISA(f.colocados ~= nil, "el banco no se acomodó")
end)

PASO("3. Cerrar el banco cierra las bolsas que abrió; lo hace V.CerrarBanco, no un Hide en vivo", function()
  C_Bank.CloseBankFrame()
  if V.BancoVisible() then V.CerrarBanco() end
  CUADROS_JUEGO(3, 60)
  REVISA(not V.BancoVisible(), "con el banco cerrado, la ventana sigue a la vista")
  REVISA(not V.BolsasVisibles(), "las bolsas que abrió el banco siguen abiertas")
end)

PASO("4. Si el banco se cierra antes del cuadro siguiente, las bolsas no se abren solas", function()
  abierta = true
  BF:Show()
  FIRE_EVENT("BANKFRAME_OPENED")
  C_Bank.CloseBankFrame()
  if V.BancoVisible() then V.CerrarBanco() end
  CUADROS_JUEGO(8, 60)
  TIEMPO(2)
  REVISA(not V.BolsasVisibles(), "las bolsas se abrieron aunque el banco ya se había cerrado")
end)

PASO("5. Con una pelea en medio, el acomodo por partes termina antes del candado", function()
  -- una ventana de bolsas a medio acomodar y empieza la pelea: todo queda acomodado y sin errores
  local antes = #ERRORS
  V.MostrarBolsas(true)
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  CUADROS_JUEGO(3, 60)
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  CUADROS_JUEGO(6, 60)
  local f = V.Ventana("bolsas")
  REVISA(not (f.armando and not f.armando.acabado), "el acomodo quedó a medias tras la pelea")
  REVISA(#ERRORS == antes, "la pelea en plena apertura dio " .. (#ERRORS - antes) .. " errores")
  V.MostrarBolsas(false)
end)

PASO("6. /alfa update ya no habla de /reload (texto técnico)", function()
  local M = rawget(_G, "AlfaManada")
  REVISA(type(M) == "table", "no hay AlfaManada")
  local vieja = M.VersionNueva
  M.VersionNueva = function() return "9.9.9" end
  local dicho = {}
  local imprimir = N.Imprimir
  N.Imprimir = function(t, ...) dicho[#dicho + 1] = tostring(t) end
  N.CorrerComando("update")
  N.Imprimir = imprimir
  M.VersionNueva = vieja
  local todo = table.concat(dicho, " ")
  REVISA(todo:find("9.9.9", 1, true), "no dice la versión nueva: " .. todo)
  REVISA(not todo:find("/reload", 1, true), "sigue hablando de /reload: " .. todo)
  REVISA(todo:find("reinicia el juego", 1, true), "ya no dice que reinicies el juego: " .. todo)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
