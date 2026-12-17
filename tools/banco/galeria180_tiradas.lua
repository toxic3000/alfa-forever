-- Fotos de la 1.8.0 (las tiradas), para el cartel: solo toma fotos, con nombres de jugadores y de objetos
-- inventados. El juego simulado es el de prueba_180_tiradas.lua (textos de Forever, C_LootHistory y la ventana).
--   BANCO_FOTO_ESCALA=2 python -I tools/escena.py galeria180_tiradas.lua  ->  tools/banco/shot-180-tiradas-*.png
--   tarjeta   la tarjeta junto a la ventana de tirada, ya terminada: quién ganó arriba, con su número
--   detalle   Mazmorras > Tiradas, el detalle de un objeto: «Quién tiró» con la elección y el número de cada uno
--   lista     Mazmorras > Tiradas, la lista con tres objetos
-- (los íconos de dado, moneda y pasar son arte del juego: el banco los pinta como una ficha sobria)
PRUEBA_AREA("galería 1.8.0 tiradas")
PRUEBA_ENTRAR()
RELOJ_FIEL()
local N = AlfaNucleo
local Mz = NS_OF("Alfa_Mazmorras")
local Ti, Tt, VT, Hb = Mz.Tiradas, Mz.TarjetaTirada, Mz.VT, Mz.Historial
SNAPSHOTS = SNAPSHOTS or {}

local H = "|HlootHistory:%d|h[Botín]|h: "
local TEXTOS = {
  LOOT_ROLL_NEED = H .. "%s ha seleccionado necesidad para: %s",
  LOOT_ROLL_GREED = H .. "%s ha seleccionado codicia para: %s",
  LOOT_ROLL_PASSED = H .. "%s ha dejado pasar: %s",
  LOOT_ROLL_ALL_PASSED = H .. "Todos han dejado pasar: %s",
  LOOT_ROLL_WON = H .. "%s ha ganado: %s",
  LOOT_ROLL_ROLLED_NEED = H .. "Tiro por necesidad - %d para %s por %s",
  LOOT_ROLL_ROLLED_GREED = H .. "Tiro por codicia - %d para %s por %s",
  LOOT_ROLL_STARTED = H .. "%s",
  LOOT_ITEM = "%s recibe botín: %s.",
  NEED = "Necesidad", GREED = "Codicia", PASS = "Pasar",
}
for g, t in pairs(TEXTOS) do rawset(_G, g, t) end
if Hb and Hb.Rearmar then Hb.Rearmar() end
local function linea(g, ...) return TEXTOS[g]:format(...) end
local function chat(t) FIRE_EVENT("CHAT_MSG_LOOT", t, "", "", "", "") end
local function enlace(id, nombre, q) return ("|cnIQ%d:|Hitem:%d::::::::30:::::|h[%s]|h|r"):format(q or 3, id, nombre) end
local HOJA = enlace(18001, "Hoja del lobo")
local ANILLO = enlace(18002, "Anillo de la luna", 4)
local BOTAS = enlace(18004, "Botas del rastro")
-- (el banco pinta toda calidad de gris: aquí, los colores del juego)
local COLOR = { [0] = { 0.62, 0.62, 0.62 }, { 1, 1, 1 }, { 0.12, 1, 0 }, { 0, 0.44, 0.87 }, { 0.64, 0.21, 0.93 }, { 1, 0.5, 0 } }
if C_Item then
  C_Item.GetItemQualityColor = function(q)
    local c = COLOR[q] or COLOR[1]
    return c[1], c[2], c[3], ("ff%02x%02x%02x"):format(c[1] * 255, c[2] * 255, c[3] * 255)
  end
end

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
local function historial(enc, lk, link, infos, extra)
  drops[enc] = drops[enc] or {}
  local x = drops[enc][lk] or { lootListKey = lk, itemHyperlink = link, startTime = GetTime(), duration = 60, rollInfos = {} }
  x.rollInfos = infos or x.rollInfos
  for k, v in pairs(extra or {}) do x[k] = v end
  drops[enc][lk] = x
  FIRE_EVENT("LOOT_HISTORY_UPDATE_DROP", enc, lk)
end
local ESTADO = { n = 0, c = 3, nada = 4, p = 5 }
local function rollInfo(nombre, clase, el, x, gana) return { playerName = nombre, playerClass = clase, state = ESTADO[el or "nada"], roll = x, isWinner = gana or false } end

local cont = rawget(_G, "GroupLootContainer") or CreateFrame("Frame", "GroupLootContainer", UIParent)
cont.reservedSize = 100
cont:SetSize(256, 1)
cont:ClearAllPoints()
cont:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 190)
local function ventana(i)
  local f = rawget(_G, "GroupLootFrame" .. i) or CreateFrame("Frame", "GroupLootFrame" .. i, UIParent)
  f:SetSize(277, 67)
  f:SetFrameStrata("DIALOG")
  return f
end
local function abrirVentana(i, r, link, seg)
  rollLink[r], rollFin[r] = link, GetTime() + (seg or 60)
  local f = ventana(i)
  f.rollID = r
  f:ClearAllPoints()
  f:SetPoint("CENTER", cont, "BOTTOM", 0, cont.reservedSize * (i - 0.5))
  f:Show()
  cont:SetHeight(cont.reservedSize * i)
  cont:Show()
  FIRE_EVENT("START_LOOT_ROLL", r, (seg or 60) * 1000)
end
local function cerrarVentana(i)
  local f = ventana(i)
  f:Hide()
  FIRE_EVENT("CANCEL_LOOT_ROLL", f.rollID)
end

-- El escenario de las fotos: una noche oscura (como galeria180_aspecto.lua)
local semilla = 7
local function azar() semilla = (semilla * 1103515245 + 12345) % 2147483648 return semilla / 2147483648 end
local function capa(f, sub) local t = f:CreateTexture(nil, "BACKGROUND") t:SetDrawLayer("BACKGROUND", sub) return t end
local function escenario(w, h)
  local f = CreateFrame("Frame", nil, UIParent)
  f:SetFrameStrata("BACKGROUND")
  f:SetSize(w, h)
  local cielo = capa(f, -8)
  cielo:SetAllPoints(f)
  cielo:SetTexture("white")
  cielo:SetGradient("VERTICAL", CreateColor(0.035, 0.04, 0.045, 1), CreateColor(0.09, 0.11, 0.14, 1))
  for _ = 1, math.floor(w * h / 9000) do
    local s = capa(f, -6)
    s:SetSize(1, 1)
    s:SetPoint("TOPLEFT", f, "TOPLEFT", azar() * w, -azar() * h * 0.4)
    s:SetColorTexture(0.8, 0.8, 0.85, 0.3 + azar() * 0.4)
  end
  f:Show()
  return f
end
local function fotoSobreNoche(nombre, raiz)
  if not REVISA(raiz and raiz:IsShown(), "no salió «" .. nombre .. "»") then return end
  local l, b, w, h = RECT_PANTALLA(raiz)
  local f = escenario(w + 48, h + 48)
  f:ClearAllPoints()
  f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l - 24, b - 24)
  local entries, l0, b0, w0, h0 = DUMP(f, { raiz })
  SNAPSHOTS["180-tiradas-" .. nombre] = { entries = entries, l = l0, b = b0, w = w0, h = h0 }
  f:Hide()
end
local function foto(nombre, marco)
  if not REVISA(marco and marco:IsShown(), "no salió «" .. nombre .. "»") then return end
  local entries, l, b, w, h = DUMP(marco)
  SNAPSHOTS["180-tiradas-" .. nombre] = { entries = entries, l = l, b = b, w = w, h = h }
end

-- Tu grupo de 5, con nombres de muestra
local grupo = GRUPO_DESCONOCIDOS(4)
local NOMBRES = { "Brisaluna", "Korvak", "Selenne", "Durgan" }
for i, n in ipairs(NOMBRES) do grupo.nombres["party" .. i] = n end
local yo = UnitName("player")
local entrada

PASO("una tirada de grupo, de principio a fin", function()
  Ti.Borrar()
  -- Antes, otras dos que ya pasaron (para la lista)
  abrirVentana(1, 90, BOTAS, 60)
  historial(600, 1, BOTAS, { rollInfo("Brisaluna", "DRUID", "p"), rollInfo("Korvak", "WARRIOR", "p"), rollInfo("Selenne", "PRIEST", "p"),
    rollInfo(yo, "WARRIOR", "p"), rollInfo("Durgan", "HUNTER", "p") })
  chat(linea("LOOT_ROLL_ALL_PASSED", 5, BOTAS))
  cerrarVentana(1)
  TIEMPO_CORTO(0.3)
  abrirVentana(1, 95, ANILLO, 60)
  historial(605, 1, ANILLO, { rollInfo("Brisaluna", "DRUID", "c", 41), rollInfo("Korvak", "WARRIOR", "p"), rollInfo("Selenne", "PRIEST", "c", 92, true),
    rollInfo(yo, "WARRIOR", "c", 18), rollInfo("Durgan", "HUNTER", "p") }, { winner = { playerName = "Selenne", playerClass = "PRIEST" } })
  chat(linea("LOOT_ROLL_WON", 6, "Selenne", ANILLO))
  cerrarVentana(1)
  TIEMPO_CORTO(25)
  -- La de la foto
  abrirVentana(1, 101, HOJA, 60)
  TIEMPO_CORTO(0.3)
  chat(linea("LOOT_ROLL_STARTED", 7, HOJA))
  chat(linea("LOOT_ROLL_NEED", 7, "Brisaluna", HOJA))
  chat(linea("LOOT_ROLL_GREED", 7, "Korvak", HOJA))
  chat(linea("LOOT_ROLL_PASSED", 7, "Selenne", HOJA))
  cerrarVentana(1)
  chat(linea("LOOT_ROLL_PASSED", 7, "Durgan", HOJA))
  chat(linea("LOOT_ROLL_ROLLED_NEED", 7, 87, HOJA, "Brisaluna"))
  chat(linea("LOOT_ROLL_ROLLED_NEED", 7, 34, HOJA, yo))
  chat(linea("LOOT_ROLL_ROLLED_GREED", 7, 55, HOJA, "Korvak"))
  historial(610, 1, HOJA, { rollInfo("Brisaluna", "DRUID", "n", 87, true), rollInfo("Korvak", "WARRIOR", "c", 55), rollInfo("Selenne", "PRIEST", "p"),
    rollInfo(yo, "WARRIOR", "n", 34), rollInfo("Durgan", "HUNTER", "p") }, { winner = { playerName = "Brisaluna", playerClass = "DRUID" } })
  chat(linea("LOOT_ROLL_WON", 7, "Brisaluna", HOJA))
  chat(linea("LOOT_ITEM", "Brisaluna", HOJA))
  TIEMPO_CORTO(0.3)
  for _, e in ipairs(Ti.Lista()) do if e.link == HOJA then entrada = e end end
  REVISA(entrada ~= nil, "no quedó la tirada de la hoja")
  local t = Tt.Tarjetas()[1]
  fotoSobreNoche("tarjeta", t)
end)

PASO("Mazmorras > Tiradas", function()
  SlashCmdList.ALFA("tiradas")
  TIEMPO(1)
  foto("lista", N.Ventana.frame)
  if entrada then VT.Abrir(entrada) end
  TIEMPO(1)
  REVISA(Mz.V.estado.vista == "tirada", "no se abrió el detalle")
  foto("detalle", N.Ventana.frame)
end)

grupo.Salir()
PRUEBA_FIN()
