-- Prueba de la 1.5.6: combate, curación y La Jauría (equipo 4).
--
-- Lo que se vio en el análisis (docs/notas-1.5.6/analisis-combate-social.md) y
-- aquí no vuelve:
--   N5  un tanque oía 17 sonidos por minuto: el aviso para cortar sonaba con
--       el corte en recarga toda la pelea y la reacción hacía «ping» cada vez;
--       y en el centro «¡Va por tu curandero!» caía sobre el aviso para cortar
--       y «¡Sal de ahí!» sobre el de reacción (Cuidar ni se podía mover);
--   R9  la rotación dejaba tablas nuevas en cada vuelta (85 % de la basura de
--       Alfa en pelea);
--   C11 la piedra de hogar salía en la barra de recargas contando «59:12»;
--   B9  al paladín de reprensión (y al druida feral, al chamán de mejora y al
--       sacerdote de sombras) Curación le ponía curas en el clic izquierdo y el
--       derecho: ya no seleccionaba ni abría el menú;
--   R6  la página de La Jauría abierta se rehacía entera (17 ms) con la manada
--       quieta, solo porque cambiaba el minuto del reloj o una distancia;
--   A3  a cada «¿quién anda?» del censo respondía toda la hermandad a toda la
--       hermandad, y al entrar se preguntaba aunque lo guardado fuera fresco.
PRUEBA_AREA("1.5.6 combate")

---------------------------------------------------------------------------
-- El juego simulado: un guerrero de nivel 40 en grupo
---------------------------------------------------------------------------
local NOMBRES = {
  [6552] = "Patada", [6554] = "Patada", [72] = "Golpe con escudo", [1671] = "Golpe con escudo", [1672] = "Golpe con escudo",
  [6572] = "Revancha", [6574] = "Revancha", [7379] = "Revancha", [11600] = "Revancha", [11601] = "Revancha", [25288] = "Revancha",
  [8690] = "Piedra de hogar", [12292] = "Deseo de muerte",
  [635] = "Luz sagrada", [19750] = "Destello de Luz", [19740] = "Bendición de poderío", [19742] = "Bendición de sabiduría",
  [20217] = "Bendición de reyes", [633] = "Imposición de manos", [7328] = "Redención",
}
local SABE, POR_NOMBRE = {}, {}
for id, n in pairs(NOMBRES) do POR_NOMBRE[n] = POR_NOMBRE[n] or id end
local function sabe(id, nombre)
  SABE[id] = true
  NOMBRES[id] = NOMBRES[id] or nombre or ("Hechizo" .. id)
  POR_NOMBRE[NOMBRES[id]] = POR_NOMBRE[NOMBRES[id]] or id
end
for _, id in ipairs({ 6552, 72, 6572, 8690, 12292 }) do sabe(id) end

local usable, cd = {}, {}
local CD_LISTO = { startTime = 0, duration = 0, isEnabled = true, isActive = false, modRate = 1, isOnGCD = false }
IsPlayerSpell = function(id) return SABE[id] == true end
C_SpellBook = C_SpellBook or {}
C_SpellBook.IsSpellKnown = function(id) return SABE[id] == true end
C_Spell.GetSpellName = function(id) return NOMBRES[id] end
C_Spell.GetSpellInfo = function(x)
  local id = type(x) == "number" and x or POR_NOMBRE[x]
  return id and { spellID = id, name = NOMBRES[id], iconID = 130000 + id } or nil
end
C_Spell.GetSpellTexture = function(id) return 130000 + (tonumber(id) or 0) end
C_Spell.IsSpellUsable = function(id) if usable[id] == nil then return SABE[id] == true, false end return usable[id], false end
C_Spell.IsSpellInRange = function() return true end
C_Spell.GetSpellCooldown = function(id) return cd[id] or CD_LISTO end
C_Spell.GetSpellCooldownDuration = function() return nil end
C_UnitAuras = C_UnitAuras or {}
C_UnitAuras.GetAuraDataBySpellName = function() return nil end
UnitLevel = function() return 40 end
UnitPowerType = function() return 1, "RAGE" end
UnitPower = function() return 45 end
UnitPowerMax = function() return 100 end
local enGrupo = true
IsInGroup = function() return enGrupo end
IsInRaid = function() return false end
GetNumGroupMembers = function() return 5 end
local CL = { player = "WARRIOR", party1 = "PRIEST", party2 = "MAGE", party3 = "ROGUE", party4 = "HUNTER" }
UnitClass = function(u) local c = CL[u] if c then return c, c, 1 end return nil end
local ue = UnitExists
UnitExists = function(u) if u == "target" or CL[u] then return true end return ue(u) end
UnitCanAttack = function(_, u) return u == "target" end
UnitIsDeadOrGhost = function() return false end
UnitIsUnit = function(a, b) return a == b end
UnitHealth = function() return 4000 end
UnitHealthMax = function() return 5000 end
local roles = {}
UnitGroupRolesAssigned = function(u) return roles[u] or "NONE" end
local cast = nil
UnitCastingInfo = function(u)
  if u ~= "target" or not cast then return nil end
  return "Descarga de sombras", "", 136197, cast * 1000, (cast + 2) * 1000, false, "Cast-1", false, 686
end
UnitChannelInfo = function() return nil end
UnitThreatSituation = function() return 3 end
UnitDetailedThreatSituation = function() return true, 3, 100, 100, 1000 end
local combate = false
InCombatLockdown = function() return combate end
local uac = UnitAffectingCombat
UnitAffectingCombat = function(u, ...) if u == "player" then return combate end return uac and uac(u, ...) end
local placas = {}
C_NamePlate = C_NamePlate or {}
C_NamePlate.GetNamePlates = function() return placas end
IsInGuild = function() return true end
local deLaHermandad = { ["amigo"] = true, ["lobo"] = true, ["viejo"] = true }
C_GuildInfo = C_GuildInfo or {}
C_GuildInfo.MemberExistsByName = function(n) return deLaHermandad[(tostring(n):match("^([^%-]+)") or ""):lower()] == true end

local function pelear(si)
  if si == combate then return end
  combate = si
  FIRE_EVENT(si and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
end

PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local Cb = NS_OF("Alfa_Combate")
local Cu = NS_OF("Alfa_Curacion")
local Mn = NS_OF("Alfa_Manada")
FIRE_EVENT("SPELLS_CHANGED")
RUN_TIMERS(3)

-- Los sonidos de Combate (quién los pidió, por la pila).
local sonidos = {}
do
  local s0 = N.Sonido
  N.Sonido = function(id, ...)
    local tr = debug.traceback("", 2)
    local de = tr:match("Alfa_Combate[/\\]([%w_]+%.lua)")
    if de then sonidos[#sonidos + 1] = { de = de, id = id, t = NOW } end
    return s0(id, ...)
  end
end
local function contar(desde, de)
  local n = 0
  for i = desde + 1, #sonidos do if not de or sonidos[i].de == de then n = n + 1 end end
  return n
end
local function texto(fs) return fs and (rawget(fs, "_text") or (fs.GetText and fs:GetText())) or nil end

---------------------------------------------------------------------------
-- N5: peleas más tranquilas
---------------------------------------------------------------------------
PASO("N5: un minuto de pelea con el corte en recarga: 4-5 sonidos como mucho", function()
  for _, id in ipairs({ 6552, 6554, 72, 1671, 1672 }) do cd[id] = { startTime = NOW - 1, duration = 30, isEnabled = true, isActive = true, modRate = 1, isOnGCD = false } end
  FIRE_EVENT("PLAYER_TARGET_CHANGED")
  pelear(true)
  RUN_TIMERS(2)
  local desde = #sonidos
  local t0 = NOW
  local quieto = {}
  for s = 0, 59 do
    NOW = t0 + s
    -- Revancha usable 5 s de cada 6 (tras cada esquiva o bloqueo).
    local r = (s % 6) < 5
    if usable[6572] ~= r then usable[6572] = r FIRE_EVENT("SPELL_UPDATE_USABLE") end
    -- El enemigo lanza algo que se puede cortar cada 8 s (2 s de lanzamiento); el corte sigue en recarga.
    for _, id in ipairs({ 6552, 6554, 72, 1671, 1672 }) do cd[id].startTime = NOW - 1 end
    if s % 8 == 0 then cast = NOW FIRE_EVENT("UNIT_SPELLCAST_START", "target", "Cast-1", 686)
    elseif s % 8 == 2 and cast then cast = nil FIRE_EVENT("UNIT_SPELLCAST_STOP", "target", "Cast-1", 686) end
    if s % 8 == 1 then
      local f = rawget(_G, "AlfaCombateCorte")
      quieto[#quieto + 1] = f and f:IsShown() and texto(f.Titulo) or "(sin aviso)"
    end
    RUN_TIMERS(1)
  end
  local corte, reaccion, total = contar(desde, "Corte.lua") + contar(desde, "Combate.lua"), contar(desde, "Reacciones.lua"), contar(desde)
  print(("   60 s de pelea con el corte en recarga: %d sonidos (corte %d, reacción %d); el aviso dice «%s»"):format(total, corte, reaccion, tostring(quieto[1])))
  REVISA(corte == 0, ("con tu corte en recarga toda la pelea el aviso para cortar sonó %d veces"):format(corte))
  REVISA(total <= 5, ("un minuto de pelea dio %d sonidos de Combate (meta: 4-5)"):format(total))
  REVISA(quieto[1] == "¡Está lanzando!", "con tu corte en recarga el aviso grita: " .. tostring(quieto[1]))
end)

PASO("N5: con el corte listo, suena una vez por lanzamiento y dice «¡Córtalo!»", function()
  for _, id in ipairs({ 6552, 6554, 72, 1671, 1672 }) do cd[id] = nil end
  local desde = #sonidos
  cast = NOW FIRE_EVENT("UNIT_SPELLCAST_START", "target", "Cast-1", 686)
  local f = rawget(_G, "AlfaCombateCorte")
  local t = f and f:IsShown() and texto(f.Titulo)
  NOW = NOW + 0.2
  RUN_TIMERS(1) -- (el banco adelanta 1 s por vuelta: el lanzamiento dura 2)
  local n = contar(desde, "Combate.lua") + contar(desde, "Corte.lua")
  REVISA(n == 1, ("con el corte listo, el aviso sonó %d veces en un lanzamiento (debía ser 1)"):format(n))
  REVISA(t == "¡Córtalo!", "con el corte listo el aviso no dice «¡Córtalo!»: " .. tostring(t))
  cast = nil FIRE_EVENT("UNIT_SPELLCAST_STOP", "target", "Cast-1", 686)
  RUN_TIMERS(2)
  pelear(false)
  RUN_TIMERS(2)
end)

PASO("N5: los avisos del centro no se enciman y «¡Va por tu curandero!» se puede mover", function()
  local cuidar = rawget(_G, "AlfaCombateCuidar")
  REVISA(cuidar ~= nil, "«¡Va por tu curandero!» no está armado al entrar (no se puede acomodar antes del primer aviso)")
  local e = K.MovibleDe and K.MovibleDe("cuidar")
  REVISA(e ~= nil and e.marco == cuidar, "«¡Va por tu curandero!» no se puede mover (no está en «Acomodar la pantalla»)")
  REVISA(rawget(_G, "AlfaCombateSalDeAhi") ~= nil, "«¡Sal de ahí!» no está armado al entrar")
  -- Todos a la vista, en su lugar de fábrica.
  Cb.Desbloquear(true)
  if Cb.Cuidar and Cb.Cuidar.Avisar then Cb.Cuidar.Avisar("Luna") end
  if Cb.SalDeAhi and Cb.SalDeAhi.Probar then Cb.SalDeAhi.Probar() end
  if Cb.Reacciones and Cb.Reacciones.Probar then Cb.Reacciones.Probar() end
  local marcos = {}
  for _, nombre in ipairs({ "AlfaCombateCuidar", "AlfaCombateCorte", "AlfaCombateSalDeAhi", "AlfaCombateAviso",
    "AlfaCombateRotacion", "AlfaCombateGolpe", "AlfaCombateRecargas", "AlfaCombateAmenaza", "AlfaCombateEfectos" }) do
    local f = rawget(_G, nombre)
    if f and f:IsShown() then
      local l, b, w, h = f:GetRect()
      if l and w and w > 4 and h > 4 then marcos[#marcos + 1] = { n = nombre, l = l, b = b, w = w, h = h } end
      -- La línea del porqué cuelga bajo el ícono de la rotación (unos 20 de alto).
      if nombre == "AlfaCombateRotacion" and l then
        marcos[#marcos + 1] = { n = "porqué de la rotación", l = l, b = b - 3 - 20, w = 240, h = 20 }
      end
    end
  end
  local enc = {}
  for i = 1, #marcos do
    for j = i + 1, #marcos do
      local a, c = marcos[i], marcos[j]
      local ox = math.min(a.l + a.w, c.l + c.w) - math.max(a.l, c.l)
      local oy = math.min(a.b + a.h, c.b + c.h) - math.max(a.b, c.b)
      if ox > 2 and oy > 2 and not (a.n == "AlfaCombateRotacion" and c.n == "porqué de la rotación") then
        enc[#enc + 1] = ("%s con %s (%.0fx%.0f)"):format(a.n, c.n, ox, oy)
      end
    end
  end
  print(("   %d marcos del centro a la vista; encimados: %s"):format(#marcos, #enc > 0 and table.concat(enc, "; ") or "ninguno"))
  REVISA(#marcos >= 6, "no se vieron los marcos del centro (" .. #marcos .. ")")
  REVISA(#enc == 0, "avisos del centro encimados: " .. table.concat(enc, "; "))
  Cb.Desbloquear(false)
  if cuidar then cuidar:Hide() end
  local sd = rawget(_G, "AlfaCombateSalDeAhi")
  if sd then sd:Hide() end
  RUN_TIMERS(2)
end)

---------------------------------------------------------------------------
-- R9: la rotación sin tablas nuevas por vuelta
---------------------------------------------------------------------------
PASO("R9: la prioridad de la rotación casi no deja basura", function()
  local P, R = Cb.Prioridad, Cb.Rotacion
  for _, rama in ipairs(Cb.PRIORIDADES.WARRIOR or {}) do for _, x in ipairs(rama.lista) do sabe(x.id) end end
  FIRE_EVENT("SPELLS_CHANGED")
  RUN_TIMERS(2)
  P.Olvidar()
  usable[6572] = true
  pelear(true)
  R.Ver()
  REVISA(P.Hay(), "el guerrero no tiene lista de prioridad")
  -- El juego simulado ya no crea nada (lo del juego no cuenta): solo la basura de Alfa.
  local VUELTAS = 300
  collectgarbage("collect") collectgarbage("stop")
  local m0 = collectgarbage("count")
  for _ = 1, VUELTAS do
    NOW = NOW + 0.15
    P.Calcular(3)
  end
  local kb = collectgarbage("count") - m0
  local m1 = collectgarbage("count")
  for _ = 1, VUELTAS do
    NOW = NOW + 0.15
    R.Actualizar()
  end
  local kbR = collectgarbage("count") - m1
  collectgarbage("restart")
  print(("   %d vueltas: Prioridad.Calcular %.1f KB (%.2f KB cada una); Rotacion.Actualizar %.1f KB (%.2f KB cada una)"):format(VUELTAS, kb, kb / VUELTAS, kbR, kbR / VUELTAS))
  REVISA(kb / VUELTAS < 0.3, ("la prioridad deja %.2f KB de basura en cada vuelta (cada 0,15 s en pelea)"):format(kb / VUELTAS))
  REVISA(kbR / VUELTAS < 0.5, ("la rotación deja %.2f KB de basura en cada vuelta"):format(kbR / VUELTAS))
  -- Lo que se reusa no cambia lo que sale: la misma lista dos veces seguidas.
  local a = P.Calcular(3)
  local ids1 = {}
  for i, x in ipairs(a) do ids1[i] = x.id end
  local b = P.Calcular(3)
  local ids2 = {}
  for i, x in ipairs(b) do ids2[i] = x.id end
  REVISA(table.concat(ids1, ",") == table.concat(ids2, ",") and #ids1 > 0, "la prioridad cambió entre dos vueltas iguales: " .. table.concat(ids1, ",") .. " / " .. table.concat(ids2, ","))
  pelear(false)
  RUN_TIMERS(2)
end)

---------------------------------------------------------------------------
-- C11: lo que tarda más de 10 min no va en la barra
---------------------------------------------------------------------------
PASO("C11: la piedra de hogar e Imposición de manos no salen en la barra de recargas; Temeridad sí", function()
  local Rg = Cb.Recargas
  sabe(556, "Retorno astral") sabe(1719, "Temeridad")
  local function cdDe(id, dur) cd[id] = { startTime = NOW, duration = dur, isEnabled = true, isActive = true, modRate = 1, isOnGCD = false } end
  cdDe(8690, 3600) cdDe(633, 3600) cdDe(556, 900) cdDe(1719, 1800) cdDe(12292, 180)
  for _, id in ipairs({ 8690, 633, 556, 1719, 12292 }) do Rg.Revisar(id) end
  local hay = {}
  for _, x in ipairs(Rg.Activas()) do hay[x.nombre] = true end
  REVISA(not hay["Piedra de hogar"], "la piedra de hogar (60 min) sale en la barra de recargas")
  REVISA(not hay["Imposición de manos"], "Imposición de manos (60 min) sale en la barra de recargas")
  REVISA(not hay["Retorno astral"], "Retorno astral (para viajar) sale en la barra de recargas")
  REVISA(hay["Temeridad"] and hay["Deseo de muerte"], "Temeridad (30 min) o Deseo de muerte (3 min) ya no salen en la barra de recargas")
  local enPagina = false
  for _, x in ipairs(Rg.Conocidas()) do if x.nombre == "Piedra de hogar" then enPagina = true end end
  REVISA(enPagina, "la piedra de hogar tampoco sale en la página de Combate")
  for _, id in ipairs({ 8690, 633, 556, 1719, 12292 }) do cd[id] = nil end
  Rg.Pintar()
end)

---------------------------------------------------------------------------
-- B9: los clics de Curación según tu papel
---------------------------------------------------------------------------
PASO("B9: el paladín de reprensión selecciona con el izquierdo y abre el menú con el derecho", function()
  for _, id in ipairs({ 635, 19750, 19740, 19742, 20217, 633, 7328 }) do sabe(id) end
  local E = N.Equipo
  REVISA(type(E) == "table", "no está N.Equipo (Alfa_Builds)")
  if type(E) ~= "table" then return end
  local rama, fuente = "retribution", "talentos"
  local function como(clase)
    CL.player = clase
    if Cu.OlvidarConocidos then Cu.OlvidarConocidos() end
    local d = Cu.Datos()
    d.mapa, d.preajuste, d.preajusteAuto, d.mapaActivo = nil, nil, nil, nil
    Cu.Inicial()
    return d
  end
  CON(E, { Rama = function() return rama, rama, fuente end }, function()
    local d = como("PALADIN")
    local m = d.mapa or {}
    print(("   paladín de reprensión: preajuste %s, izquierdo %s, derecho %s"):format(tostring(d.preajuste), tostring(m["1"] and m["1"].t), tostring(m["2"] and m["2"].t)))
    REVISA(m["1"] and m["1"].t == "target", "el clic izquierdo del paladín de reprensión no selecciona: " .. tostring(m["1"] and m["1"].t))
    REVISA(m["2"] and m["2"].t == "menu", "el clic derecho del paladín de reprensión no abre el menú: " .. tostring(m["2"] and m["2"].t))
    -- El sagrado sí cura con el izquierdo.
    rama = "holy"
    d = como("PALADIN")
    REVISA(d.preajuste == "curar" and d.mapa["1"] and d.mapa["1"].t == "spell", "el paladín sagrado ya no cura con el clic izquierdo")
    -- Su papel en el grupo manda sobre sus talentos.
    rama = "retribution"
    roles.player = "HEALER"
    d = como("PALADIN")
    REVISA(d.preajuste == "curar", "con el papel de sanador en el grupo, el paladín no cura con sus clics")
    roles.player = nil
    -- Sin talentos (nivel 5) no se sabe: como siempre, cura. Al poner sus puntos en Reprensión, cambia solo.
    fuente = "fabrica"
    d = como("PALADIN")
    REVISA(d.preajuste == "curar", "sin talentos, el paladín ya no empieza curando")
    fuente = "talentos"
    Cu.RevisarPapel()
    REVISA(d.preajuste == "buffs" and d.mapa["1"].t == "target", "al poner sus puntos en Reprensión, los clics que puso Alfa no cambiaron")
    -- Lo que tú cambiaste no se toca.
    rama = "holy"
    d = como("PALADIN")
    d.mapa["1"] = { t = "spell", id = 19750 }
    rama = "retribution"
    Cu.RevisarPapel()
    REVISA(d.preajuste == "curar" and d.mapa["1"].id == 19750, "Alfa cambió los clics que el jugador ajustó a mano")
    -- Un preajuste de antes de la 1.5.6 (sin la marca de Alfa) tampoco.
    rama = "holy"
    d = como("PALADIN")
    d.preajusteAuto = nil
    rama = "retribution"
    Cu.RevisarPapel()
    REVISA(d.preajuste == "curar", "Alfa cambió un preajuste de antes de la 1.5.6")
  end)
  CL.player = "WARRIOR"
  if Cu.OlvidarConocidos then Cu.OlvidarConocidos() end
  RUN_TIMERS(2)
end)

---------------------------------------------------------------------------
-- R6: la página de La Jauría no se rehace entera por el reloj
---------------------------------------------------------------------------
PASO("R6: la página de La Jauría abierta solo repinta lo que cambió", function()
  local P = Mn.Pagina
  local lobos = {
    { clave = "luna", nombre = "Luna", tipo = "cerca", map = 1429, x = 0.42, y = 0.65, dist = 40, zona = "Bosque de Elwynn", nivel = 20, clase = "DRUID", conectado = true },
  }
  local function manada()
    local out = {}
    for i, f in ipairs(lobos) do
      local c = {}
      for k, v in pairs(f) do c[k] = v end
      out[i] = c
    end
    return out
  end
  local rehechas = 0
  local r0 = N.RehacerPagina
  CON(Mn.Gente, { Manada = manada }, function()
    CON(N, { RehacerPagina = function(...) rehechas = rehechas + 1 return r0(...) end }, function()
      A.Fire("SHOW_OPTIONS", "manada")
      RUN_TIMERS(3)
      REVISA(P.view and P.view:IsVisible(), "no se abrió la página de La Jauría")
      local function revisar()
        if P.Revisar then return P.Revisar() end
        RUN_TIMERS(1) -- (antes de la 1.5.6: el reloj de la página)
      end
      revisar()
      rehechas = 0
      -- Tres minutos con la manada quieta, con el reloj de Alfa a su paso (20
      -- cuadros por segundo): cambia el minuto del reloj, la Red y corren las
      -- vueltas de La Jauría (las hazañas, cada minuto).
      local Rl = N.Reloj
      BANCO_RELOJ_REAL = true
      for _ = 1, 180 * 20 do
        NOW = NOW + 0.05
        if Rl and Rl.marco then FIRE(Rl.marco, "OnUpdate", 0.05) end
      end
      BANCO_RELOJ_REAL = nil
      print(("   3 minutos con la manada quieta: %d rehechas"):format(rehechas))
      REVISA(rehechas == 0, ("con la manada quieta, la página se rehízo entera %d veces en 3 minutos"):format(rehechas))
      -- Luna se acerca: su tarjeta dice la distancia nueva, sin rehacer la página.
      rehechas = 0
      lobos[1].dist = 75
      local c0 = os.clock()
      local r = revisar()
      print(("   Luna se acerca: %s en %.1f ms (rehacer entera: unos 17 ms)"):format(tostring(r), (os.clock() - c0) * 1000))
      local U = Mn.U
      local ok = false
      local t = P.ui and P.ui.tablero
      for _, c in ipairs(t and t.Rejilla.elementos or {}) do
        local tx = texto(c.Texto) or ""
        if tx:find(U.TextoDistancia(75), 1, true) then ok = true end
      end
      REVISA(rehechas == 0, "al moverse un lobo la página se rehízo entera")
      REVISA(ok, "la tarjeta de Luna no dice su distancia nueva (" .. tostring(U.TextoDistancia(75)) .. ")")
      -- Llega otro lobo: ahí sí se rehace.
      lobos[2] = { clave = "sol", nombre = "Sol", tipo = "cerca", map = 1429, x = 0.5, y = 0.5, dist = 300, zona = "Bosque de Elwynn", nivel = 22, clase = "MAGE", conectado = true }
      rehechas = 0
      revisar()
      REVISA(rehechas == 1, ("al llegar otro lobo la página no se rehízo (%d)"):format(rehechas))
    end)
  end)
  A.Fire("HIDE_OPTIONS")
  local O = N.Ventana
  if O and O.frame and O.frame.Hide then O.frame:Hide() end
  RUN_TIMERS(2)
end)

---------------------------------------------------------------------------
-- A3: La Jauría se ve viva y no satura a la hermandad
---------------------------------------------------------------------------
PASO("A3: el censo responde solo a quien pregunta y no pregunta de más", function()
  local Ce = Mn.Censo
  local Red = AlfaManada.Red
  local hermandad, susurros = {}, {}
  CON(Red, {
    EnviarHermandad = function(clave, tipo, tx) hermandad[#hermandad + 1] = tipo .. "|" .. tostring(tx) return true end,
    EnviarLibre = function(clave, tipo, tx, destino) susurros[#susurros + 1] = { tx = tipo .. "|" .. tostring(tx), a = destino } return true end,
  }, function()
    -- Un lobo de 1.5.6 pregunta «¿quién anda? respóndeme a mí».
    Ce.AlMensaje("lobo", "Lobo-Reino", { "q", "w" }, "GUILD")
    RUN_TIMERS(3)
    local aTodos = 0
    for _, m in ipairs(hermandad) do if m:find("^k|v|") then aTodos = aTodos + 1 end end
    REVISA(aTodos == 0, "a «¿quién anda?» se respondió a toda la hermandad")
    REVISA(#susurros == 1 and susurros[1].a == "Lobo-Reino" and susurros[1].tx:find("^k|v|"), "la respuesta no le llegó por susurro a quien preguntó")
    -- Un Alfa de antes (sin «w») recibe la respuesta como siempre, por la hermandad.
    NOW = NOW + 200
    hermandad, susurros = {}, {}
    Ce.AlMensaje("viejo", "Viejo-Reino", { "q" }, "GUILD")
    RUN_TIMERS(3)
    REVISA(#hermandad == 1 and hermandad[1]:find("^k|v|") and #susurros == 0, "a un Alfa de antes ya no se le responde")
    -- Al entrar con lo guardado fresco (un /reload) no se pregunta.
    hermandad = {}
    local d = N.Datos("manada")
    d.censo = { amigo = { nombre = "Amigo", version = "1.5.6", t = time() - 60 } }
    Ce.Preguntar()
    REVISA(#hermandad == 0, "con lo guardado de hace un minuto se volvió a preguntar a toda la hermandad")
    d.censo = { amigo = { nombre = "Amigo", version = "1.5.6", t = time() - 3600 } }
    Ce.Preguntar()
    REVISA(#hermandad == 1 and hermandad[1] == "k|q|w", "con lo guardado viejo no se preguntó «respóndeme a mí»: " .. tostring(hermandad[1]))
    -- Una respuesta por susurro: solo de alguien de tu hermandad y tras tu pregunta.
    Ce.AlMensaje("extrano", "Extrano-Reino", { "v", "9.9.9", "20", "0" }, "WHISPER")
    Ce.AlMensaje("amigo", "Amigo-Reino", { "v", "1.5.7", "30", "0" }, "WHISPER")
    REVISA(d.censo.extrano == nil, "se anotó la respuesta por susurro de alguien que no es de tu hermandad")
    REVISA(d.censo.amigo and d.censo.amigo.version == "1.5.7", "no se anotó la respuesta por susurro de tu hermandad")
    NOW = NOW + 300
    Ce.AlMensaje("lobo", "Lobo-Reino", { "v", "1.5.7", "30", "0" }, "WHISPER")
    REVISA(d.censo.lobo == nil, "se anotó una respuesta por susurro sin haber preguntado")
    d.censo = {}
  end)
end)

PASO("A3: lo vacío de La Jauría dice cómo prenderlo", function()
  local P = Mn.Pagina
  N.Set("manada", "compartir", false)
  A.Fire("SHOW_OPTIONS", "manada")
  RUN_TIMERS(3)
  local b = P.ui and P.ui.guaridasVivo
  REVISA(b and b.VacioBoton and b.VacioBoton:IsShown(), "«Las guaridas de la manada» sin compartir no trae el botón para prenderlo")
  -- Compartes, nadie se deja ver, pero tu hermandad sí usa Alfa (el censo):
  -- la tarjeta de arriba dice por qué no los ves, no «nadie a la vista».
  N.Set("manada", "compartir", true)
  local tres = { { nombre = "A" }, { nombre = "B" }, { nombre = "C" } }
  CON(Mn.Red, { Via = function() return "canal" end, PuedeEnviar = function() return true end }, function()
    CON(Mn.Gente, { Manada = function() return {} end }, function()
      CON(Mn.Censo, { Conectados = function() return tres end }, function()
        NS_OF("Alfa_Manada").Avisar()
        RUN_TIMERS(2)
        local t = P.ui and P.ui.tablero
        local titulo = t and t.Accion and t.Accion.Titulo and texto(t.Accion.Titulo) or ""
        print("   la tarjeta de arriba: «" .. tostring(titulo) .. "»")
        REVISA(titulo:find("3 lobos de tu hermandad", 1, true), "con 3 lobos de tu hermandad usando Alfa, la tarjeta dice: " .. tostring(titulo))
      end)
    end)
  end)
  N.Set("manada", "compartir", false)
  A.Fire("HIDE_OPTIONS")
  local O = N.Ventana
  if O and O.frame and O.frame.Hide then O.frame:Hide() end
  RUN_TIMERS(2)
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
