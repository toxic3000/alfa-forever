-- Prueba de la 1.4.6: lo que suelta cada jefe y el jefe en 3D, desde su pin del mapa.
--
-- Pedido de Toxic: en el mapa de la mazmorra de Alfa, un clic en la calavera
-- de un jefe enseña lo que suelta (ícono, nombre y %) y al jefe en 3D para
-- girarlo, como hace otro addon de mapas (solo la idea). Se revisa: el botín
-- sale de los datos propios de Alfa (AlfaDatos.Botin, nunca del Codex), los
-- nombres los da el juego y llegan tarde (la lista se rehace al llegar), un
-- jefe que Alfa no conoce dice «Lo aprendo cuando lo enfrentes» y se aprende al
-- pelear (ENCOUNTER_END + el GUID de boss1), un GUID secreto no rompe nada,
-- arrastrar el plano no abre la ventanita, y nada en combate.
PRUEBA_AREA("1.4.6 mapa: botín y 3D")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local Mz = NS_OF("Alfa_Mazmorras")
local D, Md, Bj, Pj = Mz.D, Mz.MapaDentro, Mz.Brujula, Mz.PinJefe
local AD = rawget(_G, "AlfaDatos")

SNAPSHOTS = SNAPSHOTS or {}
local function SNAP(nombre, root)
  local entries, l, b, w, h = DUMP(root)
  SNAPSHOTS["146-" .. nombre] = { entries = entries, l = l, b = b, w = w, h = h }
end

-- Las Minas de la Muerte de prueba: VanCleef (encuentro 167 -> PNJ 639 en los
-- datos de Alfa) y dos jefes que los datos no tienen (9999 y 9998).
local KEY = "prueba-minas"
local JEFES = {
  { id = "j1", orden = 1, indice = 1, nombre = "Edwin VanCleef", encuentro = 167 },
  { id = "j2", orden = 2, indice = 2, nombre = "Sombra Desconocida", encuentro = 9999 },
  { id = "j3", orden = 3, indice = 3, nombre = "Rey Escondido", encuentro = 9998 },
}
local real = { Jefes = D.Jefes, Actual = D.MazmorraActual, Nombre = D.Nombre }
D.Jefes = function(k) if k == KEY then return JEFES end return real.Jefes(k) end
D.MazmorraActual = function() return KEY end
D.Nombre = function(k) if k == KEY then return "Las Minas de Prueba" end return real.Nombre(k) end

local CM = C_Map
local guardado = {}
for _, k in ipairs({ "GetBestMapForUnit", "GetMapInfo", "GetMapGroupID", "GetMapGroupMembersInfo", "GetMapArtLayers", "GetMapArtLayerTextures", "GetPlayerMapPosition", "GetMapLinksForMap" }) do guardado[k] = CM[k] end
CM.GetBestMapForUnit = function() return 9101 end
CM.GetMapInfo = function(id)
  if id == 9101 then return { mapID = id, name = "Las Minas de Prueba", mapType = 4, parentMapID = 1413 } end
  return guardado.GetMapInfo and guardado.GetMapInfo(id)
end
CM.GetMapGroupID = function() return nil end
CM.GetMapArtLayers = function(id) if id == 9101 then return { { layerWidth = 1002, layerHeight = 668, tileWidth = 256, tileHeight = 256 } } end return nil end
CM.GetMapArtLayerTextures = function() local t = {} for i = 1, 12 do t[i] = 136000 + i end return t end
CM.GetPlayerMapPosition = function() return nil end
CM.GetMapLinksForMap = function() return {} end
local inst = IsInInstance
IsInInstance = function() return true, "party" end
C_EncounterJournal = C_EncounterJournal or {}
local EJreal = { On = C_EncounterJournal.GetEncountersOnMap, Ent = C_EncounterJournal.GetDungeonEntrancesForMap }
-- Del diario (901..903) al encuentro (167, 9999, 9998), como en el juego (7.º valor).
local DIARIO = { [901] = { "Edwin VanCleef", 167 }, [902] = { "Sombra Desconocida", 9999 }, [903] = { "Rey Escondido", 9998 } }
C_EncounterJournal.GetEncountersOnMap = function(m)
  if m ~= 9101 then return {} end
  return { { encounterID = 901, mapX = 0.80, mapY = 0.20 }, { encounterID = 902, mapX = 0.30, mapY = 0.60 }, { encounterID = 903, mapX = 0.50, mapY = 0.80 } }
end
C_EncounterJournal.GetDungeonEntrancesForMap = function() return {} end
local ejInfo = rawget(_G, "EJ_GetEncounterInfo")
EJ_GetEncounterInfo = function(id)
  local d = DIARIO[id]
  if not d then return nil end
  return d[1], "", id, 0, "", 0, d[2], 9101
end
-- El modelo del diario: solo VanCleef trae el suyo.
local ejCriatura = rawget(_G, "EJ_GetCreatureInfo")
EJ_GetCreatureInfo = function(i, diario) if i == 1 and diario == 901 then return 1, "Edwin VanCleef", "", 7777, 0, 0 end return nil end
local retrato = nil
local retratoReal = rawget(_G, "SetPortraitTextureFromCreatureDisplayID")
SetPortraitTextureFromCreatureDisplayID = function(tex, id) retrato = id end
N.Set(D.ID, "historia", false)

-- Los nombres de los objetos los da el juego y llegan tarde.
local NOMBRES = { [5193] = "Capa de la Hermandad", [5202] = "Camisola de corsario", [5191] = "Púa cruel", [10399] = "Armadura Defias ennegrecida",
  [2874] = "Una carta sin enviar", [3637] = "Cabeza de VanCleef", [2592] = "Paño de lana", [2589] = "Paño de lino", [414] = "Queso de Dalaran", [1179] = "Leche helada" }
local cacheObj, pedidos = {}, {}
local CI = C_Item
local ciReal = { Nombre = CI.GetItemNameByID, Pedir = CI.RequestLoadItemDataByID }
CI.GetItemNameByID = function(id) return cacheObj[id] end
CI.RequestLoadItemDataByID = function(id) pedidos[id] = (pedidos[id] or 0) + 1 end
local function llegan()
  for id in pairs(pedidos) do
    cacheObj[id] = NOMBRES[id] or ("Objeto " .. id)
    FIRE_EVENT("ITEM_DATA_LOAD_RESULT", id, true)
  end
end

local guidReal, nombreReal = UnitGUID, UnitName
local combateReal = InCombatLockdown
local function ENTER_COMBAT() InCombatLockdown = function() return true end FIRE_EVENT("PLAYER_REGEN_DISABLED") end
local function LEAVE_COMBAT() InCombatLockdown = combateReal FIRE_EVENT("PLAYER_REGEN_ENABLED") end

local function pinDe(encuentro)
  local pl = Md.Plano()
  for _, m in ipairs(pl and pl.jefes or {}) do
    if m:IsShown() and m.pin and m.pin.dungeon == encuentro then return m end
  end
  return nil
end
local function clic(m)
  FIRE(m, "OnMouseDown", "LeftButton")
  FIRE(m, "OnMouseUp", "LeftButton")
end
local function panel() return Pj and Pj.Panel() end
local function filas()
  local out = {}
  local p = panel()
  for _, f in ipairs(p and p.filas or {}) do if f:IsShown() then out[#out + 1] = f end end
  return out
end
local function nota() local p = panel() return p and p.Nota:GetText() or "" end

---------------------------------------------------------------------------
PASO("los datos de Alfa traen lo que suelta un jefe (y solo jefes)", function()
  REVISA(AD ~= nil and type(AD.Botin) == "function", "no existe AlfaDatos.Botin")
  if not (AD and AD.Botin) then return end
  local b = AD.Botin(639)
  REVISA(type(b) == "table" and #b >= 5, "Edwin VanCleef (639) no trae su botín")
  local capa, cabeza
  for _, o in ipairs(b or {}) do
    if o.id == 5193 then capa = o end
    if o.id == 3637 then cabeza = o end
  end
  REVISA(capa and math.abs(capa.pct - 30) < 0.01 and not capa.mision, "la Capa de la Hermandad (5193) no sale con su 30 %")
  REVISA(cabeza and cabeza.mision, "la Cabeza de VanCleef (3637) no sale como objeto de misión")
  REVISA(b and b[1] and b[1].pct >= b[#b].pct, "el botín no va de más probable a menos")
  for _, o in ipairs(b or {}) do REVISA(o.nombre == nil and o.name == nil, "el botín trae nombres (los da el juego)") break end
  REVISA(AD.Botin(6) == nil, "una alimaña kobold (6) tiene «botín de jefe»")
  REVISA(AD.JefeDeEncuentro and AD.JefeDeEncuentro(167) == 639, "el encuentro 167 no lleva a VanCleef (639)")
  REVISA(AD.Cuantos("botin") > 100, "muy pocos jefes con botín: " .. tostring(AD.Cuantos("botin")))
end)

PASO("clic en la calavera de VanCleef: su botín, con los nombres que da el juego", function()
  REVISA(Pj ~= nil, "no existe PinJefe.lua (Alfa_Mazmorras)")
  if not Pj then return end
  Md.Abrir()
  Bj.OlvidarPines()
  Md.Pintar()
  TIEMPO(1)
  local m = pinDe(167)
  REVISA(m ~= nil, "no sale el pin de VanCleef en el mapa")
  if not m then return end
  local _, globo = Md.InfoPin(Md.Plano(), m.pin)
  REVISA(globo and globo:find("Clic: lo que suelta", 1, true), "el globo del pin no dice que con un clic se ve lo que suelta")
  clic(m)
  REVISA(Pj.Visible(), "el clic en el pin no abrió lo que suelta")
  local f = filas()
  REVISA(#f >= 3, "la ventanita no enseña su botín: " .. #f .. " filas")
  REVISA(pedidos[5193], "no le pidió al juego el nombre de la capa")
  REVISA(f[1] and f[1].Nombre:GetText() == "Cargando…", "sin el nombre del juego no dice «Cargando…»: " .. tostring(f[1] and f[1].Nombre:GetText()))
  llegan()
  TIEMPO(1)
  f = filas()
  local capa
  for _, x in ipairs(f) do if x.dato and x.dato.id == 5193 then capa = x end end
  REVISA(capa and capa.Nombre:GetText() == "Capa de la Hermandad", "al llegar el nombre del juego la lista no se rehízo: " .. tostring(capa and capa.Nombre:GetText()))
  REVISA(capa and capa.Pct:GetText() == "30 %", "la capa no dice su 30 %: " .. tostring(capa and capa.Pct:GetText()))
  local mision
  for _, x in ipairs(f) do if x.dato and x.dato.id == 3637 then mision = x end end
  REVISA(mision and mision.Pct:GetText() == "de misión", "la cabeza no dice que es de misión")
  REVISA(panel().Nombre:GetText() == "Edwin VanCleef", "la ventanita no dice el nombre del jefe")
  -- Nada se sale de su caja.
  local p = panel()
  -- (1.7.0, M3: la lista entera se desplaza; lo que queda debajo de su recuadro se ve con la rueda,
  -- así que de esas filas solo se pide que no se corten. El recuadro sí, dentro de la ventanita.)
  local vista = p.Lista
  REVISA(not vista or vista:GetBottom() >= p:GetBottom() - 0.5, "la lista del botín se sale de la ventanita")
  for _, x in ipairs(f) do
    local aLaVista = not vista or x:GetTop() <= vista:GetTop() + 0.5 and x:GetBottom() >= vista:GetBottom() - 0.5
    if aLaVista then REVISA(x:GetBottom() >= p:GetBottom() - 0.5, "una fila del botín se sale de la ventanita") end
    REVISA(not (x.Nombre.IsTruncated and x.Nombre:IsTruncated()), "un nombre de objeto se corta")
  end
  REVISA(p:GetBottom() >= Md.Plano():GetBottom() - 0.5, "la ventanita se sale del plano")
  SNAP("botin-vancleef", p)
end)

PASO("el jefe en 3D (o su retrato), y arrastrar lo gira", function()
  local p = panel()
  if not p then return end
  -- El modelo del banco no sabe SetDisplayInfo: el retrato del diario.
  REVISA(p.vista == "retrato" and retrato == 7777, "sin modelo no salió su retrato del diario: " .. tostring(p.vista))
  local mo = p.Modelo
  REVISA(mo ~= nil, "no hay modelo 3D en la ventanita")
  if not mo then return end
  local puesto, cara = nil, nil
  mo.SetDisplayInfo = function(self, id) puesto = id end
  mo.SetFacing = function(self, f) cara = f end
  Pj.Cerrar()
  clic(pinDe(167))
  REVISA(p.vista == "modelo" and puesto == 7777 and mo:IsShown(), "no puso el modelo del diario: " .. tostring(p.vista))
  local cx = 100
  local cur = GetCursorPosition
  GetCursorPosition = function() return cx, 100 end
  FIRE(mo, "OnMouseDown", "LeftButton")
  cx = 190
  FIRE(mo, "OnUpdate", 0.02)
  FIRE(mo, "OnMouseUp", "LeftButton")
  GetCursorPosition = cur
  REVISA(cara and cara > 0.5, "arrastrar no gira al jefe: " .. tostring(cara))
  REVISA(mo:GetScript("OnUpdate") == nil, "el modelo se quedó corriendo algo en cada cuadro")
  -- Un clic en el mismo pin la cierra.
  clic(pinDe(167))
  REVISA(not Pj.Visible(), "otro clic en el mismo pin no la cierra")
end)

PASO("arrastrar el plano (empezando sobre un pin) no abre nada", function()
  local m = pinDe(167)
  if not m then return end
  local pl = Md.Plano()
  FIRE(m, "OnMouseDown", "LeftButton")
  pl.ox = (pl.ox or 0) + 30
  FIRE(m, "OnMouseUp", "LeftButton")
  pl.ox = pl.ox - 30
  REVISA(not Pj.Visible(), "arrastrar el plano abrió lo que suelta")
end)

PASO("un jefe que Alfa no conoce: «Lo aprendo cuando lo enfrentes»", function()
  local m = pinDe(9999)
  REVISA(m ~= nil, "no sale el pin del jefe desconocido")
  if not m then return end
  clic(m)
  REVISA(Pj.Visible(), "con un jefe desconocido no abre la ventanita")
  REVISA(nota():find("Lo aprendo cuando lo enfrentes", 1, true), "no dice que lo aprende al enfrentarlo: " .. nota())
  REVISA(#filas() == 0, "inventó un botín para un jefe que no conoce")
  REVISA(panel().vista == "icono", "sin modelo ni retrato no sale la calavera")
end)

PASO("se aprende al pelear: ENCOUNTER_END y el GUID de boss1", function()
  UnitGUID = function(u) if u == "boss1" then return "Creature-0-4378-36-12-639-00004F2A1B" end return guidReal(u) end
  UnitName = function(u) if u == "boss1" then return "Sombra Desconocida" end return nombreReal(u) end
  FIRE_EVENT("ENCOUNTER_END", 9999, "Sombra Desconocida", 1, 5, 1)
  TIEMPO(1)
  REVISA(N.Datos(D.ID).jefesNpc and N.Datos(D.ID).jefesNpc[9999] == 639, "no aprendió quién es el jefe del encuentro 9999")
  REVISA(#filas() >= 3, "con el jefe ya aprendido, la ventanita abierta no enseña su botín")
  REVISA(not nota():find("Lo aprendo", 1, true), "sigue diciendo «Lo aprendo» con el jefe ya aprendido")
  local npc, de = Pj.Npc(pinDe(9999).pin)
  REVISA(npc == 639 and de == "aprendido", "lo aprendido no manda: " .. tostring(npc) .. " " .. tostring(de))
  UnitGUID, UnitName = guidReal, nombreReal
  Pj.Cerrar()
end)

PASO("un GUID y un nombre secretos no rompen nada ni se guardan", function()
  UnitGUID = function(u) if u:find("^boss") then return SECRETO("Creature-0-4378-36-12-646-00004F2A1C") end return guidReal(u) end
  UnitName = function(u) if u:find("^boss") then return SECRETO("Rey Escondido") end return nombreReal(u) end
  local ok, e = pcall(Pj.Aprender, 9998, SECRETO("Rey Escondido"))
  REVISA(ok, "un GUID secreto rompió el aprendizaje: " .. tostring(e))
  FIRE_EVENT("ENCOUNTER_START", 9998, SECRETO("Rey Escondido"), 1, 5)
  FIRE_EVENT("ENCOUNTER_END", SECRETO(9998), "Rey Escondido", 1, 5, 1)
  REVISA(N.Datos(D.ID).jefesNpc[9998] == nil, "guardó un jefe desde un GUID secreto")
  UnitGUID, UnitName = guidReal, nombreReal
  -- Con el blanco (el último recurso): solo si se puede leer.
  UnitGUID = function(u) if u == "target" then return SECRETO("Creature-0-4378-36-12-646-00004F2A1C") end return guidReal(u) end
  REVISA(pcall(Pj.AprenderBlanco) and Pj.AprenderBlanco() == nil, "el blanco secreto se aprendió o rompió")
  UnitGUID = function(u) if u == "target" then return "Creature-0-4378-36-12-646-00004F2A1C" end return guidReal(u) end
  UnitName = function(u) if u == "target" then return "Rey Escondido" end return nombreReal(u) end
  REVISA(Pj.AprenderBlanco() == 646, "un jefe de la mazmorra en tu blanco no se aprendió por su nombre")
  local npc, de = Pj.Npc(pinDe(9998).pin)
  -- (1.4.9, C47: con el jefe de la lista, su encuentro queda aprendido: «aprendido» manda sobre «nombre».)
  REVISA(npc == 646 and (de == "nombre" or de == "aprendido"), "el blanco no sirvió como último recurso: " .. tostring(npc) .. " " .. tostring(de))
  UnitGUID, UnitName = guidReal, nombreReal
end)

PASO("en combate: se cierra, no abre y no carga los datos", function()
  clic(pinDe(167))
  REVISA(Pj.Visible(), "no abrió fuera de combate")
  ENTER_COMBAT()
  REVISA(not Pj.Visible(), "al empezar la pelea la ventanita siguió abierta")
  local m = pinDe(167)
  REVISA(m and not m:IsMouseEnabled(), "en combate el pin toma el ratón")
  clic(m)
  REVISA(not Pj.Visible(), "en combate el pin abrió la ventanita")
  REVISA(Pj.Abrir(Md.Plano(), m.pin) == false, "en combate Pj.Abrir abrió")
  -- (los datos ya están cargados: se revisa que en combate ni se pidan)
  local cargar, pedidas = AD.Cargar, 0
  AD.Cargar = function(...) pedidas = pedidas + 1 return cargar(...) end
  clic(m)
  FIRE_EVENT("ENCOUNTER_START", 167, "Edwin VanCleef", 1, 5)
  AD.Cargar = cargar
  REVISA(pedidas == 0, "en combate se pidieron los datos de Alfa: " .. pedidas)
  LEAVE_COMBAT()
  REVISA(m:IsMouseEnabled(), "al salir de combate el pin no vuelve a tomar el clic")
  clic(m)
  REVISA(Pj.Visible() and #filas() >= 3, "al salir de combate no vuelve a enseñar el botín: " .. tostring(Pj.Visible()) .. " " .. #filas() .. " " .. nota())
  Pj.Cerrar()
end)

PASO("el ratón sigue siendo del jugador", function()
  if Md.Ventana() then Md.Ventana():Cerrar() end
  REVISA(not Pj.Visible(), "al cerrar el mapa la ventanita sigue a la vista")
  IsInInstance = function() return false end
  Bj.Pintar()
  TIEMPO(5)
  RATON_LIMPIO("al final")
end)

IsInInstance = inst
D.Jefes, D.MazmorraActual, D.Nombre = real.Jefes, real.Actual, real.Nombre
for k, f in pairs(guardado) do CM[k] = f end
C_EncounterJournal.GetEncountersOnMap, C_EncounterJournal.GetDungeonEntrancesForMap = EJreal.On, EJreal.Ent
EJ_GetEncounterInfo, EJ_GetCreatureInfo, SetPortraitTextureFromCreatureDisplayID = ejInfo, ejCriatura, retratoReal
CI.GetItemNameByID, CI.RequestLoadItemDataByID = ciReal.Nombre, ciReal.Pedir
PRUEBA_FIN()
