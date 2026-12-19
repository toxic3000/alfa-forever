-- banco: BANCO_FIEL=1
-- banco: BANCO_RECARGA=2
-- banco: BANCO_COMPARA_SECRETOS=1
-- banco: BANCO_AVISOS_REPETIDOS=1
-- Prueba de la 1.9.0 (batería, la corrida larga): UN DÍA DE JUEGO CON TODO PRENDIDO.
--
-- prueba_140_dia juega un día con lo de la 1.4. Esta juega el de ahora, con todo lo que se sumó de la 1.8.2 a la 1.8.9, en
-- una misma sesión y en este orden, CINCO veces seguidas (cinco «días») y con un /reload en medio (BANCO_RECARGA=2: la
-- segunda vuelta entra con lo que guardó la primera):
--   entrar · abrir TODAS las páginas de la ventana · el registro de misiones lleno (25) y «tu registro está lleno» ·
--   una mazmorra de Forever con todo en secreto, jefe por jefe (con un wipe y tu muerte) · un grupo de 5 con y sin Alfa ·
--   tiradas del botín de una banda de 40 · bolsas llenas con un saqueo · el banco con 200 objetos · la subasta con 200
--   subastas · el correo que vence · morir y revivir · salir.
-- Revisa: ni un error de Lua, ninguna acción bloqueada (BANCO_COMPARA_SECRETOS: comparar un secreto truena como en el juego),
-- ningún aviso repetido, el ratón libre, y tres topes:
--   * FUGAS POR PIEZA: una pieza (una página, una ventana) que crece en cada uno de los tres últimos días es una fuga
--     (como prueba_140_dia: lo que se arma una sola vez no cuenta);
--   * AVISOS: nunca más de N.AVISOS_POR_MINUTO + 2 avisos nuevos en un minuto cualquiera de la sesión;
--   * LYA: como mucho TOPE_GLOBOS globos suyos sin que los pidas en todos los días («menos es más»).
-- BANCO_DIA_FUGA_FALSA=1 mete a propósito una textura nueva por día en la misma pieza, para ver que la prueba la ve.
PRUEBA_AREA("1.9.0 la corrida larga: un día con todo prendido")
BANCO_MOMENTOS = true
local VUELTA = tonumber(rawget(_G, "BANCO_FASE_RECARGA")) or 1
local DIAS = tonumber(os.getenv("BANCO_DIA_DIAS")) or (VUELTA == 1 and 4 or 1)
local TOPE_GLOBOS = 12
-- (el cuadro del banco de pruebas cobra por cada marco vivo: tras abrir las 32 páginas hay 37 000; 150 ms de las baterías sueltas
-- se vuelven ~250 aquí sin que Alfa haga nada distinto. Este tope solo pilla lo que se desboca de verdad.)
local TOPE_MS = 500

dofile("tools/banco/equipo177.lua")
dofile("tools/banco/bolsas187.lua")
B187.Llenar({ libres = 3, sinPrecio = 6 })
local puestos = B187.Banco(200, 3)

-- el banco del juego, de mentira (como prueba_187_bateria_banco_200)
local BF = CreateFrame("Frame", "BankFrame", UIParent)
BF:SetSize(386, 430)
BF:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
BF:Hide()
local bancoAbierto = false
C_Bank = C_Bank or {}
C_Bank.CloseBankFrame = function()
  if not bancoAbierto then return end
  bancoAbierto = false
  BF:Hide()
  FIRE_EVENT("BANKFRAME_CLOSED")
end
BF:SetScript("OnHide", function() C_Bank.CloseBankFrame() end)

-- la casa de subastas (200 subastas tuyas, 20 vendidas) y el correo (60 cartas), de mentira
local MIAS, cartas = {}, {}
C_AuctionHouse = C_AuctionHouse or {}
for _, f in ipairs({ "ReplicateItems", "GetNumReplicateItems", "GetReplicateItemInfo", "QueryOwnedAuctions", "SendBrowseQuery",
  "SendSearchQuery", "SendSellSearchQuery", "PostItem", "PostCommodity", "PlaceBid" }) do C_AuctionHouse[f] = C_AuctionHouse[f] or function() end end
C_AuctionHouse.GetOwnedAuctions = function() return MIAS end
C_AuctionHouse.GetItemKeyInfo = function(k) return { itemID = k and k.itemID, isCommodity = false } end
GetInboxNumItems = function() return #cartas, #cartas end
GetInboxHeaderInfo = function(i)
  local c = cartas[i]
  if not c then return nil end
  return "icono", nil, c.remitente, "Asunto", 0, 0, c.dias, 1, false, false, false, true, false
end
GetInboxItem = function(i, a) local c = cartas[i] if not (c and a == 1) then return nil end return "Objeto", c.id, 134400, 1, 1, true end
HasInboxItem = function(i, a) return cartas[i] ~= nil and a == 1 end
TakeInboxMoney = function() end
TakeInboxItem = function() end
C_Mail = { IsCommandPending = function() return false end, SetOpeningAll = function() end, HasInboxMoney = function() return false end }
ATTACHMENTS_MAX_RECEIVE = 16
MailFrame = MailFrame or CreateFrame("Frame", "MailFrame", UIParent)

JUGADOR({ nivel = 37, clase = "WARRIOR", bando = "Alianza", raza = "Enano" })
PRUEBA_ENTRAR()
RELOJ_FIEL()
local N = AlfaNucleo
local K = N.Kit
local B = AlfaBase
local A = Alfa
local O = A.UI and A.UI.Options
local Co = NS_OF("Alfa_Comercio")
local Mz = NS_OF("Alfa_Mazmorras")
local MN = NS_OF("Alfa_Manada")
local Bo = NS_OF("Alfa_Bolsas")
local D, Vu = Mz.D, Mz.Vuelta
local V = Bo.Ventana
local T = dofile("tools/banco/tiradas188.lua")
local Ti = T.Ti
local fmt = string.format
local reloj = PERFIL_RELOJ or os.clock
-- (el banco cobra cada paso por cada marco vivo, y tras abrir las páginas hay 37 000: pasos largos, no de 0,05 s)
local function AVANZA(seg) RATON_ADELANTAR(seg, 0.5) end

for i = 1, 200 do
  local id = 30000 + i
  Co.Anotar(id, 1000 + i, 5, 1, time())
  MIAS[i] = { auctionID = i, itemKey = { itemID = id }, itemLink = "|Hitem:" .. id .. "|h[Cosa " .. i .. "]|h",
    status = (i % 10 == 0) and 1 or 0, quantity = 1 + (i % 3), timeLeftSeconds = (i % 10 == 0) and 0 or (3600 * (1 + i % 40)),
    buyoutAmount = 1200 + i }
end
for i = 1, 60 do
  cartas[i] = { remitente = "Amigo " .. i, dias = i <= 4 and 0.5 or 20 + (i % 10), id = 40000 + i }
  Co.Anotar(40000 + i, 1000, 5, 1, time())
end

-- ---------------------------------------------------------------------------
-- Lo que se cuenta durante todo el día
-- ---------------------------------------------------------------------------
local avisosDe = {}      -- el segundo (reloj del juego) en que salió cada aviso
N.Escuchar("ALFA_AVISO", function() avisosDe[#avisosDe + 1] = GetTime() end)
local globos = 0
do
  local Ly = NS_OF("Alfa_Lya")
  local UI = Ly and Ly.UI
  local hablar = UI and UI.Hablar
  if hablar then UI.Hablar = function(c, ...) if type(c) == "table" and not c.pedido then globos = globos + 1 end return hablar(c, ...) end end
end
local peorCuadro, peorEn, enParte = 0, "", ""
local function cuadros(seg)
  for _ = 1, math.max(1, math.floor(seg * 20)) do
    local a = reloj()
    CUADRO_JUEGO(1 / 20)
    local ms = (reloj() - a) * 1000
    if ms > peorCuadro then peorCuadro, peorEn = ms, enParte end
  end
end

-- (copiado de prueba_140_dia: de quién es cada marco nuevo, para decir la pieza que crece)
local function vistasDeAlfa()
  local vistas = {}
  if O and O.Pages and debug and debug.getupvalue then
    for k = 1, 40 do
      local nombre, v = debug.getupvalue(O.Pages, k)
      if not nombre then break end
      if nombre == "pageList" then
        for _, pg in ipairs(v) do for tn, vista in pairs(pg.views or {}) do vistas[vista] = "AlfaOptions:" .. tostring(pg.key or pg.name) .. "/" .. tostring(tn) end end
      end
    end
  end
  return vistas
end
local function piezasDe(desde)
  local por, todos, vistas = {}, ALL_FRAMES(), vistasDeAlfa()
  for i = desde + 1, #todos do
    local f, c = todos[i], nil
    for _ = 1, 15 do
      if not f then break end
      if vistas[f] then c = vistas[f] break end
      local n = rawget(f, "_name")
      if n then c = n break end
      f = f.GetParent and f:GetParent() or nil
    end
    c = c or "(sin nombre)"
    por[c] = (por[c] or 0) + 1
  end
  return por
end
local function fugaDe(dias)
  if #dias < 3 then return nil end
  local fuga = {}
  for pieza in pairs(dias[1]) do
    local cuanto, siempre = {}, true
    for _, dia in ipairs(dias) do
      if (dia[pieza] or 0) <= 0 then siempre = false break end
      cuanto[#cuanto + 1] = "+" .. dia[pieza]
    end
    if siempre then fuga[#fuga + 1] = pieza .. " (" .. table.concat(cuanto, ", ") .. ")" end
  end
  table.sort(fuga)
  return #fuga > 0 and table.concat(fuga, "; ") or nil
end

-- ---------------------------------------------------------------------------
-- Las partes del día
-- ---------------------------------------------------------------------------
local registro = {}
local QL = C_QuestLog
local function vivas() local out = {} for q in pairs(registro) do out[#out + 1] = q end table.sort(out) return out end
QL.GetNumQuestLogEntries = function() return #vivas(), #vivas() end
QL.GetInfo = function(i) local q = vivas()[i] return q and { questID = q, title = "Encargo " .. q, isHeader = false, isHidden = false, level = 35 } or nil end
QL.IsOnQuest = function(q) return registro[q] ~= nil end
QL.IsComplete = function(q) return registro[q] == true end
QL.ReadyForTurnIn = function(q) return registro[q] == true end
QL.GetQuestObjectives = function(q) return registro[q] ~= nil and { { text = "Algo: 1/5", type = "monster", finished = registro[q] == true, numFulfilled = 1, numRequired = 5 } } or {} end
QL.GetTitleForQuestID = function(q) return registro[q] ~= nil and ("Encargo " .. q) or nil end
QL.GetMaxNumQuestsCanAccept = function() return 25 end
ERR_QUEST_LOG_FULL = "Tu registro de misiones está lleno."

local function paginas()
  local abiertas = 0
  for _, pg in ipairs(O and O.Pages and O.Pages() or {}) do
    local ok, e = pcall(N.Abrir, pg.key)
    if not ok then NOTE("abrir " .. tostring(pg.key), e) end
    RUN_TIMERS(1)
    abiertas = abiertas + 1
    for t = 2, math.min(#(pg.tabs or {}), 3) do
      if O.SelectTab then pcall(O.SelectTab, pg.key, t) end
      RUN_TIMERS(1)
    end
  end
  if O and O.frame then O.frame:Hide() end
  return abiertas
end

local function misiones(dia)
  registro = {}
  for q = 7001, 7025 do registro[q] = (q % 5 == 0) and true or false end
  FIRE_EVENT("QUEST_LOG_UPDATE")
  FIRE_EVENT("UI_ERROR_MESSAGE", 0, ERR_QUEST_LOG_FULL)
  RUN_TIMERS(4)
  -- se entregan 5, se toman 2 nuevas
  for q = 7005, 7025, 5 do registro[q] = nil FIRE_EVENT("QUEST_TURNED_IN", q, 100, 50) end
  registro[7100 + dia], registro[7200 + dia] = false, false
  FIRE_EVENT("QUEST_ACCEPTED", 7100 + dia)
  FIRE_EVENT("QUEST_LOG_UPDATE")
  RUN_TIMERS(3)
  cuadros(3)
end

local function botinSecreto()
  FIRE_EVENT("CHAT_MSG_LOOT", SECRETO("Recibes botín: |cffffffff|Hitem:5523::::::::|h[Objeto 5523]|h|r."), "", "", "", "")
  FIRE_EVENT("BAG_UPDATE_DELAYED")
end
local function mazmorra()
  local m = FIEL_MAZMORRA(3065, { nombre = "El Salón de Señores Feudales", enemigo = "Señor feudal" })
  AVANZA(2)
  for i = 1, #m.jefes do
    FIRE_EVENT("NAME_PLATE_UNIT_ADDED", "nameplate" .. (i % 5 + 1))
    FIRE_EVENT("UPDATE_MOUSEOVER_UNIT")
    if GameTooltip and GameTooltip.SetUnit then pcall(GameTooltip.SetUnit, GameTooltip, "mouseover") end
    m.Pelea(8, { paso = 1 })
    botinSecreto()
    if i == 2 then m.Pelea(10, { jefe = i, exito = false, paso = 1 }) end
    m.Pelea(10, { jefe = i, paso = 1 })
    botinSecreto()
    if i == 1 then
      FIRE_EVENT("PLAYER_REGEN_DISABLED") FIRE_EVENT("PLAYER_DEAD") AVANZA(2)
      FIRE_EVENT("PLAYER_ALIVE") FIRE_EVENT("PLAYER_UNGHOST") FIRE_EVENT("PLAYER_REGEN_ENABLED")
    end
    RATON_ADELANTAR(3, 1)
  end
  FIEL_MAZMORRA_SALIR()
  RATON_ADELANTAR(10, 1)
end

local salidos = {}
local miembros = { "Ana", "Beto", "Caro", "Dani" }
local function grupo(dia)
  local G = MN.GrupoAlfa
  local nm = { player = "Toxic" }
  for i, n in ipairs(miembros) do nm["party" .. i] = n end
  local un = UnitName
  local campos = {
    IsInGroup = function() return true end, IsInRaid = function() return false end,
    GetNumSubgroupMembers = function() return #miembros end, GetNumGroupMembers = function() return #miembros + 1 end,
    UnitName = function(u) if nm[u] then return nm[u] end return un(u) end,
    UnitIsConnected = function() return true end,
    UnitIsUnit = function(a, b) return a == b or (nm[b] and nm[b] == a) or false end,
    Ambiguate = function(s) return s end,
  }
  CON(B, { MotorTiene = function() return false end }, function()
    CON(C_ChatInfo, { SendAddonMessage = function(pre, t, c) if pre == "Alfa" then salidos[#salidos + 1] = { t, c } end return true end }, function()
      CON(_G, campos, function()
        G.Olvidar()
        G.Aplicar()
        RUN_TIMERS(10)
        FIRE_EVENT("CHAT_MSG_ADDON", "Alfa", "basura sin sentido", "PARTY", "Ana")
        FIRE_EVENT("CHAT_MSG_ADDON", "Alfa", "1H|1.8.9", "PARTY", "Ana")
        for _ = 1, 6 do FIRE_EVENT("GROUP_ROSTER_UPDATE") RUN_TIMERS(1) end
        RUN_TIMERS(30)
        cuadros(2)
      end)
    end)
  end)
  G.Olvidar()
  FIRE_EVENT("GROUP_ROSTER_UPDATE")
  RUN_TIMERS(5)
end

local function tiradas(dia)
  local banda = T.BANDA(40)
  local obj = T.enlace(18300 + dia, "Espada del día " .. dia, 4)
  T.abrirVentana(1, 800 + dia, obj, 60)
  T.chat(T.linea("LOOT_ROLL_NEED", 1, "Banda2", obj))
  T.chat(T.linea("LOOT_ROLL_ROLLED_NEED", 1, 87, obj, "Banda2"))
  T.chat(T.linea("LOOT_ROLL_GREED", 1, "Banda3", obj))
  T.chat(T.linea("LOOT_ROLL_PASSED", 1, "Banda4", obj))
  TIEMPO_CORTO(0.4)
  cuadros(2)
  RUN_TIMERS(5)
  banda.Salir()
end

local function bolsasYBanco()
  enParte = "bolsas llenas"
  B187.Llenar({ libres = 0, sinPrecio = 6 })
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  cuadros(3)
  enParte = "abrir las bolsas"
  V.MostrarBolsas(true)
  cuadros(2)
  enParte = "un saqueo de 40 cambios"
  for i = 1, 40 do FIRE_EVENT("BAG_UPDATE", i % 5) FIRE_EVENT("BAG_UPDATE_DELAYED") cuadros(0.05) end
  cuadros(3)
  if V.MostrarBolsas then pcall(V.MostrarBolsas, false) end
  enParte = "abrir el banco"
  bancoAbierto = true
  BF:Show()
  FIRE_EVENT("BANKFRAME_OPENED")
  cuadros(3)
  AVANZA(1)
  C_Bank.CloseBankFrame()
  if V.BancoVisible() then V.CerrarBanco() end
  cuadros(1)
end

local function subastaYCorreo()
  FIRE_EVENT("AUCTION_HOUSE_SHOW")
  AVANZA(2)
  FIRE_EVENT("OWNED_AUCTIONS_UPDATED")
  AVANZA(1)
  FIRE_EVENT("AUCTION_HOUSE_CLOSED")
  FIRE_EVENT("MAIL_SHOW")
  FIRE_EVENT("MAIL_INBOX_UPDATE")
  AVANZA(3)
  FIRE_EVENT("MAIL_CLOSED")
  AVANZA(2)
end

local function muerte()
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  FIRE_EVENT("PLAYER_DEAD")
  AVANZA(3)
  FIRE_EVENT("PLAYER_ALIVE")
  FIRE_EVENT("PLAYER_UNGHOST")
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  AVANZA(2)
end

-- ---------------------------------------------------------------------------
local errores0 = #ERRORS
local FALSA = os and os.getenv and os.getenv("BANCO_DIA_FUGA_FALSA")
local porDia = {}
local abiertas = 0
local base = #ALL_FRAMES()
for dia = 1, DIAS do
  local desde = #ALL_FRAMES()
  PASO(fmt("día %d: páginas, misiones, mazmorra, grupo, tiradas, bolsas, banco, subasta, correo y muerte", dia), function()
    local t0 = os.clock()
    local function parte(nombre, fn, ...)
      local a = os.clock()
      enParte = nombre
      fn(...)
      if os.getenv("BANCO_DIA_TIEMPOS") then print(fmt("TIEMPO día %d %s: %.1f s", dia, nombre, os.clock() - a)) end
    end
    parte("páginas", function() abiertas = abiertas + paginas() end)
    parte("misiones", misiones, dia)
    parte("mazmorra", mazmorra)
    parte("grupo", grupo, dia)
    parte("tiradas", tiradas, dia)
    parte("bolsas y banco", bolsasYBanco)
    parte("subasta y correo", subastaYCorreo)
    parte("muerte", muerte)
    if FALSA then local f = CreateFrame("Frame", "PruebaFugaFalsa") f:CreateTexture() end
    RATON_ADELANTAR(120, 2)
  end)
  porDia[dia] = piezasDe(desde)
end

PASO("la corrida no deja ni un error de Lua ni una acción bloqueada", function()
  REVISA(#ERRORS == errores0, (#ERRORS - errores0) .. " errores de Lua en la corrida")
  local b = rawget(_G, "BLOQUEOS_BANCO") or {}
  REVISA(#b == 0, #b .. " acciones que el juego bloquearía: " .. table.concat(b, " | ", 1, math.min(#b, 4)))
  REVISA(abiertas >= 20 * DIAS, "se abrieron solo " .. abiertas .. " páginas en " .. DIAS .. " días")
  print(fmt("DIA LARGO vuelta %d: %d días, %d páginas abiertas, %d marcos nuevos en total, objetos del banco %d", VUELTA, DIAS, abiertas, #ALL_FRAMES() - base, puestos))
end)

PASO("sin fugas por pieza (nada crece los tres últimos días)", function()
  local ult = {}
  -- (el día 1 es el que arma todo la primera vez: la fuga se busca en los tres últimos DESPUÉS de ese, o sea con 4 días o más)
  for i = math.max(2, DIAS - 2), DIAS do ult[#ult + 1] = porDia[i] end
  local fuga = DIAS >= 4 and fugaDe(ult) or nil
  for d = 1, DIAS do
    local n = 0
    for _, c in pairs(porDia[d]) do n = n + c end
    print(fmt("DIA LARGO día %d: %d marcos nuevos", d, n))
  end
  REVISA(not fuga, "fuga por pieza: " .. tostring(fuga))
end)

PASO("topes: avisos por minuto, globos de Lya y cuadros", function()
  local peor = 0
  for i = 1, #avisosDe do
    local n = 0
    for j = i, #avisosDe do if avisosDe[j] - avisosDe[i] < 60 then n = n + 1 else break end end
    peor = math.max(peor, n)
  end
  local tope = (N.AVISOS_POR_MINUTO or 4) + 2
  print(fmt("DIA LARGO avisos: %d en total, %d en el peor minuto (tope %d); globos de Lya sin pedirlos: %d (tope %d); cuadro más largo %.0f ms en «%s» (tope %d)",
    #avisosDe, peor, tope, globos, TOPE_GLOBOS, peorCuadro, peorEn, TOPE_MS))
  REVISA(peor <= tope, peor .. " avisos en un minuto (tope " .. tope .. ")")
  REVISA(globos <= TOPE_GLOBOS, "Lya dijo " .. globos .. " globos sin que los pidieras (tope " .. TOPE_GLOBOS .. ")")
  REVISA(peorCuadro <= TOPE_MS, fmt("un cuadro pasó de %d ms: %.0f", TOPE_MS, peorCuadro))
end)

PASO("lo guardado es lo que el juego puede guardar, y la salida es limpia", function()
  local g = N.RevisarGuardado and N.RevisarGuardado()
  REVISA(not g or #(g.problemas or {}) == 0, "lo guardado trae algo que el juego no puede guardar: " .. tostring(g and g.problemas and g.problemas[1] and g.problemas[1].ruta))
  FIRE_EVENT("PLAYER_LOGOUT")
  AVANZA(2)
  RATON_LIMPIO("al final")
end)
PRUEBA_FIN()
