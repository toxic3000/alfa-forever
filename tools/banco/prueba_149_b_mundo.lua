-- Prueba de la 1.4.9 (paquete B): Mundo y Recolección con navegación propia.
--   N.Pines   las capas de Mundo y Recolección viven en la reserva propia de Alfa
--             (Alfa_Mundo/Pines.lua), no en la del motor: se publican, se ocultan,
--             se pintan en el mapa del juego con marcos propios (nada del mapa se
--             escribe ni se pide un pin a su reserva) y en el minimapa con la
--             geometría propia (N.Pines.Proyectar / VistaMinimapa).
--   Niveles   el rango de cada zona sale de AlfaDatos (criaturas normales sin
--             banderas, del 10 % al 90 %, sin bichitos), una vez y poco a poco,
--             nunca en combate; mientras tanto, el del motor.
--   Raros     Peligros lee élites y raros de AlfaDatos (rango 1, 2 y 4): sin jefes
--             (3) ni quien ofrece algo (banderas).
--   C50       Llevar.lua dice el tiempo a tu velocidad de verdad (N.Viaje.Velocidad).
--   C55       Ll.Ritmo(tipo) da también los objetos por nodo de ese tipo.
--   O59       Rastro.lua: yardas enteras y la poda en una pasada (lo mismo que antes).
--   U26       Recolección en combate: «Te llevo en cuanto termine la pelea» y lo hace al terminar.
PRUEBA_AREA("1.4.9 mundo")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")
local Re = NS_OF("Alfa_Recoleccion")
local Pn = N.Pines

local function con(t, campos, fn)
  local antes = {}
  for k, v in pairs(campos) do antes[k] = { v = t[k] } t[k] = v end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do t[k] = a.v end
  if not ok then error(e, 0) end
end

local impresos = {}
local imprimir = N.Imprimir
N.Imprimir = function(...) impresos[#impresos + 1] = table.concat({ ... }, " ") return imprimir(...) end
local function dijo(trozo)
  for _, s in ipairs(impresos) do if s:find(trozo, 1, true) then return true end end
  return false
end

---------------------------------------------------------------------------
PASO("N.Pines: capas propias (poner, ocultar, quitar, avisar)", function()
  REVISA(type(Pn) == "table" and Pn.Capa and Pn.Limpiar and Pn.Visible and Pn.EsVisible and Pn.Proyectar and Pn.VistaMinimapa,
    "falta N.Pines (Alfa_Mundo/Pines.lua) con Capa/Limpiar/Visible/EsVisible/Proyectar/VistaMinimapa")
  if not Pn then return end
  REVISA(AlfaMundo and AlfaMundo.Pines == Pn, "AlfaMundo.Pines no es N.Pines")
  local avisos, puestos = {}, {}
  Pn.AlCambiar(function(n) avisos[#avisos + 1] = n end)
  Pn.AlPoner(function(n, p) puestos[n] = p end)
  local pines = { { map = 1411, x = 50, y = 50, icon = "map:pass", tooltip = "Un paso" } }
  Pn.Capa("prueba.149", pines, { mundo = true, minimapa = false })
  REVISA(Pn.Lista("prueba.149") == pines and Pn.EsVisible("prueba.149"), "la capa no quedó puesta y visible")
  REVISA(Pn.Version("prueba.149") == 1, "la versión de la capa no empezó en 1")
  REVISA(puestos["prueba.149"] == pines, "AlPoner no vio la capa antes de guardarse")
  REVISA(type(pines[1].tooltip) == "function", "DistanciaPines no envolvió el cuadro del pin propio (la línea «A 120 yd, al noreste»)")
  Pn.Visible("prueba.149", false)
  REVISA(not Pn.EsVisible("prueba.149") and Pn.Lista("prueba.149") == pines, "ocultar la capa la borró o la dejó visible")
  Pn.Visible("prueba.149", true)
  Pn.Limpiar("prueba.149")
  REVISA(Pn.Lista("prueba.149") == nil and not Pn.EsVisible("prueba.149"), "Limpiar no quitó la capa")
  REVISA(#avisos >= 4, "AlCambiar no avisó cada cambio: " .. #avisos)
  local c, wx, wy = Pn.Mundo({ c = 1, wx = 10, wy = 20 })
  REVISA(c == 1 and wx == 10 and wy == 20, "Pn.Mundo no devolvió un punto en yardas tal cual")
end)

PASO("N.Pines: la geometría del minimapa (giro, cuadrado, borde)", function()
  if not Pn then return end
  -- 100 yd al norte con un radio de 200 y 70 px de mitad: 35 px arriba.
  local x, y, fuera = Pn.Proyectar(100, 0, nil, 200, 70, false, false, nil)
  REVISA(math.abs(x) < 1e-6 and math.abs(y - 35) < 1e-6 and not fuera, ("100 yd al norte no quedó 35 px arriba: %s, %s"):format(x, y))
  -- 100 yd al oeste: a la izquierda.
  x, y = Pn.Proyectar(0, 100, nil, 200, 70, false, false, nil)
  REVISA(math.abs(x + 35) < 1e-6 and math.abs(y) < 1e-6, ("100 yd al oeste no quedó a la izquierda: %s, %s"):format(x, y))
  -- Mirando al oeste (giro pi/2) con el minimapa que gira: el norte queda a la derecha.
  x, y = Pn.Proyectar(100, 0, math.pi / 2, 200, 70, true, false, nil)
  REVISA(math.abs(x - 35) < 1e-6 and math.abs(y) < 1e-6, ("girando, el norte no quedó a la derecha: %s, %s"):format(x, y))
  -- Lejos: se recorta al borde (redondo: el radio; cuadrado: el lado).
  x, y, fuera = Pn.Proyectar(1000, 1000, nil, 200, 70, false, false, 60)
  REVISA(fuera and math.abs(math.sqrt(x * x + y * y) - 60) < 1e-6, "lejos, el punto no se recortó al borde redondo")
  x, y, fuera = Pn.Proyectar(1000, 0, nil, 200, 70, false, true, 60)
  REVISA(fuera and math.abs(y - 60) < 1e-6, "lejos, el punto no se recortó al borde cuadrado")
  local r, giro, cuadrado = Pn.VistaMinimapa()
  REVISA(type(r) == "number" and r > 0 and cuadrado ~= nil, "VistaMinimapa no dijo el radio y la forma")
end)

PASO("N.Pines: el minimapa pinta lo cercano con marcos propios", function()
  if not Pn then return end
  local Cl = N.Cliente
  con(Cl, { PosicionJugador = function() return 1, 1000, 2000 end }, function()
    Pn.Capa("prueba.mini", {
      { c = 1, wx = 1050, wy = 2000, icon = "map:pass", tooltip = "cerca" },   -- 50 yd al norte
      { c = 1, wx = 5000, wy = 2000, icon = "map:pass", tooltip = "lejos" },   -- fuera del minimapa
      { c = 0, wx = 1050, wy = 2000, icon = "map:pass", tooltip = "otro" },    -- otro continente
    }, { mundo = false, minimapa = true })
    Pn._DibujarMini(true)
    local MM = Pn._Mini()
    REVISA(MM.usados == 1, "en el minimapa no salió solo el pin cercano: " .. tostring(MM.usados))
    local f = MM.pines[1]
    if f then
      local _, rel, _, x, y = f:GetPoint(1)
      REVISA(rel == Minimap and math.abs(x) < 0.5 and y > 0, ("el pin cercano no quedó al norte del centro: %s, %s"):format(tostring(x), tostring(y)))
      REVISA(f.amPin and f.amPin.alfaTipTexto == "cerca", "el pin del minimapa no es el cercano")
    end
    Pn.Limpiar("prueba.mini")
    Pn._DibujarMini(true)
    REVISA(Pn._Mini().usados == 0, "al quitar la capa quedaron pines en el minimapa")
  end)
end)

PASO("N.Pines: el mapa del juego, sin escribir en el mapa ni pedirle pines", function()
  if not Pn then return end
  local lienzo = CreateFrame("Frame", nil, UIParent)
  lienzo:SetSize(1000, 600)
  local pidio = false
  local mapa = CreateFrame("Frame", nil, UIParent)
  mapa.GetMapID = function() return 1411 end
  mapa.GetCanvas = function() return lienzo end
  mapa.GetCanvasScale = function() return 1 end
  mapa.GetGlobalPinScale = function() return 1 end
  mapa.GetGlobalAlpha = function() return 1 end
  mapa.GetPinFrameLevelsManager = function() return { GetValidFrameLevel = function() return 50 end } end
  mapa.AcquirePin = function() pidio = true end
  mapa.AddDataProvider = function() pidio = true end
  local claves = {}
  for k in pairs(mapa) do claves[k] = true end
  REVISA(Pn._MapaDePrueba(mapa), "la vista propia no se armó sobre el mapa de prueba")
  local clics = 0
  Pn.Capa("prueba.mundo", {
    { map = 1411, x = 25, y = 50, icon = "map:pass", tooltip = "aquí", onClick = function(b) if b == "LeftButton" then clics = clics + 1 end end },
    { c = 99, wx = 0, wy = 0, icon = "map:pass" }, -- otro continente: no cae en este mapa
  }, { mundo = true, minimapa = false })
  TIEMPO(1)
  local W = Pn._Mundo()
  REVISA(W.n == 1 and W.usados == 1, "en el mapa del juego no salió el pin de la zona a la vista: " .. tostring(W.n))
  local f = W.pines[1]
  if f then
    REVISA(f:IsShown() and f:GetParent() == W.vista.frame, "el pin no cuelga de la vista propia")
    REVISA(not f:GetScript("OnMouseDown") and not f:GetScript("OnMouseUp") and f:GetObjectType() ~= "Button",
      "el pin del mapa del juego es un botón (la interfaz de mando lo tomaría por uno)")
    local _, _, _, x, y = f:GetPoint(1)
    local s = f:GetScale() or 1
    REVISA(math.abs(x * s - 250) < 1 and math.abs(y * s + 300) < 1, ("el pin no quedó en 25, 50 del lienzo: %s, %s"):format(tostring(x), tostring(y)))
    f:GetScript("OnEnter")(f)
    FIRE_EVENT("GLOBAL_MOUSE_DOWN", "LeftButton")
    FIRE_EVENT("GLOBAL_MOUSE_UP", "LeftButton")
    f:GetScript("OnLeave")(f)
    REVISA(clics == 1, "el clic sobre el pin no llegó a su onClick")
  end
  Pn.Visible("prueba.mundo", false)
  TIEMPO(1)
  REVISA(Pn._Mundo().usados == 0, "la capa oculta siguió en el mapa del juego")
  Pn.Limpiar("prueba.mundo")
  REVISA(not pidio, "se le pidió un pin o un proveedor al mapa del juego")
  for k in pairs(mapa) do
    if not claves[k] and type(k) == "string" and not k:find("^_") then REVISA(false, "se escribió en el mapa del juego: " .. k) end
  end
  lienzo:Hide()
  mapa:Hide()
  TIEMPO(0.2)
end)

PASO("Mundo y Recolección ya no publican en Alfa.Pins", function()
  if not Pn then return end
  local Mk = Mu.Marcadores
  local m = Mk.Crear({ mapa = 1429, x = 40, y = 60, nombre = "Prueba 149" })
  TIEMPO(1)
  local capa = Pn.Lista("mundo.marcadores")
  local esta = false
  for _, p in ipairs(capa or {}) do if p.amMarcador == m.id then esta = true end end
  REVISA(esta, "el marcador no está en la capa propia mundo.marcadores")
  local P = A.Pins
  local vieja = P and P.GetLayer and P.GetLayer("mundo.marcadores")
  REVISA(not vieja or #vieja == 0, "el marcador siguió publicándose en Alfa.Pins")
  REVISA(Mu.Marcas.CapaDe("mundo.marcadores") == capa, "el mapa de Alfa no lee la capa propia")
  Mk.Borrar(m.id, true)
  REVISA(Mk.TextoCoords(42.04, 30) == "42.0, 30.0" and Mk.TextoCoords(nil, 1) == "\226\128\148", "las coordenadas no se escriben como siempre")
end)

---------------------------------------------------------------------------
-- Niveles de zona desde AlfaDatos
---------------------------------------------------------------------------
local function datosFalsos(info, mundo)
  local ids = {}
  for id in pairs(info) do ids[#ids + 1] = id end
  table.sort(ids)
  return {
    Listo = function() return true end, Cargar = function() return true end,
    Cada = function(_, fn) for _, id in ipairs(ids) do if fn(id) == true then return end end end,
    Info = function(id) return info[id] end,
    Mundo = function(id) return mundo[id] or {} end,
    EnMapa = function(c, wx, wy) return wy, 50, 50 end, -- (el banco: el «oeste» dice el mapa)
    Esquema = function() return 2 end, Cuantos = function() return #ids end,
    Nombre = function() return nil end,
    Mision = function() return nil end, -- (1.5.0: Rutas/Disponible.lua lee misiones de AlfaDatos)
  }
end

local function puntos(n, mapa)
  local out = {}
  for i = 1, n do out[i] = { c = 1, wx = i, wy = mapa, r = 0 } end
  return out
end

PASO("Niveles: el rango de una zona sale de AlfaDatos, del 10 % al 90 %, sin bichitos", function()
  local Nv = Mu.Niveles
  REVISA(Nv and Nv.De and Nv.DeLista and Nv.Calcular, "falta Alfa_Mundo/Niveles.lua")
  if not Nv then return end
  -- Cálculo puro: 100 criaturas de 20 a 29 y 30 bichitos de nivel 1.
  local l = {}
  for n = 20, 29 do l[#l + 1] = { n, 10 } end
  l[#l + 1] = { 1, 30 }
  local lo, hi = Nv.DeLista(l)
  -- (del 10 % al 90 %: de 100 puntos parejos de 20 a 29, el 90 % cae en 28)
  REVISA(lo == 20 and hi == 28, ("el rango no es 20-28 sin los bichitos: %s-%s"):format(tostring(lo), tostring(hi)))
  REVISA(Nv.DeLista({ { 10, 3 } }) == nil, "con 3 puntos inventó un rango")
  -- Con AlfaDatos: zona 1411 normales de 10-14 (y un vendedor de 55, un élite de 40 y un jefe).
  local info = {
    [1] = { rango = 0, banderas = 0, nivelMin = 10, nivelMax = 11 },
    [2] = { rango = 0, banderas = 0, nivelMin = 13, nivelMax = 14 },
    [3] = { rango = 0, banderas = 4, nivelMin = 55, nivelMax = 55 },  -- vende: no cuenta
    [4] = { rango = 1, banderas = 0, nivelMin = 40, nivelMax = 41 },  -- élite: no cuenta
    [5] = { rango = 0, banderas = 0, nivelMin = 1, nivelMax = 1 },    -- bichito (pocos: bajo el 10 %)
  }
  local mundo = { [1] = puntos(20, 1411), [2] = puntos(20, 1411), [3] = puntos(30, 1411), [4] = puntos(30, 1411), [5] = puntos(3, 1411) }
  local D = datosFalsos(info, mundo)
  local mapas = { [1411] = { mapType = 3, parentMapID = 1414 }, [1414] = { mapType = 2, parentMapID = 947 } }
  Nv.Olvidar()
  local mp = C_Map.GetMapInfo
  -- (1.5.0: el cálculo en el juego queda solo para un paquete sin NivelesDatos.lua: se prueba sin la tabla)
  con(Mu, { NIVELES_ZONA = false }, function()
  con(_G, { AlfaDatos = D }, function()
    con(C_Map, { GetMapInfo = function(id) return mapas[id] end }, function()
      -- En combate no se calcula.
      con(_G, { InCombatLockdown = function() return true end }, function()
        Nv.Calcular()
        RUN_TIMERS(3)
        REVISA(not Nv.Listo(), "los niveles se calcularon en combate")
      end)
      FIRE_EVENT("PLAYER_REGEN_ENABLED")
      RUN_TIMERS(5)
      REVISA(Nv.Listo(), "al terminar el combate los niveles no se calcularon")
      local a, b, fuente = Nv.De(1411)
      REVISA(a == 10 and b == 14 and fuente == "alfa", ("Durotar no salió 10-14 de los datos de Alfa: %s-%s (%s)"):format(tostring(a), tostring(b), tostring(fuente)))
      local ga, gb = Mu.Geo.Niveles(1411)
      REVISA(ga == 10 and gb == 14, "el mapa de Alfa (Geo.Niveles) no usa los niveles propios")
      local za, zb = AlfaMundo.NivelesZona(1411)
      REVISA(za == 10 and zb == 14, "AlfaMundo.NivelesZona (para Recolección) no da los propios")
      local sinDatos = Nv.De(1413)
      REVISA(sinDatos ~= 10, "una zona sin criaturas se llevó el rango de otra")
    end)
  end)
  end)
  C_Map.GetMapInfo = mp
  Nv.Olvidar()
end)

---------------------------------------------------------------------------
-- Peligros desde AlfaDatos (rango 2/4)
---------------------------------------------------------------------------
PASO("Peligros: élites y raros de AlfaDatos, sin jefes ni quien ofrece algo", function()
  local Pe = Mu.Peligros
  local info = {
    [11] = { rango = 1, banderas = 0, nivelMin = 22, nivelMax = 23 },  -- élite
    [12] = { rango = 4, banderas = 0, nivelMin = 25, nivelMax = 25 },  -- raro
    [13] = { rango = 2, banderas = 0, nivelMin = 24, nivelMax = 24 },  -- raro élite
    [14] = { rango = 3, banderas = 0, nivelMin = 30, nivelMax = 30 },  -- jefe: no
    [15] = { rango = 1, banderas = 1, nivelMin = 55, nivelMax = 55 },  -- guardia que charla: no
    [16] = { rango = 0, banderas = 0, nivelMin = 40, nivelMax = 40 },  -- normal: no
  }
  local mundo = {}
  for id in pairs(info) do mundo[id] = { { c = 1, wx = 0, wy = 1411, r = 0 } } end
  local D = datosFalsos(info, mundo)
  Pe.Olvidar()
  Mu.Niveles.Olvidar()
  con(_G, { AlfaDatos = D, UnitLevel = function() return 20 end }, function()
    con(C_Map, { GetMapInfo = function(id) return id == 1411 and { mapType = 3 } or nil end }, function()
      con(Mu.Geo, { NivelJugador = function() return 20 end }, function()
        Pe.Indexar()
        RUN_TIMERS(5)
        REVISA(Pe.Listo() and Pe.DeAlfa, "el índice de peligros no se armó con AlfaDatos")
        local vistos = {}
        for _, e in ipairs(Pe.Lista(1411)) do vistos[e.c.id] = e end
        REVISA(vistos[11] and vistos[12] and vistos[13], "faltó un élite, un raro o un raro élite de AlfaDatos")
        REVISA(not vistos[14] and not vistos[15] and not vistos[16], "salió un jefe, un guardia o una criatura normal")
        REVISA(vistos[12] and vistos[12].c.rare and not vistos[12].c.elite and vistos[13] and vistos[13].c.rare and vistos[13].c.elite,
          "el rango 4 no es raro o el 2 no es raro élite")
        local p = Pe.Pines(1411)
        REVISA(#p >= 1 and type(p[1].tooltip) == "function", "la capa de peligros no tiene pines con cuadro")
      end)
    end)
  end)
  Pe.Olvidar()
end)

---------------------------------------------------------------------------
-- Recolección: C50, C55, U26
---------------------------------------------------------------------------
PASO("C50: «Llévame» dice el tiempo a tu velocidad de verdad", function()
  local Ll = Re.Llevar
  REVISA(Ll and Ll.Velocidad and Ll.Viaje, "falta Ll.Velocidad")
  if not (Ll and Ll.Velocidad) then return end
  local V = AlfaViaje
  local z = { distancia = 840 }
  con(V, { Velocidad = function(e) return e == "montado" and 14 or 7 end, EstadoMovimiento = function() return "pie" end }, function()
    local v = Ll.Viaje(z)
    -- 840 yd x 1,25 de rodeo / 7 yd/s = 150 s: unos 3 min a pie.
    REVISA(v and v.texto:find("3 min", 1, true) and not v.texto:find("montado", 1, true), "a pie no salió «unos 3 min»: " .. tostring(v and v.texto))
  end)
  con(V, { Velocidad = function(e) return e == "montado" and 14 or 7 end, EstadoMovimiento = function() return "montado" end }, function()
    local v = Ll.Viaje(z)
    -- 1050 yd / 14 yd/s = 75 s: 1 min montado (la épica de verdad, no 11,2 de fábrica).
    REVISA(v and v.texto:find("1 min", 1, true) and v.texto:find("montado", 1, true), "montado no usó tu montura: " .. tostring(v and v.texto))
  end)
  con(V, { Velocidad = function() return issecretvalue and nil or nil end }, function()
    REVISA(Ll.Velocidad("pie") == 7, "sin velocidad legible no volvió a la de fábrica")
  end)
end)

PASO("C55: tu ritmo por tipo también en objetos por nodo", function()
  local Ll = Re.Llevar
  local R = Re.R
  local P = N.DatosPersonaje(R.ID)
  local antes = P.sesiones
  local mena, hierba = nil, nil
  for _, gr in ipairs(Re.GRUPOS) do
    if gr.tipo == "mineria" and gr.item and not mena then mena = gr.item end
    if gr.tipo == "hierbas" and gr.item and not hierba then hierba = gr.item end
  end
  REVISA(mena and hierba, "no hay una mena y una hierba en los grupos")
  -- Una sesión mezclada: 20 vetas (60 menas) y 20 hierbas (20 hierbas).
  P.sesiones = { { inicio = 0, fin = 4000, total = 40, activo = 1200, tipos = { mineria = 20, hierbas = 20 },
    nodosTipos = { mineria = 20, hierbas = 20 }, activoTipos = { mineria = 600, hierbas = 600 },
    objetos = { [mena] = 60, [hierba] = 20 } } }
  local _, porTodo = Ll.Ritmo()
  local _, porHierba = Ll.Ritmo("hierbas")
  local _, porMena = Ll.Ritmo("mineria")
  REVISA(porTodo and math.abs(porTodo - 2) < 1e-6, "sin tipo, los objetos por nodo no son 80/40 = 2: " .. tostring(porTodo))
  REVISA(porHierba and math.abs(porHierba - 1) < 1e-6, "las hierbas no dan 1 por nodo (salió el de todo junto): " .. tostring(porHierba))
  REVISA(porMena and math.abs(porMena - 3) < 1e-6, "las vetas no dan 3 por nodo: " .. tostring(porMena))
  P.sesiones = antes
end)

PASO("U26: Recolección en combate no se pierde el clic", function()
  local Su = Re.Subir
  local llamadas = 0
  impresos = {}
  con(Su, { Mejor = function() llamadas = llamadas + 1 return nil, "nada" end }, function()
    con(_G, { InCombatLockdown = function() return true end }, function()
      local ok, por = Su.Llevar("mineria")
      REVISA(not ok and por == "combate", "en combate no dijo que espera")
    end)
    REVISA(dijo("Te llevo en cuanto termine la pelea."), "en combate no dijo «Te llevo en cuanto termine la pelea.»")
    REVISA(llamadas == 0, "en combate buscó la zona de todos modos")
    FIRE_EVENT("PLAYER_REGEN_ENABLED")
    RUN_TIMERS(3)
    REVISA(llamadas == 1, "al terminar la pelea no lo hizo")
  end)
end)

---------------------------------------------------------------------------
-- O59: Rastro
---------------------------------------------------------------------------
PASO("O59: el rastro guarda yardas enteras y ralea en una pasada (igual que antes)", function()
  local Ra = Mu.Rastro
  REVISA(Ra and Ra.Ralear, "falta Ra.Ralear")
  if not (Ra and Ra.Ralear) then return end
  local Cl = N.Cliente
  Ra.Olvidar()
  con(Cl, { PosicionJugador = function() return 1, 100.37, 200.81 end }, function() Ra.Anotar() end)
  local r = N.DatosPersonaje("mundo").rastro
  REVISA(r and r.x[1] == 100 and r.y[1] == 201, ("no guardó yardas enteras: %s, %s"):format(tostring(r and r.x[1]), tostring(r and r.y[1])))
  -- Lo mismo que el table.remove de antes, con 1801 puntos.
  local function hacer(n) local t = { c = {}, x = {}, y = {} } for i = 1, n do t.c[i], t.x[i], t.y[i] = 1, i, -i end return t end
  local viejo, nuevo = hacer(1801), hacer(1801)
  for i = 900, 2, -2 do table.remove(viejo.c, i) table.remove(viejo.x, i) table.remove(viejo.y, i) end
  Ra.Ralear(nuevo, 900)
  local igual = #viejo.x == #nuevo.x
  for i = 1, #viejo.x do if viejo.x[i] ~= nuevo.x[i] or viejo.y[i] ~= nuevo.y[i] then igual = false break end end
  REVISA(igual, ("ralear no dejó lo mismo que antes: %d contra %d"):format(#nuevo.x, #viejo.x))
  Ra.Olvidar()
end)

---------------------------------------------------------------------------
-- Vuelos: el nombre y la ranura, del juego
---------------------------------------------------------------------------
PASO("Vuelos: la ranura del mapa de vuelo y el nombre del nodo salen del juego", function()
  local Tr, Ds = Mu.Trayecto, Mu.Descubrir
  REVISA(Tr.Ranura and Ds.NombreVuelo, "falta Trayecto.Ranura o Descubrir.NombreVuelo")
  if not (Tr.Ranura and Ds.NombreVuelo) then return end
  local tm = rawget(_G, "C_TaxiMap") or {}
  con(_G, { GetTaxiMapID = function() return 1414 end, C_TaxiMap = tm }, function()
    con(tm, { GetAllTaxiNodes = function() return { { slotIndex = 2, nodeID = 23, name = "Orgrimmar, Durotar" } } end }, function()
      local id, nombre = Tr.Ranura(2)
      REVISA(id == 23 and nombre == "Orgrimmar, Durotar", "la ranura 2 no dio su nodo y su nombre")
    end)
  end)
  con(AlfaViaje, { Nodo = function(id) return id == 23 and { id = 23, nombre = "Orgrimmar, Durotar" } or nil end }, function()
    REVISA(Ds.NombreVuelo({ id = 23 }) == "Orgrimmar, Durotar", "el nombre del vuelo no salió de N.Viaje.Nodo")
    REVISA(Ds.NombreVuelo({ id = 99 }) ~= nil, "un vuelo sin nombre se quedó sin nada que decir")
  end)
  local arte = { 256, 256, { 100, 100, 0, 0 }, { 50, 60, 10, 20 } }
  local faltan = Ds.NoExploradas(arte, { { textureWidth = 100, textureHeight = 100, offsetX = 0, offsetY = 0 } })
  REVISA(#faltan == 1 and faltan[1][1] == 50, "los rincones por descubrir no salen de comparar con lo explorado")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

N.Imprimir = imprimir
PRUEBA_FIN()
