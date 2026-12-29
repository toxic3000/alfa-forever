-- Alfa - Builds: el árbol de talentos real del juego (toxic3000 / La Jauría). GPL-3.0.
--
-- Forever usa un árbol de C_Traits por clase (tres ramas, filas que piden
-- puntos en la rama y flechas). Aquí se lee el árbol vivo, se resuelven los
-- talentos de un build (por spellID, luego por el nombre guardado o en
-- inglés, y luego por el nombre en el idioma del cliente), se calcula el
-- avance y se aplica el plan comprando rangos y confirmando la configuración.
--
-- 1.4.8: todo sale del juego, sin la foto del árbol del motor. Las filas y
-- columnas salen de la posición de cada nodo (posX/posY); la última lectura
-- se guarda por clase (N.Datos("builds").arboles[CLASE]) para dibujar el plan
-- mientras el juego no da el árbol. Un cliente sin C_Traits se lee con la
-- API clásica (GetNumTalentTabs, GetTalentInfo, GetTalentPrereqs).
--
--   T.Leer() -> vivo | nil, razon     ("sinapi" | "sinconfig" | "sinarbol")
--   T.Resolver(build, vivo) -> res    { nodo = spell -> nodeID, faltan, recorte, porLugar }
--                                     (por hechizo, lectura guardada, nombre del juego,
--                                     nombre en inglés y, 1.5.0, por su lugar: T.PorPosicion)
--   T.NombresReservados(plan) -> { nombre... }  los que no están y cuyo punto se dejó libre
--   T.Estado(build, vivo, res) -> st  { hechos, total, siguiente, fuera, libres, gastados }
--   T.PlanCompra(build, vivo, res) -> plan { compras, pendientes, saltados, reservados, bloqueados }
--   T.Aplicar(plan, alTerminar) -> ok, razon
--   T.Disposicion(vivo) -> { specs, nodos, flechas } para dibujar
--   T.Actual() -> vivo (en caché, se renueva con los eventos de talentos)
--   T.LeerClasico() -> vivo | nil, "sinapi"   (la API clásica de talentos)
--   T.Foto() -> la última lectura guardada de tu clase | nil
--
-- Todas las llamadas al cliente pasan por pcall y por Compat.Readable: un
-- valor secreto se lee como desconocido. Nada de esto corre en combate.

local ADDON, M = ...
local N, L = M.N, M.L
local T = {}
M.Arbol = T

local type, pairs, ipairs, pcall, tonumber = type, pairs, ipairs, pcall, tonumber

local function R(v)
	if AlfaNucleo.Cliente.Legible then return AlfaNucleo.Cliente.Legible(v) end
	return v
end

local function llamar(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a, b, c = pcall(fn, ...)
	if ok then return a, b, c end
	return nil
end

-- La última lectura del árbol vivo de tu clase (guardada por Alfa): filas,
-- columnas, flechas, hechizos y nombres. -> { tree, specs, nodes, edges } | nil
local function foto()
	local clase = M.ClaseJugador and M.ClaseJugador()
	local d = clase and N.Datos(M.ID)
	local t = d and type(d.arboles) == "table" and d.arboles[clase]
	return type(t) == "table" and type(t.nodes) == "table" and t or nil
end
T.Foto = foto

-- Filas y columnas de cada rama a partir de la posición de sus nodos: el paso
-- de la rejilla es la menor distancia entre dos posiciones distintas.
local function paso(valores)
	table.sort(valores)
	local rango = #valores > 1 and (valores[#valores] - valores[1]) or 0
	local junto = math.max(1, rango * 0.04)
	local p
	for i = 2, #valores do
		local g = valores[i] - valores[i - 1]
		if g > junto and (not p or g < p) then p = g end
	end
	return p or 1, junto
end

local function rejilla(vivo)
	local xs, ys, minX = {}, {}, {}
	local minY
	for _, n in pairs(vivo.nodos) do
		if n.spec and n.x and n.y then
			xs[#xs + 1], ys[#ys + 1] = n.x, n.y
			if not minX[n.spec] or n.x < minX[n.spec] then minX[n.spec] = n.x end
			if not minY or n.y < minY then minY = n.y end
		end
	end
	if not minY then return end
	local pasoX = paso(xs)
	local pasoY = paso(ys)
	for _, n in pairs(vivo.nodos) do
		if n.spec and n.x and n.y then
			n.col = math.floor((n.x - minX[n.spec]) / pasoX + 0.5) + 1
			n.fila = math.floor((n.y - minY) / pasoY + 0.5) + 1
		end
	end
end

-- Guarda la lectura (compacta) para la próxima vez.
local function guardar(vivo)
	local clase = M.ClaseJugador and M.ClaseJugador()
	if not clase or vivo.clasico then return end
	local d = N.Datos(M.ID)
	d.arboles = type(d.arboles) == "table" and d.arboles or {}
	local t = { tree = vivo.tree, specs = {}, nodes = {}, edges = {} }
	for i, s in ipairs(vivo.specs) do t.specs[i] = s.nombre end
	for id, n in pairs(vivo.nodos) do
		if n.spec and n.fila and n.col then
			t.nodes[id] = { spell = n.spell, max = n.max, spec = n.spec, row = n.fila, col = n.col, name = n.nombre }
			for _, a in ipairs(n.flechas or {}) do t.edges[#t.edges + 1] = { id, a } end
		end
	end
	if next(t.nodes) then d.arboles[clase] = t end
end

function T.Nombre(spell)
	if not spell then return nil end
	local n = C_Spell and C_Spell.GetSpellName and R(llamar(C_Spell.GetSpellName, spell))
	if not n and GetSpellInfo then n = R(llamar(GetSpellInfo, spell)) end
	return type(n) == "string" and n ~= "" and n or nil
end

function T.Icono(spell)
	return spell and AlfaNucleo.Cliente.IconoHechizo and AlfaNucleo.Cliente.IconoHechizo(spell) or nil
end

---------------------------------------------------------------------------
-- Lectura del árbol vivo
---------------------------------------------------------------------------

function T.Config()
	if not C_ClassTalents then return nil end
	local id = R(llamar(C_ClassTalents.GetActiveConfigID))
	return type(id) == "number" and id or nil
end

local function arbolDe(config)
	local info = C_Traits and llamar(C_Traits.GetConfigInfo, config)
	local tree = type(info) == "table" and type(info.treeIDs) == "table" and R(info.treeIDs[1]) or nil
	if type(tree) ~= "number" then
		local f = foto()
		tree = f and f.tree
	end
	return tree
end

-- Spell, nombre e ícono de una entrada del árbol.
local function entrada(config, entryID)
	local e = entryID and llamar(C_Traits.GetEntryInfo, config, entryID)
	local defID = type(e) == "table" and R(e.definitionID)
	local d = defID and llamar(C_Traits.GetDefinitionInfo, defID)
	if type(d) ~= "table" then return nil end
	local spell = R(d.spellID)
	local nombre = R(d.overrideName)
	if type(nombre) ~= "string" or nombre == "" then nombre = T.Nombre(spell) end
	local icono = R(d.overrideIcon) or T.Icono(spell)
	return spell, nombre, icono
end

-- Ramas: los grupos que el marco de talentos usa de cabecera de columna.
local function ramas(config, tree)
	local lista = llamar(C_Traits.GetGroupDisplayInfoByTreeID, tree)
	local out = {}
	if type(lista) ~= "table" then return out end
	for i, g in ipairs(lista) do
		out[#out + 1] = { grupo = R(g.groupID), nombre = R(g.displayName), orden = R(g.orderIndex) or i, gastado = 0 }
	end
	table.sort(out, function(a, b) return (a.orden or 0) < (b.orden or 0) end)
	local ids = {}
	for i, g in ipairs(out) do ids[i] = g.grupo end
	local gc = #ids > 0 and llamar(C_Traits.GetGroupCurrencyInfo, config, ids)
	if type(gc) == "table" then
		for _, g in ipairs(gc) do
			local c = type(g) == "table" and type(g.currencyInfos) == "table" and g.currencyInfos[1]
			local gid = type(g) == "table" and R(g.traitNodeGroupID)
			for _, s in ipairs(out) do
				if s.grupo == gid and type(c) == "table" then s.gastado = R(c.spent) or 0 end
			end
		end
	end
	return out
end

-- Puntos sin gastar y puntos ya gastados (moneda del árbol).
local function puntos(config, tree)
	local list = llamar(C_Traits.GetTreeCurrencyInfo, config, tree, false)
	if type(list) ~= "table" or not list[1] then return nil, nil end
	local libres, gastados = 0, 0
	for _, c in ipairs(list) do
		if type(c) == "table" then
			libres = libres + (R(c.quantity) or 0)
			gastados = gastados + (R(c.spent) or 0)
		end
	end
	return libres, gastados
end

local cache, cacheRazon

-- La API clásica: GetNumTalentTabs / GetTalentTabInfo / GetTalentInfo (nombre,
-- ícono, fila, columna, rango, máximo) / GetTalentPrereqs (fila y columna del
-- que hace falta antes). Nodo = rama * 100 + índice. Sin hechizos: se
-- resuelve por el nombre.
function T.LeerClasico()
	local nTabs = N.LeerNumero(llamar(rawget(_G, "GetNumTalentTabs")))
	local info = rawget(_G, "GetTalentInfo")
	local cuantos = rawget(_G, "GetNumTalents")
	if not (nTabs and nTabs > 0 and type(info) == "function" and type(cuantos) == "function") then return nil, "sinapi" end
	local vivo = { config = nil, tree = nil, nodos = {}, porSpell = {}, porNombre = {}, specs = {}, clasico = true }
	local gastados = 0
	local enLugar = {}
	for i = 1, nTabs do
		local nombreRama, _, gastado = llamar(rawget(_G, "GetTalentTabInfo"), i)
		vivo.specs[i] = { nombre = R(nombreRama), gastado = N.LeerNumero(gastado, 0), orden = i }
		for j = 1, N.LeerNumero(llamar(cuantos, i), 0) do
			local okInfo, nombre, icono, fila, col, rango, max = pcall(info, i, j)
			if not okInfo then nombre = nil end
			nombre = R(nombre)
			if type(nombre) == "string" and nombre ~= "" then
				local id = i * 100 + j
				local n = { id = id, nombre = nombre, icono = R(icono), fila = N.LeerNumero(fila), col = N.LeerNumero(col),
					max = N.LeerNumero(max, 0), activo = N.LeerNumero(rango, 0), spec = i, flechas = {}, disponible = true, flechaOk = true }
				n.actual = n.activo
				vivo.nodos[id] = n
				vivo.porNombre[nombre] = vivo.porNombre[nombre] == nil and id or false
				gastados = gastados + n.activo
				if n.fila and n.col then enLugar[i .. ":" .. n.fila .. ":" .. n.col] = id end
			end
		end
	end
	local prereq = rawget(_G, "GetTalentPrereqs")
	for id, n in pairs(vivo.nodos) do
		local f, c = llamar(prereq, n.spec, id % 100)
		local de = f and c and enLugar[n.spec .. ":" .. tostring(N.LeerNumero(f)) .. ":" .. tostring(N.LeerNumero(c))]
		if de and vivo.nodos[de] then table.insert(vivo.nodos[de].flechas, id) end
	end
	if not next(vivo.nodos) then return nil, "sinarbol" end
	vivo.gastados = gastados
	local libres = N.LeerNumero(llamar(rawget(_G, "UnitCharacterPoints"), "player"))
	if libres == nil then
		local nivel = N.LeerNumero(UnitLevel("player"), 1)
		libres, vivo.estimado = math.max(0, math.max(0, nivel - 9) - gastados), true
	end
	vivo.libres = libres
	return vivo
end

function T.Leer()
	local CT, CC = rawget(_G, "C_Traits"), rawget(_G, "C_ClassTalents")
	if not (CT and CC and CT.GetTreeNodes) then
		local v = T.LeerClasico()
		if v then return v end
		return nil, "sinapi"
	end
	local config = T.Config()
	if not config then return nil, "sinconfig" end
	local tree = arbolDe(config)
	if not tree then return nil, "sinarbol" end
	local ids = llamar(C_Traits.GetTreeNodes, tree)
	if type(ids) ~= "table" or #ids == 0 then return nil, "sinarbol" end
	local specs = ramas(config, tree)
	local grupoSpec = {}
	for i, s in ipairs(specs) do if s.grupo then grupoSpec[s.grupo] = i end end
	local vivo = { config = config, tree = tree, nodos = {}, porSpell = {}, porNombre = {}, specs = specs }
	for _, raw in ipairs(ids) do
		local id = R(raw)
		local info = id and llamar(C_Traits.GetNodeInfo, config, id)
		if type(info) == "table" and R(info.ID) and R(info.ID) ~= 0 and R(info.isVisible) ~= false then
			local entryID = (type(info.activeEntry) == "table" and R(info.activeEntry.entryID))
				or (type(info.entryIDs) == "table" and R(info.entryIDs[1])) or nil
			local spell, nombre, icono = entrada(config, entryID)
			local spec
			if type(info.groupIDs) == "table" then
				for _, g in ipairs(info.groupIDs) do
					local s = grupoSpec[R(g)]
					if s then spec = s end
				end
			end
			local flechas = {}
			if type(info.visibleEdges) == "table" then
				for _, e in ipairs(info.visibleEdges) do
					local to = type(e) == "table" and R(e.targetNode)
					if to then flechas[#flechas + 1] = to end
				end
			end
			local n = {
				id = id, entry = entryID, spell = spell, nombre = nombre, icono = icono,
				max = R(info.maxRanks) or 0, activo = R(info.activeRank) or 0,
				actual = R(info.currentRank) or R(info.activeRank) or 0,
				compra = R(info.canPurchaseRank) and true or false,
				disponible = R(info.isAvailable) ~= false, flechaOk = R(info.meetsEdgeRequirements) ~= false,
				disponibleLeido = type(R(info.isAvailable)) == "boolean",
				x = R(info.posX), y = R(info.posY), spec = spec, flechas = flechas,
			}
			vivo.nodos[id] = n
			if spell then
				local k = spell .. "#" .. n.max
				vivo.porSpell[spell] = vivo.porSpell[spell] == nil and id or false
				vivo.porSpell[k] = id
			end
			if nombre then vivo.porNombre[nombre] = vivo.porNombre[nombre] == nil and id or false end
		end
	end
	vivo.libres, vivo.gastados = puntos(config, tree)
	if vivo.libres == nil then
		-- Sin moneda legible: un punto por nivel desde el 10, menos lo gastado.
		local g = 0
		for _, n in pairs(vivo.nodos) do g = g + n.activo end
		local nivel = R(UnitLevel("player")) or 1
		vivo.gastados = g
		vivo.libres = math.max(0, math.max(0, nivel - 9) - g)
		vivo.estimado = true
	end
	vivo.cambiosPendientes = R(llamar(C_Traits.ConfigHasStagedChanges, config)) and true or false
	rejilla(vivo)
	guardar(vivo)
	return vivo
end

-- El árbol vivo en caché; T.Invalidar() lo descarta (eventos de talentos).
function T.Actual()
	if cache == nil then
		local v, razon = T.Leer()
		cache, cacheRazon = v or false, razon
	end
	return cache or nil, cacheRazon
end

function T.Invalidar() cache, cacheRazon = nil, nil end

---------------------------------------------------------------------------
-- Resolver un build a los nodos vivos
---------------------------------------------------------------------------

-- Nodo de la lectura guardada por spell o por nombre.
local function enFoto(spell, nombre)
	local f = foto()
	if not f then return nil end
	for id, n in pairs(f.nodes) do
		if n.spell == spell then return id, n end
	end
	if nombre then
		for id, n in pairs(f.nodes) do
			if n.name == nombre then return id, n end
		end
	end
end

-- -> res = { nodo = { [spell] = nodeID }, faltan = { nombre... }, recorte = { [spell] = max } }
function T.Resolver(build, vivo)
	local res = { nodo = {}, faltan = {}, recorte = {}, porNodo = {}, porLugar = {} }
	if not (build and vivo) then return res end
	local vistos, maxPedido, nombreDe = {}, {}, {}
	local sinNodo, orden = {}, {}
	for _, p in ipairs(build.picks) do
		maxPedido[p.spell] = math.max(maxPedido[p.spell] or 0, p.rank)
		nombreDe[p.spell] = nombreDe[p.spell] or p.nombre
	end
	for _, p in ipairs(build.picks) do
		local spell = p.spell
		if not vistos[spell] then
			vistos[spell] = true
			orden[#orden + 1] = spell
			local id = vivo.porSpell[spell .. "#" .. (maxPedido[spell] or 0)] or vivo.porSpell[spell]
			if not id then
				local fid = enFoto(spell, nombreDe[spell])
				if fid and vivo.nodos[fid] then id = fid end
			end
			if not id then
				local local_ = T.Nombre(spell)
				local hit = local_ and vivo.porNombre[local_]
				-- Sin el hechizo en tu idioma, el nombre que trae el build (inglés).
				if not hit and nombreDe[spell] then hit = vivo.porNombre[nombreDe[spell]] end
				if hit then id = hit end
			end
			if id and not res.porNodo[id] then
				res.nodo[spell] = id
				res.porNodo[id] = spell
			else
				sinNodo[#sinNodo + 1] = spell
			end
		end
	end
	-- 1.5.0 (o3f): lo que no salió por hechizo ni por nombre, por su lugar en el
	-- árbol (rama, fila, rangos; la columna solo desempata). Va después, para no
	-- quitarle el hueco a un talento que sí se encontró por su nombre.
	for _, spell in ipairs(sinNodo) do
		local id = T.PorPosicion(build, vivo, spell, res.porNodo)
		if id then
			res.nodo[spell] = id
			res.porNodo[id] = spell
			res.porLugar[spell] = true
		end
	end
	for _, spell in ipairs(orden) do
		local id = res.nodo[spell]
		if id then
			local n = vivo.nodos[id]
			if n and n.max > 0 and n.max < (maxPedido[spell] or 0) then res.recorte[spell] = n.max end
		else
			res.faltan[#res.faltan + 1] = T.Nombre(spell) or nombreDe[spell] or tostring(spell)
		end
	end
	res.ok = #res.faltan == 0
	return res
end

-- 1.5.0 (o3f): el nodo vivo en el lugar del talento del plan (Builds/<Clase>.lua,
-- `posiciones`: rama, fila, columna aproximada y rangos). Solo un hueco libre de
-- esa rama y fila con los mismos rangos, que no sea otro talento conocido del
-- plan; si hay dos, el de la misma columna; si no queda claro, ninguno (mejor
-- saltarlo que poner el punto en otro talento). -> nodeID | nil
function T.PorPosicion(build, vivo, spell, ocupados)
	local def = build and build.data
	local pos = def and type(def.posiciones) == "table" and def.posiciones[spell]
	local esp = pos and def.especialidades and def.especialidades[pos[1]]
	local spec = esp and esp.indice
	if not (spec and vivo and vivo.nodos) then return nil end
	-- Los nombres de los talentos conocidos (en tu idioma y en inglés): un nodo
	-- con uno de esos nombres es ese talento, no un hueco.
	local conocidos = {}
	for s in pairs(def.posiciones) do
		local n = T.Nombre(s)
		if n then conocidos[n] = true end
	end
	for _, b in ipairs(def.builds or {}) do
		for _, t in ipairs(b.talentos or {}) do
			if t[3] then conocidos[t[3]] = true end
		end
	end
	local cand = {}
	for id, n in pairs(vivo.nodos) do
		if n.spec == spec and n.fila == pos[2] and n.max == pos[4] and not (ocupados and ocupados[id])
			and not (n.spell and def.posiciones[n.spell]) and not (n.nombre and conocidos[n.nombre]) then
			cand[#cand + 1] = id
		end
	end
	if #cand == 1 then return cand[1] end
	local hit
	for _, id in ipairs(cand) do
		if vivo.nodos[id].col == pos[3] then
			if hit then return nil end
			hit = id
		end
	end
	return hit
end

---------------------------------------------------------------------------
-- Avance del plan
---------------------------------------------------------------------------

-- st = { hechos, total, siguiente (pick), estadoPick = { [i] = "hecho"|"siguiente"|"pendiente"|"falta" },
--        fuera = { { nodo, rangos } }, libres, gastados, planeado = { [nodeID] = rango } }
function T.Estado(build, vivo, res)
	local st = { hechos = 0, total = build and build.total or 0, estadoPick = {}, fuera = {}, planeado = {} }
	if not (build and vivo and res) then return st end
	st.libres, st.gastados = vivo.libres or 0, vivo.gastados or 0
	for _, p in ipairs(build.picks) do
		local id = res.nodo[p.spell]
		if id then
			local tope = res.recorte[p.spell]
			local r = tope and math.min(p.rank, tope) or p.rank
			st.planeado[id] = math.max(st.planeado[id] or 0, r)
		end
	end
	for _, p in ipairs(build.picks) do
		local id = res.nodo[p.spell]
		local n = id and vivo.nodos[id]
		local tope = res.recorte[p.spell]
		if not n or (tope and p.rank > tope) then
			st.estadoPick[p.i] = "falta"
		elseif n.activo >= p.rank then
			st.estadoPick[p.i] = "hecho"
			st.hechos = st.hechos + 1
		elseif not st.siguiente then
			st.siguiente = p
			st.estadoPick[p.i] = "siguiente"
		else
			st.estadoPick[p.i] = "pendiente"
		end
	end
	for id, n in pairs(vivo.nodos) do
		local extra = n.activo - (st.planeado[id] or 0)
		if extra > 0 then st.fuera[#st.fuera + 1] = { nodo = id, rangos = extra, nombre = n.nombre } end
	end
	table.sort(st.fuera, function(a, b) return (a.nombre or "") < (b.nombre or "") end)
	return st
end

-- Lo que compraría "Aplicar": en orden, mientras haya puntos libres.
-- plan = { compras = { { nodo, rank, pick } }, pendientes (picks que esperan
--          más nivel), saltados = { pick } (no están en tu árbol), config }
--
-- 1.5.0 (o3f): un talento del plan que no está en tu árbol (o un rango que tu
-- árbol no tiene) se salta y su punto se queda libre para que lo elijas tú
-- (plan.reservados), así lo demás cae en el nivel que el plan decía; si ya
-- gastaste puntos fuera del plan, esos cuentan como tu elección y no se guarda
-- otro (nunca se atora). Un talento que el árbol todavía no deja tomar (su
-- fila pide más puntos en la rama, T.PUNTOS_FILA por fila, o le falta el de
-- su flecha) espera y entra en cuanto se pueda, sin brincarse el orden de lo
-- demás más que eso.
T.PUNTOS_FILA = 5

function T.PlanCompra(build, vivo, res)
	local plan = { compras = {}, pendientes = 0, saltados = {}, reservados = {}, bloqueados = {},
		config = vivo and vivo.config, nombreDe = {} }
	if not (build and vivo and res) then return plan end
	for _, p in ipairs(build.picks) do
		if p.nombre and not plan.nombreDe[p.spell] then plan.nombreDe[p.spell] = p.nombre end
	end
	local sim, enRama, previos = {}, {}, {}
	for id, n in pairs(vivo.nodos) do
		sim[id] = n.activo or 0
		if n.spec then enRama[n.spec] = (enRama[n.spec] or 0) + (n.activo or 0) end
		for _, a in ipairs(n.flechas or {}) do
			previos[a] = previos[a] or {}
			previos[a][#previos[a] + 1] = id
		end
	end
	-- Lo que el plan pone en cada nodo; lo de más ya es tu elección.
	local planeado = {}
	for _, p in ipairs(build.picks) do
		local id = res.nodo[p.spell]
		local tope = res.recorte[p.spell]
		if id and not (tope and p.rank > tope) then planeado[id] = math.max(planeado[id] or 0, p.rank) end
	end
	local cubiertos = 0
	for id, n in pairs(vivo.nodos) do
		cubiertos = cubiertos + math.max(0, (n.activo or 0) - (planeado[id] or 0))
	end
	local libres = vivo.libres or 0
	local function sePuede(id, n)
		-- Lo que el juego ya deja tomar ahora se puede (comprar más solo abre más).
		if n.disponible and n.flechaOk and n.disponibleLeido then return true end
		if n.spec and n.fila and (enRama[n.spec] or 0) < T.PUNTOS_FILA * (n.fila - 1) then return false end
		for _, pid in ipairs(previos[id] or {}) do
			local pn = vivo.nodos[pid]
			if pn and (sim[pid] or 0) < (pn.max or 0) then return false end
		end
		return true
	end
	local function comprar(p, id, n)
		plan.compras[#plan.compras + 1] = { nodo = id, rank = p.rank, pick = p, nombre = n.nombre or p.nombre }
		sim[id] = p.rank
		if n.spec then enRama[n.spec] = (enRama[n.spec] or 0) + 1 end
		libres = libres - 1
	end
	local espera, esperaNodo = {}, {}
	local function vaciarEspera()
		local hubo = true
		while hubo and libres > 0 do
			hubo = false
			for i, e in ipairs(espera) do
				if sePuede(e.id, e.n) then
					table.remove(espera, i)
					esperaNodo[e.id] = (esperaNodo[e.id] or 1) - 1
					if esperaNodo[e.id] <= 0 then esperaNodo[e.id] = nil end
					comprar(e.p, e.id, e.n)
					hubo = true
					break
				end
			end
		end
	end
	for _, p in ipairs(build.picks) do
		local id = res.nodo[p.spell]
		local n = id and vivo.nodos[id]
		local tope = res.recorte[p.spell]
		if not n or (tope and p.rank > tope) then
			plan.saltados[#plan.saltados + 1] = p
			if cubiertos > 0 then
				cubiertos = cubiertos - 1
			elseif libres > 0 then
				libres = libres - 1
				plan.reservados[#plan.reservados + 1] = p
			end
		elseif (sim[id] or 0) < p.rank then
			if libres <= 0 then
				plan.pendientes = plan.pendientes + 1
			elseif not esperaNodo[id] and sePuede(id, n) then
				comprar(p, id, n)
			else
				espera[#espera + 1] = { p = p, id = id, n = n }
				esperaNodo[id] = (esperaNodo[id] or 0) + 1
			end
		end
		vaciarEspera()
	end
	-- Lo que se quedó esperando: con puntos todavía libres, el árbol no lo deja
	-- (se dice); sin puntos, llega con tus próximos niveles.
	for _, e in ipairs(espera) do
		if libres > 0 then plan.bloqueados[#plan.bloqueados + 1] = e.p else plan.pendientes = plan.pendientes + 1 end
	end
	plan.sobran = libres
	return plan
end

-- Los nombres (sin repetir) de los talentos cuyo punto se dejó libre.
function T.NombresReservados(plan)
	local vistos, out = {}, {}
	for _, p in ipairs(plan and plan.reservados or {}) do
		local n = T.Nombre(p.spell) or p.nombre or (plan.nombreDe and plan.nombreDe[p.spell]) or tostring(p.spell)
		if not vistos[n] then vistos[n] = true out[#out + 1] = n end
	end
	return out
end

---------------------------------------------------------------------------
-- Aplicar: comprar rangos y confirmar
---------------------------------------------------------------------------

T.RAZONES = {
	combate = L["Estás en combate. Los talentos solo se cambian fuera de combate: termina la pelea y vuelve a intentarlo."],
	sinapi = L["Tu cliente no deja cambiar talentos desde un addon. Usa la ventana de talentos del juego (tecla N)."],
	sinconfig = L["El juego todavía no cargó tus talentos. Espera unos segundos o abre la ventana de talentos (tecla N) una vez."],
	nada = L["No hay nada que comprar: o ya tienes todo lo del plan hasta tu nivel, o no tienes puntos libres."],
	bloqueado = L["El juego no deja cambiar talentos ahora mismo"],
	confirmar = L["El juego rechazó confirmar los cambios. Se deshicieron para que tu árbol quede como estaba."],
	-- 1.7.9 (2): el juego no dijo nada en 6 s y tu árbol sigue igual.
	noconfirmo = L["El juego no confirmó tus talentos y tu árbol sigue igual. Vuelve a aplicarlos en un momento o ponlos en la ventana de talentos (tecla N)."],
	nivel = L["Te faltan niveles: cada nivel desde el 10 te da un punto."],
	fila = L["Esa fila todavía no se abre: faltan puntos en esa rama."],
	flecha = L["Ese talento necesita antes otro talento completo (la flecha del árbol)."],
	puntos = L["No quedan puntos libres."],
	otro = L["El juego no dejó comprar ese rango."],
	-- 1.2.0: con la ventana del juego abierta, comprar desde Alfa haría correr
	-- sus avisos marcados por Alfa (lo mismo que bloqueaba el libro de hechizos).
	ventana = L["Cierra la ventana de talentos y hechizos del juego y vuelve a aplicar"],
	pendientes = L["Tienes cambios sin guardar en la ventana de talentos del juego: guárdalos o deshazlos ahí primero"],
}

-- La ventana de talentos del juego a la vista (en Forever es la misma del libro de hechizos).
local function ventanaDelJuego()
	for _, nombre in ipairs({ "PlayerSpellsFrame", "ClassTalentFrame", "PlayerTalentFrame" }) do
		local f = rawget(_G, nombre)
		if type(f) == "table" and f.IsShown and f:IsShown() then return true end
	end
	return false
end

-- La configuración guardada que el marco de talentos tiene elegida (si la
-- hay y sigue existiendo), como hace el botón Aplicar del juego.
local function guardadaElegida()
	if not (PlayerUtil and PlayerUtil.GetCurrentSpecID and C_ClassTalents.GetLastSelectedSavedConfigID) then return nil end
	local spec = R(llamar(PlayerUtil.GetCurrentSpecID))
	if type(spec) ~= "number" then return nil end
	local saved = R(llamar(C_ClassTalents.GetLastSelectedSavedConfigID, spec))
	if type(saved) ~= "number" then return nil end
	local lista = llamar(C_ClassTalents.GetConfigIDsBySpecID, spec)
	if type(lista) == "table" then
		for _, id in ipairs(lista) do if R(id) == saved then return saved end end
	end
	return nil
end

local function razonDeNodo(config, id)
	local info = llamar(C_Traits.GetNodeInfo, config, id)
	if type(info) ~= "table" then return "otro" end
	if R(info.isAvailable) == false then return "fila" end
	if R(info.meetsEdgeRequirements) == false then return "flecha" end
	if R(info.canPurchaseRank) == false then return "puntos" end
	return "otro"
end

local pendiente -- { config, alTerminar, resumen, antes, vencido, dicho }
T.PLAZO, T.PLAZO_TARDE = 6, 20 -- s: lo que se espera la confirmación del juego, y lo que se sigue oyendo después

-- 1.7.9 (2): el rango que el juego ya da por tuyo en un nodo (activeRank) | nil si no se puede leer.
local function rangoActivo(config, id)
	local info = llamar(C_Traits.GetNodeInfo, config, id)
	return type(info) == "table" and R(info.activeRank) or nil
end
-- Cuántos de los nodos comprados tienen hoy más rangos que antes de comprar | nil (no se pudo leer ninguno).
local function rangosSubidos(p)
	local n, leidos = 0, 0
	for _, nodo in ipairs(p.resumen and p.resumen.nodos or {}) do
		local a = p.antes and p.antes[nodo]
		local r = a and rangoActivo(p.config, nodo)
		if r then
			leidos = leidos + 1
			if r > a then n = n + 1 end
		end
	end
	if leidos == 0 then return nil end
	return n
end

-- Antes de comprar: ¿se puede editar ahora? -> ok, razon, texto del juego
function T.PuedeEditar(config)
	if InCombatLockdown() then return false, "combate" end
	if not (C_Traits and C_Traits.PurchaseRank and (C_ClassTalents.CommitConfig or C_Traits.CommitConfig)) then return false, "sinapi" end
	if not config then return false, "sinconfig" end
	if ventanaDelJuego() then return false, "ventana" end
	-- Lo que tú cambiaste en la ventana del juego y no guardaste no se borra (1.2.0).
	if C_Traits.ConfigHasStagedChanges and R(llamar(C_Traits.ConfigHasStagedChanges, config)) then return false, "pendientes" end
	if C_ClassTalents.CanEditTalents then
		local ok, puede, err = pcall(C_ClassTalents.CanEditTalents)
		if ok and R(puede) == false then return false, "bloqueado", R(err) end
	end
	if C_Traits.CanEditConfig then
		local ok, puede, err = pcall(C_Traits.CanEditConfig, config)
		if ok and R(puede) == false then return false, "bloqueado", R(err) end
	end
	return true
end

-- alTerminar(ok, resumen) llega cuando el juego confirma o rechaza.
-- resumen = { compradas = n, fallos = { { compra, razon } } }
function T.Aplicar(plan, alTerminar)
	local config = plan and plan.config
	local puede, razon, textoJuego = T.PuedeEditar(config)
	if not puede then return false, razon, textoJuego end
	if #plan.compras == 0 then return false, "nada" end
	-- 1.7.7 (21): nodos = los que se compraron (Hechizos.lua revisa si su golpe quedó en tu barra)
	local resumen = { compradas = 0, fallos = {}, reservados = T.NombresReservados(plan), nodos = {} }
	-- 1.7.9 (2): los rangos de antes de comprar, para ver después si de verdad subieron.
	local antes = {}
	for _, c in ipairs(plan.compras) do
		if antes[c.nodo] == nil then antes[c.nodo] = rangoActivo(config, c.nodo) or false end
	end
	local fallado = {}
	for _, c in ipairs(plan.compras) do
		if fallado[c.nodo] then
			resumen.fallos[#resumen.fallos + 1] = { compra = c, razon = fallado[c.nodo] }
		else
			local ok, bien = pcall(C_Traits.PurchaseRank, config, c.nodo)
			if ok and R(bien) then
				resumen.compradas = resumen.compradas + 1
				resumen.nodos[#resumen.nodos + 1] = c.nodo
			else
				local r = razonDeNodo(config, c.nodo)
				fallado[c.nodo] = r
				resumen.fallos[#resumen.fallos + 1] = { compra = c, razon = r }
			end
		end
	end
	if resumen.compradas == 0 then
		llamar(C_Traits.RollbackConfig, config)
		return false, (resumen.fallos[1] and resumen.fallos[1].razon) or "otro", nil, resumen
	end
	local ok, bien
	if C_ClassTalents.CommitConfig then
		ok, bien = pcall(C_ClassTalents.CommitConfig, guardadaElegida())
	end
	if not (ok and R(bien)) and C_Traits.CommitConfig then
		ok, bien = pcall(C_Traits.CommitConfig, config)
	end
	if not (ok and R(bien)) then
		llamar(C_Traits.RollbackConfig, config)
		return false, "confirmar", nil, resumen
	end
	local p = { config = config, alTerminar = alTerminar, resumen = resumen, antes = antes }
	pendiente = p
	-- 1.7.9 (2): si el juego no avisa en T.PLAZO s, se vuelve a leer el árbol: con algún rango de más, se
	-- aplicaron; sin ninguno, el juego no los confirmó (antes se daban por aplicados sin mirar). Y se sigue
	-- oyendo T.PLAZO_TARDE s más: un rechazo (o una confirmación) que llegue tarde también se dice.
	AlfaNucleo.Despues(T.PLAZO, function()
		if pendiente ~= p or p.vencido then return end
		p.vencido = true
		T.Invalidar()
		local subieron = rangosSubidos(p)
		AlfaNucleo.Despues(T.PLAZO_TARDE, function() if pendiente == p then pendiente = nil end end)
		if subieron == nil or subieron > 0 then
			p.dicho = true
			if p.alTerminar then p.alTerminar(true, p.resumen) end
		else
			p.dicho = false
			if p.alTerminar then p.alTerminar(false, p.resumen, "noconfirmo") end
		end
	end)
	return true, nil, nil, resumen
end

function T.OnConfigActualizada(_, configID)
	T.Invalidar()
	local p = pendiente
	if p and (R(configID) == nil or R(configID) == p.config) then
		if p.vencido then
			-- (1.7.9, 2: llegó tarde: solo cambia lo dicho si se había dicho que no y ahora sí subieron)
			if p.dicho == false and (rangosSubidos(p) or 0) > 0 then
				pendiente = nil
				if p.alTerminar then p.alTerminar(true, p.resumen) end
			end
			return
		end
		pendiente = nil
		if p.alTerminar then p.alTerminar(true, p.resumen) end
	end
end

function T.OnConfirmacionFallida(_, configID)
	T.Invalidar()
	local p = pendiente
	if p and (R(configID) == nil or R(configID) == p.config) then
		pendiente = nil
		-- (1.7.9, 2: un rechazo tardío tras decir «listo» se dice; si ya se dijo que no, nada más)
		if p.vencido and p.dicho == false then return end
		if p.alTerminar then p.alTerminar(false, p.resumen) end
	end
end

---------------------------------------------------------------------------
-- Disposición para dibujar el árbol
---------------------------------------------------------------------------

-- El nombre de la rama i en tu idioma (Builds/<Clase>.lua): el del juego puede
-- faltar (lectura guardada) o venir en otro idioma.
local function nombreRama(i)
	local dc = M.DatosClase and M.DatosClase()
	for _, sp in pairs(dc and dc.especialidades or {}) do
		if sp.indice == i then return sp.nombre end
	end
	return nil
end
T.NombreRama = nombreRama

-- -> { specs = { { nombre, gastado } }, nodos = { { id, spec, fila, col, spell, nombre, icono, max, activo } },
--      flechas = { { de, a } }, filas, columnas }
-- Filas y columnas de la posición de cada nodo vivo (rejilla) o, si el nodo
-- no la trae, de la lectura guardada.
function T.Disposicion(vivo)
	local f = foto()
	local d = { specs = {}, nodos = {}, flechas = {}, filas = 7, columnas = 4 }
	local nombresSpec = f and f.specs or {}
	if vivo then
		for i, s in ipairs(vivo.specs) do d.specs[i] = { nombre = s.nombre or nombreRama(i) or nombresSpec[i], gastado = s.gastado or 0 } end
	end
	for i, nom in ipairs(nombresSpec) do
		if not d.specs[i] then d.specs[i] = { nombre = nombreRama(i) or nom, gastado = 0 } end
	end
	local puestos = {}
	local function agregar(n)
		d.nodos[#d.nodos + 1] = n
		puestos[n.id] = n
		if n.fila > d.filas then d.filas = n.fila end
		if n.col > d.columnas then d.columnas = n.col end
	end
	if vivo then
		for id, n in pairs(vivo.nodos) do
			local fn = f and f.nodes[id]
			local spec = n.spec or (fn and fn.spec)
			local fila, col = n.fila or (fn and fn.row), n.col or (fn and fn.col)
			if spec and fila and col then
				agregar({ id = id, spec = spec, fila = fila, col = col, spell = n.spell or (fn and fn.spell),
					nombre = n.nombre or T.Nombre(n.spell or (fn and fn.spell)) or (fn and fn.name), icono = n.icono,
					max = n.max, activo = n.activo })
			end
		end
		for id, n in pairs(vivo.nodos) do
			for _, to in ipairs(n.flechas or {}) do
				if puestos[id] and puestos[to] then d.flechas[#d.flechas + 1] = { de = id, a = to } end
			end
		end
	end
	if #d.nodos == 0 and f then
		for id, fn in pairs(f.nodes) do
			agregar({ id = id, spec = fn.spec, fila = fn.row, col = fn.col, spell = fn.spell, nombre = T.Nombre(fn.spell) or fn.name, max = fn.max, activo = 0 })
		end
	end
	if #d.flechas == 0 and f then
		for _, e in ipairs(f.edges or {}) do
			if puestos[e[1]] and puestos[e[2]] then d.flechas[#d.flechas + 1] = { de = e[1], a = e[2] } end
		end
	end
	return d
end

-- Un nodo de la foto o vivo por id (para resolver sin el árbol vivo).
function T.NodoFoto(id)
	local f = foto()
	return f and f.nodes[id]
end

-- Sin árbol vivo (pantalla de carga): se resuelve contra la última lectura
-- guardada para poder dibujar el plan (o, si no hay, con la API clásica).
function T.VivoDeFoto()
	local f = foto()
	if not f then
		local v = T.LeerClasico()
		if v then v.foto = true end
		return v
	end
	local vivo = { config = nil, tree = f.tree, nodos = {}, porSpell = {}, porNombre = {}, specs = {}, libres = 0, gastados = 0, foto = true }
	for i, nom in ipairs(f.specs or {}) do vivo.specs[i] = { nombre = nombreRama(i) or nom, gastado = 0 } end
	for id, fn in pairs(f.nodes) do
		local nombre = T.Nombre(fn.spell) or fn.name
		vivo.nodos[id] = { id = id, spell = fn.spell, nombre = nombre, max = fn.max, activo = 0, actual = 0, spec = fn.spec,
			fila = fn.row, col = fn.col, flechas = {} }
		if fn.spell then
			vivo.porSpell[fn.spell] = id
			vivo.porSpell[fn.spell .. "#" .. (fn.max or 0)] = id
		end
		if nombre then vivo.porNombre[nombre] = vivo.porNombre[nombre] == nil and id or false end
	end
	for _, e in ipairs(f.edges or {}) do
		local n = vivo.nodos[e[1]]
		if n then n.flechas[#n.flechas + 1] = e[2] end
	end
	return vivo
end

-- 1.9.7: los puntos que tienes puestos en un talento, por su hechizo (lo lee Alfa_Combate/Actitud.lua) | nil si no se sabe.
AlfaBuilds = type(rawget(_G, "AlfaBuilds")) == "table" and rawget(_G, "AlfaBuilds") or {}
AlfaBuilds.RangoTalento = function(spell)
	local v = T.Actual()
	if not v or v.foto then return nil end
	local CS = rawget(_G, "C_Spell")
	local id = v.porSpell[spell] or v.porNombre[R(llamar(type(CS) == "table" and CS.GetSpellName or nil, spell)) or ""]
	local n = id and v.nodos[id]
	return n and n.activo or nil
end
