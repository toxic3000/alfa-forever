-- Prueba de la 1.7.8: la memoria del núcleo, con tope.
--
-- En el juego de Toxic (13/12) el núcleo pasó de 10,1 a 19,4 MB en 6 h 15 min. La cola de nombres de
-- PNJ (DatosPropios.lua) guardaba toda la sesión el nombre de cada criatura que pasaba por el ratón, y
-- los intentos de las que el juego no contestaba (intentosPnj nunca se limpiaba). Ahora: como mucho
-- AlfaDatos.PNJ_TOPE nombres y agotados (se va el más viejo), y los intentos solo de los que esperan.
-- Aquí: una sesión larga en pocos segundos, pidiendo 5000 PNJ distintos (la mitad sin nombre).
PRUEBA_AREA("1.7.8 memoria del núcleo")
PRUEBA_ENTRAR()
local AD = rawget(_G, "AlfaDatos")

PASO("5000 PNJ distintos: las tablas no pasan del tope", function()
  if not REVISA(type(AD) == "table" and type(AD.PedirNombre) == "function", "no existe AlfaDatos.PedirNombre") then return end
  local T = rawget(_G, "C_TooltipInfo")
  C_TooltipInfo = { GetHyperlink = function(enlace)
    local id = tonumber(tostring(enlace):match("%-(%d+)%-0000000000$"))
    if id and id % 2 == 0 then return { lines = { { leftText = "Criatura de prueba " .. id } } } end
    return nil
  end }
  local porSeg = AD.PNJ_POR_SEGUNDO
  AD.PNJ_POR_SEGUNDO = 2000 -- (la sesión larga en pocas vueltas)
  -- (primero unos pocos: lo que se carga una sola vez, como lo aprendido, no cuenta)
  for i = 1, 50 do AD.PedirNombre("pnj", 490000 + i) end
  for _ = 1, 5 do RUN_TIMERS(1) end
  collectgarbage("collect")
  local kb0 = collectgarbage("count")
  for i = 1, 5000 do AD.PedirNombre("pnj", 500000 + i) end
  for _ = 1, 8 do RUN_TIMERS(1) end
  AD.PNJ_POR_SEGUNDO = porSeg
  C_TooltipInfo = T
  collectgarbage("collect")
  local crece = collectgarbage("count") - kb0
  print(("PRUEBA: tras 5000 PNJ el banco creció %.0f KB (todo Alfa)"):format(crece))
  if not REVISA(type(AD.MemoriaPnj) == "function", "no existe AlfaDatos.MemoriaPnj (no se puede medir la cola)") then return end
  local m = AD.MemoriaPnj()
  print(("PRUEBA: nombres %d, intentos %d, agotados %d, cola %d (tope %s)"):format(m.nombres, m.intentos, m.agotados, m.cola, tostring(AD.PNJ_TOPE)))
  REVISA(m.cola == 0, "la cola no terminó: " .. m.cola)
  REVISA(m.nombres <= AD.PNJ_TOPE, "nombres de PNJ guardados: " .. m.nombres .. " (tope " .. AD.PNJ_TOPE .. ")")
  REVISA(m.agotados <= AD.PNJ_TOPE, "PNJ agotados guardados: " .. m.agotados .. " (tope " .. AD.PNJ_TOPE .. ")")
  REVISA(m.intentos == 0, "quedan " .. m.intentos .. " intentos de PNJ que ya no esperan")
  -- (lo que crece aparte es de otros: Enciclopedia/Base.lua copia cada nombre en M.nombresPnj, sin tope)
end)

PASO("uno que salió del tope se puede volver a pedir", function()
  local T = rawget(_G, "C_TooltipInfo")
  C_TooltipInfo = { GetHyperlink = function() return { lines = { { leftText = "Vuelve" } } } end }
  local oido
  AD.AlNombre(function(_, id, nombre) if id == 500001 then oido = nombre end end)
  AD.PedirNombre("pnj", 500001) -- (el primero que se agotó: ya salió del tope)
  for _ = 1, 3 do RUN_TIMERS(1) end
  C_TooltipInfo = T
  REVISA(oido == "Vuelve", "un PNJ viejo, fuera del tope, ya no se pudo volver a pedir")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
