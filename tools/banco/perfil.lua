-- Perfilador de Alfa (tools/perfil.py lo corre con BANCO_PERFIL=1).
--
-- Carga solo los addons que el juego carga al entrar (los LoadOnDemand
-- entran si Alfa los pide), entra al mundo y luego simula un rato de juego:
-- ráfagas de los eventos que más se repiten y cuadros de OnUpdate. Imprime
-- lo que más tarda en cada fase. Los tiempos son del banco (Lua 5.1 de lupa),
-- no del juego: sirven para comparar, no como milisegundos reales.
--
-- 1.3.9: el mapa del mundo empieza cerrado, como en el juego (el marco del
-- banco nace visible y hacía creer que el mapa estaba abierto al entrar: se
-- cargaba el Codex y corría el reloj de los barcos). Lo del mapa abierto se
-- mide aparte («MAPA ABIERTO»). Los manejadores que solo reparten (el
-- OnEvent del motor y el reloj de Alfa entero) no tapan a los de verdad en
-- las ráfagas. Al final, una línea RESUMEN que tools/perfil.py --veces junta.
local clock = PERFIL_RELOJ
collectgarbage("stop") -- la basura de cada manejador se ve completa
if WorldMapFrame and WorldMapFrame.Hide then WorldMapFrame:Hide() end
local RESUMEN = {}
-- Los que reparten a otros (su tiempo ya está en los de abajo).
-- 1.4.9: también el marco de N.Evento (Base\Eventos.lua): sus oyentes salen
-- cada uno como «oyente EVENTO archivo:línea» (tools/banco/api.lua).
local function repartidor(k)
  return k:find("Core\\Init.lua:595", 1, true) ~= nil or k == "reloj N.Reloj (todo)"
    or (k:find("^OnEvent ") ~= nil and k:find("Base[/\\]Eventos%.lua:") ~= nil)
end
-- 1.4.9: el costo de los oyentes de N.Evento sumado por módulo (la carpeta de
-- su archivo: Alfa_Rutas, Alfa_Nucleo, Alfa = el motor...).
local function porModulo(titulo, n)
  local suma, veces = {}, {}
  for k, t in pairs(PERFIL_T) do
    if k:find("^oyente ") then
      local m = k:match("^oyente %S+ ([%w_]+)[/\\]") or "?"
      suma[m] = (suma[m] or 0) + t
      veces[m] = (veces[m] or 0) + (PERFIL_N[k] or 0)
    end
  end
  local l = {}
  for m, t in pairs(suma) do l[#l + 1] = { m, t, veces[m] } end
  if #l == 0 then return end
  table.sort(l, function(a, b) return a[2] > b[2] end)
  print(("  -- oyentes de N.Evento por módulo (%s):"):format(titulo))
  for i = 1, math.min(n or 10, #l) do print(("  %8.2f ms  x%-5d %s"):format(l[i][2] * 1000, l[i][3], l[i][1])) end
end
local function limpiar() for k in pairs(PERFIL_KB) do PERFIL_KB[k] = nil end for k in pairs(PERFIL_T) do PERFIL_T[k] = nil end for k in pairs(PERFIL_N) do PERFIL_N[k] = nil end for k in pairs(PERFIL_EV) do PERFIL_EV[k] = nil end end
local function top(titulo, n, total)
  local l = {}
  for k, t in pairs(PERFIL_T) do l[#l + 1] = { k, t, PERFIL_N[k] } end
  table.sort(l, function(a, b) return a[2] > b[2] end)
  print(("== %s: %.1f ms en total"):format(titulo, (total or 0) * 1000))
  for i = 1, math.min(n, #l) do
    print(("  %8.2f ms  x%-5d %s"):format(l[i][2] * 1000, l[i][3], l[i][1]))
  end
  -- (1.7.9: lo mismo por memoria asignada; los que reparten a otros cuentan también la de abajo)
  local k = {}
  for c, kb in pairs(PERFIL_KB) do if kb > 0 then k[#k + 1] = { c, kb, PERFIL_N[c] or 0 } end end
  if #k == 0 then return end
  table.sort(k, function(a, b) return a[2] > b[2] end)
  print(("  -- por memoria asignada (%s):"):format(titulo))
  for i = 1, math.min(n, #k) do print(("  %8.0f KB  x%-5d %s"):format(k[i][2], k[i][3], k[i][1])) end
end
local function topEv(n)
  local l = {}
  for k, t in pairs(PERFIL_EV) do l[#l + 1] = { k, t } end
  table.sort(l, function(a, b) return a[2] > b[2] end)
  for i = 1, math.min(n, #l) do print(("  %8.2f ms  evento %s"):format(l[i][2] * 1000, l[i][1])) end
end

-- Cuántas guías tienen sus pasos leídos (las diferidas solo cuando se usan).
local function guiasLeidas(cuando)
  local G = Alfa and Alfa.Guides
  if not (G and G.List) then return end
  local n, leidas, quien = 0, 0, {}
  for _, h in ipairs(G.List()) do
    n = n + 1
    local g = G.Get(h.id)
    if g and rawget(g, "steps") ~= nil and rawget(g, "stepsSrc") ~= nil then leidas = leidas + 1; quien[#quien + 1] = h.id end
  end
  print(("  GUÍAS %s: %d registradas, %d diferidas con los pasos ya leídos%s"):format(cuando, n, leidas, #quien > 0 and (": " .. table.concat(quien, ", ", 1, math.min(#quien, 12))) or ""))
end
local function memoria() return collectgarbage and collectgarbage("count") or 0 end

-- 1. Carga de archivos (ya ocurrió antes de esta escena).
local porAddon, total = {}, 0
for _, c in ipairs(PERFIL_CARGA or {}) do porAddon[c[3]] = (porAddon[c[3]] or 0) + c[2]; total = total + c[2] end
local la = {}
for k, v in pairs(porAddon) do la[#la + 1] = { k, v } end
table.sort(la, function(a, b) return a[2] > b[2] end)
RESUMEN.carga_ms = total * 1000
print(("== CARGA de archivos: %.1f ms"):format(total * 1000))
for i = 1, math.min(15, #la) do print(("  %8.2f ms  %s"):format(la[i][2] * 1000, la[i][1])) end
table.sort(PERFIL_CARGA, function(a, b) return a[2] > b[2] end)
print("  -- archivos más lentos:")
for i = 1, math.min(15, #PERFIL_CARGA) do print(("  %8.2f ms  %s"):format(PERFIL_CARGA[i][2] * 1000, PERFIL_CARGA[i][1])) end

-- 2. Entrar al mundo.
limpiar()
local t0 = clock()
FIRE_EVENT("PLAYER_LOGIN")
FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
RUN_TIMERS(30)
RESUMEN.entrar_ms = (clock() - t0) * 1000
top("ENTRAR (PLAYER_LOGIN + ENTERING_WORLD + 30 relojes)", 25, clock() - t0)
topEv(8)
porModulo("al entrar", 12)
local cargados = {}
for k in pairs(LOADED) do cargados[#cargados + 1] = k end
table.sort(cargados)
print("  addons cargados después de entrar: " .. table.concat(cargados, ", "))
for _, p in ipairs(PERFIL_PIDIO or {}) do
  local traza = p[3]:gsub("\n%s*%[C%][^\n]*", ""):gsub("\n", "\n      ")
  print(("  LoadAddOn %s: %.1f ms%s"):format(p[1], p[2] * 1000, traza:sub(1, 900)))
end

guiasLeidas("al entrar")

-- Las tareas del reloj de Alfa (N.Cada), cada una por su clave.
local function envolverTareas()
  local R = AlfaNucleo and AlfaNucleo.Reloj
  for clave, t in pairs(R and R.lista or {}) do
    if not t._perfil then
      local fn, k = t.fn, "tarea " .. tostring(clave) .. " (cada " .. tostring(t.cada) .. " s)"
      t.fn = function(...) return PERFIL_MEDIR(k, fn, ...) end -- (1.5.7, H6: sin una tabla por llamada)
      t._perfil = true
    end
  end
end
envolverTareas()
-- 1.3.9: el reloj de Alfa al paso de verdad (cada tarea cuando le toca, no
-- todas en cada vuelta como RUN_TIMERS): un segundo por vuelta.
local function segundos(n)
  local R = AlfaNucleo and AlfaNucleo.Reloj
  BANCO_RELOJ_REAL = true
  for _ = 1, n do
    if R and R.marco then FIRE(R.marco, "OnUpdate", 1) end
    RUN_TIMERS(1) -- (adelanta NOW un segundo)
  end
  BANCO_RELOJ_REAL = nil
end
local function relojDe(titulo, n)
  envolverTareas()
  limpiar()
  local m0, t0 = collectgarbage("count"), clock()
  segundos(n)
  local dt, kb = clock() - t0, collectgarbage("count") - m0
  local l = {}
  for k, v in pairs(PERFIL_KB) do if k:find("^tarea") or k:find("^reloj Alfa") then l[#l + 1] = { k, v, PERFIL_T[k], PERFIL_N[k] } end end
  table.sort(l, function(a, b) return a[2] > b[2] end)
  print(("== %s: %.1f ms, basura %.0f KB"):format(titulo, dt * 1000, kb))
  for i = 1, math.min(12, #l) do print(("  %7.0f KB  %6.2f ms  x%-3d %s"):format(l[i][2], l[i][3] * 1000, l[i][4], l[i][1])) end
  return dt, kb
end
do
  local dt, kb = relojDe("RELOJ 60 s sin hacer nada (al paso real)", 60)
  RESUMEN.reloj_ms, RESUMEN.reloj_kb = dt * 1000, kb
  -- El mapa del mundo abierto un minuto (barcos, pines, rastros).
  if WorldMapFrame and WorldMapFrame.Show then
    WorldMapFrame:Show()
    dt, kb = relojDe("MAPA ABIERTO 60 s (al paso real)", 60)
    RESUMEN.mapa_ms, RESUMEN.mapa_kb = dt * 1000, kb
    WorldMapFrame:Hide()
  end
end

-- 3. Un rato de juego: ráfagas de eventos.
local RAFAGAS = {
  { "BAG_UPDATE_DELAYED" }, { "QUEST_LOG_UPDATE" }, { "UNIT_AURA", "player" },
  { "PLAYER_TARGET_CHANGED" }, { "UPDATE_MOUSEOVER_UNIT" }, { "UNIT_HEALTH", "target" },
  { "BAG_UPDATE", 0 }, { "UNIT_POWER_UPDATE", "player", "MANA" }, { "ZONE_CHANGED" },
  { "CHAT_MSG_ADDON", "ALFA", "x", "GUILD", "Otro-Reino" },
  -- 1.4.7 (O2): las que llegan a montones en grupo, en banda o al juntar botín.
  { "NAME_PLATE_UNIT_ADDED", "nameplate1" }, { "SPELL_UPDATE_COOLDOWN" },
  { "CHAT_MSG_LOOT", "Recibes botín: |cffffffff|Hitem:2589::::::::1:::::::::|h[Paño de lino]|h|r.", "", "", "", "Toxic" },
  { "GET_ITEM_INFO_RECEIVED", 2589, true },
  { "MODIFIER_STATE_CHANGED", fn = function(i) FIRE_EVENT("MODIFIER_STATE_CHANGED", "LSHIFT", i % 2) end },
  { "UNIT_SPELLCAST_SUCCEEDED", "party1", "Cast-3-1-1-1-133-0000000001", 133 },
  { "UNIT_AURA raid1..40", fn = function(i) FIRE_EVENT("UNIT_AURA", "raid" .. ((i - 1) % 40 + 1)) end },
}
local function disparar(r, i) if r.fn then r.fn(i) else FIRE_EVENT(unpack(r)) end end
for _, r in ipairs(RAFAGAS) do
  -- Uno antes, sin medir: el primero de la sesión hace trabajo de una sola vez.
  disparar(r, 1); RUN_TIMERS(5)
  limpiar()
  local m0, t = memoria(), clock()
  for i = 1, 100 do disparar(r, i) end
  RUN_TIMERS(5)
  local dt = clock() - t
  print(("== RÁFAGA x100 %-22s %8.2f ms  basura %.0f KB"):format(r[1], dt * 1000, memoria() - m0))
  RESUMEN.rafagas_ms = (RESUMEN.rafagas_ms or 0) + dt * 1000
  RESUMEN.rafagas_kb = (RESUMEN.rafagas_kb or 0) + memoria() - m0
  local l = {}
  for k, v in pairs(PERFIL_T) do if not repartidor(k) then l[#l + 1] = { k, v, PERFIL_N[k] } end end
  table.sort(l, function(a, b) return a[2] > b[2] end)
  for i = 1, math.min(4, #l) do print(("      %8.2f ms  x%-4d %6.0f KB  %s"):format(l[i][2] * 1000, l[i][3], PERFIL_KB[l[i][1]] or 0, l[i][1])) end
  local b = {}
  for k, v in pairs(PERFIL_KB) do if not repartidor(k) then b[#b + 1] = { k, v } end end
  table.sort(b, function(x, y) return x[2] > y[2] end)
  for i = 1, math.min(3, #b) do print(("      basura %6.0f KB  %s"):format(b[i][2], b[i][1])) end
end

-- 4. Cuadros: OnUpdate de todo lo visible, 300 cuadros (5 s a 60 fps).
limpiar()
local vivos = 0
local m0, t = memoria(), clock()
for _ = 1, 300 do
  vivos = 0
  for _, f in ipairs(ALL_FRAMES()) do
    if f._scripts and f._scripts.OnUpdate and f:IsVisible() then vivos = vivos + 1; FIRE(f, "OnUpdate", 1 / 60) end
  end
end
RESUMEN.cuadros_ms, RESUMEN.cuadros_kb = (clock() - t) * 1000, memoria() - m0
top(("CUADROS x300, %d OnUpdate vivos"):format(vivos), 15, clock() - t)
print(("  basura en 5 s de cuadros: %.0f KB"):format(memoria() - m0))
do
  local b = {}
  for k, v in pairs(PERFIL_KB) do if v > 1 then b[#b + 1] = { k, v } end end
  table.sort(b, function(x, y) return x[2] > y[2] end)
  for i = 1, math.min(5, #b) do print(("      basura %6.0f KB  %s"):format(b[i][2], b[i][1])) end
end

-- 1.4.8 (O3): una mazmorra (60 s en grupo de 5, 10 s de pelea cada 20) y una
-- banda de 40 (20 s peleando, cada segundo la vida y las auras de todos), con
-- el reloj de Alfa al paso real. Lo que más gasta, por tarea y por manejador.
local function conGrupo(tipo, n, fn)
  local viejos = { IsInInstance = IsInInstance, IsInGroup = IsInGroup, IsInRaid = IsInRaid,
    GetNumGroupMembers = GetNumGroupMembers, UnitExists = UnitExists, InCombatLockdown = InCombatLockdown }
  local pelea = false
  local prefijo = tipo == "raid" and "raid" or "party"
  IsInInstance = function() return true, tipo end
  IsInGroup = function() return true end
  IsInRaid = function() return tipo == "raid" end
  GetNumGroupMembers = function() return n end
  UnitExists = function(u)
    if u == "player" or u == "target" then return true end
    local k = type(u) == "string" and tonumber(u:match("^" .. prefijo .. "(%d+)$"))
    return k ~= nil and k <= n
  end
  InCombatLockdown = function() return pelea end
  FIRE_EVENT("GROUP_ROSTER_UPDATE")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  RUN_TIMERS(3)
  envolverTareas()
  limpiar()
  local R = AlfaNucleo and AlfaNucleo.Reloj
  local m0, t0 = memoria(), clock()
  BANCO_RELOJ_REAL = true
  local ok, e = pcall(fn, function(si)
    if si ~= pelea then pelea = si FIRE_EVENT(si and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED") end
  end, function()
    if R and R.marco then FIRE(R.marco, "OnUpdate", 1) end
    RUN_TIMERS(1)
  end, prefijo)
  BANCO_RELOJ_REAL = nil
  local dt, kb = clock() - t0, memoria() - m0
  if pelea then pelea = false FIRE_EVENT("PLAYER_REGEN_ENABLED") end
  for k, v in pairs(viejos) do _G[k] = v end
  FIRE_EVENT("GROUP_ROSTER_UPDATE")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  RUN_TIMERS(3)
  if not ok then print("  (la escena falló: " .. tostring(e) .. ")") end
  return dt, kb
end
-- 1.5.7 (H6): la mazmorra y la banda, con una cuenta ya configurada (como PRUEBA_ENTRAR de
-- comun.lua): sin la bienvenida abierta. Antes la mitad de la basura de la mazmorra (516 de
-- 960 KB) eran los relojes del asistente de la primera vez, que cerraba al pelear y volvía a abrir.
do
  local Bv = rawget(_G, "AlfaBienvenida")
  if type(Bv) == "table" and Bv.Pendiente then Bv.Pendiente = function() return false end end
  local bv = rawget(_G, "AlfaBienvenidaVentana")
  if bv and bv.Hide then bv:Hide() end
  RUN_TIMERS(3)
end
local function topDe(n)
  local l = {}
  for k, v in pairs(PERFIL_T) do if not repartidor(k) then l[#l + 1] = { k, v, PERFIL_N[k] } end end
  table.sort(l, function(a, b) return a[2] > b[2] end)
  for i = 1, math.min(n, #l) do print(("      %8.2f ms  x%-4d %6.0f KB  %s"):format(l[i][2] * 1000, l[i][3], PERFIL_KB[l[i][1]] or 0, l[i][1])) end
end
do
  local dt, kb = conGrupo("party", 5, function(pelear, segundo, u)
    for s = 1, 60 do
      local enPelea = (s % 20) >= 1 and (s % 20) <= 10
      pelear(enPelea)
      if enPelea then
        for k = 1, 4 do FIRE_EVENT("UNIT_HEALTH", u .. k) FIRE_EVENT("UNIT_AURA", u .. k) end
        FIRE_EVENT("UNIT_HEALTH", "target")
        FIRE_EVENT("NAME_PLATE_UNIT_ADDED", "nameplate" .. (s % 10 + 1))
        FIRE_EVENT("UNIT_SPELLCAST_SUCCEEDED", u .. (s % 4 + 1), "Cast-3-1-1-1-133-0000000001", 133)
      end
      segundo()
    end
  end)
  RESUMEN.mazmorra_ms, RESUMEN.mazmorra_kb = dt * 1000, kb
  print(("== MAZMORRA 60 s (grupo de 5, 10 s de pelea cada 20): %.1f ms, basura %.0f KB"):format(dt * 1000, kb))
  topDe(8)
  porModulo("mazmorra", 8)
  dt, kb = conGrupo("raid", 40, function(pelear, segundo, u)
    FIRE_EVENT("ENCOUNTER_START", 610, "Jefe", 9, 40)
    pelear(true)
    for s = 1, 20 do
      for k = 1, 40 do FIRE_EVENT("UNIT_HEALTH", u .. k) FIRE_EVENT("UNIT_AURA", u .. k) end
      FIRE_EVENT("UNIT_SPELLCAST_SUCCEEDED", u .. (s % 40 + 1), "Cast-3-1-1-1-133-0000000001", 133)
      segundo()
    end
    pelear(false)
    FIRE_EVENT("ENCOUNTER_END", 610, "Jefe", 9, 40, 1)
    segundo()
  end)
  RESUMEN.banda_ms, RESUMEN.banda_kb = dt * 1000, kb
  print(("== BANDA 40 (20 s peleando, vida y auras de los 40 cada segundo): %.1f ms, basura %.0f KB"):format(dt * 1000, kb))
  topDe(8)
  porModulo("banda", 8)
end

-- 1.4.8 (O4): el globo de un objeto abierto 5 s. El juego lo vuelve a armar
-- cada tanto (aquí cada 0,2 s: 25 veces) y en cada una corren los ganchos de
-- objeto de los módulos (N.LineasObjeto). tools/prueba.py tiene su tope.
do
  local B = AlfaBase
  local tip = GameTooltip
  if B and B.AlGloboObjeto and tip then
    limpiar()
    local lineas, veces = 0, 0
    local enlace = "|cffffffff|Hitem:2589::::::::23:::::::::|h[Paño de lino]|h|r"
    local viejoGet = tip.GetItem
    tip.GetItem = function() return "Paño de lino", enlace, 2589 end
    if tip.SetOwner then tip:SetOwner(UIParent, "ANCHOR_NONE") end
    tip:Show()
    local m0, t0 = memoria(), clock()
    for f = 1, 300 do
      if f % 12 == 1 then
        if tip.ClearLines then tip:ClearLines() end
        FIRE(tip, "OnTooltipCleared")
        lineas = lineas + (B.AlGloboObjeto(tip, { id = 2589 }) or 0)
        veces = veces + 1
      end
      FIRE(tip, "OnUpdate", 1 / 60)
    end
    local dt, kb = clock() - t0, memoria() - m0
    tip:Hide()
    tip.GetItem = viejoGet
    RESUMEN.globo_ms, RESUMEN.globo_kb = dt * 1000, kb
    print(("== GLOBO DE OBJETO 5 s (%d veces, %d líneas de Alfa): %.2f ms, basura %.0f KB"):format(veces, lineas, dt * 1000, kb))
    topDe(6)
  end
end

-- 5. Combate: entrar, 50 golpes de eventos, salir.
limpiar()
t = clock()
FIRE_EVENT("PLAYER_REGEN_DISABLED")
for _ = 1, 50 do
  FIRE_EVENT("UNIT_HEALTH", "target"); FIRE_EVENT("UNIT_AURA", "player"); FIRE_EVENT("UNIT_POWER_UPDATE", "player", "MANA")
end
FIRE_EVENT("PLAYER_REGEN_ENABLED")
RUN_TIMERS(10)
RESUMEN.combate_ms = (clock() - t) * 1000
top("COMBATE (entrar, 50 golpes, salir)", 12, clock() - t)
guiasLeidas("al final")
print(("MEMORIA Lua al final: %.1f MB"):format(memoria() / 1024))
-- 1.3.9: lo que sigue vivo después de recoger la basura (sin lo que ya se
-- soltó), y una línea con todo para tools/perfil.py --veces.
collectgarbage("restart"); collectgarbage("collect"); collectgarbage("collect")
RESUMEN.viva_mb = memoria() / 1024
print(("MEMORIA viva (tras recoger la basura): %.1f MB"):format(RESUMEN.viva_mb))
local partes = {}
for _, k in ipairs({ "carga_ms", "entrar_ms", "reloj_ms", "reloj_kb", "mapa_ms", "mapa_kb", "rafagas_ms", "rafagas_kb", "cuadros_ms", "cuadros_kb", "combate_ms", "mazmorra_ms", "mazmorra_kb", "banda_ms", "banda_kb", "globo_ms", "viva_mb" }) do
  if RESUMEN[k] then partes[#partes + 1] = ("%s=%.1f"):format(k, RESUMEN[k]) end
end
print("RESUMEN " .. table.concat(partes, " "))
