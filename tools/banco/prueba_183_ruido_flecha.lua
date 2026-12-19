-- Prueba de la 1.8.3 (22): la flecha, simple.
--
-- Datos de Toxic: 0 de 19 acciones de la flecha en 5 sesiones; su menú traía hasta 14 opciones. El clic derecho deja a la vista
-- lo que importa (siete como mucho, con «Más») y lo demás va en «Más». Lya lo dice una vez la primera vez que te lleva lejos.
PRUEBA_AREA("1.8.3 la flecha, simple")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local Ru = NS_OF("Alfa_Rutas")
local Fl = Ru and Ru.Flecha

PASO("el menú a la vista tiene siete o menos", function()
  REVISA(Fl and Fl.Vista, "el menú de la flecha no tiene una vista corta (Fl.Vista)")
  if not (Fl and Fl.Vista) then return end
  local todas, vista = Fl.Opciones(), Fl.Vista()
  local n = 0
  for _, o in ipairs(vista) do if not o.separador then n = n + 1 end end
  print("opciones: todas " .. #todas .. ", a la vista " .. n)
  REVISA(n <= 7, "a la vista hay " .. n .. " opciones (7 o menos)")
  local hay = {}
  for _, o in ipairs(vista) do hay[o.texto] = true end
  for _, o in ipairs(Fl.OpcionesMas()) do hay[o.texto] = true end
  for _, o in ipairs(todas) do
    if o.texto and not hay[o.texto] then REVISA(false, "se perdió una opción: " .. tostring(o.texto)) end
  end
end)

PASO("Lya lo dice una vez, cuando te lleva lejos", function()
  REVISA(Fl and Fl.EnsenarLejos, "no hay Fl.EnsenarLejos")
  if not (Fl and Fl.EnsenarLejos) then return end
  REVISA(Fl.EnsenarLejos(30) == false, "dijo el menú con un viaje corto")
  REVISA(Fl.EnsenarLejos(600) == true, "no lo dijo en el primer viaje lejos")
  REVISA(Fl.EnsenarLejos(600) == false, "lo dijo dos veces")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
