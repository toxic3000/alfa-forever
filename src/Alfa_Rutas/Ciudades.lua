-- Alfa - Rutas: «Llévame a…» por ciudad (1.4.3, 40). toxic3000 / La Jauría. GPL-3.0.
--
-- En la ventana «Llévame a…», «Por ciudad»: las capitales de tu bando (y la
-- ciudad donde estás, si tiene banco) y, al elegir una, lo que hay ahí ya
-- armado por categoría: el banco, la casa de subastas, el maestro de tu
-- clase, los maestros de oficio (los tuyos primero), el buzón y la posada.
-- Un clic y la flecha te lleva (con vuelos, barcos y a pie: el camino del
-- motor). Es «Buscar cerca» pero para una ciudad que eliges, aunque estés
-- lejos de ella.
-- Los datos: los papeles de los PNJ del Codex ("banker", "auctioneer",
-- "innkeeper", "class:MAGE", "trainer:186") y los buzones (objetos con
-- mailbox), solo los amistosos para tu bando y fuera de instancias; de cada
-- PNJ, su lugar en el mapa de esa ciudad. El Codex se carga con tu clic
-- (nunca en combate) y se lee poco a poco (Tareas.lua); lo leído se guarda
-- en la sesión.
--
--   Cu.Lista() -> { { map, nombre, aqui } }       las ciudades para ti
--   Cu.Servicios(map, alTerminar(lista | nil, motivo))
--       lista = { { tipo, nombre (la categoría), quien, map, x, y, f, z, icono } }
--   Cu.Ir(s) -> ok          la flecha al servicio
--   Cu.Olvidar()           (banco)

local ADDON, M = ...
local L, N = M.L, M.N
local Cu = {}
M.Ciudades = Cu

local type, ipairs, pairs, pcall, tonumber, tostring = type, ipairs, pairs, pcall, tonumber, tostring
local format, sort = string.format, table.sort

-- Las capitales (uiMapID) y su bando.
local CAPITALES = {
	{ map = 1453, f = "Alliance" }, -- Ventormenta
	{ map = 1455, f = "Alliance" }, -- Forjaz
	{ map = 1457, f = "Alliance" }, -- Darnassus
	{ map = 1454, f = "Horde" },    -- Orgrimmar
	{ map = 1456, f = "Horde" },    -- Cima del Trueno
	{ map = 1458, f = "Horde" },    -- Entrañas
}
Cu.CAPITALES = CAPITALES
local RIDING = 762
local BANDO = { Alliance = "A", Horde = "H" }

local CATEGORIAS = {
	{ tipo = "bank", rol = "banker", nombre = "Banco", icono = "ic-oro" },
	{ tipo = "auction", rol = "auctioneer", nombre = "Casa de subastas", icono = "ic-comercio" },
	{ tipo = "class", nombre = "Maestro de tu clase", icono = "ic-talentos" },
	{ tipo = "trainer", nombre = "Maestro de %s", icono = "ic-oficios" },
	{ tipo = "mailbox", nombre = "Buzón", icono = "ic-lista" },
	{ tipo = "innkeeper", rol = "innkeeper", nombre = "Posada", icono = "ic-hoy" },
}
Cu.CATEGORIAS = CATEGORIAS

local cache = {} -- map -> lista

local function CX() return M.BD end
local function CP() return N.Cliente end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function secreto(v) return issecretvalue and issecretvalue(v) or false end

local function miBando()
	local f = UnitFactionGroup and UnitFactionGroup("player")
	if secreto(f) then return nil end
	return f
end

local function amistoso(fac)
	local codigo = BANDO[miBando() or ""]
	return fac == nil or fac == "" or fac == "AH" or (codigo ~= nil and type(fac) == "string" and fac:find(codigo, 1, true) ~= nil)
end

local function miClase()
	local Cp = CP()
	local info = Cp and Cp.Jugador and Cp.Jugador()
	if type(info) == "table" and type(info.class) == "string" then return info.class end
	local _, c
	if UnitClass then _, c = UnitClass("player") end
	if type(c) == "string" and not secreto(c) then return c end
	return nil
end

local function aqui()
	local mapa, x, y = N.Cliente.PosicionEnMapa()
	if not mapa then return nil end
	return { map = mapa, x = x, y = y }
end

function Cu.Lista()
	local yo = miBando()
	local p = aqui()
	local out, visto = {}, {}
	for _, c in ipairs(CAPITALES) do
		if not yo or c.f == yo then
			out[#out + 1] = { map = c.map, nombre = M.Zona(c.map) or format(L["Mapa %d"], c.map), aqui = p and p.map == c.map or nil }
			visto[c.map] = true
		end
	end
	-- La ciudad donde estás (un pueblo con banco que no es capital: Bahía del Botín...).
	if p and p.map and not visto[p.map] and cache[p.map] and #cache[p.map] > 0 then
		out[#out + 1] = { map = p.map, nombre = M.Zona(p.map) or "?", aqui = true }
	end
	sort(out, function(a, b)
		if (a.aqui and 1 or 0) ~= (b.aqui and 1 or 0) then return a.aqui ~= nil end
		return M.Plegar(a.nombre) < M.Plegar(b.nombre)
	end)
	return out
end

-- Los oficios con maestro: los tuyos primero.
local function oficios()
	local Cp = CP()
	local mias, otras = {}, {}
	for _, linea in pairs(Cp and type(Cp.OFICIOS) == "table" and Cp.OFICIOS or {}) do
		if type(linea) == "number" and linea ~= RIDING then
			local ok, r = pcall(function() return Cp.RangoOficio and Cp.RangoOficio(linea) end)
			if ok and type(r) == "number" and r > 0 then mias[#mias + 1] = linea else otras[#otras + 1] = linea end
		end
	end
	return mias, otras
end

local function nombreOficio(linea)
	local Of = M.Oficios
	if Of and type(Of.Nombre) == "function" then
		local ok, n = pcall(Of.Nombre, linea)
		if ok and type(n) == "string" and n ~= "" and n ~= "?" then return n end
	end
	return tostring(linea)

end

-- El lugar más cerca de ti (o el primero) de quienes tienen ese papel en ese mapa.
local function enMapa(spawns, map, desde)
	local mejor, md
	for _, s in ipairs(spawns or {}) do
		if s.map == map and s.x and s.y then
			local d = 0
			if desde and desde.map == map then d = (s.x - desde.x) ^ 2 + (s.y - desde.y) ^ 2 end
			if not md or d < md then mejor, md = s, d end
		end
	end
	return mejor, md
end

local function delPapel(X, rol, map, desde, ceder)
	local mejor, md, quien
	-- (1.7.1, L3: en pedacitos; sin pcall, que no deja ceder dentro: BD.ConRol ya cuida lo suyo)
	local ids = X.ConRol(rol, ceder)
	for _, id in ipairs(type(ids) == "table" and ids or {}) do
		local okN, npc = pcall(X.Pnj, id)
		if okN and type(npc) == "table" and not npc.instance and amistoso(npc.faction) then
			local s, d = enMapa(npc.spawns, map, desde)
			if s and (not md or d < md) then mejor, md, quien = s, d, npc.name end
		end
		ceder()
	end
	return mejor, quien
end

local function buzon(X, map, desde, ceder)
	if not (X.Each and X.ObjetoMundo) then return nil end
	local ids = {}
	pcall(X.Each, "object", function(id) ids[#ids + 1] = id end)
	local mejor, md
	for _, id in ipairs(ids) do
		local ok, o = pcall(X.ObjetoMundo, id, "buzon") -- (1.7.1, L3: de lo que no es un buzón no arma sus lugares)
		if ok and type(o) == "table" and o.mailbox and amistoso(o.faction) then
			local s, d = enMapa(o.spawns, map, desde)
			if s and (not md or d < md) then mejor, md = s, d end
		end
		ceder() -- (solo suelta si ya se pasó de su tiempo)
	end
	return mejor
end

local function armar(X, map, desde, ceder)
	local out = {}
	local function poner(cat, s, quien, nombre)
		if not s then return end
		out[#out + 1] = { tipo = cat.tipo, nombre = nombre or L[cat.nombre], quien = (type(quien) == "string" and quien ~= "") and quien or nil,
			map = s.map, x = s.x, y = s.y, f = s.f, z = s.z, icono = cat.icono }
	end
	for _, cat in ipairs(CATEGORIAS) do
		if cat.rol then
			local s, q = delPapel(X, cat.rol, map, desde, ceder)
			poner(cat, s, q)
		elseif cat.tipo == "class" then
			local c = miClase()
			if c then
				local s, q = delPapel(X, "class:" .. c, map, desde, ceder)
				poner(cat, s, q)
			end
		elseif cat.tipo == "trainer" then
			-- (1.7.1, L3: lo de los oficios viene en un paquete a pedido, que no se puede partir: va en su propio cuadro)
			local D = rawget(_G, "AlfaDatos")
			local falta = D and D.ObjetosListos and not D.ObjetosListos()
			if falta then ceder(true) end
			local mias, otras = oficios()
			if falta then ceder(true) end
			local hechos = {}
			for _, grupo in ipairs({ mias, otras }) do
				local lista = {}
				for _, linea in ipairs(grupo) do
					local s, q = delPapel(X, "trainer:" .. linea, map, desde, ceder)
					if s then lista[#lista + 1] = { s = s, q = q, n = nombreOficio(linea), linea = linea } end
				end
				sort(lista, function(a, b) return M.Plegar(a.n) < M.Plegar(b.n) end)
				for _, e in ipairs(lista) do
					if not hechos[e.linea] then
						hechos[e.linea] = true
						poner(cat, e.s, e.q, format(L[cat.nombre], e.n))
						out[#out].mio = grupo == mias or nil
						out[#out].linea = e.linea
					end
				end
			end
		elseif cat.tipo == "mailbox" then
			poner(cat, buzon(X, map, desde, ceder))
		end
	end
	return out
end

function Cu.Servicios(map, alTerminar)
	map = tonumber(map)
	if not map then return alTerminar(nil, "dato") end
	if cache[map] then return alTerminar(cache[map]) end
	if enCombate() then return alTerminar(nil, "combat") end
	local ok, motivo = M.Indice.CodexListo()
	if not ok then return alTerminar(nil, motivo) end
	local X = CX()
	if not (X and X.ConRol and X.Pnj) then return alTerminar(nil, "missing") end
	local desde = aqui()
	M.Tareas.Lanzar("ciudades:" .. map, function(ceder) return armar(X, map, desde, ceder) end, function(lista)
		if type(lista) ~= "table" then return alTerminar(nil, "error") end
		cache[map] = lista
		alTerminar(lista)
	end)
end

function Cu.Ir(s)
	local Nav = N.Viaje
	if not (type(s) == "table" and s.map and s.x and s.y and Nav and type(Nav.Destino) == "function") then return false end
	local nombre = s.quien and format(L["%s (%s)"], s.nombre, s.quien) or s.nombre
	local ok, t = pcall(Nav.Destino, s.map, s.x, s.y, nombre, s.f, nil, s.z)
	if not (ok and t) then return false end
	if type(Nav.Empezar) == "function" then pcall(Nav.Empezar, t, nombre, L["Llévame a…"]) end
	if M.IrMision then M.IrMision.Recordar(t, { map = s.map, x = s.x, y = s.y, f = s.f, nombre = nombre, etiqueta = L["Llévame a…"] }) end
	M.Empezar()
	M.Confirma(L["Llévame a…"], format(L["Vamos a %s, en %s: sigue la flecha."], nombre, M.Zona(s.map) or "?"), { icono = "ic-huella" })
	return true
end

function Cu.Olvidar() cache = {} end
