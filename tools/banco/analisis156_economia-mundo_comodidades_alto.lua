-- Análisis 1.5.6 (economía y mundo): cuánto mide cada página de mis módulos (cuánto hay que desplazar).
PRUEBA_AREA("1.5.6 análisis alto de páginas")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local O = N.Ventana
PASO("alto", function()
  for _, k in ipairs({ "comodidades", "pesca", "recoleccion" }) do
    Alfa.Fire("SHOW_OPTIONS", k)
    RUN_TIMERS(3)
    local vistas = O.Views and O.Views(k)
    for nombre, v in pairs(vistas or {}) do
      local h = v.GetHeight and v:GetHeight() or 0
      print(string.format("MEDIDA página %s, pestaña «%s»: %.0f px de alto", k, tostring(nombre), h))
    end
  end
  local f = N.Ventana and N.Ventana.frame
  print(string.format("MEDIDA ventana de Alfa: %.0f px de alto", f and f:GetHeight() or 0))
end)
PRUEBA_FIN()
