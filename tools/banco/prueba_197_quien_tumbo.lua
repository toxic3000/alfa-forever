-- Prueba de la 1.9.7 (1, 2 y 8): quién te tumbó y cuántos iban por ti; «Cuidado con este»; y la salida si fue otro jugador.
--
-- En el juego de Toxic el medidor da los golpes sin el nombre de la criatura: la tarjeta decía el golpe y nada más. Ahora la
-- lista de la pelea (Quienes.lua) pone quién era, su nivel y cuántos iban por ti. Con el código de antes: falla.
--   Q1  uno solo: «Te tumbó X (nivel n)», y queda en la historia
--   Q2  dos distintos: «uno de estos»; el que ya venciste en esa pelea no sale
--   Q3  el medidor sí dio el nombre: se le agrega el nivel; una caída de altura no se le achaca a nadie
--   Q4  sin medidor (vacío o secreto) la tarjeta sale con la lista; sin lista, como antes: nada
--   Q5  «Cuidado con este» en su cuadro, en una sola línea, y se olvida al vencerlo tres veces o subir tres niveles
--   Q6  otro jugador: «Otra zona» desde la primera caída, sin su nombre y sin culpar a la misión
--   Q7  con «Aviso si viene uno más» apagado sigue sabiendo quién; en secreto no inventa
--   Q8  los que van por otro (amenaza 0 o 1) no iban por ti; el que te soltó en la pelea ya no cuenta; al morir, cuando el
--       juego borra toda la amenaza un momento antes, los tuyos sí
--   Q9  otro jugador que te apuntó hace rato no te tumbó; el que te siguió apuntando hasta el final, sí
--   Q10 con golpes del medidor pero ninguno mortal, la historia guarda el que más pegó, dicho como aproximado
PRUEBA_AREA("1.9.7 quien tumbo")
Enum.DamageMeterType = { DamageDone = 0, DamageTaken = 7, Deaths = 9 }
Enum.DamageMeterSessionType = { Overall = 0, Current = 1, Expired = 2 }
local golpes, lee = {}, "si"
C_DamageMeter = {
  IsDamageMeterAvailable = function() return true, "" end,
  GetCombatSessionFromType = function() return { combatSources = {}, maxAmount = 0, totalAmount = 0 } end,
  GetCombatSessionFromID = function() return { combatSources = {} } end,
  GetCombatSessionSourceFromType = function(_, tipo)
    if lee == "secreto" then return SECRETO({}) end
    return { combatSpells = lee == "si" and tipo == 7 and golpes or {} }
  end,
  GetAvailableCombatSessions = function() return {} end,
  GetSessionDurationSeconds = function() return 30 end,
}
local cvar = GetCVar
GetCVar = function(n) if n == "damageMeterEnabled" then return "1" end return cvar(n) end
C_Spell = C_Spell or {}
C_Spell.GetSpellName = function(id) return ({ [5308] = "Ejecutar", [133] = "Bola de fuego" })[id] end
PRUEBA_ENTRAR()
local N, K = AlfaNucleo, AlfaNucleo.Kit
local M = NS_OF("Alfa_Combate")
local Ca = M.Caida
local reloj = time()
time = function(t) if t then return os.time(t) end return reloj end
local yo, muerto, combate, oculto = 38, false, false, false
local E = {} -- unidad -> { n, nv, clase, muerto, va, jugador }
local function ficha(u) return E[u] end
UnitExists = function(u) return u == "player" or E[u] ~= nil end
UnitIsDead = function(u) if u == "player" then return muerto end return E[u] ~= nil and E[u].muerto == true end
UnitIsDeadOrGhost = UnitIsDead
UnitIsGhost = function() return false end
UnitCanAttack = function(_, u) return E[u] ~= nil and not muerto end
UnitIsPlayer = function(u) return E[u] ~= nil and E[u].jugador ~= nil end
UnitClass = function(u) if E[u] and E[u].jugador then return "x", E[u].jugador end return "Guerrero", "WARRIOR", 1 end
UnitName = function(u) if u == "player" then return "Lobato" end return E[u] and (oculto and SECRETO(E[u].n) or E[u].n) end
UnitLevel = function(u) if u == "player" then return yo end return E[u] and E[u].nv end
UnitClassification = function(u) return E[u] and E[u].clase or "normal" end
UnitReaction = function() return 2 end
UnitGUID = function(u) if u == "player" then return "Player-1-1" end return E[u] and ("Creature-0-1-0-0-1-" .. E[u].id) end
UnitThreatSituation = function(_, u) if not (E[u] and E[u].va) then return nil end local s = E[u].sit or 3 return oculto and SECRETO(s) or s end
UnitIsUnit = function(a, b)
  if a == b then return true end
  if b == "player" then local u = a:gsub("target$", "") return E[u] ~= nil and (E[u].jugador ~= nil or E[u].apunta == true) and not E[u].lejos end
  return E[a] ~= nil and E[a] == E[b]
end
UnitCastingInfo = function() return "x", "x", 1, 0, 1, false, "g", false end
InCombatLockdown = function() return combate end
UnitAffectingCombat = function(u) return u == "player" and combate end
IsInGroup = function() return false end
IsInInstance = function() return false, "none" end
C_NamePlate = { GetNamePlateForUnit = function() return nil end, GetNamePlates = function() return {} end } -- (como en su juego)
local mapa = 1417
C_Map.GetBestMapForUnit = function() return mapa end
local id = 0
local function pon(u, n, nv, op)
  id = id + 1
  E[u] = { n = n, nv = nv, id = id, va = true }
  for k, v in pairs(op or {}) do E[u][k] = v end
end
local avisos = {}
local av = K.Aviso
K.Aviso = function(o) if o.id == "combate.caida" then avisos[#avisos + 1] = o end return av(o) end
local function empieza() combate = true FIRE_EVENT("PLAYER_REGEN_DISABLED") for u in pairs(E) do FIRE_EVENT("UNIT_THREAT_LIST_UPDATE", u) end end
local function acaba() combate = false FIRE_EVENT("PLAYER_REGEN_ENABLED") end
local function cae()
  local n = #avisos
  muerto = true
  for u, e in pairs(E) do if not e.queda then E[u] = E[u] end end
  acaba()
  FIRE_EVENT("PLAYER_DEAD")
  for u in pairs(E) do FIRE_EVENT("NAME_PLATE_UNIT_REMOVED", u) E[u] = nil end
  for _ = 1, 6 do RUN_TIMERS(6) end
  reloj = reloj + 9000 -- (lejos de la racha)
  local o = #avisos > n and avisos[#avisos] or nil
  muerto = false
  FIRE_EVENT("PLAYER_UNGHOST")
  if o then print("   " .. tostring(o.texto):gsub("\n", " / ")) end
  return o and o.texto or "", o, #avisos - n
end
local function mata(u) E[u].muerto = true FIRE_EVENT("NAME_PLATE_UNIT_REMOVED", u) E[u] = nil end
local function ultima() local h = Ca.Historia() return h[#h] end
local function tiene(t, s) return tostring(t):find(s, 1, true) ~= nil end
local function boton(o, t) for _, b in ipairs(o and o.acciones or {}) do if b.texto == t then return b end end end
local function cuadro(u)
  if M.PuedoCon.Olvidar then M.PuedoCon.Olvidar() end
  local g = { l = {}, c = {} }
  g.AddLine = function(self, t, r) self.l[#self.l + 1] = tostring(t) self.c[#self.c + 1] = r end
  M.PuedoCon.AlGlobo(g, u or "target")
  return g.l, g.c
end

PASO("Q1: uno solo: quién y su nivel, y queda en la historia", function()
  golpes = { { spellID = 5308, totalAmount = 578, creatureName = "", isDeadly = true, overkillAmount = 9 } }
  pon("nameplate1", "Oráculo Murloc", 40)
  empieza()
  local t, o = cae()
  REVISA(tiene(t, "Te tumbó Oráculo Murloc (40)"), "no dice quién ni su nivel: " .. t)
  REVISA(tiene(t, "Ejecutar"), "perdió el golpe final: " .. t)
  local x = ultima()
  REVISA(x and x.quien == "Oráculo Murloc" and x.nivel == "40" and x.iban == 1, "no quedó en la historia: " .. tostring(x and x.quien))
  REVISA(o and Ca.Renglones(o.texto) <= Ca.RENGLONES, "la tarjeta no cabe")
end)

PASO("Q2: dos distintos: «uno de estos», cuántos; el que ya venciste no sale", function()
  pon("nameplate1", "Oráculo Murloc", 39)
  pon("nameplate2", "Guerrero Murloc", 38)
  pon("nameplate3", "Lobo gris", 37)
  pon("nameplate4", "Oso lejano", 37, { va = false })
  empieza()
  mata("nameplate3")
  local t = cae()
  REVISA(tiene(t, "Te tumbó uno de estos: Guerrero Murloc (38), Oráculo Murloc (39)"), "no dice los dos: " .. t)
  REVISA(tiene(t, "Iban 2 por ti"), "no dice cuántos: " .. t)
  REVISA(not tiene(t, "Lobo gris"), "culpa al que ya habías vencido: " .. t)
  REVISA(not tiene(t, "Oso lejano"), "culpa a uno que no iba por ti: " .. t)
  REVISA(ultima().quien == nil and ultima().iban == 2, "le achacó la caída a uno sin saberlo")
end)

PASO("Q3: si el medidor dio el nombre, solo se agrega el nivel; una caída de altura no es de nadie", function()
  golpes = { { spellID = 133, totalAmount = 900, creatureName = "Mago Defias", isDeadly = true, overkillAmount = 50 } }
  pon("nameplate1", "Mago Defias", 41)
  pon("nameplate2", "Bandido Defias", 38)
  empieza()
  local t = cae()
  REVISA(tiene(t, "El golpe final: Bola de fuego, de Mago Defias (nivel 41)."), "no agrega el nivel: " .. t)
  REVISA(not tiene(t, "uno de estos"), "duda de lo que el medidor sí dijo: " .. t)
  golpes = { { spellID = 0, totalAmount = 900, creatureName = "", isDeadly = true, overkillAmount = 50 } }
  pon("nameplate1", "Mago Defias", 41)
  empieza()
  t = cae()
  REVISA(not tiene(t, "Te tumbó"), "le achaca la caída de altura: " .. t)
  REVISA(ultima().quien == nil, "lo guardó como culpable")
end)

PASO("Q4: el medidor vacío o en secreto: sale con la lista; sin lista, como antes", function()
  for _, modo in ipairs({ "vacio", "secreto" }) do
    lee = modo
    pon("nameplate1", "Trol Gurubashi", 39)
    pon("nameplate2", "Trol Gurubashi", 40)
    pon("nameplate3", "Trol Gurubashi", 40)
    empieza()
    local t, o, n = cae()
    REVISA(n == 1, modo .. ": salieron " .. n .. " tarjetas")
    REVISA(tiene(t, "3 × Trol Gurubashi (39-40)") and tiene(t, "Iban 3 por ti") and tiene(t, "uno en uno"), modo .. ": " .. t)
    REVISA(ultima().sin ~= nil and ultima().final == "Trol Gurubashi", modo .. ": no anotó que el medidor falló: " .. tostring(ultima().final))
    empieza()
    local _, _, n2 = cae()
    REVISA(n2 == 0, modo .. ": sin nadie en la lista sacó una tarjeta")
  end
  lee = "si"
end)

PASO("Q5: «Cuidado con este» en su cuadro; se olvida al vencerlo tres veces o al subir tres niveles", function()
  N.DatosPersonaje(M.ID).quienes = nil
  golpes = { { spellID = 5308, totalAmount = 578, creatureName = "" } }
  local function tumba()
    pon("nameplate1", "Chamán Murloc", 38)
    empieza()
    FIRE_EVENT("UNIT_SPELLCAST_START", "nameplate1", "g", 133)
    cae()
  end
  tumba()
  pon("target", "Chamán Murloc", 38, { va = false })
  local l, c = cuadro()
  print("   " .. tostring(l[1]))
  REVISA(#l == 1 and tiene(l[1], "Cuidado con este: ya te tumbó") and tiene(l[1], "córtale Bola de fuego"), "su cuadro dice: " .. tostring(l[1]))
  E.target = nil
  tumba()
  pon("target", "Chamán Murloc", 38, { va = false })
  l, c = cuadro()
  REVISA(tiene(l[1], "te tumbó 2 veces") and math.abs(c[1] - (K.Color("peligro"))) < 0.01, "a la segunda no va en rojo: " .. tostring(l[1]))
  E.mouseover, E.target = E.target, nil
  l = cuadro("mouseover")
  REVISA(#l == 1 and tiene(l[1], "Cuidado con este"), "al pasar el ratón no lo dice")
  pon("mouseover", "Otro Murloc", 38, { va = false })
  REVISA(#cuadro("mouseover") == 0, "lo dice de otro que no te ha tumbado")
  E.mouseover = nil
  for i = 1, 3 do
    pon("nameplate1", "Chamán Murloc", 38)
    empieza()
    mata("nameplate1")
    acaba()
    REVISA((M.Quienes.Cuidado("Chamán Murloc") ~= nil) == (i < 3), "tras vencerlo " .. i .. " veces: " .. tostring(M.Quienes.Cuidado("Chamán Murloc")))
  end
  tumba()
  REVISA(M.Quienes.Cuidado("Chamán Murloc"), "no lo volvió a anotar")
  yo = 41
  REVISA(M.Quienes.Cuidado("Chamán Murloc") == nil, "tres niveles después sigue avisando")
  yo = 38
end)

PASO("Q6: otro jugador: otra zona desde la primera caída, sin nombre y sin culpar a la misión", function()
  local culpa = 0
  local deJugador = AlfaRuta and AlfaRuta.CaidaDeJugador
  if AlfaRuta then AlfaRuta.CaidaDeJugador = function(...) culpa = culpa + 1 return deJugador and deJugador(...) end end
  golpes = { { spellID = 5308, totalAmount = 578, creatureName = "", combatSpellDetails = { unitName = "Fulano", unitClassFilename = "ROGUE", isMob = false, isPet = false } } }
  empieza()
  local t, o = cae()
  REVISA(tiene(t, "otro jugador") and not tiene(t, "Fulano"), "la tarjeta: " .. t)
  local b = boton(o, "Otra zona")
  REVISA(b ~= nil, "no ofrece otra zona desde la primera")
  REVISA(culpa == 1, "no le quitó la culpa a la misión")
  local pedida
  local oz = AlfaRuta and AlfaRuta.OtraZona
  AlfaRuta.OtraZona = function(m) pedida = m return true end
  if b then b.alClic() RUN_TIMERS(1) end
  AlfaRuta.OtraZona = oz
  REVISA(pedida == mapa, "el botón no arma la ruta fuera de esta zona: " .. tostring(pedida))
  -- con el medidor vacío y un jugador que te apuntaba: también, por su clase
  lee = "vacio"
  pon("nameplate1", "Mengano", 40, { jugador = "MAGE" })
  empieza()
  t, o = cae()
  REVISA(tiene(t, "otro jugador") and boton(o, "Otra zona") and not tiene(t, "Mengano"), "sin medidor no lo supo: " .. t)
  REVISA(ultima().jugador == "MAGE" and ultima().quien == nil, "no guardó solo su clase")
  lee = "si"
  -- una criatura normal: a la primera, como siempre
  golpes = { { spellID = 5308, totalAmount = 578, creatureName = "Lobo" } }
  empieza()
  t, o = cae()
  REVISA(boton(o, "Otra zona") == nil and boton(o, "Ver en Combate") ~= nil, "por una criatura ofrece otra zona a la primera")
end)

PASO("Q7: con «viene uno más» apagado sigue sabiendo; en secreto no inventa", function()
  M.SetOpt("vieneUno", false)
  lee = "vacio"
  pon("nameplate1", "Raptor", 37)
  empieza()
  REVISA(tiene(cae(), "Te tumbó Raptor (37)"), "depende de «Aviso si viene uno más»")
  M.SetOpt("vieneUno", true)
  oculto = true
  pon("nameplate1", "Raptor", 37)
  empieza()
  local _, _, n = cae()
  REVISA(n == 0, "con todo en secreto sacó una tarjeta")
  oculto = false
  REVISA(rawget(_G, "BLOQUEOS_BANCO") == nil or #BLOQUEOS_BANCO == 0, "el juego bloquearía algo")
end)
PASO("Q8: solo cuentan los que de verdad iban por ti al final", function()
  lee = "vacio"
  N.DatosPersonaje(M.ID).quienes = nil
  local solo = IsInGroup
  IsInGroup = function() return true end
  for i = 1, 4 do pon("nameplate" .. i, "Bandido Defias", 38, { sit = i % 2 }) end
  empieza()
  local t, _, n = cae()
  REVISA(n == 0, "culpa a cuatro que iban por el tanque: " .. t)
  pon("nameplate1", "Bandido Defias", 38, { sit = 0 })
  pon("nameplate2", "Mago Defias", 39, { sit = 2 })
  pon("nameplate3", "Arquero Defias", 37, { sit = 0, apunta = true })
  empieza()
  t = cae()
  REVISA(tiene(t, "Arquero Defias (37), Mago Defias (39)") and tiene(t, "Iban 2 por ti") and not tiene(t, "Bandido"), "en grupo: " .. t)
  IsInGroup = solo
  -- uno te suelta y sigue vivo a la vista: te tumbó el otro
  pon("nameplate1", "Lobo que se fue", 38)
  pon("nameplate2", "Oso", 38)
  empieza()
  E.nameplate1.va = false
  FIRE_EVENT("UNIT_THREAT_LIST_UPDATE", "nameplate1")
  NOW = NOW + 8
  t = cae()
  REVISA(tiene(t, "Te tumbó Oso (38)") and not tiene(t, "Lobo que se fue") and not tiene(t, "Iban 2"), "culpa al que ya te había soltado: " .. t)
  REVISA(M.Quienes.Cuidado("Oso") and not M.Quienes.Cuidado("Lobo que se fue"), "«Cuidado con este» no quedó en quien fue")
  -- te suelta y vuelve: cuenta
  pon("nameplate1", "Lobo que vuelve", 38)
  empieza()
  E.nameplate1.va = false FIRE_EVENT("UNIT_THREAT_LIST_UPDATE", "nameplate1") NOW = NOW + 8
  E.nameplate1.va = true FIRE_EVENT("UNIT_THREAT_LIST_UPDATE", "nameplate1") NOW = NOW + 8
  REVISA(tiene(cae(), "Te tumbó Lobo que vuelve (38)"), "volvió por ti y no cuenta")
  -- se le fue la placa mientras te pegaba: sigue contando
  pon("nameplate1", "Oso sin placa", 38)
  empieza()
  FIRE_EVENT("NAME_PLATE_UNIT_REMOVED", "nameplate1") E.nameplate1 = nil NOW = NOW + 8
  REVISA(tiene(cae(), "Te tumbó Oso sin placa (38)"), "se le fue la placa y dejó de contar")
  -- al morir, el juego te quita de todas las listas antes de decir que caíste
  pon("nameplate1", "Oso del final", 38)
  empieza()
  NOW = NOW + 8
  E.nameplate1.va = false
  FIRE_EVENT("UNIT_THREAT_LIST_UPDATE", "nameplate1")
  REVISA(tiene(cae(), "Te tumbó Oso del final (38)"), "al morir se borró la amenaza y ya no supo quién fue")
  -- ganas: el que te soltó hace rato no quita la victoria, y no pesa en ella
  M.Quienes.Datos().peleas = {}
  pon("nameplate1", "Lobo suelto", 38)
  pon("nameplate2", "Oso", 38)
  empieza()
  E.nameplate1.va = false
  FIRE_EVENT("UNIT_THREAT_LIST_UPDATE", "nameplate1")
  NOW = NOW + 8
  mata("nameplate2")
  acaba()
  E.nameplate1 = nil
  local p = M.Quienes.Datos().peleas
  REVISA(#p == 1 and p[1][1] == 100 and p[1][2] == 1, "la victoria no se anotó bien: " .. #p)
  lee = "si"
end)

PASO("Q9: un jugador que te apuntó hace rato no te tumbó", function()
  local culpa = 0
  local de = AlfaRuta.CaidaDeJugador
  AlfaRuta.CaidaDeJugador = function() culpa = culpa + 1 end
  lee = "vacio"
  pon("nameplate1", "Mengano", 40, { jugador = "MAGE" })
  empieza()
  FIRE_EVENT("NAME_PLATE_UNIT_REMOVED", "nameplate1") E.nameplate1 = nil
  NOW = NOW + 30
  local t, _, n = cae()
  REVISA(n == 0 and culpa == 0, "culpa a un jugador que se fue hace 30 s: " .. t)
  -- una pelea larga: te apuntó desde el principio y seguía ahí al caer
  pon("nameplate1", "Mengano", 40, { jugador = "MAGE" })
  empieza()
  NOW = NOW + 30
  t = cae()
  REVISA(tiene(t, "otro jugador") and culpa == 1, "tras 30 s de pelea con él ya no lo sabe: " .. t)
  AlfaRuta.CaidaDeJugador = de
  lee = "si"
end)

PASO("Q10: sin golpe mortal, la historia guarda el golpe que más pegó", function()
  golpes = { { spellID = 5308, totalAmount = 578, creatureName = "" } }
  pon("nameplate1", "Raptor", 38)
  empieza()
  cae()
  local x = ultima()
  REVISA(x.final == "Ejecutar" and x.aprox == true and x.quien == "Raptor",
    "guardó " .. tostring(x.final) .. ", aproximado " .. tostring(x.aprox) .. ", quién " .. tostring(x.quien))
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
