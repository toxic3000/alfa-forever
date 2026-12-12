-- banco: BANCO_FIEL=1
-- Análisis (1.7.1, L4): cada cosa que corre en los primeros 35 s de una entrada (eventos con cada oyente, temporizadores,
-- OnUpdate), cuadro por cuadro (ALFA_MUESTRA=<archivo:línea>: en qué se va ese), con la cuenta que se le dé (BANCO_GUARDADAS=<copia de las variables guardadas>). Para
-- comparar la primera entrada con una versión nueva y las que siguen. BANCO_PERFIL=1 para medir fino.
debugprofilestop = function() return PERFIL_RELOJ() * 1000 end
local ms, format = debugprofilestop, string.format
PRUEBA_AREA("1.7.1 entrada")
local TOPE = tonumber(os.getenv("ALFA_TOPE") or "") or 4
local function fuente(fn)
  for _ = 1, 3 do
    local otra
    for k = 1, 8 do local n, v = debug.getupvalue(fn, k) if not n then break end if (n == "fn" or n == "f" or n == "h") and type(v) == "function" then otra = v break end end
    local inf = debug.getinfo(fn, "S")
    if otra and (inf.short_src:find("Base") or inf.short_src:find("api.lua")) then fn = otra else break end
  end
  local i = debug.getinfo(fn, "S")
  return (i.short_src:match("([%w_]+[/\\][%w_]+%.lua)") or i.short_src) .. ":" .. tostring(i.linedefined)
end
-- Lo que corre en cada cuadro (NOW) y lo que tardó
local cuadros, orden, hondo = {}, {}, 0
local function anota(que, d)
  local c = cuadros[NOW]
  if not c then c = { ms = 0, l = {} } cuadros[NOW] = c orden[#orden + 1] = NOW end
  c.ms = c.ms + d
  c.l[#c.l + 1] = { d, que }
end
local MUESTRA = os.getenv("ALFA_MUESTRA") -- (1.7.2: también uno de AlConectar; ALFA_DESDE=<s>: no antes de ese segundo)
local DESDE = tonumber(os.getenv("ALFA_DESDE") or "") or 0
local function muestrear(fn, ...)
  MUESTRA = nil
  local dentro, total = {}, 0
  debug.sethook(function()
    total = total + 1
    local visto = {}
    for nivel = 2, 60 do
      local i = debug.getinfo(nivel, "S")
      if not i then break end
      if i.what ~= "C" then
        local k = (i.short_src:match("([%w_]+[/\\][%w_]+%.lua)") or i.short_src) .. ":" .. tostring(i.linedefined)
        if not visto[k] then visto[k] = true dentro[k] = (dentro[k] or 0) + 1 end
      end
    end
  end, "", 1000)
  fn(...)
  debug.sethook()
  local l = {}
  for k, v in pairs(dentro) do l[#l + 1] = { k, v } end
  table.sort(l, function(x, y) return x[2] > y[2] end)
  for i = 1, math.min(50, #l) do print(format("MUESTRA %5.1f %%  %s", l[i][2] * 100 / math.max(1, total), l[i][1])) end
end
local function medir(que, fn, ...)
  if hondo > 0 then return fn(...) end
  if MUESTRA and NOW - (tonumber(rawget(_G, "ENTRADA_EN")) or NOW) >= DESDE and tostring(type(que) == "function" and que() or que):find(MUESTRA, 1, true) then return muestrear(fn, ...) end
  hondo = 1
  local a = ms()
  local ok, e = pcall(fn, ...)
  hondo = 0
  anota(type(que) == "function" and que() or que, ms() - a)
  if not ok then error(e, 0) end
end
RELOJ_FIEL()
for _, k in ipairs({ "After", "NewTimer" }) do
  local f0 = C_Timer[k]
  C_Timer[k] = function(s, fn) return f0(s, function(...) medir(function() return format("temporizador %s s  %s", tostring(s), fuente(fn)) end, fn, ...) end) end
end
-- (cada oyente de la base, aparte)
local B = AlfaBase
-- (una variable local de afuera de fn, aunque el perfil del banco la haya envuelto)
local function afuera(fn, nombre, hondura)
  for i = 1, 60 do
    local n, v = debug.getupvalue(fn, i)
    if not n then break end
    if n == nombre then return v end
    if type(v) == "function" and (hondura or 0) < 2 then
      local r = afuera(v, nombre, (hondura or 0) + 1)
      if r then return r end
    end
  end
end
local oyentes = afuera(B.Evento, "oyentes") or afuera(B.marcoEventos._scripts.OnEvent, "oyentes")
for ev, l in pairs(oyentes) do
  for i, o in ipairs(l) do
    local fn = o.fn
    local de = fuente(fn)
    o.fn = function(...) medir(format("%s #%d  %s", ev, i, de), fn, ...) end
  end
end
-- (N.AlConectar: lo que corre en PLAYER_LOGIN, uno por uno)
local lista = afuera(B.AlConectar, "alConectar") or {}
for k, fn in ipairs(lista) do
  lista[k] = function(...)
    if MUESTRA and fuente(fn):find(MUESTRA, 1, true) then return muestrear(fn, ...) end
    local a = ms()
    fn(...)
    local d = ms() - a
    if d >= TOPE / 2 then print(format("CONECTAR %6.1f ms  %s", d, fuente(fn))) end
  end
end
local crudo = FIRE
FIRE = function(f, script, ...)
  if f == B.marcoEventos then return crudo(f, script, ...) end
  local fn = rawget(f, "_scripts") and f._scripts[script]
  -- (el reloj fiel del banco: cada temporizador se mide aparte)
  if script == "OnUpdate" and type(fn) == "function" and debug.getinfo(fn, "S").short_src:find("api.lua", 1, true) then return crudo(f, script, ...) end
  return medir(function() return format("%s %s  %s", script, tostring(f.GetName and f:GetName() or ""), type(fn) == "function" and fuente(fn) or "?") end, crudo, f, script, ...)
end
if not os.getenv("BANCO_GUARDADAS") then JUGADOR_TOXIC() end
ENTRAR_FIEL()
CUADROS_JUEGO(33, 60)
table.sort(orden, function(a, b) return cuadros[a].ms > cuadros[b].ms end)
for i = 1, math.min(tonumber(os.getenv("ALFA_CUADROS") or "") or 8, #orden) do
  local c = cuadros[orden[i]]
  print(format("CUADRO %6.1f ms  a los %.2f s", c.ms, orden[i] - ENTRADA_EN))
  table.sort(c.l, function(a, b) return a[1] > b[1] end)
  for k = 1, math.min(14, #c.l) do if c.l[k][1] >= TOPE / 2 then print(format("     %6.1f ms  %s", c.l[k][1], c.l[k][2])) end end
end
PRUEBA_FIN()
