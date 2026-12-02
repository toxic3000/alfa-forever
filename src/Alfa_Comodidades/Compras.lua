-- Alfa - Comodidades: comprar lo que pide el paso y reponer, con código propio (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
--   qol.buyGoals (apagado)  en el comerciante, después de vender y reparar
--       (Mercader.lua), se compra lo que el objetivo «comprar» del paso vivo
--       todavía pide (Paso.lua: objeto, cuantos), si este comerciante lo vende
--       por dinero. Lo opcional y lo que pase de 50 de oro en una visita se
--       deja para ti (lo dice). Mayús: nada.
--   qol.restock (prendido)  un botón «Reponer» bajo la ventana del comerciante
--       cuando vende algo de lo que llevas menos de la cuenta: bebida, comida y
--       munición (lo mejor que puedes usar, por tipo) y cualquier objeto puesto
--       a mano (/alfa restock <objeto> <cantidad>). Nada se compra sin tu clic.
-- Lo guardado es el de siempre: AlfaCharDB.qol.restock = { drink, food, ammo, items = { [id] = n } }.
--
-- 1.5.6 (L2): UN solo «Reponer». Este botón es la única salida: compra la
-- bebida, la comida y la munición por tipo (de aquí) y la lista «Siempre a la
-- mano» de Comercio (la que aprende sola, AlfaComercio.Reponer), con la compra
-- de Comercio (paquetes enteros y su tope por visita). Los objetos que tenías a
-- mano aquí (items) se mudan una vez a esa lista (Co.MudarObjetos) y
-- /alfa restock <objeto> escribe ahí. Sin Comercio, como antes.
--
-- Cliente (MerchantFrame.lua, StackSplitFrame.lua): GetMerchantNumItems,
-- GetMerchantItemID, C_MerchantFrame.GetItemInfo (price, stackCount,
-- numAvailable, hasExtendedCost, isUsable) o GetMerchantItemInfo,
-- GetMerchantItemMaxStack, BuyMerchantItem(i, n): n en OBJETOS, múltiplo del paquete.
--
--   Co.Plan(falta, precio, paquete, quedan, dinero) -> objetos, costo, sinDinero, costoSinDinero
--   Co.Comprar(i, id, nombre, objetos, precio, paquete)
--   Co.DelPaso()                       comprar lo del paso (lo llama Mercader al terminar)
--   Co.Reponer() / Co.PlanReponer() -> compra, quedan
--   Co.Cantidad(tipo) / Co.PonerCantidad(tipo, n)   tipo: "drink" | "food" | "ammo"
--   Co.CantidadObjeto(id) / Co.PonerCantidadObjeto(id, n) / Co.Objetos()

local ADDON, M = ...
local N, L = M.N, M.L
local Ca, Pa = M.Calidad, M.Paso

local type, pairs, ipairs, pcall, rawget, tonumber, format = type, pairs, ipairs, pcall, rawget, tonumber, string.format
local floor, ceil, min, max = math.floor, math.ceil, math.min, math.max

local Co = {}
M.Compras = Co

Co.TOPE = 500000 -- 50 de oro por visita
Co.LIMITES = { drink = 100, food = 100, ammo = 2000 }
local LLEGA, ESPERA = 1, 5
local BEBER, COMER = 430, 433
local FLECHA, BALA = 2, 3
local DISPARA = { [2] = FLECHA, [18] = FLECHA, [3] = BALA } -- arco y ballesta: flechas; arma de fuego: balas
local TIPOS = { "drink", "food", "ammo" }

local function num(v) return N.LeerNumero(v) end
local function juego(n) local f = rawget(_G, n) return type(f) == "function" and f or nil end
local function llamar(n, ...)
	local f = juego(n)
	if not f then return nil end
	local ok, a, b, c, d, e, f2, g, h = pcall(f, ...)
	if ok then return a, b, c, d, e, f2, g, h end
	return nil
end
local function cuantos(id)
	local Cl = N.Cliente
	return Cl and Cl.CuantosObjetos and (num(Cl.CuantosObjetos(id)) or 0) or 0
end
local function dineroTuyo()
	local Cl = N.Cliente
	return Cl and Cl.Dinero and (num(Cl.Dinero()) or 0) or 0
end

function Co.Plan(falta, precio, paquete, quedan, dinero)
	local p = ceil(falta / paquete)
	if quedan and quedan >= 0 then p = min(p, quedan > 0 and max(1, floor(quedan / paquete)) or 0) end
	local alcanza = precio > 0 and floor(dinero / precio) or p
	local corto = p > alcanza and p - alcanza or 0
	p = p - corto
	return p * paquete, p * precio, corto * paquete, corto * precio
end

-- nombre, precio, paquete, quedan, otraMoneda, usable de la casilla i.
function Co.Articulo(i)
	local MF = rawget(_G, "C_MerchantFrame")
	if type(MF) == "table" and MF.GetItemInfo then
		local ok, info = pcall(MF.GetItemInfo, i)
		if not ok or type(info) ~= "table" then return nil end
		return N.Leer(info.name), num(info.price), num(info.stackCount), num(info.numAvailable), N.Leer(info.hasExtendedCost), N.Leer(info.isUsable) ~= false
	end
	local nombre, _, precio, paquete, quedan, usable, _, otra = llamar("GetMerchantItemInfo", i)
	return nombre, num(precio), num(paquete), num(quedan), otra, usable ~= false
end

-- Lo comprado que aún no llega a tus bolsas: id -> { antes, objetos, cuando, dichos }
local enCamino = {}
function Co.EnCamino(id)
	local p = enCamino[id]
	if not p then return 0 end
	local falta = p.antes + p.objetos - cuantos(id)
	if falta <= 0 or GetTime() - p.cuando > ESPERA then enCamino[id] = nil return 0 end
	return falta
end

function Co.Comprar(i, id, nombre, objetos, precio, paquete)
	local tope = num(llamar("GetMerchantItemMaxStack", i)) or paquete
	local porVez = tope >= paquete and (tope - tope % paquete) or paquete
	local quedan = objetos
	local comprar = juego("BuyMerchantItem")
	if not comprar then return end
	while quedan > 0 do
		local n = min(quedan, porVez)
		pcall(comprar, i, n)
		quedan = quedan - n
	end
	local p = Co.EnCamino(id) > 0 and enCamino[id]
	if p then
		p.objetos, p.cuando = p.objetos + objetos, GetTime()
	else
		p = { antes = cuantos(id), objetos = objetos, cuando = GetTime(), dichos = 0 }
		enCamino[id] = p
	end
	local function contar()
		local llego = min(cuantos(id) - p.antes, p.objetos) - p.dichos
		if llego > 0 then
			p.dichos = p.dichos + llego
			N.Imprimir(format(L["Compré %d %s por %s."], llego, nombre, N.Dinero(floor(llego * precio / paquete + 0.5))))
		end
		if p.dichos < p.objetos and GetTime() - p.cuando < ESPERA then N.Despues(LLEGA, contar) end
	end
	N.Despues(LLEGA, contar)
end

---------------------------------------------------------------------------
-- Lo que pide el paso
---------------------------------------------------------------------------
local function quiereElPaso()
	local paso = Pa.Actual()
	if not paso then return nil end
	local out
	for _, o in ipairs(Pa.Abiertos(paso)) do
		if o.tipo == "comprar" and type(o.objeto) == "number" and not o.opcional then
			out = out or {}
			local n = tonumber(o.cuantos) or 1
			local w = out[o.objeto]
			if not w or n > w.n then out[o.objeto] = { n = n, nombre = o.nombreObjeto } end
		end
	end
	return out
end

function Co.DelPaso()
	if not Ca.Activa("buyGoals") or Ca.Mayus() then return end
	local quiere = quiereElPaso()
	if not quiere then return end
	local dinero, gastado = dineroTuyo(), 0
	for i = 1, num(llamar("GetMerchantNumItems")) or 0 do
		local id = num(llamar("GetMerchantItemID", i))
		local w = id and quiere[id]
		if w then
			quiere[id] = nil
			local nombre, precio, paquete, quedan, otra = Co.Articulo(i)
			nombre = w.nombre or nombre or ("#" .. id)
			local falta = w.n - cuantos(id) - Co.EnCamino(id)
			if falta > 0 and not otra and (precio or 0) > 0 then
				paquete = (paquete and paquete > 0) and paquete or 1
				local objetos, costo, corto, costoCorto = Co.Plan(falta, precio, paquete, quedan, dinero)
				local todo = ceil(falta / paquete) * precio
				if todo > Co.TOPE or gastado + costo > Co.TOPE then
					N.Imprimir(format(L["Te dejé %d %s (%s) para que lo compres tú."], falta, nombre, N.Dinero(todo)))
					objetos, corto = 0, 0
				end
				if corto > 0 then N.Imprimir(format(L["No te alcanza para comprar %d %s (%s)."], corto, nombre, N.Dinero(costoCorto))) end
				if objetos > 0 then
					Co.Comprar(i, id, nombre, objetos, precio, paquete)
					dinero, gastado = dinero - costo, gastado + costo
				end
			end
		end
	end
end

-- Después de vender y reparar (Mercader.lua termina su visita). Sin venta,
-- al abrir el comerciante.
local abierto = false
local function despuesDeVender()
	local Me = M.Mercader
	local espera = 0
	N.Cada("comodidades.compras", 0.2, function()
		espera = espera + 0.2
		if not abierto or espera > 6 then N.Quitar("comodidades.compras") return end
		if Me and Me.Ocupado and Me.Ocupado() then return end
		N.Quitar("comodidades.compras")
		N.LlamarProtegido(Co.DelPaso)
	end)
end

---------------------------------------------------------------------------
-- Reponer
---------------------------------------------------------------------------
local function cantidades()
	local s = Ca.Estado()
	local r = s.restock
	if type(r) ~= "table" then r = {} s.restock = r end
	if type(r.items) ~= "table" then r.items = {} end
	return r
end

function Co.Cantidad(tipo) return tonumber(cantidades()[tipo]) or 0 end
function Co.PonerCantidad(tipo, n)
	n = tonumber(n)
	cantidades()[tipo] = n and n > 0 and floor(n) or nil
	N.Emitir("RESTOCK_CHANGED")
end
-- 1.5.6 (L2): la lista de Comercio, si está (una sola lista).
local function comercio()
	local C = rawget(_G, "AlfaComercio")
	local R = type(C) == "table" and C.Reponer
	return type(R) == "table" and type(R.Plan) == "function" and type(R.Poner) == "function" and R or nil
end
Co.Comercio = comercio

function Co.CantidadObjeto(id)
	local R = comercio()
	if R then return tonumber(R.Cantidad(id)) or 0 end
	return tonumber(cantidades().items[id]) or 0
end
function Co.PonerCantidadObjeto(id, n)
	n = tonumber(n)
	local R = comercio()
	if R then
		R.Poner(id, n and n > 0 and floor(n) or 0)
	else
		cantidades().items[id] = n and n > 0 and floor(n) or nil
	end
	N.Emitir("RESTOCK_CHANGED")
end
function Co.Objetos()
	local R = comercio()
	if not R then return cantidades().items end
	local out = {}
	for _, e in ipairs(R.Lista() or {}) do out[e.id] = e.quieres end
	return out
end

-- Lo que estaba a mano aquí pasa a la lista de Comercio, una vez (sin pisar
-- una cantidad que ya tuviera allá). -> cuántos se mudaron
function Co.MudarObjetos()
	local R = comercio()
	if not R then return 0 end
	local r = cantidades()
	local n = 0
	for id, v in pairs(r.items) do
		id, v = tonumber(id), tonumber(v)
		if id and v and v > 0 and (tonumber(R.Cantidad(id)) or 0) == 0 then
			R.Poner(id, v)
			n = n + 1
		end
	end
	r.items = {}
	return n
end
N.AlConectar(function() N.Despues(1, function() N.LlamarProtegido(Co.MudarObjetos) end) end)

local function claseDe(id)
	local CI = rawget(_G, "C_Item")
	if not (type(CI) == "table" and CI.GetItemInfoInstant) then return nil end
	local ok, _, _, _, _, _, clase, sub = pcall(CI.GetItemInfoInstant, id)
	if not ok then return nil end
	return num(clase), num(sub)
end

local function municion()
	local f = juego("GetInventoryItemID")
	local id = f and num(f("player", 18))
	if not id then return nil end
	local clase, sub = claseDe(id)
	if clase ~= 2 then return nil end
	return DISPARA[sub]
end

local nombreHechizo = {}
local function hechizo(id)
	if nombreHechizo[id] == nil then
		local S = rawget(_G, "C_Spell")
		local s = type(S) == "table" and S.GetSpellName and N.Leer(select(2, pcall(S.GetSpellName, id)))
		nombreHechizo[id] = type(s) == "string" and s or false
	end
	return nombreHechizo[id] or nil
end

-- "drink" | "food" | "ammo" | nil. Primero los datos de Alfa (AlfaDatos.ObjetoInfo);
-- si no, el hechizo de usarlo (el de beber o el de comer del juego).
function Co.TipoDe(id, dispara)
	local clase, sub = claseDe(id)
	if clase == 6 then return dispara ~= nil and sub == dispara and "ammo" or nil end
	if clase ~= 0 then return nil end
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) == "table" and AD.ObjetoInfo and (not AD.Listo or AD.Listo()) then
		local ok, info = pcall(AD.ObjetoInfo, id)
		local t = ok and type(info) == "table" and info.tipo
		if t == "agua" then return "drink" end
		if t == "comida" then return "food" end
	end
	local CI = rawget(_G, "C_Item")
	if not (type(CI) == "table" and CI.GetItemSpell) then return nil end
	local ok, s = pcall(CI.GetItemSpell, id)
	s = ok and N.Leer(s)
	if type(s) ~= "string" then return nil end
	if s == hechizo(BEBER) then return "drink" end
	if s == hechizo(COMER) then return "food" end
	return nil
end

local function enBolsas(dispara)
	local out = { drink = 0, food = 0, ammo = 0 }
	local C = rawget(_G, "C_Container")
	if not (type(C) == "table" and C.GetContainerNumSlots and C.GetContainerItemInfo) then return out end
	for bolsa = 0, Ca.UltimaBolsa() do
		local ok, n = pcall(C.GetContainerNumSlots, bolsa)
		for s = 1, ok and num(n) or 0 do
			local okI, info = pcall(C.GetContainerItemInfo, bolsa, s)
			local id = okI and type(info) == "table" and num(info.itemID)
			local t = id and Co.TipoDe(id, dispara)
			if t then out[t] = out[t] + (num(info.stackCount) or 1) end
		end
	end
	return out
end

local function nivelMin(id)
	local CI = rawget(_G, "C_Item")
	if not (type(CI) == "table" and CI.GetItemInfo) then return nil end
	local ok, _, _, _, _, nivel = pcall(CI.GetItemInfo, id)
	return ok and num(nivel) or nil
end

function Co.PlanReponer()
	local compra, quedan = {}, {}
	if not Ca.Activa("restock") then return compra, quedan end
	local dispara = municion()
	local meta = {}
	for _, t in ipairs(TIPOS) do meta[t] = Co.Cantidad(t) end
	local objetos = cantidades().items
	local mejor, aMano = {}, {}
	local Cl = N.Cliente
	local nivel = (Cl and Cl.Jugador and (Cl.Jugador() or {}).level) or num(llamar("UnitLevel", "player")) or 1
	local total = num(llamar("GetMerchantNumItems")) or 0
	for i = 1, total do
		local id = num(llamar("GetMerchantItemID", i))
		if id then
			local _, precio, _, _, otra, usable = Co.Articulo(i)
			if not otra and (precio or 0) > 0 and usable then
				if (tonumber(objetos[id]) or 0) > 0 and not aMano[id] then aMano[id] = i end
				local t = Co.TipoDe(id, dispara)
				if t and meta[t] > 0 then
					local lv = nivelMin(id) or 0
					local b = mejor[t]
					if lv <= nivel and (not b or lv > b.nivel or (lv == b.nivel and precio > b.precio)) then
						mejor[t] = { i = i, id = id, nivel = lv, precio = precio }
					end
				end
			end
		end
	end
	local falta = {}
	local hay = enBolsas(dispara)
	for _, t in ipairs(TIPOS) do
		local b = mejor[t]
		if b then
			local n = meta[t] - hay[t] - Co.EnCamino(b.id)
			if n > 0 then falta[b.i] = (falta[b.i] or 0) + n end
		end
	end
	for id, i in pairs(aMano) do
		local n = (tonumber(objetos[id]) or 0) - cuantos(id) - Co.EnCamino(id)
		if n > 0 then falta[i] = max(falta[i] or 0, n) end
	end
	-- 1.5.6 (L2): la lista de Comercio va aparte (Co.PlanTodo); aquí, los tipos.
	if comercio() then
		for id, i in pairs(aMano) do falta[i] = nil end
	end
	local dinero, gastado = dineroTuyo(), 0
	for i = 1, total do
		local n = falta[i]
		if n then
			local id = num(llamar("GetMerchantItemID", i))
			local nombre, precio, paquete, cuantosQuedan = Co.Articulo(i)
			nombre = nombre or ("#" .. tostring(id))
			paquete = (paquete and paquete > 0) and paquete or 1
			local objs, costo, corto, costoCorto = Co.Plan(n, precio, paquete, cuantosQuedan, dinero)
			if gastado + costo > Co.TOPE then
				quedan[#quedan + 1] = { nombre = nombre, falta = n, costo = costo + costoCorto, porque = "tope" }
			else
				if objs > 0 then
					compra[#compra + 1] = { i = i, id = id, nombre = nombre, objetos = objs, costo = costo, precio = precio, paquete = paquete }
					dinero, gastado = dinero - costo, gastado + costo
				end
				if corto > 0 then quedan[#quedan + 1] = { nombre = nombre, falta = corto, costo = costoCorto, porque = "dinero" } end
			end
		end
	end
	return compra, quedan
end

-- 1.5.6 (L2): lo de aquí (tipos) más la lista de Comercio, sin repetir una
-- casilla del comerciante. -> compra, quedan
function Co.PlanTodo()
	local compra, quedan = Co.PlanReponer()
	local R = comercio()
	if R and Ca.Activa("restock") and R.Encendido() then
		local puestos = {}
		for _, e in ipairs(compra) do puestos[e.i] = true end
		local ok, plan = pcall(R.Plan)
		for _, p in ipairs(ok and type(plan) == "table" and plan or {}) do
			if not puestos[p.i] and (p.objetos or 0) > 0 then
				puestos[p.i] = true
				compra[#compra + 1] = { i = p.i, id = p.id, nombre = p.nombre, objetos = p.objetos, costo = p.costo or 0, deComercio = true }
			end
		end
	end
	return compra, quedan
end

-- Lo comprado por la compra de Comercio también cuenta como «en camino».
local function enCaminoDe(id, objetos)
	local p = Co.EnCamino(id) > 0 and enCamino[id]
	if p then
		p.objetos, p.cuando = p.objetos + objetos, GetTime()
	else
		enCamino[id] = { antes = cuantos(id), objetos = objetos, cuando = GetTime(), dichos = objetos }
	end
end

local boton
function Co.Reponer()
	if not abierto then return end
	local compra, quedan = Co.PlanTodo()
	local R = comercio()
	if R and type(R.Comprar) == "function" then
		-- Una sola compra (la de Comercio) y una sola línea: «Repuse 3 cosas por …».
		if #compra > 0 then
			R.Comprar(compra)
			for _, e in ipairs(compra) do if e.id then enCaminoDe(e.id, e.objetos) end end
		end
	else
		for _, e in ipairs(compra) do Co.Comprar(e.i, e.id, e.nombre, e.objetos, e.precio, e.paquete) end
	end
	for _, e in ipairs(quedan) do
		if e.porque == "dinero" then
			N.Imprimir(format(L["No te alcanza para comprar %d %s (%s)."], e.falta, e.nombre, N.Dinero(e.costo)))
		else
			N.Imprimir(format(L["Te dejé %d %s (%s) para que lo compres tú."], e.falta, e.nombre, N.Dinero(e.costo)))
		end
	end
	Co.Repintar()
end

-- El botón cuelga de UIParent y solo se ancla a la ventana del comerciante
-- (crear marcos dentro de una ventana abierta del juego la contamina).
function Co.Repintar()
	if not abierto or N.Oculto() then
		if boton then boton:Hide() end
		return
	end
	local compra = Co.PlanTodo()
	if #compra == 0 then
		if boton then boton:Hide() end
		return
	end
	local K = N.Kit
	if not boton then
		boton = K.Boton(UIParent, L["Reponer"], function() N.LlamarProtegido(Co.Reponer) end, { tipo = "primario" })
		boton:SetFrameStrata("HIGH")
		boton:SetHeight(26)
		boton:Hide()
	end
	local ancla = rawget(_G, "MerchantFrame") or UIParent
	boton:ClearAllPoints()
	boton:SetPoint("TOPRIGHT", ancla, "BOTTOMRIGHT", 0, -4)
	local total, lineas = 0, {}
	for _, e in ipairs(compra) do
		total = total + e.costo
		lineas[#lineas + 1] = format("%d %s", e.objetos, e.nombre)
	end
	boton:SetTexto(format(L["Reponer (%s)"], N.DineroTexto(total)))
	boton:SetWidth(math.max(120, (boton.AnchoNatural and boton:AnchoNatural() or 120)))
	boton.alfaLineas = lineas
	if not boton.alfaGlobo then
		boton.alfaGlobo = true
		K.Enganchar(boton, "OnEnter", function(self)
			local T = rawget(_G, "GameTooltip")
			if not T then return end
			T:SetOwner(self, "ANCHOR_TOP")
			T:SetText(L["Reponer"])
			for _, l in ipairs(self.alfaLineas or {}) do T:AddLine(l, 1, 1, 1) end
			T:Show()
		end)
		K.Enganchar(boton, "OnLeave", function() local T = rawget(_G, "GameTooltip") if T then T:Hide() end end)
	end
	boton:Show()
end

local repintarPronto = false
local function pronto()
	if repintarPronto then return end
	repintarPronto = true
	N.Despues(0, function() repintarPronto = false N.LlamarProtegido(Co.Repintar) end)
end

Ca.MientrasOn({ "buyGoals", "restock" }, "MERCHANT_SHOW", function()
	abierto = true
	if Ca.Activa("buyGoals") then despuesDeVender() end
	pronto()
end)
Ca.MientrasOn({ "restock" }, "MERCHANT_UPDATE", function() if abierto then pronto() end end)
Ca.MientrasOn({ "restock" }, "BAG_UPDATE_DELAYED", function() if abierto then pronto() end end)
Ca.MientrasOn({ "buyGoals", "restock" }, "MERCHANT_CLOSED", function()
	abierto = false
	N.Quitar("comodidades.compras")
	if boton then boton:Hide() end
end)
N.Escuchar("RESTOCK_CHANGED", function() if abierto then pronto() end end)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == "" or ruta == "qol" or ruta == "qol.restock" then
		if abierto then pronto() elseif boton then boton:Hide() end
	end
end)

---------------------------------------------------------------------------
-- /alfa restock [drink|food|ammo|<objeto>] <cantidad>   (sin el motor)
---------------------------------------------------------------------------
local PALABRAS = { drink = "drink", drinks = "drink", water = "drink", bebida = "drink", agua = "drink",
	food = "food", comida = "food", ammo = "ammo", ammunition = "ammo", arrows = "ammo", shot = "ammo",
	municion = "ammo", ["munición"] = "ammo", flechas = "ammo", balas = "ammo" }
local function etiqueta(t) return t == "drink" and L["Bebida"] or t == "food" and L["Comida"] or L["Munición"] end

function Co.Comando(resto)
	resto = resto or ""
	local n = tonumber(resto:match("(%d+)%s*$"))
	local que = (n and resto:gsub("%s*%d+%s*$", "") or resto):match("^%s*(.-)%s*$")
	if que == "" then
		local algo = false
		for _, t in ipairs(TIPOS) do
			local v = Co.Cantidad(t)
			if v > 0 then N.Imprimir(format(L["Reponer: %s hasta %d"], etiqueta(t), v)) algo = true end
		end
		for id, v in pairs(Co.Objetos()) do
			local Cl = N.Cliente
			local enlace = Cl and Cl.EnlaceObjeto and Cl.EnlaceObjeto(id) or ("#" .. id)
			N.Imprimir(format(L["Reponer: %s hasta %d"], enlace, v))
			algo = true
		end
		if not algo then N.Imprimir(L["Nada que reponer. Escribe: /alfa restock <objeto> <cantidad>."]) end
		return
	end
	local t = PALABRAS[que:lower()]
	local id = not t and (tonumber(que:match("item:(%d+)")) or tonumber(que))
	if not (t or id) or not n then
		N.Imprimir(L["Así: /alfa restock [bebida|comida|munición|<objeto>] <cantidad>"])
		return
	end
	if t then
		Co.PonerCantidad(t, n)
		N.Imprimir(format(L["Reponer: %s hasta %d"], etiqueta(t), Co.Cantidad(t)))
	else
		Co.PonerCantidadObjeto(id, n)
		local nombre = que:find("|H", 1, true) and que or ("#" .. id)
		if n > 0 then N.Imprimir(format(L["Reponer: %s hasta %d"], nombre, n)) else N.Imprimir(format(L["Reponer: ya no repongo %s"], nombre)) end
	end
end

N.AlConectar(function()
	local B = N.Base
	local hay = false
	for _, c in ipairs(B and B.ListaDeComandos and B.ListaDeComandos() or {}) do
		if c.nombre == "restock" then hay = true break end
	end
	if not hay then N.Comando("restock", Co.Comando, L["Lo que repones en el comerciante: bebida, comida, munición o un objeto"], true) end
end)
