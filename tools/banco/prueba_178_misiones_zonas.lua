-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.8 (misiones): «Por terminar» de Mis misiones por zona, por continente o todas juntas
-- (src/Alfa_Rutas/MisMisionesZonas.lua y Pagina.lua).
--
-- Toxic, 14/12, guerrero 37 jugando solo: «separar misiones por mapa o zona o ambas». Antes «Por terminar» era una
-- lista plana (la de la mazmorra de Ventormenta en medio de las de Elwynn y del Ocaso), sin saber cuál era de dónde.
-- Ahora: una cabecera por zona con su cuenta, la zona donde estás primero y luego las más cercanas; las de mazmorra
-- juntas por mazmorra; un selector «Por zona / Por continente / Todas juntas» (de fábrica «Por zona»); cada grupo
-- se pliega. Dentro de una mazmorra (con nombres secretos del juego) va primero la mazmorra, sin errores.
PRUEBA_AREA("1.7.8 misiones por zona")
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
local function titulos(g)
  local t = {}
  for i, e in ipairs(g and g.rej and g.rej.elementos or {}) do t[i] = e:IsShown() and tostring(e.Titulo and e.Titulo:GetText()) or nil end
  return t
end

PASO("de fábrica, «Por terminar» va por zona: tu zona primero, con su cuenta", function()
  REVISA(Zm ~= nil, "no existe Rutas/MisMisionesZonas.lua: «Por terminar» sigue siendo una lista plana")
  abrir()
  REVISA(N.Ajuste("rutas.agrupar") == "zona", "el ajuste de fábrica no es «zona»: " .. tostring(N.Ajuste("rutas.agrupar")))
  local gs = grupos()
  if not REVISA(#gs >= 4, "no agrupa por zona: " .. resumen()) then return end
  REVISA(gs[1].nombre == OCASO and gs[1].aqui and gs[1].n == 2, "la zona donde estás no va primero con sus 2: " .. resumen())
  REVISA(tostring(gs[1].sec.Titulo:GetText()):find(OCASO, 1, true) and gs[1].sec.Cuenta:GetText() == "2",
    "la cabecera no dice la zona y cuántas: " .. tostring(gs[1].sec.Titulo:GetText()) .. " / " .. tostring(gs[1].sec.Cuenta:GetText()))
  local el = buscar(ELWYNN)
  REVISA(el and el.n == 2 and not el.aqui, "las de Elwynn no van juntas: " .. resumen())
  REVISA(#Ru.PaginaUI.faltan.elementos == 7, "no salen las 7 por terminar: " .. #Ru.PaginaUI.faltan.elementos)
  local zep = buscar(ZEPHRAS)
  REVISA(zep and zep.n == 1, "la de Forever (sin datos de Alfa) no sale con la zona de tu registro: " .. resumen())
end)

PASO("las de mazmorra van juntas por mazmorra, con su nombre (no el de la ciudad)", function()
  local mz = buscar("(mazmorra)")
  if not REVISA(mz, "no hay grupo de mazmorra: " .. resumen()) then return end
  REVISA(mz.mazmorra and tostring(mz.nombre):find("Las Mazmorras", 1, true), "la de la mazmorra no lleva el nombre de la mazmorra: " .. resumen())
  REVISA(not buscar(VENTORMENTA), "sale como si fuera de Ventormenta: " .. resumen())
  local t = titulos(mz)
  REVISA(t[1] == "La furia mora en las profundidades", "la misión no está en su mazmorra: " .. table.concat(t, ", "))
  -- la del otro continente, después de las de este
  local _, iBr = buscar("Cavernas de Brazanegra")
  local _, iEl = buscar(ELWYNN)
  REVISA(iBr and iEl and iBr > iEl, "la mazmorra de Kalimdor va antes que Elwynn: " .. resumen())
end)

PASO("cada grupo se pliega y se despliega con un clic", function()
  local el = buscar(ELWYNN)
  -- (1.7.9, 55: se pliega con un clic en el nombre del grupo; el enlace de la derecha ahora es «Ir»)
  local boton = el and (el.nombreBoton or el.sec.Enlace)
  if not REVISA(boton, "la cabecera de Elwynn no tiene con qué plegarse") then return end
  FIRE(boton, "OnClick", "LeftButton")
  RUN_TIMERS(3)
  el = buscar(ELWYNN)
  REVISA(el.plegado and not el.rej:IsShown(), "no se plegó: " .. resumen())
  REVISA(el.sec:IsShown() and el.sec.Cuenta:GetText() == "2", "plegado ya no dice cuántas lleva")
  REVISA(buscar(OCASO).rej:IsShown(), "plegar Elwynn plegó también otras")
  FIRE(buscar(ELWYNN).nombreBoton or buscar(ELWYNN).sec.Enlace, "OnClick", "LeftButton")
  RUN_TIMERS(3)
  REVISA(not buscar(ELWYNN).plegado and buscar(ELWYNN).rej:IsShown(), "no se desplegó: " .. resumen())
end)

PASO("«Por continente» y «Todas juntas», del selector de la página", function()
  local seg = Ru.PaginaUI.modo
  if not REVISA(seg and seg:IsShown() and seg.botones and #seg.botones == 4, "no hay selector «Por zona / Por continente / Todas juntas / Lo que más rinde» (1.9.5)") then return end
  FIRE(seg.botones[2], "OnClick", "LeftButton")
  RUN_TIMERS(3)
  REVISA(N.Ajuste("rutas.agrupar") == "continente", "el selector no guarda «continente»")
  local gs = grupos()
  REVISA(#gs == 3 and gs[1].aqui and gs[1].n == 5, "por continente no salen Reinos del Este (5, aquí), Kalimdor y Otras: " .. resumen())
  REVISA(gs[2] and gs[2].n == 1 and not gs[2].otras, "Kalimdor no sale aparte: " .. resumen())
  -- (la de Forever, sin zona sabida en el mapa: en «Otras misiones», al final)
  REVISA(gs[3] and gs[3].nombre == "Otras misiones" and gs[3].n == 1, "la de Forever no va al final en «Otras misiones»: " .. resumen())
  FIRE(seg.botones[3], "OnClick", "LeftButton")
  RUN_TIMERS(3)
  gs = grupos()
  REVISA(#gs == 1 and gs[1].n == 7 and not gs[1].sec:IsShown(), "«Todas juntas» no es la lista de siempre: " .. resumen())
  FIRE(seg.botones[1], "OnClick", "LeftButton")
  RUN_TIMERS(3)
  REVISA(grupos()[1].nombre == OCASO, "volver a «Por zona» no vuelve: " .. resumen())
end)

-- Foto para el cartel de la 1.7.8, solo si se pide (BANCO_178_FOTO=1).
if (os.getenv("BANCO_178_FOTO") or "") ~= "" and DUMP then
  PASO("foto: «Por terminar» por zona", function()
    abrir()
    local o = N.Ventana and N.Ventana.Marco and N.Ventana.Marco()
    if not REVISA(o and o:IsShown(), "la ventana no está abierta para la foto") then return end
    SNAPSHOTS = SNAPSHOTS or {}
    local entries, l, b, w, h = DUMP(o)
    SNAPSHOTS["178-misiones-zona"] = { entries = entries, l = l, b = b, w = w, h = h }
  end)
end

PASO("dentro de la mazmorra va primero la mazmorra, aunque el juego dé los nombres en secreto", function()
  local ii, gi, rz = IsInInstance, GetInstanceInfo, GetRealZoneText
  IsInInstance = function() return true, "party" end
  GetInstanceInfo = function() return "Las Mazmorras", "party", 1, "Normal", 5, 0, false, 34 end
  GetRealZoneText = function() return SECRETO("Las Mazmorras") end
  cabSecreta = true
  local errores = 0
  local eh = geterrorhandler()
  seterrorhandler(function(e) errores = errores + 1 print("ERROR DE LUA: " .. tostring(e)) end)
  Ru.Rehacer()
  RUN_TIMERS(3)
  seterrorhandler(eh)
  IsInInstance, GetInstanceInfo, GetRealZoneText = ii, gi, rz
  cabSecreta = false
  REVISA(errores == 0, errores .. " errores de Lua con los nombres secretos")
  local g = grupos()[1]
  REVISA(g and g.mazmorra and g.aqui, "dentro de la mazmorra no va primero: " .. resumen())
end)

-- (revisión) Una de Forever sin datos de Alfa cuyo encabezado es la zona donde estás: por continente va con la tuya.
PASO("una de Forever en tu zona va con tu continente, no en «Otras misiones»", function()
  REGISTRO[11].cab = OCASO
  Zm.Olvidar()
  Zm.PonerModo("continente")
  Ru.Rehacer()
  RUN_TIMERS(3)
  local gs = grupos()
  REVISA(gs[1] and gs[1].aqui and gs[1].n == 6, "la de Forever del Ocaso no va con Reinos del Este: " .. resumen())
  REVISA(not buscar("Otras misiones"), "la de Forever del Ocaso sale en «Otras misiones»: " .. resumen())
  Zm.PonerModo("zona")
  Ru.Rehacer()
  RUN_TIMERS(3)
  REVISA(grupos()[1].nombre == OCASO and grupos()[1].n == 3, "por zona no va con las del Ocaso: " .. resumen())
  REGISTRO[11].cab = ZEPHRAS
  Zm.Olvidar()
end)

PRUEBA_FIN()
