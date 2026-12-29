-- banco: BANCO_FIEL=1
-- Foto de la 2.0.0 para el cartel: el panel de Alfa en la subasta, con qué publicar (a cuánto y cuánto queda) y lo que te mejora.
-- La lista, las cuentas y el orden los hace el addon; de muestra son lo que llevas, tu equipo y los precios vistos.
SNAPSHOTS = SNAPSHOTS or {}
local function SNAP(name, root) local e, l, b, w, h = DUMP(root) SNAPSHOTS[name] = { entries = e, l = l, b = b, w = w, h = h } end
PRUEBA_AREA("foto del oro 2.0.0")
dofile("tools/banco/subasta198.lua")
JUGADOR({ bando = "Horda", raza = "Orco", clase = "WARRIOR", nivel = 42, oficios = {} })
do -- ya sabe montar: su oro no está apartado
  local antes = C_SkillInfo.GetSkillLineInfoByID
  C_SkillInfo.GetSkillLineInfoByID = function(id, ...) if id == 762 then return { rank = 75, maxRank = 75, isHeader = false, name = "Equitación" } end return antes(id, ...) end
end
GetMoney = function() return 184250 end
PRUEBA_ENTRAR()
dofile("tools/banco/floja172.lua")
local AD = AlfaDatos
local Co = NS_OF("Alfa_Comercio")
-- el banco no dibuja las monedas dentro del texto: el dinero va con letras, como lo escribe Alfa en el chat (galeria142.lua)
AlfaNucleo.Dinero = AlfaNucleo.DineroTexto

-- lo que vendes: materiales de verdad, con lo que paga el comerciante según los datos de Alfa
S198.OBJ[3860] = { "Barra de mitril", 400, 7, 20, 1 }
for id, o in pairs(S198.OBJ) do local d = AD.Objeto(id) if d and (d.venta or 0) > 0 then o[2] = d.venta end end
-- piezas de herrería de verdad (se venden en la subasta); cuáles te mejoran y cuánto lo dice Alfa
local PIEZAS = { [7933] = "Botas de mitril pesado", [7915] = "Yelmo de hierro bárbaro" }
local COLOR = { [0] = { 0.62, 0.62, 0.62 }, { 1, 1, 1 }, { 0.12, 1, 0 }, { 0, 0.44, 0.87 }, { 0.64, 0.21, 0.93 }, { 1, 0.5, 0 } }
C_Item.GetItemQualityColor = function(q)
  local c = COLOR[q] or COLOR[1]
  return c[1], c[2], c[3], ("ff%02x%02x%02x"):format(c[1] * 255, c[2] * 255, c[3] * 255)
end
local inf = C_Item.GetItemInfo
C_Item.GetItemInfo = function(x)
  local id = tonumber(tostring(x):match("item:(%d+)")) or tonumber(x)
  if S198.OBJ[id or 0] then return S198.Info(x) end
  local t = { inf(x) }
  if PIEZAS[id or 0] and t[1] then t[1] = PIEZAS[id] end
  return unpack(t, 1, 13)
end
GetItemInfo = C_Item.GetItemInfo
F172.Vestir({ atras = 6 })
-- (lleva puesto el equipo de hierro verde, de herrería también: comparaciones de verdad, pieza por pieza)
for ranura, id in pairs({ [1] = 3836, [3] = 3840, [5] = 3844, [7] = 3842, [8] = 3484, [9] = 3835, [10] = 3485 }) do F172.Poner(ranura, id) end
AlfaNucleo.Equipo.Invalidar()
-- los nombres de las ranuras los pone el juego
for g, t in pairs({ HEADSLOT = "Cabeza", CHESTSLOT = "Pecho", FEETSLOT = "Pies", HANDSSLOT = "Manos", LEGSSLOT = "Piernas" }) do rawset(_G, g, t) end

local hoy = Co.Ahora() - 2 * 3600 -- tu escaneo de hace un rato
local function precio(id, cobre, n) local r = Co.Reino() r.p[id], r.h[id] = nil, nil Co.Anotar(id, cobre, n or 30, 1, hoy) end
precio(3860, 2400) precio(4306, 422) precio(2772, 950) precio(4234, 760) precio(2838, 380)

S198.Bolsas({ { 3860, 20 }, { 4306, 20 }, { 4306, 20 }, { 2772, 14 }, { 4234, 16 }, { 2838, 20 } })
S198.Abrir() RATO198() RATO198()
S198.Publicar(3860, 20, 2400) -- el jugador ya publicó la primera: Alfa la tacha y sigue la siguiente
-- tu búsqueda de armaduras, a la vista
local vistas = {}
for _, v in ipairs({ { 7933, 41000 }, { 7915, 26500 } }) do
  vistas[#vistas + 1] = { itemKey = { itemID = v[1], itemLevel = 0, itemSuffix = 0, battlePetSpeciesID = 0 }, minPrice = v[2], totalQuantity = 1, containsOwnerItem = false }
end
C_AuctionHouse.GetBrowseResults = function() return vistas end
FIRE_EVENT("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
RATO198() RATO198()
local p = Co.Vender.Panel()
print("PANEL:\n" .. S198.Textos(p))
SNAP("200-oro", p)
PRUEBA_FIN()
