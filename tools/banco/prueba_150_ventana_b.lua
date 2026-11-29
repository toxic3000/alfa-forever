-- Prueba de la 1.5.0, paquete 2 (la ventana), bifurcación B: las piezas de la
-- ventana de Alfa escritas en el Kit (src/Alfa_Nucleo/Kit/Piezas.lua).
--
-- Pedido de Toxic: la ventana sin el motor, pero que se vea IGUAL (le encanta
-- el tema de Alfa Forever). Aquí cada pieza se arma dos veces, con los
-- Widgets del motor y con las piezas del Kit, en dos marcos iguales en el
-- mismo lugar, y se compara todo lo que se dibuja (textura, texto, lugar,
-- tamaño, color, opacidad, capa, letra) en los 5 estilos y con letra grande,
-- alto contraste, daltonismo, acento de clase o propio y texto al 130 %; con el
-- ratón encima, apagadas, prendidas y elegidas; y con el menú y el diálogo
-- abiertos. Luego se revisa que se porten igual: el interruptor guarda el
-- ajuste, el deslizador da pasos, la lista elige, el clic derecho y el
-- cuadrito de «volver a como venía» dejan el de fábrica, Esc cierra.
PRUEBA_AREA("1.5.0 ventana B")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local A = N.A
local K = N.Kit
local P = K.Piezas
local W = A.Widgets
local T = A.Theme
-- puente 1.5.0: esta escena comparaba, pieza por pieza, el Kit con su gemelo
-- de Widgets/Theme del motor. Sin el motor no hay gemelo: lo que se ve igual lo
-- vigilan ahora las capturas.
if not (type(W) == "table" and rawget(W, "Shell") and rawget(W, "Button")) then
  RETIRADO("los gemelos del motor (Widgets/Theme) para comparar el Kit", "las capturas de tools/banco/vistas.lua (tools/regresion.py), prueba_148_kit.lua, prueba_botones.lua")
  PRUEBA_FIN()
  return
end

-- La letra del juego es un comodín en el banco: la de verdad, para los dos.
rawset(_G, "STANDARD_TEXT_FONT", "Fonts\\FRIZQT__.TTF")

PASO("Piezas.lua es de Alfa: no le pide nada al motor", function()
  local f = io.open((os.getenv("ALFA_DIST") or "dist") .. "/Alfa_Nucleo/Kit/Piezas.lua", "r")
  local texto = f and f:read("*a") or ""
  if f then f:close() end
  REVISA(texto ~= "", "no pude leer Kit/Piezas.lua")
  local sin = texto:gsub("%-%-[^\n]*", "")
  REVISA(not sin:find("N%.A[%.%s%)]") and not sin:find("Alfa%.") and not sin:find("ns%.") and not sin:find("Widgets"),
    "Kit/Piezas.lua todavía usa el motor")
  REVISA(type(P) == "table" and type(P.Interruptor) == "function" and type(P.Modal) == "function", "faltan las piezas del Kit")
end)

-- nombre de Alfa -> nombre de los Widgets del motor
local MAPA = {
  AltoFila = "RowH", Divisor = "Divider", Relleno = "Fill", CortesEsquina = "CornerCuts",
  BotonIcono = "IconButton", PonerIcono = "SetIcon", Enmarcar = "SetFramed", EstadoIcono = "SetIconState",
  Boton = "Button", TextoBoton = "SetButtonText", Enlace = "Link", TextoEnlace = "SetLinkText",
  Confirmar = "Confirm", Casilla = "Checkbox", Etiqueta = "Tag", Pildora = "Pill", Chip = "Chip",
  PonerChip = "SetChip", Avance = "ProgressLine", PonerAvance = "SetProgress", Ligar = "Bind",
  ApagarCuando = "SetDisabledWhen", Prendido = "Enabled", AcomodarFila = "LayoutRow", Cambiado = "Modified",
  DetallesFila = "RowDetails", Interruptor = "Toggle", Llave = "Switch", Deslizador = "Slider",
  Menu = "ShowMenu", CerrarMenu = "HideMenu", MenuAbierto = "MenuShown", Desplegable = "Dropdown",
  Muestra = "Swatch", FilaInfo = "InfoRow", FilaAccion = "ActionRow", Mosaico = "ActionTile",
  AcomodarMosaico = "LayoutTile", CajaBusqueda = "SearchBox", PistaBusqueda = "SetSearchPlaceholder",
  CajaCopiar = "CopyBox", TextoCopiar = "SetCopyText", Desplazable = "Scroll", AltoDesplazable = "SetScrollContent",
  DesplazarA = "ScrollTo", AcentoClaro = "AccentHi", Aro = "Rim", Bruma = "Haze", Modal = "Modal",
  CerrarModal = "HideModal", ModalAbierto = "ModalShown", EncabezadoSeccion = "SectionHeader",
  PanelFila = "RowPanel", PonerSeccion = "SetSection", RepintarBoton = "RepaintButton",
}
REVISA(W ~= nil, "no están los Widgets del motor para comparar")
-- lib "W": las del motor; lib "P": las del Kit.
-- PintarVentana: cada una sobre su piel (el motor con su tema, el Kit con la suya).
local LIB_P = setmetatable({ PintarVentana = function(f, k) return K.Piel.Pintar(f, k) end }, { __index = P })
local LIB_W = setmetatable({ PintarVentana = function(f, k) return T.Skin(f, k) end }, { __index = function(_, es) return W[MAPA[es]] end })
local function libDe(cual) return cual == "P" and LIB_P or LIB_W end

-- Ajustes de la prueba (fábrica propia).
N.Fabrica("pruebab", { llave = true, otra = false, num = 5, opcion = "a", color = false })
-- (el color: sin uno propio vale el de la muestra)

-- Todo lo que se dibuja bajo `m`, en texto y relativo a `m`, ordenado.
local function plano(m)
  local e, l0, b0 = DUMP(m)
  local out = {}
  for i, x in ipairs(e) do
    -- En el juego la opacidad de una textura y la de su color son una sola:
    -- lo que queda en 0 por cualquiera de las dos no se ve, y cuenta igual.
    if (x.alpha or 1) * (x.a or 1) < 0.01 then x.r, x.g, x.bb, x.a, x.alpha = 0, 0, 0, 0, 0 end
    out[i] = string.format("%s|%s|%d|%d|%d|%d|%.2f|%.2f|%.2f|%.2f|%.2f|%s|%s|%s|%s|%s|%s",
      x.kind, tostring(x.tex or x.text), math.floor(x.l - l0 + 0.5), math.floor(x.b - b0 + 0.5), math.floor(x.w + 0.5), math.floor(x.h + 0.5),
      x.r or 0, x.g or 0, x.bb or 0, x.a or 0, x.alpha or 0, tostring(x.layer), tostring(x.sub), tostring(x.fontpath),
      tostring(x.size), tostring(x.jh), tostring(x.level and (x.level - m:GetFrameLevel())))
  end
  table.sort(out)
  return out
end

local function iguales(nombre, ma, mb)
  local a, b = plano(ma), plano(mb)
  local ok = #a == #b
  local primera
  for i = 1, math.max(#a, #b) do
    if a[i] ~= b[i] then ok = false primera = primera or ("motor: " .. tostring(a[i]) .. "  /  Kit: " .. tostring(b[i])) end
  end
  return REVISA(ok, nombre .. " no se ve igual (" .. #a .. " / " .. #b .. " piezas) " .. tostring(primera or ""))
end

-- Las piezas, armadas con una lib en un anfitrión de 300 x 70.
local PIEZAS = {
  { "divisor", function(L, h) local d = L.Divisor(h) d:SetPoint("TOPLEFT", h, "TOPLEFT", 0, -10) d:SetWidth(200) local v = L.Divisor(h, true, 0.5) v:SetPoint("TOPLEFT", h, "TOPLEFT", 10, 0) v:SetHeight(40) end },
  { "botón de ícono", function(L, h)
    local a = L.BotonIcono(h, "gear", 24, "Engranaje") a:SetPoint("LEFT", h, "LEFT", 4, 0)
    local b = L.BotonIcono(h, "close", 20, nil, nil, 10) b:SetPoint("LEFT", a, "RIGHT", 4, 0) L.EstadoIcono(b, true)
    local c = L.BotonIcono(h, "reset") c:SetPoint("LEFT", b, "RIGHT", 4, 0) L.EstadoIcono(c, false, false)
    local d = L.BotonIcono(h, "bug") d:SetPoint("LEFT", c, "RIGHT", 4, 0) L.Enmarcar(d, "icon") L.PonerIcono(d, "search")
    h.sobre = a
  end },
  { "botones", function(L, h)
    local a = L.Boton(h, "Normal") a:SetPoint("TOPLEFT", h, "TOPLEFT", 0, 0)
    local b = L.Boton(h, "Principal", nil, { primary = true }) b:SetPoint("LEFT", a, "RIGHT", 4, 0)
    local c = L.Boton(h, "Fantasma", nil, { ghost = true }) c:SetPoint("LEFT", b, "RIGHT", 4, 0)
    local d = L.Boton(h, "Peligro", nil, { danger = true, icon = "reset" }) d:SetPoint("TOPLEFT", h, "TOPLEFT", 0, -32)
    local e = L.Boton(h, "Un texto de botón bastante largo para ver si cabe", nil, { width = 120, height = 24 }) e:SetPoint("LEFT", d, "RIGHT", 4, 0)
    L.TextoBoton(a, "Otro texto")
    c.psPrimary = true L.RepintarBoton(c)
    b.psTight = true L.TextoBoton(b, "Justo")
    e:Disable()
  end },
  { "enlace y casilla", function(L, h)
    local a = L.Enlace(h, "https://discord.gg/hUNjA6BJwh") a:SetPoint("TOPLEFT", h, "TOPLEFT", 0, 0)
    local b = L.Enlace(h, "corto", nil, { role = "note" }) b:SetPoint("TOPLEFT", h, "TOPLEFT", 0, -24) L.TextoEnlace(b, "otro más largo")
    local c = L.Casilla(h) c:SetPoint("TOPLEFT", h, "TOPLEFT", 220, 0) c:SetChecked(true)
    h.sobre = a
  end },
  { "etiquetas y chips", function(L, h)
    local t = L.Etiqueta(h, 40, 16) t:SetPoint("TOPLEFT", h, "TOPLEFT", 0, 0) t:SetColor(0.5, 0.2, 0.1, 0.8)
    local p = L.Pildora(h, 50, 14) p:SetPoint("LEFT", t, "RIGHT", 4, 0) p:SetColor(0.1, 0.5, 0.2, 1)
    local x = 0
    for _, tipo in ipairs({ "neutral", "accent", "class", "success", "warning", "dungeon" }) do
      local c = L.Chip(h) c:SetPoint("TOPLEFT", h, "TOPLEFT", x, -24)
      x = x + L.PonerChip(c, "Chip " .. tipo, tipo) + 2
    end
  end },
  { "avance", function(L, h)
    local f = L.Avance(h, 3) f:SetPoint("TOPLEFT", h, "TOPLEFT", 0, -10) f:SetWidth(200) L.PonerAvance(f, 0.4, 200)
    local g = L.Avance(h) g:SetPoint("TOPLEFT", h, "TOPLEFT", 0, -30) g:SetWidth(200) L.PonerAvance(g, 0)
  end },
  { "interruptor", function(L, h)
    local f = L.Interruptor(h, "Prender lo de prueba con una etiqueta larga que se dobla", "pruebab.llave", "La descripción de la prueba.")
    f:SetPoint("TOPLEFT", h, "TOPLEFT", 0, 0) L.DetallesFila(f, { child = true }) L.AcomodarFila(f, 300)
    local g = L.Interruptor(h, "Con engrane", "pruebab.otra", nil, "pruebab.llave", { gear = { tip = "x", onClick = function() end } })
    g:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, 0) L.AcomodarFila(g, 300)
    h.fila, h.sobre = f, f
  end },
  { "llave", function(L, h)
    local v = true
    local s = L.Llave(h, function() return v end, function(x) v = x end, "globo") s:SetPoint("TOPLEFT", h, "TOPLEFT", 0, 0)
    h.llave = s
  end },
  { "deslizador", function(L, h)
    local f = L.Deslizador(h, "Un número", "pruebab.num", 0, 10, 1, "%d", "Del 0 al 10.")
    f:SetPoint("TOPLEFT", h, "TOPLEFT", 0, 0) L.DetallesFila(f) L.AcomodarFila(f, 300)
    local g = L.Deslizador(h, "Minutos", nil, 1, 60, 1, function(v) return v .. " minutos" end, nil, nil, { get = function() return 30 end, set = function() end })
    g:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, 0) L.AcomodarFila(g, 260)
    h.fila = f
  end },
  { "desplegable", function(L, h)
    local op = { { value = "a", text = "Primera" }, { value = "b", text = "La segunda, que es bastante más larga" }, { value = "c", text = "Tercera" } }
    local f = L.Desplegable(h, "Elegir una opción con palabras", "pruebab.opcion", op, "Elige una.")
    f:SetPoint("TOPLEFT", h, "TOPLEFT", 0, 0) L.DetallesFila(f) L.AcomodarFila(f, 300)
    local g = L.Desplegable(h, "Angosta", "pruebab.opcion", function() return op end)
    g:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, 0) L.AcomodarFila(g, 200)
    h.fila = f
  end },
  { "muestra, info y acción", function(L, h)
    local f = L.Muestra(h, "Color", "pruebab.color", nil, { shown = function() return 0.2, 0.6, 0.3 end, source = function() return "Alfa" end })
    f:SetPoint("TOPLEFT", h, "TOPLEFT", 0, 0) L.AcomodarFila(f, 300)
    local i = L.FilaInfo(h, "Versión", "La de ahora") i.Value:SetText("1.5.0")
    i:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, 0) L.AcomodarFila(i, 300)
    local a = L.FilaAccion(h, "Olvidar todo", "Borra lo guardado.", "Olvidar", function() end, { icon = "reset", danger = true })
    a:SetPoint("TOPLEFT", i, "BOTTOMLEFT", 0, 0) L.DetallesFila(a) L.AcomodarFila(a, 300)
    L.ApagarCuando(a, function() return true end)
  end },
  { "mosaico", function(L, h)
    local m = L.Mosaico(h, "reset", "Restablecer todo", "Vuelve todo a como venía, con una descripción larga que se dobla.", function() end, { confirm = true, danger = true })
    m:SetPoint("TOPLEFT", h, "TOPLEFT", 0, 0) L.AcomodarMosaico(m, 260)
    local n = L.Mosaico(h, "gear", "Otra", nil, function() end)
    n:SetPoint("TOPLEFT", m, "BOTTOMLEFT", 0, -4) L.AcomodarMosaico(n, 200)
  end },
  { "buscador y copiar", function(L, h)
    local e = L.CajaBusqueda(h, { "Buscar en todo Alfa, también en las páginas", "Buscar" }) e:SetPoint("TOPLEFT", h, "TOPLEFT", 0, 0) e:SetWidth(220)
    local c = L.CajaCopiar(h) c:SetPoint("TOPLEFT", e, "BOTTOMLEFT", 0, -4) c:SetWidth(220) L.TextoCopiar(c, "https://example.invalid/alfa")
    local d = L.CajaCopiar(h, { lines = 3 }) d:SetPoint("TOPLEFT", c, "BOTTOMLEFT", 0, -4) d:SetWidth(220) L.TextoCopiar(d, "uno\ndos\ntres")
  end },
  { "desplazable", function(L, h)
    local sf = L.Desplazable(h) sf:SetPoint("TOPLEFT", h, "TOPLEFT", 0, 0) sf:SetSize(200, 60)
    L.AltoDesplazable(sf, 400, 60) L.DesplazarA(sf, 100)
    local t = sf.Child:CreateTexture(nil, "ARTWORK") t:SetTexture("Interface\\AddOns\\Alfa\\Media\\UI\\white") t:SetPoint("TOPLEFT", sf.Child, "TOPLEFT") t:SetSize(20, 20)
  end },
  { "secciones", function(L, h)
    local s = L.EncabezadoSeccion(h) s:SetPoint("TOPLEFT", h, "TOPLEFT", 0, 0) s:SetWidth(300) L.PonerSeccion(s, "Una sección", "3")
    local t = L.EncabezadoSeccion(h, { plain = true }) t:SetPoint("TOPLEFT", s, "BOTTOMLEFT", 0, 0) t:SetWidth(300) L.PonerSeccion(t, "Sola")
    local p = L.PanelFila(h) p:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, 0) p:SetSize(300, 40)
  end },
  { "aro y bruma", function(L, h)
    local v = CreateFrame("Frame", nil, h) v:SetPoint("TOPLEFT", h, "TOPLEFT", 0, 0) v:SetSize(260, 60)
    v.psLight = true L.PintarVentana(v, "window") L.Aro(v, { width = 100 })
    L.Bruma(v, { height = 40 })
  end },
}

local ANCHO_HOST, ALTO_HOST = 320, 150
local function ventana(L)
  local v = CreateFrame("Frame", nil, UIParent)
  v:SetSize(ANCHO_HOST * 3, ALTO_HOST * 6)
  v:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 10, -10)
  -- (la ventana clara, sin título: en Clásico la grande pone uno con la letra
  -- del juego, que en el banco no existe)
  v.psLight = true
  L.PintarVentana(v, "window")
  v:Show()
  return v
end

-- Un juego completo de piezas con una lib: anfitriones en rejilla, y el
-- relleno en la esquina cortada de la ventana.
local function armar(cual)
  local L = libDe(cual)
  local v = ventana(L)
  local hosts = {}
  for i, p in ipairs(PIEZAS) do
    local h = CreateFrame("Frame", nil, v)
    h:SetSize(ANCHO_HOST - 20, ALTO_HOST - 10)
    h:SetPoint("TOPLEFT", v, "TOPLEFT", 10 + ((i - 1) % 3) * ANCHO_HOST, -10 - math.floor((i - 1) / 3) * ALTO_HOST)
    p[2](L, h)
    hosts[i] = h
  end
  -- El relleno de un pie que toca la esquina de abajo a la derecha, y uno arriba.
  local pie = CreateFrame("Frame", nil, v)
  pie:SetPoint("BOTTOMLEFT", v, "BOTTOMLEFT", 0, 0) pie:SetPoint("BOTTOMRIGHT", v, "BOTTOMRIGHT", 0, 0) pie:SetHeight(40)
  L.Relleno(pie, "footer")
  local tope = CreateFrame("Frame", nil, v)
  tope:SetPoint("TOPLEFT", v, "TOPLEFT", 0, 0) tope:SetSize(200, 30)
  L.Relleno(tope, "sidebar", "BACKGROUND", -5)
  FIRE(pie, "OnSizeChanged") FIRE(tope, "OnSizeChanged")
  hosts.pie, hosts.tope, hosts.v = pie, tope, v
  return hosts
end

local function compararJuegos(que, a, b)
  local bien = true
  for i, p in ipairs(PIEZAS) do bien = iguales(que .. ": " .. p[1], a[i], b[i]) and bien end
  bien = iguales(que .. ": rellenos en las esquinas", a.pie, b.pie) and bien
  bien = iguales(que .. ": relleno arriba", a.tope, b.tope) and bien
  return bien
end

local function guardar() local s = {} for _, k in ipairs({ "llave", "otra", "num", "opcion", "color" }) do s[k] = N.Ajuste("pruebab." .. k) end return s end
local function devolver() for _, k in ipairs({ "llave", "otra", "num", "opcion", "color" }) do N.PonerAjuste("pruebab." .. k, nil) end end

local ASPECTOS = {
  { "Alfa", {} },
  { "Clásico WoW", { ["ui.skin"] = "classic" } },
  { "Cristal", { ["ui.skin"] = "cristal" } },
  { "La Jauría nocturno", { ["ui.skin"] = "nocturno" } },
  { "Fogata", { ["ui.skin"] = "fogata" } },
  { "letra más grande", { ["nucleo.letraGrande"] = true } },
  { "alto contraste", { ["nucleo.altoContraste"] = true } },
  { "daltonismo", { ["nucleo.daltonico"] = true } },
  { "acento de tu clase", { ["ui.classAccent"] = true } },
  { "acento propio en Cristal", { ["ui.skin"] = "cristal", ["ui.accent"] = { 0.2, 0.5, 0.9 } } },
  { "texto al 130 % en Clásico", { ["ui.skin"] = "classic", ["ui.textSize"] = 1.3 } },
  { "letra Fira", { ["ui.font"] = "fira" } },
}

local function conAjustes(aj, fn)
  local antes = {}
  for k, v in pairs(aj) do antes[k] = { v = N.Ajuste(k) } N.PonerAjuste(k, v) end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do N.PonerAjuste(k, a.v) end
  if not ok then error(e, 0) end
end

local persistW, persistP = armar("W"), armar("P")

PASO("cada pieza se ve igual al armarla (en cada aspecto)", function()
  for _, asp in ipairs(ASPECTOS) do
    conAjustes(asp[2], function()
      local a, b = armar("W"), armar("P")
      TIEMPO_CORTO(0.5)
      compararJuegos(asp[1] .. " (recién armadas)", a, b)
      a.v:Hide() b.v:Hide()
    end)
  end
end)

PASO("y se repintan igual al cambiar de aspecto", function()
  for _, asp in ipairs(ASPECTOS) do
    conAjustes(asp[2], function()
      TIEMPO_CORTO(0.5)
      compararJuegos(asp[1] .. " (repintadas)", persistW, persistP)
    end)
  end
  TIEMPO_CORTO(0.5)
  compararJuegos("de vuelta en Alfa", persistW, persistP)
end)

PASO("con el ratón encima y al quitarlo, igual", function()
  for i, p in ipairs(PIEZAS) do
    local a, b = persistW[i].sobre, persistP[i].sobre
    if a and b then
      FIRE(a, "OnEnter") FIRE(b, "OnEnter")
      iguales("sobre " .. p[1], persistW[i], persistP[i])
      FIRE(a, "OnLeave") FIRE(b, "OnLeave")
      iguales("al salir de " .. p[1], persistW[i], persistP[i])
    end
  end
end)

local function indice(nombre) for i, p in ipairs(PIEZAS) do if p[1] == nombre then return i end end end

PASO("el interruptor guarda el ajuste y el otro (ligado) lo sigue", function()
  local i = indice("interruptor")
  local fW, fP = persistW[i].fila, persistP[i].fila
  REVISA(N.Ajuste("pruebab.llave") == true, "el ajuste de prueba no empieza prendido")
  fP:Click("LeftButton")
  REVISA(N.Ajuste("pruebab.llave") == false, "el clic en el interruptor no apagó el ajuste")
  REVISA(fP.psOn == false and fW.psOn == false, "los interruptores ligados no siguieron al ajuste")
  TIEMPO_CORTO(0.5)
  iguales("interruptor apagado", persistW[i], persistP[i])
  -- el de abajo depende del primero: ahora está apagado (atenuado y sin clic)
  fP:Click("RightButton")
  REVISA(N.Ajuste("pruebab.llave") == true, "el clic derecho no lo dejó de fábrica")
  TIEMPO_CORTO(0.5)
  iguales("interruptor de vuelta", persistW[i], persistP[i])
  N.PonerAjuste("pruebab.llave", false)
  TIEMPO_CORTO(0.5)
  iguales("interruptor cambiado desde otro lado", persistW[i], persistP[i])
  N.PonerAjuste("pruebab.llave", nil)
  TIEMPO_CORTO(0.5)
  -- la llave sin ajuste
  local lW, lP = persistW[indice("llave")].llave, persistP[indice("llave")].llave
  lW:Click() lP:Click()
  TIEMPO_CORTO(0.5)
  iguales("llave volteada", persistW[indice("llave")], persistP[indice("llave")])
end)

PASO("el cuadrito de volver a como venía deja el de fábrica", function()
  local i = indice("deslizador")
  local fW, fP = persistW[i].fila, persistP[i].fila
  N.PonerAjuste("pruebab.num", 8)
  REVISA(fP.psModified == true and fP.ModDot:IsShown(), "el punto de «cambiado» no salió")
  iguales("deslizador cambiado", persistW[i], persistP[i])
  FIRE(fP, "OnEnter")
  REVISA(fP.psResetButton:IsShown(), "el cuadrito de volver no salió con el ratón encima")
  fP.psResetButton:Click()
  REVISA(N.Ajuste("pruebab.num") == 5, "el cuadrito no dejó el número de fábrica: " .. tostring(N.Ajuste("pruebab.num")))
  REVISA(not fP.ModDot:IsShown(), "el punto de «cambiado» se quedó")
  FIRE(fP, "OnLeave")
end)

PASO("el deslizador da pasos con la rueda y guarda al moverlo", function()
  local i = indice("deslizador")
  local fP = persistP[i].fila
  FIRE(fP.Slider, "OnMouseWheel", 1)
  REVISA(N.Ajuste("pruebab.num") == 6, "la rueda no subió un paso: " .. tostring(N.Ajuste("pruebab.num")))
  FIRE(fP.Slider, "OnMouseWheel", -1) FIRE(fP.Slider, "OnMouseWheel", -1)
  REVISA(N.Ajuste("pruebab.num") == 4, "la rueda no bajó dos pasos")
  FIRE(fP.Slider, "OnValueChanged", 7.3, true)
  REVISA(N.Ajuste("pruebab.num") == 7, "mover el deslizador no guardó el paso redondeado: " .. tostring(N.Ajuste("pruebab.num")))
  iguales("deslizador en 7", persistW[i], persistP[i])
  fP:Click("RightButton")
  REVISA(N.Ajuste("pruebab.num") == 5, "el clic derecho no dejó el de fábrica")
end)

PASO("la lista abre el menú, elige y se ve igual abierta", function()
  local i = indice("desplegable")
  local fW, fP = persistW[i].fila, persistP[i].fila
  fW.Button:Click()
  TIEMPO_CORTO(0.5)
  local mW = rawget(_G, "AlfaMenu")
  local planoW = mW and mW:IsShown() and plano(mW)
  W.HideMenu()
  fP.Button:Click()
  TIEMPO_CORTO(0.5)
  local mP = rawget(_G, "AlfaMenu")
  REVISA(P.MenuAbierto(fP.Button), "la lista del Kit no abrió su menú")
  REVISA(mP ~= mW, "el menú del Kit es el del motor")
  local planoP = mP and plano(mP)
  local igual = planoW and planoP and #planoW == #planoP
  for k = 1, planoW and #planoW or 0 do if planoW[k] ~= planoP[k] then igual = false end end
  REVISA(igual, "el menú abierto no se ve igual: " .. tostring(planoW and planoW[1]) .. " / " .. tostring(planoP and planoP[1]))
  REVISA(mP.rows[1].Check:IsShown() and not mP.rows[2].Check:IsShown(), "la opción elegida no lleva su palomita")
  mP.rows[2]:Click()
  REVISA(N.Ajuste("pruebab.opcion") == "b", "elegir la segunda no la guardó")
  REVISA(not P.MenuAbierto(), "el menú no se cerró al elegir")
  REVISA(fP.Button.Label:GetText() == "La segunda, que es bastante más larga", "la lista no muestra lo elegido")
  iguales("lista con la segunda", persistW[i], persistP[i])
  -- Esc lo cierra (está en UISpecialFrames) y el clic afuera también
  fP.Button:Click()
  local esc = false
  for _, n in ipairs(UISpecialFrames) do if n == "AlfaMenu" then esc = true end end
  REVISA(esc, "Esc no cierra el menú (no está en UISpecialFrames)")
  REVISA(P.MenuAbierto(), "no volvió a abrir")
  fP.Button:Click()
  REVISA(not P.MenuAbierto(), "un segundo clic en la lista no cerró su menú")
  -- con algo que pide confirmar
  P.Menu(fP.Button, { { text = "Borrar", confirm = true, onClick = function() N.PonerAjuste("pruebab.otra", true) end }, { separator = true }, { text = "Nada", disabled = true } })
  mP.rows[1]:Click()
  REVISA(P.MenuAbierto() and N.Ajuste("pruebab.otra") == false, "lo que pide confirmar actuó al primer clic")
  mP.rows[1]:Click()
  REVISA(N.Ajuste("pruebab.otra") == true and not P.MenuAbierto(), "el segundo clic no confirmó")
  devolver()
end)

PASO("ApagarCuando atenúa la fila y su botón no hace nada", function()
  local i = indice("muestra, info y acción")
  local host = persistP[i]
  local fila
  for _, c in ipairs({ host:GetChildren() }) do if c.Button and c.Refresh then fila = c end end
  REVISA(fila and not P.Prendido(fila) and math.abs(fila:GetAlpha() - 0.45) < 0.01 and not fila.Button:IsEnabled(), "la fila apagada no se ve apagada")
  iguales("fila de acción apagada", persistW[i], persistP[i])
end)

PASO("el diálogo se ve igual y Esc lo cierra", function()
  local cancelado = 0
  local spec = { title = "¿Olvidar todo?", text = "Se borra lo que guardaste. Esto no se puede deshacer.", icon = "reset",
    action = "Olvidar", danger = true, onCancel = function() cancelado = cancelado + 1 end }
  local mW = W.Modal(spec)
  TIEMPO_CORTO(0.5)
  local pW = plano(mW)
  W.HideModal()
  local mP = P.Modal(spec)
  TIEMPO_CORTO(0.5)
  REVISA(P.ModalAbierto() and mP ~= mW, "el diálogo del Kit no abrió")
  local pP = plano(mP)
  local igual = #pW == #pP
  for k = 1, #pW do if pW[k] ~= pP[k] then igual = false end end
  REVISA(igual, "el diálogo no se ve igual: " .. tostring(pW[1]) .. " / " .. tostring(pP[1]))
  FIRE(mP.Box, "OnKeyDown", "ESCAPE")
  REVISA(not P.ModalAbierto() and cancelado == 1, "Esc no cerró el diálogo (o no avisó que se canceló)")
  -- sin peligro: la acción es la principal
  local aceptado = false
  P.Modal({ title = "Listo", onAccept = function() aceptado = true end })
  REVISA(mP.Box.Action.psPrimary and mP.Box.Action.Label:GetText() == K.L["Entendido"], "sin peligro, la acción no es la principal «Entendido»")
  mP.Box.Action:Click()
  REVISA(aceptado and not P.ModalAbierto(), "la acción del diálogo no aceptó")
  -- en combate se aparta y vuelve después
  P.Modal(spec)
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  REVISA(not mP:IsShown(), "en combate el diálogo se quedó tapando la pantalla")
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  REVISA(mP:IsShown(), "al salir de combate el diálogo no volvió")
  P.CerrarModal()
end)

PASO("Cambiado y Prendido dicen lo mismo que el motor", function()
  N.PonerAjuste("pruebab.num", 9)
  REVISA(P.Cambiado("pruebab.num") == W.Modified("pruebab.num") and P.Cambiado("pruebab.num") == true, "Cambiado no ve el cambio")
  REVISA(P.Cambiado("pruebab.llave") == false, "Cambiado ve un cambio que no hay")
  devolver()
  local ar, ag, ab = P.AcentoClaro()
  local wr, wg, wb = W.AccentHi()
  REVISA(ar == wr and ag == wg and ab == wb, "AcentoClaro no es el del motor")
  REVISA(P.AltoFila() == W.RowH() and P.ALTO_FILA == W.ROW_H and P.ALTO_CHIP == W.CHIP_H and P.ALTO_SECCION == W.PLAIN_SECTION_H, "las medidas no son las de siempre")
end)

PASO("el globo de una pieza dice su título y su atajo", function()
  local b = P.Boton(UIParent, "x")
  b.psTip = "Título"
  b.psTipLines = { "una línea", { left = "a", right = "b" } }
  FIRE(b, "OnEnter")
  REVISA(GameTooltip:GetOwner() == b, "el globo no es del botón")
  FIRE(b, "OnLeave")
  b:Hide()
end)

PASO("el ratón sigue siendo del jugador", function()
  persistW.v:Hide() persistP.v:Hide()
  TIEMPO(5)
  RATON_LIMPIO("al final")
end)

PRUEBA_FIN()
