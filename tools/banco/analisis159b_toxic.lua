-- banco: BANCO_FIEL=1
-- Análisis (07/12/2026): lo que ve Toxic con su guía 30-40 desde Costasur, nivel 35: a qué lo manda meta por meta,
-- cuánto viaja y qué dice el rastreador. Solo mide. TX_METAS=40
PRUEBA_AREA("1.5.9b toxic")
local format, floor, max, sqrt = string.format, math.floor, math.max, math.sqrt
local METAS = tonumber(os.getenv("TX_METAS") or "40")
local GUIA = os.getenv("TX_GUIA") or "a/humano/4"
local nivel = tonumber(os.getenv("TX_NIVEL") or "35")
JUGADOR_TOXIC()
UnitLevel = function() return nivel end
UnitEffectiveLevel = UnitLevel
local log, hechas, bolsa = {}, {}, {}
local QL = C_QuestLog
QL.IsQuestFlaggedCompleted = function(q) return hechas[q] == true end
QL.GetAllCompletedQuestIDs = function() local l = {} for q in pairs(hechas) do l[#l + 1] = q end return l end
QL.IsOnQuest = function(q) return log[q] ~= nil end
QL.ReadyForTurnIn = function(q) return log[q] ~= nil and log[q].lista == true end
QL.IsComplete = QL.ReadyForTurnIn
QL.GetQuestObjectives = function(q)
  local out = {}
  for i, o in ipairs(log[q] and log[q].objs or {}) do out[i] = { text = "obj " .. i, type = "monster", finished = o[1], numFulfilled = o[2], numRequired = o[3] } end
  return out
end
QL.GetTitleForQuestID = function(q) return "Mision " .. q end
local cam = CAMINANTE({ c = 0, wx = -801.4, wy = -530.7, fps = 30, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local V, G, AD = N.Viaje, AlfaGuia, AlfaDatos
local P = G._p
N.Cliente.CuantosObjetos = function(id) return bolsa[id] or 0 end
AD.Cargar()
local cargar = (rawget(_G, "C_AddOns") and C_AddOns.LoadAddOn) or LoadAddOn
cargar("Alfa_Guias") cargar("Alfa_Guias_Alianza_1") cargar("Alfa_Guias_Alianza_2")
-- lo hecho: las guías de antes, enteras
for _, id in ipairs({ "a/humano/1", "a/humano/2", "a/humano/3" }) do
  for _, p in ipairs(P.Pasos(id) or {}) do
    for _, o in ipairs(p.objetivos) do if o.tipo == "entregar" then hechas[o.mision] = true end end
  end
end
for _, q in ipairs({ 1453, 565, 659, 510, 511, 514, 525, 505, 500, 564, 186, 187, 191, 194, 195, 203, 215, 201, 198, 98, 225, 227 }) do hechas[q] = true end
local function tomar(q, lista)
  local m = AD.Mision(q) or {}
  local objs = {}
  for k = 1, #(m.objetivos or {}) - 2, 3 do objs[#objs + 1] = { lista or false, 0, max(1, m.objetivos[k + 2] or 1) } end
  log[q] = { objs = objs, lista = lista or #objs == 0 }
end
for q, l in pairs({ [1275] = false, [204] = false, [1199] = false, [303] = false }) do tomar(q, l) end
P.Olvidar() P.OlvidarParaTi() P.OlvidarCompletas()
local function evaluar() P.OlvidarCompletas() P.Pedir(true) end
print("abrir", G.Abrir(GUIA))
evaluar() cam:Andar(1, "quieto")
print("avance", G.Avance())
local AlDia = NS_OF("Alfa_Rutas").AlDia
if os.getenv("TX_ALDIA") then print("al dia", AlDia.Aplicar(true)) evaluar() end
local total = 0
for k = 1, METAS do
  evaluar()
  local i, v = G.PasoVivo()
  if not i then print("sin paso") break end
  local j = v.flecha or v.actual
  local o = j and v.objetivos[j]
  if not o then print(i, "espera", v.texto) G.Omitir(i)
  else
    local w = o.mundo
    local seg, txt = 0, "sin lugar"
    if w and w.c then
      local s = V.SegundosEntre and V.SegundosEntre(cam.c, cam.x, cam.y, w.c, w.wx, w.wy)
      seg = type(s) == "number" and s or 0
      txt = format("%d yd recta, %.1f min", w.c == cam.c and sqrt((w.wx - cam.x) ^ 2 + (w.wy - cam.y) ^ 2) or -1, seg / 60)
    end
    total = total + seg
    print(format("META %d paso %d [%s] %s | sec %s | %s", k, i, o.tipo, tostring(o.texto or v.texto), tostring(v.seccion), txt))
    if w and w.c then PANTALLA_DE_CARGA(w.c, w.wx, w.wy) cam:Andar(0.5, "quieto") end
    local q = o.mision
    if o.tipo == "aceptar" then if o.estado == "abierta" then tomar(q) FIRE_EVENT("QUEST_ACCEPTED", q) FIRE_EVENT("QUEST_LOG_UPDATE") else print("   ", o.estado, o.motivo) G.Omitir(i) end
    elseif o.tipo == "hacer" then if log[q] then for _, x in ipairs(log[q].objs) do x[1] = true end log[q].lista = true FIRE_EVENT("QUEST_LOG_UPDATE") else print("   no la llevas") G.Omitir(i) end
    elseif o.tipo == "entregar" then if log[q] then log[q] = nil hechas[q] = true FIRE_EVENT("QUEST_TURNED_IN", q, 0, 0) FIRE_EVENT("QUEST_LOG_UPDATE") else print("   no la llevas", o.estado, o.motivo) G.Omitir(i) end
    elseif o.tipo == "subir" then nivel = o.nivel or nivel + 1 FIRE_EVENT("PLAYER_LEVEL_UP", nivel)
    else P.RevisarLlegada() evaluar() if G.PasoVivo() == i then G.Omitir(i) end end
  end
end
print("total viaje min", floor(total / 60))
PRUEBA_FIN("1.5.9b toxic")
