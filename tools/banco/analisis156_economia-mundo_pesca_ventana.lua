-- Análisis 1.5.6 (economía y mundo): lo que tarda abrir la ventana de pesca y cada pestaña la primera vez.
PRUEBA_AREA("1.5.6 análisis pesca ventana")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local P = NS_OF("Alfa_Pesca")
local V = P.V or P.Ventana
PASO("medir", function()
  REVISA(V and V.Mostrar, "no hay V.Mostrar")
  if not (V and V.Mostrar) then return end
  for _, tab in ipairs({ "diario", "pescador", "guia", "cocina", "estadisticas", "sesiones", "logros", "diario" }) do
    collectgarbage("collect")
    local m0, t0 = collectgarbage("count"), os.clock()
    V.Abrir(tab)
    RUN_TIMERS(1)
    print(string.format("MEDIDA pestaña %-12s %.1f ms, %.0f KB", tab, (os.clock() - t0) * 1000, collectgarbage("count") - m0))
  end
  local AD = rawget(_G, "AlfaDatos")
  print("MEDIDA AlfaDatos cargado tras abrir la ventana: " .. tostring(AD and AD.Listo and AD.Listo()))
end)
PRUEBA_FIN()
