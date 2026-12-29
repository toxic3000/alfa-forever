-- banco: BANCO_FIEL=1
-- Prueba de la 2.0.0 (punto 8): abrir una guía no repasa las misiones del mapa en ese mismo cuadro.
--
-- Cada aviso de la guía (cambió, cambió el paso) volvía a pasar todas las misiones disponibles de tu zona: dos veces
-- seguidas en el cuadro que la abre, unos 7 ms en una PC lenta. Ahora va una sola vez, un momento después. Falla con la 1.9.9.
PRUEBA_AREA("2.0.0 abrir una guía")
ENTRAR_FIEL({ asentado = true })
RELOJ_FIEL()
local N = AlfaNucleo
local Mc2 = NS_OF("Alfa_Mundo").MisionesColor

PASO("los avisos de la guía piden el mapa una vez, y no en su cuadro", function()
  if not REVISA(Mc2 and Mc2.Lista, "no hay misiones por color") then return end
  CUADROS_JUEGO(3, 60)
  local n, por = 0, {}
  local listo, lista = Mc2.Listo, Mc2.Lista
  Mc2.Listo = function() return true end
  Mc2.Lista = function(zona) n = n + 1 por[zona] = (por[zona] or 0) + 1 return {} end
  N.Emitir("ALFA_GUIA_PASO", 1, nil)
  N.Emitir("ALFA_GUIA", nil)
  local enElCuadro = n
  CUADROS_JUEGO(1, 60)
  Mc2.Listo, Mc2.Lista = listo, lista
  local peor = 0
  for _, v in pairs(por) do if v > peor then peor = v end end
  print(("MEDIDA guía: %d repasos en su cuadro y %d por zona en total"):format(enElCuadro, peor))
  REVISA(enElCuadro == 0, "el cuadro que abre la guía repasó " .. enElCuadro .. " veces las misiones de la zona")
  REVISA(peor == 1, "se repasó " .. peor .. " veces cada zona")
end)

PRUEBA_FIN()
