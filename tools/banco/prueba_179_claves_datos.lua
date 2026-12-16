-- Prueba de la 1.7.9: dos preguntas distintas a los datos no comparten su lugar en la memoria.
-- AD.Fiesta(PNJ) y AD.FuentesDe(objeto) guardaban con «f:<número>»: con un PNJ de fiesta y un objeto del mismo número,
-- el objeto salía sin fuentes y «la pieza que sigue» tronaba (Floja.lua:259). Y al revés.
PRUEBA_AREA("1.7.9 claves de los datos")
PRUEBA_ENTRAR()
local AD = AlfaDatos
PASO("un PNJ de fiesta y un objeto con su mismo número", function()
  AD.Objeto(15549)
  local dos = 0
  for id = 15000, 16200 do
    local fi = AD.Fiesta(id)
    local f = AD.FuentesDe(id)
    if fi and f then
      dos = dos + 1
      REVISA(type(f.mision) == "table" and type(f.pnj) == "table", "el objeto " .. id .. " perdió sus fuentes")
      REVISA(type(AD.Fiesta(id)[1]) == "number", "el PNJ " .. id .. " perdió su fiesta")
    end
  end
  REVISA(dos > 0, "no hay ningún número que sea las dos cosas: la prueba no prueba nada")
end)
PRUEBA_FIN()
