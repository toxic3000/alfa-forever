-- Prueba de la 1.5.0 (bug de Toxic en el juego): «la flecha también mal, me hizo una ruta
-- larguísima para algo que está cerca, ruta sin sentido».
--
-- Toxic (humano, nivel 34) en Los Humedales (20.2, 46.4), guía «Vega de Tuercespina 30-40»,
-- paso «Completa "El diplomático desaparecido"» (H1249=0,-3823,-828: junto a Puerto de
-- Menethil, a ~560 yd). La flecha lo mandaba al maestro de vuelo de Menethil para volar a
-- Colina del Centinela (Páramos de Poniente): el punto de la guía, que ya viene en yardas del
-- mundo, se pasaba a un mapa (AlfaDatos.EnMapa: C_Map.GetMapPosFromWorldPos sin mapa) y de
-- vuelta al mundo; sin mapa pedido el juego puede contestar un mapa que NO contiene el punto
-- (fuera de 0-1) y al volver el lugar sale en otro lado. Ahora:
--   1. la guía le da a la flecha el punto del mundo tal cual (V.Destino op.mundo): la ruta va ahí;
--   2. AlfaDatos.EnMapa revisa lo que contesta el juego (dentro del mapa y de vuelta en el mismo
--      lugar) y si no, busca la zona que lo contiene (AD.ZonaQueContiene).
--   3. Barrido: cada misión de las guías de nivel 1-40 de la Alianza y de la Horda, la ruta de la
--      flecha desde el paso de antes: ninguna mide más de 3 veces la línea recta en el mismo
--      continente ni sale del continente si la meta está en el mismo.
-- Falla con HEAD: el paso 1 (la ruta pasa por un vuelo de miles de yardas).
PRUEBA_AREA("1.5.0 rutas sanas")
local f = io.open("tools/banco/serie150_comun.lua", "rb") assert(loadstring(f:read("*a"), "@serie150_comun.lua"))() f:close()
PRUEBA_ENTRAR()
local N = AlfaNucleo
local G = rawget(_G, "AlfaGuia")
local V = N.Viaje
local Cl = N.Cliente
local AD = rawget(_G, "AlfaDatos")
local VP = V and V._p
local format, sqrt, abs = string.format, math.sqrt, math.abs

REVISA(G and V and AD and AD.Cargar and AD.Cargar(), "faltan AlfaGuia, N.Viaje o Alfa_Datos")
if not (G and V and AD) then PRUEBA_FIN() return end

UnitFactionGroup = function() return "Alliance", "Alianza" end
UnitRace = function() return "Humano", "Human", 1 end
UnitLevel = function() return 34 end
local yo = { c = 0, wx = -3426.8, wy = -1224.9 } -- Los Humedales 20.2, 46.4 (tools/mapas.json)
Cl.PosicionJugador = function() return yo.c, yo.wx, yo.wy end
Cl.EnInstancia = function() return false end
local function V2(x, y) return { x = x, y = y, GetXY = function(s) return s.x, s.y end } end
local function XY(v) if type(v.GetXY) == "function" then return v:GetXY() end return v.x, v.y end

-- El juego «raro»: sin mapa pedido contesta Páramos de Poniente (1436) aunque el punto no
-- caiga ahí (fuera de 0-1), y de un mapa al mundo no sale de sus bordes (0-1).
local CM = C_Map
local origDe, origA = CM.GetMapPosFromWorldPos, CM.GetWorldPosFromMapPos
local W = Cl.MARCOS_ERA and rawget(Cl.MARCOS_ERA, 1436)
REVISA(W and rawget(Cl.MARCOS_ERA, 1437), "faltan los marcos de Los Humedales y Poniente (tools/mapas.json)")
local function raro(si)
  if not si then CM.GetMapPosFromWorldPos, CM.GetWorldPosFromMapPos = origDe, origA return end
  CM.GetMapPosFromWorldPos = function(c, pos, mapa)
    if mapa then return origDe(c, pos, mapa) end
    local wx, wy = XY(pos)
    if c ~= W.c then return origDe(c, pos) end
    return 1436, V2((wy - W.left) / (W.right - W.left), (wx - W.top) / (W.bottom - W.top))
  end
  CM.GetWorldPosFromMapPos = function(mapa, pos)
    local x, y = XY(pos)
    x, y = math.max(0, math.min(1, x)), math.max(0, math.min(1, y))
    return origA(mapa, V2(x, y))
  end
end

C_Map.GetBestMapForUnit = function() return 1437 end
local QL = C_QuestLog
local enLog = { [1249] = true }
QL.IsOnQuest = function(q) return enLog[q] == true end
QL.ReadyForTurnIn = function() return false end
QL.IsComplete = QL.ReadyForTurnIn
QL.GetQuestObjectives = function() return {} end
QL.GetNumQuestLogEntries = function() return 1, 1 end
QL.GetInfo = function(i) return i == 1 and { questID = 1249, isHeader = false } or nil end

local MENETHIL = { c = 0, wx = -3823, wy = -828 }
local function yardas(c1, x1, y1, c2, x2, y2)
  if c1 ~= c2 then return nil end
  return sqrt((x1 - x2) ^ 2 + (y1 - y2) ^ 2)
end

PASO("1. «El diplomático desaparecido» desde Los Humedales: a pie, no un vuelo a Poniente", function()
  raro(true)
  if VP.Olvidar then VP.Olvidar() end
  if VP.OlvidarMundoDestino then VP.OlvidarMundoDestino() end
  G.Registrar({ id = "prueba/diplomatico", esquema = 1, faccion = "A", niveles = { 30, 40 }, zona = 1437,
    categoria = "prueba", pasos = "H1249=0,-3823,-828,30\n" })
  G.Abrir("prueba/diplomatico")
  FIRE_EVENT("QUEST_LOG_UPDATE") RUN_TIMERS(3) TIEMPO(2)
  local mapa, x, y = G.Destino()
  REVISA(mapa == 1437, format("el punto de la guía no quedó en Los Humedales: %s %s,%s", tostring(mapa), tostring(x), tostring(y)))
  local t = V.DestinoActual()
  REVISA(t and G.EsMiDestino(t), "la flecha no tiene el destino de la guía")
  local c, wx, wy = V.MundoDestino()
  local d = c and yardas(c, wx, wy, MENETHIL.c, MENETHIL.wx, MENETHIL.wy)
  REVISA(d and d < 60, format("la flecha no va a Menethil: %s %s,%s (a %s yd)", tostring(c), tostring(wx), tostring(wy), tostring(d and math.floor(d))))
  local r = V.Ruta()
  local kinds, total = {}, 0
  for _, l in ipairs(r or {}) do kinds[#kinds + 1] = l.tipo total = total + (l.segundos or 0) end
  REVISA(r and #r >= 1 and total < 180 and not table.concat(kinds, ","):find("vuelo"),
    format("la ruta a 560 yd no es a pie: %s (%d s)", table.concat(kinds, ","), total))
  local dist = V.DistanciaDestino()
  REVISA(dist and dist < 800, "el rastreador diría otra distancia: " .. tostring(dist and math.floor(dist)))
  raro(false)
end)

PASO("2. AlfaDatos.EnMapa no se cree un mapa que no contiene el punto", function()
  raro(true)
  local ui, x, y = AD.EnMapa(MENETHIL.c, MENETHIL.wx, MENETHIL.wy)
  REVISA(ui == 1437 and x and x >= 0 and x <= 100 and y >= 0 and y <= 100,
    format("EnMapa contestó %s %s,%s (debía ser Los Humedales)", tostring(ui), tostring(x), tostring(y)))
  raro(false)
  local ui2 = AD.EnMapa(MENETHIL.c, MENETHIL.wx, MENETHIL.wy)
  REVISA(ui2 == 1437, "con el juego normal EnMapa dejó de dar Los Humedales: " .. tostring(ui2))
end)

-- Bug de Toxic (Bosque del Ocaso): ya revivido, la flecha seguía «Vuelve a tu cuerpo (50 s
-- corriendo)» y el rastreador ponía «14 yd al este» bajo el paso de la guía. La flecha al cuerpo
-- de Lya (un destino propio) quedaba DEBAJO del cuerpo sostenido de Comodidades; al revivir, Lya
-- solo la quitaba si era la de encima, y al dejar de sostener volvía a salir. Y la paridad con la
-- 1.4.6: al revivir la flecha vuelve a lo de antes (el paso de la guía o lo puesto a mano), no se
-- queda vacía. La muerte va en el orden del juego (fiel.lua): al liberar llega PLAYER_ALIVE siendo
-- fantasma; al volver al cuerpo, solo PLAYER_UNGHOST.
local _, px, py = AD.EnMapa(yo.c, yo.wx, yo.wy)
C_Map.GetPlayerMapPosition = function() return V2(px / 100, py / 100) end
local LY = NS_OF("Alfa_Lya")
local Mu = LY and LY.Muerte
local function morirYVolver(revivir)
  FIEL_MORIR()
  TIEMPO(1)
  FIEL_LIBERAR()
  for _ = 1, 4 do TIEMPO(3) RUN_TIMERS(3) end
  -- Lya pone su flecha al cuerpo (sola o con su botón «Vuelve a tu cuerpo»), y Comodidades la suya.
  REVISA(Mu and Mu.Flecha and Mu.Flecha(Mu.Consejo()), "Lya no puso la flecha al cuerpo")
  local muerto = V.DestinoActual()
  REVISA(muerto and muerto.label and (muerto.label:find("cuerpo", 1, true)), "de espíritu la flecha no fue a tu cuerpo: " .. tostring(muerto and muerto.label))
  revivir()
  for _ = 1, 3 do TIEMPO(1) RUN_TIMERS(3) end
end

PASO("4. al revivir, la flecha, el rastreador y el mapa vuelven al destino de la guía", function()
  REVISA(rawget(_G, "FIEL_MORIR"), "falta la muerte del juego fiel (fiel.lua)")
  local guia = V.DestinoActual()
  REVISA(guia and G.EsMiDestino(guia), "antes de morir la flecha no iba a la guía")
  morirYVolver(FIEL_VOLVER_AL_CUERPO)
  local t = V.DestinoActual()
  REVISA(t and G.EsMiDestino(t), "ya vivo, la flecha no volvió a la guía: " .. tostring(t and t.label))
  -- Una sola fuente: el rastreador y el mapa leen el mismo destino que la flecha.
  local _, _, label = AlfaRuta.Distancia()
  REVISA(t and label == t.label, format("el rastreador dice otra meta que la flecha: %s / %s", tostring(label), tostring(t and t.label)))
  local r = V.Ruta()
  local ult = r and r[#r]
  local c, wx, wy = V.MundoDestino()
  REVISA(ult and c and yardas(ult.hasta.c, ult.hasta.wx, ult.hasta.wy, c, wx, wy) < 1, "la línea del mapa no termina donde apunta la flecha")
  -- y con el ángel (CONFIRM_XP_LOSS y PLAYER_UNGHOST)
  morirYVolver(FIEL_ANGEL)
  t = V.DestinoActual()
  REVISA(t and G.EsMiDestino(t), "tras el ángel la flecha no volvió a la guía: " .. tostring(t and t.label))
end)

PASO("4b. al revivir vuelve lo que pusiste a mano (como la 1.4.6)", function()
  local mio = V.Destino(1437, 30, 30, "Mi punto")
  REVISA(V.DestinoActual() == mio, "no quedó el destino a mano")
  morirYVolver(FIEL_VOLVER_AL_CUERPO)
  local t = V.DestinoActual()
  REVISA(t == mio, "ya vivo, la flecha no volvió a lo puesto a mano: " .. tostring(t and t.label))
  V.Soltar()
  for _ = 1, 2 do TIEMPO(1) RUN_TIMERS(3) end
  t = V.DestinoActual()
  REVISA(t and G.EsMiDestino(t), "al soltar lo tuyo la flecha no volvió a la guía")
end)

---------------------------------------------------------------------------
-- 3. El barrido: todas las misiones de nivel 1-40 de las dos facciones
---------------------------------------------------------------------------
local function barrer(faccion)
  local red = VP.Red and VP.Red()
  local conocidos = {}
  for _, nd in ipairs(red and red.lista or {}) do conocidos[nd.id] = true end
  local malas, rutas, guias = {}, 0, 0
  local P = G._p
  for _, g in ipairs(G.Lista({ ocultas = true })) do
    if g.categoria == "nivel" and (g.faccion == nil or g.faccion == faccion:sub(1, 1)) and (tonumber(g.desde) or 99) < 40 then
      local pasos = P.Pasos(g.id)
      if pasos then
        guias = guias + 1
        local desde
        for i, paso in ipairs(pasos) do
          local aqui
          for _, o in ipairs(paso.objetivos or {}) do
            if o.mision or o.tipo == "ir" or o.tipo == "volar" then
              local p = P.Lugar(o, desde and desde.c, desde and desde.wx, desde and desde.wy)
              if p and p.c and p.wx then aqui = p break end
            end
            if o.tipo == "piedra" and not o.fijar then aqui = nil desde = nil break end
          end
          if aqui and desde and aqui.c == desde.c then
            local recta = yardas(desde.c, desde.wx, desde.wy, aqui.c, aqui.wx, aqui.wy)
            if recta and recta >= 300 then
              local r = V.Ruta({ c = desde.c, wx = desde.wx, wy = desde.wy }, { c = aqui.c, wx = aqui.wx, wy = aqui.wy },
                { faccion = faccion == "Alliance" and 1 or 2, conocidos = conocidos, velocidad = 7 })
              rutas = rutas + 1
              local largo, fuera = 0, false
              for _, l in ipairs(r or {}) do
                if l.desde.c ~= desde.c or l.hasta.c ~= desde.c then fuera = true end
                largo = largo + (yardas(l.desde.c, l.desde.wx, l.desde.wy, l.hasta.c, l.hasta.wx, l.hasta.wy) or 0)
              end
              if r and (fuera or largo > 3 * recta) then
                local t = {}
                for _, l in ipairs(r) do
                  t[#t + 1] = format("%s %d,%d>%d,%d", l.tipo, l.desde.wx, l.desde.wy, l.hasta.wx, l.hasta.wy)
                end
                malas[#malas + 1] = format("%s paso %d: %d yd en línea recta, ruta %d yd%s [%s]", g.id, i, recta, largo,
                  fuera and " (sale del continente)" or "", table.concat(t, "; "))
              end
            end
          end
          if aqui then desde = aqui end
        end
      end
    end
  end
  return malas, rutas, guias
end

for _, fac in ipairs({ "Alliance", "Horde" }) do
  PASO("3. barrido " .. fac .. ": ninguna ruta de más de 3 veces la recta ni fuera del continente", function()
    UnitFactionGroup = function() return fac, fac end
    if VP.Olvidar then VP.Olvidar() end
    local malas, rutas, guias = barrer(fac)
    print(format("barrido %s: %d guías, %d rutas, %d malas", fac, guias, rutas, #malas))
    REVISA(guias > 0 and rutas > 100, format("el barrido no encontró guías o rutas (%d, %d)", guias, rutas))
    for k = 1, math.min(#malas, 15) do print("  " .. malas[k]) end
    REVISA(#malas == 0, format("%d rutas sin sentido en %s (arriba las primeras)", #malas, fac))
  end)
end

PRUEBA_FIN()
