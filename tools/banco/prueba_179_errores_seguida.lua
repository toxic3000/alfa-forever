-- banco: BANCO_RECARGA=2
-- Prueba de la 1.7.9 (errores, mejoras 4 y 5): la misión que eliges (src/Alfa_Rutas/Seguida.lua).
--
--   4: Se.Seguir prendía una bandera, llamaba al motor de guías sin protección y la apagaba después: si algo
--      tronaba en medio, la bandera se quedaba prendida y la misión ya no se soltaba ni cambiaba hasta /reload.
--   5: 5 s después de entrar se preguntaba si sigues en la misión y se soltaba si el juego decía que no; las
--      entradas de Toxic tardan hasta 10 s, y el registro de misiones puede no haber llegado. Vuelta 2: el
--      registro llega 8 s tarde: la misión elegida sigue.
PRUEBA_AREA("1.7.9 errores: la misión elegida")
dofile("tools/banco/ruta170.lua")
local T = R170
local GUERRA, HIERBAS = 303, 204
T.metas[HIERBAS] = { { "Hierba de la selva", 2, 7, "item" }, { "Tallo verde", 0, 1, "item" } }
local VUELTA = tonumber(rawget(_G, "BANCO_FASE_RECARGA")) or 1

if VUELTA == 2 then
  -- El registro de misiones todavía no llega al entrar (entrada lenta).
  local log, orden = T.log, T.orden
  T.log, T.orden = {}, {}
  local N = T.Entrar()
  local Se = T.Ru.Seguida
  PASO("vuelta 2: con el registro tarde, la misión elegida no se suelta", function()
    RUN_TIMERS(6)
    REVISA(Se.Actual() == HIERBAS, "con el registro vacío al entrar se soltó la misión que seguías: " .. tostring(Se.Actual()))
    -- llega el registro (a los 8 s)
    T.log, T.orden = log, orden
    FIRE_EVENT("QUEST_LOG_UPDATE")
    RUN_TIMERS(4) T.Correr()
    REVISA(Se.Actual() == HIERBAS, "cuando llegó el registro, la misión que seguías ya no está: " .. tostring(Se.Actual()))
    local a = T.Ru.Guia.Actual()
    REVISA(a and a.id == "mis-rutas/mision", "el recuadro ya no sigue la misión elegida: " .. tostring(a and a.id))
  end)
  PASO("vuelta 2: si la entregaste desde otro lado, sí se suelta", function()
    T.log[HIERBAS] = nil
    FIRE_EVENT("QUEST_REMOVED", HIERBAS)
    RUN_TIMERS(3) T.Correr()
    REVISA(Se.Actual() == nil, "fuera de tu registro, la misión sigue elegida")
  end)
  PRUEBA_FIN("1.7.9 la misión elegida (vuelta 2)")
  return
end

local N = T.Entrar()
local Se = T.Ru.Seguida
T.Correr()

PASO("4: un error al elegir una misión no deja el seguimiento pegado", function()
  local ok, por = AlfaRuta.LlevameMision(GUERRA) RUN_TIMERS(3)
  REVISA(Se.Actual() == GUERRA, "no se pudo elegir la primera misión: " .. tostring(ok) .. " " .. tostring(por))
  local Gs = T.Ru.Guias
  local abrir = Gs.Abrir
  Gs.Abrir = function() error("falla de prueba en Guias.Abrir") end
  local bien = pcall(Se.Seguir, HIERBAS)
  Gs.Abrir = abrir
  RUN_TIMERS(2)
  REVISA(bien, "el error del motor de guías se salió de Se.Seguir")
  -- la de antes se puede soltar...
  local dejo = Se.Dejar()
  RUN_TIMERS(2)
  REVISA(dejo and Se.Actual() == nil, "tras el error, la misión ya no se suelta (Se.Dejar no hizo nada)")
  -- ...y elegir otra funciona
  local ok2 = Se.Seguir(HIERBAS) RUN_TIMERS(3)
  REVISA(ok2 and Se.Actual() == HIERBAS, "tras el error, ya no se puede elegir otra misión")
end)

PASO("4: un error al soltarla tampoco la deja pegada", function()
  local Gu = T.Ru.Guia
  local cerrar = Gu.CerrarPestana
  Gu.CerrarPestana = function() error("falla de prueba en CerrarPestana") end
  local bien = pcall(Se.Dejar)
  Gu.CerrarPestana = cerrar
  RUN_TIMERS(2)
  REVISA(bien, "el error del motor de guías se salió de Se.Dejar")
  local ok = Se.Seguir(HIERBAS) RUN_TIMERS(3)
  REVISA(ok and Se.Actual() == HIERBAS, "tras un error al soltarla, ya no se puede volver a elegir")
  T.Correr()
end)

PRUEBA_FIN("1.7.9 la misión elegida (vuelta 1)")
