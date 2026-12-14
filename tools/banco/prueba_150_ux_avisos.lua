-- Prueba de la 1.5.0: los avisos de Alfa se ven sobre cualquier fondo (UX).
--
-- Toxic, tras jugar la 1.5.0: «el cuadro se medio pierde con la interfaz
-- original». La tarjeta (K.Aviso, Kit/Ventanas.lua) era un panel oscuro con una
-- línea gris: sobre una mazmorra oscura, las barras del juego o su chat se
-- confundía con lo de atrás, y en su lugar de fábrica (TOP -120) caía encima
-- del texto de misión del juego (UIErrorsFrame) y de los efectos de tu blanco.
-- Se revisa:
--   1. La orilla de la tarjeta se separa de cualquier fondo (al menos 3:1,
--      como pide WCAG 1.4.11 a la orilla de un control): o el panel contra el
--      fondo, o su contorno contra el fondo oscurecido por su sombra. Con
--      cada módulo (su color) y sobre un barrido de grises y los fondos de las
--      capturas (pasto, cielo, mazmorra, barras, chat).
--   2. Los textos se leen (las reglas de prueba_letras: 4.5:1 y 7:1 con alto
--      contraste), también el nombre del módulo sobre su banda.
--   3. El título manda: un escalón más grande que el texto.
--   4. Su lugar de fábrica no tapa el texto de misión del juego ni tu blanco
--      con sus efectos (en 1920 x 1080 y en 1365 x 768).
--   5. Un aviso grande del juego arriba (EventToastManagerFrame) empuja la pila hacia abajo.
--   6. Lo de siempre sigue: en combate no atrapan clics, se van al cerrarlos,
--      la sombra no toma el ratón y nada tapa el ratón al final.
PRUEBA_AREA("1.5.0 ux avisos")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
if N.Entrando then N.Entrando = function() return false end end

local function lineal(c)
  c = math.max(0, math.min(1, c or 0))
  return c <= 0.03928 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4
end
local function lum(c) return 0.2126 * lineal(c[1]) + 0.7152 * lineal(c[2]) + 0.0722 * lineal(c[3]) end
local function razon(a, b)
  local la, lb = lum(a), lum(b)
  if la < lb then la, lb = lb, la end
  return (la + 0.05) / (lb + 0.05)
end
local function sobre(c, a, fondo) return { fondo[1] * (1 - a) + c[1] * a, fondo[2] * (1 - a) + c[2] * a, fondo[3] * (1 - a) + c[3] * a } end
local function hex(c) return string.format("%02x%02x%02x", c[1] * 255 + 0.5, c[2] * 255 + 0.5, c[3] * 255 + 0.5) end

local function cerrarTodos()
  for _, a in ipairs(K.Avisos and K.Avisos() or {}) do if a.alfaVivo and a.Cerrar then a:Cerrar() end end
  TIEMPO_CORTO(0.3)
end
local function aviso(o)
  o.pedido, o.lya, o.duracion = true, false, o.duracion or 600
  return K.Aviso(o)
end

---------------------------------------------------------------------------
-- 1. La orilla se separa de cualquier fondo
---------------------------------------------------------------------------
-- Lo que se ve de una textura del banco: su color de vértice y su alfa.
local function color(t)
  local vc = t and rawget(t, "_vc") or { 1, 1, 1, 1 }
  return { vc[1], vc[2], vc[3] }, (vc[4] or 1) * (rawget(t, "_alpha") or 1)
end
local FONDOS = {
  { "pasto", { 0.4, 0.58, 0.24 } }, { "cielo", { 0.68, 0.8, 0.93 } }, { "mazmorra", { 0.035, 0.035, 0.042 } },
  { "barras del juego", { 0.1, 0.09, 0.075 } }, { "chat sobre el mundo", { 0.13, 0.14, 0.1 } },
  { "marco dorado del juego", { 0.62, 0.5, 0.25 } }, { "piedra", { 0.3, 0.29, 0.27 } },
}
for g = 0, 20 do local v = g / 20 FONDOS[#FONDOS + 1] = { ("gris %.2f"):format(v), { v, v, v } } end

PASO("la orilla de cada aviso se separa de cualquier fondo (3:1)", function()
  local firmas = {}
  for clave in pairs(K.FIRMAS or {}) do firmas[#firmas + 1] = clave end
  table.sort(firmas)
  REVISA(#firmas >= 10, "no encontré las firmas de los módulos")
  local malos, peor = {}, nil
  local casos = {}
  for _, f in ipairs(firmas) do casos[#casos + 1] = { modulo = f } end
  casos[#casos + 1] = { modulo = "combate", tono = "peligro" }
  for _, caso in ipairs(casos) do
    cerrarTodos()
    local a = aviso({ modulo = caso.modulo, tono = caso.tono, titulo = "Prueba de orilla", texto = "Sobre cualquier fondo." })
    REVISA(type(a) == "table", "no salió el aviso de " .. caso.modulo)
    if type(a) == "table" then
      local cPanel, aPanel = color(a.caja.fondo.partes[1])
      local cBorde, aBorde = color(a.caja.borde.partes[1])
      local aSombra = 0
      if type(a.Sombra) == "table" and a.Sombra[1] then
        local _, al = color(a.Sombra[1])
        aSombra = al
      end
      for _, fo in ipairs(FONDOS) do
        local fondo = fo[2]
        local panel = sobre(cPanel, aPanel, fondo)
        local borde = sobre(cBorde, aBorde, panel)
        local fuera = sobre({ 0, 0, 0 }, aSombra, fondo)
        local r = math.max(razon(panel, fondo), razon(borde, fuera))
        if not peor or r < peor.r then peor = { r = r, modulo = caso.modulo, fondo = fo[1] } end
        if r < 3 then
          malos[#malos + 1] = ("%s%s sobre %s: %.2f:1 (panel %s, contorno %s)"):format(caso.modulo, caso.tono and (" (" .. caso.tono .. ")") or "",
            fo[1], r, hex(panel), hex(borde))
        end
      end
    end
  end
  if peor then print(("ORILLA: lo peor, %s sobre %s, %.2f:1"):format(peor.modulo, peor.fondo, peor.r)) end
  REVISA(#malos == 0, #malos .. " combinaciones donde el aviso se pierde con el fondo: " .. table.concat(malos, " | ", 1, math.min(#malos, 8)))
  cerrarTodos()
end)

---------------------------------------------------------------------------
-- 2. Los textos se leen (como prueba_letras: el fondo es lo que se pinta
--    debajo del centro del texto, mezclado en su orden, sobre el mundo negro)
---------------------------------------------------------------------------
local CAPA_N = { BACKGROUND = 1, BORDER = 2, ARTWORK = 3, OVERLAY = 4, HIGHLIGHT = 9 }
local function lisa(tex)
  if type(tex) ~= "string" then return false end
  local n = tex:lower():gsub("^.*[/\\]", "")
  return n == "color" or n == "white" or n == "white8x8" or n:find("^cut") ~= nil or n == "ui-tooltip-background"
    or n:find("solid") ~= nil or n:find("^fill") ~= nil
end
local function colorDelTexto(fs)
  local t = fs._text or ""
  local h = t:match("^|c(%x%x%x%x%x%x%x%x)")
  if h then return { tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255, tonumber(h:sub(7, 8), 16) / 255 } end
  local c = fs._tc or { 1, 1, 1, 1 }
  return { c[1], c[2], c[3] }
end
-- -> razón, color del fondo (o nil si debajo hay un dibujo)
local function contrasteDe(fs)
  local cadena = {}
  local f = fs._parent
  while f do cadena[#cadena + 1] = f f = rawget(f, "_parent") end
  local l, b, w, h = fs:GetRect()
  if not (l and w and w > 0) then return nil end
  local cx, cy = l + w / 2, b + h / 2
  local capaTexto = CAPA_N[fs._layer or "ARTWORK"] or 3
  local fondo = { 0, 0, 0 }
  for i = #cadena, 1, -1 do
    local g = cadena[i]
    if g:IsShown() then
      local ga = g:GetEffectiveAlpha() or 1
      local texs = {}
      for _, c in ipairs(rawget(g, "_children") or {}) do
        if c._kind == "Texture" and c._shown and c._layer ~= "HIGHLIGHT" and c._tex ~= nil then
          local capa = CAPA_N[c._layer or "ARTWORK"] or 3
          if i > 1 or capa < capaTexto or (capa == capaTexto and (c._sub or 0) < (fs._sub or 0)) then
            texs[#texs + 1] = { c = c, capa = capa, sub = c._sub or 0, n = #texs }
          end
        end
      end
      table.sort(texs, function(x, y)
        if x.capa ~= y.capa then return x.capa < y.capa end
        if x.sub ~= y.sub then return x.sub < y.sub end
        return x.n < y.n
      end)
      for _, t in ipairs(texs) do
        local c = t.c
        local tl, tb, tw, th = c:GetRect()
        if tl and tw and tw > 0 and th and th > 0 and cx >= tl and cx <= tl + tw and cy >= tb and cy <= tb + th then
          local vc = c._vc or { 1, 1, 1, 1 }
          local a = (c._alpha or 1) * ga * (vc[4] or 1)
          if a > 0.02 then
            if not lisa(c._tex) then
              if a >= 0.5 then return nil end
            else
              fondo = sobre(vc, a, fondo)
            end
          end
        end
      end
    end
  end
  return razon(colorDelTexto(fs), fondo), fondo
end

local function revisarTextos(minimo, cuando)
  local malos = {}
  for _, caso in ipairs({ { "ruta" }, { "bolsas" }, { "pesca" }, { "combate" }, { "mazmorras" }, { "lya" }, { "comodidades" },
    { "combate", "peligro" }, { "talentos" }, { "mundo" } }) do
    cerrarTodos()
    local a = aviso({ modulo = caso[1], tono = caso[2], titulo = "Un título de prueba", texto = "El texto del aviso, en dos renglones si hace falta para verlo." })
    if type(a) == "table" then
      for _, fs in ipairs({ a.Titulo, a.Texto, a.FirmaNombre }) do
        local r, fondo = contrasteDe(fs)
        if r and r + 1e-6 < minimo then
          malos[#malos + 1] = ("%s%s «%s»: %.2f:1 sobre %s"):format(caso[1], caso[2] and ("/" .. caso[2]) or "", tostring(fs._text), r, hex(fondo))
        end
      end
    end
  end
  REVISA(#malos == 0, #malos .. " textos de los avisos se leen mal (" .. cuando .. ", mínimo " .. minimo .. ":1): " .. table.concat(malos, " | ", 1, math.min(#malos, 6)))
  cerrarTodos()
end

PASO("los textos del aviso se leen (4.5:1)", function() revisarTextos(4.5, "normal") end)
PASO("y con alto contraste (7:1)", function()
  local antes = N.Ajuste and N.Ajuste("nucleo.altoContraste")
  if N.PonerAjuste then N.PonerAjuste("nucleo.altoContraste", true) end
  TIEMPO_CORTO(0.3)
  revisarTextos(7, "alto contraste")
  if N.PonerAjuste then N.PonerAjuste("nucleo.altoContraste", antes) end
  TIEMPO_CORTO(0.3)
end)

---------------------------------------------------------------------------
-- 3. El título manda
---------------------------------------------------------------------------
PASO("el título es más grande que el texto (se lee de un vistazo)", function()
  cerrarTodos()
  local a = aviso({ modulo = "ruta", titulo = "3 misiones listas", texto = "Te esperan en Villadorada." })
  if type(a) ~= "table" then REVISA(false, "no salió el aviso") return end
  local _, tt = a.Titulo:GetFont()
  local _, tx = a.Texto:GetFont()
  REVISA((tt or 0) >= (tx or 0) + 2, ("el título (%s) casi no se distingue del texto (%s)"):format(tostring(tt), tostring(tx)))
  -- Y uno largo en dos renglones no se corta (baja un escalón si hace falta).
  cerrarTodos()
  local largo = aviso({ modulo = "ruta", titulo = "Un título muy largo de un aviso que en alemán ocuparía casi tres renglones completos en la tarjeta",
    texto = "Y su texto." })
  if type(largo) == "table" then
    local w = K.AnchoTexto(largo.Titulo)
    local _, tam = largo.Titulo:GetFont()
    local lineas = math.ceil(w / math.max(1, largo.Titulo:GetWidth()))
    REVISA(lineas <= 3, "el título largo no cabe ni bajando la letra")
    REVISA(largo.Titulo:GetBottom() >= largo:GetBottom(), "el título largo se sale de su aviso")
    print(("TITULO LARGO: %d px de letra, %d renglones"):format(tam or 0, lineas))
  end
  cerrarTodos()
end)

---------------------------------------------------------------------------
-- 4. El lugar de fábrica no tapa lo del juego
---------------------------------------------------------------------------
-- De referencia/: UIErrorsFrame (TOP 0, -122; 512 x 60; el texto de misión) y
-- TargetFrame (TOPLEFT 250, -4; 232 x 100) con dos filas de efectos y el
-- blanco de tu blanco (hasta -164, 290 de ancho).
local function rectJuego(w, h)
  return {
    { "el texto de misión del juego (UIErrorsFrame)", w / 2 - 256, h - 122 - 60, 512, 60 },
    { "tu blanco con sus efectos (TargetFrame)", 250, h - 164, 290, 160 },
  }
end
local function seEnciman(l1, b1, w1, h1, l2, b2, w2, h2)
  return l1 < l2 + w2 and l1 + w1 > l2 and b1 < b2 + h2 and b1 + h1 > b2
end
PASO("en su lugar de fábrica la pila no tapa el texto de misión ni tu blanco", function()
  if K.MovibleVolver then pcall(K.MovibleVolver, "avisos") end
  for _, tam in ipairs({ { 1920, 1080 }, { 1365, 768 } }) do
    PANTALLA_SIMULADA(tam[1], tam[2])
    cerrarTodos()
    local a1 = aviso({ modulo = "ruta", titulo = "3 misiones listas para entregar", texto = "Te esperan en Villadorada.",
      accion = { texto = "Llévame", alClic = function() end } })
    local a2 = aviso({ modulo = "bolsas", titulo = "Tus bolsas casi llenas", texto = "Te quedan 2 espacios." })
    for _, a in ipairs({ a1, a2 }) do
      if type(a) == "table" then
        local l, b, w, h = a:GetRect()
        for _, j in ipairs(rectJuego(tam[1], tam[2])) do
          REVISA(not seEnciman(l, b, w, h, j[2], j[3], j[4], j[5]),
            ("a %dx%d el aviso «%s» tapa %s"):format(tam[1], tam[2], tostring(a.Titulo._text), j[1]))
        end
        REVISA(l >= -0.5 and l + w <= tam[1] + 0.5 and b >= -0.5, ("a %dx%d el aviso se sale de la pantalla"):format(tam[1], tam[2]))
      end
    end
  end
  PANTALLA_SIMULADA(1920, 1080)
  cerrarTodos()
end)

---------------------------------------------------------------------------
-- 5. Un aviso grande del juego arriba empuja la pila
---------------------------------------------------------------------------
PASO("un aviso grande del juego (subir de nivel, un logro) empuja la pila hacia abajo", function()
  local toast = rawget(_G, "EventToastManagerFrame")
  if not toast then
    toast = CreateFrame("Frame", "EventToastManagerFrame", UIParent)
    toast:SetSize(418, 72)
    toast:SetPoint("TOP", UIParent, "TOP", 0, -190)
  end
  toast:Hide()
  cerrarTodos()
  local a = aviso({ modulo = "ruta", titulo = "Antes del aviso del juego", texto = "Una línea." })
  toast:Show()
  if K.RecolocarAvisos then K.RecolocarAvisos() end
  local b = aviso({ modulo = "pesca", titulo = "Con el aviso del juego", texto = "Otra línea." })
  for _, x in ipairs({ a, b }) do
    if type(x) == "table" and x:IsShown() then
      local l, bo, w, h = x:GetRect()
      local tl, tb, tw, th = toast:GetRect()
      REVISA(not seEnciman(l, bo, w, h, tl, tb, tw, th), "un aviso de Alfa queda encima del aviso grande del juego: " .. tostring(x.Titulo._text))
    end
  end
  toast:Hide()
  if K.RecolocarAvisos then K.RecolocarAvisos() end
  if type(a) == "table" and type(b) == "table" then
    REVISA(b:GetTop() >= a:GetTop() - 0.5, "al irse el aviso del juego, la pila no vuelve a su lugar")
  end
  cerrarTodos()
end)

---------------------------------------------------------------------------
-- En cada estilo (Alfa, Clásico WoW, Cristal, nocturno, Fogata) se arma sin
-- errores y, en los de la casa, la orilla se separa de lo oscuro y de lo claro.
---------------------------------------------------------------------------
PASO("en cada estilo el aviso se arma y se separa del fondo", function()
  local antes = K.Estilo and K.Estilo() or "alfa"
  for _, e in ipairs(K.ESTILOS or {}) do
    K.SetEstilo(e.id)
    TIEMPO_CORTO(0.3)
    cerrarTodos()
    local a = aviso({ modulo = "mazmorras", titulo = "Estilo " .. e.id, texto = "Una línea." })
    REVISA(type(a) == "table" and a:IsShown(), "en el estilo " .. e.id .. " no salió el aviso")
    if type(a) == "table" and e.id ~= "clasico" then
      local cPanel, aPanel = color(a.caja.fondo.partes[1])
      local cBorde, aBorde = color(a.caja.borde.partes[1])
      local _, aSombra = color(a.Sombra and a.Sombra[1])
      for _, fondo in ipairs({ { 0.035, 0.035, 0.042 }, { 0.1, 0.09, 0.075 }, { 0.4, 0.58, 0.24 }, { 0.68, 0.8, 0.93 } }) do
        local panel = sobre(cPanel, aPanel, fondo)
        local r = math.max(razon(panel, fondo), razon(sobre(cBorde, aBorde, panel), sobre({ 0, 0, 0 }, a.Sombra and aSombra or 0, fondo)))
        REVISA(r >= 3, ("en el estilo %s el aviso se pierde sobre %s (%.2f:1)"):format(e.id, hex(fondo), r))
      end
    end
  end
  K.SetEstilo(antes)
  TIEMPO_CORTO(0.3)
  cerrarTodos()
end)

---------------------------------------------------------------------------
-- 6. Lo de siempre sigue
---------------------------------------------------------------------------
PASO("la sombra no toma el ratón; en combate no atrapan clics; se van al cerrarlos", function()
  cerrarTodos()
  local a = aviso({ modulo = "ruta", titulo = "Un aviso", texto = "Con su botón.", accion = { texto = "Ir", alClic = function() end } })
  if type(a) ~= "table" then REVISA(false, "no salió el aviso") return end
  -- La sombra son texturas de la tarjeta, fuera de ella (ni marcos ni ratón).
  if type(a.Sombra) == "table" then
    local l, b, w, h = a:GetRect()
    for _, t in ipairs(a.Sombra) do
      REVISA(t._kind == "Texture", "una pieza de la sombra no es una textura")
      local tl, tb, tw, th = t:GetRect()
      REVISA(not (tl >= l + 0.5 and tl + tw <= l + w - 0.5 and tb >= b + 0.5 and tb + th <= b + h - 0.5), "una pieza de la sombra queda dentro de la tarjeta")
    end
  end
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  -- 1.7.8 (pelea): en combate el cuerpo no atrapa clics, pero su X sí (se puede cerrar en plena pelea).
  REVISA(not a:IsMouseEnabled() and a.BotonCerrar:IsMouseEnabled(), "en combate el aviso atrapa clics (o su X no lo cierra)")
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  REVISA(a:IsMouseEnabled(), "al acabar el combate el aviso no toma el ratón otra vez")
  a:Cerrar()
  TIEMPO_CORTO(0.3)
  REVISA(not a.alfaVivo, "el aviso no se fue al cerrarlo")
end)

PASO("al final, nada tapa el ratón", function() cerrarTodos() TIEMPO(5) RATON_LIMPIO("tras los avisos") end)

PRUEBA_FIN()
