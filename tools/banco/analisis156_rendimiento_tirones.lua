-- Análisis 1.5.6 (rendimiento): los TIRONES, no solo los totales.
-- banco: BANCO_FIEL=1
-- banco: BANCO_PERFIL=1
--
-- Las escenas de siempre (perfil.lua, paridad_carga.lua) suman el tiempo por manejador. Lo que el
-- jugador siente es la llamada sola más larga: un cuadro a 60 fps son 16,7 ms; una llamada de más
-- de 8 ms ya se nota como saltito, una de más de 33 ms como tirón. Aquí, en cada fase, la llamada
-- más larga de cada manejador (evento, reloj, OnUpdate, oyente de N.Evento) y cuántas pasan de
-- 8/16/33 ms, con el juego fiel (los presupuestos por cuadro usan el reloj de verdad).
-- Fases: entrar · pantalla de carga (cambiar de zona) · abrir cada ventana la primera vez ·
-- índices de los datos pedidos de una vez · jefe de banda vencido y botín en banda de 40.
-- Correr: ALFA_DIST=dist156-rendimiento python -I tools/escena.py analisis156_rendimiento_tirones.lua
local clock = os.clock
local MAX, KBMAX, LISTA = {}, {}, {}
local fase = "antes"
do
  local sumar0 = PERFIL_SUMAR
  PERFIL_SUMAR = function(clave, dt, m0)
    sumar0(clave, dt, m0)
    if clave == "reloj N.Reloj (todo)" or (clave:find("^OnEvent ") and clave:find("Base[/\\]Eventos%.lua:")) then return end
    local k = fase .. "|" .. clave
    if dt > (MAX[k] or 0) then MAX[k] = dt KBMAX[k] = m0 and (collectgarbage("count") - m0) or 0 end
    if dt >= 0.004 then LISTA[#LISTA + 1] = { fase, clave, dt, m0 and (collectgarbage("count") - m0) or 0 } end
  end
end
local function hastaQuieto() for _ = 1, 40 do RUN_TIMERS(5) TIEMPO_CORTO(0.3) end end
local function informe(nombre, ms, kb)
  local l = {}
  for k, dt in pairs(MAX) do
    local f, c = k:match("^(.-)|(.*)$")
    if f == nombre then l[#l + 1] = { c, dt, KBMAX[k] } end
  end
  table.sort(l, function(a, b) return a[2] > b[2] end)
  local n8, n16, n33 = 0, 0, 0
  for _, x in ipairs(LISTA) do
    if x[1] == nombre then
      if x[3] >= 0.008 then n8 = n8 + 1 end
      if x[3] >= 0.016 then n16 = n16 + 1 end
      if x[3] >= 0.033 then n33 = n33 + 1 end
    end
  end
  print(string.format("== FASE %s: %.0f ms en total, %.0f KB asignados; llamadas >=8 ms: %d, >=16 ms: %d, >=33 ms: %d",
    nombre, ms or 0, kb or 0, n8, n16, n33))
  for i = 1, math.min(10, #l) do
    print(string.format("   TIRON %-12s %7.1f ms %8.0f KB  %s", nombre, l[i][2] * 1000, l[i][3] or 0, l[i][1]))
  end
end
local function medir(nombre, fn, sinQuieto)
  fase = nombre
  collectgarbage("collect")
  collectgarbage("stop")
  local m0, t0 = collectgarbage("count"), clock()
  local ok, e = pcall(fn)
  local clic = (clock() - t0) * 1000
  local kbClic = collectgarbage("count") - m0
  if not sinQuieto then hastaQuieto() end
  local ms, kb = (clock() - t0) * 1000, collectgarbage("count") - m0
  collectgarbage("restart")
  if not ok then print("   (la fase falló: " .. tostring(e):sub(1, 300) .. ")") end
  print(string.format("CLIC %-14s %7.1f ms %8.0f KB (la llamada misma)", nombre, clic, kbClic))
  informe(nombre, ms, kb)
  fase = "entre"
  return ms, kb
end
local function cargados() local t = {} for n in pairs(LOADED) do t[n] = true end return t end
local function nuevos(antes) local l = {} for n in pairs(LOADED) do if not antes[n] then l[#l + 1] = n end end table.sort(l) return table.concat(l, ", ") end

if type(rawget(_G, "Alfa")) == "table" then Alfa.Hidden = function() return false end end
if WorldMapFrame and WorldMapFrame.Hide then WorldMapFrame:Hide() end
local N = AlfaNucleo

-- 1. Entrar (como paridad_carga.lua: con la guía que Alfa elige, sin bienvenida pendiente).
do
  local antes = cargados()
  medir("entrar", function()
    FIRE_EVENT("PLAYER_LOGIN")
    local B = rawget(_G, "AlfaBienvenida")
    N.Datos("bienvenida").respondio = B and B.VERSION or 99
    N.Datos("bienvenida").versionVista = B and B.VersionAlfa and B.VersionAlfa() or "9.9.9"
    FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
    if B then B.Pendiente = function() return false end end
    if N.Entrando then N.Entrando = function() return false end end
  end)
  print("   paquetes al entrar: " .. nuevos(antes))
  local intro = rawget(_G, "AlfaIntro")
  if intro and intro.Hide then intro:Hide() end
end

-- 1b. La base: 40 vueltas sin hacer nada (lo que cuesta «hasta quieto» por sí solo: la flecha,
-- el reloj de Alfa, los OnUpdate). Las fases de abajo se leen restando esto.
medir("quieto", function() end)

-- 2. La pantalla de carga: cambiar de zona (piedra, portal, entrar a una mazmorra y salir).
do
  local antes = cargados()
  medir("zona", function()
    FIRE_EVENT("LOADING_SCREEN_ENABLED")
    FIRE_EVENT("PLAYER_LEAVING_WORLD")
    FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
    FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
    FIRE_EVENT("LOADING_SCREEN_DISABLED")
  end)
  print("   paquetes al cambiar de zona: " .. nuevos(antes))
end

-- 3. Abrir cada ventana la primera vez (el clic y lo que sigue en los cuadros siguientes).
local function cerrarTodo()
  local o = Alfa and Alfa.UI and Alfa.UI.Options and Alfa.UI.Options.frame
  if o and o.Hide then o:Hide() end
  for _, n in ipairs({ "AlfaEnciclopediaVentana", "AlfaMundoVentana", "AlfaBolsasVentana", "AlfaFichaVentana" }) do
    local w = rawget(_G, n)
    if w and w.Hide then w:Hide() end
  end
  if AlfaMundo and AlfaMundo.Cerrar then pcall(AlfaMundo.Cerrar) end
  RUN_TIMERS(3)
end
local VENTANAS = {
  { "hoy", function() Alfa.Fire("SHOW_OPTIONS", "inicio") end },
  { "rutas", function() Alfa.Fire("SHOW_OPTIONS", "rutas") end },
  { "mapaAlfa", function() SlashCmdList.ALFA("mapa") end },
  { "enciclopedia", function() SlashCmdList.ALFA("enciclopedia") end },
  { "bolsas", function() SlashCmdList.ALFA("bolsas") end },
  { "ficha", function() SlashCmdList.ALFA("ficha") end },
  { "manada", function() Alfa.Fire("SHOW_OPTIONS", "manada") end },
  { "planes", function() Alfa.Fire("SHOW_OPTIONS", "planes") end },
}
for _, v in ipairs(VENTANAS) do
  local antes = cargados()
  medir("abrir:" .. v[1], v[2])
  local l = nuevos(antes)
  if l ~= "" then print("   paquetes al abrir " .. v[1] .. ": " .. l) end
  cerrarTodo()
end

-- 4. Los índices al revés de los datos de Alfa pedidos de una vez (AD.Pnj de quien necesita la
-- respuesta ya: Rutas/Indice.lua, Nivel.lua, Plan.lua). En el juego: una sola llamada en un cuadro.
do
  local AD = rawget(_G, "AlfaDatos")
  if AD and AD.IndicesListos then
    print("   índices ya armados antes de la fase 4: " .. tostring(AD.IndicesListos()))
    if not AD.IndicesListos() then
      local id
      if AD.Cada then AD.Cada("pnj", function(x) if #(AD.Mundo(x) or {}) > 0 then id = x return true end end) end
      id = id or 3143
      medir("indicesDeUnaVez", function() AD.Pnj(id) end, true)
    end
  end
end

-- 5. Banda de 40: jefe vencido y botín (ENCOUNTER_END, 40 avisos de botín, bolsas).
do
  local viejos = { IsInInstance = IsInInstance, IsInGroup = IsInGroup, IsInRaid = IsInRaid,
    GetNumGroupMembers = GetNumGroupMembers, UnitExists = UnitExists, InCombatLockdown = InCombatLockdown }
  local pelea = false
  IsInInstance = function() return true, "raid" end
  IsInGroup = function() return true end
  IsInRaid = function() return true end
  GetNumGroupMembers = function() return 40 end
  UnitExists = function(u)
    if u == "player" or u == "target" then return true end
    local k = type(u) == "string" and tonumber(u:match("^raid(%d+)$"))
    return k ~= nil and k <= 40
  end
  InCombatLockdown = function() return pelea end
  FIRE_EVENT("GROUP_ROSTER_UPDATE")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  hastaQuieto()
  medir("banda:pelea", function()
    FIRE_EVENT("ENCOUNTER_START", 610, "Jefe", 9, 40)
    pelea = true
    FIRE_EVENT("PLAYER_REGEN_DISABLED")
    for s = 1, 10 do
      for k = 1, 40 do FIRE_EVENT("UNIT_HEALTH", "raid" .. k) FIRE_EVENT("UNIT_AURA", "raid" .. k) end
      RUN_TIMERS(1)
    end
  end, true)
  medir("banda:vencer", function()
    FIRE_EVENT("ENCOUNTER_END", 610, "Jefe", 9, 40, 1)
    FIRE_EVENT("BOSS_KILL", 610, "Jefe")
    pelea = false
    FIRE_EVENT("PLAYER_REGEN_ENABLED")
  end)
  medir("banda:botin", function()
    FIRE_EVENT("LOOT_READY", false)
    FIRE_EVENT("LOOT_OPENED", false)
    for k = 1, 40 do
      FIRE_EVENT("CHAT_MSG_LOOT", "Raid" .. k .. " recibe botín: |cffa335ee|Hitem:" .. (16800 + k) .. "::::::::60:::::::::|h[Objeto]|h|r.", "", "", "", "Raid" .. k)
    end
    FIRE_EVENT("LOOT_CLOSED")
    for b = 0, 4 do FIRE_EVENT("BAG_UPDATE", b) end
    FIRE_EVENT("BAG_UPDATE_DELAYED")
  end)
  for k, v in pairs(viejos) do _G[k] = v end
end

-- 6. Lista de las llamadas largas (>= 8 ms) en orden, para ver qué se junta en un mismo momento.
print("== LLAMADAS DE 8 ms O MÁS (fase, ms, KB, manejador)")
local n = 0
for _, x in ipairs(LISTA) do
  if x[3] >= 0.008 then
    n = n + 1
    if n <= 40 then print(string.format("   LARGA %-18s %6.1f ms %7.0f KB  %s", x[1], x[3] * 1000, x[4], x[2])) end
  end
end
print(string.format("MEMORIA viva al final: %.1f MB", (function() collectgarbage("collect") collectgarbage("collect") return collectgarbage("count") / 1024 end)()))
print("errors: " .. #ERRORS)
for i = 1, math.min(8, #ERRORS) do print("   " .. tostring(ERRORS[i]):sub(1, 300)) end
