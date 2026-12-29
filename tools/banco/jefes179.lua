-- Ayudantes de las pruebas prueba_179_jefes_*.lua: la Enciclopedia con el filtro «Jefe» y una banda de mentira.
--   local J = dofile("tools/banco/jefes179.lua")   (después de PRUEBA_ENTRAR)
local N = AlfaNucleo
local J = { N = N, E = NS_OF("Alfa_Enciclopedia"), Mz = NS_OF("Alfa_Mazmorras") }
local E = J.E
local V, Cat = E.V, E.Cat

-- Nombres y fichas del juego, de mentira: todo objeto se llama «Pieza N»; los de Forever son pechos de placas.
local info0 = C_Item.GetItemInfoInstant
C_Item.GetItemNameByID = function(id) return "Pieza " .. tostring(id) end
C_Item.IsItemDataCachedByID = function() return true end
C_Item.GetItemInfoInstant = function(id)
  if tonumber(id) and tonumber(id) >= 200000 then return id, "Armadura", "Placas", "INVTYPE_CHEST", 134400, 4, 4 end
  return info0(id)
end
function J.Enlace(id, q) return ("|cnIQ%d:|Hitem:%d::::::::60:::::|h[Pieza %d]|h|r"):format(q or 4, id, id) end

function J.Esperar(fn, tope)
  for _ = 1, tope or 4000 do if fn() then return true end RUN_TIMERS(1) end
  return fn() and true or false
end
-- (2.0.0: lo que esperaba el catálogo o el botín llega en el cuadro que sigue: E.Luego)
local function porLlegar()
  for k in pairs(E.tareas) do if tostring(k):find("(luego)", 1, true) then return true end end
  return false
end
function J.Quieta()
  return J.Esperar(function() return not porLlegar() and V.Visible() and Cat.Listo(V.est.tipo) and V.est.pend == nil and not V.Buscando() end)
end
function J.Filas() return V.est.resultados.objeto or {} end
function J.Ids()
  local t, l = {}, {}
  for k, i in ipairs(J.Filas()) do l[k] = Cat.Col("objeto").id[i] t[l[k]] = k end
  return t, l
end
function J.Control(clave)
  for _, c in ipairs(V.barras.objeto and V.barras.objeto.controles or {}) do if c.alfaFiltro == clave then return c end end
end
-- Escoge en un desplegable como el jugador: lo abre, mira que la opción esté y la pica.
function J.Elegir(clave, valor)
  local c = J.Control(clave)
  if not REVISA(c and c:IsShown(), "no se ve el filtro «" .. clave .. "»") then return end
  FIRE(c, "OnClick", "LeftButton")
  local esta
  for _, o in ipairs(c.opciones or {}) do if o.valor == valor then esta = o end end
  REVISA(esta, "el filtro «" .. clave .. "» no trae " .. tostring(valor))
  E.K.CerrarMenu()
  c:SetValor(valor)
  c.alCambiar(valor)
  RUN_TIMERS(2)
  J.Quieta()
  return esta
end
function J.Textos(f) return tostring(f.Nombre:GetText()), tostring(f.Linea:GetText()) end
function J.Fila(id)
  for _, f in pairs(V.ui.lf.Lista.filas) do
    if f:IsShown() and tostring(f.Nombre:GetText()) == "Pieza " .. id then return f end
  end
end

-- Una banda: dentro de ese mapa, sin nada secreto.
local dentro
local i0, g0 = IsInInstance, GetInstanceInfo
IsInInstance = function() if dentro then return true, "raid" end return i0() end
GetInstanceInfo = function()
  if dentro then return "Banda", "raid", 9, "40 jugadores", 40, 0, false, dentro, 40 end
  return g0()
end
local C = N.Cliente
local e0, m0 = C.EnInstancia, C.MapaInstancia
C.EnInstancia = function(...) if dentro then return true, "raid" end return e0(...) end
C.MapaInstancia = function(...) if dentro then return dentro end return m0(...) end
function J.Entrar(mapa)
  dentro = mapa
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  TIEMPO(10)
end

-- Los mensajes de botín del juego (el banco no los trae)
for g, t in pairs({ LOOT_ITEM = "%s recibe botín: %s.", LOOT_ITEM_MULTIPLE = "%s recibe botín: %sx%d.", LOOT_ITEM_SELF = "Recibes botín: %s.",
  LOOT_ITEM_SELF_MULTIPLE = "Recibes botín: %sx%d." }) do
  if type(rawget(_G, g)) ~= "string" then rawset(_G, g, t) end
end

-- El historial de tiradas del juego: J.historial[enc] = { { id, calidad } }
J.historial = {}
J.nombres = {}
C_LootHistory = {
  GetLootHistoryTime = function() return GetTime() end,
  GetSortedDropsForEncounter = function(enc)
    local out = {}
    for k, x in ipairs(J.historial[enc] or {}) do
      out[k] = { lootListKey = k, itemHyperlink = J.Enlace(x[1], x[2]), startTime = x.t or GetTime(), duration = 60, playerRollState = 4,
        isTied = false, allPassed = false, winner = { playerName = "Fulanito", playerGUID = "Player-1-0001" },
        rollInfos = { { playerName = "Fulanito", playerGUID = "Player-1-0001", playerClass = "MAGE", roll = 98 } } }
    end
    return out
  end,
  GetAllEncounterInfos = function()
    local out = {}
    for enc in pairs(J.historial) do out[#out + 1] = { encounterID = enc, encounterName = J.nombres[enc] or "", startTime = GetTime(), duration = 60 } end
    return out
  end,
}
-- Cae un jefe y sale su botín en el historial.
function J.Vencer(enc, botin)
  FIRE_EVENT("ENCOUNTER_START", enc, J.nombres[enc] or "Jefe", 9, 40)
  TIEMPO(5)
  for _, x in ipairs(botin or {}) do x.t = GetTime() end
  J.historial[enc] = botin
  FIRE_EVENT("ENCOUNTER_END", enc, J.nombres[enc] or "Jefe", 9, 40, 1)
  FIRE_EVENT("BOSS_KILL", enc, J.nombres[enc] or "Jefe")
  for k in ipairs(botin or {}) do FIRE_EVENT("LOOT_HISTORY_UPDATE_DROP", enc, k) end
  TIEMPO(3)
end
return J
