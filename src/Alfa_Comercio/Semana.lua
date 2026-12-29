-- Alfa - Comercio: tu semana en la subasta (1.4.0, plan 47; toxic3000 / La Jauría). GPL-3.0.
--
-- Lo que vendiste y compraste en la subasta estos 7 días, con lo que te
-- quedó: se anota al tomar del buzón la carta de la subasta (la de «venta
-- exitosa» trae el dinero; la de «ganaste» trae el objeto). La factura de la
-- carta: GetInboxInvoiceInfo(i) -> tipo ("seller" | "buyer" | ...), objeto,
-- comprador/vendedor (nunca se guarda), puja, compra inmediata, depósito,
-- comisión, ..., cantidad (API clásica del buzón; va protegida: por
-- confirmar en Forever). Se anota al pulsar tú (o «Tomar todo») TakeInboxMoney
-- o TakeInboxItem / AutoLootMailItem, una vez por carta.
-- Por personaje: N.DatosPersonaje("comercio").semana = { { t, k = "v" | "c", n, id, q, c }, ... }
-- (30 días como mucho y 300 movimientos).
--   M.Semana(dias) -> { vendido, comprado, neto, ventas, compras, lista = { ... } (lo más nuevo primero) }
--   M.AnotarMovimiento(k, nombre, cantidad, cobre, id)
--   1.9.4 (3): cada carta con dinero se avisa al contador del oro (N.Oro.Carta) con lo que trae y lo que de eso es de la
--   venta (puja menos comisión): lo demás de esa carta es el depósito que vuelve. También las que no son de una venta (el
--   oro de tu otro personaje), para que no se confundan. M.Cobros() -> { anotadas, anotado, cobrado }: lo que dicen las
--   cartas contra lo que el contador vio llegar (para revisarlo en el juego: /alfa confirmar).
--   AlfaComercio.Semana(dias) para los demás módulos (Listo para el 40).
--
-- 1.7.0 (E8): también lo que volvió sin venderse (k = "x"): la carta que la casa de subastas manda
-- al vencer (su asunto es el del juego, AUCTION_EXPIRED_MAIL_SUBJECT, en tu idioma), al tomar su
-- objeto. Es la medida del precio sugerido: cuántas de cada 10 vuelven. No sale en la lista.
--   M.Devueltas(dias) -> { vencidas, ventas, parte (0-1 | nil sin datos) }

local _, M = ...
local N = AlfaNucleo
local L = M.L

local type, ipairs, pairs, next, tonumber, tostring, floor, max, time, format = type, ipairs, pairs, next, tonumber, tostring, math.floor, math.max, time, string.format

local DIA = 86400
local GUARDA, MAX = 30 * DIA, 300

local function lista()
	local d = N.DatosPersonaje(M.ID)
	d.semana = type(d.semana) == "table" and d.semana or {}
	return d.semana
end

-- 1.9.8: para reconocer lo de antes (TusVentas.lua) -> la lista guardada, tal cual
function M.Movimientos() return lista() end

local function ahora() return M.Ahora and M.Ahora() or time() end

function M.AnotarMovimiento(k, nombre, cantidad, cobre, id)
	cobre = tonumber(cobre)
	if k == "x" then cobre = 0 -- (lo que volvió: sin dinero)
	elseif (k ~= "v" and k ~= "c") or not cobre or cobre <= 0 then return false end
	local l = lista()
	local m = { t = ahora(), k = k, n = type(nombre) == "string" and N.Cortar(nombre, 80) or nil, -- (1.7.9, 6: por letras)
		id = tonumber(id), q = max(1, floor(tonumber(cantidad) or 1)), c = floor(cobre) }
	-- 1.8.3 (42): junto a lo que cobraste, lo que Alfa decía que valía (la cuenta única, neto de la comisión)
	if k == "v" and m.id and M.ValorNeto then
		local ok, v = pcall(M.ValorNeto, m.id)
		v = ok and tonumber(type(v) == "table" and v.neto or v) or nil
		if v and v > 0 then m.v = floor(v * m.q) end
	end
	l[#l + 1] = m
	local limite = ahora() - GUARDA
	while #l > 0 and ((tonumber(l[1].t) or 0) < limite or #l > MAX) do table.remove(l, 1) end
	M.Cambio()
	return true
end

function M.Semana(dias)
	local desde = ahora() - (dias or 7) * DIA
	local out = { vendido = 0, comprado = 0, ventas = 0, compras = 0, vencidas = 0, lista = {} }
	local l = lista()
	for i = #l, 1, -1 do
		local m = l[i]
		if type(m) == "table" and (tonumber(m.t) or 0) >= desde then
			if m.k == "v" then out.vendido, out.ventas = out.vendido + (m.c or 0), out.ventas + 1
			elseif m.k == "c" then out.comprado, out.compras = out.comprado + (m.c or 0), out.compras + 1 end
			if m.k == "x" then out.vencidas = out.vencidas + 1 else out.lista[#out.lista + 1] = m end
		end
	end
	out.neto = out.vendido - out.comprado
	-- 1.8.3 (42): ventas comparadas con lo que Alfa decía que valían, y las que salieron por debajo (un promedio: «~»)
	out.comparadas, out.debajo, out.menos = 0, 0, 0
	for _, m in ipairs(out.lista) do
		if m.k == "v" and tonumber(m.v) then
			out.comparadas = out.comparadas + 1
			if (m.c or 0) < m.v then out.debajo, out.menos = out.debajo + 1, out.menos + (m.v - (m.c or 0)) end
		end
	end
	return out
end

-- 1.8.3 (42): «3 ventas por debajo: ~1 de oro menos» | nil (sin ventas por debajo no se dice nada)
function M.LineaDebajo(s)
	s = s or M.Semana(7)
	if (s.debajo or 0) < 1 or (s.menos or 0) < 1 then return nil end
	return N.Plural(s.debajo, L["%d venta por debajo"], L["%d ventas por debajo"]) .. ": " .. format(L["~%s menos"], M.Dinero(s.menos))
end

function M.Devueltas(dias)
	local s = M.Semana(dias or 30)
	local n = s.vencidas + s.ventas
	return { vencidas = s.vencidas, ventas = s.ventas, parte = n > 0 and s.vencidas / n or nil }
end

---------------------------------------------------------------------------
-- Las cartas de la subasta
---------------------------------------------------------------------------
local vistas = {} -- firma de la carta -> true (en esta visita al buzón)

local function leer(v) if N.Secreto and N.Secreto(v) then return nil end return v end

local function factura(i)
	local f = rawget(_G, "GetInboxInvoiceInfo")
	if type(f) ~= "function" then return nil end
	local ok, tipo, objeto, _, puja, _, deposito, comision, _, _, _, cantidad = pcall(f, i)
	if not ok then return nil end
	tipo, objeto, puja, comision, cantidad = leer(tipo), leer(objeto), leer(puja), leer(comision), leer(cantidad)
	if type(tipo) ~= "string" or type(puja) ~= "number" then return nil end
	return tipo, objeto, puja, tonumber(comision) or 0, tonumber(cantidad) or 1, tonumber(leer(deposito)) or 0
end

-- Lo que trae la carta i, en cobre (0 si no se sabe).
local function dineroDe(i)
	local f = rawget(_G, "GetInboxHeaderInfo")
	if type(f) ~= "function" then return 0 end
	local ok, _, _, _, _, d = pcall(f, i)
	d = ok and leer(d) or nil
	return type(d) == "number" and d or 0
end

local function idDe(nombre)
	-- 1.9.8: por lo que publicaste y, si no, lo que diga el juego (TusVentas.lua)
	return M.TusVentas.IdDe(nombre)
end

-- 1.7.0 (E8): la carta de una subasta que venció: -> objeto, cantidad | nil
-- («Subasta vencida: Tela de lino (20)»: el asunto del juego con el nombre y, si son varias, cuántas)
local patronVencida
local function vencida(i)
	if patronVencida == nil then
		local t = rawget(_G, "AUCTION_EXPIRED_MAIL_SUBJECT")
		patronVencida = type(t) == "string" and t:find("%%s") and ("^" .. t:gsub("[%^%$%(%)%.%[%]%*%+%-%?]", "%%%0"):gsub("%%%%?s", "(.+)") .. "$") or false
	end
	local f = rawget(_G, "GetInboxHeaderInfo")
	if not patronVencida or type(f) ~= "function" then return nil end
	local ok, _, _, _, asunto = pcall(f, i)
	asunto = ok and leer(asunto) or nil
	if type(asunto) ~= "string" then return nil end
	local que = asunto:match(patronVencida)
	if not que then return nil end
	local nombre, n = que:match("^(.-)%s*%((%d+)%)$")
	return nombre or que, tonumber(n) or 1
end
M.CartaVencida = vencida

local function cobros()
	local d = N.DatosPersonaje(M.ID)
	if type(d.cobros) ~= "table" then d.cobros = { anotadas = 0, anotado = 0, cobrado = 0 } end
	return d.cobros
end
function M.Cobros()
	local c = cobros()
	return { anotadas = tonumber(c.anotadas) or 0, anotado = tonumber(c.anotado) or 0, cobrado = tonumber(c.cobrado) or 0 }
end
N.Escuchar("ALFA_ORO", function(d, _, _, parte)
	if parte == "subasta" and type(d) == "number" and d > 0 then local c = cobros() c.cobrado = (tonumber(c.cobrado) or 0) + d end
end)

-- 1.9.4 (5): las cartas con dinero que siguen en tu buzón (las que ya pediste no cuentan), de la última vez que lo viste.
local avisadas, ronda = {}, 0 -- (como `vistas`: una vez por carta en esta visita)
local function mirarCartas()
	local f = rawget(_G, "GetInboxNumItems")
	if type(f) ~= "function" then return end
	local ok, n = pcall(f)
	n = ok and leer(n) or nil
	if type(n) ~= "number" then return end
	local k = 0
	for i = 1, n do if not avisadas[ronda .. "|" .. i] and dineroDe(i) > 0 then k = k + 1 end end
	N.DatosPersonaje(M.ID).conDinero = k > 0 and k or nil
end
function M.CartasConDinero() return tonumber(N.DatosPersonaje(M.ID).conDinero) or 0 end

-- 1.9.4 (3): la carta i va a soltar su dinero: el contador del oro sabrá qué parte es de una venta.
local function avisarDinero(i, tipo, puja, comision, deposito)
	if not (N.Oro and N.Oro.Carta) then return end
	local neto = tipo == "seller" and max(0, puja - comision) or 0
	local total = dineroDe(i)
	if total <= 0 and neto > 0 then total = neto + deposito end
	local clave = ronda .. "|" .. i
	if total <= 0 or avisadas[clave] then return end
	avisadas[clave] = true
	N.Oro.Carta(clave, total, neto)
	mirarCartas()
	if neto > 0 then
		local c = cobros()
		c.anotadas, c.anotado = (tonumber(c.anotadas) or 0) + 1, (tonumber(c.anotado) or 0) + math.min(total, neto)
	end
end

-- 2.0.0: con la bolsa llena, la carta con su objeto se queda en el buzón y la tomas otra vez: contaba dos veces. De lo que
-- trae objeto (compras y lo que volvió) se recuerda cuántas de las que siguen ahí ya se anotaron; van bajando al salir.
--   quedan[clave] = { n = ya anotadas que siguen en el buzón, hay = cuántas iguales había }
local quedan = {}
local function claveDe(i)
	local tipo, objeto, puja, _, cantidad = factura(i)
	if tipo == "buyer" then return "c|" .. tostring(objeto) .. "|" .. puja .. "|" .. cantidad end
	if tipo then return nil end
	local que, n = vencida(i)
	return que and ("x|" .. que .. "|" .. n) or nil
end
local function iguales(clave)
	local f = rawget(_G, "GetInboxNumItems")
	if type(f) ~= "function" then return nil end
	local ok, n = pcall(f)
	n = ok and leer(n) or nil
	if type(n) ~= "number" then return nil end
	local k = 0
	for i = 1, n do if claveDe(i) == clave then k = k + 1 end end
	return k
end
local function salieron()
	for clave, q in pairs(quedan) do
		local hay = iguales(clave) or 0
		if hay < q.hay then q.n = q.n - (q.hay - hay) end
		q.hay = hay
		if q.n <= 0 then quedan[clave] = nil end
	end
end
-- ¿Se anota la carta i? (no, si todas las iguales que hay ya se anotaron)
local function toca(i)
	local clave = claveDe(i)
	local hay = clave and iguales(clave)
	if not hay or hay == 0 then return true end
	local q = quedan[clave] or { n = 0 }
	if q.n >= hay then return false end
	q.n, q.hay = q.n + 1, hay
	quedan[clave] = q
	return true
end

-- Se llama al tomar el dinero o el objeto de la carta i (sinDinero: solo su objeto).
function M.RevisarCarta(i, sinDinero)
	if type(i) ~= "number" then return end
	local tipo, objeto, puja, comision, cantidad, deposito = factura(i)
	if not sinDinero then avisarDinero(i, tipo, puja, comision, deposito) end
	if not tipo then
		local que, cuantas = vencida(i)
		if not que then return end
		tipo, objeto, puja, comision, cantidad = "vencida", que, 0, 0, cuantas
	end
	local firma = tostring(tipo) .. "|" .. tostring(objeto) .. "|" .. tostring(puja) .. "|" .. tostring(cantidad) .. "|" .. tostring(i)
	if vistas[firma] then return end
	vistas[firma] = true
	if tipo ~= "seller" and not toca(i) then return end
	if tipo == "seller" then
		M.AnotarMovimiento("v", objeto, cantidad, puja - comision, idDe(objeto))
	elseif tipo == "buyer" then
		M.AnotarMovimiento("c", objeto, cantidad, puja, idDe(objeto))
	elseif tipo == "vencida" then
		M.AnotarMovimiento("x", objeto, cantidad, 0, idDe(objeto))
	end
end

local function antesDe(nombre)
	if type(rawget(_G, nombre)) ~= "function" or type(hooksecurefunc) ~= "function" then return end
	-- hooksecurefunc no ensucia lo del juego; corre justo después de la llamada,
	-- cuando la carta sigue en el buzón (el servidor la quita después).
	hooksecurefunc(nombre, function(i) pcall(M.RevisarCarta, i, nombre == "TakeInboxItem") end)
end
antesDe("TakeInboxMoney")
antesDe("TakeInboxItem")
antesDe("AutoLootMailItem")
-- 1.4.0 (revisión): la firma lleva el número de la carta, que cambia cuando el
-- servidor quita una: al cambiar cuántas cartas hay, las firmas se olvidan.
-- Así dos ventas iguales tomadas desde arriba (las dos en la carta 1) se
-- anotan las dos, y dos clics seguidos en la misma carta, una sola vez.
local cuantas
local function cuentaCartas()
	local f = rawget(_G, "GetInboxNumItems")
	if type(f) ~= "function" then return nil end
	local ok, n = pcall(f)
	n = ok and leer(n) or nil
	return type(n) == "number" and n or nil
end
M.CuentaCartas = cuentaCartas
local function olvidarCartas() vistas, avisadas, ronda = {}, {}, ronda + 1 end
N.Evento("MAIL_SHOW", function() olvidarCartas() cuantas = cuentaCartas() end)
N.Evento("MAIL_INBOX_UPDATE", function()
	local n = cuentaCartas()
	if next(quedan) then salieron() end
	if n ~= cuantas then olvidarCartas() end
	cuantas = n
	mirarCartas()
end)

AlfaComercio = type(rawget(_G, "AlfaComercio")) == "table" and rawget(_G, "AlfaComercio") or {}
AlfaComercio.Semana = function(dias) return M.Semana(dias) end

---------------------------------------------------------------------------
-- /alfa comercio semana
---------------------------------------------------------------------------
function M.ImprimirSemana()
	local s = M.Semana(7)
	if #s.lista == 0 then
		N.Imprimir(L["Esta semana no anoté ventas ni compras de la subasta. Se anotan al tomar sus cartas del buzón."])
		return
	end
	N.Imprimir(format(L["Tu semana en la subasta: vendiste %s, compraste %s; te quedan %s."], M.Dinero(s.vendido), M.Dinero(s.comprado),
		(s.neto < 0 and "-" or "") .. M.Dinero(math.abs(s.neto))))
	for i = 1, math.min(15, #s.lista) do
		local m = s.lista[i]
		N.Imprimir(format("%s %s ×%d · %s", m.k == "v" and L["Vendiste"] or L["Compraste"], m.n or "?", m.q or 1, M.Dinero(m.c or 0)))
	end
end
