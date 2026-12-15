-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.9 (mejora 47): «Ver en el mapa» una sola misión.
--
-- Mis misiones es la página más abierta, pero nada abría el mapa en una misión: había que prender una capa
-- que enseña todas. Ahora el clic derecho en el renglón de una misión abre el mapa de Alfa encuadrado en
-- ella y la pinta sola (su capa de un rato, quests.una), sin tocar tus capas; se va al cerrar el mapa.
-- Una misión de Forever sin lugar aprendido no lo ofrece. (El registro es el de prueba_178_misiones_zonas.)
PRUEBA_AREA("1.7.9 mapa: ver una misión en el mapa")
JUGADOR_TOXIC()
-- El registro como lo enseña el juego: encabezado (la zona) y debajo sus misiones. 30500: una de Forever, sin datos de Alfa.
local ELWYNN, OCASO, VENTORMENTA, BRAZANEGRA, ZEPHRAS = "Bosque de Elwynn", "Bosque del Ocaso", "Ventormenta", "Cavernas de Brazanegra", "Islas Zephras"
local REGISTRO = {
  { cab = ELWYNN }, { 52, "Protege la frontera" }, { 106, "Joven amor" },
  { cab = OCASO }, { 67, "La enfermedad" }, { 69, "Los restos de Stalvan" },
  { cab = VENTORMENTA }, { 386, "La furia mora en las profundidades" },
  { cab = BRAZANEGRA }, { 1199, "Profundidades" },
  { cab = ZEPHRAS }, { 30500, "La senda de la venganza" },
}
local porId, ORDEN = {}, {}
for i, e in ipairs(REGISTRO) do if e[1] then porId[e[1]] = i ORDEN[#ORDEN + 1] = e[1] end end
local QL = C_QuestLog
local cabSecreta = false
QL.IsOnQuest = function(q) return porId[q] ~= nil end
QL.ReadyForTurnIn = function() return false end
QL.IsComplete = function() return false end
QL.IsFailed = function() return false end
QL.GetQuestObjectives = function(q) return porId[q] and { { text = "Colmillos: 3/8", type = "item", finished = false, numFulfilled = 3, numRequired = 8 } } or {} end
QL.GetNumQuestLogEntries = function() return #REGISTRO, #ORDEN end
QL.GetLogIndexForQuestID = function(q) return porId[q] end
QL.IsQuestFlaggedCompleted = function() return false end
QL.GetTitleForQuestID = function(q) return porId[q] and REGISTRO[porId[q]][2] or nil end
QL.GetQuestDifficultyLevel = function() return 30 end
QL.GetInfo = function(i)
  local e = REGISTRO[i]
  if not e then return nil end
  if e.cab then return { title = cabSecreta and SECRETO(e.cab) or e.cab, isHeader = true, isHidden = false, level = 0 } end
  return { questID = e[1], title = e[2], isHeader = false, isHidden = false, level = 30 }
end
QL.GetNextWaypoint = nil
-- Los nombres de las áreas, como los da el juego (el de la zona es el mismo que el de su mapa).
local AREAS = { [12] = 1429, [10] = 1431 }
C_Map.GetAreaInfo = function(a)
  if AREAS[a] then local i = C_Map.GetMapInfo(AREAS[a]) return i and i.name end
  if a == 717 then return "Las Mazmorras" end
  if a == 719 then return "Cavernas de Brazanegra" end
  return nil
end
PRUEBA_ENTRAR()
FIEL_POSICION_MAPA(1431, 0.45, 0.5) -- Bosque del Ocaso
FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
FIRE_EVENT("QUEST_LOG_UPDATE")
RUN_TIMERS(3)
AlfaDatos.Cargar()
local N = AlfaNucleo
local Ru = NS_OF("Alfa_Rutas")
local Zm = Ru.MisionesZonas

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
local function grupos()
  local ui = Ru.PaginaUI
  return ui and ui.grupos or {}
end
local function resumen()
  local t = {}
  for i, g in ipairs(grupos()) do t[i] = tostring(g.nombre) .. "=" .. tostring(g.n) .. (g.aqui and "*" or "") .. (g.plegado and "(plegado)" or "") end
  return table.concat(t, " | ")
end
local function buscar(trozo)
  for i, g in ipairs(grupos()) do if tostring(g.nombre):find(trozo, 1, true) then return g, i end end
end
local Mu = NS_OF("Alfa_Mundo")
local V, Mc, Pn = Mu.Ventana, Mu.Marcas, N.Pines
N.Datos("mundo").atajosVistos = true
local function renglon(titulo)
  for _, g in ipairs(grupos()) do
    for _, e in ipairs(g.rej and g.rej.elementos or {}) do
      if e:IsShown() and e.Titulo and e.Titulo:GetText() == titulo then return e end
    end
  end
end
local function capas()
  local t = {}
  for _, k in ipairs({ "qol.mapObjectives", "qol.turnInMarkers", "qol.availableQuests", "qol.minimapObjectives" }) do t[#t + 1] = tostring(N.Ajuste(k)) end
  return table.concat(t, ",")
end

PASO("47: el renglón de una misión con lugar ofrece «Ver en el mapa» con el clic derecho", function()
  abrir()
  local e = renglon("Protege la frontera")
  if not REVISA(e, "no está el renglón de «Protege la frontera»: " .. resumen()) then return end
  local d = e.alfaDatos or {}
  REVISA(type(d.alClicDerecho) == "function", "el renglón no tiene clic derecho para verla en el mapa")
  REVISA(tostring(d.ayuda):find("Clic derecho: dónde se hace, en el mapa.", 1, true), "la ayuda del renglón no dice el clic derecho: " .. tostring(d.ayuda))
  local f = renglon("La senda de la venganza")
  REVISA(f and not (f.alfaDatos or {}).alClicDerecho, "la de Forever sin lugar aprendido ofrece verla en el mapa")
end)

PASO("47: un clic derecho abre el mapa encuadrado en ella, pintada sola, sin tocar tus capas", function()
  local e = renglon("Protege la frontera")
  if not e then return end
  local antes = capas()
  local obj = #(Pn.Lista("quests.objectives") or {})
  FIRE(e, "OnClick", "RightButton")
  RUN_TIMERS(2)
  for _ = 1, 40 do RATON_ADELANTAR(0.05, 0.05, true) end
  REVISA(V.Visible(), "no se abrió el mapa de Alfa")
  REVISA(V.MisionVista() == 52, "el mapa no sabe qué misión enseña: " .. tostring(V.MisionVista()))
  local pines = Pn.Lista(V.CAPA_MISION) or {}
  if not REVISA(#pines > 0, "la misión no se pintó en su capa") then return end
  REVISA(capas() == antes, "tocó tus capas de misiones: " .. antes .. " -> " .. capas())
  REVISA(#(Pn.Lista("quests.objectives") or {}) == obj, "cambió la capa de objetivos de todas tus misiones")
  local n = Mc.Dibujados and Mc.Dibujados(V.CAPA_MISION) or 0
  local cu, cv, z = V.Vista()
  print(string.format("PRUEBA: %d pines de la misión, %d en el mapa de Alfa; vista %.3f %.3f zoom %.1f", #pines, n, cu, cv, z))
  REVISA(n > 0, "el mapa de Alfa no pinta la misión")
  -- encuadrada: el centro de la vista cae entre sus pines
  local u0, v0, u1, v1
  for _, p in ipairs(pines) do
    local u, v = Mu.Geo.DePin(p)
    if u then u0, v0, u1, v1 = math.min(u0 or u, u), math.min(v0 or v, v), math.max(u1 or u, u), math.max(v1 or v, v) end
  end
  REVISA(u0 and cu >= u0 - 0.01 and cu <= u1 + 0.01 and cv >= v0 - 0.01 and cv <= v1 + 0.01, "el mapa no quedó sobre la misión")
  REVISA(z >= 3, "el mapa no se acercó a la misión: zoom " .. tostring(z))
  SNAP("179-mapa-mision", rawget(_G, "AlfaMundoMapa"))
end)

PASO("47: al cerrar el mapa, la capa de la misión se va", function()
  V.Cerrar()
  RUN_TIMERS(1)
  REVISA(#(Pn.Lista(V.CAPA_MISION) or {}) == 0 and V.MisionVista() == nil, "la misión se quedó pintada al cerrar el mapa")
  -- y abrir el mapa luego no la trae de vuelta
  V.Abrir()
  RUN_TIMERS(2)
  REVISA(#(Pn.Lista(V.CAPA_MISION) or {}) == 0, "al reabrir el mapa volvió la misión")
  V.Cerrar()
end)

PASO("47: el clic izquierdo sigue siendo seguirla", function()
  local e = renglon("Protege la frontera")
  if not e then return end
  FIRE(e, "OnClick", "LeftButton")
  RUN_TIMERS(3)
  REVISA(not V.Visible(), "el clic izquierdo abrió el mapa")
end)

PRUEBA_FIN("1.7.9 mapa: ver una misión en el mapa")
