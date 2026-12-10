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
--             "mision" (entregaste una misión hace menos de 1 s), "otro"
--   N.Oro.Que(d, origen) -> "ganado" | "gastado" | "correo" | nil   la regla, una sola:
--     lo que baja es gastado (también el porte de una carta); lo que sube del
--     buzón va aparte (ya era tuyo: tu otro personaje, la subasta); todo lo
--     demás que sube es ganado.
--   N.Oro.Origen() -> origen de un cambio que llegara ahora (sirve a las pruebas)
--   N.Oro.Dinero() -> cobre que tienes (lo último leído) | nil
-- Lo que se suma y en qué ventana (la sesión de tus bolsas, el diario de Hoy,
-- el día de Lya, el oro por hora) lo lleva cada quien; la regla y el origen,
-- aquí. Un valor secreto o que no es número no cuenta.

local _, N = ...

local type, rawget, pcall = type, rawget, pcall

local O = {}
N.Oro = O

O.CORREO_GRACIA = 3 -- el oro del buzón llega un momento después de tomarlo
O.GRACIA = 1        -- botín, comerciante, misión: lo que llega justo después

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
	return origen == "correo" and "correo" or "ganado"
end

function O.Dinero() return dinero end

function O.AlDinero()
	local m = leerDinero()
	if not m then return end
	local antes = dinero
	dinero = m
	if not antes or m == antes then return end
	N.Emitir("ALFA_ORO", m - antes, O.Origen(), m)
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
N.Evento("TRADE_SHOW", abrir("comercio"))
N.Evento("TRADE_CLOSED", cerrar("comercio"))
N.Evento("QUEST_TURNED_IN", function() cerrado.mision = ahora() end)
