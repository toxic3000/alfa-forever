-- banco: BANCO_FIEL=1
-- banco: BANCO_JUNTADO=1
-- Prueba de la 1.8.2 (mejora 4): el fondo sin tirones.
--
-- Lo que midió el juego de Toxic (tools/leer_juego.py, 17-19/12/2026):
--   A. el trabajo de fondo más largo, 10,1 ms («Alfa_Rutas/Tareas.lua «hacer:armar»», con el tope en 8): tras trozos
--      cortos vino uno largo, y la tarea solo contaba con que el siguiente fuera como el último;
--   B. el tirón más largo jugando, 54-57 ms, «tarea mazmorras.nombresEntrar»: tras cada pantalla de carga, afuera,
--      repasar de un jalón los jefes de Forever sin nombre (y preguntarle al juego por cada uno);
--   C. abrir por primera vez «Para ti» o la Enciclopedia, un cuadro de 27 a 44 ms: el catálogo de objetos (24 ms, tres
--      archivos) y la página encima, en el mismo cuadro.
-- Aquí los trozos gastan tiempo de verdad (un bucle que espera), con los tamaños del juego; el reloj es el de la máquina.
-- Corre con los archivos juntos (BANCO_JUNTADO=1, mejora 2), como van al juego: el catálogo es un solo archivo.
-- Falla con la 1.8.1: A pasa de 8 ms, B va en un cuadro y C junta la carga con la página.
PRUEBA_AREA("1.8.2 fondo")
local format = string.format
local reloj = os.clock
local function gastar(ms) local fin = reloj() + ms / 1000 while reloj() < fin do end end
local N = AlfaNucleo
-- (como en el juego: la pila de verdad, sin la cabecera; con la del banco, un trabajo por partes nunca cedía)
debugstack = function(ini, n)
  local l = {}
  for linea in debug.traceback("", (tonumber(ini) or 1) + 1):gmatch("[^\n]+") do
    if not linea:find("^stack traceback") then l[#l + 1] = (linea:gsub("^%s+", "")) end
  end
  n = tonumber(n)
  if n and n > 0 then for i = #l, n + 1, -1 do l[i] = nil end end
  return table.concat(l, "\n")
end

-- Lo que gastó cada cuadro en lo que la escena hace a propósito (trozos, nombres, catálogo, página).
local enCuadro, peor = 0, 0
local function cuadros(n)
  for _ = 1, n do
    enCuadro = 0
    CUADRO_JUEGO(1 / 60)
    peor = math.max(peor, enCuadro)
  end
end
local function trozo(ms) gastar(ms) enCuadro = enCuadro + ms end

JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
CUADROS_JUEGO(2, 60)

PASO("A. una tarea de fondo con prisa no pasa de 8 ms aunque venga un trozo largo", function()
  local Ta = NS_OF("Alfa_Rutas").Tareas
  REVISA(type(Ta) == "table" and type(Ta.Lanzar) == "function", "no encontré las tareas de Rutas")
  if not Ta then return end
  local acabo = false
  Ta.Prisa(true)
  -- (con el jugador esperando y nada más de Alfa en el cuadro: el tope entero, 8 ms, como cuando tocas «Empezar»)
  local limite = N.Tarea.Limite
  N.Tarea.Limite = function(propio) return propio end
  -- (doce trozos cortos y uno largo, diez veces: lo que da «¿Qué quieres hacer?» con una zona más llena)
  Ta.Lanzar("prueba:fondo", function(ceder)
    for _ = 1, 10 do
      for _ = 1, 12 do trozo(0.6) ceder() end
      trozo(4) ceder()
    end
    return true
  end, function() acabo = true end)
  peor = 0
  for _ = 1, 400 do
    cuadros(1)
    if acabo then break end
  end
  Ta.Prisa(false)
  N.Tarea.Limite = limite
  print(format("FONDO A: la tarea acabó: %s; el cuadro que más gastó, %.1f ms (tope 8)", tostring(acabo), peor))
  REVISA(acabo, "la tarea no acabó")
  REVISA(peor <= 8.2, format("un pedazo de la tarea gastó %.1f ms (tope 8)", peor))
end)

PASO("B. los nombres de los jefes, tras una pantalla de carga, por partes", function()
  local AD = AlfaDatos
  REVISA(AD and AD.Cargar and AD.Cargar(true), "no cargaron los datos de Alfa")
  CUADROS_JUEGO(2, 60)
  -- Cada pregunta por el nombre de un PNJ cuesta lo mismo; entre todas, lo que midió el juego (56 ms).
  local nombre, pedir = AD.Nombre, AD.PedirNombre
  local preguntas, costo, contar = 0, 0, true
  AD.Nombre = function(...) if contar then preguntas = preguntas + 1 else trozo(costo) end return nil end
  AD.PedirNombre = function(...) if not contar then trozo(costo) end end
  local Nm = NS_OF("Alfa_Mazmorras").Nombres
  local D = NS_OF("Alfa_Mazmorras").D
  REVISA(type(Nm) == "table" and type(Nm.AlSalir) == "function" and type(D) == "table", "no encontré los nombres de Mazmorras")
  if not (Nm and D) then return end
  -- Como en la cuenta de Toxic: de cada mazmorra de Forever se aprendió el PNJ de sus jefes, pero no su nombre.
  local jefes = D.Jefes
  D.Jefes = function(key, ...)
    local mapa = D.MapaDe and D.MapaDe(key)
    if mapa and D.FOREVER[mapa] then
      local l = {}
      for i = 1, 6 do l[i] = { npc = 900000 + (mapa % 1000) * 10 + i, encuentro = 90000 + (mapa % 1000) * 10 + i } end
      return l
    end
    return jefes(key, ...)
  end
  pcall(Nm.AlSalir) -- (contando: cuántas preguntas hace un repaso entero)
  contar = false
  costo = preguntas > 0 and 56 / (preguntas * 2) or 0
  print(format("FONDO B: un repaso pregunta por %d jefes (%.2f ms cada pregunta, 56 ms en total)", preguntas, costo))
  REVISA(preguntas >= 4, "el repaso casi no pregunta por nadie: " .. preguntas)
  peor = 0
  PANTALLA_DE_CARGA(0, -8913, 554)
  CUADROS_JUEGO(2.9, 60)
  cuadros(120)
  AD.Nombre, AD.PedirNombre, D.Jefes = nombre, pedir, jefes
  print(format("FONDO B: tras la pantalla de carga, el cuadro que más gastó en los nombres, %.1f ms (tope 25)", peor))
  REVISA(peor > 0, "tras la pantalla de carga no se repasaron los nombres")
  REVISA(peor <= 25, format("un cuadro gastó %.1f ms en los nombres de los jefes (tope 25)", peor))
end)

PASO("C. el catálogo de objetos va solo en su cuadro, no encima de la página", function()
  local AD = AlfaDatos
  REVISA(not (AD.ObjetosListos and AD.ObjetosListos()), "el catálogo ya estaba cargado: la prueba no mide nada")
  -- LoadAddOn: lo que el juego tarda por cada archivo que abre (6,1 ms en frío) y lo que pesa (24 ms con tres archivos)
  local CA = C_AddOns
  local carga = CA.LoadAddOn
  local archivos
  CA.LoadAddOn = function(n, ...)
    local antes = #(ARCHIVOS_CARGADOS or {})
    local r = { carga(n, ...) }
    if n == "Alfa_Datos_Objetos" then
      archivos = #(ARCHIVOS_CARGADOS or {}) - antes
      trozo(6.1 * archivos + 5.7)
    end
    return unpack(r, 1, 4)
  end
  peor = 0
  -- Una página que se arma por partes (como «Para ti»): un poco, pide el catálogo, y otro poco.
  local listo = false
  N.EnPedazos(function()
    trozo(6)
    N.Respiro()
    AD.CargarObjetos()
    N.Respiro()
    trozo(6)
  end, { alAcabar = function() listo = true end })
  peor = math.max(peor, enCuadro)
  for _ = 1, 30 do
    cuadros(1)
    if listo then break end
  end
  CA.LoadAddOn = carga
  print(format("FONDO C: el catálogo abrió %s archivos; el cuadro que más gastó, %.1f ms (tope 16)", tostring(archivos), peor))
  REVISA(listo and AD.ObjetosListos(), "la página no acabó o el catálogo no cargó")
  REVISA(archivos == 1, "el catálogo no vino junto en un archivo: " .. tostring(archivos))
  REVISA(peor <= 16, format("un cuadro gastó %.1f ms con el catálogo y la página (tope 16)", peor))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
