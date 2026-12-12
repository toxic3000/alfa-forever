-- Prueba de la 1.5.0 (paquete 5, Mundo): el mapa de Alfa sin el motor ni addons ajenos.
--   Niveles   sin la tabla vieja (de pfQuest, por el motor): lo de Alfa y, mientras, lo del juego.
--   Mapa      sin terreno por mosaicos (TerrainWorldMap) ni máscaras de OpenMap: el arte del
--             juego; las orillas y las ciudades con máscaras propias (tools/bordes.py) y el
--             detalle por zona solo con las máscaras que arma Alfa (tools/territorios.py).
--   Piezas    «Zonas sin descubrir» y «Por descubrir» con lo que Alfa aprende de tus otros
--             personajes (Exploracion.lua), sin la tabla del motor.
--   Capas     el mapa de Alfa solo lee N.Pines (ya no las capas del motor).
--   R52       Peligros solo con AlfaDatos (aunque el Codex del motor esté cargado).
--   R53       Servicios con AlfaDatos + ServiciosDatos: a quién atiende y qué oficio enseña.
--   R54       los raros de tu zona con su reloj («suele volver en ~1 h», «vuelve en ~40 min»).
--   C51       lo que mide un camino de la ruta se guarda con la versión de la ruta.
--   C54       DistanciaPines sin Compat.MapToWorld (por N.Cliente).
--   C13       si el juego cambió de versión, «Medir los mapas» una sola vez.
--   Salidas   las salidas de zona salen de la red a pie de Alfa (no de Shortest Path Forever).
--   Ir        /alfa ir busca entre los PNJ que Alfa conoce por nombre (no el buscador del motor).
PRUEBA_AREA("1.5.0 mundo")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")

local function con(t, campos, fn)
  local antes = {}
  for k, v in pairs(campos) do antes[k] = { v = rawget(t, k) } rawset(t, k, v) end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do rawset(t, k, a.v) end
  if not ok then error(e, 0) end
end

---------------------------------------------------------------------------
PASO("Niveles: sin la tabla del motor; mientras Alfa calcula, lo del juego", function()
  local Nv = Mu.Niveles
  REVISA(Nv and Nv.De, "falta Niveles.lua")
  if not Nv then return end
  local Maps = A.Maps
  con(Maps or {}, { GetZoneLevels = function() return 1, 99 end }, function()
    con(C_Map, { GetMapLevels = function(z) if z == 1429 then return 1, 10 end end }, function() con(Mu, { NIVELES_ZONA = false }, function() -- (1.5.0: sin la tabla de Alfa, prueba_150_niveles_zona)
      local antes = N.Datos("mundo").nivelesZona
      N.Datos("mundo").nivelesZona = nil
      local lo, hi, de = Nv.De(1429)
      REVISA(lo == 1 and hi == 10 and de == "juego", "el rango no salió del juego (salió " .. tostring(lo) .. "-" .. tostring(hi) .. " de " .. tostring(de) .. ")")
      local lo2 = Nv.De(1430)
      REVISA(lo2 == nil, "una zona sin datos sacó un rango (de la tabla vieja del motor)")
      N.Datos("mundo").nivelesZona = antes
    end) end)
  end)
end)

---------------------------------------------------------------------------
PASO("Mapa: sin máscaras de otros; el detalle con lo propio; el terreno, con su aviso", function()
  local Lz = Mu.Lienzo
  -- (1.5.0, pedido de Toxic: el terreno por mosaicos volvió, de fábrica, como en la 1.4.6;
  -- su tabla viaja con su aviso MIT y se revisa en prueba_150_terreno.lua)
  REVISA(Lz.Bordes and type(Mu.TERRENO) == "table", "falta el terreno por mosaicos (TerrenoDatos.lua y Lz.Bordes)")
  do
    local h = io.open((os.getenv("ALFA_DIST") or "dist") .. "/Alfa_Mundo/LICENSE-TerrainWorldMap.txt", "rb")
    REVISA(h, "la tabla de mosaicos viaja sin su aviso de licencia (LICENSE-TerrainWorldMap.txt)")
    if h then h:close() end
  end
  REVISA(type(Mu.TERRITORIOS) == "table", "falta la lista de máscaras propias (Territorios.lua)")
  local dist = os.getenv("ALFA_DIST") or "dist"
  local h = io.open(dist .. "/Alfa_Mundo/Media/Territorios/MapFeatherRound.tga", "rb")
  if h then h:close() end
  REVISA(not h, "siguen las texturas de OpenMap en el paquete")
  h = io.open(dist .. "/Alfa_Mundo/Media/Borde/borde-ciudad.tga", "rb")
  REVISA(h, "falta la orilla propia de las ciudades (tools/bordes.py)")
  if h then h:close() end
  local antes = Mu.TERRITORIOS
  Mu.TERRITORIOS = {}
  REVISA(not Lz.HayTexturas(), "sin máscaras propias dice que hay detalle")
  Mu.TERRITORIOS = { 1429 }
  REVISA(Lz.HayTexturas(), "con una máscara propia no hay detalle")
  Mu.TERRITORIOS = antes
end)

---------------------------------------------------------------------------
PASO("Piezas: lo que exploró otro personaje se ve; lo tuyo se aprende", function()
  local Ex, Ds = Mu.Exploracion, Mu.Descubrir
  REVISA(Ex and Ex.Todas and Ex.Faltan and Ex.Mosaicos, "falta Exploracion.lua")
  if not Ex then return end
  local dm = N.Datos("mundo")
  local antes, juego = dm.piezas, Mu.PIEZAS
  Mu.PIEZAS = nil -- (1.7.2: la lista completa de las zonas; aquí, solo las de mentira)
  dm.piezas = { [1429] = { ["200:100:300:300"] = "200,100,300,300,0,7,8" } }
  con(_G, { C_MapExplorationInfo = { GetExploredMapTextures = function(z)
    if z == 1429 then return { { textureWidth = 100, textureHeight = 100, offsetX = 0, offsetY = 0, fileDataIDs = { 5 } } } end
  end } }, function()
    local todas = Ex.Todas(1429)
    REVISA(#todas == 2, "no se juntó lo tuyo con lo que Alfa ya conocía: " .. #todas)
    REVISA(dm.piezas[1429]["100:100:0:0"] == "100,100,0,0,0,5", "lo que exploraste no se anotó en la cuenta")
    local f = Ex.Faltan(1429)
    REVISA(#f == 1 and f[1][3] == 300, "lo que te falta no es la pieza del otro personaje")
    local partes = {}
    Ex.Mosaicos(128, 128, f[1], function(_, archivo, x, y, w, hh) partes[#partes + 1] = { archivo, x, y, w, hh } end)
    REVISA(#partes == 2 and partes[1][1] == 7 and partes[2][2] == 428 and partes[2][4] == 72, "la pieza no se partió en sus archivos")
    local r = Ds.Rincones(1429)
    REVISA(#r == 1, "«Por descubrir» no marcó el rincón del otro personaje")
    REVISA(Ds.Progreso(1430) == nil, "una zona sin nada conocido dijo su avance")
  end)
  dm.piezas, Mu.PIEZAS = antes, juego
end)

---------------------------------------------------------------------------
PASO("Capas: el mapa de Alfa solo lee N.Pines", function()
  local Mc = Mu.Marcas
  local P = A.Pins
  if P and P.SetLayer then pcall(P.SetLayer, "prueba.150.motor", { { map = 1429, x = 50, y = 50 } }, { world = true }) end
  REVISA(Mc.CapaDe("prueba.150.motor") == nil, "el mapa de Alfa todavía lee una capa del motor")
  N.Pines.Capa("prueba.150", { { map = 1429, x = 50, y = 50 } }, { mundo = true })
  REVISA(Mc.CapaDe("prueba.150") ~= nil, "el mapa de Alfa no lee una capa de N.Pines")
  N.Pines.Limpiar("prueba.150")
  if P and P.ClearLayer then pcall(P.ClearLayer, "prueba.150.motor") end
end)

---------------------------------------------------------------------------
-- R52 / R54: Peligros y raros solo de AlfaDatos, con su reloj.
local npcs = {
  [21] = { rango = 1, nivelMin = 30, nivelMax = 31, pts = { { 1429, 40, 40 } } },
  [22] = { rango = 4, nivelMin = 12, nivelMax = 12, reaparece = 3600, pts = { { 1429, 60, 60 } } },
}
local donde = {}
local D = {
  Listo = function() return true end, Cargar = function() return true end,
  Cada = function(tipo, fn) if tipo == "pnj" then for id in pairs(npcs) do fn(id) end end end,
  Info = function(id) local n = npcs[id] return n and { id = id, rango = n.rango, nivelMin = n.nivelMin, nivelMax = n.nivelMax, banderas = 0, reaparece = n.reaparece or 0, es = {} } end,
  Mundo = function(id)
    local out = {}
    for k, p in ipairs(npcs[id] and npcs[id].pts or {}) do donde[id * 10 + k] = p out[#out + 1] = { c = 0, wx = id * 10 + k, wy = 0 } end
    return out
  end,
  EnMapa = function(_, wx) local p = donde[wx] if p then return p[1], p[2], p[3] end end,
  Nombre = function() return nil end,
}

PASO("R52: Peligros solo con AlfaDatos, aunque el Codex del motor esté a mano", function()
  local Pe = Mu.Peligros
  local codex = { IsLoaded = function() return true end, Each = function(_, fn) fn(9) end,
    Npc = function() return { name = "Del Codex", elite = true, level = 40, spawns = { { map = 1429, x = 10, y = 10 } } } end }
  con(A, { Codex = codex }, function()
    con(_G, { AlfaDatos = { Listo = function() return false end } }, function()
      Pe.Olvidar()
      Pe.Indexar()
      TIEMPO(2)
      REVISA(not Pe.Listo(), "sin los datos de Alfa, Peligros se armó con el Codex del motor")
    end)
    con(_G, { AlfaDatos = D }, function()
      Pe.Olvidar()
      Pe.Indexar()
      TIEMPO(3)
      REVISA(Pe.Listo(), "Peligros no se armó con AlfaDatos")
      local l = Pe.Lista(1429, 20)
      REVISA(#l == 1 and l[1].c.id == 21, "Peligros no salió de AlfaDatos (o se coló el del Codex)")
    end)
  end)
end)

PASO("R54: los raros de tu zona con su reloj", function()
  local Pe = Mu.Peligros
  local raros = Pe.Raros(1429)
  REVISA(#raros == 1 and raros[1].id == 22, "el raro de tu zona no está en la capa de raros (aunque no sea peligroso)")
  if not raros[1] then return end
  REVISA(Mu.Capas.PorId("raros.zona"), "la capa «Raros de tu zona» no está en el control de capas")
  local t = Pe.Reloj(raros[1], 5000)
  REVISA(t and t:find("1 h", 1, true), "no dice cada cuánto suele volver: " .. tostring(t))
  Pe.Vistos()[22] = nil
  REVISA(Pe.VioCaer(22, 5000) and not Pe.VioCaer(22, 5010), "ver al raro muerto dos veces seguidas contó dos caídas")
  local t2, falta = Pe.Reloj(raros[1], 5000 + 1200)
  REVISA(falta == 2400 and t2:find("40 min", 1, true), "no dice cuánto le falta: " .. tostring(t2))
  local t3, f3 = Pe.Reloj(raros[1], 5000 + 3700)
  REVISA(f3 == 0, "pasado su tiempo no dice que ya pudo volver: " .. tostring(t3))
  REVISA(Pe.Reloj(raros[1], 5000 + 90000):find("1 h", 1, true), "lo visto de hace más de un día siguió contando")
  Pe.Vistos()[22] = nil
  Pe.Olvidar()
end)

---------------------------------------------------------------------------
PASO("R53: Servicios: a quién atiende y qué oficio enseña (de los datos de Alfa)", function()
  local Sv = Mu.Servicios
  REVISA(type(Mu.SERVICIOS) == "string" and Sv.Datos, "falta ServiciosDatos.lua")
  -- Un entrenador de oficio de cada facción, de los datos.
  local deA, deH, oficio
  for id, f, o in Mu.SERVICIOS:gmatch("\n(%d+)\t(%d);?(%d*)") do
    if f == "1" and not deA then deA = tonumber(id) end
    if f == "2" and not deH then deH = tonumber(id) end
    if o ~= "" and not oficio then oficio = { tonumber(id), tonumber(o) } end
  end
  REVISA(deA and deH and oficio, "los datos no traen PNJ de cada facción ni el oficio de un entrenador")
  if not (deA and deH and oficio) then return end
  local _, o = Sv.Datos(oficio[1])
  REVISA(o == oficio[2], "no se lee el oficio del entrenador")
  con(_G, { UnitFactionGroup = function() return "Alliance" end }, function()
    con(N.Cliente, { Jugador = function() return { faction = "Alliance", class = "WARRIOR" } end }, function()
      REVISA(Sv.TeAtiende(deA) and not Sv.TeAtiende(deH), "Servicios atiende a quien es de la Horda siendo de la Alianza")
    end)
  end)
end)

---------------------------------------------------------------------------
PASO("C51: lo medido de un camino va con la versión de la ruta", function()
  local Tr = Mu.Trayecto
  REVISA(Tr.Camino and Tr.Acumulado, "falta Trayecto.Camino / Acumulado")
  if not Tr.Camino then return end
  local a = Tr.Camino("walk", { { 1, 0, 0 }, { 1, 30, 40 } }, false, "ruta:1:1:2")
  local b = Tr.Camino("walk", { { 1, 0, 0 }, { 1, 60, 80 } }, false, "ruta:1:1:2")
  REVISA(Tr.Acumulado(a)[2] == 50, "no midió el camino")
  REVISA(Tr.Acumulado(b)[2] == 100, "otro camino con la misma clave leyó lo medido del anterior")
  REVISA(Tr.Acumulado(b) == Tr.Acumulado(b), "lo medido no se guardó")
end)

---------------------------------------------------------------------------
PASO("C54: la distancia de los pines no usa el Compat del motor", function()
  local DP = Mu.DistanciaPines
  con(A.Compat or {}, { MapToWorld = function() error("Compat.MapToWorld del motor") end }, function()
    con(N.Cliente, { PosicionJugador = function() return 0, 1000, 1000 end,
      MapaAMundo = function() return 0, 1100, 1000 end }, function()
      local ok, l = pcall(DP.Linea, { map = 1429, x = 50, y = 50 })
      REVISA(ok and l == "A 100 yd, al norte", "la distancia del pin no salió por N.Cliente: " .. tostring(l))
    end)
  end)
end)

---------------------------------------------------------------------------
PASO("C13: con otra versión del juego, «Medir los mapas» una sola vez", function()
  local avisos = {}
  local K = N.Kit
  local db = AlfaNucleoDB
  local antes = db.mapas
  db.mapas = { juego = "1.0.0.1", marcos = {}, rejilla = {} }
  N.Datos("mundo").mapasSugerido = nil
  con(K, { Aviso = function(o) avisos[#avisos + 1] = o return true end }, function()
    con(_G, { GetBuildInfo = function() return "1.60.1", "70338" end }, function()
      REVISA(Mu.SugerirMapas(), "no sugirió medir los mapas con otra versión")
      REVISA(avisos[1] and avisos[1].acciones and avisos[1].acciones[1], "el aviso no trae su botón")
      REVISA(not Mu.SugerirMapas(), "lo sugirió dos veces para la misma versión")
      db.mapas.juego = "1.60.1.70338"
      N.Datos("mundo").mapasSugerido = nil
      REVISA(not Mu.SugerirMapas(), "lo sugirió con la misma versión")
    end)
  end)
  db.mapas = antes
end)

---------------------------------------------------------------------------
PASO("Salidas de zona: de la red a pie de Alfa", function()
  local E = Mu.Entradas
  -- Dos puntos de la red unidos, cada uno en una zona: un paso, un pin de cada lado.
  local red = { c = { [1] = 0, [2] = 0 }, x = { [1] = 100, [2] = 300 }, y = { [1] = 0, [2] = 0 }, lados = { [1] = { [2] = 200 }, [2] = { [1] = 200 } } }
  con(N.Viaje, { RedAPie = function() return red end, Listo = function() return true end }, function()
    con(E, { ZonaEn = E.ZonaEn }, function()
      local Geo = Mu.Geo
      con(Geo, { DeYardas = function(_, x) return x / 1000, 0.5 end,
        Cadena = function(u) return 1415, u < 0.2 and 1429 or 1436 end }, function()
        E.Olvidar()
        E.Refrescar()
        TIEMPO(3)
        local s = E.Salidas()
        REVISA(type(s) == "table" and #s == 2, "no salió un pin de cada lado del paso: " .. tostring(s and #s))
        if s and s[1] then
          REVISA(s[1].wx > 100 and s[1].wx < 300, "el pin no quedó junto a la frontera")
        end
      end)
    end)
  end)
end)

---------------------------------------------------------------------------
PASO("/alfa ir: entre los PNJ que Alfa conoce por nombre", function()
  local Ir = Mu.Ir
  local Ap = N.Aprende
  REVISA(Ir.Conocidos and Ap, "falta Ir.Conocidos o lo aprendido")
  if not (Ir.Conocidos and Ap) then return end
  local p = Ap.Datos().p
  local antes = p[777001]
  p[777001] = { n = "Herrera Colmillo", t = 0, f = 1 }
  con(_G, { AlfaDatos = { Listo = function() return true end, Lugares = function(id)
    return id == 777001 and { { map = 1429, x = 40, y = 60, c = 0, wx = 0, wy = 0 } } or {} end } }, function()
    local e = Ir.Buscar("herrera")
    REVISA(e and e.tipo == "pnj" and e.mapa == 1429 and e.x == 40, "no encontró al PNJ que Alfa conoce por nombre")
  end)
  p[777001] = antes
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
