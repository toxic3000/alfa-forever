-- Prueba de la 1.7.8 (mejora 26): una ráfaga de botín da, como mucho, un aviso por objeto.
--
-- Toxic (guerrero 37, matando y saqueando): «sale un mensaje que dice que algo de lo que tienes se
-- puede abrir y no para de mandar esa notificación». Ése (Bolsas/Abrir.lua) lo arregla el equipo de
-- los reportes; aquí, lo mismo para los demás módulos que avisan al saquear o al cambiar las bolsas
-- (una bolsa nueva, algo mejor, lo de una misión, una receta, el candado): 50 saqueos en 10 minutos
-- y 2 reacomodos de las bolsas. Ningún aviso (mismo texto, sin números) sale más de una vez.
PRUEBA_AREA("1.7.8 ráfaga de botín")
BANCO_MOMENTOS = true
JUGADOR({ nivel = 37, clase = "WARRIOR", bando = "Alianza", raza = "Enano" })
PRUEBA_ENTRAR()
local N = AlfaNucleo

local CLASES = { [5523] = { 15, 0 }, [4496] = { 1, 0 }, [804] = { 2, 7 }, [2589] = { 7, 5 }, [2318] = { 7, 6 }, [4306] = { 7, 5 } }
local CI = rawget(_G, "C_Item") or {}
local instant = CI.GetItemInfoInstant
CI.GetItemInfoInstant = function(id, ...)
  local c = CLASES[tonumber(id)]
  if c then return id, "", "", "", 134400, c[1], c[2] end
  if instant then return instant(id, ...) end
  return id, "", "", "", 134400, 0, 0
end
local function objeto(id, n, extra)
  local t = { itemID = id, stackCount = n or 1, quality = 1, iconFileID = 134400, isLocked = false,
    hyperlink = "|cffffffff|Hitem:" .. id .. "::::::::|h[Objeto " .. id .. "]|h|r" }
  for k, v in pairs(extra or {}) do t[k] = v end
  return t
end
BANCO_TAM[0] = 30

local vistos, orden = {}, {}
local function normal(o)
  local s = tostring(o.titulo or "") .. " | " .. tostring(o.texto or "")
  return (s:gsub("%d+", "#"))
end
N.Escuchar("ALFA_AVISO", function(o)
  if type(o) ~= "table" or o.pedido or o.alfaPedido then return end
  local k = normal(o)
  if not vistos[k] then vistos[k] = 0 orden[#orden + 1] = k end
  vistos[k] = vistos[k] + 1
end)

local SUELTA = { 2589, 2589, 2318, 4306, 5523, 2589, 804, 4496, 2318, 2589 }
local ranura = 5 -- (las 1-4: las bolsas del paso de las bolsas)
local function saquear(i)
  local id = SUELTA[(i - 1) % #SUELTA + 1]
  local puesto = false
  for c = 1, 30 do
    local x = BANCO_BOLSAS[0][c]
    if x and x.itemID == id and id ~= 804 and id ~= 4496 then x.stackCount = (x.stackCount or 1) + 1 puesto = true break end
  end
  if not puesto and ranura <= 30 then
    BANCO_BOLSAS[0][ranura] = objeto(id, 1, id == 5523 and { hasLoot = true } or nil)
    ranura = ranura + 1
  end
  FIRE_EVENT("CHAT_MSG_LOOT", "Recibes botín: |cffffffff|Hitem:" .. id .. "::::::::|h[Objeto " .. id .. "]|h|r.", "", "", "", "")
  FIRE_EVENT("BAG_UPDATE", 0)
  FIRE_EVENT("ITEM_PUSH", 0, 134400)
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  FIRE_EVENT("UNIT_INVENTORY_CHANGED", "player")
end
-- Reacomodar: todo se mueve de casilla (como «Acomodar» o arrastrar)
local function reacomodar()
  local lista = {}
  for c = 1, 30 do if BANCO_BOLSAS[0][c] then lista[#lista + 1] = BANCO_BOLSAS[0][c] end BANCO_BOLSAS[0][c] = nil end
  for i, x in ipairs(lista) do BANCO_BOLSAS[0][31 - i] = x end
  FIRE_EVENT("BAG_UPDATE", 0)
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  FIRE_EVENT("UNIT_INVENTORY_CHANGED", "player")
end

PASO("tres bolsas iguales: un solo «Ponte la bolsa»", function()
  local Bn = NS_OF("Alfa_Bolsas").BolsaNueva
  if not REVISA(Bn and Bn.RevisarAhora and Bn.Base, "no existe BolsaNueva") then return end
  for b = 1, 4 do BANCO_TAM[b] = nil end -- (casillas de bolsa vacías: hay dónde ponerla)
  Bn.Base()
  -- (lo que sale: un aviso o el globo de Lya, que también lo dice: K.Aviso devuelve el marco o true)
  local dichos = 0
  local av0 = N.Kit.Aviso
  N.Kit.Aviso = function(o)
    local r = av0(o)
    if r and type(o) == "table" and o.id == "bolsas.bolsaNueva" then dichos = dichos + 1 end
    return r
  end
  local function cuantos() return dichos end
  local antes = cuantos()
  for i = 1, 3 do
    BANCO_BOLSAS[0][i] = objeto(4496)
    FIRE_EVENT("BAG_UPDATE", 0)
    FIRE_EVENT("BAG_UPDATE_DELAYED")
    TIEMPO(30)
  end
  local n = cuantos() - antes
  N.Kit.Aviso = av0
  REVISA(n == 1, "«Ponte la bolsa» salió " .. n .. " veces por la misma bolsa en 90 s (una basta)")
end)

PASO("50 saqueos en 10 minutos y 2 reacomodos", function()
  for i = 1, 50 do
    saquear(i)
    TIEMPO(12)
    if i == 20 or i == 40 then reacomodar() TIEMPO(3) end
  end
  TIEMPO(30)
  local repetidos = {}
  -- (lo que se abre va por tandas, Bolsas/Abrir.lua: uno con todo cada Ab.CALMA s como mucho; su ritmo
  -- es del arreglo del aviso de abrir)
  local Ab = NS_OF("Alfa_Bolsas").Abrir
  local topeAbrir = 1 + math.floor(600 / (Ab and tonumber(Ab.CALMA) or 600))
  for _, k in ipairs(orden) do
    print(("AVISO x%d  %s"):format(vistos[k], k))
    local tope = k:find("por abrir", 1, true) and topeAbrir or 1
    if vistos[k] > tope then repetidos[#repetidos + 1] = k .. " x" .. vistos[k] end
  end
  REVISA(#repetidos == 0, #repetidos .. " avisos se repitieron en la ráfaga: " .. table.concat(repetidos, " || "))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(2) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
