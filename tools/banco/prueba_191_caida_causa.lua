-- Prueba de la 1.9.1 (mejoras 1, 4 y 7): qué te tumbó, la tercera caída en una zona y lo que tardas en volver.
--
-- El juego de Toxic (21/12): 5 caídas y ninguna con su causa. El medidor sí dio los golpes («Ejecutar», «Golpe mortal»),
-- sin nombre de criatura y sin golpe final: Alfa los perdía. Con el código de antes: falla.
PRUEBA_AREA("1.9.1 caida causa")
Enum.DamageMeterType = { DamageDone = 0, DamageTaken = 7, Deaths = 9 }
Enum.DamageMeterSessionType = { Overall = 0, Current = 1, Expired = 2 }
local golpes, listo = {}, true
C_DamageMeter = {
  IsDamageMeterAvailable = function() return true, "" end,
  GetCombatSessionFromType = function() return { combatSources = {}, maxAmount = 0, totalAmount = 0 } end,
  GetCombatSessionFromID = function() return { combatSources = {} } end,
  GetCombatSessionSourceFromType = function(_, tipo) return { combatSpells = listo and tipo == 7 and golpes or {} } end,
  GetAvailableCombatSessions = function() return {} end,
  GetSessionDurationSeconds = function() return 30 end,
}
local cvar = GetCVar
GetCVar = function(n) if n == "damageMeterEnabled" then return "1" end return cvar(n) end
C_Spell = C_Spell or {}
C_Spell.GetSpellName = function(id) return ({ [5308] = "Ejecutar", [12294] = "Golpe mortal" })[id] end
PRUEBA_ENTRAR()
local N, K = AlfaNucleo, AlfaNucleo.Kit
local M = NS_OF("Alfa_Combate")
local Ca = M.Caida
local reloj = time()
time = function() return reloj end
local muerto = false
UnitIsDead = function(u) return u == "player" and muerto end
UnitIsGhost = function() return false end
local zona = 1417
C_Map.GetBestMapForUnit = function() return zona end
local avisos = {}
local av = K.Aviso
K.Aviso = function(o) if o.id == "combate.caida" then avisos[#avisos + 1] = o end return av(o) end
local function caer(tarda)
  muerto = true
  FIRE_EVENT("PLAYER_DEAD")
  for _ = 1, 6 do RUN_TIMERS(6) end
  reloj = reloj + (tarda or 60)
  muerto = false
  FIRE_EVENT("PLAYER_UNGHOST")
end
local function ultima() local h = Ca.Historia() return h[#h] end
local function boton(o, t) for _, b in ipairs(o and o.acciones or {}) do if b.texto == t then return b end end end
local function de(nombre, clase) return { unitName = nombre, unitClassFilename = clase, isMob = false, isPet = false } end

PASO("golpes sin nombre ni golpe final: la causa se guarda, y si fue otro jugador, su clase y no su nombre", function()
  golpes = { { spellID = 5308, totalAmount = 578, creatureName = "", combatSpellDetails = de("Fulano", "WARRIOR") },
    { spellID = 12294, totalAmount = 570, creatureName = "" } }
  caer(120)
  local x = ultima()
  REVISA(x and x.final == "Ejecutar", "no guardó qué te tumbó: " .. tostring(x and x.final))
  REVISA(x and x.aprox == true, "lo dio por golpe final sin saberlo")
  REVISA(x and x.jugador == "WARRIOR", "no supo que fue otro jugador")
  REVISA(not tostring(avisos[#avisos] and avisos[#avisos].texto):find("Fulano", 1, true), "enseñó el nombre del jugador")
  REVISA(tostring(avisos[#avisos] and avisos[#avisos].texto):find("otro jugador", 1, true), "el consejo no es para otro jugador")
  REVISA(x and x.perdido == 120, "no guardó lo que tardaste en volver: " .. tostring(x and x.perdido))
end)
PASO("sin los datos del jugador no se inventa", function()
  golpes = { { spellID = 5308, totalAmount = 578, creatureName = "" } }
  caer(60)
  REVISA(ultima().final == "Ejecutar" and ultima().jugador == nil, "inventó a un jugador")
end)
PASO("a la tercera caída en la zona, la misma tarjeta ofrece otra zona y dice el tiempo", function()
  local n = #avisos
  REVISA(boton(avisos[n], "Otra zona") == nil, "lo ofreció a la segunda")
  local fue = 0
  N.SalidaPeligro = function() fue = fue + 1 end
  if AlfaRuta then AlfaRuta.OtraZona = function() return false end end -- (1.9.4: primero la tanda tranquila; sin ella, esta)
  caer(60)
  REVISA(#avisos == n + 1, "salieron " .. (#avisos - n) .. " tarjetas")
  local o = avisos[#avisos]
  local b = boton(o, "Otra zona")
  if REVISA(b ~= nil, "no ofrece otra zona") then b.alClic() RUN_TIMERS(1) REVISA(fue == 1, "el botón no hizo nada") end
  REVISA(o.texto:find("3 caídas", 1, true) and o.texto:find("3 min", 1, true), "no dice cuántas ni el tiempo: " .. o.texto)
  REVISA(Ca.Renglones(o.texto) <= Ca.RENGLONES, "la tarjeta no cabe: " .. Ca.Renglones(o.texto))
end)
PASO("otra zona empieza de cero; sin medidor queda por qué y la salida sigue saliendo", function()
  zona = 1413
  listo = false
  caer(60)
  REVISA(ultima().final == nil and ultima().sin ~= nil, "no guardó por qué no se supo")
  local n = #avisos
  caer(60)
  REVISA(#avisos == n, "avisó a la segunda")
  caer(60)
  REVISA(#avisos == n + 1 and boton(avisos[#avisos], "Otra zona"), "sin medidor no ofrece otra zona")
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
