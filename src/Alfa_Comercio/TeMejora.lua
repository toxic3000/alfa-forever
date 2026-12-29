-- Alfa - Comercio: en la subasta, lo que te mejora y te alcanza (1.9.9). toxic3000 / La Jauría. GPL-3.0.
--
-- En el panel que ya cuelga de la subasta (Vender.lua, Visita.lua), bajo la lista de tu visita y solo mientras no hay un objeto
-- puesto a la venta: hasta RENGLONES piezas que te mejoran, cuánto, a cuánto están y de cuándo es el precio.
--   * Primero, lo que se ve en tu búsqueda: cada pieza con su enlace, y con él su sufijo («del oso»). En la lista de resultados el
--     juego da el sufijo aparte: Alfa arma el enlace con él y, hasta abrir esa pieza, lo dice aproximado (≈).
--   * Si no hay cinco, lo del último escaneo (un precio por objeto, sin sufijos: Alfa lo cuenta sin ellos), una por ranura. El
--     escaneo se filtra antes con los datos de Alfa, sin pedirle nada al servidor. Un precio de hace días (M.Viejo) no entra.
-- Cuánto te mejora es la cuenta de todo Alfa (N.Equipo.QueMejora). «Te alcanza» es con tu oro libre: sin lo de tu montura ni lo
-- que junta tu plan (AlfaRuta.OroLibre). Si algo te mejora y no entra por eso, una línea lo dice, sin recomendarlo.
-- Alfa solo lee: buscar y comprar es tuyo. Se arma por partes, fuera de combate, al cambiar tu búsqueda, el escaneo o tu equipo.
--
-- Cliente (Blizzard_APIDocumentationGenerated/AuctionHouseDocumentation.lua): GetBrowseResults -> { itemKey = { itemID,
-- itemLevel, itemSuffix }, minPrice, containsOwnerItem } ; GetItemSearchResultInfo(itemKey, i) -> { itemLink, buyoutAmount,
-- quantity, containsOwnerItem }. Si alguna no está o viene secreta, esa parte no sale.
--
--   Tm.Lista() -> { { id, enlace, nombre, calidad, ranura, delta, pct, precio, fecha, visto, aprox } }, apartada | nil
--       apartada = { la mejor que te alcanzaría con todo tu oro, porque = "montura" | "plan" }
--   Tm.Pintar(p, padre, y) -> y ; Tm.Hay() -> bool ; Tm.version
--   AlfaComercio.CambiosDePrecio() -> n (cuántos precios se han anotado en tu reino: si cambió, hay algo nuevo)
--   AlfaComercio.PrecioReciente(id) -> precio, fecha | nil (nunca uno viejo) ; AlfaComercio.Hace(fecha) -> «hace 3 h»

local _, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = M.L

local type, ipairs, pairs, next, pcall, tonumber, rawget, format, floor, min = type, ipairs, pairs, next, pcall, tonumber, rawget, string.format, math.floor, math.min
local ESP = K.ESP

local Tm = {}
M.TeMejora = Tm

Tm.RENGLONES = 5
Tm.MIRADAS = 200 -- resultados de una búsqueda que se miran como mucho
Tm.version = 0

local vistos = {}     -- lo de tu búsqueda: clave -> { id, sufijo, enlace, precio, fecha } (sufijo: el de su itemKey; nil, ninguno)
local buenas = {}     -- de `vistos`, las que te mejoran
local escaneo = {}    -- del escaneo, las que te mejoran (aunque no te alcancen)
local escaneoDe       -- qué escaneo se miró (su fecha)
local sucio, abierta = {}, false -- sucio.vistos, sucio.escaneo

local function numero(v) return tonumber(N.LeerNumero(v)) end
local function equipo()
	local E = N.Equipo
	if type(E) ~= "table" or not E.QueMejora or (E.Activo and not E.Activo()) then return nil end
	return E
end
local function encendido() return M.Ajuste("vender") ~= false and equipo() ~= nil end

-- (id: si tu plan junta para comprar justo esa, su oro no está apartado de ella)
local function oroLibre(id)
	local R = rawget(_G, "AlfaRuta")
	if type(R) == "table" and type(R.OroLibre) == "function" then
		local ok, libre, _, porque = N.Intentar("comercio.oroLibre", R.OroLibre, id)
		if ok and libre then return libre, porque end
	end
	return numero(GetMoney and GetMoney()) or 0, nil
end

---------------------------------------------------------------------------
-- Lo que se ve en tu búsqueda
---------------------------------------------------------------------------
-- El enlace de una pieza con su sufijo (los campos de un enlace del juego: el séptimo es el sufijo).
local function enlaceCon(id, sufijo) return format("item:%d::::::%d", id, sufijo) end

local function pedir(que)
	if not abierta then return end
	sucio[que] = true
	N.UnaSiNo("comercio.teMejora", 0.4, function()
		if abierta and encendido() then M.Tarea("teMejora", function() if abierta then Tm.Armar(M.Ceder) end end) end
	end)
end

local function deLista(lista, agregados)
	if not agregados then vistos = {} end
	if type(lista) == "table" then
		local ahora = M.Ahora()
		for i = 1, min(#lista, Tm.MIRADAS) do
			local r = lista[i]
			local key = type(r) == "table" and r.itemKey
			local id = type(key) == "table" and numero(key.itemID)
			local p = id and numero(r.minPrice)
			if p and p > 0 and N.Leer(r.containsOwnerItem) ~= true then
				local suf = numero(key.itemSuffix) or 0
				local clave = id .. ":" .. suf .. ":" .. (numero(key.itemLevel) or 0)
				vistos[clave] = { id = id, sufijo = suf ~= 0 and suf or nil, precio = p, fecha = ahora }
			end
		end
	end
	pedir("vistos")
end

-- Al abrir una pieza de tu búsqueda, cada subasta trae su enlace entero: vale más que el renglón de la lista.
local function deObjeto(_, itemKey)
	local AH = C_AuctionHouse
	local id = type(itemKey) == "table" and numero(itemKey.itemID)
	if not (id and AH and AH.GetNumItemSearchResults and AH.GetItemSearchResultInfo) then return end
	local ok, n = pcall(AH.GetNumItemSearchResults, itemKey)
	n = ok and numero(n)
	if not n then return end
	local suf = numero(itemKey.itemSuffix) or 0
	local ahora, porEnlace, ciega = M.Ahora(), {}, false
	for i = 1, min(n, 50) do
		local ok2, r = pcall(AH.GetItemSearchResultInfo, itemKey, i)
		if ok2 and type(r) == "table" and N.Leer(r.containsOwnerItem) ~= true then
			local b, q, l = numero(r.buyoutAmount), numero(r.quantity) or 1, N.Leer(r.itemLink)
			if b and b > 0 and type(l) ~= "string" then ciega = true end
			if b and b > 0 and type(l) == "string" then
				local p = floor(b / math.max(1, q))
				if not porEnlace[l] or p < porEnlace[l].precio then porEnlace[l] = { id = id, sufijo = suf ~= 0 and suf or nil, enlace = l, precio = p, fecha = ahora } end
			end
		end
	end
	-- Ninguna que puedas comprar: ya no está a la venta y su renglón se va. Salvo que falten resultados por llegar, o que haya
	-- una que el juego no deja leer.
	if not next(porEnlace) then
		if ciega or n > 50 then return end
		if AH.HasFullItemSearchResults then
			local ok2, todos = pcall(AH.HasFullItemSearchResults, itemKey)
			if ok2 and N.Leer(todos) == false then return end
		end
	end
	for clave, x in pairs(vistos) do
		if x.id == id and (x.sufijo or 0) == suf then vistos[clave] = nil end
	end
	for l, x in pairs(porEnlace) do vistos[l] = x end
	pedir("vistos")
end

---------------------------------------------------------------------------
-- La cuenta
---------------------------------------------------------------------------
local function renglon(x, r)
	return { id = x.id, enlace = x.enlace or (x.sufijo and enlaceCon(x.id, x.sufijo)) or nil, ranura = r.ranura, delta = r.delta, pct = r.pct,
		precio = x.precio, fecha = x.fecha, visto = x.visto, aprox = r.aprox or (x.sufijo and not x.enlace) or nil }
end
local function deMasAMenos(a, b)
	if a.delta ~= b.delta then return a.delta > b.delta end
	if a.precio ~= b.precio then return a.precio < b.precio end
	return a.id < b.id
end
local SOLO, TODO = { catalogo = "solo" }, { catalogo = true }

-- ¿Se equipa y la puede llevar? (con los datos de Alfa, antes de preguntarle nada al juego) false: seguro que no
local function puede(E, id)
	local info = E.DeCatalogo(id)
	if not info then
		local CI = rawget(_G, "C_Item")
		local f = CI and CI.GetItemInfoInstant
		if not f then return false end
		local ok, _, _, _, loc = pcall(f, id)
		loc = ok and N.Leer(loc) or nil
		return type(loc) == "string" and E.INV[loc] ~= nil and E.Ranuras(E.INV[loc]) ~= nil
	end
	local usable, _, desde = E.Usable(info)
	local yo = E.Jugador()
	return usable and (desde or 0) <= (yo.nivel or 1)
end

-- ¿El juego cuenta el sufijo? Lo que da el enlace entero contra la pieza sin él (/alfa confirmar). -> true | false | nil
local sonda = {} -- cuenta | no
local function mirarSufijo(x)
	local suf = x.enlace and tonumber(x.enlace:match("item:%d+:[^:]*:[^:]*:[^:]*:[^:]*:[^:]*:(%-?%d+)"))
	local f = rawget(_G, "C_Item") and C_Item.GetItemStats
	if not suf or suf == 0 or not f then return end
	local ok, con = pcall(f, x.enlace)
	local ok2, sin = pcall(f, "item:" .. x.id)
	if not (ok and ok2 and type(con) == "table" and type(sin) == "table" and next(con)) then return end
	local distinto = false
	for k, v in pairs(con) do
		local a, b = numero(v), numero(sin[k])
		if a and a ~= (b or 0) then distinto = true end
	end
	local k = distinto and "cuenta" or "no"
	sonda[k] = (sonda[k] or 0) + 1
end

local function armarVistos(E, ceder)
	local l = {}
	-- (una copia de las claves: mientras cede puede llegar otra página de la búsqueda)
	local claves, de = {}, vistos
	for k in pairs(vistos) do claves[#claves + 1] = k end
	for _, k in ipairs(claves) do
		local x = de[k]
		if x and puede(E, x.id) then
			local r
			if x.enlace and not x.medido then x.medido = true mirarSufijo(x) end
			if x.enlace or x.sufijo then r = E.QueMejora(x.enlace or enlaceCon(x.id, x.sufijo), TODO)
			else
				-- (sin sufijo, los datos de Alfa bastan para descartarla sin pedírsela al servidor)
				r = E.QueMejora(x.id, SOLO)
				if not r or r.mejora then r = E.QueMejora(x.id, TODO) end
			end
			if r and r.mejora then
				x.visto = true
				l[#l + 1] = renglon(x, r)
			end
		end
		if ceder then ceder() end
	end
	table.sort(l, deMasAMenos)
	buenas = l
end

local function armarEscaneo(E, ceder)
	local AD = rawget(_G, "AlfaDatos")
	if not (type(AD) == "table" and AD.CargarObjetos and AD.CargarObjetos()) then escaneo = {} return end
	local r = M.Reino()
	local ids, l = {}, {}
	for id in pairs(r.p) do ids[#ids + 1] = id end
	local yo = E.Jugador()
	for _, id in ipairs(ids) do
		-- (lo barato primero: se equipa y es de tu nivel)
		local inv, req
		if AD.Campos then inv, req = AD.Campos("catalogo", id, 4, 5) end
		if (not AD.Campos or (inv and E.Ranuras(inv) and (req or 0) <= (yo.nivel or 1))) then
			local precio, fecha = M.PrecioSubasta(id)
			if precio and not M.Viejo(fecha) then
				local x = E.QueMejora(id, SOLO)
				if x and x.mejora then l[#l + 1] = renglon({ id = id, precio = precio, fecha = fecha }, x) end
			end
		end
		if ceder then ceder() end
	end
	table.sort(l, deMasAMenos)
	escaneo = l
end

function Tm.Armar(ceder)
	local E = equipo()
	if not E then buenas, escaneo = {}, {} return end
	local t = M.Escaneo() or 0
	if sucio.vistos then sucio.vistos = nil armarVistos(E, ceder) end
	if sucio.escaneo or escaneoDe ~= t then
		sucio.escaneo, escaneoDe = nil, t
		armarEscaneo(E, ceder)
	end
	Tm.version = Tm.version + 1
	M.Vender.Refrescar()
	if sucio.vistos or sucio.escaneo then pedir(sucio.vistos and "vistos" or "escaneo") end
end

function Tm.Lista()
	if not (abierta and encendido()) then return {}, nil end
	local libre, porque = oroLibre()
	local todo = numero(GetMoney and GetMoney()) or 0
	local out, ids, ranuras, apartada = {}, {}, {}, nil
	local function ver(l, unaPorRanura)
		for _, x in ipairs(l) do
			if x.precio <= libre or porque and x.precio <= todo and x.precio <= (oroLibre(x.id)) then
				local ya = not x.visto and ids[x.id] or unaPorRanura and ranuras[x.ranura or 0]
				if #out < Tm.RENGLONES and not ya then
					out[#out + 1] = x
					ids[x.id], ranuras[x.ranura or 0] = true, true
				end
			elseif porque and x.precio <= todo and (not apartada or x.delta > apartada[1].delta) then
				apartada = { x, porque = porque }
			end
		end
	end
	ver(buenas)
	ver(escaneo, true)
	return out, #out == 0 and apartada or nil
end

function Tm.Hay()
	local l, apartada = Tm.Lista()
	return #l > 0 or apartada ~= nil
end

---------------------------------------------------------------------------
-- En el panel
---------------------------------------------------------------------------
local function nombreDe(x)
	local C = N.Cliente
	local CI = rawget(_G, "C_Item")
	local n, calidad
	if CI and CI.GetItemInfo then
		local ok, a, _, q = pcall(CI.GetItemInfo, x.enlace or x.id)
		if ok then n, calidad = N.Leer(a), numero(q) end
	end
	if type(n) ~= "string" or n == "" then
		n = C and C.NombreObjeto and C.NombreObjeto(x.id) or nil
		if not n and C and C.PedirObjeto then C.PedirObjeto(x.id, function() Tm.version = Tm.version + 1 end) end
	end
	return n or format(L["Objeto %d"], x.id), calidad
end
local function ganancia(x)
	local E = equipo()
	local t = x.pct and E and E.TextoGanancia(x.pct) or L["ranura vacía"]
	return x.aprox and "\226\137\136 " .. t or t
end

local function crear(v)
	if v.Mejora then return v.Mejora end
	local m = { filas = {} }
	m.Titulo = K.Texto(v, "nota", "acento")
	for i = 1, Tm.RENGLONES do
		local f = { Nombre = K.Texto(v, "nota", "texto"), Gana = K.Texto(v, "nota", "exito"), Detalle = K.Texto(v, "pequeno", "textoSuave") }
		f.Nombre:SetWordWrap(false)
		f.Nombre:SetJustifyH("LEFT")
		m.filas[i] = f
	end
	m.Apartado = K.Texto(v, "nota", "textoSuave")
	v.Mejora = m
	return m
end

-- p: el panel; v: el marco de la lista de la visita (se esconde con ella). -> la y donde sigue lo demás
function Tm.Pintar(p, v, y)
	local m = crear(v)
	local l, apartada = Tm.Lista()
	local tw = p:GetWidth() - 2 * ESP.m
	local function poner(fs, texto, lineas, sep)
		K.Escribir(fs, texto or "")
		fs:SetShown(texto ~= nil)
		if not texto then return end
		fs:ClearAllPoints()
		fs:SetPoint("TOPLEFT", p, "TOPLEFT", ESP.m, -y)
		y = y + K.Parrafo(fs, tw, lineas) + sep
	end
	poner(m.Titulo, #l > 0 and L["Te mejora y te alcanza"] or nil, 1, ESP.xs)
	for i, f in ipairs(m.filas) do
		local x = l[i]
		f.Nombre:SetShown(x ~= nil)
		f.Gana:SetShown(x ~= nil)
		if x then
			local nombre, calidad = nombreDe(x)
			K.Escribir(f.Gana, ganancia(x))
			f.Gana:ClearAllPoints()
			f.Gana:SetPoint("TOPRIGHT", p, "TOPRIGHT", -ESP.m, -y)
			K.Escribir(f.Nombre, nombre)
			local r, g, b
			if calidad and K.ColorDeCalidad then r, g, b = K.ColorDeCalidad(calidad) end
			if r and K.Legible then f.Nombre:SetTextColor(K.Legible(r, g, b)) else K.ColorTexto(f.Nombre, "texto") end
			f.Nombre:ClearAllPoints()
			f.Nombre:SetPoint("TOPLEFT", p, "TOPLEFT", ESP.m, -y)
			f.Nombre:SetWidth(tw - K.num(K.AnchoTexto(f.Gana), 50) - ESP.s)
			y = y + K.num(K.AltoTexto(f.Nombre), 14) + 2
			local ranura = N.Equipo.NombreRanura(x.ranura)
			local precio = format(L["%s, %s"], M.Dinero(x.precio), M.Hace(x.fecha))
			poner(f.Detalle, ranura and (ranura .. " \194\183 " .. precio) or precio, 1, ESP.xs)
		else
			poner(f.Detalle, nil)
		end
	end
	local texto
	if apartada then
		local x = apartada[1]
		texto = format(apartada.porque == "montura" and L["Te mejoraría %s (%s, a %s), pero tu oro está apartado para la montura."]
			or L["Te mejoraría %s (%s, a %s), pero tu oro está apartado para tu plan."], (nombreDe(x)), ganancia(x), M.Dinero(x.precio))
	end
	poner(m.Apartado, texto, 4, ESP.s)
	if #l > 0 then y = y + ESP.xs end
	return y
end

---------------------------------------------------------------------------
-- Cuándo
---------------------------------------------------------------------------
N.Evento("AUCTION_HOUSE_SHOW", function()
	abierta, vistos, buenas = true, {}, {}
	escaneoDe = nil
	pedir("escaneo")
end)
N.Evento("AUCTION_HOUSE_CLOSED", function() abierta, vistos, buenas, escaneo, sucio = false, {}, {}, {}, {} end)
N.Evento("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", function()
	local AH = C_AuctionHouse
	if not (abierta and AH and AH.GetBrowseResults) then return end
	local ok, l = pcall(AH.GetBrowseResults)
	deLista(ok and l or nil)
end)
N.Evento("AUCTION_HOUSE_BROWSE_RESULTS_ADDED", function(_, agregados) if abierta then deLista(agregados, true) end end)
N.Evento("ITEM_SEARCH_RESULTS_UPDATED", function(...) if abierta then deObjeto(...) end end)
N.Evento("ITEM_SEARCH_RESULTS_ADDED", function(...) if abierta then deObjeto(...) end end)
N.Evento("PLAYER_MONEY", function() if abierta then Tm.version = Tm.version + 1 end end)
-- (cambió lo que llevas, tu nivel o tus pesos, o el juego ya trae una pieza que le faltaba)
N.Escuchar("ALFA_EQUIPO", function() pedir("vistos") pedir("escaneo") end)
N.Escuchar("ALFA_COMERCIO", function() if abierta and escaneoDe and escaneoDe ~= (M.Escaneo() or 0) then pedir("escaneo") end end)

if N.PorProbar then
	N.PorProbar({ id = "comercio.teMejora", modulo = "comercio", orden = 16, solo = true, version = "1.9.9", titulo = L["Lo que te mejora en la subasta cuenta el «del oso»"],
		paso = L["En la subasta, busca equipo de tu nivel y abre una pieza con apellido (del oso, del tigre…)."],
		hecho = function()
			if (sonda.cuenta or 0) > 0 then return "si", L["Alfa suma lo que da el apellido de la pieza."] end
			if (sonda.no or 0) >= 3 then return "no", L["El juego no dice qué da el apellido: Alfa cuenta la pieza sin él."] end
			return nil
		end })
end

AlfaComercio = type(rawget(_G, "AlfaComercio")) == "table" and AlfaComercio or {}
AlfaComercio.PrecioReciente = function(id)
	local p, fecha = M.PrecioSubasta(tonumber(id))
	if not p or M.Viejo(fecha) then return nil end
	return p, fecha
end
AlfaComercio.CambiosDePrecio = function() return tonumber(M.Reino().cambios) or 0 end
AlfaComercio.Hace = function(fecha) return M.Hace(fecha) end
