-- banco: BANCO_FIEL=1
-- Análisis 1.5.7 (área «mapa»): el mapa de la mazmorra con lo que de verdad da el juego de Forever.
-- Solo mide (no falla, no cambia nada de Alfa).
--
-- Lo que trae el cliente 1.60.1.71139 instalado (leído con tools/casc.py, ver
-- docs/notas-1.5.7/analisis-mapa.md): UiMap 60 mapas y ninguno de tipo mazmorra (4);
-- UiMapGroupMember 0 filas (sin pisos); UiMapLink 0 (sin pasos entre pisos);
-- JournalInstance/JournalEncounter 0 (sin diario: GetEncountersOnMap y EJ_GetEncounterInfo
-- vacíos); UiMapAssignment sin ningún mapa de instancia (GetBestMapForUnit dentro = nil y
-- GetMapPosFromWorldPos(instancia) = nil). Aquí se simula eso y se entra a las Minas de la
-- Muerte (datos de Alfa) y al Salón de los Señores Feudales (Forever, nada aprendido).
PRUEBA_AREA("analisis 1.5.7 mapa: Forever de verdad")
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

-- El juego de Forever (lo medido en sus tablas), solo mientras estás dentro.
local CM = C_Map
local real = {}
for _, k in ipairs({ "GetBestMapForUnit", "GetPlayerMapPosition", "GetMapPosFromWorldPos", "GetMapGroupID", "GetMapGroupMembersInfo", "GetMapLinksForMap" }) do real[k] = CM[k] end
CM.GetBestMapForUnit = function(u) if adentro then return nil end return real.GetBestMapForUnit(u) end
CM.GetPlayerMapPosition = function(m, u) if adentro then return nil end return real.GetPlayerMapPosition(m, u) end
CM.GetMapPosFromWorldPos = function(c, pos, m)
  if c and c ~= 0 and c ~= 1 and c ~= 2991 and c ~= 2997 and c ~= 30 and c ~= 489 and c ~= 529 then return nil end
  return real.GetMapPosFromWorldPos(c, pos, m)
end
CM.GetMapGroupID = function() return nil end
CM.GetMapGroupMembersInfo = function() return nil end
CM.GetMapLinksForMap = function() return {} end
C_EncounterJournal = C_EncounterJournal or {}
C_EncounterJournal.GetEncountersOnMap = function() return {} end
C_EncounterJournal.GetDungeonEntrancesForMap = function() return {} end
EJ_GetEncounterInfo = function() return nil end
local sala = ""
GetSubZoneText = function() return sala end
local teclas = {}
GetBindingKey = function(cmd) if cmd == "TOGGLEWORLDMAP" then return "M" end return nil end
SetOverrideBindingClick = function(_, _, t, b) teclas[t] = b end
SetOverrideBinding = function(_, _, t, c) teclas[t] = c end
ClearOverrideBindings = function() teclas = {} end
GetBindingAction = function(t, o) if o and teclas[t] == "AlfaMazmorraMapaTecla" then return "CLICK AlfaMazmorraMapaTecla:LeftButton" end return "" end

-- Lo que se le dice al jugador (avisos del Kit).
local avisos = {}
do
  local av = K.Aviso
  K.Aviso = function(o, ...)
    if type(o) == "table" then
      local acc = {}
      for _, a in ipairs(o.acciones or {}) do if type(a) == "table" then acc[#acc + 1] = a.texto end end
      if o.accion then acc[#acc + 1] = o.accion.texto end
      avisos[#avisos + 1] = tostring(o.titulo) .. " | " .. tostring(o.texto):gsub("\n", " / ") .. " | [" .. table.concat(acc, ", ") .. "]"
    end
    return av(o, ...)
  end
end

local function textos(marco, out, prof)
  out = out or {}
  prof = prof or 0
  if not marco or prof > 12 then return out end
  local reg = marco.GetRegions and { marco:GetRegions() } or {}
  for _, r in ipairs(reg) do
    if r.GetText and r:IsVisible() then
      local t = r:GetText()
      if type(t) == "string" and t ~= "" then
        out[#out + 1] = t .. ((r.IsTruncated and r:IsTruncated()) and "  <<CORTADO>>" or "")
      end
    end
  end
  for _, h in ipairs(marco.GetChildren and { marco:GetChildren() } or {}) do if h:IsVisible() then textos(h, out, prof + 1) end end
  return out
end

local function entrar(mapa, nombre)
  instancia, nombreInst, adentro = mapa, nombre, true
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  TIEMPO(10)
end

PASO("afuera: las entradas en el mapa y la flecha a la entrada", function()
  TIEMPO(5)
  local Pn = N.Pines
  local function n(c) local l = Pn and Pn.Lista(c) return l and #l or 0 end
  D.Lista()
  if Mz.Capa and Mz.Capa.Pintar then Mz.Capa.Pintar() end
  TIEMPO(1)
  local ne = 0 for _ in pairs(D.Entradas()) do ne = ne + 1 end
  print("== entradas guardadas en la cuenta:", ne)
  print("== ajuste maps.dungeonPins (capa «Entradas de mazmorras» del mapa):", tostring(N.Ajuste("maps.dungeonPins")))
  print("== pines «maps.dungeons» (mapa del mundo):", n("maps.dungeons"), " pines «mazmorras.entradas»:", n("mazmorras.entradas"),
    "solo minimapa:", tostring(Pn and Pn.EnMinimapa("mazmorras.entradas")))
  local caps = {}
  for _, c in ipairs(Pn and Pn.Capas() or {}) do caps[#caps + 1] = type(c) == "table" and tostring(c.nombre or c[1]) or tostring(c) end
  print("== capas de N.Pines:", table.concat(caps, ", "))
  local e = D.Entrada("deadmines")
  print("== entrada de las Minas:", e and ("%s %.1f %.1f"):format(tostring(e.map), e.x or -1, e.y or -1) or "nil", " flecha:", tostring(D.GuiarEntrada("deadmines")))
  local fe = D.Entrada("the-hall-of-thanes")
  print("== entrada del Salón (Forever):", fe and ("%s %.1f %.1f"):format(tostring(fe.map), fe.x or -1, fe.y or -1) or "nil")
end)

PASO("las Minas: al entrar", function()
  local c0 = os.clock()
  entrar(36, "Las Minas de la Muerte")
  print(("== al entrar (eventos + 10 s de relojes): %.1f ms"):format((os.clock() - c0) * 1000))
  local key = D.MazmorraActual()
  print("== mazmorra:", key, "jefes:", #(D.Jefes(key) or {}), "plano (D.PlanoDe):", tostring(D.PlanoDe(key)))
  local s = Md.Leer()
  print("== Md.Leer: dentro", s.dentro, "mapa", tostring(s.mapa), "pisos", #s.pisos, "arte", tostring(s.arte ~= nil), "x", tostring(s.x))
  for _, a in ipairs(avisos) do print("== aviso: " .. a) end
  print("== ofrece el mapa la primera vez:", tostring(Md.OfrecerPrimeraVez()))
  print("== la M abre el mapa de Alfa (teclas puestas):", tostring(Bj.TeclasPuestas()), "M ->", tostring(teclas["M"]), "Alt+M ->", tostring(teclas["ALT-M"]))
  local b = Bj.Placa()
  print("== brújula visible:", tostring(Bj.Visible()), "flecha:", tostring(b and b.Flecha:IsShown()))
  if b then for _, t in ipairs(textos(b)) do print("   brújula: " .. t) end end
  SNAP("mapa-brujula-minas", b)
end)

PASO("las Minas: la M (o «Ver el mapa») abre el mapa", function()
  local c0, kb0 = os.clock(), collectgarbage("count")
  Md.Abrir()
  print(("== abrir el mapa: %.1f ms, %.0f KB"):format((os.clock() - c0) * 1000, collectgarbage("count") - kb0))
  TIEMPO(1)
  local v = Md.Ventana()
  for _, t in ipairs(textos(v)) do print("   mapa: " .. t) end
  SNAP("mapa-minas-entrada", v)
  -- ¿qué botones se ven?
  local pl = Md.Plano()
  print("== plano: lienzo", tostring(pl.Lienzo:IsShown()), "vacío", tostring(pl.Vacio:IsShown()), "pines", #(pl.pines or {}))
end)

PASO("las Minas: vences a los dos primeros (números del juego de Forever)", function()
  local jefes = D.Jefes(D.MazmorraActual()) or {}
  -- El juego de Forever da sus propios números de encuentro (DungeonEncounter.db2: 2741, 2742…),
  -- no los de las bases (161, 162…). Sin nombre (puede llegar secreto) y sin boss1.
  for i, enc in ipairs({ 2741, 2742 }) do
    FIRE_EVENT("ENCOUNTER_START", enc, nil, 1, 5)
    FIRE_EVENT("ENCOUNTER_END", enc, nil, 1, 5, 1)
    TIEMPO(2)
  end
  local v, total = D.Cuenta(D.MazmorraActual())
  print(("== con los números de Forever y sin nombre: %d de %d vencidos"):format(v, total))
  for i = 1, 2 do
    local j = jefes[i]
    FIRE_EVENT("ENCOUNTER_START", j.encuentro, j.nombre, 1, 5)
    FIRE_EVENT("ENCOUNTER_END", j.encuentro, j.nombre, 1, 5, 1)
    TIEMPO(2)
  end
  v, total = D.Cuenta(D.MazmorraActual())
  print(("== con los números de las bases: %d de %d vencidos"):format(v, total))
  Md.Pintar()
  Bj.Pintar()
  TIEMPO(1)
  for _, t in ipairs(textos(Md.Ventana())) do print("   mapa: " .. t) end
  for _, t in ipairs(textos(Bj.Placa())) do print("   brújula: " .. t) end
  SNAP("mapa-minas-dos", Md.Ventana())
  SNAP("mapa-brujula-minas-dos", Bj.Placa())
  print("== jefes aprendidos de más en las Minas:", (function() local n = 0 for _, j in ipairs(D.Jefes(D.MazmorraActual())) do if j.aprendido then n = n + 1 end end return n end)())
end)

PASO("las Minas: el 3.º con su número de Forever y su nombre del juego; el 4.º con boss1", function()
  local key = D.MazmorraActual()
  local jefes = D.Jefes(key) or {}
  local j3, j4 = jefes[3], jefes[4]
  local v0 = D.Cuenta(key)
  FIRE_EVENT("ENCOUNTER_START", 2743, j3 and j3.nombre, 1, 5)
  FIRE_EVENT("ENCOUNTER_END", 2743, j3 and j3.nombre, 1, 5, 1)
  TIEMPO(2)
  print(("== 2743 con nombre «%s»: vencidos %d -> %d, el 3.º marcado: %s"):format(tostring(j3 and j3.nombre), v0, (D.Cuenta(key)), tostring(j3 and D.Vencido(key, j3.id) ~= nil)))
  local g0 = UnitGUID
  UnitGUID = function(u) if u == "boss1" then return "Creature-0-1-36-1-" .. tostring(j4 and j4.npc) .. "-0000000001" end return g0(u) end
  local e0 = UnitExists
  UnitExists = function(u) if u == "boss1" then return true end return e0(u) end
  v0 = D.Cuenta(key)
  FIRE_EVENT("ENCOUNTER_START", 2744, nil, 1, 5)
  TIEMPO(1)
  FIRE_EVENT("ENCOUNTER_END", 2744, nil, 1, 5, 1)
  TIEMPO(2)
  UnitGUID, UnitExists = g0, e0
  print(("== 2744 sin nombre, con boss1 = su PNJ: vencidos %d -> %d, el 4.º marcado: %s"):format(v0, (D.Cuenta(key)), tostring(j4 and D.Vencido(key, j4.id) ~= nil)))
  local jn = N.Datos(D.ID).jefesNpc or {}
  print("   jefesNpc[2744] =", tostring(jn[2744]), " j4.npc =", tostring(j4 and j4.npc), " NpcDelEncuentro(2744) =", tostring(D.NpcDelEncuentro(2744)))
  for i, j in ipairs(D.Jefes(key)) do print(("   jefe %d: id=%s enc=%s npc=%s aprendido=%s vencido=%s"):format(i, tostring(j.id), tostring(j.encuentro), tostring(j.npc), tostring(j.aprendido), tostring(D.Vencido(key, j.id) ~= nil))) end
end)

PASO("rendimiento: el mapa abierto un minuto dentro, y los eventos", function()
  -- línea base: un minuto sin el mapa ni la brújula
  local vv = Md.Ventana() if vv then vv:Cerrar() end
  N.Set(D.ID, "brujula", false) Bj.Pintar()
  collectgarbage("collect")
  local kbB, cB = collectgarbage("count"), os.clock()
  for _ = 1, 60 do TIEMPO_CORTO(1) RUN_TIMERS(1) end
  print(("== 60 s quieto SIN mapa ni brújula (base): %.1f ms, %.0f KB"):format((os.clock() - cB) * 1000, collectgarbage("count") - kbB))
  N.Set(D.ID, "brujula", true) Bj.Pintar()
  Md.Abrir()
  collectgarbage("collect")
  local kb0, c0 = collectgarbage("count"), os.clock()
  for _ = 1, 60 do TIEMPO_CORTO(1) RUN_TIMERS(1) end
  print(("== 60 s quieto con el mapa y la brújula: %.1f ms, %.0f KB"):format((os.clock() - c0) * 1000, collectgarbage("count") - kb0))
  local t, n = 0, 0
  for _ = 1, 20 do
    local c = os.clock()
    FIRE_EVENT("ZONE_CHANGED_INDOORS")
    TIEMPO_CORTO(0.6) RUN_TIMERS(2)
    t, n = t + (os.clock() - c), n + 1
  end
  print(("== un cambio de sala (ZONE_CHANGED_INDOORS + repintes): %.2f ms cada uno"):format(t / n * 1000))
  local c = os.clock()
  for _ = 1, 20 do Md.Pintar() end
  print(("== Md.Pintar (sin plano): %.2f ms"):format((os.clock() - c) / 20 * 1000))
  c = os.clock()
  for _ = 1, 20 do Bj.OlvidarPines() Bj.Pintar() end
  print(("== Bj.Pintar (sin plano): %.2f ms"):format((os.clock() - c) / 20 * 1000))
  Md.Ventana():Cerrar()
end)

PASO("el Salón de los Señores Feudales (Forever), cuenta nueva", function()
  adentro = false
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  TIEMPO(3)
  local d = N.Datos(D.ID)
  local antes = d.entradas and d.entradas["the-hall-of-thanes"]
  if d.entradas then d.entradas["the-hall-of-thanes"] = antes and { mapa = 3065, nombre = antes.nombre } or nil end
  if d.aprendidas then d.aprendidas["the-hall-of-thanes"] = nil end
  if D.OlvidarCaches then D.OlvidarCaches() end
  avisos = {}
  entrar(3065, "El Salón de los Señores Feudales")
  for _, t in ipairs(textos(Bj.Placa())) do print("   brújula (cuenta nueva): " .. t) end
  SNAP("mapa-brujula-salon", Bj.Placa())
  local key = D.MazmorraActual()
  local v, total = D.Cuenta(key)
  print("== mazmorra:", key, "jefes conocidos:", #(D.Jefes(key) or {}), "cuenta:", v, total)
  for _, a in ipairs(avisos) do print("== aviso: " .. a) end
  Md.Abrir()
  TIEMPO(1)
  for _, t in ipairs(textos(Md.Ventana())) do print("   mapa: " .. t) end
  for _, t in ipairs(textos(Bj.Placa())) do print("   brújula: " .. t) end
  print("== brújula visible:", tostring(Bj.Visible()))
  SNAP("mapa-salon", Md.Ventana())
  -- Una cuenta como la de Toxic: la entrada guardada dice 4 jefes, pero ninguno aprendido.
  d.entradas = d.entradas or {}
  d.entradas["the-hall-of-thanes"] = { mapa = 3065, nombre = "El Salón de los Señores Feudales", jefes = 4 }
  if D.OlvidarCaches then D.OlvidarCaches() end
  Bj.Pintar() Md.Pintar() TIEMPO(1)
  local v2, t2 = D.Cuenta("the-hall-of-thanes")
  print("== cuenta con entrada de 4 jefes:", v2, t2, "jefes conocidos:", #(D.Jefes("the-hall-of-thanes") or {}))
  for _, t in ipairs(textos(Bj.Placa())) do print("   brújula (cuenta con 4): " .. t) end
  Md.Ventana():Cerrar()
end)

PASO("las 30 mazmorras: ¿cuál tiene plano con lo que da el juego?", function()
  local conPlano, conJefes, total = 0, 0, 0
  local real0 = D.MazmorraActual
  for mapa, key in pairs(D.CLAVES) do
    total = total + 1
    D.MazmorraActual = function() return key end
    instancia = mapa
    local s = Md.Leer()
    if s.arte then conPlano = conPlano + 1 end
    if #(D.Jefes(key) or {}) > 0 then conJefes = conJefes + 1 end
  end
  D.MazmorraActual = real0
  print(("== de %d mazmorras: %d con plano, %d con su lista de jefes (el camino de abajo)"):format(total, conPlano, conJefes))
end)

PASO("al salir: el botón del mapa del juego y la M", function()
  instancia, adentro = 36, true
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  TIEMPO(3)
  local W = rawget(_G, "WorldMapFrame")
  if W and W.Show then W:Show() end
  Md.RevisarBotonMapa()
  local b = Md.BotonMapaJuego()
  print("== dentro, el mapa del juego ofrece «" .. tostring(b and b:GetText()) .. "»:", tostring(b and b:IsShown()))
  if W and W.Hide then W:Hide() end
  adentro = false
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  TIEMPO(3)
  print("== fuera: la M es del juego:", tostring(not Bj.TeclasPuestas()))
end)

for k, f in pairs(real) do CM[k] = f end
print("errores:", #ERRORS)
PRUEBA_FIN()
