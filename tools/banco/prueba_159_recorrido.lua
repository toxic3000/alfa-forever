-- banco: BANCO_FIEL=1
-- Prueba de la 1.5.9 (equipo 5, banco): jugar la guía CAMINANDO con la flecha, como Toxic.
--
-- Lo que el banco no cubría (docs/notas-1.5.9/banco.md): prueba_150_jugador juega las guías enteras pero
-- TELETRANSPORTA al jugador a cada lugar (nunca mira la flecha), y las prueba_158_* caminan con la flecha, pero a UN
-- destino puesto a mano. Nadie jugaba una guía de nivel paso por paso caminando detrás de la flecha: cambiar de paso
-- a media caminata, muchos destinos seguidos en la misma zona, quedarse o seguir de largo en un destino ya alcanzado,
-- entrar a edificios y cuevas, y las misiones de «Completa» con varios lugares.
--
-- Aquí, a 30 cuadros por segundo con el reloj fiel, un personaje nuevo abre la guía de su raza y hace sus primeras
-- metas: camina detrás de la flecha hasta que dice que llegó y ahí acepta, hace o entrega (registro de misiones
-- simulado, como prueba_150_jugador). Por cada meta se revisa:
--   * la flecha va al lugar de la meta de ahora (G.Destino) a los 3 s o antes de que cambió el paso
--   * siguiéndola llegas: en lo que se tarda, a tu paso, en andar 1,6 veces lo que dijo la flecha + 25 s
--   * no da vueltas: caminas a lo más 1,6 veces (+ 40 yd) lo que dijo la flecha al tener su camino
--   * no brinca: con el mismo paso y la misma meta, el destino no va y vuelve (A -> B -> A)
--   * nunca la red de los bots
--   * menos del 20 % de las muestras hacia atrás de su camino (en una escalera que va y viene sobre el mismo lugar
--     salen algunas sin serlo; atorada salían 31-50 %)
-- Falla con la 1.5.8: la flecha se queda encima de ti en un camino que va y vuelve (el fuerte de Tiragarde, un
-- edificio de Ventormenta) y nunca llegas. Es del seguidor (docs/notas-1.5.9/banco.md, arreglo G).
-- Lo que NO cubre: alturas y muros (el banco no los tiene), seguir de largo tras llegar, omitir un paso a media caminata.
-- RECORRIDO_RAZAS=Human,Orc  RECORRIDO_METAS=40  RECORRIDO_DETALLE=1 (cada meta)
PRUEBA_AREA("1.5.9 recorrido")
local format, floor, max, min, sqrt = string.format, math.floor, math.max, math.min, math.sqrt
local function env(k, d) local v = os and os.getenv and os.getenv(k) return (v and v ~= "") and v or d end
local METAS = tonumber(env("RECORRIDO_METAS", "40"))
local DETALLE = env("RECORRIDO_DETALLE", nil) ~= nil
local TOPE_CAMINAR = 900 -- yd en recta: más lejos (un vuelo, otra zona) el jugador llega de un salto

-- (raza, nombre para JUGADOR, id, bando, dónde empieza: playercreateinfo)
local RAZAS = {
  { "Human", "Humano", 1, "Alianza", 0, -8949.9, -132.5 }, { "Orc", "Orco", 2, "Horda", 1, -618.5, -4251.7 },
  { "Dwarf", "Enano", 3, "Alianza", 0, -6240.3, 331.0 }, { "NightElf", "ElfoNoche", 4, "Alianza", 1, 10311.3, 831.5 },
  { "Scourge", "NoMuerto", 5, "Horda", 0, 1676.4, 1677.5 }, { "Tauren", "Tauren", 6, "Horda", 1, -2917.6, -258.0 },
}
local pedidas = {}
for s in env("RECORRIDO_RAZAS", "Human,Orc"):gmatch("[^,]+") do pedidas[s] = true end

---------------------------------------------------------------------------
-- El registro de misiones simulado
---------------------------------------------------------------------------
local yoRaza, yoNivel, yoXp = RAZAS[1], 1, 0
local log, hechas, bolsa = {}, {}, {}
JUGADOR({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = 1, vuelos = {} })
UnitFactionGroup = function()
  local a = yoRaza[4] == "Alianza"
  return a and "Alliance" or "Horde", yoRaza[4]
end
UnitRace = function() return yoRaza[2], yoRaza[1], yoRaza[3] end
UnitLevel = function() return yoNivel end
UnitEffectiveLevel = UnitLevel
InCombatLockdown = function() return false end
IsTradeskillTrainer = function() return false end
local QL = C_QuestLog
QL.IsQuestFlaggedCompleted = function(q) return hechas[q] == true end
QL.GetAllCompletedQuestIDs = function() local l = {} for q in pairs(hechas) do l[#l + 1] = q end return l end
QL.IsOnQuest = function(q) return log[q] ~= nil end
QL.ReadyForTurnIn = function(q) return log[q] ~= nil and log[q].lista == true end
QL.IsComplete = QL.ReadyForTurnIn
QL.GetQuestObjectives = function(q)
  local out = {}
  for i, o in ipairs(log[q] and log[q].objs or {}) do
    out[i] = { text = "obj " .. i, type = "monster", finished = o[1], numFulfilled = o[2], numRequired = o[3] }
  end
  return out
end
QL.GetTitleForQuestID = function(q) return "Mision " .. q end

local cam = CAMINANTE({ c = RAZAS[1][5], wx = RAZAS[1][6], wy = RAZAS[1][7], fps = 30, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local V = N.Viaje
local G = rawget(_G, "AlfaGuia")
local P = G and G._p
local AD = rawget(_G, "AlfaDatos")
N.Cliente.CuantosObjetos = function(id) return bolsa[id] or 0 end

PASO("existen la guía y los datos", function()
  REVISA(type(G) == "table" and type(G.Abrir) == "function", "no hay AlfaGuia")
  REVISA(AD and AD.Cargar and AD.Cargar(), "no cargó Alfa_Datos")
  local cargar = (rawget(_G, "C_AddOns") and C_AddOns.LoadAddOn) or LoadAddOn
  REVISA(cargar("Alfa_Guias"), "no cargó el catálogo de guías")
end)

local function evaluar() P.OlvidarCompletas() P.Pedir(true) end
local function primera()
  local fa = yoRaza[4] == "Alianza" and "A" or "H"
  local mejor
  for _, f in ipairs(G.Lista({ categoria = "nivel" })) do
    if f.razas and f.razas[yoRaza[1]] and f.faccion == fa and f.paquete and f.paquete:find("^Alfa_Guias_")
      and (not mejor or (f.desde or 99) < (mejor.desde or 99)) then mejor = f end
  end
  return mejor and mejor.id
end

local function empezar(def)
  yoRaza, yoNivel, yoXp = def, 1, 0
  for _, t in ipairs({ log, hechas, bolsa }) do for k in pairs(t) do t[k] = nil end end
  OLVIDAR_CAMINOS()
  P.Olvidar() P.OlvidarParaTi() P.OlvidarCompletas() P.OlvidarEntrenadores()
  if type(AlfaCharDB) == "table" then AlfaCharDB.guia = nil end
  cam:Poner(def[5], def[6], def[7], true)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  cam:Andar(2, "quieto")
  local id = primera()
  if not id then return nil end
  local ok = G.Abrir(id)
  evaluar()
  cam:Andar(1, "quieto")
  return ok and id
end

---------------------------------------------------------------------------
-- Lo que hace el jugador al llegar
---------------------------------------------------------------------------
-- La experiencia (las reglas clásicas de prueba_150_jugador, sin el castigo por diferencia: son los primeros
-- niveles): sin ella el jugador se queda en nivel 1 y una misión que pide nivel 2 sale bloqueada.
local XP_NIVEL = { 400, 900, 1400, 2100, 2800, 3600, 4500, 5400, 6500, 7600, 8800, 10100 }
UnitXP = function() return floor(yoXp) end
UnitXPMax = function() return XP_NIVEL[yoNivel] or 10000 end
local function subir(n)
  if n <= yoNivel then return end
  yoNivel, yoXp = n, 0
  FIRE_EVENT("PLAYER_LEVEL_UP", yoNivel)
end
local function ganar(xp)
  yoXp = yoXp + xp
  while yoXp >= (XP_NIVEL[yoNivel] or 10000) do
    local resto = yoXp - (XP_NIVEL[yoNivel] or 10000)
    subir(yoNivel + 1)
    yoXp = resto
  end
end
local function tomar(q)
  local m = AD.Mision(q) or {}
  local objs, todas = {}, true
  local lst = m.objetivos or {}
  for k = 1, #lst - 2, 3 do
    local t, id = lst[k], lst[k + 1]
    local f = t == 2 and AD.Fuentes(id)
    local ya = t == 2 and not (f and (#f.pnj > 0 or #f.obj > 0 or #f.vende > 0))
    for _, e in ipairs(m.entregaObj or {}) do if t == 2 and e == id then ya = true end end
    local n = max(1, lst[k + 2] or 1)
    objs[#objs + 1] = { ya, ya and n or 0, n }
    if not ya then todas = false end
  end
  log[q] = { objs = objs, lista = todas }
  FIRE_EVENT("QUEST_ACCEPTED", q)
  FIRE_EVENT("QUEST_LOG_UPDATE")
end
local function hacer(q, partes)
  local e = log[q]
  if not e then return false end
  local todas = true
  for k, o in ipairs(e.objs) do
    local pedida = not partes
    for _, n in ipairs(partes or {}) do if n == k then pedida = true end end
    if pedida and not o[1] then
      o[1], o[2] = true, o[3]
      ganar((yoNivel * 5 + 45) * o[3]) -- (matar lo que pide)
    end
    if not o[1] then todas = false end
  end
  e.lista = todas
  FIRE_EVENT("QUEST_LOG_UPDATE")
  return true
end
local function entregar(q)
  log[q] = nil
  hechas[q] = true
  ganar((AD.Mision(q) or {}).xp or 0)
  FIRE_EVENT("QUEST_TURNED_IN", q, 0, 0)
  FIRE_EVENT("QUEST_LOG_UPDATE")
end
-- -> true si hizo algo con la meta j del paso i
local function obrar(i, j, o)
  local t, q = o.tipo, o.mision
  if t == "aceptar" then
    if o.estado == "pendiente" and o.motivo == "nivel" then subir((AD.Mision(q) or {}).min or yoNivel + 1) return true end
    if o.estado ~= "abierta" then return false end
    tomar(q)
  elseif t == "hacer" then
    return hacer(q, o.partes)
  elseif t == "entregar" then
    if not log[q] then return false end
    if not log[q].lista then hacer(q) end
    entregar(q)
  elseif t == "piedra" then
    if o.fijar then FIRE_EVENT("HEARTHSTONE_BOUND") else FIRE_EVENT("UNIT_SPELLCAST_SUCCEEDED", "player", "x", 8690) end
  elseif t == "entrenar" then
    FIRE_EVENT("TRAINER_SHOW") FIRE_EVENT("TRAINER_CLOSED")
  elseif t == "comprar" then
    bolsa[o.objeto] = (bolsa[o.objeto] or 0) + (o.cuantos or 1)
    FIRE_EVENT("BAG_UPDATE_DELAYED")
  elseif t == "subir" then
    subir(o.nivel or yoNivel + 1)
  elseif t == "ir" or t == "barco" or t == "volar" then
    P.RevisarLlegada()
  else
    return false
  end
  return true
end

---------------------------------------------------------------------------
-- Una meta: a dónde lleva la flecha y si llegas
---------------------------------------------------------------------------
local function metaAhora()
  local i, v = G.PasoVivo()
  if not (i and v) then return nil end
  local j = v.flecha or v.actual
  if not (j and v.objetivos[j]) then return i end
  return i, j, v.objetivos[j]
end
local function destinoFlecha()
  local c, wx, wy = V.MundoDestino()
  return c, wx, wy
end
local function lejos(a, b, x, y) return sqrt((a - x) ^ 2 + (b - y) ^ 2) end

local r -- el informe
local function anotar(lista, ...) lista[#lista + 1] = format(...) end

-- Camina detrás de la flecha hasta llegar (o hasta `tope` s). -> lo medido de esa caminata
local function caminata(nombre, tope)
  local x = { andado = 0, brincos = 0, vueltas = 0, lugares = {}, red = 0 }
  local px, py = cam.x, cam.y
  local i0, j0 = metaAhora()
  local ultimo
  cam:Medir()
  local op = {
    alCuadro = function(c)
      x.andado = x.andado + lejos(px, py, c.x, c.y)
      px, py = c.x, c.y
    end,
    muestra = function(c, est, yd, _, fc)
      local dc, wx, wy = destinoFlecha()
      local i, j = metaAhora()
      if dc and i == i0 and j == j0 then
        local k = format("%d:%.0f:%.0f", dc, wx / 5, wy / 5)
        if ultimo and k ~= ultimo then
          x.brincos = x.brincos + 1
          if x.lugares[k] then x.vueltas = x.vueltas + 1 end
        end
        x.lugares[k] = true
        ultimo = k
      end
      if not x.largo and fc and fc.fuente == "senderos" and type(yd) == "number" then x.largo, x.largoEn = yd, x.andado end
      if fc and fc.fuente == "red" then x.red = x.red + 0.1 end
      x.est = est
    end }
  -- (de 2 en 2 s: cuando la flecha ya dijo cuánto falta por su camino, ese es el tope)
  while not x.llego and cam.t < (x.largo and (x.largo * 1.6 / VEL_PIE + 25) or tope) do
    x.llego = cam:Andar(2, "flecha", op)
    if x.est == "instruction" then break end
  end
  x.seg = cam.t
  x.m = cam.m
  return x
end

local function jugar(def, metas)
  r = { raza = def[1], metas = 0, saltos = 0, sinFlecha = {}, noLlega = {}, rodeos = {}, largos = {}, brinca = {}, red = {}, atras = {}, yd = 0, seg = 0 }
  local id = empezar(def)
  if not id then r.sinGuia = true return r end
  local quietas, nulas = 0, 0
  while r.metas < metas and quietas < 6 do
    evaluar()
    local i, j, o = metaAhora()
    if not i then break end
    if not o then
      -- (una meta que espera: se sube de nivel o se omite, no es de caminar)
      G.Omitir(i) quietas = quietas + 1
    else
      r.metas = r.metas + 1
      local nombre = format("%s paso %d %s %s", id, i, tostring(o.tipo), tostring(o.mision or o.nivel or o.nodo or ""))
      local w = o.mundo
      if w and w.c and (w.c ~= cam.c or lejos(w.wx, w.wy, cam.x, cam.y) > TOPE_CAMINAR) then
        r.saltos = r.saltos + 1
        PANTALLA_DE_CARGA(w.c, w.wx, w.wy)
        cam:Andar(2, "quieto")
      elseif w and w.c and lejos(w.wx, w.wy, cam.x, cam.y) > 12 then
        -- 1. la flecha va al lugar de esta meta a los 3 s o antes
        local t0, bien = NOW, false
        while NOW - t0 < 3 and not bien do
          cam:Andar(0.2, "quieto")
          local dc, wx, wy = destinoFlecha()
          local _, j2, o2 = metaAhora()
          local w2 = o2 and o2.mundo
          bien = dc and w2 and w2.c == dc and lejos(w2.wx, w2.wy, wx, wy) < 15 and j2 ~= nil
        end
        if not bien then
          local dc, wx, wy = destinoFlecha()
          anotar(r.sinFlecha, "%s: la flecha va a %s y la meta está en (%.0f, %.0f)", nombre,
            dc and format("(%.0f, %.0f)", wx, wy) or "ningún lado", w.wx, w.wy)
        end
        -- 2. siguiéndola llegas
        local recta = lejos(w.wx, w.wy, cam.x, cam.y)
        local desde = format("(%.0f, %.0f)", cam.x, cam.y)
        local x = caminata(nombre, recta / VEL_PIE * 3 + 25)
        local falta = lejos(w.wx, w.wy, cam.x, cam.y)
        r.yd, r.seg = r.yd + x.andado, r.seg + x.seg
        if DETALLE then
          print(format("RECORRIDO %s: desde %s, %.0f yd en recta, la flecha dijo %s; anduve %.0f yd en %.0f s, %s (%.0f yd) · brincos %d (ida y vuelta %d) · atrás %d/%d",
            nombre, desde, recta, x.largo and format("%.0f", x.largo) or "nada", x.andado, x.seg, tostring(x.est), falta, x.brincos, x.vueltas, x.m.atras, #x.m.errores))
        end
        local _, j3 = metaAhora()
        if not x.llego and falta > 12 and j3 == j then
          anotar(r.noLlega, "%s: desde %s, %.0f yd en recta; anduve %.0f yd en %.0f s y quedé a %.0f yd (%s)", nombre, desde, recta, x.andado, x.seg, falta, tostring(x.est))
        end
        if x.largo and x.llego and x.andado - x.largoEn > x.largo * 1.6 + 40 then
          anotar(r.rodeos, "%s: desde %s la flecha dijo %.0f yd y anduve %.0f", nombre, desde, x.largo, x.andado - x.largoEn)
        end
        if x.largo and x.largo > recta * 3 + 150 then
          anotar(r.largos, "%s: desde %s, %.0f yd en recta y la flecha dice %.0f", nombre, desde, recta, x.largo)
        end
        if x.vueltas > 0 then anotar(r.brinca, "%s: el destino fue y volvió %d veces (%d cambios)", nombre, x.vueltas, x.brincos) end
        if x.red > 0 then anotar(r.red, "%s: %.1f s por la red de los bots", nombre, x.red) end
        if #x.m.errores > 20 and x.m.atras > 0.2 * #x.m.errores then
          anotar(r.atras, "%s: desde %s, hacia atrás de su camino %d de %d", nombre, desde, x.m.atras, #x.m.errores)
        end
        -- (si no llegaste, el jugador va de un salto: la prueba sigue con lo demás)
        if falta > 25 then cam:Poner(w.c, w.wx, w.wy) cam:Andar(1, "quieto") end
      end
      -- 3. ahí hace lo suyo (la meta pudo cambiar al acercarte: la de ahora)
      evaluar()
      local i4, j4, o4 = metaAhora()
      local antes = i4 and format("%s:%s", i4, tostring(j4))
      local hizo = o4 and obrar(i4, j4, o4)
      evaluar()
      cam:Andar(0.6, "quieto")
      local i5, j5, o5 = metaAhora()
      if not hizo or (i5 and format("%s:%s", i5, tostring(j5)) == antes and o5 and o4 and o5.estado == o4.estado) then
        quietas = quietas + 1
        if i4 and j4 then G.OmitirMeta(i4, j4) evaluar() end
      else
        quietas = 0
      end
    end
  end
  return r
end

local function lista(t, n)
  local out = {}
  for k = 1, min(#t, n or 4) do out[k] = t[k] end
  return table.concat(out, "; ") .. (#t > (n or 4) and format(" (y %d más)", #t - (n or 4)) or "")
end

for _, def in ipairs(RAZAS) do
  if pedidas[def[1]] then
    PASO("1. " .. def[1] .. ": las primeras metas de su guía, caminando con la flecha", function()
      local x = jugar(def, METAS)
      REVISA(not x.sinGuia, def[1] .. ": no hay guía")
      print(format("PRUEBA: %s: %d metas, %.0f yd caminadas en %.0f s de juego, %d saltos; sin flecha %d, no llega %d, rodeos %d, largos %d, brinca %d, red %d, atrás %d",
        x.raza, x.metas, x.yd, x.seg, x.saltos, #x.sinFlecha, #x.noLlega, #x.rodeos, #x.largos, #x.brinca, #x.red, #x.atras))
      REVISA(x.metas >= min(METAS, 8), format("%s: solo se jugaron %d metas", x.raza, x.metas))
      REVISA(#x.sinFlecha == 0, x.raza .. ": la flecha no va a la meta de ahora: " .. lista(x.sinFlecha))
      REVISA(#x.noLlega == 0, x.raza .. ": siguiendo la flecha no llegas: " .. lista(x.noLlega))
      REVISA(#x.rodeos == 0, x.raza .. ": la flecha da vueltas: " .. lista(x.rodeos))
      -- (solo se dice: más de 3 veces la recta + 150 yd puede ser el terreno de verdad; sin alturas el banco no lo sabe)
      if #x.largos > 0 then print("PRUEBA: " .. x.raza .. ", caminos muy largos para su recta (a revisar en el juego): " .. lista(x.largos)) end
      REVISA(#x.brinca == 0, x.raza .. ": la flecha brinca entre dos lugares: " .. lista(x.brinca))
      REVISA(#x.red == 0, x.raza .. ": la red de los bots: " .. lista(x.red))
      REVISA(#x.atras == 0, x.raza .. ": la flecha apunta hacia atrás de su camino: " .. lista(x.atras))
    end)
  end
end

PASO("el ratón sigue siendo del jugador", function() RATON_LIMPIO("al final") end)
PRUEBA_FIN("1.5.9 recorrido")
