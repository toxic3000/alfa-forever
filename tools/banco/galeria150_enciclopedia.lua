-- Galería de la 1.5.0: la Enciclopedia al abrirla en frío, con el catálogo ya
-- armado, con una ficha abierta y a otra escala (interfaz al 80 %, ventana al 120 %), para revisar a ojo
-- que nada quede desfasado. Capturas en tools/banco/shot-150-enciclopedia-*.png.
--   python -I tools/escena.py galeria150_enciclopedia.lua
SNAPSHOTS = {}
local function SNAP(name, root, extra)
  local entries, l, b, w, h = DUMP(root, extra)
  SNAPSHOTS[name] = { entries = entries, l = l, b = b, w = w, h = h }
end
BANCO_LETRA = 0.64
-- (GALERIA_SUFIJO=-antes con el build de otra versión, para comparar)
SUFIJO = os.getenv("GALERIA_SUFIJO") or "-despues"
PRUEBA_ENTRAR()
local N = AlfaNucleo
local E = NS_OF("Alfa_Enciclopedia")
local NOMBRES = { [4306] = "Paño de seda", [10399] = "Armadura de los Defias tiznada", [6256] = "Caña de pescar", [2589] = "Paño de lino" }
local nombreReal = C_Item.GetItemNameByID
C_Item.GetItemNameByID = function(id) return NOMBRES[tonumber(id)] or nombreReal(id) end

local function fondo(m, aire)
  local f = CreateFrame("Frame", nil, UIParent)
  f:SetFrameStrata("BACKGROUND")
  f:SetSize(m:GetWidth() + 2 * aire, m:GetHeight() + 2 * aire)
  f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", m:GetLeft() - aire, m:GetTop() + aire)
  local t = f:CreateTexture(nil, "BACKGROUND")
  t:SetAllPoints(f)
  t:SetTexture("white")
  t:SetGradient("VERTICAL", CreateColor(0.035, 0.04, 0.045, 1), CreateColor(0.09, 0.11, 0.14, 1))
  f:Show()
  return f
end
local function foto(nombre)
  local v = rawget(_G, "AlfaEnciclopediaVentana")
  REVISA(v and v:IsShown(), "la Enciclopedia no está abierta para " .. nombre)
  if not (v and v:IsShown()) then return end
  local extra = { v }
  local cu = rawget(_G, "AlfaEnciclopediaCuadro")
  if cu and cu:IsShown() then extra[#extra + 1] = cu end
  SNAP("150-enciclopedia-" .. nombre .. SUFIJO, fondo(v, 24), extra)
end

PASO("en frío: «Cargando los datos…»", function()
  E.V.Abrir({ tipo = "objeto" })
  foto("cargando")
end)

PASO("con el catálogo armado", function()
  for _ = 1, 3000 do
    if E.Cat.Listo("objeto") and next(E.tareas) == nil then break end
    RUN_TIMERS(1)
  end
  REVISA(E.Cat.Listo("objeto"), "el catálogo no se armó")
  foto("lista")
end)

PASO("con una ficha abierta", function()
  E.V.Abrir({ kind = "item", id = 10399 })
  RUN_TIMERS(5)
  foto("ficha")
end)

PASO("a otra escala de la interfaz y de la ventana", function()
  local v = rawget(_G, "AlfaEnciclopediaVentana")
  UIParent:SetScale(0.8)
  local K = AlfaNucleo.Kit or AlfaNucleo.K
  if K and K.PonerEscalaVentana then K.PonerEscalaVentana(v, 1.2) end
  E.V.Cerrar() RUN_TIMERS(1)
  E.V.Abrir({ tipo = "objeto" }) RUN_TIMERS(5)
  local entries, l, b, w, h = DUMP(v, {})
  SNAPSHOTS["150-enciclopedia-escala" .. SUFIJO] = { entries = entries, l = l, b = b, w = w, h = h }
  print("ESCALA ventana", v:GetLeft(), v:GetTop(), v:GetWidth(), v:GetHeight(), v:GetEffectiveScale())
  UIParent:SetScale(1)
  if K and K.PonerEscalaVentana then K.PonerEscalaVentana(v, 1) end
end)
