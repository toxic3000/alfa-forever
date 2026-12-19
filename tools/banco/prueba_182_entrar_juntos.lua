-- banco: BANCO_JUNTADO=1
-- 1.8.3 (48): esta escena planta una falla de Lua a propósito (Alfa_Prueba/a.lua) para ver que no tumba la entrada.
-- banco: BANCO_NUNCA=errores
-- Prueba de la 1.8.2 (mejora 2): Alfa entra más ligero.
--
-- Lo que midió el juego de Toxic (tools/leer_juego.py, 19/12/2026): al entrar en frío, cada archivo que el juego abre
-- cuesta unos 6 ms, pese lo que pese (R² 0,99 en sus tres entradas con la 1.8.1: 734 archivos, 4,3 s). Alfa_Datos (2,8 MB
-- en 10 archivos) tardó 62 ms y Alfa_Rutas (2,1 MB en 103), 614 ms. Lo que alarga la entrada es CUÁNTOS archivos abre el
-- juego, no lo que hace Alfa con ellos: pasar código «a después» no los quita. tools/juntar.py junta los de cada addon en
-- uno («Juntos.lua»), que es lo que va al juego y al zip. Esta escena corre con esa copia (BANCO_JUNTADO=1) y revisa:
--   1. al entrar, el juego abre a lo más 30 archivos de código de Alfa (antes, unos 720);
--   2. corre el mismo código: cada archivo de antes se leyó, con su nombre y sus líneas de siempre (un error o un tirón
--      dicen «Alfa_Rutas/Tareas.lua:96», no «Juntos.lua»);
--   3. si una parte truena al leerse, el juego lo avisa y las que siguen corren igual (como con archivos sueltos);
--   4. entrar y abrir cada página de Alfa, sin errores.
-- Falla con la 1.8.1 (sin juntar, el banco carga los ~720 archivos sueltos).
PRUEBA_AREA("1.8.2 entrar juntos")
local format = string.format
local N = AlfaNucleo

-- Los archivos que el juego abrió para los addons que cargan al entrar (los de a pedido van aparte).
local alEntrar, partes = 0, 0
do
  local vistos = {}
  for _, ruta in ipairs(ARCHIVOS_CARGADOS or {}) do
    local addon = tostring(ruta):match("^([^/\\]+)")
    local meta = addon and ADDON_META[addon]
    if meta and tostring(meta.LoadOnDemand or "") ~= "1" and not vistos[ruta] then
      vistos[ruta] = true
      alEntrar = alEntrar + 1
    end
  end
end

PASO("1. al entrar, el juego abre pocos archivos de Alfa", function()
  print(format("JUNTOS archivos de código que el juego abrió al entrar: %d", alEntrar))
  REVISA(alEntrar > 0, "no se cargó ningún addon de Alfa")
  REVISA(alEntrar <= 30, format("el juego abrió %d archivos de código de Alfa al entrar (a ~6 ms cada uno en frío: %.1f s); el tope es 30",
    alEntrar, alEntrar * 6.1 / 1000))
end)

PASO("2. el mismo código, con sus nombres y sus líneas de siempre", function()
  local B = N.Base
  local info = debug.getinfo(B.Evento, "S")
  local fuente = tostring(info and info.source)
  print(format("JUNTOS B.Evento viene de %s, línea %s", fuente, tostring(info and info.linedefined)))
  REVISA(fuente:find("Alfa/Base/Eventos.lua", 1, true) ~= nil, "B.Evento no dice su archivo de siempre: " .. fuente)
  -- La línea: la misma que en el archivo de motor/ (donde está «function B.Evento»).
  local f = io.open("motor/Alfa/Base/Eventos.lua", "rb")
  local linea
  if f then
    local n = 0
    for l in f:read("*a"):gmatch("([^\n]*)\n") do
      n = n + 1
      if not linea and l:find("^function B%.Evento%(") then linea = n end
    end
    f:close()
  end
  REVISA(linea ~= nil and info and info.linedefined == linea, format("B.Evento empieza en la línea %s del archivo junto y en la %s del de siempre",
    tostring(info and info.linedefined), tostring(linea)))
  -- Lo de un módulo, igual (los mensajes de error y la pila usan este mismo nombre y esta misma línea).
  local i2 = debug.getinfo(N.Tarea.Abrir, "S")
  REVISA(tostring(i2 and i2.source):find("Alfa_Nucleo/Reloj.lua", 1, true) ~= nil, "N.Tarea.Abrir no dice su archivo de siempre: " .. tostring(i2 and i2.source))
  -- Cada archivo de antes va dentro, una parte por archivo.
  local n = 0
  for addon, meta in pairs(ADDON_META) do
    if LOADED[addon] and tostring(meta.LoadOnDemand or "") ~= "1" then
      for _ in tostring(PY_ADDON_FILES(addon) or ""):gmatch('\ncorrer%("') do n = n + 1 end
    end
  end
  partes = n
  print(format("JUNTOS partes dentro de los archivos juntos: %d", n))
  REVISA(n >= 600, "los archivos juntos traen solo " .. n .. " partes (se esperaban los ~720 archivos de antes)")
end)

PASO("3. si una parte truena al leerse, las que siguen corren igual", function()
  -- El arranque de un archivo junto (lo de antes de su primera parte), con dos partes: una que truena y otra que no.
  local datos = PY_ADDON_FILES("Alfa_Vista")
  local junto = tostring(datos or ""):match("correr%(.-\nend\n") and tostring(datos)
  local inicio = junto and junto:match("(local nombre, espacio = %.%.%..-\nend\n)")
  REVISA(inicio ~= nil, "Alfa_Vista no vino junto (no encontré su arranque)")
  if not inicio then return end
  local antes = #ERRORS
  PARTE_B = nil
  local f = assert(loadstring(inicio .. 'correr("Alfa_Prueba/a.lua", [=[\nlocal x = nil\nreturn x.y\n]=])\n'
    .. 'correr("Alfa_Prueba/b.lua", [=[\nPARTE_B = select(1, ...)\n]=])\n', "@Interface/AddOns/Alfa_Prueba/Juntos.lua"))
  f("Alfa_Prueba", {})
  local nuevo, cuantos = ERRORS[antes + 1], #ERRORS - antes
  for i = #ERRORS, antes + 1, -1 do table.remove(ERRORS, i) end -- (era a propósito: antes de revisar, que REVISA también anota ahí)
  print("JUNTOS la parte que truena: " .. tostring(nuevo))
  -- (la línea 2 de la parte: Lua salta el salto de línea que va justo después de «[=[»)
  REVISA(cuantos == 1 and tostring(nuevo):find("Alfa_Prueba/a.lua:2:", 1, true) ~= nil, "el error de la parte no dice su archivo y su línea: " .. tostring(nuevo))
  REVISA(PARTE_B == "Alfa_Prueba", "la parte que seguía no corrió (o no recibió el nombre del addon)")
end)

local erroresAntes = #ERRORS -- (lo que anotaron los pasos de arriba no cuenta aquí)
JUGADOR_TOXIC()
PRUEBA_ENTRAR()

PASO("4. entrar y abrir cada página, sin errores", function()
  REVISA(#ERRORS == erroresAntes, "errores al entrar con los archivos juntos: " .. tostring(ERRORS[erroresAntes + 1]))
  local O = Alfa.Options or Alfa.UI and Alfa.UI.Options
  Alfa.Fire("SHOW_OPTIONS", "inicio")
  TIEMPO(1)
  local vistas = 0
  for _, p in ipairs(O and O.Pages and O.Pages() or {}) do
    O.Select(p.key, nil, true)
    TIEMPO(0.5)
    vistas = vistas + 1
  end
  print(format("JUNTOS páginas abiertas: %d", vistas))
  REVISA(vistas >= 20, "solo se abrieron " .. vistas .. " páginas")
  REVISA(#ERRORS == erroresAntes, "errores al abrir las páginas con los archivos juntos: " .. tostring(ERRORS[erroresAntes + 1]))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
