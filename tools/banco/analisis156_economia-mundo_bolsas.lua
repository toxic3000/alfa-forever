-- Análisis 1.5.6 (economía y mundo): cuánto cuesta abrir las bolsas de Alfa.
-- Solo mide; no revisa nada. ANALISIS_N = objetos en las bolsas (0, 60, 120).
--   ALFA_DIST=dist156-economia-mundo ANALISIS_N=120 python -I tools/escena.py analisis156_economia-mundo_bolsas.lua
-- Bolsas: mochila de 16 y cuatro de 26 (120 casillas).
local clock = os.clock
local N_OBJ = tonumber(os.getenv("ANALISIS_N") or "60") or 60

local OBJ = {}
local function datos(id)
  local o = OBJ[id]
  if o then return o end
  local k = id % 10
  local cal = ({ 0, 1, 1, 1, 2, 2, 3, 1, 4, 1 })[k + 1]
  local equipo = (k == 4 or k == 6 or k == 8) and "INVTYPE_CHEST" or ""
  local clase = equipo ~= "" and 4 or ({ 7, 0, 15, 12, 7, 7, 0, 7, 2, 0 })[k + 1]
  o = { "Objeto " .. id, cal, equipo ~= "" and 1 or 20, 5 + id % 300, clase, 1, equipo }
  OBJ[id] = o
  return o
end
local function enlace(id)
  local o = datos(id)
  local color = ({ [0] = "ff9d9d9d", [1] = "ffffffff", [2] = "ff1eff00", [3] = "ff0070dd", [4] = "ffa335ee" })[o[2]] or "ffffffff"
  return "|c" .. color .. "|Hitem:" .. id .. "::::::::|h[" .. o[1] .. "]|h|r"
end
local function idDe(x) return tonumber(x) or tonumber(tostring(x):match("item:(%d+)")) end
C_Item.GetItemInfo = function(x)
  local id = idDe(x)
  if not id then return nil end
  local o = datos(id)
  return o[1], enlace(id), o[2], 20, 1, "Tipo", "Subtipo", o[3], o[7], 134400 + id % 50, o[4], o[5], o[6]
end
GetItemInfo = C_Item.GetItemInfo
C_Item.GetItemInfoInstant = function(x)
  local id = idDe(x)
  if not id then return nil end
  local o = datos(id)
  return id, "Tipo", "Subtipo", o[7], 134400 + id % 50, o[5], o[6]
end

local TAM = { [0] = 16, [1] = 26, [2] = 26, [3] = 26, [4] = 26 }
local BOL = {}
local function llenar(n)
  for b = 0, 4 do BOL[b] = {} end
  local i = 0
  for b = 0, 4 do
    for s = 1, TAM[b] do
      if i < n then
        i = i + 1
        local id = 10000 + i
        local o = datos(id)
        BOL[b][s] = { itemID = id, stackCount = o[3] > 1 and (1 + i % 15) or 1, quality = o[2], hyperlink = enlace(id), isLocked = false, iconFileID = 134400 + i % 50 }
      end
    end
  end
end
llenar(N_OBJ)
C_Container.GetContainerNumSlots = function(b) return TAM[b] or 0 end
C_Container.GetContainerItemInfo = function(b, s) local t = BOL[b] return t and t[s] or nil end
C_Container.GetContainerItemLink = function(b, s) local t = BOL[b] local i = t and t[s] return i and i.hyperlink or nil end
C_Container.GetContainerItemID = function(b, s) local t = BOL[b] local i = t and t[s] return i and i.itemID or nil end
C_Container.GetContainerNumFreeSlots = function(b)
  local t = BOL[b]
  if not t then return 0, 0 end
  local l = 0
  for s = 1, TAM[b] or 0 do if not t[s] then l = l + 1 end end
  return l, 0
end
GetContainerNumSlots = C_Container.GetContainerNumSlots

AlfaNucleoCharDB = AlfaNucleoCharDB or {}
Alfa.Hidden = Alfa.Hidden or function() return false end
if AlfaBienvenida and AlfaBienvenida.Pendiente then AlfaBienvenida.Pendiente = function() return false end end
FIRE_EVENT("PLAYER_LOGIN")
do
  local Bv = rawget(_G, "AlfaBienvenida")
  AlfaNucleo.Datos("bienvenida").respondio = Bv and Bv.VERSION or 99
  AlfaNucleo.Datos("bienvenida").versionVista = Bv and Bv.VersionAlfa and Bv.VersionAlfa() or "9.9.9"
  AlfaNucleo.Datos("bienvenida").recorrido = true
end
FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
RUN_TIMERS(8)
if Alfa.UI and Alfa.UI.Options and Alfa.UI.Options.frame then Alfa.UI.Options.frame:Hide() end

local B = NS_OF("Alfa_Bolsas")
local V = B.Ventana

-- Cuadros hasta que la ventana termina de pintar (su OnUpdate de lotes se va).
local function cuadros(w)
  local n = 0
  for _ = 1, 200 do
    local fn = w and w:GetScript("OnUpdate")
    if not fn then break end
    fn(w, 0.016)
    n = n + 1
  end
  return n
end

local function medir(nombre, fn)
  collectgarbage("collect")
  collectgarbage("stop")
  local m0, t0 = collectgarbage("count"), clock()
  local w = fn()
  local t1 = clock()
  local nc = cuadros(w or V.Ventana("bolsas"))
  local t2 = clock()
  local kb = collectgarbage("count") - m0
  collectgarbage("restart")
  print(("%-40s llamada %6.1f ms + %2d cuadros %6.1f ms = %6.1f ms, %6.0f KB"):format(nombre, (t1 - t0) * 1000, nc, (t2 - t1) * 1000, (t2 - t0) * 1000, kb))
end

print(("== %d objetos en 120 casillas"):format(N_OBJ))
medir("abrir bolsas (1.a vez)", function() V.MostrarBolsas(true) return V.Ventana("bolsas") end)
local w = V.Ventana("bolsas")
print("  ventana", w and w:IsShown() and "a la vista" or "OCULTA", ("ancho %.0f alto %.0f"):format(w:GetWidth() or 0, w:GetHeight() or 0))
V.MostrarBolsas(false) RUN_TIMERS(1) cuadros(w)
medir("abrir bolsas (2.a vez)", function() V.MostrarBolsas(true) return w end)

-- Lo que hay a la vista en la ventana: botones con texto o ayuda.
local visibles = {}
local function recorrer(f, prof)
  if prof > 8 or not f.GetChildren then return end
  for _, c in ipairs({ f:GetChildren() }) do
    if c:IsVisible() and c.GetObjectType and (c:GetObjectType() == "Button") and not c._casilla then
      local t = c.Etiqueta and c.Etiqueta.GetText and c.Etiqueta:GetText() or (c.GetText and c:GetText())
      if t and t ~= "" then visibles[#visibles + 1] = t end
    end
    recorrer(c, prof + 1)
  end
end
recorrer(w, 0)
print("  botones con texto a la vista: " .. #visibles .. " (" .. table.concat(visibles, " | "):sub(1, 300) .. ")")

-- Ráfagas con la ventana abierta y cerrada.
local function top(n)
  if not PERFIL_KB then return end
  local l = {}
  for k, v in pairs(PERFIL_KB) do l[#l + 1] = { k, v, (PERFIL_T or {})[k] or 0, (PERFIL_N or {})[k] or 0 } end
  table.sort(l, function(a, b) return a[2] > b[2] end)
  for i = 1, math.min(n, #l) do print(("     KB %8.0f  %7.1f ms  x%-4d %s"):format(l[i][2], l[i][3] * 1000, l[i][4], l[i][1])) end
end
local function limpiarPerfil()
  for _, t in ipairs({ PERFIL_KB or {}, PERFIL_T or {}, PERFIL_N or {} }) do for k in pairs(t) do t[k] = nil end end
end
local function rafaga(nombre)
  limpiarPerfil()
  collectgarbage("collect")
  collectgarbage("stop")
  local m0, t0 = collectgarbage("count"), clock()
  for i = 1, 100 do
    FIRE_EVENT("BAG_UPDATE", i % 5)
    FIRE_EVENT("BAG_UPDATE_DELAYED")
    if w:IsShown() then local fn = w:GetScript("OnUpdate") if fn then fn(w, 0.016) end end
  end
  RUN_TIMERS(2)
  local nc = w:IsShown() and cuadros(w) or 0
  local ms, kb = (clock() - t0) * 1000, collectgarbage("count") - m0
  collectgarbage("restart")
  print(("%-40s %6.1f ms (+%d cuadros), %6.0f KB"):format(nombre, ms, nc, kb))
  top(10)
end
rafaga("100 BAG_UPDATE abierta")

-- Un objeto que cambia de montón (el caso de siempre: botín).
local function unCambio(nombre)
  collectgarbage("collect")
  collectgarbage("stop")
  local m0, t0 = collectgarbage("count"), clock()
  local fn0
  for k = 1, 20 do
    if BOL[0][1] then BOL[0][1].stackCount = (BOL[0][1].stackCount or 1) % 19 + 1 end
    FIRE_EVENT("BAG_UPDATE", 0)
    cuadros(w)
  end
  local kb = collectgarbage("count") - m0
  collectgarbage("restart")
  print(("%-40s %6.2f ms y %5.0f KB por cambio"):format(nombre, (clock() - t0) * 1000 / 20, kb / 20))
end
unCambio("1 montón cambia (ratón fuera)")
local mo = w.IsMouseOver
w.IsMouseOver = function() return true end
unCambio("1 montón cambia (ratón encima)")
w.IsMouseOver = mo
local t0, nc

-- Buscar
collectgarbage("collect")
t0 = clock()
V.Buscar(w, "Objeto 10")
nc = cuadros(w)
print(("%-40s %6.1f ms, %d cuadros"):format("buscar «Objeto 10»", (clock() - t0) * 1000, nc))
V.Buscar(w, "") cuadros(w)

-- Vistas
for _, vista in ipairs({ "una", "bolsa", "uso", "categorias" }) do
  collectgarbage("collect")
  t0 = clock()
  B.Set("vista", vista)
  RUN_TIMERS(1)
  nc = cuadros(w)
  print(("%-40s %6.1f ms, %d cuadros, alto %.0f"):format("vista " .. vista, (clock() - t0) * 1000, nc, w:GetHeight() or 0))
end

V.MostrarBolsas(false) RUN_TIMERS(1)
rafaga("100 BAG_UPDATE cerrada")
print("errores: " .. #ERRORS)
for i = 1, math.min(5, #ERRORS) do print("  " .. tostring(ERRORS[i]):sub(1, 300)) end
do
  V.MostrarBolsas(true) RUN_TIMERS(1) cuadros(w)
  local fs = w.Libre
  if fs then
    print(("pie: «%s» ancho %.0f, texto %.0f, truncado=%s"):format(tostring(fs:GetText()), fs:GetWidth() or 0, fs:GetStringWidth() or 0, tostring(fs.IsTruncated and fs:IsTruncated())))
    local l, r = fs:GetLeft(), fs:GetRight()
    print(("pie: de %.0f a %.0f; ventana de %.0f a %.0f"):format(l or 0, r or 0, w:GetLeft() or 0, w:GetRight() or 0))
  end
end
