-- banco: BANCO_FIEL=1
-- Prueba de la 1.5.9 (equipo hacer): «Hacer oro» según dónde estás y tu nivel.
--
-- Lo que decía Toxic: Alfa le proponía lo mismo en Menethil, Bahía del Botín, Theramore y Ventormenta.
-- Aquí: en cada lugar sale lo suyo; enemigos de tu nivel (6 menos a 2 más), de ninguna élite, nunca en
-- tierra del otro bando, para los dos bandos y del 5 al 60; y la cifra, siempre como cálculo.
PRUEBA_AREA("1.5.9 hacer oro")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local N = AlfaNucleo
if N.Entrando then N.Entrando = function() return false end end
local AD = AlfaDatos
AD.Cargar()
local Ru = NS_OF("Alfa_Rutas")
local O = Ru.Oro
if not REVISA(O, "no existe Rutas/Oro.lua") then return PRUEBA_FIN() end

local function estoy(mapa, x, y)
  FIEL_POSICION_MAPA(mapa, x, y)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  RUN_TIMERS(2)
end
local function revisa(quien, o, nivel, lado)
  if not REVISA(o, quien .. ": no encontró dónde") then return end
  REVISA(o.desde >= nivel - 6 and o.hasta <= nivel + 2, ("%s: manda a enemigos de %d a %d"):format(quien, o.desde, o.hasta))
  REVISA(o.porHora > 0 and o.map and o.x > 0 and o.x < 100 and o.y > 0 and o.y < 100, quien .. ": el lugar no está en su mapa")
  local dueno = AD.BandoZona(o.zona)
  REVISA(not dueno or dueno == lado, quien .. ": manda a tierra del otro bando (" .. tostring(Ru.Zona(o.map)) .. ")")
  for _, id in ipairs(o.pnj) do
    local i = AD.Info(id)
    REVISA(not i or (i.rango or 0) == 0, quien .. ": el enemigo " .. id .. " es de élite o raro")
  end
  REVISA(#o.pnj > 0, quien .. ": no dice qué cazar")
end

PASO("Toxic, en cuatro lugares: en cada uno, lo suyo", function()
  local LUG = { { "Menethil", 1437, 0.10, 0.58 }, { "Bahía del Botín", 1434, 0.27, 0.77 }, { "Theramore", 1445, 0.66, 0.46 }, { "Ventormenta", 1453, 0.60, 0.70 } }
  local vistos, n = {}, 0
  for _, l in ipairs(LUG) do
    estoy(l[2], l[3], l[4])
    local o = O.Mejor()
    revisa(l[1], o, 35, "A")
    if o then
      print(("PRUEBA: en %s: %s (%d-%d), %s, a %d min"):format(l[1], Ru.Zona(o.map), o.desde, o.hasta, O.Cifra(o.porHora), math.floor(o.segundos / 60 + 0.5)))
      local k = o.c .. ":" .. math.floor(o.wx) .. ":" .. math.floor(o.wy)
      if not vistos[k] then vistos[k] = true n = n + 1 end
      REVISA(o.segundos <= 1500, l[1] .. ": manda a " .. math.floor(o.segundos / 60) .. " min de camino")
    end
  end
  -- (Ventormenta y Bahía del Botín pueden dar lo mismo: a tu nivel, lo de en medio)
  REVISA(n >= 3, "en cuatro lugares solo propone " .. n .. " distintos")
end)

PASO("los dos bandos, varias razas y clases, del 5 al 60", function()
  local CASOS = {
    { "Humano pícaro", { bando = "Alianza", raza = "Humano", clase = "ROGUE" }, "A", { { 5, 1429, 0.42, 0.65 }, { 12, 1436, 0.56, 0.47 }, { 22, 1431, 0.74, 0.45 }, { 30, 1437, 0.10, 0.58 } } },
    { "Enano cazador", { bando = "Alianza", raza = "Enano", clase = "HUNTER" }, "A", { { 6, 1426, 0.47, 0.52 }, { 15, 1432, 0.35, 0.48 }, { 45, 1446, 0.51, 0.28 } } },
    { "Elfo druida", { bando = "Alianza", raza = "Elfo de la noche", clase = "DRUID" }, "A", { { 5, 1438, 0.56, 0.59 }, { 14, 1439, 0.37, 0.44 }, { 25, 1440, 0.36, 0.50 } } },
    { "Orco brujo", { bando = "Horda", raza = "Orco", clase = "WARLOCK" }, "H", { { 5, 1411, 0.52, 0.42 }, { 15, 1413, 0.52, 0.30 }, { 25, 1442, 0.46, 0.60 }, { 40, 1434, 0.32, 0.29 } } },
    { "Tauren guerrero", { bando = "Horda", raza = "Tauren", clase = "WARRIOR" }, "H", { { 7, 1412, 0.46, 0.60 }, { 28, 1441, 0.45, 0.50 }, { 50, 1444, 0.75, 0.44 } } },
    { "Renegado mago", { bando = "Horda", raza = "No-muerto", clase = "MAGE" }, "H", { { 6, 1420, 0.60, 0.52 }, { 14, 1421, 0.43, 0.41 }, { 24, 1424, 0.62, 0.20 }, { 60, 1423, 0.80, 0.58 } } },
    { "Humano paladín", { bando = "Alianza", raza = "Humano", clase = "PALADIN" }, "A", { { 55, 1422, 0.42, 0.85 }, { 60, 1452, 0.60, 0.38 } } },
  }
  for _, c in ipairs(CASOS) do
    for _, l in ipairs(c[4]) do
      local j = {}
      for k, v in pairs(c[2]) do j[k] = v end
      j.nivel = l[1]
      JUGADOR(j)
      if Ru.Indice.Olvidar then Ru.Indice.Olvidar() end
      FIRE_EVENT("PLAYER_LEVEL_UP", l[1])
      estoy(l[2], l[3], l[4])
      local quien = ("%s %d en %s"):format(c[1], l[1], Ru.Zona(l[2]))
      REVISA(Ru.Indice.Jugador().level == l[1], quien .. ": Rutas cree que eres nivel " .. tostring(Ru.Indice.Jugador().level))
      local t0 = os.clock()
      local o = O.Mejor()
      local ms = (os.clock() - t0) * 1000
      revisa(quien, o, l[1], c[3])
      if o then print(("PRUEBA: %s: %s (%d-%d), %s, a %d min (%.0f ms)"):format(quien, Ru.Zona(o.map), o.desde, o.hasta, O.Cifra(o.porHora), math.floor(o.segundos / 60 + 0.5), ms)) end
    end
  end
end)

PASO("todos los niveles y los dos bandos tienen dónde", function()
  for lado, f in pairs({ A = "Alianza", H = "Horda" }) do
    local faltan = {}
    for nivel = 5, 60 do
      local n = 0
      for _, e in ipairs(O.Lista()) do if O.Vale(e, nivel, lado) then n = n + 1 end end
      if n < 3 then faltan[#faltan + 1] = nivel .. " (" .. n .. ")" end
    end
    REVISA(#faltan == 0, f .. ": pocos lugares en los niveles " .. table.concat(faltan, ", "))
  end
end)

PASO("la cifra es un cálculo, no una promesa", function()
  REVISA(O.Cifra(43000) == "unas 4 de oro por hora", "dice: " .. O.Cifra(43000))
  REVISA(O.Cifra(10000) == "cerca de 1 de oro por hora", "dice: " .. O.Cifra(10000))
  REVISA(O.Cifra(1230) == "unas 10 de plata por hora", "dice: " .. O.Cifra(1230))
end)

PASO("de quién es cada tierra (para el aviso de peligro)", function()
  REVISA(AD.BandoZona(12) == "A", "el Bosque de Elwynn no sale de la Alianza: " .. tostring(AD.BandoZona(12)))
  REVISA(AD.BandoZona(14) == "H", "Durotar no sale de la Horda: " .. tostring(AD.BandoZona(14)))
  REVISA(AD.BandoZona(33) == nil, "la Vega de Tuercespina sale de " .. tostring(AD.BandoZona(33)))
end)

PASO("el botón Llévame pone la flecha", function()
  JUGADOR_TOXIC()
  FIRE_EVENT("PLAYER_LEVEL_UP", 35)
  estoy(1437, 0.10, 0.58)
  local H = AlfaRuta.Hacer
  H.Olvidar()
  H.Oro()
  local marco
  for _ = 1, 2000 do
    RUN_TIMERS(1)
    if not Ru.Tareas.Alguna() then break end
    if not marco then
      for _, f in ipairs(ALL_FRAMES()) do
        local fn = rawget(f, "_scripts") and f._scripts.OnUpdate
        if fn and (debug.getinfo(fn, "S").source or ""):find("Tareas.lua", 1, true) then marco = f break end
      end
    end
    if marco then FIRE(marco, "OnUpdate", 0.016) end
  end
  local o = H.Oro()
  if not REVISA(o and o.titulo and o.texto and o.minutos, "la página Oficios y oro no tiene qué decir") then return end
  print("PRUEBA: «Hacer oro cerca de ti: " .. o.titulo .. "» / " .. o.texto)
  REVISA(o.texto:find("Cálculo", 1, true), "la cifra no dice que es un cálculo")
  o.ir()
  RUN_TIMERS(3)
  local t = N.Viaje.DestinoActual()
  REVISA(t and t.map, "Llévame no puso la flecha")
end)
PRUEBA_FIN()
