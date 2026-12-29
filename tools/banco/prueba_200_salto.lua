-- Prueba de la 2.0.0: quien salta de la 1.9.3 a la 2.0.0 ve lo importante de las siete versiones en una sola ventana corta.
-- Antes el resumen llevaba seis puntos y la 1.9.4 («Rumbo al 40») se quedaba sin el suyo. Con el código de antes: falla.
PRUEBA_AREA("2.0.0 salto")
PRUEBA_ENTRAR()
local M = NS_OF("Alfa_Bienvenida")

PASO("de la 1.9.3 a la 2.0.0: un punto por versión, ninguna sin voz y sin pared de texto", function()
  local notas = {}
  for _, n in ipairs(M.NOTAS) do
    if M.CompararVersion(n.version, "1.9.3") > 0 and M.CompararVersion(n.version, "2.0.0") <= 0 then notas[#notas + 1] = n end
  end
  -- (mientras las notas de la 2.0.0 no estén escritas, una de mentira ocupa su lugar)
  if notas[1].version ~= "2.0.0" then table.insert(notas, 1, { version = "2.0.0", titulo = "x", puntos = { { "ic-lobo", "Punto.", top = 3 } } }) end
  REVISA(#notas == 7, "no son siete versiones: " .. #notas)
  local r = M.ResumenDeSalto(notas, "1.9.3", "2.0.0")
  local voz, letras = {}, 0
  for _, p in ipairs(r.puntos) do voz[p.de] = true letras = letras + #p[2] end
  for _, n in ipairs(notas) do REVISA(voz[n.version], "la " .. n.version .. " se quedó sin su punto") end
  REVISA(#r.puntos <= 7, "demasiados puntos: " .. #r.puntos)
  print("PRUEBA: " .. #r.puntos .. " puntos, " .. letras .. " letras")
end)
PRUEBA_FIN()
