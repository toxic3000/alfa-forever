-- Prueba de la 1.4.9, paquete D: Mazmorras con el viaje propio y sus mejoras.
--
--   Viaje   «Llévame a la entrada», la flecha a quien recibe y la lejanía de cada
--           mazmorra salen de N.Viaje / N.Cliente, no de Dungeons.GuideTo,
--           GuideToPoint, DirectTravelCost ni PlayerPoint del motor; lo que se
--           entrega al salir es un plan propio (sin Dungeons.HandinPlan); la
--           entrada en tierra enemiga, propia.
--   R39     La vuelta termina por ENCOUNTER_END aunque el nombre llegue secreto
--           y el encuentro no esté en la lista (AlfaDatos.JefeDeEncuentro).
--   C46     Los nombres de jefes aprendidos van por idioma del juego.
--   C47     El jefe en tu blanco se reconoce por su GUID, no por su nombre.
--   R29     «Suelta X para una misión que no tienes» al apuntar al jefe.
--   R40     La revisión al llegar a la entrada (misiones, equipo, consumibles).
--   U55     El mapa por dentro: línea corta, «¿Por qué aproximado?» y la leyenda.
--   U56     Botín desconocido: «Buscar en la Enciclopedia».
--   U57     La primera vez en una mazmorra se ofrece su mapa por dentro, una vez.
PRUEBA_AREA("1.4.9 mazmorras (paquete D)")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local Mz = NS_OF("Alfa_Mazmorras")
local D, P, Pj, Md, Ct, Pm = Mz.D, Mz.P, Mz.PinJefe, Mz.MapaDentro, Mz.Cotejo, Mz.ParaMi
local AD = rawget(_G, "AlfaDatos")
-- 1.5.0: sin el motor no hay Alfa.Dungeons que vaciar: lo de Alfa ya corre sin él.
local Dg = Alfa.Dungeons or {}
N.Set(D.ID, "historia", false)
local KEY = "deadmines"

-- Puente 1.5.0: el diario ya no es el del motor sino los datos de Alfa, y lo
-- que ellos no dicen lo dice el juego: aquí el juego simulado pasa los puntos
-- del mundo a mapas (Páramos de Poniente para el continente 0, las Minas por
-- dentro), dice el nombre de la instancia y el de quien recibe la misión (su globo).
do
  local real = { pos = C_Map.GetMapPosFromWorldPos, zona = GetRealZoneText, globo = rawget(_G, "C_TooltipInfo") }
  local function V2(x, y) return { x = x, y = y, GetXY = function(s) return s.x, s.y end } end
  C_Map.GetMapPosFromWorldPos = function(c, p, piso)
    local x, y = p:GetXY()
    if c == 0 then return 1436, V2(0.3 + (math.abs(y) % 1000) / 2500, 0.3 + (math.abs(x) % 1000) / 2500) end
    if c == 36 then return piso or 291, V2(0.3 + (math.abs(y) % 500) / 1250, 0.3 + (math.abs(x) % 500) / 1250) end
    return nil
  end
  GetRealZoneText = function(id) if id == 36 then return "Minas de la Muerte" end return real.zona(id) end
  C_TooltipInfo = { GetHyperlink = function(enlace)
    local id = tonumber(tostring(enlace):match("Creature%-0%-0%-0%-0%-(%d+)%-"))
    local nombres = { [820] = "Exploradora Riell", [639] = "Edwin VanCleef", [646] = "Don Mamporro", [644] = "Rhahk'Zor" }
    return { lines = { nombres[id] and { leftText = nombres[id] } or nil } }
  end }
  if AD and AD.OlvidarCache then AD.OlvidarCache() end
  if D.OlvidarCaches then D.OlvidarCaches() end
end

local avisos = {}
local avisoReal = K.Aviso
K.Aviso = function(o) avisos[#avisos + 1] = o return avisoReal(o) end
local function ultimo(id)
  for i = #avisos, 1, -1 do if not id or avisos[i].id == id then return avisos[i] end end
  return nil
end

local function texto(fs) return fs and fs.GetText and (fs:GetText() or "") or "" end
local function todoTexto(f, out)
  out = out or {}
  if not f then return out end
  for _, c in ipairs(rawget(f, "_children") or {}) do
    if c._kind == "FontString" then
      if c._shown then out[#out + 1] = c:GetText() or "" end
    elseif c._kind ~= "Texture" and c:IsShown() then
      todoTexto(c, out)
    end
  end
  return out
end
local function contiene(f, s) return table.concat(todoTexto(f), " | "):find(s, 1, true) ~= nil end

-- Sin las piezas del motor que se dejaron de usar: si alguien las pide, truena.
local quitadas = {}
local function sinMotor()
  for _, k in ipairs({ "GuideTo", "GuideToPoint", "HandinPlan", "HandinText", "ShowOnMap", "EnemyEntrance", "EnemyCapital" }) do
    quitadas[k] = Dg[k]
    Dg[k] = nil
  end
  quitadas.PlayerPoint, quitadas.DirectTravelCost = Alfa.PlayerPoint, Alfa.DirectTravelCost
  Alfa.PlayerPoint, Alfa.DirectTravelCost = nil, nil
end
local function conMotor()
  for k, v in pairs(quitadas) do
    if k == "PlayerPoint" or k == "DirectTravelCost" then Alfa[k] = v else Dg[k] = v end
  end
end

---------------------------------------------------------------------------
PASO("Viaje: «Llévame a la entrada» con N.Viaje, sin el motor", function()
  sinMotor()
  local V = N.Viaje
  REVISA(V and V.Destino, "no hay N.Viaje")
  if V.Borrar then V.Borrar() end
  local ok, si = pcall(P.Entrada, KEY)
  REVISA(ok and si == true, "sin Dungeons.GuideTo no puso la flecha a la entrada: " .. tostring(si))
  local d = V.DestinoActual and V.DestinoActual()
  local en = D.Entrada(KEY)
  REVISA(d and en and d.map == en.map and math.abs((d.x or 0) - en.x) < 0.01, "la flecha no va a la entrada de las Minas")
  REVISA(d and d.stop == "dungeon", "la flecha no es la de una entrada (parada «dungeon»): " .. tostring(d and d.stop))
  local viaje = V.ViajeActual and V.ViajeActual()
  REVISA(viaje and viaje.ends == "instance", "el viaje no termina al cruzar el portal: " .. tostring(viaje and viaje.ends))
  -- A quien da o recibe una misión (P.Llevame).
  REVISA(P.Llevame({ map = 1436, x = 40, y = 50, name = "Exploradora Riell" }) == true, "sin GuideToPoint no puso la flecha a un PNJ")
  d = V.DestinoActual()
  REVISA(d and d.map == 1436 and d.x == 40, "la flecha no va al PNJ")
  if V.Borrar then V.Borrar() end
  conMotor()
end)

PASO("Viaje: qué tan lejos queda cada entrada, sin DirectTravelCost ni PlayerPoint", function()
  sinMotor()
  local Cl = N.Cliente
  local real = { pos = Cl.PosicionEnMapa, mundo = Cl.MapaAMundo }
  Cl.PosicionEnMapa = function() return 1436, 40, 60 end
  Cl.MapaAMundo = function(m, x, y) if m == 1436 then return 0, x * 10, y * 10 end if m == 1411 then return 1, x * 10, y * 10 end return nil end
  local aqui = D.Aqui()
  REVISA(aqui and aqui.map == 1436, "D.Aqui no dice dónde estás")
  local s = D.Lejania(aqui, { map = 1436, x = 47, y = 60 })
  -- 1.5.5 (NAV11, a propósito): la cuenta única de N.Viaje, la recta × su rodeo (1,25) a tu paso:
  -- 70 yd en recta a pie (7 yd/s) ya no son 10 s sino 12,5 (lo mismo que dice la flecha).
  local V = N.Viaje
  local quiere = V and V.Segundos and V.Segundos(70, { recta = true }) or 10
  REVISA(s and math.abs(s - quiere) < 0.01, "70 yardas en recta no son " .. quiere .. " s (lo que dice la flecha): " .. tostring(s))
  REVISA(D.Lejania(aqui, { map = 1411, x = 40, y = 60 }) == D.OTRO_CONTINENTE, "otro continente no pesa una hora")
  local Vw = Mz.V
  local d = D.Info(KEY)
  local l = Vw.Lejania and Vw.Lejania(d, aqui)
  REVISA(type(l) == "number", "la vista ya no sabe qué tan lejos queda la entrada: " .. tostring(l))
  Cl.PosicionEnMapa, Cl.MapaAMundo = real.pos, real.mundo
  conMotor()
end)

PASO("Viaje: entrada en tierra enemiga y el plan de entrega, propios", function()
  sinMotor()
  REVISA(D.EntradaEnemiga("stormwind-stockade", "H") ~= nil, "las Mazmorras de Ventormenta no avisan a la Horda")
  REVISA(D.EntradaEnemiga("stormwind-stockade", "A") == nil, "a la Alianza le avisa de su propia tierra")
  REVISA(D.CapitalEnemiga("ragefire-chasm", "A") == true and D.CapitalEnemiga("ruins-of-lordaeron", "A") == false, "la capital enemiga no se distingue")
  -- Una misión de las Minas en tu registro, lista para entregar: el plan propio la lleva a quien la recibe.
  local Cl = N.Cliente
  local real = { en = Cl.EnMision, lista = Cl.ListaParaEntregar, hecha = Cl.MisionHecha }
  Cl.EnMision = function(q) return q == 214 end
  Cl.ListaParaEntregar = function(q) return q == 214 end
  Cl.MisionHecha = function() return false end
  P.Olvidar()
  local plan = P.PlanEntrega(KEY)
  REVISA(plan and #plan.hand == 1 and plan.hand[1].quest.id == 214, "la misión lista no está en el plan de entrega")
  REVISA(plan and plan.hand[1] and plan.hand[1].ender.name == "Exploradora Riell", "no sabe a quién se entrega")
  local lado = D.Lado
  D.Lado = function() return "A" end -- (las misiones de las Minas son de la Alianza)
  P.Olvidar()
  local e = P.Estado(KEY)
  D.Lado = lado
  local fila
  for _, f in ipairs(e.lista) do if f.q and f.q.id == 214 then fila = f end end
  REVISA(fila and fila.estado == "Lista para entregar" and fila.llevame, "la pestaña de misiones no la marca lista con su «Llévame»")
  Cl.ListaParaEntregar = function() return false end
  P.Olvidar()
  REVISA(P.TextoEntrega(P.PlanEntrega(KEY)):find("Sin terminar", 1, true), "el porqué de «Nada que entregar» no dice que falta terminarla")
  Cl.EnMision, Cl.ListaParaEntregar, Cl.MisionHecha = real.en, real.lista, real.hecha
  P.Olvidar()
  conMotor()
end)

---------------------------------------------------------------------------
-- En las Minas, dentro.
local realInst, realActual = IsInInstance, D.MazmorraActual
local function dentro(si)
  if si then
    IsInInstance = function() return true, "party" end
    D.MazmorraActual = function() return KEY end
  else
    IsInInstance, D.MazmorraActual = realInst, realActual
  end
end

PASO("R39: la vuelta termina aunque el nombre llegue secreto", function()
  REVISA(AD and AD.Cargar and AD.Cargar(), "no cargan los datos de Alfa")
  dentro(true)
  local d = N.DatosPersonaje(D.ID)
  if d.jefes then d.jefes[KEY] = nil end
  local fin = 0
  local Cr = Mz.Crono
  local finReal = Cr and Cr.Fin
  if Cr then Cr.Fin = function(...) fin = fin + 1 return finReal(...) end end
  -- 167: un encuentro que la lista de las Minas no trae; los datos dicen VanCleef (639).
  FIRE_EVENT("ENCOUNTER_END", 167, SECRETO("Edwin VanCleef"), 1, 5, 1)
  TIEMPO(1)
  REVISA(D.Vencido(KEY, "639"), "VanCleef no quedó vencido (el encuentro y el nombre no coincidieron)")
  REVISA(fin == 1, "la vuelta no terminó con el jefe final: " .. fin)
  if Cr then Cr.Fin = finReal end
  dentro(false)
end)

PASO("C46: los nombres de los jefes aprendidos van por idioma", function()
  local t = N.Datos(D.ID)
  t.jefesNombres = nil
  t.jefesNombre = { ["rey escondido"] = 777 } -- lo de antes, sin idioma
  local loc = GetLocale
  GetLocale = function() return "esMX" end
  local es = Pj.Nombres()
  REVISA(es["rey escondido"] == 777 and t.jefesNombre == nil, "lo de antes no pasó al idioma de ahora")
  GetLocale = function() return "enUS" end
  local en = Pj.Nombres()
  REVISA(en ~= es and en["rey escondido"] == nil, "un nombre en español sirve también en inglés")
  en["hidden king"] = 777
  GetLocale = function() return "esMX" end
  REVISA(Pj.Nombres()["hidden king"] == nil, "el nombre en inglés se mezcló con los de español")
  GetLocale = loc
  t.jefesNombres = nil
end)

PASO("C47: el jefe en tu blanco por su GUID, con el nombre secreto", function()
  dentro(true)
  local guid, nombre = UnitGUID, UnitName
  UnitGUID = function(u) if u == "target" then return "Creature-0-4378-36-12-646-00004F2A1C" end return guid(u) end
  UnitName = function(u) if u == "target" then return SECRETO("Don Mamporro") end return nombre(u) end
  local ok, npc = pcall(Pj.AprenderBlanco)
  REVISA(ok and npc == 646, "con el nombre secreto no reconoció a Don Mamporro por su GUID: " .. tostring(npc))
  -- Un enemigo que no es jefe de aquí: nada.
  UnitGUID = function(u) if u == "target" then return "Creature-0-4378-36-12-99999-00004F2A1C" end return guid(u) end
  REVISA(Pj.AprenderBlanco() == nil, "un enemigo cualquiera quedó como jefe")
  UnitGUID, UnitName = guid, nombre
  dentro(false)
end)

PASO("R29: «Suelta X para una misión que no tienes»", function()
  REVISA(Pm and Pm.DeMision, "no existe Pm.DeMision")
  if AD.PrepararIndices then AD.PrepararIndices() end
  RUN_TIMERS(30)
  REVISA(AD.IndicesListos(), "los índices de los datos no se armaron")
  local Cl = N.Cliente
  local real = { en = Cl.EnMision, hecha = Cl.MisionHecha }
  Cl.EnMision = function() return false end
  Cl.MisionHecha = function() return false end
  local l = Pm.DeMision(639)
  REVISA(#l >= 1 and l[1].id and #l[1].misiones >= 1, "VanCleef no suelta nada para una misión que no tienes")
  avisos = {}
  local jefe
  for _, j in ipairs(D.Jefes(KEY)) do if j.npc == 639 then jefe = j end end
  REVISA(Pm.AlJefe(KEY, jefe) == true, "no avisó al apuntar a VanCleef")
  local a = ultimo("mazmorras.botinMision")
  REVISA(a and a.texto and a.texto:find("misi", 1, true) and a.accion, "el aviso no dice lo de la misión o no trae «Ver la misión»")
  REVISA(Pm.AlJefe(KEY, jefe) == false, "lo dijo dos veces en la misma entrada")
  -- Si ya llevas la misión, no hay nada que decir.
  Cl.EnMision = function() return true end
  REVISA(#Pm.DeMision(639) == 0, "con la misión en tu registro sigue diciendo que no la tienes")
  Cl.EnMision, Cl.MisionHecha = real.en, real.hecha
end)

PASO("R40: la revisión al llegar a la entrada", function()
  local Cl = N.Cliente
  local real = { pos = Cl.PosicionEnMapa, mundo = Cl.MapaAMundo, faltas = Mz.Consumibles.Faltas }
  local en = D.Entrada(KEY)
  local lejos = true
  Cl.PosicionEnMapa = function() if lejos then return en.map, en.x + 30, en.y end return en.map, en.x + 0.5, en.y end
  Cl.MapaAMundo = function(m, x, y) if m == en.map then return 0, x * 10, y * 10 end return nil end
  Mz.Consumibles.Faltas = function() return { "Comida de bufo («Bien alimentado»)" } end
  Ct.OlvidarRevision()
  avisos = {}
  Ct.Empezar(KEY)
  REVISA(N.HayTarea("mazmorras.revisarEntrada"), "no vigila la llegada a la entrada")
  RUN_TIMERS(4)
  REVISA(not ultimo("mazmorras.revisarEntrada"), "avisó lejos de la entrada")
  lejos = false
  REVISA(Ct.RevisarLlegada() == true, "al llegar a la entrada no revisó lo que falta")
  TIEMPO(1)
  local a = ultimo("mazmorras.revisarEntrada")
  REVISA(a and a.titulo:find("Minas", 1, true) and a.texto:find("Comida de bufo", 1, true), "el aviso de la entrada no dice lo que falta")
  REVISA(Ct.RevisarLlegada() == false, "revisó dos veces en la misma visita")
  N.Set(D.ID, "revisarEntrada", false)
  Ct.OlvidarRevision()
  REVISA(Ct.RevisarLlegada() == false, "con el ajuste apagado sigue revisando")
  N.Set(D.ID, "revisarEntrada", true)
  N.Quitar("mazmorras.revisarEntrada")
  Cl.PosicionEnMapa, Cl.MapaAMundo, Mz.Consumibles.Faltas = real.pos, real.mundo, real.faltas
end)

---------------------------------------------------------------------------
PASO("U55 y U57: el mapa por dentro (línea corta, leyenda) y su primera vez", function()
  local CM = C_Map
  local real = {}
  for _, k in ipairs({ "GetBestMapForUnit", "GetMapInfo", "GetMapGroupID", "GetMapGroupMembersInfo", "GetMapArtLayers", "GetMapArtLayerTextures", "GetPlayerMapPosition" }) do real[k] = CM[k] end
  CM.GetBestMapForUnit = function() return 9001 end
  CM.GetMapInfo = function(id) if id == 9001 then return { mapID = id, name = "Las cuevas", mapType = 4, parentMapID = 1436 } end return real.GetMapInfo(id) end
  CM.GetMapGroupID = function() return nil end
  CM.GetMapArtLayers = function(id) if id == 9001 then return { { layerWidth = 1002, layerHeight = 668, tileWidth = 256, tileHeight = 256 } } end return nil end
  CM.GetMapArtLayerTextures = function() local t = {} for i = 1, 12 do t[i] = 136000 + i end return t end
  CM.GetPlayerMapPosition = function() return nil end
  dentro(true)
  -- U57: una sola vez por mazmorra.
  N.Datos(D.ID).mapaOfrecido = nil
  avisos = {}
  REVISA(Md.OfrecerPrimeraVez and Md.OfrecerPrimeraVez() == true, "la primera vez en las Minas no ofreció el mapa por dentro")
  local a = ultimo("mazmorras.mapaPrimeraVez")
  REVISA(a and a.accion and a.accion.texto == "Ver el mapa", "el ofrecimiento no trae «Ver el mapa»")
  REVISA(Md.OfrecerPrimeraVez() == false, "lo ofreció otra vez")
  -- U55: sin posición del juego, una línea corta y el porqué en su globo.
  Md.Abrir()
  TIEMPO(1)
  local v = Md.Ventana()
  REVISA(v and v:IsShown(), "no abrió el mapa")
  REVISA(not contiene(v, "Dentro de las mazmorras el juego no comparte tu posición"), "la explicación larga sigue en la línea de abajo")
  -- (1.5.7, plano H9: solo cuando de verdad hay algo aproximado en el plano)
  REVISA(contiene(v, "¿Por qué aproximado?") == (Md.Plano().donde ~= nil), "«¿Por qué aproximado?» sin nada aproximado (o falta con la huella)")
  REVISA(contiene(v, "Calavera: un jefe"), "no está la leyenda")
  REVISA(contiene(v, "Rueda: acercar"), "no está la pista de los controles")
  SNAP("149-d-mapa-dentro", v)
  v:Cerrar()
  for k, f in pairs(real) do CM[k] = f end
  dentro(false)
end)

PASO("U56: botín desconocido con «Buscar en la Enciclopedia»", function()
  local plano = CreateFrame("Frame", nil, UIParent)
  plano:SetSize(500, 500)
  plano:SetPoint("CENTER")
  plano:Show()
  local pin = { nombre = "Jefe sin datos", dungeon = 999991 }
  REVISA(Pj.Abrir(plano, pin), "no abrió la ventanita del jefe")
  local panel = Pj.Panel()
  REVISA(panel.Buscar and panel.Buscar:IsShown(), "sin botín conocido no ofrece «Buscar en la Enciclopedia»")
  local E = AlfaEnciclopedia
  local pedido
  local buscar = E.Buscar
  E.Buscar = function(t) pedido = t end
  Pj.BuscarEnEnciclopedia()
  REVISA(pedido == "Jefe sin datos", "no buscó al jefe en la Enciclopedia: " .. tostring(pedido))
  E.Buscar = buscar
  Pj.Cerrar()
  plano:Hide()
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

K.Aviso = avisoReal
PRUEBA_FIN()
