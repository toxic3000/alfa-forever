-- Alfa - Rutas: las guías de oficios de recolección (Minería, Herboristería,
-- Desuello). toxic3000 / La Jauría. GPL-3.0. 1.3.9.
--
-- Minería y Herboristería, con los nodos de Recolección (sus datos propios): cada
-- tramo se parte donde aparece un recurso nuevo y donde se aprende un rango;
-- en cada parte, los nodos que te dan puntos (naranja o amarillo, si no hay,
-- verdes), la mejor zona para tu facción y tu nivel (AlfaRecoleccion.Zonas:
-- puntos y densidad) y una vuelta por sus lugares con más nodos. Las partes
-- seguidas con la misma zona se juntan en un solo paso.
-- Desuello (y las otras dos si Recolección no está): por tramos, con el nivel
-- de las bestias que te dan puntos y las zonas de ese nivel (Alfa_Mundo).
-- Los instructores de cada rango y la herramienta salen de los datos de Alfa
-- (Oficios.lua, leerPropios).

local ADDON, M = ...
local L, N = M.L, M.N
local D = M.OficiosDatos
local J = {}
M.OficiosJuntar = J

local ipairs, pairs, type, floor, max, min, format, concat = ipairs, pairs, type, math.floor, math.max, math.min, string.format, table.concat
local sqrt = math.sqrt

local PUNTOS_RUTA = 12  -- lugares de la vuelta
local CELDA = 0.07      -- tamaño de un lugar (del mapa, 0-1)

local function Of() return M.OficiosGuia end

-- Los colores de un nodo: mínimo, amarillo, verde, gris.
local function colores(gr)
	local n = gr.niveles or {}
	local a = n[1] or 1
	return a, n[2] or a + 25, n[3] or a + 50, n[4] or a + 100
end

-- Cuánto vale un nodo con habilidad h: naranja 1, amarillo 0,8, verde 0,3, gris 0.
local function valor(gr, h)
	local a, y, g, gris = colores(gr)
	if h < a then return 0 end
	if h < y then return 1 end
	if h < g then return 0.8 end
	if h < gris then return 0.3 end
	return 0
end
J.Valor = valor

local function datosRecoleccion()
	local AR = rawget(_G, "AlfaRecoleccion")
	if type(AR) ~= "table" or type(AR.Datos) ~= "function" or type(AR.Zonas) ~= "function" then return nil end
	local ok, d = pcall(AR.Datos)
	if not ok or type(d) ~= "table" or type(d.grupos) ~= "table" or type(d.base) ~= "table" then return nil end
	d.api = AR
	return d
end

-- Los nodos clásicos (con sus cuatro colores) de un tipo.
local function grupos(d, tipo)
	local out = {}
	for _, gr in ipairs(d.grupos) do
		if gr.tipo == tipo and type(gr.niveles) == "table" and #gr.niveles == 4 and gr.niveles[1] < 300 then out[#out + 1] = gr end
	end
	return out
end

-- La vuelta por los lugares con más nodos de esas claves en la zona.
local function vuelta(d, claves, mapa)
	local celdas, lista = {}, {}
	for _, gr in ipairs(d.grupos) do
		if claves[gr.clave] then
			for _, oid in ipairs(gr.ids) do
				local xy = d.base[oid] and d.base[oid][mapa]
				if type(xy) == "string" and d.puntosDe then xy = d.puntosDe(xy) end
				if type(xy) == "table" then
					for i = 1, #xy - 1, 2 do
						local x, y = xy[i], xy[i + 1]
						local k = floor(x / CELDA) * 1000 + floor(y / CELDA)
						local c = celdas[k]
						if not c then
							c = { x = 0, y = 0, n = 0, por = {} }
							celdas[k] = c
							lista[#lista + 1] = c
						end
						c.x, c.y, c.n = c.x + x, c.y + y, c.n + 1
						c.por[gr.clave] = (c.por[gr.clave] or 0) + 1
					end
				end
			end
		end
	end
	table.sort(lista, function(a, b) return a.n > b.n end)
	local elegidos = {}
	for i = 1, min(PUNTOS_RUTA, #lista) do
		local c = lista[i]
		c.x, c.y = c.x / c.n, c.y / c.n
		local mejor, mn = nil, 0
		for clave, n in pairs(c.por) do if n > mn or (n == mn and clave < mejor) then mejor, mn = clave, n end end
		c.clave = mejor
		elegidos[#elegidos + 1] = c
	end
	-- Vecino más cercano desde el lugar con más nodos: una vuelta corta.
	local orden, usado = {}, {}
	if #elegidos > 0 then
		orden[1], usado[1] = elegidos[1], true
		for _ = 2, #elegidos do
			local ult = orden[#orden]
			local j, dmin = nil, math.huge
			for k, c in ipairs(elegidos) do
				if not usado[k] then
					local dx, dy = c.x - ult.x, c.y - ult.y
					local dd = dx * dx + dy * dy
					if dd < dmin then j, dmin = k, dd end
				end
			end
			usado[j] = true
			orden[#orden + 1] = elegidos[j]
		end
	end
	local total = 0
	for _, c in ipairs(lista) do total = total + c.n end
	return orden, total
end
J.Vuelta = vuelta

local function nombreNodo(d, gr)
	local idx
	for i, g in ipairs(d.grupos) do if g == gr then idx = i break end end
	if idx and type(d.nombre) == "function" then
		local ok, n = pcall(d.nombre, idx)
		if ok and type(n) == "string" then return n end
	end
	return N.espanol and gr.es or gr.en
end

-- Los cortes de los tramos: inicio, rangos, recursos nuevos, fin.
local function cortes(lista)
	local c, visto = {}, {}
	local function poner(v)
		if v >= 1 and v <= 300 and not visto[v] then visto[v] = true c[#c + 1] = v end
	end
	poner(1)
	for _, t in ipairs(D.TRAMOS) do poner(t[2]) end
	for _, v in ipairs(D.CORTES_RANGO) do poner(v) end
	for _, gr in ipairs(lista) do poner(gr.niveles[1]) end
	table.sort(c)
	return c
end

-- Nodos esperados de a a b (un punto por nodo naranja, menos en amarillo y verde).
local function nodosEsperados(lista, a, b)
	local n = 0
	for h = a, b - 1 do
		local v = 0
		for _, gr in ipairs(lista) do v = max(v, valor(gr, h)) end
		n = n + (v > 0 and 1 / v or 1)
	end
	return floor(n * 1.15 + 0.5)
end

local function textoColores(d, gr)
	local _, y, g, gris = colores(gr)
	return format(L["%s (naranja hasta %d, amarillo hasta %d, verde hasta %d)"], nombreNodo(d, gr), y, g, gris)
end

---------------------------------------------------------------------------
-- Con Recolección: zonas y vueltas propias
---------------------------------------------------------------------------

local function conRecoleccion(ctx, d)
	local Ofi = Of()
	local o = ctx.of
	local lista = grupos(d, o.recurso)
	if #lista == 0 then return false end
	local c = cortes(lista)
	-- Las partes finas, cada una con su zona.
	local partes = {}
	local fondo = ctx.enFondo and ctx.ceder or nil
	for i = 1, #c - 1 do
		ctx.ceder()
		local a, b = c[i], c[i + 1]
		local mid = (a + b) / 2
		local buenos, verdes = {}, {}
		for _, gr in ipairs(lista) do
			if gr.niveles[1] <= a then
				local v = valor(gr, mid)
				if v >= 0.8 then buenos[#buenos + 1] = gr elseif v > 0 then verdes[#verdes + 1] = gr end
			end
		end
		local usar = #buenos > 0 and buenos or verdes
		if #usar > 0 then
			local claves = {}
			for _, gr in ipairs(usar) do claves[#claves + 1] = gr.clave end
			-- (1.7.2: en el fondo, por pedazos y sin pcall: no se cede desde dentro de uno)
			local ok, zonas = true, nil
			local pide = { claves = claves, nivel = ctx.nivel, faccion = ctx.fac, ceder = fondo }
			if fondo then zonas = d.api.Zonas(pide) else ok, zonas = pcall(d.api.Zonas, pide) end
			local z = ok and type(zonas) == "table" and zonas[1] or nil
			-- 1.5.5 (PL13, con lo del equipo E): nunca una zona sin lugares en la base de
			-- Recolección («Da la vuelta por los 0 lugares», sin flecha): la primera que sí tiene.
			if z and type(d.api.ZonaConLugares) == "function" then
				local set = {}
				for _, k in ipairs(claves) do set[k] = true end
				local okZ, zz = true, nil
				local busca = { zonas = zonas, tipo = o.recurso, set = set, ceder = fondo }
				if fondo then zz = d.api.ZonaConLugares(nil, busca) else okZ, zz = pcall(d.api.ZonaConLugares, nil, busca) end
				if okZ and type(zz) == "table" and zz.mapa then z = zz end
			end
			if z then
				local otra
				for _, x in ipairs(zonas) do if x.mapa ~= z.mapa then otra = x break end end
				partes[#partes + 1] = { a = a, b = b, grupos = usar, claves = claves, zona = z, otra = otra, tramo = Ofi.Tramo(a) }
			end
		end
	end
	if #partes == 0 then return false end
	ctx.partesJuntar = partes
	-- Juntar las seguidas con la misma zona dentro del mismo tramo (sin pasar un rango).
	local rangoEn = {}
	for r, rg in ipairs(D.RANGOS) do if r > 1 then rangoEn[rg.desde] = r end end
	local juntas = {}
	for _, p in ipairs(partes) do
		local u = juntas[#juntas]
		if u and u.zona.mapa == p.zona.mapa and u.tramo == p.tramo and u.b == p.a and not rangoEn[p.a] then
			u.b = p.b
			local hay = {}
			for _, gr in ipairs(u.grupos) do hay[gr] = true end
			for _, gr in ipairs(p.grupos) do if not hay[gr] then u.grupos[#u.grupos + 1] = gr u.claves[#u.claves + 1] = gr.clave end end
		else
			juntas[#juntas + 1] = p
		end
	end
	-- Los pasos.
	local herramienta = o.herramienta and ctx.compras[o.herramienta]
	local extra = {}
	if herramienta then extra[1] = Ofi.Copiar(ctx, herramienta, { count = 1 }) end
	local r1 = Ofi.PasoRango(ctx, 1, extra)
	local notas = { r1.note }
	if o.herramienta then notas[#notas + 1] = format(L["Necesitas %s en tus bolsas: sin ella no puedes."], Ofi.Tok(ctx, "item", o.herramienta)) end
	if o.buscar then notas[#notas + 1] = format(L["Enciende %s (libro de hechizos, pestaña General) para ver los nodos en el minimapa."], Ofi.Tok(ctx, "spell", o.buscar)) end
	r1.note = concat(notas, " ")
	for _, p in ipairs(juntas) do
		ctx.ceder()
		local r = rangoEn[p.a]
		if r then Ofi.PasoRango(ctx, r) end
		local set = {}
		for _, k in ipairs(p.claves) do set[k] = true end
		local orden = vuelta(d, set, p.zona.mapa)
		ctx.ceder()
		local metas = {}
		local principal = p.grupos[1]
		for _, cel in ipairs(orden) do
			local gr
			for _, g in ipairs(p.grupos) do if g.clave == cel.clave then gr = g end end
			metas[#metas + 1] = { t = "goto", text = nombreNodo(d, gr or principal), map = p.zona.mapa,
				x = floor(cel.x * 1000 + 0.5) / 10, y = floor(cel.y * 1000 + 0.5) / 10, r = 30 }
		end
		metas[#metas + 1] = Ofi.MetaHabilidad(ctx, p.b)
		local nombres = {}
		for _, gr in ipairs(p.grupos) do nombres[#nombres + 1] = textoColores(d, gr) end
		local lineas = {
			format(L["Dan puntos aquí: %s."], concat(nombres, "; ")),
			format(L["Da la vuelta por los %d lugares y recoge todo lo que veas hasta %s %d: cuenta con unos %d nodos."], #orden, ctx.skillTok, p.b, nodosEsperados(p.grupos, p.a, p.b)),
		}
		local motivo = d.api.Motivo and d.api.Motivo(p.zona, { claves = p.claves })
		if type(motivo) == "string" then lineas[#lineas + 1] = motivo end
		if o.forja then lineas[#lineas + 1] = L["Cuando se llenen tus bolsas, funde en una forja: también sube Minería."] end
		if p.otra and p.otra.mapa ~= p.zona.mapa then lineas[#lineas + 1] = format(L["Otra buena opción: %s."], Ofi.Tok(ctx, "zone", p.otra.mapa)) end
		Ofi.Paso(ctx, p.tramo, format(L["%s hasta %d"], nombreNodo(d, principal), p.b), concat(lineas, "\n"), metas, p.b)
	end
	return true
end

---------------------------------------------------------------------------
-- Por tramos (Desuello, o Minería y Herboristería sin Recolección)
---------------------------------------------------------------------------

-- Zonas de tu continente con criaturas de ese nivel (Alfa_Mundo: los niveles de
-- cada zona, de los datos de Alfa o del juego). -> { uiMapID, ... } (hasta 2)
local function zonasDeNivel(nivel)
	local AM = rawget(_G, "AlfaMundo")
	local Cm = rawget(_G, "C_Map")
	if not (type(AM) == "table" and type(AM.NivelesZona) == "function" and type(Cm) == "table"
		and Cm.GetBestMapForUnit and Cm.GetMapInfo and Cm.GetMapChildrenInfo) then return {} end
	local ok, mapa = pcall(Cm.GetBestMapForUnit, "player")
	mapa = ok and N.LeerNumero(mapa) or nil
	-- (sube hasta el continente)
	local cont
	for _ = 1, 6 do
		if not mapa then break end
		local okI, info = pcall(Cm.GetMapInfo, mapa)
		if not (okI and type(info) == "table") then break end
		if info.mapType == 2 then cont = mapa break end
		mapa = info.parentMapID
	end
	if not cont then return {} end
	local okH, hijos = pcall(Cm.GetMapChildrenInfo, cont, 3, true)
	local out = {}
	for _, z in ipairs(okH and type(hijos) == "table" and hijos or {}) do
		local okN, lo, hi = pcall(AM.NivelesZona, z.mapID)
		if okN and type(lo) == "number" and type(hi) == "number" and nivel >= lo and nivel <= hi then
			out[#out + 1] = { mapa = z.mapID, centro = math.abs((lo + hi) / 2 - nivel) }
		end
	end
	table.sort(out, function(a, b) if a.centro ~= b.centro then return a.centro < b.centro end return a.mapa < b.mapa end)
	local l = {}
	for i = 1, min(2, #out) do l[i] = out[i].mapa end
	return l
end
J.ZonasDeNivel = zonasDeNivel

-- 1.5.5 (PL14): las zonas con bestias de nivel a..b para tu facción (Recolección:
-- AlfaRecoleccion.ZonasDeNivel mira la facción de cada zona); sin Recolección, las de
-- tu continente (Alfa_Mundo), como antes. -> { uiMapID, ... } (hasta 2)
function J.ZonasBestias(ctx, a, b)
	local AR = rawget(_G, "AlfaRecoleccion")
	if type(AR) == "table" and type(AR.ZonasDeNivel) == "function" then
		local ok, l = pcall(AR.ZonasDeNivel, a, b, 2)
		if ok and type(l) == "table" and #l > 0 then
			local out = {}
			for i = 1, min(2, #l) do out[i] = l[i].mapa end
			return out
		end
	end
	return zonasDeNivel(b - 2)
end

function J.HaySubirDesuello()
	local AR = rawget(_G, "AlfaRecoleccion")
	return type(AR) == "table" and type(AR.SubirDesuello) == "function"
end

local function porTramos(ctx)
	local Ofi = Of()
	local o = ctx.of
	local herramienta = o.herramienta and ctx.compras[o.herramienta]
	local extra = {}
	if herramienta then extra[1] = Ofi.Copiar(ctx, herramienta, { count = 1 }) end
	local r1 = Ofi.PasoRango(ctx, 1, extra)
	if o.herramienta then r1.note = r1.note .. " " .. format(L["Necesitas %s en tus bolsas: sin ella no puedes."], Ofi.Tok(ctx, "item", o.herramienta)) end
	-- Partes: cada tramo, partido donde se aprende un rango (50, 125, 200).
	local cortes = { 1 }
	for _, c in ipairs(D.CORTES_RANGO) do cortes[#cortes + 1] = c end
	for _, t in ipairs(D.TRAMOS) do cortes[#cortes + 1] = t[2] end
	table.sort(cortes)
	local rangoEn = {}
	for r, rg in ipairs(D.RANGOS) do if r > 1 then rangoEn[rg.desde] = r end end
	local hay = false
	local ultimo
	for i = 1, #cortes - 1 do
		local desde, hasta = cortes[i], cortes[i + 1]
		ctx.ceder()
		if hasta > desde and desde ~= ultimo then
			ultimo = desde
			local r = rangoEn[desde]
			if r then Ofi.PasoRango(ctx, r) end
			local metas = { Ofi.MetaHabilidad(ctx, hasta) }
			local lineas = {}
			local nv
			if o.clave == "desuello" then
				nv = D.NivelDesollar(desde)
				local bajo = max(1, nv - 5)
				local cueros = {}
				for _, it in ipairs(D.CUEROS[Ofi.Tramo(desde)] or {}) do cueros[#cueros + 1] = Ofi.Tok(ctx, "item", it) end
				lineas[1] = format(L["Con %d puedes desollar bestias hasta nivel %d: las de nivel %d a %d te dan más puntos."], desde, nv, bajo, nv)
				lineas[2] = L["Mata y desuella toda bestia con piel de tu camino: cada desuello en naranja o amarillo es un punto."]
				if #cueros > 0 then lineas[3] = format(L["Sale: %s."], concat(cueros, ", ")) end
				-- 1.5.5 (PL14): «Subir Desuello» de Recolección elige las criaturas que te dan
				-- puntos, de tu facción y cerca de ti, y la flecha te lleva por sus cotos.
				if J.HaySubirDesuello() then lineas[#lineas + 1] = L["«Subir Desuello» te lleva por los cotos de tu nivel y de tu facción: tócalo bajo el rastreador o escribe /alfa recoleccion subir desuello."] end
			else
				lineas[1] = format(L["Da la vuelta por los puntos y recoge todo lo que veas hasta %s %d."], ctx.skillTok, hasta)
				if o.forja then lineas[2] = L["Cuando se llenen tus bolsas, funde en una forja: también sube Minería."] end
			end
			-- 1.5.5 (PL14): las zonas, de tu facción (o en disputa): antes la Alianza leía
			-- «Claros de Tirisfal» y «Bosque de Argénteos».
			local zonas = nv and J.ZonasBestias(ctx, max(1, nv - 5), nv) or {}
			if #zonas > 0 then
				local nombres = {}
				for k, z in ipairs(zonas) do nombres[k] = Ofi.Tok(ctx, "zone", z) end
				lineas[#lineas + 1] = format(L["Bestias de ese nivel, por ejemplo en %s."], concat(nombres, ", "))
			end
			local titulo = o.clave == "desuello" and format(L["Bestias hasta %d"], hasta) or format(L["%s hasta %d"], ctx.skillTok, hasta)
			Ofi.Paso(ctx, Ofi.Tramo(hasta - 1), titulo, concat(lineas, "\n"), metas, hasta)
			hay = true
		end
	end
	return hay
end

function J.Armar(ctx)
	local d = ctx.of.recurso and datosRecoleccion()
	if d then
		-- (1.7.2: la base de puntos, en su propio pedazo: es un paquete y no se parte)
		local AR = rawget(_G, "AlfaRecoleccion")
		if ctx.enFondo and AR.CargarBase then ctx.ceder(true) AR.CargarBase() end
		ctx.ceder(true)
	end
	if d and conRecoleccion(ctx, d) then return true end
	ctx.steps = {}
	return porTramos(ctx)
end

---------------------------------------------------------------------------
-- 1.5.5 (PL4): cuánto te falta de la guía, en segundos: los nodos que aún te faltan
-- (los que pide cada parte desde tu habilidad, por su color) por lo que tardas en
-- cada uno (tu ritmo de Recolección en ese tipo, o un minuto); Desuello, cada punto
-- por lo que tarda una bestia (matarla y desollarla); y los rangos que faltan.
-- -> segundos, { subir, viajes }
---------------------------------------------------------------------------
J.SEG_NODO = 60       -- un nodo, con el camino (sin tu ritmo medido)
J.SEG_DESOLLAR = 45   -- una bestia: matarla y desollarla
J.SEG_RANGO = 300     -- ir a aprender un rango

function J.Tiempo(ctx)
	local Ofi = Of()
	local k = ctx.rank or 0
	local subir, viajes = 0, 0
	local segNodo = J.SEG_NODO
	local AR = rawget(_G, "AlfaRecoleccion")
	if ctx.of.recurso and type(AR) == "table" and type(AR.Ritmo) == "function" then
		local ok, s = pcall(AR.Ritmo, ctx.of.recurso)
		if ok and type(s) == "number" and s > 0 then segNodo = s end
	end
	if ctx.partesJuntar then
		for _, p in ipairs(ctx.partesJuntar) do
			if p.b > k then subir = subir + nodosEsperados(p.grupos, max(p.a, k), p.b) * segNodo end
		end
	else
		-- (Desuello: unos 1,2 desuellos por punto, entre lo naranja y lo amarillo)
		local por = ctx.of.clave == "desuello" and J.SEG_DESOLLAR or segNodo
		subir = max(0, Ofi.FIN - k) * 1.2 * por
	end
	for r = 2, #D.RANGOS do
		if (ctx.max or 0) < D.RANGOS[r].tope then viajes = viajes + J.SEG_RANGO end
	end
	return subir + viajes, { subir = subir, viajes = viajes }
end
