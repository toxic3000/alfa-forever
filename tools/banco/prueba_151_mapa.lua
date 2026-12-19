-- Prueba de la 1.5.1 (equipo A, mapa): lo que el mapa prometía y no hacía, lo que
-- costaba de más y lo que se veía a saltos.
--   1. Capas que no hacían nada (los servicios, con el juego fiel: prueba_151_mapa_servicios.lua): «Servicios» (buzón, banco, subasta, establos) y «Pasos que
--      siguen, numerados» no tenían quién publicara sus pines.
--   2. Capas publicadas que el mapa de Alfa no dibujaba: tu cuerpo y el espíritu sanador
--      (comodidades.fantasma), la ruta del grupo, las guaridas, las notas y los lugares de la manada.
--   3. Rendimiento: nombres de zona (Geo.Nombre de ~90 zonas por cuadro), el mapa del juego
--      volvía a vestir cada pin al cambiar otra capa, el minimapa recorría todos los pines del
--      mundo, el grupo armaba una tabla nueva cada 0,1 s, y con el arte llegando se redibujaba
--      todo en cada cuadro.
--   4. Visual: tu flecha a saltos (cada 0,1 s), nombres de zona encimados de lejos, la ruta del
--      minimapa dibujaba lo ya caminado, el pie con nombres largos encima de las coordenadas.
--   5. «Seguirme» y la última vista al reabrir.
-- Falla con el código de la 1.5.0 (python -I tools/falla_antes.py).
PRUEBA_AREA("1.5.1 mapa")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")
local Pn, Mc, V, Geo, Lz = N.Pines, Mu.Marcas, Mu.Ventana, Mu.Geo, Mu.Lienzo
local Cl = N.Cliente
local K = N.Kit

-- Durotar en yardas (como prueba_150_o3b_mapa): el banco no proyecta mapas al mundo.
local antesProy = { a = rawget(Cl, "MapaAMundo"), m = rawget(Cl, "MundoAMapa"), j = rawget(Cl, "PosicionJugador") }
rawset(Cl, "MapaAMundo", function(mapa, x, y, f)
  if mapa == 1411 then return 1, (50 - y) * 20, (50 - x) * 20 end
  return antesProy.a(mapa, x, y, f)
end)
rawset(Cl, "MundoAMapa", function(c, wx, wy, mapa)
  if c == 1 and mapa == 1411 then return 50 - wy / 20, 50 - wx / 20 end
  return antesProy.m(c, wx, wy, mapa)
end)
rawset(Cl, "PosicionJugador", function() return 1, 0, 0 end)
-- Y tú en Durotar, en el centro (el banco no da tu lugar en el mapa).
local Geo0 = NS_OF("Alfa_Mundo").Geo
local antesJugador = rawget(Geo0, "Jugador")
rawset(Geo0, "Jugador", function()
  local u, v = Geo0.DeMapa(1411, 50, 50)
  if not u then return nil end
  return u, v, 1411, 50, 50
end)

N.Datos("mundo").atajosVistos = true
V.Abrir()
TIEMPO(2)
local F = rawget(_G, "AlfaMundoMapa")
local vista = F and F.Vista
local encima = Mc.Crear()
REVISA(F and vista and encima, "el mapa de Alfa no se abrió")
if not (F and vista and encima) then PRUEBA_FIN() return end

local function cuadro(dt)
  local fn = vista:GetScript("OnUpdate")
  fn(vista, dt or 0.016)
end

-- Los pines de una capa que el mapa de Alfa tiene a la vista.
local function dibujados(capa)
  local set = {}
  for _, p in ipairs(Pn.Lista(capa) or {}) do set[p] = true end
  local n = 0
  for _, f in ipairs(ALL_FRAMES()) do
    if f.amPin and set[f.amPin] and f:GetParent() == encima and f:IsShown() then n = n + 1 end
  end
  return n
end

-- La vista en (cu, cv) con zoom z, directo al lienzo y a las marcas (como lo deja la ventana).
local function ver(cu, cv, z)
  local a = Lz.Ahora()
  local Wm, Hm = Lz.Tamano()
  local k = math.min(a.vw / Wm, a.vh / Hm) * z
  Lz.Colocar(cu, cv, k, a.vw, a.vh, z)
  Mc.Colocar(cu, cv, k, a.vw, a.vh, z)
end

local _, _, mapaYo = Geo.Jugador()
mapaYo = mapaYo or 1411

---------------------------------------------------------------------------
PASO("2. el mapa de Alfa dibuja las capas de otros módulos (cuerpo, ruta del grupo, manada)", function()
  local capas = { "comodidades.fantasma", "rutas.rutaGrupo", "manada.guaridasMapa", "manada.notas", "manada.spots" }
  V.IrAZona(mapaYo)
  TIEMPO(2)
  local antes = {}
  for i, c in ipairs(capas) do
    antes[c] = Pn.Lista(c) and Pn.EsVisible(c)
    Pn.Capa(c, { { map = mapaYo, x = 20 + i * 10, y = 30 + i * 6, icon = "map:pin", tooltip = c } }, { mundo = true, minimapa = false })
    Pn.Visible(c, true) -- (como cuando su ajuste está prendido)
  end
  V.Repintar()
  for _ = 1, 3 do cuadro(0.2) end
  for _, c in ipairs(capas) do
    REVISA(dibujados(c) == 1, "el mapa de Alfa no dibuja la capa " .. c)
    Pn.Limpiar(c)
    if antes[c] == false then Pn.Visible(c, false) end
  end
  V.Repintar()
  cuadro(0.2)
end)

---------------------------------------------------------------------------
PASO("1b. «Pasos que siguen, numerados»: los lugares de los pasos siguientes", function()
  local function paso(i, x) return { texto = "Paso " .. i, estado = i == 1 and "vivo" or "pendiente", mapa = mapaYo, x = x, y = 40, metas = {} } end
  local G = GUIA_FALSA({ id = "prueba/151", vivo = 1, pasos = { paso(1, 10), paso(2, 20), paso(3, 30), paso(4, 40), paso(5, 50), paso(6, 60) } })
  CON(_G, { AlfaGuia = G }, function()
    N.PonerAjuste("nav.upcomingPins", true)
    N.Emitir("ALFA_GUIA_AVANCE")
    for _ = 1, 5 do RUN_TIMERS(1) end
    local l = Pn.Lista("nav.upcoming") or {}
    REVISA(#l == 3, "no salieron los 3 pasos que siguen (salieron " .. #l .. ")")
    REVISA(l[1] and l[1].text == "1" and l[1].x == 20 and l[3] and l[3].text == "3", "los pasos que siguen no van numerados en orden")
    N.PonerAjuste("nav.upcomingPins", false)
    for _ = 1, 5 do RUN_TIMERS(1) end
    REVISA(not Pn.Lista("nav.upcoming"), "con la capa apagada quedaron los pasos que siguen")
  end)
end)

---------------------------------------------------------------------------
PASO("3a. los nombres de zona no se piden al juego en cada cuadro", function()
  local n = 0
  local orig = Geo.Nombre
  CON(Geo, { Nombre = function(...) n = n + 1 return orig(...) end }, function()
    ver(0.245, 0.5, 2.4)
    n = 0
    for _ = 1, 5 do ver(0.245, 0.5, 2.4) end
  end)
  REVISA(n <= 5, ("cada cuadro pide el nombre de las zonas otra vez (%d en 5 cuadros)"):format(n))
end)

---------------------------------------------------------------------------
PASO("3b. el mapa del juego no vuelve a vestir los pines que no cambiaron", function()
  local lienzo = CreateFrame("Frame", nil, UIParent)
  lienzo:SetSize(1000, 600)
  local mapa = CreateFrame("Frame", nil, UIParent)
  mapa.GetMapID = function() return 1411 end
  mapa.GetCanvas = function() return lienzo end
  mapa.GetCanvasScale = function() return 1 end
  mapa.GetGlobalPinScale = function() return 1 end
  mapa.GetGlobalAlpha = function() return 1 end
  mapa.GetPinFrameLevelsManager = function() return { GetValidFrameLevel = function() return 50 end } end
  Pn._MapaDePrueba(mapa)
  -- 1.5.3: los pines que ya pone Alfa en Durotar (otras capas) no cuentan; se dicen si sobran.
  TIEMPO(1)
  local base = Pn._Mundo().n
  local deAntes = {}
  for k = 1, base do local l = Pn._Mundo().lista[k] deAntes[#deAntes + 1] = tostring(l and l.p and l.p.icon) end
  print("PINES DE ANTES en 1411: " .. base .. " " .. table.concat(deAntes, ", "))
  local muchos = {}
  for i = 1, 60 do muchos[i] = { map = 1411, x = i, y = 50, icon = "map:pin" } end
  Pn.Capa("prueba.151.a", muchos, { mundo = true, minimapa = false })
  TIEMPO(1)
  local n = 0
  local orig = Pn.Vestir
  CON(Pn, { Vestir = function(...) n = n + 1 return orig(...) end }, function()
    Pn.Capa("prueba.151.b", { { map = 1411, x = 70, y = 70, icon = "map:pin" } }, { mundo = true, minimapa = false })
    TIEMPO(1)
  end)
  REVISA(Pn._Mundo().n == base + 61, ("no salieron los 61 pines en el mapa del juego: %d (más %d de antes)"):format(Pn._Mundo().n - base, base))
  REVISA(n <= 2, ("al poner un pin en otra capa se volvieron a vestir %d pines"):format(n))
  Pn.Limpiar("prueba.151.a")
  Pn.Limpiar("prueba.151.b")
  TIEMPO(0.5)
  mapa:Hide()
  lienzo:Hide()
  TIEMPO(0.2)
end)

---------------------------------------------------------------------------
PASO("3c. el minimapa no recorre los pines de todo el mundo", function()
  local c, wx, wy = Cl.PosicionJugador()
  REVISA(c, "el banco no da tu posición")
  if not c then return end
  local lejos = {}
  for i = 1, 3000 do lejos[i] = { c = c, wx = wx + 3000 + i * 3, wy = wy - 2000, icon = "map:pin" } end
  lejos[#lejos + 1] = { c = c, wx = wx + 20, wy = wy, icon = "map:pin", alfaCerca = true }
  Pn.Capa("prueba.151.lejos", lejos, { mundo = false, minimapa = true })
  Pn._DibujarMini(true)
  local MM = Pn._Mini()
  local hay = false
  for k = 1, MM.usados do local f = MM.pines[k] if f and f:IsShown() and f.amPin and f.amPin.alfaCerca then hay = true end end
  REVISA(hay, "el pin cercano no salió en el minimapa")
  REVISA(type(MM.revisados) == "number" and MM.revisados < 200,
    "el minimapa revisó " .. tostring(MM.revisados) .. " pines (todos los del mundo) para dibujar uno")
  Pn.Limpiar("prueba.151.lejos")
  Pn._DibujarMini(true)
end)

---------------------------------------------------------------------------
PASO("3d. tu grupo en el mapa no arma basura cada décima de segundo", function()
  local function medir(enBanda)
    local kb
    CON(_G, { IsInRaid = function() return enBanda end, IsInGroup = function() return enBanda end }, function()
      CON(Geo, { Unidad = function() return nil end }, function()
        FIRE_EVENT("GROUP_ROSTER_UPDATE")
        Mc.Latido()
        collectgarbage("collect")
        collectgarbage("stop")
        local k0 = collectgarbage("count")
        for _ = 1, 300 do Mc.Latido() end
        kb = collectgarbage("count") - k0
        collectgarbage("restart")
      end)
    end)
    return kb
  end
  local solo, banda = medir(false), medir(true)
  FIRE_EVENT("GROUP_ROSTER_UPDATE")
  REVISA(banda - solo < 20, ("en banda, 300 latidos del mapa arman %.0f KB más que solo"):format(banda - solo))
end)

---------------------------------------------------------------------------
PASO("3e. mientras llega el arte, solo se recoloca el lienzo", function()
  local n, l = 0, 0
  local origM, origL = Mc.Colocar, Lz.Colocar
  CON(Lz, { Pendiente = function() return true end, Colocar = function(...) l = l + 1 return origL(...) end }, function()
    CON(Mc, { Colocar = function(...) n = n + 1 return origM(...) end }, function()
      V.Repintar()
      for _ = 1, 10 do cuadro(0.016) end
    end)
  end)
  REVISA(l >= 10, "el lienzo no se recolocó en cada cuadro mientras llega el arte (" .. l .. ")")
  REVISA(n <= 2, ("con el mapa quieto, los pines se redibujaron %d veces en 10 cuadros"):format(n))
  V.Repintar()
  cuadro(0.016)
end)

---------------------------------------------------------------------------
PASO("4a. tu flecha se mueve en cada cuadro, no a saltos", function()
  local u0, v0, m0, x0, y0 = Geo.Jugador()
  REVISA(u0, "el banco no da tu posición en el mapa")
  if not u0 then return end
  V.IrAZona(mapaYo)
  TIEMPO(1)
  cuadro(0.2) -- (un latido: el reloj vuelve a cero)
  local yo = Mc.Yo()
  local _, _, _, xa = yo:GetPoint(1)
  CON(Geo, { Jugador = function() return u0 + 0.002, v0, m0, x0, y0 end }, function()
    cuadro(0.02)
  end)
  local _, _, _, xb = yo:GetPoint(1)
  REVISA(xa and xb and xb > xa + 0.5, "tu flecha no se movió hasta el siguiente latido del mapa")
  cuadro(0.2)
end)

---------------------------------------------------------------------------
PASO("4b. los nombres de zona no se enciman de lejos", function()
  -- (el mundo entero y cada continente, del zoom en que entran los nombres hasta de cerca)
  local vistos, malos = 0, {}
  for _, v in ipairs({ { 0.5, 0.5 }, { 0.245, 0.5 }, { 0.755, 0.5 } }) do
    for _, z in ipairs({ 1.6, 1.8, 2.1, 2.6, 3.2 }) do
      ver(v[1], v[2], z)
      local cajas = {}
      for _, f in ipairs(ALL_FRAMES()) do
        if f:GetParent() == encima and f.Nombre and f.Niveles and f:IsShown() and (f:GetAlpha() or 1) > 0.05 then
          for _, fs in ipairs({ f.Nombre, f.Niveles }) do
            local t = fs:GetText()
            local x, y, w, h = fs:GetRect()
            if t and t ~= "" and x and w > 1 then cajas[#cajas + 1] = { x, y, x + w, y + h, t, f } end
          end
        end
      end
      vistos = vistos + #cajas
      for i = 1, #cajas do
        for j = i + 1, #cajas do
          local a, b = cajas[i], cajas[j]
          if a[6] ~= b[6] and a[1] < b[3] and b[1] < a[3] and a[2] < b[4] and b[2] < a[4] then
            malos[#malos + 1] = ("%s / %s (zoom %.1f)"):format(a[5], b[5], z)
          end
        end
      end
      local enc = Mc.NombresEncimados()
      for _, e in ipairs(enc) do malos[#malos + 1] = e end
    end
  end
  REVISA(vistos > 0, "de lejos no se ve ningún nombre de zona")
  REVISA(#malos == 0, #malos .. " nombres encimados: " .. table.concat(malos, ", ", 1, math.min(#malos, 6)))
end)

---------------------------------------------------------------------------
PASO("4c. la ruta del minimapa no dibuja lo ya caminado", function()
  local Tr, Lj = Mu.Trayecto, Mu.LineaJuego
  local c0, w0, y0 = Cl.MapaAMundo(1411, 50, 50)
  if not c0 then REVISA(false, "no se pudo poner Durotar en el mundo") return end
  local path = { kind = "walk", n = 3, c = { c0, c0, c0 }, x = { w0, w0 + 40, w0 + 80 }, y = { y0, y0, y0 }, clave = "prueba151" }
  Lj._Instalar()
  CON(Tr, { Caminos = function() return { path } end }, function()
    CON(Cl, { PosicionJugador = function() return c0, w0 + 40, y0 end }, function()
      Lj._DibujarMini(true)
      local m = Lj.Mini()
      REVISA(m and m.nL == 1, "la ruta del minimapa sigue dibujando el tramo ya caminado (" .. tostring(m and m.nL) .. " pedazos)")
    end)
  end)
end)

---------------------------------------------------------------------------
PASO("4c2. lo caminado de cada ruta no se guarda sin tope", function()
  local Tr = Mu.Trayecto
  local c0, w0, y0 = Cl.MapaAMundo(1411, 50, 50)
  for i = 1, 50 do
    local path = { kind = "walk", n = 2, c = { c0, c0 }, x = { w0, w0 + 40 }, y = { y0 + i, y0 + i }, clave = "ruta151:" .. i }
    Tr.Avance({ path }, c0, w0 + 20, y0 + i)
  end
  REVISA(Tr.CuantosAvances and Tr.CuantosAvances() <= 8, "se guarda el avance de " .. tostring(Tr.CuantosAvances and Tr.CuantosAvances()) .. " rutas viejas")
  local lejos = { kind = "walk", n = 2, c = { c0, c0 }, x = { w0, w0 + 40 }, y = { y0, y0 }, clave = "ruta151:lejos" }
  REVISA(Tr.Avance({ lejos }, c0, w0 + 5000, y0 + 5000) == nil, "lejos de la ruta, dice que vas sobre ella")
end)

---------------------------------------------------------------------------
PASO("4d. el pie: un nombre largo no se monta en las coordenadas", function()
  -- El cursor sobre Durotar, con un nombre de zona muy largo (como en alemán o francés).
  V.IrAZona(mapaYo)
  TIEMPO(1)
  F:SetWidth(620)
  TIEMPO_CORTO(0.1)
  local s = vista:GetEffectiveScale()
  local l, t = vista:GetLeft(), vista:GetTop()
  local w, h = vista:GetWidth(), vista:GetHeight()
  local largo = "Die Östlichen Pestländer und die Westlichen Ausläufer"
  local orig = Geo.Nombre
  local zl, zw, cl, texto
  CON(_G, { GetCursorPosition = function() return (l + w / 2) * s, (t - h / 2) * s end }, function()
    CON(Geo, { Nombre = function(id) if id == 1411 then return largo end return orig(id) end, Cadena = function() return 1414, 1411 end }, function()
      for _ = 1, 4 do cuadro(0.11) end
      texto = F.Zona:GetText()
      zl, _, zw = F.Zona:GetRect()
      cl = F.Coords:GetRect()
    end)
  end)
  REVISA(texto == largo, "el pie no escribió el nombre de la zona bajo el cursor: " .. tostring(texto))
  REVISA(zl and cl and zl + zw <= cl + 1, ("el nombre de la zona se monta en las coordenadas (%s + %s > %s)"):format(tostring(zl), tostring(zw), tostring(cl)))
  local nl, _, nw = F.Niveles:GetRect()
  REVISA(not F.Niveles:IsShown() or not nl or nw < 1 or nl + nw <= cl + 1, "el rango de niveles se monta en las coordenadas")
end)

---------------------------------------------------------------------------
PASO("5a. «Seguirme»: la vista te sigue y se apaga al arrastrar", function()
  -- 1.8.3 (23): «Seguirme» ya no es un botón de la esquina: vive en el menú de «Más» (se abre y se busca ahí)
  local K = AlfaNucleo.Kit
  local menuAntes, opciones = K.Menu, nil
  K.Menu = function(dueno, ops) opciones = ops end
  if F.BAjustes then F.BAjustes:Click() end
  K.Menu = menuAntes
  local esta = false
  for _, o in ipairs(opciones or {}) do if o.valor == "seguir" then esta = true end end
  REVISA(esta, "no está «Seguirme» en el menú de «Más»")
  if not (esta and V.Seguir and V.Vista) then return end
  local u0, v0, m0, x0, y0 = Geo.Jugador()
  V.Seguir(true)
  TIEMPO(1)
  CON(Geo, { Jugador = function() return u0 + 0.01, v0, m0, x0, y0 end }, function()
    for _ = 1, 60 do cuadro(0.05) end
    local cu = V.Vista()
    REVISA(math.abs(cu - (u0 + 0.01)) < 0.002, "con «Seguirme» la vista no fue tras de ti")
  end)
  REVISA(V.Siguiendo(), "«Seguirme» se apagó solo")
  -- Arrastrar el mapa: presionar, mover el cursor 40 unidades y soltar.
  local s = vista:GetEffectiveScale()
  local l, t = vista:GetLeft(), vista:GetTop()
  local cx, cy = (l + 200) * s, (t - 150) * s
  CON(_G, { GetCursorPosition = function() return cx, cy end, IsMouseButtonDown = function() return true end }, function()
    V.Presionar("LeftButton")
    cx = cx + 40 * s
    cuadro(0.016)
    cuadro(0.016)
  end)
  REVISA(not V.Siguiendo(), "al arrastrar el mapa «Seguirme» no se apagó")
  V.SoltarArrastre("LeftButton")
end)

---------------------------------------------------------------------------
PASO("5b. al reabrir pronto, el mapa vuelve a donde lo dejaste", function()
  if not V.Vista then REVISA(false, "falta V.Vista") return end
  V.IrAZona(1416)
  TIEMPO(2)
  local cu, cv, z = V.Vista()
  V.Cerrar()
  TIEMPO(5)
  V.Abrir()
  TIEMPO(1)
  local cu2, cv2, z2 = V.Vista()
  REVISA(math.abs(cu2 - cu) < 1e-3 and math.abs(cv2 - cv) < 1e-3 and math.abs(z2 - z) < 1e-2,
    "al reabrir a los pocos segundos el mapa no volvió a donde lo dejaste")
  V.Cerrar()
  TIEMPO(200)
  V.Abrir()
  TIEMPO(1)
  local cu3 = V.Vista()
  REVISA(math.abs(cu3 - cu) > 1e-3, "pasados unos minutos, el mapa no volvió a ti")
end)

PASO("el ratón sigue siendo del jugador", function() V.Cerrar() TIEMPO(5) RATON_LIMPIO("al final") end)
rawset(Cl, "MapaAMundo", antesProy.a)
rawset(Cl, "MundoAMapa", antesProy.m)
rawset(Cl, "PosicionJugador", antesProy.j)
rawset(Geo0, "Jugador", antesJugador)

PRUEBA_FIN()
