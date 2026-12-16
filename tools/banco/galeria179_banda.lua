-- Fotos de la 1.7.9: tu banda por rol (docs/notas-1.7.9/banda-y-botin.md, paquete A), sobre una noche oscura.
--   179-banda-40-rol, -40-grupos, -40-compacta   «Ver con 40» con cada acomodo
--   179-banda-25-porcentaje   una banda de 25 «de verdad» (cabecera simulada), por rol, con % y con caídos
--   179-banda-fila, -menu     la fila «Acomodo en banda» en «Grupo y curación», y su menú
--   179-banda-buscador        «banda» en el buscador de Alfa
--   179-banda-aviso           lo que contesta Alfa al elegir estando solo
-- El banco no tiene los íconos de rol del juego: aquí van como punto azul (tanque), verde (sanador) y rojo (daño),
-- del mismo tamaño y en el mismo lugar. Nombres inventados. Uso: python -I tools/escena.py galeria179_banda.lua
PRUEBA_AREA("fotos de la banda 1.7.9")
BANCO_LETRA = 0.64
BANDA_COLORES()
BANDA_LEER_BARRAS()
dofile("tools/banco/banda179.lua")
local R = B179
R.Entrar()
local N, K, Cu = AlfaNucleo, AlfaNucleo.Kit, R.Cu
SNAPSHOTS = SNAPSHOTS or {}
Cu.EJEMPLOS[1][1] = "Lobato"

local semilla = 11
local function azar() semilla = (semilla * 1103515245 + 12345) % 2147483648 return semilla / 2147483648 end
local function noche(l, b, w, h)
  local f = CreateFrame("Frame", nil, UIParent)
  f:SetFrameStrata("BACKGROUND")
  f:SetSize(w, h)
  f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l, b)
  local function capa(sub) local t = f:CreateTexture(nil, "BACKGROUND") t:SetDrawLayer("BACKGROUND", sub) return t end
  local cielo = capa(-8)
  cielo:SetAllPoints(f)
  cielo:SetTexture("white")
  cielo:SetGradient("VERTICAL", CreateColor(0.035, 0.04, 0.045, 1), CreateColor(0.09, 0.11, 0.14, 1))
  for _ = 1, math.floor(w * h / 5000) do
    local s = capa(-6)
    s:SetSize(1, 1)
    s:SetPoint("TOPLEFT", f, "TOPLEFT", azar() * w, -azar() * h * 0.5)
    s:SetColorTexture(0.8, 0.8, 0.85, 0.2 + azar() * 0.4)
  end
  f:Show()
  return f
end
local function foto(nombre, l, b, w, h, marcos)
  local f = noche(l, b, w, h)
  local entries, fl, fb, fw, fh = DUMP(f, marcos)
  for _, e in ipairs(entries) do if e.kind == "Texture" and tostring(e.tex) == "Interface\\Buttons\\WHITE8x8" then e.tex = "color" end end
  SNAPSHOTS[nombre] = { entries = entries, l = fl, b = fb, w = fw, h = fh }
  f:Hide()
end

local TANQUE, CURA, DANO = { 0.35, 0.6, 1 }, { 0.4, 0.9, 0.45 }, { 0.95, 0.35, 0.3 }
local COLOR = { TANK = TANQUE, HEALER = CURA }
local function rolDe(f)
  local e, u = f.alfaEjemplo, f.GetAttribute and f:GetAttribute("unit")
  return COLOR[(e and e[4]) or (u and UnitGroupRolesAssigned(u)) or ""] or DANO
end
-- Los cuadros a la vista, con lo que el banco no dibuja: el relleno de las barras y el ícono de rol.
local function cuadros(lista, nombre, marcos)
  local l0, b0, r0, t0
  for _, f in ipairs(lista) do
    local l, b, w, h = f:GetRect()
    l0, b0, r0, t0 = math.min(l0 or l, l), math.min(b0 or b, b), math.max(r0 or 0, l + w), math.max(t0 or 0, b + h)
    local c = f.cuerpo
    for _, barra in ipairs({ c.barra, c.conRecurso and c.recurso or nil }) do
      local col = barra == c.barra and BANDA_COLOR(barra) or { 0.25, 0.5, 0.95 }
      local lo, hi = barra:GetMinMaxValues()
      local v = (hi and hi > lo) and (barra:GetValue() - lo) / (hi - lo) or 0
      if barra.alfaRelleno then barra.alfaRelleno:Hide() end
      if col and v > 0 then
        local t = barra:CreateTexture(nil, "ARTWORK")
        barra.alfaRelleno = t
        t:SetPoint("TOPLEFT", barra, "TOPLEFT", 0, 0)
        t:SetPoint("BOTTOMLEFT", barra, "BOTTOMLEFT", 0, 0)
        t:SetWidth(barra:GetWidth() * math.min(1, v))
        t:SetColorTexture(col[1], col[2], col[3], 1)
      end
    end
    if c.rol:IsShown() then
      local col, a = rolDe(f), c.rol:GetAlpha()
      c.rol:SetTexture("circle")
      c.rol:SetTexCoord(0, 1, 0, 1)
      c.rol:SetVertexColor(col[1], col[2], col[3], a)
    end
  end
  REVISA(l0, nombre .. ": no hay cuadros")
  if not l0 then return end
  local m, alto = 18, Cu.asa and Cu.asa:IsShown() and 40 or 0
  foto(nombre, l0 - m, b0 - m, math.max(r0 - l0, 300) + 2 * m, t0 - b0 + 2 * m + alto, marcos)
end
local function ejemplosALaVista()
  local l, padre = {}, nil
  for _, f in ipairs({ Cu.ancla:GetChildren() }) do
    for _, x in ipairs({ f:GetChildren() }) do if x.alfaEjemplo and x:IsShown() then l[#l + 1] = x padre = f end end
  end
  return l, padre
end

PASO("ver con 40, en los tres acomodos", function()
  for _, a in ipairs({ "rol", "grupos", "compacta" }) do
    Cu.Tamanos.PonerAcomodo(a)
    Cu.Prueba(40)
    TIEMPO_CORTO(0.2)
    local l, padre = ejemplosALaVista()
    REVISA(#l == 40, a .. ": salen " .. #l)
    cuadros(l, "179-banda-40-" .. a, { padre, Cu.asa })
  end
  Cu.Prueba(nil)
end)

PASO("una banda de 25 por rol, con % y caídos", function()
  Cu.Tamanos.PonerAcomodo("rol")
  local NOMBRES = { "Lobato", "Colmillo", "Luna", "Aullido", "Sombra", "Garra", "Brasa", "Trueno", "Escudo", "Niebla", "Hoja", "Ceniza",
    "Rocío", "Acero", "Ámbar", "Rayo", "Eco", "Lince", "Nube", "Vela", "Bruma", "Roble", "Espina", "Nieve", "Cuervo" }
  local g = R.Gente(25)
  for i, p in ipairs(g) do p[1] = NOMBRES[i] p.vida = i == 7 and 0 or (i == 12 and 0) or 55 + (i * 17) % 46 if i % 6 == 0 then p.rol = nil end end
  -- (el banco no trae UnitHealthPercent: sin esto el % no sale en la foto)
  C_CurveUtil = C_CurveUtil or {}
  C_CurveUtil.CreateCurve = function() return { AddPoint = function() end } end
  UnitHealthPercent = function(u, _, c) return UnitHealth(u) / UnitHealthMax(u) * (c and 100 or 1) end
  Cu.ArmarPorcentaje(1)
  N.Set("curacion", "porcentaje", true)
  R.Banda(g)
  R.B.miembros[12].vida = 100
  R.B.miembros[12].fuera = true
  FIRE_EVENT("UNIT_CONNECTION", "raid12")
  local l, padres, visto = {}, {}, {}
  for _, x in ipairs(R.Visibles()) do
    l[#l + 1] = x.b
    if not visto[x.b:GetParent()] then visto[x.b:GetParent()] = true padres[#padres + 1] = x.b:GetParent() end
  end
  cuadros(l, "179-banda-25-porcentaje", padres)
  N.Set("curacion", "porcentaje", false)
  R.Banda(nil)
end)

local function ventana() return rawget(_G, "AlfaOptionsFrame") or (AlfaBase and AlfaBase.UI and AlfaBase.UI.Options and AlfaBase.UI.Options.frame) or (Alfa and Alfa.UI and Alfa.UI.Options and Alfa.UI.Options.frame) end
local function fotoDe(nombre, f, aire, otros)
  local l, b, w, h = f:GetRect()
  local marcos = { f }
  for _, o in ipairs(otros or {}) do marcos[#marcos + 1] = o end
  foto(nombre, l - aire, b - aire, w + 2 * aire, h + 2 * aire, marcos)
end

PASO("la página y su menú", function()
  N.Abrir("curacion")
  TIEMPO(2)
  local v = ventana()
  if not REVISA(v and v:IsShown(), "no abrió la ventana") then return end
  local fila
  local function buscar(f, hondo)
    for _, h in ipairs({ f:GetChildren() }) do
      local d = rawget(h, "alfaDatos")
      if type(d) == "table" and d.titulo == "Acomodo en banda" then fila = h end
      if hondo < 14 then buscar(h, hondo + 1) end
    end
  end
  buscar(v, 0)
  if not REVISA(fila, "no está la fila") then return end
  -- baja hasta que la fila quede a media ventana
  local s = v.Scroll
  s:SetVerticalScroll(math.max(0, s:GetScrollChild():GetTop() - fila:GetTop() - 300))
  TIEMPO_CORTO(0.2)
  fotoDe("179-banda-fila", v, 24)
  FIRE(fila.Control, "OnClick", "LeftButton")
  TIEMPO_CORTO(0.3)
  local m = rawget(_G, "AlfaKitMenu")
  REVISA(m and m:IsShown(), "no abrió el menú")
  if m and m:IsShown() then fotoDe("179-banda-menu", v, 24, { m }) m:Hide() end
end)

PASO("«banda» en el buscador", function()
  local v = ventana()
  Cu.Tamanos.PonerAcomodo("grupos")
  -- (desde la página bajada, como queda al ver la fila)
  N.Ventana.PonerBusqueda("banda")
  TIEMPO(2)
  fotoDe("179-banda-buscador", v, 24)
  N.Ventana.PonerBusqueda("")
  v:Hide()
end)

PASO("lo que contesta al elegir estando solo", function()
  local aviso
  local real = K.Aviso
  K.Aviso = function(o) local a = real(o) if o.id == "curacion.acomodo" then aviso = a end return a end
  Cu.ElegirAcomodo("rol")
  K.Aviso = real
  TIEMPO_CORTO(0.6)
  if REVISA(type(aviso) == "table" and aviso.IsShown and aviso:IsShown(), "no contestó nada") then aviso:SetAlpha(1) fotoDe("179-banda-aviso", aviso, 24) end
end)
PRUEBA_FIN("fotos de la banda 1.7.9")
