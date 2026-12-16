-- banco: BANCO_FIEL=1
-- Fotos de la 1.7.9 (botín por jefe), sobre una noche oscura: solo toma fotos, con nombres de objetos inventados.
--   python -I tools/escena.py galeria179_jefes.lua   ->  tools/banco/shot-179-jefes-*.png
--   ragnaros  Núcleo de Magma con Ragnaros elegido     lista   los jefes en orden     banda  toda la banda
--   hyjal     una banda de Forever sin nada visto      cae     la misma, con lo que acaba de caer
--   portada   «Botín por jefe» en la página de la Enciclopedia      globo   las líneas de Alfa en el cuadro de un objeto
PRUEBA_AREA("galería 1.7.9 jefes")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local J = dofile("tools/banco/jefes179.lua")
local N, E, V = J.N, J.E, J.E.V
SNAPSHOTS = SNAPSHOTS or {}

local JEFES = { [12118] = "Lucifron", [11982] = "Magmadar", [12259] = "Gehennas", [12057] = "Garr", [12264] = "Shazzrah",
  [12056] = "Barón Geddon", [12098] = "Sulfuron Presagista", [11988] = "Golemagg el Incinerador", [12018] = "Mayordomo Executus", [11502] = "Ragnaros" }
for id, n in pairs(JEFES) do E.nombresPnj[id] = n end
local P1 = { "Hombreras", "Yelmo", "Guantes", "Botas", "Cinturón", "Capa", "Anillo", "Espada", "Hacha", "Bastón", "Escudo", "Collar" }
local P2 = { "de brasas", "del vigía", "de ceniza", "del trueno", "de la guardia roja", "del pacto", "de obsidiana", "del lobo negro", "de la fragua" }
C_Item.GetItemNameByID = function(id) id = tonumber(id) or 0 return P1[id % #P1 + 1] .. " " .. P2[id % #P2 + 1] end
-- (el banco pinta toda calidad de gris: aquí, los colores del juego)
local COLOR = { [0] = { 0.62, 0.62, 0.62 }, { 1, 1, 1 }, { 0.12, 1, 0 }, { 0, 0.44, 0.87 }, { 0.64, 0.21, 0.93 }, { 1, 0.5, 0 } }
C_Item.GetItemQualityColor = function(q)
  local c = COLOR[q] or COLOR[1]
  return c[1], c[2], c[3], ("ff%02x%02x%02x"):format(c[1] * 255, c[2] * 255, c[3] * 255)
end
local z0 = GetRealZoneText
GetRealZoneText = function(id) return id == 409 and "Núcleo de Magma" or id == 2981 and "La Cima Hyjal" or z0(id) end

-- El escenario: una noche con un degradado, estrellas y colinas (como galeria137.lua).
local semilla = 7
local function azar() semilla = (semilla * 1103515245 + 12345) % 2147483648 return semilla / 2147483648 end
local function capa(f, sub) local t = f:CreateTexture(nil, "BACKGROUND") t:SetDrawLayer("BACKGROUND", sub) return t end
local function escenario(w, h)
  local f = CreateFrame("Frame", nil, UIParent)
  f:SetFrameStrata("BACKGROUND")
  f:SetSize(w, h)
  local cielo = capa(f, -8)
  cielo:SetAllPoints(f)
  cielo:SetTexture("white")
  cielo:SetGradient("VERTICAL", CreateColor(0.035, 0.04, 0.045, 1), CreateColor(0.09, 0.11, 0.14, 1))
  for _ = 1, math.floor(w * h / 9000) do
    local s = capa(f, -6)
    s:SetSize(1, 1)
    s:SetPoint("TOPLEFT", f, "TOPLEFT", azar() * w, -azar() * h * 0.4)
    s:SetColorTexture(0.8, 0.8, 0.85, 0.3 + azar() * 0.4)
  end
  for _, c in ipairs({ { 0.18, 0.42, 0.22, 0.06 }, { 0.78, 0.5, 0.26, 0.05 } }) do
    local t = capa(f, -4)
    t:SetTexture("circle")
    t:SetSize(w * c[2] * 2, h * c[3] * 2)
    t:SetPoint("CENTER", f, "BOTTOMLEFT", w * c[1], -h * 0.05)
    t:SetVertexColor(c[4], c[4] + 0.01, c[4] + 0.02, 1)
  end
  f:Show()
  return f
end
local function foto(nombre, raiz, otros)
  if not REVISA(raiz and raiz:IsShown(), "no salió «" .. nombre .. "»") then return end
  local l, b, w, h = RECT_PANTALLA(raiz)
  local r, t = l + w, b + h
  for _, o in ipairs(otros or {}) do
    local l2, b2, w2, h2 = RECT_PANTALLA(o)
    l, b, r, t = math.min(l, l2), math.min(b, b2), math.max(r, l2 + w2), math.max(t, b2 + h2)
  end
  local f = escenario(r - l + 48, t - b + 48)
  f:ClearAllPoints()
  f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l - 24, b - 24)
  local extra = { raiz }
  for _, o in ipairs(otros or {}) do extra[#extra + 1] = o end
  local entries, l0, b0, w0, h0 = DUMP(f, extra)
  SNAPSHOTS["179-jefes-" .. nombre] = { entries = entries, l = l0, b = b0, w = w0, h = h0 }
  f:Hide()
end

PASO("Núcleo de Magma", function()
  AlfaEnciclopedia.BotinJefe("m409")
  J.Quieta() TIEMPO(3)
  foto("banda", AlfaEnciclopediaVentana)
  J.Elegir("jefe", 672)
  V.ui.lf:Elegir(3) TIEMPO(3)
  foto("ragnaros", AlfaEnciclopediaVentana)
  FIRE(J.Control("jefe"), "OnClick", "LeftButton") TIEMPO(1)
  foto("lista", AlfaEnciclopediaVentana, { AlfaKitMenu })
  E.K.CerrarMenu()
end)

PASO("La Cima Hyjal", function()
  AlfaEnciclopedia.BotinJefe("m2981")
  J.Quieta() TIEMPO(3)
  foto("hyjal", AlfaEnciclopediaVentana)
  J.Entrar(2981)
  J.nombres[3337], J.nombres[3338] = "Colmillo de Escarcha", "Vigía Ceniciento" -- (inventados)
  local t0, mas = N.Cliente.Ahora, 0
  N.Cliente.Ahora = function() return 1800000000 + mas + math.floor(GetTime()) end
  J.Vencer(3337, { { 241001, 4 }, { 241002, 4 }, { 241003, 3 } })
  mas = 7 * 86400
  J.Vencer(3337, { { 241001, 4 }, { 241004, 4 } })
  J.Vencer(3338, { { 241005, 4 }, { 241006, 4 } })
  N.Cliente.Ahora = t0
  TIEMPO(6) J.Quieta()
  V.ui.lf:Elegir(1) TIEMPO(3)
  foto("cae", AlfaEnciclopediaVentana)
  V.Cerrar()
  J.Entrar(nil)
end)

PASO("la portada", function()
  local O = Alfa.UI.Options
  O.Abrir("enciclopedia")
  TIEMPO(4)
  local rotulo
  local function buscar(f, hondo)
    for _, h in ipairs({ f:GetChildren() }) do
      for _, r in ipairs({ h:GetRegions() }) do
        if r.GetText and r:GetText() == "Botín por jefe" then rotulo = h end
      end
      if hondo < 16 then buscar(h, hondo + 1) end
    end
  end
  buscar(O.frame, 0)
  local s = O.frame.Scroll
  if REVISA(rotulo and s, "no está la tarjeta «Botín por jefe»") then
    s:SetVerticalScroll(math.max(0, s:GetScrollChild():GetTop() - rotulo:GetTop() - 200))
    TIEMPO_CORTO(0.2)
  end
  foto("portada", O.frame)
  O.Cerrar()
end)

-- (el banco no dibuja el cuadro del juego: sus líneas, tal como Alfa las manda, sobre una placa)
PASO("el cuadro de un objeto", function()
  local g, filas = GameTooltip, {}
  TooltipUtil = false
  g.GetItem = function() return "Pieza", J.Enlace(17076) end
  local a0, d0 = g.AddLine, g.AddDoubleLine
  g.AddLine = function(_, t) filas[#filas + 1] = { tostring(t) } end
  g.AddDoubleLine = function(_, i, d) filas[#filas + 1] = { tostring(i), tostring(d) } end
  g:SetOwner(UIParent, "ANCHOR_NONE") g:Show()
  AlfaBase.AlGloboObjeto(g, { id = 17076 })
  g.AddLine, g.AddDoubleLine = a0, d0
  REVISA(filas[1], "el cuadro no dice nada de Alfa")
  local K = N.Kit
  local f = CreateFrame("Frame", nil, UIParent)
  f:SetPoint("CENTER")
  f:SetSize(420, 24 + 20 * (#filas + 1))
  local fondo = f:CreateTexture(nil, "BACKGROUND")
  fondo:SetAllPoints(f) fondo:SetColorTexture(0.03, 0.03, 0.05, 0.96)
  local function texto(t, punto, y, color)
    local fs = K.Texto(f, "normal")
    fs:SetPoint(punto, f, punto, punto == "TOPLEFT" and 12 or -12, y)
    K.Escribir(fs, t)
    if color then fs:SetTextColor(color[1], color[2], color[3]) end
  end
  texto(C_Item.GetItemNameByID(17076), "TOPLEFT", -10, { 0.64, 0.21, 0.93 })
  for k, l in ipairs(filas) do
    texto(l[1], "TOPLEFT", -10 - 20 * k)
    if l[2] then texto(l[2], "TOPRIGHT", -10 - 20 * k) end
  end
  foto("globo", f)
  f:Hide()
end)
PRUEBA_FIN()
