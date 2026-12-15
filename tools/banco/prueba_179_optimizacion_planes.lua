-- Prueba de la 1.7.9 (mejora 15): tu plan no traba el juego mientras caminas a una meta.
--
-- El juego midió 92 ms en «tarea rutas.planes» y 47 ms al tocar «Mi primera montura». Cada 1,5 s Planes revisaba
-- todo: si la meta de ahora era un servicio sin lugar (tu entrenador de equitación, el posadero...), lo buscaba
-- de un jalón (Ce.Lugar) cada 30 s; y como la firma llevaba las yardas («A 230 yd»), cada revisión rehacía el
-- recuadro, «En curso» y las páginas de planes (~40 veces por minuto caminando).
-- Ahora: las yardas no son un cambio (PLAN_DISTANCIA cambia solo ese texto), y el lugar se busca por partes, una
-- vez por zona.
PRUEBA_AREA("1.7.9 optimizacion, planes")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Ru = NS_OF("Alfa_Rutas")
local Pl = Ru.Planes
local Cl = N.Cliente

-- Tú, en el continente 0, caminando hacia (1000, 1000); la meta está ahí.
local px, py = 1000, 1400
local MAW, PJ, EV = Cl.MapaAMundo, Cl.PosicionJugador, Cl.EnVuelo
Cl.MapaAMundo = function() return 0, 1000, 1000 end
Cl.PosicionJugador = function() return 0, px, py end
Cl.EnVuelo = function() return false end

local avances, distancias = 0, 0
Ru.Escuchar("PLAN_AVANCE", function() avances = avances + 1 end)
Ru.Escuchar("PLAN_DISTANCIA", function() distancias = distancias + 1 end)

PASO("caminando a una meta de lugar, el recuadro no se rehace cada 1,5 s", function()
  local pl = Pl.Nuevo("Prueba 179", { { tipo = "lugar", modo = "punto", mapa = 1429, x = 50, y = 50, nombre = "Lejos" } })
  if not REVISA(pl, "no se pudo armar el plan") then return end
  Pl.Seguir(pl.id, true)
  RUN_TIMERS(2)
  avances, distancias = 0, 0
  -- un minuto caminando: 40 revisiones del reloj, 8 yd más cerca cada una
  for _ = 1, 40 do
    py = py - 8
    Pl.Revisar(true)
  end
  print(("PRUEBA: en un minuto caminando, %d avisos de avance y %d de distancia"):format(avances, distancias))
  REVISA(avances <= 2, avances .. " avisos de avance en un minuto caminando (cada uno rehace el recuadro, «En curso» y las páginas)")
  REVISA(distancias >= 30, "la distancia no se avisó aparte (" .. distancias .. ")")
  -- y al llegar, sí es un avance (la meta se cumple)
  py = 1010
  avances = 0
  Pl.Revisar(true)
  REVISA(avances >= 1, "al llegar a la meta no se avisó el avance")
  Pl.Dejar()
end)

PASO("una meta de servicio sin lugar no se busca de un jalón con el reloj", function()
  local Ce = Ru.Cerca
  local CB = Ru.CercaBuscar
  if not REVISA(Ce and CB and CB.Find, "no existe CercaBuscar.Find") then return end
  local find = CB.Find
  local sinCeder, conCeder = 0, 0
  CB.Find = function(tipo, linea, a, ceder)
    if ceder then conCeder = conCeder + 1 else sinCeder = sinCeder + 1 end
    if ceder then ceder() end
    return nil, "none" -- (no hay ninguno conocido: lo peor, se vuelve a buscar)
  end
  local pl = Pl.Nuevo("Prueba 179 servicio", { { tipo = "lugar", modo = "servicio", servicio = "innkeeper" } })
  Pl.Seguir(pl.id, true)
  -- dos minutos de reloj en la misma zona (80 revisiones; antes, una búsqueda entera cada 30 s)
  for i = 1, 80 do
    py = py - 1
    NOW = NOW + 1.5
    Pl.Revisar(true)
    if i % 10 == 0 then TIEMPO(0.5) end
  end
  print(("PRUEBA: búsquedas del lugar: %d de un jalón, %d por partes"):format(sinCeder, conCeder))
  REVISA(sinCeder == 0, sinCeder .. " búsquedas del lugar de un jalón (un tirón de hasta 92 ms cada una)")
  REVISA(conCeder <= 1, conCeder .. " búsquedas por partes en la misma zona (una basta: se reintenta al cambiar de zona)")
  CB.Find = find
  Pl.Dejar()
end)

Cl.MapaAMundo, Cl.PosicionJugador, Cl.EnVuelo = MAW, PJ, EV
PASO("el ratón sigue siendo del jugador", function() TIEMPO(2) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
