-- Prueba de la 1.5.0 (paridad con la 1.4.6, docs/notas-1.5.0/paridad-146.md): la basura de abrir
-- Planes (5,7 MB contra 2,3 MB en la 1.4.6) era de los índices del mundo que se arman al cargarse
-- los datos de Alfa: Peligros (élites y raros) y Servicios (entrenadores, comida, reparar) recorrían
-- los ~30 000 PNJ con AlfaDatos.Info, que guarda una tabla por cada uno aunque no sirva. Ahora miran
-- el rango y las banderas en crudo (AlfaDatos.Campos) antes de armar la ficha.
--   1. Armar cada índice asigna mucho menos (Peligros < 40 MB, Servicios < 12 MB con el juego fiel;
--      lo que queda es pasar cada punto al mapa con C_Map, que en el juego también arma vectores).
--   2. Los índices salen iguales (los mismos PNJ por zona que armando con la ficha entera).
-- Falla con HEAD: Peligros asigna ~116 MB y Servicios ~31 MB (con BANCO_FIEL).
-- banco: BANCO_FIEL=1
PRUEBA_AREA("1.5.0 índices del mundo")
PRUEBA_ENTRAR()
local Mu = NS_OF("Alfa_Mundo")
local Pe, Sv = Mu.Peligros, Mu.Servicios
local AD = rawget(_G, "AlfaDatos")
REVISA(Pe and Sv and AD and AD.Cargar and AD.Cargar(), "faltan Peligros, Servicios o AlfaDatos")
if not (Pe and Sv and AD) then PRUEBA_FIN() return end
RUN_TIMERS(5)

local function armar(m, nombre)
  if m.Olvidar then m.Olvidar() end
  collectgarbage("collect")
  collectgarbage("stop")
  local k0 = collectgarbage("count")
  local listo = false
  -- 1.5.1: con el reloj fino quieto, cada índice se arma de un tirón (su tope de 1 ms por
  -- cuadro nunca se gasta). Antes, con la máquina ocupada (los equipos corriendo a la vez),
  -- el armado tomaba más rondas de RUN_TIMERS: cada ronda corre todos los relojes del banco
  -- (~200 KB de basura ajena) y a veces no llegaba a terminar en 400. La cuenta medía la
  -- carga de la máquina, no el índice.
  CON(_G, { debugprofilestop = function() return 0 end }, function()
    m.Indexar(function() listo = true end)
    for _ = 1, 400 do
      if listo then break end
      RUN_TIMERS(1)
    end
  end)
  local kb = collectgarbage("count") - k0
  collectgarbage("restart")
  REVISA(listo, nombre .. ": no terminó de armarse")
  return kb
end

PASO("armar los índices asigna poco", function()
  local kp = armar(Pe, "Peligros")
  local ks = armar(Sv, "Servicios")
  print(("INDICES Peligros %.0f KB, Servicios %.0f KB"):format(kp, ks))
  REVISA(kp < 40 * 1024, ("Peligros asigna %.1f MB al armarse"):format(kp / 1024))
  REVISA(ks < 12 * 1024, ("Servicios asigna %.1f MB al armarse"):format(ks / 1024))
end)

PASO("los índices salen iguales con el filtro en crudo", function()
  -- con el filtro (lo de ahora) y sin él (AlfaDatos sin Campos: la ficha entera)
  local function contar(m)
    local n = 0
    for _, z in ipairs({ 1411, 1413, 1429, 1437, 1426 }) do
      local l = (m == Pe and Pe.Lista and Pe.Lista(z, 30)) or (m == Sv and Sv.De and Sv.De(z)) or {}
      n = n + #l
    end
    return n
  end
  armar(Pe, "Peligros")
  local conFiltro = contar(Pe)
  local campos = AD.Campos
  CON(AD, { Campos = CON_NADA }, function()
    armar(Pe, "Peligros")
  end)
  local sinFiltro = contar(Pe)
  REVISA(conFiltro == sinFiltro, ("Peligros: %d con el filtro, %d sin él"):format(conFiltro, sinFiltro))
  REVISA(AD.Campos == campos, "AlfaDatos.Campos no volvió")
end)

PRUEBA_FIN()
