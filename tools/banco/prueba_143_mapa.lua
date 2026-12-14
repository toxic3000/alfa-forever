-- Prueba de la 1.4.3: el mapa y la brújula de la mazmorra (Alfa_Mazmorras/Brujula.lua).
--
-- Pedido de Toxic: «cuando abro el mapa en una mazmorra solo sale el mapa
-- completo y no sé dónde estoy. Quiero un mapa y una brújula a la vez, como en
-- Zelda: dónde estás, dónde están los jefes y el camino por el que hay que ir».
-- Se revisa: los jefes del juego en el plano (numerados, el siguiente, los que
-- cayeron, el jefe final), el camino punteado, «estás por aquí» sin posición
-- del juego (por la sala o por el tramo entre jefes), la brújula con el
-- siguiente jefe y su rumbo, la flecha que gira contigo cuando el juego da tu
-- posición, y la tecla del mapa (M) que abre el de Alfa solo dentro.
PRUEBA_AREA("1.4.3 mapa de mazmorra")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local Mz = NS_OF("Alfa_Mazmorras")
local D, Md, Bj = Mz.D, Mz.MapaDentro, Mz.Brujula

SNAPSHOTS = SNAPSHOTS or {}
local function SNAP(nombre, root)
  local entries, l, b, w, h = DUMP(root)
  SNAPSHOTS["143-" .. nombre] = { entries = entries, l = l, b = b, w = w, h = h }
end

-- Una mazmorra de prueba con tres jefes y sus encuentros.
local KEY = "prueba-cueva"
local JEFES = {
  { id = "j1", orden = 1, indice = 1, nombre = "Garra Vieja", encuentro = 101 },
  { id = "j2", orden = 2, indice = 2, nombre = "La Sombra del Pozo", encuentro = 102 },
  { id = "j3", orden = 3, indice = 3, nombre = "Rey de los Huesos", encuentro = 103 },
}
local real = { Jefes = D.Jefes, Actual = D.MazmorraActual, Nombre = D.Nombre }
D.Jefes = function(k) if k == KEY then return JEFES end return real.Jefes(k) end
D.MazmorraActual = function() return KEY end
D.Nombre = function(k) if k == KEY then return "La Cueva de Prueba" end return real.Nombre(k) end

local CM = C_Map
local guardado = {}
for _, k in ipairs({ "GetBestMapForUnit", "GetMapInfo", "GetMapGroupID", "GetMapGroupMembersInfo", "GetMapArtLayers", "GetMapArtLayerTextures", "GetPlayerMapPosition" }) do guardado[k] = CM[k] end
local pos = nil
CM.GetBestMapForUnit = function() return 9101 end
CM.GetMapInfo = function(id) if id == 9101 then return { mapID = id, name = "La Cueva de Prueba", mapType = 4, parentMapID = 1413 } end return guardado.GetMapInfo(id) end
CM.GetMapGroupID = function() return nil end
CM.GetMapArtLayers = function(id) if id == 9101 then return { { layerWidth = 1002, layerHeight = 668, tileWidth = 256, tileHeight = 256 } } end return nil end
CM.GetMapArtLayerTextures = function() local t = {} for i = 1, 12 do t[i] = 136000 + i end return t end
CM.GetPlayerMapPosition = function() if pos then return { x = pos[1], y = pos[2], GetXY = function() return pos[1], pos[2] end } end return nil end
local inst = IsInInstance
IsInInstance = function() return true, "party" end
-- Lo que da el juego: los encuentros en el plano y sus nombres.
C_EncounterJournal = C_EncounterJournal or {}
C_EncounterJournal.GetEncountersOnMap = function(mapa)
  if mapa ~= 9101 then return {} end
  -- 1.4.4 (revisión): como en el juego, el número del diario (901..903) NO es el del
  -- encuentro (101..103, el de ENCOUNTER_START y de los jefes de Alfa): ese va 7.º en EJ_GetEncounterInfo.
  return { { encounterID = 903, mapX = 0.80, mapY = 0.20 }, { encounterID = 901, mapX = 0.20, mapY = 0.80 }, { encounterID = 902, mapX = 0.50, mapY = 0.50 } }
end
-- Los nombres del diario no son idénticos a los de Alfa (el emparejamiento va por número).
EJ_GetEncounterInfo = function(id)
  local n = ({ [901] = "Garra Vieja, la Feroz", [902] = "Sombra del Pozo", [903] = "El Rey de los Huesos" })[id]
  if not n then return nil end
  return n, "", id, 0, "", 0, id - 800, 9101
end
local sala = "La Entrada"
GetSubZoneText = function() return sala end
local cara = nil
GetPlayerFacing = function() return cara end

PASO("modo historia: dentro de la mazmorra, sus jefes con su nombre (1.7.8)", function()
  REVISA(Bj ~= nil and type(Bj.Pines) == "function", "no hay brújula de mazmorra (Brujula.lua)")
  if not Bj then return end
  N.Set(D.ID, "historia", true)
  -- 1.7.8 (mapa): Toxic veía «Jefe 1, Jefe 2…» dentro; el modo historia guarda la sorpresa solo afuera
  -- (afuera: prueba_178_mapa_mazmorra).
  local p = Bj.Pines(9101, KEY)
  REVISA(p[2] and p[2].nombre ~= "Jefe 2" and not p[2].oculto, "dentro, en modo historia el mapa esconde el nombre de un jefe")
  local r = Bj.Leer()
  REVISA(r and r.nombre ~= "Jefe 1", "dentro, en modo historia la brújula esconde el nombre del siguiente jefe")
  N.Set(D.ID, "historia", false)
end)

PASO("los jefes del juego en el plano, en orden", function()
  if not Bj then return end
  local p = Bj.Pines(9101, KEY)
  REVISA(#p == 3, "esperaba 3 jefes en el plano: " .. #p)
  REVISA(p[1] and p[1].nombre == "Garra Vieja" and p[3] and p[3].nombre == "Rey de los Huesos", "los jefes no van en su orden")
  REVISA(p[1] and p[1].siguiente, "el primer jefe no sale como el siguiente")
  REVISA(p[3] and p[3].final and not p[1].final, "el jefe final no va marcado")
end)

PASO("el mapa: pines numerados, camino punteado y sin flecha inventada", function()
  if not Bj then return end
  Md.Abrir()
  TIEMPO(1)
  local pl = Md.Plano()
  local visibles = 0
  for _, m in ipairs(pl.jefes or {}) do if m:IsShown() then visibles = visibles + 1 end end
  REVISA(visibles == 3, "en el mapa no se ven los 3 jefes: " .. visibles)
  local puntos = 0
  for _, t in ipairs(pl.puntos or {}) do if t:IsShown() then puntos = puntos + 1 end end
  REVISA(puntos >= 10, "no se ve el camino punteado entre jefes: " .. puntos)
  REVISA(not pl.Flecha:IsShown(), "sin posición del juego salió la flecha")
  REVISA(pl.jefes[1] and pl.jefes[1].Numero:GetText() == "1", "el primer jefe no lleva su número")
  SNAP("mapa-jefes", Md.Ventana())
end)

PASO("brújula: el siguiente jefe y cuántos van", function()
  if not Bj then return end
  Bj.Pintar()
  local b = Bj.Placa()
  REVISA(b and b:IsShown(), "dentro de la mazmorra no sale la brújula")
  if not b then return end
  REVISA((b.Titulo:GetText() or ""):find("Garra Vieja", 1, true), "la brújula no dice el siguiente jefe: " .. tostring(b.Titulo:GetText()))
  -- (1.7.8: «0 de 3» va junto a los puntos de sus jefes; la sala, sin rumbo, al pasar el ratón)
  REVISA(b.Puntos and (b.Puntos.Cuenta:GetText() or ""):find("0 de 3", 1, true), "la brújula no dice cuántos van")
  local _, ay = Bj.Ayuda()
  REVISA((b.Texto:IsShown() and (b.Texto:GetText() or ""):find("La Entrada", 1, true)) or (ay or ""):find("La Entrada", 1, true), "la brújula no dice la sala")
end)

PASO("sin posición: «vas por aquí» entre el último jefe y el siguiente", function()
  if not Bj then return end
  D.MarcarJefe(KEY, "j1")
  -- (1.7.8: recién vencido, estás junto a ese jefe; aquí se mide ya pasado ese rato: Bj.RECIEN)
  local recien = Bj.RECIEN
  Bj.RECIEN = -1
  Md.Pintar()
  Bj.Pintar()
  TIEMPO(1)
  Bj.RECIEN = recien
  local pl = Md.Plano()
  local p = Bj.Pines(9101, KEY)
  REVISA(p[1].vencido and p[2].siguiente, "tras vencer al primero, el siguiente no es el segundo")
  REVISA(pl.Aqui and pl.Aqui:IsShown(), "sin posición no marca por dónde vas")
  REVISA(pl.donde and pl.donde.fuente == "camino" and math.abs(pl.donde.x - 0.35) < 0.01, "«vas por aquí» no cae entre el primero y el segundo")
  local b = Bj.Placa()
  REVISA(b.Flecha:IsShown(), "la brújula no apunta al siguiente jefe")
  -- Del primero (0.2,0.8) al segundo (0.5,0.5): al noreste.
  REVISA((b.Texto:GetText() or ""):find("noreste", 1, true), "la brújula no dice el rumbo: " .. tostring(b.Texto:GetText()))
  SNAP("brujula-camino", b)
end)

PASO("la sala se aprende al pelear con un jefe", function()
  if not Bj then return end
  sala = "El Pozo"
  FIRE_EVENT("ENCOUNTER_START", 102, "La Sombra del Pozo", 1, 5)
  local x, y = Bj.LugarSala(9101, "El Pozo")
  REVISA(x and math.abs(x - 0.5) < 0.01 and math.abs(y - 0.5) < 0.01, "la sala del jefe no quedó en su lugar")
  Md.Pintar()
  REVISA(Md.Plano().donde and Md.Plano().donde.fuente == "sala", "en una sala conocida no dice «estás por aquí»")
end)

PASO("con tu posición, la flecha gira contigo", function()
  if not Bj then return end
  sala = "La Entrada"
  pos, cara = { 0.2, 0.8 }, 0
  Md.Pintar()
  Bj.Pintar()
  local r = Bj.Leer()
  REVISA(r and r.real, "con posición y rumbo la flecha no es la de verdad")
  -- Al noreste (45° a la derecha del norte): girado contra las agujas = -45°, o 315°.
  REVISA(r and r.flecha and math.abs(((r.flecha % (2 * math.pi)) - 7 * math.pi / 4)) < 0.05, "la flecha no apunta al jefe: " .. tostring(r and r.flecha))
  cara = math.pi / 2 -- viendo al oeste: el jefe queda a tu derecha y atrás
  r = Bj.Leer()
  REVISA(r and math.abs(((r.flecha % (2 * math.pi)) - 5 * math.pi / 4)) < 0.05, "la flecha no gira con tu rumbo")
  REVISA(Md.Plano().Flecha:IsShown(), "con posición no sale tu flecha en el mapa")
  pos, cara = nil, nil
end)

PASO("la tecla del mapa: la de Alfa dentro, la del juego con Alt", function()
  if not Bj then return end
  local puestas = {}
  GetBindingKey = function(cmd) if cmd == "TOGGLEWORLDMAP" then return "M" end return nil end
  SetOverrideBindingClick = function(_, _, tecla, boton) puestas[tecla] = boton end
  SetOverrideBinding = function(_, _, tecla, cmd) puestas[tecla] = cmd end
  ClearOverrideBindings = function() puestas = {} end
  Bj.Teclas()
  REVISA(puestas["M"] == "AlfaMazmorraMapaTecla", "dentro de la mazmorra la M no abre el mapa de Alfa")
  REVISA(puestas["ALT-M"] == "TOGGLEWORLDMAP", "Alt+M no abre el mapa del juego")
  IsInInstance = function() return false end
  Bj.Teclas()
  REVISA(next(puestas) == nil, "fuera de la mazmorra la M sigue tomada")
  Bj.Pintar()
  REVISA(not (Bj.Placa() and Bj.Placa():IsShown()), "fuera de la mazmorra sigue la brújula")
  IsInInstance = function() return true, "party" end
end)

PASO("en combate la brújula no toma clics", function()
  if not Bj then return end
  Bj.Pintar()
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  REVISA(not Bj.Placa():IsMouseEnabled(), "en combate la brújula toma clics")
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  REVISA(Bj.Placa():IsMouseEnabled(), "fuera de combate la brújula no se puede clicar")
end)

PASO("se apaga desde Ajustes", function()
  if not Bj then return end
  N.Set(D.ID, "brujula", false)
  Bj.Pintar()
  REVISA(not Bj.Placa():IsShown(), "con la brújula apagada sigue a la vista")
  N.Set(D.ID, "brujula", true)
end)

PASO("1.4.4: en otro piso no se inventa por dónde vas", function()
  if not Bj then return end
  local d = Bj.Donde({ ver = 9102, mapa = 9101 }, { { x = 0.2, y = 0.2, vencido = true }, { x = 0.6, y = 0.6, siguiente = true } })
  REVISA(d == nil, "en un piso donde no estás sale «vas por aquí»")
end)

PASO("1.4.4: Alt + tu tecla del mapa no pisa lo que ya tengas ahí", function()
  if not Bj then return end
  local puestas = {}
  GetBindingKey = function(cmd) if cmd == "TOGGLEWORLDMAP" then return "M" end return nil end
  GetBindingAction = function(tecla) if tecla == "ALT-M" then return "MACRO MiMacro" end return "" end
  SetOverrideBindingClick = function(_, _, tecla, boton) puestas[tecla] = boton end
  SetOverrideBinding = function(_, _, tecla, cmd) puestas[tecla] = cmd end
  ClearOverrideBindings = function() puestas = {} end
  IsInInstance = function() return true, "party" end
  Bj.Teclas()
  REVISA(puestas["M"] == "AlfaMazmorraMapaTecla", "la M no abre el mapa de Alfa")
  REVISA(puestas["ALT-M"] == nil, "Alt+M pisó la macro del jugador")
  GetBindingAction = nil
end)

PASO("el ratón sigue siendo del jugador", function()
  if Md.Ventana() then Md.Ventana():Cerrar() end
  IsInInstance = function() return false end
  if Bj then Bj.Pintar() end
  TIEMPO(5)
  RATON_LIMPIO("al final")
end)

IsInInstance = inst
D.Jefes, D.MazmorraActual, D.Nombre = real.Jefes, real.Actual, real.Nombre
for k, f in pairs(guardado) do CM[k] = f end
PRUEBA_FIN()
