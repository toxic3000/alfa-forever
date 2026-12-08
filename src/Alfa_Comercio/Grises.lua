-- Alfa - Comercio: vender los grises y reparar con un clic (1.4.3, plan 51). toxic3000 / La Jauría. GPL-3.0.
--
-- El motor de Alfa ya vende los grises y repara solo al abrir un comerciante
-- (Calidad de vida > Mercaderes: qol.sellJunk y qol.autoRepair, de fábrica
-- prendidos). Quien los apagó (o abrió con Mayús para saltárselos) quería
-- decidir: para ellos, al hablar con un comerciante, un aviso dice lo que hay
-- («7 grises, 1o 20p · reparar 45p») con un solo botón «Vender y reparar».
-- Nada pasa sin ese clic. Al terminar, una línea en tu chat con lo vendido y
-- lo reparado, y «[Ver lo que vendí]» con «Recomprar» (1.5.6, L1: la venta es
-- la única de Alfa, AlfaComodidades.Vender).
--
-- Lo que se vende es lo mismo que vende la venta sola (1.4.8: AlfaComodidades.
-- BasuraEn, la regla propia; antes y sin Alfa_Comodidades, A.QoL.Vendor.JunkAt: gris o
-- marcado como basura, con precio, que ninguna misión ni guía necesita y sin
-- candado); sin el motor, solo lo gris con precio. Cada ranura se vuelve a
-- leer justo antes de venderla (si moviste algo, no se vende otra cosa).
-- API: C_Container.GetContainerNumSlots / GetContainerItemInfo / UseContainerItem
-- (ContainerDocumentation), CanMerchantRepair, GetRepairAllCost,
-- RepairAllItems (las del comerciante que usa el motor, QoL/Vendor.lua).
-- Ajuste comercio.grises (sí).
--
--   Gr.Grises() -> { { bolsa, ranura, id, cantidad, precio } }, cobre
--   Gr.Reparacion() -> cobre (0 sin nada que reparar o sin herrero)
--   Gr.Ofrecer() -> aviso | nil       Gr.Hacer() -> true si empezó

local _, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = M.L

local type, ipairs, pcall, tonumber, format = type, ipairs, pcall, tonumber, string.format

local Gr = {}
M.Grises = Gr

local function num(v) return N.LeerNumero(v) end -- 1.4.3: nunca tonumber(N.Leer(v)): con un secreto daba tonumber(nil)
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function encendido() return M.Ajuste("grises") ~= false end

local function abierto()
	local MF = rawget(_G, "MerchantFrame")
	return type(MF) == "table" and MF.IsShown and MF:IsShown() and true or false
end

local function cont() local C = rawget(_G, "C_Container") return type(C) == "table" and C or nil end

local function precioVenta(id)
	local CI = rawget(_G, "C_Item")
	local f = (type(CI) == "table" and CI.GetItemInfo) or rawget(_G, "GetItemInfo")
	if type(f) ~= "function" then return nil end
	local ok, _, _, _, _, _, _, _, _, _, _, venta = pcall(f, id)
	return ok and num(venta) or nil
end

-- Una ranura con algo que se vende como basura: -> id, cantidad, precio c/u
local function basura(bolsa, ranura)
	-- 1.4.8: la regla propia de Alfa (Alfa_Comodidades/Mercader.lua: la misma que
	-- usa su venta sola, con el candado y lo que pide la guía); el motor, sin ella.
	local CA = rawget(_G, "AlfaComodidades")
	if type(CA) == "table" and type(CA.BasuraEn) == "function" then
		local ok, id, n, p = pcall(CA.BasuraEn, bolsa, ranura)
		if ok then
			if id then return id, n or 1, p end
			return nil
		end
	end
	local C = cont()
	if not (C and C.GetContainerItemInfo) then return nil end
	local ok, info = pcall(C.GetContainerItemInfo, bolsa, ranura)
	if not ok or type(info) ~= "table" then return nil end
	local id = num(info.itemID)
	if not id or N.Leer(info.isLocked) or N.Leer(info.hasNoValue) or num(info.quality) ~= 0 then return nil end
	-- Lo que lleva candado (Alfa_Bolsas) nunca.
	local B = rawget(_G, "AlfaBolsas")
	if type(B) == "table" then
		local okc, c = false, false
		if type(B.TieneCandado) == "function" then okc, c = pcall(B.TieneCandado, bolsa, ranura) end
		if not (okc and c) and type(B.Candado) == "function" then okc, c = pcall(B.Candado, id) end
		if okc and c then return nil end
	end
	local p = precioVenta(id)
	if not p or p <= 0 then return nil end
	return id, num(info.stackCount) or 1, p
end
Gr.Basura = basura

function Gr.Grises()
	local out, total = {}, 0
	local C = cont()
	if not (C and C.GetContainerNumSlots) then return out, 0 end
	local bolsas = tonumber(rawget(_G, "NUM_BAG_SLOTS")) or 4
	for b = 0, bolsas do
		local ok, n = pcall(C.GetContainerNumSlots, b)
		for r = 1, (ok and num(n) or 0) do
			local id, cant, p = basura(b, r)
			if id then
				out[#out + 1] = { bolsa = b, ranura = r, id = id, cantidad = cant, precio = p }
				total = total + cant * p
			end
		end
	end
	return out, total
end

function Gr.Reparacion()
	local puede = rawget(_G, "CanMerchantRepair")
	local costo = rawget(_G, "GetRepairAllCost")
	if type(puede) ~= "function" or type(costo) ~= "function" then return 0 end
	local ok, si = pcall(puede)
	if not (ok and N.Leer(si)) then return 0 end
	local ok2, c, se = pcall(costo)
	c = ok2 and num(c) or 0
	if not ok2 or not N.Leer(se) or c <= 0 then return 0 end
	return c
end

-- 1.4.4: si abriste con Mayús (el motor se salta la venta y la reparación),
-- se anota al abrir: el aviso sale 1 s después y para entonces ya la soltaste.
local conMayus = false
-- 1.4.8: la venta y la reparación solas ya son de Alfa (Alfa_Comodidades/Calidad.lua);
-- el motor queda solo si Alfa_Comodidades no está.
local function propias() local C = rawget(_G, "AlfaComodidades") return type(C) == "table" and type(C.On) == "function" and C or nil end
local function mayusAhora()
	local C = propias()
	if C and type(C.Mayus) == "function" then return C.Mayus() and true or false end
	local Cl = N.Cliente
	return Cl and Cl.Mayus and Cl.Mayus() and true or false
end
local function saltado() return conMayus or mayusAhora() end
Gr.AbrioConMayus = function() return conMayus end

-- Lo que el motor ya hace solo al abrir (y no hay que ofrecer).
local function hazSolo(clave)
	if saltado() then return false end
	local C = propias()
	if C then return C.On(clave) and true or false end
	return false
end
local function motorVende() return hazSolo("sellJunk") end
local function motorRepara() return hazSolo("autoRepair") end

---------------------------------------------------------------------------
-- El clic: vender y luego reparar. 1.5.6 (L1): con la única venta de Alfa
-- (AlfaComodidades.Vender, Alfa_Comodidades/Mercader.lua): las mismas reglas,
-- una sola línea en tu chat y «[Ver lo que vendí]» con «Recomprar».
---------------------------------------------------------------------------
local function vendedor()
	local C = rawget(_G, "AlfaComodidades")
	return type(C) == "table" and type(C.Vender) == "function" and C or nil
end

-- 1.4.9 (U65): lo vendido y «Recomprar» (ahora los de la venta única).
function Gr.Vendido(e) local C = vendedor() return C and C.Vendido(e) or "" end
function Gr.Recomprar(e) local C = vendedor() return C and C.Recomprar(e) or 0 end
function Gr.VerVendido(e) local C = vendedor() return C and C.VerVendido(e) or false end

-- reparar: también reparar (de fábrica, si hay algo que reparar).
function Gr.Hacer(reparar)
	local C = vendedor()
	if C and C.Vendiendo() then return false end
	if enCombate() then
		-- 1.4.8 (U26): queda en espera y se hace al terminar la pelea (si sigues con el comerciante).
		N.Imprimir(L["Lo hago en cuanto termine la pelea."])
		N.FueraDeCombate("comercio.grises", function() if abierto() then Gr.Hacer(reparar) end end)
		return false
	end
	if not abierto() then
		N.Imprimir(L["Habla con un comerciante primero."])
		return false
	end
	if not C then
		N.Imprimir(L["Para vender desde aquí, prende el módulo «Ayudas automáticas»."])
		return false
	end
	local cola = Gr.Grises()
	if reparar == nil then reparar = Gr.Reparacion() > 0 end
	local lista = {}
	for _, g in ipairs(cola) do lista[#lista + 1] = { g.bolsa, g.ranura, g.id } end
	local empezo = C.Vender(lista, { motivo = "grises", releer = basura, reparar = reparar and true or nil,
		alTerminar = function(v) Gr.ultimo = v M.Cambio() end })
	-- (sin nada que vender, Vender ya reparó y lo dijo)
	return empezo or #lista == 0
end
function Gr.EnCurso() local C = vendedor() return C and C.Vendiendo() or false end

-- El aviso al abrir el comerciante: solo lo que el motor no hizo solo.
function Gr.Ofrecer()
	if not (encendido() and abierto()) or enCombate() or not (K and K.Aviso) then return nil end
	local lista, valor = {}, 0
	if not motorVende() then lista, valor = Gr.Grises() end
	local costo = motorRepara() and 0 or Gr.Reparacion()
	local piezas = 0
	for _, g in ipairs(lista) do piezas = piezas + (g.cantidad or 1) end
	if piezas == 0 and costo == 0 then return nil end
	local partes = {}
	if piezas > 0 then partes[#partes + 1] = N.Plural(piezas, L["%d gris"], L["%d grises"]) .. ": " .. N.Dinero(valor) end
	if costo > 0 then partes[#partes + 1] = format(L["reparar: %s"], N.Dinero(costo)) end
	local boton = (piezas > 0 and costo > 0) and L["Vender y reparar"] or (piezas > 0 and L["Vender los grises"] or L["Reparar"])
	local o = {
		id = "comercio.grises", icono = "ic-oro", tono = "acento", duracion = 20, prioridad = "util",
		titulo = L["¿Vendo los grises y reparo?"],
		texto = table.concat(partes, " · ") .. ".",
		donde = L["Comercio > En el juego"],
		acciones = { { texto = boton, alClic = function() Gr.Hacer(costo > 0) end } },
	}
	K.Aviso(o)
	return o
end

N.Evento("MERCHANT_SHOW", function()
	conMayus = mayusAhora()
	-- Después de lo que hace solo el motor (vende 6 ranuras cada 0,2 s).
	N.Una("comercio.grisesOfrecer", 1, function() if abierto() then Gr.Ofrecer() end end)
end)

AlfaComercio = type(rawget(_G, "AlfaComercio")) == "table" and rawget(_G, "AlfaComercio") or {}
AlfaComercio.VenderGrises = function(reparar) return Gr.Hacer(reparar) end
