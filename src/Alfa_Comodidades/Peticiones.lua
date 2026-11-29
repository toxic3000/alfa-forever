-- Alfa - Comodidades: lo que te piden otros jugadores (1.4.8). toxic3000 / La Jauría. GPL-3.0.
--
-- Invocaciones, resurrecciones, invitaciones a grupo y a hermandad y duelos,
-- con los ajustes de siempre. Cada evento se escucha solo mientras su ajuste
-- está prendido y Alfa la hace (Ca.MientrasOn): apagado no cuesta nada.
--   qol.acceptSummon          tomar una invocación, salvo en combate o si el juego
--                             no te deja moverte (las reglas de su botón). Mayús: preguntar.
--   qol.acceptResurrect       tomar una resurrección en cuanto el juego deja (la
--                             espera del cuerpo), salvo si quien te revive está en
--                             combate (esa la eliges tú) o en Hardcore. Mayús: preguntar.
--   qol.acceptPartyFriends    entrar al grupo de un amigo o alguien de tu hermandad,
--                             salvo que sea una revisión de rol o te saque de una cola.
--   qol.declinePartyStrangers rechazar las invitaciones a grupo de los demás.
--   qol.declineGuildInvites   rechazar las invitaciones a hermandad, salvo de amigos.
--   qol.declineDuels          rechazar los duelos, salvo de amigos y de tu hermandad.
-- Amigo: en tu lista (C_FriendList.IsFriend / GetFriendInfo), un personaje de un
-- amigo de Battle.net (C_BattleNet.GetGameAccountInfoByGUID) o de tu hermandad
-- (IsGuildMember, C_GuildInfo.MemberExistsByName).
-- Contestar por la API deja el cuadro del juego: se cierra en el cuadro
-- siguiente (Ca.CerrarCuadro; el de grupo con «inviteAccepted», como su botón,
-- porque al ocultarse rechaza si no). Con la interfaz de mando se deja.
-- Cliente: CONFIRM_SUMMON, RESURRECT_REQUEST, PARTY_INVITE_REQUEST,
-- GUILD_INVITE_REQUEST, DUEL_REQUESTED; C_SummonInfo.ConfirmSummon,
-- AcceptResurrect, AcceptGroup, DeclineGroup, DeclineGuild, CancelDuel,
-- PlayerCanTeleport, WillAcceptInviteRemoveQueues, GetCorpseRecoveryDelay,
-- ResurrectGetOfferer (documentación del juego, GameDialogDefs.lua).

local ADDON, M = ...
local N, L = M.N, M.L
local Ca = M.Calidad

local type, pcall, rawget, format = type, pcall, rawget, string.format

local Pe = {}
M.Peticiones = Pe

local function legible(v) return N.Leer(v) end
local function juego(nombre) local f = rawget(_G, nombre) return type(f) == "function" and f or nil end
local function llamar(nombre, ...)
	local f = juego(nombre)
	if not f then return nil end
	local ok, a, b = pcall(f, ...)
	if not ok then return nil end
	return legible(a), legible(b)
end
local function tabla(nombre) local t = rawget(_G, nombre) return type(t) == "table" and t or nil end
local function de(t, campo, ...)
	local f = t and t[campo]
	if type(f) ~= "function" then return nil end
	local ok, a, b = pcall(f, ...)
	if not ok then return nil end
	return legible(a), legible(b)
end
local function texto(v) v = legible(v) return type(v) == "string" and v ~= "" and v or nil end

---------------------------------------------------------------------------
-- Quién es amigo
---------------------------------------------------------------------------
local function porGuid(guid)
	if de(tabla("C_FriendList"), "IsFriend", guid) == true then return true end
	if de(tabla("C_BattleNet"), "GetGameAccountInfoByGUID", guid) then return true end
	return llamar("IsGuildMember", guid) == true
end

local function porNombre(nombre)
	if de(tabla("C_FriendList"), "GetFriendInfo", nombre) then return true end
	return de(tabla("C_GuildInfo"), "MemberExistsByName", nombre) == true
end

-- nombre: como lo da el evento ("Ana" o "Ana-Reino"); guid si se sabe.
function Pe.EsAmigo(nombre, guid)
	guid, nombre = texto(guid), texto(nombre)
	if guid and porGuid(guid) then return true end
	if not nombre then return false end
	if porNombre(nombre) then return true end
	local corto = nombre:match("^([^%-]+)%-")
	return corto and porNombre(corto) or false
end

local function enCombate(unidad) return llamar("UnitAffectingCombat", unidad) == true end
local function hardcore() return de(tabla("C_GameRules"), "IsHardcoreActive") == true end

---------------------------------------------------------------------------
-- Invocaciones
---------------------------------------------------------------------------
function Pe.TomarInvocacion()
	if not Ca.Activa("acceptSummon") or Ca.Mayus() then return false end
	if enCombate("player") then return false end
	if juego("PlayerCanTeleport") and llamar("PlayerCanTeleport") ~= true then return false end
	return true
end

function Pe.AlInvocar()
	local S = tabla("C_SummonInfo")
	if not (S and type(S.ConfirmSummon) == "function") or not Pe.TomarInvocacion() then return end
	local quien = texto(de(S, "GetSummonConfirmSummoner"))
	local donde = texto(de(S, "GetSummonConfirmAreaName"))
	if not pcall(S.ConfirmSummon) then return end
	Ca.CerrarCuadro("CONFIRM_SUMMON")
	if quien and donde then N.Imprimir(format(L["Acepté la invocación de %s a %s."], quien, donde))
	else N.Imprimir(L["Acepté la invocación."]) end
end
Ca.MientrasOn("acceptSummon", "CONFIRM_SUMMON", Pe.AlInvocar)

---------------------------------------------------------------------------
-- Resurrecciones
---------------------------------------------------------------------------
local generacion = 0
local function olvidarResurreccion() generacion = generacion + 1 end

function Pe.TomarResurreccion(quien)
	if not Ca.Activa("acceptResurrect") or Ca.Mayus() then return false end
	if hardcore() then return false end
	if quien and enCombate(quien) then return false end
	return true
end

local function aceptar(quien, gen)
	if gen ~= generacion then return end
	-- La oferta pudo irse o cambiar por otra: nunca se acepta otra con lo de antes.
	if not quien or texto(llamar("ResurrectGetOfferer")) ~= quien then return end
	local espera = N.LeerNumero(llamar("GetCorpseRecoveryDelay"))
	if not espera or espera > 0 then return end
	if not Pe.TomarResurreccion(quien) or not juego("AcceptResurrect") then return end
	olvidarResurreccion()
	if not pcall(juego("AcceptResurrect")) then return end
	N.Imprimir(format(L["Acepté la resurrección de %s."], quien))
end

function Pe.AlResucitar(_, quien)
	olvidarResurreccion()
	quien = texto(quien)
	if not Pe.TomarResurreccion(quien) then return end
	-- El botón del juego espera lo que tarda en poder recuperarse el cuerpo.
	local espera = N.LeerNumero(llamar("GetCorpseRecoveryDelay"))
	if not espera then return end
	local gen = generacion
	if espera > 0 then N.Despues(espera + 0.1, function() aceptar(quien, gen) end)
	else aceptar(quien, gen) end
end
Ca.MientrasOn("acceptResurrect", "RESURRECT_REQUEST", Pe.AlResucitar)
for _, ev in ipairs({ "PLAYER_ALIVE", "PLAYER_UNGHOST", "PLAYER_DEAD", "PLAYER_LOGOUT" }) do
	N.Evento(ev, olvidarResurreccion)
end
N.Escuchar("SETTING_CHANGED", function(ruta)
	if (ruta == "qol.acceptResurrect" or ruta == "qol" or ruta == "") and not Ca.Activa("acceptResurrect") then olvidarResurreccion() end
end)

---------------------------------------------------------------------------
-- Invitaciones a grupo
---------------------------------------------------------------------------
-- -> "aceptar", "rechazar" o nil (preguntar). rol: una revisión de rol del buscador.
function Pe.RespuestaGrupo(nombre, guid, rol)
	if Pe.EsAmigo(nombre, guid) then
		if not Ca.Activa("acceptPartyFriends") or Ca.Mayus() or rol then return nil end
		if llamar("WillAcceptInviteRemoveQueues") == true then return nil end
		return "aceptar"
	end
	if Ca.Activa("declinePartyStrangers") then return "rechazar" end
	return nil
end

function Pe.AlInvitarGrupo(_, nombre, tanque, sanador, dano, _, _, guid)
	nombre = texto(nombre)
	local rol = legible(tanque) or legible(sanador) or legible(dano)
	local r = Pe.RespuestaGrupo(nombre, guid, rol and true or false)
	if r == "aceptar" and juego("AcceptGroup") then
		if not pcall(juego("AcceptGroup")) then return end
		Ca.CerrarCuadro("PARTY_INVITE", "inviteAccepted")
		N.Imprimir(format(L["Entré al grupo de %s."], nombre or "?"))
	elseif r == "rechazar" and juego("DeclineGroup") then
		if not pcall(juego("DeclineGroup")) then return end
		Ca.CerrarCuadro("PARTY_INVITE")
		N.Imprimir(format(L["Rechacé la invitación al grupo de %s."], nombre or "?"))
	end
end
Ca.MientrasOn({ "acceptPartyFriends", "declinePartyStrangers" }, "PARTY_INVITE_REQUEST", Pe.AlInvitarGrupo)

---------------------------------------------------------------------------
-- Invitaciones a hermandad
---------------------------------------------------------------------------
function Pe.RechazarHermandad(quien)
	return Ca.Activa("declineGuildInvites") and not Pe.EsAmigo(quien) or false
end

function Pe.AlInvitarHermandad(_, quien, hermandad)
	quien, hermandad = texto(quien), texto(hermandad)
	if not (Pe.RechazarHermandad(quien) and juego("DeclineGuild")) then return end
	if not pcall(juego("DeclineGuild")) then return end
	N.Despues(0, function()
		local f = rawget(_G, "GuildInviteFrame")
		if type(f) == "table" and f.IsShown and f:IsShown() and not (N.MandoActivo and N.MandoActivo()) then f:Hide() end
	end)
	N.Imprimir(format(L["Rechacé la invitación a %s."], hermandad or quien or "?"))
end
Ca.MientrasOn("declineGuildInvites", "GUILD_INVITE_REQUEST", Pe.AlInvitarHermandad)

---------------------------------------------------------------------------
-- Duelos
---------------------------------------------------------------------------
function Pe.RechazarDuelo(quien)
	return Ca.Activa("declineDuels") and not Pe.EsAmigo(quien) or false
end

function Pe.AlDuelo(_, quien)
	quien = texto(quien)
	if not (Pe.RechazarDuelo(quien) and juego("CancelDuel")) then return end
	if not pcall(juego("CancelDuel")) then return end
	Ca.CerrarCuadro("DUEL_REQUESTED")
	N.Imprimir(quien and format(L["Rechacé el duelo de %s."], quien) or L["Rechacé un duelo."])
end
Ca.MientrasOn("declineDuels", "DUEL_REQUESTED", Pe.AlDuelo)
