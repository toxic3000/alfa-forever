-- Análisis 1.5.6 (economia-mundo, Enciclopedia): «de dónde sale» en el globo de un objeto
-- (GloboOrigen.lua, lookup.tooltip, de fábrica sí) solo aparece después de abrir la Enciclopedia
-- en esta sesión (necesita Alfa_Datos_Objetos, que solo carga la ventana). Solo mide.
--   ALFA_DIST=dist156-economia-mundo BANCO_FIEL=1 python -I tools/escena.py analisis156_economia-mundo_enciclopedia_globo.lua
PRUEBA_AREA("analisis 1.5.6 globo")
PRUEBA_ENTRAR()
local E = NS_OF("Alfa_Enciclopedia")
local Go = E.GloboOrigen
local IDS = { 2589, 2770, 765, 2447, 4306 }
local function contar()
  local l = {}
  for _, id in ipairs(IDS) do l[#l + 1] = id .. ":" .. #Go.LineasObjeto(id) end
  return table.concat(l, " ")
end
PASO("antes y después de abrir la Enciclopedia", function()
  RUN_TIMERS(20)
  print("GLOBO antes de abrirla (líneas por objeto): " .. contar() .. "  ajuste lookup.tooltip=" .. tostring(AlfaNucleo.Ajuste("lookup.tooltip")))
  print("   Alfa_Datos_Objetos cargado: " .. tostring(select(2, IsAddOnLoaded and IsAddOnLoaded("Alfa_Datos_Objetos")) or (C_AddOns and C_AddOns.IsAddOnLoaded("Alfa_Datos_Objetos"))))
  SlashCmdList.ALFA("enciclopedia")
  for _ = 1, 400 do RUN_TIMERS(1) end
  AlfaEnciclopedia.Cerrar()
  print("GLOBO después de abrirla y cerrarla: " .. contar())
end)
PRUEBA_FIN()
