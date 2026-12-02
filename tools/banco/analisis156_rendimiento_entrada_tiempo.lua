-- Análisis 1.5.6 (rendimiento): los primeros 30 s después de entrar, cuadro por cuadro.
-- banco: BANCO_FIEL=1
-- banco: BANCO_PERFIL=1
--
-- El banco corre los temporizadores todos de una vez (RUN_TIMERS no mira su espera) y el reloj de
-- Alfa también: «entrar 395 ms» (paridad_carga.lua) junta lo del primer cuadro con lo que el juego
-- hace a los 10 minutos (podar los precios de la subasta, por ejemplo). Aquí los temporizadores
-- esperan su hora (C_Timer propio de la escena) y el reloj de Alfa va al paso del juego
-- (BANCO_RELOJ_REAL), a 60 cuadros por segundo, con la recolección de basura encendida como en el
-- juego. Lo que cuenta es lo que Alfa hace en cada cuadro (la suma de sus manejadores).
--   ENTRADA_SEG=30 (por omisión) · ENTRADA_FPS=60
local reloj = PERFIL_RELOJ
local SEG = tonumber(os.getenv("ENTRADA_SEG") or "") or 30
local FPS = tonumber(os.getenv("ENTRADA_FPS") or "") or 60
local DT = 1 / FPS

-- Temporizadores que esperan su hora.
local cola = {}
local function poner(t) cola[#cola + 1] = t end
C_Timer.After = function(s, fn) poner({ due = NOW + math.max(0, tonumber(s) or 0), fn = fn }) end
C_Timer.NewTimer = function(s, fn)
  local t = { due = NOW + math.max(0, tonumber(s) or 0), fn = fn }
  t.Cancel = function(self) self.cancelled = true end
  t.IsCancelled = function(self) return self.cancelled end
  poner(t) return t
end
C_Timer.NewTicker = function(s, fn, veces)
  local t = { due = NOW + math.max(0.001, tonumber(s) or 0), fn = fn, cada = math.max(0.001, tonumber(s) or 0), veces = veces }
  t.Cancel = function(self) self.cancelled = true end
  t.IsCancelled = function(self) return self.cancelled end
  poner(t) return t
end
BANCO_RELOJ_REAL = true

-- Lo que Alfa gasta en el cuadro: la suma de sus manejadores (sin los que solo reparten).
local cuadroMs, cuadroQuien = 0, {}
do
  local sumar0 = PERFIL_SUMAR
  PERFIL_SUMAR = function(clave, dt, m0)
    sumar0(clave, dt, m0)
    if clave == "reloj N.Reloj (todo)" or (clave:find("^OnEvent ") and clave:find("Base[/\\]Eventos%.lua:")) then return end
    cuadroMs = cuadroMs + dt
    cuadroQuien[clave] = (cuadroQuien[clave] or 0) + dt
  end
end
local function correrTimers()
  local hay = false
  local lista = cola
  cola = {}
  for _, t in ipairs(lista) do
    if t.cancelled then
    elseif t.due <= NOW + 1e-9 then
      local m0, t0 = PERFIL_MARCA(), reloj()
      local ok, e = pcall(t.fn, t)
      PERFIL_SUMAR("reloj " .. PERFIL_CLAVE(t.fn), reloj() - t0, m0)
      if not ok then NOTE("timer", e) end
      if t.cada and not t.cancelled then
        t.veces = t.veces and t.veces - 1
        if not t.veces or t.veces > 0 then t.due = NOW + t.cada cola[#cola + 1] = t end
      end
      hay = true
    else
      cola[#cola + 1] = t
    end
  end
  return hay
end

if type(rawget(_G, "Alfa")) == "table" then Alfa.Hidden = function() return false end end
if WorldMapFrame and WorldMapFrame.Hide then WorldMapFrame:Hide() end
local N = AlfaNucleo
local cuadros = {}
local function cuadro(n, fn)
  cuadroMs = 0
  for k in pairs(cuadroQuien) do cuadroQuien[k] = nil end
  if fn then fn() end
  for _ = 1, 3 do if not correrTimers() then break end end -- (lo de 0 s corre en el mismo cuadro)
  for _, f in ipairs(ALL_FRAMES()) do
    local s, h = rawget(f, "_scripts"), rawget(f, "_hooks")
    if ((s and s.OnUpdate) or (h and h.OnUpdate)) and f:IsVisible() then FIRE(f, "OnUpdate", DT) end
  end
  local top = {}
  for k, v in pairs(cuadroQuien) do top[#top + 1] = { k, v } end
  table.sort(top, function(a, b) return a[2] > b[2] end)
  cuadros[n] = { ms = cuadroMs * 1000, t = NOW, top = top }
end

collectgarbage("collect")
local m0 = collectgarbage("count")
local t0 = NOW
cuadro(0, function()
  FIRE_EVENT("PLAYER_LOGIN")
  local B = rawget(_G, "AlfaBienvenida")
  N.Datos("bienvenida").respondio = B and B.VERSION or 99
  N.Datos("bienvenida").versionVista = B and B.VersionAlfa and B.VersionAlfa() or "9.9.9"
  -- ENTRADA_NOVEDADES=1: la primera entrada después de actualizar (las notas de la versión y la intro)
  if os.getenv("ENTRADA_NOVEDADES") == "1" then N.Datos("bienvenida").versionVista = "1.5.4" N.Datos("bienvenida").introDia = nil end
  FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
end)
local antes = {}
for n in pairs(LOADED) do antes[n] = true end
for i = 1, SEG * FPS do
  NOW = NOW + DT
  cuadro(i)
end
print(string.format("ENTRADA %d s a %d cuadros/s (con la basura recogida como en el juego): memoria %.1f MB -> %.1f MB",
  SEG, FPS, m0 / 1024, collectgarbage("count") / 1024))
local c0 = cuadros[0]
print(string.format("CUADRO 0 (PLAYER_LOGIN + PLAYER_ENTERING_WORLD): %.1f ms", c0.ms))
for i = 1, math.min(6, #c0.top) do print(string.format("     %6.1f ms  %s", c0.top[i][2] * 1000, c0.top[i][1])) end
-- Por segundo: lo gastado, el peor cuadro y cuántos pasan de 8 / 16 ms.
local total = 0
for s = 1, SEG do
  local suma, peor, n8, n16, quien = 0, 0, 0, 0, nil
  for i = (s - 1) * FPS + 1, s * FPS do
    local c = cuadros[i]
    if c then
      suma = suma + c.ms
      if c.ms > peor then peor = c.ms quien = c.top[1] and c.top[1][1] end
      if c.ms >= 8 then n8 = n8 + 1 end
      if c.ms >= 16 then n16 = n16 + 1 end
    end
  end
  total = total + suma
  print(string.format("SEG %2d  Alfa %6.1f ms  peor cuadro %5.1f ms  (>=8 ms: %2d, >=16 ms: %2d)  %s", s, suma, peor, n8, n16, tostring(quien or "")))
end
print(string.format("TOTAL de los %d s: %.0f ms de Alfa (más el cuadro 0: %.0f ms)", SEG, total, c0.ms))
-- Los 12 peores cuadros, con quién.
local orden = {}
for i = 1, SEG * FPS do orden[#orden + 1] = i end
table.sort(orden, function(a, b) return cuadros[a].ms > cuadros[b].ms end)
print("PEORES CUADROS:")
for k = 1, 12 do
  local c = cuadros[orden[k]]
  local partes = {}
  for j = 1, math.min(3, #c.top) do partes[#partes + 1] = string.format("%.1f %s", c.top[j][2] * 1000, c.top[j][1]) end
  print(string.format("   a los %5.2f s: %5.1f ms  <- %s", c.t - t0, c.ms, table.concat(partes, " | ")))
end
local l = {}
for n in pairs(LOADED) do if not antes[n] then l[#l + 1] = n end end
print("paquetes cargados después del cuadro 0: " .. table.concat(l, ", "))
-- Cuándo se ve la intro del lobo (su OnUpdate corre) y qué cuadros largos caen mientras.
do
  local desde, hasta
  for i = 1, SEG * FPS do
    for _, x in ipairs(cuadros[i].top) do
      if x[1]:find("Intro%.lua") then desde = desde or i hasta = i end
    end
  end
  if desde then
    local largos = 0
    for i = desde, hasta do if cuadros[i].ms >= 8 then largos = largos + 1 end end
    print(string.format("INTRO a la vista de %.2f s a %.2f s; cuadros de 8 ms o más mientras: %d", cuadros[desde].t - t0, cuadros[hasta].t - t0, largos))
  else
    print("INTRO: no salió")
  end
end
print(string.format("temporizadores aún esperando: %d", #cola))
print("errors: " .. #ERRORS)
for i = 1, math.min(5, #ERRORS) do print("   " .. tostring(ERRORS[i]):sub(1, 300)) end
