-- Análisis 1.5.8 (guardado): cuánto tarda Alfa al SALIR (PLAYER_LOGOUT) con datos de verdad.
-- Se corre con BANCO_GUARDADAS = una copia local de las variables guardadas de una
-- cuenta real (nunca va al repositorio). Mide la entrada, cada PLAYER_LOGOUT y lo
-- que hace Respaldos al salir (copiar lo valioso), y deja el guardián al final.
local N = AlfaNucleo
local reloj = os.clock
local t0 = reloj()
PRUEBA_ENTRAR()
RUN_TIMERS(5)
print(("SALIDA: entrar y 5 vueltas del reloj: %.0f ms"):format((reloj() - t0) * 1000))

local function contar(v, visto)
	if type(v) ~= "table" or visto[v] then return 0 end
	visto[v] = true
	local n = 0
	for _, x in pairs(v) do n = n + 1 + contar(x, visto) end
	return n
end
for _, n in ipairs({ "AlfaDB", "AlfaCharDB", "AlfaNucleoDB", "AlfaNucleoCharDB", "AlfaRespaldosDB" }) do
	print(("SALIDA: %s tiene %d valores"):format(n, contar(rawget(_G, n), {})))
end

for vez = 1, 3 do
	if vez == 3 and N.RespaldoDeDatos and N.RespaldoDeDatos() then N.RespaldoDeDatos().firma = -1 end -- (que copie otra vez)
	local a = reloj()
	FIRE_EVENT("PLAYER_LEAVING_WORLD")
	local b = reloj()
	FIRE_EVENT("PLAYER_LOGOUT")
	local c = reloj()
	print(("SALIDA: vez %d: PLAYER_LEAVING_WORLD %.0f ms, PLAYER_LOGOUT %.0f ms%s"):format(vez, (b - a) * 1000, (c - b) * 1000,
		vez == 3 and " (con la copia de lo valioso forzada)" or ""))
end
if N.RespaldarDatos then
	local a = reloj()
	local ok, por = N.RespaldarDatos(true)
	print(("SALIDA: N.RespaldarDatos(true) sola: %.0f ms (%s %s)"):format((reloj() - a) * 1000, tostring(ok), tostring(por)))
end
print("errors al salir: " .. #ERRORS)
local f = assert(io.open("tools/banco/analisis158_guardado_guardian.lua", "rb")) local src = f:read("*a") f:close()
assert(loadstring(src, "@analisis158_guardado_guardian.lua"))()
