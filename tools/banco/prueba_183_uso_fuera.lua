-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.3 (mejora 16): medir el uso donde sí ocurre.
--
-- «Vender y subastar», «Pescar» y «Juntar» salían como nunca abiertos, pero se usan desde la tarjeta al vender, la
-- barra de pesca o los puntos del mapa. Ahora cada módulo anota su uso donde ocurre, con la misma cuenta (N.Uso.Fuera):
--   U1 los cuatro módulos que se usan fuera de su página están declarados (cobertura 4 de 4)
--   U2 el clic en la tarjeta de vender y en la barra de pesca suma en «fuera», no en la página
--   U3 «nunca abriste» no nombra lo que sí usas sin abrir su página; /alfa rendimiento dice lo que usas
-- Con el código de antes N.Uso no tiene Fuera ni Cobertura: falla.
PRUEBA_AREA("1.8.3 uso fuera")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Us = N.Uso

PASO("U1: los módulos que se usan fuera de su página están medidos", function()
  REVISA(type(Us.Fuera) == "function" and type(Us.Cobertura) == "function", "N.Uso no sabe medir lo que pasa fuera de la página")
  if type(Us.Cobertura) ~= "function" then return end
  Us.SembrarFuera()
  local c = Us.Cobertura()
  print(string.format("MEDIDA COBERTURA %d de %d", c.medidos, c.total))
  REVISA(c.medidos == c.total, "módulos sin medir: " .. table.concat(c.faltan, ", "))
end)

PASO("U2: lo que haces con la tarjeta, la barra y «Llévame» se anota donde ocurre", function()
  if type(Us.Fuera) ~= "function" then return end
  Us.Olvidar()
  Us.SembrarFuera()
  local Co = NS_OF("Alfa_Comercio")
  Co.AlVender.Uso("ver")
  Co.AlVender.Uso("ver")
  local u = Us.UsadosFuera()
  REVISA(u.comercio == 2, "dos clics en «Ver qué vender» contaron " .. tostring(u.comercio))
  Us.Fuera("pesca", "barra · cebo")
  Us.Fuera("recoleccion", "llevame")
  Us.Fuera("mazmorras", "ficha del jefe")
  u = Us.UsadosFuera()
  REVISA(u.pesca == 1 and u.recoleccion == 1 and u.mazmorras == 1, "no suman todos: " .. tostring(u.pesca) .. tostring(u.recoleccion) .. tostring(u.mazmorras))
  REVISA((Us.Pagina("comercio").n or 0) == 0, "contó una visita a la página que no abriste")
end)

PASO("U3: lo usado sin abrir la página no sale como «nunca abriste»; y se dice", function()
  if type(Us.Fuera) ~= "function" then return end
  local lineas = Us.Lineas()
  local nunca, fuera
  for _, l in ipairs(lineas) do
    if l:find("Lo que nunca abriste", 1, true) then nunca = l end
    if l:find("Lo que usas sin abrir su p", 1, true) then fuera = l end
  end
  REVISA(fuera ~= nil, "no dice lo que usas sin abrir la página")
  if nunca then
    local I = N.Ventana and N.Ventana.Paginas and N.Ventana.Paginas() or {}
    for _, p in ipairs(I) do
      if p.key == "comercio" or p.key == "pesca" or p.key == "recoleccion" then
        REVISA(not nunca:find(p.name, 1, true), "«nunca abriste» dice " .. p.name .. " y lo usas")
      end
    end
  end
  print("  " .. tostring(fuera))
end)

PRUEBA_FIN("1.8.3 uso fuera")
