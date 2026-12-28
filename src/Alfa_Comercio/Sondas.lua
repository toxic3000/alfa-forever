-- Alfa - Comercio: las cifras de Forever, confirmadas jugando (1.7.0, E3; toxic3000 / La Jauría). GPL-3.0.
--
-- Alfa supone cuatro cifras de la subasta de Forever que nadie había visto en
-- el juego: la comisión (5 %), que el depósito se devuelve al vender (Valor.lua
-- ya no lo resta), la espera entre escaneos (15 min) y las tablas de
-- desencantar (Datos.lua). Estas sondas solo LEEN lo que el juego ya enseña al
-- jugar y lo anotan; no piden nada al servidor ni corren en combate:
--   * comision   la factura de una carta de venta: comisión / precio de venta;
--   * deposito   esa misma carta: ¿el dinero trae de vuelta el depósito?;
--   * escaneo    cada escaneo: si llegó y cuánto pasó desde el anterior;
--   * desencantar lo que sale al desencantar algo contra lo que Alfa esperaba.
--   M.Datos().sondas = { comision = { { r, t } }, deposito = { { si, t } },
--       escaneo = { { ok, desde, t } }, desencantar = { { id, ok, t } }, firmas = { [firma] = t } }
--   Sd.Factura(puja, deposito, comision, dinero, firma) ; Sd.Escaneo(ok, desde) ;
--   Sd.Desencanto(id, lootIds) ; Sd.Estado() -> { [cifra] = { estado, n, valor } } ;
--   Sd.Lineas() ; /alfa comercio cifras
-- estado: "sinDatos" | "coincide" | "distinta".

local _, M = ...
local N = AlfaNucleo
local L = M.L

local type, ipairs, pairs, tonumber, tostring, floor, abs, format, sort = type, ipairs, pairs, tonumber, tostring, math.floor, math.abs, string.format, table.sort

local Sd = {}
M.Sondas = Sd

Sd.MUESTRAS = 20
Sd.ESPERA = 15 * 60 -- (la de Subasta.lua)
Sd.JUSTO = 30 * 60 -- 1.7.1 (P2): uno que llega horas después no prueba que 15 min alcancen; antes de media hora, sí
local CIFRAS = { "comision", "deposito", "escaneo", "desencantar" }

local function ahora() return time and time() or 0 end
local function leer(v) if N.Secreto and N.Secreto(v) then return nil end return v end

function Sd.Datos()
	local d = M.Datos()
	local s = d.sondas
	if type(s) ~= "table" then
		s = {}
		d.sondas = s
	end
	for _, k in ipairs(CIFRAS) do s[k] = type(s[k]) == "table" and s[k] or {} end
	s.firmas = type(s.firmas) == "table" and s.firmas or {}
	return s
end
function Sd.Olvidar() M.Datos().sondas = nil end

local function agregar(lista, x)
	lista[#lista + 1] = x
	while #lista > Sd.MUESTRAS do table.remove(lista, 1) end
end

---------------------------------------------------------------------------
-- La carta de una venta: comisión y depósito
---------------------------------------------------------------------------
-- puja: lo que pagó el comprador; dinero: lo que trae la carta; firma: para
-- no contar dos veces la misma carta. -> true si la anotó
function Sd.Factura(puja, deposito, comision, dinero, firma)
	puja, deposito, comision, dinero = tonumber(puja), tonumber(deposito) or 0, tonumber(comision), tonumber(dinero)
	if not (puja and puja > 0 and comision) then return false end
	local s = Sd.Datos()
	if firma then
		if s.firmas[firma] then return false end
		s.firmas[firma] = ahora()
		local n = 0
		for _ in pairs(s.firmas) do n = n + 1 end
		if n > 100 then s.firmas = { [firma] = ahora() } end
	end
	agregar(s.comision, { r = comision / puja, t = ahora() })
	if dinero and deposito > 0 then
		local sin = puja - comision
		local si = abs(dinero - (sin + deposito)) <= 1
		local no = abs(dinero - sin) <= 1
		if si or no then agregar(s.deposito, { si = si, t = ahora() }) end
	end
	return true
end

-- Las cartas de venta del buzón abierto (solo se leen: nada se toma).
local function leerBuzon()
	local total = rawget(_G, "GetInboxNumItems")
	local factura = rawget(_G, "GetInboxInvoiceInfo")
	local cabeza = rawget(_G, "GetInboxHeaderInfo")
	if type(total) ~= "function" or type(factura) ~= "function" or type(cabeza) ~= "function" then return 0 end
	local ok, n = pcall(total)
	n = ok and tonumber(leer(n)) or 0
	local k = 0
	for i = 1, math.min(n, 50) do
		local okF, tipo, objeto, _, puja, _, deposito, comision, _, _, _, cantidad = pcall(factura, i)
		if okF and leer(tipo) == "seller" then
			local okC, _, _, _, asunto, dinero = pcall(cabeza, i)
			if okC then
				puja, deposito, comision, dinero = leer(puja), leer(deposito), leer(comision), leer(dinero)
				local firma = table.concat({ tostring(leer(objeto)), tostring(leer(cantidad)), tostring(puja), tostring(dinero), tostring(leer(asunto)) }, "|")
				if Sd.Factura(puja, deposito, comision, dinero, firma) then k = k + 1 end
			end
		end
	end
	return k
end
Sd.LeerBuzon = leerBuzon

N.Evento("MAIL_INBOX_UPDATE", function()
	if N.Una then
		N.Una("comercio.sondaBuzon", 1, function() N.Intentar("comercio.sondaBuzon", leerBuzon) end, { fueraDeCombate = true })
	end
end)

---------------------------------------------------------------------------
-- Los escaneos (Subasta.lua llama al llegar la lista o al no llegar)
---------------------------------------------------------------------------
-- desde: segundos desde el escaneo anterior que llegó (nil: el primero).
function Sd.Escaneo(ok, desde)
	agregar(Sd.Datos().escaneo, { ok = ok and true or false, desde = tonumber(desde), t = ahora() })
end

---------------------------------------------------------------------------
-- Desencantar: lo que sale contra lo que Alfa esperaba
---------------------------------------------------------------------------
-- -> true si la anotó (id con tabla y algo que comparar)
function Sd.Desencanto(id, lootIds)
	if type(id) ~= "number" or type(lootIds) ~= "table" or #lootIds == 0 or not M.ResultadosDesencantar then return false end
	local info = M.InfoObjeto and M.InfoObjeto(id)
	if type(info) ~= "table" or not info.calidad then return false end
	local esperados = {}
	for _, r in ipairs(M.ResultadosDesencantar(info)) do esperados[r[1]] = true end
	if not next(esperados) then return false end
	local ok = true
	for _, x in ipairs(lootIds) do
		if not esperados[x] then ok = false end
	end
	agregar(Sd.Datos().desencantar, { id = id, ok = ok, t = ahora(), mats = not ok and table.concat(lootIds, ",") or nil })
	-- 1.8.7 (C8): se confirma sola al usarse (antes solo se marcaba al abrir /alfa confirmar, y el autor nunca lo abrió).
	if N.UnaSiNo and N.RevisarPorProbar then N.UnaSiNo("comercio.confirmarSolo", 2, N.RevisarPorProbar, { fueraDeCombate = true }) end
	return true
end

-- El objeto que desencantas: el que el juego trabó al elegirlo (ITEM_LOCK_CHANGED
-- justo antes de empezar el hechizo); lo que sale: el botín que se abre después.
local trabado, trabadoEn = nil, -1e9
local fuente, exitoEn = nil, -1e9
N.Evento("ITEM_LOCK_CHANGED", function(_, bolsa, casilla)
	if type(bolsa) == "number" and type(casilla) == "number" then
		trabado, trabadoEn = { bolsa, casilla }, GetTime()
	end
end)
local function alEmpezar(_, unidad, _, hechizo)
	if unidad ~= "player" or leer(hechizo) ~= M.HECHIZO_DESENCANTAR then return end
	fuente = nil
	if not trabado or GetTime() - trabadoEn > 2 then return end
	local C = rawget(_G, "C_Container")
	local enlace = C and C.GetContainerItemLink and leer(C.GetContainerItemLink(trabado[1], trabado[2]))
	fuente = enlace and N.IdDeEnlace and N.IdDeEnlace(enlace) or nil
end
local function alLograr(_, unidad, _, hechizo)
	if unidad == "player" and leer(hechizo) == M.HECHIZO_DESENCANTAR and fuente then exitoEn = GetTime() end
end
Sd.AlEmpezar, Sd.AlLograr = alEmpezar, alLograr -- (para el banco)
-- (solo los hechizos tuyos: en grupo el juego ni llama por los de los demás)
for ev, fn in pairs({ UNIT_SPELLCAST_START = alEmpezar, UNIT_SPELLCAST_SUCCEEDED = alLograr }) do
	if not (N.DeUnidad and N.DeUnidad(ev, "player", fn)) then N.Evento(ev, fn) end
end
N.Evento("LOOT_OPENED", function()
	if not fuente or GetTime() - exitoEn > 10 then return end
	local id = fuente
	fuente = nil
	local cuantos, enlaceDe = rawget(_G, "GetNumLootItems"), rawget(_G, "GetLootSlotLink")
	if type(cuantos) ~= "function" or type(enlaceDe) ~= "function" then return end
	local ids = {}
	for i = 1, math.min(tonumber(leer(cuantos())) or 0, 8) do
		local x = N.IdDeEnlace and N.IdDeEnlace(leer(enlaceDe(i)))
		if x then ids[#ids + 1] = x end
	end
	N.Intentar("comercio.sondaDesencantar", Sd.Desencanto, id, ids)
end)

---------------------------------------------------------------------------
-- Lo que dicen
---------------------------------------------------------------------------
local function mediana(l)
	if #l == 0 then return nil end
	sort(l)
	local m = floor((#l + 1) / 2)
	return #l % 2 == 1 and l[m] or (l[m] + l[m + 1]) / 2
end

function Sd.Estado()
	local s = Sd.Datos()
	local e = {}
	-- La comisión: la mediana de lo medido contra la de Alfa (medio punto de margen).
	local rs = {}
	for _, x in ipairs(s.comision) do if type(x.r) == "number" then rs[#rs + 1] = x.r end end
	local r = mediana(rs)
	e.comision = { n = #rs, valor = r, estado = not r and "sinDatos" or (abs(r - M.Comision()) <= 0.005 and "coincide" or "distinta") }
	-- El depósito: devuelto en cada carta.
	local si, no = 0, 0
	for _, x in ipairs(s.deposito) do if x.si then si = si + 1 else no = no + 1 end end
	e.deposito = { n = si + no, valor = si, estado = si + no == 0 and "sinDatos" or (no == 0 and "coincide" or "distinta") }
	-- La espera: un escaneo pedido pasada la espera que no llegó la contradice.
	-- 1.7.1 (P2): y solo la confirma uno que llegó poco después de los 15 min
	-- (el único de Toxic llegó 21 h después del anterior y decía «coincide»).
	local bien, mal, justos, menor = 0, 0, 0, nil
	for _, x in ipairs(s.escaneo) do
		local desde = tonumber(x.desde)
		if x.ok then
			bien = bien + 1
			if desde and desde >= Sd.ESPERA and desde <= Sd.JUSTO then
				justos = justos + 1
				menor = (not menor or desde < menor) and desde or menor
			end
		elseif (desde or 0) >= Sd.ESPERA then mal = mal + 1 end
	end
	e.escaneo = { n = bien + mal, valor = mal, justos = justos, menor = menor,
		estado = mal > 0 and "distinta" or (justos > 0 and "coincide" or "sinDatos") }
	-- Desencantar: todo lo que salió estaba en la tabla.
	local okD, noD, ultimo = 0, 0, nil
	for _, x in ipairs(s.desencantar) do
		if x.ok then okD = okD + 1 else noD, ultimo = noD + 1, x end
	end
	e.desencantar = { n = okD + noD, valor = noD, ultimo = ultimo, estado = okD + noD == 0 and "sinDatos" or (noD == 0 and "coincide" or "distinta") }
	return e
end

local function pct(r) return format("%.1f %%", (r or 0) * 100) end

function Sd.Lineas()
	local e = Sd.Estado()
	local out = { L["Las cifras de la subasta de Forever, medidas al jugar:"] }
	local c = e.comision
	if c.estado == "sinDatos" then out[#out + 1] = L["Comisión: aún no; vende algo en la subasta y abre el buzón."]
	else out[#out + 1] = format(L["Comisión: %s en %d ventas (Alfa usa %s): %s"], pct(c.valor), c.n, pct(M.Comision()), c.estado == "coincide" and L["coincide"] or L["no coincide"]) end
	local d = e.deposito
	if d.estado == "sinDatos" then out[#out + 1] = L["Depósito: aún no; vende algo en la subasta y abre el buzón."]
	elseif d.estado == "coincide" then out[#out + 1] = format(L["Depósito: devuelto al vender en %d de %d cartas: coincide"], d.valor, d.n)
	else out[#out + 1] = format(L["Depósito: devuelto al vender solo en %d de %d cartas: no coincide"], d.valor, d.n) end
	local s = e.escaneo
	if s.estado == "sinDatos" then out[#out + 1] = L["Espera entre escaneos: aún no; escanea la subasta dos veces, la segunda entre 15 y 30 minutos después."]
	elseif s.estado == "coincide" then out[#out + 1] = format(L["Espera entre escaneos: %d escaneos llegaron bien con 15 min entre uno y otro: coincide"], s.justos)
	else out[#out + 1] = format(L["Espera entre escaneos: %d escaneos no llegaron aunque pasaron 15 min: no coincide"], s.valor) end
	local x = e.desencantar
	if x.estado == "sinDatos" then out[#out + 1] = L["Desencantar: aún no; desencanta algo verde o mejor."]
	elseif x.estado == "coincide" then out[#out + 1] = format(L["Desencantar: %d de %d como en la tabla de Alfa: coincide"], x.n, x.n)
	else out[#out + 1] = format(L["Desencantar: %d de %d dieron algo que no está en la tabla de Alfa (el último, del objeto %s): no coincide"], x.valor, x.n, tostring(x.ultimo and x.ultimo.id)) end
	return out
end

function Sd.Imprimir()
	for _, l in ipairs(Sd.Lineas()) do N.Imprimir(l) end
end

if N.Confirmar then
	N.Confirmar("comercio", {
		{ id = "cifras", area = L["Comercio"], titulo = L["Las cifras de la subasta de Forever"],
			texto = L["Vende algo en la subasta, escanéala dos veces con 15 minutos entre una y otra, y desencanta tres cosas.\nFunciona si: en /alfa comercio cifras todo dice «coincide»."],
			abrir = function() Sd.Imprimir() end },
	})
end

-- 1.7.1 (P2, T2): las tres, en lo que falta probar de esta versión; cada una se marca sola con su sonda.
if N.PorProbar then
	local DICE = { coincide = "si", distinta = "no" }
	N.PorProbar({ id = "comercio.comision", modulo = "comercio", orden = 90, minutos = 5, titulo = L["La comisión de la subasta"],
		paso = L["Vende algo en la subasta y abre el buzón cuando llegue la carta."],
		hecho = function()
			local e = Sd.Estado()
			local c, d = e.comision, e.deposito
			if c.n == 0 then return nil end
			local s = format(L["Comisión de %s en %d ventas (Alfa usa %s)."], pct(c.valor), c.n, pct(M.Comision()))
			if d.n > 0 then s = s .. " " .. format(L["El depósito volvió en %d de %d cartas."], d.valor, d.n) end
			return (c.estado == "distinta" or d.estado == "distinta") and "no" or "si", s
		end })
	-- 1.9.4 (3): el dinero de cada venta, contra lo que decía su carta (puja menos comisión)
	N.PorProbar({ id = "comercio.ventas", modulo = "comercio", orden = 15, solo = true, version = "1.9.4", titulo = L["Tus ventas cuentan en «Oro de hoy»"],
		paso = L["Cobra en el buzón varias ventas de la subasta (con «Tomar todo» o una por una) y mira «Oro de hoy» en Inicio."],
		hecho = function()
			local c = M.Cobros and M.Cobros()
			if not c or c.anotadas == 0 or c.cobrado <= 0 then return nil end
			return math.abs(c.cobrado - c.anotado) <= c.anotado * 0.01 and "si" or "no",
				N.Plural(c.anotadas, L["%d venta cobrada"], L["%d ventas cobradas"]) .. ": " .. format(L["la carta decía %s y contó %s."], N.Dinero(c.anotado, true), N.Dinero(c.cobrado, true))
		end })
	-- 1.7.2 (42): callada. Nadie escanea dos veces en media hora jugando normal (en una semana, los dos de Toxic llegaron
	-- 21 y 27 h después del anterior), y pedirlo no cambia nada: si la subasta no responde, Alfa ya lo dice ahí mismo. La
	-- sonda sigue anotando y /alfa comercio cifras lo enseña; si un escaneo falla con los 15 minutos cumplidos, aquí sale.
	N.PorProbar({ id = "comercio.escaneo", modulo = "comercio", orden = 40, callado = true, titulo = L["Escanear la subasta cada 15 minutos"],
		paso = L["Escanea la subasta y vuelve a escanearla entre 15 y 30 minutos después (mientras, juega)."],
		hecho = function()
			local e = Sd.Estado().escaneo
			if e.estado == "coincide" then return "si", format(L["El segundo escaneo llegó bien a los %d minutos."], floor(e.menor / 60)) end
			if e.estado == "distinta" then return "no", format(L["%d escaneos no llegaron aunque ya habían pasado 15 minutos."], e.valor) end
			return nil, e.n > 0 and L["ya hay un escaneo; falta otro poco después"] or nil
		end })
	N.PorProbar({ id = "comercio.desencantar", modulo = "comercio", orden = 50, minutos = 2, titulo = L["Lo que sale al desencantar"],
		paso = L["Desencanta tres cosas verdes o mejores."],
		aplica = function()
			local f = N.Cliente and N.Cliente.RangoOficio
			return f == nil or f(333) ~= nil, L["Hace falta Encantamiento."]
		end,
		hecho = function()
			local e = Sd.Estado().desencantar
			if e.estado == "distinta" then return "no", format(L["%d de %d dieron algo que no está en la tabla de Alfa."], e.valor, e.n) end
			if e.n >= 3 then return DICE[e.estado], format(L["%d de %d salieron como en la tabla de Alfa."], e.n, e.n) end
			return nil, e.n > 0 and format(L["%d de 3"], e.n) or nil
		end })
end
