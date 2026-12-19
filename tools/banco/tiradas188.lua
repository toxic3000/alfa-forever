-- Ayudas de las pruebas 1.8.8 (grupo): un juego simulado con ventana de tirada, historial y banda de N jugadores.
-- Uso: local T = dofile("tools/banco/tiradas188.lua")   (después de PRUEBA_ENTRAR())
local N = AlfaNucleo
local Mz = NS_OF("Alfa_Mazmorras")
local Ti, Tt, VT, Hb = Mz.Tiradas, Mz.TarjetaTirada, Mz.VT, Mz.Historial
local T = { Ti = Ti, Tt = Tt, VT = VT, Hb = Hb }

local H = "|HlootHistory:%d|h[Botín]|h: "
local TEXTOS = {
  LOOT_ROLL_NEED = H .. "%s ha seleccionado necesidad para: %s",
  LOOT_ROLL_NEED_SELF = H .. "Has seleccionado Necesidad para: %s",
  LOOT_ROLL_GREED = H .. "%s ha seleccionado codicia para: %s",
  LOOT_ROLL_GREED_SELF = H .. "Has seleccionado Codicia para: %s",
  LOOT_ROLL_DISENCHANT = "%s ha seleccionado desencantar para: %s",
  LOOT_ROLL_PASSED = H .. "%s ha dejado pasar: %s",
  LOOT_ROLL_PASSED_SELF = H .. "Has dejado pasar: %s",
  LOOT_ROLL_ALL_PASSED = H .. "Todos han dejado pasar: %s",
  LOOT_ROLL_WON = H .. "%s ha ganado: %s",
  LOOT_ROLL_YOU_WON = H .. "Has ganado: %s",
  LOOT_ROLL_ROLLED_NEED = H .. "Tiro por necesidad - %d para %s por %s",
  LOOT_ROLL_ROLLED_GREED = H .. "Tiro por codicia - %d para %s por %s",
  LOOT_ROLL_ROLLED_DE = "Tiro por desencantar: %d para %s por %s",
  LOOT_ROLL_STARTED = H .. "%s",
  NEED = "Necesidad", GREED = "Codicia", PASS = "Pasar",
}
for g, t in pairs(TEXTOS) do rawset(_G, g, t) end
if Hb and Hb.Rearmar then Hb.Rearmar() end
function T.linea(g, ...) return TEXTOS[g]:format(...) end
function T.chat(t) FIRE_EVENT("CHAT_MSG_LOOT", t, "", "", "", "") end
function T.enlace(id, nombre, q) return ("|cnIQ%d:|Hitem:%d::::::::30:::::|h[%s]|h|r"):format(q or 3, id, nombre) end

local rollLink, rollFin = {}, {}
GetLootRollItemLink = function(r) return rollLink[r] end
GetLootRollTimeLeft = function(r) return rollFin[r] and math.max(0, (rollFin[r] - GetTime()) * 1000) or 0 end
GetActiveLootRollIDs = function()
  local out = {}
  for r, fin in pairs(rollFin) do if fin > GetTime() then out[#out + 1] = r end end
  table.sort(out)
  return out
end
local drops = {}
C_LootHistory = {
  GetLootHistoryTime = function() return GetTime() end,
  GetSortedInfoForDrop = function(enc, lk) return drops[enc] and drops[enc][lk] end,
  GetSortedDropsForEncounter = function(enc)
    local out = {}
    for _, x in pairs(drops[enc] or {}) do out[#out + 1] = x end
    table.sort(out, function(a, b) return a.lootListKey < b.lootListKey end)
    return out
  end,
  GetAllEncounterInfos = function()
    local out = {}
    for enc in pairs(drops) do out[#out + 1] = { encounterID = enc, encounterName = "Jefe", startTime = GetTime(), duration = 60 } end
    return out
  end,
}
function T.historial(enc, lk, link, infos, extra)
  drops[enc] = drops[enc] or {}
  local x = drops[enc][lk] or { lootListKey = lk, itemHyperlink = link, startTime = GetTime(), duration = 60, rollInfos = {} }
  x.rollInfos = infos or x.rollInfos
  for k, v in pairs(extra or {}) do x[k] = v end
  drops[enc][lk] = x
  FIRE_EVENT("LOOT_HISTORY_UPDATE_DROP", enc, lk)
end
local ESTADO = { n = 0, s = 1, t = 2, c = 3, nada = 4, p = 5 }
function T.rollInfo(nombre, clase, el, x, gana) return { playerName = nombre, playerClass = clase, state = ESTADO[el or "nada"], roll = x, isWinner = gana or false } end

local cont = rawget(_G, "GroupLootContainer") or CreateFrame("Frame", "GroupLootContainer", UIParent)
cont.reservedSize = 100
cont:SetSize(256, 1)
cont:ClearAllPoints()
cont:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 190)
function T.ventana(i)
  local f = rawget(_G, "GroupLootFrame" .. i) or CreateFrame("Frame", "GroupLootFrame" .. i, UIParent)
  f:SetSize(277, 67)
  f:SetFrameStrata("DIALOG")
  return f
end
function T.abrirVentana(i, r, link, seg)
  rollLink[r], rollFin[r] = link, GetTime() + (seg or 60)
  local f = T.ventana(i)
  f.rollID = r
  f:ClearAllPoints()
  f:SetPoint("CENTER", cont, "BOTTOM", 0, cont.reservedSize * (i - 0.5))
  f:Show()
  cont:SetHeight(cont.reservedSize * i)
  cont:Show()
  FIRE_EVENT("START_LOOT_ROLL", r, (seg or 60) * 1000)
end

local CLASES = { { "Guerrero", "WARRIOR" }, { "Paladín", "PALADIN" }, { "Cazador", "HUNTER" }, { "Pícaro", "ROGUE" },
  { "Sacerdote", "PRIEST" }, { "Chamán", "SHAMAN" }, { "Mago", "MAGE" }, { "Brujo", "WARLOCK" }, { "Druida", "DRUID" } }
-- Banda de n jugadores (raid1 = tú). T.llamadas cuenta las llamadas a UnitName("raidN").
T.llamadas = 0
function T.BANDA(n)
  local antes = {}
  local function poner(k, v) antes[#antes + 1] = { k, rawget(_G, k) } rawset(_G, k, v) end
  local UN, UC, UE = rawget(_G, "UnitName"), rawget(_G, "UnitClass"), rawget(_G, "UnitExists")
  local function idx(u) local i = type(u) == "string" and tonumber(u:match("^raid(%d+)$")) return i and i <= n and i or nil end
  poner("IsInGroup", function() return true end)
  poner("IsInRaid", function() return true end)
  poner("GetNumGroupMembers", function() return n end)
  poner("UnitExists", function(u) if idx(u) then return true end return UE and UE(u) end)
  poner("UnitName", function(u) local i = idx(u) if i then T.llamadas = T.llamadas + 1 return i == 1 and UN("player") or ("Banda" .. i), nil end return UN and UN(u) end)
  poner("UnitClass", function(u) local i = idx(u) if i then local c = CLASES[(i - 1) % #CLASES + 1] return c[1], c[2], 1 end return UC and UC(u) end)
  return { Salir = function() for i = #antes, 1, -1 do rawset(_G, antes[i][1], antes[i][2]) end end }
end
function T.entradasDe(link)
  local n, ultima = 0, nil
  for _, e in ipairs(Ti.Lista()) do if e.link == link then n, ultima = n + 1, e end end
  return n, ultima
end
return T
