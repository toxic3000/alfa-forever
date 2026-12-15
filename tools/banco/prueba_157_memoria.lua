-- Prueba de la 1.5.7: memoria y minimapa (equipo 5).
--
-- Lo que se ve (docs/notas-1.5.7/analisis-rendimiento.md):
--   H5  «Alfa pasa de ~42 MB a ~91 MB tras abrir el mapa y la Enciclopedia una vez, y se queda
--       ahí toda la sesión aunque las cierres»: lo que se rearma rápido se suelta a los 5 min de
--       cerrarlas, sin romper la búsqueda ni la ficha que tenías; y /alfa rendimiento guarda la
--       memoria de los addons de Alfa que más pesan (a los 30 s y al salir).
--   H7a «el mismo cofre sale dos veces en el minimapa y en el mapa del juego» (Recolección y
--       «Tesoros vistos»).
--   H7b la Recolección se despierta a cada paso aunque no haya nada cerca.
--   H7c la línea de la ruta relee sus colores en cada dibujo del minimapa.
--   H8  «lya.logros» arma todos sus textos cada 2 minutos (basura).
--   P8  la tarjeta «Sube tu Desuello» ofrecía «Instructor de Minería»; la Enciclopedia sin
--       resultados no decía que aún aprende nombres si los que faltan son de otro tipo.
-- banco: BANCO_FIEL=1
PRUEBA_AREA("1.5.7 memoria")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local E = NS_OF("Alfa_Enciclopedia")
local Mu = NS_OF("Alfa_Mundo")
local Rc = NS_OF("Alfa_Recoleccion")
local Ly = NS_OF("Alfa_Lya")
local AD = rawget(_G, "AlfaDatos")
local format = string.format

local function vivos() collectgarbage("collect") collectgarbage("collect") return collectgarbage("count") / 1024 end
-- El tiempo del juego, en segundos, con sus relojes (los de Alfa piden su hora).
local function pasar(seg) for _ = 1, math.ceil(seg / 10) do RUN_TIMERS(10) end end
local function cuadros(n, hasta)
  for i = 1, n do
    RUN_TIMERS(1)
    RATON_ADELANTAR(0.05, 0.05, true)
    if hasta and hasta(i) then return i end
  end
  return n
end

-- (al entrar, ya con la guía andando)
for _ = 1, 10 do RUN_TIMERS(5) TIEMPO_CORTO(0.3) end

---------------------------------------------------------------------------
-- H7b, H7c: el minimapa (antes de abrir el mapa: sin la base de nodos no hay nada cerca)
---------------------------------------------------------------------------
PASO("H7b: la Recolección no se despierta al caminar si no hay nada cerca", function()
  local Mini, R = Rc and Rc.Mini, Rc and Rc.R
  if not (Mini and Mini.Motor and Mini.Dibujar) then REVISA(false, "falta Mini.Motor (1.5.7)") return end
  if R.dormido then REVISA(false, "la Recolección del banco está dormida: la prueba no mide nada") return end
  Mini.Dibujar(true)
  local motor = Mini.Motor()
  if not motor then REVISA(false, "no hay motor del minimapa de Recolección") return end
  local cerca = 0
  for _, f in pairs(Rc.MinimapaPines()) do if f:IsShown() then cerca = cerca + 1 end end
  REVISA(cerca == 0, "la escena debía empezar sin nodos cerca y hay " .. cerca)
  motor:Hide()
  local despiertos = 0
  for _ = 1, 20 do
    FIRE_EVENT("PLAYER_STARTED_MOVING")
    if motor:IsShown() then despiertos = despiertos + 1 motor:Hide() end
  end
  REVISA(despiertos == 0, format("sin nada cerca, el motor se despertó %d de 20 veces al caminar (corre 30 veces por segundo para nada)", despiertos))
  -- Apagado en el minimapa: tampoco.
  N.Set("recoleccion", "minimapa", false)
  motor:Hide()
  FIRE_EVENT("PLAYER_STARTED_MOVING")
  REVISA(not motor:IsShown(), "con «nodos en el minimapa» apagado, caminar despertó al motor")
  N.Set("recoleccion", "minimapa", true)
end)

PASO("H7c: la línea de la ruta no relee sus colores en cada dibujo del minimapa", function()
  local Lj = Mu and Mu.LineaJuego
  if not (Lj and Lj._DibujarMini and Lj.Mini) then REVISA(false, "no está LineaJuego") return end
  local Tr = Mu.Trayecto
  local hay = Tr and Tr.Caminos and Tr.Caminos()
  if not (hay and #hay > 0) then
    -- sin ruta de la guía: un destino a mano
    local V = N.Viaje
    local m, x, y = N.Cliente.PosicionEnMapa()
    if V and V.Destino and m then
      local t = V.Destino(m, math.min(95, (x or 50) + 4), y or 50, "prueba")
      if t and V.Empezar then V.Empezar(t, "prueba") end
    end
    for _ = 1, 20 do RUN_TIMERS(1) TIEMPO_CORTO(0.1) end
    hay = Tr and Tr.Caminos and Tr.Caminos()
  end
  if not (hay and #hay > 0) then REVISA(false, "no hay ruta que dibujar: la prueba no mide nada") return end
  Lj._DibujarMini(true)
  local leidas = 0
  local color = K.Color
  CON(K, { Color = function(...) leidas = leidas + 1 return color(...) end }, function()
    for _ = 1, 10 do Lj._DibujarMini(true) end
  end)
  REVISA(leidas == 0, format("10 dibujos de la ruta en el minimapa leyeron %d colores (el estilo no cambió)", leidas))
  -- Si cambia el estilo, sí se releen.
  if K.EnsuciarPaleta then
    K.EnsuciarPaleta()
    leidas = 0
    CON(K, { Color = function(...) leidas = leidas + 1 return color(...) end }, function() Lj._DibujarMini(true) end)
    REVISA(leidas > 0, "tras cambiar la paleta, la ruta no releyó sus colores")
  end
end)

---------------------------------------------------------------------------
-- H5: la Enciclopedia
---------------------------------------------------------------------------
local antesCerrar, despuesSoltar
PASO("H5: la Enciclopedia suelta sus catálogos a los 5 minutos de cerrarla", function()
  if not (E and E.Cat and E.V) then REVISA(false, "no está la Enciclopedia") return end
  if not E.Cat.Soltados then REVISA(false, "falta Cat.Soltados / Cat.Soltar (1.5.7)") end
  if AD and AD.CargarObjetos then AD.CargarObjetos() end
  SlashCmdList.ALFA("enciclopedia")
  cuadros(600, function(i) return i > 5 and next(E.tareas) == nil end)
  REVISA(E.Cat.Listo("objeto") and E.Cat.Listo("pnj"), "los catálogos no se armaron al abrirla")
  -- una ficha abierta (la de un objeto), para ver que sigue al volver
  E.V.Abrir({ kind = "item", id = 2589 })
  cuadros(20)
  antesCerrar = vivos()
  E.V.Cerrar()
  pasar(120)
  REVISA(E.Cat.Col("objeto") ~= nil, "a los 2 minutos de cerrarla ya se había soltado (es a los 5)")
  pasar(200)
  local ahora = vivos()
  despuesSoltar = ahora
  print(format("MEDIDA H5: Enciclopedia cerrada %.1f MB -> a los 5 min %.1f MB (%.1f MB menos)", antesCerrar, ahora, antesCerrar - ahora))
  REVISA(E.Cat.Col("objeto") == nil and E.Cat.Col("pnj") == nil, "a los 5 minutos de cerrarla sus catálogos seguían armados")
  REVISA(E.Cat.Soltados and E.Cat.Soltados() >= 1, "Cat.Soltados no contó que se soltó")
  REVISA(antesCerrar - ahora >= 3, format("soltar la Enciclopedia solo bajó %.1f MB (se esperaban 3 o más)", antesCerrar - ahora))
end)

PASO("H5: al volver a abrirla se rearma sola, con la ficha y la búsqueda de antes", function()
  if not (E and E.Cat and E.V) then return end
  E.V.Abrir()
  local est = E.V.est
  REVISA(est.soltado == true, "al reabrirla no dice que la estaba volviendo a preparar")
  REVISA(est.actual and est.actual.id == 2589, "al reabrirla se perdió la ficha que tenías abierta")
  local listo = cuadros(600, function(i) return E.Cat.Listo("objeto") and next(E.tareas) == nil end)
  print(format("MEDIDA H5: se rearmó en %d cuadros", listo))
  REVISA(E.Cat.Listo("objeto"), "al reabrirla no se volvió a armar el catálogo de objetos")
  REVISA(listo <= 120, format("rearmarla tardó %d cuadros (se esperaban ~50)", listo))
  REVISA(est.soltado == nil, "ya armada, sigue diciendo que se está preparando")
  REVISA(est.actual and est.actual.id == 2589, "ya armada, la ficha de antes no siguió a la vista")
  local res = E.Cat.Buscar("objeto", "#2589", {})
  REVISA(#res >= 1, "buscar por número no encontró nada después de rearmar")
  E.V.Cerrar()
end)

PASO("H5: «Buscar en todo Alfa» sigue sirviendo con los catálogos soltados", function()
  local API = rawget(_G, "AlfaEnciclopedia")
  if not (API and API.Resultados and E and E.Cat) then REVISA(false, "falta AlfaEnciclopedia.Resultados") return end
  pasar(320)
  REVISA(E.Cat.Col("mision") == nil, "no se soltó al cerrarla otra vez")
  local primero = API.Resultados("objeto", "#2589", 5)
  cuadros(300, function() return E.Cat.Listo("objeto") and next(E.tareas) == nil end)
  local luego = API.Resultados("objeto", "#2589", 5)
  REVISA(type(luego) == "table" and #luego >= 1, "tras soltarse, la búsqueda de Alfa no volvió a encontrar el objeto")
  print("MEDIDA H5: Buscar en todo Alfa la primera vez: " .. (primero and "ya estaba" or "lo pidió") .. "; luego " .. tostring(luego and #luego))
  -- lo armado por la búsqueda (con la ventana cerrada) también se suelta solo
  pasar(320)
  REVISA(E.Cat.Col("objeto") == nil, "lo que armó la búsqueda con la ventana cerrada no se soltó")
end)

PASO("P8: sin resultados, dice que aún aprende nombres aunque los que faltan sean de otro tipo", function()
  if not (E and E.V and E.V.VacioSin and E.Nombres) then REVISA(false, "falta V.VacioSin") return end
  local est = E.V.est
  local texto0 = est.texto
  est.texto = "hogger"
  CON(E.Nombres, { Avance = function(tipo) if tipo == "pnj" then return 1200, 7382 end return nil end }, function()
    local o = E.V.VacioSin("objeto", false)
    REVISA(o and type(o.texto) == "string" and o.texto:find("aprendiendo", 1, true),
      "buscando un PNJ desde Objetos, el vacío no dice que los nombres se siguen aprendiendo: " .. tostring(o and o.texto))
  end)
  est.texto = texto0
end)

---------------------------------------------------------------------------
-- H5: el mapa de Alfa (Recolección) y H7a (tesoros)
---------------------------------------------------------------------------
local Pn = N.Pines
local function puntosRecoleccion()
  local n = 0
  for _, tipo in ipairs(Rc.TIPOS or {}) do
    local l = Pn.Lista("recoleccion." .. tipo)
    n = n + (l and #l or 0)
  end
  return n
end
PASO("H5: el mapa de Alfa suelta lo de Recolección a los 5 minutos de cerrarlo", function()
  local MM, R = Rc and Rc.MapaMundo, Rc and Rc.R
  if not (MM and R and Pn) then REVISA(false, "no está la Recolección") return end
  if not MM.Soltar then REVISA(false, "falta MM.Soltar (1.5.7)") end
  SlashCmdList.ALFA("mapa")
  for _ = 1, 30 do RUN_TIMERS(1) TIEMPO_CORTO(0.2) end
  -- de cerca, para que publique sus puntos
  local V = Mu.V
  local zona = R.PosicionJugador()
  if V and V.IrAZona and zona then V.IrAZona(zona) end
  for _ = 1, 30 do RUN_TIMERS(1) TIEMPO_CORTO(0.2) end
  local puntos, indices = puntosRecoleccion(), R.IndicesArmados and R.IndicesArmados() or -1
  local m0 = vivos()
  if AlfaMundo and AlfaMundo.Cerrar then AlfaMundo.Cerrar() elseif V and V.Cerrar then V.Cerrar() end
  pasar(320)
  local m1 = vivos()
  print(format("MEDIDA H5: mapa cerrado %.1f MB -> a los 5 min %.1f MB; puntos de Recolección %d -> %d; índices de zona %d -> %d",
    m0, m1, puntos, puntosRecoleccion(), indices, R.IndicesArmados and R.IndicesArmados() or -1))
  REVISA(MM.Soltados and MM.Soltados() >= 1, "a los 5 minutos de cerrar el mapa no se soltó nada de Recolección")
  REVISA(puntosRecoleccion() == 0, "la capa de Recolección del mapa de Alfa seguía llena con el mapa cerrado")
  if puntos == 0 then print("AVISO: el mapa no publicó puntos de Recolección en el banco (de lejos): solo se revisa que no truene") end
  -- Al volver a abrirlo, se arman otra vez.
  SlashCmdList.ALFA("mapa")
  if V and V.IrAZona and zona then V.IrAZona(zona) end
  for _ = 1, 40 do RUN_TIMERS(1) TIEMPO_CORTO(0.2) end
  REVISA(puntos == 0 or puntosRecoleccion() > 0, "al reabrir el mapa, los puntos de Recolección no volvieron")
  if AlfaMundo and AlfaMundo.Cerrar then AlfaMundo.Cerrar() elseif V and V.Cerrar then V.Cerrar() end
end)

PASO("H7a: un cofre que ya marca «Tesoros vistos» no sale otra vez en el minimapa ni en el mapa", function()
  local Mini, R, Mapa = Rc.Mini, Rc.R, Rc.Mapa
  if not (Pn and Pn.Cubre) then REVISA(false, "falta N.Pines.Cubre (1.5.7)") end
  local g
  for k, gr in ipairs(Rc.GRUPOS) do if gr.tipo == "tesoros" then g = k break end end
  local mapa, x, y, c, wx, wy = R.PosicionJugador()
  if not (g and mapa and c) then REVISA(false, "no hay grupo de tesoros o posición en el banco") return end
  -- un cofre de Recolección a 10 yd de ti
  R.AgregarExtra(mapa, g, { x + 0.0005, y + 0.0005 })
  R.OlvidarIndices()
  N.Set("recoleccion", "tesoros", true)
  N.Set("recoleccion", "minimapa", true)
  Mini.Refrescar()
  Mini.Dibujar(true)
  -- (el nuestro: el punto extra de esa zona; la base puede traer otros cofres cerca)
  local idx = R.Indice(mapa)
  local i
  for k = 1, idx and idx.n or 0 do if idx.extra and idx.extra[k] and idx.g[k] == g then i = k end end
  local function cofres()
    local n = 0
    for _, f in pairs(Rc.MinimapaPines()) do
      if f:IsShown() and f.psIdx == idx and f.psI == i then n = n + 1 end
    end
    return n
  end
  local solo = cofres()
  REVISA(i and solo == 1, "el cofre de Recolección no salió en el minimapa (la escena no mide nada)")
  -- «Tesoros vistos» marca el mismo cofre (su capa de N.Pines, a la vista en el minimapa y el mapa)
  Pn.Capa("rares.treasure", { { map = mapa, x = (x + 0.0005) * 100, y = (y + 0.0005) * 100, label = "Cofre" } }, { mundo = true, minimapa = true })
  Mini.Refrescar()
  Mini.Dibujar(true)
  REVISA(cofres() == 0, "el mismo cofre salió dos veces en el minimapa (Recolección y Tesoros vistos)")
  if Mapa and Mapa.TesoroCubierto and idx and i then
    REVISA(Mapa.TesoroCubierto(idx, i), "en el mapa del juego el cofre de Recolección no cede ante el de Tesoros vistos")
  elseif not (Mapa and Mapa.TesoroCubierto) then
    REVISA(false, "falta Mapa.TesoroCubierto (1.5.7)")
  end
  -- Lejos (60 yd), son dos cofres distintos: salen los dos.
  Pn.Capa("rares.treasure", { { map = mapa, x = (x + 0.0005) * 100 + 3, y = (y + 0.0005) * 100, label = "Otro" } }, { mundo = true, minimapa = true })
  Mini.Refrescar()
  Mini.Dibujar(true)
  REVISA(cofres() == 1, "un cofre lejos del de Tesoros vistos tampoco salió")
  Pn.Limpiar("rares.treasure")
  R.extras[mapa] = nil
  R.OlvidarIndices()
  Mini.Refrescar()
end)

---------------------------------------------------------------------------
-- H5: /alfa rendimiento con la memoria por addon
---------------------------------------------------------------------------
PASO("H5: Medidas guarda la memoria de los addons de Alfa que más pesan", function()
  local Me = N.Medidas
  if not (Me and Me.Entrar and Me.Salir) then REVISA(false, "falta N.Medidas") return end
  local PESO = { Alfa_Datos = 5120, Alfa_Rutas = 3300, Alfa_Enciclopedia = 2900, Alfa_Mundo = 2100, Alfa = 1900, Alfa_Lya = 1400 }
  CON(_G, { GetAddOnMemoryUsage = function(n) return PESO[n] or 100 end }, function()
    Me.Entrar()
    -- (1.7.9, 17: por addon se cuenta bajo la pantalla de carga de la entrada, ya no a los 30 s)
    FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
    pasar(40)
    local l = Me.Entradas()
    local e = l[#l]
    REVISA(type(e.memA) == "table" and e.memA.Datos == 5120, "al entrar no guardó cuánto pesa cada addon de Alfa (memA)")
    local n = 0
    for _ in pairs(type(e.memA) == "table" and e.memA or {}) do n = n + 1 end
    REVISA(n > 0 and n <= 5, "guardó " .. n .. " addons (se esperaban los 5 que más pesan)")
    PESO.Alfa_Enciclopedia = 9000
    Me.Salir()
    REVISA(type(e.memFinA) == "table" and e.memFinA.Enciclopedia == 9000 and (e.memFin or 0) > (e.mem or 0),
      "al salir no guardó la memoria (memFin, memFinA)")
    local texto = table.concat(Me.Texto(1), "\n")
    REVISA(texto:find("Enciclopedia", 1, true) and texto:find("MB", 1, true), "/alfa rendimiento no dice qué pesaba más: " .. texto)
    print("MEDIDA H5: " .. texto:gsub("\n", " | "))
  end)
end)

---------------------------------------------------------------------------
-- H8: lya.logros
---------------------------------------------------------------------------
PASO("H8: revisar los logros de Lya cada 2 minutos casi no deja basura", function()
  local Lo = Ly and Ly.Logros
  if not (Lo and Lo.Revisar) then REVISA(false, "no está Lya.Logros") return end
  Lo.Revisar()
  collectgarbage("collect")
  collectgarbage("stop")
  local m0 = collectgarbage("count")
  for _ = 1, 10 do Lo.Revisar() end
  local kb = (collectgarbage("count") - m0) / 10
  collectgarbage("restart")
  print(format("MEDIDA H8: lya.logros %.1f KB por revisión", kb))
  REVISA(kb < 3, format("cada revisión de los logros dejó %.1f KB de basura (armaba la lista entera)", kb))
  -- y sigue ganando logros: uno que llega a su meta queda ganado
  local Te = Ly.Temporada
  if Te and Te.Libro then
    local libro = Te.Libro
    CON(Te, { Libro = function() local t = libro() or {} local c = {} for k, v in pairs(t) do c[k] = v end c.misiones = 150 return c end }, function()
      local d = N.DatosPersonaje(Ly.ID).logros
      if d and d.hechos then d.hechos.misiones100 = nil end
      Lo.Revisar()
      d = N.DatosPersonaje(Ly.ID).logros
      REVISA(d and d.hechos and d.hechos.misiones100, "con 150 misiones no se ganó «Cien misiones»")
    end)
  end
end)

---------------------------------------------------------------------------
-- P8: la tarjeta de Desuello
---------------------------------------------------------------------------
PASO("P8: «Sube tu Desuello» ofrece a quien enseña Desuello, no Minería", function()
  local R, De = Rc.R, Rc.Desuello
  if not (Rc.TarjetaRuta and De) then REVISA(false, "falta M.TarjetaRuta (1.5.7)") return end
  local Ru = Rc.Ruta
  local d
  CON(R, { HabilidadesListas = function() return true end, Habilidad = function() return nil end, EnInstancia = function() return false end }, function()
    CON(De, { Puedes = function() return true end }, function()
      CON(Ru, { Actual = function() return nil end, Calculando = function() return false end, ZonaActual = function() return 1411 end }, function()
        local t = N.Get("recoleccion", "rutaTipo")
        N.Set("recoleccion", "rutaTipo", "auto")
        d = Rc.TarjetaRuta()
        N.Set("recoleccion", "rutaTipo", t)
      end)
    end)
  end)
  REVISA(d and d.secundaria, "la tarjeta de Desuello no tiene botón secundario")
  local L = N.Textos(Rc.EN)
  REVISA(d and d.secundaria and d.secundaria.texto ~= L["Instructor de Minería"], "la tarjeta de «Sube tu Desuello» sigue ofreciendo «Instructor de Minería»")
  -- Su clic lleva al instructor de Desuello (la flecha va a un PNJ).
  local V = N.Viaje
  local destino
  if De.Instructor and V and V.Destino then
    local orig = V.Destino
    CON(V, { Destino = function(...) destino = { ... } return orig(...) end }, function() De.Instructor() end)
    REVISA(destino ~= nil, "«Instructor de Desuello» no puso la flecha en ningún instructor")
    if destino then print("MEDIDA P8: instructor de Desuello en el mapa " .. tostring(destino[1]) .. " (" .. tostring(destino[4]) .. ")") end
  elseif not De.Instructor then
    REVISA(false, "falta Desuello.Instructor (1.5.7)")
  end
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
