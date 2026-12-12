-- banco: BANCO_FIEL=1
-- Análisis (1.7.1, L2): qué de Alfa corre de un jalón la primera vez. Recorre todas las páginas y clica todos los botones
-- (prueba_botones.lua) midiendo cada cosa que el juego llamaría: un clic, un OnShow, un OnUpdate, un evento, un
-- temporizador, un comando. Dice las más largas, con quién fue. Solo mide (no es de tools/prueba.py).
-- En el juego, por 1,4. BANCO_PERFIL=1 para medir fino. BANCO_PAGINAS=... solo esas. ALFA_MUESTRA=<texto de un botón>: en
-- qué se va su primer clic (las funciones que más tiempo están abiertas).
debugprofilestop = function() return PERFIL_RELOJ() * 1000 end
local ms = debugprofilestop
local hondo, largos, n = 0, {}, {}
local TOPE = tonumber(os.getenv("ALFA_TOPE") or "") or 25
local function fuente(fn)
  -- (lo envuelto por la base, B.Protegido / B.Medido: la de adentro)
  for _ = 1, 3 do
    local otra
    for k = 1, 8 do local n, v = debug.getupvalue(fn, k) if not n then break end if n == "fn" and type(v) == "function" then otra = v break end end
    local inf = type(fn) == "function" and debug.getinfo(fn, "S")
    if otra and inf and (inf.short_src:find("Base") and true) then fn = otra else break end
  end
  local i = type(fn) == "function" and debug.getinfo(fn, "S")
  return i and ((i.short_src or "?"):match("([%w_]+[/\\][%w_]+%.lua)") or i.short_src or "?") .. ":" .. tostring(i.linedefined) or "?"
end
local function textoDe(f)
  local t = rawget(f, "_text") or (f.GetText and pcall(f.GetText, f) and f:GetText())
  if type(t) ~= "string" or t == "" then
    for _, c in ipairs(rawget(f, "_children") or {}) do
      if c._kind == "FontString" and type(rawget(c, "_text")) == "string" and c._text ~= "" then t = c._text break end
    end
  end
  return type(t) == "string" and t:sub(1, 40) or "?"
end
local function anota(que, d)
  if d >= TOPE then
    local v = n[que]
    if v then v[3] = v[3] + 1 if d > v[1] then v[1] = d end
    else v = { d, que, 1 } n[que] = v largos[#largos + 1] = v end
  end
end
local MUESTRA = os.getenv("ALFA_MUESTRA")
local crudo = FIRE
if MUESTRA then
  local f0 = FIRE
  crudo = function(f, script, ...)
    if script ~= "OnClick" or textoDe(f) ~= MUESTRA then return f0(f, script, ...) end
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
    local ok, e = pcall(f0, f, script, ...)
    debug.sethook()
    local l = {}
    for k, v in pairs(dentro) do l[#l + 1] = { k, v } end
    table.sort(l, function(x, y) return x[2] > y[2] end)
    for i = 1, math.min(45, #l) do print(string.format("MUESTRA %5.1f %%  %s", l[i][2] * 100 / math.max(1, total), l[i][1])) end
    if not ok then error(e, 0) end
  end
end
FIRE = function(f, script, ...)
  if hondo > 0 then return crudo(f, script, ...) end
  hondo = 1
  local a = ms()
  local ok, e = pcall(crudo, f, script, ...)
  hondo = 0
  local d = ms() - a
  if d >= TOPE then
    local fn = rawget(f, "_scripts") and f._scripts[script]
    -- (la acción del botón: lo que K.Boton y las filas guardan)
    local accion = rawget(f, "alClic") or rawget(f, "alfaClic") or rawget(f, "onClick") or rawget(f, "alCambiar")
    local O = type(Alfa) == "table" and (Alfa.Options or Alfa.UI and Alfa.UI.Options)
    anota(string.format("%s [%s] %s «%s» %s%s", script, tostring(O and O.ultimaVista or "?"), tostring(f.GetName and f:GetName() or "?"), textoDe(f), fuente(fn),
      accion and (" -> " .. fuente(accion)) or ""), d)
  end
  if not ok then error(e, 0) end
end
for _, k in ipairs({ "After", "NewTimer" }) do
  local f0 = C_Timer[k]
  C_Timer[k] = function(s, fn)
    return f0(s, function(...)
      local a = ms()
      local antes = hondo
      hondo = hondo + 1
      local ok, e = pcall(fn, ...)
      hondo = antes
      local d = ms() - a
      if d >= TOPE then anota(string.format("temporizador (%s s) %s", tostring(s), fuente(fn)), d) end
      if not ok then error(e, 0) end
    end)
  end
end
local evento = FIRE_EVENT
FIRE_EVENT = function(ev, ...)
  local a, antes = ms(), hondo
  hondo = hondo + 1
  local ok, e = pcall(evento, ev, ...)
  hondo = antes
  anota("evento " .. tostring(ev), ms() - a)
  if not ok then error(e, 0) end
end
ALFA_LARGOS = function()
  table.sort(largos, function(a, b) return a[1] > b[1] end)
  print("JALONES de " .. TOPE .. " ms o más: " .. #largos)
  for i = 1, math.min(60, #largos) do print(string.format("JALON %7.1f ms x%-3d %s", largos[i][1], largos[i][3], largos[i][2])) end
end
dofile("tools/banco/prueba_botones.lua")
ALFA_LARGOS()
