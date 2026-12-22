-- Serie 1.5.0, escenario 3: un día de viaje a otro continente, con la flecha de Alfa (N.Viaje).
--
-- BANCO_LADO: Horde (Orgrimmar -> Entrañas en zepelín) o Alliance (Menethil -> Theramore en
-- barco). tools/serie150.py corre cada lado dos veces con las mismas variables guardadas,
-- como un /reload a medio viaje (BANCO_FASE 1 y 2), y otra vez con TomTom cargado (BANCO_TOMTOM=1).
--   fase 1: «/way» pone el destino; la flecha arma los tramos (a pie, el transporte, a pie);
--           llegas al muelle: la tarjeta del viaje dice el transporte y la espera; «Saltar este
--           tramo» se ofrece; sales del juego a medio viaje (PLAYER_LOGOUT);
--   fase 2: tras el /reload, el viaje sigue en el mismo tramo; subes, cruzas, bajas y caminas;
--           al llegar sale la placa de llegada; y «/alfa skipleg» en otro viaje deja fuera el
--           transporte y planea el resto sin él.
--   con TomTom: Alfa no le quita «/way» a TomTom (TomTom manda), «/alfa way» sigue, y la meta
--           se copia a TomTom («Copiar a TomTom», de fábrica).
-- Con HEAD no se corre solo (fases y lado de tools/serie150.py); «Saltar este tramo» esperando en el muelle es nuevo de esta serie.
local f = io.open("tools/banco/serie150_comun.lua", "rb") assert(loadstring(f:read("*a"), "@serie150_comun.lua"))() f:close()
local S = SERIE
local LADO = os.getenv("BANCO_LADO") or "Horde"
local FASE = os.getenv("BANCO_FASE") or "1"
local TOMTOM = os.getenv("BANCO_TOMTOM") == "1"
S.Escenario(3, "día de viaje, " .. LADO .. (TOMTOM and ", con TomTom" or ", fase " .. FASE))
local VIAJES = {
  Horde = { desde = { c = 1, wx = 1677.6, wy = -4315.7 }, hasta = { c = 0, wx = 1642.1, wy = 239.8 }, nombre = "Entrañas", lugar = "Posada de Entrañas",
    medio = "zeppelin", palabra = "Zepelín", raza = { "Orc", 2 } },
  Alliance = { desde = { c = 0, wx = -3823.1, wy = -834.5 }, hasta = { c = 1, wx = -3615.5, wy = -4467.3 }, nombre = "Theramore", lugar = "Posada de Marjal Revolcafango",
    medio = "boat", palabra = "Barco", raza = { "Human", 1 } },
}
local VJ = VIAJES[LADO]
UnitFactionGroup = function() return LADO, LADO end
UnitRace = function() return VJ.raza[1], VJ.raza[1], VJ.raza[2] end

-- TomTom, como lo deja el addon de verdad: su /way y sus puntos.
local tomtom = { puntos = {}, quitados = 0 }
if TOMTOM then
  SLASH_TOMTOM_WAY1 = "/way"
  SlashCmdList.TOMTOM_WAY = function(t) tomtom.way = t end
  tomtom.vivos = {}
  TomTom = {
    AddWaypoint = function(self, mapa, x, y, op)
      local uid = { mapa, x, y, op }
      tomtom.puntos[#tomtom.puntos + 1] = uid
      tomtom.vivos[uid] = true
      return uid
    end,
    RemoveWaypoint = function(self, uid) tomtom.quitados = tomtom.quitados + 1 tomtom.vivos[uid] = nil end,
    IsValidWaypoint = function(self, uid) return tomtom.vivos[uid] == true end,
    SetCrazyArrow = function(self, uid) tomtom.flecha = uid end,
  }
end
-- El punto del propio juego (C_Map.SetUserWaypoint).
local juego = { puesto = nil, quitado = 0 }
C_Map.CanSetUserWaypointOnMap = function(m) return type(m) == "number" end
C_Map.SetUserWaypoint = function(p) juego.puesto = p end
C_Map.GetUserWaypoint = function() return juego.puesto end
C_Map.HasUserWaypoint = function() return juego.puesto ~= nil end
C_Map.ClearUserWaypoint = function() juego.puesto = nil juego.quitado = juego.quitado + 1 end
C_SuperTrack = { SetSuperTrackedUserWaypoint = function(si) juego.seguido = si end }
if TOMTOM then
  ADDON_META.TomTom = { Title = "TomTom", Version = "v4" }
  LOADED.TomTom = true
end

S.Escuchar()
PRUEBA_ENTRAR()
local N = AlfaNucleo
local V = N.Viaje
local Cl = N.Cliente
local AD = rawget(_G, "AlfaDatos")
local yo = { c = VJ.desde.c, wx = VJ.desde.wx, wy = VJ.desde.wy }
if FASE == "2" and type(AlfaCharDB) == "table" and type(AlfaCharDB.serie150) == "table" then
  local p = AlfaCharDB.serie150
  yo.c, yo.wx, yo.wy = p.c, p.wx, p.wy
end
Cl.PosicionJugador = function() return yo.c, yo.wx, yo.wy end
Cl.EnInstancia = function() return false end
local enVuelo = false
Cl.EnVuelo = function() return enVuelo end
local function mapaDe(p)
  local ui, x, y = AD.EnMapa(p.c, p.wx, p.wy)
  return ui, x, y
end
C_Map.GetBestMapForUnit = function() return (mapaDe(yo)) end
local flecha = rawget(_G, "AlfaNavArrow")
local function vista() return S.Textos(flecha) end
local function tipos()
  local legs = V.Tramos()
  local t = {}
  for _, l in ipairs(legs or {}) do t[#t + 1] = l.kind end
  return table.concat(t, ",")
end
-- 1.5.4: los tramos con a dónde va cada uno (con los barcos nuevos de Forever, saltar un barco
-- puede dar otro «a pie, barco, a pie» que va a otro muelle: el viaje sí cambió).
local function firma()
  local legs = V.Tramos()
  local t = {}
  for _, l in ipairs(legs or {}) do
    t[#t + 1] = l.kind .. (l.to and ("@" .. math.floor((l.to.wx or 0) / 10) .. "," .. math.floor((l.to.wy or 0) / 10)) or "")
  end
  return table.concat(t, ",")
end
local function pasos(n) for _ = 1, n or 4 do TIEMPO(1) end end

local mapaFin, xFin, yFin = mapaDe(VJ.hasta)

if TOMTOM then
  PASO("con TomTom: su /way sigue siendo suyo y «/alfa way» funciona", function()
    REVISA(rawget(_G, "SLASH_ALFAWAY1") == nil, "Alfa le quitó «/way» a TomTom")
    REVISA(SlashCmdList.TOMTOM_WAY ~= nil and SlashCmdList.ALFAWAY == nil, "Alfa registró su propio /way con TomTom cargado")
    SlashCmdList.ALFA(("way #%d %.1f %.1f %s"):format(mapaFin, xFin, yFin, VJ.nombre))
    pasos(3)
    local t = V.DestinoActual()
    REVISA(t and t.map == mapaFin, "«/alfa way» no puso la flecha con TomTom cargado")
    REVISA(S.Hay(vista(), VJ.palabra), "con TomTom la flecha no dice el viaje: " .. table.concat(vista(), " | "))
  end)
  PASO("con TomTom: la meta se copia a TomTom («Copiar a TomTom»)", function()
    REVISA(N.Ajuste("nav.tomtom") == true, "«Copiar a TomTom» no viene prendido")
    local p = tomtom.puntos[#tomtom.puntos]
    REVISA(p, "«Copiar a TomTom» está prendido y TomTom no recibió la meta de la flecha")
    if p then
      REVISA(p[1] == mapaFin and math.abs(p[2] - xFin / 100) < 0.01 and math.abs(p[3] - yFin / 100) < 0.01,
        ("TomTom recibió otro lugar: %s %.3f,%.3f"):format(tostring(p[1]), p[2] or -1, p[3] or -1))
      REVISA(type(p[4]) == "table" and p[4].persistent == false and p[4].title == VJ.nombre, "el punto de TomTom no lleva el nombre o se guardaría entre sesiones")
    end
    -- un punto que puso el jugador en TomTom
    local suyo = TomTom:AddWaypoint(1411, 0.5, 0.5, { title = "Mío" })
    local n = #tomtom.puntos
    -- otro destino: el de Alfa se cambia; el del jugador queda
    V.Destino(1411, 30, 30, "Otro lugar")
    pasos(1)
    REVISA(#tomtom.puntos == n + 1, "con otro destino TomTom no recibió el nuevo")
    REVISA(p and not tomtom.vivos[p], "el punto viejo de Alfa se quedó en TomTom")
    REVISA(tomtom.vivos[suyo], "Alfa quitó un punto de TomTom que puso el jugador")
    -- el mismo destino otra vez: nada se rehace
    local q0 = tomtom.quitados
    for _ = 1, 3 do TIEMPO(1) end
    REVISA(tomtom.quitados == q0 and #tomtom.puntos == n + 1, "con el mismo destino Alfa rehizo el punto de TomTom")
    -- sin destino: se va el de Alfa
    V.Borrar()
    pasos(1)
    REVISA(tomtom.puntos[n + 1] and not tomtom.vivos[tomtom.puntos[n + 1]], "al quitar el destino el punto de Alfa se quedó en TomTom")
    REVISA(tomtom.vivos[suyo], "al quitar el destino Alfa quitó el punto del jugador")
  end)
  PASO("con TomTom: «Usar la flecha de TomTom» aparta la de Alfa caminando; el viaje sigue con su tarjeta", function()
    local Ar = V.Flecha()
    N.PonerAjuste("nav.useTomTomArrow", true)
    V.Destino(mapaDe(yo), 60, 60, "Cerca")
    pasos(3)
    REVISA(Ar.EstaApartada(), "con la flecha de TomTom, la de Alfa no se apartó caminando")
    REVISA(not flecha:IsMouseEnabled(), "apartada, la flecha de Alfa sigue tomando el ratón")
    REVISA(tomtom.flecha == tomtom.puntos[#tomtom.puntos], "la flecha de TomTom no va al punto de Alfa")
    RATON_LIMPIO("con la flecha apartada")
    -- un viaje con tramos: la tarjeta es de Alfa
    SlashCmdList.ALFA(("way #%d %.1f %.1f %s"):format(mapaFin, xFin, yFin, VJ.nombre))
    pasos(3)
    REVISA(not Ar.EstaApartada(), "en un viaje a otro continente la flecha de Alfa se apartó")
    REVISA(S.Hay(vista(), VJ.palabra), "en un viaje con la flecha de TomTom no salió el viaje de Alfa")
    N.PonerAjuste("nav.useTomTomArrow", false)
    V.Destino(mapaDe(yo), 60, 60, "Cerca")
    pasos(3)
    REVISA(not Ar.EstaApartada() and flecha:IsMouseEnabled(), "al apagar la flecha de TomTom, la de Alfa no volvió")
    V.Borrar()
    pasos(1)
  end)
  PASO("«Usar solo una flecha» del diagnóstico deja la flecha de TomTom guiando", function()
    local Dg = NS_OF("Alfa_Bienvenida").Diagnostico
    local fila
    for _, x in ipairs(Dg and Dg.LISTA or Dg and Dg.CONFLICTOS or {}) do if x.id == "tomtom" then fila = x end end
    if not fila then
      -- (la lista es local del módulo: se aplican sus claves como lo hace su botón)
      fila = { claves = { ["nav.tomtom"] = true, ["nav.useTomTomArrow"] = true } }
      local f2 = io.open("src/Alfa_Bienvenida/Diagnostico.lua", "rb")
      local src = f2 and f2:read("*a") or ""
      if f2 then f2:close() end
      REVISA(src:find('%["nav%.tomtom"%] = true, %["nav%.useTomTomArrow"%] = true'), "el botón del diagnóstico no prende las dos claves que hacen falta")
    end
    N.PonerAjuste("nav.tomtom", false)
    for k, v in pairs(fila.claves) do N.PonerAjuste(k, v) end
    V.Destino(mapaDe(yo), 60, 60, "Cerca")
    pasos(3)
    REVISA(V.Flecha().EstaApartada(), "tras «Usar solo una flecha» siguen dos flechas")
    N.PonerAjuste("nav.useTomTomArrow", false)
    V.Borrar()
    pasos(1)
  end)
  PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
  S.Fin()
  return
end

if FASE == "1" then
  PASO("1. «/way» pone el destino y la flecha arma el viaje", function()
    REVISA(rawget(_G, "SLASH_ALFAWAY1") == "/way" and SlashCmdList.ALFAWAY, "sin TomTom Alfa no registró «/way»")
    REVISA(mapaFin, "el destino no cae en ningún mapa")
    SlashCmdList.ALFAWAY(("#%d %.1f %.1f %s"):format(mapaFin, xFin, yFin, VJ.nombre))
    pasos(3)
    local t = V.DestinoActual()
    REVISA(t and t.map == mapaFin and t.label == VJ.nombre, "«/way» no puso la flecha en " .. VJ.nombre)
    REVISA(flecha and flecha:IsVisible(), "la flecha no está a la vista")
    local tt = tipos()
    REVISA(tt:find(VJ.medio, 1, true), "el viaje no va en " .. VJ.medio .. ": [" .. tt .. "]")
    REVISA(S.Hay(vista(), VJ.palabra), "la flecha no dice el transporte: " .. table.concat(vista(), " | "))
    SlashCmdList.ALFAWAY("reset")
    pasos(2)
    -- (1.5.0: con la guía que Alfa elige al entrar, como en el juego, la flecha vuelve a ella)
    local tr = V.DestinoActual()
    local G0 = rawget(_G, "AlfaGuia")
    REVISA(tr == nil or (G0 and G0.EsMiDestino and G0.EsMiDestino(tr)), "«/way reset» no quitó la flecha: " .. tostring(tr and tr.label))
  end)

  PASO("2. «Llévame a…»: el viaje y la tarjeta camino al muelle", function()
    SlashCmdList.ALFA("llevame " .. VJ.lugar)
    pasos(2)
    if not V.ViajeActual() then
      -- (más de un lugar con ese nombre: la ventana con la búsqueda; el jugador da clic en el primero)
      local v = rawget(_G, "AlfaRutasLlevame")
      REVISA(v and v:IsVisible(), "«/alfa llevame " .. VJ.nombre .. "» no viajó ni abrió «Llévame a…»")
      local b = v and S.Clic(VJ.lugar, v)
      REVISA(b, "en «Llévame a…» no hay un lugar con «" .. VJ.lugar .. "»")
      pasos(2)
      if v then v:Hide() end
    end
    REVISA(V.ViajeActual(), "«Llévame a…» no empezó el viaje")
    local dichos = {}
    for _, a in ipairs(S.avisos) do dichos[#dichos + 1] = a.titulo .. ": " .. a.texto end
    for _, l in ipairs(S.chat) do dichos[#dichos + 1] = l end
    -- (1.9.1, 36: con el recuadro a la vista no se repite en un aviso: lo dice el recuadro)
    local Ln = NS_OF("Alfa_Rutas").Lineas
    REVISA(S.Dicho("Vamos a") > 0 or (Ln and Ln.ALaVista()), "«Llévame a…» no dijo a dónde vamos (dijo: " .. table.concat(dichos, " / ") .. ")")
    local tt = tipos()
    REVISA(tt:find(VJ.medio, 1, true), "«Llévame a…» no va en " .. VJ.medio .. ": [" .. tt .. "]")
    -- a 150 yardas del muelle, caminando: la tarjeta dice lo que sigue
    local legs, ci = V.Tramos()
    local pie = legs and legs[ci]
    if not (pie and pie.kind == "walk") then REVISA(false, "el primer tramo no es a pie") return end
    local dx, dy = pie.from.wx - pie.to.wx, pie.from.wy - pie.to.wy
    local d = math.sqrt(dx * dx + dy * dy)
    if d > 150 then yo.c, yo.wx, yo.wy = pie.to.c, pie.to.wx + dx / d * 150, pie.to.wy + dy / d * 150 end
    pasos(4)
    local Ar = V.Flecha and V.Flecha()
    local tj = Ar and Ar.Tarjeta and Ar.Tarjeta()
    REVISA(tj and not tj.cerrada, "camino al muelle no está la tarjeta del viaje")
    local tx = S.Textos(rawget(_G, "AlfaNavViaje"))
    REVISA(S.Hay(tx, VJ.palabra) or S.Hay(tx, VJ.nombre), "la tarjeta camino al muelle no dice el transporte: " .. table.concat(tx, " | "))
    print("   camino: " .. table.concat(tx, " | "))
  end)

  PASO("3. en el muelle: la espera y «Saltar este tramo»", function()
    local legs, ci = V.Tramos()
    local pie = legs and legs[ci]
    if not (pie and pie.kind == "walk") then REVISA(false, "sin tramo a pie al muelle") return end
    yo.c, yo.wx, yo.wy = pie.to.c, pie.to.wx, pie.to.wy
    TIEMPO_CORTO(0.6)
    legs, ci = V.Tramos()
    local leg = legs and legs[ci]
    REVISA(leg and leg.kind == VJ.medio, "en el muelle el tramo de ahora no es el transporte: " .. tostring(leg and leg.kind))
    -- (en el muelle Alfa ya te cuenta a bordo: la tarjeta de la espera unos segundos y se va sola)
    local Ar = V.Flecha and V.Flecha()
    local tj = Ar and Ar.Tarjeta and Ar.Tarjeta()
    REVISA(tj and not tj.cerrada and (tj.estado == "muelle" or tj.estado == "abordo"), "llegando al muelle no salió la tarjeta de la espera: " .. tostring(tj and tj.estado))
    local tx = S.Textos(rawget(_G, "AlfaNavViaje"))
    REVISA(S.Hay(tx, VJ.nombre) or S.Hay(tx, VJ.palabra), "la tarjeta del muelle no dice a dónde: " .. table.concat(tx, " | "))
    print("   muelle: " .. table.concat(tx, " | "))
    -- el menú de la flecha (clic derecho) ofrece no tomarlo
    local Fl = NS_OF("Alfa_Rutas").Flecha
    local hay = false
    for _, o in ipairs(Fl and Fl.Opciones and Fl.Opciones() or {}) do if o.texto == "Saltar este tramo" then hay = true end end
    REVISA(hay, "esperando en el muelle, el menú de la flecha no ofrece «Saltar este tramo»")
  end)

  -- Sale del juego a medio viaje: lo guardado (y dónde estaba, para la fase 2).
  AlfaCharDB = AlfaCharDB or {}
  local t = V.DestinoActual()
  AlfaCharDB.serie150 = { c = yo.c, wx = yo.wx, wy = yo.wy, map = t and t.map, x = t and t.x, y = t and t.y }
  FIRE_EVENT("PLAYER_LOGOUT")
else
  PASO("3. tras /reload, el viaje sigue en el mismo tramo", function()
    pasos(4)
    local t = V.DestinoActual()
    local antes = type(AlfaCharDB) == "table" and AlfaCharDB.serie150 or {}
    REVISA(antes.map, "la fase 1 no dejó su destino (¿corrió?)")
    REVISA(t and t.map == antes.map and t.x == antes.x and t.y == antes.y, "tras /reload se perdió el destino de «Llévame a…»")
    local legs, ci = V.Tramos()
    local leg = legs and legs[ci]
    REVISA(leg and leg.kind == VJ.medio, "tras /reload el tramo de ahora es " .. tostring(leg and leg.kind) .. " (iba en el " .. VJ.medio .. ")")
    REVISA(V.ViajeActual(), "tras /reload ya no es un viaje de «Llévame a…» (no terminará al llegar)")
    -- (a bordo la tarjeta ya se fue sola: lo que queda es saber en qué vas)
    local Ar = V.Flecha and V.Flecha()
    local tj = Ar and Ar.Tarjeta and Ar.Tarjeta()
    REVISA(tj and tj.kind == VJ.medio, "tras /reload la flecha no sabe que vas en " .. VJ.medio .. ": " .. tostring(tj and tj.kind))
  end)

  PASO("4. sube, cruza, baja y llega: la placa de llegada", function()
    local legs, ci = V.Tramos()
    local leg = legs and legs[ci]
    if not (leg and leg.kind == VJ.medio) then REVISA(false, "no hay tramo de transporte") return end
    -- a bordo: en el muelle, luego la pantalla de carga y el otro lado
    pasos(2)
    FIRE_EVENT("LOADING_SCREEN_ENABLED")
    yo.c, yo.wx, yo.wy = leg.to.c, leg.to.wx, leg.to.wy
    FIRE_EVENT("LOADING_SCREEN_DISABLED")
    FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
    pasos(5)
    legs, ci = V.Tramos()
    local ahora = legs and legs[ci]
    -- (al bajar, tras la pantalla de carga, el resto se planea desde el muelle: solo a pie)
    REVISA(ahora and ahora.kind == "walk", "al bajar del " .. VJ.medio .. " lo que sigue no es a pie: " .. tostring(ahora and ahora.kind))
    REVISA(not tipos():find(VJ.medio, 1, true) or ci > 1, "al bajar quiere volver a subir al " .. VJ.medio .. ": [" .. tipos() .. "]")
    local t = V.DestinoActual()
    local tc, tx0, ty0 = V.MundoDestino()
    if tc then yo.c, yo.wx, yo.wy = tc, tx0, ty0 end
    TIEMPO_CORTO(0.6)
    local Ar = V.Flecha and V.Flecha()
    local ll = Ar and Ar.Llegada and Ar.Llegada()
    REVISA(ll, "al llegar no salió la placa de llegada")
    REVISA(ll and S.Limpio(ll.sobre or ""):upper():find("LLEGASTE", 1, true), "la placa de llegada no dice «Llegaste»: " .. tostring(ll and ll.sobre))
    print("   llegada: " .. tostring(ll and ll.sobre) .. " / " .. tostring(ll and ll.nota))
    local chat0 = #S.chat
    if os.getenv("BANCO_DEPURAR") then
      for _, k in ipairs({ "Terminar", "Soltar", "Borrar" }) do
        local f0 = V[k]
        V[k] = function(...) print("   DEP V." .. k, debug.traceback("", 2):sub(1, 700)) return f0(...) end
      end
    end
    pasos(2)
    REVISA(not V.ViajeActual() and V.DestinoActual() ~= t, "al llegar, el viaje de «Llévame a…» no terminó")
    local dijo = {}
    for i = chat0 + 1, #S.chat do dijo[#dijo + 1] = S.chat[i] end
    REVISA(S.Dicho("la flecha vuelve") > 0, "al llegar no dijo que la flecha vuelve a la guía (dijo: " .. table.concat(dijo, " / ") .. ")")
  end)

  PASO("5. «/alfa skipleg» deja fuera el transporte y planea el resto", function()
    yo.c, yo.wx, yo.wy = VJ.desde.c, VJ.desde.wx, VJ.desde.wy
    SlashCmdList.ALFAWAY(("#%d %.1f %.1f %s"):format(mapaFin, xFin, yFin, VJ.nombre))
    pasos(3)
    local legs, ci = V.Tramos()
    local pie = legs and legs[ci]
    if not (pie and pie.to) then REVISA(false, "no armó el viaje otra vez") return end
    yo.c, yo.wx, yo.wy = pie.to.c, pie.to.wx, pie.to.wy
    pasos(4)
    local antes, firmaAntes = tipos(), firma()
    SlashCmdList.ALFA("skipleg")
    pasos(4)
    legs, ci = V.Tramos()
    local despues, firmaDespues = tipos(), firma()
    local leg = legs and legs[ci]
    REVISA(not (leg and leg.kind == VJ.medio and legs[ci].to and math.abs(legs[ci].to.wx - pie.to.wx) < 1), "tras saltar sigue en el mismo transporte")
    print(("   antes [%s] -> después [%s]"):format(antes, despues))
    print(("   firma: %s -> %s"):format(firmaAntes, firmaDespues))
    REVISA(firmaAntes ~= firmaDespues, "saltar el tramo no cambió el viaje")
    REVISA(V.DestinoActual() and V.DestinoActual().map == mapaFin, "saltar el tramo perdió el destino")
  end)
end

if FASE == "2" then
  PASO("6. el punto del juego («nav.blizzardWaypoint») sin TomTom", function()
    REVISA(rawget(_G, "TomTom") == nil, "TomTom está cargado en la escena sin TomTom")
    REVISA(juego.puesto == nil, "sin pedirlo, Alfa puso el punto del juego")
    N.PonerAjuste("nav.blizzardWaypoint", true)
    V.Destino(1411, 40, 40, "Punto")
    pasos(1)
    local p = juego.puesto
    REVISA(p and p.uiMapID == 1411, "con «nav.blizzardWaypoint» no se puso el punto del juego")
    REVISA(juego.seguido == true, "el punto del juego no quedó seguido")
    V.Borrar()
    pasos(1)
    REVISA(juego.puesto == nil, "al quitar el destino se quedó el punto del juego de Alfa")
    -- uno que puso el jugador no se quita
    V.Destino(1411, 40, 40, "Punto")
    pasos(1)
    juego.puesto = { uiMapID = 1429, position = { x = 0.1, y = 0.1 } }
    V.Borrar()
    pasos(1)
    REVISA(juego.puesto and juego.puesto.uiMapID == 1429, "Alfa quitó el punto del juego que puso el jugador")
    N.PonerAjuste("nav.blizzardWaypoint", false)
  end)
end

PASO("nada se bloqueó ni salió a otros", function()
  REVISA(#S.bloqueos == 0, "bloqueos: " .. table.concat(S.bloqueos, "; "))
  REVISA(#S.enviados == 0, "salió algo a otros: " .. table.concat(S.enviados, "; "))
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
S.Fin(tipos())
