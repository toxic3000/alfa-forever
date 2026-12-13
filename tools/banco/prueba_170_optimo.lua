-- banco: BANCO_FIEL=1
-- 1.7.0 (R1 y R2): el orden que menos tarda (Optimo.lua) y los caminos medidos por el mapa a pie.
--   * en casos chicos, igual que probar todas las combinaciones (tomar antes de hacer, hacer antes de entregar)
--   * lo que cabe en tu diario, dependencias que se muerden la cola, muchas paradas
--   * el caso de Toxic (Arathi): lo que pide en varios lados son varias paradas; cada una con sus segundos;
--     y los tramos a pie, medidos por el camino y no en linea recta, tal como corre en el juego (en el fondo)
--   * ninguna ruta de Alfa ordena por su cuenta: todas pasan por el mismo buscador
PRUEBA_AREA("1.7.0 la ruta mas corta")
dofile("tools/banco/ruta170.lua")
local N = R170.Entrar()
local T, Ru = R170, R170.Ru
local Op, H, Cr, G = Ru.Optimo, AlfaRuta.Hacer, Ru.Cerrar, Ru.Guia
local seed = 11
local function azar(n) seed = (seed * 16807) % 2147483647 return seed % n + 1 end
local function nada() end

-- Un caso al azar: misiones con su tomar, hacer y entregar en puntos sueltos; unas ya tomadas, otras ya hechas.
local function caso(nMisiones, cupoDe)
  local paradas = {}
  local function punto() return { x = azar(1000), y = azar(1000) } end
  local anterior
  for q = 1, nMisiones do
    local deps, a = {}, nil
    if azar(3) > 1 then
      local p = punto()
      paradas[#paradas + 1] = { tipo = "A", q = q, inP = p, outP = p, deps = (anterior and azar(4) == 1) and { anterior } or {}, ocupa = 1 }
      a = #paradas
      deps = { a }
    end
    if azar(3) > 1 then
      for _ = 1, azar(2) do
        local p = punto()
        paradas[#paradas + 1] = { tipo = "O", q = q, inP = p, outP = p, deps = a and { a } or {} }
        deps[#deps + 1] = #paradas
      end
    end
    local p = punto()
    paradas[#paradas + 1] = { tipo = "T", q = q, inP = p, outP = p, deps = deps, ocupa = -1 }
    anterior = #paradas
  end
  return paradas, punto()
end
local function costo(a, b) return ((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) ^ 0.5 end
-- Todas las combinaciones que se pueden (con corte por lo mejor que ya hay).
local function aFuerza(paradas, desde, cupo)
  local n, mejor, hechas = #paradas, math.huge, {}
  local function ir(aqui, van, t, libres)
    if t >= mejor then return end
    if van == n then mejor = t return end
    for i = 1, n do
      if not hechas[i] then
        local s, si = paradas[i], true
        for _, d in ipairs(s.deps) do if not hechas[d] then si = false break end end
        if si and cupo and (s.ocupa or 0) > libres then si = false end
        if si then
          hechas[i] = true
          ir(s.outP, van + 1, t + costo(aqui, s.inP), libres - (s.ocupa or 0))
          hechas[i] = nil
        end
      end
    end
  end
  ir(desde, 0, 0, cupo or 0)
  return mejor
end

PASO("en casos chicos es el mejor de todos los ordenes", function()
  local peor, n = 0, 0
  for k = 1, 60 do
    local ps, desde = caso(2 + k % 2)
    if #ps >= 3 and #ps <= 8 then
      local orden, seg = Op.Ordenar(ps, desde, costo)
      local mejor = aFuerza(ps, desde)
      n = n + 1
      REVISA(#orden == #ps and Op.Cumple(orden, ps), "caso " .. k .. ": orden imposible")
      REVISA(math.abs(Op.Segundos(orden, ps, desde, costo) - seg) < 0.5, "caso " .. k .. ": dice " .. seg .. " y son " .. Op.Segundos(orden, ps, desde, costo))
      peor = math.max(peor, seg / mejor - 1)
      REVISA(seg <= mejor * 1.001, ("caso %d: %.0f contra %.0f"):format(k, seg, mejor))
    end
  end
  print(("PRUEBA: %d casos chicos, el peor +%.2f%%"):format(n, peor * 100))
  REVISA(n >= 30, "pocos casos: " .. n)
end)

PASO("no toma mas misiones de las que caben en tu diario", function()
  local peor, n = 0, 0
  for k = 1, 40 do
    local ps, desde = caso(3)
    local toma = 0
    for _, s in ipairs(ps) do if s.ocupa == 1 then toma = toma + 1 end end
    if toma >= 2 and #ps <= 8 then
      n = n + 1
      local orden, seg = Op.Ordenar(ps, desde, costo, { cupo = 1 })
      local mejor = aFuerza(ps, desde, 1)
      if mejor < math.huge then
        local libres = 1
        for _, i in ipairs(orden) do
          libres = libres - (ps[i].ocupa or 0)
          REVISA(libres >= 0, "caso " .. k .. ": toma una que no cabe")
        end
        REVISA(Op.Cumple(orden, ps), "caso " .. k .. ": orden imposible con el diario justo")
        peor = math.max(peor, seg / mejor - 1)
      end
    end
  end
  print(("PRUEBA: %d casos con el diario justo, el peor +%.2f%%"):format(n, peor * 100))
  REVISA(n >= 10, "pocos casos: " .. n)
  REVISA(peor <= 0.02, ("con el diario justo queda a %.1f%% de la mejor"):format(peor * 100))
end)

PASO("datos malos y rutas enormes: siempre sale una ruta entera", function()
  -- dos que se piden una a la otra
  local a, b, c = { x = 1, y = 1 }, { x = 5, y = 5 }, { x = 9, y = 1 }
  local l = { { tipo = "T", inP = a, outP = a, deps = { 2 } }, { tipo = "T", inP = b, outP = b, deps = { 1 } }, { tipo = "T", inP = c, outP = c, deps = { 3, 9 } } }
  local o = Op.Ordenar(l, { x = 0, y = 0 }, costo)
  REVISA(#o == 3, "un circulo de dependencias deja fuera paradas: " .. #o)
  REVISA(#Op.Ordenar({}, a, costo) == 0, "sin paradas")
  -- sin saber donde estas (dentro de una mazmorra) ni medida de un camino
  o = Op.Ordenar(l, nil, function() return nil end)
  REVISA(#o == 3, "sin lugar ni medidas no arma nada")
  for _, n in ipairs({ 45, 60, 110 }) do
    local ps, desde = {}, { x = 500, y = 500 }
    while #ps < n do
      local x = caso(3)
      local de = #ps
      for _, s in ipairs(x) do
        local d = {}
        for i, v in ipairs(s.deps) do d[i] = v + de end
        s.deps = d
        ps[#ps + 1] = s
      end
    end
    local t0 = os.clock()
    local orden = Op.Ordenar(ps, desde, costo)
    local ms = (os.clock() - t0) * 1000
    print(("PRUEBA: %d paradas en %.0f ms"):format(#ps, ms))
    REVISA(#orden == #ps and Op.Cumple(orden, ps), n .. " paradas: orden imposible")
  end
end)

PASO("sumar una sin mover lo que ya iba", function()
  for k = 1, 20 do
    local ps, desde = caso(4)
    local orden = Op.Ordenar(ps, desde, costo)
    -- se le quita una mision entera (que ninguna otra pida) y se vuelve a meter
    local q
    for _, i in ipairs(orden) do
      local pide = false
      for _, s in ipairs(ps) do for _, d in ipairs(s.deps) do if s.q ~= ps[i].q and ps[d].q == ps[i].q then pide = true end end end
      if not pide then q = ps[i].q break end
    end
    local sin, van = {}, {}
    for _, i in ipairs(orden) do if ps[i].q ~= q then sin[#sin + 1] = i van[#van + 1] = i end end
    Op.Meter(sin, ps, desde, costo)
    REVISA(#sin == #ps and Op.Cumple(sin, ps), "caso " .. k .. ": al meterla quedo un orden imposible")
    local otra = {}
    for _, i in ipairs(sin) do if ps[i].q ~= q then otra[#otra + 1] = i end end
    REVISA(table.concat(otra, ",") == table.concat(van, ","), "caso " .. k .. ": movio lo que ya iba")
  end
end)

-- Lo que el medidor pregunto y ya estaba medido por el mapa a pie (o no hay camino).
local sabidos = {}
do
  local V = N.Viaje
  local f = V.CostoCaminar
  V.CostoCaminar = function(c, x1, y1, x2, y2, ...)
    local yd, como, sin = f(c, x1, y1, x2, y2, ...)
    if como == true or como == "sinCamino" or sin then sabidos[#sabidos + 1] = { c, x1, y1, x2, y2 } end
    return yd, como, sin
  end
end
local function junto(x1, y1, x2, y2) return (x1 - x2) ^ 2 + (y1 - y2) ^ 2 <= 40 ^ 2 end -- (el mismo lugar, para el medidor)
local function medido(c, x1, y1, x2, y2)
  for _, s in ipairs(sabidos) do
    if s[1] == c and (junto(s[2], s[3], x1, y1) and junto(s[4], s[5], x2, y2) or junto(s[2], s[3], x2, y2) and junto(s[4], s[5], x1, y1)) then return true end
  end
  return false
end

local def
PASO("el caso de Toxic: cada lado es una parada, y lo hecho no sale", function()
  T.metas[651] = { { "Piedra ardiente", 1, 1 }, { "Piedra de Thoradin", 0, 1 }, { "Piedra de las mareas", 0, 1 } }
  T.Diario()
  local res
  Ru.Tareas.Lanzar("prueba", function(ceder) return H.Armar({ cerca = true, entregar = true }, ceder) end, function(r) res = r end)
  local seg = T.Cuadros(function() return res ~= nil end, 40, 30) -- (a 30 cuadros por segundo, recien llegado)
  if not REVISA(res and res.pasos, "no armo la ruta") then return end
  print(("PRUEBA: armada en el fondo en %.1f s de juego: %s"):format(seg, res.titulo))
  -- (1.7.4: con la PC ocupada por otro programa fallaba igual con la 1.7.3: el medidor gasta 3 ms reales por cuadro
  -- y espera 8 s de juego. Con los segundos en el mensaje, prueba.py la cuenta como de tiempo y la repite sola.)
  REVISA(res.sinMedir == nil, ("la ruta salio sin acabar de medir los caminos (armada en %.1f s de juego; el medidor espera 8 s)"):format(seg))
  -- y ya jugando, se arma enseguida
  local otra
  Ru.Tareas.Lanzar("prueba", function(ceder) return H.Armar({ cerca = true, entregar = true }, ceder) end, function(r) otra = r end)
  seg = T.Cuadros(function() return otra ~= nil end, 40, 30)
  print(("PRUEBA: la segunda vez, en %.1f s"):format(seg))
  REVISA(otra and seg <= 2, "con los caminos ya medidos tarda " .. seg .. " s")
  local de, hechas = {}, {}
  for i, s in ipairs(res.pasos) do
    for _, g in ipairs(s.goals or {}) do
      if g.oi and g.quest then
        de[g.quest] = de[g.quest] or {}
        de[g.quest][i] = true
        if g.quest == 651 and g.oi == 1 then REVISA(false, "manda por la piedra que ya llevas") end
      end
      if g.t == "turnin" then hechas[g.quest] = i end
      REVISA(not (g.quest and hechas[g.quest] and hechas[g.quest] < i), "algo de " .. tostring(g.quest) .. " despues de entregarla")
    end
    REVISA(type(s.seg) == "number" and s.seg >= 0 and type(s.hace) == "number" and s.hace <= s.seg + 0.5, "la parada " .. i .. " no dice cuanto tarda: " .. tostring(s.seg) .. "/" .. tostring(s.hace))
  end
  local n = 0
  for _ in pairs(de[651] or {}) do n = n + 1 end
  REVISA(n == 2, "las dos piedras que faltan son " .. n .. " paradas")
  def = Ru.Guias.Convertir(Ru.Guias.Def("mis-rutas/hacer", "x", res.pasos, {}))
  REVISA(type(def.segundos) == "string" and select(2, def.segundos:gsub(",", "")) == #def.pasos - 1, "los segundos no van uno por paso: " .. tostring(def.segundos))
  T.res = res
end)

PASO("los tramos a pie van medidos por el camino", function()
  if not T.res then return end
  local Cl = N.Cliente
  local aPie, medidos = 0, 0
  local antes = Ru.Aqui()
  for _, s in ipairs(T.res.pasos) do
    local g = (s.goals or s.objetivos)[1]
    for _, x in ipairs(s.goals or {}) do if x.map then g = x break end end
    if g.map then
      local c0, x0, y0 = Cl.MapaAMundo(antes.map, antes.x, antes.y, antes.f)
      local c1, x1, y1 = Cl.MapaAMundo(g.map, g.x, g.y, g.f)
      local recta = c0 == c1 and ((x1 - x0) ^ 2 + (y1 - y0) ^ 2) ^ 0.5 or 1e9
      if recta > 35 and recta <= 4000 then
        aPie = aPie + 1
        if medido(c0, x0, y0, x1, y1) then medidos = medidos + 1
        else print(("PRUEBA:   sin medir: %.1f,%.1f > %.1f,%.1f (%.0f yd)"):format(antes.x, antes.y, g.x, g.y, recta)) end
      end
      antes = g
    end
  end
  print(("PRUEBA: %d tramos a pie, %d medidos por el camino"):format(aPie, medidos))
  REVISA(aPie >= 8, "la ruta del caso trae pocos tramos: " .. aPie)
  REVISA(medidos >= aPie * 0.95, "solo " .. medidos .. " de " .. aPie .. " tramos van medidos por el camino")
end)

PASO("todas las rutas pasan por el mismo buscador", function()
  local veces = 0
  local f = Op.Ordenar
  Op.Ordenar = function(...) veces = veces + 1 return f(...) end
  local function cuenta(que, fn)
    veces = 0
    fn()
    print("PRUEBA: " .. que .. ": " .. veces)
    REVISA(veces > 0, que .. " ordena por su cuenta")
  end
  N.Viaje._p.sincrono = true
  cuenta("Tu ruta", function() H.Armar({ cerca = true }, nada) end)
  cuenta("entregar lo listo", function() T.Terminar(691) T.Terminar(642) Ru.Vuelta.Ordenar(Ru.Aqui(), Ru.Vuelta.Paradas(Ru.Vuelta.Listas())) end)
  cuenta("terminar mis misiones", function()
    local listo
    Cr.Armar({ filtro = "todas" }, function(d) listo = d or true end)
    T.Correr(function() return listo end, 4000)
    REVISA(type(listo) == "table", "no armo la ruta de terminar")
  end)
  cuenta("una cadena o un plan", function() Ru.Plan.PasosMisiones({ 681, 663 }, Ru.Aqui(), nada, {}) end)
  if Ru.Circuito and Ru.Circuito.Armar then
    cuenta("el circuito de la zona", function()
      local listo
      local ok = pcall(Ru.Circuito.Armar, function(d) listo = d or true end)
      T.Correr(function() return listo end, 4000)
      if not ok then veces = 1 end
    end)
  end
  Op.Ordenar = f
end)
PRUEBA_FIN("1.7.0 la ruta mas corta")
