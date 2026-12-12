-- banco: BANCO_FIEL=1
-- Prueba de la 1.5.5 (equipo H3): la guía «Pesca 1-300».
--
-- PL21 (docs/notas-1.5.5/analisis-planes.md): «No hay guía de Pesca y Cocina depende de ella».
-- Toxic (Alianza, nivel 35, Cocina 225) necesita peces que piden más Pesca de la que tiene y
-- Alfa no tenía guía para subirla. Aquí se revisa (falla con el código de la 1.5.4: no hay guía):
--   * la guía existe y sale en la Biblioteca con las demás de oficio;
--   * Pesca 1 en el Bosque de Elwynn (nivel 5): el agua de Elwynn, con lugar para la flecha;
--   * Pesca 150 a nivel 35: un agua de su nivel (no la de Elwynn), con lugar;
--   * los rangos: Oficial con instructor, Experto con su libro, Artesano con la misión de Nat
--     Pagle (de los datos, por id) y la flecha a quien la da;
--   * el tiempo y el % salen de lo que falta (capturas por lance; tu ritmo si Alfa_Pesca lo midió);
--   * la guía de Cocina, con un pez que tu Pesca no alcanza, ofrece «Abrir la guía de Pesca»;
--   * Of.DesdeReceta usa la habilidad que pide el instructor (reqskillvalue) si los datos la traen.
PRUEBA_AREA("1.5.5 pesca")
PRUEBA_ENTRAR()
local function cerrarGuias()
  local G0 = rawget(_G, "AlfaGuia")
  while G0 and G0.Pestanas and #G0.Pestanas() > 0 do G0.CerrarPestana(1, true) end
end
cerrarGuias()
RUN_TIMERS(3)
local N = AlfaNucleo
local AD = AlfaDatos
local Ru = NS_OF("Alfa_Rutas")
local Of, D, Oc = Ru.OficiosGuia, Ru.OficiosDatos, Ru.OficiosComprar
local G, P = Ru.Guia, Ru.GuiaP
local H = Ru.Hora
local PESCA, COCINA, CANA = 356, 185, 6256

UnitFactionGroup = function() return "Alliance", "Alianza" end
UnitRace = function() return "Humano", "Human", 1 end
local NIVEL = 5
UnitLevel = function() return NIVEL end
local HAB = {}
C_SkillInfo = C_SkillInfo or {}
C_SkillInfo.GetSkillLineInfoByID = function(id)
  local h = HAB[id]
  if not h then return nil end
  return { rank = h[1], maxRank = h[2], isHeader = false, name = "L" .. id }
end
local BOLSAS = {}
C_Item = C_Item or {}
C_Item.GetItemCount = function(id) return BOLSAS[id] or 0 end
GetItemCount = C_Item.GetItemCount
local AB = rawget(_G, "AlfaBolsas")
if AB then
  AB.Cuantos = function(id) local b = BOLSAS[id] or 0 return b, b, 0, b end
  AB.QuienTiene = function() return {} end
end
-- Los nombres de las áreas de cada zona (el juego los da en tu idioma; AlfaDatos.MapaDeArea los
-- compara con los de los mapas): los del banco (BANCO_ZONAS).
local ZONA_DE_AREA = { [1] = 1426, [12] = 1429, [14] = 1411, [85] = 1420, [141] = 1438, [215] = 1412, [17] = 1413,
  [38] = 1432, [40] = 1436, [130] = 1421, [148] = 1439, [10] = 1431, [11] = 1437, [44] = 1433, [267] = 1424, [331] = 1440,
  [406] = 1442, [8] = 1435, [15] = 1445, [33] = 1434, [36] = 1416, [45] = 1417, [400] = 1441, [405] = 1443, [16] = 1447,
  [28] = 1422, [47] = 1425, [357] = 1444, [361] = 1448, [440] = 1446, [490] = 1449, [493] = 1450, [41] = 1430, [46] = 1428,
  [139] = 1423, [618] = 1452, [1377] = 1451, [1519] = 1453, [1537] = 1455, [1637] = 1454, [1638] = 1456, [1657] = 1457 }
C_Map.GetAreaInfo = function(a) local m = ZONA_DE_AREA[a] return m and BANCO_ZONAS[m] or nil end

local function niveles(mapa)
  local Mu = rawget(_G, "AlfaMundo")
  if not (Mu and Mu.NivelesZona) then return nil end
  local lo, hi = Mu.NivelesZona(mapa)
  return lo, hi
end

-- El primer paso de agua (con «ir») que te toca (su «hasta» pasa tu habilidad).
local function aguaDe(def, k)
  for _, s in ipairs(def.steps) do
    local hasta = s.when and s.when[1] and s.when[1].n
    if hasta and hasta > k then
      for _, g in ipairs(s.goals) do if g.t == "goto" then return s, g end end
    end
  end
  return nil
end

local function pasoRango(def, r)
  for _, s in ipairs(def.steps) do
    for _, g in ipairs(s.goals) do if g.t == "train" and g.rank == r then return s end end
  end
  return nil
end

PASO("datos", function()
  REVISA(AD.Cargar() and AD.CargarObjetos(), "sin los datos de Alfa")
end)

---------------------------------------------------------------------------
PASO("la guía de Pesca está con las demás guías de oficio", function()
  REVISA(Of.Tiene(PESCA), "Alfa no tiene guía de Pesca (PL21)")
  local en = false
  for _, l in ipairs(D.ORDEN) do if l == PESCA then en = true end end
  REVISA(en, "Pesca no está en el orden de la Biblioteca y del Asistente")
  local id = Of.Id(PESCA)
  REVISA(id == "alfa-oficios/pesca", "el id de la guía de Pesca: " .. tostring(id))
  REVISA(id and G.Hay(id), "la Biblioteca no tiene la ficha de la guía de Pesca")
end)

---------------------------------------------------------------------------
PASO("Pesca 1 en el Bosque de Elwynn: el agua de Elwynn, la caña y los rangos", function()
  NIVEL = 5
  for k in pairs(HAB) do HAB[k] = nil end
  HAB[PESCA] = { 1, 75 }
  if FIEL_POSICION_MAPA then FIEL_POSICION_MAPA(1429, 0.42, 0.62) end
  local def, ctx = Of.Armar(PESCA)
  REVISA(def ~= nil, "la guía de Pesca no se armó: " .. tostring(ctx))
  if not def then return end
  -- la caña: sin caña, el primer paso pide comprarla
  local s1 = def.steps[1]
  local cana = false
  for _, g in ipairs(s1 and s1.goals or {}) do if g.t == "buy" and g.item == CANA then cana = true end end
  REVISA(cana, "sin caña, el primer paso no pide comprarla: " .. tostring(s1 and s1.title))
  -- el agua de 1 en adelante: Elwynn, con lugar
  local s, ir = aguaDe(def, 1)
  print("Pesca 1, nivel 5:", s and s.title, ir and ir.map, ir and ir.x, ir and ir.y)
  REVISA(ir and ir.map == 1429 and ir.x and ir.y, "con Pesca 1 en Elwynn el agua no es la de Elwynn: " .. tostring(ir and ir.map))
  REVISA(s and s.note and s.note:find("pica", 1, true), "el paso del agua no dice qué pica: " .. tostring(s and s.note))
  -- los rangos: Oficial con instructor, Experto con su libro, Artesano con la misión de Nat Pagle
  local r2, r3, r4 = pasoRango(def, 2), pasoRango(def, 3), pasoRango(def, 4)
  local instructor, libro, mision = false, false, nil
  for _, g in ipairs(r2 and r2.goals or {}) do if g.t == "train" and (g.npc or g.candidates) then instructor = true end end
  for _, g in ipairs(r3 and r3.goals or {}) do if g.t == "buy" and g.libro then libro = g.item end end
  for _, g in ipairs(r4 and r4.goals or {}) do if g.t == "accept" then mision = g end end
  REVISA(instructor, "el rango Oficial no va con un instructor")
  REVISA(libro == 16083, "el rango Experto no va con su libro: " .. tostring(libro))
  REVISA(mision and mision.quest == 6607, "el rango Artesano no va con la misión de Nat Pagle: " .. tostring(mision and mision.quest))
  -- con la caña en las bolsas, ya no la pide
  BOLSAS[CANA] = 1
  local def2 = Of.Armar(PESCA)
  for _, g in ipairs(def2 and def2.steps[1].goals or {}) do REVISA(not (g.t == "buy" and g.item == CANA), "ya tienes caña y la guía la pide") end
  BOLSAS[CANA] = nil
end)

---------------------------------------------------------------------------
PASO("Pesca 150 a nivel 35: un agua de su nivel", function()
  NIVEL = 35
  for k in pairs(HAB) do HAB[k] = nil end
  HAB[PESCA] = { 150, 225 }
  BOLSAS[CANA] = 1
  if FIEL_POSICION_MAPA then FIEL_POSICION_MAPA(1453, 0.5, 0.5) end -- Ventormenta
  local def = Of.Armar(PESCA)
  REVISA(def ~= nil, "la guía de Pesca no se armó")
  if not def then return end
  local s, ir = aguaDe(def, 150)
  local lo, hi = niveles(ir and ir.map or 0)
  print("Pesca 150, nivel 35:", s and s.title, ir and ir.map, lo, hi)
  REVISA(ir and ir.x and ir.y, "el agua de Pesca 150 no tiene lugar para la flecha")
  REVISA(lo and hi and lo <= 37 and hi >= 35, ("el agua de Pesca 150 a nivel 35 no es de su nivel: mapa %s (%s-%s)"):format(
    tostring(ir and ir.map), tostring(lo), tostring(hi)))
  REVISA(s and s.note and s.note:find("Pesca", 1, true), "el paso no dice la Pesca que pide el agua: " .. tostring(s and s.note))
  BOLSAS[CANA] = nil
end)

---------------------------------------------------------------------------
PASO("al subir de nivel, la guía de Pesca abierta busca el agua de tu nuevo nivel", function()
  cerrarGuias()
  NIVEL = 12
  for k in pairs(HAB) do HAB[k] = nil end
  HAB[PESCA] = { 150, 225 }
  BOLSAS[CANA] = 1
  if FIEL_POSICION_MAPA then FIEL_POSICION_MAPA(1453, 0.5, 0.5) end
  REVISA(Of.Abrir(PESCA), "no abrió la guía de Pesca")
  RUN_TIMERS(3)
  local _, ir = aguaDe(Of.ultimo.def, 150)
  local antes = ir and ir.map
  NIVEL = 35
  FIRE_EVENT("PLAYER_LEVEL_UP", 35)
  RUN_TIMERS(5) ESPERA_FONDO() -- (1.7.2: se rehace en el fondo)
  local _, ir2 = aguaDe(Of.ultimo.def, 150)
  local lo, hi = niveles(ir2 and ir2.map or 0)
  print("agua a nivel 12:", antes, "a nivel 35:", ir2 and ir2.map, lo, hi)
  REVISA(ir2 and ir2.map ~= antes and lo and lo <= 37 and hi >= 35,
    ("subiste a 35 y la guía sigue en el agua de nivel 12 (%s → %s)"):format(tostring(antes), tostring(ir2 and ir2.map)))
  cerrarGuias()
  BOLSAS[CANA] = nil
end)

---------------------------------------------------------------------------
PASO("Artesano: la misión de Nat Pagle, con la flecha a quien la da", function()
  cerrarGuias()
  NIVEL = 40
  for k in pairs(HAB) do HAB[k] = nil end
  HAB[PESCA] = { 225, 225 }
  BOLSAS[CANA] = 1
  if FIEL_POSICION_MAPA then FIEL_POSICION_MAPA(1445, 0.5, 0.5) end -- Marjal Revolcafango
  local def = Of.Armar(PESCA)
  local r4 = def and pasoRango(def, 4)
  REVISA(r4 and r4.note and r4.note:find("misión", 1, true) and r4.note:find("225", 1, true),
    "la nota de Artesano no dice que es con una misión desde Pesca 225: " .. tostring(r4 and r4.note))
  REVISA(Of.Abrir(PESCA), "no abrió la guía de Pesca")
  RUN_TIMERS(3)
  P.Pedir(true)
  local i, v = G.PasoVivo()
  local mapa = G.Destino()
  print("Artesano: paso vivo", i, v and v.texto, "flecha a", mapa)
  local paso = i and G.Actual() and G.Actual().pasos[i]
  local acepta
  for _, o in ipairs(paso and paso.objetivos or {}) do if o.tipo == "aceptar" then acepta = o end end
  REVISA(acepta and acepta.mision == 6607, "con Pesca 225/225 el paso vivo no es tomar la misión de Artesano: " .. tostring(paso and paso.titulo))
  REVISA(mapa == 1445, "la flecha no va con Nat Pagle (Marjal Revolcafango): " .. tostring(mapa))
  cerrarGuias()
  -- La Horda también: los datos ponen a Katoom (14740) como instructor de Artesano (solo lo dice CMaNGOS;
  -- en las bases clásicas enseña hasta Oficial): el rango va con la misión.
  CON(_G, { UnitFactionGroup = function() return "Horde", "Horda" end }, function()
    local dh = Of.Armar(PESCA)
    local r4h = dh and pasoRango(dh, 4)
    local q, katoom
    for _, g in ipairs(r4h and r4h.goals or {}) do
      if g.t == "accept" then q = g.quest end
      if g.npc == 14740 then katoom = true end
    end
    REVISA(q == 6607 and not katoom, "Horda: Artesano de Pesca no va con la misión de Nat Pagle: " .. tostring(q) .. (katoom and " (Katoom)" or ""))
  end)
  BOLSAS[CANA] = nil
end)

---------------------------------------------------------------------------
PASO("el tiempo y el % de la guía de Pesca salen de lo que falta", function()
  cerrarGuias()
  NIVEL = 20
  for k in pairs(HAB) do HAB[k] = nil end
  HAB[PESCA] = { 150, 225 }
  BOLSAS[CANA] = 1
  if FIEL_POSICION_MAPA then FIEL_POSICION_MAPA(1429, 0.42, 0.62) end
  REVISA(Of.Abrir(PESCA), "no abrió la guía de Pesca")
  RUN_TIMERS(3)
  P.Pedir(true)
  local m = H.Estimado()
  print("Pesca 150 → 300, ≈ min:", tostring(m))
  -- (de 150 a 300: ~1 000 capturas a 15 s cada lance, más los rangos: horas, no minutos)
  REVISA(m and m >= 120 and m <= 24 * 60, "Pesca de 150 a 300: «≈ " .. tostring(m) .. " min»")
  REVISA(H.Porcentaje and H.Porcentaje() == 50, "el % de la guía de Pesca no es por tu habilidad (150/300): " .. tostring(H.Porcentaje and H.Porcentaje()))
  -- con tu ritmo medido en Alfa_Pesca (30 s por lance), más tiempo
  local Pe = Ru.OficiosPesca
  AlfaNucleoCharDB = AlfaNucleoCharDB or {}
  local antes = AlfaNucleoCharDB.pesca
  AlfaNucleoCharDB.pesca = { vida = { lanzamientos = 200, activo = 6000 } }
  REVISA(Pe and Pe.SegLance() == 30, "no usa tu ritmo de pesca medido: " .. tostring(Pe and Pe.SegLance()))
  Of.Instalar(PESCA)
  P.Pedir(true)
  local m2 = H.Estimado()
  print("con 30 s por lance, ≈ min:", tostring(m2))
  REVISA(m and m2 and m2 > m * 1.5, "con tu ritmo (30 s por lance) el tiempo no sube: " .. tostring(m) .. " → " .. tostring(m2))
  AlfaNucleoCharDB.pesca = antes
  cerrarGuias()
  BOLSAS[CANA] = nil
end)

---------------------------------------------------------------------------
PASO("Cocina pide un pez que tu Pesca no alcanza: ofrece la guía de Pesca", function()
  cerrarGuias()
  NIVEL = 35
  for k in pairs(HAB) do HAB[k] = nil end
  -- (con Pesca 30, la Serviola de Cocina 225 pide al menos 55)
  HAB[COCINA], HAB[PESCA] = { 225, 300 }, { 30, 75 }
  if FIEL_POSICION_MAPA then FIEL_POSICION_MAPA(1453, 0.75, 0.58) end
  REVISA(Of.Abrir(COCINA), "no abrió la guía de Cocina")
  RUN_TIMERS(3)
  local g = G.Actual()
  local id = g and g.id
  local def = Of.ultimo and Of.ultimo.def
  local i
  for k, s in ipairs(def and def.steps or {}) do
    if not i and s.note and s.note:find("Abrir la guía de Pesca", 1, true) then i = k end
  end
  REVISA(i ~= nil, "ningún paso de Cocina 225 dice que tu Pesca (30) no alcanza para el pez")
  if not i then cerrarGuias() return end
  print("Cocina: paso", i, def.steps[i].title)
  local s = Oc.Aviso({ index = i }, i)
  print("bajo el rastreador:", s and s.titulo, s and s.texto)
  REVISA(s and s.titulo == "Abrir la guía de Pesca", "bajo el rastreador no sale «Abrir la guía de Pesca»: " .. tostring(s and s.titulo))
  REVISA(s and s.texto and s.texto:find("30", 1, true), "la sugerencia no dice tu Pesca (30): " .. tostring(s and s.texto))
  if s and s.uno then s.uno[2]() end
  RUN_TIMERS(3)
  local a = G.Actual()
  REVISA(a and a.id == Of.Id(PESCA), "el botón no abrió la guía de Pesca: " .. tostring(a and a.id))
  -- con la Pesca que pide, ya no se ofrece
  HAB[PESCA] = { 300, 300 }
  local otra = Oc.AvisoPesca({ id = id }, i)
  REVISA(otra == nil, "con Pesca 300 sigue ofreciendo la guía de Pesca")
  cerrarGuias()
end)

---------------------------------------------------------------------------
PASO("Of.DesdeReceta: la habilidad que pide el instructor (reqskillvalue) manda", function()
  local r = { rango = 1, instructor = 0, aprende = 150, amarillo = 160, gris = 200 }
  REVISA(Of.DesdeReceta(AD, r, "instructor") == 150, "con los datos del instructor (150) aprende desde " .. tostring(Of.DesdeReceta(AD, r, "instructor")))
  r.aprende = nil
  REVISA(Of.DesdeReceta(AD, r, "instructor") == 120, "sin ellos, la regla de colores (2 × 160 − 200 = 120): " .. tostring(Of.DesdeReceta(AD, r, "instructor")))
  r.aprende = 0
  REVISA(Of.DesdeReceta(AD, r, "instructor") == 120, "con 0 (no se sabe), la regla de colores: " .. tostring(Of.DesdeReceta(AD, r, "instructor")))
  -- Con los datos de verdad (H2, campo 13 de las recetas): la Hebilla de hierro se aprende con Herrería 150.
  local hebilla = AD.Receta(8768)
  print("Hebilla de hierro: aprende", hebilla and hebilla.aprende, "desde", hebilla and Of.DesdeReceta(AD, hebilla, "instructor"))
  REVISA(hebilla and hebilla.aprende and Of.DesdeReceta(AD, hebilla, "instructor") == hebilla.aprende,
    "la Hebilla de hierro no usa la habilidad del instructor de los datos: " .. tostring(hebilla and hebilla.aprende))
end)

PASO("limpiar", function()
  cerrarGuias()
  for k in pairs(HAB) do HAB[k] = nil end
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
