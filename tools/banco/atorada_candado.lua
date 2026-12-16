-- Una escena que nunca termina, a propósito (tools/prueba_candado.py).
local function vueltaSinFin() local n = 0 while true do n = n + 1 end end
coroutine.wrap(function() end)()
vueltaSinFin()
