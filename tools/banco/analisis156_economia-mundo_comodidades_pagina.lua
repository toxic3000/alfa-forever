-- Análisis 1.5.6 (economía y mundo): cuánto hay en la página Comodidades y qué tan lejos queda cada cosa.
--
-- Mide: pestañas de la página, cuántos ajustes hay en cada una, cuántos encendidos/apagados de fábrica,
-- el alto de la vista propia (cuánto hay que desplazar) y dónde queda «vender lo gris» y «reparar».
-- También: lo que cuesta abrirla, y si la búsqueda de ajustes encuentra «vender gris» y «reparar».
PRUEBA_AREA("1.5.6 análisis comodidades página")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local O = N.Ventana or (NS_OF("Alfa").Options)

PASO("la página Comodidades", function()
  local t0 = os.clock()
  Alfa.Fire("SHOW_OPTIONS", "comodidades")
  RUN_TIMERS(2)
  print(string.format("MEDIDA abrir Comodidades: %.1f ms", (os.clock() - t0) * 1000))
  local pags = O and O.Pages and O.Pages() or {}
  for _, p in ipairs(pags) do
    if p.key == "comodidades" then
      print("MEDIDA pestañas de Comodidades: " .. #p.tabs .. " = " .. table.concat(p.tabs, " | "))
    end
  end
  -- Los controles por pestaña (registro de la ventana).
  local ns = NS_OF("Alfa")
  local filas = O.FilasKit and O.FilasKit("comodidades")
  print("MEDIDA filas del Kit en la vista propia: " .. tostring(filas and #filas))
  -- Cada pestaña: sus ajustes (O.Estructura) con la etiqueta que ve el jugador.
  local e = O.Estructura and O.Estructura("comodidades")
  local total = 0
  for _, t in ipairs(e and e.tabs or {}) do
    local n, etq = 0, {}
    for k in pairs(t.keys) do
      n = n + 1
      local c = O.ControlDe and O.ControlDe(k)
      etq[#etq + 1] = (c and c.label or k)
    end
    table.sort(etq)
    total = total + n
    print(string.format("MEDIDA pestaña «%s»: %d ajustes: %s", t.name, n, table.concat(etq, "; ")))
  end
  print("MEDIDA ajustes en pestañas (sin la vista propia): " .. total)
  -- Buscar «vender gris» y «reparar» como lo haría el jugador.
  for _, q in ipairs({ "vender gris", "reparar", "vender basura", "grises", "botín rápido", "marcas basura", "tooltip id" }) do
    local grupos, total = O.Search(q)
    local primeros = {}
    for i, g in ipairs(grupos or {}) do
      if i > 3 then break end
      local c = g.controls and g.controls[1]
      primeros[#primeros + 1] = (g.title or "?") .. ": " .. tostring(c and (c.label or c.psTitulo or c.key))
    end
    print(string.format("MEDIDA buscar «%s»: %s resultados; primero: %s", q, tostring(total), table.concat(primeros, " / ")))
  end
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
