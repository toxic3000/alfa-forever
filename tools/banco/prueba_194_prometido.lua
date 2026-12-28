-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.4 (7): lo que la tanda prometió contra lo que fue.
--
-- Alfa decía «unos 50 min y 24,000 XP» y nadie sabía si se cumplía. Antes: el aviso del final no lo decía ni quedaba guardado.
--   P1  al acabar, el mismo aviso de siempre dice lo prometido y lo que fue, y queda guardado con caídas y saltadas
--   P2  la experiencia cuenta la subida de nivel; un /reload no pierde minutos; ausente no cuenta
--   P3  una de menos de 5 min no se guarda ni se dice; dejarla se guarda y no se presume
--   P4  «Tu ruta» también; la vuelta de oro no (tiene su cuenta)
--   P5  quedan las 20 últimas, y /alfa confirmar se marca con la primera
dofile("tools/banco/ruta170.lua")
R170.nivel = 37
PRUEBA_AREA("1.9.4 prometido")
local T = R170
local N = T.Entrar()
local Ru = T.Ru
local H, Pt, Td = Ru.Hacer, Ru.ParaTi, Ru.Tanda
local Pr = Ru.Prometido
if not REVISA(Pr, "no se guarda lo prometido") then PRUEBA_FIN() return end
local xp, tope, ausente = 4200, 10000, false
UnitXP = function() return xp end
UnitXPMax = function() return tope end
UnitIsAFK = function() return ausente end
local dicho
local aviso = Ru.Aviso
Ru.Aviso = function(t, x, e) dicho = { t, x, e } return aviso(t, x, e) end
local function lista() return Pt.Estado() == "listo" and Td.Hecha() ~= nil end
local res
local function empezar()
  N.Emitir("SHOW_OPTIONS", "parati") T.Cuadros(lista, 120, 30)
  res = Td.Hecha()
  Td.Empezar()
  T.Cuadros(function() return H._.ruta() ~= nil end, 20, 30)
  return H._.ruta()
end
local function pasan(min) NOW = NOW + min * 60 end

PASO("P1 y P2: al acabar, lo prometido y lo que fue", function()
  local r = empezar()
  if not REVISA(r and r.tanda and r.prometido, "la tanda no guardó lo que prometió") then return end
  local ps, px, paradas = res.seg, res.xp, #res.pasos
  pasan(20)
  FIRE_EVENT("PLAYER_DEAD") FIRE_EVENT("PLAYER_DEAD")
  H.Saltar()
  -- un /reload: lo de antes se guarda y sigue contando
  FIRE_EVENT("PLAYER_LOGOUT")
  REVISA(math.abs(H._.ruta().prometido.s - 1200) < 60, "al salir no guardó los minutos: " .. H._.ruta().prometido.s)
  FIRE_EVENT("PLAYER_FLAGS_CHANGED", "player")
  -- diez minutos ausente
  ausente = true FIRE_EVENT("PLAYER_FLAGS_CHANGED", "player")
  pasan(10)
  ausente = false FIRE_EVENT("PLAYER_FLAGS_CHANGED", "player")
  pasan(38)
  T.nivel, xp, tope = 38, 1500, 10400 -- subiste: 5,800 que faltaban + 1,500
  FIRE_EVENT("PLAYER_LEVEL_UP", 38)
  H.Terminar(false, true)
  local a = Pr.Lista()[1]
  if not REVISA(a, "no quedó guardado") then return end
  REVISA(a.que == "tanda" and a.modo == "equilibrado" and a.h == true and a.nv == 37, "no dice qué fue")
  REVISA(math.abs(a.ps - ps) < 1 and a.px == px and a.p == paradas, "lo prometido no es lo que se dijo")
  REVISA(math.abs(a.s - 58 * 60) < 90, "fueron 58 min de juego y guardó " .. a.s / 60)
  REVISA(a.x == 7300, "ganaste 7,300 y guardó " .. tostring(a.x))
  REVISA(a.c == 1 and a.sl == 1, "caídas " .. a.c .. " y saltadas " .. a.sl .. ", esperaba 1 y 1")
  print("   " .. tostring(dicho[1]) .. " | " .. tostring(dicho[2]):gsub("\n", " / "))
  REVISA(dicho[1]:find("Acabaste tu tanda", 1, true) and dicho[2]:find("Prometí " .. Ru.Minutos(ps) .. " y " .. Ru.Miles(px) .. " XP; fueron 58 min y 7,300 XP.", 1, true), "el aviso no lo dice")
  REVISA(dicho[2]:find("te faltan", 1, true), "el aviso perdió cuánto te falta")
  REVISA(H._.ruta() == nil, "la ruta sigue")
end)

PASO("P3: corta no se dice; dejarla se guarda sin presumir", function()
  if not REVISA(empezar(), "no empezó") then return end
  pasan(3)
  local n = #Pr.Lista()
  H.Terminar(false, true)
  REVISA(#Pr.Lista() == n and not tostring(dicho[2]):find("Prometí", 1, true), "una de 3 min se guardó o se dijo")
  if not REVISA(empezar(), "no empezó") then return end
  pasan(9)
  H.Terminar(false, false)
  local a = Pr.Lista()[#Pr.Lista()]
  REVISA(#Pr.Lista() == n + 1 and a.h == false, "dejarla a los 9 min no se guardó")
  REVISA(not tostring(dicho[2]):find("Prometí", 1, true), "la dejaste y presume: " .. tostring(dicho[2]))
end)

PASO("P4: «Tu ruta» también", function()
  local n = #Pr.Lista()
  H.Opciones() T.Correr() RUN_TIMERS(4) T.Correr()
  local r = H.Resumen() T.Correr() r = H.Resumen()
  if not REVISA(r and r.estado == "lista" and H.Empezar() == true, "no armó «Tu ruta»") then return end
  T.Correr()
  local ruta = H._.ruta()
  if not REVISA(ruta and ruta.prometido and ruta.prometido.ps > 0, "«Tu ruta» no guardó lo que prometió") then return end
  pasan(7)
  H.Terminar(false, true)
  local a = Pr.Lista()[#Pr.Lista()]
  REVISA(#Pr.Lista() == n + 1 and a.que == "ruta", "no quedó guardada")
  REVISA(dicho[1]:find("Acabaste tu ruta", 1, true) and dicho[2]:find("fueron 7 min", 1, true), "el aviso no lo dice: " .. tostring(dicho[2]))
  -- la vuelta de oro lleva su propia cuenta
  local falsa = { oro = { inicio = 1 } }
  Pr.Empezar(falsa, { seg = 1800, pasos = {}, misiones = {} })
  REVISA(falsa.prometido == nil, "la vuelta de oro se cuenta dos veces")
end)

PASO("P5: las 20 últimas, y se marca en /alfa confirmar", function()
  for i = 1, 25 do
    local r = { misiones = {}, tanda = { modo = "tranquilo" } }
    Pr.Empezar(r, { seg = 600 + i, xp = 100, pasos = { 1 }, misiones = {} })
    r.prometido.s = 400
    Pr.Acabar(r, true)
  end
  REVISA(#Pr.Lista() == 20 and Pr.Lista()[20].ps == 625, "no guarda las 20 últimas: " .. #Pr.Lista())
  N.RevisarPorProbar()
  local p
  for _, x in ipairs(N.PuntosPorProbar()) do if x.id == "rutas.prometido" then p = x end end
  REVISA(p and p.estado == "si" and tostring(p.detalle):find("Prometí", 1, true), "/alfa confirmar no lo marcó")
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
