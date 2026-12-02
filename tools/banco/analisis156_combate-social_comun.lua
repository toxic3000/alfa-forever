-- Análisis 1.5.6 (combate, grupo y lo social): lo que comparten sus escenas de medición.
-- Solo mide; no arregla nada. Cada escena lo carga al empezar:
--   local f = io.open("tools/banco/analisis156_combate-social_comun.lua", "rb") assert(loadstring(f:read("*a"), "@an156_comun.lua"))() f:close()
--
-- Encima de serie150_comun.lua (S.avisos, S.enviados, S.chat, S.Combate, S.bloqueos):
--   AN.RelojFiel()        C_Timer respeta sus segundos (el banco los corre todos al instante)
--   AN.Seg(n, cada)       pasa n segundos de juego, de 1 en 1: el reloj de Alfa, los C_Timer
--                         vencidos y los OnUpdate de lo que se ve; cada(seg) corre en cada segundo
--   AN.Contar()           desde ahora se anotan: globos de Lya, anuncios, avisos, sonidos y chat
--   AN.lya / AN.anuncios / AN.avisos / AN.sonidos   { t, texto, de } (t = segundos de juego)
--   AN.Reporte(titulo, desde)  imprime cuántos de cada cosa salieron desde `desde`
--   AN.Medir(tabla, campo, nombre)   envuelve una función y suma su tiempo (os.clock) y veces
--   AN.Tiempos()          { nombre = { ms, n, kb } }
local f = io.open("tools/banco/serie150_comun.lua", "rb") assert(loadstring(f:read("*a"), "@serie150_comun.lua"))() f:close()
local S = SERIE
AN = AN or {}
local A = AN
A.lya, A.anuncios, A.avisos, A.sonidos, A.chatT = {}, {}, {}, {}, {}
A.t0 = NOW or 0

local function quien()
  local tr = debug.traceback("", 3)
  for l in tr:gmatch("[^\n]+") do
    local m = l:match("(Alfa[%w_]*)[/\\]")
    if m and not l:find("an156_comun", 1, true) and not l:find("Base[/\\]Varios") and not l:find("Momentos%.lua") then
      local arch = l:match("Alfa[%w_]*[/\\]([%w_/\\]+%.lua:%d+)") or ""
      return m .. " " .. arch
    end
  end
  return "?"
end
A.Quien = quien
local function ahora() return (NOW or 0) - A.t0 end
A.Ahora = ahora

---------------------------------------------------------------------------
-- El reloj fiel: C_Timer.After(s) corre a los s segundos (no en la siguiente vuelta)
---------------------------------------------------------------------------
local cola = {}
function A.RelojFiel()
  RUN_TIMERS(3) -- lo que ya esperaba en el banco, antes de cambiar de reloj
  BANCO_RELOJ_REAL = true
  local function agendar(s, fn, t)
    t = t or {}
    t.fn, t.due = fn, (NOW or 0) + math.max(0, tonumber(s) or 0)
    cola[#cola + 1] = t
    return t
  end
  C_Timer.After = function(s, fn) agendar(s, fn) end
  C_Timer.NewTimer = function(s, fn)
    local t = {}
    t.Cancel = function(self) self.cancelled = true end
    t.IsCancelled = function(self) return self.cancelled end
    return agendar(s, fn, t)
  end
  C_Timer.NewTicker = function(s, fn, n)
    local t = { cada = math.max(0.01, tonumber(s) or 1), quedan = n }
    t.Cancel = function(self) self.cancelled = true end
    t.IsCancelled = function(self) return self.cancelled end
    return agendar(s, fn, t)
  end
end
local function vencidos()
  for _ = 1, 50 do
    local hay = false
    local lista = cola
    cola = {}
    for _, t in ipairs(lista) do
      if t.cancelled then
      elseif t.due <= (NOW or 0) then
        hay = true
        local ok, e = pcall(t.fn, t)
        if not ok then BANCO_ERROR("timer", e) end
        if t.cada and not t.cancelled and (not t.quedan or t.quedan > 1) then
          if t.quedan then t.quedan = t.quedan - 1 end
          t.due = t.due + t.cada
          cola[#cola + 1] = t
        end
      else
        cola[#cola + 1] = t
      end
    end
    if not hay then return end
  end
end
A.Vencidos = vencidos

local conUpdate, revisado = {}, -999
local function marcosVivos()
  if (NOW or 0) - revisado < 5 then return conUpdate end
  revisado = NOW or 0
  conUpdate = {}
  for _, fr in ipairs(ALL_FRAMES()) do
    local s, h = rawget(fr, "_scripts"), rawget(fr, "_hooks")
    if (s and s.OnUpdate) or (h and h.OnUpdate) then conUpdate[#conUpdate + 1] = fr end
  end
  return conUpdate
end

-- Pasa n segundos de juego, de `paso` en `paso` (1 s de fábrica).
function A.Seg(n, cada, paso)
  paso = paso or 1
  local N = AlfaNucleo
  local R = N and N.Reloj
  local pasos = math.floor((n or 1) / paso + 0.5)
  for _ = 1, pasos do
    NOW = (NOW or 0) + paso
    vencidos()
    if R and R.marco then FIRE(R.marco, "OnUpdate", paso) end
    for _, fr in ipairs(marcosVivos()) do
      if fr ~= (R and R.marco) and fr:IsVisible() then FIRE(fr, "OnUpdate", paso) end
    end
    if cada then cada(ahora()) end
  end
end

---------------------------------------------------------------------------
-- Lo que ve y oye el jugador
---------------------------------------------------------------------------
local contando = false
function A.Contar()
  if contando then return end
  contando = true
  local N = AlfaNucleo
  local K = N.Kit
  -- Lya: cada globo que de veras sale
  local Ly = NS_OF and NS_OF("Alfa_Lya")
  if Ly and Ly.UI and Ly.UI.Hablar then
    local h0 = Ly.UI.Hablar
    Ly.UI.Hablar = function(c, ...)
      local tx = type(c) == "table" and c.texto or c
      A.lya[#A.lya + 1] = { t = ahora(), texto = S.Limpio(tx), id = type(c) == "table" and c.id or nil, de = quien() }
      return h0(c, ...)
    end
  end
  -- Anuncios (los grandes del centro)
  if K.Anuncio then
    local a0 = K.Anuncio
    K.Anuncio = function(o, ...)
      local r = a0(o, ...)
      if r and type(o) == "table" then A.anuncios[#A.anuncios + 1] = { t = ahora(), texto = S.Limpio(o.titulo) .. " | " .. S.Limpio(o.texto), de = quien() } end
      return r
    end
  end
  if K.AnuncioChico then
    local a0 = K.AnuncioChico
    K.AnuncioChico = function(o, ...)
      local r = a0(o, ...)
      if r and type(o) == "table" then A.anuncios[#A.anuncios + 1] = { t = ahora(), texto = "(chico) " .. S.Limpio(o.titulo or o.texto), de = quien() } end
      return r
    end
  end
  -- Avisos (las tarjetas; con Lya a la vista, muchos salen en su globo y cuentan allá)
  S.Escuchar()
  local av0 = K.Aviso
  K.Aviso = function(o, ...)
    local r = av0(o, ...)
    if r then
      local t = type(o) == "table" and o or { texto = o }
      A.avisos[#A.avisos + 1] = { t = ahora(), texto = S.Limpio(t.titulo) .. " | " .. S.Limpio(t.texto), de = quien(), porLya = r == true and false or tostring(r) }
    end
    return r
  end
  -- Sonidos de Alfa
  local function sonar(nombre, f0)
    return function(s, ...)
      if S.DeAlfa() then A.sonidos[#A.sonidos + 1] = { t = ahora(), texto = nombre .. " " .. tostring(s), de = quien() } end
      if f0 then return f0(s, ...) end
    end
  end
  PlaySound = sonar("PlaySound", rawget(_G, "PlaySound"))
  PlaySoundFile = sonar("PlaySoundFile", rawget(_G, "PlaySoundFile"))
end

local function porDe(lista, desde, hasta)
  local c, n = {}, 0
  for _, x in ipairs(lista) do
    if x.t >= (desde or -1e9) and x.t <= (hasta or 1e18) then
      n = n + 1
      local k = (x.de or "?"):gsub(":%d+$", "")
      c[k] = (c[k] or 0) + 1
    end
  end
  local l = {}
  for k, v in pairs(c) do l[#l + 1] = { k, v } end
  table.sort(l, function(a, b) return a[2] > b[2] end)
  return n, l
end
A.PorDe = porDe

function A.Reporte(titulo, desde, hasta, detalle)
  print(("   == %s (de %d s a %d s de juego)"):format(titulo, desde or 0, hasta or ahora()))
  for _, par in ipairs({ { "globos de Lya", A.lya }, { "anuncios", A.anuncios }, { "avisos", A.avisos }, { "sonidos", A.sonidos } }) do
    local n, l = porDe(par[2], desde, hasta)
    local partes = {}
    for i = 1, math.min(6, #l) do partes[#partes + 1] = l[i][1] .. " x" .. l[i][2] end
    print(("      %-14s %3d   %s"):format(par[1], n, table.concat(partes, ", ")))
    if detalle and n > 0 then
      for _, x in ipairs(par[2]) do
        if x.t >= (desde or -1e9) and x.t <= (hasta or 1e18) then print(("         %5d s  %s  «%s»"):format(x.t, x.de or "?", tostring(x.texto):sub(1, 110))) end
      end
    end
  end
end

---------------------------------------------------------------------------
-- Tiempos de funciones
---------------------------------------------------------------------------
local tiempos = {}
function A.Medir(t, campo, nombre)
  local f0 = t and t[campo]
  if type(f0) ~= "function" then print("   (no hay " .. tostring(nombre or campo) .. " para medir)") return false end
  nombre = nombre or campo
  tiempos[nombre] = tiempos[nombre] or { ms = 0, n = 0, kb = 0 }
  local m = tiempos[nombre]
  t[campo] = function(...)
    local kb0, c0 = collectgarbage("count"), os.clock()
    local r = { f0(...) }
    m.ms, m.n = m.ms + (os.clock() - c0) * 1000, m.n + 1
    local d = collectgarbage("count") - kb0
    if d > 0 then m.kb = m.kb + d end
    return unpack(r)
  end
  return true
end
function A.Tiempos() return tiempos end
function A.Olvidar() for _, v in pairs(tiempos) do v.ms, v.n, v.kb = 0, 0, 0 end end
function A.ImprimirTiempos(titulo, seg)
  local l = {}
  for k, v in pairs(tiempos) do if v.n > 0 then l[#l + 1] = { k, v } end end
  table.sort(l, function(a, b) return a[2].ms > b[2].ms end)
  print(("   == %s"):format(titulo))
  for _, x in ipairs(l) do
    print(("      %-38s %8.2f ms  x%-6d %7.3f ms c/u  %7.0f KB%s"):format(x[1], x[2].ms, x[2].n, x[2].ms / x[2].n, x[2].kb,
      seg and ("  (%.2f ms/s)"):format(x[2].ms / seg) or ""))
  end
end

-- Las tareas del reloj de Alfa (N.Cada), cada una por su clave (como tools/banco/perfil.lua).
function A.MedirTareas()
  local R = AlfaNucleo and AlfaNucleo.Reloj
  for clave, t in pairs(R and R.lista or {}) do
    if not t._an156 then
      local nombre = "tarea " .. tostring(clave)
      local holder = { fn = t.fn }
      A.Medir(holder, "fn", nombre)
      t.fn = holder.fn
      t._an156 = true
    end
  end
end

return A
