-- Análisis 1.5.6 (rendimiento): los índices al revés de los datos de Alfa (quién da y quién recibe
-- cada misión) pedidos de una vez. Al entrar, la guía carga Alfa_Datos SIN armarlos (~30 MB que nadie
-- pidió); el primero que llama AD.Pnj / AD.ObjetoMundo / AD.DaMisiones (Rutas: Indice.lua, Nivel.lua,
-- Plan.lua, CercaMisiones) los arma ENTEROS en ese cuadro (DatosPropios.lua, indices()).
-- Aquí: cuánto tarda ese cuadro y cuánta basura deja, y lo mismo en lotes (AD.PrepararIndices).
-- banco: BANCO_FIEL=1
local clock = PERFIL_RELOJ or os.clock
if WorldMapFrame and WorldMapFrame.Hide then WorldMapFrame:Hide() end
PRUEBA_ENTRAR()
for _ = 1, 10 do RUN_TIMERS(5) TIEMPO_CORTO(0.3) end
local AD = rawget(_G, "AlfaDatos")
print("datos cargados: " .. tostring(AD and AD.Listo and AD.Listo()) .. " · índices armados: " .. tostring(AD and AD.IndicesListos and AD.IndicesListos()))
if AD and AD.Cargar then AD.Cargar() end
if AD and AD.IndicesListos and not AD.IndicesListos() then
  local id
  AD.Cada("pnj", function(x) if #(AD.Mundo(x) or {}) > 0 then id = x return true end end)
  collectgarbage("collect") collectgarbage("stop")
  local m0, t0 = collectgarbage("count"), clock()
  AD.Pnj(id)
  local ms, kb = (clock() - t0) * 1000, collectgarbage("count") - m0
  collectgarbage("restart") collectgarbage("collect")
  print(string.format("INDICES de una vez (AD.Pnj(%s) en frío): %.1f ms en UN cuadro, %.0f KB asignados", tostring(id), ms, kb))
else
  print("INDICES: ya estaban armados (alguien los pidió al entrar)")
end
print(string.format("MEMORIA viva con los índices: %.1f MB", collectgarbage("count") / 1024))
print("errors: " .. #ERRORS)
