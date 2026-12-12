-- banco: BANCO_FIEL=1
-- Prueba de la 1.5.9, segunda vuelta (equipo planes): que lo que dice un plan sea cierto.
--
-- Toxic: «no quites lo de los planes […] solo mejóralo con datos más precisos». Con su personaje (humano
-- guerrero 35, Minería 122, Herrería 51, Cocina y Pesca 225) en Costasur y en Ventormenta. Cada punto falla
-- con la 1.5.9 de antes (respaldo/1.5.9-instalada):
--   P1  su plan guardado (objeto 8590): ya no «lo venden los comerciantes» con la flecha a cualquiera
--   P2  barras: como meta suelta lleva a las menas; fundir, a la forja más cercana (no a un instructor)
--   P3  cuántos nodos y cuánto tiempo, de verdad (un nodo da más de una mena)
--   P4  lo que pide un oficio que no tienes: la subasta, dicho
--   P5  el botín: enemigos de tu nivel, con lugar, peleas y tiempo; y la flecha, a donde dice el texto
--   P6  oficios: su guía (la misión de Artesano), no un entrenador; la montura, a su entrenador
--   P7  oro: primero vender; cazar cerca, con un ritmo posible
--   P8  lo del banco cuenta, y la guía pide lo que tienes más lo que falta
--   P9  las plantillas, desde donde estás
--   P10 «Cocina a 225» y «nivel 40» se entienden
--   P11 un lugar lejos dice su zona y su tiempo
PRUEBA_AREA("1.5.9b planes")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local N, AD, V = AlfaNucleo, AlfaDatos, AlfaNucleo.Viaje
local Ru = NS_OF("Alfa_Rutas")
local Pl, Cs = Ru.Planes, Ru.Conseguir
local BOLSAS, BANCO = {}, {}
C_Item = C_Item or {}
C_Item.GetItemCount = function(id, banco) return (BOLSAS[id] or 0) + (banco and BANCO[id] or 0) end
GetItemCount = C_Item.GetItemCount
local AB = rawget(_G, "AlfaBolsas")
if AB then
  AB.Cuantos = function(id) local b, k = BOLSAS[id] or 0, BANCO[id] or 0 return b + k, b, k, b + k end
  AB.QuienTiene = function() return {} end
end
GetMoney = function() return 240000 end
local function en(mapa, x, y)
  FIEL_POSICION_MAPA(mapa, x, y)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  RUN_TIMERS(3)
  if Ru.Maneras then Ru.Maneras.Olvidar() end
end
local COSTASUR, VENTORMENTA = { 1424, 0.50, 0.57 }, { 1453, 0.62, 0.72 }
en(unpack(COSTASUR))
AD.Cargar() AD.CargarObjetos()

local function limpiar()
  while #AlfaGuia.Pestanas() > 0 do AlfaGuia.CerrarPestana(1, true) end
  if V.Soltar then V.Soltar() end
  RUN_TIMERS(2)
end
local function pensar(n)
  for _ = 1, n or 20 do
    RUN_TIMERS(1)
    for _, f in ipairs(CON_ONUPDATE or {}) do if f:IsVisible() then FIRE(f, "OnUpdate", 0.05) end end
  end
end
local function plan(id, n)
  limpiar()
  local p = Cs.Armar(id, n)
  return p and p.pasos or {}, p
end
local function paso(l, tipo) for _, q in ipairs(l) do if q.tipo == tipo then return q end end end
local function textos(l) local t = {} for i, q in ipairs(l) do t[i] = tostring(Cs.TextoPaso(q)) end return table.concat(t, " / ") end
-- Va a la meta y devuelve a dónde apunta la flecha.
local function ir(x)
  limpiar()
  local m = Pl.NuevaMeta(x)
  REVISA(m ~= nil, "la meta se puede crear: " .. tostring(x.tipo))
  Pl.Ir(m)
  pensar()
  local d = V.DestinoActual and V.DestinoActual()
  for _ = 1, 8 do -- (1.7.2: con la PC cargada, en 20 vueltas no alcanzaba a pensar el camino)
    if d then break end
    pensar()
    d = V.DestinoActual and V.DestinoActual()
  end
  return d, m
end
local function di(d) return d and ("%s @%s %.1f,%.1f"):format(tostring(d.label), tostring(Ru.Zona(d.map) or d.map), d.x or 0, d.y or 0) or "sin flecha" end
local function tiene(t, que) return tostring(t):find(que, 1, true) ~= nil end

PASO("P1 el plan guardado de Toxic (8590)", function()
  local l = plan(8590, 1)
  local t = textos(l)
  REVISA(tiene(t, "No sé de dónde sale"), "8590: dice claro que no se sabe (" .. t .. ")")
  REVISA(not tiene(t, "comerciantes"), "8590: ya no dice que lo venden los comerciantes (" .. t .. ")")
  REVISA(tiene(t, "Te falta uno."), "8590: «Te falta uno.» (" .. t .. ")")
  local d = ir({ tipo = "objeto", item = 8590, cantidad = 1 })
  REVISA(d == nil, "8590: sin una flecha falsa (" .. di(d) .. ")")
end)

PASO("P2 y P3 barras de cobre en Costasur", function()
  local l = plan(2840, 40)
  local j, f = paso(l, "juntar"), paso(l, "fundir")
  REVISA(j and j.item == 2770 and j.falta == 40, "junta 40 menas")
  local t = tostring(j and Cs.TextoPaso(j))
  REVISA(tiene(t, "14 nodos"), "40 menas son unos 14 nodos, no 40 (" .. t .. ")")
  REVISA(tiene(t, "Dun Morogh") or tiene(t, "Loch Modan") or tiene(t, "Elwynn"), "y dice la zona (" .. t .. ")")
  t = tostring(f and Cs.TextoPaso(f))
  REVISA(tiene(t, "Laderas de Trabalomas") and tiene(t, "forja"), "fundir: la forja de Costasur (" .. t .. ")")
  local d = ir({ tipo = "objeto", item = 2840, cantidad = 40, paso = "fundir", oficio = 186 })
  REVISA(d and d.map == 1424 and math.abs(d.x - 51.2) < 1 and math.abs(d.y - 57.1) < 1, "la flecha va a la forja de Costasur (" .. di(d) .. ")")
  -- Como meta suelta («Agregar a Mis planes»): antes no llevaba a ningún lado.
  d = ir({ tipo = "objeto", item = 2840, cantidad = 40 })
  REVISA(d and tiene(d.label, "cobre"), "la meta suelta lleva a las menas (" .. di(d) .. ")")
end)

PASO("P2 una receta de otro oficio no da error", function()
  local l, p = plan(2581, 5) -- vendas de lino gruesas (Primeros auxilios)
  for _, x in ipairs(p and Cs.Metas(p) or {}) do
    local ok, e = pcall(ir, x)
    REVISA(ok, "ir a «" .. tostring(x.paso) .. "» sin error: " .. tostring(e))
  end
end)

PASO("P4 lo que pide un oficio que no tienes", function()
  local l = plan(2319, 20) -- cuero medio
  local t = textos(l)
  REVISA(#l == 1 and l[1].como == "subasta", "cuero medio: a la subasta (" .. #l .. " pasos, " .. tostring(l[1] and l[1].como) .. ")")
  REVISA(tiene(t, "no la tienes"), "y dice por qué (" .. t .. ")")
  l = plan(765, 20) -- hojaplata
  t = textos(l)
  REVISA(#l == 1 and l[1].como == "subasta" and tiene(t, "no la tienes"), "hierbas sin Herboristería: a la subasta (" .. t .. ")")
  l = plan(1710, 10) -- poción de sanación superior
  t = textos(l)
  REVISA(#l == 1 and l[1].como == "subasta", "pociones sin Alquimia: a la subasta, no a un élite (" .. t .. ")")
  l = plan(929, 5)
  REVISA(#l == 1 and l[1].como == "subasta", "pociones: ni a abrir cofres (" .. textos(l) .. ")")
end)

PASO("P5 el botín, con lugar, peleas y tiempo", function()
  local l = plan(4306, 20) -- seda
  local t = textos(l)
  REVISA(t:find("de nivel %d+") and t:find(", a %d+ min") and tiene(t, "peleas"), "seda: dónde, cuántas peleas y cuánto (" .. t .. ")")
  local d = ir({ tipo = "objeto", item = 4306, cantidad = 20 })
  REVISA(d and tiene(t, Ru.Zona(d.map) or "?"), "la flecha va a donde dice el texto (" .. di(d) .. " / " .. t .. ")")
  -- Su enemigo: de su nivel, en un mapa al que se puede ir
  l = plan(12037, 10) -- carne misteriosa: antes, al interior de Uldaman
  t = textos(l)
  d = ir({ tipo = "objeto", item = 12037, cantidad = 10 })
  REVISA(d ~= nil and tiene(t, Ru.Zona(d.map) or "?"), "12037: hay flecha, y a donde dice (" .. di(d) .. " / " .. t .. ")")
  REVISA(not tiene(t, "muy fuerte"), "12037: de tu nivel (" .. t .. ")")
end)

PASO("P6 oficios y montura", function()
  local d = ir({ tipo = "prof", linea = 185, nivel = 300 })
  REVISA(d and d.map == 1446, "Cocina a 300: la misión de Artesano, en Tanaris (" .. di(d) .. ")")
  d = ir({ tipo = "prof", linea = 356, nivel = 300 })
  REVISA(d and d.map == 1445, "Pesca a 300: Nat Pagle, en el Marjal (" .. di(d) .. ")")
  local i = AlfaGuia.PasoVivo()
  REVISA(i ~= nil, "y la sigue en su guía")
  d = ir({ tipo = "prof", linea = 762, nivel = 1 })
  REVISA(d and d.map == 1429, "Equitación: el entrenador de los humanos, en Elwynn (" .. di(d) .. ")")
end)

PASO("P7 oro", function()
  local r = Cs.Oro(1000000)
  REVISA(r and #r.opciones >= 2, "hay opciones")
  local caza
  for i, o in ipairs(r.opciones) do
    if o.porHora then REVISA(o.porHora < 200000, ("%s: %s por hora no es posible a tu nivel"):format(o.titulo, tostring(o.porHora))) end
    if o.clave == "vender" then REVISA(i == 1, "vender lo que no usas, primero (va en " .. i .. ")") end
    if o.clave == "cazar" then caza = o end
  end
  REVISA(caza ~= nil, "ofrece cazar cerca")
  REVISA(caza and tiene(caza.titulo, "Arathi") and tiene(caza.titulo, "min"), "dice dónde y a cuánto (" .. tostring(caza and caza.titulo) .. ")")
end)

PASO("P8 lo del banco y lo que ya tienes", function()
  BOLSAS[4306], BANCO[4306] = 5, 7
  local m = Pl.NuevaMeta({ tipo = "objeto", item = 4306, cantidad = 20 })
  local _, a = Pl.Estado(m)
  REVISA(a == 12, "5 en las bolsas y 7 en el banco son 12 (" .. tostring(a) .. ")")
  local l = plan(4306, 20)
  local falta
  for _, q in ipairs(l) do if q.tipo ~= "traer" then falta = q.falta end end
  REVISA(falta == 8, "faltan 8 (" .. tostring(falta) .. ")")
  -- La guía cuenta lo que tienes: pide 20, no 8 (con 12 ya estaba «hecha» antes de empezar).
  ir({ tipo = "objeto", item = 4306, cantidad = 20, paso = "juntar", como = "tela" })
  local i, v = AlfaGuia.PasoVivo()
  REVISA(i ~= nil, "la guía de juntarlo no nace hecha")
  local o = v and v.objetivos and v.objetivos[1]
  REVISA(o and tiene(o.texto, "20"), "y pide 20 en total (" .. tostring(o and o.texto) .. ")")
  BOLSAS, BANCO = {}, {}
end)

PASO("P9 plantillas", function()
  local por = {}
  for _, x in ipairs(Pl.Plantillas()) do por[x.clave] = x end
  local m = por.mazmorra
  REVISA(m and tiene(m.texto, "Monasterio Escarlata") and tiene(m.texto, "min"), "la mazmorra de tu nivel, y a cuánto está (" .. tostring(m and m.texto) .. ")")
  m = por.montura
  REVISA(m and tiene(m.texto, "5 niveles"), "la montura: los niveles que faltan (" .. tostring(m and m.texto) .. ")")
  m = por.oficios
  REVISA(m and tiene(m.texto, "51 a 75") and tiene(m.texto, "122 a 150"), "tus oficios, desde donde vas (" .. tostring(m and m.texto) .. ")")
  local n = 0
  for _, x in pairs(por) do
    n = n + 1
    REVISA(#x.metas > 0, x.clave .. ": tiene metas")
    for _, mx in ipairs(x.metas) do REVISA(Pl.NuevaMeta(mx) ~= nil, x.clave .. ": todas sus metas se entienden") end
  end
  REVISA(n <= 5, "pocas (" .. n .. ")")
end)

PASO("P10 lo que escribes", function()
  Ru.OficiosGuia.Nombre = function(l) return ({ [185] = "Cocina", [186] = "Minería", [356] = "Pesca" })[l] or ("Oficio " .. l) end
  local r = Cs.Interpretar("Cocina a 225")
  REVISA(r and r.prof and r.prof.linea == 185 and r.prof.nivel == 225, "«Cocina a 225»")
  r = Cs.Interpretar("subir mineria hasta 150")
  REVISA(r and r.prof and r.prof.linea == 186 and r.prof.nivel == 150, "«subir mineria hasta 150» (sin acento)")
  r = Cs.Interpretar("nivel 40")
  REVISA(r and r.nivel == 40, "«nivel 40»")
  r = Cs.Interpretar("100 de oro")
  REVISA(r and r.oro == 1000000, "«100 de oro» sigue igual")
  r = Cs.Interpretar("40 barras de cobre")
  REVISA(r and r.cantidad == 40 and r.consulta == "barras de cobre", "«40 barras de cobre» sigue igual")
  r = Cs.Interpretar("manual de cocina")
  REVISA(r and not r.prof and r.consulta == "manual de cocina", "«manual de cocina» es un objeto")
end)

PASO("P11 un lugar lejos", function()
  local p = Pl.Nuevo("Lejos", { { tipo = "lugar", modo = "punto", mapa = 1446, x = 52, y = 28, nombre = "Gadgetzan" } })
  local m = p.metas[1]
  REVISA(Cs.DondeMeta and Cs.DondeMeta(m, true) ~= nil, "se sabe a cuánto está")
  local _, _, _, t = Pl.Estado(m)
  REVISA(tiene(t, "Tanaris") and tiene(t, "min"), "dice la zona y el tiempo (" .. tostring(t) .. ")")
  Pl.Borrar(p.id)
end)

PASO("en Ventormenta", function()
  en(unpack(VENTORMENTA))
  local d = ir({ tipo = "objeto", item = 2840, cantidad = 40, paso = "fundir", oficio = 186 })
  REVISA(d and d.map == 1453, "la forja, dentro de Ventormenta (" .. di(d) .. ")")
  local l = plan(2840, 40)
  local j = paso(l, "juntar")
  REVISA(j and tiene(Cs.TextoPaso(j), "Elwynn"), "el cobre, en Elwynn (" .. tostring(j and Cs.TextoPaso(j)) .. ")")
end)
limpiar()
PRUEBA_FIN()
