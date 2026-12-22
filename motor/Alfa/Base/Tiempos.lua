-- Alfa - Base: lo que espera un tiempo (1.4.7). toxic3000 / La Jauría. GPL-3.0.
--
--   N.Despues(seg, fn)                fn() en `seg` segundos (C_Timer.After)
--   N.Temporizador(seg, fn) -> t      lo mismo, y t:Cancel() lo cancela (C_Timer.NewTimer)
--   B.Repetidor(seg, fn, n) -> t      cada `seg` segundos (n veces; C_Timer.NewTicker)
--   N.PorPedazos(fn)                  1.7.2 (8): fn() una vez por cuadro mientras devuelva true (un número: sigue en esos
--                                     segundos; nada: acabó). Un solo temporizador para todo el trabajo: con uno por
--                                     pedazo, los dos índices del mapa pedían 182 en los primeros 35 s. Pedirlo otra vez
--                                     mientras corre no lo duplica.
--
-- La función corre protegida (N.Protegido): un error se anota y no se repite
-- en el chat cada vez. Lo que se repite en los módulos va en el reloj de Alfa
-- (N.Cada, N.Ticker: Alfa_Nucleo/Reloj.lua), no aquí.
--
-- 1.7.1 (L2): un temporizador que tarda B.LENTO ms o más lo dice en B.AlLento (Alfa_Nucleo/Medidas.lua), como los
-- eventos: los tirones de 281 y 308 ms que midió el juego salían a nombre de «Alfa» y sin causa, y lo único de «Alfa»
-- que corría sin medirse era esto, /alfa (Comandos.lua) y los OnUpdate de la flecha.
--   B.Medido(fn, nombre, donde) -> fn   protegida y medida; `nombre` sale en el tirón; `donde`, la pila de quien lo pidió

local B = AlfaBase
local llamar = B.LlamarProtegido
local function reloj() return debugprofilestop and debugprofilestop() or 0 end -- (cada vez: el banco pone el suyo)
B.RelojMs = reloj

function B.Medido(fn, nombre, donde)
	if fn == nil then return nil end
	return function(...)
		local lento, apartar = B.AlLento, B.AlApartar
		if not (lento or apartar) then return llamar(fn, ...) end
		local t0 = reloj()
		local m0 = apartar and collectgarbage("count") or nil -- (1.7.9, 18: la memoria que aparta)
		llamar(fn, ...)
		local d = reloj() - t0
		if lento and d >= B.LENTO then llamar(lento, nombre, donde, d) end
		if m0 then
			local m1 = collectgarbage("count")
			if m1 > m0 then apartar(nombre, donde or "?", nil, m1 - m0) end
		end
	end
end
-- (quién lo pidió: solo con alguien midiendo, un renglón de la pila; se lee si tardó)
-- (integración 1.7.8: quien llama con `return N.Despues(...)` deja un «(tail call)» en su lugar; entonces se
-- lee el renglón de abajo, para que el tirón y la cuenta digan de qué archivo vino)
local function quien()
	local s = debugstack(4, 2, 0)
	if type(s) ~= "string" then return s end
	for linea in s:gmatch("[^\n]+") do
		if not linea:find("tail call", 1, true) then return linea end
	end
	return s
end
local function medido(fn) return B.Medido(fn, "temporizador", (B.AlLento or B.AlApartar) and debugstack and quien() or nil) end

---------------------------------------------------------------------------
-- 1.9.1 (20): la entrada, repartida. En el primer cuadro tras una pantalla de carga caían juntos PLAYER_LOGIN,
-- PLAYER_ENTERING_WORLD y todo lo que cada módulo dejó para «ahora mismo» o «en 1 s» (la pantalla de carga dura más que
-- eso: vencen todos a la vez): 118 ms en el juego, y ninguno pasaba solo de 24. Ahora, en los primeros ENTRADA s, un
-- temporizador que vence en un cuadro que ya gastó TOPE ms espera su turno en el que sigue. En orden: el que llegó
-- antes, antes. Nadie espera más de TARDE s. En pelea no se reparte nada.
--   B.AbrirEntrada(seg)     (Eventos.lua: con PLAYER_LOGIN y PLAYER_ENTERING_WORLD; Seguida.lua, 1 s: al entregar la
--                           misión que sigues también vence todo junto: volver a tu guía, el recuadro y el mapa)
--   B.EnEntrada() -> bool   ¿se está repartiendo?
--   B.SumarCuadro(ms)       lo que otro (los eventos) gastó en este cuadro
---------------------------------------------------------------------------
local ENTRADA, TOPE, TARDE = 8, 8, 1
local CEDE = 10 -- (cuadros que un trabajo por pedazos espera, como mucho)
local hasta, cuadro, gastado = -1, nil, 0
local cola, primero, ultimo, andando = {}, 1, 0, false
local function ahora() return GetTime and GetTime() or 0 end
-- (los eventos llegan antes que los temporizadores del mismo cuadro: lo suyo cuenta hasta que corre el primero de estos)
local deEventos = false
local function alDia(evento)
	local t = ahora()
	if t ~= cuadro then
		cuadro = t
		if not deEventos then gastado = 0 end
	end
	deEventos = evento or false
	return t
end
function B.AbrirEntrada(seg)
	local h = ahora() + (seg or ENTRADA)
	if h > hasta then hasta = h end
end
function B.EnEntrada()
	return ahora() < hasta and not (InCombatLockdown and InCombatLockdown())
end
function B.SumarCuadro(ms, evento)
	alDia(evento)
	gastado = gastado + ms
end
local function correr(fn)
	local t0 = reloj()
	fn()
	B.SumarCuadro(reloj() - t0)
end
local vaciar
vaciar = function()
	andando = false
	local tope = ultimo -- (lo que se pida mientras tanto espera al que sigue)
	local reparte = B.EnEntrada()
	while primero <= tope do
		local x = cola[primero]
		local t = alDia()
		if reparte and gastado >= TOPE and t - x.t < TARDE then break end
		cola[primero] = nil
		primero = primero + 1
		correr(x.fn)
	end
	if primero > ultimo then primero, ultimo = 1, 0 return end
	if not andando then andando = true C_Timer.After(0, vaciar) end
end
local function encolar(fn, antes)
	local x = { fn = fn, t = ahora() }
	if antes then
		primero = primero - 1
		cola[primero] = x
	else
		ultimo = ultimo + 1
		cola[ultimo] = x
	end
	if not andando then andando = true C_Timer.After(0, vaciar) end
end

-- (antes = true: si le toca esperar, va primero de la cola; lo que el jugador está esperando ver, como el rastreador)
function B.Despues(seg, fn, antes)
	local f = medido(fn)
	if f == nil then return C_Timer.After(seg, f) end
	return C_Timer.After(seg, function()
		if primero > ultimo and not B.EnEntrada() then return f() end
		alDia()
		if primero <= ultimo or gastado >= TOPE then return encolar(f, antes) end
		correr(f)
	end)
end
function B.Temporizador(seg, fn) return C_Timer.NewTimer(seg, medido(fn)) end
function B.Repetidor(seg, fn, n) return C_Timer.NewTicker(seg, medido(fn), n) end

local porPedazos = {} -- [fn] = { dentro, otra }
function B.PorPedazos(fn)
	local va = porPedazos[fn]
	if va then
		if va.dentro then va.otra = true end -- (pedido por él mismo: un pedazo más)
		return
	end
	va = {}
	porPedazos[fn] = va
	local sigue, t
	local pedazo = medido(function() sigue = fn() end)
	local cedio = 0
	t = C_Timer.NewTicker(0, function()
		-- (1.9.1, 20: al entrar, un cuadro que ya gastó lo suyo no lleva además un pedazo; como mucho CEDE cuadros)
		if cedio < CEDE and B.EnEntrada() then
			alDia()
			if gastado >= TOPE then cedio = cedio + 1 return end
		end
		cedio = 0
		local t0 = reloj()
		sigue, va.otra, va.dentro = nil, nil, true
		pedazo()
		va.dentro = nil
		B.SumarCuadro(reloj() - t0)
		if sigue == true or va.otra then return end
		t:Cancel()
		porPedazos[fn] = nil
		if type(sigue) == "number" then B.Despues(sigue, function() B.PorPedazos(fn) end) end
	end)
end

B.Publicar("Despues", "Temporizador", "PorPedazos", "AbrirEntrada")
