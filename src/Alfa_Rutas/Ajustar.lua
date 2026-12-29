-- Alfa - Rutas: «Tu ruta» se acomoda sola (1.7.0, R3 y R4). toxic3000 / La Jauría. GPL-3.0.
--
-- La ruta se arma una vez con el orden que menos tarda (Hacer.lua); en el camino cambian cosas: tomas
-- otra misión, una queda lista antes de tiempo, saltas una parada o llegas a otra zona. Al pasar algo
-- así, Alfa vuelve a ordenar lo que falta desde donde estás, en el fondo, y:
--   * solo cambia el orden si ahorra CAMBIA segundos o más (que no te maree por nada);
--   * lo que estás haciendo no se mueve;
--   * una misión que tomas en el camino (o que terminas sin que fuera parte de la ruta) entra sola si pediste
--     «misiones cerca» y te suma poco; si no, se ofrece en una línea con los minutos que suma (y tú dices);
--   * lo que ya hiciste, dejaste o saltaste no regresa, ni lo lejano a lo que dijiste que no;
--   * lo que se ofrece dice siempre los minutos de ahora, de lo que menos suma a lo que más; lo que entregaste por tu
--     cuenta o dejaste sale de la lista, y lo que ya queda cerca de tu camino entra solo (la cuenta es H._.repartir).
--   * (1.7.2, 13) una misión por tomar que da poco por lo que tarda (Rinde.lua) se ofrece al final de todo lo demás, con
--     sus minutos y su experiencia; si la tomas por tu cuenta, ya es tuya y entra como cualquiera.
--
--   H.Ajustar()        pedirlo (se junta: corre a los 2 s del último cambio, nunca en combate ni volando)
--   H.Oferta() -> nil | { clave, texto, icono, si, alSi, alNo }    lo que se ofrece ahora (Rastreador.lua)
--   H.Sumar(oferta)    meterla a la ruta

local ADDON, M = ...
local L, N = M.L, M.N
local I, T, P, Cr, Vt, H = M.Indice, M.Tareas, M.Plan, M.Cerrar, M.Vuelta, M.Hacer
local ruta, laMia, enMinutos = H._.ruta, H._.laMia, H._.enMinutos

local ipairs, pairs, next, format, sort, min = ipairs, pairs, next, string.format, table.sort, math.min

local CAMBIA = 45      -- segundos: menos que esto no vale cambiarte el orden
local ENTRA_SOLA = 300 -- segundos de camino de más: hasta aquí, una que tomaste entra sin preguntar
local AQUI = 60        -- segundos: así de cerca de su parada, lo que ya empezaste no se deja a medias
local VOLANDO = 5      -- segundos: cada cuánto mira si ya bajaste del grifo (desde el aire no se piensa la ruta)

local function CP() return N.Cliente end
local function enCombate() return InCombatLockdown and InCombatLockdown() or false end
local function enVuelo() return CP().EnVuelo and CP().EnVuelo() or false end

-- Lo que falta de la ruta, de sus pasos y de cómo va cada uno. Una misión de la que saltaste algo ya no vuelve.
-- -> hechos (pasos), faltan (pasos), cola (el paso de oro, siempre al final), saltadas = { [qid] = true }
local function comoVa(pasos)
	local hechos, faltan, cola, saltadas = {}, {}, {}, {}
	for i, s in ipairs(pasos) do
		local e = M.Guia.EstadoPaso(i)
		if e ~= "vivo" and e ~= "pendiente" then
			hechos[#hechos + 1] = s
			for _, g in ipairs(e == "omitido" and s.goals or {}) do if g.quest then saltadas[g.quest] = true end end
		elseif s.objetivos and not s.objetivos[1].mandado then
			cola[#cola + 1] = s
		else
			faltan[#faltan + 1] = s
		end
	end
	return hechos, faltan, cola, saltadas
end

-- Las misiones (y mandados) que faltan, como están ahora -> partes | nil (de alguna no hay datos: mejor no tocar nada)
local function loQueFalta(r, faltan, saltadas, desde, ceder)
	local Cp = CP()
	local partes, vistas, listas, sitios = {}, {}, {}, {}
	for _, it in ipairs(Vt.Listas() or {}) do listas[it.qid] = it end
	for _, s in ipairs(faltan) do -- (dónde ibas a hacer cada cosa: no cambia solo porque caminaste)
		for _, g in ipairs(s.goals or {}) do if g.quest and g.oi and g.map then sitios[g.quest .. ":" .. g.oi] = g end end
	end
	local lejos = {} -- (se hacen aquí; su entrega se ofrece aparte, o ya dijiste que no)
	for _, o in ipairs(r.aparte or {}) do for _, q in ipairs(o.misiones) do lejos[q] = true end end
	for q in pairs(r.no or {}) do lejos[q] = true end
	local bien = true
	local function meter(q)
		if vistas[q] or saltadas[q] or r.misiones[q] == nil or I.Hecha(q) then return end
		vistas[q] = true
		local lista = Cp.ListaParaEntregar(q) and listas[q]
		local pm
		if lista and lista.p then
			pm = H._.parteEntrega(lista)
		else
			local d = M.BD.Mision(q)
			pm = d and I.PasosMision(d, desde)
			if not pm then bien = false return end
			pm.q = d
			for _, g in ipairs(pm.objetivos) do
				local s = g.map and sitios[q .. ":" .. (g.oi or 0)]
				if s and not (s.map == g.map and s.x == g.x and s.y == g.y) then
					g.from, g.fromId, g.fromKind = s.from, s.fromId, s.fromKind
					I.Mover(g, s)
				end
			end
		end
		pm.sinEntregar = lejos[q]
		partes[#partes + 1] = pm
		ceder()
	end
	for _, s in ipairs(faltan) do
		local conMision = false
		for _, g in ipairs(s.goals or {}) do if g.quest then conMision = true meter(g.quest) end end
		if not conMision then
			local g = (s.goals or s.objetivos)[1]
			partes[#partes + 1] = { q = { id = s.mid or -#partes - 1 }, antes = s.antes, objetivos = {}, listo = true, paso = s, segundos = s.hace or H._.MANDADO_SEG,
				fin = { map = g.map or g.mapa, x = g.x, y = g.y, f = g.f or g.marco } }
		end
	end
	for _, q in ipairs(r.sumar or {}) do meter(q) end -- (las que acabas de sumar: H.Sumar)
	for _, pm in ipairs(M.Mandados.PorSumar()) do partes[#partes + 1] = pm end -- (1.9.5: y vender, reparar o entrenar)
	return bien and partes or nil
end

-- El orden que ya llevabas, en las paradas de ahora (las nuevas, sin lugar todavía).
local function ordenDeAntes(paradas, faltan)
	local pos, n = {}, 0
	local function anota(k) pos[k] = pos[k] or n end
	for _, s in ipairs(faltan) do
		n = n + 1
		pos[s] = n
		for _, g in ipairs(s.goals or {}) do
			n = n + 1
			if g.quest then
				if g.t == "accept" then anota("A" .. g.quest)
				elseif g.t == "turnin" then anota("T" .. g.quest)
				else anota("O" .. g.quest .. ":" .. (g.oi or 0)) anota("O" .. g.quest) end
			end
		end
	end
	local donde, orden = {}, {}
	for i, s in ipairs(paradas) do
		local q = s.pm.q.id
		local p = s.pm.paso and pos[s.pm.paso]
		for _, g in ipairs(s.metas or {}) do -- (cada parte de una misión, en su lugar)
			local x = pos["O" .. q .. ":" .. (g.oi or 0)]
			if x then p = p and min(p, x) or x end
		end
		p = p or pos[(s.tipo == "Q" and "A" or s.tipo) .. q]
		donde[i] = p
		if p then orden[#orden + 1] = i end
	end
	sort(orden, function(a, b)
		if donde[a] ~= donde[b] then return donde[a] < donde[b] end
		return a < b
	end)
	return M.Optimo.Cumple(orden, paradas) and orden or nil
end

-- La parada en la que estás (en su lugar, y ya llevas algo de lo que pide): no se mueve de primera.
local function fijarLaDeAhora(paradas, desde)
	local k, v = M.Guia.PasoVivo()
	local meta = k and v.actual and v.objetivos[v.actual]
	if not (meta and meta.mision and meta.parte and meta.avance and meta.avance.cur > 0) then return end
	local aqui
	for i, s in ipairs(paradas) do
		for _, g in ipairs(s.tipo == "O" and s.pm.q.id == meta.mision and s.metas or {}) do
			if g.oi == meta.parte and I.Viaje(desde, s.inP) <= AQUI then aqui = i end
		end
	end
	if not aqui or #paradas[aqui].deps > 0 then return end
	paradas[aqui].fija = true
	for i, s in ipairs(paradas) do if i ~= aqui then s.deps[#s.deps + 1] = aqui end end
end

-- Los pasos que faltan, otra vez -> { pasos, seg, camino, cambio = segundos que ahorra | nil, deshacer (Cr.EnOrden) }
local function acomodar(partes, faltan, desde, ceder)
	local paradas = P.Paradas(partes, Cr.FINAS)
	fijarLaDeAhora(paradas, desde)
	M.Mandados.Atar(paradas) -- (1.9.5: lo que se junta, después de vender)
	local pasos, _, calc, _, deshacer = Cr.EnOrden(partes, desde, ceder, { paradas = paradas, cupo = M.Cupo(), cambia = CAMBIA, antes = function(_, costo)
		local antes = ordenDeAntes(paradas, faltan)
		if not antes or #M.Optimo.Meter(antes, paradas, desde, costo) < #paradas or not M.Optimo.Cumple(antes, paradas) then return nil end
		return antes, M.Optimo.Segundos(antes, paradas, desde, costo)
	end })
	return { pasos = pasos, seg = calc.segundos, camino = calc.camino, cambio = calc.ahorra, deshacer = deshacer }
end

-- Una ruta a medias de antes de la 1.7.0 no trae lo que ya llevabas al salir: se anota en cuanto hay diario. (Si no, al
-- actualizar parecías haber tomado todo tu diario, y te lo iba ofreciendo misión por misión.)
local function recordarDiario()
	local r = ruta()
	if not r or r.habia then return end
	local t = H._.loQueTraes()
	if next(t) then r.habia = t end
end

-- Las que tomaste después de salir y las que ya llevabas y quedaron listas en el camino: la ruta no las conoce. (Las
-- que se ofrecían, también: se miran cada vez, desde donde estás.)
local function tomadas(r, desde, ceder)
	local out, lejos, habia = {}, {}, r.habia or {}
	for _, o in ipairs(r.aparte or {}) do for _, q in ipairs(o.tomada and {} or o.misiones) do lejos[q] = true end end
	for _, q in ipairs(H._.misDelDiario()) do
		local nueva = habia[q] == nil or habia[q] == 1 and CP().ListaParaEntregar(q)
		if r.misiones[q] == nil and nueva and not (r.no or {})[q] and not lejos[q] then
			local it = Cr.RevisarUna(q, desde)
			if it.pm and not it.despues and not it.fallida and (it.listo or not it.otraZona or M.num(it.viaje, I.LEJOS) <= H._.CERCA_SEG) then
				if it.listo then it.pm.listo = true end
				out[#out + 1] = it
			end
			ceder()
		end
	end
	return out
end

-- Una que se ofrecía y ya no está: la entregaste por tu cuenta o la dejaste. (Una nueva que aún no tomas, sigue.)
local function seFue(r, q) return I.Hecha(q) or r.misiones[q] ~= false and not CP().EnMision(q) end

-- Lo lejano que no va en la ruta, junto por zona: lo que se ofrecía (menos lo que entregaste o dejaste) y lo nuevo.
-- -> zonas (lo que ya se puede llevar), esperan (a esas aún les falta algo que saltaste)
local function lejanas(r, nuevas, partes, listas)
	local hay = {}
	for _, pm in ipairs(partes) do if pm.sinEntregar then hay[pm.q.id] = true end end
	for _, it in ipairs(listas) do if it.p then hay[it.qid] = true end end
	local zonas, esperan = {}, {}
	local de = { [zonas] = {}, [esperan] = {} }
	for _, l in ipairs({ r.aparte or {}, nuevas }) do
		for _, o in ipairs(l) do
			for _, q in ipairs(o.tomada and {} or o.misiones) do
				if not seFue(r, q) then
					local a, mapa = hay[q] and zonas or esperan, o.mapa or 0
					local z = de[a][mapa]
					if not z then
						z = { misiones = {}, mapa = o.mapa, seg = o.seg, callada = true }
						de[a][mapa], a[#a + 1] = z, z
					end
					z.misiones[#z.misiones + 1], z.callada = q, z.callada and o.callada
				end
			end
		end
	end
	return zonas, esperan
end

-- ¿Son los mismos pasos, en el mismo orden?
local function firma(pasos)
	local l = {}
	for i, s in ipairs(pasos) do
		local m = {}
		for k, g in ipairs(s.goals or s.objetivos) do m[k] = (g.t or g.tipo) .. (g.quest or g.mandado or "") .. ":" .. (g.oi or "") end
		l[i] = table.concat(m, ",")
	end
	return table.concat(l, "|")
end

local function pensar(ceder)
	recordarDiario()
	local r, desde = ruta(), M.Aqui()
	local g = r and laMia() and M.Personaje().especiales.hacer
	if not (g and desde and I.CodexListo()) then return nil end
	local hechos, faltan, cola, saltadas = comoVa(g.steps)
	local partes = loQueFalta(r, faltan, saltadas, desde, ceder)
	if not partes then return nil end
	local va = acomodar(partes, faltan, desde, ceder)
	local entran, aparte, nuevas = {}, {}, {}
	for _, it in ipairs(tomadas(r, desde, ceder)) do
		local pm = it.pm
		partes[#partes + 1] = pm
		local luego
		local con = acomodar(partes, faltan, desde, ceder)
		-- (se hace aquí y se entrega lejos: entra lo de aquí, y su entrega se ofrece cuando esté lista)
		if con.camino - va.camino > ENTRA_SOLA and not it.listo and pm.fin.map ~= desde.map then
			pm.sinEntregar = true
			con.deshacer()
			local sin = acomodar(partes, faltan, desde, ceder)
			luego = { misiones = { it.id }, mapa = pm.fin.map, seg = con.seg - sin.seg }
			con = sin
		end
		if r.claves and r.claves.cerca and con.camino - va.camino <= ENTRA_SOLA then
			va, entran[#entran + 1] = con, it.id
			if luego then nuevas[#nuevas + 1] = luego end
		else
			con.deshacer()
			partes[#partes] = nil
			aparte[#aparte + 1] = { misiones = { it.id }, mapa = it.zona, seg = con.seg - va.seg + (luego and luego.seg or 0), tomada = true }
		end
	end
	-- Lo lejano: cuánto suma ahora, y lo que ya queda cerca entra.
	local listas = Vt.Listas() or {}
	local zonas, esperan = lejanas(r, nuevas, partes, listas)
	local function llevar(z) -- -> la ruta con las entregas de esa zona, regresar()
		local n, suyas, abiertas = #partes, {}, {}
		for _, q in ipairs(z.misiones) do suyas[q] = true end
		for _, pm in ipairs(partes) do
			if suyas[pm.q.id] then pm.sinEntregar, suyas[pm.q.id], abiertas[#abiertas + 1] = nil, nil, pm end
		end
		for _, it in ipairs(listas) do if suyas[it.qid] then partes[#partes + 1] = H._.parteEntrega(it) end end
		local con = acomodar(partes, faltan, desde, ceder)
		return con, function()
			con.deshacer()
			for _, pm in ipairs(abiertas) do pm.sinEntregar = true end
			for k = #partes, n + 1, -1 do partes[k] = nil end
		end
	end
	local quedan = H._.repartir(zonas, function(z)
		local con, regresar = llevar(z)
		regresar()
		return con.seg - va.seg
	end, function(z)
		va = llevar(z)
		for _, q in ipairs(z.misiones) do entran[#entran + 1] = q end
	end)
	for _, l in ipairs({ quedan, esperan }) do for _, o in ipairs(l) do aparte[#aparte + 1] = o end end
	-- La que da poco: lo que suma ahora (si ya la tomaste, la hiciste o te fuiste de su zona, se olvida).
	local poco = r.poco
	if poco then
		local q = not (I.Hecha(poco.qid) or CP().EnMision(poco.qid)) and (not poco.mapa or poco.mapa == desde.map) and M.BD.Mision(poco.qid)
		local pm = q and I.PasosMision(q, desde)
		if pm then
			pm.q = q
			partes[#partes + 1] = pm
			local con = acomodar(partes, faltan, desde, ceder)
			con.deshacer()
			partes[#partes] = nil
			poco = { qid = poco.qid, mapa = poco.mapa, xp = poco.xp, seg = con.seg - va.seg }
		else
			poco = nil
		end
	end
	return { hechos = hechos, cola = cola, pasos = va.pasos, cambio = va.cambio, entran = entran, aparte = aparte, poco = poco,
		md = M.Mandados.EnMarcha(partes, desde, ceder), -- (1.9.5: vender, reparar o entrenar, si ya hace falta)
		igual = #entran == 0 and firma(va.pasos) == firma(faltan), zona = g.zone }
end

local generacion = 0 -- sube con cada cambio: lo que se pensó antes de él ya no vale
local pendiente = false -- (cambió algo a media pelea: al acabar)

-- La ruta ya las lleva, o dijiste que no. (Por sus misiones: la lista se hace de nuevo cada vez, y la línea que tocas
-- puede ser la de hace un momento.)
local function quitar(r, o)
	local suyas, quedan = {}, {}
	for _, q in ipairs(o.misiones) do suyas[q] = true end
	for _, x in ipairs(r.aparte or {}) do
		local l = {}
		for _, q in ipairs(x.misiones) do if not suyas[q] then l[#l + 1] = q end end
		if #l > 0 then x.misiones, quedan[#quedan + 1] = l, x end
	end
	r.aparte = quedan
	Vt.Repintar()
end

local function poner(res)
	local r = ruta()
	if not (res and r and laMia()) then return end
	local habia = #(r.aparte or {}) > 0 or r.poco
	r.sumar, r.aparte, r.poco = nil, res.aparte, res.poco
	local ofrece = M.Mandados.Poner(res.md)
	if habia or #res.aparte > 0 or r.poco or ofrece then Vt.Repintar() end
	if res.igual then return end
	local pasos = {}
	for _, l in ipairs({ res.hechos, res.pasos, res.cola }) do for _, s in ipairs(l) do pasos[#pasos + 1] = s end end
	for _, q in ipairs(res.entran) do r.misiones[q] = CP().EnMision(q) and true or false end
	local ahora = res.pasos[1]
	if ahora and res.entran[1] then
		ahora.por = format(L["Sumé %s a tu ruta."], M.Citar(M.TituloMision(res.entran[1])))
	elseif ahora and res.cambio then
		ahora.por = format(L["Acomodé tu ruta: ahorras %s."], enMinutos(res.cambio))
	end
	M.Guias.Instalar(M.Guias.Def(H._.ID, H._.nombre(), pasos, { zone = res.zona }))
	Vt.Repintar()
	H._.emitir()
end

local pedir, correr
function correr(ya) -- (ya: lo pediste tú; aun volando, y otra vez al bajar)
	local r = ruta()
	pendiente = r ~= nil and not r.oro and enCombate()
	if not r or r.oro or pendiente or not laMia() then return end
	if enVuelo() then
		N.Una("rutas.ajustar", VOLANDO, correr) -- (no Antirrebote: aquí corre la tarea de esa clave, y se perdería)
		if ya ~= true then return end
	end
	local gen = generacion
	T.Lanzar("hacer:ajustar", pensar, function(res)
		if gen ~= generacion or r ~= ruta() then return pedir() end -- (o ya vas en otra ruta)
		poner(res)
	end)
end
function pedir()
	generacion = generacion + 1
	local r = ruta()
	if r and not r.oro then N.Antirrebote("rutas.ajustar", 2, correr) end
end
H.Ajustar = pedir

for _, ev in ipairs({ "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN", "ZONE_CHANGED_NEW_AREA" }) do N.Evento(ev, pedir) end
N.Evento("PLAYER_REGEN_ENABLED", function() if pendiente then pedir() end end)
N.Escuchar("ALFA_GUIA_OMITIDO", pedir)
do -- (una que queda lista: lo que faltaba de ella ya no es parada)
	local listas = 0
	M.AlDiario("hacer:ajustar", function()
		recordarDiario()
		local n = ruta() and Cr.ListasAhora() or 0
		if n ~= listas then listas = n pedir() end
	end)
end

---------------------------------------------------------------------------
-- Lo que se ofrece, en una línea
---------------------------------------------------------------------------

function H.Sumar(o)
	local r = ruta()
	if not r then return end
	r.sumar = r.sumar or {}
	if o.poco then
		local q = o.poco.qid
		r.misiones[q], r.sumar[#r.sumar + 1], r.poco = CP().EnMision(q) and true or false, q, nil
	end
	for _, q in ipairs(o.misiones) do
		if not seFue(r, q) then r.misiones[q], r.sumar[#r.sumar + 1] = CP().EnMision(q) and true or false, q end
	end
	quitar(r, o)
	generacion = generacion + 1
	correr(true)
end

-- (si ese viaje no, los que suman más tampoco: no te pregunta por ellos. Al acabar la ruta se recuerdan: Vuelta.lua)
local function ahoraNo(o)
	local r = ruta()
	if not r then return end
	r.no = r.no or {}
	for _, q in ipairs(o.misiones) do r.no[q] = true end
	for _, x in ipairs(not o.tomada and r.aparte or {}) do
		if x.seg / #x.misiones >= o.seg / #o.misiones then x.callada = true end
	end
	quitar(r, o)
	generacion = generacion + 1 -- (lo que estaba pensando aún la traía)
end

-- (por tomar, así que el juego no la nombra hasta que se le pide: sin nombre todavía, aún no se ofrece)
local function laQueDaPoco(r)
	local p = r and r.poco
	if not p or CP().EnMision(p.qid) or I.Hecha(p.qid) then return nil end
	local nombre, si = N.TituloMision(p.qid)
	if not si then return nil end
	local o = { poco = p, misiones = {} }
	return { clave = "hacerPoco" .. p.qid, icono = "ic-misiones",
		texto = format(L["%s: +%s"], M.Citar(nombre), enMinutos(p.seg)) .. (p.xp > 0 and ", " .. format(L["+%s XP"], M.Miles(p.xp)) or ""),
		si = L["Sumar"], alSi = function() H.Sumar(o) end, alNo = function() r.poco = nil Vt.Repintar() end }
end

N.Escuchar("ALFA_TITULO_MISION", function(q)
	local r = ruta()
	if r and r.poco and r.poco.qid == q then Vt.Repintar() end
end)

function H.Oferta()
	local r = laMia() and ruta()
	local Cp = CP()
	for _, o in ipairs(r and r.aparte or {}) do
		local l = {}
		for _, q in ipairs(not o.callada and o.misiones or {}) do
			if Cp.EnMision(q) and (o.tomada or Cp.ListaParaEntregar(q)) then l[#l + 1] = q end
		end
		if #l > 0 then
			local zona = M.Zona(o.mapa)
			local que
			if #l == 1 then que = M.Citar(M.TituloMision(l[1])) .. (o.tomada and "" or zona and format(L[", en %s"], zona) or "")
			else que = format(L["%d entregas"], #l) .. (zona and format(L[", en %s"], zona) or "") end
			return { clave = "hacer" .. l[1], icono = o.tomada and "ic-misiones" or "ic-exito", texto = format(L["%s: +%s"], que, enMinutos(o.seg)),
				si = L["Sumar"], alSi = function() H.Sumar(o) end, alNo = function() ahoraNo(o) end }
		end
	end
	return laQueDaPoco(r)
end
