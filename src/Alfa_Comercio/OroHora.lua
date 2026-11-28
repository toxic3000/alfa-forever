-- Alfa - Comercio: tu oro por hora, cazando, recolectando y pescando (1.4.3, plan 60). toxic3000 / La Jauría. GPL-3.0.
--
-- ¿Cuánto me deja esto? Desde que entras, Alfa suma lo que juntas y en qué:
--   * cazando: el dinero de los cuerpos (lo que sube tu oro con la ventana de
--     botín abierta), el de las misiones que entregas (QUEST_TURNED_IN) y lo
--     que recoges de las criaturas;
--   * recolectando: hierbas, minerales, piedras y pieles (materiales de oficio
--     de esas clases);
--   * pescando: lo que sale con el modo pesca de Alfa a la vista (AlfaPesca.Activo).
-- Lo que recoges vale lo que te deja en la subasta (menos la comisión, si el
-- precio es de los últimos días) o, si no, lo que paga el comerciante.
-- Ventas, compras y el correo no cuentan: son cambiar lo que ya juntaste.
-- Es de la sesión (se reinicia al entrar al juego; tras un /reload sigue).
--
--   AlfaComercio.OroPorHora() -> { porHora, caza, recoleccion, pesca (cobre por hora),
--                                  total, segundos } | nil (sin un minuto de juego)
-- Cliente: CHAT_MSG_LOOT (LOOT_ITEM_SELF, LOOT_ITEM_SELF_MULTIPLE), LOOT_OPENED,
-- LOOT_CLOSED, PLAYER_MONEY, GetMoney, QUEST_TURNED_IN (questID, xp, dinero).

local _, M = ...
local N = AlfaNucleo
local A = N.A

local type, tonumber, floor, max, pcall, gsub = type, tonumber, math.floor, math.max, pcall, string.gsub

local Oh = {}
M.OroHora = Oh

local MIN_SEG = 60
local RECARGA = 3600
-- Tradegoods (7): 5 telas no (caen de criaturas); 6 cuero, 7 metal y piedra, 9 hierbas.
local RECOLECTA = { [6] = true, [7] = true, [9] = true }

local inicio -- GetTime() de esta carga
local s -- la sesión: { caza, recoleccion, pesca, seg0, t (time() al guardar) }

local function ahora() return GetTime and GetTime() or 0 end

local function sesion()
	if s then return s end
	local d = N.DatosPersonaje(M.ID)
	local g = type(d.oroHora) == "table" and d.oroHora or nil
	local reloj = time and time() or 0
	if g and (tonumber(g.t) or 0) > reloj - RECARGA and not Oh.nueva then
		s = g
	else
		s = { caza = 0, recoleccion = 0, pesca = 0, seg0 = 0 }
		d.oroHora = s
	end
	s.t = reloj
	inicio = inicio or ahora()
	return s
end

function Oh.Reiniciar()
	s = nil
	Oh.nueva = true
	inicio = ahora()
	sesion()
	Oh.nueva = false
end

local function sumar(tipo, cobre)
	cobre = tonumber(cobre)
	if not cobre or cobre <= 0 then return end
	local x = sesion()
	x[tipo] = (tonumber(x[tipo]) or 0) + floor(cobre)
	x.t = time and time() or 0
end
Oh.Sumar = sumar

-- Lo que vale un objeto recogido (por unidad).
function Oh.Valor(id)
	local sub, fecha = M.PrecioSubasta(id)
	if sub and not M.Viejo(fecha) then return M.NetoSubasta(sub) or 0 end
	local info = M.InfoObjeto and M.InfoObjeto(id)
	return info and info.venta or 0
end

local function pescando()
	local P = rawget(_G, "AlfaPesca")
	if type(P) == "table" and type(P.Activo) == "function" then
		local ok, si = pcall(P.Activo)
		if ok and si then return true end
	end
	return false
end

function Oh.Tipo(id)
	if pescando() then return "pesca" end
	local info = M.InfoObjeto and M.InfoObjeto(id)
	if info and info.clase == 7 and RECOLECTA[info.subclase] then return "recoleccion" end
	return "caza"
end

-- «Recibes botín: %s.» -> un patrón que encuentra el enlace (y la cantidad).
local function patron(f)
	if type(f) ~= "string" or f == "" then return nil end
	f = gsub(f, "([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
	f = gsub(f, "%%%%s", "(.+)")
	f = gsub(f, "%%%%d", "(%%d+)")
	return "^" .. f .. "$"
end
local PAT_UNO, PAT_VARIOS

function Oh.AlBotin(texto)
	texto = N.Leer(texto)
	if type(texto) ~= "string" then return nil end
	PAT_VARIOS = PAT_VARIOS or patron(rawget(_G, "LOOT_ITEM_SELF_MULTIPLE"))
	PAT_UNO = PAT_UNO or patron(rawget(_G, "LOOT_ITEM_SELF"))
	local link, n
	if PAT_VARIOS then link, n = texto:match(PAT_VARIOS) end
	if not link and PAT_UNO then link = texto:match(PAT_UNO) end
	if not link then return nil end
	local id = tonumber(link:match("item:(%d+)"))
	if not id then return nil end
	n = tonumber(n) or 1
	local tipo = Oh.Tipo(id)
	sumar(tipo, Oh.Valor(id) * n)
	return tipo, id, n
end

-- El dinero de los cuerpos: lo que sube tu oro con la ventana de botín abierta.
local botinAbierto, botinCerrado, dinero = false, -10, nil
local function leerDinero() return N.LeerNumero and N.LeerNumero(GetMoney and GetMoney()) or tonumber(GetMoney and GetMoney()) end

function Oh.AlDinero()
	local d = leerDinero()
	if not d then return end
	local antes = dinero
	dinero = d
	if antes and d > antes and (botinAbierto or ahora() - botinCerrado < 1) then
		sumar(pescando() and "pesca" or "caza", d - antes)
	end
end

function Oh.Datos()
	local x = sesion()
	local seg = (tonumber(x.seg0) or 0) + max(0, ahora() - (inicio or ahora()))
	local caza, rec, pes = tonumber(x.caza) or 0, tonumber(x.recoleccion) or 0, tonumber(x.pesca) or 0
	local total = caza + rec + pes
	if seg < MIN_SEG then return nil end
	local h = seg / 3600
	return { porHora = floor(total / h + 0.5), caza = floor(caza / h + 0.5), recoleccion = floor(rec / h + 0.5),
		pesca = floor(pes / h + 0.5), total = total, segundos = floor(seg) }
end

A.RegisterEvent("PLAYER_ENTERING_WORLD", function(_, inicial)
	if inicial == true then Oh.Reiniciar() else sesion() end
	dinero = leerDinero()
end)
A.RegisterEvent("PLAYER_LOGOUT", function()
	if s then
		s.seg0 = (tonumber(s.seg0) or 0) + max(0, ahora() - (inicio or ahora()))
		s.t = time and time() or 0
	end
end)
A.RegisterEvent("CHAT_MSG_LOOT", function(_, texto) pcall(Oh.AlBotin, texto) end)
A.RegisterEvent("LOOT_OPENED", function() botinAbierto = true dinero = leerDinero() end)
A.RegisterEvent("LOOT_CLOSED", function() botinAbierto, botinCerrado = false, ahora() end)
A.RegisterEvent("PLAYER_MONEY", function() pcall(Oh.AlDinero) end)
A.RegisterEvent("QUEST_TURNED_IN", function(_, _, _, plata)
	plata = N.LeerNumero(plata)
	if plata and plata > 0 then
		sumar("caza", plata)
		-- (ese dinero también sube tu oro: que no cuente otra vez como botín)
		dinero = (leerDinero() or 0)
	end
end)

AlfaComercio = type(rawget(_G, "AlfaComercio")) == "table" and rawget(_G, "AlfaComercio") or {}
AlfaComercio.OroPorHora = function() return Oh.Datos() end
