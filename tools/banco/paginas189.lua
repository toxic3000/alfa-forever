-- 1.8.9 (paginas): ayudante de las escenas de «paginas»: cuenta los botones a la vista de una página
-- (con la misma regla que prueba_botones: lo que se clica, no las tarjetas mudas ni las filas de una lista).
-- Uso: dofile("tools/banco/paginas189.lua") -> P189.Abrir(id), P189.Botones(view), P189.Textos(view).
P189 = {}

local function tieneClic(f)
  local d = rawget(f, "alfaDatos")
  if type(d) == "table" and rawget(f, "Baldosa") and not d.alClic then return false end
  if f._kind == "EditBox" or rawget(f, "psThumb") then return false end
  if rawget(f, "alfaClicable") ~= nil and rawget(f, "Control") then return false end
  local s, h = rawget(f, "_scripts"), rawget(f, "_hooks")
  return (s and (s.OnClick or s.OnMouseUp)) or (h and (h.OnClick or h.OnMouseUp)) and true or false
end

local function etiqueta(b)
  local textos = {}
  local function ver(f, d)
    if d > 4 or #textos >= 2 then return end
    if f._kind == "FontString" and type(f._text) == "string" and f._text ~= "" and f:IsShown() then
      textos[#textos + 1] = (f._text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("\n", " ")):sub(1, 40)
    end
    for _, h in ipairs(rawget(f, "_children") or {}) do ver(h, d + 1) end
  end
  ver(b, 0)
  local t = table.concat(textos, " / ")
  if t == "" then t = b.alfaIcono or b._name or b.alfaClave or "(sin texto)" end
  return tostring(t)
end

-- Los clicables a la vista dentro de `raiz` (de una lista de filas iguales, solo 4).
function P189.Botones(raiz)
  local out = {}
  local function ver(f, d)
    if d > 30 or not f:IsShown() then return end
    local n = 0
    for _, h in ipairs(rawget(f, "_children") or {}) do
      if h._kind ~= "Texture" and h._kind ~= "FontString" and h:IsShown() then
        if tieneClic(h) and h:IsVisible() and h:IsEnabled() ~= false and (h._mouse ~= false or h._kind == "Button") then
          n = n + 1
          if n <= 4 or not h.alfaFila then out[#out + 1] = h end
        end
        ver(h, d + 1)
      end
    end
  end
  if raiz then ver(raiz, 0) end
  return out
end

function P189.Etiquetas(raiz)
  local t = {}
  for _, b in ipairs(P189.Botones(raiz)) do t[#t + 1] = etiqueta(b) end
  return t
end

-- Filas de ajustes a la vista (las que llevan alfaDatos y un control).
function P189.Filas(view)
  local t = {}
  local function rec(f, prof)
    if prof > 20 then return end
    for _, h in ipairs({ f:GetChildren() }) do
      local d = rawget(h, "alfaDatos")
      if type(d) == "table" and rawget(h, "Control") and h:IsVisible() then t[#t + 1] = tostring(d.titulo) end
      rec(h, prof + 1)
    end
  end
  rec(view, 0)
  return t
end

function P189.Abrir(id)
  AlfaNucleo.Abrir(id)
  TIEMPO(3)
  return AlfaNucleo.Ventana.view
end

-- Todos los textos a la vista (para saber si una tarjeta sin botón está o no).
function P189.Textos(raiz)
  local out = {}
  local function ver(f, d)
    if d > 30 or not f:IsShown() then return end
    for _, h in ipairs(rawget(f, "_children") or {}) do
      if h._kind == "FontString" and type(h._text) == "string" and h._text ~= "" and h:IsShown() then out[#out + 1] = h._text end
      if h._kind ~= "Texture" and h._kind ~= "FontString" and h:IsShown() then ver(h, d + 1) end
    end
  end
  if raiz then ver(raiz, 0) end
  return out
end
