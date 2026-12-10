-- Prueba de la 1.4.7 (paquete A, Rutas): datos propios bien leídos y Conseguir más claro.
--
--   R12/C1  a quién se entrega: con un punto del PNJ que no cae en ningún mapa,
--           Lugares[i] ya no era Mundo[i] y la entrega «más cercana» salía en la otra punta.
--   C24     los «enemigos» de una misión también traen los objetos del mundo
--           (lo que hay que usar y de dónde sale lo que hay que juntar).
--   C25     «Cierra misiones de esta zona» cuenta por la zona de cada misión
--           (sus datos), no por el encabezado del registro.
--   C26     «Junta y vende» y «Haz y vende» descuentan la comisión de la subasta (1.7.0: con la
--           cuenta única de Comercio, AlfaComercio.Valor; el depósito ya no se resta: vuelve al vender).
--   C27     un material que solo vende un comerciante ya no sale gratis.
--   U44     «Agregar a mi plan» y «Seguir este plan» dicen qué hacen.
--   U46     los ejemplos de Conseguir son botones que llenan el buscador.
PRUEBA_AREA("1.4.7 rutas")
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
local R = NS_OF("Alfa_Rutas")
local floor, format = math.floor, string.format

-- El bosque de Elwynn (uiMapID 1429) en el mundo, como en prueba_146_datos_juego.
local ELWYNN = { c = 0, top = -7939.583, left = 1535.417, bottom = -10254.166, right = -1935.417 }
local function V2(x, y) return { x = x, y = y, GetXY = function(s) return s.x, s.y end } end
local viejo = { mundo = C_Map.GetMapPosFromWorldPos, mapa = C_Map.GetWorldPosFromMapPos, info = C_Map.GetMapInfo, area = C_Map.GetAreaInfo }
C_Map.GetMapPosFromWorldPos = function(c, pos)
  local wx, wy = pos:GetXY()
  local f = ELWYNN
  if c ~= f.c then return nil end
  local px, py = (f.left - wy) / (f.left - f.right), (f.top - wx) / (f.top - f.bottom)
  if px < 0 or px > 1 or py < 0 or py > 1 then return nil end
  return 1429, V2(px, py)
end
C_Map.GetWorldPosFromMapPos = function(ui, pos)
  if ui ~= 1429 then return nil end
  local x, y = pos:GetXY()
  local f = ELWYNN
  return f.c, V2(f.top + (f.bottom - f.top) * y, f.left + (f.right - f.left) * x)
end
C_Map.GetMapInfo = function(id)
  if id == 1429 then return { mapID = 1429, name = "Bosque de Elwynn", mapType = 3, parentMapID = 1415 } end
  return viejo.info and viejo.info(id) or nil
end
local AREAS = { [12] = "Bosque de Elwynn", [40] = "Páramos de Poniente" }
C_Map.GetAreaInfo = function(id) return AREAS[id] end

-- Un punto de Elwynn (x, y de 0 a 100) como lo guarda el paquete: «c,wx,wy,r».
local function punto(x, y)
  local c, pos = C_Map.GetWorldPosFromMapPos(1429, V2(x / 100, y / 100))
  local wx, wy = pos:GetXY()
  return format("%d,%d,%d,10", c, floor(wx), floor(wy))
end

local AD = rawget(_G, "AlfaDatos")
PASO("los datos de prueba entran al paquete de Alfa", function()
  REVISA(AD and AD.Agregar, "no existe AlfaDatos.Agregar")
  if not (AD and AD.Agregar) then return end
  -- 990001: se entrega al PNJ 990001, que tiene tres puntos: uno fuera de
  -- todo mapa (otro continente), uno cerca de ti (47, 43) y otro lejos (20, 80).
  -- Pide matar al 990002, usar el objeto 990003 y juntar el 990004 (lo
  -- sueltan el PNJ 990002 y el cofre 990005).
  AD.Agregar("misiones", "990001\t5;1;;;990001;990001;;;;;1,990002,5,3,990003,1,2,990004,4;12;;;\n"
    .. "990008\t5;1;;;990007;990007;;;;;;40;;;\n"
    .. "990009\t5;1;;;990001;990001;;;;;;12;;;")
  AD.Agregar("pnj", "990001\t1,100,100,5|" .. punto(47, 43) .. "|" .. punto(20, 80) .. "\n990002\t" .. punto(60, 60))
  AD.Agregar("objetos_mundo", "990003\t" .. punto(55, 50) .. "\n990005\t" .. punto(30, 30))
  AD.Agregar("objetos", "990004\t990002,50;990005,30;")
  if AD.OlvidarIndices then AD.OlvidarIndices() end
  REVISA(AD.Mision(990001) ~= nil, "la misión de prueba no entró")
end)

PASO("R12: la entrega más cercana es la de cerca (con un punto fuera de mapa)", function()
  local Lg = R.Ligero
  local e = Lg and Lg.Entrega(990001, { map = 1429, x = 48, y = 44 })
  REVISA(e and e.map == 1429, "no hay entrega para la misión de prueba")
  REVISA(e and math.abs(e.x - 47) < 1 and math.abs(e.y - 43) < 1,
    format("la entrega sale en (%s, %s), no en la de al lado (47, 43)", tostring(e and e.x), tostring(e and e.y)))
end)

PASO("C24: los objetos del mundo también salen (usar y de dónde sale)", function()
  local Lg = R.Ligero
  local hay = {}
  for _, x in ipairs(Lg and Lg.Enemigos(990001) or {}) do
    if x.npc then hay["n" .. x.npc] = #x.spawns > 0 end
    if x.obj then hay["o" .. x.obj] = #x.spawns > 0 end
  end
  REVISA(hay.n990002, "falta el PNJ que hay que matar")
  REVISA(hay.o990003, "falta el objeto que la misión pide usar (tipo 3)")
  REVISA(hay.o990005, "falta el cofre del que sale lo que hay que juntar")
  -- Lo que pide traer (EnBanco) también sale de los datos de Alfa, sin el motor.
  local Eb = R.EnBanco
  local pide = Eb and Eb.Pide(990001) or {}
  REVISA(pide[1] and pide[1].id == 990004 and pide[1].cuenta == 4, "EnBanco no sabe que la misión pide 4 del objeto 990004")
end)

PASO("C25: las misiones de esta zona se cuentan por sus datos, no por el encabezado", function()
  local T = NS_OF("Alfa_Inicio").Tiempo
  REVISA(T and T.EnZona, "no existe Tiempo.EnZona (Alfa_Inicio)")
  if not (T and T.EnZona) then return end
  local filas = {
    { isHeader = true, title = "Guerrero" },
    { questID = 990001 },                     -- de Elwynn, bajo la clase
    { questID = 990009 },                     -- de Elwynn, bajo la clase
    { isHeader = true, title = "Bosque de Elwynn" },
    { questID = 990008 },                     -- de Poniente, bajo Elwynn (se entrega allá)
  }
  local QL = C_QuestLog
  local n0, i0 = QL.GetNumQuestLogEntries, QL.GetInfo
  QL.GetNumQuestLogEntries = function() return #filas end
  QL.GetInfo = function(i) return filas[i] end
  local Cp = COMPAT
  local lista0 = Cp and Cp.IsQuestReadyForTurnIn
  if Cp then Cp.IsQuestReadyForTurnIn = function() return false end end
  local n = T.EnZona("Bosque de Elwynn")
  local Ho = R.Hora
  local enZona0, real0, zona0 = Ho and Ho.MisionEnZona, GetRealZoneText, GetZoneText
  GetRealZoneText = function() return "Bosque de Elwynn" end
  GetZoneText = GetRealZoneText
  local pend = Ho and Ho.PendientesEnZona and Ho.PendientesEnZona() or -1
  GetRealZoneText, GetZoneText = real0, zona0
  QL.GetNumQuestLogEntries, QL.GetInfo = n0, i0
  if Cp then Cp.IsQuestReadyForTurnIn = lista0 end
  REVISA(n == 2, "Hoy cuenta " .. tostring(n) .. " misiones de Elwynn (son 2: las de la clase sí, la de Poniente no)")
  REVISA(pend == 2, "Una hora de caza cuenta " .. tostring(pend) .. " pendientes en Elwynn (son 2)")
end)

local Cs = R.Conseguir
local PRECIO
local function conParches(t, fn)
  local antes = {}
  for k, v in pairs(t) do antes[k] = Cs[k] Cs[k] = v end
  -- 1.7.0 (E1): lo que vale sale de Comercio (AlfaComercio.Valor): los precios van ahí.
  local Co = NS_OF("Alfa_Comercio")
  local rp = Co and Co.Reino and Co.Reino()
  local preciosAntes = {}
  for id, p in pairs(rp and PRECIO or {}) do
    preciosAntes[id] = { rp.p[id], rp.h and rp.h[id] }
    Co.Anotar(id, p, 50, 1)
  end
  local m0 = GetMoney
  GetMoney = function() return 0 end
  local Re = rawget(_G, "AlfaRecoleccion")
  local lj = Re and Re.LoQueJuntas
  if Re then Re.LoQueJuntas = function(tipo) return tipo == "mineria" and { { item = 2770 } } or {} end end
  local ok, err = pcall(fn)
  if Re then Re.LoQueJuntas = lj end
  for id, a in pairs(preciosAntes) do rp.p[id] = a[1] if rp.h then rp.h[id] = a[2] end end
  GetMoney = m0
  for k in pairs(t) do Cs[k] = antes[k] end
  REVISA(ok, "Conseguir tronó: " .. tostring(err))
end
PRECIO = { [2770] = 10000, [999001] = 10000 }

PASO("C26: «Junta y vende» descuenta la comisión de la subasta", function()
  REVISA(Cs and Cs.Oro, "no existe Conseguir.Oro")
  if not (Cs and Cs.Oro) then return end
  conParches({
    Precio = function(id) return PRECIO[id] end,
    Venta = function() return 100 end,
    Tienes = function() return 0, 0 end,
    Ritmo = function() return 60, 2, true end,
    Indice = function() return { recetas = {}, vende = {}, en = {} } end,
  }, function()
    local r = Cs.Oro(1000000) -- 100 de oro
    local juntar
    for _, o in ipairs(r.opciones) do if o.clave == "juntar-mineria" then juntar = o end end
    REVISA(juntar, "no salió «Junta y vende»")
    -- 1 de oro c/u - 5 % = 9500 -> 106 menas, no 100 (1.7.0: el depósito vuelve al vender).
    local n = juntar and juntar.metas and juntar.metas[1] and juntar.metas[1].cantidad
    REVISA(n == 106, "«Junta y vende» pide " .. tostring(n) .. " menas para 100 de oro (con la comisión son 106)")
  end)
end)

PASO("C27: un material de comerciante cuesta lo que cobra el comerciante", function()
  if not (Cs and Cs.Oro) then return end
  conParches({
    Precio = function(id) return PRECIO[id] end,
    Venta = function() return 100 end,
    Tienes = function() return 0, 0 end,
    Ritmo = function() return 60, 2, true end,
    PrecioComerciante = function(id) if id == 999002 then return 2000, "Comerciante (Prueba)" end end,
    Indice = function() return { recetas = { [999001] = { { sabe = true, rinde = 1, reagents = { { item = 999002, count = 2 } } } } }, vende = { [999002] = true }, en = {} } end,
    Armar = function(id, n) return { id = id, cantidad = n, pasos = {} } end,
    Metas = function() return {} end,
  }, function()
    local r = Cs.Oro(100000) -- 10 de oro
    local hacer
    for _, o in ipairs(r.opciones) do if o.clave == "fabricar" then hacer = o end end
    REVISA(hacer, "no salió «Haz y vende»")
    if not hacer then return end
    local veces = hacer.minutos - 10
    local cada = veces > 0 and hacer.gana / veces or 0
    -- 9500 (lo que te queda de la subasta) - 2 × 2000 (el comerciante) = 5500 cada vez.
    REVISA(math.abs(cada - 5500) < 1, format("«Haz y vende» cree que deja %d cada vez (con el material del comerciante y la comisión son 5500)", floor(cada)))
  end)
end)

PASO("U44 y U46: la ayuda de los botones y los ejemplos que llenan el buscador", function()
  local VC = R.VistaConseguir
  REVISA(VC and VC.Botones, "la ventana de Conseguir no deja ver sus botones")
  if not (VC and VC.Botones) then return end
  local CI = C_Item
  local nom0 = CI.GetItemNameByID
  CI.GetItemNameByID = function(id) if id == 2840 then return "Barra de cobre" end if id == 4306 then return "Tela de seda" end return nil end
  VC.Abrir("")
  TIEMPO(1)
  local agregar, seguir, ejemplos, buscador = VC.Botones()
  REVISA(agregar and agregar.alfaInfo and type(agregar.alfaInfo[2]) == "string" and agregar.alfaInfo[2] ~= "", "«Agregar a mi plan» no dice qué hace")
  REVISA(seguir and seguir.alfaInfo and type(seguir.alfaInfo[2]) == "string" and seguir.alfaInfo[2] ~= "", "«Seguir este plan» no dice qué hace")
  REVISA(ejemplos and ejemplos:IsShown(), "no se ven los ejemplos con el buscador vacío")
  local vistos = 0
  for _, b in ipairs(ejemplos and ejemplos.botones or {}) do if b:IsShown() then vistos = vistos + 1 end end
  REVISA(vistos == 3 or vistos == 4, "se ven " .. vistos .. " ejemplos (son 4; el oficio, si se puede subir)")
  VC.UsarEjemplo(VC.EJEMPLOS[1])
  REVISA(buscador:Texto() == "40 Barra de cobre", "el ejemplo no llenó el buscador: «" .. tostring(buscador:Texto()) .. "»")
  REVISA(VC.Estado().resultados ~= nil, "el ejemplo no buscó")
  REVISA(not ejemplos:IsShown(), "los ejemplos siguen tapando los resultados")
  VC.UsarEjemplo(VC.EJEMPLOS[3])
  REVISA(VC.Estado().oro and VC.Estado().oro.meta == 1000000, "el ejemplo de oro no armó el plan de 100 de oro")
  CI.GetItemNameByID = nom0
  VC.Ventana():Cerrar()
end)

C_Map.GetMapPosFromWorldPos, C_Map.GetWorldPosFromMapPos, C_Map.GetMapInfo, C_Map.GetAreaInfo = viejo.mundo, viejo.mapa, viejo.info, viejo.area
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
