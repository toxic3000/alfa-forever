-- banco: BANCO_FIEL=1
-- Análisis 1.5.6 (área «errores»): todos los botones de Alfa, clicados EN PLENA
-- PELEA. Corre prueba_botones.lua tal cual (abre cada página y clica cada botón,
-- dos niveles) pero con InCombatLockdown() = true desde el principio, y cuenta
-- lo que el juego habría bloqueado (BLOQUEOS_BANCO: un marco protegido tocado
-- en pelea; con BANCO_FIEL lo protegido se hereda al padre, como en el juego) y
-- los errores de Lua. Un jugador abre Alfa en medio de una pelea más de lo que
-- parece (el mapa, Hoy, la guía).
-- Solo mide: no cambia nada de Alfa.
local pelea = true
InCombatLockdown = function() return pelea end
local uac = UnitAffectingCombat
UnitAffectingCombat = function(u, ...) if u == "player" then return pelea end return uac(u, ...) end
FIRE_EVENT("PLAYER_REGEN_DISABLED")
FIRE_EVENT("PLAYER_ENTER_COMBAT")

local f = assert(io.open("tools/banco/prueba_botones.lua", "rb"))
local src = f:read("*a")
f:close()
-- (la prueba lanza PLAYER_LOGIN al empezar: la pelea ya está puesta)
local chunk = assert(loadstring(src, "@drive.lua"))
local ok, err = pcall(chunk)
if not ok then print("LA PRUEBA SE CORTÓ: " .. tostring(err):sub(1, 400)) end

local b = rawget(_G, "BLOQUEOS_BANCO") or {}
local porQue = {}
for _, q in ipairs(b) do porQue[q] = (porQue[q] or 0) + 1 end
local lista = {}
for q, n in pairs(porQue) do lista[#lista + 1] = { q, n } end
table.sort(lista, function(a, c) return a[2] > c[2] end)
print("== BLOQUEOS en pelea (lo que el juego habría bloqueado): " .. #b .. " (" .. #lista .. " distintos)")
for i, x in ipairs(lista) do if i > 30 then break end print(("   %4dx %s"):format(x[2], x[1]:sub(1, 200))) end
pelea = false
FIRE_EVENT("PLAYER_REGEN_ENABLED")
RUN_TIMERS(5)
print("== errores de Lua en toda la corrida: " .. #ERRORS)
