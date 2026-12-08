-- Prueba de la 1.4.8, paquete F (la ventana de Alfa en el Kit):
--   * O21: el reloj de arena no se vuelve a girar mientras está derecho;
--   * O22: el aro, el halo y la huella de la llegada laten con grupos de
--     animación, no con SetSize/SetAlpha en cada cuadro;
--   * O23: la flecha toma menos muestras quieta o lejos, y las de siempre
--     caminando cerca;
--   * el Kit solo (Comun.lua): K.ColorClase, K.Acento, K.Letra, K.PonerCara,
--     K.Contorno, K.Medio, K.Pixel y K.Legible(r, g, b) dan lo mismo que el tema
--     del motor, sin pedírselo;
--   * N.Ventana con nombres de Alfa (Vistas, Filas, Pagina, Vista...);
--   * U34: las filas del Kit (grupo:Fila) salen en la búsqueda y su clic lleva a la fila;
--   * U35: hasta 2 preguntas de Lya que coincidan, siempre en los resultados.
PRUEBA_AREA("1.4.8 F")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local A = N.A
local K = N.Kit
local Nav = A.Nav
local Arrow = Nav and Nav.arrow

local function con(t, campos, fn)
  local antes = {}
  for k, v in pairs(campos) do antes[k] = { v = rawget(t, k) } rawset(t, k, v) end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do rawset(t, k, a.v) end
  if not ok then error(e, 0) end
end

-- Cuenta las llamadas a obj:metodo(...) mientras corre fn.
local function contar(obj, metodo, fn)
  local n = 0
  local viejo = obj[metodo]
  rawset(obj, metodo, function(self, ...) n = n + 1 return viejo(self, ...) end)
  local ok, e = pcall(fn)
  rawset(obj, metodo, nil)
  if rawget(obj, metodo) == nil and obj[metodo] ~= viejo then rawset(obj, metodo, viejo) end
  if not ok then error(e, 0) end
  return n
end

local function cuadros(f, seg, dt)
  dt = dt or 1 / 60
  local fn = f:GetScript("OnUpdate")
  if not fn then return end
  local t = 0
  while t < seg do fn(f, dt) t = t + dt end
end

PASO("O21: el reloj de arena derecho no se gira cada cuadro", function()
  REVISA(Arrow and Arrow.glass, "falta el reloj de arena de la flecha")
  local n = contar(Arrow.glassBody, "SetRotation", function()
    -- 0.4 s: el reloj sigue derecho (HOURGLASS_HOLD = 0.45).
    cuadros(Arrow.glass, 0.4, 0.05)
  end)
  REVISA(n == 0, "el reloj de arena se giró " .. n .. " veces estando derecho")
  local m = contar(Arrow.glassBody, "SetRotation", function() cuadros(Arrow.glass, 0.5, 0.05) end)
  REVISA(m > 0, "el reloj de arena ya no se voltea")
end)

local function enFlecha(estado, dist, fn, extra)
  local campos = {
    Sample = function() return estado, dist(), 0.5 end,
    GetTarget = function() return { label = "Ir al lugar", map = 1440, x = 50, y = 50 } end,
    NextSpot = function() return false end,
    TomTomArrowGuides = function() return false end,
    HandedOff = function() return false end,
    HiddenWithGuide = function() return false end,
  }
  for k, v in pairs(extra or {}) do campos[k] = v end
  con(Nav, campos, function()
    Arrow:OnTarget(Nav.GetTarget())
    Arrow.frame:Show()
    fn()
    Arrow:OnTarget(nil)
    Arrow.frame:Hide()
  end)
end

PASO("O22: la llegada sin la placa late sin SetSize/SetAlpha en cada cuadro", function()
  -- Sin el Kit (kit() = nil) la llegada es la de antes: el aro y el halo.
  local cara = K.Cara
  K.Cara = nil
  local ok, e = pcall(function()
    enFlecha("arrived", function() return 3 end, function()
      local n = contar(Arrow.ring, "SetSize", function()
        n2 = contar(Arrow.halo, "SetAlpha", function() cuadros(Arrow.frame, 1) end)
      end)
      REVISA(n == 0, "el aro de llegada cambió de tamaño " .. n .. " veces en un segundo")
      REVISA((n2 or 0) == 0, "el halo de llegada cambió de opacidad " .. tostring(n2) .. " veces en un segundo")
      local late = Arrow.Latido and Arrow.Latido()
      REVISA(late == true, "el aro de llegada no late con su animación")
    end)
  end)
  K.Cara = cara
  if not ok then error(e, 0) end
  local late = Arrow.Latido and Arrow.Latido()
  REVISA(not late, "el latido de la llegada sigue andando con la flecha escondida")
end)

PASO("O23: menos muestras quieto o lejos; las de siempre caminando cerca", function()
  local muestras = 0
  local function correr(dist, velocidad)
    muestras = 0
    local d = dist
    con(_G, { GetUnitSpeed = function() return velocidad end }, function()
      enFlecha("travel", function() muestras = muestras + 1 if velocidad > 0 then d = d - 0.4 end return d end, function()
        cuadros(Arrow.frame, 2)
      end)
    end)
    return muestras
  end
  local cerca = correr(80, 7)
  local lejos = correr(1500, 7)
  local quieto = correr(80, 0)
  REVISA(cerca >= 30, "caminando cerca, la flecha tomó solo " .. cerca .. " muestras en 2 s (antes 40)")
  REVISA(lejos < cerca and lejos >= 12, "lejos, la flecha tomó " .. lejos .. " muestras en 2 s (cerca " .. cerca .. ")")
  REVISA(quieto <= 12, "quieto, la flecha tomó " .. quieto .. " muestras en 2 s (antes 40)")
end)

---------------------------------------------------------------------------
-- El Kit solo: lo mismo que el tema, sin pedírselo
---------------------------------------------------------------------------
local ROLES = { "hero", "pagina", "display", "title", "heading", "body", "label", "note", "small", "number", "caption", "goal", "name", "mono" }
local ASPECTOS = {
  { nombre = "Alfa", ajustes = {} },
  { nombre = "Clásico WoW", ajustes = { ["ui.skin"] = "classic" } },
  { nombre = "Cristal", ajustes = { ["ui.skin"] = "cristal" } },
  { nombre = "Fogata con letra grande", ajustes = { ["ui.skin"] = "fogata", ["nucleo.letraGrande"] = true } },
  { nombre = "texto al 130 %", ajustes = { ["ui.textSize"] = 1.3 } },
  { nombre = "Fira Sans", ajustes = { ["ui.font"] = "fira" } },
  { nombre = "Open Sans", ajustes = { ["ui.font"] = "opensans" } },
  { nombre = "la letra del juego", ajustes = { ["ui.font"] = "game" } },
  { nombre = "acento de tu clase", ajustes = { ["ui.classAccent"] = true } },
  { nombre = "acento propio", ajustes = { ["ui.accent"] = { 0.2, 0.5, 0.9 } } },
}

local function conAjustes(aj, fn)
  local antes = {}
  for k, v in pairs(aj) do antes[k] = { v = N.Ajuste(k) } N.PonerAjuste(k, v) end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do N.PonerAjuste(k, a.v) end
  if not ok then error(e, 0) end
end

local function igual3(a1, a2, a3, b1, b2, b3) return a1 == b1 and a2 == b2 and a3 == b3 end

PASO("el Kit solo: Comun.lua ya no lee el tema del motor", function()
  local f = io.open((os.getenv("ALFA_DIST") or "dist") .. "/Alfa_Nucleo/Kit/Comun.lua", "r")
  local texto = f and f:read("*a") or ""
  if f then f:close() end
  REVISA(texto ~= "", "no pude leer Kit/Comun.lua")
  local sin = texto:gsub("%-%-[^\n]*", "")
  REVISA(not sin:find("A%.Theme") and not sin:find("N%.A[%.%s]") and not sin:find("Theme%."), "Kit/Comun.lua todavía usa el tema del motor")
end)

PASO("el Kit solo da lo mismo que el tema en cada aspecto", function()
  local T = A.Theme
  -- (en el banco la letra del juego es un comodín: la de verdad, para los dos)
  local antesLetra = rawget(_G, "STANDARD_TEXT_FONT")
  rawset(_G, "STANDARD_TEXT_FONT", "Fonts\\FRIZQT__.TTF")
  for _, asp in ipairs(ASPECTOS) do
    conAjustes(asp.ajustes, function()
      local n = asp.nombre
      local ka, kb, kc = K.Acento()
      local ta, tb, tc = T.Accent()
      REVISA(igual3(ka, kb, kc, ta, tb, tc), n .. ": K.Acento no es el acento del tema")
      for _, c in ipairs({ "DRUID", "MAGE", "WARRIOR", "NADA" }) do
        local r1, g1, b1 = K.ColorClase(c)
        local r2, g2, b2 = T.ClassColor(c)
        REVISA(igual3(r1, g1, b1, r2, g2, b2), n .. ": K.ColorClase(" .. c .. ") no es la del tema")
      end
      local c1, c2, c3 = K.ColorClase()
      local d1, d2, d3 = T.ClassColor()
      REVISA(igual3(c1, c2, c3, d1, d2, d3), n .. ": K.ColorClase() no es tu clase")
      for _, c in ipairs({ { 0.05, 0.05, 0.05 }, { 0.6, 0.1, 0.1 }, { 1, 1, 1 }, { 0.3, 0.5, 0.2 } }) do
        local r1, g1, b1 = K.Legible(c[1], c[2], c[3])
        local r2, g2, b2 = T.Legible(c[1], c[2], c[3])
        REVISA(igual3(r1, g1, b1, r2, g2, b2), n .. ": K.Legible(" .. table.concat(c, ", ") .. ") no es Theme.Legible")
      end
      for _, rol in ipairs(ROLES) do
        local a1, t1, b1 = K.Letra(rol)
        local a2, t2, b2 = T.FontSpec(rol)
        REVISA(igual3(a1, t1, b1, a2, t2, b2), n .. ": K.Letra(" .. rol .. ") = " .. tostring(a1) .. " " .. tostring(t1) .. ", el tema " .. tostring(a2) .. " " .. tostring(t2))
        local fs1 = UIParent:CreateFontString(nil, "OVERLAY")
        local fs2 = UIParent:CreateFontString(nil, "OVERLAY")
        for _, x in ipairs({ fs1, fs2 }) do
          rawset(x, "SetShadowColor", function(self, r, g, b, a) rawset(self, "_sc", { r, g, b, a }) end)
          rawset(x, "GetShadowColor", function(self) local c = rawget(self, "_sc") or {} return c[1], c[2], c[3], c[4] end)
        end
        K.Letra(fs1, rol)
        T.Font(fs2, rol)
        REVISA(select(1, fs1:GetFont()) == select(1, fs2:GetFont()) and select(2, fs1:GetFont()) == select(2, fs2:GetFont()), n .. ": un texto con K.Letra(" .. rol .. ") no tiene la letra del tema")
        local s1 = { fs1:GetShadowColor() }
        local s2 = { fs2:GetShadowColor() }
        local o1 = { fs1:GetShadowOffset() }
        local o2 = { fs2:GetShadowOffset() }
        REVISA(s1[1] == s2[1] and s1[4] == s2[4] and o1[1] == o2[1] and o1[2] == o2[2], n .. ": la sombra de K.Letra(" .. rol .. ") no es la del tema")
        K.Contorno(fs1, true)
        T.SetOutline(fs2, true)
        REVISA(select(3, fs1:GetFont()) == select(3, fs2:GetFont()), n .. ": K.Contorno no es el contorno del tema")
      end
      REVISA(K.Medio("ic-lobo") == T.Media("ic-lobo") and K.Medio("icon-skull") == T.Media("icon-skull"), n .. ": K.Medio no es la ruta del tema")
      REVISA(K.Pixel(UIParent) == T.Pixel(UIParent), n .. ": K.Pixel no es el del tema")
    end)
  end
  rawset(_G, "STANDARD_TEXT_FONT", antesLetra)
end)

PASO("K.Letra sigue al aspecto y a la escritura", function()
  local fs = UIParent:CreateFontString(nil, "OVERLAY")
  K.Letra(fs, "body")
  local _, t0 = fs:GetFont()
  conAjustes({ ["ui.textSize"] = 1.4 }, function()
    local _, t1 = fs:GetFont()
    REVISA(t1 > t0, "al subir el tamaño del texto, la letra del Kit no cambió (" .. tostring(t0) .. " -> " .. tostring(t1) .. ")")
  end)
  local _, t2 = fs:GetFont()
  REVISA(t2 == t0, "al volver el tamaño, la letra del Kit no volvió")
  fs:SetText("\234\176\128\235\130\152") -- hangul
  REVISA(select(1, fs:GetFont()) == "Fonts\\2002.TTF", "un nombre en coreano no tomó la letra del juego para el hangul")
  fs:SetText("Lya")
  REVISA(select(1, fs:GetFont()) ~= "Fonts\\2002.TTF", "de vuelta al latín, la letra del hangul se quedó")
end)

---------------------------------------------------------------------------
-- La ventana: nombres de Alfa, filas del Kit y preguntas de Lya en la búsqueda
---------------------------------------------------------------------------
local V = N.Ventana

-- Los textos a la vista dentro de un marco.
local function textosDe(f, out, hondo)
  out = out or {}
  hondo = hondo or 0
  if hondo > 16 or not f:IsShown() then return out end
  for _, c in ipairs(rawget(f, "_children") or {}) do
    if c._kind == "FontString" then
      if c:IsShown() then out[#out + 1] = c:GetText() or "" end
    elseif c._kind ~= "Texture" then
      textosDe(c, out, hondo + 1)
    end
  end
  return out
end
local function seVe(f, texto)
  for _, t in ipairs(textosDe(f)) do if t == texto then return true end end
  return false
end

PASO("N.Ventana tiene los nombres de Alfa de lo que leen los módulos", function()
  V.Abrir("inicio")
  RUN_TIMERS(2)
  for _, n in ipairs({ "Pagina", "Vista", "UltimaVista", "Resultados", "PonerBusqueda", "BuscarPaginas", "SeleccionarSeccion",
      "Vistas", "Filas", "Paginas", "Controles", "RestablecerPagina", "PestanaSiguiente", "Marco" }) do
    REVISA(type(V[n]) == "function", "falta N.Ventana." .. n)
  end
  REVISA(V.Marco() == V.frame and V.Marco():IsShown(), "N.Ventana.Marco() no es la ventana abierta")
  REVISA(V.Pagina() == V.page and V.Pagina() and V.Pagina().key == "inicio", "N.Ventana.Pagina() no es la página a la vista")
  REVISA(V.Vista() == V.view, "N.Ventana.Vista() no es la vista de la página")
  REVISA(V.UltimaVista() == "inicio", "N.Ventana.UltimaVista() no es la última página vista")
  REVISA(type(V.Paginas()) == "table" and #V.Paginas() > 5, "N.Ventana.Paginas() no dio las páginas")
end)

PASO("U34: las filas del Kit de una página que no abriste salen en la búsqueda", function()
  REVISA(type(V.FilasKit) == "function", "la ventana no anota las filas del Kit")
  if type(V.FilasKit) ~= "function" then return end
  -- La primera búsqueda arma, ocultas, las páginas propias que faltan.
  V.PonerBusqueda("lobo")
  for _ = 1, 40 do RUN_TIMERS(1) end
  local pagina, fila
  for _, p in ipairs(V.Paginas()) do
    if p.key ~= "inicio" and p.key ~= "dia" then -- (1.5.9: «Tu tiempo de juego», en «dia», ya sale como ajuste)
      local filas = V.FilasKit(p.key)
      if filas and #filas > 0 then
        for _, c in ipairs(filas) do
          if not fila and #c.label > 12 and not c.label:find("|", 1, true) then pagina, fila = p.key, c end
        end
      end
    end
  end
  REVISA(fila ~= nil, "ninguna página propia anotó sus filas del Kit")
  if not fila then return end
  local n = 0
  for _, p in ipairs(V.Paginas()) do n = n + #(V.FilasKit(p.key) or {}) end
  print("U34: " .. n .. " filas del Kit anotadas; se busca «" .. fila.label .. "» (" .. pagina .. ")")
  V.PonerBusqueda(fila.label)
  local hallada
  for _, g in ipairs(V.Resultados().groups or {}) do
    for _, c in ipairs(g.controls) do if c == fila then hallada = g end end
  end
  REVISA(hallada ~= nil, "buscar «" .. fila.label .. "» no encontró su fila del Kit (" .. pagina .. ")")
  REVISA(seVe(V.Marco(), fila.label), "la fila del Kit «" .. fila.label .. "» no se ve en los resultados")
  fila.onClick()
  RUN_TIMERS(1)
  REVISA(V.Pagina() and V.Pagina().key == pagina, "«Ver» en la fila del Kit no abrió su página")
  local r = V.resaltado
  local d = r and rawget(r, "alfaDatos")
  REVISA(type(d) == "table" and d.titulo == fila.label, "«Ver» no llevó a la fila «" .. fila.label .. "»")
end)

PASO("U35: hasta 2 preguntas de Lya que coinciden, siempre en los resultados", function()
  local Ly = rawget(_G, "AlfaLya")
  REVISA(type(Ly) == "table", "falta AlfaLya")
  if type(Ly) ~= "table" then return end
  local pidio, abrio
  local PREG = { { id = "f1", pregunta = "¿Cómo cambio el color de Alfa?" }, { id = "f2", pregunta = "¿Dónde está la letra grande?" },
    { id = "f3", pregunta = "¿Una tercera que no cabe?" } }
  con(Ly, {
    Preguntas = function(q, max) pidio = { q, max } return PREG end,
    Guia = function(id) abrio = id return true end,
  }, function()
    V.PonerBusqueda("color")
    REVISA(pidio and pidio[1] == "color" and pidio[2] == 2, "no se le preguntó a Lya por lo buscado (hasta 2)")
    REVISA(V.Resultados().count > 0, "«color» no encontró ajustes")
    REVISA(seVe(V.Marco(), PREG[1].pregunta) and seVe(V.Marco(), PREG[2].pregunta), "con ajustes encontrados, las preguntas de Lya no salen")
    REVISA(not seVe(V.Marco(), PREG[3].pregunta), "salió una tercera pregunta de Lya")
    local c = V.PreguntasLya("color")[1]
    if c then c.onClick() end
    REVISA(abrio == "f1", "«Ver» en la pregunta no abrió a Lya contestándola")
    -- Sin ningún ajuste: debajo de «Preguntarle a Lya», como enlaces.
    V.PonerBusqueda("zzqxw")
    REVISA(V.Resultados().count == 0, "«zzqxw» encontró algo")
    REVISA(seVe(V.Marco(), PREG[1].pregunta), "sin ajustes encontrados, las preguntas de Lya no salen")
  end)
  -- Sin la lista de Lya, nada truena y no sale nada suyo.
  con(Ly, { Preguntas = false }, function()
    V.PonerBusqueda("color")
    REVISA(not seVe(V.Marco(), PREG[1].pregunta), "sin Lya, quedó su pregunta")
  end)
  V.PonerBusqueda("")
  V.Cerrar()
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
