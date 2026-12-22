-- banco: BANCO_COMPLETAS=1
-- Prueba de la 1.5.9 (calma): Alfa habla menos («hay muchos mensajes»).
-- 1.8.3 (48): esta escena arma a propósito un aviso importante sin botón («Tres») para ver que sale; lo que nunca debe pasar no lo juzga.
-- banco: BANCO_NUNCA=aviso
--
-- La misma hora de juego de la retrospectiva (docs/notas-1.5.9/retro-calma.md): nivel 35, dos misiones que se completan y
-- se entregan, equipo que se gasta, rincones cada 4 min, tres cambios de zona, una muerte, 10 min en la ciudad y dos amigos
-- lejos en el grupo. La cuenta es de la 1.5.8 con Lya en «muchos». En la 1.5.8 saltaban unas 45 cosas.
BANCO_ENTRADA = true
BANCO_MOMENTOS = true
PRUEBA_AREA("1.5.9 calma mensajes")
local N = AlfaNucleo
local K = N.Kit
local Ly, Bv, In, Ma = NS_OF("Alfa_Lya"), NS_OF("Alfa_Bienvenida"), NS_OF("Alfa_Inicio"), NS_OF("Alfa_Manada")
JUGADOR({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = 35, oficios = { [186] = { 122, 150 } },
  vuelos = { 2, 4, 5, 6, 7 }, piedra = { c = 0, wx = -3795, wy = -836, nombre = "Mesón Aguahonda" } })
local d = N.Datos("bienvenida")
d.respondio, d.visto = 2, 2
local V = (Bv.VersionAlfa and Bv.VersionAlfa()) or N.version
d.versionVista, d.introVersion = V, V
N.DatosPersonaje("lya").presentada = true

-- Una cuenta que viene de la 1.5.8, con Lya en «muchos».
local db = N.BaseAjustes()
db.settings = db.settings or {}
db.settings.lya = db.settings.lya or {}
db.settings.lya.frecuencia = "muchos"
local nueva = N.CuentaNueva
N.CuentaNueva = function() return false end
PASO("al actualizar, Alfa queda en Tranquilo y recuerda lo de antes", function()
  if not REVISA(N.Migracion159, "no hay migración a Tranquilo") then return end
  N.Migracion159(db, {})
  REVISA(N.Ajuste("lya.frecuencia") == "importantes", "Lya sigue en «muchos»")
  REVISA(N.Ajuste("nucleo.tope") == 10 and N.Ajuste("anuncios.subzona") == false and N.Ajuste("manada.rezagados") == false, "los ajustes no quedaron en Tranquilo")
  local r = N.RuidoAntes()
  REVISA(r and r.antes["lya.frecuencia"] == "muchos" and r.antes["anuncios.subzona"] == true and r.antes["manada.rezagados"] == true, "no guardó lo de antes")
  N.Migracion159(db, {})
  REVISA(N.RuidoAntes().antes["lya.frecuencia"] == "muchos", "la migración corrida dos veces pisó lo de antes")
end)
N.CuentaNueva = nueva

-- El juego de mentira ---------------------------------------------------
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
poner(294, "La venganza de Ormer", false)
poner(465, "La jugada de Nek'rosh", false)
FIEL_POSICION(0, -3795, -836)
local grupo = false
IsInGroup = function() return grupo end
IsInRaid = function() return false end
GetNumGroupMembers = function() return grupo and 3 or 0 end
local ue, un = UnitExists, UnitName
UnitExists = function(u) if u == "party1" or u == "party2" then return grupo end if u == "party3" or u == "party4" then return false end return ue(u) end
UnitName = function(u) if u == "party1" then return "Amigo Uno" elseif u == "party2" then return "Amigo Dos" end return un(u) end
UnitIsConnected = function() return true end
if Ma and Ma.Rezagados and Ma.Rezagados.Estado then
  Ma.Rezagados.Estado = function(u)
    if not (grupo and (u == "party1" or u == "party2")) then return nil end
    return { nombre = UnitName(u), dist = 8632, map = 1433, x = 30, y = 40, muerto = false, conectado = true }
  end
end

-- Lo que sale -----------------------------------------------------------
local t0 = GetTime()
local salio, chat = {}, {}
local function limpio(t) return (tostring(t or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("\n", " / ")) end
local function anota(canal, txt) table.insert(canal == "chat" and chat or salio, { t = GetTime() - t0, canal = canal, texto = limpio(txt) }) end
local av = K.Aviso
K.Aviso = function(o, ...)
  local r = av(o, ...)
  if type(r) == "table" then anota("aviso", tostring(o.titulo) .. " | " .. tostring(o.texto)) end
  return r
end
local an = K.Anuncio
K.Anuncio = function(o, ...)
  local r = an(o, ...)
  if r then anota("anuncio", type(o) == "table" and (tostring(o.estilo) .. ": " .. tostring(o.titulo)) or o) end
  return r
end
local h = Ly.UI.Hablar
Ly.UI.Hablar = function(c, ...) anota("lya", type(c) == "table" and c.texto or c) return h(c, ...) end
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

-- La hora ---------------------------------------------------------------
if type(rawget(_G, "Alfa")) == "table" then Alfa.Hidden = function() return false end end
RELOJ_FIEL()
FIRE_EVENT("PLAYER_LOGIN")
t0 = GetTime()
FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
local ev = {}
local function en(m, s, fn) local k = m * 60 + s ev[k] = ev[k] or {} table.insert(ev[k], fn) end
local RINCONES = { "Puerto de Menethil", "La Excavación de Petralíneo", "Prado Esmeralda", "Campamento Faucedraco", "El Pantano Verde", "Excavación de Pizarra", "Campo de Raptores", "Puesto Musgoso" }
en(0, 2, function() FIRE_EVENT("LOADING_SCREEN_DISABLED") end)
en(3, 0, function() resto = false FIRE_EVENT("PLAYER_UPDATE_RESTING") end)
for m = 4, 28, 4 do en(m, 10, function() rincon = RINCONES[(m / 4) % #RINCONES + 1] FIRE_EVENT("ZONE_CHANGED") end) end
en(12, 30, function() poner(303, LOG[303].t, true) FIRE_EVENT("QUEST_LOG_UPDATE") FIRE_EVENT("UNIT_QUEST_LOG_CHANGED", "player") end)
en(22, 30, function() poner(294, LOG[294].t, true) FIRE_EVENT("QUEST_LOG_UPDATE") FIRE_EVENT("UNIT_QUEST_LOG_CHANGED", "player") end)
en(20, 0, function() grupo = true FIRE_EVENT("GROUP_ROSTER_UPDATE") end)
local ENLISTADAS = "" -- lo que guardaba la campanita antes de entregarlas
en(24, 30, function()
  local t = {}
  for _, e in ipairs(N.Avisos()) do t[#t + 1] = tostring(e.titulo) end
  ENLISTADAS = table.concat(t, " ; ")
end)
en(25, 0, function() for _, q in ipairs({ 303, 294 }) do quitar(q) HECHAS[q] = true FIRE_EVENT("QUEST_REMOVED", q) FIRE_EVENT("QUEST_TURNED_IN", q, 2450, 900) end FIRE_EVENT("QUEST_LOG_UPDATE") end)
en(26, 0, function() poner(289, "La tripulación maldita", false) FIRE_EVENT("QUEST_ACCEPTED", 289) FIRE_EVENT("QUEST_LOG_UPDATE") end)
en(30, 0, function() zona, rincon = "Loch Modan", "" FIEL_POSICION(0, -5000, -2700) FIRE_EVENT("ZONE_CHANGED_NEW_AREA") end)
en(31, 0, function() rincon = "El Loch" FIRE_EVENT("ZONE_CHANGED") end)
en(36, 0, function() combate = false FIRE_EVENT("PLAYER_REGEN_ENABLED") FIEL_MORIR() end)
en(36, 10, function() FIEL_LIBERAR() end)
en(38, 30, function() FIEL_VOLVER_AL_CUERPO() end)
en(40, 0, function() zona, rincon, resto = "Forjaz", "La Plaza Central", true FIEL_POSICION(0, -4900, -950) FIRE_EVENT("ZONE_CHANGED_NEW_AREA") FIRE_EVENT("PLAYER_UPDATE_RESTING") end)
en(42, 0, function() FIRE_EVENT("MERCHANT_SHOW") end)
en(42, 20, function() libres, durab = 12, 100 FIRE_EVENT("BAG_UPDATE_DELAYED") FIRE_EVENT("UPDATE_INVENTORY_DURABILITY") FIRE_EVENT("MERCHANT_CLOSED") end)
en(50, 0, function() zona, rincon, resto = "Los Humedales", "Puerto de Menethil", false FIEL_POSICION(0, -3795, -836) FIRE_EVENT("ZONE_CHANGED_NEW_AREA") FIRE_EVENT("PLAYER_UPDATE_RESTING") end)
local function cazando(m) return (m >= 4 and m < 36) or m >= 52 end
for s = 240, 3540, 75 do
  if cazando(s / 60) and cazando((s + 20) / 60) then
    en(0, s, function() combate = true FIRE_EVENT("PLAYER_REGEN_DISABLED") FIRE_EVENT("PLAYER_TARGET_CHANGED") end)
    en(0, s + 15, function()
      combate = false
      FIRE_EVENT("PLAYER_REGEN_ENABLED")
      FIRE_EVENT("PLAYER_XP_UPDATE", "player")
      if (s / 75) % 4 == 0 then libres = libres - 1 end
      durab = math.max(10, durab - 2)
      FIRE_EVENT("BAG_UPDATE_DELAYED")
      FIRE_EVENT("UPDATE_INVENTORY_DURABILITY")
    end)
  end
end
local hecho = -1
local function hasta(seg)
  while GetTime() - t0 < seg do
    CUADRO_JUEGO(0.25)
    local s = math.floor(GetTime() - t0 + 1e-6)
    for k = hecho + 1, s do for _, fn in ipairs(ev[k] or {}) do fn() end end
    if s > hecho then hecho = s end
  end
end
local function cuantos(lista, aguja)
  local n = 0
  for _, x in ipairs(lista) do if x.texto:find(aguja, 1, true) then n = n + 1 end end
  return n
end
local function todo(lista)
  local l = {}
  for _, x in ipairs(lista) do l[#l + 1] = ("%d:%02d %s %s"):format(math.floor(x.t / 60), math.floor(x.t % 60), x.canal, x.texto:sub(1, 60)) end
  return table.concat(l, " ; ")
end

PASO("una hora de juego: unas 4 cosas que saltan y 2 líneas de chat", function()
  hasta(3600)
  -- el de la actualización sale una vez en la vida: no cuenta para la hora
  local avisoUnico = cuantos(salio, "Alfa ahora habla menos")
  REVISA(avisoUnico == 1, "«Alfa ahora habla menos» salió " .. avisoUnico .. " veces")
  REVISA(#salio - avisoUnico <= 4, (#salio - avisoUnico) .. " cosas saltaron en la hora: " .. todo(salio))
  REVISA(#chat <= 2, #chat .. " líneas de chat: " .. todo(chat))
end)

PASO("lo urgente sí sale, y una muerte es un solo mensaje", function()
  -- 1.8.0: con Lya a la vista lo dice ella con su voz («Ojo, tu equipo se gasta.» y el dato abajo).
  local reparar = cuantos(salio, "Repara")
  local Vz = NS_OF("Alfa_Lya").Voz
  for _, f in ipairs(Vz and Vz.AVISOS and Vz.AVISOS.reparar or {}) do reparar = reparar + cuantos(salio, f) end
  REVISA(reparar >= 1, "no te avisó del equipo a punto de romperse")
  local n = 0
  for _, x in ipairs(salio) do if x.t >= 2158 and x.t <= 2310 then n = n + 1 end end
  REVISA(n == 1, n .. " mensajes por una muerte")
  REVISA(cuantos(salio, "subzona") == 0, "los rincones siguen anunciándose")
  REVISA(cuantos(salio, "Amigo") == 0, "te dice a cada rato que tus amigos andan lejos")
end)

PASO("nada se pierde: lo callado queda en la campanita", function()
  local titulos = {}
  for _, e in ipairs(N.Avisos()) do titulos[#titulos + 1] = tostring(e.titulo) end
  REVISA(#titulos >= 1, "la campanita está vacía")
  -- 1.7.7 (mejora 6, una sola voz): en Tranquilo la línea del chat basta; «¡Lista para entregar!» ya no va a la campanita
  REVISA(not ENLISTADAS:find("Lista para entregar", 1, true), "«¡Lista para entregar!» quedó en la campanita aunque ya salió en tu chat: " .. ENLISTADAS:sub(1, 300))
  -- 1.7.2 (36): ya las entregaste: el renglón se va solo
  REVISA(not table.concat(titulos, " ; "):find("Lista para entregar", 1, true), "ya las entregaste y la campanita lo sigue diciendo")
end)

PASO("lo urgente, lo que pides y lo que contesta a un clic salen siempre", function()
  local function sale(o) local n = #salio K.Aviso(o) return #salio > n end
  hasta(GetTime() - t0 + 60)
  N.TopeOlvidar()
  REVISA(sale({ id = "p1", titulo = "Uno", texto = "a", modulo = "hoy", lya = false }), "el primero en 10 minutos no salió")
  hasta(GetTime() - t0 + 30)
  REVISA(not sale({ id = "p2", titulo = "Dos", texto = "b", modulo = "hoy", lya = false }), "salieron dos en el mismo rato")
  REVISA(sale({ id = "p3", titulo = "Tres", texto = "c", modulo = "hoy", lya = false, importante = true }), "lo importante se calló")
  REVISA(sale({ id = "p4", titulo = "Cuatro", texto = "d", modulo = "hoy", lya = false, pedido = true }), "lo que pediste se calló")
  hasta(GetTime() - t0 + 600)
  REVISA(sale({ id = "p5", titulo = "Cinco", texto = "e", modulo = "hoy", lya = false }), "a los 10 minutos sigue callado")
end)

PASO("«¿Cuánto ruido?»: de fábrica Tranquilo, y «Déjalo como estaba» regresa todo", function()
  local Pf = Bv.Perfiles
  REVISA(Pf.RuidoActual() == "tranquilo", "no está en Tranquilo: " .. tostring(Pf.RuidoActual()))
  -- el aviso único trae el botón
  REVISA(N.DejarComoEstaba and N.DejarComoEstaba(), "no hay nada que dejar como estaba")
  REVISA(N.Ajuste("lya.frecuencia") == "muchos" and N.Ajuste("nucleo.tope") == 0 and N.Ajuste("anuncios.subzona") == true
    and N.Ajuste("anuncios.zonaSoloNueva") == false and N.Ajuste("manada.rezagados") == true, "no quedó como estaba")
  REVISA(N.RuidoAntes() == nil, "el botón sigue ahí después de usarlo")
  Pf.Ruido("tranquilo")
  REVISA(Pf.RuidoActual() == "tranquilo" and N.Ajuste("nucleo.tope") == 10 and N.Ajuste("lya.frecuencia") == "importantes", "Tranquilo no calló a Alfa")
  N.PonerAjuste("lya.frecuencia", "llamada")
  Pf.Ruido("normal")
  REVISA(N.Ajuste("lya.frecuencia") == "llamada", "elegir «Normal» hizo hablar a Lya, que estaba en «Cuando la llame»")
  N.PonerAjuste("lya.frecuencia", nil)
  Pf.Ruido("todo")
  REVISA(Pf.RuidoActual() == "todo" and N.Ajuste("lya.frecuencia") == "muchos", "«Todo» no prendió todo")
  Pf.Ruido("tranquilo")
end)

PASO("si Alfa no anuncia una zona que ya conoces, sale el nombre del juego", function()
  local zt = rawget(_G, "ZoneTextFrame") or CreateFrame("Frame", "ZoneTextFrame", UIParent)
  ZoneTextFrame = zt
  N.PonerAjuste("anuncios.zonaSoloNueva", true)
  zona, rincon, resto = "Tierras Altas de Arathi", "", false
  local pv, n0 = N.Zonas.PrimeraVez, #salio
  N.Zonas.PrimeraVez = function() return false end -- (ya la conoces)
  zt:Hide()
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false) -- un portal
  zt:Show() zt:SetAlpha(1)
  CUADROS_JUEGO(3, 20)
  REVISA(zt:IsShown(), "tras un portal no dice nadie dónde estás")
  N.Zonas.PrimeraVez = pv
  zt:Hide()
end)

PASO("en Ajustes queda a la vista solo «¿Cuánto ruido?»; lo demás, con «Más»", function()
  N.Abrir("bienvenida")
  for _ = 1, 4 do CUADRO_JUEGO(0.1) end
  local vista = Bv.vista
  if not REVISA(vista and vista:IsVisible(), "no abre la página") then return end
  local function ve(txt)
    local function busca(f)
      for _, r in ipairs({ f:GetRegions() }) do
        if r.GetText and r:IsVisible() and r:GetText() == txt then return r end
      end
      for _, c in ipairs({ f:GetChildren() }) do
        if c:IsShown() then local x = busca(c) if x then return x, c end end
      end
    end
    return busca(vista)
  end
  REVISA(ve("¿Cuánto ruido?"), "no se ve «¿Cuánto ruido?»")
  REVISA(not ve("Aullido al abrir Alfa") and not ve("Callar lo que se repite") and not ve("Los rincones de cada zona"), "lo fino sigue a la vista")
  local alto = vista.Refresh()
  Bv.masRuido = true
  Bv.alCambiar()
  REVISA(ve("Aullido al abrir Alfa") and ve("Callar lo que se repite") and ve("Los rincones de cada zona"), "con «Más» no sale lo demás")
  REVISA(vista.Refresh() > alto + 300, "con «Más» la página no creció")
  Bv.masRuido = nil
  Bv.alCambiar()
  REVISA(not ve("Aullido al abrir Alfa") and vista.Refresh() == alto, "con «Menos» no se guardó")
  N.CerrarVentana()
end)
PRUEBA_FIN()
