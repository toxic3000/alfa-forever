-- Alfa - Recolección: «Llévame» a un material que se recolecta (toxic3000 /
-- La Jauría, GPL-3.0). 1.3.9, pedido de Toxic: «Buscando plata me manda a un
-- lugar donde literalmente no hay».
--
-- En lugar de un punto suelto, la zona con más probabilidad:
--   * de tu facción (o en disputa) y que tu nivel aguante (no muy por encima
--     de ti; una gris vale, pero cuenta menos);
--   * con más puntos del nodo y mejor densidad (puntos por área);
--   * un mineral raro que sale en lugar de otro (la plata en vetas de estaño
--     y cobre, el oro en hierro, la veraplata en mitril) cuenta también los
--     puntos del nodo común donde puede salir, y se dice.
-- Ahí se arma la ruta circular de Ruta.lua por todos esos puntos y la flecha
-- va al más cercano; los puntos vacíos se saltan solos (Ruta.lua).
--
--   Ll.GruposDe(itemID) -> { clave, ... }          los nodos que dan ese objeto
--   Ll.Zonas({ claves, anfitriones, nivel, faccion, actual }) -> { zona, ... }
--       zona = { mapa, puntos, propios, anfitrion, min, max, puntaje, densidad }
--   Ll.Motivo(z, op) -> «Mejor para tu nivel: Bosque del Ocaso, 34 puntos, nivel 18–30.»
--   Ll.Llevar(itemID | clave) -> ok, zona | false, motivo
--   AlfaRecoleccion.Llevar / .Zonas / .GruposDe (para las guías de oficios,
--   Comercio, la Enciclopedia y Planes)

local _, M = ...
local N = AlfaNucleo
local R, Ruta = M.R, M.Ruta
local L = N.Textos(M.EN)

local type, ipairs, pairs, floor, max, min, format = type, ipairs, pairs, math.floor, math.max, math.min, string.format

local Ll = {}
M.Llevar = Ll

-- De quién es cada zona abierta: "A" Alianza, "H" Horda, "C" en disputa.
Ll.ZONAS = {
	[1411] = "H", [1412] = "H", [1413] = "H", [1420] = "H", [1421] = "H",
	[1426] = "A", [1429] = "A", [1431] = "A", [1432] = "A", [1433] = "A", [1436] = "A", [1437] = "A", [1438] = "A", [1439] = "A",
	[1416] = "C", [1417] = "C", [1418] = "C", [1419] = "C", [1422] = "C", [1423] = "C", [1424] = "C", [1425] = "C",
	[1427] = "C", [1428] = "C", [1430] = "C", [1434] = "C", [1435] = "C", [1440] = "C", [1441] = "C", [1442] = "C",
	[1443] = "C", [1444] = "C", [1445] = "C", [1446] = "C", [1447] = "C", [1448] = "C", [1449] = "C", [1450] = "C",
	[1451] = "C", [1452] = "C", [2482] = "C", [2521] = "C", [2548] = "C",
}
-- En disputa, pero con más pueblos de un lado.
Ll.LEAN = { [1441] = "H", [1442] = "H", [1440] = "A", [1425] = "A" }

-- Los raros que salen en los mismos puntos que un nodo común.
Ll.EN_LUGAR = {
	silver_vein = { "tin_vein", "copper_vein" },
	gold_vein = { "iron_deposit" },
	truesilver_deposit = { "mithril_deposit" },
}
-- Las piedras salen del mineral de su veta.
Ll.PIEDRAS = { [2835] = "copper_vein", [2836] = "tin_vein", [2838] = "iron_deposit", [7912] = "mithril_deposit", [12365] = "small_thorium_vein" }

local function grupo(clave) return M.GRUPOS[M.porClave[clave or ""] or 0] end

-- Los nodos (del juego clásico: con sus cuatro colores) que dan un objeto.
function Ll.GruposDe(item)
	local out = {}
	if type(item) ~= "number" then return out end
	if Ll.PIEDRAS[item] then return { Ll.PIEDRAS[item] } end
	for _, gr in ipairs(M.GRUPOS) do
		if gr.item == item and type(gr.niveles) == "table" and #gr.niveles == 4 and (gr.tipo == "mineria" or gr.tipo == "hierbas") then
			out[#out + 1] = gr.clave
		end
	end
	return out
end

-- Puntos de un nodo por zona (del índice de la base: sin cargar los puntos),
-- una vez por nodo; más las zonas que completa AlfaDatos (R55).
local cuentas = {}
-- 1.5.1: lo contado antes de que AlfaDatos cargara no se guarda para siempre:
-- al pasar los datos a listos (los cargue quien los cargue) se vuelve a contar.
local sinDatos = {}
local datosListos
function Ll.Puntos(clave)
	local t = cuentas[clave]
	if t and not (sinDatos[clave] and datosListos()) then return t end
	t = {}
	local gr = grupo(clave)
	for _, oid in ipairs(gr and gr.ids or {}) do
		for mapa, n in pairs(M.ZONAS_ALFA and M.ZONAS_ALFA[oid] or {}) do
			if Ll.ZONAS[mapa] and n > 0 then t[mapa] = (t[mapa] or 0) + n end
		end
	end
	for mapa, e in pairs(Ll.Completar(clave)) do
		if not t[mapa] then t[mapa] = e.n end
	end
	cuentas[clave] = t
	sinDatos[clave] = not datosListos() or nil
	return t
end

---------------------------------------------------------------------------
-- 1.5.0 (R55): las zonas donde la base de Alfa no tiene un recurso pero los
-- objetos del mundo de AlfaDatos sí (el juego dice en qué mapa cae cada punto):
-- se ofrecen «sin ver aún» y sus puntos entran al índice de esa zona para que
-- la ruta se pueda armar. Solo con AlfaDatos ya cargado (el mapa de Alfa, la Enciclopedia...:
-- cargarlo pesa; Ll.PrepararDatos lo carga a mano, fuera de combate).
--   Ll.Completar(clave) -> { [mapa] = { n, pts = { x, y, ... } } }   Ll.SinVer(clave, mapa) -> bool
---------------------------------------------------------------------------
local completas = {}
function datosListos()
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) == "table" and type(AD.Listo) == "function" and AD.Listo() and type(AD.Lugares) == "function" then return AD end
	return nil
end
function Ll.PrepararDatos()
	if datosListos() then return true end
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) ~= "table" or type(AD.Cargar) ~= "function" or (InCombatLockdown and InCombatLockdown()) then return false end
	local ok, si = pcall(AD.Cargar)
	if ok and si then
		for k in pairs(cuentas) do cuentas[k] = nil end
		for k in pairs(completas) do completas[k] = nil end
	end
	return ok and si and true or false
end
function Ll.Completar(clave)
	local c = completas[clave]
	if c then return c end
	local AD = datosListos()
	if not AD then return {} end
	c = {}
	local g = M.porClave[clave or ""]
	local gr = g and M.GRUPOS[g]
	for _, oid in ipairs(gr and gr.ids or {}) do
		local enBase = M.ZONAS_ALFA and M.ZONAS_ALFA[oid] or {}
		local ok, lugares = pcall(AD.Lugares, -oid)
		for _, l in ipairs(ok and type(lugares) == "table" and lugares or {}) do
			local mapa = l.map
			if mapa and Ll.ZONAS[mapa] and not enBase[mapa] and type(l.x) == "number" and type(l.y) == "number" then
				local e = c[mapa]
				if not e then e = { n = 0, pts = {} } c[mapa] = e end
				e.n = e.n + 1
				e.pts[#e.pts + 1], e.pts[#e.pts + 2] = l.x / 100, l.y / 100
			end
		end
	end
	-- Una zona que la base no tiene de este recurso: sus puntos van al índice (sin ver aún).
	for mapa, e in pairs(c) do
		local yaHay = false
		for _, oid in ipairs(gr and gr.ids or {}) do
			if M.ZONAS_ALFA and M.ZONAS_ALFA[oid] and M.ZONAS_ALFA[oid][mapa] then yaHay = true end
		end
		if yaHay then c[mapa] = nil elseif g and R.AgregarExtra then R.AgregarExtra(mapa, g, e.pts) end
	end
	completas[clave] = c
	return c
end
-- Todo se vuelve a contar (otra versión de AlfaDatos; el banco).
function Ll.OlvidarCompletas()
	for k in pairs(cuentas) do cuentas[k] = nil end
	for k in pairs(completas) do completas[k] = nil end
	for k in pairs(R.extras or {}) do R.extras[k] = nil end
	if R.OlvidarIndices then R.OlvidarIndices() end
end
function Ll.SinVer(clave, mapa)
	local c = completas[clave]
	return c ~= nil and c[mapa] ~= nil
end

local function jugador()
	local C = N.Cliente
	local p = C and C.Jugador and C.Jugador() or {}
	return p
end

-- 1.4.9: los niveles de la zona, de los datos de Alfa (Alfa_Mundo/Niveles.lua).
local function nivelesDe(mapa)
	local API = rawget(_G, "AlfaMundo")
	if type(API) == "table" and type(API.NivelesZona) == "function" then
		local ok, a, b = pcall(API.NivelesZona, mapa)
		if ok and type(a) == "number" and type(b) == "number" then return a, b end
	end
	return nil
end
Ll.NivelesZona = nivelesDe -- (1.5.2: Desuello.lua)
Ll.DatosListos = function() return datosListos() end

-- Cuánto vale una zona por tu nivel: muy por encima de ti casi nada; gris, un poco menos.
function Ll.FactorNivel(zmin, zmax, nivel)
	if not (zmin and nivel) then return 1 end
	if zmin > nivel + 6 then return 0.1 end
	if zmin > nivel + 2 then return 0.55 end
	if zmax and zmax < nivel - 12 then return 0.85 end
	return 1
end

function Ll.FactorFaccion(mapa, fac)
	local z = Ll.ZONAS[mapa]
	if not z then return 0 end
	if z == "C" then
		local lean = Ll.LEAN[mapa]
		if not lean or not fac then return 1 end
		return lean == fac and 1.1 or 0.85
	end
	if not fac then return 1 end
	return z == fac and 1.3 or 0.05
end

-- 1.4.0 (plan 73, Toxic: «buscando estaño en Los Humedales a nivel 33 me
-- mandaba a casi 2,000 yardas»): las yardas de donde estás (c, wx, wy) al
-- nodo más cercano de esas claves en una zona (los puntos de la base y los
-- que descubriste). -> yardas | nil (otro continente o sin datos)
function Ll.Distancia(claves, mapa, c, wx, wy)
	local b = c and R.Limites(mapa)
	if not (b and b.c == c) then return nil end
	local mejor
	local function medir(x, y)
		local _, px, py = R.AlMundo(b, x, y)
		local dx, dy = px - wx, py - wy
		local d = dx * dx + dy * dy
		if not mejor or d < mejor then mejor = d end
	end
	for _, clave in ipairs(claves or {}) do
		local gr = grupo(clave)
		for _, oid in ipairs(gr and gr.ids or {}) do
			-- (1.5.0: la base de Alfa, que se carga aquí si hace falta)
			local xy = (M.ZONAS_ALFA and M.ZONAS_ALFA[oid] and M.ZONAS_ALFA[oid][mapa]) and R.BaseEn(oid, mapa, true) or nil
			if type(xy) == "string" then
				for x, y in xy:gmatch("([%d%.]+),([%d%.]+)") do medir(tonumber(x), tonumber(y)) end
			end
		end
		local e = completas[clave] and completas[clave][mapa]
		if e then for i = 1, #e.pts - 1, 2 do medir(e.pts[i], e.pts[i + 1]) end end
	end
	return mejor and math.sqrt(mejor) or nil
end

-- Cuánto vale una zona por lo lejos que está: la tuya (o junto a ti) entera;
-- a 1,200 yardas, la mitad; en otro continente, poco.
function Ll.FactorCerca(d, hayPosicion)
	if not hayPosicion then return 1 end
	if not d then return 0.25 end
	return 1 / (1 + d / 1200)
end

-- op: { claves = { clave, ... }, anfitriones = { clave, ... } (cuentan la mitad),
--   nivel, faccion ("A" | "H"), actual (mapa donde estás), pos = { c, wx, wy } (dónde estás) }
function Ll.Zonas(op)
	op = op or {}
	local p = jugador()
	local nivel = op.nivel or p.level or 1
	local fac = op.faccion or (p.faction == "Alliance" and "A") or (p.faction == "Horde" and "H") or nil
	local actual, pos = op.actual, op.pos
	if not actual or not pos then
		local m, _, _, c, wx, wy = R.PosicionJugador()
		actual = actual or m
		if not pos and c and wx then pos = { c, wx, wy } end
	end
	local por = {}
	-- 1.5.0 (C56): cada punto vale lo probable que es ver ESE recurso vivo ahí
	-- (los grupos «uno de estos» de las bases: un punto de plata es plata pocas
	-- veces). El nodo común donde puede salir el raro vale lo que dicen las
	-- bases que trae del raro, y nada donde el raro ya tiene sus puntos.
	local function sumar(clave, campo, peso, raro)
		local esperado = M.ESPERADO_ALFA and M.ESPERADO_ALFA[clave] or nil
		for mapa, n in pairs(Ll.Puntos(clave)) do
			local z = por[mapa]
			if not z then
				z = { mapa = mapa, propios = 0, anfitrion = 0, verde = 0, porClave = {} }
				por[mapa] = z
			end
			z[campo] = z[campo] + n
			z.porClave[clave] = (z.porClave[clave] or 0) + n
			local vale
			if raro then
				local p = M.EN_LUGAR_ALFA and M.EN_LUGAR_ALFA[raro] and M.EN_LUGAR_ALFA[raro][clave]
				local propio = M.ESPERADO_ALFA and M.ESPERADO_ALFA[raro] and M.ESPERADO_ALFA[raro][mapa]
				vale = (propio and propio > 0) and 0 or n * (p or peso)
			else
				-- 1.5.1: lo verde (peso 0,5) vale la mitad de lo que se espera vivo ahí
				-- (antes, lo esperado entraba entero y sin el peso).
				vale = ((esperado and esperado[mapa]) or n) * peso
			end
			z.efectivo = (z.efectivo or 0) + vale
			if Ll.SinVer(clave, mapa) then z.sinVer = true end
		end
	end
	for _, c in ipairs(op.claves or {}) do sumar(c, "propios", 1) end
	local raro = op.claves and op.claves[1]
	for _, c in ipairs(op.anfitriones or {}) do sumar(c, "anfitrion", 0.5, raro) end
	-- 1.5.1: lo verde de un oficio (Subir.lua) no es un «anfitrión» del raro: cuenta
	-- la mitad en todas partes, también donde lo fuerte tiene sus puntos.
	for _, c in ipairs(op.verdes or {}) do sumar(c, "verde", 0.5) end
	local lista, densMax = {}, 0
	for mapa, z in pairs(por) do
		z.puntos = z.propios + z.anfitrion + z.verde
		local b = R.Limites(mapa)
		local area = b and (b.ancho * b.alto) / 1e6 or nil
		z.densidad = area and area > 0 and z.efectivo / area or nil
		if z.densidad and z.densidad > densMax then densMax = z.densidad end
		z.min, z.max = nivelesDe(mapa)
		lista[#lista + 1] = z
	end
	local todas = {}
	for _, c in ipairs(op.claves or {}) do todas[#todas + 1] = c end
	for _, c in ipairs(op.anfitriones or {}) do todas[#todas + 1] = c end
	for _, c in ipairs(op.verdes or {}) do todas[#todas + 1] = c end
	for _, z in ipairs(lista) do
		local dens = (z.densidad and densMax > 0) and z.densidad / densMax or 0.5
		-- 1.4.0: lo cerca que está el nodo más cercano de esa zona.
		if pos and Ll.FactorFaccion(z.mapa, fac) > 0.1 then z.distancia = Ll.Distancia(todas, z.mapa, pos[1], pos[2], pos[3]) end
		z.puntaje = z.efectivo * Ll.FactorFaccion(z.mapa, fac) * Ll.FactorNivel(z.min, z.max, nivel) * (0.7 + 0.3 * dens)
			* (z.mapa == actual and 1.15 or 1) * Ll.FactorCerca(z.distancia, pos ~= nil)
	end
	table.sort(lista, function(a, b)
		if a.puntaje ~= b.puntaje then return a.puntaje > b.puntaje end
		return a.mapa < b.mapa
	end)
	-- Las que no valen para ti (de la otra facción) no se ofrecen.
	local out = {}
	for _, z in ipairs(lista) do
		if z.puntaje > 0 and Ll.FactorFaccion(z.mapa, fac) > 0.1 then out[#out + 1] = z end
	end
	return out
end

local function nombreZona(mapa)
	local C = N.Cliente
	local n = C and (C.NombreMapaJuego and C.NombreMapaJuego(mapa) or (C.NombreMapa and C.NombreMapa(mapa)))
	return type(n) == "string" and n ~= "" and n or ("#" .. tostring(mapa))
end
Ll.NombreZona = nombreZona

local function nombreNodo(clave)
	local g = M.porClave[clave or ""]
	return g and R.Nombre(g) or tostring(clave)
end

-- La línea de por qué esa zona.
function Ll.Motivo(z, op)
	if not z then return nil end
	local partes = {}
	if z.min and z.max then
		partes[1] = format(L["Mejor para tu nivel: %s, %d puntos, nivel %d–%d."], nombreZona(z.mapa), z.puntos, z.min, z.max)
	else
		partes[1] = format(L["La mejor zona: %s, %d puntos."], nombreZona(z.mapa), z.puntos)
	end
	-- 1.5.1: «sale en lugar de…» solo con un reemplazo de verdad (Ll.EN_LUGAR: la plata
	-- en el estaño o el cobre), y con los nodos que de veras hay en esa zona.
	local raro = op and op.claves and op.claves[1]
	local reemplaza = raro and Ll.EN_LUGAR[raro]
	if reemplaza and (z.anfitrion or 0) > 0 then
		local nombres = {}
		for _, h in ipairs(op.anfitriones or {}) do
			local si = false
			for _, r in ipairs(reemplaza) do if r == h then si = true end end
			if si and (not z.porClave or (z.porClave[h] or 0) > 0) then nombres[#nombres + 1] = nombreNodo(h) end
		end
		if #nombres > 0 then
			partes[2] = format(L["%s sale a veces en lugar de %s: aquí hay %d."], nombreNodo(raro), table.concat(nombres, ", "), z.anfitrion)
		end
	end
	-- 1.4.0: lo cerca que está.
	if z.sinVer then partes[#partes + 1] = L["Ahí no los has visto aún: salen de los datos de Alfa."] end
	if z.distancia then
		local d = N.Viaje.Distancia and N.Viaje.Distancia(z.distancia) or (floor(z.distancia + 0.5) .. " yd")
		partes[#partes + 1] = format(L["El más cercano está a %s de ti."], d)
	end
	return table.concat(partes, " ")
end

-- Lo que pide un objeto o un nodo: { claves, anfitriones, tipo }.
function Ll.Pedido(cosa)
	local claves = type(cosa) == "number" and Ll.GruposDe(cosa) or (grupo(cosa) and { cosa } or {})
	if #claves == 0 then return nil end
	local anf, visto = {}, {}
	for _, c in ipairs(claves) do visto[c] = true end
	for _, c in ipairs(claves) do
		for _, h in ipairs(Ll.EN_LUGAR[c] or {}) do
			if not visto[h] then visto[h] = true anf[#anf + 1] = h end
		end
	end
	return { claves = claves, anfitriones = anf, tipo = grupo(claves[1]).tipo }
end

---------------------------------------------------------------------------
-- Buscar por lo que escribes: «plata», «mena de plata», «silver», «veta de
-- plata» y «Silver Ore» son lo mismo (el nodo y lo que da, en español e inglés).
---------------------------------------------------------------------------
local ACENTOS = { ["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u", ["ü"] = "u", ["ñ"] = "n" }
local RELLENO = { "mena de ", "mena ", "veta de ", "veta ", "filon de ", "filon ", "deposito de ", "deposito ",
	"formacion de ", " ore", " vein", " deposit", " bar", "barra de ", "mineral de ", "mineral ", "piedra de ", "trozo de " }

function Ll.Plegar(s)
	s = (type(s) == "string" and s or ""):lower()
	s = s:gsub("[\195][\128-\191]", function(c) return ACENTOS[c] or c end)
	s = " " .. s:gsub("[^%w%s']", " "):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "") .. " "
	return s
end
local function nucleo(s)
	s = Ll.Plegar(s)
	for _, r in ipairs(RELLENO) do s = s:gsub(r, " ") end
	return (s:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""))
end
Ll.Nucleo = nucleo

-- -> clave | nil (el nodo clásico que mejor coincide)
function Ll.Buscar(texto)
	local q = nucleo(texto)
	if q == "" then return nil end
	local mejor, puntos
	for _, gr in ipairs(M.GRUPOS) do
		if (gr.tipo == "mineria" or gr.tipo == "hierbas") and type(gr.niveles) == "table" then
			local nombres = { gr.es, gr.en, R.Nombre(M.porClave[gr.clave]) }
			for _, n in ipairs(nombres) do
				local c = nucleo(n)
				local p
				if c == q then p = 3
				elseif (" " .. c .. " "):find(" " .. q .. " ", 1, true) then p = 2
				elseif #q >= 4 and c:find(q, 1, true) then p = 1 end
				if p then
					if #gr.niveles == 4 then p = p + 0.5 end
					-- «plata» es el filón de plata, no el de «plata estelar»: el nombre más corto gana.
					p = p - #c / 1000
					if not puntos or p > puntos then mejor, puntos = gr.clave, p end
				end
			end
		end
	end
	return mejor
end

-- La zona y la ruta: -> true, zona | false, motivo
function Ll.Llevar(cosa, op)
	if type(cosa) == "string" and not grupo(cosa) then cosa = Ll.Buscar(cosa) end
	local pd = Ll.Pedido(cosa)
	if not pd then return false, "nodo" end
	if InCombatLockdown and InCombatLockdown() then return false, "combate" end
	op = op or {}
	op.claves, op.anfitriones = pd.claves, pd.anfitriones
	-- (O60: los puntos de la base; R55: lo de AlfaDatos, si ya está cargado: no se carga por esto)
	if R.CargarBase then R.CargarBase(true) end
	local zonas = Ll.Zonas(op)
	local z = zonas[1]
	-- 1.4.1: la zona que elegiste («Cerca de ti», «Recomendado» u otra).
	if op.zona then
		for _, x in ipairs(zonas) do if x.mapa == op.zona then z = x end end
	elseif op.modo == "cerca" then
		z = Ll.MasCerca(zonas) or z
	end
	if not z then return false, "zona" end
	local set = {}
	for _, c in ipairs(pd.claves) do set[c] = true end
	for _, c in ipairs(pd.anfitriones) do set[c] = true end
	-- 1.4.0 (plan 73): un circuito corto por las paradas más cercanas a ti
	-- (o a tu lado de la zona), no la vuelta a toda la zona: para juntar N,
	-- unas N × 0,75 + 6 paradas (cada veta da 1 a 3 y alguna estará vacía).
	local cerca = op.todo and nil or (op.cuenta and max(10, min(30, math.ceil(op.cuenta * 0.75) + 6)) or 24)
	local ok, por = Ruta.Crear(pd.tipo, set, z.mapa, function(r)
		if r then
			Ruta.Guiar()
			if op.alListo then op.alListo(r, z) end
		end
	end, { cerca = cerca, deGuia = op.deGuia })
	if not ok then return false, por end
	local texto = Ll.Motivo(z, op)
	local K = N.Kit
	if op.silencio then
		-- quien pidió la ruta lo dice a su manera
	elseif K and K.Aviso then
		K.Aviso({ titulo = format(L["Ruta a %s"], nombreNodo(pd.claves[1])), texto = texto, icono = "ic-flecha", tono = "acento" })
	else
		N.Imprimir(texto)
	end
	Ll.ultima = { zona = z, texto = texto, claves = pd.claves }
	return true, z
end

---------------------------------------------------------------------------
-- 1.4.1 (Toxic: «me sigues mandando al mismo lugar una y otra vez; que al
-- elegir el material venga Buscar cerca o Ir al lugar recomendado, para
-- saber a dónde me va a llevar, porque si es lejos implica dinero»): antes de
-- salir, eliges. Cada opción dice la zona, lo lejos que está y si es a pie o
-- si quizá necesites vuelo o barco (eso cuesta oro).
---------------------------------------------------------------------------
local LEJOS_A_PIE = 1600 -- yardas: más que esto, quizá te convenga volar
Ll.RODEO = 1.25          -- 1.4.9: lo que de veras se camina por cada yarda en línea recta (como N.Viaje)

-- 1.4.9 (C50): una sola velocidad de verdad, la de N.Viaje (motor/Alfa/Viaje/Velocidad.lua):
-- estado = "pie" | "montado" (nil: el de ahora). Sin N.Viaje, las de siempre.
local FABRICA = { pie = 7, montado = 11.2 }
function Ll.Velocidad(estado)
	local V = N.Viaje
	if V and type(V.Velocidad) == "function" then
		local ok, v = pcall(V.Velocidad, estado)
		v = ok and N.LeerNumero(v) or nil
		if v and v >= 1 and v <= 60 then return v end
	end
	return FABRICA[estado or "pie"] or FABRICA.pie
end
function Ll.Montado()
	local V = N.Viaje
	if not (V and type(V.EstadoMovimiento) == "function") then return false end
	local ok, e = pcall(V.EstadoMovimiento)
	return ok and e == "montado" or false
end

-- La zona con el nodo más cercano a ti (en tu continente), de las que valen.
function Ll.MasCerca(zonas)
	local mejor
	for _, z in ipairs(zonas or {}) do
		if z.distancia and (not mejor or z.distancia < mejor.distancia) then mejor = z end
	end
	return mejor
end

-- Cómo se llega: { texto, lejos } — «320 yd, unos 1 min a pie»,
-- «1,9 km: quizá te convenga volar (cuesta oro)», «En otro continente: barco o vuelo (cuesta oro)».
function Ll.Viaje(z)
	if not z then return nil end
	if not z.distancia then
		return { texto = L["En otro continente: barco o vuelo (cuesta oro)"], lejos = true }
	end
	local d = N.Viaje.Distancia and N.Viaje.Distancia(z.distancia) or (floor(z.distancia + 0.5) .. " yd")
	if z.distancia > LEJOS_A_PIE then
		return { texto = format(L["%s: quizá te convenga volar (cuesta oro)"], d), lejos = true }
	end
	-- 1.4.9 (C50): a tu velocidad de verdad (N.Viaje.Velocidad: la del juego o la
	-- aprendida de tu estado), montado si vas montado; y en línea recta, con el rodeo.
	local montado = Ll.Montado()
	local mins = max(1, floor(z.distancia * Ll.RODEO / Ll.Velocidad(montado and "montado" or "pie") / 60 + 0.5))
	return { texto = format(montado and L["%s, unos %d min montado"] or L["%s, unos %d min a pie"], d, mins), lejos = false }
end

-- Las opciones para elegir: { { modo, zona, titulo, texto, icono }, ... }
-- (la primera, «Cerca de ti»; luego «Recomendado» si es otra zona; luego hasta 3 más).
function Ll.Opciones(cosa)
	if type(cosa) == "string" and not grupo(cosa) then cosa = Ll.Buscar(cosa) end
	local pd = Ll.Pedido(cosa)
	if not pd then return {} end
	local op = { claves = pd.claves, anfitriones = pd.anfitriones }
	local zonas = Ll.Zonas(op)
	local out, puestas = {}, {}
	local function linea(z)
		local partes = { nombreZona(z.mapa) }
		if z.min and z.max then partes[#partes + 1] = format(L["nivel %d–%d"], z.min, z.max) end
		partes[#partes + 1] = format(L["%d puntos"], z.puntos or 0)
		if z.sinVer then partes[#partes + 1] = L["sin ver aún"] end
		return table.concat(partes, " · ")
	end
	local function poner(modo, z, titulo, icono)
		if not z or puestas[z.mapa] then return end
		puestas[z.mapa] = true
		local v = Ll.Viaje(z)
		out[#out + 1] = { modo = modo, zona = z.mapa, titulo = titulo, texto = linea(z) .. (v and (" · " .. v.texto) or ""),
			lejos = v and v.lejos or false, icono = icono, z = z }
	end
	local cerca = Ll.MasCerca(zonas)
	-- (si la más cercana es también la recomendada, se dice una vez y con las dos)
	poner("cerca", cerca, (cerca and zonas[1] and cerca.mapa == zonas[1].mapa) and L["Cerca de ti y recomendado"] or L["Cerca de ti"], "ic-huella")
	poner("recomendado", zonas[1], L["El lugar recomendado"], "ic-exito")
	-- 1.4.3 (Un plan para conseguir…): también la de más nodos, si es otra.
	local mas
	for _, z in ipairs(zonas) do if not mas or (z.puntos or 0) > (mas.puntos or 0) then mas = z end end
	poner("mas", mas, L["La de más nodos"], "ic-recoleccion")
	for i = 2, #zonas do
		if #out >= 5 then break end
		poner("zona", zonas[i], L["Otra zona"], "ic-mapa")
	end
	return out, op
end

-- El menú para elegir, colgado de un botón (la Enciclopedia, Comercio).
-- Sin botón (o sin opciones para elegir), directo al lugar recomendado.
function Ll.Elegir(cosa, dueno, alListo)
	local K = N.Kit
	local opciones = Ll.Opciones(cosa)
	if #opciones <= 1 or not (dueno and K and K.Menu) then
		local ok, z = Ll.Llevar(cosa, opciones[1] and { zona = opciones[1].zona } or nil)
		if alListo then alListo(ok, z) end
		return ok, z
	end
	local items = {}
	for i, o in ipairs(opciones) do
		items[i] = { valor = i, icono = o.icono, texto = o.titulo .. ": " .. o.texto }
	end
	K.Menu(dueno, items, nil, function(i)
		local o = opciones[i]
		if not o then return end
		local ok, z = Ll.Llevar(cosa, { zona = o.zona })
		if alListo then alListo(ok, z) end
	end, 420)
	return true, "menu"
end

---------------------------------------------------------------------------
-- 1.5.0: «Llévame al banco» y «el instructor más cercano», con lo propio de Alfa
-- (antes, el buscador del motor). Los lugares salen de BaseIndice.lua
-- (M.SERVICIOS_ALFA: bancos e instructores de las bases, solo números); el
-- mapa de cada punto lo dice el juego. Solo los de tu lado (o neutrales) y de
-- tu continente.
--   Ll.Servicio(cual) -> { c, wx, wy, mapa, x, y, yardas } | nil   (cual: "banco" | "mineria" | "hierbas" | "pesca")
--   Ll.IrServicio(cual, etiqueta) -> true | false, motivo ("combate" | "lejos" | "flecha")
---------------------------------------------------------------------------
local servicios = {}
local function listaServicio(cual)
	local l = servicios[cual]
	if l then return l end
	l = {}
	local s = M.SERVICIOS_ALFA and M.SERVICIOS_ALFA[cual]
	if type(s) == "string" then
		for c, x, y, ld in s:gmatch("(%-?%d+),(%-?%d+),(%-?%d+),(%d)") do
			l[#l + 1] = { c = tonumber(c), wx = tonumber(x), wy = tonumber(y), lado = tonumber(ld) }
		end
	end
	servicios[cual] = l
	return l
end

local function enMapa(c, wx, wy)
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) == "table" and type(AD.EnMapa) == "function" then return AD.EnMapa(c, wx, wy) end
	return nil
end

function Ll.Servicio(cual)
	local C = N.Cliente
	local c, px, py
	if C and C.PosicionJugador then c, px, py = C.PosicionJugador() end
	if not (c and px and py) then return nil end
	local p = jugador()
	local lado = (p.faction == "Alliance" and 1) or (p.faction == "Horde" and 2) or 3
	local mejor, md
	for _, s in ipairs(listaServicio(cual)) do
		if s.c == c and (lado == 3 or s.lado == 3 or s.lado == lado) then
			local dx, dy = s.wx - px, s.wy - py
			local d = dx * dx + dy * dy
			if not md or d < md then mejor, md = s, d end
		end
	end
	if not mejor then return nil end
	local mapa, x, y = enMapa(mejor.c, mejor.wx, mejor.wy)
	return { c = mejor.c, wx = mejor.wx, wy = mejor.wy, mapa = mapa, x = x, y = y, yardas = math.sqrt(md) }
end

-- 1.5.0 (paridad con la 1.4.6: la flecha dice «Zikkel», no «Banco»): el PNJ banquero
-- que está en ese lugar, de los datos de Alfa (AD.Info(id).es.banco). Los banqueros se
-- juntan una vez por sesión, al pedirlo (un clic), nunca en combate.
local BANDERA_SERVICIO = { banco = "banco" }
local CERCA_PNJ = 40 -- yardas entre el punto del servicio y su PNJ
local pnjServicio = {}
local function pnjDe(cual, s)
	local bandera = BANDERA_SERVICIO[cual]
	local AD = rawget(_G, "AlfaDatos")
	if not (bandera and s and type(AD) == "table" and type(AD.Cada) == "function" and type(AD.Info) == "function"
		and type(AD.Mundo) == "function") then return nil end
	local l = pnjServicio[cual]
	if not l then
		if (InCombatLockdown and InCombatLockdown()) or not Ll.PrepararDatos() then return nil end
		l = {}
		AD.Cada("pnj_info", function(id)
			local i = AD.Info(id)
			if i and i.es and i.es[bandera] then
				for _, p in ipairs(AD.Mundo(id) or {}) do l[#l + 1] = { id = id, c = p.c, wx = p.wx, wy = p.wy } end
			end
		end)
		pnjServicio[cual] = l
	end
	local mejor, md
	for _, p in ipairs(l) do
		if p.c == s.c then
			local d = (p.wx - s.wx) ^ 2 + (p.wy - s.wy) ^ 2
			if not md or d < md then mejor, md = p.id, d end
		end
	end
	if mejor and md <= CERCA_PNJ * CERCA_PNJ then return mejor end
	return nil
end
Ll.PnjDeServicio = pnjDe

function Ll.IrServicio(cual, etiqueta)
	if InCombatLockdown and InCombatLockdown() then return false, "combate" end
	local s = Ll.Servicio(cual)
	if not s then return false, "lejos" end
	local V = N.Viaje
	if not (s.mapa and V and V.Destino) then return false, "flecha" end
	-- (con su PNJ, N.Viaje pone su nombre; mientras llega, la etiqueta: «Banco»)
	local t = V.Destino(s.mapa, s.x, s.y, etiqueta, { pnj = pnjDe(cual, s), mundo = { c = s.c, wx = s.wx, wy = s.wy } })
	if not t then return false, "flecha" end
	if V.Empezar then V.Empezar(t, t.label or etiqueta) end
	return true
end

AlfaRecoleccion = type(rawget(_G, "AlfaRecoleccion")) == "table" and rawget(_G, "AlfaRecoleccion") or {}
AlfaRecoleccion.Servicio = function(cual) return Ll.Servicio(cual) end
AlfaRecoleccion.Opciones = function(cosa) return Ll.Opciones(cosa) end
AlfaRecoleccion.Elegir = function(cosa, dueno, alListo) return Ll.Elegir(cosa, dueno, alListo) end
AlfaRecoleccion.Llevar = function(cosa, op) return Ll.Llevar(cosa, op) end
AlfaRecoleccion.Zonas = function(op) return Ll.Zonas(op) end
AlfaRecoleccion.GruposDe = function(item) return Ll.GruposDe(item) end
-- 1.4.5: de qué tipo de nodo sale ("mineria" | "hierbas") | nil (para tu ritmo por tipo).
AlfaRecoleccion.TipoDe = function(item)
	if type(item) ~= "number" then return nil end
	if Ll.PIEDRAS[item] then return "mineria" end
	for _, gr in ipairs(M.GRUPOS) do
		if gr.item == item and (gr.tipo == "mineria" or gr.tipo == "hierbas") then return gr.tipo end
	end
	return nil
end
AlfaRecoleccion.Motivo = function(z, op) return Ll.Motivo(z, op) end
AlfaRecoleccion.Puntos = function(clave) return Ll.Puntos(clave) end
AlfaRecoleccion.Buscar = function(texto) return Ll.Buscar(texto) end

---------------------------------------------------------------------------
-- 1.4.3 (Un plan para conseguir…, Alfa_Rutas/Conseguir.lua)
---------------------------------------------------------------------------

-- Las zonas de tu facción (o en disputa) cuyo nivel cae en [a, b], las más
-- parecidas primero (para la tela: «sale de humanoides de nivel 15 a 30»).
-- -> { { mapa, nombre, min, max }, ... }
function Ll.ZonasDeNivel(a, b, tope)
	local p = jugador()
	local fac = (p.faction == "Alliance" and "A") or (p.faction == "Horde" and "H") or nil
	local out = {}
	for mapa in pairs(Ll.ZONAS) do
		local zmin, zmax = nivelesDe(mapa)
		if zmin and zmax and zmax >= a and zmin <= b and Ll.FactorFaccion(mapa, fac) > 0.1 then
			out[#out + 1] = { mapa = mapa, nombre = nombreZona(mapa), min = zmin, max = zmax,
				d = math.abs((zmin + zmax) / 2 - (a + b) / 2) - (Ll.ZONAS[mapa] == fac and 3 or 0) }
		end
	end
	table.sort(out, function(x, y) if x.d ~= y.d then return x.d < y.d end return x.mapa < y.mapa end)
	for i = #out, (tope or 3) + 1, -1 do out[i] = nil end
	return out
end

-- Tu ritmo de verdad (tus sesiones de Recolección): segundos por nodo y
-- objetos por nodo. -> segPorNodo, porNodo, nodos, nodosPorHora | nil (sin datos tuyos)
-- 1.4.5 (plan 13): con el tiempo de verdad recolectando (s.activo: los huecos
-- entre nodos seguidos, hasta 5 min; Nodos.lua) y, con `tipo` ("mineria",
-- "hierbas"...), el de ese tipo si hay bastante. Las sesiones viejas (sin
-- s.activo) cuentan como antes, de principio a fin, solo si no hay nuevas.
Ll.RITMO_MIN = 10   -- nodos medidos para creerle a tu ritmo

-- 1.4.9 (C55): lo juntado en una sesión de nodos de ese tipo. Si la sesión fue solo
-- de ese tipo, todo lo que juntaste (las gemas de una veta incluidas); si mezcló,
-- lo que sale de nodos de ese tipo (AlfaRecoleccion.TipoDe). -> objetos, nodos del tipo
local function objetosDelTipo(s, tipo)
	local tipos = type(s.tipos) == "table" and s.tipos or {}
	local nodosTipo = tonumber(tipos[tipo]) or 0
	if nodosTipo <= 0 then return 0, 0 end
	local solo = true
	for t, n in pairs(tipos) do
		if t ~= tipo and (tonumber(n) or 0) > 0 then solo = false break end
	end
	local obj = 0
	for item, q in pairs(type(s.objetos) == "table" and s.objetos or {}) do
		if solo or AlfaRecoleccion.TipoDe(tonumber(item)) == tipo then obj = obj + (tonumber(q) or 0) end
	end
	return obj, nodosTipo
end
Ll.ObjetosDelTipo = objetosDelTipo
function Ll.Ritmo(tipo)
	local P = N.DatosPersonaje(R.ID)
	local nodos, seg, objetos, total = 0, 0, 0, 0
	local nT, sT = 0, 0
	local oT, tT = 0, 0 -- 1.4.9 (C55): objetos y nodos de ese tipo, para «objetos por nodo» del tipo
	local viejos = { nodos = 0, seg = 0 }
	for _, s in ipairs(type(P.sesiones) == "table" and P.sesiones or {}) do
		local n = tonumber(s.total) or 0
		local obj = 0
		for _, q in pairs(type(s.objetos) == "table" and s.objetos or {}) do obj = obj + (tonumber(q) or 0) end
		if type(s.activo) == "number" and type(s.nodosTipos) == "table" then
			local medidos = 0
			for _, x in pairs(s.nodosTipos) do medidos = medidos + (tonumber(x) or 0) end
			if medidos > 0 and s.activo > 0 then
				nodos, seg = nodos + medidos, seg + s.activo
				objetos, total = objetos + obj, total + n
				if tipo then
					nT = nT + (tonumber(s.nodosTipos[tipo]) or 0)
					sT = sT + (type(s.activoTipos) == "table" and tonumber(s.activoTipos[tipo]) or 0)
					local o, t = objetosDelTipo(s, tipo)
					oT, tT = oT + o, tT + t
				end
			end
		else
			local dur = (tonumber(s.fin) or 0) - (tonumber(s.inicio) or 0)
			if n >= 5 and dur >= 120 then
				viejos.nodos, viejos.seg = viejos.nodos + n, viejos.seg + dur
				viejos.obj = (viejos.obj or 0) + obj
			end
		end
	end
	if nodos < Ll.RITMO_MIN then
		-- Sin sesiones nuevas suficientes: las de antes, como antes.
		if viejos.nodos < Ll.RITMO_MIN then return nil end
		local sp = viejos.seg / viejos.nodos
		return sp, (viejos.obj or 0) > 0 and viejos.obj / viejos.nodos or nil, viejos.nodos, math.floor(3600 / sp + 0.5)
	end
	local sp = seg / nodos
	if tipo and nT >= Ll.RITMO_MIN and sT > 0 then sp = sT / nT end
	local por = total > 0 and objetos > 0 and objetos / total or nil
	-- 1.4.9 (C55): con `tipo`, también los objetos por nodo de ese tipo (una hierba no da lo que una veta).
	if tipo and tT >= Ll.RITMO_MIN and oT > 0 then por = oT / tT end
	return sp, por, nodos, math.floor(3600 / math.max(1, sp) + 0.5)
end

-- Lo que puedes juntar con tu habilidad en ese tipo: { { clave, item, nombre, min }, ... }
function Ll.LoQueJuntas(tipo)
	local hab = tonumber(R.Habilidad(tipo))
	local out = {}
	if not hab then return out end
	for _, gr in ipairs(M.GRUPOS) do
		local n = gr.tipo == tipo and type(gr.niveles) == "table" and #gr.niveles == 4 and gr.niveles or nil
		if n and gr.item and hab >= n[1] then out[#out + 1] = { clave = gr.clave, item = gr.item, nombre = R.Nombre(M.porClave[gr.clave]), min = n[1] } end
	end
	return out
end

AlfaRecoleccion.ZonasDeNivel = function(a, b, tope) return Ll.ZonasDeNivel(a, b, tope) end
AlfaRecoleccion.Ritmo = function(tipo) return Ll.Ritmo(tipo) end
AlfaRecoleccion.LoQueJuntas = function(tipo) return Ll.LoQueJuntas(tipo) end
AlfaRecoleccion.Habilidad = function(tipo) return R.Habilidad(tipo) end
AlfaRecoleccion.Pedido = function(cosa) return Ll.Pedido(cosa) end
