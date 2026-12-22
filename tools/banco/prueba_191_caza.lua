-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.1 (mejoras 8 y 9): la flecha no busca de más.
-- En la sesión de Toxic del 21/12 (57 min, tools/leer_juego.py) la flecha pidió 35 caminos y volvió a buscar 66 veces: 62 por
-- «te saliste del camino», y 13 veces pidió otra vez un destino que ya tenía. Aquí se caza como él: por cada presa te
-- apartas 40 a 90 yd del camino, peleas, recoges quieto y vuelves a la flecha; cinco presas por viaje, tres viajes. Se revisa:
--   a) una búsqueda por presa como mucho (la de volver a la flecha); antes 21 con 15 presas;
--   b) al volver a seguir la flecha, en 3 s ya te acerca a tu destino (buscar menos no puede costar rumbo);
--   c) ir a otro destino y volver (tu cuerpo, la guía) o que la guía repita el mismo punto no lo pide otra vez;
--   d) si te vas de veras por otro lado, sí busca desde donde estás.
-- Falla con la 1.9.0.
PRUEBA_AREA("1.9.1 caza")
local format, pi, sqrt = string.format, math.pi, math.sqrt
JUGADOR({ bando = "Horda", raza = "Tauren", clase = "WARRIOR", nivel = 20, vuelos = {} })
local V = AlfaNucleo.Viaje
local cam = CAMINANTE({ c = 1, wx = -441.8, wy = -2596.1, fps = 30, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = true })
local function med() return V.MedidasFlecha() end
local function copia() local t = {} for k, v in pairs(med()) do t[k] = v end return t end
local function dif(m0, k) return (med()[k] or 0) - (m0[k] or 0) end
local semilla = 191
local function azar() semilla = (semilla * 1103515245 + 12345) % 2147483648 return semilla / 2147483648 end
local function lugar(l) if l.mapa then l.c, l.wx, l.wy = A_MUNDO(l.mapa, l.x, l.y) end return l end
local VIAJES = {
  { "Los Baldíos", { c = 1, wx = -441.8, wy = -2596.1 }, { c = 1, wx = -956.0, wy = -3754.0 } },
  { "Tuercespina", { mapa = 1434, x = 35.6, y = 10.9 }, { mapa = 1434, x = 44.0, y = 22.0 } },
  { "Arathi", { mapa = 1417, x = 46.0, y = 46.5 }, { mapa = 1417, x = 33.0, y = 62.0 } },
}
local function empezar(v)
  OLVIDAR_CAMINOS()
  RUN_TIMERS(125)
  local a, b = lugar(v[2]), lugar(v[3])
  cam:Poner(a.c, a.wx, a.wy, true)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  cam:Destino({ c = b.c, wx = b.wx, wy = b.wy, nombre = v[1] })
  return b
end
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

PASO("a y b. cinco presas por viaje: pocas búsquedas, y al volver la flecha guía bien", function()
  local T = { buscas = 0, rebuscas = 0, reSalio = 0, presas = 0, vuelve = 0, mal = 0 }
  for _, v in ipairs(VIAJES) do
    local m0 = copia()
    empezar(v)
    cam:Andar(12, "flecha")
    for _ = 1, 5 do
      local r = cam:RumboFlecha() or 0
      local lado = azar() < 0.5 and 1 or -1
      cam:Andar((40 + azar() * 50) / VEL_PIE, "rumbo", { rumbo = r + lado * (pi / 2 + azar() * 0.6) })
      pelear(10, 20)
      cam:Andar(4, "quieto")
      T.presas = T.presas + 1
      cam:Andar(3, "flecha")
      -- (lo que falta por un camino bueno desde aquí, y 4 s después: baja)
      local g0 = V.CaminoFlecha()
      local f0 = g0 and g0.yardas
      cam:Andar(4, "flecha")
      local g1 = V.CaminoFlecha()
      local f1 = g1 and g1.yardas
      T.vuelve = T.vuelve + 1
      if not (f0 and f1 and f1 < f0 - 10) then T.mal = T.mal + 1 end
      cam:Andar(6, "flecha")
    end
    print(format("MEDIDA CAZA %s: pidió %d, volvió a buscar %d (te saliste %d)", v[1], dif(m0, "buscas"), dif(m0, "rebuscas"), dif(m0, "reSalio")))
    for _, k in ipairs({ "buscas", "rebuscas", "reSalio" }) do T[k] = T[k] + dif(m0, k) end
  end
  print(format("MEDIDA CAZA en total: %d presas, %d caminos pedidos, %d vueltas a buscar (%.2f por presa); al volver no bajó %d de %d",
    T.presas, T.buscas, T.rebuscas, T.rebuscas / T.presas, T.mal, T.vuelve))
  REVISA(T.rebuscas <= T.presas, format("volvió a buscar %d veces con %d presas (una por presa como mucho)", T.rebuscas, T.presas))
  REVISA(T.mal <= 1, format("al volver a la flecha, %d de %d veces no te acercó", T.mal, T.vuelve))
end)

PASO("c. el mismo destino otra vez no se pide otra vez", function()
  local b = empezar(VIAJES[1])
  cam:Andar(10, "flecha")
  local m0 = copia()
  for _ = 1, 3 do cam:Destino({ c = b.c, wx = b.wx, wy = b.wy, nombre = "otra tabla" }) cam:Andar(3, "flecha") end
  local repite = dif(m0, "reDestino")
  local pide = dif(m0, "buscas")
  for _ = 1, 3 do
    cam:Destino({ c = 1, wx = cam.x + 90, wy = cam.y + 60, nombre = "cuerpo" })
    cam:Andar(4, "flecha")
    cam:Destino({ c = b.c, wx = b.wx, wy = b.wy, nombre = "vuelve" })
    cam:Andar(4, "flecha")
  end
  print(format("MEDIDA REPITE el mismo punto 3 veces: pidió %d; en total con 3 idas y vueltas, el mismo destino otra vez %d", pide, dif(m0, "reDestino")))
  REVISA(repite == 0 and pide == 0, format("repetir el mismo punto pidió %d caminos", pide))
  REVISA(dif(m0, "reDestino") == 0, format("pidió otra vez un destino que ya tenía %d veces", dif(m0, "reDestino")))
  local g = V.CaminoFlecha()
  REVISA(g and g.fuente == "senderos" and math.abs(g.tx - b.wx) < 2, "al volver al destino la flecha no sigue su camino a pie")
end)

PASO("d. si te vas por otro lado, busca desde donde estás", function()
  empezar(VIAJES[2])
  cam:Andar(12, "flecha")
  local m0 = copia()
  local r = (cam:RumboFlecha() or 0) + pi * 0.6
  cam:Andar(220 / VEL_PIE, "rumbo", { rumbo = r })
  print(format("MEDIDA OTRO_LADO 220 yd sin seguir la flecha: volvió a buscar %d", dif(m0, "rebuscas")))
  REVISA(dif(m0, "rebuscas") >= 1, "220 yd fuera del camino y nunca buscó desde ahí")
end)
PRUEBA_FIN("1.9.1 caza")
