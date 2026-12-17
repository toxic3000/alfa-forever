-- Banco 1.8.1 (navegación, puntos 1, 1b y 5): el punteado de la ruta en los tres mapas.
--
-- Lo usan la galería (galeria181_punteado.lua) y la prueba (prueba_181_un_camino.lua). Funciona con el código de
-- antes (falla_antes.py): solo lee lo que ya dibujan Trayecto, LineaJuego y Rastro (sus marcos y texturas).
--
--   P181.Preparar({ mapaAlfa = id, mapaJuego = id })  puntos, el mapa de Alfa abierto, el del juego (uno de prueba) y el minimapa
--   P181.MapaJuego(id)                 el mapa del juego muestra otro mapa (una zona o el continente)
--   P181.Contar(nombre) -> c           lo dibujado contra la ruta, en cada mapa:
--       c.alfa / c.juego / c.mini = { n, enRuta, fuera, caminos, otros, repetidos, bajoYo, bajoMeta }
--         caminos   cuántos caminos se ven: 1 si algo va sobre la ruta, más un grupo por cada montón de lo que no
--         otros     cuántos de esos grupos no son la ruta (lo que se ve como «otro camino»)
--         repetidos dibujos en el mismo lugar que otro (la misma ruta dibujada dos veces)
--         bajoYo    puntos a menos de P181.HUECO_YO px de tu flecha (minimapa) o de tu marca (mapa de Alfa)
--         bajoMeta  puntos a menos de P181.HUECO_META px del aro de la meta
--       c.rastro = { n, grupos, alfa (la más alta), tam }   «Tu camino de hoy» en el mapa de Alfa
--   P181.Foto(nombre)                  SNAPSHOTS: shot-<nombre>-alfa.png, -juego.png y -mini.png
--   P181.Verdad() -> lista             la ruta en el mundo: lo que sigue la flecha y los tramos de después
--
-- La ruta («la verdad», regla de la 1.8.1): la caminata de ahora es SOLO lo que sigue la flecha (V.CaminoFlecha(), de ti
-- al punto que sigue y de ahí su camino); los tramos de después, lo que el viaje ya sabe de ellos (V.Trazos), cada punto
-- en SU continente (el muelle de llegada de un barco está en el otro); en el aire, el vuelo que tomaste.
P181 = {}
local P = P181
local format, sqrt, floor, max, min, abs = string.format, math.sqrt, math.floor, math.max, math.min, math.abs

P.TOL = 7           -- px (o unidades de la vista): así de cerca de la ruta, va sobre ella
P.HUECO_YO = 9      -- px alrededor de tu flecha del minimapa (punto 5)
P.META_ALFA = 15    -- radio del aro de la meta del mapa de Alfa (Trayecto: 30 × 30)
P.META_JUEGO = 11   -- radio del pin de la meta en el mapa del juego (N.Pines: 16 × 1,4)
P.META_MINI = 10    -- radio del pin de la meta en el minimapa (14 × 1,4)
local N = AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")
local Cl = N.Cliente

---------------------------------------------------------------------------
-- Los mapas
---------------------------------------------------------------------------
local juego = {}
local function mapaFalso(id, w, h)
  local lienzo = CreateFrame("Frame", "AlfaBancoLienzo181", UIParent)
  lienzo:SetSize(w or 1002, h or 668)
  lienzo:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  local mapa = CreateFrame("Frame", "AlfaBancoMapa181", UIParent)
  mapa:SetAllPoints(lienzo)
  mapa.GetMapID = function() return juego.id end
  mapa.GetCanvas = function() return lienzo end
  mapa.GetCanvasScale = function() return 1 end
  mapa.GetGlobalPinScale = function() return 1 end
  mapa.GetGlobalAlpha = function() return 1 end
  mapa.GetPinFrameLevelsManager = function() return { GetValidFrameLevel = function() return 50 end } end
  mapa.GetNormalizedCursorPosition = function() return 0.5, 0.5 end
  mapa.ScrollContainer = CreateFrame("Frame", nil, mapa)
  mapa.ScrollContainer:SetAllPoints(lienzo)
  -- (un fondo para la foto: el banco no tiene el arte del mapa del juego)
  local fondo = lienzo:CreateTexture(nil, "BACKGROUND")
  fondo:SetAllPoints(lienzo)
  fondo:SetColorTexture(0.16, 0.2, 0.14, 1)
  mapa:Show()
  lienzo:Show()
  juego.id = id
  return mapa, lienzo
end

function P.Preparar(op)
  op = op or {}
  N.PonerAjuste("nav.routeLines", true)
  N.PonerAjuste("nav.lineStyle", "dots")
  N.PonerAjuste("nav.minimapRoute", true)
  N.PonerAjuste("mundo.rastro", op.rastro ~= false)
  local Ve = Mu.Ventana
  Ve.Abrir(op.mapaAlfa)
  if Ve.OcultarAtajos then pcall(Ve.OcultarAtajos, true) end
  P.vista = _G.AlfaMundoMapa and _G.AlfaMundoMapa.Vista
  juego.mapa, juego.lienzo = mapaFalso(op.mapaJuego or 1414)
  Mu.LineaJuego._Instalar(juego.mapa)
  -- (el banco no dispara el "show" del mapa del juego: se pinta a pedido, como al abrirlo)
  return P.vista
end

function P.MapaJuego(id)
  juego.id = id
  -- (la vista de N.Pines lee el mapa en su cuadro: luego se pinta)
  for _ = 1, 2 do CUADRO_JUEGO(1 / 30) end
  if Mu.LineaJuego.Redibujar then Mu.LineaJuego.Redibujar() end
end

-- Los dos mapas en una zona (el de Alfa, encuadrado en ella; sin el consejo de uso encima).
function P.Zona(mapa)
  local Ve = Mu.Ventana
  if Ve.OcultarAtajos then pcall(Ve.OcultarAtajos, true) end
  if Ve.IrAZona then Ve.IrAZona(mapa) end
  juego.id = mapa
  for _ = 1, 40 do CUADRO_JUEGO(1 / 30) end
  P.MapaJuego(mapa)
end
function P.MapaJuegoId() return juego.id end
function P.Lienzo() return juego.lienzo end

-- Encuadra el mapa de Alfa en todo el camino (el clic en la ficha) y pinta.
function P.VerCamino()
  local Ve = Mu.Ventana
  if Ve.VerCamino then Ve.VerCamino() end
  for _ = 1, 3 do CUADRO_JUEGO(1 / 30) end
end

---------------------------------------------------------------------------
-- La ruta en el mundo
---------------------------------------------------------------------------
local function vNav() return N.Viaje end

-- -> { { c = {..}, x = {..}, y = {..}, n, kind, que }, ... }   (cada punto con su continente)
function P.Verdad()
  local out = {}
  local V = vNav()
  local c, px, py = Cl.MiPosicionMundo()
  local fc = FLECHA_CAMINO()
  local function poner(kind, que, cs, xs, ys)
    if #xs >= 2 then out[#out + 1] = { kind = kind, que = que, c = cs, x = xs, y = ys, n = #xs } end
  end
  if fc and fc.pts and px then
    local dib = CAMINO_DIBUJADO(fc, px, py)
    local cs, xs, ys = {}, {}, {}
    for k = 1, #dib - 1, 2 do cs[#cs + 1], xs[#xs + 1], ys[#ys + 1] = fc.c or c, dib[k], dib[k + 1] end
    poner("walk", "flecha", cs, xs, ys)
  end
  -- El vuelo que tomaste (Trayecto.Vuelo), en el aire.
  local Tr = Mu.Trayecto
  local vu = Tr.Vuelo and Tr.Vuelo()
  if vu and vu.path and Cl.EnVuelo and Cl.EnVuelo() then
    local p = vu.path
    local cs, xs, ys = {}, {}, {}
    for i = 1, p.n do cs[i], xs[i], ys[i] = p.c[i], p.x[i], p.y[i] end
    poner("flight", "vuelo", cs, xs, ys)
  end
  -- Los tramos que siguen (y el de ahora si no se camina: el vuelo, el barco), con el continente de cada punta.
  local legs, ci = V.Tramos()
  local tr = V.Trazos and V.Trazos() or nil
  if legs and tr then
    for j, t in ipairs(tr) do
      local leg = legs[ci + j - 1]
      local esAhoraAPie = t.actual and t.kind == "walk"
      if leg and not esAhoraAPie and type(t.puntos) == "table" and #t.puntos >= 5 then
        local cs, xs, ys = {}, {}, {}
        local m = (#t.puntos - 1) / 2
        for k = 1, m do
          cs[k] = (k == m and leg.to and leg.to.c) or (k == 1 and leg.from and leg.from.c) or t.puntos[1]
          xs[k], ys[k] = t.puntos[2 * k], t.puntos[2 * k + 1]
        end
        -- (un vuelo: sus escalas; antes del primero, el maestro de donde sale)
        if t.kind == "fly" and leg.from then
          table.insert(cs, 1, leg.from.c) table.insert(xs, 1, leg.from.wx) table.insert(ys, 1, leg.from.wy)
        end
        poner(t.kind, t.actual and "ahora" or "despues", cs, xs, ys)
      end
    end
  end
  return out
end

---------------------------------------------------------------------------
-- Lo dibujado en cada mapa, en sus unidades
---------------------------------------------------------------------------
local function alPunto(t)
  local p = t._points and t._points[1]
  if not p then return nil end
  return p[4], p[5]
end

-- Mapa de Alfa: los marcos de Trayecto (un dueño por continente) bajo la vista: { x, y, es = "punto"|"linea" } (y hacia abajo)
local function duenosTrayecto()
  local out = {}
  for _, f in ipairs(ALL_FRAMES()) do
    if type(rawget(f, "puntos")) == "table" and type(rawget(f, "lineas")) == "table" and rawget(f, "x1") and rawget(f, "nPuntos") then
      out[#out + 1] = f
    end
  end
  return out
end

local function muestrasLinea(out, x1, y1, x2, y2)
  local l = sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
  local m = max(1, floor(l / 4))
  for i = 0, m do out[#out + 1] = { x = x1 + (x2 - x1) * i / m, y = y1 + (y2 - y1) * i / m, es = "linea" } end
end

function P.DibujadoAlfa()
  local out = {}
  for _, d in ipairs(duenosTrayecto()) do
    if d:IsShown() then
      for i = 1, d.nPuntos or 0 do
        local t = d.puntos[i]
        if t and t:IsShown() then
          local x, y = alPunto(t)
          if x then out[#out + 1] = { x = x, y = -y, es = "punto", tam = t:GetWidth(), alfa = t._alpha or 1 } end
        end
      end
      for i = 1, d.nLineas or 0 do
        local l = d.lineas[i]
        if l and l:IsShown() and d.x1[i] then muestrasLinea(out, d.x1[i], d.y1[i], d.x2[i], d.y2[i]) end
      end
    end
  end
  return out
end

-- «Tu camino de hoy»: las texturas de Rastro (alfaX/alfaY desde la esquina de su capa).
function P.DibujadoRastro()
  local out = {}
  for _, f in ipairs(ALL_FRAMES()) do
    if f:IsVisible() then
      local capaX, capaY
      for _, t in ipairs(rawget(f, "_children") or {}) do
        if t._kind == "Texture" and rawget(t, "alfaX") and t._shown then
          if not capaX then
            local p = f._points and f._points[1]
            capaX, capaY = p and p[4] or 0, p and -(p[5] or 0) or 0
          end
          local vc = t._vc or { 1, 1, 1, 1 }
          out[#out + 1] = { x = capaX + t.alfaX, y = capaY + t.alfaY, es = "rastro", tam = t:GetWidth(),
            alfa = (vc[4] or 1) * (t._alpha or 1), huella = rawget(t, "alfaHuella") and true or false }
        end
      end
    end
  end
  return out
end

-- Mapa del juego (LineaJuego.Mundo): píxeles del lienzo, y hacia abajo.
function P.DibujadoJuego()
  local out = {}
  local d = Mu.LineaJuego.Mundo()
  if not (d and d:IsShown()) then return out end
  for i = 1, d.uP or 0 do
    local t = d.puntos[i]
    if t and t:IsShown() then
      local x, y = alPunto(t)
      if x then out[#out + 1] = { x = x, y = -y, es = "punto", tam = t:GetWidth() } end
    end
  end
  for i = 1, d.uL or 0 do
    local l = d.lineas[i]
    if l and l:IsShown() and l._ini and l._fin then muestrasLinea(out, l._ini[3], -l._ini[4], l._fin[3], -l._fin[4]) end
  end
  return out
end

-- Minimapa (LineaJuego.Mini): píxeles desde el centro (x al este, y hacia abajo).
function P.DibujadoMini()
  local out = {}
  local d = Mu.LineaJuego.Mini()
  if not (d and d:IsShown()) then return out end
  for i = 1, d.uP or 0 do
    local t = d.puntos[i]
    if t and t:IsShown() then
      local x, y = alPunto(t)
      if x then out[#out + 1] = { x = x, y = -y, es = "punto", tam = t:GetWidth() } end
    end
  end
  for i = 1, d.uL or 0 do
    local l = d.lineas[i]
    if l and l:IsShown() and l._ini and l._fin then muestrasLinea(out, l._ini[3], -l._ini[4], l._fin[3], -l._fin[4]) end
  end
  return out
end

---------------------------------------------------------------------------
-- La ruta en las unidades de cada mapa
---------------------------------------------------------------------------
-- Cada tramo de la verdad pasado por `proy(c, x, y) -> u, v | nil`: lista de polilíneas { u1, v1, u2, v2, ... }
-- (un cambio de continente corta la polilínea: el barco entre continentes no tiene raya en un mapa de uno solo).
local function proyectar(verdad, proy)
  local out = {}
  for _, t in ipairs(verdad) do
    local cur, cc = nil, nil
    for i = 1, t.n do
      local u, v = proy(t.c[i], t.x[i], t.y[i])
      if u and (cur == nil or cc == t.c[i]) then
        cur = cur or {}
        cur[#cur + 1], cur[#cur + 2] = u, v
        cc = t.c[i]
      else
        if cur and #cur >= 2 then out[#out + 1] = cur end
        cur, cc = nil, nil
        if u then cur, cc = { u, v }, t.c[i] end
      end
    end
    if cur and #cur >= 2 then out[#out + 1] = cur end
  end
  return out
end

local function aSegmento(px, py, ax, ay, bx, by)
  local dx, dy = bx - ax, by - ay
  local l2 = dx * dx + dy * dy
  local t = l2 > 0 and ((px - ax) * dx + (py - ay) * dy) / l2 or 0
  if t < 0 then t = 0 elseif t > 1 then t = 1 end
  local qx, qy = ax + dx * t - px, ay + dy * t - py
  return sqrt(qx * qx + qy * qy)
end

local function cercaDe(lineas, x, y, tol)
  for _, l in ipairs(lineas) do
    if #l == 2 then
      if (l[1] - x) ^ 2 + (l[2] - y) ^ 2 <= tol * tol then return true end
    end
    for k = 1, #l - 3, 2 do
      if aSegmento(x, y, l[k], l[k + 1], l[k + 2], l[k + 3]) <= tol then return true end
    end
  end
  return false
end

-- Grupos (unión de lo que queda a menos de `enlace` unidades)
local function grupos(lista, enlace)
  local n = #lista
  local padre = {}
  for i = 1, n do padre[i] = i end
  local function raiz(i) while padre[i] ~= i do padre[i] = padre[padre[i]] i = padre[i] end return i end
  local celda = {}
  local function clave(cx, cy) return cx * 100003 + cy end
  for i, e in ipairs(lista) do
    local cx, cy = floor(e.x / enlace), floor(e.y / enlace)
    for ax = cx - 1, cx + 1 do
      for ay = cy - 1, cy + 1 do
        for _, j in ipairs(celda[clave(ax, ay)] or {}) do
          local o = lista[j]
          if (o.x - e.x) ^ 2 + (o.y - e.y) ^ 2 <= enlace * enlace then
            local a, b = raiz(i), raiz(j)
            if a ~= b then padre[a] = b end
          end
        end
      end
    end
    local k = clave(cx, cy)
    celda[k] = celda[k] or {}
    table.insert(celda[k], i)
  end
  local vistos, cuantos, tam = {}, 0, {}
  for i = 1, n do
    local r = raiz(i)
    if not vistos[r] then vistos[r] = true cuantos = cuantos + 1 end
    tam[r] = (tam[r] or 0) + 1
  end
  local tams = {}
  for _, t in pairs(tam) do tams[#tams + 1] = t end
  table.sort(tams, function(a, b) return a > b end)
  return cuantos, tams
end

local function repetidos(lista)
  local visto, n = {}, 0
  for _, e in ipairs(lista) do
    if e.es == "punto" then
      local k = format("%d:%d", floor(e.x * 2 + 0.5), floor(e.y * 2 + 0.5))
      if visto[k] then n = n + 1 else visto[k] = true end
    end
  end
  return n
end

-- Lo dibujado contra la ruta: -> { n, enRuta, fuera, caminos, otros, tamOtros, repetidos }
local function contra(lista, lineas, enlace, tol)
  local en, fuera = 0, {}
  for _, e in ipairs(lista) do
    if cercaDe(lineas, e.x, e.y, tol) then en = en + 1 else fuera[#fuera + 1] = e end
  end
  local otros, tams = grupos(fuera, enlace)
  return { n = #lista, enRuta = en, fuera = #fuera, otros = otros, tamOtros = tams,
    caminos = (en > 0 and 1 or 0) + otros, repetidos = repetidos(lista) }
end

local function cercaPx(lista, x, y, r)
  local n = 0
  for _, e in ipairs(lista) do
    if e.es == "punto" and (e.x - x) ^ 2 + (e.y - y) ^ 2 < r * r then n = n + 1 end
  end
  return n
end

-- El paso entre puntos de cada mapa (para unir lo que va seguido): el de LineaJuego/Trayecto, max(8, ancho * 3).
local function pasoPuntos(ancho) return max(8, ancho * 3) end

function P.Contar(nombre)
  local V = vNav()
  local Tr = Mu.Trayecto
  local verdad = P.Verdad()
  local r = {}
  local ancho = tonumber(N.Ajuste("nav.lineWidth")) or 4
  -- Mapa de Alfa
  do
    local lista = P.DibujadoAlfa()
    local lineas = proyectar(verdad, function(c, x, y) return Tr.AVista(c, x, y) end)
    r.alfa = contra(lista, lineas, 1.8 * pasoPuntos(ancho), P.TOL)
    local mx, my
    if Tr.YoEnVista then mx, my = Tr.YoEnVista() end
    r.alfa.bajoYo = (mx and my) and cercaPx(lista, mx, my, P.HUECO_YO) or 0
    local aro = Tr.Aro and Tr.Aro()
    if aro and aro:IsShown() then
      local p = aro._points and aro._points[1]
      if p then r.alfa.bajoMeta = cercaPx(lista, p[4], -p[5], P.META_ALFA) end
    end
    r.alfa.bajoMeta = r.alfa.bajoMeta or 0
    local ra = P.DibujadoRastro()
    local g, tams = grupos(ra, 14)
    local alfaMax, tam = 0, 0
    for _, e in ipairs(ra) do
      if not e.huella then alfaMax = max(alfaMax, e.alfa or 0) tam = max(tam, e.tam or 0) end
    end
    r.rastro = { n = #ra, grupos = g, tams = tams, alfa = alfaMax, tam = tam }
  end
  -- Mapa del juego
  do
    local lista = P.DibujadoJuego()
    local w, h = juego.lienzo:GetWidth(), juego.lienzo:GetHeight()
    local lineas = proyectar(verdad, function(c, x, y)
      local ok, a, b = pcall(Cl.MundoAMapa, c, x, y, juego.id)
      a, b = ok and N.LeerNumero(a) or nil, ok and N.LeerNumero(b) or nil
      if not (a and b) or a < -50 or a > 150 or b < -50 or b > 150 then return nil end
      return w * a / 100, h * b / 100
    end)
    r.juego = contra(lista, lineas, 1.8 * pasoPuntos(ancho), P.TOL)
    local mc, mx, my = V.MundoDestino()
    r.juego.bajoMeta = 0
    if mc then
      local ok, a, b = pcall(Cl.MundoAMapa, mc, mx, my, juego.id)
      if ok and a and b then r.juego.bajoMeta = cercaPx(lista, w * a / 100, h * b / 100, P.META_JUEGO) end
    end
  end
  -- Minimapa
  do
    local lista = P.DibujadoMini()
    local Pn = N.Pines
    local radio, giro = Pn.VistaMinimapa()
    local mm = rawget(_G, "Minimap")
    local mitad = (mm:GetWidth() or 140) / 2
    local c0, px, py = Cl.MiPosicionMundo()
    local lineas = proyectar(verdad, function(c, x, y)
      if c ~= c0 or not px then return nil end
      local a, b = Pn.Proyectar(x - px, y - py, giro, radio, mitad, giro ~= nil, false, nil)
      return a, -b
    end)
    local escala = (tonumber(N.Ajuste("nav.minimapRouteSize")) or 1) * (tonumber(N.Ajuste("nav.minimapDotsSize")) or 0.8)
    r.mini = contra(lista, lineas, 1.8 * pasoPuntos(max(1, ancho * escala)), P.TOL)
    r.mini.bajoYo = cercaPx(lista, 0, 0, P.HUECO_YO)
    local mc, mx, my = V.MundoDestino()
    r.mini.bajoMeta = 0
    if mc == c0 and px then
      local a, b = Pn.Proyectar(mx - px, my - py, giro, radio, mitad, giro ~= nil, false, nil)
      r.mini.bajoMeta = cercaPx(lista, a, -b, P.META_MINI)
    end
  end
  if nombre then
    local function linea(que, x)
      return format("%s %d caminos (%d fuera de la ruta en %d grupos%s; %d de %d sobre la ruta; %d repetidos; bajo ti %s, bajo la meta %d)",
        que, x.caminos, x.fuera, x.otros, x.otros > 0 and (": " .. table.concat(x.tamOtros, "/")) or "", x.enRuta, x.n, x.repetidos,
        tostring(x.bajoYo or "-"), x.bajoMeta or 0)
    end
    print(format("CAMINOS [%s] %s", nombre, linea("mapa de Alfa:", r.alfa)))
    print(format("CAMINOS [%s] %s", nombre, linea("mapa del juego:", r.juego)))
    print(format("CAMINOS [%s] %s", nombre, linea("minimapa:", r.mini)))
    print(format("CAMINOS [%s] tu camino de hoy: %d puntos en %d grupos, alfa %.2f, %.0f px", nombre, r.rastro.n, r.rastro.grupos,
      r.rastro.alfa, r.rastro.tam))
  end
  return r
end

---------------------------------------------------------------------------
-- Fotos
---------------------------------------------------------------------------
function P.Foto(nombre)
  SNAPSHOTS = SNAPSHOTS or {}
  local F = rawget(_G, "AlfaMundoMapa")
  if F and F:IsShown() then
    local e, l, b, w, h = DUMP(F)
    SNAPSHOTS[nombre .. "-alfa"] = { entries = e, l = l, b = b, w = w, h = h }
  end
  if juego.lienzo then
    local e, l, b, w, h = DUMP(juego.lienzo)
    SNAPSHOTS[nombre .. "-juego"] = { entries = e, l = l, b = b, w = w, h = h }
  end
  local mm = rawget(_G, "Minimap")
  if mm then
    -- (el minimapa: un fondo, la ruta y una marca de tu flecha en el centro)
    if not P.fondoMini then
      local f = mm:CreateTexture(nil, "BACKGROUND")
      f:SetAllPoints(mm)
      f:SetColorTexture(0.16, 0.2, 0.14, 1)
      P.fondoMini = f
      local yo = CreateFrame("Frame", nil, mm)
      yo:SetSize(12, 12)
      yo:SetPoint("CENTER", mm, "CENTER", 0, 0)
      yo:SetFrameLevel((mm:GetFrameLevel() or 1) + 6)
      local t = yo:CreateTexture(nil, "OVERLAY")
      t:SetAllPoints(yo)
      t:SetColorTexture(1, 0.85, 0.2, 1)
      P.yoMini = yo
    end
    if not mm:GetPoint(1) then mm:SetPoint("CENTER", UIParent, "CENTER", 0, 0) end
    mm:Show()
    local e, l, b, w, h = DUMP(mm)
    SNAPSHOTS[nombre .. "-mini"] = { entries = e, l = l, b = b, w = w, h = h }
  end
end

---------------------------------------------------------------------------
-- Los dos viajes (Toxic: humano 35, sus vuelos; la ruta en Puntos). `momento(nombre, foto)` en cada parada: la prueba
-- revisa, la galería toma fotos. P.abordo = puntos de «Tu camino de hoy» anotados mientras te llevaba el barco.
---------------------------------------------------------------------------
local enAire = false
function P.EnAire() return enAire end

-- A. De Menethil a Dirge (Tanaris): camina al muelle, el barco sale, pantalla de carga, llega a Theramore y sigue.
function P.Barco(momento)
  local V = vNav()
  local Ra = Mu.Rastro
  UnitOnTaxi = function() return enAire end
  local MESON = { c = 0, wx = -3809, wy = -829 }
  local LLEGA = { c = 1, wx = -4007 + 240, wy = -4730.3 + 300 }
  local THERAMORE = { c = 1, wx = -4007, wy = -4730.3 }
  local DIRGE = { c = 1, wx = -7168.27, wy = -3850.27, nombre = "Dirge Hojágil", pnj = 8125 }
  local cam = CAMINANTE({ c = MESON.c, wx = MESON.wx, wy = MESON.wy, fps = 30, vel = VEL_PIE })
  P.cam = cam
  ENTRAR_FIEL({ asentado = true })
  P.Preparar({ mapaAlfa = 1437, mapaJuego = 1437 })
  cam:Destino(DIRGE)
  cam:Andar(4, "quieto")
  P.Zona(1437)
  momento("en Menethil, rumbo al muelle", "barco-1-menethil")
  cam:Andar(60, "flecha")
  local legs, ci = V.Tramos()
  REVISA(legs and legs[ci] and legs[ci].kind == "boat", "no llegó al muelle (el tramo de ahora no es el barco)")
  P.Zona(1437)
  momento("en el muelle de Menethil", "barco-2-muelle")
  -- El barco sale contigo (tú quieto en cubierta): 25 s por el mar
  local antes = Ra.Puntos()
  local x0, y0 = cam.x, cam.y
  for k = 1, 25 do
    cam:Poner(0, x0 + k * 4, y0 + k * 12)
    cam:Andar(1, "quieto")
  end
  momento("en el barco, saliendo de Menethil", "barco-3-a-bordo")
  -- Pantalla de carga: el mar de Kalimdor, 30 s al muelle de Theramore
  PANTALLA_DE_CARGA(LLEGA.c, LLEGA.wx, LLEGA.wy)
  for k = 1, 30 do
    local f = k / 30
    cam:Poner(1, LLEGA.wx + (THERAMORE.wx - LLEGA.wx) * f, LLEGA.wy + (THERAMORE.wy - LLEGA.wy) * f)
    cam:Andar(1, "quieto")
  end
  P.abordo = Ra.Puntos() - antes
  P.Zona(1445)
  for i, s in ipairs({ 0.1, 1, 4 }) do
    cam:Andar(s, "quieto")
    momento(format("llegando a Theramore (+%.1f s)", s), i == 3 and "barco-4-llegada" or nil)
  end
  cam:Andar(20, "flecha")
  momento("caminando tras el barco", "barco-5-sigue")
  return cam
end

-- B. De Astranaar a junto a Auberdine: camina al grifo, vuela (por el camino del vuelo), aterriza y sigue.
function P.Grifo(momento)
  local V = vNav()
  local Tr = Mu.Trayecto
  local cam = P.cam
  UnitOnTaxi = function() return enAire end
  local A, B = V.Nodo(28), V.Nodo(26)
  REVISA(A and B, "sin los maestros de vuelo de Astranaar (28) y Auberdine (26)")
  if not (A and B) then return end
  if not cam then
    cam = CAMINANTE({ c = A.c, wx = A.wx + 120, wy = A.wy + 160, fps = 30, vel = VEL_MONTADO })
    P.cam = cam
    ENTRAR_FIEL({ asentado = true })
    P.Preparar({ mapaAlfa = 1440, mapaJuego = 1440 })
  end
  cam:Poner(A.c, A.wx + 120, A.wy + 160)
  cam:Andar(2, "quieto")
  cam:Destino({ c = B.c, wx = B.wx + 220, wy = B.wy - 260, nombre = "Junto a Auberdine" })
  cam:Andar(4, "quieto")
  P.Zona(1440)
  momento("en Vallefresno, rumbo al grifo", "grifo-1-a-pie")
  cam:Andar(120, "flecha")
  -- Tomar el vuelo (el banco no engancha TakeTaxiNode: Trayecto.AlTomar con las ranuras del juego)
  GetTaxiMapID = function() return 1414 end
  C_TaxiMap = rawget(_G, "C_TaxiMap") or {}
  C_TaxiMap.GetAllTaxiNodes = function()
    return { { slotIndex = 1, nodeID = 28, name = "Astranaar" }, { slotIndex = 2, nodeID = 26, name = "Auberdine" } }
  end
  GetNumRoutes = function() return 1 end
  TaxiGetNodeSlot = function(_, _, origen) return origen and 1 or 2 end
  TaxiNodeName = function(s) return s == 1 and "Astranaar" or "Auberdine" end
  Tr.AlTomar(2)
  enAire = true
  FIRE_EVENT("PLAYER_CONTROL_LOST")
  cam:Andar(1, "quieto")
  -- Por el camino del vuelo (el de Trayecto: el del juego), a 30 yd/s
  local vu = Tr.Vuelo()
  local p = vu and vu.path
  REVISA(p and p.n >= 2, "Trayecto no armó el camino del vuelo")
  local xs, ys = { cam.x }, { cam.y }
  for i = 1, p and p.n or 0 do xs[#xs + 1], ys[#ys + 1] = p.x[i], p.y[i] end
  xs[#xs + 1], ys[#ys + 1] = B.wx, B.wy
  local largo, tramos = 0, {}
  for i = 2, #xs do
    local l = sqrt((xs[i] - xs[i - 1]) ^ 2 + (ys[i] - ys[i - 1]) ^ 2)
    tramos[i] = l
    largo = largo + l
  end
  local seg = max(20, floor(largo / 30))
  for k = 1, seg do
    local falta, i = largo * k / seg, 2
    while i < #xs and falta > tramos[i] do falta = falta - tramos[i] i = i + 1 end
    local f = tramos[i] > 0 and min(1, falta / tramos[i]) or 1
    cam:Poner(A.c, xs[i - 1] + (xs[i] - xs[i - 1]) * f, ys[i - 1] + (ys[i] - ys[i - 1]) * f)
    cam:Andar(1, "quieto")
    if k == floor(seg / 2) then
      P.Zona(1440)
      momento("en el aire, sobre Vallefresno", "grifo-2-aire")
    elseif k == seg - 8 then
      P.Zona(1439)
      momento("en el aire, llegando a Auberdine", nil)
    end
  end
  enAire = false
  FIRE_EVENT("PLAYER_CONTROL_GAINED")
  for i, s in ipairs({ 0.1, 1, 4 }) do
    cam:Andar(s, "quieto")
    momento(format("aterrizando en Auberdine (+%.1f s)", s), i == 3 and "grifo-3-llegada" or nil)
  end
  cam:Andar(20, "flecha")
  momento("caminando tras el grifo", "grifo-4-sigue")
  return cam
end

return P
