-- banco: BANCO_FIEL=1
-- Prueba de la 1.5.9 (equipo hacer): «Entregar lo listo» sin sus cuatro trabas.
--
-- Lo que vio Toxic (05/12/2026): tocó «Solo las listas» y la ruta salió con cinco misiones que no
-- estaban listas, porque las había metido a mano días antes. Y además: con una sola lista Alfa decía
-- que hacían falta dos; una de Forever que el juego sí marca en el mapa se quedaba fuera; y mientras
-- seguías «Cerrar mis misiones» el rastreador ya no ofrecía entregar.
-- El registro es el de esa tarde (números de misión y si estaban listas).
PRUEBA_AREA("1.5.9 entregar lo listo")
JUGADOR_TOXIC()
local LOG, ORDEN = {}, {}
local LISTAS = { [187] = true, [6612] = true, [79363] = true }
for _, q in ipairs({ 187, 6612, 79363, 1199, 1275, 303, 204, 88756, 98283 }) do ORDEN[#ORDEN + 1] = q LOG[q] = LISTAS[q] or false end
local QL = C_QuestLog
local MARCAS = {} -- [mapa] = { { questID, x, y } }: lo que el juego pinta en sus mapas
local function objs(q) local l = LOG[q] return { { text = "Algo: " .. (l and "5/5" or "1/5"), type = "monster", finished = l, numFulfilled = l and 5 or 1, numRequired = 5 } } end
QL.IsOnQuest = function(q) return LOG[q] ~= nil end
QL.ReadyForTurnIn = function(q) return LOG[q] == true end
QL.IsComplete = function(q) return LOG[q] == true end
QL.IsFailed = function() return false end
QL.GetQuestObjectives = function(q) return LOG[q] ~= nil and objs(q) or {} end
QL.GetNumQuestLogEntries = function() return #ORDEN, #ORDEN end
QL.GetLogIndexForQuestID = function(q) for i, x in ipairs(ORDEN) do if x == q and LOG[q] ~= nil then return i end end return nil end
QL.IsQuestFlaggedCompleted = function() return false end
QL.GetTitleForQuestID = function(q) return LOG[q] ~= nil and ("Misión " .. q) or nil end
QL.GetQuestDifficultyLevel = function() return 35 end
QL.GetInfo = function(i) local q = ORDEN[i] return q and LOG[q] ~= nil and { questID = q, title = "Misión " .. q, isHeader = false, isHidden = false, level = 35 } or nil end
QL.GetQuestsOnMap = function(m) return MARCAS[m] end
QL.GetNextWaypoint = nil
PRUEBA_ENTRAR()
local N = AlfaNucleo
if N.Entrando then N.Entrando = function() return false end end
FIEL_POSICION_MAPA(1437, 0.10, 0.58) -- Menethil
FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
FIRE_EVENT("QUEST_LOG_UPDATE")
RUN_TIMERS(3)
AlfaDatos.Cargar()

local Ru = NS_OF("Alfa_Rutas")
local Cr, Ct, Vt = Ru.Cerrar, Ru.CerrarTodo, Ru.Vuelta
local marco
local function correr(hasta)
  local quieto = 0
  for _ = 1, 4000 do
    RUN_TIMERS(1)
    if hasta and hasta() then break end
    if Ru.Tareas.Alguna() then quieto = 0 else quieto = quieto + 1 end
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
local function pon(listas)
  for q in pairs(LOG) do LOG[q] = listas[q] or false end
  FIRE_EVENT("QUEST_LOG_UPDATE")
  RUN_TIMERS(3)
  if Ru.Ligero.OlvidarJuego then Ru.Ligero.OlvidarJuego() end
end
-- Las misiones de la guía que sigues, en orden, y si alguna parada no es entregar.
local function deLaGuia()
  local g = Ru.Guia.Actual()
  local ids, otras = {}, 0
  for _, p in ipairs(g and g.pasos or {}) do
    for _, o in ipairs(p.objetivos or {}) do
      if o.mision then ids[#ids + 1] = o.mision end
      if o.tipo ~= "entregar" then otras = otras + 1 end
    end
  end
  table.sort(ids)
  return table.concat(ids, ","), otras, g
end
local function empezar()
  Vt.Empezar()
  correr()
end

PASO("el caso del 05/12: cinco metidas de antes y «solo las listas»", function()
  local p = Ru.Personaje()
  p.incluir = { [1199] = true, [1275] = true, [303] = true, [88756] = true, [98283] = true }
  p.marcas = {}
  Ct.Abrir({ origen = "pagina", filtro = "listas" })
  correr(function() return Ct.Estado().fase ~= "preparando" end)
  local meten = {}
  for _, it in ipairs(Cr.Lista() or {}) do
    if Cr.Entra(it) and not it.listo then meten[#meten + 1] = it.id end
  end
  REVISA(#meten == 0, "con «solo las listas» entraron misiones sin terminar: " .. table.concat(meten, ","))
  -- Pero la que metes tú con esa pantalla abierta, sí.
  if Ct.Meter then
    Ct.Meter(1199)
    correr()
    local dentro = false
    for _, it in ipairs(Cr.Lista() or {}) do if it.id == 1199 and Cr.Entra(it) then dentro = true end end
    REVISA(dentro, "la que metiste tú no entró")
  end
  if Ct.Ventana() then Ct.Ventana():Hide() end
end)

PASO("«Entregar lo listo»: las que están listas y ninguna más", function()
  pon({ [187] = true, [6612] = true })
  empezar()
  local ids, otras = deLaGuia()
  REVISA(ids == "187,6612", "la ruta de entregar trae: " .. (ids ~= "" and ids or "nada"))
  REVISA(otras == 0, "la ruta de entregar trae " .. otras .. " cosas que no son entregar")
  if AlfaRuta.Hacer then
    local t = N.Viaje.DestinoActual()
    REVISA(t and t.map, "la flecha no va a ninguna parte")
  end
  Vt.Cancelar(true)
  RUN_TIMERS(3)
end)

PASO("la que nadie sabe dónde se entrega: lo dice una vez y lleva a las demás", function()
  pon({ [187] = true, [79363] = true })
  local K, dichos = N.Kit, {}
  local av = K.Aviso
  K.Aviso = function(o, ...) dichos[#dichos + 1] = tostring(o.texto) return av(o, ...) end
  empezar()
  K.Aviso = av
  REVISA(deLaGuia() == "187", "no armó la ruta con la que sí se sabe: " .. deLaGuia())
  REVISA(table.concat(dichos, "|"):find("Misión 79363", 1, true), "no dijo cuál quedó fuera")
  Vt.Cancelar(true)
  RUN_TIMERS(3)
end)

PASO("una sola lista basta", function()
  pon({ [187] = true })
  empezar()
  REVISA(deLaGuia() == "187", "con una sola lista no armó la ruta")
  Vt.Cancelar(true)
  RUN_TIMERS(3)
end)

PASO("una de Forever sin ficha, que el juego marca en otra zona", function()
  pon({ [187] = true, [79363] = true })
  MARCAS[1433] = { { questID = 79363, x = 0.29, y = 0.45 } } -- Montañas Crestagrana
  empezar()
  local ids, _, g = deLaGuia()
  REVISA(ids == "187,79363", "la de Forever se quedó fuera: " .. (ids ~= "" and ids or "nada"))
  local lugar
  for _, p in ipairs(g and g.pasos or {}) do
    for _, o in ipairs(p.objetivos) do if o.mision == 79363 then lugar = o end end
  end
  REVISA(lugar and lugar.mapa == 1433 and math.abs(lugar.x - 29) < 0.1 and math.abs(lugar.y - 45) < 0.1,
    "la de Forever no va a donde la marca el juego: " .. tostring(lugar and lugar.mapa))
  Vt.Cancelar(true)
  MARCAS = {}
  RUN_TIMERS(3)
end)

PASO("una en zona peligrosa: lo dice antes, y «Buscar otra» arma la ruta sin ella", function()
  if not REVISA(AlfaRuta.Hacer and AlfaRuta.Riesgo, "no existe AlfaRuta.Hacer o AlfaRuta.Riesgo") then return end
  pon({ [187] = true, [6612] = true }) -- la 6612 se entrega en Tanaris (nivel 42)
  Ru.Personaje().riesgo = nil
  local K, aviso = N.Kit, nil
  local av = K.Aviso
  K.Aviso = function(o, ...) if o.id == "rutas.peligro" then aviso = o return {} end return av(o, ...) end
  empezar()
  local b = aviso and aviso.acciones[1]
  REVISA(aviso and aviso.texto:find("35", 1, true), "no avisó de la zona peligrosa")
  if b then b.alClic() end
  correr()
  K.Aviso = av
  REVISA(deLaGuia() == "187", "«Buscar otra» no dejó fuera la peligrosa: " .. deLaGuia())
  Vt.Cancelar(true)
  RUN_TIMERS(3)
end)

PASO("siguiendo «Cerrar mis misiones» también se ofrece", function()
  pon({ [187] = true, [6612] = true })
  Cr.Ahora("todas")
  correr()
  local g = Ru.Guia.Actual()
  REVISA(g and tostring(g.id):find("mis%-rutas/liberar"), "no se abrió Cerrar mis misiones: " .. tostring(g and g.id))
  local d = Vt.Aviso()
  REVISA(d and d.uno, "el rastreador no ofrece entregar mientras sigues Cerrar mis misiones")
end)

PASO("la página Misiones: el botón arma la ruta", function()
  local H = AlfaRuta.Hacer
  if not REVISA(H, "no existe AlfaRuta.Hacer") then return end
  local n = H.Listas()
  correr()
  local n2, zonas, minutos = H.Listas()
  REVISA(n == 2 and n2 == 2, "dice " .. tostring(n2) .. " listas, y son 2")
  REVISA(zonas >= 1 and minutos and minutos >= 1, "no dice en cuántas zonas ni cuánto toma: " .. tostring(zonas) .. ", " .. tostring(minutos))
  local ms = H.Misiones()
  REVISA(#ms.listas == 2 and #ms.faltan == 7, ("la página Misiones: %d listas y %d por terminar"):format(#ms.listas, #ms.faltan))
  REVISA(ms.listas[1].texto:find("Se entrega en", 1, true), "no dice dónde se entrega: " .. tostring(ms.listas[1].texto))
  REVISA(H.Entregar() == true, "Entregar no arrancó")
  correr()
  REVISA(deLaGuia() == "187,6612", "Entregar armó otra cosa")
  pon({})
  local ok, por = H.Entregar()
  REVISA(ok == false and type(por) == "string", "sin ninguna lista no dice por qué no puede")
end)
PRUEBA_FIN()
