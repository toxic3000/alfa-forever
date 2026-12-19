-- banco: BANCO_NUNCA=todas
-- Prueba de la 1.8.3 (mejora 48): lo que nunca debe pasar, en todas las escenas (tools/banco/nunca.lua).
-- El guardián corre al final de CADA escena (PRUEBA_FIN → NUNCA_FIN). Esta escena lo apaga para sí (cabecera) y le pone
-- delante, a propósito, cada cosa que no debe pasar; tiene que dar la regla correcta, y limpio cuando no hay nada.
--   U1 limpio: sin nada puesto, las 11 reglas corren y ninguna da problema
--   U2 un texto sin armar («%d») en un marco de Alfa: la regla «texto»
--   U3 un marco de Alfa que toma el clic y no se ve: la regla «raton»
--   U4 un aviso importante sin qué hacer: la regla «aviso»
--   U5 un error guardado: «errores»; una acción bloqueada: «bloqueos»; una escala rota: «ventana»
--   U6 apagar una regla en la cabecera la salta
-- Con el código de antes no existe NUNCA_REVISAR (falla).
PRUEBA_AREA("1.8.3 lo que nunca debe pasar")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
if not REVISA(type(NUNCA_REVISAR) == "function", "no existe NUNCA_REVISAR (tools/banco/nunca.lua)") then return PRUEBA_FIN() end

local function reglas(apagar)
  local n, malas = NUNCA_REVISAR(apagar or {})
  local por = {}
  for _, m in ipairs(malas) do por[m:match("^(%a+):")] = m end
  return n, por, #malas
end

-- los marcos puestos a propósito cuentan como de Alfa
local puestos = {}
local deAlfa = RATON_DE_ALFA
RATON_DE_ALFA = function(f) return puestos[f] or deAlfa(f) end

PASO("U1: limpio, las 11 reglas corren y ninguna da problema", function()
  local n, por, cuantas = reglas()
  REVISA(n == 11, "corrieron " .. n .. " reglas en vez de 11")
  REVISA(cuantas == 0, "sin nada puesto hay problemas: " .. table.concat((function() local t = {} for _, v in pairs(por) do t[#t + 1] = v end return t end)(), " // "))
end)

PASO("U2: un texto sin armar", function()
  local f = CreateFrame("Frame", nil, UIParent)
  f:SetSize(100, 40) f:SetPoint("CENTER") f:Show()
  local t = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  t:SetText("Tienes %d cosas") t:Show()
  puestos[f] = true
  local _, por = reglas({})
  REVISA(por.texto ~= nil, "no vio el «%d» sin armar")
  t:SetText("Tienes 4 cosas")
  local _, por2 = reglas({})
  REVISA(por2.texto == nil, "con el texto armado sigue dando problema: " .. tostring(por2.texto))
  f:Hide()
end)

PASO("U3: un marco que toma el clic y no se ve", function()
  local f = CreateFrame("Frame", nil, UIParent)
  f:SetSize(UIParent:GetWidth() * 0.9, UIParent:GetHeight() * 0.7) f:SetPoint("CENTER") f:Show()
  f:EnableMouse(true)
  puestos[f] = true
  local _, por = reglas({})
  REVISA(por.raton ~= nil, "no vio el marco invisible que toma el clic")
  f:EnableMouse(false) f:Hide()
  local _, por2 = reglas({})
  REVISA(por2.raton == nil, "tras soltar el clic sigue dando problema: " .. tostring(por2.raton))
end)

PASO("U4: un aviso importante sin qué hacer", function()
  K.AvisosSinQueHacer[#K.AvisosSinQueHacer + 1] = { titulo = "Algo importante" }
  local _, por = reglas({})
  REVISA(por.aviso ~= nil, "no vio el aviso sin qué hacer")
  K.AvisosSinQueHacer[#K.AvisosSinQueHacer] = nil
end)

PASO("U5: error guardado, acción bloqueada, escala rota", function()
  N.AnotarError("Interface/AddOns/Alfa_Nucleo/Prueba.lua:1: attempt to index a nil value (prueba nunca)")
  local _, por = reglas({})
  REVISA(por.errores ~= nil, "no vio el error guardado")
  local b = rawget(_G, "BLOQUEOS_BANCO")
  if b then
    b[#b + 1] = { fn = "FuncionRestringida" }
    local _, por2 = reglas({})
    REVISA(por2.bloqueos ~= nil, "no vio la acción bloqueada")
    b[#b] = nil
  end
  local f = CreateFrame("Frame", nil, UIParent)
  f:SetSize(50, 50) f:SetPoint("CENTER") f:Show()
  puestos[f] = true
  rawset(f, "_scale", 0)
  local _, por3 = reglas({})
  REVISA(por3.ventana ~= nil, "no vio la escala rota")
  f:Hide()
end)

PASO("U6: apagar una regla en la cabecera la salta", function()
  N.AnotarError("Interface/AddOns/Alfa_Nucleo/Prueba.lua:2: attempt to call a nil value (prueba nunca, otra)")
  local n, por = reglas({ errores = true })
  REVISA(n == 10 and por.errores == nil, "apagada «errores» sigue corriendo o cuenta mal (" .. n .. ")")
end)

RATON_DE_ALFA = deAlfa
-- (lo que esta escena puso a propósito no cuenta como error de la escena)
PRUEBA_FIN()
