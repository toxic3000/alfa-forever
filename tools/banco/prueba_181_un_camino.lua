-- banco: BANCO_FIEL=1
-- Prueba 1.8.1 (navegación, puntos 1b y 5): un solo camino en los tres mapas, también al tomar un barco o un grifo y
-- al llegar. Toxic (17/12): «a veces genera varios caminos por donde debe de ir uno y por otro lado cuando llegas de
-- un viaje de barco o grifo». Con la ruta en Puntos (su ajuste), Toxic (humano 35, sus vuelos), punteado181.lua:
--   A. de Menethil a Dirge (Tanaris): camina al muelle, el barco sale, pantalla de carga, llega a Theramore y sigue;
--   B. de Astranaar a junto a Auberdine: camina al grifo, vuela, aterriza y sigue.
-- En cada momento cuenta lo dibujado en el mapa de Alfa, el del juego y el minimapa contra la ruta (lo que sigue la
-- flecha y los tramos de después, cada punto en su continente):
--   * nada fuera de la ruta (antes: el muelle de llegada del barco caía en el continente de salida y salía otra fila
--     de puntos desde el muelle de Menethil tierra adentro, en los tres mapas);
--   * nada dibujado dos veces (antes: con una ruta de dos continentes, el mapa de Alfa la dibujaba entera dos veces);
--   * sin puntos bajo tu flecha del minimapa, bajo tu marca ni bajo la marca de la meta (punto 5);
--   * «Tu camino de hoy» más chico y tenue que la ruta, y sin anotar lo que te lleva el barco (punto 5).
-- Falla con la 1.8.0 (tools/falla_antes.py prueba_181_un_camino.lua).
PRUEBA_AREA("1.8.1 un camino")
local format = string.format
dofile("tools/banco/punteado181.lua")
local P = P181

JUGADOR_TOXIC()

local MAPA = { alfa = "mapa de Alfa", juego = "mapa del juego", mini = "minimapa" }
local vistos, peor = 0, { otros = 0, repetidos = 0, bajoYo = 0, bajoMeta = 0 }
local function momento(nombre, foto)
  local c = P.Contar(nombre)
  vistos = vistos + 1
  for _, m in ipairs({ "alfa", "juego", "mini" }) do
    local x = c[m]
    peor.otros, peor.repetidos = math.max(peor.otros, x.otros), math.max(peor.repetidos, x.repetidos)
    peor.bajoMeta = math.max(peor.bajoMeta, x.bajoMeta or 0)
    REVISA(x.otros == 0, format("%s: el %s dibuja %d camino(s) que no son la ruta (%d de %d puntos fuera de ella)", nombre,
      MAPA[m], x.otros, x.fuera, x.n))
    REVISA(x.repetidos == 0, format("%s: el %s dibuja la ruta dos veces (%d puntos repetidos)", nombre, MAPA[m], x.repetidos))
    REVISA((x.bajoMeta or 0) == 0, format("%s: %d puntos bajo la marca de la meta en el %s", nombre, x.bajoMeta or 0, MAPA[m]))
  end
  peor.bajoYo = math.max(peor.bajoYo, c.mini.bajoYo or 0, c.alfa.bajoYo or 0)
  REVISA((c.mini.bajoYo or 0) == 0, format("%s: %d puntos bajo tu flecha del minimapa", nombre, c.mini.bajoYo or 0))
  REVISA((c.alfa.bajoYo or 0) == 0, format("%s: %d puntos bajo tu marca en el mapa de Alfa", nombre, c.alfa.bajoYo or 0))
  if c.rastro.n > 1 then
    REVISA(c.rastro.alfa <= 0.5 and c.rastro.tam <= 4, format("%s: «Tu camino de hoy» se parece a la ruta (puntos de %.0f px y %.2f de opacidad)",
      nombre, c.rastro.tam, c.rastro.alfa))
  end
  -- (las fotos, con rayas y todo, las toma galeria181_punteado.lua; aquí solo con BANCO_FOTOS181=1)
  if foto and os.getenv("BANCO_FOTOS181") == "1" then P.Foto("181-prueba-" .. foto) end
end

PASO("A. el barco de Menethil a Theramore", function()
  P.Barco(momento)
  REVISA((P.abordo or 99) <= 1, format("«Tu camino de hoy» anotó %s puntos mientras te llevaba el barco", tostring(P.abordo)))
end)
PASO("B. el grifo de Astranaar a Auberdine", function() P.Grifo(momento) end)

REVISA(vistos >= 14, format("solo se revisaron %d momentos", vistos))
print(format("MEDIDA UN_CAMINO momentos=%d otros=%d repetidos=%d bajoYo=%d bajoMeta=%d rastroAbordo=%s", vistos, peor.otros,
  peor.repetidos, peor.bajoYo, peor.bajoMeta, tostring(P.abordo)))
PRUEBA_FIN("1.8.1 un camino")
