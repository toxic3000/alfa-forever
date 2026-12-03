-- Prueba de la 1.5.7 (navegación): el mapa a pie por franjas, un solo cuadro de trabajo de fondo
-- y el banco que mide bien. docs/notas-1.5.7/analisis-rendimiento.md (H1, H3, H6, H8).
-- banco: BANCO_FIEL=1
--
-- Lo que se notaba en el juego: un saltito a los ~13 s de entrar y otro cada vez que llegabas a otro
-- continente (cargar el mapa a pie entero: 24-31 ms y ~11 MB en un cuadro), y cuadros de 11-16 ms
-- cuando la flecha buscaba un camino mientras Rutas o Comercio trabajaban (cada uno con su propio
-- presupuesto: se sumaban).
--   1. (H1) Al entrar en Kalimdor se carga solo la franja donde estás: poca memoria y pocos ms.
--   2. (H1) Una búsqueda que llega a otra franja la pide y la espera: se carga sola en su cuadro
--      (la búsqueda no corre en ese cuadro) y nunca en combate; al terminar la pelea, sigue.
--   3. (H1) Los caminos con las franjas a pedido son los mismos que con todo cargado (12 viajes
--      entre pueblos de los dos continentes).
--   3b. Un camino largo buscado cuadro a cuadro con el reloj de verdad termina con sus puntos (la 1.5.6
--      lo dejaba a medias al alisarlo: la búsqueda ya estaba «hecha» y no se seguía).
--   4. (H1) Una franja que no está (apagada, borrada) no da errores: «sin datos» y la red de antes.
--   5. (H3) La flecha, Rutas y Comercio trabajando a la vez no pasan del cuadro de Alfa (N.Tarea).
--   6. (H8) Leer un pedazo del mapa deja menos basura que antes.
--   7. (H6) El perfil del banco no se cobra su propia basura (la clave de cada función, una vez).
-- Falla con HEAD (1.5.6): el continente entero en un cuadro (~11 MB), sin franjas, la búsqueda no
-- espera en combate (ya estaba todo), 14+ ms por cuadro entre los tres y 66 KB por pedazo leído.
PRUEBA_AREA("1.5.7 navegacion")
local format, sqrt, max, floor = string.format, math.sqrt, math.max, math.floor
local reloj = os.clock -- (el del proceso: lo que tarda Alfa, no lo que hacen las otras pruebas a la vez)

local N = AlfaNucleo
local Cl = N.Cliente
local V = N.Viaje
local VP = V and V._p
local Se = VP and VP.Senderos

-- El jugador en Orgrimmar desde antes de entrar.
local yo = { c = 1, wx = 1677.6, wy = -4315.7 }
Cl.PosicionJugador = function() return yo.c, yo.wx, yo.wy end
Cl.EnInstancia = function() return false end
UnitFactionGroup = function() return "Horde", "Horda" end

-- Cada carga de un paquete del mapa a pie: nombre, cuadro (NOW), ms y KB que armó de una vez.
local cargas = {}
local la0 = C_AddOns.LoadAddOn
C_AddOns.LoadAddOn = function(n, ...)
  if type(n) == "string" and n:find("^Alfa_Senderos") then
    local m0, t0 = collectgarbage("count"), reloj()
    local r1, r2 = la0(n, ...)
    cargas[#cargas + 1] = { n = n, cuadro = NOW, ms = (reloj() - t0) * 1000, kb = collectgarbage("count") - m0 }
    return r1, r2
  end
  return la0(n, ...)
end

PRUEBA_ENTRAR()
local partes = rawget(_G, "AlfaSenderos") and AlfaSenderos.PARTES
function BANCO_SENDEROS_PAQUETES(mapa)
  local out = {}
  if type(partes) == "table" and partes[mapa] then
    for _, p in ipairs(partes[mapa]) do out[p[1]] = true end
  elseif Se and Se.ADDONS and Se.ADDONS[mapa] then
    out[Se.ADDONS[mapa]] = true
  end
  return out
end
local enFranjas = Se and type(Se.Partes) == "function" and type(partes) == "table"

PASO("1. Al entrar en Kalimdor: primero la franja donde estás, cada carga con poca memoria y pocos ms", function()
  REVISA(Se, "falta el mapa a pie (Senderos)")
  local kal, este = 0, 0
  for _, c in ipairs(cargas) do
    if c.n:find("^Alfa_Senderos_Kalimdor") then kal = kal + 1 end
    if c.n:find("^Alfa_Senderos_Este") then este = este + 1 end
    print(format("   CARGA al entrar %s: %.1f ms, %.0f KB", c.n, c.ms, c.kb))
    -- (la 1.5.6: el continente entero, ~11 000 KB y 24-31 ms en un cuadro)
    REVISA(c.kb < 4000, format("cargar %s armó %.0f KB de una vez (la 1.5.6: ~11 000 el continente; tope 4 000)", c.n, c.kb))
  end
  -- Lo que cuesta cargar cada paquete del mapa a pie de Kalimdor (leer + compilar + correr sus
  -- archivos, aparte, el mínimo de 3 veces: el reloj del banco es de pared y otras pruebas corren a la vez)
  local total, peor, peorN = 0, 0, nil
  for n in pairs(BANCO_SENDEROS_PAQUETES and BANCO_SENDEROS_PAQUETES(1) or {}) do
    local datos = PY_ADDON_FILES(n)
    local ms = math.huge
    if type(datos) == "string" and datos ~= "" then
      local fuentes, pos = {}, 1
      local function pedazo()
        local dos = datos:find(":", pos, true)
        local largo = tonumber(datos:sub(pos, dos - 1))
        local s = datos:sub(dos + 1, dos + largo)
        pos = dos + largo + 1
        return s
      end
      pedazo()
      while pos <= #datos do local ruta = pedazo() fuentes[#fuentes + 1] = { ruta, pedazo() } end
      for _ = 1, 3 do
        local t0 = reloj()
        for _, f in ipairs(fuentes) do
          local fn = loadstring(f[2], "@" .. f[1])
          setfenv(fn, { AlfaSenderos = { Agregar = function() end } })
          fn()
        end
        ms = math.min(ms, (reloj() - t0) * 1000)
      end
    end
    total = total + ms
    if ms > peor then peor, peorN = ms, n end
    print(format("   PAQUETE %s: %.1f ms (leer, compilar y correr; el mínimo de 3)", n, ms))
  end
  print(format("   Kalimdor entero: %.1f ms; el paquete más pesado, %s: %.1f ms (%.0f %%)", total, tostring(peorN), peor, total > 0 and peor / total * 100 or 0))
  REVISA(total > 0 and peor / total <= 0.4, format("el paquete más pesado de Kalimdor es el %.0f %% del continente (en franjas: 40 %% o menos)", total > 0 and peor / total * 100 or 100))
  REVISA(peor > 0 and peor < 12, format("cargar el paquete más pesado de Kalimdor toma %.1f ms (tope 12; la 1.5.6: 24-31 el continente)", peor))
  REVISA(este == 0, format("al entrar en Kalimdor se cargaron %d franjas del Este", este))
  REVISA(enFranjas, "el mapa a pie no va en franjas (AlfaSenderos.PARTES, Senderos.lua Se.Partes)")
  if enFranjas then
    REVISA(#partes[0] >= 3 and #partes[1] >= 3, format("pocas franjas: Este %d, Kalimdor %d", #partes[0], #partes[1]))
    -- la primera, la de donde estás; luego, a lo más la que pidió la flecha para tu primer paso
    local k = Se.FranjaDe(1, yo.wx)
    REVISA(cargas[1] and k and cargas[1].n == partes[1][k][1], format("la primera carga fue %s y no la franja donde estás (%s)",
      tostring(cargas[1] and cargas[1].n), tostring(k and partes[1][k][1])))
    REVISA(kal >= 1 and kal <= 2, format("al entrar se cargaron %d franjas de Kalimdor (la de donde estás y, si acaso, la de tu primer paso)", kal))
  end
end)

-- (de aquí en adelante la flecha no busca sus propios caminos: las búsquedas son las de la prueba;
-- una pregunta distinta de la flecha deja la de la prueba, como en el juego: un solo dueño)
local B = AlfaBase
local rutear0 = B.Ajuste("nav.navRouting")
B.PonerAjuste("nav.navRouting", false)

-- Pregunta hasta que la búsqueda termina (un pedazo por cuadro: RUN_TIMERS(1) es un cuadro).
local function sendero(c, x1, y1, x2, y2, vueltas, alCuadro)
  local pts, info
  for i = 1, vueltas or 4000 do
    pts, info = V.Sendero(c, x1, y1, x2, y2)
    if pts or info ~= "buscando" then break end
    if alCuadro then alCuadro(i) end
    RUN_TIMERS(1)
  end
  return pts, info
end
local function largo(pts)
  local l = 0
  for k = 1, #pts - 3, 2 do l = l + sqrt((pts[k + 2] - pts[k]) ^ 2 + (pts[k + 3] - pts[k + 1]) ^ 2) end
  return l
end

PASO("2. Una búsqueda que llega a otra franja la espera en su cuadro; en combate no se carga", function()
  if not REVISA(enFranjas, "sin franjas no hay nada que esperar") then return end
  NOW = NOW + 120 -- (pasada la entrada)
  -- De Forjaz a Thelsamar: la salida y la llegada en franjas distintas del Este, ninguna cargada.
  local F1, F2 = Se.FranjaDe(0, -4821.8), Se.FranjaDe(0, -5421.9)
  REVISA(F1 and F2 and F1 ~= F2, format("Forjaz y Thelsamar deberían estar en franjas distintas (%s, %s)", tostring(F1), tostring(F2)))
  REVISA(not V.SenderosListos(0), "el Este ya estaba cargado antes de buscar")
  local nombre2 = F2 and partes[0][F2][1]
  -- (quién corre la búsqueda en cada cuadro)
  local resumen0 = coroutine.resume
  local corrio = {}
  coroutine.resume = function(co, ...)
    local u = V.SenderosMedidas().ultima
    if u and co == u.co then corrio[NOW] = true end
    return resumen0(co, ...)
  end
  local pts, info = V.Sendero(0, -4821.8, -1155.4, -5421.9, -2930)
  REVISA(not pts and (info == "buscando" or info == "preparando"), "la primera pregunta debía empezar a buscar: " .. tostring(info))
  -- En pelea: la búsqueda avanza (1 ms por cuadro) hasta la franja que falta y la espera.
  local icl = InCombatLockdown
  InCombatLockdown = function() return true end
  local EnC = Cl.EnCombate
  Cl.EnCombate = function() return true end
  REVISA(VP.EnCombate(), "el banco no se puso en combate")
  for _ = 1, 300 do
    pts, info = V.Sendero(0, -4821.8, -1155.4, -5421.9, -2930)
    if pts or info ~= "buscando" then break end
    RUN_TIMERS(1)
  end
  local cargadaEnPelea = false
  for _, c in ipairs(cargas) do if c.n == nombre2 then cargadaEnPelea = true end end
  REVISA(not cargadaEnPelea, "en plena pelea se cargó la franja de la llegada (" .. tostring(nombre2) .. ")")
  REVISA(not pts and info == "buscando", "en plena pelea la búsqueda terminó sin la franja de la llegada: " .. tostring(info))
  InCombatLockdown, Cl.EnCombate = icl, EnC
  -- Fuera de pelea: la carga sola en su cuadro y la búsqueda termina.
  pts, info = sendero(0, -4821.8, -1155.4, -5421.9, -2930)
  coroutine.resume = resumen0
  if not pts then
    local u = V.SenderosMedidas().ultima
    print("   (la búsqueda: franja " .. tostring(u and u.franja) .. ", esperó " .. tostring(u and u.esperaCuadros) .. " cuadros, hecha "
      .. tostring(u and u.hecha) .. ", combate " .. tostring(VP.EnCombate()) .. ", animación " .. tostring(Se.Animando and Se.Animando()) .. ")")
  end
  REVISA(pts, "al terminar la pelea no salió el camino de Forjaz a Thelsamar: " .. tostring(info))
  local veces, cuadro = 0, nil
  for _, c in ipairs(cargas) do if c.n == nombre2 then veces = veces + 1 cuadro = c.cuadro end end
  REVISA(veces == 1, format("la franja de la llegada se pidió %d veces", veces))
  REVISA(cuadro and not corrio[cuadro], "en el cuadro en que se cargó la franja también corrió la búsqueda (debía ir sola)")
  if pts then print(format("   Forjaz → Thelsamar: %.0f yd, %d puntos", largo(pts), #pts / 2)) end
end)

-- Los viajes entre pueblos con vuelo (los del análisis, analisis157_rendimiento_senderos.lua).
local NODOS = {
  orgrimmar = { 1, 1677.6, -4315.7 }, encrucijada = { 1, -441.8, -2596.1 }, cimaTrueno = { 1, -1197.2, 29.7 },
  mojache = { 1, -4419.9, 199.3 }, astranaar = { 1, 2827.3, -289.2 }, splintertree = { 1, 2302.4, -2524.6 },
  gadgetzan = { 1, -7048.9, -3780.4 }, vientoLibre = { 1, -5407.7, -2414.3 },
  brackenwall = { 1, -3147.4, -2842.2 }, trinquete = { 1, -956.0, -3754.0 },
  ventormenta = { 0, -8840.6, 489.7 }, centinela = { 0, -10628.9, 1036.7 }, forjaz = { 0, -4821.8, -1155.4 },
  menethil = { 0, -3792.3, -783.3 }, entranas = { 0, 1568.6, 268 }, sepulcro = { 0, 478.9, 1536.6 },
  villaOscura = { 0, -10515.5, -1261.7 }, lagoSombrio = { 0, -9429.1, -2231.4 }, thelsamar = { 0, -5421.9, -2930 },
}
local VIAJES = {
  { "orgrimmar", "encrucijada" }, { "encrucijada", "cimaTrueno" }, { "cimaTrueno", "mojache" },
  { "astranaar", "splintertree" }, { "gadgetzan", "vientoLibre" }, { "encrucijada", "brackenwall" },
  { "encrucijada", "trinquete" },
  { "ventormenta", "centinela" }, { "forjaz", "menethil" }, { "entranas", "sepulcro" },
  { "villaOscura", "lagoSombrio" }, { "forjaz", "thelsamar" },
}
-- (de una vez, sin cuadros: P.sincrono, como prueba_149_viaje; las franjas llegan cuando la búsqueda las pide)
local function viajes()
  local out = {}
  VP.sincrono = true
  for i, v in ipairs(VIAJES) do
    local a, b = NODOS[v[1]], NODOS[v[2]]
    NOW = NOW + 200 -- (lo ya hallado no vale para el siguiente: cada búsqueda entera)
    local pts, info = V.Sendero(a[1], a[2], a[3], b[2], b[3])
    out[i] = pts and format("%.1f yd en %d puntos", info, #pts / 2) or ("sin camino: " .. tostring(info))
  end
  VP.sincrono = nil
  return out
end

PASO("3. Los caminos con las franjas a pedido son los mismos que con todo cargado", function()
  if not REVISA(enFranjas, "sin franjas no hay qué comparar") then return end
  Se.Olvidar(true)
  local antes = #cargas
  local aPedido = viajes()
  local pedidas = #cargas - antes
  -- Ahora todo cargado (como la 1.5.6) y lo buscado, olvidado.
  Se.precargando = true
  for mapa, ps in pairs(partes) do for k = 1, #ps do Se.Cargar(mapa, k) end end
  Se.precargando = nil
  Se.Olvidar(true)
  local todo = viajes()
  local iguales = 0
  for i, v in ipairs(VIAJES) do
    print(format("   VIAJE %-12s -> %-12s %s", v[1], v[2], aPedido[i]))
    if aPedido[i] == todo[i] then iguales = iguales + 1
    else REVISA(false, format("%s → %s: con franjas %s, con todo cargado %s", v[1], v[2], aPedido[i], todo[i])) end
  end
  print(format("   %d de %d iguales; las búsquedas pidieron %d franjas", iguales, #VIAJES, pedidas))
  local con = 0
  for _, s in ipairs(aPedido) do if s:find(" yd ") then con = con + 1 end end
  REVISA(con >= 8, format("solo %d de %d viajes tuvieron camino", con, #VIAJES))
end)

PASO("3b. Un camino largo, con el reloj de verdad y cuadro a cuadro, termina con sus puntos", function()
  -- (la 1.5.6 marcaba la búsqueda «hecha» antes de alisar el camino; alisar uno largo cede el cuadro y
  -- ya no se seguía: sin puntos, la flecha tomaba la red de antes y a los 2 s volvía a buscar lo mismo)
  local bien, malos, otraVez = 0, {}, {}
  for _, v in ipairs({ { "orgrimmar", "encrucijada" }, { "astranaar", "splintertree" }, { "ventormenta", "centinela" },
    { "entranas", "sepulcro" }, { "encrucijada", "trinquete" } }) do
    local a, b = NODOS[v[1]], NODOS[v[2]]
    NOW = NOW + 200
    local antes = V.SenderosMedidas().buscadas
    local pts, info = sendero(a[1], a[2], a[3], b[2], b[3], 3000)
    local veces = V.SenderosMedidas().buscadas - antes
    if pts then bien = bien + 1 else malos[#malos + 1] = v[1] .. " → " .. v[2] .. ": " .. tostring(info) end
    if veces > 1 then otraVez[#otraVez + 1] = format("%s → %s (%d veces)", v[1], v[2], veces) end
  end
  print(format("   %d de 5 caminos largos con puntos; buscados otra vez: %d", bien, #otraVez))
  REVISA(#malos == 0, "caminos largos que se quedaron sin puntos: " .. table.concat(malos, "; "))
  REVISA(#otraVez == 0, "caminos que hubo que buscar otra vez (la primera búsqueda se quedó a medias): " .. table.concat(otraVez, "; "))
end)

PASO("4. Una franja que no está no da errores", function()
  if not REVISA(enFranjas, "sin franjas") then return end
  -- (una franja de más en el índice, de un paquete que no existe: como uno apagado o borrado)
  local ps = partes[1]
  local ultima = ps[#ps][3]
  ps[#ps + 1] = { "Alfa_Senderos_Kalimdor_99", ultima + 1, 63 }
  local x = (2048 - ((ultima + 2) * 64 + 32) - 0.5) * (1600 / 3 / 64) -- (un punto de esa fila)
  local antes = #ERRORS
  Se.Olvidar(true)
  local pts, info = sendero(1, -7048.9, -3780.4, x, -3780.4, 600)
  REVISA(#ERRORS == antes, "con una franja que no está hubo errores")
  REVISA(not pts and info ~= "buscando", "hacia una franja que no está la búsqueda no terminó: " .. tostring(info))
  ps[#ps] = nil
  -- La flecha sigue con la red de antes.
  local p2 = V.Camino(1, -7048.9, -3780.4, x, -3780.4)
  REVISA(V.FuenteCamino() ~= "senderos", "hacia una franja que no está la flecha dijo que iba por los Senderos")
  Se.Olvidar(true)
end)

PASO("5. La flecha, Rutas y Comercio trabajando a la vez no pasan del cuadro de Alfa", function()
  local Ru, Co = NS_OF("Alfa_Rutas"), NS_OF("Alfa_Comercio")
  if not REVISA(Ru and Ru.Tareas and Co and Co.Tarea and Co.motorTareas, "faltan las tareas de Rutas o de Comercio") then return end
  local Tr = N.Tarea
  -- (el reloj fiel: cada temporizador a su hora; el pedazo de la flecha espera en uno de 0 s y corre en
  -- el mismo cuadro que los motores de Rutas y Comercio)
  RELOJ_FIEL()
  local motorFiel
  for _, f in ipairs(ALL_FRAMES()) do
    local fn = rawget(f, "_scripts") and f._scripts.OnUpdate
    if fn and (debug.getinfo(fn, "S").source or ""):find("api%.lua") then motorFiel = f end
  end
  if not REVISA(motorFiel, "no encontré el reloj fiel del banco") then return end
  local seguir, fin = true, reloj() + 20
  local function ocupado(ms) local t = reloj() + ms / 1000 while reloj() < t do end end
  -- (dos tareas que no acaban solas: trabajan de 0,25 ms en 0,25 ms y ceden cuando les toca)
  Ru.Tareas.Lanzar("prueba157", function(ceder) while seguir and reloj() < fin do ocupado(0.25) ceder() end end)
  Co.Tarea("prueba157", function() while seguir and reloj() < fin do ocupado(0.25) Co.Ceder() end end)
  -- Y una búsqueda larga de la flecha (de Orgrimmar a Mojache).
  Se.Olvidar(true)
  NOW = NOW + 200
  local pts, info = V.Sendero(1, 1677.6, -4315.7, -4419.9, 199.3)
  REVISA(not pts, "la búsqueda larga terminó de una vez: " .. tostring(info))
  local marcoRu
  for _, f in ipairs(ALL_FRAMES()) do
    local fn = rawget(f, "_scripts") and f._scripts.OnUpdate
    if fn and (debug.getinfo(fn, "S").source or ""):find("Alfa_Rutas[/\\]Tareas%.lua") then marcoRu = f end
  end
  if not REVISA(marcoRu, "no encontré el marco de las tareas de Rutas") then seguir = false return end
  local peor, suma, n, sen = 0, 0, 0, 0
  for cuadro = 1, 30 do
    NOW = NOW + 0.016
    local s0 = V.SenderosMedidas().ms
    local t0 = reloj()
    FIRE(motorFiel, "OnUpdate", 0.016)
    FIRE(marcoRu, "OnUpdate", 0.016)
    FIRE(Co.motorTareas, "OnUpdate", 0.016)
    local ms = (reloj() - t0) * 1000
    if cuadro > 2 then
      peor, suma, n = max(peor, ms), suma + ms, n + 1
      sen = sen + (V.SenderosMedidas().ms - s0)
    end
  end
  seguir = false
  for _ = 1, 50 do
    NOW = NOW + 0.016
    FIRE(marcoRu, "OnUpdate", 0.016) FIRE(Co.motorTareas, "OnUpdate", 0.016)
    if not (Ru.Tareas.Corriendo("prueba157") or Co.Ocupado("prueba157")) then break end
  end
  local prom = suma / max(1, n)
  print(format("   CUADROS con los tres: en promedio %.1f ms, el peor %.1f ms (la flecha %.1f ms por cuadro)", prom, peor, sen / max(1, n)))
  REVISA(sen > 0, "la búsqueda de la flecha no avanzó mientras Rutas y Comercio trabajaban")
  -- (la 1.5.6: 8 de Rutas + 3 de Comercio + 3 de la flecha = 14 ms o más; ahora 8 entre todos y un poco.
  -- El promedio: un cuadro suelto puede tocar con otro proceso de la máquina)
  REVISA(prom <= 10.5, format("con la flecha, Rutas y Comercio a la vez un cuadro toma %.1f ms en promedio (tope 10,5: el cuadro de Alfa son 8)", prom))
  Se.Olvidar(true)
end)

PASO("6. Leer un pedazo del mapa deja menos basura", function()
  if not REVISA(Se and Se.ZonaDe, "falta Se.ZonaDe") then return end
  Se.Olvidar(true)
  VP.sincrono = true
  -- (los pedazos de la franja de Orgrimmar, ya cargada)
  collectgarbage("collect")
  collectgarbage("stop")
  local m0, n0 = collectgarbage("count"), V.SenderosMedidas().pedazos
  for B = 24, 28 do
    for A = 20, 50 do Se.ZonaDe(1, B * 64, A * 64, 0) end
  end
  local leidos = V.SenderosMedidas().pedazos - n0
  local kb = (collectgarbage("count") - m0) / max(1, leidos)
  collectgarbage("restart")
  VP.sincrono = nil
  -- (los mismos 117 pedazos en la 1.5.6: 112,9 KB cada uno; en la 1.5.7, 104,2)
  print(format("   %d pedazos leídos: %.1f KB por pedazo (la 1.5.6: ~113)", leidos, kb))
  REVISA(leidos >= 40, "se leyeron muy pocos pedazos: " .. leidos)
  REVISA(kb < 108, format("leer un pedazo dejó %.1f KB (la 1.5.6: ~113; tope 108)", kb))
  Se.Olvidar(true)
end)

PASO("7. El perfil del banco no se cobra su propia basura", function()
  local f = CreateFrame("Frame", nil, UIParent)
  f:SetScript("OnUpdate", function() end)
  local on = PERFIL_ON
  PERFIL_ON = true
  for _ = 1, 3 do FIRE(f, "OnUpdate", 0.016) end -- (la primera arma su clave)
  for k in pairs(PERFIL_KB) do PERFIL_KB[k] = nil end
  collectgarbage("collect")
  collectgarbage("stop")
  for _ = 1, 200 do FIRE(f, "OnUpdate", 0.016) end
  collectgarbage("restart")
  local kb = 0
  for _, v in pairs(PERFIL_KB) do kb = kb + v end
  PERFIL_ON = on
  f:SetScript("OnUpdate", nil)
  print(format("   un OnUpdate vacío, 200 veces: %.1f KB cobrados (la 1.5.6: ~1,1 KB por vez)", kb))
  REVISA(kb < 5, format("el perfil cobró %.0f KB a un OnUpdate que no hace nada (era la basura del banco)", kb))
end)

C_AddOns.LoadAddOn = la0
B.PonerAjuste("nav.navRouting", rutear0 ~= false)
-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
