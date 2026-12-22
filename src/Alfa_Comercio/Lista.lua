-- Alfa - Comercio: tu lista de compras (toxic3000 / La Jauría). GPL-3.0. 1.2.9.
--
-- Para una receta o una meta: los materiales, cuántos tienes (bolsas y banco,
-- con los datos de Alfa_Bolsas), cuántos te faltan y de dónde sale cada uno
-- (el Codex del motor: lo venden, botín, se recoge, se fabrica...). Las
-- palomitas cambian solas mientras juntas (BAG_UPDATE_DELAYED) y, si quieres,
-- un aviso cuando completas un material o toda la lista (comercio.listaAviso).
-- La lista es de cada personaje: N.DatosPersonaje("comercio").lista.
--
-- Qué necesita una meta (Li.Receta):
--   1. una receta que conoce este personaje (Recetas.lua, leída del juego);
--   2. la guía de oficios (OficiosDatos.lua);
--   3. si nadie la fabrica, la meta es juntar ese objeto.
--
--   AlfaComercio.Lista.Agregar(itemID, cantidad) -> true | false   (para la Enciclopedia y los demás)
--   AlfaComercio.Lista.AgregarOficio(línea) -> true | false        (lo que falta para subir un oficio)
--   AlfaComercio.Lista.Quitar(i), .Vaciar(), .Metas(), .Materiales(), .Completa()
--   Li.Donde(id) -> «lo venden · botín de criaturas» | nil
--   Li.Datos(cargar) -> AlfaDatos | nil   (1.5.0: los datos de Alfa, cargados fuera de combate)
--   Li.Llevar(tipo, id) -> bool           (1.5.0: la flecha al lugar más cercano de donde sale)

local _, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = M.L

local type, pairs, ipairs, floor, max, min, ceil, format, tostring = type, pairs, ipairs, math.floor, math.max, math.min, math.ceil, string.format, tostring

local Li = {}
M.Lista = Li

local MAX_METAS = 20

local function datos()
	local d = N.DatosPersonaje(M.ID)
	d.lista = type(d.lista) == "table" and d.lista or {}
	local l = d.lista
	l.metas = type(l.metas) == "table" and l.metas or {}
	return l
end

-- El nombre si ya se sabe; si no, nil y se le pide al juego.
local function nombreSabido(id)
	local n = N.Cliente.NombreObjeto(id)
	if type(n) == "string" and n ~= "" then return n end
	local X = rawget(_G, "AlfaDatos")
	if type(X) == "table" and X.Nombre then
		local ok, nombre = pcall(X.Nombre, "objeto", id)
		if ok and type(nombre) == "string" and nombre ~= "" then return nombre end
	end
	N.Cliente.PedirObjeto(id)
	return nil
end
M.NombreSabido = nombreSabido
local function nombreObjeto(id) return nombreSabido(id) or format(L["Objeto %s"], tostring(id)) end
M.NombreObjeto = nombreObjeto

---------------------------------------------------------------------------
-- Qué se necesita para una meta
---------------------------------------------------------------------------

-- -> reactivos { id, cantidad, ... } por vez, rinde por vez, origen ("receta" | "guia") | nil
function Li.Receta(id)
	if type(id) ~= "number" then return nil end
	if M.TodasLasRecetas then
		local ok, todas = pcall(M.TodasLasRecetas)
		if ok and type(todas) == "table" then
			local otra
			for _, e in ipairs(todas) do
				local rec = e.rec
				if type(rec) == "table" and rec.o == id and type(rec.r) == "table" then
					if e.propio then return rec.r, rec.q or 1, "receta" end
					otra = otra or rec
				end
			end
			if otra then return otra.r, otra.q or 1, "receta" end
		end
	end
	local G = M.OFICIOS_GUIA
	for _, linea in ipairs(G.ORDEN) do
		for _, p in ipairs(G[linea].pasos) do
			if p.o == id and p.r then return p.r, 1, "guia" end
		end
	end
	return nil
end

local function cambio()
	M.Cambio()
	N.Emitir("ALFA_COMERCIO_LISTA")
end

-- Lo que ya está listo, sin avisos (al cambiar la lista o al entrar).
local foto

function Li.Agregar(id, cantidad)
	id = tonumber(id)
	cantidad = floor(tonumber(cantidad) or 1)
	if not id or id <= 0 then return false end
	if cantidad < 1 then cantidad = 1 end
	local l = datos()
	-- La misma meta otra vez: se suma.
	for _, m in ipairs(l.metas) do
		if m.id == id and not m.oficio then
			m.n = min(1000, (m.n or 1) + cantidad)
			foto(l)
			cambio()
			return true
		end
	end
	if #l.metas >= MAX_METAS then
		N.Imprimir(L["Tu lista ya tiene 20 metas: termina o quita alguna primero."])
		return false
	end
	local r, q = Li.Receta(id)
	local m = { id = id, n = min(1000, cantidad), t = M.Ahora() }
	if r then m.r, m.q = r, q or 1 end
	l.metas[#l.metas + 1] = m
	foto(l)
	cambio()
	return true
end

-- Lo que falta para subir un oficio desde tu habilidad hasta 300.
-- 1.3.8: meta (opcional): solo hasta esa habilidad (tu tope de ahora, por ejemplo).
function Li.AgregarOficio(linea, meta)
	local G = M.OFICIOS_GUIA
	if not G[linea] or G[linea].tipo ~= "crear" then return false end
	local rank = M.Oficios.Habilidad(linea) or 0
	meta = tonumber(meta)
	if meta and (meta >= 300 or meta <= rank) then meta = nil end
	local faltan = M.Oficios.Faltan(linea, rank, meta)
	local r = {}
	for _, x in ipairs(faltan) do
		r[#r + 1] = x.id
		r[#r + 1] = x.necesita
	end
	if #r == 0 then return false end
	local l = datos()
	for i, m in ipairs(l.metas) do
		if m.oficio == linea then table.remove(l.metas, i) break end
	end
	if #l.metas >= MAX_METAS then
		N.Imprimir(L["Tu lista ya tiene 20 metas: termina o quita alguna primero."])
		return false
	end
	l.metas[#l.metas + 1] = { oficio = linea, n = 1, r = r, q = 1, total = true, desde = rank, hasta = meta, t = M.Ahora() }
	foto(l)
	cambio()
	return true
end

-- 1.4.0 (plan 31): «Comprar lo que falta» de un tramo de una guía de oficio
-- de Alfa (Alfa_Rutas/OficiosComprar.lua). lista = { { id, n }, ... }: lo que
-- pide el tramo de cada material (lo que ya tienes se descuenta solo).
-- Reemplaza la meta de ese oficio. -> true | false
function Li.AgregarCompras(linea, lista, hasta)
	linea = tonumber(linea)
	if not linea or type(lista) ~= "table" then return false end
	local r = {}
	for _, x in ipairs(lista) do
		local id, n = tonumber(x.id or x[1]), tonumber(x.n or x[2])
		if id and n and n > 0 then
			r[#r + 1] = id
			r[#r + 1] = ceil(n)
		end
	end
	if #r == 0 then return false end
	local l = datos()
	for i, m in ipairs(l.metas) do
		if m.oficio == linea then table.remove(l.metas, i) break end
	end
	if #l.metas >= MAX_METAS then
		N.Imprimir(L["Tu lista ya tiene 20 metas: termina o quita alguna primero."])
		return false
	end
	l.metas[#l.metas + 1] = { oficio = linea, n = 1, r = r, q = 1, total = true, hasta = tonumber(hasta), guia = true, t = M.Ahora() }
	foto(l)
	cambio()
	return true
end

function Li.Quitar(i)
	local l = datos()
	if not l.metas[i] then return false end
	table.remove(l.metas, i)
	foto(l)
	cambio()
	return true
end

function Li.Vaciar()
	local l = datos()
	l.metas = {}
	l.listos = nil
	cambio()
end

function Li.Metas() return datos().metas end

function Li.NombreMeta(m)
	if m.oficio then
		if m.hasta then return format(L["Subir %s a %d"], M.Oficios.Nombre(m.oficio), m.hasta) end
		return format(L["Subir %s"], M.Oficios.Nombre(m.oficio))
	end
	return nombreObjeto(m.id)
end

-- Cuántas veces se fabrica una meta.
local function veces(m)
	if m.total then return 1 end
	local q = tonumber(m.q) or 1
	if q <= 0 then q = 1 end
	return ceil((m.n or 1) / q)
end

-- -> { { id, necesita, tienes, otros, faltan, listo }, ... }, listos, total
-- 1.3.8: otros = lo que tienen tus otros personajes (bolsas, banco y equipo:
-- ListaCuenta.lua); con comercio.listaCuenta se descuenta de lo que falta.
function Li.Materiales()
	local t, orden = {}, {}
	for _, m in ipairs(datos().metas) do
		local r = type(m.r) == "table" and m.r or { m.id, 1 }
		local v = m.r and veces(m) or (m.n or 1)
		for i = 1, #r, 2 do
			local id, q = r[i], r[i + 1]
			if type(id) == "number" and type(q) == "number" then
				if not t[id] then orden[#orden + 1] = id end
				t[id] = (t[id] or 0) + q * v
			end
		end
	end
	local out, listos = {}, 0
	for _, id in ipairs(orden) do
		local necesita = ceil(t[id])
		local tienes = M.Tienes(id)
		local otros = M.TienesOtros and M.TienesOtros(id) or 0
		local faltan = max(0, necesita - tienes - otros)
		if faltan == 0 then listos = listos + 1 end
		out[#out + 1] = { id = id, necesita = necesita, tienes = tienes, otros = otros, faltan = faltan, listo = faltan == 0 }
	end
	-- Lo que falta primero, luego lo listo.
	table.sort(out, function(a, b)
		if a.listo ~= b.listo then return b.listo end
		return a.faltan > b.faltan
	end)
	return out, listos, #out
end

function Li.Completa()
	local mats, listos, total = Li.Materiales()
	return total > 0 and listos == total
end

-- Lo que cuesta comprar lo que falta (con los precios que conoces).
function Li.Costo(mats)
	local total, completo = 0, true
	for _, x in ipairs(mats or {}) do
		if x.faltan > 0 then
			-- 1.4.9 (C58): con la escalera de subastas, no todo al precio más bajo.
			local c = M.CostoDeN and M.CostoDeN(x.id, x.faltan) or nil
			if not c then
				local u = M.CostoCompra(x.id)
				c = u and u * x.faltan or nil
			end
			if c then total = total + c else completo = false end
		end
	end
	return total, completo
end

---------------------------------------------------------------------------
-- De dónde sale cada cosa (el Codex del motor; se carga al ver la lista)
---------------------------------------------------------------------------

local donde = {}

-- 1.5.0: los datos de Alfa (AlfaDatos), en lugar del Codex del motor. Nunca
-- se cargan en combate. -> AlfaDatos | nil
function Li.Datos(cargar)
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) ~= "table" then return nil end
	if AD.Listo and AD.Listo() then return AD end
	if not cargar or (InCombatLockdown and InCombatLockdown()) or not AD.Cargar then return nil end
	local ok, si = pcall(AD.Cargar)
	return ok and si and AD or nil
end

-- De dónde sale (lo venden, botín de criaturas, se recoge en el mundo y, con
-- el catálogo de objetos cargado, si se fabrica o lo da una misión).
function Li.Donde(id)
	if donde[id] ~= nil then return donde[id] or nil end
	local AD = Li.Datos(false)
	if not (AD and AD.Fuentes) then return nil end
	local ok, f = pcall(AD.Fuentes, id)
	f = ok and type(f) == "table" and f or nil
	local mas = AD.ObjetosListos and AD.ObjetosListos() and AD.FuentesDe and select(2, pcall(AD.FuentesDe, id)) or nil
	if type(mas) ~= "table" then mas = nil end
	if not f and not mas then
		donde[id] = false
		return nil
	end
	local partes = {}
	if (f and #f.vende > 0) or (mas and #mas.vende > 0) then partes[#partes + 1] = L["lo venden"] end
	if mas and #(mas.fabrica or {}) > 0 then partes[#partes + 1] = L["se fabrica"] end
	if (f and #f.pnj > 0) or (mas and #mas.pnj > 0) then partes[#partes + 1] = L["botín de criaturas"] end
	if (f and #f.obj > 0) or (mas and #mas.obj > 0) then partes[#partes + 1] = L["se recoge en el mundo"] end
	if mas and (#(mas.mision or {}) > 0 or #(mas.elegir or {}) > 0) then partes[#partes + 1] = L["recompensa de misión"] end
	while #partes > 3 do partes[#partes] = nil end
	local texto = #partes > 0 and table.concat(partes, " \194\183 ") or false
	donde[id] = texto
	return texto or nil
end

-- La flecha al lugar más cercano de un PNJ (ref > 0) o un objeto del mundo (ref < 0).
local function alMasCercano(AD, ref, etiqueta)
	local ok, lugares = pcall(AD.Lugares, ref)
	if not ok or type(lugares) ~= "table" or #lugares == 0 then return false end
	local Cl = N.Cliente
	local c, x, y
	if Cl and Cl.PosicionJugador then c, x, y = Cl.PosicionJugador() end
	local mejor, dm
	for _, l in ipairs(lugares) do
		local d = (c and l.c == c and l.wx and x) and ((l.wx - x) ^ 2 + (l.wy - y) ^ 2) or nil
		if not mejor or (d and (not dm or d < dm)) then mejor, dm = l, d end
	end
	local V = N.Viaje
	if not (mejor and V and V.Destino) then return false end
	local okD, si = pcall(V.Destino, mejor.map, mejor.x, mejor.y, etiqueta)
	return okD and si ~= false
end

-- tipo: "item" | "npc" | "object" | "quest". -> bool
function Li.Llevar(tipo, id)
	local AD = Li.Datos(true)
	if not (AD and AD.Lugares) then return false end
	if tipo == "npc" then return alMasCercano(AD, id, AD.Nombre and AD.Nombre("pnj", id) or nil) end
	if tipo == "object" then return alMasCercano(AD, -id, nil) end
	if tipo == "quest" then
		local R = rawget(_G, "AlfaRuta")
		if type(R) == "table" and type(R.LlevameMision) == "function" then
			local ok, si = pcall(R.LlevameMision, id)
			if ok and si then return true end
		end
		local ok, m = pcall(AD.Mision, id)
		local ini = ok and type(m) == "table" and m.inicio and m.inicio[1]
		return ini and alMasCercano(AD, ini, AD.Nombre and AD.Nombre("mision", id) or nil) or false
	end
	local f = AD.MejorFuente and AD.MejorFuente(id, nil, { pesca = true })
	if not f then return false end
	local nombre = nombreObjeto(id)
	-- 1.5.9: al lugar que eligió (de tu nivel, si hay); y si no es de tu nivel, lo avisa Rutas antes de salir.
	local lg, V = f.lugar, N.Viaje
	if type(lg) == "table" and lg.map and lg.x and V and V.Destino then
		local okD, si = pcall(V.Destino, lg.map, lg.x, lg.y, nombre)
		if not okD or si == false then return false end
		local R = rawget(_G, "AlfaRuta")
		if type(R) == "table" and type(R.AvisarRiesgo) == "function" then
			N.Intentar("comercio.riesgo", R.AvisarRiesgo, { { mapa = lg.map, x = lg.x, y = lg.y, npc = f.tipo == "pnj" and f.id or nil } },
				{ clave = "objeto:" .. id, otra = R.SinOtra })
		end
		return true
	end
	if f.tipo == "objeto" then return alMasCercano(AD, -f.id, nombre) end
	return alMasCercano(AD, f.id, nombre)
end

-- «Guíame»: la flecha a conseguir un objeto (tu clic). 1.5.0: sin la guía
-- del motor; lo que se recolecta va a su mejor zona (AlfaRecoleccion.Llevar)
-- y lo demás, al lugar más cercano de donde sale (los datos de Alfa).
function Li.Guiar(id)
	if InCombatLockdown and InCombatLockdown() then
		-- 1.4.8 (U26): queda en espera y te guía al terminar la pelea.
		N.FueraDeCombate("comercio.guiar", function() Li.Guiar(id) end)
		N.Imprimir(L["Te llevo en cuanto termine la pelea."])
		return false
	end
	-- 1.3.9 (oficios): lo que se recolecta va a la mejor zona por tu nivel y
	-- facción, con una ruta por sus puntos (Recolección, Llevar.lua).
	local AR = rawget(_G, "AlfaRecoleccion")
	if type(AR) == "table" and type(AR.Llevar) == "function" then
		local okR, si = pcall(AR.Llevar, id)
		if okR and si then
			if N.EmpezarRuta then pcall(N.EmpezarRuta) end
			return true
		end
	end
	if not Li.Datos(true) then
		N.Imprimir(Li.TextoMotivo("missing"))
		return false
	end
	if Li.Llevar("item", id) then return true end
	N.Imprimir(Li.TextoMotivo("unknown"))
	return false
end

-- El motivo del motor (Lookup/Guide.lua) en palabras del jugador.
local MOTIVOS = {
	tabs = "Ya tienes 6 guías abiertas: cierra una para abrir otra.",
	nolocation = "Se sabe de dónde sale, pero no en qué lugar del mapa.",
	unknown = "Alfa no tiene datos de dónde sale.",
	noguide = "Sale de algo que no se puede guiar paso a paso (fabricarlo, un contenedor...).",
	login = "Espera a terminar de entrar al juego.",
	disabled = "Las guías del motor están apagadas en Ajustes.",
	missing = "La base de datos de Alfa no está cargada. Intenta de nuevo en un momento.",
	mount = "Las monturas se consiguen fuera de las guías: revísala en la Enciclopedia.",
}
function Li.TextoMotivo(motivo)
	local t = motivo and MOTIVOS[motivo]
	if t then return L["No pude guiarte:"] .. " " .. L[t] end
	return L["No hay un camino que Alfa pueda guiar para esto."]
end

---------------------------------------------------------------------------
-- Las palomitas mientras juntas
---------------------------------------------------------------------------

-- ¿Los mismos materiales listos? (a: lo de antes, puede faltar)
local function mismos(a, b)
	if not a then return false end
	for k in pairs(a) do if not b[k] then return false end end
	for k in pairs(b) do if not a[k] then return false end end
	return true
end

local function revisar()
	local l = datos()
	if #l.metas == 0 then
		l.listos = nil
		return
	end
	local mats, listos, total = Li.Materiales()
	local antes = type(l.listos) == "table" and l.listos or nil
	local ahora = {}
	local nuevos = {}
	for _, x in ipairs(mats) do
		if x.listo then
			ahora[x.id] = true
			if antes and not antes[x.id] then nuevos[#nuevos + 1] = x end
		end
	end
	l.listos = ahora
	-- 1.3.1: el aviso a los demás (ALFA_COMERCIO y ALFA_COMERCIO_LISTA) solo si
	-- cambió lo que está listo. Antes salía con cada cambio de tus bolsas y
	-- rehacía de más las sugerencias, la ventana de bolsas y las páginas (que ya
	-- se rehacen solas con BAG_UPDATE_DELAYED para el «Tienes X de Y»).
	if not mismos(antes, ahora) then cambio() end
	if not antes or #nuevos == 0 or N.Get(M.ID, "listaAviso") == false then return end
	local function avisar()
		if listos == total then
			-- 1.7.8 (26): una vez cada 10 min (gastar y volver a juntar no lo repite al momento)
			K.Aviso({ titulo = L["¡Tu lista de compras está completa!"], icono = "ic-exito", tono = "exito",
				suceso = "comercio.listaCompleta", ventana = 600,
				texto = L["Ya tienes todos los materiales. ¡A trabajar!"],
				accion = { texto = L["Ver mi lista"], alClic = function() N.Abrir(M.ID) end } })
		else
			local x = nuevos[1]
			K.Aviso({ titulo = L["Lista de compras"], icono = "ic-exito", tono = "exito",
				suceso = "comercio.lista:" .. tostring(x.id), ventana = 600, -- (1.7.8, 26: uno por material)
				texto = format(total - listos == 1 and L["Ya tienes %d de %s. Te falta %d de %d materiales."] or L["Ya tienes %d de %s. Te faltan %d de %d materiales."], x.necesita, nombreObjeto(x.id), total - listos, total) })
		end
	end
	if InCombatLockdown and InCombatLockdown() then N.FueraDeCombate("comercio.lista", avisar) else avisar() end
end
Li.Revisar = revisar

local pendiente = false
local function revisarLuego()
	if pendiente then return end
	pendiente = true
	local function ir()
		pendiente = false
		revisar()
	end
	N.Una("comercio.listaRevisar", 0.5, ir)
end

N.Evento("BAG_UPDATE_DELAYED", function()
	if #datos().metas > 0 then revisarLuego() end
end)
function foto(l)
	l = l or datos()
	if #l.metas == 0 then
		l.listos = nil
		return
	end
	local ahora = {}
	for _, x in ipairs((Li.Materiales())) do if x.listo then ahora[x.id] = true end end
	l.listos = ahora
end
Li.Foto = foto
N.AlConectar(function() N.Despues(0, function() foto() end) end) -- (1.9.1, 20: lee tus bolsas y tus recetas: en otro cuadro)

AlfaComercio = type(AlfaComercio) == "table" and AlfaComercio or {}
AlfaComercio.Lista = {
	Agregar = Li.Agregar, AgregarOficio = Li.AgregarOficio, Quitar = Li.Quitar, Vaciar = Li.Vaciar,
	AgregarCompras = function(...) return Li.AgregarCompras(...) end, -- 1.4.0
	Metas = Li.Metas, Materiales = Li.Materiales, Completa = Li.Completa,
}

-- Quién de tus personajes usa un objeto en sus recetas (para «Qué guardar»
-- de Alfa_Bolsas): -> { { quien, propio, profesion }, ... }
AlfaComercio.Usan = function(id)
	local out = {}
	local ok, idx = pcall(M.IndiceReactivos)
	local lista = ok and type(idx) == "table" and idx[id] or nil
	for _, e in ipairs(lista or {}) do
		out[#out + 1] = { quien = e.quien, propio = e.propio and true or false, profesion = type(e.rec) == "table" and e.rec.p or nil }
	end
	return out
end
