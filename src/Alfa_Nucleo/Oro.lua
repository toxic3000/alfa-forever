-- Alfa - Núcleo: un solo contador del oro (1.7.0, E2). toxic3000 / La Jauría. GPL-3.0.
--
-- Antes había cuatro cuentas del oro, cada una con su GetMoney y su regla:
-- Bolsas («Esta sesión») ponía el oro del buzón aparte; Hoy y el día de Lya lo
-- contaban como ganado; el oro por hora llevaba su propia cuenta del botín.
-- Tomar del buzón 5 de oro que mandó tu otro personaje te hacía «ganar» 5 de
-- oro en Hoy y no en tus bolsas. Ahora solo este archivo mira el dinero
-- (PLAYER_MONEY) y dice de dónde vino cada cambio; los demás escuchan:
--
--   Mensaje ALFA_ORO(d, origen, dinero)   d en cobre (+ ganaste, - gastaste),
--     origen: "correo" (buzón abierto o cerrado hace menos de CORREO_GRACIA s),
--             "botin" (ventana de botín abierta o cerrada hace menos de 1 s),
--             "comerciante" (su ventana abierta), "comercio" (cambio con otro jugador),
--             "mision" (entregaste una misión hace menos de 1 s),
--             "subasta" (1.9.4: lo que te quedó de una venta, al tomar su carta), "otro"
--   N.Oro.Que(d, origen) -> "ganado" | "gastado" | "correo" | "subasta" | nil   la regla, una sola:
--     lo que baja es gastado (también el porte de una carta); lo que sube del
--     buzón va aparte (ya era tuyo: tu otro personaje, el depósito que vuelve);
--     lo que te quedó de una venta es «subasta» (1.9.4); todo lo demás que sube es ganado.
--   N.Oro.Origen() -> origen de un cambio que llegara ahora (sirve a las pruebas)
--   N.Oro.Dinero() -> cobre que tienes (lo último leído) | nil
--   N.Oro.Parte(d, origen) -> clave | nil   (1.8.3, 17) DE DÓNDE VINO o A DÓNDE SE FUE ese cambio, una sola cuenta:
--     lo que sube: "mision", "botin" (monedas de los cuerpos), "venta" (lo que le vendiste al comerciante), "subasta"
--       (la puja menos la comisión de una venta que tomaste del buzón), "deposito" (1.9.4: el depósito que vuelve con
--       ella: ya era tuyo), "correo" (lo demás del buzón: tu otro personaje), "otro";
--     lo que baja: "reparar", "entrenar", "vuelo", "compra" (al comerciante), "subasta" (compras y pujas), "deposito"
--       (1.9.4: el de publicar en la subasta; sin su aviso, N.Oro.Pista("deposito"), va en "subasta"), "correo"
--       (el porte), "otro".
--     Todo cambio cae en una clave (nunca se pierde un cobre): la suma de las partes es la suma del oro.
--   N.Oro.Pista(clave) lo dicen quienes saben algo que aquí no se ve (reparar, vuelo, subasta) un momento antes de que
--     llegue el cambio; vale O.PISTA segundos.
--   N.Oro.Carta(clave, total, neto)   (1.9.4, 3) una carta con dinero que se acaba de pedir: `total`, lo que trae;
--     `neto`, lo que de eso es de una venta (puja menos comisión; 0 si la carta no es de una venta). Antes había una
--     sola pista: con varias cartas seguidas cada una borraba a la anterior, y como el dinero que llega trae también el
--     depósito, casi toda venta acababa en «correo». Ahora cada carta espera su dinero y el cambio se reparte entre
--     las que lo explican (una, varias juntas o todas): un cambio puede dar varios ALFA_ORO, uno por parte.
-- Lo que se suma y en qué ventana (la sesión de tus bolsas, el diario de Hoy,
-- el día de Lya, el oro por hora) lo lleva cada quien; la regla y el origen,
-- aquí. Un valor secreto o que no es número no cuenta.

local _, N = ...

local type, rawget, pcall, ipairs, select, tonumber = type, rawget, pcall, ipairs, select, tonumber

local O = {}
N.Oro = O

O.CORREO_GRACIA = 3 -- el oro del buzón llega un momento después de tomarlo
O.GRACIA = 1        -- botín, comerciante, misión: lo que llega justo después
O.PISTA = 4         -- 1.8.3 (17): una pista de lo que viene (reparar, vuelo, subasta) vale esto

local function ahora() return GetTime and GetTime() or 0 end
local function leerDinero()
	local f = rawget(_G, "GetMoney")
	if type(f) ~= "function" then return nil end
	local ok, m = pcall(f)
	return ok and N.LeerNumero(m) or nil
end

local dinero -- lo último leído
local abierto = {}   -- ventana -> true mientras está abierta
local cerrado = {}   -- ventana -> GetTime() al cerrarla (o al entregar una misión)

local function reciente(que, gracia)
	return abierto[que] or ahora() - (cerrado[que] or -1000) < gracia
end

function O.Origen()
	if reciente("correo", O.CORREO_GRACIA) then return "correo" end
	-- (antes que el botín: el dinero de una misión no es dinero de un cuerpo)
	if reciente("mision", O.GRACIA) then return "mision" end
	if reciente("botin", O.GRACIA) then return "botin" end
	if reciente("comerciante", O.GRACIA) then return "comerciante" end
	if reciente("comercio", O.GRACIA) then return "comercio" end
	return "otro"
end

function O.Que(d, origen)
	if type(d) ~= "number" or d == 0 then return nil end
	if d < 0 then return "gastado" end
	if origen == "subasta" then return "subasta" end
	return origen == "correo" and "correo" or "ganado"
end

-- 1.8.3 (17): de dónde vino y a dónde se fue cada cambio.
local pistas = {}
local puestas = {} -- 1.9.4 (3): cuándo publicaste cada cosa en la subasta: cada una explica un solo pago
function O.Pista(clave)
	if clave == "deposito" then puestas[#puestas + 1] = ahora()
	elseif type(clave) == "string" then pistas[clave] = ahora() end
end
local function conPista(clave) return ahora() - (pistas[clave] or -1000) < O.PISTA end

local function esDeposito()
	while puestas[1] and ahora() - puestas[1] >= O.PISTA do table.remove(puestas, 1) end
	return table.remove(puestas, 1) ~= nil
end

-- 1.9.4 (3): las cartas que esperan su dinero, en el orden en que se pidieron: { clave, total, neto, t }
O.CARTA = 30 -- segundos: con mucho retraso del servidor llega antes; después ya no vale
local cartas = {}
function O.Carta(clave, total, neto)
	total, neto = tonumber(total), tonumber(neto) or 0
	if clave == nil or not total or total <= 0 then return false end
	neto = math.max(0, math.min(total, neto))
	for _, c in ipairs(cartas) do
		if c.clave == clave then c.total, c.neto, c.t = total, neto, ahora() return true end
	end
	cartas[#cartas + 1] = { clave = clave, total = total, neto = neto, t = ahora() }
	return true
end
local function podarCartas()
	local t = ahora()
	for i = #cartas, 1, -1 do if t - cartas[i].t > O.CARTA then table.remove(cartas, i) end end
end
-- Qué cartas explican `d`: una sola; si no, las primeras seguidas (o todas). -> { índice = true }, exacto
local function cuales(d)
	for i, c in ipairs(cartas) do if c.total == d then return { [i] = true }, true end end
	local suma, estas = 0, {}
	for i, c in ipairs(cartas) do
		suma, estas[i] = suma + c.total, true
		if suma == d then return estas, true end
		if suma > d then break end
	end
	-- (algo no cuadra al cobre: las que quepan enteras; lo que sobra se queda en «correo»)
	suma, estas = 0, {}
	for i, c in ipairs(cartas) do if suma + c.total <= d then suma, estas[i] = suma + c.total, true end end
	return estas, false
end
-- Lo que subió del buzón, repartido. -> cobre de ventas, depósitos que vuelven, lo demás
local function repartir(d)
	podarCartas()
	local estas = cuales(d)
	local venta, deposito = 0, 0
	for i = #cartas, 1, -1 do
		if estas[i] then
			local c = table.remove(cartas, i)
			if c.neto > 0 then venta, deposito = venta + c.neto, deposito + c.total - c.neto end
		end
	end
	return venta, deposito, d - venta - deposito
end

function O.Parte(d, origen)
	if type(d) ~= "number" or d == 0 then return nil end
	if d > 0 then
		if origen == "subasta" then return "subasta" end
		if origen == "correo" then return "correo" end
		if origen == "mision" then return "mision" end
		if origen == "botin" then return "botin" end
		if origen == "comerciante" then return "venta" end
		return "otro"
	end
	if conPista("reparar") then return "reparar" end
	if conPista("vuelo") or reciente("vuelo", O.GRACIA) then return "vuelo" end
	if reciente("entrenador", O.GRACIA) then return "entrenar" end
	if origen == "correo" then return "correo" end
	if reciente("subasta", O.GRACIA) then return esDeposito() and "deposito" or "subasta" end
	if origen == "comerciante" then return "compra" end
	return "otro"
end

function O.Dinero() return dinero end

function O.AlDinero()
	local m = leerDinero()
	if not m then return end
	local antes = dinero
	dinero = m
	if not antes or m == antes then return end
	local origen = O.Origen()
	local d = m - antes
	-- (1.9.4: la última carta puede llegar ya cerrado el buzón: si una espera justo eso, es suya)
	if d > 0 and origen == "otro" and #cartas > 0 then
		podarCartas()
		if select(2, cuales(d)) then origen = "correo" end
	end
	if d > 0 and origen == "correo" then
		local venta, deposito, resto = repartir(d)
		if venta > 0 then N.Emitir("ALFA_ORO", venta, "subasta", m, "subasta") end
		if deposito > 0 then N.Emitir("ALFA_ORO", deposito, "correo", m, "deposito") end
		if resto > 0 then N.Emitir("ALFA_ORO", resto, "correo", m, "correo") end
		return
	end
	-- (la parte se decide una sola vez, aquí)
	N.Emitir("ALFA_ORO", d, origen, m, O.Parte(d, origen))
end

-- Para las pruebas (y tras una pantalla de carga): lo que tienes, sin contarlo.
function O.Leer() dinero = leerDinero() end

local function abrir(que) return function() abierto[que] = true end end
local function cerrar(que) return function() abierto[que], cerrado[que] = nil, ahora() end end

N.Evento("PLAYER_ENTERING_WORLD", O.Leer)
N.Evento("PLAYER_MONEY", function() pcall(O.AlDinero) end)
N.Evento("MAIL_SHOW", abrir("correo"))
N.Evento("MAIL_CLOSED", cerrar("correo"))
N.Evento("LOOT_OPENED", abrir("botin"))
N.Evento("LOOT_CLOSED", cerrar("botin"))
N.Evento("MERCHANT_SHOW", abrir("comerciante"))
N.Evento("MERCHANT_CLOSED", cerrar("comerciante"))
N.Evento("TRAINER_SHOW", abrir("entrenador"))
N.Evento("TRAINER_CLOSED", cerrar("entrenador"))
N.Evento("AUCTION_HOUSE_SHOW", abrir("subasta"))
N.Evento("AUCTION_HOUSE_CLOSED", cerrar("subasta"))
N.Evento("TAXIMAP_OPENED", abrir("vuelo"))
N.Evento("TAXIMAP_CLOSED", cerrar("vuelo"))
-- (reparar: el clic en «Reparar todo» —o el de Alfa al abrir al comerciante— llama a RepairAllItems)
if type(rawget(_G, "RepairAllItems")) == "function" and type(hooksecurefunc) == "function" then
	hooksecurefunc("RepairAllItems", function() O.Pista("reparar") end)
end
N.Evento("TRADE_SHOW", abrir("comercio"))
N.Evento("TRADE_CLOSED", cerrar("comercio"))
N.Evento("QUEST_TURNED_IN", function() cerrado.mision = ahora() end)
