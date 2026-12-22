-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.1 (mejora 11): la flecha tarda menos de medio segundo en tener un camino que seguir.
-- En el juego de Toxic la búsqueda más larga fue de 1,3 s (tools/leer_juego.py): eso va recta la flecha. Aquí, 45 caminatas
-- al azar de 150 a 2 900 yd (semilla repetible), cada una con todo olvidado, a 60 cuadros por segundo: cuánto pasa de pedir a
-- tener el primer camino. El reloj del banco cambia con lo cargada que esté la PC, así que lo que manda es la cuenta de
-- celdas abiertas antes de ese primer camino (la misma siempre), y el tiempo se imprime y se revisa con la mediana y 9 de cada 10.
-- También: el camino que sale mide lo mismo que antes (la suma de las 45), o menos de 1 % más.
-- Falla con la 1.9.0.
PRUEBA_AREA("1.9.1 busca")
local format, floor, sqrt = string.format, math.floor, math.sqrt
JUGADOR_TOXIC()
local cam = CAMINANTE({ c = 1, wx = -441, wy = -2596, fps = 60, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = true })
local V = AlfaNucleo.Viaje
local P = V._p
local Se = P.Senderos
AlfaDatos.Cargar()
local L = { [0] = {}, [1] = {} }
for _, id in ipairs(AlfaDatos.Ids("pnj")) do
  local w = AlfaDatos.Mundo(id)[1]
  if w and L[w.c] and w.wx then local l = L[w.c] l[#l + 1] = { id, w.wx, w.wy, w.alt or w.z } end
end
local est = tonumber(os.getenv("BANCO_AZAR")) or 7
local function azar(n) est = (est * 1664525 + 1013904223) % 4294967296 return floor(est / 4294967296 * n) + 1 end
P.sincrono = true
for c = 0, 1 do
  for k = 1, #Se.Partes(c) do Se.Cargar(c, k) end
  if P.Puertas then P.Puertas.Cargar(c) end
end
P.sincrono = nil
local function dist(a, b) return sqrt((a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2) end

PASO("45 caminatas: el primer camino, pronto", function()
  local tiempos, antes, largo, sin = {}, {}, 0, 0
  local i = 0
  while i < 45 do
    local c = i % 2
    local l, lo = L[c], ({ 150, 600, 1200 })[i % 3 + 1]
    local a, b = l[azar(#l)], nil
    for _ = 1, 400 do
      local q = l[azar(#l)]
      if dist(a, q) > lo and dist(a, q) < lo * 2.4 then b = q break end
    end
    if b then
      i = i + 1
      Se.Olvidar(true)
      cam:Poner(c, a[2], a[3], true)
      cam:Andar(1, "quieto")
      local m = V.BuscadorMedidas()
      local t0, n0 = NOW, m.nodos
      local r = V.PedirCamino(c, a[2], a[3], b[2], b[3], { z2 = b[4] })
      local tCamino, nCamino
      while r and NOW - t0 < 8 do
        if not tCamino and (r.estado == "forma" or r.estado == "listo") then tCamino, nCamino = NOW - t0, m.nodos - n0 end
        if not r.trabajo then break end
        cam:Andar(1 / 60, "quieto")
      end
      if tCamino then
        tiempos[#tiempos + 1], antes[#antes + 1] = tCamino, nCamino
        largo = largo + (r.yardas or 0)
      else
        sin = sin + 1
      end
    end
  end
  table.sort(tiempos)
  table.sort(antes)
  local n = #tiempos
  local suma = 0
  for _, v in ipairs(antes) do suma = suma + v end
  print(format("MEDIDA BUSCA %d con camino (%d sin): el primero a los %.2f s la mitad, %.2f s 9 de cada 10, %.2f s el peor; celdas abiertas antes: %d en promedio, %d el peor; %.0f yd en total",
    n, sin, tiempos[floor(n / 2)], tiempos[floor(n * 0.9)], tiempos[n], suma / n, antes[n], largo))
  REVISA(antes[n] <= 9500, format("antes del primer camino abrió %d celdas (la 1.9.0, 12 009; ahora, 8 702)", antes[n]))
  REVISA(tonumber(os.getenv("BANCO_AZAR")) or largo <= 116410 * 1.01, format("los caminos se alargaron: %.0f yd en total (la 1.9.0, 116 410)", largo))
  REVISA(sin == 0, sin .. " sin camino")
  REVISA(tiempos[floor(n * 0.9)] < 0.5, format("9 de cada 10 tardaron hasta %.2f s", tiempos[floor(n * 0.9)]))
end)
PRUEBA_FIN("1.9.1 busca")
