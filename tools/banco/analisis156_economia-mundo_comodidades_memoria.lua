-- Análisis 1.5.6 (economía y mundo): memoria viva tras entrar (para comparar con y sin un módulo).
-- La corre un guion con distintas listas de módulos (prueba.correr(..., modulos=...)).
FIRE_EVENT("PLAYER_LOGIN")
do
  local N, B = AlfaNucleo, AlfaBienvenida
  N.Datos("bienvenida").respondio = B and B.VERSION or 99
  N.Datos("bienvenida").versionVista = B and B.VersionAlfa and B.VersionAlfa() or "9.9.9"
end
FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
for _ = 1, 20 do RUN_TIMERS(5) end
collectgarbage("collect") collectgarbage("collect")
print(string.format("MEDIDA memoria viva tras entrar: %.0f KB", collectgarbage("count")))
