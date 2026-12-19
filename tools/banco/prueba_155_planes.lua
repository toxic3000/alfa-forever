-- banco: BANCO_FIEL=1
-- Prueba de la 1.5.5 (equipo F1): lo que dicen los planes de oficio y de oro.
--
-- Toxic (Alianza, nivel 35, Cocina 225, guía «Cocina 1-300»): «los planes no son del todo
-- precisos». El informe docs/notas-1.5.5/analisis-planes.md lo midió; aquí se revisa
-- (falla con el código de la 1.5.4):
--   PL1  «Tus materiales para 225–300» pedía el tramo entero a la vez y quedaba con una
--        nota sola que nunca se cerraba: ahora los materiales van por receta (justo antes
--        de ella) y ningún paso es solo una nota.
--   PL3  Los peces: la nota dice «se pesca en …» con la Pesca que pide y la tuya; el
--        optimizador ya no pesa un pez como un material cualquiera.
--   PL4  El tiempo y el % de una guía de oficio salen de lo que falta de verdad (no 4
--        pasos × 40 s = «≈ 3 min» para 75 puntos de Cocina); el % por tu habilidad.
--   PL5  Minería topada en 150 (sin Experto): el paso del rango queda abierto (heredaba
--        el «hasta 150» de la parte de antes y salía hecho).
--   PL7  Una receta que ya sabes no pide comprarla; la que falta lleva su hechizo.
--   PL8  «Quiero 100 de oro»: nada de «3 lotos negros, 2 min»; el ritmo por objeto.
--   PL9  La barra de arcanita (transmutación con recarga) y lo que no tiene fuente no
--        pesan 1.
--   PL10 Primeros auxilios Artesano de la Alianza: la 6624 (Theramore), no la 6622 de
--        Sentencia; la misión de Cocina Artesano trae hacerla y entregarla; Encantamiento
--        Artesano: la entrada de Uldaman.
--   PL14 Desuello: zonas de tu facción y «Subir Desuello».
--   PL17 «Mi ruta: hacer oro» usa el dinero que traen los datos de cada misión.
--   PL19 Of.SiguientePaso ya no devuelve siempre «Aprende X».
PRUEBA_AREA("1.5.5 planes")
PRUEBA_ENTRAR()
do
  local G0 = rawget(_G, "AlfaGuia")
  while G0 and G0.Pestanas and #G0.Pestanas() > 0 do G0.CerrarPestana(1, true) end
  RUN_TIMERS(3)
end
local N = AlfaNucleo
local AD = AlfaDatos
local Ru = NS_OF("Alfa_Rutas")
local Of, Cr, D = Ru.OficiosGuia, Ru.OficiosCrear, Ru.OficiosDatos
local G, P = Ru.Guia, Ru.GuiaP
local H = Ru.Hora
local Cs = Ru.Conseguir

UnitFactionGroup = function() return "Alliance", "Alianza" end
UnitRace = function() return "Humano", "Human", 1 end
local NIVEL = 35
UnitLevel = function() return NIVEL end
local HAB = {}
C_SkillInfo = C_SkillInfo or {}
C_SkillInfo.GetSkillLineInfoByID = function(id)
  local h = HAB[id]
  if not h then return nil end
  return { rank = h[1], maxRank = h[2], isHeader = false, name = "L" .. id }
end
-- Lo que tienes: bolsas y banco a mano.
local BOLSAS = {}
C_Item = C_Item or {}
C_Item.GetItemCount = function(id) return BOLSAS[id] or 0 end
GetItemCount = C_Item.GetItemCount
local AB = rawget(_G, "AlfaBolsas")
if AB then
  AB.Cuantos = function(id) local b = BOLSAS[id] or 0 return b, b, 0, b end
  AB.QuienTiene = function() return {} end
end
-- Los nombres de las áreas (el juego los da en tu idioma).
local AREAS = { [440] = "Tanaris", [361] = "Frondavil", [16] = "Azshara", [357] = "Feralas", [297] = "Vega de Tuercespina", [19] = "Zul'Gurub", [33] = "Tuercespina" }
C_Map.GetAreaInfo = function(a) return AREAS[a] end
if FIEL_POSICION_MAPA then FIEL_POSICION_MAPA(1453, 0.75, 0.58) end -- Casco Antiguo de Ventormenta

local SALMON, LANGOSTA, SERVIOLA, AGUA = 13760, 13888, 4603, 159

local function cerrarGuias()
  local G0 = rawget(_G, "AlfaGuia")
  while G0 and G0.Pestanas and #G0.Pestanas() > 0 do G0.CerrarPestana(1, true) end
end

-- ¿La pieza (la receta del paso) usa ese objeto, directo o por lo intermedio?
local function usa(paso, item)
  for _, g in ipairs(paso.goals or {}) do
    if g.t == "craft" then
      for _, r in ipairs(g.reagents or {}) do if r.item == item then return true end end
    end
  end
  return false
end

PASO("datos", function()
  REVISA(AD.Cargar() and AD.CargarObjetos(), "sin los datos de Alfa")
end)

---------------------------------------------------------------------------
PASO("PL1/PL3: Cocina 225 (Pesca 100): materiales por receta, los peces dicen dónde se pescan", function()
  HAB[185], HAB[356] = { 225, 300 }, { 100, 150 }
  local def, ctx = Of.Armar(185)
  REVISA(def ~= nil, "Cocina no se armó")
  if not def then return end
  local enTramo4, mats = 0, 0
  for i, s in ipairs(def.steps) do
    -- (PL1) ningún paso es solo una nota (una nota sola nunca se cierra)
    local soloNota = #s.goals > 0
    for _, g in ipairs(s.goals) do if g.t ~= "note" then soloNota = false end end
    REVISA(not soloNota, "el paso «" .. tostring(s.title) .. "» es solo una nota: nunca se cierra")
    -- (PL1) cada paso de materiales pide solo lo de la receta que sigue
    local hayMaterial = false
    for _, g in ipairs(s.goals) do if (g.t == "collect" or g.t == "buy") and not g.receta and not g.libro then hayMaterial = true end end
    if s.title and s.title:find("Tus materiales", 1, true) and hayMaterial then
      mats = mats + 1
      if s.section == 4 then enTramo4 = enTramo4 + 1 end
      local sig = def.steps[i + 1]
      REVISA(sig and sig.goals and #sig.goals > 0, "el paso de materiales no va antes de su receta: " .. tostring(s.title))
      for _, g in ipairs(s.goals) do
        if (g.t == "collect" or g.t == "buy") and sig then
          REVISA(usa(sig, g.item), ("«%s» pide %s, que no lleva la receta que sigue («%s»): pide el tramo entero"):format(
            tostring(s.title), tostring(g.item), tostring(sig.title)))
        end
      end
    end
  end
  REVISA(mats > 0, "la guía no tiene pasos de materiales")
  -- (PL3) los peces: dónde se pescan y con cuánta Pesca
  local Or = Cr.Origen
  REVISA(type(Or) == "function", "sin OficiosCrear.Origen")
  if Or then
    -- 1.8.3 (28): un lobo vio en Forever que el pescadero 6807 vende la serviola (4603): ahora se compra, no solo se pesca
    local t4603 = tostring(Or(ctx, SERVIOLA, {}))
    REVISA(t4603:find("venden", 1, true), "la serviola (4603) ya la vende el pescadero 6807: " .. t4603)
    for _, id in ipairs({ SALMON, LANGOSTA }) do
      local t = tostring(Or(ctx, id, {}))
      REVISA(t:find("pesca", 1, true) and t:find("Pesca", 1, true), "el origen de " .. id .. " no dice que se pesca ni con cuánta Pesca: " .. t)
    end
    local t = tostring(Or(ctx, SALMON, {}))
    REVISA(t:find("100", 1, true) and t:find("subasta", 1, true), "con Pesca 100 el salmón (pide más) no dice tu Pesca ni la subasta: " .. t)
    print("Salmón:", t)
  end
  -- (PL3/PL9) sin la Pesca que pide, un pez que solo se pesca no es «lo más barato»
  REVISA((ctx.peso[SALMON] or 0) >= (Of.PESO_ELITE or 25), "con Pesca 100 el salmón pesa " .. tostring(ctx.peso[SALMON]))
end)

---------------------------------------------------------------------------
PASO("PL3: con Pesca 300 los peces se pescan (y pesan más que un material común)", function()
  HAB[185], HAB[356] = { 225, 300 }, { 300, 300 }
  local def, ctx = Of.Armar(185)
  if not def then REVISA(false, "Cocina no se armó") return end
  local p = ctx.peso[SALMON]
  REVISA(p and p > 1 and p < (Of.PESO_ELITE or 25), "con Pesca 300 el salmón pesa " .. tostring(p))
  local t = tostring(Cr.Origen and Cr.Origen(ctx, SALMON, {}))
  REVISA(t:find("pide Pesca", 1, true) and not t:find("subasta", 1, true), "con Pesca 300 el salmón: " .. t)
  -- La línea del salmón (o de la langosta) en su paso de materiales dice que se pesca.
  local visto = false
  for _, s in ipairs(def.steps) do
    for _, g in ipairs(s.goals) do
      if (g.item == SALMON or g.item == LANGOSTA) and g.t == "collect" then
        visto = true
        REVISA(s.note and s.note:find("se pesca", 1, true), "el paso que pide el pez no dice que se pesca: " .. tostring(s.note))
      end
    end
  end
  print("Cocina con Pesca 300: pasos", #def.steps, "con salmón/langosta:", visto)
end)

---------------------------------------------------------------------------
PASO("PL1: con todo en bolsas no hay paso de materiales (y nada queda como nota sola)", function()
  HAB[185], HAB[356] = { 236, 300 }, { 300, 300 }
  for _, id in ipairs({ SERVIOLA, SALMON, LANGOSTA, AGUA, 13889, 3713, 12207, 8932 }) do BOLSAS[id] = 200 end
  local def = Of.Armar(185)
  for k in pairs(BOLSAS) do BOLSAS[k] = nil end
  if not def then REVISA(false, "Cocina no se armó") return end
  for _, s in ipairs(def.steps) do
    local soloNota = #s.goals > 0
    for _, g in ipairs(s.goals) do if g.t ~= "note" then soloNota = false end end
    REVISA(not soloNota, "con todo en bolsas, «" .. tostring(s.title) .. "» quedó con una nota sola")
    if s.section == 4 and s.title and s.title:find("Tus materiales", 1, true) then
      REVISA(false, "con todo en bolsas sigue el paso «" .. s.title .. "»")
    end
  end
end)

---------------------------------------------------------------------------
PASO("PL4: el tiempo y el % de la guía de Cocina salen de lo que falta", function()
  cerrarGuias()
  HAB[185], HAB[356] = { 225, 300 }, { 150, 225 }
  Ru.Personaje().ritmo = { prom = 40, n = 60 } -- tu ritmo de la guía de nivel: 40 s por paso
  local antes = Ru.Personaje().ritmo.n
  REVISA(Of.Abrir(185), "no abrió la guía de Cocina")
  RUN_TIMERS(3)
  P.Pedir(true)
  local m = H.Estimado()
  print("Cocina 225, ≈ min:", tostring(m))
  -- (1.8.3, 28: la serviola ya se compra, así que bajó el tiempo de juntar: de 30 a 5 min como mínimo)
  REVISA(m and m >= 5 and m <= 24 * 60, "75 puntos de Cocina con los peces por juntar: «≈ " .. tostring(m) .. " min»")
  REVISA(type(H.Porcentaje) == "function" and H.Porcentaje() == 75, "el % de la guía de oficio no es por tu habilidad (225/300 = 75): " ..
    tostring(H.Porcentaje and H.Porcentaje()))
  -- Subir 10 puntos acorta el tiempo
  HAB[185] = { 260, 300 }
  P.Pedir(true)
  local m2 = H.Estimado()
  REVISA(m2 and m and m2 < m, "subiste a 260 y el tiempo no bajó: " .. tostring(m) .. " → " .. tostring(m2))
  -- Los pasos de una guía de oficio no ensucian tu ritmo de la guía de nivel
  N.Emitir("ALFA_GUIA_PASO")
  REVISA(Ru.Personaje().ritmo.n == antes, "un paso de la guía de oficio contó en tu ritmo de la guía de nivel")
  cerrarGuias()
end)

---------------------------------------------------------------------------
PASO("PL5: Minería 150/150 y Herboristería 225/225: el paso del rango queda abierto", function()
  for _, x in ipairs({ { 186, 150, "Experto" }, { 182, 225, "Artesano" } }) do
    cerrarGuias()
    for k in pairs(HAB) do HAB[k] = nil end
    HAB[x[1]] = { x[2], x[2] }
    REVISA(Of.Abrir(x[1]), "no abrió la guía " .. x[1])
    RUN_TIMERS(3)
    P.Pedir(true)
    local i, v = G.PasoVivo()
    print(("%d %d/%d: vivo %s «%s»"):format(x[1], x[2], x[2], tostring(i), tostring(v and v.texto)))
    local paso = i and G.Actual() and G.Actual().pasos[i]
    local rango = false
    for _, o in ipairs(paso and paso.objetivos or {}) do if o.tipo == "entrenar" and tonumber(o.rango) then rango = true end end
    REVISA(rango, ("%d topado en %d: el paso vivo no es el del rango %s (%s)"):format(x[1], x[2], x[3], tostring(paso and paso.titulo)))
    -- PL19: el Asistente sabe que lo que sigue es el rango
    local t = Of.SiguientePaso(x[1])
    REVISA(type(t) == "string" and t:find(x[3], 1, true), "Of.SiguientePaso no dice el rango: " .. tostring(t))
  end
  cerrarGuias()
  for k in pairs(HAB) do HAB[k] = nil end
end)

---------------------------------------------------------------------------
PASO("PL7: una receta que ya sabes no pide comprarla; la que falta lleva su hechizo", function()
  HAB[185], HAB[356] = { 225, 300 }, { 300, 300 }
  local sabe = {}
  CON(N.Cliente, { ConoceHechizo = function(id) return sabe[id] == true end }, function()
    local def = Of.Armar(185)
    if not def then REVISA(false, "Cocina no se armó") return end
    local hechizo
    for _, s in ipairs(def.steps) do
      for _, g in ipairs(s.goals) do
        if g.t == "buy" and g.receta then
          REVISA(g.spell ~= nil, "la meta de comprar la receta no lleva su hechizo")
          hechizo = hechizo or g.spell
        end
        if g.t == "learn" then REVISA(g.spell ~= nil, "«aprende» sin su hechizo") end
      end
    end
    REVISA(hechizo ~= nil, "ninguna receta por comprar en Cocina 225–300")
    if not hechizo then return end
    sabe[hechizo] = true
    local def2 = Of.Armar(185)
    for _, s in ipairs(def2 and def2.steps or {}) do
      for _, g in ipairs(s.goals) do
        REVISA(not ((g.t == "buy" or g.t == "learn") and g.spell == hechizo), "ya sabes la receta " .. hechizo .. " y la guía pide " .. g.t)
      end
    end
  end)
end)

---------------------------------------------------------------------------
PASO("PL8: «Quiero 100 de oro» sin lotos negros en 2 minutos", function()
  NIVEL = 60
  for k in pairs(HAB) do HAB[k] = nil end
  HAB[182], HAB[186] = { 300, 300 }, { 300, 300 }
  C_SkillInfo.GetNumSkillLines = function() return 2 end
  local Rc = NS_OF("Alfa_Recoleccion")
  if Rc and Rc.R and Rc.R.LeerHabilidades then Rc.R.LeerHabilidades() end
  FIRE_EVENT("SKILL_LINES_CHANGED")
  RUN_TIMERS(3)
  GetMoney = function() return 0 end
  local PRECIO = { [13468] = 400000, [13467] = 15000, [13466] = 8000, [8846] = 6000, [13464] = 5000, [13465] = 9000,
    [8836] = 3000, [12364] = 300000, [12800] = 400000, [7911] = 4000, [10620] = 2000, [12363] = 250000, [2770] = 200, [11370] = 1500 }
  local Co = rawget(_G, "AlfaComercio") or {}
  AlfaComercio = Co
  CON(Co, { PrecioSubasta = function(id) return PRECIO[id] end }, function()
    local r = Cs.Oro(100 * 10000)
    for _, o in ipairs(r.opciones) do
      print(("oro: [%s] %s :: %s min"):format(o.clave, tostring(o.titulo), tostring(o.minutos)))
      local lotos = false
      for _, m in ipairs(o.metas or {}) do if m.item == 13468 then lotos = true end end
      REVISA(not (lotos and (o.minutos or 0) < 15), "«" .. tostring(o.titulo) .. "» en " .. tostring(o.minutos) .. " min")
    end
    -- El ritmo por objeto: un loto negro tarda mucho más que una mena de cobre.
    REVISA(type(Cs.RitmoObjeto) == "function", "sin el ritmo por objeto (Cs.RitmoObjeto)")
    if Cs.RitmoObjeto then
      local loto, cobre = Cs.RitmoObjeto(13468), Cs.RitmoObjeto(2770)
      print("loto s/obj:", loto and loto.seg, "cobre s/obj:", cobre and cobre.seg)
      REVISA(loto and loto.seg >= 300, "un loto negro cada " .. tostring(loto and loto.seg) .. " s")
      REVISA(cobre and cobre.seg <= 120, "una mena de cobre cada " .. tostring(cobre and cobre.seg) .. " s")
      local plan = Cs.Armar(13468, 20)
      for _, p in ipairs(plan and plan.pasos or {}) do
        if p.item == 13468 and p.como == "recoleccion" then
          local t = Cs.TextoPaso(p)
          print("20 lotos:", (t:gsub("\n", " / ")))
          REVISA(not t:find("≈ 10 min", 1, true) and (t:find(" h", 1, true) or t:find("muchísimo", 1, true)), "20 lotos negros: " .. t)
        end
      end
    end
  end)
  NIVEL = 35
end)

---------------------------------------------------------------------------
PASO("PL9: la barra de arcanita, el cristal arcano y lo que no tiene fuente no pesan 1", function()
  for k in pairs(HAB) do HAB[k] = nil end
  HAB[164] = { 225, 300 }
  local ctx = Of.Ctx(164)
  REVISA(ctx and ctx.peso, "sin el contexto de Herrería")
  if not (ctx and ctx.peso) then return end
  print("pesos: arcanita", ctx.peso[12360], "cristal", ctx.peso[12363], "torio", ctx.peso[10620], "15422", ctx.peso[15422])
  REVISA((ctx.peso[12360] or 0) >= 25, "la barra de arcanita (una al día) pesa " .. tostring(ctx.peso[12360]))
  REVISA((ctx.peso[12363] or 0) > 5, "el cristal arcano (pocas vetas) pesa " .. tostring(ctx.peso[12363]))
  REVISA((ctx.peso[10620] or 0) <= 1, "la mena de torio pesa " .. tostring(ctx.peso[10620]))
  REVISA((ctx.peso[15422] or 0) > 1, "lo que no tiene fuente en los datos pesa " .. tostring(ctx.peso[15422]))
end)

---------------------------------------------------------------------------
PASO("PL10: rangos por misión con su facción, hacerla y entregarla; el instructor en una mazmorra", function()
  for k in pairs(HAB) do HAB[k] = nil end
  HAB[129] = { 225, 225 }
  local q = Of.MisionRango(AD, 129, 225)
  REVISA(q and q.id == 6624, "Primeros auxilios Artesano, Alianza: la misión " .. tostring(q and q.id) .. " (la de la Alianza es la 6624)")
  local ctx = Of.Ctx(129)
  local t4 = ctx and ctx.trenes[4]
  REVISA(t4 and t4.quest == 6624, "el paso de Artesano de Primeros auxilios va a " .. tostring(t4 and t4.quest))
  CON(_G, { UnitFactionGroup = function() return "Horde", "Horda" end }, function()
    local qh = Of.MisionRango(AD, 129, 225)
    REVISA(qh and qh.id == 6622, "Primeros auxilios Artesano, Horda: " .. tostring(qh and qh.id))
  end)
  -- Cocina Artesano: tomarla, hacerla, entregarla
  HAB[185] = { 225, 225 }
  local cc = Of.Ctx(185)
  local s = cc and Of.PasoRango(cc, 4)
  local tipos = {}
  for _, g in ipairs(s and s.goals or {}) do tipos[g.t] = (tipos[g.t] or 0) + 1 end
  REVISA(tipos.accept and tipos.complete and tipos.turnin and tipos.train, "Cocina Artesano sin hacer/entregar su misión: " ..
    table.concat((function() local l = {} for k in pairs(tipos) do l[#l + 1] = k end return l end)(), ","))
  REVISA(s and s.note and s.note:find("La misión pide", 1, true), "la nota no dice qué pide la misión: " .. tostring(s and s.note))
  -- Encantamiento Artesano: quien lo enseña está dentro de Uldaman: la flecha a la entrada
  HAB[333] = { 225, 225 }
  local ce = Of.Ctx(333)
  local te = ce and ce.trenes[4]
  REVISA(te and te.npc == 11073 and te.candidates and te.candidates[1] and te.candidates[1].map == 1418,
    "Encantamiento Artesano: npc " .. tostring(te and te.npc) .. " sin la entrada de Uldaman")
  local se = ce and Of.PasoRango(ce, 4)
  REVISA(se and se.note and se.note:find("mazmorra", 1, true), "la nota de Encantamiento Artesano no dice que está en una mazmorra: " .. tostring(se and se.note))
  -- Alquimia Artesano: el instructor con lugar (Kylanna), no uno sin lugar con el lugar de otro
  HAB[171] = { 225, 225 }
  local ca = Of.Ctx(171)
  REVISA(ca and ca.trenes[4] and ca.trenes[4].npc == 7948, "Alquimia Artesano, Alianza: npc " .. tostring(ca and ca.trenes[4] and ca.trenes[4].npc))
end)

---------------------------------------------------------------------------
PASO("PL14: Desuello: zonas de tu facción y «Subir Desuello»", function()
  for k in pairs(HAB) do HAB[k] = nil end
  HAB[393] = { 1, 75 }
  local def = Of.Armar(393)
  REVISA(def ~= nil, "Desuello no se armó")
  if not def then return end
  for _, z in ipairs({ 1411, 1412, 1420, 1421, 1413 }) do
    REVISA(def.names["zone:" .. z] == nil, "a la Alianza le sugiere una zona de la Horda: " .. z .. " (" .. tostring(def.names["zone:" .. z]) .. ")")
  end
  local dice = false
  for _, s in ipairs(def.steps) do if s.note and s.note:find("Subir Desuello", 1, true) then dice = true end end
  REVISA(dice, "la guía de Desuello no dice «Subir Desuello»")
  local Oc = Ru.OficiosComprar
  REVISA(Oc and type(Oc.AvisoDesuello) == "function", "sin la sugerencia de «Subir Desuello» bajo el rastreador")
  if Oc and Oc.AvisoDesuello then
    cerrarGuias()
    REVISA(Of.Abrir(393), "no abrió la guía de Desuello")
    RUN_TIMERS(3)
    P.Pedir(true)
    local i = G.PasoVivo()
    local llevo = false
    CON(AlfaRecoleccion, { SubirDesuello = function() llevo = true return true end, PuedesDesuello = function() return true end }, function()
      local d = Oc.Aviso({ index = i }, i)
      REVISA(d and d.uno, "el paso vivo de Desuello no sugiere «Subir Desuello» (" .. tostring(i) .. ")")
      if d and d.uno then d.uno[2]() end
    end)
    REVISA(llevo, "«Llévame» no llamó a Subir Desuello")
    cerrarGuias()
  end
end)

---------------------------------------------------------------------------
PASO("PL17: «Mi ruta: hacer oro» usa el dinero de la misión", function()
  local I = Ru.Indice
  REVISA(I and I.Oro, "sin Indice.Oro")
  if not (I and I.Oro) then return end
  local v = I.Oro({ id = 1, lvl = 30, xp = 1000, money = 5000, rew = {}, cho = {} }, false)
  REVISA(v == 5000, "una misión que da 50 de plata cuenta " .. tostring(v))
end)

---------------------------------------------------------------------------
PASO("PL3: «Un plan para conseguir» salmones: se pescan", function()
  for k in pairs(HAB) do HAB[k] = nil end
  HAB[356] = { 100, 150 }
  local tipo, como = Cs.Como(SALMON)
  REVISA(tipo == "juntar" and como == "pesca", "el salmón se consigue: " .. tostring(tipo) .. "/" .. tostring(como))
  local plan = Cs.Armar(SALMON, 30)
  for _, p in ipairs(plan and plan.pasos or {}) do
    if p.item == SALMON then
      local t = Cs.TextoPaso(p)
      print("30 salmones:", t)
      REVISA(t:find("pesca", 1, true) and t:find("100", 1, true), "el paso no dice dónde se pesca ni tu Pesca: " .. t)
    end
  end
end)

PASO("limpiar", function()
  cerrarGuias()
  for k in pairs(HAB) do HAB[k] = nil end
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
