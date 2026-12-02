-- banco: BANCO_FIEL=1
-- Prueba de la 1.5.5 (equipo F2): el motor de guías, la flecha de la guía y el rastreador.
--
-- La captura de Toxic (Alianza, nivel 35, Cocina 225, guía «Cocina 1-300», Casco Antiguo de
-- Ventormenta): el rastreador decía «Junta 41 de Serviola · 584 yd al sureste · 1 min 23 s»
-- y la flecha iba al agua, a un vendedor de Elwynn (2494 yd por el camino) con uno a 50 yd.
-- Lo que se revisa (falla con el código de la 1.5.4):
--   * la flecha y el rastreador dicen la misma meta y la misma distancia (la de la flecha,
--     por el camino, no la recta) — PL11 / NAV4 / NAV5;
--   * el agua va al vendedor de al lado, con la etiqueta y el lugar del mismo PNJ — NAV7/9/10;
--   * las metas de juntar tienen lugar (botín, objetos del mundo, vendedores) — PL2;
--   * cocinar 1 Serviola no reabre el paso de materiales; un paso que solo tiene una nota se
--     cierra (guía de oficio) o se marca con su casilla — PL1;
--   * el banco cuenta para los materiales — PL12;
--   * una receta aprendida no reabre su paso (comprarla ni aprenderla) — PL7;
--   * Minería 150/150 sin Experto: el paso del rango sigue abierto — PL5;
--   * la meta del rango no dice «Sube Minería a 3» — PL15;
--   * al moverte, el lugar más cercano se vuelve a elegir sin esperar un evento — NAV12;
--   * «Guíame» hacia un objeto usa todas sus fuentes (y comprar va al vendedor) — PL2.
-- Las guías de la captura se arman aquí con la forma que les da Oficios (Guias.Convertir):
-- así la prueba no depende de qué receta elige el optimizador en esta versión.
PRUEBA_AREA("1.5.5 motor de guías")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local AD = AlfaDatos
local Ru = NS_OF("Alfa_Rutas")
local Of = Ru.OficiosGuia
local G, P = Ru.Guia, Ru.GuiaP
local Rs = Ru.Rastreador
local Cl = N.Cliente
local V = N.Viaje

UnitFactionGroup = function() return "Alliance", "Alianza" end
UnitRace = function() return "Humano", "Human", 1 end
UnitLevel = function() return 35 end
UnitEffectiveLevel = UnitLevel

local HAB = { [185] = { 225, 300 }, [356] = { 150, 225 } }
C_SkillInfo = C_SkillInfo or {}
C_SkillInfo.GetSkillLineInfoByID = function(id)
  local h = HAB[id]
  if not h then return nil end
  return { rank = h[1], maxRank = h[2], isHeader = false, name = "L" .. id }
end
-- Lo que tienes: bolsas y banco a mano (como analisis_planes_avance.lua).
local BOLSAS, BANCO = {}, {}
C_Item = C_Item or {}
C_Item.GetItemCount = function(id, conBanco)
  local n = BOLSAS[id] or 0
  if conBanco then n = n + (BANCO[id] or 0) end
  return n
end
GetItemCount = C_Item.GetItemCount
local AB = rawget(_G, "AlfaBolsas")
if AB then AB.Cuantos = function(id) local b, k = BOLSAS[id] or 0, BANCO[id] or 0 return b + k, b, k, b + k end end
-- Las recetas que sabes.
local SABE = {}
C_SpellBook = C_SpellBook or {}
C_SpellBook.IsSpellKnown = function(id) return SABE[id] == true end
IsPlayerSpell = function(id) return SABE[id] == true end
GetUnitSpeed = function() return 0, 7, 7, 4.72 end -- parado, a pie

local CASCO = { 1453, 0.75, 0.58 } -- Casco Antiguo de Ventormenta
FIEL_POSICION_MAPA(CASCO[1], CASCO[2], CASCO[3])

local function cerrarTodo()
  local G0 = rawget(_G, "AlfaGuia")
  while G0 and G0.Pestanas and #G0.Pestanas() > 0 do G0.CerrarPestana(1, true) end
  RUN_TIMERS(3)
end
local function evaluar()
  P.Pedir(true)
  RUN_TIMERS(2)
  P.Pedir(true)
end
local function yo() return Cl.PosicionJugador() end
local function distA(p)
  local c, x, y = yo()
  if not (p and c and p.c == c) then return nil end
  return math.sqrt((p.wx - x) ^ 2 + (p.wy - y) ^ 2)
end
local function metaDe(v, pred)
  for j, m in ipairs(v and v.objetivos or {}) do if pred(m) then return m, j end end
  return nil
end
local function textos(v)
  local t = {}
  for j, m in ipairs(v and v.objetivos or {}) do t[#t + 1] = j .. ":" .. tostring(m.texto) .. "[" .. tostring(m.estado) .. (m.mapa and "@" or "") .. "]" end
  return table.concat(t, " | ")
end
-- El vendedor de agua (159) de tu lado más cercano en recta, de todas las listas de los datos.
local function aguaMasCercana()
  local c, x, y = yo()
  local vistos, mejor, dm = {}, nil, nil
  local function mirar(l)
    for _, npc in ipairs(l or {}) do
      if not vistos[npc] then
        vistos[npc] = true
        local i = AD.Info(npc)
        if not (i and i.lado == "H") then
          for _, p in ipairs(AD.Mundo(npc) or {}) do
            if p.c == c then
              local d = math.sqrt((p.wx - x) ^ 2 + (p.wy - y) ^ 2)
              if not dm or d < dm then mejor, dm = npc, d end
            end
          end
        end
      end
    end
  end
  local f, fd = AD.Fuentes(159), AD.FuentesDe(159)
  mirar(f and f.vende) mirar(fd and fd.vende)
  return mejor, dm
end
-- Los candidatos de una meta de comprar, como los arma Oficios (Of.Candidatos): los
-- vendedores del catálogo (AlfaDatos.FuentesDe) con hasta 3 lugares de cada uno.
local function candidatosAgua()
  local out = {}
  for _, npc in ipairs(AD.FuentesDe(159).vende) do
    local i = AD.Info(npc)
    if not (i and i.lado == "H") then
      local l = AD.Lugares(npc) or {}
      for k = 1, math.min(3, #l) do out[#out + 1] = { npc = npc, map = l[k].map, x = l[k].x, y = l[k].y, faction = i and i.lado } end
    end
  end
  return out
end
-- Una guía de oficio armada con la forma de Oficios (Guias.Convertir + lo que le pone aGuia).
local function guiaOficio(id, linea, pasos)
  local def = Ru.Guias.Def(id, "Prueba " .. id, pasos, {})
  local g = Ru.Guias.Convertir(def)
  g.categoria, g.oculta, g.especial, g.oficio = "oficio", nil, nil, linea
  g.niveles = { 1, 60 }
  REVISA(G.Registrar(g), "no se registró la guía " .. id)
  REVISA(G.Abrir(id) ~= nil, "no abrió la guía " .. id)
  RUN_TIMERS(3)
  evaluar()
end
local function hasta(n) return { { k = "skill", skillLine = 185, n = n, neg = true } } end

PASO("los datos de Alfa", function()
  REVISA(AD and AD.Cargar() and AD.CargarObjetos(), "no cargaron los datos de Alfa")
  -- (el banco no trae los nombres de las áreas del juego con que AlfaDatos.MapaDeArea halla el
  -- mapa de una zona de pesca: aquí, Elwynn y Tuercespina a mano)
  local ZONAS = { [12] = 1429, [33] = 1434 }
  AD.MapaDeArea = function(area) local pz = AD.Pesca(area) local z = pz and pz.zona or area return ZONAS[z] end
end)

---------------------------------------------------------------------------
-- La captura: «Tus materiales para 225–300» (Serviola, salmón y agua) en Casco Antiguo
---------------------------------------------------------------------------
PASO("el paso de materiales de la captura", function()
  cerrarTodo()
  guiaOficio("prueba155/captura", 185, {
    { title = "Tus materiales para 225–300", when = hasta(300), goals = {
      { t = "collect", item = 4603, count = 41 },
      { t = "collect", item = 13760, count = 30 },
      { t = "buy", item = 159, count = 5, npc = 152, candidates = candidatosAgua() } } },
    { title = "Haz Serviola hasta 300", when = hasta(300), goals = { { t = "craft", spell = 18238, item = 6887, skillLine = 185, untilSkill = 300 } } },
  })
  local i, v = G.PasoVivo()
  REVISA(i == 1, "el paso vivo debía ser el de materiales: " .. tostring(i) .. " " .. textos(v))
end)

PASO("PL2: un pez (la Serviola) tiene lugar: el agua donde se pesca (AlfaDatos.DondePescar)", function()
  local _, v = G.PasoVivo()
  local m = metaDe(v, function(x) return x.objeto == 4603 end)
  local d = m and distA(m.mundo)
  print(("   serviola: %s a %s yd · %s"):format(tostring(m and m.mapa), tostring(d and math.floor(d)), tostring(m and m.note)))
  REVISA(m and m.mapa ~= nil and m.pesca, "«Junta 41 de Serviola» no te lleva a pescarla: " .. textos(v))
  REVISA(m and type(m.note) == "string" and m.note ~= "", "la meta no dice que se pesca")
end)

PASO("NAV7/9/10: el agua va al vendedor de al lado, con su nombre y su lugar", function()
  local _, v = G.PasoVivo()
  local m = metaDe(v, function(x) return x.objeto == 159 end)
  REVISA(m ~= nil, "no está la meta del agua: " .. textos(v))
  if not m then return end
  local npc, dm = aguaMasCercana()
  local d = distA(m.mundo)
  print(("   agua: vendedor %s a %s yd (el más cercano en recta: %s a %.0f yd)"):format(tostring(m.pnj), tostring(d and math.floor(d)), tostring(npc), dm or -1))
  REVISA(d and d <= (dm or 0) + 60, ("el agua va a un vendedor a %s yd; hay uno a %.0f yd"):format(tostring(d and math.floor(d)), dm or -1))
  -- la etiqueta (quién) y el lugar son del mismo PNJ
  local suyo = false
  for _, p in ipairs(m.pnj and AD.Mundo(m.pnj) or {}) do
    if m.mundo and math.abs(p.wx - m.mundo.wx) < 1 and math.abs(p.wy - m.mundo.wy) < 1 then suyo = true end
  end
  REVISA(suyo, "el lugar del agua no es del vendedor que dice la meta (" .. tostring(m.pnj) .. ")")
end)

PASO("PL11/NAV5: la flecha y el rastreador dicen la misma meta", function()
  local i, v = G.PasoVivo()
  local t = V.DestinoActual()
  REVISA(t ~= nil and G.EsMiDestino(t), "la flecha no es de la guía")
  if not (t and v) then return end
  REVISA(t.stepIndex == i and t.goalIndex == v.actual,
    ("la flecha va a la meta %s y la meta de ahora es la %s: %s"):format(tostring(t.goalIndex), tostring(v.actual), textos(v)))
  local _, _, _, _, meta = G.Destino()
  REVISA(meta and meta.indice == v.actual, "G.Destino no va a la meta de ahora")
  Rs.Mostrar() RUN_TIMERS(2) Rs.Pintar()
  local f = (Rs.FilasMeta() or {})[1]
  REVISA(f and f:IsShown() and f.alfaMeta and f.alfaMeta.index == t.goalIndex,
    "la primera meta del rastreador no es la de la flecha: " .. tostring(f and f.alfaMeta and f.alfaMeta.index) .. " / " .. tostring(t.goalIndex))
  REVISA(f and f.Barra and f.Barra:IsShown(), "la meta de la flecha no lleva la raya de «ahora»")
end)

PASO("NAV4: el rastreador dice la distancia y el tiempo de la flecha (por el camino)", function()
  local est, dist = V.Muestra() -- (lo que hace la flecha en cada cuadro)
  REVISA(est == "travel" and type(dist) == "number", "la flecha no está caminando: " .. tostring(est))
  if type(dist) ~= "number" then return end
  local txt, _, _, seg = Rs.Distancia()
  local esperado = V.Distancia(math.floor(dist + 0.5))
  print(("   flecha: %s · rastreador: %s · %s s"):format(tostring(esperado), tostring(txt), tostring(seg and math.floor(seg))))
  REVISA(type(txt) == "string" and txt:sub(1, #esperado) == esperado,
    ("el rastreador dice «%s» y la flecha «%s»"):format(tostring(txt), tostring(esperado)))
  local Mu = NS_OF("Alfa_Mundo")
  local Tr = Mu and Mu.Trayecto
  if Tr and Tr.ComoLaFlecha then
    local yd, s = Tr.ComoLaFlecha({})
    REVISA(yd and math.floor(yd + 0.5) == math.floor(dist + 0.5), "la ficha del mapa dice otra distancia: " .. tostring(yd))
    REVISA(s and seg and math.abs(s - seg) < 1, ("el tiempo del rastreador (%s) no es el de la ficha del mapa (%s)"):format(tostring(seg), tostring(s)))
  end
end)

PASO("NAV12: al moverte lejos, el vendedor más cercano se vuelve a elegir", function()
  FIEL_POSICION_MAPA(1429, 0.42, 0.66) -- Villadorada (Elwynn)
  TIEMPO(3) -- (ningún evento del juego: solo te moviste)
  local _, v = G.PasoVivo()
  local m = metaDe(v, function(x) return x.objeto == 159 end)
  local npc, dm = aguaMasCercana()
  local d = m and distA(m.mundo)
  print(("   en Villadorada: agua con %s a %s yd; el más cercano: %s a %.0f yd"):format(tostring(m and m.pnj), tostring(d and math.floor(d)), tostring(npc), dm or -1))
  REVISA(d and d <= (dm or 0) + 150, ("al moverte el agua siguió en el vendedor de antes (%s yd; hay uno a %.0f yd)"):format(tostring(d and math.floor(d)), dm or -1))
  local t = V.DestinoActual()
  local ma = v and v.actual and v.objetivos[v.actual]
  local mt = t and t.goalIndex and v and v.objetivos[t.goalIndex]
  REVISA(t and v and t.goalIndex == v.actual and mt and ma and mt.mapa == ma.mapa and mt.x == ma.x and mt.y == ma.y,
    "al moverte la flecha no fue al lugar nuevo de la meta de ahora")
  FIEL_POSICION_MAPA(CASCO[1], CASCO[2], CASCO[3])
  TIEMPO(3)
end)

---------------------------------------------------------------------------
-- PL12: el banco cuenta
---------------------------------------------------------------------------
PASO("PL12: 41 Serviolas en el banco cuentan para el paso de materiales", function()
  BANCO[4603] = 41
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  evaluar()
  local v = G.Vista(1)
  local m = metaDe(v, function(x) return x.objeto == 4603 end)
  REVISA(m and m.estado == "hecha", "con las Serviolas en el banco la meta sigue abierta: " .. textos(v))
  REVISA(m and type(m.note) == "string" and m.note ~= "", "la meta no dice que las tienes en el banco")
  BANCO[4603] = nil
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  evaluar()
end)

---------------------------------------------------------------------------
-- PL1: cocinar una Serviola no reabre el paso de materiales; la nota sola
---------------------------------------------------------------------------
PASO("PL1: con todo en bolsas pasa al siguiente; cocinar 1 no lo regresa", function()
  cerrarTodo()
  for k in pairs(BOLSAS) do BOLSAS[k] = nil end
  HAB[185] = { 225, 300 }
  guiaOficio("prueba155/oficio", 185, {
    { title = "Tus materiales para 225–266", when = hasta(266), goals = {
      { t = "collect", item = 4603, count = 41 },
      { t = "buy", item = 159, count = 5, npc = 152, candidates = candidatosAgua() } } },
    { title = "Haz Serviola hasta 266", when = hasta(266), goals = { { t = "craft", spell = 18238, item = 6887, skillLine = 185, untilSkill = 266 } } },
    { title = "Tus materiales para 266–300", when = hasta(300), goals = { { t = "note", text = "Nada que comprar ni juntar: sigue al siguiente paso." } } },
    { title = "Haz Salmón hasta 295", when = hasta(295), goals = {
      { t = "buy", item = 13946, count = 1, npc = 8137 },
      { t = "learn", spell = 18244, item = 13946, skillLine = 185, text = "Aprende Salmón con su receta" },
      { t = "craft", spell = 18244, item = 13932, skillLine = 185, untilSkill = 295 } } },
    { title = "Haz Langosta hasta 300", when = hasta(300), goals = { { t = "craft", spell = 18245, item = 13933, skillLine = 185, untilSkill = 300 } } },
  })
  REVISA(G.PasoVivo() == 1, "la guía no empezó en el paso de materiales")
  BOLSAS[4603], BOLSAS[159] = 41, 5
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  evaluar()
  REVISA(G.PasoVivo() == 2, "con todo en bolsas la guía no pasó del paso de materiales (" .. tostring(G.PasoVivo()) .. ")")
  -- cocinas una Serviola: 40 en bolsas y tu habilidad sube a 226
  BOLSAS[4603] = 40
  HAB[185] = { 226, 300 }
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  FIRE_EVENT("SKILL_LINES_CHANGED")
  RUN_TIMERS(3)
  evaluar()
  local i2, v2 = G.PasoVivo()
  REVISA(i2 == 2, ("cocinar 1 Serviola regresó la guía al paso %s (%s)"):format(tostring(i2), tostring(v2 and v2.texto)))
end)

PASO("PL1: un paso de una guía de oficio que solo trae una nota no la detiene", function()
  HAB[185] = { 266, 300 }
  FIRE_EVENT("SKILL_LINES_CHANGED")
  RUN_TIMERS(3)
  evaluar()
  local i, v = G.PasoVivo()
  REVISA(i == 4, ("la guía se atoró en el paso %s (%s): %s"):format(tostring(i), tostring(v and v.texto), textos(v)))
end)

---------------------------------------------------------------------------
-- PL7: la receta aprendida
---------------------------------------------------------------------------
PASO("PL7: una receta que ya sabes no reabre su paso ni manda la flecha al vendedor", function()
  local i, v = G.PasoVivo()
  local compra = metaDe(v, function(x) return x.tipo == "comprar" end)
  REVISA(compra and compra.estado == "abierta", "sin la receta, «Compra la receta» debía estar abierta: " .. textos(v))
  SABE[18244] = true -- (usaste el libro: ya no está en tus bolsas)
  FIRE_EVENT("NEW_RECIPE_LEARNED", 18244)
  RUN_TIMERS(3)
  evaluar()
  local i2, v2 = G.PasoVivo()
  local c2 = metaDe(v2, function(x) return x.tipo == "comprar" end)
  local a2 = metaDe(v2, function(x) return x.hechizo == 18244 and x.tipo ~= "fabricar" end)
  print("   con la receta aprendida: " .. tostring(i2) .. " " .. textos(v2))
  REVISA(i2 == i, "el paso cambió al aprender la receta")
  REVISA(c2 and c2.estado == "hecha", "«Compra la receta» sigue abierta con la receta aprendida (y sin el libro en bolsas)")
  REVISA(a2 and a2.estado == "hecha", "«Aprende la receta» no se da por hecha al saberla")
  local t = V.DestinoActual()
  REVISA(not (t and G.EsMiDestino(t) and c2 and t.goalIndex == c2.indice), "la flecha sigue yendo a comprar la receta")
  SABE[18244] = nil
end)

---------------------------------------------------------------------------
-- PL11: la flecha en otra meta (clic en ella); PL2: juntar con lugar
---------------------------------------------------------------------------
PASO("PL2: «Junta» tiene lugar (de quien lo suelta) y la flecha va ahí", function()
  cerrarTodo()
  for k in pairs(BOLSAS) do BOLSAS[k] = nil end
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  HAB[185] = { 1, 75 }
  guiaOficio("prueba155/lobos", 185, {
    { title = "Tus materiales para 1–75", when = hasta(75), goals = {
      { t = "collect", item = 2672, count = 10 },
      { t = "buy", item = 159, count = 5, npc = 152, candidates = candidatosAgua() } } },
  })
  local i, v = G.PasoVivo()
  local m = metaDe(v, function(x) return x.objeto == 2672 end)
  REVISA(m and m.mapa ~= nil, "«Junta Carne de lobo» sigue sin lugar (el motor solo miraba AD.Fuentes, los objetos de misión): " .. textos(v))
  local d = m and distA(m.mundo)
  print(("   carne de lobo: a %s yd (de %s)"):format(tostring(d and math.floor(d)), tostring(m and m.mundo and (m.mundo.pnj or m.mundo.objeto))))
  REVISA(v and m and v.actual == m.indice, "la meta de ahora no es «Junta Carne de lobo»")
end)

PASO("PL11: con la flecha en otra meta (clic en ella), el rastreador la marca y se queda al moverte", function()
  local i, v = G.PasoVivo()
  local _, j = metaDe(v, function(x) return x.objeto == 159 end)
  if not j then REVISA(false, "no está la meta del agua") return end
  REVISA(G.ApuntarMeta(i, j), "no se pudo llevar la flecha al agua: " .. textos(v))
  RUN_TIMERS(2)
  Rs.Pintar()
  local f = (Rs.FilasMeta() or {})[1]
  REVISA(f and f.alfaMeta and f.alfaMeta.index == j, "la primera meta del rastreador no es la que lleva la flecha (el agua)")
  REVISA(f and f.Barra and f.Barra:IsShown(), "la meta de la flecha no lleva la raya de «ahora»")
  -- caminas un poco: la flecha sigue en el agua
  FIEL_POSICION_MAPA(1453, 0.70, 0.62)
  TIEMPO(3)
  local t = V.DestinoActual()
  REVISA(t and t.goalIndex == j, "al moverte la flecha dejó la meta que elegiste")
  FIEL_POSICION_MAPA(CASCO[1], CASCO[2], CASCO[3])
  TIEMPO(3)
end)

PASO("PL11: con la flecha puesta por otro módulo, el rastreador dice a dónde va", function()
  local mano = V.Destino(1453, 0.5, 0.5, "Llévame (otro módulo)")
  RUN_TIMERS(1)
  Rs.Pintar()
  local fl = Rs.Piezas().flecha
  local d = fl and fl.Destino
  REVISA(d and d:IsShown() and tostring(d:GetText()):find("Llévame", 1, true), "el rastreador no dice que la flecha va a otro lado")
  if mano and V.SoltarEste then V.SoltarEste(mano) end
  RUN_TIMERS(2)
end)

PASO("PL1: en otra guía, un paso de pura nota se marca con su casilla", function()
  for k in pairs(BOLSAS) do BOLSAS[k] = nil end
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  G.Catalogo(1, { { "prueba155/f2", nil, "A", nil, nil, 1, 60, 1453, "prueba" } })
  G.Registrar({ id = "prueba155/f2", esquema = 1, faccion = "A", niveles = { 1, 60 }, zona = 1453, categoria = "prueba",
    pasos = { { titulo = "Lee esto", objetivos = { { tipo = "nota", texto = "Habla con tu grupo antes de seguir." } } },
      { objetivos = { { tipo = "comprar", objeto = 159, cuantos = 5 } } } } })
  REVISA(G.Abrir("prueba155/f2") ~= nil, "no abrió la guía de prueba")
  RUN_TIMERS(3)
  evaluar()
  local i, v = G.PasoVivo()
  local m = v and v.objetivos[1]
  REVISA(i == 1 and m and m.tickable, "la nota sola no se puede marcar: el paso solo se podía omitir")
  if m and m.tickable then
    G.MarcarMeta(i, 1, true)
    RUN_TIMERS(2)
    REVISA(G.PasoVivo() == 2, "marcar la nota no pasó al siguiente paso")
  end
end)

PASO("NAV9: «Compra» sin lugar fijo va a un vendedor, no a una caja", function()
  local _, v = G.PasoVivo()
  local m = v and v.objetivos[1]
  local i2 = m and m.pnj and AD.Info(m.pnj)
  REVISA(m and m.mundo and i2 and i2.es and i2.es.vende,
    ("«Compra 5 de agua» va a %s (PNJ %s), no a un vendedor"):format(tostring(m and m.mapa), tostring(m and m.pnj)))
  local d = m and distA(m.mundo)
  local _, dm = aguaMasCercana()
  REVISA(d and d <= (dm or 0) + 60, "el vendedor elegido no es el de al lado: " .. tostring(d and math.floor(d)) .. " yd")
  cerrarTodo()
end)

---------------------------------------------------------------------------
-- PL5 y PL15: el rango con el tope lleno (la guía de Minería de verdad)
---------------------------------------------------------------------------
PASO("PL5: Minería 150/150 sin Experto: el paso del rango sigue abierto", function()
  HAB[186] = { 150, 150 }
  REVISA(Of.Abrir(186), "no abrió la guía de Minería")
  RUN_TIMERS(3)
  evaluar()
  local _, v = G.PasoVivo()
  local rango = metaDe(v, function(x) return x.tipo == "entrenar" and x.oficio end)
  REVISA(rango and tonumber(rango.rango) == 3, ("con Minería 150/150 el paso vivo es «%s» (%s), no el del rango Experto"):format(tostring(v and v.texto), textos(v)))
  -- PL15: la meta del rango no dice «Sube Minería a 3»
  local a = G.Actual()
  for k = 1, #(a and a.pasos or {}) do
    local vk = G.Vista(k)
    for _, m in ipairs(vk and vk.objetivos or {}) do
      if m.tipo == "entrenar" and m.oficio and m.rango then
        REVISA(not tostring(m.texto):find(" a " .. tostring(m.rango) .. "$"), "la meta del rango dice «" .. tostring(m.texto) .. "»")
      end
    end
  end
  HAB[186] = { 225, 225 }
  FIRE_EVENT("SKILL_LINES_CHANGED")
  RUN_TIMERS(3)
  evaluar()
  local _, v2 = G.PasoVivo()
  local r2 = metaDe(v2, function(x) return x.tipo == "entrenar" and x.oficio end)
  REVISA(r2 and tonumber(r2.rango) == 4, ("con Minería 225/225 el paso vivo es «%s», no el del rango Artesano"):format(tostring(v2 and v2.texto)))
  HAB[186] = nil
  cerrarTodo()
end)

---------------------------------------------------------------------------
-- «Guíame» hacia un objeto (Mis planes, Conseguir)
---------------------------------------------------------------------------
PASO("PL2: «Guíame» hacia un objeto usa todas sus fuentes", function()
  local Gs = Ru.Guias
  local p1 = Gs.PasosObjeto(159, 5)
  local g1 = p1 and p1[1] and p1[1].goals[1]
  REVISA(g1 and g1.t == "buy", "el agua se vende: «Guíame» debía comprarla, no juntarla del botín (" .. tostring(g1 and g1.t) .. ")")
  local p2, motivo = Gs.PasosObjeto(2672, 5)
  REVISA(p2 ~= nil, "«Guíame» a la Carne de lobo no encuentra de dónde sale: " .. tostring(motivo))
end)

PASO("se cierra", function()
  cerrarTodo()
  for k in pairs(BOLSAS) do BOLSAS[k] = nil end
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
