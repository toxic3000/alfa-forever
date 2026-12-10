-- Prueba de la 1.4.5: el mapa y la brújula de la mazmorra, más Zelda (plan 1.4.4: 2, 3, 4, 6-10).
--
-- Lo que pidió Toxic (docs/PLAN-1.4.4.md): confirmar en el juego lo que el
-- banco no ve (el selector de color de Curación, los jefes del plano, la M al
-- salir) con diagnósticos que lo anoten en /alfa errores; el consejo de cada
-- jefe al pasar el ratón por su pin; la entrada marcada; la brújula con su
-- propio aro N/S/E/O y la flecha más grande; «sube» / «baja» con un botón
-- para ver ese piso; y las salas aprendidas compartidas con la hermandad
-- (apagado de fábrica, todo validado).
PRUEBA_AREA("1.4.5 mapa de mazmorra")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local Mz = NS_OF("Alfa_Mazmorras")
local D, Md, Bj, Aj = Mz.D, Mz.MapaDentro, Mz.Brujula, Mz.AntesDelJefe

SNAPSHOTS = SNAPSHOTS or {}
local function SNAP(nombre, root)
  local entries, l, b, w, h = DUMP(root)
  SNAPSHOTS["145-" .. nombre] = { entries = entries, l = l, b = b, w = w, h = h }
end

local function errores(trozo)
  for _, e in ipairs(N.Errores() or {}) do
    if type(e.msg) == "string" and e.msg:find(trozo, 1, true) then return e end
  end
  return nil
end

-- Una mazmorra de prueba con tres jefes, sus encuentros y consejos.
local KEY = "prueba-cueva"
local JEFES = {
  { id = "j1", orden = 1, indice = 1, nombre = "Garra Vieja", encuentro = 101, npc = 5001, consejos = {
    { "Golpea a todos los que tiene enfrente: ataca desde su espalda.", "He hits everyone in front of him: attack from behind." },
    { "Ponlo de espaldas al grupo para que su golpe solo te dé a ti.", "Turn him away from the group.", rol = "tanque" },
  } },
  { id = "j2", orden = 2, indice = 2, nombre = "La Sombra del Pozo", encuentro = 102 },
  { id = "j3", orden = 3, indice = 3, nombre = "Rey de los Huesos", encuentro = 103 },
}
local real = { Jefes = D.Jefes, Actual = D.MazmorraActual, Nombre = D.Nombre }
D.Jefes = function(k) if k == KEY then return JEFES end return real.Jefes(k) end
D.MazmorraActual = function() return KEY end
D.Nombre = function(k) if k == KEY then return "La Cueva de Prueba" end return real.Nombre(k) end

local CM = C_Map
local guardado = {}
for _, k in ipairs({ "GetBestMapForUnit", "GetMapInfo", "GetMapGroupID", "GetMapGroupMembersInfo", "GetMapArtLayers", "GetMapArtLayerTextures", "GetPlayerMapPosition", "GetMapLinksForMap" }) do guardado[k] = CM[k] end
local pos = nil
local mapaJugador = 9101
CM.GetBestMapForUnit = function() return mapaJugador end
CM.GetMapInfo = function(id)
  if id == 9101 then return { mapID = id, name = "La Cueva de Prueba", mapType = 4, parentMapID = 1413 } end
  if id == 9102 then return { mapID = id, name = "La Torre", mapType = 4, parentMapID = 1413 } end
  return guardado.GetMapInfo and guardado.GetMapInfo(id)
end
CM.GetMapGroupID = function() return nil end
CM.GetMapArtLayers = function(id) if id == 9101 or id == 9102 then return { { layerWidth = 1002, layerHeight = 668, tileWidth = 256, tileHeight = 256 } } end return nil end
CM.GetMapArtLayerTextures = function() local t = {} for i = 1, 12 do t[i] = 136000 + i end return t end
CM.GetPlayerMapPosition = function() if pos then return { x = pos[1], y = pos[2], GetXY = function() return pos[1], pos[2] end } end return nil end
CM.GetMapLinksForMap = function() return {} end
local inst = IsInInstance
IsInInstance = function() return true, "party" end
C_EncounterJournal = C_EncounterJournal or {}
local EJreal = { On = C_EncounterJournal.GetEncountersOnMap, Ent = C_EncounterJournal.GetDungeonEntrancesForMap }
local enPlano = {
  [9101] = { { encounterID = 903, mapX = 0.80, mapY = 0.20 }, { encounterID = 901, mapX = 0.20, mapY = 0.80 }, { encounterID = 902, mapX = 0.50, mapY = 0.50 } },
}
C_EncounterJournal.GetEncountersOnMap = function(mapa) return enPlano[mapa] or {} end
C_EncounterJournal.GetDungeonEntrancesForMap = function() return {} end
EJ_GetEncounterInfo = function(id)
  local n = ({ [901] = "Garra Vieja, la Feroz", [902] = "Sombra del Pozo", [903] = "El Rey de los Huesos" })[id]
  if not n then return nil end
  return n, "", id, 0, "", 0, id - 800, 9101
end
local sala = "El Vestíbulo"
GetSubZoneText = function() return sala end
local cara = nil
GetPlayerFacing = function() return cara end
local function repintar() Bj.OlvidarPines() Md.Pintar() Bj.Pintar() end
N.Set(D.ID, "historia", false) -- (en modo historia el pin dice «Jefe 1»: eso ya lo prueba la 1.4.3)

---------------------------------------------------------------------------
PASO("6: el consejo de un jefe para tu papel (AlfaMazmorras.ConsejoJefe)", function()
  REVISA(type(AlfaMazmorras.ConsejoJefe) == "function", "no existe AlfaMazmorras.ConsejoJefe")
  if type(AlfaMazmorras.ConsejoJefe) ~= "function" then return end
  local c, p = AlfaMazmorras.ConsejoJefe(KEY, "j1", "tanque")
  REVISA(c and c:find("de espaldas al grupo", 1, true) and p == "tanque", "al tanque no le da su consejo: " .. tostring(c))
  c, p = AlfaMazmorras.ConsejoJefe(KEY, "Garra Vieja", "cura")
  REVISA(c and c:find("desde su espalda", 1, true) and p == nil, "sin consejo de su papel no da el de todos: " .. tostring(c))
  REVISA(AlfaMazmorras.ConsejoJefe(KEY, 101, "dano") ~= nil, "por su encuentro no encuentra al jefe")
  REVISA(AlfaMazmorras.ConsejoJefe(KEY, "j2", "dano") == nil, "inventa un consejo para un jefe sin consejos")
end)

PASO("6: al pasar el ratón por un jefe del mapa, su consejo", function()
  Md.Abrir()
  TIEMPO(1)
  local pl = Md.Plano()
  local m = pl.jefes and pl.jefes[1]
  REVISA(m and m:IsShown(), "no se ve el primer jefe en el mapa")
  if not m then return end
  REVISA(m:IsMouseEnabled(), "el pin del jefe no toma el ratón (no puede dar su consejo)")
  N.Set(D.ID, "enVivoRol", "tanque")
  local t, x = Md.InfoPin(pl, m.pin)
  REVISA(t == "Garra Vieja", "el globo del pin no dice su nombre: " .. tostring(t))
  REVISA(x and x:find("de espaldas al grupo", 1, true), "el globo del pin no trae el consejo de tu papel: " .. tostring(x))
  REVISA(x and x:find("Es el siguiente", 1, true), "el globo no dice que es el siguiente")
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  REVISA(not m:IsMouseEnabled(), "en combate el pin del jefe toma el ratón")
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  REVISA(m:IsMouseEnabled(), "al salir de combate el pin no vuelve a dar su consejo")
  N.Set(D.ID, "enVivoRol", "auto")
end)

PASO("8: la brújula con su aro N/S/E/O y la flecha más grande", function()
  Bj.Pintar()
  local b = Bj.Placa()
  REVISA(b and b:IsShown(), "dentro de la mazmorra no sale la brújula")
  if not b then return end
  REVISA(b.Aro and b.Aro:GetTexture() and tostring(b.Aro:GetTexture()):find("brujula%-aro"), "la brújula no usa su aro propio: " .. tostring(b.Aro and b.Aro:GetTexture()))
  REVISA(b.Letras and #b.Letras == 4, "faltan las letras N/O/S/E")
  if not (b.Letras and b.Letras[1]) then return end
  REVISA(b.Letras[1]:GetText() == "N" and b.Letras[2]:GetText() == "O" and b.Letras[3]:GetText() == "S" and b.Letras[4]:GetText() == "E", "las letras no son N/O/S/E")
  local _, _, _, x, y = b.Letras[1]:GetPoint(1)
  REVISA(y and y > 10 and math.abs(x or 99) < 2, "la N no está arriba: " .. tostring(x) .. "," .. tostring(y))
  local w = b.Flecha:GetWidth()
  REVISA(w and w >= 30, "la flecha no es más grande: " .. tostring(w))
  local _, ayuda = Bj.Ayuda()
  REVISA(ayuda and ayuda:find("desde su espalda", 1, true) or (ayuda or ""):find("espaldas", 1, true), "la ayuda de la brújula no trae el consejo del siguiente jefe")
  SNAP("brujula-aro", b)
end)

PASO("8: con tu rumbo, la rosa gira contigo", function()
  pos, cara = { 0.5, 0.95 }, math.pi / 2 -- viendo al oeste: el norte queda a tu derecha
  Bj.Pintar()
  local b = Bj.Placa()
  local _, _, _, x, y = b.Letras[1]:GetPoint(1)
  REVISA(x and x > 10 and math.abs(y or 99) < 2, "viendo al oeste, la N no quedó a la derecha: " .. tostring(x) .. "," .. tostring(y))
  pos, cara = nil, nil
  Bj.Pintar()
  _, _, _, x, y = b.Letras[1]:GetPoint(1)
  REVISA(y and y > 10, "sin tu rumbo la N no vuelve arriba")
end)

-- 1.7.0 (M10): los pasos 3 (el juego no trae jefes), 7 (la entrada por el mapa del juego) y 10 (salas de
-- la hermandad) se quitaron con su código: en Forever no hay ni un plano de mazmorra del juego, así que
-- nunca corrían. La entrada y «sube o baja» en el plano de Alfa: prueba_157_plano.lua; la sala de cada
-- jefe, aprendida en el plano de Alfa: prueba_170_plano_forever.lua.

PASO("9: sube o baja, la flecha al paso y «Ver ese piso»", function()
  CM.GetMapGroupID = function(m) if m == 9101 or m == 9102 then return 77 end return nil end
  CM.GetMapGroupMembersInfo = function() return { { mapID = 9101, name = "La Cueva", relativeHeightIndex = 1 }, { mapID = 9102, name = "La Torre", relativeHeightIndex = 2 } } end
  -- El primer jefe vive arriba.
  enPlano[9101] = { { encounterID = 902, mapX = 0.5, mapY = 0.5 }, { encounterID = 903, mapX = 0.8, mapY = 0.2 } }
  enPlano[9102] = { { encounterID = 901, mapX = 0.4, mapY = 0.4 } }
  repintar()
  local r = Bj.Leer()
  REVISA(r and r.piso == "sube" and (r.texto or ""):find("Sube", 1, true), "no dice «Sube» con el jefe un piso arriba: " .. tostring(r and r.texto))
  REVISA(r and r.pisoMapa == 9102, "no sabe en qué piso está el jefe")
  local b = Bj.Placa()
  REVISA(b.VerPiso and b.VerPiso:IsShown(), "no sale «Ver ese piso»")
  local nl = 0
  for _, t in ipairs({ b.Titulo, b.Texto }) do if t.IsTruncated and t:IsTruncated() then nl = nl + 1 end end
  REVISA(nl == 0, "un texto de la brújula se corta")
  REVISA(b.VerPiso:GetBottom() >= b:GetBottom() - 0.5, "«Ver ese piso» se sale de la placa")
  SNAP("brujula-sube", b)
  if Md.Ventana() then Md.Ventana():Cerrar() end
  b.VerPiso:Click()
  TIEMPO(1)
  local s = Md.Plano() and Md.Plano().mapaArte
  REVISA(Md.Visible() and s == 9102, "«Ver ese piso» no abre el mapa en el piso del jefe: " .. tostring(s))
  -- Al revés: el jefe abajo.
  CM.GetMapGroupMembersInfo = function() return { { mapID = 9101, name = "La Cueva", relativeHeightIndex = 2 }, { mapID = 9102, name = "El Sótano", relativeHeightIndex = 1 } } end
  r = Bj.Leer()
  REVISA(r and r.piso == "baja" and (r.texto or ""):find("Baja", 1, true), "no dice «Baja» con el jefe un piso abajo: " .. tostring(r and r.texto))
  CM.GetMapGroupID = function() return nil end
  enPlano[9101] = { { encounterID = 903, mapX = 0.80, mapY = 0.20 }, { encounterID = 901, mapX = 0.20, mapY = 0.80 }, { encounterID = 902, mapX = 0.50, mapY = 0.50 } }
  enPlano[9102] = nil
  repintar()
  REVISA(not Bj.Placa().VerPiso:IsShown(), "en el mismo piso sigue «Ver ese piso»")
end)

PASO("4: fuera de la mazmorra la M se devuelve sola si quedó tomada", function()
  local puestas, limpio = {}, 0
  GetBindingKey = function(cmd) if cmd == "TOGGLEWORLDMAP" then return "M" end return nil end
  SetOverrideBindingClick = function(_, _, tecla, boton) puestas[tecla] = boton end
  SetOverrideBinding = function(_, _, tecla, cmd) puestas[tecla] = cmd end
  ClearOverrideBindings = function() puestas = {} limpio = limpio + 1 end
  GetBindingAction = function(tecla, override)
    if override and puestas[tecla] == "AlfaMazmorraMapaTecla" then return "CLICK AlfaMazmorraMapaTecla:LeftButton" end
    return ""
  end
  Bj.Teclas()
  REVISA(puestas["M"] == "AlfaMazmorraMapaTecla", "dentro la M no abre el mapa de Alfa")
  -- Algo se quedó: la M sigue tomada aunque Alfa crea que no.
  IsInInstance = function() return false end
  Bj.Teclas()
  puestas["M"] = "AlfaMazmorraMapaTecla"
  local devuelta = Bj.RevisarTecla()
  REVISA(devuelta == true and puestas["M"] == nil, "fuera de la mazmorra la M seguía tomada y no se devolvió")
  REVISA(errores("seguía abriendo el mapa de Alfa"), "no se anotó en /alfa errores que la M seguía tomada")
  REVISA(Bj.RevisarTecla() == false, "con la M libre dice que estaba tomada")
  IsInInstance = function() return true, "party" end
end)

PASO("4: si cambias tu tecla del mapa dentro, Alfa se va a la nueva", function()
  local puestas = {}
  local tecla = "M"
  GetBindingKey = function(cmd) if cmd == "TOGGLEWORLDMAP" then return tecla end return nil end
  SetOverrideBindingClick = function(_, _, t, boton) puestas[t] = boton end
  SetOverrideBinding = function(_, _, t, cmd) puestas[t] = cmd end
  ClearOverrideBindings = function() puestas = {} end
  Bj.Teclas()
  REVISA(puestas["M"] == "AlfaMazmorraMapaTecla", "la M no abre el mapa de Alfa")
  tecla = "N"
  FIRE_EVENT("UPDATE_BINDINGS")
  TIEMPO(2)
  REVISA(puestas["N"] == "AlfaMazmorraMapaTecla" and puestas["M"] == nil, "al mover tu tecla del mapa, Alfa siguió en la vieja")
  -- Sin cambio de tecla, UPDATE_BINDINGS no hace nada (no hay vueltas sin fin).
  local llamadas = 0
  SetOverrideBindingClick = function(_, _, t, boton) puestas[t] = boton llamadas = llamadas + 1 end
  FIRE_EVENT("UPDATE_BINDINGS")
  TIEMPO(2)
  REVISA(llamadas == 0, "UPDATE_BINDINGS sin cambio volvió a poner las teclas")
  GetBindingAction = nil
end)

PASO("2: el selector de color de Curación sin ShowUIPanel", function()
  local Cu = NS_OF("Alfa_Curacion")
  REVISA(Cu and type(Cu.ElegirColor) == "function", "no está Curación")
  if not (Cu and Cu.ElegirColor) then return end
  local abiertos, porSetup = 0, 0
  ShowUIPanel = function(f) abiertos = abiertos + 1 end
  local CP = CreateFrame("Frame", "ColorPickerFrame", UIParent)
  CP.GetColorRGB = function() return 0.1, 0.2, 0.3 end
  CP.SetupColorPickerAndShow = function(self, info) porSetup = porSetup + 1 ShowUIPanel(self) end
  N.Datos(Cu.ID).selectorSinPanel = nil
  Cu.ElegirColor()
  REVISA(porSetup == 1, "no se abrió el selector del juego")
  REVISA(errores("abrió el selector con ShowUIPanel"), "no se anotó en /alfa errores que el selector usó ShowUIPanel")
  REVISA(Cu.SelectorSinPanel(), "Alfa no recuerda abrirlo sin ShowUIPanel")
  CP:Hide()
  Cu.ElegirColor()
  REVISA(porSetup == 1 and CP:IsShown(), "la segunda vez no lo abrió a la antigua (solo :Show())")
  CP:Hide()
  -- Un selector que no usa ShowUIPanel no deja nada anotado.
  N.Datos(Cu.ID).selectorSinPanel = nil
  CP.SetupColorPickerAndShow = function(self) porSetup = porSetup + 1 self:Show() end
  local e = errores("abrió el selector con ShowUIPanel")
  local n = e and e.n
  Cu.ElegirColor()
  REVISA(not Cu.SelectorSinPanel() and errores("abrió el selector con ShowUIPanel").n == n, "sin ShowUIPanel igual se anotó")
  CP:Hide()
end)

PASO("2, 4, 7, 9: todo está en /alfa confirmar", function()
  local ids = {}
  for _, p in ipairs(N.PuntosConfirmar()) do ids[p.id] = true end
  for _, id in ipairs({ "mazmorras.jefesPlano", "mazmorras.teclaM", "mazmorras.entrada", "mazmorras.pisos", "curacion.selectorColor" }) do
    REVISA(ids[id], "falta en /alfa confirmar: " .. id)
  end
end)

PASO("el ratón sigue siendo del jugador", function()
  if Md.Ventana() then Md.Ventana():Cerrar() end
  IsInInstance = function() return false end
  Bj.Pintar()
  TIEMPO(5)
  RATON_LIMPIO("al final")
end)

IsInInstance = inst
D.Jefes, D.MazmorraActual, D.Nombre = real.Jefes, real.Actual, real.Nombre
for k, f in pairs(guardado) do CM[k] = f end
C_EncounterJournal.GetEncountersOnMap, C_EncounterJournal.GetDungeonEntrancesForMap = EJreal.On, EJreal.Ent
PRUEBA_FIN()
