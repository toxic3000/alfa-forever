-- Prueba de la 1.8.9 (paginas): Talentos con menos botones.
--
-- Datos de su juego (leer_juego.py, 19/12): Talentos tenía 10 botones que nunca tocó. Menos es más:
--   T1 los 4 avisos van plegados bajo un renglón con «Más» (el buscador los despliega);
--   T2 «Abrir la ventana de talentos» no sale dos veces;
--   T3 el plan muestra 4 talentos, no 6 (con «Ver todo el plan»);
--   T4 la tarjeta «Ayudas de combate» se fue (es la página Combate, ya en el menú).
-- KPI: botones a la vista de 26 a 19 o menos.
PRUEBA_AREA("1.8.9 talentos")
PRUEBA_ENTRAR()
dofile("tools/banco/paginas189.lua")
local A, N = Alfa, AlfaNucleo
local O = N.Ventana

local function contiene(lista, txt)
  for _, x in ipairs(lista) do if tostring(x):find(txt, 1, true) then return true end end
  return false
end
local function cuenta(lista, txt)
  local n = 0
  for _, x in ipairs(lista) do if tostring(x):find(txt, 1, true) then n = n + 1 end end
  return n
end

PASO("los botones a la vista bajan", function()
  local v = P189.Abrir("builds")
  REVISA(v, "no abrió Talentos")
  local e = P189.Etiquetas(v)
  print("botones a la vista: " .. #e)
  REVISA(#e <= 19, "Talentos tiene " .. #e .. " botones a la vista (19 o menos)")
end)

PASO("T1: los avisos van plegados bajo «Más»", function()
  local v = N.Ventana.view
  local f = P189.Filas(v)
  REVISA(not contiene(f, "Avisarme del talento que toca"), "«Avisarme del talento…» se ve sin pedirlo")
  REVISA(not contiene(f, "Avisar rangos viejos"), "«Avisar rangos viejos…» se ve sin pedirlo")
  REVISA(contiene(f, "Avisos de talentos y entrenador"), "falta el renglón «Avisos de talentos y entrenador»")
end)

PASO("T1: el buscador despliega lo plegado", function()
  local ok = O.IrAlAjuste({ label = "Avisarme del talento que toca" }, "builds", "")
  RUN_TIMERS(2)
  REVISA(ok, "O.IrAlAjuste no encontró «Avisarme del talento que toca»")
  local f = P189.Filas(O.Vista())
  REVISA(contiene(f, "Avisarme del talento que toca"), "con «Ver» del buscador, el aviso sigue plegado")
  REVISA(contiene(f, "Avisar rangos viejos"), "no se desplegaron los otros avisos")
end)

PASO("T2: «Abrir la ventana de talentos» una sola vez", function()
  N.Abrir("builds")
  TIEMPO(3)
  local e = P189.Etiquetas(N.Ventana.view)
  REVISA(cuenta(e, "Abrir la ventana de talentos") <= 1, "«Abrir la ventana de talentos» sale " .. cuenta(e, "Abrir la ventana de talentos") .. " veces")
end)

PASO("T3: el plan muestra 4 talentos", function()
  local e = P189.Etiquetas(N.Ventana.view)
  local n = 0
  for _, x in ipairs(e) do if tostring(x):match("^Nv ") then n = n + 1 end end
  print("renglones del plan a la vista: " .. n)
  REVISA(n <= 4, "el plan muestra " .. n .. " renglones (4 o menos)")
end)

PASO("T4: sin la tarjeta «Ayudas de combate»", function()
  local e = P189.Etiquetas(N.Ventana.view)
  REVISA(not contiene(e, "Ayudas de combate"), "la tarjeta «Ayudas de combate» sigue en Talentos")
  REVISA(N.ModuloPorId and N.ModuloPorId("combate"), "la página Combate no está en el menú")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
