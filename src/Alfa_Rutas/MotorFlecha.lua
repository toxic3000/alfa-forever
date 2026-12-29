-- Alfa - Rutas: el motor de guías, la flecha y lo que pasa en el juego (1.5.0).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- La flecha va al objetivo de ahora del paso vivo (N.Viaje.Destino; si pones
-- otro destino a mano, la guía no lo pisa hasta que lo sueltes). Lo que no
-- dice el registro de misiones se logra aquí: llegar a un lugar (ir, barco),
-- aterrizar (volar), la piedra de hogar, el entrenador. Todo por eventos o con
-- un reloj de 1 s que solo corre mientras el paso vivo espera que llegues.

local ADDON, M = ...
local N, L = M.N, M.L
local G, P = M.Guia, M.GuiaP

local type, pairs, ipairs, tonumber = type, pairs, ipairs, tonumber
local sqrt, floor = math.sqrt, math.floor

local function Cl() return N.Cliente end

local LLEGAR = { ir = 15, barco = 120, volar = 150 } -- yardas de fábrica

---------------------------------------------------------------------------
-- A dónde va la flecha
---------------------------------------------------------------------------
-- 1.5.5: la meta que elegiste con un clic (G.ApuntarMeta) mientras su paso sigue vivo y
-- ella abierta: la flecha se queda ahí aunque la vista se rehaga (al moverte, una bolsa).
local elegida -- { id, paso, meta }

-- -> mapa, x, y, etiqueta, objetivo (la vista de la meta), i
-- 1.5.5 (PL11/NAV5): la meta de ahora de la vista ya es la de la flecha (MotorPasos.lua,
-- v.flecha: si la primera que falta no tiene lugar, otra abierta del paso que sí); así el
-- rastreador y la flecha dicen lo mismo. Nunca una que espera (entregar una misión sin
-- terminar, tomar una que aún no se puede), salvo que sea la única.
function G.Destino()
	local i, v = G.PasoVivo()
	if not v then return nil end
	-- 1.5.6 (F3): en la Isla Zephras, lo de la guía queda en otro continente: tus misiones de la isla
	if v.isla then return P.DestinoIsla(i) end
	local m
	local a = elegida and G.Actual()
	if elegida and a and elegida.id == a.id and elegida.paso == i then
		local e = v.objetivos[elegida.meta]
		if e and e.mapa and e.estado ~= "hecha" and e.estado ~= "omitida" and e.estado ~= "na" then m = e else elegida = nil end
	elseif elegida then
		elegida = nil
	end
	if not m then
		local j = v.flecha or v.actual
		m = j and v.objetivos[j]
	end
	if not (m and m.mapa and m.x and m.y) then return nil end
	return m.mapa, m.x, m.y, m.texto, m, i
end

-- 1.5.6 (F3): en la Isla Zephras (donde empieza el Skyborne) la guía no te saca de ahí: la
-- flecha va a la misión de tu registro más cercana que se haga en la isla (los datos de Alfa
-- o la marca del juego); sin ninguna, la flecha no se pone. -> mapa, x, y, etiqueta, nil, i
function P.DestinoIsla(i)
	local C, Ir = Cl(), M.IrMision
	if not (C and C.MisionesDelDiario and C.MapaAMundo and Ir and Ir.Punto) then return nil end
	local c, x, y = P.Aqui()
	if not c then return nil end
	local mejor, md
	local okL, lista = pcall(C.MisionesDelDiario)
	for _, q in ipairs(okL and type(lista) == "table" and lista or {}) do
		local ok, p = pcall(Ir.Punto, q, nil, true)
		if ok and type(p) == "table" and p.map and p.x and p.y then
			local pc, wx, wy = C.MapaAMundo(p.map, p.x, p.y)
			if pc == c and wx and wy then
				local d = (wx - x) ^ 2 + (wy - y) ^ 2
				if not md or d < md then mejor, md = p, d end
			end
		end
	end
	if not mejor then return nil end
	return mejor.map, mejor.x, mejor.y, mejor.nombre or L["Tu misión"], nil, i
end

local mio -- el destino que puso la guía (la tabla que devolvió N.Viaje)
local ultimo -- "mapa:x:y" de lo último puesto
function G.EsMiDestino(t) return t ~= nil and t == mio end

-- (la altura de un lugar que no está sobre el terreno, o nil)
local function altura(p) return type(p) == "table" and tonumber(p.alt) or nil end

local function flechaOn()
	return N.Get(M.ID, "guiaFlecha") ~= false
end

function P.Flecha()
	local V = N.Viaje
	if not (V and V.Destino and V.DestinoActual) then return end
	-- 1.5.0 (paridad con la 1.4.6): con algo sostenido encima (el camino a tu cuerpo)
	-- no se toca lo de abajo: lo que pusiste a mano sigue ahí al revivir. Al dejar de
	-- sostener llega WAYPOINT_CHANGED y la guía vuelve a mirar.
	if V.Retenido and V.Retenido() then P.flechaSucia = true return end
	local actual = V.DestinoActual()
	-- otro destino puesto a mano (o por otro módulo): se respeta hasta que lo suelten
	if actual and actual ~= mio and (not V.DestinoPropio or V.DestinoPropio()) then return end
	if actual == nil and mio then mio, ultimo = nil, nil end -- lo soltaron: la guía vuelve
	local mapa, x, y, etiqueta, meta, paso = nil, nil, nil, nil, nil, nil
	if flechaOn() then mapa, x, y, etiqueta, meta, paso = G.Destino() end
	if not mapa then
		if mio and actual == mio then V.Soltar() end
		mio, ultimo = nil, nil
		return
	end
	-- 1.5.1 (bug: «Siguiente lugar» se deshacía a los 0,5 s): la meta sigue siendo la
	-- misma área y ya elegiste otro de sus lugares (G.OtroPunto): la flecha se queda en
	-- ese lugar. Antes la vista daba siempre el primero y el destino regresaba.
	local otro = mio and actual == mio and mio.spotIndex and meta and meta.spots ~= nil and meta.spots == mio.spots
		and mio.spots[mio.spotIndex] or nil
	-- (1.7.1: o el que elegiste con un clic en la flecha, mientras falte lo de ese lugar)
	otro = otro or P.Pedido(meta, paso)
	if otro and otro.x and otro.y then
		mapa, x, y = otro.map or otro.mapa or mapa, otro.x, otro.y
	end
	local k = mapa .. ":" .. floor(x * 10) .. ":" .. floor(y * 10)
	if k == ultimo and mio and actual == mio then
		-- 1.5.9b: el mismo lugar, pero ya es otra cosa (le entregas y te da otra): la flecha no se mueve y dice la de
		-- ahora. Antes decía «La flecha va a: Entrega…» con esa ya entregada.
		mio.stepIndex, mio.goalIndex = paso, meta and meta.indice
		if type(etiqueta) == "string" and etiqueta ~= "" and etiqueta ~= mio.label and V.Renombrar then V.Renombrar(mio, etiqueta) end
		return
	end
	-- 1.5.0 (oleada 3): de qué paso y meta es (la placa de llegada: «4 de 6»,
	-- «Sube al nivel 30») y sus otros lugares, si los tiene (V.OtroPunto -> G.OtroPunto).
	-- 1.5.8 (destinos): z = la altura de un destino que no está sobre el terreno (un piso de
	-- Ventormenta, Entrañas o Forjaz: AlfaDatos alt), para que el buscador llegue a ese piso
	local w = otro and otro.c and otro or meta and meta.mundo
	local t = V.Destino(mapa, x, y, etiqueta, { marco = "guia", paso = paso, meta = meta and meta.indice, mundo = w, z = altura(w) })
	if t then
		mio, ultimo = t, k
		t.spots = meta and type(meta.spots) == "table" and #meta.spots > 1 and meta.spots or nil
		t.spotIndex = nil
	end
end

-- 1.7.9 (28): con el recuadro cerrado (y la lista del juego escondida) no veías «7/10» en ningún lado. La flecha tiene
-- un renglón de cuenta (el de las misiones con tiempo): ahora, sin el recuadro a la vista, dice lo que falta de su meta:
-- «Pantera joven 7/10», «Lista: entrégala» o la cuenta de una meta de tu plan. Con el recuadro abierto, nada (ya lo dice).
-- -> texto | nil
local function cuentaMision(m)
	local q = tonumber(m.quest)
	local C = Cl()
	if q and C and C.ListaParaEntregar and C.ListaParaEntregar(q) then return L["Lista: entrégala"] end
	if m.t ~= "complete" or type(m.lineas) ~= "table" then return nil end
	local cuales = type(m.partes) == "table" and m.partes or (tonumber(m.parte) and { tonumber(m.parte) }) or nil
	for k, o in ipairs(m.lineas) do
		local si = cuales == nil
		for _, c in ipairs(cuales or {}) do if c == k then si = true end end
		if si and not o.hecho and (tonumber(o.max) or 0) > 1 then
			local nombre = C and C.EtiquetaObjetivo and C.EtiquetaObjetivo(o.texto) or ""
			if nombre == "" then nombre = N.Texto(m.nombre) or "" end
			local cuenta = ("%d/%d"):format(tonumber(o.cur) or 0, tonumber(o.max) or 1)
			return nombre ~= "" and (nombre .. " " .. cuenta) or cuenta
		end
	end
	return nil
end
local function cuentaPlan()
	local Pl = M.Planes
	local pl = Pl and Pl.Activo and Pl.Activo()
	local m = pl and Pl.Actual(pl, true)
	if not m then return nil end
	local _, actual, tope = Pl.Estado(m)
	actual, tope = tonumber(actual), tonumber(tope)
	if not (actual and tope and tope > 1) or m.tipo == "oro" then return nil end
	local t = N.Texto(Pl.Titulo(m))
	return t and ("%s %d/%d"):format(t, actual, tope) or nil
end
function P.CuentaFlecha()
	if AlfaRuta and AlfaRuta.RecuadroVisible and AlfaRuta.RecuadroVisible() then return nil end
	local V = N.Viaje
	local t = V and V.DestinoActual and V.DestinoActual()
	if not t then return nil end
	if t == mio then
		local _, _, _, _, m = G.Destino()
		return type(m) == "table" and cuentaMision(m) or nil
	end
	local Pl = M.Planes
	return Pl and Pl.EsSuFlecha and Pl.EsSuFlecha(t) and cuentaPlan() or nil
end
do
	local V = N.Viaje
	local Ar = V and type(V.Flecha) == "function" and V.Flecha() or nil
	if Ar and Ar.PonerCuenta then Ar.PonerCuenta(P.CuentaFlecha) end
	-- (al abrir o cerrar el recuadro, ya: no al siguiente repaso de la flecha)
	local function alDia() if Ar and Ar.SyncTimer then Ar.SyncTimer() end end
	N.Escuchar("SETTING_CHANGED", function(ruta) if ruta == "ui.shown" or ruta == "ui" or ruta == "" then N.Despues(0, alDia) end end)
	N.Escuchar("ALFA_GUIA_AVANCE", alDia)
	N.Escuchar("ALFA_PLAN", alDia)
	if N.AlDiario then N.AlDiario("rutas.cuentaFlecha", alDia) end
end

-- 1.5.0: ya no hay guía (cerraste la última): su destino se suelta, aunque haya algo
-- sostenido encima; lo que pusiste a mano no se toca.
function P.SinGuia()
	local V = N.Viaje
	if mio and V and V.SoltarEste then V.SoltarEste(mio) end
	mio, ultimo = nil, nil
end

---------------------------------------------------------------------------
-- 1.7.1: el clic en la flecha, al más cercano
---------------------------------------------------------------------------
-- Toxic: «si ya llegué a la zona donde hay que matar a los monstruos, que me seleccione el bicho o el objeto más
-- cercano: le daba un clic y se reseteaba». Las metas de la guía no traen `spots`, así que el clic no hacía nada.
-- Ahora cada clic mira dónde estás y va al lugar más cercano de lo que falta (cualquiera de los bichos u objetos de la
-- misión). Si ya ibas a ese, o estás encima y no hay nada, pasa al que sigue; los que saltaste vuelven a contar a los
-- SALTO s. Lo que elegiste se queda hasta que llegues y sigas de largo, se complete o cambie el paso.
local ENCIMA, CAMPO, LEJOS, SALTO, DE_LARGO = 8, 80, 250, 120, 40 -- yd, yd, yd, s, yd
local pedido   -- { id, paso, meta, p = el punto, mapa, x, y, llego }
local saltados = {} -- clave de un punto -> hasta cuándo no se ofrece

-- (la lista de puntos se rehace al completar una parte de la misión: un punto se reconoce por su lugar)
local function claveP(p)
	local k = p.alfaClave
	if not k then
		k = (p.pnj or -(p.objeto or 0)) .. ":" .. p.c .. ":" .. floor(p.wx) .. ":" .. floor(p.wy)
		p.alfaClave = k
	end
	return k
end

local function reloj() return GetTime and GetTime() or 0 end

-- El objetivo (la meta de la guía) al que va la flecha, si es de los que están en muchos lugares.
local function objetivoDe(t)
	local a = t and t == mio and G.Actual()
	local i = a and P.Vivo()
	if not (i and t.stepIndex == i and t.goalIndex) then return nil end
	return a.pasos[i].objetivos[t.goalIndex], a.id, i
end

-- -> { x, y, map, c, wx, wy, alt, pnj } de lo que elegiste con un clic, si aún vale para esa meta.
function P.Pedido(meta, paso)
	local e = pedido
	if not e then return nil end
	local a = G.Actual()
	if a and meta and e.id == a.id and e.paso == paso and e.meta == meta.indice then
		for _, p in ipairs(P.PuntosAbiertos(a.pasos[paso].objetivos[e.meta]) or {}) do
			if claveP(p) == e.p then return e.lugar end
		end
	end
	pedido = nil
	return nil
end

-- ¿Ya llegaste a lo que pediste y te fuiste? La flecha vuelve a elegir sola. (P.AlMoverte, cada 2 s.)
local function soltarPedido(c, x, y)
	local e = pedido
	local d = e and P.Dist(c, x, y, e.lugar)
	if not d then return false end
	if d <= ENCIMA * 2 then e.llego = true return false end
	if not (e.llego and d > DE_LARGO) then return false end
	pedido = nil
	return true
end

-- -> el punto más cercano a ti de lo que falta, sin los que saltaste ni el que pisas | nil
local function masCercano(puntos, c, x, y)
	local ahora, zyo = reloj(), P.MiAltura()
	local mejor, dm
	for _, p in ipairs(puntos) do
		local d = P.Dist(c, x, y, p)
		if d and d > ENCIMA and not ((saltados[claveP(p)] or 0) > ahora) then
			d = d + P.Subida(p, zyo)
			if not dm or d < dm then mejor, dm = p, d end
		end
	end
	return mejor, dm
end

-- Saltarse un lugar: de lejos, el campamento entero (si no, el clic cambiaba de un bicho al de junto).
local function saltar(puntos, p, d)
	local hasta, r = reloj() + SALTO, d > LEJOS and CAMPO or 0
	saltados[claveP(p)] = hasta
	if r == 0 then return end
	for _, q in ipairs(puntos) do
		local e = P.Dist(p.c, p.wx, p.wy, q)
		if e and e <= r then saltados[claveP(q)] = hasta end
	end
end

local function alMasCercano(t)
	local V = N.Viaje
	local o, id, paso = objetivoDe(t)
	local puntos = o and P.PuntosAbiertos(o)
	local c, x, y = P.Aqui()
	if not (puntos and #puntos > 1 and c and x and V and V.Destino) then return false end
	local function esElDeAhora(p)
		local m, px, py = P.EnMapa(p)
		return m == t.map and px and floor(px * 10) == floor(t.x * 10) and floor(py * 10) == floor(t.y * 10)
	end
	-- (en el que estás parado y no hay nada: tampoco se ofrece por un rato)
	for _, p in ipairs(puntos) do
		local d = P.Dist(c, x, y, p)
		if d and d <= ENCIMA then saltados[claveP(p)] = reloj() + SALTO end
	end
	local p, d = masCercano(puntos, c, x, y)
	if p and esElDeAhora(p) then
		saltar(puntos, p, d)
		p = masCercano(puntos, c, x, y)
	end
	if not p then -- (se acabaron: otra vuelta)
		for k in pairs(saltados) do saltados[k] = nil end
		p = masCercano(puntos, c, x, y)
	end
	local mapa, px, py = P.EnMapa(p)
	if not mapa then return false end
	pedido = { id = id, paso = paso, meta = t.goalIndex, p = claveP(p),
		lugar = { map = mapa, x = px, y = py, c = p.c, wx = p.wx, wy = p.wy, r = p.r, alt = p.alt, pnj = p.pnj, objeto = p.objeto } }
	ultimo = nil
	P.Flecha()
	return true
end

-- ¿El clic en la flecha tiene a dónde ir? (la placa de llegada lo pregunta en cada pintada: barato)
function G.HayOtroPunto(t)
	if not t or t ~= mio then return false end
	if type(t.spots) == "table" then return #t.spots > 1 end
	local puntos = P.PuntosAbiertos(objetivoDe(t))
	return puntos ~= nil and #puntos > 1
end

-- A quién selecciona el clic (Comodidades/BlancoFlecha.lua): los PNJ de lo que falta, del que te queda más cerca al más
-- lejano y el de la flecha primero; en una meta de hablar, aceptar o entregar, esa persona.
-- -> { id, ... }, yardas al más cercano de todos, "mob" | "npc"
function G.PnjCerca()
	local d = mio -- (al leer el paso la guía puede soltar la flecha: con el de ahora se contesta)
	if not d then return {} end -- (1.9.1: la guía soltó la flecha entre que se ofreció el clic y se preguntó)
	local o, _, paso = objetivoDe(d)
	local c, x, y = P.Aqui()
	local out, cerca = {}, {}
	if not (o and c and x) then return out end
	local puntos = P.PuntosAbiertos(o)
	if not puntos then
		local v = G.Vista(paso)
		local m = v and v.objetivos[d.goalIndex]
		if m and m.pnj and m.mundo and not m.lineas then return { m.pnj }, P.Dist(c, x, y, m.mundo), "npc" end
		return out
	end
	local ahora, minimo = reloj(), nil
	for _, p in ipairs(puntos) do
		local d = p.pnj and not p.vende and P.Dist(c, x, y, p)
		if d then
			if not minimo or d < minimo then minimo = d end
			if (saltados[claveP(p)] or 0) > ahora then d = d + CAMPO end
			if pedido and pedido.p == claveP(p) then cerca.va = p.pnj end
			if not cerca[p.pnj] then out[#out + 1] = p.pnj end
			if not cerca[p.pnj] or d < cerca[p.pnj] then cerca[p.pnj] = d end
		end
	end
	table.sort(out, function(a, b)
		if a == b then return false end
		if a == cerca.va or b == cerca.va then return a == cerca.va end
		if cerca[a] ~= cerca[b] then return cerca[a] < cerca[b] end
		return a < b
	end)
	return out, minimo, "mob"
end

-- 1.5.0 (oleada 3): otro lugar del objetivo de ahora (clic en «Siguiente lugar»
-- de la flecha: N.Viaje.OtroPunto). t: el destino de la guía; i: el lugar que
-- se pide (nil: el siguiente). -> bool
function G.OtroPunto(t, i)
	local V = N.Viaje
	if t and t == mio and i == nil and type(t.spots) ~= "table" then return alMasCercano(t) end -- (1.7.1)
	if not (t and t == mio and type(t.spots) == "table" and #t.spots > 1 and V and V.Mover) then return false end
	local n = #t.spots
	local k = tonumber(i) or ((tonumber(t.spotIndex) or 1) % n + 1)
	local s = t.spots[k]
	if not (s and s.x and s.y) then return false end
	local mapa = s.map or s.mapa or t.map
	t.z = altura(s) -- 1.5.9b: (la altura era del lugar de antes)
	if not (V.Mover(t, mapa, s.x, s.y)) then
		-- (el destino de la guía no es «propio» de N.Viaje: se pone otra vez)
		local nuevo = V.Destino(mapa, s.x, s.y, t.label, { marco = "guia", paso = t.stepIndex, meta = t.goalIndex, z = altura(s) })
		if not nuevo then return false end
		nuevo.spots, t = t.spots, nuevo
		mio = nuevo
	end
	t.spotIndex = k
	ultimo = mapa .. ":" .. floor(s.x * 10) .. ":" .. floor(s.y * 10)
	return true
end

-- 1.9.5 (6): otro lugar de verdad, no el bicho de junto: lo mismo, pero lejos de este campamento. De los lugares de lo que
-- falta a más de OTRO_YD de ti, el que menos pide entre llegar y lo que tarda en salir (p.espera: cada cuánto cae ahí).
-- G.HayOtroLugar() -> yardas | nil      G.OtroLugar() -> bool (tu clic: la flecha va, y este campamento se salta un rato)
local OTRO_YD, OTRO_LEJOS, OTRO_SALTO, OTRO_PASO = 250, 2500, 900, 7 -- yd, yd, s, yd/s
local function otroLugar()
	local V = N.Viaje
	local t = V and V.DestinoActual and V.DestinoActual()
	local o, id, paso = objetivoDe(t)
	local puntos = o and P.PuntosAbiertos(o)
	local c, x, y = P.Aqui()
	if not (puntos and c and x) then return nil end
	local ahora, mejor, sm, dm = reloj(), nil, nil, nil
	for _, p in ipairs(puntos) do
		local d = P.Dist(c, x, y, p)
		if d and d > OTRO_YD and d <= OTRO_LEJOS and not ((saltados[claveP(p)] or 0) > ahora) then
			local s = d / OTRO_PASO + (p.espera or 0)
			if not sm or s < sm then mejor, sm, dm = p, s, d end
		end
	end
	return mejor, dm, puntos, t, id, paso, c, x, y
end
function G.HayOtroLugar()
	local p, d = otroLugar()
	return p and d or nil
end
function G.OtroLugar()
	local p, _, puntos, t, id, paso, c, x, y = otroLugar()
	local mapa, px, py = P.EnMapa(p)
	if not mapa then return false end
	for _, q in ipairs(puntos) do
		local d = P.Dist(c, x, y, q)
		if d and d <= OTRO_YD then saltados[claveP(q)] = reloj() + OTRO_SALTO end
	end
	pedido = { id = id, paso = paso, meta = t.goalIndex, p = claveP(p),
		lugar = { map = mapa, x = px, y = py, c = p.c, wx = p.wx, wy = p.wy, r = p.r, alt = p.alt, pnj = p.pnj, objeto = p.objeto } }
	ultimo = nil
	P.Flecha()
	return true
end

-- Llevar la flecha a una meta (clic en la meta): -> true, etiqueta
function G.ApuntarMeta(i, j)
	local v = G.Vista(i)
	local m = v and v.objetivos[tonumber(j) or 0]
	local V = N.Viaje
	if not (m and m.mapa and V and V.Destino) then return false end
	local t = V.Destino(m.mapa, m.x, m.y, m.texto, { marco = "guia", paso = tonumber(i), meta = tonumber(j), mundo = m.mundo,
		z = altura(m.mundo) }) -- (1.5.9b: con su altura, como P.Flecha)
	if t then
		mio, ultimo = t, m.mapa .. ":" .. floor(m.x * 10) .. ":" .. floor(m.y * 10)
		-- (una meta del paso vivo: la flecha se queda en ella hasta que se cumpla o cambie el paso)
		local a = G.Actual()
		if a and tonumber(i) == P.Vivo() then elegida = { id = a.id, paso = tonumber(i), meta = tonumber(j) } end
	end
	return t and true or false, m.texto
end

N.Escuchar("WAYPOINT_CHANGED", function()
	-- se soltó el destino a mano: la guía lo retoma enseguida
	if N.UnaSiNo then N.UnaSiNo("rutas.guia.flecha", 0.5, function() P.flechaSucia = true if G.Actual() then P.Flecha() end end) end
end)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == M.ID .. ".guiaFlecha" then P.Flecha() end
	if ruta == "behavior.skipGrey" and G.Actual() then P.Olvidar() P.Pedir() end
end)
-- 1.5.0 (serie de pruebas, escenario 2): G.Abrir evalúa el primer paso antes de cargar los
-- datos de Alfa (sin ellos, la meta aún no tiene lugar); cuando llegan, nada más cambiaba
-- y la flecha no salía hasta tocar el registro de misiones. Ya con los datos, se pone.
-- 1.7.1 (L4): antes, las misiones de tu guía se leen en el fondo, en pedacitos: evaluarla sin eso las armaba todas de un
-- jalón (170 misiones, 13-23 ms en el banco, a los 6 s de entrar).
N.Escuchar("ALFA_DATOS_LISTOS", function()
	local a = G.Actual()
	if not a then return end
	local ya = false
	local function evaluar()
		if ya then return end
		ya = true
		if G.Actual() then P.flechaSucia = true P.Pedir() end
	end
	if not (M.Tareas and M.Tareas.Lanzar) then return evaluar() end
	M.Tareas.Lanzar("guia:leer", function(ceder)
		for q in pairs(P.IndiceMisiones(a)) do -- trampa: ok (el índice se arma entero y ya no cambia: si cambia la guía, nace otro)
			P.Mision(q)
			ceder()
		end
	end, evaluar)
	N.Despues(1, evaluar) -- (el fondo no corre en pelea, y otra tarea puede ir antes: la flecha no espera más que esto)
end)

---------------------------------------------------------------------------
-- Llegar (ir, barco, volar): un reloj de 1 s solo mientras hace falta
---------------------------------------------------------------------------
local function porLlegar()
	local a = G.Actual()
	local i = a and P.Vivo()
	if not i then return nil end
	local paso = a.pasos[i]
	local g = P.DeGuia(a.id)
	local out
	for j, o in ipairs(paso.objetivos) do
		if LLEGAR[o.tipo] then
			local e = P.EstadoObjetivo(o, g, paso, j)
			if e == "abierta" then
				out = out or {}
				out[#out + 1] = j
			end
		end
	end
	return out, a, paso
end

local function revisarLlegada()
	local js, a, paso = porLlegar()
	if not js then
		N.Quitar("rutas.guia.llegar")
		return
	end
	local C = Cl()
	if C and C.EnInstancia and C.EnInstancia() then return end
	local c, x, y = P.Aqui()
	if not c then return end
	local volando = C and C.EnVuelo and C.EnVuelo()
	for _, j in ipairs(js) do
		local o = paso.objetivos[j]
		local p = P.Lugar(o, c, x, y)
		local d = p and P.Dist(c, x, y, p)
		local r = (p and tonumber(p.r) and p.r > 0 and o.tipo == "ir" and p.r) or LLEGAR[o.tipo]
		if d and d <= r and not (o.tipo == "volar" and volando) then
			P.Lograr(a.id, paso, j)
		end
	end
end
P.RevisarLlegada = revisarLlegada

local function vigilar()
	if porLlegar() then
		N.Cada("rutas.guia.llegar", 1, revisarLlegada)
	else
		N.Quitar("rutas.guia.llegar")
	end
end
P.Vigilar = vigilar

N.Escuchar("ALFA_GUIA_PASO", vigilar)
N.Escuchar("ALFA_GUIA", vigilar)

---------------------------------------------------------------------------
-- 1.5.5 (NAV12): al moverte, el lugar más cercano de cada meta se vuelve a elegir
---------------------------------------------------------------------------
-- Antes los lugares de la guía solo cambiaban con un evento (el registro, las bolsas):
-- cruzabas la ciudad y la flecha seguía en el vendedor que era el más cercano al armar el
-- paso. Cada 2 s (solo con un paso vivo, nunca en combate) se mira cuánto te moviste;
-- pasadas MOVIDO yd, la vista del paso vivo se rehace (barata: MotorPasos guarda lo elegido
-- por celdas) y, si su lugar cambió, la flecha y el rastreador también.
local MOVIDO = 60 -- yd
local function claveMeta(m)
	return m and m.mapa and m.x and m.y and (m.mapa .. ":" .. floor(m.x * 10) .. ":" .. floor(m.y * 10)) or nil
end
function P.AlMoverte()
	local a = G.Actual()
	local i = a and P.ev and P.ev.vivo
	if not i or P.EnCombate() then return false end
	-- 1.5.9b: algo de la guía te queda a un brinco (o ya no)
	if M.AlDia and M.AlDia.AlMoverte(a) then P.Pedir(true) return true end
	local v = P.vistas[i]
	if not v then return false end -- (aún no se arma: se armará donde estés)
	local c, x, y = P.Aqui()
	if not (c and x and y) then return false end
	local suelto = soltarPedido(c, x, y) -- (1.7.1: ya pasaste por el que elegiste)
	local d = not suelto and v.desde
	if d and d.c == c and (x - d.x) ^ 2 + (y - d.y) ^ 2 < MOVIDO * MOVIDO then return false end
	local antes = v.flecha
	local ka = claveMeta(antes and v.objetivos[antes])
	P.vistas[i] = nil
	local nv = G.Vista(i)
	if not nv then return false end
	if suelto or nv.flecha ~= antes or claveMeta(nv.flecha and nv.objetivos[nv.flecha]) ~= ka then
		P.Flecha()
		N.Emitir("ALFA_GUIA_AVANCE")
		return true
	end
	return false
end
local function vigilarMovimiento()
	if G.Actual() and P.Vivo() then
		N.Cada("rutas.guia.moverse", 2, P.AlMoverte)
	else
		N.Quitar("rutas.guia.moverse")
	end
end
N.Escuchar("ALFA_GUIA_PASO", vigilarMovimiento)
N.Escuchar("ALFA_GUIA", vigilarMovimiento)

-- 1.7.9 (35): dentro de una mazmorra las dos revisiones de arriba duermen (Reloj.lua, N.DeAfuera: el juego no da tu
-- lugar y corrían cada 1-2 s para nada); lo que se hace adentro lo cuenta el Diario. Salvo si la meta de ahora es de
-- esa misma instancia (su lugar está en el mapa de la instancia: el juego sí te ubica ahí).
function P.MetaAdentro()
	local f = rawget(_G, "GetInstanceInfo")
	if type(f) ~= "function" then return false end
	local ok, _, _, _, _, _, _, _, inst = pcall(f)
	inst = ok and N.LeerNumero(inst, nil) or nil
	if not inst then return false end
	local _, v = G.PasoVivo()
	for _, e in ipairs(v and v.objetivos or {}) do
		local w = e.estado == "abierta" and type(e.mundo) == "table" and e.mundo or nil
		if w and tonumber(w.c) == inst then return true end
	end
	return false
end
if N.DeAfueraSalvo then
	local function adentro() return P.MetaAdentro() end
	N.DeAfueraSalvo("rutas.guia.llegar", adentro)
	N.DeAfueraSalvo("rutas.guia.moverse", adentro)
end

---------------------------------------------------------------------------
-- Eventos del juego
---------------------------------------------------------------------------
-- Lograr las metas abiertas del paso vivo que cumplen prueba(o).
local function lograrVivas(prueba)
	local a = G.Actual()
	local i = a and P.Vivo()
	if not i then return false end
	local paso = a.pasos[i]
	local g = P.DeGuia(a.id)
	local alguna = false
	for j, o in ipairs(paso.objetivos) do
		if prueba(o) and P.EstadoObjetivo(o, g, paso, j) == "abierta" then
			P.Lograr(a.id, paso, j)
			alguna = true
		end
	end
	return alguna
end

local PIEDRA = 8690
N.Evento("UNIT_SPELLCAST_SUCCEEDED", function(_, unidad, _, hechizo)
	if unidad ~= "player" or N.LeerNumero(hechizo, nil) ~= PIEDRA then return end
	lograrVivas(function(o) return o.tipo == "piedra" and o.usar end)
end)
N.Evento("HEARTHSTONE_BOUND", function()
	lograrVivas(function(o) return o.tipo == "piedra" and o.fijar end)
end)

-- El entrenador de tu clase: se abre y se cierra su ventana (sin ser de oficio).
local conEntrenador = false
N.Evento("TRAINER_SHOW", function()
	local f = rawget(_G, "IsTradeskillTrainer")
	conEntrenador = not (type(f) == "function" and f())
end)
N.Evento("TRAINER_CLOSED", function()
	if not conEntrenador then return end
	conEntrenador = false
	local e = P.Estado()
	e.entrenado = N.LeerNumero(UnitLevel and UnitLevel("player"), e.entrenado)
	lograrVivas(function(o) return o.tipo == "entrenar" and not o.oficio end)
	N.Emitir("ALFA_GUIA_AVANCE")
end)

-- Lo que cambia sin el registro de misiones: nivel, bolsas, oficios, datos de misiones.
local function pedir() if G.Actual() then P.Pedir() end end
N.Evento("PLAYER_LEVEL_UP", pedir)
N.Evento("BAG_UPDATE_DELAYED", pedir)
-- (1.5.5: lo que sabías de tus recetas se vuelve a mirar: PL7)
N.Evento("SKILL_LINES_CHANGED", function() if P.OlvidarRecetas then P.OlvidarRecetas() end pedir() end)
N.Evento("NEW_RECIPE_LEARNED", function() if P.OlvidarRecetas then P.OlvidarRecetas(true) end pedir() end)
-- 1.5.0: llegó el título de una misión (o el nombre de alguien): la vista se rehace y la
-- flecha de la guía cambia su etiqueta («Habla con Grosk» -> «Acepta "El llamado" de Grosk»)
-- sin moverse (V.Renombrar: el rastreador, la lista de pasos, Hoy y el mapa leen lo mismo).
local function renombrarFlecha()
	local V = N.Viaje
	if not (mio and V and V.Renombrar and V.DestinoActual and V.DestinoActual() == mio) then return end
	local _, _, _, etiqueta = G.Destino()
	if type(etiqueta) == "string" and etiqueta ~= "" and etiqueta ~= mio.label then V.Renombrar(mio, etiqueta) end
end
P.RenombrarFlecha = renombrarFlecha
local function alLlegarNombre()
	P.vistas = {}
	if G.Actual() then
		N.UnaSiNo("rutas.guia.nombres", 0.3, function()
			renombrarFlecha()
			N.Emitir("ALFA_GUIA_AVANCE")
		end)
	end
end
N.Evento("QUEST_DATA_LOAD_RESULT", alLlegarNombre)
do
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) == "table" and type(AD.AlNombre) == "function" then
		AD.AlNombre(function(tipo) if tipo == "pnj" or tipo == "mision" then alLlegarNombre() end end)
	end
end
if N.AlDiario then
	N.AlDiario("rutas.guia", function() if G.Actual() then P.Pedir() end end)
else
	N.Evento("QUEST_LOG_UPDATE", pedir)
end
-- Al tomar o entregar, ya (no esperar a la ráfaga).
local function releer() P.OlvidarCompletas() if G.Actual() then P.Pedir() end end
N.Evento("QUEST_TURNED_IN", function()
	releer()
	-- 1.7.0: y otra vez en un ratito: con la entregada, el juego puede marcar otras (la variante de tu raza, la que
	-- quedó cerrada), y no siempre en el momento.
	N.Una("rutas.guia.releer1", 2, releer)
	N.Una("rutas.guia.releer2", 6, releer)
end)
N.Evento("PLAYER_ENTERING_WORLD", function() P.OlvidarCompletas() end)

---------------------------------------------------------------------------
-- Entrenar: hechizos nuevos de tu clase (los niveles pares)
---------------------------------------------------------------------------
-- -> { nivel, pnj, mapa, x, y } | nil
-- 1.7.1 (L1): `ceder` (opcional), desde una tarea de fondo: la lista de instructores, la primera vez, en pedacitos
-- 1.7.2 (17): G.TocaEntrenar() -> el nivel par de los hechizos que te faltan | nil (la guía también lo pregunta: AlDia.lua)
function G.TocaEntrenar()
	local nivel = N.LeerNumero(UnitLevel and UnitLevel("player"), nil)
	if not nivel or nivel < 2 then return nil end
	local par = nivel - nivel % 2
	return (tonumber(P.Estado().entrenado) or 1) < par and par or nil
end
function G.Entrenar(ceder)
	local par = G.TocaEntrenar()
	if not par then return nil end
	local out = { nivel = par }
	local c, x, y = P.Aqui()
	if not P.EnCombate() then
		local D = rawget(_G, "AlfaDatos")
		if ceder and D and D.PrepararInstructores then D.PrepararInstructores(ceder) end
		local p = P.Lugar({ tipo = "entrenar" }, c, x, y, ceder)
		if p then
			out.pnj = p.pnj
			out.mapa, out.x, out.y = P.EnMapa(p)
		end
	end
	return out
end

---------------------------------------------------------------------------
-- «Mientras estás aquí»: lo de más adelante en la guía que te queda cerca (1.9.5: con una misión elegida, lo que otras
-- misiones de tu registro piden en ese mismo lugar: AlLado.lua)
---------------------------------------------------------------------------
local CERCA_YD, CERCA_PASOS = 150, 40
local cerca = { t = -1e9 }
function G.Cerca()
	local a = G.Actual()
	local vivo = a and P.Vivo()
	if not vivo then return {} end
	if M.Seguida and M.Seguida.Antes(a.id) ~= a.id then
		local l = P.EnCombate() and {} or M.AlLado.Lista()
		for _, e in ipairs(l) do e.texto, e.meta = M.AlLado.Texto(e), e.parte end
		return l
	end
	local ahora = GetTime and GetTime() or 0
	if cerca.id == a.id and cerca.vivo == vivo and ahora - cerca.t < 3 then return cerca.l end
	local out = {}
	local c, x, y = P.Aqui()
	if c and not P.EnCombate() then
		local g = P.DeGuia(a.id)
		local desde, hasta = vivo + 1, math.min(a.total, vivo + CERCA_PASOS)
		-- 1.5.9b: una guía que te sigue: lo de su estancia (lo demás, cuando toque)
		local Ad = M.AlDia
		if Ad and Ad.DeNivel(a.id) and Ad.Sigue(g) then
			local E = Ad.Estancias(a)
			local e = E.lista[E.de[vivo]]
			desde, hasta = e.ini, e.fin
		end
		-- 1.7.0: lo que ya estás haciendo no es «mientras»; y una misión con varios lugares, una vez (el más cercano)
		local function clave(o) return o.mision and o.tipo .. o.mision or nil end
		local va = {}
		for _, o in ipairs(a.pasos[vivo].objetivos) do if clave(o) then va[clave(o)] = true end end
		local todo = {}
		for i = desde, hasta do
			local paso = a.pasos[i]
			for j, o in ipairs(paso.objetivos) do
				if i ~= vivo and (o.tipo == "aceptar" or o.tipo == "hacer") and not va[clave(o) or 0] and P.EstadoObjetivo(o, g, paso, j) == "abierta" then
					local p = P.Lugar(o, c, x, y)
					local d = p and P.Dist(c, x, y, p)
					if d and d <= CERCA_YD then
						local mapa, mx, my = P.EnMapa(p)
						todo[#todo + 1] = { paso = i, meta = j, texto = P.Texto(o, mapa), mapa = mapa, x = mx, y = my, yardas = d, mision = o.mision, clave = clave(o) }
					end
				end
			end
		end
		table.sort(todo, function(p, q) return p.yardas < q.yardas end)
		for _, e in ipairs(todo) do
			if not va[e.clave or 0] then
				out[#out + 1] = e
				if e.clave then va[e.clave] = true end
			end
		end
	end
	cerca.id, cerca.vivo, cerca.t, cerca.l = a.id, vivo, ahora, out
	return out
end
