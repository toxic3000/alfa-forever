-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.8 (mapa, tercera vuelta): tu lugar y los jefes marcados en el plano real.
-- Toxic, en el Salón de Señores Feudales, sobre el plano real (con cuatro marcas amarillas dibujadas
-- donde están los jefes): «el mapa lo veo bien, pero que al ver el mapa me diga dónde estoy y que
-- también diga dónde están los jefes con una marca, como lo que yo hice con el color amarillo o verde
-- fosforescente; corrige eso y mejóralo: 10 mejoras solo para esta parte».
-- Dentro de la mazmorra el juego no da tu posición (UnitPosition: nada, medido en su partida):
--   a) los cuatro jefes del Salón salen donde él los marcó, con su brillo: verde y latiendo el que sigue,
--      amarillo los que faltan; la entrada abajo
--   b) tu lugar: al entrar, en la entrada («Estás por aquí», brillo azul); «Centrar en mí» te enseña
--   c) al vencer a un jefe: tu lugar pasa a ese jefe, se apaga su brillo con palomita, el que sigue se
--      pone verde; la tira dice a qué minuto cayó y su globo también
--   d) Mayús + arrastrar mueve a un jefe (queda guardado); Mayús + clic derecho lo regresa
--   e) clic en un jefe de la tira: el plano va a él; el ratón encima: su marca brilla más
--   f) un jefe sin lugar se pone desde la tira: clic en él y luego en el plano
--   g) Mayús + clic en el plano: tu marca (guardada); clic derecho la quita
--   h) la leyenda es corta, con los colores; la ayuda entera en el globo de «?»
--   i) en pelea nada de esto toma el ratón ni mueve a nadie
-- Fotos: shot-178-plano-lugar*.png.
PRUEBA_AREA("1.7.8 tu lugar y los jefes en el plano")
local adentro, instancia, nombreInst = false, 3065, "El Salón de Señores Feudales"
IsInInstance = function() if adentro then return true, "party" end return false, "none" end
GetInstanceInfo = function()
  if adentro then return nombreInst, "party", 1, "Normal", 5, 0, false, instancia, 5 end
  return "Reinos del Este", "none", 0, "", 0, 0, false, 0, 0
end
-- (el reloj de la cuenta sigue al del banco: «hace cuánto cayó» un jefe)
local time0 = time
local T0 = os.time()
time = function(t) if t then return os.time(t) end return T0 + math.floor(GetTime and GetTime() or 0) end
local GST0 = GetServerTime
GetServerTime = function() return time() end
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mz = NS_OF("Alfa_Mazmorras")
local D, Md, Bj = Mz.D, Mz.MapaDentro, Mz.Brujula
local AD = rawget(_G, "AlfaDatos")
if AD and AD.Cargar then AD.Cargar() end

SNAPSHOTS = SNAPSHOTS or {}
local function SNAP(nombre, root)
  if not root then return end
  local entries, l, b, w, h = DUMP(root)
  SNAPSHOTS["178-" .. nombre] = { entries = entries, l = l, b = b, w = w, h = h }
end

-- Lo que da Forever dentro: ningún mapa de instancia, ni diario, ni tu posición.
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
local shift = false
IsShiftKeyDown = function() return shift end
GetInstanceLockTimeRemaining = function() return 0, false, 0, 0 end
GetInstanceLockTimeRemainingEncounter = function() return nil end
local GCP = GetCursorPosition
local cursorX, cursorY = 0, 0
GetCursorPosition = function() return cursorX, cursorY end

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
local SALON = "the-hall-of-thanes"
local d0 = N.Datos(D.ID)
d0.entradas = d0.entradas or {}
d0.entradas[SALON] = { mapa = 3065, nombre = nombreInst, jefes = 4 }
d0.jefesMundo, d0.entradaMundo, d0.jefesNpc, d0.jefesPuestos, d0.marcasPlano = nil, nil, nil, nil, nil
if D.OlvidarCaches then D.OlvidarCaches() end
Md.OlvidarPropios()
N.Set(D.ID, "historia", false)
if WorldMapFrame and WorldMapFrame.Hide then WorldMapFrame:Hide() end

-- El banco no corre animaciones (IsPlaying siempre da no): el brillo lleva una que dice si anda.
local Brillo0 = Md.Brillo
Md.Brillo = function(m)
  local t = Brillo0(m)
  local ag = m.BrilloLatido
  if ag then
    rawset(ag, "Play", function(self) rawset(self, "_anda", true) end)
    rawset(ag, "Stop", function(self) rawset(self, "_anda", false) end)
    rawset(ag, "IsPlaying", function(self) return rawget(self, "_anda") == true end)
  end
  return t
end
local P = Mz.PLANOS_JUEGO and Mz.PLANOS_JUEGO[3065]
local MARCAS = Mz.LUGARES_FOREVER and Mz.LUGARES_FOREVER[3065]
local caja = P and { x0 = P.x0, y0 = P.y0, ancho = P.ancho, alto = P.alto }
local function pines(pl)
  local l = {}
  for _, m in ipairs(pl.jefes or {}) do if m:IsShown() and m.pin then l[#l + 1] = m end end
  return l
end
local function pinDe(pl, enc)
  for _, m in ipairs(pines(pl)) do if m.pin.jefe and m.pin.jefe.encuentro == enc then return m end end
  return nil
end
-- Dónde está el centro de un marco en el plano (0-1 del lienzo)
local function enPlano(pl, f)
  local x = (f:GetLeft() + f:GetRight()) / 2 - pl.Lienzo:GetLeft()
  local y = pl.Lienzo:GetTop() - (f:GetTop() + f:GetBottom()) / 2
  return x / pl.Lienzo:GetWidth(), y / pl.Lienzo:GetHeight()
end
-- El ratón sobre un punto del plano (0-1 del lienzo)
local function ratonEn(pl, fx, fy)
  local e = pl:GetEffectiveScale() or 1
  cursorX = (pl.Lienzo:GetLeft() + fx * pl.Lienzo:GetWidth()) * e
  cursorY = (pl.Lienzo:GetTop() - fy * pl.Lienzo:GetHeight()) * e
end
local function brillo(m) return m and m.Brillo and m.Brillo:IsShown() and m.alfaBrillo or nil end
local function late(m) return m and m.BrilloLatido and m.BrilloLatido:IsPlaying() or false end
local function vencer(enc, nombre)
  FIRE_EVENT("ENCOUNTER_START", enc, nombre, 1, 5)
  TIEMPO(2)
  FIRE_EVENT("ENCOUNTER_END", enc, nombre, 1, 5, 1)
  TIEMPO(3)
  Md.Pintar()
  TIEMPO(1)
end

PASO("a) los cuatro jefes del Salón, donde Toxic los marcó, con su brillo", function()
  if not REVISA(P and MARCAS, "faltan el plano real o las marcas del Salón (LugaresForever.lua)") then return end
  entrar()
  apretarM()
  TIEMPO(1)
  if not REVISA(Md.Visible(), "la M no abrió el mapa en el Salón") then return end
  local pl = Md.Plano()
  local l = pines(pl)
  print(string.format("KPI jefes en el plano del Salón: %d de 4", #l))
  REVISA(#l == 4, "en el plano no salen los cuatro jefes: " .. #l)
  for enc, w in pairs(MARCAS.jefes) do
    local m = pinDe(pl, enc)
    if REVISA(m, "el jefe " .. enc .. " no sale en el plano") then
      local ex, ey = Md.APlano(caja, w[1], w[2])
      local fx, fy = enPlano(pl, m)
      REVISA(math.abs(fx - ex) < 0.02 and math.abs(fy - ey) < 0.02, string.format("el jefe %d no sale donde Toxic lo marcó: %.3f,%.3f (va en %.3f,%.3f)", enc, fx, fy, ex, ey))
    end
  end
  local sig = Bj.Siguiente(SALON)
  for _, m in ipairs(l) do
    if m.pin.siguiente then
      REVISA(brillo(m) == "verde" and late(m), "el jefe que sigue no brilla en verde ni late")
    else
      REVISA(brillo(m) == "amarillo" and not late(m), "un jefe que falta no brilla en amarillo: " .. tostring(brillo(m)))
    end
  end
  REVISA(sig and pinDe(pl, sig.encuentro) and pinDe(pl, sig.encuentro).pin.siguiente, "ningún jefe del plano es el que sigue")
  -- La entrada: abajo al centro (el pasillo por donde se entra).
  local e = pl.Entrada
  if REVISA(e and e:IsShown(), "no sale la entrada") then
    local fx, fy = enPlano(pl, e)
    REVISA(fy > 0.85 and math.abs(fx - 0.48) < 0.05, string.format("la entrada no sale abajo al centro: %.2f, %.2f", fx, fy))
  end
  SNAP("plano-lugar", Md.Ventana())
end)

PASO("b) tu lugar al entrar: en la entrada, en azul; «Centrar en mí» te enseña", function()
  local pl, ui = Md.Plano(), Md.UI()
  local a = pl.Aqui
  if not REVISA(a and a:IsShown(), "no dice dónde estás") then return end
  local fx, fy = enPlano(pl, a)
  local ex, ey = enPlano(pl, pl.Entrada)
  REVISA(math.abs(fx - ex) < 0.02 and math.abs(fy - ey) < 0.02, "al entrar, tu lugar no es la entrada")
  REVISA(a.Texto:IsShown() and a.Texto:GetText() == "Estás por aquí", "tu lugar no dice «Estás por aquí»: " .. tostring(a.Texto:GetText()))
  REVISA(brillo(a) == "azul" and late(a), "tu lugar no brilla en azul")
  REVISA(ui.centrar:IsShown(), "sin «Centrar en mí» (Alfa sabe dónde estás, aproximado)")
  ui.centrar:Click()
  REVISA(pl.zoom >= 2, "«Centrar en mí» no acerca")
  fx, fy = enPlano(pl, a)
  local cx = ((pl:GetLeft() + pl:GetRight()) / 2 - pl.Lienzo:GetLeft()) / pl.Lienzo:GetWidth()
  local cy = (pl.Lienzo:GetTop() - (pl:GetTop() + pl:GetBottom()) / 2) / pl.Lienzo:GetHeight()
  -- (centrado, salvo lo que el borde del plano no deja mover)
  REVISA(math.abs(fx - cx) < 0.2 and math.abs(fy - cy) < 0.2, string.format("«Centrar en mí» no te pone en medio: %.2f,%.2f contra %.2f,%.2f", fx, fy, cx, cy))
  ui.todo:Click()
end)

PASO("c) al vencer a un jefe: tu lugar pasa a él, se apaga, el que sigue se pone verde", function()
  local pl, ui = Md.Plano(), Md.UI()
  local j1 = Bj.Siguiente(SALON)
  if not REVISA(j1 and j1.encuentro, "no hay siguiente jefe") then return end
  vencer(j1.encuentro, j1.nombre or "Jefe")
  local m1 = pinDe(pl, j1.encuentro)
  if not REVISA(m1, "el jefe vencido ya no sale") then return end
  REVISA(m1.pin.vencido and m1.Listo:IsShown(), "el vencido no lleva su palomita")
  REVISA(brillo(m1) == nil, "el vencido sigue brillando")
  local fx, fy = enPlano(pl, pl.Aqui)
  local bx, by = enPlano(pl, m1)
  REVISA(pl.Aqui:IsShown() and math.abs(fx - bx) < 0.02 and math.abs(fy - by) < 0.02, "tras vencerlo, tu lugar no es junto a ese jefe")
  local j2 = Bj.Siguiente(SALON)
  local m2 = j2 and pinDe(pl, j2.encuentro)
  REVISA(m2 and brillo(m2) == "verde" and late(m2), "el que sigue no se pone verde")
  -- La tira: a qué minuto cayó.
  local c1
  for _, c in ipairs(ui.jefes.celdas) do if c:IsShown() and c.Medalla.alfaDatos.vencido then c1 = c end end
  REVISA(c1 and tostring(c1.Nombre:GetText()):find("a los ", 1, true), "la tira no dice a qué minuto cayó: " .. tostring(c1 and c1.Nombre:GetText()))
  local _, texto = Md.InfoPin(pl, m1.pin)
  REVISA(texto and texto:find("Cayó a los", 1, true), "el globo del jefe no dice cuándo cayó")
  -- Ya lejos de esa pelea: entre ese jefe y el siguiente.
  TIEMPO(Bj.RECIEN + 5)
  Md.Pintar()
  TIEMPO(1)
  REVISA(pl.Aqui.Texto:GetText() == "Vas por aquí (aprox.)", "pasado el rato, tu lugar no dice que es aproximado: " .. tostring(pl.Aqui.Texto:GetText()))
  SNAP("plano-lugar-vencido", Md.Ventana())
end)

PASO("d) Mayús + arrastrar mueve a un jefe y queda guardado; Mayús + clic derecho lo regresa", function()
  local pl = Md.Plano()
  local sig = Bj.Siguiente(SALON)
  local m = sig and pinDe(pl, sig.encuentro)
  if not REVISA(m, "no hay jefe que mover") then return end
  local antesX, antesY = enPlano(pl, m)
  shift = true
  ratonEn(pl, antesX, antesY)
  m:GetScript("OnMouseDown")(m, "LeftButton")
  pl:GetScript("OnMouseDown")(pl, "LeftButton")
  REVISA(pl.moviendo == m, "Mayús + arrastrar no toma al jefe")
  for k = 1, 10 do
    ratonEn(pl, antesX + 0.01 * k, antesY - 0.008 * k)
    local u = m:GetScript("OnUpdate")
    if u then u(m, 0.016) end
  end
  REVISA(pl.ox == 0 and pl.oy == 0, "con Mayús, el plano se arrastró con el jefe")
  m:GetScript("OnMouseUp")(m, "LeftButton")
  pl:GetScript("OnMouseUp")(pl, "LeftButton")
  shift = false
  TIEMPO(1)
  local g = d0.jefesPuestos and d0.jefesPuestos[3065]
  REVISA(g and g[tostring(sig.encuentro)], "el lugar nuevo no quedó guardado")
  local m2 = pinDe(pl, sig.encuentro)
  local fx, fy = enPlano(pl, m2)
  REVISA(math.abs(fx - (antesX + 0.1)) < 0.02 and math.abs(fy - (antesY - 0.08)) < 0.02, string.format("el jefe no quedó donde lo soltaste: %.3f,%.3f", fx, fy))
  REVISA(m2.pin.de == "tuyo", "el jefe movido no dice que su lugar es tuyo")
  local n0 = 0
  for _ in pairs(Md.Marcas(3065)) do n0 = n0 + 1 end
  REVISA(n0 == 0, "mover a un jefe dejó una marca tuya")
  -- Mayús + clic derecho: vuelve a donde Toxic lo marcó.
  shift = true
  m2:GetScript("OnMouseUp")(m2, "RightButton")
  shift = false
  TIEMPO(1)
  REVISA(not (d0.jefesPuestos and d0.jefesPuestos[3065] and d0.jefesPuestos[3065][tostring(sig.encuentro)]), "Mayús + clic derecho no lo regresa")
  fx, fy = enPlano(pl, pinDe(pl, sig.encuentro))
  REVISA(math.abs(fx - antesX) < 0.02 and math.abs(fy - antesY) < 0.02, "el jefe no volvió a su lugar")
end)

PASO("e) clic en un jefe de la tira: el plano va a él; el ratón encima: su marca brilla más", function()
  local pl, ui = Md.Plano(), Md.UI()
  local celda, d
  for _, c in ipairs(ui.jefes.celdas) do
    local x = c:IsShown() and c.Medalla.alfaDatos
    if x and not x.vencido and not x.siguiente then celda, d = c, x end
  end
  if not REVISA(celda, "no hay jefe en la tira") then return end
  ui.todo:Click()
  celda:GetScript("OnMouseUp")(celda, "LeftButton")
  REVISA(pl.zoom >= 2.5, "el clic en la tira no acerca el plano al jefe")
  local m = pinDe(pl, d.jefe.encuentro)
  local fx, fy = enPlano(pl, m)
  local cx = ((pl:GetLeft() + pl:GetRight()) / 2 - pl.Lienzo:GetLeft()) / pl.Lienzo:GetWidth()
  local cy = (pl.Lienzo:GetTop() - (pl:GetTop() + pl:GetBottom()) / 2) / pl.Lienzo:GetHeight()
  REVISA(math.abs(fx - cx) < 0.2 and math.abs(fy - cy) < 0.2, "el plano no va al jefe de la tira")
  SNAP("plano-lugar-enfoque", Md.Ventana())
  ui.todo:Click()
  TIEMPO(Md.ENFOQUE + 1) -- (el brillo de más del clic se apaga solo)
  local antes = m.Brillo:GetWidth()
  FIRE(celda, "OnEnter")
  m = pinDe(pl, d.jefe.encuentro)
  REVISA(m.Brillo:GetWidth() > antes + 4 and late(m), "con el ratón en la tira, su jefe no brilla más")
  FIRE(celda, "OnLeave")
  m = pinDe(pl, d.jefe.encuentro)
  REVISA(math.abs(m.Brillo:GetWidth() - antes) < 1 and not late(m), "al quitar el ratón, el brillo no vuelve")
end)

PASO("f) un jefe sin lugar se pone desde la tira: clic en él y luego en el plano", function()
  local pl, ui = Md.Plano(), Md.UI()
  local j
  for _, x in ipairs(D.Jefes(SALON) or {}) do if not x.rol and MARCAS.jefes[x.encuentro] and not Bj.Vencido(SALON, x) then j = x end end
  if not REVISA(j, "no hay jefe que quitar") then return end
  local guardada = MARCAS.jefes[j.encuentro]
  MARCAS.jefes[j.encuentro] = nil
  Md.OlvidarPropios()
  Md.Pintar()
  TIEMPO(1)
  REVISA(pinDe(pl, j.encuentro) == nil, "sin lugar, el jefe sale en el plano")
  local celda
  for _, c in ipairs(ui.jefes.celdas) do if c:IsShown() and c.Medalla.alfaDatos.jefe == j then celda = c end end
  if not REVISA(celda, "el jefe sin lugar no está en la tira") then MARCAS.jefes[j.encuentro] = guardada return end
  REVISA(celda.alfaInfo and tostring(celda.alfaInfo[2]):find("ponerlo en el plano", 1, true), "su globo en la tira no dice cómo ponerlo")
  celda:GetScript("OnMouseUp")(celda, "LeftButton")
  REVISA(pl.poniendo == j, "el clic en la tira no pide su lugar")
  REVISA(tostring(ui.estado:GetText()):find("Haz clic en el plano", 1, true), "no dice qué hacer para ponerlo")
  ratonEn(pl, 0.3, 0.2)
  pl:GetScript("OnMouseDown")(pl, "LeftButton")
  pl:GetScript("OnMouseUp")(pl, "LeftButton")
  TIEMPO(1)
  local m = pinDe(pl, j.encuentro)
  if REVISA(m, "el jefe no quedó en el plano") then
    local fx, fy = enPlano(pl, m)
    REVISA(math.abs(fx - 0.3) < 0.02 and math.abs(fy - 0.2) < 0.02, string.format("el jefe no quedó donde hiciste clic: %.3f,%.3f", fx, fy))
  end
  REVISA(not pl.poniendo and not tostring(ui.estado:GetText()):find("Haz clic", 1, true), "sigue pidiendo su lugar")
  -- (otra vez, y clic derecho: ya no)
  pl:Poniendo(j)
  pl:GetScript("OnMouseUp")(pl, "RightButton")
  REVISA(not pl.poniendo, "clic derecho no cancela")
  Md.PonerJefe(3065, j, nil)
  MARCAS.jefes[j.encuentro] = guardada
  Md.OlvidarPropios()
  Md.Pintar()
  TIEMPO(1)
end)

PASO("g) Mayús + clic en el plano: tu marca; clic derecho la quita", function()
  local pl = Md.Plano()
  Md.UI().todo:Click()
  shift = true
  ratonEn(pl, 0.7, 0.15)
  pl:GetScript("OnMouseDown")(pl, "LeftButton")
  pl:GetScript("OnMouseUp")(pl, "LeftButton")
  shift = false
  TIEMPO(1)
  REVISA(#Md.Marcas(3065) == 1, "Mayús + clic no guarda tu marca")
  local mk
  for _, m in ipairs(pl.marcas or {}) do if m:IsShown() then mk = m end end
  if not REVISA(mk, "tu marca no sale en el plano") then return end
  local fx, fy = enPlano(pl, mk)
  REVISA(math.abs(fx - 0.7) < 0.02 and math.abs(fy - 0.15) < 0.02, "tu marca no sale donde hiciste clic")
  REVISA(pl.ox == 0 and pl.oy == 0 and pl.zoom == 1, "Mayús + clic movió o acercó el plano")
  SNAP("plano-lugar-marca", Md.Ventana())
  mk:GetScript("OnMouseUp")(mk, "RightButton")
  TIEMPO(1)
  REVISA(#Md.Marcas(3065) == 0 and not mk:IsShown(), "clic derecho no quita tu marca")
end)

PASO("h) la leyenda es corta, con los colores; la ayuda entera en «?»", function()
  local ui = Md.UI()
  local t = tostring(ui.pista:GetText())
  REVISA(t:find("Verde", 1, true) and t:find("Amarillo", 1, true) and t:find("Azul", 1, true), "la leyenda no dice los colores: " .. t)
  REVISA(not t:find("Calavera", 1, true), "sigue la leyenda larga de antes")
  local limpio = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
  REVISA(#limpio < 150, "la leyenda sigue larga: " .. #limpio)
  REVISA(ui.ayuda:IsShown(), "sin el botón de ayuda")
  local info = ui.ayuda.alfaInfo
  local titulo, texto = info and info[1], nil
  if type(titulo) == "function" then titulo, texto = titulo(ui.ayuda) end
  REVISA(texto and texto:find("Mayús", 1, true) and texto:find("posición", 1, true), "la ayuda no explica cómo mover jefes ni tu lugar")
end)

PASO("i) en pelea nada de esto toma el ratón ni mueve a nadie", function()
  local pl = Md.Plano()
  shift = true
  ratonEn(pl, 0.5, 0.5)
  pl:GetScript("OnMouseDown")(pl, "LeftButton")
  pl:GetScript("OnMouseUp")(pl, "LeftButton")
  shift = false
  TIEMPO(1)
  pelea = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  TIEMPO(1)
  local conRaton = 0
  for _, l in ipairs({ pl.jefes, pl.marcas }) do
    for _, m in ipairs(l or {}) do if m:IsShown() and m:IsMouseEnabled() then conRaton = conRaton + 1 end end
  end
  REVISA(conRaton == 0, "en pelea, marcas del plano con ratón: " .. conRaton)
  local m = pines(pl)[1]
  shift = true
  if m then m:GetScript("OnMouseDown")(m, "LeftButton") end
  shift = false
  REVISA(not pl.moviendo, "en pelea, Mayús + arrastrar toma a un jefe")
  local celda = Md.UI().jefes.celdas[1]
  celda:GetScript("OnMouseUp")(celda, "LeftButton")
  REVISA(not pl.poniendo, "en pelea, la tira pide el lugar de un jefe")
  pelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  TIEMPO(2)
  for _, mk in ipairs(pl.marcas or {}) do if mk:IsShown() then mk:GetScript("OnMouseUp")(mk, "RightButton") end end
  TIEMPO(1)
end)

PASO("el ratón sigue siendo del jugador", function()
  Md.Ventana():Cerrar()
  TIEMPO(5)
  RATON_LIMPIO("al final")
end)

GetCursorPosition = GCP
for k, f in pairs(real) do CM[k] = f end
UnitPosition = UP0
time = time0
Md.Brillo = Brillo0
GetServerTime = GST0
PRUEBA_FIN()
