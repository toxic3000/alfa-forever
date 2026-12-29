-- Alfa - Mazmorras: qué misiones de una mazmorra puedes tomar ya y qué le
-- falta a cada una de las demás (toxic3000 / La Jauría). GPL-3.0.
--
-- La regla (docs/PLAN-1.0.md, "Pedidos agregados"): Alfa nunca te manda a una
-- misión que todavía no puedes tomar. «Prepárame» recoge solo las que ya
-- puedes tomar y dice qué les falta a las otras.
--
-- 1.5.0 (R42): todo propio, sin el motor. Las misiones de la mazmorra salen de
-- los datos de Alfa (D.Misiones); se recoge lo que ya puedes tomar con la regla
-- de siempre (una misión se ofrece desde un nivel debajo del suyo, nunca debajo
-- del que pide el juego), con la primera previa de su cadena que te falta; una
-- cuya cadena pasa por una previa de un nivel que aún no tienes espera, con su
-- porqué. «Prepárame» arma un plan de Alfa (Mis planes: ir a quien la da, tomarla,
-- y al final la entrada) y lo sigue con la flecha; «Entregar», otro igual con
-- quien recibe cada una.
-- 1.9.6 (4): «Prepárame» recoge las listas hoy; las que piden otras antes van aparte, con sus pasos (e.cadena).
--
--   P.Estado(key) -> e      (en caché hasta que cambie tu registro o tu nivel)
--     e.recoger  = { t, ... }    las que se recogen hoy, sin nada antes (t del plan: quest, rec, giver)
--     e.cadena   = { { q, pasos, t }, ... }   (1.9.6) las que piden otras antes, con cuántos pasos: «Prepárame» no
--                                te manda por ellas; cada una arma su plan (P.Cadena, con Rutas/Previas.lua)
--     e.esperan  = { { q, nivel, previa }, ... }   esperan tu nivel o una previa
--     e.listas   = n             en tu registro, listas para entregar fuera
--     e.llevas   = n             de sus misiones en tu registro
--     e.afuera   = { [qid] = true }   (1.9.6) las listas que se entregan afuera: ya no son motivo para ir
--     e.lista    = { fila, ... } todas las tuyas, para la pestaña Misiones:
--        fila = { q, grupo, estado, texto, tono, nivel, llevame = punto | nil, etiqueta }
--        grupo: "recoger" | "registro" | "cadena" | "despues" | "otras" | "hechas"
--   P.Cuentan(key) -> { fila, ... }   (1.9.6) las que puedes hacer con tu nivel: las que llevas, las de hoy, las que piden
--       otras antes y las que empiezan adentro (ni grises, ni cerradas, ni de otra clase, ni de más nivel)
--   P.PorGris(key) -> n, nivel | nil  (1.9.6) cuántas de esas se quedan grises al llegar a ese nivel (hasta P.ANTES_GRIS arriba)
--   P.FraseGris(key) -> texto | nil
--   P.Cadena(qid) -> true si armó el plan con lo que pide antes
--   P.Frase(e) -> texto      lo que hará «Prepárame», en una o dos frases
--   P.Preparar(key) -> true  recoge lo que puedes tomar y te lleva a la entrada
--   P.Entregar(key) -> true  la guía para entregar lo que terminaste
--   P.Entrada(key) -> true   solo la flecha a la entrada
--   P.Entrenar(primero) -> { punto, nombre, n, costo } | nil   (1.7.7, 34: tu instructor de paso, si
--       tienes qué aprender, te alcanza y el rodeo antes de `primero` es de 3 minutos o menos)

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = N.Textos(M.EN)
local D = M.D

local type, ipairs, pairs, tostring, format, concat = type, ipairs, pairs, tostring, string.format, table.concat
local max = math.max

local P = {}
M.P = P

local llamar = D.Llamar

local function hecha(id)
	local C = N.Cliente
	return C and llamar(C.MisionHecha, id) == true or false
end

local function enRegistro(id)
	local C = N.Cliente
	return C and llamar(C.EnMision, id) == true or false
end

-- «Título»: en español, con las comillas de los textos de Alfa (« »); en
-- otro idioma, con las de ese cliente (A.Quoted del motor), como el texto
-- traducido que las rodea. Un título que ya trae sus comillas se queda así.
local function citar(t)
	if type(t) ~= "string" or t == "" then return "" end
	if not N.espanol then
		local q = N.Comillas and llamar(N.Comillas, t)
		if type(q) == "string" and q ~= "" then return q end
	end
	if t:find("\194\171", 1, true) or t:find("\194\187", 1, true) then return t end
	return "\194\171" .. t .. "\194\187"
end
P.Citar = citar

-- Una lista de títulos: «A», «B» y «C».
local function titulos(lista)
	local t = {}
	for i, q in ipairs(lista) do t[i] = citar(q.title) end
	if #t <= 1 then return t[1] or "" end
	return format(L["%s y %s"], concat(t, ", ", 1, #t - 1), t[#t])
end

---------------------------------------------------------------------------
-- La caché: se olvida al tomar, entregar o abandonar una misión y al subir
-- de nivel (la página se repinta sola por esos mismos eventos).
---------------------------------------------------------------------------
local cache = {}
function P.Olvidar() cache = {} end
for _, ev in ipairs({ "QUEST_ACCEPTED", "QUEST_TURNED_IN", "QUEST_REMOVED", "PLAYER_LEVEL_UP" }) do
	N.Evento(ev, function() P.Olvidar() end)
end

-- 1.3.7: QUEST_LOG_UPDATE llega con cada botín y cada enemigo que cuenta.
-- Antes borraba todo y el plan se rehacía cada vez; ahora solo se apunta, y
-- al pedir un estado se mira la firma del registro (qué misiones llevas y
-- cuáles están listas): si no cambió, se queda lo calculado. El avance de un
-- objetivo («3/8») se lee aparte, al momento (P.Texto).
local firma, revisar = nil, false
P.recalculos = 0 -- cuántas veces se rehízo un estado (para el banco)

function P.Firma()
	local Q = C_QuestLog
	if type(Q) ~= "table" or type(Q.GetNumQuestLogEntries) ~= "function" or type(Q.GetInfo) ~= "function" then return nil end
	local ok, n = pcall(Q.GetNumQuestLogEntries)
	n = ok and D.Legible(n) or nil
	if type(n) ~= "number" then return nil end
	local t = {}
	for i = 1, math.min(n, 60) do
		local ok2, info = pcall(Q.GetInfo, i)
		if ok2 and type(info) == "table" and not info.isHeader and type(info.questID) == "number" then
			local lista = type(Q.IsComplete) == "function" and llamar(Q.IsComplete, info.questID) == true
			t[#t + 1] = info.questID .. (lista and "+" or "")
		end
	end
	return concat(t, ",")
end

-- -> true si el registro cambió desde la última vez (y la caché se olvidó).
function P.Revisar()
	if not revisar then return false end
	revisar = false
	local f = P.Firma()
	if f == nil or f ~= firma then
		firma = f
		cache = {}
		return true
	end
	return false
end

N.Evento("QUEST_LOG_UPDATE", function() revisar = true end)
-- 1.5.0: al llegar los nombres del juego (títulos, quien da) se rehace.
D.AlCambiar(function(que) if que == "nombres" then P.Olvidar() end end)

---------------------------------------------------------------------------
-- Para quién es una misión (clase, raza)
---------------------------------------------------------------------------
local function nombreClase(c)
	local t = LOCALIZED_CLASS_NAMES_MALE
	return type(t) == "table" and t[c] or c
end

local function soloPara(who)
	if type(who) ~= "table" then return nil end
	if type(who.classes) == "table" and #who.classes > 0 then
		local t = {}
		for i, c in ipairs(who.classes) do t[i] = nombreClase(c) end
		return format(L["Solo para %s."], concat(t, ", "))
	end
	return L["Es para otra raza."]
end

-- Dónde empieza una misión que no se recoge afuera.
local function empiezaDentro(q)
	local s = q.start
	if q.inside or (type(s) == "table" and s.inside) then return true end
	return false
end

-- Cerrada para siempre: otra de su grupo excluyente ya está hecha (los datos
-- de Alfa: AlfaDatos.Elegible dice «excluida»).
local function cerrada(q)
	return D.Cerrada(q) == true
end

-- La primera misión de su cadena que todavía no haces.
local function primeraPendiente(key, q)
	for _, id in ipairs(type(q.chain) == "table" and q.chain or {}) do
		if not hecha(id) and not enRegistro(id) then return D.Mision(key, id) end
	end
	return nil
end

-- 1.5.0 (R42): lo que se recoge ahora y lo que espera (antes Dungeons.PickupPlan).
--   -> { take = { { quest, rec = { minLevel }, giver, pre = { mision, ... } } },
--        waiting = { { quest, level, needs } } }
-- Gris para ti: ya no da experiencia a tu nivel (la fórmula clásica, AlfaDatos.NivelGris).
local function gris(q, nivel)
	local AD = rawget(_G, "AlfaDatos")
	local g = AD and AD.NivelGris and AD.NivelGris(nivel)
	return type(g) == "number" and type(q.level) == "number" and q.level > 0 and q.level <= g or false
end
P.Gris = gris

-- 1.9.6 (4): los pasos que pide una misión antes de poder tomarla. La cuenta es la de Rutas (Previas.lua: solo las que de
-- verdad faltan, con lo que ya llevas); sin Rutas, las de su cadena sin entregar. 0 = se toma hoy.
local function pasosAntes(q)
	local sin = 0
	for _, id in ipairs(q.chain or {}) do if not hecha(id) then sin = sin + 1 end end
	if sin == 0 then return 0 end
	local R = rawget(_G, "AlfaRuta")
	local ok, n = N.Intentar("mazmorras.pasosAntes", type(R) == "table" and R.PasosAntes or function() end, q.id)
	return ok and tonumber(n) or sin
end

local function planRecoger(key)
	local plan = { take = {}, waiting = {} }
	local nivel, lado = D.Nivel(), D.Lado()
	for _, q in ipairs(D.Misiones(key, lado)) do
		if not hecha(q.id) and not enRegistro(q.id) and not cerrada(q) and not gris(q, nivel) then
			local _, why = D.ParaQuien(q)
			local dentro = q.start and q.start.inside
			if not why and not dentro and not q.startItem then
				local pre = {}
				for _, id in ipairs(q.chain or {}) do
					if not hecha(id) and not enRegistro(id) then
						local r = D.Mision(key, id)
						if r then pre[#pre + 1] = r end
					end
				end
				local primera = pre[1] or q
				local g = primera.start
				local desde = max(q.minLevel or 1, (q.level or 1) - 1)
				if g and g.map and g.x and g.y then
					plan.take[#plan.take + 1] = { quest = q, rec = { minLevel = desde }, giver = g, pre = pre, pasos = pasosAntes(q) }
				elseif (primera.minLevel or 1) > nivel then
					plan.waiting[#plan.waiting + 1] = { quest = q, level = primera.minLevel, needs = pre[1] }
				end
			end
		end
	end
	return plan
end
P.PlanRecoger = planRecoger

---------------------------------------------------------------------------
-- 1.4.9: lo que se entrega al salir, propio (antes Dungeons.HandinPlan):
--   P.PlanEntrega(key) -> { hand = { { quest, ender } }, unfinished, inside, unplaced } | nil
-- Las misiones de la página que llevas en tu registro: con sus objetivos
-- hechos (lo dice el juego: N.Cliente.ListaParaEntregar), afuera en quien la
-- recibe (el lugar de la página; si no lo trae, el de los datos de Alfa más
-- cerca de ti, sin cargar nada: solo si los datos ya están); dentro de la
-- mazmorra; o sin lugar conocido. Las que faltan, «sin terminar».
---------------------------------------------------------------------------
local function lista(id, pq)
	local C = N.Cliente
	if C and llamar(C.ListaParaEntregar, id) == true then return true end
	-- Una entrega sin objetivos (llevar una carta): hay clientes que nunca la
	-- marcan lista. Si la página no le pone objetivos y el juego tampoco, lo está.
	if C and type(pq) == "table" and type(pq.objectives) == "table" and #pq.objectives == 0
		and llamar(C.ObjetivosMision, id) == nil then return true end
	return false
end

local function receptorDeDatos(id, aqui, nombre)
	local AD = rawget(_G, "AlfaDatos")
	if not (type(AD) == "table" and type(AD.Listo) == "function" and AD.Listo() and AD.Mision and AD.Lugares) then return nil end
	local ok, m = pcall(AD.Mision, id)
	if not (ok and type(m) == "table") then return nil end
	local mejor, cuanto
	for _, ref in ipairs(m.fin or {}) do
		local bien, lugares = pcall(AD.Lugares, ref)
		for _, l in ipairs(bien and lugares or {}) do
			local s = aqui and D.Lejania(aqui, l) or nil
			if not mejor or (s and (not cuanto or s < cuanto)) then
				mejor, cuanto = { kind = ref > 0 and "npc" or "object", id = ref > 0 and ref or -ref, name = nombre,
					map = l.map, x = l.x, y = l.y }, s
			end
		end
	end
	return mejor
end

function P.PlanEntrega(key)
	if type(key) ~= "string" then return nil end
	local plan = { hand = {}, unfinished = {}, inside = {}, unplaced = {} }
	local aqui = D.Aqui()
	for _, pq in ipairs(D.Misiones(key)) do
		if type(pq) == "table" and type(pq.id) == "number" and enRegistro(pq.id) and not hecha(pq.id) then
			local f = type(pq.finish) == "table" and pq.finish or nil
			if not lista(pq.id, pq) then
				plan.unfinished[#plan.unfinished + 1] = pq
			elseif f and f.inside then
				plan.inside[#plan.inside + 1] = pq
			else
				local ender
				if f and f.map and f.x and f.y then
					ender = { kind = f.kind, id = f.id, name = f.name, map = f.map, x = f.x, y = f.y, f = f.f }
				else
					ender = receptorDeDatos(pq.id, aqui, f and f.name)
				end
				if ender then plan.hand[#plan.hand + 1] = { quest = pq, ender = ender }
				else plan.unplaced[#plan.unplaced + 1] = pq end
			end
		end
	end
	return plan
end

-- Por qué no hay nada que entregar, en una línea.
function P.TextoEntrega(plan)
	if type(plan) ~= "table" then return L["No llevas ninguna misión de esta mazmorra."] end
	local partes = {}
	if #plan.unfinished > 0 then partes[#partes + 1] = format(L["Sin terminar: %s."], titulos(plan.unfinished)) end
	if #plan.inside > 0 then partes[#partes + 1] = format(L["Se entregan dentro de la mazmorra: %s."], titulos(plan.inside)) end
	if #plan.unplaced > 0 then partes[#partes + 1] = format(L["No sé dónde se entrega: %s."], titulos(plan.unplaced)) end
	if #partes == 0 then return L["No llevas ninguna misión de esta mazmorra."] end
	return concat(partes, " ")
end

---------------------------------------------------------------------------
-- El estado de una mazmorra
---------------------------------------------------------------------------
function P.Estado(key)
	if type(key) ~= "string" then return nil end
	P.Revisar()
	local e = cache[key]
	if e then return e end
	P.recalculos = P.recalculos + 1
	e = { key = key, recoger = {}, cadena = {}, esperan = {}, listas = 0, llevas = 0, lista = {}, camino = {}, afuera = {} }
	-- (sin los datos de Alfa todavía no se sabe: no se guarda, se vuelve a ver)
	if not D.Datos() then return e end
	local nivel, lado = D.Nivel(), D.Lado()
	local plan = planRecoger(key)
	local entrega = P.PlanEntrega(key)
	e.plan = type(plan) == "table" and plan or nil
	e.entrega = type(entrega) == "table" and entrega or nil

	-- Lo que el plan recoge ahora, revisado: la misión y cada previa de su
	-- cadena, de tu nivel (una en tu registro ya la tienes).
	local porId = {}
	for _, t in ipairs(e.plan and e.plan.take or {}) do
		local q = t.quest
		local espera
		local lvl = (t.rec and t.rec.minLevel) or q.minLevel or 1
		if lvl > nivel then espera = { q = q, nivel = lvl } end
		for _, r in ipairs(t.pre or {}) do
			if not espera and (r.minLevel or 1) > nivel and not enRegistro(r.id) then
				espera = { q = q, nivel = r.minLevel, previa = r }
			end
		end
		if espera then
			e.esperan[#e.esperan + 1] = espera
			porId[q.id] = { espera = espera }
		else
			if (t.pasos or 0) > 0 then e.cadena[#e.cadena + 1] = { q = q, pasos = t.pasos, t = t }
			else e.recoger[#e.recoger + 1] = t end
			porId[q.id] = { toma = t }
			for _, r in ipairs(t.pre or {}) do e.camino[r.id] = q end
		end
	end
	for _, w in ipairs(e.plan and e.plan.waiting or {}) do
		local espera = { q = w.quest, nivel = w.level, previa = w.needs }
		e.esperan[#e.esperan + 1] = espera
		porId[w.quest.id] = porId[w.quest.id] or { espera = espera }
	end
	local listas, dentro = {}, {}
	for _, h in ipairs(e.entrega and e.entrega.hand or {}) do listas[h.quest.id] = h end
	for _, q in ipairs(e.entrega and e.entrega.inside or {}) do dentro[q.id] = true end

	-- Cada misión tuya, con su estado y lo que le falta.
	for _, q in ipairs(D.Misiones(key, lado)) do
		local f = { q = q, nivel = q.level }
		local who, why = D.ParaQuien(q)
		local p = porId[q.id]
		if hecha(q.id) then
			f.grupo, f.estado, f.tono = "hechas", L["Hecha"], "exito"
		elseif enRegistro(q.id) then
			e.llevas = e.llevas + 1
			f.grupo = "registro"
			local h = listas[q.id]
			if h then
				e.listas = e.listas + 1
				e.afuera[q.id] = true
				f.estado, f.tono, f.orden = L["Lista para entregar"], "exito", 1
				local quien = h.ender and h.ender.name
				f.texto = quien and format(L["Entrégala a %s."], quien) or L["Ya puedes entregarla."]
				f.llevame, f.etiqueta = h.ender, quien
			elseif dentro[q.id] then
				f.estado, f.tono, f.orden = L["Se entrega dentro"], "mazmorra", 2
				f.texto = L["Ya la terminaste: entrégala dentro de la mazmorra."]
			else
				f.estado, f.tono, f.orden = L["En curso"], "acento", 3
				f.texto = D.TextoObjetivos(q)
				f.vivo = true -- su texto se lee al momento (P.Texto)
			end
		elseif p and p.toma and (p.toma.pasos or 0) > 0 then
			-- 1.9.6 (4): la que pide otras antes no es «la recoges ahora»: con cuántos pasos y su propio plan.
			local t = p.toma
			f.grupo, f.tono, f.orden, f.pasos = "cadena", "aviso", t.pasos, t.pasos
			f.estado = N.Plural(t.pasos, L["%d paso antes"], L["%d pasos antes"])
			f.texto = #(t.pre or {}) > 0 and format(L["Antes: %s."], titulos(t.pre)) or L["Antes termina la que ya llevas de su cadena."]
		elseif p and p.toma then
			local t = p.toma
			f.grupo, f.estado, f.tono, f.orden = "recoger", L["La recoges ahora"], "acento", 1
			local g = t.giver
			local partes = {}
			if g and g.kind == "drop" then
				partes[1] = format(L["Empieza con %s, que suelta %s."], g.itemName or L["un objeto"], g.name or "?")
			elseif g and g.name then
				partes[1] = format(L["Te la da %s."], g.name)
			end
			f.texto = concat(partes, " ")
			f.llevame, f.etiqueta = g and g.kind ~= "drop" and g or nil, g and g.name
		elseif e.camino[q.id] then
			f.grupo, f.estado, f.tono, f.orden = "cadena", L["En el camino"], "neutro", 0
			f.texto = format(L["La haces de paso: abre %s."], citar(e.camino[q.id].title))
		elseif p and p.espera then
			local w = p.espera
			f.grupo, f.tono, f.orden = "despues", "aviso", 1
			if w.previa then
				f.estado = format(L["Espera · nivel %d"], w.nivel or 0)
				f.texto = format(L["Primero necesitas %s, que se toma a nivel %d."], citar(w.previa.title), w.previa.minLevel or w.nivel or 0)
			else
				f.estado = format(L["Desde nivel %d"], w.nivel or 0)
				local faltan = w.nivel and w.nivel - nivel or 0
				f.texto = faltan == 1 and L["Te falta 1 nivel para tomarla."]
					or faltan > 1 and format(L["Te faltan %d niveles para tomarla."], faltan) or nil
			end
		elseif gris(q, nivel) then
			-- 1.5.0: una gris no se recoge (no da experiencia): se dice por qué.
			f.grupo, f.estado, f.tono = "otras", L["Gris para ti"], "neutro"
			f.texto = L["Ya no da experiencia a tu nivel: Alfa no te manda por ella."]
		elseif cerrada(q) then
			f.grupo, f.estado, f.tono = "otras", L["Ya no aplica"], "neutro"
			f.texto = L["Tomaste otra misión de su grupo: esta ya no se abre."]
		elseif why == "class" or why == "race" then
			f.grupo, f.estado, f.tono = "otras", L["No es para ti"], "neutro"
			f.texto = soloPara(who)
		elseif empiezaDentro(q) then
			f.grupo, f.estado, f.tono, f.orden = "despues", L["Empieza dentro"], "mazmorra", 2
			f.texto = L["Se toma dentro de la mazmorra: ahí la verás."]
		elseif q.startItem then
			f.grupo, f.estado, f.tono, f.orden = "despues", L["La empieza un objeto"], "mazmorra", 3
			f.texto = format(L["Empieza con %s, que se consigue en la mazmorra."], (q.startItem and q.startItem.name) or L["un objeto"])
		else
			local previa = primeraPendiente(key, q)
			f.grupo, f.tono, f.orden = "despues", "neutro", 4
			if previa then
				f.estado = L["Después de otra"]
				f.texto = format(L["Se abre al terminar %s."], citar(previa.title))
			else
				f.estado = L["Todavía no"]
				f.texto = L["Todavía no se puede tomar: Alfa la recoge cuando se abra."]
			end
		end
		e.lista[#e.lista + 1] = f
	end
	cache[key] = e
	return e
end

-- El texto de una fila, al momento: el de una misión en curso cambia con
-- cada objetivo (sin rehacer el estado entero).
function P.Texto(f)
	if type(f) ~= "table" then return nil end
	if f.vivo and f.q then
		local t = D.TextoObjetivos(f.q)
		if type(t) == "string" then return t end
	end
	return f.texto
end

---------------------------------------------------------------------------
-- 1.9.6 (5, 6): las que cuentan para ti, y las que están por quedarse grises
---------------------------------------------------------------------------
function P.Cuentan(key)
	local e, out = P.Estado(key), {}
	for _, f in ipairs(e and e.lista or {}) do
		local g = f.grupo
		-- (de «Todavía no» solo las que empiezan adentro: f.orden 2 y 3; las demás esperan tu nivel u otra misión)
		if g == "registro" or g == "recoger" or g == "cadena" or (g == "despues" and (f.orden == 2 or f.orden == 3) and (f.q.minLevel or 1) <= D.Nivel()) then
			out[#out + 1] = f
		end
	end
	return out
end

P.ANTES_GRIS = 2 -- niveles: más lejos que eso no se dice
function P.PorGris(key)
	local nivel = D.Nivel()
	local tope = N.LeerNumero(GetMaxPlayerLevel and GetMaxPlayerLevel()) or 60
	local filas = P.Cuentan(key)
	for nv = nivel + 1, math.min(nivel + P.ANTES_GRIS, tope) do
		local n = 0
		for _, f in ipairs(filas) do if gris(f.q, nv) and not gris(f.q, nivel) then n = n + 1 end end
		if n > 0 then return n, nv end
	end
	return nil
end
function P.FraseGris(key)
	local n, nv = P.PorGris(key)
	if not n then return nil end
	return format(n == 1 and L["%d de sus misiones se queda gris al llegar al nivel %d."] or L["%d de sus misiones se quedan grises al llegar al nivel %d."], n, nv)
end

function P.Cadena(qid)
	local R = rawget(_G, "AlfaRuta")
	if not (type(R) == "table" and type(R.Desbloquear) == "function") then return false end
	return (N.Intentar("mazmorras.cadena", R.Desbloquear, qid))
end

---------------------------------------------------------------------------
-- Lo que hará «Prepárame», en palabras
---------------------------------------------------------------------------
local function cuantas(n, una, varias) return n == 1 and una or format(varias, n) end

-- Lo que esperan las demás, en corto: "Más adelante: «A» (nivel 25) y «B» (antes «C»)."
local function frasesEspera(e, tope)
	local partes = {}
	for i, w in ipairs(e.esperan) do
		if i > (tope or 2) then break end
		if w.previa then
			partes[#partes + 1] = format(L["%s (antes %s)"], citar(w.q.title), citar(w.previa.title))
		else
			partes[#partes + 1] = format(L["%s (nivel %d)"], citar(w.q.title), w.nivel or 0)
		end
	end
	if #partes == 0 then return nil end
	local resto = #e.esperan - #partes
	local lista = #partes == 1 and partes[1] or format(L["%s y %s"], concat(partes, ", ", 1, #partes - 1), partes[#partes])
	if resto > 0 then lista = format(L["%s y %d más"], concat(partes, ", "), resto) end
	return format(L["Más adelante: %s."], lista)
end
P.FrasesEspera = frasesEspera

function P.Frase(e)
	if not e then return "" end
	local n = #e.recoger
	local partes = {}
	if n > 0 then
		partes[1] = cuantas(n, L["Recoges 1 misión en el camino y te llevo a la entrada."],
			L["Recoges %d misiones en el camino y te llevo a la entrada."])
	elseif e.llevas > 0 then
		partes[1] = cuantas(e.llevas, L["Ya llevas 1 de sus misiones: te llevo a la entrada."],
			L["Ya llevas %d de sus misiones: te llevo a la entrada."])
	else
		partes[1] = L["No hay misiones que puedas tomar ahora: te llevo a la entrada."]
	end
	-- 1.9.6 (4): las de cadena, aparte: antes se contaban como recogidas y solo se tomaba la primera de su cadena.
	local c = #(e.cadena or {})
	if c == 1 then
		partes[#partes + 1] = format(L["%s pide %s antes."], citar(e.cadena[1].q.title), N.Plural(e.cadena[1].pasos, L["%d paso"], L["%d pasos"]))
	elseif c > 1 then
		partes[#partes + 1] = format(L["Otras %d piden pasos antes: están en Misiones."], c)
	end
	local w = frasesEspera(e)
	if w then partes[#partes + 1] = w end
	return concat(partes, " ")
end

---------------------------------------------------------------------------
-- Acciones
---------------------------------------------------------------------------
local function aviso(o)
	if K and K.Aviso then K.Aviso(o) else N.Imprimir(o.titulo .. (o.texto and (" " .. o.texto) or "")) end
end

-- 1.4.9: la flecha propia (D.GuiarEntrada con N.Viaje), sin Dungeons.GuideTo.
function P.Entrada(key)
	if type(key) ~= "string" then return false end
	if D.GuiarEntrada(key) then
		-- 1.4.9 (R40): la revisión antes de entrar se hace al llegar (Cotejo.lua).
		if M.Cotejo and M.Cotejo.Empezar then M.Cotejo.Empezar(key) end
		-- Como todo «Llévame»: la flecha a la vista, sin la ventana de Alfa encima.
		if N.EmpezarRuta then N.EmpezarRuta() end
		return true
	end
	aviso({ titulo = L["No conozco la entrada de esta mazmorra"], icono = "ic-alerta", tono = "aviso" })
	return false
end

-- 1.5.0 (R42): las paradas por el camino más corto (de la más cercana a ti a
-- la siguiente más cercana), juntando a quien da o recibe varias.
local function ordenar(paradas)
	local aqui = D.Aqui()
	local out, quedan = {}, {}
	for i, p in ipairs(paradas) do quedan[i] = p end
	local desde = aqui
	while #quedan > 0 do
		local mejor, mi, cuanto = nil, nil, nil
		for i, p in ipairs(quedan) do
			local s = desde and D.Lejania(desde, p.punto) or nil
			if not mejor or (s and (not cuanto or s < cuanto)) then mejor, mi, cuanto = p, i, s end
		end
		table.remove(quedan, mi)
		out[#out + 1] = mejor
		desde = mejor.punto
	end
	return out
end

local function agrupar(lista, quien, verbo)
	local porQuien, paradas = {}, {}
	for _, t in ipairs(lista) do
		local g = quien(t)
		if g and g.map and g.x and g.y then
			local clave = tostring(g.kind) .. ":" .. tostring(g.id)
			local p = porQuien[clave]
			if not p then
				p = { punto = { map = g.map, x = g.x, y = g.y }, nombre = g.name, misiones = {} }
				porQuien[clave] = p
				paradas[#paradas + 1] = p
			end
			p.misiones[#p.misiones + 1] = t
		end
	end
	return ordenar(paradas)
end

-- Arma y sigue un plan de Alfa (Mis planes) con esas paradas; sin Mis planes
-- (Rutas apagado), la flecha a la primera. -> true | false
local function seguirPlan(nombrePlan, paradas, final, verbo, deMision, entrenar)
	local metas = {}
	if entrenar then
		metas[1] = { tipo = "lugar", modo = "punto", mapa = entrenar.punto.map, x = entrenar.punto.x, y = entrenar.punto.y,
			-- (la parada dice cuánto aprendes y lo que cuesta: «Entrenar con X (3 cosas · 1 oro)»)
			nombre = format(L["Entrenar con %s"], entrenar.nombre or L["tu instructor"])
				.. " (" .. cuantas(entrenar.n or 0, L["1 cosa"], L["%d cosas"])
				.. ((entrenar.costo or 0) > 0 and " · " .. N.DineroTexto(entrenar.costo, true) or "") .. ")" } -- (1.9.1: se guarda: sin dibujos; y sin saber el costo, no dice 0)
	end
	for _, p in ipairs(paradas) do
		local titulos = {}
		for i, t in ipairs(p.misiones) do titulos[i] = deMision(t) end
		metas[#metas + 1] = { tipo = "lugar", modo = "punto", mapa = p.punto.map, x = p.punto.x, y = p.punto.y,
			nombre = p.nombre or (titulos[1] and citar(titulos[1].title)) or nil }
		for _, q in ipairs(titulos) do
			metas[#metas + 1] = { tipo = "mision", quest = q.id, verbo = verbo, titulo = q.title }
		end
	end
	if final then
		metas[#metas + 1] = { tipo = "lugar", modo = "punto", mapa = final.map, x = final.x, y = final.y, nombre = final.nombre, mazmorra = final.key }
	end
	if #metas == 0 then return false end
	local Pl = rawget(_G, "AlfaPlanes")
	if type(Pl) == "table" and type(Pl.Recibir) == "function" and type(Pl.Seguir) == "function" then
		local ok, pl = pcall(Pl.Recibir, nombrePlan, metas)
		if ok and type(pl) == "table" and pl.id then
			pl.deAlfa = true -- (1.9.1: lo armó Alfa: cumplido, no se queda en espera)
			pcall(Pl.Seguir, pl.id)
			if N.EmpezarRuta then N.EmpezarRuta() end
			return true
		end
	end
	-- Sin Mis planes: la flecha a la primera parada.
	local p = paradas[1]
	if p then return P.Llevame(p.punto, p.nombre) end
	if final then return P.Entrada(final.key) end
	return false
end

-- 1.7.7 (34): el instructor de clase, de paso. Solo si Alfa ya vio a tu instructor (sabe qué te falta y cuánto
-- cuesta), te alcanza, está en tu continente y el rodeo es corto. Nunca entrena solo: es una parada del plan.
P.DESVIO_ENTRENAR = 180
function P.Entrenar(primero)
	if type(N.PorAprender) ~= "function" then return nil end
	local n, costo, conocido = N.PorAprender()
	if not conocido or (n or 0) <= 0 then return nil end
	local dinero = N.LeerNumero(GetMoney and GetMoney()) or 0
	if (costo or 0) > dinero then return nil end
	local B = rawget(_G, "AlfaBuilds")
	local t = type(B) == "table" and type(B.InstructorCerca) == "function" and B.InstructorCerca() or nil
	if not (t and t.map and t.x and t.y) then return nil end
	local aqui = D.Aqui()
	if not aqui then return nil end
	local ins = { map = t.map, x = t.x, y = t.y }
	local a = D.Lejania(aqui, ins)
	if not a or a >= D.OTRO_CONTINENTE then return nil end
	local rodeo = a
	if primero then
		local b, c = D.Lejania(ins, primero), D.Lejania(aqui, primero)
		if not (b and c) then return nil end
		rodeo = a + b - c
	end
	if rodeo > P.DESVIO_ENTRENAR then return nil end
	return { punto = ins, nombre = t.nombre, n = n, costo = costo }
end

local function fraseEntrenar(x)
	return x and format(L["De paso entrenas %s (%s)."], cuantas(x.n, L["1 cosa"], L["%d cosas"]), N.Dinero(x.costo or 0, true)) or nil
end

function P.Preparar(key)
	if type(key) ~= "string" then return false end
	-- 1.4.8 (U26): en combate se arma al terminar la pelea.
	if InCombatLockdown and InCombatLockdown() then
		if N.FueraDeCombate then N.FueraDeCombate("mazmorras.preparar", function() P.Preparar(key) end) end
		aviso({ titulo = L["Lo hago en cuanto termine la pelea."], icono = "ic-reloj", tono = "neutro", duracion = 6 })
		return false
	end
	P.Olvidar()
	local e = P.Estado(key)
	local nombre = D.Nombre(key)
	local en = D.Entrada(key)
	local final = en and { map = en.map, x = en.x, y = en.y, nombre = nombre, key = key } or nil
	if #e.recoger > 0 then
		local paradas = agrupar(e.recoger, function(t) return t.giver end)
		local entrenar = #paradas > 0 and P.Entrenar(paradas[1].punto) or nil
		if #paradas > 0 and seguirPlan(format(L["Prepárame: %s"], nombre), paradas, final, "accept",
			function(t) return t.quest end, entrenar) then
			if M.Cotejo and M.Cotejo.Empezar then M.Cotejo.Empezar(key) end
			local tx = P.Frase(e)
			if entrenar then tx = tx .. " " .. fraseEntrenar(entrenar) end
			aviso({ titulo = format(L["En marcha hacia %s"], nombre), lobo = "atento", tono = "acento", duracion = 9, texto = tx })
			return true
		end
	end
	-- (sin misiones que recoger: el instructor de paso y la entrada, como plan)
	local entrenar = final and P.Entrenar(final) or nil
	if entrenar and seguirPlan(format(L["Prepárame: %s"], nombre), {}, final, "accept", function(t) return t end, entrenar) then
		if M.Cotejo and M.Cotejo.Empezar then M.Cotejo.Empezar(key) end
		aviso({ titulo = format(L["Te llevo a %s"], nombre), lobo = "atento", tono = "acento", duracion = 9,
			texto = P.Frase(e) .. " " .. fraseEntrenar(entrenar) })
		return true
	end
	if P.Entrada(key) then
		aviso({ titulo = format(L["Te llevo a %s"], nombre), lobo = "atento", tono = "acento", duracion = 9, texto = P.Frase(e) })
		return true
	end
	return false
end

function P.Entregar(key)
	if type(key) ~= "string" then return false end
	if InCombatLockdown and InCombatLockdown() then
		if N.FueraDeCombate then N.FueraDeCombate("mazmorras.entregar", function() P.Entregar(key) end) end
		aviso({ titulo = L["Lo hago en cuanto termine la pelea."], icono = "ic-reloj", tono = "neutro", duracion = 6 })
		return false
	end
	local plan = P.PlanEntrega(key)
	local paradas = plan and agrupar(plan.hand, function(h) return h.ender end) or {}
	if #paradas > 0 and seguirPlan(format(L["Entregar: %s"], D.Nombre(key)), paradas, nil, "turnin",
		function(h) return h.quest end) then
		aviso({ titulo = L["A entregar tus misiones"], lobo = "aullando", tono = "exito", duracion = 6,
			texto = L["La flecha te lleva a quien recibe cada una."] })
		return true
	end
	aviso({ titulo = L["Nada que entregar todavía"], texto = P.TextoEntrega(plan), icono = "ic-info", tono = "neutro" })
	return false
end

-- Pone la flecha en un punto (quien da o recibe una misión).
-- 1.4.9: con N.Viaje (D.Guiar), sin Dungeons.GuideToPoint.
function P.Llevame(punto, nombre)
	if type(punto) ~= "table" then return false end
	local ok = D.Guiar(punto, nombre or punto.name) and true or false
	if ok and N.EmpezarRuta then N.EmpezarRuta() end
	return ok
end
