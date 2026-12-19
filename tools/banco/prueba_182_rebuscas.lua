-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.2 (mejora 33): menos búsquedas repetidas de la flecha.
--
-- Lo que dijo el juego de Toxic (tools/leer_juego.py, 19/12/2026): la flecha volvió a buscar 634 veces para 141
-- caminos (4,5 por camino); en una sesión de la 1.8.1, 333 veces para 17 caminos. No se sabía por qué: «volvió a
-- buscar» lo juntaba todo. Aquí se juega un rato como él (un guerrero que caza: sigue la flecha, se aparta a pelear,
-- se queda quieto a recoger, regresa por el camino, el plan se rehace con el mismo destino) y se revisa:
--   a) las medidas dicen POR QUÉ vuelve a buscar (te saliste, sin camino, atorado...) y cuántas veces no buscó nada,
--      y la sesión lo guarda (Medidas.lua, M.FLECHA) para tools/leer_juego.py;
--   b) las vueltas que piden lo mismo dos veces se quitan: 2 o menos por camino (antes, en este mismo rato, más);
--   c) sin perder la ruta al salirte: te sales 50 yd y vuelves a seguir la flecha, y en 3,5 s ya te lleva hacia adelante.
-- Falla con la 1.8.1 (tools/falla_antes.py prueba_182_rebuscas.lua).
PRUEBA_AREA("1.8.2 rebuscas")
local format, floor, pi, sqrt = string.format, math.floor, math.pi, math.sqrt

JUGADOR({ bando = "Horda", raza = "Tauren", clase = "WARRIOR", nivel = 20, vuelos = {} })
local N = AlfaNucleo
local V = N.Viaje
local Me = N.Medidas
local ENCRUCIJADA = { c = 1, wx = -441.8, wy = -2596.1 }
local TRINQUETE = { c = 1, wx = -956.0, wy = -3754.0, nombre = "Trinquete" }

local cam = CAMINANTE({ c = ENCRUCIJADA.c, wx = ENCRUCIJADA.wx, wy = ENCRUCIJADA.wy, fps = 30, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = true })
local RUTA = CAMINO_BUENO(ENCRUCIJADA, TRINQUETE)

local CLAVES = { "buscas", "rebuscas", "caminos", "reSalio", "reFallo", "reSenal", "reAtorado", "reVacias", "reTarde", "reDestino" }
-- Donde caza: campo abierto (Los Baldíos), la selva de Tuercespina (árboles: casi nunca se ve derecho) y los cerros de
-- Arathi. (mapa, x, y en 0-100 del mapa de la zona)
local LUGARES = {
  { "Los Baldíos", ENCRUCIJADA, TRINQUETE },
  { "Tuercespina", { mapa = 1434, x = 35.6, y = 10.9 }, { mapa = 1434, x = 44.0, y = 22.0, nombre = "Tuercespina" } },
  { "Arathi", { mapa = 1417, x = 46.0, y = 46.5 }, { mapa = 1417, x = 33.0, y = 62.0, nombre = "Arathi" } },
}

local function med() return type(V.MedidasFlecha) == "function" and V.MedidasFlecha() or {} end
local function n(x) return tonumber(x) or 0 end
local function copia() local t = {} for k, v in pairs(med()) do t[k] = v end return t end
local function dif(m0, k) return n(med()[k]) - n(m0[k]) end

-- Pelear donde estás: InCombatLockdown y vueltas de unas yardas alrededor (como quien pega y se mueve), sin azar.
local semilla = 7
local function azar() semilla = (semilla * 1103515245 + 12345) % 2147483648 return semilla / 2147483648 end
local function pelear(seg, radio)
  local cx, cy = cam.x, cam.y
  CON(_G, { InCombatLockdown = function() return true end, UnitAffectingCombat = function(u) return u == "player" end }, function()
    FIRE_EVENT("PLAYER_REGEN_DISABLED")
    local t0 = NOW
    while NOW - t0 < seg do
      local a, d = azar() * 2 * pi, azar() * radio
      cam:Andar(1.5, "hacia", { wx = cx + math.cos(a) * d, wy = cy + math.sin(a) * d })
      cam:Andar(0.5, "quieto")
    end
  end)
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
end

-- Un rato de caza siguiendo la flecha de `desde` a `meta`. -> lo que contaron las medidas en ese rato
local function rato(nombre, desde, meta)
  OLVIDAR_CAMINOS()
  RUN_TIMERS(125)
  if desde.mapa then desde.c, desde.wx, desde.wy = A_MUNDO(desde.mapa, desde.x, desde.y) end
  if meta.mapa and not meta.wx then meta.c, meta.wx, meta.wy = A_MUNDO(meta.mapa, meta.x, meta.y) end
  cam:Poner(desde.c, desde.wx, desde.wy, true)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  local m0 = copia()
  cam:Destino(meta)
  cam:Andar(20, "flecha")
  -- (se aparta 40 yd a pelear: una presa al lado del camino)
  local r = cam:RumboFlecha() or 0
  cam:Andar(40 / VEL_PIE, "rumbo", { rumbo = r + pi / 2 })
  pelear(20, 25)
  cam:Andar(15, "flecha")
  -- (se queda quieto 10 s a 35 yd del camino: recoge, come)
  r = cam:RumboFlecha() or 0
  cam:Andar(35 / VEL_PIE, "rumbo", { rumbo = r - pi / 2 })
  cam:Andar(10, "quieto")
  cam:Andar(15, "flecha")
  -- (regresa por donde vino 12 s: olvidó algo)
  r = cam:RumboFlecha() or 0
  cam:Andar(12, "rumbo", { rumbo = r + pi })
  cam:Andar(15, "flecha")
  -- (el plan se rehace con el mismo destino: la guía lo vuelve a poner)
  cam:Destino({ c = meta.c, wx = meta.wx, wy = meta.wy, nombre = meta.nombre })
  cam:Andar(5, "flecha")
  pelear(15, 30)
  cam:Andar(20, "flecha")
  local d = {}
  for _, k in ipairs(CLAVES) do d[k] = dif(m0, k) end
  local bm = V.SenderosMedidas and V.SenderosMedidas() or {}
  print(format("MEDIDA REBUSCAS %s: buscas=%d rebuscas=%d (%.1f por camino) caminos=%d · te saliste %d, sin camino %d+%d,"
    .. " atorado %d; no buscaron nada %d · llegó tarde %d, el mismo destino %d · el buscador buscó %d en total", nombre,
    d.buscas, d.rebuscas, d.buscas > 0 and d.rebuscas / d.buscas or -1, d.caminos, d.reSalio, d.reFallo, d.reSenal, d.reAtorado,
    d.reVacias, d.reTarde, d.reDestino, n(bm.buscadas)))
  return d
end

local D
PASO("a) las medidas dicen por qué vuelve a buscar, y la sesión lo guarda", function()
  REVISA(RUTA, "no hay camino bueno de Encrucijada a Trinquete")
  D = {}
  for _, k in ipairs(CLAVES) do D[k] = 0 end
  for _, l in ipairs(LUGARES) do
    local d = rato(l[1], l[2], l[3])
    for _, k in ipairs(CLAVES) do D[k] = D[k] + d[k] end
  end
  print(format("MEDIDA REBUSCAS en total: buscas=%d rebuscas=%d (%.1f por camino) · te saliste %d, sin camino %d+%d, atorado %d;"
    .. " no buscaron nada %d · llegó tarde %d, el mismo destino %d", D.buscas, D.rebuscas, D.buscas > 0 and D.rebuscas / D.buscas or -1,
    D.reSalio, D.reFallo, D.reSenal, D.reAtorado, D.reVacias, D.reTarde, D.reDestino))
  local m = med()
  for _, k in ipairs({ "reSalio", "reFallo", "reSenal", "reAtorado", "reVacias", "reTarde", "reDestino" }) do
    REVISA(m[k] ~= nil, "las medidas de la flecha no dicen " .. k .. " (Atorado.lua)")
  end
  REVISA(D.reSalio + D.reFallo + D.reSenal + D.reAtorado == D.rebuscas, format(
    "las razones (%d + %d + %d + %d) no suman las veces que volvió a buscar (%d)", D.reSalio, D.reFallo, D.reSenal, D.reAtorado,
    D.rebuscas))
  REVISA(D.reSalio > 0, "te saliste del camino a pelear y no se contó como «te saliste»")
  REVISA(Me and Me.FLECHA, "falta N.Medidas")
  if not (Me and Me.FLECHA) then return end
  local guarda = {}
  for _, k in ipairs(Me.FLECHA) do guarda[k] = true end
  for _, k in ipairs({ "reSalio", "reFallo", "reSenal", "reAtorado", "reVacias", "reTarde", "reDestino" }) do
    REVISA(guarda[k], "la sesión no guarda " .. k .. " de la flecha (Medidas.lua, M.FLECHA)")
  end
end)

PASO("b) las vueltas que piden lo mismo dos veces se quitan: 2 o menos por camino", function()
  if not D then return end
  REVISA(D.buscas > 0, "la flecha no pidió ningún camino")
  local por = D.buscas > 0 and D.rebuscas / D.buscas or 99
  REVISA(por <= 2, format("la flecha volvió a buscar %d veces para %d caminos (%.1f por camino; tope 2)", D.rebuscas, D.buscas, por))
  REVISA(D.reVacias == 0, format("%d vueltas a buscar no buscaron nada: pidieron lo mismo otra vez", D.reVacias))
end)

-- Te sales `yd` de lado y vuelves a seguir la flecha: lo que falta por el camino bueno baja pronto y nunca hacia atrás.
PASO("c) sin perder la ruta al salirte (50 yd y vuelves)", function()
  if not RUTA then return end
  OLVIDAR_CAMINOS()
  RUN_TIMERS(125)
  cam:Poner(ENCRUCIJADA.c, ENCRUCIJADA.wx, ENCRUCIJADA.wy, true)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  cam:Destino(TRINQUETE)
  cam:Andar(12, "flecha")
  local r = cam:RumboFlecha() or 0
  cam:Andar(50 / VEL_PIE, "rumbo", { rumbo = r + pi / 2 })
  cam:Medir()
  local faltas, atras = {}, 0
  cam:Andar(20, "flecha", { muestra = function(c, est, _, rumbo)
    local g, _, falta = CONTRA_RUTA(RUTA, c.x, c.y, rumbo)
    if falta then faltas[#faltas + 1] = { t = c.t, falta = falta } end
    if est == "travel" and g and g >= 120 then atras = atras + 1 end
  end })
  local corrige
  for i = 1, #faltas do
    for j = i + 1, #faltas do
      if faltas[j].t - faltas[i].t >= 1 - 1e-6 then
        if faltas[i].falta - faltas[j].falta >= 3.5 then corrige = faltas[i].t end
        break
      end
    end
    if corrige then break end
  end
  print(format("MEDIDA SALIRTE corrige a los %s; hacia atrás %d muestras", corrige and format("%.1f s", corrige) or "NUNCA", atras))
  REVISA(corrige and corrige <= 3.5, format("te saliste 50 yd y la flecha tardó %s en llevarte de vuelta hacia adelante (tope 3,5 s)",
    corrige and format("%.1f s", corrige) or "más de 20 s"))
  REVISA(atras == 0, format("al salirte la flecha apuntó hacia atrás (120° o más) en %d muestras", atras))
end)

PRUEBA_FIN("1.8.2 rebuscas")
