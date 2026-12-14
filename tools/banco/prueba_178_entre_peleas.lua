-- Prueba de la 1.7.8: en una mazmorra, entre pelea y pelea, nada que no sea urgente.
--
-- Toxic (guerrero 37, solo, en las mazmorras de Forever): los avisos le salían justo entre un grupo y
-- el siguiente (3 a 8 s sin pelea), mientras mataba y saqueaba. Ahora, dentro de una instancia, lo útil
-- (prioridad 3 o más) espera N.CALMA_MAZMORRA s sin pelea; vencer a un jefe o salir lo suelta; lo
-- urgente y lo que pides no esperan; el ajuste nucleo.calmaMazmorra lo apaga.
-- Con el orquestador de verdad (BANCO_MOMENTOS): sin él, el banco saca los avisos al instante.
BANCO_MOMENTOS = true
PRUEBA_AREA("1.7.8 entre peleas")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit

local dentro, pelea = false, false
local II, ICL, UAC = IsInInstance, InCombatLockdown, UnitAffectingCombat
IsInInstance = function() if dentro then return true, "party" end return false, "none" end
InCombatLockdown = function() return pelea end
UnitAffectingCombat = function(u) if u == "player" then return pelea end return UAC and UAC(u) end

local vistos = {}
N.Escuchar("ALFA_AVISO", function(o) if type(o) == "table" and o.titulo then vistos[o.titulo] = (vistos[o.titulo] or 0) + 1 end end)
local function correr(n) for _ = 1, n do RUN_TIMERS(1) end end
local function aviso(t, o)
  o = o or {}
  o.titulo, o.texto, o.lya = t, o.texto or "Algo útil que puede esperar.", false
  return K.Aviso(o)
end
local function pelear(seg)
  pelea = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  correr(seg or 3)
  pelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
end

PASO("entrar a la mazmorra", function()
  dentro = true
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  correr(8) -- (la calma de la pantalla de carga)
  REVISA(not N.Ocupado("aviso", 3), "recién entrando, sin pelea, Alfa sigue ocupado: " .. tostring(select(2, N.Ocupado("aviso", 3))))
end)

PASO("un aviso útil entre dos peleas espera la calma", function()
  pelear(4)
  correr(1)
  aviso("Útil entre peleas 1")
  correr(4)
  REVISA(not vistos["Útil entre peleas 1"], "el aviso útil salió entre dos peleas (a los 5 s de acabar la pelea)")
  REVISA(select(2, N.Ocupado("aviso", 3)) == "mazmorra", "entre peleas Alfa no dice «mazmorra»: " .. tostring(select(2, N.Ocupado("aviso", 3))))
  correr(14)
  REVISA(vistos["Útil entre peleas 1"] == 1, "tras 15 s sin pelea el aviso útil no salió")
end)

PASO("lo urgente no espera", function()
  pelear(3)
  correr(1)
  local a = aviso("Urgente entre peleas", { prioridad = 1 })
  correr(1)
  REVISA(type(a) == "table" or vistos["Urgente entre peleas"], "lo urgente esperó entre peleas")
  correr(16)
end)

PASO("vencer a un jefe suelta la calma", function()
  pelear(5)
  correr(1)
  aviso("Útil tras el jefe")
  correr(1)
  REVISA(not vistos["Útil tras el jefe"], "salió antes de vencer al jefe")
  FIRE_EVENT("ENCOUNTER_END", 2001, "Señor de prueba", 1, 5, 1)
  correr(3)
  REVISA(vistos["Útil tras el jefe"] == 1, "al vencer al jefe el aviso útil no salió")
end)

PASO("con el ajuste apagado, sale como antes", function()
  N.PonerAjuste("nucleo.calmaMazmorra", false)
  pelear(3)
  correr(1)
  aviso("Útil sin calma")
  correr(3)
  REVISA(vistos["Útil sin calma"] == 1, "con nucleo.calmaMazmorra apagado el aviso esperó")
  N.PonerAjuste("nucleo.calmaMazmorra", true)
  correr(16)
end)

PASO("afuera, nada cambia", function()
  dentro = false
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  correr(8)
  pelear(3)
  correr(1)
  aviso("Útil afuera")
  correr(3)
  REVISA(vistos["Útil afuera"] == 1, "afuera de la mazmorra el aviso útil esperó")
end)

IsInInstance, InCombatLockdown, UnitAffectingCombat = II, ICL, UAC
BANCO_MOMENTOS = nil
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
