-- Alfa - Rutas: trabajo en segundo plano. Leer miles de misiones u objetos
-- de una vez congelaría el juego, así que cada trabajo corre en una
-- corrutina que se reparte en pedacitos de pocos milisegundos por cuadro.
-- toxic3000 / La Jauría. GPL-3.0.
--
--   Tareas.Lanzar(clave, fn(ceder), alTerminar(resultado | nil, error), alAvanzar?(fraccion))
--     una tarea por clave: lanzar otra con la misma clave cancela la anterior.
--     Dentro de fn se llama ceder() a menudo (nunca dentro de pcall ni de
--     funciones de comparación de table.sort: Lua 5.1 no deja ceder ahí).
--   Tareas.Esperar(listo, segundos) -> bool   1.7.0: desde fn, soltar el cuadro hasta que listo() sea
--     cierto (algo que Alfa mide aparte) o pasen esos segundos. Fuera de una tarea no espera nada.
--   Tareas.Corriendo(clave) -> bool
--   Tareas.Avance(clave, fraccion)  -- desde fn, para la barra de progreso
--   Tareas.Pedida() -> GetTime | nil   1.7.0: dentro de alTerminar, cuándo se lanzó (lo que pasó mientras
--     pensaba, el jugador lo hizo después); si de ahí se lanza otra, cuenta desde la primera.
--   Tareas.Luego(fn)                   1.7.1 (L1): desde un alTerminar, lo que sigue corre en el cuadro que viene, en su
--     propio pedazo (abrir una guía de un jalón eran ~10 ms en el banco). Fuera de un alTerminar, fn() ya.
--   Tareas.Actual() -> clave, terminando   1.7.1: la tarea que corre ahora (true: su alTerminar), para las medidas
--
-- 1.7.1 (L1): el alTerminar corre en su propio pedazo, en el cuadro siguiente al que acabó la tarea: antes iba en el
-- mismo, y el último tramo de pensar (hasta 5 ms) se sumaba con abrir la guía y pintar (lo que el juego midió: hasta
-- 33 ms seguidos). Mientras espera su cuadro la tarea sigue «corriendo» (nadie la lanza otra vez). Y las medidas
-- (N.Tarea.Medidas().quien, `tareaDe` en lo guardado) dicen la clave de la tarea, no solo «Tareas.lua:96».
--
-- 1.5.7 (H3): el cuadro de trabajo de fondo es uno para todo Alfa (N.Tarea, Alfa_Nucleo/Reloj.lua):
-- cada pedazo toma lo que queda del cuadro, hasta PRESUPUESTO ms (antes 8 ms propios que se sumaban
-- a los de la flecha, la Enciclopedia, Comercio...: abrir Rutas daba cuadros de 11 ms).

local ADDON, M = ...
local N = AlfaNucleo -- (1.7.8: N.Error; sin este local, N era un global nil en el juego)
local T = {}
M.Tareas = T

local type, pairs, next = type, pairs, next
local co_create, co_resume, co_status, co_yield, co_running = coroutine.create, coroutine.resume, coroutine.status, coroutine.yield, coroutine.running

local PRESUPUESTO = 5 -- milisegundos por cuadro, entre todas las tareas (1.5.7: 5, y lo que deje N.Tarea)
local CON_PRISA = 8   -- 1.7.2: con el jugador esperando (tocó Empezar), el cuadro de fondo entero (N.Tarea.TOPE)
local MINIMO = 0.5    -- 1.5.7 (H3): lo menos por cuadro aunque el resto de Alfa ya lo haya gastado
local PASOS_SIN_RELOJ = 150 -- sin reloj fino: cede cada tantas llamadas

local reloj = type(debugprofilestop) == "function" and debugprofilestop or nil
local tareas = {} -- clave -> { co, fin, avance }
local inicio, cuenta = 0, 0
local ultimo = 0 -- (1.7.2: cuándo cedió por última vez: lo que tardó su último trozo)
-- 1.8.2 (4): el trozo más largo de la tarea que corre (de este pedazo y, a la mitad, de los de antes) y lo que se deja
-- libre por si el que sigue sale más largo. En el juego, «hacer:armar» llegó a 10,1 ms con el tope en 8: tras trozos
-- cortos vino uno largo (y la basura que el juego recoge en medio cae en quien esté corriendo).
local mayor = 0
local MARGEN = 1 -- ms (solo con un tope de 4 ms o más: con menos, cede tras cada trozo, como siempre)
local limite = PRESUPUESTO -- (los ms de este pedazo: paso() los pone)
local marco

-- 1.5.7 (H3): el presupuesto compartido de Alfa (N.Tarea) | nil
local function tarea()
	local Nu = rawget(_G, "AlfaNucleo")
	local Tr = type(Nu) == "table" and Nu.Tarea
	return type(Tr) == "table" and type(Tr.Abrir) == "function" and Tr or nil
end

-- ceder(true) (1.7.1, L1): suelta ya, aunque quede tiempo (antes y después de un paquete, que no se puede partir)
local function ceder(ya)
	if not co_running() then return end
	if ya == true then
		cuenta = 0
		co_yield()
	elseif reloj then
		-- 1.7.2 (5): si otro trozo como el que acaba de hacer ya no cabe, se queda para el cuadro siguiente: un cuadro
		-- dura lo que su límite o lo que su trozo más largo, y no la suma (18 ms de «¿Qué quieres hacer?» en el juego).
		local t = reloj()
		local trozo = t - ultimo
		ultimo = t
		if trozo > mayor then mayor = trozo end
		-- (1.8.2, 4: el que sigue se cuenta como el más largo visto, hasta la mitad del tope, más el margen)
		local siguiente = mayor > limite / 2 and limite / 2 or mayor
		if t - inicio + siguiente + (limite >= 4 and MARGEN or 0) >= limite then
			co_yield()
			ultimo = reloj()
		end
	else
		cuenta = cuenta + 1
		if cuenta >= PASOS_SIN_RELOJ then
			cuenta = 0
			co_yield()
		end
	end
end
T.Ceder = ceder

-- 1.7.2 (3): Tareas.Prisa(bool): el jugador espera lo que se está pensando.
local conPrisa = false
function T.Prisa(si) conPrisa = si and true or false end

local pedida -- (mientras corre el final de una tarea: cuándo se lanzó)
local actual -- (la tarea que corre ahora: solo ella puede esperar)
local terminando -- (1.7.1: la tarea cuyo alTerminar, o lo que dejó para luego, corre ahora)
local luegos = {} -- (1.7.1: { fn, t } de Tareas.Luego, uno por cuadro)

-- 1.7.1 (L1): la clave de la tarea que corre ahora (y true si es su alTerminar) | nil. Para las medidas y el banco.
function T.Actual()
	local t = actual or terminando
	return t and t.clave or nil, terminando ~= nil and actual == nil
end

function T.Esperar(listo, segundos)
	if listo() then return true end
	if not actual or co_running() ~= actual.co then return false end
	local yo, hasta = actual, (GetTime and GetTime() or 0) + (segundos or 0)
	while not listo() do
		if (GetTime and GetTime() or 0) >= hasta then return false end
		yo.espera = true -- (1.9.5: su cuadro es de la que sigue)
		co_yield()
		yo.espera = nil
	end
	return true
end

-- 1.7.1 (L1): un trozo de lo que hace un alTerminar, en el cuadro siguiente. Si no corre un alTerminar (lo pidió un
-- clic), de una vez, como siempre.
function T.Luego(fn)
	if type(fn) ~= "function" then return end
	if not terminando then return fn() end
	luegos[#luegos + 1] = { fn = fn, t = terminando }
	if marco then marco:Show() end
end

-- Un pedazo del final de una tarea (su alTerminar o un Luego), medido con su nombre.
local function alFinal(t, fn, ...)
	local Tr = tarea()
	local tt = Tr and Tr.Abrir()
	local antes = terminando
	pedida, terminando = t.pedida, t
	local bien, err = pcall(fn, ...)
	pedida, terminando = nil, antes
	if not bien then N.Error(err) end
	if Tr then Tr.Cerrar(tt, t.nombreFin) end
end

-- (otra con su clave tomó el lugar de una que ya acabó: su resultado se entrega igual, como siempre, antes que nada)
local function entregar(t, ok, res)
	luegos[#luegos + 1] = { fn = function() t.fin(ok and res or nil, not ok and res or nil) end, t = t }
end

-- La tarea acabó: su alTerminar, en el cuadro que sigue (1.7.1, L1).
local function acabo(clave, t, ok, res)
	if tareas[clave] == t then
		if t.fin then t.listo = { ok = ok, res = res } -- (hasta entonces sigue «corriendo»: nadie la lanza otra vez)
		else tareas[clave] = nil end
	elseif t.fin then
		entregar(t, ok, res)
	end
	if not ok then N.Error(res) end
end

local function pedazo()
	-- 1.7.1 (L1): primero lo que quedó para este cuadro (un Luego, o el alTerminar de una que acabó), una cosa por cuadro
	local l = table.remove(luegos, 1)
	if l then return alFinal(l.t, l.fn) end
	for clave, t in pairs(tareas) do
		if t.listo then
			tareas[clave] = nil
			local r = t.listo
			return alFinal(t, t.fin, r.ok and r.res or nil, not r.ok and r.res or nil)
		end
	end
	-- 1.9.5: la que solo espera (T.Esperar) cede su cuadro a otra. Antes se lo quedaba, y «De camino», que piensa sola en
	-- cada viaje, dejaba paradas hasta 8 s las que pide el jugador («Armar un plan», «¿Qué quieres hacer?»).
	local ya
	while true do
		local clave, t
		for c, x in pairs(tareas) do if not (ya and ya[x]) then clave, t = c, x break end end
		if not t then return end
		local Tr = tarea()
		local lo = conPrisa and CON_PRISA or PRESUPUESTO
		limite = Tr and Tr.Limite and Tr.Limite(lo, MINIMO) or lo
		local tt = Tr and Tr.Abrir()
		inicio, cuenta = reloj and reloj() or 0, 0
		ultimo = inicio
		actual = t
		mayor = (t.mayor or 0) / 2 -- (1.8.2, 4: lo de pedazos de antes pesa la mitad)
		local ok, res = co_resume(t.co, ceder)
		t.mayor = mayor
		actual = nil
		if co_status(t.co) == "dead" then acabo(clave, t, ok, res) end
		if Tr then Tr.Cerrar(tt, t.nombre) end
		if not t.espera then return end -- una tarea por cuadro: el presupuesto es de todas
		ya = ya or {}
		ya[t] = true
	end
end

local function paso()
	-- En combate se espera (1.2.0): el cuadro es de la pelea. La tarea sigue
	-- donde iba al terminar.
	if InCombatLockdown and InCombatLockdown() then return end
	pedazo()
	if next(tareas) == nil and #luegos == 0 and marco then marco:Hide() end
end

function T.Pedida() return pedida end

function T.Lanzar(clave, fn, alTerminar, alAvanzar)
	if not marco then
		marco = CreateFrame("Frame")
		marco:Hide()
		marco:SetScript("OnUpdate", paso)
	end
	local nombre = "Alfa_Rutas/Tareas.lua «" .. tostring(clave) .. "»"
	local antes = tareas[clave]
	-- (1.7.1: la de antes ya acabó y esperaba su cuadro: entrega lo suyo primero, como cuando era en el mismo)
	if antes and antes.listo then entregar(antes, antes.listo.ok, antes.listo.res) end
	tareas[clave] = { co = co_create(fn), fin = alTerminar, avance = alAvanzar, pedida = pedida or (GetTime and GetTime() or nil),
		clave = clave, nombre = nombre, nombreFin = nombre .. " al terminar" }
	marco:Show()
end

function T.Corriendo(clave)
	return tareas[clave] ~= nil
end

-- ¿Queda alguna tarea en marcha (o algo de una que acabó)?
function T.Alguna()
	return next(tareas) ~= nil or #luegos > 0
end

function T.Cancelar(clave)
	tareas[clave] = nil
end

function T.Avance(clave, frac)
	local t = tareas[clave]
	if t and t.avance then
		local ok, err = pcall(t.avance, frac)
		if not ok then N.Error(err) end
	end
end
