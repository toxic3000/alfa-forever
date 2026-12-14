-- Alfa - Comodidades: pequeños ajustes del juego (1.4.8). toxic3000 / La Jauría. GPL-3.0.
--
-- Cada uno no hace nada mientras su ajuste está apagado, y solo cuando Alfa
-- la hace (Calidad.lua, Ca.Manda):
--   qol.instantQuestText  la variable del juego «instantQuestText» (el texto de
--                         las misiones sale entero de una vez). Al prenderlo se
--                         guarda la tuya (AlfaCharDB.qol.instantPrev, el lugar
--                         de siempre) y se pone "1"; al apagarlo vuelve la tuya.
--                         Un cliente sin esa variable se deja en paz.
--   qol.fastLoot          con el botín automático (autoLootDefault, al revés con
--                         su tecla), se toma todo de una vez.
--   qol.hideErrors        calla los avisos rojos de siempre en combate («No hay
--                         suficiente ira», «Fuera de alcance», recargas) con
--                         UIErrorsFrame:SetMessageTypeEnabled; al apagarlo vuelven
--                         justo los que se callaron. Con la interfaz de mando no.
--   qol.autoReleasePvP    en un campo de batalla, liberar el espíritu al morir,
--                         salvo que puedas revivir solo, alguien te ofrezca
--                         resurrección o estés en Hardcore. Mayús: quedarte.
--   qol.hideQuestTracker  esconde el seguimiento de misiones del juego
--                         (ObjectiveTrackerFrame) y lo vuelve a esconder cada vez
--                         que el juego lo muestra; al apagarlo se lo devuelve
--                         (su Update lo muestra si tiene algo). Si otro addon lo
--                         protegió, espera al fin del combate. Con mando no.
-- Cliente: C_CVar.GetCVar / SetCVar, GetNumLootItems, LootSlot,
-- IsModifiedClick("AUTOLOOTTOGGLE"), LE_GAME_ERR_*, C_PvP.IsBattleground,
-- C_DeathInfo.GetSelfResurrectOptions, ResurrectGetOfferer, RepopMe.

local ADDON, M = ...
local N, L = M.N, M.L
local Ca = M.Calidad

local type, pcall, rawget, pairs = type, pcall, rawget, pairs

local Ju = {}
M.Juego = Ju

local function legible(v) return N.Leer(v) end
local function tabla(nombre) local t = rawget(_G, nombre) return type(t) == "table" and t or nil end
local function juego(nombre) local f = rawget(_G, nombre) return type(f) == "function" and f or nil end
local function mando() return N.MandoActivo and N.MandoActivo() and true or false end

local function reaccionar(claves, fn)
	local set = {}
	for _, k in ipairs(claves) do set["qol." .. k] = true end
	N.Escuchar("SETTING_CHANGED", function(ruta)
		if ruta == "" or ruta == "qol" or set[ruta] then fn() end
	end)
end

---------------------------------------------------------------------------
-- Texto instantáneo
---------------------------------------------------------------------------
local CVAR = "instantQuestText"

function Ju.AplicarTexto()
	if not Ca.Manda("instantQuestText") then return end
	local actual = M.LeerCVar(CVAR)
	if actual == nil then return end
	local q = Ca.Estado()
	if Ca.On("instantQuestText") then
		if tostring(actual) ~= "1" then
			if q.instantPrev == nil then q.instantPrev = tostring(actual) end
			M.PonerCVar(CVAR, "1")
		end
	elseif q.instantPrev ~= nil then
		M.PonerCVar(CVAR, q.instantPrev)
		q.instantPrev = nil
	end
end

---------------------------------------------------------------------------
-- Botín rápido
---------------------------------------------------------------------------
local ultimoBotin = -1

local function botinAutomatico()
	local si = tostring(M.LeerCVar("autoLootDefault") or "0") == "1"
	local mod = juego("IsModifiedClick")
	if mod then
		local ok, cambia = pcall(mod, "AUTOLOOTTOGGLE")
		if ok and legible(cambia) == true then si = not si end
	end
	return si
end

function Ju.AlBotin(_, auto)
	if not Ca.Activa("fastLoot") then return end
	auto = legible(auto)
	if auto == nil then auto = botinAutomatico() end
	if not auto then return end
	local t = GetTime and GetTime() or 0
	if t - ultimoBotin < 0.3 then return end -- LOOT_READY puede repetirse por un mismo cuerpo
	ultimoBotin = t
	local cuantos, tomar = juego("GetNumLootItems"), juego("LootSlot")
	if not (cuantos and tomar) then return end
	local ok, n = pcall(cuantos)
	n = ok and N.LeerNumero(n) or 0
	for ranura = n, 1, -1 do pcall(tomar, ranura) end
end
Ca.MientrasOn("fastLoot", "LOOT_READY", Ju.AlBotin)

---------------------------------------------------------------------------
-- Los avisos rojos del combate
---------------------------------------------------------------------------
-- Los LE_GAME_ERR_* que usa el UIErrorsFrame del juego; uno que el cliente no
-- tiene se salta.
Ju.ERRORES = {
	"ABILITY_COOLDOWN", "SPELL_COOLDOWN", "ITEM_COOLDOWN", "SPELL_FAILED_ANOTHER_IN_PROGRESS",
	"OUT_OF_RAGE", "OUT_OF_ENERGY", "OUT_OF_MANA", "OUT_OF_FOCUS", "OUT_OF_COMBO_POINTS", "OUT_OF_POWER_DISPLAY",
	"OUT_OF_RANGE", "SPELL_OUT_OF_RANGE", "GENERIC_NO_VALID_TARGETS",
}
local callados = {} -- tipo -> true: los que calló Alfa

function Ju.AplicarErrores()
	local f = rawget(_G, "UIErrorsFrame")
	if mando() or not (type(f) == "table" and f.SetMessageTypeEnabled) then return end
	if Ca.Activa("hideErrors") then
		local lista = tabla("BLACK_LISTED_MESSAGE_TYPES")
		for _, nombre in ipairs(Ju.ERRORES) do
			local t = rawget(_G, "LE_GAME_ERR_" .. nombre)
			if t ~= nil and not callados[t] and not (lista and lista[t]) then
				if pcall(f.SetMessageTypeEnabled, f, t, false) then callados[t] = true end
			end
		end
	else
		for t in pairs(callados) do
			pcall(f.SetMessageTypeEnabled, f, t, true)
			callados[t] = nil
		end
	end
end
function Ju.Callados() return callados end

---------------------------------------------------------------------------
-- Liberar en los campos de batalla
---------------------------------------------------------------------------
function Ju.LiberarEnJcJ()
	if not Ca.Activa("autoReleasePvP") or Ca.Mayus() then return false end
	local P = tabla("C_PvP")
	if not (P and type(P.IsBattleground) == "function") then return false end
	local ok, campo = pcall(P.IsBattleground)
	if not ok or legible(campo) ~= true then return false end
	local R = tabla("C_GameRules")
	if R and type(R.IsHardcoreActive) == "function" then
		local okH, hc = pcall(R.IsHardcoreActive)
		if okH and legible(hc) == true then return false end
	end
	local D = tabla("C_DeathInfo")
	if D and type(D.GetSelfResurrectOptions) == "function" then
		local okD, propias = pcall(D.GetSelfResurrectOptions)
		if okD and type(propias) == "table" and #propias > 0 then return false end
	end
	local oferta = juego("ResurrectGetOfferer")
	if oferta then
		local okO, quien = pcall(oferta)
		if okO and legible(quien) then return false end
	end
	return true
end

Ca.MientrasOn("autoReleasePvP", "PLAYER_DEAD", function()
	local liberar = juego("RepopMe")
	if liberar and Ju.LiberarEnJcJ() then pcall(liberar) end
end)

---------------------------------------------------------------------------
-- El seguimiento de misiones del juego
---------------------------------------------------------------------------
local escondido, enganchado = false, false

-- 1.7.7 (mejora 4): «Ocultar el seguimiento del juego» y «En mazmorras: Ocultar» (la guía de Alfa) eran buenos por
-- separado y juntos dejaban la mazmorra sin ninguna lista. Dentro de una, si el recuadro de Alfa no está a la vista
-- (lo guardó la mazmorra o lo cerraste), vuelve el del juego, con solo las misiones de ahí (MisionesMazmorra.lua);
-- al salir, o si abres el recuadro adentro, se esconde otra vez. Afuera, nada cambia.
local function sinListaAdentro()
	local Cc = N.Cliente
	if not (Cc and Cc.EnInstancia and Cc.EnInstancia()) then return false end
	local R = rawget(_G, "AlfaRuta")
	if type(R) ~= "table" or type(R.RecuadroVisible) ~= "function" then return false end
	return not R.RecuadroVisible()
end
Ju.SinListaAdentro = sinListaAdentro

local function aplicarSeguimiento()
	local f = rawget(_G, "ObjectiveTrackerFrame")
	if not (type(f) == "table" and f.Hide) then return end
	-- Con la interfaz de mando su recorrido empieza ahí: no se toca.
	if Ca.Activa("hideQuestTracker") and not mando() and not sinListaAdentro() then
		if not enganchado and N.Kit and N.Kit.Enganchar then
			enganchado = true
			N.Kit.Enganchar(f, "OnShow", function() if escondido then Ju.AplicarSeguimiento() end end)
		end
		escondido = true
		if f:IsShown() then f:Hide() end
	elseif escondido then
		escondido = false
		if f.Show and not f:IsShown() then f:Show() end
		if f.Update then pcall(f.Update, f) end
	end
end

function Ju.AplicarSeguimiento()
	if not Ca.Manda("hideQuestTracker") then return end
	local f = rawget(_G, "ObjectiveTrackerFrame")
	-- 1.7.7 (barras): es un marco administrado de la derecha (junto a las barras de acción): esconderlo en plena pelea,
	-- aunque no sea protegido, contamina su acomodo. En pelea espera a que termine, como todo lo de Alfa.
	if (InCombatLockdown and InCombatLockdown()) or (type(f) == "table" and f.IsProtected and f:IsProtected()) then
		N.FueraDeCombate("comodidades.seguimiento", aplicarSeguimiento)
	else
		aplicarSeguimiento()
	end
end
function Ju.Escondido() return escondido end

---------------------------------------------------------------------------
-- Al entrar y al cambiar un ajuste. El texto instantáneo va un momento
-- después de entrar: así, si el motor también mira su variable al entrar,
-- lo de Alfa queda al final.
---------------------------------------------------------------------------
N.AlConectar(function()
	N.Despues(0, Ju.AplicarTexto)
	Ju.AplicarErrores()
	Ju.AplicarSeguimiento()
end)
reaccionar({ "instantQuestText" }, function() Ju.AplicarTexto() end)
reaccionar({ "hideErrors" }, function() Ju.AplicarErrores() end)
reaccionar({ "hideQuestTracker" }, function() Ju.AplicarSeguimiento() end)
-- 1.7.7 (mejora 4): el recuadro de Alfa se abrió o se guardó; entraste o saliste de una mazmorra.
N.Escuchar("ALFA_RECUADRO", function() Ju.AplicarSeguimiento() end)
N.Evento("PLAYER_ENTERING_WORLD", function() N.Despues(0.5, Ju.AplicarSeguimiento) end)
