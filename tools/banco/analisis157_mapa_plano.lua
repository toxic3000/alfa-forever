-- banco: BANCO_FIEL=1
-- Análisis 1.5.7 (área «mapa»): lo que cuesta el plano de la mazmorra CUANDO HAY plano.
-- Forever no trae planos (analisis157_mapa_forever.lua), así que esto mide el código que
-- usaría un plano propio de Alfa: abrir, arrastrar, acercar, cambiar de piso y un minuto
-- con tu posición (la flecha cada 0,25 s, la brújula cada 2 s y su giro cada 0,2 s).
-- Las Minas de la Muerte con sus 7 jefes de los datos de Alfa, en un plano simulado de 2 pisos.
-- Solo mide (no falla, no cambia nada de Alfa).
PRUEBA_AREA("analisis 1.5.7 mapa: el plano por dentro")
IsInInstance = function() return true, "party" end
GetInstanceInfo = function() return "Las Minas de la Muerte", "party", 1, "Normal", 5, 0, false, 36, 5 end
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mz = NS_OF("Alfa_Mazmorras")
local D, Md, Bj = Mz.D, Mz.MapaDentro, Mz.Brujula
local AD = rawget(_G, "AlfaDatos")
if AD and AD.Cargar then AD.Cargar() end
local key = D.MazmorraActual()
local jefes = D.Jefes(key) or {}
N.Set(D.ID, "historia", false)
print("== mazmorra", key, #jefes, "jefes")

local CM = C_Map
local mapaJugador, pos, cara = 9101, { 0.12, 0.88 }, 1.0
CM.GetBestMapForUnit = function() return mapaJugador end
local gi = CM.GetMapInfo
CM.GetMapInfo = function(id)
  if id == 9101 then return { mapID = id, name = "Las Minas", mapType = 4, parentMapID = 1436 } end
  if id == 9102 then return { mapID = id, name = "El Barco", mapType = 4, parentMapID = 1436 } end
  return gi(id)
end
CM.GetMapGroupID = function(m) if m == 9101 or m == 9102 then return 77 end return nil end
CM.GetMapGroupMembersInfo = function() return { { mapID = 9101, name = "Las Minas", relativeHeightIndex = 1 }, { mapID = 9102, name = "El Barco", relativeHeightIndex = 2 } } end
CM.GetMapArtLayers = function(id) if id == 9101 or id == 9102 then return { { layerWidth = 1002, layerHeight = 668, tileWidth = 256, tileHeight = 256 } } end return nil end
CM.GetMapArtLayerTextures = function() local t = {} for i = 1, 12 do t[i] = 136000 + i end return t end
CM.GetPlayerMapPosition = function() if pos then return { x = pos[1], y = pos[2], GetXY = function() return pos[1], pos[2] end } end return nil end
CM.GetMapLinksForMap = function(m) if m == 9101 then return { { linkedUiMapID = 9102, name = "Rampa", position = { x = 0.8, y = 0.3 } } } end return {} end
GetPlayerFacing = function() return cara end
GetSubZoneText = function() return "La Mina" end
C_EncounterJournal = C_EncounterJournal or {}
local enPlano = { [9101] = {}, [9102] = {} }
for i, j in ipairs(jefes) do
  local piso = i <= 5 and 9101 or 9102
  table.insert(enPlano[piso], { encounterID = 9000 + i, mapX = 0.1 + 0.8 * (i / #jefes), mapY = 0.85 - 0.7 * (i / #jefes) })
end
C_EncounterJournal.GetEncountersOnMap = function(m) return enPlano[m] or {} end
C_EncounterJournal.GetDungeonEntrancesForMap = function() return {} end
EJ_GetEncounterInfo = function(id)
  local j = jefes[id - 9000]
  if not j then return nil end
  return j.nombre or ("Jefe " .. (id - 9000)), "", id, 0, "", 0, j.encuentro, 9101
end
local function medir(nombre, fn, veces)
  veces = veces or 1
  collectgarbage("collect")
  local kb0, c0 = collectgarbage("count"), os.clock()
  for _ = 1, veces do fn() end
  local ms, kb = (os.clock() - c0) * 1000, collectgarbage("count") - kb0
  print(("== %s: %.2f ms y %.1f KB (cada una de %d: %.3f ms, %.2f KB)"):format(nombre, ms, kb, veces, ms / veces, kb / veces))
end

PASO("abrir el plano", function()
  Bj.OlvidarPines()
  medir("abrir el mapa (primera vez)", function() Md.Abrir() end)
  TIEMPO_CORTO(0.3)
  local pl = Md.Plano()
  local puntos = 0
  for _, t in ipairs(pl.puntos or {}) do if t:IsShown() then puntos = puntos + 1 end end
  print("== pines", #(pl.pines or {}), "puntos del camino", puntos, "piezas", #pl.piezas)
  medir("repintar el mapa (Md.Pintar)", function() Md.Pintar() end, 20)
end)

PASO("arrastrar el plano 60 cuadros", function()
  local pl = Md.Plano()
  pl.zoom = 2 pl:Colocar()
  local cx, cy = 400, 300
  GetCursorPosition = function() return cx, cy end
  pl:GetScript("OnMouseDown")(pl, "LeftButton")
  local upd = pl:GetScript("OnUpdate")
  medir("un cuadro de arrastre (Colocar: piezas, pines, camino, «estás aquí»)", function()
    cx, cy = cx + 3, cy + 2
    if upd then upd(pl, 0.016) end
  end, 60)
  pl:GetScript("OnMouseUp")(pl, "LeftButton")
  medir("  · solo PonerJefes (pines, entrada, camino, aquí)", function() pl:PonerJefes() end, 60)
  medir("  · solo Bj.Pines (con caché del cuadro)", function() Bj.Pines(9101, key) end, 60)
  medir("  · solo Bj.Pines (cuadro nuevo cada vez)", function() Bj.OlvidarPines() Bj.Pines(9101, key) end, 60)
  medir("  · solo Bj.Donde", function() Bj.Donde({ ver = 9101, mapa = 9101 }, pl.pines) end, 60)
  medir("  · solo Bj.Entrada", function() Bj.Entrada(9101) end, 60)
  medir("  · solo PonerFlecha", function() pl:PonerFlecha() end, 60)
  medir("  · Bj.Pintar (la placa)", function() Bj.OlvidarPines() Bj.Pintar() end, 20)
  medir("  · Md.Latido", function() Md.Latido() end, 60)
  medir("una vuelta de la rueda", function() pl:GetScript("OnMouseWheel")(pl, 1) pl:GetScript("OnMouseWheel")(pl, -1) end, 10)
end)

PASO("cambiar de piso", function()
  medir("ver el otro piso (Md.Abrir(piso))", function() Md.Abrir(9102) end)
  medir("volver al tuyo", function() Md.Abrir(9101) end)
end)

PASO("un minuto con el mapa abierto y tu posición", function()
  RELOJ_FIEL()
  Md.Abrir(9101)
  Bj.Pintar()
  print("== tareas: flecha", tostring(N.HayTarea("mazmorras.mapaDentro")), "brújula", tostring(N.HayTarea("mazmorras.brujula")), "giro", tostring(N.HayTarea("mazmorras.brujulaGiro")))
  local n0 = Bj.repintes or 0
  local lat0 = 0
  local L0 = Md.Latido
  Md.Latido = function(...) lat0 = lat0 + 1 return L0(...) end
  collectgarbage("collect")
  local kb0, c0 = collectgarbage("count"), os.clock()
  for i = 1, 240 do
    pos = { 0.12 + i * 0.002, 0.88 - i * 0.002 }
    cara = 1.0 + i * 0.01
    TIEMPO_CORTO(0.25)
  end
  print(("== 60 s caminando con mapa y brújula: %.1f ms, %.0f KB; repintes de la brújula %d, latidos de la flecha %d"):format((os.clock() - c0) * 1000, collectgarbage("count") - kb0, (Bj.repintes or 0) - n0, lat0))
  Md.Ventana():Cerrar()
  N.Set(D.ID, "brujula", false) Bj.Pintar()
  collectgarbage("collect")
  kb0, c0 = collectgarbage("count"), os.clock()
  for i = 1, 240 do
    pos = { 0.12 + i * 0.002, 0.88 - i * 0.002 }
    TIEMPO_CORTO(0.25)
  end
  print(("== 60 s caminando SIN mapa ni brújula (base): %.1f ms, %.0f KB"):format((os.clock() - c0) * 1000, collectgarbage("count") - kb0))
  N.Set(D.ID, "brujula", true) Bj.Pintar()
  collectgarbage("collect")
  kb0, c0 = collectgarbage("count"), os.clock()
  for i = 1, 240 do pos = { 0.12 + i * 0.002, 0.88 - i * 0.002 } cara = 1 + i * 0.01 TIEMPO_CORTO(0.25) end
  print(("== 60 s caminando SOLO brújula: %.1f ms, %.0f KB"):format((os.clock() - c0) * 1000, collectgarbage("count") - kb0))
  N.Set(D.ID, "brujula", false) Bj.Pintar()
  Md.Abrir(9101)
  collectgarbage("collect")
  kb0, c0 = collectgarbage("count"), os.clock()
  for i = 1, 240 do pos = { 0.12 + i * 0.002, 0.88 - i * 0.002 } cara = 1 + i * 0.01 TIEMPO_CORTO(0.25) end
  print(("== 60 s caminando SOLO mapa: %.1f ms, %.0f KB"):format((os.clock() - c0) * 1000, collectgarbage("count") - kb0))
  N.Set(D.ID, "brujula", true) Bj.Pintar()
  collectgarbage("collect")
  kb0, c0 = collectgarbage("count"), os.clock()
  for i = 1, 240 do pos = { 0.12 + i * 0.002, 0.88 - i * 0.002 } cara = 1 + i * 0.01 TIEMPO_CORTO(0.25) end
  print(("== 60 s caminando mapa Y brújula (otra vez, ya con el reloj fiel andando): %.1f ms, %.0f KB"):format((os.clock() - c0) * 1000, collectgarbage("count") - kb0))
end)
print("errores:", #ERRORS)
PRUEBA_FIN()
