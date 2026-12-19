-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.2 (mejora 13): una sola tarjeta al caer.
--
-- Toxic (guerrero 38, solo) cayó 20 veces el 11/12 y 24 el 13/12. Cada caída eran hasta cuatro mensajes: la frase de
-- Lya al caer, «Lo que te tumbó» (Alfa_Combate/Caida.lua), la línea «Corre a tu cuerpo» en el chat
-- (Alfa_Comodidades/Fantasma.lua) y otra tarjeta de Lya ya como espíritu (Alfa_Lya/Muerte.lua). Ahora es UNA tarjeta:
-- qué te tumbó, cuántos te pegaron, un consejo concreto, si conviene tu cuerpo o el ángel y el botón «Vuelve a tu
-- cuerpo» dentro. Y cada caída se guarda con dónde fue (afuera o en una mazmorra) para saber por qué cae.
-- Con el código de antes la tarjeta no cuenta a los enemigos, no trae el botón y salen los otros mensajes: falla.
PRUEBA_AREA("1.8.2 una tarjeta")

-- El medidor del juego: dos murlocs con el mismo nombre y un oráculo que da el golpe final.
Enum.DamageMeterType = { DamageDone = 0, Dps = 1, HealingDone = 2, Hps = 3, Absorbs = 4, Interrupts = 5, Dispels = 6,
  DamageTaken = 7, AvoidableDamageTaken = 8, Deaths = 9, EnemyDamageTaken = 10 }
Enum.DamageMeterSessionType = { Overall = 0, Current = 1, Expired = 2 }
local golpes = {
  { spellID = 0, totalAmount = 1800, creatureName = "Murloc Costero", overkillAmount = 0, isAvoidable = false, isDeadly = false },
  { spellID = 0, totalAmount = 1500, creatureName = "Murloc Costero", overkillAmount = 0, isAvoidable = false, isDeadly = false },
  { spellID = 133, totalAmount = 900, creatureName = "Oráculo Murloc", overkillAmount = 120, isAvoidable = false, isDeadly = true },
}
local secretos = false
C_DamageMeter = {
  IsDamageMeterAvailable = function() return true, "" end,
  GetCombatSessionFromType = function() return { combatSources = {}, maxAmount = 0, totalAmount = 0 } end,
  GetCombatSessionFromID = function() return { combatSources = {} } end,
  GetCombatSessionSourceFromType = function(_, tipo)
    if secretos then return SECRETO({}) end
    return { combatSpells = tipo == 7 and golpes or {} }
  end,
  GetAvailableCombatSessions = function() return {} end,
  GetSessionDurationSeconds = function() return 30 end,
}
local cvar = GetCVar
GetCVar = function(n) if n == "damageMeterEnabled" then return "1" end return cvar(n) end
C_Spell = C_Spell or {}
local nombreHechizo = C_Spell.GetSpellName
C_Spell.GetSpellName = function(id) if id == 133 then return "Bola de fuego" end return nombreHechizo and nombreHechizo(id) end

JUGADOR({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = 38,
  vuelos = { 2, 4, 5, 6, 7, 8, 12, 14, 16, 19, 26, 27, 28, 32, 37, 80 },
  piedra = { c = 0, wx = -3809, wy = -829, nombre = "Mesón Aguahonda" } })
FIEL_POSICION(0, -3500, -1000)
ENTRAR_FIEL({ asentado = true })
FIEL_POSICION(0, -3500, -1000)
local N = AlfaNucleo
local K = N.Kit
local M = NS_OF("Alfa_Combate")
local Ly = NS_OF("Alfa_Lya")
local Ft = NS_OF("Alfa_Comodidades").Fantasma

-- Muerto, espíritu y vivo, a mano; el cuerpo queda donde caíste.
local muerto, espiritu, liberado = false, false, 0
local cuerpo -- { mapa, x, y } (0-1)
UnitIsDead = function(u) return u == "player" and muerto end
UnitIsGhost = function(u) return u == "player" and espiritu end
UnitIsDeadOrGhost = function(u) return u == "player" and (muerto or espiritu) end
C_DeathInfo = C_DeathInfo or {}
C_DeathInfo.GetCorpseMapPosition = function(mapa)
  if not (cuerpo and (muerto or espiritu)) then return nil end
  local c, w = C_Map.GetWorldPosFromMapPos(cuerpo.mapa, CreateVector2D(cuerpo.x, cuerpo.y))
  local ok, m, p = pcall(C_Map.GetMapPosFromWorldPos, c, w, mapa)
  if ok and p then return p end
  return nil
end
local angel
RepopMe = function()
  liberado = liberado + 1
  muerto, espiritu = false, true
  if angel then FIEL_POSICION(angel.c, angel.wx + 5, angel.wy + 5) end
  TIEMPO(0.2)
  FIRE_EVENT("PLAYER_ALIVE")
end

-- Lo que se dice al caer: avisos, Lya y el chat.
local avisos, lya, chat = {}, {}, {}
local aviso = K.Aviso
K.Aviso = function(o) avisos[#avisos + 1] = o return aviso(o) end
local decir = Ly.Cerebro.Decir
Ly.Cerebro.Decir = function(c)
  if type(c) == "table" and ((c.id and tostring(c.id):find("^muerte")) or c.clase == "muerte") then lya[#lya + 1] = c.texto end
  return decir(c)
end
local imprimir = N.Imprimir
N.Imprimir = function(t, ...)
  if type(t) == "string" and (t:find("cuerpo", 1, true) or t:find("ángel", 1, true)) then chat[#chat + 1] = t end
  return imprimir(t, ...)
end
local function limpiar() avisos, lya, chat = {}, {}, {} end
local function tarjetas()
  local n, ultima = 0, nil
  for _, o in ipairs(avisos) do if o.id == "combate.caida" then n, ultima = n + 1, o end end
  return n, ultima
end

local function caer()
  local mapa = C_Map.GetBestMapForUnit("player")
  local p = mapa and C_Map.GetPlayerMapPosition(mapa, "player")
  cuerpo = p and { mapa = mapa, x = p.x, y = p.y } or nil
  local yo = { N.MiPosicionMundo() }
  local c, wx, wy = yo[1], yo[2], yo[3]
  angel = nil
  if Ft and Ft.AngelCerca and c then
    local ac, ax, ay = Ft.AngelCerca(c, wx, wy)
    if ac then angel = { c = ac, wx = ax, wy = ay } end
  end
  muerto = true
  FIRE_EVENT("PLAYER_DEAD")
  RUN_TIMERS(5)
end
local function revivir()
  muerto, espiritu = false, false
  FIRE_EVENT("PLAYER_UNGHOST")
  FIRE_EVENT("PLAYER_ALIVE")
  RUN_TIMERS(3)
end

local tarjeta
PASO("al caer: una tarjeta con qué te tumbó, cuántos te pegaron, un consejo y tu cuerpo", function()
  limpiar()
  caer()
  local n, a = tarjetas()
  tarjeta = a
  REVISA(n == 1, "salieron " .. n .. " tarjetas de la caída")
  if not a then return end
  print("   " .. tostring(a.texto):gsub("\n", " / "))
  REVISA(a.texto:find("Bola de fuego, de Oráculo Murloc", 1, true), "no dice el golpe final")
  REVISA(a.texto:find("Te pegaron 3 en esa pelea", 1, true), "no dice cuántos te pegaron (dos murlocs y un oráculo): " .. a.texto)
  REVISA(a.texto:find("uno en uno", 1, true), "no da el consejo de jalar de uno en uno: " .. a.texto)
  REVISA(a.texto:find("Corre a tu cuerpo", 1, true), "no dice si conviene tu cuerpo o el ángel: " .. a.texto)
  local boton
  for _, b in ipairs(a.acciones or {}) do if b.texto == "Vuelve a tu cuerpo" then boton = b end end
  REVISA(boton ~= nil, "la tarjeta no trae «Vuelve a tu cuerpo»")
  REVISA(#lya == 0, "Lya también habló al caer: " .. tostring(lya[1]))
  REVISA(M.Caida.Renglones(a.texto) <= M.Caida.RENGLONES, "la tarjeta no cabe: " .. M.Caida.Renglones(a.texto) .. " renglones")
end)

PASO("«Vuelve a tu cuerpo»: te libera y la flecha va a tu cuerpo, sin más mensajes", function()
  local boton
  for _, b in ipairs(tarjeta and tarjeta.acciones or {}) do if b.texto == "Vuelve a tu cuerpo" then boton = b end end
  if not REVISA(boton, "no hay botón") then muerto = false return end
  boton.alClic()
  RUN_TIMERS(8)
  REVISA(liberado == 1, "el botón no liberó tu espíritu")
  REVISA(espiritu, "no quedaste como espíritu")
  local V = N.Viaje
  REVISA(V.Retenido and V.Retenido(), "la flecha no se fue a tu cuerpo")
  REVISA(#chat == 0, "el chat repitió el consejo: " .. tostring(chat[1]))
  REVISA(#lya == 0, "Lya sacó otra tarjeta como espíritu: " .. tostring(lya[1]))
  local n = tarjetas()
  REVISA(n == 1, "salió otra tarjeta: " .. n)
  revivir()
  REVISA(not (V.Retenido and V.Retenido()), "al revivir la flecha sigue en tu cuerpo")
end)

PASO("cada caída se guarda: dónde, afuera o en una mazmorra, qué te tumbó y cuántos eran", function()
  local d = N.DatosPersonaje("combate").caidas
  REVISA(type(d) == "table" and type(d.l) == "table" and #d.l == 1, "no guardó la caída")
  if not (type(d) == "table" and type(d.l) == "table" and d.l[1]) then return end
  local c = d.l[1]
  REVISA(c.zona and c.zona ~= "", "no guardó la zona")
  REVISA(c.dentro == nil, "la marcó dentro de una mazmorra")
  REVISA(c.final == "Bola de fuego, de Oráculo Murloc", "no guardó el golpe final: " .. tostring(c.final))
  REVISA(c.cuantos == 3, "no guardó cuántos eran: " .. tostring(c.cuantos))
  -- en una mazmorra
  local ii, gi = IsInInstance, GetInstanceInfo
  IsInInstance = function() return true, "party" end
  GetInstanceInfo = function() return "Las Minas de la Muerte", "party", 1, "Normal", 5, 0, false, 36 end
  limpiar()
  caer()
  local n, a = tarjetas()
  REVISA(n == 1, "en la mazmorra salieron " .. n .. " tarjetas")
  local u = d.l[#d.l]
  REVISA(#d.l == 2 and u.dentro == "party" and u.mazmorra == "Las Minas de la Muerte", "no guardó que fue en la mazmorra: " .. tostring(u and u.dentro) .. " " .. tostring(u and u.mazmorra))
  if a then REVISA(a.texto:find("adentro", 1, true), "no dice que tu cuerpo queda adentro: " .. tostring(a.texto)) end
  IsInInstance, GetInstanceInfo = ii, gi
  revivir()
end)

PASO("si el medidor no se deja leer, Lya sigue diciendo qué conviene como espíritu", function()
  secretos = true
  limpiar()
  caer()
  RUN_TIMERS(20)
  REVISA(tarjetas() == 0, "salió una tarjeta con el medidor secreto")
  muerto, espiritu = false, true
  FIRE_EVENT("PLAYER_ALIVE")
  RUN_TIMERS(8)
  REVISA(#lya + #chat >= 1, "sin tarjeta nadie dijo qué conviene")
  revivir()
  secretos = false
  local d = N.DatosPersonaje("combate").caidas
  REVISA(d and #d.l == 3 and d.l[3].final == nil, "la caída sin medidor no se guardó (o inventó el golpe)")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
