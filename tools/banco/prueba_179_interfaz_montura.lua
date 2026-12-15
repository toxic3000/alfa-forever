-- Prueba de la 1.7.9 (interfaz, mejora 66): «Mi primera montura» se abre sin tirón.
--
-- En el juego, tocarla dio 47 ms: la ficha recorría en el mismo cuadro todo lo que vende el vendedor de tu raza
-- (Coleccion.lua, monturasDe) y la primera vez abría ahí el paquete de objetos. Ahora la ficha sale con lo que ya se
-- sabe (nivel, equitación, oro) y las monturas llegan en los cuadros siguientes (el paquete en uno, la lista en
-- otro), recordadas por vendedor. Mientras llegan, su lugar queda apartado (la ficha no salta).
PRUEBA_AREA("1.7.9 interfaz montura")
PRUEBA_ENTRAR()
AlfaDatos.Cargar()
RUN_TIMERS(3)
local N = AlfaNucleo
local E = NS_OF("Alfa_Enciclopedia")
local D = AlfaDatos
local Col = E.Col

-- Lo que hace pesado el clic: leer lo que vende el vendedor y cada objeto (y abrir el paquete de objetos).
local cuenta = { vende = 0, objeto = 0, cargar = 0 }
local vende, objeto, cargar = D.Vende, D.Objeto, D.CargarObjetos
D.Vende = function(...) cuenta.vende = cuenta.vende + 1 return vende(...) end
D.Objeto = function(...) cuenta.objeto = cuenta.objeto + 1 return objeto(...) end
D.CargarObjetos = function(...) cuenta.cargar = cuenta.cargar + 1 return cargar(...) end
local function cero() cuenta.vende, cuenta.objeto, cuenta.cargar = 0, 0, 0 end

local function seccion(f, clave)
  for _, s in ipairs(f and f.secciones or {}) do if s.clave == clave then return s end end
end
local function fila(f, titulo)
  for _, x in ipairs(f and f.datos and f.datos.filas or {}) do if x[1] == titulo then return x[2] end end
end

local r = Col.Raza()
PASO("el clic no lee lo que vende el vendedor", function()
  if not REVISA(r and r.vendedor, "el banco no sabe el vendedor de tu raza") then return end
  cero()
  local t0 = os.clock()
  local f = E.FICHAS_GUIA.montura()
  local ms = (os.clock() - t0) * 1000
  print(string.format("PRUEBA: el cuadro del clic: %.1f ms (vende %d, objetos %d, paquete %d)", ms, cuenta.vende, cuenta.objeto, cuenta.cargar))
  if not REVISA(f, "no hay ficha de la montura") then return end
  REVISA(cuenta.vende == 0 and cuenta.objeto == 0, string.format("el clic leyó lo que vende el vendedor (%d) y %d objetos en el mismo cuadro", cuenta.vende, cuenta.objeto))
  REVISA(cuenta.cargar == 0, "el clic abrió el paquete de objetos en el mismo cuadro")
  -- Lo que ya se sabe está desde el primer cuadro.
  REVISA(fila(f, "Tu nivel") and fila(f, "Equitación") and fila(f, "Tu oro"), "la ficha no trae tu nivel, tu equitación y tu oro de entrada")
  -- Y el lugar de las monturas, apartado.
  local s = seccion(f, "monturas")
  REVISA(s and s.filas[1] and tostring(s.filas[1].titulo):find("Buscando", 1, true), "no se aparta el lugar de las monturas")
  REVISA(fila(f, "La montura") == "\226\128\166", "no se aparta el renglón del precio de la montura")
end)

PASO("las monturas llegan en los cuadros siguientes y la ficha se rehace", function()
  local rehecha = 0
  local V = E.V
  local rh, vis = V.RehacerFicha, V.Visible
  V.RehacerFicha = function() rehecha = rehecha + 1 end
  V.Visible = function() return true end
  cero()
  local t0 = os.clock()
  RUN_TIMERS(1) -- (el paquete de objetos, en su cuadro)
  local t1 = os.clock()
  RUN_TIMERS(1) -- (la lista, en el siguiente)
  print(string.format("PRUEBA: el cuadro del paquete: %.1f ms; el de la lista: %.1f ms", (t1 - t0) * 1000, (os.clock() - t1) * 1000))
  V.RehacerFicha, V.Visible = rh, vis
  REVISA(rehecha == 1, "la ficha no se rehízo al llegar las monturas (" .. rehecha .. ")")
  REVISA(Col.monturasVendedor[r.vendedor] and #Col.monturasVendedor[r.vendedor] > 0, "no quedaron recordadas las monturas del vendedor")
  local f = E.FICHAS_GUIA.montura()
  local s = seccion(f, "monturas")
  REVISA(s and #s.filas >= 2 and not tostring(s.filas[1].titulo):find("Buscando", 1, true), "la ficha rehecha no trae las monturas de tu raza")
  local precio = fila(f, "La montura")
  REVISA(precio and precio ~= "\226\128\166", "la ficha rehecha no trae el precio de la montura")
end)

PASO("la segunda vez no se vuelve a leer nada", function()
  cero()
  local t0 = os.clock()
  local f = E.FICHAS_GUIA.montura()
  print(string.format("PRUEBA: la segunda vez: %.1f ms (vende %d)", (os.clock() - t0) * 1000, cuenta.vende))
  REVISA(cuenta.vende == 0, "la segunda vez volvió a leer lo que vende el vendedor")
  local s = seccion(f, "monturas")
  REVISA(s and #s.filas >= 2, "la segunda vez no trae las monturas")
end)

PASO("desde la ventana: se abre, y al llegar las monturas se ven", function()
  AlfaEnciclopedia.Abrir("guia", "montura")
  RUN_TIMERS(3)
  REVISA(E.V.Visible(), "la Enciclopedia no abrió la guía de la montura")
  E.V.Cerrar()
  RUN_TIMERS(1)
end)

D.Vende, D.Objeto, D.CargarObjetos = vende, objeto, cargar

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
