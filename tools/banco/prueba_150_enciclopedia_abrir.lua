-- Prueba de la 1.5.0: abrir la Enciclopedia en frío, sin trabar el juego.
--
-- Toxic, jugando la 1.5.0: «entré a la Enciclopedia y se tardó muchísimo en
-- cargar todos los objetos». Medido en el banco con relojes de verdad: el
-- cuadro en que se abría cargaba Alfa_Datos y el catálogo de objetos (~2 MB)
-- de una vez (40-120 ms), y luego cada paso de armado se pasaba de su tope
-- (los pasos eran por cuenta de filas, no por tiempo: 1500 filas de facetas,
-- leer todos los ids del catálogo, juntar los índices y ordenar 17 000 nombres
-- de una vez: 100-450 ms en un solo cuadro). Ahora:
--   1. la ventana sale en el acto con «Cargando los datos…» y los paquetes se
--      cargan en el cuadro siguiente (nunca en el que se abre);
--   2. el armado (catálogo, facetas, índices, orden) comparte el cuadro con el
--      resto de Alfa (N.Tarea) y cada vuelta pregunta si queda tiempo: ningún
--      cuadro se pasa mucho de su tope. Se mide con un reloj de mentira que
--      avanza con cada registro leído (así no depende de la máquina);
--   3. con la ventana cerrada no se le piden nombres al servidor.
-- Falla con HEAD (tools/falla_antes.py): el cuadro de abrir cargaba los dos
-- paquetes y los pasos de facetas llegaban a ~120 ms del reloj de mentira.
PRUEBA_AREA("1.5.0 rendimiento: abrir la Enciclopedia en frío")
-- (Entra sin guía: mide abrir la Enciclopedia EN FRÍO, sin los datos de Alfa cargados, que es lo
-- que ve quien tiene «Elegir una guía por mí» apagado; con una guía elegida al entrar los datos
-- ya llegaron unos segundos después de entrar, fuera de combate. Ver prueba_150_paridad146.)
BANCO_ELEGIR_GUIA = false
PRUEBA_ENTRAR()
local N = AlfaNucleo
local AD = rawget(_G, "AlfaDatos")
local E = NS_OF("Alfa_Enciclopedia")

-- El reloj de mentira: avanza un poco con cada lectura del reloj y COSTO ms con
-- cada registro de AlfaDatos que se lee (lo que de verdad cuesta en el juego).
-- Topes de basura (KB). Medido: el cuadro de abrir ~1,8 MB (la ventana nueva);
-- las tres vueltas sin los paquetes ~1,5 MB (la 1.4.6: 3,9 MB todo junto).
local TOPE_ABRIR_KB = 2600
local TOPE_VUELTAS_KB = 3900
-- Abrir Planes justo después de cerrarla (tools/paridad.py --carga: 1.4.6 ~28 MB y ~1 s;
-- antes de la pausa la 1.5.0 iba a ~100 MB y ~3 s porque el armado seguía detrás).
local TOPE_PLANES_KB = 40000 -- (medido: ~28 MB en este banco, con la ventana de Alfa nueva)
local TOPE_FILA_BYTES = 400 -- basura por fila del catálogo de objetos al armarlo
local vt = 0
local relojReal = false -- (1b: el reloj de verdad, como el banco fiel de tools/paridad.py)
debugprofilestop = function()
  if relojReal then return os.clock() * 1000 end
  vt = vt + 0.002
  return vt
end
local COSTOS = { Objeto = 0.08, FuentesDe = 0.08, Info = 0.08, Mision = 0.08, ObjetoMundoInfo = 0.08, Campos = 0.02, Tiene = 0.01 }
for k, costo in pairs(COSTOS) do
  local f = AD[k]
  if type(f) == "function" then AD[k] = function(...) vt = vt + costo return f(...) end end
end
-- Lo que gasta la Enciclopedia en cada cuadro (cuadro = un GetTime del banco).
local porCuadro, peor, peorQue = {}, 0, "?"
local basura = {} -- tarea -> KB que dejó
local pasosEnc = 0 -- pasos de la Enciclopedia que corrieron
local tarea = E.Tarea
E.Tarea = function(nombre, paso, ...)
  if type(paso) ~= "function" then return tarea(nombre, paso, ...) end
  return tarea(nombre, function()
    local t0 = vt

    collectgarbage("stop")
    local m0 = collectgarbage("count")
    local r = paso()
    basura[nombre] = (basura[nombre] or 0) + (collectgarbage("count") - m0)
    pasosEnc = pasosEnc + 1
    collectgarbage("restart")
    local c = GetTime()
    porCuadro[c] = (porCuadro[c] or 0) + (vt - t0)
    if porCuadro[c] > peor then peor, peorQue = porCuadro[c], nombre end
    return r
  end, ...)
end
local pedidos = 0
local pedir = C_Item.RequestLoadItemDataByID
C_Item.RequestLoadItemDataByID = function(...) pedidos = pedidos + 1 if pedir then return pedir(...) end end

PASO("1. la ventana sale en el acto, sin cargar paquetes en ese cuadro", function()
  REVISA(not AD.Listo() and not AD.ObjetosListos(), "los datos ya estaban cargados antes de abrir")
  collectgarbage("collect")
  collectgarbage("stop")
  local m0 = collectgarbage("count")
  local t0 = os.clock()
  E.V.Abrir({ tipo = "objeto" })
  local ms = (os.clock() - t0) * 1000
  local kb = collectgarbage("count") - m0
  collectgarbage("restart")
  print(string.format("MEDIDA abrir en frío (ese cuadro): %.1f ms, %.0f KB", ms, kb))
  REVISA(kb <= TOPE_ABRIR_KB, string.format("el cuadro en que se abre dejó %.0f KB (tope %d)", kb, TOPE_ABRIR_KB))
  REVISA(E.V.Visible(), "la Enciclopedia no se abrió")
  REVISA(not AD.Listo(), "el cuadro en que se abre cargó Alfa_Datos")
  REVISA(not AD.ObjetosListos(), "el cuadro en que se abre cargó el catálogo de objetos (Alfa_Datos_Objetos)")
  REVISA(E.V.ui.estado and E.V.ui.estado:IsShown(), "no dice «Cargando los datos…» mientras carga")
  -- (el banco es más lento que el juego: el tope es holgado)
  REVISA(ms < 80, string.format("abrir la Enciclopedia tardó %.0f ms en el cuadro en que se abre", ms))
end)

-- Como tools/banco/paridad.lua (ventana:enciclopedia): tres vueltas del reloj y 0,6 s,
-- sin contar lo que pesan los dos paquetes de datos al cargarse (la 1.4.6 traía su
-- Codex cargado desde la entrada en ese banco: no lo pagaba ahí).
PASO("1b. lo que deja abrirla, sin contar los paquetes de datos", function()
  local enCargas = 0
  local function envolver(k)
    local f = AD[k]
    AD[k] = function(...)
      local m = collectgarbage("count")
      local a, b, c = f(...)
      enCargas = enCargas + (collectgarbage("count") - m)
      return a, b, c
    end
    return f
  end
  local cargar, cargarObjetos = envolver("Cargar"), envolver("CargarObjetos")
  relojReal = true
  collectgarbage("stop")
  local m0 = collectgarbage("count")
  RUN_TIMERS(3)
  TIEMPO_CORTO(0.6)
  local kb = collectgarbage("count") - m0
  collectgarbage("restart")
  relojReal = false
  AD.Cargar, AD.CargarObjetos = cargar, cargarObjetos
  print(string.format("MEDIDA tres vueltas tras abrir: %.0f KB (%.0f KB de ellos, los paquetes de datos)", kb, enCargas))
  REVISA(kb - enCargas <= TOPE_VUELTAS_KB, string.format("abrirla dejó %.0f KB en sus primeras vueltas sin los paquetes (tope %d)", kb - enCargas, TOPE_VUELTAS_KB))
end)

-- 1c. Cerrarla a medio armar: lo que pidió la ventana se pausa (nada pesado con la
-- ventana cerrada, ni pedirle nombres al servidor), Planes abre como si nada, y al
-- abrirla otra vez sigue donde iba.
PASO("1c. cerrarla pausa el armado; Planes abre ligero; al volver sigue", function()
  REVISA(next(E.tareas) ~= nil, "no quedó nada armándose tras las primeras vueltas (la prueba no prueba la pausa)")
  E.V.Cerrar()
  RUN_TIMERS(1)
  local pasos0, pedidos0 = pasosEnc, pedidos
  for _ = 1, 30 do RUN_TIMERS(1) end
  REVISA(pasosEnc == pasos0, "con la Enciclopedia cerrada se siguió armando: " .. (pasosEnc - pasos0) .. " pasos")
  REVISA(pedidos == pedidos0, "con la Enciclopedia cerrada se le pidieron " .. (pedidos - pedidos0) .. " nombres al servidor")
  REVISA(E.Pausadas and E.Pausadas() > 0, "no dice qué quedó en pausa")
  -- Planes, justo después
  collectgarbage("collect")
  collectgarbage("stop")
  local m0, t0 = collectgarbage("count"), os.clock()
  Alfa.Fire("SHOW_OPTIONS", "planes")
  for _ = 1, 20 do RUN_TIMERS(5) TIEMPO_CORTO(0.3) end
  local kb, ms = collectgarbage("count") - m0, (os.clock() - t0) * 1000
  collectgarbage("restart")
  print(string.format("MEDIDA Planes tras cerrar la Enciclopedia: %.0f ms, %.0f KB", ms, kb))
  REVISA(pasosEnc == pasos0, "abrir Planes siguió armando la Enciclopedia: " .. (pasosEnc - pasos0) .. " pasos")
  REVISA(kb <= TOPE_PLANES_KB, string.format("abrir Planes tras la Enciclopedia dejó %.0f KB (tope %d)", kb, TOPE_PLANES_KB))
  local o = Alfa.UI and Alfa.UI.Options and Alfa.UI.Options.frame
  if o and o.Hide then o:Hide() end
  -- Otra vez abierta: sigue
  E.V.Abrir({ tipo = "objeto" })
  for _ = 1, 3 do RUN_TIMERS(1) end
  REVISA(pasosEnc > pasos0, "al abrirla otra vez no siguió armando")
end)

PASO("2. el armado no se pasa del cuadro", function()
  local listo = false
  for _ = 1, 6000 do
    RUN_TIMERS(1)
    local f = E.Cat.Facetas()
    if AD.ObjetosListos() and E.Cat.Listo("objeto") and f.lista and f.nivel and next(E.tareas) == nil then listo = true break end
  end
  REVISA(listo, "el catálogo de objetos y sus facetas no terminaron")
  REVISA(not (E.V.ui.estado and E.V.ui.estado:IsShown()), "sigue diciendo «Cargando los datos…» con todo cargado")
  REVISA(E.Cat.Total("objeto") > 15000, "el catálogo trae muy pocos objetos: " .. tostring(E.Cat.Total("objeto")))
  -- La basura de armar el catálogo de objetos, por fila (sin cargar paquetes: ya estaban).
  local porFila = (basura["cat:objeto"] or 0) * 1024 / math.max(1, E.Cat.Total("objeto"))
  print(string.format("MEDIDA basura al armar: objetos %.0f KB (%.0f bytes por fila), facetas %.0f KB, registros %.0f KB",
    basura["cat:objeto"] or 0, porFila, basura.facetas or 0, basura.registros or 0))
  local tope = (N.Tarea and N.Tarea.TOPE or 8)
  print(string.format("MEDIDA peor cuadro de la Enciclopedia (reloj de mentira): %.1f ms (%s), tope %d", peor, peorQue, tope))
  REVISA(peor <= tope * 2.5, string.format("un cuadro de la Enciclopedia gastó %.0f ms (%s); tope %d", peor, peorQue, tope))
  -- Las demás pestañas, igual.
  for _, t in ipairs({ "pnj", "mision", "raro", "montura", "mascota", "zona" }) do E.V.SetTipo(t) end
  for _ = 1, 6000 do
    RUN_TIMERS(1)
    if next(E.tareas) == nil then break end
  end
  REVISA(next(E.tareas) == nil, "las demás pestañas no terminaron de armarse")
  print(string.format("MEDIDA peor cuadro con todas las pestañas: %.1f ms (%s)", peor, peorQue))
  REVISA(peor <= tope * 2.5, string.format("un cuadro de la Enciclopedia gastó %.0f ms (%s); tope %d", peor, peorQue, tope))
end)

PASO("3. con la ventana cerrada no se piden nombres al servidor", function()
  E.V.Cerrar()
  RUN_TIMERS(2)
  pedidos = 0
  for _ = 1, 10 do RUN_TIMERS(1) end
  REVISA(pedidos == 0, "con la Enciclopedia cerrada se le pidieron " .. pedidos .. " nombres al servidor")
end)

PASO("4. cargar un paquete no copia sus bloques", function()
  -- (AD.Agregar le pegaba un salto de línea al principio a cada bloque: una copia de
  -- 2 MB del catálogo de objetos, basura al abrir la Enciclopedia)
  local partes = {}
  for i = 1, 40000 do partes[i] = (900000 + i) .. "\t1;2;3" end
  local texto = table.concat(partes, "\n") .. "\n"
  partes = nil
  collectgarbage("collect")
  collectgarbage("stop")
  local m0 = collectgarbage("count")
  AD.Agregar("prueba_bloque", texto)
  local kb = collectgarbage("count") - m0
  collectgarbage("restart")
  local tam = #texto / 1024
  print(string.format("MEDIDA agregar un bloque de %.0f KB: %.0f KB", tam, kb))
  REVISA(kb < tam / 4, string.format("agregar un bloque de %.0f KB dejó %.0f KB (lo copió)", tam, kb))
  REVISA(AD.Tiene("prueba_bloque", 900001) and AD.Tiene("prueba_bloque", 940000), "la primera o la última línea del bloque no se encuentran")
  REVISA(select(2, AD.Campos("prueba_bloque", 900001, 1, 2)) == 2, "AD.Campos no lee la primera línea")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
