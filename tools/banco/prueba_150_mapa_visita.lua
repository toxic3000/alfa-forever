-- Prueba de la 1.5.0 (paridad con la 1.4.6): lo que cuesta una visita al mapa de Alfa.
-- banco: BANCO_FIEL=1
-- banco: BANCO_PARIDAD_SOLO=avisos,flecha,mapa
--
-- tools/listo.py (tools/paridad.py, el mapa) marcaba «mapa:zona:1411: más basura: 4875 KB
-- contra 2064 KB». No era el mapa: eran los tres índices de sus capas (peligros, servicios y
-- colores de misiones, Alfa_Mundo/Peligros.lua, Servicios.lua, MisionesColor.lua), que se arman
-- una vez por sesión con los datos de Alfa mientras miras las primeras zonas (la 1.4.6 los traía
-- hechos en su Codex, pagado al entrar), cada uno con sus 3 ms por cuadro aparte; y seguían
-- armándose con el mapa cerrado, detrás de lo que abrías después. Ahora comparten el cuadro de
-- Alfa (N.Tarea), 1 ms cada uno, se pausan con los dos mapas cerrados y leen en crudo lo que
-- pueden (AlfaDatos.Campos). La firma está en tools/banco/referencia/paridad_aceptada.json.
-- Se mide igual que tools/paridad.py (corre su misma escena, tools/banco/paridad.lua, con sus
-- partes avisos, flecha y mapa): la basura de abrir el mapa, de ir a Durotar (1411) y a Los
-- Baldíos (1413).
--   1. la visita entera (abrir + 1411 + 1413) cuesta lo de la 1.4.6 o menos (20 448 KB);
--   2. ir a Durotar, 5,5 MB o menos.
-- Falla con HEAD (tools/falla_antes.py): 6 203 + 4 875 + 9 101 KB... y 1411 sin firma.
PRUEBA_AREA("1.5.0 una visita al mapa de Alfa")
local TOPE_VISITA_KB = 20448 -- (la 1.4.6 en el mismo banco: 3 600 + 2 064 + 14 780 KB)
local TOPE_1411_KB = 5500

-- La escena de tools/paridad.py, tal cual; sus líneas «PARIDAD\t{...}» se leen aquí.
local acciones = {}
local imprimir = print
print = function(...)
  local s = select(1, ...)
  if type(s) == "string" and s:sub(1, 8) == "PARIDAD\t" then
    local id = s:match('"id":"([^"]+)"')
    local kb = tonumber(s:match('"kb":(%-?[%d%.]+)'))
    if id then acciones[id] = kb end
  end
  return imprimir(...)
end
local f = io.open("tools/banco/paridad.lua", "rb")
local ok, err = pcall(function() assert(loadstring(f:read("*a"), "@paridad.lua"))() end)
f:close()
print = imprimir

PASO("la escena de paridad corrió", function()
  REVISA(ok, "tools/banco/paridad.lua tronó: " .. tostring(err))
  for _, id in ipairs({ "mapa:abrir", "mapa:zona:1411", "mapa:zona:1413" }) do
    REVISA(acciones[id], "no se midió " .. id)
  end
end)

PASO("1-2. la visita al mapa a la par de la 1.4.6", function()
  local a, b, c = acciones["mapa:abrir"] or 0, acciones["mapa:zona:1411"] or 0, acciones["mapa:zona:1413"] or 0
  local total = a + b + c
  print(string.format("MEDIDA visita al mapa: abrir %.0f + Durotar %.0f + Los Baldíos %.0f = %.0f KB (tope %d; 1411 tope %d)",
    a, b, c, total, TOPE_VISITA_KB, TOPE_1411_KB))
  REVISA(total <= TOPE_VISITA_KB, string.format("la visita al mapa dejó %.0f KB (la 1.4.6: %d)", total, TOPE_VISITA_KB))
  REVISA(b <= TOPE_1411_KB, string.format("ir a Durotar dejó %.0f KB (tope %d)", b, TOPE_1411_KB))
end)

PRUEBA_FIN()
