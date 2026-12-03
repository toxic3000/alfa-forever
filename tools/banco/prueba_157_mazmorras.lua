-- Prueba de la 1.5.7: mazmorras, la vuelta (equipo 3, docs/notas-1.5.7/vuelta.md).
--
-- Qué reportó el jugador y qué se revisa aquí (análisis: docs/notas-1.5.7/analisis-seguimiento.md):
--   P1  «La segunda vez que entro, la brújula dice "¡Ya cayeron todos los jefes!" desde la puerta»:
--       entrar dos veces y que la brújula, Hoy y la tarjeta de entrada cuenten desde 0.
--   P3  «La tarjeta del final dice 1 objeto y me tocaron 7 verdes»: el botín de Forever (|cnIQ2:).
--   P4  «Me fui a la mitad y no quedó nada»: toda vuelta queda en «Tus vueltas».
--   P5  La primera vez en una de Forever: nada de «¡Ya cayeron todos!» sin pelear, y la línea en vivo
--       se calla si no tiene nada que decir (antes: «Sin consejos para este jefe…»).
--   P6  «Tu daño» en la tarjeta aunque el «por segundo» del medidor llegue secreto.
--   P7  Una caída del grupo, un solo aviso (con lo que te tumbó); las marcas, una vez por vuelta.
--   P8  La sonda: lo que el juego dice de tu copia, en /alfa mazmorras estado.
--   P9  «Para ti» en modo historia, sin nombres: «2 mejoras para ti de jefes por descubrir».
--   H4  Los números de encuentro del juego de Forever (2741…): nada de jefes fantasma.
--   H5  La entrada de una de Forever se comparte con la manada (Red g, tipo e).
-- Debe fallar con la 1.5.6 (python -I tools/falla_antes.py prueba_157_mazmorras.lua).
BANCO_MOMENTOS = true
local date0 = date
date = function(fmt, ...) if fmt == "%H" then return "16" end return date0(fmt, ...) end
local f = io.open("tools/banco/analisis156_combate-social_comun.lua", "rb") assert(loadstring(f:read("*a"), "@an156_comun.lua"))() f:close()
local S, A = SERIE, AN
PRUEBA_AREA("1.5.7 mazmorras")

---------------------------------------------------------------------------
-- El juego: un grupo de 5 (tú tanque), dentro o fuera de una mazmorra
---------------------------------------------------------------------------
local NOMBRES = { player = "Lobato", party1 = "Colmillo", party2 = "Luna", party3 = "Aullido", party4 = "Garra" }
local CL = { player = "WARRIOR", party1 = "PRIEST", party2 = "MAGE", party3 = "ROGUE", party4 = "HUNTER" }
local ROL = { player = "TANK", party1 = "HEALER", party2 = "DAMAGER", party3 = "DAMAGER", party4 = "DAMAGER" }
local adentro, grupo, muerto, sinBoss = false, false, false, false
local MAPA, NOMBRE_INST, ZONA = 36, "Las Minas de la Muerte", 1
local un0, uc0, ue0 = UnitName, UnitClass, UnitExists
UnitName = function(u) if grupo and NOMBRES[u] then return NOMBRES[u], nil end return un0(u) end
UnitClass = function(u) local c = CL[u] if c and (grupo or u == "player") then return c, c, 1 end return uc0(u) end
UnitExists = function(u)
  if grupo and NOMBRES[u] then return true end
  if u == "boss1" then return adentro and not sinBoss end
  if u == "target" then return adentro end
  return ue0(u)
end
UnitGroupRolesAssigned = function(u) return ROL[u] or "NONE" end
UnitIsConnected = function() return true end
UnitIsDeadOrGhost = function(u) if u == "player" then return muerto end return false end
UnitLevel = function() return 20 end
UnitIsGroupLeader = function(u) return u == "player" end
UnitGUID = function(u)
  if u == "player" then return "Player-1-00000001" end
  if NOMBRES[u] then return "Player-1-0000000" .. u:sub(-1) end
  if (u == "boss1" and not sinBoss) or u == "target" then
    return "Creature-0-1-" .. MAPA .. "-" .. ZONA .. "-" .. tostring(BOSS_NPC or 644) .. "-0000000001"
  end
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
rawset(_G, "INSTANCE_RESET_SUCCESS", rawget(_G, "INSTANCE_RESET_SUCCESS") or "%s has been reset.")
rawset(_G, "LOOT_ITEM_SELF", rawget(_G, "LOOT_ITEM_SELF") or "You receive loot: %s.")
rawset(_G, "LOOT_ITEM", rawget(_G, "LOOT_ITEM") or "%s receives loot: %s.")
local caidosJuego = {}
ResetInstances = function() caidosJuego = {} FIRE_EVENT("CHAT_MSG_SYSTEM", INSTANCE_RESET_SUCCESS:format(NOMBRE_INST)) end
local T0 = 1795000000
GetServerTime = function() return T0 + math.floor(NOW or 0) end
time = function(t) if t then return os.time(t) end return T0 + math.floor(NOW or 0) end

-- El medidor del juego: tu fila se lee, su «por segundo» llega en secreto (como en el WTF de Toxic).
local danoTotal = 993522
C_DamageMeter = {
  IsDamageMeterAvailable = function() return true, "" end,
  GetCombatSessionFromType = function()
    local filas = {
      { name = "Lobato", isLocalPlayer = true, totalAmount = danoTotal, amountPerSecond = SECRETO and SECRETO(120) or 120, classFilename = "WARRIOR" },
      { name = "Luna", isLocalPlayer = false, totalAmount = 23040, amountPerSecond = 50, classFilename = "MAGE" },
    }
    return { combatSources = filas, maxAmount = danoTotal, totalAmount = danoTotal + 23040, durationSeconds = 30 }
  end,
  GetCombatSessionFromID = function() return { combatSources = {} } end,
  GetAvailableCombatSessions = function() return {} end,
  GetSessionDurationSeconds = function() return 30 end,
  GetCombatSessionSourceFromType = function()
    return { combatSpells = { { spellID = 133, totalAmount = 900, isDeadly = true, creatureName = "Trituradora" } }, maxAmount = 900, totalAmount = 900 }
  end,
}
-- P8: lo que el juego dice de tu copia (solo lectura).
C_RaidLocks = { IsEncounterComplete = function(mapa, enc) return caidosJuego[enc] == true end }
GetInstanceLockTimeRemaining = function() local n = 0 for _ in pairs(caidosJuego) do n = n + 1 end return 3600, false, 7, n end
GetInstanceLockTimeRemainingEncounter = function(i) return "Jefe " .. i, "", false, false end

PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mz = NS_OF("Alfa_Mazmorras")
local D, V = Mz.D, Mz.V
local Vu = Mz.Vuelta
local AD = rawget(_G, "AlfaDatos")
if AD and AD.Cargar then AD.Cargar() end
A.RelojFiel()
A.Contar()
local AL = rawget(_G, "AlfaLya")
if AL and AL.Mostrar then pcall(AL.Mostrar, true) end
A.Seg(60)

local KEY = D.Clave(36)
local jefes = {}
for _, j in ipairs(D.Jefes(KEY) or {}) do if not j.rol then jefes[#jefes + 1] = j end end
-- Los números de encuentro que da el juego de Forever para cada jefe de las Minas (2741…).
local juego = {}
local jm = AD and AD.JefesMazmorra and AD.JefesMazmorra(36) or nil
for i = 1, #jefes do juego[i] = (jm and jm[i] and jm[i].principal) or (2740 + i) end

local function pelea(seg) S.Combate(true) A.Seg(seg) S.Combate(false) end
local function apuntar(npc) BOSS_NPC = npc FIRE_EVENT("PLAYER_TARGET_CHANGED") A.Seg(1) end
local function entrar()
  local t0 = A.Ahora()
  FIRE_EVENT("PLAYER_LEAVING_WORLD") -- (aún afuera, como en el juego)
  adentro = true
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false) FIRE_EVENT("ZONE_CHANGED_NEW_AREA") FIRE_EVENT("ZONE_CHANGED")
  A.Seg(30)
  return t0
end
local function salir()
  local t0 = A.Ahora()
  FIRE_EVENT("PLAYER_LEAVING_WORLD") -- (aún dentro, como en el juego)
  adentro = false
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false) FIRE_EVENT("ZONE_CHANGED_NEW_AREA") FIRE_EVENT("ZONE_CHANGED")
  A.Seg(40)
  return t0
end
-- Así llegan en Forever (WTF de Toxic: 100 de 100 con |cnIQ<n>:).
local function loot(id, nombre, iq, quien)
  local link = ("|cnIQ%d:|Hitem:%d::::::::20:1491:::::::::|h[%s]|h|r"):format(iq, id, nombre)
  local t = quien and LOOT_ITEM:format(quien, link) or LOOT_ITEM_SELF:format(link)
  FIRE_EVENT("CHAT_MSG_LOOT", t, "", "", "", quien or "Lobato", "", 0, 0, "", 0, 0, quien and "Player-1-00000002" or "Player-1-00000001")
end
local function vencer(enc, nombre, npc)
  if npc then apuntar(npc) end
  FIRE_EVENT("ENCOUNTER_START", enc, nombre or "Jefe", 1, 5)
  pelea(30)
  FIRE_EVENT("ENCOUNTER_END", enc, nombre or "Jefe", 1, 5, 1)
  FIRE_EVENT("BOSS_KILL", enc, nombre or "Jefe")
  caidosJuego[enc] = true
  A.Seg(4)
end
local function avisos(desde, trozo)
  local out = {}
  for _, x in ipairs(A.avisos) do if x.t >= desde and (not trozo or tostring(x.texto):find(trozo, 1, true)) then out[#out + 1] = x end end
  for _, x in ipairs(A.lya) do if x.t >= desde and (not trozo or tostring(x.texto):find(trozo, 1, true)) then out[#out + 1] = x end end
  return out
end
local function txt(fs) return fs and fs.GetText and S.Limpio(fs:GetText() or "") or "" end

---------------------------------------------------------------------------
PASO("P3: un solo lector de enlaces entiende los de Forever (|cnIQ2:)", function()
  REVISA(type(N.Enlace) == "function" and type(N.IdDeEnlace) == "function", "no hay N.Enlace / N.IdDeEnlace (Alfa_Nucleo/Enlaces.lua)")
  if not N.Enlace then return end
  local link, id, q = N.Enlace("Recibes botín: |cnIQ2:|Hitem:5192::::::::20:1491|h[Hacha]|h|r.")
  REVISA(link == "|cnIQ2:|Hitem:5192::::::::20:1491|h[Hacha]|h|r" and id == 5192 and q == 2, "el enlace de Forever no se lee: " .. tostring(link) .. " " .. tostring(id) .. " " .. tostring(q))
  local id2, _, q2 = N.IdDeEnlace("x |cff0070dd|Hitem:6000::::|h[Capa]|h|r y más")
  REVISA(id2 == 6000 and q2 == 3, "el enlace de siempre ya no se lee")
  local partes = {}
  local t = N.CambiarEnlaces("a |cnIQ0:|Hitem:1::|h[Uno]|h|r b |cff1eff00|Hitem:2::|h[Dos]|h|r", function(l, i) partes[#partes + 1] = i return "#" end)
  REVISA(t == "a # b #" and partes[1] == 1 and partes[2] == 2, "N.CambiarEnlaces no cambia los dos: " .. tostring(t))
end)

---------------------------------------------------------------------------
local t1
PASO("vuelta 1 en las Minas: botín de Forever, una caída, tu daño", function()
  grupo = true
  FIRE_EVENT("GROUP_ROSTER_UPDATE") FIRE_EVENT("GROUP_JOINED")
  A.Seg(10)
  t1 = entrar()
  for i, j in ipairs(jefes) do
    pelea(15)
    if i == 2 then
      apuntar(j.npc)
      FIRE_EVENT("ENCOUNTER_START", j.encuentro, j.nombre or "Jefe", 1, 5)
      pelea(20)
      muerto = true
      FIRE_EVENT("PLAYER_DEAD")
      FIRE_EVENT("ENCOUNTER_END", j.encuentro, j.nombre or "Jefe", 1, 5, 0)
      A.Seg(30)
      muerto = false
      FIRE_EVENT("PLAYER_ALIVE") FIRE_EVENT("PLAYER_UNGHOST")
      A.Seg(30)
    end
    danoTotal = danoTotal + 6000
    vencer(j.encuentro, j.nombre, j.npc)
    loot(5191 + i, "Cosa verde " .. i, 2)
    loot(2589, "Lino", 1)
    loot(1697, "Diente gris", 0, "Luna")
    A.Seg(15)
  end
  -- P3: la tarjeta del final cuenta todo lo tuyo (2 por jefe) y enseña tus verdes.
  local Rs = Mz.ResumenVuelta
  local m = Rs and Rs.Marco()
  local todo = m and m:IsShown() and table.concat(S.Textos(m), " | ") or ""
  REVISA(todo:find("¡Completaste", 1, true), "no salió la tarjeta del final: " .. todo)
  REVISA(todo:find(tostring(2 * #jefes), 1, true), "la tarjeta no cuenta tu botín de Forever (" .. 2 * #jefes .. " objetos): " .. todo)
  local verdes = 0
  for _, b in ipairs(m and m.Botin and m.Botin.iconos or {}) do if b:IsShown() then verdes = verdes + 1 end end
  REVISA(verdes >= 6, "la tarjeta no enseña los íconos de tus verdes: " .. verdes)
  -- P6: tu daño, aunque el «por segundo» llegue secreto (42 000 de esta vuelta).
  REVISA(todo:find("Tu daño", 1, true) and todo:find("42", 1, true), "la tarjeta no dice tu daño de esta vuelta: " .. todo)
  -- P3: el botín del grupo no guarda grises ni blancos.
  local Hb = Mz.Historial
  local malos = 0
  for _, e in ipairs(Hb and Hb.Lista() or {}) do if tostring(e.link):find("|cnIQ[01]:") then malos = malos + 1 end end
  REVISA(Hb and #Hb.Lista() > 0 and malos == 0, "el botín del grupo guarda grises o blancos: " .. malos)
  -- Lya: lo mejor que sacaste, aunque el enlace sea de Forever.
  local Fm = NS_OF("Alfa_Lya").FinMazmorra
  local r = Fm and Fm.Corrida and Fm.Corrida()
  REVISA(r and tostring(r.botin):find("|cnIQ2:", 1, true), "Lya no lee lo mejor que sacaste con el enlace de Forever: " .. tostring(r and r.botin))
  -- P7: la caída del grupo con tu muerte = un solo aviso, con lo que te tumbó.
  local caidas = avisos(t1, "Cayeron ante")
  local tumbo = avisos(t1, "Lo que te tumbó")
  REVISA(#caidas == 1 and #tumbo == 0, ("la caída sacó %d avisos de «Cayeron ante» y %d de «Lo que te tumbó» (debe ser uno)"):format(#caidas, #tumbo))
  REVISA(caidas[1] and tostring(caidas[1].texto):find("Te tumbó", 1, true), "el aviso de la caída no dice lo que te tumbó")
  -- P7: las marcas, una vez en la vuelta (antes: una por jefe).
  local marcas = #avisos(t1, "Marcas para")
  REVISA(marcas == 1, "las marcas salieron " .. marcas .. " veces en la vuelta (una basta)")
end)

---------------------------------------------------------------------------
local t2
PASO("P1: la segunda vuelta cuenta desde cero (brújula, Hoy y la tarjeta de entrada)", function()
  salir()
  ResetInstances()
  A.Seg(60 * 35)
  t2 = entrar()
  local dn = AlfaMazmorras.Dentro()
  REVISA(dn and dn.vencidos == 0 and dn.jefe and dn.jefe.n == 1, "Hoy no empieza en el jefe 1 con 0 vencidos: " ..
    tostring(dn and dn.vencidos) .. " / " .. tostring(dn and dn.jefe and dn.jefe.n))
  REVISA((D.Cuenta(KEY)) == 0, "D.Cuenta dentro no es la de esta vuelta: " .. tostring((D.Cuenta(KEY))))
  local entrada = avisos(t2, "Entraste a")
  local te = entrada[1] and tostring(entrada[1].texto) or ""
  REVISA(entrada[1] and not te:find(#jefes .. " vencidos", 1, true), "la tarjeta de entrada dice que ya cayeron todos: " .. te)
  REVISA(te:find("2", 1, true), "la tarjeta de entrada no dice que es tu vuelta 2: " .. te)
  local Bj = Mz.Brujula
  local b = Bj and Bj.Leer and Bj.Leer() or nil
  REVISA(b and b.vencidos == 0 and not tostring(b.texto):find("Ya cayeron todos", 1, true), "la brújula no cuenta desde 0: " ..
    tostring(b and b.vencidos) .. " «" .. tostring(b and b.texto) .. "»")
  -- Las marcas vuelven en esta vuelta.
  apuntar(jefes[1].npc)
  REVISA(#avisos(t2, "Marcas para") == 1, "en la vuelta 2 no salieron las marcas")
end)

PASO("P4: salir a la mitad: la vuelta queda en «Tus vueltas»", function()
  for i = 1, 3 do vencer(jefes[i].encuentro, jefes[i].nombre, jefes[i].npc) end
  salir()
  A.Seg(60 * 40)
  local h = Vu and Vu.Historial(KEY) or {}
  local u = h[1]
  REVISA(u and u.motivo == "aMedias" and u.vencidos == 3, "la vuelta a medias no quedó guardada: " .. tostring(u and u.motivo) .. " " .. tostring(u and u.vencidos))
  local Rs = Mz.ResumenVuelta
  local titulo, texto
  if Rs and Rs.LineaVuelta then titulo, texto = Rs.LineaVuelta(u) end
  REVISA(texto and texto:find("3 de " .. #jefes, 1, true) and texto:find("a medias", 1, true), "«Tus vueltas» no la dice: " .. tostring(titulo) .. " / " .. tostring(texto))
  REVISA(#h == 2 and h[2].motivo == "completa", "la vuelta completa de antes no quedó en «Tus vueltas»")
  REVISA(Vu and Vu.Actual() == nil, "la vuelta a medias se quedó abierta")
  -- En la página de la mazmorra: «Tus vueltas» y, en sus jefes, cuántas veces los venciste.
  V.AbrirMazmorra(KEY, "resumen")
  TIEMPO_CORTO(1)
  local o = Alfa.UI and Alfa.UI.Options and Alfa.UI.Options.frame
  local todo = o and table.concat(S.Textos(o), " | ") or ""
  REVISA(todo:find("Tus vueltas", 1, true) and todo:find("a medias", 1, true), "la página no enseña «Tus vueltas»: " .. todo:sub(1, 300))
  V.AbrirMazmorra(KEY, "jefes")
  TIEMPO_CORTO(1)
  todo = o and table.concat(S.Textos(o), " | ") or ""
  REVISA(todo:find("Lo venciste", 1, true), "la pestaña Jefes no dice cuántas veces venciste a cada jefe")
  if o then o:Hide() end
end)

---------------------------------------------------------------------------
PASO("H4: los números de encuentro del juego de Forever, sin jefes fantasma", function()
  -- Una cuenta de antes con un fantasma guardado (el 5.º con el número del juego).
  local j5 = jefes[5]
  local ap = D.Aprendidas(KEY)
  ap.jefes[juego[5]] = { npc = j5.npc, orden = 9, f = 1, t = 1 }
  local p = N.DatosPersonaje(D.ID)
  p.jefes[KEY] = p.jefes[KEY] or {}
  p.jefes[KEY][j5.id] = nil
  p.jefes[KEY]["e" .. juego[5]] = { t = 1, por = "jefe" }
  D.OlvidarCaches()
  local n = 0
  for _, j in ipairs(D.Jefes(KEY)) do if not j.rol then n = n + 1 end end
  REVISA(n == #jefes, "el fantasma de antes sale como un jefe más: " .. n .. " de " .. #jefes)
  if D.JuntarFantasmas then D.JuntarFantasmas(true) end
  REVISA(D.VencidoSiempre and D.VencidoSiempre(KEY, j5.id), "lo vencido del fantasma no pasó al jefe de verdad")
  REVISA(ap.jefes[juego[5]] == nil, "el fantasma sigue en lo aprendido")
  -- Otra copia (sin el aviso del reinicio: lo reinició quien dirige el grupo).
  ZONA = 2
  caidosJuego = {}
  entrar()
  apuntar(jefes[1].npc)
  REVISA(D.Cuenta(KEY) == 0, "en otra copia de la instancia la vuelta no empezó de cero: " .. tostring((D.Cuenta(KEY))))
  -- Con boss1: su PNJ dice qué jefe es.
  BOSS_NPC = jefes[1].npc
  vencer(juego[1], nil, nil)
  -- Sin boss1 ni nombre: los datos dicen qué jefe es ese número (equipo de datos).
  sinBoss = true
  BOSS_NPC = nil
  vencer(juego[2], nil, nil)
  sinBoss = false
  n = 0
  for _, j in ipairs(D.Jefes(KEY)) do if not j.rol then n = n + 1 end end
  REVISA(n == #jefes, "con los números del juego aparecen jefes fantasma: " .. n .. " de " .. #jefes)
  REVISA(Vu and Vu.Vencido(KEY, jefes[1].id) and Vu.Vencido(KEY, jefes[2].id), "con los números del juego no se marcan los jefes que cayeron")
  REVISA((D.Cuenta(KEY)) == 2, "la cuenta con los números del juego: " .. tostring((D.Cuenta(KEY))) .. " de " .. #jefes)
end)

PASO("P8: la sonda dice lo que el juego sabe de tu copia", function()
  REVISA(Vu and Vu.SondaDe, "no hay sonda de la copia")
  if not (Vu and Vu.SondaDe) then return end
  A.Seg(5)
  local s = Vu.SondaDe(KEY)
  REVISA(s and (s.si or 0) >= 1 and (s.no or 0) == 0, "la sonda no comparó lo del juego con lo que cayó: " .. tostring(s and s.si) .. "/" .. tostring(s and s.no))
  local dicho = {}
  local imp = N.Imprimir
  N.Imprimir = function(t) dicho[#dicho + 1] = tostring(t) end
  local ok = pcall(SlashCmdList.ALFA, "mazmorras estado")
  N.Imprimir = imp
  REVISA(ok, "/alfa mazmorras estado falló")
  local todo = table.concat(dicho, " | ")
  REVISA(todo:find("dice el juego", 1, true), "/alfa mazmorras estado no dice lo del juego: " .. todo)
  salir()
  ZONA = 1
end)

---------------------------------------------------------------------------
-- Una de Forever sin nada en los datos (como una cuenta nueva con la 1.5.6)
---------------------------------------------------------------------------
local FOREVER = { { 3493, 261306 }, { 3495, 261311 }, { 3494, 261319 }, { 3496, 261320 } }
local mz0, jm0, ej0 = AD and AD.Mazmorra, AD and AD.JefesMazmorra, AD and AD.EncuentroJuego
local function sinDatosSalon(si)
  if not AD then return end
  if si then
    AD.Mazmorra = function(id, ...)
      local m = mz0(id, ...)
      if (id == 3065 or id == "the-hall-of-thanes") and type(m) == "table" then
        local c = {}
        for k, v in pairs(m) do c[k] = v end
        c.jefes = {}
        return c
      end
      return m
    end
    if jm0 then AD.JefesMazmorra = function(id, ...) if id == 3065 or id == "the-hall-of-thanes" then return {}, nil end return jm0(id, ...) end end
    if ej0 then AD.EncuentroJuego = function(id, ...) local e = ej0(id, ...) if type(e) == "table" and e.mapa == 3065 then return nil end return e end end
  else
    AD.Mazmorra, AD.JefesMazmorra, AD.EncuentroJuego = mz0, jm0, ej0
  end
  D.OlvidarCaches()
end

local t3
PASO("P5 y H5: la primera vez en una de Forever, nada de «¡Ya cayeron todos!»", function()
  sinDatosSalon(true)
  MAPA, NOMBRE_INST = 3065, "El Salón de los Señores Feudales"
  local KF = D.Clave(3065)
  local compartido = {}
  local Ap = N.Aprende
  local comp0 = Ap and Ap.Compartir
  if Ap then Ap.Compartir = function(tipo, id, dato) compartido[#compartido + 1] = { tipo, id, dato } return comp0(tipo, id, dato) end end
  t3 = entrar()
  local dn = AlfaMazmorras.Dentro()
  REVISA(dn and dn.aprendiendo and not dn.jefe, "Hoy, sin saber sus jefes, no dice que Alfa los aprende")
  local entrada = avisos(t3, "Entraste a")
  REVISA(entrada[1] and tostring(entrada[1].texto):find("aprende", 1, true), "la tarjeta de entrada no dice que Alfa aprende sus jefes")
  -- La línea en vivo se calla si no tiene nada que decir.
  apuntar(FOREVER[1][2])
  local Ev = Mz.EnVivo
  local tl = Ev and Ev.Linea and Ev.Linea()
  REVISA(not (tl and tl:IsShown() and txt(tl.Texto):find("Sin consejos", 1, true)), "la línea en vivo dice «Sin consejos…» en vez de callarse")
  for i = 1, 2 do vencer(FOREVER[i][1], "Señor " .. i, FOREVER[i][2]) end
  dn = AlfaMazmorras.Dentro()
  REVISA(dn and dn.aprendiendo and (dn.vencidos or 0) == 2, "tras 2 jefes, Hoy no dice que Alfa los aprende: " .. tostring(dn and dn.vencidos))
  local Bj = Mz.Brujula
  local b = Bj and Bj.Leer and Bj.Leer() or nil
  REVISA(not (b and tostring(b.texto):find("Ya cayeron todos", 1, true)), "la brújula dice «¡Ya cayeron todos!» tras 2 jefes de Forever")
  for i = 3, 4 do vencer(FOREVER[i][1], "Señor " .. i, FOREVER[i][2]) end
  -- H5: la entrada se aprendió y se comparte con la manada.
  local e = D.AprendidasLeer(KF).entrada
  local hubo = false
  for _, c in ipairs(compartido) do if c[1] == "e" and c[2] == 3065 then hubo = true end end
  REVISA(type(e) == "table" and hubo, "la entrada de la de Forever no se aprendió o no se compartió con la manada")
  if Ap then Ap.Compartir = comp0 end
  -- P4: al salir vivo, Alfa aprende que son 4 y la vuelta cuenta como completa (su tarjeta y su tiempo).
  salir()
  local cr = Mz.Crono and Mz.Crono.Datos(KF)
  REVISA(cr and cr.mejor, "la primera vuelta a una de Forever no guardó su tiempo")
  local h = Vu and Vu.Historial(KF) or {}
  REVISA(h[1] and h[1].motivo == "completa", "la primera vuelta a una de Forever no quedó completa en «Tus vueltas»")
  -- (la tarjeta sale al salir y se va sola a los 30 s: se mira la que se contó)
  local Rs = Mz.ResumenVuelta
  local fin = Rs and Rs.UltimoFin and Rs.UltimoFin()
  REVISA(fin and fin.key == KF, "al salir no salió su tarjeta del final")
  REVISA(#avisos(t3, "Alfa aprendió") <= 1, "lo aprendido se dijo dos veces")
  sinDatosSalon(false)
end)

---------------------------------------------------------------------------
PASO("H6: el Salón con su lista del juego (y lo aprendido junto a cada jefe)", function()
  local KF = D.Clave(3065)
  local jm = AD and AD.JefesMazmorra and AD.JefesMazmorra(3065) or nil
  if not (jm and #jm > 0) then print("   (los datos no traen la lista del juego del Salón: paso saltado)") return end
  salir()
  ResetInstances()
  A.Seg(60 * 35)
  D.OlvidarCaches()
  local js = {}
  for _, j in ipairs(D.Jefes(KF)) do if not j.rol then js[#js + 1] = j end end
  REVISA(#js == 4 and js[1].encuentro == 3493 and js[4].encuentro == 3496 and js[4].final, "el Salón no tiene sus 4 jefes del juego en orden: " .. #js)
  REVISA(js[1] and js[1].id == "e3493" and js[1].nombre == "Señor 1" and tonumber(js[1].npc) == FOREVER[1][2],
    "lo aprendido al pelear no quedó junto al jefe del juego: " .. tostring(js[1] and js[1].id) .. " " .. tostring(js[1] and js[1].nombre))
  entrar()
  local dn = AlfaMazmorras.Dentro()
  REVISA(dn and dn.jefe and dn.jefe.n == 1 and dn.total == 4 and not dn.aprendiendo, "Hoy no dice «jefe 1 de 4» en el Salón")
  local t0 = A.Ahora()
  for i = 1, 4 do vencer(FOREVER[i][1], "Señor " .. i, FOREVER[i][2]) end
  local Rs = Mz.ResumenVuelta
  local fin = Rs and Rs.UltimoFin and Rs.UltimoFin()
  REVISA(fin and fin.key == KF and #avisos(t0, "Descubriste") == 0, "el último jefe del Salón no cerró la vuelta con su tarjeta")
  salir()
end)

---------------------------------------------------------------------------
PASO("P9: «Para ti» en modo historia, sin nombres de jefes por descubrir", function()
  local Pm = Mz.ParaMi
  local mejora, obtenido = D.Mejora, D.Obtenido
  D.Mejora = function() return true end
  D.Obtenido = function() return false end
  N.Set(D.ID, "historia", true)
  local KW = D.Clave(43)
  local texto = Pm and Pm.Resumen(KW) or nil
  D.Mejora, D.Obtenido = mejora, obtenido
  REVISA(texto and texto:find("por descubrir", 1, true), "«Para ti» no cuenta lo de los jefes por descubrir: " .. tostring(texto))
  local nombres = false
  for _, j in ipairs(D.Jefes(KW)) do
    if type(j.nombre) == "string" and texto and texto:find(j.nombre, 1, true) and not D.Descubierto(KW, j) then nombres = true end
  end
  REVISA(not nombres, "«Para ti» adelanta el nombre de un jefe por descubrir")
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
print(("   errores de Lua: %d, bloqueos: %d"):format(#ERRORS, #S.bloqueos))
PRUEBA_FIN()
