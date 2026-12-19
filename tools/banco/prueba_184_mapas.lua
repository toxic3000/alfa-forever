-- banco: BANCO_FIEL=1
-- 1.8.4 (extra 3): la zona, el continente y el nombre de un mapa le preguntaban al juego (C_Map.GetMapInfo) una y otra vez lo mismo:
-- 1 093 veces en una sesión corta. Lo que dice el juego de un mapa no cambia: ahora se pregunta una vez por mapa.
--   KPI: GetMapInfo al pedir 400 veces la zona, el continente y el nombre de tu mapa, de ~1 200 a 3 como mucho.
PRUEBA_AREA("1.8.4 el mapa se pregunta una vez")
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
local Cl = AlfaNucleo.Cliente
local cuenta = 0
local g0 = C_Map.GetMapInfo
C_Map.GetMapInfo = function(...) cuenta = cuenta + 1 return g0(...) end

PASO("la zona, el continente y el nombre salen de lo guardado", function()
  local mapa = C_Map.GetBestMapForUnit("player")
  REVISA(mapa, "la prueba necesita un mapa")
  Cl.ZonaUnidad("player") Cl.Continente(mapa) Cl.NombreMapa(mapa) -- (la primera vez pregunta)
  cuenta = 0
  for _ = 1, 400 do Cl.ZonaUnidad("player") Cl.Continente(mapa) Cl.NombreMapa(mapa) end
  print("GetMapInfo en 400 vueltas:", cuenta)
  REVISA(cuenta <= 3, "se le preguntó " .. cuenta .. " veces al juego por un mapa que ya se conocía")
end)

PASO("sigue diciendo lo mismo", function()
  local mapa = C_Map.GetBestMapForUnit("player")
  local n = Cl.NombreMapa(mapa)
  REVISA(type(n) == "string" and n ~= "", "el nombre del mapa se perdió")
  REVISA(Cl.Continente(mapa) ~= nil, "el continente se perdió")
end)
PRUEBA_FIN()
