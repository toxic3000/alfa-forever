-- banco: BANCO_FIEL=1
-- Retrospectiva 1.5.9 (calma): cuántas cosas le dice Alfa solo al jugador en su primera hora. Solo mide.
-- La misma hora, guionizada, para la 1.4.6 (paquetes/Alfa-1.4.6.zip) y la 1.5.8, con el reloj fiel (cada
-- temporizador espera sus segundos), los Momentos y la entrada en silencio como en el juego.
-- El guion es una hora común de Toxic (nivel 35, Humedales): pelea cada 75 s, botín que llena las bolsas,
-- equipo que se gasta, 2 misiones que se completan y se entregan y 2 que se toman, 3 cambios de zona, un
-- rincón cada 4 min, Minería 125, una muerte, 10 min en Forjaz (comerciante, buzón) y, desde el minuto 20,
-- dos amigos en el grupo que andan al otro lado del mundo (así estaba su última sesión guardada).
-- CALMA_RUIDO = tranquilo | normal | todo   aplica antes «¿Cuánto ruido?» (1.5.8)
-- CALMA_FREC = muchos | pocos | importantes | llamada   lya.frecuencia
-- CALMA_SOLO = 1   sin el grupo
BANCO_ENTRADA = true
BANCO_MOMENTOS = true
PRUEBA_AREA("calma hora")
local N = AlfaNucleo
local K = N.Kit
local Ly, Bv, In, Ma = NS_OF("Alfa_Lya"), NS_OF("Alfa_Bienvenida"), NS_OF("Alfa_Inicio"), NS_OF("Alfa_Manada")
local OFICIOS = { [185] = { 225, 225 }, [356] = { 225, 225 }, [129] = { 225, 300 }, [186] = { 122, 150 }, [164] = { 51, 75 } }
JUGADOR({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = 35, oficios = OFICIOS,
  vuelos = { 2, 4, 5, 6, 7, 8, 12, 14, 16, 19, 26, 27, 28, 32, 37, 80 }, piedra = { c = 0, wx = -3795, wy = -836, nombre = "Mesón Aguahonda" } })
local d = N.Datos("bienvenida")
d.respondio, d.visto = 2, 2
local V = (Bv.VersionAlfa and Bv.VersionAlfa()) or Bv.VERSION_ALFA or N.version
d.versionVista, d.introVersion = V, V
d.introDia = nil
local lyaPj = N.DatosPersonaje("lya")
lyaPj.silencio, lyaPj.presentada = nil, true

-- El juego de mentira -----------------------------------------------------
local zona, rincon, resto, combate, libres, durab = "Los Humedales", "Puerto de Menethil", true, false, 10, 62
GetZoneText = function() return zona end
GetRealZoneText = GetZoneText
GetSubZoneText = function() return rincon end
GetMinimapZoneText = function() return rincon ~= "" and rincon or zona end
IsResting = function() return resto end
InCombatLockdown = function() return combate end
UnitAffectingCombat = function(u) return u == "player" and combate end
C_Container.GetContainerNumSlots = function(b) return b >= 0 and b <= 4 and 14 or 0 end
C_Container.GetContainerNumFreeSlots = function(b) if b == 0 then return math.max(0, libres), 0 end return 0, 0 end
GetInventoryItemDurability = function(r) if r <= 10 then return durab, 100 end return nil end
local LOG, ORDEN, HECHAS = {}, {}, {}
local function poner(q, titulo, listo)
  if not LOG[q] then ORDEN[#ORDEN + 1] = q end
  LOG[q] = { t = titulo, listo = listo, objs = { { text = (listo and 8 or 2) .. "/8 Objetivo", type = "monster", finished = listo, numFulfilled = listo and 8 or 2, numRequired = 8 } } }
end
local function quitar(q) LOG[q] = nil for i, x in ipairs(ORDEN) do if x == q then table.remove(ORDEN, i) break end end end
local QL = C_QuestLog
QL.IsOnQuest = function(q) return LOG[q] ~= nil end
QL.ReadyForTurnIn = function(q) return LOG[q] ~= nil and LOG[q].listo or false end
QL.IsComplete = QL.ReadyForTurnIn
QL.IsFailed = function() return false end
QL.GetQuestObjectives = function(q) return LOG[q] and LOG[q].objs or {} end
QL.GetNumQuestLogEntries = function() return #ORDEN, #ORDEN end
QL.GetInfo = function(i) local q = ORDEN[i] return q and { questID = q, title = LOG[q].t, isHeader = false, isHidden = false, level = 32 } or nil end
QL.GetLogIndexForQuestID = function(q) for i, x in ipairs(ORDEN) do if x == q then return i end end return nil end
QL.IsQuestFlaggedCompleted = function(q) return HECHAS[q] or false end
QL.GetTitleForQuestID = function(q) return LOG[q] and LOG[q].t or nil end
QL.GetQuestDifficultyLevel = function() return 32 end
poner(303, "La guerra contra los Hierro Negro", false)
poner(465, "La jugada de Nek'rosh", false)
poner(294, "La venganza de Ormer", false)
poner(471, "Aprendizaje", false)
poner(578, "La huida de los Baradin", false)
if type(rawget(_G, "FIEL_POSICION")) == "function" then FIEL_POSICION(0, -3795, -836) end

-- Lo que sale ---------------------------------------------------------------
local t0 = GetTime()
local salio, porCanal = {}, {}
local function origen()
  local tr = debug.traceback("", 3)
  for l in tr:gmatch("[^\n]+") do
    local m = l:match("(Alfa[%w_]*[/\\][%w_/\\]+%.lua:%d+)")
    if m and not m:find("Kit[/\\]Ventanas") and not m:find("Momentos%.lua") and not m:find("Base[/\\]") and not m:find("Nucleo[/\\]Reloj") and not m:find("Lya[/\\]Cerebro%.lua:14%d%d")
      and not m:find("Manada[/\\]Util") and not m:find("Rutas[/\\]Base%.lua") and not m:find("Kit[/\\]Anuncio") then return m end
  end
  return "?"
end
local function limpio(t) return tostring(t or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("\n", " / ") end
local function anota(canal, txt, de)
  porCanal[canal] = (porCanal[canal] or 0) + 1
  salio[#salio + 1] = { t = GetTime() - t0, canal = canal, texto = limpio(txt), de = de or origen() }
end
local de0
local av = K.Aviso
K.Aviso = function(o, ...)
  if type(o) == "table" and o.calmaDe == nil then o.calmaDe = origen() end
  local antes = de0
  de0 = type(o) == "table" and o.calmaDe or de0
  local r = av(o, ...)
  de0 = antes
  if type(r) == "table" then anota("aviso", (o.titulo or "") .. " | " .. (o.texto or ""), o.calmaDe) end
  return r
end
local an = K.Anuncio
K.Anuncio = function(o, ...)
  local de = origen()
  local r = an(o, ...)
  if r then anota("anuncio", (type(o) == "table") and (tostring(o.estilo or "") .. ": " .. tostring(o.sobre or "") .. " | " .. tostring(o.titulo or "") .. " | " .. tostring(o.texto or "")) or o, de) end
  return r
end
if Ly and Ly.UI then
  local h = Ly.UI.Hablar
  Ly.UI.Hablar = function(c, ...) anota("lya", type(c) == "table" and c.texto or c, de0) return h(c, ...) end
end
if In and In.Aviso and In.Aviso.Mostrar then
  local m = In.Aviso.Mostrar
  In.Aviso.Mostrar = function(o, ...)
    local antes = de0
    de0 = origen()
    local r = m(o, ...)
    local f = rawget(_G, "AlfaInicioAviso")
    if f and f:IsShown() then anota("hoy", o and ((o.titulo or "") .. " | " .. (o.texto or "")), de0) end
    de0 = antes
    return r
  end
end
local add = DEFAULT_CHAT_FRAME.AddMessage
DEFAULT_CHAT_FRAME.AddMessage = function(self, m, ...) anota("chat", m) return add(self, m, ...) end
local sonidos = 0
local ps, psf = PlaySound, PlaySoundFile
PlaySound = function(...) sonidos = sonidos + 1 if ps then return ps(...) end end
PlaySoundFile = function(...) sonidos = sonidos + 1 if psf then psf(...) end return true, 1 end
local guardados = 0
local ga = N.GuardarAlEntrar
N.GuardarAlEntrar = function(o, ...) guardados = guardados + 1 return ga(o, ...) end
local callados = 0
local ar = N.AvisoReciente
if ar then N.AvisoReciente = function(o, por, ...) if por == "callado" or por == "apagado" then callados = callados + 1 end return ar(o, por, ...) end end

if os.getenv("CALMA_FREC") then N.Set("lya", "frecuencia", os.getenv("CALMA_FREC")) end
if os.getenv("CALMA_RUIDO") and Bv.Perfiles and Bv.Perfiles.Ruido then pcall(Bv.Perfiles.Ruido, os.getenv("CALMA_RUIDO")) end

-- El grupo (dos amigos lejos, como en su última sesión)
local grupo = false
IsInGroup = function() return grupo end
IsInRaid = function() return false end
GetNumGroupMembers = function() return grupo and 3 or 0 end
local ue, un, uc = UnitExists, UnitName, UnitIsConnected
UnitExists = function(u) if u == "party1" or u == "party2" then return grupo end if u == "party3" or u == "party4" then return false end return ue(u) end
UnitName = function(u) if u == "party1" then return "Amigo Uno" elseif u == "party2" then return "Amigo Dos" end return un(u) end
UnitIsConnected = function(u) return true end
local lejos = { party1 = 8632, party2 = 9468 }
local muertoAmigo = false
if Ma and Ma.Rezagados and Ma.Rezagados.Estado then
  Ma.Rezagados.Estado = function(u)
    if not (grupo and lejos[u]) then return nil end
    return { nombre = UnitName(u), dist = u == "party1" and lejos[u] or (muertoAmigo and 477 or lejos[u]), map = 1433, x = 30, y = 40, muerto = u == "party2" and muertoAmigo, conectado = true }
  end
end

-- La hora -------------------------------------------------------------------
if type(rawget(_G, "Alfa")) == "table" then Alfa.Hidden = function() return false end end
RELOJ_FIEL()
FIRE_EVENT("PLAYER_LOGIN")
t0 = GetTime()
FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
local RINCONES = { "Puerto de Menethil", "La Excavación de Petralíneo", "Prado Esmeralda", "Campamento Faucedraco", "El Pantano Verde", "Excavación de Pizarra", "Campo de Raptores", "Puesto Musgoso" }
local ev = {}
local function en(m, s, fn) local k = m * 60 + (s or 0) ev[k] = ev[k] or {} table.insert(ev[k], fn) end
en(0, 2, function() FIRE_EVENT("LOADING_SCREEN_DISABLED") end)
en(3, 0, function() resto = false FIRE_EVENT("PLAYER_UPDATE_RESTING") end)
for m = 4, 28, 4 do en(m, 10, function() rincon = RINCONES[(m / 4) % #RINCONES + 1] FIRE_EVENT("ZONE_CHANGED") end) end
en(12, 30, function() poner(303, "La guerra contra los Hierro Negro", true) FIRE_EVENT("QUEST_LOG_UPDATE") FIRE_EVENT("UNIT_QUEST_LOG_CHANGED", "player") end)
en(22, 30, function() poner(294, "La venganza de Ormer", true) FIRE_EVENT("QUEST_LOG_UPDATE") FIRE_EVENT("UNIT_QUEST_LOG_CHANGED", "player") end)
en(25, 0, function() for _, q in ipairs({ 303, 294 }) do quitar(q) HECHAS[q] = true FIRE_EVENT("QUEST_REMOVED", q) FIRE_EVENT("QUEST_TURNED_IN", q, 2450, 900) end FIRE_EVENT("QUEST_LOG_UPDATE") end)
en(26, 0, function() poner(289, "La tripulación maldita", false) FIRE_EVENT("QUEST_ACCEPTED", 289) poner(305, "En busca del equipo de excavación", false) FIRE_EVENT("QUEST_ACCEPTED", 305) FIRE_EVENT("QUEST_LOG_UPDATE") end)
if not os.getenv("CALMA_SOLO") then
  en(20, 0, function() grupo = true FIRE_EVENT("GROUP_ROSTER_UPDATE") end)
  en(48, 0, function() muertoAmigo = true end)
  en(50, 0, function() muertoAmigo = false end)
end
en(30, 0, function() zona, rincon = "Loch Modan", "" FIEL_POSICION(0, -5000, -2700) FIRE_EVENT("ZONE_CHANGED_NEW_AREA") end)
en(31, 0, function() rincon = "El Loch" FIRE_EVENT("ZONE_CHANGED") end)
en(33, 20, function() OFICIOS[186][1] = 125 FIRE_EVENT("CHAT_MSG_SKILL", "Tu habilidad en Minería ha aumentado a 125.") FIRE_EVENT("SKILL_LINES_CHANGED") end)
en(36, 0, function() combate = false FIRE_EVENT("PLAYER_REGEN_ENABLED") FIEL_MORIR() end)
en(36, 10, function() FIEL_LIBERAR() end)
en(38, 30, function() FIEL_VOLVER_AL_CUERPO() end)
en(40, 0, function() zona, rincon, resto = "Forjaz", "La Plaza Central", true FIEL_POSICION(0, -4900, -950) FIRE_EVENT("ZONE_CHANGED_NEW_AREA") FIRE_EVENT("PLAYER_UPDATE_RESTING") end)
en(42, 0, function() FIRE_EVENT("MERCHANT_SHOW") end)
en(42, 20, function() libres, durab = 12, 100 FIRE_EVENT("BAG_UPDATE_DELAYED") FIRE_EVENT("UPDATE_INVENTORY_DURABILITY") FIRE_EVENT("MERCHANT_CLOSED") end)
en(44, 0, function() FIRE_EVENT("MAIL_SHOW") end)
en(44, 30, function() FIRE_EVENT("MAIL_CLOSED") end)
en(46, 0, function() rincon = "La Gran Fundición" FIRE_EVENT("ZONE_CHANGED") end)
en(50, 0, function() zona, rincon, resto = "Los Humedales", "Puerto de Menethil", false FIEL_POSICION(0, -3795, -836) FIRE_EVENT("ZONE_CHANGED_NEW_AREA") FIRE_EVENT("PLAYER_UPDATE_RESTING") end)
en(54, 10, function() rincon = "Prado Esmeralda" FIRE_EVENT("ZONE_CHANGED") end)
en(58, 10, function() rincon = "Campamento Faucedraco" FIRE_EVENT("ZONE_CHANGED") end)
-- pelea de 15 s cada 75 s, fuera de la ciudad y de la muerte
local function cazando(m) return (m >= 4 and m < 36) or (m >= 52) end
for s = 240, 3540, 75 do
  if cazando(s / 60) and cazando((s + 20) / 60) then
    ev[s] = ev[s] or {} table.insert(ev[s], function() combate = true FIRE_EVENT("PLAYER_REGEN_DISABLED") FIRE_EVENT("PLAYER_TARGET_CHANGED") end)
    ev[s + 15] = ev[s + 15] or {}
    table.insert(ev[s + 15], function()
      combate = false
      FIRE_EVENT("PLAYER_REGEN_ENABLED")
      FIRE_EVENT("CHAT_MSG_LOOT", "Recibes botín: |cffffffff|Hitem:2592::::::::35:::::::::|h[Paño de lana]|h|r.", "", "", "", "Lobato")
      FIRE_EVENT("PLAYER_XP_UPDATE", "player")
      if (s / 75) % 4 == 0 then libres = libres - 1 end
      durab = math.max(10, durab - 2)
      FIRE_EVENT("BAG_UPDATE_DELAYED") FIRE_EVENT("UPDATE_INVENTORY_DURABILITY")
    end)
  end
end
local paso = 0.25
local hecho = -1
local intro = 0
for i = 1, 3600 / paso do
  CUADRO_JUEGO(paso)
  local s = math.floor(GetTime() - t0 + 1e-6)
  for k = hecho + 1, s do if ev[k] then for _, fn in ipairs(ev[k]) do local ok, e = pcall(fn) if not ok then print("GUION " .. k .. ": " .. tostring(e)) end end end end
  if s > hecho then hecho = s end
  local f = rawget(_G, "AlfaIntro")
  if f and f:IsShown() then intro = 1 end
end
local ent, resto2 = 0, 0
for _, x in ipairs(salio) do if x.t < 120 then ent = ent + 1 else resto2 = resto2 + 1 end end
print(("== HORA · Alfa %s · frecuencia=%s · ruido=%s · grupo=%s"):format(tostring(V), tostring(N.Get("lya", "frecuencia")), tostring(os.getenv("CALMA_RUIDO")), os.getenv("CALMA_SOLO") and "no" or "si"))
local l = {}
for k, n in pairs(porCanal) do l[#l + 1] = k .. "=" .. n end
table.sort(l)
print(("TOTAL %d (en los 2 primeros minutos %d, después %d) · %s · intro=%d · sonidos=%d · guardados al entrar=%d · callados por repetidos=%d"):format(#salio, ent, resto2, table.concat(l, " "), intro, sonidos, guardados, callados))
for _, x in ipairs(salio) do print(("  %02d:%02d\t%s\t%s\t%s"):format(math.floor(x.t / 60), math.floor(x.t % 60), x.canal, x.de, x.texto:sub(1, 170))) end
for i = 1, #ERRORS do print("ERR " .. tostring(ERRORS[i]):sub(1, 220)) end
PRUEBA_FIN()
