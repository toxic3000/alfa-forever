-- Prueba de la 1.5.0: las bolsas abiertas en plena pelea (bug del juego real).
-- banco: BANCO_BOLSAS_PROTEGIDAS=1
--
-- (1.7.1) Las casillas en vivo NO son protegidas en el juego (Mainline/ContainerFrame.xml) y en pelea las bolsas de
-- Alfa abren como siempre (prueba_171_pelea.lua). Esta escena se queda con el otro caso: si un día el juego las
-- protegiera (B.Protegidas le pregunta), Alfa no toca nada protegido y deja las del juego a la mano.
--
-- Toxic, en la Granja de Addle (Páramos de Poniente), peleando con los Defias con
-- las bolsas de Alfa abiertas (secciones, «9 nuevos»): saqueó una poción, paño de
-- lana y monedas y el juego dijo «Alfa_Bolsas se ha bloqueado de una acción
-- disponible solo para la interfaz del usuario de Blizzard». Los botones de las
-- casillas en vivo son ContainerFrameItemButtonTemplate (aquí, como si fueran
-- protegidos): en pelea Alfa no puede crearlos, moverlos, mostrarlos ni ocultarlos.
-- El banco lo marca (mock.lua, PLANTILLAS_PROTEGIDAS); se reproduce el
-- camino exacto: botín que llega en plena pelea con la ventana abierta, objetos
-- nuevos que cambian las secciones y una bolsa que crece (botones nuevos).
PRUEBA_AREA("1.5.0 bolsas en pelea")

local enPelea = false
InCombatLockdown = function() return enPelea end
local uac = UnitAffectingCombat
UnitAffectingCombat = function(u, ...) if u == "player" then return enPelea end return uac(u, ...) end
local function pelea(si)
  enPelea = si
  FIRE_EVENT(si and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
end

local OBJ = {
  [6948] = { "Piedra de hogar", 1, 1, 0, 15, 0, "" },
  [2589] = { "Paño de lino", 1, 20, 2, 7, 5, "" },
  [2592] = { "Paño de lana", 1, 20, 3, 7, 5, "" },
  [118] = { "Poción de sanación menor", 1, 5, 1, 0, 1, "" },
  [929] = { "Poción de sanación", 1, 5, 5, 0, 1, "" },
  [9103] = { "Gorro", 1, 1, 10, 4, 1, "INVTYPE_HEAD" },
  [4865] = { "Garra rota", 0, 1, 5, 15, 0, "" },
}
local function enlace(id)
  local o = OBJ[id]
  return "|cffffffff|Hitem:" .. id .. "::::::::|h[" .. o[1] .. "]|h|r"
end
local function idDe(x) return tonumber(x) or tonumber(tostring(x):match("item:(%d+)")) end
C_Item.GetItemInfo = function(x)
  local id = idDe(x)
  local o = id and OBJ[id]
  if not o then return nil end
  return o[1], enlace(id), o[2], 20, 1, "Tipo", "Subtipo", o[3], o[7], 134400 + id % 50, o[4], o[5], o[6]
end
GetItemInfo = C_Item.GetItemInfo
C_Item.GetItemInfoInstant = function(x)
  local id = idDe(x)
  local o = id and OBJ[id]
  if not o then return nil end
  return id, "Tipo", "Subtipo", o[7], 134400 + id % 50, o[5], o[6]
end

local TAM = { [0] = 16, [1] = 0 }
local bolsas = { [0] = {}, [1] = {} }
local nuevos = {}
local function cosa(id, n) return { itemID = id, stackCount = n or 1, quality = OBJ[id][2], hyperlink = enlace(id), isLocked = false, iconFileID = 134400 } end
bolsas[0] = { [1] = cosa(6948), [2] = cosa(2589, 5), [3] = cosa(118, 3), [4] = cosa(9103) }
C_Container = C_Container or {}
C_Container.GetContainerNumSlots = function(b) return TAM[b] or 0 end
C_Container.GetContainerNumFreeSlots = function(b)
  local n, libres = TAM[b] or 0, 0
  for s = 1, n do if not (bolsas[b] and bolsas[b][s]) then libres = libres + 1 end end
  return libres, 0
end
C_Container.GetContainerItemInfo = function(b, s) return bolsas[b] and bolsas[b][s] or nil end
C_Container.GetContainerItemLink = function(b, s) local i = bolsas[b] and bolsas[b][s] return i and i.hyperlink or nil end
C_Container.GetContainerItemID = function(b, s) local i = bolsas[b] and bolsas[b][s] return i and i.itemID or nil end
C_Container.GetContainerItemQuestInfo = function() return { isQuestItem = false } end
C_Container.GetContainerItemCooldown = function() return 0, 0, 0 end
C_NewItems = C_NewItems or {}
C_NewItems.IsNewItem = function(b, s) return nuevos[b .. ":" .. s] or false end

PRUEBA_ENTRAR()
local N = AlfaNucleo
local B = NS_OF("Alfa_Bolsas")
local V = B and B.Ventana

local function bombear()
  local w = V and V.Ventana("bolsas")
  for _ = 1, 120 do
    local fn = w and w:GetScript("OnUpdate")
    if not fn then break end
    fn(w, 0.02)
  end
end

local function vistos(w)
  local n = 0
  for _, fila in pairs(w and w.vivos or {}) do
    for _, b in pairs(fila) do if b and b:IsVisible() then n = n + 1 end end
  end
  return n
end

local win
PASO("abrir las bolsas por primera vez en plena pelea", function()
  local antes0 = #BLOQUEOS_BANCO
  pelea(true)
  V.MostrarBolsas(true)
  bombear()
  TIEMPO(1)
  bombear()
  REVISA(#BLOQUEOS_BANCO == antes0, "abrir las bolsas en pelea: " .. tostring(BLOQUEOS_BANCO[antes0 + 1]))
  -- En pelea las abre el juego (sus bolsas vuelven a su lugar al empezar la pelea);
  -- la de Alfa, al terminar, con sus casillas a la vista.
  local R = B.Reemplazo
  REVISA(R and R.DelJuegoEnPelea and R.DelJuegoEnPelea(), "en pelea las bolsas del juego no quedaron a la mano")
  pelea(false)
  TIEMPO(1)
  bombear()
  REVISA(V.BolsasVisibles(), "al terminar la pelea no se abrieron las bolsas que pediste")
  REVISA(vistos(V.Ventana("bolsas")) >= 4, "las bolsas abiertas tras la pelea salen vacías: " .. vistos(V.Ventana("bolsas")))
  REVISA(not (R and R.DelJuegoEnPelea and R.DelJuegoEnPelea()), "las bolsas del juego siguen a la vista tras la pelea")
  V.MostrarBolsas(false)
  TIEMPO(1)
end)

PASO("abrir las bolsas fuera de pelea", function()
  REVISA(V and V.MostrarBolsas, "no hay las bolsas de Alfa")
  V.MostrarBolsas(true)
  TIEMPO(1)
  bombear()
  win = V.Ventana("bolsas")
  REVISA(win and win:IsShown(), "la ventana de bolsas no abrió")
end)

local antes = #BLOQUEOS_BANCO
PASO("saquear en plena pelea con la ventana abierta", function()
  pelea(true)
  -- Botín: poción de sanación, paño de lana (nuevos) y una bolsa que se pone (botones nuevos).
  bolsas[0][5] = cosa(929, 1); nuevos["0:5"] = true
  bolsas[0][6] = cosa(2592, 3); nuevos["0:6"] = true
  bolsas[0][7] = cosa(4865, 1); nuevos["0:7"] = true
  TAM[1] = 6
  bolsas[1] = { [1] = cosa(2592, 2) }; nuevos["1:1"] = true
  FIRE_EVENT("BAG_UPDATE", 0)
  FIRE_EVENT("BAG_UPDATE", 1)
  FIRE_EVENT("BAG_CONTAINER_UPDATE")
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  FIRE_EVENT("ITEM_PUSH", 0, 134400)
  bombear()
  TIEMPO(2)
  bombear()
  -- El jugador ve lo nuevo aunque las casillas no se muevan: el número de la casilla
  -- de la poción ya dice lo de ahora (los botones se repintan donde están).
  REVISA(#BLOQUEOS_BANCO == antes, "el juego bloquearía a Alfa_Bolsas en pelea: " .. tostring(BLOQUEOS_BANCO[antes + 1]))
  -- Y cerrar y abrir las bolsas en pelea (B, el botón de la mochila) tampoco.
  V.MostrarBolsas(false)
  V.MostrarBolsas(true)
  bombear()
  TIEMPO(1)
  bombear()
  REVISA(#BLOQUEOS_BANCO == antes, "cerrar y abrir las bolsas en pelea: " .. tostring(BLOQUEOS_BANCO[antes + 1]))
  -- La rueda del ratón sobre las casillas y la X de la ventana, en pelea.
  if win.Desp then FIRE(win.Desp, "OnMouseWheel", -1) end
  if win.Cerrar then FIRE(win.Cerrar, "OnClick", "LeftButton") end
  bombear()
  REVISA(#BLOQUEOS_BANCO == antes, "la rueda o la X en pelea: " .. tostring(BLOQUEOS_BANCO[antes + 1]))
  V.MostrarBolsas(true)
  -- Cerrarlas en pelea: se cierran al terminar (lo último que pediste).
  V.MostrarBolsas(false)
  bombear()
  REVISA(#BLOQUEOS_BANCO == antes, "cerrar las bolsas en pelea: " .. tostring(BLOQUEOS_BANCO[antes + 1]))
  V.MostrarBolsas(true)
end)

PASO("al terminar la pelea se acomoda todo", function()
  pelea(false)
  REVISA(V.BolsasVisibles(), "tras la pelea las bolsas no quedaron como pediste (abiertas)")
  TIEMPO(1)
  bombear()
  TIEMPO(1)
  bombear()
  -- 16 + 6 casillas (las vacías se juntan en «libre»): al menos los 8 objetos.
  REVISA(vistos(win) >= 8, "tras la pelea no se ven los objetos nuevos: " .. vistos(win) .. " casillas")
  REVISA((N.PendientesDeCombate and N.PendientesDeCombate() or 0) == 0, "quedaron cosas esperando la pelea")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
