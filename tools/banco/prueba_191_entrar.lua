-- banco: BANCO_FIEL=1
-- banco: BANCO_CUENTA_COPIA=cuenta_actual
-- Prueba de la 1.9.1 (mejoras 20 y 24): el primer cuadro al entrar no lo lleva todo.
--
-- 21/12 (1.9.0): el cuadro más largo al entrar, 118 ms: contar la memoria 24, el recuadro 20 (Rastreador.lua:4668), las barras 19
-- (Barras.lua:314), Comercio 11... Ninguno pasaba solo de 24: la pantalla de carga dura más que sus esperas y vencían juntos. Y
-- la batería de PC lenta fallaba: 113 de 110 ms (x2) y 175 de 165 (x3). Ahora, al entrar, lo que no cabe espera a su cuadro.
PRUEBA_AREA("1.9.1 entrar repartido")
BANCO_MOMENTOS = true
dofile("tools/banco/lento.lua")
dofile("tools/banco/bolsas184.lua")
BOLSAS184.Poner(3)
JUGADOR_TOXIC()
LENTO.Instalar()
LENTO.Reiniciar()
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo

PASO("entrar con tu cuenta en una PC x2: 118 ms antes, 85 como mucho ahora", function()
  local peor, q = LENTO.Peor(0)
  print(string.format("MEDIDA 20: el cuadro más largo al entrar, %.0f ms (x%g): %s", peor, LENTO.factor, q))
  REVISA(peor <= 85 * LENTO.factor / 2, string.format("entrar: un cuadro costó %.0f ms (tope %d): %s", peor, 85 * LENTO.factor / 2, q))
end)

PASO("el recuadro quedó armado y a la vista", function()
  local f = rawget(_G, "AlfaRastreador")
  REVISA(type(f) == "table" and f:IsShown() == NS_OF("Alfa_Rutas").Rastreador.DebeVerse(), "el recuadro no quedó como debía verse")
end)

-- Lo que vence a la vez tras una pantalla de carga: 12 cosas de 10 ms (reloj de mentira: exacto)
PASO("12 esperas de 10 ms que vencen juntas: en orden, todas, y ningún cuadro pasa de 25", function()
  local f = N.Base.Despues
  local orden, porCuadro, cuadro = {}, {}, 0
  local function trabajo(i) return function()
    orden[#orden + 1] = i
    porCuadro[cuadro] = (porCuadro[cuadro] or 0) + 10
    local a = LENTO.Ahora() while LENTO.Ahora() - a < 10 do end
  end end
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  CUADROS_JUEGO(1, 60)
  for i = 1, 12 do f(0.1, trabajo(i)) end
  -- (la pantalla de carga: un cuadro larguísimo en que vencen todas)
  CUADRO_JUEGO(0.5) cuadro = cuadro + 1
  for _ = 1, 40 do CUADRO_JUEGO(1 / 60) cuadro = cuadro + 1 end
  local peor = 0
  for _, ms in pairs(porCuadro) do if ms > peor then peor = ms end end
  print("MEDIDA 24: el cuadro que más esperas llevó, " .. peor .. " ms de 120; corrieron " .. #orden)
  REVISA(#orden == 12, "corrieron " .. #orden .. " de 12")
  REVISA(peor <= 20, "un cuadro llevó " .. peor .. " ms de esperas vencidas a la vez")
  for i = 1, #orden do if orden[i] ~= i then REVISA(false, "se perdió el orden: " .. table.concat(orden, " ")) break end end
end)

PASO("en pelea nada espera su turno", function()
  local icl = InCombatLockdown
  InCombatLockdown = function() return true end
  local n = 0
  for _ = 1, 5 do N.Despues(0, function() n = n + 1 local a = LENTO.Ahora() while LENTO.Ahora() - a < 10 do end end) end
  CUADRO_JUEGO(1 / 60) CUADRO_JUEGO(1 / 60)
  InCombatLockdown = icl
  REVISA(n == 5, "en pelea solo corrieron " .. n .. " de 5")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(2) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
