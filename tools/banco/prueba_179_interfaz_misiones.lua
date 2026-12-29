-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.9 (interfaz, mejoras 61 y 68): Mis misiones (src/Alfa_Rutas/Pagina.lua y Hacer.lua).
--
-- 61: los renglones solo llevaban título, lo que falta y minutos; Alfa ya sabía el nivel y si era de grupo, pero no
--     lo decía (Toxic, guerrero de nivel 35-37 jugando solo, se moría seguido). Ahora cada renglón empieza con «[38]»
--     en el color de dificultad del juego (con «Daltonismo», la paleta Okabe-Ito) y «De grupo» cuando lo es. Una de
--     Forever que no trae nivel sale sin número (nada inventado).
-- 68: la página abría con una tarjeta de 60 px; sin nada listo decía «Ninguna misión lista» con un botón que nadie
--     usaba y empujaba tu lista hacia abajo. Ahora, sin nada listo, una línea delgada (24 px) con «Misiones cerca»;
--     con misiones listas, la tarjeta de siempre. Y la que sigues va primero en su lista.
PRUEBA_AREA("1.7.9 interfaz misiones")
JUGADOR_TOXIC() -- (nivel 35)
local ELWYNN, OCASO = "Bosque de Elwynn", "Bosque del Ocaso"
-- { qid, título, nivel del registro, etiqueta del juego }
local REGISTRO = {
  { cab = ELWYNN }, { 52, "Protege la frontera", 40 }, { 106, "Joven amor", 38, 1 },
  { cab = OCASO }, { 67, "La enfermedad", 36 }, { 69, "Los restos de Stalvan", 30 }, { 386, "La furia mora en las profundidades", 24 },
  { cab = "Islas Zephras" }, { 30500, "La senda de la venganza", 0 },
}
local porId, ORDEN = {}, {}
for i, e in ipairs(REGISTRO) do if e[1] then porId[e[1]] = i ORDEN[#ORDEN + 1] = e[1] end end
local listas = {}
local QL = C_QuestLog
QL.IsOnQuest = function(q) return porId[q] ~= nil end
QL.ReadyForTurnIn = function(q) return listas[q] == true end
QL.IsComplete = function(q) return listas[q] == true end
QL.IsFailed = function() return false end
QL.GetQuestObjectives = function(q) return porId[q] and { { text = "Colmillos: 3/8", type = "item", finished = listas[q] == true, numFulfilled = 3, numRequired = 8 } } or {} end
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
PRUEBA_ENTRAR()
FIEL_POSICION_MAPA(1431, 0.45, 0.5) -- Bosque del Ocaso
FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
FIRE_EVENT("QUEST_LOG_UPDATE")
RUN_TIMERS(3)
AlfaDatos.Cargar()
local N = AlfaNucleo
local Ru = NS_OF("Alfa_Rutas")

local marco
local function pensar()
  local quieto = 0
  for _ = 1, 3000 do
    RUN_TIMERS(1)
    quieto = Ru.Tareas.Alguna() and 0 or quieto + 1
    if quieto > 5 then break end
    if not marco then
      for _, f in ipairs(ALL_FRAMES()) do
        local fn = rawget(f, "_scripts") and f._scripts.OnUpdate
        if fn and (debug.getinfo(fn, "S").source or ""):find("Tareas.lua", 1, true) then marco = f break end
      end
    end
    if marco then FIRE(marco, "OnUpdate", 0.016) end
  end
  RUN_TIMERS(3)
end
local function abrir()
  N.Emitir("SHOW_OPTIONS", "rutas")
  RUN_TIMERS(3)
  pensar()
end
local function rehacer()
  FIRE_EVENT("QUEST_LOG_UPDATE")
  Ru.Rehacer()
  RUN_TIMERS(3)
  pensar()
end
-- Las tarjetas visibles de una rejilla: { titulo, texto, datos }
local function tarjetas(rej)
  local out = {}
  for _, e in ipairs(rej and rej.elementos or {}) do
    if e:IsShown() then out[#out + 1] = { titulo = tostring(e.Titulo and e.Titulo:GetText()), texto = tostring(e.Texto and e.Texto:GetText()), d = e.alfaDatos or {} } end
  end
  return out
end
local function porTitulo(rej, t)
  for _, x in ipairs(tarjetas(rej)) do if x.titulo == t then return x end end
end
local function todasFaltan() return Ru.PaginaUI and Ru.PaginaUI.faltan or {} end

PASO("61: cada misión con su nivel en el color de dificultad del juego", function()
  abrir()
  if not REVISA(Ru.PaginaUI, "no se abrió Mis misiones") then return end
  local fa = todasFaltan()
  local esperado = {
    ["Protege la frontera"] = "|cffff1a1a[40]|r",      -- 5 arriba: peligrosa (rojo)
    ["Joven amor"] = "|cffff8040[38]|r",               -- 3 arriba: difícil (naranja)
    ["La enfermedad"] = "|cffffd100[36]|r",            -- de tu nivel: buena (amarillo)
    ["Los restos de Stalvan"] = "|cff40bf40[30]|r",    -- 5 abajo: fácil (verde)
    ["La furia mora en las profundidades"] = "|cff9d9d9d[24]|r", -- gris para un 35
  }
  local con, total = 0, 0
  for t, pref in pairs(esperado) do
    total = total + 1
    local x = porTitulo(fa, t)
    if REVISA(x, "no sale «" .. t .. "» en Por terminar") then
      if REVISA(x.texto:sub(1, #pref) == pref, "«" .. t .. "» no empieza con su nivel en su color: " .. x.texto) then con = con + 1 end
      REVISA(not x.titulo:find("[", 1, true), "el nivel se metió en el título (se corta): " .. x.titulo)
    end
  end
  print(string.format("MEDIDA renglones con nivel: %d de %d con nivel conocido", con, total))
  local forever = porTitulo(fa, "La senda de la venganza")
  REVISA(forever and not forever.texto:find("[", 1, true), "la de Forever sin nivel salió con un número inventado: " .. tostring(forever and forever.texto))
end)

PASO("61: «De grupo» solo en la de grupo", function()
  local fa = todasFaltan()
  local g = porTitulo(fa, "Joven amor")
  -- (con «Para después» ya pensado, su porqué lo dice —«De élite: mejor en grupo»—; sin él, «De grupo». Nunca dos veces.)
  local _, veces = tostring(g and g.texto):gsub("[Gg]rupo", "")
  REVISA(veces == 1, "la de grupo no lo dice una vez (" .. veces .. "): " .. tostring(g and g.texto))
  -- Sin lo pensado por la ruta (el porqué de «Para después»), la insignia «De grupo» y lo que falta.
  local H = AlfaRuta.Hacer
  local antes = H.Misiones
  H.Misiones = function()
    local d = antes()
    for _, m in ipairs(d.faltan) do if m.qid == 106 then m.texto = "Colmillos: 3/8" m.grupo = H.DeGrupo(106) or nil end end
    return d
  end
  rehacer()
  g = porTitulo(todasFaltan(), "Joven amor")
  REVISA(g and g.texto:find("De grupo", 1, true) and g.texto:find("Colmillos", 1, true), "sin porqué, la de grupo no dice «De grupo» y lo que falta: " .. tostring(g and g.texto))
  H.Misiones = antes
  rehacer()
  fa = todasFaltan()
  for _, t in ipairs({ "Protege la frontera", "La enfermedad", "Los restos de Stalvan" }) do
    local x = porTitulo(fa, t)
    REVISA(x and not x.texto:find("De grupo", 1, true), "«" .. t .. "» dice «De grupo» y no lo es")
  end
end)

PASO("61: con «Daltonismo», la paleta que se distingue", function()
  N.PonerAjuste("nucleo.daltonico", true)
  rehacer()
  local fa = todasFaltan()
  local x = porTitulo(fa, "Los restos de Stalvan")
  REVISA(x and x.texto:sub(1, 15) == "|cff56b4e9[30]|", "fácil no sale en azul con «Daltonismo»: " .. tostring(x and x.texto))
  x = porTitulo(fa, "Protege la frontera")
  REVISA(x and x.texto:sub(1, 15) == "|cffd55e00[40]|", "peligrosa no sale en bermellón con «Daltonismo»: " .. tostring(x and x.texto))
  N.PonerAjuste("nucleo.daltonico", false)
  rehacer()
end)

PASO("68: sin nada listo, una línea delgada arriba (no la tarjeta de 60 px)", function()
  local ui = Ru.PaginaUI
  if not REVISA(ui.linea, "no hay línea delgada: arriba sigue la tarjeta grande") then return end
  REVISA(not ui.barra:IsShown(), "sin nada listo sigue la tarjeta grande arriba")
  REVISA(ui.linea:IsShown(), "sin nada listo no sale la línea")
  local alto = ui.linea:GetHeight()
  print(string.format("MEDIDA alto antes de tu primera misión sin nada listo: %d px (antes 60)", alto))
  REVISA(alto <= 24, "la línea mide " .. tostring(alto) .. " px (24 como mucho)")
  -- (1.9.4: ahí va tu tanda; «Misiones cerca» solo si no hay tanda, como en el nivel más alto. Lo demás: prueba_194_mis_misiones_tanda)
  REVISA(tostring(ui.linea.Boton.Texto:GetText()):find("tanda", 1, true), "la línea no ofrece la tanda")
  local Td = Ru.Tanda
  local estado = Td.Estado
  Td.Estado = function() return nil end
  rehacer()
  REVISA(tostring(ui.linea.Texto:GetText()):find("Ninguna misión lista", 1, true), "la línea no dice que no hay nada listo")
  local b = ui.linea.Boton
  REVISA(b and b:IsShown() and tostring(b.Texto and b.Texto:GetText()):find("Misiones cerca", 1, true), "sin tanda, «Misiones cerca» no sigue en la línea")
  local fue
  local Ci, Rc = Ru.Circuito, Ru.Recoger
  local a1, a2 = Ci and Ci.Ahora, Rc and Rc.Ahora
  if Ci then Ci.Ahora = function() fue = true end end
  if Rc then Rc.Ahora = function() fue = true end end
  if b and b.alClic then b.alClic(b) end
  if Ci then Ci.Ahora = a1 end
  if Rc then Rc.Ahora = a2 end
  REVISA(fue, "el botón de la línea no arma «Misiones cerca»")
  Td.Estado = estado
end)

PASO("68: con misiones listas, la tarjeta de siempre (y debajo, la línea de la tanda)", function()
  listas[69] = true
  rehacer()
  local ui = Ru.PaginaUI
  REVISA(ui.barra:IsShown(), "con una lista no sale la tarjeta de «Entregar lo listo»")
  -- (1.9.5: la tanda y «¿Cuánto tiempo tienes?» siguen a la mano con algo listo: la línea, debajo de la tarjeta)
  REVISA(ui.linea:IsShown() and ui.linea.Rato:IsShown(), "con una lista se pierde la línea de la tanda")
  REVISA(not tostring(ui.linea.Texto:GetText()):find("Ninguna misión lista", 1, true), "la línea dice que no hay ninguna lista y sí hay")
  REVISA(tostring(Ru.AccionPagina().titulo):find("1 misión lista", 1, true), "arriba no dice tu misión lista: " .. tostring(Ru.AccionPagina().titulo))
  local x = porTitulo(ui.listas, "Los restos de Stalvan")
  REVISA(x and x.texto:find("[30]", 1, true), "la lista no lleva su nivel: " .. tostring(x and x.texto))
  listas[69] = nil
  rehacer()
end)

PASO("68: la que sigues va primero en su lista", function()
  local function grupoOcaso()
    for _, x in ipairs(Ru.PaginaUI.grupos or {}) do if tostring(x.nombre):find(OCASO, 1, true) then return x end end
  end
  local t0 = tarjetas(grupoOcaso() and grupoOcaso().rej)
  if not REVISA(#t0 >= 2, "el grupo del Ocaso no tiene dos misiones: " .. #t0) then return end
  local ultima = t0[#t0]
  local qid
  for q, i in pairs(porId) do if REGISTRO[i][2] == ultima.titulo then qid = q end end
  local Se = Ru.Seguida
  local antes = Se.Actual
  Se.Actual = function() return qid end
  rehacer()
  local t = tarjetas(grupoOcaso() and grupoOcaso().rej)
  REVISA(t[1] and t[1].titulo == ultima.titulo, "la que sigues («" .. ultima.titulo .. "») no va primero en su grupo: " .. tostring(t[1] and t[1].titulo))
  REVISA(t[1] and t[1].d.elegida, "la que sigues no va marcada")
  Se.Actual = antes
  rehacer()
end)
PRUEBA_FIN("1.7.9 interfaz misiones")
