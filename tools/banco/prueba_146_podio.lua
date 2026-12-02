-- Prueba de la 1.4.6: el podio de la manada (Alfa_Mazmorras/Podio.lua).
--
-- 1.5.6 (N7): el final se cuenta una vez: con la tarjeta del resumen de la vuelta a la vista,
-- «Ver el podio» va en ella (sin otro aviso); sin la tarjeta, el aviso de siempre.
-- Al terminar una mazmorra con tu grupo, un aviso chico ofrece «Ver el podio»:
-- tu manada en 3D con un premio para cada lobo, de lo que dice el medidor del
-- juego en esa vuelta (lo de antes de entrar se resta). Se revisa:
--   * los premios van a quien toca (con la resta, sin la mascota del brujo);
--   * nada sale al chat sin tu clic, y con tu clic, una sola línea;
--   * nunca se abre en combate (ni el aviso sale en plena pelea) ni solo;
--   * los valores secretos no lo rompen (lo oculto no sale; se ofrece al salir);
--   * el ajuste lo apaga; /alfa podio prueba abre la manada de mentira;
--   * el ratón sigue siendo del jugador.
PRUEBA_AREA("1.4.6 podio")
SNAPSHOTS = {}
local function SNAP(name, root, extra)
  local entries, l, b, w, h = DUMP(root, extra)
  SNAPSHOTS[name] = { entries = entries, l = l, b = b, w = w, h = h }
end

-- Combate, grupo e instancia, a mano.
local combate, instancia = false, false
InCombatLockdown = function() return combate end
UnitAffectingCombat = function() return combate end
IsInGroup = function() return true end
IsInRaid = function() return false end
IsInInstance = function() return instancia, instancia and "party" or "none" end

-- Tu grupo: cinco lobos.
local GRUPO = { player = "Lobato", party1 = "Colmillo", party2 = "Roca", party3 = "Brisa", party4 = "Sombra" }
local CLASES = { player = "WARRIOR", party1 = "PRIEST", party2 = "PALADIN", party3 = "ROGUE", party4 = "WARLOCK" }
local nombreBase, claseBase, existeBase = UnitName, UnitClass, UnitExists
UnitName = function(u) if GRUPO[u] then return GRUPO[u], nil end return nombreBase(u) end
UnitClass = function(u) if CLASES[u] then return CLASES[u], CLASES[u], 1 end return claseBase(u) end
UnitExists = function(u) if GRUPO[u] then return true end return existeBase(u) end
-- A la vista: tú, Colmillo y Roca; Brisa y Sombra, lejos (sale el ícono de su clase).
UnitIsVisible = function(u) return u == "player" or u == "party1" or u == "party2" end
CLASS_ICON_TCOORDS = { WARRIOR = { 0, 0.25, 0, 0.25 }, PRIEST = { 0.5, 0.75, 0.25, 0.5 }, PALADIN = { 0, 0.25, 0.5, 0.75 },
  ROGUE = { 0.5, 0.75, 0, 0.25 }, WARLOCK = { 0.75, 1, 0.25, 0.5 } }

-- El medidor del juego (la sesión de todo).
Enum.DamageMeterType = { DamageDone = 0, Dps = 1, HealingDone = 2, Hps = 3, Absorbs = 4, Interrupts = 5, Dispels = 6,
  DamageTaken = 7, AvoidableDamageTaken = 8, Deaths = 9, EnemyDamageTaken = 10 }
Enum.DamageMeterSessionType = { Overall = 0, Current = 1, Expired = 2 }
local function fila(nombre, total, clase, yo)
  return { name = nombre, isLocalPlayer = yo or false, totalAmount = total, amountPerSecond = 0, classFilename = clase }
end
-- Antes de entrar: lo que traías de otras peleas (se resta).
local INICIO = {
  [0] = { fila("Lobato", 30000, "WARRIOR", true), fila("Sombra", 0, "WARLOCK") },
  [2] = { fila("Colmillo", 1000, "PRIEST") },
  [7] = { fila("Lobato", 5000, "WARRIOR", true) },
  [9] = { fila("Lobato", 2, "WARRIOR", true) },
}
-- Al final. Sin restar, Lobato tendría más daño (70 000 contra 48 000); en la
-- vuelta fueron 40 000 y 48 000. La mascota de Sombra (Diablillo, sin clase)
-- hizo más que nadie, pero no es del grupo.
local FIN = {
  [0] = { fila("Diablillo", 99999, nil), fila("Lobato-Forever", 70000, "WARRIOR", true), fila("Sombra", 48000, "WARLOCK"),
    fila("Brisa", 30000, "ROGUE"), fila("Roca", 20000, "PALADIN"), fila("Colmillo", 3000, "PRIEST") },
  [2] = { fila("Colmillo", 36000, "PRIEST"), fila("Roca", 2000, "PALADIN") },
  [7] = { fila("Roca", 60000, "PALADIN"), fila("Lobato", 15000, "WARRIOR", true) },
  [5] = { fila("Brisa", 6, "ROGUE"), fila("Lobato", 2, "WARRIOR", true) },
  [6] = { fila("Colmillo", 4, "PRIEST") },
  [9] = { fila("Lobato", 5, "WARRIOR", true), fila("Sombra", 1, "WARLOCK") },
}
local porTipo = INICIO
local todoSecreto = false
C_DamageMeter = {
  IsDamageMeterAvailable = function() return true, "" end,
  GetCombatSessionFromType = function(_, tipo)
    if todoSecreto then return SECRETO({}) end
    local f = porTipo[tipo] or {}
    return { combatSources = f, maxAmount = 0, totalAmount = 0 }
  end,
  GetCombatSessionFromID = function() return { combatSources = {} } end,
  GetAvailableCombatSessions = function() return {} end,
  GetSessionDurationSeconds = function() return 40 end,
}
GetCVar = function(n) if n == "damageMeterEnabled" then return "1" end return "0" end

-- Lo que sale al chat.
local enviados = {}
SendChatMessage = function(texto, canal) enviados[#enviados + 1] = { texto, canal } end
if C_ChatInfo then C_ChatInfo.SendChatMessage = nil end

PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local Mz = NS_OF("Alfa_Mazmorras")
local D = Mz.D
local Po = Mz.Podio
if N.Entrando then N.Entrando = function() return false end end

local avisos = {}
local avisoBase = K.Aviso
K.Aviso = function(o) avisos[#avisos + 1] = o return avisoBase(o) end
local function avisoPodio()
  for i = #avisos, 1, -1 do if avisos[i].id == "mazmorras.podio" then return avisos[i] end end
  return nil
end
local function abierta()
  local v = Po and Po.Ventana and Po.Ventana()
  return v ~= nil and v:IsShown() and true or false
end
-- 1.5.6 (N7): el final se cuenta una vez: con la tarjeta del resumen de la vuelta a la
-- vista, el podio va en ella («Ver el podio») y no en otro aviso. -> el botón | nil, de dónde
local function botonPodio()
  local a = avisoPodio()
  if a and a.acciones and a.acciones[1] and a.acciones[1].texto == "Ver el podio" then
    return function() a.acciones[1].alClic() end, "aviso"
  end
  local Rs = Mz.ResumenVuelta
  local t = Rs and Rs.Marco and Rs.Marco()
  if t and t:IsShown() and t.Podio and t.Podio:IsShown() then
    return function() FIRE(t.Podio, "OnClick", "LeftButton") end, "tarjeta"
  end
  return nil
end

-- La mazmorra y su jefe final.
local jefe = { id = "639", nombre = "Edwin VanCleef", encuentro = 1059, npc = 639, final = true }
D.MazmorraActual = function() return instancia and "deadmines" or nil end
local jefesMz = D.Jefes
D.Jefes = function(k) if k == "deadmines" then return { jefe } end return jefesMz(k) end

PASO("el podio existe y se puede apagar en Ajustes", function()
  REVISA(type(Po) == "table" and type(Po.Calcular) == "function", "Mazmorras no tiene el podio de la manada")
  REVISA(N.Get(D.ID, "podio") ~= false, "el podio no viene prendido de fábrica")
end)
if type(Po) ~= "table" then PRUEBA_FIN() return end

PASO("al entrar se anota lo que ya traía el medidor", function()
  instancia = true
  local d = N.DatosPersonaje(D.ID)
  d.vuelta, d.podio = nil, nil
  d.crono = d.crono or {}
  d.crono.deadmines = nil
  Mz.Crono.Empezar("deadmines")
  porTipo = INICIO
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  RUN_TIMERS(10)
  local v = d.vuelta
  REVISA(v and type(v.podio0) == "table" and v.podio0.dano and v.podio0.dano.Lobato == 30000,
    "al entrar no se anotó el daño que ya traías: " .. tostring(v and v.podio0 and v.podio0.dano and v.podio0.dano.Lobato))
end)

PASO("el jefe final cae en plena pelea: nada se abre ni sale hasta el fin del combate", function()
  porTipo = FIN
  avisos, enviados = {}, {}
  combate = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  FIRE_EVENT("ENCOUNTER_END", 1059, "Edwin VanCleef", 1, 5, 1)
  RUN_TIMERS(6)
  REVISA(not abierta(), "el podio se abrió en combate")
  REVISA(avisoPodio() == nil, "el aviso del podio se pidió en plena pelea")
  REVISA(#enviados == 0, "algo salió al chat del grupo sin tu clic")
  combate = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  RUN_TIMERS(8)
  local boton, de = botonPodio()
  REVISA(boton ~= nil, "al salir de combate no salió «Ver el podio» (ni aviso ni en la tarjeta de la vuelta)")
  -- 1.5.6 (N7): una sola voz: si va en la tarjeta del resumen, no sale además su aviso.
  REVISA(not (de == "tarjeta" and avisoPodio() ~= nil), "el final se contó dos veces: la tarjeta con el podio y además su aviso")
  REVISA(not abierta(), "el podio se abrió solo, sin tu clic")
  REVISA(#enviados == 0, "algo salió al chat del grupo sin tu clic: " .. tostring(enviados[1] and enviados[1][1]))
end)

-- quién se llevó qué -> { [premio] = nombre }
local function premios(r)
  local out = {}
  for _, g in ipairs(r and r.gente or {}) do
    for _, x in ipairs(g.premios or {}) do out[x.clave] = (out[x.clave] and (out[x.clave] .. "+") or "") .. g.nombre end
  end
  return out
end

PASO("cada premio va a quien toca", function()
  local r = Po.Ultimo()
  REVISA(r and #r.gente == 5, "el podio no trae a los cinco del grupo: " .. tostring(r and #r.gente))
  local p = premios(r)
  REVISA(p.dano == "Sombra", "«Colmillo de la manada» (más daño en la vuelta) fue a " .. tostring(p.dano) .. ", no a Sombra (sin restar lo de antes o con la mascota)")
  REVISA(p.curacion == "Colmillo", "el de más curación fue a " .. tostring(p.curacion))
  REVISA(p.recibido == "Roca", "el de más daño recibido fue a " .. tostring(p.recibido))
  REVISA(p.cortes == "Brisa", "el de más cortes fue a " .. tostring(p.cortes))
  REVISA(p.limpiezas == "Colmillo", "el de más males quitados fue a " .. tostring(p.limpiezas))
  REVISA(p.muertes == "Lobato", "la broma de las caídas fue a " .. tostring(p.muertes))
  for _, g in ipairs(r and r.gente or {}) do
    REVISA(g.nombre ~= "Diablillo", "la mascota subió al podio")
  end
  REVISA(r and r.gente[1] and r.gente[1].nombre == "Colmillo", "al centro debía ir Colmillo (dos premios): " .. tostring(r and r.gente[1] and r.gente[1].nombre))
end)

PASO("con tu clic se abre: modelos 3D a la vista y el ícono de clase de quien está lejos", function()
  local boton = botonPodio()
  REVISA(boton ~= nil, "no hay botón «Ver el podio»")
  if not boton then return end
  boton()
  REVISA(abierta(), "el botón «Ver el podio» no abrió el podio")
  local r = Po.Ultimo()
  local fig = Po.Figuras()
  for lugar, g in ipairs(r and r.gente or {}) do
    local quiere = (g.nombre == "Lobato" or g.nombre == "Colmillo" or g.nombre == "Roca") and "modelo" or "icono"
    REVISA(fig[lugar] == quiere, g.nombre .. " salió con " .. tostring(fig[lugar]) .. " en vez de " .. quiere)
  end
  REVISA(#enviados == 0, "abrir el podio mandó algo al chat")
  local v = Po.Ventana()
  if v and v:IsShown() then SNAP("146-podio", v) end
end)

PASO("«Compartir en el grupo» manda una sola línea, solo con tu clic", function()
  local b = Po.BotonCompartir()
  REVISA(b ~= nil, "no hay botón para compartir")
  if not b then return end
  REVISA(#enviados == 0, "el podio ya había mandado algo al chat")
  FIRE(b, "OnClick", "LeftButton")
  REVISA(#enviados == 1, "el clic mandó " .. #enviados .. " líneas (una sola)")
  local l = enviados[1] or {}
  REVISA(l[2] == "PARTY", "no fue al chat del grupo: " .. tostring(l[2]))
  REVISA(type(l[1]) == "string" and #l[1] < 255 and l[1]:find("Colmillo de la manada: Sombra", 1, true)
    and l[1]:find("Aliento de la manada: Colmillo", 1, true), "la línea no dice los premios: " .. tostring(l[1]))
  -- Un doble clic no manda dos veces.
  FIRE(b, "OnClick", "LeftButton")
  REVISA(#enviados == 1, "un doble clic mandó la línea dos veces")
  -- En combate, el clic no manda nada.
  combate = true
  FIRE(b, "OnClick", "LeftButton")
  combate = false
  REVISA(#enviados == 1, "en combate el clic mandó otra línea")
end)

PASO("una pelea cierra el podio y en combate no se abre", function()
  combate = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  REVISA(not abierta(), "el podio se quedó abierto al empezar la pelea")
  local ok = pcall(SlashCmdList.ALFA, "podio")
  REVISA(ok, "el comando /alfa podio falló")
  REVISA(not abierta(), "/alfa podio lo abrió en combate")
  REVISA(Po.Abrir() == false and not abierta(), "Po.Abrir lo abrió en combate")
  combate = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  RUN_TIMERS(3)
  -- 1.4.8 (U26): lo pediste en combate: se abre una vez al terminar la pelea.
  REVISA(abierta(), "lo pediste en combate y no se abrió al terminar la pelea")
  Po.Cerrar()
  RUN_TIMERS(3)
  REVISA(not abierta(), "se volvió a abrir solo")
end)

PASO("los valores secretos no lo rompen", function()
  -- Algunos números y nombres secretos: no salen, lo demás sí.
  porTipo = {
    [0] = { fila(SECRETO("Sombra"), 48000, "WARLOCK"), fila("Brisa", SECRETO(30000), "ROGUE"), fila("Roca", 20000, "PALADIN") },
    [2] = { SECRETO({}), fila("Colmillo", 36000, "PRIEST") },
  }
  local ok, r = pcall(Po.Calcular, nil, "Minas", "mazmorra")
  REVISA(ok, "con valores secretos el cálculo truena: " .. tostring(r))
  if ok then
    local p = premios(r)
    REVISA(p.dano == "Roca" and p.curacion == "Colmillo", "con secretos, los premios legibles no salieron bien: " .. tostring(p.dano) .. " " .. tostring(p.curacion))
    REVISA(r.oculto == true, "no notó que había valores ocultos")
  end
  -- Todo secreto al terminar: no se ofrece nada adentro; al salir, sí.
  local d = N.DatosPersonaje(D.ID)
  d.crono.deadmines = nil
  Mz.Crono.Empezar("deadmines")
  porTipo = INICIO
  Po.AnotarInicio()
  avisos = {}
  todoSecreto = true
  ok = pcall(Mz.Crono.Fin, "deadmines")
  REVISA(ok, "el fin de la vuelta con todo secreto truena")
  RUN_TIMERS(6)
  REVISA(avisoPodio() == nil, "con todo secreto ofreció un podio vacío")
  todoSecreto = false
  porTipo = FIN
  instancia = false
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  RUN_TIMERS(10)
  REVISA(avisoPodio() ~= nil, "al salir de la mazmorra no ofreció el podio que el juego ocultaba")
  -- Un podio sin nada legible: la ventana lo dice y no truena.
  local okP, que = pcall(Po.Pintar, { lugar = "Minas", gente = { { nombre = "Lobato", yo = true, premios = { { clave = "fiel" } } } }, oculto = true })
  REVISA(okP and que == "vacio", "un podio sin premios no dijo que el juego oculta los números: " .. tostring(que))
  Po.Cerrar()
  -- Nombres del grupo secretos (como en una mazmorra): no truena.
  SECRETOS_PRENDER({ "UnitName" })
  local okS = pcall(Po.Calcular, nil, "Minas", "mazmorra")
  SECRETOS_APAGAR()
  REVISA(okS, "con los nombres del grupo secretos el cálculo truena")
  REVISA(#enviados == 1, "algo salió al chat sin tu clic")
end)

PASO("con el ajuste apagado no se ofrece", function()
  N.Set(D.ID, "podio", false)
  avisos = {}
  local r = Po.Calcular(nil, "Minas", "mazmorra")
  REVISA(Po.Ofrecer(r) == false and avisoPodio() == nil, "con el ajuste apagado se ofreció el podio")
  N.Set(D.ID, "podio", true)
end)

PASO("/alfa podio prueba abre la manada de mentira", function()
  porTipo = {}
  local ok = pcall(SlashCmdList.ALFA, "podio prueba")
  REVISA(ok, "/alfa podio prueba falló")
  REVISA(abierta(), "/alfa podio prueba no abrió el podio")
  local cols = Po.Columnas()
  local vistas = 0
  for _, c in ipairs(cols or {}) do if c:IsShown() then vistas = vistas + 1 end end
  REVISA(vistas == 5, "la prueba no subió a cinco lobos: " .. vistas)
  local v = Po.Ventana()
  if v and v:IsShown() then SNAP("146-podio-prueba", v) end
  REVISA(#enviados == 1, "la prueba mandó algo al chat")
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function()
  RATON_LIMPIO("con el podio abierto")
  Po.Cerrar()
  TIEMPO(5)
  RATON_LIMPIO("al final")
end)

PRUEBA_FIN()
