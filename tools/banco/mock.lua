-- 1.4.1: como el juego, string.upper/lower solo tocan A-Z (el Lua del banco en
-- Windows usa el idioma del sistema y rompía el «…» y los acentos).
do
  local char, gsub = string.char, string.gsub
  string.upper = function(s) return (gsub(s, "[a-z]", function(c) return char(c:byte() - 32) end)) end
  string.lower = function(s) return (gsub(s, "[A-Z]", function(c) return char(c:byte() + 32) end)) end
end
-- A mocked WoW client for loading Alfa's engine and driving its windows.
-- Frames keep their anchors and sizes and resolve real rectangles; font
-- strings measure text roughly; unknown globals are "comodin" stand-ins.

-- 1.7.9: el banco vive siempre el mismo día (14/12/2026, mediodía; el reloj sí corre). Con la fecha de la PC, el 16/12
-- empezó la Fiesta de Invierno y cinco escenas fallaron sin que nadie tocara nada. BANCO_FECHA=real usa la de hoy.
if not (os.getenv and os.getenv("BANCO_FECHA") == "real") then
  local ahora, fecha = os.time, os.date
  local corre = ahora({ year = 2026, month = 12, day = 14, hour = 12, min = 0, sec = 0 }) - ahora()
  os.time = function(t) if t then return ahora(t) end return ahora() + corre end
  os.date = function(f, t) return fecha(f or "%c", t or os.time()) end
end

local real = { string=string, table=table, math=math, pairs=pairs, ipairs=ipairs,
  type=type, tostring=tostring, tonumber=tonumber, select=select, next=next,
  pcall=pcall, xpcall=xpcall, error=error, assert=assert, unpack=unpack,
  setmetatable=setmetatable, getmetatable=getmetatable, rawget=rawget,
  rawset=rawset, rawequal=rawequal, coroutine=coroutine, loadstring=loadstring,
  print=print, debug=debug, os={time=os.time, date=os.date, clock=os.clock} }

ERRORS = {}
local function note(where, e) ERRORS[#ERRORS + 1] = where .. ": " .. tostring(e) end
NOTE = note

-- 1.4.7 (R67): el manejador de errores como el del juego. seterrorhandler
-- cambia el que se usa y geterrorhandler da el puesto (antes daba uno nuevo cada
-- vez y seterrorhandler no hacía nada: el manejador de Alfa, Errores.lua, nunca
-- se probaba). Los errores de los scripts, ganchos, temporizadores y archivos
-- pasan por él, como en el juego; el del banco los anota en ERRORS con dónde
-- fue. Si un manejador puesto se traga el error, el banco igual lo anota.
local dondeBanco
local function manejadorBanco(e) note(dondeBanco or "errorhandler", e) end
local manejadorPuesto = manejadorBanco
BANCO_MANEJADOR = manejadorBanco
function geterrorhandler() return manejadorPuesto end
function seterrorhandler(fn)
  if type(fn) ~= "function" then error("Usage: seterrorhandler(errfunc)", 2) end
  manejadorPuesto = fn
end
function BANCO_ERROR(where, e)
  local antes = #ERRORS
  local h = manejadorPuesto
  if h == manejadorBanco then note(where, e) return end
  local prev = dondeBanco
  dondeBanco = where
  local ok, e2 = pcall(h, e)
  dondeBanco = prev
  if not ok then note("errorhandler roto", e2) end
  if #ERRORS == antes then note(where, e) end
end

local comodin_mt = {}
local function Comodin() return setmetatable({}, comodin_mt) end
comodin_mt.__index = function(t, k) local c = Comodin(); rawset(t, k, c); return c end
comodin_mt.__call = function() return nil end
comodin_mt.__tostring = function() return "comodin" end
COMODIN = Comodin

---------------------------------------------------------------------------
-- Frames
---------------------------------------------------------------------------
local Frame = {}
local frame_mt = {}
local allFrames = {}
local eventFrames = {}
local named = {}
UIP = nil

RATON_DE_FABRICA = { Button = true, CheckButton = true, Slider = true, EditBox = true, ItemButton = true }
local function newObj(kind, parent)
  local o = { _kind = kind, _parent = parent, _points = {}, _shown = true, _alpha = 1, _scripts = {}, _hooks = {},
    _events = {}, _level = parent and (rawget(parent, "_level") or 0) + 1 or 0, _children = {}, _scale = 1,
    _text = nil, _enabled = true }
  setmetatable(o, frame_mt)
  -- 1.4.1: como el juego, un botón (y un deslizador, una casilla, un cuadro
  -- de texto) nace tomando el ratón aunque no tenga nada dibujado.
  if RATON_DE_FABRICA[kind] then o._mouse, o._clic, o._movim = true, true, true end
  if parent and rawget(parent, "_children") then table.insert(parent._children, o) end
  allFrames[#allFrames + 1] = o
  return o
end

MISSING = {}
frame_mt.__index = function(t, k)
  return Frame[k]
end

-- Perfilador (tools/perfil.py): con PERFIL_ON, cada script suma su tiempo
-- en PERFIL_T[clave] (archivo:línea de la función) y PERFIL_N[clave].
PERFIL_T, PERFIL_N, PERFIL_EV = {}, {}, {}
local clock = function() return PERFIL_RELOJ() end
PERFIL_RELOJ = os.clock
local function claveDe(fn)
  -- ns.Safe(fn) / N.Protegido(fn) (1.4.7, Base/Base.lua) envuelven: se mira la función de adentro.
  for _ = 1, 3 do
    local i, dentro = debug.getinfo(fn, "S"), nil
    if i and (i.short_src:find("Init.lua", 1, true) or i.short_src:find("Base[/\\]Base%.lua")) then
      for u = 1, 4 do
        local n, v = debug.getupvalue(fn, u)
        if n == "fn" and type(v) == "function" then dentro = v end
      end
    end
    if dentro then fn = dentro else break end
  end
  local i = debug.getinfo(fn, "S")
  return (i and i.short_src or "?") .. ":" .. tostring(i and i.linedefined or 0)
end
-- 1.5.7 (H6, medir bien): la clave de cada función se arma una sola vez y se
-- guarda (claves débiles: no retiene a nadie). Antes se armaba DESPUÉS de tomar la
-- marca de memoria (debug.getinfo y juntar textos): ~1,1 KB de basura del banco
-- cobrada a cada llamada medida (2 MB por minuto a cualquier OnUpdate).
local CLAVES = setmetatable({}, { __mode = "k" })
local function claveGuardada(fn)
  local k = CLAVES[fn]
  if not k then k = claveDe(fn) CLAVES[fn] = k end
  return k
end
PERFIL_CLAVE = claveGuardada
-- (y «script clave», por script: OnUpdate, OnEvent...)
local CLAVES_SCRIPT = {}
local function claveScript(script, fn)
  local t = CLAVES_SCRIPT[script]
  if not t then t = setmetatable({}, { __mode = "k" }) CLAVES_SCRIPT[script] = t end
  local k = t[fn]
  if not k then k = script .. " " .. claveGuardada(fn) t[fn] = k end
  return k
end
PERFIL_CLAVE_SCRIPT = claveScript
PERFIL_KB = {}
-- Memoria nueva (KB) desde PERFIL_MARCA(): con el recolector parado, es la
-- basura que deja cada manejador (perfil.lua lo para).
function PERFIL_MARCA() return collectgarbage("count") end
function PERFIL_SUMAR(clave, dt, m0)
  -- (1.5.7, H6: la memoria se lee antes de anotar: una clave nueva agranda las tablas del perfil,
  -- y esa basura es del banco, no de quien se mide)
  local kb = m0 and (collectgarbage("count") - m0)
  PERFIL_T[clave] = (PERFIL_T[clave] or 0) + dt
  PERFIL_N[clave] = (PERFIL_N[clave] or 0) + 1
  if kb then PERFIL_KB[clave] = (PERFIL_KB[clave] or 0) + kb end
end
-- (1.5.7, H6) Medir una llamada y devolver lo suyo sin armar una tabla con sus resultados
-- ({ fn(...) } por llamada era basura del banco cobrada al medido):
--   return PERFIL_MEDIR(clave, fn, ...)
local function cerrarMedida(clave, m0, t0, ...)
  PERFIL_SUMAR(clave, PERFIL_RELOJ() - t0, m0)
  return ...
end
function PERFIL_MEDIR(clave, fn, ...)
  local m0, t0 = PERFIL_MARCA(), PERFIL_RELOJ()
  return cerrarMedida(clave, m0, t0, fn(...))
end
local function correr(fn, self, script, ...)
  if not PERFIL_ON then return pcall(fn, self, ...) end
  local clave = claveScript(script, fn) -- (1.5.7, H6: antes de la marca)
  local m0, t0 = PERFIL_MARCA(), clock()
  local ok, e = pcall(fn, self, ...)
  local dt = clock() - t0
  PERFIL_SUMAR(clave, dt, m0)
  if script == "OnEvent" then local ev = ...; PERFIL_EV[ev] = (PERFIL_EV[ev] or 0) + dt end
  return ok, e
end
local SIN_GANCHOS = {} -- (1.5.7, H6: sin una tabla nueva por cada script disparado)
local function fire(self, script, ...)
  local fn = self._scripts[script]
  if fn then
    local ok, e = correr(fn, self, script, ...)
    if not ok then BANCO_ERROR("script " .. script, e) end
  end
  for _, h in ipairs(self._hooks[script] or SIN_GANCHOS) do
    local ok, e = correr(h, self, script, ...)
    if not ok then BANCO_ERROR("hook " .. script, e) end
  end
end
FIRE = fire

function Frame:GetObjectType() return self._kind end
function Frame:IsObjectType(k) return self._kind == k end
function Frame:GetName() return self._name end
function Frame:IsForbidden() return false end
function Frame:SetParent(p)
  local old = self._parent
  -- 1.5.0 (la mancha del juego): como el juego, cambiar de padre puede hacer que el
  -- marco aparezca o desaparezca, y entonces corren su OnShow / OnHide (con la
  -- mancha de quien lo cambió de padre).
  local antes = rawget(self, "_shown") and self:IsVisible() or false
  if old and old._children then for i = #old._children, 1, -1 do if old._children[i] == self then table.remove(old._children, i) end end end
  self._parent = p
  if p and p._children then table.insert(p._children, self) end
  if rawget(self, "_shown") then
    local ahora = self:IsVisible()
    if ahora and not antes then fire(self, "OnShow") elseif antes and not ahora then fire(self, "OnHide") end
  end
end
function Frame:GetParent() return self._parent end
function Frame:GetChildren() local out = {} for _, c in ipairs(self._children) do if c._kind ~= "Texture" and c._kind ~= "FontString" then out[#out+1] = c end end return unpack(out) end
function Frame:GetRegions() local out = {} for _, c in ipairs(self._children) do if c._kind == "Texture" or c._kind == "FontString" then out[#out+1] = c end end return unpack(out) end
function Frame:SetSize(w, h) self._w, self._h = w, h end
function Frame:SetWidth(w) self._w = w end
function Frame:SetHeight(h) self._h = h end
function Frame:SetPoint(point, rel, relPoint, x, y)
  if type(rel) == "number" then rel, relPoint, x, y = nil, nil, rel, relPoint end
  if type(rel) == "string" then rel = named[rel] end
  if rel == nil then rel = self._parent end
  if type(relPoint) == "number" then relPoint, x, y = nil, relPoint, x end
  relPoint = relPoint or point
  for i = #self._points, 1, -1 do if self._points[i][1] == point then table.remove(self._points, i) end end
  self._points[#self._points + 1] = { point, rel, relPoint, x or 0, y or 0 }
end
function Frame:ClearAllPoints() self._points = {} end
function Frame:SetAllPoints(rel)
  rel = rel or self._parent
  if type(rel) == "string" then rel = named[rel] end
  self._points = { { "TOPLEFT", rel, "TOPLEFT", 0, 0 }, { "BOTTOMRIGHT", rel, "BOTTOMRIGHT", 0, 0 } }
end
function Frame:GetNumPoints() return #self._points end
function Frame:GetPoint(i)
  local p = self._points[i or 1]
  if not p then return nil end
  return p[1], p[2], p[3], p[4], p[5]
end

local HX = { TOPLEFT = 0, LEFT = 0, BOTTOMLEFT = 0, TOP = 0.5, CENTER = 0.5, BOTTOM = 0.5, TOPRIGHT = 1, RIGHT = 1, BOTTOMRIGHT = 1 }
local HY = { TOPLEFT = 1, TOP = 1, TOPRIGHT = 1, LEFT = 0.5, CENTER = 0.5, RIGHT = 0.5, BOTTOMLEFT = 0, BOTTOM = 0, BOTTOMRIGHT = 0 }

-- 1.3.8: el tamaño de la pantalla simulada (de fábrica 1920 x 1080).
-- PANTALLA_SIMULADA(3840, 1080) simula una ventana sobre dos monitores; un
-- UIParent con anclas propias (el Escritorio de Alfa lo achica) se calcula
-- como cualquier marco.
local PANT = { 1920, 1080 }
function PANTALLA_SIMULADA(w, h) PANT[1], PANT[2] = w or 1920, h or 1080 end
function PANTALLA_TAM() return PANT[1], PANT[2] end
-- 1.4.5 (28): la escala de verdad, como el juego. Con BANCO_ESCALA (la
-- variable de la escena o del entorno), cada marco mide en sus propias
-- unidades: GetRect/GetLeft/GetWidth... dan su tamaño y su lugar divididos
-- entre su escala efectiva (la suya por la de cada padre, hasta uno con
-- SetIgnoreParentScale), sus anclas se desplazan en sus unidades y
-- GetEffectiveScale da ese producto. Sin ella, todo como antes (escala 1).
-- RECT_PANTALLA(f) da el rectángulo en la pantalla (lo que dibuja dump.lua).
local ENV_ESCALA = os and os.getenv and os.getenv("BANCO_ESCALA")
ENV_ESCALA = ENV_ESCALA ~= nil and ENV_ESCALA ~= "" and ENV_ESCALA ~= "0"
local function escalaReal()
  local g = rawget(_G, "BANCO_ESCALA")
  if g ~= nil then return g ~= false and g ~= 0 and g ~= "0" end
  return ENV_ESCALA
end
ESCALA_REAL = escalaReal
local function escalaDe(f)
  if not escalaReal() then return 1 end
  local e, x = 1, f
  for _ = 1, 40 do
    if type(x) ~= "table" then break end
    local s = tonumber(rawget(x, "_scale")) or 1
    if s > 0 then e = e * s end
    if rawget(x, "_sinEscalaPadre") then break end
    x = rawget(x, "_parent")
  end
  return e
end
ESCALA_EFECTIVA = escalaDe
local depth = 0
local function rect(self)
  local es = escalaDe(self)
  if self == UIP and #self._points == 0 then return 0, 0, PANT[1] / es, PANT[2] / es end
  depth = depth + 1
  if depth > 60 then depth = depth - 1; return 0, 0, self._w or 0, self._h or 0 end
  local left, right, cx, top, bottom, cy
  for _, p in ipairs(self._points) do
    local rel = p[2]
    local rl, rb, rw, rh = 0, 0, PANT[1], PANT[2]
    if rel and rel ~= self then
      rl, rb, rw, rh = rect(rel)
      local er = escalaDe(rel)
      if er ~= 1 then rl, rb, rw, rh = rl * er, rb * er, rw * er, rh * er end
    end
    local ax = rl + rw * (HX[p[3]] or 0.5) + p[4] * es
    local ay = rb + rh * (HY[p[3]] or 0.5) + p[5] * es
    local hx, hy = HX[p[1]] or 0.5, HY[p[1]] or 0.5
    if hx == 0 then left = ax elseif hx == 1 then right = ax else cx = ax end
    if hy == 0 then bottom = ay elseif hy == 1 then top = ay else cy = ay end
  end
  local w, h = self._w, self._h
  if self._kind == "FontString" and (not w or w == 0) then w = self:GetStringWidth() end
  if self._kind == "FontString" and (not h or h == 0) then h = self:GetStringHeight() end
  w, h = (w or 0) * es, (h or 0) * es
  local l, b
  if left and right then l, w = left, right - left
  elseif left then l = left
  elseif right then l = right - w
  elseif cx then l = cx - w / 2
  else l = 0 end
  if bottom and top then b, h = bottom, top - bottom
  elseif bottom then b = bottom
  elseif top then b = top - h
  elseif cy then b = cy - h / 2
  else b = 0 end
  depth = depth - 1
  if es ~= 1 then return l / es, b / es, w / es, h / es end
  return l, b, w, h
end
function RECT_PANTALLA(f)
  local l, b, w, h = rect(f)
  local e = escalaDe(f)
  return l * e, b * e, w * e, h * e
end
function Frame:GetWidth() local _, _, w = rect(self) return w end
function Frame:GetHeight() local _, _, _, h = rect(self) return h end
function Frame:GetSize() local _, _, w, h = rect(self) return w, h end
function Frame:GetLeft() local l = rect(self) return l end
function Frame:GetBottom() local _, b = rect(self) return b end
function Frame:GetRight() local l, _, w = rect(self) return l + w end
function Frame:GetTop() local _, b, _, h = rect(self) return b + h end
function Frame:GetCenter() local l, b, w, h = rect(self) return l + w / 2, b + h / 2 end
function Frame:GetRect() return rect(self) end

function Frame:Show()
  local was = self:IsVisible()
  self._shown = true
  if not was and self:IsVisible() then fire(self, "OnShow") end
end
function Frame:Hide()
  local was = self:IsVisible()
  self._shown = false
  if was then fire(self, "OnHide") end
end
function Frame:SetShown(on) if on then self:Show() else self:Hide() end end
function Frame:IsShown() return self._shown end
function Frame:IsVisible()
  -- rawget: un padre "comodín" (marco de Blizzard que el banco no simula) crea
  -- otro comodín en cada lectura y la cadena de padres no terminaría nunca.
  local f = self
  while f do
    if not rawget(f, "_shown") then return false end
    f = rawget(f, "_parent")
  end
  return true
end
-- 1.7.0: como el juego, la opacidad de una textura o de un texto es UNA: la de SetAlpha y la de su color son el
-- mismo valor (la documentacion del juego da a GetTextColor y a GetAlpha el mismo aspecto, Alpha). Por eso volver a
-- pintar un color le quita la opacidad a quien la puso con SetAlpha: lo escondido (0) queda solido. El banco las
-- guardaba aparte y no lo veia (la banda clara sobre la meta, 10/12). OPACIDAD_PERDIDA, si es una tabla, anota
-- quien lo hace: { [archivo:linea] = veces }, y OPACIDAD_A_MANO(region) dice si la suya la puso SetAlpha (solo con
-- esa tabla: una marca en cada una de miles de texturas se comia el techo de memoria de los modulos).
local REGIONES = { Texture = true, FontString = true, Line = true, MaskTexture = true }
local OPACIDAD_ARCHIVO = os and os.getenv and os.getenv("BANCO_OPACIDAD")
if OPACIDAD_ARCHIVO == "" then OPACIDAD_ARCHIVO = nil end
if OPACIDAD_ARCHIVO then OPACIDAD_PERDIDA = {} end
local aMano = setmetatable({}, { __mode = "k" })
function OPACIDAD_A_MANO(f) return aMano[f] == true end
function Frame:SetAlpha(a) self._alpha = a; if rawget(_G, "OPACIDAD_PERDIDA") and REGIONES[self._kind] then aMano[self] = true end end
local function opacidadDelColor(self, a)
  if a ~= nil and type(a) ~= "number" then note("SetVertexColor", "opacidad que no es un numero: " .. type(a) .. "\n" .. debug.traceback()) a = nil end
  a = a or 1
  local vigila = rawget(_G, "OPACIDAD_PERDIDA")
  if vigila and aMano[self] and math.abs((tonumber(self._alpha) or 1) - a) > 0.004 then
    local sitio
    for n = 3, 12 do
      local i = debug.getinfo(n, "Sl")
      if not i then break end
      local f = tostring(i.source):gsub("^@", "")
      if not f:find("mock.lua", 1, true) then
        local uno = f:match("[^/\\]+$") .. ":" .. tostring(i.currentline)
        sitio = sitio and (sitio .. " < " .. uno) or uno
        if n >= 6 then break end
      end
    end
    vigila[sitio or "?"] = (vigila[sitio or "?"] or 0) + 1
    -- BANCO_OPACIDAD=<archivo>: cada sitio, una vez por escena, para revisarlos juntos tras la bateria.
    if OPACIDAD_ARCHIVO and vigila[sitio or "?"] == 1 and not (sitio or ""):find("Tokens.lua", 1, true) then
      local f = io.open(OPACIDAD_ARCHIVO, "a")
      if f then f:write((sitio or "?") .. "\n") f:close() end
    end
  end
  if self._alpha ~= a then self._alpha = a end
  if vigila then aMano[self] = nil end
end
function Frame:GetAlpha() return self._alpha end
-- Como el juego: el alfa propio por el de cada padre (1.4.1).
function Frame:GetEffectiveAlpha()
  local a, x = 1, self
  for _ = 1, 40 do
    if not x then break end
    a = a * (tonumber(rawget(x, "_alpha")) or 1)
    x = rawget(x, "_parent")
  end
  return a
end
function Frame:SetScale(s)
  if type(s) ~= "number" or s <= 0 then
    -- como el juego (con BANCO_ESCALA): una escala de 0, negativa o que no es número es un error
    if escalaReal() then note("SetScale", "escala no válida " .. tostring(s) .. "\n" .. debug.traceback()) end
    return
  end
  self._scale = s
end
function Frame:GetScale() return self._scale end
function Frame:GetEffectiveScale() return escalaDe(self) end
function Frame:SetFrameLevel(l) self._level = l end
function Frame:GetFrameLevel() return self._level or 0 end
function Frame:SetFrameStrata(s) self._strata = s end
function Frame:GetFrameStrata() return self._strata or "MEDIUM" end
-- 1.4.1 (bug de Toxic: «no puedo picarle a un enemigo lejos, la cámara no se
-- mueve, no puedo clicar las pestañas de profesiones ni el volumen»): como el
-- juego, poner o enganchar un script del ratón PRENDE el ratón del marco solo.
-- OnMouseDown/OnMouseUp/OnDoubleClick -> el clic; OnEnter/OnLeave -> el paso;
-- OnMouseWheel -> la rueda. Así un HookScript("OnMouseDown") sobre un ancla
-- invisible la volvía una pared que se traga el clic y el arrastre de la cámara.
local RATON_IMPLICITO = { OnMouseDown = "_clic", OnMouseUp = "_clic", OnDoubleClick = "_clic",
  OnEnter = "_movim", OnLeave = "_movim", OnMouseWheel = "_rueda" }
local function ratonImplicito(self, s, fn)
  local campo = fn and RATON_IMPLICITO[s]
  if not campo then return end
  rawset(self, campo, true)
  if campo ~= "_rueda" then rawset(self, "_mouse", true) end
  rawset(self, "_ratonPor", rawget(self, "_ratonPor") or debug.traceback("", 3):sub(1, 600))
end
-- 1.5.8 (banco): los marcos que alguna vez tuvieron OnUpdate, en orden (CON_ONUPDATE), para
-- que un cuadro de verdad (comun.lua, CUADRO_JUEGO) dispare los visibles sin recorrer los
-- miles de marcos de ALL_FRAMES en cada cuadro.
local conOnUpdate, enLista = {}, {}
CON_ONUPDATE = conOnUpdate
local function anotarOnUpdate(self, s, fn)
  if s == "OnUpdate" and fn and not enLista[self] then
    enLista[self] = true
    conOnUpdate[#conOnUpdate + 1] = self
  end
end
function Frame:SetScript(s, fn) self._scripts[s] = fn; ratonImplicito(self, s, fn); anotarOnUpdate(self, s, fn) end
function Frame:GetScript(s) return self._scripts[s] end
function Frame:HasScript(s) return true end
function Frame:HookScript(s, fn) self._hooks[s] = self._hooks[s] or {}; table.insert(self._hooks[s], fn); ratonImplicito(self, s, fn); anotarOnUpdate(self, s, fn) end
-- 1.4.7: como el juego moderno, un evento que el cliente no conoce truena al
-- registrarlo. Una escena dice cuáles con BANCO_EVENTOS_DESCONOCIDOS = { NOMBRE = true }.
function Frame:RegisterEvent(ev)
  local desconocidos = rawget(_G, "BANCO_EVENTOS_DESCONOCIDOS")
  if type(desconocidos) == "table" and desconocidos[ev] then error('Attempt to register unknown event "' .. tostring(ev) .. '"', 2) end
  self._events[ev] = true; eventFrames[self] = true
end
-- Como el juego: un evento de unidad registrado para ciertas unidades solo
-- llega por ellas (1.3.5, N.DeUnidad / ns.RegisterUnitOnly).
function Frame:RegisterUnitEvent(ev, u1, u2)
  self._events[ev] = true; eventFrames[self] = true
  if u1 then
    self._unidades = self._unidades or {}
    self._unidades[ev] = { [u1] = true, [u2 or u1] = true }
  end
end
function Frame:UnregisterEvent(ev) self._events[ev] = nil end
function Frame:UnregisterAllEvents() self._events = {} end
function Frame:IsEventRegistered(ev) return self._events[ev] == true end
function Frame:EnableMouse(on) on = on and true or false; self._mouse = on; self._clic = on; self._movim = on end
function Frame:IsMouseEnabled() return self._mouse end
-- 1.4.0 (control): como el juego, el clic y el paso del ratón por separado
-- (un marco que solo «ve» el ratón deja pasar el clic al mundo).
function Frame:SetMouseClickEnabled(on) self._clic = on and true or false; self._mouse = self._clic or self._movim end
function Frame:SetMouseMotionEnabled(on) self._movim = on and true or false; self._mouse = self._clic or self._movim end
function Frame:IsMouseClickEnabled() if self._clic == nil then return self._mouse and true or false end return self._clic end
function Frame:IsMouseMotionEnabled() if self._movim == nil then return self._mouse and true or false end return self._movim end
function Frame:IsMouseOver() return false end
function Frame:SetEnabled(on) self._enabled = on and true or false end
function Frame:Enable() self._enabled = true end
function Frame:Disable() self._enabled = false end
function Frame:IsEnabled() return self._enabled end
function Frame:Click(button) fire(self, "PreClick", button or "LeftButton"); fire(self, "OnClick", button or "LeftButton", false); fire(self, "PostClick", button or "LeftButton") end
function Frame:IsProtected() return false end
function Frame:CreateTexture(name, layer, tmpl, sub)
  local t = newObj("Texture", self)
  t._layer, t._sub = layer, sub
  t._vc = { 1, 1, 1, 1 }
  if name then named[name] = t; _G[name] = t end
  return t
end
-- 1.5.0 (mapa): una máscara no se dibuja; las texturas que la usan la anotan (dump.lua y
-- render.py la aplican, como el juego: fuera de su rectángulo, nada).
function Frame:CreateMaskTexture() local t = self:CreateTexture() t._esMascara = true return t end
-- Las líneas (las de la ruta en los mapas): una textura con sus dos puntas.
function Frame:CreateLine(name, layer, tmpl, sub)
  local t = self:CreateTexture(name, layer, tmpl, sub)
  t._kind = "Line"
  return t
end
function Frame:SetStartPoint(p, rel, x, y) self._ini = { p, rel, x, y } end
function Frame:SetEndPoint(p, rel, x, y) self._fin = { p, rel, x, y } end
function Frame:SetThickness(t) self._grueso = t end
function Frame:CreateFontString(name, layer, template)
  local t = newObj("FontString", self)
  t._layer = layer
  -- Como el juego: sin plantilla, el texto no tiene letra hasta SetFont o
  -- SetFontObject, y un SetText antes es un error ("Font not set").
  t._letra = template ~= nil
  t._wrap = true
  t._font = { "Fonts\\FRIZQT__.TTF", 12, "" }
  t._tc = { 1, 1, 1, 1 }
  if name then named[name] = t; _G[name] = t end
  return t
end
function Frame:CreateAnimationGroup()
  local g = Comodin()
  rawset(g, "CreateAnimation", function() return Comodin() end)
  rawset(g, "IsPlaying", function() return false end)
  return g
end
-- Textures
-- (1.8.0: el filtro del cuarto valor, "LINEAR" | "NEAREST" | "TRILINEAR", queda en _filtro; sin él, el del juego)
function Frame:SetTexture(t, _, _, filtro)
  self._filtro = filtro
  if self._tex == "color" then -- (ya no es la de SetColorTexture: queda el color que la tiñe, si tenia)
    local v = rawget(self, "_vt")
    self._vc = v and { v[1], v[2], v[3], 1 } or nil
    if v then self._ct, self._vt = nil, nil end
  end
  self._tex = t
  return true
end
function Frame:GetTexture() return self._tex end
-- (El color de SetColorTexture es la textura misma, con su propia opacidad; el de SetVertexColor la multiplica.)
-- (_vc: lo que se ve; _vt: el color que la tiñe; _ct: el de la textura, si no es blanca. Las del Kit son blancas y
-- teñidas, y son miles: ahi _vt y _vc son la misma tabla, que la memoria de cada modulo se mide)
function Frame:SetColorTexture(r, g, b, a)
  self._tex = "color"; self._vc = { r, g, b, a or 1 }
  if rawget(self, "_vt") then self._ct, self._vt = nil, nil end
end
function Frame:SetVertexColor(r, g, b, a)
  if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then note("SetVertexColor", "bad colour " .. tostring(r) .. "," .. tostring(g) .. "," .. tostring(b) .. "\n" .. debug.traceback()) end
  if self._tex == "color" then
    local ct = rawget(self, "_ct")
    if not ct and not rawget(self, "_vt") then ct = self._vc end
    if ct and not (ct[1] == 1 and ct[2] == 1 and ct[3] == 1) then
      self._ct, self._vt, self._vc = ct, { r, g, b }, { ct[1] * r, ct[2] * g, ct[3] * b, ct[4] }
    else
      self._vc = { r, g, b, (ct or self._vc)[4] }
      self._vt = self._vc
    end
  else
    self._vc = { r, g, b, 1 }
  end
  opacidadDelColor(self, a)
end
function Frame:GetVertexColor()
  local c = rawget(self, "_vt") or self._tex ~= "color" and self._vc or { 1, 1, 1 }
  return c[1], c[2], c[3], self._alpha
end
function Frame:SetTexCoord(...) self._tc4 = { ... } end
function Frame:GetTexCoord() return 0, 0, 0, 1, 1, 0, 1, 1 end
function Frame:SetGradient(orient, c1, c2)
  if type(c1) == "table" and type(c2) == "table" then self._grad = { orient, { c1.r, c1.g, c1.b, c1.a or 1 }, { c2.r, c2.g, c2.b, c2.a or 1 } } end
end
function Frame:SetBlendMode() end
function Frame:SetDesaturated() end
function Frame:SetDrawLayer(l, s) self._layer, self._sub = l, s end
function Frame:GetDrawLayer() return self._layer or "ARTWORK", self._sub or 0 end
function Frame:SetHorizTile() end
function Frame:SetVertTile() end
function Frame:SetSnapToPixelGrid() end
function Frame:SetTexelSnappingBias() end
function Frame:SetRotation() end
function Frame:AddMaskTexture(m)
  if not m then return end
  self._mascaras = self._mascaras or {}
  for _, o in ipairs(self._mascaras) do if o == m then return end end
  self._mascaras[#self._mascaras + 1] = m
end
function Frame:RemoveMaskTexture(m)
  local l = self._mascaras
  if not l then return end
  for i = #l, 1, -1 do if l[i] == m then table.remove(l, i) end end
end
function Frame:GetNumMaskTextures() return self._mascaras and #self._mascaras or 0 end
function Frame:GetMaskTexture(i) return self._mascaras and self._mascaras[i] end
-- Font strings
function Frame:SetText(t)
  if self._kind == "FontString" and not rawget(self, "_letra") then
    note("SetText", "Font not set (el texto no tiene letra)\n" .. debug.traceback())
  end
  if t ~= nil and type(t) ~= "string" and type(t) ~= "number" then note("SetText", "bad text " .. type(t) .. "\n" .. debug.traceback()) end
  -- 1.4.0: como Forever, un texto se acomoda (con su letra y la pantalla de
  -- ese momento: BANCO_GEN_LETRA) solo cuando cambia; _lay guarda con qué.
  local nuevo = t ~= nil and tostring(t) or nil
  if self._kind == "FontString" and (nuevo ~= self._text or not self._lay) then
    self._lay = { size = (self._font and self._font[2]) or 12, path = self._font and self._font[1], gen = rawget(_G, "BANCO_GEN_LETRA") or 0 }
  end
  self._text = nuevo
  if self._kind == "EditBox" then fire(self, "OnTextChanged", false) end
end
function Frame:SetFormattedText(f, ...)
  if self._kind == "FontString" and not rawget(self, "_letra") then
    note("SetFormattedText", "Font not set (el texto no tiene letra)\n" .. debug.traceback())
  end
  self._text = string.format(f, ...)
end
function Frame:GetText() return self._text end
function Frame:SetFont(path, size, flags) self._font = { path, size or 12, flags or "" }; self._letra = true; return true end
function Frame:GetFont() local f = self._font or { "Fonts\\FRIZQT__.TTF", 12, "" } return f[1], f[2], f[3] end
function Frame:SetFontObject(o) if o ~= nil then self._letra = true end end
function Frame:SetTextColor(r, g, b, a)
  if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then note("SetTextColor", "bad colour\n" .. debug.traceback()) end
  if self._kind ~= "FontString" then self._tc = { r, g, b, a or 1 } return end
  self._tc = { r, g, b, 1 }
  opacidadDelColor(self, a)
end
function Frame:GetTextColor()
  local c = self._tc or { 1, 1, 1, 1 }
  return c[1], c[2], c[3], self._kind == "FontString" and self._alpha or c[4]
end
function Frame:SetShadowColor() end
function Frame:SetShadowOffset(x, y) self._sombra = { x or 0, y or 0 } end
function Frame:GetShadowOffset() local s = self._sombra or { 0, 0 } return s[1], s[2] end
function Frame:SetJustifyH(j) self._jh = j end
function Frame:SetJustifyV(j) self._jv = j end
function Frame:GetJustifyH() return self._jh or "CENTER" end -- (como el juego: sin tocarlo, centrado)
function Frame:GetJustifyV() return self._jv or "MIDDLE" end
function Frame:SetWordWrap(on) self._wrap = on and true or false end
function Frame:SetNonSpaceWrap() end
function Frame:SetMaxLines(n) self._max = n end
function Frame:SetSpacing() end
function Frame:SetIndentedWordWrap() end
local function plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "XX")) end
local function textW(self)
  local size = (self._font and self._font[2]) or 12
  local longest = 0
  -- 1.5.0: el chino, el japonés y el hangul (y sus signos de ancho completo,
  -- «，：？») miden una letra entera (1 em) en el juego, no 0,57: antes el banco
  -- los medía angostos y dejaba pasar cajas donde no caben.
  for line in (plain(self._text) .. "\n"):gmatch("(.-)\n") do
    local n = #line:gsub("[\128-\191]", "")
    if line:find("[\227-\239]") then
      local _, anchas = line:gsub("[\227-\237][\128-\191][\128-\191]", "")
      local _, anchas2 = line:gsub("\239[\188\189][\128-\191]", "")
      n = n + (anchas + anchas2) * 0.75
    end
    -- 1.5.9: la raya «—» y el «%» son letras anchas (con 0,57 salían «cortados» textos que en el juego caben).
    local _, rayas = line:gsub("\226\128\148", "")
    local _, porciento = line:gsub("%%", "")
    n = n + rayas * 0.6 + porciento * 0.5
    if n > longest then longest = n end
  end
  -- ancho medio de una letra; una escena puede subirlo (BANCO_LETRA) para dejar margen
  return longest * size * (rawget(_G, "BANCO_LETRA") or 0.57)
end
function Frame:GetUnboundedStringWidth() return textW(self) end
function Frame:GetStringWidth()
  local w = textW(self)
  if self._w and self._w > 0 and w > self._w then return self._w end
  return w
end
function Frame:GetNumLines()
  local w = textW(self)
  local lines = 0
  for _ in (plain(self._text) .. "\n"):gmatch("(.-)\n") do lines = lines + 1 end
  if self._wrap and self._w and self._w > 0 and w > self._w then lines = lines + math.floor(w / self._w) end
  if self._max and self._max > 0 and lines > self._max then lines = self._max end
  if (self._text or "") == "" then return 0 end
  return lines
end
function Frame:GetStringHeight()
  local size = (self._font and self._font[2]) or 12
  return math.max(1, self:GetNumLines()) * (size + 3)
end
function Frame:GetLineHeight() return 14 end
function Frame:IsTruncated() return false end
-- Buttons
function Frame:SetNormalTexture() end
function Frame:SetHighlightTexture() end
function Frame:SetPushedTexture() end
function Frame:SetDisabledTexture() end
function Frame:SetCheckedTexture() end
function Frame:GetNormalTexture() return self:CreateTexture() end
function Frame:GetHighlightTexture() return self:CreateTexture() end
function Frame:GetPushedTexture() return self:CreateTexture() end
function Frame:SetChecked(on) self._checked = on end
function Frame:GetChecked() return self._checked end
function Frame:RegisterForClicks() end
-- 1.5.0: el texto de un botón (Button:GetFontString): el banco no arma uno propio
-- (como un botón sin plantilla de texto en el juego).
function Frame:GetFontString() return rawget(self, "_fontString") end
function Frame:RegisterForDrag() end
function Frame:SetMotionScriptsWhileDisabled() end
function Frame:LockHighlight() end
function Frame:UnlockHighlight() end
-- Scroll frames
function Frame:SetScrollChild(c)
  self._child = c
  c._scrollOf = self
  c._points = { { "TOPLEFT", self, "TOPLEFT", 0, self._vs or 0 } }
end
function Frame:GetScrollChild() return self._child end
function Frame:SetVerticalScroll(v)
  self._vs = v
  if self._child then self._child._points = { { "TOPLEFT", self, "TOPLEFT", 0, v or 0 } } end
  fire(self, "OnVerticalScroll", v)
end
function Frame:GetVerticalScroll() return self._vs or 0 end
function Frame:SetHorizontalScroll(v) self._hs = v end
function Frame:GetHorizontalScroll() return self._hs or 0 end
function Frame:GetVerticalScrollRange() return 0 end
function Frame:UpdateScrollChildRect() end
function Frame:EnableMouseWheel(on) self._rueda = on and true or false end
function Frame:EnableMouseMotion(on) self:SetMouseMotionEnabled(on) end
function Frame:IsMouseWheelEnabled() return rawget(self, "_rueda") and true or false end
-- 1.4.0 (83): el dibujo recorta lo que se sale de un marco que recorta a sus
-- hijos (como el juego), no solo de un ScrollFrame (dump.lua).
function Frame:SetClipsChildren(on) self._clips = on and true or nil end
function Frame:DoesClipChildren() return self._clips and true or false end
-- Edit boxes
function Frame:SetAutoFocus() end
function Frame:SetFocus() self._focus = true; fire(self, "OnEditFocusGained") end
function Frame:ClearFocus() self._focus = false; fire(self, "OnEditFocusLost") end
function Frame:HasFocus() return self._focus end
function Frame:SetTextInsets() end
function Frame:HighlightText() end
function Frame:SetCursorPosition() end
function Frame:SetMultiLine() end
function Frame:SetMaxLetters() end
function Frame:SetMaxBytes() end
function Frame:GetNumLetters() return #(self._text or '') end
function Frame:SetCountInvisibleLetters() end
function Frame:SetNumeric() end
function Frame:SetAltArrowKeyMode() end
-- Movement
function Frame:SetMovable() end
function Frame:SetResizable() end
function Frame:StartMoving() end
function Frame:StopMovingOrSizing() end
function Frame:SetClampedToScreen(v) self._clamp = v and true or false end
function Frame:IsClampedToScreen() return self._clamp or false end
function Frame:SetClampRectInsets() end
function Frame:SetToplevel() end
function Frame:Raise() end
function Frame:Lower() end
function Frame:SetUserPlaced() end
function Frame:SetDontSavePosition() end
function Frame:SetIgnoreParentAlpha() end
function Frame:SetIgnoreParentScale(on) self._sinEscalaPadre = on and true or nil end
function Frame:IsIgnoringParentScale() return rawget(self, "_sinEscalaPadre") and true or false end
function Frame:SetFixedFrameStrata() end
function Frame:SetFixedFrameLevel() end
function Frame:SetPropagateKeyboardInput() end
-- 1.7.1: el teclado cuenta (un marco con el teclado y sin dejar pasar las teclas se las queda todas: TECLAS_ATRAPADAS)
function Frame:EnableKeyboard(si) rawset(self, "_teclado", si and true or false) end
function Frame:IsKeyboardEnabled() return rawget(self, "_teclado") == true end
function Frame:SetHitRectInsets() end
function Frame:SetAttribute(k, v) self._attr = self._attr or {}; self._attr[k] = v end
function Frame:GetAttribute(k) return self._attr and self._attr[k] end
function Frame:SetMinMaxValues(a, b) self._min, self._max2 = a, b end
function Frame:GetMinMaxValues() return self._min or 0, self._max2 or 1 end
function Frame:SetValue(v) self._value = v; fire(self, "OnValueChanged", v, false) end
function Frame:GetValue() return self._value or 0 end
function Frame:SetValueStep() end
function Frame:SetObeyStepOnDrag() end
function Frame:SetOrientation() end
function Frame:SetThumbTexture() end
function Frame:SetStatusBarTexture() end
function Frame:SetStatusBarColor() end
function Frame:GetStatusBarTexture() return self:CreateTexture() end
function Frame:SetModel() end
function Frame:SetUnit() end
function Frame:SetCamera() end
function Frame:SetBackdrop() end
function Frame:SetBackdropColor() end
function Frame:SetBackdropBorderColor() end

function CreateFrame(kind, name, parent, template)
  if type(parent) == "string" then parent = named[parent] end
  local f = newObj(kind or "Frame", parent or UIP)
  if name then f._name = name; named[name] = f; _G[name] = f end
  -- 1.4.1: de qué archivo salió (el barrido del ratón separa lo de Alfa).
  local i = debug.getinfo(2, "S")
  f._origen = i and i.short_src or "?"
  return f
end

local antesDePelea = 0
function FIRE_EVENT(ev, ...)
  local list = {}
  local unidad = ...
  for f in pairs(eventFrames) do
    if f._events[ev] and not (f._unidades and f._unidades[ev] and not f._unidades[ev][unidad]) then list[#list + 1] = f end
  end
  -- 1.5.0: PLAYER_REGEN_DISABLED llega justo antes del candado de la pelea (como
  -- el juego: ahí todavía se pueden tocar los marcos protegidos).
  local antesPelea = ev == "PLAYER_REGEN_DISABLED"
  if antesPelea then antesDePelea = antesDePelea + 1 end
  for _, f in ipairs(list) do fire(f, "OnEvent", ev, ...) end
  if antesPelea then antesDePelea = antesDePelea - 1 end
end

function ALL_FRAMES() return allFrames end

-- 1.5.0 (bug del juego real, «Alfa_Bolsas se ha bloqueado de una acción...»):
-- en todo el banco, lo protegido en pelea como en el juego. Es ADDON_ACTION_BLOCKED
-- (un ERROR del banco) cuando Alfa, en plena pelea (InCombatLockdown de ese momento,
-- que cada escena puede cambiar), llama una función protegida (las que la
-- documentación del juego marca IsProtectedFunction, Simple*APIDocumentation.lua de
-- referencia/) sobre un marco protegido:
--   * de forma explícita: una plantilla Secure* (en el juego, solo SecureFrameTemplate lleva
--     protected="true", y lo que hereda de ella). 1.7.1: las casillas de las bolsas
--     (ContainerFrameItemButtonTemplate) NO lo son (Mainline/ContainerFrame.xml); darlas por
--     protegidas dejaba las bolsas de Alfa sin abrir en pelea. Con BANCO_BOLSAS_PROTEGIDAS=1, como si lo fueran;
--   * de forma implícita: todo marco que tiene adentro uno protegido (su padre, el
--     padre de su padre...: la ventana de las bolsas, su «porta»), como IsProtected
--     del juego. UIParent y WorldFrame no cuentan (los protege serie150_comun.lua).
-- PLAYER_REGEN_DISABLED llega justo antes del candado (ahí todavía se puede).
PLANTILLAS_PROTEGIDAS = os.getenv("BANCO_BOLSAS_PROTEGIDAS") == "1" and { ContainerFrameItemButtonTemplate = true,
  BankItemButtonGenericTemplate = true, ReagentBankItemButtonGenericTemplate = true } or {}
BLOQUEOS_BANCO = {}
FUNCIONES_PROTEGIDAS = {}
for _, k in ipairs({
  -- Region / ScriptRegion / ScriptRegionResizing
  "SetPoint", "ClearAllPoints", "ClearPoint", "SetAllPoints", "SetSize", "SetWidth", "SetHeight",
  "AdjustPointsOffset", "SetPointsOffset", "ClearPointsOffset", "SetParent", "SetScale", "SetIgnoreParentScale",
  "EnableMouse", "EnableMouseMotion", "EnableMouseWheel", "SetMouseClickEnabled", "SetMouseMotionEnabled",
  "SetPassThroughButtons", "SetPropagateMouseClicks", "SetPropagateMouseMotion", "SetCollapsesLayout",
  -- Frame
  "Show", "Hide", "SetShown", "SetID", "SetAttribute", "ClearAttribute", "ClearAttributes",
  "SetFrameLevel", "SetFixedFrameLevel", "SetFrameStrata", "SetFixedFrameStrata", "Raise", "Lower", "SetToplevel",
  "EnableKeyboard", "SetHitRectInsets", "SetClampedToScreen", "SetClampRectInsets", "SetUsingParentLevel",
  "StartMoving", "StartSizing", "StopMovingOrSizing", "SetHyperlinksEnabled", "ResizeToBoundsRect",
  -- Button
  "Enable", "Disable", "SetEnabled", "RegisterForClicks", "RegisterForMouse",
  -- ScrollFrame
  "SetVerticalScroll", "SetHorizontalScroll", "SetScrollChild",
}) do FUNCIONES_PROTEGIDAS[k] = true end

local function plantillaProtegida(template)
  if type(template) ~= "string" then return false end
  for t in template:gmatch("[^,%s]+") do
    if t:find("Secure", 1, true) or PLANTILLAS_PROTEGIDAS[t] then return true end
  end
  return false
end
local function enPeleaBanco()
  local f = rawget(_G, "InCombatLockdown")
  if type(f) ~= "function" then return false end
  local ok, si = pcall(f)
  return ok and si and true or false
end
local function llamaAlfa()
  for nivel = 3, 8 do
    local i = debug.getinfo(nivel, "S")
    if not i then return false end
    local s = i.source or ""
    if s:find("^@Alfa") then return true end
    if s:find("^@tools") or s:find("banco") then return false end
  end
  return false
end
-- Lo protegido se hereda hacia arriba: el padre (y los de arriba) de un marco protegido.
local function heredar(f)
  local p = rawget(f, "_parent")
  for _ = 1, 40 do
    if type(p) ~= "table" or p == UIP or p == rawget(_G, "UIParent") or p == rawget(_G, "WorldFrame") then return end
    if rawget(p, "_protegido") then return end
    rawset(p, "_protegido", true)
    rawset(p, "_protegidoPorHijo", true)
    p = rawget(p, "_parent")
  end
end
BANCO_HEREDAR_PROTEGIDO = heredar
local crearFrame0 = CreateFrame
function CreateFrame(kind, name, parent, template, ...)
  local f = crearFrame0(kind, name, parent, template, ...)
  local i = debug.getinfo(2, "S")
  f._origen = i and i.short_src or "?"
  if plantillaProtegida(template) then
    rawset(f, "_protegido", true)
    heredar(f)
  end
  return f
end
function Frame:IsProtected()
  if rawget(self, "_protegido") then return true, not rawget(self, "_protegidoPorHijo") end
  return false, false
end
-- (SetID/GetID: todo marco del juego los tiene; los botones de bolsa leen la bolsa del
-- GetID de su padre)
if not rawget(Frame, "SetID") then function Frame:SetID(n) rawset(self, "_id", n) end end
if not rawget(Frame, "GetID") then function Frame:GetID() return rawget(self, "_id") or 0 end end
for k in pairs(FUNCIONES_PROTEGIDAS) do
  local v = Frame[k]
  if type(v) ~= "function" then v = function() end end
  Frame[k] = function(self, ...)
    if rawget(self, "_protegido") and antesDePelea == 0 and enPeleaBanco() and llamaAlfa() then
      local que = k .. " en un marco protegido en pelea (" .. tostring(rawget(self, "_name") or rawget(self, "_origen"))
        .. (rawget(self, "_protegidoPorHijo") and ", protegido por lo que tiene adentro" or "") .. ")"
      BLOQUEOS_BANCO[#BLOQUEOS_BANCO + 1] = que
      note("ADDON_ACTION_BLOCKED", que .. debug.traceback("", 2))
      return
    end
    local r1, r2, r3 = v(self, ...)
    -- Un marco protegido que cambia de padre protege a su padre nuevo.
    if k == "SetParent" and rawget(self, "_protegido") then heredar(self) end
    return r1, r2, r3
  end
end
-- 1.7.0 (lo guardo el juego de Toxic: «AlfaKitDialogo:SetPropagateKeyboardInput()»): a estas cuatro el juego las bloquea
-- en pelea en CUALQUIER marco, no solo en los protegidos (HasRestrictions en SimpleFrameAPIDocumentation.lua y
-- SimpleScriptRegionAPIDocumentation.lua). Lo puesto se lee en _teclasAlJuego, _clicsAlJuego, _ratonAlJuego, _botonesAlJuego.
RESTRINGIDAS_EN_PELEA = { SetPropagateKeyboardInput = "_teclasAlJuego", SetPropagateMouseClicks = "_clicsAlJuego",
  SetPropagateMouseMotion = "_ratonAlJuego", SetPassThroughButtons = "_botonesAlJuego" }
for k, campo in pairs(RESTRINGIDAS_EN_PELEA) do
  Frame[k] = function(self, si, ...)
    if antesDePelea == 0 and enPeleaBanco() and llamaAlfa() then
      local que = k .. " en pelea (" .. tostring(rawget(self, "_name") or rawget(self, "_origen")) .. ")"
      BLOQUEOS_BANCO[#BLOQUEOS_BANCO + 1] = que
      note("ADDON_ACTION_BLOCKED", que .. debug.traceback("", 2))
      return
    end
    if k == "SetPassThroughButtons" then rawset(self, campo, si ~= nil and { si, ... } or false)
    else rawset(self, campo, si and true or false) end
  end
end
function Frame:GetPropagateKeyboardInput() return rawget(self, "_teclasAlJuego") == true end
-- 1.7.1: los marcos de Alfa a la vista que se quedan con todas las teclas (ni caminar, ni pelear, ni Esc).
function TECLAS_ATRAPADAS()
  local out = {}
  for _, f in ipairs(allFrames) do
    if rawget(f, "_teclado") and f._kind ~= "EditBox" and not f:GetPropagateKeyboardInput() and f:IsVisible()
      and tostring(rawget(f, "_origen") or ""):find("Alfa", 1, true) then
      out[#out + 1] = tostring(rawget(f, "_name") or rawget(f, "_origen"))
    end
  end
  return out
end
