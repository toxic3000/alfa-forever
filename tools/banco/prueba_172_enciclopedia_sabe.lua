-- Prueba de la 1.7.2 (puntos 28 y 29): la Enciclopedia sin objetos de prueba, y lo que no se sabe, dicho claro.
--
-- El juego trae dentro unos 1 900 objetos de sus desarrolladores que nadie suelta ni vende («OLDSquire's Belt»):
-- salían en la lista, la búsqueda y las cuentas. Y 2 700 objetos reales sin fuente se quedaban callados.
PRUEBA_AREA("1.7.2 Enciclopedia: de prueba y sin fuente")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local E = NS_OF("Alfa_Enciclopedia")
local AD = AlfaDatos
local V, Cat, F = E.V, E.Cat, E.F
local DE_PRUEBA = 42       -- un cinturón viejo: nadie lo da
local PARECE = 8527        -- suena a prueba y es real (lo da una misión)
local DE_VERDAD = 4306     -- paño de seda
local ACEPTAR = 735        -- te lo dan al aceptar una misión
local PIEDRA = 6948        -- la piedra de hogar: la traes al empezar

local function esperar(fn) for _ = 1, 4000 do if fn() then return true end RUN_TIMERS(1) end return fn() end
local function seccion(f, clave) for _, s in ipairs(f and f.secciones or {}) do if s.clave == clave then return s end end end
local function textoDe(s)
  local t = {}
  for _, fl in ipairs(s and s.filas or {}) do t[#t + 1] = tostring(fl.titulo) .. " " .. tostring(fl.texto or "") end
  return table.concat(t, " / ")
end
local function enLista(tipo, id)
  local c = Cat.Col(tipo)
  for i = 1, c.n do if c.id[i] == id then return i end end
end

PASO("se abre y arma sus listas", function()
  E.V.Abrir({ tipo = "objeto" })
  esperar(function() return E.DatosListos() end) E.Origen.Preparar()
  REVISA(esperar(function()
    for _, t in ipairs({ "objeto", "montura", "mascota", "pnj", "mision" }) do if not Cat.Listo(t) then return false end end
    return E.Origen.Listo()
  end), "las listas no terminan de armarse")
end)

PASO("28: los de prueba no salen en la lista, la búsqueda ni las cuentas", function()
  local c = Cat.Col("objeto")
  print("objetos en la lista: " .. c.n)
  REVISA(not enLista("objeto", DE_PRUEBA), "un objeto de prueba sale en la lista")
  REVISA(enLista("objeto", DE_VERDAD) and enLista("objeto", PARECE), "falta uno real")
  REVISA(#Cat.Buscar("objeto", "#" .. DE_PRUEBA, {}, {}) == 0, "un objeto de prueba sale en la búsqueda")
  local malos = 0
  for _, t in ipairs({ "objeto", "montura", "mascota" }) do
    local x = Cat.Col(t)
    for i = 1, x.n do if E.DePrueba == nil or E.DePrueba(x.id[i]) then malos = malos + 1 end end
  end
  REVISA(malos == 0, "quedan de prueba en las listas: " .. malos)
end)

PASO("28: abierto por enlace o por número, su ficha funciona y lo dice", function()
  V.Abrir({ kind = "item", id = DE_PRUEBA }) RUN_TIMERS(5)
  local f = V.est.ficha
  REVISA(f and f.id == DE_PRUEBA and f.titulo, "por enlace no abre su ficha")
  REVISA(textoDe(seccion(f, "origen")):find("objeto de prueba", 1, true), "su ficha no dice que es de prueba: " .. textoDe(seccion(f, "origen")))
  V.Abrir({ kind = "item", id = DE_VERDAD }) RUN_TIMERS(5)
  V.ui.buscador:SetTexto("#" .. DE_PRUEBA) RUN_TIMERS(5)
  REVISA(V.est.ficha and V.est.ficha.id == DE_PRUEBA, "escribiendo su número no abre su ficha")
  V.ui.buscador:SetTexto("") RUN_TIMERS(5)
end)

PASO("29: toda ficha de objeto dice de dónde sale o que no se sabe", function()
  local c = Cat.Col("objeto")
  local callan, n, ejemplo = 0, 0, nil
  for i = 1, c.n do
    if c.q[i] >= 20 then
      n = n + 1
      local s = seccion(F.Objeto(c.id[i]), "origen")
      if textoDe(s) == "" then callan = callan + 1 ejemplo = ejemplo or c.id[i] end
    end
  end
  print(string.format("sin fuente en los datos: %d; fichas que no dicen nada: %d", n, callan))
  REVISA(callan == 0, "fichas que no dicen nada de cómo se consigue: " .. callan .. " (la " .. tostring(ejemplo) .. ")")
  REVISA(textoDe(seccion(F.Objeto(ACEPTAR), "origen")):find("al aceptar una misión", 1, true), "735 no dice que te lo dan al aceptar una misión")
  local t, s = "", E.Origen.Etiquetas(PIEDRA, 3)
  for _, e in ipairs(s) do t = t .. " " .. tostring(e[1] or e.texto) end
  REVISA(t:find("Lo traes al empezar", 1, true), "la piedra de hogar no dice que la traes al empezar:" .. t)
end)

PASO("29: el filtro deja solo lo que se sabe cómo se consigue", function()
  local c = Cat.Col("objeto")
  local res = Cat.Buscar("objeto", "", { sabido = true }, {})
  local mal, esta = 0, {}
  for _, i in ipairs(res) do
    esta[c.id[i]] = true
    local s = textoDe(seccion(c.q[i] >= 20 and F.Objeto(c.id[i]) or nil, "origen"))
    if s:find("todavía no sabe", 1, true) then mal = mal + 1 end
  end
  print(string.format("con el filtro: %d de %d", #res, c.n))
  REVISA(#res > 10000 and #res < c.n, "el filtro no quita nada (o lo quita todo): " .. #res .. " de " .. c.n)
  REVISA(mal == 0, "el filtro deja " .. mal .. " que no se sabe de dónde salen")
  REVISA(esta[DE_VERDAD] and esta[ACEPTAR] and esta[PIEDRA], "el filtro quita uno que sí se sabe")
end)

PASO("lo que tú saqueas gana: deja de ser desconocido", function()
  local c, cual = Cat.Col("objeto"), nil
  for i = 1, c.n do
    local _, st = Cat.Calidad(c, i)
    if st == "n" then cual = c.id[i] break end
  end
  if not REVISA(cual, "no queda ninguno sin saber para probar") then return end
  REVISA(textoDe(seccion(F.Objeto(cual), "origen")):find("lo apunta solo", 1, true), "lo que no se sabe no dice que se apunta solo")
  N.Aprende.Datos().b[299] = { k = 12, [cual] = 3 }
  if N.Aprende.CambioBotin then N.Aprende.CambioBotin(299) end
  if E.Base.Olvidar then E.Base.Olvidar() end
  RUN_TIMERS(3)
  local _, st = Cat.Calidad(c, c.filaDe.item[cual])
  REVISA(st ~= "n", "lo saqueaste y la lista sigue diciendo que no se sabe")
  N.Aprende.Datos().b[299] = nil
  if N.Aprende.CambioBotin then N.Aprende.CambioBotin(299) end
end)

PASO("el botín con lo de tu hermandad lo dice", function()
  local real = AD.Visto
  AD.Visto = function(ref) if ref == 639 then return { abiertos = 24, lobos = 2, objetos = { [10399] = 5 } } end return real(ref) end
  local s = F.VistoTexto(639, 10399)
  REVISA(s == "visto por tu hermandad: 5 de 24", "no dice que es de tu hermandad: " .. tostring(s))
  AD.Visto = function(ref) if ref == 639 then return { abiertos = 24, lobos = 0, objetos = { [10399] = 5 } } end return real(ref) end
  REVISA(F.VistoTexto(639, 10399) == "visto por ti: 5 de 24", "lo tuyo ya no dice «visto por ti»")
  AD.Visto = real
end)

PASO("el ratón sigue siendo del jugador", function() V.Cerrar() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
