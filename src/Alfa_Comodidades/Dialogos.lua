-- Alfa - Comodidades: lo que se elige al hablar con un PNJ, con código propio (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- Una sola respuesta a GOSSIP_SHOW, en este orden (el primero que elige gana,
-- así nunca se eligen dos cosas):
--   1. qol.flightAutoOpen  un maestro de vuelo abre su mapa (MapaVuelo.lua)
--   2. qol.autoBind        (apagado) la posada del paso: tu piedra se vincula ahí
--   3. qol.stepGossip      en el PNJ de un objetivo del paso vivo: su opción
--                          (dialogo = gossipOptionID) o, para comprar o entrenar,
--                          abrir lo que vende o lo que enseña
--   4. qol.skipGossip      un PNJ sin misiones y con una sola opción: elegirla
-- Nunca con Mayús, ni mientras el PNJ tenga una misión que tomar o entregar
-- (eso va primero). Las opciones se reconocen por su ícono (nunca por su
-- texto): vuelo 132057, posada 132052, comerciante 132060, instructor 132058.
--
-- Cliente (GossipInfoDocumentation, GameDialogDefs.lua): C_GossipInfo.GetOptions,
-- SelectOption, SelectOptionByIndex, GetNumAvailableQuests, GetActiveQuests,
-- GetNumActiveQuests, ForceGossip; CONFIRM_BINDER(area) →
-- C_PlayerInteractionManager.ConfirmationInteraction(Enum.PlayerInteractionType.Binder).

local ADDON, M = ...
local N, L = M.N, M.L
local Ca, Pa = M.Calidad, M.Paso

local type, pcall, rawget, ipairs, format = type, pcall, rawget, ipairs, string.format

local Di = {}
M.Dialogos = Di

Di.VUELO, Di.POSADA, Di.VENDE, Di.ENSENA = 132057, 132052, 132060, 132058
local SERVICIO = { comprar = Di.VENDE, entrenar = Di.ENSENA }

local function G() local g = rawget(_G, "C_GossipInfo") return type(g) == "table" and g or nil end
local function opciones()
	local g = G()
	if not (g and g.GetOptions) then return {} end
	local ok, o = pcall(g.GetOptions)
	return ok and type(o) == "table" and o or {}
end
local function icono(o) return N.LeerNumero(o.overrideIconID) or N.LeerNumero(o.icon) end
local function pnj()
	local Cl = N.Cliente
	return Cl and Cl.IdPnj and Cl.IdPnj("npc") or nil
end

-- El PNJ tiene una misión que tomar o una lista para entregar.
function Di.HayMisiones()
	local g = G()
	if not g then return false end
	if g.GetNumAvailableQuests then
		local ok, n = pcall(g.GetNumAvailableQuests)
		if ok and (N.LeerNumero(n) or 0) > 0 then return true end
	end
	if g.GetActiveQuests then
		local ok, l = pcall(g.GetActiveQuests)
		for _, q in ipairs(ok and type(l) == "table" and l or {}) do
			if N.Leer(q.isComplete) == true then return true end
		end
	end
	return false
end

function Di.Elegir(o)
	local g = G()
	if not (g and type(o) == "table") then return false end
	local id = N.LeerNumero(o.gossipOptionID)
	if id and g.SelectOption then return pcall(g.SelectOption, id) end
	local i = N.LeerNumero(o.orderIndex)
	if i and g.SelectOptionByIndex then return pcall(g.SelectOptionByIndex, i) end
	return false
end

local function conIcono(lista, ic)
	for _, o in ipairs(lista) do if icono(o) == ic then return o end end
	return nil
end

---------------------------------------------------------------------------
-- 1. El maestro de vuelo
---------------------------------------------------------------------------
function Di.OpcionVuelo(lista)
	local o = conIcono(lista, Di.VUELO)
	if o then return o end
	local AD, id = rawget(_G, "AlfaDatos"), pnj()
	if #lista == 1 and id and type(AD) == "table" and AD.Info and (not AD.Listo or AD.Listo()) then
		local ok, info = pcall(AD.Info, id)
		if ok and type(info) == "table" and info.es and info.es.vuelos then return lista[1] end
	end
	return nil
end

local function vuelo(lista)
	local o = Di.OpcionVuelo(lista)
	local MV = M.MapaVuelo
	if MV then MV.MayusAlHablar(o ~= nil and Ca.Mayus()) end
	if not Ca.Activa("flightAutoOpen") or Ca.Mayus() or Di.HayMisiones() then return false end
	return o ~= nil and Di.Elegir(o)
end

---------------------------------------------------------------------------
-- 2. La posada del paso
---------------------------------------------------------------------------
local visto, conMayus, contestada

function Di.QuierePosada(id)
	if not id then return false end
	local paso = Pa.Actual()
	if not paso then return false end
	for _, o in ipairs(Pa.Abiertos(paso)) do
		if (o.tipo == "posada" or (o.tipo == "piedra" and o.fijar)) and (o.pnj == nil or o.pnj == id) then return true end
	end
	return false
end

local function posada(lista)
	if not Ca.Activa("autoBind") then return false end
	local id = pnj()
	visto, conMayus = id, Ca.Mayus()
	if conMayus or not Di.QuierePosada(id) or Di.HayMisiones() then return false end
	local o = conIcono(lista, Di.POSADA)
	return o ~= nil and Di.Elegir(o)
end

function Di.AlConfirmarPosada(_, area)
	if conMayus or Ca.Mayus() then return end
	local id = pnj() or visto
	if not Di.QuierePosada(id) then return end
	area = N.Leer(area)
	local Cl = N.Cliente
	if type(area) == "string" and Cl and Cl.Hogar and Cl.Hogar() == area then return end -- ya es tu hogar
	local P, E = rawget(_G, "C_PlayerInteractionManager"), rawget(_G, "Enum")
	local tipo = type(E) == "table" and type(E.PlayerInteractionType) == "table" and E.PlayerInteractionType.Binder
	if not (type(P) == "table" and P.ConfirmationInteraction and tipo) then return end
	-- En el mismo evento el juego pierde el primer vínculo: en el cuadro siguiente.
	N.Despues(0, function()
		if P.IsValidNPCInteraction then
			local ok, si = pcall(P.IsValidNPCInteraction, tipo)
			if ok and not si then return end
		end
		pcall(P.ConfirmationInteraction, tipo)
		if P.ClearInteraction then pcall(P.ClearInteraction, tipo) end
		Ca.CerrarCuadro("CONFIRM_BINDER")
		contestada = { area = type(area) == "string" and area or nil, cuando = GetTime() }
	end)
end

function Di.AlVincular()
	local c = contestada
	contestada = nil
	if not (c and GetTime() - c.cuando <= 5) then return end
	N.Imprimir(c.area and format(L["Tu piedra de hogar quedó en %s."], c.area) or L["Tu piedra de hogar quedó en esta posada."])
end

---------------------------------------------------------------------------
-- 3. Lo que pide el paso
---------------------------------------------------------------------------
local elegida

function Di.LoQuePide(lista, id)
	local paso = Pa.Actual()
	if not (paso and id) then return nil end
	local servicio
	for _, o in ipairs(Pa.Abiertos(paso)) do
		if o.pnj == id then
			if o.dialogo then
				for _, op in ipairs(lista) do
					if N.LeerNumero(op.gossipOptionID) == o.dialogo then return op end
				end
			elseif not servicio and SERVICIO[o.tipo] then
				servicio = SERVICIO[o.tipo]
			end
		end
	end
	return servicio and conIcono(lista, servicio) or nil
end

local function delPaso(lista)
	if not Ca.Activa("stepGossip") or Ca.Mayus() or Di.HayMisiones() then return false end
	local o = Di.LoQuePide(lista, pnj())
	if not o then return false end
	local clave = N.LeerNumero(o.gossipOptionID) or N.LeerNumero(o.orderIndex)
	if elegida == clave then return false end -- (una vez por ventana)
	elegida = clave
	return Di.Elegir(o)
end

---------------------------------------------------------------------------
-- 4. Una sola opción
---------------------------------------------------------------------------
function Di.Saltar(lista)
	if not Ca.Activa("skipGossip") or Ca.Mayus() then return false end
	local g = G()
	if not (g and g.SelectOptionByIndex) then return false end
	if Di.HayMisiones() then return false end
	if g.GetNumActiveQuests then
		local ok, n = pcall(g.GetNumActiveQuests)
		if ok and (N.LeerNumero(n) or 0) > 0 then return false end
	end
	if g.ForceGossip then
		local ok, f = pcall(g.ForceGossip)
		if ok and f then return false end
	end
	if #lista ~= 1 then return false end
	local o = lista[1]
	if N.Leer(o.selectOptionWhenOnlyOption) then return false end -- (el juego la elige solo)
	local st = N.LeerNumero(o.status)
	if st and st ~= 0 then return false end
	local i = N.LeerNumero(o.orderIndex)
	return i ~= nil and pcall(g.SelectOptionByIndex, i)
end

function Di.AlHablar()
	local lista = opciones()
	if vuelo(lista) then return "vuelo" end
	if posada(lista) then return "posada" end
	if delPaso(lista) then return "paso" end
	if Di.Saltar(lista) then return "saltar" end
	return nil
end

Ca.MientrasOn({ "flightAutoOpen", "autoBind", "stepGossip", "skipGossip" }, "GOSSIP_SHOW", function() Di.AlHablar() end)
Ca.MientrasOn({ "stepGossip" }, "GOSSIP_CLOSED", function() elegida = nil end)
Ca.MientrasOn({ "autoBind" }, "CONFIRM_BINDER", Di.AlConfirmarPosada)
Ca.MientrasOn({ "autoBind" }, "HEARTHSTONE_BOUND", Di.AlVincular)
