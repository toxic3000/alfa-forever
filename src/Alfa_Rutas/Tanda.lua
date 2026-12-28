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
--   M.Tanda.Estado() -> { estado = "pensando" | "nada" | "lista" | "marcha", titulo, texto, riesgo } | nil
--   M.Tanda.Empezar() -> bool      la abre como «Tu ruta»
--   M.Tanda.Armar(ceder) -> { pasos, misiones, xp, riesgos, ... } | { porque }     (dentro de una tarea; el banco)
--   M.Tanda.AlAcabar()             el aviso del final (lo llama Hacer.lua)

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
local function cerca(a, b) return not (b and b.map) or I.Viaje(a, b) <= Td.RADIO[Pt.Modo()] end

-- ¿Esta misión, ya con sus lugares, entra? (todo a la mano de `ancla`, y sin lo que el peligro elegido evita)
local function entra(pm, ancla, modo, faccion, nivel)
	if pm.dentro or pm.sinCargar or (pm.grupo and modo ~= "arriesgado") then return false end
	if not cerca(ancla, pm.fin) or (pm.dador and not cerca(ancla, pm.dador)) then return false end
	local calma = modo == "tranquilo"
	if calma and (Pt.Ajena(Pt.Bando(pm.fin.map), faccion) or M.num(pm.q and pm.q.level, 0) > nivel + Pt.TECHO.tranquilo) then return false end
	for _, g in ipairs(pm.objetivos) do
		if not cerca(ancla, g) or (calma and g.map and Pt.Ajena(Pt.Bando(g.map), faccion)) then return false end
	end
	return true
end

local function paradasDe(pm) return pm.listo and 1 or #pm.objetivos + 2 end

-- Las zonas con candidatas, la que más rinde primero (lo que dan sus mejores entre llegar y hacerlas).
local function zonasDe(nivel, modo, faccion, cuantas)
	local de, zonas = {}, {}
	for _, c in ipairs(Pt.Candidatos() or {}) do
		if c.que == "ya" and not c.gris and (c.xp or 0) > 0 and c.seg < I.LEJOS and Pt.Cabe(c, nivel, modo, faccion) and Pt.Libre(c) then
			local z = de[c.punto.map]
			if not z then
				z = { mapa = c.punto.map, lista = {} }
				de[z.mapa], zonas[#zonas + 1] = z, z
			end
			z.lista[#z.lista + 1] = { c = c, peso = Pt.Peso(c, nivel, modo) }
		end
	end
	for _, z in ipairs(zonas) do
		sort(z.lista, function(a, b)
			if a.peso ~= b.peso then return a.peso > b.peso end
			return a.c.qid < b.c.qid
		end)
		local xp, seg, llegar = 0, 0, I.LEJOS
		for i = 1, min(cuantas, #z.lista) do
			local c = z.lista[i].c
			xp, seg, llegar = xp + c.xp, seg + (c.esf or 60) + 60, min(llegar, c.seg)
		end
		if modo == "tranquilo" and Pt.Bando(z.mapa) == "disputada" then xp = xp * Pt.DISPUTADA end
		z.rinde = xp / (llegar + seg)
	end
	sort(zonas, function(a, b)
		if a.rinde ~= b.rinde then return a.rinde > b.rinde end
		return a.mapa < b.mapa
	end)
	return zonas
end

-- Las de la zona y luego las de las zonas de al lado que quedan a la mano (cada grupo, la que más rinde primero).
local function conVecinas(z, zonas, ancla)
	local out, otras = {}, {}
	for _, x in ipairs(z.lista) do out[#out + 1] = x end
	for _, v in ipairs(zonas) do
		for _, x in ipairs(v ~= z and v.lista or {}) do if cerca(ancla, x.c.punto) then otras[#otras + 1] = x end end
	end
	sort(otras, function(a, b)
		if a.peso ~= b.peso then return a.peso > b.peso end
		return a.c.qid < b.c.qid
	end)
	for _, x in ipairs(otras) do out[#out + 1] = x end
	return out
end

-- Lo que ya traes y se hace o se entrega por ahí: va primero (no pide lugar en tu registro).
local function lasTuyas(ancla, modo, faccion, nivel, revisadas, listas)
	local out = {}
	for _, it in ipairs(listas) do
		if it.p and it.p.map and cerca(ancla, it.p) then
			out[#out + 1] = H._.parteEntrega(it)
		end
	end
	local marcas = M.Personaje().marcas
	for _, it in ipairs(revisadas) do
		if it.enLog and it.pm and not it.listo and not it.fallida and not it.despues and not marcas[it.id] and entra(it.pm, ancla, modo, faccion, nivel) then
			out[#out + 1] = it.pm
		end
	end
	return out
end

-- A qué te arriesgas, de verdad: lo que traen las misiones elegidas.
local function riesgosDe(partes, nivel, faccion)
	local r = { elite = 0, alto = 0, disputada = false, ajena = false }
	for _, pm in ipairs(partes) do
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

function Td.Armar(ceder)
	local desde = M.Aqui()
	if not desde then return { porque = L["Aquí adentro no puedo: al salir te la armo."] } end
	local ok, motivo = I.CodexListo()
	if not ok then return { porque = I.TextoMotivo(motivo) } end
	local p, modo = I.Jugador(), Pt.Modo()
	local nivel, faccion, meta = p.level, p.faction, Td.Meta()
	if not meta then return { porque = L["Ya tienes el nivel más alto."] } end
	local cuantas, cupo = Td.CUANTAS[modo], M.Cupo()
	local zonas = zonasDe(nivel, modo, faccion, cuantas)
	ceder()
	local revisadas = Cr.RevisarAhora(ceder)
	local listas = Vt.Listas() or {}
	ceder()
	local AD = rawget(_G, "AlfaDatos")
	local mejor
	for k = 1, min(Td.ZONAS, #zonas) do
		local z = zonas[k]
		local ancla = z.lista[1].c.punto
		local partes, misiones = lasTuyas(ancla, modo, faccion, nivel, revisadas, listas), {}
		while #partes > cuantas do partes[#partes] = nil end
		local paradas, xp, nuevas = 0, 0, 0
		for _, pm in ipairs(partes) do
			misiones[pm.q.id] = true
			paradas, xp = paradas + paradasDe(pm), xp + M.num(M.XPMision(pm.q.id), 0)
		end
		local lista = conVecinas(z, zonas, ancla)
		for i = 1, min(Td.MIRAR, #lista) do
			if #partes >= cuantas or nuevas >= cupo or xp >= meta.falta then break end
			local c = lista[i].c
			local rec, q = AD and AD.Mision and AD.Mision(c.qid), M.BD.Mision(c.qid)
			local pm = q and not (rec and rec.repetible) and not I.EtiquetaMazmorra(c.qid) and I.PasosMision(q, desde, ceder)
			-- (sin saber qué pide, y se entrega ahí mismo: no se sabe qué hacer)
			if pm then pm.q = q end
			if pm and pm.aceptar and pm.dador and (#pm.objetivos > 0 or pm.fin.id ~= pm.dador.id)
				and entra(pm, ancla, modo, faccion, nivel) and paradas + paradasDe(pm) <= Td.PARADAS then
				partes[#partes + 1] = pm
				misiones[c.qid] = false
				paradas, xp, nuevas = paradas + paradasDe(pm), xp + (c.xp or 0), nuevas + 1
			end
			ceder()
		end
		if #partes > 0 and (not mejor or #partes > #mejor.partes) then mejor = { partes = partes, misiones = misiones } end
		if mejor and #mejor.partes >= Td.POCAS then break end
	end
	if not mejor then
		return { porque = modo == "tranquilo" and L["No hay misiones tranquilas de tu nivel a la mano. Prueba Equilibrado o cambia de zona."]
			or L["No encontré misiones de tu nivel a la mano. Prueba en otra zona."] }
	end
	local pasos, _, calc = Cr.EnOrden(mejor.partes, desde, ceder, { cupo = cupo })
	if #pasos == 0 then return { porque = L["No encontré misiones de tu nivel a la mano. Prueba en otra zona."] } end
	return { pasos = pasos, misiones = mejor.misiones, fuera = {}, aparte = {}, claves = { cerca = true }, destinos = H._.destinosDe(pasos),
		sinMedir = calc.sinMedir, seg = calc.segundos, n = #mejor.partes, mapa = zonaDe(mejor.partes), xp = M.Rinde.XP(mejor.partes) or 0,
		riesgos = riesgosDe(mejor.partes, nivel, faccion), partes = mejor.partes, nombre = L["Tu tanda"],
		tanda = { desde = meta.desde, hasta = meta.hasta, modo = modo } }
end

---------------------------------------------------------------------------
-- Pensarla y empezarla
---------------------------------------------------------------------------
local hecha = nil      -- { firma, res }
local pensando = nil   -- la firma de la que se piensa
local empezar = false  -- tocaste el botón antes de que estuviera

local function firma() return tostring(Pt.Cuenta()) .. "|" .. Pt.Modo() .. "|" .. I.Jugador().level end

local function enMarcha()
	local r = H._.ruta()
	return r and r.tanda and H._.laMia() and r or nil
end

local function salir(res)
	H._.instalarLuego(res, function(ok, por)
		if not ok then H._.alFallar(por) end
		hecha = nil -- (la siguiente se piensa desde donde acabes)
		avisar()
	end)
end

function Td.Pedir()
	if enCombate() or enMarcha() or Pt.Estado() ~= "listo" or not Td.Meta() then return end
	local f = firma()
	if (hecha and hecha.firma == f) or (pensando == f and T.Corriendo("hacer:tanda")) then return end
	pensando = f
	T.Lanzar("hacer:tanda", Td.Armar, function(res)
		pensando = nil
		hecha = { firma = f, res = res or { porque = L["No pude armar tu ruta. Prueba otra vez."] } }
		if empezar then
			empezar = false
			if hecha.res.pasos then return salir(hecha.res) end
			H._.alFallar(hecha.res.porque)
		end
		avisar()
	end)
end

function Td.Empezar()
	if enCombate() then
		M.TrasPelea(L["Tu tanda"], "tanda", Td.Empezar, "hago")
		return false
	end
	if enMarcha() then return false end
	if hecha and hecha.firma == firma() then
		if not hecha.res.pasos then return false end
		salir(hecha.res)
		return true
	end
	empezar = true
	Td.Pedir()
	if not T.Corriendo("hacer:tanda") then empezar = false return false end
	return true
end

function Td.Olvidar() hecha, pensando, empezar = nil, nil, false end -- (el banco)
function Td.Hecha() return hecha and hecha.firma == firma() and hecha.res or nil end -- (la de ahora)

---------------------------------------------------------------------------
-- Lo que se dice
---------------------------------------------------------------------------
function Td.TextoRiesgo(r)
	local l = {}
	if r.elite > 0 then l[#l + 1] = M.Plural(r.elite, L["%d misión de élite o de grupo"], L["%d misiones de élite o de grupo"]) end
	if r.alto > 0 then l[#l + 1] = M.Plural(r.alto, L["%d misión de nivel alto"], L["%d misiones de nivel alto"]) end
	if r.ajena then l[#l + 1] = L["territorio del otro bando"] end
	if r.disputada then l[#l + 1] = L["zona disputada, puede haber jugadores del otro bando"] end
	if #l == 0 then return L["Sin élites, sin nivel alto y fuera de zonas disputadas."] end
	return format(L["Te arriesgas a: %s."], concat(l, ", "))
end

function Td.Estado()
	local meta = Td.Meta()
	if not meta then return nil end
	local titulo = format(L["Del nivel %d al %d: te faltan %s XP"], meta.desde, meta.hasta, M.Miles(meta.falta))
	if enMarcha() then
		local va = H.Ruta()
		return { estado = "marcha", titulo = titulo, texto = va and format(L["Tu tanda va en marcha: parada %d de %d."], va.i, va.total) or nil }
	end
	local res = Td.Hecha()
	if not res then
		return { estado = "pensando", titulo = titulo, texto = enCombate() and L["En plena pelea no busco nada: en cuanto termines, te digo."] or L["Escogiendo tus misiones…"] }
	end
	if not res.pasos then return { estado = "nada", titulo = titulo, texto = res.porque } end
	return { estado = "lista", titulo = titulo, riesgo = Td.TextoRiesgo(res.riesgos),
		texto = format(L["%s en %s: %s XP al entregarlas, unos %s."], M.Plural(res.n, L["%d misión"], L["%d misiones"]),
			M.Zona(res.mapa) or L["tu zona"], M.Miles(res.xp), M.Minutos(res.seg)) }
end

function Td.AlAcabar()
	local meta = Td.Meta()
	M.Aviso(L["¡Listo! Acabaste tu tanda"], meta and format(L["Del nivel %d al %d: te faltan %s XP"], meta.desde, meta.hasta, M.Miles(meta.falta)) or nil,
		{ lobo = "aullando", tono = "exito", accion = meta and { texto = L["Ver la siguiente"], alClic = function() N.Abrir("parati") end } or nil })
end
