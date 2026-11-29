-- Prueba de la 1.5.0, oleada 3 (B6): Alfa con mando sin el motor (src/Alfa_Nucleo/Mando.lua).
--   Una ventana registrada toma el mando al abrirse y lo suelta al cerrarse
--   Cruceta, A, B, LB/RB e Y; la barra de botones; nada en combate ni sin mando
--   Con teclado y ratón (gamepad.withMouse): atajos temporales AlfaPad<BOTÓN>
--   Mientras el motor traiga su Gamepad, él manda
PRUEBA_AREA("1.5.0 o3b mando")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local B = AlfaBase
local Mn = N.Mando

local function ventana()
  local v = CreateFrame("Frame", nil, UIParent)
  v:SetSize(300, 200)
  v:Hide()
  v.pulsado = {}
  v.botones = {}
  for i = 1, 3 do
    local b = CreateFrame("Button", nil, v)
    b:SetSize(80, 20)
    b:SetScript("OnClick", function(_, boton) v.pulsado[#v.pulsado + 1] = i .. ":" .. tostring(boton) end)
    v.botones[i] = b
  end
  return v
end

local function conMando(fn)
  CON(B, { MotorTiene = function() return false end }, function()
    CON(N, { MandoActivo = function() return true end }, fn)
  end)
end

PASO("N.Mando existe con los nombres del motor", function()
  REVISA(type(Mn) == "table" and Mn.Registrar and Mn.Abrir and Mn.Cerrar and Mn.Pulsar and Mn.NombreBoton, "falta N.Mando (src/Alfa_Nucleo/Mando.lua)")
  if not Mn then return end
  REVISA(Mn.Register == Mn.Registrar and Mn.Within == Mn.Dentro and Mn.Collect == Mn.Juntar and Mn.Focused == Mn.Enfocado, "faltan los nombres del motor")
  REVISA(N.AjusteDeFabrica("gamepad.navigate") == true and N.AjusteDeFabrica("gamepad.glyphs") == "auto", "los ajustes de fábrica del mando no están")
end)

PASO("una ventana toma el mando, lo mueve, pulsa y lo suelta", function()
  conMando(function()
    local v = ventana()
    local atras = 0
    Mn.Registrar(v, { prevTab = function() atras = atras - 1 end, nextTab = function() atras = atras + 1 end })
    RUN_TIMERS(2)
    v:Show()
    REVISA(Mn.Dueno() == v, "al abrirse no tomó el mando")
    REVISA(Mn.Enfocado(v) == v.botones[1], "el foco no empezó en el primer control")
    Mn.Pulsar("PADDDOWN", true) Mn.Pulsar("PADDDOWN", false)
    REVISA(Mn.Enfocado(v) == v.botones[2], "la cruceta no bajó al segundo control")
    Mn.Pulsar("PAD1", true) Mn.Pulsar("PAD1", false)
    REVISA(v.pulsado[1] == "2:LeftButton", "A no pulsó el control: " .. tostring(v.pulsado[1]))
    Mn.Pulsar("PADRSHOULDER", true)
    REVISA(atras == 1, "RB no pasó de pestaña")
    local bar = rawget(_G, "AlfaPadHints")
    REVISA(bar and bar:IsShown() and bar.Texto:GetText():find(N.Kit.L["Elegir"], 1, true), "la barra de botones no dice qué hace A")
    REVISA(Mn.NombreBoton("PAD1") == "A" or Mn.Estilo() == "playstation", "el nombre de A no es «A»")
    -- Y: el clic derecho de una fila de ajuste
    v.botones[1].alfaClave = "gamepad.hints"
    Mn.Pulsar("PAD4", true)
    REVISA(v.pulsado[2] == "1:RightButton", "Y no devolvió el ajuste a su valor de fábrica")
    -- B cierra y el mando vuelve al juego
    Mn.Pulsar("PAD2", true)
    REVISA(not v:IsShown() and Mn.Dueno() == nil, "B no cerró la ventana ni soltó el mando")
    REVISA(not (bar and bar:IsShown()), "la barra se quedó a la vista")
  end)
end)

PASO("en combate y sin mando no se toma nada", function()
  conMando(function()
    local v = ventana()
    Mn.Registrar(v)
    v:Show()
    REVISA(Mn.Dueno() == v, "no tomó el mando")
    FIRE_EVENT("PLAYER_REGEN_DISABLED")
    REVISA(Mn.Dueno() == nil, "en combate siguió con el mando")
    FIRE_EVENT("PLAYER_REGEN_ENABLED")
    REVISA(Mn.Dueno() == v, "al terminar la pelea no lo volvió a tomar")
    N.PonerAjuste("gamepad.navigate", false)
    REVISA(Mn.Dueno() == nil, "con «Llevar las ventanas» apagado siguió con el mando")
    N.PonerAjuste("gamepad.navigate", nil)
    v:Hide()
  end)
  CON(B, { MotorTiene = function() return false end }, function()
    CON(N, { MandoActivo = function() return false end }, function()
      local v = ventana()
      Mn.Registrar(v)
      v:Show()
      REVISA(Mn.Dueno() == nil, "sin mando en uso tomó la ventana")
      v:Hide()
    end)
  end)
end)

PASO("con teclado y ratón, atajos temporales que se quitan al cerrar", function()
  local puestos, quitados = {}, 0
  CON(B, { MotorTiene = function() return false end }, function()
    CON(N, { MandoActivo = function() return false end }, function()
      CON(_G, {
        SetOverrideBindingClick = function(_, _, tecla, nombre) puestos[tecla] = nombre end,
        ClearOverrideBindings = function() quitados = quitados + 1 end,
        C_GamePad = { IsEnabled = function() return true end, GetAllDeviceIDs = function() return { 1 } end },
      }, function()
        N.PonerAjuste("gamepad.withMouse", true)
        local v = ventana()
        Mn.Registrar(v)
        v:Show()
        REVISA(Mn.Dueno() == v and puestos.PAD1 == "AlfaPadPAD1" and puestos.PADDUP == "AlfaPadPADDUP", "no puso los atajos del mando")
        REVISA(rawget(_G, "AlfaPadPAD1") ~= nil, "no hay botón AlfaPadPAD1")
        v:Hide()
        REVISA(quitados > 0 and Mn.Dueno() == nil, "no quitó los atajos al cerrar")
        N.PonerAjuste("gamepad.withMouse", nil)
      end)
    end)
  end)
end)

PASO("mientras el motor traiga su Gamepad, él manda", function()
  CON(B, { MotorTiene = function(p) return p == "Gamepad" end }, function()
    CON(N, { MandoActivo = function() return true end }, function()
      local v = ventana()
      Mn.Registrar(v)
      v:Show()
      REVISA(Mn.Dueno() == nil, "tomó el mando aunque el motor manda")
      v:Hide()
    end)
  end)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
