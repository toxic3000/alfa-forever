-- banco: BANCO_RECARGA=2
-- Prueba de la 1.8.0: las tiradas del botín (src/Alfa_Mazmorras/Tiradas.lua, TarjetaTirada.lua, VistaTiradas.lua).
--
-- Toxic: «una función que pueda decirme quién le dio a los dados, quién le dio a la moneda, quién lo pasó,
-- o sea, quién no quería el objeto. Y que se vea el número que le sale si le da el dado o si le da a la
-- moneda». Antes Alfa guardaba solo al ganador, y en Forever ni eso: sus textos de tirada empiezan con
-- «|HlootHistory:%d|h[Botín]|h: » y ese número corría los huecos (ninguna línea de tirada se leía).
-- Aquí, con los textos del cliente de Forever en español (leídos de GlobalStrings del juego instalado):
--   1. grupo de 5: necesidad, codicia y pasar, con su número; una sola entrada con los 5 aunque lleguen por
--      la ventana, el chat y el historial; la tarjeta junto a la ventana, quien gana arriba con palomita,
--      «todavía no elige» para quien falta, y se va 20 s después de terminar;
--   2. banda con 4 objetos a la vez: 4 tarjetas, ninguna encima de una ventana del juego, de otra tarjeta
--      ni de AlfaLootNeeds; empate y «todos pasaron»; con «Menos movimiento» se va sin desvanecerse;
--   3. dentro de una mazmorra con el chat en secreto: nada truena ni se guarda un secreto;
--   4. /alfa tiradas abre la lista y su detalle; lo viejo (1.3.7-1.7.9) se pasa a la forma nueva;
--   5. /reload a media tirada (vuelta 2): la misma entrada, sin duplicar, y termina bien;
--   y nada sale al chat ni a la red; el ratón sigue libre.
PRUEBA_AREA("1.8.0 tiradas")
local FASE = tonumber(rawget(_G, "BANCO_FASE_RECARGA")) or 0
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local Mz = NS_OF("Alfa_Mazmorras")
local Ti, Tt, VT, Hb = Mz.Tiradas, Mz.TarjetaTirada, Mz.VT, Mz.Historial

-- Los textos del cliente de Forever (esMX), tal cual los trae su GlobalStrings.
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
  LOOT_ROLL_WON_NO_SPAM_GREED = "|HlootHistory:%1$d|h[Botín]|h: %2$s ganó: %4$s (Codicia - %3$d)",
  LOOT_ROLL_STARTED = H .. "%s",
  LOOT_ITEM = "%s recibe botín: %s.",
  LOOT_ITEM_SELF = "Recibes botín: %s.",
  NEED = "Necesidad", GREED = "Codicia", PASS = "Pasar",
}
for g, t in pairs(TEXTOS) do rawset(_G, g, t) end
if Hb and Hb.Rearmar then Hb.Rearmar() end
local function linea(g, ...) return TEXTOS[g]:format(...) end
local function chat(t) FIRE_EVENT("CHAT_MSG_LOOT", t, "", "", "", "") end

local function enlace(id, nombre, q) return ("|cnIQ%d:|Hitem:%d::::::::30:::::|h[%s]|h|r"):format(q or 3, id, nombre) end
local HOJA = enlace(18001, "Hoja del lobo")
local ANILLO = enlace(18002, "Anillo de la luna", 4)
local CAPA = enlace(18003, "Capa de la manada")
local BOTAS = enlace(18004, "Botas del rastro")
local GEMA = enlace(18005, "Gema del aullido")
local COLLAR = enlace(18006, "Collar de colmillos")
local SECRETA = enlace(18007, "Daga de la sombra")

-- El juego simulado: la ventana de tirada (GroupLootContainer + GroupLootFrame1..4), lo de cada tirada y el historial.
local rollLink, rollFin = {}, {}
GetLootRollItemLink = function(r) return rollLink[r] end
GetLootRollTimeLeft = function(r) return rollFin[r] and math.max(0, (rollFin[r] - GetTime()) * 1000) or 0 end
GetActiveLootRollIDs = function()
  local out = {}
  for r, fin in pairs(rollFin) do if fin > GetTime() then out[#out + 1] = r end end
  table.sort(out)
  return out
end
local drops = {} -- [enc] = { [lk] = info }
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
local ESTADO = { n = 0, s = 1, t = 2, c = 3, nada = 4, p = 5 }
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

-- Nada a la red ni al chat de nadie
local enviados, red = 0, {}
SendChatMessage = function() enviados = enviados + 1 end
C_ChatInfo = C_ChatInfo or {}
local redAntes = C_ChatInfo.SendAddonMessage
C_ChatInfo.SendAddonMessage = function(pre, msg, ...)
  red[#red + 1] = tostring(msg)
  if redAntes then return redAntes(pre, msg, ...) end
end

-- La banda simulada (raid1..n), con sus clases
local CLASES = { { "Guerrero", "WARRIOR" }, { "Paladín", "PALADIN" }, { "Cazador", "HUNTER" }, { "Pícaro", "ROGUE" },
  { "Sacerdote", "PRIEST" }, { "Chamán", "SHAMAN" }, { "Mago", "MAGE" }, { "Brujo", "WARLOCK" }, { "Druida", "DRUID" } }
local function BANDA(n)
  local antes = {}
  local function poner(k, v) antes[#antes + 1] = { k, rawget(_G, k) } rawset(_G, k, v) end
  local UN, UC, UE = rawget(_G, "UnitName"), rawget(_G, "UnitClass"), rawget(_G, "UnitExists")
  local function idx(u) local i = type(u) == "string" and tonumber(u:match("^raid(%d+)$")) return i and i <= n and i or nil end
  poner("IsInGroup", function() return true end)
  poner("IsInRaid", function() return true end)
  poner("GetNumGroupMembers", function() return n end)
  poner("UnitExists", function(u) if idx(u) then return true end return UE and UE(u) end)
  poner("UnitName", function(u) local i = idx(u) if i then return i == 1 and UN("player") or ("Banda" .. i), nil end return UN and UN(u) end)
  poner("UnitClass", function(u) local i = idx(u) if i then local c = CLASES[(i - 1) % #CLASES + 1] return c[1], c[2], 1 end return UC and UC(u) end)
  return { Salir = function() for i = #antes, 1, -1 do rawset(_G, antes[i][1], antes[i][2]) end end }
end

local function jugadoresDe(e)
  local t = {}
  for _, p in ipairs(Ti.Jugadores(e)) do t[p.n] = p end
  return t
end
local function entradasDe(link)
  local n, ultima = 0, nil
  for _, e in ipairs(Ti.Lista()) do if e.link == link then n, ultima = n + 1, e end end
  return n, ultima
end
local function rect(f) local l, b, w, h = f:GetRect() return { l, b, l + w, b + h } end
local function cruzan(a, b) return a[1] < b[3] - 0.5 and b[1] < a[3] - 0.5 and a[2] < b[4] - 0.5 and b[2] < a[4] - 0.5 end
local function textoDe(fs) return fs and fs:IsShown() and fs:GetText() or nil end
-- Lo que dice una tarjeta: { titulo, filas = { { num, nombre, palomita } }, lineas = { ... } }
local function leerTarjeta(c)
  local t = { titulo = textoDe(c.titulo), filas = {}, lineas = {} }
  for _, f in ipairs(c.filas or {}) do
    if f.nombre:IsShown() then t.filas[#t.filas + 1] = { num = f.num:GetText(), nombre = f.nombre:GetText(), palomita = f.palomita:IsShown() } end
  end
  for _, fs in ipairs(c.lineas or {}) do if fs:IsShown() then t.lineas[#t.lineas + 1] = fs:GetText() end end
  return t
end
local function dice(t, s) for _, l in ipairs(t.lineas) do if tostring(l):find(s, 1, true) then return true end end return false end
-- Ningún texto de la tarjeta se sale de su caja
local function cabe(c, nombre)
  local r = rect(c)
  local function revisar(fs, que)
    if not (fs and fs:IsShown() and (fs:GetText() or "") ~= "") then return end
    local x = rect(fs)
    REVISA(x[1] >= r[1] - 0.5 and x[3] <= r[3] + 0.5 and x[2] >= r[2] - 0.5 and x[4] <= r[4] + 0.5,
      string.format("%s: «%s» (%s) se sale de la tarjeta", nombre, tostring(fs:GetText()), que))
    local ancho = fs:GetWidth()
    if ancho and ancho > 0 then
      REVISA(fs:GetStringWidth() <= ancho + 1, string.format("%s: «%s» no cabe en su ancho (%.0f de %.0f)", nombre, tostring(fs:GetText()), fs:GetStringWidth(), ancho))
    end
  end
  revisar(c.titulo, "objeto")
  for _, f in ipairs(c.filas or {}) do revisar(f.nombre, "nombre") revisar(f.num, "número") end
  for _, fs in ipairs(c.lineas or {}) do revisar(fs, "línea") end
end

local yo = UnitName("player")

if FASE <= 1 then
  PRUEBA_ENTRAR()
  RELOJ_FIEL()
  -- Lo guardado de la 1.3.7-1.7.9: solo el ganador. Se pasa a la forma nueva al primer uso.
  N.DatosPersonaje("mazmorras").historial = {
    { t = time() - 86400, k = "cerca", id = 17001, link = enlace(17001, "Espada vieja"), quien = "Ana", tirada = 87, tipo = "necesidad" },
    { t = time() - 86000, k = "cerca", id = 17002, link = enlace(17002, "Escudo viejo"), quien = "Beto" },
  }

  PASO("lo viejo (solo el ganador) pasa a las tiradas", function()
    REVISA(Ti ~= nil and Tt ~= nil and VT ~= nil, "no existen las tiradas (Tiradas.lua, TarjetaTirada.lua, VistaTiradas.lua)")
    local l = Ti.Lista()
    REVISA(#l == 2, "lo viejo no pasó: " .. #l .. " entradas")
    REVISA(N.DatosPersonaje("mazmorras").historial == nil, "lo viejo se quedó guardado dos veces")
    local _, e = entradasDe(enlace(17001, "Espada vieja"))
    REVISA(e and e.g == "Ana" and e.ge == "n" and e.gx == 87 and e.fin, "la espada vieja no dice que Ana ganó con necesidad 87")
    local p = e and jugadoresDe(e).Ana
    REVISA(p and p.el == "n" and p.x == 87, "Ana no quedó entre los que tiraron")
    REVISA(Hb.Linea(Hb.Lista()[2] or {}) == "Ana \194\183 Necesidad 87", "la línea de siempre cambió: " .. tostring(Hb.Linea(Hb.Lista()[2] or {})))
    Ti.Borrar()
    REVISA(#Ti.Lista() == 0, "Borrar no borró")
  end)

  local grupo = GRUPO_DESCONOCIDOS(4)
  local entrada
  PASO("grupo de 5: dado, moneda y pasar, con su número y en una sola entrada", function()
    abrirVentana(1, 101, HOJA, 60)
    TIEMPO_CORTO(0.3)
    local n, e = entradasDe(HOJA)
    REVISA(n == 1, "la ventana de tirada no abrió una entrada (hay " .. n .. ")")
    local tarjetas = Tt.Tarjetas()
    REVISA(#tarjetas == 1, "no salió la tarjeta junto a la ventana (" .. #tarjetas .. ")")
    local t = tarjetas[1] and leerTarjeta(tarjetas[1])
    REVISA(t and t.titulo == "Hoja del lobo", "la tarjeta no dice el objeto: " .. tostring(t and t.titulo))
    -- (con nombres si caben; si no, cuántos: «5 todavía no eligen»)
    REVISA(t and (dice(t, "Todavía no eligen") or dice(t, "5 todavía no eligen")), "la tarjeta no dice quién falta por elegir: " .. table.concat(t and t.lineas or {}, " | "))
    print("  al abrir: " .. table.concat(t and t.lineas or {}, " | "))
    -- Cada uno elige; tú también, y el juego quita tu ventana (la tirada sigue para los demás).
    chat(linea("LOOT_ROLL_STARTED", 7, HOJA))
    chat(linea("LOOT_ROLL_NEED", 7, "Cazador1", HOJA))
    chat(linea("LOOT_ROLL_GREED", 7, "Cazador2", HOJA))
    chat(linea("LOOT_ROLL_PASSED", 7, "Cazador3", HOJA))
    chat(linea("LOOT_ROLL_NEED_SELF", 7, HOJA))
    cerrarVentana(1)
    historial(610, 1, HOJA, { rollInfo("Cazador1", "ROGUE", "n"), rollInfo("Cazador2", "PRIEST", "c"), rollInfo("Cazador3", "MAGE", "p"),
      rollInfo(yo, "WARRIOR", "n"), rollInfo("Cazador4", "HUNTER", nil) })
    TIEMPO_CORTO(0.3)
    tarjetas = Tt.Tarjetas()
    REVISA(#tarjetas == 1, "al elegir tú se fue la tarjeta (la tirada sigue para los demás)")
    t = tarjetas[1] and leerTarjeta(tarjetas[1])
    REVISA(t and dice(t, "Todavía no elige: Cazador4"), "no dice que Cazador4 aún no elige: " .. table.concat(t and t.lineas or {}, " | "))
    -- Cazador4 pasa y salen los números
    chat(linea("LOOT_ROLL_PASSED", 7, "Cazador4", HOJA))
    chat(linea("LOOT_ROLL_ROLLED_NEED", 7, 87, HOJA, "Cazador1"))
    chat(linea("LOOT_ROLL_ROLLED_NEED", 7, 34, HOJA, yo))
    chat(linea("LOOT_ROLL_ROLLED_GREED", 7, 55, HOJA, "Cazador2"))
    historial(610, 1, HOJA, { rollInfo("Cazador1", "ROGUE", "n", 87, true), rollInfo("Cazador2", "PRIEST", "c", 55), rollInfo("Cazador3", "MAGE", "p"),
      rollInfo(yo, "WARRIOR", "n", 34), rollInfo("Cazador4", "HUNTER", "p") }, { winner = { playerName = "Cazador1", playerClass = "ROGUE" } })
    chat(linea("LOOT_ROLL_WON", 7, "Cazador1", HOJA))
    chat(linea("LOOT_ITEM", "Cazador1", HOJA))
    TIEMPO_CORTO(0.3)
    n, e = entradasDe(HOJA)
    entrada = e
    REVISA(n == 1, "la misma tirada quedó " .. n .. " veces (ventana, chat e historial)")
    local js = e and jugadoresDe(e) or {}
    local cuantos = 0
    for _ in pairs(js) do cuantos = cuantos + 1 end
    print(string.format("MEDIDA TIRADAS: jugadores con su elección en un objeto: antes 1 (solo quien ganó), ahora %d de 5", cuantos))
    REVISA(cuantos == 5, "no están los 5 del grupo: " .. cuantos)
    REVISA(js.Cazador1 and js.Cazador1.el == "n" and js.Cazador1.x == 87, "Cazador1: necesidad 87")
    REVISA(js[yo] and js[yo].el == "n" and js[yo].x == 34, "tú: necesidad 34")
    REVISA(js.Cazador2 and js.Cazador2.el == "c" and js.Cazador2.x == 55, "Cazador2: codicia 55")
    REVISA(js.Cazador3 and js.Cazador3.el == "p" and js.Cazador4 and js.Cazador4.el == "p", "Cazador3 y Cazador4 pasaron")
    REVISA(js.Cazador1 and js.Cazador1.c == "ROGUE", "Cazador1 sin su clase")
    REVISA(js[yo] and js[yo].c == select(2, UnitClass("player")), "tu fila sin tu clase: " .. tostring(js[yo] and js[yo].c))
    REVISA(e and e.g == "Cazador1" and e.ge == "n" and e.gx == 87 and e.fin, "no dice que ganó Cazador1 con necesidad 87")
    REVISA(e and e.f and e.f:find("h") and e.f:find("c") and e.f:find("v"), "no anotó sus tres fuentes: " .. tostring(e and e.f))
    -- La tarjeta: quien gana arriba, con palomita y su número
    tarjetas = Tt.Tarjetas()
    t = tarjetas[1] and leerTarjeta(tarjetas[1])
    local f1 = t and t.filas[1]
    REVISA(f1 and f1.nombre == "Cazador1" and f1.num == "87" and f1.palomita, "arriba no va quien ganó con su número y palomita: "
      .. tostring(f1 and f1.nombre) .. " " .. tostring(f1 and f1.num))
    REVISA(t and t.filas[2] and t.filas[2].nombre == yo and t.filas[2].num == "34", "segundo va tu necesidad 34")
    REVISA(t and #t.filas == 5, "la tarjeta no enseña a los 5: " .. (t and #t.filas or 0))
    if tarjetas[1] then cabe(tarjetas[1], "grupo") end
    -- El orden que quedó (para leerlo en la salida)
    for i, f in ipairs(t and t.filas or {}) do print(string.format("  fila %d: %s %s%s", i, tostring(f.num), tostring(f.nombre), f.palomita and " (ganó)" or "")) end
    REVISA(N.Probado and true, "sin N.Probado")
  end)

  PASO("la tarjeta se queda 20 s y se va sola", function()
    TIEMPO_CORTO(15)
    REVISA(#Tt.Tarjetas() == 1, "la tarjeta se fue antes de 20 s")
    TIEMPO_CORTO(8)
    REVISA(#Tt.Tarjetas() == 0, "la tarjeta sigue después de 20 s")
  end)
  grupo.Salir()

  local banda = BANDA(10)
  PASO("banda: 4 objetos a la vez, cada tarjeta en su lugar", function()
    abrirVentana(1, 201, ANILLO, 60)
    abrirVentana(2, 202, CAPA, 60)
    abrirVentana(3, 203, BOTAS, 60)
    abrirVentana(4, 204, GEMA, 60)
    TIEMPO_CORTO(0.3)
    -- AlfaLootNeeds (lo de «Para ti») debajo del contenedor, como en el juego
    local nec = rawget(_G, "AlfaLootNeeds")
    local tarjetas = Tt.Tarjetas()
    REVISA(#tarjetas == 4, "no salieron 4 tarjetas: " .. #tarjetas)
    local ocupado = {}
    for i = 1, 4 do ocupado[#ocupado + 1] = { rect(ventana(i)), "la ventana " .. i } end
    if nec and nec:IsShown() then ocupado[#ocupado + 1] = { rect(nec), "AlfaLootNeeds" } end
    for i, c in ipairs(tarjetas) do
      local r = rect(c)
      for _, o in ipairs(ocupado) do REVISA(not cruzan(r, o[1]), "la tarjeta " .. i .. " tapa " .. o[2]) end
      for j = i + 1, #tarjetas do REVISA(not cruzan(r, rect(tarjetas[j])), "las tarjetas " .. i .. " y " .. j .. " se enciman") end
      REVISA(r[4] - r[2] <= 96.5, "la tarjeta " .. i .. " es más alta que el lugar de su ventana")
      REVISA(c:GetFrameStrata() ~= "DIALOG" and c:GetFrameStrata() ~= "FULLSCREEN_DIALOG", "la tarjeta va encima de las ventanas del juego")
      cabe(c, "banda " .. i)
    end
    -- Cada una junto a la suya: su centro a la altura de su ventana
    for i = 1, 4 do
      local e = select(2, entradasDe(({ ANILLO, CAPA, BOTAS, GEMA })[i]))
      local c = e and Tt.De(e)
      local rv, rc = rect(ventana(i)), c and rect(c)
      REVISA(rc and rc[2] >= rv[2] - 20 and rc[2] <= rv[4] and rc[1] >= rv[3], "la tarjeta del objeto " .. i .. " no está junto a su ventana")
    end
  end)

  PASO("banda: empate y todos pasaron", function()
    -- Capa: empate a 77, el juego vuelve a tirar y gana Banda3
    historial(700, 2, CAPA, { rollInfo("Banda2", "PALADIN", "n", 77), rollInfo("Banda3", "HUNTER", "n", 77), rollInfo("Banda4", "ROGUE", "c", 12) },
      { isTied = true })
    TIEMPO_CORTO(0.3)
    local _, e = entradasDe(CAPA)
    REVISA(e and e.emp, "el empate no se ve")
    local c = e and Tt.De(e)
    REVISA(c and dice(leerTarjeta(c), "Empate"), "la tarjeta no dice el empate")
    historial(700, 2, CAPA, { rollInfo("Banda2", "PALADIN", "n", 77), rollInfo("Banda3", "HUNTER", "n", 77, true), rollInfo("Banda4", "ROGUE", "c", 12) },
      { isTied = true, winner = { playerName = "Banda3" } })
    TIEMPO_CORTO(0.3)
    REVISA(e and e.g == "Banda3" and e.fin, "tras el empate no dice quién ganó")
    -- Botas: los 10 pasan
    for i = 2, 10 do chat(linea("LOOT_ROLL_PASSED", 9, "Banda" .. i, BOTAS)) end
    chat(linea("LOOT_ROLL_PASSED_SELF", 9, BOTAS))
    chat(linea("LOOT_ROLL_ALL_PASSED", 9, BOTAS))
    TIEMPO_CORTO(0.3)
    local _, b = entradasDe(BOTAS)
    REVISA(b and b.tp and b.fin and not b.g, "no dice que todos pasaron")
    local cb = b and Tt.De(b)
    local tb = cb and leerTarjeta(cb)
    REVISA(tb and dice(tb, "Todos pasaron"), "la tarjeta no dice «Todos pasaron»")
    REVISA(tb and (dice(tb, "pasaron") or #tb.filas > 0), "la tarjeta no enseña quién pasó")
    if cb then cabe(cb, "todos pasaron") end
    -- Gema: con codicia «sin ruido» (el texto del juego con los huecos cambiados de lugar)
    chat("|HlootHistory:9|h[Botín]|h: Banda5 ganó: " .. GEMA .. " (Codicia - 41)")
    TIEMPO_CORTO(0.3)
    local _, gm = entradasDe(GEMA)
    REVISA(gm and gm.g == "Banda5" and gm.ge == "c" and gm.gx == 41, "«Banda5 ganó: [Gema] (Codicia - 41)» no se leyó: " .. tostring(gm and gm.g) .. " " .. tostring(gm and gm.gx))
  end)

  PASO("con «Menos movimiento» la tarjeta se va sin desvanecerse", function()
    N.PonerAjuste("ui.reduceMotion", true)
    local animadas = 0
    local animar = K.Animar
    K.Animar = function(obj, que, ...)
      if type(obj) == "table" and obj.GetName and tostring(obj:GetName() or ""):find("^AlfaTirada") then animadas = animadas + 1 end
      return animar(obj, que, ...)
    end
    -- El anillo termina: gana Banda2
    chat(linea("LOOT_ROLL_ROLLED_NEED", 9, 66, ANILLO, "Banda2"))
    chat(linea("LOOT_ROLL_WON", 9, "Banda2", ANILLO))
    for i = 1, 4 do ventana(i):Hide() end
    TIEMPO_CORTO(25)
    K.Animar = animar
    N.PonerAjuste("ui.reduceMotion", false)
    REVISA(animadas == 0, "con «Menos movimiento» la tarjeta se desvaneció (" .. animadas .. " animaciones)")
    local _, an = entradasDe(ANILLO)
    REVISA(an and not Tt.De(an), "la tarjeta del anillo sigue")
  end)
  banda.Salir()

  PASO("dentro de una mazmorra, con el chat en secreto: nada truena ni se guarda un secreto", function()
    local g = GRUPO_DESCONOCIDOS(4)
    local m = MAZMORRA_SECRETA({ nombre = "Cavernas de los Lamentos", mapa = 43 })
    abrirVentana(1, 401, SECRETA, 60)
    chat(SECRETO(linea("LOOT_ROLL_NEED", 11, "Cazador1", SECRETA)))
    chat(SECRETO(linea("LOOT_ROLL_ROLLED_NEED", 11, 90, SECRETA, "Cazador1")))
    historial(43, 1, SECRETA, { rollInfo(SECRETO("Cazador1"), "ROGUE", "n", 90), rollInfo("Cazador2", "PRIEST", "c", 20) })
    historial(43, 2, SECRETO(COLLAR), { rollInfo("Cazador3", "MAGE", "n", 50) })
    TIEMPO_CORTO(0.5)
    local n, e = entradasDe(SECRETA)
    REVISA(n == 1, "la tirada en la mazmorra quedó " .. n .. " veces")
    local js = e and jugadoresDe(e) or {}
    REVISA(js.Cazador2 and js.Cazador2.x == 20, "lo que sí se lee (Cazador2, codicia 20) no se anotó")
    REVISA(entradasDe(COLLAR) == 0, "un enlace secreto se anotó")
    local c = e and Tt.De(e)
    REVISA(c and c:IsShown(), "sin tarjeta en la mazmorra")
    REVISA_GUARDADO("con el chat en secreto")
    cerrarVentana(1)
    rollFin[401] = GetTime()
    m.Salir()
    g.Salir()
  end)

  PASO("/alfa tiradas abre la lista; un clic, el detalle", function()
    SlashCmdList.ALFA("tiradas")
    TIEMPO(1)
    local V = Mz.V
    REVISA(V.Visible() and V.estado.vista == "tiradas", "/alfa tiradas no abrió las tiradas: " .. tostring(V.estado.vista))
    print(string.format("MEDIDA TIRADAS: pasos desde fuera de Alfa para ver las tiradas: antes 3 (abrir Alfa, Mazmorras, Tu progreso), ahora 1 (/alfa tiradas)"))
    VT.Abrir(entrada)
    TIEMPO(1)
    REVISA(V.estado.vista == "tirada", "el clic no abrió el detalle")
    local datos = VT.Datos(10)
    REVISA(#datos >= 5, "la lista no trae las tiradas: " .. #datos)
    REVISA(datos[#datos] and datos[#datos].texto and datos[#datos].texto:find("Ganó Cazador1 con Necesidad 87", 1, true),
      "la más vieja no dice quién ganó: " .. tostring(datos[#datos] and datos[#datos].texto))
    REVISA(VT.Resumen(select(2, entradasDe(BOTAS))) == "Todos pasaron", "el resumen de las botas")
    SlashCmdList.ALFA("tiradas")
    TIEMPO(1)
    REVISA(V.estado.vista == "tiradas", "volver a la lista")
  end)

  PASO("lo guardado se mide y tiene tope", function()
    local l = Ti._lista()
    local letras = 0
    for _, e in ipairs(l) do letras = letras + #(e.j or "") end
    print(string.format("MEDIDA TIRADAS: %d tiradas guardadas, %d letras de jugadores (tope %d tiradas)", #l, letras, Ti.MAX))
    -- 120 tiradas de banda: quedan las 100 más nuevas
    local b = BANDA(40)
    for i = 1, 120 do
      local link = enlace(19000 + i, "Pieza " .. i)
      local infos = {}
      for j = 1, 40 do infos[j] = rollInfo(j == 1 and yo or ("Banda" .. j), "MAGE", j % 3 == 0 and "p" or "n", j % 3 == 0 and nil or (j * 2)) end
      historial(800 + i, 1, link, infos, { winner = { playerName = "Banda2" } })
    end
    b.Salir()
    l = Ti._lista()
    letras = 0
    local mayor = 0
    for _, e in ipairs(l) do letras = letras + #(e.j or "") mayor = math.max(mayor, #(e.j or "")) end
    print(string.format("MEDIDA TIRADAS: con 120 tiradas de 40 jugadores quedan %d, %d letras (%.0f por tirada; la más grande %d)", #l, letras, letras / math.max(1, #l), mayor))
    REVISA(#l == Ti.MAX, "el tope no se respeta: " .. #l)
    REVISA(letras < 70000, "lo guardado crece de más: " .. letras .. " letras")
  end)

  -- Para la vuelta 2: una tirada a medias (hay quien ya eligió) cuando llega el /reload.
  PASO("una tirada a medias antes del /reload", function()
    local g = GRUPO_DESCONOCIDOS(4)
    abrirVentana(1, 301, COLLAR, 120)
    chat(linea("LOOT_ROLL_NEED", 13, "Cazador1", COLLAR))
    chat(linea("LOOT_ROLL_GREED", 13, "Cazador2", COLLAR))
    historial(900, 1, COLLAR, { rollInfo("Cazador1", "ROGUE", "n"), rollInfo("Cazador2", "PRIEST", "c"), rollInfo("Cazador3", "MAGE", nil),
      rollInfo(yo, "WARRIOR", nil), rollInfo("Cazador4", "HUNTER", nil) }, { duration = 120 })
    TIEMPO_CORTO(0.3)
    local n, e = entradasDe(COLLAR)
    REVISA(n == 1 and not e.fin, "la tirada a medias no está abierta")
    -- (el grupo sigue: la vuelta 2 lo vuelve a armar)
  end)

  PASO("en inglés, «Everyone passed on» no es alguien llamado Everyone", function()
    local EN = {
      LOOT_ROLL_PASSED = "|HlootHistory:%d|h[Loot]|h: %s passed on: %s",
      LOOT_ROLL_ALL_PASSED = "|HlootHistory:%d|h[Loot]|h: Everyone passed on: %s",
      LOOT_ROLL_ROLLED_NEED = "|HlootHistory:%d|h[Loot]|h: Need Roll - %d for %s by %s",
    }
    for g, t in pairs(EN) do rawset(_G, g, t) end
    Hb.Rearmar()
    local r = Hb.Leer(EN.LOOT_ROLL_ALL_PASSED:format(5, GEMA))
    REVISA(r and r.tipo == "todos" and not r.quien, "«Everyone passed on» se leyó como de alguien: " .. tostring(r and r.tipo) .. " " .. tostring(r and r.quien))
    local r2 = Hb.Leer(EN.LOOT_ROLL_PASSED:format(5, "Ana", GEMA))
    REVISA(r2 and r2.quien == "Ana" and r2.eleccion == "paso", "«Ana passed on» ya no se lee")
    local r3 = Hb.Leer(EN.LOOT_ROLL_ROLLED_NEED:format(5, 87, GEMA, "Ana"))
    REVISA(r3 and r3.quien == "Ana" and r3.tirada == 87 and r3.hist == 5, "«Need Roll - 87 ... by Ana» no se lee: " .. tostring(r3 and r3.tirada) .. " " .. tostring(r3 and r3.hist))
    for g, t in pairs(TEXTOS) do rawset(_G, g, t) end
    Hb.Rearmar()
  end)

  PASO("nada salió al chat ni a la red", function()
    REVISA(enviados == 0, "se mandó algo al chat: " .. enviados)
    for _, m in ipairs(red) do
      REVISA(not (m:find("Cazador", 1, true) or m:find("Banda", 1, true) or m:find("Hitem:18", 1, true)), "salió a la red: " .. m)
    end
  end)
  PASO("el ratón sigue siendo del jugador", function() TIEMPO_CORTO(1) RATON_LIMPIO("al final") end)
end

if FASE == 2 then
  -- Vuelta 2 (/reload a media tirada): el juego sigue con la misma tirada abierta y el mismo historial.
  local g = GRUPO_DESCONOCIDOS(4)
  rollLink[301], rollFin[301] = COLLAR, GetTime() + 90
  drops[900] = { [1] = { lootListKey = 1, itemHyperlink = COLLAR, startTime = GetTime() - 30, duration = 120,
    rollInfos = { rollInfo("Cazador1", "ROGUE", "n"), rollInfo("Cazador2", "PRIEST", "c"), rollInfo("Cazador3", "MAGE", nil),
      rollInfo(yo, "WARRIOR", nil), rollInfo("Cazador4", "HUNTER", nil) } } }
  local f = ventana(1)
  f.rollID = 301
  f:ClearAllPoints()
  f:SetPoint("CENTER", cont, "BOTTOM", 0, 50)
  f:Show()
  cont:SetHeight(100) cont:Show()
  PRUEBA_ENTRAR()
  RELOJ_FIEL()
  TIEMPO_CORTO(3)

  PASO("tras el /reload, la misma tirada sigue (sin duplicar)", function()
    local n, e = entradasDe(COLLAR)
    REVISA(n == 1, "tras el /reload la tirada quedó " .. n .. " veces")
    local js = e and jugadoresDe(e) or {}
    REVISA(js.Cazador1 and js.Cazador1.el == "n" and js.Cazador2 and js.Cazador2.el == "c", "se perdió lo que ya habían elegido")
    REVISA(e and not e.fin, "la tirada se dio por terminada al entrar")
    REVISA(#Tt.Tarjetas() == 1, "tras el /reload no volvió la tarjeta")
    -- Termina
    chat(linea("LOOT_ROLL_PASSED_SELF", 13, COLLAR))
    chat(linea("LOOT_ROLL_PASSED", 13, "Cazador3", COLLAR))
    chat(linea("LOOT_ROLL_PASSED", 13, "Cazador4", COLLAR))
    chat(linea("LOOT_ROLL_ROLLED_NEED", 13, 12, COLLAR, "Cazador1"))
    chat(linea("LOOT_ROLL_ROLLED_GREED", 13, 99, COLLAR, "Cazador2"))
    chat(linea("LOOT_ROLL_WON", 13, "Cazador1", COLLAR))
    historial(900, 1, COLLAR, { rollInfo("Cazador1", "ROGUE", "n", 12, true), rollInfo("Cazador2", "PRIEST", "c", 99), rollInfo("Cazador3", "MAGE", "p"),
      rollInfo(yo, "WARRIOR", "p"), rollInfo("Cazador4", "HUNTER", "p") }, { winner = { playerName = "Cazador1" } })
    TIEMPO_CORTO(0.3)
    n, e = entradasDe(COLLAR)
    REVISA(n == 1, "al terminar tras el /reload quedó " .. n .. " veces")
    REVISA(e and e.g == "Cazador1" and e.gx == 12 and e.fin, "no dice que ganó Cazador1 (necesidad 12 gana a codicia 99)")
    js = e and jugadoresDe(e) or {}
    local cuantos = 0
    for _ in pairs(js) do cuantos = cuantos + 1 end
    REVISA(cuantos == 5, "no están los 5 tras el /reload: " .. cuantos)
    REVISA(#Ti.Lista() == Ti.MAX, "lo guardado de la vuelta 1 no siguió: " .. #Ti.Lista())
    REVISA_GUARDADO("tras el /reload")
  end)
  g.Salir()
  PASO("el ratón sigue siendo del jugador", function() TIEMPO_CORTO(1) RATON_LIMPIO("tras el /reload") end)
end

PRUEBA_FIN()
