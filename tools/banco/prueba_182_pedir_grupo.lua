-- banco: BANCO_FIEL=1
-- banco: BANCO_CHAT=1
-- Prueba de la 1.8.2: «Pedir grupo» en un clic (mejora 10).
--
-- Toxic, 18/12: el juego no le deja armar grupo para sus misiones y nadie de su hermandad tiene Alfa. «Busco grupo»
-- vivía en el clic derecho del recuadro y del registro, solo con La Jauría, y en Mazmorras solo con hermandad. Ahora:
--   G1  un solo texto: «Busco grupo para [enlace] en [zona] (nivel N). ¡Susúrrame!», de 255 letras como mucho
--   G2  nunca se manda solo: queda en TU caja del chat (también en pelea, porque responde a tu clic)
--   G3  Mis misiones: Mayús+clic en una de grupo deja el mensaje con la zona de tu registro; el clic normal la sigue
--   G4  Mazmorras: «Todavía vas solo» trae «Pedir grupo» aunque no tengas hermandad
--   G5  La Jauría (el clic derecho del recuadro) dice lo mismo: un solo texto
PRUEBA_AREA("1.8.2 pedir grupo")
JUGADOR_TOXIC() -- (nivel 35)
local ELWYNN, OCASO = "Bosque de Elwynn", "Bosque del Ocaso"
-- { qid, título, nivel del registro, etiqueta del juego } (la 106 es de grupo: etiqueta 1)
local REGISTRO = {
  { cab = ELWYNN }, { 52, "Protege la frontera", 40 }, { 106, "Joven amor", 38, 1 },
  { cab = OCASO }, { 67, "La enfermedad", 36 }, { 69, "Los restos de Stalvan", 30 },
}
local porId, ORDEN = {}, {}
for i, e in ipairs(REGISTRO) do if e[1] then porId[e[1]] = i ORDEN[#ORDEN + 1] = e[1] end end
local QL = C_QuestLog
QL.IsOnQuest = function(q) return porId[q] ~= nil end
QL.ReadyForTurnIn = function() return false end
QL.IsComplete = function() return false end
QL.IsFailed = function() return false end
QL.GetQuestObjectives = function(q) return porId[q] and { { text = "Colmillos: 3/8", type = "item", finished = false, numFulfilled = 3, numRequired = 8 } } or {} end
QL.GetNumQuestLogEntries = function() return #REGISTRO, #ORDEN end
QL.GetLogIndexForQuestID = function(q) return porId[q] end
QL.IsQuestFlaggedCompleted = function() return false end
QL.GetTitleForQuestID = function(q) return porId[q] and REGISTRO[porId[q]][2] or nil end
QL.GetQuestDifficultyLevel = function(q) return porId[q] and REGISTRO[porId[q]][3] or 0 end
QL.GetQuestTagInfo = function(q)
  local e = porId[q] and REGISTRO[porId[q]]
  if e and e[4] then return { tagID = e[4], isElite = false } end
  return nil
end
QL.GetInfo = function(i)
  local e = REGISTRO[i]
  if not e then return nil end
  if e.cab then return { title = e.cab, isHeader = true, isHidden = false, level = 0 } end
  return { questID = e[1], title = e[2], isHeader = false, isHidden = false, level = e[3] }
end
QL.GetNextWaypoint = nil
GetQuestLink = function(q) return porId[q] and ("|cffffff00|Hquest:" .. q .. ":38|h[" .. REGISTRO[porId[q]][2] .. "]|h|r") or nil end
IsInGuild = function() return false end
PRUEBA_ENTRAR()
FIEL_POSICION_MAPA(1431, 0.45, 0.5) -- Bosque del Ocaso
FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
FIRE_EVENT("QUEST_LOG_UPDATE")
RUN_TIMERS(3)
AlfaDatos.Cargar()
local N = AlfaNucleo
local Ru = NS_OF("Alfa_Rutas")
local Mz = NS_OF("Alfa_Mazmorras")
local Pg = N.PedirGrupo
local fmt = string.format

-- Lo que saldría al chat de verdad: nada.
local mandados = 0
local send = rawget(_G, "SendChatMessage")
SendChatMessage = function(...) mandados = mandados + 1 if send then return send(...) end end
if C_ChatInfo and C_ChatInfo.SendChatMessage then
  local s2 = C_ChatInfo.SendChatMessage
  C_ChatInfo.SendChatMessage = function(...) mandados = mandados + 1 return s2(...) end
end
local function caja() return tostring(rawget(_G, "CHAT_ABIERTO")) end
local function limpiar() CHAT_ABIERTO = nil if CHAT_ESCRIBIENDO then CHAT_ESCRIBIENDO(nil) end end

PASO("G1: un solo texto, con el enlace, la zona y tu nivel", function()
  REVISA(type(Pg) == "table" and Pg.Texto and Pg.Escribir, "no existe N.PedirGrupo")
  if not Pg then return end
  local t = Pg.Texto({ qid = 106, zona = ELWYNN }) or ""
  print("TEXTO " .. t)
  REVISA(t:find("|Hquest:106", 1, true), "el texto no trae el enlace de la misión: " .. t)
  REVISA(t:find("en " .. ELWYNN, 1, true), "el texto no dice la zona: " .. t)
  REVISA(t:find("nivel 35", 1, true) and t:find("Susúrrame", 1, true), "el texto no dice tu nivel ni «¡Susúrrame!»: " .. t)
  local m = Pg.Texto({ mazmorra = "Las Minas de la Muerte", zona = "Páramos de Poniente" }) or ""
  REVISA(m:find("Busco grupo para Las Minas de la Muerte en Páramos de Poniente", 1, true), "el de la mazmorra no dice cuál y dónde: " .. m)
  local largo = Pg.Texto({ mazmorra = "Las Minas de la Muerte", zona = string.rep("Muy lejos ", 30) }) or ""
  REVISA(#largo <= Pg.TOPE and not largo:find("Muy lejos", 1, true), "un texto de más de 255 letras no soltó la zona: " .. #largo)
  -- sin zona dicha, la de tu registro
  local r = Pg.Texto({ qid = 106 }) or ""
  REVISA(r:find("en " .. ELWYNN, 1, true), "sin zona dicha, no tomó la de tu registro: " .. r)
end)
if not Pg then PRUEBA_FIN() return end

PASO("G2: queda en tu caja del chat y nunca se manda (también en pelea)", function()
  limpiar()
  local pelea = InCombatLockdown
  InCombatLockdown = function() return true end
  local ok = Pg.Escribir({ qid = 106 })
  InCombatLockdown = pelea
  REVISA(ok and caja():find("|Hquest:106", 1, true), "en pelea no quedó en tu caja: " .. caja())
  REVISA(mandados == 0, "se mandó solo al chat " .. mandados .. " veces")
  REVISA((N.Datos("pedirgrupo").n or 0) >= 1, "no se contó (para /alfa confirmar)")
  limpiar()
end)

PASO("G3: Mis misiones, Mayús+clic en la de grupo", function()
  N.Emitir("SHOW_OPTIONS", "rutas")
  RUN_TIMERS(3)
  for _ = 1, 200 do RUN_TIMERS(1) if not Ru.Tareas.Alguna() then break end end
  RUN_TIMERS(3)
  local ui = Ru.PaginaUI
  REVISA(ui, "no se abrió Mis misiones")
  local fila, otra
  for _, e in ipairs(ui and ui.faltan and ui.faltan.elementos or {}) do
    local d = e:IsShown() and e.alfaDatos
    if d and d.titulo == "Joven amor" then fila = d end
    if d and d.titulo == "La enfermedad" then otra = d end
  end
  REVISA(fila and fila.pideGrupo and tostring(fila.ayuda):find("Mayús+clic", 1, true), "la de grupo no dice «Mayús+clic: pide grupo»")
  REVISA(otra and not otra.pideGrupo, "una que no es de grupo ofrece pedir grupo")
  if not fila then return end
  limpiar()
  local mayus = IsShiftKeyDown
  IsShiftKeyDown = function() return true end
  fila.alClic()
  IsShiftKeyDown = mayus
  REVISA(caja():find("|Hquest:106", 1, true) and caja():find(ELWYNN, 1, true), "Mayús+clic no dejó «Busco grupo» con la zona: " .. caja())
  REVISA(mandados == 0, "se mandó solo")
  -- el clic de siempre la sigue (no escribe en el chat)
  limpiar()
  local llevar = AlfaRuta.LlevameMision
  local seguida
  AlfaRuta.LlevameMision = function(q) seguida = q end
  fila.alClic()
  AlfaRuta.LlevameMision = llevar
  REVISA(rawget(_G, "CHAT_ABIERTO") == nil, "el clic normal escribió en el chat")
  limpiar()
end)

PASO("G4: Mazmorras, «Todavía vas solo» trae «Pedir grupo» sin hermandad", function()
  local D = Mz.D
  local KEY = (D.Lista()[1] or {}).key
  REVISA(KEY, "el banco no tiene mazmorras")
  if not KEY then return end
  local grupo = IsInGroup
  IsInGroup = function() return false end
  local lista = Mz.Cotejo.Lista(KEY)
  IsInGroup = grupo
  local g
  for _, x in ipairs(lista) do if x.clave == "grupo" then g = x end end
  REVISA(g and g.accion and g.accion.texto == "Pedir grupo", "sin hermandad, «Todavía vas solo» no trae «Pedir grupo»: " .. tostring(g and g.accion and g.accion.texto))
  if not (g and g.accion) then return end
  limpiar()
  g.accion.alClic()
  REVISA(caja():find("Busco grupo para " .. D.Nombre(KEY), 1, true), "«Pedir grupo» de la mazmorra no dejó su nombre: " .. caja())
  REVISA(mandados == 0, "se mandó solo")
  limpiar()
end)

PASO("G5: La Jauría dice lo mismo (el clic derecho del recuadro)", function()
  local Bu = NS_OF("Alfa_Manada").Buscador
  REVISA(Bu and Bu.TextoChat, "falta Buscador.TextoChat")
  if not Bu then return end
  REVISA(Bu.TextoChat(106) == Pg.Texto({ qid = 106 }), "La Jauría arma otro texto: " .. tostring(Bu.TextoChat(106)))
  limpiar()
  REVISA(AlfaManada.BuscoGrupo("Joven amor", "q", { qid = 106 }) and caja():find(ELWYNN, 1, true), "«Busco grupo para esta misión» no dijo la zona: " .. caja())
  limpiar()
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
