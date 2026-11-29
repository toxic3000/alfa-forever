-- Prueba de la 1.5.0, paquete 3 (datos): lo que AlfaDatos gana para dejar las
-- bases del motor (Codex, ItemDB, Dungeons) en la Enciclopedia, Mazmorras y Builds.
--
--   Mazmorras  AD.Mazmorra: entradas (areatrigger), jefes del encuentro en orden,
--              sus misiones; AD.MazmorraDeEncuentro, AD.EntradaMazmorra.
--   R31        AD.Pesca(área): lo que se pesca y el nivel que pide.
--   C21        AD.Pool(ref): «uno de estos» (las vetas que comparten lugar).
--   C22        las alturas dentro de una instancia y el piso que dice AD.PisoDe.
--   Catálogo   Alfa_Datos_Objetos a pedido: AD.Objeto (grupo, estadísticas, hechizo
--              que enseña), AD.FuentesDe (todas las fuentes), AD.Receta.
--   Misiones   recompensas, dinero, xp; el lado de cada PNJ.
--   Nombres    siempre del juego: el globo de la criatura (C_TooltipInfo), sin
--              paquetes de nombres; la cola de PNJ va de a pocos.
PRUEBA_AREA("1.5.0 datos: la API de AlfaDatos")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local AD = rawget(_G, "AlfaDatos")

-- El juego pasa los puntos del mundo a mapas: aquí, el continente 0 a Páramos de
-- Poniente (1436) y el mapa 36 (las Minas) a sus dos pisos según la x.
local real = C_Map.GetMapPosFromWorldPos
local function V2(x, y) return { x = x, y = y, GetXY = function(s) return s.x, s.y end } end
C_Map.GetMapPosFromWorldPos = function(c, p, piso)
  local x, y = p:GetXY()
  if c == 0 then return 1436, V2(0.5, 0.5) end
  if c == 36 then return piso or 291, V2(0.4, 0.6) end
  return nil
end

PASO("las mazmorras salen de los datos propios (entrada, jefes, misiones)", function()
  REVISA(AD and AD.Cargar and AD.Cargar(), "no cargó Alfa_Datos: " .. tostring(AD and AD.Motivo and AD.Motivo()))
  REVISA(type(AD.Mazmorra) == "function", "no hay AD.Mazmorra")
  local m = AD.Mazmorra(36)
  REVISA(m and m.tipo == "dungeon" and (m.min or 0) > 10 and (m.max or 0) > m.min, "las Minas no traen tipo ni niveles")
  REVISA(m and m.entradas[1] and m.entradas[1].c == 0 and m.entradas[1].map == 1436, "la entrada de las Minas no cae en Páramos de Poniente")
  REVISA(m and #m.jefes >= 6 and m.jefes[1].npc == 644 and m.jefes[1].encuentro == 161, "los jefes no vienen en orden con su encuentro (Rhahk'Zor primero)")
  local con214 = false
  for _, q in ipairs(m and m.misiones or {}) do if q == 214 then con214 = true end end
  REVISA(con214, "la misión de los pañuelos (214) no está entre las de las Minas")
  REVISA(AD.MazmorraDeEncuentro(161) == 36, "el encuentro 161 no dice que es de las Minas")
  local e = AD.EntradaMazmorra(36)
  REVISA(e and e.map == 1436 and e.x == 50, "AD.EntradaMazmorra no da la entrada en su mapa")
  local banda = AD.Mazmorra(409)
  REVISA(banda and banda.tipo == "raid", "el Núcleo de Magma no es una banda")
  local lista = AD.Mazmorras()
  REVISA(#lista >= 25, "AD.Mazmorras trae muy pocas: " .. #lista)
end)

PASO("R31: lo que se pesca en una zona", function()
  local p = AD.Pesca(40)
  REVISA(p and p.objetos and #p.objetos >= 5, "Páramos de Poniente (40) no tiene pesca")
  REVISA(p and p.objetos[1].pct >= p.objetos[#p.objetos].pct, "la pesca no va de más probable a menos")
end)

PASO("C21: los que salen «uno de estos»", function()
  local p = AD.Pool(-3707)
  REVISA(p and p.tope >= 1 and #p.miembros >= 2, "el pool de -3707 no trae a sus compañeros")
  local otro = false
  for _, r in ipairs(p and p.miembros or {}) do if r == -3706 then otro = true end end
  REVISA(otro, "-3706 no sale como «uno de estos» con -3707")
  REVISA(AD.Pool(644) == nil, "un jefe sin pool sale como pool")
end)

PASO("objetos del mundo: qué es cada uno", function()
  REVISA(AD.ObjetoMundoInfo(1731) and AD.ObjetoMundoInfo(1731).clase == "mineral", "una veta de cobre no es mineral")
  REVISA(AD.ObjetoMundoInfo(1617) and AD.ObjetoMundoInfo(1617).clase == "hierba", "la hojaplata no es hierba")
  REVISA(AD.ObjetoMundoInfo(180655) and AD.ObjetoMundoInfo(180655).clase == "pesca", "los restos flotantes no son pesca")
  REVISA(AD.ObjetoMundoInfo(2843) and AD.ObjetoMundoInfo(2843).clase == "cofre", "un cofre maltrecho no es cofre")
end)

PASO("C22: dentro de una instancia, la altura y el piso", function()
  local w = AD.Mundo(644)
  REVISA(w[1] and w[1].z, "Rhahk'Zor (dentro de las Minas) no trae su altura")
  AD.PisoDe = function(c, z) if c == 36 and z and z > 40 then return 292 end return nil end
  if AD.OlvidarCache then AD.OlvidarCache() end
  local l = AD.Lugares(644)
  REVISA(l[1] and l[1].map == 292, "el piso que dice la altura no se usó: " .. tostring(l[1] and l[1].map))
  AD.PisoDe = nil
end)

PASO("misiones con recompensas y PNJ con su lado", function()
  local q = AD.Mision(7)
  REVISA(q and q.dinero == 25 and q.xp == 170, "la misión 7 no trae su dinero ni su experiencia")
  local q2 = AD.Mision(214)
  REVISA(q2 and #q2.elegir == 3 and q2.elegir[1].id == 2074, "los pañuelos no traen sus recompensas a elegir")
  REVISA(q2 and q2.rep[1] and q2.rep[1].faccion == 72, "los pañuelos no dan reputación con Ventormenta")
  REVISA(AD.Info(68) and AD.Info(68).lado == "A", "la guardia de Ventormenta no es de la Alianza")
end)

PASO("el catálogo de objetos va aparte y a pedido", function()
  REVISA(type(AD.CargarObjetos) == "function" and AD.CargarObjetos(), "no cargó Alfa_Datos_Objetos: " .. tostring(AD.MotivoObjetos and AD.MotivoObjetos()))
  local brida = AD.Objeto(2414)
  REVISA(brida and brida.grupo == "mount" and brida.hechizo == 472, "la brida pinta no es una montura")
  local ardilla = AD.Objeto(4401)
  REVISA(ardilla and ardilla.grupo == "pet", "la ardilla mecánica no es una mascota")
  local patron = AD.Objeto(6271)
  REVISA(patron and patron.grupo == "recipe" and patron.hechizo == 7629 and patron.oficio == 197, "el patrón no dice qué enseña ni de qué oficio es")
  local armadura = AD.Objeto(10399)
  REVISA(armadura and armadura.inv == 5 and armadura.calidad == 3 and armadura.stats.armor and armadura.stats.sta == 11,
    "la armadura no trae ranura, calidad ni estadísticas")
  local f = AD.FuentesDe(10399)
  REVISA(f and f.pnj[1] and f.pnj[1].id == 639 and f.pnj[1].pct == 20, "la armadura no dice que la suelta VanCleef")
  local lino = AD.FuentesDe(2589)
  REVISA(lino and #lino.pnj > 5, "el paño de lino no trae a quién lo suelta")
  local malaquita = AD.FuentesDe(774)
  REVISA(malaquita and #malaquita.dentro > 0 and malaquita.dentro[1].pct >= 50, "la malaquita no dice en qué contenedor está")
  local venda = AD.Receta(3275)
  REVISA(venda and venda.objeto == 1251 and venda.oficio == 129 and venda.reactivos[1] and venda.reactivos[1].id == 2589,
    "la venda de lino no sale como receta de primeros auxilios con paño de lino")
  REVISA(AD.CuantosObjetos() > 15000, "el catálogo trae muy pocos objetos: " .. AD.CuantosObjetos())
end)

PASO("los nombres de los PNJ vienen del juego (sin paquete de nombres)", function()
  local preguntas = 0
  C_TooltipInfo = { GetHyperlink = function(enlace)
    preguntas = preguntas + 1
    local id = tonumber(enlace:match("Creature%-0%-0%-0%-0%-(%d+)%-"))
    if id == 644 then return { lines = { { leftText = "Rhahk'Zor" } } } end
    return { lines = {} }
  end }
  REVISA(AD.Nombre("pnj", 644) == "Rhahk'Zor", "el nombre de Rhahk'Zor no salió del globo del juego")
  local llegaron = {}
  AD.AlNombre(function(tipo, id, nombre) llegaron[id] = nombre end)
  -- 30 que el juego aún no conoce: se preguntan de a pocos por segundo.
  preguntas = 0
  for i = 1, 30 do AD.PedirNombre("pnj", 5000 + i) end
  TIEMPO_CORTO(0.6)
  RUN_TIMERS(1)
  REVISA(preguntas <= (AD.PNJ_POR_SEGUNDO or 8) * 2 + 2, "se le preguntó al juego por demasiados PNJ de golpe: " .. preguntas)
  REVISA(AD.NombrePendiente("pnj", 5001), "el que no contestó no queda pendiente")
  C_TooltipInfo = nil
end)

C_Map.GetMapPosFromWorldPos = real
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
