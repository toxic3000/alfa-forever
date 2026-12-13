-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.5: Menos mar.
--
-- En el banco (prueba_150_jugador) el tauren cruzaba el mar 14 veces y su plan 12. En el 39 acababa lo suyo en
-- Tuercespina; le quedaban la caza hasta el 41 del Pantano de las Penas (dos niveles) y una misión de nivel 44
-- (se toma en el 40). La guía no cazaba dos niveles (solo uno), así que lo mandaba al otro lado del mar por lo que ya
-- podía tomar allá; en el 40 lo regresaba por la misión y en el 41 lo volvía a cruzar.
-- Aquí, una guía inventada igual: antes de cruzar el mar, la caza que queda en este continente (hasta dos niveles).
-- Falla con la 1.7.4: después de entregar en el Pantano, el paso de ahora es la misión de Marjal Revolcafango.
PRUEBA_AREA("1.7.5 Menos mar")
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
local NOMBRE = { [990101] = "Lo del Pantano", [990102] = "La de Bahía del Botín", [990103] = "La del Marjal" }
QL.GetTitleForQuestID = function(q) return NOMBRE[q] or ("Misión " .. q) end
PRUEBA_ENTRAR()

local N, G, AD = AlfaNucleo, rawget(_G, "AlfaGuia"), AlfaDatos
local P = G._p
if N.Entrando then N.Entrando = function() return false end end
AD.Cargar()

---------------------------------------------------------------------------
-- El mundo inventado: Pantano de las Penas y Bahía del Botín (Reinos del Este, 0), Marjal Revolcafango (Kalimdor, 1)
---------------------------------------------------------------------------
local PNJ = { [990101] = { 0, -10450, -3260 }, [990102] = { 0, -14453, 490 }, [990103] = { 1, -3132, -2937 }, [990111] = { 0, -10509, -3653 },
  [990112] = { 0, -14300, 400 }, [990113] = { 1, -3300, -2900 } }
local MIS = {
  [990101] = { nivel = 39, min = 35, xp = 3500, inicio = { 990101 }, fin = { 990101 }, objetivos = { 1, 990111, 8 } },
  [990102] = { nivel = 44, min = 35, xp = 3750, inicio = { 990102 }, fin = { 990102 }, objetivos = { 1, 990112, 8 } },
  [990103] = { nivel = 43, min = 38, xp = 3600, inicio = { 990103 }, fin = { 990103 }, objetivos = { 1, 990113, 8 } },
}
local misionReal, mundoReal, infoReal = AD.Mision, AD.Mundo, AD.Info
AD.Mision = function(q, ...) return MIS[q] or misionReal(q, ...) end
AD.Mundo = function(r, ...) local p = PNJ[r] if p then return { { c = p[1], wx = p[2], wy = p[3], r = 0 } } end return mundoReal(r, ...) end
AD.Info = function(r, ...) if PNJ[r] then return { nivel = { 40, 40 } } end return infoReal(r, ...) end

-- (como la del tauren: el Pantano, la caza hasta el 41, Bahía del Botín y luego el barco a Kalimdor)
local PASOS = [[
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
]]
G.Registrar({ id = "zz/mar/1", esquema = 1, niveles = { 38, 45 }, zona = 1435, titulo = "Guía de prueba", pasos = PASOS })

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
local function subir() nivel = nivel + 1 FIRE_EVENT("PLAYER_LEVEL_UP", nivel) evaluar() end

local donde = 0
local function ir(c, wx, wy) FIEL_POSICION(c, wx, wy) donde = c end
local function empezar()
  nivel = 39
  for q in pairs(log) do log[q] = nil end
  for q in pairs(hechas) do hechas[q] = nil end
  OLVIDAR_ENTREGADAS()
  for i = #G.Pestanas(), 1, -1 do G.CerrarPestana(i, true) end
  P.estado.guias["zz/mar/1"] = nil
  P.Olvidar() P.OlvidarCompletas()
  local p = PNJ[990101]
  ir(p[1], p[2] + 20, p[3])
  REVISA(G.Abrir("zz/mar/1"), "no abrió la guía de prueba")
  evaluar()
end
-- Hace lo que pide la meta de ahora (camina a su lugar) -> lo que hizo («A990101», «S40») o nil
local function hacerMeta()
  local o = meta()
  if not o then return nil end
  local w = o.mundo
  if w and w.c then ir(w.c, w.wx, w.wy) end
  if o.tipo == "aceptar" then tomar(o.mision)
  elseif o.tipo == "hacer" then terminar(o.mision)
  elseif o.tipo == "entregar" then entregar(o.mision)
  elseif o.tipo == "subir" then subir() return "S" .. nivel
  else return nil end
  return o.tipo:sub(1, 1):upper() .. o.mision
end

PASO("en el 39, acabado lo del Pantano: caza aquí antes de cruzar el mar", function()
  empezar()
  local o = meta()
  REVISA(o and o.tipo == "aceptar" and o.mision == 990101, "no empezó por el Pantano: " .. tostring(o and o.tipo) .. " " .. tostring(o and o.mision))
  for _ = 1, 3 do hacerMeta() end
  REVISA(hechas[990101], "no entregó la del Pantano")
  o = meta()
  REVISA(o and o.tipo == "subir",
    format("acabado el Pantano en el 39, la guía no caza aquí: te manda a %s %s del otro lado del mar",
      tostring(o and o.tipo), tostring(o and o.mision)))
end)

PASO("de principio a fin cruza el mar una sola vez, y en el 40 va por la de Bahía del Botín", function()
  empezar()
  local orden, cruces, antes = {}, 0, donde
  for _ = 1, 20 do
    local hizo = hacerMeta()
    if not hizo then break end
    orden[#orden + 1] = hizo
    if donde ~= antes then cruces, antes = cruces + 1, donde end
  end
  local t = table.concat(orden, " ")
  print("MEDIDA RECORRIDO: " .. t .. " · " .. cruces .. " cruces")
  REVISA(t == "A990101 H990101 E990101 S40 A990102 H990102 E990102 S41 A990103 H990103 E990103", "el recorrido es: " .. t)
  REVISA(cruces == 1, format("cruzó el mar %d veces (una basta)", cruces))
end)

PASO("si aquí ya no queda nada que espere tu nivel, cruza de una vez (no caza dos niveles antes)", function()
  -- (la de Bahía del Botín ya entregada: cazar aquí no desbloquea nada, y cruzar primero rinde más que cazar)
  empezar()
  hechas[990102] = true
  evaluar()
  for _ = 1, 3 do hacerMeta() end
  REVISA(hechas[990101], "no entregó la del Pantano")
  local o = meta()
  REVISA(o and o.tipo == "aceptar" and o.mision == 990103,
    format("sin nada que te espere aquí, la guía no cruza: te tiene en %s %s", tostring(o and o.tipo), tostring(o and o.mision or o and o.nivel)))
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
