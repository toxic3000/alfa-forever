-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.1 (Enciclopedia): lo que sueltan los enemigos de cada zona y las búsquedas personalizadas.
--
-- Toxic, 11/12/2026: «que incluya mejoras, así como drop de ítems de los enemigos por zonas y búsquedas
-- personalizadas». Hasta la 1.7.0 había que abrir criatura por criatura para saber qué cae en una zona, y los
-- filtros se perdían al cerrar: no se podía repetir una búsqueda sin volver a armarla.
PRUEBA_AREA("1.7.1 botín por zona")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local N = AlfaNucleo
local E = NS_OF("Alfa_Enciclopedia")
local V, Cat, Zn, Bq = E.V, E.Cat, E.BotinZona, E.Busquedas
local AD = AlfaDatos
local PARAMOS, BALDIOS, VENTORMENTA, CORONAS = 1436, 1413, 1453, 1429

if not REVISA(type(AD.EnemigosDeZona) == "function" and Zn and Bq, "no hay enemigos por zona ni búsquedas guardadas") then PRUEBA_FIN() return end

C_Item.GetItemNameByID = function(id) return "Pieza " .. tostring(id) end
C_Item.IsItemDataCachedByID = function() return true end
local C0 = rawget(_G, "AlfaComercio")
-- (Pieza 2589, tejido de lino: 13 de cobre; una rara y cara; lo demás, 1)
rawset(_G, "AlfaComercio", setmetatable({ Valor = function(id) return { neto = id == 2589 and 1300 or 1, conocido = true } end }, { __index = C0 }))
local aqui = { PARAMOS, 50, 50 }
N.Cliente.PosicionEnMapa = function() return aqui[1], aqui[2], aqui[3] end

local function esperar(fn, tope)
  for _ = 1, tope or 4000 do if fn() then return true end RUN_TIMERS(1) end
  return fn() and true or false
end
-- (1.7.9, 50: la lista se busca por partes: lista = sin una busqueda a medias)
local function listo() return esperar(function() return V.Visible() and Cat.Listo(V.est.tipo) and V.est.pend == nil and #(V.est.resultados[V.est.tipo] or {}) > 0 and not (V.Buscando and V.Buscando()) end) end
local function filas() return V.est.resultados[V.est.tipo] or {} end
local function idDe(i) return Cat.Col(V.est.tipo).id[i] end
local function control(clave)
  for _, c in ipairs(V.barras[V.est.tipo].controles) do if c.alfaFiltro == clave then return c end end
end
local function elegir(clave, valor)
  local c = control(clave)
  if not REVISA(c, "no hay filtro «" .. clave .. "»") then return end
  FIRE(c, "OnClick", "LeftButton")
  local esta
  for _, o in ipairs(c.opciones or {}) do if o.valor == valor then esta = o end end
  REVISA(esta, "el filtro «" .. clave .. "» no trae " .. tostring(valor))
  E.K.CerrarMenu()
  c:SetValor(valor)
  c.alCambiar(valor)
  RUN_TIMERS(2)
  esperar(function() return not (V.Buscando and V.Buscando()) end)
  return esta
end

PASO("los datos: zonas y mazmorras con sus enemigos", function()
  AD.Cargar() AD.CargarBotin()
  local z, m = AD.ZonasConEnemigos()
  REVISA(#z >= 40 and #m >= 20, "pocas zonas: " .. #z .. " y " .. #m .. " mazmorras")
  local function tiene(ref, npc) for _, e in ipairs(AD.EnemigosDeZona(ref) or {}) do if e.id == npc then return e end end end
  REVISA(tiene(PARAMOS, 36) and tiene(PARAMOS, 449), "en los Páramos no está el gólem cosechador ni el matón Defias")
  REVISA(not tiene(PARAMOS, 3100), "un jabalí de Durotar salió en los Páramos")
  REVISA(tiene("m36", 644) and tiene("m36", 639), "en las Minas de la Muerte no están Rhahk'Zor ni VanCleef")
  REVISA(AD.EnemigosDeZona(VENTORMENTA) == nil or not tiene(VENTORMENTA, 68), "un guardia de Ventormenta salió de enemigo")
  print(("KPI E2: zonas con su botín completo a la mano: %d (+ %d mazmorras y bandas), antes 0"):format(#z, #m))
end)

PASO("el botín de una zona: cada objeto con la criatura que conviene", function()
  local ok
  AlfaEnciclopedia.BotinZona(PARAMOS)
  REVISA(listo(), "la lista de la zona no llegó")
  local r = Zn.Listo(PARAMOS)
  REVISA(r and r.total > 100, "pocos objetos: " .. tostring(r and r.total))
  local enCat = 0
  for _, i in ipairs(filas()) do
    local o = r.objetos[idDe(i)]
    if not REVISA(o, "salió un objeto que no cae en la zona: " .. tostring(idDe(i))) then break end
    ok = false
    for _, s in ipairs(AD.SueltaConLoVisto(o.npc).objetos) do if s.id == o.id and AD.PctBotin(s) == o.pct then ok = true end end
    if not REVISA(ok, "el % de " .. o.id .. " no es el de la criatura " .. o.npc) then break end
    enCat = enCat + 1
  end
  REVISA(enCat >= r.total * 0.95, "faltan objetos en la lista: " .. enCat .. " de " .. r.total)
  -- Lo más probable, primero.
  local antes = 101
  for _, i in ipairs(filas()) do
    local o = r.objetos[idDe(i)]
    local p = o.pct - (o.mision and 1000 or 0) -- (lo de misión, al final)
    if not REVISA(p <= antes, "no va de más a menos probable") then break end
    antes = p
  end
  -- La fila lo dice.
  local f = V.ui.lf.Lista.filas and V.ui.lf.Lista.filas[1]
  if REVISA(f and f:IsShown(), "no hay filas") then
    local o = r.objetos[idDe(filas()[1])]
    TIEMPO(1)
    REVISA(tostring(f.Linea:GetText()):find(E.Nombre("npc", o.npc), 1, true), "la fila no dice a quién cazar: " .. tostring(f.Linea:GetText()))
    REVISA(not o.mision, "lo primero de la zona es un objeto que solo cae con su misión")
    REVISA(f.pildoras[1] and f.pildoras[1]:IsShown(), "la fila no dice el %")
  end
end)

PASO("/alfa confirmar lo marca solo, con lo que vio", function()
  local p
  for _, x in ipairs(N.PuntosPorProbar()) do if x.id == "enciclopedia.zona" then p = x end end
  REVISA(p and p.estado == "si" and tostring(p.detalle):find("objetos", 1, true), "no quedó visto: " .. tostring(p and p.estado))
end)

PASO("filtros encima: mínimo, calidad o mejor y lo que más deja", function()
  local r = Zn.Listo(PARAMOS)
  local todos = #filas()
  elegir("minimo", 10)
  REVISA(#filas() > 0 and #filas() < todos, "«Cae 10 % o más» no filtró: " .. #filas() .. " de " .. todos)
  for _, i in ipairs(filas()) do if not REVISA(r.objetos[idDe(i)].pct >= 10, "pasó uno de menos de 10 %") then break end end
  elegir("minimo", false)
  elegir("calidad", "2+")
  for _, i in ipairs(filas()) do local q = Cat.Calidad(Cat.Col("objeto"), i) if not REVISA(q and q >= 2, "«o mejor» dejó pasar calidad " .. tostring(q)) then break end end
  elegir("calidad", false)
  elegir("orden", "deja")
  REVISA(idDe(filas()[1]) == 2589, "lo que más deja no va primero: " .. tostring(idDe(filas()[1])))
  -- Algo caro que suelta una criatura que sale una sola vez no va antes que lo de una que hay por toda la zona.
  local una, deja0
  for _, o in pairs(r.objetos) do if o.n == 1 and not o.mision and o.pct > 5 and not una then una = o end end
  if REVISA(una, "no hay con qué probarlo") then
    local V0, lino = AlfaComercio, r.objetos[2589]
    local caro = math.ceil(1300 * lino.pct * lino.cuantos / (una.pct * una.cuantos) * 2) -- (deja el doble que el lino por muerte)
    rawset(_G, "AlfaComercio", setmetatable({ Valor = function(id) return { neto = id == 2589 and 1300 or id == una.id and caro or 1, conocido = true } end }, { __index = C0 }))
    -- 1.8.4: lo que vale cada objeto se guarda al armar la zona (o.dejaV); con otros precios puestos a mano se vuelve a contar
    for _, o in pairs(r.objetos) do o.dejaV = nil end
    deja0 = Zn.Deja(una)
    REVISA(deja0 > Zn.Deja(r.objetos[2589]) and Zn.Ordenados(r, 1)[1].id == 2589, "manda a cazar una criatura que sale una vez: " .. Zn.Ordenados(r, 1)[1].id .. " antes que el lino; " .. una.id .. " de " .. una.npc)
    rawset(_G, "AlfaComercio", V0)
  end
  -- Al quitar la zona, el orden por dinero no tiene sentido y se va con ella.
  elegir("zona", false)
  local f = V.est.filtros.objeto
  REVISA(f.orden == nil and f.minimo == nil and not control("orden"):IsShown(), "sin zona, el orden y el mínimo se quedaron puestos")
end)

PASO("guardar una búsqueda con un clic, repetirla y olvidarla", function()
  AlfaEnciclopedia.BotinZona(PARAMOS) listo()
  elegir("calidad", "2+")
  elegir("minimo", 1)
  local n, primera = #filas(), idDe(filas()[1])
  local boton = V.barras.objeto.controles[1]
  local function menu(valor)
    V.MenuBusquedas(boton)
    for _, o in ipairs(AlfaKitMenu.lista.datos or {}) do
      if o.valor == valor or (type(valor) == "string" and o.texto == valor) then
        if o.apagada then E.K.CerrarMenu() return "apagada" end
        local fn = AlfaKitMenu.alElegir
        E.K.CerrarMenu() fn(o.valor, o) return o
      end
    end
    E.K.CerrarMenu()
  end
  REVISA(type(menu("guardar")) == "table" and #Bq.Tuyas() == 1, "no se guardó")
  local b = Bq.Tuyas()[1]
  REVISA(b and b.nombre:find("o mejor", 1, true) and b.nombre:find(E.Zona(PARAMOS), 1, true), "su nombre no dice lo que busca: " .. tostring(b and b.nombre))
  REVISA(Bq.Guardar({ tipo = "objeto", texto = "", filtros = V.est.filtros.objeto, nombre = "x" }) == false, "guardó la misma dos veces")
  V.QuitarFiltrosDe("objeto") listo()
  REVISA(#filas() > n, "quitar los filtros no los quitó")
  REVISA(control("calidad"):Valor() == false and control("zona"):Valor() == false, "los filtros se quedaron dibujados")
  V.Cerrar()
  V.UsarBusqueda(b) listo()
  REVISA(#filas() == n and idDe(filas()[1]) == primera, "repetirla no da lo mismo: " .. #filas() .. " y eran " .. n)
  REVISA(control("calidad"):Valor() == "2+" and control("zona"):Valor() == PARAMOS, "al repetirla, los filtros no se ven puestos")
  REVISA(control("minimo"):IsShown(), "un filtro puesto quedó escondido en «Más filtros»")
  REVISA(type(menu("olvidar")) == "table" and #Bq.Tuyas() == 0, "no se pudo olvidar")
  REVISA_GUARDADO("con una búsqueda guardada")
end)

PASO("el tope y lo vacío", function()
  REVISA(select(2, Bq.Guardar({ tipo = "objeto", texto = "", filtros = {}, nombre = "nada" })) == "vacia", "guardó una búsqueda vacía")
  for k = 1, Bq.TOPE do Bq.Guardar({ tipo = "objeto", texto = "palabra " .. k, filtros = {}, nombre = "b" .. k }) end
  REVISA(#Bq.Tuyas() == Bq.TOPE, "no caben " .. Bq.TOPE)
  REVISA(select(2, Bq.Guardar({ tipo = "objeto", texto = "otra", filtros = {}, nombre = "otra" })) == "llena", "pasó del tope")
  N.Datos("enciclopedia").busquedas = { { tipo = "noexiste", nombre = "rota" }, 7 }
  REVISA(#Bq.Tuyas() == 0, "una búsqueda rota se quedó")
end)

PASO("«Donde estoy» va contigo, también en una mazmorra; los enemigos, por nivel", function()
  V.UsarBusqueda(Bq.LISTAS[2]) listo()
  REVISA(Zn.Ref("aqui") == PARAMOS and V.est.filtros.objeto.zona == "aqui", "no es donde estás")
  local n = #filas()
  aqui[1] = BALDIOS
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  esperar(function() return Zn.Listo(BALDIOS) ~= nil and V.est.pend == nil end)
  REVISA(#filas() > 0 and #filas() ~= n and Zn.Listo(BALDIOS).objetos[idDe(filas()[1])], "al cambiar de zona la lista no cambió")
  V.UsarBusqueda(Bq.LISTAS[5]) listo()
  local antes = 0
  for _, i in ipairs(filas()) do
    local nv = AD.Info(idDe(i)).nivelMin
    if not REVISA(nv >= antes, "los enemigos no van por nivel") then break end
    antes = nv
  end
  local I0, G0 = IsInInstance, GetInstanceInfo
  IsInInstance = function() return true, "party" end
  GetInstanceInfo = function() return "Minas", "party", 1, "", 5, 0, false, 36 end
  V.UsarBusqueda(Bq.LISTAS[2]) esperar(function() return Zn.Listo("m36") ~= nil and V.est.pend == nil end)
  REVISA(Zn.Ref("aqui") == "m36" and Zn.Listo("m36").objetos[5187], "en las Minas no sale el martillo de Rhahk'Zor")
  IsInInstance, GetInstanceInfo = I0, G0
  aqui[1] = PARAMOS
end)

PASO("la ficha de la zona: lo que sueltan y quiénes son", function()
  V.Abrir({ kind = "zone", id = CORONAS })
  esperar(function() return Zn.Listo(CORONAS) ~= nil and V.est.ficha and V.est.ficha.acciones.botinZona ~= nil end)
  local s = {}
  for _, x in ipairs(V.est.ficha and V.est.ficha.secciones or {}) do s[x.clave] = x end
  REVISA(s.caeAqui and #s.caeAqui.filas > 5 and s.caeAqui.filas[1].valor:find("%%"), "no dice lo que sueltan")
  REVISA(s.enemigos and #s.enemigos.filas > 5, "no dice quiénes son")
  local boton
  for _, f in ipairs(ALL_FRAMES()) do local t = rawget(f, "Texto") if f:IsVisible() and type(t) == "table" and t.GetText and t:GetText() == "Todo lo que cae aquí" then boton = f end end
  if REVISA(boton, "no hay botón «Todo lo que cae aquí»") then
    FIRE(boton, "OnClick", "LeftButton") listo()
    REVISA(V.est.tipo == "objeto" and V.est.filtros.objeto.zona == CORONAS, "el botón no llevó a la lista de la zona")
  end
end)

PASO("con la lista abierta: subir de nivel o dejarla abierta un rato no la deja muda", function()
  AlfaEnciclopedia.BotinZona(PARAMOS) listo()
  local n = #filas()
  FIRE_EVENT("PLAYER_LEVEL_UP", 12)
  listo()
  REVISA(#filas() == n and Zn.Listo(PARAMOS), "al subir de nivel la lista quedó en " .. #filas() .. " de " .. n)
  local r, G0 = Zn.Listo(PARAMOS), GetTime
  GetTime = function() return G0() + Zn.DURA + 60 end
  REVISA(Zn.Listo(PARAMOS) == r, "con la ventana abierta olvidó la zona")
  V.Cerrar()
  AlfaEnciclopedia.BotinZona(PARAMOS) listo()
  REVISA(Zn.Listo(PARAMOS) and Zn.Listo(PARAMOS) ~= r and #filas() == n, "al volver a abrirla no la puso al día")
  GetTime = G0
end)

PASO("lo nuevo de Forever: lo que cazaste tú cuenta en su zona", function()
  local d = N.Aprende.Datos()
  local L0 = AD.Lugares
  d.b[250777] = { k = 12, [818] = 6 }
  AD.Lugares = function(ref, ...) if ref == 250777 then return { { map = PARAMOS, x = 40, y = 40 } } end return L0(ref, ...) end
  Zn.Olvidar()
  local ok
  Zn.Preparar(PARAMOS, function(x) ok = x end)
  esperar(function() return ok ~= nil end)
  local r = Zn.Listo(PARAMOS)
  local visto
  for _, e in ipairs(r and r.enemigos or {}) do if e.id == 250777 then visto = e.visto end end
  REVISA(visto and r.objetos[818], "la criatura de Forever que cazaste no cuenta")
  d.b[250777], AD.Lugares = nil, L0
  Zn.Olvidar()
end)

PASO("un lugar sin enemigos lo dice; en combate no carga ni truena", function()
  aqui[1] = VENTORMENTA
  V.UsarBusqueda(Bq.LISTAS[2])
  esperar(function() return Cat.Listo("objeto") and V.est.pend == nil end)
  local s = V.VacioSin("objeto", true)
  REVISA(#filas() > 0 or s.texto:find("no conozco enemigos", 1, true), "sin enemigos no explica por qué: " .. tostring(s.texto))
  aqui[1] = PARAMOS
  V.QuitarFiltrosDe("objeto")
end)

PASO("ordenada por dinero, cada fila dice cuánto deja", function()
  local C0, N0 = rawget(_G, "AlfaComercio"), E.Nombre
  E.Nombre = function(kind, id, ...) if kind == "npc" then return "Capataz Zarpa Río" end return N0(kind, id, ...) end -- (un nombre de los del juego)
  rawset(_G, "AlfaComercio", setmetatable({ Valor = function(id) return { neto = 12345, conocido = true } end }, { __index = C0 }))
  aqui[1] = PARAMOS
  V.UsarBusqueda(Bq.LISTAS[3]) listo() TIEMPO(1)
  local vistas = 0
  for _, f in pairs(V.ui.lf.Lista.filas) do
    if f:IsShown() and tostring(f.Linea:GetText()) ~= "" then
      vistas = vistas + 1
      REVISA(f.pildoras[2] and f.pildoras[2]:IsShown(), "una fila no dice cuánto deja: " .. tostring(f.Nombre:GetText()) .. " | " .. tostring(f.Linea:GetText()))
    end
  end
  REVISA(vistas > 5, "no hay filas que revisar: " .. vistas)
  E.Nombre = N0
  rawset(_G, "AlfaComercio", C0)
  V.QuitarFiltrosDe("objeto")
end)

PASO("sin tirones: la zona más grande, por pedazos", function()
  Zn.Olvidar()
  local D0, peor = debugprofilestop, 0
  local t0 = D0()
  local ok
  Zn.Preparar(BALDIOS, function(x) ok = x end)
  while ok == nil do local a = D0() RUN_TIMERS(1) peor = math.max(peor, D0() - a) end
  local a = D0()
  V.UsarBusqueda({ tipo = "objeto", texto = "", filtros = { zona = BALDIOS, orden = "deja" } })
  print(("MEDIDA E2: Los Baldíos armada en %.0f ms; el pedazo más largo %.1f ms; filtrar y ordenar %.1f ms"):format(a - t0, peor, D0() - a))
end)

PASO("las fotos", function()
  SNAPSHOTS = SNAPSHOTS or {}
  local function foto(nombre)
    local entries, l, b, w, h = DUMP(AlfaEnciclopediaVentana)
    SNAPSHOTS[nombre] = { entries = entries, l = l, b = b, w = w, h = h }
  end
  AlfaEnciclopedia.BotinZona(PARAMOS) listo() V.ui.lf:Elegir(1) TIEMPO(1)
  foto("171-botin-zona")
  V.Abrir({ kind = "zone", id = PARAMOS }) TIEMPO(3)
  foto("171-ficha-zona")
  V.Cerrar()
  Bq.Guardar({ tipo = "objeto", texto = "", filtros = { zona = PARAMOS, calidad = "2+", orden = "probable" }, nombre = "Páramos de Poniente · Poco común o mejor" })
  V.UsarBusqueda(Bq.LISTAS[3]) listo()
  N.Datos("enciclopedia").masFiltros = true
  V.MenuBusquedas(V.barras.objeto.controles[1]) TIEMPO(1)
  foto("171-busquedas-menu")
  local entries, l, b, w, h = DUMP(AlfaKitMenu)
  SNAPSHOTS["171-busquedas-lista"] = { entries = entries, l = l, b = b, w = w, h = h }
  E.K.CerrarMenu()
  V.Cerrar()
end)

PASO("el ratón sigue siendo del jugador", function()
  rawset(_G, "AlfaComercio", C0)
  TIEMPO(5)
  RATON_LIMPIO("al final")
end)
PRUEBA_FIN()
