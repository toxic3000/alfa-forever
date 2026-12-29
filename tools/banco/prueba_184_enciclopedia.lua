-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.4 (datos, mejoras 2 y 3): las filas de la Enciclopedia no arman todo de un jalón.
--
-- El juego de Toxic midió cuadros de 30-43 ms en Alfa_Enciclopedia/Ventana.lua:1312 y :1318 (17/12) al cambiar de tipo o
-- al terminar una búsqueda: pintar las filas a la vista.
--   2. En «Objetos», cada fila pedía sus etiquetas de «cómo se consigue» con `EtiquetasSiSe(id) or Etiquetas(id)`: lo que
--      aún no se sabe da nil y el `or` iba a la versión de golpe, así que lo que se había hecho para repartirlo por cuadros
--      (1.5.6, R2) nunca servía. Banco: 35 ms al cambiar a Objetos, 14 ahora.
--   3. En «Personajes», cada fila armaba su PNJ completo (lugares, nivel, facción) en el mismo cuadro: ahora los que quepan
--      en 6 ms por cuadro, y la línea del resto llega en el cuadro siguiente.
-- Los costos del juego se ponen a mano (reloj de mentira): una pregunta de etiquetas, 1 ms; armar un PNJ, 1,5 ms.
PRUEBA_AREA("1.8.4 enciclopedia")
local gasto = 0
debugprofilestop = function() return gasto end
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
CUADROS_JUEGO(5, 60)
local E = NS_OF("Alfa_Enciclopedia")

local function cuadros(n) for _ = 1, n do CUADRO_JUEGO(1 / 60) end end
local function hallar(f)
  if f:GetObjectType() == "EditBox" then return f end
  for _, h in ipairs({ f:GetChildren() }) do local r = hallar(h) if r then return r end end
end

PASO("Objetos: las etiquetas de cada fila no se calculan de golpe al pintarla", function()
  local O = E.Origen
  if not REVISA(type(O) == "table" and type(O.Resumen) == "function" and type(O.EtiquetasSiSe) == "function", "no existe Origen.Resumen/EtiquetasSiSe") then return end
  AlfaEnciclopedia.Abrir("pnj") -- (para que el catálogo de objetos ya esté listo cuando se cambia a él)
  for _ = 1, 600 do cuadros(1) end
  local resumen = O.Resumen
  local dentro, enCuadro, peor = 0, 0, 0
  O.Resumen = function(...) gasto = gasto + 1 dentro = dentro + 1 enCuadro = enCuadro + 1 return resumen(...) end
  local antes = dentro
  AlfaEnciclopedia.Abrir("objeto") -- (lo síncrono: pintar las filas a la vista)
  local sincronas = dentro - antes
  for _ = 1, 400 do
    enCuadro = 0
    cuadros(1)
    peor = math.max(peor, enCuadro)
  end
  O.Resumen = resumen
  print(string.format("PRUEBA: Resumen al pintar las filas: %d (de golpe); luego (con lo que arma el fondo), como mucho %d por cuadro; pendientes: %d", sincronas, peor, O.EtiquetasPendientes()))
  REVISA(sincronas <= 3, "al cambiar a Objetos, pintar las filas calculó " .. sincronas .. " resúmenes de golpe (1 ms cada uno en el juego)")
  REVISA(O.EtiquetasPendientes() == 0, "quedaron etiquetas sin calcular")
end)

PASO("Personajes: armar un PNJ la primera vez se reparte en cuadros", function()
  local B = E.Base
  if not REVISA(type(B) == "table" and type(B.NpcListo) == "function", "no existe Base.NpcListo") then return end
  -- (un PNJ nunca armado: otra sesión, otra caché)
  local AD = rawget(_G, "AlfaDatos")
  local info = AD.Info
  local armados, enCuadro, peor = 0, 0, 0
  AD.Info = function(...) gasto = gasto + 1.5 armados = armados + 1 enCuadro = enCuadro + 1 return info(...) end
  -- (tira la caché de PNJ armados de la sesión: pasa por el mismo camino que una sesión nueva)
  if B.Olvidar then B.Olvidar() end
  AlfaEnciclopedia.Abrir("raro")
  AlfaEnciclopedia.Abrir("pnj")
  local sincronas = armados
  for _ = 1, 200 do
    enCuadro = 0
    cuadros(1)
    peor = math.max(peor, enCuadro)
  end
  AD.Info = info
  print(string.format("PRUEBA: PNJ armados al pintar las filas: %d (de golpe); luego, como mucho %d por cuadro", sincronas, peor))
  REVISA(sincronas <= 6, "al cambiar a Personajes, pintar las filas armó " .. sincronas .. " PNJ de golpe (1,5 ms cada uno)")
  REVISA(peor <= 6, "un cuadro armó " .. peor .. " PNJ")
end)

PASO("las listas de los filtros de Objetos se arman una vez por catálogo (mejora 7)", function()
  -- Cada pregunta (tipo, subtipo, ranura; al elegir un tipo, al volver a «Objetos») recorría los ~17 700 objetos: ~20 ms en el
  -- banco, 8 de ellos en el cuadro de cambiar de tipo. Solo cambian con el catálogo.
  local Cat = E.Cat
  AlfaEnciclopedia.Abrir("objeto")
  for _ = 1, 800 do cuadros(1) end
  local a = Cat.OpcionesTipo()
  if not REVISA(#a > 1, "las facetas de objetos no están listas (la lista de tipos viene vacía)") then return end
  local t0 = os.clock()
  local b = Cat.OpcionesTipo()
  local r1, r2 = Cat.OpcionesRanura(), nil
  r2 = Cat.OpcionesRanura()
  local s1 = Cat.OpcionesSubtipo(2)
  local s2 = Cat.OpcionesSubtipo(2)
  local ms = (os.clock() - t0) * 1000
  -- (2.0.0: la mejor de cinco; una sola salía en 1,02 y 1,15 ms con la PC ocupada. Volver a recorrer el catálogo son ~20 en todas)
  for _ = 1, 4 do
    t0 = os.clock()
    Cat.OpcionesTipo() Cat.OpcionesRanura() Cat.OpcionesRanura() Cat.OpcionesSubtipo(2) Cat.OpcionesSubtipo(2)
    ms = math.min(ms, (os.clock() - t0) * 1000)
  end
  print(string.format("PRUEBA: tipo %d, ranura %d, subtipo de armas %s; tres preguntas repetidas: %.2f ms", #a, #r1, s1 and #s1 or "ninguno", ms))
  REVISA(rawequal(a, b), "la lista de tipos se armó otra vez al preguntar de nuevo")
  REVISA(rawequal(r1, r2), "la lista de ranuras se armó otra vez al preguntar de nuevo")
  REVISA(rawequal(s1, s2), "la lista de subtipos se armó otra vez al preguntar de nuevo")
  REVISA(ms < 1, string.format("tres preguntas repetidas tardaron %.2f ms (debían salir de lo ya armado)", ms))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(2) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
