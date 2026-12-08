-- Alfa - Enciclopedia: aprender los nombres del juego (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- Los datos de Alfa solo traen números: el nombre de cada objeto, PNJ y misión,
-- en tu idioma, lo da el juego. Lo que el juego ya conoce (su caché) se lee al
-- armar cada catálogo; lo demás se le pide aquí, en segundo plano y de a pocos
-- por segundo (cada objeto, misión o PNJ que el juego no conoce es una pregunta
-- al servidor): al llegar, el nombre entra en su fila y el catálogo se vuelve a
-- ordenar. Nada en combate; nada antes de abrir la Enciclopedia.
--
--   Nm.Empezar(tipo)            pide los que faltan de ese catálogo (Catalogo.lua lo llama)
--   Nm.Avance(tipo) -> sabidos, total | nil   (nil: ya están todos)
--   Nm.POR_SEGUNDO, Nm.PNJ_POR_SEGUNDO   cuántas preguntas por segundo

local ADDON, M = ...
local N, K = M.N, M.K
local Cat = M.Cat
local Nm = {}
M.Nombres = Nm

local type, ipairs, pairs, pcall, tonumber, rawget, next = type, ipairs, pairs, pcall, tonumber, rawget, next
local min = math.min

-- 1.5.0 (rendimiento): las filas a la vista piden su nombre al pintarse (M.Nombre);
-- esto es solo el fondo, más despacio y solo con la ventana abierta.
Nm.POR_SEGUNDO = 15      -- objetos y misiones que se le piden al juego por segundo
Nm.PNJ_POR_SEGUNDO = 8   -- PNJ que el juego no conocía, por segundo
Nm.SABIDOS_POR_PASO = 800  -- filas cuyo nombre se busca en la caché del juego por segundo (no cuesta)
Nm.REINTENTO = 4         -- segundos antes de volver a mirar un PNJ que no contestó
Nm.INTENTOS = 3
Nm.ORDENAR_CADA = 120    -- segundos: reordenar mientras siguen llegando (1.5.9: antes 30; con la ventana abierta,
                         -- cada 30 s eran ~5 cuadros de más de 10 ms y 2,7 MB de basura por minuto)

local NECESITA = { item = "objeto", mount = "objeto", pet = "objeto", recipe = "objeto", tabard = "objeto",
	npc = "pnj", rare = "pnj", quest = "mision" }
local TIPOS_DE = { objeto = { "objeto", "montura", "mascota" }, pnj = { "pnj", "raro" }, mision = { "mision" } }

local trabajo = {} -- tipo -> { filas = { i, ... }, pos, total, faltan, reintentos = { { i, cuando, n } } }
local programado = false
local ultimoOrden = {}

local function AD() local d = rawget(_G, "AlfaDatos") return type(d) == "table" and d or nil end
local function ahora() return GetTime and GetTime() or 0 end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

local tick

local function programar(seg)
	if programado then return end
	programado = true
	C_Timer.After(seg or 1, tick)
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

-- Un nombre que llegó: a su fila (en cada catálogo que la tenga).
local function poner(kind, id, nombre)
	local alguno = false
	local t = NECESITA[kind]
	for _, tipo in ipairs(TIPOS_DE[t] or {}) do
		for _, k in ipairs(t == "objeto" and { "item", "mount", "pet", "recipe", "tabard" } or t == "pnj" and { "npc", "rare" } or { "quest" }) do
			if Cat.PonerNombre(tipo, k, id, nombre) then
				alguno = true
				local w = trabajo[tipo]
				if w then w.faltan = w.faltan - 1 end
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
end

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

local function pasoDe(tipo, w, cuenta)
	local c = Cat.Col(tipo)
	local D = AD()
	if not (c and D) then return true end
	local revisadas = 0
	local t = ahora()
	-- Primero los PNJ que no contestaron la vez pasada.
	local quedan = {}
	for _, r in ipairs(w.reintentos) do
		if t - r.cuando >= Nm.REINTENTO and cuenta.pnj < Nm.PNJ_POR_SEGUNDO and (c.nom[r.i] or "") == "" then
			local id = c.id[r.i]
			local ok, v = pcall(D.Nombre, "pnj", id)
			if ok and type(v) == "string" and v ~= "" then
				M.nombresPnj[id] = v
				poner(Cat.Kind(c, r.i), id, v)
			else
				cuenta.pnj = cuenta.pnj + 1
				if r.n + 1 < Nm.INTENTOS then quedan[#quedan + 1] = { i = r.i, cuando = t, n = r.n + 1 } end
			end
		elseif (c.nom[r.i] or "") == "" then
			quedan[#quedan + 1] = r
		end
	end
	w.reintentos = quedan
	-- 1) Lo que el juego ya sabe (su caché): sin preguntar nada, muchas por segundo.
	while (w.revisadas or 0) < #w.filas and revisadas < Nm.SABIDOS_POR_PASO do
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
	while w.pos < #w.filas do
		local i = w.filas[w.pos + 1]
		local kind, id = Cat.Kind(c, i), c.id[i]
		local nec = NECESITA[kind]
		if (c.nom[i] or "") ~= "" then
			w.pos = w.pos + 1
		elseif nec == "pnj" then
			if cuenta.pnj >= Nm.PNJ_POR_SEGUNDO then break end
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
			if cuenta.pedidos >= Nm.POR_SEGUNDO then break end
			local sabido = M.NombreSiSe(kind, id)
			if sabido then
				poner(kind, id, sabido)
			else
				if D.PedirNombre then pcall(D.PedirNombre, nec, id) end
				cuenta.pedidos = cuenta.pedidos + 1
			end
			w.pos = w.pos + 1
		end
	end
	local fin = w.pos >= #w.filas and #w.reintentos == 0
	reordenar(tipo, fin)
	return fin
end

tick = function()
	programado = false
	if enCombate() then return programar(2) end
	-- (con la ventana cerrada no se le pregunta nada al servidor: solo la caché)
	-- 1.5.0 (rendimiento): con la ventana cerrada no se hace nada (ni la caché ni
	-- reordenar): lo que llegue entra en su fila (Nm.Poner) y se ordena al abrirla.
	local abierta = not (M.V and M.V.Visible) or M.V.Visible()
	-- 1.5.1: con la ventana cerrada solo se vuelve a mirar si queda trabajo (antes, cada 5 s sin fin)
	if not abierta then
		if next(trabajo) then programar(5) end
		return
	end
	local cuenta = { pnj = 0, pedidos = 0 }
	local queda = false
	for tipo, w in pairs(trabajo) do
		if pasoDe(tipo, w, cuenta) then
			-- (lo pedido sigue llegando: AD.AlNombre lo pone en su fila; lo que no
			-- llega en 30 s ya no se espera: queda su nombre provisional)
			w.listoDesde = w.listoDesde or ahora()
			if w.faltan <= 0 or ahora() - w.listoDesde > 30 then trabajo[tipo] = nil end
		else
			queda = true
		end
	end
	-- Los catálogos con nombres que llegaron tarde, ordenados de nuevo.
	for _, t in ipairs(M.TIPOS) do reordenar(t.clave, not queda) end
	if queda or next(trabajo) then programar(1) end
end
