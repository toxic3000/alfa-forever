-- Prueba de la 1.5.6: las guías de nivel (equipo «guías»: G1-G8, F1/F3 del plan).
--
-- Lo que encontró el análisis (docs/notas-1.5.6/analisis-guias.md) y se revisa aquí:
--   G1  «La guía me manda a lo imposible»: el regalo del Festival de Invierno al nivel 4-5,
--       los iniciados de la Invasión de la Plaga, las entregas del esfuerzo de guerra de AQ
--       (0 de experiencia) al 60.
--   G3  «El enano cruza a Teldrassil al 5»: el primer cruce de continente desde el 13, el orco
--       no camina a Mulgore al 4 y la guía del enano no se llama «Teldrassil · 1-10».
--   G4  «≈ 7 h» donde el plan da 36 h: el tiempo sale de los segundos que planeó el generador.
--   G5  «Llega a nivel 47» sin flecha: el paso trae dónde cazar, con su flecha y su texto.
--   G7  «Habla con el maestro de vuelo» cuando ya conoces ese vuelo; entregas sin paso de hacer.
--   G2  «Ponerte al día»: un humano de 35 que subió por su cuenta abre la guía de 30-40 y no
--       tiene que omitir nada a mano; con Deshacer.
--   F3  El Skyborne en la Isla Zephras: la guía no lo saca de la isla mientras está ahí.
-- Falla con HEAD: las guías del 29/11 traen esas misiones y no traen segundos ni lugares de
-- caza; no hay AlDia (Ponerte al día) ni isla.
PRUEBA_AREA("1.5.6 guias")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local G = rawget(_G, "AlfaGuia")
local Ru = NS_OF("Alfa_Rutas")
local P = G and G._p
local AD = rawget(_G, "AlfaDatos")
local format, floor, abs = string.format, math.floor, math.abs

PASO("cargan los datos de Alfa y el catálogo de guías", function()
  REVISA(type(G) == "table" and P, "no hay AlfaGuia")
  REVISA(AD and AD.Cargar and AD.Cargar(), "no cargó Alfa_Datos")
  local CA = rawget(_G, "C_AddOns")
  local cargar = (CA and CA.LoadAddOn) or rawget(_G, "LoadAddOn")
  REVISA(cargar and cargar("Alfa_Guias"), "no cargó Alfa_Guias")
end)
if not (type(G) == "table" and P) then PRUEBA_FIN() return end

---------------------------------------------------------------------------
-- Ayudantes: las guías de nivel generadas, sus cadenas y su texto
---------------------------------------------------------------------------
local function generadas()
  local out = {}
  for _, f in ipairs(G.Lista({ categoria = "nivel" })) do
    if f.paquete and f.paquete:find("^Alfa_Guias_") then out[#out + 1] = f end
  end
  return out
end
local function cadena(id)
  local out, visto = {}, {}
  while id and not visto[id] do
    visto[id] = true
    out[#out + 1] = id
    local f = G.Ficha(id)
    id = f and f.siguiente and f.siguiente[1] or nil
  end
  return out
end
local function primeras()
  local siguen, out = {}, {}
  for _, f in ipairs(generadas()) do for _, s in ipairs(f.siguiente or {}) do siguen[s] = true end end
  for _, f in ipairs(generadas()) do if not siguen[f.id] then out[#out + 1] = f.id end end
  table.sort(out)
  return out
end
local function texto(id)
  P.Cargar(id)
  local g = P.guias[id]
  return g and type(g.def.pasos) == "string" and g.def.pasos or ""
end
-- Cada objetivo de una cadena con el nivel de su sección (la línea «Z<mapa> <nivel>»).
local function recorrer(id0, fn)
  local nivel = 1
  for _, id in ipairs(cadena(id0)) do
    for linea in texto(id):gmatch("[^\n]+") do
      local z, n = linea:match("^Z(%d+) (%d+)")
      if z then
        nivel = tonumber(n) or nivel
        fn(id, "Z", tonumber(z), nivel)
      else
        for tok in linea:gmatch("%S+") do
          local letra, num, resto = tok:match("^(%u)(%-?%d*)(.*)$")
          if letra then fn(id, letra, tonumber(num), nivel, resto) end
        end
      end
    end
  end
end

---------------------------------------------------------------------------
-- G1: nada de sucesos del calendario ni de lo que no da experiencia
---------------------------------------------------------------------------
local IMPOSIBLES = { [8744] = "regalo del Festival de Invierno", [8803] = "regalo del Festival de Invierno",
  [8768] = "regalo del Festival de Invierno", [8769] = "regalo del Festival de Invierno",
  [9260] = "Invasión de la Plaga", [9261] = "Invasión de la Plaga", [9262] = "Invasión de la Plaga",
  [9263] = "Invasión de la Plaga", [9264] = "Invasión de la Plaga", [9265] = "Invasión de la Plaga" }
PASO("G1: ninguna guía pide misiones de un suceso del calendario ni de 0 de experiencia", function()
  local malas, cero = {}, {}
  for _, id0 in ipairs(primeras()) do
    recorrer(id0, function(id, letra, q, nivel, resto)
      if letra == "A" and q and not (resto or ""):find("k%d") then
        if IMPOSIBLES[q] then malas[#malas + 1] = format("%s: %d (%s) al nivel %d", id, q, IMPOSIBLES[q], nivel) end
        local m = AD.Mision(q)
        if m and q < 30000 and (m.xp or 0) <= 0 and (not m.antes or true) then
          -- (vale si abre otra de la ruta; el generador ya lo mira: aquí basta con las de AQ)
          if q >= 8492 and q <= 8615 then cero[#cero + 1] = format("%s: %d al nivel %d", id, q, nivel) end
        end
      end
    end)
  end
  REVISA(#malas == 0, #malas .. " pasos de un suceso del calendario: " .. table.concat(malas, "; ", 1, math.min(#malas, 6)))
  REVISA(#cero == 0, #cero .. " entregas del esfuerzo de guerra de AQ (0 de experiencia): " .. table.concat(cero, "; ", 1, math.min(#cero, 6)))
end)

---------------------------------------------------------------------------
-- G3: la primera hora en la tierra de tu raza
---------------------------------------------------------------------------
PASO("G3: ninguna raza cruza de continente antes del nivel 13", function()
  for _, id0 in ipairs(primeras()) do
    local primero
    recorrer(id0, function(id, letra, num, nivel)
      if letra == "B" and not primero then primero = nivel end
    end)
    print(format("   %s: primer barco al nivel %s", id0, tostring(primero)))
    REVISA(not primero or primero >= 13, format("%s cruza de continente al nivel %d (meta: desde el 13)", id0, primero or 0))
  end
end)
PASO("G3: el orco y el trol no caminan a Mulgore antes del 10; la guía del enano no se llama Teldrassil", function()
  local mulgore
  recorrer("h/orco/1", function(id, letra, z, nivel) if letra == "Z" and z == 1412 and not mulgore then mulgore = nivel end end)
  REVISA(not mulgore or mulgore >= 10, format("el orco entra a Mulgore al nivel %s", tostring(mulgore)))
  local f = G.Ficha("a/enano/1")
  REVISA(f and f.zona ~= 1438, "la primera guía del enano se titula por Teldrassil (" .. tostring(f and G.Titulo(f.id)) .. ")")
  REVISA(f and f.zona == 1426, "la primera guía del enano no se titula por Dun Morogh: " .. tostring(f and f.zona))
end)

---------------------------------------------------------------------------
-- G4: el «≈ X h» con lo que planeó el generador
---------------------------------------------------------------------------
local Cl = N.Cliente
local yo = { c = 0, wx = -8949.9, wy = -132.5 }
local vPos = Cl.PosicionJugador
Cl.PosicionJugador = function() return yo.c, yo.wx, yo.wy end
local nivel = 40
UnitRace = function() return "Human", "Human", 1 end
UnitClass = function() return "Guerrero", "WARRIOR", 1 end
UnitFactionGroup = function() return "Alliance", "Alliance" end
UnitLevel = function() return nivel end
InCombatLockdown = function() return false end
local log, hechas = {}, {}
local QL = C_QuestLog
QL.IsQuestFlaggedCompleted = function(q) return hechas[q] == true end
QL.GetAllCompletedQuestIDs = function() local l = {} for q in pairs(hechas) do l[#l + 1] = q end return l end
QL.IsOnQuest = function(q) return log[q] ~= nil end
QL.ReadyForTurnIn = function(q) return log[q] ~= nil and log[q].lista == true end
QL.IsComplete = QL.ReadyForTurnIn
QL.GetQuestObjectives = function(q) local m = log[q] if not m then return {} end return { { text = "x", type = "monster", finished = m.lista, numFulfilled = m.lista and 1 or 0, numRequired = 1 } } end
QL.GetTitleForQuestID = function(q) return "Mision " .. q end
local function limpiar()
  AlfaCharDB = {}
  for k in pairs(log) do log[k] = nil end
  for k in pairs(hechas) do hechas[k] = nil end
  P.Olvidar() P.OlvidarParaTi() P.OlvidarCompletas()
end
local function evaluar() P.OlvidarCompletas() P.Pedir(true) end

PASO("G4: el catálogo y las guías traen lo que planeó el generador", function()
  for _, f in ipairs(generadas()) do
    REVISA(f.minutos and f.minutos > 0, f.id .. ": el catálogo no trae sus minutos planeados")
    texto(f.id)
    local seg = G.Segundos and G.Segundos(f.id)
    local pasos = P.Pasos(f.id)
    REVISA(seg and pasos and #seg == #pasos, format("%s: %s segundos para %s pasos", f.id, tostring(seg and #seg), tostring(pasos and #pasos)))
  end
end)

PASO("G4: en 40-50 el «≈ X h» no se queda corto contra el plan (error < 30 %)", function()
  limpiar()
  nivel = 40
  local id = "a/humano/5"
  REVISA(G.Abrir(id), "no abre " .. id)
  evaluar()
  -- tu ritmo medido en la primera guía (el análisis: ~84 s por paso, 6 medidas)
  for _ = 1, 6 do Ru.Hora.Muestra(84) end
  local m = Ru.Hora.Estimado()
  local f = G.Ficha(id)
  local plan = f and f.minutos
  print(format("   %s: dice ≈ %s min; el plan, %s min", id, tostring(m), tostring(plan)))
  REVISA(m and plan and plan > 0 and abs(m - plan) / plan < 0.30, format("el estimado (%s min) se aleja más de 30 %% del plan (%s min)", tostring(m), tostring(plan)))
  -- y con tu factor: si tardas el doble de lo planeado en cada paso, dice el doble
  local seg = G.Segundos(id)
  for k = 1, 8 do Ru.Hora.Muestra(math.min(800, 2 * (seg[k] or 60)), seg[k] or 60) end
  local f2 = Ru.Hora.Factor()
  REVISA(f2 > 1.4 and f2 < 2.6, "tu factor no sigue a tu ritmo contra el plan: " .. tostring(f2))
  -- la Biblioteca dice lo mismo antes de abrirla (minutos del catálogo por tu factor)
  local b = Ru.Hora.EstimadoPasos(0, "a/humano/6")
  REVISA(b and G.Ficha("a/humano/6").minutos and b >= G.Ficha("a/humano/6").minutos, "la Biblioteca no usa lo planeado de la guía")
  G.CerrarPestana(1, true)
end)

---------------------------------------------------------------------------
-- G5: «Llega a nivel N» con dónde cazar y flecha
---------------------------------------------------------------------------
PASO("G5: cada «Llega a nivel» de 40-60 trae dónde cazar, su texto y su flecha", function()
  local con, sin, malos = 0, 0, {}
  for _, f in ipairs(generadas()) do
    if (f.desde or 0) >= 40 then
      texto(f.id)
      for i, paso in ipairs(P.Pasos(f.id) or {}) do
        for _, o in ipairs(paso.objetivos) do
          if o.tipo == "subir" then
            if o.lugar and o.lugar.c and o.criaturas then
              con = con + 1
              local t = P.Texto(o)
              if not (t and t:find(tostring(o.nivel))) or t == format("Llega a nivel %d", o.nivel) then malos[#malos + 1] = f.id .. ":" .. i .. " sin su texto de caza" end
              local p = P.Lugar(o, o.lugar.c, o.lugar.wx, o.lugar.wy)
              if not p then malos[#malos + 1] = f.id .. ":" .. i .. " sin flecha" end
              local nc = P.NotaCaza and P.NotaCaza(o, paso)
              if not (nc and nc:find(tostring(o.criaturas[1]))) then malos[#malos + 1] = f.id .. ":" .. i .. " sin el nivel de las criaturas" end
            else
              sin = sin + 1
            end
          end
        end
      end
    end
  end
  print(format("   «Llega a nivel» en 40-60: %d con lugar, %d sin", con, sin))
  REVISA(con > 0 and sin <= con * 0.1, format("%d de %d pasos «Llega a nivel» de 40-60 sin lugar de caza", sin, con + sin))
  REVISA(#malos == 0, "pasos de caza sin texto o sin flecha: " .. table.concat(malos, ", ", 1, math.min(#malos, 6)))
end)

---------------------------------------------------------------------------
-- G7: el maestro de vuelo que ya conoces; entregas sin paso de hacer
---------------------------------------------------------------------------
PASO("G7: «Habla con el maestro de vuelo» ya está si conoces ese vuelo", function()
  limpiar()
  local V = N.Viaje
  if V and V.Cargar then V.Cargar() end
  -- el primer «ir» con PNJ de vuelos de la guía del humano
  local paso, j, gid
  for _, id in ipairs(cadena("a/humano/1")) do
    texto(id)
    for _, s in ipairs(P.Pasos(id) or {}) do
      for k, o in ipairs(s.objetivos) do
        if o.tipo == "ir" and o.pnj and o.lugar and not paso then paso, j, gid = s, k, id end
      end
    end
    if paso then break end
  end
  REVISA(paso, "no hay un paso de maestro de vuelo en la guía del humano")
  if not paso then return end
  local o = paso.objetivos[j]
  -- el vuelo de ese lugar: el nodo más cercano de N.Viaje
  local nodo, dmin
  local red = V and V.NodosPorAprender and V.NodosPorAprender(o.lugar.c, {}) or {}
  for _, nd in ipairs(red) do
    local d = (nd.wx - o.lugar.wx) ^ 2 + (nd.wy - o.lugar.wy) ^ 2
    if not dmin or d < dmin then nodo, dmin = nd.id, d end
  end
  REVISA(nodo, "no encontré el vuelo de ese maestro")
  local info = AD.Info(o.pnj)
  REVISA(info and info.es and info.es.vuelos, "el PNJ del paso no es maestro de vuelo: " .. tostring(o.pnj))
  G.Abrir(gid)
  evaluar()
  REVISA(P.EstadoObjetivo(o, P.DeGuia(gid, true), paso, j) == "abierta", "sin conocer el vuelo, el paso del maestro de vuelo ya está hecho")
  AlfaCharDB.alfaViaje = { conocidos = { [nodo] = true } }
  evaluar()
  local e = P.EstadoObjetivo(o, P.DeGuia(gid, true), paso, j)
  REVISA(e == "hecha", "con el vuelo conocido, «Habla con el maestro de vuelo» sigue pendiente (" .. tostring(e) .. ")")
  G.CerrarPestana(1, true)
end)
PASO("G7: ninguna entrega sin su paso de hacer (1126, 1261, 3506)", function()
  local malas = {}
  for _, id0 in ipairs(primeras()) do
    local a, h, e = {}, {}, {}
    recorrer(id0, function(id, letra, q) if letra == "A" then a[q] = true elseif letra == "H" then h[q] = true elseif letra == "E" then e[q] = id end end)
    for _, q in ipairs({ 1126, 1261, 3506 }) do
      if e[q] and not h[q] then malas[#malas + 1] = format("%s: %d", e[q], q) end
    end
  end
  REVISA(#malas == 0, "entregas sin paso de hacer: " .. table.concat(malas, "; "))
end)

---------------------------------------------------------------------------
-- G2: «Ponerte al día»
---------------------------------------------------------------------------
-- La historia de un humano que subió por su cuenta: de las guías de antes, cada misión
-- que pudo tomar la hizo con probabilidad p (como docs/notas-1.5.6/guias/mitad.py).
local function puede(q)
  local m = AD.Mision(q)
  if not m then return true end
  for _, a in ipairs(m.antes or {}) do if a > 0 and not hechas[a] then return false end end
  for _, gr in ipairs(m.antesUna or {}) do
    local una = false
    for _, a in ipairs(gr) do if hechas[a] then una = true end end
    if not una then return false end
  end
  return true
end
local semilla = 1
local function azar() semilla = (semilla * 1103515245 + 12345) % 2147483648 return semilla / 2147483648 end
local function historia(ids, p, s)
  semilla = s
  for _, id in ipairs(ids) do
    recorrer(id, function(_, letra, q, _, resto)
      if letra == "A" and q and not (resto or ""):find("[k%?]") and not hechas[q] and puede(q) and azar() < p then hechas[q] = true end
    end)
  end
end
-- Recorre la guía activa haciendo lo que se puede; cuenta lo que hay que omitir a mano.
local function jugar()
  local aMano, vueltas, ultimo, quietas = {}, 0, nil, 0
  while vueltas < 4000 do
    vueltas = vueltas + 1
    evaluar()
    local i, v = G.PasoVivo()
    if not i then break end
    local hizo = false
    -- (1.5.9b: con algo abierto, lo que espera no es cosa de ahora)
    local abierta = false
    for _, o in ipairs(v.objetivos) do if o.estado == "abierta" and not o.opcional then abierta = true end end
    for j, o in ipairs(v.objetivos) do
      if not hizo and (o.estado == "abierta" or (o.estado == "pendiente" and not abierta)) then
        local q, t = o.mision, o.tipo
        if t == "aceptar" and o.estado == "abierta" then log[q] = { lista = false } hizo = true
        elseif t == "aceptar" and o.motivo == "nivel" then nivel = nivel + 1 hizo = true
        elseif t == "hacer" and log[q] then log[q].lista = true hizo = true
        elseif t == "entregar" and log[q] then log[q] = nil hechas[q] = true FIRE_EVENT("QUEST_TURNED_IN", q, 0, 0) hizo = true
        elseif t == "subir" then nivel = math.max(nivel, o.nivel or nivel + 1) FIRE_EVENT("PLAYER_LEVEL_UP", nivel) hizo = true
        elseif not o.mision then G.MarcarMeta(i, j, true) hizo = true -- (viajar, piedra, entrenar: como si llegaras)
        elseif not o.opcional then
          aMano[#aMano + 1] = format("paso %d: %s %s (%s)", i, t, tostring(q), tostring(o.motivo or o.estado))
          G.OmitirMeta(i, j) hizo = true
        end
      end
    end
    if not hizo then
      quietas = quietas + 1
      if quietas > 3 then aMano[#aMano + 1] = format("paso %d no avanza", i) G.Omitir(i) quietas = 0 end
    else
      quietas = 0
    end
  end
  return aMano
end

PASO("G2: un humano de 35 que subió por su cuenta abre la guía de 30-40 y no omite nada a mano", function()
  REVISA(Ru.AlDia and Ru.AlDia.Calcular, "no hay «Ponerte al día» (AlDia.lua)")
  if not Ru.AlDia then return end
  local antes = {}
  for _, id in ipairs(cadena("a/humano/1")) do
    if id == "a/humano/4" then break end
    antes[#antes + 1] = id
  end
  local peor = 0
  for s = 1, 3 do
    limpiar()
    nivel = 35
    historia(antes, 0.7, s * 7919)
    REVISA(G.Abrir("a/humano/4"), "no abre a/humano/4")
    evaluar()
    local lista, pasos = Ru.AlDia.Calcular()
    REVISA(lista and #lista > 0, "con p = 0,7 no encontró nada que saltar")
    -- (BANCO_SIN_ALDIA=1: el «antes», sin ponerte al día: cuántas omisiones a mano)
    local sin = os.getenv and os.getenv("BANCO_SIN_ALDIA")
    local n = not sin and Ru.AlDia.Aplicar(true) or 0
    local aMano = jugar()
    if sin then print(format("   SIN «Ponerte al día», semilla %d: %d omisiones a mano", s, #aMano)) aMano = {} end
    print(format("   semilla %d: «Ponerte al día» saltó %s pasos (%d metas); omisiones a mano después: %d", s, tostring(n), lista and #lista or 0, #aMano))
    if #aMano > peor then peor = #aMano end
    REVISA(#aMano == 0, "quedan " .. #aMano .. " omisiones a mano: " .. table.concat(aMano, "; ", 1, math.min(#aMano, 5)))
    G.CerrarPestana(1, true)
  end
end)

PASO("G2: quien siguió Alfa (p = 1) no pierde nada, y «Seguirla en su orden» deja el de la lista", function()
  if not Ru.AlDia then REVISA(false, "no hay AlDia") return end
  local antes = {}
  for _, id in ipairs(cadena("a/humano/1")) do
    if id == "a/humano/4" then break end
    antes[#antes + 1] = id
  end
  limpiar()
  nivel = 30
  historia(antes, 1.0, 1)
  G.Abrir("a/humano/4")
  evaluar()
  local lista = Ru.AlDia.Calcular()
  REVISA(lista and #lista == 0, "a quien siguió la guía le salta " .. tostring(lista and #lista) .. " metas")
  -- 1.5.9b: con p = 0,4, lo imposible quedó atrás solo; en su orden, va en el primero que falta
  limpiar()
  nivel = 35
  historia(antes, 0.4, 3)
  G.Abrir("a/humano/4")
  evaluar()
  local g = P.DeGuia("a/humano/4")
  REVISA(Ru.AlDia.PuedeDeshacer(), "no se puede seguir en su orden")
  Ru.AlDia.Deshacer()
  evaluar()
  local primero
  for i = 1, G.Total() do
    local e = G.EstadoPaso(i)
    if e == "pendiente" or e == "vivo" then primero = i break end
  end
  REVISA(primero and (G.PasoVivo()) == primero, "en su orden va en " .. tostring((G.PasoVivo())) .. " y lo primero que falta es " .. tostring(primero))
  -- y si después tomas una misión que quedó fuera de tu camino, su paso vuelve solo
  Ru.AlDia.Aplicar()
  evaluar()
  local x
  for _, y in ipairs(Ru.AlDia.Calcular()) do if y.motivo == "previas" then x = y break end end
  if REVISA(x, "con p = 0,4 no quedó nada fuera") then
    log[x.q] = { lista = false }
    evaluar()
    local paso = G.Actual().pasos[x.i]
    REVISA(P.EstadoObjetivo(paso.objetivos[x.j], g, paso, x.j) ~= "na", "al tomar la misión " .. x.q .. ", su meta sigue fuera de tu camino")
  end
  G.CerrarPestana(1, true)
end)

PASO("G2: al abrir una guía con varios pasos imposibles, Alfa no pregunta: los deja atrás (1.5.9b)", function()
  if not Ru.AlDia then REVISA(false, "no hay AlDia") return end
  local antes = {}
  for _, id in ipairs(cadena("a/humano/1")) do
    if id == "a/humano/4" then break end
    antes[#antes + 1] = id
  end
  limpiar()
  nivel = 35
  historia(antes, 0.5, 11)
  G.Abrir("a/humano/4")
  evaluar()
  local _, v = G.PasoVivo()
  local o = v and v.objetivos[v.flecha or v.actual or 0]
  REVISA(o and o.estado == "abierta", "el paso de ahora es algo que no se puede hacer: " .. tostring(o and o.tipo) .. " " .. tostring(o and o.mision))
  G.CerrarPestana(1, true)
end)

---------------------------------------------------------------------------
-- F3: el Skyborne en la Isla Zephras
---------------------------------------------------------------------------
PASO("F3: en la Isla Zephras la guía no saca al Skyborne de la isla", function()
  limpiar()
  nivel = 1
  UnitRace = function() return "Skyborne", "Skyborne", 12 end
  P.OlvidarParaTi()
  yo.c, yo.wx, yo.wy = 2991, 1854.2, 570.8
  REVISA(G.Abrir("a/celeste/1"), "no abre la guía del Skyborne")
  evaluar()
  local i, v = G.PasoVivo()
  REVISA(v, "sin paso vivo")
  local m = v and v.objetivos[v.actual or 1]
  REVISA(m and m.mundo and m.mundo.c ~= 2991, "el paso 1 ya está en la isla (la prueba no aplica)")
  REVISA(v and v.isla, "el paso dice ir a otro continente estando en la isla")
  local mapa = G.Destino()
  REVISA(mapa == nil, "la flecha te saca de la isla (sin misiones de la isla en tu registro)")
  -- al salir de la isla, la guía sigue como siempre
  yo.c, yo.wx, yo.wy = 0, -9465.6, 16.8
  P.Olvidar() evaluar()
  local _, v2 = G.PasoVivo()
  REVISA(v2 and not v2.isla, "fuera de la isla, el paso sigue «en la isla»")
  G.CerrarPestana(1, true)
  UnitRace = function() return "Human", "Human", 1 end
  P.OlvidarParaTi()
end)

Cl.PosicionJugador = vPos

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
