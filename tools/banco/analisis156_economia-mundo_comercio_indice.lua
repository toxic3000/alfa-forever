-- Análisis 1.5.6 (economía y mundo): el índice «qué misión pide este objeto» de AlfaDatos,
-- armado de un jalón (lo que pasa hoy la primera vez que se pregunta si un objeto está
-- protegido: el primer comerciante de la sesión) contra armado en lotes. Solo mide.
--   ALFA_DIST=dist156-economia-mundo BANCO_FIEL=1 python -I tools/escena.py analisis156_economia-mundo_comercio_indice.lua
PRUEBA_AREA("análisis 1.5.6 índice de AlfaDatos")
local clock = os.clock
PRUEBA_ENTRAR()
TIEMPO(3)
local AD = rawget(_G, "AlfaDatos")
print("índices listos al entrar:", AD and AD.IndicesListos and AD.IndicesListos())
local modo = os.getenv("ANALISIS_MODO") or "jalon"
collectgarbage("collect")
collectgarbage("stop")
local m0, t0 = collectgarbage("count"), clock()
if modo == "jalon" then
  local C = rawget(_G, "AlfaComodidades")
  C.Protegido(2589)
  print(("primer AlfaComodidades.Protegido(objeto): %.1f ms, %.0f KB"):format((clock() - t0) * 1000, collectgarbage("count") - m0))
  t0 = clock()
  C.Protegido(2590)
  print(("el siguiente: %.2f ms"):format((clock() - t0) * 1000))
else
  local listo = false
  AD.PrepararIndices(function() listo = true end)
  local cuadros, peor = 0, 0
  while not listo and cuadros < 2000 do
    local c0 = clock()
    TIEMPO_CORTO(0.02)
    local d = clock() - c0
    if d > peor then peor = d end
    cuadros = cuadros + 1
  end
  print(("en lotes: %d cuadros, el más pesado %.1f ms, total %.1f ms, %.0f KB"):format(cuadros, peor * 1000, (clock() - t0) * 1000, collectgarbage("count") - m0))
end
collectgarbage("restart")
PRUEBA_FIN()
