-- Alfa - Rutas: la tanda para llegar al siguiente tramo (1.9.3). toxic3000 / La Jauría. GPL-3.0.
--
-- Toxic, 27/12: los tramos de 10 niveles son demasiado largos; quiere unos más cortos y sencillos, y elegir cuánto
-- peligro. Tu meta es subir dos niveles; una tanda es un puñado de misiones de una misma zona, ya en orden, que te
-- acercan a ella. A nivel 35 son ~138,000 de experiencia: no cabe en una tanda, así que se dice cuánto da cada una de
-- verdad y, al acabarla, sale la siguiente desde donde estás.
--
-- No es otra cuenta ni otra guía: las misiones salen de las candidatas de «Para ti» (Pt.Candidatos, con el peligro que
-- elegiste: Pt.Modo) y se hacen con «Tu ruta» (Hacer.lua): el mismo recuadro, la misma flecha, Saltar y Terminar.
--   * tranquilo: hasta tu nivel + 1, sin élites ni grupo ni tierra del otro bando; más misiones, más sencillas.
--   * equilibrado: hasta tu nivel + 4, sin élites ni grupo.
--   * arriesgado: también élites y de grupo; menos misiones, que dan más cada una.
-- Las de mazmorra no entran en ninguna (piden un grupo entero: van en «Mazmorras y oro»).
--
--   M.Tanda.Meta() -> { desde, hasta, falta, total } | nil (nivel más alto)      experiencia que falta para tu meta
--   M.Tanda.Pedir()                pensarla si hace falta (en el fondo; nunca en pelea ni con una ya en marcha)
--   M.Tanda.Estado() -> { estado = "pensando" | "nada" | "lista" | "marcha", titulo, texto, riesgo, oro, oroCorto } | nil
--   M.Tanda.Empezar(rato, sigue) -> bool   la abre como «Tu ruta» (1.9.5: rato en minutos | nil el que elegiste; sigue: después viene algo más, sin posada)
--   M.Tanda.Armar(ceder) -> { pasos, misiones, xp, riesgos, ... } | { porque }     (dentro de una tarea; el banco)
--   M.Tanda.AlAcabar(fue)          el aviso del final (lo llama Hacer.lua; fue: lo prometido contra lo que fue, Prometido.lua)
--
-- 1.9.4: la experiencia es la completa (entregarlas y lo que matas para hacerlas: M.Rinde.Completa); con ella se escoge la zona,
-- se corta al llegar a tu meta y se dice. Lo que ya te tumbó seguido (M.Muertes.Evitar) entra al final, solo si queda lugar.
--   M.Tanda.OtraZona(mapa) -> bool  una tranquila, lejos de ese mapa (el botón «Otra zona» de la tarjeta de una caída)
--   M.Tanda.Lenta() -> { s, hecho, porque } | nil   1.9.5 (8): la que va en marcha lleva Td.LENTA segundos o más y va a menos de
--                                   la mitad de lo calculado; porque: lo que se midió (caídas, viajes) | nil
--   M.Tanda.Otra() -> bool          la cambia por otra, con tu mismo peligro y en otra zona; si no hay, sigue la de ahora
--   M.Tanda.Esperando() -> bool     la pediste con un clic y se está armando
--
-- 1.9.5 (5): «¿Cuánto tiempo tienes?». Con un rato (30 min, 1 h, 2 h), la tanda cabe en él con el viaje y todo, y acaba
-- entregando: se escoge la zona que más da en ese tiempo, se pone en orden y, si se pasa, salen las que menos rinden. Si hay
-- una posada a Td.POSADA segundos o menos de la última entrega, y cabe, ahí termina. Es la misma tanda para Mis misiones, «Para
-- ti» y el plan de Inicio (Alfa_Inicio/Tiempo.lua).
--   M.Tanda.Rato() -> minutos | nil (sin límite)      M.Tanda.PonerRato(min | nil)      el que elegiste, por personaje
--   Pedir, Estado, Empezar y Hecha aceptan (rato, sigue): otro rato que el elegido; sigue = después viene algo más (sin posada)
--   M.Tanda.Puede() -> bool         ¿se puede armar una aquí? (no en el nivel más alto ni adentro)
--
-- 1.9.8 (7): dice su oro (res.pagan, TandaOro.lua). Si la montura es tu plan y te falta oro, se arma otra con las que más pagan
-- primero entre las parecidas, y se queda la que gana sin bajar tu experiencia por hora de lo que es un empate.

local ADDON, M = ...
local L, N = M.L, M.N
local I, T, Cr, Vt, Pt, H = M.Indice, M.Tareas, M.Cerrar, M.Vuelta, M.ParaTi, M.Hacer
local Td = {}
M.Tanda = Td

local ipairs, pairs, type, tonumber, format, concat, sort, min, max, floor = ipairs, pairs, type, tonumber, string.format, table.concat, table.sort, math.min, math.max, math.floor

Td.NIVELES = 2        -- lo que sube una meta
Td.CUANTAS = { tranquilo = 14, equilibrado = 12, arriesgado = 10 } -- misiones por tanda, como mucho
Td.MIRAR = 40         -- candidatas que se estudian: las de una zona y, si faltan, las de al lado
Td.ZONAS = 3          -- zonas que se prueban, si la primera da muy poco
Td.POCAS = 3          -- con menos misiones que estas, se prueba otra zona
-- segundos en línea recta: todo lo de la tanda, a esto o menos de quien da la primera (tranquilo camina más: hay menos)
Td.RADIO = { tranquilo = 900, equilibrado = 600, arriesgado = 600 }
Td.LENTA = 1200        -- 1.9.5 (8): segundos de juego en la tanda antes de decir que va lenta
Td.QUEDA = 15          -- minutos: con menos que esto de tu rato, ya no vale cambiarla
Td.QUIETO = 60         -- segundos en línea recta: si te alejaste más que esto de donde se pensó, se piensa otra vez
Td.ESPERA = 60         -- segundos que se espera la tanda que pediste con el botón (luego, ya no se abre sola)
Td.RATOS = { 30, 60, 120 } -- minutos
Td.POSADA = 240        -- segundos: más lejos, la posada no es parte del rato
Td.LLENA = 0.6         -- con menos de esta parte del rato ocupada, se prueba otra zona
Td.PARADAS = 55       -- (con más de 60, el orden junta cada misión en una sola parada: Cerrar.lua, FINAS)

local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function avisar() M.Avisar("PARATI") end

---------------------------------------------------------------------------
-- La meta: dos niveles arriba de donde la empezaste
---------------------------------------------------------------------------
function Td.Meta()
	local p = I.Jugador()
	local tope = M.XP.Max()
	if p.level >= tope then return nil end
	local d = M.Personaje()
	local m = d.tandaMeta
	local desde, hasta = type(m) == "table" and tonumber(m.desde), type(m) == "table" and tonumber(m.hasta)
	if not (desde and hasta and p.level >= desde and p.level < hasta and hasta <= tope) then
		desde, hasta = p.level, min(tope, p.level + Td.NIVELES)
		d.tandaMeta = { desde = desde, hasta = hasta }
	end
	local falta, total = -p.xp, 0
	for n = desde, hasta - 1 do
		local x = M.XP.Nivel(n) or 0
		if n == p.level and p.xpMax > 0 then x = p.xpMax end -- (la de tu nivel la dice el juego)
		total = total + x
		if n >= p.level then falta = falta + x end
	end
	return { desde = desde, hasta = hasta, falta = max(0, falta), total = total }
end

---------------------------------------------------------------------------
-- Elegir
---------------------------------------------------------------------------
local function cerca(a, b, modo) return not (b and b.map) or I.Viaje(a, b) <= Td.RADIO[modo] end

-- ¿Esta misión, ya con sus lugares, entra? (todo a la mano de `ancla`, y sin lo que el peligro elegido evita)
local function entra(pm, ancla, modo, faccion, nivel, fuera)
	if pm.dentro or pm.sinCargar or (pm.grupo and modo ~= "arriesgado") then return false end
	if not cerca(ancla, pm.fin, modo) or (pm.dador and not cerca(ancla, pm.dador, modo)) then return false end
	if fuera and (pm.fin.map == fuera or pm.dador and pm.dador.map == fuera) then return false end -- (1.9.4: «Otra zona»)
	local calma = modo == "tranquilo"
	if calma and (Pt.Ajena(Pt.Bando(pm.fin.map), faccion) or M.num(pm.q and pm.q.level, 0) > nivel + Pt.TECHO.tranquilo) then return false end
	for _, g in ipairs(pm.objetivos) do
		if not cerca(ancla, g, modo) or (fuera and g.map == fuera) or (calma and g.map and Pt.Ajena(Pt.Bando(g.map), faccion)) then return false end
	end
	return true
end

-- Lo que traes y se puede hacer o entregar: { pm, punto, seg } (sin mirar aún si queda a la mano de lo demás).
local function loTuyo(desde, modo, faccion, revisadas, listas)
	local out = {}
	for _, it in ipairs(listas) do
		if it.p and it.p.map and not (modo == "tranquilo" and Pt.Ajena(Pt.Bando(it.p.map), faccion)) then
			out[#out + 1] = { pm = H._.parteEntrega(it), punto = it.p }
		end
	end
	local marcas = M.Personaje().marcas
	for _, it in ipairs(revisadas) do
		if it.enLog and it.pm and not it.listo and not it.fallida and not it.despues and not marcas[it.id] then
			-- (explorar, escoltar: su objetivo no dice dónde; vale donde se entrega)
			local p = it.pm.fin
			for _, g in ipairs(it.pm.objetivos) do if g.map then p = g break end end
			if p and p.map then out[#out + 1] = { pm = it.pm, punto = p } end
		end
	end
	for _, x in ipairs(out) do x.seg = I.Viaje(desde, x.punto) end
	return out
end

local function paradasDe(pm) return pm.listo and 1 or #pm.objetivos + 2 end

-- 1.9.4 (2): lo que da una completa, y los segundos de hacerla
local function completa(pm)
	local x = M.Rinde.Completa(pm.q.id, pm)
	return x.total, x.seg
end
-- 1.9.4 (6): ¿ya caíste seguido haciéndola, o donde se hace?
local function caiste(qid, pm)
	local Mu = M.Muertes
	return Mu and Mu.Evitar and Mu.Evitar(qid, pm and pm.objetivos) ~= nil or false
end
-- (lo que más vale primero; donde ya caíste, al final)
local function porPeso(a, b)
	if a.malo ~= b.malo then return b.malo end
	if a.peso ~= b.peso then return a.peso > b.peso end
	return a.c.qid < b.c.qid
end

-- Las zonas con algo que hacer (por tomar o que ya traes), la que más rinde primero (lo que dan entre llegar y hacerlas).
-- tope (1.9.5): los segundos que tienes; la que más da en ellos.
local function zonasDe(nivel, modo, faccion, cuantas, tuyas, cupo, fuera, tope)
	local de, zonas = {}, {}
	local function zona(m)
		local z = de[m]
		if not z then
			z = { mapa = m, lista = {}, tuyas = {} }
			de[m], zonas[#zonas + 1] = z, z
		end
		return z
	end
	for _, x in ipairs(tuyas) do
		if x.seg < I.LEJOS and x.punto.map ~= fuera and (x.pm.listo or entra(x.pm, x.punto, modo, faccion, nivel, fuera)) then
			local l = zona(x.punto.map).tuyas
			l[#l + 1] = x
		end
	end
	for _, c in ipairs(cupo > 0 and Pt.Candidatos() or {}) do
		if c.que == "ya" and not c.gris and (c.xp or 0) > 0 and c.seg < I.LEJOS and c.punto.map ~= fuera and Pt.Cabe(c, nivel, modo, faccion) and Pt.Libre(c) then
			local z = zona(c.punto.map)
			z.lista[#z.lista + 1] = { c = c, peso = Pt.Peso(c, nivel, modo), malo = caiste(c.qid) }
		end
	end
	for _, z in ipairs(zonas) do
		sort(z.lista, porPeso)
		local xp, seg, llegar = 0, 0, I.LEJOS
		sort(z.tuyas, function(a, b)
			if a.seg ~= b.seg then return a.seg < b.seg end
			return a.pm.q.id < b.pm.q.id
		end)
		for i = 1, min(cuantas, #z.tuyas) do
			local x = z.tuyas[i]
			local da, tarda = completa(x.pm)
			if not tope or min(llegar, x.seg) + seg + tarda <= tope then xp, seg, llegar = xp + da, seg + tarda, min(llegar, x.seg) end
		end
		for i = 1, min(cuantas - min(cuantas, #z.tuyas), #z.lista) do
			local c = z.lista[i].c
			local tarda = c.esf or 60
			if not tope or min(llegar, c.seg) + seg + tarda <= tope then xp, seg, llegar = xp + c.xp, seg + tarda, min(llegar, c.seg) end
		end
		if modo == "tranquilo" and Pt.Bando(z.mapa) == "disputada" then xp = xp * Pt.DISPUTADA end
		xp = xp * Pt.PorZona(z.mapa) -- (1.9.9, 7: lo que te rinde a ti)
		z.rinde = tope and xp or xp / (llegar + seg)
	end
	sort(zonas, function(a, b)
		if a.rinde ~= b.rinde then return a.rinde > b.rinde end
		return a.mapa < b.mapa
	end)
	return zonas
end

-- Las de la zona y luego las de las zonas de al lado que quedan a la mano (cada grupo, la que más rinde primero; las de al lado, con
-- vecina = true: el desempate por oro no las revuelve con las tuyas).
local function conVecinas(z, zonas, ancla, modo)
	local out, otras = {}, {}
	for _, x in ipairs(z.lista) do out[#out + 1] = x end
	for _, v in ipairs(zonas) do
		for _, x in ipairs(v ~= z and v.lista or {}) do if cerca(ancla, x.c.punto, modo) then otras[#otras + 1] = x end end
	end
	sort(otras, porPeso)
	for _, x in ipairs(otras) do out[#out + 1] = { c = x.c, peso = x.peso, malo = x.malo, vecina = true } end
	return out
end

-- Lo que ya traes y se hace o se entrega por ahí: va primero (no pide lugar en tu registro).
local function lasTuyas(ancla, modo, faccion, nivel, tuyas, fuera)
	local out = {}
	for _, x in ipairs(tuyas) do
		if x.pm.listo and cerca(ancla, x.punto, modo) and x.punto.map ~= fuera or not x.pm.listo and entra(x.pm, ancla, modo, faccion, nivel, fuera) then out[#out + 1] = x.pm end
	end
	return out
end

-- A qué te arriesgas, de verdad: lo que traen las misiones elegidas.
local function riesgosDe(partes, nivel, faccion)
	local r = { elite = 0, alto = 0, caidas = 0, disputada = false, ajena = false }
	for _, pm in ipairs(partes) do
		if not pm.listo and caiste(pm.q.id, pm) then r.caidas = r.caidas + 1 end
		if pm.grupo then r.elite = r.elite + 1 end
		if not pm.listo and M.num(pm.q.level, 0) >= nivel + Pt.ALTO then r.alto = r.alto + 1 end
		local function mirar(p)
			local b = p and p.map and Pt.Bando(p.map)
			if b == "disputada" then r.disputada = true elseif b and Pt.Ajena(b, faccion) then r.ajena = true end
		end
		mirar(pm.dador)
		mirar(pm.fin)
		for _, g in ipairs(pm.objetivos) do mirar(g) end
	end
	return r
end

-- La zona donde se hace casi todo (no la de quien da la primera: esa puede ser una ciudad).
local function zonaDe(partes)
	local n, mejor = {}, nil
	for _, pm in ipairs(partes) do
		for _, p in ipairs(#pm.objetivos > 0 and pm.objetivos or { pm.fin }) do
			local m = p.map
			if m then
				n[m] = (n[m] or 0) + 1
				if not mejor or n[m] > n[mejor] or (n[m] == n[mejor] and m < mejor) then mejor = m end
			end
		end
	end
	return mejor
end

-- 1.9.5 (5): la pone en orden y, si no cabe en `tope` segundos, saca las que menos rinden (de una vez las que sobran, y se
-- mide otra vez); si al final queda hueco, vuelve la mejor de las que salieron. -> { partes, pasos, fin, calc } | nil (ni una cabe)
local function caber(partes, tope, desde, ceder, cupo)
	local costo, buena, dentro = nil, nil, {}
	local todas = partes
	for i, pm in ipairs(partes) do dentro[i] = pm end
	while #dentro > 0 do
		local pasos, fin, calc
		pasos, fin, calc, costo = Cr.EnOrden(dentro, desde, ceder, { cupo = cupo, costo = costo })
		if calc.segundos <= tope then buena = { partes = dentro, pasos = pasos, fin = fin, calc = calc } break end
		local cuentas, l = M.Rinde.Cuentas(calc, desde, costo), {}
		for _, pm in ipairs(dentro) do l[#l + 1] = { pm = pm, c = cuentas[pm.q.id] or {} } end
		sort(l, function(a, b)
			local x, y = a.c.porHora or 0, b.c.porHora or 0
			if x ~= y then return x < y end
			return a.pm.q.id < b.pm.q.id
		end)
		local sobra, salen = calc.segundos - tope, {}
		for _, x in ipairs(l) do
			if sobra <= 0 then break end
			salen[x.pm], sobra = true, sobra - M.num(x.c.seg, 60)
		end
		local quedan = {}
		for _, pm in ipairs(dentro) do if not salen[pm] then quedan[#quedan + 1] = pm end end
		if #quedan == 0 and #dentro > 1 then quedan[1] = l[#l].pm end -- (la que más rinde, a ver si sola cabe)
		dentro = quedan
		ceder()
	end
	if not buena then return nil end
	local hueco, vuelve = tope - buena.calc.segundos, nil
	if hueco >= 300 then
		for _, pm in ipairs(todas) do
			local esta = false
			for _, x in ipairs(buena.partes) do esta = esta or x == pm end
			local x = not esta and M.Rinde.Completa(pm.q.id, pm)
			if x and x.seg <= hueco and (not vuelve or x.total > vuelve.xp) then vuelve = { pm = pm, xp = x.total } end
		end
	end
	if vuelve then
		local mas = { vuelve.pm }
		for _, pm in ipairs(buena.partes) do mas[#mas + 1] = pm end
		local pasos, fin, calc = Cr.EnOrden(mas, desde, ceder, { cupo = cupo, costo = costo })
		if calc.segundos <= tope then buena = { partes = mas, pasos = pasos, fin = fin, calc = calc } end
	end
	return buena
end

-- La posada del final: a Td.POSADA segundos o menos de la última entrega, y dentro del rato.
local function conPosada(b, tope, ceder)
	local Cb = M.CercaBuscar
	local p, seg
	if b.fin and Cb and Cb.Find then p, seg = Cb.Find("innkeeper", nil, b.fin, ceder) end
	if not (type(p) == "table" and p.map and seg and seg <= Td.POSADA and b.calc.segundos + seg <= tope) then return end
	b.pasos[#b.pasos + 1] = H._.pasoNota(L["Descansa"], p.name and format(L["Termina en la posada, con %s"], p.name) or L["Termina en la posada"], p,
		L["Aquí juntas experiencia de descanso mientras no juegas."], nil, seg, 0)
	b.calc.segundos, b.posada = b.calc.segundos + seg, true
end

-- op (1.9.4): { modo = "tranquilo", fuera = mapa } en vez de lo que elegiste; (1.9.5) rato = minutos, sigue
-- porOro (1.9.8): entre misiones parecidas, primero la que más paga. -> la tanda, ¿había empates que cambiarían con el oro?
local function armar(ceder, op, porOro)
	local To = M.TandaOro
	local junta, empates = porOro or To.Junta(), false
	local desde = M.Aqui()
	if not desde then return { porque = L["Aquí adentro no puedo: al salir te la armo."] } end
	local ok, motivo = I.CodexListo()
	if not ok then return { porque = I.TextoMotivo(motivo) } end
	local p, modo, fuera = I.Jugador(), op and op.modo or Pt.Modo(), op and op.fuera
	local nivel, faccion, meta = p.level, p.faction, Td.Meta()
	if not meta then return { porque = L["Ya tienes el nivel más alto."] } end
	local cuantas, cupo = Td.CUANTAS[modo], M.Cupo()
	local rato = op and op.rato or nil
	local tope = rato and rato * 60
	local revisadas = Cr.RevisarAhora(ceder)
	local listas = Vt.Listas() or {}
	ceder()
	local tuyas = loTuyo(desde, modo, faccion, revisadas, listas)
	local zonas = zonasDe(nivel, modo, faccion, cuantas, tuyas, cupo, fuera, tope) -- (con el registro lleno, solo lo que traes)
	ceder()
	local AD = rawget(_G, "AlfaDatos")
	local mejor
	for k = 1, min(Td.ZONAS, #zonas) do
		local z = zonas[k]
		local ancla = z.lista[1] and z.lista[1].c.punto or z.tuyas[1].punto
		local partes, misiones = {}, {}
		local paradas, xp, nuevas, luego, hace = 0, 0, 0, {}, 0
		-- llevas: ya está en tu registro
		local function meter(pm, llevas)
			if #partes >= cuantas or misiones[pm.q.id] ~= nil or paradas + paradasDe(pm) > Td.PARADAS or (not llevas and nuevas >= cupo) then return end
			local da, tarda = completa(pm)
			if tope and hace + tarda > tope then return end -- (ni con las piernas quietas)
			partes[#partes + 1] = pm
			misiones[pm.q.id] = llevas
			paradas, xp, nuevas, hace = paradas + paradasDe(pm), xp + da, nuevas + (llevas and 0 or 1), hace + tarda
		end
		for _, pm in ipairs(lasTuyas(ancla, modo, faccion, nivel, tuyas, fuera)) do
			if not pm.listo and caiste(pm.q.id, pm) then luego[#luego + 1] = { pm, true } else meter(pm, true) end
		end
		local lista = conVecinas(z, zonas, ancla, modo)
		if porOro then To.Desempatar(lista)
		elseif junta and not empates then
			local copia = {}
			for i, x in ipairs(lista) do copia[i] = x end
			empates = To.Desempatar(copia)
		end
		-- (con un rato manda el rato; sin él, hasta juntar lo de tu meta)
		for i = 1, min(Td.MIRAR, #lista) do
			if #partes >= cuantas or nuevas >= cupo or (tope and hace > tope - 60 or not tope and xp >= meta.falta) then break end
			local c = lista[i].c
			local rec, q = AD and AD.Mision and AD.Mision(c.qid), M.BD.Mision(c.qid)
			local pm = q and not (rec and rec.repetible) and not I.EtiquetaMazmorra(c.qid) and I.PasosMision(q, desde, ceder)
			-- (sin saber qué pide, y se entrega ahí mismo: no se sabe qué hacer)
			if pm then pm.q = q end
			if pm and pm.aceptar and pm.dador and (#pm.objetivos > 0 or pm.fin.id ~= pm.dador.id)
				and entra(pm, ancla, modo, faccion, nivel, fuera) then
				if caiste(c.qid, pm) then luego[#luego + 1] = { pm, false } else meter(pm, false) end
			end
			ceder()
		end
		-- 1.9.4 (6): donde ya caíste seguido, solo si queda lugar
		for _, x in ipairs(luego) do if tope or xp < meta.falta then meter(x[1], x[2]) end end
		if tope then -- (1.9.5, 5)
			local b = #partes > 0 and caber(partes, tope, desde, ceder, cupo)
			if b then
				b.xp, b.misiones = 0, {}
				for _, pm in ipairs(b.partes) do b.xp, b.misiones[pm.q.id] = b.xp + completa(pm), misiones[pm.q.id] end
				b.vale = b.xp * Pt.PorZona(z.mapa) -- (1.9.9, 7)
				if not mejor or b.vale > mejor.vale then mejor = b end
				if b.calc.segundos >= tope * Td.LLENA then break end
			end
		else
			if #partes > 0 and (not mejor or #partes > #mejor.partes) then mejor = { partes = partes, misiones = misiones } end
			if mejor and #mejor.partes >= Td.POCAS then break end
		end
	end
	if not mejor and cupo == 0 then return { porque = L["Tu registro está lleno: entrega o deja una misión y te armo la tanda."] } end
	if not mejor and tope and #zonas > 0 then
		return { corto = true, porque = format(L["En %s no alcanzo a llevarte, hacer una y entregarla. Elige más tiempo."], N.Duracion(tope, true)) }
	end
	if not mejor then
		return { porque = modo == "tranquilo" and L["No hay misiones tranquilas de tu nivel a la mano. Prueba Equilibrado o cambia de zona."]
			or L["No encontré misiones de tu nivel a la mano. Prueba en otra zona."] }
	end
	local pasos, _, calc = mejor.pasos, nil, mejor.calc
	-- 1.9.5 (7): vender, reparar y entrenar, si hacen falta, quedan de paso y caben en el rato (Mandados.lua)
	local function dePaso()
		local todas = {}
		for i, pm in ipairs(mejor.partes) do todas[i] = pm end
		return M.Mandados.Meter(todas, desde, ceder, nil, tope)
	end
	local con
	if tope then
		con = dePaso()
		if con then mejor.pasos, mejor.fin, mejor.calc, pasos, calc = con.pasos, con.fin, con.calc, con.pasos, con.calc end
		if not op.sigue then conPosada(mejor, tope, ceder) end
	else
		pasos, _, calc = Cr.EnOrden(mejor.partes, desde, ceder, { cupo = cupo })
		con = #pasos > 0 and dePaso() or nil
		if con then pasos, calc = con.pasos, con.calc end
	end
	if #pasos == 0 then return { porque = L["No encontré misiones de tu nivel a la mano. Prueba en otra zona."] } end
	local total, entregar, enemigos = M.Rinde.XP(mejor.partes)
	return { pasos = pasos, misiones = mejor.misiones, fuera = {}, aparte = {}, claves = { cerca = true }, destinos = H._.destinosDe(pasos),
		md = con and con.md, mdTexto = con and con.texto, sinMedir = calc.sinMedir, seg = calc.segundos, n = #mejor.partes, mapa = zonaDe(mejor.partes), xp = total or 0, entregar = entregar, enemigos = enemigos,
		riesgos = riesgosDe(mejor.partes, nivel, faccion), partes = mejor.partes, nombre = L["Tu tanda"], pagan = To.De(mejor.partes, ceder),
		tanda = { desde = meta.desde, hasta = meta.hasta, modo = modo, rato = rato, posada = mejor.posada } }, empates
end

function Td.Armar(ceder, op)
	local res, empates = armar(ceder, op)
	-- 1.9.9 (8): nada tranquilo: la menos peligrosa (a solas, sin élites), y se dice. No si la pediste tranquila por caer.
	if not res.pasos and not res.corto and Pt.Modo() == "tranquilo" and not (op and op.modo) and M.Cupo() > 0 then
		local con = {}
		for k, v in pairs(op or {}) do con[k] = v end
		con.modo = "equilibrado"
		ceder()
		local otra, e = armar(ceder, con)
		if otra.pasos then res, empates, op, otra.menosMala = otra, e, con, true end
	end
	if not (res.pasos and empates) then return res end
	ceder()
	local elegida = M.TandaOro.Elegir(res, (armar(ceder, op, true)))
	elegida.menosMala = res.menosMala
	return elegida
end

---------------------------------------------------------------------------
-- Pensarla y empezarla
---------------------------------------------------------------------------
local hechas = {}      -- [rato] = { firma, res, desde } (1.9.5: una por rato; Mis misiones y el plan de Inicio pueden pedir distinto)
local pensando = nil   -- la firma de la que se piensa
local empezar = nil    -- { modo, t, op, rato, sigue }: tocaste el botón antes de que estuviera (op: «Otra zona»)
local sinDatos = false -- «Para ti» no pudo leer los datos del mundo

function Td.Rato()
	local r = tonumber(M.Personaje().tandaRato)
	for _, x in ipairs(Td.RATOS) do if x == r then return x end end
	return nil
end
function Td.PonerRato(r)
	M.Personaje().tandaRato = tonumber(r)
	avisar()
end
function Td.Puede() return Td.Meta() ~= nil and M.Aqui() ~= nil end

local function firma(rato, sigue) return tostring(rato or Td.Rato()) .. (sigue and "+" or "") .. "|" .. tostring(Pt.Cuenta()) .. "|" .. Pt.Modo() .. "|" .. I.Jugador().level
	.. "|" .. (M.Muertes and M.Muertes.Revision() or 0) end -- (1.9.4: caíste: lo que conviene pudo cambiar)

-- La que vale ahora: de la misma cuenta, el mismo peligro y el mismo nivel, y pensada desde por aquí.
local function vigente(rato, sigue)
	local hecha = hechas[tostring(rato or Td.Rato()) .. (sigue and "+" or "")]
	if not hecha or hecha.firma ~= firma(rato, sigue) then return nil end
	local aqui = M.Aqui()
	if aqui and hecha.desde and I.Viaje(hecha.desde, aqui) > Td.QUIETO then return nil end
	return hecha
end

-- ¿Se sigue esperando la que pediste? (con otro peligro, o mucho después, ya no se abre sola)
local function esperada()
	local e = empezar
	return e and (e.op or e.modo == Pt.Modo()) and GetTime() - e.t < Td.ESPERA or false
end

local function enMarcha()
	local r = H._.ruta()
	return r and r.tanda and H._.laMia() and r or nil
end

local function salir(res)
	H._.instalarLuego(res, function(ok, por)
		if not ok then H._.alFallar(por)
		elseif N.MedidaVersion then N.MedidaVersion.Sumar("te") end -- (1.9.4: tandas empezadas, tools/leer_juego.py)
		hechas = {} -- (la siguiente se piensa desde donde acabes)
		avisar()
	end)
end

-- 1.9.4 (6): la de «Otra zona»: se arma aparte y se abre sola (fue tu clic); si no hay nada tranquilo, la guía de tu nivel.
local function salidaDeSiempre() if type(N.SalidaPeligro) == "function" then N.SalidaPeligro() end end
local function pedirOtra()
	local op = empezar.op
	T.Lanzar("hacer:tanda", function(ceder) return Td.Armar(ceder, op) end, function(res)
		pensando, empezar = nil, nil
		if res and res.pasos then salir(res)
		elseif op.sigo then H._.alFallar(L["No encontré otra mejor a la mano: sigue con la que llevas."])
		else salidaDeSiempre() end
		avisar()
	end)
end
-- 1.9.5 (8)
function Td.Lenta()
	local r = enMarcha()
	local va = r and M.Prometido.Va()
	if not va or va.s < Td.LENTA or va.hecho <= 0 or va.hecho >= va.s / 2 then return nil end
	va.queda = r.tanda.rato and floor(r.tanda.rato - va.s / 60) or nil
	if va.queda and va.queda < Td.QUEDA then return nil end
	va.porque = va.caidas >= 2 and format(L["Caíste %d veces."], va.caidas)
		or va.viaje and va.viaje > va.s / 2 and L["Más de la mitad del rato se fue en viajes."] or nil
	return va
end
function Td.Otra()
	local r, aqui = enMarcha(), M.Aqui()
	if enCombate() then
		M.TrasPelea(L["Tu tanda"], "tanda", Td.Otra, "hago")
		return false
	end
	if not r or not aqui or not Td.Meta() or sinDatos then return false end
	local va = M.Prometido.Va()
	empezar = { modo = Pt.Modo(), t = GetTime(), op = { fuera = aqui.map, sigo = true,
		rato = r.tanda.rato and max(Td.QUEDA, floor(r.tanda.rato - (va and va.s or 0) / 60)) or nil } }
	if Pt.Estado() == "listo" then pedirOtra() else Pt.Pedir() end
	return true
end
function Td.OtraZona(mapa)
	local aqui = M.Aqui()
	if enCombate() or not aqui or not Td.Meta() or sinDatos then return false end
	empezar = { modo = "tranquilo", t = GetTime(), op = { modo = "tranquilo", fuera = tonumber(mapa) or aqui.map } }
	if Pt.Estado() == "listo" then pedirOtra() else Pt.Pedir() end
	return true
end
AlfaRuta.OtraZona = Td.OtraZona
AlfaRuta.Tanda = Td -- (1.9.5: el plan de Inicio la usa: Puede, Pedir, Estado y Empezar)
function Td.Esperando() return esperada() end

function Td.Pedir(rato, sigue)
	if esperada() then
		if empezar.op then return end -- (se está armando la que pediste)
		rato, sigue = empezar.rato, empezar.sigue
	end
	if enCombate() then N.FueraDeCombate("rutas.tanda", avisar) return end -- (la página a la vista la vuelve a pedir)
	if enMarcha() or Pt.Estado() ~= "listo" or not Td.Meta() then return end
	rato = rato or Td.Rato()
	local f, desde = firma(rato, sigue), M.Aqui()
	if vigente(rato, sigue) or (pensando == f and T.Corriendo("hacer:tanda")) then return end
	pensando = f
	T.Lanzar("hacer:tanda", function(ceder) return Td.Armar(ceder, { rato = rato, sigue = sigue }) end, function(res)
		pensando = nil
		local hecha = { firma = f, desde = desde, res = res or { porque = L["No pude armar tu ruta. Prueba otra vez."] } }
		hechas[tostring(rato) .. (sigue and "+" or "")] = hecha
		local abrir = esperada()
		if abrir and firma(empezar.rato, empezar.sigue) ~= f then return Td.Pedir() end -- (se pensaba otro rato: ahora el que pediste)
		empezar = nil
		if abrir then
			if hecha.res.pasos then return salir(hecha.res) end
			H._.alFallar(hecha.res.porque)
		end
		avisar()
		N.Emitir("ALFA_TANDA") -- (1.9.5: el plan de Inicio dice la suya)
	end)
end

function Td.Empezar(rato, sigue)
	if type(rato) ~= "number" then rato, sigue = nil, nil end -- (puesta tal cual en un botón, recibe el botón)
	if enCombate() then
		M.TrasPelea(L["Tu tanda"], "tanda", function() Td.Empezar(rato, sigue) end, "hago")
		return false
	end
	if enMarcha() then return false end
	local hecha = vigente(rato, sigue)
	if hecha then
		if not hecha.res.pasos then H._.alFallar(hecha.res.porque) return false end
		salir(hecha.res)
		return true
	end
	if not Td.Meta() then return false end
	empezar = { modo = Pt.Modo(), t = GetTime(), rato = rato or Td.Rato(), sigue = sigue }
	-- (si «Para ti» no está al día —subiste de nivel en la pelea—, primero ella: al terminar avisa y se sigue abajo)
	if Pt.Estado() == "listo" then Td.Pedir() else Pt.Pedir() end
	avisar()
	return true
end

M.Escuchar("PARATI", function()
	local e = Pt.Estado()
	if e == "datos" then sinDatos = true elseif e == "listo" then sinDatos = false end
	if not empezar then return end
	if not esperada() then empezar = nil
	elseif e == "listo" then
		if not empezar.op then Td.Pedir() elseif not T.Corriendo("hacer:tanda") then pedirOtra() end
	elseif e == "datos" or e == "lugar" then
		local otra = empezar.op
		empezar = nil
		if otra and otra.sigo then return H._.alFallar(L["No encontré otra mejor a la mano: sigue con la que llevas."]) end
		if otra then return salidaDeSiempre() end
		H._.alFallar(Td.Estado().texto)
	end
end)

function Td.Olvidar() hechas, pensando, empezar, sinDatos = {}, nil, nil, false end -- (el banco)
function Td.Hecha(rato, sigue) return (vigente(rato, sigue) or {}).res end -- (la de ahora)

---------------------------------------------------------------------------
-- Lo que se dice
---------------------------------------------------------------------------
function Td.TextoRiesgo(r)
	local l = {}
	if r.elite > 0 then l[#l + 1] = M.Plural(r.elite, L["%d misión de élite o de grupo"], L["%d misiones de élite o de grupo"]) end
	if r.alto > 0 then l[#l + 1] = M.Plural(r.alto, L["%d misión de nivel alto"], L["%d misiones de nivel alto"]) end
	if (r.caidas or 0) > 0 then l[#l + 1] = M.Plural(r.caidas, L["%d misión donde ya caíste"], L["%d misiones donde ya caíste"]) end
	if r.ajena then l[#l + 1] = L["territorio del otro bando"] end
	if r.disputada then l[#l + 1] = L["zona disputada, puede haber jugadores del otro bando"] end
	if #l == 0 then return L["Sin élites, sin nivel alto y fuera de zonas disputadas."] end
	return format(L["Te arriesgas a: %s."], concat(l, ", "))
end

function Td.Estado(rato, sigue)
	local meta = Td.Meta()
	if not meta then return nil end
	local titulo = format(L["Del nivel %d al %d: te faltan %s XP"], meta.desde, meta.hasta, M.Miles(meta.falta))
	if enMarcha() then
		local va = H.Ruta()
		return { estado = "marcha", titulo = titulo, texto = va and format(L["Tu tanda va en marcha: parada %d de %d."], va.i, va.total) or nil }
	end
	if not M.Aqui() then return { estado = "nada", titulo = titulo, texto = L["Aquí adentro no puedo: al salir te la armo."] } end
	local res = Td.Hecha(rato, sigue)
	if not res and sinDatos and not enCombate() then
		return { estado = "nada", titulo = titulo, texto = L["Alfa_Datos no está cargado. Revisa que esté prendido en la lista de addons."] }
	end
	if not res then
		return { estado = "pensando", titulo = titulo, texto = enCombate() and L["En plena pelea no busco nada: en cuanto termines, te digo."] or L["Escogiendo tus misiones…"] }
	end
	if not res.pasos then return { estado = "nada", titulo = titulo, texto = res.porque } end
	local cuantas, zona = M.Plural(res.n, L["%d misión"], L["%d misiones"]), M.Zona(res.mapa) or L["tu zona"]
	local xp = M.Rinde.Texto(res.xp, res.entregar, res.enemigos)
	return { estado = "lista", titulo = titulo, res = res, riesgo = (res.menosMala and L["No hay nada tranquilo a la mano: es la menos peligrosa."] .. " " or "") .. Td.TextoRiesgo(res.riesgos),
		corto = format(xp and L["%s en %s: unos %s XP, unos %s"] or L["%s en %s: %s XP, unos %s"], cuantas, zona, M.Miles(res.xp), M.Minutos(res.seg)),
		texto = (xp and format(L["%s en %s, unos %s."], cuantas, zona, M.Minutos(res.seg)) .. " " .. xp or format(L["%s en %s: %s XP al entregarlas, unos %s."], cuantas, zona, M.Miles(res.xp), M.Minutos(res.seg)))
			.. (res.mdTexto and " " .. format(L["De paso: %s."], res.mdTexto) or ""), -- (1.9.5, 7)
		oro = M.TandaOro.Texto(res.pagan), oroCorto = M.TandaOro.Corto(res.pagan), -- (1.9.8, 7)
		tuZona = Pt.TextoZona(res.mapa), -- (1.9.9, 7)
		posada = res.tanda.posada and L["Acabas en una posada."] or nil }
end

-- 1.9.5 (5): la parada de la posada se marca sola al descansar (si ya no te falta nada antes).
local function alDescansar()
	local r = enMarcha()
	local va = r and r.tanda.posada and H.Ruta()
	if va and va.i == va.total and N.SiJuego(rawget(_G, "IsResting")) then H._.marcar(H._.laMia(), { [""] = true }) end
end
N.Evento("PLAYER_UPDATE_RESTING", alDescansar)
N.Escuchar("ALFA_GUIA_PASO", function() if enMarcha() then N.UnaSiNo("rutas.tanda.posada", 1, alDescansar) end end)

function Td.AlAcabar(fue)
	if N.MedidaVersion then N.MedidaVersion.Sumar("ta") end
	local meta = Td.Meta()
	-- 1.9.5 (5): si era parte del plan de Inicio, ese mismo aviso dice lo que sigue (y su botón te lleva)
	local In = rawget(_G, "AlfaInicio")
	local sig = type(In) == "table" and In.TrasTanda and In.TrasTanda() or nil
	if sig then
		return M.Aviso(L["¡Listo! Acabaste tu tanda"], fue and fue .. "\n" .. sig.texto or sig.texto,
			{ lobo = "aullando", tono = "exito", accion = sig.alClic and { texto = L["Llévame"], alClic = sig.alClic } or nil })
	end
	local falta = meta and format(L["Del nivel %d al %d: te faltan %s XP"], meta.desde, meta.hasta, M.Miles(meta.falta)) or nil
	M.Aviso(L["¡Listo! Acabaste tu tanda"], fue and (falta and fue .. "\n" .. falta or fue) or falta,
		{ lobo = "aullando", tono = "exito", accion = meta and { texto = L["Ver la siguiente"], alClic = Pt.AbrirNivel } or nil })
end
