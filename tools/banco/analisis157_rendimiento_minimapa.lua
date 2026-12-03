-- Análisis 1.5.7 (rendimiento): los tres motores del minimapa, por minuto.
-- banco: BANCO_FIEL=1
-- banco: BANCO_PERFIL=1
-- banco: BANCO_POSICION_CUADRO=1
--
-- Hoy dibujan el minimapa tres motores, cada uno con su marco OnUpdate, su vigía cada 0,5 s y sus
-- 7-8 eventos: Alfa_Mundo\Pines.lua (las capas de N.Pines: raros y tesoros vistos, viajes, la manada,
-- marcas...), Alfa_Recoleccion\Minimapa.lua (los nodos de oficio y los tesoros) y
-- Alfa_Mundo\LineaJuego.lua (la línea de la ruta). Aquí, 60 s a 30 cuadros por segundo (los tres
-- dibujan a lo más 30 o 15 veces por segundo: a 30 cuadros ya van a su tope, como en el juego a 60):
--   quieto · caminando con la guía (ruta) · caminando sin ruta · caminando con los nodos de Recolección
--   apagados en el minimapa
-- Por motor: veces que corrió, ms y KB de basura de Alfa (la del banco, aparte), y cuántos pines/tramos
-- dibujó. La basura del banco (SetPoint, C_Map... que en el juego son de C) se cuenta aparte.
local clock = PERFIL_RELOJ or os.clock
local format = string.format
-- La basura del banco, aparte (como analisis156_rendimiento_quieto.lua).
local bancoKB, hondo = 0, 0
local function envolverBanco(f)
  return function(...)
    if hondo > 0 then return f(...) end
    hondo = 1
    local m0 = collectgarbage("count")
    local function cerrar(...) hondo = 0 bancoKB = bancoKB + (collectgarbage("count") - m0) return ... end
    return cerrar(f(...))
  end
end
do
  local mt = getmetatable(CreateFrame("Frame"))
  local Frame
  local function buscar(fn, hondura)
    if type(fn) ~= "function" or hondura > 8 then return end
    for u = 1, 12 do
      local n, v = debug.getupvalue(fn, u)
      if not n then break end
      if n == "Frame" and type(v) == "table" then Frame = v return end
      if n == "indice0" and type(v) == "function" then buscar(v, hondura + 1) end
      if Frame then return end
    end
  end
  buscar(mt and mt.__index, 0)
  if type(Frame) == "table" then
    for k, f in pairs(Frame) do if type(f) == "function" then Frame[k] = envolverBanco(f) end end
  end
  local function delBanco(f)
    local i = debug.getinfo(f, "S")
    local s = i and i.short_src or ""
    return s:find("api%.lua") or s:find("mock%.lua") or s:find("fiel%.lua") or s:find("raton%.lua")
  end
  for k, v in pairs(_G) do
    if type(v) == "function" and type(k) == "string" and k:match("^[A-Z]") and not k:match("^[A-Z_]+$") and delBanco(v) then
      _G[k] = envolverBanco(v)
    elseif type(v) == "table" and type(k) == "string" and k:match("^C_") then
      for kk, f in pairs(v) do if type(f) == "function" and delBanco(f) then v[kk] = envolverBanco(f) end end
    end
  end
end
do
  PERFIL_MARCA = function() return collectgarbage("count") - bancoKB end
  PERFIL_SUMAR = function(clave, dt, m0)
    PERFIL_T[clave] = (PERFIL_T[clave] or 0) + dt
    PERFIL_N[clave] = (PERFIL_N[clave] or 0) + 1
    if m0 then PERFIL_KB[clave] = (PERFIL_KB[clave] or 0) + ((collectgarbage("count") - bancoKB) - m0) end
  end
end

if WorldMapFrame and WorldMapFrame.Hide then WorldMapFrame:Hide() end
PRUEBA_ENTRAR()
local intro = rawget(_G, "AlfaIntro")
if intro and intro.Hide then intro:Hide() end
for _ = 1, 10 do RUN_TIMERS(5) TIEMPO_CORTO(0.3) end
-- (Senderos: que la ruta a pie esté lista antes de medir)
for _ = 1, 40 do RUN_TIMERS(1) TIEMPO_CORTO(0.1) end

local N = AlfaNucleo
local Rc = NS_OF("Alfa_Recoleccion")
local Mu = NS_OF("Alfa_Mundo")
local Pn = N.Pines

local MOTORES = {
  { "Pines (capas de N.Pines)", "Pines%.lua:1341", "mundo%.pines%.minimapa" },
  { "Recolección (nodos)", "Recoleccion[/\\]Minimapa%.lua:230", "recoleccion%.minimapa" },
  { "LineaJuego (la ruta)", "LineaJuego%.lua:445", "mundo%.lineaJuego" },
  { "Flecha (Arrow, referencia)", "Arrow%.lua:2884", "^$" },
}
local PASO = 1 / 30
local function limpiar() for _, t in ipairs({ PERFIL_KB, PERFIL_T, PERFIL_N }) do for k in pairs(t) do t[k] = nil end end end
local yo = { c = nil, wx = 0, wy = 0 }
do
  local c, wx, wy = N.Cliente.MiPosicionMundo()
  yo.c, yo.wx, yo.wy = c, wx, wy
end
-- 1.5.7: los OnUpdate se llaman aquí, con su clave ya hecha. El FIRE del banco (mock.lua, `correr`)
-- arma la clave (debug.getinfo y textos, ~1,1 KB) DENTRO de lo que mide: a cada llamada le cuenta
-- ~1,1 KB de basura que no es de Alfa. (Con FIRE_BANCO=1 se usa el FIRE de siempre, para comparar.)
local CLAVES = setmetatable({}, { __mode = "k" })
local FIRE_BANCO = os.getenv("FIRE_BANCO") == "1"
local function llamar(f, fn, dt)
  local k = CLAVES[fn]
  if not k then k = "OnUpdate " .. PERFIL_CLAVE(fn) CLAVES[fn] = k end
  local m0, t0 = collectgarbage("count") - bancoKB, clock()
  local ok, e = pcall(fn, f, dt)
  local d, kb = clock() - t0, (collectgarbage("count") - bancoKB) - m0
  PERFIL_T[k] = (PERFIL_T[k] or 0) + d
  PERFIL_N[k] = (PERFIL_N[k] or 0) + 1
  PERFIL_KB[k] = (PERFIL_KB[k] or 0) + kb
  if not ok then BANCO_ERROR("OnUpdate", e) end
end
local function disparar(f, dt)
  if FIRE_BANCO then return FIRE(f, "OnUpdate", dt) end
  local s, h = rawget(f, "_scripts"), rawget(f, "_hooks")
  if s and s.OnUpdate then llamar(f, s.OnUpdate, dt) end
  for _, x in ipairs(h and h.OnUpdate or {}) do llamar(f, x, dt) end
end
local function conOnUpdate()
  local l = {}
  for _, f in ipairs(ALL_FRAMES()) do
    local s, h = rawget(f, "_scripts"), rawget(f, "_hooks")
    if (s and s.OnUpdate) or (h and h.OnUpdate) then l[#l + 1] = f end
  end
  return l
end
local function minuto(nombre, porCuadro)
  limpiar()
  collectgarbage("collect")
  collectgarbage("stop")
  bancoKB, hondo = 0, 0
  local m0, t0 = collectgarbage("count"), clock()
  local lista = conOnUpdate()
  local movidas0 = Rc and Rc.Mini and Rc.Mini.movidas or 0
  for c = 1, 60 / PASO do
    NOW = (NOW or 0) + PASO
    if porCuadro then porCuadro(c) end
    if c % 30 == 0 then lista = conOnUpdate() end
    for _, f in ipairs(lista) do
      if f:IsVisible() then disparar(f, PASO) end
    end
    if c % 30 == 0 then RUN_TIMERS(1) NOW = NOW - 1 end
  end
  local total = collectgarbage("count") - m0
  collectgarbage("restart")
  print(format("== MINUTO %-30s basura de Alfa %6.0f KB/min (del banco %6.0f)", nombre, total - bancoKB, bancoKB))
  local sumaMs, sumaKB = 0, 0
  for _, m in ipairs(MOTORES) do
    local ms, kb, n, nv = 0, 0, 0, 0
    for k, v in pairs(PERFIL_T) do
      if k:find(m[2]) then ms, kb, n = ms + v, kb + (PERFIL_KB[k] or 0), n + (PERFIL_N[k] or 0) end
      if k:find("^tarea ") and k:find(m[3]) then ms, kb, nv = ms + v, kb + (PERFIL_KB[k] or 0), nv + (PERFIL_N[k] or 0) end
    end
    if not m[1]:find("referencia") then sumaMs, sumaKB = sumaMs + ms, sumaKB + kb end
    print(format("   MOTOR %-28s %6.1f ms/min %6.0f KB/min  OnUpdate x%-5d vigía x%d", m[1], ms * 1000, kb, n, nv))
  end
  print(format("   LOS TRES MOTORES: %.1f ms/min, %.0f KB/min", sumaMs * 1000, sumaKB))
  local mm = Pn and Pn._Mini and Pn._Mini()
  local Lj = Mu and Mu.LineaJuego
  local tr = Lj and Lj.Mini and Lj.Mini()
  local pool = Rc and Rc.MinimapaPines and Rc.MinimapaPines() or {}
  local nRc = 0
  for _, f in pairs(pool) do if f:IsShown() then nRc = nRc + 1 end end
  print(format("   A LA VISTA: pines de N.Pines %d · nodos de Recolección %d (movidos %d) · tramos de la ruta %s",
    mm and mm.usados or -1, nRc, (Rc and Rc.Mini and Rc.Mini.movidas or 0) - movidas0, tr and tostring(tr.uL + tr.uP) or "?"))
end

local function caminar(c)
  -- 7 yd/s hacia el noreste, y girando un poco
  yo.wx = yo.wx + 7 * PASO * 0.8
  yo.wy = yo.wy - 7 * PASO * 0.6
  if FIEL_POSICION then FIEL_POSICION(yo.c, yo.wx, yo.wy) end
  if c % 15 == 1 then FIRE_EVENT("PLAYER_STARTED_MOVING") end
end

print(format("capas de N.Pines en el minimapa: %s", (function()
  local l = {}
  for _, n in ipairs(Pn.Capas and Pn.Capas() or {}) do
    local p = Pn.Lista(n)
    if Pn.EnMinimapa(n) and p and #p > 0 then l[#l + 1] = n .. "=" .. #p end
  end
  return table.concat(l, " ")
end)()))
print(format("Recolección: dormida %s · minimapa %s", tostring(Rc and Rc.R and Rc.R.dormido), tostring(N.Get("recoleccion", "minimapa"))))

minuto("quieto")
minuto("caminando con la guía", caminar)
-- sin ruta: se borra el destino de la flecha
do
  local V = N.Viaje
  if V and V.Borrar then pcall(V.Borrar) end
  local A = rawget(_G, "AlfaRuta")
  if A and A.Detener then pcall(A.Detener) end
  for _ = 1, 3 do RUN_TIMERS(1) TIEMPO_CORTO(0.2) end
end
minuto("caminando sin ruta", caminar)
N.Set("recoleccion", "minimapa", false)
for _ = 1, 3 do RUN_TIMERS(1) TIEMPO_CORTO(0.2) end
minuto("caminando, Recolección apagada", caminar)
N.Set("recoleccion", "minimapa", true)
print(format("POSICION: preguntas al juego mapa %d · mundo %d", N.Cliente.POSICION_PREGUNTAS.mapa, N.Cliente.POSICION_PREGUNTAS.mundo))
print("errors: " .. #ERRORS)
for i = 1, math.min(5, #ERRORS) do print("   " .. tostring(ERRORS[i]):sub(1, 300)) end
