-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.1 (U3, «ruido»): al terminar una vuelta de oro, UNA tarjeta con lo que ganaste de
-- verdad (la cuenta única del oro: sin el correo), en cuánto tiempo y lo que Alfa calculaba.
--
-- Antes decía «Ganaste X en Y» con el dinero de ahora menos el del principio: si a media vuelta tomabas
-- del buzón 5 de oro de tu otro personaje, la vuelta «ganaba» 5 de oro; si reparabas, los perdía; y lo
-- que Alfa había calculado no salía en ningún lado. Aquí, desde Menethil a nivel 35:
--   1. Una vuelta completa con botín, buzón, reparación y venta: una sola tarjeta, con sus tres cifras.
--   2. Dejarla: a los 10 min, la tarjeta (sin juzgar el cálculo: falta vender); a los 2 min, sin cifras de más.
--   3. Cerrar la pestaña con la X también es dejarla.
--   4. En combate no sale nada; al terminar la pelea, la tarjeta.
--   5. Lo que se vende mejor en la subasta se dice aparte (lo que juntaste, no lo que ya traías).
--   6. El rato fuera del juego no cuenta.
--   7. /alfa comercio cifras dice cómo va el cálculo contra lo ganado (meta: ±30 %), con las últimas 20.
PRUEBA_AREA("1.7.1 vuelta de oro")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
if N.Entrando then N.Entrando = function() return false end end
local AD = AlfaDatos
AD.Cargar()
AD.CargarBotin()
local Ru = NS_OF("Alfa_Rutas")
local CoM = NS_OF("Alfa_Comercio")
local H, G = AlfaRuta.Hacer, Ru.Guia
local format = string.format
local MIA = "mis-rutas/hacer"
local reloj = 1770000000
time = function() return reloj end
CanMerchantRepair = function() return true end

local function info(x)
  local id = type(x) == "number" and x or tonumber(tostring(x):match("item:(%d+)") or tostring(x):match("^(%d+)$"))
  if not id then return nil end
  return "Botín " .. id, "|cffffffff|Hitem:" .. id .. "::::::::|h[Botín " .. id .. "]|h|r", 1, 30, 1, "Varios", "Varios", 20, "", 134400, 50, 7, 0, 0
end
C_Item.GetItemInfo, GetItemInfo = info, info

-- El dinero, como en el juego: cambia y avisa.
local bolsa = 100000
GetMoney = function() return bolsa end
FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
local function mueve(d) bolsa = bolsa + d FIRE_EVENT("PLAYER_MONEY") end
local function botin(d) FIRE_EVENT("LOOT_OPENED") mueve(d) FIRE_EVENT("LOOT_CLOSED") TIEMPO_CORTO(5) end
local function buzon(d) FIRE_EVENT("MAIL_SHOW") mueve(d) FIRE_EVENT("MAIL_CLOSED") TIEMPO_CORTO(10) end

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

-- Lo que de verdad salió (no lo que se quedó esperando): solo lo de la vuelta de oro.
local dichos = {}
do
  local av = K.Aviso
  K.Aviso = function(o, ...)
    local r = av(o, ...)
    local t = tostring(o and o.titulo)
    if r and (t:find("Acabaste tu vuelta de oro", 1, true) or t:find("Dejaste tu vuelta de oro", 1, true)) then
      dichos[#dichos + 1] = { titulo = t, texto = tostring(o.texto or "") }
    end
    return r
  end
end
local function limpio(s) return (tostring(s):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T[^|]*|t", "$")) end
local function plata(c) return limpio(N.Dinero(c)) end

local function ultima() local l = H.VueltasOro() return l[#l] end
local function empezar()
  dichos = {}
  TIEMPO_CORTO(120) -- (cada vuelta, en otro momento)
  reloj = reloj + 60
  local ok, por = H.Rato(30)
  if not REVISA(ok, "no empezó: " .. tostring(por)) then return nil end
  correr()
  local a = G.Actual()
  if not REVISA(a and a.id == MIA, "la vuelta no quedó abierta como tu ruta") then return nil end
  return ultima()
end
local function cerrarVendiendo(venta, repara)
  local n = 0
  while H.Ruta() and H.Ruta().i < H.Ruta().total and n < 6 do n = n + 1 H.Saltar() RUN_TIMERS(1) end
  FIRE_EVENT("MERCHANT_SHOW")
  if venta then mueve(venta) end
  if repara then mueve(-repara) end
  FIRE_EVENT("MERCHANT_CLOSED")
  RUN_TIMERS(5)
  correr()
  TIEMPO_CORTO(5)
end

FIEL_POSICION_MAPA(1437, 0.10, 0.58)
FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
RUN_TIMERS(2)

PASO("terminarla: una tarjeta con lo ganado (sin el correo), el tiempo y lo calculado", function()
  if not empezar() then return end
  botin(2500)
  buzon(50000) -- 5 de oro de tu otro personaje
  botin(1500)
  reloj = reloj + 1500
  cerrarVendiendo(6000, 2000)
  local v = ultima()
  print(format("KPI U3: registro: seg=%s ganado=%s gastado=%s estimado=%s compara=%s (antes: oro=%s, con el correo y la reparación)",
    tostring(v.seg), tostring(v.ganado), tostring(v.gastado), tostring(v.estimado), tostring(v.compara), tostring(v.oro)))
  REVISA(#dichos == 1, "salieron " .. #dichos .. " tarjetas (debe ser una)")
  local t = limpio(dichos[1] and dichos[1].texto)
  print("KPI U3: tarjeta: " .. tostring(dichos[1] and dichos[1].titulo) .. " | " .. t)
  REVISA(v.ganado == 10000 and v.gastado == 2000, "no contó bien: ganado " .. tostring(v.ganado) .. " (10000), gastado " .. tostring(v.gastado) .. " (2000)")
  REVISA(t:find(plata(10000), 1, true) and not t:find(plata(58000), 1, true), "la tarjeta no dice lo que ganaste de verdad: " .. t)
  REVISA(t:find("25 min", 1, true), "la tarjeta no dice en cuánto tiempo: " .. t)
  REVISA(v.estimado and t:find(limpio(AlfaRuta.VueltaOro.Unos(v.estimado)), 1, true) and t:find("calculaba", 1, true), "la tarjeta no dice lo que Alfa calculaba: " .. t)
  REVISA(v.compara == true, "una vuelta terminada y vendida debía servir para medir el cálculo")
  -- Nunca más que lo que el lugar deja en todo el tiempo de la vuelta.
  REVISA(v.estimado and v.estimado < v.calculo * 1500 / 3600, "lo calculado no descuenta la ida y el cierre")
end)

PASO("dejarla: a los 10 min, la tarjeta; a los 2 min, sin cifras de más", function()
  if not empezar() then return end
  botin(1200)
  reloj = reloj + 900
  H.Terminar()
  TIEMPO_CORTO(5)
  local v = ultima()
  local t = limpio(dichos[1] and dichos[1].texto)
  print("KPI U3: dejada a los 15 min: " .. t)
  REVISA(#dichos == 1 and dichos[1].titulo:find("Dejaste", 1, true), "al dejarla salieron " .. #dichos .. " tarjetas (debe ser una)")
  REVISA(t:find(plata(1200), 1, true) and t:find("15 min", 1, true), "no dice lo que ganaste y en cuánto: " .. t)
  REVISA(t:find("sin vender", 1, true) and not t:find("%", 1, true), "juzga el cálculo de una vuelta sin vender: " .. t)
  REVISA(v.hecha == false and not v.compara, "una que dejaste no sirve para medir el cálculo")
  if not empezar() then return end
  botin(300)
  reloj = reloj + 120
  H.Terminar()
  TIEMPO_CORTO(5)
  t = limpio(dichos[1] and dichos[1].texto)
  print("KPI U3: dejada a los 2 min: " .. t)
  REVISA(#dichos == 1 and not t:find("calculaba", 1, true), "a los 2 min ya compara: " .. t)
end)

PASO("la X de su pestaña (y otra vuelta encima) también es dejarla", function()
  if not empezar() then return end
  botin(1000)
  reloj = reloj + 600
  for i, p in ipairs((G.Pestanas())) do if p.id == MIA then G.CerrarPestana(i) break end end
  RUN_TIMERS(2)
  TIEMPO_CORTO(5)
  local v = ultima()
  REVISA(H.Ruta() == nil and v.f == reloj, "al cerrar su pestaña la vuelta no se anotó como terminada")
  REVISA(#dichos == 1 and limpio(dichos[1].texto):find(plata(1000), 1, true), "al cerrar su pestaña salieron " .. #dichos .. " tarjetas")
  local primera = empezar()
  if not primera then return end
  botin(700)
  reloj = reloj + 600
  local segunda = empezar()
  REVISA(primera ~= segunda and primera.f == reloj and primera.hecha == false, "otra vuelta encima dejó la primera sin fin")
  REVISA(#dichos == 1, "al empezar otra encima salieron " .. #dichos .. " tarjetas de la de antes (debe ser una)")
  H.Terminar(true)
end)

PASO("en combate no sale nada; al terminar la pelea, una", function()
  if not empezar() then return end
  botin(1100)
  reloj = reloj + 700
  local pelea = InCombatLockdown
  InCombatLockdown = function() return true end
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  H.Terminar()
  TIEMPO_CORTO(3)
  REVISA(#dichos == 0, "salió en plena pelea")
  InCombatLockdown = pelea
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  for _ = 1, 10 do RUN_TIMERS(1) TIEMPO_CORTO(1) end
  REVISA(#dichos == 1, "al terminar la pelea salieron " .. #dichos .. " tarjetas (debe ser una)")
end)

PASO("lo que se vende mejor en la subasta, aparte: solo lo que juntaste", function()
  local o = Ru.Oro.Mejor()
  local caro
  for _, x in ipairs(AD.SueltaDe(o.pnj[1]).objetos) do if not x.mision then caro = x.id break end end
  local r = CoM.Reino()
  r.p[caro], r.h[caro] = nil, nil
  CoM.Anotar(caro, 20000, 20, 1)
  local tengo = 2
  local GC0 = C_Item.GetItemCount
  C_Item.GetItemCount = function(id) return id == caro and tengo or 0 end
  if empezar() then
    tengo = 7
    reloj = reloj + 1500
    cerrarVendiendo(3000)
    local v = ultima()
    local debe = 5 * (AlfaComercio.ValorNeto(caro) or 0)
    local t = limpio(dichos[1] and dichos[1].texto)
    print(format("KPI U3: subasta: guardado=%s (debe ser %s) | %s", tostring(v.guardado), tostring(debe), t))
    REVISA(debe > 0 and v.guardado and math.abs(v.guardado - debe) <= 1, "no contó lo que juntaste para la subasta")
    REVISA(v.ganado == 3000, "lo de la subasta se sumó a lo ganado: " .. tostring(v.ganado))
    REVISA(t:find("para la subasta", 1, true), "la tarjeta no dice lo que juntaste para la subasta: " .. t)
  end
  C_Item.GetItemCount = GC0
  r.p[caro], r.h[caro] = nil, nil
end)

local Vo = AlfaRuta.VueltaOro
PASO("el rato fuera del juego no es de la vuelta", function()
  if not REVISA(Vo, "no hay AlfaRuta.VueltaOro") or not empezar() then return end
  botin(900)
  reloj = reloj + 600
  FIRE_EVENT("PLAYER_LOGOUT")
  reloj = reloj + 36000 -- diez horas
  Vo.AlVolver()
  reloj = reloj + 300
  H.Terminar()
  TIEMPO_CORTO(5)
  REVISA(ultima().seg == 900, "contó " .. tostring(ultima().seg) .. " s de vuelta (son 900)")
end)

PASO("/alfa comercio cifras dice cómo va el cálculo (meta: ±30 %), con las últimas 20", function()
  local l = H.VueltasOro()
  REVISA(#l <= 20, "guarda " .. #l .. " vueltas (el tope es 20)")
  if not REVISA(Vo, "no hay AlfaRuta.VueltaOro") then return end
  local function cifras()
    local dicho = {}
    CON(N, { Imprimir = function(s) dicho[#dicho + 1] = tostring(s) end }, function() SlashCmdList.ALFA("comercio cifras") end)
    for _, s in ipairs(dicho) do if s:find("Vueltas de oro", 1, true) then return s, #dicho end end
    return "", #dicho
  end
  for i = #l, 1, -1 do l[i] = nil end
  REVISA(cifras():find("aún no", 1, true), "sin vueltas no dice que aún no: " .. cifras())
  local function pon(ganado, guardado, estimado) l[#l + 1] = { i = reloj + #l, f = reloj, m = 30, hecha = true, seg = 1500, ganado = ganado, gastado = 0, guardado = guardado, estimado = estimado, compara = true } end
  pon(9000, 0, 10000) pon(7000, 4000, 10000) pon(5000, 0, 10000)
  l[#l + 1] = { i = 1, f = 2, m = 30, hecha = false, seg = 600, ganado = 10, gastado = 0, guardado = 0, estimado = 5000 } -- (dejada: no cuenta)
  l[#l + 1] = { i = 3, f = 4, m = 30, hecha = true, oro = 10, calculo = 5000 } -- (de la 1.7.0: no cuenta)
  local s = cifras()
  print("KPI U3: " .. s)
  REVISA(s:find("(3)", 1, true) and s:find("83 %", 1, true) and s:find("2: coincide", 1, true), "no dice bien cómo va: " .. s)
  l[1].ganado, l[2].ganado = 1000, 0
  s = cifras()
  REVISA(s:find("no coincide", 1, true), "con 33 % de lo calculado dice que coincide: " .. s)
  REVISA_GUARDADO("al final")
  RATON_LIMPIO("al final")
end)

PRUEBA_FIN()
