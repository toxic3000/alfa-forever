-- Prueba de la 1.5.5 (equipo D): misiones de Forever sin datos y pendientes de la 1.5.1.
--
-- Lo que se revisa (falla con el código de la 1.5.4):
--   1. Una misión propia de Forever (id 30000 o más) que los datos de Alfa no traen:
--      la flecha de la guía se quedaba sin lugar. Ahora usa el punto que da el juego
--      (C_QuestLog.GetNextWaypoint o su marca en el mapa, GetQuestsOnMap), con caché por
--      misión: evaluar la guía muchas veces no le pregunta al juego cada vez.
--   2. El aro «úsalo ya» del objeto de misión, sin blanco, junto a ese lugar del juego.
--   3. nav.goals: las otras metas del paso de ahora en el mapa (nadie las publicaba).
--   4. Guaridas y la ruta del grupo en el minimapa, cada una con su interruptor (las notas
--      ya seguían «También en el minimapa» de la manada).
--   5. El rojo del tanque con poca vida (Curación) es el «peligro» del Kit (daltonismo).
--   6. «Elige: …» de Rutas: el cuánto (delta) de lo que no es mejora ya no queda vacío.
PRUEBA_AREA("1.5.5 misiones")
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
local Lg = Ru.Ligero
local P = G and G._p

---------------------------------------------------------------------------
-- El mundo: Elwynn y un registro de misiones (como prueba_151_misiones)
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

local log, hechas = {}, {}
local QL = C_QuestLog
local function enLog() local l = {} for q in pairs(log) do l[#l + 1] = q end table.sort(l) return l end
QL.IsQuestFlaggedCompleted = function(q) return hechas[q] == true end
QL.GetAllCompletedQuestIDs = function() local l = {} for q in pairs(hechas) do l[#l + 1] = q end return l end
QL.IsOnQuest = function(q) return log[q] ~= nil end
QL.ReadyForTurnIn = function(q) return log[q] ~= nil and log[q].lista == true end
QL.IsComplete = QL.ReadyForTurnIn
QL.IsFailed = function() return false end
QL.GetQuestObjectives = function(q)
  local m = log[q]
  if not m then return {} end
  local out = {}
  for i, o in ipairs(m.objs or {}) do
    out[i] = { text = "obj " .. i, type = "monster", finished = o[1], numFulfilled = o[2], numRequired = o[3] }
  end
  return out
end
QL.GetNumQuestLogEntries = function() return #enLog(), #enLog() end
QL.GetInfo = function(i) local q = enLog()[i] return q and { questID = q, isHeader = false } or nil end
QL.GetLogIndexForQuestID = function(q) for i, x in ipairs(enLog()) do if x == q then return i end end return nil end
QL.GetTitleForQuestID = function(q) return "Mision " .. q end
local especial = {}
GetQuestLogSpecialItemInfo = function(i)
  local q = enLog()[i]
  local it = q and especial[q]
  if not it then return nil end
  return "|cffffffff|Hitem:" .. it .. "::::::::|h[Brasa]|h|r", 134400, 1
end

-- Lo que dice el juego de las misiones de Forever (y cuántas veces se le pregunta).
local puntos = { [30500] = { 1429, 0.40, 0.55 }, [30502] = { 1429, 0.60, 0.60 } }
local enMapaJuego = { { questID = 30503, x = 0.70, y = 0.30 } } -- (sin GetNextWaypoint: su marca en el mapa)
local preguntas = 0
QL.GetNextWaypoint = function(q)
  preguntas = preguntas + 1
  local p = puntos[q]
  if p then return p[1], p[2], p[3] end
end
QL.GetQuestsOnMap = function(mapa)
  preguntas = preguntas + 1
  if mapa == 1429 then return enMapaJuego end
  return {}
end

local function diario()
  FIRE_EVENT("QUEST_LOG_UPDATE")
  if N.RevisarDiario then N.RevisarDiario() end
  RUN_TIMERS(3)
end
local function cerca(a, b) return type(a) == "number" and math.abs(a - b) < 0.05 end

local AD = rawget(_G, "AlfaDatos")
PASO("la guía de prueba con misiones de Forever", function()
  REVISA(AD and AD.Cargar and AD.Cargar(), "no cargó Alfa_Datos")
  REVISA(AD and AD.Mision and AD.Mision(30500) == nil, "la 30500 no debía estar en los datos de Alfa")
  G.Catalogo(1, { { "prueba155/d", nil, "A", "Human", nil, 1, 6, 1429, "prueba" } })
  G.Registrar({ id = "prueba155/d", esquema = 1, faccion = "A", razas = "Human", niveles = { 1, 6 }, zona = 1429, categoria = "prueba",
    pasos = "H30500\nE30500\nH30502 H30503\n" })
  REVISA(G.Abrir("prueba155/d") ~= nil, "no abrió la guía de prueba")
  log[30500] = { objs = { { false, 0, 5 } } }
  diario()
  REVISA(G.PasoVivo() == 1, "el paso vivo debía ser «hacer 30500»: " .. tostring(G.PasoVivo()))
end)

---------------------------------------------------------------------------
-- 1. La flecha de la guía con el punto del juego
---------------------------------------------------------------------------
PASO("1: una misión de Forever sin datos: la flecha va al punto que da el juego", function()
  local _, v = G.PasoVivo()
  local m = v and v.objetivos[1]
  REVISA(m and m.mapa == 1429 and cerca(m.x, 40) and cerca(m.y, 55),
    "la meta de la 30500 no tiene lugar (sin datos de Alfa la flecha se queda sin destino): " .. tostring(m and m.mapa))
  REVISA(m and m.mundo and m.mundo.juego, "la meta no dice que su lugar lo da el juego")
  local mapa, x, y = G.Destino()
  REVISA(mapa == 1429 and cerca(x, 40) and cerca(y, 55), "G.Destino no lleva al punto del juego: " .. tostring(mapa))
end)

PASO("1: el punto del juego se guarda por misión (no se pregunta en cada evaluación)", function()
  preguntas = 0
  for _ = 1, 20 do
    P.Pedir(true)
    G.Vista(1)
    if G.Cerca then G.Cerca() end
  end
  REVISA(preguntas <= 1, "20 evaluaciones le preguntaron al juego " .. preguntas .. " veces")
  -- dentro de una mazmorra no se pregunta (ni se inventa un lugar)
  Lg.OlvidarJuego()
  preguntas = 0
  CON(_G, { IsInInstance = function() return true, "party" end }, function()
    REVISA(Lg.DelJuego(30500) == nil and preguntas == 0, "dentro de una mazmorra le preguntó al juego")
  end)
  -- y si el juego truena, nada truena
  Lg.OlvidarJuego()
  CON(QL, { GetNextWaypoint = function() error("el servidor no lo manda") end }, function()
    local ok = pcall(Lg.DelJuego, 30500)
    REVISA(ok, "si el juego truena, la guía truena también")
  end)
  Lg.OlvidarJuego()
end)

---------------------------------------------------------------------------
-- 2. El aro «úsalo ya» sin blanco, junto al lugar del juego
---------------------------------------------------------------------------
local b
PASO("2: el aro «úsalo ya» se prende junto al lugar que da el juego", function()
  local Ob = Ru.Objeto
  especial[30500] = 9999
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
  P.Pedir(true)
  local g = Ob.Meta(9999)
  REVISA(g and g.mision == 30500, "el objeto no encontró su meta (la de la 30500)")
  local p = g and g.mundo
  REVISA(p and p.c and p.wx, "la meta del objeto no tiene lugar: el aro nunca sale con misiones de Forever")
  if not (p and p.c and p.wx) then return end
  yo.wx, yo.wy = p.wx, p.wy
  CON(_G, { UnitExists = function() return false end }, function()
    CON(C_Item, { IsUsableItem = function() return true end }, function()
      b.itemID = 9999 b.alfaLleva = true b:Show()
      REVISA(Ob.Listo(b) == true, "junto al lugar del juego y sin blanco, el aro no dice «úsalo ya»")
      yo.wx, yo.wy = p.wx + 400, p.wy
      REVISA(not Ob.Listo(b), "lejos del lugar dice «úsalo ya»")
    end)
  end)
  yo.wx, yo.wy = -8920, -140
  especial[30500] = nil
end)

---------------------------------------------------------------------------
-- 1b. Entregar: el juego ya marca a quien la recibe
---------------------------------------------------------------------------
PASO("1: lista para entregar, la flecha va a donde el juego dice que se entrega", function()
  log[30500].lista = true
  log[30500].objs = { { true, 5, 5 } }
  puntos[30500] = { 1429, 0.30, 0.35 }
  diario()
  local i, v = G.PasoVivo()
  REVISA(i == 2, "el paso vivo debía ser «entregar 30500»: " .. tostring(i))
  local m = v and v.objetivos[1]
  REVISA(m and m.mapa == 1429 and cerca(m.x, 30) and cerca(m.y, 35),
    "la entrega no salió del punto nuevo del juego (la caché no se olvidó al cambiar tu registro): " .. tostring(m and m.x))
  -- y la base de misiones ligera (la vuelta para entregar, la piedra a tiempo) también lo sabe
  local e = Lg.Entrega(30500)
  REVISA(e and e.map == 1429 and cerca(e.x, 30), "Ligero.Entrega no usa lo que marca el juego para una de Forever: " .. tostring(e and e.map))
end)

---------------------------------------------------------------------------
-- 3. nav.goals: las otras metas del paso de ahora en el mapa
---------------------------------------------------------------------------
PASO("3: las otras metas del paso salen en el mapa (nav.goals)", function()
  log[30500] = nil
  hechas[30500] = true
  log[30502] = { objs = { { false, 0, 3 } } }
  log[30503] = { objs = { { false, 0, 2 } } }
  diario()
  local i, v = G.PasoVivo()
  REVISA(i == 3, "el paso vivo debía ser el 3: " .. tostring(i))
  local m2 = v and v.objetivos[2]
  REVISA(m2 and m2.mapa == 1429 and cerca(m2.x, 70) and cerca(m2.y, 30),
    "la 30503 no tomó su marca del mapa del juego (GetQuestsOnMap): " .. tostring(m2 and m2.x))
  RUN_TIMERS(2)
  local Pn = N.Pines
  local l = Pn and Pn.Lista("nav.goals")
  REVISA(type(l) == "table" and #l == 1, "nav.goals no tiene la otra meta del paso: " .. tostring(l and #l))
  local p = l and l[1]
  REVISA(p and p.map == 1429 and cerca(p.x, 70) and cerca(p.y, 30), "el pin de nav.goals no está en la otra meta")
  REVISA(Pn and Pn.EnMinimapa("nav.goals") == false, "nav.goals no debía salir en el minimapa")
  -- la del destino no se repite
  local mapa, x = G.Destino()
  REVISA(mapa == 1429 and cerca(x, 60), "la flecha debía ir a la 30502: " .. tostring(x))
end)

---------------------------------------------------------------------------
-- 4. Guaridas y la ruta del grupo en el minimapa
---------------------------------------------------------------------------
PASO("4: guaridas en el minimapa con su interruptor (apagado de fábrica)", function()
  REVISA(N.Ajuste("manada.guaridasMinimapa") == false, "manada.guaridasMinimapa no viene apagado de fábrica")
  REVISA(N.Ajuste("rutas.rutaGrupoMinimapa") == true, "rutas.rutaGrupoMinimapa no viene prendido de fábrica (antes ya salía)")
  local Gu = NS_OF("Alfa_Manada").Guaridas
  local Pn = N.Pines
  REVISA(Gu and Gu.PintarMapa, "falta Guaridas.PintarMapa")
  if not (Gu and Pn) then return end
  N.PonerAjuste("manada.compartir", true)
  Gu.PintarMapa(true)
  REVISA(Pn.EnMinimapa("manada.guaridasMapa") == false, "de fábrica, las guaridas no debían salir en el minimapa")
  N.PonerAjuste("manada.guaridasMinimapa", true)
  Gu.PintarMapa(true)
  REVISA(Pn.EnMinimapa("manada.guaridasMapa") == true, "con «Guaridas en el minimapa» prendido no salen en el minimapa")
  N.PonerAjuste("manada.guaridasMinimapa", false)
  N.PonerAjuste("manada.compartir", false)
  Gu.PintarMapa(true)
end)

PASO("4: la ruta del grupo en el minimapa con su interruptor", function()
  local RG = Ru.RutaGrupo
  local Pn = N.Pines
  if RG.Reiniciar then RG.Reiniciar() end
  CON(_G, {
    IsInGroup = function() return true end, IsInRaid = function() return false end, GetNumGroupMembers = function() return 2 end,
    UnitExists = function(u) return u == "player" or u == "party1" end,
    UnitName = function(u) if u == "party1" then return "Ana" end return "Lobato" end,
  }, function()
    REVISA(RG.Seguir("Ana"), "no empezó a seguir a Ana")
    REVISA(RG.AlMensaje("3W|1429|50.00|40.00||Mata lobos", "Ana"), "no leyó a dónde apunta Ana")
    REVISA(Pn.EnMinimapa("rutas.rutaGrupo") == true, "de fábrica la ruta del grupo debía seguir en el minimapa")
    N.PonerAjuste("rutas.rutaGrupoMinimapa", false)
    RUN_TIMERS(1)
    REVISA(Pn.EnMinimapa("rutas.rutaGrupo") == false, "con el interruptor apagado la ruta del grupo sigue en el minimapa")
    N.PonerAjuste("rutas.rutaGrupoMinimapa", true)
    RG.Dejar(true)
  end)
end)

---------------------------------------------------------------------------
-- 5. El rojo del tanque con poca vida, del Kit
---------------------------------------------------------------------------
PASO("5: el rojo del tanque con poca vida sigue el «peligro» del Kit y el daltonismo", function()
  local Cu = NS_OF("Alfa_Curacion")
  REVISA(type(Cu.RojoTanque) == "function", "el rojo del tanque sigue fijo (no es el del Kit)")
  if type(Cu.RojoTanque) ~= "function" then return end
  local function igual()
    local r, g, bb = Cu.RojoTanque()
    local kr, kg, kb = K.Color("peligro")
    return cerca(r, kr) and cerca(g, kg) and cerca(bb, kb)
  end
  REVISA(igual(), "el rojo del tanque no es el «peligro» del Kit")
  N.PonerAjuste("nucleo.daltonico", true)
  RUN_TIMERS(1)
  REVISA(igual(), "con el modo para daltonismo el rojo del tanque no cambia con el Kit")
  N.PonerAjuste("nucleo.daltonico", false)
  RUN_TIMERS(1)
end)

---------------------------------------------------------------------------
-- 6. «Elige: …» con el cuánto de lo que no es mejora
---------------------------------------------------------------------------
PASO("6: la recompensa de Rutas sabe cuánto pierde lo que no es mejora", function()
  local Rc = Ru.Recompensa
  REVISA(type(Rc.Juzgar) == "function", "falta Recompensa.Juzgar")
  local E = {
    Activo = function() return true end,
    -- (lo que no es mejora: EsMejora da solo «false», sin cuánto; el juicio sí lo sabe)
    Comparar = function(id) return { usable = true, ahora = true, delta = id == 101 and -8 or -2, pct = id == 101 and -20 or -5 } end,
    EsMejora = function() return false end,
    Puntuar = function() return nil end,
    TextoGanancia = function() return nil end,
  }
  CON(N, { Equipo = E }, function()
    CON(Ru.BD, { Mision = function(q) if q == 777 then return { choices = { 101, 102 } } end end }, function()
      Rc.Olvidar()
      local l = type(Rc.Juzgar) == "function" and Rc.Juzgar(777) or {}
      REVISA(l[1] and l[1].delta == -8 and l[2] and l[2].delta == -2, "el cuánto de lo que no es mejora quedó vacío: " .. tostring(l[1] and l[1].delta))
      local r = Rc.De(777, "turnin")
      REVISA(r and r.id == 102, "sin puntos, debía elegir la que menos pierde (102): " .. tostring(r and r.id))
      Rc.Olvidar()
    end)
  end)
end)

---------------------------------------------------------------------------
-- 7. (pedido de Toxic, en el juego) «Rango Artesano» de Cocina salía hecho con 225/225
---------------------------------------------------------------------------
PASO("7: un rango de oficio no sale aprendido con tu tope abajo (Cocina 225/225)", function()
  G.Catalogo(1, { { "prueba155/rango", nil, "A", "Human", nil, 1, 60, 1429, "prueba" } })
  G.Registrar({ id = "prueba155/rango", esquema = 1, faccion = "A", razas = "Human", niveles = { 1, 60 }, zona = 1429, categoria = "prueba",
    pasos = "T185:4\nS60\n" })
  REVISA(G.Abrir("prueba155/rango") ~= nil, "no abrió la guía del rango")
  local tope = 225
  CON(N.Cliente, { RangoOficio = function(l) if l == 185 then return 225, tope end end }, function()
    P.Pedir(true)
    REVISA(G.PasoVivo() == 1, "el rango Artesano sale hecho con tope 225 (la guía no te dice a dónde ir): vivo " .. tostring(G.PasoVivo()))
    tope = 300
    P.Pedir(true)
    REVISA(G.PasoVivo() == 2, "con tope 300 el rango Artesano debía salir hecho: vivo " .. tostring(G.PasoVivo()))
  end)
  -- La guía de Cocina: Artesano no lo enseña un instructor; los datos saben la misión que lo enseña.
  local Of = Ru.OficiosGuia
  local q = Of and Of.MisionRango and Of.MisionRango(AD, 185, 225)
  REVISA(q and q.id == 6610 and q.inicio[1] == 8125, "no encontró la misión que enseña Cocina Artesano: " .. tostring(q and q.id))
  local ctx = Of and Of.Ctx and Of.Ctx(185)
  local tren = ctx and ctx.trenes and ctx.trenes[4]
  REVISA(tren and tren.t == "accept" and tren.quest == 6610 and tren.npc == 8125, "el paso de Artesano de Cocina no lleva a quien da su misión")
  if ctx and Of.PasoRango then
    local s = Of.PasoRango(ctx, 4)
    local tiposMeta = {}
    for _, g in ipairs(s and s.goals or {}) do tiposMeta[g.t] = true end
    REVISA(tiposMeta.accept and tiposMeta.train, "el paso de Artesano debía traer la misión y el rango (para saber cuándo queda hecho)")
    REVISA(s and type(s.note) == "string" and s.note:find("misión", 1, true), "la nota del paso no dice que se aprende con una misión: " .. tostring(s and s.note))
  end
  local Gc = rawget(_G, "AlfaGuia")
  while Gc and Gc.Pestanas and #Gc.Pestanas() > 0 do Gc.CerrarPestana(1, true) end
end)

PASO("limpiar", function()
  if b then b:Hide() end
  log, hechas = {}, {}
  diario()
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
