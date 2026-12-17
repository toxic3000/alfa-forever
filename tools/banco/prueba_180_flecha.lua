-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.0 (frente 4, puntos 11, 12 y 13): la flecha te lleva mejor.
--
-- Lo que pidió Toxic (docs/PLAN-1.8.0.md): «medirla en tu juego» (cuántas veces vuelve a buscar camino, cuántas te
-- quedas atorado, cuánto tarda en hallar el camino), «atorado: otro camino» (8 s caminando hacia la flecha sin avanzar,
-- o morir siguiéndola, cierra ese tramo para ti 30 min y la flecha busca otro; en su menú, «Por aquí no») y «cerros y
-- cuevas» (la meta a su altura cuando se sabe, sin ella no la cima de un cerro con una mina debajo, y un aviso antes de
-- entrar a la cueva o de una cuesta empinada, por el aviso que ya tiene la flecha). Solo cuenta si caminas: ni en
-- pelea, ni quieto, ni hablando. Falla con la 1.7.9 (sin Se.Cerrar, V.MedidasFlecha, V.PorAquiNo ni g.avisa).
PRUEBA_AREA("1.8.0 la flecha")
local format, sqrt = string.format, math.sqrt

JUGADOR_TOXIC()
local INICIO = { c = 0, wx = -9000, wy = -100 }
local META = { c = 0, wx = -9100, wy = -60, nombre = "La meta" }
local cam = CAMINANTE({ c = INICIO.c, wx = INICIO.wx, wy = INICIO.wy, fps = 30, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local V = N.Viaje
local P = V._p
local Se = P.Senderos
local Ru = NS_OF("Alfa_Rutas")
RELOJ_CONTADO(0.01)

local function med() return type(V.MedidasFlecha) == "function" and V.MedidasFlecha() or {} end
local function copia() local c = {} for k, v in pairs(med()) do c[k] = v end return c end
local function mas(antes, k) return (med()[k] or 0) - (antes[k] or 0) end
local function olvidarCierres() if Se.OlvidarCierres then Se.OlvidarCierres() end end
local function cierres() return Se.Cierres and Se.Cierres(0) or 0 end

-- ¿Algún punto del camino (cada 2 yd) pisa una celda cerrada? -> x, y del primero | nil
local function pisaCerrada(pts, desde, hasta)
  if not (Se.Cerrada and pts) then return nil end
  local andado = 0
  for k = 1, #pts - 3, 2 do
    local x1, y1, x2, y2 = pts[k], pts[k + 1], pts[k + 2], pts[k + 3]
    local L = sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
    for t = 0, L, 2 do
      local s = andado + t
      if s >= (desde or 0) and s <= (hasta or math.huge) then
        local x, y = x1 + (x2 - x1) * t / math.max(L, 1e-6), y1 + (y2 - y1) * t / math.max(L, 1e-6)
        local R, C = Se.Celda(x, y)
        if Se.Cerrada(0, R, C) then return x, y end
      end
    end
    andado = andado + L
  end
  return nil
end

-- Pone la meta de Elwynn y espera su camino a pie
local function conMeta()
  OLVIDAR_CAMINOS()
  olvidarCierres()
  cam:Poner(INICIO.c, INICIO.wx, INICIO.wy, true)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  cam:Andar(1, "quieto")
  cam:Destino(META)
  cam:Andar(3, "quieto")
  local g = V.CaminoFlecha()
  REVISA(g and g.pts and g.fuente ~= "recta", "la flecha no halló su camino a pie en Elwynn: " .. tostring(g and g.fuente))
  return g
end

-- Camina hacia la flecha `seg` segundos sin avanzar (una cerca que el mapa a pie no ve)
local function atorado(seg)
  cam:Andar(1.5, "flecha")
  local bx, by = cam.x, cam.y
  cam:Andar(seg, "flecha", { alCuadro = function(c) c:Poner(c.c, bx, by) end })
  return bx, by
end

PASO("lo cerrado para ti se rodea, y se abre solo a su tiempo", function()
  REVISA(type(Se.Cerrar) == "function" and type(Se.Cerrada) == "function", "no hay Se.Cerrar / Se.Cerrada")
  if not Se.Cerrar then return end
  OLVIDAR_CAMINOS()
  olvidarCierres()
  cam:Poner(INICIO.c, INICIO.wx, INICIO.wy, true)
  P.sincrono = true
  local ok, pts, yd = pcall(V.Sendero, 0, INICIO.wx, INICIO.wy, META.wx, META.wy)
  P.sincrono = nil
  REVISA(ok and type(pts) == "table", "sin camino en Elwynn: " .. tostring(pts))
  if not (ok and type(pts) == "table") then return end
  -- una cerca de 7 × 7 celdas (58 yd) a la mitad del camino
  local n = #pts / 2
  local mx, my = pts[2 * math.floor(n / 2) + 1] or pts[1], pts[2 * math.floor(n / 2) + 2] or pts[2]
  local R, C = Se.Celda((INICIO.wx + META.wx) / 2, (INICIO.wy + META.wy) / 2)
  if n > 2 then R, C = Se.Celda(mx, my) end
  local lista = {}
  for dr = -3, 3 do for dc = -3, 3 do lista[#lista + 1], lista[#lista + 2] = R + dr, C + dc end end
  REVISA(Se.Cerrar(0, lista, 1800) == 49, "no cerró las 49 celdas")
  REVISA(pisaCerrada(pts), "el camino de antes no cruzaba la cerca (la prueba está mal armada)")
  OLVIDAR_CAMINOS()
  P.sincrono = true
  local ok2, pts2, yd2 = pcall(V.Sendero, 0, INICIO.wx, INICIO.wy, META.wx, META.wy)
  P.sincrono = nil
  print(format("MIDE [cierres] camino %.0f yd; con la cerca, %s yd", yd or -1, tostring(ok2 and yd2 and math.floor(yd2))))
  REVISA(ok2 and type(pts2) == "table", "con la cerca no hay camino: " .. tostring(pts2))
  local px, py = pisaCerrada(pts2)
  REVISA(not px, format("el camino nuevo cruza lo cerrado en (%.0f, %.0f)", px or 0, py or 0))
  REVISA(ok2 and yd2 and yd and yd2 > yd, "el camino nuevo no rodea (mide lo mismo o menos)")
  -- se abre solo: lo que se cerró 1 s, a los 2 s ya no está
  olvidarCierres()
  Se.Cerrar(0, { R, C }, 1)
  REVISA(Se.Cerrada(0, R, C), "la celda recién cerrada no está cerrada")
  cam:Andar(2, "quieto")
  REVISA(not Se.Cerrada(0, R, C), "lo cerrado 1 s sigue cerrado a los 2 s")
  olvidarCierres()
end)

PASO("8 s caminando hacia la flecha sin avanzar: cierra lo de adelante y busca otro camino", function()
  REVISA(type(V.MedidasFlecha) == "function", "no hay V.MedidasFlecha")
  local g = conMeta()
  if not g then return end
  local antes = copia()
  local v0 = V.CaminoVersion()
  local bx, by = atorado(12)
  print(format("MIDE [atorado] cierres %d, celdas cerradas %d, atorado %d, volvió a buscar %d, versión %s -> %s",
    mas(antes, "cierres"), cierres(), mas(antes, "atorado"), mas(antes, "rebuscas"), tostring(v0), tostring(V.CaminoVersion())))
  REVISA(mas(antes, "cierres") >= 1 and cierres() > 0, "atorado 12 s y no cerró nada")
  REVISA(mas(antes, "atorado") == 1, format("atorado contado %d veces (debe ser 1: más de 10 s)", mas(antes, "atorado")))
  REVISA(mas(antes, "rebuscas") >= 1 and V.CaminoVersion() ~= v0, "no volvió a buscar camino")
  local R, C = Se.Celda(META.wx, META.wy)
  REVISA(not Se.Cerrada(0, R, C), "cerró la celda de la meta")
  -- el camino nuevo, de donde te atoraste, no pasa por lo cerrado en sus primeras 30 yd
  cam:Andar(2, "quieto")
  local g2 = V.CaminoFlecha()
  REVISA(g2 and g2.pts, "sin camino después de cerrar")
  local px, py = g2 and g2.pts and pisaCerrada(g2.pts, 0, 30)
  REVISA(not px, format("el camino nuevo vuelve por lo cerrado en (%.0f, %.0f)", px or 0, py or 0))
  REVISA(med().atoradoMax and med().atoradoMax >= 8, "no anotó lo más que estuviste atorado")
  -- y con el camino nuevo, llegas
  local llego = cam:Andar(60, "flecha")
  REVISA(llego, format("con el camino nuevo no llegó (quedó a %.0f yd)", sqrt((cam.x - META.wx) ^ 2 + (cam.y - META.wy) ^ 2)))
  local _ = bx, by
end)

PASO("quieto, o peleando, no es estar atorado", function()
  conMeta()
  local antes = copia()
  cam:Andar(14, "quieto")
  REVISA(mas(antes, "cierres") == 0 and mas(antes, "atorado") == 0 and cierres() == 0,
    format("quieto 14 s con la flecha: %d cierres, %d atorado", mas(antes, "cierres"), mas(antes, "atorado")))
  conMeta()
  antes = copia()
  local uac = UnitAffectingCombat
  UnitAffectingCombat = function(u, ...) if u == "player" then return true end return uac(u, ...) end
  local ok, err = pcall(atorado, 12)
  UnitAffectingCombat = uac
  REVISA(ok, tostring(err))
  REVISA(mas(antes, "cierres") == 0 and mas(antes, "atorado") == 0 and cierres() == 0,
    format("peleando 12 s sin avanzar: %d cierres, %d atorado", mas(antes, "cierres"), mas(antes, "atorado")))
end)

PASO("«Por aquí no» en el menú de la flecha cierra lo de adelante y busca otro", function()
  conMeta()
  REVISA(type(V.PuedePorAquiNo) == "function" and V.PuedePorAquiNo(), "con camino a pie, «Por aquí no» no se puede")
  local o
  for _, x in ipairs(Ru.Flecha.Opciones() or {}) do if x.texto and tostring(x.texto):find("Por aquí no", 1, true) then o = x end end
  REVISA(o and type(o.valor) == "function", "el clic derecho de la flecha no trae «Por aquí no»")
  if not (o and type(o.valor) == "function") then return end
  local antes = copia()
  local v0 = V.CaminoVersion()
  o.valor()
  cam:Andar(3, "quieto")
  print(format("MIDE [por aquí no] celdas cerradas %d, versión %s -> %s", cierres(), tostring(v0), tostring(V.CaminoVersion())))
  REVISA(mas(antes, "porAquiNo") == 1 and cierres() > 0, "«Por aquí no» no cerró nada")
  REVISA(V.CaminoVersion() ~= v0, "«Por aquí no» no buscó otro camino")
  -- sin destino, no se ofrece (el jugador del banco lleva su guía: se quita un momento lo que sigue la flecha)
  local actual = V.DestinoActual
  V.DestinoActual = function() return nil end
  local hay = false
  for _, x in ipairs(Ru.Flecha.Opciones() or {}) do if x.texto and tostring(x.texto):find("Por aquí no", 1, true) then hay = true end end
  local puede = V.PuedePorAquiNo()
  V.DestinoActual = actual
  REVISA(not hay and not puede, "sin destino, el menú ofrece «Por aquí no»")
  olvidarCierres()
end)

PASO("morir siguiéndola cierra donde caíste; morir sin seguirla, no", function()
  conMeta()
  local antes = copia()
  cam:Andar(3, "flecha")
  FIRE_EVENT("PLAYER_DEAD")
  cam:Andar(1, "quieto")
  print(format("MIDE [muerte] celdas cerradas %d", cierres()))
  REVISA(mas(antes, "muertes") == 1 and cierres() >= 8, format("murió siguiéndola: %d muertes, %d celdas", mas(antes, "muertes"), cierres()))
  conMeta()
  antes = copia()
  cam:Andar(20, "quieto")
  FIRE_EVENT("PLAYER_DEAD")
  cam:Andar(1, "quieto")
  REVISA(mas(antes, "muertes") == 0 and cierres() == 0, "murió quieto y cerró el camino")
  olvidarCierres()
end)

PASO("lo medido: caminos pedidos, hallados y su tiempo, y se guarda al salir", function()
  local m = med()
  print(format("MIDE [medidas] buscas %s, caminos %s, hallados %s en %.2f s (peor %.2f), rebuscas %s, sin camino %s",
    tostring(m.buscas), tostring(m.caminos), tostring(m.hallados), m.tiempoSuma or -1, m.tiempoMax or -1, tostring(m.rebuscas), tostring(m.sinCamino)))
  REVISA((m.buscas or 0) >= 5 and (m.caminos or 0) >= 5 and (m.hallados or 0) >= 5, "no contó los caminos pedidos y hallados")
  REVISA((m.tiempoSuma or 0) > 0 and (m.tiempoMax or 0) > 0, "no midió cuánto tarda en hallar el camino")
  local Me = N.Medidas
  REVISA(Me and type(Me.Salir) == "function", "sin N.Medidas.Salir")
  if not (Me and Me.Salir) then return end
  Me.Salir()
  local e = Me.Entradas and Me.Entradas() or {}
  local u = e[#e]
  REVISA(u and type(u.flecha) == "table" and (u.flecha.buscas or 0) >= 5 and (u.flecha.cierres or 0) >= 1,
    "al salir no se guardó lo de la flecha en las medidas")
end)

-- 13. Cerros y cuevas (las vetas de prueba_162_cuevas)
local VETA = { c = 0, wx = -7818.0, wy = -2632.0, z = 174.0, sx = -7754, sy = -2696, nombre = "La veta" }

PASO("sin la altura del destino, la veta bajo el cerro va por la boca de la mina, no a la cima", function()
  OLVIDAR_CAMINOS()
  cam:Poner(VETA.c, VETA.sx, VETA.sy, true)
  local largos = {}
  for _, z in ipairs({ VETA.z, false }) do
    OLVIDAR_CAMINOS()
    P.sincrono = true
    local ok, pts, yd = pcall(V.Sendero, VETA.c, VETA.sx, VETA.sy, VETA.wx, VETA.wy, nil, nil, z or nil)
    P.sincrono = nil
    local cv = ok and type(pts) == "table" and V.CuevaDe(pts)
    print(format("MIDE [cerros] %s: %s yd, %s", z and "con su altura" or "sin altura", tostring(ok and tonumber(yd) and math.floor(yd)),
      cv and format("entrada a %.0f yd", cv.yardas or -1) or "sin entrada (la cima)"))
    largos[#largos + 1] = ok and tonumber(yd) or nil
    REVISA(cv and not cv.dentro, (z and "con" or "sin") .. " altura, el camino no entra por la boca de la mina")
  end
  -- (la cima eran 492 yd; por la boca, 104)
  REVISA(largos[2] and largos[1] and largos[2] <= largos[1] * 1.5, format("sin altura mide %s yd; con ella, %s",
    tostring(largos[2]), tostring(largos[1])))
end)

PASO("un destino que da su PNJ va a la altura de los datos de Alfa (solo si ya están cargados)", function()
  local AD = rawget(_G, "AlfaDatos")
  local propio = AD == nil
  if propio then AD = {} AlfaDatos = AD end
  local listo, altura = rawget(AD, "Listo"), rawget(AD, "Altura")
  local pedidas = 0
  AD.Altura = function(id, c, wx, wy) pedidas = pedidas + 1 if id == 4242 and c == VETA.c then return VETA.z end return nil end
  AD.Listo = function() return true end
  local ok, t = pcall(V.Destino, 36, 50, 50, "PNJ", { pnj = 4242, mundo = { c = VETA.c, wx = VETA.wx, wy = VETA.wy } })
  REVISA(ok and type(t) == "table" and t.z == VETA.z, "el destino de un PNJ no tomó su altura: " .. tostring(ok and t and t.z or t))
  -- sin los datos cargados, ni se piden (aquí no se carga nada)
  AD.Listo = function() return false end
  pedidas = 0
  local ok2, t2 = pcall(V.Destino, 36, 50, 50, "PNJ", { pnj = 4242, mundo = { c = VETA.c, wx = VETA.wx, wy = VETA.wy } })
  REVISA(ok2 and type(t2) == "table" and t2.z == nil and pedidas == 0, "sin los datos cargados pidió la altura")
  AD.Listo, AD.Altura = listo, altura
  if propio then AlfaDatos = nil end
  OLVIDAR_CAMINOS()
end)

PASO("la flecha avisa antes de entrar a la cueva, por su aviso de siempre", function()
  OLVIDAR_CAMINOS()
  cam:Poner(VETA.c, VETA.sx, VETA.sy, true)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  cam:Andar(1, "quieto")
  cam:Destino(VETA)
  cam:Andar(3, "quieto")
  local g = V.CaminoFlecha()
  local cv = g and g.pts and V.CuevaDe(g.pts)
  REVISA(cv and not cv.dentro, "el camino de la flecha no lleva la entrada de la mina")
  if not cv then return end
  local A = V.Flecha()
  local visto, aDist, cuantas, antes = nil, nil, 0, nil
  cam:Andar(40, "flecha", { alCuadro = function(c)
    local t = A.AvisoCamino and A.AvisoCamino()
    local si = t and t:lower():find("cueva", 1, true) and true or false
    if si and not antes then
      cuantas = cuantas + 1
      if not visto then visto, aDist = t, sqrt((c.x - cv.x) ^ 2 + (c.y - cv.y) ^ 2) end
    end
    antes = si
  end })
  print(format("MIDE [cerros] aviso: «%s» a %s yd de la entrada (%d veces)", tostring(visto), tostring(aDist and math.floor(aDist)), cuantas))
  REVISA(visto, "la flecha no avisó antes de entrar a la cueva")
  REVISA(aDist and aDist >= 8 and aDist <= 45, format("el aviso salió a %s yd de la entrada (debe ser antes, a 45 yd o menos)", tostring(aDist)))
  REVISA(cuantas == 1, format("el aviso de la cueva salió %d veces (debe ser 1)", cuantas))
end)

PASO("antes de una cuesta empinada, el mismo aviso; la cueva gana si van juntas", function()
  local At = P.Atorado
  REVISA(At and type(At.AvisoAdelante) == "function", "no hay el aviso de cerros y cuevas")
  REVISA(type(Se.PendienteDe) == "function" and type(V.CerrosDe) == "function", "el mapa a pie no dice sus cuestas")
  if not (At and At.AvisoAdelante and V.CerrosDe) then return end
  -- un camino recto de 200 yd hacia el norte, y una cuesta a 100 yd
  local pts, ac = {}, {}
  for i = 0, 20 do pts[#pts + 1], pts[#pts + 2], ac[#ac + 1] = i * 10, 0, i * 10 end
  local cerros, cueva = V.CerrosDe, V.CuevaDe
  local cv = nil
  V.CerrosDe = function(p) if p == pts then return { { x = 100, y = 0 } } end return cerros(p) end
  V.CuevaDe = function(p) if p == pts then return cv end return cueva(p) end
  local function en(s, conCueva)
    cv = conCueva and { x = 105, y = 0, dentro = false } or nil
    local ca = { pts = pts, sg = { pts = pts, n = #pts / 2, ac = ac, s = s } }
    return At.AvisoAdelante(ca)
  end
  local lejos, cerca, pasada, juntas = en(40), en(75), en(110), en(75, true)
  V.CerrosDe, V.CuevaDe = cerros, cueva
  print(format("MIDE [cerros] a 60 yd: %s · a 25 yd: %s · ya pasada: %s · con cueva junto: %s", tostring(lejos), tostring(cerca), tostring(pasada), tostring(juntas)))
  REVISA(lejos == nil, "avisa de la cuesta a 60 yd (muy pronto)")
  REVISA(cerca == "cerro", "no avisa de la cuesta a 25 yd")
  REVISA(pasada == nil, "sigue avisando de la cuesta ya pasada")
  REVISA(juntas == "cueva", "con la cueva junto a la cuesta no dice la cueva")
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() olvidarCierres() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
