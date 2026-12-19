-- banco: BANCO_FIEL=1
-- Batería de la 1.8.5: 100 misiones de Forever al azar. La flecha siempre tiene lugar, o dice por qué.
--
-- Las misiones de Forever (id 30000 o más) no están en los datos de Alfa: su lugar lo da el juego (marcas de mapa,
-- el siguiente punto) o nadie. Aquí se toman 100 al azar, cada una en un estado distinto (marcada en un mapa de otro
-- continente, solo con su siguiente punto, sin ningún dato; lista para entregar o no; en tu mapa o lejos) y se le
-- pide a la flecha ir a cada una. Debe pasar una de dos cosas: la flecha apunta a un lugar, o Alfa dice por qué no
-- (un aviso con su motivo). Lo que nunca debe pasar: decir «listo» y no apuntar a ningún lado, apuntar a un punto sin
-- mapa o coordenadas, un error de Lua, o callarse. La semilla es fija (185); BANCO_AZAR=<n> la cambia para repetir.
PRUEBA_AREA("1.8.5 cien misiones de Forever")
dofile("tools/banco/ruta170.lua")
local T = R170
T.Poner({})
local N = T.Entrar()
local Ru = T.Ru
local V = N.Viaje
local QL = C_QuestLog
local K = N.Kit
local semilla = tonumber(os and os.getenv and os.getenv("BANCO_AZAR")) or 185
math.randomseed(semilla)

local MAPAS = { 1429, 1431, 1443, 1413, 1417, 1411, 1412 }
local estado = {} -- qid -> { marca = {mapa,x,y} | nil, siguiente = {mapa,x,y} | nil, lista = bool }
local MARCAS = {}
local ORDEN = {}
for i = 1, 100 do
  local qid = 30000 + math.random(1, 9000) * 10 + i % 10
  while estado[qid] do qid = qid + 1 end
  local tipo = math.random(1, 4)
  local e = { lista = math.random() < 0.4 }
  if tipo == 1 then local m = MAPAS[math.random(#MAPAS)] e.marca = { m, 0.1 + math.random() * 0.8, 0.1 + math.random() * 0.8 }
  elseif tipo == 2 then local m = MAPAS[math.random(#MAPAS)] e.siguiente = { m, 0.1 + math.random() * 0.8, 0.1 + math.random() * 0.8 }
  elseif tipo == 3 then e.sinNada = true
  else local m = MAPAS[math.random(#MAPAS)] e.marca = { m, 0.1 + math.random() * 0.8, 0.1 + math.random() * 0.8 } e.siguiente = e.marca end
  estado[qid] = e
  ORDEN[#ORDEN + 1] = qid
  T.TITULOS[qid] = "Cosa de Forever " .. qid
  if e.marca then MARCAS[e.marca[1]] = MARCAS[e.marca[1]] or {} table.insert(MARCAS[e.marca[1]], { questID = qid, x = e.marca[2], y = e.marca[3] }) end
end
QL.GetQuestsOnMap = function(m) return MARCAS[m] end
QL.GetNextWaypoint = function(q)
  local e = estado[q]
  if e and e.siguiente then return e.siguiente[1], e.siguiente[2], e.siguiente[3] end
  return nil
end
local avisos = {}
local avisoReal = K.Aviso
K.Aviso = function(o) avisos[#avisos + 1] = o return avisoReal(o) end
local function luego() RUN_TIMERS(3) T.Correr() end

local sinLugar, conLugar, conMotivo, fallas = 0, 0, 0, {}
PASO("cada una de las 100: la flecha apunta o dice por qué", function()
  for i, qid in ipairs(ORDEN) do
    local e = estado[qid]
    T.Tomar(qid, e.lista)
    Ru.Ligero.OlvidarJuego()
    avisos = {}
    local okLlamada, ok, motivo = pcall(AlfaRuta.LlevameMision, qid)
    luego()
    if not okLlamada then
      fallas[#fallas + 1] = qid .. ": error de Lua: " .. tostring(ok)
    else
      local t = V.DestinoActual()
      local seguida = Ru.Seguida and Ru.Seguida.Actual and Ru.Seguida.Actual()
      local apunta = t ~= nil and t.map ~= nil and t.x ~= nil and t.y ~= nil
      local dijo = false
      for _, a in ipairs(avisos) do if tostring(a.texto or ""):len() > 5 then dijo = true end end
      if ok == true then
        if apunta then conLugar = conLugar + 1
        else
          -- (la que sigues sin lugar: el recuadro lo dice; pero entonces la flecha debe avisarlo)
          if dijo then conMotivo = conMotivo + 1 else fallas[#fallas + 1] = qid .. ": dijo listo y no apunta ni explica (" .. tostring(motivo) .. ")" end
        end
      else
        sinLugar = sinLugar + 1
        if dijo then conMotivo = conMotivo + 1 else fallas[#fallas + 1] = qid .. ": no hay lugar y no dice por qué (" .. tostring(motivo) .. ")" end
        if e.marca or e.siguiente then fallas[#fallas + 1] = qid .. ": el juego sí la marca y la flecha no la halló (" .. tostring(motivo) .. ")" end
      end
    end
    T.Abandonar(qid)
  end
  print(string.format("MEDIDA CIEN FOREVER semilla %d: apuntó %d · sin lugar %d · con motivo %d · fallas %d", semilla, conLugar, sinLugar, conMotivo, #fallas))
  for i = 1, math.min(#fallas, 12) do print("  " .. fallas[i]) end
  REVISA(#fallas == 0, #fallas .. " de las 100 se quedaron sin lugar ni motivo (la primera: " .. tostring(fallas[1]) .. ")")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
