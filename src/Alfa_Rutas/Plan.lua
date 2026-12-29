-- Alfa - Rutas: el planificador. Elige las misiones de cada tramo, las
-- ordena por el camino más corto (Optimo.lua, 1.7.0) y las convierte en pasos
-- de guía. toxic3000 / La Jauría. GPL-3.0.
--
--   Plan.De(ruta) -> plan | nil          -- el plan guardado de este personaje, si sigue al día
--   Plan.Armar(ruta, fn(plan | nil, motivo), alAvanzar?)
--   Plan.Compilar(ruta, plan, fn(def | nil, motivo))   -- la guía del motor de toda la ruta
--   Plan.Alternativas(ruta, uid, fn(lista))             -- otras misiones para un tramo
--   Plan.PasosDe(partes, desde, costo) -> pasos         -- paradas en el orden más corto
--   Plan.Abandonar(ids) -> cuántas
--
-- plan = { firma, fecha, desde, hasta, xp, oro, misiones, posicion,
--          tramos = { [uid] = { rama, quests = { id... }, item?, zona?, fuente?, xp, oro, desde, hasta, notas = {...} } } }

local ADDON, M = ...
local L, N = M.L, M.N
local I, T = M.Indice, M.Tareas
local P = {}
M.Plan = P

local type, ipairs, pairs, tonumber, tostring = type, ipairs, pairs, tonumber, tostring
local floor, max, min, format, concat = math.floor, math.max, math.min, string.format, table.concat

local function CX() return M.BD end
local function CP() return N.Cliente end

local function ajuste(clave) return N.Get(M.ID, clave) end

local function conjunto(lista)
	local s = {}
	for _, v in ipairs(lista or {}) do s[v] = true end
	return s
end

-- nivel decimal + xp -> nivel decimal (con la tabla de niveles de Alfa, M.XP).
local function sumarXP(nivel, xp)
	local X = M.XP
	local tope = X.Max()
	if xp <= 0 then return nivel end
	local l = floor(nivel)
	if l >= tope then return tope end
	local need = M.num(X.Nivel(l), 0)
	local actual = (nivel - l) * need + xp
	while l < tope and need > 0 and actual >= need do
		actual = actual - need
		l = l + 1
		need = M.num(X.Nivel(l), 0)
	end
	if l >= tope then return tope end
	return l + (need > 0 and actual / need or 0)
end
P.SumarXP = sumarXP

local function titulo(qid)
	local C, Cp = CX(), CP()
	local t = Cp and Cp.TituloMision and Cp.TituloMision(qid)
	if t then return t end
	local q = C and C.Mision(qid)
	return q and q.title or M.TituloMision(qid) -- (1.5.0: nunca su número: «Una misión» mientras llega)
end
P.Titulo = titulo


---------------------------------------------------------------------------
-- Elegir misiones
---------------------------------------------------------------------------

-- nivel: el nivel que se va ganando en el plan (para medir la XP y la
-- dificultad); real: el de ahora, el único que decide si una misión se
-- puede tomar (la regla de la ruta: nada que no se pueda tomar ya).
local function contexto()
	local p = I.Jugador()
	local pos = M.Aqui()
	return { p = p, nivel = I.NivelDecimal(p), real = p.level, pos = pos, ancla = pos, usadas = {}, puntos = {}, xp = 0, oro = 0 }
end

-- La XP del plan se cuenta a la baja: si el juego da menos, el plan no se
-- adelanta al nivel de verdad.
local PRUDENCIA = 0.9

local function puntosDe(ctx, e)
	local pts = ctx.puntos[e.id]
	if pts == nil then
		local dador, fin = I.Puntos(e, ctx.ancla, ctx.p)
		pts = (fin and (dador or I.EnRegistro(e.id))) and { dador = dador, fin = fin } or false
		ctx.puntos[e.id] = pts
	end
	return pts or nil
end

local function valor(e, modo, nivel, pedir)
	if modo == "oro" then return I.Oro(e, pedir) end
	return I.XPPara(e, nivel)
end

-- Las mejores candidatas para el siguiente lugar del tramo, mejor primero.
-- -> { { e, s, dador, fin, obj, grupo, tiempo, valor }, ... }
-- 1.9.9 (8): con el peligro que elegiste (Pt.Modo). Tranquilo: ni élite, ni grupo, ni más de un nivel arriba, ni tierra del otro bando;
-- lo disputado vale la mitad. Arriesgado: las de más nivel valen más y las de grupo entran.
local function buscar(ctx, modo, quitar, idx, ceder, cuantas, peligro)
	local Pt = M.ParaTi
	local nivel = ctx.nivel
	local margen = M.num(ajuste("margen"), 2)
	local calma = peligro == "tranquilo"
	if calma then margen = min(margen, Pt.TECHO.tranquilo) end
	local techo = floor(nivel) + margen
	local function ajena(p) return calma and p and p.map and Pt.Ajena(Pt.Bando(p.map), ctx.p.faction) end
	local piso = modo == "oro" and 1 or floor(nivel) - 9
	local pre = {}
	for i, e in ipairs(idx.lista) do
		local vale = e.lvl <= techo and e.lvl >= piso and not quitar[e.id]
		if vale and I.Disponible(e, ctx.usadas, ctx.real) then
			local pts = puntosDe(ctx, e)
			if pts and not ajena(pts.dador) and not ajena(pts.fin) then
				local d = pts.dador or ctx.pos
				local t = I.Viaje(ctx.pos, d) + I.Viaje(d, pts.fin) + M.Rinde.Segundos(e.nobj)
				local v = valor(e, modo, nivel, false)
				if calma and d and Pt.Bando(d.map) == "disputada" then v = v * Pt.DISPUTADA end
				if v > 0 then pre[#pre + 1] = { e = e, s = v / (t + 30), dador = pts.dador, fin = pts.fin } end
			end
		end
		if vale or i % 30 == 0 then ceder() end -- (1.7.0: después de cada una que se estudia, no de 30 en 30)
	end
	table.sort(pre, function(a, b) return a.s > b.s end)
	local evitar = ajuste("evitarGrupo") ~= false
	local out = {}
	for k = 1, min((cuantas or 10) * (calma and 2 or 1), #pre) do -- (tranquilo quita más: mira más)
		local c = pre[k]
		local d = c.dador or ctx.pos
		local obj, grupo, dentro, sinCargar = I.Objetivo(c.e, d, ceder)
		if not dentro and not sinCargar and not (calma and (grupo or ajena(obj))) then
			local tiempo = I.Viaje(ctx.pos, d) + I.Viaje(d, obj or d) + I.Viaje(obj or d, c.fin) + I.Esfuerzo(c.e)
			local v = valor(c.e, modo, nivel, true)
			local s = v / (tiempo + 30)
			if c.e.lvl > nivel + 1 then s = s * (peligro == "arriesgado" and Pt.RETO or 0.8) end
			if calma and obj and Pt.Bando(obj.map) == "disputada" then s = s * Pt.DISPUTADA end
			if grupo and evitar and peligro ~= "arriesgado" then s = s * 0.15 end
			if I.EnRegistro(c.e.id) then s = s * 1.3 end
			out[#out + 1] = { e = c.e, s = s, dador = c.dador, fin = c.fin, obj = obj, grupo = grupo, tiempo = tiempo, valor = v }
		end
		ceder()
	end
	table.sort(out, function(a, b) return a.s > b.s end)
	return out
end

-- -> lista, ¿no había nada tranquilo? (entonces, lo menos difícil: sin grupo si se puede, y lo de menos nivel)
local function candidatas(ctx, modo, quitar, idx, ceder, cuantas)
	local peligro = M.ParaTi.Modo()
	local out = buscar(ctx, modo, quitar, idx, ceder, cuantas, peligro)
	if #out > 0 or peligro ~= "tranquilo" then return out, false end
	out = buscar(ctx, modo, quitar, idx, ceder, cuantas)
	local function malo(c) return (c.grupo and 10 or 0) + max(0, c.e.lvl - floor(ctx.nivel)) end
	table.sort(out, function(a, b)
		local ma, mb = malo(a), malo(b)
		if ma ~= mb then return ma < mb end
		return a.s > b.s
	end)
	return out, #out > 0
end

local function tomar(ctx, pt, e, fin)
	pt.quests[#pt.quests + 1] = e.id
	ctx.usadas[e.id] = true
	local ganada = I.XPPara(e, ctx.nivel)
	ctx.xp = ctx.xp + ganada
	ctx.oro = ctx.oro + I.Oro(e, false)
	ctx.nivel = sumarXP(ctx.nivel, floor(ganada * PRUDENCIA))
	if fin then ctx.pos = fin end
end

local function elegirMisiones(ctx, tramo, pt, modo, idx, ceder)
	local quitar = conjunto(tramo.quitar)
	for _, qid in ipairs(tramo.fijas or {}) do
		local e = idx.porId[qid]
		if e and not quitar[qid] and #pt.quests < tramo.cantidad and not ctx.usadas[qid] and not I.Hecha(qid) then
			if I.Disponible(e, ctx.usadas, ctx.real) then
				local pts = puntosDe(ctx, e)
				tomar(ctx, pt, e, pts and pts.fin)
			else
				local _, motivo, info = M.Disp.Estado(qid, { usadas = ctx.usadas, nivel = ctx.real })
				pt.notas[#pt.notas + 1] = format(L["%s no entra todavía: %s."], M.Citar(titulo(qid)), M.Disp.Texto(motivo, info))
			end
		end
	end
	while #pt.quests < tramo.cantidad do
		local lista, peor = candidatas(ctx, modo, quitar, idx, ceder, 10)
		local mejor = lista[1]
		if not mejor then break end
		pt.peor = pt.peor or peor or nil
		tomar(ctx, pt, mejor.e, mejor.fin)
		ceder()
	end
	if pt.peor then pt.notas[#pt.notas + 1] = L["No alcanzó lo tranquilo de tu nivel: puse también lo menos peligroso."] end -- (1.9.9, 8)
	if #pt.quests < tramo.cantidad then
		pt.notas[#pt.notas + 1] = M.Plural(#pt.quests, L["Solo encontré %d misión que te sirva ahora."], L["Solo encontré %d misiones que te sirvan ahora."])
	end
end

-- Lo que falta para llegar a un nivel: las mejores misiones de XP que ya se
-- pueden tomar, antes de lo que pide ese nivel. -> cuántas agregó
local function subirHasta(ctx, objetivo, pt, idx, ceder)
	pt.antes = pt.antes or {}
	local n = 0
	while ctx.nivel < objetivo and #pt.antes < 30 do
		local mejor = candidatas(ctx, "xp", {}, idx, ceder, 8)[1]
		if not mejor then break end
		pt.antes[#pt.antes + 1] = mejor.e.id
		ctx.usadas[mejor.e.id] = true
		local ganada = I.XPPara(mejor.e, ctx.nivel)
		ctx.xp = ctx.xp + ganada
		ctx.nivel = sumarXP(ctx.nivel, floor(ganada * PRUDENCIA))
		if mejor.fin then ctx.pos = mejor.fin end
		n = n + 1
		ceder()
	end
	pt.nivel = max(M.num(pt.nivel, 0), objetivo)
	if ctx.nivel < objetivo then
		pt.notas[#pt.notas + 1] = format(L["Te faltan niveles para llegar a %d: la guía te lo marca y sigues subiendo con tu ruta."], objetivo)
	end
	return n
end
P.SubirHasta = subirHasta

-- Misiones de clase: la cadena más corta que termina en una recompensa
-- (el "objeto único"), con sus misiones previas en orden.
local function elegirClase(ctx, tramo, pt, idx, ceder)
	local C = CX()
	local quitar = conjunto(tramo.quitar)
	local margen = M.num(ajuste("margen"), 2)
	local function agregar(qid)
		local e = idx.porId[qid]
		if e then
			local pts = puntosDe(ctx, e)
			tomar(ctx, pt, e, pts and pts.fin)
		else
			pt.quests[#pt.quests + 1] = qid
			ctx.usadas[qid] = true
		end
	end
	for _, qid in ipairs(tramo.fijas or {}) do
		if not quitar[qid] and not ctx.usadas[qid] and not I.Hecha(qid) and #pt.quests < tramo.cantidad then agregar(qid) end
	end
	local premios = {}
	local vueltas = 0
	while #pt.quests < tramo.cantidad and vueltas < 6 do
		vueltas = vueltas + 1
		local mejor
		for _, e in ipairs(idx.lista) do
			if e.clase and not quitar[e.id] and not ctx.usadas[e.id] and not I.Hecha(e.id) and e.lvl <= floor(ctx.nivel) + margen + 3 then
				-- Lo que pide: sus previas en orden y el nivel más alto de la
				-- cadena (Disponible.lua). Una de otra facción, raza o clase,
				-- o cerrada por otra, no entra.
				local des = M.Disp.Desbloquear(e.id)
				local faltan = {}
				for _, q in ipairs(des.cadena) do
					if not ctx.usadas[q] and not I.Hecha(q) then faltan[#faltan + 1] = q end
				end
				local necesita = M.num(des.nivel, 1)
				if not des.motivo and not des.linea and #faltan > 0 and necesita <= ctx.real + 3 then
					local premio = (#(e.rew or {}) + #(e.cho or {})) > 0 and 3 or 1
					local s = premio / #faltan / (1 + max(0, e.lvl - ctx.nivel)) / (1 + max(0, necesita - ctx.real))
					if not mejor or s > mejor.s then mejor = { s = s, faltan = faltan, e = e, nivel = necesita } end
				end
				ceder()
			end
		end
		if not mejor then break end
		-- Si la cadena pide más nivel del que tienes, antes van misiones de XP
		-- y un paso que espera ese nivel.
		if mejor.nivel > ctx.real then subirHasta(ctx, mejor.nivel, pt, idx, ceder) end
		for _, qid in ipairs(mejor.faltan) do
			if not ctx.usadas[qid] then agregar(qid) end
		end
		-- La misión de clase dice lo que se agregó antes (sus previas, el nivel).
		pt.antesDe = pt.antesDe or {}
		pt.antesDe[mejor.e.id] = M.Disp.TextoAntes(mejor.faltan, mejor.nivel > ctx.real and mejor.nivel or nil)
		for _, id in ipairs(mejor.e.rew or {}) do premios[#premios + 1] = id end
		for _, id in ipairs(mejor.e.cho or {}) do premios[#premios + 1] = id end
	end
	if #premios > 0 then pt.premios = premios end
	if #pt.quests == 0 then
		local proximo
		for _, e in ipairs(idx.lista) do
			if e.clase and not I.Hecha(e.id) and (e.min or 1) > floor(ctx.nivel) then
				proximo = proximo and min(proximo, e.min) or e.min
			end
		end
		if proximo then
			pt.notas[#pt.notas + 1] = format(L["Aún no hay misiones de clase para ti: la próxima abre a nivel %d."], proximo)
		else
			pt.notas[#pt.notas + 1] = L["No encontré misiones de clase para ti ahora."]
		end
	end
	-- Para seguir midiendo el camino: donde se entrega la última.
	local ultima = pt.quests[#pt.quests]
	if ultima and C then
		local q = C.Mision(ultima)
		local fin = q and I.FinDe(q["end"], ctx.pos, ctx.p)
		if fin then ctx.pos = fin end
	end
end

-- 1.5.0: de dónde sale un objeto, de los datos de Alfa: quién lo suelta, quién
-- lo vende (de tu lado), en qué cofre o veta, o qué misión lo da. Cada fila:
-- { tipo, label, detail, chance, available, why, whyText, punto }; la mejor
-- primero (la que puedes ya, con lugar; luego lo seguro; luego lo más probable).
local function fuentesObjeto(item)
	local BD = M.BD
	local rec = BD.Objeto(item, true)
	local p = I.Jugador()
	local desde = M.Aqui()
	local out = {}
	local function conLugar(f, lugares)
		local s, t = BD.Cerca(lugares or {}, desde)
		if s then f.punto, f.travel = s, t end
		f.detail = s and M.Zona(s.map) or nil
		return f
	end
	for _, src in ipairs(rec and rec.sources or {}) do
		local f
		if src.type == "drop" then
			local n = BD.Pnj(src.npc)
			if n and not n.instance then
				f = conLugar({ tipo = "drop", label = format(L["Lo suelta %s"], n.name or format(L["PNJ %d"], src.npc)),
					chance = src.chance, available = true }, n.spawns)
				if n.level and n.level > (p.level or 1) + 3 then
					f.available, f.why, f.whyText = false, "level", format(L["Nivel %d"], n.level - 3)
				end
			end
		elseif src.type == "vendor" then
			local n = BD.Pnj(src.npc)
			if n and BD.LadoBien(n.faction, p) then
				f = conLugar({ tipo = "vendor", label = format(L["Lo vende %s"], n.name or format(L["PNJ %d"], src.npc)),
					chance = 100, available = true }, n.spawns)
			end
		elseif src.type == "object" then
			local o = BD.ObjetoMundo(src.object)
			if o and not o.instance then
				f = conLugar({ tipo = "object", label = o.name or M.NombreObjeto(item), chance = src.chance, available = true }, o.spawns)
			end
		end
		if f then out[#out + 1] = f end
	end
	-- Las misiones que lo dan (del catálogo, si ya está cargado).
	local D = rawget(_G, "AlfaDatos")
	local fd = D and D.ObjetosListos and D.ObjetosListos() and D.FuentesDe and D.FuentesDe(item)
	for _, qid in ipairs(fd and fd.mision or {}) do
		local q = BD.Mision(qid)
		if q and not I.Hecha(qid) and BD.LadoBien(q.faction, p) then
			local f = { tipo = "quest", label = M.TituloMision(qid), chance = 100, available = true }
			local dador = I.FinDe(q.start, desde, p)
			if dador then f.punto, f.travel, f.detail = dador, M.LineaRecta(desde, dador), M.Zona(dador.map) end
			if (q.minLevel or 1) > (p.level or 1) then f.available, f.why, f.whyText = false, "level", format(L["Nivel %d"], q.minLevel) end
			out[#out + 1] = f
		end
	end
	table.sort(out, function(a, b)
		if a.available ~= b.available then return a.available end
		if (a.punto ~= nil) ~= (b.punto ~= nil) then return a.punto ~= nil end
		if (a.chance or 0) ~= (b.chance or 0) then return (a.chance or 0) > (b.chance or 0) end
		return (a.travel or 1e9) < (b.travel or 1e9)
	end)
	return out
end
P.FuentesObjeto = fuentesObjeto

-- "Lo suelta Edwin VanCleef · Las Minas de la Muerte": de dónde sale, en una línea.
local function textoFuente(item)
	local fila = fuentesObjeto(item)[1]
	if not fila then return nil end
	if fila.detail and fila.label then return fila.label .. " \194\183 " .. fila.detail end
	return fila.label or fila.detail
end
P.TextoFuente = textoFuente

-- La mejor forma de conseguirlo (la primera a tu alcance con lugar).
local function mejorFuente(item) return fuentesObjeto(item)[1] end
P.MejorFuente = mejorFuente

local function armarPlan(ruta, idx, ceder)
	local ctx = contexto()
	local plan = { peligro = M.ParaTi.Modo(), firma = M.Firma(ruta), fecha = time and time() or 0, desde = ctx.nivel, tramos = {}, xp = 0, oro = 0,
		misiones = 0, posicion = ctx.pos ~= nil }
	for i, t in ipairs(ruta.tramos) do
		local pt = { rama = t.rama, quests = {}, notas = {}, desde = ctx.nivel }
		local xp0, oro0 = ctx.xp, ctx.oro
		if t.rama == "xp" or t.rama == "oro" then
			elegirMisiones(ctx, t, pt, t.rama, idx, ceder)
		elseif t.rama == "clase" then
			elegirClase(ctx, t, pt, idx, ceder)
		elseif t.rama == "prof" then
			pt.item = t.item or I.MaterialSugerido()
			local lugar = pt.item and I.Recoleccion(pt.item, ctx.pos)
			if lugar then
				pt.zona = lugar.map
				ctx.pos = lugar
			else
				pt.notas[#pt.notas + 1] = L["No sé dónde se junta este material."]
			end
			if pt.item then ctx.oro = ctx.oro + I.Venta(pt.item) * t.cantidad end
		elseif t.rama == "objeto" then
			pt.item = t.item
			if t.item then
				pt.fuente = textoFuente(t.item)
				-- La mejor forma de conseguirlo que ya está a tu alcance; si
				-- ninguna lo está, lo que falta (el nivel: misiones de XP antes).
				local fila = mejorFuente(t.item)
				if fila and not fila.available then
					local necesita = fila.why == "level" and tonumber(tostring(fila.whyText or ""):match("(%d+)"))
					if necesita and necesita > ctx.real then
						subirHasta(ctx, necesita, pt, idx, ceder)
					elseif fila.whyText then
						pt.notas[#pt.notas + 1] = format(L["Todavía no puedes conseguirlo: %s."], fila.whyText)
					end
				elseif not fila then
					pt.notas[#pt.notas + 1] = L["No sé de dónde sale este objeto."]
				end
			else
				pt.notas[#pt.notas + 1] = L["Elige el objeto en la Enciclopedia."]
			end
		end
		pt.xp, pt.oro, pt.hasta = ctx.xp - xp0, ctx.oro - oro0, ctx.nivel
		plan.misiones = plan.misiones + #pt.quests
		plan.tramos[t.uid] = pt
		T.Avance("plan:" .. ruta.id, i / max(1, #ruta.tramos))
		ceder()
	end
	plan.hasta, plan.xp, plan.oro = ctx.nivel, ctx.xp, ctx.oro
	return plan
end

function P.De(ruta)
	if not ruta then return nil end
	local plan = M.Personaje().planes[ruta.id]
	if type(plan) == "table" and plan.firma == M.Firma(ruta) and type(plan.tramos) == "table" then return plan end
	return nil
end

-- Lo que vale la pena guardar (los planes van a las variables guardadas).
local function guardar(ruta, plan)
	M.Personaje().planes[ruta.id] = plan
end

-- Quien espera el plan de cada ruta: si se pide otra vez mientras se arma
-- (la página y "Agregar a mi ruta" a la vez), la tarea vuelve a empezar con
-- la ruta al día y al terminar avisa a todos, no solo al último.
local esperas = {} -- rutaId -> { fn, ... }

local function avisarPlan(rutaId, plan, motivo)
	local lista = esperas[rutaId] or {}
	esperas[rutaId] = nil
	for _, fn in ipairs(lista) do
		local ok, err = pcall(fn, plan, motivo)
		if not ok then N.Error(err) end
	end
end

function P.Armar(ruta, alTerminar, alAvanzar)
	if not ruta then return alTerminar(nil, "noruta") end
	local id = ruta.id
	esperas[id] = esperas[id] or {}
	esperas[id][#esperas[id] + 1] = alTerminar
	I.Pedir(function(idx, motivo)
		if not idx then return avisarPlan(id, nil, motivo) end
		T.Lanzar("plan:" .. id, function(ceder) return armarPlan(ruta, idx, ceder) end, function(plan, err)
			if plan and M.Ruta(id) then guardar(ruta, plan) end
			avisarPlan(id, plan, err and "error" or nil)
		end, alAvanzar)
	end, alAvanzar)
end

-- Otras misiones que caben en un tramo (para cambiar una a mano): las de su
-- rama, desde donde estás, sin las que la ruta ya usa.
function P.Alternativas(ruta, uid, alTerminar)
	local tramo
	for _, t in ipairs(ruta and ruta.tramos or {}) do if t.uid == uid then tramo = t end end
	if not tramo then return alTerminar({}) end
	local plan = P.De(ruta)
	I.Pedir(function(idx)
		if not idx then return alTerminar({}) end
		T.Lanzar("alternativas", function(ceder)
			local ctx = contexto()
			if plan then
				for _, pt in pairs(plan.tramos) do
					for _, q in ipairs(pt.quests or {}) do ctx.usadas[q] = true end
				end
				local pt = plan.tramos[uid]
				if pt and pt.desde then ctx.nivel = max(ctx.nivel, pt.desde) end
			end
			local quitar = conjunto(tramo.quitar)
			if tramo.rama == "clase" then
				local out = {}
				for _, e in ipairs(idx.lista) do
					if e.clase and not ctx.usadas[e.id] and not quitar[e.id] and I.Disponible(e, ctx.usadas, ctx.real) then
						out[#out + 1] = { e = e, valor = I.XPPara(e, ctx.nivel) }
					end
				end
				table.sort(out, function(a, b) return a.e.lvl < b.e.lvl end)
				return out
			end
			return candidatas(ctx, tramo.rama == "oro" and "oro" or "xp", quitar, idx, ceder, 12)
		end, function(lista) alTerminar(lista or {}) end)
	end)
end

---------------------------------------------------------------------------
-- De misiones a pasos de guía
---------------------------------------------------------------------------

-- Hasta cuántas paradas finas (tomar, hacer y entregar por separado) de una vez; con más, una parada por
-- misión entera. 1.7.0: 48 (eran 15): con el orden de Optimo.lua, por separado siempre sale más corto.
local MAX_PARADAS = 48

-- La guarda de una entrega: la meta "complete" de su misión. Se cumple sola
-- cuando la misión queda lista; mientras no, es la meta de ahora del paso y la
-- flecha va a lo que falta, nunca al PNJ de la entrega: así pasa al mirar el
-- paso antes de tiempo (Siguiente, la lista de pasos), al omitir o marcar a
-- mano el paso de los objetivos y con un plan viejo que se quedó atrás.
-- 1.7.0: sin lugar fijo, lo busca el motor: el primer objetivo sin terminar (antes, siempre el primero, aunque ya
-- lo llevaras hecho). Solo lo lleva lo que los datos no ubican: la entrada de una mazmorra y los sucesos.
local function guarda(pm)
	local g = { t = "complete", quest = pm.q.id, title = pm.q.title }
	local o = pm.objetivo
	local fijo = pm.mazmorra
	for _, x in ipairs(pm.objetivos or {}) do if x.map then fijo = fijo or x.t == "complete" break end end
	if fijo and o and o.map and o.x and o.y then g.map, g.x, g.y, g.f = o.map, o.x, o.y, o.f end
	return g
end
P.Guarda = guarda

local function claveNpc(g)
	if g.npc then return "n" .. g.npc end
	if g.object then return "o" .. g.object end
	return nil
end

-- costo(a, b) -> segundos: el camino entre dos puntos (por omisión, en
-- línea recta; Cerrar.lua le da uno con vuelos y la piedra de hogar).
-- 1.7.0 (R1): el que menos tarda de verdad, mezclando tomar, hacer y entregar (Optimo.lua). op: { ceder, cupo }.
local function ordenar(paradas, desde, costo, op) return M.Optimo.Ordenar(paradas, desde, costo or I.Viaje, op) end
P.Ordenar = ordenar

-- partes: { { q, aceptar?, objetivos, entregar, dador, objetivo, fin, listo? } } (o paso: una parada suelta, tal cual)
-- -> pasos, punto final. finas: una parada por aceptar, hacer y entregar
-- (se aceptan juntas las de un mismo PNJ y se entregan juntas); si son
-- muchas, una parada por misión entera.
-- (con los caminos medidos, los minutos y el mejor sitio para cada cosa: Cr.EnOrden, Cerrar.lua)

-- U50 (1.5.0): por qué va ahí cada paso del plan, en una línea.
function P.PorQue(paso, k)
	local a, t, o = 0, 0, 0
	for _, g in ipairs(paso.goals or {}) do
		if g.t == "accept" then a = a + 1 elseif g.t == "turnin" then t = t + 1 elseif g.t ~= "note" then o = o + 1 end
	end
	if t > 1 and a == 0 then return M.Plural(t, L["Junto por PNJ: entregas %d aquí."], L["Junto por PNJ: entregas %d aquí."]) end
	if a > 1 and t == 0 then return M.Plural(a, L["Junto por PNJ: tomas %d aquí."], L["Junto por PNJ: tomas %d aquí."]) end
	if a + t > 1 then return format(L["Junto por PNJ: entregas %d y tomas %d aquí."], t, a) end
	if k == 1 then return L["Por aquí empieza el camino más corto."] end
	if o > 0 and a + t == 0 then return L["Sus objetivos te quedan de camino a la entrega."] end
	return L["Sigue en el orden más corto desde la anterior."]
end

-- Lo que falta hacer de una misión, junto por lugar: { { metas, p }, ... }. 1.7.0 (R1): con objetivos en dos
-- lados, cada lado es una parada (antes toda la misión era una, en el primero); lo que ya llevas hecho no sale.
-- Si de nada se sabe el lugar, no hay parada: lo dice su entrega («Completa...»), y la flecha va a donde lo marque el juego.
local JUNTO = 120 -- yardas: objetivos así de cerca se hacen en la misma parada
local function porHacer(pm)
	if pm.hacer then return pm.hacer end
	local l = {}
	if not pm.listo then
		local Cp = CP()
		local lleva = I.EnRegistro(pm.q.id) and Cp and Cp.ObjetivosMision and Cp.ObjetivosMision(pm.q.id) or nil
		local sueltas = {}
		local function meter(todas)
			for _, g in ipairs(pm.objetivos) do
				local o = lleva and lleva[g.oi or 0]
				if todas or not (o and o.finished) then
					local en
					if g.map and g.x and g.y then
						for _, h in ipairs(l) do if (M.YardasMapa(h.p, g) or 1e9) <= JUNTO then en = h break end end
						if not en then
							en = { metas = {}, p = { map = g.map, x = g.x, y = g.y, f = g.f } }
							l[#l + 1] = en
						end
					end
					local metas = en and en.metas or sueltas
					metas[#metas + 1] = g
				end
			end
		end
		meter()
		if #l + #sueltas == 0 then meter(true) end -- (todo hecho y el juego aún no la da por lista)
		for _, g in ipairs(l[1] and sueltas or {}) do l[1].metas[#l[1].metas + 1] = g end -- (sin lugar: con las del primero)
	end
	pm.hacer = l
	return l
end

-- Las paradas de unas misiones: una por tomar (A), una por cada lugar donde se hace algo (O) y una por entregar
-- (T); si son muchas, una por misión entera (Q).
local function paradasDe(partes, maxFinas)
	local paradas, porQuest = {}, {}
	local finas = 0
	for _, pm in ipairs(partes) do
		finas = finas + (pm.aceptar and not I.EnRegistro(pm.q.id) and 1 or 0) + #porHacer(pm) + 1
	end
	finas = finas <= (maxFinas or MAX_PARADAS) -- 1.3.9: Cerrar pide más (las entregas al final de cada zona)
	for _, pm in ipairs(partes) do
		local enLog = I.EnRegistro(pm.q.id)
		local hacer = porHacer(pm)
		if finas then
			local a, antes = nil, {}
			if pm.aceptar and not enLog then
				local pt = pm.dador or pm.objetivo or pm.fin
				paradas[#paradas + 1] = { tipo = "A", pm = pm, inP = pt, outP = pt, deps = {}, ocupa = 1 }
				a = #paradas
				antes[1] = a
			end
			for k, h in ipairs(hacer) do
				paradas[#paradas + 1] = { tipo = "O", pm = pm, inP = h.p, outP = h.p, deps = a and { a } or {}, metas = h.metas }
				antes[k] = #paradas
			end
			-- guarda: la entrega lleva antes "Completa la misión" (Plan.Guarda).
			-- pm.sinEntregar (R3): se entrega lejos: aquí se hace y la entrega se ofrece aparte (Hacer.lua).
			if not pm.sinEntregar then
				paradas[#paradas + 1] = { tipo = "T", pm = pm, inP = pm.fin, outP = pm.fin, deps = antes,
					guarda = not pm.listo and #(pm.objetivos or {}) > 0, ocupa = not pm.paso and -1 or nil }
			end
			porQuest[pm.q.id] = { a = a, t = #paradas }
		else
			local entra = (not enLog and pm.dador) or (hacer[1] and hacer[1].p) or pm.fin
			paradas[#paradas + 1] = { tipo = "Q", pm = pm, inP = entra, outP = pm.fin, deps = {} }
			porQuest[pm.q.id] = { a = #paradas, t = #paradas }
		end
	end
	-- Una misión que pide otra de este mismo grupo se acepta después de entregar esa.
	for _, pm in ipairs(partes) do
		local mio = porQuest[pm.q.id]
		if mio and mio.a then
			local function pide(pid)
				local otro = porQuest[pid]
				if otro and otro.t ~= mio.a then
					local deps = paradas[mio.a].deps
					deps[#deps + 1] = otro.t
				end
			end
			for _, pid in ipairs(pm.q.pre or {}) do pide(pid) end
			for _, pid in ipairs(pm.q.preAny or {}) do pide(pid) end
		end
		for _, id in ipairs(mio and pm.antes or {}) do -- (1.9.4: un mandado que va después de otro: Dia40.lua)
			local otro = porQuest[id]
			if otro then
				local deps = paradas[mio.t].deps
				deps[#deps + 1] = otro.t
			end
		end
	end
	return paradas
end
P.Paradas = paradasDe

-- Las paradas, en su orden, hechas pasos de guía -> pasos, punto final
local function pasosEnOrden(paradas, orden, desde)
	local pasos, ultimo, aqui = {}, nil, desde
	local function conPnj(meta, tituloPaso)
		local k = claveNpc(meta)
		if ultimo and k and ultimo.clave == k then
			local goals = ultimo.paso.goals
			goals[#goals + 1] = meta
			return ultimo.paso
		end
		local paso = { title = meta.npcName or meta.objName or tituloPaso, goals = { meta } }
		pasos[#pasos + 1] = paso
		ultimo = k and { clave = k, paso = paso } or nil
		return paso
	end
	-- La nota de la parada (Cerrar.lua: en qué zona y si queda lejos).
	local function notar(paso, pm)
		if paso and pm.nota and not paso.note then paso.note = pm.nota end
	end
	for _, i in ipairs(orden) do
		local s = paradas[i]
		local pm = s.pm
		local paso
		if s.tipo == "A" then
			paso = conPnj(M.Copia(pm.aceptar), pm.q.title)
		elseif s.tipo == "O" then
			paso = { title = pm.q.title, goals = M.Copia(s.metas) }
			-- (su clave dice qué partes son: la misma misión puede tener otra parada en otro lado, y saltar una no
			-- es saltar las dos)
			local partes = {}
			for k, g in ipairs(s.metas) do partes[k] = tostring(g.oi or "") end
			paso.clave = "h" .. pm.q.id .. "." .. concat(partes, ",")
			pasos[#pasos + 1] = paso
			ultimo = nil
		elseif pm.paso then
			-- (una parada que no es de misión: un mandado de Hacer.lua; su paso, tal cual)
			paso = M.Copia(pm.paso)
			pasos[#pasos + 1] = paso
			ultimo = nil
		elseif s.tipo == "T" then
			paso = conPnj(M.Copia(pm.entregar), pm.q.title)
			-- Justo antes de su entrega: "Completa" (hecha sola al quedar lista).
			if s.guarda then table.insert(paso.goals, #paso.goals, guarda(pm)) end
			notar(paso, pm)
		else
			local goals = {}
			if pm.aceptar and not I.EnRegistro(pm.q.id) then goals[#goals + 1] = M.Copia(pm.aceptar) end
			for _, h in ipairs(porHacer(pm)) do
				for _, g in ipairs(h.metas) do goals[#goals + 1] = M.Copia(g) end
			end
			goals[#goals + 1] = M.Copia(pm.entregar)
			paso = { title = pm.q.title, goals = goals }
			pasos[#pasos + 1] = paso
			notar(paso, pm)
			ultimo = nil
		end
		-- (1.7.0: lo que tarda, si quien ordenó lo midió: Cerrar.lua.
		-- seg: todo; hace: solo lo que se hace ahí, sin el camino)
		if s.seg then paso.seg, paso.hace = (paso.seg or 0) + s.seg, (paso.hace or 0) + (s.hace or 0) end
		aqui = s.outP or aqui
	end
	for k, paso in ipairs(pasos) do
		if not paso.por then paso.por = P.PorQue(paso, k) end
	end
	return pasos, aqui
end
P.PasosEnOrden = pasosEnOrden

local function pasosDe(partes, desde, costo)
	local paradas = paradasDe(partes)
	return pasosEnOrden(paradas, (ordenar(paradas, desde, costo)), desde)
end
P.PasosDe = pasosDe

-- (1.7.0: por el camino de verdad y sin pasarse de lo que cabe en tu diario, como toda ruta: Cr.EnOrden)
local function pasosMisiones(ids, desde, ceder, notas)
	local C = CX()
	local partes = {}
	for _, qid in ipairs(ids) do
		local q = C and C.Mision(qid)
		local pm = q and I.PasosMision(q, desde, ceder)
		if pm and not I.Hecha(qid) then
			pm.q = q
			local Cp = CP()
			pm.listo = I.EnRegistro(qid) and Cp and Cp.ListaParaEntregar and Cp.ListaParaEntregar(qid) or nil
			partes[#partes + 1] = pm
		elseif not I.Hecha(qid) then
			notas[#notas + 1] = format(L["No sé dónde se entrega %s: la saqué de la ruta."], N.Comillas and N.Comillas(titulo(qid)) or titulo(qid))
		end
		ceder()
	end
	return M.Cerrar.EnOrden(partes, desde, ceder, { cupo = M.Cupo() })
end
P.PasosMisiones = pasosMisiones

local function nombreProfesion(linea)
	local Cl = N.Cliente
	local n = Cl and Cl.NombreOficio and Cl.NombreOficio(linea)
	if type(n) ~= "string" or N.Secreto(n) or n == "" then return L["la profesión"] end
	return n
end

local function pasosRecoleccion(item, cantidad, desde)
	local nombre = M.NombreObjeto(item)
	local meta = { t = "collect", item = item, itemName = nombre, count = cantidad }
	local lugar = I.Recoleccion(item, desde)
	if lugar then
		for _, k in ipairs({ "map", "x", "y", "f", "spots", "spread", "from", "fromId", "fromKind" }) do meta[k] = lugar[k] end
	end
	local paso = { title = format(L["Junta %d de %s"], cantidad, nombre), goals = { meta } }
	local linea = I.LineaDe(item)
	local Cp = CP()
	if linea and Cp and Cp.RangoOficio and not Cp.RangoOficio(linea) then
		paso.note = format(L["Necesitas %s para juntarlo: apréndela con un instructor de profesiones."], nombreProfesion(linea))
	elseif not lugar then
		paso.note = L["No sé dónde se junta: búscalo en la Enciclopedia para ver de dónde sale."]
	else
		paso.note = L["La flecha te lleva de un lugar al siguiente."]
	end
	return { paso }, lugar or desde
end

local function pasosObjeto(item, cantidad, notas)
	local nombre = M.NombreObjeto(item)
	-- 1.5.0: de dónde sale, con los datos de Alfa (antes Lookup.BuildGuide del motor viejo)
	local ok, pasos = pcall(M.Guias.PasosObjeto, item, cantidad)
	if ok and type(pasos) == "table" and #pasos > 0 then return pasos end
	notas[#notas + 1] = format(L["Alfa no pudo armar el camino a %s. Míralo en la Enciclopedia."], nombre)
	return { { title = nombre, goals = { { t = "collect", item = item, itemName = nombre, count = cantidad } },
		note = L["Mira en la Enciclopedia de dónde sale."] } }
end

local function anotar(paso, texto)
	if not (paso and texto and texto ~= "") then return end
	paso.note = paso.note and (texto .. " " .. paso.note) or texto
end
P.Anotar = anotar

-- Lo que la ruta agregó antes de una misión (Disp.TextoAntes), en su meta de
-- aceptar: el rastreador lo dice ("Antes: ..."). marcas: { [qid] = texto }.
function P.MarcarAntes(pasos, marcas)
	if type(marcas) ~= "table" or next(marcas) == nil then return end
	for _, s in ipairs(pasos or {}) do
		for _, g in ipairs(s.goals or {}) do
			if g.t == "accept" and g.quest and marcas[g.quest] then g.antes = marcas[g.quest] end
		end
	end
end

-- El paso que espera un nivel (la meta "level" del motor: se cumple sola al
-- llegar), con lo que falta en XP.
local function pasoNivel(nivel)
	return { title = format(L["Llega a nivel %d"], nivel), por = format(L["Lo que sigue pide nivel %d: estas misiones te lo dan."], nivel),
		goals = { { t = "level", level = nivel } },
		note = L["Lo que sigue pide este nivel: hasta entonces, la guía no te manda allá."] }
end
P.PasoNivel = pasoNivel

local function compilar(ruta, plan, ceder)
	local desde = M.Aqui()
	local pasos, avisos = {}, {}
	local total = #ruta.tramos
	local primerMapa
	for i, t in ipairs(ruta.tramos) do
		local pt = plan.tramos[t.uid] or { quests = {} }
		local nuevos, notas = {}, {}
		-- Lo que hace falta antes (misiones de XP hasta el nivel que pide el tramo).
		if pt.antes and #pt.antes > 0 then
			nuevos, desde = pasosMisiones(pt.antes, desde, ceder, notas)
		end
		if pt.nivel and pt.nivel > I.Jugador().level then nuevos[#nuevos + 1] = pasoNivel(pt.nivel) end
		local resto
		if t.rama == "prof" then
			local item = pt.item or t.item or I.MaterialSugerido()
			if item then resto, desde = pasosRecoleccion(item, t.cantidad, desde) end
		elseif t.rama == "objeto" then
			if t.item then resto = pasosObjeto(t.item, t.cantidad, notas) end
		else
			resto, desde = pasosMisiones(pt.quests or {}, desde, ceder, notas)
			P.MarcarAntes(resto, pt.antesDe)
		end
		for _, s in ipairs(resto or {}) do nuevos[#nuevos + 1] = s end
		local cabeza = format(L["Tramo %d de %d: %s."], i, total, M.TituloTramo(t))
		if #nuevos == 0 then
			nuevos = { { title = M.TituloTramo(t), goals = { { t = "note", text = (pt.notas and pt.notas[1]) or L["Este tramo quedó vacío."] } } } }
		end
		anotar(nuevos[1], cabeza)
		for _, n in ipairs(notas) do avisos[#avisos + 1] = n end
		for _, s in ipairs(nuevos) do
			pasos[#pasos + 1] = s
			if not primerMapa then
				for _, g in ipairs(s.goals or {}) do if g.map then primerMapa = g.map break end end
			end
		end
		T.Avance("compilar:" .. ruta.id, i / max(1, total))
		ceder()
	end
	if #pasos == 0 then return nil end
	local ultimo = pasos[#pasos]
	ultimo.goals[#ultimo.goals + 1] = { t = "note", text = L["Fin de tu ruta: arma la siguiente en Misiones, en la ventana de Alfa."] }
	return { pasos = pasos, avisos = avisos, mapa = primerMapa }
end

function P.Compilar(ruta, plan, alTerminar)
	if not (ruta and plan) then return alTerminar(nil, "noplan") end
	local ok, motivo = I.CodexListo()
	if not ok then return alTerminar(nil, motivo) end
	T.Lanzar("compilar:" .. ruta.id, function(ceder) return compilar(ruta, plan, ceder) end, function(res, err)
		if not res then return alTerminar(nil, err and "error" or "vacio") end
		local def = M.Guias.Def(M.Guias.IdRuta(ruta.id), ruta.nombre, res.pasos, {
			minLevel = floor(plan.desde or 1), maxLevel = max(floor(plan.desde or 1), floor((plan.hasta or 1) + 0.999)),
			zone = res.mapa, pitch = L["Tu ruta personalizada, armada por Alfa con tus tramos."],
			collects = (function()
				local c = {}
				for _, t in ipairs(ruta.tramos) do if t.rama == "objeto" and t.item then c[#c + 1] = t.item end end
				return #c > 0 and c or nil
			end)(),
		})
		alTerminar(def, nil, res.avisos)
	end)
end

---------------------------------------------------------------------------
-- Abandonar (Cerrar.lua arma el plan para cerrar tus misiones)
---------------------------------------------------------------------------

-- Abandona estas misiones (ya confirmadas por el jugador) -> cuántas.
function P.Abandonar(ids)
	local QL = C_QuestLog
	if not (QL and QL.SetSelectedQuest and QL.SetAbandonQuest and QL.AbandonQuest) then return 0 end
	local n = 0
	for _, qid in ipairs(ids or {}) do
		local puede = true
		if QL.CanAbandonQuest then
			local ok, si = pcall(QL.CanAbandonQuest, qid)
			puede = not ok or si ~= false
		end
		if puede and I.EnRegistro(qid) then
			-- 1.2.7: ya lo confirmaste: sin el aviso de la cadena (Cadenas.lua).
			M.abandonando = true
			local ok = pcall(function()
				QL.SetSelectedQuest(qid)
				QL.SetAbandonQuest()
				QL.AbandonQuest()
			end)
			M.abandonando = nil
			if ok then
				n = n + 1
				M.Personaje().marcas[qid] = nil
			end
		end
	end
	return n
end
