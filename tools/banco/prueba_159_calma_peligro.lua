-- banco: BANCO_FIEL=1
-- Prueba de la 1.5.9 (calma): el aviso antes de salir («me mandas a zonas altas y no me avisas»).
--
-- Toxic, guerrero 35 de la Alianza en el Puerto de Menethil. «Llévame», la guía de Cocina, «Guíame» y la lista de compras
-- hacia una zona alta o de la Horda sacan un aviso aparte del rastreador, una vez por ruta, con «Buscar otra» e «Ir de
-- todos modos». Lo normal no avisa.
BANCO_MOMENTOS = true
PRUEBA_AREA("1.5.9 calma peligro")
JUGADOR_TOXIC()
FIEL_POSICION(0, -3795, -836)
ENTRAR_FIEL({ asentado = true })
FIEL_POSICION(0, -3795, -836)
local N, K = AlfaNucleo, AlfaNucleo.Kit
local Ru, Cm = NS_OF("Alfa_Rutas"), NS_OF("Alfa_Comercio")
local Pg, Vj, Of = Ru.Peligro, Ru.Viaje, Ru.OficiosGuia
AlfaDatos.Cargar() AlfaDatos.CargarObjetos()
local TITULO = "Ojo antes de salir"

local function clic(b) FIRE(b, "OnClick", "LeftButton") end
local function cuadros(seg) CUADROS_JUEGO(seg, 20) RUN_TIMERS(2) CUADROS_JUEGO(0.2, 20) end
-- Los avisos de peligro a la vista (los marcos de verdad).
local function aviso()
  for _, a in ipairs(K.Avisos()) do
    if a.alfaVivo and a:IsShown() and a.alfaO and a.alfaO.titulo == TITULO then return a end
  end
  return nil
end
local function cerrarTodo()
  for _ = 1, 8 do
    for _, a in ipairs(K.Avisos()) do if a.alfaVivo and a:IsShown() and a.Cerrar then a:Cerrar() end end
  end
end
local function limpio()
  local Gg = rawget(_G, "AlfaGuia")
  while Gg and Gg.Pestanas and #Gg.Pestanas() > 0 do Gg.CerrarPestana(1, true) end
  if N.Viaje.Soltar then N.Viaje.Soltar() end
  cerrarTodo()
  if Pg.ReiniciarCamino then Pg.ReiniciarCamino() end
  if Pg.Reiniciar then Pg.Reiniciar() end
  cuadros(3)
  cerrarTodo()
end
local function llevame(mapa, x, y, nombre)
  Vj.Ir({ map = mapa, x = x, y = y, nombre = nombre })
  cuadros(4)
  return aviso()
end

PASO("«Llévame» a Tanaris avisa antes de salir, con sus dos botones", function()
  limpio()
  local a = llevame(1446, 51, 28, "Gadgetzan de prueba")
  if not REVISA(a, "no salió el aviso") then return end
  REVISA(a.alfaO.texto and a.alfaO.texto:find("Tanaris", 1, true) and a.alfaO.texto:find("35", 1, true), "dice: " .. tostring(a.alfaO.texto))
  REVISA(a.Boton:IsShown() and a.Boton2:IsShown(), "le faltan botones")
  REVISA(a.alfaO.acciones[1].texto == "Buscar otra" and a.alfaO.acciones[2].texto == "Ir de todos modos", "los botones no son")
  REVISA(N.Viaje.DestinoActual() ~= nil, "la flecha se detuvo")
  print("   " .. a.alfaO.titulo .. ": " .. a.alfaO.texto)
  -- en el rastreador ya no lo repite
  REVISA(Pg.AvisoCamino() == nil, "el rastreador lo repite")
end)

PASO("«Ir de todos modos»: la flecha sigue y no vuelve a decirlo en esa ruta", function()
  local a = aviso()
  if not a then return REVISA(false, "no hay aviso") end
  clic(a.Boton2)
  cuadros(2)
  local t = N.Viaje.DestinoActual()
  REVISA(t and t.map == 1446, "se quitó el destino")
  for _ = 1, 3 do N.Emitir("ALFA_VIAJE_RUTA") cuadros(3) end
  FIRE_EVENT("PLAYER_REGEN_ENABLED") cuadros(6)
  REVISA(not aviso(), "lo volvió a decir")
  REVISA(llevame(1446, 52, 30, "Otra vez a Tanaris") == nil, "lo volvió a decir al pedir la misma zona")
end)

PASO("«Buscar otra» en «Llévame»: suelta la flecha y abre la lista de lugares", function()
  limpio()
  local a = llevame(1446, 51, 28, "Gadgetzan de prueba")
  if not REVISA(a, "no salió el aviso") then return end
  local abierta
  local ab = Vj.Abrir
  Vj.Abrir = function(...) abierta = true return ab(...) end
  clic(a.Boton)
  Vj.Abrir = ab
  cuadros(2)
  REVISA(abierta, "no abrió la lista de lugares")
  local t = N.Viaje.DestinoActual()
  REVISA(not t or t.map ~= 1446, "la flecha sigue a Tanaris")
end)

PASO("tierra de la Horda: lo dice; un pueblo neutral o tuyo ahí, no", function()
  limpio()
  local a = llevame(1411, 45, 60, "Durotar")
  if REVISA(a, "a Durotar no avisó") then
    REVISA(a.alfaO.texto:find("Horda", 1, true), "dice: " .. tostring(a.alfaO.texto))
  end
  limpio()
  -- Trinquete (Los Baldíos), el puerto de los goblins
  local tri
  for _, d in ipairs(N.Viaje.LugaresDeViaje().vuelos or {}) do if d.id == 80 then tri = d end end
  local m, x, y
  if tri then m, x, y = AlfaDatos.EnMapa(tri.c, tri.wx, tri.wy, nil, 1413) end
  if REVISA(m, "no encontré Trinquete") then
    REVISA(Pg.Riesgo({ { mapa = 1413, x = x, y = y } }) == nil, "Trinquete sale como peligro")
  end
  REVISA(Pg.Riesgo({ { mapa = 1413, x = 52, y = 30 } }) ~= nil, "El Cruce (Los Baldíos) no sale como peligro")
end)

PASO("lo normal no molesta", function()
  for _, z in ipairs({ { 1434, "Vega de Tuercespina" }, { 1417, "Arathi" }, { 1443, "Desolace" },
    { 1437, "Los Humedales" }, { 1453, "Ventormenta" }, { 1429, "Elwynn" }, { 1441, "Las Mil Agujas" }, { 1418, "Tierras Inhóspitas" } }) do
    limpio()
    local a = llevame(z[1], 40, 40, z[2])
    REVISA(not a, z[2] .. " avisó: " .. tostring(a and a.alfaO.texto))
  end
  -- al Pantano de las Penas (de tu nivel) se llega a pie por el Paso de la Muerte (54-60): eso sí
  limpio()
  local a = llevame(1435, 40, 40, "Pantano de las Penas")
  REVISA(a and a.alfaO.texto:find("El camino pasa por Paso de la Muerte", 1, true), "no avisó del camino: " .. tostring(a and a.alfaO.texto))
end)

PASO("la guía de Cocina que manda a Tanaris avisa al abrirla, una vez", function()
  limpio()
  Of.Abrir(185)
  RUN_TIMERS(5) Ru.GuiaP.Pedir(true) cuadros(6)
  local t = N.Viaje.DestinoActual()
  local a = aviso()
  print("   la guía de Cocina lleva a " .. tostring(t and BANCO_ZONAS[t.map]) .. " · aviso: " .. tostring(a and a.alfaO.texto))
  if t and t.map == 1446 then
    if REVISA(a, "la guía va a Tanaris y no avisó") then
      clic(a.Boton2)
      cuadros(2)
      for _ = 1, 3 do N.Emitir("ALFA_VIAJE_RUTA") cuadros(3) end
      REVISA(not aviso(), "lo repitió")
    end
  else
    REVISA(not a or not t or t.map ~= 1437, "avisó en tu propia zona")
  end
end)

PASO("«Guíame» a algo que solo hay arriba de tu nivel avisa y dice la verdad", function()
  limpio()
  REVISA(Cm.Lista.Llevar("item", 12208), "no te llevó") -- Carne tierna de lobo, 47+
  cuadros(3)
  local a = aviso()
  if not REVISA(a, "no avisó") then return end
  print("   " .. tostring(a.alfaO.texto))
  clic(a.Boton) -- «Buscar otra»
  cuadros(2)
  local dijo
  for _, o in ipairs(K.Avisos()) do if o.alfaVivo and o.alfaO and o.alfaO.titulo == "A tu nivel no hay otra" then dijo = true end end
  REVISA(dijo, "no dijo que a tu nivel no hay otra")
  local t = N.Viaje.DestinoActual()
  REVISA(not t, "dejó la flecha en el lugar alto")
end)

PASO("el contrato: seguir una vez, otra en su lugar, una vez por clave y nada en combate", function()
  limpio()
  local s, o = 0, 0
  local dest = { { mapa = 1437, x = 10, y = 58 }, { mapa = 1446, x = 51, y = 28 } }
  local r = AlfaRuta.Riesgo(dest)
  REVISA(r and r.indice == 2 and r.razon == "nivel", "no vio el segundo destino")
  REVISA(AlfaRuta.AvisarRiesgo(dest, { clave = "prueba:1", seguir = function() s = s + 1 end, otra = function() o = o + 1 end }), "no avisó")
  cuadros(1)
  local a = aviso()
  if REVISA(a, "no se ve") then clic(a.Boton2) cuadros(1) end
  REVISA(s == 1 and o == 0, "«Ir de todos modos»: seguir " .. s .. ", otra " .. o)
  REVISA(not AlfaRuta.AvisarRiesgo(dest, { clave = "prueba:1" }), "avisó dos veces con la misma clave")
  REVISA(AlfaRuta.AvisarRiesgo(dest, { clave = "prueba:2", seguir = function() s = s + 1 end, otra = function() o = o + 1 end }), "no avisó con otra clave")
  cuadros(1)
  a = aviso()
  if REVISA(a, "no se ve el segundo") then clic(a.Boton) cuadros(1) end
  REVISA(s == 1 and o == 1, "«Buscar otra»: seguir " .. s .. ", otra " .. o)
  local ic = InCombatLockdown
  InCombatLockdown = function() return true end
  REVISA(not AlfaRuta.AvisarRiesgo(dest, { clave = "prueba:3" }), "avisó en plena pelea")
  InCombatLockdown = ic
end)
PRUEBA_FIN()
