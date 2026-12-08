-- banco: BANCO_FIEL=1
-- 1.5.9 (navegación): lo que pasa en una caminata de verdad y nadie probaba. La flecha, a 30 cuadros por segundo, con el
-- reloj del buscador contado (sin azar): seguir de largo tras llegar, otro destino a media caminata (omitir un paso), una
-- pelea en medio (y otro destino en plena pelea), morir y volver por el cuerpo, bajar del grifo y nadar.
PRUEBA_AREA("1.5.9b casos")
local format, sqrt, max, abs, pi, atan2 = string.format, math.sqrt, math.max, math.abs, math.pi, math.atan2
JUGADOR({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = 30, vuelos = {} })
local VILLADORADA = { c = 0, wx = -9465.6, wy = 16.8 }
local cam = CAMINANTE({ c = 0, wx = VILLADORADA.wx, wy = VILLADORADA.wy, fps = 30, vel = VEL_PIE })
local pelea, fantasma, taxi, nada = false, false, false, false
local aviso = { llego = 0 }
ENTRAR_FIEL({ asentado = true })
InCombatLockdown = function() return pelea end
UnitAffectingCombat = function() return pelea end
UnitIsGhost = function() return fantasma end
UnitIsDeadOrGhost = function() return fantasma end
UnitOnTaxi = function() return taxi end
IsSwimming = function() return nada end
local N = AlfaNucleo
local V = N.Viaje
N.Escuchar("NAV_ARRIVED", function() aviso.llego = aviso.llego + 1 end)
RELOJ_CONTADO(0.01)

local function empezar(desde, meta)
  OLVIDAR_CAMINOS()
  cam:Poner(desde.c, desde.wx, desde.wy, true)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  cam:Andar(1, "quieto")
  cam:Destino(meta)
end
local function dist(a, b) return sqrt((a.wx - b.wx) ^ 2 + (a.wy - b.wy) ^ 2) end
-- un rato sin que el caminante se pare al llegar; -> las muestras
local function rato(seg, modo, op)
  local l = {}
  local fin = NOW + seg
  while NOW < fin - 1e-6 do
    cam.f = cam.f or {}
    if modo == "quieto" then cam:_moviendo(false) else cam:_mover(modo, op or {}) end
    cam:Cuadro()
    cam.cuadros = cam.cuadros + 1
    if cam.cuadros % 3 == 0 then
      cam:_muestra(op)
      local fc = V.CaminoFlecha()
      local _, tx, ty = V.MundoDestino()
      l[#l + 1] = { t = NOW, x = cam.x, y = cam.y, est = cam.f.est, yd = cam.f.yd, rumbo = cam.f.rumbo, tx = tx, ty = ty,
        ftx = fc and fc.tx, fty = fc and fc.ty, fuente = fc and fc.fuente, pts = fc and fc.pts }
    end
  end
  return l
end
-- la primera muestra (en s desde el principio) desde la que la flecha va a `meta` por el mapa a pie y bien
local function buenaDesde(l, t0, meta)
  for _, s in ipairs(l) do
    if s.est == "travel" and s.fuente == "senderos" and s.ftx and abs(s.ftx - meta.wx) < 1 and abs(s.fty - meta.wy) < 1 then
      return s.t - t0
    end
  end
end

local METAS = {
  { c = 0, wx = -9480, wy = 80, nombre = "cerca" },
  { c = 0, wx = -9283, wy = 340, nombre = "al norte" },
  { c = 0, wx = -9700, wy = -120, nombre = "al sur" },
}

PASO("seguir de largo tras llegar", function()
  empezar(VILLADORADA, METAS[3])
  aviso.llego = 0
  local llego = cam:Andar(90, "flecha")
  REVISA(llego, "no llegó")
  REVISA(aviso.llego == 1, "avisó que llegó " .. aviso.llego .. " veces")
  local rumbo = cam.mira
  local l = rato(8, "rumbo", { rumbo = rumbo })
  local malas, ultimo = 0, l[#l]
  for _, s in ipairs(l) do
    local d = sqrt((s.x - METAS[3].wx) ^ 2 + (s.y - METAS[3].wy) ^ 2)
    if d > 25 and (s.est ~= "travel" or not s.rumbo or DIF_ANGULO(s.rumbo, atan2(METAS[3].wy - s.y, METAS[3].wx - s.x)) > 75) then malas = malas + 1 end
  end
  print(format("MIDE de largo: al final %s a %s yd; malas %d de %d; llegadas %d", tostring(ultimo.est), tostring(ultimo.yd and math.floor(ultimo.yd)), malas, #l, aviso.llego))
  REVISA(malas <= 5, "seguiste de largo y la flecha no te regresa en " .. malas .. " muestras")
  local l2 = cam:Andar(30, "flecha")
  REVISA(l2, "no volvió a llegar")
end)

PASO("omitir un paso a media caminata: otro destino", function()
  empezar(VILLADORADA, METAS[2])
  cam:Andar(10, "flecha")
  local t0 = NOW
  cam:Destino(METAS[3])
  local l = rato(4, "flecha")
  local viejas = 0
  for _, s in ipairs(l) do
    if s.ftx and (abs(s.ftx - METAS[3].wx) > 1 or abs(s.fty - METAS[3].wy) > 1) then viejas = viejas + 1 end
  end
  local b = buenaDesde(l, t0, METAS[3])
  print("MIDE otro destino: por el mapa a pie a los", b, "s; siguió el de antes", viejas, "muestras")
  REVISA(b and b <= 1, "tras cambiar de destino tardó " .. tostring(b) .. " s en tener camino")
  REVISA(viejas == 0, "tras cambiar de destino siguió el camino de antes " .. viejas .. " muestras")
  REVISA(cam:Andar(90, "flecha"), "no llegó")
end)

PASO("una pelea a media caminata, te mueves 40 yd; y otro destino en plena pelea", function()
  empezar(VILLADORADA, METAS[3])
  cam:Andar(8, "flecha")
  pelea = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  local rumbo = (cam:RumboFlecha() or 0) + pi / 2
  rato(6, "rumbo", { rumbo = rumbo })
  local t0 = NOW
  local l = rato(4, "flecha")
  local b = buenaDesde(l, t0, METAS[3])
  print("MIDE en pelea, 40 yd de lado: camino bueno a los", b, l[#l].est, l[#l].fuente)
  REVISA(b and b <= 2, "en pelea, tras moverte 40 yd, tardó " .. tostring(b) .. " s en tener camino")
  t0 = NOW
  cam:Destino(METAS[2])
  l = rato(6, "flecha")
  b = buenaDesde(l, t0, METAS[2])
  print("MIDE en pelea, otro destino: camino bueno a los", b, l[#l].est, l[#l].fuente)
  REVISA(b and b <= 3, "en pelea, con otro destino, tardó " .. tostring(b) .. " s en tener camino")
  pelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  REVISA(cam:Andar(120, "flecha"), "tras la pelea no llegó")
end)

PASO("morir y volver por el cuerpo", function()
  empezar(VILLADORADA, METAS[3])
  cam:Andar(12, "flecha")
  local cuerpo = { c = 0, wx = cam.x, wy = cam.y }
  -- al cementerio de Villadorada
  fantasma = true
  FIRE_EVENT("PLAYER_DEAD")
  cam:Poner(0, -9339, 171, true)
  FIRE_EVENT("PLAYER_ALIVE")
  cam.vel = VEL_PIE * 1.25
  local ok, mapa, pos = pcall(C_Map.GetMapPosFromWorldPos, 0, CreateVector2D(cuerpo.wx, cuerpo.wy))
  local mx, my = pos:GetXY()
  V.Sostener(mapa, mx * 100, my * 100, "Tu cuerpo")
  local t0 = NOW
  local l = rato(3, "flecha")
  local b
  for _, s in ipairs(l) do if s.est == "travel" and s.fuente == "senderos" then b = s.t - t0 break end end
  print("MIDE al cuerpo: camino a los", b, l[#l].est, l[#l].yd)
  REVISA(b and b <= 1.5, "muerto, el camino al cuerpo tardó " .. tostring(b))
  local llego = cam:Andar(120, "flecha")
  REVISA(llego, "no llegó a su cuerpo")
  fantasma = false
  cam.vel = VEL_PIE
  FIRE_EVENT("PLAYER_UNGHOST")
  V.DejarDeSostener()
  t0 = NOW
  l = rato(3, "flecha")
  b = buenaDesde(l, t0, METAS[3])
  print("MIDE revive: camino a los", b)
  REVISA(b and b <= 1.5, "al revivir, el camino a lo de antes tardó " .. tostring(b))
  REVISA(cam:Andar(120, "flecha"), "al revivir no llegó a donde iba")
end)

PASO("bajar del grifo", function()
  -- vuelas a Villadorada (desde el norte) con destino al sur: al bajar, la flecha
  empezar({ c = 0, wx = -8835, wy = 490 }, METAS[3])
  cam:Andar(2, "quieto")
  taxi = true
  FIRE_EVENT("PLAYER_CONTROL_LOST")
  cam.vel = 32
  local l = rato(18, "hacia", VILLADORADA)
  local vis = 0
  for _, s in ipairs(l) do if s.est ~= "taxi" then vis = vis + 1 end end
  REVISA(vis <= 2, "en el grifo la flecha se vio en " .. vis .. " muestras")
  FIRE_EVENT("PLAYER_CONTROL_GAINED")
  cam.vel = VEL_PIE
  cam:_moviendo(false)
  rato(0.3, "quieto")
  taxi = false
  local t0 = NOW
  l = rato(4, "flecha")
  local b = buenaDesde(l, t0, METAS[3])
  print("MIDE al bajar del grifo: camino a los", b, l[1].est, l[#l].est)
  REVISA(b and b <= 1.5, "al bajar del grifo tardó " .. tostring(b) .. " s en tener camino")
  REVISA(cam:Andar(120, "flecha"), "al bajar del grifo no llegó")
end)

PASO("nadar", function()
  -- el lago de Villadorada (Crystal Lake): de la orilla oeste a la este
  empezar({ c = 0, wx = -9437, wy = -110 }, { c = 0, wx = -9421, wy = -320, nombre = "otra orilla" })
  nada = true
  cam.vel = 4.72
  local t0 = NOW
  cam:Andar(3, "flecha")
  local _, yd, _, seg = V.UltimaMuestra()
  print("MIDE nadando:", yd, "yd", seg, "s")
  local llego = cam:Andar(120, "flecha")
  print("MIDE nadando: llegó", llego, "en", NOW - t0)
  nada = false
  cam.vel = VEL_PIE
end)
PRUEBA_FIN("1.5.9b casos")
