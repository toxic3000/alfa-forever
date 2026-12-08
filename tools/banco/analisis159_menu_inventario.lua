-- banco: BANCO_FIEL=1
-- Análisis (no es prueba), retrospectiva «menos es más»: qué ve el jugador en la ventana de Alfa.
-- Recorre las secciones y páginas (Completo), cuenta botones y ajustes, y guarda una captura de cada una.
PRUEBA_AREA("analisis 159 menu inventario")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
SNAPSHOTS = {}
BANCO_LETRA = 0.64
math.randomseed(139)
local N = AlfaNucleo
if N.Entrando then N.Entrando = function() return false end end
if FIEL_POSICION_MAPA then FIEL_POSICION_MAPA(1437, 0.10, 0.58) end -- Menethil
GetMoney = function() return 242332 end

local function SNAP(nombre, raiz)
  local entries, l, b, w, h = DUMP(raiz)
  SNAPSHOTS[nombre] = { entries = entries, l = l, b = b, w = w, h = h }
end
local function limpio(t) return (tostring(t):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:]*:", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("\n", " / ")) end

local MODO = os.getenv("BANCO_MODO") or "completo" -- el de Toxic
N.PonerAjuste("bienvenida.modo", MODO)
print("INV MODO " .. tostring(N.Modo()))
N.Emitir("SHOW_OPTIONS", "inicio")
RUN_TIMERS(3)
local O = N.Ventana
local win = O.frame

-- Textos y botones a la vista de un marco (aunque estén más abajo, en la parte que se desliza)
local function textoDe(f, hondo)
  hondo = hondo or 0
  local out = {}
  for _, c in ipairs(f._children or {}) do
    if c._kind == "FontString" then
      if c._shown and c.GetText and c:GetText() and c:GetText() ~= "" then out[#out + 1] = limpio(c:GetText()) end
    elseif c._kind ~= "Texture" and hondo < 2 and c:IsShown() then
      local t = textoDe(c, hondo + 1)
      if t ~= "" then out[#out + 1] = t end
    end
  end
  return table.concat(out, " · ")
end
local function recorrer(raiz)
  local botones, ajustes, textos = {}, {}, 0
  local function bajar(f, hondo)
    if hondo > 24 then return end
    for _, c in ipairs(f._children or {}) do
      if c._kind == "FontString" then
        if c._shown and c.GetText and c:GetText() and c:GetText() ~= "" then textos = textos + 1 end
      elseif c._kind ~= "Texture" and c:IsShown() then
        local d = rawget(c, "alfaDatos")
        if type(d) == "table" and type(d.titulo) == "string" and d.titulo ~= "" and type(rawget(c, "Control")) == "table" then
          ajustes[#ajustes + 1] = d.titulo
        elseif rawget(c, "alfaClave") or rawget(c, "_esAjuste") then
          ajustes[#ajustes + 1] = tostring(rawget(c, "alfaClave"))
        end
        if c._kind == "Button" or c._kind == "CheckButton" then
          local t = textoDe(c)
          botones[#botones + 1] = t ~= "" and t or ("(sin texto: " .. tostring(rawget(c, "alfaAyuda") or rawget(c, "alfaIcono") or "ícono") .. ")")
        end
        bajar(c, hondo + 1)
      end
    end
  end
  bajar(raiz, 0)
  return botones, ajustes, textos
end

local secs = {}
for _, s in ipairs(O.SECCIONES) do secs[#secs + 1] = s end
secs[#secs + 1] = O.AJUSTES
local total = 0
for _, s in ipairs(secs) do
  local pages = O.PagesOf(s.key)
  print(("INV SECCION %s «%s» paginas=%d"):format(s.key, tostring(s.label), #pages))
  for _, p in ipairs(pages) do
    total = total + 1
    O.Select(p.key)
    RUN_TIMERS(3)
    local nAjMotor, tabs = 0, {}
    for _, t in ipairs(p.tabs or {}) do
      local k, secc = 0, {}
      for _, sec in ipairs(t.sections or {}) do
        local n = 0
        for _, c in ipairs(sec.controls or {}) do if c.key or c.kind == "toggle" or c.kind == "slider" or c.kind == "dropdown" then n = n + 1 end end
        k = k + n
        secc[#secc + 1] = limpio(sec.name or "?") .. "=" .. n
      end
      nAjMotor = nAjMotor + k
      tabs[#tabs + 1] = ("%s[%d: %s]"):format(t.name == "" and "(propia)" or limpio(t.name), k, table.concat(secc, ", "))
    end
    local vista = p.views and p.views[""] or O.view
    local b, a, tx = {}, {}, 0
    if vista then b, a, tx = recorrer(vista) end
    print(("INV PAGINA %s/%s «%s» sub=«%s» botones=%d ajustesVista=%d textos=%d ajustesRegistrados=%d alto=%s"):format(s.key, p.key, limpio(O.PageLabel(p)), limpio(p.subtitle or ""), #b, #a, tx, nAjMotor, vista and tostring(math.floor(vista:GetHeight() or 0)) or "?"))
    print("INV   pestañas: " .. table.concat(tabs, " | "))
    for i, t in ipairs(b) do if i <= 60 then print("INV     B " .. t:sub(1, 150)) end end
    for i, t in ipairs(a) do if i <= 60 then print("INV     A " .. t:sub(1, 110)) end end
    SNAP("159-menu-" .. MODO .. "-" .. s.key .. "-" .. p.key, win)
  end
end
print("INV TOTAL paginas=" .. total)
-- ¿A cuántas pantallas hacia abajo quedan estos botones? (la parte que se ve mide unas 490 unidades)
for _, x in ipairs({ { "comercio", "Cocina" }, { "comercio", "Llévame al comerciante" }, { "inicio", "Hacer oro" }, { "inicio", "Mi entrenador" }, { "inicio", "Recoger misiones" }, { "rutas", "Nuevo plan" }, { "rutas", "Hacer oro" } }) do
  O.Select(x[1])
  RUN_TIMERS(2)
  local v = O.view or win
  for _, s2 in ipairs(secs) do for _, p in ipairs(O.PagesOf(s2.key)) do if p.key == x[1] and p.views and p.views[""] then v = p.views[""] end end end
  local _, vb, _, vh = v:GetRect()
  local hecho
  local function bajar(f, h)
    if h > 24 or hecho then return end
    for _, c in ipairs(f._children or {}) do
      if c._kind ~= "Texture" and c._kind ~= "FontString" and c:IsShown() then
        if c._kind == "Button" and textoDe(c):sub(1, #x[2]) == x[2] then
          local _, b, _, hh = c:GetRect()
          if b then hecho = true print(("INV LEJOS %s «%s»: a %d unidades del inicio de la página = pantalla %.1f"):format(x[1], x[2], vb + vh - (b + hh), (vb + vh - (b + hh)) / 490 + 1)) return end
        end
        bajar(c, h + 1)
      end
    end
  end
  bajar(v, 0)
end
-- El menú del clic derecho del lobo
for _, it in ipairs(O.MenuItems(win)) do print("INV MENU " .. tostring(it.separator and "----" or limpio(it.text))) end
local Cm = N.Comandos
local nCmd = 0
if type(Cm) == "table" then
  for k, v in pairs(Cm) do if type(v) ~= "function" then print("INV CMDS " .. tostring(k) .. " " .. type(v)) end end
end
PRUEBA_FIN()
