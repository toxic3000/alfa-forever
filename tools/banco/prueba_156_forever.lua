-- Prueba de la 1.5.6 (equipo forever): Forever dentro de Alfa.
--
-- Lo que pasaba (análisis 1.5.6, combate-social C3/C5/C6/C8, guías H7, rendimiento H6):
--   * F4: las mazmorras de Forever (6 de las 9 vueltas de Toxic) tenían 0 jefes, 0 consejos y 0
--     botín; y si Alfa aprendía un jefe, cada jefe nuevo de la primera vuelta era «el último»
--     (¡Completaste! a medias) y nada se enseñaba la siguiente vez.
--   * R3: vencer a un jefe que los datos no traen armaba los jefes de todas las mazmorras en un
--     cuadro (19-22 ms y 2,8 MB).
--   * N7: entrar eran varios avisos («Entraste a X» y «Para ti en X» aparte), «Descubriste a ?»
--     sin nombre, y «Antes de entrar a X te falta» llegaba ya adentro.
--   * B6: el consejo de cada jefe nunca salía (Lya no habla dentro sin enMazmorra, y quedaba
--     «dicho» aunque no hablara); Lya/Jefes.lua pedía el consejo por número y no lo encontraba.
--   * B10: «¿Reiniciar la mazmorra?» estando muerto (liberaste el espíritu) o con el grupo adentro.
--   * F1: Alfa solo aprendía una misión al hablar, tomarla o entregarla: las de Forever que ya
--     llevabas en el registro no dejaban nada (ni nivel, ni objetivos, ni dónde se hacen).
-- Ayudantes: tools/banco/comun.lua.
LOOT_ITEM_SELF = rawget(_G, "LOOT_ITEM_SELF") or "Recibes botín: %s."
PRUEBA_AREA("1.5.6 forever")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local Mz = NS_OF("Alfa_Mazmorras")
local D = Mz.D
local Fa = Mz.Aprender
local Ap = N.Aprende
local AD = rawget(_G, "AlfaDatos")
if AD and AD.Cargar then AD.Cargar() end
if N.Entrando then N.Entrando = function() return false end end
RUN_TIMERS(3)

-- Lo que sale: avisos del Kit (todos) y mensajes a la hermandad.
local avisos = {}
local avisoBase = K.Aviso
K.Aviso = function(o) avisos[#avisos + 1] = o return avisoBase(o) end
local function avisosCon(texto)
  local out = {}
  for _, a in ipairs(avisos) do
    local t = tostring(a.titulo or "") .. " | " .. tostring(a.texto or "")
    if t:find(texto, 1, true) then out[#out + 1] = a end
  end
  return out
end
local function titulos()
  local out = {}
  for _, a in ipairs(avisos) do out[#out + 1] = tostring(a.titulo) end
  return table.concat(out, " / ")
end

---------------------------------------------------------------------------
-- El juego de mentira: una mazmorra de Forever, sus jefes y tu grupo
---------------------------------------------------------------------------
local KEY, MAPA, PLANO = "the-hall-of-thanes", 3065, 9301
local adentro, mapaAdentro, nombreAdentro = false, MAPA, "El Salón de los Señores Feudales"
local muertoYo, enGrupo, lider, companeroAdentro = false, false, true, false
local combate = false
local jefe = nil       -- { guid, nombre, nivel }
local pos = nil        -- tu lugar en el plano { x, y } (0-1) | nil
local blanco = nil     -- GUID de tu objetivo
local real = {}
for _, k in ipairs({ "IsInInstance", "GetInstanceInfo", "UnitGUID", "UnitName", "UnitLevel", "UnitExists", "UnitIsDeadOrGhost",
  "IsInGroup", "IsInRaid", "GetNumGroupMembers", "UnitIsGroupLeader", "UnitPosition", "InCombatLockdown", "UnitAffectingCombat",
  "GetNumLootItems", "GetLootSlotLink", "GetLootSourceInfo", "IsInGuild", "UnitIsUnit" }) do real[k] = rawget(_G, k) end
IsInInstance = function() if adentro then return true, "party" end return false, "none" end
GetInstanceInfo = function()
  if adentro then return nombreAdentro, "party", 1, "Normal", 5, 0, false, mapaAdentro, 5 end
  return "Los Humedales", "none", 0, "", 0, 0, false, 0, 0
end
UnitGUID = function(u)
  if u == "boss1" and jefe then return jefe.guid end
  if u == "target" then return blanco end
  if u == "player" then return "Player-1-00000001" end
  if u == "party1" and enGrupo then return "Player-1-00000002" end
  return nil
end
UnitName = function(u)
  if u == "boss1" and jefe then return jefe.nombre end
  if u == "party1" and enGrupo then return "Colmillo", nil end
  return real.UnitName(u)
end
UnitLevel = function(u) if u == "boss1" and jefe then return jefe.nivel end return 23 end
UnitExists = function(u)
  if u == "boss1" then return jefe ~= nil end
  if u == "party1" then return enGrupo end
  if u == "target" then return blanco ~= nil end
  return real.UnitExists(u)
end
UnitIsUnit = function(a, b) return a == b end
UnitIsDeadOrGhost = function(u) if u == "player" then return muertoYo end return false end
IsInGroup = function() return enGrupo end
IsInRaid = function() return false end
GetNumGroupMembers = function() return enGrupo and 2 or 0 end
UnitIsGroupLeader = function() return lider end
UnitPosition = function(u)
  if u == "party1" and enGrupo then
    if companeroAdentro then return 0, 0, 0, 36 end
    return -9000, 400, 0, 0
  end
  return nil
end
InCombatLockdown = function() return combate end
UnitAffectingCombat = function() return combate end
IsInGuild = function() return true end
ResetInstances = rawget(_G, "ResetInstances") or function() end

local CM = C_Map
local cm = {}
for _, k in ipairs({ "GetBestMapForUnit", "GetMapInfo", "GetPlayerMapPosition", "GetWorldPosFromMapPos", "GetMapGroupID" }) do cm[k] = CM[k] end
local zonaAfuera, xyAfuera = 1437, { 0.5, 0.5 }
CM.GetBestMapForUnit = function() if adentro then return PLANO end return zonaAfuera end
CM.GetMapInfo = function(id)
  if id == PLANO then return { mapID = id, name = "El Salón", mapType = 4, parentMapID = 1455 } end
  return cm.GetMapInfo(id)
end
CM.GetMapGroupID = function() return nil end
CM.GetPlayerMapPosition = function(m)
  if adentro then
    if pos and m == PLANO then return { x = pos[1], y = pos[2], GetXY = function() return pos[1], pos[2] end } end
    return nil
  end
  return { x = xyAfuera[1], y = xyAfuera[2], GetXY = function() return xyAfuera[1], xyAfuera[2] end }
end
local function xyDe(v)
  if type(v) ~= "table" then return nil end
  if type(v.GetXY) == "function" then return v:GetXY() end
  return v.x, v.y
end
-- (cada mapa de zona mide 1000 yd por lado en el banco)
CM.GetWorldPosFromMapPos = function(m, v)
  local x, y = xyDe(v)
  if not (x and y) then return nil end
  return 0, { x = m * 10 + x * 1000, y = y * 1000, GetXY = function(self) return self.x, self.y end }
end

local function entrar(mapa, nombre)
  adentro, mapaAdentro, nombreAdentro = true, mapa or MAPA, nombre or "El Salón de los Señores Feudales"
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  TIEMPO(12)
end
local function salir()
  adentro = false
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  TIEMPO(12)
end
local function guidPnj(npc, extra) return "Creature-0-1-3065-1-" .. npc .. "-" .. (extra or "0000000001") end

-- Una pelea contra un jefe: ENCOUNTER_START en combate, ENCOUNTER_END (ganada) y BOSS_KILL; botín.
local function pelear(enc, nombre, npc, nivel, donde, botin, ganar)
  jefe = { guid = guidPnj(npc, "00000000" .. enc), nombre = nombre, nivel = nivel }
  blanco = jefe.guid
  pos = donde
  combate = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  FIRE_EVENT("ENCOUNTER_START", enc, nombre, 1, 5)
  TIEMPO_CORTO(1)
  FIRE_EVENT("ENCOUNTER_END", enc, nombre, 1, 5, ganar == false and 0 or 1)
  if ganar ~= false then FIRE_EVENT("BOSS_KILL", enc, nombre) end
  combate = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  TIEMPO(2)
  if botin and ganar ~= false then
    local g = jefe.guid
    CON(_G, {
      GetNumLootItems = function() return #botin end,
      GetLootSlotLink = function(i) return "|cff1eff00|Hitem:" .. botin[i] .. "::::|h[Cosa]|h|r" end,
      GetLootSourceInfo = function() return g, 1 end,
    }, function() FIRE_EVENT("LOOT_OPENED") end)
    TIEMPO(1)
  end
  jefe, blanco = nil, nil
end

local JEFES = {
  { enc = 3001, nombre = "Thane Ragnar", npc = 250001, nivel = 15, pos = { 0.20, 0.30 }, botin = { 880101, 880102 } },
  { enc = 3002, nombre = "Thane Hilde", npc = 250002, nivel = 16, pos = { 0.50, 0.40 }, botin = { 880103 } },
  { enc = 3003, nombre = "Gran Thane Bruni", npc = 250003, nivel = 17, pos = { 0.80, 0.70 }, botin = { 880104, 880105 } },
}

-- (1.5.7, H6: el Salón ya trae su lista del juego instalado, AlfaDatos.JefesMazmorra: 3493…. Esta prueba es
-- la de aprender una de Forever que el juego no da: aquí el Salón va sin su lista.)
if AD and AD.JefesMazmorra then
  local jm0 = AD.JefesMazmorra
  AD.JefesMazmorra = function(m, ...) if m == MAPA or m == KEY then return nil end return jm0(m, ...) end
end

-- Una cuenta que nunca jugó la mazmorra.
local dm = N.Datos(D.ID)
dm.aprendidas, dm.vistos, dm.vistosManada, dm.jefesNpc = {}, {}, {}, {}
if D.OlvidarCaches then D.OlvidarCaches() end

---------------------------------------------------------------------------
PASO("F4: en la primera vuelta Alfa aprende cada jefe (sin decir «¡Completaste!» a medias)", function()
  REVISA(type(Fa) == "table", "Mazmorras no aprende las mazmorras de Forever (falta Aprender.lua)")
  avisos = {}
  entrar()
  REVISA(D.MazmorraActual() == KEY, "no sabe que está en el Salón: " .. tostring(D.MazmorraActual()))
  for _, j in ipairs(JEFES) do pelear(j.enc, j.nombre, j.npc, j.nivel, j.pos, j.botin) end
  local jefes = D.Jefes(KEY) or {}
  REVISA(#jefes == 3, "aprendió " .. #jefes .. " jefes de 3")
  for i, j in ipairs(JEFES) do
    local x = jefes[i] or {}
    REVISA(x.encuentro == j.enc and tonumber(x.npc) == j.npc, ("el jefe %d no quedó con su encuentro y su PNJ: %s / %s"):format(i, tostring(x.encuentro), tostring(x.npc)))
    REVISA(x.nombre == j.nombre, ("el jefe %d no tiene su nombre: %s"):format(i, tostring(x.nombre)))
    REVISA(type(x.lugar) == "table" and x.lugar.ui == PLANO and math.abs((x.lugar.x or 0) - j.pos[1]) < 0.01,
      ("el jefe %d no tiene su lugar en el plano"):format(i))
  end
  REVISA(#avisosCon("Completaste") == 0, "en la primera vuelta dijo «¡Completaste!» sin saber cuál es el último: " .. titulos())
  REVISA(D.Hecha(KEY) == nil, "en la primera vuelta dio la mazmorra por hecha con un jefe cualquiera (no sabe cuál es el último)")
  REVISA(#avisosCon("Descubriste a ?") == 0, "dijo «Descubriste a ?» sin el nombre del jefe")
  local d = D.Info(KEY)
  REVISA(d and d.minLevel and d.minLevel <= 15 and d.maxLevel and d.maxLevel >= 17, "su rango de niveles no sale de sus jefes: "
    .. tostring(d and d.minLevel) .. "-" .. tostring(d and d.maxLevel))
end)

PASO("F4: al salir vivo, cuántos jefes tiene, el último, y un solo aviso con lo aprendido", function()
  avisos = {}
  salir()
  local a = D.AprendidasLeer and D.AprendidasLeer(KEY) or (dm.aprendidas[KEY] or {})
  REVISA(a.total == 3 and a.final == 3003, "no aprendió cuántos jefes tiene ni cuál cierra la vuelta: " .. tostring(a.total) .. " / " .. tostring(a.final))
  local ap = avisosCon("Alfa aprendió")
  -- (1.5.7, P4: si al salir cayeron todos los que ahora sabe que tiene, la vuelta cuenta como completa
  -- y lo aprendido va en su tarjeta del final: un aviso menos)
  local Rs = Mz.ResumenVuelta
  local m = Rs and Rs.Marco and Rs.Marco()
  local tarjeta = {}
  -- (la tarjeta se va sola a los 30 s y el banco corre todos los relojes: se lee la que se pintó)
  if m and m.alfaArgs and m.alfaArgs[1] == KEY then
    for _, fs in ipairs(m.Lineas or {}) do if fs:IsShown() then tarjeta[#tarjeta + 1] = tostring(fs:GetText() or "") end end
  end
  local enTarjeta = table.concat(tarjeta, " | "):find("Alfa aprendió 3 jefes", 1, true) ~= nil
  REVISA((#ap == 1 and tostring(ap[1].titulo):find("3 jefes", 1, true) and not enTarjeta) or (#ap == 0 and enTarjeta),
    "al salir no dijo (una vez) lo que aprendió: " .. titulos() .. " / tarjeta: " .. table.concat(tarjeta, " | "))
end)

PASO("F4: la siguiente vez los enseña: página, botín, mapa de adentro, pin del jefe y «¡Completaste!» en el último", function()
  local v, total = D.Cuenta(KEY)
  REVISA(total == 3, "la página no sabe que tiene 3 jefes: " .. tostring(total))
  REVISA((D.Info(KEY) or {}).bosses == 3, "la lista no dice 3 jefes")
  local jefes = D.Jefes(KEY)
  REVISA(jefes[3] and jefes[3].final and not jefes[1].final, "el jefe final no es el último que cierra la vuelta")
  local principal, extra = D.BotinDe(KEY, jefes[1] or {})
  local hay = false
  for _, e in ipairs(principal or {}) do if e.id == 880101 then hay = true end end
  for _, e in ipairs(extra or {}) do if e.id == 880101 then hay = true end end
  REVISA(hay, "la pestaña Botín no enseña lo que soltó Thane Ragnar")
  -- El mapa de adentro y la brújula: sus pines con su lugar.
  adentro = true
  local pines = Mz.Brujula and Mz.Brujula.Pines and Mz.Brujula.Pines(PLANO, KEY) or {}
  local conJefe = 0
  for _, p in ipairs(pines) do if p.jefe then conJefe = conJefe + 1 end end
  REVISA(conJefe == 3, "el mapa de adentro no pone a los 3 jefes en su lugar: " .. conJefe)
  -- El pin del jefe: su botín.
  local lista, porque, npc = nil, nil, nil
  if Mz.PinJefe then lista, porque, npc = Mz.PinJefe.Botin({ jefe = jefes[2], dungeon = 3002, nombre = "Thane Hilde" }) end
  REVISA(type(lista) == "table" and lista[1] and lista[1].id == 880103, "el pin del jefe no enseña lo que suelta: " .. tostring(porque))
  adentro = false
  -- Segunda vuelta: al caer el último, ahora sí «¡Completaste!».
  avisos = {}
  entrar()
  for _, j in ipairs(JEFES) do pelear(j.enc, j.nombre, j.npc, j.nivel, j.pos, nil) end
  TIEMPO(3)
  REVISA(D.Hecha(KEY) ~= nil, "en la segunda vuelta la mazmorra no quedó hecha al caer el último")
  local ent = avisosCon("Entraste a")
  REVISA(#ent == 1 and tostring(ent[1].texto):find("3 jefes", 1, true), "la tarjeta de entrada no dice sus 3 jefes: " .. tostring(ent[1] and ent[1].texto))
  salir()
end)

PASO("R3: vencer a un jefe que los datos no traen no arma los jefes de todas las mazmorras", function()
  entrar()
  local armadas = {}
  local jefesReal = D.Jefes
  -- (las armadas enteras: «ligero» es lo que pide Hoy para el nivel, no el índice)
  D.Jefes = function(k, ligero) if not ligero then armadas[tostring(k)] = true end return jefesReal(k, ligero) end
  local c0 = os.clock()
  pelear(3099, "Un jefe nuevo", 250099, 18, { 0.6, 0.6 }, nil)
  local ms = (os.clock() - c0) * 1000
  D.Jefes = jefesReal
  local otras = {}
  for k in pairs(armadas) do if k ~= KEY then otras[#otras + 1] = k end end
  print(("   jefe nuevo: %.1f ms (pelea, fin y anuncio en el banco); jefes armados de otras mazmorras: %d"):format(ms, #otras))
  REVISA(#otras == 0, "al vencer a un jefe nuevo armó los jefes de " .. #otras .. " mazmorras más (" .. table.concat(otras, ", ", 1, math.min(5, #otras)) .. ")")
  local x = (D.AprendidasLeer and D.AprendidasLeer(KEY).jefes or {})[3099]
  REVISA(type(x) == "table" and x.npc == 250099, "no aprendió al jefe nuevo")
  salir()
end)

---------------------------------------------------------------------------
-- La manada (Red g)
---------------------------------------------------------------------------
local MN = NS_OF("Alfa_Manada")
local R = MN and MN.Red
local Ma = MN and MN.Aprende
if R and R.Escuchar then R.Escuchar() end
local F = N.FaccionLetra and N.FaccionLetra() or "H"
local function llega(texto, quien) FIRE_EVENT("CHAT_MSG_ADDON", "AlfaManada", texto .. "|^2|~" .. F, "GUILD", quien, "", "", 0, "") end

PASO("F4: lo que aprendes sale a tu hermandad y lo de dos lobos entra", function()
  -- Lo tuyo sale (después de la espera, fuera de la instancia).
  local salidos = {}
  CON(C_ChatInfo, { SendAddonMessage = function(_, t, c) salidos[#salidos + 1] = { t = t, c = c } end }, function()
    if Fa and Fa.Compartir then Fa.Compartir(KEY, 3001) end
    NOW = NOW + 400
    for _ = 1, 60 do if Ma and Ma.Salir then Ma.Salir() end for _ = 1, 10 do FIRE(R.motor, "OnUpdate", 0.2) end end
  end)
  local jefeSale = false
  for _, s in ipairs(salidos) do if s.t:find("^1g|j|3065|3001|250001|") then jefeSale = true end end
  REVISA(jefeSale, "el jefe aprendido no salió a la hermandad (1g|j|3065|3001|250001...)")
  -- Lo de la manada: dos lobos de otra mazmorra de Forever (el Sitio de Excavación, 2998).
  llega("1g|j|2998|3101|251001|1|9302|300|700|2|3102", "Ana-Reino")
  local a = D.AprendidasLeer and D.AprendidasLeer("excavation-site-wetlands") or {}
  REVISA(not (a.jefes and a.jefes[3101]), "un solo lobo bastó para aprender un jefe")
  llega("1g|j|2998|3101|251001|1|9302|300|700|2|3102", "Beto-Reino")
  a = D.AprendidasLeer and D.AprendidasLeer("excavation-site-wetlands") or {}
  local j = a.jefes and a.jefes[3101]
  REVISA(type(j) == "table" and j.npc == 251001 and j.ui == 9302 and j.f == 2, "dos lobos no bastaron para aprender el jefe y su lugar")
  REVISA(a.total == 2 and a.final == 3102, "dos lobos no bastaron para saber cuántos jefes tiene y el último")
  llega("1g|k|251001|880201|880202", "Ana-Reino")
  llega("1g|k|251001|880201", "Beto-Reino")
  local b = D.BotinVisto and D.BotinVisto(251001) or {}
  local tiene, sobra = false, false
  for _, e in ipairs(b) do if e.id == 880201 and e.manada then tiene = true end if e.id == 880202 then sobra = true end end
  REVISA(tiene and not sobra, "lo que soltó el jefe según dos lobos no quedó (o entró lo que dijo uno solo)")
  REVISA(Ma and Ma.diag and Ma.diag.malos == 0, "contó como malos mensajes buenos: " .. tostring(Ma and Ma.diag and Ma.diag.malos))
end)

---------------------------------------------------------------------------
-- F1: las misiones de Forever del registro
---------------------------------------------------------------------------
PASO("F1: una misión de Forever que ya llevabas: nivel, objetivos y dónde se hacen", function()
  REVISA(Ap and type(Ap.RevisarRegistro) == "function", "Alfa no aprende del registro de misiones")
  local QID = 99756 -- (1.8.3: era 88756, que ya es una misión real aprendida en los datos; este número no existe)
  local ob = { { type = "monster", numFulfilled = 0, numRequired = 6 }, { type = "item", numFulfilled = 0, numRequired = 3 } }
  local QL = C_QuestLog
  CON(QL, {
    GetNumQuestLogEntries = function() return 2, 1 end,
    GetInfo = function(i)
      if i == 1 then return { isHeader = true, title = "Los Humedales" } end
      if i == 2 then return { questID = QID, level = 24, isHeader = false } end
      return nil
    end,
    GetQuestObjectives = function(q) if q == QID then return ob end return {} end,
    GetQuestsOnMap = function(m) if m == 1437 then return { { questID = QID, x = 0.40, y = 0.60 } } end return {} end,
    IsComplete = function() return false end,
  }, function()
    Ap.Datos().m[QID] = nil
    FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
    TIEMPO(15)
    local m = Ap.Datos().m[QID]
    REVISA(type(m) == "table" and m.n == 24, "no aprendió el nivel de la misión del registro: " .. tostring(m and m.n))
    local o = m and m.ob or {}
    REVISA(o[1] == 1 and o[3] == 6 and o[4] == 2 and o[6] == 3, "no aprendió sus objetivos (matar 6, juntar 3): " .. table.concat(o, ","))
    REVISA(m and m.zo and m.zo[0] and m.zo[0][1], "no aprendió la zona donde el mapa del juego pone sus objetivos")
    -- Al avanzar: lo que cayó y lo que recibiste (dos veces cada uno: se da por bueno).
    for i = 1, 2 do
      xyAfuera = { 0.30 + i * 0.01, 0.55 }
      FIRE_EVENT("PARTY_KILL", "Player-1-00000001", "Creature-0-1-2-3-260001-000000000" .. i)
      ob[1].numFulfilled = i
      FIRE_EVENT("QUEST_LOG_UPDATE")
      TIEMPO(1)
      FIRE_EVENT("CHAT_MSG_LOOT", LOOT_ITEM_SELF:format("|cffffffff|Hitem:270001::::|h[Colmillo]|h|r"), "Lobato")
      ob[2].numFulfilled = i
      FIRE_EVENT("QUEST_LOG_UPDATE")
      TIEMPO(1)
    end
    m = Ap.Datos().m[QID]
    o = m and m.ob or {}
    REVISA(o[2] == 260001, "no aprendió qué hay que matar: " .. tostring(o[2]))
    REVISA(o[5] == 270001, "no aprendió qué objeto pide: " .. tostring(o[5]))
    REVISA(m and m.zo and m.zo[1] and m.zo[1][1], "no aprendió dónde se cumple el objetivo de matar")
    local r = AD and AD.Mision and AD.Mision(QID)
    REVISA(r and r.fuente == "aprendido" and r.lugaresObjetivo and r.lugaresObjetivo[1], "AlfaDatos.Mision no da los lugares de sus objetivos")
  end)
  -- Lo de dos lobos: el lugar de un objetivo de otra misión.
  llega("1g|z|88757|1|0|14900|300", "Ana-Reino")
  llega("1g|z|88757|1|0|14905|302", "Beto-Reino")
  local m2 = Ap.Datos().m[88757]
  REVISA(m2 and m2.zo and m2.zo[1] and m2.zo[1][1], "dos lobos no bastaron para aprender dónde se cumple un objetivo")
end)

---------------------------------------------------------------------------
-- B6: el consejo de cada jefe, dentro de la mazmorra
---------------------------------------------------------------------------
PASO("B6: el consejo del jefe sale adentro, con su nombre, y Lya lo encuentra por su número", function()
  local Aj = Mz.AntesDelJefe
  -- Un jefe de las Minas de la Muerte con consejos.
  local jefes = D.Jefes("deadmines") or {}
  local con
  for _, j in ipairs(jefes) do
    for _, c in ipairs(type(j.consejos) == "table" and j.consejos or {}) do
      if type(c) == "table" and c.rol == "tanque" and j.npc and not con then con = j end
    end
  end
  REVISA(con ~= nil, "las Minas de la Muerte no traen un jefe con consejos para el tanque")
  D.OlvidarTodo()
  if not con then return end
  -- Lya/Jefes.lua pide el consejo por el número del jefe («el 2 de 7»).
  local t = AlfaMazmorras and AlfaMazmorras.ConsejoJefe and AlfaMazmorras.ConsejoJefe("deadmines", con.indice, "tanque")
  REVISA(type(t) == "string" and t ~= "", "por su número (" .. tostring(con.indice) .. ") no encontró el consejo del jefe")
  local lya = AlfaLya
  local dichos, responde = {}, false
  CON(lya, { Decir = function(texto, o) dichos[#dichos + 1] = { texto = texto, o = o or {} } return responde end }, function()
    entrar(36, "Las Minas de la Muerte")
    if Aj and Aj.Olvidar then Aj.Olvidar() end
    N.Set(D.ID, "enVivoRol", "tanque")
    blanco = "Creature-0-1-36-1-" .. con.npc .. "-0000000099"
    FIRE_EVENT("PLAYER_TARGET_CHANGED")
    REVISA(#dichos >= 1, "al apuntar al jefe no le pidió nada a Lya")
    local d = dichos[1] or { o = {} }
    REVISA(d.o.enMazmorra == true, "le pidió a Lya hablar sin enMazmorra: adentro de la mazmorra ella no dice nada")
    -- Lya no pudo hablar: no queda «dicho»; la próxima vez que le apuntes, otra vez.
    blanco = nil FIRE_EVENT("PLAYER_TARGET_CHANGED")
    blanco = "Creature-0-1-36-1-" .. con.npc .. "-0000000099"
    FIRE_EVENT("PLAYER_TARGET_CHANGED")
    REVISA(#dichos >= 2, "Lya no habló y el consejo quedó como dicho: no se vuelve a intentar")
    responde = true
    blanco = nil FIRE_EVENT("PLAYER_TARGET_CHANGED")
    blanco = "Creature-0-1-36-1-" .. con.npc .. "-0000000099"
    FIRE_EVENT("PLAYER_TARGET_CHANGED")
    local n = #dichos
    blanco = nil FIRE_EVENT("PLAYER_TARGET_CHANGED")
    blanco = "Creature-0-1-36-1-" .. con.npc .. "-0000000099"
    FIRE_EVENT("PLAYER_TARGET_CHANGED")
    REVISA(#dichos == n, "ya lo dijo y lo repite cada vez que le apuntas")
    N.Set(D.ID, "enVivoRol", "auto")
  end)
  blanco = nil
  salir()
end)

---------------------------------------------------------------------------
-- N7: entrar es una sola tarjeta; «Descubriste a» con nombre; «antes de entrar», antes
---------------------------------------------------------------------------
PASO("N7: al entrar, una sola tarjeta útil (sus jefes, lo que hay para ti, lo que falta y el mapa)", function()
  local Pm = Mz.ParaMi
  local resumenReal = Pm and Pm.Resumen
  if Pm then Pm.Resumen = function() return "1 mejora para ti, de Rhahk'Zor." end end
  avisos = {}
  entrar(36, "Las Minas de la Muerte")
  TIEMPO(10)
  if Pm then Pm.Resumen = resumenReal end
  local deMazmorras = {}
  for _, a in ipairs(avisos) do
    local t = tostring(a.titulo or "")
    if t:find("Entraste a", 1, true) or t:find("Para ti en", 1, true) then deMazmorras[#deMazmorras + 1] = t end
  end
  REVISA(#deMazmorras == 1, "al entrar salieron " .. #deMazmorras .. " avisos de Mazmorras (uno solo): " .. table.concat(deMazmorras, " / "))
  local e = avisosCon("Entraste a")[1]
  REVISA(e and tostring(e.texto):find("Rhahk'Zor", 1, true), "la tarjeta de entrada no dice lo que hay para ti")
  REVISA(e and e.acciones and e.acciones[2] and e.acciones[2].texto == "Ver el mapa", "la tarjeta de entrada no trae «Ver el mapa»")
  salir()
end)

PASO("N7: «Descubriste a» lleva el nombre del jefe (el del encuentro si el juego aún no da el suyo)", function()
  N.Set(D.ID, "historia", true)
  N.Set(D.ID, "avisoDescubrir", true)
  D.OlvidarTodo()
  local jefes = D.Jefes("deadmines") or {}
  local j1 = jefes[1]
  REVISA(j1 and j1.encuentro, "las Minas no traen su primer jefe")
  if not j1 then return end
  local nombreReal = j1.nombre
  j1.nombre = nil -- (el juego aún no da su nombre)
  avisos = {}
  entrar(36, "Las Minas de la Muerte")
  pelear(j1.encuentro, "Rhahk'Zor", tonumber(j1.npc) or 644, 19, nil, nil)
  TIEMPO(2)
  j1.nombre = nombreReal
  REVISA(#avisosCon("Descubriste a ?") == 0, "dijo «Descubriste a ?»: " .. titulos())
  REVISA(#avisosCon("Descubriste a Rhahk'Zor") == 1, "no dijo «Descubriste a Rhahk'Zor»: " .. titulos())
  salir()
end)

PASO("N7: «Antes de entrar a X» sale al llegar a la entrada, antes de entrar (sin «Prepárame»)", function()
  local e = D.Entradas()["deadmines"]
  -- (el banco no pasa los lugares del mundo al mapa: la entrada, como la guarda el juego, en Páramos de Poniente)
  if type(e) == "table" and not e.m then e.m, e.x, e.y = 1436, 42.5, 71.7 end
  REVISA(type(e) == "table" and e.m and e.x, "la cuenta no guarda la entrada de las Minas")
  if not (type(e) == "table" and e.m) then return end
  print(("   entrada de las Minas: mapa %s (%s, %s), niveles %s-%s; tu nivel %s"):format(tostring(e.m), tostring(e.x), tostring(e.y),
    tostring(e.min), tostring(e.max), tostring(D.Nivel())))
  avisos = {}
  local zonaVieja, xyViejo = zonaAfuera, xyAfuera
  zonaAfuera, xyAfuera = e.m, { e.x / 100, e.y / 100 + 0.002 }
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  TIEMPO(12)
  zonaAfuera, xyAfuera = zonaVieja, xyViejo
  local antes = avisosCon("Antes de entrar a")
  REVISA(#antes == 1, "al llegar a la entrada no dijo (una vez) qué te falta antes de entrar: " .. titulos())
end)

---------------------------------------------------------------------------
-- B10: reiniciar
---------------------------------------------------------------------------
PASO("B10: «¿Reiniciar la mazmorra?» no sale muerto ni con alguien del grupo adentro", function()
  enGrupo, lider = true, true
  -- Caíste y liberaste el espíritu: apareces afuera como fantasma, el grupo sigue adentro.
  entrar(36, "Las Minas de la Muerte")
  avisos = {}
  muertoYo, companeroAdentro = true, true
  salir()
  REVISA(#avisosCon("Reiniciar la mazmorra") == 0, "ofreció reiniciar estando muerto (fantasma afuera)")
  -- Vivo, pero un compañero sigue adentro.
  muertoYo = false
  entrar(36, "Las Minas de la Muerte")
  avisos = {}
  salir()
  REVISA(#avisosCon("Reiniciar la mazmorra") == 0, "ofreció reiniciar con alguien del grupo todavía adentro")
  -- Todos afuera: sí.
  companeroAdentro = false
  entrar(36, "Las Minas de la Muerte")
  avisos = {}
  salir()
  REVISA(#avisosCon("Reiniciar la mazmorra") == 1, "con todos afuera ya no ofrece reiniciar: " .. titulos())
  enGrupo = false
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

for k, v in pairs(real) do rawset(_G, k, v) end
for k, v in pairs(cm) do CM[k] = v end
K.Aviso = avisoBase
PRUEBA_FIN()
