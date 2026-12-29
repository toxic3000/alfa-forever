-- Prueba de la 1.9.1 (mejora 47): los datos propios que ninguna escena nombraba, comprobados por lo que hacen en el juego.
--   LoreMas y Saberes (lo que cuenta Lya), Contrato143 (lo que Lya ofrece a los demás), OtrasFormas (de dónde sale un objeto),
--   ForjasDatos (la forja más cercana), BaseIndice (qué recurso es cada nodo), LlegadasPie (a qué piso se llega),
--   Warrior (los builds del guerrero) y Prioridades (qué conviene presionar).
PRUEBA_AREA("1.9.1 datos que nadie probaba")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local function texto(v) return type(v) == "string" and v:find("%S") ~= nil end
local function lleno(t) return type(t) == "table" and next(t) ~= nil end
-- Una lista de notas (texto, o { t = texto, ... }): ninguna vacía ni dos veces.
local function notas(lista, donde)
  REVISA(lleno(lista), donde .. ": sin notas")
  local vistas = {}
  for i, e in ipairs(lista or {}) do
    local t = type(e) == "table" and e.t or e
    REVISA(texto(t), donde .. " " .. i .. ": vacía")
    REVISA(not vistas[t or i], donde .. " " .. i .. ": repetida: " .. tostring(t):sub(1, 60))
    vistas[t or i] = true
  end
end
local function tiene(lista, trozo)
  for i, e in ipairs(lista or {}) do if (type(e) == "table" and e.t or e):find(trozo, 1, true) then return i end end
  return nil
end

local Ly = NS_OF("Alfa_Lya")
PASO("LoreMas: se suma al final, sin repetir, y Lya lo encuentra por zona", function()
  notas(Ly.LORE, "la historia")
  REVISA(#Ly.LORE > 200, "faltan notas de la historia: " .. #Ly.LORE)
  REVISA(tiene(Ly.LORE, "sangre de Mannoroth") == 4, "lo de Lore.lua ya no va primero (cambiaría los números que Lya ya contó)")
  REVISA((tiene(Ly.LORE, "Discos de Norgannon") or 0) > 4, "lo de LoreMas no va al final")
  for zona, l in pairs(Ly.DATOS_ZONA) do
    REVISA(type(zona) == "number", "zona que no es un número: " .. tostring(zona))
    notas(l, "la zona " .. tostring(zona))
  end
  REVISA(tiene(Ly.DATOS_ZONA[2482], "Cuerno de Cenarius"), "Hyjal se quedó sin lo suyo")
  REVISA(tiene(Ly.DATOS_ZONA[1458], "Barrio Real"), "Entrañas se quedó sin lo suyo")
end)
PASO("Saberes: razas, clases, oficios y consejos del juego, con condiciones que se entienden", function()
  for _, r in ipairs({ "Human", "Orc", "Dwarf", "NightElf", "Scourge", "Tauren", "Gnome", "Troll" }) do notas(Ly.RAZA[r], "la raza " .. r) end
  for _, c in ipairs({ "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }) do notas(Ly.CLASE[c], "la clase " .. c) end
  for linea, l in pairs(Ly.OFICIO) do
    REVISA(type(linea) == "number", "oficio sin número: " .. tostring(linea))
    notas(l, "el oficio " .. tostring(linea))
  end
  for _, linea in ipairs({ 129, 164, 165, 171, 182, 185, 186, 197, 202, 333, 356, 393 }) do REVISA(Ly.OFICIO[linea], "Lya no sabe nada del oficio " .. linea) end
  local ids = {}
  for _, g in ipairs(Ly.CONSEJOS) do
    REVISA(texto(g.id) and not ids[g.id], "grupo de consejos sin id o repetido: " .. tostring(g.id))
    ids[g.id or 0] = true
    notas(g.lista, "los consejos «" .. tostring(g.id) .. "»")
  end
  local BIEN = { t = true, meses = true, fac = true, nv = true, accion = true }
  local function condiciones(l)
    for _, e in ipairs(l) do
      if type(e) == "table" then
        for k in pairs(e) do REVISA(BIEN[k], "condición que Charla.lua no lee: " .. tostring(k)) end
        REVISA(e.fac == nil or e.fac == "Alliance" or e.fac == "Horde", "bando raro: " .. tostring(e.fac))
        REVISA(e.nv == nil or (type(e.nv) == "number" and e.nv >= 1 and e.nv <= 60), "nivel raro: " .. tostring(e.nv))
        for _, m in ipairs(e.meses or {}) do REVISA(m >= 1 and m <= 12, "mes raro: " .. tostring(m)) end
      end
    end
  end
  for _, t in ipairs({ Ly.RAZA, Ly.CLASE, Ly.OFICIO }) do for _, l in pairs(t) do condiciones(l) end end
  for _, g in ipairs(Ly.CONSEJOS) do condiciones(g.lista) end
end)
PASO("Contrato143: cada puerta llama a lo suyo con lo que le das, y sin su parte no truena", function()
  local PUERTAS = { LoNuevoParaTi = { "LoNuevo", "Para" }, LoNuevoAgregar = { "LoNuevo", "Agregar" }, LoNuevoTodos = { "LoNuevo", "Todos" },
    Esencial = { "Esencial", "Empezar" }, AjustesNivel = { "Sugerencias", "Pendiente" }, AplicarAjustesNivel = { "Sugerencias", "Aplicar" },
    DescartarAjustesNivel = { "Sugerencias", "Descartar" }, ComentarFicha = { "TuFicha", "Comentar" }, Animo = { "Animo", "Estado" },
    Logros = { "Logros", "Lista" }, AbrirLogros = { "Logros", "Abrir" }, Descanso = { "Descanso", "Leer" },
    HistoriaParaDiscord = { "Compartir", "Texto" }, CopiarHistoria = { "Compartir", "Abrir" }, YaLoDijo = { "Memoria", "EstaSemana" } }
  for puerta, d in pairs(PUERTAS) do
    REVISA(type(Ly[d[1]]) == "table" and type(Ly[d[1]][d[2]]) == "function", "AlfaLya." .. puerta .. " apunta a algo que ya no existe: " .. d[1] .. "." .. d[2])
    CON(Ly, { [d[1]] = { [d[2]] = function(a, b) return "si", a, b end } }, function()
      local r, a, b = AlfaLya[puerta](7, "x")
      REVISA(r == "si" and a == 7 and b == "x", "AlfaLya." .. puerta .. " no pasa lo que le das")
    end)
    CON(Ly, { [d[1]] = CON_NADA }, function() REVISA(AlfaLya[puerta](7) == nil, "AlfaLya." .. puerta .. " inventó algo sin su parte") end)
  end
  CON(Ly, { Esencial = { Pendiente = function() return true end } }, function() REVISA(AlfaLya.EsencialPendiente() == true, "lo esencial pendiente no se ve") end)
  CON(Ly, { Esencial = CON_NADA }, function() REVISA(AlfaLya.EsencialPendiente() == false, "sin su parte, lo esencial no es «no»") end)
end)

PASO("OtrasFormas: cada objeto dice cómo se consigue, y uno que nadie conoce no inventa", function()
  local En = NS_OF("Alfa_Enciclopedia")
  local function de(id, forma) for _, f in ipairs(En.OtrasFormas(id) or {}) do if f.forma == forma then return f.quien end end end
  local m = de(1083, "m")
  REVISA(m and #m == 2 and m[1] == 94 and m[2] == 248, "el 1083 no lo dan las misiones 94 y 248")
  local s = de(735, "s")
  REVISA(s and #s == 3 and de(735, "m")[1] == 71, "el 735 no junta sus dos formas")
  REVISA(de(6364, "f") and #de(6364, "f") == 0, "uno pescado sin lugar se perdió")
  REVISA(En.OtrasFormas(999999999) == nil and En.OtrasFormas(nil or 0) == nil, "inventó de dónde sale")
  local total = 0
  for forma, crudo in pairs(En.OTRAS_FORMAS) do
    REVISA(En.FORMA[forma] and texto(En.FORMA[forma].texto), "una forma que la ficha no sabe decir: " .. tostring(forma))
    REVISA(not crudo:find("[^%d:,%s]"), "la forma " .. forma .. " trae algo que no es número")
    local vistos = {}
    for id in crudo:gmatch("(%d+):?[%d,]*") do
      REVISA(not vistos[id], "la forma " .. forma .. " repite el objeto " .. id)
      vistos[id] = true
      total = total + 1
    end
  end
  REVISA(total > 1000, "muy pocos objetos con otra forma: " .. total)
end)

PASO("ForjasDatos: la forja más cercana de tu lado", function()
  local Ru = NS_OF("Alfa_Rutas")
  local vistos = {}
  for cual, s in pairs(Ru.FORJAS) do
    local n = 0
    for c, x, y, lado in s:gmatch("(%d+),(-?%d+),(-?%d+),(%d)") do
      n = n + 1
      local k = cual .. c .. "," .. x .. "," .. y
      REVISA(not vistos[k], "lugar repetido: " .. k)
      vistos[k] = true
      REVISA((c == "0" or c == "1") and (lado == "0" or lado == "1" or lado == "2"), "continente o lado raro: " .. k .. "," .. lado)
    end
    local _, espacios = s:gsub("%S+", "")
    REVISA(n > 30 and n == espacios, cual .. ": " .. n .. " lugares leídos de " .. espacios)
  end
  local Mn = Ru.Maneras
  if not REVISA(Mn and Mn.Taller, "no hay Maneras.Taller") then return end
  local c, x, y = 1, 380, -4700 -- (junto a Cerrotajo, de la Horda)
  local bando = "Horde"
  CON(_G, { UnitFactionGroup = function() return bando, bando end, AlfaDatos = { EnMapa = function(_, wx, wy) return 1411, wx, wy end } }, function()
    CON(N.Cliente, { PosicionJugador = function() return c, x, y end }, function()
      local t = Mn.Taller("forja")
      REVISA(t and t.x == 374 and t.y == -4708, "la forja de al lado no es la de Cerrotajo: " .. tostring(t and t.x))
      local yq = Mn.Taller("yunque")
      REVISA(yq and yq.x == 369, "el yunque de al lado: " .. tostring(yq and yq.x))
      bando = "Alliance"
      local a = Mn.Taller("forja")
      REVISA(a and a.x ~= 374, "mandó a la Alianza a una forja de la Horda")
      REVISA(Mn.Taller("horno") == nil, "inventó un taller que no existe")
      c = nil
      REVISA(Mn.Taller("forja") == nil, "sin saber dónde estás dio una forja")
      c = 1
      CON(_G, { InCombatLockdown = function() return true end }, function() REVISA(Mn.Taller("forja") == nil, "buscó una forja en plena pelea") end)
    end)
  end)
end)

PASO("BaseIndice: cada nodo es de un recurso del catálogo, y sus cuentas cuadran", function()
  local Re = NS_OF("Alfa_Recoleccion")
  REVISA(Re.RECURSO_ALFA[1731] == "copper_vein" and Re.RECURSO_ALFA[1618] == "peacebloom", "el cobre o la flor de paz cambiaron de id")
  for oid, clave in pairs(Re.RECURSO_ALFA) do
    REVISA(type(oid) == "number" and Re.porClave[clave], "un nodo de un recurso que el catálogo no tiene: " .. tostring(clave))
    REVISA(Re.porObjeto[oid] == Re.porClave[clave], "el nodo " .. tostring(oid) .. " sale como otro recurso")
  end
  for clave, nv in pairs(Re.NIVEL_ALFA) do REVISA(Re.porClave[clave] and nv >= 0 and nv <= 310, "nivel raro: " .. clave .. " " .. tostring(nv)) end
  for clave, item in pairs(Re.OBJETO_ALFA) do REVISA(Re.porClave[clave] and item > 0, "objeto raro: " .. clave) end
  for oid, mapas in pairs(Re.ZONAS_ALFA) do
    REVISA(Re.RECURSO_ALFA[oid], "puntos de un nodo sin recurso: " .. tostring(oid))
    for mapa, n in pairs(mapas) do REVISA(mapa > 0 and n >= 1 and n == math.floor(n), "cuenta rara en " .. oid .. "/" .. mapa) end
  end
  for clave, mapas in pairs(Re.ESPERADO_ALFA) do
    for mapa, vivos in pairs(mapas) do
      local puntos = 0
      for oid, z in pairs(Re.ZONAS_ALFA) do if Re.RECURSO_ALFA[oid] == clave then puntos = puntos + (z[mapa] or 0) end end
      REVISA(vivos >= 0 and vivos <= puntos + 0.05, clave .. " en " .. mapa .. ": se esperan " .. vivos .. " vivos de " .. puntos .. " puntos")
    end
  end
  for raro, l in pairs(Re.EN_LUGAR_ALFA) do
    for comun, p in pairs(l) do REVISA(Re.porClave[raro] and Re.porClave[comun] and p > 0 and p < 1, raro .. " en lugar de " .. comun .. ": " .. tostring(p)) end
  end
  for cual, s in pairs(Re.SERVICIOS_ALFA) do
    for uno in s:gmatch("[^;]+") do
      local c, _, _, lado = uno:match("^(%d),(%-?%d+),(%-?%d+),([123])$")
      REVISA(c == "0" or c == "1", "servicio mal escrito en " .. cual .. ": " .. uno)
    end
  end
  -- (el banco más cercano, con los datos de verdad: junto al de Orgrimmar)
  local Ll = Re.Llevar or Re.Ll
  if REVISA(Ll and Ll.Servicio, "no hay Llevar.Servicio") then
    CON(_G, { AlfaDatos = { EnMapa = function(_, wx, wy) return 1454, wx, wy end } }, function()
      CON(N.Cliente, { PosicionJugador = function() return 1, 2030, -4700 end }, function()
        local r = Ll.Servicio("mineria")
        REVISA(r, "junto al instructor de minería de Orgrimmar no lo encuentra")
        REVISA(Ll.Servicio("nada") == nil, "inventó un servicio")
      end)
    end)
  end
end)

PASO("LlegadasPie: el renglón de un destino manda sobre la altura, y lo demás no", function()
  local Se = N.Viaje._p and N.Viaje._p.Senderos
  if not REVISA(Se and Se.Llegada, "no hay Senderos.Llegada") then return end
  for _, mapa in ipairs({ 0, 1 }) do
    local s = AlfaSenderos.LLEGADAS[mapa]
    REVISA(texto(s), "sin llegadas del mapa " .. mapa)
    local vistos, n = {}, 0
    for uno in s:gmatch("[^;]+") do
      local R, C, alt, R2, C2, _, por = uno:match("^(%d+),(%d+),(%-?%d*),(%d+),(%d+),(%-?%d+),([pcat])$")
      if REVISA(R, "renglón mal escrito: " .. uno) then
        n = n + 1
        local k = R .. "," .. C .. "," .. alt
        REVISA(not vistos[k], "dos llegadas para el mismo destino: " .. k)
        vistos[k] = true
        REVISA(por == "t" or (math.abs(R - R2) <= 60 and math.abs(C - C2) <= 60), "la llegada queda lejísimos: " .. uno)
      end
    end
    REVISA(n > 20, "muy pocas llegadas en el mapa " .. mapa .. ": " .. n)
  end
  local x, y = Se.Centro(1682, 1968)
  local cargo = false
  for k = 1, 40 do if Se.Cargar(0, k) then cargo = true end end
  REVISA(cargo, "no cargó el mapa a pie: la prueba no mide nada")
  local l, por = Se.Llegada(0, x, y, 96)
  REVISA(por == "p" and l and #l == 1 and l[1][1] == 1682 and l[1][2] == 1968, "no usó el renglón: " .. tostring(por))
  local _, por2 = Se.Llegada(0, x, y, 20)
  REVISA(por2 == nil, "usó el renglón de otra altura")
  local _, por3 = Se.Llegada(0, x, y, nil)
  REVISA(por3 == nil, "sin altura usó el de 96")
end)

PASO("Warrior: los builds del guerrero se arman, suman y se eligen", function()
  local Bu = NS_OF("Alfa_Builds")
  local d = Bu.DatosClase("WARRIOR")
  if not REVISA(d and #d.builds > 0, "el guerrero no tiene builds") then return end
  local ids = {}
  for _, b in ipairs(d.builds) do
    REVISA(not ids[b.id], "id repetido: " .. tostring(b.id))
    ids[b.id] = b
    REVISA(d.especialidades[b.spec] and Bu.Objetivo(b.objetivo) and Bu.Estilo(b.estilo), b.id .. ": rama, objetivo o estilo que no existe")
    REVISA(texto(b.titulo) and texto(b.resumen) and #b.consejos > 0, b.id .. ": sin palabras")
    REVISA(b.total == #b.picks and b.total <= 51 and b.total >= 40, b.id .. ": " .. tostring(b.total) .. " puntos")
    local rango = {}
    for i, p in ipairs(b.picks) do
      REVISA(p.i == i and p.rank == (rango[p.spell] or 0) + 1, b.id .. ": el punto " .. i .. " se salta un rango")
      rango[p.spell] = p.rank
      REVISA(type(p.spell) == "number" and (p.rank > 1 or texto(p.nombre)) and p.rank <= 5, b.id .. ": talento raro en el punto " .. i .. ": " .. tostring(p.spell) .. " " .. tostring(p.nombre) .. " " .. tostring(p.rank))
    end
    for _, s in ipairs(b.stats) do REVISA(Bu.STATS[s], b.id .. ": una estadística que Alfa no sabe nombrar: " .. tostring(s)) end
    for _, c in ipairs(b.consejos) do REVISA(texto(c), b.id .. ": consejo vacío") end
  end
  for objetivo, id in pairs(d.recomendados) do
    REVISA(ids[id] and ids[id].objetivo == objetivo, "el recomendado de " .. objetivo .. " no es de eso: " .. tostring(id))
    REVISA(Bu.Recomendado(objetivo) == ids[id], "Recomendado(" .. objetivo .. ") no da el suyo")
  end
  local b, exacto = Bu.Elegir("tanque", "equilibrado")
  REVISA(b and b.spec == "protection" and exacto, "el tanque no es de Protección: " .. tostring(b and b.id))
  REVISA(Bu.Build("no-existe") == nil and Bu.Build(nil) == nil, "inventó un build")
end)

PASO("Prioridades: nueve clases con sus tres ramas, y la lista crece contigo", function()
  local Co = NS_OF("Alfa_Combate")
  local P = Co.Prioridad or Co.P
  local BIEN = {}
  for k in ("id porque sinBuff conBuff sinDebuff cada veces conDebuff minPoder maxPoder poder minPct maxPct minCombo maxCombo sinArma aoe "
    .. "minEnemigos solo sinObjetivo soloCombate fueraCombate remate bajoVida sobreVida vidaPropia minVidaPropia vidaMascota sinMascota "
    .. "conMascota corta tipoObjetivo enGrupo minNivel maxNivel recarga unico reaccion "
    -- 1.9.7: las de aguantar (Defensas.lua); las lee Prioridad.lua y las prueba prueba_197_defiende.
    .. "defensa encima mundo noTanque hace tras trasS huye"):gmatch("%S+") do BIEN[k] = true end
  local clases = 0
  for clase, ramas in pairs(Co.PRIORIDADES) do
    clases = clases + 1
    REVISA(#ramas == 3, clase .. " no tiene tres ramas")
    local claves = {}
    for _, r in ipairs(ramas) do
      local donde = clase .. " " .. tostring(r.clave)
      REVISA(not claves[r.clave], donde .. ": rama repetida")
      claves[r.clave] = true
      REVISA(texto(r.nombre) and not r.nombre:find("[", 1, true), donde .. ": nombre «" .. tostring(r.nombre) .. "»")
      REVISA(lleno(r.firma) and #r.lista >= 8, donde .. ": sin firma o lista muy corta")
      local vistos = {}
      for _, x in ipairs(r.lista) do
        REVISA(type(x.id) == "number" and texto(x.porque), donde .. ": entrada sin habilidad o sin porqué")
        for k in pairs(x) do REVISA(BIEN[k], donde .. ": condición que nadie lee: " .. tostring(k)) end
        local k = tostring(x.id) .. tostring(x.porque)
        REVISA(not vistos[k], donde .. ": dos veces lo mismo: " .. tostring(x.id))
        vistos[k] = true
      end
    end
  end
  REVISA(clases == 9, "clases: " .. clases)
  if not REVISA(type(P) == "table" and P.Rama, "no está la prioridad") then return end
  local sabe, clase, nivel = {}, "WARRIOR", 60
  local function conoce(...) sabe = {} for _, id in ipairs({ ... }) do sabe[id] = true end P.Olvidar() end
  CON(N, { Equipo = CON_NADA }, function()
    CON(Co, { Clase = function() return clase end, Conoce = function(id) return sabe[id] == true end, NombreHechizo = function(id) return "h" .. id end }, function()
      CON(_G, { UnitLevel = function() return nivel end }, function()
        conoce()
        REVISA(P.Rama().clave == "arms" and not P.Hay(), "sin habilidades sugiere algo")
        conoce(23922, 78)
        local r, por = P.Rama()
        REVISA(r.clave == "protection" and por == "talentos" and #P.Lista() == 2, "con Embate con escudo no es Protección: " .. r.clave .. " " .. #P.Lista())
        clase, nivel = "ROGUE", 15
        conoce(2098, 1752)
        local bajo = P.Lista()[1].def
        nivel = 40 P.Olvidar()
        local alto = P.Lista()[1].def
        REVISA(bajo.minCombo == 3 and alto.minCombo == 5, "el remate no cambia con tu nivel: " .. tostring(bajo.minCombo) .. " y " .. tostring(alto.minCombo))
        clase = "MONK" P.Olvidar()
        REVISA(not P.Hay() and P.Rama() == nil, "una clase que no existe trae lista")
      end)
    end)
  end)
  P.Olvidar()
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
