-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.8 (mapa, segunda vuelta): el plano real de la mazmorra y las caras de los jefes.
-- Toxic, en el Salón de Señores Feudales, sobre la ventana de la M (un esquema de jefes en orden por un
-- camino que serpentea, sin paredes) y la tarjeta del siguiente jefe:
--   «lo rojo todo mal»; «no se ve bien lo de rojo y lo de amarillo, mejóralo con los íconos de los
--    jefes tal vez o algo así»; «lo de rojo esperaría ver el mapa de la mazmorra, poder tener más margen
--    de maniobra en el mapa de la mazmorra adicional al mapa de la esquina».
-- WoW Forever trae las piezas del minimapa de sus mazmorras (las que pinta el minimapa de la esquina):
--   a) la M en el Salón abre su plano real: las piezas del juego (su número de archivo, en su lugar y
--      recortadas al recuadro) con la máscara que tapa el gris; nada del esquema
--   b) un jefe cuyo lugar Alfa aprendió sale en su lugar de verdad; los demás no se inventan
--   c) se acerca hasta el tope y se arrastra; «Ver todo» lo vuelve a centrar
--   d) la tira de jefes de abajo: la cara del jefe que Alfa conoce (su PNJ), con el número en la esquina;
--      sin PNJ, su número; en modo historia, nada que adelante quién es
--   e) la tarjeta: la cara del siguiente jefe en la medalla, con su número en la esquina
-- Fotos: shot-178-plano-real*.png.
PRUEBA_AREA("1.7.8 plano real de la mazmorra")
local adentro, instancia, nombreInst = false, 3065, "El Salón de Señores Feudales"
IsInInstance = function() if adentro then return true, "party" end return false, "none" end
GetInstanceInfo = function()
  if adentro then return nombreInst, "party", 1, "Normal", 5, 0, false, instancia, 5 end
  return "Reinos del Este", "none", 0, "", 0, 0, false, 0, 0
end
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mz = NS_OF("Alfa_Mazmorras")
local D, Md, Bj, Pz = Mz.D, Mz.MapaDentro, Mz.Brujula, Mz.Pz
local AD = rawget(_G, "AlfaDatos")
if AD and AD.Cargar then AD.Cargar() end

SNAPSHOTS = SNAPSHOTS or {}
local function SNAP(nombre, root)
  if not root then return end
  local entries, l, b, w, h = DUMP(root)
  SNAPSHOTS["178-" .. nombre] = { entries = entries, l = l, b = b, w = w, h = h }
end

-- Lo que da Forever: ningún mapa de instancia ni diario, ni tu posición dentro.
local CM = C_Map
local real = {}
for _, k in ipairs({ "GetBestMapForUnit", "GetPlayerMapPosition", "GetMapGroupID", "GetMapGroupMembersInfo" }) do real[k] = CM[k] end
CM.GetBestMapForUnit = function(u) if adentro then return nil end return real.GetBestMapForUnit(u) end
CM.GetPlayerMapPosition = function(m, u) if adentro then return nil end return real.GetPlayerMapPosition(m, u) end
CM.GetMapGroupID = function() return nil end
CM.GetMapGroupMembersInfo = function() return nil end
C_EncounterJournal = C_EncounterJournal or {}
C_EncounterJournal.GetEncountersOnMap = function() return {} end
EJ_GetEncounterInfo = function() return nil end
GetSubZoneText = function() return "" end
local UP0 = UnitPosition
UnitPosition = function(u) if adentro then return nil end return UP0 and UP0(u) end
local teclas = {}
GetBindingKey = function(cmd) if cmd == "TOGGLEWORLDMAP" then return "M" end return nil end
SetOverrideBindingClick = function(_, _, t, b) teclas[t] = b end
SetOverrideBinding = function(_, _, t, c) teclas[t] = c end
ClearOverrideBindings = function() teclas = {} end
GetBindingAction = function(t, o) if o and teclas[t] == "AlfaMazmorraMapaTecla" then return "CLICK AlfaMazmorraMapaTecla:LeftButton" end return "" end
local pelea = false
InCombatLockdown = function() return pelea end
IsAltKeyDown = function() return false end
GetInstanceLockTimeRemaining = function() return 0, false, 0, 0 end
GetInstanceLockTimeRemainingEncounter = function() return nil end

-- Los modelos del juego: el banco no los tiene. Un PlayerModel que anota a quién pone (y su archivo).
local modelos = {}
local CF0 = CreateFrame
CreateFrame = function(tipo, ...)
  local f = CF0(tipo, ...)
  if tipo == "PlayerModel" and f then
    function f:SetCreature(npc) self.alfaCriatura = npc end
    function f:ClearModel() self.alfaCriatura = nil end
    function f:GetModelFileID() return self.alfaCriatura and 123456 or 0 end
    function f:SetPortraitZoom(z) self.alfaZoom = z end
    modelos[#modelos + 1] = f
  end
  return f
end

local function textos(marco, out, prof)
  out = out or {}
  prof = prof or 0
  if not marco or prof > 12 then return out end
  for _, r in ipairs(marco.GetRegions and { marco:GetRegions() } or {}) do
    if r.GetText and r:IsVisible() then
      local t = r:GetText()
      if type(t) == "string" and t ~= "" then out[#out + 1] = t end
    end
  end
  for _, h in ipairs(marco.GetChildren and { marco:GetChildren() } or {}) do if h:IsVisible() then textos(h, out, prof + 1) end end
  return out
end
local function dice(marco, trozo)
  for _, t in ipairs(textos(marco)) do if t:find(trozo, 1, true) then return t end end
  return nil
end
local function entrar()
  adentro = true
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  TIEMPO(10)
end
local function apretarM()
  local b = rawget(_G, teclas["M"] or "")
  if b and b.GetScript and b:GetScript("OnClick") then b:GetScript("OnClick")(b, "LeftButton") return true end
  return false
end
local function jefesVisibles(pl)
  local n, l = 0, {}
  for _, m in ipairs(pl.jefes or {}) do if m:IsShown() then n = n + 1 l[#l + 1] = m end end
  return n, l
end
local SALON = "the-hall-of-thanes"
local d0 = N.Datos(D.ID)
d0.entradas = d0.entradas or {}
d0.entradas[SALON] = { mapa = 3065, nombre = "El Salón de Señores Feudales", jefes = 4 }
d0.jefesMundo, d0.entradaMundo, d0.jefesNpc = nil, nil, nil
if D.OlvidarCaches then D.OlvidarCaches() end
Md.OlvidarPropios()
N.Set(D.ID, "historia", false)
if WorldMapFrame and WorldMapFrame.Hide then WorldMapFrame:Hide() end

local planos = Mz.PLANOS_JUEGO
-- (a y b miden el plano sin las marcas de Toxic de LugaresForever.lua: lo aprendido y nada inventado;
-- con ellas, prueba_178_plano_lugar.lua)
local marcasSalon = Mz.LUGARES_FOREVER and Mz.LUGARES_FOREVER[3065]
if Mz.LUGARES_FOREVER then Mz.LUGARES_FOREVER[3065] = nil end
PASO("a) la M en el Salón abre su plano real: las piezas del juego con su máscara", function()
  if not REVISA(type(planos) == "table" and type(planos[3065]) == "table", "no hay plano real del Salón (PlanosJuego.lua)") then return end
  entrar()
  REVISA(D.MazmorraActual() == SALON, "no reconoce el Salón")
  apretarM()
  TIEMPO(1)
  if not REVISA(Md.Visible(), "la M no abrió el mapa de Alfa en el Salón") then return end
  local s = Md.Leer()
  REVISA(s.arte and s.arte.juego, "el Salón no trae el plano real del juego (sale el esquema)")
  local pl = Md.Plano()
  REVISA(pl.Lienzo:IsShown() and not pl.Vacio:IsShown(), "el plano del Salón sale vacío")
  -- Las piezas: cada número de archivo del juego, en su lugar, dentro del lienzo y con la máscara.
  local esperadas = {}
  for fid in tostring(planos[3065].piezas):gmatch("%d+,%d+,(%d+)") do esperadas[tonumber(fid)] = true end
  local vistas, conMascara, fuera = 0, 0, 0
  local L0, R0, T0, B0 = pl.Lienzo:GetLeft(), pl.Lienzo:GetRight(), pl.Lienzo:GetTop(), pl.Lienzo:GetBottom()
  for _, t in ipairs(pl.piezas or {}) do
    if t:IsShown() and t:GetAlpha() > 0 then
      local tex = tonumber(t:GetTexture())
      if tex and esperadas[tex] then vistas = vistas + 1 end
      if t.GetNumMaskTextures and t:GetNumMaskTextures() > 0 then conMascara = conMascara + 1 end
      if t:GetLeft() < L0 - 0.5 or t:GetRight() > R0 + 0.5 or t:GetTop() > T0 + 0.5 or t:GetBottom() < B0 - 0.5 then fuera = fuera + 1 end
    end
  end
  local n = 0
  for _ in pairs(esperadas) do n = n + 1 end
  print(string.format("KPI plano real: %d de %d piezas del juego a la vista, %d con máscara, %d fuera del lienzo", vistas, n, conMascara, fuera))
  REVISA(n > 0 and vistas == n, "no salen las piezas del minimapa del Salón: " .. vistas .. " de " .. n)
  REVISA(conMascara == vistas and vistas > 0, "las piezas no llevan la máscara que tapa el gris")
  REVISA(fuera == 0, "piezas que se salen del recuadro del plano: " .. fuera)
  REVISA(pl.Mascara and pl.Mascara:IsShown() and tostring(pl.Mascara:GetTexture()):find("Planos", 1, true), "la máscara del plano no es la del Salón")
  REVISA(not dice(Md.Ventana(), "esquema") and not dice(Md.Ventana(), "Esquema"), "el mapa sigue hablando del esquema")
  REVISA(jefesVisibles(pl) == 0, "el plano pone jefes donde Alfa no sabe")
  SNAP("plano-real", Md.Ventana())
end)

PASO("b) un jefe cuyo lugar Alfa aprendió sale en su lugar de verdad", function()
  local key = D.MazmorraActual()
  local p = planos and planos[3065]
  if not (key and p) then return end
  local jefes = D.Jefes(key) or {}
  local j = jefes[2]
  if not REVISA(j and j.encuentro, "el Salón no trae a su jefe 2 con su encuentro") then return end
  -- (a un cuarto del recuadro por la izquierda y a un tercio desde arriba: sx = -wy, sy = -wx)
  local sx, sy = p.x0 + p.ancho * 0.25, p.y0 + p.alto / 3
  d0.jefesMundo = { [3065] = { [j.encuentro] = { x = -sy, y = -sx, z = 0 } } }
  Md.OlvidarPropios()
  Md.Pintar()
  TIEMPO(1)
  local pl = Md.Plano()
  local n, l = jefesVisibles(pl)
  REVISA(n == 1, "el jefe aprendido no sale (o salen otros inventados): " .. n)
  local m = l[1]
  if not m then return end
  local x = (m:GetLeft() + m:GetRight()) / 2 - pl.Lienzo:GetLeft()
  local y = pl.Lienzo:GetTop() - (m:GetTop() + m:GetBottom()) / 2
  local fx, fy = x / pl.Lienzo:GetWidth(), y / pl.Lienzo:GetHeight()
  REVISA(math.abs(fx - 0.25) < 0.02 and math.abs(fy - 1 / 3) < 0.02, string.format("el jefe no sale en su lugar: %.3f, %.3f", fx, fy))
end)

if Mz.LUGARES_FOREVER then Mz.LUGARES_FOREVER[3065] = marcasSalon end
d0.jefesMundo = nil
Md.OlvidarPropios()

PASO("c) se acerca hasta el tope, se arrastra y «Ver todo» lo centra", function()
  local pl, ui = Md.Plano(), Md.UI()
  REVISA(ui.todo:IsShown() and ui.mas:IsShown() and ui.menos:IsShown(), "sin zoom ni «Ver todo»")
  local gcp = GetCursorPosition
  local cx, cy = 400, 300
  GetCursorPosition = function() return cx, cy end
  for _ = 1, 30 do pl:GetScript("OnMouseWheel")(pl, 1) end
  REVISA(pl.zoom == Md.ZOOM_MAX, "la rueda no llega al tope: " .. tostring(pl.zoom))
  pl:GetScript("OnMouseDown")(pl, "LeftButton")
  local upd = pl:GetScript("OnUpdate")
  for _ = 1, 20 do cx, cy = cx + 4, cy + 3 if upd then upd(pl, 0.016) end end
  pl:GetScript("OnMouseUp")(pl, "LeftButton")
  GetCursorPosition = gcp
  REVISA(pl.ox ~= 0 or pl.oy ~= 0, "arrastrar no movió el plano")
  SNAP("plano-real-cerca", Md.Ventana())
  ui.todo:Click()
  REVISA(pl.zoom == 1 and pl.ox == 0 and pl.oy == 0, "«Ver todo» no centra el plano")
end)

PASO("d) la tira de jefes: la cara del que Alfa conoce, el número en la esquina", function()
  local key = D.MazmorraActual()
  local jefes = D.Jefes(key) or {}
  local j1 = jefes[1]
  if not (j1 and j1.encuentro) then return end
  -- (Alfa aprendió el PNJ del jefe 1 al pelear con él: PinJefe.lua, mazmorras.jefesNpc)
  d0.jefesNpc = { [j1.encuentro] = 230001 }
  Md.Pintar()
  TIEMPO(1)
  local tira = Md.UI().jefes
  local c1, c2 = tira.celdas[1], tira.celdas[2]
  REVISA(c1 and c1.Cara and c1.Cara:IsShown() and c1.Cara.alfaCriatura == 230001, "el jefe 1 no sale con su cara")
  REVISA(c1 and c1.Cara and c1.Cara.alfaZoom == 1, "la cara no es de retrato (de frente)")
  REVISA(c1 and c1.Insignia:IsShown() and c1.Insignia.Num:GetText() == "1" and not c1.Num:IsShown(), "con su cara, el número no va en la esquina")
  REVISA(c2 and not (c2.Cara and c2.Cara:IsShown()) and c2.Num:IsShown(), "sin PNJ, el jefe 2 no sale con su número")
  -- Los recuadros: nada se sale de su celda.
  if c1 then
    REVISA(c1.Insignia:GetRight() <= c1:GetRight() + 0.5 and c1.Insignia:GetBottom() >= c1:GetBottom() - 0.5, "la insignia se sale de su celda")
  end
  SNAP("plano-real-caras", Md.Ventana())
  -- En modo historia (y sin vencerlo), nada adelanta quién es.
  N.Set(D.ID, "historia", true)
  Md.Pintar()
  TIEMPO(1)
  local desc = D.Descubierto and D.Descubierto(key, j1)
  if not desc then
    REVISA(not (c1.Cara and c1.Cara:IsShown()), "en modo historia la cara adelanta al jefe que aún no descubres")
  end
  N.Set(D.ID, "historia", false)
  Md.Pintar()
  TIEMPO(1)
end)

PASO("e) la tarjeta: la cara del siguiente jefe en la medalla", function()
  Bj.Pintar()
  local b = Bj.Placa()
  if not REVISA(b and b:IsShown(), "no sale la tarjeta en el Salón") then return end
  local med = b.Medalla
  REVISA(med:IsShown() and med.Cara and med.Cara:IsShown() and med.Cara.alfaCriatura == 230001, "la tarjeta no enseña la cara del siguiente jefe")
  REVISA(med.Insignia:IsShown() and med.Insignia.Num:GetText() == "1" and not med.Num:IsShown(), "el número del jefe no pasa a la esquina")
  REVISA(med.Insignia:GetRight() <= b:GetRight() and med.Insignia:GetBottom() >= b:GetBottom() - 0.5, "la insignia se sale de la tarjeta")
  SNAP("plano-real-tarjeta", b)
  Md.Ventana():Cerrar()
end)

PASO("f) la cara no arma otro modelo en plena pelea, y la que no salió se reintenta", function()
  local repintes = 0
  local cara = Pz.Cara(UIParent)
  if not REVISA(cara, "no se arma la cara") then return end
  cara.alAusente = function() repintes = repintes + 1 end
  REVISA(cara:Poner(230001) and cara.alfaCriatura == 230001, "fuera de pelea no sale la cara")
  pelea = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  REVISA(not cara:Poner(230002), "en plena pelea arma otra cara")
  REVISA(cara.alfaCriatura ~= 230002, "en plena pelea cargó el modelo de otro jefe")
  pelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  for _ = 1, 5 do TIEMPO(1) if N.PendientesDeCombate() == 0 then break end end
  REVISA(repintes >= 1, "al salir de la pelea no se repinta la cara")
  REVISA(cara:Poner(230002) and cara.alfaCriatura == 230002, "después de la pelea no sale la cara nueva")
  -- Un modelo que el juego no armó (sin archivo): se esconde y se reintenta después, no para siempre.
  local sinArchivo = true
  local GF = cara.GetModelFileID
  cara.GetModelFileID = function(self) if sinArchivo then return 0 end return GF(self) end
  cara.alfaCriatura = nil
  cara:Poner(230003)
  TIEMPO(1)
  REVISA(not cara:IsShown(), "sin modelo la cara sigue a la vista")
  REVISA(not cara:Poner(230003), "reintenta al instante (sin respiro)")
  sinArchivo = false
  TIEMPO(11)
  REVISA(cara:Poner(230003) and cara:IsShown(), "la cara que no salió una vez ya no se reintenta")
  cara:Quitar()
end)

PASO("el ratón sigue siendo del jugador", function()
  TIEMPO(5)
  RATON_LIMPIO("al final")
end)

CreateFrame = CF0
for k, f in pairs(real) do CM[k] = f end
UnitPosition = UP0
PRUEBA_FIN()
