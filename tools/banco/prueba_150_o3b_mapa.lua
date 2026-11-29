-- Prueba de la 1.5.0 (oleada 3, B4): el mapa del juego y el minimapa sin el motor.
--
-- Lo que el motor todavía dibujaba en el mapa del juego y en el minimapa, ahora
-- de Alfa_Mundo (con el motor cargado en el banco, cada pieza se prueba como si
-- ya no estuviera: AlfaBase.MotorTiene -> false):
--   1. los valores de fábrica de nav.* y maps.* los registra Alfa (Viaje/Fabrica.lua);
--   2. el destino (nav.target) con brillo, pegado a la orilla del minimapa si queda
--      lejos; con el motor, solo para el mapa de Alfa;
--   3. las paradas de la ruta (nav.route) y los otros lugares del objetivo (nav.spots);
--   4. la línea de la ruta en el mapa del juego y en el minimapa (recortada a su orilla);
--   5. vuelos, muelles y posadas (maps.taxi, maps.docks, maps.inns);
--   6. la barra AlfaMapInfo (coordenadas y niveles), las etiquetas de nivel en el
--      continente, las piezas que conoce tu cuenta (maps.reveal) y las coordenadas
--      del minimapa;
--   7. Mayús/Alt+clic en el mapa y Mayús+clic en el minimapa ponen la flecha (y otra
--      vez la sueltan); «Buscar cerca» en el menú de rastreo;
--   8. el botón del hechizo de viaje (AlfaTravelButton) solo con un tramo de hechizo;
--   9. el ratón sigue siendo del jugador.
PRUEBA_AREA("1.5.0 mapa del juego sin motor")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local B = AlfaBase
local V = N.Viaje
local P = V and V._p
local S = P and P.S
local Cl = B.Cliente
local Mu = NS_OF("Alfa_Mundo")
local Pn = N.Pines
local SIN_MOTOR = { MotorTiene = function() return false end }

-- El banco no proyecta mapas: Durotar (1411) sale como un cuadro de 2000 yd en
-- el continente 1, con el norte arriba (y crece al sur, x al este).
local antesProy = { a = rawget(Cl, "MapaAMundo"), m = rawget(Cl, "MundoAMapa") }
rawset(Cl, "MapaAMundo", function(mapa, x, y, f)
  if mapa == 1411 or mapa == 1414 then return 1, (50 - y) * 20, (50 - x) * 20 end
  return antesProy.a(mapa, x, y, f)
end)
rawset(Cl, "MundoAMapa", function(c, wx, wy, mapa)
  if c == 1 and (mapa == 1411 or mapa == 1414) then return 50 - wy / 20, 50 - wx / 20 end
  return antesProy.m(c, wx, wy, mapa)
end)

PASO("0. las piezas propias están", function()
  for _, k in ipairs({ "Destino", "LineaJuego", "PinesViaje", "InfoMapa", "ClicMapa", "BotonViaje" }) do
    REVISA(type(Mu[k]) == "table", "falta Alfa_Mundo/" .. k .. ".lua")
  end
  REVISA(rawget(B, "MotorTiene") == nil or not B.MotorTiene("Rares"), "sin Polestar el puente no se carga: MotorTiene falta o dice que no")
end)
if not (Mu.Destino and Mu.LineaJuego and Mu.PinesViaje and Mu.InfoMapa and Mu.ClicMapa and Mu.BotonViaje) then
  rawset(Cl, "MapaAMundo", antesProy.a)
rawset(Cl, "MundoAMapa", antesProy.m)
PRUEBA_FIN("150_o3b_mapa")
  return
end
local Ds, Lj, Pv, Im, Cm, Bv = Mu.Destino, Mu.LineaJuego, Mu.PinesViaje, Mu.InfoMapa, Mu.ClicMapa, Mu.BotonViaje

-- Un mapa del juego de prueba (solo lecturas, como el de 149_b).
local function mapaFalso(id, w, h)
  local lienzo = CreateFrame("Frame", nil, UIParent)
  lienzo:SetSize(w or 1000, h or 600)
  local mapa = CreateFrame("Frame", nil, UIParent)
  mapa.GetMapID = function() return id end
  mapa.GetCanvas = function() return lienzo end
  mapa.GetCanvasScale = function() return 1 end
  mapa.GetGlobalPinScale = function() return 1 end
  mapa.GetGlobalAlpha = function() return 1 end
  mapa.GetPinFrameLevelsManager = function() return { GetValidFrameLevel = function() return 50 end } end
  mapa.GetNormalizedCursorPosition = function() return 0.5, 0.5 end
  mapa.ScrollContainer = CreateFrame("Frame", nil, mapa)
  mapa.ScrollContainer:SetSize(w or 1000, h or 600)
  mapa:Show()
  return mapa, lienzo
end

PASO("1. los valores de fábrica de la flecha y el mapa son de Alfa", function()
  local dist = os.getenv("ALFA_DIST") or "dist"
  local h = io.open(dist .. "/Alfa/Viaje/Fabrica.lua", "rb")
  REVISA(h, "falta Viaje/Fabrica.lua en el armado")
  if h then
    local texto = h:read("*a")
    h:close()
    for _, k in ipairs({ "minimapButton", "minimapButtonAngle", "routeLines", "worldPins", "mapPlan", "castPrompt", "zoneLevels", "reveal" }) do
      REVISA(texto:find(k, 1, true), "Viaje/Fabrica.lua no registra " .. k)
    end
  end
  REVISA(B.AjusteDeFabrica("maps.minimapButton") == true and B.AjusteDeFabrica("maps.minimapButtonAngle") == 225,
    "el botón del minimapa perdió su valor de fábrica")
  REVISA(B.AjusteDeFabrica("nav.lineWidth") == 4 and B.AjusteDeFabrica("nav.lineStyle") == "line", "la línea de la ruta perdió su fábrica")
end)

PASO("2. el destino en el mapa y en la orilla del minimapa", function()
  P.OlvidarDestino()
  CON(B, SIN_MOTOR, function()
    local t = V.Destino(1411, 40, 40, "Campamento")
    Ds.Actualizar(true)
    local capa = Pn.Lista("nav.target")
    REVISA(capa and #capa == 1 and capa[1].icon == "map:target" and capa[1].glow, "el destino no salió en nav.target")
    -- Lejos (2000 yd al norte): pegado a la orilla, no fuera.
    local c, wx, wy = V.MundoDestino()
    REVISA(c and wx, "el destino no tiene lugar en el mundo")
    if c then
      CON(Cl, { PosicionJugador = function() return c, wx - 2000, wy end }, function()
        Pn._DibujarMini(true)
        local MM = Pn._Mini()
        local f
        for i = 1, MM.usados do if MM.pines[i]:IsShown() and MM.pines[i].amPin == capa[1] then f = MM.pines[i] end end
        REVISA(f, "el destino lejano no quedó en el minimapa (sin orilla)")
        if f then
          local _, _, _, x, y = f:GetPoint(1)
          local r = math.sqrt(x * x + y * y)
          REVISA(y > 0 and r > 50 and r <= 70, ("el destino no quedó en la orilla norte: %.1f, %.1f"):format(x, y))
        end
      end)
    end
    V.Soltar()
    Ds.Actualizar(true)
    REVISA(Pn.Lista("nav.target") == nil, "sin destino quedó el pin")
  end)
  -- Con el motor: la capa sale para el mapa de Alfa, nunca en el mapa del juego.
  V.Destino(1411, 41, 41, "Con motor")
  Ds.Actualizar(true)
  local vista = false
  for _, n in ipairs(Pn.Capas()) do if n == "nav.target" then vista = true end end
  REVISA(vista and Mu.Marcas.CapaDe("nav.target"), "con el motor, el mapa de Alfa ya no ve el destino")
  V.Soltar()
  P.OlvidarDestino()
end)

PASO("3. las paradas de la ruta y los otros lugares", function()
  CON(B, SIN_MOTOR, function()
    local legs = {
      { kind = "walk", from = { c = 1, wx = 0, wy = 0 }, to = { c = 1, wx = 100, wy = 0, name = "Maestro" } },
      { kind = "fly", from = { c = 1, wx = 100, wy = 0 }, to = { c = 1, wx = 900, wy = 0, name = "Cerrotajo" }, label = "Vuela a Cerrotajo" },
      { kind = "walk", from = { c = 1, wx = 900, wy = 0 }, to = { c = 1, wx = 950, wy = 0 } },
    }
    CON(V, { Tramos = function() return legs, 1, "propio" end }, function()
      Ds.Actualizar(true)
      local r = Pn.Lista("nav.route")
      REVISA(r and #r == 2, "no salieron las dos paradas de la ruta: " .. tostring(r and #r))
      if r and r[1] then REVISA(r[1].label == "Vuela a Cerrotajo" and r[1].wx == 100, "la primera parada no es el maestro de vuelo") end
    end)
    local t = { map = 1411, x = 40, y = 40, label = "Jabalí", spots = { { x = 40, y = 40 }, { x = 45, y = 45 }, { x = 50, y = 50, alt = true } }, spot = 1 }
    CON(V, { DestinoActual = function() return t end, Tramos = function() return nil end }, function()
      Ds.Actualizar(true)
      local l = Pn.Lista("nav.spots")
      REVISA(l and #l == 2, "no salieron los otros dos lugares del objetivo")
      local pidio
      CON(V, { OtroPunto = function(i) pidio = i return true end }, function()
        if l and l[1] then l[1].onClick("LeftButton") end
      end)
      REVISA(pidio == 2, "el clic en otro lugar no lo pidió a N.Viaje")
    end)
  end)
  Ds.Actualizar(true)
end)

PASO("4. la línea de la ruta en el mapa del juego y el minimapa", function()
  -- recortar: un pedazo que sale del círculo queda en su orilla.
  local x1, y1, x2, y2 = Lj._Recortar(0, 0, 200, 0, 60, false)
  REVISA(x1 == 0 and math.abs(x2 - 60) < 0.01, "el recorte al círculo no quedó en la orilla")
  REVISA(Lj._Recortar(100, 100, 200, 100, 60, false) == nil, "un pedazo fuera del círculo se dibujó")
  local x3, _, x4 = Lj._Recortar(-100, 10, 100, 10, 60, true)
  REVISA(x3 and math.abs(x3 + 60) < 0.01 and math.abs(x4 - 60) < 0.01, "el recorte al cuadro no quedó en sus lados")
  local Tr = Mu.Trayecto
  -- Un camino de 3 puntos en Durotar.
  local c0, w0, y0 = Cl.MapaAMundo(1411, 50, 50)
  REVISA(c0, "no se pudo poner Durotar en el mundo")
  if not c0 then return end
  local path = { kind = "walk", n = 3, c = { c0, c0, c0 }, x = { w0, w0 + 40, w0 + 400 }, y = { y0, y0 + 40, y0 } }
  local mapa, lienzo = mapaFalso(1411)
  CON(B, SIN_MOTOR, function()
    CON(Tr, { Caminos = function() return { path } end }, function()
      Lj._Instalar(mapa)
      TIEMPO(0.5)
      local d = Lj.Mundo()
      REVISA(d and d:GetParent() == lienzo, "la línea no cuelga del lienzo del mapa del juego")
      REVISA(d and d.nL == 2 and d:IsShown(), "la línea no se dibujó en el mapa del juego: " .. tostring(d and d.nL))
      CON(Cl, { PosicionJugador = function() return c0, w0, y0 end }, function()
        Lj._DibujarMini(true)
        local m = Lj.Mini()
        REVISA(m and m.nL >= 1, "la línea no se dibujó en el minimapa")
        if m and m.nL >= 1 then
          for i = 1, m.nL do
            local l = m.lineas[i]
            local fin = l._fin or {}
            local ex, ey = fin[3], fin[4]
            if ex then REVISA(ex * ex + ey * ey <= 70 * 70 + 1, "una línea del minimapa se sale de su orilla") end
          end
        end
      end)
      -- Costo: una caminata de 400 puntos, 300 dibujos del minimapa.
      local largo = { kind = "walk", n = 400, c = {}, x = {}, y = {} }
      for i = 1, 400 do largo.c[i], largo.x[i], largo.y[i] = c0, w0 + i * 5, y0 + (i % 7) end
      CON(Tr, { Caminos = function() return { largo } end }, function()
        CON(Cl, { PosicionJugador = function() return c0, w0, y0 end }, function()
          local reloj = function() return os.clock() * 1000 end
          local t0 = reloj()
          for _ = 1, 300 do Lj._DibujarMini(true) end
          local ms = (reloj() - t0) / 300
          print(("LINEA MINIMAPA: %.3f ms por dibujo (400 puntos, %d pedazos)"):format(ms, Lj.Mini().nL))
          REVISA(ms < 4, ("la línea del minimapa cuesta %.2f ms por dibujo en el banco (tope 4; el juego es mucho más rápido)"):format(ms))
        end)
      end)
      -- nav.routeLines apagado: nada.
      B.PonerAjuste("nav.routeLines", false)
      Lj.Redibujar()
      REVISA(Lj.Mundo().nL == 0, "con la línea apagada se dibujó igual")
      B.PonerAjuste("nav.routeLines", true)
    end)
  end)
  -- Con el motor: calla.
  -- puente 1.5.0: sin Polestar no hay Puente.lua; «el motor sigue» se simula.
  CON(B, { MotorTiene = function() return true end }, function()
  CON(Tr, { Caminos = function() return { path } end }, function()
    Lj.Redibujar()
    REVISA(Lj.Mundo().nL == 0, "con el motor cargado se dibujó dos veces la línea")
  end) end)
  mapa:Hide()
  lienzo:Hide()
end)

PASO("5. vuelos, muelles y posadas", function()
  local lugares = {
    vuelos = { { id = 1, c = 1, wx = 0, wy = 0, faccion = 2, conocido = true, destinos = { 2 } },
      { id = 2, c = 1, wx = 500, wy = 0, faccion = 3, conocido = false, destinos = {} } },
    transportes = { { id = 7, tipo = "zepelin", a = { c = 1, wx = 10, wy = 10 }, b = { c = 0, wx = 20, wy = 20 }, periodo = 300, viaje = 120 } },
    posadas = { { id = 3, c = 1, wx = 100, wy = 100 }, { id = 4, c = 1, wx = 900, wy = 900 } },
  }
  local taxi, docks, inns = Pv.Armar(lugares, { V = { Nodo = function() return nil end, TiempoVuelo = function() return 90, true end }, posada = { c = 1, wx = 101, wy = 99 } })
  REVISA(#taxi == 2 and taxi[1].known and taxi[2].badge == "?", "los vuelos no salen con lo conocido y el «?»")
  REVISA(#docks == 2 and docks[1].icon == "map:zeppelin", "el zepelín no salió en sus dos puntas")
  REVISA(#inns == 2 and inns[1].bound and inns[1].ring and not inns[2].bound, "la posada de tu piedra no se marcó")
  local lineas = {}
  local tip = { SetText = function(_, t) lineas[#lineas + 1] = t end, AddLine = function(_, t) lineas[#lineas + 1] = t end,
    AddDoubleLine = function(_, a, b) lineas[#lineas + 1] = a .. "|" .. b end }
  taxi[1].tooltip(tip)
  local hay = false
  for _, l in ipairs(lineas) do if l:find("1:30", 1, true) then hay = true end end
  REVISA(hay, "el cuadro del vuelo no dice cuánto dura")
  -- Con la red de Alfa: las capas salen; con el motor, sin superficie del juego.
  CON(B, SIN_MOTOR, function()
    Pv.Refrescar()
    local l = Pn.Lista("maps.taxi")
    REVISA(l and #l > 10, "la capa de vuelos salió vacía con la red de Alfa")
    REVISA(Pn.Lista("maps.docks") and #Pn.Lista("maps.docks") > 0, "la capa de muelles salió vacía")
  end)
  Pv.Refrescar()
end)

PASO("6. la barra, los niveles del continente, las piezas y el minimapa", function()
  local mapa, lienzo = mapaFalso(1411)
  CON(B, SIN_MOTOR, function()
    CON(Cl, { PosicionJugador = function() return Cl.MapaAMundo(1411, 52, 47) end, PosicionEnMapa = function() return 1411, 52, 47 end }, function()
      Im._Instalar(mapa)
      TIEMPO(0.5)
      local barra = Im.Barra()
      REVISA(barra and barra:GetName() == "AlfaMapInfo" and barra:IsShown(), "la barra AlfaMapInfo no salió")
      if barra then
        Im._PintarBarra()
        local t = barra.coords:GetText() or ""
        REVISA(t:find("52.0, 47.0", 1, true) and t:find("50.0, 50.0", 1, true), "la barra no dice tu lugar y el del cursor: " .. t)
      end
      REVISA(Im.TextoCoords(42.04, 30) == "42.0, 30.0", "las coordenadas no se escriben como siempre")
      -- Las piezas que tu cuenta conoce y este personaje no.
      local Ex = Mu.Exploracion
      local pieza = { 256, 256, 0, 0, 0, archivos = { 12345 }, clave = "x" }
      CON(Ex, { Faltan = function() return { pieza } end }, function()
        CON(Mu.Geo, { Capa = function() return { layerWidth = 1000, layerHeight = 600, tileWidth = 256, tileHeight = 256 } end }, function()
          B.PonerAjuste("maps.reveal", "tint")
          Im.Refrescar()
          REVISA(Im.Piezas() == 1, "la pieza conocida no se puso en el mapa del juego")
          B.PonerAjuste("maps.reveal", "off")
          Im.Refrescar()
          REVISA(Im.Piezas() == 0, "con «off» siguió la pieza")
          B.PonerAjuste("maps.reveal", nil)
        end)
      end)
      -- Coordenadas en el minimapa.
      B.PonerAjuste("maps.minimapCoords", true)
      Im.RefrescarMinimapa()
      local m = Im.Coordenadas()
      REVISA(m and m:GetName() == "AlfaMinimapCoords" and m:IsShown() and m.texto:GetText() == "52.0, 47.0",
        "las coordenadas del minimapa no salieron: " .. tostring(m and m.texto:GetText()))
      B.PonerAjuste("maps.minimapCoords", nil)
      Im.RefrescarMinimapa()
      REVISA(not m or not m:IsShown(), "las coordenadas del minimapa siguieron apagadas")
    end)
  end)
  -- Etiquetas de nivel en un continente.
  local cont = mapaFalso(1414)
  CON(B, SIN_MOTOR, function()
    CON(Mu.Geo, { Info = function(id) return { mapID = id, mapType = id == 1414 and 2 or 3 } end,
      Zonas = function() return { { id = 1411 }, { id = 1412 } } end,
      Niveles = function(z) if z == 1411 then return 1, 10 end end }, function()
      CON(C_Map, { GetMapRectOnMap = function() return 0.6, 0.7, 0.4, 0.5 end }, function()
        Im._Instalar(cont)
        TIEMPO(0.5)
        local et, n = Im.Etiquetas()
        REVISA(n == 1 and et[1]:IsShown() and et[1].rango:GetText() == "1–10", "la etiqueta de niveles no salió en el continente: " .. tostring(n))
      end)
    end)
  end)
  mapa:Hide() lienzo:Hide() cont:Hide()
end)

PASO("7. Mayús/Alt+clic en el mapa y en el minimapa", function()
  P.OlvidarDestino()
  CON(B, SIN_MOTOR, function()
    REVISA(Cm.EnMapa(1411, 50, 50), "Mayús+clic en el mapa no puso la flecha")
    local t = V.DestinoActual()
    REVISA(t and V.DestinoPropio() and t.map == 1411 and (t.label or ""):find("50, 50", 1, true), "el destino del clic no tiene la zona y sus coordenadas")
    Cm.EnMapa(1411, 50.1, 50.1)
    REVISA(not V.DestinoPropio(), "un clic otra vez en el mismo lugar no lo soltó")
    -- El manejador del lienzo solo toma Mayús+clic izquierdo.
    local lz = { GetMapID = function() return 1411 end, GetNormalizedCursorPosition = function() return 0.3, 0.3 end }
    CON(_G, { IsShiftKeyDown = function() return true end, IsAltKeyDown = function() return false end, IsControlKeyDown = function() return false end }, function()
      REVISA(Cm._ClicLienzo(lz, "LeftButton") == true and V.DestinoPropio(), "Mayús+clic en el lienzo no se tomó")
      REVISA(Cm._ClicLienzo(lz, "RightButton") == false, "tomó el clic derecho (el de los marcadores)")
    end)
    CON(_G, { IsShiftKeyDown = function() return false end }, function()
      REVISA(Cm._ClicLienzo(lz, "LeftButton") == false, "un clic sin Mayús se tomó")
    end)
    V.Soltar()
    -- El minimapa: 100 yd al norte de ti.
    local c, wx, wy = Cl.MapaAMundo(1411, 50, 50)
    CON(Cl, { PosicionJugador = function() return c, wx, wy end, PosicionEnMapa = function() return 1411, 50, 50 end }, function()
      REVISA(Cm.EnMinimapa(100, 0, 200), "Mayús+clic en el minimapa no puso la flecha")
      local t2 = V.DestinoActual()
      local c2, x2 = V.MundoDestino()
      REVISA(t2 and c2 == c and math.abs(x2 - (wx + 100)) < 2, "el lugar del minimapa no quedó 100 yd al norte")
    end)
    V.Soltar()
    -- «Buscar cerca» en el menú de rastreo.
    local botones = {}
    local raiz = { CreateDivider = function() end }
    function raiz:CreateButton(t, fn)
      botones[#botones + 1] = { t = t, fn = fn }
      return raiz
    end
    local fue
    CON(_G, { AlfaCerca = { Tipos = function() return { { tipo = "repair", nombre = "Reparar" } } end, Ir = function(t) fue = t end, Menu = function() end } }, function()
      Cm._MenuCerca(nil, raiz)
    end)
    local rep
    for _, b in ipairs(botones) do if b.t == "Reparar" then rep = b end end
    REVISA(rep, "«Buscar cerca» no salió en el menú de rastreo")
    if rep then rep.fn() end
    REVISA(fue == "repair", "el lugar del menú no fue a AlfaCerca.Ir")
  end)
  P.OlvidarDestino()
end)

PASO("8. el botón del hechizo de viaje", function()
  CON(B, SIN_MOTOR, function()
    CON(V, { Tramos = function() return { { kind = "teleport", spell = 3567 } }, 1 end }, function()
      CON(Cl, { ConoceHechizo = function() return true end }, function()
        Bv.Refrescar()
        local b = Bv.Boton()
        REVISA(b and b:GetName() == "AlfaTravelButton" and b:IsShown() and b:GetAttribute("type") == "spell", "el botón del hechizo de viaje no salió")
      end)
    end)
    CON(V, { Tramos = function() return { { kind = "hearth", item = 6948 } }, 1 end }, function()
      Bv.Refrescar()
      local b = Bv.Boton()
      REVISA(not b or not b:IsShown(), "el botón de viaje salió con la piedra (es del botón de Comodidades)")
    end)
  end)
end)

PASO("9. el ratón sigue siendo del jugador", function() TIEMPO(3) RATON_LIMPIO("al final") end)

rawset(Cl, "MapaAMundo", antesProy.a)
rawset(Cl, "MundoAMapa", antesProy.m)
PRUEBA_FIN("150_o3b_mapa")
