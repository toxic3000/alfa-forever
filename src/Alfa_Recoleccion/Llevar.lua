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
function Ll.Puntos(clave, ceder)
	local t = cuentas[clave]
	if t and not (sinDatos[clave] and datosListos()) then return t end
	t = {}
	local gr = grupo(clave)
	for _, oid in ipairs(gr and gr.ids or {}) do
		for mapa, n in pairs(M.ZONAS_ALFA and M.ZONAS_ALFA[oid] or {}) do
			if Ll.ZONAS[mapa] and n > 0 then t[mapa] = (t[mapa] or 0) + n end
		end
	end
	for mapa, e in pairs(Ll.Completar(clave, ceder)) do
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
-- (1.5.5: sinIndices = true: sin armar los índices al revés, que nadie pidió todavía; el aviso
-- de Desuello solo necesita las criaturas y sus lugares)
function Ll.PrepararDatos(sinIndices)
	if datosListos() then return true end
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) ~= "table" or type(AD.Cargar) ~= "function" or (InCombatLockdown and InCombatLockdown()) then return false end
	local ok, si = pcall(AD.Cargar, sinIndices == true or nil)
	if ok and si then
		for k in pairs(cuentas) do cuentas[k] = nil end
		for k in pairs(completas) do completas[k] = nil end
	end
	return ok and si and true or false
end
function Ll.Completar(clave, ceder)
	local c = completas[clave]
	if c then return c end
	local AD = datosListos()
	if not AD then return {} end
	c = {}
	local g = M.porClave[clave or ""]
	local gr = g and M.GRUPOS[g]
	for _, oid in ipairs(gr and gr.ids or {}) do
		local enBase = M.ZONAS_ALFA and M.ZONAS_ALFA[oid] or {}
		local ok, lugares
		if not ceder then ok, lugares = pcall(AD.Lugares, -oid)
		else
			ok, lugares = true, AD.Lugares(-oid, ceder) -- (sin pcall: en el juego no se cede desde dentro de uno)
			ceder()
			if completas[clave] then return completas[clave] end -- (otro la contó mientras esta cedía)
		end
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

Ll.ARRIBA = 2 -- (1.5.9, la regla de nivel de Alfa: AlfaDatos.ARRIBA)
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
	local d = Ll.Cercano(claves, mapa, c, wx, wy)
	return d
end

-- 1.7.0 (E11): lo mismo, y dónde está ese nodo: -> yardas, x, y (0..1 del mapa) | nil
function Ll.Cercano(claves, mapa, c, wx, wy)
	local b = c and R.Limites(mapa)
	if not (b and b.c == c) then return nil end
	local mejor, mx, my
	local function medir(x, y)
		local _, px, py = R.AlMundo(b, x, y)
		local dx, dy = px - wx, py - wy
		local d = dx * dx + dy * dy
		if not mejor or d < mejor then mejor, mx, my = d, x, y end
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
	if not mejor then return nil end
	return math.sqrt(mejor), mx, my
end

---------------------------------------------------------------------------
-- 1.7.0 (E11): «Hacer oro un rato»: los nodos que te dejan más, cerca de donde cazas.
-- Los de tus oficios de recolección (Minería, Herboristería) que tu habilidad ya abre, ordenados
-- por lo que vale lo que dan en tu reino (AlfaComercio.Valor: la subasta si ahí se vende, si no el
-- comerciante); de los 4 que más valen, el que más deja contando lo lejos que queda su zona.
--   Ll.ParaOro({ c, wx, wy, mapa, nivel }) -> { clave, item, tipo, valor, mapa, x, y (0-100), nombre, zona } | nil, motivo
--       motivo: "oficio" (no recolectas) | "nada" (ningún nodo tuyo cerca con lugares conocidos)
---------------------------------------------------------------------------
Ll.ORO_CLAVES = 4
local function valorDe(item)
	local C = rawget(_G, "AlfaComercio")
	if not (item and C and type(C.Valor) == "function") then return 0 end
	local ok, v = pcall(C.Valor, item)
	return ok and type(v) == "table" and tonumber(v.neto) or 0
end
Ll.ValorDe = valorDe

function Ll.ParaOro(op, ceder)
	op = op or {}
	ceder = ceder or function() end -- (en una tarea, por pedazos: la base de nodos de un jalón eran 60 ms)
	local cand = {}
	for _, tipo in ipairs({ "mineria", "hierbas" }) do
		local hab = tonumber(R.Habilidad(tipo))
		if hab and hab > 0 then
			for _, gr in ipairs(M.GRUPOS) do
				local pide = type(gr.niveles) == "table" and gr.niveles[1] or nil
				if gr.tipo == tipo and gr.item and pide and pide <= hab and not gr.aprendido then
					ceder()
					cand[#cand + 1] = { clave = gr.clave, item = gr.item, tipo = tipo, valor = valorDe(gr.item), pide = pide, g = gr }
				end
			end
		end
	end
	if #cand == 0 then return nil, "oficio" end
	-- (sin precios, lo de más habilidad suele valer más)
	table.sort(cand, function(a, b)
		if a.valor ~= b.valor then return a.valor > b.valor end
		if a.pide ~= b.pide then return a.pide > b.pide end
		return a.clave < b.clave
	end)
	if R.CargarBase then R.CargarBase(true) end
	ceder()
	local pos = op.c and op.wx and { op.c, op.wx, op.wy } or nil
	local p = jugador()
	local fac = (p.faction == "Alliance" and "A") or (p.faction == "Horde" and "H") or nil
	local mejor
	for i = 1, math.min(Ll.ORO_CLAVES, #cand) do
		local x = cand[i]
		local zonas = Ll.Zonas({ claves = { x.clave }, actual = op.mapa, pos = pos, nivel = op.nivel, ceder = ceder })
		ceder()
		for _, z in ipairs(zonas) do
			-- (por los puntos conocidos, no por Ruta.Cuantos: ese solo cuenta las zonas que ya abriste)
			if not z.alta and (z.propios or 0) >= Ruta.MIN_PARADAS and Ll.FactorFaccion(z.mapa, fac) > 0.1 then
				local d, nx, ny
				if pos then d, nx, ny = Ll.Cercano({ x.clave }, z.mapa, pos[1], pos[2], pos[3]) end
				local puntaje = math.max(1, x.valor) * Ll.FactorCerca(d, pos ~= nil) * (z.mapa == op.mapa and 1.15 or 1)
				if nx and (not mejor or puntaje > mejor.puntaje) then
					mejor = { clave = x.clave, item = x.item, tipo = x.tipo, valor = x.valor, mapa = z.mapa, x = nx * 100, y = ny * 100,
						nombre = R.Nombre(M.porClave[x.clave]), zona = Ll.NombreZona(z.mapa), yardas = d, puntaje = puntaje }
				end
				break
			end
		end
		ceder()
	end
	if not mejor then return nil, "nada" end
	return mejor
end
AlfaRecoleccion.ParaOro = function(op, ceder) return Ll.ParaOro(op, ceder) end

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
		local puntos = Ll.Puntos(clave, op.ceder)
		if op.ceder then op.ceder() end
		for mapa, n in pairs(puntos) do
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
		if op.ceder then op.ceder() end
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
		if op.ceder then op.ceder() end -- (1.7.0: cada zona lee sus puntos la primera vez)
		local dens = (z.densidad and densMax > 0) and z.densidad / densMax or 0.5
		-- 1.4.0: lo cerca que está el nodo más cercano de esa zona.
		if pos and Ll.FactorFaccion(z.mapa, fac) > 0.1 then z.distancia = Ll.Distancia(todas, z.mapa, pos[1], pos[2], pos[3]) end
		-- 1.5.9: de tu nivel (hasta 2 arriba de ti) va primero; más arriba, solo si no hay otra
		z.alta = (z.min and z.min > nivel + Ll.ARRIBA) or false
		z.puntaje = z.efectivo * Ll.FactorFaccion(z.mapa, fac) * Ll.FactorNivel(z.min, z.max, nivel) * (0.7 + 0.3 * dens)
			* (z.mapa == actual and 1.15 or 1) * Ll.FactorCerca(z.distancia, pos ~= nil)
	end
	table.sort(lista, function(a, b)
		if a.alta ~= b.alta then return b.alta end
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

-- 1.5.5 (PL13): la zona (de las de Ll.Zonas) donde de veras se puede armar una vuelta: la
-- preferida si tiene al menos Ruta.MIN_PARADAS paradas de eso; si no, la siguiente que sí.
--   Ll.ZonaConLugares(cosa, op) -> zona, preferidaSinLugares | nil (ninguna tiene)
--     cosa: objeto o clave (Ll.Pedido); op.preferida = zona o mapa (de fábrica, la recomendada).
--     (op.zonas, op.tipo y op.set: los pasa Ll.Llevar para no contar dos veces)
--   Las guías de oficio (Alfa_Rutas) lo usan antes de poner «Da la vuelta por…».
function Ll.ZonaConLugares(cosa, op)
	op = op or {}
	local zonas, tipo, set = op.zonas, op.tipo, op.set
	if not (zonas and tipo and set) then
		if type(cosa) == "string" and not grupo(cosa) then cosa = Ll.Buscar(cosa) end
		local pd = Ll.Pedido(cosa)
		if not pd then return nil end
		tipo, set = pd.tipo, {}
		for _, c in ipairs(pd.claves) do set[c] = true end
		for _, c in ipairs(pd.anfitriones) do set[c] = true end
		if R.CargarBase then R.CargarBase(true) end
		zonas = Ll.Zonas({ claves = pd.claves, anfitriones = pd.anfitriones })
	end
	local pref = op.preferida
	if type(pref) == "number" then
		for _, z in ipairs(zonas) do if z.mapa == pref then pref = z break end end
		if type(pref) == "number" then pref = { mapa = pref } end
	end
	if type(pref) ~= "table" then pref = zonas[1] end
	if not pref then return nil end
	local orden = { pref }
	for _, z in ipairs(zonas) do if z ~= pref and z.mapa ~= pref.mapa then orden[#orden + 1] = z end end
	for _, z in ipairs(orden) do
		if op.ceder then op.ceder() end -- (1.7.2: la primera vez arma los puntos de esa zona)
		if Ruta.Cuantos(tipo, set, z.mapa) >= Ruta.MIN_PARADAS then
			return z, (z ~= pref) and pref or nil
		end
	end
	return nil
end

-- La zona y la ruta: -> true, zona | false, motivo
-- 1.8.3 (16): «Llévame» sale de los puntos del mapa y de otras ventanas, casi nunca de la página de Juntar.
if N.Uso and N.Uso.Declarar then N.Uso.Declarar("recoleccion", { "llevame", "en el camino" }) end

function Ll.Llevar(cosa, op)
	if type(cosa) == "string" and not grupo(cosa) then cosa = Ll.Buscar(cosa) end
	local pd = Ll.Pedido(cosa)
	if not pd then return false, "nodo" end
	if InCombatLockdown and InCombatLockdown() then return false, "combate" end
	if N.Uso and N.Uso.Fuera then N.Intentar("uso.recoleccion", N.Uso.Fuera, "recoleccion", "llevame") end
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
	-- 1.5.5 (PL13): nunca una vuelta por «0 lugares». Si en la zona elegida la base de
	-- Recolección no tiene puntos de esto (los datos dicen que sale, pero nadie los ha visto),
	-- la siguiente que sí tenga; y se dice. Sin ninguna, no se arma nada y se dice por qué.
	local elegida, antes = Ll.ZonaConLugares(nil, { zonas = zonas, preferida = z, tipo = pd.tipo, set = set })
	if not elegida then
		if not op.silencio then
			N.Imprimir(format(L["Aún no conozco lugares de %s donde se pueda armar una vuelta. Cuando los veas, Alfa los recuerda."], nombreNodo(pd.claves[1])))
		end
		return false, "lugares"
	end
	local cambio
	if antes then
		cambio = { de = antes.mapa, a = elegida.mapa }
		z = elegida
	end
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
	if cambio then
		texto = format(L["En %s aún no conozco lugares de esto: te llevo a %s, que sí tiene."], nombreZona(cambio.de),
			nombreZona(cambio.a)) .. " " .. texto
	end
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
Ll.RODEO = 1.25          -- 1.4.9: lo que de veras se camina por cada yarda en línea recta (sin N.Viaje)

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

-- 1.5.5 (NAV11): lo que tardas, con la cuenta única de N.Viaje (V.Segundos: op.recta = yardas
-- en línea recta, × su rodeo; op.estado = "pie" | "montado"). Sin N.Viaje, la de antes.
function Ll.Segundos(yardas, op)
	yardas = tonumber(yardas)
	if not yardas then return nil end
	local V = N.Viaje
	if V and type(V.Segundos) == "function" then
		local ok, s = pcall(V.Segundos, yardas, op)
		s = ok and N.LeerNumero(s) or nil
		if s and s >= 0 then return s end
	end
	local f = (type(op) == "table" and op.recta) and Ll.RODEO or 1
	return yardas * f / Ll.Velocidad(type(op) == "table" and op.estado or nil)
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
	-- (1.5.5, NAV11: la cuenta única de N.Viaje, V.Segundos)
	local montado = Ll.Montado()
	local mins = max(1, floor(Ll.Segundos(z.distancia, { recta = true, estado = montado and "montado" or "pie" }) / 60 + 0.5))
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

---------------------------------------------------------------------------
-- 1.5.5 (PL8, «Quiero 100 de oro» y «Un plan para conseguir…»): el ritmo de UN recurso.
-- Antes se contaba como si cada nodo que pisas fuera de ese recurso y diera 2: «3 lotos negros,
-- unos 2 nodos»; «5 cristales arcanos, unos 3 nodos» (y salen de un 5,8 % de las vetas de torio).
-- Ahora, con los datos de Alfa (AlfaDatos.FuentesDe(item).obj: el % de cada nodo que lo da) y con
-- qué parte de los nodos de su ruta es de ese nodo (un punto que se turna con otros, «uno de
-- estos»; la plata sale en lugar del estaño o el cobre: Ll.Parte):
--   Ll.RitmoDe(item) -> { item, tipo, clave (el nodo que más rinde), pct (% de que ese nodo lo dé),
--     parte (de los nodos que juntas en su ruta, la parte que es de ese nodo: 1 si no se turna),
--     porNodo (cuántos te deja cada nodo que juntas), segPorNodo, nodosPorHora, tuyo (tu ritmo),
--     nodosPara = fn(n), segundosPara = fn(n) } | nil (no se recolecta)
--     1.5.5 (H2): cuantos (lo que deja cada vez que lo juntas, de los datos: mincount/maxcount),
--     veces (cuántas veces se junta el mismo nodo: una veta de 2 a 4), porVeta (= porNodo × veces),
--     vetasPara = fn(n) (nodos distintos) y deDatos (true: cuantos salió de los datos).
--   Ll.Ritmo(tipo, item): como siempre; con item, el 2.º valor (objetos por nodo) es el de ese objeto.
--   AlfaRecoleccion.RitmoDe(item) y AlfaRecoleccion.Ritmo(tipo, item).
---------------------------------------------------------------------------
Ll.POR_NODO = 2    -- sin tus datos: lo que da un nodo de lo suyo (una veta o una hierba da de 1 a 3)
Ll.SEG_NODO = 60   -- sin tus datos: un minuto por nodo, con el camino

local function fuentesDelCatalogo(item)
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) ~= "table" or type(AD.FuentesDe) ~= "function" then return nil end
	if not (AD.ObjetosListos and AD.ObjetosListos()) then
		if (InCombatLockdown and InCombatLockdown()) or not (AD.CargarObjetos and AD.CargarObjetos()) then return nil end
	end
	local ok, f = pcall(AD.FuentesDe, item)
	return ok and type(f) == "table" and f or nil
end

-- La parte de los nodos que juntas en su ruta que son de ese nodo (1: todos). De la base de
-- Recolección (tools/nodos.py, de las bases): M.ESPERADO_ALFA (cuántos se esperan vivos: un punto
-- que se turna con otros nodos, «uno de estos», vale lo probable que sea ESE nodo) contra sus
-- puntos, comparado con lo mismo de todos los nodos de su tipo (en cualquier punto hay a veces
-- nada: eso ya lo dice tu ritmo de segundos por nodo); un raro que sale en lugar de otro
-- (Ll.EN_LUGAR: la plata en el estaño y el cobre) cuenta también los puntos de sus anfitriones con
-- M.EN_LUGAR_ALFA (la probabilidad de que un punto del común sea el raro).
-- -> parte, puntos (los suyos en zonas abiertas)
local function vivosDe(clave)
	local esp = M.ESPERADO_ALFA and M.ESPERADO_ALFA[clave] or {}
	local suyos, vivos = 0, 0
	for mapa, n in pairs(Ll.Puntos(clave)) do
		suyos = suyos + n
		vivos = vivos + math.min(n, tonumber(esp[mapa]) or n)
	end
	return suyos, vivos
end
local referencia = {} -- tipo -> lo vivo por punto de todos sus nodos
local function referenciaDe(tipo)
	if referencia[tipo] then return referencia[tipo] end
	local suyos, vivos = 0, 0
	for _, gr in ipairs(M.GRUPOS) do
		if gr.tipo == tipo and not gr.aprendido then
			local s, v = vivosDe(gr.clave)
			suyos, vivos = suyos + s, vivos + v
		end
	end
	local r = (suyos > 0 and vivos > 0) and vivos / suyos or 1
	if datosListos() then referencia[tipo] = r end
	return r
end
local function parteDe(clave)
	local gr = grupo(clave)
	local ref = gr and referenciaDe(gr.tipo) or 1
	local suyos, vivos = vivosDe(clave)
	local anf = Ll.EN_LUGAR[clave]
	if anf then
		local todos, raros = suyos, vivos
		local en = M.EN_LUGAR_ALFA and M.EN_LUGAR_ALFA[clave] or {}
		for _, a in ipairs(anf) do
			local p = tonumber(en[a]) or 0
			for _, n in pairs(Ll.Puntos(a)) do todos, raros = todos + n, raros + n * p * ref end
		end
		if todos > 0 and raros > 0 then return math.min(1, raros / todos / ref), suyos end
	end
	if suyos > 0 and vivos > 0 then return math.min(1, vivos / suyos / ref), suyos end
	return 1, suyos
end
Ll.Parte = parteDe

function Ll.RitmoDe(item)
	item = tonumber(item)
	if not item then return nil end
	-- Los nodos que lo dan, con su %: los del catálogo de Alfa; si no, los nodos de ese objeto (100 %).
	-- 1.5.5 (H2): y cuántos deja cada vez que lo juntas (AlfaDatos.FuentesDe: cuantos, de mincount y
	-- maxcount de las bases: el loto negro 1, la flor de paz de 1 a 3) y cuántas veces se junta el
	-- mismo nodo (veces: una veta se mina de 2 a 4 veces; una hierba, 1).
	local porG, cantG, vecesG = {}, {}, {}
	local f = fuentesDelCatalogo(item)
	for _, o in ipairs(f and f.obj or {}) do
		local g = M.porObjeto[o.id]
		local gr = g and M.GRUPOS[g]
		if gr and (gr.tipo == "mineria" or gr.tipo == "hierbas") and (o.pct or 0) > 0 then
			if not porG[gr.clave] or math.min(100, o.pct) > porG[gr.clave] then
				porG[gr.clave] = math.min(100, o.pct)
				cantG[gr.clave] = tonumber(o.cuantos)
				vecesG[gr.clave] = tonumber(o.veces)
			end
		end
	end
	for _, c in ipairs(Ll.GruposDe(item)) do
		local gr = grupo(c)
		if gr and gr.item == item and not porG[c] then porG[c] = 100 end
	end
	-- (solo los nodos con puntos en zonas abiertas, si hay alguno: la veta de torio de Hakkari
	-- solo está dentro de Zul'Gurub)
	local partes, conPuntos = {}, false
	for clave in pairs(porG) do
		local parte, puntos = parteDe(clave)
		partes[clave] = parte
		if puntos > 0 then conPuntos = true else partes[clave] = -parte end
	end
	local mejor
	for clave, pct in pairs(porG) do
		local gr = grupo(clave)
		local principal = gr and gr.item == item
		local parte = partes[clave]
		if parte < 0 then parte = conPuntos and 0 or -parte end
		local tipo = gr and gr.tipo
		local seg, por, _, porHora = Ll.Ritmo(tipo)
		local tuyo = seg ~= nil
		-- 1.5.5 (H2): lo que deja cada vez, de los datos (el loto: 1 por loto vivo, no los 2 de
		-- fábrica); sin datos, como antes: tu ritmo (o Ll.POR_NODO) en su nodo, 1 en otro.
		local cant = cantG[clave]
		if not (cant and cant > 0) then cant = principal and (por or Ll.POR_NODO) or 1 end
		local veces = vecesG[clave]
		if not (veces and veces >= 1) then veces = 1 end
		local porNodo = parte * pct / 100 * cant
		if porNodo > 0 and (not mejor or porNodo > mejor.porNodo or (porNodo == mejor.porNodo and clave < mejor.clave)) then
			mejor = { item = item, tipo = tipo, clave = clave, pct = pct, parte = parte, porNodo = porNodo,
				cuantos = cant, veces = veces, porVeta = porNodo * veces, deDatos = cantG[clave] ~= nil or nil,
				segPorNodo = seg or Ll.SEG_NODO, nodosPorHora = porHora or math.floor(3600 / (seg or Ll.SEG_NODO) + 0.5), tuyo = tuyo }
		end
	end
	if not mejor then return nil end
	local r = mejor
	-- nodosPara: cuántas veces juntas (cada saqueo; así cuenta Alfa tus nodos y tu ritmo);
	-- vetasPara: cuántos nodos distintos (una veta se junta varias veces).
	r.nodosPara = function(n) return math.ceil((tonumber(n) or 0) / r.porNodo) end
	r.vetasPara = function(n) return math.ceil((tonumber(n) or 0) / r.porVeta) end
	-- (tu ritmo es por cada vez que juntas; el de fábrica, un minuto por nodo con el camino)
	r.segundosPara = function(n) return r.tuyo and r.nodosPara(n) * r.segPorNodo or r.vetasPara(n) * r.segPorNodo end
	return r
end

-- (el Ritmo de siempre, con `item` para los objetos por nodo de ese objeto)
local ritmoTipo = Ll.Ritmo
function Ll.Ritmo(tipo, item)
	local sp, por, nodos, porHora = ritmoTipo(tipo)
	if item == nil then return sp, por, nodos, porHora end
	local r = Ll.RitmoDe(item)
	if r then por = r.porNodo end
	return sp, por, nodos, porHora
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
AlfaRecoleccion.Ritmo = function(tipo, item) return Ll.Ritmo(tipo, item) end
AlfaRecoleccion.RitmoDe = function(item) return Ll.RitmoDe(item) end -- 1.5.5 (PL8)
AlfaRecoleccion.ZonaConLugares = function(cosa, op) return Ll.ZonaConLugares(cosa, op) end -- 1.5.5 (PL13)
AlfaRecoleccion.LoQueJuntas = function(tipo) return Ll.LoQueJuntas(tipo) end
AlfaRecoleccion.Habilidad = function(tipo) return R.Habilidad(tipo) end
AlfaRecoleccion.Pedido = function(cosa) return Ll.Pedido(cosa) end
