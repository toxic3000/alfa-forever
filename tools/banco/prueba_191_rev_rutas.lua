-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.1, revisión antes de instalar (rutas y pelea): seis cosas que Alfa decía o hacía mal. Todo por el camino
-- de verdad (eventos, clics y el fondo); de mentira, solo lo que contesta el juego. Con el código de antes, cada paso falla.
--   V1  sin poder medir las placas, con solo la de tu objetivo, la de un amigo o una en secreto: «No veo a otros enemigos»
--   V2  llegas a otra zona y «Aquí cerca hay…» era lo que rendía en la zona de la que saliste
--   V3  a la vuelta de oro le dijiste «Ya no me interesa» y al llegar a otra zona te la volvía a ofrecer
--   V4  quitar otra cosa sin decir por qué alargaba 30 días más el «Está lejos» de hace semanas
--   V5  te tumbó una criatura y la tarjeta decía «Te tumbó otro jugador», porque uno te pegó antes
--   V6  tocabas «Ir» en «Te rinde más…» y la línea se quedaba en el recuadro
-- Y lo que esos arreglos dejaron a medias:
--   V7  la línea «Aquí cerca hay…» seguía en el recuadro ya en otra zona
--   V8  uno neutral que el juego no deja leer (cómo te ve, o si es tu objetivo): «No veo a otros enemigos»
--   V9  te mató una criatura sin nombre o una caída y la culpa era del jugador que te pegó antes
--   V10 quitar otra misión sin decir por qué cambiaba cuál era la que «Ya no me interesa»
dofile("tools/banco/ruta170.lua")
R170.nivel = 38
Enum.DamageMeterType = { DamageDone = 0, DamageTaken = 7, Deaths = 9 }
Enum.DamageMeterSessionType = { Overall = 0, Current = 1, Expired = 2 }
local golpes, muertes = {}, {} -- (muertes: el registro de tu muerte, tipo Deaths)
C_DamageMeter = {
  IsDamageMeterAvailable = function() return true, "" end,
  GetCombatSessionFromType = function() return { combatSources = {}, maxAmount = 0, totalAmount = 0 } end,
  GetCombatSessionFromID = function() return { combatSources = {} } end,
  GetCombatSessionSourceFromType = function(_, tipo) return { combatSpells = tipo == 7 and golpes or tipo == 9 and muertes or {} } end,
  GetAvailableCombatSessions = function() return {} end,
  GetSessionDurationSeconds = function() return 30 end,
}
local cvar = GetCVar
GetCVar = function(n) if n == "damageMeterEnabled" then return "1" end return cvar(n) end
C_Spell = C_Spell or {}
local nombreH = C_Spell.GetSpellName
C_Spell.GetSpellName = function(id) return ({ [12294] = "Golpe mortal", [17253] = "Mordisco" })[id] or (nombreH and nombreH(id)) end
PRUEBA_AREA("1.9.1 revisión: rutas")
local N = R170.Entrar()
RELOJ_FIEL() -- (cada espera con sus segundos: la oferta sale al minuto de llegar)
local K = N.Kit
local Ru, Cb = R170.Ru, NS_OF("Alfa_Combate")
local H, Pt, Ln, EC, Rz, Sh = Ru.Hacer, Ru.ParaTi, Ru.Lineas, Ru.EnCurso, Ru.Rechazos, N.SuHora

local function menu()
  local m = rawget(_G, "AlfaKitMenu")
  return m and m:IsShown() and m or nil
end
local function elegir(v) local m = menu() local fn = m and m.alElegir K.CerrarMenu() if fn then fn(v) end RUN_TIMERS(1) return fn ~= nil end
local function listo() return Pt.Estado() == "listo" end
local function medido(xpHora, oroHora) -- 3 h de misiones en días pasados
  Sh.Olvidar()
  local d = N.DatosPersonaje("suhora")
  d.v, d.dias, d.zonas = 1, { ["20261201"] = { misiones = { s = 10800, x = xpHora * 3, c = oroHora * 3 } } }, {}
  -- (1.9.8: la vuelta de oro compara con lo que sacas contando lo que recoges, que se guarda aparte: aquí, puras monedas)
  d.oro = { ["20261201"] = { misiones = { s = 10800, m = oroHora * 3, b = 0 } } }
end
local function ofertaOro() -- la línea «Aquí cerca hay…», esté o no hasta arriba
  local d
  while true do
    d = Ln.Siguiente()
    if not d or d.clave == "oro" then return d end
    Ln.Quitar(d.clave)
  end
end
-- Dos lugares: ogros de Arathi a 20 s, y el norte de Vega de Tuercespina, con lo que rinde a 8 min
local JUNTO, LEJOS = { 1417, 0.35, 0.60 }, { 1434, 0.38, 0.05 }
local function mirarOro() H.Oro() R170.Correr() return H.Oro() end

PASO("V2: al llegar a otra zona no te ofrece como «aquí cerca» lo de la zona de antes", function()
  Ln.Olvidar() medido(4650, 1300)
  R170.Ir(unpack(JUNTO))
  local o = mirarOro()
  REVISA(o and o.lugar.segundos <= 180, "junto a los ogros no ve oro cerca (el caso no vale)")
  Ln.Olvidar()
  Ru.Personaje().oroOfrecido = nil
  R170.Ir(unpack(LEJOS))
  TIEMPO(62) -- (se ofrece al minuto de llegar)
  local d = ofertaOro()
  REVISA(not d, "en Tuercespina ofrece lo de Arathi: " .. tostring(d and d.titulo .. " | " .. d.texto))
  TIEMPO(45) -- (ya pensado: a 8 min tampoco)
  d = ofertaOro()
  REVISA(not d, "ya pensado, lo sigue ofreciendo: " .. tostring(d and d.texto))
  -- (y no se quedó callado para siempre: de vuelta junto a los ogros, sí)
  Ln.Olvidar()
  Ru.Personaje().oroOfrecido = nil
  R170.Ir(unpack(JUNTO))
  TIEMPO(110)
  REVISA(ofertaOro(), "junto a los ogros ya no ofrece nada")
end)

PASO("V3: a la vuelta de oro dijiste «Ya no me interesa»: no se vuelve a ofrecer al llegar", function()
  Rz.Olvidar() Ln.Olvidar()
  R170.Ir(unpack(JUNTO))
  H.Rato(30)
  R170.Correr(function() return H._.ruta() ~= nil end)
  RUN_TIMERS(3)
  if not REVISA(H._.ruta(), "no se armó la vuelta de oro") then return end
  N.Emitir("SHOW_OPTIONS", "planes")
  R170.Correr()
  CUADROS_JUEGO(1, 30)
  for _, it in ipairs(EC.Lista()) do
    if it.id == "mis-rutas/hacer" then K.CerrarMenu() EC.Quitar(it, { dueno = Ru.PlanesUI.secAhora }) RUN_TIMERS(1) break end
  end
  REVISA(menu() and elegir("nointeresa"), "al quitarla no preguntó por qué")
  REVISA(not H._.ruta(), "la vuelta sigue puesta")
  REVISA(Rz.Razon("hacer") == "nointeresa", "no anotó «Ya no me interesa»: " .. tostring(Rz.Razon("hacer")))
  Ln.Olvidar() medido(4650, 1300)
  Ru.Personaje().oroOfrecido = nil
  mirarOro()
  R170.Ir(unpack(JUNTO))
  TIEMPO(110)
  local d = ofertaOro()
  REVISA(not d, "te ofrece otra vez la vuelta de oro: " .. tostring(d and d.titulo))
  Rz.Olvidar()
end)

PASO("V7: la línea «Aquí cerca hay…» se va del recuadro al cambiar de zona", function()
  Rz.Olvidar() Ln.Olvidar() medido(4650, 1300)
  R170.Ir(unpack(JUNTO))
  mirarOro()
  Ru.Personaje().oroOfrecido = nil
  R170.Ir(unpack(JUNTO))
  TIEMPO(110)
  local d = ofertaOro()
  if not REVISA(d, "junto a los ogros no ofrece nada (el caso no vale)") then return end
  local function enRecuadro()
    CUADROS_JUEGO(1, 30)
    for _, x in ipairs(R170.Textos(R170.Recuadro())) do if tostring(x.t):find(d.titulo, 1, true) then return true end end
    return false
  end
  Ru.Rastreador.Luego()
  TIEMPO(2)
  REVISA(enRecuadro(), "la oferta no se ve en el recuadro (el caso no vale)")
  -- (en la misma zona, unos pasos más allá, sigue)
  R170.Ir(JUNTO[1], JUNTO[2] + 0.02, JUNTO[3])
  TIEMPO(5)
  REVISA(enRecuadro(), "sin salir de la zona, la oferta se quitó")
  -- (a Laderas de Trabalomas, al lado: más lejos, el aviso de un camino peligroso tapa la línea)
  R170.Ir(1424, 0.70, 0.45)
  TIEMPO(5)
  REVISA(not enRecuadro(), "ya en Trabalomas, el recuadro sigue diciendo «" .. d.titulo .. "»")
  REVISA(not Ln.Hay("oro"), "ya en Trabalomas, la oferta de Arathi sigue en la lista")
  Ln.Olvidar()
end)

local function seguirYQuitar()
  local f
  Pt.Pedir()
  R170.Correr(listo)
  for _, x in ipairs(Pt.Lista("nivel") or {}) do if x.qid and x.tipo ~= "mazmorra" then f = x break end end
  if not f then return nil end
  Pt.Ir(f)
  R170.Correr()
  RUN_TIMERS(3)
  N.Emitir("SHOW_OPTIONS", "planes")
  R170.Correr()
  CUADROS_JUEGO(1, 30)
  for _, it in ipairs(EC.Lista()) do
    if it.plan or it.tipo == "plan" or it.id == "mis-rutas/desbloquear" then
      K.CerrarMenu()
      EC.Quitar(it, { dueno = Ru.PlanesUI.secAhora })
      RUN_TIMERS(1)
      return menu() and (f.irA or f.qid)
    end
  end
end

PASO("V4: saltarte la pregunta no alarga los 30 días del «Está lejos» de antes", function()
  Rz.Olvidar() Pt.Olvidar()
  local reloj, dias = time, 0
  time = function(t) if t then return reloj(t) end return reloj() + dias * 86400 end
  local lejana = { familia = "mision", clave = 1, seg = 5000 }
  REVISA(seguirYQuitar() and elegir("lejos"), "la primera no preguntó")
  REVISA(not Rz.Ofrece(lejana), "no aprendió «Está lejos»")
  dias = 20
  REVISA(seguirYQuitar() and elegir("saltar"), "la segunda no preguntó")
  REVISA(not Rz.Ofrece(lejana), "saltarte la pregunta borró «Está lejos»")
  dias = 31
  REVISA(Rz.Ofrece(lejana), "a los 31 días de «Está lejos» sigue sin ofrecer las lejanas")
  time = reloj
  Rz.Olvidar()
end)

PASO("V10: quitar otra misión sin decir por qué no cambia cuál «Ya no me interesa»", function()
  Rz.Olvidar() Pt.Olvidar()
  R170.Ir(1417, 0.506, 0.450)
  local reloj, extra = time, 0
  time = function(t) if t then return reloj(t) end return reloj() + extra end
  local function clave() local k = Ru.Personaje().rechazos.q for c in pairs(k) do local q = c:match("^mision:(%d+)$") if q then return tonumber(q) end end end
  local a, b
  if REVISA(seguirYQuitar() and elegir("nointeresa"), "la primera no preguntó") then
    a = clave()
    extra = 60
    Pt.Olvidar()
    REVISA(seguirYQuitar() and elegir("saltar"), "la segunda no preguntó")
    for c in pairs(Ru.Personaje().rechazos.q) do local q = tonumber(c:match("^mision:(%d+)$")) if q and q ~= a then b = q end end
  end
  if REVISA(a and b, "no quitó dos misiones distintas: " .. tostring(a) .. ", " .. tostring(b)) then
    -- (después quitas muchas más cosas: lo quitado se recuerda una por una solo hasta Rz.QUITADOS)
    for i = 1, Rz.QUITADOS do
      extra = extra + 60
      Rz.AlQuitar({ id = "guia-" .. i }, { familia = "guia", clave = "guia-" .. i })
      K.CerrarMenu()
    end
    REVISA(not Rz.Ofrece({ familia = "mision", clave = a }), "te vuelve a ofrecer la que «Ya no me interesa»")
    REVISA(Rz.Ofrece({ familia = "mision", clave = b }), "da por «Ya no me interesa» la que quitaste sin decir por qué")
  end
  time = reloj
  Rz.Olvidar()
end)

PASO("V6: tocas «Ir» en «Te rinde más…» y la línea se va", function()
  Ln.Olvidar() Pt.OlvidarRitmo()
  R170.Ir(1417, 0.506, 0.450)
  Pt.Pedir() R170.Correr(listo)
  medido(4650, 1300)
  -- (21 min activos a menos de la mitad de tu paso; el reloj adelanta sin correr los cuadros)
  local gt, extra = GetTime, 0
  GetTime = function() return gt() + extra end
  for i = 1, 84 do
    Sh.Senal("misiones")
    extra = extra + 15
    if i % 4 == 0 then N.Emitir("ALFA_XP", 35) end
    Sh.Tic()
  end
  Pt.Pedir() R170.Correr(listo)
  -- (1.9.5: ofrece la tanda completa, que se arma en el fondo, con «Empezar»: sale en el rato siguiente)
  R170.Cuadros(function() if not Ln.Hay("ritmo") then Pt.RevisarRitmo() end return Ln.Hay("ritmo") end, 120, 1)
  local d
  while true do d = Ln.Siguiente() if not d or d.clave == "ritmo" then break end Ln.Quitar(d.clave) end
  if REVISA(d, "a la mitad de tu ritmo no propone nada") then
    CUADROS_JUEGO(1, 30)
    local boton
    local function buscar(f)
      if rawget(f, "alClic") == d.uno[2] and f:IsVisible() then boton = f end
      for _, h in ipairs({ f:GetChildren() }) do buscar(h) end
    end
    buscar(R170.Recuadro())
    if REVISA(boton, "la línea no trae su botón") then FIRE(boton, "OnClick", "LeftButton") end
    RUN_TIMERS(3) R170.Correr() RUN_TIMERS(3)
    REVISA(not Ln.Hay("ritmo"), "ya le diste a su botón y «" .. d.titulo .. "» sigue en el recuadro")
  end
  GetTime = gt
end)

-- Corre fn(caer): caer() te mata con los `golpes` de ahora -> lo guardado de esa caída, el texto de su tarjeta
local otro = { unitName = "Fulano", unitClassFilename = "WARRIOR", isMob = false, isPet = false }
local function conCaidas(fn)
  local Ca = Cb.Caida
  local muerto, tarjeta = false, nil
  local ud, ug, av = UnitIsDead, UnitIsGhost, K.Aviso
  UnitIsDead = function(u) return u == "player" and muerto end
  UnitIsGhost = function() return false end
  K.Aviso = function(o) if o.id == "combate.caida" then tarjeta = o end return av(o) end
  local function caer()
    muerto, tarjeta = true, nil
    FIRE_EVENT("PLAYER_DEAD")
    for _ = 1, 6 do RUN_TIMERS(6) end
    muerto = false
    FIRE_EVENT("PLAYER_UNGHOST")
    local h = Ca.Historia()
    return h[#h], tostring(tarjeta and tarjeta.texto)
  end
  fn(caer)
  UnitIsDead, UnitIsGhost, K.Aviso = ud, ug, av
end

PASO("V5: te tumbó una criatura: el jugador que te pegó antes no es la causa", function() conCaidas(function(caer)
  golpes = { { spellID = 12294, totalAmount = 300, creatureName = "", isDeadly = false, combatSpellDetails = otro },
    { spellID = 17253, totalAmount = 900, creatureName = "Raptor", isDeadly = true, overkillAmount = 40 } }
  local x, t = caer()
  REVISA(x and tostring(x.final):find("Mordisco", 1, true), "no guardó el golpe final: " .. tostring(x and x.final))
  REVISA(x and x.jugador == nil, "te tumbó un raptor y anotó a un jugador " .. tostring(x and x.jugador))
  REVISA(t ~= "nil" and not t:find("otro jugador", 1, true), "la tarjeta culpa a otro jugador: " .. t)
  -- (si el golpe final sí fue del jugador, sí es la causa)
  golpes = { { spellID = 12294, totalAmount = 900, creatureName = "", isDeadly = true, overkillAmount = 40, combatSpellDetails = otro },
    { spellID = 17253, totalAmount = 300, creatureName = "Raptor", isDeadly = false } }
  x, t = caer()
  REVISA(x and x.jugador == "WARRIOR" and t:find("jugador", 1, true), "te tumbó un jugador y no lo dice: " .. t)
end) end)

PASO("V9: sin nombre de criatura, la causa es quien dio el golpe final", function() conCaidas(function(caer)
  local antes = { spellID = 12294, totalAmount = 300, creatureName = "", combatSpellDetails = otro }
  local bicho = { unitName = "", unitClassFilename = "WARRIOR", isMob = true, isPet = false }
  local mago = { unitName = "Zutano", unitClassFilename = "MAGE", isMob = false, isPet = false }
  local CASOS = {
    { "una criatura sin nombre", { spellID = 17253, combatSpellDetails = bicho } },
    { "una caída", {} },
    { "otro jugador", { spellID = 17253, combatSpellDetails = mago }, "MAGE" },
  }
  for _, porMuerte in ipairs({ false, true }) do -- (true: el medidor no marca el golpe mortal; sale del registro de tu muerte)
    for _, c in ipairs(CASOS) do
      local fatal = { totalAmount = 900, creatureName = "", spellID = c[2].spellID, combatSpellDetails = c[2].combatSpellDetails }
      local que = c[1] .. (porMuerte and " (por el registro de tu muerte)" or "")
      antes.isDeadly = nil
      golpes, muertes = { antes, fatal }, {}
      if porMuerte then
        local m = {}
        for k, v in pairs(fatal) do m[k] = v end
        m.isDeadly = true
        muertes = { { spellID = 12294, totalAmount = 300, creatureName = "", isDeadly = false, combatSpellDetails = otro }, m }
      else
        antes.isDeadly, fatal.isDeadly, fatal.overkillAmount = false, true, 40
      end
      local x, t = caer()
      REVISA(x and x.final and t ~= "nil", "te tumbó " .. que .. " y no guardó el golpe final o no salió la tarjeta")
      REVISA(x and x.jugador == c[3], "te tumbó " .. que .. " y anotó " .. tostring(x and x.jugador))
      REVISA((t:find("Te tumbó otro jugador", 1, true) ~= nil) == (c[3] ~= nil), "te tumbó " .. que .. " y la tarjeta dice: " .. t)
    end
  end
  golpes, muertes = {}, {}
end) end)

-- Corre fn(ver): ver(placa) -> la línea del cuadro de tu objetivo con esa otra placa a la vista (sin poder medirlas)
local function conPlacas(fn)
  local Pc = Cb.PuedoCon
  local E = {}
  local function ficha(u) return E[u == "target" and "nameplate1" or u] end
  local guarda = {}
  local function finge(nombre, fn) guarda[nombre] = _G[nombre] _G[nombre] = fn end
  finge("UnitExists", function(u) return u == "player" or ficha(u) ~= nil end)
  finge("UnitCanAttack", function(_, u) local e = ficha(u) if e and e.secreto then return SECRETO(true) end return e ~= nil and not e.amigo end)
  finge("UnitIsDead", function() return false end)
  finge("UnitIsPlayer", function() return false end)
  finge("UnitLevel", function() return 37 end)
  finge("UnitClassification", function() return "normal" end)
  finge("UnitReaction", function(u) local e = ficha(u)
    local r = e and (e.amigo and 5 or e.neutral and 4) or 2
    if e and e.reaccionSecreta then return SECRETO(r) end
    return r
  end)
  finge("UnitIsUnit", function(a, b)
    local e = ficha(a)
    if e and e.cualSecreto and a ~= b then return SECRETO(e == ficha(b)) end
    return a == b or (ficha(a) ~= nil and ficha(a) == ficha(b))
  end)
  finge("UnitGUID", function(u) return "Creature-0-1-0-0-1-" .. tostring(u) end)
  local np = C_NamePlate
  C_NamePlate = { GetNamePlateForUnit = function() return { IsVisible = function() return true end, GetCenter = function() return nil end } end }
  local function ver(segunda)
    E.nameplate1, E.nameplate2 = {}, segunda
    FIRE_EVENT("PLAYER_TARGET_CHANGED")
    Pc.Olvidar()
    local g = { l = {} }
    g.AddLine = function(self, t) self.l[#self.l + 1] = tostring(t) end
    Pc.AlGlobo(g, "target")
    return g.l[1]
  end
  fn(ver)
  C_NamePlate = np
  for k, f in pairs(guarda) do _G[k] = f end
end

PASO("V1: sin poder medir las placas, «No veo a otros enemigos» solo si de verdad vio alguno", function() conPlacas(function(ver)
  local a, b, c = ver(nil), ver({ amigo = true }), ver({ secreto = true })
  REVISA(a == nil, "con solo la placa de tu objetivo dice: " .. tostring(a))
  REVISA(b == nil, "con la placa de un amigo dice: " .. tostring(b))
  REVISA(c == nil, "con uno que el juego no deja leer dice: " .. tostring(c))
  REVISA(ver({ neutral = true }) == "No veo a otros enemigos", "viendo a uno neutral ya no lo dice")
  REVISA(tostring(ver({})):find("Otros a la vista: 1", 1, true), "no cuenta al hostil que tienes a la vista")
end) end)

PASO("V8: con uno neutral que el juego no deja leer, no dice que no ve a otros", function() conPlacas(function(ver)
  local a, b = ver({ neutral = true, reaccionSecreta = true }), ver({ neutral = true, cualSecreto = true })
  REVISA(a == nil, "sin saber cómo te ve ese otro dice: " .. tostring(a))
  REVISA(b == nil, "sin saber si ese otro es tu objetivo dice: " .. tostring(b))
  -- (y lo que sí se lee, se sigue diciendo)
  REVISA(ver({ neutral = true }) == "No veo a otros enemigos", "viendo a uno neutral ya no lo dice")
  REVISA(tostring(ver({})):find("Otros a la vista: 1", 1, true), "no cuenta al hostil que tienes a la vista")
end) end)

Ln.Olvidar()
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
