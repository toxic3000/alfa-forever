-- banco: BANCO_FIEL=1
-- 1.5.10 (navegación): el Puente Thandol, la captura de Toxic. Parado en la calzada del este (z 88), la carta de Sully
-- Balloo está en el agua, 38 yd al oeste y abajo. Hasta la 1.5.9 la flecha daba una vuelta de 734 yd: el mapa a pie no
-- sabía dejarse caer. Y al recargar sobre el puente, Alfa creía que ibas nadando.
PRUEBA_AREA("1.5.10 thandol")
local format, sqrt, pi = string.format, math.sqrt, math.pi
JUGADOR({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = 30, vuelos = {} })
local TOXIC = { c = 0, wx = -2390.5, wy = -2486.2 }
local CARTA = { c = 0, wx = -2362, wy = -2461, nombre = "La carta" }
local NORTE = { c = 0, wx = -2450, wy = -2479 } -- la calzada, antes de llegar
local nada = false
local cam = CAMINANTE({ c = 0, wx = TOXIC.wx, wy = TOXIC.wy, fps = 30, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = true })
IsSwimming = function() return nada end
local V = AlfaNucleo.Viaje
local P = V._p
RELOJ_CONTADO(0.01)

local function poner(d)
  OLVIDAR_CAMINOS()
  cam:Poner(d.c, d.wx, d.wy, true)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  cam:Andar(1, "quieto")
end

PASO("sobre el puente, sin nadar: tu piso es el puente, no el agua", function()
  poner(TOXIC)
  cam:Destino(CARTA)
  cam:Andar(2, "quieto")
  local R, C, k = V.MiPiso()
  local z = R and P.Senderos.AlturaDe(0, R, C, k)
  print("MIDE tu piso:", R, C, k, "z", z)
  REVISA(z and z > 60, "parado en el puente, Alfa te cree a z " .. tostring(z))
end)

PASO("de la calzada a la carta: saltas al agua, no 734 yd", function()
  poner(TOXIC)
  cam:Destino(CARTA)
  cam:Andar(2, "quieto")
  local g = V.CaminoFlecha()
  print(format("MIDE: %s %s, %s yd", tostring(g and g.fuente), tostring(g and g.estado), tostring(g and g.yardas and math.floor(g.yardas))))
  REVISA(g and g.fuente == "senderos", "no hay camino a pie")
  REVISA(g and g.yardas and g.yardas < 120, "la flecha da una vuelta de " .. tostring(g and g.yardas and math.floor(g.yardas)) .. " yd")
  local baja = V.BajadasDe and V.BajadasDe(g.pts)
  REVISA(baja and next(baja), "el camino no dice dónde se baja")
  local p = AlfaNucleo.Flecha and AlfaNucleo.Flecha.AvisoCamino
  print("MIDE aviso:", tostring(g.baja), p and tostring(p()))
  REVISA(g.baja ~= nil, "junto a la orilla, la flecha no dice que saltes")
end)

PASO("y caminando con la flecha llega", function()
  poner(TOXIC)
  cam:Destino(CARTA)
  local llego = cam:Andar(60, "flecha")
  REVISA(llego, "no llegó en 60 s")
end)

PASO("abajo, ya nadando: derecho a la carta, y de vuelta arriba no se «salta» hacia arriba", function()
  nada = true
  poner({ c = 0, wx = -2400, wy = -2461 })
  cam:Destino(CARTA)
  cam:Andar(2, "quieto")
  local g = V.CaminoFlecha()
  REVISA(g and g.fuente == "senderos" and g.yardas < 120, "nadando da " .. tostring(g and g.yardas))
  -- del agua a la calzada no hay atajo: subir sigue siendo la vuelta de verdad
  local r = V.Sendero(0, -2362, -2461, TOXIC.wx, TOXIC.wy, nil, nil, 88)
  local pts, yd = V.Sendero(0, -2362, -2461, TOXIC.wx, TOXIC.wy, nil, nil, 88)
  print("MIDE de subida:", tostring(pts and "sí"), tostring(yd))
  local bajas = pts and V.BajadasDe and V.BajadasDe(pts)
  REVISA(not bajas, "del agua al puente «salta» hacia arriba")
end)
PASO("si ahí no se puede saltar (das vueltas junto a la orilla), la flecha busca otro camino", function()
  nada = false
  poner(TOXIC)
  cam:Destino(CARTA)
  cam:Andar(2, "quieto")
  REVISA(V.CaminoFlecha().yardas < 120, "no empezó por el salto")
  local gi = V.CaminoFlecha()
  local k = next(V.BajadasDe(gi.pts))
  local bx, by = gi.pts[2 * k - 1], gi.pts[2 * k]
  print("MIDE se baja en", bx, by)
  local fin, rumbo = NOW + 25, 0
  while NOW < fin do
    rumbo = rumbo + 0.15
    local x, y = cam.x, cam.y
    if math.sqrt((x - bx) ^ 2 + (y - by) ^ 2) > 2 then rumbo = math.atan2(by - y, bx - x) end
    cam:_mover("rumbo", { rumbo = rumbo })
    cam:Cuadro()
    cam.cuadros = cam.cuadros + 1
    if cam.cuadros % 3 == 0 then cam:_muestra() end
  end
  local g = V.CaminoFlecha()
  local R, C, k = V.MiPiso()
  print("MIDE tras no poder:", g.estado, P.Seguir and P.Seguir.falloMotivo, g and g.fuente, g and g.yardas, "piso", R and P.Senderos.AlturaDe(0, R, C, k), cam.x, cam.y, V.BajadasDe(g.pts) and "salta")
  local b2 = g and V.BajadasDe(g.pts)
  local k2 = b2 and next(b2)
  REVISA(g and g.fuente == "senderos", "se quedó sin camino")
  REVISA(not k2 or math.sqrt((g.pts[2 * k2 - 1] - bx) ^ 2 + (g.pts[2 * k2] - by) ^ 2) > 20, "insiste en el mismo salto")
end)
PRUEBA_FIN("1.5.10 thandol")
