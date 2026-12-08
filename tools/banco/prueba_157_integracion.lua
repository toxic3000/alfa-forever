-- Prueba de la 1.5.7 (integración): tirones al hacer clic. Toxic no quiere tirones: lo que tarda se
-- reparte en tareas (unos ms por cuadro) o se arma cuando de verdad se usa.
-- banco: BANCO_FIEL=1
--
-- Medido con el árbol de los 9 equipos juntos, antes de la integración (mismo banco fiel):
--   1. «Armar un plan» de tu reputación (Hoy) leía TODAS las misiones en el clic: 115 ms la primera vez
--      (Rutas/Planes.lua, Pl.PasosRep). Ahora el índice de lo que da cada misión se arma una vez en una
--      tarea de Rutas (Pl.ConIndiceRep) y el plan sale al terminar; ningún cuadro pasa de 16 ms.
--   2. «¿Qué oficio elijo?» contaba las piezas de 5 oficios en el clic: 86-108 ms (cargar los objetos
--      de Alfa y leer cientos de recetas). Ahora la ventana abre ya con «Contando…» y cuenta en una
--      tarea de Comercio (los objetos se cargan en su propio cuadro).
--   3. La bienvenida de una cuenta nueva: al terminar la intro, el asistente armaba también la
--      portada con las notas de todas las versiones (31 ms y 7,7 MB en un cuadro). Ahora la portada
--      se arma la primera vez que se abre.
--   4. Abrir Rutas: al terminar la revisión de «Cerrar mis misiones» la página se rehacía dos veces
--      (una encima del último pedazo de la tarea, ~11 ms); ahora una, en su propio cuadro.
-- Falla con la 1.5.6 (no existían el plan de reputación ni «¿Qué oficio elijo?») y con el árbol de los
-- equipos antes de la integración (pasos 1-4).
PRUEBA_AREA("1.5.7 integración")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local reloj = os.clock
local format, max = string.format, math.max
local TOPE_CUADRO = 16 -- ms: un cuadro a 60 fps (el presupuesto de las tareas es 5 ms de Rutas y 3 de Comercio)

-- El marco que mueve las tareas de Rutas (Tareas.lua) y el de Comercio (Precios.lua, M.motorTareas).
local function marcoDe(patron)
  for _, f in ipairs(ALL_FRAMES()) do
    local fn = rawget(f, "_scripts") and f._scripts.OnUpdate
    if fn and (debug.getinfo(fn, "S").source or ""):find(patron) then return f end
  end
  return nil
end
-- Corre cuadros de un marco de tareas (con el reloj del juego avanzando) mientras `sigue()`: -> peor ms, cuadros
local function cuadros(marco, sigue, tope)
  local peor, n, lista = 0, 0, {}
  for _ = 1, tope or 400 do
    if not sigue() then break end
    NOW = NOW + 0.016
    local t0 = reloj()
    FIRE(marco, "OnUpdate", 0.016)
    local ms = (reloj() - t0) * 1000
    peor = max(peor, ms)
    n = n + 1
    lista[n] = ms
  end
  return peor, n, lista
end
local function textoVisible(trozo)
  for _, f in ipairs(ALL_FRAMES()) do
    if rawget(f, "_kind") == "FontString" and type(rawget(f, "_text")) == "string" and f._text:find(trozo, 1, true) and f:IsVisible() then return true end
  end
  return false
end

---------------------------------------------------------------------------
PASO("1. «Armar un plan» de tu reputación no lee todas las misiones en el clic", function()
  local Ru = NS_OF("Alfa_Rutas")
  local Pl = Ru and Ru.Planes
  local Rep = NS_OF("Alfa_Inicio").Reputacion
  if not REVISA(Pl and Rep and Rep.ArmarPlan, "faltan Mis planes o la reputación de Hoy") then return end
  if not REVISA(type(Pl.ConIndiceRep) == "function", "el plan de reputación se arma de una vez en el clic (sin tarea)") then return end
  local AD = AlfaDatos
  AD.Cargar()
  if Pl.OlvidarIndiceRep then Pl.OlvidarIndiceRep() end
  local rep = { reaction = 4, currentStanding = 1000 }
  local CR = { GetFactionDataByID = function(id)
    if id ~= 576 then return nil end
    return { name = "Bastión Fauces de Madera", reaction = rep.reaction, currentStanding = rep.currentStanding, factionID = 576 }
  end, GetWatchedFactionData = function()
    return { name = "Bastión Fauces de Madera", reaction = rep.reaction, currentReactionThreshold = 0, nextReactionThreshold = 3000,
      currentStanding = rep.currentStanding, factionID = 576 }
  end }
  CON(_G, { C_Reputation = CR }, function()
    local leidas = 0
    CON(AD, { Mision = (function(f) return function(q) leidas = leidas + 1 return f(q) end end)(AD.Mision) }, function()
      local r = Rep.Actual()
      local antes = #Pl.Lista()
      local t0 = reloj()
      local pl = Rep.ArmarPlan(r)
      local clic = (reloj() - t0) * 1000
      print(format("   CLIC armar el plan: %.1f ms, %d misiones leídas en el clic", clic, leidas))
      REVISA(leidas < 50, format("el clic leyó %d misiones (antes: todas, 115 ms)", leidas))
      REVISA(pl == nil and Pl.IndiceRepListo and not Pl.IndiceRepListo(), "el plan salió en el mismo clic: no se repartió")
      local marco = marcoDe("Alfa_Rutas[/\\]Tareas%.lua")
      if not REVISA(marco, "no encontré el marco de las tareas de Rutas") then return end
      local peor, n = cuadros(marco, function() return not Pl.IndiceRepListo() end)
      print(format("   TAREA índice de reputación: %d cuadros, el peor %.1f ms", n, peor))
      REVISA(Pl.IndiceRepListo(), "la tarea del índice de reputación no terminó")
      REVISA(n > 1, "el índice se armó en un solo cuadro")
      REVISA(peor <= TOPE_CUADRO, format("un cuadro de la tarea tardó %.1f ms (tope %d)", peor, TOPE_CUADRO))
      RUN_TIMERS(1) -- (lo que esperaba sale en el cuadro que sigue: N.Despues(0))
      TIEMPO_CORTO(0.1)
      local ahora = Pl.Lista()
      REVISA(#ahora == antes + 1, "al terminar la tarea no salió el plan de la reputación")
      local nuevo = ahora[#ahora]
      for _, x in ipairs(ahora) do if x.nombre and x.nombre:find("Bastión", 1, true) then nuevo = x end end
      REVISA(nuevo and nuevo.nombre and nuevo.nombre:find("Bastión", 1, true), "el plan no es el de la reputación")
      -- Ya con el índice, el siguiente plan sale en el clic y sin leer misiones de nuevo.
      leidas = 0
      local pl2 = Rep.ArmarPlan(r)
      REVISA(pl2 ~= nil and leidas == 0, format("con el índice listo el plan no salió al momento (leyó %d misiones)", leidas))
      local v = rawget(_G, "AlfaPlanEditor")
      if v and v.Cerrar then v:Cerrar() end
      if nuevo then Pl.Borrar(nuevo.id) end
      if pl2 then Pl.Borrar(pl2.id) end
    end)
  end)
end)

---------------------------------------------------------------------------
PASO("2. «¿Qué oficio elijo?» abre sin contar las piezas en el clic", function()
  local Co = NS_OF("Alfa_Comercio")
  local El = Co and Co.Elegir
  if not REVISA(El and Co.motorTareas, "faltan «¿Qué oficio elijo?» o las tareas de Comercio") then return end
  local AD = AlfaDatos
  REVISA(not (AD.ObjetosListos and AD.ObjetosListos()), "(el banco ya traía los objetos cargados: la prueba no mide lo de una cuenta recién entrada)")
  CON(_G, { UnitLevel = function() return 12 end }, function()
    El.Olvidar()
    collectgarbage("collect")
    local m0, t0 = collectgarbage("count"), reloj()
    El.Abrir()
    local clic, kb = (reloj() - t0) * 1000, collectgarbage("count") - m0
    print(format("   CLIC abrir la ventana: %.1f ms, %.0f KB", clic, kb))
    REVISA(El.Visible(), "«Ver las opciones» no abrió la ventana")
    REVISA(not (AD.ObjetosListos and AD.ObjetosListos()), "abrir la ventana cargó los objetos de Alfa en el mismo clic")
    REVISA(textoVisible("Contando las piezas"), "mientras cuenta, la ventana no lo dice")
    local peor, n, lista = cuadros(Co.motorTareas, function() return Co.motorTareas:IsShown() end)
    local partes = {}
    for i, ms in ipairs(lista) do partes[i] = format("%.0f", ms) end
    print(format("   TAREA contar las piezas: %d cuadros, el peor %.1f ms (con la carga de los objetos): %s", n, peor, table.concat(partes, " ")))
    REVISA(n > 1, "las piezas se contaron en un solo cuadro")
    -- (el primer cuadro es la carga de los objetos de Alfa, que no se parte: 10-17 ms sola, una vez por
    -- sesión; los demás, recetas de a poco con los 3 ms de Comercio)
    local peorResto = 0
    for i = 2, #lista do peorResto = max(peorResto, lista[i]) end
    REVISA(peorResto <= TOPE_CUADRO, format("un cuadro de contar recetas tardó %.1f ms (tope %d)", peorResto, TOPE_CUADRO))
    TIEMPO_CORTO(0.2)
    RUN_TIMERS(1)
    TIEMPO_CORTO(0.2)
    REVISA(not textoVisible("Contando las piezas"), "al terminar de contar la ventana sigue diciendo «Contando…»")
    REVISA(textoVisible("piezas que tú puedes usar") or textoVisible("pieza que tú puedes usar"), "al terminar, la ventana no dice cuántas piezas puedes usar")
    local metal
    for _, x in ipairs(El.Parejas("guardadas")) do if x.clave == "metal" then metal = x end end
    REVISA(metal and not metal.contando and (metal.piezas or 0) > 0, "Herrería no quedó contada: " .. tostring(metal and metal.piezas))
    -- Abrirla otra vez ya no cuenta nada.
    El.Ventana():Cerrar()
    El.Abrir()
    REVISA(not Co.motorTareas:IsShown() and not textoVisible("Contando las piezas"), "la segunda vez volvió a contar las piezas")
    El.Ventana():Cerrar()
    El.Olvidar()
  end)
end)

---------------------------------------------------------------------------
PASO("3. Al terminar la intro de una cuenta nueva, el asistente no arma las notas de todas las versiones", function()
  local B = NS_OF("Alfa_Bienvenida")
  if not REVISA(B and B.AbrirVentana, "falta la bienvenida") then return end
  local bv = rawget(_G, "AlfaBienvenidaVentana")
  REVISA(bv == nil, "(la ventana de la bienvenida ya estaba armada: la prueba no mide la primera vez)")
  collectgarbage("collect")
  collectgarbage("stop")
  local m0, t0 = collectgarbage("count"), reloj()
  B.AbrirVentana("asistente")
  local ms, kb = (reloj() - t0) * 1000, collectgarbage("count") - m0
  collectgarbage("restart")
  print(format("   ABRIR el asistente la primera vez: %.1f ms, %.0f KB (antes: 31 ms y 7 745 KB)", ms, kb))
  bv = rawget(_G, "AlfaBienvenidaVentana")
  REVISA(bv and bv:IsShown(), "el asistente no se abrió")
  REVISA(bv and bv.alfaPortada == nil, "el asistente armó también la portada (las notas de todas las versiones)")
  REVISA(kb < 4500, format("abrir el asistente asignó %.0f KB de una vez (tope 4 500; antes 7 745 con la portada)", kb))
  -- La portada se arma cuando se pide, con sus notas.
  B.AbrirVentana("portada")
  TIEMPO_CORTO(0.2)
  REVISA(bv.alfaPortada ~= nil and bv.alfaPortada:IsShown(), "la portada no se armó al pedirla")
  REVISA(textoVisible("Versiones anteriores"), "la portada no enseña las versiones anteriores")
  bv:Hide()
end)

---------------------------------------------------------------------------
-- (1.5.9: Mis misiones mira tu registro con «¿Qué quieres hacer?» (Hacer.lua), ya no con «Cerrar mis misiones»)
PASO("4. Abrir Mis misiones rehace la página una sola vez al terminar de mirarlas", function()
  local Ru = NS_OF("Alfa_Rutas")
  local Cr = Ru and Ru.Cerrar
  if not REVISA(Cr and Cr.Revisar, "falta «Cerrar mis misiones»") then return end
  local veces, enRevision = 0, false
  -- (la revisión de antes ya no vale: el registro cambió; así Rutas la pide al abrirse)
  local o0 = A.UI and A.UI.Options and A.UI.Options.frame
  if o0 and o0.Hide then o0:Hide() end
  FIRE_EVENT("QUEST_REMOVED", 99999)
  RUN_TIMERS(2)
  NOW = NOW + 200 -- (lo que se miró antes ya no vale: 90 s)
  CON(N, { RehacerPagina = (function(f) return function(...) if enRevision then veces = veces + 1 end return f(...) end end)(N.RehacerPagina) }, function()
    enRevision = true
    A.Fire("SHOW_OPTIONS", "rutas")
    REVISA(Ru.Tareas.Corriendo("hacer:mirar"), "abrir Mis misiones no miró tu registro")
    local marco = marcoDe("Alfa_Rutas[/\\]Tareas%.lua")
    if marco then cuadros(marco, function() return Ru.Tareas.Corriendo("hacer:mirar") end) end
    for _ = 1, 10 do TIEMPO_CORTO(0.1) RUN_TIMERS(1) end
    enRevision = false
  end)
  print(format("   RUTAS: la página se rehízo %d vez/veces al terminar la revisión (antes 2)", veces))
  REVISA(not Ru.Tareas.Corriendo("hacer:mirar"), "la mirada a tus misiones no terminó")
  REVISA(veces == 1, format("al terminar la revisión la página se rehízo %d veces (debe ser una)", veces))
  local o = A.UI and A.UI.Options and A.UI.Options.frame
  if o and o.Hide then o:Hide() end
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
