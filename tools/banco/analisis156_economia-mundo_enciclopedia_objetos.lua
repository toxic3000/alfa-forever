-- Análisis 1.5.6 (economia-mundo): lo que cuesta cargar Alfa_Datos_Objetos (para el globo «de dónde
-- sale» sin abrir la Enciclopedia). Solo mide.
--   ALFA_DIST=dist156-economia-mundo BANCO_FIEL=1 python -I tools/escena.py analisis156_economia-mundo_enciclopedia_objetos.lua
PRUEBA_AREA("analisis 1.5.6 objetos")
PRUEBA_ENTRAR()
local clock = PERFIL_RELOJ or os.clock
local E = NS_OF("Alfa_Enciclopedia")
PASO("cargar el catálogo de objetos y el primer globo", function()
  RUN_TIMERS(20)
  collectgarbage("collect") collectgarbage("collect")
  local m0, t0 = collectgarbage("count"), clock()
  local ok = AlfaDatos.CargarObjetos()
  local t1 = clock()
  collectgarbage("collect") collectgarbage("collect")
  local m1 = collectgarbage("count")
  local n = #E.GloboOrigen.LineasObjeto(2589)
  local t2 = clock()
  local suma, veces = 0, 0
  for _, id in ipairs({ 2589, 2770, 765, 2447, 4306, 2318, 2592, 4338, 2836, 2771 }) do
    local a = clock() E.GloboOrigen.LineasObjeto(id) suma = suma + (clock() - a) veces = veces + 1
  end
  print(string.format("OBJETOS: cargar %s en %.1f ms, +%.0f KB vivos; primer globo %.1f ms (%d líneas); luego %.2f ms por globo",
    tostring(ok), (t1 - t0) * 1000, m1 - m0, (t2 - t1) * 1000, n, suma / veces * 1000))
end)
PRUEBA_FIN()
