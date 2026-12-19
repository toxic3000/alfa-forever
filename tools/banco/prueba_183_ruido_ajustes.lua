-- Prueba de la 1.8.3 (24 y 44): Ajustes más cortos y «Lo nuevo» en un solo lugar.
--
-- Datos de Toxic: «Estilo y sonido» tenía 31 botones y no tocó ninguno en 5 visitas; «Lo nuevo en Alfa…» salía ahí y en otro
-- lado sin tocarse. Ahora la página muestra lo que se cambia seguido (estilo, ruido, letra, contraste, daltonismo, tamaño,
-- cómo ves Alfa, reportar) y lo demás va plegado bajo «Más ajustes»; «Lo nuevo» queda en la franja de Inicio.
PRUEBA_AREA("1.8.3 ajustes más cortos")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local MB = NS_OF("Alfa_Bienvenida")

-- Las filas de ajuste que se ven en la página (y los títulos de las filas, para buscar «Lo nuevo»).
local function filas(view)
  local n, titulos = 0, {}
  local function rec(f, prof)
    if prof > 16 then return end
    for _, h in ipairs({ f:GetChildren() }) do
      local d = rawget(h, "alfaDatos")
      if type(d) == "table" and rawget(h, "Control") then
        if h:IsVisible() then n = n + 1 titulos[#titulos + 1] = tostring(d.titulo) end
      end
      rec(h, prof + 1)
    end
  end
  rec(view, 0)
  return n, titulos
end

local function abrir()
  N.Abrir(MB.ID)
  TIEMPO(3)
  return N.Ventana.view
end

PASO("la página abre corta", function()
  MB.masResto = nil
  MB.masRuido, MB.masCopias = nil, nil
  local view = abrir()
  REVISA(view, "no abrió la página «Estilo y sonido»")
  if not view then return end
  local n, t = filas(view)
  print("filas de ajuste a la vista: " .. n .. ": " .. table.concat(t, " / "))
  REVISA(n <= 12, "a la vista hay " .. n .. " filas de ajustes (12 o menos)")
  for _, x in ipairs(t) do REVISA(not tostring(x):find("Lo nuevo en Alfa", 1, true), "«Lo nuevo en Alfa» sigue en Estilo y sonido") end
end)

PASO("«Más ajustes» despliega lo plegado", function()
  MB.masResto = true
  if MB.alCambiar then MB.alCambiar() end
  TIEMPO(3)
  local view = N.Ventana.view
  local n = filas(view)
  print("filas con «Más ajustes»: " .. n)
  REVISA(n > 12, "«Más ajustes» no mostró nada más (" .. n .. ")")
  MB.masResto = nil
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
