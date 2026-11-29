-- Prueba de la 1.4.3: optimización (la vista de cada paso, una sola vez por cuadro).
--
-- Qué se mide: Engine.GetStepView arma la vista de un paso desde cero (todas
-- sus metas, sus textos, sus grupos) cada vez que alguien la pide. La ventana
-- de guía, el rastreador, la flecha, los botones de misión, las bolsas y Rutas
-- la piden una y otra vez en el mismo cuadro: en el banco, al entrar, 58 vistas
-- para 6 pasos distintos, y en un minuto de juego 303 para 121. Desde la 1.4.3
-- la vista se comparte mientras nada pudo cambiarla (el mismo cuadro, la misma
-- guía y evaluación, sin eventos ni mensajes ni cambios de la guía de por
-- medio: tools/parches.py, bloque «1.4.3 (optimización)»).
--
-- Con el código de antes falla el primer paso: dos lecturas seguidas del mismo
-- paso daban dos tablas distintas (y Engine.GetMemoVistas no existía).
--
-- Topes (si se pasan, falla): vistas armadas al entrar y en un minuto de juego.
-- Números de antes/después: docs/notas-1.4.3/opt.md.
-- 1.5.0 (oleada 3, D): esta escena prueba el motor de Polestar, que ya no viaja en Alfa.
-- Sin él no hay nada que probar aquí; lo de Alfa lo cubre la escena que dice RETIRADO.
if not CON_MOTOR() then
  RETIRADO("Engine.GetStepView compartida (parche de optimización del motor)", "prueba_150_motor_guias.lua (el costo de AlfaGuia por cuadro)")
  PRUEBA_FIN("1.5.0: Engine.GetStepView compartida (parche de optimización del motor)")
  return
end
PRUEBA_AREA("1.4.3 optimización")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local E = A.Engine

local TOPE_ENTRAR = 30   -- vistas armadas al entrar (hoy ~22; antes, una por llamada: 58)
local TOPE_MINUTO = 160  -- vistas armadas en un minuto de juego (hoy ~122; antes 303)

local function memo()
  if type(E.GetMemoVistas) ~= "function" then return nil end
  return E.GetMemoVistas()
end

-- Un minuto de juego: cada segundo, el diario y las bolsas cambian y corren los relojes.
local function minuto()
  for _ = 1, 60 do
    NOW = NOW + 1
    FIRE_EVENT("QUEST_LOG_UPDATE")
    FIRE_EVENT("BAG_UPDATE_DELAYED")
    RUN_TIMERS(1)
  end
end

PASO("al entrar, cada paso se arma una vez y se comparte", function()
  local hits, armadas = memo()
  REVISA(hits ~= nil, "Engine.GetMemoVistas no existe: la vista de cada paso se sigue armando en cada llamada")
  local i = E.GetStepIndex and E.GetStepIndex()
  REVISA(i ~= nil, "el banco no entró con una guía puesta (no hay paso que mirar)")
  if not i then return end
  local v1, v2 = E.GetStepView(i), E.GetStepView(i)
  REVISA(v1 ~= nil and v1 == v2, "dos lecturas seguidas del mismo paso en el mismo cuadro armaron dos vistas")
  print(("VISTAS al entrar: %s armadas, %s compartidas (tope %d)"):format(tostring(armadas), tostring(hits), TOPE_ENTRAR))
  REVISA((armadas or 999) <= TOPE_ENTRAR, ("al entrar se armaron %s vistas de pasos (tope %d)"):format(tostring(armadas), TOPE_ENTRAR))
end)

PASO("nunca una vista vieja: otro cuadro, un evento, un mensaje, una marca", function()
  local i = E.GetStepIndex and E.GetStepIndex()
  if not i then return end
  local v = E.GetStepView(i)
  NOW = NOW + 0.016
  REVISA(E.GetStepView(i) ~= v, "otro cuadro leyó la vista del cuadro anterior")
  v = E.GetStepView(i)
  FIRE_EVENT("QUEST_LOG_UPDATE")
  REVISA(E.GetStepView(i) ~= v, "tras un cambio del diario, la vista era la de antes")
  v = E.GetStepView(i)
  A.Fire("ALFA_PRUEBA_OPT")
  REVISA(E.GetStepView(i) ~= v, "tras un mensaje del motor, la vista era la de antes")
  -- Marcar una meta a mano (ToggleGoal) en el mismo cuadro: la vista lo dice ya.
  v = E.GetStepView(i)
  local g
  for k, gv in ipairs(v.goals or {}) do
    if gv.tickable and gv.status ~= "done" and not gv.ticked then g = k break end
  end
  if g then
    local ok = E.ToggleGoal(i, g)
    local w = E.GetStepView(i)
    if ok and w and w.index == i then
      REVISA(w ~= v and w.goals[g] and w.goals[g].ticked, "marqué una meta y la vista del mismo cuadro no la mostraba marcada")
    end
    E.ToggleGoal(i, g) -- y se desmarca, como estaba
    local x = E.GetStepView(i)
    if x and x.index == i and x.goals[g] then
      REVISA(not x.goals[g].ticked, "desmarqué la meta y la vista seguía marcada")
    end
  else
    print("NOTA: el paso no tiene una meta que marcar a mano; esa parte no se probó")
  end
  -- Apagada (pruebas), cada lectura arma la suya otra vez.
  E.MemoVistas(false)
  REVISA(E.GetStepView(i) ~= E.GetStepView(i), "con la memoria apagada, dos lecturas dieron la misma tabla")
  E.MemoVistas(true)
end)

PASO("un minuto de juego: menos vistas, menos trabajo y menos basura", function()
  local i = E.GetStepIndex and E.GetStepIndex()
  if not i then return end
  -- Sin memoria (como antes): cuántas vistas pidieron y lo que costó.
  local orig, pedidas = E.GetStepView, 0
  E.MemoVistas(false)
  E.GetStepView = function(...) pedidas = pedidas + 1 return orig(...) end
  collectgarbage("collect"); collectgarbage("stop")
  local m0, t0 = collectgarbage("count"), os.clock()
  minuto()
  local msAntes, kbAntes = (os.clock() - t0) * 1000, collectgarbage("count") - m0
  E.GetStepView = orig
  -- Con memoria (1.4.3).
  E.MemoVistas(true)
  local h0, a0 = memo()
  collectgarbage("restart"); collectgarbage("collect"); collectgarbage("stop")
  m0, t0 = collectgarbage("count"), os.clock()
  minuto()
  local msAhora, kbAhora = (os.clock() - t0) * 1000, collectgarbage("count") - m0
  collectgarbage("restart")
  local h1, a1 = memo()
  local armadas, compartidas = a1 - a0, h1 - h0
  print(("VISTAS en 1 min: antes %d armadas; ahora %d armadas y %d compartidas (tope %d)"):format(pedidas, armadas, compartidas, TOPE_MINUTO))
  print(("MINUTO DE JUEGO: antes %.1f ms y %.0f KB de basura; ahora %.1f ms y %.0f KB"):format(msAntes, kbAntes, msAhora, kbAhora))
  REVISA(armadas <= TOPE_MINUTO, ("en un minuto se armaron %d vistas de pasos (tope %d)"):format(armadas, TOPE_MINUTO))
  REVISA(armadas < pedidas, "la memoria no ahorró ninguna vista en un minuto de juego")
end)

PASO("en combate tampoco se arma de más", function()
  local i = E.GetStepIndex and E.GetStepIndex()
  if not i then return end
  local _, a0 = memo()
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  for _ = 1, 30 do
    FIRE_EVENT("UNIT_HEALTH", "target"); FIRE_EVENT("UNIT_AURA", "player")
    for _ = 1, 3 do E.GetStepView(i) end -- tres lectores en el mismo cuadro
    NOW = NOW + 0.1
  end
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  local _, a1 = memo()
  print(("COMBATE: %d vistas armadas en 30 cuadros con tres lectores cada uno"):format(a1 - a0))
  REVISA(a1 - a0 <= 60, ("en combate se armaron %d vistas (tope 60, antes 90)"):format(a1 - a0))
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
