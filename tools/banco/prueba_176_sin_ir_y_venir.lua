-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.6: sin ir y venir.
--
-- En el banco (prueba_150_jugador) el celeste de la Alianza cruzaba el mar 14 veces y su plan 13; 8 del 52 al 60
-- (docs/notas-1.7.6/ir-y-venir.md). Dos causas, cada una con su guía inventada (Kalimdor y los Reinos del Este, nivel 57):
--
-- 1. «Lo de la misma zona» lo llevaba a una estancia vieja (Frondavil, de una parte de atrás de la ruta), y desde ahí la
--    guía volvía a recorrer la ruta desde esa parte: cruzaba a lo que quedó en las Tierras de la Peste y regresaba por
--    lo que seguía en Kalimdor. Ahora la ruta sigue desde donde ibas (g.desde, AlDia.lua). Falla con la 1.7.5: desde
--    Frondavil cruza a las Tierras de la Peste y vuelve por Tanaris.
-- 2. Al final de la ruta (ya no queda nada adelante), lo que quedó se recogía por lo que más rinde, de cualquier lado del
--    mar: en el 60 cruzaba tres veces. Ahora, lo de este lado primero y luego se cruza una vez. Falla con la 1.7.5: cruza
--    por las tres de las Tierras de la Peste y regresa a Tanaris por la que quedó.
PRUEBA_AREA("1.7.6 Sin ir y venir")
JUGADOR_TOXIC()
local nivel = 57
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
QL.GetTitleForQuestID = function(q) return "Misión " .. q end
PRUEBA_ENTRAR()

local N, G, AD = AlfaNucleo, rawget(_G, "AlfaGuia"), AlfaDatos
local P = G._p
if N.Entrando then N.Entrando = function() return false end end
AD.Cargar()

---------------------------------------------------------------------------
-- El mundo inventado: Frondavil, Cuna del Invierno y Tanaris (Kalimdor, 1); las Tierras de la Peste (Reinos del Este, 0)
---------------------------------------------------------------------------
local FRONDAVIL, PESTE, CUNA, TANARIS = { 1, 6205, -1947 }, { 0, 927, -1429 }, { 1, 6723, -4659 }, { 1, -7150, -3780 }
local PNJ, MIS = {}, {}
local function mision(q, lugar, antes, xp)
  PNJ[q], PNJ[q + 50] = { lugar[1], lugar[2] + (q % 10) * 15, lugar[3] }, { lugar[1], lugar[2] + 60, lugar[3] + 60 }
  MIS[q] = { nivel = 57, min = 50, xp = xp or 5800, inicio = { q }, fin = { q }, objetivos = { 1, q + 50, 8 }, antes = antes }
end
-- guía 1: Frondavil (con una que se abre después) · Tierras de la Peste (ídem) · Cuna del Invierno, Frondavil, Tanaris
-- (las que se abren lo hacen al entregar la de Cuna del Invierno: así «lo de la misma zona» no se adelanta a ellas)
local ABRE1 = { 990303 }
mision(990301, FRONDAVIL) mision(990307, FRONDAVIL, ABRE1)
mision(990302, PESTE) mision(990304, PESTE, ABRE1)
mision(990303, CUNA) mision(990305, FRONDAVIL, ABRE1) mision(990306, TANARIS, ABRE1)
-- guía 2: Frondavil (y Tanaris, que se abre después) · Tierras de la Peste (y tres que se abren después, de más
-- experiencia) · Cuna del Invierno
local ABRE2 = { 990403 }
mision(990401, FRONDAVIL) mision(990408, TANARIS, ABRE2)
mision(990402, PESTE) mision(990404, PESTE, ABRE2, 8000) mision(990405, PESTE, ABRE2, 8000) mision(990406, PESTE, ABRE2, 8000)
mision(990403, CUNA)
local misionReal, mundoReal, infoReal = AD.Mision, AD.Mundo, AD.Info
AD.Mision = function(q, ...) return MIS[q] or misionReal(q, ...) end
AD.Mundo = function(r, ...) local p = PNJ[r] if p then return { { c = p[1], wx = p[2], wy = p[3], r = 0 } } end return mundoReal(r, ...) end
AD.Info = function(r, ...) if PNJ[r] then return { nivel = { 57, 57 } } end return infoReal(r, ...) end

local function pasos(...)
  local t = {}
  for _, b in ipairs({ ... }) do
    t[#t + 1] = b[1]
    for k = 2, #b do
      local q = b[k]
      t[#t + 1] = format("A%d@%d\nH%d\nE%d@%d", q, q, q, q, q)
    end
  end
  return table.concat(t, "\n")
end
G.Registrar({ id = "zz/ida/1", esquema = 1, niveles = { 55, 60 }, zona = 1448, titulo = "Guía de prueba 1", pasos = pasos(
  { "Z1448 57", 990301, 990307 }, { "Z1422 56", 990302, 990304 }, { "Z1452 57", 990303 }, { "Z1448 57", 990305 }, { "Z1446 57", 990306 }) })
G.Registrar({ id = "zz/ida/2", esquema = 1, niveles = { 55, 60 }, zona = 1448, titulo = "Guía de prueba 2", pasos = pasos(
  { "Z1448 57", 990401 }, { "Z1446 57", 990408 }, { "Z1422 57", 990402, 990404, 990405, 990406 }, { "Z1452 57", 990403 }) })

local function evaluar() P.OlvidarCompletas() P.Pedir(true) end
local function meta()
  evaluar()
  local i, v = G.PasoVivo()
  local o = v and v.objetivos[v.flecha or v.actual or 0]
  return o, i
end
local function tomar(q) log[q] = { lista = false } FIRE_EVENT("QUEST_ACCEPTED", q) evaluar() end
local function terminar(q) log[q].lista = true FIRE_EVENT("QUEST_LOG_UPDATE") evaluar() end
local function entregar(q) log[q], hechas[q] = nil, true FIRE_EVENT("QUEST_TURNED_IN", q, 0, 0) evaluar() end

local donde = 1
local function ir(c, wx, wy) FIEL_POSICION(c, wx, wy) donde = c end
local function empezar(guia)
  nivel = 57
  for q in pairs(log) do log[q] = nil end
  for q in pairs(hechas) do hechas[q] = nil end
  OLVIDAR_ENTREGADAS()
  for i = #G.Pestanas(), 1, -1 do G.CerrarPestana(i, true) end
  P.estado.guias[guia] = nil
  P.Olvidar() P.OlvidarCompletas()
  ir(FRONDAVIL[1], FRONDAVIL[2] + 20, FRONDAVIL[3])
  REVISA(G.Abrir(guia), "no abrió la guía de prueba")
  evaluar()
end
-- Hace lo que pide la meta de ahora (camina a su lugar) -> lo que hizo («A990301») o nil
local function hacerMeta()
  local o = meta()
  if not o then return nil end
  local w = o.mundo
  if w and w.c then ir(w.c, w.wx, w.wy) end
  if o.tipo == "aceptar" then tomar(o.mision)
  elseif o.tipo == "hacer" then terminar(o.mision)
  elseif o.tipo == "entregar" then entregar(o.mision)
  else return nil end
  return o.tipo:sub(1, 1):upper() .. o.mision
end
-- Juega la guía entera -> «A990301 H990301 ...», cruces
local function jugar(guia)
  empezar(guia)
  local orden, cruces, antes = {}, 0, donde
  for _ = 1, 40 do
    local hizo = hacerMeta()
    if not hizo then break end
    orden[#orden + 1] = hizo
    if donde ~= antes then cruces, antes = cruces + 1, donde end
  end
  return table.concat(orden, " "), cruces
end
local function misiones(...)
  local t = {}
  for _, q in ipairs({ ... }) do t[#t + 1] = format("A%d H%d E%d", q, q, q) end
  return table.concat(t, " ")
end

PASO("de vuelta en una zona vieja, la ruta sigue desde donde ibas (lo del otro lado del mar, al final)", function()
  local t, cruces = jugar("zz/ida/1")
  print("MEDIDA RECORRIDO 1: " .. t .. " · " .. cruces .. " cruces")
  local f7, f6, f4 = t:find("E990307", 1, true), t:find("A990306", 1, true), t:find("A990304", 1, true)
  REVISA(f7 and f6 and f4 and f7 < f6 and f6 < f4,
    "después de la de Frondavil que se abrió, la guía no siguió a Tanaris: " .. t)
  REVISA(cruces == 3, format("cruzó el mar %d veces (bastan 3: ir, volver y lo que quedó, al final)", cruces))
  REVISA(t:find(misiones(990301, 990302, 990303), 1, true) == 1, "no empezó por la ruta (Frondavil, Tierras de la Peste, Cuna del Invierno): " .. t)
end)

PASO("al final de la ruta, lo que quedó de este lado va antes de cruzar el mar", function()
  local t, cruces = jugar("zz/ida/2")
  print("MEDIDA RECORRIDO 2: " .. t .. " · " .. cruces .. " cruces")
  local f8, f4 = t:find("A990408", 1, true), t:find("A990404", 1, true)
  REVISA(f8 and f4 and f8 < f4,
    "acabada la ruta en Cuna del Invierno, la guía cruza por lo de las Tierras de la Peste antes de lo que quedó en Tanaris: " .. t)
  REVISA(cruces == 3, format("cruzó el mar %d veces (bastan 3: ir, volver y lo que quedó, al final)", cruces))
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
