-- banco: BANCO_FIEL=1
-- Galería y carteles de la 1.7.0 (tools/cartel.py, tools/galeria.py): solo toma fotos, con lobos inventados.
--   170-cazan        «Cazan contigo» con cuatro lobos que contestaron
--   170-jefe         la ficha completa de un jefe sobre el plano de su mazmorra
--   170-jefe-ficha   la misma ficha sola
PRUEBA_AREA("galería 1.7.0")
local adentro = false
local instanciaDeAntes, infoDeAntes = IsInInstance, GetInstanceInfo
IsInInstance = function() if adentro then return true, "party" end return false, "none" end
GetInstanceInfo = function()
  if adentro then return "Las Minas de la Muerte", "party", 1, "Normal", 5, 0, false, 36, 5 end
  return "Reinos del Este", "none", 0, "", 0, 0, false, 0, 0
end
PRUEBA_ENTRAR()
local N = AlfaNucleo
SNAPSHOTS = SNAPSHOTS or {}
local function SNAP(nombre, root)
  if not (root and root:IsShown()) then NOTE("galeria170", "no salió «" .. nombre .. "»") return end
  local entries, l, b, w, h = DUMP(root)
  SNAPSHOTS["170-" .. nombre] = { entries = entries, l = l, b = b, w = w, h = h }
end

-- Los nombres que el juego daría de cada jefe y de cada objeto (Alfa no los trae).
local JEFES = { [639] = "Edwin VanCleef", [642] = "Triturador de Sneed", [643] = "Sneed", [644] = "Rhahk'Zor", [645] = "Cocinitas",
  [646] = "Señor Smite", [647] = "Capitán Verdepel", [1763] = "Gilnid" }
local OBJETOS = { [2874] = "Una carta sin enviar", [3637] = "Cabeza de VanCleef", [5193] = "Capa de la Hermandad",
  [5202] = "Camisola de corsario", [5191] = "Púa cruel", [10399] = "Armadura Defias ennegrecida", [2592] = "Paño de lana", [2589] = "Paño de lino" }
C_TooltipInfo = rawget(_G, "C_TooltipInfo") or {}
local deAntes = C_TooltipInfo.GetHyperlink
C_TooltipInfo.GetHyperlink = function(enlace, ...)
  local id = tonumber(tostring(enlace):match("^unit:Creature%-0%-0%-0%-0%-(%d+)%-"))
  if id and JEFES[id] then return { lines = { { leftText = JEFES[id] } } } end
  return deAntes and deAntes(enlace, ...) or nil
end
local nombreObjeto, infoObjeto = C_Item.GetItemNameByID, C_Item.GetItemInfo
C_Item.GetItemNameByID = function(id) return OBJETOS[tonumber(id)] or (nombreObjeto and nombreObjeto(id)) end
C_Item.GetItemInfo = function(id, ...)
  local n = tonumber(tostring(id):match("%d+"))
  if n and OBJETOS[n] then return OBJETOS[n], nil, 2 end
  if infoObjeto then return infoObjeto(id, ...) end
end

PASO("la ficha de un jefe sobre el plano", function()
  local Mz = NS_OF("Alfa_Mazmorras")
  local D, Md, Pj = Mz.D, Mz.MapaDentro, Mz.PinJefe
  if AlfaDatos and AlfaDatos.Cargar then AlfaDatos.Cargar() end
  if AlfaDatos and AlfaDatos.CargarBotin then AlfaDatos.CargarBotin() end
  -- Como en Forever: dentro no hay mapa ni diario ni posición.
  local CM = C_Map
  local mejor, pos = CM.GetBestMapForUnit, CM.GetPlayerMapPosition
  CM.GetBestMapForUnit = function(u) if adentro then return nil end return mejor(u) end
  CM.GetPlayerMapPosition = function(m, u) if adentro then return nil end return pos(m, u) end
  CM.GetMapGroupID = function() return nil end
  CM.GetMapGroupMembersInfo = function() return nil end
  C_EncounterJournal = C_EncounterJournal or {}
  C_EncounterJournal.GetEncountersOnMap = function() return {} end
  EJ_GetEncounterInfo = function() return nil end
  GetSubZoneText = function() return "" end
  N.Set(D.ID, "historia", false)
  adentro = true
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  TIEMPO(3)
  Md.Abrir()
  local pl, pin = Md.Plano(), nil
  for _, v in ipairs(Md.Leer().propio.vistas) do
    Md.Abrir(v.mapa)
    for _, m in ipairs(pl.jefes) do
      if m:IsShown() and m.pin.jefe and m.pin.jefe.npc == 639 and not m.pin.tenue then pin = m.pin break end
    end
    if pin then break end
  end
  if not (pin and Pj.Abrir(pl, pin)) then NOTE("galeria170", "no abrió la ficha del jefe") return end
  TIEMPO(1)
  SNAP("jefe-ficha", Pj.Panel())
  SNAP("jefe", Md.Ventana())
  Pj.Cerrar()
  if Md.Ventana().Cerrar then Md.Ventana():Cerrar() end
  adentro = false
  CM.GetBestMapForUnit, CM.GetPlayerMapPosition = mejor, pos
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  TIEMPO(2)
end)

PASO("«Cazan contigo»", function()
  dofile("tools/banco/manada170.lua")
  local T = M170
  local MN = T.MN
  local Bu, Cc = MN.Buscador, MN.CazanContigo
  if not (Bu and Cc) then NOTE("galeria170", "falta el Buscador") return end
  T.Compartir(true)
  T.Diario()
  T.lobo("Lyara", 0.43, 0.66, 13, "ROGUE")
  T.lobo("Brisa", 0.45, 0.61, 12, "MAGE")
  T.lobo("Colmillo", 0.50, 0.50, 14, "PRIEST", 1436)
  T.llega("1M|101,102", "Lyara")
  if not Cc.Abrir(101) then NOTE("galeria170", "no abrió «Cazan contigo»") return end
  local cid = Bu.Consulta() and Bu.Consulta().cid
  local function contesta(quien, texto) T.llega(("1n|%s|101|%s"):format(tostring(cid), texto), quien, "WHISPER") end
  contesta("Lyara", "4/10,2/5|13|1429|ROGUE|esMX")
  contesta("Brisa", "7/10,1/5|12|1429|MAGE|esMX")
  contesta("Colmillo", "ok|14|1436|PRIEST|esMX")
  contesta("Sombra", "2/10,0/5|11|1429|WARRIOR|enUS")
  RUN_TIMERS(2)
  SNAP("cazan", Cc.Ventana())
end)
IsInInstance, GetInstanceInfo = instanciaDeAntes, infoDeAntes
PRUEBA_FIN("galería 1.7.0")
