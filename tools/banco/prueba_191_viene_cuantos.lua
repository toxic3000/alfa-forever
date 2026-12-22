-- Prueba de la 1.8.2 (mejora 12): «Viene uno más».
--
-- Toxic (guerrero 38, solo) cayó 20 veces el 11/12 y 24 el 13/12; muchas, por jalar a uno y que llegaran tres. Ahora,
-- en pelea, si aparece un enemigo nuevo que va por ti (entra a tu lista de amenaza después del jalón), un pulso
-- discreto en el borde de la pantalla y un sonido corto. Una vez por enemigo. Nada con lo que buscaste tú (tu
-- objetivo), nada dentro de instancias, nada si el juego da la amenaza en secreto (se cuenta, para saber si sirve).
-- Con el código de antes no hay nada: falla.
PRUEBA_AREA("1.9.1 viene cuantos")

local combate = false
InCombatLockdown = function() return combate end
UnitAffectingCombat = function(u) return u == "player" and combate end
local instancia = false
IsInInstance = function() return instancia, instancia and "party" or "none" end

-- Los enemigos de las placas: si existen, si te atacan (están en tu lista de amenaza) y su GUID.
local enemigos = {}  -- unidad -> { guid, amenaza = nil | 0..3, secreto }
local objetivo
local function de(u) return enemigos[u] or (u == "target" and objetivo and enemigos[objetivo]) end
UnitExists = function(u) return u == "player" or de(u) ~= nil end
UnitCanAttack = function(a, u) return a == "player" and de(u) ~= nil end
UnitIsDead = function(u) return false end
UnitGUID = function(u)
  if u == "player" then return "Player-1-Toxic" end
  local e = de(u)
  return e and e.guid or nil
end
UnitThreatSituation = function(a, u)
  local e = de(u)
  if not e then return nil end
  if e.secreto then return SECRETO(1) end
  return e.amenaza
end

PRUEBA_ENTRAR()
local N = AlfaNucleo
local M = NS_OF("Alfa_Combate")
local Vu = M.VieneUno

local sonidos = 0
local sonar = N.Sonido
N.Sonido = function(...) sonidos = sonidos + 1 return sonar(...) end
local pulsos = 0
if Vu and Vu.Pulso then
  local p = Vu.Pulso
  Vu.Pulso = function(...) pulsos = pulsos + 1 return p(...) end
end

local function empieza()
  combate = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
end
local function termina()
  combate = false
  enemigos, objetivo = {}, nil
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  RUN_TIMERS(1)
end
local function llega(u, guid, op)
  enemigos[u] = { guid = guid, amenaza = 1, secreto = op and op.secreto }
  FIRE_EVENT("NAME_PLATE_UNIT_ADDED", u)
  FIRE_EVENT("UNIT_THREAT_LIST_UPDATE", u)
end

PASO("el jalón no avisa; el que llega después, sí (una vez)", function()
  REVISA(Vu ~= nil, "no hay «Viene uno más» (M.VieneUno)")
  if not Vu then return end
  sonidos, pulsos = 0, 0
  enemigos.nameplate1 = { guid = "Creature-0-1-0-1-1-1", amenaza = nil }
  objetivo = "nameplate1"
  empieza()
  llega("nameplate1", "Creature-0-1-0-1-1-1")
  TIEMPO_CORTO(0.4)
  llega("nameplate2", "Creature-0-1-0-1-1-2")
  TIEMPO_CORTO(4)
  RUN_TIMERS(1)
  REVISA(pulsos == 0 and sonidos == 0, "avisó por los del jalón")
  llega("nameplate3", "Creature-0-1-0-1-1-3")
  RUN_TIMERS(1)
  REVISA(pulsos == 1, "no avisó del que llegó después: " .. pulsos .. " pulsos")
  REVISA(sonidos == 1, "no sonó: " .. sonidos)
  REVISA(Vu.Marco and Vu.Marco():IsShown(), "el borde no se vio")
  -- el mismo, otra vez (la amenaza se actualiza seguido): nada
  TIEMPO_CORTO(5)
  FIRE_EVENT("UNIT_THREAT_LIST_UPDATE", "nameplate3")
  FIRE_EVENT("NAME_PLATE_UNIT_ADDED", "nameplate3")
  REVISA(pulsos == 1, "avisó dos veces por el mismo")
end)

PASO("el que buscaste tú, o uno que solo pasa (no va por ti): nada", function()
  if not Vu then return end
  TIEMPO_CORTO(5)
  enemigos.nameplate4 = { guid = "Creature-0-1-0-1-1-4", amenaza = nil }
  objetivo = "nameplate4"
  FIRE_EVENT("PLAYER_TARGET_CHANGED")
  llega("nameplate4", "Creature-0-1-0-1-1-4")
  REVISA(pulsos == 1, "avisó del enemigo que tú elegiste")
  enemigos.nameplate5 = { guid = "Creature-0-1-0-1-1-5", amenaza = nil }
  FIRE_EVENT("NAME_PLATE_UNIT_ADDED", "nameplate5")
  FIRE_EVENT("UNIT_THREAT_LIST_UPDATE", "nameplate5")
  REVISA(pulsos == 1, "avisó de uno que no va por ti")
  termina()
end)

PASO("en secreto no se adivina (y se cuenta, para saber si el juego lo deja)", function()
  if not Vu then return end
  empieza()
  llega("nameplate1", "Creature-0-1-0-1-2-1")
  TIEMPO_CORTO(4)
  llega("nameplate2", "Creature-0-1-0-1-2-2", { secreto = true })
  REVISA(pulsos == 1, "avisó con la amenaza en secreto")
  local s = N.DatosPersonaje("combate").vieneUno
  REVISA(type(s) == "table" and (s.secreto or 0) >= 1 and (s.legible or 0) >= 1 and s.avisos == 1,
    "la sonda no cuenta lo legible y lo secreto: " .. tostring(s and s.legible) .. "/" .. tostring(s and s.secreto))
  termina()
end)

PASO("dentro de una instancia o con el ajuste apagado: nada", function()
  if not Vu then return end
  instancia = true
  empieza()
  llega("nameplate1", "Creature-0-1-0-1-3-1")
  TIEMPO_CORTO(4)
  llega("nameplate2", "Creature-0-1-0-1-3-2")
  REVISA(pulsos == 1, "sonó dentro de una mazmorra")
  termina()
  instancia = false
  M.SetOpt("vieneUno", false)
  empieza()
  llega("nameplate1", "Creature-0-1-0-1-4-1")
  TIEMPO_CORTO(4)
  llega("nameplate2", "Creature-0-1-0-1-4-2")
  REVISA(pulsos == 1, "sonó con el ajuste apagado")
  termina()
  M.SetOpt("vieneUno", true)
end)

PASO("muchos a la vez: no suena a cada rato", function()
  if not Vu then return end
  local sAntes = sonidos
  empieza()
  llega("nameplate1", "Creature-0-1-0-1-5-1")
  TIEMPO_CORTO(4)
  for i = 2, 9 do llega("nameplate" .. i, "Creature-0-1-0-1-5-" .. i) TIEMPO_CORTO(0.5) end
  -- (1.9.1, 5: el borde puede crecer al llegar el segundo y el tercero; lo que no se repite es el sonido)
  REVISA(sonidos - sAntes <= 2, "sonó " .. (sonidos - sAntes) .. " veces en 4 s")
  REVISA(pulsos - 1 <= 4, "el borde salió " .. (pulsos - 1) .. " veces en 4 s")
  termina()
end)

PASO("el borde no toma el ratón", function()
  if Vu and Vu.Marco then REVISA(not Vu.Marco():IsMouseEnabled(), "el borde toma el ratón") end
  TIEMPO(5) RATON_LIMPIO("al final")
end)


PASO("1.9.1 (5): uno, dos y tres se notan distinto, y el segundo no espera", function()
  local vistos = {}
  local p = Vu.Pulso
  Vu.Pulso = function(n) vistos[#vistos + 1] = n or 0 return p(n) end
  termina()
  empieza()
  TIEMPO_CORTO(4)
  RUN_TIMERS(1)
  for i = 5, 8 do llega("nameplate" .. i, "Creature-0-1-0-1-9-" .. i) TIEMPO_CORTO(0.3) end
  REVISA(table.concat(vistos, ",") == "1,2,3", "los niveles: " .. table.concat(vistos, ","))
  Vu.Pulso = p
  termina()
end)

PRUEBA_FIN()
