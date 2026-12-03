-- Prueba de la 1.4.7, paquete D: Mazmorras y Combate (C40, C41, O56, O34, O37, U51).
--
--   C40  Pj.Npc: los datos de Alfa primero; aprender al pelear solo si el PNJ
--        de los datos está de veras en boss1..5 (un ayudante en boss1 no queda
--        como el jefe ni tapa al de los datos).
--   C41  Los pines del mapa: el número del diario no se compara con el del
--        encuentro de los jefes de Alfa (otro jefe puede tener ese número).
--   O56  En vivo: una ráfaga de QUEST_LOG_UPDATE lee tus misiones una vez.
--   O34  Amenaza: solo los avisos de "player" y "target" piden repintar.
--   O37  Marca de misión: una sola pasada por cuadro para las placas nuevas.
--   U51  «Centrar en mí»: el mismo ícono, nombre y globo en los dos mapas.
PRUEBA_AREA("1.4.7 mazmorras y combate")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local Mz = NS_OF("Alfa_Mazmorras")
local Cb = NS_OF("Alfa_Combate")
local D, Md, Bj, Pj, Ev = Mz.D, Mz.MapaDentro, Mz.Brujula, Mz.PinJefe, Mz.EnVivo
local AD = rawget(_G, "AlfaDatos")
N.Set(D.ID, "historia", false)

local guidReal, nombreReal = UnitGUID, UnitName
local inst = IsInInstance

---------------------------------------------------------------------------
PASO("C40: los datos de Alfa mandan sobre lo aprendido", function()
  REVISA(AD and AD.Cargar and AD.Cargar(), "no cargan los datos de Alfa")
  REVISA(AD.JefeDeEncuentro(167) == 639, "el encuentro 167 no lleva a VanCleef (639) en los datos")
  local t = N.Datos(D.ID)
  t.jefesNpc = t.jefesNpc or {}
  t.jefesNpc[167] = 4444 -- un ayudante que se aprendió mal (boss1)
  local npc, de = Pj.Npc({ dungeon = 167 })
  REVISA(npc == 639 and de == "datos", "lo aprendido tapó a los datos: " .. tostring(npc) .. " " .. tostring(de))
  t.jefesNpc[167] = nil
end)

PASO("C40: solo se aprende si el PNJ de los datos está en boss1..5", function()
  local t = N.Datos(D.ID)
  t.jefesNpc = t.jefesNpc or {}
  t.jefesNpc[167] = nil
  -- boss1 es un ayudante y VanCleef no está: no se aprende nada.
  UnitGUID = function(u) if u == "boss1" then return "Creature-0-4378-36-12-4444-00004F2A1B" end return guidReal(u) end
  UnitName = function(u) if u == "boss1" then return "Pirata Defias" end return nombreReal(u) end
  local r = Pj.Aprender(167, "Edwin VanCleef")
  REVISA(r == nil and t.jefesNpc[167] == nil, "aprendió a un ayudante como el jefe: " .. tostring(r) .. " / " .. tostring(t.jefesNpc[167]))
  -- boss1 el ayudante, boss2 VanCleef (sin poder leer el nombre): se elige a VanCleef.
  UnitGUID = function(u)
    if u == "boss1" then return "Creature-0-4378-36-12-4444-00004F2A1B" end
    if u == "boss2" then return "Creature-0-4378-36-12-639-00004F2A1C" end
    return guidReal(u)
  end
  UnitName = function(u) if u:find("^boss") then return SECRETO("x") end return nombreReal(u) end
  r = Pj.Aprender(167, SECRETO("Edwin VanCleef"))
  REVISA(r == 639 and t.jefesNpc[167] == 639, "con VanCleef en boss2 no lo eligió a él: " .. tostring(r) .. " / " .. tostring(t.jefesNpc[167]))
  -- Un encuentro que los datos no conocen se aprende como antes (el primero).
  r = Pj.Aprender(9997, nil)
  REVISA(r == 4444, "sin datos dejó de aprender al pelear: " .. tostring(r))
  t.jefesNpc[9997], t.jefesNpc[167] = nil, nil
  UnitGUID, UnitName = guidReal, nombreReal
end)

PASO("C40: en una pelea no se leen los datos; se decide al terminar", function()
  local t = N.Datos(D.ID)
  t.jefesNpc = t.jefesNpc or {}
  t.jefesNpc[167] = nil
  UnitGUID = function(u)
    if u == "boss1" then return "Creature-0-4378-36-12-4444-00004F2A1B" end
    if u == "boss2" then return "Creature-0-4378-36-12-639-00004F2A1C" end
    return guidReal(u)
  end
  local combateReal = InCombatLockdown
  InCombatLockdown = function() return true end
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  local cargar, pedidas = AD.Cargar, 0
  AD.Cargar = function(...) pedidas = pedidas + 1 return cargar(...) end
  FIRE_EVENT("ENCOUNTER_START", 167, "Edwin VanCleef", 1, 5)
  AD.Cargar = cargar
  REVISA(pedidas == 0, "en la pelea se pidieron los datos de Alfa: " .. pedidas)
  REVISA(t.jefesNpc[167] == nil, "en la pelea se guardó un jefe sin mirar los datos: " .. tostring(t.jefesNpc[167]))
  InCombatLockdown = combateReal
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  TIEMPO(1)
  REVISA(t.jefesNpc[167] == 639, "al terminar la pelea no se aprendió a VanCleef (boss2): " .. tostring(t.jefesNpc[167]))
  t.jefesNpc[167] = nil
  UnitGUID = guidReal
end)

---------------------------------------------------------------------------
-- El mapa de una mazmorra de prueba (como prueba_146_mapa_botin).
local KEY = "prueba-147"
local JEFES = {
  { id = "j1", orden = 1, indice = 1, nombre = "Edwin VanCleef", encuentro = 167 },
  { id = "j3", orden = 3, indice = 3, nombre = "Rey Escondido", encuentro = 9998 },
}
local real = { Jefes = D.Jefes, Actual = D.MazmorraActual, Nombre = D.Nombre, Listo = D.Listo }
D.Jefes = function(k) if k == KEY then return JEFES end return real.Jefes(k) end
D.MazmorraActual = function() return KEY end
D.Nombre = function(k) if k == KEY then return "Mazmorra de Prueba" end return real.Nombre(k) end
local CM = C_Map
local guardado = {}
for _, k in ipairs({ "GetBestMapForUnit", "GetMapInfo", "GetMapGroupID", "GetMapArtLayers", "GetMapArtLayerTextures", "GetPlayerMapPosition", "GetMapLinksForMap" }) do guardado[k] = CM[k] end
CM.GetBestMapForUnit = function() return 9102 end
CM.GetMapInfo = function(id)
  if id == 9102 then return { mapID = id, name = "Mazmorra de Prueba", mapType = 4, parentMapID = 1413 } end
  return guardado.GetMapInfo and guardado.GetMapInfo(id)
end
CM.GetMapGroupID = function() return nil end
CM.GetMapArtLayers = function(id) if id == 9102 then return { { layerWidth = 1002, layerHeight = 668, tileWidth = 256, tileHeight = 256 } } end return nil end
CM.GetMapArtLayerTextures = function() local t = {} for i = 1, 12 do t[i] = 136000 + i end return t end
CM.GetPlayerMapPosition = function() return nil end
CM.GetMapLinksForMap = function() return {} end
IsInInstance = function() return true, "party" end
C_EncounterJournal = C_EncounterJournal or {}
local EJreal = { On = C_EncounterJournal.GetEncountersOnMap, Ent = C_EncounterJournal.GetDungeonEntrancesForMap }
-- Diario 901 -> encuentro 167 (VanCleef). Diario 9998 -> encuentro 555: un
-- jefe nuevo que Alfa no conoce, cuyo número del DIARIO es el del encuentro de
-- «Rey Escondido» (9998).
local DIARIO = { [901] = { "Edwin VanCleef", 167 }, [9998] = { "Jefe Nuevo", 555 } }
C_EncounterJournal.GetEncountersOnMap = function(m)
  if m ~= 9102 then return {} end
  return { { encounterID = 901, mapX = 0.80, mapY = 0.20 }, { encounterID = 9998, mapX = 0.30, mapY = 0.60 } }
end
C_EncounterJournal.GetDungeonEntrancesForMap = function() return {} end
local ejInfo = rawget(_G, "EJ_GetEncounterInfo")
EJ_GetEncounterInfo = function(id)
  local d = DIARIO[id]
  if not d then return nil end
  return d[1], "", id, 0, "", 0, d[2], 9102
end

PASO("C41: el número del diario no se confunde con el de otro jefe", function()
  Bj.OlvidarPines()
  local pines = Bj.Pines(9102, KEY)
  local van, nuevo
  for _, p in ipairs(pines) do
    if p.diario == 901 then van = p end
    if p.diario == 9998 then nuevo = p end
  end
  REVISA(van and van.jefe == JEFES[1], "VanCleef (diario 901 -> encuentro 167) no quedó con su jefe")
  REVISA(nuevo ~= nil, "no salió el pin del jefe nuevo")
  if nuevo then
    REVISA(nuevo.jefe ~= JEFES[2], "el diario 9998 se tomó por el encuentro 9998 (Rey Escondido)")
    REVISA(nuevo.nombre == "Jefe Nuevo", "el pin del jefe nuevo dice otro nombre: " .. tostring(nuevo.nombre))
  end
end)

PASO("C41: al empezar el encuentro 9998 no se aprende la sala del jefe nuevo", function()
  local sub = rawget(_G, "GetSubZoneText")
  GetSubZoneText = function() return "Sala de Prueba" end
  local d = N.Datos(D.ID)
  if type(d.salas) == "table" then d.salas[9102] = nil end
  FIRE_EVENT("ENCOUNTER_START", 9998, "Rey Escondido", 1, 5)
  local x, y = Bj.LugarSala(9102, "Sala de Prueba")
  REVISA(x == nil, "el encuentro 9998 aprendió la sala en el pin del diario 9998: " .. tostring(x) .. ", " .. tostring(y))
  FIRE_EVENT("ENCOUNTER_START", 167, "Edwin VanCleef", 1, 5)
  x, y = Bj.LugarSala(9102, "Sala de Prueba")
  REVISA(x and math.abs(x - 0.8) < 0.01, "el encuentro 167 no aprendió su sala: " .. tostring(x))
  FIRE_EVENT("ENCOUNTER_END", 167, "Edwin VanCleef", 1, 5, 1)
  if type(d.salas) == "table" then d.salas[9102] = nil end
  GetSubZoneText = sub
end)

---------------------------------------------------------------------------
PASO("U51: «Centrar en mí» igual en los dos mapas", function()
  Md.Abrir()
  TIEMPO(1)
  local v = Md.Ventana()
  local boton
  local function buscar(f)
    for _, c in ipairs({ f:GetChildren() }) do
      if c.Texto and c.Texto.GetText and (c.Texto:GetText() == "Centrar en mí" or c.Texto:GetText() == "Centrar") then boton = c end
      if not boton then buscar(c) end
    end
  end
  if v then buscar(v) end
  REVISA(boton ~= nil, "no hay botón de centrar en el mapa de la mazmorra")
  local AW = NS_OF("Alfa_Mundo")
  if AW and AW.Ventana and AW.Ventana.Abrir then pcall(AW.Ventana.Abrir) end
  TIEMPO(1)
  local F = rawget(_G, "AlfaMundoMapa")
  local mundo = F and F.Centrar
  REVISA(mundo ~= nil, "no hay botón de centrar en el mapa de Alfa")
  if boton and mundo then
    REVISA(boton.Texto:GetText() == "Centrar en mí", "el de la mazmorra dice «" .. tostring(boton.Texto:GetText()) .. "»")
    REVISA(boton.alfaIcono == mundo.alfaIcono, "ícono distinto: " .. tostring(boton.alfaIcono) .. " / " .. tostring(mundo.alfaIcono))
    local a, b = boton.alfaInfo, mundo.alfaInfo
    REVISA(a and b and a[1] == b[1] and a[2] == b[2], "el globo es distinto: " .. tostring(a and a[1]) .. "|" .. tostring(a and a[2])
      .. " / " .. tostring(b and b[1]) .. "|" .. tostring(b and b[2]))
    REVISA(not (boton.Texto.IsTruncated and boton.Texto:IsTruncated()), "«Centrar en mí» se corta")
  end
  if AW and AW.Ventana and AW.Ventana.Cerrar then AW.Ventana.Cerrar() end
  if v then v:Cerrar() end
end)

---------------------------------------------------------------------------
PASO("O56: una ráfaga de QUEST_LOG_UPDATE lee tus misiones una vez", function()
  local listo = D.Listo
  D.Listo = function() return true end
  JEFES[1].npc = 639
  -- (1.5.7, P5: la línea en vivo se calla si no tiene nada que decir: este jefe lleva un consejo)
  JEFES[1].consejos = { { "Interrumpe sus hechizos.", "Interrupt his spells." } }
  Ev.Indexar()
  Ev.Mostrar(KEY, JEFES[1])
  REVISA(Ev.Visible(), "no salió la tarjeta en vivo")
  local leer, veces = Ev.LeerMisiones, 0
  -- (solo las de la tarjeta en vivo: el rastreador de Rutas lee aparte)
  Ev.LeerMisiones = function(...) if debug.traceback():find("EnVivo", 1, true) then veces = veces + 1 end return leer(...) end
  for _ = 1, 30 do FIRE_EVENT("QUEST_LOG_UPDATE") end
  TIEMPO(1)
  Ev.LeerMisiones = leer
  REVISA(veces == 1, "30 QUEST_LOG_UPDATE leyeron las misiones " .. veces .. " veces")
  Ev.Ocultar()
  JEFES[1].npc, JEFES[1].consejos = nil, nil
  D.Listo = listo
end)

-- Se deja el mapa como estaba.
IsInInstance = inst
D.Jefes, D.MazmorraActual, D.Nombre = real.Jefes, real.Actual, real.Nombre
for k, f in pairs(guardado) do CM[k] = f end
C_EncounterJournal.GetEncountersOnMap, C_EncounterJournal.GetDungeonEntrancesForMap = EJreal.On, EJreal.Ent
EJ_GetEncounterInfo = ejInfo

---------------------------------------------------------------------------
PASO("O34: la amenaza solo se pide con player y target", function()
  local Am = Cb.Amenaza
  REVISA(Am ~= nil, "no existe Combate/Amenaza.lua")
  if not Am then return end
  local pedir, veces = Am.Pedir, 0
  Am.Pedir = function(...) veces = veces + 1 return pedir(...) end
  for i = 1, 10 do
    FIRE_EVENT("UNIT_THREAT_LIST_UPDATE", "nameplate" .. i)
    FIRE_EVENT("UNIT_THREAT_SITUATION_UPDATE", "party" .. ((i % 4) + 1))
  end
  local ajenos = veces
  FIRE_EVENT("UNIT_THREAT_LIST_UPDATE", "target")
  FIRE_EVENT("UNIT_THREAT_SITUATION_UPDATE", "player")
  local propios = veces - ajenos
  FIRE_EVENT("UNIT_THREAT_LIST_UPDATE", SECRETO("target"))
  local secretos = veces - ajenos - propios
  Am.Pedir = pedir
  REVISA(ajenos == 0, "las placas y el grupo pidieron repintar la amenaza " .. ajenos .. " veces")
  REVISA(propios == 2, "player y target no pidieron repintar: " .. propios)
  REVISA(secretos == 0, "una unidad secreta pidió repintar")
end)

PASO("O37: veinte placas nuevas, una sola pasada", function()
  local MM = Cb.MarcaMision
  REVISA(MM ~= nil, "no existe Combate/MarcaMision.lua")
  if not MM then return end
  N.Set("combate", "marcaMision", true)
  local placasFalsas = {}
  local CN = C_NamePlate or {}
  C_NamePlate = CN
  local porUnidad, todas = CN.GetNamePlateForUnit, CN.GetNamePlates
  CN.GetNamePlateForUnit = function(u)
    if not placasFalsas[u] then placasFalsas[u] = CreateFrame("Frame", nil, UIParent) end
    return placasFalsas[u]
  end
  CN.GetNamePlates = function() return {} end
  local jefe = UnitIsQuestBoss
  UnitIsQuestBoss = function(u) return type(u) == "string" and u:find("^nameplate") ~= nil end
  local after, nuevo = C_Timer.After, C_Timer.NewTimer
  local relojes = 0
  C_Timer.After = function(...) relojes = relojes + 1 return after(...) end
  C_Timer.NewTimer = function(...) relojes = relojes + 1 return nuevo(...) end
  for i = 1, 20 do FIRE_EVENT("NAME_PLATE_UNIT_ADDED", "nameplate" .. i) end
  C_Timer.After, C_Timer.NewTimer = after, nuevo
  REVISA(MM.Cuantas() == 20, "no se marcaron las 20 placas: " .. MM.Cuantas())
  REVISA(relojes <= 2, "20 placas nuevas armaron " .. relojes .. " temporizadores")
  TIEMPO(1)
  REVISA(MM.Cuantas() == 20, "tras la otra mirada no siguen las 20 marcas: " .. MM.Cuantas())
  for i = 1, 20 do FIRE_EVENT("NAME_PLATE_UNIT_REMOVED", "nameplate" .. i) end
  REVISA(MM.Cuantas() == 0, "al irse las placas quedaron marcas: " .. MM.Cuantas())
  UnitIsQuestBoss = jefe
  CN.GetNamePlateForUnit, CN.GetNamePlates = porUnidad, todas
  for _, p in pairs(placasFalsas) do p:Hide() end
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
