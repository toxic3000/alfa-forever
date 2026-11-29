-- Alfa - Comodidades: vender lo gris y reparar al hablar con un comerciante (1.4.8). toxic3000 / La Jauría. GPL-3.0.
--
-- Ajustes de siempre: qol.sellJunk (vender), qol.autoRepair (reparar) y
-- qol.repairGuild (primero con el banco de la hermandad, si tu rango puede).
-- Solo cuando Alfa la hace (Calidad.lua, Ca.Manda): si no, el motor.
--
-- Al abrir un comerciante (MERCHANT_SHOW), con Mayús apretada no se hace
-- nada. Se leen todas las bolsas (la de componentes también) y se vende lo
-- gris con precio y lo marcado como basura (Marcas.lua), de cualquier calidad;
-- nunca lo marcado para guardar, lo que otro módulo protege (Ca.Proteger), un
-- objeto de misión o que empieza una misión, ni lo que una misión de tu
-- bitácora pide juntar (los datos de Alfa, AlfaDatos.Mision). Va de POR_VEZ en
-- POR_VEZ casillas cada CADA segundos (el servidor frena las ráfagas) y cada
-- casilla se vuelve a leer justo antes: si moviste algo, no se vende otra cosa.
-- Luego repara (lo vendido ayuda a pagar): con el banco de la hermandad, como
-- el botón del juego (RepairAllItems(true): el banco paga lo que tu rango
-- deja y el resto tú; el juego no dice antes cuánto hay en el banco); si no,
-- solo si te alcanza. Al final, una línea en el chat con lo que pasó.
--
-- Cliente (ContainerDocumentation, MerchantFrame.lua): C_Container.
-- GetContainerNumSlots / GetContainerItemInfo / GetContainerItemQuestInfo /
-- UseContainerItem, C_Item.GetItemInfo (precio de venta, 11.º valor),
-- CanMerchantRepair, GetRepairAllCost, RepairAllItems, CanGuildBankRepair, GetMoney.
--
--   Me.Basura(bolsa, ranura) -> id, cantidad, precio c/u | nil
--   Me.Visita() -> { vendidas, ganado, reparado, conHermandad } (la última)
--   Me.Ocupado() -> bool   (1.5.0) aún vende: lo del paso se compra al terminar

local ADDON, M = ...
local N, L = M.N, M.L
local Ca = M.Calidad

local type, pcall, rawget, tonumber, format = type, pcall, rawget, tonumber, string.format

local Me = {}
M.Mercader = Me

local POR_VEZ, CADA = 6, 0.2
local RELOJ = "comodidades.vender"

local function num(v) return N.LeerNumero(v) end
local function si(v) return N.Leer(v) == true end
local function cont() local C = rawget(_G, "C_Container") return type(C) == "table" and C or nil end
local function juego(nombre) local f = rawget(_G, nombre) return type(f) == "function" and f or nil end

local function precioVenta(id)
	local CI = rawget(_G, "C_Item")
	local f = (type(CI) == "table" and CI.GetItemInfo) or juego("GetItemInfo")
	if type(f) ~= "function" then return nil end
	local ok, _, _, _, _, _, _, _, _, _, _, venta = pcall(f, id)
	return ok and num(venta) or nil
end

---------------------------------------------------------------------------
-- Lo que piden juntar las misiones de tu bitácora (se arma una vez por visita
-- y solo si hay algo que vender).
---------------------------------------------------------------------------
local pedidas -- id -> true | nil (sin armar)

local function armarPedidas()
	pedidas = {}
	local AD = rawget(_G, "AlfaDatos")
	local Cl = N.Cliente
	if not (type(AD) == "table" and type(AD.Mision) == "function" and Cl and Cl.MisionesDelDiario) then return pedidas end
	if InCombatLockdown and InCombatLockdown() then return pedidas end -- (los datos nunca se cargan en combate)
	local ok, lista = pcall(Cl.MisionesDelDiario)
	if not ok or type(lista) ~= "table" then return pedidas end
	for _, q in ipairs(lista) do
		local okM, m = pcall(AD.Mision, q)
		if okM and type(m) == "table" then
			local o = type(m.objetivos) == "table" and m.objetivos or {}
			for i = 1, #o - 1, 3 do
				if o[i] == 2 and type(o[i + 1]) == "number" and o[i + 1] > 0 then pedidas[o[i + 1]] = true end
			end
			for _, x in ipairs(type(m.entregaObj) == "table" and m.entregaObj or {}) do
				if type(x) == "number" then pedidas[x] = true end
			end
		end
	end
	return pedidas
end

local function pedida(id)
	return (pedidas or armarPedidas())[id] == true
end

-- Un objeto de misión (o que empieza una).
local function deMision(C, bolsa, ranura)
	if not C.GetContainerItemQuestInfo then return false end
	local ok, info = pcall(C.GetContainerItemQuestInfo, bolsa, ranura)
	if not ok or type(info) ~= "table" then return false end
	return si(info.isQuestItem) or (num(info.questID) or 0) > 0
end

-- Una casilla con algo que se vende como basura: -> id, cantidad, precio c/u.
function Me.Basura(bolsa, ranura)
	local C = cont()
	if not (C and C.GetContainerItemInfo) then return nil end
	local ok, info = pcall(C.GetContainerItemInfo, bolsa, ranura)
	if not ok or type(info) ~= "table" then return nil end
	if si(info.isLocked) or si(info.hasNoValue) then return nil end
	local id = num(info.itemID)
	if not id then return nil end
	if Ca.Protegido(id) then return nil end
	local calidad = num(info.quality)
	if calidad ~= 0 and Ca.Marca(id) ~= "junk" then return nil end
	if deMision(C, bolsa, ranura) then return nil end
	if pedida(id) then return nil end
	local precio = precioVenta(id)
	if not precio or precio <= 0 then return nil end
	return id, num(info.stackCount) or 1, precio
end

---------------------------------------------------------------------------
-- La visita
---------------------------------------------------------------------------
local abierto = false
local cola, ci, cn = {}, 1, 0 -- bolsa, ranura, id, ... (de tres en tres)
local vendidas, ganado = 0, 0
local ultima = {}

local function parar() N.Quitar(RELOJ) end

local function dinero(c) return N.Dinero(c) end

local function reparar()
	if not (Ca.Activa("autoRepair") and abierto) then return end
	local puede, costo, reparar = juego("CanMerchantRepair"), juego("GetRepairAllCost"), juego("RepairAllItems")
	if not (puede and costo and reparar) then return end
	local okP, sePuede = pcall(puede)
	if not okP or not si(sePuede) then return end
	local okC, c, hace = pcall(costo)
	c = okC and num(c) or nil
	if not (c and c > 0) or not si(hace) then return end
	local hermandad = false
	if Ca.On("repairGuild") then
		local g = juego("CanGuildBankRepair")
		local okG, sg = pcall(g or function() return false end)
		hermandad = okG and si(sg)
	end
	if not hermandad then
		local m = juego("GetMoney")
		local okM, oro = pcall(m or function() return 0 end)
		oro = okM and num(oro) or 0
		if oro < c then
			N.Imprimir(format(L["No te alcanza para reparar (%s)."], dinero(c)))
			return
		end
	end
	if not pcall(reparar, hermandad) then return end
	ultima.reparado, ultima.conHermandad = c, hermandad
	N.Imprimir(format(hermandad and L["Reparé tu equipo por %s, primero con el banco de la hermandad."] or L["Reparé tu equipo por %s."], dinero(c)))
end

local function terminar()
	parar()
	if vendidas > 0 then
		local f = vendidas == 1 and L["Vendí %d cosa que no te servía por %s."] or L["Vendí %d cosas que no te servían por %s."]
		N.Imprimir(format(f, vendidas, dinero(ganado)))
	end
	ultima.vendidas, ultima.ganado = vendidas, ganado
	vendidas, ganado, ci, cn = 0, 0, 1, 0
	if abierto and not Ca.Mayus() then reparar() end
end

local function paso()
	if not abierto then return parar() end
	if not Ca.Activa("sellJunk") or Ca.Mayus() then return terminar() end
	local C = cont()
	local hechas = 0
	while ci <= cn and hechas < POR_VEZ do
		local bolsa, ranura, quiere = cola[ci], cola[ci + 1], cola[ci + 2]
		ci = ci + 3
		local id, cuantas, precio = Me.Basura(bolsa, ranura)
		if id and id == quiere and C and C.UseContainerItem and pcall(C.UseContainerItem, bolsa, ranura) then
			vendidas = vendidas + cuantas
			ganado = ganado + cuantas * precio
			hechas = hechas + 1
		end
	end
	if ci > cn then terminar() end
end

function Me.AlAbrir()
	parar()
	abierto = true
	vendidas, ganado, ci, cn, pedidas = 0, 0, 1, 0, nil
	ultima = {}
	if Ca.Mayus() then return end
	if Ca.Activa("sellJunk") then
		local C = cont()
		if C and C.GetContainerNumSlots then
			for bolsa = 0, Ca.UltimaBolsa() do
				local ok, n = pcall(C.GetContainerNumSlots, bolsa)
				for ranura = 1, ok and num(n) or 0 do
					local id = Me.Basura(bolsa, ranura)
					if id then
						cola[cn + 1], cola[cn + 2], cola[cn + 3] = bolsa, ranura, id
						cn = cn + 3
					end
				end
			end
		end
	end
	if cn == 0 then return reparar() end
	paso()
	if ci <= cn then N.Cada(RELOJ, CADA, paso) end
end

function Me.AlCerrar()
	abierto = false
	if cn > 0 and vendidas > 0 then terminar() else parar() end
	ci, cn, pedidas = 1, 0, nil
end

function Me.Visita() return ultima end

-- 1.5.0: todavía vendiendo (Compras.lua espera a que termine para comprar).
function Me.Ocupado() return abierto and cn > 0 and ci <= cn end

Ca.MientrasOn({ "sellJunk", "autoRepair" }, "MERCHANT_SHOW", function() Me.AlAbrir() end)
Ca.MientrasOn({ "sellJunk", "autoRepair" }, "MERCHANT_CLOSED", function() Me.AlCerrar() end)
N.Evento("PLAYER_LOGOUT", function() if abierto then Me.AlCerrar() end end)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if (ruta == "qol.sellJunk" or ruta == "qol" or ruta == "") and cn > 0 and not Ca.Activa("sellJunk") then terminar() end
end)
