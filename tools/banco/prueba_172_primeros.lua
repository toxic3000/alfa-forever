-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.2 (punto 50): los primeros 10 minutos de alguien nuevo, con el reloj fiel.
--
-- Una cuenta sin nada guardado y un personaje de nivel 1 (humano guerrero en Villanorte) que juega lo de siempre:
-- espera la intro, hace la configuración con lo que ya viene marcado (PRIMEROS=cierra: la cierra; =nada: ni la toca) y
-- nunca vuelve a tocar Alfa: toma misiones, pelea cada 30 s, llena su bolsa, vende, sube al nivel 2 y al 3 y cambia de
-- rincón. Se anota cada cosa que Alfa le pone encima sin que la pida, con su segundo: avisos, globos de Lya, anuncios,
-- tarjetas, renglones en el chat y ventanas. Meta del plan: 3 mensajes y 1 ventana.
--
-- Lo que salta a la pantalla (avisos, globos, anuncios, tarjetas) tiene el tope de 3. Los renglones de tu propio chat se
-- cuentan aparte, con su tope: uno por misión lista para entregar (Toxic los pidió en la 1.2.5) y uno por visita al
-- mercader (lo que vendió por ti). Si un día se quieren dentro de los 3, es decisión suya, no de la prueba.
--
-- Lo que sale hasta 1 s después de un clic suyo no cuenta (es la respuesta). PRIMEROS_VER=1 escribe también lo callado y
-- los marcos que aparecen. PRIMEROS_RAZA=Orco: la Horda.
BANCO_ENTRADA, BANCO_MOMENTOS = true, true
local f0 = io.open("tools/banco/serie150_comun.lua", "rb") assert(loadstring(f0:read("*a"), "@serie150_comun.lua"))() f0:close()
local S = SERIE
PRUEBA_AREA("1.7.2 primeros 10 minutos")
local TOPE_MENSAJES, TOPE_VENTANAS = 3, 1
local TOPE_CHAT = 1 + 1 -- (1.7.3: de las cuatro misiones que completa, solo la primera que queda lista; y su visita al mercader)
local COMO = os.getenv("PRIMEROS") or "termina"
-- (quien ni la toca: la configuración al entrar y una vez más tras su primera pelea; el renglón que dice cómo seguirla)
if COMO == "nada" then TOPE_VENTANAS, TOPE_CHAT = 2, TOPE_CHAT + 1 end
local VER = os.getenv("PRIMEROS_VER")
local ORCO = os.getenv("PRIMEROS_RAZA") == "Orco"
local N = AlfaNucleo
local K = N.Kit
local Ly, In, Bv = NS_OF("Alfa_Lya"), NS_OF("Alfa_Inicio"), NS_OF("Alfa_Bienvenida")
local format, floor = string.format, math.floor

JUGADOR({ bando = ORCO and "Horda" or "Alianza", raza = ORCO and "Orco" or "Humano", clase = "WARRIOR", nivel = 1 })
local ZONA = ORCO and "Durotar" or "Bosque de Elwynn"
local rincon = ORCO and "Valle de los Retos" or "Villanorte"
if FIEL_POSICION then if ORCO then FIEL_POSICION(1, -618, -4251) else FIEL_POSICION(0, -8950, -132) end end

-- El juego de mentira -------------------------------------------------------
local nivel, xp, dinero, durab = 1, 0, 0, 100
local MAX = { 400, 900, 1400 }
UnitLevel = function() return nivel end
UnitEffectiveLevel = UnitLevel
UnitXP = function() return xp end
UnitXPMax = function() return MAX[nivel] or 2000 end
GetMoney = function() return dinero end
GetZoneText = function() return ZONA end
GetRealZoneText = GetZoneText
GetSubZoneText = function() return rincon end
GetMinimapZoneText = function() return rincon end
IsResting = function() return false end
-- (su mochila: la piedra, la comida con la que empieza y lo que va soltando cada enemigo)
local BOTIN = { { 7073, 0 }, { 750, 1 }, { 7074, 0 }, { 2672, 1 }, { 1411, 0 }, { 3300, 0 } } -- colmillo, carne de lobo, garra...
local mochila = { { 6948, 1, 1 }, { 117, 1, 4 } }
-- (el banco dice que todo es «basura»: aquí, lo que son en el juego; si no, Alfa ofrece vender tu comida)
local CLASE = { [6948] = { 15, 0, 0 }, [117] = { 0, 5, 1 }, [750] = { 7, 8, 5 }, [2672] = { 7, 8, 4 }, [7073] = { 15, 0, 6 }, [7074] = { 15, 0, 4 }, [1411] = { 15, 0, 10 }, [3300] = { 15, 0, 5 } }
local info0, al0 = C_Item.GetItemInfo, C_Item.GetItemInfoInstant
local function idDe(x) return tonumber(x) or tonumber(tostring(x):match("item:(%d+)")) end
C_Item.GetItemInfo = function(x)
  local r, c = { info0(x) }, CLASE[idDe(x) or 0]
  if c and r[1] then
    r[3], r[4], r[5], r[8], r[11], r[12], r[13] = 1, 1, 1, 5, c[3], c[1], c[2]
    for _, b in ipairs(BOTIN) do if b[1] == idDe(x) then r[3] = b[2] end end
  end
  return unpack(r, 1, 14)
end
C_Item.GetItemInfoInstant = function(x)
  local r, c = { al0(x) }, CLASE[idDe(x) or 0]
  if c then r[6], r[7] = c[1], c[2] end
  return unpack(r, 1, 7)
end
GetItemInfo, GetItemInfoInstant = C_Item.GetItemInfo, C_Item.GetItemInfoInstant
C_Container.GetContainerNumSlots = function(b) return b == 0 and 16 or 0 end
C_Container.GetContainerNumFreeSlots = function(b) if b == 0 then return 16 - #mochila, 0 end return 0, 0 end
C_Container.GetContainerItemInfo = function(b, i)
  local x = b == 0 and mochila[i]
  if not x then return nil end
  return { itemID = x[1], quality = x[2], stackCount = x[3], iconFileID = 1, isBound = x[1] == 6948, hasNoValue = x[1] == 6948,
    hyperlink = format("|cffffffff|Hitem:%d::::::::1:::::::::|h[Objeto %d]|h|r", x[1], x[1]) }
end
C_Container.GetContainerItemLink = function(b, i) local x = C_Container.GetContainerItemInfo(b, i) return x and x.hyperlink end
C_Container.GetContainerItemID = function(b, i) local x = C_Container.GetContainerItemInfo(b, i) return x and x.itemID end
GetItemCount = function(id) local n = 0 for _, x in ipairs(mochila) do if x[1] == id then n = n + x[3] end end return n end
C_Item.GetItemCount = GetItemCount
local muertes = 0
local function botin()
  muertes = muertes + 1
  local b = BOTIN[(muertes - 1) % #BOTIN + 1]
  for _, x in ipairs(mochila) do if x[1] == b[1] then x[3] = x[3] + 1 return end end
  mochila[#mochila + 1] = { b[1], b[2], 1 }
end
local function vender() for i = #mochila, 3, -1 do if mochila[i][2] == 0 then table.remove(mochila, i) end end end
GetInventoryItemDurability = function(r) if r == 16 or r == 5 then return durab, 100 end return nil end
IsInGroup = function() return false end
IsInRaid = function() return false end
GetNumGroupMembers = function() return 0 end
local LOG, ORDEN, HECHAS = {}, {}, {}
-- Las misiones de su pueblo: la primera, la de juntar (toda la prueba), la que se entrega al momento y la de pelear; y la que sigue.
local MIS = ORCO and { { 4641, "Tu lugar en el mundo" }, { 788, "Afilando los dientes" }, { 2383, "Pergamino simple" }, { 789, "El aguijón del escórpido" }, { 792, "Familiares viles" } }
  or { { 783, "Una amenaza interna" }, { 7, "Limpieza del campamento kóbold" }, { 5261, "Eagan Peltskinner" }, { 33, "Lobos al otro lado de la frontera" }, { 15, "Investigar la Cumbre del Eco" } }
local function poner(n)
  local q, titulo = MIS[n][1], MIS[n][2]
  ORDEN[#ORDEN + 1] = q
  LOG[q] = { t = titulo, listo = false }
  FIRE_EVENT("QUEST_ACCEPTED", q) FIRE_EVENT("QUEST_LOG_UPDATE") FIRE_EVENT("UNIT_QUEST_LOG_CHANGED", "player")
end
local function completar(n) local q = MIS[n][1] LOG[q].listo = true FIRE_EVENT("QUEST_WATCH_UPDATE", q) FIRE_EVENT("QUEST_LOG_UPDATE") FIRE_EVENT("UNIT_QUEST_LOG_CHANGED", "player") end
local QL = C_QuestLog
QL.IsOnQuest = function(q) return LOG[q] ~= nil end
QL.ReadyForTurnIn = function(q) return LOG[q] ~= nil and LOG[q].listo end
QL.IsComplete = QL.ReadyForTurnIn
QL.IsFailed = function() return false end
QL.GetQuestObjectives = function(q)
  local m = LOG[q]
  return m and { { text = (m.listo and 8 or 2) .. "/8 Kóbold", type = "monster", finished = m.listo, numFulfilled = m.listo and 8 or 2, numRequired = 8 } } or {}
end
QL.GetNumQuestLogEntries = function() return #ORDEN, #ORDEN end
QL.GetInfo = function(i) local q = ORDEN[i] return q and { questID = q, title = LOG[q].t, isHeader = false, isHidden = false, level = 2 } or nil end
QL.GetLogIndexForQuestID = function(q) for i, x in ipairs(ORDEN) do if x == q then return i end end return nil end
QL.IsQuestFlaggedCompleted = function(q) return HECHAS[q] or false end
QL.GetAllCompletedQuestIDs = function() local l = {} for q in pairs(HECHAS) do l[#l + 1] = q end return l end
QL.GetTitleForQuestID = function(q) return LOG[q] and LOG[q].t or nil end
QL.GetQuestDifficultyLevel = function() return 2 end
local function ganar(n)
  xp = xp + n
  if xp >= (MAX[nivel] or 2000) then
    xp, nivel = xp - (MAX[nivel] or 2000), nivel + 1
    FIRE_EVENT("PLAYER_LEVEL_UP", nivel, 15, 0, 0, 0, 1, 1, 0, 0) -- (sin punto de talento: empiezan al 10)
  end
  FIRE_EVENT("PLAYER_XP_UPDATE", "player")
end
local function entregar(cual, n, cobre)
  local q = MIS[cual][1]
  for i, x in ipairs(ORDEN) do if x == q then table.remove(ORDEN, i) break end end
  LOG[q], HECHAS[q] = nil, true
  FIRE_EVENT("QUEST_REMOVED", q) FIRE_EVENT("QUEST_TURNED_IN", q, n, cobre) FIRE_EVENT("QUEST_LOG_UPDATE")
  dinero = dinero + cobre FIRE_EVENT("PLAYER_MONEY")
  ganar(n)
end

-- Lo que sale ----------------------------------------------------------------
local t0, clicT = GetTime(), -1e9
local salio, chat, dicho, callado, ventanas, hondo = {}, {}, {}, {}, {}, 0
local function limpio(t) return (S.Limpio(t):gsub("%s+", " ")) end
local function origen()
  for l in debug.traceback("", 3):gmatch("[^\n]+") do
    local m = l:match("(Alfa[%w_]*[/\\][%w_/\\]+%.lua:%d+)")
    if m and not m:find("Kit[/\\]") and not m:find("Nucleo[/\\]Momentos") and not m:find("[/\\]Base[/\\]") and not m:find("Nucleo[/\\]Reloj") and not m:find("Nucleo[/\\]Nucleo") then return m end
  end
  return "?"
end
local function anota(que, txt)
  if GetTime() - clicT <= 1 then return end
  txt = limpio(txt)
  if txt == "" then return end
  local l = que == "chat" and chat or salio
  l[#l + 1] = { t = GetTime() - t0, que = que, texto = txt, de = origen() }
end
-- (lo que uno dice por otro —un aviso que lleva Lya— cuenta una vez: solo el de afuera. K.Aviso contesta `true` cuando
-- lo dijo Lya y también cuando «Tranquilo» lo mandó callado a la campanita: salió si hay ventanita o si Lya habló)
local hablo = 0
local function escuchar(t, k, que, txt, salioDeVerdad)
  local fn = type(t) == "table" and t[k] or nil
  if type(fn) ~= "function" then return end
  t[k] = function(...)
    hondo = hondo + 1
    local antesHablo = hablo
    if hondo == 1 then dicho[#dicho + 1] = limpio(txt(...)) end -- (también lo que se va callado a la campanita)
    if que == "Lya" then hablo = hablo + 1 end
    local r = { pcall(fn, ...) }
    hondo = hondo - 1
    if not r[1] then error(r[2], 0) end
    if hondo == 0 and (salioDeVerdad(unpack(r, 2)) or (que ~= "Lya" and hablo > antesHablo)) then anota(que, txt(...))
    elseif VER and hondo == 0 then callado[#callado + 1] = format("%5.0f s  %s no salió: %s", GetTime() - t0, que, limpio(txt(...))) end
    return unpack(r, 2)
  end
end
local function titulos(o) return type(o) == "table" and ((o.sobre and (tostring(o.sobre) .. " · ") or "") .. tostring(o.titulo or "") .. " | " .. tostring(o.texto or "")) or tostring(o) end
escuchar(K, "Aviso", "aviso", titulos, function(r) return type(r) == "table" end)
escuchar(K, "Anuncio", "anuncio", titulos, function(r) return r and true end)
escuchar(Ly and Ly.UI, "Hablar", "Lya", function(c) return type(c) == "table" and c.texto or c end, function() return true end)
escuchar(In and In.Aviso, "Mostrar", "tarjeta", titulos, function() local f = rawget(_G, "AlfaInicioAviso") return f and f:IsShown() end)
escuchar(In and In.Nivel, "Mostrar", "tarjeta de nivel", titulos, function(r) return r ~= false end)
local add = DEFAULT_CHAT_FRAME.AddMessage
DEFAULT_CHAT_FRAME.AddMessage = function(self, m, ...)
  if hondo == 0 then anota("chat", m) end
  return add(self, m, ...)
end
-- Las ventanas que se abren solas (las del Kit, la de Alfa, la intro no: es la entrada).
local antes = {}
local function mirarVentanas()
  local l = {}
  for _, v in ipairs(K.VENTANAS or {}) do
    local ok, capa = pcall(v.GetFrameStrata, v)
    if not (ok and capa == "MEDIUM") then l[#l + 1] = v end -- (las MEDIUM acompañan al jugar: no son ventanas)
  end
  if N.Ventana and N.Ventana.frame then l[#l + 1] = N.Ventana.frame end
  for _, v in ipairs(l) do
    local si = v:IsVisible() and true or false
    if si and not antes[v] and GetTime() - clicT > 1 then
      ventanas[#ventanas + 1] = { t = GetTime() - t0, nombre = v.GetName and v:GetName() or rawget(v, "_name") or "?" }
    end
    antes[v] = si
  end
end
-- (para ver: cualquier marco de arriba con texto que aparece)
local raices = {}
local function mirarMarcos()
  local ahora = {}
  for _, f in ipairs(ALL_FRAMES()) do
    if rawget(f, "_kind") == "FontString" and (rawget(f, "_text") or "") ~= "" and f:IsVisible() then
      local p = f
      while rawget(p, "_parent") and rawget(p, "_parent") ~= UIParent do p = rawget(p, "_parent") end
      local nombre = tostring(rawget(p, "_name") or p)
      ahora[p] = ahora[p] or (nombre .. ": " .. limpio(rawget(f, "_text")):sub(1, 60))
    end
  end
  for p, que in pairs(ahora) do if not raices[p] then callado[#callado + 1] = format("%5.0f s  aparece el marco %s", GetTime() - t0, que) end end
  raices = ahora
end

-- El guion -------------------------------------------------------------------
local ev = {}
local function en(s, fn) ev[s] = ev[s] or {} table.insert(ev[s], fn) end
local function clic(texto) local b = S.Boton(texto) if b then clicT = GetTime() S.Clic(texto) clicT = GetTime() end return b end
en(2, function() FIRE_EVENT("LOADING_SCREEN_DISABLED") end)
local pasosAsistente = 0
if COMO == "termina" then
  for s = 30, 78, 4 do -- (lee cada paso y da «Siguiente» con lo que ya viene marcado)
    en(s, function()
      if not (Bv.Pendiente and Bv.Pendiente()) then return end
      if clic("Listo") or clic("Siguiente") or clic("Empezar") then pasosAsistente = pasosAsistente + 1 end
    end)
  end
  en(84, function() -- (y cierra lo que haya quedado abierto, como quien ya quiere jugar)
    local f = N.Ventana and N.Ventana.frame
    clicT = GetTime()
    if f and f:IsShown() then f:Hide() end
    if Bv.Cerrar then Bv.Cerrar() end
    for _, v in ipairs(K.VENTANAS or {}) do
      local ok, capa = pcall(v.GetFrameStrata, v)
      if v:IsShown() and not (ok and capa == "MEDIUM") then v:Hide() end
    end
  end)
elseif COMO == "cierra" then
  en(30, function() clicT = GetTime() if Bv.Cerrar then Bv.Cerrar() end local bv = rawget(_G, "AlfaBienvenidaVentana") if bv then bv:Hide() end end)
end
en(95, function() poner(1) end)
en(105, function() completar(1) end)
en(120, function() entregar(1, 40, 0) poner(2) end)
en(130, function() poner(3) completar(3) end)
en(150, function() entregar(3, 40, 0) poner(4) end)
for s = 170, 540, 30 do
  if s < 300 or s > 330 then
    en(s, function() S.Combate(true) end)
    en(s + 12, function()
      S.Combate(false)
      ganar(50)
      dinero = dinero + 3 FIRE_EVENT("PLAYER_MONEY")
      botin()
      durab = durab - 1
      FIRE_EVENT("CHAT_MSG_LOOT", "Recibes botín: |cffffffff|Hitem:750::::::::1:::::::::|h[Carne de lobo dura]|h|r.", "", "", "", "Nuevo")
      FIRE_EVENT("BAG_UPDATE_DELAYED") FIRE_EVENT("UPDATE_INVENTORY_DURABILITY")
    end)
  end
end
en(285, function() completar(4) end)
en(305, function() rincon = ORCO and "La Guarida" or "Abadía de Villanorte" FIRE_EVENT("ZONE_CHANGED") end)
en(310, function() entregar(4, 170, 25) end)
en(318, function() FIRE_EVENT("MERCHANT_SHOW") end)
en(328, function() vender() dinero = dinero + 40 FIRE_EVENT("PLAYER_MONEY") FIRE_EVENT("BAG_UPDATE_DELAYED") FIRE_EVENT("MERCHANT_CLOSED") end)
en(350, function() rincon = ORCO and "Cueva de Filo Ardiente" or "Mina Cumbre del Eco" FIRE_EVENT("ZONE_CHANGED") end)
en(430, function() completar(2) end)
en(465, function() entregar(2, 450, 50) poner(5) end)
en(580, function() completar(5) end)

-- Los 10 minutos ---------------------------------------------------------------
PASO("los primeros 10 minutos", function()
  if type(rawget(_G, "Alfa")) == "table" then Alfa.Hidden = function() return false end end
  RELOJ_FIEL()
  BANCO_POSICION_CUADRO = true
  FIRE_EVENT("PLAYER_LOGIN")
  t0 = GetTime()
  FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
  local paso, hecho = 0.25, -1
  for _ = 1, 600 / paso do
    CUADRO_JUEGO(paso)
    local s = floor(GetTime() - t0 + 1e-6)
    for k = hecho + 1, s do for _, fn in ipairs(ev[k] or {}) do fn() end end
    if VER and s > hecho then mirarMarcos() end
    if s > hecho then hecho = s end
    mirarVentanas()
  end
end)

print(format("   %s: %d pasos de la configuración, nivel %d al final, Lya en «%s»", COMO, pasosAsistente, nivel, tostring(N.Get("lya", "frecuencia"))))
for _, v in ipairs(ventanas) do print(format("   %5.0f s  VENTANA  %s", v.t, v.nombre)) end
for _, l in ipairs({ salio, chat }) do
  for _, x in ipairs(l) do print(format("   %5.0f s  %s  %s  [%s]", x.t, x.que, x.texto:sub(1, 150), x.de)) end
end
if VER then for _, l in ipairs(callado) do print("   · " .. l:sub(1, 190)) end end
print(format("   PRIMEROS 10 MINUTOS: %d mensajes en pantalla y %d ventanas sin pedirlos (topes %d y %d); aparte, %d renglones en su chat (tope %d)",
  #salio, #ventanas, TOPE_MENSAJES, TOPE_VENTANAS, #chat, TOPE_CHAT))

PASO("no más de 3 mensajes ni más de 1 ventana sin pedirlos", function()
  if COMO == "termina" then REVISA(not Bv.Pendiente(), "la configuración no se terminó con «Siguiente»: la prueba no mide a alguien que la hizo") end
  REVISA(nivel >= 2, "el personaje no subió de nivel: el guion no corrió")
  local l = {}
  for _, x in ipairs(salio) do l[#l + 1] = format("%d s %s: %s", x.t, x.que, x.texto:sub(1, 60)) end
  REVISA(#salio <= TOPE_MENSAJES, format("%d mensajes sin pedirlos (tope %d): %s", #salio, TOPE_MENSAJES, table.concat(l, " / ")))
  l = {}
  for _, x in ipairs(chat) do l[#l + 1] = format("%d s %s", x.t, x.texto:sub(1, 60)) end
  REVISA(#chat <= TOPE_CHAT, format("%d renglones en el chat sin pedirlos (tope %d): %s", #chat, TOPE_CHAT, table.concat(l, " / ")))
  l = {}
  for _, v in ipairs(ventanas) do l[#l + 1] = format("%d s %s", v.t, v.nombre) end
  REVISA(#ventanas <= TOPE_VENTANAS, format("%d ventanas se abrieron solas (tope %d): %s", #ventanas, TOPE_VENTANAS, table.concat(l, " / ")))
  REVISA(#S.bloqueos == 0, "bloqueos: " .. table.concat(S.bloqueos, "; "))
end)

-- «Te falta la última de 4» salía (callado, a la campanita) al entregar «Lobos al otro lado de la frontera», y no era
-- cierto: a Garrick Pies Acolchados lo abren dos misiones y la otra no se había hecho.
PASO("no dice que falta la última de una cadena cuando faltan más", function()
  for _, t in ipairs(dicho) do REVISA(not t:find("Te falta la última"), "salió: " .. t:sub(1, 120)) end
  REVISA(#dicho > 0, "Alfa no dijo nada en los 10 minutos: la prueba no escucha")
end)

-- 1.7.3: antes del nivel 5, «está lista para entregar» sale una vez; desde el 5, cada vez.
-- (2.0.0: la primera de la cuenta dice además qué hacer, «está lista: vuelve con quien la recibe…»: Alfa_Nucleo/Lecciones.lua; cuenta igual)
PASO("desde el nivel 5, cada misión lista se dice", function()
  local function listas() local n = 0 for _, x in ipairs(chat) do if x.texto:find("está lista", 1, true) then n = n + 1 end end return n end
  REVISA(listas() == 1, format("antes del nivel 5 se dijo %d veces", listas()))
  nivel = 5
  LOG[MIS[1][1]], HECHAS[MIS[1][1]] = nil, nil
  poner(1) CUADROS_JUEGO(8, 4)
  completar(1) CUADROS_JUEGO(8, 4)
  REVISA(listas() == 2, format("al nivel 5 una misión lista ya no se dice (%d renglones en total)", listas()))
end)

PRUEBA_FIN()
