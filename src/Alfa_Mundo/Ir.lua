-- Alfa - Mundo: «Llévame» a quien sea, escribiendo su nombre (1.4.0, mejora
-- 39). toxic3000 / La Jauría. GPL-3.0.
--
--   /alfa ir <nombre>
-- Busca, en este orden, y la flecha te lleva al primero que encuentre:
--   1. tus marcadores (por nombre o nota);
--   2. un PNJ por su nombre (1.5.0: los que Alfa ya conoce por nombre, lo que
--      aprende al verlos en el juego, en tu idioma; sus lugares de AlfaDatos y
--      de lo aprendido): de sus lugares, el más cercano a ti (tu continente primero);
--   3. una zona o una ciudad (el centro de su mapa);
--   4. (1.7.9) la entrada de una mazmorra, o unas coordenadas de tu zona («45 60»).
-- Lo amistoso primero: un PNJ de la otra facción solo si no hay otro con ese
-- nombre. Sin nombre abre «Llévame a…» (Rutas). Si no encuentra nada, lo dice
-- y abre «Llévame a…» con lo que escribiste. Nunca en combate: lee los datos
-- de Alfa (lo espera y lo hace al salir).
--   Ir.Buscar(texto) -> { tipo = "marcador" | "pnj" | "zona", nombre, sub, mapa, x, y, f, z, m } | nil, por qué
--   Ir.Ir(texto) -> true | false, por qué

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)

local type, ipairs, pairs, pcall, tonumber, tostring, format = type, ipairs, pairs, pcall, tonumber, tostring, string.format

local Ir = {}
M.Ir = Ir

local TOPE = 12 -- PNJ con ese nombre que se miran a lo más

local function simple(t)
	local Bu = M.Buscar
	if Bu and Bu.Simple then return Bu.Simple(t) end
	return type(t) == "string" and t:lower() or ""
end


-- Dónde estás, en el mundo: c, wx, wy (o nil).
local function aqui()
	local C, Mp = N.Cliente, C_Map
	if not (C and C.MapaAMundo and Mp and Mp.GetBestMapForUnit and Mp.GetPlayerMapPosition) then return nil end
	local ok, mapa = pcall(Mp.GetBestMapForUnit, "player")
	mapa = ok and N.Leer(mapa) or nil
	if type(mapa) ~= "number" then return nil end
	local bien, pos = pcall(Mp.GetPlayerMapPosition, mapa, "player")
	if not (bien and pos) then return nil end
	local x, y
	if type(pos.GetXY) == "function" then x, y = pos:GetXY() else x, y = pos.x, pos.y end
	x, y = N.Leer(x), N.Leer(y)
	if type(x) ~= "number" or type(y) ~= "number" then return nil end
	local c, wx, wy = C.MapaAMundo(mapa, x * 100, y * 100)
	if not c then return nil end
	return { c = c, wx = wx, wy = wy }
end

-- El lugar de un PNJ más cercano a ti (lugares de AlfaDatos.Lugares: map, x, y
-- y su punto del mundo c, wx, wy) -> lugar | nil.
local function masCerca(lugares, yo)
	local mejor, nivel, dist
	for _, s in ipairs(type(lugares) == "table" and lugares or {}) do
		local map, x, y = tonumber(s.map), tonumber(s.x), tonumber(s.y)
		if map and x and y then
			local t, d = 1, 0
			if yo and s.c then
				d = ((s.wx or 0) - yo.wx) ^ 2 + ((s.wy or 0) - yo.wy) ^ 2
				t = s.c == yo.c and 0 or 1
			end
			if not mejor or t < nivel or (t == nivel and d < dist) then mejor, nivel, dist = s, t, d end
		end
	end
	return mejor
end

-- ¿Te atiende? Lo que dicen los datos de servicios (Servicios.lua); sin dato, sí.
local function amistoso(id)
	local Sv = M.Servicios
	if Sv and Sv.TeAtiende then return Sv.TeAtiende(id) end
	return true
end

-- Los PNJ que Alfa conoce por nombre (los que viste: Alfa_Nucleo/Aprende.lua)
-- cuyo nombre lleva lo que escribiste: { { id, nombre }, ... }, el nombre
-- exacto primero y luego el más corto.
local function conocidos(q)
	local Ap = N.Aprende
	local d = Ap and Ap.Datos and Ap.Datos()
	local out = {}
	for id, r in pairs(type(d) == "table" and type(d.p) == "table" and d.p or {}) do
		local nombre = type(r) == "table" and r.n
		if type(nombre) == "string" and not N.Secreto(nombre) and nombre ~= "" then
			local s = simple(nombre)
			if s:find(q, 1, true) then out[#out + 1] = { id = tonumber(id), nombre = nombre, exacto = s == q } end
		end
	end
	table.sort(out, function(a, b)
		if a.exacto ~= b.exacto then return a.exacto end
		if #a.nombre ~= #b.nombre then return #a.nombre < #b.nombre end
		return (a.id or 0) < (b.id or 0)
	end)
	return out
end
Ir.Conocidos = conocidos

local function buscarPnj(texto)
	local q = simple(texto)
	if q == "" then return nil end
	local D = rawget(_G, "AlfaDatos")
	if not (type(D) == "table" and D.Lugares) then return nil end
	if D.Cargar and not (D.Listo and D.Listo()) then pcall(D.Cargar) end
	local yo = aqui()
	local otro -- uno que no te atiende, por si no hay más
	for i, r in ipairs(conocidos(q)) do
		if i > TOPE then break end
		local s = r.id and masCerca(D.Lugares(r.id), yo)
		if s then
			local e = { tipo = "pnj", nombre = r.nombre, mapa = tonumber(s.map), x = tonumber(s.x), y = tonumber(s.y), id = r.id,
				exacto = r.exacto }
			if amistoso(r.id) then return e end
			otro = otro or e
		end
	end
	return otro
end

-- 1.7.9 (mejora 45): el lugar de un PNJ que la lupa del mapa encontró por nombre (Buscar.lua):
-- el más cercano a ti. Lee los datos de Alfa: nunca en pelea. -> mapa, x, y | nil, por qué
function Ir.LugarPnj(id)
	id = tonumber(id)
	if not id then return nil, "nada" end
	if InCombatLockdown and InCombatLockdown() then return nil, "combate" end
	local D = rawget(_G, "AlfaDatos")
	if not (type(D) == "table" and D.Lugares) then return nil, "nada" end
	if D.Cargar and not (D.Listo and D.Listo()) then N.Intentar("mundo.ir", D.Cargar) end
	local ok, lugares = pcall(D.Lugares, id)
	local s = ok and masCerca(lugares, aqui()) or nil
	if not s then return nil, "nada" end
	return tonumber(s.map), tonumber(s.x), tonumber(s.y)
end

function Ir.Buscar(texto)
	texto = type(texto) == "string" and texto:match("^%s*(.-)%s*$") or ""
	if texto == "" then return nil, "vacio" end
	local Bu = M.Buscar
	local lugares = Bu and Bu.Buscar and Bu.Buscar(texto) or {}
	-- 1. Tus marcadores.
	for _, l in ipairs(lugares) do
		if l.tipo == "marcador" and l.m then
			return { tipo = "marcador", nombre = l.nombre, mapa = l.m.mapa, x = l.m.x, y = l.m.y, m = l.m }
		end
	end
	-- 2. Un PNJ (lee los datos de Alfa: nunca en combate).
	if InCombatLockdown and InCombatLockdown() then return nil, "combate" end
	local p = buscarPnj(texto)
	-- Una zona o ciudad con ese nombre gana a un PNJ que solo se le parece.
	local zona
	for _, l in ipairs(lugares) do
		if (l.tipo == "zona" or l.tipo == "ciudad") and l.mapa then zona = l break end
	end
	if p and (p.exacto or not zona) then return p end
	-- 3. Una zona o una ciudad.
	if zona then return { tipo = "zona", nombre = zona.nombre, sub = zona.sub, mapa = zona.mapa, x = 50, y = 50 } end
	-- 1.7.9 (mejora 45): la entrada de una mazmorra con ese nombre, o unas coordenadas de tu zona.
	for _, l in ipairs(lugares) do
		if (l.tipo == "mazmorra" or l.tipo == "coordenadas") and l.mapa and l.x then
			return { tipo = l.tipo, nombre = l.nombre, mapa = l.mapa, x = l.x, y = l.y, f = l.f }
		end
	end
	if p then return p end
	return nil, "nada"
end

local function llevar(e)
	local Mk = M.Marcadores
	if e.tipo == "marcador" and Mk and Mk.Seguir then return Mk.Seguir(e.m) end
	local nombre = e.nombre
	if e.tipo == "pnj" and e.sub then nombre = format("%s (%s)", e.nombre, e.sub) end
	if Mk and Mk.SeguirPunto then return Mk.SeguirPunto(e.mapa, e.x, e.y, nombre, e.f) end
	local Nav = N.Viaje
	return Nav and Nav.Destino and Nav.Destino(e.mapa, e.x, e.y, nombre, e.f) and true or false
end

local function abrirLlevame()
	local R = rawget(_G, "AlfaRuta")
	if type(R) == "table" and type(R.AbrirLlevame) == "function" then pcall(R.AbrirLlevame) return true end
	return false
end

function Ir.Ir(texto)
	local e, por = Ir.Buscar(texto)
	if e then return llevar(e) end
	if por == "vacio" then
		if not abrirLlevame() then N.Imprimir(L["Escribe a quién o a dónde: /alfa ir <nombre>."]) end
		return false, por
	end
	if por == "combate" then
		N.Imprimir(L["En combate no busco: en cuanto termine la pelea te llevo."])
		N.FueraDeCombate("mundo.ir", function() Ir.Ir(texto) end)
		return false, por
	end
	N.Imprimir(format(L["No encontré «%s». Prueba con parte del nombre, o elige en «Llévame a…»."], texto))
	abrirLlevame()
	return false, por
end

N.Comando("ir", function(resto) Ir.Ir(resto) end)

-- Que Lya sepa contarlo.
if type(N.AlConectar) == "function" then
	N.AlConectar(function()
		local Lya = rawget(_G, "AlfaLya")
		if type(Lya) == "table" and type(Lya.Ensenar) == "function" then
			pcall(Lya.Ensenar, { id = "mundo.ir", icono = "ic-huella", modulo = "mundo",
				pregunta = L["¿Cómo llego con alguien sin saber dónde está?"],
				respuesta = L["Escribe /alfa ir y su nombre (un PNJ, una zona, una ciudad o uno de tus marcadores): la flecha te lleva al más cercano."] })
		end
	end)
end
