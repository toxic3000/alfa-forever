-- Prueba de la 1.4.3: el oro (Un plan para conseguir…, recolección y pesca).
--
-- Toxic: «Me gustaría que mejores la parte de la obtención del oro. Que se
-- hagan planes más personalizados, tipo "quiero conseguir 40 lingotes". Que si
-- el paso 1 es encontrar el mineral, no te diga nada más cuántos debes
-- encontrar, sino dónde. Y te lo diga dependiendo de la zona en la que estés.
-- Y los datos que ya habíamos tenido: los óptimos y el más cercano.»
--   1. Leer lo que escribes: «40 lingotes de cobre», «20 tela de seda», «100 de oro».
--   2. El plan por pasos con las recetas de Alfa (bronce = cobre + estaño, rinde 2),
--      lo que ya tienes descontado y «dónde» con la zona más cercana, la
--      recomendada y la de más nodos; cambia al cambiar de zona.
--   3. Seguirlo como un plan: el rastreador dice el paso y dónde; avanza solo.
--   4. La ventana: buscar, elegir, los pasos, Seguir; nada en combate.
--   5. «Quiero 100 de oro»: vender lo que no usas, juntar y vender, con tiempos.
--   6. Hacer oro (el asistente) empieza por «¿Qué quieres conseguir?».
--   7. (plan 7) La reaparición de nodos medida reemplaza los 8 minutos.
--   8. (plan 19) Recolección y Pesca duermen sin su oficio y despiertan al aprenderlo.
--   9. (plan 58) La vuelta de tu nivel en tu zona, con su tiempo y nodos por hora.
--  10. (plan 59) El aviso del concurso de pesca y los peces de horario de tus capturas.
PRUEBA_AREA("1.4.3 oro")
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
local Rc = NS_OF("Alfa_Recoleccion")
local Pe = NS_OF("Alfa_Pesca")
local Cs, Pl = Ru.Conseguir, Ru.Planes
local Cm = COMPAT

local avisoReal = K.Aviso
local avisos = {}
K.Aviso = function(o) avisos[#avisos + 1] = o return avisoReal(o) end
local function avisoCon(id) for i = #avisos, 1, -1 do if avisos[i].id == id then return avisos[i] end end end
local function avisoQueDiga(t) for i = #avisos, 1, -1 do if tostring(avisos[i].titulo):find(t, 1, true) then return avisos[i] end end end

-- Un orco de nivel 23 en Durotar (como el banco), con lo que haga falta en las bolsas.
local real = { mw = Cm.MapToWorld, cuenta = Cm.GetItemCount, pi = Cm.GetPlayerInfo, rank = Cm.GetSkillRank }
Cm.MapToWorld = function(m, x, y) return real.mw(m, x, y, "e") end
local yo = { 1411, 52, 48 }
Cm.GetPlayerMapPosition = function() return yo[1], yo[2], yo[3] end
Cm.GetUnitZone = function() return yo[1] end
local bolsas, banco = {}, {}
Cm.GetItemCount = function(id, conBanco) return (bolsas[id] or 0) + (conBanco and (banco[id] or 0) or 0) end
local B = AlfaBolsas
local realCuantos = B.Cuantos
B.Cuantos = function(id) local b, k = bolsas[id] or 0, banco[id] or 0 return b + k, b, k, b + k end
local realQuien = B.QuienTiene
B.QuienTiene = function() return {} end

local COBRE, ESTANO, B_COBRE, B_ESTANO, BRONCE, SEDA = 2770, 2771, 2840, 3576, 2841, 4306
-- puente 1.5.0 (oleada 3, C): los nombres los da el juego en tu idioma (antes, el
-- Codex del motor en español); el juego de mentira sabe los de esta prueba.
do
  local NOMBRES = { [COBRE] = "Mena de cobre", [ESTANO] = "Mena de estaño", [B_COBRE] = "Barra de cobre",
    [B_ESTANO] = "Barra de estaño", [BRONCE] = "Barra de bronce", [SEDA] = "Paño de seda" }
  local CI = C_Item
  local porId = CI.GetItemNameByID
  CI.GetItemNameByID = function(id) return NOMBRES[tonumber(id) or 0] or (porId and porId(id)) end
end

-- 1.5.9: un plan ya no manda a juntar ni a fundir con un oficio que no tienes (eso, en prueba_159b_planes.lua):
-- aquí sabe Minería.
do
  local OfG = Ru.OficiosGuia
  local hab = OfG.Habilidad
  OfG.Habilidad = function(l, ...) if l == 186 then return 150, 150 end return hab(l, ...) end
end

local function esperarRuta()
  local Ruta = Rc.Ruta
  for _ = 1, 200 do if not Ruta.Calculando() then break end RUN_TIMERS(0.05) FIRE(UIParent, "OnUpdate", 0.05) end
  RUN_TIMERS(1)
end

PASO("1. Leer lo que escribes", function()
  local q = Cs.Interpretar("40 lingotes de cobre")
  REVISA(q and q.cantidad == 40, "«40 lingotes de cobre» no leyó el 40")
  local r = Cs.Buscar(q.consulta, 3)[1]
  REVISA(r and r.id == B_COBRE, "«lingotes de cobre» no encontró la Barra de cobre: " .. tostring(r and r.nombre))
  q = Cs.Interpretar("20 tela de seda")
  r = Cs.Buscar(q.consulta, 3)[1]
  REVISA(r and r.id == SEDA, "«tela de seda» no encontró el Paño de seda: " .. tostring(r and r.nombre))
  q = Cs.Interpretar("barras de bronce x 20")
  REVISA(q.cantidad == 20 and Cs.Buscar(q.consulta, 1)[1] and Cs.Buscar(q.consulta, 1)[1].id == BRONCE, "«barras de bronce x 20» no salió")
  REVISA(Cs.Interpretar("100 de oro").oro == 1000000, "«100 de oro» no se leyó como oro")
  REVISA(Cs.Interpretar("50g").oro == 500000, "«50g» no se leyó como oro")
end)

local plan
PASO("2. El plan del bronce: cobre y estaño, dónde y lo que ya tienes", function()
  bolsas[B_COBRE] = 4 -- ya tienes 4 barras de cobre
  banco[ESTANO] = 3   -- y 3 menas de estaño en el banco
  plan = Cs.Armar(BRONCE, 20)
  REVISA(plan and #plan.pasos > 0, "no armó el plan del bronce") if not plan then return end
  local por = {}
  for i, p in ipairs(plan.pasos) do
    por[p.tipo .. ":" .. p.item] = p
    print("   ", i, Cs.TituloPaso(p.tipo, p.meta, Ru.NombreObjeto(p.item)), "|", (Cs.TextoPaso(p):gsub("\n", " / ")))
  end
  local fb = por["fundir:" .. BRONCE]
  REVISA(fb and fb.veces == 10, "el bronce rinde 2: para 20 son 10 fundiciones, salieron " .. tostring(fb and fb.veces))
  REVISA(plan.pasos[#plan.pasos].item == BRONCE, "el último paso no es el bronce")
  local jc = por["juntar:" .. COBRE]
  REVISA(jc and jc.falta == 6, "las 4 barras de cobre que tienes no se descontaron (faltan " .. tostring(jc and jc.falta) .. " menas)")
  local je = por["juntar:" .. ESTANO]
  REVISA(je and je.falta == 7, "las 3 menas de estaño del banco no se descontaron")
  REVISA(por["traer:" .. ESTANO], "no dice que saques el estaño del banco")
  -- Dónde: no solo cuántas.
  local t = Cs.TextoPaso(jc)
  REVISA(t:find("Se junta en Durotar", 1, true) and t:find("nodos, ≈", 1, true), "el paso de juntar no dice dónde ni en cuánto: " .. t) -- (1.5.9)
  local ops = Cs.Donde(COBRE)
  REVISA(#ops >= 2, "no hay al menos dos lugares para elegir el cobre")
  local modos = {}
  for _, o in ipairs(ops) do modos[o.modo] = true end
  REVISA(modos.cerca or modos.recomendado, "faltan «Cerca de ti» y «El lugar recomendado»")
  bolsas[B_COBRE], banco[ESTANO] = nil, nil
end)

PASO("2b. Dónde cambia con tu zona", function()
  yo[1], yo[2], yo[3] = 1411, 52, 48
  Cs.OlvidarDonde()
  local a = Cs.DondeCorto(COBRE)
  yo[1], yo[2], yo[3] = 1413, 50, 30 -- Los Baldíos
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  local b = Cs.DondeCorto(COBRE)
  print("   ", a, "->", b)
  REVISA(a and b and a ~= b, "al cambiar de zona, el «dónde» siguió igual: " .. tostring(a))
  yo[1], yo[2], yo[3] = 1411, 52, 48
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
end)

PASO("2c. El comerciante más cercano es el de tu posición, no el primero de la lista", function()
  -- Bug (revisión): `C and llamar(...)` dejaba solo el primer valor y la distancia
  -- nunca se medía: siempre salía el primero.
  yo[1], yo[2], yo[3] = 1411, 52, 48
  local FALSO = 999001
  Cs.Indice().vende[FALSO] = { t = "buy", item = FALSO, candidates = {
    { npc = 1, npcName = "Lejos", map = 1411, x = 10, y = 10, f = "e" },
    { npc = 2, npcName = "Cerca", map = 1411, x = 53, y = 49, f = "e" },
  } }
  local v = Cs.Vendedor(FALSO)
  REVISA(v and v.npcName == "Cerca", "«lo vende» no eligió al comerciante más cercano: " .. tostring(v and v.npcName))
  yo[2], yo[3] = 11, 11
  v = Cs.Vendedor(FALSO)
  REVISA(v and v.npcName == "Lejos", "al moverte, el más cercano no cambió")
  yo[2], yo[3] = 52, 48
  Cs.Indice().vende[FALSO] = nil
end)

PASO("3. Seguirlo como un plan: el rastreador dice el paso y dónde, y avanza solo", function()
  plan = Cs.Armar(B_COBRE, 5)
  local pl = Cs.Seguir(plan)
  REVISA(pl and Pl.Activo() and Pl.Activo().id == pl.id, "no quedó como el plan que sigues")
  Pl.Tarjeta() RUN_TIMERS(3) -- (1.5.9: dónde, en cuanto hay un momento libre)
  local d = Pl.Tarjeta()
  REVISA(d and d.titulo == Cs.TituloPaso("juntar", 5, Ru.NombreObjeto(COBRE)), "el rastreador no dice «Juntar 5 × Mena de cobre»: " .. tostring(d and d.titulo))
  REVISA(d and tostring(d.texto):find("·", 1, true), "el rastreador no dice dónde: " .. tostring(d and d.texto))
  REVISA(d and d.ir and d.ir[1] == Ru.L["¿Dónde?"], "el botón del paso no es «¿Dónde?»")
  bolsas[COBRE] = 5
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  RUN_TIMERS(1)
  d = Pl.Tarjeta()
  REVISA(d and d.meta and d.meta.paso == "fundir", "con las 5 menas el plan no pasó a fundir")
  REVISA(d and d.ir and d.ir[1] == Ru.L["A la forja"], "fundir no lleva «A la forja»")
  bolsas[COBRE], bolsas[B_COBRE] = nil, 5
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  RUN_TIMERS(1)
  d = Pl.Tarjeta()
  REVISA(d and d.fin, "con las 5 barras el plan no terminó")
  bolsas[B_COBRE] = nil
  Pl.Dejar()
  Pl.Borrar(pl.id)
end)

PASO("4. La ventana: buscar, elegir, los pasos y Seguir", function()
  local VC = Ru.VistaConseguir
  REVISA(VC and VC.Abrir("20 barras de bronce"), "la ventana no abre")
  TIEMPO_CORTO(0.5)
  local e = VC.Estado()
  REVISA(e.resultados and e.resultados[1] and e.resultados[1].id == BRONCE, "no encontró el bronce en la ventana")
  local v = VC.Ventana()
  local caja = v.Cuerpo
  -- Enter: el primero.
  local ui = e
  VC.Abrir(BRONCE, 20)
  TIEMPO_CORTO(0.5)
  e = VC.Estado()
  REVISA(e.plan and #e.plan.pasos >= 4, "la ventana no muestra los pasos del bronce")
  -- Cambias de zona: el plan se rehace solo.
  local antes = e.plan
  yo[1] = 1413
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  RUN_TIMERS(1)
  REVISA(VC.Estado().plan ~= antes, "al cambiar de zona la ventana no rehízo el plan")
  yo[1] = 1411
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  RUN_TIMERS(1)
  -- Oro en la misma ventana.
  VC.Abrir("100 de oro")
  TIEMPO_CORTO(0.5)
  REVISA(VC.Estado().oro, "«100 de oro» no armó el plan de oro")
  -- Nada en combate: se cierra.
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  REVISA(not VC.Visible(), "la ventana siguió abierta en combate")
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  VC.Abrir(BRONCE, 20)
  TIEMPO_CORTO(0.3)
  local n = #Pl.Lista()
  local pl = Cs.Seguir(VC.Estado().plan)
  REVISA(pl and #Pl.Lista() == n + 1 and #pl.metas == #VC.Estado().plan.pasos, "«Seguir este plan» no creó el plan con sus pasos")
  if pl then Pl.Dejar() Pl.Borrar(pl.id) end
  if VC.Visible() then VC.Ventana():Cerrar() end
end)

PASO("5. «Quiero 100 de oro»: lo que más te deja, con tiempos", function()
  local realVenta = B.Venta
  B.Venta = function() return 6, 25000, "basura" end
  local hab = { mineria = 80 }
  local realHab = Rc.R.Habilidad
  Rc.R.Habilidad = function(t) return hab[t] end
  -- 1.7.0 (E1): los precios van a la cuenta única de Comercio (de hoy, en tu reino).
  local CoM = NS_OF("Alfa_Comercio")
  local rr = CoM.Reino()
  local guardados = { [COBRE] = { rr.p[COBRE], rr.h[COBRE] }, [ESTANO] = { rr.p[ESTANO], rr.h[ESTANO] } }
  local function fijar(id, c) rr.p[id], rr.h[id] = nil, nil CoM.Anotar(id, c, 30, 1) end
  fijar(COBRE, 60)
  fijar(ESTANO, 45)
  -- 5a. Con el cobre a 60c, juntar 100 de oro son más de 100 h: eso no se ofrece.
  local r = Cs.Oro(1000000)
  REVISA(r.falta > 0, "dice que ya tienes 100 de oro")
  local por = {}
  for _, o in ipairs(r.opciones) do
    por[o.clave] = o
    REVISA(not o.minutos or o.minutos <= Cs.TOPE_MIN, "ofreció algo de más de 8 h: " .. tostring(o.titulo) .. " (" .. tostring(o.minutos) .. " min)")
  end
  REVISA(not por["juntar-mineria"], "ofreció juntar 14 mil menas a 60c (más de 100 h)")
  REVISA((r.lentas or 0) >= 1, "no cuenta lo que dejó fuera por lento")
  REVISA(por.vender and por.vender.metas, "no ofrece vender lo que no usas")
  REVISA(por.misiones, "no ofrece la ruta de misiones de oro")
  -- 5b. Con el cobre a 50 de plata sí conviene, y va por oro por hora: lo mejor primero.
  fijar(COBRE, 5000)
  r = Cs.Oro(1000000)
  B.Venta, Rc.R.Habilidad = realVenta, realHab
  for id, g in pairs(guardados) do rr.p[id], rr.h[id] = g[1], g[2] end
  por = {}
  local antes
  for i, o in ipairs(r.opciones) do
    por[o.clave] = o
    print("   ", i, o.clave, o.minutos, o.porHora, o.titulo, "|", o.texto)
    if o.porHora and antes then REVISA(o.porHora <= antes, "las opciones de oro no van de más a menos oro por hora") end
    if o.porHora then antes = o.porHora end
    REVISA(not o.minutos or o.minutos <= Cs.TOPE_MIN, "ofreció algo de más de 8 h: " .. tostring(o.titulo))
  end
  REVISA(por["juntar-mineria"] and por["juntar-mineria"].porHora, "no ofrece juntar y vender con tu Minería, con oro por hora")
  REVISA(r.opciones[1] and r.opciones[1].porHora, "lo primero no es lo que más oro por hora deja")
  REVISA(not r.opciones[#r.opciones].porHora, "lo que no se puede medir (misiones) no va al final")
  local pl = Cs.SeguirOro(por["juntar-mineria"], r.meta)
  REVISA(pl and pl.metas[#pl.metas].tipo == "oro", "el plan de oro no termina en la meta de oro")
  if pl then Pl.Dejar() Pl.Borrar(pl.id) end
end)

PASO("6. Hacer oro empieza por «¿Qué quieres conseguir?»", function()
  local As = Ru.Asistente
  As.Abrir("oro")
  TIEMPO_CORTO(0.5)
  REVISA(As.Visible(), "el asistente no abrió en Hacer oro")
  local v = rawget(_G, "AlfaAsistente")
  local hay = false
  for _, f in ipairs(ALL_FRAMES()) do
    if f.GetText and f:IsVisible() and f:GetText() == Ru.L["¿Qué quieres conseguir?"] then hay = true end
  end
  REVISA(hay, "Hacer oro no muestra «¿Qué quieres conseguir?»")
  if v then v:Hide() end
end)

PASO("7. (plan 7) La reaparición medida reemplaza los 8 minutos", function()
  local R, P = Rc.R, Rc.P
  local g = Rc.porClave.copper_vein
  local reloj = 1700000000
  local realTime = time
  time = function(t) if t then return realTime(t) end return reloj end
  local _, rec
  for i = 1, 4 do
    _, rec = R.Registrar(g, 1411, 0.4011, 0.2022, 1731)
    reloj = reloj + 300 -- vuelve a los 5 minutos
  end
  reloj = reloj - 300
  local seg, medido, n = R.Reaparece("copper_vein", 480)
  REVISA(medido and seg == 300, "no midió que el cobre vuelve a los 5 min: " .. tostring(seg) .. " (" .. tostring(n) .. ")")
  reloj = reloj + 360 -- 6 minutos después
  REVISA(P.Reciente(rec) == nil, "a los 6 min el cobre (vuelve a los 5) sigue tenue: los 8 min fijos")
  reloj = reloj - 240 -- 2 minutos después
  REVISA(P.Reciente(rec) == 2, "a los 2 min ya no se ve tenue")
  -- Un hueco de días no cuenta.
  R.AnotarReaparicion("copper_vein", 3 * 86400)
  REVISA(select(3, R.Reaparece("copper_vein")) == n, "un hueco de días contó como reaparición")
  time = realTime
end)

PASO("8. (plan 19) Sin oficio, Recolección y Pesca duermen; al aprenderlo despiertan", function()
  local R = Rc.R
  local HAB = {}
  local CS = C_SkillInfo or {}
  C_SkillInfo = CS
  local realInfo, realNum = CS.GetSkillLineInfoByID, CS.GetNumSkillLines
  CS.GetNumSkillLines = function() return 5 end
  CS.GetSkillLineInfoByID = function(id) local h = HAB[id] if h then return { rank = h, maxRank = 75, modifier = 0 } end return { rank = 0, maxRank = 0 } end
  Cm.GetSkillRank = function(id) if HAB[id] then return HAB[id], 75 end return nil end
  R.LeerHabilidades()
  -- 8a. Sin oficios pero con los tesoros a la vista: todo sigue igual (los tesoros no piden oficio).
  REVISA(R.TipoActivo("tesoros"), "los tesoros vienen apagados de fábrica")
  REVISA(not R.Dormido(), "sin oficios Recolección se durmió y se llevó los tesoros del minimapa")
  REVISA(Rc.DeteccionEscucha(), "sin oficios dejó de anotar los tesoros que abres")
  REVISA(R.GrupoVisible(Rc.porClave[(function() for _, gr in ipairs(Rc.GRUPOS) do if gr.tipo == "tesoros" then return gr.clave end end end)()] or 0), "sin oficios ya no se ven los tesoros")
  -- 8b. Sin oficios y con los tesoros apagados: ahora sí, a dormir.
  local realActivo = R.TipoActivo
  R.TipoActivo = function(t) if t == "tesoros" then return false end return realActivo(t) end
  R.Refiltrar()
  REVISA(R.Dormido(), "sin Minería, Herboristería ni Pesca, Recolección no se durmió")
  REVISA(Rc.DeteccionEscucha and not Rc.DeteccionEscucha(), "dormida, la detección sigue escuchando los lanzamientos")
  Pe.RevisarSueno()
  REVISA(Pe.Dormido(), "sin Pesca, la pesca no se durmió")
  -- Aprende Minería: despierta Recolección (la pesca sigue dormida).
  HAB[186] = 1
  FIRE_EVENT("SKILL_LINES_CHANGED")
  RUN_TIMERS(1)
  REVISA(not R.Dormido(), "con Minería, Recolección siguió dormida")
  REVISA(Rc.DeteccionEscucha(), "con Minería, la detección no volvió a escuchar")
  REVISA(Pe.Dormido(), "sin Pesca, la pesca despertó")
  HAB[356] = 1
  FIRE_EVENT("SKILL_LINES_CHANGED")
  RUN_TIMERS(1)
  REVISA(not Pe.Dormido(), "al aprender Pesca, la pesca no despertó")
  CS.GetSkillLineInfoByID, CS.GetNumSkillLines, Cm.GetSkillRank = realInfo, realNum, real.rank
  R.TipoActivo = realActivo
  R.LeerHabilidades()
  R.Refiltrar()
  Pe.RevisarSueno()
end)

PASO("9. (plan 58) La vuelta de tu nivel en tu zona, con tiempo y nodos por hora", function()
  local Su, Ruta, R = Rc.Subir, Rc.Ruta, Rc.R
  local realHab = R.Habilidad
  R.Habilidad = function(t) if t == "mineria" then return 30 end end
  yo[1], yo[2], yo[3] = 1411, 52, 48
  local nivel = Su.LugaresNivel("mineria", 1411)
  REVISA(nivel >= 3, "en Durotar no hay lugares de tu nivel de Minería: " .. nivel)
  avisos = {}
  local ok = Su.Vuelta("mineria", 1411)
  esperarRuta()
  local r = Ruta.Actual()
  REVISA(ok and r and r.mapa == 1411, "no armó la vuelta en tu zona")
  REVISA(r and type(r.recurso) == "table" and r.recurso.copper_vein, "la vuelta no es de lo que te da puntos")
  local t = Ruta.Estimado(r)
  REVISA(t and t:find("por hora", 1, true), "la vuelta no dice cuánto rinde: " .. tostring(t))
  local o = avisoCon("recoleccion.vuelta")
  REVISA(o and tostring(o.texto):find("por hora", 1, true), "el aviso de la vuelta no dice cuánto tarda y rinde")
  print("   ", o and o.texto)
  Ruta.Borrar()
  R.Habilidad = realHab
end)

PASO("10. (plan 59) El concurso de pesca y los peces de horario", function()
  local Tm = Pe.Temporada
  REVISA(Tm, "no existe Pesca/Temporada.lua") if not Tm then return end
  local realDorm = Pe.Dormido
  Pe.Dormido = function() return false end
  -- El concurso en 10 minutos.
  local realConc = Pe.Concurso
  local ahora = time()
  Pe.Concurso = function() return false, ahora + 600, ahora + 600 + 7200 end
  avisos = {}
  Tm.Revisar(ahora)
  local o = avisoCon("pesca.concurso")
  REVISA(o and tostring(o.titulo):find("10", 1, true), "no avisó del concurso 10 minutos antes")
  avisos = {}
  Tm.Revisar(ahora + 60)
  REVISA(not avisoCon("pesca.concurso"), "avisó del concurso dos veces")
  Pe.Concurso = realConc
  -- Un pez que solo sacaste de madrugada en una zona (y a otras horas pescabas otra cosa).
  local reg = Pe.Registro()
  while #reg > 0 do table.remove(reg) end
  local zona = Pe.Lugar()
  local d = N.DatosPersonaje("pesca")
  d.lugares = d.lugares or {}
  d.lugares[#d.lugares + 1] = zona
  local zi = #d.lugares
  local base = time({ year = 2026, month = 11, day = 20, hour = 0, min = 30 })
  for i = 1, 8 do reg[#reg + 1] = { t = base + (i % 4) * 3600, id = 13759, n = 1, z = zi } end
  for i = 1, 20 do reg[#reg + 1] = { t = base + (10 + i % 8) * 3600, id = 6291, n = 1, z = zi } end
  Tm.Olvidar()
  local x = Tm.Horario(13759)
  REVISA(x and x.desde == 0 and x.largo == 4, "no aprendió que ese pez pica de 0 a 4: " .. tostring(x and x.desde) .. "-" .. tostring(x and x.largo))
  REVISA(not Tm.Horario(6291), "un pez de todo el día salió con horario")
  avisos = {}
  -- (1.9.1, 36: va a la campanita, sin aviso)
  local deLaCampana = N.AvisoReciente
  N.AvisoReciente = function(o, ...) avisos[#avisos + 1] = o return deLaCampana(o, ...) end
  Tm.Revisar(base + 3600)
  N.AvisoReciente = deLaCampana
  REVISA(avisoCon("pesca.horario"), "no avisó que es la hora del pez en su zona")
  avisos = {}
  Tm.Revisar(base + 3600 + 60)
  REVISA(not avisoCon("pesca.horario"), "avisó del pez de horario dos veces el mismo día")
  REVISA(Tm.Tarjeta(), "la Guía no tiene la tarjeta de los peces de horario")
  while #reg > 0 do table.remove(reg) end
  Tm.Olvidar()
  Pe.Dormido = realDorm
end)

B.Cuantos, B.QuienTiene = realCuantos, realQuien
Cm.GetItemCount, Cm.MapToWorld = real.cuenta, real.mw
K.Aviso = avisoReal

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
