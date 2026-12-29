-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.9 (9): dónde dejar la piedra de hogar, solo si ahorra 5 minutos o más.
--
-- Medido con 36 tramos de verdad del nivel 34 al 51: mudar la piedra ahorra 5 minutos o más en 15 (a pie) y nadie lo decía.
-- El caso: la guía a/humano/5 en el tramo 42-45, con la piedra en Costasur, al llegar al posadero de ese tramo.
--   D1  en el pueblo, una línea con los minutos y su botón; los minutos son los de la cuenta, con la recarga
--   D2  el botón pone la flecha en el posadero; al dejarla ahí, la línea se va sola
--   D3  lejos del pueblo, en la pelea, sin saber dónde está la piedra o si ahorra menos de 5 minutos, nada
--   D4  si la guía ya la deja en el tramo no se repite; ni en zona de más nivel que el suyo
--   D5  con la piedra recargándose casi una hora, ahorra menos
dofile("tools/banco/ruta170.lua")
R170.nivel = 43
R170.Poner({})
PRUEBA_AREA("1.9.9 posada")
local N = R170.Entrar()
local T, Ru = R170, R170.Ru
local V, G, P, Ln = N.Viaje, Ru.Guia, Ru.GuiaP, Ru.Lineas
V._p.sincrono = true
dofile("tools/banco/recuadro170.lua")
local Ps = Ru.Posada
if not REVISA(Ps, "nadie dice dónde conviene dejar la piedra") then PRUEBA_FIN() return end
local fmt = string.format
local COSTASUR = { c = 0, wx = -858, wy = -569, nombre = "Costasur" }
local piedra = COSTASUR
V.Posada = function() return piedra end
local recarga = 0
C_Container.GetItemCooldown = function() if recarga > 0 then return NOW, recarga, 1 end return 0, 0, 1 end
for _, k in ipairs({ 2,4,5,6,7,8,12,14,16,19,26,27,28,32,37,64,80 }) do V._p.Conocidos()[k] = true end

local function mira()
  Ps.Olvidar() Ln.OlvidarCerradas()
  Ps.Mirar() RUN_TIMERS(3) T.Correr() RUN_TIMERS(3) T.Correr()
  local d = Ln.Hay("piedra") and Ln.Elegir({ live = true }) or nil
  return d and d.titulo:find("piedra de hogar", 1, true) and d or nil
end

-- El tramo y su posadero, por la guía
local GUIA, tramo, posadero = "a/humano/5", nil, nil
G.Abrir(GUIA) RUN_TIMERS(3)
for n, t in ipairs(Ru.Tramos.De(GUIA) or {}) do if t.desde == 42 then tramo = t Ru.Tramos.Empezar(GUIA, n) end end
T.Correr()
local function llega(p) T.Ir(p.map, p.x / 100, p.y / 100) P.Pedir(true) P.Evaluar() end
PASO("se sabe el tramo y hay un posadero en él", function()
  if not REVISA(tramo, "no está el tramo 42-45") then return end
  local mejor
  local lista
  Ru.Tareas.Lanzar("p", function(c) return Ru.CercaBuscar.Lugares("innkeeper", nil, nil, c) end, function(l) lista = l end)
  T.Correr()
  local vistos = {}
  local pasos = P.Pasos(GUIA)
  for i = tramo.ini, tramo.fin do for _, o in ipairs(pasos[i].objetivos) do
    local x = o.mision and P.Lugar(o)
    if x and x.c then
      for _, p in ipairs(lista) do
        local c, wx, wy = N.Cliente.MapaAMundo(p.map, p.x, p.y)
        if c == x.c and not vistos[p.id] and (wx - x.wx) ^ 2 + (wy - x.wy) ^ 2 < 200 ^ 2 then vistos[p.id] = true vistos[#vistos + 1] = p end
      end
    end
  end end
  for _, p in ipairs(vistos) do
    llega(p)
    local d = mira()
    print(fmt("  posadero %d en el mapa %d: %s", p.id, p.map, d and d.titulo or "nada"))
    if d and not posadero then posadero = p end
  end
  REVISA(posadero, "en ningún pueblo del tramo lo dice")
end)
if not posadero then PRUEBA_FIN() return end

local sin
PASO("D1: una línea con sus minutos, y son los de la cuenta", function()
  llega(posadero)
  local d = mira()
  if not REVISA(d, "no lo dice") then return end
  local min = tonumber(d.titulo:match("(%d+) min"))
  Ru.Tareas.Lanzar("p", function(c) return Ps.Ahorro({ id = posadero.id, c = posadero.c or select(1, N.Cliente.MapaAMundo(posadero.map, posadero.x, posadero.y)),
    wx = select(2, N.Cliente.MapaAMundo(posadero.map, posadero.x, posadero.y)), wy = select(3, N.Cliente.MapaAMundo(posadero.map, posadero.x, posadero.y)) }, c) end, function(s) sin = s end)
  T.Correr()
  REVISA(sin and sin >= 300 and math.abs(sin / 60 - min) <= 1, fmt("dice %s min y la cuenta da %s s", tostring(min), tostring(sin)))
  R170C.pintar()
  REVISA(R170C.dice("Deja aquí tu piedra de hogar"), "no se ve en el recuadro: " .. R170C.lineas())
  R170C.sano("la piedra")
end)

PASO("D2: el botón lleva al posadero y al dejarla se va", function()
  local d = mira()
  d.uno[2]() -- (está a unos pasos: se mira antes de que la flecha llegue)
  local c, wx, wy = N.Cliente.MapaAMundo(posadero.map, posadero.x, posadero.y)
  local dc, dx, dy = V.MundoDestino()
  REVISA(dc == c and dx and math.abs(dx - wx) + math.abs(dy - wy) < 10, "la flecha no va al posadero")
  piedra = { c = c, wx = wx, wy = wy, nombre = "Aquí" }
  FIRE_EVENT("HEARTHSTONE_BOUND") RUN_TIMERS(4) T.Correr()
  REVISA(not Ln.Hay("piedra"), "ya la dejó ahí y la línea sigue")
  REVISA(not mira(), "ya la tiene ahí y se la vuelve a pedir")
  piedra = COSTASUR
end)

PASO("D3: cuando no toca, nada", function()
  T.Ir(1417, 0.506, 0.450) P.Pedir(true) P.Evaluar()
  REVISA(not mira(), "lejos de un pueblo lo dice")
  llega(posadero)
  local antes = InCombatLockdown
  InCombatLockdown = function() return true end
  REVISA(not mira(), "en la pelea lo dice")
  InCombatLockdown = antes
  piedra = nil
  REVISA(not mira(), "sin saber dónde está la piedra da un número")
  piedra = COSTASUR
  Ps.MIN = (sin or 300) + 60
  REVISA(not mira(), "ahorra menos del mínimo y lo dice")
  Ps.MIN = 300
  REVISA(mira(), "ya no lo dice cuando sí toca")
end)

PASO("D4: ni si la guía ya la deja, ni en zona de más nivel", function()
  local paso = P.Pasos(GUIA)[tramo.fin]
  local o = { tipo = "piedra", fijar = true }
  table.insert(paso.objetivos, o)
  REVISA(not mira(), "la guía ya la deja en este tramo y lo repite")
  table.remove(paso.objetivos)
  R170.nivel = 20
  REVISA(not mira(), "lo dice a nivel 20 en una zona de más nivel")
  R170.nivel = 43
end)

PASO("D5: con la piedra recargándose ahorra menos, o igual si aún no la necesita", function()
  local function ahorro()
    local s
    local c, wx, wy = N.Cliente.MapaAMundo(posadero.map, posadero.x, posadero.y)
    Ru.Tareas.Lanzar("p", function(ce) return Ps.Ahorro({ id = posadero.id, c = c, wx = wx, wy = wy }, ce) end, function(x) s = x end)
    T.Correr()
    return s
  end
  local a = ahorro()
  recarga = 90000
  local b = ahorro()
  recarga = 0
  print(fmt("MEDIDA ahorro lista: %s s; recargándose: %s s", tostring(a), tostring(b)))
  REVISA(a and b and b == 0, "sin piedra en todo el tramo sigue prometiendo minutos")
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
