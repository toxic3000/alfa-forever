-- Prueba de la 1.4.3: combate, curación y mazmorras.
--
-- Lo que se revisa (cada arreglo falla con el código de la 1.4.2):
--   10b. «Lo que te tumbó» se cortaba en el aviso con 3 golpes y un nombre de
--        enemigo largo (el banco lo marcaba CORTADO).
--   5.   «¿Qué me tumbó?» sin isDeadly: el golpe final sale de lo último que sí trae.
--   6.   Revivir: no hay botón para quien ya soltó su espíritu.
--   41/50. El resumen de la mazmorra: caídas, intentos por jefe, quién hizo qué;
--        tu historial por mazmorra (veces, mejor tiempo, botín).
--   42.  Lya dice lo que te toca contra el jefe (solo tu papel, fuera de combate).
--   43.  Aviso del maná bajo de los curanderos del grupo.
--   44.  Recordatorio de tus hechizos de apoyo que faltan (fuera de combate).
--   45.  Tanques: un enemigo suelto va por el curandero (secreto: no se avisa).
--   46.  Tu pelea contra tu mejor ante el mismo jefe.
--   47/49. Consumibles recomendados por mazmorra y clase en «Antes de entrar».
--   48.  Calavera y cruz con botones seguros (/tm) al apuntar a un jefe.
--   1.   AlfaCombate.Confirmar(): lo que solo se prueba en el juego.
--   Vista.lua:559 (1.3.7): el resumen de una mazmorra con su mapa de jefes.
PRUEBA_AREA("1.4.3 combate")
SNAPSHOTS = {}
local function SNAP(name, root, extra)
  local entries, l, b, w, h = DUMP(root, extra)
  SNAPSHOTS[name] = { entries = entries, l = l, b = b, w = w, h = h }
end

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
local porTipo = {}
local hechizosDe = {}
local secretos = false
local function fila(nombre, yo, total, ps, clase)
  return { name = nombre, isLocalPlayer = yo, totalAmount = total, amountPerSecond = ps, classFilename = clase or "PRIEST", sourceGUID = "Player-1-" .. nombre }
end
porTipo[0] = { fila("Lobato", true, 12000, 400), fila("Lobo2", false, 8000, 260, "MAGE") }
porTipo[1] = porTipo[0]
porTipo[2] = { fila("Lobato", true, 3000, 100) }
porTipo[5] = { fila("Lobato", true, 4, 0.1), fila("Lobo2", false, 1, 0) }
porTipo[6] = { fila("Lobato", true, 2, 0.05) }
porTipo[7] = { fila("Lobato", true, 9000, 300), fila("Lobo2", false, 2000, 60) }
porTipo[8] = { fila("Lobato", true, 1500, 50) }
local LARGO = "Capitán Colmillo Sangriento de la Hermandad Defias"
hechizosDe[7] = {
  { spellID = 0, totalAmount = 4000, creatureName = LARGO, overkillAmount = 0, isAvoidable = false, isDeadly = false },
  { spellID = 133, totalAmount = 3000, creatureName = LARGO, overkillAmount = 800, isAvoidable = false, isDeadly = true },
  { spellID = 2120, totalAmount = 2000, creatureName = "Mago Defias de las Profundidades", overkillAmount = 0, isAvoidable = true, isDeadly = false },
}
C_DamageMeter = {
  IsDamageMeterAvailable = function() return true, "" end,
  GetCombatSessionFromType = function(_, tipo)
    if secretos then return SECRETO({}) end
    local f = porTipo[tipo] or {}
    local tot, mx = 0, 0
    for _, x in ipairs(f) do tot = tot + x.totalAmount if x.totalAmount > mx then mx = x.totalAmount end end
    return { combatSources = f, maxAmount = mx, totalAmount = tot }
  end,
  GetCombatSessionFromID = function() return { combatSources = {} } end,
  GetCombatSessionSourceFromType = function(_, tipo)
    if secretos then return SECRETO({}) end
    return { combatSpells = hechizosDe[tipo] or {} }
  end,
  GetAvailableCombatSessions = function() return {} end,
  GetSessionDurationSeconds = function() return 40 end,
}
GetCVar = function(n) if n == "damageMeterEnabled" then return "1" end return "0" end
local nombres = { [133] = "Bola de fuego abrasadora del abismo", [2120] = "Fogonazo", [2006] = "Resurrección", [1243] = "Entereza" }
C_Spell = C_Spell or {}
C_Spell.GetSpellName = function(id) return nombres[id] end

PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local M = NS_OF("Alfa_Combate")
local Cu = NS_OF("Alfa_Curacion")
local Mz = NS_OF("Alfa_Mazmorras")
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
-- El aviso con su ventanita (sin Lya), para la foto.
local function capturarAviso(id, fn)
  local aviso = K.Aviso
  local capturado
  K.Aviso = function(o)
    if type(o) == "table" and o.id == id then o.lya = false end
    local r = aviso(o)
    if type(o) == "table" and o.id == id and type(r) == "table" then capturado = r end
    return r
  end
  local ok, e = pcall(fn)
  K.Aviso = aviso
  if not ok then error(e, 0) end
  if capturado and not capturado:IsShown() then capturado:Show() end
  if capturado and capturado.SetAlpha then capturado:SetAlpha(1) end
  return capturado
end

PASO("10b. «Lo que te tumbó» cabe en su aviso con 3 golpes y un enemigo de nombre largo", function()
  local f = capturarAviso("combate.caida", function()
    pelea(3)
    FIRE_EVENT("PLAYER_DEAD")
    RUN_TIMERS(5)
  end)
  REVISA(f ~= nil, "no salió el aviso de la caída")
  if not f then return end
  TIEMPO_CORTO(0.6)
  SNAP("143-caida", f)
  local u = M.Caida.Ultima()
  REVISA(u and u.final and u.final.nombre == "Bola de fuego abrasadora del abismo", "el golpe final no es la Bola de fuego")
  if f.Cerrar then pcall(f.Cerrar, f) else f:Hide() end
  RUN_TIMERS(1)
end)

PASO("10b'. el texto de la caída no pasa de 6 renglones ni con nombres larguísimos", function()
  local Ca = M.Caida
  local c = { total = 9000, evitable = 2000, final = { nombre = string.rep("Bola de fuego ", 4), quien = string.rep("Señor ", 8) },
    golpes = { { nombre = string.rep("Golpe ", 6), quien = string.rep("Ogro ", 8), valor = 4000 },
      { nombre = string.rep("Fogonazo ", 4), quien = string.rep("Mago ", 9), valor = 3000 },
      { nombre = "Mordisco", quien = string.rep("Lobo ", 9), valor = 2000 } } }
  local t = Ca.Texto(c)
  REVISA(t and Ca.Renglones(t) <= 6, "el texto ocupa más de 6 renglones: " .. tostring(t and Ca.Renglones(t)))
  REVISA(t and t:find("\226\128\166", 1, true), "los nombres largos no se acortaron: " .. tostring(t))
  REVISA(Ca.Corto("Mago", 22) == "Mago", "acortó un nombre corto")
  REVISA(Ca.Corto("Ñandú áéíóú", 5) == "Ñandú\226\128\166", "no acorta por letras (con acentos): " .. tostring(Ca.Corto("Ñandú áéíóú", 5)))
end)

PASO("5. sin isDeadly ni overkillAmount: el golpe final sale de lo último que trae el medidor", function()
  local antes = hechizosDe[7]
  hechizosDe[7] = {
    { spellID = 0, totalAmount = 4000, creatureName = "Ogro Sangrante" },
    { spellID = 2120, totalAmount = 2000, creatureName = "Mago Defias", isAvoidable = true },
  }
  -- Sin registro de muertes: nada de golpe final (1.4.4: la lista del medidor
  -- suma por hechizo y no va por tiempo; los tres golpes ya dicen lo que más pegó).
  local c = M.Caida.Leer()
  REVISA(c and c.final == nil, "sin isDeadly armó un golpe final del orden de la lista: " .. tostring(c and c.final and c.final.nombre))
  -- Con el registro de muertes (Deaths) sin uno mortal: lo que más te pegó al caer (1.4.4).
  hechizosDe[9] = { { spellID = 0, totalAmount = 800, creatureName = "Ogro Sangrante" }, { spellID = 133, totalAmount = 900, creatureName = "Mago Defias" } }
  c = M.Caida.Leer()
  REVISA(c and c.final and c.final.nombre == "Bola de fuego abrasadora del abismo", "no tomó el último golpe del registro de muertes: " .. tostring(c and c.final and c.final.nombre))
  -- Si el medidor sí trae isDeadly (aunque ninguno sea mortal), no se inventa nada.
  hechizosDe[7] = { { spellID = 0, totalAmount = 4000, creatureName = "Ogro Sangrante", isDeadly = false, overkillAmount = 0 } }
  c = M.Caida.Leer()
  REVISA(c and c.final == nil, "inventó un golpe final cuando el medidor dice que ninguno fue mortal")
  hechizosDe[7], hechizosDe[9] = antes, nil
end)

-- El grupo de muestra.
local muertos, fantasmas, roles = {}, {}, {}
local poder = {}
local nombreBase = UnitName
GetNumGroupMembers = function() return grupo and 3 or 0 end
GetNumSubgroupMembers = function() return grupo and 2 or 0 end
UnitExists = function(u) return u == "player" or u == "target" or (grupo and (u == "party1" or u == "party2")) end
UnitIsDeadOrGhost = function(u) return muertos[u] == true end
UnitIsGhost = function(u) if fantasmas[u] == "secreto" then return SECRETO(true) end return fantasmas[u] == true end
UnitIsConnected = function() return true end
UnitIsUnit = function(a, b) return a == b end
UnitGroupRolesAssigned = function(u) return roles[u] or "NONE" end
UnitName = function(u) if u == "party1" then return "Colmillo" end if u == "party2" then return "Aullido" end return nombreBase(u) end
UnitPower = function(u) return poder[u] or 100 end
UnitPowerMax = function() return 100 end
UnitPowerType = function() return 0 end

PASO("6. revivir: quien soltó su espíritu no tiene botón", function()
  grupo = true
  muertos = { party1 = true, party2 = true }
  fantasmas = { party1 = true }
  local conocido = Cu.Conocido
  Cu.Conocido = function(k) if k == "resurreccion" then return 2006 end return nil end
  avisos = {}
  pelea(2)
  RUN_TIMERS(5)
  local a = ultimoAviso("curacion.revivir")
  REVISA(a ~= nil, "no avisó de los caídos")
  if a then
    local b = a.acciones and a.acciones[1]
    REVISA(b and b.seguro and b.seguro.macrotext:find("@party2", 1, true), "el botón no es para Aullido (junto a su cuerpo)")
    REVISA(not (a.acciones and a.acciones[2]), "sacó un botón para Colmillo, que soltó su espíritu (la macro no le llega)")
    REVISA(a.texto:find("Colmillo soltó su espíritu", 1, true), "no dice que Colmillo debe volver a su cuerpo: " .. tostring(a.texto))
  end
  -- Solo fantasmas: el aviso sin botones.
  muertos = { party1 = true }
  avisos = {}
  pelea(2)
  RUN_TIMERS(5)
  a = ultimoAviso("curacion.revivir")
  REVISA(a and a.acciones == nil, "con solo un fantasma igual sacó botones")
  -- Fantasma secreto: no se sabe, el botón sale.
  fantasmas = { party1 = "secreto" }
  avisos = {}
  pelea(2)
  RUN_TIMERS(5)
  a = ultimoAviso("curacion.revivir")
  REVISA(a and a.acciones and a.acciones[1], "con el dato secreto no ofreció el botón")
  Cu.Conocido = conocido
  muertos, fantasmas = {}, {}
end)

PASO("43. el curandero del grupo con poco maná: un aviso al terminar la pelea", function()
  REVISA(Cu.Mana and Cu.Mana.AvisarBajo, "no hay aviso de maná bajo")
  if not (Cu.Mana and Cu.Mana.AvisarBajo) then return end
  roles = { party1 = "HEALER", party2 = "TANK", player = "DAMAGER" }
  if Cu.Mana.Sucia then Cu.Mana.Sucia() end
  poder = { party1 = 22 }
  avisos = {}
  pelea(2)
  RUN_TIMERS(4)
  local a = ultimoAviso("curacion.manaBajo")
  REVISA(a and a.titulo:find("Colmillo", 1, true) and a.titulo:find("22", 1, true), "no avisó que Colmillo tiene 22 % de maná: " .. tostring(a and a.titulo))
  avisos = {}
  pelea(2)
  RUN_TIMERS(4)
  REVISA(ultimoAviso("curacion.manaBajo") == nil, "repitió el aviso enseguida")
  -- Con el maná secreto no se compara.
  Cu.Mana.OlvidarAvisos()
  UnitPower = function(u) if u == "party1" then return SECRETO(10) end return 100 end
  avisos = {}
  pelea(2)
  RUN_TIMERS(4)
  REVISA(ultimoAviso("curacion.manaBajo") == nil, "avisó con un maná secreto")
  UnitPower = function(u) return poder[u] or 100 end
  poder = {}
end)

PASO("44. a alguien le falta tu hechizo de apoyo: aviso con botón seguro (fuera de combate)", function()
  local Li = Cu.Listos
  REVISA(Li and Li.Recordar, "no hay recordatorio de apoyo")
  if not (Li and Li.Recordar) then return end
  local clase, conocido = UnitClass, Cu.Conocido
  UnitClass = function(u) if u == "player" then return "Sacerdote", "PRIEST" end return "Guerrero", "WARRIOR" end
  Cu.Conocido = function(k) if k == "entereza" then return 1243 end return nil end
  local tiene = { player = true }
  C_UnitAuras = C_UnitAuras or {}
  local aura = C_UnitAuras.GetAuraDataBySpellName
  C_UnitAuras.GetAuraDataBySpellName = function(u, n) if n == "Entereza" and tiene[u] then return { name = n } end return nil end
  Li.OlvidarRecordados()
  avisos = {}
  REVISA(Li.Recordar(), "no recordó la Entereza que les falta")
  local a = ultimoAviso("curacion.apoyo")
  local b = a and a.acciones and a.acciones[1]
  REVISA(b and b.seguro and b.seguro.macrotext == "/cast [@party1] Entereza", "el botón no es seguro con /cast [@party1] Entereza: " .. tostring(b and b.seguro and b.seguro.macrotext))
  REVISA(not Li.Recordar(), "lo repitió enseguida")
  combate = true
  Li.OlvidarRecordados()
  REVISA(not Li.Recordar(), "recordó en combate")
  combate = false
  UnitClass, Cu.Conocido, C_UnitAuras.GetAuraDataBySpellName = clase, conocido, aura
end)

PASO("45. tanque: un enemigo suelto va por el curandero", function()
  local Cd = M.Cuidar
  REVISA(Cd ~= nil, "no hay «¡Va por tu curandero!»")
  if not Cd then return end
  M.SetOpt("amenazaPapel", "tanque")
  local amenaza = {}
  UnitThreatSituation = function(u) local v = amenaza[u] if v == "secreto" then return SECRETO(3) end return v end
  combate = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  REVISA(N.HayTarea("combate.cuidar"), "no empezó a cuidar al curandero en combate")
  amenaza = { party1 = 3 }
  local quien = Cd.Revisar()
  REVISA(quien == "Colmillo", "no avisó que van por Colmillo: " .. tostring(quien))
  local f = Cd.Marco()
  REVISA(f and f:IsShown() and not f:IsMouseEnabled(), "el aviso no salió o atrapa clics")
  REVISA(Cd.Revisar() == nil, "repitió el aviso al instante")
  amenaza = { party1 = "secreto" }
  Cd.Terminar()
  combate = true
  Cd.Empezar()
  REVISA(Cd.Revisar() == nil, "avisó con un dato secreto")
  combate = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  REVISA(not N.HayTarea("combate.cuidar"), "el reloj siguió corriendo fuera de combate")
  M.SetOpt("amenazaPapel", "dano")
  combate = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  REVISA(not N.HayTarea("combate.cuidar"), "corrió sin que tanquees")
  combate = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  M.SetOpt("amenazaPapel", "auto")
  UnitThreatSituation = nil
end)

PASO("46. tu pelea contra tu mejor ante el mismo jefe", function()
  local Rs = M.Resumen
  M.SetOpt("resumen", true)
  M.SetOpt("resumenMinSolo", 0)
  M.SetOpt("resumenMin", 0)
  N.DatosPersonaje(M.ID).jefes = nil
  local function contraJefe(ps)
    porTipo[0][1].amountPerSecond = ps
    FIRE_EVENT("ENCOUNTER_START", 1051, "Rhahk'Zor", 1, 5)
    pelea(6)
    RUN_TIMERS(3)
    return Rs.Ultima()
  end
  local u = contraJefe(400)
  REVISA(u and u.contraJefe == nil, "la primera pelea contra él ya se comparó")
  u = contraJefe(480)
  REVISA(u and u.jefeMejor and math.abs((u.contraJefe or 0) - 0.2) < 0.01, "no dijo «¡Tu mejor!» con +20 %: " .. tostring(u and u.contraJefe))
  u = contraJefe(360)
  REVISA(u and not u.jefeMejor and math.abs((u.contraJefe or 0) + 0.25) < 0.01, "no comparó contra tu mejor (480): " .. tostring(u and u.contraJefe))
  local f = rawget(_G, "AlfaCombateResumen")
  if u then Rs.Pintar(u) end
  REVISA(f and f.Jefe and f.Jefe.Valor:IsShown() and tostring(f.Jefe.Valor:GetText()):find("-25", 1, true), "la tarjeta no dice «-25 %» contra tu mejor")
  REVISA(Rs.MejorJefe(1051) and Rs.MejorJefe(1051).veces == 3, "no guardó tu mejor contra el jefe")
  -- Una pelea sin jefe no se compara con él.
  pelea(6)
  RUN_TIMERS(3)
  REVISA(Rs.Ultima().contraJefe == nil, "comparó una pelea sin jefe")
  porTipo[0][1].amountPerSecond = 400
  M.SetOpt("resumen", false)
  if f then f:Hide() end
end)

-- La mazmorra de muestra.
local D = Mz.D
local jefe = { id = "644", nombre = "Rhahk'Zor", encuentro = 1051, npc = 644,
  consejos = { { "Salgan del fuego que deja en el suelo.", "Get out of the fire." },
    { "Ponlo de espaldas al grupo y no te muevas.", "Keep him facing away from the group.", rol = "tanque" },
    { "Quita el veneno de sus golpes a quien lo tenga.", "Remove the poison from his hits.", rol = "cura" } } }
local actualMz, jefesMz = D.MazmorraActual, D.Jefes
D.MazmorraActual = function() return instancia and "deadmines" or nil end
D.Jefes = function(k) if k == "deadmines" then return { jefe } end return jefesMz(k) end

PASO("41 y 50. el resumen de la mazmorra y tu historial en ella", function()
  local Rv = Mz.ResumenVuelta
  instancia = true
  grupo = true
  local d = N.DatosPersonaje(Mz.D.ID)
  d.vueltas = nil
  d.crono = d.crono or {}
  d.crono.deadmines = nil
  Mz.Crono.Empezar("deadmines")
  local v = d.vuelta
  v.objetos, v.botin = 2, { { id = 5191, link = "|cff1eff00|Hitem:5191::::::::|h[Cimitarra]|h|r", q = 2 } }
  FIRE_EVENT("PLAYER_DEAD")
  FIRE_EVENT("ENCOUNTER_END", 1051, "Rhahk'Zor", 1, 5, 0)
  RUN_TIMERS(2)
  FIRE_EVENT("ENCOUNTER_END", 1051, "Rhahk'Zor", 1, 5, 1)
  RUN_TIMERS(2)
  REVISA(v.muertes == 1 and v.wipes == 1, "la vuelta no contó tus caídas ni las del grupo: " .. tostring(v.muertes) .. " " .. tostring(v.wipes))
  REVISA(v.jefes and v.jefes[1] and v.jefes[1].intento == 2, "no guardó que Rhahk'Zor cayó al intento 2")
  local r = Mz.Crono.Fin("deadmines")
  REVISA(r and r.vuelta and r.vuelta.muertes == 1, "el final de la vuelta perdió las caídas")
  local lineas = Rv.Lineas(r and r.vuelta)
  local todo = table.concat(lineas, " | ")
  REVISA(todo:find("Caíste 1 vez", 1, true) and todo:find("Rhahk'Zor al intento 2", 1, true), "el resumen no dice caídas e intentos: " .. todo)
  REVISA(todo:find("Más daño", 1, true) and todo:find("Lobo2", 1, true) == nil and todo:find("tú", 1, true), "el resumen no dice quién hizo qué: " .. todo)
  Rv.Pintar("deadmines", r, 1, nil)
  local t = Rv.Marco()
  REVISA(t and t:IsShown() and t.Lineas[1]:IsShown(), "la tarjeta no pinta las líneas de la vuelta")
  if t and t:IsShown() then SNAP("143-resumen", t) end
  local h = Rv.Historial("deadmines")
  REVISA(h and h.veces == 1 and h.objetos == 2 and h.botin[1] == 5191 and h.mejor, "tu historial de la mazmorra no se guardó")
  REVISA(Rv.LineaHistorial("deadmines"):find("1 vuelta", 1, true), "la línea del historial: " .. tostring(Rv.LineaHistorial("deadmines")))
  Rv.Ocultar()
  local dicho
  local imprimir = N.Imprimir
  N.Imprimir = function(x) dicho = x end
  local ok = pcall(SlashCmdList.ALFA, "mazmorras historial")
  N.Imprimir = imprimir
  REVISA(ok, "el comando falló") if ok then REVISA(dicho and tostring(dicho):find("1 vuelta", 1, true), "/alfa mazmorras historial no lo dijo: " .. tostring(dicho)) end
end)

PASO("42 y 48. ante un jefe: Lya dice lo de tu papel; calavera y cruz con botones seguros", function()
  local Aj = Mz.AntesDelJefe
  REVISA(Aj ~= nil, "no hay «antes del jefe»")
  if not Aj then return end
  local Ev = Mz.EnVivo
  local actual, npcDe = Ev.Actual, Ev.NpcDe
  Ev.Actual = function() return { key = "deadmines", porNpc = { [644] = jefe }, porEncuentro = { [1051] = jefe } } end
  local vencido = D.Vencido
  D.Vencido = function() return false end
  local guid = UnitGUID
  UnitGUID = function(u) if u == "target" then return "Creature-0-1-2-3-644-0000ABCD" end return guid(u) end
  local Lya = rawget(_G, "AlfaLya")
  local decir = Lya and Lya.Decir
  local dijo = {}
  if Lya then Lya.Decir = function(t, o) dijo[#dijo + 1] = t return true end end
  N.Set(Mz.D.ID, "enVivoRol", "tanque")
  Aj.Olvidar()
  avisos = {}
  FIRE_EVENT("PLAYER_TARGET_CHANGED")
  REVISA(#dijo == 1 and dijo[1]:find("espaldas", 1, true), "Lya no dijo lo del tanque: " .. tostring(dijo[1]))
  REVISA(not (dijo[1] or ""):find("veneno", 1, true), "Lya dijo lo de otro papel")
  local a = ultimoAviso("mazmorras.marcas")
  -- 1.4.4: acción segura raidtarget con action = "set" (/tm quitaba la marca si ya estaba).
  local s1, s2 = a and a.acciones and a.acciones[1].seguro, a and a.acciones and a.acciones[2] and a.acciones[2].seguro
  REVISA(s1 and s1.type == "raidtarget" and s1.marker == 8 and s1.action == "set" and s1.unit == "target"
    and s2 and s2.type == "raidtarget" and s2.marker == 7 and s2.action == "set", "no salieron Calavera (8) y Cruz (7) con botones seguros que solo ponen la marca")
  -- Una vez por jefe; nada en combate; nada si no tanqueas ni diriges.
  dijo, avisos = {}, {}
  FIRE_EVENT("PLAYER_TARGET_CHANGED")
  REVISA(#dijo == 0 and ultimoAviso("mazmorras.marcas") == nil, "lo repitió con el mismo jefe")
  Aj.Olvidar()
  combate = true
  FIRE_EVENT("PLAYER_TARGET_CHANGED")
  REVISA(#dijo == 0 and ultimoAviso("mazmorras.marcas") == nil, "habló o armó botones en combate")
  combate = false
  N.Set(Mz.D.ID, "enVivoRol", "dano")
  UnitIsGroupLeader = function() return false end
  Aj.Olvidar()
  FIRE_EVENT("PLAYER_TARGET_CHANGED")
  REVISA(ultimoAviso("mazmorras.marcas") == nil, "ofreció marcas a quien no tanquea ni dirige")
  REVISA(#dijo == 0, "Lya habló sin consejos para el papel de daño")
  N.Set(Mz.D.ID, "enVivoRol", "auto")
  if Lya then Lya.Decir = decir end
  Ev.Actual, Ev.NpcDe, D.Vencido, UnitGUID = actual, npcDe, vencido, guid
end)

PASO("47 y 49. lo que conviene llevar a esta mazmorra con tu clase, en «Antes de entrar»", function()
  local Co = Mz.Consumibles
  local clase = UnitClass
  UnitClass = function(u) return "Guerrero", "WARRIOR" end
  local cuenta = C_Item.GetItemCount
  C_Item.GetItemCount = function(id) if id == 118 then return 5 end return 0 end
  N.Set(Mz.D.ID, "enVivoRol", "tanque")
  local recs = Co.Recomendados("deadmines")
  local por = {}
  for _, r in ipairs(recs) do por[r.clave] = r end
  REVISA(por.salud and por.salud.tienes == 5 and por.salud.quiere == 5 and por.salud.ok, "pociones de salud mal contadas")
  REVISA(por.vendas and not por.vendas.ok, "al guerrero no le recomendó vendas")
  REVISA(por.antidoto and not por.antidoto.ok, "no recomendó antídotos donde envenenan")
  REVISA(por.mana == nil, "al guerrero le recomendó pociones de maná")
  local fila
  local ok, lista = pcall(Mz.Cotejo.Lista, "deadmines")
  for _, x in ipairs(ok and lista or {}) do if x.clave == "consumibles" then fila = x end end
  REVISA(fila and not fila.hecho and fila.texto:find("Vendas", 1, true), "«Antes de entrar» no dice qué conviene llevar: " .. tostring(fila and fila.texto))
  avisos = {}
  Mz.Cotejo.Avisar("deadmines")
  local a = ultimoAviso("mazmorras.listo")
  REVISA(a and a.texto:find("Vendas", 1, true), "«Listo para entrar» no lo dijo: " .. tostring(a and a.texto))
  UnitClass, C_Item.GetItemCount = clase, cuenta
  N.Set(Mz.D.ID, "enVivoRol", "auto")
end)

PASO("Vista.lua:559 (1.3.7): el resumen de una mazmorra con el mapa de sus jefes", function()
  local V = Mz.V
  if not (V and V.AbrirMazmorra) then REVISA(false, "no hay vista de mazmorras") return end
  local ok, e = pcall(V.AbrirMazmorra, "deadmines", "resumen")
  REVISA(ok, "abrir el resumen dentro de la mazmorra falló: " .. tostring(e))
  RUN_TIMERS(2)
  N.CerrarVentana()
  instancia, grupo = false, false
end)

PASO("1. AlfaCombate.Confirmar: lo que solo se prueba en el juego", function()
  local l = AlfaCombate.Confirmar and AlfaCombate.Confirmar()
  REVISA(type(l) == "table" and #l >= 8, "no hay lista para confirmar")
  for _, c in ipairs(l or {}) do
    REVISA(type(c.id) == "string" and c.titulo and c.texto and c.comoProbar and c.texto:find("Funciona si", 1, true), "una cosa por confirmar está incompleta: " .. tostring(c.id))
  end
end)

PASO("Curación: elegir el color nunca pasa por ShowUIPanel (contamina las ventanas del juego)", function()
  local mostrados, panel = 0, 0
  local viejoCP, viejoSUP = rawget(_G, "ColorPickerFrame"), rawget(_G, "ShowUIPanel")
  ColorPickerFrame = { GetColorRGB = function() return 1, 1, 1 end, SetColorRGB = function() end,
    Hide = function() end, Show = function() mostrados = mostrados + 1 end }
  ShowUIPanel = function() panel = panel + 1 end
  Cu.ElegirColor()
  REVISA(panel == 0, "el selector de color se abrió con ShowUIPanel")
  REVISA(mostrados == 1, "el selector de color no se abrió")
  ColorPickerFrame, ShowUIPanel = viejoCP, viejoSUP
end)

D.MazmorraActual, D.Jefes = actualMz, jefesMz

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function()
  local v = rawget(_G, "AlfaCombateMedidor")
  if v then v:Hide() end
  TIEMPO(5)
  RATON_LIMPIO("al final")
end)

K.Aviso = avisoBase
PRUEBA_FIN()
