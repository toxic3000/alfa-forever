-- Análisis 1.5.7 (seguimiento de las mazmorras): lo que el jugador ve DURANTE una vuelta.
-- Solo mide (no falla). Tres vueltas:
--   1. Las Minas de la Muerte la primera vez (grupo de 5, tanque): antes, al entrar, en cada
--      jefe, una caída del grupo, tu muerte, el botín (enlaces como los da Forever: |cnIQ2:),
--      el final y al salir.
--   2. Las Minas otra vez (reiniciada), y se salen a la mitad: ¿qué dice el seguimiento de
--      una vuelta repetida? ¿qué queda guardado de una vuelta que no termina?
--   3. El Salón de los Señores Feudales (de Forever) la primera vez: ¿qué se pierde?
-- En cada momento, una «foto» de lo que hay en pantalla o a un clic: la brújula (la placa que
-- sigue a la vista), la línea en vivo del jefe, la tarjeta de Hoy, el aviso del rastreador
-- (y si el rastreador se ve dentro), el cronómetro.
-- Con el medidor del juego: tu fila legible pero su «por segundo» en secreto (como en el juego:
-- en el WTF de Toxic, Resumen anotó dano0 = false mientras el podio sí leyó).
BANCO_MOMENTOS = true
local date0 = date
date = function(fmt, ...) if fmt == "%H" then return "16" end return date0(fmt, ...) end
local f = io.open("tools/banco/analisis156_combate-social_comun.lua", "rb") assert(loadstring(f:read("*a"), "@an156_comun.lua"))() f:close()
local S, A = SERIE, AN
PRUEBA_AREA("analisis 1.5.7 seguimiento")

-- El grupo
local NOMBRES = { player = "Lobato", party1 = "Colmillo", party2 = "Luna", party3 = "Aullido", party4 = "Garra" }
local CL = { player = "WARRIOR", party1 = "PRIEST", party2 = "MAGE", party3 = "ROGUE", party4 = "HUNTER" }
local ROL = { player = "TANK", party1 = "HEALER", party2 = "DAMAGER", party3 = "DAMAGER", party4 = "DAMAGER" }
local adentro, grupo, muerto = false, false, false
local MAPA, NOMBRE_INST = 36, "Las Minas de la Muerte"
local un0, uc0, ue0 = UnitName, UnitClass, UnitExists
UnitName = function(u) if grupo and NOMBRES[u] then return NOMBRES[u], nil end return un0(u) end
UnitClass = function(u) local c = CL[u] if c and (grupo or u == "player") then return c, c, 1 end return uc0(u) end
UnitExists = function(u) if grupo and NOMBRES[u] then return true end if u == "target" or u == "boss1" then return adentro end return ue0(u) end
UnitGroupRolesAssigned = function(u) return ROL[u] or "NONE" end
UnitIsConnected = function() return true end
UnitIsDeadOrGhost = function(u) if u == "player" then return muerto end return false end
UnitLevel = function() return 20 end
UnitIsGroupLeader = function(u) return u == "player" end
UnitGUID = function(u)
  if u == "player" then return "Player-1-00000001" end
  if NOMBRES[u] then return "Player-1-0000000" .. u:sub(-1) end
  if u == "boss1" or u == "target" then return "Creature-0-1-" .. MAPA .. "-1-" .. tostring(BOSS_NPC or 644) .. "-0000000001" end
  return nil
end
UnitHealth = function() return 4000 end
UnitHealthMax = function() return 5000 end
IsInGroup = function() return grupo end
IsInRaid = function() return false end
GetNumGroupMembers = function() return grupo and 5 or 0 end
UnitInParty = function(u) return grupo and NOMBRES[u] ~= nil end
IsInInstance = function() if adentro then return true, "party" end return false, "none" end
GetInstanceInfo = function()
  if adentro then return NOMBRE_INST, "party", 1, "Normal", 5, 0, false, MAPA, 5 end
  return "Kalimdor", "none", 0, "", 0, 0, false, 1, 0
end
CanShowResetInstances = function() return true end
-- (en el banco un global que no existe da un comodín: rawget)
rawset(_G, "INSTANCE_RESET_SUCCESS", rawget(_G, "INSTANCE_RESET_SUCCESS") or "%s has been reset.")
rawset(_G, "LOOT_ITEM_SELF", rawget(_G, "LOOT_ITEM_SELF") or "You receive loot: %s.")
rawset(_G, "LOOT_ITEM", rawget(_G, "LOOT_ITEM") or "%s receives loot: %s.")
ResetInstances = function() FIRE_EVENT("CHAT_MSG_SYSTEM", INSTANCE_RESET_SUCCESS:format(NOMBRE_INST)) end
-- El reloj del servidor sigue al de la escena (el banco lo deja fijo: el cronómetro no avanzaba).
local T0 = 1795000000
GetServerTime = function() return T0 + math.floor(NOW or 0) end
time = function(t) if t then return os.time(t) end return T0 + math.floor(NOW or 0) end

-- El medidor del juego: tu fila se lee, su «por segundo» llega en secreto.
local danoTotal = 993522 -- lo que ya llevaba la sesión «todo» al entrar (el WTF de Toxic)
C_DamageMeter = {
  IsDamageMeterAvailable = function() return true, "" end,
  GetCombatSessionFromType = function(sesion, tipo)
    local filas = {
      { name = "Lobato", isLocalPlayer = true, totalAmount = danoTotal, amountPerSecond = SECRETO and SECRETO(120) or 120, classFilename = "WARRIOR" },
      { name = "Luna", isLocalPlayer = false, totalAmount = 23040, amountPerSecond = 50, classFilename = "MAGE" },
    }
    return { combatSources = filas, maxAmount = danoTotal, totalAmount = danoTotal + 23040, durationSeconds = 30 }
  end,
  GetCombatSessionFromID = function() return { combatSources = {} } end,
  GetAvailableCombatSessions = function() return {} end,
  GetSessionDurationSeconds = function() return 30 end,
  -- lo que te tumbó (Alfa_Combate/Caida.lua)
  GetCombatSessionSourceFromType = function()
    return { combatSpells = { { spellID = 133, totalAmount = 900, isDeadly = true, creatureName = "Trituradora" } }, maxAmount = 900, totalAmount = 900 }
  end,
}

PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mz = NS_OF("Alfa_Mazmorras")
local Ru = NS_OF("Alfa_Rutas")
local D = Mz.D
local AD = rawget(_G, "AlfaDatos")
if AD and AD.Cargar then AD.Cargar() end
A.RelojFiel()
A.Contar()
local AL = rawget(_G, "AlfaLya")
if AL and AL.Mostrar then pcall(AL.Mostrar, true) end
A.Seg(60)

local key = D.Clave(36)
local jefes = key and D.Jefes(key) or {}
print(("   mazmorra %s, %d jefes (con rol: %d)"):format(tostring(key), #jefes, (function() local n = 0 for _, j in ipairs(jefes) do if j.rol then n = n + 1 end end return n end)()))

---------------------------------------------------------------------------
-- La foto: lo que se ve (o está a un clic) en este momento
---------------------------------------------------------------------------
local function txt(fs) return fs and fs.GetText and S.Limpio(fs:GetText() or "") or "" end
local function foto(etiqueta)
  print(("   [foto %s] (t=%d s)"):format(etiqueta, A.Ahora()))
  local Mzg = rawget(_G, "AlfaMazmorras")
  local ok, dn = pcall(Mzg.Dentro)
  dn = ok and dn or nil
  if dn then
    local hoy = (dn.jefe and dn.jefe.nombre) and ("Siguiente jefe: %s (%d de %d)"):format(tostring(dn.jefe.nombre), (dn.jefe.vencidos or 0) + 1, dn.jefe.total or 0) or "Ya venciste a todos sus jefes"
    print(("      Hoy (a un clic): «%s»%s | vencidos=%s total=%s seg=%s récord=%s misiones=%d faltan=%d"):format(hoy,
      (dn.faltan or 0) > 0 and (" · te faltan " .. dn.faltan) or "", tostring(dn.vencidos), tostring(dn.total), tostring(dn.seg), tostring(dn.record), #(dn.misiones or {}), dn.faltan or 0))
  else
    local tj = Mzg.Tarjeta and select(2, pcall(Mzg.Tarjeta)) or nil
    print(("      Hoy (a un clic): %s"):format(type(tj) == "table" and ("«" .. tostring(tj.titulo) .. " · " .. tostring(tj.texto) .. "»") or "nada"))
  end
  local Bj = Mz.Brujula
  if Bj then
    pcall(Bj.Pintar)
    local p = Bj.Placa and Bj.Placa()
    print(("      Brújula (siempre a la vista): %s  «%s» / «%s»"):format(Bj.Visible() and "SE VE" or "oculta", p and txt(p.Titulo) or "", p and txt(p.Texto) or ""))
  end
  local Ev = Mz.EnVivo
  local tl = Ev and Ev.Linea and Ev.Linea()
  print(("      Línea en vivo: %s  «%s»"):format((tl and tl:IsShown()) and "SE VE" or "oculta", tl and tl:IsShown() and txt(tl.Texto) or ""))
  local Rs = Ru and Ru.Rastreador
  if Rs then
    local debe = Rs.DebeVerse and Rs.DebeVerse()
    local okA, av = pcall(Rs.AvisoMazmorra)
    print(("      Rastreador: %s; su aviso de mazmorra: %s"):format(debe and "se ve" or "OCULTO (ui.instance = " .. tostring(N.Ajuste and N.Ajuste("ui.instance")) .. ")",
      (okA and type(av) == "table") and ("«" .. tostring(av.titulo) .. ": " .. S.Limpio(av.texto):gsub("\n", " / ") .. "»") or "nada"))
  end
  local Cr = Mz.Crono
  local e = Cr and Cr.Estado()
  print(("      Cronómetro: %s; esta hora %s de %s"):format(e and e.dentro and (tostring(e.dentro.seg) .. " s (solo se ve en la página)") or "sin vuelta", tostring(e and e.hora), tostring(e and e.limite)))
end

local function avisosDesde(t0, que)
  local out = {}
  for _, x in ipairs(A.avisos) do if x.t >= t0 then out[#out + 1] = ("%d s %s «%s»"):format(x.t, (x.de or "?"):gsub(":%d+$", ""), tostring(x.texto):gsub("\n", " / "):sub(1, 150)) end end
  for _, x in ipairs(A.lya) do if x.t >= t0 then out[#out + 1] = ("%d s LYA %s «%s»"):format(x.t, (x.de or "?"):gsub(":%d+$", ""), tostring(x.texto):gsub("\n", " / "):sub(1, 150)) end end
  table.sort(out)
  print(("      %s: %d"):format(que, #out))
  for _, l in ipairs(out) do print("         " .. l) end
end

local function pelea(seg)
  S.Combate(true)
  A.Seg(seg)
  S.Combate(false)
end

local function apuntar(npc)
  BOSS_NPC = npc
  FIRE_EVENT("PLAYER_TARGET_CHANGED")
  A.Seg(1)
end

local function entrar()
  local t0 = A.Ahora()
  adentro = true
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false) FIRE_EVENT("ZONE_CHANGED_NEW_AREA") FIRE_EVENT("ZONE_CHANGED")
  A.Seg(30)
  return t0
end
local function salir()
  local t0 = A.Ahora()
  adentro = false
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false) FIRE_EVENT("ZONE_CHANGED_NEW_AREA") FIRE_EVENT("ZONE_CHANGED")
  A.Seg(40)
  return t0
end

local function loot(id, nombre, iq, quien, hex)
  -- Así llegan en Forever (WTF de Toxic, historial de BotinGrupo: 100 de 100 con |cnIQ<n>:).
  local link = ("|cnIQ%d:|Hitem:%d::::::::20:1491:::::::::|h[%s]|h|r"):format(iq, id, nombre)
  if hex then link = ("|cff1eff00|Hitem:%d::::::::20:1491:::::::::|h[%s]|h|r"):format(id, nombre) end
  local t = quien and LOOT_ITEM:format(quien, link) or LOOT_ITEM_SELF:format(link)
  FIRE_EVENT("CHAT_MSG_LOOT", t, "", "", "", quien or "Lobato", "", 0, 0, "", 0, 0, quien and "Player-1-00000002" or "Player-1-00000001")
end

local function guardado(etq)
  local p = N.DatosPersonaje("mazmorras")
  local c = p.crono and p.crono[key] or nil
  local h = p.vueltas and p.vueltas[key] or nil
  local v = p.vuelta
  print(("   [guardado %s] crono=%s | historial de vueltas=%s | vuelta abierta=%s (jefes %d, objetos %s, botín %d, muertes %s, wipes %s, dano0=%s)"):format(etq,
    c and ("veces " .. tostring(c.veces) .. ", mejor " .. tostring(c.mejor) .. ", última " .. tostring(c.ultima)) or "nada",
    h and (#(h.ultimas or {}) .. " vueltas, " .. tostring(h.objetos) .. " objetos, botín " .. #(h.botin or {})) or "nada",
    v and tostring(v.key) or "no", v and #(v.jefes or {}) or 0, tostring(v and v.objetos), v and #(v.botin or {}) or 0, tostring(v and v.muertes), tostring(v and v.wipes), tostring(v and v.dano0)))
  local hist = p.historial or {}
  local grises = 0
  for _, e in ipairs(hist) do if tostring(e.link):find("|cnIQ[01]:") then grises = grises + 1 end end
  local Fm = NS_OF("Alfa_Lya").FinMazmorra
  local r = Fm and Fm.Corrida and Fm.Corrida()
  print(("      botín del grupo (historial): %d entradas, %d grises o blancas | corrida de Lya: %s"):format(#hist, grises,
    r and ("abierta, muertes " .. tostring(r.muertes) .. ", botín " .. tostring(r.botin)) or "cerrada"))
end

---------------------------------------------------------------------------
-- 1. La primera vuelta
---------------------------------------------------------------------------
PASO("1. antes de entrar", function()
  grupo = true
  FIRE_EVENT("GROUP_ROSTER_UPDATE") FIRE_EVENT("GROUP_JOINED")
  A.Seg(10)
  foto("antes de entrar")
  local Pm = Mz.ParaMi
  local function contar() local ya, luego = Pm.Cuenta(Pm.Lista(key)) return ya, luego end
  local a1, b1 = contar()
  N.Set("mazmorras", "historia", false)
  local a2, b2 = contar()
  N.Set("mazmorras", "historia", true)
  print(("   «Para ti» (ParaMi) la primera vez: con modo historia (de fábrica) %d mejoras + %d para luego; sin él %d + %d"):format(a1, b1, a2, b2))
end)

local t1
PASO("1. entrar a las Minas (primera vez)", function()
  t1 = entrar()
  avisosDesde(t1, "avisos y globos al entrar")
  foto("recién entrado")
end)

PASO("1. los jefes (con una caída del grupo en el 2 y tu muerte)", function()
  local marcas, lyaJefe = 0, 0
  for i, j in ipairs(jefes) do
    if not j.rol then
      local tj = A.Ahora()
      local npc = tonumber(j.npc) or (640 + i)
      pelea(15)
      A.Seg(20)
      apuntar(npc)
      local enc = tonumber(j.encuentro) or (900 + i)
      if i == 2 then
        FIRE_EVENT("ENCOUNTER_START", enc, j.nombre or "Jefe", 1, 5)
        pelea(30)
        muerto = true
        FIRE_EVENT("PLAYER_DEAD")
        FIRE_EVENT("ENCOUNTER_END", enc, j.nombre or "Jefe", 1, 5, 0)
        A.Seg(30)
        muerto = false
        FIRE_EVENT("PLAYER_ALIVE") FIRE_EVENT("PLAYER_UNGHOST")
        A.Seg(30)
        apuntar(npc)
        if i == 2 then foto("tras la caída del grupo, apuntando al jefe 2") end
      end
      FIRE_EVENT("ENCOUNTER_START", enc, j.nombre or "Jefe", 1, 5)
      pelea(40)
      FIRE_EVENT("ENCOUNTER_END", enc, j.nombre or "Jefe", 1, 5, 1)
      FIRE_EVENT("BOSS_KILL", enc, j.nombre or "Jefe")
      A.Seg(3)
      loot(5191 + i, "Cosa verde " .. i, 2)
      if i == 1 then
        local v = N.DatosPersonaje("mazmorras").vuelta or {}
        print(("   botín con enlace de Forever (|cnIQ2:): objetos de la vuelta=%s, verdes=%d"):format(tostring(v.objetos), #(v.botin or {})))
        loot(6000, "Cosa verde con color viejo", 2, nil, true)
        v = N.DatosPersonaje("mazmorras").vuelta or {}
        print(("   el mismo con color viejo (|cff1eff00): objetos de la vuelta=%s, verdes=%d"):format(tostring(v.objetos), #(v.botin or {})))
      end
      loot(2589, "Lino", 1)
      loot(1697, "Diente gris", 0, "Luna")
      A.Seg(20)
      for _, x in ipairs(A.avisos) do if x.t >= tj and tostring(x.texto):find("Marcas para", 1, true) then marcas = marcas + 1 end end
      for _, x in ipairs(A.lya) do if x.t >= tj and (x.id == "mazmorras.jefe") then lyaJefe = lyaJefe + 1 end end
      if i == 1 or i == 3 then foto("después del jefe " .. i) end
    end
  end
  print(("   vuelta 1: avisos «Marcas para X» = %d, consejos de Lya ante un jefe = %d"):format(marcas, lyaJefe))
  avisosDesde(t1 + 30, "avisos y globos durante la vuelta 1")
  local Rs = Mz.ResumenVuelta
  local m = Rs and Rs.Marco()
  print(("   tarjeta del final: %s"):format(m and m:IsShown() and "SE VE" or "no se ve"))
  if m and m:IsShown() then for _, t in ipairs(S.Textos(m)) do print("      | " .. t) end end
  guardado("al terminar la vuelta 1")
end)

PASO("1. salir", function()
  local t0 = salir()
  avisosDesde(t0, "avisos y globos al salir")
  guardado("afuera")
end)

---------------------------------------------------------------------------
-- 2. Otra vez (reiniciada), y se salen a la mitad
---------------------------------------------------------------------------
local t2
PASO("2. reiniciar y volver a entrar", function()
  ResetInstances()
  A.Seg(60 * 35) -- media hora larga: el cronómetro empieza otra vuelta
  t2 = entrar()
  avisosDesde(t2, "avisos y globos al entrar (vuelta 2)")
  foto("recién entrado (vuelta 2)")
end)

PASO("2. tres jefes y se van", function()
  local marcas, lyaJefe = 0, 0
  local n = 0
  for i, j in ipairs(jefes) do
    if not j.rol and n < 3 then
      n = n + 1
      local tj = A.Ahora()
      local npc = tonumber(j.npc) or (640 + i)
      pelea(15)
      apuntar(npc)
      local enc = tonumber(j.encuentro) or (900 + i)
      FIRE_EVENT("ENCOUNTER_START", enc, j.nombre or "Jefe", 1, 5)
      pelea(40)
      FIRE_EVENT("ENCOUNTER_END", enc, j.nombre or "Jefe", 1, 5, 1)
      A.Seg(20)
      for _, x in ipairs(A.avisos) do if x.t >= tj and tostring(x.texto):find("Marcas para", 1, true) then marcas = marcas + 1 end end
      for _, x in ipairs(A.lya) do if x.t >= tj and (x.id == "mazmorras.jefe") then lyaJefe = lyaJefe + 1 end end
      if n == 1 then foto("vuelta 2, después del jefe 1") end
    end
  end
  print(("   vuelta 2: avisos «Marcas para X» = %d, consejos de Lya ante un jefe = %d"):format(marcas, lyaJefe))
  guardado("vuelta 2 a la mitad")
  local t0 = salir()
  avisosDesde(t0, "avisos y globos al salir a la mitad")
  A.Seg(60 * 40)
  guardado("40 min después de salir a la mitad")
end)

---------------------------------------------------------------------------
-- 3. Una de Forever, la primera vez
---------------------------------------------------------------------------
PASO("3. el Salón de los Señores Feudales (Forever), la primera vez", function()
  MAPA, NOMBRE_INST = 3065, "El Salón de los Señores Feudales"
  key = D.Clave(3065)
  local t0 = entrar()
  avisosDesde(t0, "avisos al entrar (Forever)")
  foto("Forever, recién entrado")
  local enc = { { 3001, 261306 }, { 3002, 261311 }, { 3003, 261319 }, { 3004, 261320 } }
  for i, x in ipairs(enc) do
    pelea(15)
    apuntar(x[2])
    FIRE_EVENT("ENCOUNTER_START", x[1], "Señor " .. i, 1, 5)
    pelea(40)
    FIRE_EVENT("ENCOUNTER_END", x[1], "Señor " .. i, 1, 5, 1)
    A.Seg(20)
    if i == 2 or i == 4 then foto("Forever, después del jefe " .. i) end
  end
  avisosDesde(t0 + 30, "avisos durante la vuelta de Forever")
  guardado("Forever, tras vencer a los 4")
  local t3 = salir()
  avisosDesde(t3, "avisos al salir (Forever)")
  local a = D.AprendidasLeer(key)
  print(("   aprendido: total=%s final=%s"):format(tostring(a.total), tostring(a.final)))
end)

PASO("3b. el Salón otra vez (ya aprendido)", function()
  ResetInstances()
  A.Seg(60 * 35)
  local t0 = entrar()
  avisosDesde(t0, "avisos al entrar (Forever, 2.ª vez)")
  foto("Forever 2.ª vez, recién entrado")
  local enc = { { 3001, 261306 }, { 3002, 261311 }, { 3003, 261319 }, { 3004, 261320 } }
  for i, x in ipairs(enc) do
    pelea(15)
    apuntar(x[2])
    if i == 1 then foto("Forever 2.ª vez, apuntando al jefe 1") end
    FIRE_EVENT("ENCOUNTER_START", x[1], "Señor " .. i, 1, 5)
    pelea(40)
    FIRE_EVENT("ENCOUNTER_END", x[1], "Señor " .. i, 1, 5, 1)
    A.Seg(20)
  end
  local Rs = Mz.ResumenVuelta
  local m = Rs and Rs.Marco()
  print(("   tarjeta del final (Forever 2.ª vez): %s"):format(m and m:IsShown() and "SE VE" or "no se ve"))
  if m and m:IsShown() then for _, t in ipairs(S.Textos(m)) do print("      | " .. t) end end
  guardado("Forever 2.ª vez")
  salir()
end)

PASO("cuánto cuesta leer el seguimiento (para un rastreador que se repinte)", function()
  MAPA, NOMBRE_INST = 36, "Las Minas de la Muerte"
  key = D.Clave(36)
  entrar()
  local Mzg = rawget(_G, "AlfaMazmorras")
  collectgarbage("collect")
  local k0, c0 = collectgarbage("count"), os.clock()
  for _ = 1, 50 do pcall(Mzg.Dentro) end
  local ms, kb = (os.clock() - c0) * 1000 / 50, (collectgarbage("count") - k0) / 50
  print(("   AlfaMazmorras.Dentro(): %.2f ms y %.1f KB por llamada (50 llamadas)"):format(ms, kb))
  collectgarbage("collect")
  k0, c0 = collectgarbage("count"), os.clock()
  for _ = 1, 50 do pcall(Mz.Brujula.Pintar) end
  ms, kb = (os.clock() - c0) * 1000 / 50, (collectgarbage("count") - k0) / 50
  print(("   Brujula.Pintar(): %.2f ms y %.1f KB por llamada (50 llamadas)"):format(ms, kb))
  collectgarbage("collect")
  k0, c0 = collectgarbage("count"), os.clock()
  for _ = 1, 50 do pcall(D.Cuenta, key) end
  ms, kb = (os.clock() - c0) * 1000 / 50, (collectgarbage("count") - k0) / 50
  print(("   D.Cuenta(): %.3f ms y %.2f KB por llamada"):format(ms, kb))
  salir()
end)

print(("   errores de Lua: %d, bloqueos: %d"):format(#ERRORS, #S.bloqueos))
for i = 1, math.min(5, #ERRORS) do print("      " .. tostring(ERRORS[i]):sub(1, 300)) end
PRUEBA_FIN()
