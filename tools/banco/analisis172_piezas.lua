-- banco: BANCO_FIEL=1
-- 1.7.2 (punto 7): de qué están hechas las páginas. Cada marco, textura y texto que se crea al abrirlas todas, por
-- tipo y por la línea de Alfa que lo crea (cada uno es una tabla de Lua en el juego: ~0.25 KB, y no se puede borrar).
PRUEBA_AREA("1.7.2 piezas")
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
CUADROS_JUEGO(10, 20)
local O = Alfa.Options or Alfa.UI and Alfa.UI.Options
Alfa.Fire("SHOW_OPTIONS", "guia") CUADROS_JUEGO(1, 20)
local l = ALL_FRAMES()
local n0 = #l
local porTipo, porLinea, porPag, total = {}, {}, {}, 0
local function anota(que)
  total = total + 1
  porTipo[que] = (porTipo[que] or 0) + 1
  local s = {}
  for nivel = 3, 14 do
    local i = debug.getinfo(nivel, "Sl")
    if not i then break end
    if i.what ~= "C" and not i.short_src:find("mock") and not i.short_src:find("fiel") and not i.short_src:find("drive") and not i.short_src:find("analisis") and not i.short_src:find("api.lua") then
      s[#s + 1] = (i.short_src:match("([%w_]+%.lua)") or i.short_src) .. ":" .. tostring(i.currentline)
      if #s >= (tonumber(os.getenv("ALFA_HONDO")) or 1) then break end
    end
  end
  local k = que .. "  " .. table.concat(s, " < ")
  porLinea[k] = (porLinea[k] or 0) + 1
end
local cf = CreateFrame
local ya = setmetatable({}, { __mode = "k" })
local function envolver(f)
  if ya[f] then return f end
  ya[f] = true
  for _, m in ipairs({ "CreateTexture", "CreateFontString", "CreateAnimationGroup", "CreateMaskTexture", "CreateLine" }) do
    local v = f[m]
    if type(v) == "function" then rawset(f, m, function(...) anota(m:sub(7)) return v(...) end) end
  end
  return f
end
CreateFrame = function(t, ...) anota("Marco " .. tostring(t)) return envolver(cf(t, ...)) end
for _, p in ipairs(O.Pages()) do
  local a = total
  O.Select(p.key) CUADROS_JUEGO(0.5, 10)
  porPag[#porPag + 1] = { p.key, total - a }
end
local function lista(t, n)
  local x = {}
  for k, v in pairs(t) do x[#x + 1] = { k, v } end
  table.sort(x, function(a, b) return a[2] > b[2] end)
  for i = 1, math.min(n, #x) do print(string.format("PIEZA %6d  %s", x[i][2], x[i][1])) end
end
print("PIEZAS", total, "objetos del banco", #l - n0)
lista(porTipo, 12)
for _, x in ipairs(porPag) do print(string.format("PAG %-14s %5d", x[1], x[2])) end
lista(porLinea, 45)
-- Lo que pesa en Lua cada objeto, sin lo del juego simulado (sus campos con «_»): su tabla, los campos que le pone Alfa y
-- las funciones de sus guiones. Y cuántos no se han mostrado nunca.
FN = {}
local pesos, cuenta, ocultos = {}, {}, {}
local vistas = {}
local function pesoFn(f)
  if type(f) ~= "function" or vistas[f] then return 0 end
  vistas[f] = true
  local i = debug.getinfo(f, "uS")
  local b = 40 + 8 * (i and i.nups or 0)
  -- (lo de afuera que usa: una casilla por cada local, compartida entre las funciones de la misma pieza)
  for u = 1, i and i.nups or 0 do
    local n, v = debug.getupvalue(f, u)
    if n and not (type(v) == "function" or type(v) == "table" and not rawget(v, "_kind")) then b = b + 16 end
  end
  local k = (i.short_src:match("([%w_]+%.lua)") or i.short_src) .. ":" .. i.linedefined
  FN[k] = FN[k] or { 0, 0 }
  FN[k][1], FN[k][2] = FN[k][1] + 1, FN[k][2] + b
  return b
end
local todo = 0
for i = n0 + 1, #l do
  local o = l[i]
  local n, b = 1, 0
  for k, v in next, o do
    if type(k) ~= "string" or k:sub(1, 1) ~= "_" then
      n = n + 1
      if type(v) == "function" then b = b + pesoFn(v)
      elseif type(v) == "table" and not rawget(v, "_kind") and not vistas[v] then
        vistas[v] = true
        local m = 0
        for _, x in next, v do m = m + 1 if type(x) == "function" then b = b + pesoFn(x) end end
        local q = 1 while q < m do q = q * 2 end
        b = b + 56 + (m > 0 and q * 40 or 0)
      end
    end
  end
  for _, c in ipairs({ "_scripts", "_hooks" }) do
    for _, v in next, rawget(o, c) or {} do
      if type(v) == "function" then b = b + pesoFn(v) elseif type(v) == "table" then for _, x in next, v do b = b + pesoFn(x) end end
    end
  end
  local q = 1 while q < n do q = q * 2 end
  b = b + 56 + q * 40 + 48
  local k = tostring(rawget(o, "_kind"))
  pesos[k], cuenta[k] = (pesos[k] or 0) + b, (cuenta[k] or 0) + 1
  if rawget(o, "_shown") == false then ocultos[k] = (ocultos[k] or 0) + 1 end
  todo = todo + b
end
for k, v in pairs(pesos) do print(string.format("PIEZA PESO %-12s %6d  %6.0f KB (%.0f B cada uno)  escondidos %d", k, cuenta[k], v / 1024, v / cuenta[k], ocultos[k] or 0)) end
do
  local x = {}
  for k, v in pairs(FN) do x[#x + 1] = { k, v[1], v[2] } end
  table.sort(x, function(a, b) return a[3] > b[3] end)
  local t = 0
  for i = 1, #x do t = t + x[i][3] if i <= 60 then print(string.format("PIEZA FN %5d  %5.0f KB  %s", x[i][2], x[i][3] / 1024, x[i][1])) end end
  print("PIEZA FN total", math.floor(t / 1024), "KB")
end
print("PIEZA PESO total", math.floor(todo / 1024), "KB")
PRUEBA_FIN()
