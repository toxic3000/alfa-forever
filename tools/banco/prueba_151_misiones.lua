-- Prueba de la 1.5.1 (equipo B): el seguimiento de misiones y los objetos de misión.
--
-- Bugs (fallan con el código de la 1.5.0):
--   1. Una misión fallida (escolta perdida, tiempo acabado) no la notaba nadie: el
--      diario no cambiaba su firma y el motor la daba por «abierta». Ahora el paso dice
--      «Fallaste: abandónala y tómala de nuevo» y la flecha va a quien la da.
--   2. «Todos los pasos» pedía la vista de TODOS los pasos en cada pintada.
--   3. El botón del objeto de misión: la cuenta se quedaba una atrás, tomaba la meta
--      equivocada, y el aro «úsalo ya» nunca salía con objetos de usar en un lugar.
--   4. «Tienes misiones aquí» se perdía si al llegar estabas peleando.
--   5. Señalar objetos: no se prendía con objetivos de juntar algo que sale de un
--      objeto del mundo (cajas, plantas de misión).
--   + El clic en una fila del panel del grupo no seguía a quien tiene apellido (Forever).
-- Mejoras: casilla de cada meta, «Lo que sigue», el menú (reportar, Enciclopedia),
-- «Atenuar» en combate, ancho/escala/opacidad, la pregunta de las de grupo, el destello
-- al subir la cuenta, colores del Kit, sin TitulosGuia, y el respaldo del juego para las
-- misiones de Forever sin datos.
PRUEBA_AREA("1.5.1 misiones")
PRUEBA_ENTRAR()
do
  local G0 = rawget(_G, "AlfaGuia")
  while G0 and G0.Pestanas and #G0.Pestanas() > 0 do G0.CerrarPestana(1, true) end
  RUN_TIMERS(3)
end
local N = AlfaNucleo
local K = N.Kit
local G = rawget(_G, "AlfaGuia")
local Ru = NS_OF("Alfa_Rutas")
local Rs = Ru.Rastreador
local P = G and G._p
local format = string.format

local function con(t, campos, fn)
  local antes = {}
  for k, v in pairs(campos) do antes[k] = rawget(t, k) rawset(t, k, v) end
  local ok, e = pcall(fn)
  for k in pairs(campos) do rawset(t, k, antes[k]) end
  if not ok then error(e, 0) end
end

---------------------------------------------------------------------------
-- El mundo: Elwynn, un humano de nivel 5 y su registro (copiado de prueba_150_motor_guias)
---------------------------------------------------------------------------
local ELWYNN = { c = 0, top = -7939.583, left = 1535.417, bottom = -10254.166, right = -1935.417 }
local function V2(x, y) return { x = x, y = y, GetXY = function(s) return s.x, s.y end } end
local function XY(v) if v.GetXY then return v:GetXY() end return v.x, v.y end
local CM = C_Map
CM.GetMapPosFromWorldPos = function(c, pos)
  local wx, wy = XY(pos)
  local f = ELWYNN
  if c ~= f.c then return nil end
  local px, py = (f.left - wy) / (f.left - f.right), (f.top - wx) / (f.top - f.bottom)
  if px < 0 or px > 1 or py < 0 or py > 1 then return nil end
  return 1429, V2(px, py)
end
CM.GetWorldPosFromMapPos = function(ui, pos)
  if ui ~= 1429 then return nil end
  local x, y = XY(pos)
  local f = ELWYNN
  return f.c, V2(f.top + (f.bottom - f.top) * y, f.left + (f.right - f.left) * x)
end
local yo = { c = 0, wx = -8920, wy = -140 }
local function enMapa(wx, wy)
  local _, p = CM.GetMapPosFromWorldPos(0, V2(wx, wy))
  return p
end
CM.GetBestMapForUnit = function() return 1429 end
CM.GetPlayerMapPosition = function() local p = enMapa(yo.wx, yo.wy) return p or V2(0.5, 0.5) end
UnitRace = function() return "Humano", "Human", 1 end
UnitFactionGroup = function() return "Alliance", "Alianza" end
UnitLevel = function() return 5 end
local combate = false
InCombatLockdown = function() return combate end

-- log[q] = { lista, fallida, objs = { { finished, numFulfilled, numRequired, tipo } } }
local log, hechas = {}, {}
local QL = C_QuestLog
local function enLog() local l = {} for q in pairs(log) do l[#l + 1] = q end table.sort(l) return l end
QL.IsQuestFlaggedCompleted = function(q) return hechas[q] == true end
QL.GetAllCompletedQuestIDs = function() local l = {} for q in pairs(hechas) do l[#l + 1] = q end return l end
QL.IsOnQuest = function(q) return log[q] ~= nil end
QL.ReadyForTurnIn = function(q) return log[q] ~= nil and log[q].lista == true end
QL.IsComplete = QL.ReadyForTurnIn
QL.IsFailed = function(q) return log[q] ~= nil and log[q].fallida == true end
QL.GetQuestObjectives = function(q)
  local m = log[q]
  if not m then return {} end
  local out = {}
  for i, o in ipairs(m.objs or {}) do
    out[i] = { text = "obj " .. i, type = o[4] or "monster", finished = o[1], numFulfilled = o[2], numRequired = o[3] }
  end
  return out
end
QL.GetNumQuestLogEntries = function() return #enLog(), #enLog() end
QL.GetInfo = function(i) local q = enLog()[i] return q and { questID = q, isHeader = false } or nil end
QL.GetLogIndexForQuestID = function(q) for i, x in ipairs(enLog()) do if x == q then return i end end return nil end
QL.GetTitleForQuestID = function(q) return "Mision " .. q end
local especial = {} -- q -> item (el objeto de usar de la misión)
GetQuestLogSpecialItemInfo = function(i)
  local q = enLog()[i]
  local it = q and especial[q]
  if not it then return nil end
  return "|cffffffff|Hitem:" .. it .. "::::::::|h[Antorcha]|h|r", 134400, 1
end
local function diario()
  FIRE_EVENT("QUEST_LOG_UPDATE")
  if N.RevisarDiario then N.RevisarDiario() end
  RUN_TIMERS(3)
end
local function tomar(q, objs) log[q] = { objs = objs } diario() end

local AD = rawget(_G, "AlfaDatos")
PASO("los datos de Alfa y la guía de prueba", function()
  REVISA(AD and AD.Cargar and AD.Cargar(), "no cargó Alfa_Datos")
  G.Catalogo(1, { { "prueba151/b", nil, "A", "Human", nil, 1, 6, 1429, "prueba" } })
  G.Registrar({ id = "prueba151/b", esquema = 1, faccion = "A", razas = "Human", niveles = { 1, 6 }, zona = 1429, categoria = "prueba",
    pasos = "A33@196\nH33\nH33 H7\nE33@196\nE7@197\nA15@197\nA18@823\n" })
  REVISA(G.Abrir("prueba151/b") ~= nil, "no abrió la guía de prueba")
  log[7] = { objs = { { false, 0, 10 } } } -- (la 7 ya la llevas: el paso 3 tiene dos metas abiertas)
  tomar(33, { { false, 3, 8 } })
  REVISA(G.PasoVivo() == 2, "el paso vivo debía ser «hacer 33»: " .. tostring(G.PasoVivo()))
end)

---------------------------------------------------------------------------
-- 1. Misión fallida
---------------------------------------------------------------------------
PASO("bug 1: una misión fallida se nota (diario, motor, rastreador y flecha)", function()
  local gen0 = N.Diario()
  log[33].fallida = true
  diario()
  REVISA(N.Diario() ~= gen0, "el diario no cambió su firma al fallar la misión (nadie se entera)")
  local i, v = G.PasoVivo()
  REVISA(i == 2, "una misión fallida no puede dar el paso por hecho: vivo " .. tostring(i))
  local m = v and v.objetivos[1]
  REVISA(m and m.estado == "fallida", "la meta de una misión fallida no dice «fallida»: " .. tostring(m and m.estado))
  REVISA(m and type(m.texto) == "string" and m.texto:find(Ru.L["Fallaste: abandónala y tómala de nuevo"], 1, true),
    "el rastreador no dice qué hacer con la fallida: " .. tostring(m and m.texto))
  -- la flecha a quien la da (Eagan Peltskinner, 196)
  local mapa, x, y = G.Destino()
  local lugar = AD.Mundo(196)[1]
  local e = lugar and enMapa(lugar.wx, lugar.wy)
  REVISA(mapa == 1429 and e and math.abs(x - e.x * 100) < 0.5 and math.abs(y - e.y * 100) < 0.5,
    format("la flecha no va a quien da la misión fallida: %s %s,%s", tostring(mapa), tostring(x), tostring(y)))
  -- la vuelves a tomar: sigue como antes
  log[33] = { objs = { { false, 0, 8 } } }
  diario()
  _, v = G.PasoVivo()
  REVISA(v and v.objetivos[1].estado == "abierta", "al tomarla de nuevo no volvió a «abierta»")
end)

---------------------------------------------------------------------------
-- 2. Todos los pasos
---------------------------------------------------------------------------
PASO("bug 2: «Todos los pasos» pide solo las vistas de las filas que se ven", function()
  -- una guía larga (80 pasos de «ir»): no caben todos en la ventana
  local t = {}
  for k = 1, 80 do t[#t + 1] = format("I=0,%d,-150,20", -8000 - k * 10) end
  G.Catalogo(1, { { "prueba151/larga", nil, "A", "Human", nil, 1, 6, 1429, "prueba" } })
  G.Registrar({ id = "prueba151/larga", esquema = 1, faccion = "A", razas = "Human", niveles = { 1, 6 }, zona = 1429,
    categoria = "prueba", pasos = table.concat(t, "\n") .. "\n" })
  local tab = G.AbrirPestana("prueba151/larga", true)
  RUN_TIMERS(2)
  Rs.Mostrar()
  RUN_TIMERS(2)
  Rs.AbrirDetalle("pasos")
  RUN_TIMERS(2)
  local real, pedidos, n = G.Vista, {}, 0
  G.Vista = function(k) if not pedidos[k] then pedidos[k] = true n = n + 1 end return real(k) end
  local ok, e = pcall(Rs.PintarDetalle)
  G.Vista = real
  REVISA(ok, "PintarDetalle tronó: " .. tostring(e))
  local filas = G.Total()
  REVISA(filas == 80 and n < 40, format("«Todos los pasos» armó la vista de %d pasos de %d (solo hacen falta las filas a la vista)", n, filas))
  local D = rawget(_G, "AlfaRastreadorDetalle")
  if D and D.Cerrar then D:Cerrar() end
  local _, activa = G.Pestanas()
  G.CerrarPestana(activa, true)
  RUN_TIMERS(2)
  G.Abrir("prueba151/b")
  RUN_TIMERS(2)
  REVISA(G.Actual() and G.Actual().id == "prueba151/b", "no volvió a la guía de prueba")
end)

---------------------------------------------------------------------------
-- 3. El botón del objeto de misión
---------------------------------------------------------------------------
local b
PASO("bug 3: la cuenta del objeto es la de SU meta y se pone al día con el motor", function()
  local Ob = Ru.Objeto
  log[33] = { objs = { { false, 3, 8 } } }
  diario()
  -- paso 3: «hacer 33» y «hacer 7»; el objeto es el de la 7
  G.MarcarMeta(2, 1, true) RUN_TIMERS(2)
  REVISA(G.PasoVivo() == 3, "el paso vivo debía ser el 3: " .. tostring(G.PasoVivo()))
  especial[7] = 9999
  b = rawget(_G, "AlfaQuestItemButton")
  if not b then
    b = CreateFrame("Button", "AlfaQuestItemButton", UIParent)
    b.Label = b:CreateFontString(nil, "OVERLAY")
    b.Label:SetFontObject(GameFontNormal)
  end
  if not b.Icon then b.Icon = b:CreateTexture(nil, "ARTWORK") end
  b.itemID = 9999 b.alfaLleva = true -- (1.7.7: lo pone Botones.lua; «lleva algo» ya no es «se ve»)
  b:Show()
  Ob.Enganchar()
  Ob.Pintar()
  local t = b.Label:GetText() or ""
  REVISA(t:find("0 de 10", 1, true), "la cuenta del objeto no es la de su misión (la 7, 0 de 10): " .. t)
  log[7].objs = { { false, 2, 10 } }
  diario()
  t = b.Label:GetText() or ""
  REVISA(t:find("2 de 10", 1, true), "la cuenta se quedó una atrás: " .. t)
end)

PASO("bug 3: el aro «úsalo ya» se prende cerca del lugar de su meta, sin blanco", function()
  local Ob = Ru.Objeto
  local _, v = G.PasoVivo()
  local m = v and v.objetivos[2]
  REVISA(m and m.mundo, "la meta de la 7 no tiene lugar")
  if not (m and m.mundo) then return end
  yo.wx, yo.wy = m.mundo.wx, m.mundo.wy
  con(_G, { UnitExists = function() return false end }, function()
    con(C_Item, { IsUsableItem = function() return true end }, function()
      -- (Comodidades lo vacía sin el objeto en tus bolsas: aquí lo llevas)
      b.itemID = 9999 b.alfaLleva = true b:Show()
      REVISA(Ob.Listo(b) == true, "junto al lugar de su meta y sin blanco, el aro no dice «úsalo ya»")
      yo.wx, yo.wy = m.mundo.wx + 400, m.mundo.wy
      REVISA(not Ob.Listo(b), "lejos del lugar dice «úsalo ya»")
    end)
  end)
  yo.wx, yo.wy = -8920, -140
end)

---------------------------------------------------------------------------
-- 4. «Tienes misiones aquí» en combate
---------------------------------------------------------------------------
PASO("bug 4: si llegas peleando, el aviso de la zona sale al terminar la pelea", function()
  local Pe = Ru.Pendientes
  local dicho = 0
  Pe.Olvidar()
  con(Ru.Hora, { PendientesEnZona = function(t) t[1], t[2] = 900001, 900002 end }, function()
    con(_G, { GetRealZoneText = function() return "Bosque de Elwynn" end, IsInInstance = function() return false end }, function()
      con(Ru, { Aviso = function() dicho = dicho + 1 end }, function()
        combate = true
        Pe.Revisar()
        REVISA(dicho == 0, "avisó en plena pelea")
        combate = false
        FIRE_EVENT("PLAYER_REGEN_ENABLED")
        RUN_TIMERS(3)
        REVISA(dicho == 1, "al terminar la pelea el aviso de la zona se perdió")
      end)
    end)
  end)
end)

---------------------------------------------------------------------------
-- 5. Señalar objetos
---------------------------------------------------------------------------
PASO("bug 5: señalar objetos con algo que se junta de un objeto del mundo", function()
  local Sn = Ru.Senalar
  log[900010] = { objs = { { false, 0, 5, "item" } } }
  con(AD, { Mision = function(q) if q == 900010 then return { objetivos = { 2, 777001, 5 } } end return nil end,
    Fuentes = function(it) if it == 777001 then return { pnj = {}, obj = { { id = 4000, pct = 100 } }, vende = {} } end return nil end }, function()
    REVISA(Sn.HaceFalta() == true, "una misión que pide juntar algo de cajas no prende la señal de objetos")
  end)
  log[900010] = nil
  REVISA(not Sn.HaceFalta(), "sin esa misión la señal sigue pedida")
end)

---------------------------------------------------------------------------
-- El panel del grupo: el clic sigue a quien tiene apellido
---------------------------------------------------------------------------
PASO("grupo: el clic en una fila sigue al compañero con su clave completa", function()
  local Ma = NS_OF("Alfa_Manada")
  local Gp, GA = Ma.GrupoPanel, Ma.GrupoAlfa
  if not (Gp and GA) then REVISA(false, "falta el panel del grupo") return end
  local pedido
  N.PonerAjuste("party.panel", true)
  con(GA, { Activo = function() return true end, Motor = function() return false end,
    Lista = function() return { { nombre = "Ana", clave = "ana smith", unidad = "party1" } } end }, function()
    con(Ma.Seguir, { A = function(f) pedido = f return true end }, function()
      Gp.Pintar()
      local F = Gp.Marco()
      REVISA(F and F:IsShown(), "el panel del grupo no salió")
      if F and F.filas[1] then F.filas[1]:Click() end
      REVISA(pedido and pedido.clave == "ana smith", "el clic siguió a «" .. tostring(pedido and pedido.clave) .. "» y no a «ana smith»")
      -- 9: «Atenuar» en combate: tenue y sin tomar el ratón
      N.PonerAjuste("ui.combat", "fade")
      FIRE_EVENT("PLAYER_REGEN_DISABLED")
      REVISA(F:IsShown() and F:GetAlpha() < 0.5, "con «Atenuar» el panel del grupo no se atenúa en combate")
      REVISA(not F:IsMouseEnabled() and not F.filas[1]:IsMouseEnabled(), "atenuado, el panel sigue tomando el ratón")
      FIRE_EVENT("PLAYER_REGEN_ENABLED")
      REVISA(F:GetAlpha() > 0.9 and F.filas[1]:IsMouseEnabled(), "al terminar la pelea el panel no volvió")
      N.PonerAjuste("ui.combat", "show")
      N.PonerAjuste("party.panel", false)
      Gp.Pintar()
    end)
  end)
end)

---------------------------------------------------------------------------
-- Mejoras del rastreador
---------------------------------------------------------------------------
local function F() return rawget(_G, "AlfaRastreador") end

PASO("6: la casilla de una meta la marca con un clic", function()
  N.PonerAjuste("rutas.seguimientoCompleto", true)
  Rs.Mostrar() RUN_TIMERS(2) Rs.Pintar()
  local vivo = G.PasoVivo()
  local filas = Rs.FilasMeta and Rs.FilasMeta() or {}
  local f = filas[1]
  REVISA(f and f.Marca and f.Marca.Click, "la casilla de la meta no es un botón")
  if not (f and f.Marca and f.Marca.Click) then return end
  local j = f.alfaMeta and f.alfaMeta.index
  f.Marca:Click()
  RUN_TIMERS(2)
  REVISA(G.MetaMarcada(vivo, j), "el clic en la casilla no marcó la meta")
  G.MarcarMeta(vivo, j, false) RUN_TIMERS(2)
end)

PASO("7: «Lo que sigue» enseña los pasos que vienen y los abre con un clic", function()
  Rs.Encima(true) Rs.Pintar()
  local p = Rs.Piezas()
  local s = p.siguientes and p.siguientes[1]
  REVISA(s and s:IsShown(), "no hay «Lo que sigue» bajo el pie")
  if s and s:IsShown() then
    local destino = s.alfaPaso
    s:Click()
    RUN_TIMERS(1)
    REVISA(G.Indice() == destino, "el clic en «Lo que sigue» no abrió ese paso")
    G.Ir(G.PasoVivo())
  end
  Rs.Encima(false)
end)

PASO("8: el menú del rastreador trae reportar y la Enciclopedia", function()
  local textos = {}
  con(K, { Menu = function(_, op) for _, o in ipairs(op or {}) do if o.texto then textos[o.texto] = true end end end }, function()
    Rs.Piezas().cab.Menu:Click()
  end)
  REVISA(textos[Ru.L["Reportar un problema"]], "falta «Reportar un problema» en el menú")
  REVISA(textos[Ru.L["Buscar en la Enciclopedia"]], "falta «Buscar en la Enciclopedia» en el menú")
end)

PASO("9: «Atenuar» en combate: rastreador y botón flotante tenues y sin tomar el ratón", function()
  N.PonerAjuste("ui.launcher", true) RUN_TIMERS(2)
  N.PonerAjuste("ui.combat", "fade")
  combate = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED") RUN_TIMERS(2)
  local f = F()
  REVISA(f and f:IsShown() and f:GetAlpha() < 0.5, "el rastreador no se atenúa en combate")
  local function algunoConRaton(fr)
    if fr:IsShown() and fr:IsMouseEnabled() then return true end
    for _, c in ipairs({ fr:GetChildren() }) do if algunoConRaton(c) then return true end end
    return false
  end
  REVISA(f and not algunoConRaton(f), "atenuado, el rastreador sigue tomando el ratón")
  local la = rawget(_G, "AlfaLauncher")
  REVISA(la and la:IsShown() and la:GetAlpha() < 0.5 and not la:IsMouseEnabled(), "el botón flotante no se atenúa en combate")
  combate = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED") RUN_TIMERS(2)
  REVISA(f:GetAlpha() > 0.9 and f:IsMouseEnabled(), "al terminar la pelea el rastreador no volvió")
  REVISA(la and la:GetAlpha() > 0.9 and la:IsMouseEnabled(), "al terminar la pelea el botón flotante no volvió")
  N.PonerAjuste("ui.combat", "show")
  N.PonerAjuste("ui.launcher", false)
end)

PASO("10: ancho, escala y opacidad del rastreador", function()
  N.PonerAjuste("rutas.rastreadorAncho", 400) RUN_TIMERS(2)
  REVISA(math.abs(F():GetWidth() - 400) < 1, "el ancho no cambió: " .. tostring(F():GetWidth()))
  N.PonerAjuste("rutas.rastreadorEscala", 1.2) RUN_TIMERS(2)
  local e = K.EscalaVentanas and K.EscalaVentanas() or 1
  REVISA(math.abs(F():GetScale() - 1.2 * e) < 0.01, "la escala no cambió: " .. tostring(F():GetScale()))
  N.PonerAjuste("rutas.rastreadorAncho", 344)
  N.PonerAjuste("rutas.rastreadorEscala", 1)
  RUN_TIMERS(2)
end)

PASO("11: una misión de grupo pregunta «La haré / Saltarla» y recuerda la respuesta", function()
  con(P, { Grupo = function(q) if q == 7 then return { kind = "elite", rank = 1 } end return nil end }, function()
    P.vistas = {}
    local d = Rs.AvisoDeAhora()
    REVISA(d and d.dos and d.dos[1] == Ru.L["Saltarla"] and d.uno and d.uno[1] == Ru.L["La haré"],
      "no preguntó por la de grupo: " .. tostring(d and d.titulo))
    if d and d.dos then d.dos[2]() end
    RUN_TIMERS(2)
    REVISA(G.MisionOmitida(7), "«Saltarla» no la sacó de la ruta")
    P.vistas = {}
    local d2 = Rs.AvisoDeAhora()
    REVISA(not (d2 and d2.dos and d2.dos[1] == Ru.L["Saltarla"]), "volvió a preguntar por la misma misión")
    G.OmitirMision(7, false) RUN_TIMERS(2)
  end)
end)

PASO("12: un destello corto cuando sube la cuenta (y nada con «Menos movimiento»)", function()
  Rs.Pintar()
  local f = (Rs.FilasMeta() or {})[1]
  local antes = f and f.alfaDestellos or 0
  log[33].objs = { { false, 4, 8 } } diario() Rs.Pintar()
  f = (Rs.FilasMeta() or {})[1]
  REVISA(f and (f.alfaDestellos or 0) == antes + 1, "la cuenta subió y la meta no destelló")
  N.PonerAjuste("ui.reduceMotion", true)
  log[33].objs = { { false, 5, 8 } } diario() Rs.Pintar()
  REVISA((f.alfaDestellos or 0) == antes + 1, "con «Menos movimiento» destelló")
  N.PonerAjuste("ui.reduceMotion", false)
end)

PASO("13: colores del Kit (nada fijo)", function()
  local l = Rs.LineaMeta({ texto = "Lobos", avance = { cur = 1, max = 3 } })
  REVISA(not l:lower():find("d8d8d8", 1, true), "la cuenta lleva un color fijo: " .. l)
  REVISA(Rs.SepararConteo(l) ~= l, "la cuenta ya no se separa a la derecha")
end)

PASO("14: TitulosGuia retirado", function()
  REVISA(AlfaBase.TituloDeGuia == nil, "AlfaBase.TituloDeGuia sigue cargado")
end)

PASO("15: una misión de Forever sin datos usa el punto que da el juego", function()
  log[30500] = { objs = { { false, 0, 1 } } }
  local Ir = Ru.IrMision
  con(QL, { GetNextWaypoint = function(q) if q == 30500 then return 1429, 0.4, 0.5 end end }, function()
    local p = Ir.Punto(30500, nil, true)
    REVISA(p and p.map == 1429 and math.abs(p.x - 40) < 0.01 and math.abs(p.y - 50) < 0.01,
      "sin datos de Alfa no usó el punto del juego: " .. tostring(p and p.map))
  end)
  con(QL, { GetNextWaypoint = function() error("el servidor no lo manda") end }, function()
    local ok = pcall(Ir.Punto, 30500, nil, true)
    REVISA(ok, "si el juego truena, «Llévame» truena también")
  end)
  log[30500] = nil
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
