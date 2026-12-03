-- Análisis 1.5.7 (rendimiento): lo que cuesta cada módulo de Alfa que carga al entrar.
-- banco: BANCO_FIEL=1
-- banco: BANCO_PERFIL=1
--
-- Se corre SOLO con el motor y el núcleo cargados (los demás los carga la escena, en el orden del juego):
--   ALFA_DIST=<dist> .venv/Scripts/python -I <envoltorio> analisis157_rendimiento_modulos.lua \
--     (envoltorio = tools/prueba.py correr(escena, modulos="Alfa,Alfa_Idioma,Alfa_Nucleo"))
-- Con todos los módulos ya cargados (escena.py normal) solo dice «ya cargados» y mide el entrar.
--
-- Por módulo: ms de leer+compilar+correr sus archivos (lo que pesa en la pantalla de carga), KB
-- asignados, KB vivos que deja, marcos creados; luego, al entrar (PLAYER_LOGIN + ENTERING_WORLD),
-- el tiempo de lo que cada módulo hace al conectar (N.AlConectar) y en sus oyentes; y en los
-- primeros 60 s (relojes y tareas), el tiempo y la basura por módulo.
local reloj = PERFIL_RELOJ or os.clock
local function vivos() collectgarbage("collect") collectgarbage("collect") return collectgarbage("count") end

-- El módulo de un archivo o una clave de perfil.
local function moduloDe(s)
  s = tostring(s or "")
  local m = s:match("(Alfa_[%w_]+)[/\\]") or s:match("^(Alfa)[/\\]") or s:match("[ ](Alfa)[/\\]")
  if m then return m end
  -- tareas del reloj de Alfa: «tarea manada.reloj (cada 10 s)»
  local pre = s:match("^tarea ([%a]+)[%.%s]")
  if pre then return "tarea:" .. pre end
  return "?"
end

-- 1) N.AlConectar por módulo: se envuelve antes de cargar los módulos.
local CONECTAR_T, CONECTAR_N = {}, {}
do
  local B, N = rawget(_G, "AlfaBase"), rawget(_G, "AlfaNucleo")
  local orig = B and B.AlConectar
  if type(orig) == "function" then
    local function envolver(fn)
      if type(fn) ~= "function" then return orig(fn) end
      local i = debug.getinfo(fn, "S")
      local m = moduloDe(i and i.short_src)
      return orig(function(...)
        local t0 = reloj()
        local r = { fn(...) }
        CONECTAR_T[m] = (CONECTAR_T[m] or 0) + (reloj() - t0)
        CONECTAR_N[m] = (CONECTAR_N[m] or 0) + 1
        return unpack(r)
      end)
    end
    B.AlConectar = envolver
    if N then N.AlConectar = envolver end
  end
end

-- 2) Cargar los módulos uno por uno, en el orden del juego (por nombre, cada dependencia antes).
local ORDEN = { "Alfa_Bienvenida", "Alfa_Bolsas", "Alfa_Builds", "Alfa_Combate", "Alfa_Comercio",
  "Alfa_Comodidades", "Alfa_Curacion", "Alfa_Enciclopedia", "Alfa_Rutas", "Alfa_Guias", "Alfa_Inicio",
  "Alfa_Lya", "Alfa_Manada", "Alfa_Mazmorras", "Alfa_Mundo", "Alfa_Pesca", "Alfa_Recoleccion", "Alfa_Vista" }
local base = vivos()
print(string.format("BASE (Alfa + Alfa_Idioma + Alfa_Nucleo): %.1f MB vivos, %d marcos", base / 1024, #ALL_FRAMES()))
local filas, totalMs, totalVivo = {}, 0, 0
for _, n in ipairs(ORDEN) do
  if LOADED[n] then
    print("ya cargado: " .. n)
  else
    local antes = vivos()
    local marcos0 = #ALL_FRAMES()
    collectgarbage("stop")
    local m0, t0 = collectgarbage("count"), reloj()
    local ok = PY_LOAD_ADDON(n)
    local ms, kb = (reloj() - t0) * 1000, collectgarbage("count") - m0
    collectgarbage("restart")
    local vivo = vivos() - antes
    filas[#filas + 1] = { n, ms, kb, vivo, #ALL_FRAMES() - marcos0, ok }
    totalMs, totalVivo = totalMs + ms, totalVivo + vivo
  end
end
table.sort(filas, function(a, b) return a[2] > b[2] end)
print("== CARGAR cada módulo (leer + compilar + correr sus archivos; en el juego: la pantalla de carga)")
for _, f in ipairs(filas) do
  print(string.format("   MODULO %-18s %6.1f ms  %7.0f KB asignados  %6.0f KB vivos  %5d marcos%s",
    f[1], f[2], f[3], f[4], f[5], f[6] and "" or "  (NO CARGÓ)"))
end
print(string.format("   TOTAL módulos: %.1f ms, %.1f MB vivos (más la base %.1f MB)", totalMs, totalVivo / 1024, base / 1024))

-- 3) Entrar: PLAYER_LOGIN + PLAYER_ENTERING_WORLD (el cuadro 0, aún bajo la pantalla de carga).
for _, t in ipairs({ PERFIL_KB, PERFIL_T, PERFIL_N }) do for k in pairs(t) do t[k] = nil end end
if type(rawget(_G, "Alfa")) == "table" then Alfa.Hidden = function() return false end end
local t0 = reloj()
FIRE_EVENT("PLAYER_LOGIN")
FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
local cuadro0 = (reloj() - t0) * 1000
local porMod = {}
for k, v in pairs(PERFIL_T) do
  if not k:find("Base[/\\]Ciclo%.lua") and not k:find("Base[/\\]Eventos%.lua") and k ~= "reloj N.Reloj (todo)" then
    local m = moduloDe(k)
    porMod[m] = (porMod[m] or 0) + v
  end
end
for m, v in pairs(CONECTAR_T) do porMod[m] = (porMod[m] or 0) + v end
local l = {}
for m, v in pairs(porMod) do l[#l + 1] = { m, v } end
table.sort(l, function(a, b) return a[2] > b[2] end)
print(string.format("== ENTRAR (PLAYER_LOGIN + PLAYER_ENTERING_WORLD): %.1f ms en total", cuadro0))
for i = 1, math.min(20, #l) do
  print(string.format("   ENTRAR %-18s %6.2f ms  (al conectar %.2f ms, x%d)", l[i][1], l[i][2] * 1000,
    (CONECTAR_T[l[i][1]] or 0) * 1000, CONECTAR_N[l[i][1]] or 0))
end

-- 4) Los primeros 60 s (todos los relojes y tareas, de golpe como el banco): tiempo y basura por módulo.
local intro = rawget(_G, "AlfaIntro")
for _, t in ipairs({ PERFIL_KB, PERFIL_T, PERFIL_N }) do for k in pairs(t) do t[k] = nil end end
collectgarbage("stop")
local m1, t1 = collectgarbage("count"), reloj()
for _ = 1, 12 do RUN_TIMERS(5) if intro and intro.Hide then intro:Hide() end end
local ms60, kb60 = (reloj() - t1) * 1000, collectgarbage("count") - m1
collectgarbage("restart")
local tm, km = {}, {}
for k, v in pairs(PERFIL_T) do
  if k ~= "reloj N.Reloj (todo)" and not (k:find("^OnEvent ") and k:find("Base[/\\]Eventos%.lua:")) then
    local m = moduloDe(k)
    tm[m] = (tm[m] or 0) + v
    km[m] = (km[m] or 0) + (PERFIL_KB[k] or 0)
  end
end
l = {}
for m, v in pairs(tm) do l[#l + 1] = { m, v, km[m] or 0 } end
table.sort(l, function(a, b) return a[2] > b[2] end)
print(string.format("== PRIMEROS 60 s (relojes y tareas): %.1f ms, %.0f KB asignados", ms60, kb60))
for i = 1, math.min(20, #l) do
  print(string.format("   RELOJ %-22s %7.2f ms  %7.0f KB", l[i][1], l[i][2] * 1000, l[i][3]))
end
print(string.format("MEMORIA viva tras entrar y 60 s: %.1f MB", vivos() / 1024))
local pedidos = {}
for n in pairs(LOADED) do
  local ya = false
  for _, o in ipairs(ORDEN) do if o == n then ya = true end end
  if not ya and n ~= "Alfa" and n ~= "Alfa_Nucleo" and n ~= "Alfa_Idioma" then pedidos[#pedidos + 1] = n end
end
table.sort(pedidos)
print("paquetes a pedido que se cargaron: " .. table.concat(pedidos, ", "))
print("errors: " .. #ERRORS)
for i = 1, math.min(8, #ERRORS) do print("   " .. tostring(ERRORS[i]):sub(1, 300)) end
