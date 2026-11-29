-- Alfa - Comodidades: la tecla del paso también habla, despoja y acepta (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- Con qol.stepInteract (apagado de fábrica): la tecla del paso (la que tenga
-- «CLICK AlfaStepButton:LeftButton») hace lo que toca en ese momento en vez de
-- su acción de siempre:
--   * con la ventana de una misión del paso abierta: aceptarla, «Continuar» o
--     entregarla (si hay varias recompensas para elegir, eliges tú);
--   * con un PNJ del paso como blanco, o el cadáver de uno de sus bichos:
--     «Interactuar con el blanco» (hablarle, despojarlo).
-- Lo hace con teclas prestadas del juego (SetOverrideBinding sobre la tecla
-- del paso), solo fuera de combate y nunca con la interfaz de mando. Al
-- dejar de tocar, la tecla vuelve a su acción. Necesita la tecla del juego
-- «Interactuar con el blanco» (BINDING_NAME_INTERACTTARGET).

local ADDON, M = ...
local N = M.N
local Ca, Pa = M.Calidad, M.Paso

local type, ipairs, pairs, rawget, concat = type, ipairs, pairs, rawget, table.concat

local TP = {}
M.TeclaPaso = TP

local TECLA = "CLICK AlfaStepButton:LeftButton"
local BOTON_MISION = { aceptar = "QuestFrameAcceptButton", continuar = "QuestFrameCompleteButton", entregar = "QuestFrameCompleteQuestButton" }
local PNJ = { aceptar = true, entregar = true, hablar = true, entrenar = true, comprar = true, posada = true }

local ventana, ventanaMision -- "detalle" | "progreso" | "completa", y su misión

local function leer(v) return N.Leer(v) end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function conMando()
	local f = N.MandoActivo
	return type(f) == "function" and f() == true
end

local function abierto(prueba)
	local paso = Pa.Actual()
	if not paso then return nil end
	for _, o in ipairs(Pa.Abiertos(paso)) do
		if prueba(o) then return o end
	end
	return nil
end

-- -> "aceptar" | "continuar" | "entregar" | "interactuar" | nil
function TP.Etapa()
	if not (Ca.Activa("stepInteract") and rawget(_G, "BINDING_NAME_INTERACTTARGET")) or conMando() then return nil end
	if not Pa.Actual() then return nil end
	if ventana then
		local q = ventanaMision
		if ventana == "detalle" then
			return abierto(function(o) return o.tipo == "aceptar" and o.mision == q end) and "aceptar" or nil
		end
		if not abierto(function(o) return o.tipo == "entregar" and o.mision == q end) then return nil end
		if ventana == "progreso" then return "continuar" end
		local n = GetNumQuestChoices and leer(GetNumQuestChoices()) or 0
		return (n or 0) <= 1 and "entregar" or nil
	end
	if not (UnitExists and leer(UnitExists("target"))) or (UnitIsPlayer and leer(UnitIsPlayer("target"))) then return nil end
	local nombre = leer(UnitName and UnitName("target"))
	if UnitIsDead and leer(UnitIsDead("target")) then
		local Bt = M.Botones
		local lista = Bt and Bt.Nombres and Bt.Nombres(Pa.Actual()) or {}
		for i = 1, #lista do
			if nombre and lista[i] == nombre then return "interactuar" end
		end
		return nil
	end
	if UnitCanAttack and leer(UnitCanAttack("player", "target")) then return nil end
	local Cl = N.Cliente or {}
	local npc = Cl.IdPnj and Cl.IdPnj("target")
	return abierto(function(o)
		return PNJ[o.tipo] and ((npc ~= nil and o.pnj == npc) or (nombre ~= nil and o.nombre == nombre))
	end) and "interactuar" or nil
end

local firma = ""
local function aplicar(etapa)
	local b = rawget(_G, "AlfaStepButton")
	if not b then return end
	local teclas = { GetBindingKey and GetBindingKey(TECLA) }
	local f = etapa and (etapa .. "\n" .. concat(teclas, "\n")) or ""
	if f == firma then return end
	N.FueraDeCombate("comodidades.teclaPaso", function()
		firma = f
		if ClearOverrideBindings then ClearOverrideBindings(b) end
		if not etapa then return end
		for _, k in ipairs(teclas) do
			if etapa == "interactuar" then
				SetOverrideBinding(b, true, k, "INTERACTTARGET")
			elseif rawget(_G, BOTON_MISION[etapa]) then
				SetOverrideBindingClick(b, true, k, BOTON_MISION[etapa], "LeftButton")
			end
		end
	end)
end
TP.Aplicar = aplicar

local function pronto()
	if enCombate() then return end
	N.UnaSiNo("comodidades.teclaPaso", 0, function() M.Seguro(function() aplicar(TP.Etapa()) end) end)
end
TP.Pronto = pronto

for ev, que in pairs({ QUEST_DETAIL = "detalle", QUEST_PROGRESS = "progreso", QUEST_COMPLETE = "completa", QUEST_FINISHED = false }) do
	N.Evento(ev, function()
		ventana = que or nil
		ventanaMision = que and GetQuestID and leer(GetQuestID()) or nil
		pronto()
	end)
end
for _, ev in ipairs({ "PLAYER_TARGET_CHANGED", "PLAYER_REGEN_ENABLED", "UPDATE_BINDINGS", "LOOT_CLOSED" }) do
	N.Evento(ev, pronto)
end
Pa.AlCambiar(pronto)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == "qol.stepInteract" or ruta == "qol" or ruta == "" then pronto() end
end)
