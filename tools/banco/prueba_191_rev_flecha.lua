-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.1 (revisión antes de instalar), la flecha: tres arreglos, cada uno con lo que veía el jugador.
--   1) Cae dos veces en el mismo lugar (o toca «Llévame por otro lado») mientras la flecha todavía busca su camino: Alfa suelta
--      esa búsqueda (V.SoltarTodos) y nadie la volvía a pedir: la flecha se quedaba en «buscando el camino…», derecho al cerro.
--   2) Rodear una zona o un lugar donde caes no aleja nada: lo que mide el plan (V.MedirCaminatas) debe seguir igual.
--   3) Con tu paso de verdad (P.Cumple) al doble o a 2,5 veces, el plan y la flecha dicen los mismos segundos.
-- Falla en los cuatro primeros con el código de antes de la revisión.
PRUEBA_AREA("1.9.1 revisión: flecha")
local format, abs, sqrt = string.format, math.abs, math.sqrt
JUGADOR({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = 38, vuelos = {} })
local cam = CAMINANTE({ c = 0, wx = -9460, wy = 60, fps = 30, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local V = N.Viaje
local P = V._p
local Ra = NS_OF("Alfa_Mundo").Rastro
RELOJ_CONTADO(0.01) -- (las mismas celdas por cuadro en cualquier PC)

local function sinRodeos()
  N.DatosPersonaje("mundo").caidasSemana = nil
  V.RodearLugares({}) V.RodearZona(0, nil)
end
local function caer(x, y)
  FIEL_POSICION(0, x, y)
  FIRE_EVENT("PLAYER_DEAD") FIRE_EVENT("PLAYER_ALIVE") FIRE_EVENT("PLAYER_UNGHOST")
end
-- Pone un destino lejano y para en cuanto la flecha busca, sin camino todavía -> true si de veras está buscando
local function aMedias(x, y, tx, ty, nombre)
  sinRodeos()
  V.OlvidarCaminos()
  cam:Poner(0, x, y, true)
  cam:Destino({ c = 0, wx = tx, wy = ty, nombre = nombre })
  for _ = 1, 60 do
    local S = V.Seguimiento()
    if S.busca and S.camino == nil and S.busca.r.trabajo then return true end
    cam:Andar(1 / 30, "quieto")
  end
  return false
end
local function revisaCamino(que)
  cam:Andar(20, "quieto")
  local g = V.CaminoFlecha()
  print(format("   %s: %s, %s, %d puntos", que, tostring(g and g.fuente), tostring(g and g.estado), g and #g.pts / 2 or 0))
  REVISA(g and g.fuente == "senderos", format("%s: 20 s después la flecha sigue sin camino (%s, «%s»)", que, tostring(g and g.fuente), tostring(g and g.estado)))
end

PASO("1: caes por segunda vez mientras busca: la flecha acaba con su camino", function()
  if not REVISA(aMedias(-9460, 60, -10400, 1000, "Colina"), "la escena no alcanzó a la flecha buscando") then return end
  local r = V.Seguimiento().busca.r
  caer(-9460, 60) caer(-9460, 60)
  REVISA(r.soltado, "la escena no soltó la búsqueda (las dos caídas no se rodean)")
  cam:Poner(0, -9460, 60)
  revisaCamino("tras caer")
end)
PASO("1: «Llévame por otro lado» mientras busca: igual", function()
  if not REVISA(aMedias(-9460, 60, -10250, 1300, "Granja"), "la escena no alcanzó a la flecha buscando") then return end
  local r = V.Seguimiento().busca.r
  V.RodearZona(0, { [V.BloqueDe(-9850, 680)] = true })
  REVISA(r.soltado, "la escena no soltó la búsqueda")
  revisaCamino("tras el botón")
end)

-- Lo que se camina de varios lugares a (x, y), medido en el fondo como lo pide el plan
local LUGARES = { { -9460, 60 }, { -9900, 500 }, { -10150, 700 }, { -10350, 880 } }
local FIN = { -10400, 1000 }
local function medir()
  V.OlvidarCaminos()
  local listo
  local l = { finos = true }
  for i, p in ipairs(LUGARES) do l[i] = { p[1], p[2] } end
  V.MedirCaminatas(0, FIN[1], FIN[2], l, function(_, _, _, bien) listo = bien end)
  for _ = 1, 600 do if listo ~= nil then break end TIEMPO(0.1) end
  local out = {}
  for i, p in ipairs(LUGARES) do
    local yd, exacto = V.CostoCaminar(0, p[1], p[2], FIN[1], FIN[2])
    out[i] = exacto and yd or false
  end
  return out, listo
end
local function compara(que, a, b)
  local peor = 0
  for i = 1, #LUGARES do
    print(format("   %s, lugar %d: %s yd, antes %s", que, i, tostring(b[i]), tostring(a[i])))
    if REVISA(a[i] and b[i], "sin medida del lugar " .. i) then peor = math.max(peor, abs(b[i] - a[i])) end
  end
  REVISA(peor < 1, format("%s: el plan cree que el mismo lugar quedó %.0f yd más lejos", que, peor))
end
PASO("2: rodear no alarga lo que mide el plan", function()
  sinRodeos()
  local antes = medir()
  -- (la zona: todo lo que hay alrededor de la llegada, menos su bloque)
  local b, suyo = {}, V.BloqueDe(FIN[1], FIN[2])
  for x = -400, 400, 60 do for y = -400, 400, 60 do b[V.BloqueDe(FIN[1] + x, FIN[2] + y)] = true end end
  b[suyo] = nil
  V.RodearZona(0, b)
  compara("con una zona a rodear", antes, (medir()))
  V.RodearZona(0, nil)
  -- (caes dos veces junto a quien vas a ver)
  caer(FIN[1], FIN[2]) caer(FIN[1], FIN[2])
  REVISA(P.Senderos.Estorbo(0) ~= nil, "la escena no dejó un lugar a rodear")
  compara("cayendo ahí dos veces", antes, (medir()))
  sinRodeos()
end)

PASO("3: el plan y la flecha cuentan el mismo paso, a 2 y a 2,5 veces", function()
  sinRodeos()
  cam:Poner(0, -9460, 60, true)
  cam:Andar(1, "quieto")
  local meta = { c = 0, wx = -9900, wy = 500 }
  for _, f in ipairs({ 1, 2, 2.5 }) do
    local l = {}
    for i = 1, 3 do l[i] = format("pie,100,100,%d", f * 100) end
    P.Personaje().cumple = l
    REVISA(abs(P.Cumple.Factor() - f) < 0.01, "la escena no puso el factor " .. f)
    P.Olvidar()
    local t = V.Ruta(nil, meta, { real = true, piedra = false })
    local leg = t and #t == 1 and t[1].tipo == "pie" and t[1]
    if REVISA(leg, "el plan no fue una caminata") then
      local dice = V.Segundos(leg.yardas)
      print(format("   factor %.1f: %d yd, el plan %d s, la flecha %.0f s", f, leg.yardas, leg.segundos, dice))
      REVISA(abs(leg.segundos - dice) <= 1.5, format("a %.1f veces tu paso el plan dice %d s y la flecha %.0f s", f, leg.segundos, dice))
    end
  end
  P.Personaje().cumple = nil
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(2) RATON_LIMPIO("al final") end)
PRUEBA_FIN("1.9.1 rev flecha")
