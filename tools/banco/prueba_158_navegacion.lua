-- banco: BANCO_FIEL=1
-- Prueba de la 1.5.8 (integración): la flecha y el plan dicen lo mismo.
--
-- Toxic, en el Marjal, a Dirge Hojágil: la flecha decía «4395 yd · 10 min a pie» (la recta × 1,25) y el camino
-- de verdad era de más de 5 000 yd. Los equipos dejaron las dos puntas (docs/notas-1.5.8/planificador.md,
-- contrato): el plan sabe contar caminatas medidas y la flecha sabe su camino; faltaba unirlas:
--   1. La caminata que la flecha ya tiene por el mapa a pie se le dice al plan (V.AnotarCaminata, en
--      Seguir.lua): el plan cuenta esas yardas para esa caminata («medido»), no la tabla ni la recta.
--   2. Mientras la flecha busca (va derecho), su tiempo es el de la caminata del plan (V.Caminata), no la
--      recta × 1,25.
--   3. Cuando la flecha cambia de camino, el minimapa lo dibuja en ese mismo cuadro (LineaJuego.lua).
-- (Era la plantilla vacía de tools/nueva_version.py: ahora prueba lo que unió la integración.)
-- Falla con la 1.5.7: no hay V.AnotarCaminata, V.Caminata ni V.CaminoFlecha.
PRUEBA_AREA("1.5.8 navegacion")
local format, abs = string.format, math.abs

-- (un humano de la Alianza sin vuelos: de Theramore a Dirge es caminar)
JUGADOR({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = 35, vuelos = {} })
local THERAMORE = { c = 1, wx = -3825.4, wy = -4516.6 }     -- el maestro de vuelo de Theramore
local DIRGE = { c = 1, wx = -7167.6, wy = -3848.15, nombre = "Dirge Hojágil" }
local cam = CAMINANTE({ c = THERAMORE.c, wx = THERAMORE.wx, wy = THERAMORE.wy, fps = 30, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local V = N.Viaje
local VP = V and V._p
REVISA(V and V.AnotarCaminata and V.Caminata and V.CaminoFlecha, "faltan V.AnotarCaminata, V.Caminata o V.CaminoFlecha (la 1.5.7)")
if not (V and V.AnotarCaminata and V.Caminata and V.CaminoFlecha) then PRUEBA_FIN("1.5.8 navegacion") return end
if VP.Anclas then VP.Anclas(true) end -- (las caminatas medidas, de una vez: en el juego van en pedazos)

local function describir(r)
  local l = {}
  for _, t in ipairs(r or {}) do
    l[#l + 1] = format("%s %ds%s", tostring(t.tipo), t.segundos or -1, t.tipo == "pie" and format(" %dyd(%s)", t.yardas or -1, tostring(t.medida)) or "")
  end
  return table.concat(l, " | ")
end

PASO("1. la caminata de la flecha va al plan (V.AnotarCaminata)", function()
  if VP.OlvidarCaminatas then VP.OlvidarCaminatas() end
  OLVIDAR_CAMINOS()
  cam:Poner(THERAMORE.c, THERAMORE.wx, THERAMORE.wy, true)
  RUN_TIMERS(5)
  -- (antes de que la flecha tenga camino: el plan cuenta su tabla o la recta)
  local antes = V.Ruta(THERAMORE, DIRGE, { faccion = 1 })
  local pa = antes and antes[#antes]
  print("PRUEBA: antes del camino de la flecha: " .. describir(antes))
  REVISA(pa and pa.tipo == "pie" and pa.medida ~= "medido", "antes de que la flecha tuviera camino, el plan ya decía «medido»: " .. describir(antes))
  cam:Destino(DIRGE)
  cam:Andar(10, "quieto")
  local fc = FLECHA_CAMINO()
  REVISA(fc and fc.fuente == "senderos", "a los 10 s la flecha no tiene el camino fino: " .. tostring(fc and fc.fuente))
  if not (fc and fc.fuente == "senderos") then return end
  local largo = LARGO(fc.pts)
  -- desde donde salió la caminata de la flecha (aquí: Theramore), el plan cuenta lo que ella mide
  local r = V.Ruta(THERAMORE, DIRGE, { faccion = 1 })
  local pie = r and r[#r]
  print(format("PRUEBA: con el camino de la flecha (%.0f yd): %s", largo, describir(r)))
  REVISA(pie and pie.tipo == "pie" and pie.medida == "medido",
    "el plan no tomó lo que mide la flecha (V.AnotarCaminata): " .. describir(r))
  REVISA(pie and pie.yardas and abs(pie.yardas - largo) <= math.max(25, largo * 0.02),
    format("el plan cuenta %s yd y el camino de la flecha mide %.0f yd", tostring(pie and pie.yardas), largo))
  REVISA(pie and V.Segundos and abs(V.Segundos(pie.yardas) - pie.segundos) <= 2,
    "el tiempo del plan no es el de la cuenta de todo Alfa (V.Segundos) para esas yardas")
end)

PASO("2. mientras la flecha busca, su tiempo es el de la caminata del plan", function()
  OLVIDAR_CAMINOS()
  cam:Poner(THERAMORE.c, THERAMORE.wx, THERAMORE.wy, true)
  RUN_TIMERS(5)
  -- (el mapa a pie que no contesta: la flecha se queda buscando, derecho)
  local buscando = function(c, x1, y1, x2, y2, op)
    if type(op) == "table" and op.leer then return nil, "sinCache" end
    return { estado = "buscando", version = 1, c = c, tx = x2, ty = y2, desde = { x = x1, y = y1 } }
  end
  CON(V, { PedirCamino = buscando }, function()
    cam:Destino(DIRGE)
    cam:Andar(3, "quieto")
    local g = V.CaminoFlecha()
    REVISA(g and g.fuente == "recta" and g.estado == "buscando", "la flecha no está buscando: " .. tostring(g and g.estado))
    local est, yd, medido, seg = V.UltimaMuestra()
    local plan, como = V.Caminata(nil, DIRGE)
    local recta = RECTA(THERAMORE, DIRGE)
    local vel = V.Velocidad()
    print(format("PRUEBA: buscando: la flecha dice %s yd y %s s; la caminata del plan %s yd (%s); la recta %.0f yd × 1,25 = %.0f s",
      tostring(yd and math.floor(yd)), tostring(seg and math.floor(seg)), tostring(plan and math.floor(plan)), tostring(como),
      recta, recta * (V.RODEO or 1.25) / vel))
    REVISA(est == "travel" and not medido, "mientras busca, la muestra no es «derecho» (sin camino medido)")
    REVISA(plan and como ~= "recta", "el plan no sabe la caminata de Theramore a Dirge (sale la recta): " .. tostring(como))
    if not (plan and seg) then return end
    REVISA(abs(seg - plan / vel) <= 3,
      format("mientras busca, la flecha dice %.0f s y la caminata del plan son %.0f s", seg, plan / vel))
    REVISA(abs(plan - recta * (V.RODEO or 1.25)) < 100 or abs(seg - recta * (V.RODEO or 1.25) / vel) > 10,
      "mientras busca, la flecha sigue contando la recta × 1,25")
  end)
end)

-- 3. El minimapa cambia de camino en el MISMO cuadro que la flecha. Lj.Redibujar solo despertaba a su motor, que
--    dibuja cada 1/15 s: en ese rato la flecha seguía el camino nuevo y el minimapa el de antes (medido: 7 de 14
--    cambios de camino; prueba_158_barco lo veía a veces, 1 de 30 muestras).
PASO("3. el minimapa dibuja el camino nuevo en el mismo cuadro que la flecha", function()
  local cambios, malos, notas = 0, 0, {}
  for _ = 1, 2 do
    OLVIDAR_CAMINOS()
    RUN_TIMERS(125)
    cam:Poner(THERAMORE.c, THERAMORE.wx, THERAMORE.wy, true)
    cam:Destino(DIRGE)
    local ver
    cam:Andar(8, "quieto", { alCuadro = function(c)
      local fc = FLECHA_CAMINO()
      local v = fc and fc.version
      if v == ver then return end
      ver = v
      cambios = cambios + 1
      local e, det = COMPARAR_MINIMAPA(fc, c.x, c.y, { wx = DIRGE.wx, wy = DIRGE.wy })
      if e == "otra" or e == "nada" then
        malos = malos + 1
        if #notas < 3 then notas[#notas + 1] = format("t=%.2f %s: %s", c.t, tostring(fc and fc.fuente), tostring(det)) end
      end
    end })
  end
  print(format("PRUEBA: %d cambios de camino; el minimapa distinto en ese cuadro: %d", cambios, malos))
  REVISA(cambios >= 4, format("casi no hubo cambios de camino que mirar (%d)", cambios))
  REVISA(malos == 0, format("en %d de %d cambios de camino el minimapa seguía con el de antes: %s", malos, cambios,
    table.concat(notas, "; ")))
end)

PASO("el ratón sigue siendo del jugador", function() RATON_LIMPIO("al final") end)
PRUEBA_FIN("1.5.8 navegacion")
