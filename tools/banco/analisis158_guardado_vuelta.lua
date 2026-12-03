-- Análisis 1.5.8 (guardado): prueba_157_mazmorras.lua y al final el guardián de las variables guardadas.
-- banco: BANCO_SECRETOS=azar
local function correr__(ruta)
	local f = assert(io.open(ruta, "rb")) local src = f:read("*a") f:close()
	local fn = assert(loadstring(src, "@" .. ruta:match("[^/]+$")))
	local ok, e = pcall(fn)
	if not ok then print("ERROR de la escena base: " .. tostring(e)) end
end
correr__("tools/banco/prueba_157_mazmorras.lua")
if not GUARDIAN_YA then FIRE_EVENT("PLAYER_LEAVING_WORLD") FIRE_EVENT("PLAYER_LOGOUT") end
correr__("tools/banco/analisis158_guardado_guardian.lua")
