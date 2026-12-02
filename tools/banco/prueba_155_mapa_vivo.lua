-- Prueba de la 1.5.5 (equipo A, pedido de Toxic): el mapa de Alfa sigue la ruta en vivo.
--
-- Toxic, dentro de Ventormenta (Casco Antiguo) con el mapa de Alfa en Bosque de Elwynn:
--   a) la línea de la ruta empezaba en la entrada de la ciudad y no donde estaba él (lejos
--      del camino dibujado, la línea salía del principio del camino, no de ti);
--   b) la flecha decía 2494 yd y la ficha del mapa 2350 yd (cada una con su cuenta).
-- Ahora: la línea sale de tu marca (la misma que dibuja el mapa, aunque tu lugar en el
-- mundo diga otra cosa, como dentro de una ciudad con mapa propio), sigue a tu marca en cada
-- cuadro y se recorta al moverte; la ruta se rearma cuando la flecha rehace su camino; y la
-- ficha dice la distancia de la flecha (su última muestra) con el tiempo como ella.
-- Con el código de antes falla en los pasos 1, 2, 3, 4 y 5.
PRUEBA_AREA("1.5.5 mapa en vivo")
Alfa.Hidden = function() return false end
PRUEBA_ENTRAR()
if AlfaBienvenida and AlfaBienvenida.Pendiente then AlfaBienvenida.Pendiente = function() return false end end
local N = AlfaNucleo
local Cl = N.Cliente
local Mu = NS_OF("Alfa_Mundo")
local V, Tr, Mc, Geo = Mu.Ventana, Mu.Trayecto, Mu.Marcas, Mu.Geo
local VJ = AlfaViaje

-- Un mundo en yardas para el banco (como prueba_121): Kalimdor, continente 1, norte arriba.
local MUNDO = { 1, 12000, 6000, -24000, -16000 }
local antesMapa = rawget(Cl, "MapaAMundo")
rawset(Cl, "MapaAMundo", function(mapa, x, y, f)
  if mapa == 1414 and f == nil then return MUNDO[1], MUNDO[2] + (y / 100) * MUNDO[4], MUNDO[3] + (x / 100) * MUNDO[5] end
  return antesMapa(mapa, x, y, f)
end)
local function enKalimdor(x, y) local c, wx, wy = Cl.MapaAMundo(1414, x, y) return { c, wx, wy } end

-- Tú: tu lugar en el mundo (lo que usa la flecha) y tu marca en el mapa (Geo.Jugador, tu mapa de
-- ahora). Dentro de una ciudad con mapa propio, los dos no tienen por qué caer igual.
local yo = enKalimdor(60, 52)
local marca = { 60.4, 52.4 }
rawset(Cl, "PosicionJugador", function() return yo[1], yo[2], yo[3] end)
local antesJugador = rawget(Geo, "Jugador")
rawset(Geo, "Jugador", function()
  local u, v = Geo.DeMapa(1414, marca[1], marca[2])
  if not u then return nil end
  return u, v, 1414, marca[1], marca[2]
end)

-- La ruta: el camino de la flecha empieza lejos de ti (como en la puerta de la ciudad).
local META = enKalimdor(64, 40)
local function puntos(lista)
  local t = { lista[1][1] }
  for _, p in ipairs(lista) do t[#t + 1] = p[2] t[#t + 1] = p[3] end
  return t
end
local camino = { enKalimdor(62, 50), enKalimdor(63, 46), META }
local TRAZOS = { { kind = "walk", puntos = puntos(camino), actual = true } }
local real = { DestinoActual = VJ.DestinoActual, MundoDestino = VJ.MundoDestino, Trazos = VJ.Trazos, Seguimiento = VJ.Seguimiento }
local seguimiento = { version = 15501, Active = function() return false end }
VJ.DestinoActual = function() return { label = "Hermano de prueba" } end
VJ.MundoDestino = function() return META[1], META[2], META[3] end
VJ.Trazos = function() return TRAZOS end
VJ.Seguimiento = function() return seguimiento end
N.PonerAjuste("nav.routeLines", true)
N.PonerAjuste("nav.lineStyle", "line")
Tr.Cambio()

local vista
local function cuadros(n)
  for _ = 1, n do
    NOW = NOW + 0.03
    FIRE(vista, "OnUpdate", 0.03)
  end
end

V.Abrir(1414)
vista = _G.AlfaMundoMapa and _G.AlfaMundoMapa.Vista
REVISA(vista, "no se abrió el mapa de Alfa")
if not vista then PRUEBA_FIN() return end
cuadros(10)
V.VerCamino()
cuadros(40)

local function salida()
  local s = Tr.Trazos(1)
  if not (s and s.n > 0) then return nil end
  return s.x1[1], s.y1[1], s
end
local function laMarca()
  local y = Mc.Yo()
  if not (y and y:IsShown()) then return nil end
  return y.amX, y.amY
end
local function cerca(ax, ay, bx, by, tol) return ax and bx and math.abs(ax - bx) <= (tol or 1.5) and math.abs(ay - by) <= (tol or 1.5) end

PASO("1: lejos del camino, la línea sale de tu marca (no del principio del camino)", function()
  local x, y = salida()
  local mx, my = laMarca()
  REVISA(x, "la ruta no se dibujó en el mapa de Alfa")
  REVISA(mx, "tu marca no está en el mapa")
  if not (x and mx) then return end
  local px, py = Tr.AVista(camino[1][1], camino[1][2], camino[1][3])
  REVISA(cerca(x, y, mx, my), ("la línea empieza en (%.1f, %.1f) y tu marca está en (%.1f, %.1f) (el principio del camino: %.1f, %.1f)")
    :format(x, y, mx, my, px or -1, py or -1))
end)

PASO("2: al moverte, la línea se recorta desde donde estás", function()
  yo = enKalimdor(61, 51)
  marca[1], marca[2] = 61.4, 51.4
  cuadros(5)
  local x, y = salida()
  local mx, my = laMarca()
  REVISA(cerca(x, y, mx, my), ("te moviste y la línea no te siguió: empieza en (%.1f, %.1f), tu marca en (%.1f, %.1f)")
    :format(x or -1, y or -1, mx or -1, my or -1))
end)

PASO("3: el pedazo que sale de ti va con tu marca en cada cuadro", function()
  -- Un pasito (menos de lo que rehace la ruta): tu marca se mueve en el cuadro; la línea, con ella.
  marca[1] = marca[1] + 0.02
  cuadros(2)
  local x, y = salida()
  local mx, my = laMarca()
  REVISA(cerca(x, y, mx, my, 0.5), ("tu marca se movió y la línea se quedó atrás: (%.2f, %.2f) contra (%.2f, %.2f)")
    :format(x or -1, y or -1, mx or -1, my or -1))
end)

PASO("4: la ficha dice la misma distancia que la flecha", function()
  local dist = 2494
  CON(VJ, { Muestra = function() return "travel", dist, 0, 0, 0, true end }, function()
    cuadros(4) -- (el mapa se entera de la flecha)
    VJ.Muestra() -- la flecha toma su muestra
    cuadros(4)
    local ficha = Tr.Ficha()
    local datos = ficha and ficha:IsShown() and ficha.Datos:GetText() or ""
    local quiere = VJ.Distancia(dist)
    REVISA(datos:find(quiere, 1, true), "la flecha dice " .. quiere .. " y la ficha del mapa dice: " .. datos)
    REVISA(datos:find("~", 1, true), "la ficha no dice el tiempo: " .. datos)
    -- Te mueves y la flecha dice otra cosa: la ficha también.
    dist = 2350
    VJ.Muestra()
    cuadros(4)
    datos = ficha and ficha.Datos:GetText() or ""
    quiere = VJ.Distancia(dist)
    REVISA(datos:find(quiere, 1, true), "la flecha cambió a " .. quiere .. " y la ficha se quedó en: " .. datos)
  end)
end)

PASO("5: cuando la flecha rehace su camino, el mapa dibuja el nuevo", function()
  -- El mismo número de puntos, la misma versión de la ruta: otro camino (salió de otro lado).
  camino = { enKalimdor(61.2, 50.8), enKalimdor(62.5, 47), META }
  TRAZOS[1].puntos = puntos(camino)
  NOW = NOW + 2.5
  cuadros(6)
  local c1 = Tr.Caminos()[1]
  REVISA(c1 and math.abs(c1.x[1] - camino[1][2]) < 1 and math.abs(c1.y[1] - camino[1][3]) < 1,
    "la flecha rehízo su camino y el mapa sigue con el viejo")
end)

rawset(Geo, "Jugador", antesJugador)
for k, f in pairs(real) do VJ[k] = f end
-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
