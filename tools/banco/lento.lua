-- Banco: la PC lenta (1.8.4). Todo lo que Alfa hace cuesta BANCO_LENTO veces lo normal (de fábrica 2).
--
-- El juego mide un tirón en milisegundos de reloj; el banco, no: sus marcos y llamadas al juego no cuestan nada. Esto
-- les pone precio (lo que cuesta cada marco, textura, texto y llamada del juego en una PC normal) y suma el tiempo de
-- verdad que gasta el código de Alfa (os.clock), y todo se multiplica por `factor`. debugprofilestop (el reloj de
-- Alfa: N.Respiro, N.EnPedazos, los avisos de «tirón») dice ese mismo tiempo, así que el código se comporta como en
-- una PC lenta: reparte antes, no se salta nada.
--
-- Uso:  dofile("tools/banco/lento.lua")  y después, cuando la escena ya entró:
--   LENTO.Instalar({ factor = 2 })          pone los precios y el reloj
--   LENTO.Cuadro(dt)                        un cuadro del juego (CUADRO_JUEGO) medido: suma lo que corrió de eventos
--   LENTO.Evento(ev, ...)                   un evento del juego medido (cae en el cuadro que sigue)
--   LENTO.Tope = 50                         lo más que puede costar un cuadro (ms)
--   LENTO.Peor() -> costo, quién            el cuadro más largo y lo que pasó en él
--   LENTO.Revisar(nombre)                   REVISA que ningún cuadro pasó del tope (dice los 3 peores)
--   LENTO.Reiniciar()                       borra lo medido
LENTO = rawget(_G, "LENTO") or {} -- (el banco da un comodín a todo global que no existe)
local L = LENTO
local clock = os.clock
local getenv = os.getenv

L.factor = tonumber(getenv and getenv("BANCO_LENTO") or "") or 2
L.Tope = tonumber(getenv and getenv("BANCO_LENTO_TOPE") or "") or (25 * L.factor) -- (25 ms es lo que ya se nota; en una PC x2 son 50)
-- ms de una PC normal
L.PRECIO = { marco = 0.12, textura = 0.04, texto = 0.05, llamada = 0.01, global = 0.003 }

local base = clock() * 1000
local gasto = 0 -- lo que costaron marcos y llamadas, en una PC normal
local pendiente, pendienteQue = 0, nil
local cuadros, lista = 0, {}
local instalado = false

local function ahora() return ((clock() * 1000 - base) + gasto) * L.factor end
L.Ahora = ahora

local function cobrar(ms) gasto = gasto + ms end

L.Cuentas = {} -- cuántas veces se llamó a cada función del juego (para ver quién las gasta)
local cuentas = L.Cuentas
local function envolver(t, k, ms)
  local f = rawget(t, k)
  if type(f) ~= "function" then return end
  local nombre = tostring(k)
  cuentas[nombre] = 0
  rawset(t, k, function(...) gasto = gasto + ms cuentas[nombre] = cuentas[nombre] + 1 return f(...) end)
end
function L.MasLlamadas(n)
  local l = {}
  for k, v in pairs(cuentas) do if v > 0 then l[#l + 1] = { k, v } end end
  table.sort(l, function(a, b) return a[2] > b[2] end)
  local r = {}
  for i = 1, math.min(n or 10, #l) do r[i] = l[i][1] .. " x" .. l[i][2] end
  return table.concat(r, ", ")
end
function L.BorrarCuentas() for k in pairs(cuentas) do cuentas[k] = 0 end end

function L.Instalar(o)
  if instalado then if o and o.factor then L.factor = o.factor end return L end
  instalado = true
  if o and o.factor then L.factor = o.factor end
  -- (la basura no se recoge mientras se mide: una pasada del recolector cae en el cuadro que le toque y se ve como un tirón que no es de Alfa;
  --  el juego la reparte en pedacitos. La escena corre minutos, no horas: la memoria no importa aquí)
  if not (o and o.basura) then collectgarbage("stop") end
  debugprofilestop = ahora
  debugstack = function(ini) return debug.traceback("", (tonumber(ini) or 1) + 1) end -- (como en el juego: la pila de verdad; sin ella N.Respiro no se atreve a parar)
  local P = L.PRECIO
  -- los marcos, texturas y textos
  local cf = CreateFrame
  cuentas.CreateFrame = 0
  CreateFrame = function(...) gasto = gasto + P.marco cuentas.CreateFrame = cuentas.CreateFrame + 1 return cf(...) end
  local f = cf("Frame")
  local mt = getmetatable(f)
  local clase = mt and (type(mt.__index) == "table" and mt.__index or nil)
  if clase then
    envolver(clase, "CreateTexture", P.textura)
    envolver(clase, "CreateFontString", P.texto)
  end
  -- las llamadas al juego: C_*.X() y las globales GetX/UnitX/IsX/HasX
  for nombre, v in pairs(_G) do
    if type(nombre) == "string" and type(v) == "table" and nombre:sub(1, 2) == "C_" and nombre ~= "C_Timer" then
      local claves = {}
      for k in pairs(v) do claves[#claves + 1] = k end
      for _, k in ipairs(claves) do envolver(v, k, P.llamada) end
    end
  end
  local globales = {}
  for nombre, v in pairs(_G) do
    if type(v) == "function" and type(nombre) == "string" and nombre:match("^[GUIH][ea][ts]?[A-Z]") then globales[#globales + 1] = nombre end
  end
  for _, nombre in ipairs(globales) do envolver(_G, nombre, P.global) end
  -- los eventos: lo que cuestan se suma al cuadro que sigue (en el juego llegan dentro del mismo cuadro)
  local fire = FIRE_EVENT
  FIRE_EVENT = function(ev, ...)
    local t0 = ahora()
    if L.Analizar then L.Mirando(ev, fire, ev, ...) else fire(ev, ...) end
    local d = ahora() - t0
    pendiente = pendiente + d
    pendienteQue = (pendienteQue and (pendienteQue .. "+") or "") .. tostring(ev) .. string.format("(%.0f)", d)
    if d > (L.PeorEvento[ev] or 0) then L.PeorEvento[ev] = d end
  end
  local cuadro = CUADRO_JUEGO
  CUADRO_JUEGO = function(dt, antes)
    local t0 = ahora()
    if L.Analizar then L.Mirando(L.Etiqueta or "cuadro", cuadro, dt, antes) else cuadro(dt, antes) end
    local d = ahora() - t0 + pendiente
    cuadros = cuadros + 1
    lista[#lista + 1] = { d = d, que = pendienteQue or L.Etiqueta or "cuadro", n = cuadros }
    pendiente, pendienteQue = 0, nil
  end
  return L
end

L.PeorEvento = {} -- el evento del juego que más costó, por nombre (ms), desde L.Reiniciar()
function L.Reiniciar() cuadros, lista = 0, {} pendiente, pendienteQue = 0, nil L.PeorEvento = {} end
function L.Cuadros() return cuadros end
function L.Etiquetar(t) L.Etiqueta = t end

-- Los cuadros desde `desde` (un número de cuadro), del más largo al más corto.
function L.Largos(desde, n)
  local l = {}
  for i = 1, #lista do if lista[i].n > (desde or 0) then l[#l + 1] = lista[i] end end
  table.sort(l, function(a, b) return a.d > b.d end)
  local r = {}
  for i = 1, math.min(n or 3, #l) do r[i] = l[i] end
  return r
end
function L.Peor(desde)
  local l = L.Largos(desde, 1)
  return l[1] and l[1].d or 0, l[1] and l[1].que or ""
end
-- Un trabajo que no es un cuadro (abrir una página: todo lo que costó, de principio a fin).
function L.Medir(fn, ...)
  local t0 = ahora()
  local a, b, c = fn(...)
  return ahora() - t0, a, b, c
end
-- Algo que pasa en el mismo cuadro que el siguiente (un clic, un comando): su costo cae en ese cuadro.
function L.EnCuadro(que, fn, ...)
  local t0 = ahora()
  local a, b = fn(...)
  local d = ahora() - t0
  pendiente = pendiente + d
  pendienteQue = (pendienteQue and (pendienteQue .. "+") or "") .. tostring(que) .. string.format("(%.0f)", d)
  return a, b
end
-- (los eventos van por FIRE_EVENT, que ya los cuenta)

-- Quién gasta: corre fn y dice las funciones de Alfa (archivo:línea) que más estuvieron abiertas (de cada 1000 pasos de Lua,
-- cuántas veces estaba cada una en la pila). Solo para mirar: LENTO.Perfilar(fn, ...) -> lista { { "archivo:línea", veces }, ... }
function L.Perfilar(fn, ...)
  local dentro, total = {}, 0
  debug.sethook(function()
    total = total + 1
    local visto, primero = {}, true
    if L.Filtro then
      local esta = false
      for nivel = 2, 60 do
        local i = debug.getinfo(nivel, "S")
        if not i then break end
        if i.what ~= "C" and (i.short_src .. ":" .. tostring(i.linedefined)):find(L.Filtro, 1, true) then esta = true break end
      end
      if not esta then return end
    end
    for nivel = 2, 60 do
      local i = debug.getinfo(nivel, "Sl")
      if not i then break end
      if i.what ~= "C" then
        local k = (i.short_src:match("([%w_]+[/\\][%w_]+%.lua)") or i.short_src) .. ":" .. tostring(i.linedefined)
        if not visto[k] then visto[k] = true dentro[k] = (dentro[k] or 0) + 1 end
        if primero then primero = false local kk = "propio " .. k .. " l." .. tostring(i.currentline) dentro[kk] = (dentro[kk] or 0) + 1 end
      end
    end
  end, "", 1000)
  local ok, e = pcall(fn, ...)
  debug.sethook()
  local l = {}
  for k, v in pairs(dentro) do l[#l + 1] = { k, v } end
  table.sort(l, function(a, b) return a[2] > b[2] end)
  return l, total, ok, e
end
-- Análisis: cada cuadro y cada evento corre mirado; se guardan las muestras de los más largos (L.Muestras = { {ms, qué, lista, total} }).
L.Muestras = {}
function L.Mirando(que, fn, ...)
  local t0 = ahora()
  local l, total, ok, e = L.Perfilar(fn, ...)
  local d = ahora() - t0
  if d >= (L.AnalizarDesde or 20) then L.Muestras[#L.Muestras + 1] = { d, que, l, total } end
  if not ok then error(e, 0) end
end
function L.DecirMuestras(n, filas)
  table.sort(L.Muestras, function(a, b) return a[1] > b[1] end)
  for i = 1, math.min(n or 3, #L.Muestras) do
    local m = L.Muestras[i]
    print(string.format("MUESTRA %.0f ms (%s)", m[1], tostring(m[2])))
    local k = 0
    for _, v in ipairs(m[3]) do
      if not v[1]:find("^banco/") and not v[1]:find("drive.lua") and not v[1]:find("mock.lua") and not v[1]:find("comun.lua") and not v[1]:find("api.lua") and not v[1]:find("fiel.lua") and not v[1]:find("Eventos.lua") and not v[1]:find("Base.lua") and v[1] ~= "(tail call):-1" then
        print(string.format("   %5d  %s", v[2], v[1])) k = k + 1 if k >= (filas or 14) then break end
      end
    end
  end
end
function L.Decir(l, total, n)
  print(string.format("   (%d muestras)", total))
  for i = 1, math.min(n or 14, #l) do print(string.format("   %5d  %s", l[i][2], l[i][1])) end
end

-- ¿Ningún cuadro (desde `desde`) pasó del tope? -> bool, el peor, quién
function L.Pasa(desde, tope)
  local peor, que = L.Peor(desde)
  return peor <= (tope or L.Tope), peor, que
end
function L.Revisar(nombre, desde, tope)
  tope = tope or L.Tope
  local peor, que = L.Peor(desde)
  local txt = {}
  for _, c in ipairs(L.Largos(desde, 3)) do txt[#txt + 1] = string.format("%.0f ms (%s)", c.d, c.que) end
  print(string.format("LENTO %s: x%g, %d cuadros, el más largo %.0f ms (tope %d): %s", nombre or "?", L.factor, cuadros, peor, tope, table.concat(txt, "; ")))
  REVISA(peor <= tope, string.format("%s: un cuadro costó %.0f ms (tope %d, PC x%g): %s", nombre or "?", peor, tope, L.factor, que))
end
return L
