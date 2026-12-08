-- Prueba de la 1.5.9b (seguimiento): diez jugadores a media guía.
--
-- Toxic, nivel 35 en Costasur: su guía 30-40 lo mandaba a Forjaz a nada («Vuela al punto marcado»), a las misiones de
-- nivel 30 del principio y de una zona a otra casi en cada meta. Aquí, jugadores de nivel 12, 22, 35, 47 y 55 de los dos
-- bandos abren la guía de su nivel donde estaría alguien de ese nivel, con las misiones de antes hechas a medias (7 de
-- cada 10) y unas cuantas en su registro, y hacen 40 metas siguiendo la flecha. Se cuenta:
--   viaje       metas que solo son viajar (volar, barco, piedra, ir): ninguna
--   imposible   metas que no se pueden hacer (entregar lo que no llevas, tomar lo que aún no se puede): ninguna
--   gris        metas de una misión que ya es gris (entregar una lista no cuenta): ninguna
--   zonas       cambios de zona por cada 10 metas
--   baja        veces que el avance baja solo: ninguna
-- Falla con HEAD: el paso de ahora es el primero que falta de la lista.
-- SEG_VER=1 enseña cada meta. SEG_SOLO=A35 corre solo uno.
PRUEBA_AREA("1.5.9b seguimiento: jugadores")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local G = rawget(_G, "AlfaGuia")
local P = G._p
local AD = AlfaDatos
local format, floor, max, sqrt = string.format, math.floor, math.max, math.sqrt
local VER = os.getenv("SEG_VER")
local SOLO = os.getenv("SEG_SOLO")
local METAS = 40

AD.Cargar()
local cargar = (rawget(_G, "C_AddOns") and C_AddOns.LoadAddOn) or LoadAddOn
cargar("Alfa_Guias")
if N.Viaje and N.Viaje.Cargar then N.Viaje.Cargar() end

-- (bando y nivel, raza, id, primera guía, dónde está: pueblos de verdad)
local JUGADORES = {
  { "A12", "Human", 1, "Alliance", "a/humano/1", 0, -10628, 1037 },   -- Colina del Centinela
  { "A22", "Human", 1, "Alliance", "a/humano/1", 0, -9435, -2234 },   -- Villa del Lago
  { "A35", "Human", 1, "Alliance", "a/humano/1", 0, -801, -530 },     -- Costasur
  { "A47", "NightElf", 4, "Alliance", "a/elfo/1", 1, -7157, -3841 },  -- Gadgetzan
  { "A55", "Dwarf", 3, "Alliance", "a/enano/1", 0, 932, -1430 },      -- Campamento del Orvallo
  { "H12", "Orc", 2, "Horde", "h/orco/1", 1, -441, -2596 },           -- El Cruce
  { "H22", "Tauren", 6, "Horde", "h/tauren/1", 1, -2353, -1922 },     -- Campamento Taurajo
  { "H35", "Troll", 8, "Horde", "h/trol/1", 0, -12411, 151 },         -- Grom'gol
  { "H47", "Orc", 2, "Horde", "h/orco/1", 1, -7157, -3841 },          -- Gadgetzan
  { "H55", "Scourge", 5, "Horde", "h/nomuerto/1", 0, 1712, -730 },    -- El Baluarte
}

---------------------------------------------------------------------------
-- El mundo simulado
---------------------------------------------------------------------------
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

-- -> viaje, imposibles, grises, zonas, baja, texto
local function jugar(def)
  local clave = def[1]
  raza, razaId, faccion = def[2], def[3], def[4]
  nivel, X = tonumber(clave:sub(2)), 0
  yo.c, yo.wx, yo.wy = def[6], def[7], def[8]
  for k in pairs(log) do log[k] = nil end
  for k in pairs(hechas) do hechas[k] = nil end
  for k in pairs(bolsa) do bolsa[k] = nil end
  AlfaCharDB = {}
  P.Olvidar() P.OlvidarParaTi() P.OlvidarCompletas() P.OlvidarEntrenadores()
  -- su guía: la de su nivel en la cadena de su raza
  local id, historia = def[5], {}
  while true do
    local f = G.Ficha(id)
    if not f or (f.hasta or 0) > nivel or not (f.siguiente and f.siguiente[1]) then break end
    historia[#historia + 1] = id
    id = f.siguiente[1]
  end
  REVISA(G.Ficha(id) ~= nil, clave .. ": no hay guía " .. tostring(id))
  if not G.Ficha(id) then return nil end
  semilla = nivel * 7919 + #clave
  for _, h in ipairs(historia) do
    P.Cargar(h)
    for _, p in ipairs(P.Pasos(h) or {}) do
      for _, o in ipairs(p.objetivos) do if o.tipo == "aceptar" and puede(o.mision) and azar() < 0.7 then hechas[o.mision] = true end end
    end
  end
  -- y en su registro, unas cuantas de la guía de ahora (dos ya listas)
  P.Cargar(id)
  local n = 0
  for _, p in ipairs(P.Pasos(id) or {}) do
    for _, o in ipairs(p.objetivos) do
      if o.tipo == "aceptar" and n < 6 and puede(o.mision) and not hechas[o.mision] and not log[o.mision] and azar() < 0.15 then
        n = n + 1
        tomar(o.mision, n <= 2)
      end
    end
  end
  -- (conoce los vuelos de su continente, como cualquiera de su nivel)
  local con = {}
  for _, nd in ipairs(N.Viaje and N.Viaje.NodosPorAprender and N.Viaje.NodosPorAprender(yo.c, {}) or {}) do con[nd.id] = true end
  AlfaCharDB.alfaViaje = { conocidos = con }
  REVISA(G.Abrir(id), clave .. ": no abre " .. id)
  evaluar()
  local r = { viaje = 0, imposible = 0, gris = 0, zonas = 0, baja = 0, yd = 0, vuelve = 0, metas = 0, saltos = 0 }
  local zona, pct, antes, vistas = nil, 0, nil, {}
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
        ganar((m and m.xp or 500) * 0.7) -- (lo que matas para hacerla)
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
      if not (tipo == "ir" and o.pnj) then r.viaje = r.viaje + 1 end -- (el maestro de vuelo que te falta sí enseña algo)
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
      pct = 0 -- (lo omitió el jugador)
    end
  end
  return r, id
end

local suma = { viaje = 0, imposible = 0, gris = 0, zonas = 0, baja = 0, metas = 0, yd = 0 }
for _, def in ipairs(JUGADORES) do
  if not SOLO or SOLO == def[1] then
    PASO("a media guía: " .. def[1], function()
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

PRUEBA_FIN()
