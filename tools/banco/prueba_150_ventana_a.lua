-- Prueba de la 1.5.0: la piel y la paleta del Kit (paquete 2, bifurcación A).
--
-- La ventana de Alfa deja el tema del motor: la paleta (K.Color y compañía),
-- la piel de cada marco (K.Piel.Pintar), las formas cortadas, los bordes, la
-- banda, los velos y el arte de Clásico WoW salen del Kit. Toxic quiere que se
-- vea IGUAL: aquí se arma cada pieza con el tema del motor y con el Kit, en
-- los cinco estilos y con cada opción de accesibilidad, y se comparan color
-- por color y textura por textura. También: la letra en 3 escalones (U24) y el
-- repintado de solo lo que se ve (O14).
PRUEBA_AREA("1.5.0 piel y paleta del Kit")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local Th = A and A.Theme
local Pi = K.Piel
-- 1.5.0 (oleada 3, D): estos pasos comparan el Kit con el tema del motor (Theme.lua), pieza por
-- pieza. Sin Polestar el tema del motor ya no existe (lo retiró A): el Kit es lo único que pinta
-- y lo que se compara ya no está. Con el tema del motor cargado siguen corriendo igual.
local TEMA_MOTOR = type(Th) == "table" and rawget(Th, "Wash") ~= nil
local function PASO_TEMA(nombre, fn, ...)
  if TEMA_MOTOR then return PASO(nombre, fn, ...) end
  RETIRADO("Kit contra el tema del motor: " .. nombre, "prueba_150_ventana_b.lua, prueba_letras.lua y galeria150_accesibilidad.lua (el Kit solo)")
end

local fmt = string.format
-- En el banco STANDARD_TEXT_FONT es un comodín (no existe): el tema lo pasa
-- tal cual y el Kit cae a la letra del juego. En el juego son la misma.
local JUEGO = "Fonts\\FRIZQT__.TTF"
local function letra(a) if type(a) ~= "string" or a == "comodin" then return JUEGO end return a end

-- Corre fn con unos ajustes y los devuelve como estaban.
local function con(cambios, fn)
  local antes = {}
  for ruta, v in pairs(cambios) do antes[ruta] = { N.Ajuste(ruta) } end
  for ruta, v in pairs(cambios) do if v == "nil" then N.PonerAjuste(ruta, nil) else N.PonerAjuste(ruta, v) end end
  local ok, err = pcall(fn)
  for ruta, v in pairs(antes) do N.PonerAjuste(ruta, v[1]) end
  if not ok then error(err, 0) end
end

local function cerca(a, b) return type(a) == "number" and type(b) == "number" and math.abs(a - b) < 1e-6 end
local function mismoColor(c1, c2)
  if type(c1) ~= "table" or type(c2) ~= "table" then return false end
  for i = 1, 4 do if not cerca(c1[i] or 1, c2[i] or 1) then return false end end
  return true
end

-- Los aspectos a comparar (al menos 12; los cinco estilos y su accesibilidad).
local ASPECTOS = {
  { nombre = "Alfa de fábrica", t = {} },
  { nombre = "Clásico WoW", t = { ["ui.skin"] = "classic" } },
  { nombre = "Cristal", t = { ["ui.skin"] = "cristal" } },
  { nombre = "nocturno", t = { ["ui.skin"] = "nocturno" } },
  { nombre = "Fogata", t = { ["ui.skin"] = "fogata" } },
  { nombre = "Noche", t = { ["ui.scheme"] = "night" } },
  { nombre = "Pizarra con brillo", t = { ["ui.scheme"] = "graphite", ["ui.brightness"] = 0.4 } },
  { nombre = "fondo propio", t = { ["ui.bgColor"] = { 0.3, 0.1, 0.2 } } },
  { nombre = "acento propio y borde de acento", t = { ["ui.accent"] = { 0.2, 0.5, 0.9 }, ["ui.borderAccent"] = true } },
  { nombre = "acento de clase en Cristal", t = { ["ui.skin"] = "cristal", ["ui.classAccent"] = true } },
  { nombre = "acento de clase en Clásico", t = { ["ui.skin"] = "classic", ["ui.classAccent"] = true } },
  { nombre = "alto contraste", t = { ["nucleo.altoContraste"] = true } },
  { nombre = "alto contraste en Cristal", t = { ["ui.skin"] = "cristal", ["nucleo.altoContraste"] = true } },
  { nombre = "daltonismo", t = { ["nucleo.daltonico"] = true } },
  { nombre = "daltonismo en Clásico", t = { ["ui.skin"] = "classic", ["nucleo.daltonico"] = true } },
  { nombre = "bando", t = { ["nucleo.bando"] = true } },
  { nombre = "bando en Fogata con alto contraste", t = { ["ui.skin"] = "fogata", ["nucleo.bando"] = true, ["nucleo.altoContraste"] = true } },
  { nombre = "borde y flecha propios", t = { ["ui.borderColor"] = { 0.9, 0.2, 0.1 }, ["nav.arrowColor"] = { 0.1, 0.8, 0.9 }, ["nav.arrowNearColor"] = { 1, 1, 0 } } },
  { nombre = "letra grande y texto 120 %", t = { ["nucleo.letraGrande"] = true, ["ui.textSize"] = 1.2 } },
  { nombre = "letra del juego, sin borde ni sombra", t = { ["ui.font"] = "game", ["ui.border"] = false, ["ui.shadow"] = false, ["ui.bgOpacity"] = 0.6 } },
  { nombre = "Fira y borde grueso", t = { ["ui.font"] = "fira", ["ui.borderSize"] = 3, ["ui.band"] = false } },
}

PASO_TEMA("la paleta del Kit no le pide nada al tema del motor", function()
  -- Sin el tema: el Kit sigue dando sus colores.
  local guardado = A.Theme
  A.Theme = nil
  local ok, r = pcall(function() K.EnsuciarPaleta() local r = K.Color("acento") return r end)
  A.Theme = guardado
  K.EnsuciarPaleta()
  REVISA(ok and type(r) == "number", "sin el tema del motor el Kit no da colores: " .. tostring(r))
  REVISA(type(K.Paleta) == "function" and type(K.Retoque) == "function" and type(K.Refrescar) == "function",
    "faltan K.Paleta, K.Retoque o K.Refrescar")
end)

local ROLES = { "hero", "pagina", "display", "title", "heading", "body", "label", "note", "small", "number", "caption", "goal", "name", "mono" }
local LAVADOS = { "border", "divider", "hover", "selected", "progress", "track", "toggle", "box", "thumb", "swatch", "chip", "watermark", "mover", "algo" }
local METRICAS = { "row", "menuRow", "buttonH", "buttonPad", "dropdownW", "dropdownH", "chevron", "sliderW", "valueW", "checkbox", "shellW", "guideRow" }

for _, asp in ipairs(ASPECTOS) do
  PASO_TEMA("la paleta del Kit es la del tema: " .. asp.nombre, function()
    con(asp.t, function()
      local pt, pk = Th.Palette(), K.Paleta()
      local malos = {}
      for nombre, c in pairs(pt) do
        if type(c) == "table" and not mismoColor(c, pk[nombre]) then malos[#malos + 1] = nombre end
      end
      for nombre in pairs(pk) do if pt[nombre] == nil then malos[#malos + 1] = nombre .. " (de más)" end end
      table.sort(malos)
      REVISA(#malos == 0, "colores distintos: " .. table.concat(malos, ", "))
      -- Lo que se pregunta de la paleta.
      local r1, g1, b1 = Th.Accent()
      local r2, g2, b2 = K.Acento()
      REVISA(cerca(r1, r2) and cerca(g1, g2) and cerca(b1, b2), "el acento no es el mismo")
      for _, n in ipairs({ "accent", "text", "textDim", "quest", "classText", "windowBorder" }) do
        REVISA(Th.Hex(n) == K.Hex(n), "Hex distinto en " .. n)
      end
      for _, n in ipairs(LAVADOS) do
        REVISA(mismoColor({ Th.Wash(n) }, { K.Lavado(n) }), "lavado distinto: " .. n)
      end
      REVISA(mismoColor(Th.LightestGround(), K.FondoMasClaro()), "el fondo más claro no es el mismo")
      REVISA(mismoColor({ Th.AccentGround(0.2) }, { K.FondoAcento(0.2) }), "el fondo de acento no es el mismo")
      REVISA(mismoColor({ Th.Legible(0.4, 0.1, 0.1) }, { K.Legible(0.4, 0.1, 0.1) }), "K.Legible(r, g, b) no es Theme.Legible")
      local c1, c2 = Th.Clase(), K.Clase()
      REVISA(c1.hex == c2.hex and c1.archivo == c2.archivo and mismoColor(c1.texto, c2.texto), "la clase no es la misma")
      REVISA(Th.EstiloKey() == K.Estilo() and Th.SchemeKey() == K.Esquema() and Th.SkinKey() == Pi.Clave(),
        fmt("estilo %s/%s, esquema %s/%s", Th.EstiloKey(), K.Estilo(), Th.SchemeKey(), K.Esquema()))
      local s1, t1 = Th.WindowBorder()
      local s2, t2 = K.BordeVentana()
      REVISA(s1 == s2 and t1 == t2 and cerca(Th.GroundAlpha(), K.AlfaFondo()) and Th.ShowsBand() == K.ConBanda(),
        "borde, opacidad o banda de la ventana distintos")
      REVISA((Th.Kit() ~= nil) == (Pi.Juego() ~= nil) and Th.GameSkin() == Pi.DelJuego(), "la piel del juego no coincide")
      for _, m in ipairs(METRICAS) do REVISA(Th.Metric(m, 77) == Pi.Metrica(m, 77), "medida distinta: " .. m) end
      for _, i in ipairs({ "bug", "icon-goto", "close" }) do REVISA(Th.Icon(i) == Pi.Icono(i), "ícono distinto: " .. i) end
      for _, rol in ipairs(ROLES) do
        local a1, t1b, f1 = Th.FontSpec(rol)
        local a2, t2b, f2 = K.Letra(rol)
        a1, a2 = letra(a1), letra(a2)
        REVISA(a1 == a2 and t1b == t2b and (f1 or "") == (f2 or ""), fmt("letra de %s: %s %s / %s %s", rol, tostring(a1), tostring(t1b), tostring(a2), tostring(t2b)))
      end
    end)
  end)
end

PASO_TEMA("lo demás de la piel es igual", function()
  for _, v in ipairs({ "accept", "goto", "wait", "cast", "algoNuevo" }) do
    REVISA(Th.VerbIcon(v) == Pi.IconoVerbo(v), "ícono del verbo " .. v)
  end
  local a = { Th.BandCoords(600, 76, 10) }
  local b = { Pi.CoordsBanda(600, 76, 10) }
  REVISA(cerca(a[2], b[2]) and cerca(a[3], b[3]) and cerca(a[4], b[4]), "las coordenadas de la banda")
  REVISA(Th.BAND_H == Pi.ALTO_BANDA, "el alto de la banda")
  for k, v in pairs(Th.CUT) do REVISA(Pi.CORTE[k] == v, "el corte " .. k) end
  local e1, e2 = Th.SchemeChoices(), Pi.Esquemas()
  REVISA(#e1 == #e2, "los esquemas para elegir")
  for i = 1, #e1 do REVISA(e1[i].value == e2[i].value and e1[i].text == e2[i].text, "esquema " .. i) end
  local p1, p2 = Th.SkinChoices(), Pi.Pieles()
  REVISA(#p1 == #p2, "los estilos para elegir")
  for i = 1, #p1 do REVISA(p1[i].value == p2[i].value and p1[i].text == p2[i].text, "estilo " .. i) end
end)

---------------------------------------------------------------------------
-- Gemelos: la misma pieza con el tema y con el Kit, en el mismo lugar.
---------------------------------------------------------------------------
local function plano(m)
  local e, l0, b0 = DUMP(m)
  local out = {}
  for i, x in ipairs(e) do
    out[i] = fmt("%s|%s|%d|%d|%d|%d|%.3f|%.3f|%.3f|%.3f|%.3f|%s|%s|%s|%s|%s|%s",
      x.kind, tostring(x.tex or x.text), math.floor(x.l - l0 + 0.5), math.floor(x.b - b0 + 0.5), math.floor(x.w + 0.5), math.floor(x.h + 0.5),
      x.r or 0, x.g or 0, x.bb or 0, x.a or 0, x.alpha or 0, tostring(x.layer), tostring(x.sub), x.kind == "FontString" and letra(x.fontpath) or "",
      tostring(x.size), tostring(x.jh), tostring(x.level and (x.level - m:GetFrameLevel())))
  end
  table.sort(out)
  return out
end
local function iguales(a, b, que)
  local ta, tb = plano(a), plano(b)
  local n = math.max(#ta, #tb)
  for i = 1, n do
    if ta[i] ~= tb[i] then
      REVISA(false, fmt("%s: distinto en la pieza %d de %d/%d\n   tema: %s\n   kit:  %s", que, i, #ta, #tb, tostring(ta[i]), tostring(tb[i])))
      return
    end
  end
  -- (los dos vacíos vale: lo del juego que el banco no dibuja, como los cuadros con BackdropTemplate)
end

local n = 0
local function gemelo(tipo, w, h, preparar)
  n = n + 1
  local a = CreateFrame(tipo or "Frame", "AlfaGemeloTema" .. n, UIParent)
  local b = CreateFrame(tipo or "Frame", "AlfaGemeloKit" .. n, UIParent)
  for _, f in ipairs({ a, b }) do
    f:SetSize(w or 200, h or 40)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    f:SetFrameLevel(10)
    if preparar then preparar(f) end
  end
  return a, b
end

local TIPOS = {
  { "window" }, { "window", nil, function(f) f.psBgAlpha = 0.5 end, "ventana medio clara" },
  { "window", nil, function(f) f.psTop = true f.psTitle = "Alfa" end, "ventana principal" },
  { "window", nil, function(f) f.psGuide = true end, "ventana de guía" },
  { "window", nil, function(f) f.psBare = true end, "ventana desnuda" },
  { "window", nil, function(f) f.psCut = { 6, 0 } end, "ventana con corte propio" },
  { "panel" }, { "sidebar" }, { "inset" }, { "button", "Button" },
  { "button", "Button", function(f) f.psTextButton = true end, "botón de texto" },
  { "dropdown", "Button" }, { "tile", "Button" }, { "editbox", "EditBox" },
  { "editbox", "EditBox", function(f) f.psFocused = true end, "caja con foco" },
  { "checkbox", "CheckButton" }, { "checkbox", "CheckButton", function(f) f.psOnWorld = true end, "casilla sobre el mundo" },
  { "tab", "Button" }, { "tab", "Button", function(f) f.psSelected = true end, "pestaña elegida" },
  { "close", "Button" }, { "rareza" },
}

local ESTILOS = { "alfa", "classic", "cristal", "nocturno", "fogata" }
for _, piel in ipairs(ESTILOS) do
  PASO_TEMA("cada marco se pinta igual que con el tema: " .. piel, function()
    con({ ["ui.skin"] = piel }, function()
      for _, t in ipairs(TIPOS) do
        local a, b = gemelo(t[2], 220, 44, t[3])
        Th.Skin(a, t[1])
        Pi.Pintar(b, t[1])
        iguales(a, b, piel .. " / " .. (t[4] or t[1]))
        REVISA(Pi.Tipo(b) == t[1], "Pi.Tipo no recuerda el tipo " .. t[1])
        a:Hide() b:Hide()
      end
      -- La barra de desplazamiento con su pulgar.
      local a, b = gemelo("Frame", 6, 200, function(f)
        f.thumb = f:CreateTexture(nil, "OVERLAY")
        f.thumb:SetSize(2, 40)
        f.thumb:SetPoint("TOP", f, "TOP", 0, -10)
      end)
      Th.Skin(a, "scrollbar")
      Pi.Pintar(b, "scrollbar")
      iguales(a, b, piel .. " / barra de desplazamiento")
      a:Hide() b:Hide()
    end)
  end)
end

PASO_TEMA("al cambiar de estilo se repinta igual (y al volver)", function()
  local pares = {}
  for _, t in ipairs(TIPOS) do
    local a, b = gemelo(t[2], 220, 44, t[3])
    Th.Skin(a, t[1])
    Pi.Pintar(b, t[1])
    pares[#pares + 1] = { a, b, t[4] or t[1] }
  end
  for _, piel in ipairs({ "classic", "cristal", "alfa", "classic", "fogata" }) do
    N.PonerAjuste("ui.skin", piel)
    for _, p in ipairs(pares) do iguales(p[1], p[2], "tras pasar a " .. piel .. " / " .. p[3]) end
  end
  N.PonerAjuste("ui.skin", nil)
  for _, p in ipairs(pares) do iguales(p[1], p[2], "de vuelta / " .. p[3]) p[1]:Hide() p[2]:Hide() end
  -- Pestaña elegida y caja con foco, cambiando en vivo.
  local a, b = gemelo("Button", 120, 30)
  Th.Skin(a, "tab") Pi.Pintar(b, "tab")
  Th.SetTabSelected(a, true) Pi.PestanaElegida(b, true)
  iguales(a, b, "pestaña que pasa a elegida")
  local c, d = gemelo("EditBox", 160, 28)
  Th.Skin(c, "editbox") Pi.Pintar(d, "editbox")
  Th.SetFocused(c, true) Pi.Enfocada(d, true)
  iguales(c, d, "caja que toma el foco")
  a:Hide() b:Hide() c:Hide() d:Hide()
end)

PASO_TEMA("formas, bordes, banda y velos iguales", function()
  for _, piel in ipairs({ "alfa", "classic" }) do
    con({ ["ui.skin"] = piel }, function()
      local a, b = gemelo()
      local fa = Th.CutShape(a, 8, 4, "ARTWORK", 2) fa:SetColor(0.2, 0.4, 0.6, 0.8)
      local fb = Pi.Forma(b, 8, 4, "ARTWORK", 2) fb:SetColor(0.2, 0.4, 0.6, 0.8)
      iguales(a, b, piel .. " / forma")
      fa:SetCut(3, 0) fb:SetCut(3, 0)
      iguales(a, b, piel .. " / forma con otro corte")
      fa:Hide() fb:Hide()
      Th.CutBorder(a, 6, 6, 1, 0, 0, 1, nil, 3) Pi.Borde(b, 6, 6, 1, 0, 0, 1, nil, 3)
      iguales(a, b, piel .. " / borde cortado de 3")
      Th.Border(a, 0, 1, 0, 0.5, nil, 2) Pi.BordeRecto(b, 0, 1, 0, 0.5, nil, 2)
      iguales(a, b, piel .. " / borde recto de 2")
      a:Hide() b:Hide()
      local c, d = gemelo()
      local ba = Th.Band(c, "BACKGROUND", -5) local bb = Pi.Banda(d, "BACKGROUND", -5)
      for _, x in ipairs({ { ba, c }, { bb, d } }) do
        x[1]:SetAllPoints(x[2])
        x[1]:SetTexCoord(Th.BandCoords(200, 40))
      end
      local ea = Th.Band(c, "BACKGROUND", -3, true) local eb = Pi.Banda(d, "BACKGROUND", -3, true)
      ea:SetPoint("TOPLEFT", c, "TOPLEFT") ea:SetSize(50, 20)
      eb:SetPoint("TOPLEFT", d, "TOPLEFT") eb:SetSize(50, 20)
      iguales(c, d, piel .. " / banda (y la de respaldo del arte)")
      c:Hide() d:Hide()
      local e, f = gemelo()
      local va, vb = Th.Scrim(e, 24), Pi.Velo(f, 24)
      va:SetAllPoints(e) vb:SetAllPoints(f)
      Th.PaintScrim(va, 0.7) Pi.PintarVelo(vb, 0.7)
      REVISA(va.psClear == vb.psClear, "el velo no deja la misma orilla clara")
      local sa, sb = Th.TextShade(e, 12, 6), Pi.SombraTexto(f, 12, 6)
      sa.parts[1]:SetPoint("CENTER", e, "CENTER") sa.parts[1]:SetSize(80, 14)
      sb.parts[1]:SetPoint("CENTER", f, "CENTER") sb.parts[1]:SetSize(80, 14)
      Th.PaintScrim(sa, 0.5) Pi.PintarVelo(sb, 0.5)
      iguales(e, f, piel .. " / velo y sombra de texto")
      e:Hide() f:Hide()
    end)
  end
end)

PASO_TEMA("el arte de Clásico WoW para las piezas, igual", function()
  con({ ["ui.skin"] = "classic" }, function()
    -- Casilla en lugar de interruptor.
    local a, b = gemelo()
    Th.KitCheck(a, a, a, true) Pi.JuegoCasilla(b, b, b, true)
    iguales(a, b, "casilla del juego")
    Th.KitHide(a, "toggle") Pi.JuegoOcultar(b, "toggle")
    iguales(a, b, "casilla escondida")
    a:Hide() b:Hide()
    -- Barra deslizante.
    local c, d = gemelo()
    for _, f in ipairs({ c, d }) do
      f.s = CreateFrame("Slider", nil, f) f.s:SetAllPoints(f)
      f.p = f.s:CreateTexture(nil, "OVERLAY") f.p:SetPoint("CENTER", f.s, "CENTER")
    end
    REVISA(Th.KitSlider(c, c.s, c.p) == Pi.JuegoDeslizador(d, d.s, d.p), "la barra deslizante del juego")
    iguales(c, d, "barra deslizante del juego")
    c:Hide() d:Hide()
    -- Flecha del desplegable, fila resaltada, pestaña, botón de ícono, barra de avance.
    local e, f = gemelo("Button", 120, 28)
    for _, x in ipairs({ e, f }) do
      x.flecha = x:CreateTexture(nil, "ARTWORK") x.flecha:SetPoint("RIGHT")
      x.Label = x:CreateFontString(nil, "OVERLAY") K.Letra(x.Label, "label") x.Label:SetText("Pestaña")
    end
    Th.KitDropArrow(e.flecha) Pi.JuegoFlecha(f.flecha)
    Th.KitRowLit(e, true, "rowLit") Pi.JuegoFila(f, true, "rowLit")
    Th.KitRowLit(e, true, "navLit", 6) Pi.JuegoFila(f, true, "navLit", 6)
    Th.KitTab(e, true, e.Label) Pi.JuegoPestana(f, true, f.Label)
    iguales(e, f, "flecha, filas y pestaña elegida del juego")
    Th.KitTab(e, false, e.Label) Pi.JuegoPestana(f, false, f.Label)
    Th.KitRowLit(e, false, "rowLit") Pi.JuegoFila(f, false, "rowLit")
    iguales(e, f, "pestaña sin elegir y fila sin resaltar")
    e:Hide() f:Hide()
    local g, h = gemelo("Button", 24, 24)
    for _, x in ipairs({ g, h }) do
      x.Icon = x:CreateTexture(nil, "ARTWORK") x.Icon:SetAllPoints(x) x.Icon:SetTexture(K.Medio("chevron-left"))
      x.psFramed, x.psIconName = "red", "chevron-left"
    end
    REVISA(Th.KitIconButton(g) == Pi.JuegoBotonIcono(h), "el botón de ícono del juego")
    iguales(g, h, "botón de página del juego")
    g.psIconName, h.psIconName = "close", "close"
    Th.KitIconButton(g) Pi.JuegoBotonIcono(h)
    iguales(g, h, "botón de cerrar del juego")
    g:Hide() h:Hide()
    local i, j = gemelo("StatusBar", 200, 12)
    for _, x in ipairs({ i, j }) do
      x:SetStatusBarTexture(K.Medio("white")) x:SetMinMaxValues(0, 1) x:SetValue(0.4)
      x.Bg = x:CreateTexture(nil, "BACKGROUND") x.Bg:SetAllPoints(x)
    end
    REVISA(Th.KitStatus(i) == Pi.JuegoEstado(j), "la barra de avance del juego")
    iguales(i, j, "barra de avance del juego")
    i:Hide() j:Hide()
  end)
  -- En la casa no dibujan nada.
  REVISA(Pi.Juego() == nil and Pi.JuegoFlecha(UIParent:CreateTexture()) == false, "en la casa el arte del juego no debía salir")
end)

---------------------------------------------------------------------------
-- O14: un cambio de aspecto pinta ya solo lo que se ve.
---------------------------------------------------------------------------
PASO("O14: lo que está cerrado se pinta al abrirse, no antes", function()
  local abierta = CreateFrame("Frame", nil, UIParent)
  local cerrada = CreateFrame("Frame", nil, UIParent)
  local adentro = CreateFrame("Frame", nil, cerrada)
  cerrada:Hide()
  local veces = { abierta = 0, cerrada = 0, texto = 0 }
  local t1 = abierta:CreateTexture()
  local t2 = adentro:CreateTexture()
  local fs = adentro:CreateFontString()
  REVISA(type(K.Dormidos) == "function", "K.Repintar no sabe esperar a lo que no se ve (falta K.Dormidos)")
  K.Pintar(t1, function() veces.abierta = veces.abierta + 1 end)
  K.Pintar(t2, function(t) veces.cerrada = veces.cerrada + 1 t:SetVertexColor(K.Color("acento")) end)
  K.Pintar(fs, function() veces.texto = veces.texto + 1 end)
  N.PonerAjuste("ui.skin", "fogata")
  REVISA(veces.abierta == 2, "lo que se ve no se repintó: " .. veces.abierta)
  REVISA(veces.cerrada == 1, "lo de una ventana cerrada se repintó sin abrirla: " .. veces.cerrada)
  -- (1.7.2: un texto que no se ve, tampoco en el clic: en el fondo, o al medirlo; prueba_172_estilo)
  REVISA(veces.texto == 1, "un texto que no se ve se pintó en el clic: " .. veces.texto)
  K.TerminarFondo()
  REVISA(veces.texto == 2, "el fondo no pintó el texto que no se ve: " .. veces.texto)
  N.PonerAjuste("ui.skin", nil)
  REVISA(veces.cerrada == 1, "otro cambio con la ventana cerrada la repintó")
  cerrada:Show()
  REVISA(veces.cerrada == 2, "al abrir la ventana no se pintó lo que esperaba: " .. veces.cerrada)
  local r = select(1, t2:GetVertexColor())
  local ra = K.Color("acento")
  REVISA(math.abs((r or 0) - ra) < 1e-6, "lo que esperaba quedó con el color de antes")
  cerrada:Show()
  REVISA(veces.cerrada == 2, "se pintó dos veces al abrir")
  -- Un marco cuyo propio pintor lo muestra o lo esconde se pinta siempre
  -- (si esperara a su OnShow, nunca despertaría).
  local solo = CreateFrame("Frame", nil, UIParent)
  local quiere = false
  K.Pintar(solo, function(f) f:SetShown(quiere) end)
  REVISA(not solo:IsShown(), "el marco que se esconde solo no se escondió")
  quiere = true
  N.PonerAjuste("ui.skin", "fogata")
  REVISA(solo:IsShown(), "un marco que su pintor esconde se quedó dormido y no volvió a mostrarse")
  N.PonerAjuste("ui.skin", nil)
  solo:Hide()
  -- Lo que esperaba a un marco y se ve porque se mostró otro (cambió de padre): despierta igual.
  local viejo = CreateFrame("Frame", nil, UIParent) viejo:Hide()
  local nuevo = CreateFrame("Frame", nil, UIParent) nuevo:Hide()
  local hijo = CreateFrame("Frame", nil, viejo)
  local tx = hijo:CreateTexture()
  local pinto = 0
  K.Pintar(tx, function() pinto = pinto + 1 end)
  local otro = CreateFrame("Frame", nil, UIParent) otro:Hide()
  local t3 = otro:CreateTexture()
  K.Pintar(t3, function() end)
  N.PonerAjuste("ui.skin", "fogata")
  hijo:SetParent(nuevo)
  nuevo:Show()
  otro:Show()
  REVISA(pinto == 2, "lo que cambió de padre se quedó con el color viejo: " .. pinto)
  N.PonerAjuste("ui.skin", nil)
  nuevo:Hide() otro:Hide() viejo:Hide()
  abierta:Hide() cerrada:Hide()
end)

PASO("O14: con la ventana de Alfa abierta y cerrada, cuánto se deja para después", function()
  if N.Ventana and N.Ventana.Abrir then
    for _, p in ipairs({ "inicio", "rutas", "manada", "lya", "comodidades" }) do pcall(N.Ventana.Abrir, p) end
    pcall(N.Ventana.Cerrar)
  end
  local t0 = os.clock()
  N.PonerAjuste("ui.skin", "fogata")
  local t1 = os.clock()
  local dormidos = K.Dormidos()
  N.PonerAjuste("ui.skin", nil)
  print(fmt("O14: un cambio de estilo con la ventana cerrada dejó %d piezas para cuando se vean (%.0f ms en el banco)", dormidos, (t1 - t0) * 1000))
  REVISA(dormidos > 0, "con la ventana cerrada todo se repintó igual")
  if N.Ventana and N.Ventana.Abrir and N.Ventana.Marco then
    -- La ventana pintada con el cambio a la vista y con el cambio cerrada: igual.
    pcall(N.Ventana.Abrir, "inicio")
    TIEMPO(4) -- (1.5.9: que Inicio acabe de mirar qué puedes hacer; si no, «Buscando…» cambia entre una foto y la otra)
    N.PonerAjuste("ui.skin", "fogata")
    local f = N.Ventana.Marco()
    REVISA(f and f:IsShown(), "la ventana no abrió")
    local abierta = f and plano(f)
    N.PonerAjuste("ui.skin", nil)
    pcall(N.Ventana.Cerrar)
    N.PonerAjuste("ui.skin", "fogata")
    pcall(N.Ventana.Abrir, "inicio")
    TIEMPO_CORTO(0.3)
    local despues = f and plano(f)
    if abierta and despues then
      -- Como conjuntos, y los números fuera (un reloj que avanzó no es un color viejo).
      local function conjunto(l)
        local c = {}
        for _, s in ipairs(l) do s = s:gsub("^(FontString|)[^|]*", function(k) return k .. "#" end) c[s] = (c[s] or 0) + 1 end
        return c
      end
      local ca, cd = conjunto(abierta), conjunto(despues)
      local faltan = {}
      for s, v in pairs(ca) do if (cd[s] or 0) ~= v then faltan[#faltan + 1] = "abierta: " .. s end end
      for s, v in pairs(cd) do if (ca[s] or 0) ~= v then faltan[#faltan + 1] = "reabierta: " .. s end end
      table.sort(faltan)
      REVISA(#faltan == 0, fmt("la ventana abierta tras cambiar de estilo cerrada no se ve igual (%d piezas):\n   %s", #faltan, table.concat(faltan, "\n   ", 1, math.min(#faltan, 6))))
    end
    N.PonerAjuste("ui.skin", nil)
    pcall(N.Ventana.Cerrar)
  end
end)

---------------------------------------------------------------------------
-- U24: la letra en tres escalones.
---------------------------------------------------------------------------
PASO("U24: la letra tiene tres escalones y el de antes no cambia", function()
  REVISA(type(K.NivelLetra) == "function" and type(K.PonerNivelLetra) == "function", "faltan K.NivelLetra / K.PonerNivelLetra")
  if type(K.NivelLetra) ~= "function" then return end
  local antes = { N.Ajuste("nucleo.letra"), N.Ajuste("nucleo.letraGrande") }
  K.PonerNivelLetra(0)
  local t0 = K.Tamano("cuerpo")
  REVISA(K.NivelLetra() == 0 and not N.Ajuste("nucleo.letraGrande"), "el escalón normal")
  K.PonerNivelLetra(1)
  local t1 = K.Tamano("cuerpo")
  REVISA(K.NivelLetra() == 1 and N.Ajuste("nucleo.letraGrande") == true, "el escalón grande no prende «Letra más grande»")
  K.PonerNivelLetra(2)
  local t2 = K.Tamano("cuerpo")
  REVISA(K.NivelLetra() == 2, "el escalón muy grande")
  REVISA(t0 == 13 and t1 == 15 and t2 == 18, fmt("la escala del cuerpo: %s, %s, %s (13, 15, 18)", tostring(t0), tostring(t1), tostring(t2)))
  local _, tt = K.Letra("body")
  REVISA(tt == 18, "la letra del aspecto (K.Letra) no sigue el escalón: " .. tostring(tt))
  REVISA(K.Tamano("portada") == 26, "los títulos de 26 ya son grandes y se quedan")
  -- El interruptor de antes («Letra más grande») sigue mandando.
  N.PonerAjuste("nucleo.letraGrande", false)
  REVISA(K.NivelLetra() == 0, "apagar «Letra más grande» no volvió a la letra normal")
  N.PonerAjuste("nucleo.letraGrande", true)
  REVISA(K.NivelLetra() == 1, "prender «Letra más grande» no dio el escalón grande")
  N.PonerAjuste("nucleo.letra", antes[1])
  N.PonerAjuste("nucleo.letraGrande", antes[2])
  -- La migración 8: quien tenía «Letra más grande» queda en el escalón grande.
  local db = { settings = { nucleo = { letraGrande = true } } }
  REVISA(type(K.MigrarLetra) == "function", "falta la migración 8 (K.MigrarLetra)")
  if K.MigrarLetra then
    K.MigrarLetra(db)
    REVISA(db.settings.nucleo.letra == "grande", "la migración no dejó el escalón grande")
    local db2 = { settings = { nucleo = {} } }
    K.MigrarLetra(db2)
    REVISA(db2.settings.nucleo.letra == nil, "la migración tocó a quien no tenía la letra grande")
  end
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
