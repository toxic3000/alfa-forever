-- Análisis 1.5.6 (economia-mundo, mapa): un clic en «Modo limpio» (o /alfa limpio) anota cada
-- capa del mapa en «Lo más usado» (Alfa_Bienvenida/Usados.lua), como si las hubieras tocado una
-- por una. En el WTF de Toxic: ~25 capas con n = 3 y el mismo segundo. Solo mide (no falla).
--   ALFA_DIST=dist156-economia-mundo python -I tools/escena.py analisis156_economia-mundo_mapa_usados.lua
PRUEBA_AREA("analisis 1.5.6 usados")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local B = NS_OF("Alfa_Bienvenida")
local Us = B.Usados
Us.Olvidar()
PASO("modo limpio tres veces, con /alfa limpio", function()
  for _ = 1, 3 do SlashCmdList.ALFA("limpio") RUN_TIMERS(2) end
  local u = N.Datos("bienvenida").usados or {}
  local n = 0
  for k, x in pairs(u) do n = n + 1 end
  print("ANOTADOS en Lo más usado: " .. n .. " claves tras 3 clics en una sola cosa")
  for _, x in ipairs(Us.Lista(5)) do print(string.format("   TARJETA %-28s n=%d (%s)", x.clave, x.n, tostring(x.c and x.c.label))) end
end)
PRUEBA_FIN()
