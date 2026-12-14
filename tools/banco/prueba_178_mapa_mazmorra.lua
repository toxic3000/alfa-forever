-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.8 (mapa): el mapa de la mazmorra, lo que Toxic vio al jugar la 1.7.7 (guerrero
-- 37, solo, en el Salón de Señores Feudales y otra mazmorra de Forever):
--   «estoy adentro de la mazmorra pero al dar M me sale el mapa normal (el del mundo) y no el de la
--    mazmorra; quiero que al entrar a alguna mazmorra, M te muestre el mapa de la mazmorra con sus
--    datos y jefes, que se pueda mover y hacer zoom, y que el cuadro de avance sea más visual».
-- Y la brújula decía «Jefe 1, Jefe 2, Jefe 3, Jefe 4» y «Alfa aún no sabe dónde está este jefe».
--   a) dentro de CUALQUIER mazmorra la M (y el mapa del juego abierto por otro lado) da el de Alfa:
--      su plano (en las de Forever, el plano real del juego) o, si Alfa no la conoce, lo de esta visita
--   b) el plano se arrastra, tiene zoom con tope y «Ver todo» lo vuelve a centrar
--   c) los jefes con su nombre: dentro, el modo historia no los esconde; en las de Forever (nombres
--      secretos dentro) Alfa lo aprende del cierre de tu copia, sin leer nada secreto
--   d) la brújula con un punto por jefe (vencido, el que sigue, los que faltan), corta
-- Fotos: docs/notas-1.7.8/mapa-mazmorra*.png (de shot-178-*.png).
PRUEBA_AREA("1.7.8 mapa de la mazmorra")
local adentro, instancia, nombreInst = false, 36, "Las Minas de la Muerte"
IsInInstance = function() if adentro then return true, "party" end return false, "none" end
GetInstanceInfo = function()
  if adentro then return nombreInst, "party", 1, "Normal", 5, 0, false, instancia, 5 end
  return "Reinos del Este", "none", 0, "", 0, 0, false, 0, 0
end
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local Mz = NS_OF("Alfa_Mazmorras")
-- (1.7.8, tercera vuelta: el Salón trae los lugares que Toxic marcó, LugaresForever.lua; esta
-- prueba mide una de Forever de la que Alfa aún no sabe nada: se le quitan mientras corre)
local SEMILLA_SALON = Mz.LUGARES_FOREVER and Mz.LUGARES_FOREVER[3065]
if SEMILLA_SALON then Mz.LUGARES_FOREVER[3065] = nil end
local D, Md, Bj = Mz.D, Mz.MapaDentro, Mz.Brujula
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
-- Las teclas (como en prueba_157_plano).
local teclas = {}
GetBindingKey = function(cmd) if cmd == "TOGGLEWORLDMAP" then return "M" end return nil end
SetOverrideBindingClick = function(_, _, t, b) teclas[t] = b end
SetOverrideBinding = function(_, _, t, c) teclas[t] = c end
ClearOverrideBindings = function() teclas = {} end
GetBindingAction = function(t, o) if o and teclas[t] == "AlfaMazmorraMapaTecla" then return "CLICK AlfaMazmorraMapaTecla:LeftButton" end return "" end
local pelea, alt = false, false
InCombatLockdown = function() return pelea end
IsAltKeyDown = function() return alt end
-- El cierre de tu copia (lo que el juego dice de tus jefes): de fábrica, nada.
local cierre = nil -- { { nombre, muerto }, ... }
GetInstanceLockTimeRemaining = function()
  if not (adentro and cierre) then return 0, false, 0, 0 end
  local v = 0
  for _, x in ipairs(cierre) do if x[2] then v = v + 1 end end
  return 3600, false, #cierre, v
end
GetInstanceLockTimeRemainingEncounter = function(i)
  local x = adentro and cierre and cierre[i]
  if not x then return nil end
  return x[1], 0, x[2], false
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
local function entrar(mapa, nombre)
  instancia, nombreInst, adentro = mapa, nombre, true
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  TIEMPO(10)
end
local function salir()
  adentro = false
  if Md.Visible() then Md.Ventana():Cerrar() end
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  TIEMPO(3)
end
local function apretarM()
  local b = rawget(_G, teclas["M"] or "")
  if b and b.GetScript and b:GetScript("OnClick") then b:GetScript("OnClick")(b, "LeftButton") return true end
  -- (sin la tecla de Alfa, la M es del juego)
  local W = rawget(_G, "WorldMapFrame")
  if W and W.Show then W:Show() end
  return false
end
local function jefesVisibles(pl)
  local n, l = 0, {}
  for _, m in ipairs(pl.jefes or {}) do if m:IsShown() then n = n + 1 l[#l + 1] = m end end
  return n, l
end
local SALON = "the-hall-of-thanes"
local function salonLimpio()
  local d = N.Datos(D.ID)
  d.entradas = d.entradas or {}
  d.entradas[SALON] = { mapa = 3065, nombre = "El Salón de Señores Feudales", jefes = 4 }
  if d.aprendidas then d.aprendidas[SALON] = nil end
  d.jefesMundo, d.entradaMundo = nil, nil
  if D.OlvidarCaches then D.OlvidarCaches() end
  Md.OlvidarPropios()
end
N.Set(D.ID, "historia", true) -- (de fábrica: el modo historia prendido, como lo juega Toxic)
if WorldMapFrame and WorldMapFrame.Hide then WorldMapFrame:Hide() end

---------------------------------------------------------------------------
PASO("a) en el Salón (sin plano propio), la M abre el mapa de Alfa con sus 4 jefes en orden", function()
  salonLimpio()
  entrar(3065, "El Salón de Señores Feudales")
  local key = D.MazmorraActual()
  REVISA(key == SALON, "no reconoce el Salón: " .. tostring(key))
  local n = 0
  for _, j in ipairs(D.Jefes(key) or {}) do if not j.rol then n = n + 1 end end
  print(string.format("KPI mapa: el Salón trae %d jefes del juego (DungeonEncounter)", n))
  REVISA(n == 4, "el Salón no trae sus 4 jefes del juego: " .. n)
  REVISA(Bj.TeclasPuestas() and teclas["M"] == "AlfaMazmorraMapaTecla", "dentro del Salón la M sigue abriendo el mapa del mundo")
  apretarM()
  TIEMPO(1)
  REVISA(Md.Visible(), "la M no abrió el mapa de Alfa en el Salón")
  local W = rawget(_G, "WorldMapFrame")
  REVISA(not (W and W:IsShown()), "la M abrió el mapa del mundo dentro de la mazmorra")
  if not Md.Visible() then if W then W:Hide() end return end
  local s = Md.Leer()
  -- (segunda vuelta de la 1.7.8: el esquema de jefes en orden se quitó; sale el plano real del juego,
  -- prueba_178_plano_real.lua lo revisa a fondo)
  REVISA(s.juego and s.arte ~= nil and s.arte.juego ~= nil, "en el Salón no sale el plano real del juego")
  local pl = Md.Plano()
  REVISA(pl.Lienzo:IsShown() and not pl.Vacio:IsShown(), "el mapa del Salón sale vacío")
  local vis = jefesVisibles(pl)
  REVISA(vis == 0, "el plano real pone jefes en un lugar que Alfa no sabe: " .. vis)
  REVISA(dice(Md.Ventana(), "Alt+M"), "el mapa no dice cómo ver el del juego (Alt+M)")
  -- (sin lugares sabidos, la brújula no inventa rumbos)
  local r = Bj.Leer(s)
  REVISA(r and r.flecha == nil, "la brújula mide un rumbo sin saber dónde está el jefe")
  SNAP("mapa-mazmorra-plano", Md.Ventana())
end)

PASO("b) el plano se arrastra, se acerca con tope y «Ver todo» lo vuelve a centrar", function()
  if not Md.Visible() then Md.Abrir() end
  local pl, ui = Md.Plano(), Md.UI()
  REVISA(ui.todo:IsShown() and ui.mas:IsShown() and ui.menos:IsShown(), "sin los botones de zoom y «Ver todo»")
  local gcp = GetCursorPosition
  local cx, cy = 400, 300
  GetCursorPosition = function() return cx, cy end
  for _ = 1, 30 do pl:GetScript("OnMouseWheel")(pl, 1) end
  REVISA(pl.zoom == Md.ZOOM_MAX, "la rueda no llega al tope (o lo pasa): " .. tostring(pl.zoom))
  pl:GetScript("OnMouseDown")(pl, "LeftButton")
  local upd = pl:GetScript("OnUpdate")
  for _ = 1, 20 do cx, cy = cx + 4, cy + 3 if upd then upd(pl, 0.016) end end
  pl:GetScript("OnMouseUp")(pl, "LeftButton")
  GetCursorPosition = gcp
  REVISA(pl.ox ~= 0 or pl.oy ~= 0, "arrastrar no movió el plano")
  ui.todo:Click()
  REVISA(pl.zoom == 1 and pl.ox == 0 and pl.oy == 0, "«Ver todo» no vuelve a centrar el plano")
  -- En una pelea el plano no toma la rueda.
  pelea = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  pl:GetScript("OnMouseWheel")(pl, 1)
  REVISA(pl.zoom == 1, "en combate la rueda acerca el plano")
  pelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  Md.Ventana():Cerrar()
end)

-- (revisión en contra 1.7.8: Alfa ya no cierra el mapa del juego. HideUIPanel/Hide desde Alfa deja la mancha
-- de Alfa en el administrador de ventanas del juego (lección de la 1.5.0) y el banco no la ve.)
PASO("a) el mapa del juego abierto por otro lado (minimapa, ToggleWorldMap) se queda y ofrece el de Alfa", function()
  local W = rawget(_G, "WorldMapFrame")
  REVISA(W ~= nil, "el banco no tiene WorldMapFrame")
  if not W then return end
  local hup, hups = rawget(_G, "HideUIPanel"), 0
  HideUIPanel = function(...) hups = hups + 1 if hup then return hup(...) end end
  W:Show()
  TIEMPO(1)
  HideUIPanel = hup
  REVISA(W:IsShown() and hups == 0, "Alfa cerró el mapa del juego (mancha en el administrador de ventanas)")
  local b0 = Md.BotonMapaJuego()
  REVISA(b0 and b0:IsShown(), "dentro del Salón el mapa del juego no ofrece el de Alfa")
  W:Hide()
  if Md.Visible() then Md.Ventana():Cerrar() end
  -- Con Alt (Alt+M): el del juego.
  alt = true
  W:Show()
  TIEMPO(1)
  REVISA(W:IsShown() and not Md.Visible(), "con Alt apretada no se queda el mapa del juego")
  alt = false
  W:Hide()
  -- En una pelea: el del juego se queda (nada se cierra), con el botón «Mapa de Alfa» arriba.
  pelea = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  W:Show()
  TIEMPO(1)
  local bm = Md.BotonMapaJuego()
  REVISA(W:IsShown(), "en combate Alfa cerró el mapa del juego")
  REVISA(bm and bm:IsShown(), "en combate el mapa del juego no ofrece el de Alfa")
  pelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  W:Hide()
  TIEMPO(1)
  -- Con el ajuste apagado, la M y el mapa del juego son del juego.
  N.Set(D.ID, "mapaConM", false)
  TIEMPO(2)
  REVISA(teclas["M"] == nil, "con «la M abre el de Alfa» apagado, la M sigue tomada")
  W:Show()
  TIEMPO(1)
  REVISA(W:IsShown() and not Md.Visible(), "con el ajuste apagado el mapa del juego igual cede")
  W:Hide()
  N.Set(D.ID, "mapaConM", true)
  TIEMPO(2)
  if Md.Visible() then Md.Ventana():Cerrar() end
end)

PASO("c) dentro, el modo historia no esconde los nombres de sus jefes", function()
  -- (el banco no trae los nombres de los PNJ: el juego sí; aquí, uno de prueba)
  local AN = AD and AD.Nombre
  if AD then AD.Nombre = function(t, id, ...) if t == "pnj" then return "Jefe de prueba " .. tostring(id) end return AN(t, id, ...) end end
  D.RecibirConsejos({})
  entrar(36, "Las Minas de la Muerte")
  local key = D.MazmorraActual()
  local primero
  for _, j in ipairs(D.Jefes(key) or {}) do if not j.rol then primero = j break end end
  REVISA(primero and type(primero.nombre) == "string", "el primer jefe de las Minas no trae su nombre en el banco")
  if not primero then return end
  local r = Bj.Leer()
  REVISA(r and r.nombre == primero.nombre, "en modo historia la brújula dice «" .. tostring(r and r.nombre) .. "» y no su nombre")
  for _, p in ipairs(Bj.Pines(Md.Leer().mapa, key)) do
    REVISA(not p.oculto, "en modo historia un pin del plano esconde su nombre: " .. tostring(p.nombre))
    break
  end
  -- Afuera, el modo historia guarda la sorpresa (la página de la mazmorra).
  salir()
  REVISA(not D.Descubierto(key, primero), "afuera el modo historia ya no esconde a los jefes que no has vencido")
  if AD then AD.Nombre = AN end
  D.RecibirConsejos({})
end)

PASO("c) en una de Forever, Alfa aprende el nombre del cierre de tu copia (sin leer secretos)", function()
  salonLimpio()
  cierre = { { "Señor de prueba A", false }, { "Señor de prueba B", false }, { "Señor de prueba C", false }, { "Señor de prueba D", false } }
  entrar(3065, "El Salón de Señores Feudales")
  local key = D.MazmorraActual()
  local j1
  for _, j in ipairs(D.Jefes(key) or {}) do if not j.rol then j1 = j break end end
  REVISA(j1 and j1.encuentro == 3493 and not j1.nombre, "el primer jefe del Salón no es 3493 sin nombre: " .. tostring(j1 and j1.encuentro))
  if not j1 then return end
  -- La pelea: el juego da el nombre en secreto (dentro de las mazmorras).
  pelea = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  FIRE_EVENT("ENCOUNTER_START", 3493, SECRETO("Señor de prueba B"), 1, 5)
  cierre[2][2] = true -- (en el cierre, el que cayó es el 2.º de su lista: el orden no es el de la pelea)
  FIRE_EVENT("ENCOUNTER_END", 3493, SECRETO("Señor de prueba B"), 1, 5, 1)
  pelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  -- (integración: lo que espera el fin de la pelea se reparte en cuadros con presupuesto de tiempo real; con la
  -- máquina ocupada, como en prueba.py, tarda más de 2 s: se espera hasta que no quede nada)
  for _ = 1, 10 do TIEMPO(1) if N.PendientesDeCombate() == 0 then break end end
  local nombre
  for _, j in ipairs(D.Jefes(key) or {}) do if j.encuentro == 3493 then nombre = j.nombre end end
  REVISA(nombre == "Señor de prueba B", "Alfa no aprendió el nombre del jefe que cayó: " .. tostring(nombre))
  -- Un nombre secreto del cierre no se lee (ni truena).
  cierre[3][1] = SECRETO("Señor de prueba C")
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  cierre[3][2] = true
  REVISA(pcall(FIRE_EVENT, "ENCOUNTER_END", 3495, SECRETO("x"), 1, 5, 1), "un nombre secreto en el cierre truena")
  TIEMPO(2)
  for _, j in ipairs(D.Jefes(key) or {}) do
    REVISA(not (j.encuentro == 3495 and j.nombre), "Alfa tomó un nombre secreto: " .. tostring(j.nombre))
  end
end)

PASO("c) revisión: si en la pelea el juego da el cierre en secreto, la foto buena de antes se queda", function()
  -- (en el juego, en una pelea dentro de la mazmorra, el cierre puede llegar en secreto: una foto
  -- así decía «nadie ha caído» y al vencer al 4.º los de antes parecían nuevos: no aprendía nada)
  local key = D.MazmorraActual()
  REVISA(key == SALON, "no sigue en el Salón")
  local G0 = GetInstanceLockTimeRemainingEncounter
  GetInstanceLockTimeRemainingEncounter = function(i)
    local n, b, m, h = G0(i)
    if pelea and n ~= nil then return SECRETO(n), b, SECRETO(m), h end
    return n, b, m, h
  end
  pelea = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  FIRE_EVENT("ENCOUNTER_START", 3496, SECRETO("Señor de prueba D"), 1, 5)
  cierre[4][2] = true
  FIRE_EVENT("ENCOUNTER_END", 3496, SECRETO("Señor de prueba D"), 1, 5, 1)
  pelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  -- (lo que espera el fin de la pelea se reparte en varios cuadros: hasta que no quede nada)
  for _ = 1, 10 do TIEMPO(1) if N.PendientesDeCombate() == 0 then break end end
  GetInstanceLockTimeRemainingEncounter = G0
  local nombre
  for _, j in ipairs(D.Jefes(key) or {}) do if j.encuentro == 3496 then nombre = j.nombre end end
  REVISA(nombre == "Señor de prueba D", "con el cierre en secreto en la pelea, Alfa no aprendió al jefe que cayó: " .. tostring(nombre))
end)

PASO("d) la brújula: un punto por jefe (vencido, el que sigue, los que faltan), corta", function()
  Bj.Pintar()
  local b = Bj.Placa()
  REVISA(b and b:IsShown(), "no sale la brújula en el Salón")
  if not b then return end
  REVISA(b.Puntos and b.Puntos:IsShown(), "la brújula no enseña los puntos de sus jefes")
  if not (b.Puntos and b.Puntos:IsShown()) then return end
  local estados = {}
  for _, ic in ipairs(b.Puntos.iconos) do if ic:IsShown() then estados[#estados + 1] = ic.alfaEstado end end
  REVISA(#estados == 4, "la brújula no tiene un punto por jefe: " .. #estados)
  local cuenta = {}
  for _, e in ipairs(estados) do cuenta[e] = (cuenta[e] or 0) + 1 end
  REVISA((cuenta.vencido or 0) >= 1 and cuenta.sigue == 1, "los puntos no dicen quién cayó y quién sigue: " .. table.concat(estados, ","))
  REVISA(dice(b, " de 4"), "la brújula no dice cuántos van de 4")
  REVISA(not dice(b, "Alfa aún no sabe dónde está este jefe"), "la brújula sigue con el texto largo")
  REVISA(not dice(b, "Jefe 1"), "la brújula dice «Jefe 1» de un jefe cuyo nombre ya se sabe")
  REVISA(b:GetHeight() <= 80, "la brújula no es compacta: " .. tostring(b:GetHeight()))
  for _, ic in ipairs(b.Puntos.iconos) do
    if ic:IsShown() then REVISA(ic:GetRight() <= b:GetRight() + 0.5, "un punto se sale de la brújula") end
  end
  REVISA(b.Puntos.Cuenta:GetRight() <= b:GetRight() + 0.5, "«N de 4» se sale de la brújula")
  local _, x = Bj.Ayuda()
  REVISA(x and x:find("Sus jefes", 1, true), "al pasar el ratón no salen sus jefes")
  SNAP("mapa-mazmorra-brujula", b)
  -- El mapa: el que cayó con su palomita y con su nombre.
  Md.Abrir()
  TIEMPO(1)
  -- (en el plano real un jefe sin lugar sabido va en la tira de abajo, con su nombre y su palomita)
  local tira = Md.UI().jefes
  local celda
  for i, d in ipairs(tira.lista or {}) do if d.vencido and d.nombre == "Señor de prueba B" then celda = tira.celdas[i] end end
  REVISA(celda and celda:IsShown() and (celda.Ic:IsShown() or celda.Insignia.Ic:IsShown()) and dice(celda, "Señor de prueba B"),
    "en la tira de jefes el vencido no sale con su nombre y su palomita")
  SNAP("mapa-mazmorra-avance", Md.Ventana())
  Md.Ventana():Cerrar()
end)

PASO("d) con muchos jefes, una barra (nada se sale)", function()
  local b = Bj.Placa()
  local r = { sig = nil, total = 19, vencidos = 7 }
  local J0 = D.Jefes
  local muchos = {}
  for i = 1, 19 do muchos[i] = { id = "x" .. i, orden = i, indice = i } end
  D.Jefes = function(k, ...) if k == SALON then return muchos end return J0(k, ...) end
  local h = Bj.PintarPuntos(r, SALON, 220)
  D.Jefes = J0
  REVISA(h > 0 and b.Puntos.Fondo:IsShown() and b.Puntos.Lleno:IsShown(), "con 19 jefes no sale la barra")
  REVISA(b.Puntos:GetWidth() <= 222, "la barra se sale de su lugar: " .. tostring(b.Puntos:GetWidth()))
  Bj.Pintar()
end)

PASO("a) una mazmorra que Alfa no conoce: la M da el de Alfa con lo de esta visita", function()
  salir()
  entrar(9001, "El Reposo de prueba")
  REVISA(D.MazmorraActual() == nil, "el banco conoce una mazmorra inventada")
  REVISA(teclas["M"] == "AlfaMazmorraMapaTecla", "en una mazmorra que Alfa no conoce la M abre el mapa del mundo")
  FIRE_EVENT("ENCOUNTER_START", 7001, "Guardián de prueba", 1, 5)
  FIRE_EVENT("ENCOUNTER_END", 7001, "Guardián de prueba", 1, 5, 1)
  FIRE_EVENT("ENCOUNTER_START", 7002, SECRETO("Otro"), 1, 5)
  apretarM()
  TIEMPO(1)
  REVISA(Md.Visible(), "la M no abrió el mapa de Alfa")
  local W = rawget(_G, "WorldMapFrame")
  REVISA(not (W and W:IsShown()), "salió el mapa del mundo")
  if W then W:Hide() end
  if not Md.Visible() then return end
  REVISA(dice(Md.Ventana(), "El Reposo de prueba"), "el mapa no dice en qué mazmorra estás")
  REVISA(dice(Md.Ventana(), "Guardián de prueba (vencido)"), "el mapa no dice los jefes de esta visita")
  REVISA(dice(Md.Ventana(), "Jefe 2"), "un jefe de nombre secreto no sale como «Jefe 2»")
  SNAP("mapa-mazmorra-desconocida", Md.Ventana())
  Md.Ventana():Cerrar()
end)

PASO("al salir, la M y el mapa del juego vuelven a ser del juego", function()
  salir()
  REVISA(teclas["M"] == nil, "fuera de la mazmorra la M sigue abriendo el mapa de Alfa")
  local W = rawget(_G, "WorldMapFrame")
  if W then
    W:Show()
    TIEMPO(1)
    REVISA(W:IsShown() and not Md.Visible(), "fuera de la mazmorra el mapa del juego cede al de Alfa")
    W:Hide()
  end
  REVISA(Md.Visita() == nil, "la visita de una mazmorra desconocida no se olvida al salir")
end)

PASO("el ratón sigue siendo del jugador", function()
  if Md.Visible() then Md.Ventana():Cerrar() end
  TIEMPO(5)
  RATON_LIMPIO("al final")
end)

for k, f in pairs(real) do CM[k] = f end
UnitPosition = UP0
if SEMILLA_SALON then Mz.LUGARES_FOREVER[3065] = SEMILLA_SALON end
PRUEBA_FIN()
