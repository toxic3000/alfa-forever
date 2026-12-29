-- Alfa - Enciclopedia: los índices al revés (toxic3000 / La Jauría). GPL-3.0.
--
-- Los datos de Alfa dicen de dónde sale cada objeto; la enciclopedia también quiere lo
-- contrario: lo que vende o suelta un PNJ, lo que da un cofre o un banco de
-- peces, lo que hay dentro de un contenedor, las misiones que da o pide
-- cada quien y lo que hay en cada zona. Se arman una vez por sesión, por
-- lotes y en segundo plano, solo después de abrir la enciclopedia:
--   objetos  (Catalogo.lua, al preparar las facetas): vende, suelta, da, contiene, receta
--   misiones (I.PrepararMisiones): niveles, bandos y masks, quién las da y las recibe,
--            qué objetos piden o las empiezan, a quién hay que matar, por zona
--   raros    (I.PrepararRaros): la zona y el nivel de cada raro y tesoro
--   servicios (I.PrepararServicios): los PNJ con oficio (vuelo, posada...) por zona
-- Cada fila de vende/suelta/da/contiene es un número: M.Empacar(id, probabilidad).

local ADDON, M = ...
local L, K = M.L, M.K
local I = {}
M.Indices = I

local type, tonumber, ipairs, pairs, pcall = type, tonumber, ipairs, pairs, pcall
local min, sort = math.min, table.sort
local Empacar = M.Empacar

local listos = { objetos = false, misiones = false, raros = false, servicios = false }
function I.Listo(nombre) return listos[nombre] end

local VACIA = {}

local function agregar(t, clave, v)
	if clave == nil then return end
	local l = t[clave]
	if not l then
		l = {}
		t[clave] = l
	end
	l[#l + 1] = v
end

-- Una vez armadas, las listas se guardan como texto ("12,345,678"): ocupan
-- una fracción de lo que ocupa una tabla. Se leen solo al abrir una ficha.
local function compactar(t)
	for k, l in pairs(t) do if type(l) == "table" then t[k] = table.concat(l, ",") end end
	return t
end

local function lista(t, clave)
	local s = clave ~= nil and t[clave]
	if not s then return VACIA end
	if type(s) == "table" then return s end
	local out = {}
	for v in s:gmatch("[^,]+") do out[#out + 1] = tonumber(v) end
	return out
end

---------------------------------------------------------------------------
-- Objetos: se llama una vez por cada registro de objeto (Catalogo.lua)
---------------------------------------------------------------------------
local vende, suelta, da, contiene, receta = {}, {}, {}, {}, {}
local nuevos

function I.Empezar()
	nuevos = { vende = {}, suelta = {}, da = {}, contiene = {}, receta = {} }
end

function I.Objeto(rec)
	local t = nuevos
	if not t then return end
	local id = rec.id
	if rec.kind == "recipe" and rec.spell then t.receta[rec.spell] = id end
	for _, s in ipairs(rec.sources or {}) do
		local tipo = s.type
		if tipo == "vendor" then agregar(t.vende, s.npc, id)
		elseif tipo == "drop" then agregar(t.suelta, s.npc, Empacar(id, s.chance))
		elseif tipo == "object" then agregar(t.da, s.object, Empacar(id, s.chance))
		elseif tipo == "container" then agregar(t.contiene, s.item, Empacar(id, s.chance)) end
	end
end

-- 1.5.0 (basura): lo mismo que I.Objeto, de las fuentes de AlfaDatos tal cual
-- (AlfaDatos.FuentesDe: pnj, obj, vende, dentro), sin armar el registro entero del
-- objeto (B.Item: su ficha, nombres y precios): eran ~9 KB de basura por objeto.
function I.ObjetoFuentes(id, f, hechizoReceta)
	local t = nuevos
	if not t then return end
	if hechizoReceta then t.receta[hechizoReceta] = id end
	if not f then return end
	for _, p in ipairs(f.pnj or VACIA) do agregar(t.suelta, p.id, Empacar(id, p.pct)) end
	for _, p in ipairs(f.obj or VACIA) do agregar(t.da, p.id, Empacar(id, p.pct)) end
	for _, v in ipairs(f.vende or VACIA) do agregar(t.vende, v, id) end
	for _, p in ipairs(f.dentro or VACIA) do agregar(t.contiene, p.id, Empacar(id, p.pct)) end
end

-- 1.5.0 (rendimiento): juntar las listas por partes (sigue() -> ¿queda cuadro?).
-- -> true cuando ya están todas juntas (luego I.Terminar las estrena).
function I.TerminarPaso(sigue)
	local t = nuevos
	if not t then return true end
	local p = t.juntando
	if not p then
		p = { claves = {}, i = 0 }
		for _, nombre in ipairs({ "vende", "suelta", "da", "contiene" }) do
			for k in pairs(t[nombre]) do p.claves[#p.claves + 1] = { nombre, k } end
		end
		t.juntando = p
		return false
	end
	local cl = p.claves
	while p.i < #cl do
		p.i = p.i + 1
		local c = cl[p.i]
		local l = t[c[1]][c[2]]
		if type(l) == "table" then t[c[1]][c[2]] = table.concat(l, ",") end
		if p.i % 256 == 0 and sigue and not sigue() then return p.i >= #cl end
	end
	return true
end

function I.Terminar()
	local t = nuevos
	if not t then return end
	nuevos = nil
	vende, suelta, da, contiene, receta = compactar(t.vende), compactar(t.suelta), compactar(t.da), compactar(t.contiene), t.receta
	listos.objetos = true
	if M.alIndice then K.Llamar(M.alIndice, "objetos") end
end

---------------------------------------------------------------------------
-- 1.5.6 (R2, idea A): lo de arriba viene hecho en el paquete (Alfa_Datos_Objetos,
-- «alreves_obj», tools/datos.py): con él no se arma nada (era la tarea «registros»:
-- ~0,5 s y 74 MB de basura al abrir la Enciclopedia) y cada lista se lee al pedirla.
-- Lo que viste caer en Forever (lo aprendido: N.Aprende.BotinDe) se suma, como antes
-- (AlfaDatos.FuentesDe lo traía).
---------------------------------------------------------------------------
local hechos = false
local function AD() local d = rawget(_G, "AlfaDatos") return type(d) == "table" and d or nil end
function I.UsarHechos()
	if hechos then return true end
	local D = AD()
	if not (D and D.LoQueSuelta and D.ObjetosListos and D.ObjetosListos()) then return false end
	hechos = true
	if not listos.objetos then
		listos.objetos = true
		if M.alIndice then K.Llamar(M.alIndice, "objetos") end
	end
	return true
end

-- { id, %, id, %... } -> { Empacar(id, %) ... } (+ lo aprendido de ese ref que no estaba)
local function empacados(pares, ref)
	local out, ya = {}, {}
	for k = 1, #pares - 1, 2 do
		out[#out + 1] = Empacar(pares[k], pares[k + 1])
		ya[pares[k]] = true
	end
	local Ap = AlfaNucleo and AlfaNucleo.Aprende
	if ref and Ap and type(Ap.BotinDe) == "function" then
		local ok, b = pcall(Ap.BotinDe, ref)
		if ok and type(b) == "table" then
			for _, x in ipairs(b) do
				if type(x) == "table" and x.id and not ya[x.id] then out[#out + 1] = Empacar(x.id, x.pct) ya[x.id] = true end
			end
		end
	end
	return out
end

function I.Vende(npc)
	if not hechos then return lista(vende, npc) end
	local D = AD()
	local out = {}
	for _, v in ipairs(D.Vende and D.Vende(npc) or VACIA) do
		if v.id and D.Tiene("catalogo", v.id) then out[#out + 1] = v.id end
	end
	sort(out)
	return out
end
function I.Suelta(npc)
	if not hechos then return lista(suelta, npc) end
	return empacados(AD().LoQueSuelta(npc), tonumber(npc))
end
function I.Da(objeto)
	if not hechos then return lista(da, objeto) end
	local n = tonumber(objeto)
	return empacados(AD().LoQueDa(objeto), n and -n)
end
function I.Contiene(item)
	if not hechos then return lista(contiene, item) end
	return empacados(AD().LoQueContiene(item))
end
function I.Receta(hechizo)
	if not hechos then return hechizo and receta[hechizo] or nil end
	return hechizo and AD().ObjetoDeReceta(hechizo) or nil
end

---------------------------------------------------------------------------
-- Misiones: sus datos en columnas por fila del catálogo de misiones (nivel,
-- nivel mínimo, bando, razas, clases) y las listas al revés por id.
---------------------------------------------------------------------------
local filaDe = {}   -- id de misión -> fila del catálogo
local col = { nivel = {}, min = {}, bando = {}, razas = {}, clases = {} }
local daNpc, recibeNpc, daObjeto, empiezaItem, pideItem, pideMatar, porZona = {}, {}, {}, {}, {}, {}, {}

function I.MisionesListas() return listos.misiones end

local function pasoMisiones()
	local C = M.DatosListos()
	local c = M.Cat.Col("mision")
	local n = c and c.n or 0
	local i = 0
	local t = { filaDe = {}, nivel = {}, min = {}, bando = {}, razas = {}, clases = {},
		daNpc = {}, recibeNpc = {}, daObjeto = {}, empiezaItem = {}, pideItem = {}, pideMatar = {}, porZona = {} }
	return function()
		if not (C and c) then return true end
		local hasta = min(n, i + 150)
		for j = i + 1, hasta do
			if j - i > 1 and j % 8 == 0 and not M.Sigue() then hasta = j - 1 break end
			local id = c.id[j]
			local q = C.Quest(id)
			t.filaDe[id] = j
			if q then
				t.nivel[j], t.min[j] = q.level or false, q.minLevel or false
				t.bando[j], t.razas[j], t.clases[j] = q.faction or false, q.races or false, q.classes or false
				for _, x in ipairs(q.start and q.start.npc or VACIA) do agregar(t.daNpc, x, id) end
				for _, o in ipairs(q.start and q.start.object or VACIA) do agregar(t.daObjeto, o, id) end
				for _, it in ipairs(q.start and q.start.item or VACIA) do agregar(t.empiezaItem, it, id) end
				for _, x in ipairs(q["end"] and q["end"].npc or VACIA) do agregar(t.recibeNpc, x, id) end
				for _, o in ipairs(q.objectives or VACIA) do
					if o.type == "item" and o.id then agregar(t.pideItem, o.id, id)
					elseif o.type == "kill" and o.id then agregar(t.pideMatar, o.id, id) end
				end
				if q.zone then agregar(t.porZona, q.zone, id) end
			else
				t.nivel[j], t.min[j], t.bando[j], t.razas[j], t.clases[j] = false, false, false, false, false
			end
		end
		i = hasta
		if i >= n then
			filaDe = t.filaDe
			col = { nivel = t.nivel, min = t.min, bando = t.bando, razas = t.razas, clases = t.clases }
			daNpc, recibeNpc, daObjeto = compactar(t.daNpc), compactar(t.recibeNpc), compactar(t.daObjeto)
			empiezaItem, pideItem, pideMatar, porZona = compactar(t.empiezaItem), compactar(t.pideItem), compactar(t.pideMatar), t.porZona
			local nivel = col.nivel
			for _, lista in pairs(porZona) do
				sort(lista, function(a, b)
					local la, lb = nivel[filaDe[a]] or 0, nivel[filaDe[b]] or 0
					if la ~= lb then return la < lb end
					return a < b
				end)
			end
			return true
		end
		return false
	end
end

-- 1.5.6 (R2, idea A): con los índices hechos de AlfaDatos (alreves: quién da y recibe cada
-- misión, qué objeto la empieza, qué piden, en qué zona se toma) aquí solo quedan las
-- columnas de cada fila, de una pasada por el texto (AlfaDatos.Recorrer, sin armar cada
-- misión: eran 30 MB de basura), y la zona de las pocas que el paquete no sabe.
local misionesHechas = false
local extraZona = {}      -- zona -> { id, ... } (las que el paquete no sabía; las calcula el juego)
local porZonaCache = {}   -- zona -> lista en orden (hechas + extra)
local function pasoMisionesHechas()
	local C = M.DatosListos()
	local c = M.Cat.Col("mision")
	local D = AD()
	local filas = c and c.filaDe and c.filaDe.quest or VACIA
	local t = { filaDe = {}, nivel = {}, min = {}, bando = {}, razas = {}, clases = {}, extra = {} }
	local cursor, sinZona, z
	local fn = function(id, blq, a, hasta)
		local j = filas[id]
		if not j then return end
		local nivel, minimo, razas, clases = D.CamposEn(blq, a, hasta, 1, 2, 3, 4)
		t.filaDe[id] = j
		t.nivel[j] = (nivel or 0) > 0 and nivel or false
		t.min[j] = (minimo or 0) > 0 and minimo or false
		t.bando[j] = D.LadoDeRazas((razas or 0) > 0 and razas or nil) or false
		t.razas[j] = (razas or 0) > 0 and razas or false
		t.clases[j] = (clases or 0) > 0 and clases or false
	end
	return function()
		if not (C and c and D) then return true end
		if cursor ~= false then
			cursor = D.Recorrer("misiones", fn, cursor or nil, M.Sigue)
			if cursor then return false end
			cursor = false
			-- (las filas sin línea en el paquete: lo aprendido)
			for j = 1, c.n do
				if t.nivel[j] == nil then
					t.filaDe[c.id[j]] = j
					t.nivel[j], t.min[j], t.bando[j], t.razas[j], t.clases[j] = false, false, false, false, false
					local q = C.Quest(c.id[j])
					if q then
						t.nivel[j], t.min[j] = q.level or false, q.minLevel or false
						t.bando[j], t.razas[j], t.clases[j] = q.faction or false, q.races or false, q.classes or false
					end
				end
			end
			if not M.Sigue() then return false end
		end
		-- La zona de las que el paquete no sabe (unas 400: las de mazmorras y las de Forever)
		sinZona = sinZona or D.MisionesSinZona()
		z = z or 0
		while z < #sinZona do
			z = z + 1
			local id = sinZona[z]
			local q = C.Quest(id)
			if q and q.zone then agregar(t.extra, q.zone, id) end
			if z % 16 == 0 and not M.Sigue() then return false end
		end
		filaDe = t.filaDe
		col = { nivel = t.nivel, min = t.min, bando = t.bando, razas = t.razas, clases = t.clases }
		extraZona, porZonaCache = t.extra, {}
		misionesHechas = true
		return true
	end
end

local function empezarMisiones(fn)
	if M.Corriendo("misiones") then
		if fn then M.Tarea("misiones", nil, fn) end
		return
	end
	local D = AD()
	local paso = (D and D.Recorrer and D.CamposEn and D.MisionesDeZona and D.IndicesHechos and D.IndicesHechos())
		and pasoMisionesHechas() or pasoMisiones()
	M.Tarea("misiones", paso, function(ok)
		listos.misiones = ok
		if M.alIndice then K.Llamar(M.alIndice, "misiones") end
		if fn then M.Luego(function() K.Llamar(fn, ok) end) end
	end)
end

function I.PrepararMisiones(fn)
	if listos.misiones then return K.Llamar(fn, true) end
	if not M.DatosListos() then return K.Llamar(fn, false) end
	-- Necesita el catálogo de misiones (sus filas).
	M.Cat.Pedir("mision", function(ok)
		if ok then empezarMisiones(fn) elseif fn then K.Llamar(fn, false) end
	end)
end

function I.NivelFila(j) local v = col.nivel[j] return v or nil end
function I.NivelMision(id) local j = filaDe[id] return j and I.NivelFila(j) end
-- (1.5.6: con los índices hechos, de AlfaDatos al pedirlos; sin ellos, lo armado arriba)
local function deAD(f, x)
	local D = AD()
	local fn = D and D[f]
	if type(fn) ~= "function" or x == nil then return VACIA end
	local ok, l = pcall(fn, x)
	return ok and type(l) == "table" and l or VACIA
end
function I.DaNpc(npc) if misionesHechas then return deAD("DaMisiones", tonumber(npc)) end return lista(daNpc, npc) end
function I.RecibeNpc(npc) if misionesHechas then return deAD("RecibeMisiones", tonumber(npc)) end return lista(recibeNpc, npc) end
function I.DaObjeto(obj)
	local n = tonumber(obj)
	if misionesHechas then return deAD("DaMisiones", n and -n) end
	return lista(daObjeto, obj)
end
function I.EmpiezaItem(item) if misionesHechas then return deAD("EmpiezanCon", tonumber(item)) end return lista(empiezaItem, item) end
function I.PideItem(item) if misionesHechas then return deAD("PideObjeto", tonumber(item)) end return lista(pideItem, item) end
function I.PideMatar(npc) if misionesHechas then return deAD("ObjetivosDePnj", tonumber(npc)) end return lista(pideMatar, npc) end
function I.PorZona(zona)
	if not misionesHechas then return porZona[zona] or VACIA end
	local l = porZonaCache[zona]
	if l then return l end
	local hechas = deAD("MisionesDeZona", zona)
	local extra = extraZona[zona]
	if not extra then
		l = hechas
	else
		-- (las de la zona que calculó el juego, en su lugar: por nivel y por id, como las hechas)
		l = {}
		for _, q in ipairs(hechas) do l[#l + 1] = q end
		for _, q in ipairs(extra) do l[#l + 1] = q end
		sort(l, function(a, b)
			local la, lb = col.nivel[filaDe[a]] or 0, col.nivel[filaDe[b]] or 0
			if la ~= lb then return la < lb end
			return a < b
		end)
	end
	porZonaCache[zona] = l
	return l
end

-- ¿La puedes tomar? (bando, raza, clase, nivel y que no la hayas hecho), con
-- las reglas de Alfa (M.Lk.QuestBlock, Datos.lua).
local ligera = {}
local jugador
AlfaNucleo.Evento("PLAYER_LEVEL_UP", function() jugador = nil end)

local function bloqueoFila(j, id)
	local Lk = M.Lk
	if not (j and Lk and Lk.QuestBlock and Lk.PlayerInfo) then return nil end
	if not jugador then jugador = Lk.PlayerInfo() end
	ligera.id = id
	ligera.faction = col.bando[j] or nil
	ligera.races = col.razas[j] or nil
	ligera.classes = col.clases[j] or nil
	ligera.minLevel = col.min[j] or nil
	local ok, why = pcall(Lk.QuestBlock, ligera, jugador)
	return ok and why or nil
end

function I.ParaMiFila(j)
	local c = M.Cat.Col("mision")
	return c and bloqueoFila(j, c.id[j]) == nil or false
end

function I.MisionParaMi(id)
	local j = filaDe[id]
	if not j then return false end
	return bloqueoFila(j, id) == nil
end

---------------------------------------------------------------------------
-- Raros y tesoros: su zona (la del primer lugar donde aparecen) y su nivel
---------------------------------------------------------------------------
local raro = {} -- "rare:61" -> { zona, nivel, elite }

function I.RarosListos() return listos.raros end

local function pasoRaros()
	local C = M.DatosListos()
	local lista = {}
	-- (1.5.0: las filas del catálogo de raros, ya armado)
	local c = M.Cat.Col("raro")
	for i = 1, c and c.n or 0 do lista[#lista + 1] = { M.Cat.Kind(c, i), c.id[i] } end
	local i = 0
	local t = {}
	return function()
		if not C then return true end
		local hasta = min(#lista, i + 100)
		for j = i + 1, hasta do
			-- 1.5.9 (tirones): cada registro trae todos sus lugares (los de un cofre común, 141 KB): los 100 de un
			-- paso, sin mirar el reloj, eran los trozos de fondo de 44-57 ms del juego de Toxic.
			if j - i > 1 and not M.Sigue() then hasta = j - 1 break end
			local kind, id = lista[j][1], lista[j][2]
			local rec = kind == "rare" and C.Npc(id) or C.Object(id)
			if rec then
				local s = rec.spawns and rec.spawns[1]
				t[kind .. ":" .. id] = { zona = s and s.map, nivel = rec.level, elite = rec.elite }
			end
		end
		i = hasta
		if i >= #lista then raro = t return true end
		return false
	end
end

function I.PrepararRaros(fn)
	if listos.raros then return K.Llamar(fn, true) end
	if not M.DatosListos() then return K.Llamar(fn, false) end
	if M.Corriendo("raros") then
		if fn then M.Tarea("raros", nil, fn) end
		return
	end
	M.Cat.Pedir("raro", function(bien)
		if not bien then if fn then K.Llamar(fn, false) end return end
		M.Tarea("raros", pasoRaros(), function(ok)
			listos.raros = ok
			if M.alIndice then K.Llamar(M.alIndice, "raros") end
			if fn then M.Luego(function() K.Llamar(fn, ok) end) end
		end)
	end)
end

function I.Raro(kind, id) return raro[kind .. ":" .. tostring(id)] end
function I.ZonaRaro(kind, id) local r = raro[kind .. ":" .. tostring(id)] return r and r.zona end

-- Los raros y tesoros de una zona: { { kind, id }, ... }
function I.RarosDeZona(zona)
	local out = {}
	for clave, r in pairs(raro) do
		if r.zona == zona then
			local kind, id = clave:match("^(%a+):(%d+)$")
			out[#out + 1] = { kind = kind, id = tonumber(id), nivel = r.nivel }
		end
	end
	sort(out, function(a, b)
		if a.kind ~= b.kind then return a.kind == "rare" end
		return (a.nivel or 0) < (b.nivel or 0)
	end)
	return out
end

---------------------------------------------------------------------------
-- Servicios: los PNJ con oficio, por zona
---------------------------------------------------------------------------
local servicios = {} -- zona -> { [rol] = { npc, ... } }
local SERVICIOS = { "flightmaster", "innkeeper", "banker", "auctioneer", "repair", "stablemaster", "battlemaster", "spirithealer", "weapon", "trainer" }

function I.ServiciosListos() return listos.servicios end

local function pasoServicios()
	local C = M.DatosListos()
	local trabajo = {}
	if C then
		for _, rol in ipairs(SERVICIOS) do
			for _, id in ipairs(C.WithRole(rol) or VACIA) do trabajo[#trabajo + 1] = { rol, id } end
		end
	end
	local i = 0
	local t = {}
	return function()
		if not C then return true end
		local hasta = min(#trabajo, i + 120)
		for j = i + 1, hasta do
			if j - i > 1 and not M.Sigue() then hasta = j - 1 break end -- (1.5.9: como los raros)
			local rol, id = trabajo[j][1], trabajo[j][2]
			local npc = C.Npc(id)
			if npc then
				local vistos = {}
				for _, s in ipairs(npc.spawns or VACIA) do
					if s.map and not vistos[s.map] then
						vistos[s.map] = true
						local z = t[s.map]
						if not z then z = {} t[s.map] = z end
						agregar(z, rol, id)
					end
				end
			end
		end
		i = hasta
		if i >= #trabajo then servicios = t return true end
		return false
	end
end

function I.PrepararServicios(fn)
	if listos.servicios then return K.Llamar(fn, true) end
	if not M.DatosListos() then return K.Llamar(fn, false) end
	if M.Corriendo("servicios") then
		if fn then M.Tarea("servicios", nil, fn) end
		return
	end
	-- (los oficios de cada PNJ salen al armar el catálogo de PNJ)
	M.Cat.Pedir("pnj", function(bien)
		if not bien then if fn then K.Llamar(fn, false) end return end
		M.Tarea("servicios", pasoServicios(), function(ok)
			listos.servicios = ok
			if M.alIndice then K.Llamar(M.alIndice, "servicios") end
			if fn then M.Luego(function() K.Llamar(fn, ok) end) end
		end)
	end)
end

function I.Servicios(zona) return servicios[zona] end
I.SERVICIOS = SERVICIOS

-- Las mazmorras y bandas cuya entrada está en esta zona.
function I.MazmorrasDeZona(zona)
	local C = M.DatosListos()
	local out = {}
	if not C then return out end
	C.Each("instance", function(mapa)
		local inst = C.Instance(mapa)
		if inst and inst.entrance and inst.entrance.map == zona then out[#out + 1] = inst end
	end)
	sort(out, function(a, b) return ((a.levels or VACIA)[1] or 0) < ((b.levels or VACIA)[1] or 0) end)
	return out
end
