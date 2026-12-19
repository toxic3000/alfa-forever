-- banco: BANCO_FIEL=1
-- Pruebas de la 1.7.2 (5): el trabajo de fondo de las rutas no suma su último trozo al cuadro.
--   1. Trozos de 3 ms con 5 de límite: un cuadro dura uno, no dos (antes 6). Los chicos siguen llenando el suyo.
--   2. Un trozo más largo que el límite va solo en su cuadro, y la tarea acaba igual.
--   3. «¿Qué quieres hacer?»: la lista de lugares de caza y la de instructores ceden mientras se leen.
PRUEBA_AREA("1.7.2 trozos del fondo")
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
RELOJ_FIEL()
CUADROS_JUEGO(3, 60)
-- El reloj fino avanza cuando la prueba dice. (Tareas.lua guarda el suyo al cargar: se le cambia ahí.)
local reloj = 0
local Ru = NS_OF("Alfa_Rutas")
local Ta = Ru.Tareas
local fmt = string.format
local puesto = false
for i = 1, 20 do
  local nombre = debug.getupvalue(Ta.Ceder, i)
  if nombre == "reloj" then debug.setupvalue(Ta.Ceder, i, function() return reloj end) puesto = true break end
end
debugprofilestop = function() return reloj end
REVISA(puesto, "no se pudo poner el reloj de la prueba")
local function correr(trozos)
  local cuadros, hecho, peor = {}, false, 0
  local a, n = 0, 0
  Ta.Lanzar("banco:trozos", function(ceder)
    for _, ms in ipairs(trozos) do reloj = reloj + ms n = n + 1 ceder() end
    return true
  end, function(r) hecho = r == true end)
  for _ = 1, 400 do
    local antes = reloj
    CUADROS_JUEGO(1 / 60, 60)
    local d = reloj - antes
    if d > 0 then cuadros[#cuadros + 1] = d peor = math.max(peor, d) end
    if hecho then break end
  end
  return cuadros, peor, hecho, n
end
local function repetir(ms, n) local l = {} for i = 1, n do l[i] = ms end return l end

PASO("trozos que no caben dos veces: uno por cuadro", function()
  local c, peor, hecho, n = correr(repetir(3, 12))
  REVISA(hecho and n == 12, "la tarea no acabó")
  REVISA(peor <= 5, fmt("con trozos de 3 ms, un cuadro llegó a %s ms", tostring(peor)))
end)
PASO("trozos chicos: el cuadro se llena", function()
  local c, peor, hecho = correr(repetir(0.5, 100))
  REVISA(hecho, "la tarea no acabó")
  -- 1.8.2 (4): a propósito, el cuadro deja 1 ms libre y lo que mide el trozo más largo visto (Tareas.lua, MARGEN): con
  -- trozos de 0,5 ms llena unos 3,5 de 5, no 5 (antes 12 cuadros; ahora hasta 16), y a cambio ningún cuadro pasa del tope.
  REVISA(peor <= 5 and #c <= 16, fmt("trozos de 0,5 ms: %d cuadros, el más largo %s ms", #c, tostring(peor)))
end)
PASO("un trozo más largo que el límite va solo", function()
  local c, peor, hecho, n = correr({ 1, 1, 9, 1, 1, 9, 9, 1 })
  REVISA(hecho and n == 8, "la tarea no acabó")
  REVISA(peor <= 11, fmt("el trozo de 9 ms se juntó con otro: %s ms", tostring(peor)))
end)
PASO("los lugares de caza y los instructores ceden al leerse", function()
  AlfaDatos.Cargar()
  local n = 0
  Ru.Oro.Lista(function() n = n + 1 end)
  REVISA(n >= 8, "la lista de lugares de caza se leyó de un tirón: " .. n .. " ceden")
end)
PRUEBA_FIN()
