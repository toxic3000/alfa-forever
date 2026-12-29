-- Alfa - Rutas: lo que queda de camino en un viaje largo (1.9.5, punto 3). toxic3000 / La Jauría. GPL-3.0.
--
-- De cada hora de misiones, unos 17 minutos se van en viajar, y muchas veces se pasa al lado de una entrega o de una misión
-- que ya traes. Al empezar un tramo de Dc.LARGO segundos o más, a pie o montado, se mira qué se puede hacer con poco
-- rodeo y la línea del recuadro lo ofrece: «De camino: 2 misiones, +4 min, unos 6,000 XP», con «Sumarlas».
--   * Cuenta solo lo que se camina: si el viaje sigue en vuelo o en barco, hasta el maestro de vuelo o el muelle.
--   * Primero lo que ya traes (lo listo para entregar, luego lo que falta hacer) y al final lo que se toma de paso, de tu
--     nivel. Hasta Dc.TOPE, y cada una alarga el camino Dc.RODEO segundos o menos
--     (y con hacerla, Dc.SUMA).
--   * Los minutos son los que suma todo (el rodeo y hacerlas): la ruta con ellas menos la ruta sin ellas, con la misma
--     cuenta y los mismos caminos de «Tu ruta» (Cr.EnOrden), y con el destino de último.
--   * Lo que se entrega lejos se hace de paso y se queda listo; su entrega no entra (no es de paso).
-- Con el clic: en «Tu ruta» y la tanda entran a esa ruta (H.Sumar); si sigues una misión, quedan antes de ella, con ella
-- dentro; y en tu guía se arma una ruta corta y al acabar la flecha vuelve a tu guía. Con la X no se ofrecen más esas.
-- No se ofrece lo que tu guía o tu ruta ya hacen, ni donde ya caíste seguido, ni si la flecha va a donde tú la pusiste.
--
-- Se piensa en el fondo (Tareas.lua), nunca en la pelea, volando ni en una mazmorra, y otra vez cada Dc.CADA segundos si
-- caminaste: lo que ya pasaste deja de ofrecerse. Qué línea gana lo dice Lineas.lua (clase «camino»): una sola oferta.
--
--   Dc.Oferta() -> nil | { qids, partes, seg, xp, cazando, pasos }     lo que se ofrece ahora
--   Dc.Sumar(oferta)       Dc.Mirar()   lo pide si toca       Dc.Pensar(ceder, tramo) -> { base, oferta }   (y el banco)
--   Dc.Tramo() -> { meta, clave } | nil   hasta dónde vas a pie ahora       Dc.Olvidar()   (el banco)

local ADDON, M = ...
local L, N = M.L, M.N
local I, T, P, Cr, Vt, H = M.Indice, M.Tareas, M.Plan, M.Cerrar, M.Vuelta, M.Hacer
local ruta, laMia, enMinutos = H._.ruta, H._.laMia, H._.enMinutos

local type, ipairs, pairs, format, floor, max, min, sort = type, ipairs, pairs, string.format, math.floor, math.max, math.min, table.sort

local Dc = {}
M.DeCamino = Dc

Dc.LARGO = 300   -- segundos: un viaje de esto o más
Dc.QUEDA = 150   -- segundos: ya cerca de llegar, no se ofrece nada
Dc.RODEO = 120   -- segundos de camino de más por cada una
Dc.SUMA = 420    -- y segundos de más en total, con hacerla (unos 12 enemigos): más que eso ya no es de paso
Dc.AHORRA = 30   -- segundos que ahorra, por lo menos, contra hacerla ya en el destino
Dc.TOPE = 3      -- cosas que se ofrecen juntas
Dc.PASOS = 10    -- los próximos pasos de tu guía: lo que ya va en ellos no se ofrece
Dc.MIRAR = 6     -- las que se miden de verdad (las demás, descartadas en línea recta)
Dc.CADA = 60     -- segundos entre una cuenta y otra del mismo viaje...
Dc.ANDADO = 150  -- ...y yardas que hay que haber andado
Dc.META = -590   -- el número de la parada del destino (no llega a la ruta)

local function ahora() return GetTime and GetTime() or 0 end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

local viaje    -- { clave, t, desde, largo }: el tramo que se está mirando
local oferta
local no = {}  -- [qid] = true: a lo que dijiste que no (en la sesión)

function Dc.Tramo()
	local V, Cp = N.Viaje, N.Cliente
	local t = V and V.DestinoActual and V.DestinoActual()
	if not t or not M.Guia.EsMiDestino(t) then return nil end
	local r = laMia() and ruta()
	if r and (r.oro or r.dia40) then return nil end
	if Cp.EnVuelo and Cp.EnVuelo() or Cp.EnInstancia and Cp.EnInstancia() then return nil end
	local c, wx, wy
	local tramos, ci = V.Tramos()
	local va = tramos and tramos[ci or 1]
	if va then
		if va.kind ~= "walk" or not va.to then return nil end
		c, wx, wy = va.to.c, va.to.wx, va.to.wy
	else
		c, wx, wy = V.MundoDestino()
	end
	local meta = c and wx and M.BD.EnMapa({ c = c, wx = wx, wy = wy })
	return meta and { meta = meta, clave = c .. ":" .. floor(wx / 20) .. ":" .. floor(wy / 20) } or nil
end

---------------------------------------------------------------------------
-- Qué queda de camino
---------------------------------------------------------------------------

function Dc.Pensar(ceder, tramo)
	local desde, meta = M.Aqui(), tramo.meta
	if not desde or not I.CodexListo() then return nil end
	local recta = I.Viaje(desde, meta)
	if recta >= I.LEJOS then return nil end
	local function rodeo(p) return p and p.map and p.x and I.Viaje(desde, p) + I.Viaje(p, meta) - recta or I.LEJOS end
	local function queda(p) return rodeo(p) <= Dc.RODEO end
	local r, seguida, Gu = laMia() and ruta(), M.Seguida.Actual(), M.Guia
	local a = Gu.Actual()
	local deGuia = not r and a and M.GuiaP.IndiceMisiones(a) or {} -- (lo que tu guía ya hace, en su lugar)
	local vivo = not r and Gu.PasoVivo() or 0
	local aparte = {} -- (lo que tu ruta ya ofrece por su lado: Ajustar.lua)
	for _, o in ipairs(r and r.aparte or {}) do for _, q in ipairs(o.misiones) do aparte[q] = true end end
	local marcas = M.Personaje().marcas
	-- (entregar lo listo antes que la guía le conviene; salvo que ya le toque en estos pasos)
	local function laHaceLaGuia(q, pm)
		for _, x in ipairs(deGuia[q] or {}) do if not pm.listo or x[1] >= vivo and x[1] <= vivo + Dc.PASOS then return true end end
		return false
	end
	local function libre(q, pm)
		if no[q] or q == seguida or marcas[q] or aparte[q] or laHaceLaGuia(q, pm) or Gu.MisionOmitida(q) then return false end
		if r and (r.misiones[q] ~= nil or (r.no or {})[q]) then return false end
		return not M.Muertes.Evitar(q, pm and pm.objetivos)
	end

	local hay, vistas = {}, {}
	local function meter(q, pm, orden)
		if vistas[q] or not libre(q, pm) then return end
		vistas[q] = true
		local x = 0
		for _, g in ipairs(pm.objetivos) do x = max(x, g.map and rodeo(g) or 0) end
		if pm.aceptar and not I.EnRegistro(q) then x = max(x, rodeo(pm.dador)) end
		if not pm.sinEntregar then x = max(x, rodeo(pm.fin)) end
		if x <= Dc.RODEO then hay[#hay + 1] = { q = q, pm = pm, x = x, orden = orden } end
	end
	for _, it in ipairs(Vt.Listas() or {}) do
		if it.p and it.p.map then meter(it.qid, H._.parteEntrega(it), 1) end
	end
	for _, it in ipairs(Cr.RevisarAhora(ceder)) do
		local pm = it.pm
		if it.enLog and pm and not (it.listo or it.fallida or it.despues or pm.grupo or pm.dentro) then
			local con = false
			for _, g in ipairs(pm.objetivos) do con = con or g.map ~= nil end
			if con then
				pm.sinEntregar = not queda(pm.fin) or nil
				meter(it.id, pm, 2)
			end
		end
	end
	local cupo = M.Cupo()
	if #hay < Dc.TOPE and cupo > 0 then
		for _, mapa in ipairs({ desde.map, meta.map ~= desde.map and meta.map or nil }) do
			for _, it in ipairs(H._.porTomar(desde, mapa, ceder, queda)) do meter(it.qid, it.pm, 3) end
		end
	end
	sort(hay, function(x, y)
		if x.orden ~= y.orden then return x.orden < y.orden end
		if x.x ~= y.x then return x.x < y.x end
		return x.q < y.q
	end)
	for k = #hay, Dc.MIRAR + 1, -1 do hay[k] = nil end

	-- De verdad: con los caminos de la flecha, el orden de siempre y el destino de último.
	-- 1.9.9: primero solo tu viaje. Si es corto o no hay nada que ofrecer, se acaba ahí: antes se buscaban también los caminos
	-- entre todas las candidatas (hasta seis, con sus paradas) y era casi todo lo que costaba pensar en cada viaje.
	local fin = { q = { id = Dc.META }, objetivos = {}, listo = true, fin = meta, segundos = 0,
		paso = H._.pasoNota("", "", meta, nil, "deCamino") }
	local costo = Cr.MedirParadas(P.Paradas({ fin }, Cr.FINAS), desde, ceder)
	local function medir(partes)
		local l = {}
		for i, pm in ipairs(partes) do l[i] = pm end
		l[#l + 1] = fin
		local paradas = P.Paradas(l, Cr.FINAS)
		for i = 1, #paradas - 1 do paradas[#paradas].deps[i] = i end
		local pasos, _, calc = Cr.EnOrden(l, desde, ceder, { paradas = paradas, costo = costo, cupo = cupo, quieto = true })
		return { pasos = pasos, camino = calc.camino, seg = calc.segundos, completa = #calc.orden == #paradas, ultima = paradas[#paradas].seg or 0 }
	end
	-- (lo que queda junto al destino no es de camino: ya allá se hace con menos rodeo. Medido: ahí ofrecerlo costaba más)
	local function desdeAlla(pm)
		local cerca = I.LEJOS
		for _, s in ipairs(P.Paradas({ pm }, Cr.FINAS)) do cerca = min(cerca, costo(meta, s.inP)) end
		return cerca
	end
	local van = {}
	local solo = medir(van)
	if #hay == 0 or solo.camino < (viaje and viaje.largo and Dc.QUEDA or Dc.LARGO) then return { base = solo.camino } end
	local todas = { fin }
	for _, c in ipairs(hay) do todas[#todas + 1] = c.pm end
	costo = Cr.MedirParadas(P.Paradas(todas, Cr.FINAS), desde, ceder)
	solo = medir(van)
	local va, qids = solo, {}
	for _, c in ipairs(hay) do
		if #van < Dc.TOPE then
			van[#van + 1] = c.pm
			local con = medir(van)
			if con.completa and con.camino - va.camino <= Dc.RODEO and con.seg - va.seg <= Dc.SUMA
				and desdeAlla(c.pm) >= con.camino - va.camino + Dc.AHORRA then va, qids[#qids + 1] = con, c.q else van[#van] = nil end
		end
	end
	if #van == 0 then return { base = solo.camino } end
	local xp, _, cazando = M.Rinde.XP(van)
	local out = { qids = qids, partes = van, seg = max(0, va.seg - solo.seg), camino = va.camino - solo.camino, xp = xp, cazando = cazando, clave = tramo.clave }
	-- Los pasos, si no hay una ruta que las reciba.
	if not r then
		if seguida then
			local it = Cr.RevisarUna(seguida, desde)
			if not (it and it.pm) then return { base = solo.camino } end
			if it.listo then it.pm.listo = true end
			local l = { it.pm }
			for _, pm in ipairs(van) do l[#l + 1] = pm end
			local pasos, _, calc = Cr.EnOrden(l, desde, ceder, { cupo = cupo })
			out.pasos, out.tarda, out.seguida = pasos, calc.segundos, seguida
		else
			out.pasos, out.tarda = va.pasos, va.seg - va.ultima
			out.pasos[#out.pasos] = nil -- (el destino: a ese te lleva tu guía)
		end
	end
	return { base = solo.camino, oferta = out }
end

---------------------------------------------------------------------------
-- Cuándo se piensa
---------------------------------------------------------------------------

local function claveDe(o) return "camino:" .. table.concat(o.qids, ".") end

function Dc.Mirar()
	if enCombate() or T.Corriendo("rutas.deCamino") then return end
	local tr = Dc.Tramo()
	if not tr then viaje, oferta = nil, nil return end
	if not viaje or viaje.clave ~= tr.clave then viaje, oferta = { clave = tr.clave, t = -1e9 }, nil end
	local desde = M.Aqui()
	if not desde or ahora() - viaje.t < Dc.CADA then return end
	if viaje.desde and (M.YardasMapa(viaje.desde, desde) or 1e9) < Dc.ANDADO then return end
	-- (en línea recta ya se ve que es corto: ni se piensa. Lo que se camina de verdad es más.)
	if I.Viaje(desde, tr.meta) < (viaje.largo and Dc.QUEDA or Dc.LARGO) * 0.7 then oferta = nil return end
	-- (cerrada con la X o con su tope lleno no saldría: ni se piensa. La que ya se ve, sí: se pone al día)
	if not M.Lineas.Puede("camino", oferta and claveDe(oferta)) then return end
	viaje.t, viaje.desde = ahora(), desde
	local este = viaje
	T.Lanzar("rutas.deCamino", function(ceder) return Dc.Pensar(ceder, tr) end, function(res)
		if viaje ~= este then return end
		local habia = oferta
		if res and res.base >= Dc.LARGO then viaje.largo = true end
		oferta = res and res.oferta or nil
		if habia or oferta then Vt.Repintar() end
	end)
end
local function pronto() N.UnaSiNo("rutas.deCamino", 2, function() Dc.Mirar() end, { fueraDeCombate = true }) end
for _, m in ipairs({ "WAYPOINT_CHANGED", "NAV_TRIP" }) do N.Escuchar(m, pronto) end
-- (cambió tu registro: lo pensado ya no vale)
for _, ev in ipairs({ "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN" }) do
	N.Evento(ev, function() viaje, oferta = nil, nil pronto() end)
end
N.Cada("rutas.deCamino.mirar", 15, function() Dc.Mirar() end)

function Dc.Oferta() return oferta end

---------------------------------------------------------------------------
-- La línea y el clic
---------------------------------------------------------------------------

function Dc.Sumar(o)
	oferta = nil
	local Cp = N.Cliente
	local r = laMia() and ruta()
	M.Personaje().deCaminoSumadas = M.num(M.Personaje().deCaminoSumadas, 0) + #o.qids
	if r then
		r.no = r.no or {}
		for i, q in ipairs(o.qids) do
			r.misiones[q] = Cp.EnMision(q) and true or false
			if o.partes[i].sinEntregar then r.no[q] = true end -- (se entrega lejos: esa parte no entra)
		end
		return H.Sumar({ misiones = o.qids })
	end
	if not o.pasos then return end
	local misiones = {}
	for _, q in ipairs(o.qids) do misiones[q] = Cp.EnMision(q) and true or false end
	if o.seguida then misiones[o.seguida] = true end
	H._.instalarLuego({ pasos = o.pasos, misiones = misiones, fuera = {}, aparte = {}, claves = {}, destinos = H._.destinosDe(o.pasos),
		seg = o.tarda, xp = o.xp }, function(ok, por) if not ok then H._.alFallar(por) end end)
end

function Dc.Texto(o)
	local que = #o.qids > 1 and M.Plural(#o.qids, L["%d misión"], L["%d misiones"])
	if not que then
		local nombre, si = N.TituloMision(o.qids[1])
		if not si then return nil end -- (por tomar: el juego aún no dice su nombre)
		que = M.Citar(nombre)
	end
	local texto = format(L["De camino: %s, +%s"], que, enMinutos(o.seg))
	if o.xp then texto = texto .. ", " .. format((o.cazando or 0) > 0 and L["unos %s XP"] or L["%s XP"], M.Miles(o.xp)) end
	return texto
end

M.Lineas.Fuente("camino", function()
	local o = oferta
	local titulo = o and viaje and Dc.Texto(o)
	if not titulo then return nil end
	return { tono = "exito", icono = "ic-ruta", clave = claveDe(o), titulo = titulo,
		uno = { #o.qids > 1 and L["Sumarlas"] or L["Sumar"], function() Dc.Sumar(o) end },
		cerrar = function() for _, q in ipairs(o.qids) do no[q] = true end oferta = nil Vt.Repintar() end }
end)

N.Escuchar("ALFA_TITULO_MISION", function(q) if oferta and oferta.qids[1] == q then Vt.Repintar() end end)

if N.PorProbar then
	N.PorProbar({ id = "rutas.deCamino", modulo = "rutas", orden = 13, solo = true, version = "1.9.5", titulo = L["Lo que queda de camino"],
		paso = L["En un viaje a pie de 5 minutos o más, la línea del recuadro ofrece lo que queda de camino. Súmalo una vez."],
		hecho = function() if M.Personaje().deCaminoSumadas then return "si", format(L["Sumaste %d."], M.Personaje().deCaminoSumadas) end end })
end

function Dc.Olvidar() viaje, oferta, no = nil, nil, {} end
