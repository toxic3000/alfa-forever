-- banco: BANCO_FIEL=1
-- Prueba de la 1.5.5: la capa de datos (equipo E, segunda ronda; docs/notas-1.5.5/datos.md).
--
-- Lo que vio Toxic (Alianza, nivel 35, Casco Antiguo de Ventormenta): «Compra 5 de Agua…»
-- lo mandaba a un comerciante de Villanorte, a casi 600 yd en recta (2494 yd caminando), con uno
-- a unos pasos. Y en los planes: la serviola «se junta» sin decir que se pesca ni dónde, «3 lotos
-- negros, unos 2 nodos», «5 cristales arcanos, unos 3 nodos», y una vuelta «por los 0 lugares».
-- Aquí, con los datos reales de Alfa (los paquetes de dist) y los mapas reales (BANCO_FIEL):
--   NAV1/PL6  AlfaDatos.FuentesDe(159).vende trae a TODOS los que venden agua (eran los 15 de id
--             más bajo) y el más cercano a Casco Antiguo está a unos pasos.
--   NAV8      AlfaDatos.MejorFuente mira dónde estás: el comerciante de al lado, no un botín al
--             100 % en otra zona; otro lugar, otro comerciante; sin saber dónde estás, comprar.
--   PL3       los peces: AlfaDatos.Pesca(área) con su zona y la Pesca que pide (la de su zona si el
--             área no trae); AlfaDatos.DondePescar(objeto) con zona, mapa y si te alcanza tu Pesca.
--   PL16-22   lo que Alfa leyó en Forever gana a lo clásico: el botín que viste, el lugar de un PNJ
--             que Forever movió, los reactivos y el gris de una receta que leyó Comercio.
--   PL8       el ritmo de UN recurso (AlfaRecoleccion.RitmoDe): el cristal arcano sale de pocas
--             vetas, el loto negro se turna con otras hierbas.
--   PL13      «Llévame» a juntar nunca arma una vuelta sin lugares: si la zona elegida no tiene,
--             la siguiente que sí (y lo dice).
PRUEBA_AREA("1.5.5 datos")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local AD = rawget(_G, "AlfaDatos")
local M = NS_OF("Alfa_Recoleccion")
local Ll, Ruta = M and M.Llevar, M and M.Ruta
local function MIDE(...) print("MIDE: " .. string.format(...)) end
local function con(t, campos, fn)
  local antes = {}
  for k, v in pairs(campos) do antes[k] = { v = t[k] } t[k] = v end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do t[k] = a.v end
  if not ok then error(e, 0) end
end

-- Casco Antiguo de Ventormenta (76.3, 53.8), donde estaba Toxic; Alianza, nivel 35.
local CASCO = { c = 0, wx = -8619.0, wy = 397.2 }
local VILLADORADA = { c = 0, wx = -9461.0, wy = 40.0 } -- la posada de Villadorada (Elwynn)
local function ponerme(p) FIEL_POSICION(p.c, p.wx, p.wy) end
UnitFactionGroup = function() return "Alliance", "Alianza" end
UnitRace = function() return "Humano", "Human", 1 end
UnitLevel = function() return 35 end
GetUnitSpeed = function() return 0, 7, 7, 4.72 end
ponerme(CASCO)

-- La distancia en recta del lugar más cercano de un PNJ a un punto (yardas | nil).
local function yardasA(ref, p)
  local dm
  for _, w in ipairs(AD.Mundo(ref)) do
    if w.c == p.c then
      local d = math.sqrt((w.wx - p.wx) ^ 2 + (w.wy - p.wy) ^ 2)
      if not dm or d < dm then dm = d end
    end
  end
  return dm
end
local function masCercanoEnRecta(lista, p)
  local mejor, dm
  for _, ref in ipairs(lista or {}) do
    local d = yardasA(ref, p)
    if d and (not dm or d < dm) then mejor, dm = ref, d end
  end
  return mejor, dm
end

PASO("NAV1: todos los que venden agua, y el más cercano está a unos pasos", function()
  REVISA(AD and AD.Cargar and AD.Cargar(), "no cargó Alfa_Datos")
  REVISA(AD.CargarObjetos and AD.CargarObjetos(), "no cargó Alfa_Datos_Objetos")
  local f = AD.FuentesDe(159)
  REVISA(f and #f.vende >= 150, "el catálogo trae solo " .. tostring(f and #f.vende) .. " de los que venden agua (eran 15 de 192)")
  local npc, d = masCercanoEnRecta(f and f.vende, CASCO)
  MIDE("agua: %d comerciantes; el más cercano a Casco Antiguo, PNJ %s a %.0f yd", f and #f.vende or 0, tostring(npc), d or -1)
  REVISA(d and d < 100, "el comerciante de agua más cercano a Casco Antiguo está a " .. tostring(d and math.floor(d)) .. " yd (PNJ " .. tostring(npc) .. "): el de Villanorte, no el de al lado")
  -- Otros que se recortaban: el pico de minero y el hilo basto.
  for _, item in ipairs({ 2901, 2320 }) do
    local g = AD.FuentesDe(item)
    REVISA(g and #g.vende > 15, "el objeto " .. item .. " sigue con " .. tostring(g and #g.vende) .. " comerciantes")
  end
  -- AD.VendedoresDe junta catálogo y objetos de misión, sin repetir.
  local v = AD.VendedoresDe and AD.VendedoresDe(159) or {}
  local ya, rep = {}, false
  for _, x in ipairs(v) do if ya[x] then rep = true end ya[x] = true end
  REVISA(#v >= #(f and f.vende or {}) and not rep, "AlfaDatos.VendedoresDe(159) no trae a todos sin repetir")
end)

PASO("NAV8: MejorFuente mira dónde estás (el comerciante de al lado, no un botín lejos)", function()
  ponerme(CASCO)
  local m = AD.MejorFuente(159)
  local d = m and m.tipo == "vende" and yardasA(m.id, CASCO) or nil
  MIDE("MejorFuente(159) desde Casco Antiguo: %s %s a %s yd (%s s, medido: %s)", tostring(m and m.tipo), tostring(m and m.id),
    tostring(d and math.floor(d)), tostring(m and m.total and math.floor(m.total)), tostring(m and m.medido))
  REVISA(m and m.tipo == "vende", "MejorFuente(159) no dice comprar: " .. tostring(m and m.tipo) .. " " .. tostring(m and m.id))
  REVISA(d and d < 100, "MejorFuente(159) manda a un comerciante a " .. tostring(d and math.floor(d)) .. " yd teniendo uno a unos pasos")
  REVISA(m and m.lugar and m.lugar.map == 1453, "el lugar de la mejor fuente no cae en Ventormenta: " .. tostring(m and m.lugar and m.lugar.map))
  -- Desde otro lugar, otro comerciante (el más cercano de ahí).
  ponerme(VILLADORADA)
  local m2 = AD.MejorFuente(159)
  local d2 = m2 and m2.tipo == "vende" and yardasA(m2.id, VILLADORADA) or nil
  MIDE("MejorFuente(159) desde Villadorada: %s %s a %s yd", tostring(m2 and m2.tipo), tostring(m2 and m2.id), tostring(d2 and math.floor(d2)))
  REVISA(m2 and m2.id ~= (m and m.id) and d2 and d2 < 150, "desde Villadorada MejorFuente(159) no cambia al comerciante de ahí")
  -- Con un lugar dado (no el tuyo).
  local m3 = AD.MejorFuente(159, CASCO)
  REVISA(m3 and m3.id == (m and m.id), "MejorFuente(159, Casco Antiguo) desde otro lado no da el de Casco Antiguo")
  ponerme(CASCO)
  -- Sin saber dónde estás: comprar (antes ganaba el botín al 100 % de Trabalomas).
  con(N.Cliente, { PosicionJugador = function() return nil end }, function()
    local m4 = AD.MejorFuente(159)
    REVISA(m4 and m4.tipo == "vende", "sin tu lugar, MejorFuente(159) no dice comprar: " .. tostring(m4 and m4.tipo))
  end)
  -- Un objeto que no se vende: lo que menos tarda en caer (el % cuenta, no solo la cercanía).
  local m5 = AD.MejorFuente(2589) -- (tela de lino: la sueltan humanoides, nadie la vende)
  REVISA(m5 and m5.tipo == "pnj" and (m5.pct or 0) >= 2, "la tela de lino sale de un PNJ con casi nada de %: " .. tostring(m5 and m5.tipo) .. " " .. tostring(m5 and m5.pct))
  -- Lo de siempre sigue: { tipo, id, pct }.
  REVISA(m and type(m.id) == "number" and type(m.pct) == "number", "MejorFuente perdió la forma de antes")
end)

PASO("PL3: los peces dicen su zona y la Pesca que piden", function()
  local p = AD.Pesca(1227) -- Bahía de las Tormentas (Azshara)
  REVISA(p and p.zona == 16, "AlfaDatos.Pesca(1227) no dice su zona (Azshara, 16): " .. tostring(p and p.zona))
  REVISA(p and p.nivel == 330 and p.pide == 330 and p.seguro == 425, "Bahía de las Tormentas: nivel/pide/seguro " ..
    tostring(p and p.nivel) .. "/" .. tostring(p and p.pide) .. "/" .. tostring(p and p.seguro))
  local zg = AD.Pesca(19) -- Zul'Gurub: el área no trae nivel, el de su zona (Tuercespina, 130)
  REVISA(zg and zg.nivel == 130, "un área sin nivel no toma el de su zona: " .. tostring(zg and zg.nivel))
  local f = AD.FuentesDe(6289) -- (pez más común: lo pescan en más de 15 áreas)
  REVISA(f and #f.pesca > 15, "el catálogo recorta las áreas de pesca: " .. tostring(f and #f.pesca))
  -- El mapa de la zona: el nombre que da el juego al área de la zona y a cada mapa.
  local NOMBRE = { [16] = "Azshara", [440] = "Tanaris", [357] = "Feralas", [1519] = "Stormwind City", [12] = "Elwynn Forest", [33] = "Stranglethorn Vale" }
  local MAPA = { [1447] = "Azshara", [1446] = "Tanaris", [1444] = "Feralas", [1453] = "Stormwind City", [1429] = "Elwynn Forest", [1434] = "Stranglethorn Vale" }
  local info0 = C_Map.GetMapInfo
  con(C_Map, { GetAreaInfo = function(a) return NOMBRE[a] end,
    GetMapInfo = function(id) local i = info0(id) if i and MAPA[id] then i.name = MAPA[id] end return i end }, function()
    REVISA(AD.MapaDeArea and AD.MapaDeArea(1227) == 1447, "AlfaDatos.MapaDeArea(1227) no da Azshara (1447): " .. tostring(AD.MapaDeArea and AD.MapaDeArea(1227)))
    local l = AD.DondePescar and AD.DondePescar(13888, { pesca = 150 }) or {} -- langosta pinza oscura
    local bahia
    for _, e in ipairs(l) do if e.area == 1227 then bahia = e end end
    MIDE("langosta: %d lugares; Bahía de las Tormentas: zona %s, mapa %s, pide %s, puedes %s, lugar %s", #l, tostring(bahia and bahia.zona),
      tostring(bahia and bahia.map), tostring(bahia and bahia.pide), tostring(bahia and bahia.puedes), tostring(bahia and bahia.lugar and bahia.lugar.map))
    REVISA(bahia and bahia.zona == 16 and bahia.map == 1447 and bahia.pide == 330 and bahia.puedes == false,
      "DondePescar(langosta) no dice Azshara, Pesca 330 y que con 150 no te alcanza")
    local l2 = AD.DondePescar(13888, { pesca = 330 })
    REVISA(l2[1] and l2[1].puedes == true, "con Pesca 330 la langosta sigue sin poderse pescar")
    -- La serviola desde Casco Antiguo con Pesca 225: primero lo que te alcanza, con lugar si hay agua conocida.
    local s = AD.DondePescar(4603, { pesca = 225 })
    MIDE("serviola: %d lugares; el primero: área %s zona %s mapa %s pide %s, %s yd", #s, tostring(s[1] and s[1].area), tostring(s[1] and s[1].zona),
      tostring(s[1] and s[1].map), tostring(s[1] and s[1].pide), tostring(s[1] and s[1].yardas and math.floor(s[1].yardas)))
    REVISA(s[1] and s[1].puedes and s[1].pide <= 225, "la serviola no empieza por un lugar que te alcance")
  end)
end)

PASO("PL16-22: lo que Alfa leyó en Forever gana a lo clásico", function()
  local Ap = N.Aprende
  local d = Ap.Datos()
  -- El botín: lo que viste y las bases no traen se suma; con 10 aperturas o más, tu % manda.
  local antesB1, antesB2 = d.b[999001], d.b[3577]
  d.b[999001] = { k = 12, [159] = 6 }
  d.b[3577] = { k = 12, [159] = 3 }
  if Ap.OlvidarBotin then Ap.OlvidarBotin() end
  Ap.botinVersion = (Ap.botinVersion or 0) + 1
  local f = AD.Fuentes(159)
  local nuevo, viejo
  for _, p in ipairs(f and f.pnj or {}) do
    if p.id == 999001 then nuevo = p end
    if p.id == 3577 then viejo = p end
  end
  REVISA(nuevo and nuevo.pct == 50, "AD.Fuentes no suma lo que viste caer en Forever")
  REVISA(viejo and viejo.pct == 25, "con 12 aperturas tu % no manda sobre el de las bases: " .. tostring(viejo and viejo.pct))
  local fc = AD.FuentesDe(159)
  local enCat = false
  for _, p in ipairs(fc and fc.pnj or {}) do if p.id == 999001 then enCat = true end end
  REVISA(enCat, "AD.FuentesDe no suma lo que viste caer en Forever")
  d.b[999001], d.b[3577] = antesB1, antesB2
  Ap.botinVersion = Ap.botinVersion + 1
  local f2 = AD.Fuentes(159)
  local sigue = false
  for _, p in ipairs(f2 and f2.pnj or {}) do if p.id == 999001 then sigue = true end end
  REVISA(not sigue, "lo aprendido se quedó pegado en AD.Fuentes después de olvidarlo")
  -- La receta: los reactivos y el gris que leyó Comercio en tu oficio.
  local h
  for _, s in ipairs(AD.RecetasDe(185)) do
    local r = AD.RecetaBase(s)
    if r and #r.reactivos > 0 and (r.gris or 0) > 10 then h = s break end
  end
  REVISA(h, "no hay una receta de Cocina para probar")
  if h then
    local b = AD.RecetaBase(h)
    local grisAntes, reacAntes, nAntes = b.gris, b.reactivos[1].id, b.reactivos[1].n
    con(_G, { AlfaComercio = { CatalogoRecetas = function(l)
      if l ~= 185 then return {} end
      return { { spell = h, item = b.objeto, q = 1, reagents = { { item = 159, count = 7 } }, yellow = b.gris + 2, grey = b.gris + 10 } }
    end } }, function()
      AD.OlvidarRecetasJuego()
      local r = AD.Receta(h)
      REVISA(r and r.juego and r.reactivos[1].id == 159 and r.reactivos[1].n == 7, "AD.Receta no toma los reactivos que leyó Comercio")
      REVISA(r and r.gris == b.gris + 10 and r.amarillo == b.gris + 2, "AD.Receta no toma el gris y el amarillo del juego")
      local rb = AD.RecetaBase(h)
      REVISA(rb.gris == grisAntes and rb.reactivos[1].id == reacAntes and rb.reactivos[1].n == nAntes, "se cambió la receta de las bases")
    end)
    AD.OlvidarRecetasJuego()
    REVISA(not AD.Receta(h).juego, "sin lo leído del juego, AD.Receta no vuelve a la de las bases")
  end
end)

PASO("PL8: el ritmo de un recurso con su probabilidad de verdad", function()
  local AR = rawget(_G, "AlfaRecoleccion")
  REVISA(AR and AR.RitmoDe, "no hay AlfaRecoleccion.RitmoDe")
  if not (AR and AR.RitmoDe) then return end
  local cristal = AR.RitmoDe(12363)
  MIDE("cristal arcano: nodo %s, %s %%, parte %.2f, %.3f por nodo, 5 = %s nodos", tostring(cristal and cristal.clave), tostring(cristal and cristal.pct),
    cristal and cristal.parte or -1, cristal and cristal.porNodo or -1, tostring(cristal and cristal.nodosPara(5)))
  REVISA(cristal and cristal.porNodo < 0.06 and cristal.nodosPara(5) >= 80, "5 cristales arcanos siguen siendo pocos nodos: " .. tostring(cristal and cristal.nodosPara(5)))
  REVISA(cristal and cristal.clave ~= "hakkari_thorium_vein", "el cristal arcano se cuenta con la veta de Zul'Gurub")
  local loto = AR.RitmoDe(13468)
  MIDE("loto negro: nodo %s, parte %.2f, %.2f por nodo, 3 = %s nodos", tostring(loto and loto.clave), loto and loto.parte or -1, loto and loto.porNodo or -1, tostring(loto and loto.nodosPara(3)))
  REVISA(loto and loto.parte < 1 and loto.nodosPara(3) > 2, "3 lotos negros siguen siendo «unos 2 nodos»")
  local cobre = AR.RitmoDe(2770)
  REVISA(cobre and cobre.clave == "copper_vein" and cobre.porNodo >= 1, "la mena de cobre no rinde como su veta: " .. tostring(cobre and cobre.porNodo))
  local _, por = AR.Ritmo("mineria", 12363)
  REVISA(por and cristal and math.abs(por - cristal.porNodo) < 1e-9, "AlfaRecoleccion.Ritmo(tipo, objeto) no da los objetos por nodo de ese objeto")
end)

PASO("PL13: «Llévame» a juntar nunca arma una vuelta sin lugares", function()
  REVISA(Ll and Ruta, "no está la Recolección")
  if not (Ll and Ruta) then return end
  local AR = rawget(_G, "AlfaRecoleccion")
  REVISA(AR.ZonaConLugares, "no hay AlfaRecoleccion.ZonaConLugares")
  ponerme(VILLADORADA)
  -- Las zonas del cobre; delante, una que los datos dirían «buena» y donde no hay ni un punto.
  local reales = Ll.Zonas({ claves = { "copper_vein" }, anfitriones = {}, nivel = 35, faccion = "A" })
  REVISA(#reales > 0, "no hay zonas de cobre")
  local SIN -- una zona abierta sin ni una veta de cobre en la base (Cuna del Invierno, si no otra)
  for _, mapa in ipairs({ 1452, 1449, 1451, 1423 }) do
    if Ll.ZONAS[mapa] and Ruta.Cuantos("mineria", { copper_vein = true }, mapa) == 0 then SIN = mapa break end
  end
  REVISA(SIN, "no hay una zona sin cobre para probar")
  SIN = SIN or 1452
  local vacia = { mapa = SIN, puntos = 40, propios = 40, anfitrion = 0, verde = 0, efectivo = 40, puntaje = 999 }
  local zonas = { vacia }
  for _, z in ipairs(reales) do zonas[#zonas + 1] = z end
  local ok, z
  local dicho = {}
  con(Ll, { Zonas = function() return zonas end }, function()
    con(N.Kit, { Aviso = function(o) dicho[#dicho + 1] = type(o) == "table" and o.texto or o end }, function()
      ok, z = Ll.Llevar("copper_vein", {})
    end)
  end)
  for _ = 1, 80 do if not Ruta.Calculando() then break end TIEMPO_CORTO(0.2) end
  MIDE("Llévame al cobre con una zona sin puntos delante: %s, zona %s", tostring(ok), tostring(type(z) == "table" and z.mapa or z))
  REVISA(ok == true and type(z) == "table" and z.mapa ~= SIN, "la vuelta no salta la zona sin lugares: " .. tostring(ok) .. " " .. tostring(type(z) == "table" and z.mapa or z))
  local r = Ruta.Actual()
  REVISA(r and r.n >= 3, "la vuelta quedó con " .. tostring(r and r.n) .. " lugares")
  local dijo = false
  for _, t in ipairs(dicho) do if type(t) == "string" and t:find("te llevo a", 1, true) then dijo = true end end
  MIDE("lo que dijo: %s", tostring(dicho[1]))
  REVISA(dijo, "no dijo que esa zona no tiene lugares y a cuál te lleva")
  local z2, antes = AR.ZonaConLugares("copper_vein", { preferida = SIN })
  REVISA(z2 and z2.mapa ~= SIN and antes and antes.mapa == SIN, "ZonaConLugares no dice que la preferida no tiene y cuál sí")
  Ruta.Borrar()
  ponerme(CASCO)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
