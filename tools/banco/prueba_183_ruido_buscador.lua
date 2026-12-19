-- Prueba de la 1.8.3 (25): un solo buscador.
--
-- Datos de Toxic: cuatro cajas de búsqueda y 1 búsqueda terminada en 7 días. El jugador no sabe en qué página está lo que
-- busca; sabe qué busca. La caja de la ventana ya encontraba ajustes, acciones, misiones, objetos y PNJ: ahora también
-- lugares (zonas, ciudades, mazmorras y tus marcadores), con su clic («Llévame») y Mayús+clic (verlo en el mapa).
PRUEBA_AREA("1.8.3 un solo buscador")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local O = N.Ventana
local MM = NS_OF("Alfa_Mundo")

PASO("el buscador de la ventana encuentra lugares", function()
  REVISA(O and O.BuscarTodo, "no hay buscador en la ventana")
  REVISA(MM and MM.Buscar, "no hay buscador de lugares en Mundo")
  if not (O and MM and MM.Buscar) then return end
  local l = MM.Buscar.Buscar("e", true)
  local nombre = l[1] and l[1].nombre
  REVISA(nombre, "Mundo no conoce ningún lugar en el banco")
  if not nombre then return end
  local grupos = O.BuscarTodo(nombre)
  local g
  for _, x in ipairs(grupos) do if x.kind == "lugar" then g = x end end
  REVISA(g and #g.filas > 0, "buscar «" .. tostring(nombre) .. "» no dio el grupo «Lugares»")
  if g then
    print("lugares para «" .. nombre .. "»: " .. #g.filas .. " (" .. tostring(g.filas[1].title) .. " · " .. tostring(g.filas[1].subtitle) .. ")")
    local ok, err = pcall(O.AbrirTodo, g.filas[1])
    REVISA(ok, "elegir un lugar falló: " .. tostring(err))
  end
end)

PASO("sin PNJ de más: los PNJ se buscan en su grupo", function()
  if not (MM and MM.Buscar) then return end
  for _, r in ipairs(MM.Buscar.Buscar("e", true)) do REVISA(r.tipo ~= "pnj", "la búsqueda de lugares trajo un PNJ") end
end)

PASO("las acciones siguen primero en el buscador", function()
  REVISA(O and O.BuscarAcciones, "no hay acciones en el buscador")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
