-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.4 (datos, 8): el valor de cada objeto de una zona se cuenta al armarla, por pedazos, y no de golpe al
-- ordenar la ficha de la zona (eran 17-18 ms en un cuadro). Falla con el código de antes: Z.Ordenados calculaba todo.
PRUEBA_AREA("1.8.4 botín de zona")
debugprofilestop = function() return PERFIL_RELOJ() * 1000 end
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
CUADROS_JUEGO(5, 60)
local Z = NS_OF("Alfa_Enciclopedia").BotinZona
local C = AlfaComercio
PASO("el valor de los objetos se cuenta al armar la zona, no al ordenarla", function()
  local llamadas, ultimo = 0, nil
  local Valor = C.Valor
  C.Valor = function(...) llamadas = llamadas + 1 return Valor(...) end
  local listo
  Z.Preparar(1429, function(ok) listo = ok end)
  for _ = 1, 600 do CUADRO_JUEGO(1 / 60) if listo ~= nil then break end end
  local r = Z.Listo(1429)
  local antes = llamadas
  REVISA(r and r.total > 20, "no se armó la zona de prueba: " .. tostring(r and r.total))
  if not r then C.Valor = Valor return end
  local t0 = debugprofilestop()
  local t = Z.Ordenados(r, 20)
  local ms = debugprofilestop() - t0
  C.Valor = Valor
  print(string.format("PRUEBA: %d objetos, %d cuentas al armar, %d al ordenar, ordenar tardó %.1f ms", r.total, antes, llamadas - antes, ms))
  REVISA(llamadas == antes, (llamadas - antes) .. " cuentas de valor al ordenar (debían estar ya hechas al armar)")
  REVISA(#t > 0, "no ordenó nada")
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(2) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
