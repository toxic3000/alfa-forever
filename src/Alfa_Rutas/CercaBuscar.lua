-- Alfa - Rutas: el buscador de «Buscar cerca» (1.5.0, oleada 3). toxic3000 / La Jauría. GPL-3.0.
--
-- Hasta la 1.4.9 lo hacía el motor (sus «servicios cercanos»). Ahora es de Alfa:
-- qué hace cada PNJ sale de su plantilla en los datos de Alfa (AlfaDatos.Info:
-- vuelos, posada, repara, banco, subasta, establos, vende, entrena y, de un
-- entrenador, si es de clase y de cuál), lo que vende (AlfaDatos.Vende +
-- ObjetoInfo: comida, agua, componentes, munición), quién enseña cada oficio
-- (AlfaDatos.Oficio: los instructores de cada rango) y los buzones (los objetos
-- del mundo de clase «buzon»). Nunca uno de la otra facción (AlfaDatos.Info.lado)
-- ni uno que está dentro de una mazmorra. Lo más cercano: en línea recta los de
-- tu continente y, de los mejores, el tiempo de viaje de N.Viaje.Estimar.
--
-- El índice (quién es qué) se arma una sola vez, la primera vez que se busca,
-- fuera de combate (unos miles de PNJ, una pasada). Los nombres los da el juego.
--
--   Cb.KINDS = { { key, label, titled?, uses? }, ... }
--   Cb.Find(tipo, linea, desde, ceder) -> lugar, segundos | nil, motivo ("combat" | "missing" | "none")
--       desde: de fábrica, donde estás; ceder: el de una tarea (Tareas.lua), para armar el índice por pedazos
--       lugar = { map, x, y, c, id, kind ("npc" | "object"), name }
--   Cb.Lugares(tipo, linea, desde, ceder) -> { lugar, ... } | nil, motivo   todos, sin medir el viaje (1.9.5: Mandados.lua
--       busca el que menos te desvía de una ruta, que no es el más cercano a ti)   Cb.Nombre(lugar) -> nombre | nil
--       1.9.8: `tipo` puede ser una lista de PNJ ({ npc, ... }); y Find y Lugares llevan al final `rango`: de un oficio, solo
--       los que enseñan ese rango. Nunca uno que solo sale en una fiesta del año.
--   Cb.Go(tipo, linea) -> bool         la flecha (y el viaje) al más cercano
--   Cb.IrA(lugar, etiqueta) -> bool    la flecha (y el viaje) a ese lugar (1.9.8)
--   Cb.Fits(k) -> bool                 ¿te sirve? (flechas o balas: tu arma a distancia)
--   Cb.Olvidar()                       (para el banco)

local ADDON, M = ...
local N, L = M.N, M.L

local type, ipairs, pairs, pcall, rawget, tonumber = type, ipairs, pairs, pcall, rawget, tonumber
local sort = table.sort

local Cb = {}
M.CercaBuscar = Cb

local function AD() local d = rawget(_G, "AlfaDatos") return type(d) == "table" and d or nil end
local function llamar(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a, b, c = pcall(fn, ...)
	if ok then return a, b, c end
	return nil
end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

Cb.KINDS = {
	{ key = "flight", label = L["Maestro de vuelo"] },
	{ key = "innkeeper", label = L["Posadero"] },
	{ key = "repair", label = L["Reparar"] },
	{ key = "bank", label = L["Banco"] },
	{ key = "mailbox", label = L["Buzón"] },
	{ key = "auction", label = L["Casa de subastas"] },
	{ key = "class", label = L["Entrenador de tu clase"] },
	{ key = "trainer", label = L["Entrenadores de profesión"] },
	{ key = "vendor", label = L["Vendedor"], titled = true },
	{ key = "food", label = L["Comida y bebida"], titled = true },
	{ key = "general", label = L["Mercancías generales"], titled = true },
	{ key = "arrows", label = L["Flechas"], titled = true, uses = { 2, 18 } },
	{ key = "bullets", label = L["Balas"], titled = true, uses = { 3 } },
	{ key = "ranged", label = L["Arcos, ballestas y armas de fuego"], titled = true, uses = { 2, 3, 18 } },
	{ key = "reagents", label = L["Componentes"] },
	{ key = "stable", label = L["Establos"] },
}
local KIND = {}
for _, k in ipairs(Cb.KINDS) do KIND[k.key] = k end

-- El número de cada clase en las bases (trainer_class).
local CLASE = { WARRIOR = 1, PALADIN = 2, HUNTER = 3, ROGUE = 4, PRIEST = 5, SHAMAN = 7, MAGE = 8, WARLOCK = 9, DRUID = 11 }

---------------------------------------------------------------------------
-- El índice: tipo -> { ref, ... } (PNJ > 0, buzón < 0)
--
-- 1.7.1 (L2): por partes, cuando alguien pide ese tipo. Antes se armaba entero la primera vez (leer la ficha de las
-- ~7 900 criaturas, lo que vende cada comerciante y los ~1 000 objetos del mundo): 0,15-0,2 s de un jalón en el banco
-- (en el juego, cerca de 0,3) al tocar «Reparar» o al poner «Vende y repara» en la ruta. Ahora «quién hace qué» sale de
-- una pasada del paquete (AD.Papel), lo que vende cada quien solo se mira si buscas comida, flechas..., y los buzones,
-- si buscas un buzón.
---------------------------------------------------------------------------
local indice
function Cb.Olvidar() indice = nil end

local BANDERA = { flight = "vuelos", innkeeper = "posada", repair = "repara", bank = "banco", auction = "subasta", stable = "establos" }

local function agregar(t, k, v)
	local l = t[k]
	if not l then l = {} t[k] = l end
	l[#l + 1] = v
end

-- Lo que vende un comerciante, en grupos de «Buscar cerca».
local function queVende(D, npc)
	local out = {}
	local lista = llamar(D.Vende, npc)
	local n = 0
	for _, v in ipairs(lista or {}) do
		local o = llamar(D.ObjetoInfo, v.id)
		if o then
			n = n + 1
			if o.tipo == "comida" or o.tipo == "agua" then out.food = true end
			if o.tipo == "reactivo" then out.reagents = true end
			if o.clase == 6 and o.subclase == 2 then out.arrows = true end
			if o.clase == 6 and o.subclase == 3 then out.bullets = true end
			if o.clase == 2 and (o.subclase == 2 or o.subclase == 3 or o.subclase == 18) then out.ranged = true end
		end
	end
	-- (mercancías generales: comida, agua y algo más de todos los días)
	if out.food and n >= 6 and not out.ranged then out.general = true end
	return out
end

-- Los comerciantes (sin los que enseñan) y, aparte, lo que vende cada uno.
local function vendedores(D, ceder)
	local venden, ensenan = D.Papel("vende", ceder), D.Papel("entrena", ceder)
	if not (venden and ensenan) then return nil end
	local ensena, out = {}, {}
	for _, id in ipairs(ensenan) do ensena[id] = true end
	for _, id in ipairs(venden) do if not ensena[id] then out[#out + 1] = id end end
	return out
end
local VENDE = { food = true, general = true, reagents = true, arrows = true, bullets = true, ranged = true }

local function buzones(D, ceder)
	local out, n = {}, 0
	if D.ObjetoMundoInfo then
		D.Cada("obj_info", function(id)
			n = n + 1
			if ceder and n % 40 == 0 then ceder() end
			local o = llamar(D.ObjetoMundoInfo, id)
			if o and o.clase == "buzon" then out[#out + 1] = -id end
		end)
	end
	return out
end

-- La lista de un tipo (la primera vez, se arma; `ceder`, desde una tarea de fondo, por pedazos). nil: en combate y sin
-- armar.
local function listaDe(t, D, tipo, ceder)
	if t[tipo] then return t[tipo] end
	if BANDERA[tipo] then
		t[tipo] = D.Papel(BANDERA[tipo], ceder)
	elseif tipo == "vendor" then
		t.vendor = vendedores(D, ceder)
	elseif enCombate() then
		return nil
	elseif tipo == "mailbox" then
		t.mailbox = buzones(D, ceder)
	elseif VENDE[tipo] then
		local venden = listaDe(t, D, "vendor", ceder)
		if not venden then return nil end
		local por = {}
		for k in pairs(VENDE) do por[k] = {} end
		for _, id in ipairs(venden) do
			if ceder then ceder() end
			for k in pairs(queVende(D, id)) do if por[k] then agregar(por, k, id) end end
		end
		for k, l in pairs(por) do t[k] = l end
	else
		t[tipo] = {}
	end
	return t[tipo]
end

local function listos()
	local D = AD()
	if not (D and D.Listo) then return nil, "missing" end
	if not D.Listo() then
		if enCombate() then return nil, "combat" end
		if not (D.Cargar and D.Cargar()) then return nil, "missing" end
	end
	if not indice then
		if enCombate() then return nil, "combat" end
		indice = {}
	end
	return indice, D
end

local function clase()
	local C = N.Cliente
	local p = C and llamar(C.Jugador)
	return type(p) == "table" and p.class or nil
end

-- Los candidatos de un tipo (y, de un entrenador de oficio, su línea).
local function candidatos(t, D, tipo, linea, ceder, solo)
	if type(tipo) == "table" then return tipo end
	if tipo == "class" then
		if ceder and D.PrepararInstructores then D.PrepararInstructores(ceder) end
		return llamar(D.Instructores, 0, CLASE[clase() or ""] or 0) or {}
	end
	if tipo == "trainer" then
		local o = linea and D.Oficio and llamar(D.Oficio, linea)
		if not o then return {} end
		local out, visto = {}, {}
		for r, rango in ipairs(o.rangos or {}) do
			for _, npc in ipairs((not solo or solo == r) and rango or {}) do
				if not visto[npc] then visto[npc] = true out[#out + 1] = npc end
			end
		end
		return out
	end
	return listaDe(t, D, tipo, ceder)
end

local function miLado()
	local f = UnitFactionGroup and UnitFactionGroup("player")
	return (f == "Alliance" and "A") or (f == "Horde" and "H") or nil
end

local CANDIDATOS_VIAJE = 4 -- de los más cercanos en línea recta, a cuántos se les mide el viaje

-- Los instructores de tu clase (1.9.8)
function Cb.DeTuClase()
	local D = AD()
	return D and D.Listo and D.Listo() and candidatos(nil, D, "class") or {}
end

function Cb.Nombre(p)
	if p.kind ~= "npc" then return nil end
	local D = AD()
	local nombre = llamar(D.Nombre, "pnj", p.id)
	if not nombre and D.PedirNombre then llamar(D.PedirNombre, "pnj", p.id) end
	return nombre
end

function Cb.Lugares(tipo, linea, desde, ceder, rango)
	if type(tipo) ~= "table" and not KIND[tipo] then return nil, "kind" end
	local t, D = listos()
	if not t then return nil, D end
	local lado = miLado()
	local lista = {}
	-- (1.7.0: en una tarea, por pedazos: los cientos de vendedores de un jalón eran 40 ms)
	local son = candidatos(t, D, tipo, tonumber(linea), ceder, rango)
	if not son then return nil, "combat" end
	for k, ref in ipairs(son) do
		if ceder and k % 15 == 0 then ceder() end
		local info = ref > 0 and llamar(D.Info, ref) or nil
		-- (1.9.8: ni el que solo está en una fiesta del año, como la Feria de la Luna Negra)
		if not (info and info.lado and lado and info.lado ~= lado) and not llamar(D.EsDeFiesta, ref) then
			local mundo = llamar(D.Mundo, ref) or {}
			local p1 = mundo[1]
			-- (fuera de las mazmorras: solo los de un mapa con zonas del mundo)
			if p1 and not (p1.c ~= 0 and p1.c ~= 1 and D.Mazmorra and llamar(D.Mazmorra, p1.c)) then
				for _, l in ipairs(llamar(D.Lugares, ref) or {}) do
					-- (1.5.8, destinos: en un continente, la altura de un piso que no es el terreno: alt)
					local p = { map = l.map, x = l.x, y = l.y, c = l.c, z = l.z or l.alt, id = ref > 0 and ref or -ref,
						kind = ref > 0 and "npc" or "object" }
					-- (otro continente: M.LEJOS; sin saber dónde estás, todos igual)
					p.recta = desde and M.LineaRecta(desde, p) or M.LEJOS * 2
					lista[#lista + 1] = p
				end
			end
		end
	end
	return lista
end

-- mapa (1.9.8): solo los de ese mapa
function Cb.Find(tipo, linea, desde, ceder, rango, mapa)
	desde = desde or M.Aqui() -- (1.7.0, E11: desde otro punto, la última parada de una vuelta de oro)
	local lista, motivo = Cb.Lugares(tipo, linea, desde, ceder, rango)
	if not lista then return nil, motivo end
	if mapa then
		local aqui = {}
		for _, p in ipairs(lista) do if p.map == mapa then aqui[#aqui + 1] = p end end
		lista = aqui
	end
	if #lista == 0 then return nil, "none" end
	sort(lista, function(a, b) return a.recta < b.recta end)
	local V = N.Viaje
	local mejor, mejorS
	for i = 1, math.min(#lista, CANDIDATOS_VIAJE) do
		if ceder then ceder() end
		local p = lista[i]
		local s = desde and V and type(V.Estimar) == "function" and llamar(V.Estimar, desde, p) or nil
		s = type(s) == "number" and s or p.recta
		if not mejorS or s < mejorS then mejor, mejorS = p, s end
	end
	if mejor.kind == "npc" then mejor.name = Cb.Nombre(mejor) end
	mejor.recta = nil
	return mejor, desde and mejorS or nil
end

function Cb.Go(tipo, linea)
	local p = Cb.Find(tipo, linea)
	local k = KIND[tipo]
	return p ~= nil and Cb.IrA(p, k and k.label)
end

function Cb.IrA(p, etiqueta)
	local V = N.Viaje
	if not (p and V and type(V.Destino) == "function") then return false end
	local nombre = p.name or etiqueta or "?"
	-- 1.5.0 (paridad con la 1.4.6): la flecha dice el nombre del PNJ («Tabernero Grosk»);
	-- mientras el juego lo trae, lo que es («Posadero») y N.Viaje lo cambia al llegar.
	local d = llamar(V.Destino, p.map, p.x, p.y, nombre, { z = p.z, pnj = p.kind == "npc" and p.id or nil })
	if not d then return false end
	if type(V.Empezar) == "function" then llamar(V.Empezar, d, d.label or nombre, etiqueta or nombre) end
	return true
end

-- Flechas o balas solo para quien lleva un arma que las usa (la ranura a distancia).
function Cb.Fits(k)
	if type(k) ~= "table" or not k.uses then return true end
	local id = GetInventoryItemID and N.LeerNumero(GetInventoryItemID("player", 18))
	if not id then return k.key == "ranged" and (clase() == "HUNTER" or clase() == "WARRIOR" or clase() == "ROGUE") end
	local CI = rawget(_G, "C_Item")
	local sub
	if CI and type(CI.GetItemInfoInstant) == "function" then
		local ok, _, _, _, _, _, _, s = pcall(CI.GetItemInfoInstant, id)
		sub = ok and N.LeerNumero(s) or nil
	end
	if not sub then return true end
	for _, u in ipairs(k.uses) do if u == sub then return true end end
	return false
end
