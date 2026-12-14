-- banco: BANCO_FIEL=1
-- juego: Alfa/Base/Ajustes.lua:60
-- Prueba de la 1.7.8 (Toxic, en grupo, matando con un compañero en Los Humedales):
--   «Interface/AddOns/Alfa/Base/Ajustes.lua:60: stack overflow», con la pila en un evento.
-- Al terminar la pelea (PLAYER_REGEN_ENABLED) el núcleo corre lo que esperaba (N.FueraDeCombate):
-- ya sin candado, lo corre al momento. Pero Rutas se entera del fin de la pelea en su propio oyente,
-- que va DESPUÉS (el núcleo carga antes): en ese instante M.Grupo.EnPelea() todavía dice «pelea».
-- «Qué lleva tu grupo» (RutaGrupo buscarEnJuego) veía «pelea» y se volvía a pedir a N.FueraDeCombate,
-- que lo corría al momento... sin fin.
--   1. el instante exacto: la marca de Rutas dice pelea y el candado ya no: buscar no se llama sin fin
--   2. la pelea entera en grupo: empieza, se pide la búsqueda, acaba; ningún error y la búsqueda corre
--   3. N.FueraDeCombate: una función que se vuelve a pedir a sí misma mientras corre no se anida (espera)
PRUEBA_AREA("1.7.8 sin ciclo al terminar la pelea")
dofile("tools/banco/ruta170.lua")
local T = R170
local N = T.Entrar()
local Ru = T.Ru
local RG, Gr = Ru.RutaGrupo, Ru.Grupo

local enGrupo, pelea = true, false
local un, ue = UnitName, UnitExists
IsInGroup = function(cat) if cat ~= nil and cat == LE_PARTY_CATEGORY_INSTANCE then return false end return enGrupo end
IsInRaid = function() return false end
UnitExists = function(u) if u == "party1" then return enGrupo end return ue(u) end
UnitName = function(u) if u == "party1" then return "Ana" end return un(u) end
UnitFullName = UnitName
Ambiguate = function(s) return s end
AlfaGrupo.Miembros = function() return {} end
AlfaGrupo.Hablo = function() return false end
AlfaGrupo.Progreso = function() return {} end
C_QuestLog.IsUnitOnQuest = function() return false end
InCombatLockdown = function() return pelea end
T.Ir(1417, 0.506, 0.450)
FIRE_EVENT("GROUP_ROSTER_UPDATE") RUN_TIMERS(4) T.Correr() RUN_TIMERS(1)

-- Cuenta las llamadas anidadas a la búsqueda (sin cambiar lo que hace).
local errores = {}
local viejoManejador = geterrorhandler and geterrorhandler()
seterrorhandler(function(e) errores[#errores + 1] = tostring(e) if viejoManejador then return viejoManejador(e) end end)

PASO("1. el instante en que Rutas aún dice pelea y el candado ya no", function()
  if not REVISA(type(RG.BuscarEnJuego) == "function", "no está RutaGrupo.BuscarEnJuego") then return end
  if not REVISA(type(Gr) == "table" and type(Gr.EnPelea) == "function", "no está M.Grupo.EnPelea") then return end
  errores = {}
  FIRE_EVENT("PLAYER_REGEN_DISABLED") -- (Rutas anota la pelea)
  pelea = false                      -- (el candado ya se quitó: es el instante entre oyentes)
  REVISA(Gr.EnPelea() == true, "la escena no armó el instante: Rutas no cree que siga la pelea")
  local ok, err = pcall(RG.BuscarEnJuego)
  REVISA(ok, "la búsqueda del grupo se llamó sin fin: " .. tostring(err))
  pelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  RUN_TIMERS(3)
  T.Correr()
  REVISA(#errores == 0, "salió un error: " .. tostring(errores[1]))
end)

PASO("2. una pelea entera en grupo, como la de Toxic", function()
  errores = {}
  pelea = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  RG.BuscarEnJuego() -- (en pelea: espera)
  REVISA(N.PendientesDeCombate() >= 1, "en pelea la búsqueda no esperó a que acabara")
  pelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  RUN_TIMERS(3)
  T.Correr()
  RUN_TIMERS(3)
  REVISA(#errores == 0, "al terminar la pelea salió un error: " .. tostring(errores[1]))
  REVISA(N.PendientesDeCombate() == 0, "lo que esperaba no corrió al terminar la pelea (quedan " .. N.PendientesDeCombate() .. ")")
end)

PASO("3. N.FueraDeCombate no anida a quien se vuelve a pedir mientras corre", function()
  errores = {}
  pelea = false
  local veces, otra = 0, true
  local function f()
    veces = veces + 1
    if veces > 50 then error("anidada sin fin") end
    if otra then N.FueraDeCombate("prueba.sinCiclo", f) end
  end
  local ok, err = pcall(N.FueraDeCombate, "prueba.sinCiclo", f)
  REVISA(ok, "N.FueraDeCombate anidó sin fin: " .. tostring(err))
  REVISA(veces == 1, "corrió " .. veces .. " veces en la misma llamada (debía 1 y esperar)")
  otra = false
  RUN_TIMERS(3)
  REVISA(veces == 2, "lo que se volvió a pedir no corrió después (" .. veces .. ")")
  REVISA(#errores == 0, "salió un error: " .. tostring(errores[1]))
end)

PASO("4. «Hacer lo que falta» sin datos fuera de pelea no se vuelve a pedir", function()
  errores = {}
  pelea = false
  local Pv, D = Ru.Previas, Ru.Disp
  if not REVISA(Pv and D and type(Pv.Plan) == "function", "no está Rutas/Previas") then return end
  local viejo, veces = D.Cargar, 0
  D.Cargar = function() veces = veces + 1 return false end -- (el paquete de datos no cargó)
  local ok, err = pcall(Pv.Plan, 651)
  D.Cargar = viejo
  REVISA(ok, "sin datos, el plan se volvió a pedir sin fin: " .. tostring(err))
  REVISA(veces <= 2, "sin datos y fuera de pelea, el plan se pidió " .. veces .. " veces")
  RUN_TIMERS(3)
  REVISA(N.PendientesDeCombate() == 0, "sin datos y fuera de pelea, el plan quedó esperando una pelea que no hay")
end)

seterrorhandler(viejoManejador)
PRUEBA_FIN()
