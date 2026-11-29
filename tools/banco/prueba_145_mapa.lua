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
local D, Md, Bj, Sm, Aj = Mz.D, Mz.MapaDentro, Mz.Brujula, Mz.SalasManada, Mz.AntesDelJefe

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

PASO("7: la entrada se aprende al entrar (tu primera posición)", function()
  N.Datos(D.ID).entradas = nil
  pos = { 0.1, 0.9 }
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  TIEMPO(3)
  local x, y, de = Bj.Entrada(9101)
  REVISA(x and math.abs(x - 0.1) < 0.01 and math.abs(y - 0.9) < 0.01 and de == "tu", "la entrada no quedó donde entraste: " .. tostring(x) .. "," .. tostring(y) .. " " .. tostring(de))
  -- Una recarga dentro NO es la entrada.
  pos = { 0.5, 0.5 }
  N.Datos(D.ID).entradas = nil
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, true)
  TIEMPO(3)
  REVISA(Bj.Entrada(9101) == nil, "una recarga dentro de la mazmorra se tomó como la entrada")
  pos = nil
end)

PASO("7: sin tu posición, la sala en la que apareces; y luego tu primer paso", function()
  N.Datos(D.ID).entradas = nil
  sala = "La Puerta Vieja"
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  TIEMPO(3)
  REVISA(Bj.Entrada(9101) == nil, "sin saber dónde queda la sala, se inventó la entrada")
  Bj.AprenderSala(9101, "La Puerta Vieja", 0.12, 0.88)
  local x, _, de = Bj.Entrada(9101)
  REVISA(x and math.abs(x - 0.12) < 0.01 and de == "sala", "la entrada no usa el lugar de su sala")
  pos = { 0.11, 0.91 }
  TIEMPO(4)
  x, _, de = Bj.Entrada(9101)
  REVISA(x and math.abs(x - 0.11) < 0.01 and de == "tu", "tu primer paso con posición no quedó como la entrada: " .. tostring(de))
  pos = nil
end)

PASO("7: la entrada en el plano y el camino empieza en ella", function()
  sala = "Un Pasillo Oscuro" -- (en una sala conocida, la sala manda: es más precisa)
  repintar()
  local pl = Md.Plano()
  REVISA(pl.Entrada and pl.Entrada:IsShown(), "la entrada no sale marcada en el mapa")
  REVISA(pl.Entrada and pl.Entrada.Texto:GetText() == "Entrada", "la marca no dice «Entrada»")
  local puntos = 0
  for _, t in ipairs(pl.puntos or {}) do if t:IsShown() then puntos = puntos + 1 end end
  REVISA(puntos >= 14, "el camino punteado no sale de la entrada: " .. puntos)
  local r = Bj.Leer()
  REVISA(r and (r.texto or ""):find("Desde la entrada", 1, true), "sin jefes vencidos la brújula no parte de la entrada: " .. tostring(r and r.texto))
  SNAP("mapa-entrada", Md.Ventana())
end)

PASO("7: si el juego da la entrada, esa manda", function()
  C_EncounterJournal.GetDungeonEntrancesForMap = function(m) if m == 9101 then return { { position = { x = 0.3, y = 0.3 } } } end return {} end
  local x, _, de = Bj.Entrada(9101)
  REVISA(x == 0.3 and de == "juego", "no se usó la entrada que da el juego")
  C_EncounterJournal.GetDungeonEntrancesForMap = function() return {} end
end)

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
  -- El paso marcado por el juego: la flecha apunta a él (desde la entrada, 0.11/0.91).
  CM.GetMapLinksForMap = function(m) if m == 9101 then return { { linkedUiMapID = 9102, name = "Escalera", position = { x = 0.6, y = 0.2 } } } end return {} end
  r = Bj.Leer()
  REVISA(r and r.flecha and (r.texto or ""):find("el paso queda", 1, true), "con el paso marcado la brújula no apunta a él: " .. tostring(r and r.texto))
  CM.GetMapLinksForMap = function() return {} end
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

PASO("3: si el juego no trae a los jefes del plano, se anota y se dice", function()
  local antes = enPlano[9101]
  enPlano[9101] = {}
  Bj.OlvidarRevision()
  repintar()
  REVISA(errores("GetEncountersOnMap no trae jefes en " .. KEY), "no se anotó en /alfa errores que el juego no trae los jefes")
  REVISA(Bj.SinJefesDelJuego(9101), "Alfa no sabe que el juego no trae los jefes")
  local r = Bj.Leer()
  REVISA(r and (r.texto or ""):find("Alfa los aprende", 1, true), "la brújula no dice que Alfa los aprende al pelear: " .. tostring(r and r.texto))
  -- Una sola vez por mapa.
  local e = errores("GetEncountersOnMap no trae jefes")
  local n = e and e.n
  repintar()
  REVISA(errores("GetEncountersOnMap no trae jefes").n == n, "se anota en cada repintado")
  enPlano[9101] = antes
  Bj.OlvidarRevision()
  repintar()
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

PASO("2-4, 7, 9, 10: todo está en /alfa confirmar", function()
  local ids = {}
  for _, p in ipairs(N.PuntosConfirmar()) do ids[p.id] = true end
  for _, id in ipairs({ "mazmorras.jefesPlano", "mazmorras.teclaM", "mazmorras.entrada", "mazmorras.pisos", "mazmorras.salasManada", "curacion.selectorColor" }) do
    REVISA(ids[id], "falta en /alfa confirmar: " .. id)
  end
end)

PASO("10: salas de la manada, apagado de fábrica", function()
  REVISA(Sm ~= nil, "no hay SalasManada.lua")
  if not Sm then return end
  REVISA(not Sm.Activo(), "compartir las salas viene prendido de fábrica")
  local ok = Sm.AlMensaje("lobo-reino", "Lobo", { GetLocale(), "9101", "500", "250", "La Cripta" }, "GUILD")
  REVISA(not ok and Bj.LugarSala(9101, "La Cripta") == nil, "apagado, igual guardó la sala de otro")
  REVISA(not Sm.AlAprender(9101, "El Pozo", 0.5, 0.5), "apagado, igual guarda lo tuyo para enviarlo")
end)

PASO("10: lo que llega se valida antes de guardarse", function()
  if not Sm then return end
  N.Set(D.ID, "salasManada", true)
  local L = GetLocale()
  REVISA(not Sm.AlMensaje("a-r", "A", { L, "9101", "500", "250", "La Cripta" }, "WHISPER"), "aceptó una sala por susurro")
  REVISA(not Sm.AlMensaje("a-r", "A", { "deDE", "9101", "500", "250", "Die Krypta" }, "GUILD"), "aceptó una sala de otro idioma")
  REVISA(not Sm.AlMensaje("a-r", "A", { L, "4242", "500", "250", "La Cripta" }, "GUILD"), "aceptó una sala de un mapa que no es mazmorra")
  REVISA(not Sm.AlMensaje("a-r", "A", { L, "9101", "1001", "250", "La Cripta" }, "GUILD"), "aceptó una posición fuera del plano")
  REVISA(not Sm.AlMensaje("a-r", "A", { L, "9101", "0x10", "250", "La Cripta" }, "GUILD"), "aceptó un número raro")
  REVISA(not Sm.AlMensaje("a-r", "A", { L, "9101", "500", "250", "|cffff0000Roja" }, "GUILD"), "aceptó una sala con códigos de color")
  REVISA(not Sm.AlMensaje("a-r", "A", { L, "9101", "500", "250", string.rep("x", 60) }, "GUILD"), "aceptó un nombre de sala larguísimo")
  REVISA(Sm.AlMensaje("a-r", "A", { L, "9101", "500", "250", "La Cripta" }, "GUILD"), "no aceptó una sala buena")
  local x, y, de = Bj.LugarSala(9101, "La Cripta")
  REVISA(x == 0.5 and y == 0.25 and de == "manada", "la sala de la manada no quedó en su lugar")
  -- Un lobo cuenta una vez; otro lejos no la mueve; dos lejos sí.
  REVISA(not Sm.AlMensaje("a-r", "A", { L, "9101", "900", "900", "La Cripta" }, "GUILD"), "el mismo lobo cuenta dos veces")
  Sm.AlMensaje("b-r", "B", { L, "9101", "520", "260", "La Cripta" }, "GUILD")
  Sm.AlMensaje("c-r", "C", { L, "9101", "100", "100", "La Cripta" }, "GUILD")
  x = Bj.LugarSala(9101, "La Cripta")
  REVISA(x == 0.5, "un lobo que dice otro lugar movió una sala en la que coinciden dos")
  -- La tuya siempre gana.
  Bj.AprenderSala(9101, "La Cripta", 0.7, 0.7)
  x, _, de = Bj.LugarSala(9101, "La Cripta")
  REVISA(x == 0.7 and de == "tuya", "la sala de la manada le ganó a la tuya")
  REVISA(not Sm.AlMensaje("d-r", "D", { L, "9101", "100", "100", "La Cripta" }, "GUILD"), "se guardó la sala de otro sobre una que ya conoces")
end)

PASO("10: «estás por aquí» desde la primera visita, y lo tuyo sale al dejar la mazmorra", function()
  if not Sm then return end
  local L = GetLocale()
  Sm.AlMensaje("e-r", "E", { L, "9101", "300", "600", "La Galería" }, "GUILD")
  sala = "La Galería"
  Md.Abrir()
  repintar()
  local pl = Md.Plano()
  REVISA(pl.donde and pl.donde.fuente == "sala" and pl.donde.manada, "con la sala de la manada no dice «estás por aquí»")
  REVISA(pl.Aqui and pl.Aqui.Texto:GetText() == "Estás por aquí (según la manada)", "no dice que lo sabe por la manada")
  -- Lo tuyo: se guarda y sale por la hermandad al salir (nunca dentro).
  Sm.Olvidar()
  local enviados = {}
  local Red = AlfaManada and AlfaManada.Red
  local antes = Red and Red.EnviarHermandad
  if Red then Red.EnviarHermandad = function(clave, tipo, texto) enviados[#enviados + 1] = { clave, tipo, texto } return true end end
  Bj.AprenderSala(9101, "El Puente", 0.25, 0.75)
  REVISA(Sm.Pendientes() == 1, "lo que aprendes no queda para la manada")
  REVISA(Sm.Enviar() == 0 and #enviados == 0, "salió algo dentro de la mazmorra")
  IsInInstance = function() return false end
  REVISA(Sm.Enviar() == 1, "al salir no se envió lo aprendido")
  REVISA(enviados[1] and enviados[1][2] == "s" and enviados[1][3] == L .. "|9101|250|750|El Puente", "el mensaje no es el esperado: " .. tostring(enviados[1] and enviados[1][3]))
  IsInInstance = function() return true, "party" end
  if Red then Red.EnviarHermandad = antes end
  N.Set(D.ID, "salasManada", false)
  sala = "El Vestíbulo"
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
