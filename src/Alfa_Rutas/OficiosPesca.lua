-- Alfa - Rutas: la guía de Pesca 1-300 (1.5.5, equipo H3). toxic3000 / La Jauría. GPL-3.0.
-- PL21 (docs/notas-1.5.5/analisis-planes.md): «No hay guía de Pesca y Cocina depende de ella».
--
-- Como las de recolección (OficiosJuntar.lua), por tramos de habilidad y armada para tu
-- personaje al pedirla (Oficios.lua la registra, la rehace cada 10 puntos y al subir de nivel):
--   * los rangos (Oficios.lua, leerPropios y PasoRango): Aprendiz y Oficial con el instructor de
--     pesca más cercano de tu facción; Experto con su libro (la flecha a quien lo vende);
--     Artesano con su misión (Of.MisionRango: la que pide Pesca 225 y enseña el rango; la de Nat
--     Pagle en las bases clásicas), con hacerla y entregarla. Todo de los datos de Alfa.
--   * la caña al empezar (si no tienes una), con quien la vende más cerca;
--   * en cada parte (de 25 en 25 puntos, partida donde se aprende un rango), el agua: de las
--     zonas donde se pesca (AlfaDatos.Pesca: la Pesca que pide y desde cuál no se escapa
--     ninguno, `seguro` = nivel + 95), las de tu facción o en disputa (Recolección) y de tu
--     nivel, la que menos tarda desde ti; la flecha va a su banco de peces más cercano
--     (AlfaDatos.AguaDe) o, sin bancos, con su instructor o proveedor de pesca;
--   * lo que pica ahí y sirve (para Cocina o para vender) y el cebo si hace falta
--     (OficiosDatos.CEBOS: lo que suma cada uno; desde qué Pesca y quién lo vende, de los datos).
-- Las reglas, las de los servidores clásicos (VMaNGOS/CMaNGOS, de donde salen los datos):
--   * pican (Pesca efectiva − la del agua + 5) de cada 100, si tu Pesca llega a la del agua;
--   * cada captura sube un punto hasta 75; después, 25 / (habilidad − 50) de las veces.
-- El tiempo: las capturas que faltan por lo que tarda un lance (el tuyo, si Alfa_Pesca ya midió
-- 50 lances; si no, AlfaDatos.POR_LANCE, 15 s) entre las que pican; más los viajes.
--   Pe.Armar(ctx), Pe.Tiempo(ctx) -> segundos, { subir, viajes }   (los llama Oficios.lua)
--   Pe.Zonas(ctx), Pe.Elegir(ctx, a, b), Pe.Lugar(ctx, z), Pe.Capturas(a, b), Pe.Pican(e, nivel)

local ADDON, M = ...
local L, N = M.L, M.N
local D = M.OficiosDatos
local Pe = {}
M.OficiosPesca = Pe

local type, ipairs, pairs, tonumber, pcall, rawget = type, ipairs, pairs, tonumber, pcall, rawget
local floor, ceil, max, min, sqrt, format, concat = math.floor, math.ceil, math.max, math.min, math.sqrt, string.format, table.concat

local function Of() return M.OficiosGuia end
local function llamar(f, ...)
	if type(f) ~= "function" then return nil end
	local ok, a, b, c = pcall(f, ...)
	if ok then return a, b, c end
	return nil
end

Pe.LINEA = 356
Pe.CANA = 6256            -- Caña de pescar (la del instructor)
Pe.COCINA = 185
Pe.PASO = 25              -- cada cuántos puntos se vuelve a mirar el agua
Pe.CHANCE_BUENA = 0.75    -- pican 3 de cada 4: un agua buena (si la hay)
Pe.SEG_LANCE = 15         -- un lance (lanzar, esperar y sacar) sin tu ritmo medido (AlfaDatos.POR_LANCE)
Pe.LANCES_MIN = 50        -- lances medidos (Alfa_Pesca) para creerle a tu ritmo
Pe.SEG_RANGO = 300        -- ir a aprender un rango (instructor o libro)
Pe.SEG_MISION = 3600      -- la misión de Artesano (cuatro peces raros de cuatro zonas)
Pe.SEG_VENDEDOR = 180     -- una vuelta al comerciante (la caña, los cebos)
Pe.SEG_CAMBIO = 300       -- ir de un agua a la siguiente
Pe.SEG_LEJOS = 1800       -- otro continente (un barco o un vuelo)
Pe.CEBOS_TOPE = 20        -- cebos por meta de comprar (un montón)
Pe.PCT_PICA = 5           -- % mínimo para decir «aquí pica»

---------------------------------------------------------------------------
-- Las reglas
---------------------------------------------------------------------------

-- La probabilidad de subir un punto con una captura, con habilidad s.
function Pe.Sube(s)
	if s < 75 then return 1 end
	return min(1, 25 / (s - 50))
end

-- Las capturas para subir de a hasta b.
function Pe.Capturas(a, b)
	local n = 0
	for s = max(1, a), b - 1 do n = n + 1 / Pe.Sube(s) end
	return n
end

-- Cuántas pican (0-1) con Pesca efectiva e en un agua de nivel `nivel`.
function Pe.Pican(e, nivel)
	nivel = tonumber(nivel) or 0
	if not e or e < nivel then return 0 end
	return max(0, min(1, (e - nivel + 5) / 100))
end

-- Lo que tarda un lance: el tuyo (Alfa_Pesca: el tiempo pescando entre tus lances) o el de
-- fábrica. -> segundos, medido
function Pe.SegLance()
	local db = rawget(_G, "AlfaNucleoCharDB")
	local p = type(db) == "table" and db.pesca or nil
	local v = type(p) == "table" and p.vida or nil
	if type(v) == "table" then
		local lz, act = tonumber(v.lanzamientos) or 0, tonumber(v.activo) or 0
		if lz >= Pe.LANCES_MIN and act > 0 then
			local s = act / lz
			if s >= 5 and s <= 60 then return s, true end
		end
	end
	local AD = rawget(_G, "AlfaDatos")
	return (type(AD) == "table" and tonumber(AD.POR_LANCE)) or Pe.SEG_LANCE, false
end

---------------------------------------------------------------------------
-- Tu caña, tus cebos, dónde estás
---------------------------------------------------------------------------

-- ¿Ya tienes caña? (la básica en tus bolsas, o una caña en la mano: un arma de subclase 20)
function Pe.TieneCana(ctx)
	local Ofi = Of()
	if (Ofi.Aqui(Pe.CANA) or 0) > 0 then return true end
	local id = Ofi.num(llamar(rawget(_G, "GetInventoryItemID"), "player", 16))
	if not id then return false end
	if id == Pe.CANA then return true end
	local o = ctx and ctx.Dt and ctx.Dt.Objeto and llamar(ctx.Dt.Objeto, id)
	return type(o) == "table" and o.clase == 2 and o.subclase == 20 or false
end

-- El mejor cebo que puedes usar con Pesca k y que te vende alguien de tu lado (de los datos:
-- desde qué Pesca, AlfaDatos.Objeto(id).rango; quién lo vende, ctx.compras). -> bono, item | 0
function Pe.Cebo(ctx, k)
	ctx.pescaCebos = ctx.pescaCebos or {}
	local hit = ctx.pescaCebos[k]
	if hit then return hit[1], hit[2] end
	local Dt = ctx.Dt
	local mejor, id = 0, nil
	if Dt and Dt.Objeto then
		-- 1.5.7 (oficios, P8): la tabla de Pesca (D.Cebos), con su bono
		for item, c in pairs(D.Cebos and D.Cebos() or {}) do
			local bono = type(c) == "table" and tonumber(c.bono) or tonumber(c) or 0
			local o = llamar(Dt.Objeto, item)
			local pide = type(o) == "table" and tonumber(o.rango) or 0
			if type(o) == "table" and pide <= k and (bono > mejor or (bono == mejor and id and item < id)) and ctx.compras[item] then
				mejor, id = bono, item
			end
		end
	end
	ctx.pescaCebos[k] = { mejor, id }
	return mejor, id
end

local function posicion()
	local C = N.Cliente
	if C and C.PosicionJugador then
		local ok, c, wx, wy = pcall(C.PosicionJugador)
		if ok and type(wx) == "number" and type(wy) == "number" then return { c = c, wx = wx, wy = wy } end
	end
	return nil
end

---------------------------------------------------------------------------
-- Las aguas: las zonas donde se pesca, con su nivel de Pesca y el de sus criaturas
---------------------------------------------------------------------------

local function nivelesZona(mapa)
	local AM = rawget(_G, "AlfaMundo")
	if type(AM) == "table" and type(AM.NivelesZona) == "function" then
		local ok, lo, hi = pcall(AM.NivelesZona, mapa)
		if ok and type(lo) == "number" then return lo, type(hi) == "number" and hi or lo end
	end
	return nil
end

-- Las zonas de tu facción o en disputa con sus niveles (Recolección); sin Recolección, nil
-- (todas las que Alfa_Mundo sabe). -> { [mapa] = { min, max } } | nil
local function permitidas()
	local AR = rawget(_G, "AlfaRecoleccion")
	if type(AR) == "table" and type(AR.ZonasDeNivel) == "function" then
		local l = llamar(AR.ZonasDeNivel, 1, 100, 500)
		if type(l) == "table" and #l > 0 then
			local t = {}
			for _, z in ipairs(l) do if z.mapa then t[z.mapa] = { min = z.min, max = z.max } end end
			return t
		end
	end
	return nil
end

-- -> { { area, map, nivel, pide, seguro, min, max, objetos = { [item] = % } }, ... }
function Pe.Zonas(ctx)
	if ctx.pescaZonas then return ctx.pescaZonas end
	local Dt, out = ctx.Dt, {}
	ctx.pescaZonas = out
	if not (Dt and Dt.Cada and Dt.Pesca and Dt.MapaDeArea) then return out end
	local por, orden = {}, {}
	llamar(Dt.Cada, "pesca", function(area)
		local p = llamar(Dt.Pesca, area)
		if type(p) ~= "table" then return end
		local zona = p.zona or area
		local z = por[zona]
		if not z then
			z = { area = zona, objetos = {} }
			por[zona] = z
			orden[#orden + 1] = zona
		end
		if area == zona then z.nivel = tonumber(p.nivel) end
		-- (sin la fila de su zona: la Pesca más alta de sus áreas, para no quedarse corto)
		if not z.alto or (tonumber(p.nivel) or 0) > z.alto then z.alto = tonumber(p.nivel) or 0 end
		for _, o in ipairs(p.objetos or {}) do
			if o.id and (z.objetos[o.id] or 0) < (tonumber(o.pct) or 0) then z.objetos[o.id] = tonumber(o.pct) end
		end
	end)
	ctx.ceder()
	local lado = permitidas()
	table.sort(orden)
	for _, zona in ipairs(orden) do
		ctx.ceder()
		local z = por[zona]
		local nivel = z.nivel or z.alto
		local mapa = nivel and llamar(Dt.MapaDeArea, zona)
		if type(mapa) == "number" then
			local lo, hi
			if lado then
				local x = lado[mapa]
				if x then lo, hi = x.min, x.max end
			else
				lo, hi = nivelesZona(mapa)
			end
			if lo then
				z.map, z.nivel, z.min, z.max = mapa, nivel, lo, hi or lo
				z.pide, z.seguro = max(1, nivel), max(1, nivel + 95)
				out[#out + 1] = z
			end
		end
	end
	return out
end

-- Los instructores de pesca y quienes venden la caña, de tu lado, por zona (su mapa).
local function pnjsPesca(ctx)
	if ctx.pescaPnj then return ctx.pescaPnj end
	local t, Dt = {}, ctx.Dt
	ctx.pescaPnj = t
	if not (Dt and Dt.Mundo) then return t end
	local quien, visto = {}, {}
	local function sumar(l) for _, npc in ipairs(l or {}) do if not visto[npc] then visto[npc] = true quien[#quien + 1] = npc end end end
	local of = Dt.Oficio and llamar(Dt.Oficio, Pe.LINEA)
	sumar(type(of) == "table" and of.rangos and of.rangos[1] or nil)
	local f = Dt.FuentesDe and llamar(Dt.FuentesDe, Pe.CANA)
	sumar(type(f) == "table" and f.vende or nil)
	for _, npc in ipairs(quien) do
		ctx.ceder()
		local info = Dt.Info and llamar(Dt.Info, npc)
		local suLado = type(info) == "table" and info.lado or nil
		if not (suLado and ctx.fac and suLado ~= ctx.fac) then
			for _, w in ipairs(llamar(Dt.Mundo, npc) or {}) do
				if w.zona then
					local l = t[w.zona]
					if not l then l = {} t[w.zona] = l end
					l[#l + 1] = { c = w.c, wx = w.wx, wy = w.wy, npc = npc }
				end
			end
		end
	end
	return t
end

-- Dónde pescar en una zona: su banco de peces más cercano a ti o, sin bancos, su instructor o
-- proveedor de pesca. -> { map, x, y (0-100), c, wx, wy, yardas, como = "banco" | "pnj", npc } | nil
function Pe.Lugar(ctx, z)
	if z.lugar ~= nil then return z.lugar or nil end
	local Dt, yo = ctx.Dt, ctx.yo
	local function cerca(lista)
		local mejor, dm
		for _, w in ipairs(lista or {}) do
			local d = (yo and w.c == yo.c) and sqrt((w.wx - yo.wx) ^ 2 + (w.wy - yo.wy) ^ 2) or nil
			if d and (not dm or d < dm) then mejor, dm = w, d
			elseif not mejor then mejor = w end
		end
		return mejor, dm
	end
	z.lugar = false
	if not (Dt and Dt.EnMapa) then return nil end
	local w, d = cerca(Dt.AguaDe and llamar(Dt.AguaDe, z.map) or nil)
	local como = "banco"
	if not w then
		w, d = cerca(pnjsPesca(ctx)[z.map])
		como = "pnj"
	end
	if w then
		local m, x, y = llamar(Dt.EnMapa, w.c, w.wx, w.wy, nil, z.map)
		if m and x and y then
			z.lugar = { map = m, x = x, y = y, c = w.c, wx = w.wx, wy = w.wy, yardas = d, como = como, npc = w.npc }
		end
	end
	return z.lugar or nil
end

-- Lo que tardas en llegar a esa agua (la recta, como AlfaDatos.MasCercano). -> segundos
local function llegar(ctx, z)
	if not ctx.yo then return 0 end
	local l = Pe.Lugar(ctx, z)
	local AD = rawget(_G, "AlfaDatos") or {}
	if l and l.yardas then return l.yardas * (tonumber(AD.RODEO) or 1.25) / (tonumber(AD.A_PIE) or 7) end
	if l and l.c ~= ctx.yo.c then return Pe.SEG_LEJOS end
	return Pe.SEG_LEJOS / 2
end

-- La grada de una zona por tu nivel: 1 de tu nivel, 2 poco abajo, 3 muy abajo (gris), 4 un poco
-- arriba (con cuidado); nil: muy arriba (ni se mira).
function Pe.Grada(z, nivel)
	local lo, hi = z.min or 1, z.max or z.min or 60
	if lo > nivel + 6 then return nil end
	if lo > nivel + 2 then return 4 end
	if hi >= nivel then return 1 end
	if hi >= nivel - 10 then return 2 end
	return 3
end

-- El agua para subir de a hasta b, con tu nivel: de las que pican bien (3 de cada 4, o lo
-- mejor que haya) con el cebo que te venden, la de la mejor grada (de tu nivel primero), con
-- lugar para la flecha si alguna lo tiene, y de esas la que menos tarda (llegar + las capturas
-- entre las que pican).
-- -> { z, pican, sinCebo, grada, seg, bono, cebo, capturas } | nil
function Pe.Elegir(ctx, a, b)
	local zonas = Pe.Zonas(ctx)
	local bono, cebo = Pe.Cebo(ctx, a)
	local e = a + bono
	local nivel = ctx.nivel or 1
	local cands, mejor = {}, 0
	for _, z in ipairs(zonas) do
		local g = Pe.Grada(z, nivel)
		local c = Pe.Pican(e, z.nivel)
		if g and c > 0 then
			cands[#cands + 1] = { z = z, pican = c, sinCebo = Pe.Pican(a, z.nivel), grada = g }
			if c > mejor then mejor = c end
		end
	end
	if #cands == 0 then return nil end
	local umbral = min(Pe.CHANCE_BUENA, mejor) - 1e-9
	local grada = 99
	for _, x in ipairs(cands) do if x.pican >= umbral and x.grada < grada then grada = x.grada end end
	local conLugar = false
	for _, x in ipairs(cands) do
		ctx.ceder()
		if x.pican >= umbral and x.grada == grada and Pe.Lugar(ctx, x.z) then conLugar = true end
	end
	local n = Pe.Capturas(a, b)
	local seg = Pe.SegLance()
	local elegido
	for _, x in ipairs(cands) do
		if x.pican >= umbral and x.grada == grada and (not conLugar or Pe.Lugar(ctx, x.z)) then
			x.seg = llegar(ctx, x.z) + n * seg / x.pican
			if not elegido or x.seg < elegido.seg or (x.seg == elegido.seg and x.z.area < elegido.z.area) then elegido = x end
		end
	end
	if elegido then
		-- (el cebo solo cuenta si con él pican más que sin él)
		if cebo and elegido.pican > elegido.sinCebo then elegido.bono, elegido.cebo = bono, cebo end
		elegido.capturas = n
	end
	return elegido
end

-- ¿Esta agua necesita el cebo? (sin él no pican ni 3 de cada 4)
local function necesitaCebo(el)
	return el ~= nil and el.cebo ~= nil and el.sinCebo < Pe.CHANCE_BUENA - 1e-9
end
Pe.NecesitaCebo = necesitaCebo

---------------------------------------------------------------------------
-- Lo que pica ahí
---------------------------------------------------------------------------

-- Lo que lleva alguna receta de Cocina (de los datos). -> { [item] = true }
local function deCocina(ctx)
	if ctx.pescaCocina then return ctx.pescaCocina end
	local t, Dt = {}, ctx.Dt
	ctx.pescaCocina = t
	if not (Dt and Dt.RecetasDe and Dt.Receta) then return t end
	for _, sid in ipairs(llamar(Dt.RecetasDe, Pe.COCINA) or {}) do
		ctx.ceder()
		local r = llamar(Dt.Receta, sid)
		for _, x in ipairs(type(r) == "table" and r.reactivos or {}) do if x.id then t[x.id] = true end end
	end
	return t
end

-- Lo que más pica en esa agua (hasta 3) y, de eso, lo que se cocina. -> nombres, deCocina
function Pe.LoQuePica(ctx, z)
	local Ofi = Of()
	local l = {}
	for id, pct in pairs(z.objetos or {}) do if pct >= Pe.PCT_PICA then l[#l + 1] = { id = id, pct = pct } end end
	table.sort(l, function(a, b) if a.pct ~= b.pct then return a.pct > b.pct end return a.id < b.id end)
	local cocina = deCocina(ctx)
	local nombres, cocinan = {}, {}
	for i = 1, min(3, #l) do
		local n = Ofi.Tok(ctx, "item", l[i].id)
		nombres[#nombres + 1] = n
		if cocina[l[i].id] then cocinan[#cocinan + 1] = n end
	end
	return nombres, cocinan
end

---------------------------------------------------------------------------
-- Los pasos
---------------------------------------------------------------------------

local function nombrePnj(ctx, npc)
	local Dt = ctx.Dt
	local n = npc and Dt and Dt.Nombre and llamar(Dt.Nombre, "pnj", npc)
	if type(n) == "string" and not N.Secreto(n) and n ~= "" then return n end
	return nil
end

local function decimos(c) return max(1, min(10, floor(c * 10 + 0.5))) end

-- El paso de los cebos de una parte (antes de ir al agua), si esa agua los necesita.
local function pasoCebos(ctx, p, k)
	local Ofi = Of()
	local el = p.el
	local compra = el and el.cebo and ctx.compras[el.cebo]
	-- (una parte que ya pasaste no pide cebos)
	if not (compra and necesitaCebo(el)) or (ctx.rank or 0) >= p.b then return nil end
	local seg = Pe.SegLance()
	local minutos = Pe.Capturas(k, p.b) * seg / el.pican / 60
	-- 1.5.7 (oficios, P8): lo que dura ESE cebo (el atrayente, 5 minutos)
	local dura = (D.MinutosCebo and D.MinutosCebo(el.cebo)) or D.CEBO_MINUTOS or 10
	local cuantos = max(1, ceil(minutos / dura))
	local nombre = Ofi.Tok(ctx, "item", el.cebo)
	local zona = Ofi.Tok(ctx, "zone", el.z.map)
	local nota = format(L["En %s, sin cebo se te escapan muchos: con %s (+%d) pican más o menos %d de cada 10. La flecha te lleva a quien lo vende."],
		zona, nombre, el.bono, decimos(el.pican))
		.. " " .. format(L["Cada uno dura %d minutos en tu caña."], dura)
		.. " " .. N.Plural(cuantos, L["Para esta parte te basta %d."], L["Para esta parte, unos %d."])
	p.cebos = true
	return Ofi.Paso(ctx, p.tramo, format(L["Cebos para %d–%d"], k, p.b), nota,
		{ Ofi.Copiar(ctx, compra, { count = min(cuantos, Pe.CEBOS_TOPE), material = true }) }, p.b)
end

-- El paso de una parte: el agua, la Pesca que pide, lo que pica y cuánto falta.
local function pasoAgua(ctx, p)
	local Ofi = Of()
	local el = p.el
	local k = max(p.a, min(ctx.rank or 0, p.b))
	if not el then
		return Ofi.Paso(ctx, p.tramo, format(L["%s hasta %d"], ctx.skillTok, p.b),
			L["No conozco un agua para tu Pesca y tu nivel: pesca en la orilla más cercana; la Enciclopedia te dice qué pica en cada zona."],
			{ Ofi.MetaHabilidad(ctx, p.b) }, p.b)
	end
	pasoCebos(ctx, p, k)
	local z = el.z
	local zona = Ofi.Tok(ctx, "zone", z.map)
	local lugar = Pe.Lugar(ctx, z)
	local metas, lineas = {}, {}
	if lugar then metas[#metas + 1] = { t = "goto", text = zona, map = lugar.map, x = lugar.x, y = lugar.y, r = 30 } end
	metas[#metas + 1] = Ofi.MetaHabilidad(ctx, p.b)
	-- dónde
	if lugar and lugar.como == "banco" then
		lineas[#lineas + 1] = format(L["La flecha te lleva a un banco de peces de %s: pesca ahí o en el agua de alrededor."], zona)
	elseif lugar then
		-- (sin bancos de peces en los datos: junto a quien enseña pesca o vende la caña)
		local quien = nombrePnj(ctx, lugar.npc)
		lineas[#lineas + 1] = quien and format(L["La flecha te lleva a %s, junto a %s: busca el agua más cercana y pesca ahí."], zona, quien)
			or format(L["La flecha te lleva a %s: busca el agua más cercana y pesca ahí."], zona)
	else
		lineas[#lineas + 1] = format(L["Pesca en el agua de %s."], zona)
	end
	-- la Pesca que pide
	if z.pide > 1 then
		lineas[#lineas + 1] = format(L["Esta agua pide Pesca %d; desde %d no se te escapa ninguno."], z.pide, z.seguro)
	else
		lineas[#lineas + 1] = format(L["Aquí pica algo con cualquier Pesca; desde %d no se te escapa ninguno."], z.seguro)
	end
	if el.pican < 0.95 then
		lineas[#lineas + 1] = format(L["Con tu Pesca pican más o menos %d de cada 10."], decimos(el.pican))
	end
	-- el cebo que ayuda (si no hizo falta su paso)
	if el.cebo and not necesitaCebo(el) and el.sinCebo < 0.95 then
		lineas[#lineas + 1] = format(L["Un cebo ayuda a que no se escapen: %s (+%d)."], Ofi.Tok(ctx, "item", el.cebo), el.bono)
	end
	-- cuánto falta
	local n = ceil(Pe.Capturas(k, p.b) - 0.001)
	if ctx.rank < p.b then
		lineas[#lineas + 1] = p.b <= 75 and format(L["Cuenta con unas %d capturas hasta %d: cada una sube un punto."], n, p.b)
			or format(L["Cuenta con unas %d capturas hasta %d: desde 75 no todas suben un punto."], n, p.b)
	end
	-- lo que pica y sirve
	local nombres, cocinan = Pe.LoQuePica(ctx, z)
	if #nombres > 0 then
		lineas[#lineas + 1] = format(L["Aquí pica sobre todo: %s."], concat(nombres, ", "))
		lineas[#lineas + 1] = #cocinan > 0 and format(L["Para Cocina: %s; lo demás se vende."], concat(cocinan, ", ")) or L["Lo que pesques aquí se vende."]
	end
	return Ofi.Paso(ctx, p.tramo, format(L["Pesca en %s hasta %d"], zona, p.b), concat(lineas, "\n"), metas, p.b)
end

function Pe.Armar(ctx)
	local Ofi = Of()
	ctx.yo = posicion()
	ctx.pescaZonas, ctx.pescaPnj = nil, nil
	-- Artesano: con su misión (Of.MisionRango; los datos de un instructor de Artesano de Pesca
	-- vienen solo de CMaNGOS, y las bases clásicas lo dan con la misión).
	if ctx.Dt then
		local q = Ofi.MisionRango(ctx.Dt, ctx.linea, D.RANGOS[3].tope, ctx)
		if q then ctx.trenes[4] = { t = "accept", quest = q.id, npc = q.inicio[1], mision = true, fin = q.fin and q.fin[1] or nil } end
	end
	-- Aprende Pesca y consigue tu caña.
	local cana = Pe.TieneCana(ctx)
	local h = ctx.compras[Pe.CANA]
	local extra = {}
	if h and not cana then
		extra[1] = Ofi.Copiar(ctx, h, { count = 1, material = true })
		ctx.pidioCana = true
	end
	local r1 = Ofi.PasoRango(ctx, 1, extra, 1)
	local notas = { r1.note }
	if cana then
		notas[#notas + 1] = L["Ya tienes caña: equípala y pesca con el hechizo Pesca."]
	else
		notas[#notas + 1] = format(L["Necesitas %s: la venden los instructores y los proveedores de pesca (la flecha te lleva al más cercano). Equípala y pesca con el hechizo Pesca."],
			Ofi.Tok(ctx, "item", Pe.CANA))
	end
	r1.note = concat(notas, " ")
	-- Las partes: de 25 en 25, partidas en los tramos y donde se aprende cada rango (la misión,
	-- con el tope del rango de antes).
	local cortes, visto = {}, {}
	local function poner(v) if v >= 1 and v <= Ofi.FIN and not visto[v] then visto[v] = true cortes[#cortes + 1] = v end end
	poner(1)
	for v = Pe.PASO, Ofi.FIN, Pe.PASO do poner(v) end
	for _, t in ipairs(D.TRAMOS) do poner(t[2]) end
	local rangoEn = {}
	for r = 2, #D.RANGOS do
		local tren = ctx.trenes[r]
		local en = (tren and tren.mision) and D.RANGOS[r - 1].tope or D.RANGOS[r].desde
		rangoEn[en] = r
		poner(en)
	end
	table.sort(cortes)
	local partes = {}
	for i = 1, #cortes - 1 do
		local a, b = cortes[i], cortes[i + 1]
		local k = max(a, min(ctx.rank or 0, b - 1))
		partes[#partes + 1] = { a = a, b = b, el = Pe.Elegir(ctx, k, b), tramo = Ofi.Tramo(a) }
	end
	-- Las seguidas con la misma agua (y el mismo cebo) en el mismo tramo, sin un rango en medio, van juntas.
	local juntas = {}
	for _, p in ipairs(partes) do
		local u = juntas[#juntas]
		if u and u.b == p.a and u.tramo == p.tramo and not rangoEn[p.a] and u.el and p.el and u.el.z == p.el.z
			and u.el.cebo == p.el.cebo and necesitaCebo(u.el) == necesitaCebo(p.el) then
			u.b = p.b
		else
			juntas[#juntas + 1] = p
		end
	end
	ctx.pescaPartes = juntas
	for _, p in ipairs(juntas) do
		ctx.ceder()
		local r = rangoEn[p.a]
		if r then Ofi.PasoRango(ctx, r, nil, p.tramo) end
		pasoAgua(ctx, p)
	end
	return #ctx.steps > 0
end

---------------------------------------------------------------------------
-- Cuánto te falta (Oficios.lua lo guarda al instalar la guía; Hora.lua lo dice en el
-- rastreador, Hoy y la Biblioteca). -> segundos, { subir, viajes }
---------------------------------------------------------------------------
function Pe.Tiempo(ctx)
	local k = ctx.rank or 0
	local seg = Pe.SegLance()
	local subir, viajes = 0, 0
	local antes
	for _, p in ipairs(ctx.pescaPartes or {}) do
		if p.b > k then
			local c = p.el and p.el.pican or 0.5
			subir = subir + Pe.Capturas(max(p.a, k), p.b) * seg / c
			if p.el and p.el.z ~= antes then
				viajes = viajes + (antes and Pe.SEG_CAMBIO or llegar(ctx, p.el.z))
				antes = p.el.z
			end
			if p.cebos then viajes = viajes + Pe.SEG_VENDEDOR end
		end
	end
	if not ctx.conoce then viajes = viajes + Pe.SEG_RANGO end
	if ctx.pidioCana then viajes = viajes + Pe.SEG_VENDEDOR end
	for r = 2, #D.RANGOS do
		if (ctx.max or 0) < D.RANGOS[r].tope then
			local tren = ctx.trenes and ctx.trenes[r]
			viajes = viajes + ((tren and tren.mision) and Pe.SEG_MISION or Pe.SEG_RANGO)
		end
	end
	return subir + viajes, { subir = subir, viajes = viajes }
end

---------------------------------------------------------------------------
-- El agua depende de tu nivel: al subir de nivel, la guía de Pesca abierta se rehace.
---------------------------------------------------------------------------
function Pe.AlSubirNivel(enFondo)
	local G = M.Guia
	local a = G and G.Actual and G.Actual()
	local Ofi = Of()
	if not (a and Ofi and Ofi.LineaDe(a.id) == Pe.LINEA) then return false end
	if InCombatLockdown and InCombatLockdown() then
		N.FueraDeCombate("rutas.pescaNivel", function() Pe.AlSubirNivel(enFondo) end)
		return false
	end
	return Ofi.Rehacer(Pe.LINEA, enFondo)
end
N.Evento("PLAYER_LEVEL_UP", function()
	if N.UnaSiNo then
		N.UnaSiNo("rutas.pescaNivel", 2, function() Pe.AlSubirNivel(true) end, { fueraDeCombate = true })
	else
		Pe.AlSubirNivel(true)
	end
end)
