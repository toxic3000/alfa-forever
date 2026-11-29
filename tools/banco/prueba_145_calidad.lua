-- Prueba de la 1.4.5: calidad del banco.
--
-- 28: SetScale de verdad en el banco (BANCO_ESCALA). Antes GetEffectiveScale
-- daba siempre 1 y GetRect no sabía de escalas: una prueba de pestañas o
-- barras que se achican con SetScale medía como si nada. Aquí, como el juego:
-- cada marco mide en sus unidades, sus anclas se desplazan en sus unidades y
-- la escala efectiva es la suya por la de sus padres (hasta SetIgnoreParentScale).
-- Ayudantes: tools/banco/comun.lua.
PRUEBA_AREA("1.4.5 calidad")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo

local function cerca(a, b) return type(a) == "number" and type(b) == "number" and math.abs(a - b) < 0.01 end

PASO("sin BANCO_ESCALA todo mide como antes", function()
  BANCO_ESCALA = false
  local f = CreateFrame("Frame", nil, UIParent)
  f:SetSize(200, 100)
  f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 10, -20)
  f:SetScale(0.5)
  REVISA(f:GetEffectiveScale() == 1, "sin la escala real, GetEffectiveScale debe seguir dando 1")
  local l, b, w, h = f:GetRect()
  REVISA(cerca(l, 10) and cerca(w, 200) and cerca(h, 100), "sin la escala real, GetRect cambió: " .. tostring(l) .. "," .. tostring(w))
  f:Hide()
end)

PASO("la escala de un marco y la de sus padres", function()
  BANCO_ESCALA = true
  local W, H = PANTALLA_TAM()
  local p = CreateFrame("Frame", nil, UIParent)
  p:SetSize(400, 300)
  p:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  p:SetScale(0.5)
  REVISA(cerca(p:GetEffectiveScale(), 0.5), "la escala efectiva del padre debía ser 0.5: " .. tostring(p:GetEffectiveScale()))
  -- En sus unidades: centrado en una pantalla que para él mide el doble.
  local l, b, w, h = p:GetRect()
  REVISA(cerca(w, 400) and cerca(h, 300), "el tamaño en sus unidades no debe cambiar")
  REVISA(cerca(l, W - 200) and cerca(b, H - 150), "centrado a escala 0.5, su izquierda debía ser " .. (W - 200) .. " y es " .. tostring(l))
  local sl, sb, sw, sh = RECT_PANTALLA(p)
  REVISA(cerca(sw, 200) and cerca(sh, 150) and cerca(sl, W / 2 - 100), "en la pantalla debía medir 200x150 centrado: " .. tostring(sw) .. "x" .. tostring(sh) .. " en " .. tostring(sl))
  -- Un hijo con su propia escala: 0.5 * 2 = 1.
  local c = CreateFrame("Frame", nil, p)
  c:SetScale(2)
  c:SetSize(50, 20)
  c:SetPoint("TOPLEFT", p, "TOPLEFT", 10, -10)
  REVISA(cerca(c:GetEffectiveScale(), 1), "0.5 por 2 debía dar escala efectiva 1: " .. tostring(c:GetEffectiveScale()))
  local cl, cb, cw, ch = RECT_PANTALLA(c)
  -- La esquina del padre en la pantalla, más 10 en las unidades del hijo (escala 1).
  REVISA(cerca(cl, sl + 10) and cerca(cb + ch, sb + sh - 10) and cerca(cw, 50), "el hijo no quedó en la esquina de su padre: " .. tostring(cl) .. " vs " .. tostring(sl + 10))
  -- SetIgnoreParentScale: solo cuenta la suya.
  local s = CreateFrame("Frame", nil, p)
  s:SetIgnoreParentScale(true)
  s:SetScale(0.8)
  REVISA(cerca(s:GetEffectiveScale(), 0.8), "con SetIgnoreParentScale la escala debía ser solo la suya: " .. tostring(s:GetEffectiveScale()))
  -- Un texto también: su caja en la pantalla se achica con la escala.
  local t = p:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  t:SetText("Huellas")
  t:SetPoint("CENTER", p, "CENTER")
  local _, _, tw = t:GetRect()
  local _, _, tsw = RECT_PANTALLA(t)
  REVISA(cerca(tsw, tw * 0.5), "el texto no se achicó en la pantalla con su marco")
  -- Una escala que no vale es un error del juego.
  local antes = #ERRORS
  p:SetScale(0)
  REVISA(#ERRORS == antes + 1, "SetScale(0) debía ser un error, como en el juego")
  if #ERRORS == antes + 1 then table.remove(ERRORS) end
  REVISA(cerca(p:GetEffectiveScale(), 0.5), "una escala que no vale no debe cambiar la que había")
  p:Hide() s:Hide()
end)

PASO("una ventana de Alfa a otra escala sigue dentro de la pantalla", function()
  BANCO_ESCALA = true
  local W, H = PANTALLA_TAM()
  -- La ventana principal de Alfa, achicada como lo hace el ajuste de tamaño.
  local O = A.UI and A.UI.Options
  A.Fire("SHOW_OPTIONS", "inicio")
  TIEMPO(1)
  local f = (O and O.frame) or rawget(_G, "AlfaOptions")
  if not (f and f:IsShown()) then NOTE("prueba_145_calidad", "no abrió la ventana de Alfa") return end
  local esc = f:GetScale()
  f:SetScale(0.75)
  local l, b, w, h = RECT_PANTALLA(f)
  REVISA(w > 0 and h > 0 and l >= -1 and b >= -1 and l + w <= W + 1 and b + h <= H + 1,
    ("a escala 0.75 la ventana se sale de la pantalla: %.0f,%.0f %.0fx%.0f"):format(l, b, w, h))
  f:SetScale(esc)
  f:Hide()
  BANCO_ESCALA = false
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
