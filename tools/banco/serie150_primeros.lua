-- Serie 1.5.0, escenario 2: un personaje nuevo, sus primeros 15 minutos.
--
-- Cuenta nueva y personaje de nivel 1 (BANCO_RAZA: Human de la Alianza u Orc de la Horda;
-- tools/serie150.py corre las dos). Lo que vive el jugador, en orden:
--   1. entra: silencio mientras entra (ningún aviso suelto antes de la bienvenida);
--   2. la bienvenida: la intro del lobo y el asistente; lo recorre con «Siguiente» hasta «Listo»;
--   3. «Subir de nivel» le ofrece la guía de SU raza (no la de otra) y la sigue con un clic;
--   4. hace las primeras misiones con el rastreador: la flecha apunta al PNJ que da la misión
--      y luego al que la recibe; el rastreador dice el paso de ahora;
--   5. sube a nivel 2: sale la tarjeta «¡Nivel 2!»;
--   6. en todo ese rato, como mucho 12 cosas encima (avisos, Lya sola y anuncios), sin errores.
-- Falla con HEAD (tools/falla_antes.py): al seguir la guía, la flecha del primer paso no salía (los datos llegaban después).
local f = io.open("tools/banco/serie150_comun.lua", "rb") assert(loadstring(f:read("*a"), "@serie150_comun.lua"))() f:close()
local S = SERIE
local RAZA = os.getenv("BANCO_RAZA") or "Human"
local DEF = ({ Human = { "Human", 1, "Alliance", 0, -8949.9, -132.5, "a/humano/" }, Orc = { "Orc", 2, "Horde", 1, -618.5, -4251.7, "h/orco/" } })[RAZA]
S.Escenario(2, "primeros 15 minutos, " .. RAZA)
local TOPE = 12
local N = AlfaNucleo
local K = N.Kit
local G = rawget(_G, "AlfaGuia")
local AD = rawget(_G, "AlfaDatos")

-- Una cuenta y un personaje nuevos de verdad (sin variables guardadas: el banco empieza vacío).
local nivel, X = 1, 0
UnitLevel = function(u) return nivel end
UnitEffectiveLevel = UnitLevel
UnitXP = function() return X end
UnitXPMax = function() return 400 end
UnitRace = function() return DEF[1], DEF[1], DEF[2] end
UnitFactionGroup = function() return DEF[3], DEF[3] end
UnitClass = function() return "Guerrero", "WARRIOR", 1 end
GetMoney = function() return 0 end
-- Su zona de inicio (el juego dice dónde estás: Lya y Hoy hablan de ella)
local ZONA = DEF[3] == "Alliance" and { 1429, "Bosque de Elwynn" } or { 1411, "Durotar" }
GetZoneText = function() return ZONA[2] end
GetRealZoneText = GetZoneText
GetMinimapZoneText = GetZoneText
C_Map.GetBestMapForUnit = function() return ZONA[1] end
local yo = { c = DEF[4], wx = DEF[5], wy = DEF[6] }
local Cl = N.Cliente
Cl.PosicionJugador = function() return yo.c, yo.wx, yo.wy end
Cl.EnInstancia = function() return false end
Cl.EnVuelo = function() return false end

-- El registro de misiones del juego, simulado.
local log, hechas = {}, {}
local QL = C_QuestLog
QL.IsQuestFlaggedCompleted = function(q) return hechas[q] == true end
QL.GetAllCompletedQuestIDs = function() local l = {} for q in pairs(hechas) do l[#l + 1] = q end return l end
QL.IsOnQuest = function(q) return log[q] ~= nil end
QL.ReadyForTurnIn = function(q) return log[q] ~= nil and log[q].lista == true end
QL.IsComplete = QL.ReadyForTurnIn
QL.GetQuestObjectives = function(q)
  local m = log[q]
  if not m then return {} end
  local out = {}
  for i, o in ipairs(m.objs) do out[i] = { text = "obj " .. i, type = "monster", finished = o.hecho, numFulfilled = o.hecho and o.n or 0, numRequired = o.n } end
  return out
end
QL.GetTitleForQuestID = function(q) return "Misión " .. q end
local function enOrden() local l = {} for q in pairs(log) do l[#l + 1] = q end table.sort(l) return l end
QL.GetNumQuestLogEntries = function() local n = #enOrden() return n, n end
QL.GetInfo = function(i) local q = enOrden()[i] if not q then return nil end return { questID = q, title = "Misión " .. q, isHeader = false, level = 1 } end
QL.GetLogIndexForQuestID = function(q) for i, x in ipairs(enOrden()) do if x == q then return i end end return nil end

-- Lo que le sale encima (lo que Alfa le pondría al jugador)
local encima = {}
local anuncio0 = K.Anuncio
K.Anuncio = function(o, ...)
  local r = anuncio0(o, ...)
  if r then encima[#encima + 1] = "anuncio: " .. tostring(type(o) == "table" and (o.titulo or o.estilo) or o) end
  return r
end
S.Escuchar()
local Ce = NS_OF("Alfa_Lya").Cerebro
if Ce and Ce.Decir then
  local decir0 = Ce.Decir
  Ce.Decir = function(c, ...)
    local frec = Ce.Frecuencia and Ce.Frecuencia()
    local ok, por = decir0(c, ...)
    if os.getenv("BANCO_DEPURAR") and type(c) == "table" then print("   DEP Decir", frec, tostring(c.importante), tostring(c.pedido), tostring(ok), tostring(por), tostring(c.texto):sub(1, 40)) end
    if ok == true and not (type(c) == "table" and (c.pedido or c.importante)) then
      encima[#encima + 1] = "Lya sola: " .. tostring(type(c) == "table" and (c.id or c.texto) or c):sub(1, 50)
      if os.getenv("BANCO_DEPURAR") then print("   DEP Lya", Ce.Frecuencia(), debug.traceback("", 2):sub(1, 900)) end
    end
    return ok, por
  end
end
local function avisosNoPedidos()
  local n = 0
  for _, a in ipairs(S.avisos) do if not a.pedido then n = n + 1 end end
  return n
end

---------------------------------------------------------------------------
PASO("1. entra en silencio", function()
  BANCO_ENTRADA = true
  FIRE_EVENT("PLAYER_LOGIN")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
  TIEMPO_CORTO(1)
  REVISA(N.Entrando and N.Entrando(), "al entrar Alfa no está en silencio (N.Entrando)")
  REVISA(avisosNoPedidos() == 0, "mientras entraba salieron avisos: " .. tostring(S.avisos[1] and S.avisos[1].titulo))
  for _ = 1, 20 do TIEMPO(1) end
  BANCO_ENTRADA = nil
end)

PASO("2. la bienvenida: intro y asistente hasta «Listo»", function()
  local B = rawget(_G, "AlfaBienvenida")
  REVISA(B and B.Pendiente and B.Pendiente(), "a una cuenta nueva no le falta la configuración")
  for _ = 1, 30 do TIEMPO(1) end
  local intro = rawget(_G, "AlfaIntro")
  if intro and intro:IsShown() then for _ = 1, 30 do TIEMPO(1) end end
  if intro and intro:IsShown() then intro:Hide() TIEMPO(1) end
  local vista = S.Textos()
  REVISA(S.Hay(vista, "Siguiente") or S.Hay(vista, "Empezar"), "no salió el asistente de la bienvenida (textos: " .. table.concat(vista, " | ", 1, math.min(#vista, 12)) .. ")")
  local pasos = 0
  for _ = 1, 25 do
    if S.Clic("Listo") then pasos = pasos + 1 TIEMPO(1) break end
    local b = S.Clic("Siguiente") or S.Clic("Empezar")
    if not b then break end
    pasos = pasos + 1
    TIEMPO(1)
  end
  for _ = 1, 5 do TIEMPO(1) end
  REVISA(not B.Pendiente(), "tras " .. pasos .. " clics la configuración sigue pendiente")
  print("   pasos del asistente:", pasos)
end)

local guiaId
PASO("3. «Subir de nivel» ofrece la guía de su raza", function()
  REVISA(G and G.Sugerencias, "no hay AlfaGuia")
  if not G then return end
  for _ = 1, 3 do TIEMPO(1) end
  local vista = S.Textos()
  local boton = S.Boton("Seguir esta guía")
  if not boton then
    -- (si la bienvenida no llevó solo, el jugador va a Hoy y da «Subir de nivel»)
    N.Ventana.Abrir("inicio") TIEMPO(1)
    S.Clic("Subir de nivel") TIEMPO(1)
    boton = S.Boton("Seguir esta guía")
    vista = S.Textos()
  end
  REVISA(boton, "no salió «Seguir esta guía» tras «Subir de nivel» (textos: " .. table.concat(vista, " | ", 1, math.min(#vista, 20)) .. ")")
  local s = G.Sugerencias(1)[1]
  REVISA(s and s.id:sub(1, #DEF[7]) == DEF[7], "la guía que ofrece no es de su raza: " .. tostring(s and s.id))
  local titulo = s and G.Titulo(s.id)
  REVISA(titulo and S.Hay(vista, S.Limpio(titulo)), "la tarjeta no dice el nombre de la guía «" .. tostring(titulo) .. "»")
  if boton then boton:Click() TIEMPO(1) end
  if os.getenv("BANCO_DEPURAR") then
    local t = N.Viaje.DestinoActual()
    print("   DEP tras seguir: G.Destino", G.Destino(), "flecha", t and t.map, "datos", AD.Listo(), "propio", N.Viaje.DestinoPropio())
  end
  local a = G.Actual()
  guiaId = a and a.id
  REVISA(guiaId and guiaId:sub(1, #DEF[7]) == DEF[7], "tras el clic la guía activa es " .. tostring(guiaId))
end)

-- Hacer lo que pide el paso de ahora, como el jugador (eventos del juego y el registro).
-- ¿La flecha (su destino en el mapa: mapa y x, y de 0 a 100) está sobre uno de esos PNJ?
local function cerca(refs)
  local t = N.Viaje.DestinoActual()
  if not (t and t.map and t.x and t.y) then return false, "sin destino" end
  local mejor
  for _, ref in ipairs(type(refs) == "table" and refs or { refs }) do
    for _, p in ipairs(AD.Lugares(ref) or {}) do
      if p.map == t.map then
        local d = math.sqrt((p.x - t.x) ^ 2 + (p.y - t.y) ^ 2)
        if d <= 1.5 then return true end
        mejor = math.min(mejor or 999, d)
      end
    end
  end
  return false, ("apunta a %s %.1f,%.1f (%s)"):format(tostring(t.map), t.x, t.y, mejor and ("a %.1f puntos"):format(mejor) or "en otro mapa")
end
local function irA(refs)
  local p = (AD.Mundo((type(refs) == "table" and refs or { refs })[1]) or {})[1]
  if p then yo.c, yo.wx, yo.wy = p.c, p.wx, p.wy end
end
local flechas, entregadas, subio = 0, 0, false
local function ganar(xp)
  X = X + xp
  if nivel == 1 and X >= 400 then
    X = X - 400 nivel = 2 subio = true
    FIRE_EVENT("PLAYER_LEVEL_UP", 2, 15, 0, 1, 0, 1, 1, 0, 0)
  end
end

PASO("4. las primeras misiones con el rastreador y la flecha", function()
  if not (G and guiaId and AD and AD.Cargar()) then REVISA(false, "sin guía o sin datos") return end
  local rastreador = rawget(_G, "AlfaRastreador")
  local vueltas, metas = 0, 0
  dichoEnRastreador = 0
  while vueltas < 60 and (entregadas < 4 or not subio) do
    vueltas = vueltas + 1
    TIEMPO(1)
    local i, paso = G.PasoVivo()
    if not i then break end
    REVISA(rastreador and rastreador:IsVisible(), "el rastreador no está a la vista con una guía en marcha")
    -- el rastreador dice lo que toca (el texto de la meta abierta)
    for _, o in ipairs(paso.objetivos or {}) do
      if o.estado == "abierta" and type(o.texto) == "string" and rastreador then
        local corto = S.Limpio(o.texto):sub(1, 18)
        if S.Hay(S.Textos(rastreador), corto) then dichoEnRastreador = dichoEnRastreador + 1 end
        break
      end
    end
    local abierta
    for _, o in ipairs(paso.objetivos or {}) do if o.estado == "abierta" then abierta = o break end end
    if not abierta then break end
    local q = abierta.mision
    local m = q and AD.Mision(q)
    if os.getenv("BANCO_DEPURAR") then
      local t = N.Viaje.DestinoActual()
      print("   DEP", i, abierta.tipo, q, "meta", abierta.mapa, abierta.x, abierta.y, "G.Destino", G.Destino(), "flecha", t and t.map, t and t.x, "lugares", #(AD.Lugares((m and m.inicio or {})[1]) or {}), "mundo", #(AD.Mundo((m and m.inicio or {})[1]) or {}), "guiaFlecha", tostring(N.Get("rutas", "guiaFlecha")))
    end
    if abierta.tipo == "aceptar" and m then
      flechas = flechas + 1
      local ok, por = cerca(m.inicio)
      REVISA(ok, ("paso %d: la flecha no apunta a quien da la misión %d: %s"):format(i, q, tostring(por)))
      irA(m.inicio)
      local objs = {}
      for k = 1, #(m.objetivos or {}) - 2, 3 do objs[#objs + 1] = { hecho = false, n = math.max(1, m.objetivos[k + 2] or 1) } end
      log[q] = { objs = objs, lista = #objs == 0 }
      FIRE_EVENT("QUEST_ACCEPTED", q) FIRE_EVENT("QUEST_LOG_UPDATE")
    elseif abierta.tipo == "hacer" and log[q] then
      if abierta.mundo then yo.c, yo.wx, yo.wy = abierta.mundo.c, abierta.mundo.wx, abierta.mundo.wy end
      for _, o in ipairs(log[q].objs) do o.hecho = true end
      log[q].lista = true
      ganar(60)
      FIRE_EVENT("QUEST_WATCH_UPDATE", q) FIRE_EVENT("QUEST_LOG_UPDATE")
    elseif abierta.tipo == "entregar" and m then
      flechas = flechas + 1
      local ok, por = cerca(m.fin)
      REVISA(ok, ("paso %d: la flecha no apunta a quien recibe la misión %d: %s"):format(i, q, tostring(por)))
      irA(m.fin)
      log[q] = nil hechas[q] = true entregadas = entregadas + 1
      ganar(m.xp or 100)
      FIRE_EVENT("QUEST_TURNED_IN", q, m.xp or 100, 0) FIRE_EVENT("QUEST_LOG_UPDATE")
    else
      -- (ir, entrenar...): llegar al lugar
      if abierta.mundo then yo.c, yo.wx, yo.wy = abierta.mundo.c, abierta.mundo.wx, abierta.mundo.wy end
      if G._p and G._p.RevisarLlegada then G._p.RevisarLlegada() end
    end
    TIEMPO(2)
  end
  print(("   %d misiones entregadas, %d flechas revisadas, nivel %d"):format(entregadas, flechas, nivel))
  REVISA(entregadas >= 3, "solo entregó " .. entregadas .. " misiones siguiendo la guía")
  REVISA(flechas >= 4, "la flecha se revisó solo " .. flechas .. " veces")
  REVISA(dichoEnRastreador >= vueltas * 0.8, ("el rastreador dijo la meta de ahora solo %d de %d veces"):format(dichoEnRastreador, vueltas))
end)

PASO("5. sube a nivel 2 con su tarjeta", function()
  REVISA(subio, "no llegó a nivel 2 con las primeras misiones")
  TIEMPO_CORTO(1)
  local vista = S.Textos()
  local t = S.Hay(vista, "Nivel 2") or S.Hay(vista, "nivel 2")
  -- 1.6.2: o ya salió y se fue (dura 8 s): el anuncio sale al subir, en medio del paso 4, y con otros datos de
  -- caminos el paso 4 dura más o menos después de subir (antes pasaba o fallaba según cuánto se caminaba)
  for _, x in ipairs(encima) do if x:find("Nivel 2", 1, true) then t = true end end
  REVISA(t, "no salió la tarjeta de nivel 2 (textos: " .. table.concat(vista, " | ", 1, math.min(#vista, 25)) .. ")")
  for _ = 1, 10 do TIEMPO(1) end
end)

PASO("6. lo que le salió encima en 15 minutos", function()
  for _ = 1, 60 do TIEMPO(10) end
  for _, a in ipairs(S.avisos) do if not a.pedido then encima[#encima + 1] = "aviso: " .. a.titulo end end
  print(("   %d cosas encima (Lya en «%s»)"):format(#encima, tostring(Ce and Ce.Frecuencia and Ce.Frecuencia())))
  for _, x in ipairs(encima) do print("   " .. x) end
  REVISA(#encima <= TOPE, ("le salieron %d cosas encima (tope %d)"):format(#encima, TOPE))
  REVISA(#S.bloqueos == 0, "bloqueos: " .. table.concat(S.bloqueos, "; "))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
S.Fin(("%d entregadas, nivel %d, %d encima"):format(entregadas, nivel, #encima))
