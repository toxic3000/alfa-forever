-- Análisis 1.5.6 (economía y mundo): lo que cuesta la primera vez que Recolección necesita sus puntos.
-- (Alfa_Recoleccion_Nodos a pedido: R.CargarBase; luego el índice de una zona y «Subir Minería».)
PRUEBA_AREA("1.5.6 análisis recolección carga")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local M = NS_OF("Alfa_Recoleccion")
local R = M and M.R
PASO("medir", function()
  collectgarbage("collect")
  local m0, t0 = collectgarbage("count"), os.clock()
  local base = R.CargarBase(true)
  local ms, kb = (os.clock() - t0) * 1000, collectgarbage("count") - m0
  local n = 0
  for _ in pairs(base or {}) do n = n + 1 end
  print(string.format("MEDIDA cargar los puntos (Alfa_Recoleccion_Nodos): %.1f ms, %.0f KB, %d recursos", ms, kb, n))
  for _, mapa in ipairs({ 1429, 1411, 1433, 1437 }) do
    local t1 = os.clock()
    local idx = R.Indice(mapa)
    print(string.format("MEDIDA índice de la zona %d: %.1f ms, %d puntos", mapa, (os.clock() - t1) * 1000, idx and idx.n or -1))
  end
  collectgarbage("collect")
  print(string.format("MEDIDA memoria que queda: %.0f KB más que antes", collectgarbage("count") - m0))
end)
PRUEBA_FIN()
