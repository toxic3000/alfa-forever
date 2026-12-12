-- Prueba de la 1.7.1 (P3): los dos contadores que no cuadraban en el juego de Toxic (10 y 11/12).
--
-- H7. La ficha de su personaje decía 0 de oro y ningún oficio; Bolsas, 22 s antes, había anotado 32 de oro, y
--     Comercio, sus 5 oficios. Lo último que escribió la ficha fue al salir (PLAYER_LOGOUT): ahí el juego ya no da
--     tu dinero ni tus habilidades, y la ficha guardaba esos ceros encima de lo leído jugando.
-- H6. Oficios y oro no tenía ni una visita contada en cuatro sesiones, y no había cómo saber si el contador fallaba o
--     si no las abrió. Ahora la cuenta dice también cuántas veces entraste y cuántas abriste la ventana.
--   1. jugando: la ficha lee tu oro y tus oficios (también con la lista de habilidades plegada)
--   2. al salir, con el juego ya en ceros, se queda lo último leído y «Tus personajes» no te deja en 0
--   3. un personaje que nunca se leyó no se inventa al salir
--   4. la cuenta de uso vive desde que entras, aunque no abras nada
--   5. «La última vez…» (UltimaVez.lua) tenía el mismo riesgo con tus misiones listas
PRUEBA_AREA("1.7.1 contadores")

local ORO = 320736 -- (el de Toxic: 32 de oro, 7 de plata, 36 de cobre)
local OFICIOS = { [185] = { "Cocina", 225, 225 }, [186] = { "Minería", 142, 150 }, [164] = { "Herrería", 53, 75 }, [356] = { "Pesca", 225, 225 },
  [129] = { "Primeros auxilios", 225, 225 } }
local dinero, conOficios, plegada = ORO, true, false
GetMoney = function() return dinero end
C_SkillInfo = C_SkillInfo or {}
C_SkillInfo.GetNumSkillLines = function() return (conOficios and not plegada) and 5 or 0 end
local orden = { 185, 186, 164, 356, 129 }
C_SkillInfo.GetSkillLineInfo = function(i)
  local l = orden[i]
  local o = l and OFICIOS[l]
  return o and { skillID = l, skillName = o[1], rank = o[2], maxRank = o[3], isHeader = false } or nil
end
C_SkillInfo.GetSkillLineInfoByID = function(l)
  local o = conOficios and OFICIOS[l]
  return o and { skillID = l, skillName = o[1], rank = o[2], maxRank = o[3] } or nil
end
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Fi = NS_OF("Alfa_Inicio").Ficha
local format = string.format

local function mia()
  for _, p in pairs(N.Datos("inicio").ficha or {}) do if type(p) == "table" then return p end end
end

PASO("1. jugando, la ficha lee tu oro y tus oficios", function()
  Fi.Anotar()
  local p = mia()
  if not REVISA(p, "la ficha no anotó a tu personaje") then return end
  REVISA(p.oro == ORO, format("jugando, la ficha dice %s de oro y el juego %d", tostring(p.oro), ORO))
  REVISA(#(p.oficios or {}) == 5, format("jugando, la ficha tiene %d oficios y tienes 5", #(p.oficios or {})))
  -- Con la lista de habilidades plegada en la ventana del juego, los oficios siguen siendo tuyos.
  plegada = true
  REVISA(#Fi.Oficios() == 5, format("con la lista de habilidades plegada, la ficha ve %d de tus 5 oficios", #Fi.Oficios()))
  plegada = false
end)

PASO("2. al salir, el juego ya da ceros: se queda lo leído jugando", function()
  local p = mia()
  if not p then return end
  local visto = p.visto
  NOW = NOW + 600
  dinero, conOficios = 0, false
  FIRE_EVENT("PLAYER_LOGOUT")
  p = mia()
  REVISA(p.oro == ORO, format("al salir, tu ficha se guardó con %s de oro (tenías %d)", tostring(p.oro), ORO))
  REVISA(#(p.oficios or {}) == 5, format("al salir, tu ficha se guardó con %d oficios (tienes 5)", #(p.oficios or {})))
  REVISA((p.visto or 0) >= (visto or 0), "al salir no se anotó cuándo te vio")
  dinero, conOficios = ORO, true
  local l = Fi.Personajes()
  REVISA(l[1] and l[1].oro == ORO, "«Tus personajes» no dice tu oro tras salir: " .. tostring(l[1] and l[1].oro))
end)

PASO("3. un personaje sin leer no se inventa al salir", function()
  N.Datos("inicio").ficha = {}
  dinero, conOficios = 0, false
  FIRE_EVENT("PLAYER_LOGOUT")
  REVISA(mia() == nil, "al salir se guardó un personaje con ceros: " .. tostring(mia() and mia().oro))
  dinero, conOficios = ORO, true
  Fi.Anotar()
  REVISA(mia() and mia().oro == ORO, "al volver a jugar la ficha no se repuso")
end)

PASO("4. la cuenta de uso vive desde que entras, sin abrir nada", function()
  local u = N.Datos("nucleo").uso
  if not REVISA(type(u) == "table", "entraste y no hay cuenta de uso: un cero no dice si no la abriste o si no contó") then return end
  REVISA((u.entradas or 0) == 1, "no se contó tu entrada: " .. tostring(u.entradas))
  REVISA((u.aperturas or 0) == 0, "se contó una apertura que no hubo")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, true) -- (un /reload)
  REVISA((u.entradas or 0) == 1, "un /reload contó como otra entrada: " .. tostring(u.entradas))
  N.Emitir("SHOW_OPTIONS", "oficios") RUN_TIMERS(3)
  REVISA(u.aperturas == 1 and (N.Uso.Pagina("oficios").n or 0) == 1, "abrir Mis oficios no se contó")
end)

PASO("5. «La última vez…»: tus misiones listas, las de antes de salir (el registro al salir ya viene vacío)", function()
  local U, Q = N.UltimaVez, C_QuestLog
  local antes = { Q.GetNumQuestLogEntries, Q.GetInfo, Q.ReadyForTurnIn }
  local vacio = false
  Q.GetNumQuestLogEntries = function() return vacio and 0 or 3 end
  Q.GetInfo = function(i) return { questID = 900 + i, title = "m" .. i, isHeader = false } end
  Q.ReadyForTurnIn = function(q) return q ~= 903 end -- (dos de tres, listas)
  FIRE_EVENT("QUEST_LOG_UPDATE") RUN_TIMERS(5)
  vacio = true
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  FIRE_EVENT("PLAYER_LOGOUT")
  local d = N.DatosPersonaje("ultimaVez")
  REVISA(d.listas == 2, format("al salir se guardaron %s misiones listas (tenías 2)", tostring(d.listas)))
  -- Y sin misiones de verdad, cero.
  FIRE_EVENT("QUEST_LOG_UPDATE") RUN_TIMERS(5)
  FIRE_EVENT("PLAYER_LOGOUT")
  REVISA(d.listas == 0, "sin misiones en el registro quedaron " .. tostring(d.listas) .. " listas")
  Q.GetNumQuestLogEntries, Q.GetInfo, Q.ReadyForTurnIn = antes[1], antes[2], antes[3]
end)

PASO("el ratón sigue siendo del jugador", function()
  if N.Ventana and N.Ventana.frame then N.Ventana.frame:Hide() end
  TIEMPO(5) RATON_LIMPIO("al final")
end)

PRUEBA_FIN()
