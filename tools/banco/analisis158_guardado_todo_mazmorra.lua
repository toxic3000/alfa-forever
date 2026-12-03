-- Análisis 1.5.8 (guardado): serie150_secretos.lua con TODO lo que el juego puede esconder en secreto (al azar) y al final el guardián.
-- banco: BANCO_SECRETOS=azar
-- banco: BANCO_SEMILLA=7
local EXTRA__ = { "UnitIsAFK", "UnitIsDND", "UnitOnTaxi", "UnitIsDeadOrGhost", "UnitIsDead", "UnitIsGhost",
  "UnitAffectingCombat", "UnitIsUnit", "UnitInRange", "UnitIsConnected", "UnitHealth", "UnitHealthMax",
  "UnitHealthPercent", "UnitPower", "UnitPowerMax", "UnitPowerPercent", "UnitPowerType", "UnitName", "UnitFullName",
  "UnitNameUnmodified", "GetUnitName", "UnitGUID", "UnitClass", "UnitClassBase", "UnitRace", "UnitSex", "UnitLevel",
  "UnitEffectiveLevel", "UnitCreatureType", "UnitCreatureFamily", "UnitClassification", "UnitGroupRolesAssigned",
  "UnitInRaid", "UnitIsGroupLeader", "UnitIsGroupAssistant", "UnitThreatSituation", "UnitDetailedThreatSituation",
  "UnitCastingInfo", "UnitChannelInfo", "UnitIsTapDenied", "UnitGetIncomingHeals", "GetUnitSpeed", "GetComboPoints",
  "GetRaidTargetIndex", "UnitCanAttack", "UnitCanAssist", "UnitIsFriend", "UnitIsEnemy", "UnitReaction", "UnitIsPVP",
  "UnitIsCharmed", "UnitPlayerControlled", "IsInInstance", "GetInstanceInfo", "UnitPosition", "GetPlayerFacing" }
local prender__ = SECRETOS_PRENDER
SECRETOS_PRENDER = function(nombres)
	local t, ya = {}, {}
	for _, n in ipairs(nombres or {}) do if not ya[n] then ya[n] = true t[#t + 1] = n end end
	for _, n in ipairs(EXTRA__) do if not ya[n] then ya[n] = true t[#t + 1] = n end end
	return prender__(t)
end
local function correr__(ruta)
	local f = assert(io.open(ruta, "rb")) local src = f:read("*a") f:close()
	local fn = assert(loadstring(src, "@" .. ruta:match("[^/]+$")))
	local ok, e = pcall(fn)
	if not ok then print("ERROR de la escena base: " .. tostring(e)) end
end
correr__("tools/banco/serie150_secretos.lua")
FIRE_EVENT("PLAYER_LEAVING_WORLD") FIRE_EVENT("PLAYER_LOGOUT")
print(("GUARDADO: respuestas que salieron en secreto: %d"):format(SECRETOS_AL_AZAR or 0))
correr__("tools/banco/analisis158_guardado_guardian.lua")
