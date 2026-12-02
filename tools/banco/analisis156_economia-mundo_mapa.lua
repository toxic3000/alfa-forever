-- Análisis 1.5.6 (economia-mundo, mapa): cuánto cuesta abrir el mapa de Alfa, reabrirlo,
-- cambiar de zona y qué texturas pide. Solo mide (no falla). Correr con:
--   BANCO_PERFIL=1 BANCO_FIEL=1 ALFA_DIST=dist156-economia-mundo python -I tools/escena.py analisis156_economia-mundo_mapa.lua
PRUEBA_AREA("analisis 1.5.6 mapa")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")
local V = Mu.Ventana
local clock = PERFIL_RELOJ or os.clock
N.Datos("mundo").atajosVistos = true

local function contarTex()
  local n, archivos, porTipo = 0, {}, { mundo = 0, juego = 0, id = 0, otro = 0 }
  local objs = 0
  for _, f in ipairs(ALL_FRAMES()) do
    objs = objs + 1
    local t = rawget(f, "_tex")
    if t ~= nil and not archivos[t] then
      archivos[t] = true
      n = n + 1
      local s = tostring(t)
      if type(t) == "number" then porTipo.id = porTipo.id + 1
      elseif s:find("Alfa_Mundo", 1, true) then porTipo.mundo = porTipo.mundo + 1
      elseif s:find("^Interface") then porTipo.juego = porTipo.juego + 1
      else porTipo.otro = porTipo.otro + 1 end
    end
  end
  return n, porTipo, objs
end

local function pidio()
  local l = {}
  for _, p in ipairs(rawget(_G, "PERFIL_PIDIO") or {}) do l[#l + 1] = tostring(p[1]) .. string.format(" %.1f ms", (p[2] or 0) * 1000) end
  PERFIL_PIDIO = {}
  return table.concat(l, ", ")
end

local function limpiarPerfil()
  for k in pairs(PERFIL_KB or {}) do PERFIL_KB[k] = nil end
  for k in pairs(PERFIL_T or {}) do PERFIL_T[k] = nil end
  for k in pairs(PERFIL_N or {}) do PERFIL_N[k] = nil end
end

local function top(titulo, n)
  local l = {}
  for k, v in pairs(PERFIL_T or {}) do l[#l + 1] = { k, v, (PERFIL_KB or {})[k] or 0, (PERFIL_N or {})[k] or 0 } end
  table.sort(l, function(a, b) return a[2] > b[2] end)
  for i = 1, math.min(n or 8, #l) do
    print(string.format("   %s %7.2f ms %6.0f KB x%-4d %s", titulo, l[i][2] * 1000, l[i][3], l[i][4], l[i][1]))
  end
end

-- Medir: la llamada y luego `cuadros` cuadros de 0,05 s (lo que tarda en aquietarse).
local function medir(nombre, fn, cuadros)
  limpiarPerfil()
  PERFIL_PIDIO = {}
  local tex0, _, obj0 = contarTex()
  collectgarbage("collect")
  collectgarbage("stop")
  local m0, t0 = collectgarbage("count"), clock()
  fn()
  local tLlamada = (clock() - t0) * 1000
  local peor, prev = 0, clock()
  for _ = 1, cuadros or 120 do
    RATON_ADELANTAR(0.05, 0.05, true)
    local c = clock()
    if (c - prev) * 1000 > peor then peor = (c - prev) * 1000 end
    prev = c
  end
  local ms, kb = (clock() - t0) * 1000, collectgarbage("count") - m0
  collectgarbage("restart")
  local tex1, tipos, obj1 = contarTex()
  print(string.format("%s: llamada %.1f ms; con %d cuadros %.1f ms, peor cuadro %.1f ms, %.0f KB; objetos nuevos %d; texturas nuevas %d (Alfa_Mundo %d, juego %d, id %d)",
    nombre, tLlamada, cuadros or 120, ms, peor, kb, obj1 - obj0, tex1 - tex0, tipos.mundo, tipos.juego, tipos.id))
  local p = pidio()
  if p ~= "" then print("   cargó: " .. p) end
  top(nombre:sub(1, 12), 8)
  -- De qué archivo salieron los objetos nuevos (las texturas, por su marco padre).
  local todos, por = ALL_FRAMES(), {}
  for i = obj0 + 1, #todos do
    local o = todos[i]
    local org = rawget(o, "_origen")
    local pa = rawget(o, "_parent")
    while not org and pa do org = rawget(pa, "_origen") pa = rawget(pa, "_parent") end
    local k = tostring(org or "?") .. " " .. tostring(rawget(o, "_kind"))
    por[k] = (por[k] or 0) + 1
  end
  local l = {}
  for k, v in pairs(por) do l[#l + 1] = { k, v } end
  table.sort(l, function(a, b) return a[2] > b[2] end)
  for i = 1, math.min(6, #l) do print(string.format("   objetos %5d  %s", l[i][2], l[i][1])) end
end

PASO("abrir el mapa la primera vez", function()
  medir("ABRIR 1a", function() V.Abrir() end, 180)
end)
PASO("cerrar", function()
  medir("CERRAR", function() V.Cerrar() end, 10)
end)
PASO("abrir otra vez", function()
  medir("ABRIR 2a", function() V.Abrir() end, 120)
end)
PASO("pines por capa (mapa abierto)", function()
  local Pn = N.Pines
  local l = {}
  for _, nombre in ipairs(Pn.Capas()) do
    local p = Pn.Lista(nombre)
    local n = 0
    if type(p) == "table" then for _ in pairs(p) do n = n + 1 end end
    if n > 0 then l[#l + 1] = { nombre, n, Pn.EsVisible(nombre) } end
  end
  table.sort(l, function(a, b) return a[2] > b[2] end)
  for _, x in ipairs(l) do print(string.format("   capa %-28s %5d pines %s", x[1], x[2], x[3] and "" or "(oculta)")) end
  print("   pines del mapa de Alfa en uso: " .. tostring(Mu.Marcas.CuantosPines()))
  -- Los dibujados, por capa (el pin de cada marco, buscado en las listas publicadas).
  local deCapa = {}
  for _, nombre in ipairs(Pn.Capas()) do
    for _, p in pairs(Pn.Lista(nombre) or {}) do if type(p) == "table" then deCapa[p] = nombre end end
  end
  local cuenta, sin = {}, 0
  for _, f in ipairs(ALL_FRAMES()) do
    local p = rawget(f, "amPin")
    if p and f:IsVisible() then
      local c = deCapa[p]
      if c then cuenta[c] = (cuenta[c] or 0) + 1 else sin = sin + 1 end
    end
  end
  local l2 = {}
  for k, v in pairs(cuenta) do l2[#l2 + 1] = { k, v } end
  table.sort(l2, function(a, b) return a[2] > b[2] end)
  for _, x in ipairs(l2) do print(string.format("   DIBUJADOS %-26s %d", x[1], x[2])) end
  print("   DIBUJADOS sin capa conocida: " .. sin .. "; zoom " .. tostring(select(3, V.Vista())))
end)
PASO("ir a Elwynn", function()
  medir("IR Elwynn", function() V.IrAZona(1429) end, 180)
end)
PASO("ir a Durotar (otro continente)", function()
  medir("IR Durotar", function() V.IrAZona(1411) end, 180)
end)
PASO("mapa abierto quieto 10 s", function()
  medir("QUIETO 10s", function() end, 600)
end)
PASO("quieto: quién hace la basura", function()
  local cuenta = {}
  local function envolver(t, nombre, etiqueta)
    local f = t and t[nombre]
    if type(f) ~= "function" then return end
    t[nombre] = function(...)
      local m0, c0 = collectgarbage("count"), clock()
      local a, b, c = f(...)
      local e = cuenta[etiqueta] or { 0, 0, 0 }
      e[1], e[2], e[3] = e[1] + collectgarbage("count") - m0, e[2] + clock() - c0, e[3] + 1
      cuenta[etiqueta] = e
      return a, b, c
    end
  end
  envolver(Mu.Marcas, "Latido", "Mc.Latido")
  envolver(Mu.Marcas, "MoverYo", "Mc.MoverYo")
  envolver(Mu.Trayecto, "Latido", "Tr.Latido")
  if Mu.Rastro then envolver(Mu.Rastro, "Latido", "Rastro.Latido") end
  envolver(Mu.Marcas, "Colocar", "Mc.Colocar")
  if Mu.Lienzo then envolver(Mu.Lienzo, "Colocar", "Lz.Colocar") end
  collectgarbage("collect")
  collectgarbage("stop")
  local m0 = collectgarbage("count")
  for _ = 1, 200 do RATON_ADELANTAR(0.05, 0.05, true) end
  local total = collectgarbage("count") - m0
  collectgarbage("restart")
  print(string.format("   QUIETO 10 s: %.0f KB en total", total))
  for k, e in pairs(cuenta) do print(string.format("   %-14s %7.0f KB %7.2f ms x%d", k, e[1], e[2] * 1000, e[3])) end
end)
PASO("cerrar y abrir una tercera vez (¿se rehace la recolección?)", function()
  V.Cerrar()
  for _ = 1, 20 do RATON_ADELANTAR(0.05, 0.05, true) end
  medir("ABRIR 3a", function() V.Abrir() end, 60)
end)
PASO("cerrar y un minuto con el mapa cerrado", function()
  V.Cerrar()
  medir("CERRADO 10s", function() end, 600)
end)
local n, t, o = contarTex()
print(string.format("TOTAL archivos de textura distintos: %d (Alfa_Mundo %d, juego %d, id %d), objetos %d", n, t.mundo, t.juego, t.id, o))
PRUEBA_FIN()
