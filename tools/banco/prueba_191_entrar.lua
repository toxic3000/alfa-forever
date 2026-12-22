-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.1 (mejora 10): con el destino ya puesto, la flecha casi no espera el mapa a pie.
-- En el juego de Toxic (21/12) la peor espera fue de 1,6 s; en el banco es la misma: la flecha pide su camino a 1,4 s de
-- entrar y el mapa a pie no se podía cargar hasta los 3. Se mide al entrar con una ruta, al bajar de un barco (otro
-- continente) y al salir de una pantalla de carga lejos de donde estabas: ninguna espera de medio segundo o más, una sola carga
-- por cuadro, y en pelea no se carga nada.
-- Falla con la 1.9.0.
PRUEBA_AREA("1.9.1 entrar")
local format = string.format
JUGADOR_TOXIC()
local N = AlfaNucleo
local V = N.Viaje
local P = V._p
local Se = P.Senderos
AlfaBase.HayAnimacion = function() return false end
-- (cada carga del mapa a pie, con su cuadro y si había pelea)
local cargas, enPelea, juntas = {}, 0, 0
do
  local CA = C_AddOns
  local carga = CA.LoadAddOn
  CA.LoadAddOn = function(n, ...)
    if tostring(n):find("^Alfa_Senderos") then
      if InCombatLockdown() then enPelea = enPelea + 1 end
      if cargas[#cargas] == NOW then juntas = juntas + 1 end
      cargas[#cargas + 1] = NOW
    end
    return carga(n, ...)
  end
end
local cam = CAMINANTE({ c = 1, wx = -4007 + 30, wy = -4730.3 - 40, fps = 30, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = false })
local peor = 0
local function mide(que, d, seg)
  local m = V.MedidasFlecha()
  local h0, d0, t0 = m.hallados or 0, m.datosSuma or 0, NOW
  m.peorDatos, m.peorPelea, m.peorBusca = 0, 0, 0
  cam:Destino(d)
  while (m.hallados or 0) == h0 and NOW - t0 < seg do cam:Andar(0.1, "quieto") end
  local espera = (m.datosSuma or 0) - d0
  if espera > peor then peor = espera end
  print(format("MEDIDA ENTRAR191 %s: hallado a los %.1f s, esperando el mapa a pie %.2f s", que, NOW - t0, espera))
  REVISA((m.hallados or 0) > h0, que .. ": no halló su camino en " .. seg .. " s")
  REVISA(espera < 0.5, format("%s: %.2f s esperando el mapa a pie", que, espera))
end
PASO("al entrar con una ruta", function()
  mide("al entrar", { c = 1, wx = -7168.27, wy = -3850.27, nombre = "Dirge Hojágil" }, 15)
end)
PASO("al bajar de un barco, en otro continente", function()
  cam:Andar(10, "quieto")
  PANTALLA_DE_CARGA(0, -14300, 530)
  mide("tras el barco", { c = 0, wx = -12350, wy = 150, nombre = "Tuercespina" }, 15)
end)
PASO("tras una pantalla de carga lejos, en el mismo continente", function()
  cam:Andar(10, "quieto")
  PANTALLA_DE_CARGA(0, -5000, -1200)
  mide("lejos", { c = 0, wx = -5400, wy = -2900, nombre = "Loch Modan" }, 15)
end)
PASO("en pelea no se carga nada, y nunca dos en un cuadro", function()
  cam:Andar(10, "quieto")
  local n0 = #cargas
  CON(_G, { InCombatLockdown = function() return true end, UnitAffectingCombat = function(u) return u == "player" end }, function()
    FIRE_EVENT("PLAYER_REGEN_DISABLED")
    PANTALLA_DE_CARGA(1, 1300, -4400)
    cam:Destino({ c = 1, wx = -400, wy = -2600, nombre = "El Cruce" })
    cam:Andar(5, "quieto")
  end)
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  REVISA(#cargas == n0 and enPelea == 0, format("en pelea cargó %d", #cargas - n0))
  print(format("MEDIDA CARGAS %d, dos en el mismo cuadro %d, la peor %.1f ms", #cargas, juntas, V.BuscadorMedidas().peorCarga or 0))
  REVISA(juntas == 0, juntas .. " veces cargó dos franjas en un cuadro")
end)
PRUEBA_FIN("1.9.1 entrar")
