-- banco: BANCO_FIEL=1
-- Análisis (1.7.9, 17): qué asigna memoria al entrar (como paridad_carga), por clave de los embudos.
PRUEBA_AREA("1.7.9 optimizacion, muestra")
local N = AlfaNucleo
if type(rawget(_G, "Alfa")) == "table" then Alfa.Hidden = function() return false end end
if WorldMapFrame and WorldMapFrame.Hide then WorldMapFrame:Hide() end
collectgarbage("collect")
collectgarbage("stop")
local m0 = collectgarbage("count")
FIRE_EVENT("PLAYER_LOGIN")
local B = rawget(_G, "AlfaBienvenida")
N.Datos("bienvenida").respondio = B and B.VERSION or 99
N.Datos("bienvenida").versionVista = B and B.VersionAlfa and B.VersionAlfa() or "9.9.9"
FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
if B then B.Pendiente = function() return false end end
if N.Entrando then N.Entrando = function() return false end end
local hitos = {}
for i = 1, 40 do RUN_TIMERS(5) TIEMPO_CORTO(0.3) if i % 5 == 0 then hitos[#hitos + 1] = string.format("%d:%.0f", i * 5, collectgarbage("count") - m0) end end
print("ENTRAR KB " .. table.concat(hitos, " "))
collectgarbage("restart")
for _, x in ipairs(N.Medidas.Apartado(25)) do print(string.format("APARTA %s %d", x.que, x.kb)) end
PRUEBA_FIN()
