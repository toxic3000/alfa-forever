-- Alfa - Enciclopedia: aprender los nombres del juego (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- Los datos de Alfa solo traen números: el nombre de cada objeto, PNJ y misión,
-- en tu idioma, lo da el juego. Lo que el juego ya conoce (su caché) se lee al
-- armar cada catálogo; lo demás se le pide aquí, en segundo plano y de a pocos
-- por segundo (cada objeto, misión o PNJ que el juego no conoce es una pregunta):
-- al llegar, el nombre entra en su fila y el catálogo se vuelve a ordenar. Nada en
-- combate, nada antes de abrir la Enciclopedia y nada en tu archivo guardado.
--
-- 1.7.2 (punto 30): a 15 por segundo, conocerlos todos eran 25 minutos. Ahora, mientras
-- buscas (algo escrito, con la ventana abierta y fuera de combate) se pide más rápido:
--   * primero lo más probable: lo que se consigue y es de tu nivel, luego lo que no pide
--     nivel (materiales, comida, cosas de misión), lo demás que se consigue, y al final lo
--     que no se sabe de dónde sale; y la mayor parte, del tipo que tienes a la vista;
--   * el ritmo lo ponen las respuestas: empieza en Nm.INICIO, sube de a Nm.SUBE por segundo
--     hasta Nm.TOPE mientras contesta en menos de Nm.AL_DIA s, se queda igual si tarda, se parte a
--     la mitad si algo lleva más de Nm.TARDE s sin respuesta, y nunca hay más de
--     Nm.EN_VUELO s de preguntas sin contestar: si el juego calla, queda un goteo (1-2 por segundo);
--   * repartido en cuatro veces por segundo, para que ningún cuadro lo note;
--   * un nombre recién llegado que va con lo que escribiste sale solo en la lista (M.alHallado).
--
--   Nm.Empezar(tipo)            pide los que faltan de ese catálogo (Catalogo.lua lo llama)
--   Nm.Buscar(texto, tipo)      lo que escribiste y dónde (Ventana.lua); sin texto, al ritmo de fondo
--   Nm.BuscarDesde(texto, tipo, vigente, alHallar)   lo mismo desde otra ventana, con la Enciclopedia cerrada (2.0.0: el
--                               editor de planes): pide mientras vigente() sea cierto; alHallar() al llegar uno que va
--   Nm.Avance(tipo) -> sabidos, total | nil   (nil: ya están todos)
--   Nm.Falta(tipo) -> segundos | nil          cuánto falta al ritmo de ahora (nil: no se sabe)
--   Nm.Ritmo() -> { objeto, enVuelo, mision, misionEnVuelo, pnj }   por segundo, y sin contestar (para el banco)
--   Nm.POR_SEGUNDO, Nm.PNJ_POR_SEGUNDO   cuántas preguntas por segundo sin buscar nada

local ADDON, M = ...
local N, K = M.N, M.K
local Cat = M.Cat
local Nm = {}
M.Nombres = Nm

local type, ipairs, pairs, pcall, rawget, next, select = type, ipairs, pairs, pcall, rawget, next, select
local min, max, floor, abs = math.min, math.max, math.floor, math.abs

-- 1.5.0 (rendimiento): las filas a la vista piden su nombre al pintarse (M.Nombre);
-- esto es solo el fondo, más despacio y solo con la ventana abierta.
Nm.POR_SEGUNDO = 12      -- objetos que se le piden al juego por segundo
Nm.MISIONES_POR_SEGUNDO = 3  -- (entre los dos, los 15 de siempre)
Nm.PNJ_POR_SEGUNDO = 8   -- PNJ que el juego no conocía, por segundo
Nm.SABIDOS_POR_PASO = 800  -- filas cuyo nombre se busca en la caché del juego por segundo (no cuesta)
Nm.REINTENTO = 4         -- segundos antes de volver a mirar un PNJ que no contestó
Nm.TOPE_MS = 3        -- lo que gasta cada catálogo en una vuelta (2.0.0); lo demás, en la siguiente
Nm.INTENTOS = 3
Nm.ORDENAR_CADA = 120    -- segundos: reordenar mientras siguen llegando (1.5.9: antes 30; con la ventana abierta,
                         -- cada 30 s eran ~5 cuadros de más de 10 ms y 2,7 MB de basura por minuto)
-- 1.7.2 (30): mientras buscas
Nm.PASO = 0.25           -- segundos entre una tanda y la siguiente
Nm.INICIO = 30           -- por segundo, al empezar a buscar
Nm.SUBE = 10
Nm.TOPE = 100            -- objetos por segundo, como mucho
Nm.TOPE_MISION = 30      -- misiones (esas sí son una pregunta al servidor)
Nm.TOPE_PNJ = 24
Nm.MINIMO = 5
Nm.AL_DIA = 2.5          -- s: contestando así de pronto, sube
Nm.TARDE = 4             -- s: una sin contestar así de vieja, se parte a la mitad
Nm.EN_VUELO = 2.5        -- s de preguntas sin contestar, como mucho
Nm.PERDIDA = 8           -- s: ya no se espera (se vuelve a pedir una vez, al final)
Nm.OTROS = 0.2           -- de cada tanda, para los tipos que no estás viendo

local NECESITA = { item = "objeto", mount = "objeto", pet = "objeto", recipe = "objeto", tabard = "objeto",
	npc = "pnj", rare = "pnj", quest = "mision" }
local TIPOS_DE = { objeto = { "objeto", "montura", "mascota" }, pnj = { "pnj", "raro" }, mision = { "mision" } }
local KINDS_DE = { objeto = { "item", "mount", "pet", "recipe", "tabard" }, pnj = { "npc", "rare" }, mision = { "quest" } }

local trabajo = {} -- tipo -> { filas = { i, ... }, pos, total, faltan, reintentos = { { i, cuando, n } }, otraVez, nunca }
local ultimoOrden = {}
local busca -- { texto, tipo, p = Cat.Preparar(texto) } mientras hay algo escrito

local function AD() local d = rawget(_G, "AlfaDatos") return type(d) == "table" and d or nil end
local function ahora() return GetTime and GetTime() or 0 end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local fuera -- 2.0.0: { tipo, p, vigente, alHallar } mientras otra ventana de Alfa busca (Nm.BuscarDesde)
local function abierta()
	if not (M.V and M.V.Visible) or M.V.Visible() then return true end
	if fuera and not fuera.vigente() then fuera, busca = nil, nil end
	if fuera then Cat.Usado() end -- (se está usando: que no se suelte a media búsqueda)
	return fuera ~= nil
end

-- Un solo temporizador: pedirlo antes adelanta el que había.
local tick
local turno, proximo = 0, nil
local function programar(seg)
	local cuando = ahora() + (seg or 1)
	if proximo and proximo <= cuando then return end
	turno, proximo = turno + 1, cuando
	local mio = turno
	N.Despues(seg or 1, function() if mio == turno then tick() end end)
end

---------------------------------------------------------------------------
-- El ritmo: lo que se pidió y sigue sin respuesta. Objetos y misiones, cada quien con
-- el suyo: si unos no contestan, los otros no esperan.
---------------------------------------------------------------------------
local function canal(tope, fondo)
	return { tope = tope, fondo = fondo, -- los nombres de sus topes en Nm
		ritmo = nil,               -- por segundo, mientras buscas (se recuerda en la sesión)
		vuelo = {}, enVuelo = 0,   -- id -> { tipo, fila }
		pedidos = {}, cabeza = 1,  -- en orden: { id, cuando }
		deuda = 0, freno = false } -- la parte de pregunta que quedó de la tanda pasada; ¿hubo que frenar?
end
local CANAL = { objeto = canal("TOPE", "POR_SEGUNDO"), mision = canal("TOPE_MISION", "MISIONES_POR_SEGUNDO") }
local revisado = 0              -- cuándo se ajustó el ritmo
local ritmoPnj, pnjBien, pnjMal = nil, 0, 0
local media, muestras = nil, 0  -- nombres resueltos por segundo, suavizado, y de cuántos segundos sale
local resueltos, resueltosDesde = 0, nil

local function anotar(ca, id, tipo, i)
	if not ca.vuelo[id] then ca.enVuelo = ca.enVuelo + 1 end
	ca.vuelo[id] = { tipo, i }
	ca.pedidos[#ca.pedidos + 1] = { id, ahora() }
end
local function quitar(ca, id)
	local v = ca.vuelo[id]
	if v then ca.vuelo[id] = nil ca.enVuelo = ca.enVuelo - 1 end
	return v
end
-- Lo más viejo sin contestar, en segundos; lo que ya no se espera se aparta para otra vuelta.
local function masVieja(ca, t)
	local perdida = false
	local l = ca.pedidos
	if ca.cabeza > 1000 then -- (lo ya contestado, fuera: que la lista no crezca con cada pregunta)
		local n = {}
		for k = ca.cabeza, #l do n[#n + 1] = l[k] end
		ca.pedidos, ca.cabeza, l = n, 1, n
	end
	while ca.cabeza <= #l do
		local x = l[ca.cabeza]
		if ca.vuelo[x[1]] then
			local edad = t - x[2]
			-- (si hubo perdidas, cuenta como tarde: que no suba en el segundo en que se limpió la fila)
			if edad < Nm.PERDIDA then return perdida and Nm.PERDIDA or edad end
			perdida = true
			local v = quitar(ca, x[1])
			local w = trabajo[v[1]]
			if w and not (w.repetidas and w.repetidas[v[2]]) then
				w.repetidas = w.repetidas or {}
				w.repetidas[v[2]] = true
				w.otraVez = w.otraVez or {}
				w.otraVez[#w.otraVez + 1] = v[2]
			end
		end
		l[ca.cabeza] = false
		ca.cabeza = ca.cabeza + 1
	end
	ca.pedidos, ca.cabeza = {}, 1
	return perdida and Nm.PERDIDA or 0
end
local function ajustar()
	local t = ahora()
	if t - revisado < 1 then return end
	revisado = t
	for _, ca in pairs(CANAL) do
		local edad = masVieja(ca, t)
		local tope = busca and Nm[ca.tope] or min(Nm.INICIO, Nm[ca.tope])
		ca.ritmo = ca.ritmo or min(Nm.INICIO, tope)
		if edad > Nm.TARDE then ca.ritmo, ca.freno = max(Nm.MINIMO, floor(ca.ritmo / 2)), true
		elseif edad <= Nm.AL_DIA and ca.ritmo < tope then ca.ritmo = min(tope, ca.ritmo + Nm.SUBE) end
	end
	-- Los PNJ no avisan: se sabe al volver a mirarlos.
	ritmoPnj = ritmoPnj or Nm.PNJ_POR_SEGUNDO
	if pnjBien + pnjMal >= 8 then
		if pnjBien >= pnjMal * 3 then ritmoPnj = min(Nm.TOPE_PNJ, ritmoPnj + 2)
		elseif pnjMal > pnjBien then ritmoPnj = max(2, floor(ritmoPnj / 2)) end
		pnjBien, pnjMal = 0, 0
	end
	-- Cuántos se resuelven por segundo (para decir cuánto falta)
	if resueltosDesde and t > resueltosDesde then
		local v = resueltos / (t - resueltosDesde)
		media = media and (media * 0.7 + v * 0.3) or v
		muestras = muestras + 1
	end
	resueltos, resueltosDesde = 0, t
end
function Nm.Ritmo()
	local o, q = CANAL.objeto, CANAL.mision
	return { objeto = o.ritmo, enVuelo = o.enVuelo, mision = q.ritmo, misionEnVuelo = q.enVuelo, pnj = ritmoPnj }
end

-- Buscando: hay algo escrito (no un número), la ventana está abierta y no estás peleando.
local function deprisa() return busca ~= nil and abierta() and not enCombate() end
function Nm.Buscar(texto, tipo)
	if busca and busca.texto == texto and busca.tipo == tipo then return end
	local p = type(texto) == "string" and Cat.Preparar(texto) or nil
	if not (p and p.q and #p.cuerpo >= 2) or p.id then busca = nil return end
	local antes = busca
	busca = { texto = texto, tipo = tipo, p = p }
	-- (al cambiar de tipo, la cuenta de por segundo empieza otra vez)
	if not antes or antes.tipo ~= tipo then media, muestras, resueltosDesde, resueltos = nil, 0, nil, 0 end
	if next(trabajo) then programar(Nm.PASO) end
end

function Nm.BuscarDesde(texto, tipo, vigente, alHallar)
	local p = type(texto) == "string" and Cat.Preparar(texto) or nil
	if not (p and p.q and #p.cuerpo >= 2) or p.id or type(vigente) ~= "function" then return false end
	fuera = { tipo = tipo, p = p, vigente = vigente, alHallar = alHallar }
	if not (M.V and M.V.Visible and M.V.Visible()) then Nm.Buscar(texto, tipo) end -- (abierta, manda lo que buscas en ella)
	return true
end

function Nm.Empezar(tipo)
	local c = Cat.Col(tipo)
	if not c then trabajo[tipo] = nil return end -- 1.5.7 (H5): catálogo suelto, su lista de pendientes también
	local filas
	if c.sinNombre and tipo ~= "zona" then
		-- 1.5.6 (R2): el catálogo ya anotó al armarse las filas sin nombre (antes se recorría
		-- entero aquí, en el cuadro en que terminaba; las que ya lo tienen se saltan al pedir)
		filas = c.sinNombre
	else
		filas = {}
		for i = 1, c.n do
			local kind = Cat.Kind(c, i)
			if NECESITA[kind] and (c.nom[i] or "") == "" then filas[#filas + 1] = i end
		end
	end
	if #filas == 0 then trabajo[tipo] = nil return end
	trabajo[tipo] = { filas = filas, pos = 0, total = c.n, faltan = #filas, reintentos = {} }
	programar(0.5)
end

function Nm.Avance(tipo)
	local t = trabajo[tipo]
	if not t then return nil end
	return t.total - t.faltan, t.total
end

-- Al ritmo de ahora. Solo mientras buscas en ese tipo, y con la cuenta ya hecha.
function Nm.Falta(tipo)
	local t = trabajo[tipo]
	if not (t and busca and busca.tipo == tipo and media and muestras >= 3 and media >= 1) then return nil end
	-- (mientras sube sin haber tenido que frenar, lo que falta se irá al ritmo de arriba, no al de ahora)
	local porSeg = media
	if tipo == "objeto" and not CANAL.objeto.freno then porSeg = max(media, Nm.TOPE * 0.9) end
	return t.faltan / porSeg
end

local function resolver(tipo, w)
	w.faltan = w.faltan - 1
	if busca and busca.tipo == tipo then resueltos = resueltos + 1 end
end

-- Un nombre que llegó: a su fila (en cada catálogo que la tenga).
local function poner(kind, id, nombre)
	local alguno = false
	local t = NECESITA[kind]
	for _, tipo in ipairs(TIPOS_DE[t] or {}) do
		for _, k in ipairs(KINDS_DE[t]) do
			local si, i = Cat.PonerNombre(tipo, k, id, nombre)
			if si then
				alguno = true
				local w = trabajo[tipo]
				if w and not (w.nunca and w.nunca[i]) then resolver(tipo, w) end
				-- 1.7.2 (30): ¿es de lo que estás buscando? Que salga solo (Ventana.lua, sin prisa).
				if fuera and fuera.tipo == tipo and fuera.alHallar and Cat.VaCon(tipo, i, fuera.p) then K.Llamar(fuera.alHallar) end
				if busca and busca.tipo == tipo and M.alHallado and Cat.VaCon(tipo, i, busca.p) then K.Llamar(M.alHallado, tipo, i) end
			end
		end
	end
	if alguno then
		programar(1)
		if M.alNombres then K.Llamar(M.alNombres) end
	end
	return alguno
end
Nm.Poner = poner

M.AlNombreLlego = function(tipo, id, nombre)
	local kind = tipo == "objeto" and "item" or tipo == "pnj" and "npc" or tipo == "mision" and "quest" or nil
	if kind then poner(kind, id, nombre) end
	if M.alNombreFicha then M.alNombreFicha(tipo, id) end
end

-- 1.7.2 (30): la respuesta, buena o mala, deja lugar para otra pregunta. Una mala (el juego no
-- conoce ese objeto) ya no se espera: su fila se queda con su número.
local function alContestar(ev, id, bien)
	id = N.LeerNumero(id)
	if not id then return end
	local v = quitar(ev == "ITEM_DATA_LOAD_RESULT" and CANAL.objeto or CANAL.mision, id)
	if not v or bien ~= false then return end
	local w, c = trabajo[v[1]], Cat.Col(v[1])
	if not (w and c) or (c.nom[v[2]] or "") ~= "" then return end
	w.nunca = w.nunca or {}
	if not w.nunca[v[2]] then
		w.nunca[v[2]] = true
		resolver(v[1], w)
	end
end
N.Evento("ITEM_DATA_LOAD_RESULT", alContestar)
N.Evento("QUEST_DATA_LOAD_RESULT", alContestar)

-- Reordena un catálogo con nombres nuevos y avisa a la ventana.
local function reordenar(tipo, forzar)
	local c = Cat.Col(tipo)
	if not (c and c.desordenado) then return end
	local t = ahora()
	if not forzar and t - (ultimoOrden[tipo] or 0) < Nm.ORDENAR_CADA then return end
	ultimoOrden[tipo] = t
	-- 1.5.6 (R2): por partes y solo las filas que recibieron nombre (Cat.Reordenar); antes se
	-- rehacían las 17 700 claves y se ordenaba todo en un cuadro (22-25 ms cada 30 s).
	if Cat.Reordenar then
		if Cat.Reordenando and Cat.Reordenando(tipo) then return end
		Cat.Reordenar(tipo, function(ok)
			if ok and M.alNombresOrden then K.Llamar(M.alNombresOrden, tipo) end
		end)
		return
	end
	Cat.Ordenar(c)
	if M.alNombresOrden then K.Llamar(M.alNombresOrden, tipo) end
end

-- 1.7.2 (30): en qué orden se piden los objetos. Cuatro montones, por partes (unas filas por tanda).
Nm.FILAS_POR_TANDA = 3000
local CERCA = 5
local function ordenarCola(w, c)
	if w.cola == false or not c.req then w.cola = false return true end
	local s = w.cola or { i = 0, { }, { }, { }, { } }
	w.cola = s
	local nivel = M.MiNivel()
	local hasta = min(#w.filas, s.i + Nm.FILAS_POR_TANDA)
	for k = s.i + 1, hasta do
		local i = w.filas[k]
		local req = c.req[i] or 0
		local m = (req <= 1 and 2) or (abs(req - nivel) <= CERCA and 1) or 3
		if (c.q[i] or 0) >= 10 and select(2, Cat.Calidad(c, i)) then m = 4 end
		local l = s[m]
		l[#l + 1] = i
	end
	s.i = hasta
	if hasta < #w.filas then return false end
	local todas = {}
	for m = 1, 4 do for _, i in ipairs(s[m]) do todas[#todas + 1] = i end end
	w.filas, w.pos, w.revisadas, w.cola = todas, 0, 0, false
	return true
end

-- Le pide un nombre al juego. (El objeto, directo: AlfaDatos.PedirNombre lo lee antes de dos maneras.)
local function pedir(D, nec, id, tipo, i)
	anotar(CANAL[nec], id, tipo, i)
	if nec == "objeto" then
		local C = rawget(_G, "C_Item")
		if C and C.RequestLoadItemDataByID then return N.Intentar("enciclopedia.pedirNombre", C.RequestLoadItemDataByID, id) end
	end
	if D.PedirNombre then pcall(D.PedirNombre, nec, id) end
end

-- cuenta: { objeto, mision, pnj } de esta tanda; cupos: hasta cuánto de cada uno; sabidos: filas de la caché
local function pasoDe(tipo, w, cuenta, cupos, sabidos)
	local c = Cat.Col(tipo)
	local D = AD()
	if not (c and D) then return true end
	if tipo == "objeto" and not ordenarCola(w, c) then return false end
	local revisadas = 0
	local t = ahora()
	-- (2.0.0: recorrer las filas que ya tienen nombre no tenía tope: miles en un cuadro, encima de la ficha que abrías)
	local reloj0 = Cat.Reloj()
	local vueltas = 0
	local function seAcabo()
		vueltas = vueltas + 1
		if not reloj0 or vueltas % 64 ~= 0 then return false end
		return Cat.Reloj() - reloj0 >= Nm.TOPE_MS
	end
	-- Primero los PNJ que no contestaron la vez pasada.
	local quedan = {}
	for _, r in ipairs(w.reintentos) do
		if t - r.cuando >= Nm.REINTENTO and cuenta.pnj < cupos.pnj and (c.nom[r.i] or "") == "" then
			local id = c.id[r.i]
			local ok, v = pcall(D.Nombre, "pnj", id)
			if ok and type(v) == "string" and v ~= "" then
				M.nombresPnj[id] = v
				pnjBien = pnjBien + 1
				poner(Cat.Kind(c, r.i), id, v)
			else
				cuenta.pnj = cuenta.pnj + 1
				pnjMal = pnjMal + 1
				if r.n + 1 < Nm.INTENTOS then quedan[#quedan + 1] = { i = r.i, cuando = t, n = r.n + 1 } end
			end
		elseif (c.nom[r.i] or "") == "" then
			quedan[#quedan + 1] = r
		end
	end
	w.reintentos = quedan
	-- 1) Lo que el juego ya sabe (su caché): sin preguntar nada, muchas por segundo.
	while (w.revisadas or 0) < #w.filas and revisadas < sabidos do
		if seAcabo() then return false end
		w.revisadas = (w.revisadas or 0) + 1
		local i = w.filas[w.revisadas]
		if (c.nom[i] or "") == "" then
			local kind = Cat.Kind(c, i)
			local sabido = M.NombreSiSe(kind, c.id[i])
			if sabido then poner(kind, c.id[i], sabido) end
		end
		revisadas = revisadas + 1
	end
	-- 2) Lo demás se le pregunta al juego, de a pocos por segundo.
	while true do
		if seAcabo() then return false end
		if w.pos >= #w.filas then
			-- (las que nunca contestaron, una vez más)
			if not w.otraVez then break end
			w.filas, w.pos, w.revisadas, w.otraVez = w.otraVez, 0, #w.otraVez, nil
		end
		local i = w.filas[w.pos + 1]
		local kind, id = Cat.Kind(c, i), c.id[i]
		local nec = NECESITA[kind]
		if (c.nom[i] or "") ~= "" then
			w.pos = w.pos + 1
		elseif nec == "pnj" then
			if cuenta.pnj >= cupos.pnj then break end
			local ok, v = pcall(D.Nombre, "pnj", id)
			if ok and type(v) == "string" and v ~= "" then
				M.nombresPnj[id] = v
				poner(kind, id, v)
			else
				cuenta.pnj = cuenta.pnj + 1
				w.reintentos[#w.reintentos + 1] = { i = i, cuando = t, n = 1 }
			end
			w.pos = w.pos + 1
		else
			if cuenta[nec] >= cupos[nec] then break end
			local sabido = M.NombreSiSe(kind, id)
			if sabido then
				poner(kind, id, sabido)
			else
				pedir(D, nec, id, tipo, i)
				cuenta[nec] = cuenta[nec] + 1
			end
			w.pos = w.pos + 1
		end
	end
	local fin = w.pos >= #w.filas and #w.reintentos == 0 and not w.otraVez
	reordenar(tipo, fin)
	return fin
end

-- Cuántas preguntas de ese canal caben en esta tanda. parte: 1, o menos si no es lo que estás viendo.
local function cupo(ca, dt, parte)
	local porSeg = parte and max(1, ca.ritmo * parte) or min(Nm[ca.fondo], ca.ritmo)
	ca.deuda = min(porSeg, ca.deuda + porSeg * dt)
	local n = max(0, min(floor(ca.deuda), max(1, floor(porSeg * Nm.EN_VUELO)) - ca.enVuelo))
	ca.deuda = ca.deuda - n
	return n
end

tick = function()
	proximo = nil
	if enCombate() then return programar(2) end
	-- (con la ventana cerrada no se le pregunta nada al servidor: solo la caché)
	-- 1.5.0 (rendimiento): con la ventana cerrada no se hace nada (ni la caché ni
	-- reordenar): lo que llegue entra en su fila (Nm.Poner) y se ordena al abrirla.
	-- 1.5.1: con la ventana cerrada solo se vuelve a mirar si queda trabajo (antes, cada 5 s sin fin)
	if not abierta() then
		if next(trabajo) then programar(5) end
		return
	end
	local rapido = deprisa()
	ajustar()
	local dt = rapido and Nm.PASO or 1
	-- 1.7.2 (30): lo que estás viendo, a todo el ritmo (si ya está, los demás); un poco, para lo demás.
	local mio = rapido and trabajo[busca.tipo] and busca.tipo or nil
	local nec = mio and ((mio == "montura" or mio == "mascota") and "objeto" or mio)
	local function parte(cual) return rapido and ((not mio or nec == cual) and 1 or Nm.OTROS) or nil end
	local cupos = { objeto = cupo(CANAL.objeto, dt, parte("objeto")), mision = cupo(CANAL.mision, dt, parte("mision")),
		pnj = rapido and max(1, floor(ritmoPnj * dt + 0.5)) or min(Nm.PNJ_POR_SEGUNDO, ritmoPnj) }
	local sabidos = floor(Nm.SABIDOS_POR_PASO * dt)
	local cuenta = { objeto = 0, mision = 0, pnj = 0 }
	local queda = false
	local function hacer(tipo, w)
		if pasoDe(tipo, w, cuenta, cupos, sabidos) then
			-- (lo pedido sigue llegando: AD.AlNombre lo pone en su fila; lo que no
			-- llega en 30 s ya no se espera: queda su nombre provisional)
			w.listoDesde = w.listoDesde or ahora()
			if w.faltan <= 0 or ahora() - w.listoDesde > 30 then trabajo[tipo] = nil end
		else
			queda = true
		end
	end
	if mio then hacer(mio, trabajo[mio]) end
	for tipo, w in pairs(trabajo) do if tipo ~= mio then hacer(tipo, w) end end
	-- Los catálogos con nombres que llegaron tarde, ordenados de nuevo.
	for _, t in ipairs(M.TIPOS) do reordenar(t.clave, not queda) end
	if queda or next(trabajo) then programar(rapido and Nm.PASO or 1) end
end
