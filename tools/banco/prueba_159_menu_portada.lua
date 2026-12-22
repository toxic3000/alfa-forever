-- banco: BANCO_COMPLETAS=1
-- banco: BANCO_FIEL=1
-- Prueba de la 1.5.9 (menu): la portada (Inicio), Mis misiones y Mis oficios.
--
-- Toxic, 07/12/2026: la franja del lobo se queda; lo demás, una sola pantalla que conteste «¿qué hago?»: tu guía,
-- casillas para marcar lo que quieres y tu ruta con Empezar, los lugares a un clic y, solo si hace falta, lo
-- urgente. Los números viven en Mi personaje > Cómo voy.
PRUEBA_AREA("1.5.9 portada")
JUGADOR_TOXIC()
-- Tres misiones listas y dos por terminar.
local LOG = { { 187, "La ofrenda de los tigres", true }, { 6612, "Carta para el cocinero", true }, { 303, "Los hijos del hierro", true },
  { 1199, "Veinticinco colmillos" }, { 1275, "Los restos del naufragio" } }
local porId = {}
for i, q in ipairs(LOG) do porId[q[1]] = i end
local QL = C_QuestLog
local function listo(q) local i = porId[q] return i ~= nil and LOG[i][3] == true end
QL.IsOnQuest = function(q) return porId[q] ~= nil end
QL.ReadyForTurnIn, QL.IsComplete = listo, listo
QL.IsFailed = function() return false end
QL.GetQuestObjectives = function(q) return porId[q] and { { text = "Colmillos", type = "item", finished = listo(q), numFulfilled = listo(q) and 8 or 3, numRequired = 8 } } or {} end
QL.GetNumQuestLogEntries = function() return #LOG, #LOG end
QL.GetLogIndexForQuestID = function(q) return porId[q] end
QL.IsQuestFlaggedCompleted = function() return false end
QL.GetTitleForQuestID = function(q) return porId[q] and LOG[porId[q]][2] or nil end
QL.GetQuestDifficultyLevel = function() return 35 end
QL.GetInfo = function(i) local q = LOG[i] return q and { questID = q[1], title = q[2], isHeader = false, isHidden = false, level = 35 } or nil end
QL.GetNextWaypoint = nil
PRUEBA_ENTRAR()
FIEL_POSICION_MAPA(1434, 0.38, 0.12) -- Vega de Tuercespina
FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
FIRE_EVENT("QUEST_LOG_UPDATE")
RUN_TIMERS(3)
AlfaDatos.Cargar()
local N = AlfaNucleo
local O = N.Ventana
local Ini, Ru = NS_OF("Alfa_Inicio"), NS_OF("Alfa_Rutas")
local Po, P = Ini.Portada, Ini.Pagina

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
local function abrir(clave)
  N.Emitir("SHOW_OPTIONS", clave)
  RUN_TIMERS(3)
end
local function cabe(cual)
  local alto, ve = Po.view:GetHeight(), N.AltoPagina()
  REVISA(alto <= ve + 1, format("%s: la portada mide %d y se ven %d: hay que bajar", cual, alto, ve))
end

PASO("la franja del lobo, intacta y hasta arriba", function()
  abrir("inicio")
  if not REVISA(Po and Po.tablero, "no hay portada") then return end
  REVISA(P.saludo and P.saludo:IsVisible(), "no se ve la franja del lobo")
  local b = Po.tablero.Extra.bloques[1]
  REVISA(b and b.b == P.saludo, "la franja del lobo no es lo primero")
  REVISA(P.saludo.Cifras or P.saludo.cifras or P.saludo.Titulo or P.saludo.Saludo, "la franja perdió sus cifras")
  REVISA(Po.ui.guia:IsVisible() and Po.ui.secLugares:IsVisible() and Po.ui.lugares:IsVisible(), "falta la guía o «Llévame a…»")
end)

PASO("marcas casillas y sale tu ruta con Empezar", function()
  local H = AlfaRuta.Hacer
  if not REVISA(type(H) == "table" and H.Opciones, "no hay AlfaRuta.Hacer") then return end
  pensar()
  local por = {}
  for _, c in ipairs(Po.ui.casillas.pool) do if c:IsShown() then por[c.alfaClave] = c end end
  REVISA(por.entregar and por.cerca and por.oro and por.mandados, "faltan casillas")
  -- (1.7.0: de entrada vienen marcadas Entregar lo listo y Misiones cerca; sin ninguna, no hay ruta)
  REVISA(H.Elegida("entregar") and H.Elegida("cerca") and Po.ui.ruta:IsShown(), "de entrada no sale tu ruta")
  FIRE(por.cerca, "OnClick", "LeftButton")
  FIRE(por.entregar, "OnClick", "LeftButton")
  pensar()
  REVISA(not Po.ui.ruta:IsShown(), "sin nada marcado ya hay ruta")
  FIRE(por.entregar, "OnClick", "LeftButton")
  pensar()
  REVISA(H.Elegida("entregar"), "el clic no marcó «Entregar lo listo»")
  local r = H.Resumen()
  REVISA(Po.ui.ruta:IsVisible() and r and r.estado == "lista", "no salió tu ruta (" .. tostring(r and r.estado) .. ")")
  cabe("con una casilla")
  FIRE(por.oro, "OnClick", "LeftButton")
  pensar()
  REVISA(H.Elegida("oro") and H.Elegida("entregar"), "no se pueden marcar dos")
  cabe("con dos casillas")
  FIRE(por.oro, "OnClick", "LeftButton")
  FIRE(por.entregar, "OnClick", "LeftButton")
  pensar()
  REVISA(not H.Elegida("entregar") and not Po.ui.ruta:IsShown(), "otro clic no la quitó")
end)

PASO("sin el motor de rutas, la portada va sin casillas y sin error", function()
  local H = AlfaRuta.Hacer
  AlfaRuta.Hacer = nil
  local antes = #ERRORS
  N.RehacerPagina(Po.view)
  RUN_TIMERS(2)
  REVISA(not Po.ui.casillas:IsShown() and not Po.ui.ruta:IsShown() and Po.ui.guia:IsShown(), "sin AlfaRuta.Hacer quedan casillas vacías")
  REVISA(#ERRORS == antes, "sin AlfaRuta.Hacer hay error")
  AlfaRuta.Hacer = H
  N.RehacerPagina(Po.view)
end)

PASO("lo urgente: nada si todo va bien; hasta dos renglones si no", function()
  local st = Ini.Rec.Estado
  -- (primero sano: el banco arranca con las bolsas llenas)
  local function con(pct, libres)
    Ini.Rec.Estado = function()
      local e = st()
      e.equipo.pct, e.equipo.slot, e.equipo.gastadas = pct, 5, pct < 20 and 3 or 0
      e.bolsas.libres, e.bolsas.total = libres, 40
      return e
    end
    if P.OlvidarAlertas then P.OlvidarAlertas() end
    N.RehacerPagina(Po.view)
    RUN_TIMERS(2)
  end
  N.OlvidarAlEntrar()
  con(100, 30)
  REVISA(#Po.Urgentes() == 0 and not Po.ui.urgentes:IsShown(), "sin nada urgente sale un renglón")
  cabe("sin nada urgente")
  con(8, 0)
  local u = Po.Urgentes()
  REVISA(#u == 2, "con el equipo roto y las bolsas llenas salen " .. #u .. " renglones")
  for _, x in ipairs(u) do REVISA(x.accion and x.accion.alClic, "«" .. tostring(x.titulo) .. "» no lleva a ningún lado") end
  cabe("con lo urgente")
  -- Lo que se guardó al entrar, si queda lugar.
  con(100, 30)
  N.GuardarAlEntrar({ id = "p1", titulo = "Tu sesión anterior", texto = "Subiste un nivel" })
  N.GuardarAlEntrar({ id = "p2", titulo = "Tienes correo", texto = "2 cartas" })
  RUN_TIMERS(3)
  u = Po.Urgentes()
  REVISA(#u == 1 and u[1].titulo == "Mientras entrabas: 2 cosas" and Po.ui.urgentes:IsVisible(), "la portada no dice lo que se guardó al entrar: " .. tostring(u[1] and u[1].titulo))
  con(8, 30)
  REVISA(#Po.Urgentes() == 2, "con el equipo roto ya no dice lo que se guardó al entrar")
  AlfaRuta.Hacer.Elegir("entregar", true)
  pensar()
  N.RehacerPagina(Po.view)
  cabe("con lo urgente, lo de al entrar y tu ruta")
  con(100, 30)
  FIRE(Po.ui.urgentesPool[1].Boton, "OnClick", "LeftButton")
  RUN_TIMERS(3)
  -- (1.7.9, 63: ahí mismo, en un menú, sin mandarte a Cómo voy)
  REVISA(O.Pagina().key == "inicio" and AlfaKitMenu and AlfaKitMenu:IsShown(), "«Ver» no enseña ahí mismo lo que se guardó al entrar")
  if AlfaKitMenu then AlfaKitMenu:Hide() end
  AlfaRuta.Hacer.Elegir("entregar", false)
  N.OlvidarAlEntrar()
  abrir("inicio")
  REVISA(#Po.Urgentes() == 0 and not Po.ui.urgentes:IsShown(), "sin nada guardado sigue el renglón")
  Ini.Rec.Estado = st
end)

PASO("un lugar, a un clic; y los de la fila los eliges tú", function()
  abrir("inicio")
  local fue
  local ir = AlfaCerca.Ir
  AlfaCerca.Ir = function(t) fue = t return true end
  local b = Po.ui.lugares.botones[1]
  FIRE(b, "OnClick", "LeftButton")
  RUN_TIMERS(1)
  AlfaCerca.Ir = ir
  REVISA(fue == b.alfaValorOpcion, "el clic en el lugar no te llevó (" .. tostring(fue) .. ")")
  FIRE(Po.ui.secLugares.Enlace, "OnClick", "LeftButton")
  RUN_TIMERS(1)
  REVISA(AlfaKitMenu and AlfaKitMenu:IsShown(), "no se pueden elegir los lugares de la fila")
  if AlfaKitMenu then AlfaKitMenu:Hide() end
end)

PASO("los números viven en Mi personaje > Cómo voy", function()
  REVISA(O.SectionOf("dia") == "personaje", "«Cómo voy» no está en Mi personaje")
  abrir("dia")
  REVISA(P.numeros and P.numeros:IsVisible() and P.camino and P.camino:IsVisible(), "«Cómo voy» no trae tus números y el camino al 60")
end)

PASO("Mis misiones: lo listo y lo que falta", function()
  abrir("rutas")
  pensar()
  local ui = Ru.PaginaUI
  if not REVISA(ui, "no hay página Mis misiones") then return end
  REVISA(#ui.listas.elementos == 3 and #ui.faltan.elementos == 2, format("dice %d listas y %d por terminar (son 3 y 2)", #ui.listas.elementos, #ui.faltan.elementos))
  REVISA(tostring(Ru.AccionPagina().titulo):find("3 misiones listas", 1, true), "arriba no dice tus 3 listas: " .. tostring(Ru.AccionPagina().titulo))
  local entrego
  local H = AlfaRuta.Hacer
  local antes = H.Entregar
  H.Entregar = function() entrego = true return false end
  Ru.AccionPagina().accion.alClic()
  H.Entregar = antes
  REVISA(entrego, "«Entregar lo listo» no arma la entrega")
  -- Una que se completa con la página abierta pasa a Listas.
  LOG[4][3] = true
  FIRE_EVENT("QUEST_LOG_UPDATE")
  pensar()
  REVISA(#ui.listas.elementos == 4, "una misión que se completa no pasa a «Listas»: " .. #ui.listas.elementos)
  -- Lo demás no se perdió.
  REVISA(not ui.otras:IsShown(), "«Más para tus misiones» sale abierta")
  Ru.VerMas(true)
  RUN_TIMERS(2)
  local t = {}
  for _, x in ipairs(Ru.OpcionesPagina()) do t[x.titulo] = x end
  for _, x in ipairs({ "Terminar mis misiones", "Misiones cerca", "Llévame a…" }) do REVISA(t[x], "«Más para tus misiones» no trae «" .. x .. "»") end
  REVISA(not t["Conseguir un objeto"] and not t["Lo que sigues"], "lo de planes, que ya va en Planes, sigue en Misiones") -- (1.5.9b)
  Ru.VerMas(false)
end)

PASO("Mis oficios: cada oficio con lo que sigue, y tu oro", function()
  abrir("oficios")
  pensar()
  REVISA(O.Pagina().key == "oficios", "no abre Mis oficios")
  local textos = {}
  for _, f in ipairs(ALL_FRAMES()) do
    if f.GetText and f:IsVisible() then textos[#textos + 1] = f:GetText() or "" end
  end
  for _, d in ipairs(ALL_FRAMES()) do
    for _, campo in ipairs({ "Titulo", "Texto", "Etiqueta" }) do
      local fs = rawget(d, campo)
      if type(fs) == "table" and fs.GetText and d:IsVisible() then textos[#textos + 1] = fs:GetText() or "" end
    end
  end
  local todo = table.concat(textos, " | ")
  REVISA(todo:find("Cocina", 1, true), "Mis oficios no trae tu Cocina")
  REVISA(todo:find("oro", 1, true), "Mis oficios no trae dónde hacer oro")
end)

PASO("el ratón sigue siendo del jugador", function() O.Cerrar() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
