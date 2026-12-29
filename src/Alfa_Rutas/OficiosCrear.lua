-- Alfa - Rutas: las guías de oficios de fabricación (Herrería, Alquimia,
-- Sastrería, Peletería, Ingeniería, Encantamiento, Cocina y Primeros
-- auxilios). toxic3000 / La Jauría. GPL-3.0. 1.3.9.
--
-- Las recetas salen de los datos de Alfa (Oficios.lua: las que puedes aprender,
-- con sus colores y reactivos; en cada punto, la más barata que sigue en
-- naranja o amarillo); se reparten en los cuatro tramos y cada tramo empieza con:
--   * el instructor del rango (cuando ya puedes aprenderlo);
--   * «Tus materiales para 75–150»: cuántos de cada uno, lo que ya tienes
--     aquí, lo que tienen tus otros personajes (mándalo por correo), cuántos
--     te faltan, de dónde salen y lo que cuestan en la subasta; las metas de
--     comprar (con su vendedor) y de juntar (con su zona) piden solo lo que
--     falta, y la guía las baja mientras subes.
-- Después, una receta por paso: «Haz X hasta 35», cuántas veces desde tu
-- habilidad, sus colores, lo que lleva cada una y dónde se aprende.

local ADDON, M = ...
local L, N = M.L, M.N
local D = M.OficiosDatos
local C = {}
M.OficiosCrear = C

local ipairs, pairs, type, floor, ceil, max, min, format, concat = ipairs, pairs, type, math.floor, math.ceil, math.max, math.min, string.format, table.concat

local function Of() return M.OficiosGuia end

local QUEST = { accept = true, turnin = true, complete = true }

-- Las veces que se hace una receta «hasta N» desde la habilidad k (la misma
-- cuenta de siempre: un punto seguro antes del amarillo; después, la
-- probabilidad baja hasta el gris).
function C.Veces(goal, desde, k)
	local y, gris = goal.yellow, goal.grey
	local u = goal.untilSkill
	if not u then return 0 end
	local inicio = max(desde, k)
	if not (y and gris and gris > y) then return max(0, u - inicio) end
	local n = 0
	for x = inicio, u - 1 do
		local p = x < y and 1 or (gris - x) / (gris - y)
		if p > 0 then n = n + 1 / p end
	end
	return n
end

---------------------------------------------------------------------------
-- Las piezas en orden (los rangos), cada una con su habilidad
---------------------------------------------------------------------------

local function recorrer(ctx)
	local Ofi = Of()
	local piezas, pos = {}, 1
	local aprender = {} -- spell -> meta learn (aún sin receta que la use)
	for _, s in ipairs(ctx.pasosMotor) do
		local rango, crafts, quests, niveles = nil, {}, {}, {}
		for _, g in ipairs(s.goals or {}) do
			if g.t == "train" and type(g.rank) == "number" then rango = g.rank
			elseif g.t == "learn" and g.spell then aprender[g.spell] = aprender[g.spell] or g
			elseif g.t == "craft" then crafts[#crafts + 1] = g
			elseif QUEST[g.t] then quests[#quests + 1] = g
			elseif g.t == "level" then niveles[#niveles + 1] = g end
		end
		if rango then
			local extra = {}
			for _, g in ipairs(s.goals or {}) do
				-- Los libros del rango (Cocina, Primeros auxilios) van con él.
				if g.t == "buy" then extra[#extra + 1] = g end
			end
			piezas[#piezas + 1] = { tipo = "rango", rango = rango, pos = s.pos or pos, extra = extra }
		end
		if #quests > 0 then
			piezas[#piezas + 1] = { tipo = "mision", pos = pos, paso = s }
		end
		if #crafts > 0 then
			local ant = piezas[#piezas]
			local p = { tipo = "craft", pos = pos, crafts = crafts, learns = {}, trasMision = ant ~= nil and ant.tipo == "mision" }
			for _, g in ipairs(crafts) do
				local l = g.spell and aprender[g.spell]
				if l then p.learns[#p.learns + 1] = l aprender[g.spell] = nil end
			end
			for _, g in ipairs(crafts) do
				if g.untilSkill then p.desde = p.desde or pos pos = max(pos, g.untilSkill) p.hasta = pos end
			end
			p.desde = p.desde or pos
			piezas[#piezas + 1] = p
		end
	end
	-- Una receta que cruza el fin de un tramo (de 50 a 100) se parte en dos:
	-- hasta 75 en su tramo y de 75 a 100 en el siguiente (cada tramo pide sus
	-- materiales y se salta solo con su habilidad).
	local partidas = {}
	for _, p in ipairs(piezas) do
		while p.tipo == "craft" and p.hasta and Ofi.Tramo(p.desde) ~= Ofi.Tramo(p.hasta - 1) do
			local fin = D.TRAMOS[Ofi.Tramo(p.desde)][2]
			local a = { tipo = "craft", pos = p.pos, desde = p.desde, hasta = fin, learns = p.learns, trasMision = p.trasMision, crafts = {} }
			local b = { tipo = "craft", pos = fin, desde = fin, hasta = p.hasta, learns = {}, crafts = {} }
			for _, g in ipairs(p.crafts) do
				if g.untilSkill then
					local c = {}
					for k, v in pairs(g) do c[k] = v end
					c.untilSkill = fin
					a.crafts[#a.crafts + 1] = c
					b.crafts[#b.crafts + 1] = g
				else
					a.crafts[#a.crafts + 1] = g
				end
			end
			partidas[#partidas + 1] = a
			p = b
		end
		partidas[#partidas + 1] = p
	end
	piezas = partidas
	for _, p in ipairs(piezas) do
		-- Un rango que se aprende al llegar al tope del anterior (75, 150...) ya es del tramo siguiente.
		p.tramo = Ofi.Tramo(p.pos)
	end
	return piezas
end

---------------------------------------------------------------------------
-- Los materiales de un tramo
---------------------------------------------------------------------------

-- item -> cantidad que usan las recetas del tramo n desde la habilidad k
-- (lista: las recetas del tramo; de fábrica, las de la guía armada).
local function demanda(ctx, n, k, soloHasta, lista)
	lista = lista or ctx.crafts[n] or {}
	local t = D.TRAMOS[n]
	local d, orden = {}, {}
	local function sumar(id, q)
		if not d[id] then orden[#orden + 1] = id end
		d[id] = (d[id] or 0) + q
	end
	local start = t[1]
	local contadas = {}
	for _, g in ipairs(lista) do
		if g.untilSkill then
			local v = C.Veces(g, start, k)
			for _, r in ipairs(g.reagents or {}) do sumar(r.item, v * (r.count or 1)) end
			start = max(start, g.untilSkill)
		elseif g.count and g.item then
			contadas[#contadas + 1] = g
		end
	end
	if not soloHasta then
		local ahora, todo = demanda(ctx, n, k, true, lista), demanda(ctx, n, t[1], true, lista)
		for _, g in ipairs(contadas) do
			local parte = 1
			if (todo[g.item] or 0) > 0 then parte = min(1, (ahora[g.item] or 0) / todo[g.item]) end
			for _, r in ipairs(g.reagents or {}) do sumar(r.item, g.count * (r.count or 1) * parte) end
		end
	end
	return d, orden
end
C.Demanda = demanda

---------------------------------------------------------------------------
-- 1.3.9 (pedido de Toxic): llegar a la meta más rápido y más barato
---------------------------------------------------------------------------
-- Una guía clásica elige recetas caras (el hacha de 40 barras de torio) y
-- las hace hasta casi gris. Aquí, con TODAS las recetas que puedes aprender
-- de tu oficio (sus colores, sus reactivos y dónde se aprenden: tu
-- instructor o el vendedor de tu facción), cada punto se sube con la que
-- cuesta menos por punto mientras te da puntos. Los puntos esperados, con la
-- misma cuenta de siempre (C.Veces): naranja 1; amarillo de 1 a 0,5 (unos
-- 0,75); verde de 0,5 a 0 (unos 0,25). Una receta se deja en cuanto otra
-- sale más barata por punto (una en verde casi siempre pierde).
-- El costo de cada una: el precio de subasta si todo lo tiene (Comercio);
-- si no, cuántos materiales base lleva (barra ≈ mineral; lo del proveedor
-- casi nada; lo raro, D.PESO). Lo intermedio (piedras, rollos) cuenta por
-- lo que lleva. Si en un tramo no sale más barato, queda la guía clásica.

local function prob(g, x)
	local y, gris = g.yellow, g.grey
	if not (y and gris and gris > y) then return 1 end
	if x < y then return 1 end
	if x >= gris then return 0 end
	return (gris - x) / (gris - y)
end
C.Prob = prob

local function copia(g)
	local c = {}
	for k, v in pairs(g) do c[k] = v end
	return c
end

-- Las recetas que dan puntos (con sus colores), lo intermedio (lo que otra
-- receta de la guía fabrica) y dónde se aprende cada una.
local function candidatas(ctx, piezas)
	local cands, orden, inter, learns = {}, {}, {}, {}
	local mision, nivelMision
	for _, p in ipairs(piezas) do
		if p.tipo == "mision" then
			mision, nivelMision = p, nil
			for _, g in ipairs(p.paso.goals or {}) do
				if g.t == "level" and tonumber(g.level) then nivelMision = max(nivelMision or 0, tonumber(g.level)) end
			end
		elseif p.tipo == "craft" then
			for _, l in ipairs(p.learns or {}) do
				if l.spell and not learns[l.spell] then learns[l.spell] = l end
			end
			for _, g in ipairs(p.crafts) do
				if g.item and type(g.reagents) == "table" and #g.reagents > 0 and not inter[g.item] then inter[g.item] = g end
				if g.untilSkill and g.yellow and g.grey and g.spell and type(g.reagents) == "table" then
					local c = cands[g.spell]
					if not c then
						-- Se puede desde donde la guía la aprende; la que trae una misión
						-- con nivel (las botas imperiales: nivel 50), solo con ese nivel.
						c = { spell = g.spell, goal = g, desde = p.desde, mision = p.trasMision and mision or nil,
							nivel = p.trasMision and nivelMision or nil, i = #orden + 1 }
						cands[g.spell] = c
						orden[#orden + 1] = c
						if c.mision then
							c.mision.daRecetas = c.mision.daRecetas or {}
							c.mision.daRecetas[g.spell] = true
						end
					elseif p.desde < c.desde then
						c.desde = p.desde
					end
				end
			end
		end
	end
	-- 1.5.0 (oleada 3): las recetas que puedes aprender, de los datos de Alfa
	-- (Oficios.lua, leerPropios): compiten por cada punto desde la habilidad con
	-- que se aprenden; lo que fabrica una cuenta como intermedio.
	for _, r in ipairs(ctx.recetas or {}) do
		ctx.ceder()
		local g = { t = "craft", spell = r.spell, item = r.item, skillLine = ctx.linea, reagents = r.reagents,
			yellow = r.yellow, grey = r.grey, rinde = r.rinde }
		if r.item and not inter[r.item] and not ctx.compras[r.item] then inter[r.item] = g end
		if not cands[r.spell] then
			local c = { spell = r.spell, goal = g, desde = r.desde, i = #orden + 1 }
			cands[r.spell] = c
			orden[#orden + 1] = c
		end
		if r.como ~= "oficio" and not learns[r.spell] then
			local Ofi = Of()
			local nombre = Ofi.Tok(ctx, "spell", r.spell)
			learns[r.spell] = { t = "learn", spell = r.spell, item = r.libro, skillLine = ctx.linea,
				text = r.libro and format(L["Aprende %s con su receta"], nombre) or format(L["Aprende %s con tu instructor"], nombre) }
		end
	end
	return cands, orden, inter, learns
end

-- 1.4.0 (plan 8): las recetas reales de Forever (Comercio las lee al abrir
-- tu oficio: Of.RecetasJuego). Con ellas:
--   * una receta de la guía sin colores (o sin reactivos) toma los del juego;
--   * las que ya sabes y la guía no trae entran a competir por cada punto
--     desde la habilidad con que las viste aprendidas (desde ahí las puedes
--     hacer);
--   * lo intermedio que sabes hacer (un rollo, una piedra) cuenta por lo que
--     lleva, entre lo que rinde.
-- -> cuántas recetas sumó
local function sumarJuego(ctx, piezas, cands, orden, inter)
	local lista = ctx.juego
	if type(lista) ~= "table" or #lista == 0 then return 0 end
	local porSpell, porItem = {}, {}
	for _, r in ipairs(lista) do
		if r.spell then porSpell[r.spell] = r end
		if r.item and r.sabe then porItem[r.item] = porItem[r.item] or r end
	end
	-- 1.5.5 (PL16): lo que Comercio leyó del juego manda sobre los datos (si Forever
	-- cambió los colores o los reactivos de una receta, gana lo del juego).
	local function meta(r, base)
		local g = base and copia(base) or { t = "craft", spell = r.spell, item = r.item, skillLine = ctx.linea }
		if type(r.reagents) == "table" and #r.reagents > 0 then g.reagents = r.reagents end
		if r.yellow and r.grey and r.grey > r.yellow then g.yellow, g.grey = r.yellow, r.grey end
		g.spellName = g.spellName or r.n
		g.itemName = g.itemName or r.n
		g.juego = true
		return g
	end
	local n = 0
	-- Las recetas que los datos ya traían y el juego también leyó: con lo del juego.
	for _, c in ipairs(orden) do
		local r = c.spell and porSpell[c.spell]
		if r and not c.juego then c.goal = meta(r, c.goal) c.goal.juego = nil end
	end
	for item, g in pairs(inter) do
		local r = g.spell and porSpell[g.spell]
		if r then
			local x = meta(r, g)
			x.juego, x.rinde = nil, r.q or g.rinde
			inter[item] = x
		end
	end
	-- La guía: lo que le faltaba.
	for _, p in ipairs(piezas) do
		if p.tipo == "craft" then
			for _, g in ipairs(p.crafts) do
				local r = g.spell and porSpell[g.spell]
				if r and g.untilSkill and not cands[g.spell] and r.yellow and r.grey and r.grey > r.yellow then
					local c = { spell = g.spell, goal = meta(r, g), desde = p.desde, i = #orden + 1, juego = true }
					cands[g.spell] = c
					orden[#orden + 1] = c
					n = n + 1
				end
			end
		end
	end
	-- Lo intermedio que sabes hacer.
	for item, r in pairs(porItem) do
		if not inter[item] and not ctx.compras[item] and type(r.reagents) == "table" and #r.reagents > 0 then
			local g = meta(r)
			g.rinde = r.q or 1
			inter[item] = g
		end
	end
	-- Las que ya sabes.
	for _, r in ipairs(lista) do
		if r.sabe and not cands[r.spell] and r.yellow and r.grey and r.grey > r.yellow and type(r.reagents) == "table" and #r.reagents > 0 then
			local c = { spell = r.spell, goal = meta(r), desde = r.desde or ctx.rank or 1, i = #orden + 1, juego = true, sabida = true }
			cands[r.spell] = c
			orden[#orden + 1] = c
			n = n + 1
		end
	end
	return n
end
C.SumarJuego = sumarJuego

-- Lo que cuesta un material: «precio» (subasta) o «peso» (materiales base).
local function costoMaterial(ctx, op, id, hondo)
	local memo = op.memo
	if memo[id] then return memo[id] end
	local Ofi = Of()
	local g = op.inter[id]
	local v
	if g and hondo < 3 then
		v = 0
		for _, r in ipairs(g.reagents) do v = v + (r.count or 1) * costoMaterial(ctx, op, r.item, hondo + 1) end
		-- 1.4.0: lo que rinde una vez (una receta del juego que da varios).
		v = v / max(1, g.rinde or 1)
	elseif op.modo == "precio" then
		v = Ofi.Precio(id) or 0
	elseif ctx.compras[id] then
		v = D.PESO_VENDEDOR
	else
		-- (1.5.0, oleada 3: lo que no está en D.PESO, por de dónde sale: Oficios.lua)
		-- (1.5.5: lo que pesa ya trae D.PESO, Oficios.lua pesoDe)
		v = (ctx.peso and ctx.peso[id]) or D.PESO[id] or 1
	end
	memo[id] = v
	return v
end

local function costoReceta(ctx, op, g)
	local v = 0
	for _, r in ipairs(g.reagents or {}) do v = v + (r.count or 1) * costoMaterial(ctx, op, r.item, 0) end
	return max(v, 0.01)
end

-- ¿Todo tiene precio de subasta? (lo de los proveedores no hace falta)
-- 1.4.0: solo cuentan las recetas de la guía; una del juego sin precios en
-- el modo «precio» no compite (op.sinPrecio).
local function conPrecios(ctx, op)
	local Ofi = Of()
	local visto = {}
	local base
	function base(id, hondo)
		if visto[id] ~= nil then return visto[id] end
		local g = op.inter[id]
		local ok
		if g and hondo < 3 then
			ok = true
			for _, r in ipairs(g.reagents) do if not base(r.item, hondo + 1) then ok = false end end
		else
			ok = ctx.compras[id] ~= nil or Ofi.Precio(id) ~= nil
		end
		visto[id] = ok
		return ok
	end
	local function todo(c)
		for _, r in ipairs(c.goal.reagents or {}) do if not base(r.item, 0) then return false end end
		return true
	end
	local hay = false
	for _, c in ipairs(op.orden) do
		ctx.ceder() -- (1.7.2: cada material se busca aquí la primera vez)
		if not (c.juego and c.sabida) then
			hay = true
			if not todo(c) then return false end
		end
	end
	op.sinPrecio = {}
	for _, c in ipairs(op.orden) do
		if c.juego and c.sabida and not todo(c) then op.sinPrecio[c] = true end
	end
	if hay then return true end
	for _, c in ipairs(op.orden) do if not op.sinPrecio[c] then return true end end
	return false
end

-- El plan de un tramo: { { c, desde, hasta } }, costo | nil (sin receta para algún punto)
local function planTramo(ctx, op, n)
	local t = D.TRAMOS[n]
	local segs, total = {}, 0
	local actual
	for x = t[1], t[2] - 1 do
		if x % 10 == 0 then ctx.ceder() end
		local mejor, mejorV
		for _, c in ipairs(op.orden) do
			if c.desde <= x and (not c.nivel or (ctx.nivel or 1) >= c.nivel) and not (op.modo == "precio" and op.sinPrecio and op.sinPrecio[c]) then
				local p = prob(c.goal, x)
				if p > 0 then
					local v = c.costo / p
					if not mejor or v < mejorV - 1e-9 then mejor, mejorV = c, v
					elseif op.modo == "precio" and v <= mejorV * 1.03 and (c.vale or 0) > (mejor.vale or 0) then
						-- Casi lo mismo: la que da algo que se vende mejor.
						mejor, mejorV = c, v
					end
				end
			end
		end
		if not mejor then return nil end
		-- No se cambia por casi nada (2 %): menos pasos.
		if actual and mejor ~= actual then
			local pa = prob(actual.goal, x)
			if pa > 0 and (actual.desde <= x) and actual.costo / pa <= mejorV * 1.02 then mejor, mejorV = actual, actual.costo / pa end
		end
		total = total + mejorV
		local s = segs[#segs]
		if s and s.c == mejor then s.hasta = x + 1
		else segs[#segs + 1] = { c = mejor, desde = x, hasta = x + 1 } end
		actual = mejor
	end
	return segs, total
end

-- Lo que costaba el tramo con las recetas de la guía clásica.
local function costoClasico(ctx, op, n, lista)
	local t = D.TRAMOS[n]
	local start, total, hay = t[1], 0, false
	for _, g in ipairs(lista or {}) do
		if g.untilSkill then
			hay = true
			total = total + C.Veces(g, start, t[1]) * costoReceta(ctx, op, g)
			start = max(start, g.untilSkill)
		end
	end
	return hay and total or nil
end

-- Las piezas de un tramo con su plan: una por receta, con lo intermedio
-- primero y lo que se aprende la primera vez que se usa.
local function piezasDe(op, n, segs, usado)
	local out = {}
	for _, s in ipairs(segs) do
		local g = copia(s.c.goal)
		g.untilSkill = s.hasta
		g.juego = nil
		local veces = C.Veces(g, s.desde, s.desde)
		local crafts, learns = {}, {}
		for _, r in ipairs(g.reagents or {}) do
			local ig = op.inter[r.item]
			if ig and ig.spell ~= g.spell then
				local x = copia(ig)
				-- (1.5.5: hasta dónde da puntos lo intermedio, PL22, y cuántos da cada vez:
				-- lo que ya tienes hecho se descuenta de los materiales, PL1)
				x.puntosHasta, x.da = ig.grey, max(1, ig.rinde or 1)
				x.untilSkill, x.yellow, x.grey = nil, nil, nil
				x.count = max(1, ceil(veces * (r.count or 1) / max(1, ig.rinde or 1) - 0.001))
				x.rinde, x.juego = nil, nil
				crafts[#crafts + 1] = x
				if ig.spell and not usado[ig.spell] and op.learns[ig.spell] then learns[#learns + 1] = op.learns[ig.spell] end
				if ig.spell then usado[ig.spell] = true end
			end
		end
		crafts[#crafts + 1] = g
		if not usado[g.spell] and op.learns[g.spell] then learns[#learns + 1] = op.learns[g.spell] end
		usado[g.spell] = true
		out[#out + 1] = { tipo = "craft", pos = s.desde, desde = s.desde, hasta = s.hasta, tramo = n, crafts = crafts, learns = learns,
			trasMision = s.c.mision ~= nil, optimizada = true, sabida = s.c.sabida }
	end
	return out
end

-- -> piezas (las de la guía clásica en los tramos donde no sale más barato)
function C.Optimizar(ctx, piezas)
	local cands, orden, inter, learns = candidatas(ctx, piezas)
	ctx.deJuego = sumarJuego(ctx, piezas, cands, orden, inter)
	local op = { orden = orden, inter = inter, learns = learns, memo = {} }
	op.modo = conPrecios(ctx, op) and "precio" or "peso"
	local Ofi = Of()
	for _, c in ipairs(orden) do
		-- (1.7.2: lo que pesa cada material se calcula la primera vez: uno por uno, para poder ceder entre ellos)
		for _, r in ipairs(c.goal.reagents or {}) do costoMaterial(ctx, op, r.item, 0) ctx.ceder() end
		c.costo = costoReceta(ctx, op, c.goal)
		c.vale = op.modo == "precio" and c.goal.item and Ofi.Precio(c.goal.item) or nil
	end
	ctx.optimizado, ctx.costoModo = {}, op.modo
	if #orden == 0 then return piezas end
	-- Las recetas de la guía clásica de cada tramo (para comparar), como la
	-- seguirías tú: la que pide un nivel que no tienes (las botas imperiales
	-- antes del 50) no se hace y la de antes sigue hasta donde iba aquella
	-- (lo que la propia guía dice: «sigue con el hacha hasta 300»).
	local clasicas = {}
	for _, p in ipairs(piezas) do
		if p.tipo == "craft" then
			local l = clasicas[p.tramo] or {}
			clasicas[p.tramo] = l
			for _, g in ipairs(p.crafts) do
				local c = g.untilSkill and g.spell and cands[g.spell]
				if c and c.nivel and (ctx.nivel or 1) < c.nivel then
					local ant
					for i = #l, 1, -1 do if l[i].untilSkill then ant = i break end end
					if ant then
						l[ant] = copia(l[ant])
						l[ant].untilSkill = max(l[ant].untilSkill, g.untilSkill)
					end
				else
					l[#l + 1] = g
				end
			end
		end
	end
	ctx.craftsGuia = clasicas
	ctx.costos = {}
	local planes = {}
	local usadas = {}
	for n = 1, #D.TRAMOS do
		local antes = costoClasico(ctx, op, n, clasicas[n])
		local segs, total = planTramo(ctx, op, n)
		ctx.costos[n] = { antes = antes, ahora = total, modo = op.modo }
		-- (sin guía clásica con qué comparar, el plan de Alfa es la guía)
		if segs and (not antes or total < antes * 0.98) then
			planes[n] = segs
			ctx.optimizado[n] = { antes = antes, ahora = total }
			for _, s in ipairs(segs) do usadas[s.c.spell] = true end
		else
			for _, g in ipairs(clasicas[n] or {}) do if g.spell then usadas[g.spell] = true end end
		end
	end
	if not next(planes) then return piezas end
	local out, usado = {}, {}
	for n = 1, #D.TRAMOS do
		local lista = {}
		for i, p in ipairs(piezas) do
			if p.tramo == n then
				if not planes[n] then
					lista[#lista + 1] = p
					for _, l in ipairs(p.learns or {}) do if l.spell then usado[l.spell] = true end end
				elseif p.tipo ~= "craft" then
					-- Una misión que solo daba una receta que ya no se usa (las botas sin
					-- nivel 50) se va con ella.
					local sirve = not p.daRecetas
					for sp in pairs(p.daRecetas or {}) do if usadas[sp] then sirve = true end end
					if sirve then p.orden = i lista[#lista + 1] = p end
				end
			end
		end
		if planes[n] then
			for j, p in ipairs(piezasDe(op, n, planes[n], usado)) do p.orden = 100000 + j lista[#lista + 1] = p end
			local RANGO = { rango = 0, mision = 1, craft = 2 }
			table.sort(lista, function(a, b)
				if a.pos ~= b.pos then return a.pos < b.pos end
				if RANGO[a.tipo] ~= RANGO[b.tipo] then return RANGO[a.tipo] < RANGO[b.tipo] end
				return (a.orden or 0) < (b.orden or 0)
			end)
		end
		for _, p in ipairs(lista) do out[#out + 1] = p end
	end
	return out
end

-- De dónde sale un material, en palabras cortas.
local function origen(ctx, id, hechos)
	local Ofi = Of()
	if ctx.compras[id] then return L["lo venden: la flecha te lleva"] end
	if hechos[id] then return L["lo fabricas tú"] end
	local al = D.ALEACION[id]
	if al then return format(L["se funde de %s y %s (Minería)"], Ofi.Tok(ctx, "item", al[1]), Ofi.Tok(ctx, "item", al[2])) end
	local mineral = D.FUNDIR[id]
	if mineral then return format(L["se funde de %s (Minería)"], Ofi.Tok(ctx, "item", mineral)) end
	local tela = D.TELA[id]
	if tela then return format(L["sale de humanoides de nivel %d a %d"], tela[1], tela[2]) end
	if D.ES_CUERO[id] then return L["se desuella (Desuello)"] end
	local AR = rawget(_G, "AlfaRecoleccion")
	if type(AR) == "table" and type(AR.GruposDe) == "function" then
		local ok, g = pcall(AR.GruposDe, id)
		if ok and type(g) == "table" and #g > 0 then
			local Dt = type(AR.Datos) == "function" and AR.Datos()
			local gr = Dt and Dt.grupos
			for _, x in ipairs(gr or {}) do
				if x.clave == g[1] then return x.tipo == "hierbas" and L["se recoge (Herboristería)"] or L["se mina (Minería)"] end
			end
		end
	end
	-- 1.5.5 (PL3): se pesca (dónde, y si tu Pesca llega a la que pide)
	local pe = ctx.pescaDe and ctx.pescaDe[id]
	if pe then
		local t = Ofi.TextoPesca(pe)
		if not pe.solo and ctx.recoger[id] then t = format(L["%s; también sale de botín"], t) end
		return t
	end
	if ctx.recoger[id] then return L["se junta: la flecha te lleva"] end
	return L["en la subasta o de botín"]
end
C.Origen = origen

---------------------------------------------------------------------------
-- 1.5.5 (PL1): los materiales van por receta. Antes «Tus materiales para 225–300»
-- pedía el tramo entero a la vez (41 serviolas, 30 salmones, 5 langostas y el agua)
-- antes de dejarte cocinar, se volvía a abrir al gastar uno y, ya con todo, quedaba
-- con una nota sola que nunca se cerraba. Ahora, antes de cada receta, un paso con lo
-- que lleva ESA receta desde tu habilidad (lo intermedio que ya tienes hecho y lo que
-- apartó la receta de antes, descontados); si no falta nada, no hay paso (la receta lo
-- dice). Todo el tramo va en una línea de la nota del primer paso que te toca.
---------------------------------------------------------------------------

-- item -> cuántos lleva una pieza (una receta con lo intermedio) desde la habilidad k.
local function demandaPieza(ctx, pz, k)
	local Ofi = Of()
	local d, orden = {}, {}
	local function sumar(id, q)
		if not id or q <= 0 then return end
		if not d[id] then orden[#orden + 1] = id end
		d[id] = (d[id] or 0) + q
	end
	local start = pz.desde or 1
	local usa, usaTodo, mains = {}, {}, {}
	for _, g in ipairs(pz.crafts or {}) do
		if g.untilSkill then
			local v, v0 = C.Veces(g, start, k), C.Veces(g, start, start)
			for _, r in ipairs(g.reagents or {}) do
				usa[r.item] = (usa[r.item] or 0) + v * (r.count or 1)
				usaTodo[r.item] = (usaTodo[r.item] or 0) + v0 * (r.count or 1)
			end
			mains[#mains + 1] = { g = g, v = v }
			start = max(start, g.untilSkill)
		end
	end
	-- Lo intermedio (piedras, rollos): lo que aún falta hacer, con lo que ya tienes hecho.
	local hace = {}
	for _, g in ipairs(pz.crafts or {}) do
		if not g.untilSkill and g.count and g.item then
			local parte = (usaTodo[g.item] or 0) > 0 and min(1, (usa[g.item] or 0) / usaTodo[g.item]) or 1
			local da = max(1, g.da or 1)
			local quiere = g.count * da * parte
			local veces = max(0, (quiere - Ofi.Aqui(g.item)) / da)
			hace[g.item] = veces
			for _, r in ipairs(g.reagents or {}) do sumar(r.item, veces * (r.count or 1)) end
		end
	end
	for _, m in ipairs(mains) do
		for _, r in ipairs(m.g.reagents or {}) do
			if hace[r.item] == nil then sumar(r.item, m.v * (r.count or 1)) end
		end
	end
	return d, orden
end
C.DemandaPieza = demandaPieza

-- Las líneas y las metas de unos materiales (d: item -> cuántos), con lo que ya
-- tienes aquí y en tus otros personajes. reservado: lo de tus bolsas que ya apartó
-- una receta de antes (no se cuenta dos veces).
-- -> lineas, metas, comprar, faltan = { { id, n } }
local function lineasMateriales(ctx, d, orden, hechosAntes, reservado)
	local Ofi = Of()
	local lineas, metas, comprar, faltanL = {}, {}, {}, {}
	for _, id in ipairs(orden) do
		ctx.ceder()
		local necesita = ceil((d[id] or 0) - 0.001)
		if necesita > 0 then
			local aqui = max(0, Ofi.Aqui(id) - (reservado and reservado[id] or 0))
			if reservado then reservado[id] = (reservado[id] or 0) + min(aqui, necesita) end
			local otros, quien = Ofi.Otros(id)
			local faltan = max(0, necesita - aqui - otros)
			local tok = Ofi.Tok(ctx, "item", id)
			local partes = {}
			if faltan > 0 then
				partes[1] = format(faltan == 1 and L["%s: te falta %d de %d"] or L["%s: te faltan %d de %d"], tok, faltan, necesita)
				faltanL[#faltanL + 1] = { id = id, n = faltan }
			else
				partes[1] = format(L["%s: %d, ¡ya los tienes!"], tok, necesita)
			end
			if aqui > 0 then partes[#partes + 1] = format(L["tienes %d"], aqui) end
			for i = 1, min(2, #quien) do
				partes[#partes + 1] = format(L["%s tiene %d (mándalo por correo)"], quien[i].nombre or "?", quien[i].n)
			end
			if faltan > 0 then
				if not ctx.compras[id] then comprar[#comprar + 1] = { id = id, n = necesita } end
				partes[#partes + 1] = origen(ctx, id, hechosAntes)
				local p = Ofi.Precio(id)
				if p then partes[#partes + 1] = format(L["≈ %s c/u en la subasta"], N.DineroTexto(p, true)) end
				-- La meta: lo que lleva la receta en tus bolsas al hacerla (lo de tus
				-- otros personajes lo dice la línea: mándalo por correo).
				local cuenta = max(1, necesita - otros)
				local base = ctx.compras[id] or (ctx.recoger[id] and ctx.recoger[id][1])
				if base then
					metas[#metas + 1] = Ofi.Copiar(ctx, base, { count = cuenta, optional = nil, material = true })
				else
					local m = { t = "collect", item = id, itemName = ctx.names["item:" .. id] or tostring(id), count = cuenta, material = true }
					-- 1.5.5 (PL3): un pez: la flecha al banco de peces más cercano donde tu Pesca alcanza
					local lp = ctx.pescaDe and ctx.pescaDe[id] and C.LugarPesca(ctx, id)
					if lp then m.map, m.x, m.y = lp.map, lp.x, lp.y end
					metas[#metas + 1] = m
				end
			end
			lineas[#lineas + 1] = "• " .. concat(partes, " · ")
		end
	end
	return lineas, metas, comprar, faltanL
end

-- 1.5.5 (PL3): dónde pescar un objeto (AlfaDatos.DondePescar: el banco de peces más cercano
-- de la zona que te sirve, con tu Pesca). -> { map, x (0-100), y } | nil
function C.LugarPesca(ctx, id)
	local Dt = ctx.Dt
	if not (Dt and Dt.DondePescar) then return nil end
	local ok, l = pcall(Dt.DondePescar, id, { pesca = ctx.pesca or 0 })
	for _, e in ipairs(ok and type(l) == "table" and l or {}) do
		local p = e.lugar
		if e.puedes and p and p.map and p.x and p.y then return { map = p.map, x = p.x, y = p.y } end
	end
	return nil
end

-- Todo el tramo n desde tu habilidad, en una línea (y lo que ahorró Alfa). -> texto | nil
local function resumenTramo(ctx, n)
	local Ofi = Of()
	local t = D.TRAMOS[n]
	if ctx.rank >= t[2] then return nil end
	local k = max(t[1], ctx.rank)
	local d, orden = {}, {}
	for _, p in ipairs(ctx.piezas or {}) do
		if p.tipo == "craft" and p.tramo == n and not (p.hasta and k >= p.hasta) then
			ctx.ceder()
			local dp, op = demandaPieza(ctx, p, max(p.desde or k, k))
			for _, id in ipairs(op) do
				if not d[id] then orden[#orden + 1] = id end
				d[id] = (d[id] or 0) + dp[id]
			end
		end
	end
	local partes = {}
	for _, id in ipairs(orden) do
		local faltan = max(0, ceil(d[id] - 0.001) - Ofi.Aqui(id) - (Ofi.Otros(id)))
		if faltan > 0 then partes[#partes + 1] = format("%d %s", faltan, Ofi.Tok(ctx, "item", id)) end
	end
	if #orden == 0 then return nil end
	local texto = #partes > 0 and format(L["Para todo el tramo (%d–%d) te faltan: %s."], k, t[2], concat(partes, ", "))
		or L["Ya tienes todo lo de este tramo entre tus personajes."]
	local ahorro = C.Ahorro(ctx, n)
	if ahorro then texto = ahorro .. "\n" .. texto end
	return texto
end
C.ResumenTramo = resumenTramo

local function nombreReceta(ctx, pz)
	local Ofi = Of()
	for _, g in ipairs(pz.crafts or {}) do
		if g.untilSkill then return Ofi.Tok(ctx, "spell", g.spell, g.spellName) end
	end
	return L["Haz la receta"]
end

-- El paso de materiales de una receta. -> paso | nil, lineas (si no hay que juntar nada)
local function pasoMateriales(ctx, pz, hechosAntes, reservado)
	local Ofi = Of()
	if not pz.hasta or ctx.rank >= pz.hasta then return nil end
	local k = max(pz.desde or 1, ctx.rank)
	local d, orden = demandaPieza(ctx, pz, k)
	-- 1.9.4 (4): todo lo que lleva, lo tengas o no (AlfaRuta.MaterialesOficio: lo que no conviene vender del banco)
	ctx.pide = ctx.pide or {}
	ctx.pide[#ctx.pide + 1] = { desde = k, d = d }
	local lineas, metas, comprar, faltanL = lineasMateriales(ctx, d, orden, hechosAntes, reservado)
	if #lineas == 0 then return nil end
	if #metas == 0 then return nil, lineas end
	-- 1.5.5 (H3): un pez que te falta y tu Pesca no alcanza: la guía de Pesca te dice dónde subirla
	-- (bajo el rastreador, «Abrir la guía de Pesca»: OficiosComprar.AvisoPesca).
	local pez
	for _, f in ipairs(faltanL or {}) do
		local pe = ctx.pescaDe and ctx.pescaDe[f.id]
		local pide = pe and not pe.alcanza and (pe.minimo or 1) or nil
		if pide and (not pez or pide > pez.pide) then pez = { item = f.id, pide = pide } end
	end
	if pez then lineas[#lineas + 1] = L["Tu Pesca no alcanza para pescarlo: «Abrir la guía de Pesca», bajo el rastreador, te dice dónde subirla."] end
	local nota = format(L["Lo que lleva %s de %d a %d, con lo que ya tienes descontado:"], nombreReceta(ctx, pz), k, pz.hasta) .. "\n" .. concat(lineas, "\n")
	local s = Ofi.Paso(ctx, pz.tramo, format(L["Tus materiales para %d–%d"], k, pz.hasta), nota, metas, pz.hasta)
	s.materiales = true
	if pez then
		ctx.pidePesca = ctx.pidePesca or {}
		ctx.pidePesca[s] = pez
	end
	if #comprar > 0 then
		ctx.comprarPaso = ctx.comprarPaso or {}
		ctx.comprarPaso[s] = { tramo = pz.tramo, hasta = pz.hasta, lista = comprar }
	end
	return s
end

-- 1.3.9: «Unos 1,374 Thorium Bar en total (antes la guía clásica pedía
-- 1,943).»: el material que más pedía la guía clásica en el tramo, solo si
-- bajó. -> texto, id, ahora, antes | nil
function C.Ahorro(ctx, n)
	if not (ctx.optimizado and ctx.optimizado[n] and ctx.craftsGuia and ctx.craftsGuia[n]) then return nil end
	local t = D.TRAMOS[n]
	local antes = demanda(ctx, n, t[1], false, ctx.craftsGuia[n])
	local ahora = demanda(ctx, n, t[1])
	local propios = {}
	for _, l in ipairs({ ctx.craftsGuia[n], ctx.crafts[n] or {} }) do
		for _, g in ipairs(l) do if g.item then propios[g.item] = true end end
	end
	local id, mas
	for x, q in pairs(antes) do
		if not propios[x] and not ctx.compras[x] and (not mas or q > mas or (q == mas and x < id)) then id, mas = x, q end
	end
	if not id then return nil end
	local a, b = ceil((ahora[id] or 0) - 0.001), ceil(mas - 0.001)
	if a >= b * 0.95 then return nil end
	return format(L["Unos %s %s en total (antes la guía clásica pedía %s)."], N.Numero(a), Of().Tok(ctx, "item", id), N.Numero(b)), id, a, b
end

---------------------------------------------------------------------------
-- Los pasos
---------------------------------------------------------------------------

local function textoReactivos(ctx, g)
	local Ofi = Of()
	local p = {}
	for _, r in ipairs(g.reagents or {}) do p[#p + 1] = format("%d %s", r.count or 1, Ofi.Tok(ctx, "item", r.item)) end
	return concat(p, ", ")
end

-- 1.5.5 (PL7): ¿ya sabes esa receta? (el juego, o lo que Comercio vio en tu ventana de oficio)
local function sabida(ctx, sid)
	if not sid then return false end
	local Cl = N.Cliente
	if Cl and Cl.ConoceHechizo then
		local ok, s = pcall(Cl.ConoceHechizo, sid)
		if ok and s == true then return true end
	end
	for _, r in ipairs(ctx.juego or {}) do if r.spell == sid and r.sabe then return true end end
	return false
end
C.Sabida = sabida

-- extra: líneas que van antes (todo el tramo; «ya tienes lo que lleva»).
local function pasoReceta(ctx, pz, extra)
	local Ofi = Of()
	local metas, lineas = {}, {}
	for _, l in ipairs(pz.learns) do
		if sabida(ctx, l.spell) then
			-- 1.5.5 (PL7): ya la sabes: ni comprarla ni aprenderla (un libro usado ya no está
			-- en tus bolsas y su meta de comprar se volvía a abrir).
			lineas[#lineas + 1] = format(L["Ya sabes %s."], Ofi.Tok(ctx, "spell", l.spell, l.spellName))
		else
			ctx.porAprender = ctx.porAprender or {}
			if l.spell then ctx.porAprender[l.spell] = true end
			if l.item and ctx.compras[l.item] then
				-- (con su hechizo: el motor la da por hecha en cuanto la sabes)
				metas[#metas + 1] = Ofi.Copiar(ctx, ctx.compras[l.item], { count = 1, spell = l.spell, receta = true })
				lineas[#lineas + 1] = format(L["La receta viene en %s: cómprala (la flecha te lleva) y úsala."], Ofi.Tok(ctx, "item", l.item))
			elseif l.item and pz.trasMision then
				lineas[#lineas + 1] = format(L["La receta viene en %s: te la da la misión de antes."], Ofi.Tok(ctx, "item", l.item))
			elseif l.item then
				lineas[#lineas + 1] = format(L["La receta viene en %s: búscala en la subasta o de botín."], Ofi.Tok(ctx, "item", l.item))
			else
				lineas[#lineas + 1] = format(L["Apréndela con tu instructor: %s."], Ofi.Tok(ctx, "spell", l.spell, l.spellName))
			end
			-- «aprende la receta X» con su hechizo (y su instructor, si se aprende con él)
			local aprender = Ofi.Copiar(ctx, l)
			if not l.item then
				local tren = ctx.trenes and ctx.trenes[Ofi.Tramo(pz.desde or 1)]
				if tren and tren.t == "train" then aprender.npc, aprender.candidates = tren.npc, tren.candidates end
			end
			metas[#metas + 1] = aprender
		end
	end
	local titulo, hasta
	local k = max(pz.desde, ctx.rank)
	for _, g in ipairs(pz.crafts) do
		metas[#metas + 1] = Ofi.Copiar(ctx, g)
		local nombre = Ofi.Tok(ctx, "spell", g.spell, g.spellName)
		if g.untilSkill then
			hasta = g.untilSkill
			titulo = format(L["Haz %s hasta %d"], nombre, g.untilSkill)
			local veces = ceil(C.Veces(g, pz.desde, k) - 0.001)
			local y, gris = g.yellow, g.grey
			if y and gris then
				local verde = floor((y + gris) / 2)
				lineas[#lineas + 1] = format(L["Naranja hasta %d, amarillo hasta %d, verde hasta %d."], y, verde, gris)
			end
			if ctx.rank < g.untilSkill then
				lineas[#lineas + 1] = N.Plural(veces, L["Desde tu habilidad: más o menos %d vez."], L["Desde tu habilidad: más o menos %d veces."])
			end
			lineas[#lineas + 1] = format(L["Cada una lleva %s."], textoReactivos(ctx, g))
		elseif g.count then
			titulo = titulo or format(L["Haz %d %s"], g.count, Ofi.Tok(ctx, "item", g.item or 0, g.itemName))
			-- 1.5.5 (PL22): «también dan puntos» solo si a tu habilidad aún dan
			if g.puntosHasta and k >= g.puntosHasta then
				lineas[#lineas + 1] = format(L["Primero %d %s (%s cada una): las usa la receta que sigue."], g.count, Ofi.Tok(ctx, "item", g.item or 0, g.itemName), textoReactivos(ctx, g))
			else
				lineas[#lineas + 1] = format(L["Primero %d %s (%s cada una): las usa la receta que sigue y también dan puntos."], g.count, Ofi.Tok(ctx, "item", g.item or 0, g.itemName), textoReactivos(ctx, g))
			end
		end
	end
	-- 1.4.0 (plan 8): una receta que los datos no traían: la sabes y Alfa la leyó del juego.
	if pz.sabida then lineas[#lineas + 1] = L["Ya la sabes: Alfa la vio en tu ventana de oficio y sale más barata por punto."] end
	if ctx.of.yunque then lineas[#lineas + 1] = format(L["Junto a un yunque, con %s en tus bolsas."], Ofi.Tok(ctx, "item", ctx.of.herramienta)) end
	local nota = concat(lineas, " ")
	if extra and #extra > 0 then nota = concat(extra, "\n") .. "\n" .. nota end
	return Ofi.Paso(ctx, pz.tramo, titulo or L["Haz la receta"], nota, metas, hasta)
end

local function pasoMision(ctx, pz)
	local Ofi = Of()
	local metas = {}
	for _, g in ipairs(pz.paso.goals or {}) do
		if g.t ~= "note" then metas[#metas + 1] = Ofi.Copiar(ctx, g) end
	end
	return Ofi.Paso(ctx, pz.tramo, pz.paso.title or L["Misión de tu oficio"],
		L["Una misión de tu oficio: la necesitas para seguir subiendo. Tómala y entrégala; la flecha te lleva."], metas)
end

local function recetasPorTramo(piezas)
	local t = {}
	for _, p in ipairs(piezas) do
		if p.tipo == "craft" then
			local l = t[p.tramo] or {}
			t[p.tramo] = l
			for _, g in ipairs(p.crafts) do l[#l + 1] = g end
		end
	end
	return t
end

function C.Armar(ctx)
	local Ofi = Of()
	local piezas = recorrer(ctx)
	-- 1.3.9: las más baratas (Optimizar guarda las de la guía clásica en
	-- ctx.craftsGuia, para decir cuánto bajó).
	ctx.craftsGuia = recetasPorTramo(piezas)
	piezas = C.Optimizar(ctx, piezas)
	ctx.piezas = piezas
	ctx.crafts = recetasPorTramo(piezas)
	local hechos = {}
	local hayRango1 = false
	for n = 1, #D.TRAMOS do
		local ultimo, ultimoHasta
		-- 1.5.5 (PL1): todo el tramo, en la nota del primer paso que te toca de él
		local resumen = resumenTramo(ctx, n)
		local reservado = {}
		for _, p in ipairs(piezas) do
			if p.tramo == n then
				ctx.ceder()
				if p.tipo == "rango" then
					local extra = {}
					if p.rango == 1 then
						hayRango1 = true
						local h = ctx.of.herramienta and ctx.compras[ctx.of.herramienta]
						if h then extra[#extra + 1] = Ofi.Copiar(ctx, h, { count = 1 }) end
					end
					for _, g in ipairs(p.extra or {}) do extra[#extra + 1] = Ofi.Copiar(ctx, g) end
					Ofi.PasoRango(ctx, p.rango, extra, n)
				elseif p.tipo == "craft" then
					local antes = {}
					local te = not (p.hasta and ctx.rank >= p.hasta)
					if te and resumen then antes[1] = resumen resumen = nil end
					local ms, ya = pasoMateriales(ctx, p, hechos, reservado)
					if ms then
						if #antes > 0 then ms.note = concat(antes, "\n") .. "\n" .. ms.note antes = {} end
					elseif ya then
						antes[#antes + 1] = L["Ya tienes lo que lleva:"] .. "\n" .. concat(ya, "\n")
					end
					ultimo = pasoReceta(ctx, p, antes)
					ultimoHasta = p.hasta
				else
					pasoMision(ctx, p)
				end
			end
		end
		-- El tramo termina con su meta de habilidad.
		local fin = D.TRAMOS[n][2]
		if ultimo and (ultimoHasta or 0) ~= fin then ultimo.goals[#ultimo.goals + 1] = Ofi.MetaHabilidad(ctx, fin) end
		for _, g in ipairs(ctx.crafts[n] or {}) do if g.item then hechos[g.item] = true end end
	end
	if not hayRango1 and #ctx.steps > 0 then
		-- Sin rango 1 en las piezas: el paso de aprender va primero igual.
		local s = Ofi.PasoRango(ctx, 1, nil, 1)
		table.remove(ctx.steps)
		table.insert(ctx.steps, 1, s)
	end
	-- 1.5.7 (oficios, C4): «Es hora de elegir» tu especialización, en su lugar (Herrería 200,
	-- Peletería 225, Ingeniería 200); con una ya elegida, no sale.
	if #ctx.steps > 0 and Ofi.PasoEspecialidad then
		ctx.ceder()
		local ok, e = pcall(Ofi.PasoEspecialidad, ctx)
		if not ok and N.AnotarError then N.AnotarError("Oficios: especialidad: " .. tostring(e)) end
	end
	return #ctx.steps > 0
end

---------------------------------------------------------------------------
-- 1.5.5 (PL4): cuánto te falta de la guía, en segundos, desde tu habilidad (antes:
-- los pasos que faltaban por tu ritmo en la guía de nivel; «≈ 3 min» para 75 puntos
-- de Cocina con 76 peces por juntar):
--   subir       cada receta las veces que aún te faltan (C.Veces) por lo que tarda una
--   materiales  lo que te falta de cada material por lo que tarda conseguir uno según de
--               dónde sale (una vuelta por comerciante, una a la subasta, pescar, juntar
--               nodos o matar), lo que ya tienes descontado
--   viajes      los rangos que aún no aprendes (el instructor, el libro o la misión)
-- -> segundos, { subir, materiales, viajes }
---------------------------------------------------------------------------
C.SEG_RECETA = 4       -- una receta (lanzarla y seguir)
C.SEG_VENDEDOR = 180   -- una vuelta a un comerciante
C.SEG_SUBASTA = 240    -- una vuelta a la subasta (todo lo que se compra ahí)
C.SEG_PESCA = 20       -- un lance de pesca, con lo que se escapa
C.SEG_PELEA = 30       -- matar una criatura y abrir su botín
C.SEG_TELA = 60        -- una tela de humanoides
C.SEG_CUERO = 40       -- un cuero (matar y desollar)
C.SEG_BOTIN = 120      -- uno de lo que Alfa no sabe de dónde sale
C.SEG_TOPE = 1800      -- uno, como mucho (lo rarísimo se dice aparte)
C.SEG_FUNDIR = 3       -- fundir una barra
C.SEG_RANGO = 300      -- ir a aprender un rango
C.SEG_MISION = 1800    -- un rango que se aprende con una misión

-- Lo que tarda conseguir uno de un material juntándolo (sin comprarlo). -> segundos
function C.SegUnidad(ctx, id, hondo)
	local Dt = ctx.Dt
	local mejor
	local function poner(s) if type(s) == "number" and s > 0 and (not mejor or s < mejor) then mejor = s end end
	-- una barra: su mineral (o sus dos barras) y fundirla
	hondo = hondo or 0
	if hondo < 2 then
		local rinde = D.RINDE[id] or 1
		if D.FUNDIR[id] and not D.ALEACION[id] then poner(C.SegUnidad(ctx, D.FUNDIR[id], hondo + 1) / rinde + C.SEG_FUNDIR) end
		local al = D.ALEACION[id]
		if al then poner((C.SegUnidad(ctx, al[1], hondo + 1) + C.SegUnidad(ctx, al[2], hondo + 1)) / rinde + C.SEG_FUNDIR) end
	end
	local pe = ctx.pescaDe and ctx.pescaDe[id]
	if pe then
		local pct
		for _, z in ipairs(pe.zonas) do
			if pe.mi > 0 and (z.nivel or pe.minimo or 0) <= pe.mi then pct = max(pct or 0, z.pct) end
		end
		-- (sin la Pesca que pide: lo que tardarías cuando la tengas)
		if not pct and pe.zonas[1] then pct = pe.zonas[1].pct end
		if pct and pct > 0 then poner(C.SEG_PESCA * 100 / pct) end
	end
	local Cs = M.Conseguir
	if Cs and Cs.SegPorObjeto then
		local ok, s = pcall(Cs.SegPorObjeto, id)
		if ok then poner(s) end
	end
	local f = Dt and Dt.FuentesDe and select(2, pcall(Dt.FuentesDe, id))
	if type(f) == "table" then
		local pc = 0
		for _, x in ipairs(f.pnj or {}) do
			local ok, info = pcall(Dt.Info, x.id)
			if ok and type(info) == "table" and (info.rango or 0) == 0 then pc = max(pc, tonumber(x.pct) or 0) end
		end
		if pc > 0 then poner(C.SEG_PELEA * 100 / pc) end
	end
	if D.TELA[id] then poner(C.SEG_TELA) end
	if D.ES_CUERO[id] then poner(C.SEG_CUERO) end
	return min(mejor or C.SEG_BOTIN, C.SEG_TOPE)
end

-- 1.8.4 (1): lo que SegUnidad va a preguntar de un material (lo vivo por zona de su tipo de nodo), antes y por pedazos:
-- dentro de SegUnidad va con pcall y no puede ceder. Sigue la misma cuenta (barras: su mineral).
function C.CalentarUnidad(ctx, id, hondo)
	hondo = hondo or 0
	if hondo < 2 then
		if D.FUNDIR[id] and not D.ALEACION[id] then C.CalentarUnidad(ctx, D.FUNDIR[id], hondo + 1) end
		local al = D.ALEACION[id]
		if al then C.CalentarUnidad(ctx, al[1], hondo + 1) C.CalentarUnidad(ctx, al[2], hondo + 1) end
	end
	local Cs = M.Conseguir
	if Cs and Cs.CalentarRitmo and ctx.ceder then Cs.CalentarRitmo(id, ctx.ceder) end
end

function C.Tiempo(ctx)
	local Ofi = Of()
	local subir, mats, viajes = 0, 0, 0
	local k0 = ctx.rank or 0
	local falta, orden = {}, {}
	for _, p in ipairs(ctx.piezas or {}) do
		if p.tipo == "craft" and p.hasta and p.hasta > k0 then
			local k = max(p.desde or 1, k0)
			local start, primera, v0 = p.desde or 1, nil, nil
			for _, g in ipairs(p.crafts or {}) do
				if g.untilSkill then
					local v = C.Veces(g, start, k)
					subir = subir + v * C.SEG_RECETA
					if not primera then primera, v0 = v, C.Veces(g, start, start) end
					start = max(start, g.untilSkill)
				end
			end
			local parte = (v0 and v0 > 0) and min(1, (primera or 0) / v0) or 1
			for _, g in ipairs(p.crafts or {}) do
				if not g.untilSkill and g.count then subir = subir + g.count * parte * C.SEG_RECETA end
			end
			local d, op = demandaPieza(ctx, p, k)
			for _, id in ipairs(op) do
				if not falta[id] then orden[#orden + 1] = id end
				falta[id] = (falta[id] or 0) + d[id]
			end
		end
	end
	local vendedores, subasta = {}, false
	for _, id in ipairs(orden) do
		ctx.ceder()
		local n = max(0, ceil(falta[id] - 0.001) - Ofi.Aqui(id) - (Ofi.Otros(id)))
		if n > 0 then
			local compra = ctx.compras[id]
			if compra then
				local quien = compra.npc or id
				if not vendedores[quien] then vendedores[quien] = true mats = mats + C.SEG_VENDEDOR end
			else
				C.CalentarUnidad(ctx, id)
				local juntar = n * C.SegUnidad(ctx, id)
				if Ofi.Precio(id) and juntar > C.SEG_SUBASTA then
					-- (en la subasta tarda menos: una sola vuelta para todo lo de ahí)
					if not subasta then subasta = true mats = mats + C.SEG_SUBASTA end
				else
					mats = mats + juntar
				end
			end
		end
	end
	for r = 2, #D.RANGOS do
		if (ctx.max or 0) < D.RANGOS[r].tope then
			local tren = ctx.trenes and ctx.trenes[r]
			viajes = viajes + ((tren and tren.mision) and C.SEG_MISION or C.SEG_RANGO)
		end
	end
	return subir + mats + viajes, { subir = subir, materiales = mats, viajes = viajes }
end
