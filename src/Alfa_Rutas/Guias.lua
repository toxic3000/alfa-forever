-- Alfa - Rutas: las rutas como guías del motor propio (AlfaGuia, 1.5.0). Cada
-- ruta compilada es una guía «Mis rutas» (categoría "plan"), así que la flecha,
-- los pasos, el mapa y las pestañas la siguen igual que a las guías de Alfa, y
-- la biblioteca la lista bajo "Mis rutas". toxic3000 / La Jauría. GPL-3.0.
--
-- Los pasos se arman en Rutas con la forma de siempre ({ title, note, goals =
-- { { t = "accept" | "complete" | ... } } }, la que se guarda por personaje en
-- M.Personaje().guias[rutaId] y .especiales) y se pasan al formato de AlfaGuia
-- al registrarlos (G.AGuia: docs/notas-1.5.0/formato-guias.md §3). Al cargar el
-- addon se registran otra vez, antes de que AlfaGuia reabra las pestañas.
--
--   Guias.IdRuta(rutaId), Guias.IdLiberar()
--   Guias.Def(id, titulo, pasos, extra) -> def    -- la guía con los campos de siempre
--   Guias.Instalar(def) -> ok, motivo             -- registra (o reemplaza) y la guarda
--   Guias.Abrir(id) -> índice de pestaña | nil, motivo ("login" | "tabs" | "nada")
--   Guias.IdEspecial(nombre), Guias.Especial(id) -> "liberar" | "recoger" | "desbloquear" | nil
--   Guias.Activa() -> rutaId | "liberar" | "recoger" | "desbloquear" | nil  -- la de la pestaña activa, si es nuestra
--   Guias.Retirar(rutaId)                         -- una ruta borrada
--   Guias.AGuia(paso) -> paso de AlfaGuia         -- un paso armado en Rutas, en el formato del motor propio

local ADDON, M = ...
local L, N = M.L, M.N
local G = {}
M.Guias = G

local type, ipairs, pairs, tostring, tonumber = type, ipairs, pairs, tostring, tonumber
local format = string.format

local PACK = M.PACK
local LIBERAR = PACK .. "/liberar"

local function AG() return M.Guia end

-- Las guías que no son rutas del árbol: cerrar tus misiones, recoger las de
-- cerca y desbloquear una misión (lo que pide antes). Se guardan aparte.
local ESPECIALES = { liberar = true, recoger = true, desbloquear = true, circuito = true, objeto = true, hacer = true, mision = true } -- circuito: 1.3.0 (Circuito.lua); objeto: 1.5.0 (G.GuiarObjeto); mision: 1.7.1 (Seguida.lua)

function G.IdRuta(rutaId) return PACK .. "/" .. tostring(rutaId) end
function G.IdLiberar() return LIBERAR end
function G.IdEspecial(nombre) return PACK .. "/" .. nombre end

-- ¿Es una guía armada por Rutas (de «Mis rutas» o especial)?
function G.EsNuestra(id) return type(id) == "string" and id:sub(1, #PACK + 1) == PACK .. "/" end

-- "liberar", "recoger", "desbloquear" o nil, de un id de guía.
function G.Especial(id)
	if not G.EsNuestra(id) then return nil end
	local resto = id:sub(#PACK + 2)
	return ESPECIALES[resto] and resto or nil
end

local function nombreJugador()
	local n = UnitName and UnitName("player")
	if type(n) == "string" and n ~= "" then return n end
	return "Alfa"
end

-- (antes registraba el paquete en el motor viejo; AlfaGuia no tiene paquetes para lo armado en el juego)
function G.Paquete() return AG() ~= nil end

-- La guía con los campos de siempre (lo que se guarda por personaje).
function G.Def(id, titulo, pasos, extra)
	local p = M.Indice.Jugador()
	local def = {
		id = id, pack = PACK, title = (type(titulo) == "string" and titulo ~= "") and titulo or L["Mi ruta"],
		category = L["Mis rutas"], author = nombreJugador(), version = 1,
		faction = (p.faction == "Alliance" or p.faction == "Horde") and p.faction or nil,
		keywords = { L["ruta"], L["rutas"], "alfa" }, steps = pasos,
	}
	for k, v in pairs(extra or {}) do def[k] = v end
	if def.zone then
		local Cp = N.Cliente
		def.zoneName = Cp and Cp.NombreMapa and Cp.NombreMapa(def.zone) or nil
	end
	return def
end

---------------------------------------------------------------------------
-- Lo que la Biblioteca, el Asistente y la página leen de una guía (de su ficha
-- de AlfaGuia, sin armar sus pasos), con los nombres de campo de siempre.
---------------------------------------------------------------------------
local CATEGORIA = { nivel = "Leveling", oficio = "Professions", mazmorra = "Dungeons", clase = "Class",
	reputacion = "Reputation", coleccion = "Collectibles", plan = "mias", prueba = "Miscellaneous" }
G.CATEGORIA = CATEGORIA

-- "12-20" (o "60" si es un solo nivel), o nil.
function G.Niveles(lo, hi)
	lo, hi = tonumber(lo), tonumber(hi)
	if not lo and not hi then return nil end
	lo, hi = lo or hi, hi or lo
	if lo == hi then return tostring(lo) end
	return lo .. "-" .. hi
end

-- -> { id, title, category, minLevel, maxLevel, pitch, zoneName, next, mia, oficio } | nil
function G.Info(id)
	local Gu = AG()
	local f = Gu and Gu.Ficha and Gu.Ficha(id)
	if not f then return nil end
	local Cp = N.Cliente
	local zona = f.zona and Cp and Cp.NombreMapa and Cp.NombreMapa(f.zona) or nil
	return {
		id = id, title = Gu.Titulo(id) or id, category = G.EsNuestra(id) and "mias" or (CATEGORIA[f.categoria] or "Leveling"),
		minLevel = f.desde, maxLevel = f.hasta, pitch = f.nota, zoneName = zona, next = f.siguiente and f.siguiente[1] or nil,
		mia = G.EsNuestra(id), autor = f.autor, cargada = f.cargada,
	}
end

---------------------------------------------------------------------------
-- Un paso de Rutas en el formato de AlfaGuia
---------------------------------------------------------------------------
-- Lo que Rutas le pone a una meta y el rastreador lee (no lo usa el motor).
local EXTRAS = { "antes", "noDisponible", "dentroDe", "from", "fromId", "fromKind", "spots", "spread", "group", "tame", "z", "por", "cerca" }

-- El lugar de una meta: el punto del mapa que eligió Rutas (y su marco: "e" =
-- las coordenadas de la época clásica, N.Cliente.MapaAMundo lo entiende).
local function lugar(o, g)
	if not (g.map and g.x and g.y) then return end
	o.mapa, o.x, o.y, o.marco = g.map, g.x, g.y, g.f
end

-- 1.5.5 (NAV7): de varios PNJ posibles (instructores, vendedores) la meta lleva la lista
-- y el motor elige el más cercano cada vez que la mira (MotorPasos.lua, P.Lugar: también al
-- moverte). Antes se elegía aquí, una vez, desde donde estabas al armar la guía, y el
-- nombre (npc) podía ser de otro PNJ que el lugar. -> la lista de candidatos con lugar | nil
local function candidatos(lista)
	local out = {}
	for _, k in ipairs(lista) do
		if type(k) == "table" and ((k.map and k.x and k.y) or tonumber(k.npc)) then
			out[#out + 1] = { npc = tonumber(k.npc), map = k.map, x = k.x, y = k.y, f = k.f }
		end
	end
	return #out > 0 and out or nil
end

local function meta(g)
	if type(g) ~= "table" then return nil end
	local lista
	if type(g.candidates) == "table" and not (g.map and g.x) then lista = candidatos(g.candidates) end
	local t, q = g.t, tonumber(g.quest)
	local o
	if t == "accept" and q then
		o = { tipo = "aceptar", mision = q, pnj = g.npc, objetoMundo = g.object, objeto = g.item }
	elseif t == "turnin" and q then
		o = { tipo = "entregar", mision = q, pnj = g.npc, objetoMundo = g.object }
	elseif t == "complete" and q then
		o = { tipo = "hacer", mision = q }
	elseif (t == "kill" or t == "talk") and q then
		o = { tipo = "hacer", mision = q, parte = tonumber(g.oi), pnj = g.npc, cuantos = tonumber(g.count) }
	elseif t == "interact" and q then
		o = { tipo = "hacer", mision = q, parte = tonumber(g.oi), objetoMundo = g.object, cuantos = tonumber(g.count) }
	elseif t == "collect" and q then
		o = { tipo = "hacer", mision = q, parte = tonumber(g.oi), objeto = g.item, cuantos = tonumber(g.count) }
	elseif t == "collect" and g.item then
		o = { tipo = "juntar", objeto = g.item, cuantos = tonumber(g.count) or 1 }
	elseif t == "buy" and g.item then
		o = { tipo = "comprar", objeto = g.item, cuantos = tonumber(g.count) or 1, pnj = g.npc }
	elseif t == "craft" then
		o = { tipo = "fabricar", hechizo = g.spell, objeto = g.item, cuantos = tonumber(g.count) or 1,
			oficio = g.skillLine, hastaRango = tonumber(g.untilSkill) }
	elseif t == "skill" and g.skillLine then
		o = { tipo = "oficio", oficio = g.skillLine, rango = tonumber(g.level) or 1 }
	elseif t == "train" then
		o = { tipo = "entrenar", oficio = g.skillLine, rango = tonumber(g.rank), pnj = g.npc }
	elseif t == "level" then
		o = { tipo = "subir", nivel = tonumber(g.level) or 1 }
	elseif t == "fly" and (g.node or g.taxi) then
		o = { tipo = "volar", nodo = tonumber(g.node or g.taxi) }
	elseif t == "hearth" then
		o = { tipo = "piedra" }
	elseif t == "sethome" then
		o = { tipo = "piedra", fijar = true, pnj = g.npc }
	elseif t == "goto" then
		o = { tipo = "ir", texto = type(g.text) == "string" and g.text ~= "" and g.text or nil }
	elseif t == "learn" and tonumber(g.spell) then
		-- 1.5.5 (PL7): aprender una receta: hecha cuando la sabes (antes, una nota que nunca se cerraba)
		o = { tipo = "aprender", hechizo = tonumber(g.spell), receta = tonumber(g.item), linea = tonumber(g.skillLine),
			texto = type(g.text) == "string" and g.text ~= "" and g.text or nil }
	else
		-- una meta de misión sin misión, o un tipo que el motor propio no lleva: una nota
		local texto = type(g.text) == "string" and g.text ~= "" and g.text or nil
		if not texto and type(g.title) == "string" then texto = g.title end
		o = { tipo = "nota", texto = texto or L["Sigue la ruta"] }
	end
	if o.tipo ~= "nota" then lugar(o, g) end
	-- (con candidatos, el lugar y quién lo elige el motor: sin un PNJ fijo)
	if lista and o.tipo ~= "nota" and not o.mapa then
		o.candidatos = lista
		if o.tipo == "comprar" or o.tipo == "entrenar" then o.pnj = nil end
	end
	if t == "goto" and not (o.lugar or o.mapa) then o = { tipo = "nota", texto = o.texto or L["Sigue la ruta"] } end
	if g.optional then o.opcional = true end
	for _, k in ipairs(EXTRAS) do if g[k] ~= nil then o[k] = g[k] end end
	-- el nombre de quien da, recibe o hay que buscar, si Rutas ya lo sabe (lo usa
	-- el texto de la meta cuando el juego aún no lo enseñó)
	local nombre = (type(g.npcName) == "string" and g.npcName ~= "" and g.npcName) or (type(g.objName) == "string" and g.objName ~= "" and g.objName) or nil
	if nombre and o.tipo ~= "nota" then o.nombre = nombre end
	return o
end
G.AMeta = meta

function G.AGuia(paso)
	if type(paso) ~= "table" then return nil end
	if type(paso.objetivos) == "table" then -- (ya viene en el formato propio)
		if paso.hace and not paso.extra then paso.extra = { hace = paso.hace } end
		return paso
	end
	local out = { titulo = type(paso.title) == "string" and paso.title or nil, nota = type(paso.note) == "string" and paso.note or nil,
		por = type(paso.por) == "string" and paso.por or nil, clave = paso.clave, objetivos = {} }
	if paso.section ~= nil or paso.hace then out.extra = { tramo = paso.section, hace = paso.hace } end
	for _, g in ipairs(paso.goals or {}) do
		local o = meta(g)
		if o then out.objetivos[#out.objetivos + 1] = o end
	end
	-- 1.5.5 (PL7): «Compra la receta» y «Aprende la receta» del mismo paso: comprarla queda
	-- hecho cuando ya la sabes (al usar el libro desaparece de tus bolsas)
	for _, a in ipairs(out.objetivos) do
		if a.tipo == "aprender" and a.receta then
			for _, c in ipairs(out.objetivos) do
				if c.tipo == "comprar" and c.objeto == a.receta then c.ensena, c.linea = a.hechizo, a.linea end
			end
		end
	end
	-- un paso que se salta solo al pasar una habilidad (`when` de oficio): con tu
	-- oficio en ese rango el paso ya está hecho (AlfaGuia: `hastaOficio`), sin
	-- pedir lo demás del paso (comprar el pico de un tramo que ya pasaste)
	local w = type(paso.when) == "table" and paso.when[1]
	if type(w) == "table" and w.k == "skill" and w.neg and w.skillLine and w.n then
		out.hastaOficio = { tonumber(w.skillLine), tonumber(w.n) }
	end
	if #out.objetivos == 0 then out.objetivos[1] = { tipo = "nota", texto = out.titulo or L["Sigue la ruta"] } end
	return out
end

local function convertir(def)
	local pasos, seg = {}, {}
	for _, s in ipairs(def.steps or {}) do
		local p = G.AGuia(s)
		if p then
			pasos[#pasos + 1] = p
			-- (1.7.0, R7: lo que tarda cada parada, si se midió: AlfaGuia.Segundos)
			seg[#seg + 1] = tonumber(s.seg) and format("%d", s.seg + 0.5) or nil
		end
	end
	local esp = G.Especial(def.id)
	return {
		id = def.id, esquema = 1, titulo = def.title, categoria = "plan", faccion = def.faction, zona = tonumber(def.zone),
		autor = def.author, nota = type(def.notes) == "string" and def.notes or nil, especial = esp,
		-- las especiales (cerrar, recoger, desbloquear, circuito) no salen en la biblioteca
		oculta = esp ~= nil or nil,
		pasos = pasos, segundos = #pasos > 0 and #seg == #pasos and table.concat(seg, ",") or nil,
	}
end
G.Convertir = convertir

-- AlfaGuia guarda su propia copia: lo armado en Rutas no se toca.
local function registrar(def)
	local Gu = AG()
	if not (Gu and Gu.Registrar) then return false, "motor" end
	local ok, err = Gu.Registrar(convertir(M.Copia(def)))
	return ok and true or false, err
end

-- 1.4.9 (O28): lo guardado de cada guía va sin los campos que G.Def pone
-- siempre igual (paquete, categoría, autor, versión, facción, palabras, nombre
-- de la zona): se rearman al cargar. Y con la fecha de su último uso (t): una
-- guía que no usas hace PODAR días se borra (la ruta sigue: «Seguir» la arma
-- otra vez). Antes cada guía guardaba todo y las cuentas viejas pasaban de 49 KB.
local FIJOS = { pack = true, category = true, author = true, version = true, faction = true, keywords = true, zoneName = true }
G.PODAR = 30 -- días
local function ahoraSeg() return time and time() or 0 end

local function compacta(def, t)
	local out = {}
	for k, v in pairs(def) do
		if not FIJOS[k] then out[k] = M.Copia(v) end
	end
	out.t = t or ahoraSeg()
	return out
end
G.Compacta = compacta

-- La guía entera otra vez, de lo guardado.
local function entera(g)
	local extra = {}
	for k, v in pairs(g) do
		if k ~= "id" and k ~= "title" and k ~= "steps" and k ~= "t" and not FIJOS[k] then extra[k] = v end
	end
	return G.Def(g.id, g.title, g.steps, extra)
end
G.Entera = entera

local function vieja(g)
	local t = type(g) == "table" and tonumber(g.t)
	return t ~= nil and t > 0 and ahoraSeg() - t > G.PODAR * 86400
end

-- A dónde se guarda una guía de este personaje.
local function guardar(def)
	local p = M.Personaje()
	local esp = G.Especial(def.id)
	if esp then
		p.especiales = type(p.especiales) == "table" and p.especiales or {}
		p.especiales[esp] = compacta(def)
	else
		local rutaId = def.id:sub(#PACK + 2)
		p.guias[rutaId] = compacta(def)
	end
end

-- La guía se usó (está en una pestaña o es tu ruta en marcha): su fecha, al día.
function G.Usada(id)
	if not G.EsNuestra(id) then return end
	local p = M.Personaje()
	local esp = G.Especial(id)
	local g
	if esp then g = type(p.especiales) == "table" and p.especiales[esp] or nil
	else g = p.guias[id:sub(#PACK + 2)] end
	if type(g) == "table" then g.t = ahoraSeg() end
end

function G.Instalar(def)
	local ok, err = registrar(def)
	if not ok then return false, err end
	guardar(def)
	return true
end

-- Un plan nuevo, pedido con un clic, empieza limpio (1.2.2): lo omitido y lo
-- marcado de esa guía se olvida (AlfaGuia.Reiniciar). Lo hecho en el juego
-- sigue hecho.
function G.Olvidar(id)
	local Gu = AG()
	if type(id) ~= "string" or not (Gu and Gu.Reiniciar) then return end
	pcall(Gu.Reiniciar, id)
end

-- op.solo (1.7.7, mejora 2): solo cambia la guía del recuadro; no lo abre ni cierra tus ventanas
-- (lo que sigue solo, sin un clic tuyo).
function G.Abrir(id, op)
	local Gu = AG()
	if not (Gu and Gu.AbrirPestana and N.Conectado and N.Conectado()) then return nil, "login" end
	if not (Gu.Hay and Gu.Hay(id)) then return nil, "nada" end
	for i, t in ipairs((Gu.Pestanas())) do
		if t.id == id then
			Gu.ElegirPestana(i)
			return i
		end
	end
	local i, motivo = Gu.Abrir(id)
	if not i then return nil, motivo == "pestanas" and "tabs" or (motivo or "tabs") end
	-- Como el "Guíame" de siempre: la ventana de la guía se muestra (y las
	-- de Alfa se cierran). Solo lo abre un clic: Seguir, Liberar, Recoger...
	if not (type(op) == "table" and op.solo) then M.Empezar() end
	return i
end

local function activaId()
	local Gu = AG()
	local a = Gu and Gu.Actual and Gu.Actual()
	return a and a.id
end

-- 1.2.6: la guía que tenías antes de abrir «Desbloquear», para volver a
-- ella al terminar. Se guarda por personaje (sobrevive a un /reload).
function G.RecordarVuelta()
	local id = M.Seguida.Antes(activaId()) -- (1.7.1: de una misión elegida, la guía de abajo)
	if type(id) ~= "string" then M.Personaje().vuelta = nil return end -- (1.9.1: sin guía abierta no hay a cuál volver; la de otra vez no cuenta)
	if G.Especial(id) == "desbloquear" then return end
	M.Personaje().vuelta = id
end

-- Regresa a la guía de antes (si sigue existiendo); true si la abrió.
function G.Volver()
	local p = M.Personaje()
	local id = p.vuelta
	p.vuelta = nil
	if type(id) ~= "string" then return false end
	return G.Abrir(id) ~= nil
end

function G.Activa()
	local id = activaId()
	if not G.EsNuestra(id) then return nil end
	return G.Especial(id) or id:sub(#PACK + 2)
end

-- Las pestañas abiertas (una lista, vacía si no hay motor).
local function pestanas()
	local Gu = AG()
	local ok, l = pcall(function() return Gu and Gu.Pestanas and (Gu.Pestanas()) end)
	return ok and type(l) == "table" and l or {}
end

-- ¿Está la guía de esta ruta abierta en alguna pestaña?
function G.Abierta(id)
	for _, t in ipairs(pestanas()) do
		if type(t) == "table" and t.id == id then return true end
	end
	return false
end

-- Una ruta borrada: su pestaña se cierra y la guía sale de la lista.
function G.Retirar(rutaId)
	local Gu = AG()
	local id = G.IdRuta(rutaId)
	if not (Gu and Gu.Hay and Gu.Hay(id)) then return end
	Gu.Quitar(id)
end

---------------------------------------------------------------------------
-- 1.5.0: la guía hacia un objeto («Guíame» de Mis planes y Conseguir), de los
-- datos de Alfa: de dónde sale y AlfaGuia lleva la flecha al punto más cercano de
-- esa fuente. Antes era Lookup.BuildGuide/Guide del motor viejo.
-- 1.5.5 (PL2): todas sus fuentes (AlfaDatos.FuentesDe, el catálogo: botín, objetos
-- del mundo, vendedores y pesca; antes solo AlfaDatos.Fuentes, los objetos de misión:
-- «No hay un camino» para la Serviola, el torio, la arcanita…), con AlfaDatos.FuentesTodas
-- y AlfaDatos.MejorFuente (equipo E: lo que menos tarda desde donde estás). Si comprar es lo
-- mejor, «Compra» (el motor elige al vendedor más cercano, MotorPasos.lua); si no, «Junta»
-- de lo que más rinde cerca de ti, el agua donde se pesca incluida (AlfaDatos.DondePescar).
---------------------------------------------------------------------------
-- -> pasos (forma de siempre) | nil, motivo ("datos" | "nosource" | "pesca": solo se pesca
-- y tu Pesca no alcanza ninguna de sus aguas, o no se sabe dónde están)
function G.PasosObjeto(item, cantidad)
	item, cantidad = tonumber(item), tonumber(cantidad) or 1
	local AD = rawget(_G, "AlfaDatos")
	if not (item and AD and AD.Cargar and AD.Cargar()) then return nil, "datos" end
	if AD.CargarObjetos then pcall(AD.CargarObjetos) end -- (un clic, fuera de combate: el catálogo)
	-- (AlfaDatos.FuentesTodas, equipo E: misión + catálogo + lo aprendido, sin recortar)
	local f
	if type(AD.FuentesTodas) == "function" then
		local ok, r = pcall(AD.FuentesTodas, item)
		f = ok and type(r) == "table" and r or nil
	end
	f = f or AD.Fuentes(item)
	local function n(k) return type(f) == "table" and type(f[k]) == "table" and #f[k] or 0 end
	local vende, suelta, pesca = n("vende"), n("pnj") + n("obj"), n("pesca")
	if vende + suelta + pesca == 0 then return nil, "nosource" end
	if vende + suelta == 0 then
		-- solo se pesca: si hay un agua donde tu Pesca alcanza, la flecha te lleva (MotorPasos)
		local hay = false
		if type(AD.DondePescar) == "function" then
			local ok, l = pcall(AD.DondePescar, item)
			for _, w in ipairs(ok and type(l) == "table" and l or {}) do
				if w.puedes and type(w.lugar) == "table" then hay = true break end
			end
		end
		if not hay then return nil, "pesca" end
	end
	local nombre = M.NombreObjeto and M.NombreObjeto(item) or tostring(item)
	-- Lo que menos tarda desde donde estás (AlfaDatos.MejorFuente: camino + lo que tarda en caer
	-- o en comprar); sin respuesta, comprar si alguien lo vende.
	local mejor
	if type(AD.MejorFuente) == "function" then
		local ok, r = pcall(AD.MejorFuente, item, nil, { pesca = true })
		mejor = ok and type(r) == "table" and r or nil
	end
	local comprar = (mejor and mejor.tipo == "vende") or (not mejor and vende > 0)
	local meta, nota
	if comprar then
		meta = { t = "buy", item = item, itemName = nombre, count = cantidad }
		nota = L["Lo vende un comerciante: la flecha te lleva al más cercano."]
	else
		meta = { t = "collect", item = item, itemName = nombre, count = cantidad }
		nota = L["La flecha te lleva a donde sale más cerca de ti."]
	end
	return { { title = nombre, note = nota, goals = { meta } } }, nil, mejor
end

-- Abre la guía hacia un objeto. -> id | nil, motivo ("datos" | "nosource" | "tabs" | "login")
function G.GuiarObjeto(item, cantidad)
	local pasos, motivo, mejor = G.PasosObjeto(item, cantidad)
	if not pasos then return nil, motivo end
	local id = G.IdEspecial("objeto")
	local def = G.Def(id, pasos[1].title, pasos, {})
	G.Olvidar(id)
	if not G.Instalar(def) then return nil, "noguide" end
	local i, m = G.Abrir(id)
	if not i then return nil, m end
	-- 1.5.9: si no es de tu nivel, lo dice antes de salir (Peligro.lua).
	local lg = mejor and mejor.lugar
	if lg and lg.map and M.Peligro and M.Peligro.AvisarRiesgo then
		N.Intentar("rutas.peligro", M.Peligro.AvisarRiesgo, { { mapa = lg.map, x = lg.x, y = lg.y, npc = mejor.tipo == "pnj" and mejor.id or nil } },
			{ clave = "objeto:" .. item, otra = M.Peligro.SinOtra })
	end
	return id
end

---------------------------------------------------------------------------
-- Al cargar: las guías guardadas de este personaje
---------------------------------------------------------------------------

local function restaurar()
	local p = M.Personaje()
	-- (lista de claves antes: se borran y se reescriben entradas al recorrer)
	local claves = {}
	for rutaId in pairs(p.guias) do claves[#claves + 1] = rutaId end
	for _, rutaId in ipairs(claves) do
		local def = p.guias[rutaId]
		if type(def) ~= "table" or type(def.id) ~= "string" or not M.Ruta(rutaId) then
			p.guias[rutaId] = nil
		elseif vieja(def) and p.activa ~= rutaId then
			p.guias[rutaId] = nil -- 1.4.9 (O28): sin usar hace un mes
		else
			-- Las de antes (enteras, sin fecha) se guardan compactas y su mes empieza hoy.
			if def.t == nil or def.pack ~= nil then def = compacta(def, def.t) p.guias[rutaId] = def end
			if not registrar(entera(def)) then p.guias[rutaId] = nil end
		end
	end
	p.liberar = nil -- (versiones viejas: ahora va en especiales)
	-- (1.2.2: una vez por personaje, «Cerrar mis misiones» sin lo omitido de
	-- planes viejos; en el motor propio lo omitido va por guía: ya está limpio)
	p.olvido122 = true
	if type(p.especiales) == "table" then
		local esp = {}
		for k in pairs(p.especiales) do esp[#esp + 1] = k end
		for _, k in ipairs(esp) do
			local def = p.especiales[k]
			if not (ESPECIALES[k] and type(def) == "table" and type(def.id) == "string") or vieja(def) then
				p.especiales[k] = nil
			else
				if def.t == nil or def.pack ~= nil then def = compacta(def, def.t) p.especiales[k] = def end
				if not registrar(entera(def)) then p.especiales[k] = nil end
			end
		end
	end
end

G.Restaurar = restaurar -- (el banco)

-- 1.4.9 (O28): al entrar, las guías de Alfa abiertas en una pestaña y tu ruta en
-- marcha cuentan como usadas (así una que sigues no se poda).
local function marcarUsadas()
	for _, t in ipairs(pestanas()) do
		if type(t) == "table" then G.Usada(t.id) end
	end
	local p = M.Personaje()
	if p.activa then G.Usada(G.IdRuta(p.activa)) end
end
G.MarcarUsadas = marcarUsadas
-- 1.5.6 (R4, integración): a los 7 s, no a los 5: a los 5 s cargan los datos de Alfa (Motor.lua,
-- G.DATOS_S) y caían en el mismo cuadro (21 ms juntos).
if N.AlConectar then N.AlConectar(function() N.Despues(7, function() pcall(marcarUsadas) end) end) end
if N.Escuchar then N.Escuchar("ALFA_GUIA", function() pcall(marcarUsadas) end) end

local function alCargar(_, nombre)
	if nombre ~= ADDON then return end
	if N.QuitarEvento then N.QuitarEvento("ADDON_LOADED", alCargar) end
	local ok, err = pcall(restaurar)
	if not ok then N.Error(err) end
end
N.Evento("ADDON_LOADED", alCargar)

-- U47 (1.5.0): cada «plan» con su nombre, y Lya sabe contar la diferencia.
N.Evento("PLAYER_LOGIN", function()
	local Lya = rawget(_G, "AlfaLya")
	if not (type(Lya) == "table" and type(Lya.Ensenar) == "function") then return end
	pcall(Lya.Ensenar, { id = "rutas.nombres", icono = "ic-ruta", modulo = M.ID,
		pregunta = L["¿Qué diferencia hay entre una guía, Mis rutas, Mis planes y la ruta de entregas?"],
		respuesta = L["Una guía te lleva paso a paso por una zona. Mis rutas son caminos que armas por tramos. Mis planes son tus metas: un objeto, oro, un lugar. La ruta de entregas cierra tus misiones. Todo, en Planes."] })
end)
