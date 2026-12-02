-- Prueba de la 1.4.9: el núcleo del paquete G (diario, presupuesto del cuadro,
-- idiomas, datos propios, mapas, lo aprendido, respaldos y Kit).
--
-- O8  N.AlDiario: una lectura por ráfaga de QUEST_LOG_UPDATE y solo si cambió la firma.
-- O7  las lecturas compartidas de la guía se olvidan por el diario, no por cada ráfaga.
-- O12 N.Tarea: un solo presupuesto por cuadro para todos los que trabajan por lotes.
-- C63 N.Plural por idioma (francés 0, ruso 3 formas).  C64 N.NivelMaximo().
-- O17 AlfaDatos guarda posiciones (no copias) en una caché fija con tope.
-- R19 PNJ y objetos de fiesta (AD.Fiesta).
-- C11 el tope de /alfa mapas crece mientras haya mapas.  C12 una fila a medias sigue.
-- C71 mapas raros: mazmorras (tipo 4), padres en ciclo y los bordes.
-- C6  quien da la misión, de lo aprendido, cuando las bases no lo saben.
-- C7  el lugar de un PNJ se corrige al hablar con él (solo si las bases fallan).
-- R8  respaldos en su archivo propio.  R9 huella de los datos y «Restaurar».
-- O18 respaldo solo si cambió y sin lo de fábrica.
-- U14 la tecla ocupada dice quién la usa.  U19 clic derecho en un interruptor = de fábrica.
-- U23 la zona de clic de un botón de ícono mide al menos 24 px.
-- U28 clic derecho en un aviso: callar los de su módulo (con Deshacer).
-- U36 palabras parecidas en el buscador («plata» -> Comercio).
PRUEBA_AREA("1.4.9 g")
BANCO_RELOJ_REAL = true
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local R = N.Reloj
local AD = AlfaDatos

local function tic(seg) NOW = NOW + (seg or 0) R.Tic() end
local function pelea(si) InCombatLockdown = function() return si end end
-- El banco da debugprofilestop() = 0 siempre: para medir presupuestos, un reloj
-- de mentira que avanza 0,01 ms en cada pregunta y lo que «gastar» diga.
local relojFalso = 0
local profileViejo = debugprofilestop
local function relojDeMentira(si)
  if si then debugprofilestop = function() relojFalso = relojFalso + 0.01 return relojFalso end
  else debugprofilestop = profileViejo end
end
local function gastar(ms) relojFalso = relojFalso + ms end

---------------------------------------------------------------------------
-- O8 / O7
---------------------------------------------------------------------------
local diario = { { questID = 101, nivel = 5 }, { questID = 202, nivel = 7 } }
local avance = { [101] = 0, [202] = 1 }
local terminado = {}
local function diarioDePrueba()
  local C = C_QuestLog
  C.GetNumQuestLogEntries = function() return #diario, #diario end
  C.GetInfo = function(i) local q = diario[i] return q and { questID = q.questID, level = q.nivel, isHeader = false } or nil end
  C.IsComplete = function(q) return q == 202 end
  C.GetQuestObjectives = function(q) return { { type = "monster", numFulfilled = avance[q] or 0, numRequired = 10, finished = terminado[q] or false } } end
end

PASO("O8: N.AlDiario, una vez por ráfaga y solo si el diario cambió", function()
  diarioDePrueba()
  N.RevisarDiario()
  local veces, ultimaGen = 0, nil
  N.AlDiario("prueba.o8", function(gen) veces = veces + 1 ultimaGen = gen end)
  -- Una ráfaga de 40 QUEST_LOG_UPDATE sin cambios: nadie se entera.
  for _ = 1, 40 do FIRE_EVENT("QUEST_LOG_UPDATE") end
  tic(0.3) tic(0.1)
  REVISA(veces == 0, "sin cambios en el diario avisó " .. veces .. " veces")
  -- Un objetivo avanza en medio de otra ráfaga: un solo aviso.
  for i = 1, 40 do
    if i == 20 then avance[101] = 1 end
    FIRE_EVENT("QUEST_LOG_UPDATE")
  end
  tic(0.3) tic(0.1)
  REVISA(veces == 1, "una ráfaga con un cambio avisó " .. veces .. " veces (debía ser 1)")
  local gen, firma = N.Diario()
  REVISA(gen == ultimaGen and type(firma) == "string" and firma:find("101:0:1", 1, true), "N.Diario no da la firma nueva: " .. tostring(firma))
  -- Un objetivo que se da por terminado sin mover su número también cuenta.
  terminado[101] = true
  FIRE_EVENT("QUEST_LOG_UPDATE")
  tic(0.3) tic(0.1)
  REVISA(veces == 2, "un objetivo terminado (sin cambiar su número) no se vio: " .. veces)
  terminado[101] = SECRETO(false)
  REVISA(pcall(N.RevisarDiario), "un «terminado» secreto tronó la lectura")
  terminado[101] = true
  N.RevisarDiario()
  veces = 1
  -- Un error en un oyente no corta a los demás.
  local otro = 0
  N.AlDiario("prueba.o8.rota", function() error("Interface/AddOns/Alfa_Nucleo/Prueba.lua:1: falla a propósito") end)
  N.AlDiario("prueba.o8.otro", function() otro = otro + 1 end)
  local antes = #ERRORS
  diario[#diario + 1] = { questID = 303, nivel = 9 }
  REVISA(N.RevisarDiario() == true, "agregar una misión no cambió la firma")
  for i = #ERRORS, antes + 1, -1 do table.remove(ERRORS, i) end
  REVISA(otro == 1 and veces == 2, "un oyente roto cortó a los demás")
  -- La misma clave reemplaza; quitar la quita.
  N.AlDiario("prueba.o8", function() veces = veces + 100 end)
  diario[#diario] = nil
  N.RevisarDiario()
  REVISA(veces == 102, "la misma clave no reemplazó a la anterior")
  N.QuitarDiario("prueba.o8") N.QuitarDiario("prueba.o8.rota") N.QuitarDiario("prueba.o8.otro")
  avance[202] = 2
  N.RevisarDiario()
  REVISA(veces == 102 and otro == 2, "quitar no quitó")
  -- Un número secreto en un objetivo no se lee (ni truena).
  local C = C_QuestLog
  C.GetQuestObjectives = function(q) return { { type = "monster", numFulfilled = SECRETO(3), numRequired = 10 } } end
  local ok = pcall(N.RevisarDiario)
  REVISA(ok, "un avance secreto tronó la lectura del diario")
  diarioDePrueba()
end)

PASO("O7: lo compartido se olvida por el diario, no por cada ráfaga", function()
  diarioDePrueba()
  N.RevisarDiario()
  local lecturas = 0
  local function leer() lecturas = lecturas + 1 return lecturas end
  N.Olvidar()
  N.Compartido("prueba.o7", 60, leer)
  for _ = 1, 30 do FIRE_EVENT("QUEST_LOG_UPDATE") FIRE_EVENT("UNIT_QUEST_LOG_CHANGED", "player") end
  tic(0.3) tic(0.1)
  N.Compartido("prueba.o7", 60, leer)
  REVISA(lecturas == 1, "ráfagas sin cambio olvidaron lo compartido (" .. lecturas .. " lecturas)")
  local olvidos = R.OlvidosPorDiario()
  avance[101] = (avance[101] or 0) + 5
  FIRE_EVENT("QUEST_LOG_UPDATE")
  tic(0.3) tic(0.1)
  N.Compartido("prueba.o7", 60, leer)
  REVISA(lecturas == 2, "un cambio del diario no olvidó lo compartido")
  REVISA(R.OlvidosPorDiario() == olvidos + 1, "el diario no avisó al reloj")
  -- Aceptar o entregar olvida al momento (no espera al diario).
  FIRE_EVENT("QUEST_ACCEPTED", 404)
  N.Compartido("prueba.o7", 60, leer)
  REVISA(lecturas == 3, "aceptar una misión no olvidó lo compartido al momento")
end)

---------------------------------------------------------------------------
-- O12
---------------------------------------------------------------------------
PASO("O12: N.Tarea, un presupuesto por cuadro para todos", function()
  local T = N.Tarea
  REVISA(type(T) == "table" and T.TOPE == 8, "no hay N.Tarea con su tope de 8 ms")
  if type(T) ~= "table" then return end
  local tope = T.TOPE
  T.TOPE = 2
  relojDeMentira(true)
  tic(0.02) -- un cuadro nuevo
  local a = T.Abrir()
  gastar(1.5)
  REVISA(T.Sigue(a), "con 1,5 de 2 ms ya no seguía")
  T.Cerrar(a)
  local b = T.Abrir()
  gastar(0.7)
  REVISA(not T.Sigue(b), "el segundo planificador del mismo cuadro no vio lo que gastó el primero")
  T.Cerrar(b)
  REVISA(T.Queda() == 0, "le quedaba tiempo al cuadro gastado: " .. tostring(T.Queda()))
  tic(0.02) -- otro cuadro: tiempo nuevo
  REVISA(T.Queda() > 1.9, "el cuadro nuevo no empezó con su tiempo")
  -- En modo ligero, la mitad.
  N.PonerAjuste("nucleo.ligero", true)
  REVISA(math.abs(T.Queda() - 1) < 0.01, "en modo ligero no es la mitad: " .. tostring(T.Queda()))
  N.PonerAjuste("nucleo.ligero", nil)
  -- Lo que espera a la pelea, con el cuadro ya gastado, igual avanza (al menos una cosa).
  local hechas = 0
  pelea(true)
  for i = 1, 5 do N.FueraDeCombate("prueba.o12." .. i, function() hechas = hechas + 1 gastar(1) end) end
  pelea(false)
  tic(0.02)
  local c = T.Abrir() gastar(2.5) T.Cerrar(c)
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  REVISA(hechas >= 1, "con el cuadro gastado no avanzó nada")
  REVISA(hechas < 5, "con el cuadro gastado hizo las 5 de una vez")
  for _ = 1, 10 do tic(0.02) RUN_TIMERS(1) end
  REVISA(hechas == 5, "no terminó lo que esperaba a la pelea: " .. hechas)
  REVISA(T.Medidas().pedazos > 0, "N.Tarea.Medidas no cuenta")
  T.TOPE = tope
  relojDeMentira(false)
end)

---------------------------------------------------------------------------
-- C63 / C64
---------------------------------------------------------------------------
PASO("C63: N.Plural por idioma", function()
  REVISA(N.Plural(0, "%d quête", "%d quêtes", "frFR") == "0 quête", "francés: 0 no es singular")
  REVISA(N.Plural(1, "%d quête", "%d quêtes", "frFR") == "1 quête" and N.Plural(2, "%d quête", "%d quêtes", "frFR") == "2 quêtes", "francés: 1/2 mal")
  local uno, varios = "%d задание", "%d задания||%d заданий"
  local function ru(n) return N.Plural(n, uno, varios, "ruRU") end
  REVISA(ru(1) == "1 задание" and ru(21) == "21 задание" and ru(101) == "101 задание", "ruso: 1, 21, 101 no son la forma de uno")
  REVISA(ru(2) == "2 задания" and ru(4) == "4 задания" and ru(22) == "22 задания", "ruso: 2-4 no son la forma de pocos")
  REVISA(ru(5) == "5 заданий" and ru(11) == "11 заданий" and ru(12) == "12 заданий" and ru(14) == "14 заданий" and ru(0) == "0 заданий",
    "ruso: 0, 5, 11-14 no son la forma de muchos: " .. ru(11))
  REVISA(N.Plural(0, "%d misión", "%d misiones", "esMX") == "0 misiones" and N.Plural(1, "%d misión", "%d misiones", "esMX") == "1 misión",
    "español: 0/1 mal")
  -- Con una sola forma de plural (sin «||»), vale para pocos y muchos.
  REVISA(N.Plural(3, uno, "%d заданий", "ruRU") == "3 заданий", "ruso con una sola forma de plural no la usó")
  -- Sin idioma, el del cliente.
  REVISA(N.Plural(2, "%d jefe", "%d jefes") == "2 jefes", "sin idioma se rompió el de siempre")
end)

PASO("C64: N.NivelMaximo", function()
  local g, h = rawget(_G, "GetMaxPlayerLevel"), rawget(_G, "GetMaxLevelForPlayerExpansion")
  GetMaxLevelForPlayerExpansion = nil
  GetMaxPlayerLevel = function() return 70 end
  REVISA(N.NivelMaximo() == 70, "no siguió al juego (70): " .. tostring(N.NivelMaximo()))
  GetMaxPlayerLevel = function() return SECRETO(70) end
  REVISA(N.NivelMaximo() == 60, "con un nivel secreto no volvió a 60")
  GetMaxPlayerLevel = nil
  REVISA(N.NivelMaximo() == 60, "sin la función del juego no dio 60")
  REVISA(N.NivelTope(60) == true and N.NivelTope(59) == false, "N.NivelTope mal")
  GetMaxPlayerLevel, GetMaxLevelForPlayerExpansion = g, h
end)

---------------------------------------------------------------------------
-- O17 / R19
---------------------------------------------------------------------------
PASO("O17: la caché de AlfaDatos tiene tope y guarda posiciones", function()
  REVISA(AD and AD.Cargar(), "no cargó el paquete de datos")
  if not (AD and AD.Listo()) then return end
  local ids = {}
  AD.Cada("misiones", function(q) ids[#ids + 1] = q return #ids >= 4000 end)
  local primera = AD.Mision(ids[1])
  local nivel = primera and primera.nivel
  for _, q in ipairs(ids) do AD.Mision(q) end
  for q = 900000, 900400 do AD.Mision(q) end -- (los que no están también ocupan su lugar)
  local n, tope = AD.CacheLineas("misiones")
  REVISA(n <= tope and n > 0, ("la caché pasó su tope: %d de %d"):format(n, tope))
  REVISA(n == tope, "la caché se vació entera al llenarse (" .. n .. " de " .. tope .. ")")
  -- La línea sale igual del bloque (posición) que antes (copia).
  collectgarbage("collect")
  local otra = AD.Mision(ids[1])
  REVISA(otra and otra.nivel == nivel, "la misión leída por su posición no es la misma")
  local m = AD.Medir("pnj")
  REVISA(m and m.hallados > 0 and m.kb < 2000, "buscar 500 PNJ deja demasiada memoria: " .. tostring(m and m.kb))
end)

PASO("R19: PNJ y objetos de fiesta", function()
  if not (AD and AD.Listo()) then return end
  local pf, of
  AD.Cada("pnj_fiesta", function(i) pf = i return true end)
  AD.Cada("obj_fiesta", function(i) of = i return true end)
  REVISA(pf and of, "el paquete no trae PNJ u objetos de fiesta")
  if not (pf and of) then return end
  local f = AD.Fiesta(pf)
  REVISA(type(f) == "table" and type(f[1]) == "number" and f[1] > 0, "AD.Fiesta no da el número de su fiesta")
  REVISA(AD.EsDeFiesta(-of) and type(AD.Fiesta(-of)) == "table", "un objeto del mundo de fiesta no se reconoce (ref < 0)")
  REVISA(#AD.Mundo(pf) > 0, "un PNJ de fiesta sin lugar")
  local comun
  AD.Cada("pnj", function(i) if not AD.Fiesta(i) then comun = i return true end end)
  REVISA(comun and AD.Fiesta(comun) == nil and not AD.EsDeFiesta(comun), "un PNJ de siempre salió de fiesta")
  REVISA(AD.Fiesta(0) == nil and AD.Fiesta("x") == nil, "AD.Fiesta con un id raro no dio nil")
end)

---------------------------------------------------------------------------
-- C11 / C12 / C71
---------------------------------------------------------------------------
PASO("C11/C12/C71: /alfa mapas con mapas raros", function()
  local Mp = N.Mapas
  local CM = C_Map
  local viejos = { CM.GetMapInfo, CM.GetWorldPosFromMapPos, CM.GetMapInfoAtPosition }
  local tipos = { [1] = 2, [2] = 3, [3] = 3, [4] = 4, [7] = 5, [8] = 5, [100] = 3, [290] = 3, [700] = 3 }
  local padre = { [2] = 1, [3] = 1, [4] = 3, [7] = 8, [8] = 7, [100] = 1, [290] = 1, [700] = 1 }
  CM.GetMapInfo = function(id) if tipos[id] then return { mapID = id, mapType = tipos[id], parentMapID = padre[id] } end end
  CM.GetWorldPosFromMapPos = function(id, v)
    if not tipos[id] then return nil end
    local x, y = v:GetXY()
    return 0, { x = 1000 - x * 100 - id, y = 1000 - y * 100 - id, GetXY = function(s) return s.x, s.y end }
  end
  -- El continente: izquierda zona 2, derecha zona 3; una mazmorra (tipo 4, hija de
  -- la 3) en la esquina de abajo; y un pedazo en ciclo (7 <-> 8) arriba a la izquierda.
  CM.GetMapInfoAtPosition = function(cont, x, y)
    if x >= 0.75 and y >= 0.75 then return CM.GetMapInfo(4) end
    if x < 0.25 and y < 0.25 then return CM.GetMapInfo(7) end
    return CM.GetMapInfo(x < 0.5 and 2 or 3)
  end
  local tope, lado, huecos, ms = Mp.TOPE, Mp.LADO, Mp.HUECOS, Mp.MS
  Mp.TOPE, Mp.LADO, Mp.HUECOS = 30, 8, 200
  AlfaNucleoDB.mapasMidiendo = nil
  -- C71 primero: lo que da una celda.
  local f8 = Mp.Fila(1, 0)
  REVISA(f8 == "0*2,2*2,3*4", "una fila con el ciclo arriba a la izquierda dio " .. tostring(f8))
  local f7 = Mp.Fila(1, 7)
  REVISA(f7 == "2*4,3*4", "la mazmorra (tipo 4) no subió a su zona: " .. tostring(f7))
  -- Medir: C11 sigue más allá del tope mientras haya mapas (100 y 290), no hasta el 700.
  local T = N.Tarea
  local tt = T.TOPE
  relojDeMentira(true)
  Mp.MS = 0.05 -- (unas 5 preguntas por cuadro: así se ve ir por partes)
  Mp.Medir()
  for _ = 1, 400 do
    local t = AlfaNucleoDB.mapasMidiendo
    if not t or t.fase == 2 then break end
    tic(0.05)
  end
  local t = AlfaNucleoDB.mapasMidiendo
  REVISA(t and t.fase == 2, "no pasó a la rejilla")
  REVISA(t and t.marcos[100] and t.marcos[290], "no siguió más allá del tope mientras había mapas")
  REVISA(t and not t.marcos[700], "siguió aunque ya había " .. Mp.HUECOS .. " ids seguidos sin mapa")
  -- C12: con el cuadro casi gastado, una fila se hace a pedazos y sigue tras un /reload.
  if t then t.enFila = nil t.fila = 0 t.rejilla = {} end
  T.TOPE = 0.00001
  Mp.MS = 0.00001
  tic(0.05)
  t = AlfaNucleoDB.mapasMidiendo
  REVISA(t and type(t.enFila) == "table" and t.enFila.col >= 1 and t.enFila.col < Mp.LADO, "la fila no quedó a medias con el cuadro gastado")
  REVISA(t and t.rejilla[1] and t.rejilla[1][1] == nil, "anotó la fila antes de terminarla")
  Mp.OlvidarSesion()
  Mp.Medir()
  T.TOPE, Mp.MS = tt, ms
  for _ = 1, 400 do if not Mp.Midiendo() then break end tic(0.05) end
  relojDeMentira(false)
  local db = AlfaNucleoDB.mapas
  REVISA(db and db.rejilla and db.rejilla[1] and db.rejilla[1][1] == f8 and db.rejilla[1][8] == f7,
    "la rejilla con filas a pedazos no es igual a la de una vez: " .. tostring(db and db.rejilla and db.rejilla[1] and db.rejilla[1][1]))
  -- C71: los bordes (x = 1 o y = 1 es la última casilla; fuera, 0).
  local filas = db and db.rejilla and db.rejilla[1]
  REVISA(Mp.ZonaEn(filas, 8, 1, 1) == 3, "la esquina de abajo a la derecha no es la última casilla")
  REVISA(Mp.ZonaEn(filas, 8, 0, 0.5) == 2 and Mp.ZonaEn(filas, 8, 0.999, 0.5) == 3, "los bordes de una fila mal")
  REVISA(Mp.ZonaEn(filas, 8, -0.01, 0.5) == 0 and Mp.ZonaEn(nil, 8, 0.5, 0.5) == 0, "fuera de la rejilla no dio 0")
  Mp.TOPE, Mp.LADO, Mp.HUECOS = tope, lado, huecos
  CM.GetMapInfo, CM.GetWorldPosFromMapPos, CM.GetMapInfoAtPosition = viejos[1], viejos[2], viejos[3]
  AlfaNucleoDB.mapas = nil
end)

---------------------------------------------------------------------------
-- C6 / C7
---------------------------------------------------------------------------
PASO("C6: quién la da, de lo aprendido, si las bases no lo saben", function()
  if not (AD and AD.Listo()) then return end
  local Ap = N.Aprende
  local sin, con
  AD.Cada("misiones", function(q)
    local m = Ap.Base.Mision(q)
    if m and #m.inicio == 0 and #m.conObjeto == 0 then sin = sin or q end
    if m and #m.inicio > 0 then con = con or q end
    return sin and con
  end)
  REVISA(sin, "no hay misiones sin «quién la da» en el paquete")
  if not sin then return end
  local d = Ap.Datos()
  d.m[sin] = { d = 777001, f = 1, t = 1 }
  d.m[con] = { d = 777002, f = 1, t = 1 }
  local r = AD.Mision(sin)
  REVISA(r and r.inicio[1] == 777001 and r.aprendido and r.aprendido.inicio, "lo aprendido no llenó «quién la da»")
  REVISA(#Ap.Base.Mision(sin).inicio == 0, "se cambió el registro de las bases")
  REVISA(AD.Mision(con).inicio[1] ~= 777002, "lo aprendido pisó lo que las bases sí saben")
  d.m[sin], d.m[con] = nil, nil
  -- Tomada sin hablar con nadie: se guarda dónde estabas (solo si nadie la da).
  local mi = Ap.MiLugar
  Ap.MiLugar = function() return 0, -9100, 400 end
  Ap.AlAceptar(nil, sin)
  REVISA(d.m[sin] and type(d.m[sin].l) == "table" and d.m[sin].l[2] == -9100, "no guardó dónde la tomaste")
  local r2 = AD.Mision(sin)
  REVISA(r2 and r2.lugarInicio and r2.lugarInicio.wx == -9100, "AD.Mision no da el lugar donde se toma")
  Ap.AlAceptar(nil, con)
  REVISA(not (d.m[con] and d.m[con].l), "guardó el lugar de una que las bases ya saben quién da")
  Ap.MiLugar = mi
  d.m[sin], d.m[con] = nil, nil
end)

PASO("C7: el lugar de un PNJ se corrige al hablar con él", function()
  if not (AD and AD.Listo()) then return end
  local Ap = N.Aprende
  local npc, p
  AD.Cada("pnj", function(i)
    local l = Ap.Base.Mundo(i)
    if #l == 1 and i < 200000 then npc, p = i, l[1] return true end
  end)
  REVISA(npc, "no hay un PNJ con un solo lugar")
  if not npc then return end
  local d = Ap.Datos()
  d.p[npc] = nil
  local guid, mi = UnitGUID, Ap.MiLugar
  UnitGUID = function(u) if u == "npc" then return "Creature-0-1-0-1-" .. npc .. "-0000000001" end return guid(u) end
  -- Donde las bases dicen: no se guarda nada.
  Ap.MiLugar = function() return p.c, p.wx + 5, p.wy end
  REVISA(Ap.AlHablar() == false and d.p[npc] == nil, "guardó un lugar que las bases ya tenían bien")
  FIRE_EVENT("GOSSIP_SHOW")
  REVISA(d.p[npc] == nil, "GOSSIP_SHOW guardó un lugar que las bases ya tenían")
  -- Lejos (Forever lo movió): se aprende, marcado como corrección, y AD.Mundo lo suma.
  Ap.MiLugar = function() return p.c, p.wx + 400, p.wy + 400 end
  FIRE_EVENT("QUEST_GREETING")
  REVISA(d.p[npc] and d.p[npc].cor == 1 and #d.p[npc] == 1, "no aprendió el lugar nuevo al hablar con él")
  -- 1.5.5 (lo del juego gana): un PNJ de un solo lugar en las bases que está en otro en
  -- Forever se queda con el de Forever (antes se sumaba detrás del de las bases).
  local w = AD.Mundo(npc)
  REVISA(#w == 1 and w[1].fuente == "aprendido" and w[1].wx == p.wx + 400, "AD.Mundo no pone el lugar corregido en vez del de las bases")
  REVISA(#Ap.Base.Mundo(npc) == 1, "se cambió la lista de las bases")
  -- En combate, nada.
  d.p[npc] = nil
  pelea(true)
  REVISA(Ap.AlHablar() == false and d.p[npc] == nil, "aprendió en plena pelea")
  pelea(false)
  UnitGUID, Ap.MiLugar = guid, mi
  d.p[npc] = nil
end)

---------------------------------------------------------------------------
-- R8 / O18 / R9
---------------------------------------------------------------------------
PASO("R8/O18: respaldos en su archivo, solo si cambió y sin lo de fábrica", function()
  REVISA(type(AlfaRespaldosDB) == "table", "no hay AlfaRespaldosDB")
  -- Los de antes se mudan solos.
  local guardado = AlfaRespaldosDB
  AlfaRespaldosDB = nil
  AlfaNucleoDB.respaldos = { lista = { { t = 5, v = "1.4.8", motivo = "semanal", ajustes = { ui = { scale = 1.2 } }, n = 9 } }, ultimo = 5 }
  local l = N.Respaldos()
  REVISA(#l == 1 and l[1].v == "1.4.8", "los respaldos de antes no se mudaron")
  REVISA(AlfaNucleoDB.respaldos.lista == nil and AlfaNucleoDB.respaldos.movido == 1, "los de antes se quedaron también en AlfaNucleoDB")
  -- Sin cambios no hay otro respaldo (salvo el que pides).
  local db = N.BaseAjustes()
  db.settings.nucleo = db.settings.nucleo or {}
  db.settings.nucleo.pruebaO18 = 7
  local fab = N.AjusteDeFabrica("nucleo.ligero")
  db.settings.nucleo.ligero = fab -- (un valor igual a fábrica guardado de antes)
  local ok1, r1 = N.Respaldar("semanal")
  REVISA(ok1 and r1 and r1.ajustes.nucleo and r1.ajustes.nucleo.pruebaO18 == 7, "no respaldó lo que cambiaste")
  REVISA(r1 and r1.ajustes.nucleo and r1.ajustes.nucleo.ligero == nil, "el respaldo guardó un valor de fábrica")
  local ok2, motivo = N.Respaldar("semanal")
  REVISA(ok2 == false and motivo == "igual", "sin cambios hizo otro respaldo")
  REVISA(N.Respaldar("manual") == true, "el que pides tú no se hizo")
  db.settings.nucleo.pruebaO18 = 8
  REVISA(N.Respaldar("semanal") == true, "con un cambio no respaldó")
  REVISA(#AlfaRespaldosDB.lista <= 3, "pasó de 3 respaldos")
  db.settings.nucleo.pruebaO18, db.settings.nucleo.ligero = nil, nil
  REVISA(N.FirmaTabla({ a = 1, b = { 2, 3 } }) == N.FirmaTabla({ b = { 2, 3 }, a = 1 }) and N.FirmaTabla({ a = 1 }) ~= N.FirmaTabla({ a = 2 }),
    "la firma de una tabla depende del orden o no ve los cambios")
  AlfaRespaldosDB = guardado
end)

PASO("R9: si AlfaNucleoDB llega vacío, lo dice y ofrece «Restaurar»", function()
  local real = AlfaNucleoDB
  local arch = N.ArchivoRespaldos()
  local huella, datos = arch.huella, arch.datos
  -- Lo valioso se copia (al salir) y la huella se anota.
  real.candado = real.candado or {}
  real.candado.prueba = { 6948 }
  REVISA(N.RespaldarDatos(true) == true and arch.datos and arch.datos.datos.candado.prueba[1] == 6948, "no copió lo valioso")
  REVISA(N.RespaldarDatos() == false, "sin cambios volvió a copiar lo valioso")
  FIRE_EVENT("PLAYER_LOGOUT")
  REVISA(type(arch.huella) == "table" and arch.huella.total > 0, "al salir no anotó la huella")
  -- Llega vacío.
  local avisado
  local h = N.Escuchar("ALFA_DATOS_DANADOS", function() avisado = true end)
  AlfaNucleoDB = {}
  arch.huella = { total = 500, n = {}, t = 1 }
  FIRE_EVENT("ADDON_LOADED", "Alfa_Nucleo")
  REVISA(N.DatosDanados() ~= nil and avisado, "con los datos vacíos no avisó")
  REVISA(N.RespaldarDatos(true) == false, "con los datos dañados respaldó encima")
  REVISA(N.AlSalirRespaldos() == false and arch.huella.total == 500, "al salir pisó la huella buena con la vacía")
  REVISA(N.AvisarDatosDanados() == true, "no salió el aviso con «Restaurar»")
  REVISA(N.RestaurarDatos() >= 1 and AlfaNucleoDB.candado and AlfaNucleoDB.candado.prueba[1] == 6948, "«Restaurar» no devolvió lo valioso")
  REVISA(N.DatosDanados() == nil, "tras restaurar siguió dañado")
  -- Sin huella (cuenta nueva), nada.
  AlfaNucleoDB = {}
  arch.huella = nil
  FIRE_EVENT("ADDON_LOADED", "Alfa_Nucleo")
  REVISA(N.DatosDanados() == nil, "una cuenta nueva (sin huella) dio la alarma")
  if N.Soltar then N.Soltar(h) end
  AlfaNucleoDB = real
  real.candado.prueba = nil
  arch.huella, arch.datos = huella, datos
end)

---------------------------------------------------------------------------
-- Kit: U14 / U19 / U23 / U28 / U36
---------------------------------------------------------------------------
PASO("U14: la tecla ocupada dice quién la usa", function()
  local t = K.TextoTeclaOcupada({ kind = "binding", name = "Saltar", action = "JUMP" })
  REVISA(t:find("Saltar", 1, true), "no dice quién la usa: " .. t)
  local largo = K.TextoTeclaOcupada({ kind = "addon", name = "UnAddonConUnNombreLarguísimoDeVerdad" })
  REVISA(largo:find("\226\128\166", 1, true) and not largo:find("Verdad", 1, true), "un nombre largo no se corta: " .. largo)
  REVISA(K.TextoTeclaOcupada({ kind = "gamepad" }) ~= K.TextoTeclaOcupada(nil), "el mando no se distingue")
  REVISA(K.TextoTeclaOcupada(nil) == K.L["Ya se usa: clic otra vez"], "sin saber quién, no dice lo de siempre")
end)

PASO("U19: clic derecho en un interruptor = como venía de fábrica, con Deshacer", function()
  local s = K.Interruptor(UIParent, { clave = "nucleo.ligero" })
  N.PonerAjuste("nucleo.ligero", true)
  s:Leer()
  REVISA(s:Valor() == true, "el interruptor no leyó su ajuste")
  FIRE(s, "OnClick", "RightButton")
  REVISA(N.Ajuste("nucleo.ligero") == false and s:Valor() == false, "el clic derecho no lo volvió a fábrica")
  REVISA(N.PuedeDeshacer and N.PuedeDeshacer(), "no dejó «Deshacer»")
  N.Deshacer()
  REVISA(N.Ajuste("nucleo.ligero") == true, "«Deshacer» no lo devolvió")
  FIRE(s, "OnClick", "LeftButton")
  REVISA(N.Ajuste("nucleo.ligero") == false, "el clic de siempre dejó de cambiarlo")
  pelea(true)
  N.PonerAjuste("nucleo.ligero", true)
  REVISA(K.InterruptorDeFabrica(s) == false and N.Ajuste("nucleo.ligero") == true, "en combate lo cambió")
  pelea(false)
  local sinClave = K.Interruptor(UIParent, {})
  REVISA(K.InterruptorDeFabrica(sinClave) == false, "sin clave hizo algo")
  N.PonerAjuste("nucleo.ligero", nil)
  s:Hide() sinClave:Hide()
end)

PASO("U23: la zona de clic de un botón de ícono mide al menos 24 px", function()
  local chico = K.BotonIcono(UIParent, "ic-cerrar", nil, { tam = 18 })
  local z = chico.alfaZonaClic
  REVISA(z and z[1] == 3 and z[2] == 3, "uno de 18 px no agrandó su zona a 24")
  chico:SetSize(10, 10)
  FIRE(chico, "OnSizeChanged", 10, 10)
  z = chico.alfaZonaClic
  REVISA(z and z[1] == 7, "al achicarlo no rehízo su zona")
  local grande = K.BotonIcono(UIParent, "ic-cerrar", nil, { tam = 28 })
  REVISA(grande.alfaZonaClic == nil, "uno de 28 px cambió su zona")
  chico:Hide() grande:Hide()
end)

PASO("U28: clic derecho en un aviso calla los de su módulo, con Deshacer", function()
  local a = K.Aviso({ titulo = "Prueba", texto = "Un aviso de prueba", pedido = true })
  local f = K.Avisos()[1]
  REVISA(f and f:IsShown(), "no salió el aviso")
  if not f then return end
  f.alfaFirma = "pesca"
  FIRE(f, "OnClick", "RightButton")
  REVISA(f:IsShown(), "el clic derecho cerró el aviso en vez de abrir el menú")
  REVISA(K.CallarFirma("pesca") == true and N.Ajuste("nucleo.avisos.pesca") == false, "no calló los avisos de Pesca")
  REVISA(N.PuedeDeshacer and N.PuedeDeshacer(), "no dejó «Deshacer»")
  N.Deshacer()
  REVISA(N.Ajuste("nucleo.avisos.pesca") ~= false, "«Deshacer» no los volvió a prender")
  REVISA(K.CallarFirma("errores") == false, "los avisos de errores se callaron desde un aviso")
  REVISA(K.MenuAviso(f) == true, "no abre el menú del aviso")
  pelea(true)
  REVISA(K.MenuAviso(f) == false, "en combate abrió el menú")
  pelea(false)
  if K.CerrarMenu then K.CerrarMenu() end
  if f.Cerrar then f:Cerrar() end
end)

PASO("U36: palabras parecidas en el buscador", function()
  local O = N.Ventana
  if not (O and O.Buscar) then REVISA(false, "no hay buscador") return end
  local function paginas(q)
    local out = {}
    for _, g in ipairs(O.Buscar(q) or {}) do if g.pageKey then out[g.pageKey] = true end end
    return out
  end
  -- (las que antes no encontraban nada de su página)
  REVISA(paginas("plata").comercio and paginas("cobre").comercio, "«plata» / «cobre» no encuentran Comercio")
  REVISA(paginas("anzuelo").pesca, "«anzuelo» no encuentra Pesca")
  REVISA(paginas("desollar").recoleccion and paginas("minerales").recoleccion, "«desollar» / «minerales» no encuentran Recolección")
  REVISA(type(O.SINONIMOS) == "table" and O.SINONIMOS.comercio == nil or not (function()
    for _, w in ipairs(O.SINONIMOS.comercio or {}) do if w == "plata" then return true end end
  end)(), "las parecidas van en los dos sentidos («comercio» -> «plata»)")
end)

-- Pedido del coordinador (lo vio el paquete C): el anuncio de subir de nivel
-- (AlfaAnuncio) tomaba el clic con alfa casi 0, al entrar y al irse.
PASO("Anuncio: invisible o yéndose nunca toma el ratón", function()
  TIEMPO(20)
  if K.QuitarAnuncio then K.QuitarAnuncio() end
  REVISA(K.Anuncio({ titulo = "¡Nivel 12!", texto = "La manada aúlla", estilo = "nivel", ya = true, enCombate = true,
    alClic = function() end, pista = "Clic: ver" }), "no salió el anuncio")
  local f = rawget(_G, "AlfaAnuncio")
  REVISA(f and f:IsShown(), "no se ve el anuncio")
  TIEMPO_CORTO(0.05)
  REVISA(f:GetAlpha() < 0.5, "el anuncio no estaba entrando (alfa " .. f:GetAlpha() .. ")")
  RATON_LIMPIO("anuncio entrando")
  TIEMPO_CORTO(1.5)
  REVISA(f.Toque:IsMouseEnabled(), "ya a la vista, el anuncio no toma su clic")
  -- Hasta que se va: en la salida (alfa bajando) ya no toma nada.
  local vio
  for _ = 1, 400 do
    TIEMPO_CORTO(0.05)
    if not f:IsShown() then break end
    if f:GetAlpha() < 0.4 and (f.alfaT or 0) > 2 then vio = true RATON_LIMPIO("anuncio yéndose") break end
  end
  REVISA(vio, "no se vio al anuncio irse")
  if K.QuitarAnuncio then K.QuitarAnuncio() end
  -- Con la subida de nivel del juego, igual.
  FIRE_EVENT("PLAYER_LEVEL_UP", 12)
  TIEMPO_CORTO(0.1)
  RATON_LIMPIO("tras PLAYER_LEVEL_UP")
  if K.QuitarAnuncio then K.QuitarAnuncio() end
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
