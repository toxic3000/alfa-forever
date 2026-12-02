-- Análisis 1.5.6 (experiencia): la primera hora de quien ACTUALIZA Alfa.
-- Solo mide (no es prueba de tools/prueba.py). Un personaje de nivel 22 que ya
-- usaba Alfa (vio las notas de la 1.5.4) entra con la versión de este build:
--   * la entrada como en el juego (BANCO_ENTRADA: silencio; BANCO_MOMENTOS: lo
--     que espera al juego espera) y la intro;
--   * ¿se abre «Lo nuevo en Alfa X»? ¿qué queda en «Mientras entrabas»?
--   * 60 minutos de juego: misiones, botín, rincones y zonas, peleas, dos niveles,
--     bolsas que se llenan, equipo que se gasta.
-- Cuenta todo lo que le sale encima, por minuto: avisos del Kit, el aviso de Hoy,
-- Lya (globo), anuncios grandes, líneas de Alfa en el chat.
-- Uso: ALFA_DIST=dist156-experiencia BANCO_ENTRADA=1 python -I tools/escena.py analisis156_experiencia_hora.lua
BANCO_ENTRADA = true
BANCO_MOMENTOS = true
PRUEBA_AREA("análisis 1.5.6 primera hora")

-- ANALISIS_RELOJ=1: el reloj como el juego. El banco corre todo C_Timer.After al
-- instante (sin esperar sus segundos) y el reloj de Alfa una vez por vuelta: aquí
-- cada temporizador espera sus segundos de verdad y el reloj de Alfa (N.Reloj)
-- anda con su OnUpdate (BANCO_RELOJ_REAL).
if os and os.getenv and os.getenv("ANALISIS_RELOJ") then
  BANCO_RELOJ_REAL = true
  local cola = {}
  local function programar(t, s) t.cuando = GetTime() + (tonumber(s) or 0) cola[#cola + 1] = t return t end
  local function nuevo(fn) local t = { fn = fn } t.Cancel = function(self) self.cancelled = true end t.IsCancelled = function(self) return self.cancelled end return t end
  C_Timer.After = function(s, fn) programar(nuevo(fn), s) end
  C_Timer.NewTimer = function(s, fn) return programar(nuevo(fn), s) end
  C_Timer.NewTicker = function(s, fn, veces) local t = nuevo(fn) t.ticker, t.intervalo, t.veces = true, tonumber(s) or 0, veces return programar(t, s) end
  local motor = CreateFrame("Frame", nil, UIParent)
  motor:Show()
  motor:SetScript("OnUpdate", function()
    local ahora = GetTime()
    local lista = cola
    cola = {}
    for _, t in ipairs(lista) do
      if not t.cancelled then
        if t.cuando <= ahora then
          local ok, e = pcall(t.fn, t)
          if not ok then BANCO_ERROR("timer", e) end
          if t.ticker and not t.cancelled then
            t.veces = t.veces and (t.veces - 1) or nil
            if not t.veces or t.veces > 0 then programar(t, t.intervalo) end
          end
        else
          cola[#cola + 1] = t
        end
      end
    end
  end)
end

local N0 = AlfaNucleo
-- Quien ya usaba Alfa: la configuración hecha y las notas de la 1.5.4 vistas.
do
  local d = N0.Datos and N0.Datos("bienvenida")
  if type(d) == "table" then d.respondio = 2 d.visto = 2 d.versionVista = "1.5.4" d.introDia = nil end
end

local nivel = 22
UnitLevel = function(u) if u == "player" then return nivel end return 20 end
UnitName = function(u) if u == "player" then return "Lobato" end return "Otro" end
local zona, rincon = "Los Baldíos", "El Cruce"
GetZoneText = function() return zona end
GetRealZoneText = function() return zona end
GetSubZoneText = function() return rincon end
GetMinimapZoneText = function() return rincon ~= "" and rincon or zona end
local libres = 14
C_Container.GetContainerNumFreeSlots = function(b) if b == 0 then return math.max(0, libres), 0 end return 0, 0 end
local durab = 80
GetInventoryItemDurability = function(r) if r <= 10 then return durab, 100 end return nil end

local N = AlfaNucleo
local K = N.Kit
local ML = NS_OF("Alfa_Lya")
local Ce = ML and ML.Cerebro
local In = NS_OF("Alfa_Inicio")
local B = NS_OF("Alfa_Bienvenida")

local t0
local function minuto() return t0 and math.floor((GetTime() - t0) / 60) or -1 end
local vistos, cuenta = {}, { aviso = 0, hoy = 0, lya = 0, anuncio = 0, chat = 0 }
local porMin = {}
local function anota(tipo, txt)
  cuenta[tipo] = (cuenta[tipo] or 0) + 1
  local m = minuto()
  porMin[m] = (porMin[m] or 0) + 1
  vistos[#vistos + 1] = ("%3d:%02d %-7s %s"):format(math.max(m, 0), t0 and math.floor((GetTime() - t0) % 60) or 0, tipo, tostring(txt or ""):gsub("\n", " / "):sub(1, 110))
end
local av = K.Aviso
K.Aviso = function(o, ...)
  local lyaAntes = cuenta.lya
  local r = av(o, ...)
  -- (con Lya a la vista K.Aviso devuelve true sin tarjeta: eso ya se contó como «lya»)
  if r ~= nil and r ~= false and cuenta.lya == lyaAntes and not (type(o) == "table" and o.pedido) then
    anota("aviso", type(o) == "table" and ((o.titulo or "") .. " | " .. (o.texto or "")) or o)
  end
  return r
end
if K.Anuncio then
  local an = K.Anuncio
  K.Anuncio = function(o, ...)
    local r = an(o, ...)
    if r then anota("anuncio", type(o) == "table" and ((o.estilo or "") .. ": " .. tostring(o.titulo or "") .. " · " .. tostring(o.texto or "")) or o) end
    return r
  end
end
if ML and ML.UI and ML.UI.Hablar then
  local h = ML.UI.Hablar
  ML.UI.Hablar = function(c, ...) anota("lya", type(c) == "table" and (c.texto or c.id) or c) return h(c, ...) end
end
if In and In.Aviso and In.Aviso.Mostrar then
  local m = In.Aviso.Mostrar
  In.Aviso.Mostrar = function(o, ...)
    local r = m(o, ...)
    local f = rawget(_G, "AlfaInicioAviso")
    if f and f:IsShown() then anota("hoy", o and o.titulo) end
    return r
  end
end
local add = DEFAULT_CHAT_FRAME.AddMessage
DEFAULT_CHAT_FRAME.AddMessage = function(self, m, ...) anota("chat", m) return add(self, m, ...) end
local intros = 0
local notasAbiertas = false

-- Entrar como en el juego (sin PRUEBA_ENTRAR: ella esconde la intro).
if type(rawget(_G, "Alfa")) == "table" then Alfa.Hidden = function() return false end end
FIRE_EVENT("PLAYER_LOGIN")
t0 = GetTime()
FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
for _ = 1, 30 do
  TIEMPO(1)
  local intro = rawget(_G, "AlfaIntro")
  if intro and intro:IsShown() then intros = 1 end
  if B and B.NotasVisibles and B.NotasVisibles() then notasAbiertas = true end
end
local intro = rawget(_G, "AlfaIntro")
if intro and intro:IsShown() then intro:Hide() N.Emitir("ALFA_INTRO_FIN") end
for _ = 1, 90 do TIEMPO(1) if B and B.NotasVisibles and B.NotasVisibles() then notasAbiertas = true end end

print(("ENTRADA: intro %s · notas de la versión abiertas: %s · versión %s · vista %s"):format(intros > 0 and "sí" or "no",
  notasAbiertas and "sí" or "no", tostring(N.version), tostring(B and B.VersionVista and B.VersionVista())))
local guard = N.AlEntrar and N.AlEntrar() or {}
print(("MIENTRAS ENTRABAS: %d guardados"):format(#guard))
for _, g in ipairs(guard) do print("   - " .. tostring(g.origen) .. ": " .. tostring(g.titulo or g.texto):sub(1, 100)) end
local Pt = In and In.ParaTi
if Pt and Pt.Tarjetas then
  local ok, tj = pcall(Pt.Tarjetas)
  print(("HOY «Para ti ahora»: %d tarjetas"):format(ok and type(tj) == "table" and #tj or -1))
  for _, x in ipairs(ok and type(tj) == "table" and tj or {}) do print("   - " .. tostring(x.sobre or "") .. " | " .. tostring(x.titulo) .. " | " .. tostring(x.texto):sub(1, 90)) end
end
print(("LO QUE SALIÓ EN LOS PRIMEROS 2 MIN: %d"):format(#vistos))

-- Una hora de juego.
local RINCONES = { "El Cruce", "Oasis Estancado", "Los Ojos de Agua", "Campamento Taurajo", "Hondonada de Raptores", "Puesto de Avanzada",
  "El Mercado Merodeador", "Fuerte Norte", "Las Agujas de Ásperos", "Rancho del Viento" }
local q = 5000
PASO("una hora de juego", function()
  for m = 1, 60 do
    q = q + 1
    FIRE_EVENT("QUEST_ACCEPTED", q)
    FIRE_EVENT("QUEST_LOG_UPDATE")
    FIRE_EVENT("CHAT_MSG_LOOT", "Recibes botín: [Piel de jabalí].")
    if m % 2 == 0 then libres = libres - 1 FIRE_EVENT("BAG_UPDATE_DELAYED") end
    if m % 3 == 0 then
      FIRE_EVENT("PLAYER_REGEN_DISABLED") TIEMPO(20) FIRE_EVENT("PLAYER_REGEN_ENABLED")
      durab = math.max(5, durab - 4) FIRE_EVENT("UPDATE_INVENTORY_DURABILITY")
    end
    if m % 4 == 0 then FIRE_EVENT("QUEST_TURNED_IN", q - 3, 1450, 0) FIRE_EVENT("QUEST_LOG_UPDATE") end
    if m % 2 == 1 then
      rincon = RINCONES[(m % #RINCONES) + 1]
      FIRE_EVENT("ZONE_CHANGED")
    end
    if m == 25 then zona, rincon = "Vallefresno", "Puesto Astranaar" FIRE_EVENT("ZONE_CHANGED_NEW_AREA") FIRE_EVENT("ZONE_CHANGED") end
    if m == 45 then zona, rincon = "Los Baldíos", "El Cruce" FIRE_EVENT("ZONE_CHANGED_NEW_AREA") FIRE_EVENT("ZONE_CHANGED") end
    if m == 20 or m == 50 then
      nivel = nivel + 1
      FIRE_EVENT("PLAYER_LEVEL_UP", nivel, 1200, 0, 1, 0, 1, 1, 0, 0)
    end
    if m == 30 then libres = 14 FIRE_EVENT("BAG_UPDATE_DELAYED") end
    for _ = 1, 4 do TIEMPO(10) end
  end
end)
local total = cuenta.aviso + cuenta.hoy + cuenta.lya + cuenta.anuncio + cuenta.chat
print(("PRIMERA HORA: %d en total · %d avisos · %d de Hoy · %d de Lya · %d anuncios · %d líneas de chat"):format(total,
  cuenta.aviso, cuenta.hoy, cuenta.lya, cuenta.anuncio, cuenta.chat))
local picos, maxm, maxn = 0, 0, 0
for m, n in pairs(porMin) do if n >= 3 then picos = picos + 1 end if n > maxn then maxn, maxm = n, m end end
print(("MINUTOS CON 3 O MÁS: %d · el más cargado: minuto %d con %d"):format(picos, maxm, maxn))
for _, v in ipairs(vistos) do print("   " .. v) end
BANCO_MOMENTOS = nil
PRUEBA_FIN()
