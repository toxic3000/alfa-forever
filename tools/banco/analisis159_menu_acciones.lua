-- banco: BANCO_FIEL=1
-- Análisis (no es prueba), retrospectiva «menos es más»: con el personaje de Toxic (y, si se pasa
-- BANCO_GUARDADAS, con una copia de sus datos), ¿qué le propone Alfa para entregar, hacer oro y jugar un rato?
PRUEBA_AREA("analisis 159 menu acciones")
JUGADOR_TOXIC()
-- Su registro del 05/12 (números de misión y si estaban listas; sin nombres de nadie).
local LOG, ORDEN = {}, {}
local LISTAS = { [187] = true, [6612] = true, [79363] = true }
for _, q in ipairs({ 187, 6612, 79363, 1199, 1275, 303, 204, 88756, 98283 }) do ORDEN[#ORDEN + 1] = q LOG[q] = LISTAS[q] or false end
local QL = C_QuestLog
local function objs(q) local l = LOG[q] return { { text = "Algo: " .. (l and "5/5" or "1/5"), type = "monster", finished = l, numFulfilled = l and 5 or 1, numRequired = 5 } } end
QL.IsOnQuest = function(q) return LOG[q] ~= nil end
QL.ReadyForTurnIn = function(q) return LOG[q] == true end
QL.IsComplete = function(q) return LOG[q] == true end
QL.IsFailed = function() return false end
QL.GetQuestObjectives = function(q) return LOG[q] ~= nil and objs(q) or {} end
QL.GetNumQuestLogEntries = function() return #ORDEN, #ORDEN end
QL.GetLogIndexForQuestID = function(q) for i, x in ipairs(ORDEN) do if x == q then return i end end return nil end
QL.IsQuestFlaggedCompleted = function() return false end
QL.GetTitleForQuestID = function(q) return LOG[q] ~= nil and ("Misión " .. q) or nil end
local function nivelDe(q) local m = rawget(_G, "AlfaDatos") and AlfaDatos.Mision and AlfaDatos.Listo and AlfaDatos.Listo() and AlfaDatos.Mision(q) return m and m.nivel or 35 end
QL.GetQuestDifficultyLevel = nivelDe
QL.GetInfo = function(i) local q = ORDEN[i] return q and { questID = q, title = "Misión " .. q, isHeader = false, isHidden = false, level = nivelDe(q) } or nil end
GetMoney = function() return 242332 end
local ZONA = "Los Humedales"
local grz = GetRealZoneText
GetRealZoneText = function(id, ...) if id ~= nil then return grz(id, ...) end return ZONA end
GetZoneText = function() return ZONA end
PRUEBA_ENTRAR()
local N = AlfaNucleo
if N.Entrando then N.Entrando = function() return false end end
FIEL_POSICION_MAPA(1437, 0.10, 0.58) -- Menethil
FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
FIRE_EVENT("QUEST_LOG_UPDATE")
RUN_TIMERS(3)
AlfaDatos.Cargar() AlfaDatos.CargarObjetos()
-- Los precios de comerciante de verdad (los datos de Alfa), no los inventados del banco
do
  local function real(f)
    if type(f) ~= "function" then return f end
    return function(id, ...)
      local r = { f(id, ...) }
      local n = tonumber(id) or tonumber(tostring(id):match("item:(%d+)"))
      local oi = n and AlfaDatos.ObjetoInfo and AlfaDatos.ObjetoInfo(n)
      r[11] = ({ [2770] = 5, [2771] = 25, [2775] = 75, [3340] = 40, [4278] = 30, [2512] = 0, [2589] = 13, [4865] = 5, [159] = 1, [118] = 5 })[n] or (oi and oi.venta) or 0
      return unpack(r, 1, 17)
    end
  end
  if rawget(_G, "C_Item") then C_Item.GetItemInfo = real(C_Item.GetItemInfo) end
  GetItemInfo = real(rawget(_G, "GetItemInfo"))
end
local Ru = NS_OF("Alfa_Rutas")
local Cr, Ct, Cs, Vt, As = Ru.Cerrar, Ru.CerrarTodo, Ru.Conseguir, Ru.Vuelta, Ru.Asistente
local function limpio(t) return (tostring(t):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:]*:", ""):gsub("|r", ""):gsub("|T.-GoldIcon.-|t", "o"):gsub("|T.-SilverIcon.-|t", "p"):gsub("|T.-CopperIcon.-|t", "c"):gsub("|T.-|t", ""):gsub("\n", " / ")) end
local marco
local function correr(hasta)
  local quieto = 0
  for _ = 1, 4000 do
    RUN_TIMERS(1)
    if hasta and hasta() then break end
    if not Ru.Tareas.Alguna() then
      quieto = quieto + 1
      if quieto > (hasta and 60 or 3) then break end
    else quieto = 0 end
    if not marco then
      for _, f in ipairs(ALL_FRAMES()) do
        local fn = rawget(f, "_scripts") and f._scripts.OnUpdate
        if fn and (debug.getinfo(fn, "S").source or ""):find("Tareas.lua", 1, true) then marco = f break end
      end
    end
    if marco then FIRE(marco, "OnUpdate", 0.016) end
  end
  RUN_TIMERS(3)
end

-- Minería de Toxic (122): que Recolección la sepa, como en el juego
C_SkillInfo.GetNumSkillLines = function() return 5 end
do
  local LIN = { 185, 356, 129, 186, 164 }
  local NOM = { [185] = "Cocina", [356] = "Pesca", [129] = "Primeros auxilios", [186] = "Minería", [164] = "Herrería" }
  local por = C_SkillInfo.GetSkillLineInfoByID
  C_SkillInfo.GetSkillLineInfoByID = function(id, ...) local r = por(id, ...) if r and NOM[id] then r.name = NOM[id] r.skillLineID = id end return r end
  C_SkillInfo.GetSkillLineInfo = function(i) return C_SkillInfo.GetSkillLineInfoByID(LIN[i]) end
  local Rc = NS_OF("Alfa_Recoleccion")
  if Rc and Rc.R and Rc.R.LeerHabilidades then Rc.R.LeerHabilidades() end
  FIRE_EVENT("SKILL_LINES_CHANGED")
  RUN_TIMERS(3)
  for _, tipo in ipairs({ "hierbas", "mineria" }) do
    local l = AlfaRecoleccion and AlfaRecoleccion.LoQueJuntas and AlfaRecoleccion.LoQueJuntas(tipo) or {}
    local ids = {}
    for _, x in ipairs(l) do ids[#ids + 1] = tostring(x.item) .. "(" .. tostring(AlfaComercio and AlfaComercio.PrecioSubasta and AlfaComercio.PrecioSubasta(x.item)) .. ")" end
    print(("JUNTAS %s hab=%s: %s"):format(tipo, tostring(AlfaRecoleccion.Habilidad and AlfaRecoleccion.Habilidad(tipo)), table.concat(ids, ",")))
  end
end

PASO("como lo dejó Toxic", function()
  local g = Ru.Guia.Actual()
  print("TOX guía que sigue:", g and tostring(g.id), g and limpio(g.titulo or ""))
  print("TOX vuelta.Entregando:", Vt.Entregando(), " listas ahora:", Cr.ListasAhora())
  local av = Vt.Aviso()
  print("TOX el rastreador ofrece entregar:", av and limpio(av.titulo) or "NO")
  SNAPSHOTS = SNAPSHOTS or {}
  BANCO_LETRA = 0.64
  for _, pg in ipairs({ "inicio", "rutas", "planes" }) do
    N.Emitir("SHOW_OPTIONS", pg)
    RUN_TIMERS(3)
    local win = N.Ventana.frame
    local ent, l, b, w, h = DUMP(win)
    SNAPSHOTS["toxic-" .. pg] = { entries = ent, l = l, b = b, w = w, h = h }
    local bots = {}
    local function txt(f, hondo) local out = {} for _, c in ipairs(f._children or {}) do if c._kind == "FontString" then if c._shown and c:GetText() and c:GetText() ~= "" then out[#out + 1] = limpio(c:GetText()) end elseif c._kind ~= "Texture" and (hondo or 0) < 2 and c:IsShown() then local t = txt(c, (hondo or 0) + 1) if t ~= "" then out[#out + 1] = t end end end return table.concat(out, " · ") end
    local function bajar(f, h) if h > 24 then return end for _, c in ipairs(f._children or {}) do if c._kind ~= "Texture" and c._kind ~= "FontString" and c:IsVisible() then if c._kind == "Button" then local t = txt(c) if t ~= "" then local _, bb, _, hh = c:GetRect() print(("TOX   [%s] y=%d %s"):format(pg, bb and (bb + (hh or 0)) or -1, t:sub(1, 130))) end end bajar(c, h + 1) end end end
    bajar(win, 0)
    local _, wb, _, wh = win:GetRect()
    print("TOX   ventana de", wb, "a", wb + wh)
  end
  N.Ventana.frame:Hide()
end)

PASO("la flecha durante la vuelta", function()
  local Nav = N.Viaje
  print("FLE empieza", Vt.Empezar())
  local t0 = Nav.DestinoActual()
  print("FLE destino al empezar:", t0 and t0.titulo, t0 and t0.map)
  N.Emitir("ALFA_GUIA_PASO", 2, 1)
  RUN_TIMERS(3)
  local t1 = Nav.DestinoActual()
  print("FLE tras un cambio de paso de la guía, ¿la misma?", t0 == t1, t1 and t1.titulo, t1 and t1.map)
  Vt.Cancelar(true)
  RUN_TIMERS(1)
end)

PASO("entregar: Vuelta", function()
  local l, m = Vt.Listas()
  print("ENT listas", l and #l, m)
  for _, it in ipairs(l or {}) do print(("ENT   %d %s -> %s"):format(it.qid, limpio(it.titulo), it.p and (tostring(it.p.name) .. " en " .. tostring(Ru.Zona(it.p.map))) or "NO SÉ DÓNDE")) end
  print("ENT Empezar", Vt.Empezar())
  local e = Vt.Estado()
  print("ENT estado", e and e.i, e and e.total, e and e.parada and e.parada.nombre)
  Vt.Cancelar(true)
end)

PASO("entregar: una de Forever que el juego sí sabe dónde se entrega", function()
  QL.GetNextWaypoint = function(q) if q == 79363 then return 1437, 0.5, 0.5 end end
  if Ru.Ligero.OlvidarJuego then Ru.Ligero.OlvidarJuego() end
  local pj = Ru.Ligero.DelJuego(79363)
  local l = Vt.Listas()
  for _, it in ipairs(l or {}) do if it.qid == 79363 then print("FOR el juego sabe:", pj and pj.map, " la vuelta a entregar la ubica:", it.p ~= nil) end end
  QL.GetNextWaypoint = nil
  Ru.Ligero.OlvidarJuego()
end)

PASO("entregar: una sola lista", function()
  LOG[6612], LOG[79363] = false, false
  print("ENT1 Empezar con UNA lista", Vt.Empezar())
  print("ENT1 aviso del rastreador:", Vt.Aviso() and limpio(Vt.Aviso().titulo) or "nada")
  LOG[6612], LOG[79363] = true, true
end)

PASO("cerrar con Solo listas", function()
  local p = Ru.Personaje()
  local inc = {}
  for q in pairs(p.incluir) do inc[#inc + 1] = q end
  print("CER incluir guardado:", #inc, table.concat(inc, ","))
  for _, conIncluir in ipairs({ true, false }) do
    p.incluir = conIncluir and { [1199] = true, [1275] = true, [303] = true, [88756] = true, [98283] = true } or {}
    p.marcas = {}
    Ct.Abrir({ origen = "pagina", filtro = "listas" })
    correr(function() return Ct.Estado().fase ~= "preparando" end)
    local st = Ct.Estado()
    print("CER con lo metido antes:", conIncluir, "fase", st.fase, limpio(st.grande), "|", limpio(st.linea))
    for _, it in ipairs(Cr.Lista() or {}) do
      print(("CER   %d lista=%s entra=%s despues=%s zona=%s"):format(it.id, tostring(it.listo), tostring(Cr.Entra(it)), tostring(it.despues), tostring(it.zona and Ru.Zona(it.zona))))
    end
    for i, x in ipairs(st.paradas or {}) do print("CER   parada " .. i .. ": " .. limpio(x.titulo) .. " :: " .. limpio(x.sub)) end
  end
  if Ct.Ventana() then
    local ent, l, b, w, h = DUMP(Ct.Ventana())
    SNAPSHOTS = SNAPSHOTS or {}
    SNAPSHOTS["159-menu-cerrar"] = { entries = ent, l = l, b = b, w = w, h = h }
    Ct.Ventana():Hide()
  end
end)

PASO("oro", function()
  local LUG = { { "Menethil", 1437, 0.10, 0.58, "Los Humedales" }, { "Bahía del Botín", 1434, 0.27, 0.77, "Vega de Tuercespina" }, { "Theramore", 1445, 0.66, 0.46, "Marjal Revolcafango" }, { "Ventormenta", 1453, 0.60, 0.70, "Ventormenta" } }
  for _, x in ipairs(LUG) do
    FIEL_POSICION_MAPA(x[2], x[3], x[4])
    ZONA = x[5]
    FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
    RUN_TIMERS(2)
    if Cs.OlvidarDonde then Cs.OlvidarDonde() end
    for _, oro in ipairs(x[2] == 1437 and { 10, 25, 30, 50, 100 } or { 30, 100 }) do
      local r = Cs.Oro(oro * 10000)
      print(("ORO %s meta=%d falta=%s opciones=%d quitadasPorLentas=%s"):format(x[1], oro, limpio(N.DineroTexto(r.falta, true)), #r.opciones, tostring(r.lentas)))
      for i, o in ipairs(r.opciones) do print(("ORO    %d [%s] %s :: %s :: %s min, %s por hora"):format(i, o.clave, limpio(o.titulo), limpio(o.texto), tostring(o.minutos), o.porHora and limpio(N.DineroTexto(o.porHora, true)) or "?")) end
    end
    local tope = Cs.TOPE_MIN
    Cs.TOPE_MIN = 1e9
    local r = Cs.Oro(100 * 10000)
    for i, o in ipairs(r.opciones) do print(("ORO    sin tope %d [%s] %s :: %s min, %s por hora"):format(i, o.clave, limpio(o.titulo), tostring(o.minutos), o.porHora and limpio(N.DineroTexto(o.porHora, true)) or "?")) end
    Cs.TOPE_MIN = tope
    local caza = Cs.Cazar(100000)
    print("ORO caza:", caza and (caza.zona .. " npc=" .. caza.npc .. " valor=" .. caza.valor) or "nada que proponer")
  end
  FIEL_POSICION_MAPA(1437, 0.10, 0.58) ZONA = "Los Humedales"
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA") RUN_TIMERS(2)
end)

PASO("plantilla oro", function()
  for _, cl in ipairs({ "oro", "rapido" }) do
    local r = Ru.DesdePlantilla(cl)
    print("PLANT", cl, r and r.nombre, r and #r.tramos)
    if r and Ru.Seguir then
      local ok, e = pcall(Ru.Seguir, r)
      correr()
      local g = Ru.Guia.Actual()
      print("PLANT   guía:", g and limpio(g.titulo or g.title), g and #(g.pasos or {}))
      for i, p in ipairs(g and g.pasos or {}) do
        if i <= 16 then
          local o = p.objetivos and p.objetivos[1]
          print(("PLANT     %d %s | %s %s"):format(i, limpio(p.titulo or p.title or "?"), o and tostring(o.tipo) or "?", o and o.map and tostring(Ru.Zona(o.map)) or (o and o.candidatos and o.candidatos[1] and tostring(Ru.Zona(o.candidatos[1].map)) or "")))
        end
      end
    end
  end
end)

PASO("el asistente ¿Qué quieres hacer?", function()
  for _, cam in ipairs({ "nivel", "profesiones", "oro", "mazmorras", "planes" }) do
    for i, o in ipairs(As.Opciones(cam)) do print(("ASIS %s %d %s :: %s"):format(cam, i, limpio(o.titulo), limpio(o.texto))) end
  end
  SNAPSHOTS = SNAPSHOTS or {}
  for _, cam in ipairs({ "", "oro" }) do
    As.Abrir(cam ~= "" and cam or nil)
    RUN_TIMERS(2)
    local f = rawget(_G, "AlfaAsistente")
    local ent, l, b, w, h = DUMP(f)
    SNAPSHOTS["159-menu-asistente" .. (cam ~= "" and ("-" .. cam) or "")] = { entries = ent, l = l, b = b, w = w, h = h }
    f:Hide()
  end
  if Ru.VistaConseguir then
    Ru.VistaConseguir.Abrir("100 de oro")
    correr()
    for _, f in ipairs(ALL_FRAMES()) do
      local n = f.GetName and f:GetName()
      if n and n:find("Conseguir") and f:IsShown() then
        local ent, l, b, w, h = DUMP(f)
        SNAPSHOTS["159-menu-conseguir"] = { entries = ent, l = l, b = b, w = w, h = h }
        f:Hide()
        break
      end
    end
  end
end)

PASO("30 minutos", function()
  local T = NS_OF("Alfa_Inicio").Tiempo
  for _, m in ipairs({ 30, 60 }) do
    local pl = T.Armar(m)
    print("RATO", m, pl and #pl.pasos)
    for i, p in ipairs(pl and pl.pasos or {}) do print(("RATO   %d %s :: %s :: %s min"):format(i, limpio(p.titulo), limpio(p.texto), tostring(p.min))) end
  end
end)
PRUEBA_FIN()
