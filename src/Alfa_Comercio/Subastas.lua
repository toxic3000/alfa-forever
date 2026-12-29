-- Alfa - Comercio: tus subastas, lo que tienes a la venta (1.4.2). toxic3000 / La Jauría. GPL-3.0.
--
-- Lo que pusiste a la venta se olvida en cuanto cierras la casa de subastas:
-- cuántas cosas tienes publicadas, cuánto valen, cuáles ya se vendieron y
-- cuándo vencen. Alfa lo recuerda por personaje (de toda tu cuenta) y lo
-- dice en la página de Comercio, en el cuadro de cada objeto («3 en la
-- subasta», Alfa_Bolsas) y en la ayuda al subastar («La última vez lo
-- pusiste a…», Vender.lua). Al abrir la subasta, si algo se vendió desde la
-- última vez, un aviso lo dice.
--
-- Solo se lee: nada se publica, cancela ni compra.
-- API (Blizzard_APIDocumentationGenerated/AuctionHouseDocumentation.lua, sin
-- HasRestrictions):
--   C_AuctionHouse.QueryOwnedAuctions(sorts)   (se pide una vez al abrir)
--   OWNED_AUCTIONS_UPDATED -> C_AuctionHouse.GetOwnedAuctions() o
--     GetNumOwnedAuctions + GetOwnedAuctionInfo(i): { auctionID, itemKey,
--     itemLink, status (0 en venta, 1 vendida), quantity, timeLeftSeconds,
--     buyoutAmount, bidAmount }
--   AUCTION_HOUSE_AUCTION_CREATED -> se vuelve a pedir (para el precio nuevo)
-- 1.4.3 (plan 4): buyoutAmount, sin adivinar. La documentación del juego da
-- dos maneras de publicar: PostCommodity(item, duración, cantidad, unitPrice)
-- para lo que se apila (materiales: «commodity») y PostItem(item, duración,
-- cantidad, bid, buyout) para el resto. Tu subasta devuelve el precio como lo
-- publicaste: por unidad si es «commodity» y el total de la pila si no.
-- Cuál es cada objeto lo dice C_AuctionHouse.GetItemKeyInfo(itemKey).isCommodity
-- (o lo que Alfa vio: sus búsquedas de «commodity», Precios.lua). Sin saberlo,
-- se toma como lo pide PostItem (el total). Antes se elegía «lo que más se
-- parece al precio que conozco», y fallaba con precios viejos.
-- Además, al publicar, hooksecurefunc(C_AuctionHouse, "PostCommodity"/"PostItem")
-- anota el precio por unidad tal como lo pusiste (solo se lee: el gancho
-- seguro corre después y no ensucia la publicación).
-- 1.4.3: la subasta tiene un límite de mensajes (AUCTION_HOUSE_THROTTLED_*):
-- Alfa ya no vuelve a pedir tus subastas solo al publicar o cancelar (podía
-- comerse tu siguiente publicación o compra). Pide una vez al abrir, si el
-- juego está libre (IsThrottledMessageSystemReady) y no acabas de pedir algo
-- tú; lo demás lo lee de lo que la propia ventana pide.
--
-- Datos de la cuenta: N.Datos("comercio").subastas["Nombre-Reino"] =
--   { t = cuándo se leyó, reino, lista = { { id, q, u (cobre c/u), fin, v (1 vendida), n } } }
-- y por reino (M.Reino().mio[id] = { u, t }): el último precio que pusiste.
--
--   Su.Leer() -> n            Su.Todas() -> { { clave, nombre, propio, o... } }
--   Su.EnSubasta(id) -> n     Su.UltimoPrecio(id) -> cobre c/u, cuándo
--   Su.Resumen() -> { activas, vendidas, vencidas, valor, vendido, proxima, personajes }

local _, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = M.L

local type, ipairs, pairs, pcall, tonumber, floor, max, min, format =
	type, ipairs, pairs, pcall, tonumber, math.floor, math.max, math.min, string.format

local Su = {}
M.Subastas = Su

local MAX_LISTA = 200 -- 1.8.7 (C2): antes 120; la subasta deja 200 puestas y 80 no se contaban
local VIEJA = 7 * 86400 -- una foto de más de una semana ya no dice nada

local function encendido() return M.Ajuste("subastas") ~= false end
local function num(v) return N.LeerNumero(v) end -- 1.4.3: nunca tonumber(N.Leer(v)): con un secreto daba tonumber(nil)

local function raiz()
	local d = M.Datos()
	d.subastas = type(d.subastas) == "table" and d.subastas or {}
	return d.subastas
end

local function api()
	local AH = rawget(_G, "C_AuctionHouse")
	return type(AH) == "table" and AH or nil
end

-- ¿Se vende como «commodity» (precio por unidad)? -> true | false | nil (no se sabe)
function Su.EsCommodity(id, itemKey)
	local AH = api()
	if AH and type(AH.GetItemKeyInfo) == "function" then
		local key = type(itemKey) == "table" and itemKey or (id and { itemID = id, itemLevel = 0, itemSuffix = 0, battlePetSpeciesID = 0 })
		if key then
			local ok, info = pcall(AH.GetItemKeyInfo, key)
			if ok and type(info) == "table" then
				local c = N.Leer(info.isCommodity)
				if type(c) == "boolean" then return c end
			end
		end
	end
	if M.EsCommodityVisto then return M.EsCommodityVisto(id) end
	return nil
end

-- El precio por unidad de una subasta tuya (ver arriba).
function Su.Unidad(id, total, cantidad, itemKey)
	total, cantidad = num(total), max(1, num(cantidad) or 1)
	if not total or total <= 0 then return nil end
	if cantidad <= 1 then return total end
	if Su.EsCommodity(id, itemKey) then return total end
	return floor(total / cantidad + 0.5)
end

local function info(AH, i)
	if type(AH.GetOwnedAuctionInfo) ~= "function" then return nil end
	local ok, o = pcall(AH.GetOwnedAuctionInfo, i)
	return ok and type(o) == "table" and o or nil
end

local function todasDelJuego(AH)
	if type(AH.GetOwnedAuctions) == "function" then
		local ok, t = pcall(AH.GetOwnedAuctions)
		if ok and type(t) == "table" then return t end
	end
	local out = {}
	local n = 0
	if type(AH.GetNumOwnedAuctions) == "function" then
		local ok, v = pcall(AH.GetNumOwnedAuctions)
		n = ok and num(v) or 0
	end
	for i = 1, min(n or 0, MAX_LISTA) do
		local o = info(AH, i)
		if o then out[#out + 1] = o end
	end
	return out
end

local function nombreDe(o, id)
	local link = N.Leer(o.itemLink)
	if type(link) == "string" then
		local nombre = link:match("%[(.-)%]")
		if nombre and nombre ~= "" then return nombre end
	end
	local CI = rawget(_G, "C_Item")
	local f = (type(CI) == "table" and CI.GetItemInfo) or rawget(_G, "GetItemInfo")
	if type(f) == "function" and id then
		local ok, n = pcall(f, id)
		if ok and type(N.Leer(n)) == "string" then return N.Leer(n) end
	end
	return nil
end

-- Lee lo que el juego dice de tus subastas y lo guarda. -> cuántas, vendidas nuevas, cobre de esas
function Su.Leer()
	local AH = api()
	if not AH then return 0, 0, 0 end
	local ahora = M.Ahora()
	local clave = M.ClavePersonaje()
	local R = raiz()
	local antes = R[clave]
	local yaVendidas = {}
	for _, o in ipairs(type(antes) == "table" and type(antes.lista) == "table" and antes.lista or {}) do
		if o.v == 1 and o.a then yaVendidas[o.a] = true end
	end
	local lista, nuevas, cobreNuevas = {}, 0, 0
	local mio = M.Reino().mio
	if type(mio) ~= "table" then mio = {} M.Reino().mio = mio end
	for _, o in ipairs(todasDelJuego(AH)) do
		if #lista >= MAX_LISTA then break end
		local key = type(o.itemKey) == "table" and o.itemKey or {}
		local id = num(key.itemID)
		if id then
			local q = max(1, num(o.quantity) or 1)
			local u = Su.Unidad(id, o.buyoutAmount or o.bidAmount, q, o.itemKey)
			local seg = num(o.timeLeftSeconds)
			local vendida = num(o.status) == 1
			local a = num(o.auctionID)
			local e = { id = id, q = q, u = u, a = a, n = nombreDe(o, id), v = vendida and 1 or nil,
				fin = (not vendida and seg and seg > 0) and (ahora + seg) or nil }
			lista[#lista + 1] = e
			if e.n then M.TusVentas.Aprender(e.n, id) end -- 1.9.8: para reconocer su carta
			if vendida and not (a and yaVendidas[a]) then
				nuevas = nuevas + 1
				cobreNuevas = cobreNuevas + (u or 0) * q
			end
			-- El último precio que pusiste a ese objeto (solo de lo que sigue en venta).
			if u and not vendida then mio[id] = { u, ahora } end
		end
	end
	R[clave] = { t = ahora, reino = M.ClaveReino(), nombre = M.NombrePersonaje(), lista = lista }
	return #lista, nuevas, cobreNuevas
end

-- Las subastas de todos tus personajes: { { clave, nombre, propio, id, q, u, fin, v, n } }
-- 1.8.7 (C2): con 200 subastas, preguntar por cada objeto de tus bolsas armaba y ordenaba las 200 cada vez (0,75 ms
-- cada una; 150 ms por 200 objetos). Ahora la lista ya ordenada se guarda mientras nada cambie (la misma lista de
-- cada personaje, con el mismo largo y la misma hora de lectura) y no pase de un minuto.
local cacheTodas
-- La «firma»: por cada personaje con lista, su lista (la misma tabla), su largo y su hora de lectura; más el minuto y
-- quién eres. Se compara pieza por pieza (sin pasar tablas ni números por texto, que en una mazmorra con secretos no
-- se puede ordenar).
local function firmaTodas(ahora)
	local claves = {}
	for clave, s in pairs(raiz()) do
		if type(clave) == "string" and type(s) == "table" and type(s.lista) == "table" then claves[#claves + 1] = clave end
	end
	table.sort(claves)
	-- Con secretos (una mazmorra de Forever) no se puede comparar quién eres: sin caché, como antes.
	local yo, minuto = M.ClavePersonaje(), N.Leer and N.Leer(ahora)
	if N.Secreto(yo) or N.Secreto(ahora) or type(minuto) ~= "number" then return nil end
	local firma = { yo = yo, minuto = math.floor(minuto / 60), n = #claves }
	for i, clave in ipairs(claves) do
		local s = raiz()[clave]
		firma[i] = { clave = clave, lista = s.lista, largo = #s.lista, t = s.t }
	end
	return firma
end

local function mismaFirma(a, b)
	if not (a and b) or a.yo ~= b.yo or a.minuto ~= b.minuto or a.n ~= b.n then return false end
	for i = 1, a.n do
		local x, y = a[i], b[i]
		if x.clave ~= y.clave or x.lista ~= y.lista or x.largo ~= y.largo or x.t ~= y.t then return false end
	end
	return true
end

function Su.Todas()
	local ahora = M.Ahora()
	local firma = firmaTodas(ahora)
	if not firma then return Su.TodasNuevas() end
	if cacheTodas and mismaFirma(cacheTodas.firma, firma) then return cacheTodas.out end
	local out = Su.TodasNuevas()
	cacheTodas = { firma = firma, out = out }
	return out
end

function Su.TodasNuevas()
	local out = {}
	local propio = M.ClavePersonaje()
	local ahora = M.Ahora()
	for clave, s in pairs(raiz()) do
		if type(s) == "table" and type(s.lista) == "table" and (tonumber(s.t) or 0) > ahora - VIEJA then
			for _, o in ipairs(s.lista) do
				if type(o) == "table" and o.id then
					out[#out + 1] = { clave = clave, nombre = s.nombre or clave, propio = clave == propio,
						id = o.id, q = o.q or 1, u = o.u, fin = o.fin, v = o.v, n = o.n }
				end
			end
		end
	end
	-- Lo vendido primero; luego lo que vence antes.
	table.sort(out, function(a, b)
		if (a.v or 0) ~= (b.v or 0) then return (a.v or 0) > (b.v or 0) end
		local fa, fb = a.fin or math.huge, b.fin or math.huge
		if fa ~= fb then return fa < fb end
		return tostring(a.n or a.id) < tostring(b.n or b.id)
	end)
	return out
end

-- Cuántos de ese objeto tienes a la venta (todos tus personajes, sin lo vendido ni lo vencido).
function Su.EnSubasta(id)
	id = tonumber(id)
	if not id or not encendido() then return 0 end
	local ahora, n = M.Ahora(), 0
	for _, o in ipairs(Su.Todas()) do
		if o.id == id and o.v ~= 1 and (not o.fin or o.fin > ahora) then n = n + (o.q or 1) end
	end
	return n
end

-- El último precio por unidad que le pusiste a ese objeto (en este reino). -> cobre, cuándo | nil
function Su.UltimoPrecio(id)
	id = tonumber(id)
	local m = id and type(M.Reino().mio) == "table" and M.Reino().mio[id]
	if type(m) == "table" and type(m[1]) == "number" then return m[1], m[2] end
	return nil
end

function Su.Resumen()
	local r = { activas = 0, vendidas = 0, vencidas = 0, valor = 0, vendido = 0, personajes = 0 }
	local ahora, vistos = M.Ahora(), {}
	for _, o in ipairs(Su.Todas()) do
		if not vistos[o.clave] then vistos[o.clave] = true r.personajes = r.personajes + 1 end
		local total = (o.u or 0) * (o.q or 1)
		if o.v == 1 then
			r.vendidas, r.vendido = r.vendidas + 1, r.vendido + total
		elseif o.fin and o.fin <= ahora then
			r.vencidas = r.vencidas + 1
		else
			r.activas, r.valor = r.activas + 1, r.valor + total
			if o.fin and (not r.proxima or o.fin < r.proxima) then r.proxima = o.fin end
		end
	end
	return r
end

-- «vence en 3 h» / «vence en 25 min» / «venció».
function Su.Vence(fin)
	if not fin then return L["en venta"] end
	local s = fin - M.Ahora()
	if s <= 0 then return L["venció: llega por el buzón"] end
	if s < 3600 then return format(L["vence en %d min"], max(1, floor(s / 60))) end
	if s < 2 * 86400 then return format(L["vence en %d h"], floor(s / 3600 + 0.5)) end
	return format(L["vence en %d d"], floor(s / 86400 + 0.5))
end

---------------------------------------------------------------------------
-- Con la subasta abierta: se pide la lista una vez y se lee cuando llega.
---------------------------------------------------------------------------
local abierta, avisada = false, false

local ultimoMensaje = 0 -- GetTime() del último mensaje a la subasta (tuyo o de Alfa)

local function libre()
	local AH = api()
	if not AH then return false end
	if type(AH.IsThrottledMessageSystemReady) == "function" then
		local ok, listo = pcall(AH.IsThrottledMessageSystemReady)
		if ok and N.Leer(listo) == false then return false end
	end
	local t = GetTime and GetTime() or 0
	return t - ultimoMensaje >= 3
end
Su.Libre = libre

local function pedir()
	if not (abierta and encendido()) then return false end
	local AH = api()
	if not (AH and type(AH.QueryOwnedAuctions) == "function") then return false end
	if not libre() then return false end
	pcall(AH.QueryOwnedAuctions, {})
	return true
end
Su.Pedir = pedir

-- Al publicar: el precio por unidad tal como lo pusiste (ganchos seguros).
local function itemDe(loc)
	local CI = rawget(_G, "C_Item")
	if type(loc) ~= "table" or type(CI) ~= "table" or type(CI.GetItemID) ~= "function" then return nil end
	local ok, id = pcall(CI.GetItemID, loc)
	return ok and num(id) or nil
end
-- 1.9.8: el nombre con que se publica (con su sufijo, «... del mono»): es el que traerá la carta.
local function nombrePuesto(loc)
	local CI = rawget(_G, "C_Item")
	for _, f in ipairs({ "GetItemLink", "GetItemName" }) do
		if type(CI[f]) == "function" then
			local ok, v = pcall(CI[f], loc)
			v = ok and N.Leer(v) or nil
			if type(v) == "string" and v ~= "" then return f == "GetItemName" and v or v:match("%[(.-)%]") end
		end
	end
	return nil
end
function Su.AlPublicar(loc, cantidad, unidad)
	local id = itemDe(loc)
	if id then
		M.TusVentas.Aprender(nombrePuesto(loc) or nombreDe({}, id), id)
		if M.Visita then M.Visita.AlPublicar(id) end
	end
	unidad = num(unidad)
	if not (id and unidad and unidad > 0) then return end
	local mio = M.Reino().mio
	if type(mio) ~= "table" then mio = {} M.Reino().mio = mio end
	mio[id] = { floor(unidad + 0.5), M.Ahora() }
end
-- 1.9.4 (3): lo que baje tu oro justo después de publicar es el depósito, no un gasto (N.Oro)
local function alPagarDeposito() if N.Oro and N.Oro.Pista then N.Oro.Pista("deposito") end end
local enganchado = {}
function Su.Enganchar()
	local AH = api()
	if not AH or type(hooksecurefunc) ~= "function" then return end
	if type(AH.PostCommodity) == "function" and not enganchado.c then
		enganchado.c = true
		hooksecurefunc(AH, "PostCommodity", function(loc, _, q, unitPrice) alPagarDeposito() pcall(Su.AlPublicar, loc, q, unitPrice) end)
	end
	if type(AH.PostItem) == "function" and not enganchado.i then
		enganchado.i = true
		hooksecurefunc(AH, "PostItem", function(loc, _, q, bid, buyout)
			alPagarDeposito()
			local total = num(buyout) or num(bid)
			q = max(1, num(q) or 1)
			if total then pcall(Su.AlPublicar, loc, q, total / q) end
		end)
	end
end

-- 1.7.2 (37): lo vendido que te espera en el buzón, junto (antes cada visita a la subasta contaba solo lo suyo).
-- Al abrir el buzón ya lo ves ahí: empieza de cero.
local function porCobrar()
	local d = N.DatosPersonaje("comercio")
	if type(d.porCobrar) ~= "table" then d.porCobrar = { n = 0, cobre = 0 } end
	return d.porCobrar
end
Su.PorCobrar = porCobrar
N.SirveSi("comercio.porCobrar", function() return porCobrar().n > 0 end)
N.Evento("MAIL_SHOW", function()
	local p = porCobrar()
	if p.n == 0 then return end
	p.n, p.cobre = 0, 0
	N.YaNoSirve("comercio.porCobrar")
end)

local function alLlegar()
	if not encendido() then return end
	local _, nuevas, cobre = Su.Leer()
	M.Cambio()
	local p = porCobrar()
	p.n, p.cobre = p.n + nuevas, p.cobre + cobre
	if nuevas > 0 and not avisada and K and K.Aviso then
		avisada = true
		nuevas, cobre = p.n, p.cobre
		K.Aviso({
			id = "comercio.subastasVendidas", icono = "ic-oro", tono = "exito", duracion = 10, prioridad = "util",
			sirve = "comercio.porCobrar", primero = true,
			titulo = N.Plural(nuevas, L["¡Se vendió %d de tus subastas!"], L["¡Se vendieron %d de tus subastas!"]),
			texto = (cobre > 0 and format(L["Unos %s, menos la comisión."], M.Dinero(cobre)) .. " " or "") .. L["El dinero te espera en el buzón."],
			donde = L["Comercio > Tus subastas"],
			-- 1.4.3 (UX-B19): y la flecha al buzón más cercano, a un clic.
			acciones = { { texto = L["Llévame al buzón"], alClic = function()
				local Ce = rawget(_G, "AlfaCerca")
				if type(Ce) == "table" and type(Ce.Ir) == "function" then pcall(Ce.Ir, "mailbox") end
			end } },
		})
	end
end
Su.AlLlegar = alLlegar

N.Evento("AUCTION_HOUSE_SHOW", function()
	abierta, avisada = true, false
	Su.Enganchar()
	-- Después del escaneo del motor y de la barra (no se pisan): 1,5 s; si la
	-- subasta está ocupada (lo que pediste tú), una vez más a los 4 s y ya.
	N.Una("comercio.subastas", 1.5, function()
		if not pedir() then N.Una("comercio.subastas", 4, pedir) end
	end)
end)
N.Evento("AUCTION_HOUSE_CLOSED", function() abierta = false end)
N.Evento("OWNED_AUCTIONS_UPDATED", function() N.Una("comercio.subastasLeer", 0.3, alLlegar) end)
-- Cada mensaje a la subasta (comprar, publicar, buscar) cuenta: Alfa espera.
for _, ev in ipairs({ "AUCTION_HOUSE_THROTTLED_MESSAGE_SENT", "AUCTION_HOUSE_THROTTLED_MESSAGE_QUEUED" }) do
	N.Evento(ev, function() ultimoMensaje = GetTime and GetTime() or 0 end)
end

-- Para Alfa_Bolsas (el cuadro «Tienes N») y quien quiera.
AlfaComercio = type(rawget(_G, "AlfaComercio")) == "table" and rawget(_G, "AlfaComercio") or {}
AlfaComercio.EnSubasta = function(id) return Su.EnSubasta(id) end
AlfaComercio.UltimoPrecio = function(id) return Su.UltimoPrecio(id) end
-- 1.9.4 (5): lo que te espera en el buzón -> cuántas: las ventas de este personaje desde la última vez que lo abriste y las
-- cartas con dinero que dejaste ahí (Semana.lua). La foto de la subasta no sirve: las sigue enseñando ya cobradas.
AlfaComercio.PorCobrar = function() return (tonumber(porCobrar().n) or 0) + (M.CartasConDinero and M.CartasConDinero() or 0) end
