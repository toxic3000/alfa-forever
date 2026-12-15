-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.9 (filtrados): el buscador de la ventana de Alfa («En todo Alfa», motor/Alfa/UI/Options.lua).
--
--   51. Buscar un ajuste ya no carga los datos de Alfa a escondidas. Antes, 3 letras cualquiera («sonido») recorrían
--       las misiones de AlfaDatos y lo cargaban entero (y los PNJ y los objetos también). Ahora sale «Buscar también
--       en las misiones» y los carga tu clic.
--   52. «Tus misiones» arriba de todo: las de tu registro, con «Nv 10 · Bosque de Elwynn»; un clic te lleva, Mayús+clic
--       abre su ficha. Antes salían las 5 primeras de los datos por número, sin zona ni nivel, y el clic abría la ficha.
--   58. «En tus bolsas y banco»: hasta 5 objetos de lo que Alfa guardó (lo tuyo primero), con dónde están.
PRUEBA_AREA("1.7.9 filtrados: el buscador")
JUGADOR_TOXIC()
-- El registro: encabezado (la zona) y debajo sus misiones.
local REGISTRO = {
  { cab = "Bosque de Elwynn" }, { 52, "Protege la frontera", 10 }, { 106, "Joven amor", 8 },
  { cab = "Bosque del Ocaso" }, { 67, "La enfermedad", 22 },
}
local porId = {}
for i, e in ipairs(REGISTRO) do if e[1] then porId[e[1]] = i end end
local QL = C_QuestLog
QL.IsOnQuest = function(q) return porId[q] ~= nil end
QL.ReadyForTurnIn = function() return false end
QL.IsComplete = function() return false end
QL.GetNumQuestLogEntries = function() return #REGISTRO, 3 end
QL.GetLogIndexForQuestID = function(q) return porId[q] end
QL.GetTitleForQuestID = function(q) return porId[q] and REGISTRO[porId[q]][2] or nil end
QL.GetQuestDifficultyLevel = function(q) return porId[q] and REGISTRO[porId[q]][3] or nil end
QL.GetInfo = function(i)
  local e = REGISTRO[i]
  if not e then return nil end
  if e.cab then return { title = e.cab, isHeader = true, isHidden = false, level = 0 } end
  return { questID = e[1], title = e[2], isHeader = false, isHidden = false, level = e[3] }
end
-- Al entrar, la guía que se abre sola carga los datos (Motor.lua, G.DATOS_S): aquí se mide a quien no sigue una guía,
-- así que esa carga no pasa (luego AlfaDatos.Cargar vuelve a ser el de siempre).
local AD0 = rawget(_G, "AlfaDatos")
local cargarReal = AD0 and AD0.Cargar
local alEntrar = true
if cargarReal then AD0.Cargar = function(...) if alEntrar then return false end return cargarReal(...) end end
PRUEBA_ENTRAR()
FIRE_EVENT("QUEST_LOG_UPDATE")
RUN_TIMERS(3)
TIEMPO(30)
alEntrar = false
if cargarReal then AD0.Cargar = cargarReal end
local A, N = Alfa, AlfaNucleo
local O = A.UI.Options

local llevado, ficha
local R = rawget(_G, "AlfaRuta")
if type(R) == "table" then R.LlevameMision = function(q) llevado = q return true end end
local E = rawget(_G, "AlfaEnciclopedia")
if type(E) == "table" then
  local abrir = E.Abrir
  E.Abrir = function(kind, id, ...) ficha = { kind, id } return true end
end

local function grupo(grupos, titulo)
  for i, g in ipairs(grupos) do if g.titulo == titulo then return g, i end end
end
local function titulos(grupos)
  local t = {}
  for i, g in ipairs(grupos) do t[i] = tostring(g.titulo) .. "(" .. #g.filas .. ")" end
  return table.concat(t, ", ")
end
-- O.BuscarTodo cede por partes: aquí se corre de un jalón, como lo correría la cola.
local function buscar(q)
  local out
  local co = coroutine.create(function() out = O.BuscarTodo(q) end)
  for _ = 1, 2000 do
    local ok, err = coroutine.resume(co)
    if not ok then error(err) end
    if coroutine.status(co) == "dead" then break end
  end
  return out or {}
end

PASO("51: buscar un ajuste no carga los datos de Alfa", function()
  local AD = rawget(_G, "AlfaDatos")
  if not REVISA(type(AD) == "table" and AD.Listo, "no hay AlfaDatos en el banco") then return end
  if not REVISA(not AD.Listo(), "los datos ya estaban cargados al entrar: la prueba no mide nada") then return end
  local g1 = buscar("sonido")
  local g2 = buscar("frontera")
  REVISA(not AD.Listo(), "buscar «sonido» y «frontera» en los ajustes cargó los datos de Alfa (misiones, PNJ y objetos)")
  local c = grupo(g2, "Misiones")
  local fila = c and c.filas[1]
  REVISA(fila and fila.kind == "cargar", "sin los datos, el grupo Misiones no ofrece «Buscar también en las misiones»: " .. titulos(g2))
  if fila and fila.kind == "cargar" then
    O.AbrirTodo(fila)
    RUN_TIMERS(1)
    REVISA(AD.Listo(), "el clic en «Buscar también en las misiones» no cargó los datos")
  end
end)

PASO("52: tus misiones salen primero, con su nivel y su zona; el clic te lleva", function()
  local gs = buscar("frontera")
  local t = gs[1]
  if not REVISA(t and t.titulo == "Tus misiones", "la de tu registro no sale primero en «Tus misiones»: " .. titulos(gs)) then return end
  local f = t.filas[1]
  REVISA(f and f.id == 52 and f.title == "Protege la frontera", "no es la de tu registro: " .. tostring(f and f.title))
  REVISA(f and f.subtitle == "Nv 10 · Bosque de Elwynn", "no dice su nivel y su zona: " .. tostring(f and f.subtitle))
  local m = grupo(gs, "Misiones")
  for _, x in ipairs(m and m.filas or {}) do
    REVISA(x.id ~= 52, "la de tu registro sale otra vez en «Misiones»")
  end
  llevado, ficha = nil, nil
  O.AbrirTodo(f)
  REVISA(llevado == 52 and not ficha, "el clic en una de tus misiones no te lleva (abrió su ficha o nada)")
  llevado, ficha = nil, nil
  local sh = IsShiftKeyDown
  IsShiftKeyDown = function() return true end
  O.AbrirTodo(f)
  IsShiftKeyDown = sh
  REVISA(not llevado and ficha and ficha[2] == 52, "Mayús+clic no abre su ficha")
  -- una que no está en tu registro: nada de «Tus misiones»
  local otra = buscar("zzzqqq")
  REVISA(not grupo(otra, "Tus misiones"), "sale «Tus misiones» sin ninguna que coincida")
end)

PASO("52: con nombres secretos en el registro, sin errores", function()
  local gi = QL.GetInfo
  QL.GetInfo = function(i)
    local r = gi(i)
    if r and r.isHeader then r.title = SECRETO(r.title) end
    return r
  end
  local errores = 0
  local eh = geterrorhandler()
  seterrorhandler(function(e) errores = errores + 1 print("ERROR DE LUA: " .. tostring(e)) end)
  local ok, gs = pcall(buscar, "frontera")
  seterrorhandler(eh)
  QL.GetInfo = gi
  REVISA(ok and errores == 0, "buscar con encabezados secretos dio un error: " .. tostring(gs))
  local f = ok and gs[1] and gs[1].filas[1]
  REVISA(f and f.subtitle == "Nv 10", "con la zona secreta debía decir solo el nivel: " .. tostring(f and f.subtitle))
end)

local function enlace(id, nombre) return "|cffffffff|Hitem:" .. id .. "::::::::|h[" .. nombre .. "]|h|r" end

PASO("58: lo que llevas en tus bolsas y bancos, lo tuyo primero", function()
  local B = NS_OF("Alfa_Bolsas")
  local D = B and B.Datos
  if not REVISA(D and D.Actual, "no hay Alfa_Bolsas en el banco") then return end
  local yo = D.Actual()
  yo.bolsas = yo.bolsas or {}
  yo.bolsas[0] = { n = 16, [1] = { i = 2589, c = 7, l = enlace(2589, "Lino"), q = 1 } }
  yo.banco = { [6] = { n = 28, [1] = { i = 2589, c = 5, l = enlace(2589, "Lino"), q = 1 } } }
  yo.v = (yo.v or 0) + 1
  D.Raiz().personajes["Brisa-Reino"] = { nombre = "Brisa", reino = "Reino", faccion = yo.faccion, visto = time() - 86400, v = 1,
    banco = { [6] = { n = 28, [2] = { i = 4306, c = 20, l = enlace(4306, "Paño de seda"), q = 1 } } } }
  local gs = buscar("lino")
  local b = grupo(gs, "En tus bolsas y banco")
  if not REVISA(b, "el buscador no busca en tus bolsas y banco: " .. titulos(gs)) then return end
  local f = b.filas[1]
  REVISA(f and f.id == 2589, "no sale el lino que llevas: " .. tostring(f and f.title))
  REVISA(f and f.subtitle == "7 en bolsas y 5 en banco", "no dice dónde está: " .. tostring(f and f.subtitle))
  local gs2 = buscar("seda")
  local b2 = grupo(gs2, "En tus bolsas y banco")
  local f2 = b2 and b2.filas[1]
  REVISA(f2 and tostring(f2.subtitle):find("Brisa", 1, true), "lo de tu otro personaje no dice quién lo tiene: " .. tostring(f2 and f2.subtitle))
  REVISA(#(b.filas) <= 5, "salen más de 5 objetos")
  -- el clic: la página Bolsas con esa búsqueda
  O.AbrirTodo(f)
  RUN_TIMERS(3)
  local Bt = B.Todos
  REVISA(Bt and Bt.pendiente == nil, "la página Bolsas no recibió la búsqueda")
end)

-- El bloque «Buscar en todos tus personajes» de la página Bolsas (Pagina.lua bloqueTodos).
local function bloqueTodos()
  for _, f in ipairs(ALL_FRAMES()) do
    if type(rawget(f, "filtros")) == "table" and rawget(f, "Fila") and f.Fila.Quien and f.Fila.Busca and f.Rejilla then return f end
  end
end

PASO("58 (revisión): con «Buscar en todos tus personajes» apagado, el clic igual enseña la búsqueda (solo lo tuyo)", function()
  local B = NS_OF("Alfa_Bolsas")
  local Bt = B and B.Todos
  if not REVISA(Bt and B.Set, "no hay Alfa_Bolsas en el banco") then return end
  B.Set("buscarTodos", false)
  local gs = buscar("lino")
  local g = grupo(gs, "En tus bolsas y banco")
  local f = g and g.filas[1]
  if not REVISA(f and f.id == 2589, "con el ajuste apagado no sale tu lino en el buscador: " .. titulos(gs)) then B.Set("buscarTodos", true) return end
  O.AbrirTodo(f)
  RUN_TIMERS(3)
  local b = bloqueTodos()
  REVISA(Bt.pendiente == nil, "la búsqueda se quedó guardada para después (Bt.pendiente): " .. tostring(Bt.pendiente))
  if REVISA(b, "no encontré el bloque de búsqueda de la página Bolsas") then
    REVISA(b:IsVisible(), "con el ajuste apagado, el clic abrió Bolsas sin ningún buscador")
    REVISA(b.Fila.Busca:Texto() == "Lino", "el buscador de la página no tiene lo que buscaste: " .. tostring(b.Fila.Busca:Texto()))
    local n = 0
    for _, e in ipairs(b.Rejilla.elementos or {}) do if e:IsShown() then n = n + 1 end end
    REVISA(n == 1, "la página no enseña tu lino (solo lo tuyo): " .. n .. " tarjetas")
    REVISA(b.filtros.clave == NS_OF("Alfa_Bolsas").Datos.Clave(), "con el ajuste apagado no se quedó en lo tuyo: " .. tostring(b.filtros.clave))
    -- borras lo escrito: el bloque se va otra vez (el ajuste sigue apagado)
    b.Fila.Busca:SetTexto("")
    RUN_TIMERS(3)
    REVISA(not b:IsVisible() and b.filtros.clave == nil, "al borrar lo escrito con el ajuste apagado, el bloque siguió a la vista")
  end
  B.Set("buscarTodos", true)
  RUN_TIMERS(3)
end)

PASO("58 (revisión): lo tuyo sale aunque tus otros personajes tengan más de 40 que coinciden", function()
  local B = NS_OF("Alfa_Bolsas")
  local D = B and B.Datos
  if not REVISA(D and D.Raiz, "no hay Alfa_Bolsas en el banco") then return end
  local ranuras = { n = 60 }
  for i = 1, 50 do ranuras[i] = { i = 50000 + i, c = 1, l = enlace(50000 + i, "Cuero raro " .. i), q = 3 } end
  D.Raiz().personajes["Alto-Reino"] = { nombre = "Alto", reino = "Reino", faccion = D.Actual().faccion, visto = time() - 3600, v = 1, banco = { [6] = ranuras } }
  local yo = D.Actual()
  yo.bolsas[0][2] = { i = 2318, c = 3, l = enlace(2318, "Cuero ligero"), q = 1 }
  yo.v = (yo.v or 0) + 1
  local gs = buscar("cuero")
  local g = grupo(gs, "En tus bolsas y banco")
  local f = g and g.filas[1]
  REVISA(f and f.id == 2318, "tu cuero común no sale primero (lo tapan los 50 de otro personaje): " .. tostring(f and f.title))
  D.Raiz().personajes["Alto-Reino"] = nil
  yo.bolsas[0][2] = nil
end)

PASO("52 (revisión): las tuyas que pasan del tope de «Tus misiones» salen en «Misiones»", function()
  local AD = rawget(_G, "AlfaDatos")
  if not REVISA(type(AD) == "table" and AD.Cada and AD.Listo and AD.Listo(), "sin los datos de Alfa cargados") then return end
  local n0 = #REGISTRO
  REGISTRO[#REGISTRO + 1] = { cab = "Bosque de Elwynn" }
  local nombres = {}
  for i = 1, 7 do
    local id = 99900 + i
    REGISTRO[#REGISTRO + 1] = { id, "Colmillo de lobo " .. i, 10 }
    porId[id] = #REGISTRO
    nombres[id] = "Colmillo de lobo " .. i
  end
  local cada, nombre = AD.Cada, AD.Nombre
  AD.Cada = function(tipo, fn, ...)
    if tipo == "misiones" then
      for id = 99901, 99907 do if fn(id) then return end end
      return
    end
    return cada(tipo, fn, ...)
  end
  AD.Nombre = function(k, id, ...) if k == "mision" and nombres[id] then return nombres[id] end return nombre(k, id, ...) end
  local gs = buscar("colmillo de lobo")
  AD.Cada, AD.Nombre = cada, nombre
  for i = #REGISTRO, n0 + 1, -1 do if REGISTRO[i][1] then porId[REGISTRO[i][1]] = nil end REGISTRO[i] = nil end
  local tuyas, mis = grupo(gs, "Tus misiones"), grupo(gs, "Misiones")
  local vistas = {}
  for _, g in ipairs({ tuyas, mis }) do
    for _, x in ipairs(g and g.filas or {}) do vistas[x.id] = (vistas[x.id] or 0) + 1 end
  end
  local faltan, dobles = {}, {}
  for id = 99901, 99907 do
    if not vistas[id] then faltan[#faltan + 1] = id end
    if (vistas[id] or 0) > 1 then dobles[#dobles + 1] = id end
  end
  REVISA(tuyas and #tuyas.filas == 5, "«Tus misiones» no enseña 5: " .. titulos(gs))
  REVISA(#faltan == 0, "de tus 7 misiones con «colmillo de lobo», " .. #faltan .. " no salen en ningún grupo: " .. titulos(gs))
  REVISA(#dobles == 0, "una misión tuya sale dos veces: " .. table.concat(dobles, ", "))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
