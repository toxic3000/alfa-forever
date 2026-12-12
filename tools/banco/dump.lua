-- Every visible region under a frame, in draw order, for the PNG renderer.
-- 1.4.5: en la pantalla (RECT_PANTALLA de mock.lua): con BANCO_ESCALA cada
-- marco mide en sus unidades y aquí se pasa a pixeles, con su letra escalada.
local function enPantalla(f)
  if RECT_PANTALLA then return RECT_PANTALLA(f) end
  return f:GetRect()
end
-- 1.7.2: las líneas (CreateLine) solo se dibujan si la escena lo pide (BANCO_LINEAS = true): las capturas de
-- siempre (tools/regresion.py) no cambian.
local PX, PY = { LEFT = 0, RIGHT = 1, TOPLEFT = 0, BOTTOMLEFT = 0, TOPRIGHT = 1, BOTTOMRIGHT = 1 }, { TOP = 1, BOTTOM = 0, TOPLEFT = 1, TOPRIGHT = 1, BOTTOMLEFT = 0, BOTTOMRIGHT = 0 }
local function punta(p)
  if type(p) ~= "table" or type(p[2]) ~= "table" then return nil end
  local l, b, w, h = enPantalla(p[2])
  local e = ESCALA_EFECTIVA and ESCALA_EFECTIVA(p[2]) or 1
  return l + w * (PX[p[1]] or 0.5) + (p[3] or 0) * e, b + h * (PY[p[1]] or 0.5) + (p[4] or 0) * e
end
local function escala(f) return ESCALA_EFECTIVA and ESCALA_EFECTIVA(f) or 1 end
local LAYER = { BACKGROUND = 1, BORDER = 2, ARTWORK = 3, OVERLAY = 4, HIGHLIGHT = 9 }
local STRATA = { BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6, FULLSCREEN_DIALOG = 7, TOOLTIP = 8 }

-- 1.4.2: el banco no corre el reloj de Anim, así que un fundido (la ventana de
-- la 1.4.0 entra con uno) se quedaba en alfa 0 y la captura salía vacía. Antes
-- de dibujar, cada animación que siga corriendo se lleva a su final.
local function terminarAnimaciones(root, extra)
  local A = rawget(_G, "Alfa")
  local Anim = type(A) == "table" and rawget(A, "Anim")
  if not (Anim and Anim.IsRunning and Anim.Stop) then return end
  local O = A.UI and A.UI.Options
  local lista = { root, O and O.frame, O and O.view }
  for _, e in ipairs(extra or {}) do lista[#lista + 1] = e end
  -- 1.4.8: y las del Kit (K.Animar), que la ventana de Alfa ya usa.
  local Nu = rawget(_G, "AlfaNucleo")
  local K = type(Nu) == "table" and rawget(Nu, "Kit")
  local terminarKit = type(K) == "table" and K.TerminarAnimacion
  local function bajar(f, hondo)
    if type(f) ~= "table" or hondo > 12 then return end
    for _, k in ipairs({ "alpha", "value" }) do
      if Anim.IsRunning(f, k) then pcall(Anim.Stop, f, k) end
    end
    if terminarKit then
      pcall(terminarKit, f, "alpha")
      pcall(terminarKit, f, "valor")
    end
    for _, c in ipairs(rawget(f, "_children") or {}) do
      if c._kind ~= "Texture" and c._kind ~= "FontString" then bajar(c, hondo + 1) end
    end
  end
  for i = 1, #lista do bajar(lista[i], 0) end
end

-- 1.7.0 (A4): con BANCO_FOTO_BOTONES=1, cada botón a la vista con su nombre y su texto, para poner el globo
-- «Busca este botón» de los carteles (tools/cartel.py). Va en una lista aparte (FOTO_BOTONES(entradas)):
-- las entradas que dibuja render.py no cambian.
local FOTO_CON_BOTONES = os and os.getenv and os.getenv("BANCO_FOTO_BOTONES")
local botonesDe = setmetatable({}, { __mode = "k" })
local function textoDe(f)
  for _, c in ipairs(rawget(f, "_children") or {}) do
    if c._kind == "FontString" and c._shown and type(c._text) == "string" and c._text ~= "" then return c._text end
  end
  for _, c in ipairs(rawget(f, "_children") or {}) do
    if c._kind ~= "Texture" and c._kind ~= "FontString" and c._shown then
      local t = textoDe(c)
      if t then return t end
    end
  end
end
function FOTO_BOTONES(entradas) return botonesDe[entradas] end

function DUMP(root, extra)
  terminarAnimaciones(root, extra)
  local out = {}
  local botones = FOTO_CON_BOTONES and {} or nil
  if botones then botonesDe[out] = botones end
  local seq = 0
  local function strataOf(f)
    while f do
      local s = rawget(f, "_strata")
      if s then return STRATA[s] or 3 end
      f = rawget(f, "_parent")
    end
    return 3
  end
  local function clipOf(f)
    while f do
      if rawget(f, "_kind") == "ScrollFrame" or rawget(f, "_clips") then
        local l, b, w, h = enPantalla(f)
        return { l, b, w, h }
      end
      f = rawget(f, "_parent")
    end
    return nil
  end
  local function walk(f, levelBase)
    if not f:IsShown() then return end
    for _, c in ipairs(f._children) do
      local k = c._kind
      if k == "Texture" or k == "FontString" then
        if c._shown and (c._layer ~= "HIGHLIGHT") and not rawget(c, "_esMascara") then
          local l, b, w, h = enPantalla(c)
          seq = seq + 1
          local e = { kind = k, l = l, b = b, w = w, h = h, strata = strataOf(f), level = f:GetFrameLevel(), layer = LAYER[c._layer or "ARTWORK"] or 3,
            sub = c._sub or 0, seq = seq, alpha = (c._alpha or 1) * (f:GetEffectiveAlpha() or 1) }
          if k == "Texture" then
            local vc = c._vc or { 1, 1, 1, 1 }
            e.r, e.g, e.bb, e.a = vc[1], vc[2], vc[3], vc[4] or 1
            e.tex = type(c._tex) == "string" and c._tex or tostring(c._tex)
            local tc = c._tc4
            e.tc = tc
            e.flip = tc and tc[1] == 1 and tc[2] == 0 or false
            e.half = tc and ((tc[1] == 0 and tc[2] == 0.5) and "L" or (tc[1] == 0.5 and tc[2] == 1) and "R") or nil
            local mk = rawget(c, "_mascaras") and c._mascaras[1]
            if mk then
              local ml, mb, mw, mh = enPantalla(mk)
              e.mtex, e.ml, e.mb, e.mw, e.mh = tostring(mk._tex), ml, mb, mw, mh
            end
            local gr = c._grad
            if gr then e.gorient, e.g1, e.g2 = gr[1], gr[2], gr[3] end
          else
            local tc = c._tc or { 1, 1, 1, 1 }
            e.r, e.g, e.bb, e.a = tc[1], tc[2], tc[3], tc[4] or 1
            e.text = c._text or ""
            e.size = (c._font and c._font[2] or 12) * escala(c)
            e.fontpath = c._font and c._font[1] or ""
            e.jh, e.jv = c._jh or "CENTER", c._jv or "MIDDLE"
            e.wrap = c._wrap and true or false
            e.setw = (c._w or 0) * escala(c)
            e.maxl = c._max or 0
            -- la caja del texto: el marco que lo contiene (para avisar si se sale)
            local pl, pb, pw, ph = enPantalla(f)
            e.pl, e.pb, e.pw, e.ph = pl, pb, pw, ph
          end
          local clip = clipOf(c)
          if clip then e.cl, e.cb, e.cw, e.ch = clip[1], clip[2], clip[3], clip[4] end
          out[#out + 1] = e
        end
      elseif k == "Line" then
        local x1, y1 = punta(rawget(c, "_ini"))
        local x2, y2 = punta(rawget(c, "_fin"))
        if rawget(_G, "BANCO_LINEAS") and c._shown and x1 and x2 then
          seq = seq + 1
          local vc = c._vc or { 1, 1, 1, 1 }
          local e = { kind = "Line", l = math.min(x1, x2), b = math.min(y1, y2), w = math.abs(x2 - x1), h = math.abs(y2 - y1),
            strata = strataOf(f), level = f:GetFrameLevel(), layer = LAYER[c._layer or "ARTWORK"] or 3, sub = c._sub or 0, seq = seq,
            alpha = (c._alpha or 1) * (f:GetEffectiveAlpha() or 1), r = vc[1], g = vc[2], bb = vc[3], a = vc[4] or 1,
            x1 = x1, y1 = y1, x2 = x2, y2 = y2, grueso = rawget(c, "_grueso") or 1 }
          local clip = clipOf(c)
          if clip then e.cl, e.cb, e.cw, e.ch = clip[1], clip[2], clip[3], clip[4] end
          out[#out + 1] = e
        end
      else
        if botones and c._shown and (k == "Button" or k == "CheckButton" or rawget(c, "alfaBoton") or rawget(c, "alfaTarjeta")) then
          local l, b, w, h = enPantalla(c)
          if l and w and w > 0 and h and h > 0 then
            botones[#botones + 1] = { nombre = rawget(c, "_name"), texto = textoDe(c), uso = rawget(c, "alfaUso"),
              l = l, b = b, w = w, h = h }
          end
        end
        walk(c)
      end
    end
  end
  walk(root)
  for _, f in ipairs(extra or {}) do if f and f:IsShown() then walk(f) end end
  local l, b, w, h = enPantalla(root)
  return out, l, b, w, h
end
