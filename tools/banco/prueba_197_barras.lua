-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.7 (punto 11): tu recurso y tu lanzamiento, en barras propias, movibles y apagadas de fábrica.
--
--   B1  de fábrica no existen ni escuchan nada; la página trae sus dos interruptores
--   B2  energía y puntos de combo del pícaro, en pelea y con enemigo; sin él, no se ve
--   B3  con todo en secreto, la barra, el número y las casillas reciben lo secreto tal cual (nada se compara)
--   B4  lanzar: avanza, dice lo que falta, latencia en la orilla; un golpe la retrasa y dice cuánto
--   B5  interrumpido en rojo, llegue el aviso antes o después del fin; fallar otra tecla no la quita
--   B6  lo canalizado se vacía; soltarlo no es un corte; cortarlo, sí
--   B7  tiempos en secreto: avanza sin número y se va cuando el juego deja de darlo; sin GetNetStats, sin orilla
--   B8  se mueven con los demás marcos, no se enciman con ellos y al terminar no corre nada por cuadro
-- Con el código de antes no existen: falla.
dofile("tools/banco/ruta170.lua")
PRUEBA_AREA("1.9.7 barras")
local CLASE, TIPO, PODER, COMBOS, ENEMIGO = "ROGUE", { 3, "ENERGY" }, 60, 2, false
local S = function(v) return v end
local uc = UnitClass
UnitClass = function(u, ...) if u == "player" then return CLASE, CLASE, 4 end return uc(u, ...) end
UnitPowerType = function() return TIPO[1], TIPO[2] end
UnitPower = function(_, t) if t == 4 then return S(COMBOS) end return S(PODER) end
UnitPowerMax = function() return S(100) end
GetComboPoints = function() return S(COMBOS) end
local ue, ua, ud = UnitExists, UnitCanAttack, UnitIsDeadOrGhost
UnitExists = function(u) if u == "target" then return ENEMIGO end return ue(u) end
UnitCanAttack = function(a, u) if u == "target" then return ENEMIGO end return ua and ua(a, u) end
UnitIsDeadOrGhost = function(u) if u == "target" then return false end return ud and ud(u) end
local lanza, canal
UnitCastingInfo = function(u)
  if u ~= "player" or not lanza then return nil end
  return S(lanza.n), S(lanza.n), S(136197), S(lanza.ini), S(lanza.fin), false, S(lanza.g), false, S(686), 1, 0
end
UnitChannelInfo = function(u)
  if u ~= "player" or not canal then return nil end
  return S(canal.n), S(canal.n), S(136197), S(canal.ini), S(canal.fin), false, false, S(689)
end
GetNetStats = function() return 0, 0, 40, 100 end
local N = R170.Entrar()
local Cb = NS_OF("Alfa_Combate")
local B = Cb.BarrasPropias
if not REVISA(B, "no hay barras propias") then return PRUEBA_FIN() end
local R, C = function() return rawget(_G, "AlfaCombateRecurso") end, function() return rawget(_G, "AlfaCombateLanzar") end
local function ev(e, ...) FIRE_EVENT(e, "player", ...) end
local function cuadro() local f = C() local fn = f and f:GetScript("OnUpdate") if fn then fn(f, 0.016) end end
local function ahora() return math.floor(GetTime() * 1000) end
local G = 0
local function empieza(seg, nombre) G = G + 1 lanza = { n = nombre or "Descarga", ini = ahora(), fin = ahora() + seg * 1000, g = "Cast-" .. G } ev("UNIT_SPELLCAST_START", lanza.g, 686) end

PASO("B1: apagadas de fábrica", function()
  REVISA(N.Get("combate", "barraRecurso") == false and N.Get("combate", "barraLanzar") == false, "no vienen apagadas")
  ENEMIGO = true FIRE_EVENT("PLAYER_TARGET_CHANGED") empieza(2) RUN_TIMERS(1)
  REVISA(not R() and not C(), "apagadas, se armaron")
  lanza, ENEMIGO = nil, false
end)

PASO("B2: energía y puntos de combo", function()
  N.PonerAjuste("combate.barraRecurso", true) RUN_TIMERS(1)
  REVISA(not (R() and R():IsShown()), "sin pelea ni enemigo, sale")
  ENEMIGO = true FIRE_EVENT("PLAYER_TARGET_CHANGED")
  local f = R()
  if not REVISA(f and f:IsShown(), "con un enemigo elegido no sale") then return end
  REVISA(f.Barra._value == 60 and f.Barra._max2 == 100 and f.Texto:GetText() == "60", "no dice 60 de 100: " .. tostring(f.Texto:GetText()))
  REVISA(f:GetAlpha() < 1, "fuera de pelea no va más clara")
  local n = 0
  for i, p in ipairs(f.Puntos) do if p:IsShown() and p._min == i - 1 and p._max2 == i and p._value >= i then n = n + 1 end end
  REVISA(#f.Puntos == 5 and n == 2, "no hay 2 de 5 puntos llenos: " .. n)
  PODER, COMBOS = 35, 5 ev("UNIT_POWER_FREQUENT", "ENERGY")
  REVISA(f.Texto:GetText() == "35" and f.Puntos[5]._value == 5 and f.Puntos[1].alfaLleno, "no siguió a la energía o a los puntos")
  CLASE, TIPO = "WARRIOR", { 1, "RAGE" } ev("UNIT_DISPLAYPOWER")
  REVISA(not f.Puntos[1]:IsShown(), "el guerrero tiene puntos de combo")
  CLASE, TIPO = "DRUID", { 0, "MANA" } ev("UNIT_DISPLAYPOWER") REVISA(not f.Puntos[1]:IsShown(), "el druida sin forma de gato tiene puntos")
  TIPO = { 3, "ENERGY" } ev("UNIT_DISPLAYPOWER") REVISA(f.Puntos[1]:IsShown(), "el druida en gato no tiene puntos")
  CLASE = "ROGUE"
end)

PASO("B3: todo en secreto", function()
  local f = R()
  S = SECRETO COMBOS = 3
  ev("UNIT_POWER_UPDATE", "ENERGY")
  REVISA(issecretvalue(f.Barra._value) and issecretvalue(f.Barra._max2), "la barra no recibió lo secreto")
  REVISA(issecretvalue(f.Puntos[3]._value) and f.Puntos[3]._min == 2, "las casillas no recibieron lo secreto")
  S = function(v) return v end
  local real = GetComboPoints
  GetComboPoints = nil ev("UNIT_POWER_UPDATE", "COMBO_POINTS")
  REVISA(f.Puntos[3]._value == 3, "sin GetComboPoints no usa la otra lectura")
  GetComboPoints = real
  ENEMIGO = false FIRE_EVENT("PLAYER_TARGET_CHANGED") REVISA(not f:IsShown(), "sin enemigo sigue a la vista")
end)

PASO("B4: lanzar, latencia y retraso", function()
  N.PonerAjuste("combate.barraLanzar", true) RUN_TIMERS(1)
  REVISA(not (C() and C():IsShown()), "sin lanzar, sale")
  empieza(2)
  local c = C()
  if not REVISA(c and c:IsShown(), "al lanzar no sale") then return end
  REVISA(c.Nombre:GetText() == "Descarga" and c.Falta:GetText() == "2.0", "no dice qué ni cuánto: " .. tostring(c.Falta:GetText()))
  REVISA(c.Orilla:IsShown() and math.abs(c.Orilla:GetWidth() - c.Barra:GetWidth() * 0.05) < 1.1, "la orilla no mide tu latencia: " .. tostring(c.Orilla:GetWidth()))
  NOW = NOW + 1 cuadro()
  REVISA(c.Falta:GetText() == "1.0" and c.Barra._value > c.Barra._min and c.Barra._value < c.Barra._max2, "no avanza: " .. tostring(c.Falta:GetText()))
  lanza.ini, lanza.fin = lanza.ini + 500, lanza.fin + 500 ev("UNIT_SPELLCAST_DELAYED", lanza.g, 686)
  REVISA(c.Falta:GetText() == "+0.5  1.5", "no dice cuánto lo retrasaron: " .. tostring(c.Falta:GetText()))
  ev("UNIT_SPELLCAST_FAILED", "Cast-otra", 100) REVISA(c:IsShown(), "otra tecla que falló quitó la barra")
  lanza = nil ev("UNIT_SPELLCAST_STOP", "Cast-1", 686)
  REVISA(not c:IsShown() and not c:GetScript("OnUpdate"), "al terminar sigue ahí o sigue corriendo")
end)

PASO("B5: interrumpido, en los dos órdenes", function()
  local c = C()
  local function rojo(que)
    REVISA(c:IsShown() and c.Nombre:GetText() == N.Textos(Cb.EN)["Interrumpido"], que .. ": no dice que te cortaron: " .. tostring(c.Nombre:GetText()))
    NOW = NOW + 1 cuadro() REVISA(not c:IsShown(), que .. ": el rojo no se va")
  end
  empieza(2) ev("UNIT_SPELLCAST_INTERRUPTED", lanza.g, 686) lanza = nil ev("UNIT_SPELLCAST_STOP", "x", 686) rojo("el corte primero")
  empieza(2) local g = lanza.g lanza = nil ev("UNIT_SPELLCAST_STOP", g, 686) ev("UNIT_SPELLCAST_INTERRUPTED", g, 686) rojo("el fin primero")
  empieza(2) lanza = nil ev("UNIT_SPELLCAST_STOP", "x", 686) REVISA(not c:IsShown(), "acabar bien se ve como corte")
  NOW = NOW + 3 ev("UNIT_SPELLCAST_INTERRUPTED", "viejo", 1) REVISA(not c:IsShown(), "un aviso viejo la saca")
  empieza(2) ev("UNIT_SPELLCAST_INTERRUPTED", "Cast-viejo", 1)
  REVISA(c:IsShown() and c.Nombre:GetText() == "Descarga", "el corte de otro hechizo tapó el de ahora")
  lanza = nil ev("UNIT_SPELLCAST_STOP", "x", 686)
end)

PASO("B6: canalizar", function()
  local c = C()
  local function canaliza() canal = { n = "Drenar vida", ini = ahora(), fin = ahora() + 5000 } ev("UNIT_SPELLCAST_CHANNEL_START", nil, 689) end
  canaliza()
  REVISA(c:IsShown() and c.Barra._value > 4900, "no empieza llena: " .. tostring(c.Barra._value))
  NOW = NOW + 2 cuadro() REVISA(math.abs(c.Barra._value - 3000) < 50, "no se vacía: " .. tostring(c.Barra._value))
  canal.fin = canal.fin - 1000 ev("UNIT_SPELLCAST_CHANNEL_UPDATE", nil, 689)
  REVISA(c.Falta:GetText():find("-1.0", 1, true), "no dice lo que perdió: " .. tostring(c.Falta:GetText()))
  canal = nil ev("UNIT_SPELLCAST_CHANNEL_STOP", nil, 689, nil, 1) REVISA(not c:IsShown(), "soltarlo se ve como corte")
  canaliza() canal = nil ev("UNIT_SPELLCAST_CHANNEL_STOP", nil, 689, "Creature-0-1", 1)
  REVISA(c:IsShown() and c.Nombre:GetText() == N.Textos(Cb.EN)["Interrumpido"], "cortado por un enemigo, no lo dice")
  NOW = NOW + 1 cuadro()
end)

PASO("B7: tiempos en secreto y sin latencia", function()
  local c = C()
  S = SECRETO empieza(2)
  REVISA(c:IsShown() and issecretvalue(c.Barra._min) and issecretvalue(c.Barra._max2), "con tiempos secretos no sale o no los pasa tal cual")
  REVISA((c.Falta:GetText() or "") == "" and not c.Orilla:IsShown(), "adivinó un número o la latencia")
  NOW = NOW + 1 cuadro() REVISA(c:IsShown() and c.Barra._value > 0, "no avanza")
  lanza = nil NOW = NOW + 1 cuadro() REVISA(not c:IsShown(), "el juego dejó de darlo y sigue ahí")
  S = function(v) return v end
  local g = GetNetStats GetNetStats = nil empieza(2) REVISA(c:IsShown() and not c.Orilla:IsShown(), "sin GetNetStats falla o pinta una orilla")
  GetNetStats = g NOW = NOW + 3 cuadro() lanza = nil NOW = NOW + 1 cuadro() REVISA(not c:IsShown(), "sin aviso de fin se queda para siempre")
end)

PASO("B8: se mueven y no se enciman", function()
  for _, a in ipairs({ "golpe", "efectos", "amenaza", "recargas" }) do N.PonerAjuste("combate." .. a, true) end
  for _, letra in ipairs({ "normal", "enorme" }) do
    N.PonerAjuste("nucleo.letra", letra) RUN_TIMERS(1)
    Cb.Desbloquear(true)
    if Cb.Corte.Probar then Cb.Corte.Probar() end
    local v = {}
    for _, n in ipairs({ "Recurso", "Lanzar", "Efectos", "Amenaza", "Rotacion", "Golpe", "Recargas", "Corte", "SalDeAhi" }) do
      local f = rawget(_G, "AlfaCombate" .. n)
      if f and f:IsShown() then local l, b, w, h = f:GetRect() if l then v[#v + 1] = { n = n, l = l, b = b, w = w, h = h } end end
    end
    local vi = {}
    for _, x in ipairs(v) do vi[x.n] = true end
    REVISA(vi.Recurso and vi.Lanzar and vi.Efectos and vi.Amenaza, "al mover no salen todos (" .. letra .. ")")
    for i = 1, #v do for j = i + 1, #v do
      local a, b = v[i], v[j]
      local ox, oy = math.min(a.l + a.w, b.l + b.w) - math.max(a.l, b.l), math.min(a.b + a.h, b.b + b.h) - math.max(a.b, b.b)
      REVISA(ox <= 2 or oy <= 2, ("letra %s: %s encima de %s (%.0f x %.0f)"):format(letra, a.n, b.n, ox, oy))
    end end
    Cb.Desbloquear(false) RUN_TIMERS(1)
  end
  N.PonerAjuste("nucleo.letra", "normal")
  REVISA(not R():IsShown() and not C():IsShown() and not C():GetScript("OnUpdate"), "al fijar los marcos se quedan los ejemplos")
  N.PonerAjuste("combate.barraRecurso", false) N.PonerAjuste("combate.barraLanzar", false) RUN_TIMERS(1)
  ENEMIGO = true FIRE_EVENT("PLAYER_TARGET_CHANGED") empieza(2)
  REVISA(not R():IsShown() and not C():IsShown(), "apagadas, salen")
  lanza, ENEMIGO = nil, false
  TIEMPO(5) RATON_LIMPIO("al final")
end)
PRUEBA_FIN()
