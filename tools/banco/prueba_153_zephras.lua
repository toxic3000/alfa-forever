-- Prueba de la 1.5.3: llegar a la Isla Zephras (equipo B).
--
-- Pendiente de la 1.5.2: la isla (mapa 2991, de Forever) ya tenía su mapa a pie, pero la red
-- de viaje no sabía cómo se entra o se sale de ella: «Llévame» a un lugar de la isla desde
-- Kalimdor o los Reinos del Este no tenía ruta. El juego instalado sí lo dice
-- (DBFilesClient/TaxiPathNode.db2, leída con tools/casc.py): dos naves que van y vienen por el
-- aire, una de Mulgore (junto a Cima del Trueno) y otra del Bosque de Argénteos, con su parada
-- de 60 s en cada lado. tools/viajes.py las suma a Alfa_Viajes (Transportes.lua).
--   1. Desde Kalimdor (Cima del Trueno, Orgrimmar) a la isla: un tramo en nave de Kalimdor a la isla.
--   2. Desde los Reinos del Este (Entrañas, Ventormenta) a la isla: llega en nave.
--   3. De vuelta: de la isla a Kalimdor y a los Reinos del Este.
--   4. La flecha: «Toma el zepelín a ...» y «Camina hasta la torre del zepelín».
--   5. Un mapa nuevo al que ninguna ruta llega: el salto visto UNA vez ya sirve (antes, dos).
-- Falla con HEAD: los pasos 1 a 5 (no hay forma de llegar a la isla; el salto pedía dos veces).
PRUEBA_AREA("1.5.3 zephras")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local V = N.Viaje
local Cl = N.Cliente
local VP = V and V._p
local S = VP and VP.S
local format = string.format

REVISA(V and VP and V.Cargar and V.Cargar(), "no cargó Alfa_Viajes: " .. tostring(V and V.Motivo and V.Motivo()))
if not (V and VP and V.Listo()) then PRUEBA_FIN() return end

local ISLA = 2991
local function p(c, x, y) return { c = c, wx = x, wy = y } end
local META = p(ISLA, 2500, 600)           -- tierra adentro de la isla
local CIMA = p(1, -1197.2, 29.7)          -- Cima del Trueno (maestro de vuelo)
local ORGRIMMAR = p(1, 1677.6, -4315.7)
local ENTRANAS = p(0, 1642.1, 239.8)
local VENTORMENTA = p(0, -9050.9, 445.5)
local RIDES = { barco = true, zepelin = true, tranvia = true, aprendido = true }

local function texto(r)
  local t = {}
  for _, l in ipairs(r or {}) do
    t[#t + 1] = format("%s(%s>%s)", l.tipo, tostring(l.desde and l.desde.c), tostring(l.hasta and l.hasta.c))
  end
  return table.concat(t, ", ")
end

-- El tramo que cruza de un mapa a otro (en transporte).
local function cruce(r, de, a)
  for _, l in ipairs(r or {}) do
    if RIDES[l.tipo] and l.desde.c ~= l.hasta.c and (de == nil or l.desde.c == de) and l.hasta.c == a then return l end
  end
  return nil
end

local function ruta(nombre, faccion, desde, hasta, de)
  if VP.Olvidar then VP.Olvidar() end
  local r, motivo = V.Ruta(desde, hasta, { faccion = faccion })
  REVISA(r and #r >= 1, format("%s: sin ruta (%s)", nombre, tostring(motivo)))
  if not r then return nil end
  local l = cruce(r, de, hasta.c)
  REVISA(l, format("%s: ningún tramo cruza al mapa %d: %s", nombre, hasta.c, texto(r)))
  local ultimo = r[#r]
  REVISA(ultimo.hasta.c == hasta.c, format("%s: la ruta no termina en el mapa %d: %s", nombre, hasta.c, texto(r)))
  local total = r[1].segundos + r[1].resto
  REVISA(total > 60 and total < 3600, format("%s: %d s de viaje no tiene sentido: %s", nombre, total, texto(r)))
  print(format("  %s: %s (%d s)", nombre, texto(r), total))
  return r, l
end

PASO("0. la red sabe de la isla: un transporte con un lado en ella y el otro en un continente", function()
  local red = VP.Red()
  local n = 0
  for _, t in ipairs(red.transportes) do
    if (t.a.c == ISLA) ~= (t.b.c == ISLA) and t.tipo ~= "aprendido" then
      n = n + 1
      REVISA((t.periodo or 0) >= 120 and (t.periodo or 0) <= 900, "el período de la nave no tiene sentido: " .. tostring(t.periodo))
      REVISA((t.viaje or 0) >= 30 and (t.viaje or 0) <= 600, "el viaje de la nave no tiene sentido: " .. tostring(t.viaje))
    end
  end
  REVISA(n >= 2, "la red de viaje no trae las naves de la isla (" .. n .. ")")
end)

PASO("1. «Llévame» desde Kalimdor a la isla", function()
  local _, l = ruta("Cima del Trueno > isla", 2, CIMA, META, 1)
  REVISA(l and l.tipo == "zepelin", "desde Kalimdor no se toma la nave: " .. tostring(l and l.tipo))
  ruta("Orgrimmar > isla", 2, ORGRIMMAR, META, nil)
end)

PASO("2. «Llévame» desde los Reinos del Este a la isla", function()
  ruta("Entrañas > isla", 2, ENTRANAS, META, nil)
  ruta("Ventormenta > isla", 1, VENTORMENTA, META, nil)
end)

PASO("3. De vuelta: de la isla a Kalimdor y a los Reinos del Este", function()
  local _, l = ruta("isla > Cima del Trueno", 2, META, CIMA, ISLA)
  REVISA(l and l.desde.c == ISLA, "de la isla a Kalimdor no sale una nave de la isla")
  ruta("isla > Entrañas", 2, META, ENTRANAS, ISLA)
  ruta("isla > Ventormenta", 1, META, VENTORMENTA, ISLA)
end)

PASO("4. la flecha dice qué tomar", function()
  UnitFactionGroup = function() return "Horde", "Horda" end
  local yo = { c = CIMA.c, wx = CIMA.wx, wy = CIMA.wy }
  Cl.PosicionJugador = function() return yo.c, yo.wx, yo.wy end
  Cl.EnInstancia = function() return false end
  if VP.Olvidar then VP.Olvidar() end
  if S then S.legs, S.para, S.camino, S.llego, S.sucio, S.ci = nil, nil, nil, nil, false, 1 end
  local t = V.Destino(2665, 60, 70, "Isla Zephras", { mundo = META })
  REVISA(t, "no se puso el destino en la isla")
  V.Muestra()
  local legs = V.Tramos()
  local nave, camina
  for i, leg in ipairs(legs or {}) do
    if leg.kind == "zeppelin" and leg.to and leg.to.c == ISLA then nave = leg camina = legs[i - 1] end
  end
  REVISA(nave, "la flecha no lleva un tramo en nave a la isla: " .. texto(legs))
  REVISA(nave and type(nave.label) == "string" and nave.label:find("zepel", 1, true),
    "el tramo de la nave no dice qué tomar: " .. tostring(nave and nave.label))
  REVISA(camina and camina.kind == "walk" and type(camina.label) == "string" and camina.label:find("torre", 1, true),
    "la caminata antes de la nave no dice a dónde ir: " .. tostring(camina and camina.label))
  local sg = V.Seguimiento and V.Seguimiento()
  REVISA(sg and sg.Active, "la flecha no sigue el viaje")
  if V.Soltar then V.Soltar() end
end)

PASO("5. un mapa al que ninguna ruta llega: el salto visto una vez ya sirve", function()
  local NUEVO = 2992 -- (un mapa inventado: lo próximo de Forever)
  local a, b = p(1, -2300, -400), p(NUEVO, 500, 500)
  local ahora, pos = 1800000000, a
  local Pv = VP.Servidor
  VP.Servidor = function() return ahora end
  Cl.PosicionJugador = function() return pos.c, pos.wx, pos.wy end
  Cl.EnInstancia = function() return false end
  VP.Muestra() ahora = ahora + 10 VP.Muestra()         -- parado donde empieza el salto
  ahora = ahora + 5 VP.AlSalirDelMundo()
  pos = p(NUEVO, 520, 480)
  VP.AlEntrarAlMundo()
  ahora = ahora + 10 VP.Muestra()
  ahora = ahora + 10 pos = b VP.Muestra()
  ahora = ahora + 10 VP.Muestra()                       -- parado al llegar
  VP.Servidor = Pv
  if VP.Olvidar then VP.Olvidar() end
  local r = V.Ruta(p(1, -2250, -380), p(NUEVO, 600, 520), { faccion = 2 })
  REVISA(r and cruce(r, 1, NUEVO), "visto una vez, el salto a un mapa sin ruta no se usa: " .. texto(r))
  -- Entre continentes que ya se unen (un invocador, una pantalla rara) sigue pidiendo dos.
  local c1, c2 = p(1, 5000, 1000), p(0, -9000, -2000)
  ahora, pos = 1800005000, c1
  VP.Servidor = function() return ahora end
  VP.Muestra() ahora = ahora + 10 VP.Muestra()
  ahora = ahora + 5 VP.AlSalirDelMundo()
  pos = c2
  VP.AlEntrarAlMundo()
  ahora = ahora + 10 VP.Muestra()
  ahora = ahora + 10 VP.Muestra()
  VP.Servidor = Pv
  local nuevos = 0
  for _, t in ipairs(VP.Red().transportes) do
    if t.tipo == "aprendido" and t.a.c == 1 and t.b.c == 0 then nuevos = nuevos + 1 end
  end
  REVISA(nuevos == 0, "un salto entre continentes visto una vez ya entró a la red")
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
