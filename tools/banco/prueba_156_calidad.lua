-- Prueba de la 1.5.6 (equipo 8, «calidad»): lo que se nota al entrar y la caja negra.
--
-- Del análisis de la 1.5.6 (docs/notas-1.5.6/analisis-*.md) y lo que vio Toxic:
--   R8  la posición del jugador se pedía 1,5 a 3,4 veces por cuadro, cada vez una tabla nueva:
--       ahora N.MiPosicion() pregunta una vez por cuadro (y UnitPosition afuera de instancias).
--   B5  el ícono de Discord del pie y el enlace de «Acerca de» no hacían nada desde la 1.5.0
--       (SHOW_DISCORD sin oyente): ahora sale el enlace listo para copiar.
--   N9  «Recargar» del pie recargaba sin preguntar, en todas las páginas: ahora pregunta, y en
--       Hoy y las páginas de contenido el pie solo lleva la versión y «Cerrar».
--   C2  /alfa errores no veía los bloqueos (solo vivían en la sesión) ni lo que fallaba dentro
--       de un pcall: N.Intentar anota en silencio y los bloqueos se guardan.
--   R4  el mapa a pie (Senderos, 5 MB) se cargaba encima de la intro del lobo, y la búsqueda
--       del camino no cedía al empezar ni al terminar.
--   R7  la ventana de Alfa se armaba con el primer clic (46 ms): ahora en un rato libre.
--   R10 ningún número del juego real se guardaba: un anillo de medidas por entrada.
--   C5  el banco con un reloj fiel opcional (RELOJ_FIEL: C_Timer.After espera sus segundos).
-- Falla con HEAD (1.5.5): no hay N.MiPosicion, SHOW_DISCORD no abre nada, «Recargar» está en
-- Hoy y no pregunta, no hay N.Intentar ni bloqueos guardados, Senderos carga con la intro a
-- la vista, la ventana no existe hasta el primer clic y no hay N.Medidas.
BANCO_PREARMAR = true -- (R7: la ventana se arma en el rato libre, como en el juego)
PRUEBA_AREA("1.5.6 calidad")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local B = AlfaBase
local Cl = N.Cliente
local T = B.T or function(s) return s end
local format = string.format

---------------------------------------------------------------------------
PASO("R7: la ventana de Alfa ya está armada (oculta) antes del primer clic", function()
  TIEMPO(3)
  local w = rawget(_G, "AlfaOptions")
  REVISA(w ~= nil, "la ventana de Alfa no se armó en el rato libre: el primer clic la arma (46 ms)")
  if not w then return end
  REVISA(not w:IsShown(), "armarla en el rato libre la dejó a la vista")
  local O = NS_OF("Alfa").UI and NS_OF("Alfa").UI.Options
  local pre = O and O.prearmado
  REVISA(type(pre) == "table" and pre.pagina ~= nil, "no se armó la página que abre primero")
  -- El primer clic ya no arma cientos de piezas.
  local antes = #ALL_FRAMES()
  A.Fire("SHOW_OPTIONS")
  RUN_TIMERS(1)
  local nuevas = #ALL_FRAMES() - antes
  print(format("   R7: el primer clic creó %d piezas (pagina armada: %s)", nuevas, tostring(pre and pre.pagina)))
  REVISA(w:IsShown(), "el clic no abrió la ventana")
  REVISA(nuevas < 400, format("el primer clic armó %d piezas: la página no estaba lista", nuevas))
  w:Hide()
end)

---------------------------------------------------------------------------
PASO("R8: tu posición, una pregunta al juego por cuadro y sin tablas nuevas", function()
  REVISA(type(N.MiPosicion) == "function" and type(N.MiPosicionMundo) == "function", "falta N.MiPosicion / N.MiPosicionMundo")
  if type(N.MiPosicion) ~= "function" then return end
  BANCO_POSICION_CUADRO = true
  local pedidas = 0
  local pos0 = C_Map.GetPlayerMapPosition
  C_Map.GetPlayerMapPosition = function(...) pedidas = pedidas + 1 return pos0(...) end
  local m1, x1, y1 = N.MiPosicion()
  REVISA(m1 == 1411 and x1 and math.abs(x1 - 50) < 0.01, "N.MiPosicion no dio tu mapa y tu lugar: " .. tostring(m1) .. " " .. tostring(x1))
  for _ = 1, 30 do N.MiPosicion() Cl.PosicionUnidad("player") Cl.PosicionEnMapa() end
  REVISA(pedidas == 1, format("en un mismo cuadro se le preguntó %d veces al juego (debía ser 1)", pedidas))
  NOW = NOW + 0.016
  N.MiPosicion()
  REVISA(pedidas == 2, "en el cuadro siguiente no se volvió a preguntar (la posición se quedaría vieja)")
  -- Afuera de instancias, la del mundo sale de UnitPosition: sin el mapa ni sus tablas.
  local up0 = rawget(_G, "UnitPosition")
  rawset(_G, "UnitPosition", function(u) if u == "player" then return -618.5, -4251.2, 38.7, 1 end end)
  NOW = NOW + 0.016
  local antes = pedidas
  local c, wx, wy = N.MiPosicionMundo()
  REVISA(c == 1 and wx == -618.5 and wy == -4251.2, "N.MiPosicionMundo no usó UnitPosition: " .. tostring(c) .. " " .. tostring(wx))
  REVISA(pedidas == antes, "la posición del mundo pasó por el mapa teniendo UnitPosition")
  -- Dentro de una instancia, UnitPosition no se usa (el juego la cuida ahí): el mapa, como antes.
  local ii = IsInInstance
  IsInInstance = function() return true, "party" end
  NOW = NOW + 0.016
  N.MiPosicionMundo()
  REVISA(pedidas == antes + 1, "dentro de una instancia no se preguntó al mapa")
  IsInInstance = ii
  rawset(_G, "UnitPosition", up0)
  C_Map.GetPlayerMapPosition = pos0
  BANCO_POSICION_CUADRO = nil
  -- Medido como en el análisis (analisis156_rendimiento_posicion.lua): 20 cuadros caminando.
  local q0 = select(1, N.PreguntasPosicion())
  BANCO_POSICION_CUADRO = true
  for c2 = 1, 40 do
    NOW = NOW + 0.05
    for _, f in ipairs(ALL_FRAMES()) do
      local s, h = rawget(f, "_scripts"), rawget(f, "_hooks")
      if ((s and s.OnUpdate) or (h and h.OnUpdate)) and f:IsVisible() then FIRE(f, "OnUpdate", 0.05) end
    end
  end
  BANCO_POSICION_CUADRO = nil
  local q = select(1, N.PreguntasPosicion()) - q0
  print(format("   R8: %d preguntas al mapa en 40 cuadros (antes: 1,5 a 3,4 por cuadro)", q))
  REVISA(q <= 40, format("%d preguntas en 40 cuadros: más de una por cuadro", q))
end)

---------------------------------------------------------------------------
PASO("B5: el Discord del pie y el de «Acerca de» enseñan el enlace para copiar", function()
  local copiado
  local copiar0 = K.Copiar
  K.Copiar = function(titulo, texto, op) copiado = texto return copiar0(titulo, texto, op) end
  A.Fire("SHOW_OPTIONS", "inicio")
  RUN_TIMERS(1)
  local w = rawget(_G, "AlfaOptions")
  local d = w and rawget(w, "Discord")
  REVISA(d ~= nil, "no hay ícono de Discord en el pie")
  if d then
    FIRE(d, "OnClick", "LeftButton", false)
    RUN_TIMERS(1)
  end
  REVISA(type(copiado) == "string" and copiado:find("discord.gg", 1, true), "el ícono de Discord del pie no hizo nada")
  copiado = nil
  -- El de «Acerca de» avisa lo mismo.
  N.Emitir("SHOW_DISCORD")
  REVISA(type(copiado) == "string" and copiado:find("discord.gg", 1, true), "SHOW_DISCORD (el enlace de «Acerca de») no hizo nada")
  K.Copiar = copiar0
  if K.CerrarDialogo then pcall(K.CerrarDialogo) end
  for _, n in ipairs({ "AlfaCopiar", "AlfaKitCopiar" }) do local f = rawget(_G, n) if f and f.Hide then f:Hide() end end
end)

---------------------------------------------------------------------------
local function botonesPie(lado)
  local w = rawget(_G, "AlfaOptions")
  local out = {}
  for _, b in ipairs(w and w.footerButtons and w.footerButtons[lado] or {}) do
    if b:IsShown() then out[#out + 1] = b end
  end
  return out
end
local function conEtiqueta(lista, texto)
  for _, b in ipairs(lista) do if rawget(b, "alfaEtiqueta") == texto then return b end end
  return nil
end

PASO("N9: «Recargar» no sale en Hoy ni en las páginas de contenido, y en Ajustes pregunta antes", function()
  local recargas = 0
  local rl0 = rawget(_G, "ReloadUI")
  rawset(_G, "ReloadUI", function() recargas = recargas + 1 end)
  for _, pagina in ipairs({ "inicio", "rutas", "mundo", "manada" }) do
    A.Fire("SHOW_OPTIONS", pagina)
    RUN_TIMERS(1)
    local izq = botonesPie("left")
    REVISA(not conEtiqueta(izq, T("Recargar")), "«Recargar» sigue en el pie de " .. pagina)
    REVISA(not conEtiqueta(izq, T("Restablecer página")), "«Restablecer página» sigue en el pie de " .. pagina)
    REVISA(conEtiqueta(botonesPie("right"), T("Cerrar")), "falta «Cerrar» en el pie de " .. pagina)
  end
  A.Fire("SHOW_OPTIONS", "comodidades")
  RUN_TIMERS(1)
  local rec = conEtiqueta(botonesPie("left"), T("Recargar"))
  REVISA(rec ~= nil, "en Ajustes (Comodidades) ya no está «Recargar»")
  if rec then
    FIRE(rec, "OnClick", "LeftButton", false)
    RUN_TIMERS(1)
    REVISA(recargas == 0, "«Recargar» recargó sin preguntar")
    local modal = rawget(_G, "AlfaModal")
    REVISA(modal and modal:IsShown(), "«Recargar» no preguntó antes")
    if modal and modal:IsShown() and modal.Box then
      -- (Aceptar: el botón con la acción, «Recargar»)
      local aceptar
      local function buscar(f, d)
        if d > 6 or aceptar then return end
        for _, h in ipairs(rawget(f, "_children") or {}) do
          if rawget(h, "_kind") == "Button" and h:IsShown() then
            local function texto(x, dd)
              if dd > 3 then return nil end
              for _, t in ipairs(rawget(x, "_children") or {}) do
                if rawget(t, "_kind") == "FontString" and t._text == T("Recargar") then return true end
                if texto(t, dd + 1) then return true end
              end
            end
            if texto(h, 0) then aceptar = h end
          end
          buscar(h, d + 1)
        end
      end
      buscar(modal.Box, 0)
      REVISA(aceptar ~= nil, "la pregunta no tiene el botón «Recargar»")
      if aceptar then FIRE(aceptar, "OnClick", "LeftButton", false) end
      REVISA(recargas == 1, "aceptar la pregunta no recargó")
    end
  end
  rawset(_G, "ReloadUI", rl0)
  local w = rawget(_G, "AlfaOptions")
  if w then w:Hide() end
end)

---------------------------------------------------------------------------
PASO("C2: la caja negra: fallas en silencio y bloqueos guardados, en /alfa errores", function()
  REVISA(type(N.Intentar) == "function", "falta N.Intentar (un pcall que anota su falla)")
  REVISA(type(N.FallasEnSilencio) == "function", "falta N.FallasEnSilencio")
  if not (N.Intentar and N.FallasEnSilencio) then return end
  N.BorrarErrores()
  local manejados = 0
  local h0 = geterrorhandler()
  seterrorhandler(function(e, ...) manejados = manejados + 1 return h0(e, ...) end)
  local e0 = #ERRORS
  local ok, v = N.Intentar("prueba.calidad", function(x) return x * 2 end, 21)
  REVISA(ok == true and v == 42, "N.Intentar no devolvió lo de la función: " .. tostring(ok) .. " " .. tostring(v))
  for _ = 1, 3 do
    ok = N.Intentar("prueba.calidad", function() error("Interface/AddOns/Alfa_Nucleo/Prueba.lua:7: falla de prueba en silencio") end)
  end
  REVISA(ok == false, "N.Intentar no dijo que falló")
  local s = N.FallasEnSilencio()
  local u = s[#s]
  REVISA(u and u.clave == "prueba.calidad" and u.n == 3, "la falla no se anotó una vez con sus 3 veces: " .. tostring(u and u.n))
  REVISA(u and u.v == tostring(N.version), "la falla no lleva la versión")
  REVISA(manejados == 0 and #ERRORS == e0, "una falla en silencio avisó (no debe interrumpir, puede ser en pelea)")
  seterrorhandler(h0)
  -- Los bloqueos se guardan en la cuenta (antes, 5 en la memoria de la sesión).
  FIRE_EVENT("ADDON_ACTION_BLOCKED", "Alfa_Bolsas", "PickupContainerItem()")
  FIRE_EVENT("ADDON_ACTION_BLOCKED", "Alfa_Bolsas", "PickupContainerItem()")
  local guardados = AlfaNucleoDB and AlfaNucleoDB.errores and AlfaNucleoDB.errores.bloqueos
  REVISA(type(guardados) == "table" and #guardados >= 1, "el bloqueo no se guardó en la cuenta: al salir del juego se pierde")
  local b = guardados and guardados[#guardados]
  REVISA(b and b.addon == "Alfa_Bolsas" and b.count == 2 and b.v == tostring(N.version), "el bloqueo guardado no trae addon, veces o versión")
  -- /alfa errores enseña las tres cosas.
  local texto = N.CajaNegraTexto and N.CajaNegraTexto() or ""
  REVISA(texto:find("Fallas en silencio", 1, true) and texto:find("Bloqueos del juego", 1, true) and texto:find("prueba.calidad", 1, true),
    "el texto de /alfa errores no lleva las fallas en silencio y los bloqueos")
  N.CorrerComando("errores")
  local ventana = N.VentanaErrores and N.VentanaErrores()
  REVISA(ventana and ventana:IsShown(), "/alfa errores no abrió su ventana con solo fallas y bloqueos")
  if ventana then ventana:Cerrar() end
  N.CorrerComando("errores borrar")
  REVISA(#N.FallasEnSilencio() == 0 and #N.Bloqueos() == 0, "/alfa errores borrar no borró las fallas y los bloqueos")
  for i = #ERRORS, e0 + 1, -1 do if tostring(ERRORS[i]):find("falla de prueba", 1, true) then table.remove(ERRORS, i) end end
end)

---------------------------------------------------------------------------
PASO("R4: el mapa a pie (Senderos) no se carga encima de la intro, las notas o un anuncio", function()
  local V = N.Viaje
  local VP = V and V._p
  REVISA(VP and VP.Senderos, "falta Senderos")
  if not (VP and VP.Senderos) then return end
  REVISA(type(B.HayAnimacion) == "function", "falta AlfaBase.HayAnimacion")
  -- En los Reinos del Este (cuyo paquete no se ha cargado), como tras una pantalla de carga.
  local pj0 = rawget(Cl, "PosicionJugador")
  rawset(Cl, "PosicionJugador", function() return 0, -8913, 554 end)
  -- La intro del lobo a la vista mientras se entra.
  local intro = rawget(_G, "AlfaIntro") or CreateFrame("Frame", "AlfaIntro", UIParent)
  local cargas, conAnimacion = 0, 0
  local la0 = C_AddOns.LoadAddOn
  C_AddOns.LoadAddOn = function(n, ...)
    if type(n) == "string" and n:find("^Alfa_Senderos") then
      cargas = cargas + 1
      if intro:IsVisible() then conAnimacion = conAnimacion + 1 end
    end
    return la0(n, ...)
  end
  intro:Show()
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  RUN_TIMERS(12)
  REVISA(conAnimacion == 0, format("el mapa a pie se cargó %d veces con la intro a la vista", conAnimacion))
  intro:Hide()
  RUN_TIMERS(5)
  REVISA(V.SenderosListos and V.SenderosListos(0), "sin la intro, el mapa a pie de los Reinos del Este no se cargó")
  C_AddOns.LoadAddOn = la0
  rawset(Cl, "PosicionJugador", pj0)
end)

PASO("R4: la búsqueda del camino cede también al empezar y al terminar (3 ms por cuadro)", function()
  local V = N.Viaje
  local Se = V and V._p and V._p.Senderos
  if not (Se and V.Sendero) then return end
  -- (el reloj fino del juego, de verdad: en el banco debugprofilestop da 0)
  local dps0 = debugprofilestop
  debugprofilestop = function() return os.clock() * 1000 end
  local c0 = Se.medidas.cedidas or 0
  local pts, info
  for _ = 1, 4000 do
    pts, info = V.Sendero(1, -2340, -380, -1280, 120)
    if pts or info ~= "buscando" then break end
    RUN_TIMERS(1)
  end
  debugprofilestop = dps0
  REVISA(pts, "sin camino de Pezuña de Sangre a Cima del Trueno: " .. tostring(info))
  local peor = Se.medidas.peorPedazo
  print(format("   R4: el pedazo más largo de la búsqueda, %.1f ms (cedió %d veces fuera del bucle)", peor or -1,
    (Se.medidas.cedidas or 0) - c0))
  REVISA(peor ~= nil, "la búsqueda no mide su pedazo más largo")
  -- (el número depende de la máquina y de cuántas escenas corren a la vez: aquí solo se
  -- atrapa lo grueso; el antes era 10-12 ms con el juego fiel, y el pedazo de empezar no cedía)
  REVISA(peor == nil or peor <= 25, format("un pedazo de la búsqueda duró %.1f ms (el presupuesto es 3)", peor or -1))
end)

---------------------------------------------------------------------------
PASO("R10: las medidas de cada entrada se guardan y /alfa rendimiento las dice", function()
  REVISA(type(N.Medidas) == "table" and N.Medidas.Entradas, "falta N.Medidas")
  if not (N.Medidas and N.Medidas.Entradas) then return end
  local l = N.Medidas.Entradas()
  local e = l[#l]
  REVISA(e and e.v == tostring(N.version) and e.f, "la entrada de hoy no se anotó")
  REVISA(type(AlfaNucleoDB.medidas) == "table" and AlfaNucleoDB.medidas.entradas == l, "las medidas no van en lo guardado")
  RUN_TIMERS(35)
  REVISA(e and e.arranque ~= nil, "a los 30 s no se anotó lo que tardó en arrancar")
  FIRE_EVENT("PLAYER_LOGOUT")
  REVISA(e and e.sesion ~= nil, "al salir no se anotó cuánto duró la sesión")
  -- El anillo no crece sin fin.
  for _ = 1, 15 do N.Medidas.Entrar() end
  REVISA(#N.Medidas.Entradas() <= 10, "el anillo de medidas creció a " .. #N.Medidas.Entradas())
  local lineas = {}
  local add0 = DEFAULT_CHAT_FRAME.AddMessage
  DEFAULT_CHAT_FRAME.AddMessage = function(self, t, ...) lineas[#lineas + 1] = tostring(t) return add0(self, t, ...) end
  N.CorrerComando("rendimiento")
  DEFAULT_CHAT_FRAME.AddMessage = add0
  local hay = false
  for _, t in ipairs(lineas) do if t:find(T("Tus últimas entradas, medidas por el juego:"), 1, true) then hay = true end end
  REVISA(hay, "/alfa rendimiento no dice las últimas entradas")
  local w = rawget(_G, "AlfaRendimiento")
  if w and w.Hide then w:Hide() end
end)

---------------------------------------------------------------------------
PASO("C5: el reloj fiel del banco espera sus segundos (opcional)", function()
  REVISA(type(RELOJ_FIEL) == "function", "falta RELOJ_FIEL en el banco (tools/banco/api.lua)")
  if type(RELOJ_FIEL) ~= "function" then return end
  RELOJ_FIEL()
  local corrio, veces = false, 0
  C_Timer.After(5, function() corrio = true end)
  local t = C_Timer.NewTicker(2, function() veces = veces + 1 end, 3)
  TIEMPO_CORTO(3)
  REVISA(not corrio, "con el reloj fiel, un C_Timer.After(5) corrió a los 3 s")
  TIEMPO_CORTO(3)
  REVISA(corrio, "con el reloj fiel, un C_Timer.After(5) no corrió a los 6 s")
  RUN_TIMERS(5)
  REVISA(veces == 3, "un NewTicker(2, fn, 3) corrió " .. veces .. " veces (debían ser 3)")
  if t and t.Cancel then t:Cancel() end
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO_CORTO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
