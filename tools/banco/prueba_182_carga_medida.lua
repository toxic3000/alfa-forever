-- Prueba de la 1.8.2 (mejora 1): la carga, medida de verdad.
--
-- Lo que dijo el juego de Toxic (tools/leer_juego.py, 19/12/2026): «Guias_Alianza_2» tardó 6 906 ms en cargar en una de
-- tres entradas (la del 18/12, cuando la carga entera fue de 11,2 s), y es UN archivo de 60 KB. Ese número lo daba
-- motor/Alfa/Base/Ciclo.lua midiendo cada addon desde el ADDON_LOADED anterior: la guía se pidió antes de entrar, cuando
-- el juego todavía no dejaba pasar, y el reloj contaba esa espera como si fuera de la guía. Además, lo que Alfa carga ya
-- jugando (las guías, los consejos de mazmorra, los nodos de Recolección...) no se medía: solo cinco lugares lo anotaban.
-- Aquí, como en su juego:
--   1. antes de entrar, el juego tarda 5 s y entonces Alfa pide una guía de «Guias_Alianza_2»: su carga mide lo que
--      tardó ella (< 100 ms, el KPI del plan) y la espera va aparte, sin contar en la carga de Alfa;
--   2. ya jugando, otra guía: su carga queda medida (antes, ninguna guía se medía);
--   3. cada paquete que Alfa carga en la sesión sale medido con su propio costo (KPI: todos).
-- Falla con la 1.8.1 (tools/falla_antes.py prueba_182_carga_medida.lua).
PRUEBA_AREA("1.8.2 carga medida")
local format = string.format
local N = AlfaNucleo
local B = N.Base
local Mr = NS_OF("Alfa_Rutas")
local G, P = Mr.Guia, Mr.GuiaP

-- El reloj fino del juego, de verdad (el banco da 0) y con un adelanto: los segundos que el juego tarda en dejarte entrar.
local adelanto, base = 0, os.clock()
debugprofilestop = function() return (os.clock() - base) * 1000 + adelanto end

-- Lo que Alfa carga de verdad en la sesión (lo que estaba sin cargar y quedó cargado).
local cargados = {}
do
  local CA = C_AddOns
  local carga = CA.LoadAddOn
  local function mirar(n, ...)
    local antes = LOADED[n]
    local a, b = carga(n, ...)
    if not antes and LOADED[n] and tostring(n):sub(1, 4) == "Alfa" then cargados[#cargados + 1] = tostring(n) end
    return a, b
  end
  CA.LoadAddOn = mirar
  LoadAddOn = mirar
end

-- Una guía de nivel del paquete pedido que no esté cargada.
local function guiaDe(paquete)
  for _, f in ipairs(G.Lista({ ocultas = true })) do
    if f.paquete == paquete and not f.cargada then return f.id end
  end
end

local ESPERA = 5000
PASO("1. antes de entrar: la guía pedida tarde mide su carga, y la espera va aparte", function()
  local id = guiaDe("Alfa_Guias_Alianza_2")
  REVISA(id ~= nil, "no hay guías en Alfa_Guias_Alianza_2 para probar")
  if not id then return end
  REVISA(not LOADED["Alfa_Guias_Alianza_2"], "el paquete ya estaba cargado antes de pedirlo")
  adelanto = ESPERA -- (el juego tardó 5 s en dejarte entrar)
  P.Cargar(id)
  REVISA(LOADED["Alfa_Guias_Alianza_2"], "la guía no cargó su paquete")
  local propio, espera
  for _, x in ipairs(B.medidas.cargas or {}) do
    if x[1] == "Alfa_Guias_Alianza_2" then propio, espera = x[2], x[3] end
  end
  print(format("CARGA Guias_Alianza_2: %.1f ms propios, %s ms esperando antes de pedirla", propio or -1, tostring(espera and format("%.0f", espera))))
  REVISA(propio and propio < 100, format("la guía salió con %.0f ms de carga: cuenta la espera del juego (el KPI: menos de 100)", propio or -1))
  REVISA(espera and math.abs(espera - ESPERA) < 200, format("la espera antes de pedirla no se midió aparte (%s ms; se esperaban %d)", tostring(espera), ESPERA))
end)

-- Entrar (PLAYER_LOGIN): Medidas.lua anota la entrada con lo de antes de entrar.
PRUEBA_ENTRAR()

PASO("1b. la entrada guardada no cuenta la espera como carga de Alfa", function()
  local l = N.Medidas.Entradas()
  local e = l[#l] or {}
  local ca = type(e.cargaA) == "table" and e.cargaA or {}
  local ea = type(e.esperaA) == "table" and e.esperaA or {}
  print(format("CARGA entrada: carga %s ms, cargaA[Guias_Alianza_2] %s, esperaA[Guias_Alianza_2] %s", tostring(e.carga),
    tostring(ca.Guias_Alianza_2), tostring(ea.Guias_Alianza_2)))
  REVISA((tonumber(ca.Guias_Alianza_2) or 1e9) < 100, "lo guardado de la entrada dice que la guía tardó " .. tostring(ca.Guias_Alianza_2) .. " ms")
  REVISA((tonumber(ea.Guias_Alianza_2) or 0) >= ESPERA - 200, "lo guardado de la entrada no dice cuánto se esperó a la guía")
  REVISA((tonumber(e.carga) or 1e9) < ESPERA, format("la carga de Alfa guardada (%s ms) cuenta los %d ms de espera", tostring(e.carga), ESPERA))
  local lineas = table.concat(N.Medidas.Texto(1), "\n")
  REVISA(lineas:find("esperando al juego", 1, true) ~= nil, "/alfa rendimiento no dice lo que se esperó antes de entrar")
end)

PASO("2. ya jugando, la guía que se carga queda medida", function()
  local id = guiaDe("Alfa_Guias_Alianza_3") or guiaDe("Alfa_Guias_Horda_1")
  REVISA(id ~= nil, "no hay otra guía sin cargar para probar")
  if not id then return end
  local paq = G.Ficha(id).paquete
  P.Cargar(id)
  local medida
  for _, x in ipairs(N.Tarea.Medidas().cargas or {}) do if x[1] == paq then medida = x[2] end end
  print(format("CARGA jugando: %s %s ms", paq, tostring(medida and format("%.1f", medida))))
  REVISA(medida ~= nil, "la guía " .. tostring(paq) .. " cargó jugando y nadie lo midió")
end)

PASO("3. cada paquete que Alfa carga sale medido con su propio costo", function()
  local AD = rawget(_G, "AlfaDatos")
  if AD then
    if AD.Cargar then AD.Cargar(true) end
    if AD.CargarObjetos then AD.CargarObjetos() end
    if AD.CargarBotin then AD.CargarBotin() end
  end
  local Mz = NS_OF("Alfa_Mazmorras")
  if Mz and Mz.D and Mz.D.CargarConsejos then Mz.D.CargarConsejos() end
  local Mc = NS_OF("Alfa_Recoleccion")
  if Mc and Mc.R and Mc.R.CargarBase then Mc.R.CargarBase(true) end
  local V = N.Viaje
  if V and V.Cargar then V.Cargar() end
  local medidos = {}
  for _, x in ipairs(B.medidas.cargas or {}) do medidos[x[1]] = true end
  for _, x in ipairs(N.Tarea.Medidas().cargas or {}) do medidos[x[1]] = true end
  local sin, con = {}, 0
  for _, n in ipairs(cargados) do
    if medidos[n] then con = con + 1 else sin[#sin + 1] = n end
  end
  print(format("CARGA paquetes que Alfa cargó: %d; medidos %d; sin medir: %s", #cargados, con, table.concat(sin, ", ")))
  REVISA(#cargados >= 6, "la escena cargó muy pocos paquetes para revisar (" .. #cargados .. ")")
  REVISA(#sin == 0, "paquetes que Alfa cargó sin medir lo que tardaron: " .. table.concat(sin, ", "))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
