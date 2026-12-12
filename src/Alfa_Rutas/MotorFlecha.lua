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
	local w = meta and meta.mundo
	local t = V.Destino(mapa, x, y, etiqueta, { marco = "guia", paso = paso, meta = meta and meta.indice, mundo = w, z = altura(w) })
	if t then
		mio, ultimo = t, k
		t.spots = meta and type(meta.spots) == "table" and #meta.spots > 1 and meta.spots or nil
		t.spotIndex = nil
	end
end

-- 1.5.0: ya no hay guía (cerraste la última): su destino se suelta, aunque haya algo
-- sostenido encima; lo que pusiste a mano no se toca.
function P.SinGuia()
	local V = N.Viaje
	if mio and V and V.SoltarEste then V.SoltarEste(mio) end
	mio, ultimo = nil, nil
end

-- 1.5.0 (oleada 3): otro lugar del objetivo de ahora (clic en «Siguiente lugar»
-- de la flecha: N.Viaje.OtroPunto). t: el destino de la guía; i: el lugar que
-- se pide (nil: el siguiente). -> bool
function G.OtroPunto(t, i)
	local V = N.Viaje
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
		for q in pairs(P.IndiceMisiones(a)) do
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
	local d = v.desde
	if d and d.c == c and (x - d.x) ^ 2 + (y - d.y) ^ 2 < MOVIDO * MOVIDO then return false end
	local antes = v.flecha
	local ka = claveMeta(antes and v.objetivos[antes])
	P.vistas[i] = nil
	local nv = G.Vista(i)
	if not nv then return false end
	if nv.flecha ~= antes or claveMeta(nv.flecha and nv.objetivos[nv.flecha]) ~= ka then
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
function G.Entrenar(ceder)
	local nivel = N.LeerNumero(UnitLevel and UnitLevel("player"), nil)
	if not nivel or nivel < 2 then return nil end
	local e = P.Estado()
	local par = nivel - nivel % 2
	if (tonumber(e.entrenado) or 1) >= par then return nil end
	local out = { nivel = par }
	local c, x, y = P.Aqui()
	if not P.EnCombate() then
		local D = rawget(_G, "AlfaDatos")
		if ceder and D and D.PrepararInstructores then D.PrepararInstructores(ceder) end
		local p = P.Lugar({ tipo = "entrenar" }, c, x, y)
		if p then
			out.pnj = p.pnj
			out.mapa, out.x, out.y = P.EnMapa(p)
		end
	end
	return out
end

---------------------------------------------------------------------------
-- «Mientras estás aquí»: lo de más adelante en la guía que te queda cerca
---------------------------------------------------------------------------
local CERCA_YD, CERCA_PASOS = 150, 40
local cerca = { t = -1e9 }
function G.Cerca()
	local a = G.Actual()
	local vivo = a and P.Vivo()
	if not vivo then return {} end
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
