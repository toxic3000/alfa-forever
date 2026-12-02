-- Análisis 1.5.6 (economía y mundo): cuánto tarda abrir las ventanas de Comercio y Bolsas
-- desde la ventana de Alfa (oficios, la página, «Buscar en todos», el oro). Solo mide.
--   ALFA_DIST=dist156-economia-mundo BANCO_FIEL=1 python -I tools/escena.py analisis156_economia-mundo_comercio_ventanas.lua
PRUEBA_AREA("análisis 1.5.6 ventanas de comercio")
local clock = os.clock
PRUEBA_ENTRAR()
TIEMPO(2)
local Co = NS_OF("Alfa_Comercio")
local function medir(nombre, fn)
  collectgarbage("collect")
  collectgarbage("stop")
  local m0, t0 = collectgarbage("count"), clock()
  local ok, e = pcall(fn)
  RUN_TIMERS(1)
  local ms, kb = (clock() - t0) * 1000, collectgarbage("count") - m0
  collectgarbage("restart")
  print(("%-44s %7.1f ms %7.0f KB %s"):format(nombre, ms, kb, ok and "" or ("ERROR " .. tostring(e))))
end
local VO = Co.VentanaOficios
for _, linea in ipairs({ 197, 164, 186, 185 }) do
  medir("ventana de oficios " .. linea .. " (1.a)", function() VO.Abrir(linea) end)
  medir("ventana de oficios " .. linea .. " (otra vez)", function() VO.Abrir(linea) end)
end
local v = VO.Ventana()
if v then v:Hide() end
local AR = rawget(_G, "AlfaRuta")
if AR and AR.GuiaOficio then
  medir("guía de oficio de Rutas: Sastrería", function() AR.GuiaOficio(197) end)
  medir("guía de oficio de Rutas: Sastrería (otra vez)", function() AR.GuiaOficio(197) end)
end
medir("/alfa comercio (la página)", function() SlashCmdList.ALFA("comercio") end)
medir("/alfa bolsas (la página)", function() SlashCmdList.ALFA("bolsas") end)
print("errores: " .. #ERRORS)
for i = 1, math.min(4, #ERRORS) do print("  " .. tostring(ERRORS[i]):sub(1, 300)) end
PRUEBA_FIN()
