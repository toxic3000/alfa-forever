-- Análisis 1.5.8 (guardado): los eventos del juego con sus datos EN SECRETO
-- (nombres de quien habla, jefes, botín...), dentro de una mazmorra, y al final
-- el guardián de las variables guardadas. Las demás escenas solo vuelven
-- secretas las funciones (SECRETOS_PRENDER); aquí lo secreto llega por el evento.
-- banco: BANCO_SECRETOS=azar
local N = AlfaNucleo
PRUEBA_ENTRAR()
IsInInstance = function() return true, "party" end
GetInstanceInfo = function() return "Las Minas de la Muerte", "party", 1, "Normal", 5, 0, false, 36, 5 end
IsInGroup = function() return true end
GetNumGroupMembers = function() return 5 end
FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
RUN_TIMERS(3)

local S = os.getenv("GUARDADO_CLARO") and function(v) return v end or SECRETO
local antes = #ERRORS
local function ev(nombre, ...)
	local ok, e = pcall(FIRE_EVENT, nombre, ...)
	if not ok then print("GUARDADO: el evento " .. nombre .. " tronó: " .. tostring(e)) end
end
for vuelta = 1, 3 do
	ev("ENCOUNTER_START", S(1144), S("Rhahk'Zor"), S(1), S(5))
	ev("UNIT_SPELLCAST_START", "boss1", S("Cast-3-1-1-1-1"), S(6253))
	ev("CHAT_MSG_MONSTER_YELL", S("¡Van Cleef paga bien!"), S("Rhahk'Zor"), "", "", S("Rhahk'Zor"))
	ev("CHAT_MSG_PARTY", S("¡vamos!"), S("Compa1-Reino"), "", "", S("Compa1"), "", 0, 0, "", 0, 1, S("Player-1-0001"))
	ev("CHAT_MSG_SAY", S("hola"), S("Otro-Reino"), "", "", S("Otro"), "", 0, 0, "", 0, 2, S("Player-1-0002"))
	ev("CHAT_MSG_WHISPER", S("hola lobo"), S("Otro-Reino"), "", "", S("Otro"), "", 0, 0, "", 0, 3, S("Player-1-0002"))
	ev("CHAT_MSG_GUILD", S("¿quién va?"), S("Lobo-Reino"), "", "", S("Lobo"), "", 0, 0, "", 0, 4, S("Player-1-0003"))
	ev("CHAT_MSG_SYSTEM", S("Compa2 se une al grupo."))
	ev("CHAT_MSG_LOOT", S("Compa1 recibe botín: [Hacha]."), "", "", "", S("Compa1"))
	ev("CHAT_MSG_COMBAT_XP_GAIN", S("Rhahk'Zor muere, ganas 300 de experiencia."))
	ev("ENCOUNTER_END", S(1144), S("Rhahk'Zor"), S(1), S(5), S(1))
	ev("BOSS_KILL", S(1144), S("Rhahk'Zor"))
	ev("PARTY_INVITE_REQUEST", S("Otro"), false, false, false, false, false, S("Player-1-0002"))
	ev("GROUP_ROSTER_UPDATE")
	ev("PLAYER_TARGET_CHANGED")
	ev("UPDATE_MOUSEOVER_UNIT")
	ev("LOOT_OPENED", false)
	ev("CHAT_MSG_MONEY", S("Recibes 1 de oro."))
	RUN_TIMERS(4)
end
FIRE_EVENT("PLAYER_LEAVING_WORLD")
FIRE_EVENT("PLAYER_LOGOUT")
print(("GUARDADO: %d errores de Lua con eventos secretos"):format(#ERRORS - antes))
local f = assert(io.open("tools/banco/analisis158_guardado_guardian.lua", "rb")) local src = f:read("*a") f:close()
assert(loadstring(src, "@analisis158_guardado_guardian.lua"))()
