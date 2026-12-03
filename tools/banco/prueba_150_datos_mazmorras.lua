-- Prueba de la 1.5.0, paquete 3 (datos): Mazmorras sin el motor.
--
--   Diario  la lista, las entradas, los jefes en orden y sus misiones salen de
--           los datos de Alfa (AlfaDatos.Mazmorra) y los nombres del juego; nada
--           de Alfa.Dungeons, Codex ni Pins (se quitan en la prueba).
--   O57     los consejos van en su paquete a pedido (Alfa_Mazmorras_Consejos):
--           al entrar no se cargan; se cargan al pedir los jefes.
--   R41     el botín de cada jefe, de AlfaDatos.Botin: lo de todos los días no sale.
--   R42     «Prepárame» y «Entregar» son planes de Alfa (ir a quien la da, tomarla,
--           y la entrada al final), con la primera previa que te falta.
--   C48     la vuelta de los intentos cuenta con la hora del servidor.
--   C22     el piso de cada altura se aprende por el blanco y AlfaDatos lo usa.
--   C8      el botín que viste de cada jefe (una vez por cuerpo).
--   Forever la entrada y los jefes de una mazmorra que las bases no traen se aprenden.
--   Avisos  la tarjeta «X ya es para ti» la decide Alfa al subir de nivel.
PRUEBA_AREA("1.5.0 datos: mazmorras sin el motor")
local AD = rawget(_G, "AlfaDatos")
local Mz = NS_OF("Alfa_Mazmorras")
local consejosAlEntrar = Mz.Consejos ~= nil and next(Mz.Consejos) ~= nil
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local D, P, Iv = Mz.D, Mz.P, Mz.Intentos
local KEY = "deadmines"

-- Sin las piezas del motor que se dejaron de usar: si alguien las pide, truena.
local motor = {}
for _, k in ipairs({ "Dungeons", "Codex", "Pins", "Lookup", "ItemDB" }) do motor[k] = Alfa[k] Alfa[k] = nil end

-- El juego simulado: los puntos del mundo en sus mapas, el nombre de cada
-- instancia, el globo de cada criatura y los títulos de las misiones.
local real = { pos = C_Map.GetMapPosFromWorldPos, zona = GetRealZoneText, globo = rawget(_G, "C_TooltipInfo"),
  titulo = C_QuestLog.GetTitleForQuestID, instante = C_Item.GetItemInfoInstant, calidad = C_Item.GetItemQualityByID,
  enInst = IsInInstance, best = C_Map.GetBestMapForUnit }
local function V2(x, y) return { x = x, y = y, GetXY = function(s) return s.x, s.y end } end
C_Map.GetMapPosFromWorldPos = function(c, p, piso)
  local x, y = p:GetXY()
  if c == 0 then return 1436, V2(0.3 + (math.abs(y) % 1000) / 2500, 0.3 + (math.abs(x) % 1000) / 2500) end
  if c == 36 then return piso or 291, V2(0.4, 0.6) end
  return nil
end
GetRealZoneText = function(id)
  if id == 36 then return "Minas de la Muerte" end
  if id == 2999 then return "Ruinas de Lordaeron" end
  return real.zona(id)
end
local NOMBRES = { [644] = "Rhahk'Zor", [643] = "Sneed", [639] = "Edwin VanCleef", [820] = "Exploradora Riell" }
C_TooltipInfo = { GetHyperlink = function(enlace)
  local id = tonumber(tostring(enlace):match("Creature%-0%-0%-0%-0%-(%d+)%-"))
  return { lines = { NOMBRES[id] and { leftText = NOMBRES[id] } or nil } }
end }
C_QuestLog.GetTitleForQuestID = function(q) if q == 214 then return "Pañuelos rojos de seda" end return "Misión " .. tostring(q) end
-- El tipo de cada objeto, como lo sabe el cliente sin preguntar (clase 4 armadura, 7 materiales, 0 consumibles).
local CLASE = { [10399] = 4, [5193] = 4, [5202] = 4, [5191] = 2, [2589] = 7, [2592] = 7, [414] = 0, [1179] = 0, [3637] = 12, [2874] = 12 }
C_Item.GetItemInfoInstant = function(id)
  id = tonumber(id)
  local c = CLASE[id] or 15
  return id, "Tipo", "Subtipo", c == 4 and "INVTYPE_CHEST" or "", 134400, c, 0
end
C_Item.GetItemQualityByID = function(id) if CLASE[tonumber(id)] == 7 or CLASE[tonumber(id)] == 0 then return 1 end return 3 end
if AD and AD.OlvidarCache then AD.OlvidarCache() end
D.OlvidarCaches()

---------------------------------------------------------------------------
PASO("el diario sale de los datos de Alfa, sin el motor", function()
  REVISA(not consejosAlEntrar, "O57: los consejos se cargaron al entrar al juego")
  REVISA(AD.Cargar(), "no cargaron los datos de Alfa")
  local d = D.Info(KEY)
  REVISA(d and d.name == "Minas de la Muerte", "las Minas no tienen su nombre del juego: " .. tostring(d and d.name))
  REVISA(d and d.minLevel and d.maxLevel and d.minLevel < d.maxLevel, "las Minas no tienen su rango de niveles")
  REVISA(d and d.entrance and d.entrance.map == 1436, "la entrada de las Minas no está en Páramos de Poniente")
  REVISA(d and d.kind == "dungeon" and D.Info("molten-core") and D.Info("molten-core").kind == "raid", "mazmorra y banda no se distinguen")
  local jefes = D.Jefes(KEY)
  REVISA(#jefes >= 6 and jefes[1].npc == 644 and jefes[1].nombre == "Rhahk'Zor", "los jefes no vienen en orden con su nombre del juego")
  REVISA(jefes[#jefes].final and jefes[#jefes].encuentro, "el último jefe no es el final")
  -- O57: al pedir los jefes, los consejos llegan de su paquete.
  REVISA(Mz.Consejos and Mz.Consejos[KEY], "los consejos no se cargaron al pedir los jefes")
  REVISA(jefes[1].consejos and #jefes[1].consejos > 0, "Rhahk'Zor no trae sus consejos")
  local con214
  for _, q in ipairs(D.Misiones(KEY)) do if q.id == 214 then con214 = q end end
  REVISA(con214 and con214.title == "Pañuelos rojos de seda", "la misión de los pañuelos no está con su título del juego")
  REVISA(con214 and con214.faction == "A", "la misión de los pañuelos no es de la Alianza (la da una exploradora de la Alianza)")
  REVISA(con214 and con214.finish and con214.finish.name == "Exploradora Riell", "no sabe quién recibe los pañuelos")
  REVISA(D.ClaveDe(36) == KEY and AlfaMazmorras.Clave(36) == KEY, "el mapa 36 no dice que es de las Minas")
  REVISA(D.MejorNivel(KEY) and D.MejorNivel(KEY) >= d.minLevel, "sin el motor no sabe el mejor nivel")
  -- AlfaMazmorras.Lista (para los demás módulos)
  local fila
  for _, x in ipairs(AlfaMazmorras.Lista()) do if x.key == KEY then fila = x end end
  REVISA(fila and fila.nombre == "Minas de la Muerte" and fila.min and fila.max and fila.tipo == "dungeon" and (fila.jefes or 0) >= 6,
    "AlfaMazmorras.Lista no trae las Minas con nombre, niveles, tipo y jefes")
end)

PASO("R41: el botín de los jefes, de los datos de Alfa", function()
  local van
  for _, j in ipairs(D.Jefes(KEY)) do if j.npc == 639 then van = j end end
  REVISA(van, "VanCleef no está entre los jefes")
  if not van then return end
  van.botin, van.extra = nil, nil
  local principal = D.BotinDe(KEY, van)
  local ids = {}
  for _, e in ipairs(principal) do ids[e.id] = e end
  REVISA(ids[10399] and ids[10399].chance == 20, "la armadura de VanCleef (20 %) no está en su botín")
  REVISA(ids[3637] and ids[3637].mision, "lo de misión que suelta no sale como de misión")
  REVISA(not ids[2589] and not ids[414], "el paño y la comida de todos los días salen como botín del jefe")
end)

PASO("R42: «Prepárame» y «Entregar», planes de Alfa sin el motor", function()
  local Cl = N.Cliente
  local reales = { en = Cl.EnMision, lista = Cl.ListaParaEntregar, hecha = Cl.MisionHecha, lado = D.Lado, nivel = D.Nivel }
  local Pl = rawget(_G, "AlfaPlanes") or {}
  AlfaPlanes = Pl
  local planReal = { rec = Pl.Recibir, seg = Pl.Seguir }
  local planes = {}
  Pl.Recibir = function(nombre, metas) planes[#planes + 1] = { nombre = nombre, metas = metas } return { id = "p" .. #planes } end
  Pl.Seguir = function() end
  Cl.EnMision = function() return false end
  Cl.MisionHecha = function() return false end
  D.Lado = function() return "A" end
  D.Nivel = function() return 18 end
  P.Olvidar()
  REVISA(P.Preparar(KEY) == true, "«Prepárame» no armó nada")
  local pl = planes[1]
  REVISA(pl and pl.nombre:find("Minas", 1, true), "el plan no lleva el nombre de la mazmorra")
  local primero, ultimo, toma = pl and pl.metas[1], pl and pl.metas[#pl.metas], false
  for _, m in ipairs(pl and pl.metas or {}) do if m.tipo == "mision" and m.verbo == "accept" then toma = true end end
  REVISA(primero and primero.tipo == "lugar" and primero.mapa == 1436, "el plan no empieza yendo a quien da la misión")
  REVISA(toma, "el plan no toma ninguna misión")
  REVISA(ultimo and ultimo.tipo == "lugar" and ultimo.mazmorra == KEY, "el plan no termina en la entrada")
  -- Entregar lo que terminaste: a quien lo recibe.
  Cl.EnMision = function(q) return q == 214 end
  Cl.ListaParaEntregar = function(q) return q == 214 end
  P.Olvidar()
  planes = {}
  REVISA(AlfaMazmorras.Entregar(KEY) == true, "«Entregar» (AlfaMazmorras.Entregar) no armó nada")
  local entrega = planes[1] and planes[1].metas or {}
  REVISA(entrega[1] and entrega[1].tipo == "lugar" and entrega[1].nombre == "Exploradora Riell", "no va a la exploradora")
  REVISA(entrega[2] and entrega[2].tipo == "mision" and entrega[2].quest == 214 and entrega[2].verbo == "turnin", "no entrega los pañuelos")
  Cl.EnMision, Cl.ListaParaEntregar, Cl.MisionHecha, D.Lado, D.Nivel = reales.en, reales.lista, reales.hecha, reales.lado, reales.nivel
  Pl.Recibir, Pl.Seguir = planReal.rec, planReal.seg
  P.Olvidar()
end)

PASO("requisitos y llaves, propios", function()
  local Cl = N.Cliente
  local hecha = Cl.MisionHecha
  local r = D.Requisitos("molten-core", "H")[1]
  REVISA(r and r.quests[1] == 7848, "el Núcleo de Magma no pide «Sintonización con el Núcleo»")
  Cl.MisionHecha = function(q) return q == 7848 end
  REVISA(D.EstadoRequisito(r).done == true, "con la misión hecha no lo da por cumplido")
  Cl.MisionHecha = function() return false end
  local e = D.EstadoRequisito(r)
  REVISA(e.done == false and (e.left or 0) >= 1, "sin la misión no dice lo que falta")
  local ony = D.Requisitos("onyxias-lair", "A")[1]
  REVISA(ony and ony.quests[1] == 6502, "a la Alianza no le pide su misión del amuleto")
  Cl.MisionHecha = hecha
end)

PASO("C48: la vuelta de los intentos cuenta con la hora del servidor", function()
  local actual, srv, pc = D.MazmorraActual, GetServerTime, time
  D.MazmorraActual = function() return KEY end
  local s, t = 1800000000, 1800000000
  GetServerTime = function() return s end
  time = function() return t end
  N.DatosPersonaje(D.ID).vueltaIntentos = nil
  local r1 = Iv.Fin(161, nil, false)
  -- El reloj de tu computadora se adelantó 3 horas; en el servidor pasaron 5 minutos.
  t, s = t + 3 * 3600, s + 300
  local r2 = Iv.Fin(161, nil, false)
  REVISA(r1 and r1.intento == 1 and r2 and r2.intento == 2, "con el reloj de la PC movido la vuelta empezó de nuevo: " .. tostring(r2 and r2.intento))
  D.MazmorraActual, GetServerTime, time = actual, srv, pc
  N.DatosPersonaje(D.ID).vueltaIntentos = nil
end)

PASO("C22: el piso de cada altura se aprende por el blanco", function()
  local Cl = N.Cliente
  local reales = { inst = Cl.EnInstancia, mapa = Cl.MapaInstancia, guid = UnitGUID }
  Cl.EnInstancia = function() return true end
  Cl.MapaInstancia = function() return 36 end
  C_Map.GetBestMapForUnit = function() return 292 end
  UnitGUID = function(u) if u == "target" then return "Creature-0-4378-36-12-644-00004F2A1C" end return reales.guid(u) end
  N.Datos(D.ID).pisos = nil
  FIRE_EVENT("PLAYER_TARGET_CHANGED")
  local z = AD.Mundo(644)[1].z
  REVISA(D.PisoDe(36, z) == 292, "no aprendió que la altura de Rhahk'Zor es del piso 292")
  local l = AD.Lugares(644)[1]
  REVISA(l and l.map == 292, "AlfaDatos no pone a Rhahk'Zor en el piso aprendido: " .. tostring(l and l.map))
  Cl.EnInstancia, Cl.MapaInstancia, UnitGUID, C_Map.GetBestMapForUnit = reales.inst, reales.mapa, reales.guid, real.best
end)

PASO("C8: el botín que viste de cada jefe", function()
  local Cl = N.Cliente
  local reales = { inst = Cl.EnInstancia, actual = D.MazmorraActual }
  Cl.EnInstancia = function() return true end
  D.MazmorraActual = function() return KEY end
  D.Jefes(KEY)
  N.Datos(D.ID).vistos = nil
  GetNumLootItems = function() return 2 end
  GetLootSlotLink = function(i) if i == 1 then return "|cff0070dd|Hitem:10399::::::::|h[Armadura]|h|r" end return "|cffffffff|Hitem:2589::::::::|h[Paño]|h|r" end
  GetLootSourceInfo = function() return "Creature-0-4378-36-12-639-0000AAAA01", 1 end
  FIRE_EVENT("LOOT_OPENED")
  FIRE_EVENT("LOOT_OPENED") -- el mismo cuerpo otra vez: no cuenta
  local salio, abiertos = D.Visto(639, 10399)
  REVISA(salio == 1 and abiertos == 1, "no contó lo que viste caer de VanCleef: " .. tostring(salio) .. " de " .. tostring(abiertos))
  GetLootSourceInfo = function() return "Creature-0-4378-36-12-639-0000BBBB02", 1 end
  GetLootSlotLink = function() return nil end
  FIRE_EVENT("LOOT_OPENED")
  salio, abiertos = D.Visto(639, 10399)
  REVISA(salio == 1 and abiertos == 2, "otro cuerpo de VanCleef no sumó una vez abierto: " .. tostring(abiertos))
  Cl.EnInstancia, D.MazmorraActual = reales.inst, reales.actual
end)

PASO("Forever: la entrada y los jefes que las bases no traen se aprenden", function()
  local Cl = N.Cliente
  local reales = { inst = Cl.EnInstancia, mapa = Cl.MapaInstancia, pos = Cl.PosicionEnMapa }
  local key = "ruins-of-lordaeron"
  local a = N.Datos(D.ID).aprendidas
  if a then a[key] = nil end
  local fuera = true
  Cl.EnInstancia = function() return not fuera end
  Cl.MapaInstancia = function() return 2999 end
  Cl.PosicionEnMapa = function() if fuera then return 1458, 63.2, 67.5 end return nil end
  IsInInstance = function() return not fuera, fuera and "none" or "party" end
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  fuera = false
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  local en = D.Entrada(key)
  REVISA(en and en.map == 1458 and math.abs(en.x - 63.2) < 0.01, "no aprendió la entrada por donde entraste: " .. tostring(en and en.map))
  -- Un jefe de Forever: al vencerlo queda en la lista. (1.5.7: con su número real del juego, 3353, el
  -- primero de las Ruinas: la lista ya viene del juego instalado, AlfaDatos.JefesMazmorra, H6.)
  FIRE_EVENT("ENCOUNTER_END", 3353, "Guardián de las ruinas", 1, 5, 1)
  TIEMPO(1)
  local hay = false
  for _, j in ipairs(D.Jefes(key)) do if j.encuentro == 3353 then hay = true end end
  REVISA(hay, "el jefe de Forever no quedó en la lista")
  REVISA(D.Vencido(key, "e3353"), "el jefe de Forever no quedó vencido")
  Cl.EnInstancia, Cl.MapaInstancia, Cl.PosicionEnMapa, IsInInstance = reales.inst, reales.mapa, reales.pos, real.enInst
end)

PASO("«X ya es para ti»: la tarjeta la decide Alfa al subir de nivel", function()
  local avisos = {}
  local aviso = K.Aviso
  K.Aviso = function(o) avisos[#avisos + 1] = o return aviso(o) end
  local porLya = K.PorLya
  K.PorLya = function() return false end
  local lado, nivel, hecha = D.Lado, D.Nivel, N.Cliente.MisionHecha
  D.Lado = function() return "A" end
  D.Nivel = function() return 18 end
  N.Cliente.MisionHecha = function() return false end
  N.DatosPersonaje(D.ID).anunciadas = nil
  P.Olvidar()
  local key = Mz.RevisarAbiertas()
  REVISA(key ~= nil, "al subir de nivel no avisó de ninguna mazmorra que se abrió")
  local a = avisos[#avisos]
  REVISA(a and a.titulo and a.titulo:find("ya es para ti", 1, true), "el aviso no dice que ya es para ti")
  REVISA(Mz.RevisarAbiertas() ~= key, "avisó dos veces de la misma mazmorra")
  K.Aviso, K.PorLya, D.Lado, D.Nivel, N.Cliente.MisionHecha = aviso, porLya, lado, nivel, hecha
  P.Olvidar()
end)

PASO("el minimapa con los pines propios", function()
  local Pn = N.Pines
  local capa = Pn and Pn.Capa
  local puesta
  if Pn then Pn.Capa = function(nombre, pines) puesta = { nombre = nombre, pines = pines } end end
  Mz.Capa.Pintar()
  REVISA(puesta and puesta.nombre == "mazmorras.entradas" and #puesta.pines > 0, "las entradas no se pintaron con N.Pines")
  if Pn then Pn.Capa = capa end
end)

for k, v in pairs(motor) do Alfa[k] = v end
C_Map.GetMapPosFromWorldPos, GetRealZoneText, C_TooltipInfo = real.pos, real.zona, real.globo
C_QuestLog.GetTitleForQuestID, C_Item.GetItemInfoInstant, C_Item.GetItemQualityByID = real.titulo, real.instante, real.calidad
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
