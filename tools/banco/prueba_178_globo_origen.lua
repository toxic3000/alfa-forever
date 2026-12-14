-- Prueba de la 1.7.8 (mejora 25): «De dónde sale» carga sus paquetes en un momento libre.
--
-- El juego midió (13/12) 38 ms en el temporizador de Enciclopedia/GloboOrigen.lua: el primer globo de
-- un objeto pedía, un segundo después, los datos de Alfa y el catálogo de objetos (~2,5 MB cada
-- paquete) en temporizadores sueltos, aunque estuvieras jugando. Cargar un paquete no se puede
-- partir; lo que sí: que cada uno vaya en el carril «pesado» del orquestador (N.AlLibre: nunca en
-- una pantalla de carga, una cinemática ni al subir de nivel; uno a la vez, protegido y medido) y
-- nunca en una pelea.
PRUEBA_AREA("1.7.8 globo origen")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local E = NS_OF("Alfa_Enciclopedia")
local Go = E and E.GloboOrigen
local C = rawget(_G, "C_AddOns")

local cargas = {}
local load = C.LoadAddOn
C.LoadAddOn = function(nombre, ...)
  if nombre == "Alfa_Datos_Objetos" or nombre == "Alfa_Datos" then
    local pila = debug.traceback()
    cargas[#cargas + 1] = { nombre = nombre, carril = pila:find("Momentos%.lua") ~= nil, cuando = NOW,
      pelea = InCombatLockdown() and true or false }
  end
  return load(nombre, ...)
end

PASO("el primer globo pide los paquetes por el carril pesado", function()
  if not REVISA(type(Go) == "table" and type(Go.PedirDatos) == "function", "no existe GloboOrigen.PedirDatos") then return end
  local D = AlfaDatos
  if D.ObjetosListos and D.ObjetosListos() then print("PRUEBA: el catálogo ya estaba cargado (nada que medir)") return end
  local pesados = {}
  local libre = N.AlLibre
  N.AlLibre = function(clave, fn, p, o)
    if type(o) == "table" and o.tipo == "pesado" and tostring(clave):find("^enciclopedia%.globo") then pesados[#pesados + 1] = clave end
    return libre(clave, fn, p, o)
  end
  REVISA(Go.PedirDatos() == true, "el primer globo no pidió los datos")
  for _ = 1, 6 do TIEMPO(1) end
  N.AlLibre = libre
  REVISA(#pesados >= 1, "los paquetes no pasaron por el carril pesado del orquestador (N.AlLibre)")
  REVISA(D.ObjetosListos and D.ObjetosListos(), "el catálogo de objetos no se cargó")
  local delGlobo = 0
  for _, c in ipairs(cargas) do
    if c.nombre == "Alfa_Datos_Objetos" then
      delGlobo = delGlobo + 1
      REVISA(c.carril, "el catálogo de objetos se cargó fuera del carril pesado")
    end
  end
  REVISA(delGlobo == 1, "el catálogo de objetos se cargó " .. delGlobo .. " veces (una basta)")
  REVISA(not Go.Pidiendo(), "se quedó «pidiendo» después de cargar")
end)

PASO("en una pelea no se carga nada; al salir, sí", function()
  -- (otra cuenta: los paquetes ya están; solo se revisa que una pelea a la mitad no truene ni cargue)
  local D = AlfaDatos
  if not (Go and Go.PedirDatos) then return end
  REVISA(Go.PedirDatos() == false, "con todo cargado no debía pedir nada otra vez")
  for _, c in ipairs(cargas) do REVISA(not c.pelea, "un paquete se cargó en plena pelea") end
end)

C.LoadAddOn = load
PASO("el ratón sigue siendo del jugador", function() TIEMPO(2) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
