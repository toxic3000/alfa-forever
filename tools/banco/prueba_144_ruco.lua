-- Prueba de la 1.4.4: rutas, combate y mazmorras (arreglos de la revisión de la 1.4.3).
--
-- Lo que encontró la revisión y se revisa aquí (cada paso falla con la 1.4.3):
--   1. Al vencer al jefe final después de caer ante él, la tarjeta del resumen
--      y tu historial nunca decían «Jefe al intento 2» (el cronómetro cerraba
--      la vuelta antes de que se contara ese jefe).
--   2. «Ya tienes 4 en tu banco» / «Saca del banco» con cosas que están en el
--      banco de OTRO de tus personajes (y nunca «Tu personaje X tiene…»).
--   3. «Calavera»/«Cruz» ante un jefe: si tu objetivo ya tenía la calavera,
--      el clic se la QUITABA (/tm es un interruptor).
--   4. Un jefe que empezó sin que pelearas (muerto, lejos): tu siguiente
--      pelea normal se guardaba como «tu mejor ante este jefe».
--   5. Sin isDeadly: «Lo último que te pegó» salía del orden de la lista del
--      medidor, que suma por hechizo y no va por tiempo (podía ser el golpe
--      más chico).
PRUEBA_AREA("1.4.4 ruco")

-- Combate, grupo e instancia, a mano.
local combate, grupo, instancia = false, false, false
InCombatLockdown = function() return combate end
UnitAffectingCombat = function() return combate end
IsInGroup = function() return grupo end
IsInRaid = function() return false end
IsInInstance = function() return instancia, instancia and "party" or "none" end

-- El medidor del juego, con lo que se le pide.
Enum.DamageMeterType = { DamageDone = 0, Dps = 1, HealingDone = 2, Hps = 3, Absorbs = 4, Interrupts = 5, Dispels = 6,
  DamageTaken = 7, AvoidableDamageTaken = 8, Deaths = 9, EnemyDamageTaken = 10 }
Enum.DamageMeterSessionType = { Overall = 0, Current = 1, Expired = 2 }
local porTipo, hechizosDe = {}, {}
local function fila(nombre, yo, total, ps, clase)
  return { name = nombre, isLocalPlayer = yo, totalAmount = total, amountPerSecond = ps, classFilename = clase or "PRIEST", sourceGUID = "Player-1-" .. nombre }
end
porTipo[0] = { fila("Lobato", true, 12000, 400), fila("Lobo2", false, 8000, 260, "MAGE") }
porTipo[1] = porTipo[0]
porTipo[2] = { fila("Lobato", true, 3000, 100) }
porTipo[7] = { fila("Lobato", true, 9000, 300) }
C_DamageMeter = {
  IsDamageMeterAvailable = function() return true, "" end,
  GetCombatSessionFromType = function(_, tipo)
    local f = porTipo[tipo] or {}
    local tot, mx = 0, 0
    for _, x in ipairs(f) do tot = tot + x.totalAmount if x.totalAmount > mx then mx = x.totalAmount end end
    return { combatSources = f, maxAmount = mx, totalAmount = tot }
  end,
  GetCombatSessionFromID = function() return { combatSources = {} } end,
  GetCombatSessionSourceFromType = function(_, tipo) return { combatSpells = hechizosDe[tipo] or {} } end,
  GetAvailableCombatSessions = function() return {} end,
  GetSessionDurationSeconds = function() return 40 end,
}
GetCVar = function(n) if n == "damageMeterEnabled" then return "1" end return "0" end
local nombres = { [133] = "Bola de fuego abrasadora del abismo", [2120] = "Fogonazo" }
C_Spell = C_Spell or {}
C_Spell.GetSpellName = function(id) return nombres[id] end

PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local Cb = NS_OF("Alfa_Combate")
local Mz = NS_OF("Alfa_Mazmorras")
local Ru = NS_OF("Alfa_Rutas")
if N.Entrando then N.Entrando = function() return false end end

local avisos = {}
local avisoBase = K.Aviso
K.Aviso = function(o) avisos[#avisos + 1] = o return avisoBase(o) end
local function ultimoAviso(id)
  for i = #avisos, 1, -1 do if avisos[i].id == id then return avisos[i] end end
  return nil
end
local function pelea(seg)
  combate = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  TIEMPO_CORTO(seg or 1)
  combate = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
end
local function con(t, campos, fn)
  local antes = {}
  for k, v in pairs(campos) do antes[k] = { v = t[k] } t[k] = v end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do t[k] = a.v end
  if not ok then error(e, 0) end
end

-- La mazmorra de muestra: un jefe y el jefe final.
local D = Mz.D
local jefe = { id = "644", nombre = "Rhahk'Zor", encuentro = 1051, npc = 644,
  consejos = { { "Ponlo de espaldas al grupo y no te muevas.", "Keep him facing away from the group.", rol = "tanque" } } }
local final = { id = "639", nombre = "Edwin VanCleef", encuentro = 1063, npc = 639, final = true }
local actualMz, jefesMz = D.MazmorraActual, D.Jefes
D.MazmorraActual = function() return instancia and "deadmines" or nil end
D.Jefes = function(k) if k == "deadmines" then return { jefe, final } end return jefesMz(k) end

---------------------------------------------------------------------------
PASO("1. vencer al jefe final al segundo intento: la tarjeta y tu historial lo dicen", function()
  local Rv = Mz.ResumenVuelta
  instancia, grupo = true, true
  local d = N.DatosPersonaje(D.ID)
  d.vueltas = nil
  d.crono = d.crono or {}
  d.crono.deadmines = nil
  Mz.Crono.Empezar("deadmines")
  N.Set(D.ID, "resumenFin", true)
  -- Caen ante VanCleef y luego lo vencen.
  FIRE_EVENT("ENCOUNTER_END", 1063, "Edwin VanCleef", 1, 5, 0)
  RUN_TIMERS(2)
  FIRE_EVENT("ENCOUNTER_END", 1063, "Edwin VanCleef", 1, 5, 1)
  TIEMPO_CORTO(1)
  local t = Rv.Marco()
  REVISA(t and t:IsShown(), "no salió la tarjeta de «¡Completaste…!»")
  local todo = {}
  for _, fs in ipairs(t and t.Lineas or {}) do if fs:IsShown() then todo[#todo + 1] = tostring(fs:GetText()) end end
  todo = table.concat(todo, " | ")
  REVISA(todo:find("Edwin VanCleef al intento 2", 1, true), "la tarjeta no dice «Edwin VanCleef al intento 2»: " .. todo)
  local h = Rv.Historial("deadmines")
  local u = h and h.ultimas and h.ultimas[1]
  REVISA(u and type(u.jefes) == "table" and u.jefes[1] and u.jefes[1].nombre == "Edwin VanCleef" and u.jefes[1].intento == 2,
    "tu historial de la vuelta no guardó que VanCleef cayó al intento 2")
  Rv.Ocultar()
  instancia, grupo = false, false
end)

---------------------------------------------------------------------------
PASO("2. lo del banco de otro personaje no es «tu banco»", function()
  local Eb = Ru.EnBanco
  REVISA(Eb ~= nil, "no hay Rutas/EnBanco.lua")
  if not Eb then return end
  Eb.Olvidar()
  local questdb = { IsLoaded = function() return true end,
    GetQuest = function(id) if id == 101 then return { id = 101, objectives = { { kind = "item", id = 723, count = 6 } } } end end }
  local B = rawget(_G, "AlfaBolsas") or {}
  rawset(_G, "AlfaBolsas", B)
  local lineas, otraFaccion, alBanco
  con(A, { QuestDB = questdb }, function()
    con(B, {
      -- Bolsas: las 4 Zarpas están en el banco de Lunanegra, no en el tuyo.
      EnBanco = function() return 4, { Lunanegra = 4 } end,
      Cuantos = function() return 0, 0, 0, 4 end,
      QuienTiene = function() return { { nombre = "Lunanegra", bolsas = 0, banco = 4 } } end,
    }, function()
      lineas = table.concat(Eb.Lineas(101), " | ")
      con(A.Compat, { GetLogQuests = function() return { 101 } end, IsQuestReadyForTurnIn = function() return false end }, function()
        avisos = {}
        alBanco = Eb.AlBanco()
      end)
    end)
    -- Ahora las tiene un personaje de la otra facción (no se le puede mandar).
    con(B, {
      EnBanco = function() return 4, { Sombrahorda = 4 } end,
      Cuantos = function() return 0, 0, 0, 4 end,
      QuienTiene = function() return { { nombre = "Sombrahorda", bolsas = 0, banco = 4, otraFaccion = true } } end,
    }, function()
      otraFaccion = table.concat(Eb.Lineas(101), " | ")
    end)
  end)
  REVISA(not lineas:find("en tu banco", 1, true), "dice «en tu banco» con lo del banco de Lunanegra: " .. lineas)
  REVISA(lineas:find("Tu personaje Lunanegra tiene 4", 1, true), "no dice que Lunanegra lo tiene: " .. lineas)
  REVISA(not alBanco, "al abrir TU banco dice «Saca del banco» con lo que no está ahí")
  REVISA(otraFaccion == "", "habló de lo que tiene un personaje de la otra facción: " .. otraFaccion)
end)

---------------------------------------------------------------------------
PASO("3. «Calavera» no le quita la calavera a quien ya la tiene", function()
  local Aj = Mz.AntesDelJefe
  local Ev = Mz.EnVivo
  local actual = Ev.Actual
  Ev.Actual = function() return { key = "deadmines", porNpc = { [644] = jefe }, porEncuentro = { [1051] = jefe } } end
  local vencido = D.Vencido
  D.Vencido = function() return false end
  local guid = UnitGUID
  UnitGUID = function(u) if u == "target" then return "Creature-0-1-2-3-644-0000ABCD" end return guid(u) end
  grupo = true
  N.Set(D.ID, "enVivoRol", "tanque")
  Aj.Olvidar()
  avisos = {}
  FIRE_EVENT("PLAYER_TARGET_CHANGED")
  local a = ultimoAviso("mazmorras.marcas")
  REVISA(a and a.acciones and a.acciones[1] and a.acciones[1].seguro, "no salió «Calavera» con botón seguro")
  if a and a.acciones and a.acciones[1] and a.acciones[1].seguro then
    -- El botón del Kit con ese seguro, con el ratón encima: lo que el juego recibe.
    local b = K.Boton(UIParent, "Calavera", function() end)
    b:Show()
    K.Seguro(b, a.acciones[1].seguro)
    FIRE(b, "OnEnter")
    local s = rawget(_G, "AlfaKitSeguro")
    local at = function(k) return s and s:GetAttribute(k) end
    -- Lo que hace el juego con ese clic (SecureTemplates.lua: macro /tm y raidtarget).
    local marca = 8 -- tu objetivo ya tiene la calavera
    local tipo = at("type")
    if tipo == "macro" then
      local m = tonumber(tostring(at("macrotext")):match("^/tm (%d+)"))
      if m then if marca == m then marca = nil else marca = m end end
    elseif tipo == "raidtarget" then
      local m, accion = tonumber(at("marker")) or 1, at("action") or "toggle"
      if accion == "set" then marca = m
      elseif accion == "toggle" then if marca == m then marca = nil else marca = m end end
    end
    REVISA(tipo == "macro" or tipo == "raidtarget", "el seguro no llegó al botón del juego: " .. tostring(tipo))
    REVISA(marca == 8, "el clic en «Calavera» le quitó la calavera a tu objetivo")
    REVISA(tipo ~= "raidtarget" or at("unit") == "target", "la marca no va a tu objetivo")
    FIRE(b, "OnLeave")
    b:Hide()
  end
  N.Set(D.ID, "enVivoRol", "auto")
  Ev.Actual, D.Vencido, UnitGUID = actual, vencido, guid
  grupo = false
end)

---------------------------------------------------------------------------
PASO("4. un jefe que empezó sin ti no se queda pegado a tu siguiente pelea", function()
  local Rs = Cb.Resumen
  Cb.SetOpt("resumen", true)
  Cb.SetOpt("resumenMinSolo", 0)
  Cb.SetOpt("resumenMin", 0)
  N.DatosPersonaje(Cb.ID).jefes = nil
  -- El grupo pelea con el jefe mientras tú estás muerto o lejos.
  FIRE_EVENT("ENCOUNTER_START", 1051, "Rhahk'Zor", 1, 5)
  FIRE_EVENT("ENCOUNTER_END", 1051, "Rhahk'Zor", 1, 5, 0)
  RUN_TIMERS(2)
  -- Después, una pelea normal.
  pelea(6)
  RUN_TIMERS(3)
  local u = Rs.Ultima()
  REVISA(u and u.jefe == nil, "tu pelea normal quedó como «ante Rhahk'Zor»: " .. tostring(u and u.jefe))
  REVISA(Rs.MejorJefe(1051) == nil, "se guardó una pelea normal como tu mejor ante Rhahk'Zor")
  -- Un jefe de hace mucho (el encuentro nunca terminó para ti) tampoco cuenta.
  FIRE_EVENT("ENCOUNTER_START", 1051, "Rhahk'Zor", 1, 5)
  if Rs.jefeAhora then Rs.jefeAhora.t = (Rs.jefeAhora.t or GetTime()) - 3600 end
  pelea(6)
  RUN_TIMERS(3)
  REVISA(Rs.MejorJefe(1051) == nil, "un jefe de hace una hora contó para tu siguiente pelea")
  -- Contra el jefe de verdad (empieza, peleas, termina): sí cuenta.
  FIRE_EVENT("ENCOUNTER_START", 1051, "Rhahk'Zor", 1, 5)
  combate = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  TIEMPO_CORTO(6)
  FIRE_EVENT("ENCOUNTER_END", 1051, "Rhahk'Zor", 1, 5, 1)
  combate = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  RUN_TIMERS(3)
  REVISA(Rs.MejorJefe(1051) and Rs.MejorJefe(1051).veces == 1, "la pelea de verdad contra Rhahk'Zor no se guardó")
  Cb.SetOpt("resumen", false)
  local f = rawget(_G, "AlfaCombateResumen")
  if f then f:Hide() end
end)

---------------------------------------------------------------------------
PASO("5. sin isDeadly no se inventa «lo último que te pegó» del orden de la lista", function()
  local Ca = Cb.Caida
  -- El medidor suma por hechizo: la lista no va por tiempo (el último es el más chico).
  hechizosDe[7] = {
    { spellID = 0, totalAmount = 4000, creatureName = "Ogro Sangrante" },
    { spellID = 2120, totalAmount = 200, creatureName = "Mago Defias" },
  }
  hechizosDe[9] = nil
  local c = Ca.Leer()
  local tx = c and Ca.Texto(c) or ""
  REVISA(c and c.final == nil, "armó un golpe final con el último de la lista: " .. tostring(c and c.final and c.final.nombre))
  REVISA(not tx:find("Lo último que te pegó", 1, true), "dice «Lo último que te pegó» sin saberlo: " .. tx)
  -- Con el registro de tu muerte sin uno mortal: el que más te pegó al caer.
  hechizosDe[9] = { { spellID = 133, totalAmount = 900, creatureName = "Mago Defias" }, { spellID = 0, totalAmount = 300, creatureName = "Ogro Sangrante" } }
  c = Ca.Leer()
  tx = c and Ca.Texto(c) or ""
  REVISA(c and c.final and c.final.nombre == "Bola de fuego abrasadora del abismo", "no tomó lo que más te pegó al caer: " .. tostring(c and c.final and c.final.nombre))
  REVISA(tx:find("Lo que más te pegó al caer", 1, true), "no lo dice como «Lo que más te pegó al caer»: " .. tx)
  -- Con uno mortal en el registro de tu muerte: ese es el golpe final.
  hechizosDe[9] = { { spellID = 0, totalAmount = 300, creatureName = "Ogro Sangrante" }, { spellID = 2120, totalAmount = 150, creatureName = "Mago Defias", isDeadly = true } }
  c = Ca.Leer()
  tx = c and Ca.Texto(c) or ""
  REVISA(c and c.final and c.final.nombre == "Fogonazo" and tx:find("El golpe final", 1, true), "no dijo el golpe final del registro de tu muerte: " .. tx)
  hechizosDe[7], hechizosDe[9] = nil, nil
end)

D.MazmorraActual, D.Jefes = actualMz, jefesMz

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
