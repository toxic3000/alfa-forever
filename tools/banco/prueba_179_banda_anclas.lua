-- Prueba de la 1.7.9: al cambiar el acomodo de la banda, los cuadros no se enciman.
--
-- La cabecera de grupo del juego pone el ancla nueva de cada botón sin quitar la de antes: de «5 hacia abajo» a
-- «4 a la derecha» cada cuadro se quedaba con las dos (TOP vieja y LEFT nueva). Con la cabecera simulada de
-- banda179.lua: en la cabecera de siempre y en las ocho por grupo, de ida y de vuelta, y con gente que entra.
PRUEBA_AREA("1.7.9 banda: anclas")
dofile("tools/banco/banda179.lua")
local R = B179
R.Entrar()
local N, Cu = AlfaNucleo, R.Cu
local function poner(t) for k, v in pairs(t) do N.Set("curacion", k, v) end TIEMPO(1) end
local function bien(momento, n, nx, ny)
  local v = R.Visibles()
  REVISA(#v == n, momento .. ": se ven " .. #v .. " cuadros de " .. n)
  local mal = R.Encimados()
  REVISA(not mal, momento .. ": " .. tostring(mal))
  local x, y = R.Forma()
  REVISA(x == nx and y == ny, ("%s: quedaron %d a lo ancho y %d a lo alto (debían ser %d y %d)"):format(momento, x, y, nx, ny))
end

PASO("la cabecera de siempre: de 5 hacia abajo a 4 a la derecha, y de vuelta", function()
  N.Set("curacion", "porGrupos", false)
  R.Banda(R.Gente(20))
  bien("de fábrica", 20, 4, 5)
  poner({ porColumna = 4, crecer = "derecha" })
  bien("4 a la derecha", 20, 4, 5)
  REVISA(R.Leidos()[2] == "Lobo02", "a la derecha del primero no está el segundo: " .. tostring(R.Leidos()[2]))
  poner({ porColumna = 5, crecer = "abajo" })
  bien("de vuelta a 5 hacia abajo", 20, 4, 5)
  REVISA(R.Leidos()[2] == "Lobo06", "de vuelta, a la derecha del primero no está el sexto: " .. tostring(R.Leidos()[2]))
end)

PASO("una columna por grupo: hacia abajo, a la derecha y de vuelta", function()
  N.Set("curacion", "porGrupos", true)
  TIEMPO(1)
  bien("por grupos", 20, 4, 5)
  poner({ crecer = "derecha" })
  bien("por grupos, a la derecha", 20, 5, 4)
  poner({ crecer = "abajo" })
  bien("por grupos, de vuelta", 20, 4, 5)
end)

PASO("con los 40 por rol, y alguien que se va", function()
  N.Set("curacion", "porGrupos", true)
  R.Banda(R.Gente(40))
  bien("40 por grupos", 40, 8, 5)
  Cu.Tamanos.PonerAcomodo("rol")
  TIEMPO(1)
  bien("40 por rol", 40, 4, 10)
  R.Banda(R.Gente(25))
  bien("25 por rol", 25, 4, 7)
  Cu.Tamanos.PonerAcomodo("grupos")
  TIEMPO(1)
  bien("25 por grupos", 25, 5, 5)
end)

PRUEBA_FIN()
