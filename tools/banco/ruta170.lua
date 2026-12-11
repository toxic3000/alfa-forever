-- 1.7.0 (frente R, la ruta y el recuadro): el mundo de las pruebas, con el caso que mando Toxic el 10/12.
-- Un guerrero de la Alianza en las Tierras Altas de Arathi, junto al Refugio de la Zaga, con su registro de esa
-- tarde, sus ajustes (tema Fogata, acento de clase, rastreador compacto) y un objeto en las bolsas que empieza una
-- mision. Se carga ANTES de entrar (dofile desde la escena) y luego R170.Entrar().
--   R170.log = { [mision] = lista? }        R170.orden = { mision, ... }       R170.hechas = { [mision] = true }
--   R170.Tomar(q, lista) R170.Terminar(q) R170.Entregar(q, op) R170.Abandonar(q)
--       op.tarde = segundos que el juego tarda en poner la mision entre las completadas
--       op.sinMarca = el juego nunca la marca como completada (una repetible)
--   R170.Correr(hasta)                      corre las tareas de fondo hasta que no quede ninguna (o hasta() sea si)
--   R170.Cuadros(hasta, segundos, fps)      lo mismo con cuadros y reloj de verdad (para lo que espera tiempo)
--   R170.Ir(mapa, x, y)                     te mueve (0-1) y avisa
R170 = { log = {}, orden = {}, hechas = {}, metas = {}, nombres = {}, bolsa = {}, nivel = 36 }
local T = R170
T.TITULOS = { [322] = "Brazo bendito", [187] = "Caza del tigre", [6612] = "Cocina de campamento", [79363] = "Carta sellada",
  [657] = "Manos atadas", [660] = "Escolta", [691] = "Cabezas de ogro", [642] = "La princesa atrapada", [651] = "Piedras de la ruina",
  [1275] = "Investigando la corrupcion", [204] = "Malas hierbas", [1199] = "Capas del Crepusculo", [303] = "Los enanos oscuros" }

local QL = C_QuestLog
local function vivas() local out = {} for _, q in ipairs(T.orden) do if T.log[q] ~= nil then out[#out + 1] = q end end return out end
T.Vivas = vivas
QL.IsOnQuest = function(q) return T.log[q] ~= nil end
QL.ReadyForTurnIn = function(q) return T.log[q] == true end
QL.IsComplete = function(q) return T.log[q] == true end
QL.IsFailed = function() return false end
QL.GetQuestObjectives = function(q)
  if T.log[q] == nil then return {} end
  local m = T.metas[q]
  if m then
    local out = {}
    for i, o in ipairs(m) do
      local n = T.log[q] and o[3] or o[2]
      out[i] = { text = o[1] .. ": " .. n .. "/" .. o[3], type = o[4] or "monster", finished = n >= o[3], numFulfilled = n, numRequired = o[3] }
    end
    return out
  end
  return { { text = "Algo: " .. (T.log[q] and "5/5" or "1/5"), type = "monster", finished = T.log[q], numFulfilled = T.log[q] and 5 or 1, numRequired = 5 } }
end
QL.GetNumQuestLogEntries = function() return #vivas(), #vivas() end
QL.GetLogIndexForQuestID = function(q) for i, x in ipairs(vivas()) do if x == q then return i end end return nil end
QL.IsQuestFlaggedCompleted = function(q) return T.hechas[q] == true end
QL.GetAllCompletedQuestIDs = function() local out = {} for q in pairs(T.hechas) do out[#out + 1] = q end table.sort(out) return out end
QL.GetTitleForQuestID = function(q) return T.TITULOS[q] or (T.log[q] ~= nil and ("Mision " .. q)) or nil end
QL.GetQuestDifficultyLevel = function() return 35 end
QL.GetInfo = function(i) local q = vivas()[i] return q and { questID = q, title = QL.GetTitleForQuestID(q), isHeader = false, isHidden = false, level = 35 } or nil end

-- Las bolsas: { [objeto] = { mision que empieza | nil, nombre } }
local C = rawget(_G, "C_Container") or {}
C_Container = C
local function enBolsa(b, r) return b == 0 and T.bolsa[r] or nil end
local nAntes, iAntes, qAntes = C.GetContainerNumSlots, C.GetContainerItemInfo, C.GetContainerItemQuestInfo
C.GetContainerNumSlots = function(b, ...) if b == 0 then return 16 end return nAntes and nAntes(b, ...) or 0 end
C.GetContainerItemInfo = function(b, r, ...)
  local o = enBolsa(b, r)
  if o then return { itemID = o.id, stackCount = o.n or 1, iconFileID = 134939, itemName = o.nombre, hyperlink = "|cffffffff|Hitem:" .. o.id .. "|h[" .. o.nombre .. "]|h|r" } end
  if b == 0 then return nil end
  return iAntes and iAntes(b, r, ...) or nil
end
C.GetContainerItemQuestInfo = function(b, r, ...)
  local o = enBolsa(b, r)
  if o then return { isQuestItem = o.mision ~= nil, questID = o.mision, isActive = o.mision and T.log[o.mision] ~= nil or false } end
  return qAntes and qAntes(b, r, ...) or {}
end

-- El jugador de Toxic, en el nivel de esa tarde.
JUGADOR_TOXIC()
do
  local ul = UnitLevel
  UnitLevel = function(u, ...) if u == nil or u == "player" then return T.nivel end return ul(u, ...) end
  UnitEffectiveLevel = UnitLevel
end

function T.Poner(lista)
  T.log, T.orden = {}, {}
  for _, e in ipairs(lista) do
    local q, si = e, false
    if type(e) == "table" then q, si = e[1], e[2] and true or false end
    T.log[q] = si
    T.orden[#T.orden + 1] = q
  end
end
-- Su registro del 10/12 (los numeros de mision y si estaban listas, de lo guardado)
T.REGISTRO = { { 322, true }, 1275, 204, 1199, 303, 657, 691, 642, 651 }
T.Poner(T.REGISTRO)

function T.Entrar(op)
  op = op or {}
  AlfaDB = type(AlfaDB) == "table" and AlfaDB or {}
  PRUEBA_ENTRAR()
  local N = AlfaNucleo
  T.N, T.K, T.Ru = N, N.Kit, NS_OF("Alfa_Rutas")
  if N.Entrando then N.Entrando = function() return false end end
  if op.ajustes ~= false then
    N.PonerAjuste("ui.skin", "fogata")
    N.PonerAjuste("ui.classAccent", true)
    N.PonerAjuste("ui.compact", true)
  end
  T.Ir(1417, 0.506, 0.450) -- donde estaba en la captura
  FIRE_EVENT("QUEST_LOG_UPDATE")
  RUN_TIMERS(3)
  AlfaDatos.Cargar()
  if N.Viaje.Cargar then N.Viaje.Cargar() end
  RUN_TIMERS(3)
  return N
end
function T.Ir(mapa, x, y)
  FIEL_POSICION_MAPA(mapa, x, y)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  RUN_TIMERS(2)
end

local marco
function T.Correr(hasta, tope)
  local Ru = T.Ru
  local quieto, cuadros = 0, 0
  for _ = 1, tope or 6000 do
    RUN_TIMERS(1)
    if hasta and hasta() then break end
    if Ru.Tareas.Alguna() then quieto = 0 else quieto = quieto + 1 end
    if quieto > 5 then break end
    if not marco then
      for _, f in ipairs(ALL_FRAMES()) do
        local fn = rawget(f, "_scripts") and f._scripts.OnUpdate
        if fn and (debug.getinfo(fn, "S").source or ""):find("Tareas.lua", 1, true) then marco = f break end
      end
    end
    if marco and marco:IsShown() then FIRE(marco, "OnUpdate", 0.016) end
    cuadros = cuadros + 1
  end
  RUN_TIMERS(3)
  return cuadros
end

-- Como el juego: cuadros de verdad (fps) y cada temporizador con su espera, hasta que hasta() sea cierto o pasen
-- `tope` segundos -> segundos de juego que tomo, el cuadro mas largo (ms)
function T.Cuadros(hasta, tope, fps)
  RELOJ_FIEL()
  fps = fps or 30
  local t0, peor = NOW, 0
  while NOW - t0 < (tope or 20) do
    local r0 = os.clock()
    CUADRO_JUEGO(1 / fps)
    peor = math.max(peor, (os.clock() - r0) * 1000)
    if hasta and hasta() then break end
  end
  return NOW - t0, peor
end

local function diario()
  FIRE_EVENT("QUEST_LOG_UPDATE")
  if T.N.RevisarDiario then T.N.RevisarDiario() end
  RUN_TIMERS(3)
end
T.Diario = diario
function T.Tomar(q, lista)
  T.log[q] = lista and true or false
  local esta
  for _, x in ipairs(T.orden) do if x == q then esta = true end end
  if not esta then T.orden[#T.orden + 1] = q end
  FIRE_EVENT("QUEST_ACCEPTED", q)
  diario()
end
function T.Terminar(q) T.log[q] = true diario() end
function T.Entregar(q, op)
  op = op or {}
  T.log[q] = nil
  if not op.tarde and not op.sinMarca then T.hechas[q] = true end
  FIRE_EVENT("QUEST_TURNED_IN", q, 100, 0)
  FIRE_EVENT("QUEST_REMOVED", q)
  diario()
  if op.tarde then
    T.hechas[q] = true -- (el juego la pone un rato despues, sin otro aviso)
    RUN_TIMERS(op.tarde)
  end
end
function T.Abandonar(q)
  T.log[q] = nil
  FIRE_EVENT("QUEST_REMOVED", q)
  diario()
end

T.BOTONES = { "AlfaTargetButton", "AlfaQuestItemButton", "AlfaHearthButton", "AlfaRareButton" }
-- El marco del rastreador, desde cualquiera de sus piezas.
function T.Recuadro() return rawget(_G, "AlfaRastreador") end
-- Los textos que se ven en un marco (y en sus hijos visibles): { { t, x, y, w, h, fs }, ... }
function T.Textos(raiz)
  local out = {}
  local function ver(f)
    if not f:IsShown() then return end
    for _, r in ipairs({ f:GetRegions() }) do
      if r.GetText and r:IsShown() and (r:GetText() or "") ~= "" and (r:GetAlpha() or 1) > 0.05 then out[#out + 1] = { t = r:GetText(), fs = r } end
    end
    for _, h in ipairs({ f:GetChildren() }) do if (h:GetAlpha() or 1) > 0.05 then ver(h) end end
  end
  if raiz and raiz:IsVisible() then ver(raiz) end
  return out
end
function T.Dice(raiz, texto)
  for _, x in ipairs(T.Textos(raiz)) do if x.t:find(texto, 1, true) then return x end end
  return nil
end
SNAPSHOTS = SNAPSHOTS or {}
function T.Foto(nombre, marcoFoto)
  marcoFoto = marcoFoto or T.Recuadro()
  if not (marcoFoto and marcoFoto:IsShown()) then NOTE("foto", "no salio «" .. nombre .. "»") return end
  -- (los botones del paso no son hijos del recuadro: van encima, en su lugar de la pantalla)
  local botones = {}
  for _, n in ipairs(T.BOTONES) do
    local x = rawget(_G, n)
    if x and x:IsShown() then botones[#botones + 1] = x end
  end
  local entries, l, b, w, h = DUMP(marcoFoto, botones)
  SNAPSHOTS[nombre] = { entries = entries, l = l, b = b, w = w, h = h }
end
