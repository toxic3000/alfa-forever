-- banco: BANCO_FIEL=1
-- Carteles de la 1.7.2 (tools/cartel.py): solo toma fotos, con nombres inventados de objetos y misiones.
--   172-plano   el plano de las Minas de la Muerte con los nombres de todos sus jefes
--   172-ficha   tu ficha con tu pieza más floja y de dónde sale la siguiente
PRUEBA_AREA("carteles 1.7.2")
local adentro = false
local instanciaDeAntes, infoDeAntes = IsInInstance, GetInstanceInfo
IsInInstance = function() if adentro then return true, "party" end return false, "none" end
GetInstanceInfo = function()
  if adentro then return "Las Minas de la Muerte", "party", 1, "Normal", 5, 0, false, 36, 5 end
  return "Reinos del Este", "none", 0, "", 0, 0, false, 0, 0
end
JUGADOR_TOXIC()
GetMoney = function() return 384000 end
PRUEBA_ENTRAR()
local N = AlfaNucleo
SNAPSHOTS = SNAPSHOTS or {}
local function SNAP(nombre, root)
  if not (root and root:IsShown()) then NOTE("galeria172", "no salió «" .. nombre .. "»") return end
  local entries, l, b, w, h = DUMP(root)
  SNAPSHOTS["172-" .. nombre] = { entries = entries, l = l, b = b, w = w, h = h }
end
local JEFES = { [639] = "Edwin VanCleef", [642] = "Triturador de Sneed", [643] = "Sneed", [644] = "Rhahk'Zor", [645] = "Cocinitas",
  [646] = "Señor Smite", [647] = "Capitán Verdepel", [1763] = "Gilnid", [3586] = "Minero Johnson" }
C_TooltipInfo = rawget(_G, "C_TooltipInfo") or {}
local deAntes = C_TooltipInfo.GetHyperlink
C_TooltipInfo.GetHyperlink = function(enlace, ...)
  local id = tonumber(tostring(enlace):match("^unit:Creature%-0%-0%-0%-0%-(%d+)%-"))
  if id and JEFES[id] then return { lines = { { leftText = JEFES[id] } } } end
  return deAntes and deAntes(enlace, ...) or nil
end

PASO("el plano con todos los nombres", function()
  local Mz = NS_OF("Alfa_Mazmorras")
  local D, Md = Mz.D, Mz.MapaDentro
  AlfaDatos.Cargar() AlfaDatos.CargarBotin()
  local CM = C_Map
  local mejor, pos = CM.GetBestMapForUnit, CM.GetPlayerMapPosition
  CM.GetBestMapForUnit = function(u) if adentro then return nil end return mejor(u) end
  CM.GetPlayerMapPosition = function(m, u) if adentro then return nil end return pos(m, u) end
  CM.GetMapGroupID = function() return nil end
  CM.GetMapGroupMembersInfo = function() return nil end
  EJ_GetEncounterInfo = function() return nil end
  local sub = GetSubZoneText
  GetSubZoneText = function() return "" end
  N.Set(D.ID, "historia", false)
  adentro = true
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  TIEMPO(3)
  Md.Abrir()
  local vistas = Md.Leer().propio.vistas
  Md.Abrir(vistas[#vistas].mapa)
  TIEMPO(2)
  SNAP("plano", Md.Ventana())
  Md.Ventana():Cerrar()
  adentro = false
  CM.GetBestMapForUnit, CM.GetPlayerMapPosition, GetSubZoneText = mejor, pos, sub
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  TIEMPO(2)
end)

PASO("tu pieza más floja", function()
  dofile("tools/banco/floja172.lua")
  local CI, AD = C_Item, AlfaDatos
  local info, nombre, adNombre = CI.GetItemInfo, CI.GetItemNameByID, AD.Nombre
  local bonito = "Hombreras del vigía"
  CI.GetItemInfo = function(x) local r = { info(x) } if r[1] then r[1], r[2] = bonito, tostring(r[2]):gsub("%[.-%]", "[" .. bonito .. "]") end return unpack(r, 1, 14) end
  CI.GetItemNameByID = function(x) return nombre(x) and bonito end
  AD.Nombre = function(tipo, id) if tipo == "mision" then return "La guardia del puente" end return adNombre(tipo, id) end
  GetZoneText = function() return "Tierras Altas de Arathi" end
  GetRealZoneText = GetZoneText
  local Fi, Fl = NS_OF("Alfa_Inicio").Ficha, NS_OF("Alfa_Builds").Floja
  GetInventoryItemDurability = function(r) return r <= 10 and 92 or nil, 100 end
  FIRE_EVENT("UPDATE_INVENTORY_DURABILITY")
  FIRE_EVENT("TIME_PLAYED_MSG", 612000, 41000)
  F172.Vestir({ floja = 3 })
  Fl.Olvidar()
  Alfa.RunCommand("ficha")
  for _ = 1, 120 do TIEMPO(0.05) end
  local v = Fi.Ventana()
  v:SetTamano(640, 620)
  Fi.Pintar()
  TIEMPO(0.5)
  SNAP("ficha", v)
end)
IsInInstance, GetInstanceInfo = instanciaDeAntes, infoDeAntes
PRUEBA_FIN("carteles 1.7.2")
