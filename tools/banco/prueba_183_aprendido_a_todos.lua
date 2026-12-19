-- Prueba de la 1.8.3 (frente compañía, mejora 28): lo aprendido de Forever, para todos.
--
-- El juego de Toxic aprendió 79 misiones, 75 PNJ y 26 objetos del mundo de WoW Forever (que las bases libres de
-- servidores no traen) y el botín de 189; tools/leer_juego.py se caía al compararlo con KeyError y lo nuevo no
-- llegaba al paquete de Alfa_Datos. Ahora tools/aprende.py -> tools/datos.py lo pasa, y cualquier jugador, aunque no
-- tenga manada, tiene esas misiones y esos lugares. Se revisa en el paquete que viaja:
--   A  las misiones que solo había aprendido su juego ya están en AlfaDatos (quién la da, nivel, el PNJ que la da con su lugar)
--   B  lo que ya se sabía sigue igual (una misión de las bases no cambió de dueño ni de nivel)
-- Falla con los datos de antes: esas misiones no existían en el paquete.
PRUEBA_AREA("1.8.3 lo aprendido, para todos")
BANCO_ELEGIR_GUIA = false
PRUEBA_ENTRAR()
local AD = AlfaDatos
local fmt = string.format

PASO("A: las misiones de Forever que aprendió su juego ya están en el paquete de todos", function()
  REVISA(AD and AD.Cargar and AD.Cargar() ~= false, "no cargó el paquete de datos")
  -- (misiones de Forever sin base: 88756, 93429, 93430 y 93464; sus PNJ 254770 y 254775 también)
  local nuevas = { 88756, 93429, 93430, 93464 }
  local hay = 0
  for _, q in ipairs(nuevas) do
    local m = AD.Mision(q)
    if m and m.nivel and m.nivel > 0 then hay = hay + 1
    else print(fmt("  falta la misión %d", q)) end
  end
  print(fmt("MEDIDA MISIONES DE FOREVER APRENDIDAS EN EL PAQUETE: %d de %d", hay, #nuevas))
  REVISA(hay == #nuevas, "faltan misiones aprendidas en el paquete de todos: " .. hay .. " de " .. #nuevas)
  local m = AD.Mision(93429)
  REVISA(m and m.nivel == 35, "la misión 93429 no trae su nivel: " .. tostring(m and m.nivel))
  local p = AD.Pnj and AD.Pnj(254775)
  REVISA(p ~= nil, "el PNJ 254775 (el que da la 93429) no está en el paquete")
end)

PASO("B: lo que ya se sabía no cambió", function()
  local m = AD.Mision(254)
  REVISA(m and m.nivel and m.nivel > 0, "una misión de las bases dejó de estar")
  local q = AD.Mision(1389)
  REVISA(q and q.nivel == 35, "la 1389 cambió de nivel: " .. tostring(q and q.nivel))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
