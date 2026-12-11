-- banco: BANCO_FIEL=1
-- Analisis de la 1.7.0 (no es una prueba): entregas una mision de «Tu ruta» o de tu guia y que dice el recuadro
-- despues, segun lo que tarde el juego en ponerla entre las completadas.
PRUEBA_AREA("1.7.0 analisis de la entrega")
dofile("tools/banco/ruta170.lua")
local T = R170
T.Poner({ { 322, true }, { 187, true }, { 79363, true }, 1275, 204, 657, 691 })
local N = T.Entrar()
local Ru = T.Ru
local H, Vt, G, Rs = AlfaRuta.Hacer, Ru.Vuelta, Ru.Guia, Ru.Rastreador
local function estado(que)
  Rs.Pintar() RUN_TIMERS(2)
  local r = H.Ruta()
  local g = G.Actual()
  io.write(("%-58s guia=%s ruta=%s\n"):format(que, tostring(g and g.id), r and (r.i .. "/" .. r.total) or "-"))
  local v = G.Paso and G.Paso() or nil
  for i, fila in ipairs(Rs.FilasMeta()) do
    if fila:IsShown() and fila.alfaMeta then
      local m = fila.alfaMeta
      print(("      fila %d: %s q=%s estado=%s «%s»"):format(i, tostring(m.t), tostring(m.quest), tostring(m.status), tostring(fila.Texto:GetText())))
    end
  end
end
PASO("armar", function()
  Vt.Empezar() T.Correr()
  estado("armada")
end)
for _, caso in ipairs({ { 187, "normal", nil }, { 322, "el juego tarda en marcarla", { tarde = 4 } }, { 79363, "el juego nunca la marca", { sinMarca = true } } }) do
  PASO(caso[2], function()
    T.Entregar(caso[1], caso[3])
    T.Correr()
    estado("entregada " .. caso[1] .. " (" .. caso[2] .. ")")
    TIEMPO(5) T.Correr()
    estado("   5 s despues")
  end)
end
-- La guia de subir: una mision que esta en ella, entregada, con el juego lento en marcarla.
local function metasDe(q)
  local out = {}
  local a = G.Actual()
  for i, paso in ipairs(a.pasos) do
    for j, o in ipairs(paso.objetivos) do
      if o.mision == q then
        local v = G.Vista(i)
        out[#out + 1] = ("%d:%s=%s"):format(i, o.tipo, tostring(v and v.goals and v.goals[j] and v.goals[j].status or v and v.metas and v.metas[j] and v.metas[j].estado))
      end
    end
  end
  return table.concat(out, "  ")
end
PASO("la guia de subir", function()
  G.Abrir("a/humano/4") T.Correr()
  print("guia: " .. tostring(G.Actual() and G.Actual().id) .. " pasos " .. #G.Actual().pasos)
  for _, q in ipairs({ 657, 691, 642, 1275, 204 }) do print("   " .. q .. "  " .. metasDe(q)) end
end)
for _, caso in ipairs({ { 691, "normal", nil }, { 657, "tarda", { tarde = 4 } }, { 642, "nunca la marca", { sinMarca = true } } }) do
  PASO("subir: " .. caso[2], function()
    local q = caso[1]
    if T.log[q] == nil then T.Tomar(q, true) else T.Terminar(q) end
    print(("%d lista:        %s"):format(q, metasDe(q)))
    T.log[q] = nil
    if not caso[3] then T.hechas[q] = true end
    FIRE_EVENT("QUEST_TURNED_IN", q, 100, 0)
    FIRE_EVENT("QUEST_REMOVED", q)
    FIRE_EVENT("QUEST_LOG_UPDATE")
    RUN_TIMERS(1)
    print(("%d entregada:    %s"):format(q, metasDe(q)))
    if caso[3] and caso[3].tarde then T.hechas[q] = true end
    TIEMPO(5) RUN_TIMERS(3)
    print(("%d 5 s despues:  %s"):format(q, metasDe(q)))
    FIRE_EVENT("QUEST_LOG_UPDATE") RUN_TIMERS(3)
    print(("%d otro aviso:   %s"):format(q, metasDe(q)))
  end)
end
PRUEBA_FIN()
