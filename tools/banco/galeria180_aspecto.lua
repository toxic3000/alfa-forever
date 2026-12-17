-- Fotos de la 1.8.0 (el aspecto): la Lya nueva en sus poses, su globo con colita y la flecha en dardo,
-- sobre una noche oscura (como galeria179_jefes.lua). Solo toma fotos.
--   BANCO_FOTO_ESCALA=2 python -I tools/escena.py galeria180_aspecto.lua  ->  tools/banco/shot-180-*.png
--   lya-poses           las 14 poses, con los cuadros que elige Lya.lua (a tamaño 96)
--   lya-globo           Lya a la izquierda, feliz, con su globo: la colita a la izquierda
--   lya-globo-derecha   Lya a la derecha, triste: el globo y su colita al espejo
--   flecha-lejos        el dardo con huella de camino (verde)      flecha-cerca   llegando (el color de llegada)
--   lya-aviso           Lya dice un aviso de Alfa con su voz: su entrada, el dato y su botón (para el cartel)
--   flecha-menu         el dardo con su clic derecho abierto: «Por aquí no» (para el cartel)
-- (el banco no gira las texturas: la flecha sale con la punta arriba)
PRUEBA_AREA("galería 1.8.0 aspecto")
PRUEBA_ENTRAR()
local B, N = AlfaBase, AlfaNucleo
local K = N.Kit
local Ly = NS_OF("Alfa_Lya")
local UI, Ce, ID = Ly.UI, Ly.Cerebro, Ly.ID
SNAPSHOTS = SNAPSHOTS or {}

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
  SNAPSHOTS["180-" .. nombre] = { entries = entries, l = l0, b = b0, w = w0, h = h0 }
  f:Hide()
end

Ce.Activa = function() return true end
UI.Aplicar()
local f = UI.Frame()
local MEDIA = "Interface\\AddOns\\Alfa_Lya\\Media\\"

PASO("las poses", function()
  N.Set(ID, "tamano", 96)
  N.Set(ID, "pos", { "BOTTOMLEFT", 200, 150 })
  UI.Aplicar()
  local w, h = f:GetSize()
  local POSES = { "quieta", "atenta", "sentada", "pedir", "correr", "cola", "dormir",
    "aullar", "saltar", "estirarse", "feliz", "triste", "comer", "olfatear" }
  local tira = CreateFrame("Frame", nil, UIParent)
  tira:SetFrameStrata("MEDIUM")
  tira:SetSize(7 * (w + 16), 2 * (h + 26))
  tira:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  local tr, tg, tb = K.Color("acento")
  for i, pose in ipairs(POSES) do
    -- (con los ojos abiertos: el parpadeo del banco puede quedar a medias entre dos vueltas del reloj)
    UI.Dormir(true) UI.Dormir(false)
    UI.Pose(pose, 60)
    local tc = rawget(f.Pelo, "_tc4")
    local x, y = ((i - 1) % 7) * (w + 16) + 8, -math.floor((i - 1) / 7) * (h + 26) - 4
    local bo = tira:CreateTexture(nil, "ARTWORK", nil, 1)
    bo:SetTexture(MEDIA .. "lya-cuerpo-borde")
    bo:SetVertexColor(tr, tg, tb, 0.6)
    local pe = tira:CreateTexture(nil, "ARTWORK", nil, 2)
    pe:SetTexture(MEDIA .. "lya-cuerpo")
    for _, t in ipairs({ bo, pe }) do
      t:SetSize(w, h)
      t:SetPoint("TOPLEFT", tira, "TOPLEFT", x, y)
      if tc then t:SetTexCoord(tc[1], tc[2], tc[3], tc[4]) end
    end
    local nombre = tira:CreateFontString(nil, "OVERLAY")
    K.Fuente(nombre, "nota")
    nombre:SetTextColor(K.Color("textoSuave"))
    nombre:SetText(pose)
    nombre:SetPoint("TOP", pe, "BOTTOM", 0, -2)
  end
  UI.Pose("quieta")
  tira:Show()
  foto("lya-poses", tira)
  tira:Hide()
end)

PASO("el globo con su colita", function()
  N.Set(ID, "tamano", 64)
  N.Set(ID, "pos", { "BOTTOMLEFT", 260, 160 })
  UI.Aplicar()
  UI.Hablar({ texto = "¡Encontré tu rastro! Por aquí huele a salchicha, vamos.", cara = "feliz", pedido = true })
  TIEMPO_CORTO(0.3)
  foto("lya-globo", f, { UI.Globo() })
  UI.Callar(true)
  N.Set(ID, "pos", { "BOTTOMRIGHT", -330, 160 })
  UI.Aplicar()
  UI.Hablar({ texto = "Ay, nos tumbaron. Respira, que a la próxima sí.", cara = "triste", pedido = true })
  TIEMPO_CORTO(0.3)
  foto("lya-globo-derecha", f, { UI.Globo() })
  UI.Callar(true)
  N.Set(ID, "pos", nil)
  UI.Aplicar()
end)

PASO("su voz en un aviso", function()
  N.Set(ID, "tamano", 64)
  N.Set(ID, "pos", { "BOTTOMLEFT", 260, 160 })
  UI.Aplicar()
  local dijo = K.AvisoPorLya({ titulo = "¡Repara tu equipo!", texto = "Pecho: 18 % Pasa con un herrero antes de la siguiente pelea.",
    lyaVoz = "hoy.durabilidad", lyaDato = "Pecho: 18 %", acciones = { { texto = "Llévame a reparar", fn = function() end } } })
  REVISA(dijo, "Lya no dijo el aviso")
  TIEMPO_CORTO(0.3)
  foto("lya-aviso", f, { UI.Globo() })
  UI.Callar(true)
  N.Set(ID, "pos", nil)
  UI.Aplicar()
end)

PASO("la flecha en dardo", function()
  local V = N.Viaje
  local Arrow = V.Flecha()
  local estado, lejos = "travel", 600
  local destino = { map = 1411, x = 50, y = 50, label = "Habla con Gornek", kind = "goto" }
  CON(V, {
    Muestra = function() return estado, lejos, 0, 0, 0, false end,
    EstadoOculto = function() return false end,
    DestinoActual = function() return destino end,
    Seguimiento = function() return nil end,
    Piso = function() return nil end,
  }, function()
    CON(B.Cliente, { Orientacion = function() return 0 end }, function()
      B.PonerAjuste("nav.arrow", true)
      B.PonerAjuste("nav.arrowStyle", "skin")
      local fr = Arrow.frame
      local function cuadros(n, dt) for _ = 1, n do FIRE(fr, "OnUpdate", dt or 0.016) end end
      Arrow:OnTarget(destino)
      Arrow:Refresh()
      cuadros(6, 0.05)
      foto("flecha-lejos", fr)
      lejos = 12
      cuadros(6, 0.05)
      foto("flecha-cerca", fr)
      -- El clic derecho, con camino a pie (para que salga «Por aquí no»)
      lejos = 600
      cuadros(6, 0.05)
      CON(V, { PuedePorAquiNo = function() return true end, PorAquiNo = function() end }, function()
        local Fl = NS_OF("Alfa_Rutas").Flecha
        REVISA(Fl and Fl.Menu and Fl.Menu(), "no se abrió el menú de la flecha")
        TIEMPO_CORTO(0.3)
        local m = rawget(_G, "AlfaKitMenu")
        if REVISA(m and m:IsShown(), "no se ve el menú de la flecha") then foto("flecha-menu", fr, { m }) end
        if m then m:Hide() end
      end)
    end)
  end)
end)

PRUEBA_FIN()
