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
local reloj = type(debugprofilestop) == "function" and debugprofilestop or function() return 0 end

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

function B.Despues(seg, fn) return C_Timer.After(seg, medido(fn)) end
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
	t = C_Timer.NewTicker(0, function()
		sigue, va.otra, va.dentro = nil, nil, true
		pedazo()
		va.dentro = nil
		if sigue == true or va.otra then return end
		t:Cancel()
		porPedazos[fn] = nil
		if type(sigue) == "number" then B.Despues(sigue, function() B.PorPedazos(fn) end) end
	end)
end

B.Publicar("Despues", "Temporizador", "PorPedazos")
