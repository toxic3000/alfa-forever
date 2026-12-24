-- banco: BANCO_FIEL=1
-- 1.8.4 (momentos, 3): en la primera pantalla de carga de cada sesión, Núcleo recogía TODA la basura de Lua de un jalón
-- (collectgarbage("collect"): ~130 ms con la memoria de Alfa) para anotar la base limpia de memoria (memL). Era el
-- PLAYER_ENTERING_WORLD de 157 ms de tu juego. Ahora la recogida se hace en trocitos, un cuadro cada vez, y la base se anota al acabar.
--   KPI: PLAYER_ENTERING_WORLD de la primera pantalla de carga, de 128 a 5 ms (PC x2); la base limpia se anota igual.
PRUEBA_AREA("1.8.4 basura por partes")
BANCO_MOMENTOS = true
dofile("tools/banco/lento.lua")
JUGADOR_TOXIC()
LENTO.Instalar()
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local Me = N.Medidas
local pelea = false
local icl = InCombatLockdown
InCombatLockdown = function() return pelea end
-- (1.9.1: se cuentan los trocitos de verdad, no los cuadros que quedaban después de la pantalla de carga: según en qué
-- punto venía el ciclo, quedaban 2 o 3, y la prueba fallaba a veces sin que Alfa cambiara)
local trocitos, jalones = 0, 0
local recoger = collectgarbage
collectgarbage = function(que, ...)
  if que == "step" then trocitos = trocitos + 1 elseif que == nil or que == "collect" then jalones = jalones + 1 end
  return recoger(que, ...)
end
local function sesion() local l = Me.Entradas() return l[#l] end

PASO("la primera pantalla de carga: el evento no pasa de 25 ms", function()
  REVISA(Me and Me.Entradas and sesion(), "no hay sesión de medidas")
  REVISA(sesion().memL == nil, "la base limpia ya estaba anotada")
  LENTO.Reiniciar()
  LENTO.Etiquetar("pantalla de carga")
  trocitos, jalones = 0, 0
  PANTALLA_DE_CARGA(0, -3809, -829)
  CUADROS_JUEGO(1 / 30, 60)
  local pew = LENTO.PeorEvento.PLAYER_ENTERING_WORLD or 0
  print(string.format("PLAYER_ENTERING_WORLD: %.0f ms (x%g)", pew, LENTO.factor))
  REVISA(pew <= 25, string.format("PLAYER_ENTERING_WORLD costó %.0f ms en una PC x%g (debía ser menos de 25)", pew, LENTO.factor))
end)

PASO("la basura se recoge en trocitos y al acabar queda anotada la base limpia", function()
  local cuadros = 0
  while sesion().memL == nil and cuadros < 6000 do
    CUADROS_JUEGO(1 / 60, 60)
    cuadros = cuadros + 1
  end
  local peor = LENTO.Peor(0)
  print(string.format("%d trocitos; la base limpia salió a los %d cuadros; el cuadro más largo de todos, %.0f ms", trocitos, cuadros, peor))
  REVISA(sesion().memL ~= nil, "la base limpia nunca se anotó (" .. cuadros .. " cuadros)")
  REVISA(jalones == 0 and trocitos >= 3, string.format("se recogió de un jalón (%d trocitos, %d jalones)", trocitos, jalones))
end)

PASO("en pelea no se trabaja: espera a que termine", function()
  local errores = #ERRORS
  sesion().memL = nil
  PANTALLA_DE_CARGA(0, -3809, -829) -- (la base ya estaba anotada una vez: esta no vuelve a recoger)
  FIRE_EVENT("PLAYER_REGEN_DISABLED") pelea = true
  LENTO.Reiniciar()
  CUADROS_JUEGO(3, 60)
  local peor = LENTO.Peor(0)
  REVISA(peor <= 45, string.format("en pelea un cuadro costó %.0f ms", peor))
  FIRE_EVENT("PLAYER_REGEN_ENABLED") pelea = false
  CUADROS_JUEGO(2, 60)
  REVISA(#ERRORS == errores, "errores: " .. (#ERRORS - errores) .. " " .. tostring(ERRORS[#ERRORS]))
end)
InCombatLockdown = icl
collectgarbage = recoger
PRUEBA_FIN()
