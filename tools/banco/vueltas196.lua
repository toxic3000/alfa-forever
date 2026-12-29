-- Ayudante de las pruebas de la 1.9.6 sobre las vueltas de mazmorra (prueba_196_vueltas.lua y prueba_196_vuelta_a_medias.lua):
-- un guerrero de nivel 20 en las Minas de la Muerte, con lo que el juego de verdad da: experiencia por UnitXP, dinero por
-- GetMoney, botín por el chat, misiones en el registro y criaturas con la huella de su copia.
BANCO_MOMENTOS = true
local date0 = date
date = function(fmt, ...) if fmt == "%H" then return "16" end return date0(fmt, ...) end
local f = io.open("tools/banco/analisis156_combate-social_comun.lua", "rb") assert(loadstring(f:read("*a"), "@an156_comun.lua"))() f:close()
local S, A = SERIE, AN
V196 = { adentro = false, muerto = false, zona = 1, nivel = 20, xp = 0, tope = 400000, oro = 50000, log = {}, S = S, A = A }
local V = V196
V.mapa = 36
local NOMBRE = { [36] = "Las Minas de la Muerte", [189] = "Monasterio Escarlata" }
local ue0 = UnitExists
UnitExists = function(u) if u == "target" or u == "boss1" then return V.adentro end return ue0(u) end
UnitIsDeadOrGhost = function(u) return u == "player" and V.muerto or false end
UnitLevel = function() return V.nivel end
UnitXP = function() return V.xp end
UnitXPMax = function() return V.tope end
GetMoney = function() return V.oro end
UnitGUID = function(u)
  if u == "player" then return "Player-1-00000001" end
  if u == "target" or u == "boss1" then return "Creature-0-1-" .. V.mapa .. "-" .. V.zona .. "-" .. (V.npc or 644) .. "-0000000001" end
  return nil
end
IsInGroup = function() return false end
IsInRaid = function() return false end
GetNumGroupMembers = function() return 0 end
IsInInstance = function() if V.adentro then return true, "party" end return false, "none" end
GetInstanceInfo = function()
  if V.adentro then return NOMBRE[V.mapa], "party", 1, "Normal", 5, 0, false, V.mapa, 5 end
  return "Reinos del Este", "none", 0, "", 0, 0, false, 0, 0
end
rawset(_G, "LOOT_ITEM_SELF", "Recibes botín: %s.")
rawset(_G, "LOOT_ITEM_SELF_MULTIPLE", "Recibes botín: %sx%d.")
local T0 = 1795000000
local salto = 0 -- (el tiempo con el juego apagado: pasa en el reloj del servidor y no en GetTime)
GetServerTime = function() return T0 + salto + math.floor(NOW or 0) end
time = function(t) if t then return os.time(t) end return T0 + salto + math.floor(NOW or 0) end
local QL = C_QuestLog
local function vivas() local out = {} for q in pairs(V.log) do out[#out + 1] = q end table.sort(out) return out end
QL.IsOnQuest = function(q) return V.log[q] ~= nil end
QL.ReadyForTurnIn = function(q) return V.log[q] == true end
QL.IsComplete = QL.ReadyForTurnIn
QL.IsFailed = function() return false end
QL.GetQuestObjectives = function(q) return V.log[q] ~= nil and { { text = "Cosa: 0/1", type = "monster", finished = V.log[q], numFulfilled = V.log[q] and 1 or 0, numRequired = 1 } } or {} end
QL.GetNumQuestLogEntries = function() return #vivas(), #vivas() end
QL.GetLogIndexForQuestID = function(q) for i, x in ipairs(vivas()) do if x == q then return i end end return nil end
QL.IsQuestFlaggedCompleted = function() return false end
QL.GetTitleForQuestID = function(q) return V.log[q] ~= nil and "Mision " .. q or nil end
QL.GetQuestDifficultyLevel = function() return 20 end
QL.GetInfo = function(i) local q = vivas()[i] return q and { questID = q, title = "Mision " .. q, isHeader = false, isHidden = false, level = 20 } or nil end

function V.Listo()
  PRUEBA_ENTRAR()
  V.N = AlfaNucleo
  V.M = NS_OF("Alfa_Mazmorras")
  V.D = V.M.D
  AlfaDatos.Cargar()
  A.RelojFiel()
  A.Seg(60)
  V.KEY = V.D.Clave(V.mapa)
  V.jefes = {}
  for _, j in ipairs(V.D.Jefes(V.KEY)) do if not j.rol then V.jefes[#V.jefes + 1] = j end end
  V.misiones = AlfaDatos.Mazmorra(V.mapa).misiones
end
local function cargar(inicial)
  FIRE_EVENT("PLAYER_ENTERING_WORLD", inicial or false, false) FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  A.Seg(10)
end
function V.Mirar() V.npc = 644 FIRE_EVENT("PLAYER_TARGET_CHANGED") A.Seg(1) end
function V.Entrar() FIRE_EVENT("PLAYER_LEAVING_WORLD") V.adentro = true cargar() V.Mirar() end
function V.Salir() FIRE_EVENT("PLAYER_LEAVING_WORLD") V.adentro = false cargar() end
-- Cerrar el juego `seg` segundos y volver a entrar (adentro o, si te sacó, afuera)
function V.Desconectar(seg, afuera)
  FIRE_EVENT("PLAYER_LEAVING_WORLD") FIRE_EVENT("PLAYER_LOGOUT")
  salto = salto + seg
  if afuera then V.adentro = false end
  cargar(true)
  if V.adentro then V.Mirar() end
end
function V.Pelea(seg, xp, oro)
  S.Combate(true) A.Seg(seg) S.Combate(false)
  if (xp or 0) > 0 then V.xp = V.xp + xp FIRE_EVENT("PLAYER_XP_UPDATE", "player") end
  if (oro or 0) > 0 then V.Monedas(oro) end
  A.Seg(2)
end
function V.Monedas(oro) FIRE_EVENT("LOOT_OPENED") V.oro = V.oro + oro FIRE_EVENT("PLAYER_MONEY") FIRE_EVENT("LOOT_CLOSED") end
function V.Botin(id, n)
  local link = ("|cnIQ1:|Hitem:%d::::::::20:1491:::::::::|h[Cosa]|h|r"):format(id)
  FIRE_EVENT("CHAT_MSG_LOOT", n and LOOT_ITEM_SELF_MULTIPLE:format(link, n) or LOOT_ITEM_SELF:format(link), "", "", "", "Lobato", "", 0, 0, "", 0, 0, "Player-1-00000001")
end
function V.Entregar(q, xp, plata)
  V.log[q] = nil
  FIRE_EVENT("QUEST_TURNED_IN", q, xp, plata) V.xp = V.xp + xp V.oro = V.oro + plata
  FIRE_EVENT("PLAYER_XP_UPDATE", "player") FIRE_EVENT("PLAYER_MONEY") FIRE_EVENT("QUEST_LOG_UPDATE")
  A.Seg(2)
end
function V.Vencer(i, xp)
  local j = V.jefes[i]
  V.npc = j.npc
  FIRE_EVENT("ENCOUNTER_START", j.encuentro, j.nombre or "Jefe", 1, 5)
  V.Pelea(30, xp or 1000)
  FIRE_EVENT("ENCOUNTER_END", j.encuentro, j.nombre or "Jefe", 1, 5, 1) FIRE_EVENT("BOSS_KILL", j.encuentro, j.nombre or "Jefe")
  A.Seg(3)
end
function V.Pagina()
  V.M.V.AbrirMazmorra(V.KEY, "resumen")
  TIEMPO_CORTO(1)
  local o = Alfa.UI and Alfa.UI.Options and Alfa.UI.Options.frame
  local t = o and table.concat(S.Textos(o), " | ") or ""
  if o then o:Hide() end
  return t
end
function V.Olvidar()
  local p = V.N.DatosPersonaje("mazmorras")
  p.vuelta, p.vueltaCerrada, p.vueltaAntes, p.vueltas, p.crono = nil, nil, nil, {}, {}
end