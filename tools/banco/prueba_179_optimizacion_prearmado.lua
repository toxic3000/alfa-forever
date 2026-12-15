-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.9 (mejora 19): preparar la ventana sin el tirón de los 21 segundos.
--
-- Dos sesiones de la 1.7.8 tuvieron 49-58 ms a los 21 s en «temporizador Alfa/Base/Pedazos.lua:108»: la página que
-- se arma de antemano (O.Prearmar, a los 20 s) con un bloque que no cedía. Medido en el banco
-- (tools/banco/analisis179_prearmado.lua, reloj de la máquina): «Cómo voy» (dia) armaba «¿Cuánto tiempo tienes?»
-- (Alfa_Inicio/Tiempo.lua, T.Armar: tus misiones listas, las de la zona y la mazmorra de tu nivel) de un jalón, y
-- la página de Bolsas su estado y sus tarjetas. Ahora hay un respiro entre parte y parte, y la mazmorra va en su
-- propio cuadro.
-- El caso «prearmado» de prueba_172_paginas: cada página prearmada, con su tope de 25 ms por cuadro.
--   El reloj de la prueba no es el de la máquina: cada marco cuesta 0,12 ms, y las partes del plan de una hora lo
--   que cuestan en el juego de Toxic (EnZona y la mazmorra, 15 ms cada una).
BANCO_PREARMAR = true
PRUEBA_AREA("1.7.9 optimizacion, prearmado")
local TOPE_MS = 25
local gasto = 0
debugprofilestop = function() return gasto end
debugstack = function(ini) return debug.traceback("", (tonumber(ini) or 1) + 1) end -- (como en el juego: la pila de verdad)
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
CUADROS_JUEGO(3, 60)
local cf = CreateFrame
CreateFrame = function(...) gasto = gasto + 0.12 return cf(...) end
local O = Alfa.Options or Alfa.UI and Alfa.UI.Options
AlfaNucleo.PonerAjuste("bienvenida.modo", "completo")
local Ini = NS_OF("Alfa_Inicio")
local TM = Ini and Ini.Tiempo

-- (el armazón primero: la primera llamada solo arma eso)
O.Prearmar(1)
CUADROS_JUEGO(1, 60)
while O.ArmandoPagina() do CUADROS_JUEGO(1 / 60, 60) end

local function prearmar(k)
  O.ultimaVista = k
  for _, x in ipairs(O._paginas()) do if x.key == k then x.views = {} end end
  local g0 = gasto
  O.Prearmar(1)
  local peor, cuadros = gasto - g0, 0
  while O.ArmandoPagina() and cuadros < 400 do
    local g1 = gasto
    CUADROS_JUEGO(1 / 60, 60)
    peor = math.max(peor, gasto - g1)
    cuadros = cuadros + 1
  end
  local armada
  for _, x in ipairs(O._paginas()) do if x.key == k then armada = x.views and next(x.views) ~= nil end end
  return peor, cuadros, armada
end

PASO("«Cómo voy» prearmada: el plan de una hora no va de un jalón", function()
  if not REVISA(TM and TM.EnZona and TM.Mazmorra, "no existe Alfa_Inicio Tiempo.EnZona / Tiempo.Mazmorra") then return end
  local ez, mz = TM.EnZona, TM.Mazmorra
  TM.EnZona = function(...) gasto = gasto + 15 return ez(...) end
  TM.Mazmorra = function(...) gasto = gasto + 15 return mz(...) end
  local peor, cuadros, armada = prearmar("dia")
  TM.EnZona, TM.Mazmorra = ez, mz
  print(("PRUEBA: «Cómo voy» prearmada: peor cuadro %.1f ms en %d cuadros"):format(peor, cuadros))
  REVISA(armada, "la página «Cómo voy» no quedó armada")
  REVISA(peor <= TOPE_MS, ("un cuadro del prearmado de «Cómo voy» hizo %.1f ms (tope %d): el tirón de los 21 s"):format(peor, TOPE_MS))
end)

PASO("cada página prearmada, sin pasar del tope en ningún cuadro", function()
  local lentas = {}
  for _, p in ipairs(O.Pages()) do
    local peor = prearmar(p.key)
    if peor > TOPE_MS then lentas[#lentas + 1] = ("%s %.1f ms"):format(p.key, peor) end
  end
  REVISA(#lentas == 0, "prearmadas de un jalón: " .. table.concat(lentas, ", "))
end)

PASO("abrir la ventana a medio prearmar la termina y se ve completa", function()
  O.ultimaVista = "dia"
  for _, x in ipairs(O._paginas()) do if x.key == "dia" then x.views = {} end end
  O.Prearmar(1)
  CUADROS_JUEGO(1 / 60, 60)
  Alfa.Fire("SHOW_OPTIONS", "dia")
  CUADROS_JUEGO(1, 60)
  REVISA(not O.ArmandoPagina(), "la página sigue a medio armar después de abrirla")
  local k = O.PestanaActual and O.PestanaActual()
  REVISA(k == "dia", "se abrió otra página: " .. tostring(k))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(2) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
