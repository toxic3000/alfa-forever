-- Prueba de la 1.7.2 (46): el escaneo de la subasta no se pierde si algo cambia a la mitad.
--
-- Leer la subasta toma varios cuadros (y espera si entras en pelea). En medio, cerrar la ventana vacía la lista del
-- juego: antes decía «¡Listo!» con los pocos precios que alcanzó y los daba por la subasta completa de hoy, y un fallo
-- del juego tiraba todo lo leído. Aquí, con 3 000 objetos:
--   1. el cuadro de un objeto anota precios nuevos en medio (lo que temía el plan): se guardan todos, los de los dos
--   2. cierras la subasta a la mitad, y el juego vacía la lista de dos maneras: lo leído se guarda y no dice que acabó
--   3. cortado, no sube un precio de hoy que era más bajo; el viejo y el que no había, sí
--   4. el juego falla a la mitad: lo leído se guarda
--   5. la lista crece mientras se lee: entra entera
--   6. una pelea a la mitad con la subasta abierta: sigue y termina
PRUEBA_AREA("1.7.2 escaneo")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Co = NS_OF("Alfa_Comercio")
local format = string.format
local OBJETOS, BASE = 3000, 20000

local lista, info = {}, nil -- info: cómo contesta el juego (nil: normal)
C_AuctionHouse = C_AuctionHouse or {}
C_AuctionHouse.ReplicateItems = function() end
C_AuctionHouse.GetNumReplicateItems = function() return info and info.cuantas and info.cuantas() or #lista end
C_AuctionHouse.GetReplicateItemInfo = function(i)
  if info and info.item then
    local r = info.item(i)
    if r == false then return nil, nil, 0, 0, nil, 0, nil, 0, 0, 0, 0, nil, nil, nil, nil, 0, 0, nil end
  end
  local it = lista[i + 1]
  if it then return "x", 1, it[2], 1, true, 1, 0, 1, 1, it[3], 0, false, nil, "a", "a", 0, it[1], true end
end
local AH = rawget(_G, "AuctionHouseFrame") or CreateFrame("Frame", "AuctionHouseFrame", UIParent)
AH:SetSize(800, 540)
AH:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 10, -80)

local dichos = {}
local imprimir = N.Imprimir
N.Imprimir = function(s, ...) dichos[#dichos + 1] = tostring(s) return imprimir(s, ...) end
local function dijo(que) for _, s in ipairs(dichos) do if s:find(que, 1, true) then return s end end return false end
local function cuenta(t) local n = 0 for _ in pairs(t or {}) do n = n + 1 end return n end

local function preparar()
  local d = Co.Datos()
  d.reinos = { [Co.ClaveReino()] = { p = {}, h = {} } }
  lista, info, dichos = {}, nil, {}
  for i = 1, OBJETOS do lista[i] = { BASE + i, 2, 2000 + i * 2 } end
  return Co.Reino()
end
-- Pide el escaneo y lo corre a cuadros; a la mitad de la lectura llama a enMedio() una vez. -> cuadros
local function escanear(enMedio)
  AH:Show()
  FIRE_EVENT("AUCTION_HOUSE_SHOW")
  if not REVISA(Co.Escanear(), "no pidió el escaneo") then return 0 end
  FIRE_EVENT("REPLICATE_ITEM_LIST_UPDATE")
  local t = 0
  Co.UsarReloj(function() t = t + 1 return t end) -- (cada mirada, 1 ms: un pedazo cada pocos lotes)
  local n, hecho = 0, false
  while Co.EstadoEscaneo() ~= "listo" and n < 5000 do
    n = n + 1
    FIRE(Co.motorTareas, "OnUpdate", 0.016)
    local _, va = Co.EstadoEscaneo()
    if enMedio and not hecho and va >= 0.4 then hecho = true enMedio() end
  end
  Co.UsarReloj(nil)
  REVISA(Co.EstadoEscaneo() == "listo", "el escaneo se quedó a medias: " .. tostring(Co.EstadoEscaneo()))
  if enMedio then REVISA(hecho, "el escaneo acabó de un jalón: no hubo mitad que probar") end
  return n
end
local function precio(id) return (Co.LeerPrecio(Co.Reino().p[id])) end

PASO("1. otro anota precios nuevos en medio: no se pierde nada", function()
  local r = preparar()
  local cuadros = escanear(function()
    for i = 1, 500 do Co.Anotar(90000 + i, 100 + i, 1, 2) end
  end)
  print(format("  %d cuadros, %d precios", cuadros, cuenta(r.p)))
  REVISA(cuenta(r.p) == OBJETOS + 500, "quedaron " .. cuenta(r.p) .. " precios de " .. (OBJETOS + 500))
  REVISA(precio(BASE + 7) == 1007 and precio(90007) == 107, "un precio no es el suyo")
  REVISA(type(r.escaneo) == "table" and r.escaneo[2] == OBJETOS and r.escaneo[3] == OBJETOS, "no quedó como escaneo completo")
  REVISA(dijo("Escaneo completo"), "no dijo que terminó")
end)

for _, modo in ipairs({ "la lista queda en cero", "la lista sigue pero sin datos" }) do
  PASO("2. cierras la subasta a la mitad (" .. modo .. ")", function()
    local r = preparar()
    local ayer = { Co.Ahora() - 90000, 2900, 9000 }
    r.escaneo = ayer
    escanear(function()
      info = modo == "la lista queda en cero" and { cuantas = function() return 0 end, item = function() return false end }
        or { item = function() return false end }
      AH:Hide()
      FIRE_EVENT("AUCTION_HOUSE_CLOSED")
    end)
    local n = cuenta(r.p)
    print(format("  %d de %d precios; dijo: %s", n, OBJETOS, tostring(dichos[#dichos])))
    REVISA(n >= OBJETOS * 0.3 and n < OBJETOS, "de lo leído se guardaron " .. n .. " precios")
    REVISA(r.escaneo == ayer, "un escaneo cortado quedó como la subasta completa de hoy")
    REVISA(not dijo("Escaneo completo"), "dice que el escaneo fue completo: " .. tostring(dijo("Escaneo completo")))
    REVISA(dijo("se cortó a la mitad") and dijo(Co.Miles(n)), "no dice que se cortó ni cuántos precios se guardaron")
  end)
end

PASO("3. cortado: no sube un precio de hoy; el viejo y el que no había, sí", function()
  local r = preparar()
  Co.Anotar(BASE + 1, 500, 1, 1) -- hoy se vio más barata
  Co.Anotar(BASE + 2, 5000, 1, 1) -- hoy, más cara que la que se leyó
  Co.Anotar(BASE + 3, 500, 1, 1, Co.Ahora() - 20 * 86400) -- de hace 20 días
  escanear(function()
    info = { item = function() return false end }
    AH:Hide()
    FIRE_EVENT("AUCTION_HOUSE_CLOSED")
  end)
  REVISA(precio(BASE + 1) == 500, "subió el precio de hoy a " .. tostring(precio(BASE + 1)) .. " con media subasta leída")
  REVISA(precio(BASE + 2) == 1002, "no bajó a lo que sí vio a la venta: " .. tostring(precio(BASE + 2)))
  REVISA(precio(BASE + 3) == 1003 and precio(BASE + 4) == 1004, "no guardó el viejo o el nuevo")
end)

PASO("4. el juego falla a la mitad: lo leído se guarda", function()
  local r = preparar()
  local errores = {}
  local antes = geterrorhandler
  geterrorhandler = function() return function(e) errores[#errores + 1] = tostring(e) end end
  escanear(function() info = { item = function(i) if i > OBJETOS * 0.6 then error("index out of range") end end } end)
  geterrorhandler = antes
  REVISA(#errores == 0, "el escaneo tronó: " .. tostring(errores[1]))
  REVISA(cuenta(r.p) >= OBJETOS * 0.5, "se perdió lo leído: quedaron " .. cuenta(r.p) .. " precios")
  REVISA(r.escaneo == nil and dijo("se cortó a la mitad"), "no dice que se cortó")
end)

PASO("5. la lista crece mientras se lee: entra entera", function()
  local r = preparar()
  escanear(function() for i = OBJETOS + 1, OBJETOS + 800 do lista[i] = { BASE + i, 1, 900 } end end)
  REVISA(cuenta(r.p) == OBJETOS + 800, "entraron " .. cuenta(r.p) .. " de " .. (OBJETOS + 800))
  REVISA(type(r.escaneo) == "table" and r.escaneo[3] == OBJETOS + 800, "cuenta mal las subastas leídas")
end)

PASO("6. una pelea a la mitad, con la subasta abierta: sigue y termina", function()
  local r = preparar()
  local pelea = InCombatLockdown
  escanear(function()
    InCombatLockdown = function() return true end
    FIRE_EVENT("PLAYER_REGEN_DISABLED")
    local _, va = Co.EstadoEscaneo()
    for _ = 1, 10 do FIRE(Co.motorTareas, "OnUpdate", 0.016) end
    local _, va2 = Co.EstadoEscaneo()
    REVISA(va == va2, "siguió leyendo en plena pelea")
    InCombatLockdown = pelea
    FIRE_EVENT("PLAYER_REGEN_ENABLED")
  end)
  REVISA(cuenta(r.p) == OBJETOS and type(r.escaneo) == "table", "tras la pelea no acabó: " .. cuenta(r.p))
end)

N.Imprimir = imprimir
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
