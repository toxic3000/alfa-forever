-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.4 (6): las caídas se cuentan a la misión, y lo que ya te tumbó va al final.
--
-- Muertes.lua contaba por «guía:paso», y una tanda, una misión suelta y «Tu ruta» se vuelven a armar: su paso 1 ya es otra
-- misión. Antes: la segunda caída en la misma misión desde otra guía no se juntaba con la primera, y nada bajaba.
--   C1  la misma misión en otra guía suma; otra misión en el mismo paso no
--   C2  con 2 caídas baja al final de «Para ti», sin quitarla, y lo dice; subir de nivel o ir en grupo la devuelve
--   C3  también lo que se hace junto a un lugar donde caes
--   C4  la tanda la deja fuera si hay otras, y si entra lo dice en el riesgo
--   C5  si te tumbó otro jugador, ni la misión ni el lugar tienen la culpa
--   C6  «Otra zona» arma la tanda tranquila fuera de ahí y no cambia el peligro que elegiste; sin nada, la salida de siempre
dofile("tools/banco/ruta170.lua")
R170.nivel = 37
PRUEBA_AREA("1.9.4 caidas por mision")
local T = R170
T.Poner({ { 691, false }, { 642, false } })
local golpes -- (lo que dice el medidor del juego de tu última pelea; nil: apagado)
do
  local cvar = GetCVar
  C_DamageMeter = { IsDamageMeterAvailable = function() return true, "" end,
    GetCombatSessionFromType = function() return { combatSources = {}, maxAmount = 0, totalAmount = 0 } end,
    GetCombatSessionFromID = function() return { combatSources = {} } end,
    GetCombatSessionSourceFromType = function() return { combatSpells = golpes or {} } end,
    GetAvailableCombatSessions = function() return {} end, GetSessionDurationSeconds = function() return 30 end }
  GetCVar = function(n) if n == "damageMeterEnabled" then return "1" end return cvar(n) end
end
local N = T.Entrar()
local Ru = T.Ru
local Mu, Pt, Td, Gu = Ru.Muertes, Ru.ParaTi, Ru.Tanda, Ru.Guia
if not REVISA(Mu.DeMision and Mu.Evitar, "las caídas no se cuentan por misión") then PRUEBA_FIN() return end
local grupo = false
IsInGroup = function() return grupo end
local hoy = time()
time = function(t) if t then return os.time(t) end return hoy end
-- (el paso de la caída, solo mientras se anota: lo demás sigue leyendo la guía de verdad)
local paso
local anotar = Mu.Anotar
Mu.Anotar = function()
  if not paso then return anotar() end
  local ac, vi = Gu.Actual, Gu.PasoVivo
  Gu.Actual = function() return { id = paso[1], pasos = {} } end
  Gu.PasoVivo = function() return paso[2], { objetivos = { { mision = paso[3], estado = "abierta" } } } end
  local n = anotar()
  Gu.Actual, Gu.PasoVivo = ac, vi
  return n
end
local function en(guia, i, mision) paso = { guia, i, mision } end
local function deVerdad() paso = nil end
local function cae() TIEMPO(12) hoy = hoy + 30 FIRE_EVENT("PLAYER_DEAD") RUN_TIMERS(2) end
local function lista() return Pt.Estado() == "listo" and Td.Hecha() ~= nil end
local function calcular() N.Emitir("SHOW_OPTIONS", "parati") T.Cuadros(lista, 120, 30) return lista() end
local function limpio()
  Mu.Olvidar()
  N.DatosPersonaje("mundo").caidasSemana = nil
  NS_OF("Alfa_Mundo").Rastro.Olvidar()
  NS_OF("Alfa_Mundo").Rastro.PodarSemana()
end

PASO("C1: se cuenta a la misión, vaya en la guía que vaya", function()
  limpio()
  en("mis-rutas/hacer", 1, 691) cae()
  en("mis-rutas/hacer", 1, 642) cae()
  REVISA(Mu.DeMision(691) == 1 and Mu.DeMision(642) == 1, "mezcla misiones: " .. Mu.DeMision(691) .. " y " .. Mu.DeMision(642))
  en("a/humano/4", 80, 691) cae()
  REVISA(Mu.DeMision(691) == 2, "la misma misión en otra guía no suma: " .. Mu.DeMision(691))
  local v = Ru.Personaje().muertesPaso
  local n = 0 for _ in pairs(v) do n = n + 1 end
  REVISA(n == 2, "guarda " .. n .. " cuentas de 2 misiones")
  hoy = hoy + 8 * 86400
  REVISA(Mu.DeMision(691) == 0, "a los 8 días sigue contando")
  deVerdad()
  -- sin seguir ninguna guía no hay a qué misión contarla, pero el lugar sí cuenta: lo armado se vuelve a pensar
  local antes = Mu.Revision()
  cae()
  REVISA(Mu.Revision() > antes, "caes sin guía y la tanda no se vuelve a pensar")
end)

local victima
PASO("C2: con 2 caídas va al final de «Para ti», y vuelve", function()
  limpio()
  if not REVISA(calcular(), "no terminó") then return end
  local l = Pt.Lista("nivel")
  -- la primera a solas de esta lista
  victima = l[1]
  local n = #l
  en("mis-rutas/hacer", 1, victima.qid) cae()
  REVISA(Pt.Lista("nivel")[1].qid == victima.qid, "con una caída ya bajó")
  T.Ir(1417, 0.2, 0.7) cae() T.Ir(1417, 0.506, 0.450)
  if not REVISA(calcular(), "no terminó") then return end
  l = Pt.Lista("nivel")
  REVISA(#l == n and l[#l].qid == victima.qid and l[#l].caidas == "mision", "no va al final (o la quitó): " .. #l .. " de " .. n .. ", al final " .. l[#l].qid)
  REVISA((Ru.LineaParaTi(l[#l])):find("ya caíste ahí", 1, true), "no dice por qué bajó: " .. (Ru.LineaParaTi(l[#l])))
  grupo = true
  REVISA(Mu.Evitar(victima.qid) == nil, "en grupo sigue abajo")
  grupo = false
  REVISA(Mu.Evitar(victima.qid) == "mision", "a solas otra vez, ya no la baja")
  T.nivel = 38
  FIRE_EVENT("PLAYER_LEVEL_UP", 38)
  REVISA(Mu.Evitar(victima.qid) == nil, "subiste de nivel y sigue abajo")
  T.nivel = 37
  deVerdad()
end)

PASO("C3: junto a un lugar donde caes", function()
  limpio()
  if not REVISA(calcular(), "no terminó") then return end
  local f
  for _, x in ipairs(Pt.Lista("nivel")) do if not f and x.lugar and x.lugar.f ~= "e" and x.lugar.x then f = x end end
  if not f then for _, x in ipairs(Pt.Lista("nivel")) do if x.lugar and x.lugar.x then f = f or x end end end
  if not REVISA(f, "ninguna dice dónde se hace") then return end
  local c, x, y = N.Cliente.MapaAMundo(f.lugar.map, f.lugar.x, f.lugar.y, f.lugar.f)
  local s = NS_OF("Alfa_Mundo").Rastro.CaidasSemana()
  s[1], s[2] = { c, x + 30, y, hoy - 100 }, { c, x + 35, y, hoy - 50 }
  NS_OF("Alfa_Mundo").Rastro.PodarSemana()
  REVISA(Mu.Evitar(f.qid, { f.lugar }) == "lugar", "hacerla a 30 yardas de donde caíste 2 veces no cuenta")
  local l = Pt.Lista("nivel")
  local ultimo = l[#l]
  REVISA(ultimo.caidas == "lugar", "no bajó en la lista")
  REVISA(Mu.Evitar(f.qid, { { map = f.lugar.map, x = f.lugar.x + 20, y = f.lugar.y, f = f.lugar.f } }) == nil, "lejos de ahí también la baja")
  -- subiste de nivel después de esas caídas
  T.nivel = 38 FIRE_EVENT("PLAYER_LEVEL_UP", 38)
  REVISA(Mu.Evitar(f.qid, { f.lugar }) == nil, "subiste de nivel y el lugar sigue contando")
  T.nivel = 37
end)

PASO("C4: en la tanda, solo si queda lugar, y lo dice", function()
  limpio()
  if not REVISA(calcular(), "no terminó") then return end
  local res = Td.Hecha()
  local q
  for id, llevas in pairs(res.misiones) do if not llevas and (not q or id < q) then q = id end end
  if not REVISA(q, "la tanda no trae ninguna nueva") then return end
  en("mis-rutas/hacer", 1, q) cae() cae() deVerdad()
  REVISA(Td.Hecha() == nil, "caíste dos veces y sigue valiendo la tanda de antes")
  if not REVISA(calcular(), "no terminó") then return end
  local r2 = Td.Hecha()
  print(string.format("MEDIDA tanda antes %d misiones, después %d; con caídas %d", res.n, r2.n, r2.riesgos.caidas))
  if r2.n == Td.CUANTAS.equilibrado and r2.misiones[q] == nil then REVISA(true, "") else
    REVISA(r2.misiones[q] == nil or r2.riesgos.caidas >= 1, "entró sin decirlo")
  end
  -- sin otra que ofrecer, entra y lo dice
  local cand = Pt.Candidatos
  Pt.Candidatos = function() local out = {} for _, c in ipairs((cand())) do if c.qid == q then out[1] = c end end return out, "listo" end
  T.Poner({})
  FIRE_EVENT("QUEST_LOG_UPDATE")
  Td.Olvidar()
  if not REVISA(calcular(), "no terminó") then return end
  local r3 = Td.Hecha()
  Pt.Candidatos = cand
  REVISA(r3.pasos and r3.misiones[q] == false, "la quitó del todo: " .. tostring(r3.porque))
  REVISA(r3.pasos and Td.TextoRiesgo(r3.riesgos):find("1 misión donde ya caíste", 1, true), "no lo dice en el riesgo: " .. (r3.pasos and Td.TextoRiesgo(r3.riesgos) or ""))
  T.Poner({ { 691, false }, { 642, false } })
  FIRE_EVENT("QUEST_LOG_UPDATE")
  Td.Olvidar()
end)

PASO("C5: otro jugador no es culpa de la misión ni del lugar", function()
  limpio()
  golpes = { { spellID = 5308, totalAmount = 578, creatureName = "", isDeadly = true, combatSpellDetails = { unitName = "Fulano", unitClassFilename = "WARRIOR", isMob = false, isPet = false } } }
  en("mis-rutas/hacer", 1, 691)
  local function mata() TIEMPO(12) hoy = hoy + 30 FIRE_EVENT("PLAYER_DEAD") for _ = 1, 6 do RUN_TIMERS(6) end end
  mata() mata()
  local u = NS_OF("Alfa_Combate").Caida.Historia() u = u[#u]
  print("   última: " .. tostring(u and u.final) .. ", jugador " .. tostring(u and u.jugador) .. ", sin " .. tostring(u and u.sin))
  REVISA(#NS_OF("Alfa_Combate").Caida.Historia() >= 2 and NS_OF("Alfa_Combate").Caida.Historia()[#NS_OF("Alfa_Combate").Caida.Historia()].jugador == "WARRIOR", "la escena no dio una caída de jugador")
  REVISA(Mu.DeMision(691) == 0, "se la cuenta a la misión: " .. Mu.DeMision(691))
  REVISA(#AlfaMundo.LugaresPeligro(0) == 0, "le echa la culpa al lugar")
  REVISA(#NS_OF("Alfa_Mundo").Rastro.LugaresDeCaida() == 1, "y en el mapa ya no sale dónde caíste")
  local d = Ru.Rastreador.AvisoDeAhora()
  REVISA(not (d and tostring(d.titulo):find("Caíste", 1, true)), "la línea la sigue culpando: " .. tostring(d and d.titulo))
  -- por un enemigo del mundo, sí
  golpes = { { spellID = 5308, totalAmount = 578, creatureName = "Ogro", isDeadly = true } }
  mata() mata()
  REVISA(Mu.DeMision(691) == 2 and #AlfaMundo.LugaresPeligro(0) == 1, "las de un enemigo no cuentan: " .. Mu.DeMision(691))
  -- y si luego te tumba un jugador en un sitio sin misión, esa no perdona a las de antes
  golpes = { { spellID = 5308, totalAmount = 578, creatureName = "", isDeadly = true, combatSpellDetails = { unitName = "Fulano", unitClassFilename = "WARRIOR", isMob = false, isPet = false } } }
  en(nil, 1, nil)
  mata()
  REVISA(Mu.DeMision(691) == 2, "una caída de jugador sin misión le quitó una a la de antes: " .. Mu.DeMision(691))
  deVerdad()
  golpes = nil
end)

PASO("C6: «Otra zona», la tanda tranquila fuera de ahí", function()
  limpio()
  Pt.PonerModo("arriesgado")
  if not REVISA(calcular(), "no terminó") then return end
  local salio = 0
  local salida = N.SalidaPeligro
  N.SalidaPeligro = function() salio = salio + 1 end
  local h = NS_OF("Alfa_Combate").Caida.Historia()
  h[#h + 1] = { t = hoy, mapa = 1417 }
  local b = NS_OF("Alfa_Combate").Caida.BotonOtraZona()
  REVISA(b.texto == "Otra zona", "el botón cambió de nombre")
  b.alClic()
  T.Cuadros(function() return Ru.Hacer._.ruta() ~= nil or salio > 0 end, 120, 30)
  local r = Ru.Hacer._.ruta()
  if r then
    REVISA(r.tanda and r.tanda.modo == "tranquilo", "no es la tranquila")
    local vistos, ahi = 0, 0
    for _, s in ipairs(Ru.Personaje().especiales.hacer.steps) do for _, g in ipairs(s.goals) do
      if g.map then vistos = vistos + 1 if g.map == 1417 then ahi = ahi + 1 end end
    end end
    REVISA(vistos > 5 and ahi == 0, "te regresa a la zona donde caíste: " .. ahi .. " de " .. vistos .. " lugares")
    print("MEDIDA otra zona: tanda de " .. #Gu.Actual().pasos .. " paradas")
  end
  REVISA(r and salio == 0, "no armó la tanda tranquila (salidas de siempre: " .. salio .. ")")
  REVISA(Pt.Modo() == "arriesgado", "cambió el peligro que elegiste")
  if r then Ru.Hacer.Terminar(true) end
  -- sin nada tranquilo fuera de ahí, la guía de tu nivel
  local armar = Td.Armar
  Td.Armar = function() return { porque = "nada" } end
  b.alClic()
  T.Cuadros(function() return salio > 0 end, 30, 30)
  REVISA(salio == 1, "sin tanda no ofrece la salida de siempre: " .. salio)
  Td.Armar, N.SalidaPeligro = armar, salida
  Pt.PonerModo("equilibrado")
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
