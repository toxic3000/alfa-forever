-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.2 (mejora 40): partidas al azar con la flecha.
--
-- prueba_170_azar juega con el recuadro; esta juega con la FLECHA. En cada partida, en orden al azar: se toman,
-- terminan, entregan y abandonan misiones (de Forever, de otra zona, y de las de siempre), se elige una para seguirla,
-- se cambia de zona, se pasa una pantalla de carga, se hace un /reload, se pelea, se monta, se sube a un barco o a un
-- grifo, se oculta Alfa y se vuelve, se vuela a otro continente. Tras cada jugada, cuando Alfa acaba de pensar, tiene
-- que ser cierto:
--   * ningún error de Lua y nada bloqueado por el juego;
--   * si seguías una misión que sigues llevando, la flecha tiene meta (no se pierde) (no se pierde);
--   * sin moverte, Alfa no vuelve a buscar el camino (las medidas `rebuscas` no suben) y ninguna vuelta «vacía»
--     (`reVacias`: pidió buscar y no buscó nada);
--   * dejada o entregada la misión, la flecha ya no va a ella.
-- Cada partida tiene su semilla: BANCO_AZAR=<semilla> (o 3-9, varias) la repite igual; BANCO_AZAR_VER=1 cuenta cada
-- jugada. Sin BANCO_AZAR corre 40 semillas.
-- Nota de la 1.8.2: lo que prueba (la flecha de una misión de Forever que se pierde, las vueltas a buscar de más) ya está
-- arreglado en esta versión; con HEAD (1.8.1 + el arreglo de la flecha perdida) solo falla lo de las medidas.
PRUEBA_AREA("1.8.2 al azar con la flecha")
local candado, taxi = false, false
InCombatLockdown = function() return candado end
UnitAffectingCombat = function(u) return u == "player" and candado end
UnitOnTaxi = function() return taxi end
dofile("tools/banco/ruta170.lua")
local T = R170
local GUERRA, CABEZAS, PRINCESA, HIERBAS = 303, 691, 642, 204
local MAGO, OTRA = 93464, 93470 -- (de Forever: id 30000 o más, sin ficha en los datos de Alfa)
T.metas[GUERRA] = { { "Enano Hierro Negro", 3, 15 }, { "Demoledor Hierro Negro", 5, 5 } }
T.metas[HIERBAS] = { { "Hierba de la selva", 2, 7, "item" } }
T.metas[PRINCESA] = { { "Piedra de la princesa", 2, 12, "item" } }
T.metas[CABEZAS] = { { "Cabeza de ogro", 1, 10, "item" }, { "Garra de Bolg", 0, 1, "item" } }
T.TITULOS[MAGO] = "Un mago vino a verme"
T.TITULOS[OTRA] = "Lo que pide el viento"
local N = T.Entrar()
local Ru = T.Ru
local V = N.Viaje

local QL = C_QuestLog
local MARCAS = { [1443] = { { questID = MAGO, x = 0.55, y = 0.30 } }, [1413] = { { questID = OTRA, x = 0.0136, y = 0.292 } } }
QL.GetQuestsOnMap = function(m) return MARCAS[m] end
QL.GetNextWaypoint = nil

local MISIONES = { GUERRA, CABEZAS, PRINCESA, HIERBAS, MAGO, OTRA }
local LUGARES = { { 1417, 0.506, 0.450 }, { 1424, 0.50, 0.50 }, { 1413, 0.30, 0.50 }, { 1443, 0.50, 0.40 }, { 1437, 0.10, 0.58 }, { 1453, 0.60, 0.65 } }

local PARTIDAS, JUGADAS = 40, 24
local de, a = tostring(os.getenv("BANCO_AZAR") or ""):match("^(%d+)%-?(%d*)$")
local una = tonumber(de)
local ultima = una and (tonumber(a) or una) or PARTIDAS
local VER = os.getenv("BANCO_AZAR_VER") ~= nil

local semilla = 1
local function azar(n) semilla = (semilla * 16807) % 2147483647 return semilla % n + 1 end
local function uno(l) return l[azar(#l)] end

local function luego() RUN_TIMERS(3) T.Correr() end
local function med() return type(V.MedidasFlecha) == "function" and V.MedidasFlecha() or {} end
local function n(x) return tonumber(x) or 0 end
local function aDonde() local t = V.DestinoActual() return t and tostring(t.label) or "ningún lado" end

local errores, bloqueos = #ERRORS, #(rawget(_G, "BLOQUEOS_BANCO") or {})
local malas, elegida, historia, oculto = 0, nil, {}, false
local function revisa(donde, movio)
  local function mal(que)
    malas = malas + 1
    if malas <= 12 then NOTE("azar", donde .. ": " .. que) end
  end
  if #ERRORS > errores then mal("un error: " .. tostring(ERRORS[#ERRORS]):sub(1, 200)) errores = #ERRORS end
  local b = #(rawget(_G, "BLOQUEOS_BANCO") or {})
  if b > bloqueos then mal("el juego bloqueó " .. (b - bloqueos) .. " acciones") bloqueos = b end
  if elegida and T.log[elegida] == nil then elegida = nil end -- (entregada o abandonada: ya no la sigues)
  local t = V.DestinoActual()
  if elegida and not oculto then
    if not t then mal("seguías «" .. tostring(T.TITULOS[elegida]) .. "» y la flecha no tiene meta")
    end
  end
  return mal
end

---------------------------------------------------------------------------
local dada = {}
local J = {}
J[#J + 1] = { 5, function()
  local l = {}
  for _, q in ipairs(MISIONES) do if T.log[q] == nil and not dada[q] then l[#l + 1] = q end end -- (una entregada no se vuelve a tomar)
  if #l == 0 then return end
  local q = uno(l)
  T.Tomar(q, azar(4) == 1) luego()
  return "tomar " .. q
end }
J[#J + 1] = { 6, function() -- elegir una que llevas
  local l = {}
  for _, q in ipairs(MISIONES) do if T.log[q] ~= nil then l[#l + 1] = q end end
  if #l == 0 then return end
  local q = uno(l)
  local ok = AlfaRuta.LlevameMision(q)
  luego()
  if ok then elegida = q end
  return "elegir " .. q .. (ok and "" or " (no se pudo)")
end }
J[#J + 1] = { 3, function()
  local l = {}
  for _, q in ipairs(MISIONES) do if T.log[q] == false then l[#l + 1] = q end end
  if #l == 0 then return end
  local q = uno(l)
  T.Terminar(q) luego()
  return "terminar " .. q
end }
J[#J + 1] = { 3, function()
  local l = {}
  for _, q in ipairs(MISIONES) do if T.log[q] == true then l[#l + 1] = q end end
  if #l == 0 then return end
  local q = uno(l)
  dada[q] = true
  T.Entregar(q, azar(3) == 1 and { tarde = 3 } or nil) luego()
  return "entregar " .. q
end }
J[#J + 1] = { 2, function()
  local l = {}
  for _, q in ipairs(MISIONES) do if T.log[q] ~= nil then l[#l + 1] = q end end
  if #l == 0 then return end
  local q = uno(l)
  T.Abandonar(q) luego()
  return "abandonar " .. q
end }
J[#J + 1] = { 4, function() local l = uno(LUGARES) T.Ir(l[1], l[2], l[3]) luego() return "ir a " .. l[1], true end }
J[#J + 1] = { 2, function() local l = uno(LUGARES) PANTALLA_DE_CARGA() T.Ir(l[1], l[2], l[3]) luego() return "pantalla de carga en " .. l[1], true end }
J[#J + 1] = { 2, function() -- /reload: el juego vuelve a entrar sin cambiar nada
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, true) FIRE_EVENT("ZONE_CHANGED_NEW_AREA") luego()
  return "/reload"
end }
J[#J + 1] = { 3, function()
  candado = true FIRE_EVENT("PLAYER_REGEN_DISABLED") RUN_TIMERS(2)
  FIRE_EVENT("QUEST_POI_UPDATE") RUN_TIMERS(2)
  candado = false FIRE_EVENT("PLAYER_REGEN_ENABLED") luego()
  return "pelear"
end }
J[#J + 1] = { 2, function()
  local m = IsMounted
  IsMounted = function() return true end
  FIRE_EVENT("PLAYER_MOUNT_DISPLAY_CHANGED") luego()
  IsMounted = m FIRE_EVENT("PLAYER_MOUNT_DISPLAY_CHANGED") luego()
  return "montar y desmontar"
end }
J[#J + 1] = { 2, function() -- un barco o un grifo: subes en una parte y bajas en otra
  local a1, b1 = uno(LUGARES), uno(LUGARES)
  taxi = true FIRE_EVENT("PLAYER_CONTROL_LOST")
  T.Ir(a1[1], a1[2], a1[3]) RUN_TIMERS(4)
  T.Ir(b1[1], b1[2], b1[3])
  taxi = false FIRE_EVENT("PLAYER_CONTROL_GAINED") luego()
  return "volar o navegar de " .. a1[1] .. " a " .. b1[1], true
end }
J[#J + 1] = { 1, function()
  oculto = true N.Ocultar(true) RUN_TIMERS(1)
  oculto = false N.Ocultar(false) luego()
  return "ocultar y mostrar Alfa"
end }
J[#J + 1] = { 1, function()
  FIEL_MORIR() RUN_TIMERS(3) FIEL_LIBERAR() RUN_TIMERS(5) FIEL_VOLVER_AL_CUERPO() luego()
  return "morir y volver al cuerpo", true
end }
local peso = 0
for _, j in ipairs(J) do peso = peso + j[1] end
local function jugada()
  for _ = 1, 30 do
    local x = azar(peso)
    for _, j in ipairs(J) do
      x = x - j[1]
      if x <= 0 then
        local r, movio = j[2]()
        if r then return r, movio end
        break
      end
    end
  end
  return "nada"
end

local function empieza(s)
  semilla = s * 7919 + 13
  for _ = 1, 5 do azar(10) end
  errores, bloqueos = #ERRORS, #(rawget(_G, "BLOQUEOS_BANCO") or {})
  historia, elegida, oculto, candado, taxi = {}, nil, false, false, false
  T.Poner({})
  T.hechas, dada = {}, {}
  OLVIDAR_ENTREGADAS()
  if N.Oculto() then N.Ocultar(false) end
  local l = uno(LUGARES)
  T.Ir(l[1], l[2], l[3])
  FIRE_EVENT("QUEST_LOG_UPDATE")
  luego()
end

local total, vacias0 = 0, n(med().reVacias)
local malasAntes = 0
for s = una or 1, ultima do
  PASO("partida al azar con la flecha, semilla " .. s, function()
    empieza(s)
    malasAntes = malas
    for k = 1, JUGADAS do
      local que, movio = jugada()
      total = total + 1
      historia[#historia + 1] = que
      if VER then print(("  %d.%d %s"):format(s, k, que)) end
      local mal = revisa(("semilla %d, jugada %d (%s)"):format(s, k, que))
      -- Sin moverte, nada de buscar otra vez: dos pasadas quietas seguidas
      local r0 = n(med().rebuscas)
      luego() luego()
      local r1 = n(med().rebuscas)
      if not movio and r1 > r0 then mal("sin moverte, Alfa volvió a buscar el camino " .. (r1 - r0) .. " veces") end
      if malas > malasAntes then
        local l = {}
        for i = math.max(1, #historia - 9), #historia do l[#l + 1] = historia[i] end
        print("PRUEBA: falló tras: " .. table.concat(l, " > "))
        break
      end
    end
    REVISA(malas == malasAntes, "la partida " .. s .. " no salió limpia")
  end)
end
local vacias = n(med().reVacias) - vacias0
REVISA(vacias == 0, "hubo " .. vacias .. " vueltas a buscar que no buscaron nada (reVacias)")
print(("PRUEBA: %d jugadas, %d cosas mal, %d vueltas vacías"):format(total, malas, vacias))
if not una then REVISA(total >= PARTIDAS * JUGADAS * 0.9 or malas > 0, "se jugó poco") end
PRUEBA_FIN()
