-- Alfa - Rutas: el plan para cerrar tus misiones ("Liberar"). Toxic / La
-- Jauría. GPL-3.0.
--
-- Revisa tu registro (las listas para entregar y las que faltan por
-- terminar), suma las misiones que agregaste a mano (desde el registro del
-- juego, la ruta o la Enciclopedia) con lo que piden antes, y arma una guía
-- del motor que las cierra por el camino más corto: las paradas se ordenan
-- con el planificador del motor (Dungeons.PlanStops) midiendo el camino de
-- verdad entre zonas (Nav.EstimateTravel: vuelos, barcos y, desde donde
-- estás, la piedra de hogar), se agrupan por PNJ y cada parada dice en qué
-- zona está y si queda lejos. La flecha usa los vuelos y la piedra cuando
-- conviene.
--
--   Cerrar.Revisar(fn(lista | nil, motivo))   tus misiones, revisadas (en segundo plano)
--   Cerrar.Lista() -> la última revisión (o nil)
--   Cerrar.Entra(it, filtro) -> bool           si entra al plan con ese filtro
--   Cerrar.Filtro() / Cerrar.SetFiltro(f)      "todas" | "listas" | "zona"
--   Cerrar.Alternar(qid) / Cerrar.Agregar(qid) / Cerrar.Quitar(qid) / Cerrar.EnPlan(qid)
--   Cerrar.Armar(opts, fn(def | nil, motivo))  opts = { filtro, abrir = true, alAvanzar }
--   Cerrar.Ahora(filtro)                        arma, instala y abre la guía (un clic)
--   Cerrar.Cuentas() -> { listas, faltan, total, fuera }

local ADDON, M = ...
local L, N = M.L, M.N
local I, T, P, D = M.Indice, M.Tareas, M.Plan, M.Disp
local Cr = {}
M.Cerrar = Cr

local type, ipairs, pairs, tonumber, tostring = type, ipairs, pairs, tonumber, tostring
local floor, max, min, format, concat = math.floor, math.max, math.min, string.format, table.concat

local LEJOS = 600 -- segundos: una parada a más de 10 minutos de camino "queda lejos"
local GRUPO_YARDAS = 120 -- objetivos así de cerca se hacen juntos
local DIRECTO = 240 -- segundos: lo que está así de cerca se mide en línea recta

local function CX() return M.BD end
local function CP() return N.Cliente end
-- 1.8.0 (16): antes este archivo recorría el registro entero 14 veces en una
-- ráfaga. Ahora lo lee una vez y lo guarda hasta que el registro cambia: el Diario
-- del núcleo cuenta cada aviso del juego (N.DiarioMarca, sube ANTES de que nadie
-- más se entere: el núcleo carga primero) y, por si acaso, lo guardado vale 1 s.
-- En el banco solo con BANCO_CERRAR_GUARDA (sus escenas cambian el registro sin
-- avisos del juego). Lo devuelto es solo para leer.
local VALE = 1
local guardada, guardadaMarca, guardadaT
local function delDiario()
	local Cp = CP()
	if not (Cp and Cp.MisionesDelDiario) then return {} end
	local marca = N.DiarioMarca and N.DiarioMarca()
	local ahora = GetTime and GetTime() or nil
	local guarda = marca and ahora and (rawget(_G, "FIRE_EVENT") == nil or rawget(_G, "BANCO_CERRAR_GUARDA") == true)
	if guarda and guardada and marca == guardadaMarca and ahora - guardadaT < VALE and ahora >= guardadaT then
		return guardada
	end
	local l = Cp.MisionesDelDiario() or {}
	if guarda then guardada, guardadaMarca, guardadaT = l, marca, ahora else guardada = nil end
	return l
end

local function pj() return M.Personaje() end
local revision -- la última lista revisada
-- 1.5.9: lo que metiste con tu clic en este plan («Meterla», su casilla), para «solo las listas».
-- Es de la sesión y se vacía al empezar otro plan: lo metido en planes de antes (p.incluir) ya no
-- se cuela (el 05/12 «solo las listas» armó una ruta de 5 con 2 listas).
local aMano = {}

function Cr.OlvidarAMano() for q in pairs(aMano) do aMano[q] = nil end end
function Cr.AMano(qid) aMano[tonumber(qid) or 0] = true end

function Cr.Filtro()
	local f = pj().filtro
	if f == "listas" or f == "zona" then return f end
	return "todas"
end

function Cr.SetFiltro(f)
	pj().filtro = (f == "listas" or f == "zona") and f or "todas"
	if f == "listas" then Cr.OlvidarAMano() end
	M.Avisar("CERRAR")
end

local function extras() return pj().extra end

local function esExtra(qid)
	for _, q in ipairs(extras()) do if q == qid then return true end end
	return false
end

---------------------------------------------------------------------------
-- Revisar el registro
---------------------------------------------------------------------------

local function puntoDe(pm, listo)
	return (not listo and pm.objetivo) or pm.fin
end

-- 1.3.9 (5): de élite o de grupo según el juego (la etiqueta de la misión:
-- élite, 1 grupo, 62 banda, 81 mazmorra), protegido y sin leer secretos.
local TAGS_GRUPO = { [1] = true, [62] = true, [81] = true }
local function eliteDelJuego(qid)
	local f = C_QuestLog and C_QuestLog.GetQuestTagInfo
	if type(f) ~= "function" then return false end
	local ok, info = pcall(f, qid)
	if not (ok and type(info) == "table") then return false end
	if N.Leer(info.isElite) == true then return true end
	local id = tonumber(N.Leer(info.tagID))
	return id ~= nil and TAGS_GRUPO[id] == true
end
-- Una misión así de niveles arriba de ti (roja) va a «Para después».
Cr.NIVEL_ALTO = 5

local function revisarUna(qid, desde, aqui, p, enLog, ceder)
	local C, Cp = CX(), CP()
	local q = C.Mision(qid)
	local it = { id = qid, titulo = M.TituloMision(qid), enLog = enLog, extra = esExtra(qid), razones = {} }
	it.nivel = (enLog and Cp.NivelMision and Cp.NivelMision(qid)) or (q and q.level)
	if enLog then
		it.listo = Cp.ListaParaEntregar(qid) or (q ~= nil and #(q.objectives or {}) == 0 and Cp.ObjetivosMision(qid) == nil)
		it.fallida = Cp.MisionFallida and Cp.MisionFallida(qid) or false
		it.gris = it.nivel and Cp.Trivial and Cp.Trivial(it.nivel, p.level) or false
		-- 1.3.9 (5): de élite o muy arriba de tu nivel, sin terminar: para después.
		if not it.listo then
			it.elite = eliteDelJuego(qid)
			it.alto = it.nivel ~= nil and p.level ~= nil and it.nivel >= p.level + Cr.NIVEL_ALTO or false
		end
	else
		-- Una agregada a mano: si se puede tomar y, si no, qué pide.
		local ok, motivo, info = D.Estado(qid)
		if not ok then
			it.bloqueo, it.bloqueoTexto = motivo, D.Texto(motivo, info)
			it.imposible = D.Imposible(motivo)
		end
	end
	if not q then
		it.sinDatos = true
	else
		local pm = I.PasosMision(q, desde, ceder)
		if ceder then ceder() end -- (1.7.3: lo que sigue —el viaje, el porqué—, en su pedazo)
		if not pm then
			it.sinEntrega = true
		else
			pm.q, pm.listo = q, it.listo
			it.pm = pm
			-- dentro de una mazmorra: por la lista del motor o por la etiqueta del juego
			local dentro = pm.dentro or I.EtiquetaMazmorra(it.id)
			it.grupo, it.dentro = (pm.grupo or dentro or it.elite) and not it.listo, dentro and not it.listo
			it.mazmorra, it.campo = pm.mazmorra, pm.campo
			-- 1.4.0: sin lugar porque su parte del Codex no está leída: «Sin datos», no «En mazmorra».
			if pm.sinCargar and not dentro and not it.listo then it.sinDatos, it.sinCargar = true, true end
			local destino = puntoDe(pm, it.listo)
			it.destino = destino
			it.zona = destino and destino.map
			it.viaje = I.Viaje(desde, destino)
			-- Sin medida (un punto que no se ubica) no se dice nada.
			it.lejos = desde ~= nil and it.viaje >= LEJOS and it.viaje < I.LEJOS
			it.otraZona = aqui ~= nil and it.zona ~= nil and it.zona ~= aqui
		end
	end
	local r = it.razones
	if it.fallida then r[#r + 1] = L["Fallida"] end
	if it.gris then r[#r + 1] = L["Ya no da XP"] end
	if it.grupo then r[#r + 1] = it.elite and L["De élite: mejor en grupo"] or L["Pide grupo"] end
	if it.alto then r[#r + 1] = format(L["Nivel %d: aún te queda grande"], it.nivel) end
	local dentro = it.dentro and (it.campo and format(L["En %s (campo de batalla)"], it.campo)
		or it.mazmorra and format(L["Dentro de %s (mazmorra)"], it.mazmorra) or L["En mazmorra"])
	if dentro then r[#r + 1] = dentro end
	-- 1.7.2 (15): nunca «Sin datos» a secas: cómo se consigue lo que pide o, si no se sabe, a quién preguntarle.
	if it.sinDatos or it.sinEntrega then
		it.que, it.faltaNombre, it.seSabe = M.SinLugar.Que(qid, it.pm)
		r[#r + 1] = it.que
		-- Se fabrica, se desencanta, la da otra misión...: en la ruta no hay dónde hacerla y solo podía mandarte a entregarla
		-- sin nada. Va a «Para después». La que de verdad no se sabe (las nuevas de Forever) sí entra: te lleva con quien la
		-- recibe.
		if it.sinCargar and it.seSabe then
			it.soloEntregar = true
			for _, g in ipairs(it.pm.objetivos) do if g.map then it.soloEntregar = nil end end
		end
	end
	-- Lo que no vale la pena: fallida, gris o muy lejos sin estar lista.
	if enLog and (it.fallida or (not it.listo and it.gris)) then
		it.sugerencia = "abandonar"
	elseif it.dentro or it.grupo or it.alto then
		it.sugerencia = "fuera"
	end
	-- 1.3.9 (5): «Para después», con su porqué (el resumen la lista aparte).
	-- 1.3.9 (revisión con el registro de Toxic): una gris sin terminar (que
	-- no da nada que valga la pena) también: la ruta empezaba mandándote a
	-- hacer misiones de nivel 11 a nivel 33, antes que las tuyas.
	it.grisSinValor = enLog and it.gris and not it.listo and not (M.GrisValiosa and M.GrisValiosa(qid)) or false
	if enLog and (it.dentro or it.grupo or it.alto or it.sinDatos or it.sinEntrega or it.grisSinValor) then
		-- El porqué más útil primero: lo que la saca de la ruta.
		-- (en mazmorra antes que «pide grupo»: dice más; y si además es gris, también)
		local por
		if dentro then por = dentro
		elseif it.grupo then por = it.elite and L["De élite: mejor en grupo"] or L["Pide grupo"]
		elseif it.alto then por = format(L["Nivel %d: aún te queda grande"], it.nivel)
		elseif it.grisSinValor then por = L["Ya no te da experiencia: suéltala o métela si quieres"]
		else por = r[1] or L["Para después"] end
		if it.gris and (it.dentro or it.grupo or it.alto) then por = por .. " \194\183 " .. L["ya no da XP"] end
		it.despues = por
		-- Orden de «Para después»: lo que aún da experiencia primero, lo gris al final.
		it.despuesOrden = (it.gris and 2 or 1)
	end
	return it
end

local function revisar(ceder)
	local Cp = CP()
	local desde = M.Aqui()
	local aqui = desde and desde.map
	local p = I.Jugador()
	local out, vistos = {}, {}
	ceder() -- (1.7.3)
	for _, qid in ipairs(delDiario()) do
		vistos[qid] = true
		out[#out + 1] = revisarUna(qid, desde, aqui, p, true, ceder)
		ceder()
	end
	-- Las agregadas a mano que no están en el registro (ya entregadas: fuera).
	local lista = extras()
	for i = #lista, 1, -1 do
		local qid = lista[i]
		if I.Hecha(qid) then
			table.remove(lista, i)
		elseif not vistos[qid] then
			vistos[qid] = true
			out[#out + 1] = revisarUna(qid, desde, aqui, p, false, ceder)
			ceder()
		end
	end
	table.sort(out, function(a, b)
		local la, lb = a.listo and 1 or 0, b.listo and 1 or 0
		if la ~= lb then return la > lb end
		return M.num(a.viaje, I.LEJOS) < M.num(b.viaje, I.LEJOS)
	end)
	-- Lo que quedó de misiones que ya no están se olvida.
	local marcas, incluir = pj().marcas, pj().incluir
	for qid in pairs(marcas) do if not vistos[qid] then marcas[qid] = nil end end
	for qid in pairs(incluir) do if not vistos[qid] then incluir[qid] = nil end end
	return out
end
Cr.RevisarAhora = revisar -- 1.5.9 (Hacer.lua): tu registro, revisado dentro de su tarea
-- 1.7.0 (Ajustar.lua): una de tu registro, la que acabas de tomar
function Cr.RevisarUna(qid, desde) return revisarUna(qid, desde, desde and desde.map, I.Jugador(), true) end

local generacion = 0 -- sube con cada cambio del registro (olvidar)

function Cr.Revisar(alTerminar)
	local ok, motivo = I.CodexListo()
	if not ok then return alTerminar(nil, motivo) end
	local gen = generacion
	T.Lanzar("cerrar:revisar", revisar, function(lista, err)
		-- (una revisión que empezó antes de una entrega no pisa a la de después)
		if lista and gen == generacion then revision = lista end
		alTerminar(lista, err and "error" or nil)
		M.Avisar("CERRAR")
	end)
end

function Cr.Lista() return revision end

-- 1.7.2 (15): el juego da algunos nombres un momento después: la línea de una sin lugar se completa al llegar.
local function completar()
	local cambio = false
	for _, it in ipairs(revision or {}) do
		if it.faltaNombre then
			local s, falta = M.SinLugar.Que(it.id, it.pm)
			if s ~= it.que then
				for i, x in ipairs(it.razones) do if x == it.que then it.razones[i] = s end end
				if it.despues == it.que then it.despues = s end
				it.que, it.faltaNombre, cambio = s, falta, true
			end
		end
	end
	if cambio then M.Avisar("CERRAR") end
end
do
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) == "table" and type(AD.AlNombre) == "function" then
		AD.AlNombre(function()
			for _, it in ipairs(revision or {}) do
				if it.faltaNombre then N.UnaSiNo("rutas.cerrar.nombres", 1, completar) return end
			end
		end)
	end
end

---------------------------------------------------------------------------
-- Qué entra al plan
---------------------------------------------------------------------------

-- Con el filtro, lo que marcaste a mano y lo que tiene sentido: una de
-- mazmorra o de grupo, o una que se fabrica o la da otra misión, queda fuera salvo que la pongas tú.
function Cr.Entra(it, filtro)
	if not it then return false end
	local marca = pj().marcas[it.id]
	if marca then return false end
	-- 1.5.9: «solo las listas» son solo las listas (y lo que metas a mano en este plan).
	if type(filtro) ~= "table" and (filtro or Cr.Filtro()) == "listas" and not it.listo and not aMano[it.id] then return false end
	if it.extra and not it.enLog then return not it.imposible end
	if not it.pm then return false end
	-- 1.3.9 (29): un plan con unas cuantas («las que tienen en común»).
	if type(filtro) == "table" then
		if type(filtro.solo) == "table" then return filtro.solo[it.id] == true end
		filtro = nil
	end
	if pj().incluir[it.id] then return true end
	if it.dentro or it.grupo or it.alto or it.grisSinValor or it.soloEntregar then return false end
	filtro = filtro or Cr.Filtro()
	if filtro == "listas" then return it.listo and true or false end
	if filtro == "zona" then return not it.otraZona end
	return true
end

-- Un clic en la lista: dentro o fuera del plan, sea cual sea el filtro.
function Cr.Alternar(qid)
	local it
	for _, x in ipairs(revision or {}) do if x.id == qid then it = x end end
	if Cr.EnPlan(qid, it) then
		Cr.Quitar(qid)
	else
		Cr.Agregar(qid)
	end
end

function Cr.EnPlan(qid, it)
	qid = tonumber(qid)
	if not qid then return false end
	if not it then
		for _, x in ipairs(revision or {}) do if x.id == qid then it = x end end
	end
	if it then return Cr.Entra(it) end
	if pj().marcas[qid] then return false end
	return esExtra(qid) or pj().incluir[qid] == true
end

-- Agregar una misión al plan: una del registro entra aunque el filtro la
-- deje fuera; otra (de la Enciclopedia) se agrega para tomarla y hacerla,
-- con lo que pide antes. -> true | false, por qué
function Cr.Agregar(qid)
	qid = tonumber(qid)
	if not qid then return false, L["No sé qué misión es."] end
	local p = pj()
	p.marcas[qid] = nil
	if I.EnRegistro(qid) then
		p.incluir[qid] = true
		Cr.AMano(qid)
	else
		if I.Hecha(qid) then return false, L["Ya la hiciste."] end
		local ok, motivo, info = D.Estado(qid)
		if not ok and D.Imposible(motivo) then return false, D.Texto(motivo, info) end
		if not esExtra(qid) then p.extra[#p.extra + 1] = qid end
	end
	revision = nil
	M.Avisar("CERRAR")
	return true
end

-- siempre: quitada desde el rastreador o AlfaRuta («quitada»), se queda fuera
-- aunque abras «Cerrar mis misiones» desde otro lado; sin él («fuera», las
-- casillas del resumen), solo para este plan (1.3.9, revisión 7).
function Cr.Quitar(qid, siempre)
	qid = tonumber(qid)
	if not qid then return false end
	local p = pj()
	p.incluir[qid] = nil
	aMano[qid] = nil
	for i = #p.extra, 1, -1 do if p.extra[i] == qid then table.remove(p.extra, i) end end
	if I.EnRegistro(qid) then p.marcas[qid] = siempre and "quitada" or "fuera" end
	revision = nil
	M.Avisar("CERRAR")
	return true
end

-- Para abandonar (con confirmación, en la página).
function Cr.MarcarAbandonar(qid, on)
	local p = pj()
	if on then p.marcas[qid] = "abandonar" elseif p.marcas[qid] == "abandonar" then p.marcas[qid] = nil end
	M.Avisar("CERRAR")
end

function Cr.Cuentas(lista)
	lista = lista or revision or {}
	local c = { listas = 0, faltan = 0, total = 0, entran = 0, fuera = 0, abandonar = 0, lejos = 0, otraZona = 0 }
	for _, it in ipairs(lista) do
		if it.enLog then
			c.total = c.total + 1
			if it.listo then c.listas = c.listas + 1 else c.faltan = c.faltan + 1 end
		end
		if pj().marcas[it.id] == "abandonar" then c.abandonar = c.abandonar + 1 end
		if Cr.Entra(it) then
			c.entran = c.entran + 1
			if it.lejos then c.lejos = c.lejos + 1 end
			if it.otraZona then c.otraZona = c.otraZona + 1 end
		else
			c.fuera = c.fuera + 1
		end
	end
	return c
end

-- Las listas para entregar (para Hoy, la página y los avisos): las de la
-- última revisión, o al momento si no hay.
function Cr.ListasAhora()
	-- 1.2.6: siempre al momento (la revisión guardada no se entera de una
	-- misión que queda lista al matar al último monstruo).
	local Cp = CP()
	local n = 0
	if not (Cp and Cp.MisionesDelDiario) then return 0 end
	for _, qid in ipairs(delDiario()) do
		if Cp.ListaParaEntregar(qid) then n = n + 1 end
	end
	return n
end

---------------------------------------------------------------------------
-- El camino de verdad entre las paradas
---------------------------------------------------------------------------

local function mundo(p)
	local Cp = CP()
	if not (p and p.map and p.x and p.y and Cp and Cp.MapaAMundo) then return nil end
	local c, wx, wy = Cp.MapaAMundo(p.map, p.x, p.y, p.f)
	return c, wx, wy
end

-- 1.7.0 (R2): lo que se camina de verdad de un lugar a otro, en segundos a tu paso: el buscador de la flecha lo
-- mide en el fondo (de muchos lugares a uno) y aquí se espera. Antes era la recta × 1,25: contra los caminos
-- de verdad, el mejor orden por rectas tardaba de más (Astranaar, la mitad más). Lo que no llega a tiempo o
-- queda a más de 4000 yd sigue con la recta; y lo ya medido se guarda para la siguiente ruta.
local MEDIR_ESPERA = 8   -- segundos: lo más que se espera
local MEDIR_LEJOS = 4000 -- yardas en recta: más lejos no se mide a pie
local MISMO_LUGAR = 35   -- yardas: un mismo lugar (el buscador mide por bloques de 33)
local PREGUNTAS = 240    -- viajes (vuelos, barcos) que se preguntan para una ruta

-- 1.7.2 (3): el jugador ya tocó Empezar y espera: lo medido hasta `seg` segundos basta para salir (lo demás, con la recta).
-- Lo que falta se sigue midiendo, y al acabar la ruta se acomoda sola si ahorra (H.Ajustar).
--   Cr.Prisa(seg | nil) ; Cr.Midiendo() -> cuántas medidas siguen en el fondo
-- 1.7.3: con prisa, un viaje ya preguntado (con grifo, barco...) no se pregunta otra vez: al quitar de la ruta lo que rinde
-- poco se piensa de nuevo con los mismos lugares. Se olvida al salir la ruta: la revisión de después pregunta todo otra vez.
local prisa, midiendo, yaPreguntado
local ANCHO_PRISA = 8 -- (caminos a medias que se guardan al ordenar; con todo medido, los 60 de Optimo.lua)
local function apurado()
	return prisa ~= nil and (GetTime and GetTime() or 0) >= prisa
end
function Cr.Prisa(seg)
	prisa = seg and (GetTime and GetTime() or 0) + seg or nil
	yaPreguntado = seg and {} or nil
	T.Prisa(seg ~= nil)
end
-- (pasado ese rato, lo que se sigue midiendo en el fondo le deja el cuadro a la ruta)
local function cederCon(ceder)
	return function(ya)
		if N.Tarea and N.Tarea.Urgente and apurado() then N.Tarea.Urgente("rutas.prisa") end
		return ceder(ya)
	end
end
midiendo = 0
function Cr.Midiendo() return midiendo end
Cr.Apurado = apurado -- (1.7.3: ¿ya se pasó la prisa? lo que falta, con lo que haya)

local function medirCaminos(grupos, ceder)
	local V = N.Viaje
	if not (V and V.MedirCaminatas and V.CostoCaminar) then return end
	local faltan = 0
	local function listo() faltan, midiendo = faltan - 1, max(0, midiendo - 1) end
	for i = 1, #grupos - 1 do
		local g = grupos[i]
		local l = { finos = true } -- (1.7.3: de cada parada, lo que se camina de verdad hasta salir de su pedazo)
		for j = i + 1, g.c and #grupos or 0 do -- (la vuelta cuesta lo mismo: una medida vale para los dos sentidos)
			local o = grupos[j]
			if o.c == g.c and (o.wx - g.wx) ^ 2 + (o.wy - g.wy) ^ 2 <= MEDIR_LEJOS ^ 2 then
				local _, como, sin = V.CostoCaminar(g.c, o.wx, o.wy, g.wx, g.wy)
				if como == false and not sin then l[#l + 1] = { o.wx, o.wy } end
			end
		end
		if #l > 0 then
			faltan, midiendo = faltan + 1, midiendo + 1
			if not V.MedirCaminatas(g.c, g.wx, g.wy, l, listo) then listo() end
		end
		ceder()
	end
	T.Esperar(function() return faltan <= 0 or apurado() end, MEDIR_ESPERA)
	return faltan <= 0
end

-- El medidor de una ruta: los puntos del mismo lugar van juntos; entre lugares, lo que se camina de verdad,
-- y si queda lejos (otra zona, otro continente) también los vuelos y los barcos del plan de viaje.
-- -> costo(a, b), costoDesde(punto) (desde donde estás, con la piedra), medido (bool: nada se quedó en línea recta
-- por falta de tiempo; recién llegado a una zona, el buscador espera a que el juego acabe de cargar)
local function medidor(puntos, desde, ceder, alAvanzar)
	local grupos, de = {}, {}
	for _, p in ipairs(puntos) do
		if p and not de[p] then
			local c, wx, wy = mundo(p)
			local g
			if c then
				for _, x in ipairs(grupos) do
					if x.c == c and (x.wx - wx) ^ 2 + (x.wy - wy) ^ 2 <= MISMO_LUGAR ^ 2 then g = x break end
				end
			end
			if not g then
				g = { p = p, c = c, wx = wx, wy = wy, i = #grupos + 1, fila = {} }
				grupos[#grupos + 1] = g
			end
			de[p] = g
		end
	end
	local V = N.Viaje
	local estimar = V and V.Estimar
	local directo = M.LineaRecta
	local n = #grupos
	local preguntas, vistas, total = 0, 0, max(1, n * (n + 1) / 2)
	local medido = medirCaminos(grupos, ceder) ~= false
	local deLugar = { velocidad = M.Paso() } -- (entre dos lugares, a tu paso: con montura, caminar le gana a más vuelos)
	local function preguntar(a, b, t)
		if not (estimar and (not t or t > DIRECTO) and preguntas < PREGUNTAS) then return t end
		local k = yaPreguntado and (a and format("%.5f:%.5f:%s", a.x, a.y, a.map) or "yo") .. format(">%.5f:%.5f:%s", b.x, b.y, b.map)
		local s = k and yaPreguntado[k]
		if s == nil then
			preguntas = preguntas + 1
			local ok
			ok, s = pcall(estimar, a, b, a and deLugar or nil)
			s = ok and type(s) == "number" and s or false
			if k and yaPreguntado then yaPreguntado[k] = s end
			ceder()
		end
		if s then return t and min(t, s) or s end
		return t
	end
	local function caminando(a, b)
		if V and V.CostoCaminar and a.c and a.c == b.c then
			local yd, como, alMenos = V.CostoCaminar(a.c, a.wx, a.wy, b.wx, b.wy)
			if como == true then return M.SegundosCamino(yd) end
			if como == "sinCamino" then return nil end
			-- (1.7.3: se midió hasta ahí sin llegar: queda al menos a eso, no a la recta)
			if type(alMenos) == "number" then return M.SegundosCamino(alMenos) end
		end
		return directo(a.p, b.p)
	end
	local desdeG = {}
	local mio = desde and de[desde]
	for i, g in ipairs(grupos) do
		local t = mio and mio ~= g and caminando(mio, g) or desde and directo(desde, g.p)
		desdeG[i] = preguntar(nil, g.p, t) or I.LEJOS
		for j = i + 1, n do
			local b = grupos[j]
			t = preguntar(g.p, b.p, caminando(g, b)) or directo(g.p, b.p) or I.LEJOS
			g.fila[j], b.fila[i] = t, t
			vistas = vistas + 1
		end
		ceder()
		if alAvanzar then alAvanzar(vistas / total) end
	end
	-- Nada queda más lejos que pasando por otro lugar de la ruta.
	for k, m in ipairs(grupos) do
		for i, g in ipairs(grupos) do
			local ik = i ~= k and g.fila[k]
			if ik then
				for j = 1, n do
					if j ~= i and j ~= k and ik + m.fila[j] < g.fila[j] then g.fila[j] = ik + m.fila[j] end
				end
				if desdeG[k] + m.fila[i] < desdeG[i] then desdeG[i] = desdeG[k] + m.fila[i] end
			end
		end
		ceder()
	end
	local function costo(a, b)
		if a == nil or b == nil then return I.LEJOS end
		if a == b then return 0 end
		local ga, gb = de[a], de[b]
		if a ~= desde and not (ga and gb) or ga and ga == gb then return I.Viaje(a, b) end
		if a == desde then return gb and desdeG[gb.i] or I.LEJOS end
		return ga.fila[gb.i] or I.LEJOS
	end
	local function costoDesde(p)
		local g = de[p]
		return g and desdeG[g.i] or nil
	end
	return costo, costoDesde, medido
end
Cr.Medidor = medidor

-- La nota de una parada: la zona y si queda lejos.
local function notaDe(pm, segundos, aqui)
	local map = pm.fin and pm.fin.map
	local partes = {}
	local zona = map and M.Zona(map)
	if zona and map ~= aqui then partes[#partes + 1] = format(L["En otra zona: %s"], zona) end
	if segundos and segundos >= LEJOS and segundos < I.LEJOS then partes[#partes + 1] = format(L["Queda lejos: unos %s de camino"], M.Minutos(segundos)) end
	if #partes == 0 then return nil end
	return concat(partes, ". ") .. "."
end

---------------------------------------------------------------------------
-- 1.3.9 (4): el mejor orden de verdad
---------------------------------------------------------------------------
-- Encima del planificador del motor (el camino más corto entre paradas):
--   * lo que tarda: el camino entre paradas (con vuelos y la piedra) más
--     un rato por cada objetivo, para el resumen («unos 55 min»).
-- 1.7.0 (R1): el orden es el que menos tarda (Optimo.lua: tomar tres, entregar dos, tomar otras...).
-- Antes dejaba las entregas al final de cada zona aunque alargara el camino.
local TRABAJO_MISION = 60 -- segundos por misión por terminar, más...
local TRABAJO_OBJETIVO = 25 -- ...por cada cosa que pide (matar, juntar, usar)
local TOPE_TRABAJO = 1200 -- (1.9.4: 600; lo que sueltan 3 de cada 10 pide más: el mismo tope de enemigos de Rinde.lua)
-- (1.5.5, NAV11: lo que tarda una recta sin camino medido sale de la cuenta de N.Viaje, M.SegundosRecta)
local OTRO_CONTINENTE = 1200 -- segundos: un barco o un vuelo largo
local OTRA_ZONA = 480 -- segundos: a otra zona sin camino medido
local FINAS = 60 -- paradas finas (tomar, hacer y entregar por separado) hasta este número
local HABLAR = 8 -- segundos: tomar o entregar una, ya con el PNJ

-- 1.7.9 (75): lo que se hace en una parada (matar, juntar, usar) va a tu ritmo medido (Hora.Factor: lo que
-- tardas de verdad ÷ lo planeado, entre 0,5 y 3, y 1 con menos de 5 medidas). El camino, no: ese ya es tu paso.
-- Se lee una vez por segundo (Optimo.lua pide muchas paradas seguidas).
local ritmoEn, ritmoF = -1e9, 1
function Cr.Ritmo()
	local t = GetTime and GetTime() or 0
	if t - ritmoEn >= 1 then
		ritmoEn = t
		local Ho = M.Hora
		local f = Ho and Ho.Factor and Ho.Factor() or 1
		ritmoF = (type(f) == "number" and f > 0) and f or 1
	end
	return ritmoF
end
function Cr.OlvidarRitmo() ritmoEn = -1e9 end -- (para el banco)

local function zonaDe(s) return s.inP and s.inP.map or nil end

-- Lo que toma una parada: hablar, o hacer lo que falta de la misión ahí (no lo que pide entera).
local function trabajo(s)
	local pm = s.pm
	local suelta = s.tipo == "T" and s.guarda and pm.hacer and #pm.hacer == 0 -- (no se sabe dónde se hace)
	if s.tipo ~= "O" and s.tipo ~= "Q" and not suelta then return pm.segundos or HABLAR end
	local Cp = CP()
	local lleva = I.EnRegistro(pm.q.id) and Cp and Cp.ObjetivosMision and Cp.ObjetivosMision(pm.q.id) or nil
	local n = 0
	for _, g in ipairs(s.metas or pm.objetivos or {}) do
		n = n + M.Rinde.Veces(g, M.Rinde.Faltan(g, lleva)) -- (1.9.4: los enemigos que hay que matar, no las cosas)
	end
	return min(TOPE_TRABAJO, TRABAJO_MISION / max(1, s.metas and pm.hacer and #pm.hacer or 1) + TRABAJO_OBJETIVO * n) * Cr.Ritmo()
end
Cr.Trabajo = trabajo -- (para el banco)

-- Lo que toma una ruta ya en orden (para el resumen), y cada parada se lleva los suyos (seg: el camino hasta ella y
-- lo que se hace ahí; hace: solo eso). -> { segundos, camino, zonas = { map... } }
local function contar(paradas, orden, desde, costo)
	local calc, vistas = { segundos = 0, camino = 0, zonas = {} }, {}
	-- Un tramo sin medida (otra zona sin camino medido) cuenta por su distancia
	-- en línea recta, no como «lejísimos».
	local function estimar(a, b2)
		if not (a and b2) then return 0 end -- (adentro no se sabe dónde estás)
		local t0 = costo(a, b2)
		if type(t0) == "number" and t0 < I.LEJOS then return t0 end
		-- 1.5.5 (NAV11): la recta × 1,25 a tu paso (la cuenta de todo Alfa, M.SegundosRecta);
		-- sin coordenadas del mundo, en el mismo mapa por su tamaño (antes «1 % ≈ 35 yd»).
		local yd, otro = M.Yardas(a, b2)
		if otro then return OTRO_CONTINENTE end
		yd = yd or M.YardasMapa(a, b2)
		if yd then return M.SegundosRecta(yd) end
		return OTRA_ZONA
	end
	local antes = desde
	for _, p in ipairs(orden) do
		local s = paradas[p]
		local va = estimar(antes, s.inP)
		s.hace = trabajo(s)
		s.seg = va + s.hace
		antes = s.outP or s.inP or antes
		calc.segundos, calc.camino = calc.segundos + s.seg, calc.camino + va
		local z = zonaDe(s)
		if z and not vistas[z] then vistas[z] = true calc.zonas[#calc.zonas + 1] = z end
	end
	return calc
end
Cr.FINAS = FINAS

-- Dos pasos seguidos de objetivos (matar, juntar, usar...) en el mismo
-- lugar se hacen uno: «Junto aquí: X y Y». Nunca junta entregas ni tomas.
local HACER = { kill = true, collect = true, interact = true, talk = true, complete = true, use = true, loot = true }
local function soloHacer(paso)
	if type(paso) ~= "table" or type(paso.goals) ~= "table" or #paso.goals == 0 then return nil end
	local lugar
	for _, g in ipairs(paso.goals) do
		if not HACER[g.t] then return nil end
		if not lugar and g.map and g.x and g.y then lugar = g end
	end
	return lugar
end
local function juntarCercanos(pasos)
	local out = {}
	for _, s in ipairs(pasos) do
		local prev = out[#out]
		local a, b = prev and soloHacer(prev), soloHacer(s)
		local junta = false
		if a and b then
			-- (1.5.5: sin coordenadas del mundo, en el mismo mapa por su tamaño: M.YardasMapa)
			local yd = M.YardasMapa(a, b)
			junta = yd ~= nil and yd <= GRUPO_YARDAS
		end
		if junta then
			for _, g in ipairs(s.goals) do prev.goals[#prev.goals + 1] = g end
			prev.alfaJuntos = prev.alfaJuntos or { prev.title }
			prev.alfaJuntos[#prev.alfaJuntos + 1] = s.title
			prev.title = format(L["Junto aquí: %s"], concat(prev.alfaJuntos, ", "))
			if prev.clave and s.clave then prev.clave = prev.clave .. "." .. s.clave end
			if prev.seg and s.seg then prev.seg, prev.hace = prev.seg + s.seg, prev.hace + s.hace end
			if not prev.note then prev.note = s.note end
		else
			out[#out + 1] = s
		end
	end
	for _, s in ipairs(out) do s.alfaJuntos = nil end
	return out
end
Cr.JuntarCercanos = juntarCercanos -- (para el banco)

-- 1.7.0 (R1): lo que se puede hacer en varios lados se hace en el que queda de paso en la ruta, o junto a otra parada
-- (al armarla era el más cercano a ti, aunque luego te sacara del camino). -> cuántas movió, deshacer()
local DE_PASO = 25 -- segundos: lo menos que ahorra mover una
local JUNTAS = 120 -- yardas: lo de una misma parada sigue junto
local VARIOS = 5 -- si pides cinco o más, que haya de dónde: nunca a un sitio con menos de los que hay donde iba
-- Cuántos hay en un sitio (hasta `tope`).
local function vecinos(sitios, p, tope)
	local n = 0
	for _, s in ipairs(sitios) do
		if n >= tope then break end
		local d = s.map == p.map and M.YardasMapa(p, s)
		if d and d <= JUNTAS then n = n + 1 end
	end
	return n
end
local function dePaso(paradas, orden, desde, ceder)
	local movidas, pos = {}, {}
	for k, i in ipairs(orden) do pos[i] = k end
	local function lugar(k) -- (el de la parada k de la ruta; 0: donde estás)
		local s = paradas[orden[k] or 0]
		if s then return s.outP or s.inP end
		return k == 0 and desde or nil
	end
	for k, i in ipairs(orden) do
		local s = paradas[i]
		local sitios = s.tipo == "O" and not s.fija and I.Sitios(s.metas[1])
		if sitios then
			-- Lo que cuesta donde está, y en cada sitio: entre las dos paradas donde menos alargue (después de tomarla
			-- y antes de entregarla).
			local resto, desdeK, hastaK = {}, 0, #orden - 1
			for j = 0, #orden do if j ~= k then resto[#resto + 1] = lugar(j) or false end end
			for _, d in ipairs(s.deps) do desdeK = max(desdeK, pos[d]) end
			for j = k + 1, #orden do
				for _, d in ipairs(paradas[orden[j]].deps) do if d == i then hastaK = min(hastaK, j - 2) end end
			end
			local function cuanto(p)
				local c
				for j = desdeK + 1, min(hastaK, #resto - 1) + 1 do
					local a, b = resto[j], resto[j + 1]
					local x = (a and I.Viaje(a, p) or 0) + (b and I.Viaje(p, b) - (a and I.Viaje(a, b) or 0) or 0)
					if not c or x < c then c = x end
				end
				return c or I.LEJOS
			end
			local mejor, cuesta = nil, cuanto(s.inP) - DE_PASO
			local hay = vecinos(sitios, s.metas[1], min(VARIOS, M.num(s.metas[1].count, 1)))
			for _, p in ipairs(sitios) do
				local c = p.map and p.x and p.y and cuanto(p) or I.LEJOS
				if c < cuesta and vecinos(sitios, p, hay) >= hay then mejor, cuesta = p, c end
				ceder()
			end
			-- (lo demás de esta parada, en su sitio más cercano a ese: si no lo hay, no se mueve)
			local todas = { mejor }
			for m = 2, mejor and #s.metas or 0 do
				local g = s.metas[m]
				local cerca, yd = nil, JUNTAS
				for _, p in ipairs(g.map and (I.Sitios(g) or { g }) or {}) do
					local d = M.YardasMapa(mejor, p)
					if d and d <= yd then cerca, yd = p, d end
				end
				if g.map and not cerca then mejor = nil break end
				todas[m] = cerca or false
			end
			if mejor then
				local antes = { p = M.Copia(s.inP), metas = {} }
				for m, g in ipairs(s.metas) do
					antes.metas[m] = { g.map, g.x, g.y, g.f, g.z, g.spots, g.spread }
					if todas[m] and todas[m] ~= g then I.Mover(g, todas[m]) end
				end
				local p, g = s.inP, s.metas[1]
				p.map, p.x, p.y, p.f = g.map, g.x, g.y, g.f
				movidas[#movidas + 1] = { s = s, antes = antes }
			end
		end
	end
	return #movidas, function()
		for _, v in ipairs(movidas) do
			local p, o = v.s.inP, v.antes.p
			p.map, p.x, p.y, p.f = o.map, o.x, o.y, o.f
			for m, g in ipairs(v.s.metas) do
				local l = v.antes.metas[m]
				g.map, g.x, g.y, g.f, g.z, g.spots, g.spread = l[1], l[2], l[3], l[4], l[5], l[6], l[7]
			end
		end
	end
end
Cr.VUELTAS_DE_PASO = 2

-- 1.7.0 (R1): unas misiones (partes: las de I.PasosMision) hechas pasos, en el orden que menos tarda desde donde
-- estás -> pasos, punto final, { segundos, camino, zonas, ahorra, sinMedir }, costo, deshacer()
--   op.cupo: las que caben en tu diario      op.costo: los caminos, si ya los mediste (para comparar dos rutas)
--   op.paradas: las paradas, si ya las tienes
--   op.quieto: lo que se puede hacer en varios lados se queda donde lo dejó la vuelta de antes (1.7.3: con prisa)
--   op.antes(paradas, costo) -> orden, segundos: la ruta que ya llevabas; solo se cambia si la nueva ahorra
--       op.cambia segundos (los que ahorra, en calc.ahorra)
--   deshacer(): lo que se puede hacer en varios lados vuelve a donde estaba. Va con la ruta que solo se pensó para
--   comparar: si no, la que sí se usa se quedaba con los lugares que le convenían a la otra.
function Cr.EnOrden(partes, desde, ceder, op)
	op = op or {}
	if prisa then ceder = cederCon(ceder) end
	local paradas = op.paradas or P.Paradas(partes, FINAS)
	local costo, medido = op.costo, true
	if not costo then costo, medido = Cr.MedirParadas(paradas, desde, ceder) end
	local como = { ceder = ceder, cupo = op.cupo, ancho = apurado() and ANCHO_PRISA or nil }
	local orden, camino = P.Ordenar(paradas, desde, costo, como)
	local antes, suyo, costoAntes, movidas = nil, nil, costo, {}
	local function desandar()
		for k = #movidas, 1, -1 do movidas[k]() end
		movidas = {}
	end
	if op.antes then antes, suyo = op.antes(paradas, costo) end
	for _ = 1, op.quieto and 0 or apurado() and 1 or Cr.VUELTAS_DE_PASO do
		local n, deshacer = dePaso(paradas, orden, desde, ceder)
		if n == 0 then break end
		local costo2 = Cr.MedirParadas(paradas, desde, ceder)
		local orden2, camino2 = P.Ordenar(paradas, desde, costo2, como)
		if camino2 > camino - 1 then deshacer() break end
		orden, camino, costo, movidas[#movidas + 1] = orden2, camino2, costo2, deshacer
	end
	local ahorra = antes and suyo - camino or nil
	if ahorra and ahorra < (op.cambia or 0) then
		desandar()
		orden, costo, ahorra = antes, costoAntes, nil
	end
	local calc = contar(paradas, orden, desde, costo)
	calc.ahorra, calc.sinMedir = ahorra, not medido or nil
	calc.paradas, calc.orden = paradas, orden -- (1.7.2: Rinde.lua, lo que suma cada misión)
	local pasos, fin = P.PasosEnOrden(paradas, orden, desde)
	return juntarCercanos(pasos), fin, calc, costo, desandar
end

-- El medidor de unas paradas -> costo(a, b) entre sus lugares y desde donde estás, medido (ver medidor)
function Cr.MedirParadas(paradas, desde, ceder)
	local puntos = { desde }
	for _, s in ipairs(paradas) do
		puntos[#puntos + 1] = s.inP
		if s.outP ~= s.inP then puntos[#puntos + 1] = s.outP end
	end
	local costo, _, medido = medidor(puntos, desde, ceder)
	return costo, medido
end

---------------------------------------------------------------------------
-- Armar la guía
---------------------------------------------------------------------------

-- «Para después»: lo que aún da experiencia primero (de más nivel a menos), lo gris al final.
local function ordenarDespues(l)
	table.sort(l, function(a, b)
		if (a.orden or 1) ~= (b.orden or 1) then return (a.orden or 1) < (b.orden or 1) end
		if (a.nivel or 0) ~= (b.nivel or 0) then return (a.nivel or 0) > (b.nivel or 0) end
		return tostring(a.titulo) < tostring(b.titulo)
	end)
end

local function armar(lista, filtro, idx, ceder, alAvanzar)
	local desde = M.Aqui()
	local aqui = desde and desde.map
	local marcas = pj().marcas
	local ahora, despues, fuera, notas = {}, {}, {}, {}
	local nivelExtra = 0
	local usadas = {}
	local antesDe = {} -- [qid] = lo que se agregó antes (Disp.TextoAntes)
	for _, it in ipairs(lista) do
		if Cr.Entra(it, filtro) then
			if it.enLog then
				ahora[#ahora + 1] = it.pm
				usadas[it.id] = true
			else
				-- Agregada a mano: su cadena (las previas que falten, en orden).
				local des = D.Desbloquear(it.id)
				if des.motivo then
					notas[#notas + 1] = format(L["%s no entra: %s."], M.Citar(it.titulo), D.Texto(des.motivo, des.info))
				else
					if des.linea then
						notas[#notas + 1] = format(L["%s pide %s: apréndela antes."], M.Citar(it.titulo), D.NombreProfesion(des.linea))
					end
					if des.antes then antesDe[it.id] = des.antes end
					local destino = des.nivel and despues or ahora
					if des.nivel then nivelExtra = max(nivelExtra, des.nivel) end
					for _, qid in ipairs(des.cadena) do
						if not usadas[qid] and not I.Hecha(qid) then
							usadas[qid] = true
							local C = CX()
							local q = C and C.Mision(qid)
							local pm = q and I.PasosMision(q, desde, ceder)
							if pm then
								pm.q = q
								destino[#destino + 1] = pm
							else
								notas[#notas + 1] = format(L["No sé dónde se entrega %s: la saqué de la ruta de entregas."], M.Citar(M.TituloMision(qid)))
							end
						end
						ceder()
					end
				end
			end
		elseif it.enLog then
			fuera[#fuera + 1] = it
		end
	end
	if #ahora + #despues == 0 then
		local dl = {}
		for _, it in ipairs(fuera) do
			if it.despues and not marcas[it.id] then dl[#dl + 1] = { id = it.id, titulo = it.titulo, por = it.despues, nivel = it.nivel, orden = it.despuesOrden, puede = it.pm ~= nil } end
		end
		ordenarDespues(dl)
		return nil, "nada", nil, nil, nil, { despues = dl }
	end
	-- Los puntos de todas las paradas, para medir el camino una vez.
	local puntos = { desde }
	for _, grupo in ipairs({ ahora, despues }) do
		for _, s in ipairs(P.Paradas(grupo, FINAS)) do
			puntos[#puntos + 1] = s.inP
			if s.outP ~= s.inP then puntos[#puntos + 1] = s.outP end
		end
	end
	local costo, costoDesde = medidor(puntos, desde, ceder, alAvanzar)
	-- Cada parada dice su zona y si queda lejos; el plan avisa una vez cuántas
	-- entregas quedan en otras zonas y cuáles son.
	local zonas, otras, lejos = {}, 0, 0
	for _, grupo in ipairs({ ahora, despues }) do
		for _, pm in ipairs(grupo) do
			local s = pm.fin and costoDesde(pm.fin)
			pm.nota = notaDe(pm, s, aqui)
			local map = pm.fin and pm.fin.map
			if map and map ~= aqui then
				otras = otras + 1
				local z = M.Zona(map)
				if z and not zonas[z] then zonas[z] = true zonas[#zonas + 1] = z end
			end
			if s and s >= LEJOS and s < I.LEJOS then lejos = lejos + 1 end
		end
	end
	if otras > 0 then
		notas[#notas + 1] = format(otras == 1 and L["%d entrega queda en otra zona: %s."] or L["%d entregas quedan en otras zonas: %s."], otras, concat(zonas, ", "))
	end
	if lejos > 0 then
		notas[#notas + 1] = format(lejos == 1 and L["%d parada queda a más de 10 minutos: la flecha te dice si conviene volar o usar tu piedra de hogar."]
			or L["%d paradas quedan a más de 10 minutos: la flecha te dice si conviene volar o usar tu piedra de hogar."], lejos)
	end
	local pasos, _, calc = Cr.EnOrden(ahora, desde, ceder, { costo = costo })
	-- Lo que pide un nivel: misiones de XP para llegar y el paso que lo espera.
	if #despues > 0 then
		if nivelExtra > I.Jugador().level then
			if idx then
				local ctx = { p = I.Jugador(), nivel = I.NivelDecimal(), real = I.Jugador().level, pos = desde, ancla = desde,
					usadas = usadas, puntos = {}, xp = 0, oro = 0 }
				local pt = { quests = {}, notas = notas }
				P.SubirHasta(ctx, nivelExtra, pt, idx, ceder)
				if #pt.antes > 0 then
					local xp = P.PasosMisiones(pt.antes, desde, ceder, notas)
					for _, s in ipairs(xp) do pasos[#pasos + 1] = s end
				end
			end
			pasos[#pasos + 1] = P.PasoNivel(nivelExtra)
		end
		local mas, _, luego = Cr.EnOrden(despues, desde, ceder, { costo = costo })
		for _, s in ipairs(mas) do pasos[#pasos + 1] = s end
		calc.segundos = calc.segundos + luego.segundos
		local vistas = {}
		for _, z in ipairs(calc.zonas) do vistas[z] = true end
		for _, z in ipairs(luego.zonas) do if not vistas[z] then calc.zonas[#calc.zonas + 1] = z end end
	end
	if #pasos == 0 then return nil, "vacio" end
	P.MarcarAntes(pasos, antesDe)
	local ultimo = pasos[#pasos]
	-- 1.3.9 (revisión): lo que quedó fuera, en una sola nota (antes, una por
	-- misión: 13 renglones al final del plan) y con su porqué de verdad
	-- (decía «la dejaste fuera» de las que solo dejó fuera el atajo).
	local porque = {}
	for _, it in ipairs(fuera) do
		local por
		if marcas[it.id] == "abandonar" then por = L["la marcaste para abandonar"]
		elseif marcas[it.id] == "fuera" or marcas[it.id] == "quitada" then por = L["la dejaste fuera"]
		elseif it.despues then por = it.despues
		elseif filtro == "listas" and not it.listo then por = L["aún no está lista"]
		elseif filtro == "zona" and it.otraZona then por = L["está en otra zona"]
		else por = it.razones[1] or L["la dejaste fuera"] end
		porque[#porque + 1] = format(L["%s (%s)"], M.Citar(it.titulo), por)
	end
	if #porque > 0 then
		local MAX = 4
		local lista = concat(porque, "; ", 1, math.min(MAX, #porque))
		if #porque > MAX then lista = lista .. "; " .. format(L["y %d más"], #porque - MAX) end
		ultimo.goals[#ultimo.goals + 1] = { t = "note", text = format(L["Fuera de esta ruta de entregas: %s."], lista) }
	end
	local listas, total = 0, #ahora + #despues
	for _, pm in ipairs(ahora) do if pm.listo then listas = listas + 1 end end
	if listas == total then
		P.Anotar(pasos[1], format(total == 1 and L["%d misión por entregar, en el orden más corto."] or L["%d misiones por entregar, en el orden más corto."], total))
	else
		P.Anotar(pasos[1], format(listas == 1 and L["%d misiones por cerrar (1 lista para entregar), en el orden más corto."]
			or L["%d misiones por cerrar (%d listas para entregar), en el orden más corto."], total, listas))
	end
	P.Anotar(pasos[1], L["La flecha usa vuelos y tu piedra de hogar cuando conviene."])
	local dentro = {}
	for _, grupo in ipairs({ ahora, despues }) do
		for _, pm in ipairs(grupo) do dentro[pm.q.id] = true end
	end
	-- 1.3.9 (6): lo que el resumen cuenta antes de salir.
	local xp = 0
	for qid in pairs(dentro) do xp = xp + M.num(M.XPMision(qid), 0) end
	local despuesL = {}
	for _, it in ipairs(fuera) do
		if it.despues and not marcas[it.id] then despuesL[#despuesL + 1] = { id = it.id, titulo = it.titulo, por = it.despues, nivel = it.nivel, orden = it.despuesOrden, puede = it.pm ~= nil } end
	end
	ordenarDespues(despuesL)
	local info = { segundos = calc.segundos, zonas = calc.zonas, xp = xp, misiones = total, listas = listas, despues = despuesL }
	return pasos, nil, notas, listas == total, dentro, info
end

-- Lo que el plan vio del registro al armarse: { filtro, log = { [qid] = lista? }, dentro = { [qid] = true } }
-- (Cr.AlDia lo compara con el registro de ahora).
local function selloDe(lista, filtro, dentro)
	local log = {}
	for _, it in ipairs(lista or {}) do
		if it.enLog then log[it.id] = it.listo and true or false end
	end
	return { filtro = filtro, log = log, dentro = dentro or {} }
end

function Cr.Armar(opts, alTerminar)
	opts = opts or {}
	local filtro = opts.filtro or Cr.Filtro()
	local ok, motivo = I.CodexListo()
	if not ok then return alTerminar(nil, motivo) end
	local function conLista(lista)
		local function seguir(idx)
			T.Lanzar("cerrar:armar", function(ceder)
				local pasos, por, notas, soloEntregar, dentro, info = armar(lista, filtro, idx, ceder, opts.alAvanzar)
				return { pasos = pasos, por = por, notas = notas, solo = soloEntregar, dentro = dentro, info = info }
			end, function(res, err)
				if not res or not res.pasos then
					return alTerminar(nil, err and "error" or (res and res.por) or "vacio", nil, selloDe(lista, filtro), res and res.info)
				end
				local mapa
				for _, s in ipairs(res.pasos) do
					for _, g in ipairs(s.goals) do if g.map then mapa = g.map break end end
					if mapa then break end
				end
				local def = M.Guias.Def(M.Guias.IdLiberar(), res.solo and L["Entregar mis misiones"] or L["Terminar mis misiones"], res.pasos, {
					zone = mapa, pitch = L["Tus misiones abiertas, para terminarlas y entregarlas por el camino más corto."],
				})
				alTerminar(def, nil, res.notas, selloDe(lista, filtro, res.dentro), res.info)
			end)
		end
		-- Con agregadas que piden nivel hace falta el índice (misiones de XP).
		local pide = false
		for _, it in ipairs(lista) do if it.extra and not it.enLog and it.bloqueo == "nivel" then pide = true end end
		if pide then I.Pedir(function(idx) seguir(idx) end) else seguir(nil) end
	end
	-- Siempre con el registro de ahora.
	Cr.Revisar(function(lista, m)
		if not lista then return alTerminar(nil, m) end
		conLista(lista)
	end)
end

-- 1.3.9: instalar y abrir un plan ya armado (el resumen lo llama con
-- «Empezar»). -> ok, por qué ("motor" | "tabs" | nil)
function Cr.Instalar(def, notas, sello, callado)
	-- Pedido con un clic: empieza limpio, sin los pasos que omitiste en
	-- un plan anterior (Guias.Olvidar). El rearmado solo (Cr.Actualizar)
	-- sí conserva lo hecho.
	M.Guias.Olvidar(def.id)
	-- Y las misiones de tu registro que omitiste con «Omitir esta misión»
	-- (1.2.3): el motor las guarda por misión, para todas las guías, y
	-- sin esto cada plan nuevo las seguía saltando y quedaba sin paso.
	-- Pediste cerrarlas: vuelven.
	local Gu = M.Guia
	if Gu and Gu.MisionOmitida and Gu.OmitirMision then
		for qid in pairs(sello and sello.dentro or {}) do
			if Gu.MisionOmitida(qid) then Gu.OmitirMision(qid, false) end
		end
	end
	if not M.Guias.Instalar(def) then
		M.Aviso(L["No armé la ruta de entregas"], L["No pude abrir la guía. Prueba en un momento; si sigue, cuéntanos con /alfa reportar."], { icono = "ic-aviso", tono = "aviso" })
		return false, "motor"
	end
	pj().liberarSello = sello
	local i, por = M.Guias.Abrir(def.id)
	-- Que abra en su paso de ahora, no en uno que mirabas del plan viejo
	-- (el motor puede volver a guardar ese paso al cambiar la guía).
	if i and Gu and Gu.PasoVivo and Gu.Indice and Gu.Ir then
		local vivo = Gu.PasoVivo()
		if vivo and Gu.Indice() ~= vivo then pcall(Gu.Ir, vivo) end
	end
	if not callado then
		for k, n in ipairs(notas or {}) do
			if k > 3 then break end
			M.Aviso(L["Ojo con tu ruta de entregas"], n, { icono = "ic-info", tono = "aviso" })
		end
		if i then
			M.Aviso(L["Ruta de entregas en marcha"], L["Sigue la flecha: las paradas van en el orden más corto, juntas por PNJ."], { lobo = "aullando" })
		end
	end
	if not i and por == "tabs" then
		M.EnCurso.AvisoLleno(L["Es el máximo a la vez. Quita una que ya no uses y vuelve a armar tu ruta de entregas."])
	end
	M.Avisar("SEGUIR", "liberar")
	return i ~= nil, por
end

-- Un clic: arma, instala y abre la guía; avisa qué hizo (con un filtro
-- dado: «Una hora de caza», «Entregar»). Sin filtro, el plan de punta a
-- punta con su resumen (CerrarTodo.lua).
function Cr.Ahora(filtro, alListo)
	if filtro == nil and M.CerrarTodo then return M.CerrarTodo.Abrir({ origen = "ahora", alListo = alListo }) end
	Cr.OlvidarAMano()
	M.Aviso(L["Armando «Terminar mis misiones»…"], L["Alfa mide los caminos (vuelos y piedra de hogar): tarda unos segundos."], { icono = "ic-misiones" })
	Cr.Armar({ filtro = filtro }, function(def, motivo, notas, sello)
		if not def then
			local texto = (motivo == "nada" or motivo == "vacio") and L["No tienes misiones para esta ruta de entregas con ese filtro."] or I.TextoMotivo(motivo)
			M.Aviso(L["No armé la ruta de entregas"], texto, { icono = "ic-aviso", tono = "aviso", pedido = true }) -- (1.7.8, 27: responde a tu clic)
			if alListo then alListo(false) end
			return
		end
		local ok = Cr.Instalar(def, notas, sello)
		if alListo then alListo(ok) end
	end)
end

-- Abandona las marcadas, con la confirmación del Kit.
function Cr.AbandonarMarcadas()
	local ids, nombres = {}, {}
	for _, it in ipairs(revision or {}) do
		if pj().marcas[it.id] == "abandonar" and it.enLog then
			ids[#ids + 1] = it.id
			if #nombres < 6 then nombres[#nombres + 1] = "\194\183 " .. (it.titulo or "") end
		end
	end
	if #ids == 0 then return false end
	if #ids > #nombres then nombres[#nombres + 1] = format(L["y %d más"], #ids - #nombres) end
	M.K.Dialogo({
		titulo = format(#ids == 1 and L["¿Abandonar %d misión?"] or L["¿Abandonar %d misiones?"], #ids),
		texto = concat(nombres, "\n") .. "\n\n" .. L["Salen de tu registro. Para hacerlas otra vez tendrías que volver a pedirlas."],
		aceptar = L["Abandonar"], peligro = true,
		alAceptar = function()
			local n = P.Abandonar(ids)
			M.Aviso(M.Plural(n, L["Abandonaste %d misión"], L["Abandonaste %d misiones"]), nil, { icono = "ic-exito" })
			revision = nil
			M.Avisar("CERRAR")
		end,
	})
	return true
end

---------------------------------------------------------------------------
-- El plan al día con tu registro
---------------------------------------------------------------------------
-- El plan se arma con el registro de ese momento. Si mientras lo sigues
-- tomas una misión nueva (la que te da el PNJ al entregarle otra, aunque se
-- llame igual) o, en "Entregar mis misiones", una queda lista, el plan
-- abierto se arma otra vez solo, sin preguntar: el motor lleva lo hecho a la
-- guía nueva y la nueva misión entra con sus objetivos antes de su entrega.
-- En combate espera a que termine.

local ESPERA = 3 -- segundos sin cambios en el registro antes de rearmar
local programado, trasCombate, rearmando = false, false, false

-- ¿El registro de ahora trae algo que el plan no vio al armarse?
function Cr.AlDia()
	local s = pj().liberarSello
	if type(s) ~= "table" or type(s.log) ~= "table" then return true end
	local Cp = CP()
	if not (Cp and Cp.MisionesDelDiario) then return true end
	for _, qid in ipairs(delDiario()) do
		local antes = s.log[qid]
		if antes == nil and not pj().marcas[qid] then return false end
		if s.filtro == "listas" and antes == false and Cp.ListaParaEntregar(qid) then return false end
	end
	-- 1.3.9 (8): una del plan que dejaste (abandonada, no entregada) también lo rehace.
	if type(s.dentro) == "table" then
		for qid in pairs(s.dentro) do
			if s.log[qid] ~= nil and not (Cp.EnMision and Cp.EnMision(qid)) and not I.Hecha(qid) then return false end
		end
	end
	return true
end

-- 1.3.9 (revisión 6): cuántas de tu registro entrarían a un plan nuevo. Las
-- que el plan dejó «Para después» (élite, muy altas, grises, sin datos) o que
-- quitaste no cuentan: con solo esas, lo que sigue es otra guía.
-- -> número
function Cr.QuedanParaPlan()
	local Cp = CP()
	if not (Cp and Cp.MisionesDelDiario) then return 0 end
	local marcas = pj().marcas
	local enLista = {}
	for _, it in ipairs(revision or {}) do enLista[it.id] = it end
	local s = pj().liberarSello
	s = type(s) == "table" and type(s.log) == "table" and s or nil
	local n = 0
	for _, qid in ipairs(delDiario()) do
		local it = enLista[qid]
		local entra
		if marcas[qid] then
			entra = false
		elseif it then
			entra = Cr.Entra(it)
		elseif s then
			local antes = s.log[qid]
			-- Nueva desde que se armó, o del plan y todavía sin entregar; una que
			-- el atajo «solo listas» dejó fuera, si ya está lista.
			entra = antes == nil or (type(s.dentro) == "table" and s.dentro[qid] == true)
				or (s.filtro == "listas" and antes == false and Cp.ListaParaEntregar and Cp.ListaParaEntregar(qid) and true or false)
		else
			entra = true
		end
		if entra then n = n + 1 end
	end
	return n
end

-- Rearma el plan abierto con el registro de ahora, sin avisos de armado; dice
-- qué entró. fn(bien) al terminar.
function Cr.Actualizar(alListo)
	local s = pj().liberarSello
	-- Un plan de una versión anterior no guardó qué vio: se rearma callado.
	local callado = type(s) ~= "table"
	local antes = not callado and type(s.dentro) == "table" and s.dentro or {}
	rearmando = true
	local filtro = not callado and s.filtro or nil
	if callado then
		local viejo = type(pj().especiales) == "table" and pj().especiales.liberar
		if type(viejo) == "table" and viejo.title == L["Entregar mis misiones"] then filtro = "listas" end
	end
	Cr.Armar({ filtro = filtro }, function(def, motivo, _, sello)
		rearmando = false
		local bien = false
		-- Sin nada que hacer (todo lo demás entregado) el plan se queda como está.
		if def and M.Guias.Instalar(def) then
			bien = true
			local nuevas = {}
			for qid in pairs(sello and sello.dentro or {}) do
				if not antes[qid] then nuevas[#nuevas + 1] = M.Citar(M.TituloMision(qid)) end
			end
			table.sort(nuevas)
			if #nuevas > 0 and not callado then
				local lista = #nuevas > 3 and (concat(nuevas, ", ", 1, 3) .. " " .. format(L["y %d más"], #nuevas - 3)) or concat(nuevas, ", ")
				M.Aviso(L["«Terminar mis misiones» está al día"], format(#nuevas == 1 and L["Entró %s, con lo que pide antes de entregarla."]
					or L["Entraron %s, con lo que piden antes de entregarlas."], lista), { icono = "ic-misiones" })
			end
		end
		-- Lo visto se guarda aunque no entrara nada: no se vuelve a rearmar por lo mismo.
		if sello then pj().liberarSello = sello end
		if alListo then alListo(bien) end
	end)
end

local function revisarPlanAbierto()
	programado = false
	if not M.Guias.Abierta(M.Guias.IdLiberar()) then return end
	if InCombatLockdown and InCombatLockdown() then trasCombate = true return end
	if rearmando or T.Corriendo("cerrar:armar") or T.Corriendo("cerrar:revisar") then
		programado = true
		N.Despues(ESPERA, revisarPlanAbierto)
		return
	end
	if type(pj().liberarSello) ~= "table" or not Cr.AlDia() then Cr.Actualizar() end
end

local function programar()
	if programado then return end
	programado = true
	N.Despues(ESPERA, revisarPlanAbierto)
end

-- El registro cambió: la revisión vieja ya no vale.
local function olvidar()
	revision = nil
	generacion = generacion + 1
	M.Avisar("CERRAR")
	programar()
end
N.Evento("QUEST_ACCEPTED", olvidar)
N.Evento("QUEST_REMOVED", olvidar)
N.Evento("QUEST_TURNED_IN", olvidar)
-- "Entregar mis misiones": una que queda lista entra (la mira el sello, barato).
-- 1.4.9 (O29): una vez por ráfaga y solo si el registro cambió (N.AlDiario).
M.AlDiario("cerrar", function()

	local s = pj().liberarSello
	if type(s) == "table" and s.filtro == "listas" then programar() end
end)
N.Evento("PLAYER_REGEN_ENABLED", function()
	if trasCombate then trasCombate = false programar() end
end)
