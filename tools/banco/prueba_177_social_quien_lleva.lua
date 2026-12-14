-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.7 (mejora 5): quién de tu grupo lleva una misión, use o no Alfa (src/Alfa_Rutas/RutaGrupo.lua,
-- Previas.lua y MapaGrupo.lua).
--
-- Antes, «Lo que lleva tu grupo» solo veía a quien usa Alfa: con un compañero sin Alfa no salía nada, aunque el
-- juego sí sabe qué misiones lleva (C_QuestLog.IsUnitOnQuest). Y cada archivo le preguntaba al juego a su manera.
-- Ahora una sola pregunta (RutaGrupo.QuienLleva) con su guarda:
--   1. el juego dice sí o no; si dice que sí a una misión que no existe (sí a todo), o lo dice en secreto, no se sabe
--   2. «También la lleva Ana»: el texto para la fila de la misión (Previas.ConQuien)
--   3. con Ana sin Alfa, «Lo que lleva tu grupo» ya trae lo que el juego dice que lleva, de tu zona
--   4. si el juego dice que sí a todo, no inventa nada
--   5. lo que el juego contestó se ve en /alfa confirmar (callado: «Quién de tu grupo lleva tus misiones»)
PRUEBA_AREA("1.7.7 social quien lleva")
dofile("tools/banco/ruta170.lua")
local T = R170
local Q, OTRA = 651, 690
T.TITULOS[Q], T.TITULOS[OTRA] = "Piedras de atadura", "La carta de Malin"
T.hechas[642] = true
T.Poner({ 1275, 303 })
local N = T.Entrar()
local Ru = T.Ru
local RG, Pv = Ru.RutaGrupo, Ru.Previas

local enGrupo = true
local un, ue = UnitName, UnitExists
IsInGroup = function(cat) if cat ~= nil and cat == LE_PARTY_CATEGORY_INSTANCE then return false end return enGrupo end
IsInRaid = function() return false end
UnitExists = function(u) if u == "party1" then return enGrupo end return ue(u) end
UnitName = function(u) if u == "party1" then return "Ana" end return un(u) end
UnitFullName = UnitName
Ambiguate = function(s) return s end
AlfaGrupo.Miembros = function() return {} end -- (Ana no usa Alfa)
AlfaGrupo.Hablo = function() return false end
AlfaGrupo.Progreso = function() return {} end

local modo = "bien" -- "bien" | "todo" (sí a todo) | "secreto"
C_QuestLog.IsUnitOnQuest = function(u, q)
  if u ~= "party1" then return false end
  if modo == "todo" then return true end
  if modo == "secreto" then return SECRETO(q == Q) end
  return q == Q
end
T.Ir(1417, 0.506, 0.450) -- (Tierras Altas de Arathi: ahí está la misión de Ana)
-- (revisión: sin OlvidarRespuestas, como en HEAD, la escena sigue y falla por lo que no hace, no por un error)
local function olvidar() if RG.OlvidarRespuestas then RG.OlvidarRespuestas() end end
local function deNuevo() olvidar() FIRE_EVENT("GROUP_ROSTER_UPDATE") RUN_TIMERS(4) T.Correr() RUN_TIMERS(1) end
deNuevo()

PASO("1. una sola pregunta, con su guarda", function()
  if not REVISA(type(RG.QuienLleva) == "function", "no hay una sola pregunta de quién la lleva") then return end
  REVISA(RG.QuienLleva("party1", Q) == true, "el juego dice que Ana la lleva y Alfa no lo ve")
  REVISA(RG.QuienLleva("party1", OTRA) == false, "dice que Ana lleva una que no lleva")
  modo = "todo" olvidar()
  REVISA(RG.QuienLleva("party1", Q) == nil, "el juego dice que sí a todo y Alfa le cree")
  modo = "secreto" olvidar()
  REVISA(RG.QuienLleva("party1", Q) == nil, "leyó una respuesta secreta")
  modo = "bien" olvidar()
  REVISA(RG.QuienLleva("party1", Q) == true, "tras olvidar, ya no lo sabe")
  REVISA(AlfaRuta.QuienLleva == RG.QuienLleva, "los demás módulos no tienen la misma pregunta (AlfaRuta.QuienLleva)")
end)

PASO("2. «También la lleva Ana»", function()
  if not REVISA(type(Pv.ConQuien) == "function", "no hay texto de quién la lleva") then return end
  REVISA(Pv.ConQuien(Q) == "También la lleva Ana", "dice: " .. tostring(Pv.ConQuien(Q)))
  REVISA(Pv.ConQuien(OTRA) == nil, "dice que alguien lleva una que nadie lleva: " .. tostring(Pv.ConQuien(OTRA)))
end)

PASO("3. Ana sin Alfa: «Lo que lleva tu grupo» la trae", function()
  deNuevo()
  local hay
  for _, f in ipairs(Pv.DelGrupo()) do if f.qid == Q and f.quien == "Ana" then hay = f end end
  REVISA(hay, "Ana lleva una que tú puedes tomar y no sale en «Lo que lleva tu grupo»")
  local c = Pv.QuienLleva(Q)
  REVISA(c and c.nombre == "Ana", "no sabe quién la lleva para pedírsela")
end)

PASO("4. si el juego dice que sí a todo, no inventa nada", function()
  modo = "todo"
  deNuevo()
  REVISA(#Pv.DelGrupo() == 0, "inventó " .. #Pv.DelGrupo() .. " misiones de Ana")
  REVISA(Pv.ConQuien(Q) == nil, "inventó quién la lleva")
  modo = "bien"
  deNuevo()
end)

PASO("5. /alfa confirmar lo sabe, callado", function()
  local function punto() for _, x in ipairs(N.PuntosPorProbar()) do if x.id == "rutas.quienLleva" then return x end end end
  if not REVISA(type(N.FaltaProbar) == "function" and N.FaltaProbar("rutas.quienLleva"), "no está en /alfa confirmar") then return end
  REVISA(punto() == nil, "es una sonda y sale a la vista sin saber nada")
  N.RevisarPorProbar()
  if not REVISA(punto(), "ya lo sabe y no sale") then return end
  -- (en el paso 4 el juego dijo que sí a la misión que no existe: eso se dice)
  REVISA(punto().estado == "no", "el juego dijo sí a todo y la sonda dice: " .. tostring(punto().estado) .. " " .. tostring(punto().detalle))
  local d = N.Datos(Ru.ID).quienLleva or {}
  REVISA((d.si or 0) > 0 and (d.control or 0) > 0, "no anotó lo que dijo el juego: si=" .. tostring(d.si) .. " control=" .. tostring(d.control))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
