-- Prueba de la 1.4.9 (paquete E): la flecha sigue la ruta de Alfa (N.Viaje).
--
-- Toxic: «la flecha es lo más delicado: tiene que quedar igual de bien o
-- mejor, con los tramos correctos». Aquí la flecha DE VERDAD (su OnUpdate, su
-- placa de llegada y su tarjeta del viaje) recorre de punta a punta los 30
-- viajes de prueba_149_viaje.lua: el jugador camina hacia donde apunta la
-- flecha, vuela cuando dice «Vuela a ...», sube al barco en el muelle y baja
-- al otro lado, cruza el portal. En cada viaje se revisa que:
--   * llegue (la placa «Llegaste»), sin errores de Lua;
--   * los tramos que se esperan salgan (el zepelín, el tranvía, el barco de Forever...);
--   * cada vuelo, barco, zepelín, tranvía y portal enseñe su tarjeta de Alfa;
--   * la ruta la decida Alfa (V.Fuente() == "propio" en los tramos de viaje).
-- Y además: un /reload a bordo del zepelín (sigue donde iba), el combate al
-- cambiar de destino (la del motor mientras tanto, la de Alfa al salir), el
-- aterrizaje (se planea desde donde bajaste) y la piedra de hogar (su placa).
PRUEBA_AREA("1.4.9 flecha")
PRUEBA_ENTRAR()
-- puente 1.5.0: sin Polestar «Alfa» no existe (el banco da un comodín): se mira con rawget.
local A, N = rawget(_G, "Alfa"), AlfaNucleo
if type(A) ~= "table" then A = {} end
local V = N and N.Viaje
local P = V and V._p
local S = P and P.S
local Cl = AlfaBase.Cliente
local Nav = rawget(A, "Nav")
local C = rawget(A, "Compat")
local Arrow = Nav and Nav.arrow or (V and V.Flecha and V.Flecha())

-- El jugador simulado: dónde está, si vuela, si pelea.
local POS = { c = 1, wx = 0, wy = 0 }
local estado = { vuelo = false, pelea = false, instancia = false }
local guarda = {}
local function poner(t, k, v)
  guarda[#guarda + 1] = { t, k, rawget(t, k) }
  rawset(t, k, v)
end
local function montar()
  poner(Cl, "PosicionJugador", function() return POS.c, POS.wx, POS.wy end)
  poner(C, "GetPlayerWorldPosition", function() return POS.c, POS.wx, POS.wy end)
  poner(Cl, "EnVuelo", function() return estado.vuelo end)
  poner(C, "IsOnTaxi", function() return estado.vuelo end)
  poner(_G, "UnitOnTaxi", function() return estado.vuelo end)
  poner(Cl, "EnInstancia", function() return estado.instancia end)
  poner(C, "IsInInstance", function() return estado.instancia end)
  poner(_G, "InCombatLockdown", function() return estado.pelea end)
  poner(Cl, "EnCombate", function() return estado.pelea end)
  poner(_G, "GetPlayerFacing", function() return 0 end)
  poner(Cl, "Orientacion", function() return 0 end)
end
local function desmontar()
  for i = #guarda, 1, -1 do local g = guarda[i] rawset(g[1], g[2], g[3]) end
  guarda = {}
end

-- Un punto del mundo en un mapa de la época (marco "e"): el más chico que lo tenga.
local ERA = rawget(A, "MapFrames") and A.MapFrames.era or Cl.MARCOS_ERA or {}
local sinteticos = 0
local function aMapa(c, wx, wy)
  local mejor, area
  for mapa, b in pairs(ERA) do
    if b.c == c then
      local y = (wx - b.top) / (b.bottom - b.top) * 100
      local x = (wy - b.left) / (b.right - b.left) * 100
      if x >= 0 and x <= 100 and y >= 0 and y <= 100 then
        local a = math.abs((b.bottom - b.top) * (b.right - b.left))
        if not area or a < area then mejor, area = { mapa, x, y }, a end
      end
    end
  end
  if mejor then return mejor[1], mejor[2], mejor[3] end
  -- puente 1.5.0: sin Polestar nadie llena los marcos de la época (en el juego el mapa
  -- lo da C_Map). Un marco de 1000 yd alrededor del punto, en Cl.MARCOS_ERA: Alfa lo lee
  -- igual que lee los del motor (Cl.MapaAMundo con marco "e").
  if not rawget(A, "MapFrames") then
    sinteticos = sinteticos + 1
    local id = 90000 + sinteticos
    ERA[id] = { c = c, top = wx + 500, bottom = wx - 500, left = wy + 500, right = wy - 500 }
    return id, 50, 50
  end
end

local function p(c, x, y) return { c = c, wx = x, wy = y } end
-- Los mismos 30 viajes de prueba_149_viaje.lua.
local VIAJES = {
  { "Orgrimmar a Entrañas (zepelín)", "Horde", p(1, 1677.6, -4315.7), p(0, 1642.1, 239.8), { "zeppelin" } },
  { "Orgrimmar a Grom'gol (zepelín)", "Horde", p(1, 1677.6, -4315.7), p(0, -12432.8, 205.2), { "zeppelin" } },
  { "Entrañas a Grom'gol (zepelín)", "Horde", p(0, 1642.1, 239.8), p(0, -12432.8, 205.2), { "zeppelin" } },
  { "El Cruce a Trinquete", "Horde", p(1, -405.3, -2645.3), p(1, -1051.4, -3653.8), { "fly" } },
  { "Orgrimmar a Cima del Trueno", "Horde", p(1, 1677.6, -4315.7), p(1, -1197.2, 29.7), { "fly" } },
  { "El Cruce a Bahía del Botín (barco)", "Horde", p(1, -405.3, -2645.3), p(0, -14457, 496.4), { "fly", "boat" } },
  { "Cima del Trueno a Entrañas", "Horde", p(1, -1197.2, 29.7), p(0, 1642.1, 239.8), { "fly", "zeppelin" } },
  { "Orgrimmar a Molino Tarren", "Horde", p(1, 1677.6, -4315.7), p(0, -4.9, -934.9), { "zeppelin", "fly" } },
  { "A pie por Durotar", "Horde", p(1, -600, -4250), p(1, 300, -4700), {} },
  { "De Cuevas de los Lamentos a Sima Ígnea", "Horde", p(1, -753.6, -2212.8), p(1, 1818.4, -4427.3), { "fly" } },
  { "Brackenwall a Stonard", "Horde", p(1, -3147.4, -2842.2), p(0, -10487.3, -3256.9), { "fly", "zeppelin" } },
  { "Astillaroble a Sentencia", "Horde", p(1, 2343.6, -2569), p(0, -907.9, -3534.2), { "zeppelin" } },
  { "Sepulcro a Entrañas", "Horde", p(0, 511.5, 1638.6), p(0, 1642.1, 239.8), { "fly" } },
  { "Campamento Mojache a Kargath", "Horde", p(1, -4461.9, 242.6), p(0, -6657.4, -2157.1), { "boat" } },
  -- (1.5.8, planificador: desde el Valle de los Héroes se caminan 527 yd al grifo y 1013 al tranvía, no la recta
  -- x1,25: volar 336 s y el tranvía 318 s; los dos valen)
  { "Ventormenta a Forjaz", "Alliance", p(0, -9050.9, 445.5), p(0, -4821.8, -1155.4), { "fly|tram" } },
  { "Forjaz a Ventormenta (tranvía)", "Alliance", p(0, -4838, -1320), p(0, -8346, 520), { "tram" } },
  { "Ventormenta a Darnassus (barco de Forever)", "Alliance", p(0, -9050.9, 445.5), p(1, 9947, 2500), { "boat", "portal" } },
  { "Menethil a Theramore (barco)", "Alliance", p(0, -3823.1, -834.5), p(1, -3615.5, -4467.3), { "boat" } },
  { "Auberdine a Darnassus", "Alliance", p(1, 6410, 527), p(1, 9947, 2500), { "fly", "portal" } },
  { "Costasur a Forjaz", "Alliance", p(0, -854.5, -576.3), p(0, -4821.8, -1155.4), { "fly" } },
  { "Colina del Centinela a Villa Oscura", "Alliance", p(0, -10645.9, 1179.1), p(0, -10517, -1158.4), { "fly" } },
  { "Ventormenta a Bahía del Botín", "Alliance", p(0, -9050.9, 445.5), p(0, -14457, 496.4), { "fly" } },
  { "Theramore a Gadgetzan", "Alliance", p(1, -3615.5, -4467.3), p(1, -7162.1, -3845.9), { "fly" } },
  { "Darnassus a Ventormenta (barco de Forever)", "Alliance", p(1, 9947, 2500), p(0, -9050.9, 445.5), { "portal", "boat" } },
  { "Astranaar a Pico del Espolón", "Alliance", p(1, 2756.6, -423.1), p(1, 2716.6, 1496.8), { "fly" } },
  { "Forjaz a Pico Nidal", "Alliance", p(0, -4821.8, -1155.4), p(0, 357.2, -2106.1), { "fly" } },
  { "Villadorada a Ventormenta, a pie", "Alliance", p(0, -9465.6, 16.8), p(0, -9050.9, 445.5), {} },
  { "Lakeshire a Nethergarde", "Alliance", p(0, -9219.4, -2149.9), p(0, -11112.2, -3435.7), { "fly" } },
  { "De Las Minas de la Muerte a Las Mazmorras", "Alliance", p(0, -11208.5, 1685.3), p(0, -8761.9, 848.6), { "fly" } },
  { "Menethil a Auberdine (barco)", "Alliance", p(0, -3823.1, -834.5), p(1, 6410, 527), { "boat" } },
}

local faccionActual
local function conocerTodo(faccion)
  local f = faccion == "Alliance" and 1 or 2
  if rawget(A, "CharState") and Nav and Nav.GetTravelData then
    local flags = A.CharState().flags
    flags.taxi = {}
    for _, n in ipairs(Nav.GetTravelData().taxi) do
      if n.faction == 3 or n.faction == f then flags.taxi[n.id] = true end
    end
  end
  local d = P.Personaje()
  d.conocidos = {}
  for _, n in ipairs(P.Red().lista) do
    if n.faccion == 3 or n.faccion == f then d.conocidos[n.id] = true end
  end
  P.version = P.version + 1
  P.Olvidar()
end

-- Forever: el barco del puerto de Ventormenta (como en prueba_149_viaje: visto dos veces).
local function barcoDeForever()
  local t
  if Nav and Nav.GetTravelData then
    for _, x in ipairs(Nav.GetTravelData().transports) do if x.id == "boat-stormwind-auberdine" then t = x end end
  else
    -- (sin el motor: los muelles del barco de Forever, donde se sube a cada lado)
    t = { a = { board = { c = 0, wx = -8651, wy = 1332.3 } }, b = { board = { c = 1, wx = 6544.8, wy = 930.2 } } }
  end
  if not t then return end
  local function fin(e) return e.board or e end
  local a, b = fin(t.a), fin(t.b)
  local ahora = 1700000000
  local function visto(de, a2)
    local pos = de
    local viejo = P.Servidor
    P.Servidor = function() return ahora end
    local vp = Cl.PosicionJugador
    Cl.PosicionJugador = function() return pos.c, pos.wx, pos.wy end
    P.Muestra() ahora = ahora + 10 P.Muestra()
    ahora = ahora + 30 P.AlSalirDelMundo()
    pos = { c = a2.c, wx = a2.wx + 900, wy = a2.wy + 900 }
    P.AlEntrarAlMundo()
    ahora = ahora + 40 pos = { c = a2.c, wx = a2.wx + 300, wy = a2.wy + 300 } P.Muestra()
    ahora = ahora + 10 pos = a2 P.Muestra()
    ahora = ahora + 10 P.Muestra()
    P.Servidor, Cl.PosicionJugador = viejo, vp
    ahora = ahora + 1000
  end
  local fu = UnitFactionGroup
  UnitFactionGroup = function() return "Alliance", "Alliance" end
  visto(a, b) visto(a, b) visto(b, a) visto(b, a)
  UnitFactionGroup = fu
end

-- Un cuadro de la flecha; escondida (en el grifo, tras una pantalla de carga),
-- la trae de vuelta el repaso de cada segundo del motor (Nav.Refresh).
local function tick(seg)
  NOW = (NOW or 0) + (seg or 0.3)
  if Arrow.frame:IsShown() then FIRE(Arrow.frame, "OnUpdate", seg or 0.3) else Arrow:Refresh() end
end

local CARGA = { portal = true, hearth = true, teleport = true, boat = true, zeppelin = true, tram = true }
local function pantallaDeCarga(fn)
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  fn()
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
end

-- Lleva al jugador por la flecha hasta llegar. -> informe
local function recorrer(nombre, desde, hasta, op)
  op = op or {}
  POS.c, POS.wx, POS.wy = desde.c, desde.wx, desde.wy
  local mapa, x, y = aMapa(hasta.c, hasta.wx, hasta.wy)
  local inf = { nombre = nombre, tipos = {}, visto = {}, tarjetas = {}, propio = 0, motor = 0, pasos = 0, llego = false, errores = #ERRORS }
  if not mapa then inf.error = "sin mapa para el destino" return inf end
  local t = V.Destino(mapa, x, y, "Meta: " .. nombre, "e")
  inf.destino = t
  Arrow:OnTarget(t)
  Arrow:Refresh()
  local quieto, antes = 0, nil
  for i = 1, op.tope or 600 do
    inf.pasos = i
    tick(0.3)
    local modo = Arrow.GetMode()
    local f = V.Fuente()
    if f == "propio" then inf.propio = inf.propio + 1 elseif f == "motor" then inf.motor = inf.motor + 1 end
    local T = V.Seguimiento()
    local leg = T and T.Active and T.Active() and T.CurrentLeg and T.CurrentLeg() or nil
    if leg and not inf.visto[leg] then
      inf.visto[leg] = true
      inf.tipos[#inf.tipos + 1] = leg.kind .. (f == "motor" and "*" or "")
    end
    local tj = Arrow.Tarjeta and Arrow.Tarjeta()
    if tj and tj.kind then inf.tarjetas[tj.kind] = true end
    if op.alPaso and op.alPaso(inf, modo, leg) then break end
    if modo == "arrived" or modo == "search" then
      inf.llego = true
      inf.placa = Arrow.Llegada()
      break
    end
    if modo == "instruction" and leg then
      local k = leg.kind
      if k == "fly" then
        estado.vuelo = true
        FIRE_EVENT("PLAYER_CONTROL_LOST")
        tick(0.3)
        inf.oculta = inf.oculta or not Arrow.frame:IsShown()
        POS.c, POS.wx, POS.wy = leg.to.c, leg.to.wx, leg.to.wy
        estado.vuelo = false
        FIRE_EVENT("PLAYER_CONTROL_GAINED")
        inf.aterrizajes = (inf.aterrizajes or 0) + 1
      else
        local de = leg.from
        local d = (de and de.c == POS.c) and math.sqrt((de.wx - POS.wx) ^ 2 + (de.wy - POS.wy) ^ 2) or 0
        if (k == "boat" or k == "zeppelin" or k == "tram") and d > 40 then
          POS.wx, POS.wy = de.wx, de.wy -- (sube al barco)
        elseif k == "lift" then
          -- (el elevador sube o baja: al llegar, unos pasos hacia lo que sigue)
          local sig = T.NextLeg and T.NextLeg()
          local hx, hy = sig and sig.to and sig.to.wx or leg.to.wx, sig and sig.to and sig.to.wy or leg.to.wy
          local dx, dy = hx - leg.to.wx, hy - leg.to.wy
          local dd = math.sqrt(dx * dx + dy * dy)
          POS.c, POS.wx, POS.wy = leg.to.c, leg.to.wx + (dd > 0 and dx / dd * 35 or 35), leg.to.wy + (dd > 0 and dy / dd * 35 or 0)
        elseif CARGA[k] then
          pantallaDeCarga(function() POS.c, POS.wx, POS.wy = leg.to.c, leg.to.wx, leg.to.wy end)
        end
      end
    elseif modo == "travel" then
      local s, dist, _, dn, dw = V.Muestra()
      if s == "travel" and dn and dw then
        local d = math.sqrt(dn * dn + dw * dw)
        local paso = math.min(d, 80)
        if d > 0 then POS.wx, POS.wy = POS.wx + dn / d * paso, POS.wy + dw / d * paso end
        if d < 0.5 then
          -- (apunta adonde ya estás: la meta misma, un paso más)
          local tc, tx, ty = V.MundoDestino()
          if tc == POS.c then POS.wx, POS.wy = tx, ty end
        end
      end
    elseif modo == "far" then
      quieto = quieto + 1
      if quieto > 5 then inf.error = "la flecha se quedó en «otro continente» con tramos por seguir" break end
    elseif modo == nil then
      quieto = quieto + 1
      if quieto > 20 then inf.error = "la flecha no se ve" break end
    end
  end
  inf.errores = #ERRORS - inf.errores
  return inf
end

local function revisarViaje(inf, espera)
  REVISA(not inf.error, inf.nombre .. ": " .. tostring(inf.error))
  REVISA(inf.llego, inf.nombre .. ": no llegó (" .. inf.pasos .. " pasos, tramos " .. table.concat(inf.tipos, ",") .. ")")
  REVISA(inf.llego and inf.placa ~= nil, inf.nombre .. ": llegó sin la placa de llegada")
  REVISA(inf.errores == 0, inf.nombre .. ": " .. inf.errores .. " errores de Lua en el camino")
  local vistos = "," .. table.concat(inf.tipos, ",") .. ","
  for _, k in ipairs(espera) do
    -- (1.5.8: «fly|tram» = cualquiera de los dos: con las caminatas medidas, un empate de verdad)
    local alguno = false
    for una in k:gmatch("[^|]+") do alguno = alguno or vistos:find("," .. una .. "%*?,") ~= nil end
    REVISA(alguno, inf.nombre .. ": se esperaba un tramo «" .. k .. "» y la flecha siguió [" .. table.concat(inf.tipos, ",") .. "]")
  end
  for _, tipo in ipairs(inf.tipos) do
    local k = tipo:gsub("%*", "")
    if k == "fly" or k == "boat" or k == "zeppelin" or k == "tram" or k == "portal" then
      REVISA(inf.tarjetas[k], inf.nombre .. ": el tramo «" .. k .. "» no enseñó su tarjeta de Alfa")
      REVISA(not tipo:find("%*"), inf.nombre .. ": el tramo «" .. k .. "» lo guió el motor, no Alfa")
    end
  end
end

montar()
-- 1.5.0 (puente): los nombres de los lugares los da el juego (el maestro de
-- vuelo, la zona en un punto del mapa del continente: C_Map.GetMapInfoAtPosition),
-- ya no el motor. El banco no trae esa consulta: aquí, con los marcos de la época.
do
  local deUi = { [1415] = 0, [1414] = 1 }
  poner(C_Map, "GetMapPosFromWorldPos", function(c, v, ui)
    if ui and deUi[ui] == c and type(v) == "table" then return ui, { x = v.x, y = v.y } end
    return nil
  end)
  poner(C_Map, "GetMapInfoAtPosition", function(ui, x, y)
    local mapa = deUi[ui] and aMapa(deUi[ui], x, y)
    return mapa and { mapID = mapa, name = "Zona " .. mapa } or nil
  end)
end
local ok, e = pcall(function()

PASO("Los colores de la flecha (del Kit) son los mismos que daba el motor", function()
  if not (Nav and Nav.RGB) then return end -- (sin el motor no hay con qué comparar)
  for _, n in ipairs({ "arrow", "arrowNear", "arrowText", "arrowNearText", "text", "textDim", "textMuted", "place", "npc", "shade" }) do

    local r1, g1, b1 = Arrow.RGB(n)
    local r2, g2, b2 = Nav.RGB(n)
    REVISA(math.abs(r1 - r2) + math.abs(g1 - g2) + math.abs(b1 - b2) < 0.002,
      ("el color «%s» cambió: %.3f %.3f %.3f contra %.3f %.3f %.3f"):format(n, r1, g1, b1, r2, g2, b2))
  end
end)

PASO("Para los demás: V.Portales, V.Trazos, V.TiempoVuelo", function()
  local l = V.Portales and V.Portales()
  REVISA(l and #l >= 100 and l[1].a and l[1].a.wx and l[1].b, "V.Portales no da la lista de portales")
  if l then l[1].a.wx = 0 REVISA(V.Portales()[1].a.wx ~= 0, "V.Portales no da una copia") end
  local s, medido = V.TiempoVuelo(23, 25)
  REVISA(type(s) == "number" and s > 0 and medido ~= nil, "V.TiempoVuelo no dice cuánto dura un vuelo")
end)

PASO("La flecha recorre los 30 viajes de punta a punta por la ruta de Alfa", function()
  REVISA(Arrow and V and V.Muestra and V.Seguimiento, "falta la flecha o N.Viaje.Muestra")
  barcoDeForever()
  local llegaron, propio, motor = 0, 0, 0
  for _, v in ipairs(VIAJES) do
    local nombre, fac, desde, hasta, espera = v[1], v[2], v[3], v[4], v[5]
    local fu = UnitFactionGroup
    UnitFactionGroup = function() return fac, fac end
    if faccionActual ~= fac then conocerTodo(fac) faccionActual = fac end
    local inf = recorrer(nombre, desde, hasta)
    UnitFactionGroup = fu
    revisarViaje(inf, espera)
    if inf.llego then llegaron = llegaron + 1 end
    propio, motor = propio + inf.propio, motor + inf.motor
    local tj = {}
    for k in pairs(inf.tarjetas) do tj[#tj + 1] = k end
    table.sort(tj)
    print(("FLECHA %-44s %s en %3d pasos  [%s]  tarjetas %s  (Alfa %d, motor %d)"):format(nombre, inf.llego and "llegó" or "NO LLEGÓ",
      inf.pasos, table.concat(inf.tipos, ","), table.concat(tj, ","), inf.propio, inf.motor))
    V.Soltar()
  end
  print(("FLECHA: %d de %d viajes llegaron; muestras guiadas por Alfa %d, por el motor %d (* = caminata del motor al mismo lugar)"):format(
    llegaron, #VIAJES, propio, motor))
  REVISA(llegaron == #VIAJES, "no llegaron todos los viajes")
end)

PASO("Aterrizaje: al bajar del grifo se planea desde donde bajaste", function()
  conocerTodo("Horde") faccionActual = "Horde"
  local planes = {}
  local inf = recorrer("Orgrimmar a Cima del Trueno (aterrizaje)", VIAJES[5][3], VIAJES[5][4], {
    alPaso = function(inf2, modo, leg)
      if inf2.aterrizajes and not planes.despues then
        planes.despues = S.legs and S.legs[1]
      end
    end,
  })
  REVISA(inf.llego and (inf.aterrizajes or 0) >= 1, "no voló o no llegó")
  local l = planes.despues
  REVISA(l and l.from and l.from.c == 1 and math.abs(l.from.wx - VIAJES[5][4].wx) < 1500, "tras aterrizar el plan no empezó donde bajaste")
  V.Soltar()
end)

PASO("/reload a bordo del zepelín: la flecha sigue donde iba", function()
  local recargado = false
  local inf = recorrer("Orgrimmar a Entrañas (recarga a bordo)", VIAJES[1][3], VIAJES[1][4], {
    alPaso = function(inf2, modo, leg)
      if recargado or not (leg and leg.kind == "zeppelin" and S.abordo) then return false end
      recargado = true
      local ci, kind = S.ci, leg.kind
      REVISA(P.Personaje().sigue and P.Personaje().sigue.abordo, "a bordo, el viaje no quedó guardado")
      -- El /reload: todo lo de adentro se olvida; lo guardado se queda.
      S.legs, S.para, S.ci, S.abordo, S.recuperar = nil, nil, 1, false, true
      tick(0.3)
      REVISA(S.legs and S.ci == ci and S.legs[S.ci].kind == kind, "tras el /reload no siguió en el mismo tramo")
      REVISA(S.abordo, "tras el /reload ya no iba a bordo")
      REVISA(Arrow.GetMode() == "instruction", "tras el /reload la flecha no enseña el viaje: " .. tostring(Arrow.GetMode()))
      return false
    end,
  })
  REVISA(recargado, "no llegó a subir al zepelín")
  REVISA(inf.llego, "tras el /reload no llegó")
  V.Soltar()
end)

PASO("En combate, otro destino: derecho mientras tanto; al salir, la ruta de Alfa", function()
  POS.c, POS.wx, POS.wy = 1, 1677.6, -4315.7
  P.Olvidar()
  estado.pelea = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  local mapa, x, y = aMapa(0, 1642.1, 239.8)
  local t = V.Destino(mapa, x, y, "En pelea", "e")
  Arrow:OnTarget(t)
  tick(0.3)
  REVISA(Arrow.frame:IsShown(), "en combate la flecha no se ve")
  -- 1.5.0: sin ruta guardada, en combate la flecha apunta derecho (de Alfa; antes, la del motor).
  REVISA(V.Fuente() == "propio" and S.legs == nil and S.motivo == "combate", "en combate (sin nada guardado) no apuntó derecho: " .. tostring(V.Fuente()) .. " " .. tostring(S.motivo))
  REVISA(Arrow.GetMode() == "far" or Arrow.GetMode() == "travel", "en combate la flecha no apunta: " .. tostring(Arrow.GetMode()))
  estado.pelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  for _ = 1, 12 do tick(0.3) end
  -- (la caminata a la torre la puede guiar el motor si va al mismo lugar: la ruta es la de Alfa)
  REVISA(S.legs ~= nil and S.motivo == nil and S.para == t, "al salir del combate la ruta no pasó a Alfa: " .. tostring(V.Fuente())
    .. " " .. tostring(S.motivo) .. " " .. tostring(S.legs and #S.legs) .. " " .. tostring(Arrow.GetMode()))
  V.Soltar()
end)

PASO("La piedra de hogar: su placa, y al usarla, el tramo que sigue", function()
  conocerTodo("Horde") faccionActual = "Horde"
  -- Tu posada en Orgrimmar y la piedra lista.
  local d = P.Personaje()
  d.piedra = { c = 1, wx = 1633.6, wy = -4439.4, nombre = "Orgrimmar" }
  local viejoItem = C_Item.GetItemCount
  C_Item.GetItemCount = function(id) return id == 6948 and 1 or 0 end
  local cont = C_Container
  local viejoCd = cont and cont.GetItemCooldown
  if cont then cont.GetItemCooldown = function() return 0, 0, 1 end end
  -- (el banco no trae Cooldown:Clear, que el botón de la piedra del motor usa al estar lista)
  local mt = getmetatable(Arrow.frame)
  local _, F = debug.getupvalue(mt.__index, 1)
  local sinClear = type(F) == "table" and F.Clear == nil
  if sinClear then F.Clear = function() end end
  P.Olvidar()
  local vioPlaca = false
  local inf = recorrer("Trinquete a Orgrimmar con la piedra", p(1, -1051.4, -3653.8), p(1, 1660, -4400), {
    alPaso = function(_, modo, leg)
      if leg and leg.kind == "hearth" and modo == "instruction" then
        local pl = Arrow.Llegada()
        if pl and pl.piedra then vioPlaca = true end
      end
    end,
  })
  C_Item.GetItemCount = viejoItem
  if sinClear then F.Clear = nil end
  if cont then cont.GetItemCooldown = viejoCd end
  local vistos = table.concat(inf.tipos, ",")
  REVISA(vistos:find("hearth", 1, true), "la ruta de Alfa no usó la piedra: [" .. vistos .. "]")
  REVISA(vioPlaca, "el tramo de la piedra no enseñó su placa («Usa tu piedra de hogar»)")
  REVISA(inf.llego, "con la piedra no llegó")
  d.piedra = nil
  V.Soltar()
end)

-- La 1.5.0 (sin el motor): N.Viaje lo hace todo solo. El puente dice «no hay
-- motor» (B.NavDelMotor -> nil): el destino, la ruta, la caminata por la red a
-- pie de Alfa, la llegada (su sonido y NAV_ARRIVED), los horarios y los nombres.
PASO("Sin el motor: la flecha sigue sola la ruta de Alfa, de punta a punta", function()
  local SOLO = { 1, 4, 6, 9, 14, 16, 17, 18, 19, 27 }
  local navDe = AlfaBase.NavDelMotor
  AlfaBase.NavDelMotor = function() return nil end
  -- Los nombres, del juego: la zona en un punto del mapa del continente
  -- (C_Map.GetMapInfoAtPosition; el banco no la trae: aquí, con los marcos de la época).
  local M = C_Map
  local deUi = { [1415] = 0, [1414] = 1 }
  local mapPos, infoPos = M.GetMapPosFromWorldPos, M.GetMapInfoAtPosition
  M.GetMapPosFromWorldPos = function(c, v, ui)
    if ui and deUi[ui] == c and type(v) == "table" then return ui, { x = v.x, y = v.y } end
    return nil
  end
  M.GetMapInfoAtPosition = function(ui, x, y)
    local mapa = deUi[ui] and aMapa(deUi[ui], x, y)
    return mapa and { mapID = mapa, name = "Zona " .. mapa } or nil
  end
  P.sincrono = true
  P.PrepararCaminos()
  P.sincrono = nil
  local llegadas = 0
  local oye = function() llegadas = llegadas + 1 end
  AlfaBase.Escuchar("NAV_ARRIVED", oye)
  local okS, eS = pcall(function()
    local llegaron = 0
    for _, k in ipairs(SOLO) do
      local v = VIAJES[k]
      local nombre, fac, desde, hasta, espera = v[1], v[2], v[3], v[4], v[5]
      local fu = UnitFactionGroup
      UnitFactionGroup = function() return fac, fac end
      if faccionActual ~= fac then conocerTodo(fac) faccionActual = fac end
      local caminoMedido = false
      local inf = recorrer(nombre .. " (sin motor)", desde, hasta, {
        alPaso = function()
          local _, _, _, _, _, m = V.Muestra()
          if m then caminoMedido = true end
        end,
      })
      UnitFactionGroup = fu
      revisarViaje(inf, espera)
      REVISA(inf.motor == 0, nombre .. ": sin motor, " .. inf.motor .. " muestras dicen que guió el motor")
      if inf.llego then llegaron = llegaron + 1 end
      local tj = {}
      for kk in pairs(inf.tarjetas) do tj[#tj + 1] = kk end
      table.sort(tj)
      print(("SIN MOTOR %-50s %s en %3d pasos  [%s]  tarjetas %s%s"):format(nombre, inf.llego and "llegó" or "NO LLEGÓ", inf.pasos,
        table.concat(inf.tipos, ","), table.concat(tj, ","), caminoMedido and "  (por la red a pie)" or ""))
      V.Soltar()
    end
    REVISA(llegaron == #SOLO, "sin motor no llegaron todos: " .. llegaron .. " de " .. #SOLO)
  end)
  AlfaBase.NavDelMotor = navDe
  M.GetMapPosFromWorldPos, M.GetMapInfoAtPosition = mapPos, infoPos
  if AlfaBase.Soltar then pcall(AlfaBase.Soltar, "NAV_ARRIVED", oye) end
  if not okS then error(eS, 0) end
  REVISA(llegadas >= #SOLO, "sin motor, NAV_ARRIVED no se avisó al llegar: " .. llegadas)
end)

end)
desmontar()
if not ok then NOTE("1.4.9 flecha", tostring(e)) print("FALLA EN: la escena: " .. tostring(e)) end

PRUEBA_FIN("149_flecha")
