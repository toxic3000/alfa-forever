-- Prueba de la 1.5.0 (oleada 3, C · Rutas y datos): Rutas sin ninguna parte del motor.
--
--   M.BD (Rutas/Datos.lua)   los registros de misiones, PNJ, objetos y objetos del mundo
--                            salen de AlfaDatos (con la forma que leen el índice y los planes);
--                            quien da y recibe, el más cercano de tu lado; las mazmorras de
--                            AlfaDatos + AlfaMazmorras; lo de adentro de una mazmorra no da
--                            lugares de afuera.
--   M.XP                     una sola regla de experiencia (la de tools/guias.py; la tabla de
--                            niveles de las bases): Parte, Enemigo, Nivel.
--   Indice / Plan            el índice y los pasos de una misión sin el Codex; el orden de las
--                            paradas propio (sin Dungeons.PlanStops) respeta lo que va antes.
--   CercaBuscar              «Buscar cerca» con los datos de Alfa (sin Nav.nearby).
--   Barcos / Viaje           los muelles y «Llévame a…» de la red de N.Viaje (sin GetTravelData).
--   Recompensa               la mejor recompensa con N.Equipo (sin Gear ni ItemDB).
--   Montura                  «a pie o en montura» le dice a N.Viaje la velocidad del camino.
--   MotorFlecha              la guía le dice a N.Viaje de qué paso y meta es su punto, y da
--                            OtroPunto para un objetivo con varios lugares.
-- Falla con HEAD: no hay M.BD, M.XP, CercaBuscar ni G.OtroPunto, y Rutas leía el motor.
PRUEBA_AREA("1.5.0 o3c rutas")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local Ru = NS_OF("Alfa_Rutas")
local AD = rawget(_G, "AlfaDatos")

local function con(t, campos, fn)
  local antes = {}
  for k, v in pairs(campos) do antes[k] = { v = rawget(t, k) } rawset(t, k, v) end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do rawset(t, k, a.v) end
  if not ok then error(e, 0) end
end

-- Nada del motor mientras corre (lo que una parte vieja dejara puesto, fuera).
local MOTOR = { "Codex", "QuestDB", "ItemDB", "Lookup", "Search", "Dungeons", "Nav", "Pins", "Levels", "Gear", "QoL",
  "Maps", "Party", "Guides", "UI" }
local function sinMotor(fn)
  local campos = {}
  if type(A) == "table" then for _, k in ipairs(MOTOR) do campos[k] = false end end
  if type(A) == "table" then con(A, campos, fn) else fn() end
end

-- Un humano de la Alianza en Villanorte (Bosque de Elwynn), junto a la abadía.
local AQUI = { map = 1429, x = 48.2, y = 42.0 }
function UnitFactionGroup() return "Alliance", "Alianza" end
function UnitRace() return "Humano", "Human", 1 end

-- El juego pasa puntos del mundo a mapas (como el cliente): Elwynn de verdad y, del
-- resto de cada continente, un mapa de prueba (9000 + continente) que lo cubre entero.
do
  local ELWYNN = { c = 0, top = -7939.583, left = 1535.417, bottom = -10254.166, right = -1935.417 }
  local TODO = { top = 20000, left = 20000, bottom = -20000, right = -20000 }
  local function V2(x, y) return { x = x, y = y, GetXY = function(s) return s.x, s.y end } end
  local function xy(p) if type(p) ~= "table" then return nil end if p.GetXY then return p:GetXY() end return p.x, p.y end
  local function a(f, wx, wy)
    local px, py = (f.left - wy) / (f.left - f.right), (f.top - wx) / (f.top - f.bottom)
    if px < 0 or px > 1 or py < 0 or py > 1 then return nil end
    return px, py
  end
  C_Map.GetMapPosFromWorldPos = function(c, pos)
    local wx, wy = xy(pos)
    if not wx or (c ~= 0 and c ~= 1) then return nil end
    if c == 0 then local px, py = a(ELWYNN, wx, wy) if px then return 1429, V2(px, py) end end
    local px, py = a(TODO, wx, wy)
    if px then return 9000 + c, V2(px, py) end
    return nil
  end
  C_Map.GetWorldPosFromMapPos = function(ui, pos)
    local x, y = xy(pos)
    if not x then return nil end
    local f, c = nil, nil
    if ui == 1429 then f, c = ELWYNN, 0 elseif ui == 9000 or ui == 9001 then f, c = TODO, ui - 9000 end
    if not f then return nil end
    return c, V2(f.top + (f.bottom - f.top) * y, f.left + (f.right - f.left) * x)
  end
  if AD.OlvidarCache then AD.OlvidarCache() end
end

PASO("los datos de Alfa y las piezas nuevas están", function()
  REVISA(AD and AD.Cargar and AD.Cargar(), "no cargó Alfa_Datos")
  REVISA(type(Ru.BD) == "table" and type(Ru.BD.Mision) == "function", "no hay M.BD (Rutas/Datos.lua)")
  REVISA(type(Ru.XP) == "table" and type(Ru.XP.Parte) == "function", "no hay M.XP")
  REVISA(type(Ru.CercaBuscar) == "table" and type(Ru.CercaBuscar.Find) == "function", "no hay CercaBuscar")
  REVISA(Ru.A == nil, "Rutas todavía guarda el motor en M.A")
end)

PASO("M.BD: una misión, quien la da y quien la recibe, de los datos de Alfa", function()
  sinMotor(function()
    local q = Ru.BD.Mision(783)
    REVISA(q and q.start and q.start.npc[1] == 823 and q["end"].npc[1] == 197, "783 no sale de 823 a 197")
    REVISA(q and (q.level or 0) >= 1, "783 sin nivel")
    local n = Ru.BD.Pnj(197)
    REVISA(n and #n.spawns > 0 and n.spawns[1].map, "el PNJ 197 no tiene lugar en un mapa")
    REVISA(n and not n.instance, "197 sale dentro de una mazmorra")
    local fin = Ru.BD.FinDe(q["end"], AQUI, { faction = "Alliance" })
    REVISA(fin and fin.npc == 197 and fin.spawn and not fin.hostile, "FinDe no da a 197 de tu lado")
    local ld, f = Ru.Indice.Puntos({ id = 783 }, AQUI, { faction = "Alliance", level = 1 })
    REVISA(ld and f and ld.kind == "npc" and f.id == 197, "Indice.Puntos no da dador y entrega")
    local pm = Ru.Indice.PasosMision(q, AQUI)
    REVISA(pm and pm.aceptar and pm.entregar and pm.entregar.npc == 197, "PasosMision no arma aceptar y entregar")
  end)
end)

PASO("M.BD: lo de adentro de una mazmorra no da lugares de afuera", function()
  sinMotor(function()
    local mapa, qid
    for _, m in ipairs(AD.Mazmorras()) do
      local z = AD.Mazmorra(m)
      if z and z.misiones and z.misiones[1] then mapa, qid = m, z.misiones[1] break end
    end
    REVISA(qid ~= nil, "no hay ninguna mazmorra con misiones en los datos")
    if not qid then return end
    local clave, nombre = Ru.Indice.Mazmorra(qid)
    REVISA(clave ~= nil and type(nombre) == "string", "la misión " .. qid .. " no sale como de mazmorra")
    local jefe
    for _, j in ipairs(AD.Mazmorra(mapa).jefes or {}) do if j.npc then jefe = j.npc break end end
    if jefe then
      local n = Ru.BD.Pnj(jefe)
      REVISA(n and n.instance == mapa and #n.spawns == 0, "un jefe de adentro trae lugares de afuera")
    end
  end)
end)

PASO("M.XP: la regla de experiencia de guias.py", function()
  local X = Ru.XP
  REVISA(X.Parte(20, 20) == 1 and X.Parte(26, 20) == 0.8 and X.Parte(29, 20) == 0.2 and X.Parte(40, 20) == 0.1,
    "el castigo por nivel de una misión no es el clásico")
  REVISA(X.Nivel(1) == 400 and X.Nivel(10) == 7600 and X.Nivel(59) == 209800, "la tabla de niveles no es la de las bases")
  REVISA(X.Enemigo(10, 10) == 95, "un enemigo de tu nivel no da 95 a nivel 10: " .. tostring(X.Enemigo(10, 10)))
  REVISA(X.Enemigo(10, 2) == 0, "un enemigo gris da experiencia")
  REVISA(X.Enemigo(10, 10, true) == 190, "un élite no da el doble")
  REVISA(Ru.Plan.SumarXP(1, 400) == 2, "SumarXP no sube de nivel con la tabla propia")
  REVISA(Ru.Indice.XPPara({ xp = 1000, lvl = 10 }, 20) == 100, "XPPara no castiga 10 niveles abajo")
end)

PASO("el orden propio de las paradas respeta lo que va antes", function()
  local function p(x) return { map = 1429, x = x, y = 50 } end
  local paradas = {
    { inP = p(80), outP = p(80), deps = {} },
    { inP = p(20), outP = p(20), deps = { 1 } },
    { inP = p(30), outP = p(30), deps = {} },
  }
  local orden = Ru.Plan.Ordenar(paradas, p(10))
  local pos = {}
  for k, i in ipairs(orden) do pos[i] = k end
  REVISA(#orden == 3 and pos[1] < pos[2], "la parada 2 (pide la 1) quedó antes que la 1")
end)

PASO("Buscar cerca con los datos de Alfa", function()
  sinMotor(function()
    con(Ru, { Aqui = function() return { map = AQUI.map, x = AQUI.x, y = AQUI.y } end }, function()
      Ru.CercaBuscar.Olvidar()
      local p, s = Ru.CercaBuscar.Find("innkeeper")
      REVISA(type(p) == "table" and p.map and p.kind == "npc", "no encontró ningún posadero: " .. tostring(s))
      local inf = p and AD.Info(p.id)
      REVISA(inf and inf.es and inf.es.posada, "lo que encontró no es posadero")
      REVISA(not (inf and inf.lado == "H"), "un humano va a un posadero de la Horda")
      local b = Ru.CercaBuscar.Find("mailbox")
      REVISA(b == nil or b.kind == "object", "un buzón que no es objeto del mundo")
      REVISA(Ru.CercaBuscar.Find("nada") == nil, "un tipo que no existe dio un lugar")
    end)
  end)
end)

PASO("Barcos y «Llévame a…» de la red de N.Viaje", function()
  local V = N.Viaje
  REVISA(V and V.Cargar and V.Cargar(), "no cargó Alfa_Viajes")
  sinMotor(function()
    Ru.Barcos.Olvidar()
    local l = Ru.Barcos.Lista()
    REVISA(#l > 0, "sin muelles de barcos ni zepelines")
    local h = l[1]
    REVISA(h and h.map and (h.tipo == "boat" or h.tipo == "zeppelin") and type(h.texto) == "string", "un muelle sin mapa o sin texto")
    local d = Ru.Viaje.Destinos()
    local tipos = {}
    for _, x in ipairs(d) do tipos[x.tipo] = true end
    REVISA(tipos.vuelo and tipos.muelle, "«Llévame a…» sin vuelos o sin muelles")
  end)
end)

PASO("la mejor recompensa con N.Equipo", function()
  local qid, choices
  AD.Cada("misiones", function(q)
    local m = AD.Mision(q)
    if m and #(m.elegir or {}) >= 2 then qid = q choices = m.elegir return true end
  end)
  REVISA(qid ~= nil, "ninguna misión con dos recompensas a elegir")
  if not qid then return end
  local mejor = choices[2].id
  local E = {
    Activo = function() return true end,
    -- (1.9.9: la cuenta es una sola, N.Equipo.QueMejora)
    QueMejora = function(id) local si = id == mejor return { id = id, usable = true, mejora = si, delta = si and 12 or nil, pct = si and 8 or nil, puntos = si and 50 or 10 } end,
    TextoGanancia = function(pct) return "+" .. pct .. " %" end,
  }
  sinMotor(function()
    con(N, { Equipo = E }, function()
      Ru.Recompensa.Olvidar()
      local r = Ru.Recompensa.De(qid, "turnin")
      REVISA(r and r.id == mejor and r.mejora and r.ganancia == "+8 %", "no eligió la mejora: " .. tostring(r and r.id))
      local c = Ru.Recompensa.Comparar(qid)
      REVISA(c and c.opciones[c.mejor].id == mejor, "Comparar no marca la mejor")
    end)
  end)
  Ru.Recompensa.Olvidar()
end)

PASO("«a pie o en montura» le dice a N.Viaje la velocidad del camino", function()
  local V = N.Viaje
  REVISA(type(V.VelocidadDePlan) == "function", "N.Viaje no tiene VelocidadDePlan de Rutas")
  con(_G, { IsMounted = function() return false end }, function()
    local antes = N.Ajuste("rutas.montura")
    N.PonerAjuste("rutas.montura", "montura")
    REVISA(V.VelocidadDePlan(7) > 7, "en «montura» el camino se piensa a pie")
    N.PonerAjuste("rutas.montura", "auto")
    REVISA(V.VelocidadDePlan(7) == 7, "en «auto» cambió la velocidad de verdad")
    N.PonerAjuste("rutas.montura", antes)
  end)
end)

PASO("la guía marca su paso y meta en N.Viaje y da OtroPunto", function()
  local G = AlfaGuia
  REVISA(type(G.OtroPunto) == "function", "AlfaGuia no tiene OtroPunto")
  local V = N.Viaje
  local t = V.Destino(1429, 48, 42, "prueba", { paso = 3, meta = 2 })
  REVISA(t and t.stepIndex == 3 and t.goalIndex == 2, "N.Viaje no guardó el paso y la meta")
  REVISA(G.OtroPunto(t, 1) == false, "OtroPunto movió un destino que no es de la guía")
  V.Soltar()
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
