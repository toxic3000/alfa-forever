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
-- 1.5.6 (ECO-A1): primero lo barato (¿es gris o basura?) y solo entonces lo
-- caro (¿lo protege alguien?): antes cada objeto de las bolsas preguntaba al
-- protector «misión», que armaba de un jalón el índice de los datos de Alfa
-- (~200 ms con el primer comerciante de la sesión).
--
-- 1.5.6 (L1/N10): UNA sola venta para todo Alfa. Antes había cuatro bucles
-- (este, «Vender los grises» de Comercio, «Vender la chatarra» y «Vender lo
-- que sobra» de Bolsas) con tres frases distintas; ahora los cuatro llaman a
-- Me.Vender y al final sale UNA línea en tu chat con todo («Vendí 6 cosas…
-- Reparé tu equipo por… [Ver lo que vendí]»). El enlace abre lo vendido con
-- «Recomprar» (BuybackItem, de la pestaña «Recompra» del comerciante: solo
-- mientras sigues con él; siempre con tu clic). También la venta automática.
--
-- Cliente (ContainerDocumentation, MerchantFrame.lua): C_Container.
-- GetContainerNumSlots / GetContainerItemInfo / GetContainerItemQuestInfo /
-- UseContainerItem, C_Item.GetItemInfo (precio de venta, 11.º valor),
-- CanMerchantRepair, GetRepairAllCost, RepairAllItems, CanGuildBankRepair, GetMoney,
-- GetNumBuybackItems, GetBuybackItemLink, GetBuybackItemInfo, BuybackItem.
--
--   Me.Basura(bolsa, ranura) -> id, cantidad, precio c/u | nil
--   Me.Visita() -> { vendidas, ganado, reparado, conHermandad, lista } (la última)
--   Me.Ocupado() -> bool   (1.5.0) aún vende: lo del paso se compra al terminar
--   Me.Vender(lista, op) -> true si empezó          (1.5.6, L1: la única venta)
--       lista = { { bolsa, ranura, id }, ... }
--       op = { motivo, releer = fn(bolsa, ranura) -> id, cantidad, precio | nil,
--              reparar = "auto" | true | nil, alTerminar = fn(venta), callado = bool }
--   Me.Vendiendo() -> bool ; Me.CancelarVenta()
--   Me.Linea(venta) -> la línea del chat ; Me.VerVendido(venta) ; Me.Recomprar(venta) -> cuántas

local ADDON, M = ...
local N, L = M.N, M.L
local Ca = M.Calidad

local type, pcall, rawget, tonumber, format, ipairs = type, pcall, rawget, tonumber, string.format, ipairs

local Me = {}
M.Mercader = Me

local POR_VEZ, CADA = 6, 0.2
local REINTENTOS = 3 -- una casilla bloqueada espera hasta 3 vueltas (el juego aún no la suelta)
local RELOJ = "comodidades.vender"
local PREFIJO = "addon:alfavendido:"
local VER_MAX = 15

local function num(v) return N.LeerNumero(v) end
local function si(v) return N.Leer(v) == true end
local function cont() local C = rawget(_G, "C_Container") return type(C) == "table" and C or nil end
local function juego(nombre) local f = rawget(_G, nombre) return type(f) == "function" and f or nil end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

local function precioVenta(id)
	local CI = rawget(_G, "C_Item")
	local f = (type(CI) == "table" and CI.GetItemInfo) or juego("GetItemInfo")
	if type(f) ~= "function" then return nil end
	local ok, _, _, _, _, _, _, _, _, _, _, venta = pcall(f, id)
	return ok and num(venta) or nil
end

local function comercianteAbierto()
	local MF = rawget(_G, "MerchantFrame")
	return type(MF) == "table" and MF.IsShown and MF:IsShown() and true or false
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
	if enCombate() then return pedidas end -- (los datos nunca se cargan en combate)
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
	-- 1.5.6 (ECO-A1): lo barato primero. Solo lo gris o lo marcado como basura
	-- sigue; lo demás (casi todo lo que llevas) ya no pregunta a los protectores.
	local calidad = num(info.quality)
	if calidad ~= 0 and Ca.Marca(id) ~= "junk" then return nil end
	if Ca.Protegido(id) then return nil end
	if deMision(C, bolsa, ranura) then return nil end
	if pedida(id) then return nil end
	local precio = precioVenta(id)
	if not precio or precio <= 0 then return nil end
	return id, num(info.stackCount) or 1, precio
end

-- Sin regla propia (lo que sobra de Bolsas): lo que haya en la casilla, si es
-- el mismo objeto, sin candado, sin marca de guardar y con precio.
-- -> id, cantidad, precio | nil, "bloqueada"
local function tieneCandado(bolsa, ranura)
	local B = rawget(_G, "AlfaBolsas")
	if type(B) ~= "table" or type(B.TieneCandado) ~= "function" then return false end
	local ok, c = pcall(B.TieneCandado, bolsa, ranura)
	return ok and c and true or false
end
Me.TieneCandado = tieneCandado

local function casillaSimple(bolsa, ranura)
	local C = cont()
	if not (C and C.GetContainerItemInfo) then return nil end
	local ok, info = pcall(C.GetContainerItemInfo, bolsa, ranura)
	if not ok or type(info) ~= "table" then return nil end
	local id = num(info.itemID)
	if not id or si(info.hasNoValue) then return nil end
	if si(info.isLocked) then return nil, "bloqueada" end
	if tieneCandado(bolsa, ranura) or Ca.Marca(id) == "keep" then return nil end
	local precio = precioVenta(id)
	if not precio or precio <= 0 then return nil end
	return id, num(info.stackCount) or 1, precio
end

---------------------------------------------------------------------------
-- La venta (una sola para todo Alfa)
---------------------------------------------------------------------------
local abierto = false
local venta        -- la tanda en curso
local ultima = {}  -- la última que terminó (Me.Visita)
local guardadas, serie = {}, 0 -- las últimas ventas, para el enlace del chat

local function parar() N.Quitar(RELOJ) end

local function dinero(c) return N.Dinero(c) end

-- forzar: lo pidió el jugador con un clic (Comercio «Vender y reparar»):
-- repara aunque la reparación sola esté apagada, sin el banco de la hermandad.
-- -> costo, conHermandad | nil, faltó (cobre que no alcanzó)
local function reparar(forzar)
	if not abierto then return nil end
	if not forzar and not Ca.Activa("autoRepair") then return nil end
	local puede, costo, hacer = juego("CanMerchantRepair"), juego("GetRepairAllCost"), juego("RepairAllItems")
	if not (puede and costo and hacer) then return nil end
	local okP, sePuede = pcall(puede)
	if not okP or not si(sePuede) then return nil end
	local okC, c, hace = pcall(costo)
	c = okC and num(c) or nil
	if not (c and c > 0) or not si(hace) then return nil end
	local hermandad = false
	if not forzar and Ca.On("repairGuild") then
		local g = juego("CanGuildBankRepair")
		local okG, sg = pcall(g or function() return false end)
		hermandad = okG and si(sg)
	end
	if not hermandad then
		local m = juego("GetMoney")
		local okM, oro = pcall(m or function() return 0 end)
		oro = okM and num(oro) or 0
		if oro < c then return nil, c end
	end
	if not pcall(hacer, hermandad) then return nil end
	return c, hermandad
end

-- La línea del chat: lo vendido, lo reparado y el enlace a lo vendido.
Me.VENTAS_PISTA = 3
function Me.Linea(v)
	if type(v) ~= "table" then return "" end
	local partes = {}
	local n = v.vendidas or 0
	-- (la venta sola que se corta al cerrar el comerciante solo dice lo que vendió, como siempre)
	if v.corte and v.corte ~= "cancelado" and v.motivo ~= "auto" and (v.total or 0) > 0 and (v.hechas or 0) < (v.total or 0) then
		partes[#partes + 1] = format(L["La venta se detuvo: vendiste %d de %d."], v.hechas or 0, v.total or 0)
	end
	if n > 0 then
		local f = n == 1 and L["Vendí %d cosa que no te servía por %s."] or L["Vendí %d cosas que no te servían por %s."]
		partes[#partes + 1] = format(f, n, dinero(v.ganado or 0))
	end
	if (v.reparado or 0) > 0 then
		partes[#partes + 1] = format(v.conHermandad and L["Reparé tu equipo por %s, primero con el banco de la hermandad."]
			or L["Reparé tu equipo por %s."], dinero(v.reparado))
	elseif (v.sinDinero or 0) > 0 then
		partes[#partes + 1] = format(L["No te alcanza para reparar (%s)."], dinero(v.sinDinero))
	end
	if #partes == 0 then return "" end
	local texto = table.concat(partes, " ")
	if n > 0 and v.serie then
		texto = texto .. " |cff8be04e|H" .. PREFIJO .. v.serie .. "|h[" .. L["Ver lo que vendí"] .. "]|h|r"
	end
	return texto
end

local function guardar(v)
	serie = serie + 1
	v.serie = serie
	guardadas[serie] = v
	guardadas[serie - 5] = nil -- (las 5 últimas bastan: el comerciante solo guarda 12)
end

local function terminar(corte)
	parar()
	local v = venta
	venta = nil
	if not v then return end
	v.corte = corte
	if v.op.reparar and abierto and not Ca.Mayus() and not enCombate() then
		-- (reparar da «costo, conHermandad» o «nil, faltó»: el 2.º valor es lo que faltó)
		local c, b = reparar(v.op.reparar == true)
		if c then v.reparado, v.conHermandad = c, b else v.sinDinero = b end
	end
	if (v.vendidas or 0) > 0 then guardar(v) end
	ultima = v
	if not v.op.callado then
		local linea = Me.Linea(v)
		-- 1.5.7 (P6): la pista del gesto, las primeras 3 ventas solas.
		if linea ~= "" and v.motivo == "auto" and (v.vendidas or 0) > 0 and N.Pista and N.Pista("comodidades.venta", Me.VENTAS_PISTA) then
			linea = linea .. " " .. L["(Mayús al hablar: esta vez no vende)"]
		end
		if linea ~= "" then N.Imprimir(linea) end
	end
	if v.op.alTerminar then pcall(v.op.alTerminar, v) end
	N.Emitir("ALFA_VENDIDO", v)
end

local function paso()
	local v = venta
	if not v then return parar() end
	if not abierto then return terminar("cerrado") end
	if enCombate() then return terminar("combate") end
	if v.op.motivo == "auto" and (not Ca.Activa("sellJunk") or Ca.Mayus()) then return terminar("apagado") end
	local C = cont()
	local hechas = 0
	local luego = {}
	while v.i <= #v.cola and hechas < POR_VEZ do
		local e = v.cola[v.i]
		v.i = v.i + 1
		local id, cuantas, precio
		if v.op.releer then
			id, cuantas, precio = v.op.releer(e[1], e[2])
		else
			id, cuantas, precio = casillaSimple(e[1], e[2])
		end
		if id == nil and cuantas == "bloqueada" then
			e[4] = (e[4] or 0) + 1
			if e[4] <= REINTENTOS then luego[#luego + 1] = e end
		elseif id and id == e[3] and C and C.UseContainerItem and pcall(C.UseContainerItem, e[1], e[2]) then
			cuantas, precio = cuantas or 1, precio or 0
			v.vendidas = v.vendidas + cuantas
			v.ganado = v.ganado + cuantas * precio
			v.hechas = v.hechas + 1
			v.lista[#v.lista + 1] = { id = id, cantidad = cuantas, precio = precio }
			hechas = hechas + 1
		else
			v.saltadas = v.saltadas + 1 -- ya no estaba (lo moviste, lo vendió otra cosa)
		end
	end
	for _, e in ipairs(luego) do v.cola[#v.cola + 1] = e end
	if v.op.alAvanzar then pcall(v.op.alAvanzar, v.hechas, v.total) end
	if v.i > #v.cola then terminar(nil) end
end

function Me.Vender(lista, op)
	if type(lista) ~= "table" then return false end
	op = type(op) == "table" and op or {}
	if venta then return false end
	if enCombate() then
		N.Imprimir(L["Lo hago en cuanto termine la pelea."])
		return false
	end
	-- (abierto: el juego avisó MERCHANT_SHOW; o la ventana del comerciante a la vista)
	if not (abierto or comercianteAbierto()) then return false end
	abierto = true
	local cola = {}
	for _, e in ipairs(lista) do
		local b, r, id = e[1] or e.bolsa, e[2] or e.ranura, e[3] or e.id
		if b and r and id then cola[#cola + 1] = { b, r, id } end
	end
	venta = { cola = cola, i = 1, op = op, vendidas = 0, ganado = 0, hechas = 0, saltadas = 0, total = #cola,
		lista = {}, motivo = op.motivo }
	if #cola == 0 then
		terminar(nil)
		return false
	end
	paso()
	if venta then N.Cada(RELOJ, CADA, paso) end
	return true
end

function Me.Vendiendo() return venta ~= nil end
function Me.CancelarVenta() if venta then terminar("cancelado") end end
function Me.Avance()
	if not venta then return nil end
	return venta.hechas, venta.total
end

---------------------------------------------------------------------------
-- Lo vendido y «Recomprar» (1.4.9, U65 de Comercio; desde la 1.5.6 aquí, para
-- todas las ventas): cada cosa con su precio y, mientras sigues con el
-- comerciante, recomprar lo de esa venta (te cuesta lo mismo que te pagó).
---------------------------------------------------------------------------
local function nombreDe(id)
	local n = N.Cliente and N.Cliente.NombreObjeto and N.Cliente.NombreObjeto(id)
	return type(n) == "string" and n ~= "" and n or ("#" .. tostring(id))
end

function Me.Vendido(v)
	if type(v) ~= "table" or type(v.lista) ~= "table" then return "" end
	local porId, orden = {}, {}
	for _, x in ipairs(v.lista) do
		local s = porId[x.id]
		if not s then s = { id = x.id, cantidad = 0, ganado = 0 } porId[x.id] = s orden[#orden + 1] = s end
		s.cantidad, s.ganado = s.cantidad + (x.cantidad or 1), s.ganado + (x.cantidad or 1) * (x.precio or 0)
	end
	table.sort(orden, function(a, b) return a.ganado > b.ganado end)
	local lineas = {}
	for i, s in ipairs(orden) do
		if i > VER_MAX then
			lineas[#lineas + 1] = format(L["y %d más"], #orden - VER_MAX)
			break
		end
		lineas[#lineas + 1] = format("%s ×%d  ·  %s", nombreDe(s.id), s.cantidad, N.Dinero(s.ganado))
	end
	return table.concat(lineas, "\n")
end

local function idDe(link) return type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil end

function Me.Recomprar(v)
	if type(v) ~= "table" or type(v.lista) ~= "table" then return 0 end
	if enCombate() then
		N.Imprimir(L["Lo hago en cuanto termine la pelea."])
		N.FueraDeCombate("comodidades.recomprar", function() Me.Recomprar(v) end)
		return 0
	end
	if not comercianteAbierto() then
		N.Imprimir(L["El comerciante solo lo guarda mientras sigues con él."])
		return 0
	end
	local cuantos, enlace, info, comprar = juego("GetNumBuybackItems"), juego("GetBuybackItemLink"), juego("GetBuybackItemInfo"), juego("BuybackItem")
	if not (cuantos and enlace and comprar) then return 0 end
	-- Cuántas de cada objeto vendiste en esta venta (no más que eso).
	local quedan = {}
	for _, x in ipairs(v.lista) do quedan[x.id] = (quedan[x.id] or 0) + 1 end
	local hechas, pagado = 0, 0
	local okN, n = pcall(cuantos)
	local i = okN and num(n) or 0
	while i >= 1 do
		local ok, link = pcall(enlace, i)
		local id = ok and idDe(N.Leer(link)) or nil
		if id and (quedan[id] or 0) > 0 then
			local precio = 0
			if info then
				local ok2, _, _, p = pcall(info, i)
				precio = ok2 and num(p) or 0
			end
			local m = juego("GetMoney")
			local okM, oro = pcall(m or function() return 0 end)
			if (okM and num(oro) or 0) < precio then break end
			if pcall(comprar, i) then
				quedan[id] = quedan[id] - 1
				hechas, pagado = hechas + 1, pagado + precio
			end
		end
		i = i - 1
	end
	if hechas > 0 then
		v.recomprado = true
		N.Imprimir(format(L["Recompré %s por %s."], N.Plural(hechas, L["%d cosa"], L["%d cosas"]), N.Dinero(pagado)))
	else
		N.Imprimir(L["Ya no está en «Recompra»: el comerciante solo lo guarda mientras sigues con él."])
	end
	N.Emitir("ALFA_RECOMPRADO", v, hechas)
	return hechas
end

function Me.VerVendido(v)
	local K = N.Kit
	if not (K and K.Dialogo) or type(v) ~= "table" then return false end
	local abiertoAhora = comercianteAbierto()
	K.Dialogo({ titulo = L["Lo que vendí"], icono = "ic-oro", pedido = true, texto = Me.Vendido(v),
		aceptar = abiertoAhora and L["Recomprar"] or L["Listo"], cancelar = abiertoAhora and L["Cerrar"] or false,
		alAceptar = function() if comercianteAbierto() then Me.Recomprar(v) end end })
	return true
end

function Me.Guardada(n) return guardadas[tonumber(n) or 0] end

-- El clic en «[Ver lo que vendí]» del chat.
function Me.AlEnlace(link)
	if type(link) ~= "string" or N.Secreto(link) or link:sub(1, #PREFIJO) ~= PREFIJO then return false end
	local v = guardadas[tonumber(link:sub(#PREFIJO + 1)) or 0]
	if v then
		Me.VerVendido(v)
	else
		N.Imprimir(L["Ya no está en «Recompra»: el comerciante solo lo guarda mientras sigues con él."])
	end
	return true
end

do
	local ER = rawget(_G, "EventRegistry")
	if type(ER) == "table" and type(ER.RegisterCallback) == "function" then
		pcall(ER.RegisterCallback, ER, "SetItemRef", function(_, l) M.Seguro(Me.AlEnlace, l) end, Me)
	elseif type(rawget(_G, "SetItemRef")) == "function" and hooksecurefunc then
		hooksecurefunc("SetItemRef", function(l) M.Seguro(Me.AlEnlace, l) end)
	end
end

---------------------------------------------------------------------------
-- La visita (lo que se hace solo al abrir)
---------------------------------------------------------------------------
function Me.AlAbrir()
	if venta then terminar("cerrado") end
	parar()
	abierto = true
	pedidas = nil
	ultima = {}
	if Ca.Mayus() then
		-- 1.5.7 (P6): ya conoces el gesto: su pista no sale más.
		if N.PistaAprendida and Ca.Activa("sellJunk") then N.PistaAprendida("comodidades.venta") end
		return
	end
	local cola = {}
	if Ca.Activa("sellJunk") then
		local C = cont()
		if C and C.GetContainerNumSlots then
			for bolsa = 0, Ca.UltimaBolsa() do
				local ok, n = pcall(C.GetContainerNumSlots, bolsa)
				for ranura = 1, ok and num(n) or 0 do
					local id = Me.Basura(bolsa, ranura)
					if id then cola[#cola + 1] = { bolsa, ranura, id } end
				end
			end
		end
	end
	if #cola == 0 then
		-- Sin nada que vender: solo la reparación, con su línea.
		-- (reparar da «costo, conHermandad» o «nil, faltó»: el 2.º valor es lo que faltó)
		local c, b = reparar(false)
		local v = { vendidas = 0, ganado = 0, lista = {}, reparado = c, conHermandad = c and b or nil, sinDinero = not c and b or nil, op = {} }
		ultima = v
		local linea = Me.Linea(v)
		if linea ~= "" then N.Imprimir(linea) end
		return
	end
	Me.Vender(cola, { motivo = "auto", releer = Me.Basura, reparar = "auto" })
end

function Me.AlCerrar()
	if venta then terminar("cerrado") end
	abierto = false
	parar()
	pedidas = nil
end

function Me.Visita() return ultima end

-- 1.5.0: todavía vendiendo (Compras.lua espera a que termine para comprar).
function Me.Ocupado() return abierto and venta ~= nil end

-- La venta de los demás módulos necesita saber si el comerciante está abierto
-- aunque la venta sola esté apagada (Ca.MientrasOn solo escucha con ella prendida).
N.Evento("MERCHANT_SHOW", function() abierto = true end)
N.Evento("MERCHANT_CLOSED", function() if venta then terminar("cerrado") end abierto = false end)
Ca.MientrasOn({ "sellJunk", "autoRepair" }, "MERCHANT_SHOW", function() Me.AlAbrir() end)
N.Evento("PLAYER_LOGOUT", function() if venta then terminar("cerrado") end abierto = false end)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if (ruta == "qol.sellJunk" or ruta == "qol" or ruta == "") and venta and venta.op.motivo == "auto" and not Ca.Activa("sellJunk") then terminar("apagado") end
end)

-- 1.5.6 (L1): la única venta, para Comercio y Bolsas.
do
	local C = AlfaComodidades
	C.Vender = function(lista, op) return Me.Vender(lista, op) end
	C.Vendiendo = function() return Me.Vendiendo() end
	C.CancelarVenta = function() Me.CancelarVenta() end
	C.AvanceVenta = function() return Me.Avance() end
	C.UltimaVenta = function() return Me.Visita() end
	C.VerVendido = function(v) return Me.VerVendido(v) end
	C.Recomprar = function(v) return Me.Recomprar(v) end
	C.Vendido = function(v) return Me.Vendido(v) end
	C.LineaVenta = function(v) return Me.Linea(v) end
end

-- 1.5.7 (P6): Lya también lo sabe contar (Pregúntale a Lya).
N.AlConectar(function()
	local Lya = rawget(_G, "AlfaLya")
	if type(Lya) ~= "table" or type(Lya.Ensenar) ~= "function" then return end
	pcall(Lya.Ensenar, { id = "comodidades.venta", icono = "ic-oro", modulo = "comodidades",
		pregunta = L["¿Cómo hablo con un comerciante sin que venda lo gris?"],
		respuesta = L["Mantén presionado Mayús al hablar con él: esa vez no vendo nada ni reparo. La siguiente vuelve a ser como siempre."] })
end)
