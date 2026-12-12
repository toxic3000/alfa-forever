-- Serie 1.5.0, escenario 9: el presupuesto de rendimiento.
--
-- (La lectura de archivos al entrar, tope 120 ms, la mide tools/serie150.py con
-- tools/perfil.py: aquí no hay reloj de archivos.)
--   1. lo que carga al entrar: al entrar mismo, solo lo que siempre carga (los módulos sin
--      «LoadOnDemand») y el catálogo de guías; ningún paquete a pedido. Después, con calma
--      (sus relojes, unos segundos tras entrar), solo los que piden el mapa y el minimapa:
--      la red de viaje (Alfa_Viajes: salidas de zona y pines de viaje) y los puntos de
--      recolección (Alfa_Recoleccion_Nodos, a los 6 s). 1.5.0 (lo decidió el coordinador: el precio
--      de tener la guía lista, como la 1.4.6): la guía que Alfa elige al entrar, su paquete a los
--      3 s y los datos de Alfa (Alfa_Datos) a los 5 s, en ese orden y fuera de combate. Nunca los
--      otros pesados: los objetos de los datos, otros paquetes de guías, el inglés ni los consejos de
--      mazmorra. Senderos (el mapa a pie): solo el del continente donde estás, a los 8 s.
--      (1.5.8: y, pasada la entrada y la intro, el grafo de puertas de ese continente y la franja de la
--      caminata de la flecha: la flecha necesita su camino pronto tras entrar; ver el paso 1)
--      (Antes: nunca Alfa_Datos, sus
--      objetos, los paquetes de guías, el inglés ni los consejos de mazmorra;
--   2. evaluar una guía: menos de 98 000 instrucciones por vuelta (meta: 0,55 ms) (corre sola: tools/serie150.py la pone
--      primero, sin otras escenas a la vez);
--   3. días de juego simulados: ni los marcos ni los ganchos crecen de un día al siguiente
--      (lo que se llena hasta un tope, como la lista de lo que te dijo Lya, se deja llenar:
--      hasta 5 días; si al 5.º sigue creciendo, es una fuga).
-- Falla con HEAD (tools/falla_antes.py): al entrar cargaban Alfa_Codex, Alfa_QuestDB, Alfa_Nav... del motor.
local f = io.open("tools/banco/serie150_comun.lua", "rb") assert(loadstring(f:read("*a"), "@serie150_comun.lua"))() f:close()
local S = SERIE
S.Escenario(9, "presupuesto de rendimiento")
local TOPE_EVALUAR_MS = 0.55
-- 1.7.1: lo que falla es el trabajo, no el reloj. Con el WoW abierto, 10 corridas de la 1.7.0 daban de 0,43 a 0,62 ms y
-- 10 de la 1.7.1 de 0,45 a 0,70, y las dos hacen 95 535 instrucciones por vuelta: el tope en milisegundos fallaba por la
-- PC ocupada. El reloj solo falla si se va al doble (algo lento que no es código de Alfa: un recolector, el banco).
local TOPE_EVALUAR_INSTRUCCIONES = 98000
-- Los paquetes a pedido que sí pueden cargar unos segundos después de entrar (y por qué).
local A_PEDIDO_TRAS_ENTRAR = { Alfa_Viajes = "las salidas de zona y los pines de viaje del minimapa",
  Alfa_Recoleccion_Nodos = "los puntos de recolección del minimapa (a los 6 s)",
  Alfa_Datos = "los datos de Alfa de la guía elegida al entrar (a los 5 s)",
  -- 1.5.0 (Senderos, el mapa a pie propio): el del continente donde estás, a los 8 s (la
  -- flecha camina por él); uno solo, nunca los dos (abajo).
  Alfa_Senderos_Este = "el mapa a pie de los Reinos del Este, si estás ahí (a los 8 s)",
  Alfa_Senderos_Kalimdor = "el mapa a pie de Kalimdor, si estás ahí (a los 8 s)" }
-- (y el paquete de la guía elegida al entrar, a los 3 s: se agrega al saber cuál es)
-- Lo que hay justo al entrar (antes de correr un solo reloj).
local alEntrar
local rt = RUN_TIMERS
RUN_TIMERS = function(...)
  if not alEntrar then
    alEntrar = {}
    for n in pairs(LOADED) do alEntrar[n] = true end
  end
  return rt(...)
end

-- Los ganchos que se ponen (para ver si crecen día a día).
local ganchos = 0
local mt = getmetatable(CreateFrame("Frame"))
local indice0 = mt.__index
local hs
mt.__index = function(t, k)
  local v = indice0(t, k)
  if k == "HookScript" and type(v) == "function" then
    hs = hs or function(self, ...) ganchos = ganchos + 1 return v(self, ...) end
    return hs
  end
  return v
end
local hsf = hooksecurefunc
hooksecurefunc = function(...) ganchos = ganchos + 1 return hsf(...) end

PRUEBA_ENTRAR()
local N = AlfaNucleo
local G = rawget(_G, "AlfaGuia")
local AD = rawget(_G, "AlfaDatos")
local O = N.Ventana

PASO("1. lo que carga al entrar", function()
  RUN_TIMERS = rt
  REVISA(alEntrar, "no se vio la entrada")
  local justo, luego, mal = {}, {}, {}
  -- La guía elegida al entrar (como el juego): su paquete puede cargar tras entrar, y nada más.
  local elegida = G and G.Actual() and G.Ficha(G.Actual().id)
  REVISA(elegida and elegida.paquete, "al entrar Alfa no eligió la guía")
  if elegida and elegida.paquete then A_PEDIDO_TRAS_ENTRAR[elegida.paquete] = "la guía elegida al entrar (a los 3 s)" end
  -- 1.5.8 (integración; decisión del coordinador): la flecha NECESITA su camino pronto tras entrar (la queja
  -- de Toxic era esa: tras un /reload la flecha seguía 30 s la red de los bots, 8,5 veces la recta). Pasada la
  -- entrada y la intro (Senderos.lua, puedeCargar: 8 s tras entrar, nunca encima de una animación de Alfa ni
  -- en combate) y cada uno en su propio cuadro (el presupuesto por cuadro lo cuidan prueba_150_carga_entrada
  -- 2b y prueba_158_*), pueden cargar el grafo de puertas del continente donde estás (la forma de la ruta) y,
  -- además de la franja donde estás, la de la caminata de la flecha (su salida y su fin). Nada más del mapa a
  -- pie: ninguna otra franja, ni nada de otro continente.
  local Vj = N.Viaje
  local Sd = Vj and Vj._p and Vj._p.Senderos
  local AS = rawget(_G, "AlfaSenderos")
  local franjaOk = {}
  local function permitir(c, x, por)
    local k = c and x and Sd and Sd.FranjaDe and Sd.FranjaDe(c, x)
    local parte = k and AS and AS.PARTES and AS.PARTES[c] and AS.PARTES[c][k]
    if parte then franjaOk[parte[1]] = franjaOk[parte[1]] or por end
  end
  local pc, px = N.Cliente.PosicionJugador()
  permitir(pc, px, "donde estás")
  local g = Vj and Vj.CaminoFlecha and Vj.CaminoFlecha()
  if g and g.c then
    if g.pts and g.pts[1] then permitir(g.c, g.pts[1], "la salida de la caminata de la flecha") end
    permitir(g.c, g.tx, "el fin de la caminata de la flecha")
  end
  local puertas = pc and AS and AS.PUERTAS and AS.PUERTAS[pc]
  if puertas then A_PEDIDO_TRAS_ENTRAR[puertas] = "el grafo de puertas del mapa a pie donde estás: la forma de la ruta de la flecha (1.5.8)" end
  -- Cuándo: el paquete a los 3 s de entrar y los datos a los 5 s (los relojes de Rutas/Motor.lua;
  -- el banco corre los relojes sin esperar: se revisan sus segundos y el orden en que cargaron).
  REVISA(G.ENTRAR_S and G.ELEGIR_S and G.DATOS_S and G.ENTRAR_S + G.ELEGIR_S == 3 and G.ENTRAR_S + G.ELEGIR_S + G.DATOS_S == 5,
    "la guía y los datos al entrar no van a los 3 s y a los 5 s: " .. tostring(G.ENTRAR_S) .. "+" .. tostring(G.ELEGIR_S) .. "+" .. tostring(G.DATOS_S))
  local iPaq, iDatos
  for i, n in ipairs(SERIE.cargados or {}) do
    if elegida and n == elegida.paquete and not iPaq then iPaq = i end
    if n == "Alfa_Datos" and not iDatos then iDatos = i end
  end
  REVISA(not iDatos or (iPaq and iPaq < iDatos), "los datos de Alfa cargaron antes que el paquete de la guía")
  REVISA(#SERIE.pesadoEnCombate == 0, "algo cargó en plena pelea: " .. table.concat(SERIE.pesadoEnCombate, ", "))
  for n in pairs(LOADED) do
    local m = ADDON_META[n]
    local aPedido = m and m.LoadOnDemand == "1"
    if alEntrar and alEntrar[n] then
      justo[#justo + 1] = n
      if aPedido then mal[#mal + 1] = n .. " (al entrar mismo)" end
    else
      luego[#luego + 1] = n
      -- (1.5.7: el mapa a pie va en franjas, Alfa_Senderos_<continente>[_k]: la de donde estás)
      local franja = n:match("^(Alfa_Senderos_%a+)_%d+$")
      if aPedido and not A_PEDIDO_TRAS_ENTRAR[n] and not (franja and A_PEDIDO_TRAS_ENTRAR[franja]) then mal[#mal + 1] = n .. " (tras entrar)" end
    end
  end
  table.sort(justo) table.sort(luego)
  print("   al entrar: " .. table.concat(justo, ", "))
  print("   unos segundos después: " .. table.concat(luego, ", "))
  REVISA(#mal == 0, "cargó lo que es a pedido: " .. table.concat(mal, ", "))
  for _, n in ipairs({ "Alfa_Datos_Objetos", "Alfa_Datos_Botin", "Alfa_Guias_Horda_1", "Alfa_Guias_Alianza_1", "Alfa_Ingles", "Alfa_Mazmorras_Consejos" }) do
    REVISA(not LOADED[n], n .. " cargó al entrar")
  end
  REVISA(LOADED.Alfa_Guias, "el catálogo de guías (Alfa_Guias) no está al entrar")
  -- (1.5.7: en franjas: de un solo continente, y una sola franja, la de donde estás; 1.5.8: y la de la
  -- caminata de la flecha, arriba; el grafo de puertas no es una franja)
  local este, kal, franjas, otras = 0, 0, {}, {}
  for n in pairs(LOADED) do
    if n:find("^Alfa_Senderos_Este") then este = este + 1 end
    if n:find("^Alfa_Senderos_Kalimdor") then kal = kal + 1 end
    if n:find("^Alfa_Senderos_") and not n:find("_Puertas$") then
      franjas[#franjas + 1] = n .. (franjaOk[n] and (" (" .. franjaOk[n] .. ")") or "")
      if not franjaOk[n] then otras[#otras + 1] = n end
    end
  end
  table.sort(franjas)
  print("   franjas del mapa a pie: " .. table.concat(franjas, ", "))
  REVISA(not (este > 0 and kal > 0), "al entrar cargaron los dos mapas a pie (solo va el del continente donde estás)")
  REVISA(#otras == 0, string.format("al entrar cargaron %d franjas del mapa a pie que no son la de donde estás ni la de la caminata de la flecha: %s",
    #otras, table.concat(otras, ", ")))
  REVISA(#franjas <= 2, string.format("al entrar cargaron %d franjas del mapa a pie (van la de donde estás y la de la caminata de la flecha)", #franjas))
end)

PASO("2. evaluar una guía no hace más trabajo que antes", function()
  local s = G.Sugerencias(1)[1]
  REVISA(s and G.Abrir(s.id), "no se abrió la guía")
  REVISA(AD.Listo(), "sin datos de Alfa")
  local P = G._p
  -- (el reloj de verdad: el del banco da siempre 0)
  local dps = debugprofilestop
  debugprofilestop = function() return os.clock() * 1000 end
  P.Pedir(true)
  local m = P.medida
  -- (1.7.0: la mejor de 5 tandas de 60. Con la PC ocupada, una sola tanda de 300 daba de 0,48 a 0,71 ms con
  -- el mismo código, y la 1.6.1 daba lo mismo; un retroceso de verdad sube también la mejor tanda)
  local n, cada = 0, 999
  for _ = 1, 5 do
    local n0, ms0 = m.n, m.ms
    for _ = 1, 60 do P.Pedir(true) end
    local dn, dms = m.n - n0, m.ms - ms0
    n = n + dn
    if dn > 0 then cada = math.min(cada, dms / dn) end
  end
  debugprofilestop = dps
  -- cuánto trabajo es: una vuelta, contada de 100 en 100 instrucciones (da igual en cualquier PC)
  local cuenta, n1 = 0, m.n
  debug.sethook(function() cuenta = cuenta + 1 end, "", 100)
  for _ = 1, 60 do P.Pedir(true) end
  debug.sethook()
  local trabajo = m.n > n1 and cuenta * 100 / (m.n - n1) or math.huge
  print(("   %d vueltas, %.3f ms cada una (meta %.2f), %d instrucciones (tope %d)"):format(n, cada, TOPE_EVALUAR_MS, trabajo,
    TOPE_EVALUAR_INSTRUCCIONES))
  REVISA(n >= 300, "no se midieron las vueltas")
  REVISA(trabajo < TOPE_EVALUAR_INSTRUCCIONES, ("evaluar la guía cuesta %d instrucciones (tope %d)"):format(trabajo, TOPE_EVALUAR_INSTRUCCIONES))
  REVISA(cada < TOPE_EVALUAR_MS * 2, ("evaluar la guía cuesta %.3f ms (el doble de la meta, %.2f)"):format(cada, TOPE_EVALUAR_MS))
end)

-- Un día de juego: misiones, botín, peleas, zonas, la ventana, la flecha, el mapa y el chat.
local q = 50000
local function dia(d)
  for hora = 1, 6 do
    q = q + 1
    FIRE_EVENT("QUEST_ACCEPTED", q) FIRE_EVENT("QUEST_LOG_UPDATE")
    FIRE_EVENT("CHAT_MSG_LOOT", "Recibes botín: [Piel de jabalí].")
    FIRE_EVENT("BAG_UPDATE_DELAYED")
    S.Combate(true)
    for _ = 1, 3 do FIRE_EVENT("UNIT_HEALTH", "player") TIEMPO_CORTO(0.5) end
    S.Combate(false)
    FIRE_EVENT("QUEST_TURNED_IN", q, 100, 0)
    FIRE_EVENT("ZONE_CHANGED_NEW_AREA") FIRE_EVENT("ZONE_CHANGED")
    FIRE_EVENT("PLAYER_XP_UPDATE", "player")
    if hora == 2 then
      for _, k in ipairs({ "inicio", "rutas", "manada", "bolsas", "mundo", "lya" }) do O.Abrir(k) TIEMPO_CORTO(0.3) end
      O.Cerrar()
    end
    if hora == 3 then
      N.Viaje.Destino(1411, 40 + d, 50, "Prueba " .. d)
      for _ = 1, 3 do TIEMPO(1) end
      N.Viaje.Borrar()
    end
    if hora == 4 then
      if WorldMapFrame then WorldMapFrame:Show() TIEMPO_CORTO(0.5) WorldMapFrame:Hide() end
      FIRE_EVENT("MERCHANT_SHOW") TIEMPO(1) FIRE_EVENT("MERCHANT_CLOSED")
    end
    if hora == 5 then FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false) end
    TIEMPO(30)
  end
  collectgarbage("collect")
  return #ALL_FRAMES(), ganchos
end

-- BANCO_FUGAS=1: quién crea los marcos nuevos del tercer día (para buscar una fuga)
local origen
if os.getenv("BANCO_FUGAS") then
  local n0 = 0
  local function quien()
    local out = {}
    for l in debug.traceback("", 3):gmatch("[^\n]+") do
      if l:find("Alfa", 1, true) and not l:find("serie150", 1, true) then out[#out + 1] = l:gsub("^%s+", "") if #out >= 4 then break end end
    end
    return table.concat(out, " < ")
  end
  local cf = CreateFrame
  CreateFrame = function(...) local f = cf(...) if origen then origen[#origen + 1] = "marco " .. quien() end return f end
  local mt2 = getmetatable(cf("Frame"))
  local i0 = mt2.__index
  mt2.__index = function(t, k)
    local v = i0(t, k)
    if origen and (k == "CreateTexture" or k == "CreateFontString" or k == "CreateLine" or k == "CreateMaskTexture") and type(v) == "function" then
      return function(self, ...) origen[#origen + 1] = k .. " " .. quien() return v(self, ...) end
    end
    return v
  end
end

PASO("3. días de juego: ni marcos ni ganchos crecen", function()
  local m = {}
  local DIAS = 5
  local d = 0
  while d < DIAS do
    d = d + 1
    if os.getenv("BANCO_FUGAS") and d >= 3 then origen = {} end
    local fr, gh = dia(d)
    if origen then
      local cuenta = {}
      for _, o in ipairs(origen) do cuenta[o] = (cuenta[o] or 0) + 1 end
      local l = {}
      for o, c in pairs(cuenta) do l[#l + 1] = { o, c } end
      table.sort(l, function(a, b) return a[2] > b[2] end)
      for i = 1, math.min(#l, 25) do print(("   FUGA %3d %s"):format(l[i][2], l[i][1]:sub(1, 400))) end
      origen = nil
    end
    m[d] = { fr, gh }
    print(("   día %d: %d marcos, %d ganchos"):format(d, fr, gh))
    -- (al menos tres días; desde el 3.º, un día que no crece cierra la cuenta)
    if d >= 3 and fr <= m[d - 1][1] and gh <= m[d - 1][2] then break end
  end
  REVISA(m[d][1] <= m[d - 1][1], ("los marcos crecen cada día hasta el %d.º: %d -> %d"):format(d, m[d - 1][1], m[d][1]))
  REVISA(m[d][2] <= m[d - 1][2], ("los ganchos crecen cada día hasta el %d.º: %d -> %d"):format(d, m[d - 1][2], m[d][2]))
  REVISA(#S.bloqueos == 0, "bloqueos: " .. table.concat(S.bloqueos, "; "))
end)

S.Fin()
