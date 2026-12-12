-- Alfa - Rutas: cómo salió tu vuelta de oro (1.7.1, U3). toxic3000 / La Jauría. GPL-3.0.
--
-- Al terminar «Hacer oro un rato» (Hacer.lua, H.Rato), o al dejarla si ya pasó un rato, una sola
-- tarjeta: lo que ganaste de verdad, en cuánto tiempo y lo que Alfa calculaba. Nunca en combate ni
-- encima de la ventana de un PNJ (N.AlLibre), y una sola voz por vuelta (o.suceso del Kit).
--
-- Lo que ganaste es la cuenta única del oro (N.Oro, mensaje ALFA_ORO): monedas, lo que le vendiste al
-- comerciante y las misiones. Lo del correo no cuenta (tu otro personaje, la subasta). Lo que juntaste
-- y vale más en la subasta se dice aparte, con la cuenta única del valor (AlfaComercio.ValorNeto):
-- cuántos llevas de más de lo que Alfa te dijo que se vende mejor ahí.
--
-- Lo que calculaba: el oro por hora de los lugares de caza (Oro.lua) por el rato que de verdad te quedó
-- para cazar: el tiempo de la vuelta menos la ida y, si la cerraste, la ida al comerciante. Los nodos se
-- cuentan como si dejaran lo mismo que la caza (no hay una cifra por hora de ellos).
--
--   Vo.Empezar(oro)            apunta lo que ya traías de lo que se vende en la subasta (al salir)
--   Vo.Cerrar(oro, registro)   llena el registro (H.VueltasOro) al acabar: seg (de juego), ganado,
--       gastado, guardado (lo de la subasta), estimado, compara (true: sirve para medir el cálculo)
--   Vo.Tarjeta(registro, hecha)  la dice
--   Vo.Resumen() -> { n, dentro, razon } | nil   cómo va el cálculo contra lo ganado (meta: ±30 %)
--   Vo.LineaCifras() -> texto    para /alfa comercio cifras
--
-- Solo se mide el cálculo con las vueltas que cerraste y vendiste, de Vo.MIN_SEG o más y sin ratos de
-- más (hasta el triple de lo que pediste): en una que dejaste, lo que traes en las bolsas no cuenta aún.

local ADDON, M = ...
local L, N = M.L, M.N
local H = M.Hacer
local Vo = {}
M.VueltaOro = Vo
AlfaRuta.VueltaOro = Vo

local ruta, enMinutos = H._.ruta, H._.enMinutos
local pairs, ipairs, type, pcall, rawget = pairs, ipairs, type, pcall, rawget
local floor, max, abs, format, concat = math.floor, math.max, math.abs, string.format, table.concat

Vo.MIN_SEG = 300 -- menos que esto no es una vuelta: sin cifras
Vo.CASI = 0.05   -- hasta aquí, «casi igual»

local function reloj() return type(time) == "function" and time() or 0 end
local function enVuelta()
	local r = ruta()
	return r and type(r.oro) == "table" and r.oro.inicio and r.oro or nil
end

local function cuantos(id)
	local C = N.Cliente
	return C and C.CuantosObjetos and M.num(C.CuantosObjetos(id), 0) or 0
end

local function neto(id)
	local C = rawget(_G, "AlfaComercio")
	if not (C and type(C.ValorNeto) == "function") then return 0 end
	local ok, v = pcall(C.ValorNeto, id)
	return ok and M.num(v, 0) or 0
end

---------------------------------------------------------------------------
-- Mientras vas en ella
---------------------------------------------------------------------------

-- (se guarda con tu ruta: un /reload a media vuelta no pierde la cuenta)
N.Escuchar("ALFA_ORO", function(d, origen)
	local o = enVuelta()
	if not o then return end
	local que = N.Oro.Que(d, origen)
	if que == "ganado" then
		o.ganado = M.num(o.ganado, 0) + d
		if origen == "comerciante" then o.vendido = M.num(o.vendido, 0) + d end
	elseif que == "gastado" then
		o.gastado = M.num(o.gastado, 0) - d
	end
end)

-- El rato que estuviste fuera del juego no es de la vuelta.
N.Evento("PLAYER_LOGOUT", function()
	local o = enVuelta()
	if o then o.salio = reloj() end
end)
function Vo.AlVolver()
	local o = enVuelta()
	if o and o.salio then
		o.fuera = M.num(o.fuera, 0) + max(0, reloj() - o.salio)
		o.salio = nil
	end
end
N.AlConectar(Vo.AlVolver)

function Vo.Empezar(o)
	if type(o) ~= "table" then return end
	o.ganado, o.gastado, o.vendido = 0, 0, 0
	local t = {}
	for _, id in ipairs(o.guardar or {}) do t[id] = cuantos(id) end
	o.guardar, o.tenias = nil, t
end

-- Al abrir la subasta: lo que traes, antes de ponerlo a la venta.
N.Evento("AUCTION_HOUSE_SHOW", function()
	local o = enVuelta()
	if not (o and type(o.tenias) == "table") then return end
	o.trajiste = {}
	for id in pairs(o.tenias) do o.trajiste[id] = cuantos(id) end
end)

---------------------------------------------------------------------------
-- Al acabar
---------------------------------------------------------------------------

local function guardado(o)
	local suma = 0
	local antes = type(o.trajiste) == "table" and o.trajiste or {}
	for id, tenias in pairs(type(o.tenias) == "table" and o.tenias or {}) do
		local mas = max(cuantos(id), M.num(antes[id], 0)) - M.num(tenias, 0)
		if mas > 0 then suma = suma + mas * neto(id) end
	end
	return floor(suma + 0.5)
end

function Vo.Cerrar(o, v)
	if type(o) ~= "table" or type(v) ~= "table" or not o.ganado then return v end -- (una vuelta de antes de la 1.7.1)
	local seg = max(0, M.num(v.f, 0) - M.num(v.i, 0) - M.num(o.fuera, 0))
	v.seg, v.ganado, v.gastado = seg, M.num(o.ganado, 0), M.num(o.gastado, 0)
	v.guardado = guardado(o)
	local cazando = max(0, seg - M.num(o.ida, 0) - (v.hecha and M.num(o.cierre, 0) or 0))
	local est = floor(M.num(o.ritmo, M.num(o.calculo, 0)) * cazando / 3600 + 0.5)
	v.estimado = est > 0 and est or nil
	v.compara = (v.hecha and v.estimado and seg >= Vo.MIN_SEG and seg <= 3 * 60 * M.num(v.m, 30)
		and (M.num(o.vendido, 0) > 0 or v.guardado > 0)) and true or nil
	return v
end

local function diferencia(v) return (v.ganado + v.guardado - v.estimado) / v.estimado end

-- Una cifra que es un cálculo: sin el cobre (de 1 de plata para arriba).
local function unos(c) return N.Dinero(c >= 100 and floor(c / 100 + 0.5) * 100 or c, true) end
Vo.Unos = unos -- (para el banco)

function Vo.Texto(v)
	local rato = enMinutos(v.seg)
	if v.seg < Vo.MIN_SEG then
		return v.ganado > 0 and format(L["Ganaste %s en %s."], N.Dinero(v.ganado), rato) or nil
	end
	local l = { v.ganado > 0 and format(L["Ganaste %s en %s, sin contar el correo."], N.Dinero(v.ganado), rato)
		or format(L["En %s no entró oro (sin contar el correo)."], rato) }
	if v.guardado > 0 then l[#l + 1] = format(L["Lo que juntaste para la subasta vale unos %s."], unos(v.guardado)) end
	if v.estimado then
		local est = unos(v.estimado)
		if v.compara then
			local d = diferencia(v)
			local pct = floor(abs(d) * 100 + 0.5)
			if abs(d) <= Vo.CASI then l[#l + 1] = format(L["Alfa calculaba unos %s: salió casi igual."], est)
			elseif d > 0 then l[#l + 1] = format(L["Alfa calculaba unos %s: salió %d %% más."], est, pct)
			else l[#l + 1] = format(L["Alfa calculaba unos %s: salió %d %% menos."], est, pct) end
		else
			l[#l + 1] = format(L["Alfa calculaba unos %s; lo que traes sin vender no está contado."], est)
		end
	end
	return concat(l, " ")
end

function Vo.Tarjeta(v, hecha)
	if type(v) ~= "table" then return end
	if not v.ganado then Vo.Cerrar({ ganado = max(0, M.num(v.oro, 0)) }, v) end
	local titulo, texto = hecha and L["¡Listo! Acabaste tu vuelta de oro"] or L["Dejaste tu vuelta de oro"], Vo.Texto(v)
	N.AlLibre("rutas.vueltaOro", function()
		local o = { suceso = "rutas.vueltaOro:" .. tostring(v.i), caduca = 600 }
		if hecha then o.lobo, o.tono = "aullando", "exito" else o.icono = "ic-oro" end
		M.Aviso(titulo, texto, o)
	end, "util", { caduca = 600 })
end

---------------------------------------------------------------------------
-- Cómo va el cálculo
---------------------------------------------------------------------------

function Vo.Resumen()
	local n, dentro, real, est = 0, 0, 0, 0
	for _, v in ipairs(H.VueltasOro()) do
		if v.compara and v.estimado then
			n = n + 1
			real, est = real + v.ganado + v.guardado, est + v.estimado
			if abs(diferencia(v)) <= M.Oro.TOLERANCIA then dentro = dentro + 1 end
		end
	end
	if n == 0 then return nil end
	return { n = n, dentro = dentro, razon = real / est }
end

function Vo.LineaCifras()
	local r = Vo.Resumen()
	if not r then return L["Vueltas de oro: aún no; termina una y vende lo que juntaste."] end
	return format(abs(r.razon - 1) <= M.Oro.TOLERANCIA
		and L["Vueltas de oro (%d): ganaste el %d %% de lo calculado; a menos de 30 %% del cálculo, %d: coincide"]
		or L["Vueltas de oro (%d): ganaste el %d %% de lo calculado; a menos de 30 %% del cálculo, %d: no coincide"],
		r.n, floor(r.razon * 100 + 0.5), r.dentro)
end
