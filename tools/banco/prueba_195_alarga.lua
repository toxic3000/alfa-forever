-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.5 (punto 6): «Este paso se alarga».
--
-- Media hora en una misión que no suelta lo que pide, y Alfa callado. Ahora el recuadro lo dice con su razón («25 cuerpos
-- revisados, llevas 2 de 8») y deja «Otro lugar» y «Otra misión». Una vez por paso; ausente, parado o de viaje no cuenta.
-- Arathi: los ojos de raptor de 672 (104 lugares en toda la zona) y otra misión en el registro.
dofile("tools/banco/ruta170.lua")
PRUEBA_AREA("1.9.5 el paso que se alarga")
local T = R170
local OJOS, OTRA = 672, 642
T.nivel = 38
T.TITULOS[OJOS] = "Ojos de raptor"
T.metas[OJOS] = { { "Ojo de raptor", 1, 10, "item" } }
T.metas[OTRA] = { { "Piedra de la princesa", 2, 12, "item" } }
T.Poner({ OJOS, OTRA })
local candado, ausente = false, false
InCombatLockdown = function() return candado end
UnitIsAFK = function() return ausente end
IsResting = function() return false end
UnitIsDeadOrGhost = function() return false end
local N = T.Entrar()
local Ru = T.Ru
local Rs, G, P, Aa = Ru.Rastreador, Ru.Guia, Ru.GuiaP, Ru.Alarga
local V, AD = N.Viaje, AlfaDatos
Rs.Mostrar()
N.Datos("comodidades").teclaPasoRespuesta = "no"
AlfaRecoleccion = nil
local function pintar() Rs.Pintar() RUN_TIMERS(1) end
local function linea() pintar() local x = T.Dice(T.Recuadro(), "se alarga") return x and x.t end
local RAPTORES = P.PuntosAbiertos({ tipo = "hacer", mision = OJOS })
local AQUI = RAPTORES[1]
local paso = 0
local function donde(p, quieto) if not quieto then paso = paso + 1 end FIEL_POSICION(p.c, p.wx + (paso % 2) * 12, p.wy) end
-- juega `s` segundos ahí, de 10 en 10, moviéndote
local function juega(s, quieto) for _ = 1, s / 10 do donde(AQUI, quieto) TIEMPO(10) end RUN_TIMERS(1) end
local n = 0
local function abrir(npc, ojo)
  n = n + 1
  local g = ("Creature-0-4378-0-12-%d-%010X"):format(npc, n)
  local a, b, c = GetNumLootItems, GetLootSlotLink, GetLootSourceInfo
  GetNumLootItems = function() return 1 end
  GetLootSlotLink = function() return "|Hitem:" .. (ojo and 4512 or 2934) .. "::::|h" end
  GetLootSourceInfo = function() return g, 1 end
  FIRE_EVENT("LOOT_OPENED")
  GetNumLootItems, GetLootSlotLink, GetLootSourceInfo = a, b, c
end
local function empezar(q)
  if Aa then Aa.Olvidar() end
  Ru.Lineas.Olvidar()
  donde(AQUI)
  AlfaRuta.LlevameMision(q) T.Correr() TIEMPO(2) pintar()
end
local function mide() return Aa and Aa.Ahora() or { t = 0, cuerpos = 0, estimado = 0 } end

PASO("muchos cuerpos y casi no cae: lo dice con su cuenta y te da dos salidas", function()
  empezar(OJOS)
  juega(120)
  for _ = 1, 10 do abrir(AQUI.pnj) juega(10) end
  REVISA(not linea(), "a los pocos minutos ya se queja: " .. tostring(linea()))
  T.metas[OJOS][1][2] = 2 T.Diario()
  for _ = 1, 15 do abrir(AQUI.pnj) juega(10) end
  local m = mide()
  print(("   %s (llevas %d s, %d cuerpos)"):format(tostring(linea()), m.t, m.cuerpos))
  REVISA(linea() and linea():find("25 cuerpos", 1, true) and linea():find("2 de 10", 1, true), "no lo dice con su cuenta: " .. tostring(linea()))
  local d = Rs.AvisoDeAhora()
  REVISA(d and d.uno and d.uno[1] == "Otro lugar" and d.dos and d.dos[1] == "Otra misión", "no trae las dos salidas")
end)

PASO("«Otro lugar»: la flecha va a otro campamento, no al bicho de junto, y ahí se queda", function()
  local b = Rs.Piezas().aviso.Uno
  if not REVISA(b and b:IsVisible(), "no hay botón") then return end
  b:Click() RUN_TIMERS(2)
  local t = V.DestinoActual()
  local c, wx, wy = N.Cliente.MapaAMundo(t.map, t.x, t.y)
  local d = math.sqrt((wx - AQUI.wx) ^ 2 + (wy - AQUI.wy) ^ 2)
  print(("   a %d yardas"):format(d))
  REVISA(c == AQUI.c and d > 230, "la flecha sigue en el mismo campamento (" .. math.floor(d) .. " yd)")
  local es
  for _, p in ipairs(RAPTORES) do if math.abs(p.wx - wx) < 8 and math.abs(p.wy - wy) < 8 then es = true end end
  REVISA(es, "ahí no hay raptores")
  juega(20)
  REVISA(V.DestinoActual() and V.DestinoActual().x == t.x, "la flecha se regresó sola")
  REVISA(Ru.Seguida.Actual() == OJOS, "cambió la misión")
end)

PASO("una vez por paso", function()
  REVISA(not linea(), "tras el clic la línea sigue")
  for _ = 1, 30 do abrir(AQUI.pnj) juega(30) end
  REVISA(not linea(), "lo ofreció otra vez en el mismo paso: " .. tostring(linea()))
end)

PASO("cae lo normal: no dice nada, aunque tarde", function()
  empezar(OTRA) T.metas[OJOS][1][2] = 0 T.Diario()
  empezar(OJOS)
  for i = 1, 24 do
    if i % 3 == 0 then T.metas[OJOS][1][2] = i / 3 T.Diario() end
    abrir(AQUI.pnj, i % 3 == 0) juega(20)
  end
  REVISA(mide().cuerpos == 24 and not linea(), "cayendo lo de siempre se queja: " .. tostring(linea()))
end)

PASO("mucho rato sin avanzar: lo dice por el tiempo; ausente, parado o lejos no cuenta", function()
  T.metas[OJOS][1][2] = 9 T.Diario()
  empezar(OTRA) empezar(OJOS)
  local tope = math.max(600, 2 * mide().estimado)
  print(("   estimado %d s"):format(mide().estimado))
  ausente = true FIRE_EVENT("PLAYER_FLAGS_CHANGED", "player")
  juega(1800)
  ausente = false FIRE_EVENT("PLAYER_FLAGS_CHANGED", "player")
  REVISA(mide().t < 30, "contó " .. mide().t .. " s de estar ausente")
  juega(1800, true)
  REVISA(mide().t < 30, "contó " .. mide().t .. " s de estar parado")
  local lejos = { c = AQUI.c, wx = AQUI.wx + 9000, wy = AQUI.wy }
  for _ = 1, 100 do donde(lejos) TIEMPO(10) end
  REVISA(mide().t < 30 and not linea(), "contó el camino: " .. mide().t .. " s")
  for _ = 1, 200 do if mide().t < tope - 30 then juega(10) end end
  REVISA(not linea(), "se quejó antes de tiempo")
  juega(120)
  print("   " .. tostring(linea()))
  REVISA(linea() and linea():find("min aquí", 1, true) and linea():find("9 de 10", 1, true), "no lo dice por el tiempo: " .. tostring(linea()))
end)

PASO("«Otra misión» te lleva a otra de las que traes, y esta se queda", function()
  local b = Rs.Piezas().aviso.Dos
  if not REVISA(b and b:IsVisible(), "no hay botón") then return end
  b:Click() T.Correr() RUN_TIMERS(3)
  REVISA(Ru.Seguida.Actual() == OTRA, "no pasó a la otra: " .. tostring(Ru.Seguida.Actual()))
  REVISA(T.log[OJOS] ~= nil, "la quitó del registro")
end)

PASO("con el recuadro plegado no se pierde: va en el aviso único del día", function()
  T.metas[OJOS][1][2] = 0 T.Diario()
  empezar(OJOS)
  local avisos, av, pl = {}, N.Kit.Aviso, N.Kit.PorLya
  N.Kit.Aviso = function(o) avisos[#avisos + 1] = tostring(o.titulo) return nil end
  N.Kit.PorLya = function() return false end
  Ru.Personaje().propuestaDia = nil
  Rs.Plegar(true) pintar()
  for _ = 1, 40 do abrir(AQUI.pnj) juega(20) end
  Rs.Plegar(false) pintar()
  N.Kit.Aviso, N.Kit.PorLya = av, pl
  local k = 0
  for _, t in ipairs(avisos) do if t:find("se alarga", 1, true) then k = k + 1 end end
  REVISA(k == 1, "salieron " .. k .. " avisos")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
