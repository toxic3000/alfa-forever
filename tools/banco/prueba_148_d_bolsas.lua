-- Prueba de la 1.4.8: Bolsas y Enciclopedia (paquete D).
--
--   O40  BAG_UPDATE y ITEM_LOCK_CHANGED sin una función nueva por evento.
--   O44  Las misiones de cada personaje se anotan al tomar o quitar una misión,
--        no con cada QUEST_LOG_UPDATE (llega con cada monstruo y cada objeto).
--   R46  «Toxic-» y «Toxic-Reino» de un alt que no volvió a entrar se juntan.
--   U26  Lo que pides en combate se hace al terminar (ver bolsas, «Guíame»).
--   U31  Los textos de la Enciclopedia sin «Codex».
--   Equipo: la comparación y la flecha salen de N.Equipo (Alfa_Builds), no del
--        Gear del motor.
PRUEBA_AREA("1.4.8 bolsas y enciclopedia")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local B = NS_OF("Alfa_Bolsas")
local E = NS_OF("Alfa_Enciclopedia")
local V, D, Gu, S, Co = B.Ventana, B.Datos, B.Guardar, B.Sugerencias, B.Comparar

local impresos = {}
local imprimir = N.Imprimir
N.Imprimir = function(t, ...) impresos[#impresos + 1] = tostring(t) return imprimir(t, ...) end
local function dijo(txt)
  for _, t in ipairs(impresos) do if t:find(txt, 1, true) then return true end end
  return false
end

local function enlace(id, nombre) return "|cff1eff00|Hitem:" .. id .. "::::::::|h[" .. (nombre or "Pieza") .. "]|h|r" end

PASO("O40: un BAG_UPDATE no crea funciones", function()
  REVISA(type(V.AlCambiarBolsa) == "function", "BAG_UPDATE no tiene su función fija (V.AlCambiarBolsa)")
  if type(V.AlCambiarBolsa) ~= "function" then return end
  V.MostrarBolsas(true)
  TIEMPO(1)
  collectgarbage("collect")
  collectgarbage("stop")
  local antes = collectgarbage("count")
  for _ = 1, 3000 do V.AlCambiarBolsa("BAG_UPDATE", 1) end
  local kb = collectgarbage("count") - antes
  collectgarbage("restart")
  REVISA(kb < 8, ("3000 BAG_UPDATE gastaron %.1f KB (una función por evento)"):format(kb))
  V.MostrarBolsas(false)
  TIEMPO(1)
end)

PASO("O44: QUEST_LOG_UPDATE ya no relee tu diario", function()
  local n = 0
  local real = Gu.AnotarMisiones
  Gu.AnotarMisiones = function(...) n = n + 1 return real(...) end
  FIRE_EVENT("QUEST_LOG_UPDATE")
  RUN_TIMERS(5)
  n = 0
  for _ = 1, 6 do FIRE_EVENT("QUEST_LOG_UPDATE") RUN_TIMERS(4) end
  REVISA(n == 0, "con cada QUEST_LOG_UPDATE volvió a leer tus misiones (" .. n .. " veces)")
  FIRE_EVENT("QUEST_ACCEPTED", 1, 123)
  RUN_TIMERS(5)
  REVISA(n == 1, "al tomar una misión no la anotó (" .. n .. ")")
  FIRE_EVENT("QUEST_REMOVED", 123)
  RUN_TIMERS(5)
  REVISA(n == 2, "al quitar una misión no la anotó (" .. n .. ")")
  Gu.AnotarMisiones = real
end)

PASO("R46: el alt guardado dos veces sale una sola", function()
  REVISA(type(D.JuntarDuplicados) == "function", "no hay D.JuntarDuplicados")
  if type(D.JuntarDuplicados) ~= "function" then return end
  local lista = D.Raiz().personajes
  lista["Brisa-"] = { nombre = "Brisa", clase = "MAGE", faccion = "Horde", nivel = 10, visto = 10, bolsas = { [0] = { 1 } }, banco = {} }
  lista["Brisa-Forever"] = { nombre = "Brisa", reino = "Forever", clase = "MAGE", faccion = "Horde", nivel = 12, visto = 20, bolsas = {}, banco = { [1] = { 2 } }, bancoVisto = 5 }
  lista["Duo-"] = { nombre = "Duo", clase = "ROGUE", faccion = "Horde", visto = 1 }
  lista["Duo-Uno"] = { nombre = "Duo", reino = "Uno", clase = "ROGUE", faccion = "Horde", visto = 2 }
  lista["Duo-Dos"] = { nombre = "Duo", reino = "Dos", clase = "ROGUE", faccion = "Horde", visto = 3 }
  lista["Otro"] = { nombre = "Otro", clase = "PRIEST", faccion = "Horde", visto = 1 }
  lista["Otro-Forever"] = { nombre = "Otro", reino = "Forever", clase = "WARLOCK", faccion = "Horde", visto = 2 }
  local n = D.JuntarDuplicados()
  REVISA(lista["Brisa-"] == nil and type(lista["Brisa-Forever"]) == "table", "Brisa sigue dos veces")
  local b = lista["Brisa-Forever"] or {}
  REVISA(b.nivel == 12, "no ganó el registro más nuevo (nivel " .. tostring(b.nivel) .. ")")
  REVISA(type(b.bolsas) == "table" and b.bolsas[0] ~= nil, "se perdieron las bolsas del registro viejo")
  REVISA(type(b.banco) == "table" and b.banco[1] ~= nil, "se perdió el banco")
  REVISA(lista["Duo-"] and lista["Duo-Uno"] and lista["Duo-Dos"], "juntó a Duo sin saber de qué reino era")
  REVISA(lista["Otro"] and lista["Otro-Forever"], "juntó a dos personajes de clase distinta")
  REVISA(n == 1, "juntó " .. tostring(n) .. " en vez de 1")
  for _, k in ipairs({ "Brisa-Forever", "Duo-", "Duo-Uno", "Duo-Dos", "Otro", "Otro-Forever" }) do lista[k] = nil end
end)

PASO("U26: «Ver bolsas» en combate: ahí mismo; si el juego no deja, al terminar", function()
  V.MostrarBolsas(false)
  TIEMPO(1)
  impresos = {}
  local icl = InCombatLockdown
  InCombatLockdown = function() return true end
  -- 1.7.1: las casillas no son protegidas, así que abren en plena pelea.
  S.VerBolsas()
  TIEMPO(1)
  REVISA(V.BolsasVisibles(), "en combate «Ver bolsas» no las abrió")
  V.MostrarBolsas(false)
  TIEMPO(1)
  REVISA(not V.BolsasVisibles(), "en combate no se cerraron")
  impresos = {}
  local Bt = NS_OF("Alfa_Bolsas").Botones
  local protegidas = Bt.Protegidas
  Bt.Protegidas = function() return true end
  S.VerBolsas()
  REVISA(dijo("Lo abro en cuanto termine la pelea."), "no dijo que las abre al terminar")
  REVISA(not V.BolsasVisibles(), "las abrió en combate")
  InCombatLockdown = icl
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  RUN_TIMERS(2)
  REVISA(V.BolsasVisibles(), "al terminar la pelea no abrió las bolsas")
  Bt.Protegidas = protegidas
  V.MostrarBolsas(false)
  TIEMPO(1)
end)

PASO("U26: «Guíame» en combate te lleva al terminar", function()
  local F = E.F
  local icl = InCombatLockdown
  InCombatLockdown = function() return true end
  local antes = N.PendientesDeCombate and N.PendientesDeCombate() or 0
  local ok, msg = F.Guiar("npc", 3100)
  REVISA(ok == true and msg == "Te llevo en cuanto termine la pelea.", "«Guíame» en combate dijo: " .. tostring(msg))
  REVISA((N.PendientesDeCombate and N.PendientesDeCombate() or 0) == antes + 1, "no quedó en espera")
  InCombatLockdown = icl
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  RUN_TIMERS(2)
  REVISA((N.PendientesDeCombate and N.PendientesDeCombate() or 0) == antes, "siguió esperando tras la pelea")
end)

PASO("U31: la Enciclopedia habla sin «Codex»", function()
  for _, m in ipairs({ "disabled", "missing", "combat", "loading", "otro" }) do
    local t = E.MotivoTexto(m) or ""
    REVISA(not t:find("Codex", 1, true), "«" .. m .. "» dice Codex: " .. t)
  end
  REVISA(E.MotivoTexto("combat") == "Lo abro en cuanto termine la pelea.", "en combate no dice que la abre al terminar")
end)

PASO("Equipo: comparar con lo que llevas usa N.Equipo", function()
  local E0 = N.Equipo
  N.Equipo = {
    Activo = function() return true end,
    Comparar = function() return { ranura = 1, usable = true, vacia = true } end,
    Info = function() return { id = 9301, inv = 1, stats = { str = 7, sta = 3 } } end,
    Pesos = function() return { str = 1, sta = 0.5 } end,
    Flecha = function() return true end,
  }
  local linea = Co.Linea(enlace(9301)) or ""
  REVISA(linea:find("Ranura vacía", 1, true) and linea:find("+7 Fuerza", 1, true), "la comparación no salió de N.Equipo: " .. linea)
  N.Equipo = nil
  REVISA(Co.Linea(enlace(9301)) == nil, "sin Alfa_Builds (N.Equipo) comparó igual")
  N.Equipo = E0
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

N.Imprimir = imprimir
PRUEBA_FIN()
