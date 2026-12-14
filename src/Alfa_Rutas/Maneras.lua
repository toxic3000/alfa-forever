-- Alfa - Rutas: la mejor manera de conseguir cada cosa (1.5.9). toxic3000 / La Jauría. GPL-3.0.
--
-- Una sola respuesta para lo que dice un plan, el tiempo que calcula y a dónde va su flecha (antes cada
-- uno miraba por su lado: el texto decía «sale de botín», el tiempo no contaba el viaje y la flecha iba a
-- otro lugar). Para N de un objeto, desde donde estás y con tu personaje:
--   * comprarlo: un comerciante de tu bando con lugar conocido, que no sea de una fiesta y que tenga
--     bastantes (los que guardan 1 o 2 no sirven para 10);
--   * de botín: enemigos de tu nivel, fuera de mazmorras y de la tierra del otro bando. El trabajo son las
--     peleas que hacen falta (100 / %), topadas por lo que tardan en volver;
--   * de nodos, desollando o pescando: solo si tienes el oficio (y dice cuánto pide si te falta);
--   * y gana lo que menos tarda en total: el viaje de verdad (N.Viaje: a pie, vuelos, barcos) + el trabajo.
-- Sin ninguna: la subasta, la misión que lo da o, dicho claro, «no sé de dónde sale».
--
--   Mn.De(item, cuantos) -> manera | nil (en combate, o sin datos)
--       { clase = "vende" | "botin" | "cofre" | "nodos" | "cuero" | "pesca" | "subasta" | "mision" | "nada",
--         tipo, como (los de Conseguir.lua), lugar = { map, x, y }, zona (uiMapID), viaje, trabajo, total (s),
--         npc, pnj = { id, ... }, pct, veces, precio, pide = { linea, nivel, tienes }, sinOficio = linea }
--   Mn.Texto(manera, cuantos) -> una o dos frases   Mn.Donde(manera) -> «Tierras Altas de Arathi, a 3 min»
--   Mn.Ir(manera, item, cuantos, boton) -> bool      la flecha, al mismo lugar que dice
--   Mn.Puede(receta) -> bool, por ("oficio" | "nivel"), nivel que pide
--   Mn.Taller("forja" | "yunque") -> { mapa, x, y, seg } | nil    la más cercana de los pueblos de tu bando

local ADDON, M = ...
local L, N = M.L, M.N
local D = M.OficiosDatos
local Cs = M.Conseguir

local Mn = {}
M.Maneras = Mn

local type, ipairs, pairs, tonumber, tostring, pcall, rawget = type, ipairs, pairs, tonumber, tostring, pcall, rawget
local floor, ceil, max, min, format, huge = math.floor, math.ceil, math.max, math.min, string.format, math.huge

Mn.VIGENTE = 45      -- segundos que vale lo calculado...
Mn.CELDA = 200       -- ...si no te moviste más de esto (yardas)
Mn.POR_PELEA = 25    -- segundos por enemigo: pelear, saquear e ir al siguiente
Mn.POR_PIEL = 35     -- ...y desollarlo
Mn.LEJOS = 1800      -- segundos: otro continente, si el viaje no se puede medir
Mn.MUCHO = 8 * 3600  -- más que esto ya no se junta: se dice
Mn.COFRE_MIN = 20    -- % mínimo de un cofre para ir por él
Mn.PESCA_MIN = 15    -- % mínimo: lo que sale una de cada diez veces no se va a pescar a propósito
Mn.HECHO_MIN = 5     -- % mínimo: lo que alguien fabrica y casi no cae no se caza, se compra (1.7.0)
Mn.POR_COFRE = 90    -- segundos de un cofre al siguiente (no todos están a la vez)

local MINERIA, HERBORISTERIA, DESUELLO, PESCA = 186, 182, 393, 356
local LINEA_DE = { mineria = MINERIA, hierbas = HERBORISTERIA }

-- De qué nivel de bestia sale cada cuero (lo que da el juego por nivel de la criatura).
local BESTIA = { [2934] = { 1, 16 }, [2318] = { 5, 26 }, [2319] = { 16, 36 }, [4234] = { 26, 46 }, [4304] = { 36, 57 }, [8170] = { 47, 60 },
	[783] = { 5, 26 }, [4232] = { 16, 36 }, [4235] = { 26, 46 }, [8169] = { 36, 57 } }

local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function ahora() return GetTime and GetTime() or 0 end

local function llamar(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a, b, c, d = pcall(fn, ...)
	if ok then return a, b, c, d end
	return nil
end

local function AR()
	local x = rawget(_G, "AlfaRecoleccion")
	return type(x) == "table" and x or nil
end

local function datos()
	if enCombate() then return nil end
	local AD = M.Datos()
	if not (AD and AD.FuentesTodas and AD.MasCercano) then return nil end
	if AD.ObjetosListos and not AD.ObjetosListos() and AD.CargarObjetos then pcall(AD.CargarObjetos) end
	-- 1.7.0 (M9): con el botín cargado, AD.FuentesTodas trae todas las criaturas que lo sueltan
	-- (no solo las 15 de más %): se elige la más cercana de verdad. Fuera de combate, una vez.
	if AD.BotinListo and not AD.BotinListo() and AD.CargarBotin then pcall(AD.CargarBotin) end
	return AD
end

local function miLado()
	local f = UnitFactionGroup and N.Leer(UnitFactionGroup("player"))
	return (f == "Alliance" and "A") or (f == "Horde" and "H") or nil
end

local function miNivel()
	local n = UnitLevel and N.LeerNumero(UnitLevel("player"))
	return type(n) == "number" and n > 0 and n or 1
end

local function habilidad(linea)
	local Of = M.OficiosGuia
	if Of and Of.Habilidad then
		local r, tope = Of.Habilidad(linea)
		return r, tope
	end
	return nil
end
Mn.Habilidad = habilidad

-- Lo que tardas en llegar a un punto del mapa, con el viaje de verdad. -> segundos | nil
local function viajeA(lg)
	local V = N.Viaje
	if not (type(lg) == "table" and lg.map and lg.x and lg.y and type(V) == "table" and type(V.Estimar) == "function") then return nil end
	local s = N.LeerNumero((llamar(V.Estimar, nil, { map = lg.map, x = lg.x, y = lg.y })))
	return s and s >= 0 and s < huge and s or nil
end
Mn.Viaje = viajeA

-- Nada de la tierra del otro bando ni de adentro de una mazmorra.
local function puntoMio(AD)
	return function(p) return (p.c == 0 or p.c == 1 or p.zona ~= nil) and not (AD.TierraAjena and AD.TierraAjena(p.zona)) end
end

---------------------------------------------------------------------------
-- Cada manera por su lado
---------------------------------------------------------------------------

local function listo(w, x)
	w.lugar = { map = x.map, x = x.x, y = x.y, c = x.c, wx = x.wx, wy = x.wy }
	w.zona = x.map or x.zona
	w.viaje = (x.medido and x.segundos) or viajeA(w.lugar) or x.segundos
	w.trabajo = w.trabajo or 0
	w.total = (w.viaje or Mn.LEJOS) + w.trabajo
	return w
end

local function deFiesta(AD, npc) return AD.EsDeFiesta and AD.EsDeFiesta(npc) and true or false end

-- Comprarlo. -> manera | nil, por qué no ("bando" | "pocos" | "lugar" | nil)
function Mn.Vende(AD, item, cuantos)
	local lado = miLado()
	local bien, pocos, otros, sinLugar = {}, {}, 0, 0
	for _, npc in ipairs(llamar(AD.VendedoresDe, item) or {}) do
		local i = llamar(AD.Info, npc)
		if i and i.lado and lado and i.lado ~= lado then
			otros = otros + 1
		elseif deFiesta(AD, npc) then
			-- (solo está unos días al mes)
		elseif #(llamar(AD.Mundo, npc) or {}) == 0 then
			sinLugar = sinLugar + 1
		else
			local tope = 0
			for _, v in ipairs(llamar(AD.Vende, npc) or {}) do if v.id == item then tope = tonumber(v.maximo) or 0 end end
			if tope == 0 or tope >= cuantos then bien[#bien + 1] = npc else pocos[#pocos + 1] = npc end
		end
	end
	local x = #bien > 0 and llamar(AD.MasCercano, bien, {}) or nil
	-- (el que tú ya viste, si los datos no saben de ninguno)
	if not (x and x.map) and #pocos == 0 and (#bien > 0 or otros == 0) then
		local Co = rawget(_G, "AlfaComercio")
		if type(Co) == "table" and type(Co.Vendedor) == "function" then
			local c, quien, pos = Co.Vendedor(item)
			if type(c) == "number" and type(pos) == "table" and pos.mapa then
				return listo({ clase = "vende", tipo = "comprar", como = "vendedor", quien = quien, precio = c, trabajo = AD.COMPRAR or 5 },
					{ map = pos.mapa, x = pos.x, y = pos.y })
			end
		end
	end
	if not (x and x.map) then
		return nil, (#pocos > 0 and "pocos") or (otros > 0 and "bando") or (sinLugar > 0 and "lugar") or nil
	end
	local precio = Cs.PrecioComerciante(item)
	return listo({ clase = "vende", tipo = "comprar", como = "vendedor", npc = x.ref, precio = precio, trabajo = AD.COMPRAR or 5 }, x)
end

-- Segundos por cada uno que sueltan: las peleas que pide su %, o lo que tardan en volver si son pocos.
local function porUno(AD, npc, pct, deja, cada)
	local n = #(llamar(AD.Mundo, npc) or {})
	local i = llamar(AD.Info, npc) or {}
	local vuelve = (tonumber(i.reaparece) or 0) > 0 and i.reaparece or 300
	local pelea = max(cada or Mn.POR_PELEA, n > 0 and vuelve / n or vuelve)
	return pelea * 100 / max(0.01, pct) / max(1, deja or 1)
end

-- De botín (y de cofres). -> manera | nil
function Mn.Botin(AD, item, cuantos)
	local f = llamar(AD.FuentesTodas, item)
	if type(f) ~= "table" then return nil end
	local lado = miLado()
	local bien, altos, info = {}, {}, {}
	for _, p in ipairs(f.pnj or {}) do
		local pct = tonumber(p.pct) or 0
		local i = llamar(AD.Info, p.id)
		if pct > 0 and not (i and i.lado and lado and i.lado == lado) and not deFiesta(AD, p.id) and not info[p.id] then
			local uno = porUno(AD, p.id, pct, p.cuantos)
			local alto = AD.Alto and llamar(AD.Alto, p.id) or nil
			info[p.id] = { pct = pct, uno = uno, espera = uno * cuantos, alto = alto, deja = p.cuantos }
			if alto then altos[#altos + 1] = p.id
			elseif uno <= (AD.PACIENCIA or 3600) then bien[#bien + 1] = p.id end
		end
	end
	local nodo = { hierba = true, mineral = true, pesca = true }
	for _, o in ipairs(f.obj or {}) do
		local pct = tonumber(o.pct) or 0
		local i = AD.ObjetoMundoInfo and llamar(AD.ObjetoMundoInfo, o.id)
		-- (un cofre tarda mucho en volver: solo si con los que hay te alcanza)
		if pct >= Mn.COFRE_MIN and not (i and nodo[i.clase or ""]) and not info[-o.id] and cuantos * 100 / pct <= #(llamar(AD.Mundo, -o.id) or {}) then
			local uno = Mn.POR_COFRE * 100 / pct / max(1, o.cuantos or 1)
			info[-o.id] = { pct = pct, uno = uno, espera = uno * cuantos, cofre = true }
			bien[#bien + 1] = -o.id
		end
	end
	local function cerca(refs)
		return #refs > 0 and llamar(AD.MasCercano, refs, { lado = false, punto = puntoMio(AD), espera = function(r) return info[r].espera end }) or nil
	end
	local x = cerca(bien)
	if not (x and x.map) then
		-- nada de tu nivel: de lo alto, lo más bajo (y se dice)
		table.sort(altos, function(a, b)
			if info[a].alto ~= info[b].alto then return info[a].alto < info[b].alto end
			return a < b
		end)
		local pocos = {}
		for i = 1, min(3, #altos) do pocos[i] = altos[i] end
		x = cerca(pocos)
	end
	if not (x and x.map) then return nil end
	local y = info[x.ref]
	local w = { clase = y.cofre and "cofre" or "botin", tipo = "conseguir", como = "botin", pct = y.pct, alto = y.alto,
		veces = max(1, ceil(cuantos * 100 / y.pct / max(1, y.deja or 1) - 0.001)), trabajo = y.espera, mision = f.mision and f.mision[1] }
	if D.TELA[item] then w.tipo, w.como = "juntar", "tela" end
	if y.cofre then w.objeto = -x.ref else w.npc = x.ref end
	listo(w, x)
	-- los que también lo sueltan ahí mismo (la flecha va al que te quede más cerca)
	if w.npc then
		w.pnj = { w.npc }
		for _, npc in ipairs(bien) do
			if npc > 0 and npc ~= w.npc and #w.pnj < 5 and info[npc].pct >= y.pct / 2 then
				for _, p in ipairs(llamar(AD.Mundo, npc) or {}) do
					if p.c == x.c and (p.wx - x.wx) ^ 2 + (p.wy - x.wy) ^ 2 <= 300 ^ 2 then w.pnj[#w.pnj + 1] = npc break end
				end
			end
		end
	end
	return w
end

-- El oficio que pide juntarlo: línea, lo que pide, lo que tienes | nil (no es de un nodo)
function Mn.OficioNodo(item)
	local R = AR()
	local dt = R and llamar(R.Datos)
	local claves = R and llamar(R.GruposDe, item)
	if not (type(dt) == "table" and type(dt.grupos) == "table" and type(claves) == "table" and #claves > 0) then return nil end
	local de = {}
	for _, c in ipairs(claves) do de[c] = true end
	local pide, tipo
	for _, g in ipairs(dt.grupos) do
		if de[g.clave] then
			tipo = tipo or g.tipo
			local n = type(g.niveles) == "table" and tonumber(g.niveles[1])
			if n and (not pide or n < pide) then pide = n end
		end
	end
	local linea = LINEA_DE[tipo or ""]
	if not linea then return nil end
	local tienes = habilidad(linea) or tonumber((llamar(R.Habilidad, tipo)))
	return linea, pide or 1, tienes
end

-- De nodos: la zona donde antes acabas (llegar + juntar), de las que da Recolección. -> manera | nil, línea que falta
function Mn.Nodos(item, cuantos)
	local linea, pide, tienes = Mn.OficioNodo(item)
	if not linea then return nil end
	if not tienes then return nil, linea end
	local mejor
	local ops = Cs.Donde(item)
	for _, o in ipairs(ops) do
		local z = o.z or {}
		local ro = Cs.RitmoObjeto(item, o.zona)
		if ro and ro.zona ~= o.zona then ro = nil end
		local uno = ro and ro.seg or (#ops == 1 and Cs.SegPorObjeto(item)) or nil
		if uno then
			local recta = z.distancia and llamar(N.Viaje.Segundos, z.distancia, { recta = true }) or nil
			local real = (not z.distancia or z.distancia > 1200) and viajeA({ map = o.zona, x = 50, y = 50 }) or nil
			local viaje = (recta and real and min(recta, real)) or recta or real or Mn.LEJOS
			-- (de tu nivel primero; una zona alta solo si no hay otra)
			local v = viaje + uno * cuantos + (z.alta and 7200 or 0)
			if not mejor or v < mejor.v then
				mejor = { v = v, zona = o.zona, viaje = viaje, trabajo = uno * cuantos, alta = z.alta, parte = ro and ro.parte, distancia = z.distancia,
					veces = max(1, ceil(cuantos / max(0.01, ro and ro.porNodo or Cs.POR_NODO) - 0.001)) }
			end
		end
	end
	local w = { clase = "nodos", tipo = "juntar", como = "recoleccion", linea = linea, ops = ops }
	if pide > tienes then w.pide = { linea = linea, nivel = pide, tienes = tienes } end
	if not mejor then
		-- (sin cuenta: la primera que dé Recolección)
		if not ops[1] then return nil end
		w.zona = ops[1].zona
		return w
	end
	w.zona, w.viaje, w.trabajo, w.veces, w.parte, w.alta, w.distancia = mejor.zona, mejor.viaje, mejor.trabajo, mejor.veces, mejor.parte, mejor.alta, mejor.distancia
	w.total = w.viaje + w.trabajo
	return w
end

-- Pescándolo. -> manera | nil (no se pesca), línea que falta
function Mn.Pesca(AD, item, cuantos)
	local pe = Cs.Pesca(item)
	if not pe then return nil end
	local tienes = habilidad(PESCA)
	if not tienes then return nil, PESCA end
	local w = { clase = "pesca", tipo = "juntar", como = "pesca", info = pe }
	local mejor
	for _, e in ipairs(AD.DondePescar and llamar(AD.DondePescar, item, { pesca = tienes }) or {}) do
		if e.puedes and (tonumber(e.pct) or 0) >= Mn.PESCA_MIN and not (e.map and AD.TierraAjena and AD.TierraAjena(e.map)) then
			local lances = max(1, ceil(cuantos * 100 / e.pct))
			local trabajo = lances * (AD.POR_LANCE or 15)
			local llegar = e.yardas and (AD.SegundosRecta and AD.SegundosRecta(e.yardas) or e.yardas / 7) or (e.aqui and 0) or Mn.LEJOS
			-- (con un lugar a donde ir, antes que un área sin punto)
			local v = llegar + trabajo + (e.lugar and 0 or 600)
			if not mejor or v < mejor.v then mejor = { v = v, e = e, trabajo = trabajo, lances = lances, llegar = llegar } end
		end
	end
	if not mejor then
		if not pe.minimo or tienes >= pe.minimo then return nil end -- (sale tan poco que no es la manera)
		w.pide = pe.minimo and tienes < pe.minimo and { linea = PESCA, nivel = pe.minimo, tienes = tienes } or nil
		w.trabajo = nil
		return w
	end
	local e = mejor.e
	w.pct, w.veces, w.trabajo, w.area = e.pct, mejor.lances, mejor.trabajo, e.area
	w.zona = e.map
	if e.lugar and e.lugar.map and e.lugar.x then
		w.lugar = e.lugar
		w.viaje = viajeA(e.lugar) or mejor.llegar
	elseif e.aqui then
		w.viaje = 0
	end
	w.total = (w.viaje or Mn.LEJOS) + w.trabajo
	return w
end

-- El cuero: bestias de su nivel (y del tuyo), las más cercanas. -> manera | nil, línea que falta
function Mn.Cuero(AD, item, cuantos)
	if not D.ES_CUERO[item] then return nil end
	local tienes = habilidad(DESUELLO)
	if not tienes then return nil, DESUELLO end
	local b = BESTIA[item]
	local tope = min(miNivel() + (AD.ARRIBA or 2), D.NivelDesollar and D.NivelDesollar(tienes) or 60)
	local w = { clase = "cuero", tipo = "juntar", como = "cuero", desde = b and b[1], hasta = b and b[2] }
	local refs = {}
	for _, x in ipairs(b and llamar(AD.Desollables) or {}) do
		if x.nivelMin >= b[1] and x.nivelMax <= min(b[2], tope) and (x.rango or 0) == 0 then refs[#refs + 1] = x.id end
	end
	local pide = b and (b[1] < 10 and 1 or b[1] < 20 and (b[1] - 10) * 10 or b[1] * 5) or 1
	if tienes < pide then w.pide = { linea = DESUELLO, nivel = pide, tienes = tienes } end
	local x = #refs > 0 and llamar(AD.MasCercano, refs, { lado = false, punto = puntoMio(AD) }) or nil
	if not (x and x.map) then return w end
	w.npc, w.pnj, w.trabajo, w.veces = x.ref, { x.ref }, cuantos * Mn.POR_PIEL, cuantos
	return listo(w, x)
end

---------------------------------------------------------------------------
-- La mejor
---------------------------------------------------------------------------

local function dinero() return M.num(GetMoney and N.Leer(GetMoney()), 0) end

-- La misión que lo da y todavía puedes hacer. -> id | nil
local function misionDe(AD, f)
	for _, l in ipairs({ f.mision or {}, f.elegir or {} }) do
		for _, q in ipairs(l) do
			local ok, por = true, nil
			if AD.Elegible then ok, por = llamar(AD.Elegible, q) end
			if ok or (por ~= "hecha" and por ~= "raza" and por ~= "clase" and por ~= "excluida" and por ~= "nadie" and por ~= "faccion") then return q end
		end
	end
	return nil
end

local function calcular(item, cuantos)
	local AD = datos()
	if not AD then return nil end
	local vende, porQue = Mn.Vende(AD, item, cuantos)
	local nodos, faltaNodos = Mn.Nodos(item, cuantos)
	local pesca, faltaPesca = Mn.Pesca(AD, item, cuantos)
	local cuero, faltaCuero = Mn.Cuero(AD, item, cuantos)
	local sinOficio = faltaNodos or faltaCuero
	local esNodo = nodos ~= nil or faltaNodos ~= nil
	-- (lo que es de un nodo o de desollar no se va a buscar a un botín con suerte)
	local botin = not esNodo and not D.ES_CUERO[item] and Mn.Botin(AD, item, cuantos) or nil
	local mejor
	local function ver(w)
		if not w or not w.total then return end
		local v = w.total
		if w.pide then v = v + 36000 end            -- todavía no puedes
		if w.alto then v = v + 18000 end            -- no es de tu nivel
		if w.clase == "vende" and w.precio and w.precio * cuantos > dinero() then v = v + 7200 end -- no te alcanza
		w.vale = v
		if not mejor or v < mejor.vale then mejor = w end
	end
	ver(vende) ver(nodos) ver(pesca) ver(cuero) ver(botin)
	if not mejor then
		-- sin cuenta de tiempo, pero se sabe cómo (la pesca que pide más de lo que existe, no)
		mejor = nodos or (pesca and not (pesca.pide and pesca.pide.nivel > 300) and pesca) or cuero
	end
	local f = llamar(AD.FuentesTodas, item) or {}
	-- muy fuerte para ti, de muchas horas o de ir abriendo cofres, y se puede comprar: se compra
	local seCompra = Cs.Precio(item) ~= nil or (type(f.fabrica) == "table" and #f.fabrica > 0) -- (o lo hace otro)
	-- 1.7.0 (M9): con todas las criaturas que lo sueltan casi siempre hay una que lo da una de cada treinta
	-- veces: una poción así (295 peleas para 10) no es una manera de conseguirla si otro la hace.
	local suerte = mejor and mejor.clase == "botin" and (mejor.pct or 100) < Mn.HECHO_MIN and type(f.fabrica) == "table" and #f.fabrica > 0
	if mejor and seCompra and (suerte or mejor.alto or mejor.clase == "cofre" or (mejor.total or 0) > Mn.MUCHO) then
		mejor = { clase = "subasta", tipo = "comprar", como = "subasta" }
	end
	if not mejor then
		local q = misionDe(AD, f)
		if sinOficio or seCompra then mejor = { clase = "subasta", tipo = "comprar", como = "subasta" }
		elseif q then mejor = { clase = "mision", tipo = "conseguir", como = "mision", quest = q }
		elseif faltaPesca then mejor = { clase = "subasta", tipo = "comprar", como = "subasta" }
		else mejor = { clase = "nada", tipo = "conseguir", como = "botin" } end
	end
	mejor.sinOficio = sinOficio or (faltaPesca and mejor.clase == "subasta" and faltaPesca) or nil
	mejor.porQue = porQue
	mejor.mundo = f.mundo
	mejor.cuantos = cuantos
	return mejor
end

local guardadas = {} -- item -> { cuantos -> { t, c, x, y, w } }

local function aqui()
	local C = N.Cliente
	if not (C and C.PosicionJugador) then return nil end
	local ok, c, x, y = pcall(C.PosicionJugador)
	if ok and c and type(x) == "number" and type(y) == "number" then return c, x, y end
	return nil
end

local function vigente(g)
	if not g or ahora() - g.t > Mn.VIGENTE then return false end
	local c, x, y = aqui()
	if c == nil or g.c == nil then return true end
	return c == g.c and (x - g.x) ^ 2 + (y - g.y) ^ 2 <= Mn.CELDA ^ 2
end

function Mn.De(item, cuantos)
	item = tonumber(item)
	if not item then return nil end
	cuantos = max(1, floor(tonumber(cuantos) or 1))
	local t = guardadas[item]
	local g = t and t[cuantos]
	if vigente(g) then return g.w end
	if enCombate() then return g and g.w or nil end
	local ok, w = N.Intentar("rutas.maneras", calcular, item, cuantos)
	if not (ok and type(w) == "table") then return g and g.w or nil end
	local c, x, y = aqui()
	guardadas[item] = { [cuantos] = { t = ahora(), c = c, x = x, y = y, w = w } }
	return w
end

function Mn.Olvidar() guardadas = {} end

---------------------------------------------------------------------------
-- Las recetas: ¿puedes hacerla?
---------------------------------------------------------------------------

-- Lo que pide fundir cada barra (los nodos ya dicen lo suyo; las aleaciones, aparte).
local FUNDIR_PIDE = { [2841] = 65, [3859] = 165 }

function Mn.Puede(r)
	if type(r) ~= "table" then return false, "oficio" end
	if r.sabe or not r.linea then return true end
	local h = habilidad(r.linea)
	if not h then return false, "oficio", nil end
	local pide
	if r.fuente == "fundir" then
		pide = FUNDIR_PIDE[r.item]
		if not pide and r.reagents and r.reagents[1] then
			local _, p = Mn.OficioNodo(r.reagents[1].item)
			pide = p
		end
	elseif r.spell then
		local AD = rawget(_G, "AlfaDatos")
		local x = type(AD) == "table" and AD.Receta and not enCombate() and llamar(AD.Receta, r.spell) or nil
		pide = type(x) == "table" and tonumber(x.aprende) or nil
	end
	if pide and pide > h then return false, "nivel", pide, h end
	return true
end

---------------------------------------------------------------------------
-- Forjas y yunques (ForjasDatos.lua: los de los pueblos)
---------------------------------------------------------------------------

local talleres
function Mn.Taller(cual)
	local AD = rawget(_G, "AlfaDatos")
	if enCombate() or type(AD) ~= "table" or type(AD.EnMapa) ~= "function" then return nil end
	if not talleres then
		talleres = {}
		for k, s in pairs(M.FORJAS or {}) do
			local l = {}
			for c, x, y, lado in s:gmatch("(%d+),(-?%d+),(-?%d+),(%d)") do
				l[#l + 1] = { c = tonumber(c), wx = tonumber(x), wy = tonumber(y), lado = (lado == "1" and "A") or (lado == "2" and "H") or nil }
			end
			talleres[k] = l
		end
	end
	local c, x, y = aqui()
	if not c then return nil end
	local lado = miLado()
	local cerca = {}
	for _, t in ipairs(talleres[cual] or {}) do
		if t.c == c and not (t.lado and lado and t.lado ~= lado) then
			cerca[#cerca + 1] = { t = t, d = (t.wx - x) ^ 2 + (t.wy - y) ^ 2 }
		end
	end
	table.sort(cerca, function(a, b) return a.d < b.d end)
	local mejor
	for i = 1, min(3, #cerca) do
		local t = cerca[i].t
		local map, mx, my = llamar(AD.EnMapa, t.c, t.wx, t.wy)
		if map then
			local yd = cerca[i].d ^ 0.5
			local seg = viajeA({ map = map, x = mx, y = my }) or (llamar(N.Viaje.Segundos, yd, { recta = true })) or yd / 7
			if not mejor or seg < mejor.seg then mejor = { mapa = map, x = mx, y = my, seg = seg, distancia = yd } end
		end
	end
	return mejor
end

---------------------------------------------------------------------------
-- Con palabras
---------------------------------------------------------------------------

function Mn.Tiempo(seg)
	seg = tonumber(seg)
	if not seg then return nil end
	if seg < 45 then return L["aquí junto"] end
	return format(L["a %s"], M.Minutos(seg))
end

local function duracion(seg) return N.Duracion(max(60, seg), true) end

local function nombrePnj(npc)
	local AD = rawget(_G, "AlfaDatos")
	local n = npc and type(AD) == "table" and AD.Nombre and llamar(AD.Nombre, "pnj", npc) or nil
	if type(n) == "string" and not N.Secreto(n) and n ~= "" then return n end
	if npc and type(AD) == "table" and AD.PedirNombre then pcall(AD.PedirNombre, "pnj", npc) end
	return nil
end

-- «Tierras Altas de Arathi, a 3 min» | nil
function Mn.Donde(w)
	if type(w) ~= "table" then return nil end
	local z = w.zona and M.Zona(w.zona)
	if not z and w.area and M.OficiosGuia then z = M.OficiosGuia.NombreArea(w.area) end
	if not z then return nil end
	local t = w.viaje and Mn.Tiempo(w.viaje)
	return t and format(L["%s, %s"], z, t) or z
end

local function porciento(p)
	p = tonumber(p) or 0
	if p >= 10 then return tostring(floor(p + 0.5)) end
	return (format("%.1f", p):gsub("%.0$", ""))
end

local function rango(npc)
	local AD = rawget(_G, "AlfaDatos")
	local i = npc and type(AD) == "table" and AD.Info and llamar(AD.Info, npc)
	if not (i and (i.nivelMin or 0) > 0) then return nil end
	return i.nivelMin == i.nivelMax and tostring(i.nivelMin) or (i.nivelMin .. "–" .. i.nivelMax)
end

function Mn.Texto(w, cuantos)
	if type(w) ~= "table" then return nil end
	cuantos = max(1, floor(tonumber(cuantos) or w.cuantos or 1))
	local Of = M.OficiosGuia
	local donde = Mn.Donde(w)
	local p = {}
	local c = w.clase
	if c == "vende" then
		local quien = w.quien or nombrePnj(w.npc) or L["un comerciante"]
		p[1] = donde and not w.quien and format(L["Lo vende %s en %s."], quien, donde) or format(L["Lo vende %s."], quien)
		local falta = w.precio and w.precio * cuantos - dinero()
		if falta and falta > 0 then p[2] = format(L["Te faltan %s para comprarlo."], N.DineroTexto(falta, true)) end
	elseif c == "botin" or c == "cofre" then
		local quien = w.npc and nombrePnj(w.npc)
		local rg = w.npc and rango(w.npc)
		if c == "cofre" then
			p[1] = donde and format(L["Sale de cofres (%s %%) en %s."], porciento(w.pct), donde) or format(L["Sale de cofres (%s %%)."], porciento(w.pct))
		elseif quien then
			p[1] = format(L["Lo suelta %s (%s %%) en %s."], rg and format(L["%s, nivel %s"], quien, rg) or quien, porciento(w.pct), donde or "?")
		else
			p[1] = format(L["Lo sueltan enemigos de nivel %s (%s %%) en %s."], rg or "?", porciento(w.pct), donde or "?")
		end
		if w.alto then p[#p + 1] = L["Todavía es muy fuerte para ti."] end
		if w.total and w.total > Mn.MUCHO then
			p[#p + 1] = format(L["Tardarías más de %s: mejor cómpralo en la subasta."], duracion(Mn.MUCHO))
		elseif w.veces and w.total then
			p[#p + 1] = (c == "cofre" and format(L["≈ %s en total."], duracion(w.total)))
				or (w.veces == 1 and format(L["Una pelea, ≈ %s en total."], duracion(w.total)))
				or format(L["Unas %s peleas, ≈ %s en total."], N.Numero(w.veces), duracion(w.total))
		end
	elseif c == "nodos" then
		if donde then p[1] = format(L["Se junta en %s."], donde) end
		if w.veces and w.total then
			if w.total > Mn.MUCHO then
				p[#p + 1] = format(L["Tardarías más de %s: mejor cómpralo en la subasta."], duracion(Mn.MUCHO))
			else
				p[#p + 1] = format(L["Unos %s nodos, ≈ %s en total."], N.Numero(w.veces), duracion(w.total))
			end
		end
	elseif c == "pesca" then
		if w.veces and donde then
			p[1] = format(L["Se pesca en %s."], donde)
			p[2] = w.viaje and format(L["Unos %s lances, ≈ %s en total."], N.Numero(w.veces), duracion(w.total)) or nil
		else
			local t = Of and Of.TextoPesca(w.info)
			if t then p[1] = (t:gsub("^%l", string.upper)) .. "." end
		end
	elseif c == "cuero" then
		p[1] = w.desde and format(L["Se desuella de bestias de nivel %d a %d."], w.desde, w.hasta) or L["Se desuella de bestias (Desuello)."]
		if donde then p[#p + 1] = format(L["Las más cercanas, en %s: ≈ %s en total."], donde, duracion(w.total)) end
	elseif c == "mision" then
		local t = M.TituloMision(w.quest)
		p[1] = t and format(L["Es recompensa de una misión: %s."], t) or L["Es recompensa de una misión."]
	elseif c == "subasta" then
		if not w.sinOficio then
			p[1] = w.porQue == "pocos" and L["Los comerciantes solo tienen unos pocos a la vez: la subasta es lo más seguro."] or L["Cómpralo en la casa de subastas."]
		end
	else
		if w.porQue == "bando" then p[1] = L["Solo lo venden en el otro bando."]
		elseif w.porQue == "pocos" then p[1] = L["Los comerciantes solo tienen unos pocos a la vez: la subasta es lo más seguro."]
		elseif w.mundo then p[1] = format(L["Cae al azar de enemigos de nivel %d a %d: la subasta es lo más seguro."], w.mundo.min, w.mundo.max)
		else p[1] = L["No sé de dónde sale: búscalo en la subasta o pregúntale a tu manada."] end
	end
	if w.sinOficio then
		p[#p + 1] = format(L["Se junta con %s, y no la tienes: cómpralo en la casa de subastas."], Of and Of.Nombre(w.sinOficio) or "?")
	elseif w.pide then
		p[#p + 1] = format(L["Pide %s %d y tienes %d."], Of and Of.Nombre(w.pide.linea) or "?", w.pide.nivel, w.pide.tienes)
	end
	return #p > 0 and table.concat(p, " ") or nil
end

---------------------------------------------------------------------------
-- Ir
---------------------------------------------------------------------------

local function avisarRiesgo(w, clave)
	local Pg = M.Peligro
	if not (Pg and Pg.AvisarRiesgo and w.lugar) then return end
	N.Intentar("rutas.peligro", Pg.AvisarRiesgo, { { mapa = w.lugar.map, x = w.lugar.x, y = w.lugar.y, npc = w.clase ~= "vende" and w.npc or nil } },
		{ clave = clave, otra = Pg.SinOtra })
end

-- La guía de juntarlo con esos enemigos: la flecha va al más cercano cada vez. -> id | nil, motivo
function Mn.Guia(item, cuantos, pnj)
	local G = M.Guias
	if not (G and G.Def and G.Instalar and G.Abrir) then return nil, "noguide" end
	local cand = {}
	for i, id in ipairs(pnj) do cand[i] = { npc = id } end
	-- (la meta cuenta lo que ya tienes: si llevas 12 y faltan 8, pide 20; la misma cuenta del motor de guías)
	local C = N.Cliente
	local tienes = C and C.CuantosObjetos and M.num(llamar(C.CuantosObjetos, item, true), 0) or 0
	local nombre = M.NombreObjeto(item)
	local id = G.IdEspecial("objeto")
	local def = G.Def(id, nombre, { { title = nombre, note = L["La flecha te lleva a donde sale más cerca de ti."],
		goals = { { t = "collect", item = item, itemName = nombre, count = tienes + cuantos, candidates = cand } } } }, {})
	G.Olvidar(id)
	if not G.Instalar(def) then return nil, "noguide" end
	local i, m = G.Abrir(id)
	if not i then return nil, m end
	return id
end

function Mn.Ir(w, item, cuantos, boton)
	if type(w) ~= "table" then return false end
	cuantos = max(1, floor(tonumber(cuantos) or w.cuantos or 1))
	local nombre = M.NombreObjeto(item)
	if w.clase == "nodos" then
		local K = M.K
		local ops = w.ops or Cs.Donde(item)
		if #ops > 1 and boton and K and K.Menu then
			local items = {}
			for i, o in ipairs(ops) do
				items[i] = { valor = i, icono = o.icono, texto = (o.zona == w.zona and L["Lo más rápido para ti"] or o.titulo) .. ": " .. o.texto }
			end
			K.Menu(boton, items, nil, function(i)
				local o = ops[i]
				if o then Cs.LlevarA(item, o.zona, cuantos) end
			end, 420)
			return true
		end
		return Cs.LlevarA(item, w.zona, cuantos)
	elseif (w.clase == "botin" or w.clase == "cuero") and w.pnj then
		local id, motivo = Mn.Guia(item, cuantos, w.pnj)
		if id then
			M.Empezar()
			avisarRiesgo(w, "objeto:" .. item)
			return true
		end
		if motivo == "tabs" and M.EnCurso then
			M.EnCurso.AvisoLleno()
			return false
		end
	end
	if w.lugar and w.lugar.map and w.lugar.x then
		local etiqueta = (w.clase == "vende" and (w.quien or nombrePnj(w.npc))) or nombre
		if Cs.Flecha(w.lugar.map, w.lugar.x, w.lugar.y, etiqueta) then
			M.Empezar()
			avisarRiesgo(w, "objeto:" .. item)
			return true
		end
	end
	if w.clase == "mision" and w.quest and M.Recoger and M.Recoger.Desbloquear then
		M.Recoger.Desbloquear(w.quest)
		return true
	end
	if w.clase == "subasta" then
		local Ce = M.Cerca
		return Ce and Ce.Ir("auction") or false
	end
	local E = rawget(_G, "AlfaEnciclopedia")
	M.Aviso(nombre, Mn.Texto(w, cuantos) or L["No sé de dónde sale: búscalo en la subasta o pregúntale a tu manada."],
		{ icono = w.clase == "pesca" and "ic-pesca" or "ic-info", pedido = true,
			accion = type(E) == "table" and E.Abrir and { texto = L["Ver en la Enciclopedia"], alClic = function() E.Abrir("item", item) end } or nil })
	return w.clase ~= "nada"
end

-- Los precios, las zonas y tu nivel cambian: se vuelve a pensar.
N.Evento("ZONE_CHANGED_NEW_AREA", Mn.Olvidar)
N.Evento("SKILL_LINES_CHANGED", Mn.Olvidar)
N.Evento("PLAYER_LEVEL_UP", Mn.Olvidar)
