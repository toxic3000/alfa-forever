-- Prueba de la 1.7.8 (mejora 23): la Enciclopedia no hace de un jalón lo que puede ir por filas.
--
-- El juego midió un paso de fondo de 39,4 ms en Alfa_Enciclopedia/Base.lua (13/12). Medido en el
-- banco (tools/banco/analisis178_enciclopedia.lua), el paso más largo del catálogo de objetos tenía
-- dos partes: leer los ids de las fuentes (núcleo, DatosPropios.lua) y, la primera vez que una fila
-- preguntaba «¿es de prueba?» (M.DePrueba, Sabido.lua), revisar de un jalón si viste en el juego
-- CADA objeto de prueba (cientos de preguntas a Aprende). Ahora se pregunta por cada uno cuando
-- llega su fila: la primera pregunta hace una sola revisión.
PRUEBA_AREA("1.7.8 enciclopedia, fondo")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local E = NS_OF("Alfa_Enciclopedia")

PASO("la primera pregunta «¿es de prueba?» no revisa toda la lista", function()
  if not REVISA(type(E) == "table" and type(E.DePrueba) == "function", "no existe M.DePrueba (Sabido.lua)") then return end
  local Ap = N.Aprende
  if not REVISA(type(Ap) == "table", "no existe N.Aprende") then return end
  local veces = 0
  local b0, v0 = Ap.BotinPorObjeto, Ap.VendedoresDe
  Ap.BotinPorObjeto = function(...) veces = veces + 1 return b0 and b0(...) end
  Ap.VendedoresDe = function(...) return v0 and v0(...) end
  -- 17 es el primero de la lista de prueba (ObjetosPrueba.lua); 2589 (lino) no lo es
  local si = E.DePrueba(17)
  local cuantas = veces
  local no = E.DePrueba(2589)
  REVISA(si == true, "el objeto 17 (de prueba, nunca visto) debía ser de prueba")
  REVISA(no == false, "el objeto 2589 no es de prueba")
  REVISA(cuantas <= 1, "la primera pregunta revisó " .. cuantas .. " objetos de un jalón (uno basta: el de esa fila)")
  -- (la misma pregunta otra vez no revisa nada: queda guardada)
  local antes = veces
  E.DePrueba(17)
  REVISA(veces == antes, "preguntar otra vez por el mismo objeto lo volvió a revisar")
  print("PRUEBA: revisiones en la primera pregunta: " .. cuantas)
  Ap.BotinPorObjeto, Ap.VendedoresDe = b0, v0
end)

PASO("un objeto de prueba que sí viste en el juego vuelve a ser real", function()
  local Ap = N.Aprende
  if not (type(Ap) == "table" and type(E.DePrueba) == "function") then return end
  local v0 = Ap.VendedoresDe
  -- 41 es de prueba (17 + 24) y alguien te lo vendió en el juego
  Ap.VendedoresDe = function(id) if id == 41 then return { { npc = 1 } } end return v0 and v0(id) end
  REVISA(E.DePrueba(41) == false, "el 41 lo viste en el juego (te lo vendieron): ya no es de prueba")
  Ap.VendedoresDe = v0
end)

PASO("el paquete de objetos se carga en su propio cuadro, no dentro de un paso", function()
  local C = rawget(_G, "C_AddOns")
  local load = C.LoadAddOn
  local dentro, cargas = 0, 0
  C.LoadAddOn = function(nombre, ...)
    if nombre == "Alfa_Datos_Objetos" then
      cargas = cargas + 1
      if debug.traceback():find("Alfa_Enciclopedia[\\/]Base%.lua") then dentro = dentro + 1 end
    end
    return load(nombre, ...)
  end
  AlfaEnciclopedia.Abrir("objeto")
  for _ = 1, 300 do RUN_TIMERS() end
  C.LoadAddOn = load
  REVISA(cargas >= 1, "el paquete de objetos no se cargó")
  REVISA(dentro == 0, "el paquete de objetos (~2,5 MB) se cargó dentro de un paso de la cola de fondo (" .. dentro .. " veces)")
end)

PASO("el catálogo de objetos sigue armándose", function()
  local Cat = E.Cat
  if not REVISA(type(Cat) == "table" and Cat.Total, "no existe el catálogo") then return end
  REVISA(Cat.Listo("objeto"), "el catálogo de objetos no terminó")
  REVISA(Cat.Total("objeto") > 1000, "el catálogo de objetos quedó con " .. tostring(Cat.Total("objeto")) .. " filas")
  -- (los de prueba siguen fuera de la lista)
  local c = Cat.Col("objeto")
  local f = c and c.filaDe and c.filaDe.item
  REVISA(not (f and f[17]), "el objeto de prueba 17 quedó en la lista")
  print("PRUEBA: filas del catálogo de objetos: " .. tostring(Cat.Total("objeto")))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(2) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
