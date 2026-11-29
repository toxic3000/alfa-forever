-- Prueba de la 1.5.0 (paquete 5, Recolección): sin otros addons, a pedido y más lista.
--
-- Meta de la 1.5.0: nada de GatherLite (su base y su catálogo se fueron) y nada
-- del motor en Recolección. Lo que se revisa:
--   sin GatherLite  el catálogo es de Alfa (nombres, niveles de la regla del juego,
--                   el objeto de las bases); no hay M.BASE; lo que solo tiene
--                   Forever se aprende al recolectarlo
--   O60             los puntos (Alfa_Recoleccion_Nodos) se cargan a pedido: lo que
--                   sabe dónde hay nodos sale del índice chico; en combate no se carga
--   O61             el índice de una zona trae cada punto de la base, sin repetidos
--   C56             «Llévame» pesa lo probable (la plata pocas veces en un punto)
--   R55             las zonas que completa AlfaDatos salen «sin ver aún» y con ruta
--   R56             lo que salió vacío pesa menos al armar la ruta
--   O63             el minimapa no mueve un pin si no cambió de píxel
--   sin motor       el banco y el instructor (propios), la meta de juntar (AlfaGuia
--                   o el destino de la flecha), el clic en la flecha (N.Viaje.OtroLugar)
PRUEBA_AREA("1.5.0 recolección")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local M = NS_OF("Alfa_Recoleccion")
local R, Ll, Ruta = M and M.R, M and M.Llevar, M and M.Ruta
local Cl = N.Cliente

local function con(t, campos, fn)
  local antes = {}
  for k, v in pairs(campos) do antes[k] = { v = t[k] } t[k] = v end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do t[k] = a.v end
  if not ok then error(e, 0) end
end

-- (antes de que algo pida los puntos)
-- El mundo del banco (como prueba_147_recoleccion): cada mapa es un cuadro de 4000 x 4000 yardas
-- en su propio continente. Con él, los bordes de las zonas se vuelven a medir.
local function mundo(mapa, x, y) if type(mapa) == "number" then return mapa, (y or 0) * 40, (x or 0) * 40 end end
local function conMundo(campos, fn)
  campos.MapaAMundo = mundo
  R.OlvidarLimites() R.OlvidarIndices()
  local ok, e = pcall(con, Cl, campos, fn)
  R.OlvidarLimites() R.OlvidarIndices()
  if not ok then error(e, 0) end
end

local aPedido = PY_ADDON_EXISTS and PY_ADDON_EXISTS("Alfa_Recoleccion_Nodos") == "1"

PASO("sin GatherLite: el catálogo es de Alfa", function()
  REVISA(M.BASE == nil, "sigue la base de GatherLite (M.BASE)")
  REVISA(type(M.GRUPOS) == "table" and #M.GRUPOS >= 60, "el catálogo trae muy pocos recursos: " .. tostring(M.GRUPOS and #M.GRUPOS))
  local cobre = M.GRUPOS[M.porClave.copper_vein or 0]
  REVISA(cobre and cobre.es == "Filón de cobre" and cobre.en == "Copper Vein", "el filón de cobre no tiene su nombre")
  REVISA(cobre and cobre.item == 2770, "el filón de cobre no da su mena (el objeto, de las bases)")
  local plata = M.GRUPOS[M.porClave.silver_vein or 0]
  REVISA(plata and type(plata.niveles) == "table" and plata.niveles[1] == 75 and plata.niveles[4] == 175,
    "los niveles de la plata no siguen la regla del juego (75, +25, +50, +100)")
  local sin = {}
  for _, gr in ipairs(M.GRUPOS) do
    if gr.alias then sin[#sin + 1] = gr.clave end
    if not gr.aprendido and #gr.ids == 0 then sin[#sin + 1] = gr.clave .. " (sin ids)" end
  end
  REVISA(#sin == 0, "recursos con datos de fuera o sin ids: " .. table.concat(sin, ", "))
  REVISA(R.Nombre(M.porClave.peacebloom) == "Flor de paz", "el nombre de la flor de paz no sale")
end)

PASO("O60: los puntos se cargan a pedido (nunca en combate)", function()
  REVISA(M.BASE_ALFA == nil and aPedido, "los puntos de la base no van en un paquete a pedido (Alfa_Recoleccion_Nodos, LoadOnDemand)")
  -- Sin cargarlos, se sabe dónde hay nodos (el índice chico).
  local base, _, zonas = R.Conteos()
  REVISA(base > 20000 and zonas > 30, ("el índice chico no cuenta los puntos: %s puntos, %s zonas"):format(tostring(base), tostring(zonas)))
  REVISA(R.EsConocido(1433), "Elwynn no sale como zona con nodos sin cargar la base")

  -- En combate no se carga: el índice sale sin la base y se rehace al llegar.
  -- (si el minimapa ya la pidió, se suelta para probarlo desde cero)
  if R.BaseCargada() and R.SoltarBase then R.SoltarBase() LOADED["Alfa_Recoleccion_Nodos"] = nil end
  REVISA(not R.BaseCargada(), "no se pudo probar la carga desde cero")
  local idx
  con(_G, { InCombatLockdown = function() return true end }, function()
    REVISA(R.CargarBase() == nil, "la base se cargó en pleno combate")
    idx = R.Indice(1433)
  end)
  REVISA(idx and idx.sinBase, "el índice armado en combate no sabe que le falta la base")
  REVISA(R.CargarBase(true) ~= nil, "fuera de combate la base no se cargó")
  REVISA(LOADED["Alfa_Recoleccion_Nodos"], "no se cargó el paquete a pedido")
  local idx2 = R.Indice(1433)
  REVISA(idx2 ~= idx and idx2.n > idx.n and not idx2.sinBase, "al llegar la base, el índice de la zona no se rehízo")
end)

PASO("O61: el índice trae cada punto de la base, sin repetidos", function()
  local b = R.CargarBase(true)
  if not b then return end
  local mapa = 1429
  local esperado = 0
  for oid, porMapa in pairs(b) do
    if porMapa[mapa] and M.porObjeto[oid] then esperado = esperado + #R.PuntosDe(porMapa[mapa]) / 2 end
  end
  local idx, lim
  conMundo({}, function()
    idx = R.Indice(mapa)
    lim = R.Limites(mapa)
  end)
  REVISA(lim ~= nil, "sin los bordes de la zona no se puede medir")
  local deBase = 0
  for i = 1, idx.n do if idx.base[i] then deBase = deBase + 1 end end
  REVISA(deBase == esperado, ("Elwynn: %d puntos de la base en el índice, la base trae %d"):format(deBase, esperado))
  -- Ningún par del mismo recurso a menos de 3 yd (la herramienta junta a 5).
  local dobles = 0
  if lim then
    for i = 1, math.min(idx.n, 400) do
      for j = i + 1, math.min(idx.n, 400) do
        if idx.g[i] == idx.g[j] then
          local dx, dy = (idx.x[i] - idx.x[j]) * lim.ancho, (idx.y[i] - idx.y[j]) * lim.alto
          if dx * dx + dy * dy < 9 then dobles = dobles + 1 end
        end
      end
    end
  end
  REVISA(dobles == 0, "puntos repetidos del mismo recurso en Elwynn: " .. dobles)
end)

PASO("C56: «Llévame» pesa lo probable", function()
  REVISA(type(M.ESPERADO_ALFA) == "table" and type(M.ESPERADO_ALFA.silver_vein) == "table", "falta lo probable de las bases (ESPERADO_ALFA)")
  REVISA(type(M.EN_LUGAR_ALFA) == "table" and M.EN_LUGAR_ALFA.silver_vein and (M.EN_LUGAR_ALFA.silver_vein.tin_vein or 0) > 0,
    "falta cuánto trae el estaño de plata (EN_LUGAR_ALFA)")
  -- Dos zonas inventadas: muchos puntos que casi nunca son plata contra pocos que casi siempre.
  local zonas, esp, cuentas = M.ZONAS_ALFA, M.ESPERADO_ALFA, nil
  local plata = M.GRUPOS[M.porClave.silver_vein]
  local oid = plata.ids[1]
  local antesZ, antesE = zonas[oid], esp.silver_vein
  zonas[oid] = { [1426] = 100, [1436] = 20 }
  esp.silver_vein = { [1426] = 4, [1436] = 15 }
  local orden
  local ok, e = pcall(function()
    con(Ll, { Completar = function() return {} end }, function()
      Ll.OlvidarCompletas()
      local lista = Ll.Zonas({ claves = { "silver_vein" }, anfitriones = {}, nivel = 30, faccion = "A", actual = 1, pos = false })
      orden = {}
      for _, z in ipairs(lista) do if z.mapa == 1426 or z.mapa == 1436 then orden[#orden + 1] = z.mapa end end
    end)
  end)
  zonas[oid], esp.silver_vein = antesZ, antesE
  Ll.OlvidarCompletas()
  REVISA(ok, tostring(e))
  REVISA(orden and orden[1] == 1436, "ganó la zona con más puntos y no la que más plata da: " .. table.concat(orden or {}, ", "))
end)

PASO("R55: las zonas que completa AlfaDatos salen «sin ver aún» y con ruta", function()
  local hierro = M.GRUPOS[M.porClave.iron_deposit]
  local oid = hierro.ids[1]
  -- Una zona de la Alianza donde la base no tiene hierro; AlfaDatos dice que sí.
  local ZONA
  for _, mapa in ipairs({ 1438, 1429, 1426, 1433, 1439 }) do
    local hay = false
    for _, i in ipairs(hierro.ids) do if M.ZONAS_ALFA[i] and M.ZONAS_ALFA[i][mapa] then hay = true end end
    if not hay and Ll.ZONAS[mapa] then ZONA = mapa break end
  end
  REVISA(ZONA ~= nil, "no hay zona sin hierro para probar")
  if not ZONA then return end
  local AD = AlfaDatos
  local pts = {}
  for k = 1, 6 do pts[k] = { map = ZONA, x = 30 + k * 5, y = 40 + k * 3, r = 0 } end
  local motivo, z, idx
  con(AD, { Listo = function() return true end, Lugares = function(ref) return ref == -oid and pts or {} end }, function()
    Ll.OlvidarCompletas()
    local t = Ll.Puntos("iron_deposit")
    REVISA((t[ZONA] or 0) == 6, "la zona no entró con los 6 puntos de AlfaDatos: " .. tostring(t[ZONA]))
    for _, x in ipairs(Ll.Zonas({ claves = { "iron_deposit" }, anfitriones = {}, nivel = 20, faccion = "A", actual = 1 })) do
      if x.mapa == ZONA then z = x end
    end
    motivo = z and Ll.Motivo(z, { claves = { "iron_deposit" } })
    idx = R.Indice(ZONA)
  end)
  REVISA(z and z.sinVer, "la zona completada no dice «sin ver aún»")
  REVISA(motivo and motivo:find("no los has visto aún", 1, true), "el motivo no dice que ahí no los has visto: " .. tostring(motivo))
  local hay = 0
  for i = 1, idx.n do if idx.g[i] == M.porClave.iron_deposit then hay = hay + 1 end end
  REVISA(hay >= 6, "los puntos completados no entraron al índice (no se puede armar la ruta): " .. hay)
  Ll.OlvidarCompletas()
end)

PASO("R56: lo que salió vacío pesa menos", function()
  local mapa = 1433
  REVISA(R.PesoVacio(mapa, 100, 100) == 1, "un lugar nuevo no vale 1")
  R.AnotarVacio(mapa, 100, 100)
  R.AnotarVacio(mapa, 101, 102)
  local p = R.PesoVacio(mapa, 100, 100)
  REVISA(p < 0.4, "dos veces vacío y todavía pesa " .. p)
  R.AnotarLleno(mapa, 100, 100)
  REVISA(R.PesoVacio(mapa, 100, 100) > p, "recolectar ahí no le devolvió peso")
  -- Con dos paradas casi igual de cerca, la que suele estar vacía va después.
  local lista = { { wx = 100, wy = 100, peso = R.PesoVacio(mapa, 100, 100) }, { wx = 102, wy = 100, peso = 1 }, { wx = 900, wy = 900, peso = 1 } }
  local out = Ruta.MasCercanas(lista, 1, 90, 100)
  REVISA(out[1] == lista[2], "la ruta empezó por la parada que suele estar vacía")
  N.Datos("recoleccion").vacios = nil
end)

PASO("lo que solo tiene Forever se aprende al recolectarlo", function()
  local oid = 900001
  REVISA(M.porObjeto[oid] == nil, "el objeto de prueba ya era conocido")
  local g = R.AprenderRecurso(oid, "mineria", "Filón de prueba", { [2770] = 2, [2835] = 1 })
  REVISA(g and M.GRUPOS[g].aprendido and M.GRUPOS[g].item == 2770, "no quedó como recurso aprendido con su objeto")
  REVISA(R.Nombre(g) == "Filón de prueba", "el aprendido no lleva el nombre del juego")
  local D = N.Datos("recoleccion")
  REVISA(D.recursos and D.recursos[oid] and D.recursos[oid].t == "mineria", "lo aprendido no se guardó")
  D.recursos[oid] = nil
end)

PASO("O63: el minimapa no mueve un pin si no cambió de píxel", function()
  local Mini = M.Mini
  if not (Mini and Mini.Dibujar and N.Pines) then REVISA(false, "falta el minimapa de Recolección") return end
  R.CargarBase(true)
  local x0, wy = 2400, 1600
  conMundo({ PosicionJugador = function() return 1429, x0, wy end }, function()
    REVISA(R.Limites(1429) ~= nil, "sin los bordes de Elwynn")
    Mini.Dibujar(true)
    local antes = Mini.movidas or 0
    x0 = x0 + 0.001 -- (menos de un píxel)
    Mini.Dibujar(false)
    REVISA((Mini.movidas or 0) == antes, "pines movidos sin cambiar de píxel: " .. ((Mini.movidas or 0) - antes))
    x0 = x0 + 25
    Mini.Dibujar(false)
    REVISA((Mini.movidas or 0) > antes, "al caminar 25 yd ningún pin se movió")
    REVISA(antes > 0, "no se dibujó ningún pin en el minimapa (la prueba no prueba nada)")
  end)
end)

PASO("sin motor: el banco y el instructor más cercanos", function()
  -- En Ventormenta (mundo: 0, -8900, 620) la Alianza va a su banco; la Horda no.
  local puesto
  con(Cl, { PosicionJugador = function() return 0, -8900, 620 end, Jugador = function() return { faction = "Alliance", level = 20 } end }, function()
    local s = Ll.Servicio("banco")
    REVISA(s and s.yardas < 200, "en Ventormenta no halló el banco de al lado: " .. tostring(s and s.yardas))
  end)
  con(Cl, { PosicionJugador = function() return 0, -8900, 620 end, Jugador = function() return { faction = "Horde", level = 20 } end }, function()
    local s = Ll.Servicio("banco")
    REVISA(not s or s.yardas > 400, "a la Horda la mandó al banco de Ventormenta")
  end)
  con(Cl, { PosicionJugador = function() return 0, -8900, 620 end, Jugador = function() return { faction = "Alliance", level = 20 } end }, function()
    con(N.Viaje, { Destino = function(m, x, y, e) puesto = { m, x, y, e } return puesto end, Empezar = function() end }, function()
      con(AlfaDatos, { EnMapa = function() return 1453, 50, 50 end }, function()
        REVISA(Ll.IrServicio("mineria", "Instructor") == true, "no llevó al instructor de minería")
      end)
    end)
  end)
  REVISA(puesto and puesto[1] == 1453, "la flecha no fue al instructor")
end)

PASO("sin motor: la meta de juntar y el clic en la flecha", function()
  local Ju = M.Junta
  con(_G, { AlfaGuia = { Destino = function() return { kind = "collect", item = 2770, count = 5 } end, Actual = function() return { id = "g" } end } }, function()
    local goal = Ju.MetaDeAhora()
    REVISA(goal and goal.item == 2770, "con AlfaGuia no halló la meta de juntar mena de cobre")
  end)
  con(N.Viaje, { DestinoActual = function() return { kind = "collect", item = 2771 } end }, function()
    con(_G, { AlfaGuia = false }, function()
      local goal = Ju.MetaDeAhora()
      REVISA(goal and goal.item == 2771, "sin AlfaGuia no leyó la meta del destino de la flecha")
    end)
  end)
  -- La ruta guía: la flecha lee su clic de N.Viaje.OtroLugar (no del motor).
  local nav = A and A.Nav
  local navOtro = nav and nav.OtroLugar
  local antes = N.Viaje.OtroLugar
  REVISA(Ruta.Gancho ~= nil, "la ruta no tiene su gancho de la flecha")
  -- (tomarlo: guiar una ruta)
  local ok, por, hecho
  conMundo({ PosicionJugador = function() return 1429, 2000, 2000 end }, function()
    ok, por = Ruta.Crear("hierbas", nil, 1429)
    for _ = 1, 80 do if not Ruta.Calculando() then break end TIEMPO_CORTO(0.2) end
    if ok and Ruta.Actual() then
      hecho = true
      Ruta.Guiar()
      REVISA(N.Viaje.OtroLugar == Ruta.Gancho, "guiando, el clic en la flecha no es de la ruta (N.Viaje.OtroLugar)")
      REVISA(not nav or nav.OtroLugar == navOtro, "la ruta escribió en el motor (Nav.OtroLugar)")
      Ruta.Borrar()
      REVISA(N.Viaje.OtroLugar == antes, "al parar, el clic en la flecha no volvió a como estaba")
    end
  end)
  REVISA(hecho, "no se pudo armar una ruta en Elwynn: " .. tostring(por))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
