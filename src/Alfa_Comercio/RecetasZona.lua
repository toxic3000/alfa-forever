-- Alfa - Comercio: las recetas que te faltan cerca de ti (toxic3000 / La Jauría). GPL-3.0. 1.3.8.
--
-- Para un oficio: las recetas que se compran a un vendedor y que aún no
-- tienes, las de tu zona primero y luego las más cercanas de tu continente,
-- con su vendedor, dónde está y si ya te alcanza la habilidad. 1.5.0: todo
-- sale de los datos de Alfa (el catálogo de objetos, AlfaDatos.Objeto: el
-- oficio, la habilidad que piden y el hechizo que enseñan; quién las vende,
-- AlfaDatos.FuentesDe/Fuentes; los PNJ, su lado y dónde están, AlfaDatos.Info
-- y Lugares). R45: una receta de existencias limitadas es la que su vendedor
-- tiene con tope (AlfaDatos.Vende: maximo > 0, el maxcount de las bases).
-- Lo de entrenador (lo que enseña tu instructor) lo dice la guía: aquí va su
-- botón «Tu instructor más cercano».
--
-- Nada pesado de golpe: el índice (oficio -> recetas de vendedor) se arma una
-- vez por sesión, en una tarea que cede cada tanto (M.Tarea, nunca en
-- combate), y cada consulta solo mira las de un oficio.
-- «Ya la tienes»: las recetas que guardó Recetas.lua al abrir tu oficio
-- (por el hechizo que enseña) o, si el juego lo sabe, IsPlayerSpell.
--
--   Rz.Listo() -> bool                     ¿ya está el índice?
--   Rz.Preparar(alTerminar)                arma el índice (una vez; carga los datos fuera de combate)
--   Rz.Buscar(linea, rank) -> { { id, nombre, req, puede, vendedor, map, x, y, f, zona, aqui, dist, limitada }, ... }, motivo
--   Rz.Ir(x) -> bool                       la flecha al vendedor (tu clic)

local _, M = ...
local N = AlfaNucleo
local L = M.L

local type, pairs, ipairs, tonumber, pcall, format, sqrt, sort = type, pairs, ipairs, tonumber, pcall, string.format, math.sqrt, table.sort

local Rz = {}
M.RecetasZona = Rz

Rz.MAX = 8          -- recetas a la vista por oficio
Rz.PRONTO = 25      -- puntos de habilidad: «pronto la puedes aprender»

local indice        -- skillLine -> { { id, req, spell, vendedores = { npc, ... }, limitada }, ... }
local preparando = false
local esperan = {}
local npcs = {}     -- npc -> { nombre, faccion, spawns } | false

local function secreto(v) return type(v) ~= "nil" and issecretvalue ~= nil and issecretvalue(v) and true or false end

-- Los datos de Alfa con el catálogo de objetos (se carga a pedido, nunca en combate).
local function datos(cargar)
	local AD = M.Lista and M.Lista.Datos and M.Lista.Datos(cargar) or nil
	if not (AD and AD.Objeto and AD.CadaObjeto) then return nil end
	if AD.ObjetosListos and AD.ObjetosListos() then return AD end
	if not cargar or (InCombatLockdown and InCombatLockdown()) or not AD.CargarObjetos then return nil end
	local ok, si = pcall(AD.CargarObjetos)
	return ok and si and AD or nil
end

local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

function Rz.Listo() return indice ~= nil end

local function avisar()
	local lista = esperan
	esperan = {}
	for _, fn in ipairs(lista) do pcall(fn) end
end

-- R45: ¿este vendedor tiene la receta con tope (maxcount > 0)?
local topes = {} -- npc -> { [item] = maximo } | false
function Rz.Tope(AD, npc, item)
	local t = topes[npc]
	if t == nil then
		t = false
		local ok, l = pcall(AD.Vende, npc)
		if ok and type(l) == "table" then
			t = {}
			for _, v in ipairs(l) do if v.id then t[v.id] = tonumber(v.maximo) or 0 end end
		end
		topes[npc] = t
	end
	return t and t[item] or nil
end

local function vendedoresDe(AD, id)
	local f
	if AD.FuentesDe then f = select(2, pcall(AD.FuentesDe, id)) end
	if type(f) ~= "table" or #(f.vende or {}) == 0 then f = AD.Fuentes and select(2, pcall(AD.Fuentes, id)) or nil end
	return type(f) == "table" and f.vende or nil
end

local function armar(AD)
	local ids = {}
	AD.CadaObjeto(function(id)
		if type(id) == "number" then ids[#ids + 1] = id end
	end)
	local t = {}
	for i, id in ipairs(ids) do
		local ok, rec = pcall(AD.Objeto, id)
		if ok and type(rec) == "table" and rec.grupo == "recipe" and type(rec.oficio) == "number" and rec.oficio > 0 then
			local vend = vendedoresDe(AD, id)
			if type(vend) == "table" and #vend > 0 then
				local limitada = false
				for _, npc in ipairs(vend) do
					if (Rz.Tope(AD, npc, id) or 0) > 0 then limitada = true break end
				end
				local lista = t[rec.oficio]
				if not lista then
					lista = {}
					t[rec.oficio] = lista
				end
				lista[#lista + 1] = { id = id, req = tonumber(rec.rango) or 1, spell = rec.hechizo, vendedores = vend, limitada = limitada }
			end
		end
		if i % 25 == 0 then M.Ceder() end
	end
	return t
end

-- Arma el índice (una vez por sesión). alTerminar corre al tenerlo.
function Rz.Preparar(alTerminar)
	if indice then
		if alTerminar then pcall(alTerminar) end
		return true
	end
	if alTerminar then esperan[#esperan + 1] = alTerminar end
	if preparando then return false end
	if enCombate() then return false end
	local C = datos(true)
	if not C then return false end
	preparando = true
	local puesta = M.Tarea("recetasZona", function()
		-- Sin pcall alrededor: M.Ceder no puede ceder a través de él (un error
		-- lo atrapa M.Tarea y llega a alFallar).
		indice = armar(C) or {}
		preparando = false
		avisar()
	end, function()
		indice, preparando = {}, false
		avisar()
	end)
	if not puesta then preparando = false end
	return false
end

-- Para las pruebas.
function Rz.Olvidar() indice, preparando, npcs, topes = nil, false, {}, {} end

---------------------------------------------------------------------------
-- Buscar
---------------------------------------------------------------------------

local FACCION = { Alliance = "A", Horde = "H" }

local function miFaccion()
	local f = UnitFactionGroup and UnitFactionGroup("player")
	if secreto(f) then return nil end
	return FACCION[f]
end

local function amigo(faccion, yo)
	return faccion == nil or faccion == "" or faccion == "AH" or (yo ~= nil and faccion:find(yo, 1, true) ~= nil)
end

local function npc(id)
	local hit = npcs[id]
	if hit ~= nil then return hit or nil end
	local AD = M.Lista and M.Lista.Datos and M.Lista.Datos(false)
	local ok, lugares = false, nil
	if AD and AD.Lugares then ok, lugares = pcall(AD.Lugares, id) end
	if not ok or type(lugares) ~= "table" or #lugares == 0 then
		npcs[id] = false
		return nil
	end
	local info = AD.Info and select(2, pcall(AD.Info, id)) or nil
	local nombre = AD.Nombre and select(2, pcall(AD.Nombre, "pnj", id)) or nil
	-- (los puntos dentro de una instancia traen su altura: esos no se cuentan)
	local spawns = {}
	for _, l in ipairs(lugares) do if l.z == nil then spawns[#spawns + 1] = l end end
	if #spawns == 0 then
		npcs[id] = false
		return nil
	end
	local x = { nombre = type(nombre) == "string" and nombre or nil, faccion = type(info) == "table" and info.lado or nil, spawns = spawns }
	npcs[id] = x
	return x
end

local Cl = N.Cliente

local function mapaActual()
	local C = C_Map
	if not (C and C.GetBestMapForUnit) then return nil end
	local ok, m = pcall(C.GetBestMapForUnit, "player")
	if not ok or secreto(m) then return nil end
	return tonumber(m)
end

local function aqui()
	local ok, c, x, y = pcall(Cl.PosicionJugador)
	if ok and c and type(x) == "number" and type(y) == "number" then return c, x, y end
	return nil
end

local function mundo(s)
	local ok, c, x, y = pcall(Cl.MapaAMundo, s.map, s.x, s.y, s.f)
	if ok and c and type(x) == "number" and type(y) == "number" then return c, x, y end
	return nil
end

local function nombreMapa(map)
	local n = Cl.NombreMapaJuego(map)
	if type(n) == "string" and n ~= "" then return n end
	return nil
end

-- ¿Ya la tienes? (las recetas de este personaje que vio Recetas.lua, o el juego)
local function conocidas()
	local por = {}
	if not M.TodasLasRecetas then return por end
	local ok, todas = pcall(M.TodasLasRecetas)
	if not ok or type(todas) ~= "table" then return por end
	for _, e in ipairs(todas) do
		if e.propio and e.id then por[tonumber(e.id) or e.id] = true end
	end
	return por
end

local function laTienes(spell, por)
	if type(spell) ~= "number" then return false end
	if por[spell] then return true end
	local ok, si = pcall(Cl.HechizoDelJugador, spell)
	if ok and si == true then return true end
	return false
end

-- -> lista, motivo ("cargando" | "combate" | "codex" | nil)
function Rz.Buscar(linea, rank)
	linea = tonumber(linea)
	if not indice then
		if enCombate() then return {}, "combate" end
		Rz.Preparar()
		return {}, indice and nil or (datos(false) and "cargando" or "codex")
	end
	local lista = linea and indice[linea]
	if not lista then return {}, nil end
	rank = tonumber(rank) or 0
	local yo = miFaccion()
	local mapa = mapaActual()
	local c0, x0, y0 = aqui()
	local por = conocidas()
	local out = {}
	for _, r in ipairs(lista) do
		if r.req <= rank + Rz.PRONTO and not laTienes(r.spell, por) then
			-- El vendedor más cercano de los que te venden (de tu facción).
			local mejor
			for _, nid in ipairs(r.vendedores) do
				local p = npc(nid)
				if p and amigo(p.faccion, yo) then
					for _, s in ipairs(p.spawns) do
						if type(s.map) == "number" and type(s.x) == "number" and type(s.y) == "number" then
							local c, wx, wy = mundo(s)
							local dist
							if c and c0 and c == c0 then dist = sqrt((wx - x0) ^ 2 + (wy - y0) ^ 2) end
							local esta = mapa ~= nil and s.map == mapa
							local cand = { npc = nid, nombre = p.nombre, map = s.map, x = s.x, y = s.y, f = s.f, aqui = esta, dist = dist }
							if not mejor or (cand.aqui and not mejor.aqui)
								or (cand.aqui == mejor.aqui and (cand.dist or 1e12) < (mejor.dist or 1e12)) then
								mejor = cand
							end
						end
					end
				end
			end
			-- Solo lo de tu zona o de tu continente.
			if mejor and (mejor.aqui or mejor.dist) then
				out[#out + 1] = {
					id = r.id, nombre = M.NombreObjeto(r.id), req = r.req, puede = r.req <= rank,
					vendedor = type(mejor.nombre) == "string" and mejor.nombre or "?", npc = mejor.npc,
					map = mejor.map, x = mejor.x, y = mejor.y, f = mejor.f,
					zona = nombreMapa(mejor.map), aqui = mejor.aqui, dist = mejor.dist, limitada = r.limitada,
				}
			end
		end
	end
	sort(out, function(a, b)
		if a.aqui ~= b.aqui then return a.aqui end
		if a.puede ~= b.puede then return a.puede end
		local da, db = a.dist or 1e12, b.dist or 1e12
		if da ~= db then return da < db end
		return a.req < b.req
	end)
	while #out > Rz.MAX do out[#out] = nil end
	return out, nil
end

-- La flecha al vendedor (tu clic).
function Rz.Ir(x)
	local Nav = N.Viaje
	if type(x) ~= "table" or not (Nav and Nav.Destino) then return false end
	local ok, si = pcall(Nav.Destino, x.map, x.x, x.y, format(L["%s (recetas)"], x.vendedor or "?"), x.f)
	if ok and si ~= false then
		if N.EmpezarRuta then pcall(N.EmpezarRuta) end
		return true
	end
	N.Imprimir(L["No pude buscar el lugar más cercano. Prueba de nuevo en un momento; si sigue, /alfa diagnostico lo revisa."])
	return false
end

-- Al terminar el combate, lo que se quedó esperando el índice.
N.Evento("PLAYER_REGEN_ENABLED", function()
	if not indice and #esperan > 0 then Rz.Preparar() end
end)
