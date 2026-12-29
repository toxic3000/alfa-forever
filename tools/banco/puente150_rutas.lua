-- Banco 1.5.0 (oleada 3, C · Rutas): el puente de las pruebas viejas de Rutas.
--
-- Solo el banco. Rutas ya no lee nada del motor (docs/notas-1.5.0/oleada3-C.md):
-- sus datos salen de M.BD (Rutas/Datos.lua: AlfaDatos), la experiencia de M.XP,
-- «Buscar cerca» de M.CercaBuscar, los muelles y «Llévame a…» de N.Viaje, los
-- pines de N.Pines, el grupo de N.Grupo o La Jauría, las recompensas de N.Equipo.
-- Muchas escenas de antes simulaban el motor poniendo una pieza falsa en «Alfa»
-- (A.Codex = {...}, A.Lookup.QuestEnd = ..., A.Nav.GetTravelData = ..., A.Pins =
-- {...}, A.Party, A.Levels, A.QoL, A.Maps, A.Gear, A.ItemDB, A.Dungeons). Aquí cada
-- pieza propia, al llamarse, mira si la escena puso esa pieza falsa y entonces usa
-- la falsa (con las mismas firmas); si no, la propia. Así las pruebas viejas
-- siguen probando lo mismo y las nuevas (prueba_150_o3c_rutas.lua), lo propio.
-- Lo carga tools/banco/run.py después de los addons y de los otros puentes.

local A = rawget(_G, "Alfa")
local N = rawget(_G, "AlfaNucleo")
local M = type(NS_OF) == "function" and NS_OF("Alfa_Rutas") or nil
if type(A) ~= "table" or type(N) ~= "table" or type(M) ~= "table" or type(M.BD) ~= "table" then return end

local function pieza(nombre)
	local v = rawget(A, nombre)
	return type(v) == "table" and v or nil
end
local function fn(t, k) return type(t) == "table" and type(t[k]) == "function" and t[k] or nil end

-- t[k] pasa a ser: si cual() da una función falsa, esa; si no, la propia.
local function puente(t, k, cual)
	local propia = t[k]
	if type(propia) ~= "function" then return end
	t[k] = function(...)
		local f = cual(...)
		if f then return f(...) end
		return propia(...)
	end
end

---------------------------------------------------------------------------
-- Datos: Codex, Lookup, Dungeons, Levels, ItemDB
---------------------------------------------------------------------------
local BD, X = M.BD, M.XP
local function codex(k) return function() return fn(pieza("Codex"), k) end end
puente(BD, "Mision", codex("Quest"))
puente(BD, "Pnj", codex("Npc"))
puente(BD, "ObjetoMundo", codex("Object"))
puente(BD, "Objeto", function() return fn(pieza("Codex"), "Item") or fn(pieza("ItemDB"), "Get") end)
puente(BD, "Listo", codex("IsLoaded"))
puente(BD, "Cargar", function() return fn(pieza("Codex"), "Load") end)
puente(BD, "Nombre", codex("Name"))
puente(BD, "ConRol", codex("WithRole"))
do
	local propia = BD.CadaMision
	BD.CadaMision = function(f)
		local each = fn(pieza("Codex"), "Each")
		if each then return each("quest", f) end
		return propia(f)
	end
end
puente(BD, "Each", codex("Each"))
do
	-- El nombre de un objeto (ItemDB.ItemName / Codex.Name de la escena).
	local propia = M.NombreConocido
	M.NombreConocido = function(id)
		local D = pieza("ItemDB")
		local n = fn(D, "ItemName") and D.ItemName(id)
		if type(n) == "string" and n ~= "" then return n end
		local C = pieza("Codex")
		n = fn(C, "Name") and C.Name("item", id)
		if type(n) == "string" and n ~= "" then return n end
		return propia(id)
	end
end
local function lookup(k) return function() return fn(pieza("Lookup"), k) end end
puente(BD, "Cerca", lookup("Nearest"))
puente(BD, "FinDe", lookup("QuestEnd"))
puente(BD, "ParaQuien", lookup("QuestFor"))
puente(BD, "Altura", lookup("SpawnZ"))
do
	local propia = BD.MazmorraDeMision
	BD.MazmorraDeMision = function(qid)
		local D = pieza("Dungeons")
		if not (fn(D, "List") and fn(D, "Quests")) then return propia(qid) end
		for _, d in ipairs(D.List() or {}) do
			for _, q in ipairs(D.Quests(d.key) or {}) do
				if q.id == tonumber(qid) then return d.key, d.name or d.key end
			end
		end
		return nil
	end
	local propiaE = BD.EntradaMazmorra
	BD.EntradaMazmorra = function(clave)
		local D = pieza("Dungeons")
		local e = fn(D, "Entrance")
		if e then
			local map, x, y, f = e(clave)
			if map and x and y then return { map = map, x = x, y = y, f = f } end
		end
		local g = fn(D, "Get")
		local d = g and g(clave)
		if type(d) == "table" and type(d.entrance) == "table" then return d.entrance end
		return propiaE(clave)
	end
end
puente(X, "Parte", function() return fn(pieza("Levels"), "Share") end)
do
	local propia = X.Enemigo
	X.Enemigo = function(l, m, elite)
		local f = fn(pieza("Levels"), "MobXP")
		if f then return tonumber(f(l, m, elite)) or 0 end
		return propia(l, m, elite)
	end
	local propiaN = X.Nivel
	X.Nivel = function(n)
		local t = pieza("Levels")
		if t and type(t.LEVEL_XP) == "table" then return t.LEVEL_XP[tonumber(n) or 0] end
		return propiaN(n)
	end
	local propiaM = X.Max
	X.Max = function()
		local t = pieza("Levels")
		if t and tonumber(t.MAX_LEVEL) then return tonumber(t.MAX_LEVEL) end
		return propiaM()
	end
	local mt = getmetatable(X.NIVEL)
	if not mt then
		local real = X.NIVEL
		X.NIVEL = setmetatable({}, { __index = function(_, k)
			local t = pieza("Levels")
			if t and type(t.LEVEL_XP) == "table" then return t.LEVEL_XP[k] end
			return real[k]
		end, __len = function() return #real end })
	end
end
do
	local propia = BD.Calidad
	BD.Calidad = function(id)
		local g = fn(pieza("ItemDB"), "Get")
		local r = g and g(id)
		if type(r) == "table" and tonumber(r.quality) then return tonumber(r.quality) end
		return propia(id)
	end
end

-- A.QuestDB de la escena (Escolta: TimeLimit; EnBanco: GetQuest con objetivos «item»):
-- lo que Rutas ahora lee de los datos de Alfa (M.MisionPropia), con la forma de AlfaDatos.
do
	local propia = M.MisionPropia
	M.MisionPropia = function(qid, ...)
		local Q = pieza("QuestDB")
		if not (Q and (fn(Q, "GetQuest") or fn(Q, "TimeLimit"))) then return propia(qid, ...) end
		local q = fn(Q, "GetQuest") and Q.GetQuest(qid)
		local lim = fn(Q, "TimeLimit") and Q.TimeLimit(qid)
		if type(q) ~= "table" and not lim then return nil end
		local ob = {}
		for _, o in ipairs(type(q) == "table" and q.objectives or {}) do
			if o.kind == "item" and o.id then ob[#ob + 1] = 2 ob[#ob + 1] = o.id ob[#ob + 1] = o.count or 1 end
		end
		return { id = qid, limite = tonumber(lim), objetivos = ob }
	end
end

---------------------------------------------------------------------------
-- «Buscar cerca»: Nav.nearby
---------------------------------------------------------------------------
local Cb = M.CercaBuscar
if type(Cb) == "table" then
	local function nb()
		local Nv = pieza("Nav")
		local n = Nv and rawget(Nv, "nearby")
		return type(n) == "table" and n or nil
	end
	puente(Cb, "Find", function() return fn(nb(), "Find") end)
	puente(Cb, "Go", function() return fn(nb(), "Go") end)
	puente(Cb, "Fits", function() return fn(nb(), "Fits") end)
	-- (los tipos: los de Alfa más los que traiga la escena, en la misma tabla; ipairs no ve un proxy)
	local real = Cb.KINDS
	local function sumarTipos()
		local n = nb()
		for _, k in ipairs(n and type(n.KINDS) == "table" and n.KINDS or {}) do
			local esta = false
			for _, r in ipairs(real) do if r.key == k.key then esta = true end end
			if not esta then real[#real + 1] = k end
		end
	end
	local find = Cb.Find
	Cb.Find = function(...) sumarTipos() return find(...) end
end

---------------------------------------------------------------------------
-- La red de viaje: Nav.GetTravelData y Nav.travel (Barcos, «Llévame a…»)
---------------------------------------------------------------------------
local V = N.Viaje
if type(V) == "table" then
	local TIPO = { boat = "barco", zeppelin = "zepelin", tram = "tranvia" }
	-- (el punto de la escena tal cual, con su mapa: M.BD.EnMapa lo usa así)
	local function aMundo(p)
		if not (type(p) == "table" and p.map and p.x and p.y) then return nil end
		local Cl = N.Cliente
		local c, wx, wy
		if Cl and Cl.MapaAMundo then c, wx, wy = Cl.MapaAMundo(p.map, p.x, p.y, p.f) end
		return { map = p.map, x = p.x, y = p.y, f = p.f, c = c, wx = wx, wy = wy, nombre = p.name }
	end
	local function datosFalsos()
		local Nv = pieza("Nav")
		local g = Nv and rawget(Nv, "GetTravelData")
		return type(g) == "function" and g or nil
	end
	-- (con la red de mentira de la escena, la red «está»)
	local listo = V.Listo
	if type(listo) == "function" then V.Listo = function(...) if datosFalsos() then return true end return listo(...) end end
	local propia = V.LugaresDeViaje
	if type(propia) == "function" then
		V.LugaresDeViaje = function()
			local g = datosFalsos()
			if not g then return propia() end
			local d = g() or {}
			local out = { vuelos = {}, transportes = {}, posadas = {} }
			local Tr = rawget(pieza("Nav") or {}, "travel")
			for i, n in ipairs(d.taxi or {}) do
				local p = aMundo(n)
				local nombre = (fn(Tr, "TaxiName") and Tr.TaxiName(n)) or n.name
				if p and not n.class then
					local f = n.faction
					local mia = (UnitFactionGroup and UnitFactionGroup("player")) == "Horde" and 2 or 1
					if not f or f == 3 or f == mia then
						p.id, p.nombre = n.id or -i, nombre
						out.vuelos[#out.vuelos + 1] = p
					end
				end
			end
			for _, inn in ipairs(d.inns or {}) do
				local p = aMundo(inn)
				if p then p.nombre = (fn(Tr, "PlaceName") and Tr.PlaceName(inn)) or inn.name out.posadas[#out.posadas + 1] = p end
			end
			for _, t in ipairs(d.transports or {}) do
				local mia = (UnitFactionGroup and UnitFactionGroup("player")) == "Horde" and 2 or 1
				if TIPO[t.kind] and (not t.faction or t.faction == 3 or t.faction == mia) then
					local a, b = aMundo(t.a), aMundo(t.b)
					if a and b then
						a.nombre = (fn(Tr, "PlaceName") and Tr.PlaceName(t.a)) or t.a.name
						b.nombre = (fn(Tr, "PlaceName") and Tr.PlaceName(t.b)) or t.b.name
						out.transportes[#out.transportes + 1] = { id = t.id, tipo = TIPO[t.kind], a = a, b = b }
					end
				end
			end
			out.portales = d.portals
			return out
		end
		local propiaP = V.Portales
		V.Portales = function()
			local g = datosFalsos()
			if not g then return propiaP and propiaP() or nil end
			local out = {}
			for _, t in ipairs((g() or {}).portals or {}) do
				local a, b = aMundo(t.a), aMundo(t.b)
				if a and b then
					b.nombre = t.b.name or t.name
					local Tr = rawget(pieza("Nav") or {}, "travel")
					if fn(Tr, "PlaceName") then b.nombre = Tr.PlaceName(t.b) or b.nombre end
					out[#out + 1] = { id = t.id, a = a, b = b }
				end
			end
			return out
		end
	end
	local propiaN = V.NombreLugar
	if type(propiaN) == "function" then
		V.NombreLugar = function(p)
			local n = propiaN(p)
			if n then return n end
			return type(p) == "table" and (p.nombre or p.name) or nil
		end
	end
end
-- Los muelles y los destinos se guardan: una escena que cambia los datos falsos los rehace.
if M.Barcos and M.Barcos.Olvidar then
	local Bc = M.Barcos
	local lista = Bc.Lista
	Bc.Lista = function(...) if (function() local Nv = pieza("Nav") return Nv and rawget(Nv, "GetTravelData") end)() then Bc.Olvidar() end return lista(...) end
end

---------------------------------------------------------------------------
-- Pines (A.Pins), grupo (A.Party), comodidades (A.QoL), zonas (A.Maps)
---------------------------------------------------------------------------
local Pn = N.Pines
if type(Pn) == "table" then
	puente(Pn, "Capa", function() return fn(pieza("Pins"), "SetLayer") end)
	puente(Pn, "Limpiar", function() return fn(pieza("Pins"), "ClearLayer") end)
end
local Ag = rawget(_G, "AlfaGrupo")
if type(Ag) == "table" then puente(Ag, "Miembros", function() return fn(pieza("Party"), "Members") end) end
if N.Grupo == nil then
	N.Grupo = setmetatable({}, { __index = function(_, k)
		if k == "Miembros" then return fn(pieza("Party"), "Members") end
		return nil
	end })
end
do
	local propia = N.PorAprender
	N.PorAprender = function(nivel, ...)
		local Q = pieza("QoL")
		local Sp = Q and rawget(Q, "Spells")
		if fn(Sp, "NewAt") then
			local n = 0
			for l = 1, tonumber(nivel) or 0 do
				local ok, lista = pcall(Sp.NewAt, l)
				if ok and type(lista) == "table" then n = n + #lista end
			end
			return n, 0, true
		end
		if type(propia) == "function" then return propia(nivel, ...) end
		return 0, 0, false
	end
end
local Ac = rawget(_G, "AlfaComodidades")
if type(Ac) == "table" then
	local propiaE = Ac.Experiencia
	Ac.Experiencia = function(...)
		local Q = pieza("QoL")
		local Xq = Q and rawget(Q, "XP")
		if fn(Xq, "GetStats") then return Xq.GetStats() end
		if type(propiaE) == "function" then return propiaE(...) end
		return nil
	end
	local propiaV = Ac.Vuelo
	Ac.Vuelo = function(...)
		local Q = pieza("QoL")
		local Fl = Q and rawget(Q, "Flight")
		if type(Fl) == "table" and Fl.node then return Fl.node end
		if type(propiaV) == "function" then return propiaV(...) end
		return nil
	end
end
local Mu = rawget(_G, "AlfaMundo")
if type(Mu) == "table" and type(Mu.NivelesZona) == "function" then
	puente(Mu, "NivelesZona", function() return fn(pieza("Maps"), "GetZoneLevels") end)
end

---------------------------------------------------------------------------
-- Recompensas: A.Gear.QuestPick (lo que el motor juzgaba) -> N.Equipo
---------------------------------------------------------------------------
local Rc = M.Recompensa
if type(Rc) == "table" then
	local propiaO = Rc.Opciones
	Rc.Opciones = function(qid)
		local D = pieza("ItemDB")
		local q = fn(D, "Quest") and D.Quest(qid)
		if type(q) == "table" and type(q.choices) == "table" and #q.choices > 0 then return q.choices end
		local C = pieza("Codex")
		local qc = fn(C, "Quest") and C.Quest(qid)
		if type(qc) == "table" and type(qc.choices) == "table" and #qc.choices > 0 then return qc.choices end
		return propiaO(qid)
	end
end
local E = N.Equipo or {}
local function gear() local G = pieza("Gear") return fn(G, "QuestPick") and G or nil end
do
	-- La escena da QuestPick(qid) -> { entry, choices = { { id, upgrade, pct, score, usable } } };
	-- mientras se juzga esa misión, N.Equipo dice lo mismo de cada objeto, por su id.
	local juicio = {}
	local Rp = M.Recompensa
	if type(Rp) == "table" then
		local propiaDe, propiaComp = Rp.De, Rp.Comparar
		local function conJuicio(qid, f, ...)
			local G = gear()
			if not G then return f(qid, ...) end
			juicio = {}
			local ok, p = pcall(G.QuestPick, qid)
			for _, e in ipairs(ok and type(p) == "table" and p.choices or {}) do if e.id then juicio[tonumber(e.id)] = e end end
			if ok and type(p) == "table" and type(p.entry) == "table" and p.entry.id then
				juicio[tonumber(p.entry.id)] = juicio[tonumber(p.entry.id)] or p.entry
			end
			local antes = N.Equipo
			N.Equipo = {
				Activo = function() return not fn(G, "IsEnabled") or G.IsEnabled() end,
				Comparar = function(id) local e = juicio[id] return e and { usable = e.usable ~= false } or nil end,
				EsMejora = function(id) local e = juicio[id] if e and e.upgrade then return true, e.pct or 1, e.pct end return false end,
				QueMejora = function(id) -- (1.9.9: la cuenta es una sola)
					local e = juicio[id]
					return e and { id = id, usable = e.usable ~= false, mejora = e.upgrade and true or false, delta = e.pct, pct = e.pct,
						puntos = e.score or (e.upgrade and 1) or nil } or nil
				end,
				Puntuar = function(id) local e = juicio[id] return e and (e.score or (e.upgrade and 1) or nil) end,
				TextoGanancia = function(pct) local s = fn(G, "GainText") and G.GainText(pct) return s or (E.TextoGanancia and E.TextoGanancia(pct)) end,
			}
			local r = { pcall(f, qid, ...) }
			N.Equipo = antes
			if not r[1] then error(r[2], 0) end
			return select(2, unpack(r))
		end
		-- A.UI.GearPick.PickFor de la escena (lo que el motor elegía para una meta):
		-- Recompensa.De dice eso mismo, con el nombre y la ganancia de Alfa.
		local deJuicio = function(qid, ...) return conJuicio(qid, propiaDe, ...) end
		Rp.De = function(qid, tipo, ...)
			local u = pieza("UI")
			local GP = u and rawget(u, "GearPick")
			if not fn(GP, "PickFor") then return deJuicio(qid, tipo, ...) end
			if N.Ajuste("rutas.recompensaGuia") == false then return nil end
			local p = GP.PickFor({ t = tipo == "accept" and "accept" or "turnin", quest = tonumber(qid), status = "active" })
			local e = type(p) == "table" and p.entry or nil
			if not (e and tonumber(e.id)) then return nil end
			if tipo == "accept" and not e.upgrade then return nil end
			local gan = e.upgrade and e.pct and E.TextoGanancia and E.TextoGanancia(e.pct * 100) or nil
			return { id = tonumber(e.id), nombre = M.NombreObjeto(tonumber(e.id)), mejora = e.upgrade and true or false, ganancia = gan }
		end
		Rp.Comparar = function(qid, ...) return conJuicio(qid, propiaComp, ...) end
	end
end
