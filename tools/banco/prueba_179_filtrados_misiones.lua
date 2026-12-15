-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.9 (filtrados): Mis misiones (src/Alfa_Rutas/Pagina.lua, MisMisionesZonas.lua) y la ficha de
-- una mazmorra (src/Alfa_Mazmorras/Vista.lua).
--
--   54. «Lo que cae aquí» desde tu mazmorra: una tarjeta junto a la de tu mazmorra en Mis misiones y un botón en su
--       ficha (antes, 3-4 clics en la Enciclopedia).
--   55. La cabecera de cada zona de «Por terminar» lleva «Ir» (la flecha a la más cercana, o a la entrada de la
--       mazmorra); plegar es un clic en el nombre del grupo. Antes solo «Ver/Ocultar», que nadie usaba.
--   56. Las grises van al final de su grupo, apagadas, con «gris: ya no vale la pena». Nada se abandona solo.
--   57. Con la página abierta, un cambio de bolsas solo la rehace si cambió lo que ella muestra (vender diez cosas
--       eran hasta diez repintados).
--   59. Dentro de una mazmorra, lo de otras zonas se esconde en una línea («y N misiones de otras zonas»), solo esa
--       visita.
PRUEBA_AREA("1.7.9 filtrados: mis misiones")
JUGADOR_TOXIC()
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
local listas = {}
local juntados = 3
QL.IsOnQuest = function(q) return porId[q] ~= nil end
QL.ReadyForTurnIn = function(q) return listas[q] == true end
QL.IsComplete = function(q) return listas[q] == true end
QL.IsFailed = function() return false end
QL.GetQuestObjectives = function(q)
  if not porId[q] then return {} end
  if q == 52 then return { { text = "Colmillos: " .. juntados .. "/8", type = "item", finished = listas[q] == true, numFulfilled = juntados, numRequired = 8 } } end
  return { { text = "Lobos: 1/8", type = "monster", finished = false, numFulfilled = 1, numRequired = 8 } }
end
QL.GetNumQuestLogEntries = function() return #REGISTRO, #ORDEN end
QL.GetLogIndexForQuestID = function(q) return porId[q] end
QL.IsQuestFlaggedCompleted = function() return false end
QL.GetTitleForQuestID = function(q) return porId[q] and REGISTRO[porId[q]][2] or nil end
QL.GetQuestDifficultyLevel = function() return 30 end
QL.GetInfo = function(i)
  local e = REGISTRO[i]
  if not e then return nil end
  if e.cab then return { title = e.cab, isHeader = true, isHidden = false, level = 0 } end
  return { questID = e[1], title = e[2], isHeader = false, isHidden = false, level = 30 }
end
QL.GetNextWaypoint = nil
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

-- (lo que hace «Ir» se anota; la flecha de verdad cerraría la ventana)
local llevado, entrada, botin
AlfaRuta.LlevameMision = function(q) llevado = q return true end
AlfaMazmorras.Entrada = function(key) entrada = key return true end
local E = rawget(_G, "AlfaEnciclopedia")
if type(E) == "table" then E.BotinZona = function(ref) botin = ref return true end end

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
local function grupos() local ui = Ru.PaginaUI return ui and ui.grupos or {} end
local function resumen()
  local t = {}
  for i, g in ipairs(grupos()) do t[i] = tostring(g.nombre) .. "=" .. tostring(g.n) .. (g.aqui and "*" or "") .. (g.fuera and "(fuera)" or "") .. (g.plegado and "(plegado)" or "") end
  return table.concat(t, " | ")
end
local function buscar(trozo)
  for i, g in ipairs(grupos()) do if tostring(g.nombre):find(trozo, 1, true) then return g, i end end
end
local function tarjetas(rej)
  local t = {}
  for _, e in ipairs(rej and rej.elementos or {}) do if e:IsShown() then t[#t + 1] = e end end
  return t
end
local function titulo(e) return tostring(e and e.Titulo and e.Titulo:GetText()) end
local function rehacer()
  Ru.Rehacer()
  RUN_TIMERS(3)
end

PASO("57: con la página abierta, vender cosas no la rehace entera", function()
  abrir()
  if not REVISA(Ru.PaginaUI and #grupos() > 0, "no se abrió Mis misiones: " .. resumen()) then return end
  local veces = 0
  local orig = N.RehacerPagina
  N.RehacerPagina = function(...) veces = veces + 1 return orig(...) end
  for _ = 1, 10 do
    FIRE_EVENT("BAG_UPDATE_DELAYED")
    RUN_TIMERS(1)
  end
  REVISA(veces == 0, "10 cambios de bolsas (vender al comerciante) rehicieron la página " .. veces .. " veces")
  -- pero juntar los 8 colmillos sí: la misión pasa a «Listas»
  veces = 0
  juntados, listas[52] = 8, true
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  RUN_TIMERS(3)
  N.RehacerPagina = orig
  RUN_TIMERS(3)
  REVISA(veces >= 1, "juntar lo que pide una misión no rehízo la página")
  local enListas = false
  for _, e in ipairs(tarjetas(Ru.PaginaUI.listas)) do if titulo(e) == "Protege la frontera" then enListas = true end end
  REVISA(enListas, "la misión lista no pasó a «Listas»")
  juntados, listas[52] = 3, nil
  rehacer()
end)

PASO("55: cada zona lleva «Ir» a la más cercana; plegar es un clic en su nombre", function()
  local el = buscar(ELWYNN)
  if not REVISA(el and el.sec.Enlace and el.sec.Enlace:IsShown(), "la cabecera de Elwynn no tiene enlace: " .. resumen()) then return end
  REVISA(el.sec.Enlace.Texto and el.sec.Enlace.Texto:GetText() == "Ir", "el enlace de la cabecera no es «Ir»: " .. tostring(el.sec.Enlace.Texto and el.sec.Enlace.Texto:GetText()))
  llevado = nil
  FIRE(el.sec.Enlace, "OnClick", "LeftButton")
  RUN_TIMERS(1)
  REVISA(llevado == 52 or llevado == 106, "«Ir» de Elwynn no puso la flecha a una de sus misiones: " .. tostring(llevado))
  -- una mazmorra donde no estás: a su entrada
  local mz = buscar("(mazmorra)")
  if REVISA(mz and mz.sec.Enlace, "no hay grupo de mazmorra: " .. resumen()) then
    entrada, llevado = nil, nil
    FIRE(mz.sec.Enlace, "OnClick", "LeftButton")
    RUN_TIMERS(1)
    REVISA(entrada == "stormwind-stockade", "«Ir» de Las Mazmorras no lleva a su entrada: " .. tostring(entrada) .. " / " .. tostring(llevado))
  end
  -- plegar: el nombre del grupo
  el = buscar(ELWYNN)
  if not REVISA(el.nombreBoton, "el nombre del grupo no se puede clicar") then return end
  FIRE(el.nombreBoton, "OnClick", "LeftButton")
  RUN_TIMERS(3)
  REVISA(buscar(ELWYNN).plegado and not buscar(ELWYNN).rej:IsShown(), "el clic en el nombre no plegó Elwynn: " .. resumen())
  FIRE(buscar(ELWYNN).nombreBoton, "OnClick", "LeftButton")
  RUN_TIMERS(3)
  REVISA(not buscar(ELWYNN).plegado, "otro clic en el nombre no lo desplegó: " .. resumen())
end)

PASO("56: las grises van al final de su grupo, apagadas", function()
  local Gr = Ru.Grises
  local lista = Gr.Lista
  Gr.Lista = function() return { { qid = 52, titulo = "Protege la frontera", nivel = 10 } } end
  rehacer()
  local el = buscar(ELWYNN)
  local t = tarjetas(el and el.rej)
  REVISA(#t == 2 and titulo(t[1]) == "Joven amor" and titulo(t[2]) == "Protege la frontera",
    "la gris no va al final de Elwynn: " .. titulo(t[1]) .. ", " .. titulo(t[2]))
  local gris = t[2]
  REVISA(gris and tostring(gris.Texto and gris.Texto:GetText()):find("ya no vale la pena", 1, true), "la gris no dice que ya no vale la pena: " .. tostring(gris and gris.Texto and gris.Texto:GetText()))
  REVISA(gris and gris.Titulo.alfaColor == "textoTenue", "la gris no se ve apagada: " .. tostring(gris and gris.Titulo.alfaColor))
  REVISA(t[1] and t[1].Titulo.alfaColor ~= "textoTenue", "la que no es gris se ve apagada")
  -- sin poder juzgar (sin datos, en pelea): nada se marca
  Gr.Lista = function() return nil, "sinDatos" end
  rehacer()
  t = tarjetas(buscar(ELWYNN).rej)
  REVISA(titulo(t[1]) == "Protege la frontera" and t[1].Titulo.alfaColor ~= "textoTenue", "sin poder juzgar, igual marcó una gris")
  Gr.Lista = lista
  rehacer()
end)

local ii, gi = IsInInstance, GetInstanceInfo
local function entrar(mapa)
  IsInInstance = function() return true, "party" end
  GetInstanceInfo = function() return "Las Mazmorras", "party", 1, "Normal", 5, 0, false, mapa end
end
local function salir() IsInInstance, GetInstanceInfo = ii, gi end

PASO("59: dentro de la mazmorra, lo de otras zonas en una sola línea (solo esa visita)", function()
  entrar(34)
  rehacer()
  local gs = grupos()
  REVISA(gs[1] and gs[1].mazmorra and gs[1].aqui and not gs[1].fuera, "dentro de la mazmorra no va primero: " .. resumen())
  local visibles = 0
  for _, g in ipairs(gs) do if g.rej:IsShown() then visibles = visibles + 1 end end
  REVISA(visibles == 1, "dentro se ven " .. visibles .. " grupos, no solo el de la mazmorra: " .. resumen())
  local oz = Ru.PaginaUI.otrasZonas
  local linea = tarjetas(oz)[1]
  REVISA(oz and oz:IsShown() and linea and titulo(linea) == "y 6 misiones de otras zonas", "no sale «y 6 misiones de otras zonas»: " .. titulo(linea))
  if linea then
    FIRE(linea, "OnClick", "LeftButton")
    RUN_TIMERS(3)
    visibles = 0
    for _, g in ipairs(grupos()) do if g.rej:IsShown() then visibles = visibles + 1 end end
    REVISA(visibles == #grupos() and not oz:IsShown(), "el clic en la línea no enseñó lo de otras zonas: " .. resumen())
  end
  -- otro repintado en la misma visita: siguen a la vista
  rehacer()
  REVISA(not buscar(ELWYNN).fuera, "en la misma visita volvieron a esconderse: " .. resumen())
  -- sales y vuelves a entrar: otra visita, otra vez escondidas
  salir()
  rehacer()
  REVISA(not buscar(ELWYNN).fuera and not Ru.PaginaUI.otrasZonas:IsShown(), "afuera siguen escondidas: " .. resumen())
  entrar(34)
  rehacer()
  REVISA(buscar(ELWYNN).fuera, "en la visita nueva no se escondieron: " .. resumen())
  -- una instancia que no se sabe: nada se esconde
  entrar(9999)
  rehacer()
  REVISA(not buscar(ELWYNN).fuera and not Ru.PaginaUI.otrasZonas:IsShown(), "sin saber la mazmorra, igual escondió: " .. resumen())
  salir()
  rehacer()
end)

PASO("59 (revisión): sales con Mis misiones cerrada y vuelves a entrar: otra visita", function()
  entrar(34)
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  rehacer()
  local linea = tarjetas(Ru.PaginaUI.otrasZonas)[1]
  if not REVISA(linea, "no sale la línea de otras zonas: " .. resumen()) then salir() rehacer() return end
  FIRE(linea, "OnClick", "LeftButton")
  RUN_TIMERS(3)
  REVISA(Zm.Visita() and Zm.Visita().verOtras, "el clic en la línea no enseñó lo de otras zonas")
  -- cierras la ventana: nadie repinta Mis misiones; sales (pantalla de carga) y entras otra vez
  local w = Ru.PaginaUI.otrasZonas
  while w:GetParent() and w:GetParent() ~= UIParent do w = w:GetParent() end
  w:Hide()
  RUN_TIMERS(1)
  REVISA(not Ru.PaginaUI.otrasZonas:IsVisible(), "no se pudo cerrar la ventana de Alfa")
  salir()
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  RUN_TIMERS(1)
  entrar(34)
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  RUN_TIMERS(1)
  w:Show()
  abrir()
  rehacer()
  REVISA(buscar(ELWYNN) and buscar(ELWYNN).fuera and Ru.PaginaUI.otrasZonas:IsShown(),
    "en otra vuelta a la misma mazmorra, lo de otras zonas seguía a la vista (la visita de antes no se olvidó): " .. resumen())
  salir()
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  rehacer()
end)

PASO("54: «Lo que cae aquí» junto a tu mazmorra y en su ficha", function()
  local dentroOrig = AlfaMazmorras.Dentro
  AlfaMazmorras.Dentro = function() return { key = "stormwind-stockade", nombre = "Las Mazmorras", faltan = 1, abrir = function() end } end
  entrar(34)
  rehacer()
  local t = tarjetas(Ru.PaginaUI.dentro)
  local b
  for _, e in ipairs(t) do if titulo(e) == "Lo que cae aquí" then b = e end end
  REVISA(b, "junto a tu mazmorra no sale «Lo que cae aquí»: " .. #t .. " tarjetas")
  if b then
    botin = nil
    FIRE(b, "OnClick", "LeftButton")
    RUN_TIMERS(1)
    REVISA(botin == "aqui", "el clic no abre lo que cae aquí en la Enciclopedia: " .. tostring(botin))
  end
  AlfaMazmorras.Dentro = dentroOrig
  salir()
  rehacer()
  -- la ficha de la mazmorra (Mazmorras): su botón
  local Mz = NS_OF("Alfa_Mazmorras")
  local V = Mz and Mz.V
  if not REVISA(V and V.BotinDe, "la ficha de la mazmorra no sabe abrir lo que cae ahí") then return end
  botin = nil
  V.BotinDe("stormwind-stockade")
  REVISA(botin == "m34", "la ficha no abre el botín de Las Mazmorras: " .. tostring(botin))
  V.AbrirMazmorra("stormwind-stockade")
  RUN_TIMERS(5)
  local boton
  for _, f in ipairs(ALL_FRAMES()) do
    if f.alfaBoton and f.Texto and f.Texto.GetText and f.Texto:GetText() == "Lo que cae aquí" and f:IsVisible() then boton = f end
  end
  REVISA(boton, "en la ficha de la mazmorra no se ve «Lo que cae aquí»")
  if boton then
    botin = nil
    FIRE(boton, "OnClick", "LeftButton")
    RUN_TIMERS(1)
    REVISA(botin == "m34", "el botón de la ficha no abre su botín: " .. tostring(botin))
  end
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
