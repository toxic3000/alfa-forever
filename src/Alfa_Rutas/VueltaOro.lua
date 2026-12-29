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
-- 1.7.2 (43): los ratos quieto (QUIETO_SEG o más sin moverte, sin pelear y sin que entre oro: fuiste a comer) se cuentan
-- aparte y no son de caza. Y lo que Alfa promete aprende de tus vueltas: Oro.lua multiplica su cálculo por Vo.Factor(),
-- lo que de verdad ganaste contra lo calculado en las últimas ULTIMAS que sirven. Con una pesa a medias (el cálculo vale
-- como una vuelta más) y nunca menos de la mitad ni más del doble. Se aprende contra el cálculo sin ajustar (`crudo`) y se
-- juzga contra lo que se te prometió (`estimado`): si no, se mordería la cola.
--
--   Vo.Empezar(oro)            apunta lo que ya traías de lo que se vende en la subasta (al salir)
--   Vo.Cerrar(oro, registro)   llena el registro (H.VueltasOro) al acabar: seg (de juego), quieto, ganado,
--       gastado, guardado (lo de la subasta), estimado, crudo, nv (tu nivel), compara (true: sirve para medir el
--       cálculo). Hacer.lua pone lo demás: i, f, m (minutos que pediste), calculo (lo prometido por hora) y
--       corte = "hecha" | "dejada" (Terminar) | "pestana" (la X) | "otra" (otra ruta encima)
--   Vo.Factor() -> por cuánto va lo prometido, con cuántas vueltas
--   Vo.Tarjeta(registro, hecha)  la dice
--   Vo.Resumen(ultimas) -> { n, dentro, razon } | nil   cómo va el cálculo contra lo ganado (meta: ±30 %)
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
local pairs, ipairs, type, pcall, rawget, huge = pairs, ipairs, type, pcall, rawget, math.huge
local floor, max, min, abs, format, concat = math.floor, math.max, math.min, math.abs, string.format, table.concat

Vo.OFRECE_CERCA, Vo.OFRECE_VECES = 180, 2 -- 1.9.1 (33): a 3 min o menos y el doble de lo que sacas
Vo.MIN_SEG = 300 -- menos que esto no es una vuelta: sin cifras
Vo.CASI = 0.05   -- hasta aquí, «casi igual»
Vo.QUIETO_SEG = 120                -- comer, vender o esperar a que reviva un enemigo es parte de cazar; esto ya no
Vo.ULTIMAS, Vo.NIVELES = 6, 8      -- de cuáles aprende: las últimas, y de cuando andabas por tu nivel
Vo.FACTOR_MIN, Vo.FACTOR_MAX = 0.5, 2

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

-- 1.7.2 (43): los ratos quieto. Cada 15 s y solo mientras vas en una.
local antes
local function mirarQuieto()
	local o = enVuelta()
	if not o then antes = nil N.Quitar("rutas.vueltaOro.quieto") return end
	local ahora = reloj()
	local c, x, y = N.MiPosicionMundo()
	local a = antes
	-- (sin saber dónde estás, o si el reloj dio un salto, no se dice que estuviste quieto)
	if not a or not c or a.c ~= c or ahora - a.visto > 60 or abs(x - a.x) + abs(y - a.y) > 5 or a.oro ~= o.ganado
		or (InCombatLockdown and InCombatLockdown()) then
		antes = { c = c, x = x, y = y, oro = o.ganado, en = ahora, visto = ahora }
		return
	end
	a.visto = ahora
	if ahora - a.en >= Vo.QUIETO_SEG then
		o.quieto = M.num(o.quieto, 0) + ahora - (a.contado or a.en)
		a.contado = ahora
	end
end
function Vo.Vigilar() antes = nil N.Cada("rutas.vueltaOro.quieto", 15, mirarQuieto) end

-- El rato que estuviste fuera del juego no es de la vuelta.
N.Evento("PLAYER_LOGOUT", function()
	local o = enVuelta()
	if o then o.salio = reloj() end
end)
function Vo.AlVolver()
	local o = enVuelta()
	if o then Vo.Vigilar() end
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
	local quieto = min(seg, M.num(o.quieto, 0))
	local activo = seg - quieto
	v.quieto, v.nv = quieto > 0 and quieto or nil, UnitLevel and N.LeerNumero(UnitLevel("player")) or nil
	local cazando = max(0, activo - M.num(o.ida, 0) - (v.hecha and M.num(o.cierre, 0) or 0))
	local ritmo = M.num(o.ritmo, M.num(o.calculo, 0))
	local function enEso(porHora) local e = floor(porHora * cazando / 3600 + 0.5) return e > 0 and e or nil end
	v.estimado, v.crudo = enEso(ritmo), enEso(M.num(o.crudo, ritmo))
	v.compara = (v.hecha and v.estimado and activo >= Vo.MIN_SEG and activo <= 3 * 60 * M.num(v.m, 30)
		and (M.num(o.vendido, 0) > 0 or v.guardado > 0)) and true or nil
	-- 1.8.7 (C9): la vuelta de oro se confirma sola al cerrarse una que sirve para medir (en /alfa confirmar).
	if v.compara and N.UnaSiNo and N.RevisarPorProbar then N.UnaSiNo("rutas.vueltaOro.confirmar", 2, N.RevisarPorProbar, { fueraDeCombate = true }) end
	return v
end

-- Por cuánto va lo prometido, de lo que ganaste en tus últimas vueltas contra lo que Alfa calculaba sin ajustar.
function Vo.Factor()
	local n, suma = 0, 0
	local nivel = UnitLevel and N.LeerNumero(UnitLevel("player")) or 0
	local l = H.VueltasOro()
	for k = #l, 1, -1 do
		local v = l[k]
		local crudo = v.compara and M.num(v.crudo, M.num(v.estimado, 0)) or 0
		if crudo > 0 and abs(M.num(v.nv, nivel) - nivel) <= Vo.NIVELES then
			n = n + 1
			-- (una vuelta con un golpe de suerte, o una en la que no salió nada, no manda sola)
			suma = suma + max(0.2, min(3, (M.num(v.ganado, 0) + M.num(v.guardado, 0)) / crudo))
			if n == Vo.ULTIMAS then break end
		end
	end
	return max(Vo.FACTOR_MIN, min(Vo.FACTOR_MAX, (suma + 1) / (n + 1))), n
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

-- (ultimas: solo las más nuevas; nil, todas)
function Vo.Resumen(ultimas)
	local n, dentro, real, est = 0, 0, 0, 0
	local l = H.VueltasOro()
	for k = #l, 1, -1 do
		local v = l[k]
		if v.compara and v.estimado and n < (ultimas or huge) then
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

---------------------------------------------------------------------------
-- 1.9.1 (33): la vuelta de oro se ofrece donde rinde: si a 3 min o menos hay de lo que más deja a tu nivel y es al menos
-- el doble de lo que sacas (N.SuHora.OroEstimado: 1.9.8, monedas y lo que recoges, con los mismos precios de confianza a los
-- dos lados; antes eran tus monedas solas contra un lugar con todo su botín, y se ofrecía de más), una línea en el recuadro; con el recuadro cerrado, el aviso del día (Pt.UnaAlDia).
-- Una vez al día. Se mira al llegar a una zona, nunca en la pelea, en una mazmorra ni con otra ruta en marcha.
---------------------------------------------------------------------------
local function hoy() return type(date) == "function" and date("%Y%m%d") or "?" end

-- -> lo que hay cerca (H.Oro), lo que sacas por hora (cobre) | nil, por qué
function Vo.Cerca()
	if ruta() then return nil, "ruta" end
	local Rz = M.Rechazos -- (dijiste «Ya no me interesa»)
	if Rz and Rz.Ofrece and not Rz.Ofrece({ familia = "hacer" }) then return nil, "no" end
	if (InCombatLockdown and InCombatLockdown()) or N.SiJuego(rawget(_G, "IsInInstance")) then return nil, "ahora" end
	local Sh = N.SuHora
	local mio = Sh and Sh.OroEstimado and Sh.OroEstimado()
	if not (mio and mio.medido) then return nil, "medir" end
	local o = H.Oro()
	if not (o and H.MiradaAlDia()) then return nil, "pensando" end -- (lo de la zona de antes no es «aquí cerca»)
	if o.lugar.segundos > Vo.OFRECE_CERCA then return nil, "lejos" end
	if (o.lugar.seguro or o.porHora) < mio.porHora * Vo.OFRECE_VECES then return nil, "poco" end
	return o, mio.porHora
end

function Vo.Ofrecer()
	local d = M.Personaje()
	if d.oroOfrecido == hoy() then return false, "hoy" end
	local o, mio = Vo.Cerca()
	if not o then return false, mio end
	local titulo = format(L["Aquí cerca hay %s"], o.cifra)
	local texto = format(L["Tú sacas unos %s por hora, contando lo que recoges (estimado). %s, a %s."], unos(floor(mio)), o.titulo, enMinutos(o.lugar.segundos))
	local function ir() H.Rato(30) end
	local function mapa() local a = M.Aqui() return a and a.map end
	local aqui = mapa() -- (en otra zona ya no es «aquí cerca»)
	if M.Lineas and M.Lineas.ALaVista() then
		M.Lineas.Poner("oro", { tono = "oro", icono = "ic-oro", titulo = titulo, texto = texto, uno = { L["30 min de oro"], ir } },
			function() local a = mapa() return not ruta() and (a == nil or a == aqui) end, 600)
	elseif not (M.ParaTi and M.ParaTi.UnaAlDia and M.ParaTi.UnaAlDia(titulo, texto, "rutas.oroCerca", { texto = L["30 min de oro"], alClic = ir })) then
		return false, "aviso"
	end
	d.oroOfrecido = hoy()
	return true
end

local intentos = 0
local function mirarOferta()
	local ok, si, por = N.Intentar("rutas.oroCerca", Vo.Ofrecer)
	if ok and not si and por == "pensando" and intentos < 3 then
		intentos = intentos + 1
		N.Una("rutas.oroCerca", 10, mirarOferta) -- (H.Oro lo está pensando en el fondo)
	end
end
N.Evento("ZONE_CHANGED_NEW_AREA", function()
	if M.Personaje().oroOfrecido == hoy() then return end
	intentos = 0
	N.Una("rutas.oroCerca", 60, mirarOferta) -- (al llegar, con calma)
end)
