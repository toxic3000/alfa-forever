-- banco: BANCO_FIEL=1
-- Análisis 1.5.8 (caso): el caso real de Toxic, de punta a punta (solo mide e imprime; no falla).
-- Humano guerrero de la Alianza, nivel 35, Cocina 225/225, quiere Cocina Artesano.
-- Sus vuelos conocidos, su piedra (Menethil) y lo que su cuenta aprendió (el barco de Menethil a
-- Theramore) son los de su WTF del 02/12/2026 20:57 (solo números; ningún nombre).
--
-- CASO_FASE (variable de entorno):
--   estatico  la guía (a dónde manda), la ruta que arma N.Viaje desde cada origen y los caminos a pie
--             (Senderos y la red de antes) de cada tramo, con las zonas por donde pasan
--   flecha    el jugador parado donde Toxic tomó la captura (Marjal Revolcafango 65,5 66,6): qué
--             dice la flecha, qué dibuja el mapa (V.Trazos), qué viaje sigue, segundo a segundo
--   caminar   el jugador camina de verdad (7 yd/s, 30 cuadros por segundo, reloj fiel) desde
--             CASO_DESDE siguiendo lo que la flecha dice en cada momento; mide si apunta al camino,
--             si cambia de idea, y cuánto tarda en corregir al salirte
--   rodeo     Ruta.lua con la caminata directa medida x3 y x8,5 (P.Rodeo): ¿cambia la ruta?
-- CASO_DESDE: captura | theramore | muelle | ventormenta | nijel (de dónde sale)
-- Más: CASO_ESPERA (s de juego antes de poner el destino; 35 pasa la entrada), CASO_PANTALLA=1 (una
-- pantalla de carga justo antes: barco de otro continente, /reload), CASO_QUIETO (s parado), CASO_SEG
-- (s caminando), CASO_DESVIO (s: un salto de 80 yd de lado), CASO_DERIVA y CASO_DERIVA_SEG (irse de
-- lado caminando), CASO_FPS (30), CASO_PIEDRA=1 (la piedra lista, posada en Menethil).
-- Corre: ALFA_DIST=dist158-caso python -I docs/notas-1.5.8/caso/correr.py analisis158_caso_cocina.lua CASO_FASE=estatico
-- La captura de Toxic, tal cual: ... CASO_FASE=flecha CASO_DESDE=captura CASO_ESPERA=35 CASO_PANTALLA=1 CASO_QUIETO=45 CASO_FPS=60
-- Llegar en barco y caminar: ... CASO_FASE=caminar CASO_DESDE=muelle CASO_ESPERA=35 CASO_PANTALLA=1 CASO_QUIETO=0 CASO_SEG=120
PRUEBA_AREA("analisis 1.5.8 caso cocina")

local FASE = os.getenv("CASO_FASE") or "estatico"
local DESDE = os.getenv("CASO_DESDE") or "captura"
local FPS = tonumber(os.getenv("CASO_FPS") or "30")
local format, sqrt, floor, abs, atan2 = string.format, math.sqrt, math.floor, math.abs, math.atan2 or math.atan

-- El personaje de Toxic
UnitFactionGroup = function() return "Alliance", "Alianza" end
UnitRace = function() return "Humano", "Human", 1 end
UnitClass = function() return "Guerrero", "WARRIOR", 1 end
UnitLevel = function() return 35 end
UnitEffectiveLevel = UnitLevel
local HAB = { [185] = { 225, 225 }, [356] = { 225, 225 }, [129] = { 225, 300 }, [186] = { 122, 150 }, [164] = { 51, 75 } }
C_SkillInfo = C_SkillInfo or {}
C_SkillInfo.GetSkillLineInfoByID = function(id)
  local h = HAB[id]
  if not h then return nil end
  return { rank = h[1], maxRank = h[2], isHeader = false, name = "L" .. id }
end

-- Los orígenes (yardas del mundo; c = continente)
local ORIGEN = {
  ventormenta = { mapa = 1453, x = 0.62, y = 0.71 },          -- el distrito de mercaderes
  theramore = { c = 1, wx = -3825.4, wy = -4516.6 },           -- el maestro de vuelo (nodo 32): donde aterrizó a las 20:54
  muelle = { c = 1, wx = -4007, wy = -4730.3 },                -- el muelle del barco de Menethil (176231, lado b): 20:37
  captura = { mapa = 1445, x = 0.655, y = 0.666 },             -- la captura: Marjal Revolcafango 65,5 66,6
  nijel = { c = 1, wx = 139.2, wy = 1325.8 },                  -- Punta de Nijel (nodo 37): 20:49
}
-- (CASO_PIEDRA=1: la piedra de hogar en las bolsas y lista, con la posada de Menethil)
if os.getenv("CASO_PIEDRA") == "1" then
  C_Item = C_Item or {}
  local cuenta = C_Item.GetItemCount
  C_Item.GetItemCount = function(id, ...) if id == 6948 then return 1 end return cuenta and cuenta(id, ...) or 0 end
  C_Container = C_Container or {}
  C_Container.GetItemCooldown = function() return 0, 0, 1 end
  GetBindLocation = function() return "Mesón Aguahonda" end
end
if FIEL_POSICION_MAPA and ORIGEN[DESDE] then
  local o = ORIGEN[DESDE]
  if o.mapa then FIEL_POSICION_MAPA(o.mapa, o.x, o.y) else FIEL_POSICION(o.c, o.wx, o.wy) end
end

PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local AD = AlfaDatos
local V = N.Viaje
local P = V._p
local Cl = N.Cliente
local Ru = NS_OF("Alfa_Rutas")
local Of, G = Ru.OficiosGuia, Ru.Guia
local Mu = NS_OF("Alfa_Mundo")

-- Lo que el personaje sabe (WTF): los vuelos que conoce y su piedra.
local CONOCIDOS = { 2, 4, 5, 6, 7, 8, 12, 14, 16, 19, 26, 27, 28, 32, 37, 80 }
AlfaCharDB = AlfaCharDB or {}
AlfaCharDB.alfaViaje = AlfaCharDB.alfaViaje or {}
local cono = {}
for _, id in ipairs(CONOCIDOS) do cono[id] = true end
AlfaCharDB.alfaViaje.conocidos = cono
AlfaCharDB.alfaViaje.piedra = { c = 0, wx = -3809, wy = -829, nombre = "Mesón Aguahonda" }
P.version = (P.version or 0) + 1
if P.Olvidar then P.Olvidar() end
REVISA(V.Cargar and V.Cargar() ~= false, "no cargó Alfa_Viajes")
if AD and AD.Cargar then AD.Cargar() end

-- Nombres de zona (solo para leer la salida)
local ZONA = {
  [1411] = "Durotar", [1412] = "Mulgore", [1413] = "Baldíos", [1438] = "Teldrassil", [1439] = "Costa Oscura", [1440] = "Vallefresno",
  [1441] = "Mil Agujas", [1442] = "Sierra Espolón", [1443] = "Desolace", [1444] = "Feralas", [1445] = "Marjal Revolcafango",
  [1446] = "Tanaris", [1447] = "Azshara", [1448] = "Frondavil", [1449] = "Un'Goro", [1451] = "Silithus", [1454] = "Orgrimmar",
  [1456] = "Cima del Trueno", [1457] = "Darnassus", [1414] = "Kalimdor", [1415] = "Reinos del Este",
  [1416] = "Alterac", [1417] = "Arathi", [1418] = "Tierras Inhóspitas", [1419] = "Tierras Devastadas", [1424] = "Trabalomas",
  [1426] = "Dun Morogh", [1427] = "Garganta de Fuego", [1428] = "Estepas Ardientes", [1429] = "Elwynn", [1430] = "Paso de la Muerte",
  [1431] = "Bosque del Ocaso", [1432] = "Loch Modan", [1433] = "Crestagrana", [1434] = "Tuercespina", [1435] = "Pantano de las Penas",
  [1436] = "Páramos de Poniente", [1437] = "Los Humedales", [1453] = "Ventormenta", [1455] = "Forjaz",
}
local function zona(c, wx, wy)
  if not (c and wx and wy) then return "?" end
  local ok, id = pcall(C_Map.GetMapPosFromWorldPos, c, CreateVector2D(wx, wy))
  if not ok or not id then return "c" .. tostring(c) end
  return ZONA[id] or ("mapa " .. tostring(id))
end
local function enMapa(c, wx, wy)
  local ok, id, pos = pcall(C_Map.GetMapPosFromWorldPos, c, CreateVector2D(wx, wy))
  if not (ok and id and pos) then return "" end
  local x, y = pos:GetXY()
  return format("%s %.1f,%.1f", ZONA[id] or tostring(id), x * 100, y * 100)
end
local function yd(c1, x1, y1, c2, x2, y2)
  if c1 ~= c2 then return math.huge end
  return sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
end
local function largo(pts)
  local s = 0
  for k = 1, #pts - 3, 2 do s = s + sqrt((pts[k + 2] - pts[k]) ^ 2 + (pts[k + 3] - pts[k + 1]) ^ 2) end
  return s
end
-- Las zonas por donde pasa un camino (en orden, sin repetir seguidas), con las yardas en cada una.
local function zonasDe(c, pts)
  local out, ultima, acc = {}, nil, 0
  local function anotar(z, l)
    if z ~= ultima then out[#out + 1] = { z = z, yd = 0 } ultima = z end
    out[#out].yd = out[#out].yd + l
  end
  for k = 1, #pts - 3, 2 do
    local x1, y1, x2, y2 = pts[k], pts[k + 1], pts[k + 2], pts[k + 3]
    local l = sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
    local n = math.max(1, floor(l / 100))
    for t = 1, n do
      anotar(zona(c, x1 + (x2 - x1) * (t - 0.5) / n, y1 + (y2 - y1) * (t - 0.5) / n), l / n)
    end
  end
  local s = {}
  for _, z in ipairs(out) do if z.yd >= 50 then s[#s + 1] = format("%s %.0f", z.z, z.yd) end end
  return table.concat(s, " > ")
end
-- Un camino por los Senderos, esperando a que termine (como la flecha, cuadro a cuadro).
local function sendero(c, x1, y1, x2, y2, z2)
  local pts, info
  local n0 = (V.SenderosMedidas().nodos or 0)
  local t0 = os.clock()
  local cuadros = 0
  for _ = 1, 3000 do
    pts, info = V.Sendero(c, x1, y1, x2, y2, nil, nil, z2)
    if pts or info ~= "buscando" then break end
    RUN_TIMERS(1)
    cuadros = cuadros + 1
  end
  return pts, info, (V.SenderosMedidas().nodos or 0) - n0, os.clock() - t0, cuadros
end
local function red(c, x1, y1, x2, y2)
  local f = P.Senderos and P.Senderos.RedVieja
  if not f then return nil, "sinRed" end
  if P.PrepararCaminos then P.PrepararCaminos() end
  for _ = 1, 50 do
    if P.caminos then break end
    RUN_TIMERS(1)
  end
  return f(c, x1, y1, x2, y2)
end
local function describirCamino(etq, c, pts, info, extra)
  if not pts then
    print(format("CASO   %s: SIN CAMINO (%s) %s", etq, tostring(info), extra or ""))
    return
  end
  local L = largo(pts)
  local r = yd(c, pts[1], pts[2], c, pts[#pts - 1], pts[#pts])
  print(format("CASO   %s: %.0f yd (recta %.0f, x%.2f) %d puntos %s", etq, L, r, r > 0 and L / r or 0, #pts / 2, extra or ""))
  print("CASO     por: " .. zonasDe(c, pts))
end

-- El destino: Dirge (VMaNGOS, PNJ 8125, misión 6610 «Clamlette Surprise»)
local DIRGE_VM = { c = 1, wx = -7168.27, wy = -3850.27 }

local function origen(nombre)
  local o = ORIGEN[nombre]
  if o.c then return { c = o.c, wx = o.wx, wy = o.wy } end
  local c, wx, wy = Cl.MapaAMundo(o.mapa, o.x * 100, o.y * 100)
  return { c = c, wx = wx, wy = wy }
end

local function tramos(etq, desde, hasta, op)
  op = op or {}
  op.velocidad = op.velocidad or 7
  op.faccion = op.faccion or 1
  op.conocidos = op.conocidos or cono
  -- (la ruta se guarda 5 s por inicio y final, sin mirar op.conocidos: se olvida antes de cada pregunta)
  if P.Olvidar then P.Olvidar() end
  local r, m = V.Ruta(desde, hasta, op)
  if not r then print(format("CASO RUTA %s: nada (%s)", etq, tostring(m))) return nil end
  local tot = (r[1].segundos or 0) + (r[1].resto or 0)
  print(format("CASO RUTA %s: %d tramos, %d s (%.1f min)", etq, #r, tot, tot / 60))
  for i, t in ipairs(r) do
    local d, h = t.desde, t.hasta
    print(format("CASO   %d. %-7s %5d s  %s -> %s  yd=%s nodos=%s transp=%s espera=%s", i, tostring(t.tipo), t.segundos or 0,
      enMapa(d.c, d.wx, d.wy), enMapa(h.c, h.wx, h.wy), tostring(t.yardas), t.nodos and table.concat(t.nodos, ">") or "-",
      tostring(t.transporte), tostring(t.espera)))
  end
  return r
end

if FASE == "estatico" then
  PASO("1. a dónde manda la guía (Cocina 1-300, el rango Artesano)", function()
    local def, ctx = Of.Armar(185)
    REVISA(def ~= nil, "no se armó la guía")
    local t4 = ctx and ctx.trenes[4]
    print(format("CASO TREN Artesano: %s quest=%s npc=%s fin=%s", tostring(t4 and t4.t), tostring(t4 and t4.quest), tostring(t4 and t4.npc), tostring(t4 and t4.fin)))
    local m = AD.Mision and AD.Mision(6610)
    print(format("CASO MISION 6610: inicio=%s fin=%s nivel=%s oficio=%s hechizo=%s", tostring(m and m.inicio and m.inicio[1]),
      tostring(m and m.fin and m.fin[1]), tostring(m and (m.minNivel or m.nivelMin or m.min)), tostring(m and m.oficio and table.concat(m.oficio, ":")), tostring(m and m.hechizo)))
    for _, id in ipairs({ 6611, 6612 }) do
      local q = AD.Mision and AD.Mision(id)
      print(format("CASO MISION %d (aviso): inicio=%s fin=%s lado=%s", id, tostring(q and q.inicio and q.inicio[1]), tostring(q and q.fin and q.fin[1]),
        tostring(AD.Lado and select(2, pcall(AD.Lado, id)))))
    end
    local l = AD.Lugares and AD.Lugares("pnj", 8125)
    for i, w in ipairs(type(l) == "table" and l or {}) do
      print(format("CASO DIRGE lugar %d: c=%s wx=%.1f wy=%.1f (%s) a %.0f yd del de VMaNGOS", i, tostring(w.c), w.wx or 0, w.wy or 0,
        enMapa(w.c, w.wx, w.wy), yd(w.c, w.wx, w.wy, 1, DIRGE_VM.wx, DIRGE_VM.wy)))
    end
    local Gg = rawget(_G, "AlfaGuia")
    while Gg and Gg.Pestanas and #Gg.Pestanas() > 0 do Gg.CerrarPestana(1, true) end
    REVISA(Of.Abrir(185), "no abrió la guía")
    RUN_TIMERS(3)
    Ru.GuiaP.Pedir(true)
    local i, v = G.PasoVivo()
    print(format("CASO VIVO paso %s: %s", tostring(i), tostring(v and v.texto)))
    for j, o in ipairs(v and v.objetivos or {}) do
      print(format("CASO   obj %d [%s] %s mapa=%s %s,%s mundo=%s", j, tostring(o.estado), tostring(o.texto), tostring(o.mapa),
        tostring(o.x), tostring(o.y), o.mundo and format("%s,%.0f,%.0f (%s)", tostring(o.mundo.c), o.mundo.wx or 0, o.mundo.wy or 0, zona(o.mundo.c, o.mundo.wx, o.mundo.wy)) or "-"))
    end
    local d = V.DestinoActual()
    local c, wx, wy = V.MundoDestino()
    print(format("CASO DESTINO de la flecha: %s mapa=%s %s,%s -> mundo %s,%.1f,%.1f (%s) a %.0f yd de Dirge (VMaNGOS)", tostring(d and d.label),
      tostring(d and d.map), tostring(d and d.x), tostring(d and d.y), tostring(c), wx or 0, wy or 0, c and zona(c, wx, wy) or "?",
      c and yd(c, wx, wy, 1, DIRGE_VM.wx, DIRGE_VM.wy) or -1))
  end)

  local DEST
  PASO("2. la ruta que arma N.Viaje desde cada origen (vuelos de Toxic, sin piedra)", function()
    local c, wx, wy = V.MundoDestino()
    DEST = c and { c = c, wx = wx, wy = wy } or DIRGE_VM
    for _, nombre in ipairs({ "ventormenta", "muelle", "theramore", "captura", "nijel" }) do
      tramos(nombre, origen(nombre), DEST, { piedra = false })
    end
    -- Con Gadgetzan (39) conocido: lo que Alfa haría si supiera el vuelo
    local c2 = {}
    for k, v in pairs(cono) do c2[k] = v end
    c2[39] = true
    tramos("theramore+vueloGadgetzan", origen("theramore"), DEST, { piedra = false, conocidos = c2 })
    tramos("ventormenta+vueloGadgetzan", origen("ventormenta"), DEST, { piedra = false, conocidos = c2 })
    -- Los muelles de Tanaris (Puerto Bonvapor) y su barco al puerto del este
    for _, t in ipairs(P.Red().transportes) do
      if t.id == 11391 or t.id == 176231 or t.id == 11616 or t.id == 20808 then
        print(format("CASO BARCO %s: a=%s b=%s periodo=%s faccion=%s", tostring(t.id), enMapa(t.a.c, t.a.wx, t.a.wy), enMapa(t.b.c, t.b.wx, t.b.wy),
          tostring(t.periodo), tostring(t.faccion)))
      end
    end
    for _, id in ipairs({ 31, 32, 37, 39, 40, 80 }) do
      local nd = V.Nodo(id)
      local salen = P.Red().vuelos[id]
      local s = {}
      for b, y in pairs(salen or {}) do s[#s + 1] = b .. ":" .. y end
      table.sort(s)
      print(format("CASO NODO %d %s faccion=%s salen={%s}", id, nd and enMapa(nd.c, nd.wx, nd.wy) or "?", tostring(nd and nd.faccion), table.concat(s, " ")))
    end
  end)

  PASO("3. los caminos a pie hasta Dirge (Senderos y la red de antes)", function()
    TIEMPO(32) -- (pasa la entrada: los primeros 30 s una búsqueda larga se deja)
    local D = DEST or DIRGE_VM
    for _, nombre in ipairs({ "theramore", "captura", "muelle" }) do
      local o = origen(nombre)
      local pts, info, nodos, seg, cuadros = sendero(o.c, o.wx, o.wy, D.wx, D.wy)
      local b = V.SenderosMedidas().ultima
      if not pts and b then
        print(format("CASO   (la búsqueda quedó: hecha=%s franja=%s esperaCuadros=%s motivo=%s corredor=%s; NOW=%.1f)", tostring(b.hecha),
          tostring(b.franja), tostring(b.esperaCuadros), tostring(b.motivo), tostring(b.corredor), GetTime()))
      end
      describirCamino("Senderos " .. nombre .. " -> Dirge", o.c, pts, info, format("[%d celdas, %.1f s de CPU, %d cuadros]", nodos, seg, cuadros))
      local r, ri = red(o.c, o.wx, o.wy, D.wx, D.wy)
      describirCamino("Red de antes " .. nombre .. " -> Dirge", o.c, r, ri)
    end
    -- Lo que de verdad se camina: de Theramore a Gadgetzan pasando por el Gran Elevador
    local ELEV_ARRIBA = { -4665.4, -1827.7 } -- (Alfa_Viajes/Elevadores.lua, 3-6)
    local o = origen("theramore")
    local a, ia, na = sendero(1, o.wx, o.wy, ELEV_ARRIBA[1], ELEV_ARRIBA[2])
    describirCamino("Senderos Theramore -> el Gran Elevador (arriba)", 1, a, ia, format("[%d celdas]", na))
    local ELEV_ABAJO = { -5399.2, -2504.6 }
    local b, ib, nb = sendero(1, ELEV_ABAJO[1], ELEV_ABAJO[2], D.wx, D.wy)
    describirCamino("Senderos el elevador de abajo -> Dirge", 1, b, ib, format("[%d celdas]", nb))
    -- Puerto Bonvapor (muelle del barco 11391) -> Dirge
    local pb, ipb, npb = sendero(1, -6933, -4951, D.wx, D.wy)
    describirCamino("Senderos Puerto Bonvapor -> Dirge", 1, pb, ipb, format("[%d celdas]", npb))
    -- Nijel -> Dirge
    local nj = origen("nijel")
    local pn, ipn, npn = sendero(1, nj.wx, nj.wy, D.wx, D.wy)
    describirCamino("Senderos Punta de Nijel -> Dirge", 1, pn, ipn, format("[%d celdas]", npn))
  end)
end

---------------------------------------------------------------------------
-- El rodeo (1.5.1, P.Rodeo): con la caminata medida 3 veces la recta, ¿la ruta cambia?
---------------------------------------------------------------------------
if FASE == "rodeo" then
  PASO("la caminata directa medida x3: ¿qué arma Ruta.lua?", function()
    local Gg = rawget(_G, "AlfaGuia")
    while Gg and Gg.Pestanas and #Gg.Pestanas() > 0 do Gg.CerrarPestana(1, true) end
    REVISA(Of.Abrir(185), "no abrió la guía")
    RUN_TIMERS(3)
    Ru.GuiaP.Pedir(true)
    local function mostrar(etq)
      P.Olvidar()
      local r, m = V.Ruta()
      if not r then print("CASO RODEO " .. etq .. ": nada " .. tostring(m)) return end
      local s = {}
      for _, l in ipairs(r) do
        s[#s + 1] = format("%s %ds %s->%s", l.tipo, l.segundos, enMapa(l.desde.c, l.desde.wx, l.desde.wy), enMapa(l.hasta.c, l.hasta.wx, l.hasta.wy))
      end
      print(format("CASO RODEO %s: total %d s | %s", etq, r[1].segundos + r[1].resto, table.concat(s, " | ")))
    end
    local antes = P.Rodeo
    mostrar("sin rodeo")
    P.Rodeo = function() return 3.0 end
    mostrar("rodeo x3")
    P.Rodeo = function() return 8.5 end
    mostrar("rodeo x8,5 (la red de antes)")
    P.Rodeo = antes
  end)
end

---------------------------------------------------------------------------
-- La flecha en vivo: reloj fiel, FPS cuadros por segundo, el jugador se mueve de verdad
---------------------------------------------------------------------------
if FASE == "flecha" or FASE == "caminar" then
  RELOJ_FIEL()
  local Tr = Mu and Mu.Trayecto
  local S = P.S
  local yo = origen(DESDE)
  local function poner(c, wx, wy) yo = { c = c, wx = wx, wy = wy } FIEL_POSICION(c, wx, wy) end
  poner(yo.c, yo.wx, yo.wy)
  local dt = 1 / FPS
  local t = 0
  local function cuadro()
    RATON_ADELANTAR(dt, dt, true)
    t = t + dt
  end
  local function rumbo(dn, dw)
    if not (dn and dw) or (dn == 0 and dw == 0) then return nil end
    -- (0 = norte, 90 = oeste... como brújula: 0 N, 90 E, 180 S, 270 O)
    local a = math.deg(atan2(-dw, dn))
    if a < 0 then a = a + 360 end
    return a
  end
  local function difAng(a, b)
    if not (a and b) then return nil end
    local d = abs(a - b) % 360
    if d > 180 then d = 360 - d end
    return d
  end
  local function cardinal(a)
    if not a then return "-" end
    local n = { "N", "NE", "E", "SE", "S", "SO", "O", "NO" }
    return n[floor((a + 22.5) / 45) % 8 + 1]
  end
  -- Lo que dibuja el mapa (y el minimapa: LineaJuego usa los mismos caminos)
  local function dibujado()
    if not (Tr and Tr.Caminos) then return nil end
    local ok, cs = pcall(Tr.Caminos)
    if not ok or type(cs) ~= "table" then return nil end
    local out = { n = 0, yd = 0, partes = {} }
    for _, cm in ipairs(cs) do
      local L = 0
      for k = 2, (cm.n or #(cm.x or {})) do L = L + sqrt((cm.x[k] - cm.x[k - 1]) ^ 2 + (cm.y[k] - cm.y[k - 1]) ^ 2) end
      out.partes[#out.partes + 1] = format("%s:%dpts/%.0fyd", tostring(cm.kind), cm.n or #(cm.x or {}), L)
      out.n = out.n + 1
      out.yd = out.yd + L
      if not out.primero then out.primero = cm end
    end
    return out
  end
  -- El rumbo de la línea dibujada desde ti: el punto de la línea más cercano y 40 yd más adelante
  local function rumboLinea(cm)
    if not (cm and cm.x and (cm.n or #cm.x) >= 2) then return nil end
    local n = cm.n or #cm.x
    local mejor, md = 1, math.huge
    for k = 1, n do
      local d = (cm.x[k] - yo.wx) ^ 2 + (cm.y[k] - yo.wy) ^ 2
      if d < md then mejor, md = k, d end
    end
    local acc, k = 0, mejor
    while k < n and acc < 40 do
      acc = acc + sqrt((cm.x[k + 1] - cm.x[k]) ^ 2 + (cm.y[k + 1] - cm.y[k]) ^ 2)
      k = k + 1
    end
    return rumbo(cm.x[k] - yo.wx, cm.y[k] - yo.wy), sqrt(md)
  end
  local function piernas()
    local s = {}
    for i, l in ipairs(S.legs or {}) do
      s[#s + 1] = format("%s%s(%s)", i == S.ci and "*" or "", tostring(l.kind), l.kind == "fly" and table.concat(l.stops or {}, ">") or tostring(l.seconds))
    end
    return table.concat(s, " ")
  end
  local ultMuestra = -1
  local est, dist, ang, dn, dw, medido
  local function muestrear()
    if t - ultMuestra >= 0.12 - 1e-6 then
      ultMuestra = t
      est, dist, ang, dn, dw, medido = V.Muestra()
    end
  end
  local function linea(etq)
    local fuente = V.CaminoDeLaFlecha and V.CaminoDeLaFlecha()
    local ca = S.camino
    local cl = ca and ca.pts and largo(ca.pts) or 0
    local d = dibujado()
    local rl, dl = rumboLinea(d and d.primero)
    local rf = rumbo(dn, dw)
    local _, ydU, _, segU = V.UltimaMuestra()
    print(format("CASO %s t=%5.1f %s | flecha %s %s yd (%s) rumbo %s %s | seg=%s | viaje v%d planes=%d [%s] | camino %s %d pts %.0f yd | mapa %s (%s) rumbo %s a %.0f yd, dif %s°",
      etq, t, enMapa(yo.c, yo.wx, yo.wy), tostring(est), dist and format("%.0f", dist) or "-", medido and "camino" or "recta",
      rf and format("%.0f°", rf) or "-", cardinal(rf), segU and format("%.0f", segU) or "-", S.version % 1000000, S.planes or 0, piernas(),
      tostring(fuente), ca and ca.pts and #ca.pts / 2 or 0, cl, d and format("%.0f yd", d.yd) or "nada", d and table.concat(d.partes, ",") or "",
      rl and format("%.0f°", rl) or "-", dl or -1, (rl and rf) and format("%.0f", difAng(rl, rf)) or "-"))
    return rf, rl
  end

  PASO("la guía pone su destino", function()
    -- (CASO_ESPERA: segundos de juego antes de poner el destino; con 35 pasa la entrada de los
    -- Senderos, ENTRANDO = 30 s, como quien llega en grifo o en barco sin pantalla de carga)
    local espera = tonumber(os.getenv("CASO_ESPERA") or "0")
    for _ = 1, floor(espera * FPS) do cuadro() end
    -- (CASO_PANTALLA=1: acabas de cruzar de continente en barco: la pantalla de carga, como el juego)
    if os.getenv("CASO_PANTALLA") == "1" then
      FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
      FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
      print("CASO pantalla de carga (llegaste en barco de otro continente)")
    end
    local Gg = rawget(_G, "AlfaGuia")
    while Gg and Gg.Pestanas and #Gg.Pestanas() > 0 do Gg.CerrarPestana(1, true) end
    REVISA(Of.Abrir(185), "no abrió la guía")
    for _ = 1, FPS * 3 do cuadro() end
    Ru.GuiaP.Pedir(true)
    local d = V.DestinoActual()
    print(format("CASO destino: %s (%s)", tostring(d and d.label), d and enMapa(V.MundoDestino()) or "-"))
    print(format("CASO la flecha a la vista: %s", tostring(rawget(_G, "AlfaNavArrow") and AlfaNavArrow:IsShown())))
  end)

  PASO("parado donde está (" .. DESDE .. "): los primeros CASO_QUIETO s", function()
    for s = 1, tonumber(os.getenv("CASO_QUIETO") or "40") do
      for _ = 1, FPS do cuadro() muestrear() end
      if s <= 12 or s % 4 == 0 then linea("quieto") end
    end
  end)

  if FASE == "caminar" then
    PASO("camina siguiendo la flecha", function()
      local SEG = tonumber(os.getenv("CASO_SEG") or "900")
      local VEL = 7
      local DESVIO_EN = tonumber(os.getenv("CASO_DESVIO") or "120")
      local rumbos, giros, vueltas = {}, 0, 0
      local antesRumbo
      local desviado, corrige
      local recorrido = 0
      local ultimoPrint = -1
      local llego = false
      local planesAntes = S.planes or 0
      local versionAntes = S.version
      local cambiosCamino, ultimoCamino = 0, nil
      local deriva
      for s = 1, SEG * FPS do
        muestrear()
        if est == "arrived" or est == "search" then llego = true break end
        -- (CASO_DERIVA: a ese segundo te vas de lado, 90° a la derecha de la flecha, CASO_DERIVA_SEG
        -- segundos sin mirarla, como quien sigue otro sendero; luego vuelves a seguirla)
        local derivaEn, derivaSeg = tonumber(os.getenv("CASO_DERIVA") or ""), tonumber(os.getenv("CASO_DERIVA_SEG") or "12")
        if derivaEn and t >= derivaEn and t < derivaEn + derivaSeg and dn and dw then
          if not deriva then
            local l = sqrt(dn * dn + dw * dw)
            deriva = { t = t, dn = -dw / l, dw = dn / l, firma = ultimoCamino }
            linea("DERIVA")
          end
          poner(yo.c, yo.wx + deriva.dn * VEL * dt, yo.wy + deriva.dw * VEL * dt)
          recorrido = recorrido + VEL * dt
          if not deriva.fuera and S.camino and S.camino.fuera then
            deriva.fuera = t - deriva.t
            print(format("CASO   deriva: la flecha nota que te saliste a los %.1f s (%.0f yd de lado)", deriva.fuera, deriva.fuera * VEL))
          end
          if math.floor((t - deriva.t) * FPS) % FPS == 0 then linea("deriva") end
        elseif est == "travel" and dn and dw then
          local l = sqrt(dn * dn + dw * dw)
          if l > 0.5 then
            local paso = math.min(l, VEL * dt)
            poner(yo.c, yo.wx + dn / l * paso, yo.wy + dw / l * paso)
            recorrido = recorrido + paso
          end
        elseif est == "instruction" then
          -- (un tramo de vuelo o barco: aquí el análisis se detiene: lo cuenta)
          linea("instruccion")
          break
        end
        cuadro()
        -- El camino que sigue la flecha cambió (otra búsqueda): cuántas veces
        local ca = S.camino
        local firma = ca and ca.pts and (#ca.pts .. ":" .. floor(ca.pts[#ca.pts - 1] or 0) .. ":" .. floor(largo(ca.pts))) or "nada"
        if firma ~= ultimoCamino then
          cambiosCamino = cambiosCamino + 1
          ultimoCamino = firma
          if deriva and not deriva.nuevo and t > deriva.t then
            deriva.nuevo = t - deriva.t
            print(format("CASO   deriva: camino nuevo a los %.1f s de empezar a irte de lado (%s)", deriva.nuevo, firma))
          end
        end
        -- El desvío: te sales 80 yd del camino (a tu derecha) y vuelves a seguir la flecha
        if not desviado and t >= DESVIO_EN and dn and dw then
          local l = sqrt(dn * dn + dw * dw)
          if l > 0 then
            poner(yo.c, yo.wx - dw / l * 80, yo.wy + dn / l * 80)
            desviado = { t = t, version = S.version, camino = firma }
            linea("DESVIO")
          end
        end
        if desviado and not corrige then
          local rf, rl = rumbo(dn, dw), nil
          local d = dibujado()
          rl = rumboLinea(d and d.primero)
          if S.camino and not S.camino.fuera and firma ~= desviado.camino then
            corrige = { t = t - desviado.t }
            print(format("CASO   corrige: camino nuevo a los %.1f s del desvío", corrige.t))
          end
        end
        if t - ultimoPrint >= 5 then
          ultimoPrint = t
          local rf = linea("camina")
          if antesRumbo and rf and difAng(antesRumbo, rf) > 100 then vueltas = vueltas + 1 end
          antesRumbo = rf
        end
      end
      linea("fin")
      local c, wx, wy = V.MundoDestino()
      print(format("CASO RESUMEN llegó=%s en %.0f s, caminó %.0f yd; queda %.0f yd en recta; planes %d, versiones del viaje %d, caminos distintos %d, giros >100° entre muestras de 5 s: %d",
        tostring(llego), t, recorrido, yd(yo.c, yo.wx, yo.wy, c, wx, wy), (S.planes or 0) - planesAntes, S.version - versionAntes, cambiosCamino, vueltas))
    end)
  end
end

PRUEBA_FIN()
