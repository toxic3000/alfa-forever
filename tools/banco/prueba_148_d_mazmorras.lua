-- Prueba de la 1.4.8, paquete D: Mazmorras.
--
--   Equipo  «Lo que me sirve» y la flecha de mejora piden a N.Equipo (Alfa -
--           Builds), no al Gear del motor; sin N.Equipo no truena.
--   R38     Lo aprendido de los jefes (jefesNpc) se repasa: los datos mandan.
--   C42     «Cargando…» con tiempo límite y un reintento.
--   C43     Alas que comparten mapa de instancia: se separan por el plano.
--   C44     El límite de instancias con la huella del GUID (zoneUID).
--   C45     Los intentos sobreviven a un /reload y se cuentan por encuentro.
--   U54     El mapa vacío con «Ver la que te toca», «Llévame a la entrada», «Ver su camino».
--   O55     Brújula: el giro cada 0,2 s y el repintado completo cada 2 s.
--   U26     Lo pedido en combate se hace al terminar la pelea.
PRUEBA_AREA("1.4.8 mazmorras (paquete D)")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local Mz = NS_OF("Alfa_Mazmorras")
local D, Md, Bj, Pj, Iv, Cr, P, V = Mz.D, Mz.MapaDentro, Mz.Brujula, Mz.PinJefe, Mz.Intentos, Mz.Crono, Mz.P, Mz.V
local AD = rawget(_G, "AlfaDatos")
N.Set(D.ID, "historia", false)

---------------------------------------------------------------------------
PASO("Equipo: «Lo que me sirve» y la mejora salen de N.Equipo", function()
  local antes = N.Equipo
  local G0 = Alfa.Gear
  -- El Gear del motor diría siempre que sí: si se le pregunta a él, la prueba lo ve.
  Alfa.Gear = { GetItemInfo = function() return { class = 4, subclass = 4, inv = 5, stats = {} } end,
    Usability = function() return true end, ScoreItem = function() return 10 end, GetPlayer = function() return { class = "WARRIOR", level = 30 } end,
    IsUpgrade = function() return true, 5, 50 end, IsEnabled = function() return true end, CompareToEquipped = function() return {} end, PROFICIENCY = {} }
  local llevar = { [1] = true, [2] = true, [3] = true, [4] = true } -- guerrero: tela a placas
  local items = {
    [70001] = { id = 70001, inv = 5, clase = 4, subclase = 4, nivelMin = 25, stats = { str = 5 } }, -- placas
    [70002] = { id = 70002, inv = 5, clase = 4, subclase = 3, nivelMin = 25, stats = { str = 5 } }, -- malla
    [70003] = { id = 70003, inv = 2, clase = 4, subclase = 0, nivelMin = 25, stats = { sta = 3 } }, -- cuello
  }
  local nivel = 30
  local pregunto = {}
  N.Equipo = {
    Activo = function() return true end,
    Jugador = function() return { clase = "WARRIOR", nivel = nivel } end,
    Info = function(x) pregunto.info = true return items[tonumber(x) or tonumber(tostring(x):match("item:(%d+)"))] end,
    Usable = function() return true, nil, 25 end,
    PuedeLlevar = function(clase, c, s) return c == 4 and llevar[s] == true end,
    Puntuar = function() return 4 end,
    -- (1.9.9: la cuenta es una sola, N.Equipo.QueMejora)
    QueMejora = function(l)
      pregunto.mejora = true
      if tostring(l):find("70002") then return { usable = true, mejora = true, gana = true, delta = 3, pct = 12, nivelMin = 25 } end
      return { usable = true, mejora = false, gana = true, luego = nivel < 40, delta = 2, pct = 8, nivelMin = 40 }
    end,
  }
  REVISA(D.MeSirve(70001) == false, "a nivel 30 las placas «te sirven» (el guerrero lleva malla hasta el 40)")
  REVISA(D.MeSirve(70002) == true, "a nivel 30 la malla no «te sirve»")
  REVISA(D.MeSirve(70003) == true, "un collar no «te sirve»")
  nivel = 45
  REVISA(D.MeSirve(70001) == true, "a nivel 45 las placas no «te sirven»")
  REVISA(D.MeSirve(70002) == false, "a nivel 45 la malla todavía «te sirve»")
  REVISA(pregunto.info, "no le preguntó a N.Equipo")
  local up, pct = D.Mejora(70002)
  REVISA(up == true and pct == 12, "la mejora no salió de N.Equipo: " .. tostring(up) .. " " .. tostring(pct))
  nivel = 30
  local up2, pct2, desde = D.Mejora(70001)
  REVISA(up2 == false and pct2 == 8 and desde == 40, "«servirá a nivel 40» no salió: " .. tostring(pct2) .. " " .. tostring(desde))
  N.Equipo = nil
  local ok, r = pcall(D.MeSirve, 70001)
  REVISA(ok and r == nil, "sin N.Equipo (Builds apagado) «Lo que me sirve» truena o inventa: " .. tostring(r))
  ok, r = pcall(D.Mejora, 70001)
  REVISA(ok and r == false, "sin N.Equipo la mejora truena o inventa: " .. tostring(r))
  local ok2, o = pcall(D.Objeto, { id = 70001 })
  REVISA(ok2 and type(o) == "table" and o.nombre, "D.Objeto truena: " .. tostring(o))
  N.Equipo, Alfa.Gear = antes, G0
end)

---------------------------------------------------------------------------
PASO("R38: lo aprendido que contradice los datos se olvida", function()
  REVISA(AD and AD.Cargar and AD.Cargar(), "no cargan los datos de Alfa")
  local t = N.Datos(D.ID)
  -- (1.4.9, C46: los nombres van por idioma: Pj.Nombres())
  t.jefesNpc = t.jefesNpc or {}
  local nm = Pj.Nombres()
  t.jefesNpc[167] = 4444        -- un ayudante (los datos dicen VanCleef, 639)
  t.jefesNpc[9997] = 777        -- un jefe que los datos no conocen: se queda
  t.jefesNpc[9996] = "basura"   -- no es un PNJ
  nm["pirata defias"] = 4444
  nm["rey escondido"] = 777
  local n = Pj.Validar()
  REVISA(t.jefesNpc[167] == nil, "el ayudante aprendido sigue como jefe del encuentro 167")
  REVISA(t.jefesNpc[9996] == nil, "un valor que no es PNJ sigue guardado")
  REVISA(t.jefesNpc[9997] == 777, "se borró lo aprendido que los datos no contradicen")
  REVISA(nm["pirata defias"] == nil, "el nombre que apuntaba al ayudante sigue")
  REVISA(nm["rey escondido"] == 777, "se borró un nombre bueno")
  REVISA(n == 3, "no dijo cuántos olvidó: " .. tostring(n))
  -- Y al leer: lo que no coincide se va solo.
  t.jefesNpc[167] = 4444
  local npc, de = Pj.Npc({ dungeon = 167 })
  REVISA(npc == 639 and de == "datos" and t.jefesNpc[167] == nil, "Pj.Npc no limpió lo aprendido mal: " .. tostring(t.jefesNpc[167]))
  t.jefesNpc[9997], nm["rey escondido"] = nil, nil
end)

---------------------------------------------------------------------------
PASO("C42: «Cargando…» no se queda para siempre", function()
  local esperando, fallidos = Pj.Esperando()
  local CI = C_Item or {}
  local pedir, pedidas = CI.RequestLoadItemDataByID, 0
  CI.RequestLoadItemDataByID = function() pedidas = pedidas + 1 end
  local ahora = GetTime()
  esperando[990001] = { t = ahora - (Pj.ESPERA + 1), veces = 1 }
  esperando[990002] = { t = ahora, veces = 1 } -- recién pedido: espera
  Pj.RevisarEspera()
  REVISA(pedidas == 1 and esperando[990001] and esperando[990001].veces == 2, "no lo volvió a pedir una vez: " .. pedidas)
  REVISA(esperando[990002] and esperando[990002].veces == 1, "pidió otra vez lo recién pedido")
  esperando[990001].t = ahora - (Pj.ESPERA + 1)
  Pj.RevisarEspera()
  REVISA(esperando[990001] == nil and fallidos[990001] == true, "tras el reintento sigue «Cargando…» en vez de decir que el juego no lo conoce")
  REVISA(pedidas == 1, "pidió una tercera vez")
  esperando[990002], fallidos[990001] = nil, nil
  CI.RequestLoadItemDataByID = pedir
end)

---------------------------------------------------------------------------
PASO("C43: dos alas en el mismo mapa de instancia", function()
  local d = N.Datos(D.ID)
  d.entradas = d.entradas or {}
  local guardadas = { a = d.entradas["ala-prueba-a"], b = d.entradas["ala-prueba-b"] }
  d.entradas["ala-prueba-a"] = { mapa = 7189, nombre = "Ala A" }
  d.entradas["ala-prueba-b"] = { mapa = 7189, nombre = "Ala B" }
  local real = { Jefes = D.Jefes, inst = IsInInstance, mapa = N.Cliente.MapaInstancia, best = C_Map.GetBestMapForUnit }
  local CEJ = C_EncounterJournal or {}
  C_EncounterJournal = CEJ
  local enMapa, ej = CEJ.GetEncountersOnMap, rawget(_G, "EJ_GetEncounterInfo")
  D.Jefes = function(k)
    if k == "ala-prueba-a" then return { { id = "a1", encuentro = 7101 } } end
    if k == "ala-prueba-b" then return { { id = "b1", encuentro = 7102 } } end
    return real.Jefes(k)
  end
  IsInInstance = function() return true, "party" end
  N.Cliente.MapaInstancia = function() return 7189 end
  local plano = 7300
  C_Map.GetBestMapForUnit = function() return plano end
  CEJ.GetEncountersOnMap = function(m)
    if m == 7300 then return { { encounterID = 81 } } end
    if m == 7301 then return { { encounterID = 82 } } end
    return {}
  end
  EJ_GetEncounterInfo = function(id)
    if id == 81 then return "Jefe A", "", id, 0, "", 0, 7101, 7300 end
    if id == 82 then return "Jefe B", "", id, 0, "", 0, 7102, 7301 end
  end
  REVISA(D.MazmorraActual() == "ala-prueba-a", "en el plano del ala A dice otra: " .. tostring(D.MazmorraActual()))
  plano = 7301
  REVISA(D.MazmorraActual() == "ala-prueba-b", "en el plano del ala B dice otra: " .. tostring(D.MazmorraActual()))
  -- Sin jefes en el plano: lo aprendido al vencer a uno.
  plano = 7302
  D.AprenderAla("ala-prueba-b")
  REVISA(D.MazmorraActual() == "ala-prueba-b", "no recuerda en qué ala estaba el plano 7302: " .. tostring(D.MazmorraActual()))
  d.alas[7302] = nil
  d.entradas["ala-prueba-a"], d.entradas["ala-prueba-b"] = guardadas.a, guardadas.b
  D.Jefes, IsInInstance, N.Cliente.MapaInstancia, C_Map.GetBestMapForUnit = real.Jefes, real.inst, real.mapa, real.best
  CEJ.GetEncountersOnMap, EJ_GetEncounterInfo = enMapa, ej
end)

---------------------------------------------------------------------------
PASO("C44: el límite por hora con la huella de la instancia", function()
  local c = N.Datos(D.ID)
  local horas0, reinicio0 = c.horas, c.reinicio
  c.horas, c.reinicio = {}, nil
  local function guid(zona) return "Creature-0-4378-7189-" .. zona .. "-1234-0000ABCDEF" end
  Cr.ContarEntrada(7189)
  Cr.Huella(guid(555))
  REVISA(#c.horas == 1 and c.horas[1].h ~= nil, "la primera entrada no guardó su huella")
  -- Vuelves al mismo mapa, pero el grupo la reinició sin que vieras el aviso: es otra copia.
  Cr.ContarEntrada(7189)
  REVISA(#c.horas == 1, "volver a entrar contó otra antes de ver la copia")
  Cr.Huella(guid(777))
  REVISA(#c.horas == 2, "otra copia del mismo mapa no contó una hora más: " .. #c.horas)
  -- El aviso de reinicio dice «nueva», pero la copia es la misma: no cuenta.
  c.reinicio = D.Ahora() + 1
  NOW = NOW + 5
  Cr.ContarEntrada(7189)
  REVISA(#c.horas == 3, "tras el aviso de reinicio no contó la entrada")
  Cr.Huella(guid(777))
  REVISA(#c.horas == 2, "la misma copia contó dos veces: " .. #c.horas)
  -- Un GUID secreto o de jugador no cuenta.
  Cr.visita = { e = c.horas[2], nueva = false }
  REVISA(Cr.Huella(SECRETO(guid(999))) == false and Cr.Huella("Player-4378-0ABC") == false, "un GUID secreto o de jugador movió la cuenta")
  REVISA(#c.horas == 2, "un GUID que no sirve movió la cuenta")
  Cr.visita = nil
  c.horas, c.reinicio = horas0 or {}, reinicio0
end)

---------------------------------------------------------------------------
PASO("C45: los intentos sobreviven a un /reload, por encuentro", function()
  local KEY = "prueba-148"
  local real = { Jefes = D.Jefes, Actual = D.MazmorraActual }
  D.Jefes = function(k)
    if k == KEY then return { { id = "j1", indice = 1, nombre = "Jefe Uno", encuentro = 167 }, { id = "j9", indice = 2, nombre = "Jefe Nueve", encuentro = 168 } } end
    return real.Jefes(k)
  end
  D.MazmorraActual = function() return KEY end
  local p = N.DatosPersonaje(D.ID)
  p.vueltaIntentos = nil
  local h = p.intentos or {}
  p.intentos = h
  h[KEY .. ":j9"] = { victorias = 2, caidas = 5 } -- de antes de la 1.4.8
  Iv.Fin(167, "Jefe Uno", false)
  Iv.Fin(167, "Jefe Uno", false)
  REVISA(Iv.EnVuelta(KEY, "j1") == 2, "no lleva la cuenta: " .. tostring(Iv.EnVuelta(KEY, "j1")))
  -- (1.5.7, P1: las caídas de la vuelta viven en LA vuelta, Vuelta.lua: p.vuelta.caidas)
  local v = p.vuelta
  REVISA(type(v) == "table" and v.key == KEY and type(v.caidas) == "table" and v.caidas["e167"] == 2, "la vuelta no se guarda en los datos del personaje (se pierde con /reload)")
  REVISA(h[KEY .. ":e167"] and h[KEY .. ":e167"].caidas == 2, "el historial no va por encuentro")
  local x = Iv.Historial(KEY, "j9")
  REVISA(x and x.caidas == 5 and h[KEY .. ":e168"] == x and h[KEY .. ":j9"] == nil, "el historial viejo no pasó a la clave por encuentro")
  local r = Iv.Fin(167, "Jefe Uno", true)
  REVISA(r and r.intento == 3 and Iv.EnVuelta(KEY, "j1") == 0, "al vencerlo al tercer intento no cerró la cuenta")
  h[KEY .. ":e167"], h[KEY .. ":e168"], p.vueltaIntentos, p.vuelta = nil, nil, nil, nil
  D.Jefes, D.MazmorraActual = real.Jefes, real.Actual
end)

---------------------------------------------------------------------------
PASO("U54: el mapa vacío no se queda sin salida", function()
  local rec = V.Recomendada
  V.Recomendada = function() return { key = "deadmines", nombre = "Minas" } end
  local a, b = Md.AccionesVacio({ dentro = false })
  REVISA(a and a.texto == "Ver la que te toca" and type(a.alClic) == "function", "fuera de una mazmorra no ofrece «Ver la que te toca»")
  REVISA(b and b.texto == "Llévame a la entrada" and type(b.alClic) == "function", "no ofrece «Llévame a la entrada»")
  local c = Md.AccionesVacio({ dentro = true, key = "deadmines" })
  -- (1.5.7, plano H1: el mismo nombre que en la tarjeta de entrada)
  REVISA(c and c.texto == "Ver sus jefes", "dentro sin plano no ofrece «Ver sus jefes»")
  REVISA(Md.AccionesVacio({ dentro = true, key = "deadmines", arte = {} }) == nil, "con plano también salen botones de mapa vacío")
  -- En la ventana de verdad (fuera de una mazmorra).
  local inst = IsInInstance
  IsInInstance = function() return false end
  Md.Abrir()
  TIEMPO(1)
  local v = Md.Ventana()
  local hallado
  local function buscar(f)
    for _, ch in ipairs({ f:GetChildren() }) do
      local t = ch.Texto and ch.Texto.GetText and ch.Texto:GetText()
      if t == "Ver la que te toca" and ch:IsShown() then hallado = ch end
      if not hallado then buscar(ch) end
    end
  end
  if v then buscar(v) end
  REVISA(hallado ~= nil, "el mapa vacío no muestra el botón «Ver la que te toca»")
  if hallado then REVISA(not (hallado.Texto.IsTruncated and hallado.Texto:IsTruncated()), "«Ver la que te toca» se corta") end
  if v then v:Cerrar() end
  IsInInstance = inst
  V.Recomendada = rec
end)

---------------------------------------------------------------------------
PASO("O55: la brújula gira cada 0,2 s y repinta todo cada 2 s", function()
  local real = { Leer = Md.Leer, BjLeer = Bj.Leer, cara = rawget(_G, "GetPlayerFacing") }
  N.Set(D.ID, "brujula", true)
  Md.Leer = function() return { dentro = true, key = "deadmines", mapa = 9102, ver = 9102, pisos = {} } end
  local lecturas = 0
  Bj.Leer = function() lecturas = lecturas + 1 return { real = true, ang = 1.0, cara = 0.5, flecha = 0.5, texto = "Sigue la flecha.", nombre = "Jefe" } end
  local cara = 0.5
  GetPlayerFacing = function() return cara end
  -- El reloj de Alfa a mano: 0,1 s por tic, como en el juego.
  BANCO_RELOJ_REAL = true
  local function correr(seg)
    for _ = 1, math.floor(seg / 0.1 + 0.5) do NOW = NOW + 0.1 FIRE(N.Reloj.marco, "OnUpdate", 0.1) end
  end
  Bj.Pintar()
  RUN_TIMERS(3) -- (1.7.9, 22: la primera pintura va en tres cuadros)
  REVISA(Bj.Visible(), "no salió la brújula")
  correr(0.6) -- (el repintado que pidió el ajuste de arriba)
  N.Quitar("mazmorras.brujula")
  Bj.Pintar()
  lecturas = 0
  cara = 0.8
  correr(1)
  REVISA(lecturas == 0, "en 1 s repintó todo " .. lecturas .. " veces (antes, cada 0,2 s)")
  local r = Bj.Placa().r
  REVISA(r and math.abs((r.flecha or 0) - (1.0 - 0.8)) < 0.001, "la flecha no giró contigo: " .. tostring(r and r.flecha))
  correr(1.5)
  REVISA(lecturas >= 1 and lecturas <= 2, "en 2 s no repintó una vez: " .. lecturas)
  BANCO_RELOJ_REAL = nil
  Md.Leer, Bj.Leer, GetPlayerFacing = real.Leer, real.BjLeer, real.cara
  Md.Leer = real.Leer
  Bj.Pintar()
  REVISA(not N.HayTarea("mazmorras.brujulaGiro") and not N.HayTarea("mazmorras.brujula"), "fuera de la mazmorra siguen las tareas de la brújula")
end)

---------------------------------------------------------------------------
PASO("U26: «Prepárame» en combate se hace al terminar la pelea", function()
  -- Puente 1.5.0 (R42): «Prepárame» ya no es la guía del motor (Dungeons.PickUp)
  -- sino un plan de Alfa (AlfaPlanes.Recibir): se cuenta cuántos arma.
  local Pl = rawget(_G, "AlfaPlanes")
  if type(Pl) ~= "table" then Pl = {} AlfaPlanes = Pl end
  local real = { rec = Pl.Recibir, seg = Pl.Seguir, est = P.Estado, combate = InCombatLockdown }
  local avisos = {}
  local aviso = K.Aviso
  K.Aviso = function(o) avisos[#avisos + 1] = o.titulo return aviso(o) end
  local enCombate = true
  InCombatLockdown = function() return enCombate end
  local pedidos = 0
  Pl.Recibir = function(nombre, metas) pedidos = pedidos + 1 return { id = "p-prueba", nombre = nombre, metas = metas } end
  Pl.Seguir = function() end
  P.Estado = function() return { recoger = { { quest = { id = 214, title = "Pañuelos rojos de seda" },
    giver = { kind = "npc", id = 820, name = "Exploradora Riell", map = 1436, x = 56, y = 47 }, pre = {} } },
    esperan = {}, listas = 0, llevas = 0, lista = {} } end
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  P.Preparar("deadmines")
  REVISA(avisos[#avisos] == "Lo hago en cuanto termine la pelea.", "en combate no dijo que lo hace al terminar: " .. tostring(avisos[#avisos]))
  REVISA(pedidos == 0, "armó la ruta en plena pelea")
  enCombate = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  RUN_TIMERS(3)
  REVISA(pedidos == 1, "al terminar la pelea no armó la ruta: " .. pedidos)
  Pl.Recibir, Pl.Seguir, P.Estado, InCombatLockdown, K.Aviso = real.rec, real.seg, real.est, real.combate, aviso
  if P.Olvidar then P.Olvidar() end
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
