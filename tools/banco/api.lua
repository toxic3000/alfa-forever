-- The game's API, as much as Alfa's windows need of it.
UIP = CreateFrame("Frame", "UIParent")
UIP._parent = nil
UIParent = UIP
WorldFrame = CreateFrame("Frame", "WorldFrame")
-- 1.3.8: el mundo no tiene padre y llena la pantalla, como en el juego.
WorldFrame:SetParent(nil)
WorldFrame:SetAllPoints()
UISpecialFrames = {}
ADDON_META, LOADED = {}, {}
local nsByAddon = {}
function NS_OF(name) nsByAddon[name] = nsByAddon[name] or {} return nsByAddon[name] end

NOW = 1000
function GetTime() return NOW end
function GetServerTime() return 1700000000 end
time = os.time
date = os.date
function GetLocale() return "esMX" end
-- Los nombres de las marcas de banda (globales del juego).
for i, n in ipairs({ "Estrella", "Círculo", "Diamante", "Triángulo", "Luna", "Cuadrado", "Cruz", "Calavera" }) do _G["RAID_TARGET_" .. i] = n end
function AlfaIdioma() return "esMX" end -- src/Alfa_Idioma (tools/build.py)
function GetRealmName() return "Forever" end
function GetNormalizedRealmName() return "Forever" end
function UnitName(u) if u == "player" then return "Lobato", nil end return nil end
function UnitLevel(u) return 23 end
function UnitEffectiveLevel(u) return 23 end
function UnitFactionGroup() return "Horde", "Horda" end
function UnitRace() return "Orco", "Orc", 2 end
function UnitClass() return "Guerrero", "WARRIOR", 1 end
function UnitClassBase() return "WARRIOR", 1 end
function UnitSex() return 2 end
function UnitGUID() return "Player-1-0001" end
function UnitXP() return 4200 end
function UnitXPMax() return 10000 end
function GetXPExhaustion() return 2000 end
function GetMaxPlayerLevel() return 60 end
function IsXPUserDisabled() return false end
function UnitExists(u) return u == "player" end
function UnitIsDeadOrGhost() return false end
function UnitAffectingCombat() return false end
function UnitOnTaxi() return false end
function IsInInstance() return false, "none" end
-- 1.3.9: quieto (0), corriendo 7, volando 7, nadando 4.72 (en combate y en mazmorras llega secreta).
function GetUnitSpeed() return 0, 7, 7, 4.72 end
function IsInGroup() return false end
function IsInRaid() return false end
function GetNumGroupMembers() return 0 end
function InCombatLockdown() return false end
function IsLoggedIn() return true end
-- Valores secretos simulados (1.3.7, arreglos). SECRETO(v) da un valor que se
-- porta como un secreto del juego dentro del código de Alfa: type() dice el
-- tipo de lo que esconde, issecretvalue() dice true, y compararlo (< > y ==
-- entre dos secretos), hacer cuentas, indexarlo (s:find), llamarlo, medirlo
-- (#), pasarlo a tonumber o a string.* truena con «secret». tostring y ..
-- dan otro secreto, como en el juego. Lua 5.1 no deja atrapar `if v`,
-- `not v` ni `v == true`: eso lo revisa prueba_137b_bugs.lua leyendo el
-- código. Los marcos del banco (mock.lua/api.lua) sí lo leen, como el juego.
-- SECRETOS_PRENDER({ "UnitIsAFK", ... }) hace que esas funciones den sus
-- respuestas en secreto; SECRETOS_APAGAR() las devuelve.
do
  local rtype, rtonumber, rtostring, getmt = type, tonumber, tostring, getmetatable
  local OCULTO = setmetatable({}, { __mode = "k" })
  local function deBanco(nivel)
    local info = debug.getinfo(nivel, "S")
    local s = info and info.source or ""
    return s == "@mock.lua" or s == "@api.lua" or s == "@dump.lua" or s == "@drive.lua" or s == "=[C]"
  end
  local function truena(que) error("attempt to " .. que .. " a secret value (banco)", 3) end
  local MT = {}
  local function nuevo(v)
    local p = newproxy(true)
    local mt = getmt(p)
    for k, f in pairs(MT) do mt[k] = f end
    OCULTO[p] = { v = v, t = rtype(v) }
    return p
  end
  -- (nivel 3: quien indexa; el 2 es esta misma función)
  MT.__index = function(_, k) if deBanco(3) then return nil end truena("index") end
  MT.__newindex = function() truena("index") end
  MT.__call = function() truena("call") end
  MT.__len = function() truena("get length of") end
  MT.__eq = function() truena("compare") end
  MT.__lt = function() truena("compare") end
  MT.__le = function() truena("compare") end
  for _, op in ipairs({ "__add", "__sub", "__mul", "__div", "__mod", "__pow", "__unm" }) do
    MT[op] = function() truena("perform arithmetic on") end
  end
  MT.__concat = function() return nuevo("<secreto>") end
  MT.__tostring = function() return "<secreto>" end
  function SECRETO(v) return nuevo(v) end
  function SECRETO_VALOR(p) local o = OCULTO[p] return o and o.v end
  function issecretvalue(v) return rtype(v) == "userdata" and OCULTO[v] ~= nil end
  function canaccessvalue(v) return not issecretvalue(v) end
  function type(v)
    local t = rtype(v)
    if t == "userdata" and OCULTO[v] then return OCULTO[v].t end
    return t
  end
  -- 1.3.9: como en el juego, tonumber de un número secreto da el mismo
  -- secreto (compararlo después truena: Rastreador.lua:1007); de otro tipo,
  -- truena. Nivel 3 = quien llama (el 2 es esta misma función).
  function tonumber(v, base)
    if rtype(v) == "userdata" and OCULTO[v] then
      if deBanco(3) then return nil end
      if OCULTO[v].t == "number" then return v end
      error("bad argument #1 to 'tonumber' (a secret value) (banco)", 2)
    end
    return rtonumber(v, base)
  end
  function tostring(v)
    if rtype(v) == "userdata" and OCULTO[v] and not deBanco(3) then return nuevo("<secreto>") end
    return rtostring(v)
  end
  local guardadas = {}
  -- 1.5.0 (C74): BANCO_SECRETOS=azar: cada respuesta sale en secreto o no, al
  -- azar (como el juego, que esconde unas sí y otras no según dónde estás), con
  -- una semilla fija (BANCO_SEMILLA, de fábrica 150): la misma corrida sale igual.
  local azar = os and os.getenv and os.getenv("BANCO_SECRETOS") == "azar"
  local semilla = tonumber(os and os.getenv and os.getenv("BANCO_SEMILLA") or "150") or 150
  SECRETOS_AZAR = azar
  SECRETOS_SEMILLA = semilla
  SECRETOS_AL_AZAR = 0
  local function toca()
    semilla = (semilla * 1103515245 + 12345) % 2147483648
    return math.floor(semilla / 65536) % 2 == 0
  end
  function SECRETOS_PRENDER(nombres)
    for _, n in ipairs(nombres) do
      local f = rawget(_G, n)
      if guardadas[n] == nil and rtype(f) == "function" then
        guardadas[n] = f
        rawset(_G, n, function(...)
          if azar and not toca() then return f(...) end
          if azar then SECRETOS_AL_AZAR = SECRETOS_AL_AZAR + 1 end
          local r = { f(...) }
          for i = 1, table.maxn(r) do if r[i] ~= nil then r[i] = nuevo(r[i]) end end
          return unpack(r, 1, table.maxn(r))
        end)
      end
    end
  end
  function SECRETOS_APAGAR()
    for n, f in pairs(guardadas) do rawset(_G, n, f) end
    guardadas = {}
  end
  -- 1.7.8 (guardianes, ficha 2): con BANCO_COMPARA_SECRETOS=1, run.py (tools/banco/compara.py) cambia
  -- `a ~= ""`, `a == "x"`, `a.b == c` del código de Alfa por __CMP(a, b, op). Como en el juego, comparar
  -- un secreto con algo que no es nil truena («attempt to compare ... secret»); Lua 5.1 no llama __eq
  -- entre tipos distintos y sin esto `secreto ~= ""` daba true callado (DatosPropios.lua:3646, 14/12).
  -- COMPARACIONES_SECRETAS cuenta las que tronaron (por si una escena las atrapa con pcall).
  COMPARACIONES_SECRETAS = 0
  function __CMP(a, b, op)
    if (a ~= nil and b ~= nil) and ((rtype(a) == "userdata" and OCULTO[a]) or (rtype(b) == "userdata" and OCULTO[b])) then
      COMPARACIONES_SECRETAS = COMPARACIONES_SECRETAS + 1
      error("attempt to compare a secret value (" .. (OCULTO[a] and OCULTO[a].t or rtype(a)) .. " " .. op .. " "
        .. (OCULTO[b] and OCULTO[b].t or rtype(b)) .. ") (banco: BANCO_COMPARA_SECRETOS)", 2)
    end
    if op == "==" then return a == b end
    return a ~= b
  end
end
function securecallfunction(fn, ...) return fn(...) end
function GetMoney() return 123456 end
function GetZoneText() return "Durotar" end
function GetRealZoneText() return "Durotar" end
function GetSubZoneText() return "" end
function GetMinimapZoneText() return "Durotar" end
function GetScreenWidth() return (PANTALLA_TAM()) end
function GetScreenHeight() return select(2, PANTALLA_TAM()) end
function GetPhysicalScreenSize() return PANTALLA_TAM() end
function GetCursorPosition() return 0, 0 end
function IsShiftKeyDown() return false end
function IsControlKeyDown() return false end
function IsAltKeyDown() return false end
function IsModifiedClick() return false end
function GetCVar() return "0" end
function GetCVarBool() return false end
function SetCVar() end
-- 1.5.9: el juego tiene dos timbres y no avisa si te equivocas. PlaySound toca
-- un SOUNDKIT (números chicos) y PlaySoundFile un archivo (su ruta o su FileDataID,
-- que pasa del medio millón). Pedido al que no es, no suena nada. Lo que se pide
-- queda en SONIDOS ({ id, canal, suena }): así una prueba oye si algo quedó mudo.
SONIDOS = {}
function SONIDO_PEDIDO(id, canal, suena)
  if #SONIDOS < 2000 then SONIDOS[#SONIDOS + 1] = { id = id, canal = canal, suena = suena and true or false } end
  if suena then return true, #SONIDOS end
  return nil
end
function PlaySound(id, canal) return SONIDO_PEDIDO(id, canal, type(id) == "number" and id > 0 and id < 500000) end
function PlaySoundFile(id, canal) return SONIDO_PEDIDO(id, canal, type(id) == "string" or (type(id) == "number" and id >= 500000)) end
function GetBindingKey() return nil end
function GetCurrentKeyBoardFocus() return nil end
function debugstack() return "" end
function debugprofilestop() return 0 end
function GetFramerate() return 60 end
function GetBuildInfo() return "1.60.1", "100", "Nov 1 2026", 16001 end
function GetAddOnMemoryUsage() return 1000 end
function UpdateAddOnMemoryUsage() end
function GetQuestDifficultyColor(level) return { r = 1, g = 0.8, b = 0 } end
function GetNumQuestLogEntries() return 0, 0 end
function GetQuestLogTitle() return nil end
function GetQuestsCompleted() return {} end
function IsQuestFlaggedCompleted() return false end
function GetItemInfo() return nil end
function GetItemIcon() return nil end
function GetSpellInfo() return nil end
function GetSpellTexture() return nil end
function GetContainerNumSlots() return 0 end
function GetInventoryItemID() return nil end
function GetInventoryItemLink() return nil end
function GetNumSkillLines() return 0 end
function GetProfessions() return nil end
function GetTalentInfo() return nil end
function GetNumTalentTabs() return 0 end
function GetNumTalents() return 0 end
function GetActiveTalentGroup() return 1 end
function HasPetUI() return false end
function GetBindLocation() return "Orgrimmar" end
function CanEditMacros() return false end
function ReloadUI() end
function EnableAddOn() end
function DisableAddOn() end
function GetNumAddOns() local n = 0 for _ in pairs(ADDON_META) do n = n + 1 end return n end
function IsAddOnLoaded(name) return LOADED[name] and true or false end
function GetAddOnMetadata(name, field) local m = ADDON_META[name] return m and m[field] end
function tContains(t, v) for _, x in ipairs(t) do if x == v then return true end end return false end
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
tinsert, tremove = table.insert, table.remove
format, strfind, strsub, strlower, strupper, strlen, strrep, strbyte, strchar, gsub, strmatch, gmatch =
  string.format, string.find, string.sub, string.lower, string.upper, string.len, string.rep, string.byte, string.char, string.gsub, string.match, string.gmatch
floor, ceil, abs, max, min, sqrt, random = math.floor, math.ceil, math.abs, math.max, math.min, math.sqrt, math.random
sort, getn = table.sort, table.getn
function strtrim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
function strsplit(sep, s, n)
  local t = {}
  for p in (tostring(s) .. sep):gmatch("(.-)" .. sep:gsub("%p", "%%%0")) do t[#t + 1] = p end
  return unpack(t)
end
function strjoin(sep, ...) return table.concat({ ... }, sep) end
function strconcat(...) return table.concat({ ... }) end
-- 1.5.0: la biblioteca bit de verdad (como la del juego, LuaBitOp: 32 bits y el
-- resultado con signo). Antes daba siempre 0 y las máscaras (razas, clases,
-- banderas) no cerraban nada en el banco.
do
  local floor = math.floor
  local M32 = 4294967296
  local function u32(x) x = floor(tonumber(x) or 0) % M32 if x < 0 then x = x + M32 end return x end
  local function con_signo(x) if x >= 2147483648 then return x - M32 end return x end
  local function op2(a, b, f)
    local r, p = 0, 1
    for _ = 1, 32 do
      local ra, rb = a % 2, b % 2
      if f(ra, rb) then r = r + p end
      a, b, p = (a - ra) / 2, (b - rb) / 2, p * 2
    end
    return r
  end
  local function y(ra, rb) return ra == 1 and rb == 1 end
  local function o(ra, rb) return ra == 1 or rb == 1 end
  local function ox(ra, rb) return ra ~= rb end
  local function junta(f, ...)
    local n = select("#", ...)
    local r = u32((select(1, ...)))
    for i = 2, n do r = op2(r, u32((select(i, ...))), f) end
    return con_signo(r)
  end
  bit = {
    tobit = function(x) return con_signo(u32(x)) end,
    band = function(...) return junta(y, ...) end,
    bor = function(...) return junta(o, ...) end,
    bxor = function(...) return junta(ox, ...) end,
    bnot = function(x) return con_signo(M32 - 1 - u32(x)) end,
    lshift = function(x, n) return con_signo(u32(u32(x) * 2 ^ (floor(n) % 32))) end,
    rshift = function(x, n) return con_signo(floor(u32(x) / 2 ^ (floor(n) % 32))) end,
    arshift = function(x, n)
      local v = con_signo(u32(x))
      return con_signo(u32(floor(v / 2 ^ (floor(n) % 32))))
    end,
  }
end
function CopyTable(t) local o = {} for k, v in pairs(t) do o[k] = type(v) == "table" and CopyTable(v) or v end return o end
function Mixin(o, ...) for i = 1, select("#", ...) do for k, v in pairs((select(i, ...))) do o[k] = v end end return o end
function CreateFromMixins(...) return Mixin({}, ...) end
function CreateColor(r, g, b, a) return { r = r, g = g, b = b, a = a, GetRGB = function(self) return self.r, self.g, self.b end, GetRGBA = function(self) return self.r, self.g, self.b, self.a end } end
RAID_CLASS_COLORS = { WARRIOR = { r = 0.78, g = 0.61, b = 0.43, colorStr = "ffc79c6e" } }
for _, c in pairs({ "MAGE", "PRIEST", "ROGUE", "DRUID", "HUNTER", "SHAMAN", "PALADIN", "WARLOCK" }) do RAID_CLASS_COLORS[c] = { r = 0.5, g = 0.5, b = 0.9, colorStr = "ff8080e6" } end
ITEM_QUALITY_COLORS = {}
for q = 0, 7 do ITEM_QUALITY_COLORS[q] = { r = 0.6, g = 0.6, b = 0.6, hex = "|cff999999" } end
-- 1.7.7 (K3): como el juego, con la clase secreta el color sale con r, g, b secretos (se pueden
-- pasar a SetStatusBarColor/SetVertexColor, no leer). Antes daba nil y Alfa caía al verde.
C_ClassColor = { GetClassColor = function(f)
  if issecretvalue(f) then
    local c = RAID_CLASS_COLORS[SECRETO_VALOR(f)]
    return c and CreateColor(SECRETO(c.r), SECRETO(c.g), SECRETO(c.b), 1)
  end
  local c = RAID_CLASS_COLORS[f]
  return c and CreateColor(c.r, c.g, c.b, 1)
end }
LOCALIZED_CLASS_NAMES_MALE = { WARRIOR = "Guerrero" }
CLASS_ICON_TCOORDS = {}

-- Timers: run when the driver says. The tasks of Alfa's own clock (N.Cada,
-- N.Ticker: src/Alfa_Nucleo/Reloj.lua, 1.2.9) run once per round too, like
-- the game's tickers, unless a scene sets BANCO_RELOJ_REAL to drive that
-- clock by hand (FIRE(N.Reloj.marco, "OnUpdate", dt)).
local timers = {}
local function relojAlfa()
  if rawget(_G, "BANCO_RELOJ_REAL") then return false end
  local N = rawget(_G, "AlfaNucleo")
  local R = type(N) == "table" and N.Reloj
  if not (R and R.Adelantar) then return false end
  local ok, hay = pcall(R.Adelantar)
  if not ok then NOTE("reloj", hay) return false end
  return hay
end
---------------------------------------------------------------------------
-- 1.5.6 (C4): BANCO_PELEA=azar. Como BANCO_SECRETOS=azar: el banco entra y sale
-- de pelea solo, en momentos al azar (en cada vuelta de RUN_TIMERS, con la
-- semilla fija BANCO_SEMILLA: la misma corrida sale igual), encima de lo que la
-- escena ya haga (su InCombatLockdown se envuelve: pelea = la suya o la del azar).
-- Lo que importa es que nada truene ni se bloquee al empezar o terminar una pelea
-- a media tarea (el bloqueo real de la 1.5.0 vino de un evento, no de un clic):
-- un error de Lua o un ADDON_ACTION_BLOCKED fallan; lo que la escena esperaba ver
-- y no salió (porque en pelea Alfa lo dejó para después) sale como AVISO.
---------------------------------------------------------------------------
PELEA_AZAR = os and os.getenv and os.getenv("BANCO_PELEA") == "azar" or false
PELEA_CAMBIOS, PELEA_AVISOS = 0, 0
local pelearAlAzar
do
  local enPelea = false
  local semilla = tonumber(os and os.getenv and os.getenv("BANCO_SEMILLA") or "156") or 156
  local function toca(cada)
    semilla = (semilla * 1103515245 + 12345) % 2147483648
    return math.floor(semilla / 65536) % cada == 0
  end
  local basePelea, baseCombate
  local envPelea, envCombate
  envPelea = function() return enPelea or (basePelea and basePelea() and true) or false end
  envCombate = function(u, ...) if u == "player" and enPelea then return true end return baseCombate and baseCombate(u, ...) end
  -- ¿g ya nos llama por dentro? (otra envoltura encima de la nuestra, como la de
  -- SECRETOS_PRENDER: envolverla otra vez daría vueltas sin fin)
  local function contiene(g, objetivo, hondo)
    if g == objetivo then return true end
    if type(g) ~= "function" or hondo > 3 then return false end
    for i = 1, 30 do
      local n, v = debug.getupvalue(g, i)
      if not n then break end
      if v == objetivo or (type(v) == "function" and contiene(v, objetivo, hondo + 1)) then return true end
    end
    return false
  end
  local function envolver()
    local p, c = rawget(_G, "InCombatLockdown"), rawget(_G, "UnitAffectingCombat")
    if not contiene(p, envPelea, 0) then basePelea = p rawset(_G, "InCombatLockdown", envPelea) end
    if not contiene(c, envCombate, 0) then baseCombate = c rawset(_G, "UnitAffectingCombat", envCombate) end
  end
  -- Cuando la escena termina SU pelea, la del azar también (el juego nunca avisa
  -- PLAYER_REGEN_ENABLED con el candado de la pelea puesto).
  if PELEA_AZAR then
    local disparar = FIRE_EVENT
    FIRE_EVENT = function(ev, ...)
      if ev == "PLAYER_REGEN_ENABLED" then enPelea = false end
      return disparar(ev, ...)
    end
  end
  pelearAlAzar = function()
    if not PELEA_AZAR then return end
    envolver()
    -- (en la pelea de la escena no se toca nada: ella la empieza y la termina)
    if basePelea and basePelea() then return end
    -- (fuera de pelea, 1 de cada 6 vueltas entra; adentro, 1 de cada 3 sale)
    if not toca(enPelea and 3 or 6) then return end
    PELEA_CAMBIOS = PELEA_CAMBIOS + 1
    if enPelea then
      enPelea = false
      FIRE_EVENT("PLAYER_REGEN_ENABLED")
    else
      FIRE_EVENT("PLAYER_REGEN_DISABLED")
      enPelea = true
    end
  end
  -- La escena terminó: fuera de pelea, como al salir del juego.
  function PELEA_AZAR_FIN()
    if enPelea then enPelea = false FIRE_EVENT("PLAYER_REGEN_ENABLED") end
  end
  if PELEA_AZAR then
    local nota = NOTE
    NOTE = function(donde, e)
      local m = tostring(e)
      if tostring(donde):find("^paso ") or donde == "ADDON_ACTION_BLOCKED" or m:find("%.lua:%d+:") or m:find("traceback") then
        return nota(donde, e)
      end
      PELEA_AVISOS = PELEA_AVISOS + 1
      if PELEA_AVISOS <= 5 then print("AVISO pelea al azar (" .. tostring(donde) .. "): " .. m:sub(1, 200)) end
    end
  end
end

---------------------------------------------------------------------------
-- 1.5.6 (C5): el reloj fiel, opcional. De fábrica el banco corre cada
-- C_Timer.After en la siguiente vuelta de RUN_TIMERS sin esperar sus segundos, y
-- el reloj de Alfa una vez por vuelta: las pruebas cuentan bien el total, pero no
-- ven ráfagas (18 globos de Lya en 26 s que en el juego son 2 por minuto). Con
-- BANCO_TEMPORIZADORES_REALES=1 (entorno) o RELOJ_FIEL() desde la escena, cada
-- temporizador espera sus segundos de verdad (los de GetTime) y el reloj de Alfa
-- anda con su OnUpdate (BANCO_RELOJ_REAL). El tiempo lo mueven TIEMPO_CORTO(s) (NOW
-- y los OnUpdate en pasos de 0,05 s: lo más fiel) y RUN_TIMERS(n) (n segundos de
-- uno en uno). TIEMPO(s) son s segundos más los 2 de su RUN_TIMERS.
---------------------------------------------------------------------------
local fiel, colaFiel = false, {}
RELOJ_FIEL_ACTIVO = false
-- (1.5.7, H6) «reloj archivo:línea» de cada temporizador, armada una vez por función.
local clavesReloj = setmetatable({}, { __mode = "k" })
local function claveReloj(fn)
  local k = clavesReloj[fn]
  if not k then k = "reloj " .. PERFIL_CLAVE(fn) clavesReloj[fn] = k end
  return k
end
local colaOtra, corriendoFiel = {}, false
local function nuevoTimer(fn)
  local t = { fn = fn }
  t.Cancel = function(self) self.cancelled = true end
  t.IsCancelled = function(self) return self.cancelled end
  return t
end
local function programar(t, s) t.cuando = NOW + (tonumber(s) or 0) colaFiel[#colaFiel + 1] = t return t end
local function correrFiel()
  -- (lo que alguien guardó de C_Timer antes de prender el reloj fiel sigue cayendo en
  -- la cola instantánea: pasa a la fiel con su espera)
  if #timers > 0 then
    local viejos = timers
    timers = {}
    for _, t in ipairs(viejos) do if not t.cancelled then programar(t, t.s) end end
  end
  -- (1.5.7, H6: dos colas que se turnan, sin una tabla nueva por cuadro; y cada temporizador
  -- medido con su clave, como en RUN_TIMERS: antes el perfil solo veía el OnUpdate del motor)
  local lista = colaFiel
  local turno = not corriendoFiel
  if turno then colaFiel, colaOtra = colaOtra, nil else colaFiel = {} end
  corriendoFiel = true
  for i = 1, #lista do
    local t = lista[i]
    if not t.cancelled then
      if t.cuando <= NOW + 1e-6 then
        local clave = PERFIL_ON and claveReloj(t.fn)
        local m0, t0 = PERFIL_ON and PERFIL_MARCA(), PERFIL_ON and PERFIL_RELOJ()
        local ok, e = pcall(t.fn, t)
        if t0 then PERFIL_SUMAR(clave, PERFIL_RELOJ() - t0, m0) end
        if not ok then BANCO_ERROR("timer", e) end
        if t.ticker and not t.cancelled then
          t.veces = t.veces and (t.veces - 1) or nil
          if not t.veces or t.veces > 0 then programar(t, t.intervalo) end
        end
      else
        colaFiel[#colaFiel + 1] = t
      end
    end
  end
  if turno then
    for i = #lista, 1, -1 do lista[i] = nil end
    colaOtra = lista
    corriendoFiel = false
  end
end
function RELOJ_FIEL()
  if fiel then return end
  fiel = true
  RELOJ_FIEL_ACTIVO = true
  BANCO_RELOJ_REAL = true
  C_Timer.After = function(s, fn) programar(nuevoTimer(fn), s) end
  C_Timer.NewTimer = function(s, fn) return programar(nuevoTimer(fn), s) end
  C_Timer.NewTicker = function(s, fn, veces)
    local t = nuevoTimer(fn)
    t.ticker, t.intervalo, t.veces = true, tonumber(s) or 0, tonumber(veces)
    return programar(t, s)
  end
  local motor = CreateFrame("Frame", nil, UIParent)
  motor:Show()
  motor:SetScript("OnUpdate", function() correrFiel() end)
  correrFiel()
end
-- Cuántos temporizadores esperan en el reloj fiel (para las pruebas).
function RELOJ_FIEL_PENDIENTES()
  local n = 0
  for _, t in ipairs(colaFiel) do if not t.cancelled then n = n + 1 end end
  return n
end

function RUN_TIMERS(n)
  if fiel then
    for _ = 1, n or 5 do
      NOW = NOW + 1
      pelearAlAzar()
      correrFiel()
      local Nu = rawget(_G, "AlfaNucleo")
      local m = type(Nu) == "table" and type(Nu.Reloj) == "table" and Nu.Reloj.marco
      if m then FIRE(m, "OnUpdate", 1) end
    end
    return
  end
  for _ = 1, n or 5 do
    pelearAlAzar()
    local list = timers
    timers = {}
    NOW = NOW + 1
    for _, t in ipairs(list) do
      if not t.cancelled then
        -- (1.5.7, H6: la clave antes de la marca de memoria: armarla es basura del banco)
        local clave = PERFIL_ON and claveReloj(t.fn)
        local m0, t0 = PERFIL_ON and PERFIL_MARCA(), PERFIL_ON and PERFIL_RELOJ()
        local ok, e = pcall(t.fn, t)
        if t0 then PERFIL_SUMAR(clave, PERFIL_RELOJ() - t0, m0) end
        if not ok then BANCO_ERROR("timer", e) end
        if t.ticker and not t.cancelled then timers[#timers + 1] = t end
      end
    end
    local m1, t1 = PERFIL_ON and PERFIL_MARCA(), PERFIL_ON and PERFIL_RELOJ()
    local hay = relojAlfa()
    if t1 then PERFIL_SUMAR("reloj N.Reloj (todo)", PERFIL_RELOJ() - t1, m1) end
    if #timers == 0 and not hay then break end
  end
end
C_Timer = {
  -- (1.5.6: cada uno guarda su espera, s, por si después se prende el reloj fiel)
  After = function(s, fn) timers[#timers + 1] = { fn = fn, s = s } end,
  NewTimer = function(s, fn) local t = { fn = fn, s = s } t.Cancel = function(self) self.cancelled = true end t.IsCancelled = function(self) return self.cancelled end timers[#timers + 1] = t return t end,
  NewTicker = function(s, fn, veces) local t = { fn = fn, ticker = true, s = s, intervalo = tonumber(s) or 0, veces = tonumber(veces) } t.Cancel = function(self) self.cancelled = true end t.IsCancelled = function(self) return self.cancelled end timers[#timers + 1] = t return t end,
}
if os and os.getenv and os.getenv("BANCO_TEMPORIZADORES_REALES") then RELOJ_FIEL() end

-- 1.7.1: las teclas de las bolsas (B, Mayús+B...) existen al cargar, como en el juego: así Alfa las sigue
-- (Alfa_Bolsas/Reemplazo.lua) y una escena puede pulsarlas. Las de mentira de mancha.lua van aparte.
for _, n in ipairs({ "ToggleAllBags", "ToggleBackpack", "ToggleBag", "OpenAllBags", "OpenAllBagsMatchingContext",
  "OpenBackpack", "OpenBag", "CloseAllBags", "CloseBackpack" }) do
  if rawget(_G, n) == nil then rawset(_G, n, function() end) end
end

-- hooksecurefunc(table?, name, fn)
function hooksecurefunc(t, name, fn)
  if type(t) == "string" then t, name, fn = _G, t, name end
  local orig = t[name]
  if type(orig) ~= "function" then return end
  t[name] = function(...)
    local r = { orig(...) }
    fn(...)
    return unpack(r)
  end
end

-- 1.4.0 (revisión): una carpeta del dist existe aunque no se haya cargado (los
-- paquetes a pedido). BANCO_SIN_ADDON[nombre] = "falta" | "apagado" la quita o
-- la apaga para una prueba (una instalación a medias).
BANCO_SIN_ADDON = BANCO_SIN_ADDON or {}
function BANCO_EXISTE(n)
  if type(n) ~= "string" or BANCO_SIN_ADDON[n] == "falta" then return nil end
  local m = ADDON_META[n]
  if m then return m.LoadOnDemand == "1" and "1" or "0" end
  local r = PY_ADDON_EXISTS and PY_ADDON_EXISTS(n)
  if type(r) ~= "string" or r == "" then return nil end
  return r
end

C_AddOns = {
  GetAddOnMetadata = GetAddOnMetadata,
  IsAddOnLoaded = function(n) return LOADED[n] and true or false, LOADED[n] and true or false end,
  GetNumAddOns = GetNumAddOns,
  GetAddOnInfo = function(n)
    if type(n) == "number" then -- (1.3.9) por número, como en el juego: en orden alfabético
      local l = {}
      for k in pairs(ADDON_META) do l[#l + 1] = k end
      table.sort(l)
      n = l[n]
    end
    local m = n and ADDON_META[n] if not m then return nil end return n, m.Title, m.Notes, true, nil, "INSECURE", false end,
  GetAddOnEnableState = function(n) if BANCO_SIN_ADDON[n] then return 0 end return BANCO_EXISTE(n) and 2 or 0 end,
  IsAddOnLoadOnDemand = function(n) return BANCO_EXISTE(n) == "1" end,
  LoadAddOn = function(n) if BANCO_SIN_ADDON[n] then return false, BANCO_SIN_ADDON[n] == "apagado" and "DISABLED" or "MISSING" end if coroutine.running() and PY_ADDON_FILES and not LOADED[n] then return BANCO_CARGAR(n) end if PERFIL_ON and not LOADED[n] then PERFIL_PIDIO = PERFIL_PIDIO or {}; local t0 = PERFIL_RELOJ(); local ok = PY_LOAD_ADDON(n); PERFIL_PIDIO[#PERFIL_PIDIO + 1] = { n, PERFIL_RELOJ() - t0, debug.traceback("", 2) }; return ok, (not ok) and "MISSING" or nil end if PY_LOAD_ADDON then local ok = PY_LOAD_ADDON(n) return ok, (not ok) and "MISSING" or nil end return false, "MISSING" end,
  EnableAddOn = function() end, DisableAddOn = function() end,
  DoesAddOnExist = function(n) if BANCO_SIN_ADDON[n] == "falta" then return false end return BANCO_EXISTE(n) ~= nil end,
}
BANCO_ZONAS = {[1411] = "Durotar", [1412] = "Mulgore", [1413] = "Los Baldíos", [1414] = "Kalimdor", [1415] = "Reinos del Este", [1416] = "Montañas de Alterac", [1417] = "Tierras Altas de Arathi", [1418] = "Tierras Inhóspitas", [1419] = "Las Tierras Devastadas", [1420] = "Claros de Tirisfal", [1421] = "Bosque de Argénteos", [1422] = "Tierras de la Peste del Oeste", [1423] = "Tierras de la Peste del Este", [1424] = "Laderas de Trabalomas", [1425] = "Tierras del Interior", [1426] = "Dun Morogh", [1427] = "La Garganta de Fuego", [1428] = "Las Estepas Ardientes", [1429] = "Bosque de Elwynn", [1430] = "Paso de la Muerte", [1431] = "Bosque del Ocaso", [1432] = "Loch Modan", [1433] = "Montañas Crestagrana", [1434] = "Vega de Tuercespina", [1435] = "Pantano de las Penas", [1436] = "Páramos de Poniente", [1437] = "Los Humedales", [1438] = "Teldrassil", [1439] = "Costa Oscura", [1440] = "Vallefresno", [1441] = "Las Mil Agujas", [1442] = "Sierra Espolón", [1443] = "Desolace", [1444] = "Feralas", [1445] = "Marjal Revolcafango", [1446] = "Tanaris", [1447] = "Azshara", [1448] = "Frondavil", [1449] = "Cráter de Un'Goro", [1450] = "Claro de la Luna", [1451] = "Silithus", [1452] = "Cuna del Invierno", [1453] = "Ventormenta", [1454] = "Orgrimmar", [1455] = "Forjaz", [1456] = "Cima del Trueno", [1457] = "Darnassus", [1458] = "Entrañas"}
-- Un mundo chico pero de verdad para el mapa de Alfa: Azeroth (947) con sus dos
-- continentes y todas sus zonas en una cuadrícula, cada una con su rectángulo y
-- sus mosaicos de arte. Así el mapa se dibuja en el banco y la prueba puede
-- navegarlo (zoom, arrastre, pines).
BANCO_MAPA = { [947] = { tipo = 0, r = { 0, 1, 0, 1 } },
  [1414] = { padre = 947, tipo = 2, r = { 0.03, 0.46, 0.08, 0.92 } },
  [1415] = { padre = 947, tipo = 2, r = { 0.54, 0.97, 0.08, 0.92 } } }
do
  local function repartir(cont, ids)
    local c = BANCO_MAPA[cont].r
    local n = #ids
    local cols = math.ceil(math.sqrt(n))
    local filas = math.ceil(n / cols)
    local w, h = (c[2] - c[1]) / cols, (c[4] - c[3]) / filas
    for i, id in ipairs(ids) do
      local col, fila = (i - 1) % cols, math.floor((i - 1) / cols)
      local l, t = c[1] + col * w, c[3] + fila * h
      BANCO_MAPA[id] = { padre = cont, tipo = 3, r = { l + w * 0.04, l + w * 0.96, t + h * 0.04, t + h * 0.96 } }
    end
  end
  repartir(1414, { 1411, 1412, 1413, 1438, 1439, 1440, 1441, 1442, 1443, 1444, 1445, 1446, 1447, 1448, 1449, 1450, 1451, 1452, 1454, 1456, 1457 })
  repartir(1415, { 1416, 1417, 1418, 1419, 1420, 1421, 1422, 1423, 1424, 1425, 1426, 1427, 1428, 1429, 1430, 1431, 1432, 1433, 1434, 1435, 1436, 1437, 1453, 1455, 1458 })
end
C_Map = {
  GetBestMapForUnit = function() return 1411 end,
  GetPlayerMapPosition = function() return { x = 0.5, y = 0.5, GetXY = function() return 0.5, 0.5 end } end,
  GetMapInfo = function(id)
    local m = BANCO_MAPA[id]
    return { mapID = id, name = BANCO_ZONAS[id] or (id == 947 and "Azeroth") or ("Zona " .. tostring(id)),
      mapType = m and m.tipo or 3, parentMapID = m and m.padre or 1414 }
  end,
  GetMapArtLayers = function(id)
    if not BANCO_MAPA[id] then return nil end
    return { { layerWidth = 1002, layerHeight = 668, tileWidth = 256, tileHeight = 256, minScale = 1, maxScale = 1 } }
  end,
  GetMapArtLayerTextures = function(id)
    if not BANCO_MAPA[id] then return nil end
    local t = {}
    for i = 1, 12 do t[i] = 100000 + id * 16 + i end
    return t
  end,
  GetMapChildrenInfo = function(id, tipo)
    local out = {}
    for hijo, m in pairs(BANCO_MAPA) do
      if m.padre == id and (tipo == nil or m.tipo == tipo) then
        out[#out + 1] = { mapID = hijo, mapType = m.tipo, name = BANCO_ZONAS[hijo] or tostring(hijo), parentMapID = id }
      end
    end
    table.sort(out, function(a, b) return a.mapID < b.mapID end)
    return out
  end,
  GetWorldPosFromMapPos = function() return nil end,
  GetMapRectOnMap = function(id, sobre)
    local m = BANCO_MAPA[id]
    if not m then return nil end
    if sobre == 947 or sobre == nil then return m.r[1], m.r[2], m.r[3], m.r[4] end
    local p = BANCO_MAPA[sobre]
    if not p then return nil end
    local w, h = p.r[2] - p.r[1], p.r[4] - p.r[3]
    return (m.r[1] - p.r[1]) / w, (m.r[2] - p.r[1]) / w, (m.r[3] - p.r[3]) / h, (m.r[4] - p.r[3]) / h
  end,
  GetMapLevels = function() return nil end,
}
C_Item = {
  GetItemIconByID = function() return 134400 end,
  GetItemQualityColor = function(q) return 0.6, 0.6, 0.6, "ff999999" end,
  GetItemInfo = function() return nil end,
  GetItemNameByID = function() return nil end,
  GetItemQualityByID = function() return 2 end,
  RequestLoadItemDataByID = function() end,
  IsItemDataCachedByID = function() return true end,
  DoesItemExistByID = function() return true end,
  GetItemCount = function() return 0 end,
}
-- 1.5.0 (bolsas en pelea, bug del juego real): en todo el banco la mochila trae cosas
-- (antes venía vacía: la ventana de las bolsas nunca armaba sus casillas protegidas,
-- ContainerFrameItemButtonTemplate, y nada protegido se tocaba en pelea). Una escena
-- puede cambiar BANCO_BOLSAS[bolsa][casilla] o BANCO_TAM[bolsa], o poner sus propias
-- funciones; las que no pone salen de GetContainerNumSlots y GetContainerItemInfo (las
-- suyas, si las puso). BANCO_BOLSAS_VACIAS=1 (entorno) las deja vacías.
do
  local vacias = os.getenv("BANCO_BOLSAS_VACIAS")
  BANCO_TAM = { [0] = 16 }
  BANCO_BOLSAS = { [0] = {} }
  if not (vacias and vacias ~= "" and vacias ~= "0") then
    for s, o in ipairs({ { 6948, 1 }, { 2589, 12 }, { 118, 3 }, { 4865, 1 }, { 2512, 200 }, { 159, 4 } }) do
      BANCO_BOLSAS[0][s] = { itemID = o[1], stackCount = o[2], quality = 1, isLocked = false, isBound = false,
        iconFileID = 134400, hyperlink = "|cffffffff|Hitem:" .. o[1] .. "::::::::|h[Objeto " .. o[1] .. "]|h|r" }
    end
  end
  local C
  local function info(b, s) local f = C.GetContainerItemInfo return f and f(b, s) end
  local function ranuras(b) local f = C.GetContainerNumSlots return tonumber(f and f(b)) or 0 end
  C = setmetatable({
    GetContainerNumSlots = function(b) return BANCO_TAM[b] or 0 end,
    GetContainerItemInfo = function(b, s) local t = BANCO_BOLSAS[b] return t and t[s] or nil end,
    GetContainerItemLink = function(b, s) local i = info(b, s) return type(i) == "table" and i.hyperlink or nil end,
    GetContainerItemID = function(b, s) local i = info(b, s) return type(i) == "table" and i.itemID or nil end,
    GetContainerNumFreeSlots = function(b)
      local n = 0
      for s = 1, ranuras(b) do if not info(b, s) then n = n + 1 end end
      return n, 0
    end,
    GetContainerItemQuestInfo = function() return { isQuestItem = false, isActive = false } end,
    GetContainerItemCooldown = function() return 0, 0, 0 end,
    ContainerIDToInventoryID = function(b) return b + 19 end,
  }, { __index = function() return function() return nil end end })
  C_Container = C
  GetContainerNumSlots = function(b) return ranuras(b) end
  C_NewItems = setmetatable({ IsNewItem = function() return false end }, { __index = function() return function() return nil end end })
end
C_Spell = { GetSpellInfo = function() return nil end, GetSpellTexture = function() return nil end, GetSpellName = function() return nil end, RequestLoadSpellData = function() end, DoesSpellExist = function() return false end, IsSpellDataCached = function() return true end }
C_QuestLog = {
  IsQuestFlaggedCompleted = function() return false end, IsOnQuest = function() return false end, GetLogIndexForQuestID = function() return nil end,
  GetNumQuestLogEntries = function() return 0, 0 end, GetInfo = function() return nil end, GetQuestObjectives = function() return {} end,
  ReadyForTurnIn = function() return false end, IsComplete = function() return false end, GetTitleForQuestID = function() return nil end,
  GetQuestIDForLogIndex = function() return nil end, IsQuestTrivial = function() return false end,
}
C_CreatureInfo = { GetRaceInfo = function(id) return { raceName = "Raza" .. id, clientFileString = "Orc" } end, GetClassInfo = function() return { className = "Guerrero", classFile = "WARRIOR" } end }
C_ChatInfo = { SendAddonMessage = function() end, RegisterAddonMessagePrefix = function() return true end, IsAddonMessagePrefixRegistered = function() return true end }
C_CVar = { GetCVar = function() return "0" end, SetCVar = function() end, GetCVarBool = function() return false end }
C_TooltipInfo = nil
C_Reputation = nil

-- 1.7.8 (guardianes, ficha 3): los globos del juego (C_TooltipInfo), a pedido. Hasta la 1.7.7 el banco no
-- tenía C_TooltipInfo y cinco lectores de globos nunca corrían (el nombre de un PNJ en DatosPropios, Bolsas
-- Abrir y BolsaNueva, la marca de misión de Combate, el equipo de Pesca); el error del 14/12 salió de uno.
--   GLOBOS_PRENDER({ secretos = true|false })   crea C_TooltipInfo (GetHyperlink, GetUnit, GetBagItem,
--                                               GetItemByID, GetInventoryItem); GLOBOS_APAGAR() lo quita
--   GLOBOS_BANCO[clave] = { { leftText, rightText, type, completed, leftColor, rightColor }, ... }
--     (o una función(clave, ...) que devuelve esas líneas). Claves: "pnj:<id>", "unit:<unidad>",
--     "item:<id>", "bag:<bolsa>:<casilla>", "inv:<ranura>", "link:<enlace tal cual>".
--     Sin clave, un globo sencillo: el nombre (de UnitName, GetItemInfo o «Criatura <id>»).
--   GLOBOS_SECRETOS = true: leftText y rightText llegan en secreto, la tabla y sus líneas no (como en una
--     mazmorra de Forever; SECRETOS_PRENDER volvía secreta la tabla entera, que no es lo que da el juego).
--   GLOBOS_PEDIDOS: lo que se pidió, en orden ({ que, clave }).
GLOBOS_BANCO, GLOBOS_SECRETOS, GLOBOS_PEDIDOS = {}, false, {}
do
  local function linea(l)
    local o = {}
    for k, v in pairs(l) do o[k] = v end
    -- (GLOBOS_SECRETOS puede ser una función: FIEL_MAZMORRA con BANCO_MAZMORRA_FIEL=1 calla solo dentro)
    if GLOBOS_SECRETOS == true or (type(GLOBOS_SECRETOS) == "function" and GLOBOS_SECRETOS()) then
      if o.leftText ~= nil then o.leftText = SECRETO(o.leftText) end
      if o.rightText ~= nil then o.rightText = SECRETO(o.rightText) end
    end
    return o
  end
  local function globo(que, clave, nombre, ...)
    if #GLOBOS_PEDIDOS < 5000 then GLOBOS_PEDIDOS[#GLOBOS_PEDIDOS + 1] = { que = que, clave = clave } end
    local l = GLOBOS_BANCO[clave]
    if type(l) == "function" then l = l(clave, ...) end
    if l == nil then
      if nombre == nil then return nil end
      l = { { leftText = nombre, type = 2 } }
    end
    local out = { type = 0, lines = {}, dataInstanceID = #GLOBOS_PEDIDOS }
    for i, x in ipairs(l) do out.lines[i] = linea(x) end
    return out
  end
  local function nombreObjeto(id)
    local f = rawget(_G, "GetItemInfo")
    local n = type(f) == "function" and f(id) or nil
    return type(n) == "string" and n or ("Objeto " .. tostring(id))
  end
  local function deBolsa(b, s)
    local C = rawget(_G, "C_Container")
    local i = C and C.GetContainerItemInfo and C.GetContainerItemInfo(b, s)
    return type(i) == "table" and i.itemID or nil
  end
  function GLOBOS_PRENDER(op)
    op = op or {}
    if op.secretos ~= nil then GLOBOS_SECRETOS = op.secretos and true or false end
    rawset(_G, "C_TooltipInfo", {
      GetHyperlink = function(enlace)
        local id = type(enlace) == "string" and enlace:match("^unit:Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)")
        if id then return globo("GetHyperlink", "pnj:" .. id, "Criatura " .. id, enlace) end
        local it = type(enlace) == "string" and enlace:match("item:(%d+)")
        if it then
          local l = GLOBOS_BANCO["link:" .. enlace] and ("link:" .. enlace) or ("item:" .. it)
          return globo("GetHyperlink", l, nombreObjeto(tonumber(it)), enlace)
        end
        return globo("GetHyperlink", "link:" .. tostring(enlace), nil, enlace)
      end,
      GetUnit = function(u)
        local n = rawget(_G, "UnitName")
        return globo("GetUnit", "unit:" .. tostring(u), type(n) == "function" and n(u) or nil, u)
      end,
      GetBagItem = function(b, s)
        local id = deBolsa(b, s)
        if GLOBOS_BANCO["bag:" .. tostring(b) .. ":" .. tostring(s)] or not id then
          return globo("GetBagItem", "bag:" .. tostring(b) .. ":" .. tostring(s), id and nombreObjeto(id), b, s)
        end
        return globo("GetBagItem", "item:" .. id, nombreObjeto(id), b, s)
      end,
      GetItemByID = function(id) return globo("GetItemByID", "item:" .. tostring(id), nombreObjeto(id), id) end,
      GetInventoryItem = function(u, ranura) return globo("GetInventoryItem", "inv:" .. tostring(ranura), nil, u, ranura) end,
    })
    return rawget(_G, "C_TooltipInfo")
  end
  function GLOBOS_APAGAR() rawset(_G, "C_TooltipInfo", nil) GLOBOS_SECRETOS = false end
end

DEFAULT_CHAT_FRAME = CreateFrame("Frame", "ChatFrame1")
-- Los marcos del chat con su pestaña, su fondo y su caja de escribir (Comodidades
-- los viste): de verdad, como en el juego.
NUM_CHAT_WINDOWS = 10
for i = 1, NUM_CHAT_WINDOWS do
  local cf = i == 1 and DEFAULT_CHAT_FRAME or CreateFrame("Frame", "ChatFrame" .. i)
  cf:SetSize(430, 120)
  cf:EnableMouse(true) -- 1.4.1: como el juego (enlaces y rueda del chat)
  cf:EnableMouseWheel(true)
  if i > 2 then cf:Hide() end
  CreateFrame("Frame", "ChatFrame" .. i .. "Background", cf)
  local tab = CreateFrame("Button", "ChatFrame" .. i .. "Tab", UIParent)
  tab:SetSize(80, 24)
  tab:CreateFontString("ChatFrame" .. i .. "TabText", "OVERLAY", "GameFontNormalSmall")
  if not _G["ChatFrame" .. i .. "EditBox"] then CreateFrame("EditBox", "ChatFrame" .. i .. "EditBox", cf) end
end
function DEFAULT_CHAT_FRAME:AddMessage(m) PRINTED = (rawget(_G, "PRINTED") or 0) + 1 end
GameTooltip = CreateFrame("Frame", "GameTooltip")
do
  local tip = GameTooltip
  function tip:SetOwner(o) self._owner = o end
  function tip:GetOwner() return self._owner end
  function tip:SetText() end
  function tip:AddLine() end
  function tip:AddDoubleLine() end
  function tip:NumLines() return 1 end
  function tip:ClearLines() end
  function tip:SetItemByID() end
  function tip:SetSpellByID() end
  function tip:SetHyperlink() end
  function tip:SetMinimumWidth() end
  function tip:SetPadding() end
end
ItemRefTooltip = CreateFrame("Frame", "ItemRefTooltip")
Minimap = CreateFrame("Frame", "Minimap")
Minimap:EnableMouse(true) -- 1.4.1: como el juego (clic para marcar, paso del ratón)
Minimap:EnableMouseWheel(true)
Minimap:SetSize(140, 140)
WorldMapFrame = CreateFrame("Frame", "WorldMapFrame")
ChatFrame1EditBox = CreateFrame("EditBox", "ChatFrame1EditBox")
StaticPopupDialogs = {}
SlashCmdList = {}
Enum = setmetatable({}, { __index = function(t, k) local v = setmetatable({}, { __index = function(_, kk) return 0 end }) rawset(t, k, v) return v end })
-- 1.7.8 (guardianes, ficha 3): los tipos de línea de los globos con sus números del juego (con 0 para todo,
-- la marca de misión de Combate confundía el título con el objetivo).
Enum.TooltipDataLineType = { None = 0, Blank = 1, UnitName = 2, GemSocket = 3, LearnableSpell = 6, UnitThreat = 7,
  QuestObjective = 8, SellPrice = 11, SpellName = 13, CurrencyTotal = 14, UnitOwner = 16, QuestTitle = 17, QuestPlayer = 18 }
KEY_BINDINGS_MAC = nil
FACTION_HORDE, FACTION_ALLIANCE = "Horda", "Alianza"
NUM_BAG_SLOTS = 4
NUM_TOTAL_EQUIPPED_BAG_SLOTS = 4
GetMoneyString = function(c) c = math.floor(tonumber(c) or 0) return (math.floor(c / 10000)) .. "g " .. (math.floor(c / 100) % 100) .. "s " .. (c % 100) .. "c" end
-- Los marcos del minimapa que Alfa viste (Comodidades): de verdad, no comodines,
-- para que el banco pruebe ese código como lo corre el juego.
MinimapCluster = CreateFrame("Frame", "MinimapCluster")
MinimapCluster:SetSize(192, 200)
MinimapCluster.ZoneTextButton = CreateFrame("Button", "MinimapZoneTextButton", MinimapCluster)
MinimapCluster.ZoneTextButton:SetSize(140, 16)
MinimapZoneText = MinimapCluster.ZoneTextButton:CreateFontString("MinimapZoneText", "OVERLAY", "GameFontNormal")
BACKPACK_CONTAINER = 0

-- Every other global: a stand-in that accepts indexing and calls.
local G = _G
GLOBAL_READS = {}
local WATCH = { ["UI\Picker.lua"] = true, ["UI\Lookup.lua"] = true, ["UI\Dungeons.lua"] = true }
local function watched()
  for lvl = 2, 4 do
    local info = debug.getinfo(lvl, "S")
    if not info then return nil end
    local src = info.source or ""
    for w in pairs(WATCH) do if src:find(w, 1, true) then return src end end
  end
  return nil
end
setmetatable(G, { __newindex = function(t, k, v)
  local src = watched()
  if src then GLOBAL_READS["WRITE " .. tostring(k) .. " @" .. src] = true end
  rawset(t, k, v)
end, __index = function(t, k)
  if type(k) ~= "string" then return nil end
  local src = watched()
  if src then GLOBAL_READS[tostring(k) .. " @" .. src] = true end
  -- Other addons are not loaded.
  if k:match("^Questie") or k == "TomTom" or k == "EllesmereUI" or k == "OpenMap" or k == "ElvUI" or k == "BugGrabber" or k == "RXPGuides"
    or k == "TSM_API" or k == "Auctionator" or k == "Details" or k == "WeakAuras" or k == "Bagnon" or k == "AdiBags" or k == "Baganator"
    or k == "Pawn" or k == "ZygorGuidesViewer" or k == "Plater" or k == "Leatrix_Plus" or k == "C_TooltipInfo" or k == "BackdropTemplateMixin"
    or k:match("^Alfa") then return nil end
  local c = COMODIN()
  rawset(t, k, c)
  return c
end })

-- (1.4.7, R67: geterrorhandler/seterrorhandler viven en mock.lua, como los del juego)

-- 1.4.0: cargar un addon a pedido desde una corrutina (el Codex por partes lo
-- pide desde una tarea de Alfa_Rutas/Tareas.lua). En el juego se puede; en el
-- banco, Python no debe volver a llamar a Lua mientras corre una corrutina
-- (lupa usa la pila equivocada: «tuple indices must be integers»), así que
-- Python solo da los archivos (PY_ADDON_FILES, run.py) y todo lo demás se hace
-- aquí, igual que run.py: load_addon. -> ok, motivo
function BANCO_CARGAR(n)
  local datos = PY_ADDON_FILES(n)
  if type(datos) ~= "string" or datos == "" then return false, "MISSING" end
  local pos = 1
  local function pedazo()
    local dos = datos:find(":", pos, true)
    local largo = tonumber(datos:sub(pos, dos - 1))
    local s = datos:sub(dos + 1, dos + largo)
    pos = dos + largo + 1
    return s
  end
  if not ADDON_META[n] then
    local meta = {}
    for par in (pedazo() .. "\2"):gmatch("(.-)\2") do
      local k, v = par:match("^(.-)\1(.*)$")
      if k then meta[k] = v end
    end
    ADDON_META[n] = meta
  else
    pedazo()
  end
  LOADED[n] = true
  local ns = NS_OF(n)
  while pos <= #datos do
    local ruta = pedazo()
    local src = pedazo()
    LOAD_FILE(ruta, src, n, ns)
  end
  FIRE_EVENT("ADDON_LOADED", n)
  return true
end

-- 1.4.9 (pendiente de la 1.4.8): los oyentes de N.Evento (AlfaBase.Evento,
-- motor/Alfa/Base/Eventos.lua) pasan todos por un solo marco y el perfil no
-- veía de quién era el tiempo. Con PERFIL_ON, en cuanto carga Eventos.lua (antes
-- de que el Núcleo copie N.Evento = B.Evento) cada oyente se envuelve con su
-- archivo y línea: «oyente EVENTO Alfa_Modulo\Archivo.lua:linea».
PERFIL_ENVUELTAS = setmetatable({}, { __mode = "k" })
local function envolverBaseEventos()
  local B = rawget(_G, "AlfaBase")
  if type(B) ~= "table" or type(B.Evento) ~= "function" or B._perfilEventos then return end
  B._perfilEventos = true
  local ev0, quitar0 = B.Evento, B.QuitarEvento
  local mapa = setmetatable({}, { __mode = "k" })
  local function envuelta(ev, fn)
    if type(fn) ~= "function" or PERFIL_ENVUELTAS[fn] then return fn end
    mapa[fn] = mapa[fn] or {}
    local w = mapa[fn][ev]
    if not w then
      local clave = "oyente " .. tostring(ev) .. " " .. PERFIL_CLAVE(fn)
      -- (1.5.7, H6: sin la tabla { fn(...) } por llamada, basura del banco cobrada al oyente)
      w = function(...) return PERFIL_MEDIR(clave, fn, ...) end
      PERFIL_ENVUELTAS[w] = true
      mapa[fn][ev] = w
    end
    return w
  end
  B.Evento = function(ev, fn) return ev0(ev, envuelta(ev, fn)) end
  if type(quitar0) == "function" then B.QuitarEvento = function(ev, fn) return quitar0(ev, envuelta(ev, fn)) end end
end
PERFIL_OYENTES_BASE = envolverBaseEventos

-- 1.7.8 (secretos): con BANCO_FUENTES=1 el banco guarda el código de cada archivo de Alfa que
-- carga (FUENTES_CARGADAS["Alfa_Nucleo/DatosPropios.lua"] = texto), para que una escena lea el
-- código que de verdad corre (con tools/falla_antes.py, el de antes) y no el de src/.
FUENTES_CARGADAS = (os and os.getenv and os.getenv("BANCO_FUENTES") == "1") and {} or nil
function LOAD_FILE(name, src, addon, ns)
  local fn, err = loadstring(src, "@" .. name)
  ARCHIVOS_CARGADOS = ARCHIVOS_CARGADOS or {}
  ARCHIVOS_CARGADOS[#ARCHIVOS_CARGADOS + 1] = name
  if FUENTES_CARGADAS and type(src) == "string" and not tostring(name):find("Alfa_Datos") and not tostring(name):find("Alfa_Senderos")
    and not tostring(name):find("Alfa_Guias") and not tostring(name):find("Alfa_Viajes") then
    FUENTES_CARGADAS[(tostring(name):gsub("\\", "/"))] = src
  end
  if not fn then NOTE(name, err) return end
  local t0 = PERFIL_RELOJ()
  local ok, e = xpcall(function() return fn(addon, ns) end, debug.traceback)
  if not ok then BANCO_ERROR("load " .. name, e) end
  if PERFIL_ON then
    PERFIL_CARGA = PERFIL_CARGA or {}
    PERFIL_CARGA[#PERFIL_CARGA + 1] = { name, PERFIL_RELOJ() - t0, addon }
    if name:find("Base[/\\]Eventos%.lua$") then envolverBaseEventos() end
    -- Los eventos del motor pasan por un solo marco: se envuelve cada
    -- manejador para saber de quién es el tiempo.
    -- (1.4.7: otra vez si alguien cambió ns.RegisterEvent después, como el
    -- puente de la base, Base/Puente.lua, que lo pone a AlfaBase.Evento)
    if type(ns) == "table" and type(ns.RegisterEvent) == "function" and ns._perfilEnvuelto ~= ns.RegisterEvent then
      local reg, unreg, mapa = ns.RegisterEvent, ns.UnregisterEvent, setmetatable({}, { __mode = "k" })
      local function envolver(ev, fn)
        if type(fn) ~= "function" then return fn end
        mapa[fn] = mapa[fn] or {}
        if not mapa[fn][ev] then
          local clave = "evento " .. ev .. " " .. PERFIL_CLAVE(fn)
          mapa[fn][ev] = function(...) return PERFIL_MEDIR(clave, fn, ...) end -- (1.5.7, H6)
          PERFIL_ENVUELTAS[mapa[fn][ev]] = true -- (1.4.9: el envoltorio de N.Evento no la cuenta dos veces)
        end
        return mapa[fn][ev]
      end
      ns.RegisterEvent = function(ev, fn) return reg(ev, envolver(ev, fn)) end
      ns._perfilEnvuelto = ns.RegisterEvent
      if type(ns.OnLogin) == "function" then
        local ol = ns.OnLogin
        ns.OnLogin = function(fn)
          if type(fn) ~= "function" then return ol(fn) end
          local clave = "OnLogin " .. PERFIL_CLAVE(fn)
          return ol(function(...) local t = PERFIL_RELOJ(); local r = { fn(...) }; PERFIL_SUMAR(clave, PERFIL_RELOJ() - t); return unpack(r) end)
        end
      end
      if unreg then ns.UnregisterEvent = function(ev, fn) return unreg(ev, envolver(ev, fn)) end end
    end
  end
end
