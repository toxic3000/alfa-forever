-- banco: BANCO_FIEL=1
-- banco: BANCO_RECARGA=2
-- Prueba de la 1.7.2 (43): la vuelta de oro guarda lo prometido y lo ganado, y lo que Alfa promete aprende de tus vueltas.
--
-- Antes: del registro no se sabía por qué se cortó una vuelta; irte a comer a media vuelta contaba como rato de caza (la
-- vuelta «salía» peor de lo que fue) y la cifra que se promete era la misma aunque tus vueltas dieran siempre la mitad.
-- Desde Menethil a nivel 35, con vueltas simuladas:
--   1. una completa: prometido por hora, calculado, ganado, minutos, cómo acabó
--   2. cortadas: la dejas, cierras su pestaña u otra ruta encima; se sabe cuál, y ninguna mide el cálculo
--   3. con un rato quieto: se cuenta aparte y no cambia qué tan bien calculó; pelear o esperar en un lugar no es quieto
--   4. la cifra aprende: si tus vueltas dan la mitad, lo prometido baja hasta acertar, sin pasarse
--   5. una vuelta con suerte no manda; las de hace muchos niveles no cuentan
--   6. un /reload a la mitad (con horas fuera del juego): la cuenta sigue donde iba
--   7. /alfa confirmar: la primera que falla no dice que no; la que sigue, sí
PRUEBA_AREA("1.7.2 vuelta de oro")
JUGADOR_TOXIC()
-- La hora y el oro, antes de entrar: la segunda vez, diez horas después. (La hora de verdad, no una inventada: una ruta
-- guardada hace un mes se borra sola al cargar, y eso pasa antes de esta escena.)
local fase = BANCO_FASE_RECARGA or 1
local guardado = fase == 2 and AlfaNucleoDB and AlfaNucleoDB.prueba172 or {}
local reloj = guardado.reloj and guardado.reloj + 36000 or time()
time = function() return reloj end
local bolsa = guardado.bolsa or 100000
GetMoney = function() return bolsa end
CanMerchantRepair = function() return true end
PRUEBA_ENTRAR()
local N = AlfaNucleo
if N.Entrando then N.Entrando = function() return false end end
AlfaDatos.Cargar()
AlfaDatos.CargarBotin()
local Ru = NS_OF("Alfa_Rutas")
local H, G, Vo, O = AlfaRuta.Hacer, Ru.Guia, AlfaRuta.VueltaOro, Ru.Oro
local format = string.format
local MIA = "mis-rutas/hacer"
local function info(x)
  local id = type(x) == "number" and x or tonumber(tostring(x):match("item:(%d+)") or tostring(x):match("^(%d+)$"))
  if not id then return nil end
  return "Botín " .. id, "|cffffffff|Hitem:" .. id .. "::::::::|h[Botín " .. id .. "]|h|r", 1, 30, 1, "Varios", "Varios", 20, "", 134400, 50, 7, 0, 0
end
C_Item.GetItemInfo, GetItemInfo = info, info

FIRE_EVENT("PLAYER_ENTERING_WORLD", false, fase == 2)
local function mueve(d) bolsa = bolsa + d FIRE_EVENT("PLAYER_MONEY") end
local function botin(d) FIRE_EVENT("LOOT_OPENED") mueve(d) FIRE_EVENT("LOOT_CLOSED") TIEMPO_CORTO(5) end

-- Dónde estás (para saber si te mueves) y el tiempo, de 15 en 15 s como lo mira Alfa.
local yo = { 0, -3700, -800 }
N.MiPosicionMundo = function() return yo[1], yo[2], yo[3] end
local function pasa(seg, quieto, cada)
  for _ = 1, math.floor(seg / 15) do
    reloj, NOW = reloj + 15, NOW + 15
    if not quieto then yo[2] = yo[2] + 20 end
    if cada then cada() end
    N.Reloj.Tic()
  end
end
local marco
local function correr()
  local quieto = 0
  for _ = 1, 4000 do
    RUN_TIMERS(1)
    if Ru.Tareas.Alguna() then quieto = 0 else quieto = quieto + 1 end
    if quieto > 5 then break end
    if not marco then
      for _, f in ipairs(ALL_FRAMES()) do
        local fn = rawget(f, "_scripts") and f._scripts.OnUpdate
        if fn and (debug.getinfo(fn, "S").source or ""):find("Tareas.lua", 1, true) then marco = f break end
      end
    end
    if marco then FIRE(marco, "OnUpdate", 0.016) end
  end
end
local function ultima() local l = H.VueltasOro() return l[#l] end
local function oroDe() return Ru.Hacer._.ruta() and Ru.Hacer._.ruta().oro end
local function empezar()
  TIEMPO_CORTO(120)
  reloj = reloj + 60
  local ok, por = H.Rato(30)
  if not REVISA(ok, "no empezó: " .. tostring(por)) then return nil end
  correr()
  local a = G.Actual()
  if not REVISA(a and a.id == MIA, "la vuelta no quedó abierta como tu ruta") then return nil end
  return ultima()
end
local function cerrarVendiendo(venta)
  local n = 0
  while H.Ruta() and H.Ruta().i < H.Ruta().total and n < 6 do n = n + 1 H.Saltar() RUN_TIMERS(1) end
  FIRE_EVENT("MERCHANT_SHOW")
  if venta then mueve(venta) end
  FIRE_EVENT("MERCHANT_CLOSED")
  RUN_TIMERS(5)
  correr()
  TIEMPO_CORTO(5)
end
-- Una vuelta entera de 25 min de caza en la que ganas `porHora` mientras cazas de verdad.
local function vuelta(porHora, quieto)
  local v = empezar()
  if not v then return nil end
  local o = oroDe()
  pasa(750) if quieto then pasa(quieto, true) end pasa(750)
  local cazando = 1500 - o.ida - o.cierre
  cerrarVendiendo(math.floor(porHora * cazando / 3600 + 0.5))
  return v
end
local function borrar() local l = H.VueltasOro() for i = #l, 1, -1 do l[i] = nil end end

FIEL_POSICION_MAPA(1437, 0.10, 0.58)
FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
RUN_TIMERS(2)

if fase == 1 then
borrar()
local base

PASO("1. completa: lo prometido, lo ganado, los minutos y cómo acabó", function()
  base = O.Mejor().porHora
  local v = vuelta(base)
  if not v then return end
  print(format("  KPI 43: prometido %s/h, calculado %s, ganado %s, %s s, acabó: %s", tostring(v.calculo), tostring(v.estimado), tostring(v.ganado), tostring(v.seg), tostring(v.corte)))
  REVISA(v.calculo == base and v.estimado and v.ganado > 0 and v.m == 30, "falta lo prometido o lo ganado")
  REVISA(v.seg >= 1500 and v.seg <= 1530, "los minutos no son: " .. tostring(v.seg))
  REVISA(v.corte == "hecha", "no dice que la terminaste: " .. tostring(v.corte))
  REVISA(v.compara and math.abs(v.ganado / v.estimado - 1) < 0.05, "ganaste lo calculado y la comparación no cuadra")
end)

PASO("2. cortada: por qué, y no mide el cálculo", function()
  local v = empezar()
  botin(900) pasa(600)
  H.Terminar()
  REVISA(v.corte == "dejada" and not v.compara and v.ganado == 900 and v.seg >= 600, "dejada: " .. tostring(v.corte))
  v = empezar()
  botin(900) pasa(600)
  for i, p in ipairs((G.Pestanas())) do if p.id == MIA then G.CerrarPestana(i) break end end
  RUN_TIMERS(2)
  REVISA(v.corte == "pestana" and v.f and not v.compara, "la X de su pestaña: " .. tostring(v.corte))
  v = empezar()
  botin(900) pasa(600)
  local otra = empezar()
  REVISA(v ~= otra and v.corte == "otra" and v.f and not v.compara, "otra ruta encima: " .. tostring(v.corte))
  H.Terminar(true)
end)

PASO("3. con un rato quieto: aparte, y el cálculo se juzga igual", function()
  borrar()
  local v = vuelta(base, 900)
  if not v then return end
  print(format("  KPI 43: 25 min de caza y 15 quieto: quieto %s s, ganaste el %.0f %% de lo calculado", tostring(v.quieto), 100 * v.ganado / v.estimado))
  REVISA(v.quieto and math.abs(v.quieto - 900) <= 30, "estuviste 900 s quieto y contó " .. tostring(v.quieto))
  REVISA(v.seg >= 2400, "los minutos de la vuelta deben ser los de verdad: " .. tostring(v.seg))
  REVISA(v.compara and math.abs(v.ganado / v.estimado - 1) < 0.05, format("cazaste como se calculó y dice %.0f %%", 100 * v.ganado / v.estimado))
  -- En un mismo lugar, pero cazando: botín cada minuto, o en plena pelea.
  v = empezar()
  local n = 0
  pasa(600, true, function() n = n + 1 if n % 4 == 0 then mueve(50) end end)
  local pelea = InCombatLockdown
  InCombatLockdown = function() return true end
  pasa(300, true)
  InCombatLockdown = pelea
  H.Terminar(true)
  REVISA(not v.quieto, "cazando en un mismo lugar contó " .. tostring(v.quieto) .. " s quieto")
end)

PASO("4. la cifra aprende: tus vueltas dan la mitad", function()
  borrar()
  local l0 = O.Mejor()
  REVISA(l0.porHora == l0.crudo, "sin vueltas ya cambió la cifra")
  local real = math.floor(l0.porHora * 0.5)
  local s = {}
  for _ = 1, 6 do
    local v = vuelta(real)
    if not v then return end
    s[#s + 1] = format("%d", math.floor(100 * v.calculo / real - 100 + 0.5))
    REVISA(v.calculo >= real, "bajó de lo que de verdad ganas: se muerde la cola")
  end
  local lugar = O.Mejor()
  local fin = 100 * lugar.porHora / real - 100
  print(format("  KPI 43: lo prometido pasaba de lo real por (%%): %s; la que sigue: %.0f", table.concat(s, ", "), fin))
  REVISA(fin <= 30, format("tras seis vueltas sigue prometiendo %.0f %% de más", fin))
  REVISA(math.abs(lugar.crudo / l0.crudo - 1) < 0.15, format("el cálculo sin ajustar cambió: %s, antes %s", lugar.crudo, l0.crudo))
  local v = ultima()
  REVISA(v.crudo and v.crudo > v.estimado, "no guardó el cálculo sin ajustar")
end)

PASO("5. una con suerte no manda, y las de otro nivel no cuentan", function()
  borrar()
  vuelta(base * 20)
  local f, n = Vo.Factor()
  REVISA(n == 1 and f <= 2, format("una sola vuelta con suerte multiplicó la cifra por %.1f", f))
  H.VueltasOro()[1].nv = UnitLevel("player") - 12
  f, n = Vo.Factor()
  REVISA(f == 1 and n == 0, "una vuelta de hace 12 niveles sigue ajustando la cifra")
end)

PASO("7. /alfa confirmar: una que falla no dice que no; dos, sí", function()
  borrar()
  N.Datos("confirmar").pv = nil
  local function punto() for _, p in ipairs(N.PuntosPorProbar()) do if p.id == "ruido.vueltaOro" then return p end end end
  local function pon(g) local l = H.VueltasOro() l[#l + 1] = { i = reloj + #l, f = reloj, m = 30, hecha = true, seg = 1500, ganado = g, gastado = 0, guardado = 0, estimado = 10000, compara = true } N.RevisarPorProbar() return punto() end
  local p = pon(4000)
  REVISA(p.estado == nil and (p.detalle or ""):find("40 %% de lo calculado en 1 vuelta%."), "la primera: " .. tostring(p.estado) .. " " .. tostring(p.detalle))
  p = pon(5000)
  REVISA(p.estado == "no", "dos a la mitad y no dice que no: " .. tostring(p.estado))
  pon(9000) pon(10000)
  p = pon(9500)
  REVISA(p.estado == "si" and p.detalle:find("95 %", 1, true), "las tres últimas aciertan: " .. tostring(p.estado) .. " " .. tostring(p.detalle))
end)

PASO("6. un /reload a la mitad: empieza", function()
  borrar()
  if not empezar() then return end
  botin(1500) pasa(600) pasa(300, true)
  REVISA_GUARDADO("a media vuelta")
  N.Datos("prueba172").reloj, N.Datos("prueba172").bolsa, N.Datos("prueba172").cazando = reloj, bolsa, oroDe() ~= nil
end)
else
PASO("6. un /reload a la mitad: la cuenta sigue donde iba", function()
  correr()
  local o = oroDe()
  if not REVISA(N.Datos("prueba172").cazando and o and H.Ruta(), "tras recargar ya no vas en tu vuelta") then return end
  local v = ultima()
  REVISA(not v.f, "recargar la dio por terminada")
  pasa(600)
  cerrarVendiendo(4000)
  print(format("  KPI 43: con /reload: ganado %s (5500), %s s (1500), quieto %s (300), acabó: %s", tostring(v.ganado), tostring(v.seg), tostring(v.quieto), tostring(v.corte)))
  REVISA(v.ganado == 5500, "se perdió lo ganado antes de recargar: " .. tostring(v.ganado))
  REVISA(v.seg and math.abs(v.seg - 1500) <= 30, "contó las diez horas fuera, o perdió minutos: " .. tostring(v.seg))
  REVISA(v.quieto and math.abs(v.quieto - 300) <= 30, "perdió el rato quieto de antes: " .. tostring(v.quieto))
  REVISA(v.corte == "hecha" and v.compara, "una vuelta con /reload a la mitad no sirve para medir: " .. tostring(v.corte))
  N.Datos("prueba172").reloj = nil
  RATON_LIMPIO("al final")
end)
end
PRUEBA_FIN()
