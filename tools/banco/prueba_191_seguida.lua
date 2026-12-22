-- banco: BANCO_FIEL=1
-- banco: BANCO_ESCALA=1
-- Prueba de la 1.9.1 (15): entregar (o soltar) la misión que sigues ya no para el juego.
--
-- En el juego de Toxic (1.9.0): 53 ms en un cuadro, «temporizador Seguida.lua:161», 43 de ellos suyos: volver a tu guía carga
-- su paquete, arma sus pasos, la evalúa dos veces, mueve la flecha y repinta el recuadro, todo a la vez. El banco, con la
-- PC lenta (x2), da lo mismo: 54 ms. Ahora cada cosa va en su cuadro.
PRUEBA_AREA("1.9.1 seguida")
dofile("tools/banco/lento.lua")
dofile("tools/banco/ruta170.lua")
local T = R170
local PRINCESA, HIERBAS = 642, 204
T.metas[PRINCESA] = { { "Piedra de la princesa", 2, 12, "item" } }
T.metas[HIERBAS] = { { "Hierba de la selva", 2, 7, "item" } }
local N = T.Entrar()
local G, Ru = T.Ru.Guia, T.Ru
Ru.Rastreador.Mostrar()
T.Correr()
local MIA = "mis-rutas/mision"
local TOPE = 16 * LENTO.factor -- (16 ms es un cuadro a 60: lo que se nota en una PC normal)
local function id() local a = G.Actual() return a and a.id end
local guia = id()
RELOJ_FIEL() LENTO.Instalar()

-- Entregarla como el juego: los tres eventos en el mismo cuadro, y el registro leído otra vez.
local function entregar(q)
  T.log[q], T.hechas[q] = nil, true
  FIRE_EVENT("QUEST_TURNED_IN", q, 100, 0)
  FIRE_EVENT("QUEST_REMOVED", q)
  FIRE_EVENT("QUEST_LOG_UPDATE")
end
local function medir(que, q, frio)
  local peor, por, cuadros
  for _ = 1, 3 do -- (el menor de tres: lo demás que corra en la PC no cuenta)
    T.log[q], T.hechas[q] = false, nil
    FIRE_EVENT("QUEST_LOG_UPDATE") RUN_TIMERS(3)
    AlfaRuta.LlevameMision(q) RUN_TIMERS(3)
    REVISA(id() == MIA, "la escena no quedó siguiendo la misión: " .. tostring(id()))
    if frio then Ru.GuiaP.guias[guia].pasos = nil end
    CUADROS_JUEGO(0.5, 60) LENTO.Reiniciar()
    entregar(q)
    cuadros = nil
    for i = 1, 120 do
      CUADRO_JUEGO(1 / 60)
      if not cuadros and id() == guia then cuadros = i end
    end
    local d, p = LENTO.Peor()
    if not peor or d < peor then peor, por = d, p end
  end
  print(string.format("MEDIDA 15: %s, el cuadro más largo %.0f ms (x%d), de vuelta en tu guía a los %s cuadros: %s", que, peor, LENTO.factor, tostring(cuadros), tostring(por)))
  REVISA(cuadros and cuadros <= 30, que .. ": tu guía tardó en volver: " .. tostring(cuadros) .. " cuadros")
  REVISA(peor <= TOPE, string.format("%s: un cuadro de %.0f ms (tope %d)", que, peor, TOPE))
  local t = N.Viaje.DestinoActual()
  REVISA(t and G.EsMiDestino(t), "la flecha no volvió a tu guía")
  REVISA(not Ru.Personaje().seguida, "sigue apuntada como seguida")
  REVISA(Ru.GuiaP.flechaLuego == nil, "la flecha se quedó esperando")
end

PASO("entregas la misión que sigues: vuelves a tu guía sin un tirón", function() medir("su guía ya leída", PRINCESA) end)
PASO("lo mismo con tu guía sin leer (tras /reload)", function() medir("su guía sin leer", HIERBAS, true) end)
PASO("si en ese instante eliges otra, gana la tuya", function()
  T.log[PRINCESA], T.hechas[PRINCESA], T.log[HIERBAS], T.hechas[HIERBAS] = false, nil, false, nil
  FIRE_EVENT("QUEST_LOG_UPDATE") RUN_TIMERS(3)
  AlfaRuta.LlevameMision(HIERBAS) RUN_TIMERS(3)
  Ru.GuiaP.guias[guia].pasos = nil
  entregar(HIERBAS)
  CUADROS_JUEGO(0.06, 60)
  AlfaRuta.LlevameMision(PRINCESA)
  CUADROS_JUEGO(2, 60)
  REVISA(id() == MIA and Ru.Seguida.Actual() == PRINCESA, "la que elegiste se perdió: " .. tostring(id()) .. " " .. tostring(Ru.Seguida.Actual()))
end)
PRUEBA_FIN()
