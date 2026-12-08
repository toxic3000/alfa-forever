-- Prueba de la 1.5.9: quitarle el candado a un objeto, como lo hace el jugador.
--
-- Toxic (07/12/2026): «había bugs inclusive para quitarle el candado a los ítems del inventario». Dos causas:
--   1. desde la 1.5.0, Alt+clic abre la ficha de la Enciclopedia con CUALQUIER botón: Alt+clic derecho (el candado)
--      abría la Enciclopedia encima del menú. La 1.4.6 solo la abría con el izquierdo;
--   2. el menú no sabía que un objeto es de misión (solo lo sabe su casilla): decía «Ponerle candado» con el
--      candado a la vista, y quitarlo no lo quitaba nunca.
-- La prueba de siempre (prueba_138_candado) usaba un K.Menu de mentira y la Enciclopedia sin cargar: no lo veía.
-- Aquí el clic entra por donde entra en el juego (HandleModifiedItemClick -> N.ClicObjeto) y el menú es el de verdad.

-- id -> { nombre, calidad, montón, clase }
local OBJ = {
  [2589] = { "Lino", 1, 20, 7 },
  [9300] = { "Hoja de la luna", 4, 1, 2 },      -- épico: candado automático
  [5100] = { "Nota manchada", 1, 1, 15 },       -- empieza una misión (clase Varios, no 12): candado automático
}
local function enlace(id)
  return "|cffffffff|Hitem:" .. id .. ":::::::::35:::::|h[" .. OBJ[id][1] .. "]|h|r"
end
local function idDe(x) return tonumber(tostring(x):match("item:(%d+)") or x) end
C_Item.GetItemInfo = function(x)
  local o = OBJ[idDe(x)]
  if not o then return nil end
  return o[1], enlace(idDe(x)), o[2], 20, 1, "Tipo", "Subtipo", o[3], "", 134400, 0, o[4], 0
end
GetItemInfo = C_Item.GetItemInfo
local bolsa = {}
for i, id in ipairs({ 2589, 9300, 5100 }) do
  bolsa[i] = { itemID = id, stackCount = 1, quality = OBJ[id][2], hyperlink = enlace(id) }
end
C_Container = C_Container or {}
C_Container.GetContainerNumSlots = function(b) return b == 0 and 16 or 0 end
C_Container.GetContainerNumFreeSlots = function(b) return b == 0 and 13 or 0, 0 end
C_Container.GetContainerItemInfo = function(b, s) return b == 0 and bolsa[s] or nil end
C_Container.GetContainerItemLink = function(b, s) local i = b == 0 and bolsa[s] return i and i.hyperlink or nil end
C_Container.GetContainerItemID = function(b, s) local i = b == 0 and bolsa[s] return i and i.itemID or nil end
C_Container.GetContainerItemQuestInfo = function(b, s)
  local i = b == 0 and bolsa[s]
  return { isQuestItem = false, questID = i and i.itemID == 5100 and 777 or nil }
end
C_Container.GetContainerItemCooldown = function() return 0, 0, 0 end

PRUEBA_AREA("1.5.9 candado")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local Cd = NS_OF("Alfa_Bolsas").Candado
local EV = NS_OF("Alfa_Enciclopedia").V

-- El menú de verdad, anotando qué ofrece; y cuántas veces se pide la ficha de la Enciclopedia.
local menu
local menuReal = K.Menu
K.Menu = function(dueno, ops, valor, fn, ancho)
  menu = { ops = ops, fn = fn }
  return menuReal(dueno, ops, valor, fn, ancho)
end
local fichas = 0
EV.Abrir = function() fichas = fichas + 1 end

local function altClic(id, boton)
  menu, fichas = nil, 0
  local alt, raton = IsAltKeyDown, GetMouseButtonClicked
  IsAltKeyDown = function() return true end
  GetMouseButtonClicked = function() return boton end
  NOW = NOW + 1
  N.Base.AlClicObjeto(enlace(id)) -- lo que engancha a HandleModifiedItemClick
  IsAltKeyDown, GetMouseButtonClicked = alt, raton
end
local function texto() return menu and menu.ops and menu.ops[1] and menu.ops[1].texto or "(sin menú)" end
local CASILLA = { [2589] = 1, [9300] = 2, [5100] = 3 }
local function candado(id) return (Cd.TieneCasilla(0, CASILLA[id])) and true or false end

PASO("Alt+clic derecho: solo el menú del candado", function()
  for id in pairs(OBJ) do
    altClic(id, "RightButton")
    REVISA(menu ~= nil, OBJ[id][1] .. ": Alt+clic derecho no abrió el menú del candado")
    REVISA(fichas == 0, OBJ[id][1] .. ": Alt+clic derecho abrió la Enciclopedia encima del menú del candado")
  end
end)

PASO("Alt+clic izquierdo: solo la ficha", function()
  altClic(2589, "LeftButton")
  REVISA(fichas == 1, "Alt+clic izquierdo no abrió la ficha del objeto")
  REVISA(menu == nil, "Alt+clic izquierdo abrió el menú del candado")
  -- (un enlace del chat no siempre dice el botón: sigue abriendo la ficha)
  altClic(2589, nil)
  REVISA(fichas == 1, "sin saber el botón, Alt+clic ya no abre la ficha")
end)

PASO("el menú dice lo que se ve, y quitarlo lo quita", function()
  for _, id in ipairs({ 9300, 5100 }) do
    REVISA(candado(id), OBJ[id][1] .. ": no traía su candado automático")
    altClic(id, "RightButton")
    REVISA(texto() == "Quitarle el candado", OBJ[id][1] .. ": con el candado a la vista, el menú dice «" .. texto() .. "»")
    if menu then menu.fn("alternar") end
    REVISA(not candado(id), OBJ[id][1] .. ": se le quitó el candado y lo sigue teniendo")
    altClic(id, "RightButton")
    REVISA(texto() == "Ponerle candado", OBJ[id][1] .. ": ya sin candado, el menú dice «" .. texto() .. "»")
    if menu then menu.fn("alternar") end
    REVISA(candado(id), OBJ[id][1] .. ": se le volvió a poner el candado y no lo tiene")
    altClic(id, "RightButton")
    if menu then menu.fn("alternar") end
    REVISA(not candado(id), OBJ[id][1] .. ": la segunda vez ya no se le pudo quitar")
  end
end)

PASO("uno puesto a mano, también en combate", function()
  altClic(2589, "RightButton")
  if menu then menu.fn("alternar") end
  REVISA(candado(2589), "no se le puso el candado al lino")
  local antes = InCombatLockdown
  InCombatLockdown = function() return true end
  altClic(2589, "RightButton") -- en combate cambia sin menú
  InCombatLockdown = antes
  REVISA(not candado(2589), "en combate, Alt+clic derecho no le quitó el candado al lino")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
