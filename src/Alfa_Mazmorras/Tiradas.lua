-- Alfa - Mazmorras: las tiradas del botín, con todos los que tiraron (1.8.0).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Pedido de Toxic: «quién le dio a los dados, quién le dio a la moneda, quién lo pasó, o sea, quién no
-- quería el objeto. Y que se vea el número que le sale». Antes (BotinGrupo.lua) se guardaba solo quién
-- se lo llevó, y en Forever ni eso: las líneas de tirada no se leían (ver BotinGrupo.lua).
--
-- UNA SOLA CUENTA POR OBJETO: cada objeto que se tira es una entrada con todos los del grupo, lo que
-- eligió cada uno, su número y quién ganó. Tres fuentes llegan a la misma entrada:
--   historial  C_LootHistory (LOOT_HISTORY_UPDATE_DROP / _ENCOUNTER): la más completa, va primero
--   chat       CHAT_MSG_LOOT, con el lector de BotinGrupo.lua (M.Historial.Leer): el respaldo
--   ventana    START_LOOT_ROLL (la ventana de tirada del juego): el objeto y quiénes están en el grupo
-- Se juntan por (encuentro, lootListKey) del historial, por el rollID de la ventana o, si no, por el
-- enlace del objeto en los últimos minutos. Un /reload no duplica: lo guardado trae esas mismas claves y
-- al entrar se vuelven a leer las tiradas abiertas (GetActiveLootRollIDs) y el historial.
--
-- Solo en grupo o banda; solo nada no hace nada. Nada sale a la red ni al chat de nadie: los nombres de
-- los demás se quedan en lo guardado de este personaje. Un nombre o un enlace secreto no se guarda.
--
--   Ti.Lista(n)        -> { e, ... } lo más nuevo primero (las terminadas y las que siguen)
--   Ti.Vivas()         -> { e, ... } las que se están tirando ahora o acaban de terminar (para la tarjeta)
--   Ti.Jugadores(e)    -> { { n, c, el, x, g }, ... } en el orden de la tarjeta: quien ganó, luego las
--                         elecciones de más a menos (necesidad > secundaria > transfiguración > codicia o
--                         desencantar) con su número de mayor a menor, luego los que pasaron y al final los
--                         que todavía no eligen
--   Ti.Vivo(e)         -> { r = rollID, hasta = GetTime() del fin, termino = GetTime() } | nil
--   Ti.Buscar(clave)   -> e | nil  (clave = Ti.Clave(e): para la vista)
--   Ti.Borrar() ; Ti.AlCambiar(fn(e)) ; Ti.TextoEleccion(el) ; Ti.Fuentes(e) -> «el historial…»
--
-- Lo guardado (por personaje): N.DatosPersonaje("mazmorras").tiradas = { v = 1, lista = { e, ... } }, lo
-- más viejo primero, MAX entradas. Cada e = { t (hora), id, link, q, k (mazmorra), enc, lk, r, h, g
-- (ganador), ge (su elección), gx (su número), emp (empate), tp (todos pasaron), sr (sin tirada: «X
-- recibe botín»), fin, f (fuentes: h, c, v), j }. j son los jugadores en un texto: «Nombre,clase,
-- elección,número;…» (clase = número de CLASES; elección = n s t c d p). Así 40 jugadores son ~600
-- letras y no 40 tablas.

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)
local D = M.D

local type, ipairs, pairs, tonumber, tostring, rawget, next = type, ipairs, pairs, tonumber, tostring, rawget, next
local concat, remove, sort = table.concat, table.remove, table.sort
local match, gmatch = string.match, string.gmatch

local Ti = {}
M.Tiradas = Ti

local ID = D.ID
local MAX = 100           -- entradas guardadas (las más viejas se van)
local CERCA = 300         -- s: la misma tirada por dos fuentes llega en segundos; más que esto es otra
local MARGEN = 5          -- s después del tiempo de la tirada para darla por terminada
local QUEDA = 20          -- s que la tarjeta sigue a la vista al terminar
local NUEVA_AL_ENTRAR = 1800 -- s: al entrar, del historial solo se toma lo de la última media hora
local SIN_TIEMPO = 90     -- s: una tirada sin tiempo conocido (solo del chat) se cierra a los 90 s

Ti.MAX, Ti.QUEDA = MAX, QUEDA

-- Las elecciones: el código guardado y su lugar en el orden del juego (menor gana).
local ELEC = { necesidad = "n", secundaria = "s", transfig = "t", codicia = "c", desencantar = "d", paso = "p" }
local PRIORIDAD = { n = 1, s = 2, t = 3, c = 4, d = 4, p = 9 }
-- Enum.EncounterLootDropRollState: NeedMainSpec 0, NeedOffSpec 1, Transmog 2, Greed 3, NoRoll 4, Pass 5
local ESTADO = { [0] = "n", [1] = "s", [2] = "t", [3] = "c", [5] = "p" }
local CLASES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "DEATHKNIGHT", "SHAMAN", "MAGE", "WARLOCK",
	"MONK", "DRUID", "DEMONHUNTER", "EVOKER" }
local NUM_CLASE = {}
for i, c in ipairs(CLASES) do NUM_CLASE[c] = i end
Ti.ELEC, Ti.PRIORIDAD = ELEC, PRIORIDAD

local TEXTO_ELEC = {
	n = L["Necesidad"], s = L["Necesidad secundaria"], t = L["Transfiguración"], c = L["Codicia"], d = L["Desencantar"],
	p = L["Pasó"],
}
function Ti.TextoEleccion(el) return TEXTO_ELEC[el or ""] or L["Todavía no elige"] end

local function activoGuardar() return N.Get(ID, "historial") ~= false end
local function activoTarjeta() return N.Get(ID, "tarjetaTiradas") ~= false end
local function activo() return activoGuardar() or activoTarjeta() end

local function enGrupo() return N.SiJuego(rawget(_G, "IsInGroup")) end
local function enBanda() return N.SiJuego(rawget(_G, "IsInRaid")) end
local function dentro()
	local C = N.Cliente
	return C and D.Llamar(C.EnInstancia) and true or false
end
local function reloj() return (GetTime and GetTime()) or 0 end

---------------------------------------------------------------------------
-- Lo guardado
---------------------------------------------------------------------------
local enMemoria = {} -- (con «Anotar el botín de mi grupo» apagado: solo mientras dura la sesión)
local VIEJO = { necesidad = "n", codicia = "c", desencantar = "d" }

-- 1.3.7-1.7.9 guardaban «historial» = { { t, k, id, link, quien, tirada, tipo } } (solo el ganador). Se
-- pasa una vez, en este personaje, a la forma nueva. No es una N.Migracion: esas corren una vez por cuenta
-- y lo de cada personaje se pasa cuando ese personaje entra.
local function pasarViejo(d, lista)
	local h = d.historial
	d.historial = nil
	if type(h) ~= "table" then return end
	for _, x in ipairs(h) do
		if type(x) == "table" and type(x.link) == "string" and type(x.quien) == "string" then
			local el = VIEJO[x.tipo or ""]
			local num = tonumber(x.tirada)
			lista[#lista + 1] = { t = x.t, id = x.id, link = x.link, k = x.k, g = x.quien, ge = el, gx = num,
				sr = (x.tipo == nil) or nil, fin = true, f = "c",
				j = el and (x.quien .. ",," .. el .. "," .. (num and tostring(num) or "")) or nil }
		end
	end
	while #lista > MAX do remove(lista, 1) end
end

local function lista()
	if not activoGuardar() then return enMemoria end
	local d = N.DatosPersonaje(ID)
	local t = d.tiradas
	if type(t) ~= "table" or type(t.lista) ~= "table" then
		t = { v = 1, lista = {} }
		d.tiradas = t
	end
	if d.historial ~= nil then pasarViejo(d, t.lista) end
	return t.lista
end
Ti._lista = lista

---------------------------------------------------------------------------
-- Los jugadores de una entrada (el texto «j» se lee una vez y se guarda en memoria)
---------------------------------------------------------------------------
local leidos = setmetatable({}, { __mode = "k" }) -- e -> { lista = { p, ... }, por = { [base] = p } }
local vivos = setmetatable({}, { __mode = "k" })  -- e -> { r, hasta, termino, ocultos }

local function base(nombre) return match(nombre, "^([^%-]+)") or nombre end

local function leer(e)
	local js = leidos[e]
	if js then return js end
	js = { lista = {}, por = {} }
	if type(e.j) == "string" then
		for parte in gmatch(e.j, "[^;]+") do
			local n, c, el, x = match(parte, "^([^,]*),([^,]*),([^,]*),([^,]*)$")
			if n and n ~= "" and not js.por[n] then
				local p = { n = n, c = CLASES[tonumber(c) or 0], el = el ~= "" and el or nil, x = tonumber(x) }
				js.lista[#js.lista + 1] = p
				js.por[n] = p
			end
		end
	end
	leidos[e] = js
	return js
end

-- Escribe «j» otra vez. Ya terminada, los que nunca eligieron no se guardan.
local function escribir(e)
	local js = leer(e)
	local t = {}
	for _, p in ipairs(js.lista) do
		if p.el or not e.fin then
			t[#t + 1] = p.n .. "," .. (NUM_CLASE[p.c or ""] or "") .. "," .. (p.el or "") .. "," .. (p.x and tostring(p.x) or "")
		end
	end
	e.j = #t > 0 and concat(t, ";") or nil
end

-- Pone (o completa) a un jugador. Nada se borra: una fuente que sabe menos no tapa a la que sabe más.
-- (tu clase, para tu fila cuando solo llega por el chat: «Has seleccionado Necesidad» no la trae)
local function claseMia(nombre)
	local yo = N.Texto(D.Llamar(rawget(_G, "UnitName"), "player"))
	if not (yo and base(yo) == nombre) then return nil end
	local _, archivo = D.Llamar(rawget(_G, "UnitClass"), "player")
	return N.Texto(archivo)
end

local function jugador(e, nombre, clase, el, x)
	nombre = N.Texto(nombre)
	if not nombre then return false end
	nombre = base(nombre)
	local js = leer(e)
	local p = js.por[nombre]
	local cambio = false
	if not p then
		p = { n = nombre }
		js.lista[#js.lista + 1] = p
		js.por[nombre] = p
		cambio = true
	end
	clase = N.Texto(clase) or (not p.c and claseMia(nombre)) or nil
	if clase and NUM_CLASE[clase] and p.c ~= clase then p.c, cambio = clase, true end
	if el and p.el ~= el and not (el == "p" and p.x) then p.el, cambio = el, true end
	x = N.LeerNumero(x)
	if x and p.x ~= x then p.x, cambio = x, true end
	return cambio, p
end

local function conFuente(e, f)
	if not (e.f and e.f:find(f, 1, true)) then e.f = (e.f or "") .. f end
end

---------------------------------------------------------------------------
-- Avisos (la tarjeta y la página)
---------------------------------------------------------------------------
local oyentes = {}
function Ti.AlCambiar(fn) oyentes[#oyentes + 1] = fn end
local function avisar(e)
	for _, fn in ipairs(oyentes) do N.Intentar("mazmorras.tiradas", fn, e) end
	N.UnaSiNo("mazmorras.tiradasPagina", 0.5, function() D.Avisar("tiradas") end)
end

---------------------------------------------------------------------------
-- Buscar la entrada de una tirada
---------------------------------------------------------------------------
local function miNombre()
	local n = N.Texto(D.Llamar(rawget(_G, "UnitName"), "player"))
	return n and base(n)
end

local function cerca(e, t) return math.abs((e.t or 0) - t) <= CERCA end

-- La entrada de (encuentro, lootListKey) del historial, la del rollID de la ventana o, con el mismo enlace
-- y en los últimos minutos, la que todavía no tiene esa clave. op = { enc, lk, r, link, igual }: una
-- terminada solo si op.igual(e) dice que es la misma (el mismo ganador, o todos pasaron).
local function buscar(l, op, t)
	for i = #l, 1, -1 do
		local e = l[i]
		if t - (e.t or 0) > 7200 then break end
		if op.enc and e.enc == op.enc and e.lk == op.lk and (not op.link or e.link == op.link) then return e end
		if op.r and e.r == op.r and e.link == op.link and cerca(e, t) then return e end
	end
	if not op.link then return nil end
	local mejor
	for i = #l, 1, -1 do
		local e = l[i]
		if not cerca(e, t) then break end
		if e.link == op.link and not e.sr and not (op.enc and e.enc) and not (op.r and e.r)
			and (not e.fin or (op.igual and op.igual(e))) then
			mejor = e -- (la más vieja que cuadra: dos iguales a la vez se llenan en orden)
		end
	end
	return mejor
end

local function nueva(l, op, t)
	local link = op.link
	local _, id, q = N.Enlace(link)
	local e = { t = t, id = id, link = link, q = q, k = D.MazmorraActual and D.Llamar(D.MazmorraActual) or nil,
		enc = op.enc, lk = op.lk, r = op.r }
	l[#l + 1] = e
	while #l > MAX do
		local viejo = remove(l, 1)
		leidos[viejo], vivos[viejo] = nil, nil
	end
	return e
end

local function sirve(link)
	local _, id, q = N.Enlace(link)
	if not id then return false end
	return not (q and q < 2) -- (lo gris y lo blanco no se anota)
end

---------------------------------------------------------------------------
-- Terminar una tirada: quién ganó, empate, todos pasaron
---------------------------------------------------------------------------
local function orden(a, b)
	if a.g ~= b.g then return a.g and true or false end
	local pa, pb = PRIORIDAD[a.el or ""] or 10, PRIORIDAD[b.el or ""] or 10
	if pa ~= pb then return pa < pb end
	if (a.x or -1) ~= (b.x or -1) then return (a.x or -1) > (b.x or -1) end
	return a.n < b.n
end

local FUENTE = { h = L["el historial de tiradas"], c = L["el chat de botín"], v = L["la ventana de tirada"] }
function Ti.Fuentes(e)
	local t = {}
	for f in gmatch(e.f or "", ".") do
		if FUENTE[f] then t[#t + 1] = FUENTE[f] end
	end
	return concat(t, ", ")
end

local function cerrar(e)
	local js = leer(e)
	-- El ganador: el que dijo el juego o, si no, el mejor número de la mejor elección.
	if e.g then
		local p = js.por[e.g]
		if p then e.ge, e.gx = e.ge or p.el, e.gx or p.x end
	end
	-- Empate: los dos primeros con la misma elección y el mismo número.
	local l = {}
	for _, p in ipairs(js.lista) do
		if p.el and p.el ~= "p" and p.x then l[#l + 1] = p end
	end
	sort(l, orden)
	if not e.emp and l[2] and l[1].x == l[2].x and PRIORIDAD[l[1].el] == PRIORIDAD[l[2].el] then e.emp = true end
	-- Todos pasaron: nadie ganó y los que eligieron, pasaron.
	if not e.g and not e.tp then
		local alguno, todos = false, true
		for _, p in ipairs(js.lista) do
			if p.el then alguno = true if p.el ~= "p" then todos = false end end
		end
		if alguno and todos then e.tp = true end
	end
end

local cerrarLuego
local function terminar(e)
	if e.fin then return end
	e.fin = true
	cerrar(e)
	escribir(e)
	local v = vivos[e]
	if v then v.termino = reloj() end
	local js = leer(e)
	local eligieron = 0
	for _, p in ipairs(js.lista) do if p.el then eligieron = eligieron + 1 end end
	if N.Probado and (e.g or e.tp) and eligieron > 0 then
		N.Probado("mazmorras.tiradas", "si", Ti.Fuentes(e))
	end
	avisar(e)
end
Ti._terminar = terminar

local function cambio(e, f)
	conFuente(e, f)
	if e.fin then cerrar(e) end
	escribir(e)
	avisar(e)
end

-- Lo que no tiene tiempo (llegó solo por el chat o el historial sin duración): se cierra solo después.
local esperando = setmetatable({}, { __mode = "k" })
function cerrarLuego(e)
	if e.fin or vivos[e] or esperando[e] then return end
	esperando[e] = true
	N.Despues(SIN_TIEMPO, function()
		if not e.fin and not vivos[e] then terminar(e) end
	end)
end

-- La tirada sigue viva hasta su tiempo (y unos segundos): luego se cierra con lo que se sepa.
local function vivirHasta(e, seg, r)
	seg = N.LeerNumero(seg)
	if not (seg and seg > 0) and not vivos[e] then return nil end
	local v = vivos[e] or {}
	vivos[e] = v
	v.r = r or v.r
	if seg and seg > 0 then
		local hasta = reloj() + seg
		if not v.hasta or hasta > v.hasta then
			v.hasta = hasta
			N.Despues(seg + MARGEN, function()
				if vivos[e] == v and v.hasta and reloj() >= v.hasta - 0.5 then terminar(e) end
			end)
		end
	end
	return v
end

---------------------------------------------------------------------------
-- Fuente 1: la ventana de tirada del juego (START_LOOT_ROLL)
---------------------------------------------------------------------------
-- 1.8.8 (grupo, M3): con 4 objetos a la vez en una banda de 40 se leían 160 nombres; ahora una sola lectura por
-- segundo (y de nuevo al cambiar el grupo): el mismo dato no se pregunta dos veces.
local cacheGrupo, cacheHasta
local function grupoActual()
	local ya = reloj()
	if cacheGrupo and ya < cacheHasta then return cacheGrupo end
	local out = {}
	local function una(u)
		if not N.SiJuego(rawget(_G, "UnitExists"), u) then return end
		local nombre = N.Texto(D.Llamar(rawget(_G, "UnitName"), u))
		local _, clase = D.Llamar(rawget(_G, "UnitClass"), u)
		out[#out + 1] = { nombre, nombre and N.Texto(clase) }
	end
	if enBanda() then
		local n = N.LeerNumero(D.Llamar(rawget(_G, "GetNumGroupMembers"))) or 0
		for i = 1, math.min(n, 40) do una("raid" .. i) end
	else
		una("player")
		local n = N.LeerNumero(D.Llamar(rawget(_G, "GetNumSubgroupMembers"))) or 0
		for i = 1, math.min(n, 4) do una("party" .. i) end
	end
	cacheGrupo, cacheHasta = out, ya + 1
	return out
end
N.Evento("GROUP_ROSTER_UPDATE", function() cacheGrupo = nil end)

function Ti.Ventana(rollID, rollTime)
	rollID = N.LeerNumero(rollID)
	if not rollID or not activo() or not enGrupo() then return end
	local link = N.Texto(D.Llamar(rawget(_G, "GetLootRollItemLink"), rollID))
	link = link and N.Enlace(link)
	if not link or not sirve(link) then return end
	local l, t = lista(), D.Ahora()
	local e = buscar(l, { r = rollID, link = link }, t) or nueva(l, { r = rollID, link = link }, t)
	e.r = rollID
	local ms = N.LeerNumero(rollTime) or N.LeerNumero(D.Llamar(rawget(_G, "GetLootRollTimeLeft"), rollID))
	if e.fin and not (e.g or e.tp) then
		-- (una tirada que se dio por terminada antes de tiempo: vuelve a la vista, con lo que ya se sabía)
		e.fin = nil
	end
	local v = vivirHasta(e, ms and ms / 1000 or 60, rollID)
	local ocultos = 0
	for _, x in ipairs(grupoActual()) do
		if x[1] then jugador(e, x[1], x[2]) else ocultos = ocultos + 1 end
	end
	if v then v.ocultos = ocultos > 0 and ocultos or nil end
	cambio(e, "v")
	return e
end

---------------------------------------------------------------------------
-- Fuente 2: el historial de tiradas del juego (C_LootHistory)
---------------------------------------------------------------------------
local function hora(x)
	local H = rawget(_G, "C_LootHistory")
	local inicio = N.LeerNumero(x.startTime)
	local ahora = inicio and N.LeerNumero(D.Llamar(H and H.GetLootHistoryTime) or reloj())
	if not ahora or ahora < inicio then return nil end
	return D.Ahora() - (ahora - inicio), inicio, ahora
end

-- Un objeto del historial (EncounterLootDropInfo). alEntrar: lo viejo no se toma (ya estaba o ya pasó).
function Ti.DelHistorial(enc, x, alEntrar)
	if N.Secreto(x) or type(x) ~= "table" then return end
	local lk
	enc, lk = N.LeerNumero(enc), N.LeerNumero(x.lootListKey)
	local link = N.Texto(x.itemHyperlink)
	link = link and N.Enlace(link)
	if not enc or not lk or not link or not sirve(link) then return end
	local l = lista()
	local t, inicio, ahora = hora(x)
	t = t or D.Ahora()
	local w0 = type(x.winner) == "table" and not N.Secreto(x.winner) and N.Texto(x.winner.playerName)
	local todos0 = N.Si(x.allPassed)
	local e = buscar(l, { enc = enc, lk = lk, link = link, igual = function(o)
		return (w0 and o.g == base(w0)) or (todos0 and o.tp) or false
	end }, t)
	if not e then
		if alEntrar and D.Ahora() - t > NUEVA_AL_ENTRAR then return end
		e = nueva(l, { enc = enc, lk = lk, link = link }, t)
	end
	e.enc, e.lk = enc, lk
	local ocultos = 0
	local infos = x.rollInfos
	if type(infos) == "table" and not N.Secreto(infos) then
		for _, ri in ipairs(infos) do
			if type(ri) == "table" and not N.Secreto(ri) then
				local nombre = N.Texto(ri.playerName)
				if N.Si(ri.isSelf) then nombre = nombre or miNombre() end
				if nombre then
					local st = N.LeerNumero(ri.state)
					local _, p = jugador(e, nombre, ri.playerClass, ESTADO[st or -1], ri.roll)
					if N.Si(ri.isWinner) and p then e.g = p.n end
				else
					ocultos = ocultos + 1
				end
			end
		end
	end
	local w = x.winner
	if type(w) == "table" and not N.Secreto(w) then
		local nombre = N.Texto(w.playerName) or (N.Si(w.isSelf) and miNombre())
		if nombre then
			local _, p = jugador(e, nombre, w.playerClass)
			if p then e.g = p.n end
		end
	end
	if N.Si(x.isTied) then e.emp = true end
	if N.Si(x.allPassed) then e.tp = true end
	-- Lo que falta de la tirada: su duración menos lo que ya pasó.
	local dur = N.LeerNumero(x.duration)
	local queda = dur and inicio and ahora and (dur - (ahora - inicio)) or nil
	if not e.fin and queda and queda > 0 then
		local v = vivirHasta(e, queda, nil)
		if v and ocultos > 0 then v.ocultos = ocultos end
	end
	cambio(e, "h")
	if not e.fin and ((e.g or e.tp) or (queda and queda < -MARGEN and not vivos[e])) then terminar(e) end
	if not e.fin then cerrarLuego(e) end
	return e
end

local function leerDrop(enc, lk)
	local H = rawget(_G, "C_LootHistory")
	if type(H) ~= "table" then return end
	local x = D.Llamar(H.GetSortedInfoForDrop, enc, lk)
	if x then return Ti.DelHistorial(enc, x) end
	-- (sin GetSortedInfoForDrop: el del encuentro entero)
	local l = D.Llamar(H.GetSortedDropsForEncounter, enc)
	if type(l) ~= "table" or N.Secreto(l) then return end
	for _, d in ipairs(l) do
		if type(d) == "table" and not N.Secreto(d) and N.LeerNumero(d.lootListKey) == lk then return Ti.DelHistorial(enc, d) end
	end
end

local function leerEncuentro(enc, alEntrar)
	local H = rawget(_G, "C_LootHistory")
	if type(H) ~= "table" then return end
	local l = D.Llamar(H.GetSortedDropsForEncounter, enc)
	if type(l) ~= "table" or N.Secreto(l) then return end
	for _, d in ipairs(l) do Ti.DelHistorial(enc, d, alEntrar) end
end

---------------------------------------------------------------------------
-- Fuente 3: el chat de botín (lo lee BotinGrupo.lua)
---------------------------------------------------------------------------
-- La entrada donde va una línea: la que ya dice lo mismo (la otra fuente llegó antes) o, si no, la más
-- vieja con ese enlace a la que le falta lo que dice la línea. Una línea con otro número del historial
-- («|HlootHistory:N|») nunca va a una entrada con otro número.
local function paraLinea(l, r, nombre, el, t)
	local coincide, falta
	for i = #l, 1, -1 do
		local e = l[i]
		if not cerca(e, t) then break end
		if e.link == r.link and not e.sr and not (r.hist and e.h and e.h ~= r.hist) then
			local p = nombre and leer(e).por[nombre]
			local ya, hueco
			if r.tipo == "gana" then
				ya = nombre ~= nil and e.g == nombre
				hueco = not e.g and not e.tp
			elseif r.tipo == "todos" then
				ya = e.tp and true or false
				hueco = not e.g and not e.tp
			elseif r.tipo == "tira" then
				ya = p ~= nil and p.x ~= nil and p.x == r.tirada
				hueco = not (p and p.x)
			elseif r.tipo == "elige" then
				ya = p ~= nil and p.el ~= nil and p.el == el
				hueco = not (p and p.el)
			elseif r.tipo == "empieza" then
				ya = r.hist ~= nil and e.h == r.hist
				hueco = not e.h and not e.fin
			end
			if ya then coincide = e elseif hueco then falta = e end
		end
	end
	return coincide or falta
end

local NOMBRES_TIPO = { NEED = "n", GREED = "c", ROLL_DISENCHANT = "d", TRANSMOGRIFY = "t" }
local function eleccionDeNombre(s)
	for g, el in pairs(NOMBRES_TIPO) do
		if N.Texto(rawget(_G, g)) == s then return el end
	end
	return nil
end

function Ti.DelChat(texto)
	if not activo() or not enGrupo() then return end
	local Hb = M.Historial
	local r = Hb and Hb.Leer(texto)
	if not r or not sirve(r.link) then return end
	local nombre = r.yo and miNombre() or (r.quien and base(r.quien))
	local l, t = lista(), D.Ahora()
	if r.tipo == "recibo" or r.tipo == "recibe" then
		if not nombre then return end
		-- «X recibe botín» después de ganar una tirada es la misma; si no hubo tirada (maestro despojador),
		-- se anota como «sin tirada», como antes (en grupo y dentro de una instancia).
		for i = #l, 1, -1 do
			local e = l[i]
			if not cerca(e, t) then break end
			if e.link == r.link and (e.g == nombre or (not e.g and not e.tp and not e.sr)) then
				if not e.g then e.g = nombre cambio(e, "c") end
				return e
			end
		end
		if not dentro() then return end
		local e = nueva(l, { link = r.link }, t)
		e.g, e.sr, e.fin = nombre, true, true
		cambio(e, "c")
		return e
	end
	local el = r.eleccion and ELEC[r.eleccion] or (r.nombreTipo and eleccionDeNombre(r.nombreTipo))
	local e = paraLinea(l, r, nombre, el, t) or nueva(l, { link = r.link }, t)
	if r.hist and not e.h then e.h = r.hist end
	if r.tipo == "elige" or r.tipo == "tira" then
		if nombre then jugador(e, nombre, nil, el, r.tirada) end
	elseif r.tipo == "gana" then
		if nombre then
			jugador(e, nombre, nil, el, r.tirada)
			e.g = nombre
			if el then e.ge = el end
			if r.tirada then e.gx = r.tirada end
		end
	elseif r.tipo == "todos" then
		e.tp = true
	end
	cambio(e, "c")
	if (e.g or e.tp) and not e.fin then terminar(e) end
	if not e.fin then cerrarLuego(e) end
	return e
end

---------------------------------------------------------------------------
-- Lo que se lee de fuera
---------------------------------------------------------------------------
function Ti.Lista(n)
	local l = lista()
	local out = {}
	for i = #l, 1, -1 do
		local e = l[i]
		if type(e) == "table" and type(e.link) == "string" then out[#out + 1] = e end
		if n and #out >= n then break end
	end
	return out
end

function Ti.Cuantas() return #lista() end

-- Las que se están tirando o terminaron hace menos de QUEDA segundos (lo de la tarjeta).
function Ti.Vivas()
	local out, ya = {}, reloj()
	-- (lo que ya pasó de su tiempo se cierra aquí también: un temporizador perdido no la deja abierta)
	local vencidas
	for e, v in pairs(vivos) do
		if not e.fin and v.hasta and ya > v.hasta + MARGEN then
			vencidas = vencidas or {}
			vencidas[#vencidas + 1] = e
		end
	end
	for _, e in ipairs(vencidas or {}) do terminar(e) end
	for e, v in pairs(vivos) do
		if not e.fin or (v.termino and ya - v.termino < QUEDA) then out[#out + 1] = e end
	end
	sort(out, function(a, b)
		local ra, rb = vivos[a].r or 1e9, vivos[b].r or 1e9
		if ra ~= rb then return ra < rb end
		return (a.t or 0) < (b.t or 0)
	end)
	return out
end

function Ti.Vivo(e) return vivos[e] end

function Ti.Jugadores(e)
	local js = leer(e)
	local out = {}
	local yo = miNombre() -- 1.8.8 (grupo, M2): cada fila dice si es la tuya (una sola cuenta; la tarjeta y la vista la leen)
	for _, p in ipairs(js.lista) do
		out[#out + 1] = { n = p.n, c = p.c, el = p.el, x = p.x, g = (e.g == p.n) or nil, yo = (yo ~= nil and p.n == yo) or nil }
	end
	sort(out, orden)
	return out
end

-- Una clave para encontrar la entrada otra vez (la vista guarda esto, no la tabla).
function Ti.Clave(e) return tostring(e.t or 0) .. ":" .. tostring(e.id or 0) .. ":" .. tostring(e.enc or "") .. ":" .. tostring(e.lk or e.r or "") end
function Ti.Buscar(clave)
	for _, e in ipairs(lista()) do
		if Ti.Clave(e) == clave then return e end
	end
	return nil
end

function Ti.Borrar()
	local l = lista()
	for i = #l, 1, -1 do
		local e = l[i]
		if e.fin then
			leidos[e], vivos[e] = nil, nil
			remove(l, i)
		end
	end
	avisar(nil)
end

---------------------------------------------------------------------------
-- Eventos
---------------------------------------------------------------------------
local function protegido(fn)
	return function(...)
		local ok, err = pcall(fn, ...)
		if not ok then N.Error(err) end
	end
end

N.Evento("START_LOOT_ROLL", protegido(function(_, rollID, rollTime) Ti.Ventana(rollID, rollTime) end))
N.Evento("LOOT_HISTORY_UPDATE_DROP", protegido(function(_, enc, lk)
	if not activo() or not enGrupo() then return end
	enc, lk = N.LeerNumero(enc), N.LeerNumero(lk)
	if enc and lk then leerDrop(enc, lk) end
end))
N.Evento("LOOT_HISTORY_UPDATE_ENCOUNTER", protegido(function(_, enc)
	if not activo() or not enGrupo() then return end
	enc = N.LeerNumero(enc)
	if enc then leerEncuentro(enc) end
end))
N.Evento("CHAT_MSG_LOOT", protegido(function(_, texto)
	if N.Texto(texto) == nil then return end
	Ti.DelChat(texto)
end))
-- Todas las tiradas de un despojo terminaron: lo que siga abierto de ese momento se cierra al leer el historial.
N.Evento("LOOT_ROLLS_COMPLETE", protegido(function()
	N.UnaSiNo("mazmorras.tiradasCompletas", 2, function()
		local ya = reloj()
		for e, v in pairs(vivos) do
			if not e.fin and v.hasta and ya >= v.hasta then terminar(e) end
		end
	end)
end))

-- Al entrar (o tras un /reload): las tiradas que siguen abiertas y lo reciente del historial.
function Ti.Repasar()
	if not activo() or not enGrupo() then return end
	local ids = D.Llamar(rawget(_G, "GetActiveLootRollIDs"))
	if type(ids) == "table" and not N.Secreto(ids) then
		for _, r in ipairs(ids) do Ti.Ventana(r) end
	end
	local H = rawget(_G, "C_LootHistory")
	local encs = type(H) == "table" and D.Llamar(H.GetAllEncounterInfos)
	if type(encs) == "table" and not N.Secreto(encs) then
		for _, x in ipairs(encs) do
			local enc = type(x) == "table" and not N.Secreto(x) and N.LeerNumero(x.encounterID)
			if enc then leerEncuentro(enc, true) end
		end
	end
	-- Lo guardado que quedó abierto de otra sesión y ya no está vivo: se cierra con lo que se sabía.
	for _, e in ipairs(lista()) do
		if not e.fin and not vivos[e] and D.Ahora() - (e.t or 0) > CERCA then terminar(e) end
	end
end
N.Evento("PLAYER_ENTERING_WORLD", function()
	N.UnaSiNo("mazmorras.tiradasRepaso", 2, function() N.Intentar("mazmorras.tiradasRepaso", Ti.Repasar) end)
end)

if N.PorProbar then
	N.PorProbar({ id = "mazmorras.tiradas", modulo = "mazmorras", orden = 20, sonda = true, version = "1.8.0",
		titulo = L["Quién tiró qué en el botín"],
		paso = L["En grupo, deja que caiga algo que se tire: junto a la ventana de tirada verás quién eligió dado, moneda o pasó, con su número."] })
end

AlfaMazmorras = type(AlfaMazmorras) == "table" and AlfaMazmorras or {}
AlfaMazmorras.Tiradas = function(n) return Ti.Lista(n) end
