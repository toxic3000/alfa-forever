-- Banco: tu grupo o tu banda, persona por persona (1.7.7, frente G, B-5).
-- Lo carga run.py en todas las escenas, pero no cambia nada hasta que una
-- escena lo pide (o con BANCO_CLASES=1, que solo pone los colores de verdad):
-- cambiarlo para todos movería escenas que cuentan con un guerrero solo.
--
-- Antes el banco tenía 8 de 9 clases del mismo color y nadie con GUID propio:
-- no podía ver «dos cazadores se ven iguales». Aquí cada persona tiene nombre,
-- clase, GUID que no cambia y grupo de banda, y las fichas (party1..4,
-- raid1..40) se recorren como en el juego cuando alguien sale.
--
--   BANDA_COLORES()            RAID_CLASS_COLORS con los 9 colores de Forever
--                              (ChrClasses.db2 del juego instalado; BANCO_CLASES=1 lo hace al cargar)
--   BANDA(lista, op) -> B      lista = { { "Nombre", "CLASE", grupo = n }, ... }; la 1.ª persona eres tú.
--                              op.banda = true: banda aunque sean 5 o menos (de fábrica, con más de 5).
--                              op.secretos = { guid = true, clase = true }: los demás llegan secretos (tú no),
--                                como pasaría en el juego si la identidad fuera restringida.
--                              op.sinGuid = true: UnitGUID de los demás da nil (en JcJ puede no llegar).
--   B:Unidades()               las fichas en el orden del juego ({ "player", "party1", ... } o { "raid1", ... })
--   B:Unidad(nombre)           la ficha de hoy de esa persona ("player" para ti fuera de banda)
--   B:Guid(nombre)             su GUID (el mismo mientras exista)
--   B:Entra(p) / B:Sale(nombre) / B:Mover(nombre, grupo)
--                              cambian el grupo, acomodan los botones (como la cabecera segura) y
--                              disparan GROUP_ROSTER_UPDATE (op.eventoPrimero: el evento antes que los botones)
--   B:Botones(preparar, n)     n botones seguros con su ficha, como la cabecera; preparar(b) los arma
--                              (Curación: Cu.PrepararBoton). B:Acomodar() les vuelve a dar ficha.
--   B:Secretos(t)              cambia op.secretos a media escena
--   B:Quitar()                 devuelve las funciones de antes
--
-- La mezcla de clases de los compañeros de Toxic (informe 6 de la 1.7.7) para armar grupos al azar:
--   BANDA_MEZCLA, BANDA_AZAR(n, semilla) -> lista con tú (guerrero) + n - 1 al azar.

BANDA_COLORES_JUEGO = { -- ChrClasses.db2 (uint8), leído del juego instalado (informe 2 de la 1.7.7)
  WARRIOR = { 198, 155, 109 }, PALADIN = { 244, 140, 186 }, HUNTER = { 170, 211, 114 },
  ROGUE = { 255, 244, 104 }, PRIEST = { 255, 255, 255 }, SHAMAN = { 0, 112, 221 },
  MAGE = { 63, 199, 235 }, WARLOCK = { 135, 136, 238 }, DRUID = { 255, 124, 10 },
}
local NOMBRE_CLASE = { WARRIOR = "Guerrero", PALADIN = "Paladín", HUNTER = "Cazador", ROGUE = "Pícaro", PRIEST = "Sacerdote",
  SHAMAN = "Chamán", MAGE = "Mago", WARLOCK = "Brujo", DRUID = "Druida" }
local ID_CLASE = { WARRIOR = 1, PALADIN = 2, HUNTER = 3, ROGUE = 4, PRIEST = 5, SHAMAN = 7, MAGE = 8, WARLOCK = 9, DRUID = 11 }

function BANDA_COLORES()
  for c, v in pairs(BANDA_COLORES_JUEGO) do
    RAID_CLASS_COLORS[c] = { r = v[1] / 255, g = v[2] / 255, b = v[3] / 255,
      colorStr = string.format("ff%02x%02x%02x", v[1], v[2], v[3]) }
    LOCALIZED_CLASS_NAMES_MALE[c] = NOMBRE_CLASE[c]
  end
end
if os and os.getenv and os.getenv("BANCO_CLASES") == "1" then BANDA_COLORES() end

BANDA_MEZCLA = { PALADIN = 10, HUNTER = 13, SHAMAN = 8, ROGUE = 8, DRUID = 7, PRIEST = 7, WARLOCK = 6, WARRIOR = 5, MAGE = 4 }
local ORDEN_MEZCLA = { "PALADIN", "HUNTER", "SHAMAN", "ROGUE", "DRUID", "PRIEST", "WARLOCK", "WARRIOR", "MAGE" }

function BANDA_AZAR(n, semilla)
  local s = semilla or 177
  local function azar(m)
    s = (s * 1103515245 + 12345) % 2147483648
    return math.floor(s / 65536) % m
  end
  local bolsa = {}
  for _, c in ipairs(ORDEN_MEZCLA) do for _ = 1, BANDA_MEZCLA[c] do bolsa[#bolsa + 1] = c end end
  local lista = { { "Lobato", "WARRIOR", grupo = 1 } }
  for i = 2, n do
    lista[i] = { "Lobo" .. i, bolsa[azar(#bolsa) + 1], grupo = math.floor((i - 1) / 5) + 1 }
  end
  return lista
end

local guidSiguiente = 0
local FUNCIONES = { "UnitExists", "UnitName", "UnitClass", "UnitClassBase", "UnitGUID", "UnitIsUnit", "UnitIsPlayer",
  "IsInGroup", "IsInRaid", "GetNumGroupMembers", "GetRaidRosterInfo", "UnitInRaid", "UnitInParty", "UnitIsConnected",
  "UnitIsDeadOrGhost", "UnitIsGhost", "UnitHealth", "UnitHealthMax" }

local Banda = {}
Banda.__index = Banda

function BANDA(lista, op)
  local B = setmetatable({ op = op or {}, miembros = {}, antes = {}, botones = {} }, Banda)
  for _, p in ipairs(lista or {}) do B:_nuevo(p) end
  for _, n in ipairs(FUNCIONES) do B.antes[n] = rawget(_G, n) end
  B:_instalar()
  return B
end

function Banda:_nuevo(p)
  guidSiguiente = guidSiguiente + 1
  local m = { nombre = p[1] or p.nombre, clase = p[2] or p.clase, grupo = p.grupo or 1,
    guid = string.format("Player-1-%08X", 0x177000 + guidSiguiente), vida = p.vida or 100 }
  if #self.miembros == 0 then m.yo = true m.guid = "Player-1-0001" end
  self.miembros[#self.miembros + 1] = m
  return m
end

function Banda:EnBanda()
  if self.op.banda ~= nil then return self.op.banda and #self.miembros > 1 end
  return #self.miembros > 5
end

function Banda:Unidades()
  local out = {}
  if self:EnBanda() then
    for i = 1, #self.miembros do out[i] = "raid" .. i end
  else
    out[1] = "player"
    for i = 2, math.min(#self.miembros, 5) do out[i] = "party" .. (i - 1) end
  end
  return out
end

-- ficha -> persona
function Banda:_de(u)
  if type(u) ~= "string" then return nil end
  if u == "player" then return self.miembros[1] end
  local n = tonumber(u:match("^raid(%d+)$") or "")
  if n then return self:EnBanda() and self.miembros[n] or nil end
  n = tonumber(u:match("^party(%d+)$") or "")
  if n then return (not self:EnBanda()) and self.miembros[n + 1] or nil end
  return nil
end

function Banda:_por(nombre)
  for i, m in ipairs(self.miembros) do if m.nombre == nombre then return m, i end end
  return nil
end

function Banda:Unidad(nombre)
  local _, i = self:_por(nombre)
  if not i then return nil end
  if self:EnBanda() then return "raid" .. i end
  return i == 1 and "player" or ("party" .. (i - 1))
end

function Banda:Guid(nombre)
  local m = self:_por(nombre)
  return m and m.guid
end

function Banda:_secreto(m, que)
  if m.yo then return false end
  return type(self.op.secretos) == "table" and self.op.secretos[que] and true or false
end

function Banda:_instalar()
  local B = self
  local antes = self.antes
  local function sec(m, que, v)
    if v ~= nil and B:_secreto(m, que) then return SECRETO(v) end
    return v
  end
  UnitExists = function(u) if B:_de(u) then return true end return antes.UnitExists and antes.UnitExists(u) or false end
  UnitName = function(u)
    local m = B:_de(u)
    if m then return sec(m, "nombre", m.nombre), nil end
    return antes.UnitName and antes.UnitName(u)
  end
  UnitClass = function(u)
    local m = B:_de(u)
    if not m then return nil end
    return sec(m, "clase", NOMBRE_CLASE[m.clase] or m.clase), sec(m, "clase", m.clase), sec(m, "clase", ID_CLASE[m.clase] or 0)
  end
  UnitClassBase = function(u)
    local m = B:_de(u or "player")
    if not m then return nil end
    return sec(m, "clase", m.clase), sec(m, "clase", ID_CLASE[m.clase] or 0)
  end
  UnitGUID = function(u)
    local m = B:_de(u)
    if not m then return nil end
    if not m.yo and B.op.sinGuid then return nil end
    return sec(m, "guid", m.guid)
  end
  UnitIsUnit = function(a, b)
    local x, y = B:_de(a), B:_de(b)
    if x or y then return x ~= nil and x == y end
    return a == b
  end
  UnitIsPlayer = function(u) return B:_de(u) ~= nil end
  IsInGroup = function() return #B.miembros > 1 end
  IsInRaid = function() return B:EnBanda() end
  GetNumGroupMembers = function() return #B.miembros > 1 and #B.miembros or 0 end
  GetRaidRosterInfo = function(i)
    local m = B:EnBanda() and B.miembros[i]
    if not m then return nil end
    return m.nombre, m.yo and 2 or 0, m.grupo, 60, NOMBRE_CLASE[m.clase], m.clase, "", true, false, nil, nil, false
  end
  UnitInRaid = function(u)
    if not B:EnBanda() then return nil end
    local m = B:_de(u)
    for i, x in ipairs(B.miembros) do if x == m then return i end end
    return nil
  end
  UnitInParty = function(u) return (not B:EnBanda()) and B:_de(u) ~= nil end
  UnitIsConnected = function(u) local m = B:_de(u) if m then return not m.fuera end return true end
  UnitIsDeadOrGhost = function(u) local m = B:_de(u) return m and m.vida <= 0 or false end
  UnitIsGhost = function() return false end
  UnitHealth = function(u) local m = B:_de(u) return m and m.vida or 0 end
  UnitHealthMax = function() return 100 end
end

function Banda:Quitar()
  for n, f in pairs(self.antes) do rawset(_G, n, f) end
end

function Banda:Secretos(t)
  self.op.secretos = t
end

-- Como la cabecera segura: un botón por ficha, en orden; los que sobran, sin unidad.
function Banda:Botones(preparar, n)
  local us = self:Unidades()
  for i = 1, n or 40 do
    local b = self.botones[i]
    if not b then
      b = CreateFrame("Button", "AlfaBancoBanda" .. i, UIParent, "SecureActionButtonTemplate")
      b:SetSize(72, 30)
      b:SetAttribute("unit", us[i])
      if preparar then preparar(b) end
      self.botones[i] = b
    end
  end
  self:Acomodar()
  return self.botones
end

function Banda:Acomodar()
  local us = self:Unidades()
  for i, b in ipairs(self.botones) do
    -- Como SecureGroupHeader_Update: vuelve a poner la ficha de cada botón en cada cambio, aunque sea la
    -- misma (raid2 ahora es otra persona), y el juego dispara OnAttributeChanged en cada SetAttribute
    -- (el banco no lo dispara solo).
    b:SetAttribute("unit", us[i])
    FIRE(b, "OnAttributeChanged", "unit", us[i])
    if us[i] then b:Show() else b:Hide() end
  end
end

-- El botón que hoy muestra a esa persona.
function Banda:Boton(nombre)
  local u = self:Unidad(nombre)
  for _, b in ipairs(self.botones) do if b:GetAttribute("unit") == u then return b end end
  return nil
end

function Banda:_cambio()
  if self.op.eventoPrimero then
    FIRE_EVENT("GROUP_ROSTER_UPDATE")
    self:Acomodar()
  else
    self:Acomodar()
    FIRE_EVENT("GROUP_ROSTER_UPDATE")
  end
end

function Banda:Entra(p)
  local m = self:_nuevo(p)
  self:_cambio()
  return m
end

function Banda:Sale(nombre)
  local _, i = self:_por(nombre)
  if i and i > 1 then table.remove(self.miembros, i) end
  self:_cambio()
end

function Banda:Mover(nombre, grupo)
  local m = self:_por(nombre)
  if m then m.grupo = grupo end
  self:_cambio()
end

---------------------------------------------------------------------------
-- Qué tan distintos se ven dos colores: CIEDE2000 (la misma cuenta que tools/tonos.py).
-- BANDA_DE({ r, g, b }, { r, g, b }) -> ΔE00 (5 o menos: casi iguales a la vista).
---------------------------------------------------------------------------
local function lineal(c) if c <= 0.04045 then return c / 12.92 end return ((c + 0.055) / 1.055) ^ 2.4 end
function BANDA_LAB(c)
  local r, g, b = lineal(c[1]), lineal(c[2]), lineal(c[3])
  local X = (0.4124564 * r + 0.3575761 * g + 0.1804375 * b) / 0.95047
  local Y = 0.2126729 * r + 0.7151522 * g + 0.0721750 * b
  local Z = (0.0193339 * r + 0.1191920 * g + 0.9503041 * b) / 1.08883
  local function f(t) if t > (6 / 29) ^ 3 then return t ^ (1 / 3) end return t / (3 * (6 / 29) ^ 2) + 4 / 29 end
  local fx, fy, fz = f(X), f(Y), f(Z)
  return { 116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz) }
end
function BANDA_DE(c1, c2)
  local l1, l2 = BANDA_LAB(c1), BANDA_LAB(c2)
  local rad, deg = math.rad, math.deg
  local L1, a1, b1, L2, a2, b2 = l1[1], l1[2], l1[3], l2[1], l2[2], l2[3]
  local C1, C2 = math.sqrt(a1 * a1 + b1 * b1), math.sqrt(a2 * a2 + b2 * b2)
  local Cm = (C1 + C2) / 2
  local G = 0.5 * (1 - math.sqrt(Cm ^ 7 / (Cm ^ 7 + 25 ^ 7)))
  local a1p, a2p = (1 + G) * a1, (1 + G) * a2
  local C1p, C2p = math.sqrt(a1p * a1p + b1 * b1), math.sqrt(a2p * a2p + b2 * b2)
  local h1p = deg(math.atan2(b1, a1p)) % 360
  local h2p = deg(math.atan2(b2, a2p)) % 360
  local dLp, dCp = L2 - L1, C2p - C1p
  local dhp
  if C1p * C2p == 0 then dhp = 0
  elseif math.abs(h2p - h1p) <= 180 then dhp = h2p - h1p
  elseif h2p - h1p > 180 then dhp = h2p - h1p - 360
  else dhp = h2p - h1p + 360 end
  local dHp = 2 * math.sqrt(C1p * C2p) * math.sin(rad(dhp / 2))
  local Lpm, Cpm = (L1 + L2) / 2, (C1p + C2p) / 2
  local hpm
  if C1p * C2p == 0 then hpm = h1p + h2p
  elseif math.abs(h1p - h2p) <= 180 then hpm = (h1p + h2p) / 2
  elseif h1p + h2p < 360 then hpm = (h1p + h2p + 360) / 2
  else hpm = (h1p + h2p - 360) / 2 end
  local T = 1 - 0.17 * math.cos(rad(hpm - 30)) + 0.24 * math.cos(rad(2 * hpm)) + 0.32 * math.cos(rad(3 * hpm + 6)) - 0.20 * math.cos(rad(4 * hpm - 63))
  local dth = 30 * math.exp(-((hpm - 275) / 25) ^ 2)
  local RC = 2 * math.sqrt(Cpm ^ 7 / (Cpm ^ 7 + 25 ^ 7))
  local SL = 1 + (0.015 * (Lpm - 50) ^ 2) / math.sqrt(20 + (Lpm - 50) ^ 2)
  local SC, SH = 1 + 0.045 * Cpm, 1 + 0.015 * Cpm * T
  local RT = -math.sin(rad(2 * dth)) * RC
  return math.sqrt((dLp / SL) ^ 2 + (dCp / SC) ^ 2 + (dHp / SH) ^ 2 + RT * (dCp / SC) * (dHp / SH))
end

-- El color con que quedó pintada una barra (el banco no guarda SetStatusBarColor; esto lo
-- anota sin cambiar nada más). BANDA_LEER_BARRAS() una vez; BANDA_COLOR(barra) -> { r, g, b } | nil
-- (con lo secreto ya destapado, para medir).
function BANDA_LEER_BARRAS()
  if rawget(_G, "BANDA_LEYENDO") then return end
  BANDA_LEYENDO = true
  local idx = getmetatable(CreateFrame("StatusBar")).__index
  local FM = type(idx) == "table" and idx or nil
  if not FM then
    for i = 1, 20 do
      local n, v = debug.getupvalue(idx, i)
      if n == nil then break end
      if n == "Frame" then FM = v break end
    end
  end
  local antes = FM.SetStatusBarColor
  FM.SetStatusBarColor = function(self, r, g, b, a)
    rawset(self, "_alfaColor", { r, g, b, a })
    return antes(self, r, g, b, a)
  end
end
function BANDA_COLOR(barra)
  local c = barra and rawget(barra, "_alfaColor")
  if not c then return nil end
  local function v(x) if issecretvalue(x) then return SECRETO_VALOR(x) end return x end
  return { v(c[1]), v(c[2]), v(c[3]), v(c[4]) }, issecretvalue(c[1])
end
