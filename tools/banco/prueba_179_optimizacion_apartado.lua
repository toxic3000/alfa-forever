-- Prueba de la 1.7.9 (mejora 18, revisión #18): la cuenta de la memoria que aparta cada parte de Alfa tiene tope.
--
-- B.AlApartar suma los KB por clave desde que carga Alfa hasta el /reload. Varias tareas del reloj llevan un id en su
-- clave («comercio.materiales.<objeto>», «uso.vistos.<clave>», «rutas.escolta.<misión>»...): cada id distinto dejaba
-- su tabla para siempre. Ahora, pasado un tope de claves por tipo, las que menos apartaron se juntan en «otras»
-- (la cuenta total no se pierde y las que más apartan siguen con su nombre).
PRUEBA_AREA("1.7.9 optimizacion, memoria apartada con tope")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Me = N.Medidas

local function claves()
  local l = Me.Apartado(1e9)
  local total = 0
  for _, x in ipairs(l) do total = total + x.kb end
  return #l, total, l
end

PASO("miles de claves de una sola vez no hacen crecer la cuenta sin fin", function()
  if not REVISA(type(Me.Apartar) == "function" and type(Me.Apartado) == "function", "no existe N.Medidas.Apartar") then return end
  Me.OlvidarApartado()
  -- una tarea que aparta mucho y miles de una sola vez con su id (como RecetasManada, Uso o Escolta)
  Me.Apartar("tarea", "prueba.grande", nil, 50000)
  for i = 1, 5000 do Me.Apartar("tarea", "comercio.materiales." .. i, nil, 2) end
  for i = 1, 3000 do Me.Apartar("evento", "PRUEBA_179_EV_" .. i, 1, 1) end
  local n, total, l = claves()
  print(("PRUEBA: %d claves en la cuenta, %d KB en total"):format(n, total))
  REVISA(n <= 600, n .. " claves guardadas tras 8000 claves de una sola vez (la tabla crece con cada id distinto)")
  REVISA(math.abs(total - (50000 + 10000 + 3000)) <= 5, "la cuenta total cambió al juntar: " .. total .. " KB")
  REVISA(l[1] and l[1].que == "tarea prueba.grande", "la que más aparta ya no sale primero: " .. tostring(l[1] and l[1].que))
  local texto = table.concat(Me.Texto(1), "\n")
  REVISA(texto:find("prueba.grande", 1, true) ~= nil, "/alfa rendimiento ya no dice qué apartó más memoria")
end)

PASO("por el reloj: tareas con su id, una vez cada una", function()
  Me.OlvidarApartado()
  local basura
  for i = 1, 1500 do
    N.Una("rutas.escolta." .. i, 0, function() local t = {} for j = 1, 40 do t[j] = { j } end basura = t end)
  end
  RUN_TIMERS(2)
  local n = claves()
  print(("PRUEBA: %d claves tras 1500 tareas de una vez"):format(n))
  REVISA(n <= 600, n .. " claves guardadas tras 1500 tareas de una sola vez")
  basura = nil
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(2) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
