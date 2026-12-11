-- banco: BANCO_FIEL=1
-- banco: BANCO_RECARGA=2
-- Prueba de la 1.5.9 (equipo hacer): «¿Qué quieres hacer?», la ruta de principio a fin.
--
--   vuelta 1  marcas Entregar lo listo, Mandados y Hacer oro; sale UNA ruta; a medio camino tomas y
--             terminas misiones (no se meten), mueres, cambias de zona, entregas fuera de orden y /reload
--             (1.7.0: de entrada vienen marcadas Entregar y Misiones cerca; sin «cerca», lo que tomas se ofrece)
--   vuelta 2  la ruta sigue donde iba; abandonas una misión, vendes, saltas una parada y acabas:
--             un solo mensaje y la flecha vuelve a la guía de antes. Luego otra, que dejas con Terminar.
PRUEBA_AREA("1.5.9 tu ruta")
local VUELTA = tonumber(rawget(_G, "BANCO_FASE_RECARGA")) or 1
JUGADOR_TOXIC()
local LOG, ORDEN, HECHA = {}, { 187, 6612, 323, 1199, 1275, 303, 204 }, {}
for _, q in ipairs(ORDEN) do LOG[q] = q == 187 or q == 6612 or q == 323 end
if VUELTA == 2 then LOG[323], HECHA[323], LOG[1199], LOG[293] = nil, true, true, false ORDEN[#ORDEN + 1] = 293 end
local QL = C_QuestLog
local function vivas() local out = {} for _, q in ipairs(ORDEN) do if LOG[q] ~= nil then out[#out + 1] = q end end return out end
QL.IsOnQuest = function(q) return LOG[q] ~= nil end
QL.ReadyForTurnIn = function(q) return LOG[q] == true end
QL.IsComplete = function(q) return LOG[q] == true end
QL.IsFailed = function() return false end
QL.GetQuestObjectives = function(q)
  if LOG[q] == nil then return {} end
  return { { text = "Algo: " .. (LOG[q] and "5/5" or "1/5"), type = "monster", finished = LOG[q], numFulfilled = LOG[q] and 5 or 1, numRequired = 5 } }
end
QL.GetNumQuestLogEntries = function() return #vivas(), #vivas() end
QL.GetLogIndexForQuestID = function(q) for i, x in ipairs(vivas()) do if x == q then return i end end return nil end
QL.IsQuestFlaggedCompleted = function(q) return HECHA[q] == true end
QL.GetTitleForQuestID = function(q) return LOG[q] ~= nil and ("Misión " .. q) or nil end
QL.GetQuestDifficultyLevel = function() return 35 end
QL.GetInfo = function(i) local q = vivas()[i] return q and { questID = q, title = "Misión " .. q, isHeader = false, isHidden = false, level = 35 } or nil end
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
if N.Entrando then N.Entrando = function() return false end end
FIEL_POSICION_MAPA(1437, 0.10, 0.58) -- Menethil
FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
FIRE_EVENT("QUEST_LOG_UPDATE")
RUN_TIMERS(3)
AlfaDatos.Cargar()
CanMerchantRepair = function() return true end

local Ru = NS_OF("Alfa_Rutas")
local H, Vt, G = AlfaRuta.Hacer, Ru.Vuelta, Ru.Guia
if not REVISA(H, "no existe AlfaRuta.Hacer") then return PRUEBA_FIN() end
local MIA = "mis-rutas/hacer"
local marco
local function correr()
  local quieto = 0
  for _ = 1, 4000 do
    RUN_TIMERS(1)
    if Ru.Tareas.Alguna() then quieto = 0 else quieto = quieto + 1 end
    if quieto > 5 then break end
    if not marco then
      for _, f in ipairs(ALL_FRAMES()) do
        local fn = rawget(f, "_scripts") and f._scripts.OnUpdate
        if fn and (debug.getinfo(fn, "S").source or ""):find("Tareas.lua", 1, true) then marco = f break end
      end
    end
    if marco then FIRE(marco, "OnUpdate", 0.016) end
  end
  RUN_TIMERS(5)
end
local dichos = {}
do
  local av = K.Aviso
  K.Aviso = function(o, ...) dichos[#dichos + 1] = tostring(o and o.titulo) return av(o, ...) end
end
-- Lo que dijo de la ruta (no las novedades de otros módulos).
local function deLaRuta()
  local out = {}
  for _, t in ipairs(dichos) do if t:lower():find("ruta", 1, true) then out[#out + 1] = t end end
  return out
end
local function entrega(q)
  LOG[q], HECHA[q] = nil, true
  FIRE_EVENT("QUEST_TURNED_IN", q, 100, 0)
  FIRE_EVENT("QUEST_REMOVED", q)
  FIRE_EVENT("QUEST_LOG_UPDATE")
  RUN_TIMERS(6)
end
local function abandona(q)
  LOG[q] = nil
  FIRE_EVENT("QUEST_REMOVED", q)
  FIRE_EVENT("QUEST_LOG_UPDATE")
  RUN_TIMERS(6)
end
local function actual() local g = G.Actual() return g and g.id end
local function misiones()
  local g, out, visto = G.Actual(), {}, {}
  for _, p in ipairs(g and g.pasos or {}) do
    for _, o in ipairs(p.objetivos or {}) do
      if o.mision and not visto[o.mision] then visto[o.mision] = true out[#out + 1] = o.mision end
    end
  end
  table.sort(out)
  return table.concat(out, ",")
end
local function paradas()
  local g, out = G.Actual(), {}
  for i, p in ipairs(g and g.pasos or {}) do
    local o = p.objetivos[1]
    out[i] = tostring(o.tipo) .. (o.mision and (":" .. o.mision) or "") .. (o.mandado and (":" .. o.mandado) or "")
  end
  return table.concat(out, " ")
end
local function vende()
  FIRE_EVENT("MERCHANT_SHOW")
  RUN_TIMERS(1)
  FIRE_EVENT("MERCHANT_CLOSED")
  RUN_TIMERS(4)
end

if VUELTA == 1 then
  local antes
  PASO("las cuatro casillas, en orden, y lo lento aparte", function()
    local g = Ru.Guias.Def and Ru.Guia.Actual()
    antes = g and g.id
    print("PRUEBA: la guía de antes: " .. tostring(antes))
    REVISA(antes and antes ~= MIA, "la prueba necesita una guía abierta")
    Ru.Personaje().pruebaAntes = antes
    local o = H.Opciones()
    REVISA(#o == 4 and o[1].clave == "entregar" and o[2].clave == "cerca" and o[3].clave == "oro" and o[4].clave == "mandados", "las casillas no son esas cuatro en ese orden")
    correr()
    for _, x in ipairs(H.Opciones()) do
      print(("PRUEBA:   [%s] %s: %s (puede=%s)"):format(x.clave, x.titulo, tostring(x.texto), tostring(x.puede)))
      REVISA(x.puede or x.porque, x.clave .. " está apagada y no dice por qué")
      REVISA(x.texto ~= Ru.L["Buscando…"], x.clave .. " se quedó buscando")
    end
    local o1 = H.Oro()
    print("PRUEBA:   oro: " .. tostring(o1 and o1.titulo) .. " / " .. tostring(o1 and o1.texto))
    REVISA(H.Elegida("entregar") and H.Elegida("cerca") and not H.Elegida("oro") and not H.Elegida("mandados"), "de entrada no vienen marcadas entregar y cerca")
    H.Elegir("entregar", false)
    H.Elegir("cerca", false)
    REVISA(H.Resumen() == nil, "sin nada marcado hay resumen")
    local ok, por = H.Empezar()
    REVISA(ok == false and type(por) == "string", "sin nada marcado, Empezar no dice por qué")
  end)

  PASO("marcar y ver el resumen", function()
    H.Elegir("entregar", true)
    H.Elegir("oro", true)
    H.Elegir("mandados", true)
    REVISA(H.Elegida("entregar") and H.Elegida("oro") and not H.Elegida("cerca"), "no recuerda lo marcado")
    local r = H.Resumen()
    REVISA(r and r.estado == "pensando", "el resumen no dice que está pensando: " .. tostring(r and r.estado))
    correr()
    r = H.Resumen()
    print("PRUEBA: resumen: " .. tostring(r and r.estado) .. " | " .. tostring(r and r.titulo) .. " | " .. tostring(r and r.texto) .. " | " .. tostring(r and r.peligro))
    REVISA(r and r.estado == "lista" and r.titulo:find("^%d+ paradas, unos "), "el resumen no dice cuántas paradas y cuánto: " .. tostring(r and r.titulo))
  end)

  PASO("empezar: una sola ruta con lo marcado y nada más", function()
    REVISA(H.Empezar() == true, "Empezar no arrancó")
    correr()
    REVISA(actual() == MIA, "no sigues tu ruta: " .. tostring(actual()))
    print("PRUEBA: " .. paradas())
    REVISA(misiones() == "187,323,6612", "entraron otras misiones: " .. misiones())
    local e = H.Ruta()
    REVISA(e and e.i == 1 and e.total == #G.Actual().pasos, "no va en la primera parada: " .. tostring(e and e.i) .. " de " .. tostring(e and e.total))
    -- (1.7.0: la parada va en la cabecera del recuadro, y Saltar y Terminar en su pie; ya no hay tarjeta encima)
    local dice = Ru.Rastreador.AvanceTexto()
    REVISA(Vt.Aviso() == nil and tostring(dice):find(("Parada 1 de %d"):format(e.total), 1, true), "el rastreador no dice «Parada 1 de " .. tostring(e and e.total) .. "»: " .. tostring(dice))
    local t = N.Viaje.DestinoActual()
    REVISA(t and t.map, "la flecha no va a la primera parada")
    REVISA(paradas():find("nota:vender", 1, true), "no entró el mandado de vender y reparar")
    local ult = G.Actual().pasos[#G.Actual().pasos]
    REVISA(ult.objetivos[1].tipo == "nota" and not ult.objetivos[1].mandado, "hacer oro no es la última parada")
    REVISA(#deLaRuta() == 0, "dijo cosas al empezar: " .. table.concat(deLaRuta(), " / "))
  end)

  PASO("a medio camino nada se mete solo", function()
    local total = H.Ruta().total
    LOG[1199] = true -- una que terminas en el camino
    ORDEN[#ORDEN + 1] = 293
    LOG[293] = false -- y una que tomas
    FIRE_EVENT("QUEST_ACCEPTED", 293)
    FIRE_EVENT("QUEST_LOG_UPDATE")
    RUN_TIMERS(6)
    correr()
    REVISA(actual() == MIA and H.Ruta() and H.Ruta().total == total and misiones() == "187,323,6612", "se metió algo solo: " .. misiones())
  end)

  PASO("morir, cambiar de zona y pelear no la sueltan", function()
    local e0 = H.Ruta()
    FIRE_EVENT("PLAYER_DEAD")
    RUN_TIMERS(2)
    CON(_G, { UnitIsGhost = function() return true end, UnitIsDeadOrGhost = function() return true end }, function()
      FIRE_EVENT("PLAYER_ALIVE")
      RUN_TIMERS(4)
    end)
    FIRE_EVENT("PLAYER_UNGHOST")
    FIEL_POSICION_MAPA(1432, 0.5, 0.5) -- Loch Modan
    FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
    RUN_TIMERS(4)
    CON(_G, { InCombatLockdown = function() return true end }, function()
      FIRE_EVENT("PLAYER_REGEN_DISABLED")
      RUN_TIMERS(2)
      H.Opciones() H.Resumen() H.Listas() H.Misiones() H.Oro()
      FIRE_EVENT("PLAYER_REGEN_ENABLED")
    end)
    RUN_TIMERS(4)
    local e = H.Ruta()
    REVISA(e and e.i == e0.i and e.total == e0.total, "la ruta se movió: " .. tostring(e and e.i) .. " de " .. tostring(e and e.total))
    local t = N.Viaje.DestinoActual()
    REVISA(t and t.map, "la flecha se soltó")
  end)

  PASO("entregar fuera de orden", function()
    local e0 = H.Ruta()
    local titulo = e0.titulo
    entrega(323) -- la que no iba primero
    local e = H.Ruta()
    REVISA(e and e.total == e0.total, "cambió el total: " .. tostring(e and e.total))
    REVISA(e and (e.titulo == titulo or e.i > e0.i), "se perdió la parada en la que ibas")
    print("PRUEBA: tras entregar fuera de orden: parada " .. tostring(e and e.i) .. " de " .. tostring(e and e.total))
  end)
  PRUEBA_FIN("1.5.9 tu ruta (vuelta 1)")
  return
end

-- Vuelta 2: el /reload, a mitad de la ruta
local antes = Ru.Personaje().pruebaAntes
PASO("tras el /reload la ruta sigue", function()
  correr()
  REVISA(actual() == MIA, "tras el /reload ya no sigues tu ruta: " .. tostring(actual()))
  local e = H.Ruta()
  print("PRUEBA: tras /reload: parada " .. tostring(e and e.i) .. " de " .. tostring(e and e.total) .. " :: " .. paradas())
  REVISA(e and e.i == 2, "tras el /reload no va en la segunda parada")
  REVISA(H.Elegida("entregar") and H.Elegida("oro"), "tras el /reload olvidó lo marcado")
  REVISA(N.Viaje.DestinoActual() and N.Viaje.DestinoActual().map, "tras el /reload la flecha no va a ninguna parte")
end)

PASO("abandonar una misión quita su parada", function()
  local e0 = H.Ruta()
  abandona(6612)
  REVISA(actual() == MIA, "al abandonar una se fue toda la ruta")
  REVISA(not misiones():find("6612", 1, true), "la misión que dejaste sigue en la ruta: " .. misiones())
  local e = H.Ruta()
  REVISA(e and e.total == e0.total - 1, "no quitó su parada: " .. tostring(e and e.total))
end)

PASO("vender y reparar se marca solo; saltar; y al acabar, un solo mensaje", function()
  vende()
  local g = G.Actual()
  local marcado
  for i, p in ipairs(g.pasos) do for j, o in ipairs(p.objetivos) do if o.mandado == "vender" then marcado = G.MetaMarcada(i, j) end end end
  REVISA(marcado, "al cerrar al comerciante no marcó el mandado")
  dichos = {}
  local vueltas = 0
  while actual() == MIA and vueltas < 10 do
    vueltas = vueltas + 1
    local e = H.Ruta()
    print("PRUEBA: parada " .. tostring(e and e.i) .. " de " .. tostring(e and e.total) .. ": " .. tostring(e and e.titulo))
    if LOG[187] and vueltas == 1 then entrega(187)
    else REVISA(H.Saltar(), "no pude saltar la parada") RUN_TIMERS(6) end
  end
  RUN_TIMERS(5)
  REVISA(actual() == antes, "al acabar no volvió a tu guía: " .. tostring(actual()) .. " (era " .. tostring(antes) .. ")")
  REVISA(H.Ruta() == nil and not tostring(Ru.Rastreador.AvanceTexto(G.Avance())):find("[Pp]arada"), "el rastreador sigue en la ruta")
  local l = deLaRuta()
  REVISA(#l == 1 and l[1] == "¡Listo! Acabaste tu ruta", #l .. " mensajes al acabar: " .. table.concat(l, " / "))
  for _, t in ipairs((G.Pestanas())) do REVISA(t.id ~= MIA, "la pestaña de la ruta se quedó abierta") end
end)

PASO("otra ruta, que dejas con Terminar", function()
  LOG[1199], LOG[1275] = true, true
  FIRE_EVENT("QUEST_LOG_UPDATE")
  RUN_TIMERS(3)
  for _, k in ipairs({ "oro", "mandados" }) do H.Elegir(k, false) end
  REVISA(H.Entregar() == true, "Entregar no arrancó")
  correr()
  REVISA(actual() == MIA and misiones() == "187,1199,1275" or misiones() == "1199,1275", "la segunda ruta trae: " .. misiones())
  REVISA(H.Ruta() and H.Ruta().i == 1, "la segunda ruta no empezó limpia")
  dichos = {}
  local Rs = Ru.Rastreador
  Rs.Mostrar() Rs.Encima(true) Rs.Pintar()
  local boton = Rs.Piezas().terminar
  REVISA(boton and boton:IsVisible() and Rs.Piezas().saltar:IsVisible(), "el pie no trae Saltar y Terminar")
  boton.alClic(boton)
  Rs.Encima(false)
  RUN_TIMERS(5)
  REVISA(actual() == antes, "Terminar no volvió a tu guía: " .. tostring(actual()))
  local l = deLaRuta()
  REVISA(#l == 1, #l .. " mensajes al terminar: " .. table.concat(l, " / "))
end)

PASO("cerrar su pestaña a mano también la termina, callada", function()
  H.Entregar()
  correr()
  REVISA(actual() == MIA, "no abrió la ruta")
  dichos = {}
  for i, t in ipairs((G.Pestanas())) do if t.id == MIA then G.CerrarPestana(i) break end end
  RUN_TIMERS(5)
  REVISA(H.Ruta() == nil and #deLaRuta() == 0, "al cerrar la pestaña dijo algo o siguió")
end)

PASO("misiones cerca: lo tuyo y lo que hay por tomar, de tu nivel", function()
  FIEL_POSICION_MAPA(1445, 0.66, 0.46) -- Theramore
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  RUN_TIMERS(3)
  for _, k in ipairs({ "entregar", "oro", "mandados" }) do H.Elegir(k, false) end
  H.Elegir("cerca", true)
  H.Opciones()
  correr()
  H.Resumen()
  correr()
  local r = H.Resumen()
  print("PRUEBA: cerca: " .. tostring(r and r.estado) .. " | " .. tostring(r and r.titulo) .. " | " .. tostring(r and r.texto))
  if not REVISA(r and r.estado == "lista", "en Theramore no hay misiones cerca") then return end
  REVISA(H.Empezar() == true, "no empezó")
  correr()
  REVISA(actual() == MIA, "no sigue la ruta de cerca")
  print("PRUEBA: " .. paradas())
  local m = misiones()
  REVISA(not m:find("1199", 1, true), "metió una lista sin marcar «Entregar lo listo»: " .. m)
  H.Terminar(true)
  RUN_TIMERS(3)
end)

PASO("el ratón sigue siendo del jugador", function() RATON_LIMPIO("al final") end)
PRUEBA_FIN("1.5.9 tu ruta")
