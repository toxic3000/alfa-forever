-- banco: BANCO_FIEL=1
-- Análisis 1.5.8 (coordenadas / transportes): los maestros de vuelo y los vuelos que solo tiene Forever.
-- El juego instalado trae en TaxiNodes 7 maestros de vuelo nuevos con su bit de personaje (3203, 3205, 3242,
-- 559, 3274, 3275, 3276) y en TaxiPath 22 vuelos nuevos (p. ej. Villa del Lago 5 <-> 3276, el puerto del este
-- de los Reinos donde sale el barco a Tanaris; Vista Eterna 52 <-> 3242, el monte Hyjal). Alfa_Viajes no los
-- trae (tools/viajes.py lee TaxiPath del juego solo para los transportes sin maestro de vuelo).
-- Aquí: un jugador que YA conoce esos vuelos (conocidos) pide ir de un maestro de vuelo a otro: ¿vuela o camina?
-- Solo mide e imprime (no es prueba de tools/prueba.py).
-- Corre: ALFA_DIST=dist158-coordenadas python -I tools/escena.py analisis158_coordenadas_vuelos_forever.lua
PRUEBA_AREA("analisis 1.5.8 coordenadas: vuelos de Forever")

UnitFactionGroup = function() return "Alliance", "Alianza" end
UnitLevel = function() return 55 end
PRUEBA_ENTRAR()

local N = AlfaNucleo
local V = N.Viaje
local VP = V._p
local Cl = N.Cliente
local format, sqrt = string.format, math.sqrt
REVISA(V.Cargar and V.Cargar() ~= false, "no cargó Alfa_Viajes")
local yo = { c = 0, wx = 0, wy = 0 }
rawset(Cl, "PosicionJugador", function() return yo.c, yo.wx, yo.wy end)
rawset(Cl, "MiPosicionMundo", function() return yo.c, yo.wx, yo.wy end)
rawset(Cl, "EnInstancia", function() return false end)
rawset(Cl, "EnVuelo", function() return false end)
NOW = NOW + 60

-- (posiciones del juego: TaxiNodes, solo números)
local CASOS = {
  { "Villa del Lago (5) -> puerto del este 3276 (vuelo 11585 en el juego)", { c = 0, wx = -9429.1, wy = -2231.4 }, { c = 0, wx = -9104.1, wy = -4830.5 }, { 5, 3276 } },
  { "Vista Eterna (52) -> monte Hyjal 3242 (vuelo 11530 en el juego)", { c = 1, wx = 6799.2, wy = -4742.4 }, { c = 1, wx = 4393.5, wy = -2836.4 }, { 52, 3242 } },
}
for _, k in ipairs(CASOS) do
  local nombre, desde, hasta, conocen = k[1], k[2], k[3], k[4]
  yo.c, yo.wx, yo.wy = desde.c, desde.wx, desde.wy
  local cono = {}
  for _, id in ipairs(conocen) do cono[id] = true end
  AlfaCharDB.alfaViaje = AlfaCharDB.alfaViaje or {}
  AlfaCharDB.alfaViaje.conocidos = cono
  if VP.Olvidar then VP.Olvidar() end
  local red = VP.Red and VP.Red()
  print(format("MIDE %s", nombre))
  print(format("MIDE   ¿la red conoce el nodo %d? %s · recta %.0f yd", conocen[2], tostring(red and red.nodos[conocen[2]] ~= nil),
    sqrt((hasta.wx - desde.wx) ^ 2 + (hasta.wy - desde.wy) ^ 2)))
  local r, m = V.Ruta(desde, hasta)
  for i, t in ipairs(r or {}) do
    print(format("MIDE   tramo %d %s %.0f s", i, tostring(t.tipo or t.kind), t.seconds or t.segundos or -1))
  end
  if not r then print("MIDE   sin plan: " .. tostring(m)) end
end

-- El caso de Toxic: de Ventormenta (el maestro de vuelo, nodo 2) a Dirge Hojágil (Gadgetzan), con sus 16 vuelos
-- (WTF) y con ellos más el 3276 (si ya lo hubiera descubierto): ¿por dónde lo manda la red?
do
  local TOXIC = { 2, 4, 5, 6, 7, 8, 12, 14, 16, 19, 26, 27, 28, 32, 37, 80 }
  for _, extra in ipairs({ false, 3276 }) do
    local cono = {}
    for _, id in ipairs(TOXIC) do cono[id] = true end
    if extra then cono[extra] = true end
    AlfaCharDB.alfaViaje.conocidos = cono
    AlfaCharDB.alfaViaje.piedra = { c = 0, wx = -3809, wy = -829 }
    if VP.Olvidar then VP.Olvidar() end
    local desde, hasta = { c = 0, wx = -8840.6, wy = 489.7 }, { c = 1, wx = -7167.6, wy = -3848.2 }
    yo.c, yo.wx, yo.wy = desde.c, desde.wx, desde.wy
    local r, m = V.Ruta(desde, hasta)
    local total = 0
    print(format("MIDE Ventormenta -> Dirge (Gadgetzan), vuelos de Toxic%s:", extra and (" + " .. extra) or ""))
    for i, t in ipairs(r or {}) do
      total = total + (t.seconds or 0)
      local h = t.hasta or t.to or {}
      print(format("MIDE   tramo %d %-8s %4.0f s  hasta (%s, %.0f, %.0f)%s", i, tostring(t.tipo or t.kind), t.seconds or -1,
        tostring(h.c), h.wx or 0, h.wy or 0, t.transporte and (" transporte " .. tostring(t.transporte)) or ""))
    end
    print(format("MIDE   total %.0f s · %s", total, r and "" or tostring(m)))
  end
end

-- El tramo a pie que la red estima en recta x1,25: Villa del Lago -> el muelle del barco 11391 (zona 2548 de Forever).
do
  local Se = VP.Senderos
  if Se and Se.Olvidar then Se.Olvidar(true) end
  VP.sincrono = true
  local x1, y1, x2, y2 = -9429.1, -2231.4, -8229.2, -5787.5
  local pts, info = V.Sendero(0, x1, y1, x2, y2)
  VP.sincrono = nil
  local largo = 0
  if pts then for k = 1, #pts - 3, 2 do largo = largo + sqrt((pts[k + 2] - pts[k]) ^ 2 + (pts[k + 3] - pts[k + 1]) ^ 2) end end
  print(format("MIDE Senderos Villa del Lago -> muelle del este: %s · %s · %.0f yd por el suelo (recta %.0f yd)",
    pts and "CAMINO" or "SIN CAMINO", tostring(info), largo, sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)))
end
