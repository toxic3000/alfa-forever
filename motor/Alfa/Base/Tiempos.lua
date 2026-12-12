-- Alfa - Base: lo que espera un tiempo (1.4.7). toxic3000 / La Jauría. GPL-3.0.
--
--   N.Despues(seg, fn)                fn() en `seg` segundos (C_Timer.After)
--   N.Temporizador(seg, fn) -> t      lo mismo, y t:Cancel() lo cancela (C_Timer.NewTimer)
--   B.Repetidor(seg, fn, n) -> t      cada `seg` segundos (n veces; C_Timer.NewTicker)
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
		local lento = B.AlLento
		if not lento then return llamar(fn, ...) end
		local t0 = reloj()
		llamar(fn, ...)
		local d = reloj() - t0
		if d >= B.LENTO then llamar(lento, nombre, donde, d) end
	end
end
-- (quién lo pidió: solo con alguien midiendo, un renglón de la pila; se lee si tardó)
local function medido(fn) return B.Medido(fn, "temporizador", B.AlLento and debugstack and debugstack(3, 1, 0) or nil) end

function B.Despues(seg, fn) return C_Timer.After(seg, medido(fn)) end
function B.Temporizador(seg, fn) return C_Timer.NewTimer(seg, medido(fn)) end
function B.Repetidor(seg, fn, n) return C_Timer.NewTicker(seg, medido(fn), n) end

B.Publicar("Despues", "Temporizador")
