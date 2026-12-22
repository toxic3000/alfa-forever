-- Alfa - Base: un trabajo largo, repartido en varios cuadros (1.7.2). toxic3000 / La Jauría. GPL-3.0.
--
-- Abrir una página de Alfa por primera vez arma de 100 a 386 piezas de un jalón (de 25 a 62 ms: un tirón). Así se arma
-- por partes: lo que quepa en este cuadro ahora mismo, y lo demás en los que siguen (la página sale de 3 a 6 cuadros
-- después, dentro de su fundido). Quien arma no cambia: las piezas del Kit preguntan B.Respiro() entre una y otra.
--
--   N.EnPedazos(fn, { tope = ms por cuadro (10), alAcabar = fn(ok, ...lo que dio fn) }) -> trabajo
--       corre el primer pedazo ya; si acaba ahí, alAcabar() corre ya también (todo queda como una llamada normal)
--       trabajo.acabado       true al terminar
--       trabajo:Terminar()    lo que falte, ahora mismo
--       op.primero (1.9.1)    los ms del primer pedazo, si en este cuadro ya se gastó algo
--       op.segundo (1.9.1)    los ms del segundo pedazo: tras un clic cae en el mismo cuadro que el primero
--       op.alSeguir / op.alPausar (1.9.1): fn() antes de cada pedazo / al soltar el cuadro a medias
--   N.Respiro(pieza)          entre bloque y bloque: si el cuadro ya gastó lo suyo, sigue en el otro. Fuera de un trabajo no
--                             hace nada. Donde no se puede parar (dentro de un pcall, de un table.sort: Lua no deja) sigue
--                             de largo y para en la que venga. pieza = true: entre piezas sueltas (un botón, una tarjeta);
--                             ahí solo se para mientras la página se arma, no mientras se llena (N.Llenando): quien llena
--                             mira si algo existe y lo crea, y si en medio otro lo llena también, salía dos veces.
--   N.OtroCuadro()            lo que sigue empieza en un cuadro nuevo, con su tope entero (1.7.3: lo que se va a ver se pinta junto)
--   N.Llenando(si)            el trabajo que corre ya está llenando
--   N.EnTrabajo() -> bool     ¿esto lo está haciendo el trabajo, o un aviso del juego que llegó en medio?
--   N.LlamarCediendo(fn, ...) como pcall, pero dentro de un trabajo fn sí puede parar

local B = AlfaBase
local coroutine, type, pcall, find = coroutine, type, pcall, string.find
local crear, seguir, parar, estado, corriendo = coroutine.create, coroutine.resume, coroutine.yield, coroutine.status, coroutine.running

local function reloj()
	local f = debugprofilestop
	return type(f) == "function" and f() or 0
end

local hilos = setmetatable({}, { __mode = "k" }) -- corrutina -> su trabajo
local actual = nil -- el trabajo que está corriendo ahora mismo

-- ¿Hay una función de C en medio (pcall, table.sort, un gancho del juego)? Ahí Lua no deja parar. Sin poder saberlo, sí.
local function enC()
	local pila = type(debugstack) == "function" and debugstack(3, 100, 100) or ""
	return type(pila) ~= "string" or pila == "" or find(pila, "[C]", 1, true) ~= nil or find(pila, "\n...", 1, true) ~= nil
end

function B.Respiro(pieza)
	local j = actual
	if not j or j.prisa or (pieza and j.llenando) then return end
	local co = corriendo()
	if not co or hilos[co] ~= j then return end
	local t = reloj()
	if t - j.desde < j.tope or t < j.miro then return end
	if enC() then j.miro = t + 0.5 return end -- (mirar la pila cuesta: no en cada pieza)
	parar()
end

function B.OtroCuadro()
	local j = actual
	local co = corriendo()
	if not j or j.prisa or not co or hilos[co] ~= j or enC() then return end
	parar()
end

function B.Llenando(si) if actual then actual.llenando = si and true or nil end end
-- ¿quien pregunta es parte del trabajo que corre? (no un aviso que llegó en medio)
function B.EnTrabajo()
	local co = corriendo()
	return co ~= nil and hilos[co] ~= nil and hilos[co] == actual
end

function B.LlamarCediendo(fn, ...)
	local j = actual
	local co = corriendo()
	if not j or j.prisa or not co or hilos[co] ~= j or enC() then return pcall(fn, ...) end
	local hilo = crear(fn)
	hilos[hilo] = j
	local function tras(...)
		if estado(hilo) ~= "suspended" then hilos[hilo] = nil return ... end
		parar()
		return tras(seguir(hilo))
	end
	return tras(seguir(hilo, ...))
end

local function pedazo(j)
	if j.acabado or j.corre then return end
	if j.alSeguir then j.alSeguir() end
	local antes = actual
	actual, j.corre, j.desde, j.miro = j, true, reloj(), 0
	if j.primero then j.desde, j.primero = j.desde - (j.tope - j.primero), nil end
	local function tras(ok, ...)
		actual, j.corre = antes, nil
		if estado(j.hilo) == "suspended" then if j.alPausar then j.alPausar() end return end
		j.acabado = true
		-- 1.8.2: Lua 5.1 no tiene efímeros: «hilos[hilo] = j» con j.hilo = hilo no se suelta nunca (clave y valor se sostienen).
		-- Cada trabajo por partes que acababa dejaba su corrutina en la memoria (unos 4 KB por cambio en las bolsas).
		hilos[j.hilo] = nil
		if not ok then
			local eh = geterrorhandler and geterrorhandler()
			if type(eh) == "function" then eh((...)) end
		end
		if j.alAcabar then j.alAcabar(ok, ...) end
	end
	tras(seguir(j.hilo))
end

local Trabajo = {}
Trabajo.__index = Trabajo
function Trabajo:Terminar()
	self.prisa = true
	while not self.acabado and not self.corre do pedazo(self) end
end

function B.EnPedazos(fn, op)
	op = op or {}
	local j = setmetatable({ hilo = crear(fn), tope = op.tope or 10, alAcabar = op.alAcabar, desde = 0, miro = 0, pedazos = 0,
		alSeguir = op.alSeguir, alPausar = op.alPausar, primero = op.primero }, Trabajo)
	hilos[j.hilo] = j
	pedazo(j)
	j.primero = op.segundo
	if not j.acabado then
		B.PorPedazos(function()
			j.pedazos = j.pedazos + 1
			-- (el jugador está esperando: lo de fondo le cede el cuadro)
			local Nu = rawget(_G, "AlfaNucleo")
			if Nu and Nu.Tarea and Nu.Tarea.Urgente then Nu.Tarea.Urgente("ventana") end
			pedazo(j)
			return not j.acabado
		end)
	end
	return j
end

B.Publicar("EnPedazos", "Respiro", "OtroCuadro", "Llenando", "EnTrabajo", "LlamarCediendo")
