-- Prueba de la 1.5.0 (oleada 2, guías propias): un jugador de cada raza sube del 1 al 60
-- siguiendo las guías que genera tools/guias.py (src/Alfa_Guias + Alfa_Guias_<Facción>_<tramo>).
--
-- Es la puerta de la 1.5.0 (docs/PLAN-1.4.7-1.5.0.md): «Polestar se borra solo si pasa
-- en todas las razas». Un jugador sintético por raza maneja AlfaGuia de verdad (el motor
-- propio: Motor.lua, MotorPasos.lua, MotorFlecha.lua) con un registro de misiones
-- simulado (C_QuestLog): acepta, hace y entrega lo que pide el paso de ahora; sube de
-- nivel con la experiencia de cada misión (la de AlfaDatos, con el castigo por
-- diferencia de nivel) y de lo que mata para sus objetivos; viaja (se mueve al lugar
-- que da el motor: AlfaDatos, AlfaViaje); fija y usa su piedra, entrena, compra y caza
-- cuando el paso dice «Llega a nivel N». Por raza dice: nivel al que llega, pasos,
-- pasos atorados (uno que nunca se cumple), misiones fuera de su nivel, previas que
-- faltan, viaje y cuánto de la experiencia salió de cazar.
--
-- Falla si una raza no llega al 60, si un paso se atora, si una misión se toma bajo su
-- nivel mínimo o sin sus previas, si cazar pasa del 35 % de la experiencia o si cruza de
-- continente más de 14 veces (los topes de tools/guias.py).
-- Falla con HEAD: no hay guías generadas (ni Alfa_Guias ni AlfaGuia).
-- Solo unas razas: BANCO_RAZAS=Human,Orc (de fábrica, todas). Otra clase: BANCO_CLASE=8 (de fábrica, guerrero).
-- 1.7.2 (17): JUGADOR_INFORME (una tabla global, si existe) recibe el informe de cada raza, con los niveles en que pasó junto
-- a su instructor y en los que la guía lo mandó a entrenar (prueba_172_entrenar.lua).
PRUEBA_AREA("1.5.0 guias: jugador 1-60")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local G = rawget(_G, "AlfaGuia")
local format, floor, ceil, min, max, sqrt = string.format, math.floor, math.ceil, math.min, math.max, math.sqrt

local GRIND_TOPE = 0.35   -- (tools/guias.py GRIND_TOPE) lo más que puede salir de cazar
local CRUCES_TOPE = 14    -- (TOPE_CRUCES) cambios de continente por ruta
-- La experiencia para pasar de cada nivel (player_xp_for_level de las bases, igual en el juego clásico).
local XP_NIVEL = { 400, 900, 1400, 2100, 2800, 3600, 4500, 5400, 6500, 7600, 8800, 10100, 11400, 12900, 14400, 16000,
  17700, 19400, 21300, 23200, 25200, 27300, 29400, 31700, 34000, 36400, 38900, 41400, 44300, 47400, 50800, 54500, 58600,
  62800, 67100, 71600, 76100, 80800, 85700, 90700, 95800, 101000, 106300, 111800, 117500, 123200, 129100, 135100, 141200,
  147500, 153900, 160400, 167100, 173900, 180800, 187900, 195000, 202300, 209800 }
-- (raza, id del juego, facción, dónde empieza en el mundo: playercreateinfo; Skyborne: un pueblo de su facción)
local RAZAS = {
  { "Human", 1, "Alliance", 0, -8949.9, -132.5 }, { "Dwarf", 3, "Alliance", 0, -6240.3, 331.0 },
  { "Gnome", 7, "Alliance", 0, -6240.3, 331.0 }, { "NightElf", 4, "Alliance", 1, 10311.3, 831.5 },
  { "Orc", 2, "Horde", 1, -618.5, -4251.7 }, { "Troll", 8, "Horde", 1, -618.5, -4251.7 },
  { "Tauren", 6, "Horde", 1, -2917.6, -258.0 }, { "Scourge", 5, "Horde", 0, 1676.4, 1677.5 },
  -- Skyborne: su número de raza no está en las bases (12 aquí: ninguna máscara de raza lo incluye)
  { "Skyborne", 12, "Alliance", 0, -9465.6, 16.8 }, { "Skyborne", 12, "Horde", 1, -2366.7, -346.0 },
}
local CLASE = tonumber(os.getenv("BANCO_CLASE")) or 1 -- guerrero (todas las razas clásicas lo tienen)

PASO("existen el motor propio y las guías generadas", function()
  REVISA(type(G) == "table" and type(G.Catalogo) == "function", "no hay AlfaGuia")
end)
if type(G) ~= "table" then PRUEBA_FIN() return end
local P = G._p
local AD = rawget(_G, "AlfaDatos")
PASO("cargan los datos de Alfa y el catálogo de guías", function()
  REVISA(AD and AD.Cargar and AD.Cargar(), "no cargó Alfa_Datos")
  local CA = rawget(_G, "C_AddOns")
  local cargar = (CA and CA.LoadAddOn) or rawget(_G, "LoadAddOn")
  local ok = cargar and cargar("Alfa_Guias")
  REVISA(ok, "no se pudo cargar Alfa_Guias (el catálogo): corre tools/guias.py y tools/build.py")
  local n = 0
  for _, f in ipairs(G.Lista({ categoria = "nivel" })) do if f.paquete and f.paquete:find("^Alfa_Guias_") then n = n + 1 end end
  REVISA(n >= 9 * 5, "el catálogo trae " .. n .. " guías de nivel (esperaba al menos 45)")
end)

---------------------------------------------------------------------------
-- «Subir de nivel» ofrece la guía de tu raza y tu nivel (Biblioteca y Asistente usan AlfaGuia.Sugerencias)
---------------------------------------------------------------------------
local function sugerida(rz, rid, fac, nv)
  local vr, vf, vl = UnitRace, UnitFactionGroup, UnitLevel
  UnitRace = function() return rz, rz, rid end
  UnitFactionGroup = function() return fac, fac end
  UnitLevel = function() return nv end
  local s = G.Sugerencias(3)
  UnitRace, UnitFactionGroup, UnitLevel = vr, vf, vl
  return s
end
PASO("«Subir de nivel» sugiere la guía de tu raza y tu nivel", function()
  local s = sugerida("Human", 1, "Alliance", 1)
  REVISA(s[1] and s[1].id == "a/humano/1", "a un humano de nivel 1 no le sugiere a/humano/1: " .. tostring(s[1] and s[1].id))
  s = sugerida("Orc", 2, "Horde", 25)
  REVISA(s[1] and s[1].id:find("^h/orco/") and s[1].desde <= 25 and s[1].hasta >= 25,
    "a un orco de nivel 25 no le sugiere su guía de ese nivel: " .. tostring(s[1] and s[1].id))
  for _, f in ipairs(s) do REVISA(f.faccion == "H", "a un orco le sugiere una guía de la Alianza: " .. f.id) end
  s = sugerida("Skyborne", 12, "Horde", 10)
  REVISA(s[1] and s[1].id:find("^h/celeste/"), "a un Skyborne de la Horda no le sugiere su guía: " .. tostring(s[1] and s[1].id))
end)

PASO("una raza nueva (Skyborne) entra en las misiones de toda su facción, no en las de otra raza", function()
  local vr, vf = UnitRace, UnitFactionGroup
  UnitRace = function() return "Skyborne", "Skyborne", 12 end
  UnitFactionGroup = function() return "Alliance", "Alliance" end
  P.OlvidarParaTi() P.Pedir(true)
  if not G.Actual() then G.Abrir((G.Lista({ categoria = "nivel" })[1] or {}).id) P.Pedir(true) end
  REVISA(P.RazaParaTi and P.RazaParaTi(77) and P.RazaParaTi(255), "una máscara de toda la Alianza no vale para un Skyborne de la Alianza")
  REVISA(P.RazaParaTi and not P.RazaParaTi(178) and not P.RazaParaTi(1), "una máscara de la Horda o solo de humanos vale para un Skyborne de la Alianza")
  UnitRace, UnitFactionGroup = vr, vf
  P.OlvidarParaTi()
end)

---------------------------------------------------------------------------
-- El mundo simulado
---------------------------------------------------------------------------
local yo = { c = 0, wx = 0, wy = 0 }
local Cl = N.Cliente
Cl.PosicionJugador = function() return yo.c, yo.wx, yo.wy end
Cl.EnInstancia = function() return false end
Cl.EnVuelo = function() return false end
local bolsa = {}
Cl.CuantosObjetos = function(id) return bolsa[id] or 0 end
local raza, razaId, faccion, nivel, X = "Human", 1, "Alliance", 1, 0
UnitRace = function() return raza, raza, razaId end
UnitClass = function() return "Guerrero", ({ [2] = "PALADIN", [3] = "HUNTER", [4] = "ROGUE", [5] = "PRIEST", [7] = "SHAMAN", [8] = "MAGE", [9] = "WARLOCK", [11] = "DRUID" })[CLASE] or "WARRIOR", CLASE end
UnitFactionGroup = function() return faccion, faccion end
UnitLevel = function() return nivel end
UnitXP = function() return floor(X) end
UnitXPMax = function() return XP_NIVEL[nivel] or 0 end
InCombatLockdown = function() return false end
IsTradeskillTrainer = function() return false end

local log, hechas = {}, {}
local QL = C_QuestLog
QL.IsQuestFlaggedCompleted = function(q) return hechas[q] == true end
QL.GetAllCompletedQuestIDs = function() local l = {} for q in pairs(hechas) do l[#l + 1] = q end return l end
QL.IsOnQuest = function(q) return log[q] ~= nil end
QL.ReadyForTurnIn = function(q) return log[q] ~= nil and log[q].lista == true end
QL.IsComplete = QL.ReadyForTurnIn
QL.GetQuestObjectives = function(q)
  local m = log[q]
  if not m then return {} end
  local out = {}
  for i, o in ipairs(m.objs) do
    out[i] = { text = "obj " .. i, type = "monster", finished = o[1], numFulfilled = o[2], numRequired = o[3] }
  end
  return out
end
QL.GetTitleForQuestID = function(q) return "Mision " .. q end

---------------------------------------------------------------------------
-- Experiencia (las mismas reglas clásicas que tools/guias.py)
---------------------------------------------------------------------------
local function factor(L, qn)
  local d = L - (qn or L)
  if d <= 5 then return 1 end
  return ({ [6] = 0.8, [7] = 0.6, [8] = 0.4, [9] = 0.2 })[d] or 0.1
end
local function gris(L)
  if L <= 5 then return 0 end
  if L <= 39 then return L - floor(L / 10) - 5 end
  if L <= 59 then return L - floor(L / 5) - 1 end
  return L - 9
end
local ZD = { { 7, 5 }, { 9, 6 }, { 11, 7 }, { 15, 8 }, { 19, 9 }, { 29, 11 }, { 39, 12 }, { 44, 13 }, { 49, 14 }, { 54, 15 }, { 59, 16 } }
local function cero(L) for _, z in ipairs(ZD) do if L <= z[1] then return z[2] end end return 17 end
local function xpMuerte(L, M)
  M = floor(M + 0.5)
  if M >= L then return (L * 5 + 45) * (1 + 0.05 * min(M - L, 4)) end
  if M <= gris(L) then return 0 end
  return (L * 5 + 45) * (1 - (L - M) / cero(L))
end
local function nivelPnj(id)
  local i = AD.Info(id)
  if not i then return nivel end
  return ((i.nivelMin or nivel) + (i.nivelMax or nivel)) / 2
end

local r -- el informe de la raza de ahora
local function ganar(xp, de)
  r[de] = r[de] + xp
  X = X + xp
  local subio = false
  while nivel < 60 and X >= XP_NIVEL[nivel] do
    X = X - XP_NIVEL[nivel]
    nivel = nivel + 1
    subio = true
  end
  if subio then FIRE_EVENT("PLAYER_LEVEL_UP", nivel) end
end

-- lo que hay que matar para cumplir el objetivo k de una misión: nivel, cuántos
local function muertes(m, k)
  local lst = m.objetivos or {}
  local t, id, n = lst[3 * k - 2], lst[3 * k - 1], lst[3 * k]
  n = max(1, n or 1)
  if t == 1 then return nivelPnj(id), n end
  if t == 2 then
    local f = AD.Fuentes(id)
    local mejor, nv, cuenta = nil, 0, 0
    for _, s in ipairs(f and f.pnj or {}) do
      local i = AD.Info(s.id)
      if i and (i.rango or 0) == 0 and (s.pct or 0) >= 5 and (not mejor or s.pct > mejor) then mejor = s.pct end
    end
    if not mejor then return nil end
    for _, s in ipairs(f.pnj) do
      local i = AD.Info(s.id)
      if i and (i.rango or 0) == 0 and (s.pct or 0) >= mejor * 0.5 then nv, cuenta = nv + nivelPnj(s.id), cuenta + 1 end
    end
    return nv / max(1, cuenta), min(5 * n, ceil(n / (mejor / 100)))
  end
  return nil
end

---------------------------------------------------------------------------
-- Moverse (el viaje se suma: a pie en el mismo continente, un cruce entre continentes)
---------------------------------------------------------------------------
local function ir(c, wx, wy, volando)
  -- (1.5.9: solo los continentes cuentan como cruce; entrar a una mazmorra por un objeto -el tubo de
  -- bronce de la misión 174, en las Minas- no es cambiar de continente)
  if not (c and wx and wy) or (c ~= yo.c and c ~= 0 and c ~= 1 and c ~= 2991) then return end
  if volando then
    r.vuelo = r.vuelo + sqrt((wx - yo.wx) ^ 2 + (wy - yo.wy) ^ 2)
  elseif c == yo.c then
    local dx, dy = wx - yo.wx, wy - yo.wy
    r.viaje = r.viaje + sqrt(dx * dx + dy * dy)
  else
    r.cruces = r.cruces + 1
  end
  yo.c, yo.wx, yo.wy = c, wx, wy
end
local function irA(o, volando)
  local p = o.mundo or P.Lugar(o, yo.c, yo.wx, yo.wy)
  if os.getenv("BANCO_CRUCES") and p and p.c and p.c ~= yo.c then print("   CRUCE", nivel, o.tipo, o.mision or o.transporte or "", tostring((G.Actual() or {}).id)) end
  -- 1.7.6: BANCO_PASOS=55 dice cada paso desde ese nivel (nivel, qué, misión, continente de antes y de después, zona)
  local desde = tonumber(os.getenv("BANCO_PASOS") or "")
  if desde and nivel >= desde then
    local _, v = G.PasoVivo()
    print("   PASO", nivel, o.tipo, o.mision or o.transporte or "", tostring(yo.c) .. ">" .. tostring(p and p.c), v and v.zona or "")
  end
  if p and p.c then ir(p.c, p.wx, p.wy, volando and p.c == yo.c) end
  return p
end
-- 1.5.8 (destinos): ¿la flecha lleva con un PNJ del otro bando? (el instructor de clase iba con uno de la
-- Horda desde 5 de 9 maestros de vuelo de la Alianza: docs/notas-1.5.8/analisis-coordenadas.md, C1)
local function revisarBando(o, p)
  local npc = (p and p.pnj) or o.pnj
  local i = type(npc) == "number" and npc > 0 and AD.Info(npc)
  local mio = faccion == "Alliance" and "A" or "H"
  -- (tomar o entregar: solo quien la da o la recibe en los datos; una criatura enemiga que suelta lo que
  -- empieza una misión —Ursangous en Vallefresno— sí es del otro bando, y se le mata)
  local habla = o.tipo == "entrenar" or o.tipo == "comprar"
  local m = not habla and o.mision and AD.Mision(o.mision)
  for _, x in ipairs(m and (o.tipo == "aceptar" and m.inicio or o.tipo == "entregar" and m.fin) or {}) do
    if x == npc then habla = true end
  end
  if i and i.lado and i.lado ~= mio and habla then
    local l = (o.tipo == "entrenar" or o.tipo == "comprar") and r.otroBando or r.otroBandoMision
    l[#l + 1] = format("%s %s -> %d", o.tipo, tostring(o.mision or o.objeto or ""), npc)
  end
  return p
end

local function evaluar() P.OlvidarCompletas() P.Pedir(true) end
-- 1.7.2 (17): ¿aquí pasa junto a un instructor de su clase? (en recta, de su bando)
local function mirarInstructor()
  for _, p in ipairs(r.instructores) do
    if p.c == yo.c and sqrt((p.wx - yo.wx) ^ 2 + (p.wy - yo.wy) ^ 2) <= 300 then r.junto[nivel - nivel % 2] = true return end
  end
end

local function tomar(q, i, o)
  local m = AD.Mision(q) or {}
  local objs = {}
  local lst = m.objetivos or {}
  for k = 1, #lst - 2, 3 do
    -- un objeto que no sale de ningún lado (lo da la misión u otra de la cadena): ya lo tienes
    local t, id = lst[k], lst[k + 1]
    local f = t == 2 and AD.Fuentes(id)
    local ya = t == 2 and not (f and (#f.pnj > 0 or #f.obj > 0 or #f.vende > 0))
    for _, e in ipairs(m.entregaObj or {}) do if t == 2 and e == id then ya = true end end
    local n = max(1, lst[k + 2] or 1)
    objs[#objs + 1] = { ya, ya and n or 0, n }
  end
  local todas = true
  for _, o in ipairs(objs) do if not o[1] then todas = false end end
  if (m.min or 1) > nivel then r.bajoNivel[#r.bajoNivel + 1] = format("%d (pide %d, vas en %d)", q, m.min, nivel) end
  if (m.nivel or 0) > nivel + 4 then r.fuera[#r.fuera + 1] = format("%d (nivel %d, vas en %d)", q, m.nivel, nivel) end
  log[q] = { objs = objs, lista = todas }
  r.tomadas = r.tomadas + 1
end

local function hacer(q, partes)
  local m = AD.Mision(q)
  local e = log[q]
  if not (m and e) then return false end
  local todas = true
  for k, o in ipairs(e.objs) do
    local pedida = not partes
    if partes then for _, n in ipairs(partes) do if n == k then pedida = true end end end
    if pedida and not o[1] then
      local nv, n = muertes(m, k)
      if nv then
        local xp = 0
        for _ = 1, n do xp = xp + xpMuerte(nivel, nv) end
        ganar(xp, "muertes")
      end
      o[1], o[2] = true, o[3]
    end
    if not o[1] then todas = false end
  end
  e.lista = todas
  return true
end

local function entregar(q)
  local m = AD.Mision(q) or {}
  log[q] = nil
  hechas[q] = true
  r.entregadas = r.entregadas + 1
  ganar((m.xp or 0) * factor(nivel, m.nivel), "mision")
  FIRE_EVENT("QUEST_TURNED_IN", q, 0, 0)
end

local function cazar(hasta)
  while nivel < hasta and nivel < 60 do
    ganar(XP_NIVEL[nivel] - X + 0.5, "caza")
  end
end

---------------------------------------------------------------------------
-- Un paso: hacer lo que pide su meta de ahora (o cualquier meta abierta)
---------------------------------------------------------------------------
local function atorar(i, j, por)
  r.atorados[#r.atorados + 1] = format("%s paso %d: %s", tostring((G.Actual() or {}).id), i, por)
  if j then G.OmitirMeta(i, j) else G.Omitir(i) end
end

-- Una meta por vuelta (lo de antes en el mismo paso puede abrir lo de después:
-- «E783 A7»); las que esperan, solo si no queda ninguna abierta.
local CON_LUGAR = { aceptar = true, hacer = true, entregar = true, ir = true, volar = true, barco = true, comprar = true }
local function trabajar(i, paso)
  local hizo = false
  local cual
  for j, o in ipairs(paso.objetivos) do
    if o.estado == "abierta" then cual = j break end
  end
  -- la meta de ahora tiene a dónde llevar la flecha (si no, el jugador no sabe a dónde ir)
  local o = cual and paso.objetivos[cual]
  if o and CON_LUGAR[o.tipo] and not o.mundo and not o.opcional and not (o.tipo == "volar" and o.nodo) then
    r.sinLugar[#r.sinLugar + 1] = format("%s paso %d: %s %s", tostring((G.Actual() or {}).id), i, o.tipo, tostring(o.mision or o.nodo or ""))
  end
  for j, o in ipairs(paso.objetivos) do
    local e, t, q = o.estado, o.tipo, o.mision
    if (cual and j == cual) or (not cual and e == "pendiente") then
      if t == "aceptar" then
        if e == "abierta" then
          revisarBando(o, irA(o)) tomar(q, i, o) hizo = true
        elseif o.motivo == "nivel" then
          local m = AD.Mision(q)
          r.bajoNivel[#r.bajoNivel + 1] = format("%d (pide %d, la guía llega en %d)", q, m and m.min or 0, nivel)
          cazar(m and m.min or nivel + 1) hizo = true
        elseif o.motivo == "previas" then
          local m = AD.Mision(q) or {}
          local faltan = {}
          for _, a in ipairs(m.antes or {}) do if not hechas[a] then faltan[#faltan + 1] = a end end
          r.previas[#r.previas + 1] = format("%d sin %s", q, table.concat(faltan, ","))
          atorar(i, j, "aceptar " .. q .. " sin sus previas") hizo = true
        end
      elseif t == "hacer" then
        if log[q] then
          irA(o)
          hizo = hacer(q, o.partes) or hizo
        elseif e == "pendiente" and not hechas[q] then
          atorar(i, j, "hacer " .. q .. " sin tenerla") hizo = true
        end
      elseif t == "entregar" then
        if log[q] and log[q].lista then
          revisarBando(o, irA(o)) entregar(q) hizo = true
        elseif log[q] then
          -- (sin un paso de hacer antes: la guía la deja sin terminar)
          if not o.opcional then r.sinHacer[#r.sinHacer + 1] = tostring(q) end
          hacer(q) hizo = true
        elseif not hechas[q] then
          atorar(i, j, "entregar " .. q .. " sin tenerla") hizo = true
        end
      elseif t == "ir" or t == "barco" or t == "volar" then
        local p = irA(o, t == "volar")
        if not p and t == "volar" then
          local nd = N.Viaje and N.Viaje.Nodo and N.Viaje.Nodo(o.nodo)
          if nd then ir(nd.c, nd.wx, nd.wy) end
        end
        if t == "volar" then r.vuelos = r.vuelos + 1 end
        P.RevisarLlegada()
        hizo = true
      elseif t == "piedra" then
        if o.fijar then
          r.hogar = { yo.c, yo.wx, yo.wy }
          FIRE_EVENT("HEARTHSTONE_BOUND")
        else
          if r.hogar then yo.c, yo.wx, yo.wy = r.hogar[1], r.hogar[2], r.hogar[3] end
          r.piedras = r.piedras + 1
          FIRE_EVENT("UNIT_SPELLCAST_SUCCEEDED", "player", "x", 8690)
        end
        hizo = true
      elseif t == "entrenar" then
        revisarBando(o, irA(o))
        FIRE_EVENT("TRAINER_SHOW") FIRE_EVENT("TRAINER_CLOSED")
        if not o.oficio then r.entreno[nivel - nivel % 2] = (r.entreno[nivel - nivel % 2] or 0) + 1 end
        hizo = true
      elseif t == "comprar" then
        revisarBando(o, irA(o))
        bolsa[o.objeto] = (bolsa[o.objeto] or 0) + (o.cuantos or 1)
        FIRE_EVENT("BAG_UPDATE_DELAYED")
        hizo = true
      elseif t == "subir" then
        r.subir = r.subir + 1
        -- 1.7.5: un nivel a la vez, como en el juego: al subir, la guía vuelve a escoger (AlDia.lua) y lo que ya se
        -- puede tomar va antes que seguir cazando (hasta la 1.7.4 el banco cazaba de un jalón hasta el nivel del paso)
        cazar(math.min(o.nivel or nivel + 1, nivel + 1)) hizo = true
      end
      if hizo then return true end
    end
  end
  return hizo
end

---------------------------------------------------------------------------
-- Una raza, de la primera guía a la última
---------------------------------------------------------------------------
local function primera(rz, fac)
  local mejor
  for _, f in ipairs(G.Lista({ categoria = "nivel" })) do
    local fa = fac == "Alliance" and "A" or "H"
    if f.razas and f.razas[rz] and f.faccion == fa and f.paquete and f.paquete:find("^Alfa_Guias_") and (not mejor or (f.desde or 99) < (mejor.desde or 99)) then mejor = f end
  end
  return mejor and mejor.id
end

local function correr(def)
  raza, razaId, faccion = def[1], def[2], def[3]
  yo.c, yo.wx, yo.wy = def[4], def[5], def[6]
  nivel, X = 1, 0
  for k in pairs(log) do log[k] = nil end
  for k in pairs(hechas) do hechas[k] = nil end
  OLVIDAR_ENTREGADAS()
  for k in pairs(bolsa) do bolsa[k] = nil end
  r = { raza = raza .. "/" .. faccion, mision = 0, muertes = 0, caza = 0, viaje = 0, vuelo = 0, cruces = 0, pasos = 0, guias = 0, tomadas = 0,
    entregadas = 0, sinLugar = {}, atorados = {}, bajoNivel = {}, fuera = {}, previas = {}, sinHacer = {}, vuelos = 0, piedras = 0, subir = 0,
    otroBando = {}, otroBandoMision = {}, junto = {}, entreno = {}, instructores = {} } -- (1.5.8, destinos)
  for _, npc in ipairs(AD.Instructores(0, CLASE)) do
    local i = AD.Info(npc)
    if not i.lado or i.lado == (faccion == "Alliance" and "A" or "H") then
      for _, p in ipairs(AD.Mundo(npc)) do r.instructores[#r.instructores + 1] = p end
    end
  end
  AlfaCharDB = {}
  P.Olvidar() P.OlvidarParaTi() P.OlvidarCompletas() P.OlvidarEntrenadores()
  local id = primera(raza, faccion)
  if not id then r.sinGuia = true return r end
  local vistas = {}
  local t0 = os.clock()
  local vueltas, quietas, ultimo = 0, 0, nil
  while id and vueltas < 20000 do
    if not vistas[id] then
      vistas[id] = true
      r.guias = r.guias + 1
      local ok, por = G.Abrir(id)
      if not ok then r.atorados[#r.atorados + 1] = "no abre " .. id .. " (" .. tostring(por) .. ")" break end
    end
    evaluar()
    local i, paso = G.PasoVivo()
    if not i then
      local sig = G.Siguientes(id)
      id = sig and sig[1] or nil
    else
      vueltas = vueltas + 1
      if i ~= ultimo then r.pasos = r.pasos + 1 quietas = 0 ultimo = i end
      local hizo = trabajar(i, paso)
      mirarInstructor()
      evaluar()
      if G.PasoVivo() == i then
        -- (cada vuelta hace una meta: solo cuenta la que no hizo nada, o un paso que no acaba)
        quietas = quietas + (hizo and 0.05 or 1)
        if quietas >= 2 then
          local v = G.Vista(i)
          local partes = {}
          for _, o in ipairs(v and v.objetivos or {}) do partes[#partes + 1] = (o.tipo or "?") .. (o.mision or o.nodo or o.nivel or "") .. "=" .. tostring(o.estado) .. (o.motivo and ("/" .. o.motivo) or "") end
          if os.getenv("BANCO_DEPURAR") then
            for _, o in ipairs(v and v.objetivos or {}) do
              if o.mision then print("   DEP", o.tipo, o.mision, o.estado, log[o.mision] and tostring(log[o.mision].lista), hechas[o.mision], o.opcional, o.razas, o.clases) end
            end
          end
          atorar(i, nil, "no avanza: " .. table.concat(partes, " "))
          quietas = 0
        end
      end
    end
  end
  r.nivel = nivel
  r.segundos = os.clock() - t0
  return r
end

---------------------------------------------------------------------------
local pedidas
do
  local e = os and os.getenv and os.getenv("BANCO_RAZAS")
  if e and e ~= "" then pedidas = {} for s in e:gmatch("[^,]+") do pedidas[s] = true end end
end

local function lista(t, n)
  local out = {}
  for k = 1, min(#t, n or 5) do out[k] = t[k] end
  return table.concat(out, "; ") .. (#t > (n or 5) and format(" (y %d más)", #t - (n or 5)) or "")
end

-- 1.7.5: los cruces que contó el plan (tools/guias_resumen.json, los escribe tools/guias.py con la misma cuenta que
-- `ir`): el banco dice los dos; si no coinciden, el motor no siguió el orden del plan (AlDia.lua escoge por dónde vas)
local CLAVE_PLAN = { Human = "A/humano", Dwarf = "A/enano", Gnome = "A/gnomo", NightElf = "A/elfo", Orc = "H/orco",
  Troll = "H/trol", Tauren = "H/tauren", Scourge = "H/nomuerto" }
local function cruzaPlan(def)
  local clave = CLAVE_PLAN[def[1]] or (def[1] == "Skyborne" and (def[3] == "Alliance" and "A/celeste" or "H/celeste"))
  local f = clave and io.open("tools/guias_resumen.json", "rb")
  if not f then return nil end
  local s = f:read("*a")
  f:close()
  local i = s:find('"' .. clave .. '": {', 1, true)
  local fin = i and s:find("}", i, true)
  return i and fin and tonumber(s:sub(i, fin):match('"cruces": (%d+)')) or nil
end

for _, def in ipairs(RAZAS) do
  if not pedidas or pedidas[def[1]] then
    PASO("guías de " .. def[1] .. " (" .. def[3] .. ") del 1 al 60", function()
      local x = correr(def)
      if x.sinGuia then REVISA(false, "no hay guía de nivel 1 para " .. x.raza) return end
      local total = x.mision + x.muertes + x.caza
      local pc = total > 0 and x.caza / total or 1
      print(format("JUGADOR %s: nivel %d, %d guías, %d pasos, %d misiones (%d tomadas), %d atorados, %d bajo su nivel, %d fuera de ventana, %d sin previas, %d sin lugar, xp misión %d / muertes %d / caza %d (%.0f %% cazando, %d «llega a nivel»), viaje %.0f km a pie + %.0f km en grifo + %d cruces, %d vuelos, %d piedras (%.1f s)",
        x.raza, x.nivel, x.guias, x.pasos, x.entregadas, x.tomadas, #x.atorados, #x.bajoNivel, #x.fuera, #x.previas, #x.sinLugar, x.mision, x.muertes, x.caza,
        100 * pc, x.subir, x.viaje * 0.9144 / 1000, x.vuelo * 0.9144 / 1000, x.cruces, x.vuelos, x.piedras, x.segundos))
      REVISA(x.nivel >= 60, x.raza .. " llegó solo a nivel " .. x.nivel)
      REVISA(#x.atorados == 0, x.raza .. ": pasos atorados: " .. lista(x.atorados))
      REVISA(#x.bajoNivel == 0, x.raza .. ": misiones bajo su nivel mínimo: " .. lista(x.bajoNivel))
      REVISA(#x.previas == 0, x.raza .. ": misiones sin sus previas: " .. lista(x.previas))
      REVISA(#x.sinLugar == 0, x.raza .. ": metas sin lugar (sin flecha): " .. lista(x.sinLugar))
      REVISA(x.cruces <= CRUCES_TOPE, format("%s: cruza de continente %d veces (tope %d)", x.raza, x.cruces, CRUCES_TOPE))
      local cp = cruzaPlan(def)
      print(format("MEDIDA CRUCES %s: el banco %d, el plan %s%s", x.raza, x.cruces, tostring(cp or "?"),
        cp and cp ~= x.cruces and " (el motor no siguió el orden del plan)" or ""))
      REVISA(pc <= GRIND_TOPE, format("%s: %.0f %% de la experiencia sale de cazar (tope %.0f %%)", x.raza, 100 * pc, 100 * GRIND_TOPE))
      -- 1.5.8 (destinos): el instructor y el comerciante a los que lleva la flecha son de su bando
      REVISA(#x.otroBando == 0, x.raza .. ": la flecha lleva con un instructor o comerciante del otro bando: " .. lista(x.otroBando))
      REVISA(#x.otroBandoMision == 0, x.raza .. ": la flecha lleva a tomar o entregar con un PNJ del otro bando: " .. lista(x.otroBandoMision))
      do -- 1.7.2 (17)
        local j1, j2, e1, e2, doble = 0, 0, 0, 0, 0
        for par = 4, 60, 2 do
          local j, e = x.junto[par] and 1 or 0, x.entreno[par] and 1 or 0
          if par <= 20 then j1, e1 = j1 + j, e1 + e else j2, e2 = j2 + j, e2 + e end
          if (x.entreno[par] or 0) > 1 then doble = doble + 1 end
        end
        x.entrena = { junto20 = j1, junto60 = j2, fue20 = e1, fue60 = e2, doble = doble }
        print(format("   entrenar (clase %d): junto a su instructor en %d de 9 pares de niveles hasta el 20 y en %d de 20 después; la guía lo mandó en %d y %d; dos veces en el mismo par: %d",
          CLASE, j1, j2, e1, e2, doble))
        if type(rawget(_G, "JUGADOR_INFORME")) == "table" then table.insert(JUGADOR_INFORME, x) end
      end
      if #x.fuera > 0 then print("   fuera de ventana (más de 4 niveles arriba): " .. lista(x.fuera, 8)) end
      if #x.sinHacer > 0 then print("   entregas sin paso de hacer: " .. lista(x.sinHacer, 8)) end
    end)
  end
end

PRUEBA_FIN()
