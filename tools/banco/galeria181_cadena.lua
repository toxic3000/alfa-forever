-- banco: BANCO_FIEL=1
-- Fotos de la 1.8.1 (equipo de datos, punto 7): «Cómo conseguirlo» en la ficha de un objeto de la Enciclopedia.
--   BANCO_FOTO_ESCALA=2 python -I tools/escena.py galeria181_cadena.lua  ->  tools/banco/shot-181-cadena-*.png
--   cadena   4975: la cadena de Arathi (691 en tu registro, 693-697 te faltan) con «Seguir esta cadena»
--   nivel    la misma a nivel 26 (te falta nivel, en aviso) con lo ya hecho arriba
--   otra     7001: la que puedes hacer y «Otra forma» (la de la Horda)
-- Los títulos de las misiones y del objeto son inventados (el banco no trae los del juego); las misiones, sus niveles,
-- zonas y estados son los de los datos de Alfa.
PRUEBA_AREA("galería 1.8.1 cadena")
dofile("tools/banco/ruta170.lua")
local T = R170
T.hechas[642] = true
T.Poner({ 1275, 303, 691 })
local TITULOS = { [691] = "Vale su peso en oro", [693] = "Varita en mano", [694] = "Las defensas de Trelane",
  [695] = "El encargo del aprendiz", [696] = "Asalto a la torre", [697] = "El pedido de Malin",
  [1198] = "En busca del sabio", [1200] = "Sangre de lobo negro", [6561] = "Cenizas del campamento" }
for q, t in pairs(TITULOS) do T.TITULOS[q] = t end
local nombre = C_Item.GetItemNameByID
local OBJETOS = { [4975] = "Rodela del vigía", [7001] = "Varita del explorador" }
C_Item.GetItemNameByID = function(id) return OBJETOS[tonumber(id)] or nombre(id) end
local N = T.Entrar()
local Ru = T.Ru
local E = NS_OF("Alfa_Enciclopedia")
local V = E.V
SNAPSHOTS = SNAPSHOTS or {}
local function SNAP(name, root, extra)
  local entries, l, b, w, h = DUMP(root, extra)
  SNAPSHOTS[name] = { entries = entries, l = l, b = b, w = w, h = h }
end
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
  SNAP("181-cadena-" .. nombre, fondo(v, 24), { v })
end
local function esperar(fn) for _ = 1, 4000 do if fn() then return true end RUN_TIMERS(1) end return fn() end
-- La ficha bajada hasta «Cómo conseguirlo» (la cabecera ya salió en la foto de antes)
local function bajarALaCadena()
  local desp = V.ui and V.ui.lf and V.ui.lf.FichaDesp
  local B = V.Bloques()
  local b
  for _, x in ipairs(B.secciones or {}) do if x:IsShown() and x.alfaS and x.alfaS.clave == "cadena" then b = x end end
  if not (desp and b and desp.GetScrollChild and desp:GetScrollChild()) then return end
  local y = desp:GetScrollChild():GetTop() - b:GetTop() - 12
  desp:SetVerticalScroll(math.max(0, y))
  RUN_TIMERS(3)
end

PASO("cadena", function()
  REVISA(esperar(function() return E.DatosListos() end), "los datos no cargaron")
  V.Abrir({ kind = "item", id = 4975 }) RUN_TIMERS(10)
  REVISA(esperar(function() return E.Cat.Listo("objeto") and next(E.tareas) == nil end), "el catálogo no se armó")
  -- (la ventana más alta, para que quepan la cabecera y la cadena en una foto)
  local v = rawget(_G, "AlfaEnciclopediaVentana")
  V.Redimensionar(v:GetWidth(), math.floor(UIParent:GetHeight() - 40), true)
  RUN_TIMERS(5)
  V.RehacerFicha() RUN_TIMERS(10)
  foto("cadena")
  bajarALaCadena()
  foto("cadena-abajo")
end)

PASO("nivel", function()
  T.Entregar(691)
  T.nivel = 26
  Ru.Disp.Limpiar()
  V.RehacerFicha() RUN_TIMERS(10)
  bajarALaCadena()
  foto("nivel")
  T.nivel = 36
  Ru.Disp.Limpiar()
end)

PASO("otra", function()
  V.Abrir({ kind = "item", id = 7001 }) RUN_TIMERS(10)
  bajarALaCadena()
  foto("otra")
end)

PRUEBA_FIN()
