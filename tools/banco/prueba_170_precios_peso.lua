-- Prueba de la 1.7.0 (E4): los precios pesan poco y el trabajo de fondo no tironea.
--
-- La revisión del 10/12 midió en el juego: los precios eran 646 KB de 905 KB de
-- lo guardado y el pedazo de fondo más largo de la sesión, 12,8 ms en la tarea de
-- Comercio (el tope es 8). Lo guardado del 09/12, recién escaneado, tenía 7 223
-- precios: el tope de 4 000 esperaba a la siguiente sesión, y cada precio llevaba
-- 14 días de historia aunque fuera de algo que nunca tocas.
-- Aquí, 14 días de escanear una subasta de 7 000 objetos (como la de Forever: el
-- último escaneo trajo 7 030; 5 000 salen todos los días y 2 000 un día sí y otro
-- no), con 150 objetos tuyos:
--   1. Lo guardado tras el escaneo de hoy pesa menos de 300 KB y no pasa de 4 000 precios.
--   2. Lo tuyo conserva su historia de 14 días; lo demás, su último precio, los días
--      en que se vio y su precio de costumbre (las gangas y la tendencia siguen).
--   3. Ningún pedazo del escaneo ni de la poda pasa de 8 ms, y el escaneo mira el
--      reloj cada pocos precios (antes, cada 200).
--   4. Lo guardado antes de la 1.7.0 (sin días vistos) los saca de su historia una vez.
PRUEBA_AREA("1.7.0 precios ligeros")
PRUEBA_ENTRAR()
local N = AlfaNucleo

local Co = NS_OF("Alfa_Comercio")
local DIA = 86400
local format = string.format
local TOPE_KB = 300
local TOPE_MS = 8
local OBJETOS, COMUNES, TUYOS = 7000, 5000, 150
local BASE = 20000

-- Lo que pesa una tabla guardada (más o menos como SavedVariables).
local function pesa(v)
  local t = type(v)
  if t == "string" then return #v + 3 end
  if t == "number" then return #tostring(v) end
  if t ~= "table" then return 5 end
  local n = 2
  for k, x in pairs(v) do n = n + pesa(k) + pesa(x) + 6 end
  return n
end
local function cuenta(t)
  local n = 0
  for _ in pairs(type(t) == "table" and t or {}) do n = n + 1 end
  return n
end
local function precioDe(id, dia) return 500 + (id % 97) * 13 + (dia % 3) * 7 end

-- Lo tuyo: 150 objetos (en tus bolsas o tu banco).
local tuyos = {}
for i = 1, TUYOS do tuyos[BASE + i * 7] = true end
local idsAntes = AlfaBolsas and AlfaBolsas.IdsCuenta
if AlfaBolsas then AlfaBolsas.IdsCuenta = function() return tuyos end end
if Co.OlvidarRelevantes then Co.OlvidarRelevantes() end

-- Un reino nuevo para la prueba.
local d = Co.Datos()
local reinosAntes = d.reinos
local clave = Co.ClaveReino()
d.reinos = { [clave] = { p = {}, h = {} } }
local r = Co.Reino()
local hoy = Co.Ahora()
local ahoraAntes = Co.Ahora

-- Qué sale cada día: 5 000 siempre y 2 000 un día sí y otro no.
local function vistosDe(k)
  local lista = {}
  for i = 1, OBJETOS do
    if i <= COMUNES or (i + k) % 2 == 0 then lista[#lista + 1] = BASE + i end
  end
  return lista
end

-- La subasta del juego (la lista replicada) y su ventana.
local items, n = {}, 0
C_AuctionHouse = C_AuctionHouse or {}
C_AuctionHouse.ReplicateItems = function() end
C_AuctionHouse.GetNumReplicateItems = function() return n end
C_AuctionHouse.GetReplicateItemInfo = function(i)
  local it = items[i + 1]
  if it then return "x", 1, it[2], 1, true, 1, 0, 1, 1, it[3], 0, false, nil, "a", "a", 0, it[1] end
end
local AH = rawget(_G, "AuctionHouseFrame") or CreateFrame("Frame", "AuctionHouseFrame", UIParent)
AH:SetSize(800, 540)
AH:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 10, -80)

-- Corre las tareas de Comercio con un reloj de verdad y mide cada pedazo. (1.7.1: sin la recolección de basura del
-- banco, que caía dentro de un pedazo según cuánto código hubiera cargado: 3 ms se volvían 7 u 8 sin cambiar el escaneo.)
local function correrTareas(hasta)
  local peor, pedazos = 0, 0
  collectgarbage()
  collectgarbage("stop")
  Co.UsarReloj(function() return os.clock() * 1000 end)
  for _ = 1, 20000 do
    if hasta() then break end
    local t0 = os.clock()
    FIRE(Co.motorTareas, "OnUpdate", 0.016)
    local ms = (os.clock() - t0) * 1000
    pedazos = pedazos + 1
    if ms > peor then peor = ms end
  end
  Co.UsarReloj(nil)
  collectgarbage("restart")
  return peor, pedazos
end

-- Cuántos precios se anotan entre una mirada al reloj y la siguiente.
local function contarEntreCesiones(fn)
  local anotar, ceder = Co.Anotar, Co.Ceder
  local seguidos, peor = 0, 0
  Co.Anotar = function(...)
    seguidos = seguidos + 1
    if seguidos > peor then peor = seguidos end
    return anotar(...)
  end
  Co.Ceder = function(...)
    seguidos = 0
    return ceder(...)
  end
  local ok, err = pcall(fn)
  Co.Anotar, Co.Ceder = anotar, ceder
  if not ok then error(err, 0) end
  return peor
end

-- Un escaneo completo como en el juego: con la subasta abierta, la lista y la tarea.
local function escanear(dia)
  items = {}
  for i = 1, OBJETOS do items[#items + 1] = { BASE + i, 5, precioDe(BASE + i, dia) * 5 } end
  n = #items
  AH:Show()
  FIRE_EVENT("AUCTION_HOUSE_SHOW")
  Co.Reino().pedido = 0
  if Co.EsperaEscaneo and Co.EsperaEscaneo() > 0 then Co.Reino().escaneo = nil end
  REVISA(Co.Escanear(), "no pidió el escaneo")
  FIRE_EVENT("REPLICATE_ITEM_LIST_UPDATE")
  local peor, pedazos = correrTareas(function() return Co.EstadoEscaneo() == "listo" end)
  REVISA(Co.EstadoEscaneo() == "listo", "el escaneo no terminó: " .. tostring(Co.EstadoEscaneo()))
  return peor, pedazos
end

local peorEscaneo, seguidosEscaneo, pedazosEscaneo
PASO("1. tras 14 días de escanear, lo guardado pesa menos de 300 KB y no pasa de 4 000 precios", function()
  -- Los 13 días de antes: cada día se escanea y en cada sesión se poda (como el juego).
  for k = 0, 12 do
    local fecha = hoy - (13 - k) * DIA
    Co.Ahora = function() return fecha end
    for _, id in ipairs(vistosDe(k)) do Co.Anotar(id, precioDe(id, k), 5, 1, fecha, r) end
    Co.Podar(fecha)
  end
  Co.Ahora = ahoraAntes
  -- Hoy, un escaneo de verdad.
  if Co.OlvidarRelevantes then Co.OlvidarRelevantes() end
  seguidosEscaneo = contarEntreCesiones(function()
    peorEscaneo, pedazosEscaneo = escanear(13)
  end)
  r = Co.Reino()
  local kb = (pesa(r.p) + pesa(r.h) + pesa(r.b)) / 1024
  local precios, historias = cuenta(r.p), cuenta(r.h)
  print(format("  tras el escaneo: %d precios, %d con historia, %.0f KB (precios %.0f + historia %.0f)",
    precios, historias, kb, pesa(r.p) / 1024, pesa(r.h) / 1024))
  REVISA(kb < TOPE_KB, format("lo guardado pesa %.0f KB (tope %d)", kb, TOPE_KB))
  REVISA(precios <= 4000, format("tras el escaneo quedan %d precios (tope 4 000): el tope esperaba a la siguiente sesión", precios))
end)

PASO("2. lo tuyo conserva su historia; lo demás, su último precio, días vistos y precio de costumbre", function()
  local id = BASE + 7 -- tuyo
  local h = Co.LeerHistoria(r.h[id])
  REVISA(#h == 14, format("lo tuyo perdió su historia: %d días de 14", #h))
  local _, bajo, prom, alto = Co.Vender.Historial(id)
  REVISA(bajo and prom and alto, "«Vender y subastar» no lee la historia de lo tuyo")
  -- Lo tuyo nunca se va con el tope.
  local tuyosQuedan, otro = 0, nil
  for i = 1, OBJETOS do
    local x = BASE + i
    if r.p[x] ~= nil then
      if tuyos[x] then tuyosQuedan = tuyosQuedan + 1
      elseif i <= COMUNES and not otro and Co.DiasVistos(x) == 14 then otro = x end
    end
  end
  REVISA(tuyosQuedan == TUYOS, format("el tope se llevó %d de lo tuyo", TUYOS - tuyosQuedan))
  -- El tope se lleva primero lo que se ve menos: 150 tuyos (vistos hoy), 3 000
  -- de todos los días y 3 000 de un día sí y otro no, todos con precio de hoy.
  local r2 = { p = {}, h = {} }
  local diario, alterno = 2 ^ 14 - 1, 0
  for k = 0, 13, 2 do alterno = alterno + 2 ^ k end
  for i = 1, TUYOS do r2.p[BASE + i * 7] = Co.EscribirPrecio(800, hoy, 5, 1, 1) end
  local nc, na = 0, 0
  for i = 1, 7000 do
    local x = BASE + 2000 + i
    if not tuyos[x] then
      if i <= 3000 then r2.p[x], nc = Co.EscribirPrecio(800, hoy, 5, 1, diario, 790), nc + 1
      elseif i <= 6000 then r2.p[x], na = Co.EscribirPrecio(800, hoy, 5, 1, alterno, 790), na + 1 end
    end
  end
  Co.Recortar(r2)
  local q = { tuyos = 0, diario = 0, alterno = 0 }
  for x in pairs(r2.p) do
    local _, _, _, _, m = Co.LeerPrecio(r2.p[x])
    if tuyos[x] then q.tuyos = q.tuyos + 1 elseif m == diario then q.diario = q.diario + 1 else q.alterno = q.alterno + 1 end
  end
  print(format("  tope: quedan %d tuyos, %d de todos los días y %d de un día sí y otro no", q.tuyos, q.diario, q.alterno))
  REVISA(q.tuyos == TUYOS and q.diario == nc and q.alterno == 4000 - TUYOS - nc,
    format("el tope dejó %d tuyos, %d de todos los días y %d de un día sí y otro no (debían irse primero los que se ven menos)", q.tuyos, q.diario, q.alterno))
  -- Uno de todos los días que no es tuyo: sin historia, pero con lo demás.
  REVISA(otro ~= nil, "no quedó ningún objeto visto los 14 días")
  otro = otro or (BASE + COMUNES - 1)
  REVISA(r.h[otro] == nil, "un objeto que no te importa sigue con 14 días de historia")
  REVISA(Co.DiasVistos and Co.DiasVistos(otro) == 14, format("los días vistos de un objeto de todos los días: %s (debían ser 14)", tostring(Co.DiasVistos and Co.DiasVistos(otro))))
  local normal = Co.ValorNormal and Co.ValorNormal(otro)
  REVISA(normal and normal > 0, "sin historia, las gangas ya no saben lo que suele valer")
  REVISA(Co.Tendencia and Co.Tendencia(otro) ~= nil, "sin historia, no hay tendencia")
  -- Lo que dice qué tan seguro es (Valor.lua) sigue contando 14 días.
  local v = AlfaComercio.Valor and AlfaComercio.Valor(otro)
  REVISA(v and v.seguro and v.seguro.dias == 14, format("«qué tan seguro» cuenta %s días (debían ser 14)", tostring(v and v.seguro and v.seguro.dias)))
end)

PASO("3. ningún pedazo de fondo pasa de 8 ms y el escaneo mira el reloj seguido", function()
  print(format("  escaneo: %d pedazos, el más largo %.1f ms; hasta %d precios entre miradas al reloj",
    pedazosEscaneo or 0, peorEscaneo or 0, seguidosEscaneo or 0))
  REVISA((seguidosEscaneo or 999) <= 25, format("el escaneo anota %d precios sin mirar el reloj (tope 25)", seguidosEscaneo or -1))
  REVISA((peorEscaneo or 999) < TOPE_MS, format("un pedazo del escaneo tardó %.1f ms (tope %d)", peorEscaneo or -1, TOPE_MS))
  -- La poda de la siguiente sesión, con lo guardado de antes de la 1.7.0
  -- (7 223 precios sin tope, como lo del 09/12).
  local p = {}
  for i = 1, 7223 do
    local id = BASE + i
    p[id] = format("%d,%d,5,1", precioDe(id, 1), hoy - (i % 13) * DIA)
  end
  d.reinos[clave] = { p = p, h = {} }
  Co.ReiniciarPodado()
  Co.PodarLuego()
  local peor, pedazos = correrTareas(function() return not Co.Ocupado("podar") end)
  local quedan = cuenta(Co.Reino().p)
  print(format("  poda de 7 223 precios: %d pedazos, el más largo %.1f ms, quedan %d", pedazos, peor, quedan))
  REVISA(peor < TOPE_MS, format("un pedazo de la poda tardó %.1f ms (tope %d)", peor, TOPE_MS))
  REVISA(quedan == 4000, format("la poda dejó %d precios (debían ser 4 000)", quedan))
  r = Co.Reino()
end)

PASO("4. lo guardado antes de la 1.7.0 saca sus días vistos de la historia, una vez", function()
  local dia = Co.DiaDe(hoy)
  local id = BASE + 7
  -- Un precio sin días vistos y con 4 días de historia (hoy, ayer, hace 3 y hace 9).
  local partes = {}
  for _, k in ipairs({ 9, 3, 1, 0 }) do partes[#partes + 1] = (dia - k) .. ":" .. (1000 + k) end
  d.reinos[clave] = { p = { [id] = format("1000,%d,5,1", hoy) }, h = { [id] = table.concat(partes, ",") } }
  Co.Podar(hoy)
  r = Co.Reino()
  local _, _, _, _, mascara = Co.LeerPrecio(r.p[id])
  REVISA(mascara ~= nil, "lo de antes no ganó sus días vistos")
  REVISA(Co.DiasVistos(id) == 4, format("lo de antes cuenta %s días vistos (debían ser 4)", tostring(Co.DiasVistos(id))))
  REVISA(Co.LeerPrecio(r.p[id]) == 1000, "el precio de antes cambió al ganar sus días")
  -- Un precio anotado otro día corre la máscara: hoy+1 -> 5 días (los 4 de antes siguen en la ventana).
  Co.Anotar(id, 1100, 5, 1, hoy + DIA, r)
  Co.Ahora = function() return hoy + DIA end
  REVISA(Co.DiasVistos(id) == 5, format("tras otro día, %s días vistos (debían ser 5)", tostring(Co.DiasVistos(id))))
  Co.Ahora = ahoraAntes
end)

PASO("al final: todo como estaba", function()
  d.reinos = reinosAntes
  if AlfaBolsas then AlfaBolsas.IdsCuenta = idsAntes end
  if Co.OlvidarRelevantes then Co.OlvidarRelevantes() end
  FIRE_EVENT("AUCTION_HOUSE_CLOSED")
  AH:Hide()
  RATON_LIMPIO("al final")
end)

PRUEBA_FIN()
