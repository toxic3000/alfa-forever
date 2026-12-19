-- Prueba de la 1.8.2: «Su hora» (mejora 7), la única cuenta de experiencia y oro por actividad y por zona.
--
-- Toxic, 18/12: 18 577 de experiencia por hora con una sola misión y el 13/12, 3 295. Alfa guardaba el total del día,
-- pero no qué hizo para lograrlo. Aquí se juega una tarde y se revisa que cada rato vaya a lo que de verdad hacía:
--   S1  la cuenta existe (N.SuHora) con su API
--   S2  misiones: tomar, avanzar y entregar es «misiones» (con su experiencia y su oro)
--   S3  quieto no cuenta: parado sin hacer nada, el tiempo no suma (una pausa corta es de lo que hacías)
--   S4  mazmorra: todo lo de adentro, también una misión entregada adentro (la mezcla cuenta como mazmorra)
--   S5  «En mazmorras haces 4 veces más» sale de la cuenta (Sh.Veces) y por zona (Sh.Ritmo(act, zona))
--   S6  caza: pelear es caza, y desollar lo que cazaste también; pescar parado es oficio
--   S7  viaje: el vuelo y caminar sin otra cosa; lo que vendes al comerciante va a lo último que hiciste, no al viaje
--   S8  lo guardado es chico y con tope (14 días, 40 zonas)
PRUEBA_AREA("1.8.2 su hora")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Sh = N.SuHora
local fmt = string.format

PASO("S1: la cuenta «Su hora» existe, con su API", function()
  REVISA(type(Sh) == "table", "no existe N.SuHora: Alfa no sabe qué te funciona mejor")
  for _, f in ipairs({ "Ritmo", "Ritmos", "Veces", "Mejor", "Zonas", "Ahora", "Tic", "Olvidar", "Senal" }) do
    REVISA(Sh and type(Sh[f]) == "function", "falta N.SuHora." .. f)
  end
end)
if type(Sh) ~= "table" then PRUEBA_FIN() return end

-- El mundo de la escena: dónde estás, si vuelas, si estás dentro de una mazmorra.
local pos = { c = 0, x = 1000, y = 2000, mapa = 1417 }
local taxi, dentro, pesca = false, false, false
local antes = { MiPosicion = N.MiPosicion, MiPosicionMundo = N.MiPosicionMundo }
N.MiPosicion = function() return pos.mapa, 50, 50 end
N.MiPosicionMundo = function() return pos.c, pos.x, pos.y end
UnitOnTaxi = function() return taxi end
IsInInstance = function() if dentro then return true, "party" end return false, "none" end
GetInstanceInfo = function() if dentro then return "Minas", "party", 1, "Normal", 5, 0, false, 36 end return "Azeroth", "none", 0, "", 0, 0, false, 0 end
IsFishingLoot = function() return pesca end
GetLootSourceInfo = function() return pesca and "GameObject-0-1-1-1-1-1" or "Creature-0-1-1-1-1-1" end

local function caminar(yd) pos.x = pos.x + (yd or 20) end
-- n ratos de 15 s; fn(i) antes de cada uno
local function ratos(n, fn)
  for i = 1, n do
    NOW = NOW + Sh.CADA
    if fn then fn(i) end
    Sh.Tic()
  end
end
local function xp(d) N.Emitir("ALFA_XP", d, 0) end
local function oro(d, origen) N.Emitir("ALFA_ORO", d, origen or "botin", 0) end
local function ritmo(a, z) return Sh.Ritmo(a, z) or { seg = 0, xp = 0, cobre = 0 } end
local function pantalla()
  NOW = NOW + 5
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
end

Sh.Olvidar()
Sh.Tic() -- (el primer rato solo marca el reloj)

PASO("S2: tomar, avanzar y entregar misiones cuenta como «misiones»", function()
  ratos(40, function(i)
    caminar(15)
    if i % 5 == 1 then
      FIRE_EVENT("QUEST_TURNED_IN", 100 + i, 1000, 0)
      xp(1000)
      oro(500, "mision")
    end
  end)
  local r = ritmo("misiones")
  print(fmt("MEDIDA MISIONES %d s, %d XP, %d cobre", r.seg, r.xp, r.cobre))
  REVISA(r.seg == 600, "10 min de misiones contaron " .. tostring(r.seg) .. " s")
  REVISA(r.xp == 8000, "8 entregas de 1000 XP contaron " .. tostring(r.xp))
  REVISA(r.cobre == 4000, "el oro de las misiones contó " .. tostring(r.cobre))
  REVISA(r.medido == true, "10 min de misiones no dan un ritmo medido")
  REVISA(math.abs((r.xpHora or 0) - 48000) < 1, "48 000 XP por hora salieron " .. tostring(r.xpHora))
  REVISA(ritmo("viaje").seg == 0 and ritmo("caza").seg == 0, "caminar entre misiones se contó aparte")
end)

PASO("S3: parado sin hacer nada, el tiempo no cuenta", function()
  local m0, v0 = ritmo("misiones").seg, ritmo("viaje").seg
  ratos(20) -- 5 min quieto, sin moverte ni nada
  local m1, v1 = ritmo("misiones").seg, ritmo("viaje").seg
  print(fmt("MEDIDA QUIETO 300 s parado -> %d s contados", (m1 - m0) + (v1 - v0)))
  REVISA(m1 - m0 <= Sh.SENAL, "parado siguió contando como misión: " .. tostring(m1 - m0) .. " s")
  REVISA(v1 == v0, "parado contó como viaje: " .. tostring(v1 - v0) .. " s")
  REVISA(Sh.Ahora() == nil, "parado, «Su hora» cree que haces " .. tostring(Sh.Ahora()))
  -- ausente (/afk) tampoco
  local afk = UnitIsAFK
  UnitIsAFK = function(u) return u == "player" end
  ratos(4, function() caminar(10) end)
  UnitIsAFK = afk
  REVISA(ritmo("viaje").seg == v1, "ausente contó como viaje")
end)

PASO("S4: en una mazmorra todo es «mazmorra», también la misión que entregas adentro", function()
  local mis0 = ritmo("misiones")
  dentro = true
  pantalla()
  ratos(40, function(i)
    if i % 2 == 1 then FIRE_EVENT("PLAYER_REGEN_DISABLED") else FIRE_EVENT("PLAYER_REGEN_ENABLED") xp(1500) end
    if i == 20 then FIRE_EVENT("QUEST_TURNED_IN", 999, 2000, 0) xp(2000) end
  end)
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  dentro = false
  pantalla()
  local r = ritmo("mazmorra")
  print(fmt("MEDIDA MAZMORRA %d s, %d XP", r.seg, r.xp))
  REVISA(r.seg == 600, "10 min en la mazmorra contaron " .. tostring(r.seg) .. " s")
  REVISA(r.xp == 32000, "la mazmorra contó " .. tostring(r.xp) .. " XP (eran 30 000 de pelear y 2 000 de la misión)")
  local mis1 = ritmo("misiones")
  REVISA(mis1.xp == mis0.xp and mis1.seg == mis0.seg, "la misión entregada adentro se contó como «misiones»")
  local z = Sh.Ritmo("mazmorra", "i36")
  REVISA(z and z.xp == 32000, "la mazmorra no quedó en su zona (i36)")
end)

PASO("S5: «En mazmorras haces 4 veces más», de la cuenta y por zona", function()
  local v = Sh.Veces("mazmorra", "misiones")
  local rm, rq = ritmo("mazmorra"), ritmo("misiones")
  local esperado = (rm.xpHora or 0) / math.max(1, rq.xpHora or 0)
  print(fmt("MEDIDA VECES mazmorra/misiones %.2f (%d contra %d XP por hora)", v or -1, rm.xpHora or 0, rq.xpHora or 0))
  REVISA(v and math.abs(v - esperado) < 0.01 and v >= 3.5, "la mazmorra contra tus misiones dio " .. tostring(v) .. " (eran unas 4 veces)")
  local mejor = Sh.Mejor("xp")
  REVISA(mejor == "mazmorra", "lo que más te funciona salió " .. tostring(mejor))
  local zm = Sh.Ritmo("misiones", "1417")
  REVISA(zm and zm.xp == 8000, "tus misiones no quedaron en su zona (1417)")
  local zs = Sh.Zonas("mazmorra")
  REVISA(#zs == 1 and zs[1].zona == "i36", "Sh.Zonas no da la mazmorra")
  REVISA(Sh.Veces("caza", "misiones") == nil, "sin cazar, «Su hora» ya comparaba la caza")
  -- dentro de la mazmorra y sin pelear ni moverte tres minutos, ya no cuenta
  dentro = true
  pantalla()
  local s0 = ritmo("mazmorra").seg
  ratos(20)
  dentro = false
  pantalla()
  local s1 = ritmo("mazmorra").seg
  print(fmt("MEDIDA ESPERA EN MAZMORRA 300 s -> %d s contados", s1 - s0))
  REVISA(s1 - s0 <= Sh.QUIETO, "esperando sin pelear en la mazmorra contó " .. tostring(s1 - s0) .. " s")
end)

PASO("S6: pelear es caza (y desollar también); pescar parado es oficio", function()
  pos.mapa = 1436
  ratos(8, function(i)
    caminar(8)
    if i % 2 == 1 then FIRE_EVENT("PLAYER_REGEN_DISABLED")
    else
      FIRE_EVENT("PLAYER_REGEN_ENABLED")
      xp(300)
      FIRE_EVENT("CHAT_MSG_SKILL", "") -- (desollar lo que cazaste)
    end
  end)
  local c = ritmo("caza")
  REVISA(c.seg == 120 and c.xp == 1200, fmt("cazar 2 min contó %d s y %d XP", c.seg, c.xp))
  REVISA(ritmo("oficio").xp == 0, "la experiencia de cazar se fue a oficio por desollar")
  -- pescar 3 min sin moverte (pasan más de Sh.SENAL después de la última pelea)
  NOW = NOW + Sh.SENAL + 1
  Sh.Tic()
  local o0 = ritmo("oficio").seg
  pesca = true
  ratos(12, function(i) if i % 2 == 0 then FIRE_EVENT("LOOT_OPENED") end end)
  pesca = false
  local o1 = ritmo("oficio").seg
  print(fmt("MEDIDA PESCA 180 s parado pescando -> %d s de oficio", o1 - o0))
  REVISA(o1 - o0 >= 165, "pescar parado no contó como oficio: " .. tostring(o1 - o0) .. " s")
end)

PASO("S7: el vuelo y caminar sin otra cosa son viaje; lo que vendes va a lo último que hiciste (aquí, pescar)", function()
  NOW = NOW + Sh.SENAL + 1
  Sh.Tic()
  local v0 = ritmo("viaje").seg
  taxi = true
  ratos(8, function() caminar(100) end)
  taxi = false
  local v1 = ritmo("viaje").seg
  REVISA(v1 - v0 == 120, "2 min de vuelo contaron " .. tostring(v1 - v0) .. " s de viaje")
  ratos(8, function() caminar(25) end)
  REVISA(ritmo("viaje").seg - v1 == 120, "caminar sin otra cosa no contó como viaje")
  local c0 = ritmo("oficio").cobre
  oro(2500, "comerciante")
  ratos(1)
  REVISA(ritmo("oficio").cobre - c0 == 2500, "lo que vendiste al comerciante no se contó con lo que pescaste")
  REVISA(ritmo("viaje").cobre == 0, "lo que vendiste se contó como viaje")
  -- el correo y lo gastado no son «ganado»
  local tot = 0
  for _, r in pairs(Sh.Ritmos()) do tot = tot + (r.cobre or 0) end
  oro(9999, "correo")
  oro(-500, "comerciante")
  ratos(1, function() caminar(10) end)
  local tot2 = 0
  for _, r in pairs(Sh.Ritmos()) do tot2 = tot2 + (r.cobre or 0) end
  REVISA(tot2 == tot, "el correo o lo gastado se contaron como ganado")
end)

PASO("S8: lo guardado es chico y con tope", function()
  local d = AlfaNucleoCharDB.suhora
  REVISA(type(d) == "table" and d.v == 1, "no se guardó «Su hora»")
  local fecha = date
  local dia = 0
  date = function(f, t) if f == "%Y%m%d" then return fmt("202612%02d", dia) end return fecha(f, t) end
  for i = 1, 20 do
    dia = i
    pos.mapa = 2000 + i * 3
    ratos(1, function() caminar(10) end)
    pos.mapa = 2001 + i * 3
    ratos(1, function() caminar(10) end)
    pos.mapa = 2002 + i * 3
    ratos(1, function() caminar(10) end)
  end
  date = fecha
  local nd, nz = 0, 0
  for _ in pairs(d.dias) do nd = nd + 1 end
  for _ in pairs(d.zonas) do nz = nz + 1 end
  print(fmt("MEDIDA GUARDADO %d días, %d zonas", nd, nz))
  REVISA(nd <= Sh.DIAS, "se guardaron " .. nd .. " días (tope " .. Sh.DIAS .. ")")
  REVISA(nz <= Sh.ZONAS, "se guardaron " .. nz .. " zonas (tope " .. Sh.ZONAS .. ")")
  REVISA(d.dias["20261220"] and not d.dias["20261201"], "se quedaron los días viejos y no los nuevos")
  REVISA(d.zonas[tostring(2002 + 20 * 3)] ~= nil, "la última zona no quedó")
end)

N.MiPosicion, N.MiPosicionMundo = antes.MiPosicion, antes.MiPosicionMundo
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
