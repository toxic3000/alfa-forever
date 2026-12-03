-- Prueba de la 1.5.4: las otras naves de Forever (equipo A).
--
-- Pendiente de la 1.5.3: el juego instalado (DBFilesClient/TaxiPathNode.db2, leída con
-- tools/casc.py) trae tres barcos de Forever que la red de viaje no conocía: «Llévame» no los
-- usaba hasta verlos dos veces.
--   11616  Ventormenta (el puerto) <> Auberdine.
--   11167  Menethil > Costasur > Auberdine > Menethil: una ronda de tres paradas, siempre en
--          ese sentido; reemplaza al barco clásico de Menethil a Auberdine (176310).
--   11391  Tanaris (Puerto Bonvapor) <> un puerto nuevo al este de los Reinos (zona 2548).
-- Se revisa:
--   0. la red los trae (con tiempos con sentido; la ronda en pares con su ida y su vuelta);
--   1. «Llévame» de Ventormenta a Auberdine toma el barco del puerto;
--   2. de Tanaris al puerto del este (y de vuelta) toma el barco nuevo;
--   3. la ronda: de Costasur a Auberdine directo; de Auberdine a Costasur dando la vuelta
--      por Menethil en UN solo barco (sin bajarse), y de Menethil a Auberdine igual;
--   4. una ruta clásica que no cambia (los mismos barcos y zepelines, los mismos segundos);
--   5. la flecha dice qué tomar (y «quédate a bordo» cuando para antes en otro muelle);
--   6. lo aprendido en una parada de la ronda sirve para todos sus pares; un pin por muelle;
--   7. el barco de Ventormenta que ya aprendiste jugando (antes no estaba en los datos) no sale dos veces.
-- Falla con HEAD: los pasos 0 a 3 y 5 a 7 (esas naves no estaban en la red). El 4 pasa con HEAD
-- y debe seguir pasando (son los segundos de la 1.5.3).
PRUEBA_AREA("1.5.4 naves")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local V = N.Viaje
local Cl = N.Cliente
local VP = V and V._p
local S = VP and VP.S
local format = string.format

REVISA(V and VP and V.Cargar and V.Cargar(), "no cargó Alfa_Viajes: " .. tostring(V and V.Motivo and V.Motivo()))
if not (V and VP and V.Listo()) then PRUEBA_FIN() return end

local function p(c, x, y) return { c = c, wx = x, wy = y } end
local VENTORMENTA = p(0, -9050.9, 445.5)
local AUBERDINE = p(1, 6410, 527)
local MENETHIL = p(0, -3790, -780)
local COSTASUR = p(0, -854.5, -576.3)
local GADGETZAN = p(1, -7162.1, -3845.9)
local PUERTO_ESTE = p(0, -8150, -5650)       -- junto a sus maestros de vuelo (TaxiNodes 3274, 3275)
local ORGRIMMAR = p(1, 1677.6, -4315.7)
local ENTRANAS = p(0, 1642.1, 239.8)
local TRINQUETE = p(1, -1051.4, -3653.8)
local BAHIA = p(0, -14457, 496.4)
local MUELLE_AUBERDINE = p(1, 6419.3, 818.9) -- el de Menethil (y ahora de la ronda)
local MUELLE_MENETHIL = p(0, -3721.4, -582.2)
local MUELLE_COSTASUR = p(0, -1102.6, -554.7)
local RIDES = { barco = true, zepelin = true, tranvia = true, aprendido = true }

local function texto(r)
  local t = {}
  for _, l in ipairs(r or {}) do
    t[#t + 1] = format("%s%s(%d s)", l.tipo, l.transporte and ("#" .. tostring(l.transporte) .. (l.lado or "")) or "", l.segundos or -1)
  end
  return table.concat(t, ", ")
end

local function rides(r)
  local out = {}
  for _, l in ipairs(r or {}) do if RIDES[l.tipo] then out[#out + 1] = l end end
  return out
end

local function ruta(nombre, faccion, desde, hasta)
  if VP.Olvidar then VP.Olvidar() end
  local r, motivo = V.Ruta(desde, hasta, { faccion = faccion })
  REVISA(r and #r >= 1, format("%s: sin ruta (%s)", nombre, tostring(motivo)))
  if not r then return nil, {} end
  local total = r[1].segundos + r[1].resto
  print(format("  %s: %s = %d s", nombre, texto(r), total))
  return r, rides(r), total
end

local function transporte(id)
  for _, t in ipairs(VP.Red().transportes) do if t.id == id then return t end end
  return nil
end

local function cerca(a, b, yd) return a and b and a.c == b.c and math.abs(a.wx - b.wx) <= yd and math.abs(a.wy - b.wy) <= yd end

PASO("0. la red trae las naves de Forever (y la ronda en pares con su ida y su vuelta)", function()
  local sw, ta = transporte(11616), transporte(11391)
  REVISA(sw, "falta el barco de Ventormenta a Auberdine (11616)")
  REVISA(ta, "falta el barco de Tanaris al puerto del este (11391)")
  for _, t in ipairs({ sw, ta }) do
    REVISA(t.tipo == "barco", "una nave de Forever a ras del agua no es barco: " .. tostring(t.tipo))
    REVISA((t.periodo or 0) >= 150 and (t.periodo or 0) <= 600, "período sin sentido: " .. tostring(t.periodo))
    REVISA((t.viaje or 0) >= 40 and (t.viaje or 0) <= 200, "viaje sin sentido: " .. tostring(t.viaje))
  end
  REVISA(sw and sw.faccion == 1, "el barco de Ventormenta debía ser de la Alianza")
  REVISA(ta and ta.faccion == 3, "el barco de Tanaris debía ser de las dos facciones")
  REVISA(sw and (sw.a.c == 1) and (sw.b.c == 0), "el barco de Ventormenta no une Kalimdor con los Reinos")
  REVISA(not transporte(176310), "el barco clásico de Menethil a Auberdine sigue en la red (lo reemplaza la ronda)")
  local pares = {}
  for _, t in ipairs(VP.Red().transportes) do if t.ronda == 11167 then pares[#pares + 1] = t end end
  REVISA(#pares == 3, "la ronda de Menethil, Costasur y Auberdine no viene en 3 pares: " .. #pares)
  for _, t in ipairs(pares) do
    REVISA(t.viajeDe and t.viajeDe.a and t.viajeDe.b and t.viajeDe.b > t.viajeDe.a,
      format("par %s: la vuelta (dando la ronda) no es más larga que la ida", tostring(t.id)))
    REVISA(t.sigue and t.sigue.ronda == 11167, "par sin el que sigue: " .. tostring(t.id))
    REVISA(t.pasaPor and #t.pasaPor == 1, "de b a a se para en una parada en medio: " .. tostring(t.id))
    REVISA(math.abs((t.periodo or 0) - 483) <= 30, "período de la ronda sin sentido: " .. tostring(t.periodo))
  end
  local ms = transporte(111671)
  -- (1.5.5: en Costasur se aborda en el muelle, a ~15 yd de donde se queda el barco: tools/viajes.py, abordaje)
  REVISA(ms and cerca(ms.a, MUELLE_MENETHIL, 2) and cerca(ms.b, MUELLE_COSTASUR, 20), "el primer par no va de Menethil a Costasur")
  REVISA(ms and cerca(ms.a, MUELLE_MENETHIL, 2), "la parada de Menethil no usa el muelle de siempre (en tierra)")
end)

PASO("1. «Llévame» de Ventormenta a Auberdine toma el barco del puerto", function()
  local _, rs, total = ruta("Ventormenta > Auberdine", 1, VENTORMENTA, AUBERDINE)
  REVISA(rs[1] and rs[1].transporte == 11616, "no toma el barco del puerto de Ventormenta: " .. tostring(rs[1] and rs[1].transporte))
  REVISA(#rs == 1, "más de un barco para un viaje directo: " .. #rs)
  REVISA(total and total < 1400, "tarda demasiado: " .. tostring(total))
  local _, vs = ruta("Auberdine > Ventormenta", 1, AUBERDINE, VENTORMENTA)
  REVISA(vs[1] and vs[1].transporte == 11616 and vs[1].lado == "a", "de vuelta no toma el barco del puerto")
  -- La Horda no lo toma (un puerto de la Alianza).
  local _, hs = ruta("Ventormenta > Auberdine (Horda)", 2, VENTORMENTA, AUBERDINE)
  for _, l in ipairs(hs) do REVISA(l.transporte ~= 11616, "la Horda toma el barco de Ventormenta") end
end)

PASO("2. De Tanaris al puerto del este y de vuelta: el barco nuevo", function()
  for _, f in ipairs({ 1, 2 }) do
    local _, rs = ruta("Gadgetzan > puerto del este (" .. f .. ")", f, GADGETZAN, PUERTO_ESTE)
    REVISA(rs[1] and rs[1].transporte == 11391, "no toma el barco de Tanaris: " .. tostring(rs[1] and rs[1].transporte))
    local _, vs = ruta("puerto del este > Gadgetzan (" .. f .. ")", f, PUERTO_ESTE, GADGETZAN)
    REVISA(vs[1] and vs[1].transporte == 11391, "de vuelta no toma el barco de Tanaris: " .. tostring(vs[1] and vs[1].transporte))
  end
end)

PASO("3. La ronda Menethil > Costasur > Auberdine", function()
  local _, rs = ruta("Costasur > Auberdine", 1, COSTASUR, AUBERDINE)
  REVISA(#rs == 1 and rs[1].transporte == 111672 and rs[1].lado == "a",
    "de Costasur a Auberdine no va directo en la ronda: " .. tostring(rs[1] and rs[1].transporte))
  REVISA(rs[1] and not rs[1].pasaPor, "de Costasur a Auberdine no para en medio")
  local _, vs = ruta("Auberdine > Costasur", 1, AUBERDINE, COSTASUR)
  REVISA(#vs == 1 and vs[1].transporte == 111672 and vs[1].lado == "b",
    "de Auberdine a Costasur no se queda a bordo dando la vuelta: " .. texto(vs))
  REVISA(vs[1] and vs[1].pasaPor and cerca(vs[1].pasaPor[1], MUELLE_MENETHIL, 2), "no sabe que para antes en Menethil")
  local _, ms = ruta("Menethil > Auberdine", 1, MENETHIL, AUBERDINE)
  REVISA(#ms == 1 and ms[1].transporte == 111673 and ms[1].lado == "b",
    "de Menethil a Auberdine no va en un solo barco: " .. texto(ms))
  -- La ida es la parte corta: de Menethil a Costasur menos que de Costasur a Menethil.
  local ida = ms[1] and ms[1].segundos
  local _, cs = ruta("Menethil > Costasur", 1, MENETHIL, COSTASUR)
  REVISA(#cs <= 1, "de Menethil a Costasur más de un barco: " .. texto(cs))
  REVISA(ida and ida > 200, "de Menethil a Auberdine (pasando por Costasur) cuenta muy poco: " .. tostring(ida))
end)

PASO("4. Una ruta clásica no cambia", function()
  -- (lo que daba la 1.5.3: los mismos transportes y los mismos segundos)
  -- (1.5.8, planificador: las caminatas ya no son la recta x1,25 sino lo medido por el mapa a pie
  -- (Alfa_Viajes/Andar.lua): el total cambia; lo que no cambia es cada transporte y lo que tarda:
  -- antes 458, 358 y 395 s en total, con 296, 291 y 273 s de zepelín y barco.)
  local CLASICAS = {
    { "Orgrimmar > Entrañas", 2, ORGRIMMAR, ENTRANAS, { 164871 }, 296 },
    { "Trinquete > Bahía del Botín", 2, TRINQUETE, BAHIA, { 20808 }, 291 },
    { "Menethil > Theramore", 1, MENETHIL, p(1, -3615.5, -4467.3), { 176231 }, 273 },
  }
  for _, c in ipairs(CLASICAS) do
    local _, rs = ruta(c[1], c[2], c[3], c[4])
    local ids, viaje = {}, 0
    for i, l in ipairs(rs) do ids[i], viaje = tostring(l.transporte), viaje + (l.segundos or 0) end
    REVISA(table.concat(ids, ",") == table.concat(c[5], ","), c[1] .. ": cambió de transporte: " .. table.concat(ids, ","))
    REVISA(math.abs(viaje - c[6]) <= 2, format("%s: cambió lo que tarda el transporte: %s s (antes %d)", c[1], tostring(viaje), c[6]))
  end
end)

local function flecha(faccion, desde, map, x, y, nombre, mundo)
  UnitFactionGroup = function() return faccion, faccion end
  local yo = { c = desde.c, wx = desde.wx, wy = desde.wy }
  Cl.PosicionJugador = function() return yo.c, yo.wx, yo.wy end
  Cl.EnInstancia = function() return false end
  if VP.Olvidar then VP.Olvidar() end
  if S then S.legs, S.para, S.camino, S.llego, S.sucio, S.ci = nil, nil, nil, nil, false, 1 end
  local t = V.Destino(map, x, y, nombre, { mundo = mundo })
  REVISA(t, "no se puso el destino " .. nombre)
  V.Muestra()
  return V.Tramos() or {}
end

PASO("5. La flecha dice qué tomar", function()
  local legs = flecha("Alliance", VENTORMENTA, 1439, 36, 45, "Auberdine", AUBERDINE)
  local barco, camina
  for i, leg in ipairs(legs) do
    if leg.kind == "boat" then barco, camina = leg, legs[i - 1] end
  end
  REVISA(barco and barco.transport and barco.transport.id == 11616, "la flecha no lleva al barco del puerto de Ventormenta")
  REVISA(barco and type(barco.label) == "string" and barco.label:find("barco", 1, true), "el barco no dice qué tomar: " .. tostring(barco and barco.label))
  REVISA(camina and camina.kind == "walk" and tostring(camina.label):find("barco", 1, true),
    "la caminata antes del barco no dice a dónde ir: " .. tostring(camina and camina.label))
  if V.Soltar then V.Soltar() end
  -- La ronda dando la vuelta: «para antes en Menethil, quédate a bordo».
  legs = flecha("Alliance", AUBERDINE, 1424, 50, 57, "Costasur", COSTASUR)
  barco = nil
  for _, leg in ipairs(legs) do if leg.kind == "boat" then barco = leg end end
  REVISA(barco and barco.transport and barco.transport.id == 111672, "la flecha no lleva a la ronda: " .. tostring(barco and barco.transport and barco.transport.id))
  REVISA(barco and barco.paraEnMedio == 1, "la flecha no sabe que el barco para antes en otro muelle")
  local Arrow = Alfa and Alfa.Nav and Alfa.Nav.arrow
  REVISA(Arrow and Arrow.DatosTarjeta, "no encuentro la flecha")
  local d = barco and Arrow and Arrow.DatosTarjeta and Arrow.DatosTarjeta(barco, "muelle", 600)
  REVISA(d and type(d.nota) == "string" and d.nota:find("quédate a bordo", 1, true),
    "la tarjeta del viaje no dice que te quedes a bordo: " .. tostring(d and d.nota))
  if V.Soltar then V.Soltar() end
end)

PASO("6. Lo aprendido en una parada de la ronda sirve a todos sus pares; un pin por muelle", function()
  -- Parado en el muelle de Menethil, el barco sale, y te paras en Costasur.
  local ahora, pos = 1800000000, MUELLE_MENETHIL
  local Pv = VP.Servidor
  VP.Servidor = function() return ahora end
  Cl.PosicionJugador = function() return pos.c, pos.wx, pos.wy end
  Cl.EnInstancia = function() return false end
  VP.Muestra() ahora = ahora + 4 VP.Muestra()
  local salida = ahora
  ahora = ahora + 30 pos = p(0, -2500, -700) VP.Muestra()
  ahora = ahora + 100 pos = MUELLE_COSTASUR VP.Muestra()
  ahora = ahora + 4 VP.Muestra()
  local b = V.Aprendido().barcos[111671]
  REVISA(b and b.a and b.a.salida == salida, "no anotó la salida de Menethil en la ronda")
  -- De Menethil sale la misma nave para Auberdine (el par Auberdine-Menethil, lado b).
  local t3 = transporte(111673)
  local w = t3 and VP.Espera(t3, "b", 0)
  REVISA(w ~= nil, "la salida medida en Menethil no sirve para ir de Menethil a Auberdine")
  VP.Servidor = Pv
  -- Un pin por muelle de la ronda (no dos encimados) en el mapa.
  local Mu = NS_OF("Alfa_Mundo")
  local Pin = Mu and Mu.PinesViaje
  local lugares = V.LugaresDeViaje()
  if Pin and lugares then
    local _, docks = Pin.Armar(lugares, { V = { Nodo = function() return nil end } })
    local enRonda = 0
    for _, d in ipairs(docks) do
      if tostring(d.transport):match("^11167%d$") then enRonda = enRonda + 1 end
    end
    REVISA(enRonda == 3, "la ronda no sale con un pin por muelle: " .. enRonda)
  else
    REVISA(false, "falta Alfa_Mundo/PinesViaje")
  end
  local Ru = NS_OF("Alfa_Rutas")
  if Ru and Ru.Barcos then
    -- (el banco no pasa los muelles a un mapa del juego: uno de prueba por continente)
    local function enMapa(q) return q and { map = 9000 + q.c, x = 50, y = 50, c = q.c, wx = q.wx, wy = q.wy } end
    CON(Ru.BD, { EnMapa = enMapa }, function()
      Ru.Barcos.Olvidar()
      local n, hacia = 0, nil
      for _, h in ipairs(Ru.Barcos.Lista()) do
        if tostring(h.id):match("^11167%d$") then
          n = n + 1
          REVISA(h.lado == "a", "un pin de la ronda en su lado b")
          hacia = hacia or h.hasta
        end
      end
      REVISA(n == 3, "los horarios de la ronda no salen uno por muelle: " .. n)
      REVISA(type(hacia) == "string" and hacia:find("\226\128\186", 1, true), "el horario de la ronda no dice a dónde sigue: " .. tostring(hacia))
      Ru.Barcos.Olvidar()
    end)
  end
end)

PASO("7. El barco de Ventormenta que ya aprendiste jugando no sale repetido", function()
  local d = VP.Cuenta()
  local antes = d.saltos
  d.saltos = {
    { a = p(0, -8660, 1350), b = p(1, 6550, 940), visto = 3, viaje = 80, f = 1 },   -- el del puerto: ya está en los datos
    { a = p(0, -5000, -3000), b = p(1, 3000, 3000), visto = 2, viaje = 90, f = 3 }, -- otro: sí entra
  }
  VP.RedCambio()
  local n, otro = 0, false
  for _, t in ipairs(VP.Red().transportes) do
    if t.tipo == "aprendido" then
      n = n + 1
      if t.a.wx == -5000 then otro = true end
    end
  end
  REVISA(n == 1 and otro, "lo aprendido del barco de Ventormenta se suma otra vez a la red (" .. n .. " aprendidos)")
  d.saltos = antes
  VP.RedCambio()
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
