-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.1 (huecos de cobertura): los vuelos que Alfa aprende sin que hagas nada.
--   * al entrar, el mapa del mundo ya dice qué maestros de vuelo conoces: la ruta los usa sin hablar antes con uno
--   * al abrir el mapa de vuelo, las escalas enseñan vuelos directos que los datos no traen, y la ruta los toma
PRUEBA_AREA("1.9.1 huecos: vuelos aprendidos")
dofile("tools/banco/ruta170.lua")
local T = R170
Enum.FlightPathState = { Current = 0, Reachable = 1, Unreachable = 2 }
-- el mapa del mundo del juego: conoces estos dos y los demás no
local CONOZCO = { [43] = true, [66] = true } -- (dos que el banco no da por conocidos de antes; el 67 y el 45, sin descubrir)
local mirados = 0
local ids = {}
C_TaxiMap = C_TaxiMap or {}
C_TaxiMap.GetTaxiNodesForMap = function(mapa)
  mirados = mirados + 1
  local out = {}
  local V = AlfaNucleo and AlfaNucleo.Viaje
  for id = 1, 120 do
    local n = V and V.Nodo(id)
    if n and n.map == mapa then out[#out + 1] = { nodeID = id, isUndiscovered = not CONOZCO[id], name = "Maestro " .. id } end
  end
  return out
end
local N = T.Entrar()
local V = N.Viaje
local P = V._p
T.Correr()
local function punto(id) local n = P.Red().nodos[id] return { c = n.c, wx = n.wx, wy = n.wy } end

PASO("el mapa del mundo dice cuáles conoces, y solo esos entran", function()
  for _ = 1, 60 do if P.Red and P.Red() then break end RUN_TIMERS(1) end
  RUN_TIMERS(10)
  if not REVISA(P.Red(), "la red de vuelos no cargó (el caso no vale)") then return end
  local k = V.NodosConocidos()
  local l = {}
  for id in pairs(k) do l[#l + 1] = id end
  table.sort(l)
  print("PRUEBA: mapas mirados " .. mirados .. ", conocidos " .. table.concat(l, ","))
  REVISA(k[43] and k[66], "no aprendió los que el mapa del mundo da por conocidos")
  REVISA(not k[67] and not k[45], "da por conocido uno que el juego marca sin descubrir")
end)

PASO("las escalas del mapa de vuelo: un vuelo directo nuevo, y la ruta lo toma", function()
  local red = P.Red()
  if not red then return end
  -- dos maestros de tu lado, lejos y sin vuelo directo entre ellos en los datos
  local a, b, lejos
  for _, x in ipairs(red.lista) do
    for _, y in ipairs(red.lista) do
      if x.id < y.id and x.c == y.c and x.c == 0 and not x.clase and not y.clase and x.faccion ~= 2 and y.faccion ~= 2
        and not (red.vuelos[x.id] and red.vuelos[x.id][y.id]) and not (red.vuelos[y.id] and red.vuelos[y.id][x.id]) then
        local d = math.sqrt((x.wx - y.wx) ^ 2 + (x.wy - y.wy) ^ 2)
        if not lejos or d > lejos then a, b, lejos = x.id, y.id, d end
      end
    end
  end
  if not REVISA(a, "no hay dos maestros sin vuelo directo (el caso no vale)") then return end
  P.Personaje().conocidos = {}
  P.Olvidar()
  GetTaxiMapID = function() return 1415 end
  C_TaxiMap.GetAllTaxiNodes = function()
    return { { nodeID = a, slotIndex = 1, state = 0, name = "Aquí", position = { x = 0.5, y = 0.5 } },
      { nodeID = b, slotIndex = 2, state = 1, name = "Allá", position = { x = 0.6, y = 0.7 } } }
  end
  GetNumRoutes = function() return 0 end
  TaxiGetNodeSlot = function(_, _, origen) return origen and 1 or 2 end
  FIRE_EVENT("TAXIMAP_OPENED", 1)
  local antes = V.Estimar(punto(a), punto(b))
  REVISA(next(P.Cuenta().enlaces) == nil, "sin escalas anotó un vuelo")
  GetNumRoutes = function(slot) return slot == 2 and 1 or 0 end
  FIRE_EVENT("TAXIMAP_OPENED", 1)
  local yd = P.Cuenta().enlaces[a .. ":" .. b]
  REVISA(yd and yd >= lejos * 0.99, "no aprendió el vuelo directo " .. a .. " -> " .. b .. ": " .. tostring(yd))
  P.Olvidar()
  local luego = V.Estimar(punto(a), punto(b))
  print(("PRUEBA: %d -> %d (%.0f yd): %s s antes, %s s con el vuelo aprendido (%s yd)"):format(a, b, lejos, tostring(antes), tostring(luego), tostring(yd)))
  REVISA(antes and luego and luego < antes * 0.7, "la ruta no toma el vuelo aprendido")
end)
PRUEBA_FIN()
