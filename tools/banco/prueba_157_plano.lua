-- banco: BANCO_FIEL=1
-- Prueba de la 1.5.7: el plano de la mazmorra (equipo 2, «plano»).
--
-- Lo que pidió Toxic: «mejorar el mapa de mazmorras». El análisis
-- (docs/notas-1.5.7/analisis-mapa.md) encontró que WoW Forever no trae NINGÚN
-- plano de mazmorra: la M abría una caja vacía, la brújula nunca apuntaba y en
-- una de Forever decía «¡Ya cayeron todos los jefes!» sin pelear. Aquí, con lo
-- que de verdad da Forever (sin mapas de instancia, sin diario, sin tu posición):
--   H1  nada promete un plano que no existe (la M, «Ver el mapa», el botón del mapa del juego)
--   H2  el plano propio de Alfa: los jefes numerados en su lugar, por niveles, la brújula apunta
--   H3  la brújula honesta: «¡Ya cayeron todos!» solo si se sabe y cayeron; si no, la medalla
--   H9  la calavera propia, los pendientes sin rojo, el número siempre, arrastrar sin recolocar
--   P2  la vuelta en la brújula: el tiempo, el récord y tus misiones; el detalle al pasar el ratón
--   H5  las entradas vuelven al mapa del mundo (Mayús+clic: la flecha)
--   H7  la sonda de tu posición dentro y su punto en /alfa confirmar
PRUEBA_AREA("1.5.7 plano")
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
local D, Md, Bj, V = Mz.D, Mz.MapaDentro, Mz.Brujula, Mz.V
local AD = rawget(_G, "AlfaDatos")
if AD and AD.Cargar then AD.Cargar() end

SNAPSHOTS = SNAPSHOTS or {}
local function SNAP(nombre, root)
  if not root then return end
  local entries, l, b, w, h = DUMP(root)
  SNAPSHOTS["157-" .. nombre] = { entries = entries, l = l, b = b, w = w, h = h }
end

-- Lo que da Forever (medido en sus tablas): ningún mapa de instancia ni diario.
local CM = C_Map
local real = {}
for _, k in ipairs({ "GetBestMapForUnit", "GetPlayerMapPosition", "GetMapPosFromWorldPos", "GetMapGroupID", "GetMapGroupMembersInfo", "GetMapLinksForMap" }) do real[k] = CM[k] end
CM.GetBestMapForUnit = function(u) if adentro then return nil end return real.GetBestMapForUnit(u) end
CM.GetPlayerMapPosition = function(m, u) if adentro then return nil end return real.GetPlayerMapPosition(m, u) end
CM.GetMapGroupID = function() return nil end
CM.GetMapGroupMembersInfo = function() return nil end
CM.GetMapLinksForMap = function() return {} end
C_EncounterJournal = C_EncounterJournal or {}
C_EncounterJournal.GetEncountersOnMap = function() return {} end
C_EncounterJournal.GetDungeonEntrancesForMap = function() return {} end
EJ_GetEncounterInfo = function() return nil end
GetSubZoneText = function() return "" end
-- Tu posición dentro: de fábrica, como cree el análisis, el juego NO la da (H7 la confirma).
local pos = nil -- { wx, wy, z, inst }
local UP0 = UnitPosition
UnitPosition = function(u)
  if adentro then
    if u == "player" and pos then return pos[1], pos[2], pos[3], pos[4] end
    return nil
  end
  return UP0 and UP0(u)
end
local teclas = {}
GetBindingKey = function(cmd) if cmd == "TOGGLEWORLDMAP" then return "M" end return nil end
SetOverrideBindingClick = function(_, _, t, b) teclas[t] = b end
SetOverrideBinding = function(_, _, t, c) teclas[t] = c end
ClearOverrideBindings = function() teclas = {} end
GetBindingAction = function(t, o) if o and teclas[t] == "AlfaMazmorraMapaTecla" then return "CLICK AlfaMazmorraMapaTecla:LeftButton" end return "" end

-- Los avisos (lo que se le ofrece al jugador).
local avisos = {}
do
  local av = K.Aviso
  K.Aviso = function(o, ...)
    if type(o) == "table" then
      local acc = {}
      for _, a in ipairs(o.acciones or {}) do if type(a) == "table" then acc[#acc + 1] = a.texto end end
      if o.accion then acc[#acc + 1] = o.accion.texto end
      avisos[#avisos + 1] = { titulo = tostring(o.titulo), acciones = acc }
    end
    return av(o, ...)
  end
end
local function ofrece(texto)
  for _, a in ipairs(avisos) do
    for _, t in ipairs(a.acciones) do if t == texto then return a end end
  end
  return nil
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
  avisos = {}
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  TIEMPO(10)
end
local function salir()
  adentro = false
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  TIEMPO(3)
end
local function vencer(j)
  FIRE_EVENT("ENCOUNTER_START", j.encuentro, j.nombre, 1, 5)
  FIRE_EVENT("ENCOUNTER_END", j.encuentro, j.nombre, 1, 5, 1)
  TIEMPO(2)
end
N.Set(D.ID, "historia", false) -- (los nombres a la vista; el modo historia se revisa aparte)

---------------------------------------------------------------------------
PASO("H2: en las Minas, Alfa tiene su propio plano y la M lo abre", function()
  entrar(36, "Las Minas de la Muerte")
  local key = D.MazmorraActual()
  REVISA(key == "deadmines", "no reconoce las Minas: " .. tostring(key))
  REVISA(type(Md.HayPlano) == "function" and Md.HayPlano(key), "las Minas no tienen plano de Alfa (Md.HayPlano)")
  if type(Md.HayPlano) ~= "function" then return end
  local s = Md.Leer()
  REVISA(s.propio ~= nil and s.arte ~= nil, "Md.Leer no trae el plano de Alfa")
  REVISA(#s.pisos == 2, "las Minas deberían tener dos niveles (arriba y abajo): " .. #s.pisos)
  REVISA(Bj.TeclasPuestas() and teclas["M"] == "AlfaMazmorraMapaTecla", "con plano, la M no abre el mapa de Alfa")
  REVISA(ofrece("Ver el mapa") ~= nil, "la tarjeta de entrada no ofrece «Ver el mapa» aunque hay plano")
  Md.Abrir()
  TIEMPO(1)
  local pl = Md.Plano()
  REVISA(pl.Lienzo:IsShown() and not pl.Vacio:IsShown(), "el mapa no enseña el plano (sale la caja vacía)")
  local n = 0
  for _, m in ipairs(pl.jefes or {}) do
    if m:IsShown() then
      n = n + 1
      REVISA(tostring(m.Icono:GetTexture()):find("ic%-jefe"), "un jefe del plano no usa la calavera propia: " .. tostring(m.Icono:GetTexture()))
      REVISA(m.Icono.alfaColor ~= "peligro", "un jefe pendiente sale en rojo (se lee como peligro)")
      REVISA(m.Numero:GetText() == tostring(m.pin.orden), "un jefe sin su número en el plano: " .. tostring(m.Numero:GetText()))
    end
  end
  REVISA(n >= 5, "el plano enseña muy pocos jefes: " .. n)
  local puntos = 0
  for _, t in ipairs(pl.puntos or {}) do if t:IsShown() then puntos = puntos + 1 end end
  REVISA(puntos >= 10, "no se ve el camino entre los jefes: " .. puntos)
  local sigue = false
  for _, p in ipairs(pl.pines or {}) do if p.siguiente and not p.tenue then sigue = true end end
  REVISA(sigue, "el plano no resalta al siguiente jefe")
  local ui = Md.UI()
  REVISA(ui.pisos:IsShown(), "no salen los niveles (arriba y abajo) del plano")
  REVISA(not (ui.pista:GetText() or ""):find("con palomita, vencido", 1, true), "la leyenda sigue siendo la vieja")
  SNAP("plano-minas", Md.Ventana())
end)

PASO("H2/H3: la brújula apunta en el plano y dice sube o baja", function()
  local key = D.MazmorraActual()
  local jefes = D.Jefes(key)
  -- (el 2.º no tiene lugar en los datos: la brújula lo dice y sigue el orden. 1.7.0: ya lo tiene
  -- —JefesInvocados.lua—: aquí se le quita para probar la brújula con un jefe sin lugar.)
  Mz.JEFES_INVOCADOS = {}
  Md.OlvidarPropios()
  vencer(jefes[1])
  Bj.Pintar()
  local r2 = Bj.Leer()
  REVISA(r2 and not r2.flecha and (r2.texto or ""):find("sigue el orden", 1, true), "con un jefe sin lugar la brújula inventa un rumbo: " .. tostring(r2 and r2.texto))
  vencer(jefes[2])
  Md.Pintar() Bj.Pintar() TIEMPO(1)
  local r = Bj.Leer()
  REVISA(r and r.flecha ~= nil, "con el plano de Alfa la brújula no apunta: " .. tostring(r and r.texto))
  REVISA(r and (r.texto or ""):find("Desde el último jefe", 1, true), "la brújula no parte del último jefe: " .. tostring(r and r.texto))
  local b = Bj.Placa()
  REVISA(b.Aro:IsShown() and b.Flecha:IsShown() and not b.Medalla:IsShown(), "con rumbo no se ve el aro y la flecha")
  local pl = Md.Plano()
  -- (1.7.8: recién vencido, estás junto a ese jefe: «jefe»; pasado el rato, entre él y el siguiente)
  REVISA(pl.donde and (pl.donde.fuente == "camino" or pl.donde.fuente == "jefe"), "el plano no marca por dónde vas")
  REVISA(Md.UI().porque:IsShown(), "falta «¿Por qué aproximado?» con la huella aproximada")
  SNAP("plano-minas-uno", Md.Ventana())
  SNAP("brujula-minas-uno", b)
end)

PASO("H1/H2: el panel del Escritorio enseña el plano de Alfa con sus jefes", function()
  local Bv = NS_OF("Alfa_Bienvenida")
  local Es = Bv and Bv.Escritorio
  local def = Es and Es.TIPOS and Es.TIPOS["mapaMazmorra"]
  REVISA(def ~= nil, "no está el panel del mapa de la mazmorra")
  if not def then return end
  local esc = CreateFrame("Frame", nil, UIParent)
  esc:SetSize(444, 344)
  esc:SetPoint("CENTER")
  local c = CreateFrame("Frame", nil, esc)
  c:SetPoint("TOPLEFT", esc, "TOPLEFT", 12, -12)
  c:SetSize(420, 320)
  local p = {}
  def.crear(p, c)
  def.pintar(p, c, 420, 320, "medio")
  REVISA(p.plano and p.plano:IsShown(), "el panel no enseña el plano")
  local n = 0
  for _, m in ipairs(p.plano and p.plano.jefes or {}) do if m:IsShown() then n = n + 1 end end
  REVISA(n >= 5, "el panel enseña el plano sin sus jefes: " .. n)
  REVISA(dice(c, "Abrir el mapa"), "con plano, el panel no ofrece «Abrir el mapa»")
  SNAP("escritorio-plano", esc)
  esc:Hide()
end)

PASO("H9: al arrastrar el plano no se recoloca todo en cada cuadro", function()
  local pl = Md.Plano()
  pl.zoom = 2 pl:Colocar()
  local c0 = pl.colocados or 0
  local cx, cy = 400, 300
  local gcp = GetCursorPosition
  GetCursorPosition = function() return cx, cy end
  pl:GetScript("OnMouseDown")(pl, "LeftButton")
  local upd = pl:GetScript("OnUpdate")
  for _ = 1, 30 do cx, cy = cx + 3, cy + 2 if upd then upd(pl, 0.016) end end
  pl:GetScript("OnMouseUp")(pl, "LeftButton")
  GetCursorPosition = gcp
  REVISA((pl.colocados or 0) == c0, "arrastrar recolocó el plano " .. ((pl.colocados or 0) - c0) .. " veces")
  REVISA(pl.ox ~= 0 or pl.oy ~= 0, "arrastrar no movió el plano")
  pl.zoom, pl.ox, pl.oy = 1, 0, 0
  pl:Colocar()
end)

PASO("H9: en modo historia el número sigue (1.7.8: dentro, el nombre también)", function()
  N.Set(D.ID, "historia", true)
  Md.Pintar() TIEMPO(1)
  local ui = Md.UI()
  local c = ui.jefes.celdas and ui.jefes.celdas[3]
  REVISA(c and c.Num:GetText() == "3", "en modo historia el camino esconde el número del jefe: " .. tostring(c and c.Num:GetText()))
  -- 1.7.8 (mapa): dentro de la mazmorra donde estás, el modo historia ya no esconde a sus jefes
  -- (Toxic veía «Jefe 1, Jefe 2…»); la sorpresa se guarda afuera (prueba_178_mapa_mazmorra).
  REVISA(c and c.Nombre:GetText() ~= "?", "dentro de la mazmorra el modo historia sigue escondiendo el nombre: " .. tostring(c and c.Nombre:GetText()))
  N.Set(D.ID, "historia", false)
  Md.Pintar()
end)

PASO("P2: la vuelta en la brújula (tiempo, récord y misiones) y su detalle", function()
  local b = Bj.Placa()
  TIEMPO(5)
  Bj.Pintar()
  REVISA(b.Vuelta:IsShown() and (b.Vuelta:GetText() or ""):find("Llevas", 1, true), "la brújula no dice cuánto llevas: " .. tostring(b.Vuelta:GetText()))
  local t0 = b.Vuelta:GetText()
  TIEMPO_CORTO(3)
  Bj.TicReloj()
  REVISA(b.Vuelta:GetText() ~= t0, "el reloj de la vuelta no avanza")
  REVISA(b:GetBottom() <= b.Vuelta:GetBottom() + 0.5, "la línea de la vuelta se sale de la brújula")
  local titulo, x = Bj.Ayuda()
  REVISA(x and x:find("Sus jefes", 1, true) and x:find("vencido", 1, true), "al pasar el ratón no salen sus jefes con los vencidos: " .. tostring(x))
  N.Set(D.ID, "brujulaVuelta", false)
  Bj.Pintar()
  REVISA(not b.Vuelta:IsShown(), "con el ajuste apagado sigue la línea de la vuelta")
  N.Set(D.ID, "brujulaVuelta", true)
  Bj.Pintar()
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  REVISA(not b:IsMouseEnabled(), "en combate la brújula toma el ratón")
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  SNAP("brujula-vuelta", b)
end)

PASO("P2: «Llevas · récord · misiones» de la vuelta (Vuelta.lua)", function()
  local Vu0 = Mz.Vuelta
  local key = D.MazmorraActual()
  Mz.Vuelta = setmetatable({ Actual = function() return { key = key } end, Tiempo = function() return 18 * 60 + 32 end,
    Record = function() return 13 * 60 + 9 end, Misiones = function() return 1, 3 end }, { __index = Vu0 })
  D.Avisar("vuelta") -- (como cuando la vuelta cambia: Vuelta.lua lo avisa)
  Bj.Pintar()
  local b = Bj.Placa()
  REVISA((b.Vuelta:GetText() or ""):find("18:32", 1, true) and b.Vuelta:GetText():find("13:09", 1, true) and b.Vuelta:GetText():find("1 de 3", 1, true),
    "la brújula no dice el tiempo, el récord y las misiones de la vuelta: " .. tostring(b.Vuelta:GetText()))
  SNAP("brujula-rastreador", b)
  Mz.Vuelta = Vu0
  D.Avisar("vuelta")
  Bj.Pintar()
end)

PASO("H3: «¡Ya cayeron todos!» solo cuando de verdad cayeron todos", function()
  local Vu0 = Mz.Vuelta
  local falsos = { vencidos = 3, total = 3 }
  Mz.Vuelta = { Cuenta = function() return falsos.vencidos, falsos.total, falsos.aprendiendo end,
    Siguiente = function() return nil end, Vencido = function() return { t = 1 } end }
  local r = Bj.Leer()
  REVISA(r and r.todos and (r.texto or ""):find("Ya cayeron todos", 1, true), "con todos vencidos no lo dice: " .. tostring(r and r.texto))
  falsos.vencidos, falsos.total = 2, nil
  r = Bj.Leer()
  REVISA(r and not (r.texto or ""):find("Ya cayeron todos", 1, true), "sin saber cuántos son dice «¡Ya cayeron todos!»")
  REVISA(r and (r.texto or ""):find("llevas 2", 1, true), "sin total no dice cuántos llevas: " .. tostring(r and r.texto))
  falsos.vencidos, falsos.total = 2, 4
  r = Bj.Leer()
  REVISA(r and not (r.texto or ""):find("Ya cayeron todos", 1, true), "con 2 de 4 dice «¡Ya cayeron todos!»")
  Bj.Pintar()
  local b = Bj.Placa()
  REVISA(b.Medalla:IsShown() and not b.Aro:IsShown(), "sin rumbo sigue el aro (una brújula que no apunta confunde)")
  Mz.Vuelta = Vu0
  Bj.Pintar()
end)

PASO("H1/H3: en una de Forever sin jefes conocidos, la M es de Alfa y la brújula no inventa", function()
  salir()
  local d = N.Datos(D.ID)
  d.entradas = d.entradas or {}
  d.entradas["the-hall-of-thanes"] = { mapa = 3065, nombre = "El Salón de los Señores Feudales", jefes = 4 }
  if d.aprendidas then d.aprendidas["the-hall-of-thanes"] = nil end
  d.jefesMundo, d.entradaMundo = nil, nil
  -- (como la cuenta de Toxic: sabe que tiene 4 jefes, no conoce a ninguno)
  local J0 = D.Jefes
  D.Jefes = function(k, ...) if k == "the-hall-of-thanes" then return {} end return J0(k, ...) end
  if D.OlvidarCaches then D.OlvidarCaches() end
  -- 1.7.8 (mapa, segunda vuelta): las de Forever traen su plano real (las piezas del minimapa del juego,
  -- PlanosJuego.lua): con él hay plano aunque Alfa no conozca a ningún jefe. Lo de abajo revisa lo honesto
  -- SIN plano, así que aquí se le quita el del juego (prueba_178_plano_real.lua revisa el plano real).
  local PJ = Mz.PLANOS_JUEGO
  local planoSalon = PJ and PJ[3065]
  if PJ then PJ[3065] = nil end
  Md.OlvidarPropios()
  entrar(3065, "El Salón de los Señores Feudales")
  local key = D.MazmorraActual()
  REVISA(key == "the-hall-of-thanes", "no reconoce el Salón: " .. tostring(key))
  REVISA(not Md.HayPlano(key), "dice que hay plano en una mazmorra de la que no sabe nada")
  -- 1.7.8 (mapa): Toxic pidió lo contrario de la 1.5.7: dentro de cualquier mazmorra, la M abre el de
  -- Alfa (aquí, sin un solo jefe conocido, lo honesto: «Alfa aún no tiene el plano»; nunca el mapa del mundo).
  REVISA(Bj.TeclasPuestas() and teclas["M"] == "AlfaMazmorraMapaTecla", "dentro de una de Forever la M no abre el mapa de Alfa")
  REVISA(avisos[1] and not ofrece("Ver el mapa"), "la tarjeta de entrada ofrece «Ver el mapa» sin plano")
  REVISA(not AlfaMazmorras.HayPlano(), "Lya y el Escritorio creen que hay plano")
  local W = rawget(_G, "WorldMapFrame")
  if W and W.Show then W:Show() end
  Md.RevisarBotonMapa()
  local bm = Md.BotonMapaJuego()
  -- (1.7.8: el botón sale en cualquier mazmorra: el mapa de Alfa siempre tiene qué enseñar)
  REVISA(bm and bm:IsShown(), "dentro de una mazmorra el mapa del juego no ofrece el «Mapa de Alfa»")
  TIEMPO(1)
  if W and W.Hide then W:Hide() end
  if Md.Visible() then Md.Ventana():Cerrar() end
  Bj.Pintar()
  local b = Bj.Placa()
  REVISA(b and b:IsShown(), "no sale la brújula en el Salón")
  REVISA(not dice(b, "Ya cayeron todos"), "la brújula dice «¡Ya cayeron todos!» sin haber peleado")
  REVISA(dice(b, "Alfa aún no conoce") or dice(b, "Alfa aprende"), "la brújula no dice que Alfa aprende sus jefes")
  REVISA(b.Medalla:IsShown() and not b.Aro:IsShown(), "sin rumbo sigue el aro vacío")
  SNAP("brujula-salon", b)
  -- Sin el total: «Alfa aprende sus jefes».
  d.entradas["the-hall-of-thanes"].jefes = nil
  Bj.Pintar()
  REVISA(dice(b, "Alfa aprende sus jefes"), "sin saber cuántos son no dice que Alfa los aprende")
  -- La ventana, si alguien la abre igual: honesta y con salida.
  Md.Abrir()
  TIEMPO(1)
  local pl = Md.Plano()
  REVISA(pl.Vacio:IsShown() and not dice(Md.Ventana(), "El juego no trae el plano"), "la ventana sin plano sigue culpando al juego")
  REVISA(dice(Md.Ventana(), "Ver sus jefes"), "la ventana sin plano no ofrece ver sus jefes")
  SNAP("plano-salon", Md.Ventana())
  Md.Ventana():Cerrar()
  -- Con su plano real: hay plano, y la ventana lo enseña (nada de «Ver sus jefes» en vez del mapa).
  if PJ then PJ[3065] = planoSalon end
  Md.OlvidarPropios()
  REVISA(planoSalon == nil or Md.HayPlano(key), "con el plano real del juego no dice que hay plano")
  if planoSalon then
    Md.Abrir()
    TIEMPO(1)
    REVISA(not Md.Plano().Vacio:IsShown(), "con el plano real la ventana sale vacía")
    Md.Ventana():Cerrar()
  end
  D.Jefes = J0
end)

PASO("H7: la sonda de tu posición dentro (y el plano de Forever si la da)", function()
  local d = N.Datos(D.ID)
  local s0 = Bj.LeerSonda("the-hall-of-thanes")
  REVISA(s0 and s0.pos == false, "la sonda no anotó que el juego no da tu posición dentro")
  -- Ahora el juego sí la da: Alfa aprende dónde apareces y dónde empieza cada pelea.
  local J0 = D.Jefes
  local JF = { { id = "e3493", orden = 1, indice = 1, encuentro = 3493, nombre = "Señor 1" },
    { id = "e3495", orden = 2, indice = 2, encuentro = 3495, nombre = "Señor 2" },
    { id = "e3494", orden = 3, indice = 3, encuentro = 3494, nombre = "Señor 3" } }
  D.Jefes = function(k, ...) if k == "the-hall-of-thanes" then return JF end return J0(k, ...) end
  Md.OlvidarPropios()
  pos = { 100, 200, 10, 3065 }
  REVISA(Bj.Sonda("entrada") == true, "con tu posición la sonda dice que no la da")
  REVISA(d.sonda["the-hall-of-thanes"].pos == true, "la sonda no guardó que sí la da")
  pos = { 160, 120, 12, 3065 }
  FIRE_EVENT("ENCOUNTER_START", 3493, "Señor 1", 1, 5)
  FIRE_EVENT("ENCOUNTER_END", 3493, "Señor 1", 1, 5, 1)
  TIEMPO(1)
  pos = { 240, 60, 40, 3065 }
  FIRE_EVENT("ENCOUNTER_START", 3495, "Señor 2", 1, 5)
  TIEMPO(1)
  REVISA(Md.HayPlano("the-hall-of-thanes"), "con lo aprendido Alfa no arma el plano del Salón")
  pos = { 200, 90, 30, 3065 }
  local s = Md.Leer()
  REVISA(s.propio and s.x and s.y and s.real, "con tu posición el plano no sabe dónde estás")
  Md.Abrir()
  TIEMPO(1)
  local pl = Md.Plano()
  REVISA(pl.Flecha:IsShown(), "con tu posición no sale tu flecha en el plano")
  REVISA(Md.UI().centrar:IsShown(), "con tu posición no sale «Centrar en mí»")
  REVISA(not Md.UI().porque:IsShown(), "con tu posición exacta sigue «¿Por qué aproximado?»")
  SNAP("plano-salon-aprendido", Md.Ventana())
  -- Otra instancia en UnitPosition: no es tu posición aquí.
  pos = { 1, 2, 3, 9999 }
  REVISA(Bj.Sonda("recarga") == false, "tomó como tuya una posición de otra instancia")
  pos = nil
  Md.Ventana():Cerrar()
  D.Jefes = J0
  Md.OlvidarPropios()
  local ids = {}
  for _, p in ipairs(N.PuntosConfirmar()) do ids[p.id] = true end
  REVISA(ids["mazmorras.posicion"], "falta en /alfa confirmar: «¿Alfa sabe dónde estás dentro?»")
end)

PASO("H5: las entradas vuelven al mapa del mundo", function()
  salir()
  if Mz.Capa and Mz.Capa.Pintar then Mz.Capa.Pintar() end
  TIEMPO(1)
  local Pn = N.Pines
  local l = Pn and Pn.Lista("maps.dungeons")
  REVISA(l and #l >= 20, "el mapa del mundo no tiene las entradas de mazmorras: " .. tostring(l and #l))
  REVISA(Pn and Pn.EnMinimapa("maps.dungeons") == false, "las entradas del mapa del mundo también salen en el minimapa (ya tiene las suyas)")
  local minas
  for _, p in ipairs(l or {}) do if p.dungeonKey == "deadmines" then minas = p end end
  REVISA(minas ~= nil, "no está la entrada de las Minas")
  if minas then
    local guiada, abierta
    local G0, A0 = D.GuiarEntrada, V.AbrirMazmorra
    D.GuiarEntrada = function(k) guiada = k return true end
    V.AbrirMazmorra = function(k) abierta = k end
    local sh = IsShiftKeyDown
    IsShiftKeyDown = function() return true end
    minas.onClick("LeftButton")
    IsShiftKeyDown = function() return false end
    minas.onClick("LeftButton")
    IsShiftKeyDown, D.GuiarEntrada, V.AbrirMazmorra = sh, G0, A0
    REVISA(guiada == "deadmines", "Mayús+clic no lleva la flecha a la entrada")
    REVISA(abierta == "deadmines", "el clic no abre su página")
  end
  N.PonerAjuste("maps.dungeonPins", false)
  Mz.Capa.Pintar()
  REVISA(not (Pn.Lista("maps.dungeons") and #Pn.Lista("maps.dungeons") > 0), "con «Entradas de mazmorras» apagado siguen en el mapa")
  N.PonerAjuste("maps.dungeonPins", true)
  Mz.Capa.Pintar()
end)

PASO("el ratón sigue siendo del jugador", function()
  if Md.Ventana() then Md.Ventana():Cerrar() end
  TIEMPO(5)
  RATON_LIMPIO("al final")
end)

for k, f in pairs(real) do CM[k] = f end
UnitPosition = UP0
PRUEBA_FIN()
