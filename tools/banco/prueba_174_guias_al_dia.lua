-- Prueba de la 1.7.4: Guías al día (punto 5: «si vas a media guía, sigues donde ibas»).
--
-- Las guías 1-60 se piensan de nuevo con los datos y el mapa a pie de hoy. Quien ya iba a media guía no debe perder
-- nada: su pestaña sigue, lo que hizo en el juego sigue hecho y lo que omitió sigue omitido.
--   1. Lo omitido se hereda aunque el paso cambie de forma: va por la clave de cada paso (lo que hace); si un paso que
--      omitiste ya no existe así, lo que hacía con misiones (aceptar, hacer, entregar) pasa a los pasos que hoy lo
--      hagan. Ir, volar o la piedra se repiten en una ruta: esos solo con su misma clave. (Falla con HEAD.)
--   2. Diez jugadores a media guía con lo hecho siguiendo las guías de la 1.7.3 (tools/banco/referencia/guias173.lua,
--      de tools/guias_antes.py) abren las de hoy desde su pestaña de antes (y su «g.va» de antes) y hacen 40 metas:
--      nada de viajar porque sí, nada imposible ni gris, el avance no baja y pocos cambios de zona (como 1.5.9b).
-- SEG_VER=1 enseña cada meta. SEG_SOLO=A35 corre solo uno.
PRUEBA_AREA("1.7.4 Guías al día")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local G = rawget(_G, "AlfaGuia")
local P = G._p
local AD = AlfaDatos
local format, floor, max, sqrt = string.format, math.floor, math.max, math.sqrt
local VER = os.getenv("SEG_VER")
local SOLO = os.getenv("SEG_SOLO")
local METAS = 40

---------------------------------------------------------------------------
-- 1. Lo omitido, con otra forma de los pasos
---------------------------------------------------------------------------
local ANTES = table.concat({ "Z1429 1", "A783@823 A7@197", "H7", "E783@197 E7@197 A15@197", "V2", "V5 A20@197", "I=0,-9000,300" }, "\n")
local AHORA = table.concat({ "Z1429 1", "A783@823", "A7@197 A33@196", "H7", "E783@197 E7@197", "A15@197 A18@197", "V2",
  "V5", "A20@197", "I=0,-9000,300" }, "\n")
local function registrar(pasos, id)
  return G.Registrar({ id = id or "a/prueba/1", esquema = 1, faccion = "A", niveles = { 1, 10 }, zona = 1429, categoria = "prueba",
    titulo = "Prueba 1.7.4", pasos = pasos })
end
local function claveDe(lista, que)
  for _, s in ipairs(lista) do if s.clave:gsub("~%d+$", "") == que then return s.clave end end
end

PASO("lo omitido se hereda aunque el paso cambie de forma", function()
  AlfaCharDB = {}
  P.Olvidar()
  REVISA(registrar(ANTES), "no se registra la guía de antes")
  local antes = P.Pasos("a/prueba/1") or {}
  REVISA(#antes == 6, "la guía de antes no trae sus 6 pasos: " .. #antes)
  local g = P.DeGuia("a/prueba/1", true)
  -- el jugador omitió: el paso de aceptar dos misiones, la tercera meta de un paso (aceptar la 15), un vuelo, un
  -- vuelo con una misión y un ir a un lugar
  g.omitidos[claveDe(antes, "A783.A7")] = true
  g.omitidos[claveDe(antes, "E783.E7.A15") .. "#3"] = true
  g.omitidos[claveDe(antes, "V2")] = true
  g.omitidos[claveDe(antes, "V5.A20")] = true
  g.omitidos[claveDe(antes, "I0:-9000:300")] = true
  -- la versión nueva trae la guía rehecha (como al actualizar Alfa)
  REVISA(registrar(AHORA), "no se registra la guía rehecha")
  local ahora = P.Pasos("a/prueba/1") or {}
  REVISA(#ahora == 9, "la guía rehecha no trae sus 9 pasos: " .. #ahora)
  g = P.DeGuia("a/prueba/1")
  local function om(que, j)
    local k = claveDe(ahora, que)
    return k ~= nil and g.omitidos[j and (k .. "#" .. j) or k] == true
  end
  REVISA(om("A783"), "aceptar la 783 (lo omitiste) vuelve a salir en la guía rehecha")
  REVISA(om("A7.A33", 1), "aceptar la 7 (lo omitiste) vuelve a salir en la guía rehecha")
  REVISA(not om("A7.A33") and not om("A7.A33", 2), "aceptar la 33 sale omitida y nunca la omitiste")
  REVISA(om("A15.A18", 1), "aceptar la 15 (la omitiste) vuelve a salir en la guía rehecha")
  REVISA(not om("A15.A18", 2), "aceptar la 18 sale omitida y nunca la omitiste")
  REVISA(om("A20"), "aceptar la 20 (lo omitiste junto con un vuelo) vuelve a salir")
  REVISA(not om("V5"), "un vuelo sale omitido porque omitiste otro paso que también volaba ahí")
  REVISA(not om("H7") and not om("E783.E7"), "hacer o entregar sale omitido y nunca lo omitiste")
  REVISA(om("V2") and om("I0:-9000:300"), "un paso igual al de antes perdió lo omitido")
  -- y lo de antes, ya pasado, no se queda guardado de más
  local sobra = 0
  for k in pairs(g.omitidos) do
    local base = k:match("^(.-)#%d+$") or k
    if not claveDe(ahora, base:gsub("~%d+$", "")) then sobra = sobra + 1 end
  end
  REVISA(sobra == 0, sobra .. " omitidos de pasos que ya no existen siguen guardados")
  G.Quitar("a/prueba/1")
  -- una guía que Alfa arma al momento (no es de nivel) cambia de pasos a propósito: lo suyo se queda como está
  REVISA(registrar(ANTES, "mis-rutas/prueba174"), "no se registra la guía armada al momento")
  local a2 = P.Pasos("mis-rutas/prueba174") or {}
  local g2 = P.DeGuia("mis-rutas/prueba174", true)
  g2.omitidos[claveDe(a2, "A783.A7")] = true
  REVISA(registrar(AHORA, "mis-rutas/prueba174"), "no se registra otra vez la guía armada al momento")
  local b2 = P.Pasos("mis-rutas/prueba174") or {}
  REVISA(g2.omitidos[claveDe(b2, "A783")] == nil and g2.omitidos["A783.A7"] == true,
    "una guía armada al momento hereda lo omitido como si fuera de nivel")
  G.Quitar("mis-rutas/prueba174")
end)

---------------------------------------------------------------------------
-- 2. A media guía con lo hecho en las guías de la 1.7.3
---------------------------------------------------------------------------
local REF = dofile("tools/banco/referencia/guias173.lua")
AD.Cargar()
local cargar = (rawget(_G, "C_AddOns") and C_AddOns.LoadAddOn) or LoadAddOn
cargar("Alfa_Guias")
if N.Viaje and N.Viaje.Cargar then N.Viaje.Cargar() end

-- (bando y nivel, raza, id, cadena, dónde está: pueblos de verdad; los de prueba_159b)
local JUGADORES = {
  { "A12", "Human", 1, "Alliance", "a/humano", 0, -10628, 1037 },   -- Colina del Centinela
  { "A22", "Human", 1, "Alliance", "a/humano", 0, -9435, -2234 },   -- Villa del Lago
  { "A35", "Human", 1, "Alliance", "a/humano", 0, -801, -530 },     -- Costasur
  { "A47", "NightElf", 4, "Alliance", "a/elfo", 1, -7157, -3841 },  -- Gadgetzan
  { "A55", "Dwarf", 3, "Alliance", "a/enano", 0, 932, -1430 },      -- Campamento del Orvallo
  { "H12", "Orc", 2, "Horde", "h/orco", 1, -441, -2596 },           -- El Cruce
  { "H22", "Tauren", 6, "Horde", "h/tauren", 1, -2353, -1922 },     -- Campamento Taurajo
  { "H35", "Troll", 8, "Horde", "h/trol", 0, -12411, 151 },         -- Grom'gol
  { "H47", "Orc", 2, "Horde", "h/orco", 1, -7157, -3841 },          -- Gadgetzan
  { "H55", "Scourge", 5, "Horde", "h/nomuerto", 0, 1712, -730 },    -- El Baluarte
}

-- El mundo simulado (el de prueba_159b_seguimiento_jugadores.lua)
local yo, raza, razaId, faccion, nivel, X = { c = 0, wx = 0, wy = 0 }, "Human", 1, "Alliance", 1, 0
local Cl = N.Cliente
Cl.PosicionJugador = function() return yo.c, yo.wx, yo.wy end
Cl.EnInstancia = function() return false end
Cl.EnVuelo = function() return false end
local bolsa = {}
Cl.CuantosObjetos = function(id) return bolsa[id] or 0 end
UnitRace = function() return raza, raza, razaId end
UnitClass = function() return "Guerrero", "WARRIOR", 1 end
UnitFactionGroup = function() return faccion, faccion end
UnitLevel = function() return nivel end
UnitEffectiveLevel = UnitLevel
InCombatLockdown = function() return false end
local log, hechas = {}, {}
local QL = C_QuestLog
QL.IsQuestFlaggedCompleted = function(q) return hechas[q] == true end
QL.GetAllCompletedQuestIDs = function() local l = {} for q in pairs(hechas) do l[#l + 1] = q end return l end
QL.IsOnQuest = function(q) return log[q] ~= nil end
QL.ReadyForTurnIn = function(q) return log[q] ~= nil and log[q].lista == true end
QL.IsComplete = QL.ReadyForTurnIn
QL.GetQuestObjectives = function(q)
  local out = {}
  for i, o in ipairs(log[q] and log[q].objs or {}) do out[i] = { text = "obj " .. i, type = "monster", finished = o[1], numFulfilled = o[2], numRequired = o[3] } end
  return out
end
QL.GetTitleForQuestID = function(q) return "Mision " .. q end

local function gris(l) return AD.NivelGris(l) or 0 end
local function xpNivel(l) local x = NS_OF("Alfa_Rutas").XP return x and x.Nivel and x.Nivel(l) or 100000 end
local function ganar(xp)
  X = X + xp
  while nivel < 60 and X >= xpNivel(nivel) do
    X = X - xpNivel(nivel)
    nivel = nivel + 1
    FIRE_EVENT("PLAYER_LEVEL_UP", nivel)
  end
end
local function tomar(q, lista)
  local m = AD.Mision(q) or {}
  local objs = {}
  for k = 1, #(m.objetivos or {}) - 2, 3 do local n = max(1, m.objetivos[k + 2] or 1) objs[#objs + 1] = { lista or false, lista and n or 0, n } end
  log[q] = { objs = objs, lista = lista or #objs == 0 }
end
local function evaluar() P.OlvidarCompletas() P.Pedir(true) end

local semilla = 1
local function azar() semilla = (semilla * 1103515245 + 12345) % 2147483648 return semilla / 2147483648 end
local function puede(q)
  local m = AD.Mision(q)
  if not m then return true end
  for _, a in ipairs(m.antes or {}) do if a > 0 and not hechas[a] then return false end end
  for _, gr in ipairs(m.antesUna or {}) do
    local una = false
    for _, a in ipairs(gr) do if hechas[a] then una = true end end
    if not una then return false end
  end
  return (m.min or 1) <= nivel
end

-- lo que hizo con las guías de la 1.7.3: siete de cada diez misiones de lo que ya pasó, en el orden de la guía, y
-- unas cuantas de su guía de entonces en su registro (dos ya listas). -> la guía de entonces (su pestaña) y su g.va
local function historia(cadena)
  local r = REF[cadena]
  REVISA(r ~= nil, cadena .. ": no está en la referencia de la 1.7.3")
  if not r then return nil end
  local suya = r.guias[#r.guias][1]
  for _, g in ipairs(r.guias) do if g[2] <= nivel and nivel < g[3] then suya = g[1] break end end
  local enRegistro = 0
  for nv, _gi, qs in r.pasos:gmatch("(%d+):(%d+):([%d,]+)") do
    nv = tonumber(nv)
    for q in qs:gmatch("%d+") do
      q = tonumber(q)
      if nv < nivel then
        if puede(q) and azar() < 0.7 then hechas[q] = true end
      elseif nv <= nivel + 1 and enRegistro < 6 and puede(q) and not hechas[q] and not log[q] and azar() < 0.3 then
        enRegistro = enRegistro + 1
        tomar(q, enRegistro <= 2)
      end
    end
  end
  return suya, r.claves[suya]
end

-- -> viaje, imposibles, grises, zonas, baja, la guía que abrió
local function jugar(def)
  local clave = def[1]
  raza, razaId, faccion = def[2], def[3], def[4]
  nivel, X = tonumber(clave:sub(2)), 0
  yo.c, yo.wx, yo.wy = def[6], def[7], def[8]
  for k in pairs(log) do log[k] = nil end
  for k in pairs(hechas) do hechas[k] = nil end
  for k in pairs(bolsa) do bolsa[k] = nil end
  semilla = nivel * 7919 + #clave
  local id, va = historia(def[5])
  if not id then return nil end
  -- su pestaña de antes, con el paso al que se había comprometido entonces
  AlfaCharDB = { guia = { v = 1, pestanas = { id }, activa = 1, guias = { [id] = { va = va, omitidos = {}, marcas = {} } } } }
  P.Olvidar() P.OlvidarParaTi() P.OlvidarCompletas() P.OlvidarEntrenadores()
  REVISA(G.Ficha(id) ~= nil, clave .. ": la guía " .. id .. " de su pestaña ya no existe")
  if not G.Ficha(id) then return nil end
  local con = {}
  for _, nd in ipairs(N.Viaje and N.Viaje.NodosPorAprender and N.Viaje.NodosPorAprender(yo.c, {}) or {}) do con[nd.id] = true end
  AlfaCharDB.alfaViaje = { conocidos = con }
  REVISA(G.Abrir(id), clave .. ": no abre " .. id)
  evaluar()
  local r = { viaje = 0, imposible = 0, gris = 0, zonas = 0, baja = 0, yd = 0, metas = 0 }
  local zona, pct = nil, 0
  for k = 1, METAS do
    evaluar()
    local i, v = G.PasoVivo()
    if not i then break end
    local h, t = G.Avance()
    local p = t > 0 and h / t or 0
    if p < pct - 1e-9 then r.baja = r.baja + 1 if VER then print(format("   BAJA de %.3f a %.3f (%d/%d)", pct, p, h, t)) end end
    pct = p
    r.metas = r.metas + 1
    local j = v.flecha or v.actual
    local o = j and v.objetivos[j]
    local w = o and o.mundo
    local z = v.seccion
    local d = w and w.c == yo.c and sqrt((w.wx - yo.wx) ^ 2 + (w.wy - yo.wy) ^ 2) or (w and 9999) or 0
    if zona and z ~= zona and d > 150 then r.zonas = r.zonas + 1 end
    zona = z
    r.yd = r.yd + d
    local q = o and o.mision
    local m = q and AD.Mision(q)
    if VER then
      print(format("%s META %d paso %d [%s %s] nivel misión %s (vas en %d), zona %s, %d yd, %d/%d", clave, k, i, o and o.tipo or "?",
        tostring(q or ""), tostring(m and m.nivel), nivel, tostring(v.seccion), floor(d), h, t))
    end
    if w and w.c then yo.c, yo.wx, yo.wy = w.c, w.wx, w.wy end
    local tipo = o and o.tipo
    if m and m.nivel and m.nivel <= gris(nivel) and (tipo == "aceptar" or (tipo == "hacer" and not log[q].lista)) then r.gris = r.gris + 1 end
    local hizo = false
    if tipo == "aceptar" then
      if o.estado == "abierta" then tomar(q) FIRE_EVENT("QUEST_ACCEPTED", q) hizo = true end
    elseif tipo == "hacer" then
      if log[q] then
        for _, x in ipairs(log[q].objs) do x[1], x[2] = true, x[3] end
        log[q].lista = true
        ganar((m and m.xp or 500) * 0.7)
        hizo = true
      end
    elseif tipo == "entregar" then
      if log[q] and log[q].lista then
        log[q], hechas[q] = nil, true
        FIRE_EVENT("QUEST_TURNED_IN", q, 0, 0)
        local dif = nivel - (m and m.nivel or nivel)
        ganar((m and m.xp or 500) * (dif <= 5 and 1 or ({ [6] = 0.8, [7] = 0.6, [8] = 0.4, [9] = 0.2 })[dif] or 0.1))
        hizo = true
      end
    elseif tipo == "subir" then
      ganar(xpNivel(nivel) - X + 1)
      hizo = true
    elseif tipo == "volar" or tipo == "barco" or tipo == "piedra" or tipo == "ir" then
      if not (tipo == "ir" and o.pnj) then r.viaje = r.viaje + 1 end
      if tipo == "piedra" and o.fijar then r.viaje = r.viaje - 1 end
      P.RevisarLlegada()
      evaluar()
      if G.PasoVivo() == i then G.MarcarMeta(i, j, true) end
      hizo = true
    elseif o then
      if tipo == "comprar" then bolsa[o.objeto] = (bolsa[o.objeto] or 0) + (o.cuantos or 1) end
      G.MarcarMeta(i, j, true)
      hizo = true
    end
    if not hizo then
      r.imposible = r.imposible + 1
      if VER then print("   IMPOSIBLE: " .. tostring(o and o.estado) .. " " .. tostring(o and o.motivo)) end
      G.Omitir(i)
      pct = 0
    end
  end
  return r, id
end

local suma = { viaje = 0, imposible = 0, gris = 0, zonas = 0, baja = 0, metas = 0, yd = 0 }
for _, def in ipairs(JUGADORES) do
  if not SOLO or SOLO == def[1] then
    PASO("a media guía desde la 1.7.3: " .. def[1], function()
      local r, id = jugar(def)
      if not r then return end
      for k in pairs(suma) do suma[k] = suma[k] + r[k] end
      print(format("%s %s: %d metas, llega a nivel %d; viaje %d, imposibles %d, grises %d, cambios de zona %d (%.1f por cada 10), baja %d, %.1f km",
        def[1], id, r.metas, nivel, r.viaje, r.imposible, r.gris, r.zonas, 10 * r.zonas / max(1, r.metas), r.baja, r.yd * 0.0009144))
      REVISA(r.metas >= METAS / 2, def[1] .. ": se quedó sin nada que hacer en " .. r.metas .. " metas")
      REVISA(r.viaje == 0, def[1] .. ": " .. r.viaje .. " metas que solo son viajar")
      REVISA(r.imposible == 0, def[1] .. ": " .. r.imposible .. " metas que no se pueden hacer")
      REVISA(r.gris == 0, def[1] .. ": " .. r.gris .. " metas de misiones grises")
      REVISA(r.baja == 0, def[1] .. ": el avance bajó solo " .. r.baja .. " veces")
      REVISA(10 * r.zonas / max(1, r.metas) <= 3, def[1] .. ": cambia de zona " .. r.zonas .. " veces en " .. r.metas .. " metas")
    end)
  end
end
print(format("TODOS: %d metas; viaje %d, imposibles %d, grises %d, cambios de zona %d (%.1f por cada 10), baja %d, %.0f km",
  suma.metas, suma.viaje, suma.imposible, suma.gris, suma.zonas, 10 * suma.zonas / max(1, suma.metas), suma.baja, suma.yd * 0.0009144))

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
