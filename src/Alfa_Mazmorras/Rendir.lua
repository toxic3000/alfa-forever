-- Alfa - Mazmorras: lo que te deja cada vuelta (1.9.6). toxic3000 / La Jauría. GPL-3.0.
--
-- «Tus vueltas» decía cuánto tardaste y cuántos jefes cayeron, pero no si valió la pena. Ahora cada vuelta guarda
-- también lo que ganaste DENTRO, sin leer el juego otra vez: la experiencia y el dinero ya los cuenta el Núcleo
-- (ALFA_XP, ALFA_ORO), el botín ya lo lee Resumen.lua y lo que vale cada cosa lo dice AlfaComercio.Valor.
-- En la vuelta abierta (Vuelta.lua) y en su renglón de «Tus vueltas» (Resumen.lua), Vu.MEDIDAS:
--   xp     experiencia ganada dentro, toda          xm   de esa, la de misiones entregadas dentro
--   xe, oe experiencia y dinero de las misiones de esa mazmorra que entregaste DESPUÉS, afuera (aparte: no es de adentro)
--   oro    dinero ganado dentro, en cobre (cuerpos y misiones; lo que le vendes a un comerciante o te da otro jugador no)
--   valor  lo que vale lo recogido, en cobre: un estimado, aparte del oro para no contarlo dos veces al venderlo
--   nivel  tu nivel al empezar                      qs   { qid, ... } misiones de ahí que llevabas (para xe)
-- Una vuelta de antes de la 1.9.6 no trae xp: no está medida y no cuenta aquí. Se guardan las Rs.ULTIMAS por mazmorra.
--
--   Rd.De(key[, filtro]) -> r | nil           (AlfaMazmorras.Rinde) lo que TE rinde esa mazmorra; nil: falta medir.
--     filtro(u) -> bool: solo esas vueltas (u, el renglón guardado).
--     Cuentan las medidas en que cayó algún jefe y duraron Rs.MIN_VUELTA o más; juntas, Rd.MIN segundos o más, o
--     alguna completa (una parte del Monasterio con un solo jefe se acaba en menos: es una vuelta de verdad).
--     r = { n (vueltas medidas), seg (su tiempo junto), caidas (por vuelta),
--           xpHora, enemigosHora, misionesHora, nXP    solo de las hechas a tu nivel (hasta Rd.NIVELES abajo); nil si ninguna
--           oroHora, valorHora                         en cobre
--           completas,                                 cuántas de esas acabaste; de ellas, por vuelta:
--           xpVuelta, entregasVuelta, oroVuelta, valorVuelta, segVuelta }   nil si ninguna completa
--   Rd.Tarjeta(key) -> datos de la tarjeta «Lo que te rinde» de la página
--   Rd.Abierta(key) -> datos del renglón de la vuelta que sigue abierta | nil
--   Rd.Lineas(v) -> { texto, ... }            para la tarjeta del final      Rd.Corto(u) -> texto | nil   en «Tus vueltas»
--   Rd.Pendiente() -> p | nil                 (AlfaMazmorras.Pendiente) tu vuelta a medias, si vale volver:
--     p = { key, nombre, jefes (los que faltan y sueltan algo mejor para ti), misiones (por acabar ahí), queda (segundos
--           para volver antes de que se cierre), texto, ir() (la flecha a su entrada) }
--     Pensar qué te dejan los jefes cuesta: se hace al salir, en su propia tarea y fuera de combate, y queda en la
--     vuelta (v.vale); la página solo lo lee.

local _, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)
local D = M.D
local Vu, Rs = M.Vuelta, M.ResumenVuelta

local type, ipairs, pairs, tonumber, format, max, min, floor = type, ipairs, pairs, tonumber, string.format, math.max, math.min, math.floor

local Rd = {}
M.Rendir = Rd

Rd.MIN = 600          -- segundos medidos para decir un ritmo (como N.SuHora)
Rd.NIVELES = 3        -- la experiencia de cuando eras más de 3 niveles menor ya no es la que te da hoy
Rd.ENTREGA = 604800   -- una misión de ahí entregada hasta una semana después todavía es de esa vuelta
Rd.MISIONES = 25      -- tope de misiones anotadas por vuelta
Rd.ESPERA = 3         -- lo recogido se valúa junto, un momento después
local MOMENTO = "mazmorras.pendiente"

local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function num(v) return tonumber(v) or 0 end
local function ultimas(key)
	local h = Rs.Historial(key)
	return h and h.ultimas or {}
end

---------------------------------------------------------------------------
-- Anotar
---------------------------------------------------------------------------

-- La vuelta donde cae lo que ganas ahora: la abierta o, recién vencido el último jefe, la que se acaba de cerrar.
local function aqui()
	local key = D.MazmorraActual()
	if not key then return nil end
	local v = Vu.Abierta(key)
	if v then return v end
	local c, ck = Vu.Cerrada()
	return c and ck == key and c or nil
end

-- Suma a una vuelta, esté abierta o ya cerrada (su renglón y la tarjeta del final). Una sin medir se queda así.
local function sumar(key, inicio, campo, n)
	local function poner(v)
		if v.xp ~= nil then v[campo] = num(v[campo]) + n end
	end
	local v = Vu.Registro()
	-- (o ya con el nombre de su parte: Vu.Renombrar, mientras se valuaba lo recogido)
	if v and v.inicio == inicio and (v.key == key or M.Partes.Madre(v.key) == key) then return poner(v) end
	local c, ck = Vu.Cerrada()
	if c and ck == key and c.inicio == inicio then
		poner(c)
		Rs.Repintar(key)
	end
	for _, u in ipairs(ultimas(key)) do
		if u.inicio == inicio then return poner(u) end
	end
	-- (la que se juntó con la de antes: Vuelta.lua, seguirAntes)
	if v and v.key == key then poner(v) end
end

N.Escuchar("ALFA_XP", function(d)
	local v = num(d) > 0 and aqui()
	if v then sumar(v.key, v.inicio, "xp", d) end
end)

N.Escuchar("ALFA_ORO", function(d, origen)
	-- (vender dentro es cambiar por dinero lo que ya se contó como recogido; lo que te da otro jugador no es de la mazmorra)
	if origen == "comerciante" or origen == "comercio" or N.Oro.Que(d, origen) ~= "ganado" then return end
	local v = aqui()
	if v then sumar(v.key, v.inicio, "oro", d) end
end)

-- Lo recogido: cuántos, del mensaje del juego («…x3.»), y su valor, todos juntos un momento después.
local patrones
local function cuantos(texto)
	if not patrones then
		patrones = {}
		for _, g in ipairs({ "LOOT_ITEM_SELF_MULTIPLE", "LOOT_ITEM_PUSHED_SELF_MULTIPLE" }) do
			local p, orden = D.PatronOrden(rawget(_G, g))
			if p then patrones[#patrones + 1] = { p, orden } end
		end
	end
	for _, p in ipairs(patrones) do
		local c = { texto:match(p[1]) }
		for i, x in ipairs(c) do
			if p[2][i] == 2 and tonumber(x) then return tonumber(x) end
		end
	end
	return 1
end

local porValuar = {}
local function valuar()
	local lista = porValuar
	porValuar = {}
	local C = rawget(_G, "AlfaComercio")
	if not (type(C) == "table" and type(C.Valor) == "function") then return end
	for _, x in ipairs(lista) do
		local ok, v = N.Intentar("mazmorras.valor", C.Valor, x.id)
		if ok and type(v) == "table" then
			if num(v.neto) > 0 then
				sumar(x.key, x.inicio, "valor", v.neto * x.n)
			elseif not v.conocido and x.vez < 3 then -- (el juego aún no manda su precio)
				x.vez = x.vez + 1
				porValuar[#porValuar + 1] = x
			end
		end
	end
	if #porValuar > 0 then N.UnaSiNo("mazmorras.valor", Rd.ESPERA, valuar) end
end

function Rd.Recogido(key, inicio, id, texto)
	if type(key) ~= "string" then return end
	porValuar[#porValuar + 1] = { key = key, inicio = inicio, id = id, n = cuantos(texto), vez = 1 }
	N.UnaSiNo("mazmorras.valor", Rd.ESPERA, valuar)
end

---------------------------------------------------------------------------
-- Las misiones de esa mazmorra
---------------------------------------------------------------------------

-- v.qt: las de ahí que llevas (se leen dentro). v.q0: las que ya traías listas al entrar: no son de esta vuelta.
local function leerMisiones()
	local v = Vu.Registro()
	if not (v and D.MazmorraActual() == v.key) then return end
	local l = Vu.MisionesTuyas(v.key)
	if not l then return end
	local tuyas = type(v.qt) == "table" and v.qt or {}
	local ya = {}
	for _, q in ipairs(tuyas) do ya[q] = true end
	if not v.q0 then
		v.q0 = {}
		for _, q in ipairs(l) do
			if N.Cliente.ListaParaEntregar(q) then v.q0[#v.q0 + 1] = q end
		end
	end
	for _, q in ipairs(l) do
		if not ya[q] and #tuyas < Rd.MISIONES then tuyas[#tuyas + 1] = q end
	end
	v.qt = tuyas
end

local function tiene(lista, q)
	for i, x in ipairs(type(lista) == "table" and lista or {}) do if x == q then return i end end
	return nil
end

-- Al cerrar la vuelta: las que se pueden entregar después y son de ella. -> { qid, ... } | nil
function Rd.PorEntregar(v)
	local out = {}
	for _, q in ipairs(type(v.qt) == "table" and v.qt or {}) do
		if not tiene(v.q0, q) and N.Cliente.EnMision(q) then out[#out + 1] = q end
	end
	return #out > 0 and out or nil
end

N.Evento("QUEST_TURNED_IN", function(_, q, xp, plata)
	q, xp, plata = N.LeerNumero(q), N.LeerNumero(xp, 0), N.LeerNumero(plata, 0)
	if not q then return end
	if D.MazmorraActual() then
		local v = aqui()
		if v and xp > 0 then sumar(v.key, v.inicio, "xm", xp) end
		return
	end
	-- Afuera: a la vuelta más nueva de donde salió.
	local v = Vu.Registro()
	if v and tiene(v.qt, q) and not tiene(v.q0, q) then
		sumar(v.key, v.inicio, "xe", xp)
		sumar(v.key, v.inicio, "oe", plata)
		return
	end
	local de, u
	for key, h in pairs(N.DatosPersonaje(D.ID).vueltas or {}) do
		for _, x in ipairs(type(h) == "table" and type(h.ultimas) == "table" and h.ultimas or {}) do
			local i = tiene(x.qs, q)
			if i then
				if D.Ahora() - num(x.t) <= Rd.ENTREGA and (not u or num(x.t) > num(u.t)) then de, u = key, x end
				table.remove(x.qs, i)
			end
		end
	end
	if u then
		sumar(de, u.inicio, "xe", xp)
		sumar(de, u.inicio, "oe", plata)
	end
end)

---------------------------------------------------------------------------
-- Leer
---------------------------------------------------------------------------
function Rd.De(key, filtro)
	if type(key) ~= "string" then return nil end
	local r = { n = 0, seg = 0, nXP = 0, completas = 0 }
	local xp, xm, segXP, oro, valor, caidas = 0, 0, 0, 0, 0, 0
	local cXP, cXE, cOro, cValor, cSeg, cN = 0, 0, 0, 0, 0, 0
	local nivel = num(D.Nivel())
	for _, u in ipairs(ultimas(key)) do
		local seg = num(u.seg)
		-- (un jefe que Alfa no reconoce no suma en vencidos, pero sí queda en su lista)
		local cayo = num(u.vencidos) > 0 or (type(u.jefes) == "table" and #u.jefes > 0)
		if u.xp ~= nil and seg >= Rs.MIN_VUELTA and cayo and (not filtro or filtro(u)) then
			local deHoy = nivel - num(u.nivel) <= Rd.NIVELES
			r.n, r.seg = r.n + 1, r.seg + seg
			oro, valor, caidas = oro + num(u.oro), valor + num(u.valor), caidas + num(u.muertes)
			if deHoy then
				r.nXP, segXP = r.nXP + 1, segXP + seg
				xp, xm = xp + num(u.xp), xm + min(num(u.xm), num(u.xp))
			end
			if u.motivo == "completa" then
				r.completas = r.completas + 1
				cOro, cValor, cSeg = cOro + num(u.oro), cValor + num(u.valor), cSeg + seg
				if deHoy then cN, cXP, cXE = cN + 1, cXP + num(u.xp), cXE + num(u.xe) end
			end
		end
	end
	if r.n == 0 or (r.seg < Rd.MIN and r.completas == 0) then return nil end
	local function hora(x, seg) return floor(x / seg * 3600 + 0.5) end
	r.oroHora, r.valorHora, r.caidas = hora(oro, r.seg), hora(valor, r.seg), caidas / r.n
	if segXP >= Rd.MIN or cN > 0 then
		r.xpHora, r.misionesHora = hora(xp, segXP), hora(xm, segXP)
		r.enemigosHora = r.xpHora - r.misionesHora
	end
	if r.completas > 0 then
		local c = r.completas
		r.oroVuelta, r.valorVuelta, r.segVuelta = floor(cOro / c + 0.5), floor(cValor / c + 0.5), floor(cSeg / c + 0.5)
		if cN > 0 then r.xpVuelta, r.entregasVuelta = floor(cXP / cN + 0.5), floor(cXE / cN + 0.5) end
	end
	return r
end

-- Un valor estimado no lleva cobres sueltos: «1 oro 20 plata».
local function estimado(c)
	c = num(c)
	return N.Dinero(c >= 100 and floor(c / 100 + 0.5) * 100 or c, true)
end

local function medidas(n) return N.Plural(n, L["Medido en %d vuelta"], L["Medido en %d vueltas"]) end

-- «32,000 XP y 2 oro» | nil
local function porHora(r)
	local t = {}
	if num(r.xpHora) > 0 then t[1] = format(L["%s XP"], N.Numero(r.xpHora)) end
	if num(r.oroHora) > 0 then t[#t + 1] = estimado(r.oroHora) end
	if #t == 0 then return nil end
	return #t == 2 and format(L["%s y %s"], t[1], t[2]) or t[1]
end

function Rd.Tarjeta(key)
	local t = { variante = "compacta", icono = "ic-reloj", titulo = L["Lo que te rinde por hora"], lineas = 3 }
	local r = Rd.De(key)
	if not r then
		t.valor, t.texto = L["Falta medir"], L["Se mide solo en tu próxima vuelta: experiencia, dinero y tiempo."]
		return t
	end
	t.valor = r.xpHora and num(r.xpHora) > 0 and format(L["%s XP"], N.Numero(r.xpHora)) or estimado(r.oroHora)
	local partes = {}
	if num(r.misionesHora) > 0 then
		partes[#partes + 1] = format(L["%s de enemigos y %s de misiones"], N.Numero(r.enemigosHora), N.Numero(r.misionesHora))
	end
	if num(r.xpHora) > 0 and r.oroHora > 0 then partes[#partes + 1] = format(L["%s en dinero"], estimado(r.oroHora)) end
	if r.valorHora > 0 then partes[#partes + 1] = format(L["unos %s en lo recogido"], estimado(r.valorHora)) end
	partes[#partes + 1] = medidas(num(r.xpHora) > 0 and r.nXP or r.n)
	if num(r.xpVuelta) > 0 then
		partes[#partes + 1] = format(L["por vuelta completa, %s XP"], N.Numero(r.xpVuelta + r.entregasVuelta))
	end
	t.texto = table.concat(partes, " \194\183 ")
	return t
end

function Rd.Corto(u)
	local t = {}
	if num(u.xp) > 0 then t[1] = format(L["%s XP"], N.Numero(u.xp)) end
	if num(u.xe) > 0 then t[#t + 1] = format(L["%s XP al entregar"], N.Numero(u.xe)) end
	if num(u.oro) > 0 then t[#t + 1] = N.Dinero(u.oro, true) end
	return #t > 0 and table.concat(t, " \194\183 ") or nil
end

function Rd.Lineas(v)
	local out = {}
	if v.xp == nil then return out end
	local xp, xm = num(v.xp), min(num(v.xm), num(v.xp))
	if xp > 0 then
		out[1] = xm > 0 and format(L["Ganaste %s XP: %s de enemigos y %s de misiones."], N.Numero(xp), N.Numero(xp - xm), N.Numero(xm))
			or format(L["Ganaste %s XP."], N.Numero(xp))
	end
	local oro, valor = num(v.oro), num(v.valor)
	if oro > 0 and valor > 0 then
		out[#out + 1] = format(L["%s en dinero, y lo recogido vale unos %s."], N.Dinero(oro, true), estimado(valor))
	elseif oro > 0 then
		out[#out + 1] = format(L["%s en dinero."], N.Dinero(oro, true))
	elseif valor > 0 then
		out[#out + 1] = format(L["Lo recogido vale unos %s."], estimado(valor))
	end
	-- Por hora: con una sola vuelta es lo de esta vez, no lo que rinde.
	local r = Rd.De(v.key)
	local h = r and porHora(r)
	if h then
		local n = r.xpHora and r.nXP or r.n
		out[#out + 1] = n > 1 and format(L["Aquí te rinde %s por hora (%d vueltas medidas)."], h, n) or format(L["Esta vez, %s por hora."], h)
	end
	return out
end

-- La que sigue abierta: antes no salía en «Tus vueltas» hasta que se cerraba, y parecía perdida.
function Rd.Abierta(key)
	local v = Vu.Actual()
	if not (v and v.key == key) then return nil end
	local u = { seg = Vu.Tiempo(), muertes = v.muertes }
	u.vencidos, u.total = Vu.Cuenta(key)
	for _, k in ipairs(Vu.MEDIDAS) do u[k] = v[k] end
	local t = {}
	if u.total and u.total > 0 then t[1] = format(L["%d de %d jefes"], u.vencidos, u.total)
	else t[1] = N.Plural(u.vencidos, L["%d jefe"], L["%d jefes"]) end
	if num(u.muertes) > 0 then t[#t + 1] = N.Plural(u.muertes, L["caíste %d vez"], L["caíste %d veces"]) end
	t[#t + 1] = Rd.Corto(u)
	return { variante = "compacta", icono = "ic-reloj", tono = "acento", titulo = format(L["Sigue abierta \194\183 %s"], N.Duracion(u.seg)),
		texto = table.concat(t, " \194\183 ") }
end

---------------------------------------------------------------------------
-- La vuelta a medias: ¿vale volver?
---------------------------------------------------------------------------

-- Qué jefes de la mazmorra sueltan algo mejor para ti: { [jid] = true }. Solo con los datos ya cargados.
local veces = 0
local function pensar()
	local v = Vu.Actual()
	if not v or D.MazmorraActual() or enCombate() then return end
	local AD = rawget(_G, "AlfaDatos")
	if not (type(AD) == "table" and AD.Listo and AD.Listo()) then return end
	local lista = M.ParaMi.Lista(v.key, true)
	local vale = {}
	for _, j in ipairs(lista) do
		for _, o in ipairs(j.objetos) do
			if o.mejora and not j.jefe.rol then vale[j.jefe.id] = true end
		end
	end
	v.vale = vale
	D.Avisar("vuelta")
	N.Emitir("ALFA_MAZMORRA_VUELTA", "pendiente", v.key)
	-- (algún objeto que el juego aún no conocía: se piensa otra vez, pocas veces)
	if lista.incompleta and veces < 3 then
		veces = veces + 1
		N.Una(MOMENTO, 5, pensar, { fueraDeCombate = true })
	end
end

function Rd.Pendiente()
	local v = Vu.Actual()
	if not v or D.MazmorraActual() then return nil end
	local n, total = Vu.Cuenta(v.key)
	-- (asomarse a la puerta no es dejarla a medias)
	if n == 0 and num(Vu.Tiempo()) < Vu.MINIMO then return nil end
	local p = { key = v.key, nombre = D.Nombre(v.key) or "?", jefes = 0, misiones = 0, vencidos = n, total = total }
	for jid in pairs(type(v.vale) == "table" and v.vale or {}) do
		if not v.vencidos[jid] then p.jefes = p.jefes + 1 end
	end
	for _, q in ipairs(type(v.qt) == "table" and v.qt or {}) do
		if N.Cliente.EnMision(q) and not N.Cliente.ListaParaEntregar(q) then p.misiones = p.misiones + 1 end
	end
	if p.jefes + p.misiones == 0 then return nil end
	p.queda = max(0, Vu.FUERA - (D.Ahora() - num(v.visto)))
	local t = {}
	if p.jefes > 0 then t[1] = N.Plural(p.jefes, L["falta %d jefe con algo mejor para ti"], L["faltan %d jefes con algo mejor para ti"]) end
	if p.misiones > 0 then t[#t + 1] = N.Plural(p.misiones, L["%d misión por acabar"], L["%d misiones por acabar"]) end
	t[#t + 1] = format(L["sigue abierta %s"], N.Duracion(p.queda, true))
	p.texto = table.concat(t, " \194\183 ")
	p.ir = function() return M.P.Entrada(p.key) end
	return p
end

---------------------------------------------------------------------------
-- Cuándo
---------------------------------------------------------------------------
N.Escuchar("ALFA_MAZMORRA_VUELTA", function(que)
	if que == "empieza" or que == "sigue" or que == "jefe" then
		N.Una("mazmorras.misionesVuelta", 1, leerMisiones, { fueraDeCombate = true })
	end
end)
N.Evento("PLAYER_LEAVING_WORLD", function()
	leerMisiones()
	valuar()
end)
N.Evento("PLAYER_ENTERING_WORLD", function()
	veces = 0
	N.Una(MOMENTO, 4, pensar, { fueraDeCombate = true })
end)

AlfaMazmorras = type(AlfaMazmorras) == "table" and AlfaMazmorras or {}
AlfaMazmorras.Rinde = function(key, filtro) return Rd.De(key, filtro) end
AlfaMazmorras.Pendiente = function() return Rd.Pendiente() end
