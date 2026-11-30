-- Prueba de la 1.5.0: el destino de la flecha también en TomTom y en el punto del juego
-- (motor/Alfa/Viaje/Puentes.lua, escrito desde cero).
--
-- Sin Polestar se habían quedado sin efecto tres ajustes que el jugador ve:
--   «Copiar a TomTom» (nav.tomtom, prendido de fábrica), «Usar la flecha de TomTom»
--   (nav.useTomTomArrow, y el botón «Usar solo una flecha» del diagnóstico) y el punto del
--   juego (nav.blizzardWaypoint). Aquí, con un TomTom de mentira (su API pública):
--   1. el destino de Alfa llega a TomTom (sin guardarse), cambia con él y se va con él; un
--      punto que puso el jugador nunca se toca; el mismo destino no se rehace;
--   2. con la flecha de TomTom, la de Alfa se aparta caminando (sin tomar el ratón) y vuelve
--      al apagarla;
--   3. el punto del juego se pone y se quita (solo el de Alfa);
--   4. sin TomTom, nada truena y nada cambia.
-- Falla con HEAD: no había puentes (TomTom no recibía nada y la flecha nunca se apartaba).
PRUEBA_AREA("1.5.0 puentes")
-- (los mapas del juego en el banco: C_Map.GetMapPosFromWorldPos y su vuelta, de serie150_comun.lua)
local fc = io.open("tools/banco/serie150_comun.lua", "rb") assert(loadstring(fc:read("*a"), "@serie150_comun.lua"))() fc:close()
local puntos, vivos, quitados = {}, {}, 0
local flechaTT
TomTom = {
  AddWaypoint = function(self, mapa, x, y, op) local uid = { mapa, x, y, op } puntos[#puntos + 1] = uid vivos[uid] = true return uid end,
  RemoveWaypoint = function(self, uid) quitados = quitados + 1 vivos[uid] = nil end,
  SetCrazyArrow = function(self, uid) flechaTT = uid end,
}
local juego = {}
C_Map.CanSetUserWaypointOnMap = function() return true end
C_Map.SetUserWaypoint = function(p) juego.p = p end
C_Map.GetUserWaypoint = function() return juego.p end
C_Map.ClearUserWaypoint = function() juego.p = nil end
PRUEBA_ENTRAR()
local N = AlfaNucleo
local V = N.Viaje
local Ar = V.Flecha and V.Flecha()
-- caminando por Durotar (la flecha solo guía con tu lugar)
local Cl = N.Cliente
local c, wx, wy = Cl.MapaAMundo(1411, 44, 44)
Cl.PosicionJugador = function() return c, wx, wy end
Cl.EnInstancia = function() return false end
Cl.EnVuelo = function() return false end
local function pasos(n) for _ = 1, n or 2 do TIEMPO(1) end end
-- (Al entrar, Alfa eligió la guía de este orco, como en el juego, y su paso tiene la flecha:
-- esta escena prueba lo puesto a mano y lo que llega a TomTom, así que la cierra antes.)
do
  local G0 = rawget(_G, "AlfaGuia")
  while G0 and G0.Pestanas and #G0.Pestanas() > 0 do G0.CerrarPestana(1, true) end
  pasos(2)
  puntos, vivos, quitados = {}, {}, 0
  juego.p = nil
end

PASO("1. «Copiar a TomTom»: el destino de Alfa, y solo el de Alfa", function()
  REVISA(N.Ajuste("nav.tomtom") == true, "«Copiar a TomTom» no viene prendido")
  V.Destino(1411, 40, 50, "Razor Hill")
  pasos()
  local p = puntos[#puntos]
  REVISA(p and p[1] == 1411 and p[4] and p[4].title == "Razor Hill" and p[4].persistent == false, "TomTom no recibió el destino de Alfa")
  local suyo = TomTom:AddWaypoint(1411, 0.2, 0.2, { title = "Mío" })
  local n = #puntos
  for _ = 1, 3 do TIEMPO(1) end
  REVISA(#puntos == n and quitados == 0, "con el mismo destino se rehízo el punto de TomTom")
  V.Destino(1411, 60, 60, "Otro")
  pasos()
  REVISA(p and not vivos[p] and #puntos == n + 1, "al cambiar el destino no se cambió el punto de TomTom")
  V.Borrar()
  pasos()
  REVISA(not vivos[puntos[#puntos]], "al quitar el destino se quedó el punto de Alfa en TomTom")
  REVISA(vivos[suyo], "Alfa quitó el punto que puso el jugador")
end)

PASO("2. «Usar la flecha de TomTom» aparta la de Alfa", function()
  REVISA(Ar and Ar.EstaApartada, "la flecha no sabe apartarse")
  if not (Ar and Ar.EstaApartada) then return end
  N.PonerAjuste("nav.useTomTomArrow", true)
  V.Destino(1411, 45, 45, "Cerca")
  pasos(3)
  REVISA(Ar.EstaApartada(), "con la flecha de TomTom, la de Alfa no se apartó")
  REVISA(flechaTT == puntos[#puntos], "la flecha de TomTom no va al punto de Alfa")
  REVISA(not AlfaNavArrow:IsMouseEnabled(), "apartada, la flecha de Alfa toma el ratón")
  N.PonerAjuste("nav.useTomTomArrow", false)
  V.Destino(1411, 46, 46, "Cerca 2")
  pasos(3)
  REVISA(not Ar.EstaApartada(), "al apagarlo la flecha de Alfa no volvió")
  V.Borrar()
  pasos()
end)

PASO("3. el punto del juego, solo el de Alfa", function()
  N.PonerAjuste("nav.blizzardWaypoint", true)
  V.Destino(1411, 40, 50, "Punto")
  pasos()
  REVISA(juego.p and juego.p.uiMapID == 1411, "no se puso el punto del juego")
  V.Borrar()
  pasos()
  REVISA(juego.p == nil, "no se quitó el punto del juego de Alfa")
  N.PonerAjuste("nav.blizzardWaypoint", false)
end)

PASO("4. sin TomTom no pasa nada", function()
  TomTom = nil
  V.Destino(1411, 41, 41, "Sin TomTom")
  pasos()
  REVISA(V.DestinoActual(), "sin TomTom la flecha no tomó el destino")
  REVISA(not (Ar and Ar.EstaApartada and Ar.EstaApartada()), "sin TomTom la flecha de Alfa se apartó")
  V.Borrar()
  pasos()
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
