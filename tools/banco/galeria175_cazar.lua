-- banco: BANCO_FIEL=1
-- banco: BANCO_ESCALA=1
-- Foto de la 1.7.5 (Menos mar) para el cartel: el recuadro de una guía de nivel que, antes de cruzar el mar, te pone
-- a cazar aquí porque una misión de este lado solo espera tu nivel. La misma guía inventada de prueba_175_menos_mar,
-- con nombres inventados. Solo toma la foto «175-recuadro-cazar».
PRUEBA_AREA("foto del recuadro 1.7.5")
JUGADOR_TOXIC()
local nivel = 39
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
local NOMBRE = { [990101] = "Fauces en el pantano", [990102] = "Cofres en la bahía", [990103] = "Huellas en el marjal" }
QL.GetTitleForQuestID = function(q) return NOMBRE[q] or ("Misión " .. q) end
PRUEBA_ENTRAR()

local N, G, AD = AlfaNucleo, rawget(_G, "AlfaGuia"), AlfaDatos
local P = G._p
if N.Entrando then N.Entrando = function() return false end end
N.PonerAjuste("ui.compact", true)
AD.Cargar()

local PNJ = { [990101] = { 0, -10450, -3260 }, [990102] = { 0, -14453, 490 }, [990103] = { 1, -3132, -2937 }, [990111] = { 0, -10509, -3653 },
  [990112] = { 0, -14300, 400 }, [990113] = { 1, -3300, -2900 } }
local NOMBRE_PNJ = { [990101] = "Vigía Brasa", [990102] = "Capitana Ola", [990103] = "Rastreadora Lluvia", [990111] = "Lagarto del fango",
  [990112] = "Saqueador de la bahía", [990113] = "Cieno del marjal" }
local MIS = {
  [990101] = { nivel = 39, min = 35, xp = 3500, inicio = { 990101 }, fin = { 990101 }, objetivos = { 1, 990111, 8 } },
  [990102] = { nivel = 44, min = 35, xp = 3750, inicio = { 990102 }, fin = { 990102 }, objetivos = { 1, 990112, 8 } },
  [990103] = { nivel = 43, min = 38, xp = 3600, inicio = { 990103 }, fin = { 990103 }, objetivos = { 1, 990113, 8 } },
}
local misionReal, mundoReal, infoReal, nombreReal = AD.Mision, AD.Mundo, AD.Info, AD.Nombre
AD.Mision = function(q, ...) return MIS[q] or misionReal(q, ...) end
AD.Mundo = function(r, ...) local p = PNJ[r] if p then return { { c = p[1], wx = p[2], wy = p[3], r = 0 } } end return mundoReal(r, ...) end
AD.Info = function(r, ...) if PNJ[r] then return { nivel = { 40, 40 } } end return infoReal(r, ...) end
AD.Nombre = function(tipo, id, ...) if tipo == "pnj" and NOMBRE_PNJ[id] then return NOMBRE_PNJ[id] end return nombreReal(tipo, id, ...) end

G.Registrar({ id = "zz/mar/foto", esquema = 1, niveles = { 38, 45 }, zona = 1435, titulo = "Pantano de las Penas", pasos = [[
Z1435 39
A990101@990101
H990101
E990101@990101
S41v38,40=0,-10509,-3653,176
Z1434 40
A990102@990102
H990102
E990102@990102
Z1445 41
A990103@990103
H990103
E990103@990103
]] })

local function evaluar() P.OlvidarCompletas() P.Pedir(true) RUN_TIMERS(2) end
local function meta() evaluar() local _, v = G.PasoVivo() return v and v.objetivos[v.flecha or v.actual or 0] end
local p = PNJ[990101]
FIEL_POSICION(p[1], p[2] + 20, p[3])
REVISA(G.Abrir("zz/mar/foto"), "no abrió la guía")
evaluar()
-- lo del Pantano: tomar, hacer y entregar
log[990101] = { lista = false } FIRE_EVENT("QUEST_ACCEPTED", 990101) evaluar()
log[990101].lista = true FIRE_EVENT("QUEST_LOG_UPDATE") evaluar()
log[990101], hechas[990101] = nil, true FIRE_EVENT("QUEST_TURNED_IN", 990101, 0, 0) evaluar()
-- un rato después, ya cazando junto a los lagartos (8 de cada 10 partes del nivel 40)
local c = PNJ[990111]
FIEL_POSICION(c[1], c[2] + 40, c[3] - 30)
local o = meta()
REVISA(o and o.tipo == "subir", "la guía no te pone a cazar aquí: " .. tostring(o and o.tipo))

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
print("FOTO cazar: " .. table.concat(l, " | "))
REVISA(marco and marco:IsShown(), "no se ve el recuadro")
if marco and marco:IsShown() then
  local botones = {}
  for _, n in ipairs({ "AlfaTargetButton", "AlfaQuestItemButton", "AlfaHearthButton", "AlfaRareButton" }) do
    local x = rawget(_G, n)
    if x and x:IsShown() then botones[#botones + 1] = x end
  end
  local entries, x0, y0, w, h = DUMP(marco, botones)
  SNAPSHOTS["175-recuadro-cazar"] = { entries = entries, l = x0, b = y0, w = w, h = h }
end
PRUEBA_FIN("foto del recuadro 1.7.5")
