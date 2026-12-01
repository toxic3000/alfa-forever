-- Alfa - Rutas: las guías de oficios de Alfa (toxic3000 / La Jauría). GPL-3.0.
-- 1.3.9, pedido de Toxic: «las guías de profesiones están algo genéricas, por
-- no decir que son de ayuda cero».
--
-- Una guía por oficio, por tramos (1–75, 75–150, 150–225, 225–300), armada
-- para tu personaje cuando la pides (nunca al entrar):
--   * recolección (OficiosJuntar.lua): en cada tramo, la mejor zona para tu
--     facción y tu nivel con su ruta de nodos (Recolección), qué nodos dan
--     puntos y en qué color, cuándo ir al instructor y la herramienta;
--   * fabricación (OficiosCrear.lua): las recetas de cada tramo en orden (de
--     los datos de Alfa: la más barata que sigue en naranja o amarillo),
--     cuántas hacer, los materiales del tramo con lo que ya tienes y lo de tus
--     otros personajes descontado, dónde comprar lo que se vende, dónde se
--     junta lo demás y dónde aprender cada receta.
-- Cada paso tiene su meta real (la habilidad, «hasta N») y se salta solo si
-- ya la pasaste (`when` de habilidad), así «Restablecer esta guía» sabe
-- dónde vas. Son guías del motor propio (AlfaGuia, categoría "oficio",
-- ids alfa-oficios/<oficio>), con la categoría Profesiones de la Biblioteca y
-- del Asistente.
-- 1.5.0: los textos ya llevan el nombre del juego (Of.Tok da el nombre, no un
-- «{item:id}» que traducía el motor viejo). Oleada 3: los instructores de cada
-- rango, las recetas (colores, reactivos, quién las enseña o las vende), lo que
-- se compra y a quién y lo que se junta salen de los datos de Alfa (AlfaDatos y
-- Alfa_Datos_Objetos, de VMaNGOS y CMaNGOS: leerPropios), nunca de las guías de
-- otro addon.
--
-- Al cargar solo se registra una ficha corta por oficio (sin pasos de verdad);
-- la guía se arma al abrirla (Of.Abrir, la Biblioteca, el Asistente,
-- Comercio > Oficios) o si se abre la ficha por su cuenta (una pestaña
-- guardada): ALFA_GUIA la arma en cuanto puede.
--
--   Of.Id(linea) -> "alfa-oficios/mineria" ; Of.LineaDe(id) -> linea | nil
--   Of.Habilidad(linea) -> rank, max | nil
--   Of.Armar(linea) -> def | nil, motivo        (sin registrarla)
--   Of.Preparar(id) -> true si la armó (para la Biblioteca)
--   Of.Abrir(linea) -> ok                       (la arma, la registra y la abre)
--   Of.Oculta(g) -> bool                        (la guía de oficio vieja que esta reemplaza)
--   AlfaRuta.GuiaOficio(linea), AlfaRuta.TieneGuiaOficio(linea)

local ADDON, M = ...
local L, N, K = M.L, M.N, M.K
local D = M.OficiosDatos
local Of = {}
M.OficiosGuia = Of

local type, ipairs, pairs, tonumber, tostring, pcall = type, ipairs, pairs, tonumber, tostring, pcall
local floor, ceil, max, min, format, concat = math.floor, math.ceil, math.max, math.min, string.format, table.concat

local PACK = "alfa-oficios"
Of.PACK = PACK

local function num(v)
	if v == nil or N.Secreto(v) then return nil end
	return tonumber(v)
end
Of.num = num

---------------------------------------------------------------------------
-- Ids y habilidad
---------------------------------------------------------------------------

local porId = {}
for linea, o in pairs(D.OFICIOS) do porId[PACK .. "/" .. o.clave] = linea end

function Of.Id(linea)
	local o = D.OFICIOS[linea]
	return o and (PACK .. "/" .. o.clave) or nil
end
function Of.LineaDe(id) return type(id) == "string" and porId[id] or nil end

function Of.Habilidad(linea)
	local C = N.Cliente
	if not (C and C.RangoOficio) then return nil end
	local ok, r, mx = pcall(C.RangoOficio, linea)
	if not ok then return nil end
	r, mx = num(r), num(mx)
	if not r or not mx or mx <= 0 then return nil end
	return r, mx
end

-- El nombre del oficio en el idioma del cliente.
local ES = { [186] = "Minería", [182] = "Herboristería", [393] = "Desuello", [164] = "Herrería", [171] = "Alquimia",
	[197] = "Sastrería", [165] = "Peletería", [202] = "Ingeniería", [333] = "Encantamiento", [185] = "Cocina", [129] = "Primeros auxilios" }
function Of.Nombre(linea)
	local C = N.Cliente
	local n = C and C.NombreOficio and C.NombreOficio(linea)
	if type(n) == "string" and n ~= "" and not N.Secreto(n) then return n end
	-- (sin el nombre del juego: el de Alfa, en tu idioma)
	return L[ES[linea] or "?"]
end

local function jugador()
	local C = N.Cliente
	return C and C.Jugador and C.Jugador() or {}
end
Of.Jugador = jugador

local function codigoFaccion(p)
	return (p.faction == "Alliance" and "A") or (p.faction == "Horde" and "H") or nil
end
Of.CodigoFaccion = codigoFaccion

---------------------------------------------------------------------------
-- Lo que tienes: aquí (bolsas y banco) y en tus otros personajes (Bolsas)
---------------------------------------------------------------------------

function Of.Aqui(id)
	local B = rawget(_G, "AlfaBolsas")
	if type(B) == "table" and type(B.Cuantos) == "function" then
		local ok, n = pcall(B.Cuantos, id)
		if ok and type(n) == "number" then return n end
	end
	local CI = rawget(_G, "C_Item")
	local f = (type(CI) == "table" and CI.GetItemCount) or rawget(_G, "GetItemCount")
	if type(f) == "function" then
		local ok, n = pcall(f, id, true)
		if ok then return num(n) or 0 end
	end
	return 0
end

-- -> total, { { nombre, n }, ... } de tus otros personajes de esta facción
function Of.Otros(id)
	local B = rawget(_G, "AlfaBolsas")
	if not (type(B) == "table" and type(B.QuienTiene) == "function") then return 0, {} end
	local ok, lista = pcall(B.QuienTiene, id)
	if not ok or type(lista) ~= "table" then return 0, {} end
	local total, quien = 0, {}
	for _, x in ipairs(lista) do
		local n = (tonumber(x.bolsas) or 0) + (tonumber(x.banco) or 0)
		if n > 0 and not x.otraFaccion then
			total = total + n
			quien[#quien + 1] = { nombre = x.nombre, n = n }
		end
	end
	table.sort(quien, function(a, b) return a.n > b.n end)
	return total, quien
end

function Of.Precio(id)
	local C = rawget(_G, "AlfaComercio")
	if type(C) == "table" and type(C.PrecioSubasta) == "function" then
		local ok, p = pcall(C.PrecioSubasta, id)
		if ok and type(p) == "number" and p > 0 then return p end
	end
	return nil
end

---------------------------------------------------------------------------
-- El contexto de una guía en armado: tokens y los datos de Alfa del oficio
---------------------------------------------------------------------------

local function nombreSuelto(kind, id)
	if kind == "item" then
		local CI = rawget(_G, "C_Item")
		local n = type(CI) == "table" and CI.GetItemNameByID and CI.GetItemNameByID(id)
		if type(n) ~= "string" then n = M.NombreObjeto and M.NombreObjeto(id) end
		if type(n) == "string" and n ~= "" and not N.Secreto(n) then return n end
	elseif kind == "zone" then
		local n = M.Zona and M.Zona(id)
		if type(n) == "string" and n ~= "" then return n end
	elseif kind == "skill" then
		return Of.Nombre(id)
	elseif kind == "spell" then
		local CS = rawget(_G, "C_Spell")
		local n = type(CS) == "table" and CS.GetSpellName and CS.GetSpellName(id)
		if type(n) == "string" and n ~= "" and not N.Secreto(n) then return n end
	end
	return nil
end

-- El nombre de un objeto, hechizo, zona u oficio para los textos de la guía,
-- en el idioma del juego. Mientras el juego no lo trae: el que se le pasó, o
-- «#id» (y se le pide al juego para la próxima vez).
function Of.Tok(ctx, kind, id, base)
	local k = kind .. ":" .. tostring(id)
	local n = ctx.names[k]
	if n then return n end
	if kind == "skill" then n = Of.Nombre(id) else n = nombreSuelto(kind, id) end
	if not n then
		n = (type(base) == "string" and base ~= "" and base) or ("#" .. tostring(id))
		if kind == "item" and M.NombreObjeto then M.NombreObjeto(id) end -- (lo pide al juego para la próxima vez)
	end
	ctx.names[k] = n
	return n
end

---------------------------------------------------------------------------
-- 1.5.0 (oleada 3): los datos del oficio salen de Alfa (AlfaDatos y su
-- catálogo Alfa_Datos_Objetos: VMaNGOS y CMaNGOS, solo números). De ahí:
--   ctx.trenes[r]   el instructor de cada rango (los de tu facción, con su lugar);
--                   sin instructor, el libro que lo enseña si lo vende alguien
--   ctx.compras[id] lo que vende un comerciante de tu facción (reactivos, la
--                   herramienta, las recetas), como meta «buy» con sus candidatos
--   ctx.recoger[id] lo que se junta (lo suelta un PNJ o sale de un objeto del mundo)
--   ctx.recetas     las recetas que puedes aprender: la sabes al aprender el oficio,
--                   te la enseña un instructor o la vende un comerciante de tu facción
--   ctx.pasosMotor  los pasos de rango (en orden), los que recorre OficiosCrear
-- compras y recoger se calculan al pedirlos (una vez por objeto y por guía).
---------------------------------------------------------------------------

local LUGARES_POR_PNJ = 3

local function datosAlfa()
	local d = rawget(_G, "AlfaDatos")
	if type(d) ~= "table" or type(d.Oficio) ~= "function" then return nil end
	if InCombatLockdown and InCombatLockdown() then return nil end
	if not ((d.Listo and d.Listo()) or (d.Cargar and d.Cargar())) then return nil end
	if not (d.CargarObjetos and d.CargarObjetos()) then return nil end
	return d
end
Of.DatosAlfa = datosAlfa

-- El lado de un PNJ ("A" | "H" | nil: de los dos) y si es para ti.
local function ladoDe(Dt, npc)
	local ok, info = pcall(Dt.Info, npc)
	return ok and type(info) == "table" and info.lado or nil
end

-- Los lugares de unos PNJ de tu facción, como candidatos de una meta
-- ({ npc, map, x, y, faction }): la guía va al más cercano.
function Of.Candidatos(ctx, Dt, npcs)
	local out = {}
	for _, npc in ipairs(npcs or {}) do
		local lado = ladoDe(Dt, npc)
		if not (lado and ctx.fac and lado ~= ctx.fac) then
			local ok, l = pcall(Dt.Lugares, npc)
			if ok and type(l) == "table" then
				for k = 1, min(#l, LUGARES_POR_PNJ) do
					local s = l[k]
					if s.map and s.x and s.y then
						out[#out + 1] = { npc = npc, map = s.map, x = s.x, y = s.y, z = s.z, faction = lado }
					end
				end
			end
		end
	end
	return out
end

-- De unos PNJ, el de tu facción más cercano a ti (por sus puntos en el mundo,
-- AlfaDatos.Mundo: no hace falta que el juego los pase a un mapa). Sin tu lugar,
-- el primero de tu facción. -> npc | nil
function Of.MasCercano(ctx, Dt, npcs)
	local C = N.Cliente
	local pc, px, py
	if C and C.PosicionJugador then
		local ok, a, b, c = pcall(C.PosicionJugador)
		if ok then pc, px, py = a, b, c end
	end
	local mejor, dm, primero
	for _, npc in ipairs(npcs or {}) do
		local lado = ladoDe(Dt, npc)
		if not (lado and ctx.fac and lado ~= ctx.fac) then
			primero = primero or npc
			if pc and type(px) == "number" and Dt.Mundo then
				local ok, l = pcall(Dt.Mundo, npc)
				for _, w in ipairs(ok and type(l) == "table" and l or {}) do
					if w.c == pc then
						local d = (w.wx - px) ^ 2 + (w.wy - py) ^ 2
						if not dm or d < dm then mejor, dm = npc, d end
					end
				end
			end
		end
	end
	return mejor or primero
end

-- Quién vende un objeto (los comerciantes de las bases).
local function vendedores(Dt, item)
	local f = Dt.FuentesDe and select(2, pcall(Dt.FuentesDe, item))
	if type(f) ~= "table" and Dt.Fuentes then f = select(2, pcall(Dt.Fuentes, item)) end
	return type(f) == "table" and f or nil
end

-- ¿Lo vende sin límite? (un comerciante con existencias contadas no sirve para
-- subir un oficio: la tela vil de un solo vendedor)
local function sinLimite(Dt, npc, item)
	if not Dt.Vende then return true end
	local ok, l = pcall(Dt.Vende, npc)
	if not (ok and type(l) == "table") then return true end
	for _, v in ipairs(l) do if v.id == item then return (v.maximo or 0) == 0 end end
	return true
end

local function compraDe(ctx, Dt, item)
	local f = vendedores(Dt, item)
	if not (f and f.vende and f.vende[1]) then return nil end
	-- (una receta o un libro sí: casi siempre se venden de a uno)
	local o = Dt.Objeto and select(2, pcall(Dt.Objeto, item))
	local receta = type(o) == "table" and o.clase == 9
	local quien = {}
	for _, v in ipairs(f.vende) do if receta or sinLimite(Dt, v, item) then quien[#quien + 1] = v end end
	local npc = Of.MasCercano(ctx, Dt, quien)
	if not npc then return nil end
	local c = Of.Candidatos(ctx, Dt, quien)
	return { t = "buy", item = item, count = 1, npc = npc, candidates = #c > 0 and c or nil }
end

local function recogerDe(Dt, item)
	local f = vendedores(Dt, item)
	if not f or #(f.pnj or {}) + #(f.obj or {}) == 0 then return nil end
	return { { t = "collect", item = item } }
end

-- Lo que pesa un material sin precio de subasta (OficiosCrear: la receta más
-- barata por punto), de dónde sale según los datos: de un nodo o de una criatura
-- común que lo suelta seguido, 1; si casi nunca cae, más; si solo lo sueltan
-- élites o jefes (las bandas), o es épico, mucho más (nunca «lo más barato»).
local PESO_ELITE, PESO_EPICO, PESO_RARO_TOPE = 25, 50, 10
local function pesoDe(Dt, item, hondo)
	local v = 1
	local f = vendedores(Dt, item)
	if f and #(f.pnj or {}) + #(f.obj or {}) == 0 and f.fabrica and f.fabrica[1] and (hondo or 0) < 2 then
		-- (lo fabrica otro oficio, como la barra de arcanita: lo que pesan sus reactivos)
		local okR, r = pcall(Dt.Receta, f.fabrica[1])
		if okR and type(r) == "table" and #r.reactivos > 0 then
			v = 0
			for _, x in ipairs(r.reactivos) do v = v + (x.n or 1) * pesoDe(Dt, x.id, (hondo or 0) + 1) end
			v = v / max(1, r.cuantos or 1)
		end
	elseif f then
		local comun, elite = 0, false
		for _, x in ipairs(f.pnj or {}) do
			local ok, info = pcall(Dt.Info, x.id)
			local rango = ok and type(info) == "table" and info.rango or 0
			if rango == 0 then comun = max(comun, x.pct or 0) else elite = true end
		end
		if #(f.obj or {}) > 0 then
			v = 1
		elseif comun > 0 then
			v = comun >= 10 and 1 or min(PESO_RARO_TOPE, 10 / comun)
		elseif elite then
			v = PESO_ELITE
		end
	end
	local o = Dt.Objeto and select(2, pcall(Dt.Objeto, item))
	local q = type(o) == "table" and o.calidad or 1
	if q >= 4 then v = max(v, PESO_EPICO) elseif q == 3 then v = max(v, 5) end
	return v
end

-- ¿Tienes la reputación que pide comprar una receta? (sin pedir, sí)
local function repAlcanza(Dt, libro)
	local o = Dt.Objeto and select(2, pcall(Dt.Objeto, libro))
	local fac = type(o) == "table" and o.repFaccion or 0
	if not fac or fac <= 0 then return true end
	local C = N.Cliente
	local ok, st = false, nil
	if C and C.Reputacion then ok, st = pcall(C.Reputacion, fac) end
	-- (el juego da la reacción, 1-8; la base pide el rango, 0-7)
	return ok and type(st) == "number" and st >= (o.repRango or 0) + 1 or false
end

-- Una tabla que se llena al pedirla (nil: no hay).
local function perezosa(fn)
	local hecho = {}
	return setmetatable({}, { __index = function(_, k)
		if type(k) ~= "number" then return nil end
		local v = hecho[k]
		if v == nil then
			local ok, r = pcall(fn, k)
			v = ok and r or false
			hecho[k] = v
		end
		return v or nil
	end })
end

local function leerPropios(ctx)
	ctx.pasosMotor, ctx.trenes, ctx.recetas = {}, {}, {}
	local Dt = datosAlfa()
	if not Dt then
		ctx.compras, ctx.recoger, ctx.peso = {}, {}, {}
		return false
	end
	ctx.compras = perezosa(function(item) return compraDe(ctx, Dt, item) end)
	ctx.recoger = perezosa(function(item) return recogerDe(Dt, item) end)
	ctx.peso = perezosa(function(item) return pesoDe(Dt, item) end)
	local of = Dt.Oficio(ctx.linea)
	for r = 1, #D.RANGOS do
		local npc = of and Of.MasCercano(ctx, Dt, of.rangos[r])
		if npc then
			local c = Of.Candidatos(ctx, Dt, of.rangos[r])
			ctx.trenes[r] = { t = "train", skill = ctx.of.en, skillLine = ctx.linea, rank = r, npc = npc, candidates = #c > 0 and c or nil }
		elseif of and of.libros[r] and ctx.compras[of.libros[r]] then
			-- (Cocina, Primeros auxilios: Experto y Artesano vienen en un libro)
			local b = ctx.compras[of.libros[r]]
			ctx.trenes[r] = { t = "buy", item = b.item, count = 1, npc = b.npc, candidates = b.candidates, libro = true }
		end
		-- (el rango se aprende al llegar al tope del anterior: 75, 150, 225)
		ctx.pasosMotor[#ctx.pasosMotor + 1] = { pos = r == 1 and 1 or D.RANGOS[r - 1].tope,
			goals = { { t = "train", skillLine = ctx.linea, rank = r } } }
	end
	-- Las recetas que puedes aprender.
	for _, sid in ipairs(Dt.RecetasDe and Dt.RecetasDe(ctx.linea) or {}) do
		local ok, r = pcall(Dt.Receta, sid)
		-- (sin recarga: la tela lunar o una transmutación no se repiten para subir)
		if ok and type(r) == "table" and r.gris > r.amarillo and #r.reactivos > 0 and (r.recarga or 0) == 0 then
			local como
			if r.alAprender then como = "oficio"
			elseif r.instructor then como = "instructor"
			elseif r.ensena and ctx.compras[r.ensena] and repAlcanza(Dt, r.ensena) then como = "comprar" end
			if como then
				local reactivos = {}
				for i, x in ipairs(r.reactivos) do reactivos[i] = { item = x.id, count = x.n } end
				ctx.recetas[#ctx.recetas + 1] = { spell = sid, item = (r.objeto or 0) > 0 and r.objeto or nil, rinde = r.cuantos or 1,
					reagents = reactivos, yellow = r.amarillo, grey = r.gris, desde = max(1, r.rango or 1), como = como,
					libro = como == "comprar" and r.ensena or nil, costo = r.instructor }
			end
		end
	end
	return true
end

-- Una copia de una meta, con sus candidatos solo de tu facción.
function Of.Copiar(ctx, goal, extra)
	local c = M.Copia(goal)
	setmetatable(c, nil)
	if type(goal.spotsPacked) == "string" then c.spotsPacked = goal.spotsPacked c.spots = nil end
	if type(c.candidates) == "table" then
		local out = {}
		for _, x in ipairs(c.candidates) do
			if not (type(x) == "table" and x.faction and ctx.fac and x.faction ~= ctx.fac) then out[#out + 1] = x end
		end
		c.candidates = #out > 0 and out or c.candidates
	end
	for k, v in pairs(extra or {}) do c[k] = v end
	return c
end

function Of.Ctx(linea)
	local o = D.OFICIOS[linea]
	if not o then return nil end
	local p = jugador()
	local rank, mx = Of.Habilidad(linea)
	local ctx = { linea = linea, of = o, p = p, fac = codigoFaccion(p), nivel = p.level or 1, rank = rank or 0, max = mx or 0,
		conoce = rank ~= nil, names = {}, steps = {} }
	ctx.datosOk = leerPropios(ctx)
	ctx.skillTok = Of.Tok(ctx, "skill", linea)
	ctx.juego = Of.RecetasJuego(linea)
	return ctx
end

-- 1.4.0 (plan 8): las recetas reales de Forever que leyó Comercio al abrir tu
-- oficio (reactivos, colores y las que ya sabes), para C.Optimizar.
-- -> { { spell, item, q, n, reagents, yellow, grey, sabe, desde }, ... } | nil
function Of.RecetasJuego(linea)
	local C = rawget(_G, "AlfaComercio")
	if not (type(C) == "table" and type(C.CatalogoRecetas) == "function") then return nil end
	local ok, lista = pcall(C.CatalogoRecetas, linea)
	if not ok or type(lista) ~= "table" or #lista == 0 then return nil end
	return lista
end

-- El tramo (1-4) de una habilidad: 75 ya es del segundo.
function Of.Tramo(h)
	for i, t in ipairs(D.TRAMOS) do
		if h < t[2] then return i end
	end
	return #D.TRAMOS
end

-- Un paso; hasta: la habilidad con la que se salta solo.
function Of.Paso(ctx, tramo, titulo, nota, metas, hasta)
	local s = { title = titulo, note = nota, section = tramo, goals = metas }
	if hasta then s.when = { { k = "skill", name = ctx.of.en, skillLine = ctx.linea, n = hasta, neg = true } } end
	ctx.steps[#ctx.steps + 1] = s
	return s
end

function Of.MetaHabilidad(ctx, nivel)
	return { t = "skill", skill = ctx.of.en, skillLine = ctx.linea, level = nivel }
end

-- El paso del instructor para el rango r (1 Aprendiz ... 4 Artesano); tramo: su sección
-- (de fábrica, la de la habilidad con que se aprende).
function Of.PasoRango(ctx, r, extra, tramo)
	local rg = D.RANGOS[r]
	if not rg then return nil end
	local metas = {}
	if rg.nivel > 1 then metas[#metas + 1] = { t = "level", level = rg.nivel } end
	local tren = ctx.trenes[r]
	if tren then
		metas[#metas + 1] = Of.Copiar(ctx, tren)
	else
		metas[#metas + 1] = { t = "train", skill = ctx.of.en, skillLine = ctx.linea, rank = r }
	end
	for _, g in ipairs(extra or {}) do metas[#metas + 1] = g end
	local titulo, nota
	if r == 1 then
		titulo = format(L["Aprende %s"], ctx.skillTok)
		nota = L["Cualquier instructor de tu facción te lo enseña, a cualquier nivel; la flecha te lleva al más cercano."]
	else
		titulo = format(L["Rango %s: tu tope sube a %d"], L[rg.nombre], rg.tope)
		nota = format(L["Lo aprendes con habilidad %d y nivel %d. No todos los instructores lo enseñan: la flecha te lleva al más cercano de tu facción que sí."], rg.desde, rg.nivel)
	end
	return Of.Paso(ctx, tramo or Of.Tramo(rg.desde), titulo, nota, metas)
end

---------------------------------------------------------------------------
-- Armar
---------------------------------------------------------------------------

function Of.Def(ctx)
	local o = ctx.of
	local secciones = {}
	for i, t in ipairs(D.TRAMOS) do secciones[i] = { skill = o.en, skillLine = ctx.linea, from = t[1], to = t[2] } end
	local fac = ctx.p.faction
	return {
		id = Of.Id(ctx.linea), pack = PACK,
		title = ctx.skillTok .. " 1-300",
		category = "Professions", author = "Alfa", version = 1,
		faction = (fac == "Alliance" or fac == "Horde") and fac or nil,
		minLevel = o.tipo == "juntar" and 1 or 5, maxLevel = 60,
		pitch = o.tipo == "juntar" and L["Por tramos: la mejor zona para tu nivel con su ruta, qué da puntos y cuándo ir al instructor."]
			or L["Por tramos: qué receta hacer y cuántas, tus materiales con lo que ya tienes descontado y dónde comprar lo demás."],
		keywords = { L["profesión"], L["oficio"], o.en, Of.Nombre(ctx.linea), "alfa" },
		sections = secciones, names = ctx.names, steps = ctx.steps,
	}
end

function Of.Armar(linea)
	local ctx = Of.Ctx(linea)
	if not ctx then return nil, "oficio" end
	local armador = ctx.of.tipo == "juntar" and M.OficiosJuntar or M.OficiosCrear
	if not armador then return nil, "armador" end
	local ok, err = pcall(armador.Armar, ctx)
	if not ok then
		if N.AnotarError then N.AnotarError("Oficios: " .. tostring(err)) end
		return nil, "error", err
	end
	if #ctx.steps == 0 then return nil, "vacia" end
	return Of.Def(ctx), ctx
end

---------------------------------------------------------------------------
-- El paquete, las fichas y abrir
---------------------------------------------------------------------------

local registrado = false
local armadas = {} -- id -> true: ya tiene sus pasos de verdad (esta sesión)

local function AG() return M.Guia end
local function paquete()
	registrado = AG() ~= nil and type(AG().Registrar) == "function"
	return registrado
end

-- Una guía de oficio en el formato de AlfaGuia (de la forma de siempre, Guias.Convertir).
local function aGuia(def, linea)
	local g = M.Guias.Convertir(def)
	g.categoria, g.oculta, g.especial = "oficio", nil, nil
	g.niveles = { def.minLevel or 1, def.maxLevel or 60 }
	g.nota = def.pitch
	g.oficio = linea
	-- Un paso que ya dejaste atrás por tu habilidad (comprar el pico de un tramo que
	-- pasaste) también está hecho: vale el «hasta N» del paso que sigue.
	local siguiente
	for i = #g.pasos, 1, -1 do
		local p = g.pasos[i]
		if p.hastaOficio then siguiente = p.hastaOficio elseif siguiente then p.hastaOficio = siguiente end
	end
	return g
end

-- La ficha de cada oficio: lo que la Biblioteca enseña antes de abrirla.
local function ficha(linea)
	local o = D.OFICIOS[linea]
	local nombre = Of.Nombre(linea)
	return {
		id = Of.Id(linea), title = nombre .. " 1-300", author = "Alfa",
		minLevel = o.tipo == "juntar" and 1 or 5, maxLevel = 60,
		pitch = o.tipo == "juntar" and L["Por tramos: la mejor zona para tu nivel con su ruta, qué da puntos y cuándo ir al instructor."]
			or L["Por tramos: qué receta hacer y cuántas, tus materiales con lo que ya tienes descontado y dónde comprar lo demás."],
		steps = { { title = format(L["Preparando tu guía de %s…"], nombre),
			goals = { { t = "note", text = L["Alfa la arma con tu habilidad, tu nivel y lo que tienes. Si no cambia en un momento, ábrela otra vez desde la Biblioteca."] } } } },
	}
end

function Of.Fichas()
	if not paquete() then return false end
	for _, linea in ipairs(D.ORDEN) do
		local id = Of.Id(linea)
		if not armadas[id] then AG().Registrar(aGuia(ficha(linea), linea)) end
	end
	return true
end

-- Arma y registra la guía de un oficio. -> ok, motivo
function Of.Instalar(linea)
	if not paquete() then return false, "paquete" end
	local def, ctx = Of.Armar(linea)
	if not def then return false, ctx end
	local ok, err = AG().Registrar(aGuia(def, linea))
	if not ok then return false, err end
	armadas[def.id] = true
	Of.ultimo = { linea = linea, def = def }
	-- 1.4.0 (plan 31): qué paso de materiales tiene algo que comprar (OficiosComprar.lua).
	local porIndice = {}
	for i, s in ipairs(def.steps) do
		local c = ctx.comprarPaso and ctx.comprarPaso[s]
		if c then porIndice[i] = c end
	end
	Of.comprar = Of.comprar or {}
	Of.comprar[def.id] = { linea = linea, pasos = porIndice }
	return true
end

-- La Biblioteca (y quien abra una de nuestras fichas): la arma antes.
function Of.Preparar(id)
	local linea = Of.LineaDe(id)
	if not linea then return false end
	if InCombatLockdown and InCombatLockdown() then return false end
	return (Of.Instalar(linea))
end

function Of.Abrir(linea)
	linea = tonumber(linea)
	if not (linea and D.OFICIOS[linea]) then return false end
	if InCombatLockdown and InCombatLockdown() then
		M.TrasPelea(L["Guía de oficio"], "oficio", function() Of.Abrir(linea) end)
		return false
	end
	local ok, motivo = Of.Instalar(linea)
	if not ok then
		-- 1.4.9 (U75): con su botón, sin el comando.
		M.Aviso(L["Guía de oficio"], L["No pude armar esta guía ahora. Prueba de nuevo en un momento; si sigue, «Revisar Alfa» lo revisa."],
			{ icono = "ic-aviso", tono = "aviso", accion = M.AccionRevisar() })

		return false, motivo
	end
	local id = Of.Id(linea)
	if M.Biblioteca and M.Biblioteca.Reciente then M.Biblioteca.Reciente(id) end
	local i = M.Guias and M.Guias.Abrir and M.Guias.Abrir(id)
	return i ~= nil
end

function Of.Tiene(linea) return D.OFICIOS[tonumber(linea) or 0] ~= nil end

-- Las guías de oficio viejas (las de Polestar, por su id) que estas reemplazan:
-- si alguna sigue registrada, la Biblioteca no la repite.
local REEMPLAZA = {}
for _, o in pairs(D.OFICIOS) do REEMPLAZA[o.vieja] = true end
function Of.Oculta(g)
	return type(g) == "table" and REEMPLAZA[g.id] == true and registrado
end

-- Tus oficios: { { linea, rank, max }, ... } (los principales primero, por habilidad).
function Of.Mios()
	local out = {}
	for _, linea in ipairs(D.ORDEN) do
		local r, mx = Of.Habilidad(linea)
		if r then out[#out + 1] = { linea = linea, rank = r, max = mx, secundario = D.OFICIOS[linea].secundario } end
	end
	table.sort(out, function(a, b)
		if (a.secundario and true or false) ~= (b.secundario and true or false) then return not a.secundario end
		return a.rank < b.rank
	end)
	return out
end

-- El primer paso que te falta (para el Asistente): título | nil. Arma la guía.
function Of.SiguientePaso(linea)
	local def = Of.Armar(linea)
	if not def then return nil end
	local r = Of.Habilidad(linea) or 0
	for _, s in ipairs(def.steps) do
		local hasta = s.when and s.when[1] and s.when[1].n
		if not hasta or r < hasta then return s.title, def end
	end
	return nil, def
end

---------------------------------------------------------------------------
-- Al cargar: las fichas; una ficha abierta por el motor se arma sola
---------------------------------------------------------------------------

Of.Fichas()

-- 1.5.1: `armando` frena el «sin fin» de la 1.5.0 (registrar la guía puede avisar
-- ALFA_GUIA otra vez) sin marcarla armada antes de tiempo: si Of.Instalar falla
-- (los datos aún no cargaban), «Preparando tu guía…» ya no se queda para siempre:
-- se reintenta unas veces y al volver a abrirla.
local armando, fallos = {}, {}
Of.REINTENTOS = 3
local function revisarAbierta(id)
	local a = AG() and AG().Actual and AG().Actual()
	id = id or (a and a.id)
	if type(id) ~= "string" or not Of.LineaDe(id) or armadas[id] or armando[id] then return end
	local linea = Of.LineaDe(id)
	armando[id] = true
	N.FueraDeCombate("rutas.oficioAbierto", function()
		local ok = Of.Instalar(linea)
		armando[id] = nil
		if ok then
			armadas[id], fallos[id] = true, nil
			return
		end
		fallos[id] = (fallos[id] or 0) + 1
		if fallos[id] < Of.REINTENTOS and N.Una then
			N.Una("rutas.oficioReintento", 5, function() revisarAbierta(id) end)
		end
	end)
end
Of.RevisarAbierta = revisarAbierta
N.Escuchar("ALFA_GUIA", function(id) revisarAbierta(id) end)
N.AlConectar(function()
	if N.Una then N.Una("rutas.oficioAbierto", 3, function() revisarAbierta() end) end
end)

---------------------------------------------------------------------------
-- 1.5.1: la guía activa se rehace con tu habilidad. Las notas («más o menos N
-- veces», los materiales descontados, la receta que elige C.Optimizar) se
-- calculan al armarla; al cruzar un «hasta N» o cada +10 puntos se vuelve a
-- armar, fuera de combate. El paso en que vas no se pierde: cada paso se salta
-- por tu habilidad (hastaOficio) y el motor guarda lo hecho al registrarla otra vez.
---------------------------------------------------------------------------
Of.CADA = 10
local base, defs = {}, {} -- id -> la habilidad con la que se armó, su def
local instalarViejo = Of.Instalar
function Of.Instalar(linea)
	local ok, motivo = instalarViejo(linea)
	if ok then
		local id = Of.Id(linea)
		base[id] = (Of.Habilidad(linea)) or 0
		defs[id] = Of.ultimo and Of.ultimo.linea == linea and Of.ultimo.def or nil
	end
	return ok, motivo
end

-- ¿Cruzaste un «hasta N» de la guía entre `antes` y `ahora`?
function Of.Cruzo(def, antes, ahora)
	for _, s in ipairs(def and def.steps or {}) do
		local n = s.when and s.when[1] and s.when[1].n
		if type(n) == "number" and antes < n and ahora >= n then return true end
	end
	return false
end

function Of.RevisarHabilidad()
	local a = AG() and AG().Actual and AG().Actual()
	local id = a and a.id
	local linea = Of.LineaDe(id)
	if not (linea and armadas[id]) then return false end
	local r = Of.Habilidad(linea)
	local antes = base[id]
	if not (r and antes) or r <= antes then return false end
	local def = defs[id]
	if r - antes < Of.CADA and not Of.Cruzo(def, antes, r) then return false end
	if InCombatLockdown and InCombatLockdown() then
		N.FueraDeCombate("rutas.oficioRehacer", function() Of.RevisarHabilidad() end)
		return false
	end
	return (Of.Instalar(linea))
end
N.Evento("SKILL_LINES_CHANGED", function()
	if N.UnaSiNo then
		N.UnaSiNo("rutas.oficioHabilidad", 1, function() Of.RevisarHabilidad() end, { fueraDeCombate = true })
	else
		Of.RevisarHabilidad()
	end
end)

---------------------------------------------------------------------------
-- 1.5.1: la receta del paso vivo de tu guía de oficio (para «Siguiente de mi
-- guía» en la ventana de oficios del juego, Alfa_Comercio/SiguienteGuia.lua).
-- -> { linea, spell, item, titulo } | nil
---------------------------------------------------------------------------
function Of.RecetaViva(linea)
	local G = AG()
	local a = G and G.Actual and G.Actual()
	local l = a and Of.LineaDe(a.id)
	if not l or (linea and tonumber(linea) ~= l) then return nil end
	local i = G.PasoVivo and G.PasoVivo()
	local paso = i and a.pasos and a.pasos[i]
	if type(paso) ~= "table" then return nil end
	for _, o in ipairs(paso.objetivos or {}) do
		if o.tipo == "fabricar" and tonumber(o.hechizo) then
			return { linea = l, spell = tonumber(o.hechizo), item = tonumber(o.objeto), titulo = paso.titulo, paso = i }
		end
	end
	return nil
end

AlfaRuta = type(rawget(_G, "AlfaRuta")) == "table" and rawget(_G, "AlfaRuta") or {}
AlfaRuta.GuiaOficio = function(linea) return Of.Abrir(linea) end
AlfaRuta.TieneGuiaOficio = function(linea) return Of.Tiene(linea) end
AlfaRuta.RecetaOficioViva = function(linea) return Of.RecetaViva(linea) end
