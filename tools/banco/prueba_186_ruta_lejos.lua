-- Prueba de la 1.8.6 (mapa, M3): con la meta lejos, el mapa de Alfa abre centrado en la ruta.
--
-- Antes el mapa abría siempre en ti, con el zoom de tu zona: con la meta en otra zona o en otro continente tenías que
-- alejar y arrastrar para ver a dónde ibas. Ahora, al abrirlo sin pedir una zona, si la ruta (de ti a la meta, con
-- su camino) no cabe en la vista de tu zona, abre encuadrando todo el trayecto (V.AbrirEnRuta). Con la meta cerca, o
-- pidiendo una zona (el botón «Mapa de Alfa» del mapa del juego), abre como siempre.
-- Falla con la 1.8.5 (sin V.AbrirEnRuta: abre centrado en ti).
PRUEBA_AREA("1.8.6 mapa: abre en la ruta")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")
local V, Tr, Geo = Mu.Ventana, Mu.Trayecto, Mu.Geo
N.Datos("mundo").atajosVistos = true
N.PonerAjuste("mundo.recordarVista", false)

local YO_U, YO_V = 0.30, 0.55
Geo.Jugador = function() return YO_U, YO_V, nil end
local caja
Tr.Encuadre = function() if caja then return caja[1], caja[2], caja[3], caja[4] end return nil end

local function abrir(mapa)
  V.Cerrar()
  RUN_TIMERS(2)
  V.Abrir(mapa)
  RUN_TIMERS(5)
  local W = rawget(_G, "AlfaMundoMapa")
  if W then for _ = 1, 4 do FIRE(W.Vista or W, "OnUpdate", 0.3) end end
  return V.Vista()
end

PASO("la meta lejos: abre centrado en la ruta, con todo a la vista", function()
  caja = { 0.30, 0.20, 0.62, 0.55 } -- de ti a una meta lejana (otro continente)
  local cu, cv, z = abrir()
  print(string.format("PRUEBA: abre en %.3f, %.3f con zoom %.2f", cu or -1, cv or -1, z or -1))
  REVISA(cu and math.abs(cu - 0.46) < 0.01 and math.abs(cv - 0.375) < 0.01, "no abrió centrado en la ruta: " .. tostring(cu) .. ", " .. tostring(cv))
  REVISA(z and z < 6, "el zoom no deja ver toda la ruta: " .. tostring(z))
end)

PASO("la meta cerca: abre en ti, como siempre", function()
  caja = { 0.299, 0.549, 0.302, 0.552 }
  local cu, cv = abrir()
  REVISA(cu and math.abs(cu - YO_U) < 1e-6 and math.abs(cv - YO_V) < 1e-6, "con la meta cerca no abrió en ti: " .. tostring(cu))
end)

PASO("sin ruta: abre en ti", function()
  caja = nil
  local cu = abrir()
  REVISA(cu and math.abs(cu - YO_U) < 1e-6, "sin ruta no abrió en ti: " .. tostring(cu))
end)

PASO("si pides una zona (el botón del mapa del juego), abre ahí y no en la ruta", function()
  caja = { 0.30, 0.20, 0.62, 0.55 }
  local cu = abrir(1429)
  REVISA(cu and math.abs(cu - 0.46) > 0.01, "pidiendo una zona abrió centrado en la ruta")
end)

V.Cerrar()
PRUEBA_FIN("1.8.6 mapa: abre en la ruta")
