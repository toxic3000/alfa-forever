-- Prueba de la 1.4.3: rutas, misiones y la flecha (mejoras 31-40 del plan y la 1).
--
-- Lo que se pidió (docs/PLAN-1.4.3.md, sección Rutas). Cada paso ejerce una
-- mejora y falla con el código de antes (no existía):
--   31. El circuito de la zona a un clic: tecla, menú de la flecha y /alfa rutas circuito.
--   32. Aviso de misión de escolta o con tiempo antes de aceptarla.
--   33. Una gris que no vale la pena: dicha en el menú del registro y soltarla
--       de un clic (con confirmación).
--   34. «Eso ya lo tienes guardado»: lo que pide la misión está en tu banco o
--       con otro personaje; y al abrir el banco, qué sacar.
--   35. Qué recompensa te conviene: comparada con lo puesto y con su precio.
--   36. La flecha a pie o en montura (el costo de los tramos a pie).
--   37. Cuánto falta para el muelle a tu paso de verdad (y la velocidad
--       secreta no rompe nada: Rastreador.lua:1007 de la 1.3.9).
--   38. Antes de irte de la zona con misiones listas para entregar ahí.
--   39. Cadenas: cuántas faltan y qué da al final.
--   40. «Llévame a…» por ciudad: banco, subasta, maestros, buzón y posada.
--    1. /alfa confirmar trae lo de Rutas de la 1.4.2 y 1.4.3, y otros módulos agregan lo suyo.
PRUEBA_AREA("1.4.3 rutas")
SNAPSHOTS = {}
local function SNAP(name, root, extra)
  local entries, l, b, w, h = DUMP(root, extra)
  SNAPSHOTS[name] = { entries = entries, l = l, b = b, w = w, h = h }
end
local CAPTURADOS = {} -- los avisos de cada paso, para pintarlos de verdad al final

-- El menú del registro del juego (Menu.ModifyMenu): se anota quién se engancha.
local REGISTRADOS = {}
Menu = Menu or {}
local modificarViejo = Menu.ModifyMenu
Menu.ModifyMenu = function(tag, fn)
  REGISTRADOS[tag] = REGISTRADOS[tag] or {}
  table.insert(REGISTRADOS[tag], fn)
  if modificarViejo then pcall(modificarViejo, tag, fn) end
end

-- Tu registro de misiones, de mentira (con encabezados de zona).
local FILAS, LISTA = {}, {}
local QL = C_QuestLog
QL.GetNumQuestLogEntries = function() return #FILAS, #FILAS end
QL.GetInfo = function(i) return FILAS[i] end
QL.ReadyForTurnIn = function(q) return LISTA[q] == true end
QL.IsComplete = function(q) return LISTA[q] == true end
local function registro(filas, listas) FILAS, LISTA = filas, listas or {} end
QL.GetTitleForQuestID = function(q) for _, f in ipairs(FILAS) do if f.questID == q then return f.title end end return nil end

PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
-- 1.4.8: Rutas lee N.Cliente, no A.Compat. Lo que esta prueba pone en Compat
-- lo ve también el cliente con su nombre nuevo, y vuelve igual al quitarlo.
local function puenteCliente(Compat)
  local Cl = AlfaNucleo and AlfaNucleo.Cliente
  local NOMBRE = {
    GetLogQuests = "MisionesDelDiario", IsQuestReadyForTurnIn = "ListaParaEntregar", IsOnQuest = "EnMision",
    IsQuestCompleted = "MisionHecha", IsQuestFailed = "MisionFallida", IsQuestTrivial = "Trivial",
    GetQuestLevel = "NivelMision", GetQuestTitle = "TituloMision", GetQuestObjectives = "ObjetivosMision",
    ObjectiveLabel = "EtiquetaObjetivo", GetLogCap = "TopeDiario", RequestQuest = "PedirMision",
    GetPlayerInfo = "Jugador", GetPlayerFaction = "Faccion", GetSkillRank = "RangoOficio",
    GetSkillLineName = "NombreOficio", SKILL_LINES = "OFICIOS", IsSpellKnown = "ConoceHechizo",
    IsPlayerSpell = "HechizoDelJugador", GetFactionStanding = "Reputacion", GetBindLocation = "Hogar",
    GetMoney = "Dinero", InCombat = "EnCombate", MapToWorld = "MapaAMundo", WorldToMap = "MundoAMapa",
    GetPlayerWorldPosition = "PosicionJugador", GetPlayerMapPosition = "PosicionEnMapa",
    GetUnitMapPosition = "PosicionUnidad", GetUnitZone = "ZonaUnidad", GetContinentMap = "Continente",
    MapName = "NombreMapa", GetMapName = "NombreMapaJuego", GetAreaName = "NombreArea",
    GetPlayerFacing = "Orientacion", CanOpenWorldMap = "PuedeAbrirMapa", OpenWorldMap = "AbrirMapa",
    IsInInstance = "EnInstancia", GetInstanceMapID = "MapaInstancia", IsOnTaxi = "EnVuelo",
    RequestItem = "PedirObjeto", GetItemName = "NombreObjeto", GetItemQuality = "CalidadObjeto",
    GetItemCount = "CuantosObjetos", ItemLink = "EnlaceObjeto", ItemIcon = "IconoObjeto",
    ItemUsable = "ObjetoUsable", SpellIcon = "IconoHechizo", SpellLink = "EnlaceHechizo",
    GetSpellCooldown = "RecargaHechizo", RequestSpell = "PedirHechizo", UnitFullName = "NombreCompleto",
    GetNpcID = "IdPnj", SenderIsMe = "SoyYo", SenderIsUnit = "RemitenteEs", SenderName = "NombreRemitente",
    Now = "Ahora", IsSecret = "Secreto", Readable = "Legible", AddOnPresent = "HayAddon",
    IsShiftKeyDown = "Mayus", Supports = "Soporta",
  }
  local orig = {}
  return setmetatable({}, {
    __index = Compat,
    __newindex = function(_, k, v)
      local n = NOMBRE[k]
      if n and Cl then
        if orig[k] == nil then orig[k] = { compat = Compat[k], cliente = Cl[n] } end
        if v == orig[k].compat then Cl[n] = orig[k].cliente orig[k] = nil else Cl[n] = v end
      end
      Compat[k] = v
    end,
  })
end
local COMPAT = puenteCliente(A.Compat)
local K = N.Kit
local Ru = NS_OF("Alfa_Rutas")

-- puente 1.4.9: lo que la prueba pone en el motor (A.PlayerPoint, A.DirectTravelCost,
-- Nav.GetTaxiNode) lo ve también lo propio (N.Cliente.PosicionEnMapa, Rutas.LineaRecta, N.Viaje.Nodo).
local function puente149(t, campos)
  local out = {}
  local Cl, V = AlfaNucleo and AlfaNucleo.Cliente, rawget(_G, "AlfaViaje")
  local Rr = NS_OF and NS_OF("Alfa_Rutas")
  local Am = AlfaNucleo and AlfaNucleo.A
  if Am and t == Am and campos.PlayerPoint ~= nil and Cl then
    local pp = campos.PlayerPoint
    out[#out + 1] = { Cl, "PosicionEnMapa", function() local p = pp() if p then return p.map, p.x, p.y end end }
  end
  if Am and t == Am and campos.DirectTravelCost ~= nil and Rr then out[#out + 1] = { Rr, "LineaRecta", campos.DirectTravelCost } end
  if Am and t == Am.Nav and campos.GetTaxiNode ~= nil and V then out[#out + 1] = { V, "Nodo", campos.GetTaxiNode } end
  if Am and t == Am.Nav and campos.BoundInn ~= nil and V then out[#out + 1] = { V, "Posada", campos.BoundInn } end
  for _, o in ipairs(out) do o[4] = o[1][o[2]] o[1][o[2]] = o[3] end
  return function() for i = #out, 1, -1 do local o = out[i] o[1][o[2]] = o[4] end end
end
local function con(t, campos, fn)
  local antes = {}
  for k, v in pairs(campos) do antes[k] = { v = t[k] } t[k] = v end
  local deshacer149 = puente149(t, campos)
  local ok, e = pcall(fn)
  deshacer149()
  for k, a in pairs(antes) do t[k] = a.v end
  if not ok then error(e, 0) end
end
local function conG(campos, fn) -- globales del juego
  local antes = {}
  for k, v in pairs(campos) do antes[k] = { v = rawget(_G, k) } rawset(_G, k, v) end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do rawset(_G, k, a.v) end
  if not ok then error(e, 0) end
end

local function conAvisos(fn)
  local avisos = {}
  local av, pl = K.Aviso, K.PorLya
  K.Aviso = function(o) avisos[#avisos + 1] = o CAPTURADOS[#CAPTURADOS + 1] = o return nil end
  K.PorLya = function() return false end
  local ok, e = pcall(fn, avisos)
  K.Aviso, K.PorLya = av, pl
  if not ok then error(e, 0) end
  return avisos
end
local function textoDe(o) return tostring(o and o.titulo) .. " | " .. tostring(o and o.texto) end
local function hay(avisos, trozo)
  for _, o in ipairs(avisos) do if textoDe(o):find(trozo, 1, true) then return o end end
  return nil
end

local function botonesDelMenu(qid)
  local botones, titulos = {}, {}
  local root = {
    CreateDivider = function() end,
    CreateTitle = function(_, t) titulos[#titulos + 1] = t end,
    CreateButton = function(_, texto, alClic) botones[#botones + 1] = { texto = texto, alClic = alClic } end,
  }
  for _, fn in ipairs(REGISTRADOS["MENU_QUEST_MAP_LOG_TITLE"] or {}) do pcall(fn, { questID = qid }, root) end
  return botones, titulos
end
local function boton(lista, texto)
  for _, b in ipairs(lista) do if b.texto == texto then return b end end
  return nil
end
local function opcion(op, trozo)
  for _, o in ipairs(op or {}) do if o.texto and tostring(o.texto):find(trozo, 1, true) then return o end end
  return nil
end

-- La base de misiones del motor, de mentira.
local QDB = { quests = {}, limites = {} }
local questdb = {
  IsLoaded = function() return true end,
  GetQuest = function(id) return QDB.quests[id] end,
  TimeLimit = function(id) return QDB.limites[id] end,
  QuestRecord = function() return nil end,
  UsesOnly = function() return false end, HandsOver = function() return false end,
}

---------------------------------------------------------------------------
PASO("31. El circuito de la zona a un clic: tecla, menú de la flecha y comando", function()
  REVISA(type(BINDING_NAME_ALFA_RUTAS_CIRCUITO) == "string", "no hay tecla para el circuito de la zona (Atajos > Alfa)")
  local veces = 0
  con(Ru.Circuito, { Ahora = function() veces = veces + 1 return true end }, function()
    local o = opcion(Ru.Flecha.Opciones(), "Misiones cerca") -- (1.5.9: «Circuito de la zona» se llama «Misiones cerca»)
    REVISA(o, "el clic derecho de la flecha no trae «Misiones cerca»")
    if o then o.valor() end
    A.RunCommand("rutas circuito")
  end)
  REVISA(veces == 2, "el menú de la flecha y /alfa rutas circuito no arman el circuito (" .. veces .. ")")
end)

---------------------------------------------------------------------------
PASO("32. Misión de escolta o con tiempo: el aviso antes de aceptarla", function()
  REVISA(Ru.Escolta, "no existe Rutas/Escolta.lua")
  if not Ru.Escolta then return end
  Ru.Escolta.Olvidar()
  local avisos = conAvisos(function()
    con(A, { QuestDB = questdb }, function()
      conG({ GetQuestID = function() return 309 end,
        GetQuestText = function() return "Por favor, escolta a Kaya hasta el claro: los centauros la buscan." end,
        GetObjectiveText = function() return "Lleva a Kaya sana y salva." end }, function()
        FIRE_EVENT("QUEST_DETAIL")
        FIRE_EVENT("QUEST_DETAIL") -- la misma misión: no se repite
        -- (1.9.1: solo su historia dice «escolta»; se confirma al tomarla, con el suceso del registro)
        conG({ C_QuestLog = setmetatable({ GetQuestObjectives = function() return { { type = "event", text = "Kaya a salvo" } } end }, { __index = C_QuestLog }) }, function()
          FIRE_EVENT("QUEST_ACCEPTED", 309)
          RUN_TIMERS(1)
        end)
      end)
      -- (y una que solo la nombra en su historia, sin suceso: no avisa)
      conG({ GetQuestID = function() return 1052 end, GetQuestText = function() return "La escolta de Vorrel cayó." end,
        GetObjectiveText = function() return "Habla con Raleigh." end }, function()
        FIRE_EVENT("QUEST_DETAIL")
        FIRE_EVENT("QUEST_ACCEPTED", 1052)
        RUN_TIMERS(1)
      end)
      QDB.limites[1327] = 900
      conG({ GetQuestID = function() return 1327 end, GetQuestText = function() return "Prueba del lago." end,
        GetObjectiveText = function() return "Trae el agua." end }, function() FIRE_EVENT("QUEST_DETAIL") end)
      conG({ GetQuestID = function() return 55 end, GetQuestText = function() return "Mata 8 jabalíes." end,
        GetObjectiveText = function() return "" end }, function() FIRE_EVENT("QUEST_DETAIL") end)
    end)
  end)
  local e = hay(avisos, "escolta")
  REVISA(e, "al abrir una misión de escolta no salió el aviso: " .. (avisos[1] and textoDe(avisos[1]) or "nada"))
  local t = hay(avisos, "Misión con tiempo")
  REVISA(t and textoDe(t):find("15 min", 1, true), "la misión con tiempo no dice cuánto tienes: " .. (t and textoDe(t) or "nada"))
  REVISA(#avisos == 2, "salieron " .. #avisos .. " avisos (la escolta repetida o la normal también avisaron)")
end)

---------------------------------------------------------------------------
PASO("33. Una misión gris que no vale la pena: dicha en el menú y soltarla con confirmación", function()
  REVISA(Ru.Grises and Ru.Grises.EsSoltable, "no existe Grises.EsSoltable")
  if not (Ru.Grises and Ru.Grises.EsSoltable) then return end
  local dialogos = {}
  con(Ru.Cadenas, { EsGris = function(q) return q == 77, 12 end }, function()
    con(Ru, { GrisValiosa = function() return nil end }, function()
      con(K, { Dialogo = function(o) dialogos[#dialogos + 1] = o end }, function()
        local b, titulos = botonesDelMenu(77)
        local soltar = boton(b, "Alfa: soltar esta misión gris")
        REVISA(soltar, "el menú de una misión gris no ofrece soltarla")
        local dicho = false
        for _, t in ipairs(titulos) do if tostring(t):find("gris", 1, true) then dicho = true end end
        REVISA(dicho, "el menú no dice que la misión es gris")
        if soltar then soltar.alClic() end
        REVISA(#dialogos == 1 and dialogos[1].peligro, "soltarla no pide confirmación")
        local b2 = botonesDelMenu(78)
        REVISA(not boton(b2, "Alfa: soltar esta misión gris"), "una misión que no es gris también ofrece soltarla")
      end)
    end)
  end)
end)

---------------------------------------------------------------------------
PASO("34. «Eso ya lo tienes guardado»: en tu banco, con otro personaje, y al abrir el banco", function()
  REVISA(Ru.EnBanco, "no existe Rutas/EnBanco.lua")
  if not Ru.EnBanco then return end
  local Eb = Ru.EnBanco
  Eb.Olvidar()
  QDB.quests[101] = { id = 101, objectives = { { kind = "item", id = 723, count = 6 } } }
  QDB.quests[102] = { id = 102, objectives = { { kind = "item", id = 730, count = 4 } } }
  local guardado = { [723] = { 0, 4 }, [730] = { 0, 0 } }
  local B = rawget(_G, "AlfaBolsas") or {}
  rawset(_G, "AlfaBolsas", B)
  -- 1.4.7: EnBanco lee primero los datos de Alfa; aquí son misiones propias de
  -- Forever (los datos de Alfa no las traen) y sale la base del motor.
  local AD = rawget(_G, "AlfaDatos")
  local mision0 = AD and AD.Mision
  if AD then AD.Mision = function(q) if q == 101 or q == 102 then return nil end return mision0(q) end end
  local avisos = conAvisos(function()
    con(A, { QuestDB = questdb }, function()
      con(B, {
        EnBanco = false, AvisaMisiones = function() return true end,
        Cuantos = function(id) local g = guardado[id] or { 0, 0 } return g[1] + g[2], g[1], g[2], g[1] + g[2] end,
        QuienTiene = function(id) if id == 730 then return { { nombre = "Lunanegra", bolsas = 1, banco = 3 } } end return {} end,
      }, function()
        Eb.Revisar(101)
        Eb.Revisar(101) -- una vez por misión
        Eb.Revisar(102)
        con(COMPAT, { GetLogQuests = function() return { 101 } end, IsQuestReadyForTurnIn = function() return false end }, function()
          -- 1.9.1 (36): si Bolsas ya lo dice («Saca lo de tus misiones»), Rutas no lo repite; con lo de Bolsas apagado, sí.
          REVISA(Eb.AlBanco() == false, "Rutas repite lo que Bolsas ya dice al abrir el banco")
          B.AvisaMisiones = function() return false end
          Eb.AlBanco()
        end)
      end)
    end)
  end)
  if AD then AD.Mision = mision0 end
  local a = hay(avisos, "en tu banco")
  REVISA(a and textoDe(a):find("4", 1, true), "no dice que ya tienes 4 en tu banco: " .. (avisos[1] and textoDe(avisos[1]) or "nada"))
  REVISA(hay(avisos, "Lunanegra"), "no dice que otro de tus personajes lo tiene")
  REVISA(hay(avisos, "Saca del banco"), "al abrir el banco no dice qué sacar para tus misiones")
  REVISA(#avisos == 3, "salieron " .. #avisos .. " avisos (esperaba 3: banco, otro personaje, al abrir el banco)")
end)

---------------------------------------------------------------------------
PASO("35. Qué recompensa te conviene: la mejor para tu clase y la que más vale al venderla", function()
  local Rc = Ru.Recompensa
  REVISA(Rc and Rc.Decir and Rc.Comparar, "no existe Recompensa.Comparar / Decir")
  if not (Rc and Rc.Decir) then return end
  local itemdb = { Quest = function(id) if id == 200 then return { id = 200, choices = { 5001, 5002, 5003 } } end return nil end,
    Get = function() return nil end, ItemName = function(id) return ({ [5001] = "Garrote de raíz", [5002] = "Escudo de roble", [5003] = "Capa gris" })[id] end }
  local gear = { IsEnabled = function() return true end, GainText = function(p) return "+" .. p .. " %" end,
    QuestPick = function() return { choices = {
      { id = 5001, usable = true, upgrade = true, score = 30, pct = 12 },
      { id = 5002, usable = true, upgrade = false, score = 10 },
      { id = 5003, usable = false },
    } } end }
  local precios = { [5001] = 120, [5002] = 3500, [5003] = 40 }
  local CI = rawget(_G, "C_Item") or {}
  local avisos
  con(CI, { GetItemInfo = function(id) return "x", nil, nil, nil, nil, nil, nil, nil, nil, nil, precios[id] end }, function()
    con(A, { ItemDB = itemdb, Gear = gear }, function()
      local r = Rc.Comparar(200)
      REVISA(r and r.mejor == 1, "la mejor para tu clase no es el Garrote (la mejora): " .. tostring(r and r.mejor))
      REVISA(r and r.valiosa == 2, "la que más vale al venderla no es el Escudo: " .. tostring(r and r.valiosa))
      avisos = conAvisos(function() Rc.Decir(200) end)
      local b = botonesDelMenu(200)
      REVISA(boton(b, "Alfa: ¿qué recompensa me conviene?"), "el menú de la misión no ofrece comparar sus recompensas")
      REVISA(not boton(botonesDelMenu(201), "Alfa: ¿qué recompensa me conviene?"), "una misión sin opciones también ofrece comparar")
    end)
  end)
  local a = avisos and avisos[1]
  REVISA(a and textoDe(a):find("Garrote", 1, true) and textoDe(a):find("+12", 1, true), "el aviso no dice la mejor para tu clase con su mejora: " .. textoDe(a))
  REVISA(a and textoDe(a):find("Escudo", 1, true), "el aviso no dice cuál vale más al venderla: " .. textoDe(a))
end)

---------------------------------------------------------------------------
PASO("36. La flecha a pie o en montura: el precio de caminar y el camino que se rehace", function()
  local Mt = Ru.Montura
  REVISA(Mt and Mt.Costo, "no existe Rutas/Montura.lua")
  if not Mt then return end
  local corto = { from = { c = 1, wx = 0, wy = 0 }, to = { c = 1, wx = 300, wy = 0 }, seconds = 50 }
  local largo = { from = { c = 1, wx = 0, wy = 0 }, to = { c = 1, wx = 4000, wy = 0 }, seconds = 700 }
  local replanes = 0
  local T = A.Nav.travel
  -- puente 1.5.0 (oleada 3, C): sin el motor, rehacer el camino es volver a poner el
  -- mismo destino en N.Viaje (Mover); se cuenta ahí también.
  local Vj = AlfaNucleo.Viaje
  local destino = { map = 1411, x = 50, y = 50 }
  con(Vj, { DestinoActual = function() return destino end, Mover = function() replanes = replanes + 1 return true end }, function()
  con(T, { Replan = function() replanes = replanes + 1 end }, function()
    con(A.Nav, { GetTarget = function() return { map = 1411, x = 50, y = 50 } end }, function()
      Mt.Cambiar("pie")
      REVISA(Mt.Costo(corto, 50) == 50, "a pie, el tramo cambió de precio")
      Mt.Cambiar("montura")
      local c = Mt.Costo(corto, 50)
      REVISA(c < 40, "en montura, caminar no sale más barato: " .. tostring(c))
      REVISA(Mt.Costo(largo, 700) == 700, "un tramo recto muy largo (puede cruzar agua) se abarató en montura")
      conG({ IsMounted = function() return true end }, function()
        Mt.Cambiar("auto")
        REVISA(Mt.EnMontura(), "en «según vayas», montado no cuenta como montura")
      end)
      conG({ IsMounted = function() return false end }, function()
        REVISA(not Mt.EnMontura(), "en «según vayas», a pie cuenta como montura")
      end)
    end)
  end)
  end)
  REVISA(replanes >= 3, "cambiar el modo no rehace el camino de la flecha (" .. replanes .. ")")
  REVISA(opcion(Ru.Flecha.Opciones(), "Camino:"), "el clic derecho de la flecha no trae «Camino: …»")
  Mt.Cambiar("auto")
end)

---------------------------------------------------------------------------
PASO("37. Cuánto falta para el muelle a tu paso, y la velocidad secreta no rompe nada", function()
  local Arrow = A.Nav and A.Nav.arrow
  REVISA(Arrow and Arrow.Velocidad and Arrow.DatosTarjeta, "no existe Arrow.Velocidad")
  if not (Arrow and Arrow.Velocidad) then return end
  local leg = { kind = "lift", side = "bottom", lift = 1, to = {} }
  local d
  conG({ GetUnitSpeed = function() return 14, 14 end }, function() d = Arrow.DatosTarjeta(leg, "camino", nil, 140) end)
  REVISA(d and tostring(d.eta):find("~", 1, true) and tostring(d.eta):find("10", 1, true),
    "montado (14 yd/s) la tarjeta no dice ~10 s hasta el muelle: " .. tostring(d and d.eta))
  local d2
  conG({ GetUnitSpeed = function() return SECRETO(0), SECRETO(7) end }, function()
    local ok, e = pcall(function() d2 = Arrow.DatosTarjeta(leg, "camino", nil, 140) end)
    REVISA(ok, "con la velocidad secreta (combate) la tarjeta da error: " .. tostring(e))
  end)
  REVISA(d2 and tostring(d2.eta):find("20", 1, true), "con la velocidad secreta no cuenta a paso de correr (7): " .. tostring(d2 and d2.eta))
  -- El rastreador (1.3.9: «attempt to compare local 'vel' (a secret number value)»).
  local Rs = Ru.Rastreador
  con(A.Nav, { GetTarget = function() return { label = "Gornek", r = 8 } end, TargetOffset = function() return 60, 80 end }, function()
    conG({ GetUnitSpeed = function() return SECRETO(7), SECRETO(7) end }, function()
      local ok, e = pcall(Rs.Distancia)
      REVISA(ok, "el rastreador da error con la velocidad secreta (Rastreador.lua de la 1.3.9): " .. tostring(e))
    end)
  end)
end)

---------------------------------------------------------------------------
PASO("38. Antes de irte: misiones listas para entregar en esta zona", function()
  local Sz = Ru.SalirZona
  REVISA(Sz, "no existe Rutas/SalirZona.lua")
  if not Sz then return end
  Sz.Olvidar()
  registro({
    { title = "Durotar", isHeader = true },
    { questID = 811, title = "Cartas perdidas", isHeader = false },
    { questID = 812, title = "Sin terminar", isHeader = false },
    { title = "Los Baldíos", isHeader = true },
    { questID = 820, title = "Lejos", isHeader = false },
  }, { [811] = true, [820] = true })
  local avisos = conAvisos(function()
    con(COMPAT, { IsQuestReadyForTurnIn = function(q) return LISTA[q] == true end }, function()
      conG({ GetRealZoneText = function() return "Durotar" end }, function()
        FIRE_EVENT("TAXIMAP_OPENED")
        FIRE_EVENT("TAXIMAP_OPENED") -- la misma zona: no otra vez
        Sz.Olvidar()
        Sz.AlLanzar(nil, "UNIT_SPELLCAST_START", "player", nil, 8690)
        Sz.Olvidar()
        Sz.AlLanzar(nil, "UNIT_SPELLCAST_START", "player", nil, 133) -- otro hechizo: nada
      end)
    end)
  end)
  local a = hay(avisos, "Antes de irte")
  REVISA(a and textoDe(a):find("Cartas perdidas", 1, true), "al hablar con el maestro de vuelo no avisó de la misión lista: " .. (avisos[1] and textoDe(avisos[1]) or "nada"))
  REVISA(a and not textoDe(a):find("Lejos", 1, true), "contó una misión que se entrega en otra zona")
  REVISA(#avisos == 2 and textoDe(avisos[2]):find("piedra", 1, true), "con la piedra de hogar no avisó (o avisó de más): " .. #avisos)
  REVISA(Sz.SaleDeLaZona({ { kind = "walk" }, { kind = "boat" } }, 1) and not Sz.SaleDeLaZona({ { kind = "walk" } }, 1),
    "no distingue un camino que sale de la zona")
  registro({})
end)

---------------------------------------------------------------------------
PASO("39. Cadenas: cuántas faltan para terminarla y qué da al final", function()
  -- 1.8.5: con el recuadro a la vista, este aviso es una línea suya (prueba_185_*); aquí se prueba el aviso de la campanita.
  if Ru and Ru.Rastreador and Ru.Rastreador.Ocultar then Ru.Rastreador.Ocultar() RUN_TIMERS(1) end
  local Ca = Ru.Cadena
  REVISA(Ca and Ca.LineaFaltan and Ca.AlEntregar, "no existe Cadena.LineaFaltan / AlEntregar")
  if not (Ca and Ca.LineaFaltan) then return end
  local Q = { [1] = { id = 1 }, [2] = { id = 2, pre = { 1 } }, [3] = { id = 3, pre = { 2 } }, [4] = { id = 4, pre = { 3 }, rewards = { 6200 } } }
  local codex = { IsLoaded = function() return true end, Quest = function(id) return Q[id] end, Name = function(_, id) return id == 6200 and "Espada del final" or nil end }
  local avisos
  con(A, { Codex = codex }, function()
    con(Ru.Cadenas, { Siguientes = function(q) if q < 4 then return { q + 1 } end return {} end }, function()
      con(COMPAT, { IsQuestCompleted = function(q) return q == 1 end, IsOnQuest = function(q) return q == 2 end }, function()
        local l = Ca.LineaFaltan(2)
        REVISA(l and l:find("3", 1, true) and l:find("Espada del final", 1, true), "la cadena no dice cuántas faltan y su premio: " .. tostring(l))
        local _, titulos = botonesDelMenu(2)
        local dicho = false
        for _, t in ipairs(titulos) do if tostring(t):find("Cadena", 1, true) then dicho = true end end
        REVISA(dicho, "el menú de la misión no dice cuánto falta de su cadena")
        -- 1.5.6 (N2): a media cadena el aviso ya no sale (lo dice el rastreador, arriba)...
        local medio = conAvisos(function() Ca.AlEntregar(2) end)
        REVISA(not (medio and medio[1]), "a media cadena salió «Sigue la cadena»: " .. textoDe(medio and medio[1]))
      end)
      -- ...y sale cuando falta la última.
      con(COMPAT, { IsQuestCompleted = function(q) return q <= 2 end, IsOnQuest = function(q) return q == 3 end }, function()
        avisos = conAvisos(function() Ca.AlEntregar(3) end)
      end)
    end)
  end)
  local a = avisos and avisos[1]
  REVISA(a and textoDe(a):find("la última de 4", 1, true) and textoDe(a):find("Espada", 1, true), "al entregar la penúltima, no dice que falta la última de la cadena: " .. textoDe(a))
end)

---------------------------------------------------------------------------
PASO("40. «Llévame a…» por ciudad: banco, subasta, maestros, buzón y posada", function()
  local Cu = Ru.Ciudades
  REVISA(Cu, "no existe Rutas/Ciudades.lua")
  if not Cu then return end
  Cu.Olvidar()
  local NPC = {
    [10] = { name = "Banquera Olgra", spawns = { { map = 1454, x = 49, y = 69 }, { map = 1411, x = 45, y = 10 } } },
    [11] = { name = "Subastador Thathung", spawns = { { map = 1454, x = 55, y = 62 } } },
    [12] = { name = "Ormok", faction = "H", spawns = { { map = 1454, x = 44, y = 54 } } },
    [13] = { name = "Makaru", spawns = { { map = 1454, x = 73, y = 26 } } },
    [14] = { name = "Gryshka", spawns = { { map = 1454, x = 54, y = 68 } } },
    [15] = { name = "Banquero de Ventormenta", faction = "A", spawns = { { map = 1454, x = 10, y = 10 } } },
  }
  local ROLES = { banker = { 10, 15 }, auctioneer = { 11 }, ["class:ROGUE"] = { 12 }, ["trainer:186"] = { 13 }, innkeeper = { 14 } }
  local codex = { IsLoaded = function() return true end, Load = function() return true end,
    WithRole = function(r) return ROLES[r] or {} end, Npc = function(id) return NPC[id] end,
    Each = function(kind, fn) if kind == "object" then fn(900) end end,
    Object = function(id) if id == 900 then return { mailbox = true, faction = "AH", spawns = { { map = 1454, x = 51, y = 70 } } } end end }
  local lista, ciudades
  local puestas = {}
  con(A, { Codex = codex, PlayerPoint = function() return { map = 1411, x = 50, y = 50 } end }, function()
    con(COMPAT, { GetPlayerInfo = function() return { class = "ROGUE", faction = "Horde" } end,
      GetSkillRank = function(l) return l == 186 and 75 or nil end }, function()
      conG({ UnitFactionGroup = function() return "Horde", "Horda" end }, function()
        ciudades = Cu.Lista()
        Cu.Servicios(1454, function(l) lista = l end)
        TIEMPO(2)
        -- La ventana: «Por ciudad» y, en Orgrimmar, sus servicios.
        conAvisos(function()
          REVISA(Ru.Viaje.PorCiudad(1454), "la ventana «Llévame a…» no abre «Por ciudad»")
          TIEMPO(1)
          local v = rawget(_G, "AlfaRutasLlevame")
          REVISA(v and v:IsShown(), "la ventana de «Llévame a…» no se ve")
        end)
        con(A.Nav, { SetTarget = function(map, x, y, label) local t = { map = map, x = x, y = y, label = label } puestas[#puestas + 1] = t return t end,
          StartTrip = function() end }, function()
          if lista and lista[1] then conAvisos(function() Cu.Ir(lista[1]) end) end
        end)
      end)
    end)
  end)
  local tieneOrg, tieneVentormenta = false, false
  for _, c in ipairs(ciudades or {}) do
    if c.map == 1454 then tieneOrg = true end
    if c.map == 1453 then tieneVentormenta = true end
  end
  REVISA(tieneOrg and not tieneVentormenta, "las ciudades no son las de tu bando (Horda: Orgrimmar sí, Ventormenta no)")
  local que = {}
  for _, s in ipairs(lista or {}) do que[s.tipo] = s end
  for _, t in ipairs({ "bank", "auction", "class", "trainer", "mailbox", "innkeeper" }) do
    REVISA(que[t], "en Orgrimmar falta la categoría «" .. t .. "»")
  end
  REVISA(que.bank and que.bank.quien == "Banquera Olgra", "el banco no es el de tu bando: " .. tostring(que.bank and que.bank.quien))
  REVISA(que.bank and que.bank.map == 1454, "el banco no está en el mapa de la ciudad")
  REVISA(puestas[1] and puestas[1].map == 1454, "un clic no pone la flecha en el servicio")
  local v = rawget(_G, "AlfaRutasLlevame")
  if v and v:IsShown() then v:Hide() end
end)

---------------------------------------------------------------------------
PASO("1. /alfa confirmar: lo de Rutas de la 1.4.2 y la 1.4.3, y otros módulos agregan lo suyo", function()
  local Cf = rawget(_G, "AlfaConfirmar")
  REVISA(Cf and Cf.Lista and Cf.Agregar, "no existe AlfaConfirmar.Agregar")
  if not (Cf and Cf.Agregar) then return end
  local ids = {}
  for _, x in ipairs(Cf.Lista()) do ids[x.id] = x end
  for _, id in ipairs({ "142.llevame", "142.flecha", "142.lista", "142.recarga", "143.escolta", "143.banco", "143.salir", "143.ciudad", "143.montura", "143.eta" }) do
    REVISA(ids[id], "/alfa confirmar no trae «" .. id .. "»")
  end
  REVISA(Cf.Agregar({ id = "prueba.otro", area = "Otros", titulo = "Algo de otro módulo", texto = "1. Haz algo." }), "otro módulo no puede agregar lo suyo")
  REVISA(not Cf.Agregar({ id = "prueba.otro", titulo = "x", texto = "y" }), "un id repetido entró dos veces")
  -- La ventana pinta cada una sin cortarse (se recorren todas).
  local v = Cf.Abrir("143.ciudad")
  REVISA(v and v:IsShown(), "la ventana de confirmar no abre en «143.ciudad»")
  -- Cada cosa nueva se pinta sin cortarse.
  for _, id in ipairs({ "142.llevame", "142.flecha", "143.salir", "143.ciudad", "143.montura" }) do Cf.Abrir(id) TIEMPO_CORTO(0.2) end
  if v and v:IsShown() then v:Cerrar() end
end)

---------------------------------------------------------------------------
PASO("Los avisos nuevos se pintan enteros (nada cortado ni fuera de su caja)", function()
  PANTALLA_SIMULADA(1920, 1080)
  local vistos = {}
  for i, o in ipairs(CAPTURADOS) do
    local clave = tostring(o.titulo)
    if not vistos[clave] then
      vistos[clave] = true
      local c = {}
      for k, v in pairs(o) do c[k] = v end
      c.lya, c.caduca, c.prioridad, c.importante = false, nil, 1, "siempre"
      local f
      con(N, { Ocupado = function() return false end }, function() f = K.Aviso(c) end)
      REVISA(type(f) == "table", "el aviso «" .. clave .. "» no se pintó")
      if type(f) == "table" and f.IsShown then
        if not f:IsShown() then f:Show() end
        if f.SetAlpha then f:SetAlpha(1) end
        TIEMPO_CORTO(0.6)
        SNAP("143-rutas-" .. i, f)
        f:Hide()
      end
    end
  end
  REVISA(next(SNAPSHOTS) ~= nil, "no se pintó ningún aviso")
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
