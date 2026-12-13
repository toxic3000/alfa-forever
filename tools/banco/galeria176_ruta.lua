-- banco: BANCO_FIEL=1
-- banco: BANCO_ESCALA=1
-- Foto de la 1.7.6 (Sin ir y venir) para el cartel: el recuadro de una guía de nivel al final de la ruta, en Cuna del
-- Invierno. Queda una misión de este lado del mar (Silithus) y dos del otro (las Tierras de la Peste del Este): la guía
-- te da primero la de este lado y cruzas una vez. La misma idea de prueba_176_sin_ir_y_venir, con nombres inventados.
-- Solo toma la foto «176-recuadro-ruta».
PRUEBA_AREA("foto del recuadro 1.7.6")
JUGADOR_TOXIC()
local nivel = 58
UnitLevel = function() return nivel end
UnitEffectiveLevel = UnitLevel
local log, hechas = {}, {}
local QL = C_QuestLog
QL.IsQuestFlaggedCompleted = function(q) return hechas[q] == true end
QL.GetAllCompletedQuestIDs = function() local l = {} for q in pairs(hechas) do l[#l + 1] = q end return l end
QL.IsOnQuest = function(q) return log[q] ~= nil end
QL.ReadyForTurnIn = function(q) return log[q] ~= nil and log[q].lista == true end
QL.IsComplete = QL.ReadyForTurnIn
QL.GetQuestObjectives = function(q) return log[q] and { { text = "Bichos: 0/8", type = "monster", finished = log[q].lista, numFulfilled = log[q].lista and 8 or 0, numRequired = 8 } } or {} end
local NOMBRE = { [990501] = "Savia podrida", [990502] = "Aguijones en la arena", [990503] = "Cenizas en el viento",
  [990504] = "La última vigilia", [990505] = "Huellas en la nieve", [990506] = "El paso del alba" }
QL.GetTitleForQuestID = function(q) return NOMBRE[q] or ("Misión " .. q) end
PRUEBA_ENTRAR()

local N, G, AD = AlfaNucleo, rawget(_G, "AlfaGuia"), AlfaDatos
local P = G._p
if N.Entrando then N.Entrando = function() return false end end
N.PonerAjuste("ui.compact", true)
AD.Cargar()

-- Frondavil, Silithus y Cuna del Invierno (Kalimdor, 1); las Tierras de la Peste del Este (Reinos del Este, 0)
local FRONDAVIL, SILITHUS, PESTE, CUNA = { 1, 6205, -1947 }, { 1, -6815, 730 }, { 0, 2280, -5300 }, { 1, 6723, -4659 }
local NOMBRE_PNJ = { [990501] = "Guardabosques Musgo", [990502] = "Vigía Duna", [990503] = "Hermana Ceniza", [990504] = "Capitán Alba",
  [990505] = "Rastreadora Escarcha", [990506] = "Hermano Alba", [990551] = "Brote corrupto", [990552] = "Aguijón de la colmena",
  [990553] = "Necrófago errante", [990554] = "Esqueleto del camino", [990555] = "Lobo de escarcha", [990556] = "Gárgola del paso" }
local PNJ, MIS = {}, {}
local function mision(q, lugar, antes)
  PNJ[q], PNJ[q + 50] = { lugar[1], lugar[2] + (q % 10) * 15, lugar[3] }, { lugar[1], lugar[2] + 60, lugar[3] + 60 }
  MIS[q] = { nivel = 58, min = 52, xp = 6500, inicio = { q }, fin = { q }, objetivos = { 1, q + 50, 8 }, antes = antes }
end
-- Frondavil · Silithus (se abre después) · Tierras de la Peste (y dos que se abren después) · Cuna del Invierno
local ABRE = { 990505 }
mision(990501, FRONDAVIL) mision(990502, SILITHUS, ABRE)
mision(990503, PESTE) mision(990504, PESTE, ABRE) mision(990506, PESTE, ABRE)
mision(990505, CUNA)
local misionReal, mundoReal, infoReal, nombreReal = AD.Mision, AD.Mundo, AD.Info, AD.Nombre
AD.Mision = function(q, ...) return MIS[q] or misionReal(q, ...) end
AD.Mundo = function(r, ...) local p = PNJ[r] if p then return { { c = p[1], wx = p[2], wy = p[3], r = 0 } } end return mundoReal(r, ...) end
AD.Info = function(r, ...) if PNJ[r] then return { nivel = { 58, 58 } } end return infoReal(r, ...) end
AD.Nombre = function(tipo, id, ...) if tipo == "pnj" and NOMBRE_PNJ[id] then return NOMBRE_PNJ[id] end return nombreReal(tipo, id, ...) end

local function linea(q) return format("A%d@%d\nH%d\nE%d@%d", q, q, q, q, q) end
G.Registrar({ id = "zz/ida/foto", esquema = 1, niveles = { 55, 60 }, zona = 1452, titulo = "Cuna del Invierno", pasos = table.concat({
  "Z1448 57", linea(990501), "Z1451 58", linea(990502), "Z1423 58", linea(990503), linea(990504), linea(990506),
  "Z1452 58", linea(990505) }, "\n") })

local function evaluar() P.OlvidarCompletas() P.Pedir(true) RUN_TIMERS(2) end
local function meta() evaluar() local _, v = G.PasoVivo() return v and v.objetivos[v.flecha or v.actual or 0] end
FIEL_POSICION(FRONDAVIL[1], FRONDAVIL[2] + 20, FRONDAVIL[3])
REVISA(G.Abrir("zz/ida/foto"), "no abrió la guía")
evaluar()
-- jugar la ruta hasta que la guía pida lo que quedó de este lado (Silithus)
local o
for _ = 1, 30 do
  o = meta()
  if not o or (o.tipo == "aceptar" and o.mision == 990502) then break end
  local w = o.mundo
  if w and w.c then FIEL_POSICION(w.c, w.wx, w.wy) end
  local q = o.mision
  if o.tipo == "aceptar" then log[q] = { lista = false } FIRE_EVENT("QUEST_ACCEPTED", q)
  elseif o.tipo == "hacer" then log[q].lista = true FIRE_EVENT("QUEST_LOG_UPDATE")
  elseif o.tipo == "entregar" then log[q], hechas[q] = nil, true FIRE_EVENT("QUEST_TURNED_IN", q, 0, 0)
  else break end
  evaluar()
end
REVISA(o and o.tipo == "aceptar" and o.mision == 990502, "la guía no pide primero lo de este lado: " .. tostring(o and o.tipo) .. " " .. tostring(o and o.mision))
REVISA(hechas[990505] and not hechas[990504], "no llegó al final de la ruta con lo del otro lado pendiente")

local Rs = NS_OF("Alfa_Rutas").Rastreador
local Bt = NS_OF("Alfa_Comodidades").Botones
Rs.Mostrar()
Bt.Repasar() RUN_TIMERS(2) Rs.Pintar() RUN_TIMERS(1)
local marco = rawget(_G, "AlfaRastreador")
local l = {}
local function ver(f)
  if not f:IsShown() then return end
  for _, r in ipairs({ f:GetRegions() }) do
    if r.GetText and r:IsShown() and (r:GetText() or "") ~= "" and (r:GetAlpha() or 1) > 0.05 then
      l[#l + 1] = (r:GetText():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("\n", " / "))
    end
  end
  for _, h in ipairs({ f:GetChildren() }) do if (h:GetAlpha() or 1) > 0.05 then ver(h) end end
end
if marco then ver(marco) end
print("FOTO ruta: " .. table.concat(l, " | "))
REVISA(marco and marco:IsShown(), "no se ve el recuadro")
if marco and marco:IsShown() then
  local botones = {}
  for _, n in ipairs({ "AlfaTargetButton", "AlfaQuestItemButton", "AlfaHearthButton", "AlfaRareButton" }) do
    local x = rawget(_G, n)
    if x and x:IsShown() then botones[#botones + 1] = x end
  end
  local entries, x0, y0, w, h = DUMP(marco, botones)
  SNAPSHOTS["176-recuadro-ruta"] = { entries = entries, l = x0, b = y0, w = w, h = h }
end
PRUEBA_FIN("foto del recuadro 1.7.6")
