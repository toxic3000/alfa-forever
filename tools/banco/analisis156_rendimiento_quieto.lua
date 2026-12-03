-- Análisis 1.5.6 (rendimiento): la basura y el procesador de Alfa por minuto, jugando.
-- banco: BANCO_FIEL=1
-- banco: BANCO_PERFIL=1
--
-- La basura que dejan los marcos y las funciones simuladas del banco (SetPoint, C_Map..., que en el
-- juego son de C) se cuenta aparte, como en prueba_145_opt.lua, y no cuenta como de Alfa.
-- Situaciones, 60 s cada una a 20 cuadros por segundo, con la guía elegida al entrar y la flecha:
--   quieto · caminando · con el mapa de Alfa abierto · con las bolsas abiertas · en combate (pelea)
-- Por cada una: basura de Alfa por minuto, ms de Alfa por minuto, y quién deja más.
local clock = os.clock
-- La basura del banco, aparte.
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
  -- (con el juego fiel, el __index del banco está envuelto varias veces: se sigue la cadena)
  local mt = getmetatable(CreateFrame("Frame"))
  local nombre, Frame
  local function buscar(fn, hondura)
    if type(fn) ~= "function" or hondura > 8 then return end
    for u = 1, 12 do
      local n, v = debug.getupvalue(fn, u)
      if not n then break end
      if n == "Frame" and type(v) == "table" then nombre, Frame = n, v return end
      if n == "indice0" and type(v) == "function" then buscar(v, hondura + 1) end
      if Frame then return end
    end
  end
  buscar(mt and mt.__index, 0)
  if nombre == "Frame" and type(Frame) == "table" then
    for k, f in pairs(Frame) do if type(f) == "function" then Frame[k] = envolverBanco(f) end end
  else
    print("NOTA: no encontré los marcos del banco")
  end
  local function delBanco(f)
    local i = debug.getinfo(f, "S")
    local s = i and i.short_src or ""
    return s:find("api%.lua") or s:find("mock%.lua") or s:find("fiel%.lua") or s:find("raton%.lua")
  end
  local n = 0
  for k, v in pairs(_G) do
    if type(v) == "function" and type(k) == "string" and k:match("^[A-Z]") and not k:match("^[A-Z_]+$") and delBanco(v) then
      _G[k] = envolverBanco(v) n = n + 1
    elseif type(v) == "table" and type(k) == "string" and k:match("^C_") then
      for kk, f in pairs(v) do if type(f) == "function" and delBanco(f) then v[kk] = envolverBanco(f) n = n + 1 end end
    end
  end
  print("funciones del banco aparte: " .. n)
end
-- Por manejador, la basura sin la del banco.
do
  local marca0, sumar0 = PERFIL_MARCA, PERFIL_SUMAR
  PERFIL_MARCA = function() return collectgarbage("count") - bancoKB end
  PERFIL_SUMAR = function(clave, dt, m0)
    -- (1.5.7, H6: la memoria antes de anotar: una clave nueva agranda las tablas del perfil)
    local kb = m0 and ((collectgarbage("count") - bancoKB) - m0)
    PERFIL_T[clave] = (PERFIL_T[clave] or 0) + dt
    PERFIL_N[clave] = (PERFIL_N[clave] or 0) + 1
    if kb then PERFIL_KB[clave] = (PERFIL_KB[clave] or 0) + kb end
  end
end

if WorldMapFrame and WorldMapFrame.Hide then WorldMapFrame:Hide() end -- (el del banco nace abierto)
PRUEBA_ENTRAR()
local intro = rawget(_G, "AlfaIntro")
if intro and intro.Hide then intro:Hide() end
for _ = 1, 10 do RUN_TIMERS(5) TIEMPO_CORTO(0.3) end
-- 1.5.7 (H6): el reloj fiel (api.lua): cada temporizador y cada tarea del reloj de Alfa a su
-- hora. Antes cada minuto corría RUN_TIMERS(1) cada 20 cuadros y regresaba NOW un segundo: el
-- reloj de Alfa corría sus tareas cada segundo (las «cada 120 s», 60 veces por minuto).
RELOJ_FIEL()

local function limpiar() for _, t in ipairs({ PERFIL_KB, PERFIL_T, PERFIL_N }) do for k in pairs(t) do t[k] = nil end end end
-- (1.5.7: también el OnUpdate del reloj fiel del banco: cada temporizador ya sale con su clave)
local function repartidor(k) return k == "reloj N.Reloj (todo)" or (k:find("^OnEvent ") and k:find("Base[/\\]Eventos%.lua:"))
  or (k:find("^OnUpdate ") and k:find("api%.lua:")) end
local PASO = 0.05
local function minuto(nombre, porCuadro)
  limpiar()
  collectgarbage("collect")
  collectgarbage("stop")
  bancoKB, hondo = 0, 0
  local m0, t0 = collectgarbage("count"), clock()
  local R = AlfaNucleo and AlfaNucleo.Reloj
  for c = 1, 60 / PASO do
    NOW = (NOW or 0) + PASO
    if porCuadro then porCuadro(c) end
    for _, f in ipairs(ALL_FRAMES()) do
      local s, h = rawget(f, "_scripts"), rawget(f, "_hooks")
      if ((s and s.OnUpdate) or (h and h.OnUpdate)) and f:IsVisible() then FIRE(f, "OnUpdate", PASO) end
    end
  end
  local total, ms = collectgarbage("count") - m0, (clock() - t0) * 1000
  collectgarbage("restart")
  local alfa = total - bancoKB
  local msAlfa = 0
  local l = {}
  for k, v in pairs(PERFIL_KB) do
    if not repartidor(k) then l[#l + 1] = { k, v, PERFIL_T[k] or 0, PERFIL_N[k] or 0 } msAlfa = msAlfa + (PERFIL_T[k] or 0) end
  end
  table.sort(l, function(a, b) return a[2] > b[2] end)
  print(string.format("== MINUTO %-14s basura de Alfa %7.0f KB/min (del banco %7.0f KB) · Alfa %6.1f ms/min (%.2f ms por cuadro)",
    nombre, alfa, bancoKB, msAlfa * 1000, msAlfa * 1000 / (60 / PASO)))
  for i = 1, math.min(8, #l) do
    print(string.format("   %7.0f KB %7.1f ms x%-5d %s", l[i][2], l[i][3] * 1000, l[i][4], l[i][1]))
  end
end

minuto("quieto")
-- Caminando: el jugador se mueve un poco cada cuadro (como prueba_145_opt).
local x0, y0 = 0.42, 0.68
do
  local C = C_Map
  local pos0 = C and C.GetPlayerMapPosition
  local k = 0
  if pos0 then
    C.GetPlayerMapPosition = function(m, u)
      local p = pos0(m, u)
      if p and p.x then p.x = p.x + k * 0.00002 end
      return p
    end
  end
  minuto("caminando", function(c) k = c end)
  if pos0 then C.GetPlayerMapPosition = pos0 end
end
-- El mapa del juego (M) abierto: las capas de Alfa sobre él.
if WorldMapFrame and WorldMapFrame.Show then WorldMapFrame:Show() end
for _ = 1, 5 do RUN_TIMERS(5) TIEMPO_CORTO(0.3) end
minuto("mapaJuego")
if WorldMapFrame and WorldMapFrame.Hide then WorldMapFrame:Hide() end
for _ = 1, 3 do RUN_TIMERS(5) TIEMPO_CORTO(0.3) end
-- El mapa de Alfa abierto.
SlashCmdList.ALFA("mapa")
for _ = 1, 5 do RUN_TIMERS(5) TIEMPO_CORTO(0.3) end
minuto("mapaAlfa")
if AlfaMundo and AlfaMundo.Cerrar then pcall(AlfaMundo.Cerrar) end
for _ = 1, 3 do RUN_TIMERS(5) TIEMPO_CORTO(0.3) end
minuto("trasCerrarMapa")
-- Las bolsas abiertas.
SlashCmdList.ALFA("bolsas")
for _ = 1, 5 do RUN_TIMERS(5) TIEMPO_CORTO(0.3) end
minuto("bolsas")
SlashCmdList.ALFA("bolsas")
-- En pelea: entrar en combate y golpes cada segundo.
do
  local ic = InCombatLockdown
  local pelea = true
  InCombatLockdown = function() return pelea end
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  minuto("pelea", function(c)
    if c % 20 == 0 then
      FIRE_EVENT("UNIT_HEALTH", "target") FIRE_EVENT("UNIT_AURA", "player") FIRE_EVENT("UNIT_POWER_UPDATE", "player", "MANA")
      FIRE_EVENT("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-3-1-1-1-133-0000000001", 133)
    end
  end)
  pelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  InCombatLockdown = ic
end
print("errors: " .. #ERRORS)
for i = 1, math.min(5, #ERRORS) do print("   " .. tostring(ERRORS[i]):sub(1, 300)) end
