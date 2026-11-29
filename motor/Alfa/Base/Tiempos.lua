-- Alfa - Base: lo que espera un tiempo (1.4.7). toxic3000 / La Jauría. GPL-3.0.
--
--   N.Despues(seg, fn)                fn() en `seg` segundos (C_Timer.After)
--   N.Temporizador(seg, fn) -> t      lo mismo, y t:Cancel() lo cancela (C_Timer.NewTimer)
--   B.Repetidor(seg, fn, n) -> t      cada `seg` segundos (n veces; C_Timer.NewTicker)
--
-- La función corre protegida (N.Protegido): un error se anota y no se repite
-- en el chat cada vez. Lo que se repite en los módulos va en el reloj de Alfa
-- (N.Cada, N.Ticker: Alfa_Nucleo/Reloj.lua), no aquí.

local B = AlfaBase
local protegido = B.Protegido

function B.Despues(seg, fn) return C_Timer.After(seg, protegido(fn)) end
function B.Temporizador(seg, fn) return C_Timer.NewTimer(seg, protegido(fn)) end
function B.Repetidor(seg, fn, n) return C_Timer.NewTicker(seg, protegido(fn), n) end

B.Publicar("Despues", "Temporizador")
