-- Alfa - Comercio: «Siempre a la mano», reponer con un clic en el comerciante (1.4.2). toxic3000 / La Jauría. GPL-3.0.
--
-- El agua, las flechas, los venenos, el hilo o los frascos se compran una y
-- otra vez: Mayús+clic, escribir el número, aceptar, y otra vez con lo
-- siguiente. Con Alfa eliges lo que quieres llevar siempre y cuánto
-- («Agua refrescante: 40»); al hablar con un comerciante que lo vende, un
-- aviso dice lo que falta y lo que cuesta, y «Comprar» lo repone todo con un
-- clic. También ofrece lo que te falta de tu lista de compras (el hilo o el
-- fundente de una receta) si ese comerciante lo vende.
--
-- Cómo se llena la lista: si compras lo mismo en dos visitas distintas,
-- Alfa pregunta una vez «¿Siempre a la mano?»; en la página de Comercio
-- (sección «Siempre a la mano») cambias la cantidad o lo quitas; y con
-- /alfa comercio reponer <objeto> <cantidad>.
--
-- Nunca compra solo: la compra es tu clic en «Comprar», fuera de combate, en
-- la pestaña de comprar, con dinero (lo que pide otra moneda u objetos se
-- deja al juego) y sin pasar de lo que te alcanza ni de lo que tiene.
-- API (la de Pila.lua): GetMerchantNumItems, GetMerchantItemID(i),
-- C_MerchantFrame.GetItemInfo(i) | GetMerchantItemInfo(i),
-- GetMerchantItemMaxStack(i), BuyMerchantItem(i, n) (n: objetos).
-- 1.4.3 (plan 3): la cantidad de BuyMerchantItem(i, n) es en OBJETOS, no en
-- compras: la ventana del juego la arma con StackSplitFrame (Mainline
-- StackSplitFrame.lua, OpenStackSplitFrame(maxStack, ..., stackCount): minSplit
-- = stackCount, el número sube de paquete en paquete) y la pasa tal cual. Por
-- eso n siempre es un múltiplo del paquete (stackCount de
-- C_MerchantFrame.GetItemInfo) y nunca más que GetMerchantItemMaxStack(i) de
-- un jalón. Nunca de más: se compran los paquetes enteros que caben en lo que
-- falta; solo si un paquete es más grande que todo lo que pediste se compra
-- uno. Y un tope de oro por visita (comercio.reponerTope, en oro; 0 = sin tope).
-- Ajustes comercio.reponer y comercio.reponerLista (sí), comercio.reponerTope (10).
-- Por personaje: N.DatosPersonaje("comercio").reponer = { [id] = cantidad },
--   .reponerVistos = { [id] = { visitas, ultima } }, .reponerNo = { [id] = true }
--
--   Rp.Plan() -> { { i, id, nombre, objetos, costo, motivo = "siempre" | "lista" } }, costo
--   Rp.Comprar(plan) -> objetos, costo     Rp.Poner(id, n) / Rp.Quitar(id) / Rp.Lista()
-- 1.4.9 (R43): el comerciante más cercano que vende lo tuyo. En cada visita,
-- de lo «siempre a la mano» que ese comerciante vende se anota quién es
-- (.reponerDonde[id] = { índice de Precios.lua, ... }, los 6 más nuevos; su
-- lugar es el de comerciantesPos). Solo comerciantes que visitaste: así
-- siempre es de tu facción. «Llévame» pone la flecha (N.Viaje.Destino); el
-- más cercano se mide con la ruta de Alfa (N.Viaje.Estimar) o, si no está, en
-- línea recta.
--   Rp.MasCerca(id) -> { nombre, map, x, y, seg, yd } | nil   Rp.MasCercaDeLoQueFalta() -> e, cerca
--
-- 1.5.6 (L2): UN solo «Reponer». Antes había dos, los dos prendidos: este
-- aviso («¿Reponemos lo de siempre?», en cada visita aunque no contestaras) y
-- el botón «Reponer (X)» de Comodidades bajo el comerciante (qol.restock, con
-- su propia lista). Ahora:
--   * una sola lista: esta (la que aprende sola). Lo que tenías puesto a mano
--     en la de Comodidades (/alfa restock <objeto> <cantidad>) se muda aquí una
--     vez (Alfa_Comodidades/Compras.lua);
--   * una sola salida: el botón bajo el comerciante (Comodidades), que compra
--     esta lista más la bebida, la comida y la munición por tipo. Este aviso
--     solo sale la primera vez, para enseñarte el botón; sin el botón (lo
--     apagaste) el aviso es la salida, y si no lo contestas no vuelve a salir
--     por lo mismo (cambia lo que falta o compras con él, y sí).
--   Rp.HayBoton() -> bool    Rp.Comprar(plan) compra también un plan ajeno (los
--   tipos de Comodidades): { { i, objetos }, ... }

local _, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = M.L

local type, ipairs, pairs, pcall, tonumber, floor, max, min, format, unpack =
	type, ipairs, pairs, pcall, tonumber, math.floor, math.max, math.min, string.format, unpack

local Rp = {}
M.Reponer = Rp

local MAX_CANTIDAD = 1000
-- Lo que se repone: consumibles (0), componentes (5), munición (6) y materiales de oficio (7).
local CLASES = { [0] = true, [5] = true, [6] = true, [7] = true }

local function on(k) return M.Ajuste(k) ~= false end
local function num(v) return N.LeerNumero(v) end -- 1.4.3: nunca tonumber(N.Leer(v)): con un secreto daba tonumber(nil)

-- Todo lo que devuelve (GetItemInfo trae la clase en el 12.º lugar).
local function llamar(fn, ...)
	if type(fn) ~= "function" then return nil end
	local r = { pcall(fn, ...) }
	if not r[1] then return nil end
	return unpack(r, 2, table.maxn(r))
end

local function datos()
	local d = N.DatosPersonaje(M.ID)
	d.reponer = type(d.reponer) == "table" and d.reponer or {}
	d.reponerDonde = type(d.reponerDonde) == "table" and d.reponerDonde or {} -- 1.4.9 (R43)
	d.reponerVistos = type(d.reponerVistos) == "table" and d.reponerVistos or {}
	d.reponerNo = type(d.reponerNo) == "table" and d.reponerNo or {}
	return d
end

local function infoObjeto(id)
	local CI = rawget(_G, "C_Item")
	local f = (type(CI) == "table" and CI.GetItemInfo) or rawget(_G, "GetItemInfo")
	local nombre, link, _, _, _, _, _, monton, _, _, _, clase = llamar(f, id)
	return N.Leer(nombre), N.Leer(link), num(monton), num(clase)
end

local function nombreDe(id) return (infoObjeto(id)) or ("#" .. tostring(id)) end

---------------------------------------------------------------------------
-- Tu lista de «siempre a la mano»
---------------------------------------------------------------------------
function Rp.Poner(id, n)
	id, n = tonumber(id), floor(tonumber(n) or 0)
	if not id then return false end
	local d = datos()
	if n <= 0 then d.reponer[id] = nil else d.reponer[id] = min(n, MAX_CANTIDAD) end
	d.reponerNo[id] = nil
	d.reponerIgnorado = nil
	M.Cambio()
	if N.Emitir then N.Emitir("RESTOCK_CHANGED") end -- (el botón de Comodidades se repinta)
	return true
end
function Rp.Quitar(id) return Rp.Poner(id, 0) end
function Rp.Cantidad(id) return datos().reponer[tonumber(id) or 0] end

-- -> { { id, nombre, quieres, tienes } } (por nombre)
function Rp.Lista()
	local out = {}
	for id, n in pairs(datos().reponer) do
		if type(id) == "number" and type(n) == "number" and n > 0 then
			out[#out + 1] = { id = id, nombre = nombreDe(id), quieres = n, tienes = M.EnBolsas(id) }
		end
	end
	table.sort(out, function(a, b) return tostring(a.nombre) < tostring(b.nombre) end)
	return out
end

---------------------------------------------------------------------------
-- Lo que vende este comerciante
---------------------------------------------------------------------------
-- -> nombre, precio por compra, objetos por compra, existencias (-1 sin límite), otra moneda
local function venta(i)
	local CM = rawget(_G, "C_MerchantFrame")
	if type(CM) == "table" and type(CM.GetItemInfo) == "function" then
		local info = llamar(CM.GetItemInfo, i)
		if type(info) ~= "table" then return nil end
		return N.Leer(info.name), num(info.price), num(info.stackCount), num(info.numAvailable), N.Si(info.hasExtendedCost)
	end
	local nombre, _, precio, porCompra, hay, _, _, otra = llamar(rawget(_G, "GetMerchantItemInfo"), i)
	return N.Leer(nombre), num(precio), num(porCompra), num(hay), N.Si(otra)
end

-- Cuántas compras (y objetos) para `faltan` sin pasarse: los paquetes enteros
-- que caben; si un paquete es más grande que todo lo que pediste (`meta`), uno.
-- -> objetos, costo, compras, porCompra
local function cuanto(i, faltan, dinero, meta)
	local _, precio, porCompra, hay, otra = venta(i)
	if not precio or otra or faltan <= 0 then return 0, 0, 0, 1 end
	porCompra = max(1, porCompra or 1)
	local compras = floor(faltan / porCompra)
	if compras == 0 and (meta or faltan) < porCompra then compras = 1 end
	if hay and hay >= 0 then compras = min(compras, hay) end
	if precio > 0 and dinero then compras = min(compras, floor(dinero / precio)) end
	if compras <= 0 then return 0, 0, 0, porCompra end
	return compras * porCompra, compras * precio, compras, porCompra
end

Rp.Cuanto = cuanto

-- El tope de oro por visita (en cobre; nil = sin tope) y lo gastado en esta visita.
local gastado = 0
function Rp.Tope()
	local t = tonumber(M.Ajuste("reponerTope")) or 10
	if t <= 0 then return nil end
	return floor(t * 10000)
end
function Rp.Gastado() return gastado end

local function abierto()
	local MF = rawget(_G, "MerchantFrame")
	return type(MF) == "table" and MF.IsShown and MF:IsShown() and true or false
end

-- Lo que falta y vende este comerciante.
function Rp.Plan()
	local n = num(llamar(rawget(_G, "GetMerchantNumItems"))) or 0
	if n <= 0 then return {}, 0 end
	local d = datos()
	local deLista = {}
	if on("reponerLista") and M.Lista and M.Lista.Materiales then
		local ok, mats = pcall(M.Lista.Materiales)
		for _, m in ipairs(ok and mats or {}) do
			if (m.faltan or 0) > 0 then deLista[m.id] = m.faltan end
		end
	end
	local plan, total = {}, 0
	local dinero = num(GetMoney and GetMoney()) or 0
	local tope = Rp.Tope()
	local topado = false
	if tope then
		local queda = max(0, tope - gastado)
		if queda < dinero then dinero, topado = queda, true end
	end
	local puestos = {}
	for i = 1, min(n, 200) do
		local id = num(llamar(rawget(_G, "GetMerchantItemID"), i))
		if id and not puestos[id] then
			local quiero, motivo, meta = 0, nil, nil
			local siempre = d.reponer[id]
			if on("reponer") and type(siempre) == "number" and siempre > 0 then
				quiero, motivo, meta = max(0, siempre - M.EnBolsas(id)), "siempre", siempre
			end
			if (deLista[id] or 0) > quiero then quiero, motivo, meta = deLista[id], "lista", deLista[id] end
			if quiero > 0 then
				local objetos, costo = cuanto(i, quiero, dinero - total, meta)
				if objetos > 0 then
					puestos[id] = true
					total = total + costo
					plan[#plan + 1] = { i = i, id = id, nombre = (venta(i)) or nombreDe(id), objetos = objetos, costo = costo, motivo = motivo }
				end
			end
		end
	end
	return plan, total, topado
end

local comprando = false

function Rp.Comprar(plan)
	if InCombatLockdown and InCombatLockdown() then
		-- 1.4.8 (U26): queda en espera y se compra al terminar la pelea (si sigues con él).
		N.Imprimir(L["Lo hago en cuanto termine la pelea."])
		N.FueraDeCombate("comercio.reponer", function() if abierto() then Rp.Comprar() end end)
		return 0, 0
	end
	local MF = rawget(_G, "MerchantFrame")
	if type(MF) == "table" and MF.selectedTab and MF.selectedTab ~= 1 then
		N.Imprimir(L["Vuelve a la pestaña de comprar del comerciante y prueba otra vez."])
		return 0, 0
	end
	local buy = rawget(_G, "BuyMerchantItem")
	if type(buy) ~= "function" then return 0, 0 end
	plan = plan or Rp.Plan()
	local objetos, costo, cosas = 0, 0, 0
	comprando = true
	for _, p in ipairs(plan) do
		-- Se vuelve a medir (el dinero y lo que tiene pueden haber cambiado).
		local dinero = num(GetMoney and GetMoney()) or 0
		local tope = Rp.Tope()
		if tope then dinero = min(dinero, max(0, tope - gastado)) end
		local o, c, _, porCompra = cuanto(p.i, p.objetos, dinero, p.objetos)
		if o > 0 then
			local maxVez = num(llamar(rawget(_G, "GetMerchantItemMaxStack"), p.i)) or porCompra
			if maxVez < 1 then maxVez = porCompra end
			local por = maxVez >= porCompra and (maxVez - maxVez % porCompra) or porCompra
			local falta = o
			while falta > 0 do
				local k = min(falta, por)
				if not pcall(buy, p.i, k) then break end
				falta = falta - k
			end
			if falta < o then
				local pagado = floor(c * (o - falta) / o + 0.5)
				objetos, costo, cosas = objetos + (o - falta), costo + pagado, cosas + 1
				gastado = gastado + pagado
			end
		end
	end
	comprando = false
	if cosas > 0 then
		N.Imprimir(format(L["Repuse %s por %s."], N.Plural(cosas, L["%d cosa"], L["%d cosas"]), N.Dinero(costo)))
		-- 1.5.6 (L2): compraste con él: lo que no contestaste antes puede volver a ofrecerse.
		datos().reponerIgnorado = nil
	end
	return objetos, costo
end

---------------------------------------------------------------------------
-- El aviso al abrir el comerciante
---------------------------------------------------------------------------
local function textoPlan(plan)
	local partes = {}
	for k, p in ipairs(plan) do
		if k > 4 then
			partes[#partes + 1] = format(L["y %d más"], #plan - 4)
			break
		end
		partes[#partes + 1] = format("%s ×%d", tostring(p.nombre), p.objetos)
	end
	return table.concat(partes, ", ")
end

-- 1.5.6 (L2): ¿sale el botón «Reponer» de Comodidades bajo el comerciante?
function Rp.HayBoton()
	local C = rawget(_G, "AlfaComodidades")
	if type(C) ~= "table" or type(C.On) ~= "function" or type(C.Manda) ~= "function" then return false end
	local ok, si = pcall(function() return C.On("restock") and C.Manda("restock") end)
	return ok and si and true or false
end

-- La firma de lo que falta (los objetos del plan): el mismo plan sin contestar no se vuelve a ofrecer.
local function firmaPlan(plan)
	local ids = {}
	for _, p in ipairs(plan) do ids[#ids + 1] = tostring(p.id) end
	table.sort(ids)
	return table.concat(ids, ",")
end
Rp.FirmaPlan = firmaPlan

function Rp.Ofrecer()
	if not (on("reponer") or on("reponerLista")) then return nil end
	if InCombatLockdown and InCombatLockdown() then return nil end
	local plan, total, topado = Rp.Plan()
	if #plan == 0 or not (K and K.Aviso) then return nil end
	local d = datos()
	local firma = firmaPlan(plan)
	-- 1.5.6 (L2): con el botón bajo el comerciante, este aviso solo la primera
	-- vez (te enseña el botón); sin él, no se repite lo que no contestaste.
	local boton = Rp.HayBoton()
	local deLista = false
	for _, p in ipairs(plan) do if p.motivo == "lista" then deLista = true end end
	-- (lo de tu lista de compras sí avisa: el comerciante tiene lo que te falta; una vez por lo mismo)
	if boton and not deLista then
		if d.reponerBotonVisto then return nil end
		d.reponerBotonVisto = true
	else
		if d.reponerIgnorado == firma then return nil end
		d.reponerIgnorado = firma
	end
	local o = {
		id = "comercio.reponer", icono = "ic-comercio", tono = "acento", duracion = 20, prioridad = "util",
		titulo = deLista and L["Este comerciante tiene lo que te falta"] or L["¿Reponemos lo de siempre?"],
		texto = textoPlan(plan) .. ": " .. N.Dinero(total) .. "."
			.. (topado and (" " .. format(L["(Hasta tu tope de %s por visita.)"], N.Dinero(Rp.Tope() or 0))) or ""),
		donde = L["Comercio > Siempre a la mano"],
		acciones = { { texto = format(L["Comprar (%s)"], N.DineroTexto and N.DineroTexto(total, true) or N.Dinero(total)), alClic = function() Rp.Comprar() end } },
	}
	if boton then
		o.texto = o.texto .. " " .. L["La próxima vez está en el botón «Reponer» bajo el comerciante."]
	end
	K.Aviso(o)
	return o
end

---------------------------------------------------------------------------
-- Aprender de lo que compras: lo mismo en dos visitas -> «¿Siempre a la mano?»
---------------------------------------------------------------------------
local visita = 0

function Rp.AlComprar(i, n)
	if comprando or not on("reponer") then return end
	local id = num(llamar(rawget(_G, "GetMerchantItemID"), i))
	if not id then return end
	local d = datos()
	if d.reponer[id] or d.reponerNo[id] then return end
	local _, _, _, clase = infoObjeto(id)
	if clase and not CLASES[clase] then return end
	local v = d.reponerVistos[id]
	if type(v) ~= "table" then v = { 0, 0 } d.reponerVistos[id] = v end
	if v[2] == visita then return end
	v[1], v[2] = (tonumber(v[1]) or 0) + 1, visita
	if v[1] < 2 then return end
	local cuantos = tonumber(n) or 1
	N.Una("comercio.reponerPreguntar", 0.6, function() Rp.Preguntar(id, cuantos) end)
end

function Rp.Preguntar(id, comprados)
	local d = datos()
	if d.reponer[id] or d.reponerNo[id] or not (K and K.Aviso) then return nil end
	d.reponerNo[id] = true -- se pregunta una sola vez
	local hasta = max(M.EnBolsas(id), tonumber(comprados) or 1, 1)
	local o = {
		id = "comercio.reponerPregunta", icono = "ic-comercio", tono = "acento", duracion = 15, prioridad = "util",
		titulo = L["¿Siempre a la mano?"],
		texto = format(L["Ya compraste %s en dos visitas. Si quieres, cada vez que un comerciante lo venda te ofrezco reponerlo hasta %d."], nombreDe(id), hasta),
		acciones = { { texto = format(L["Sí, hasta %d"], hasta), alClic = function() Rp.Poner(id, hasta) end } },
	}
	K.Aviso(o)
	return o
end

local envuelta
local function engancharCompra()
	local f = rawget(_G, "BuyMerchantItem")
	if type(f) ~= "function" or f == envuelta or not hooksecurefunc then return end
	hooksecurefunc("BuyMerchantItem", function(i, n) Rp.AlComprar(i, n) end)
	envuelta = rawget(_G, "BuyMerchantItem")
end
Rp.Enganchar = engancharCompra

N.Evento("MERCHANT_SHOW", function()
	-- 1.4.4: la visita lleva la hora (time()), no un contador que vuelve a 0
	-- en cada sesión: así «última» sirve para olvidar lo menos reciente
	-- (Precios.lua) y la 1.ª visita de hoy no se confunde con la de ayer.
	local ahora = type(time) == "function" and tonumber(time()) or 0
	visita = math.max(visita + 1, ahora)
	gastado = 0
	engancharCompra()
	-- Después de que Precios.lua lee los precios (0,3 s).
	N.Una("comercio.reponer", 0.5, function()
		if not abierto() then return end
		pcall(Rp.AnotarDonde)
		Rp.Ofrecer()
	end)
end)

---------------------------------------------------------------------------
-- 1.4.9 (R43): quién vende lo tuyo y cuál te queda más cerca
---------------------------------------------------------------------------
local DONDE = 6
function Rp.AnotarDonde()
	local d = datos()
	local pd = M.Datos()
	local n = num(llamar(rawget(_G, "GetMerchantNumItems"))) or 0
	local f = rawget(_G, "GetMerchantItemID")
	if n <= 0 or type(f) ~= "function" then return 0 end
	local anotados = 0
	for i = 1, n do
		local id = num(llamar(f, i))
		local idx = id and d.reponer[id] and type(pd.comprarDe) == "table" and tonumber(pd.comprarDe[id])
		if idx and type(pd.comerciantesPos) == "table" and pd.comerciantesPos[idx] then
			local lista = type(d.reponerDonde[id]) == "table" and d.reponerDonde[id] or {}
			for k = #lista, 1, -1 do if lista[k] == idx then table.remove(lista, k) end end
			table.insert(lista, 1, idx)
			for k = #lista, DONDE + 1, -1 do lista[k] = nil end
			d.reponerDonde[id] = lista
			anotados = anotados + 1
		end
	end
	-- Lo que ya no está en tu lista se olvida.
	for id in pairs(d.reponerDonde) do if not d.reponer[id] then d.reponerDonde[id] = nil end end
	return anotados
end

local function aYardas(m, x, y)
	local Cl = N.Cliente
	if not (Cl and Cl.MapaAMundo and Cl.PosicionJugador) then return nil end
	local ok, c, wx, wy = pcall(Cl.MapaAMundo, m, x, y)
	local ok2, pc, px, py = pcall(Cl.PosicionJugador)
	if not (ok and ok2 and c and pc and c == pc and wx and px) then return nil end
	local dx, dy = wx - px, wy - py
	return math.sqrt(dx * dx + dy * dy)
end

function Rp.MasCerca(id)
	id = tonumber(id)
	if not id then return nil end
	local d = datos()
	local pd = M.Datos()
	local pos, nombres = pd.comerciantesPos, pd.comerciantes
	if type(pos) ~= "table" then return nil end
	local candidatos, vistos = {}, {}
	for _, idx in ipairs(type(d.reponerDonde[id]) == "table" and d.reponerDonde[id] or {}) do
		if not vistos[idx] then vistos[idx] = true candidatos[#candidatos + 1] = idx end
	end
	local ultimo = type(pd.comprarDe) == "table" and tonumber(pd.comprarDe[id])
	if ultimo and not vistos[ultimo] then candidatos[#candidatos + 1] = ultimo end
	local V = N.Viaje
	local mejor
	for _, idx in ipairs(candidatos) do
		local p = pos[idx]
		if type(p) == "table" and tonumber(p[1]) and tonumber(p[2]) and tonumber(p[3]) then
			local m, x, y = tonumber(p[1]), tonumber(p[2]), tonumber(p[3])
			local seg
			if type(V) == "table" and type(V.Estimar) == "function" and not (InCombatLockdown and InCombatLockdown()) then
				local ok, s = pcall(V.Estimar, nil, { map = m, x = x, y = y })
				if ok and type(s) == "number" then seg = s end
			end
			local yd = aYardas(m, x, y)
			-- 1.5.5 (NAV11): sin el viaje medido, la recta con la cuenta única de N.Viaje (× su rodeo,
			-- a tu paso), como la flecha; antes, yd / 7.
			local costo = seg
			if not costo and yd then
				local okS, s = false, nil
				if type(V) == "table" and type(V.Segundos) == "function" then okS, s = pcall(V.Segundos, yd, { recta = true }) end
				costo = okS and type(s) == "number" and s or yd / 7
			end
			if costo and (not mejor or costo < mejor.costo) then
				mejor = { idx = idx, nombre = type(nombres) == "table" and nombres[idx] or "?", map = m, x = x, y = y, seg = seg, yd = yd, costo = costo }
			elseif not costo and not mejor then
				mejor = { idx = idx, nombre = type(nombres) == "table" and nombres[idx] or "?", map = m, x = x, y = y, costo = math.huge }
			end
		end
	end
	return mejor
end

-- De lo que te falta reponer, el primero con un comerciante conocido. -> e, cerca | nil
function Rp.MasCercaDeLoQueFalta()
	for _, e in ipairs(Rp.Lista()) do
		if e.tienes < e.quieres then
			local c = Rp.MasCerca(e.id)
			if c then return e, c end
		end
	end
	return nil
end

function Rp.Llevar(c)
	local V = N.Viaje
	if not (type(c) == "table" and type(V) == "table" and type(V.Destino) == "function") then return false end
	local ok, t = pcall(V.Destino, c.map, c.x, c.y, c.nombre)
	if ok and t then
		if N.EmpezarRuta then pcall(N.EmpezarRuta) end
		return true
	end
	return false
end

-- 1.5.6 (L2): para el botón único de Comodidades.
AlfaComercio = type(rawget(_G, "AlfaComercio")) == "table" and rawget(_G, "AlfaComercio") or {}
AlfaComercio.Reponer = {
	Plan = function() return Rp.Plan() end,
	Comprar = function(plan) return Rp.Comprar(plan) end,
	Cantidad = function(id) return Rp.Cantidad(id) end,
	Poner = function(id, n) return Rp.Poner(id, n) end,
	Lista = function() return Rp.Lista() end,
	Encendido = function() return on("reponer") or on("reponerLista") end,
}

-- /alfa comercio reponer [<objeto> <cantidad> | quitar <objeto>]
function Rp.Comando(arg)
	arg = type(arg) == "string" and arg or ""
	local quitar = arg:match("^%s*quitar%s+(.+)$") or arg:match("^%s*remove%s+(.+)$")
	local cosa, n = (quitar or arg):match("^%s*(.-)%s+(%d+)%s*$")
	if quitar then cosa, n = quitar, nil end
	if not cosa then cosa = arg:match("^%s*(.-)%s*$") end
	if cosa == "" then
		local lista = Rp.Lista()
		if #lista == 0 then
			N.Imprimir(L["Aún no tienes nada «siempre a la mano». Uso: /alfa comercio reponer <objeto> <cantidad>"])
		else
			for _, e in ipairs(lista) do N.Imprimir(format(L["%s: %d (llevas %d)"], tostring(e.nombre), e.quieres, e.tienes)) end
		end
		return
	end
	local id = tonumber(cosa:match("item:(%d+)") or cosa)
	if not id and M.BuscarPorNombre then id = M.BuscarPorNombre(cosa) end
	if not id then
		N.Imprimir(L["Aún no conozco ese objeto. Pásale el ratón encima y vuelve a intentarlo."])
		return
	end
	if quitar then
		Rp.Quitar(id)
		N.Imprimir(format(L["%s ya no está en «Siempre a la mano»."], nombreDe(id)))
		return
	end
	n = tonumber(n) or 20
	Rp.Poner(id, n)
	N.Imprimir(format(L["Listo: Alfa te ofrecerá reponer %s hasta %d."], nombreDe(id), min(n, MAX_CANTIDAD)))
end
