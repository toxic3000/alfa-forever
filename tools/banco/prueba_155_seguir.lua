-- Prueba de la 1.5.5 (equipo G, segunda ronda): la flecha que sigue y regresa.
--
-- Lo que encontró el análisis de la navegación (docs/notas-1.5.5/analisis-navegacion.md):
--   NAV3  si el mapa a pie (Senderos) fallaba una vez («sin camino», «lejos»), la flecha seguía
--         la red de antes (los caminos de bots: mediana 1,49 veces la recta) todo el viaje y no
--         volvía a preguntar, salvo con el paquete aún por cargar.
--   NAV6  desde la 1.5.0 nadie emite STEP_CHANGED: un «Llévame», un clic en el mapa o «Guíame»
--         nunca le devolvía la flecha a la guía; la guía pasaba al paso siguiente y la flecha no.
--   NAV4  Hoy decía la recta (584 yd) y la flecha lo que queda por el camino (2494 yd).
--   NAV11 cada quien contaba el tiempo a su manera (recta / 7, con o sin × 1,25).
-- Con el código de antes falla en los pasos 1, 3, 4, 5, 6, 7, 8 y 9 (tools/falla_antes.py --ver).
-- 1.5.8 (integración): NAV3 en el diseño nuevo: cuando el mapa a pie falla, la flecha va derecho con «sin
-- camino a pie» (ya nunca la red de los bots, que en Elwynn mide más de 1,6 veces la recta) y vuelve a
-- preguntar por las mismas señales: al moverte, al salir de un edificio, al cambiar de piso y tras un fallo
-- de paso (Seguir.lua: reintentarFallo y senalFallo). El mapa a pie simulado es un V.PedirCamino falso.
PRUEBA_AREA("1.5.5 la flecha que sigue y regresa")
Alfa.Hidden = function() return false end
PRUEBA_ENTRAR()
local N = AlfaNucleo
local B = AlfaBase
local V = N.Viaje
local Cl = N.Cliente
local VP = V and V._p
local S = VP and VP.S
local G = rawget(_G, "AlfaGuia")
local format, sqrt, floor, abs = string.format, math.sqrt, math.floor, math.abs

-- El mundo: Elwynn en yardas (como prueba_150_motor_guias), un humano de nivel 12.
local ELWYNN = { c = 0, top = -7939.583, left = 1535.417, bottom = -10254.166, right = -1935.417 }
local function V2(x, y) return { x = x, y = y, GetXY = function(s) return s.x, s.y end } end
local function XY(v) if v.GetXY then return v:GetXY() end return v.x, v.y end
local CM = C_Map
local viejoMapa = { CM.GetMapPosFromWorldPos, CM.GetWorldPosFromMapPos, CM.GetBestMapForUnit, CM.GetPlayerMapPosition }
CM.GetMapPosFromWorldPos = function(c, pos)
  local wx, wy = XY(pos)
  local f = ELWYNN
  if c ~= f.c then return nil end
  local px, py = (f.left - wy) / (f.left - f.right), (f.top - wx) / (f.top - f.bottom)
  if px < 0 or px > 1 or py < 0 or py > 1 then return nil end
  return 1429, V2(px, py)
end
CM.GetWorldPosFromMapPos = function(ui, pos)
  if ui ~= 1429 then return nil end
  local x, y = XY(pos)
  local f = ELWYNN
  return f.c, V2(f.top + (f.bottom - f.top) * y, f.left + (f.right - f.left) * x)
end
UnitFactionGroup = function() return "Alliance", "Alianza" end
UnitLevel = function() return 12 end
UnitRace = function() return "Humano", "Human", 1 end
local yo = { c = 0, wx = -9465, wy = 16.8, z = nil }
CM.GetBestMapForUnit = function() return 1429 end
CM.GetPlayerMapPosition = function() local _, p = CM.GetMapPosFromWorldPos(0, V2(yo.wx, yo.wy)) return p or V2(0.5, 0.5) end
rawset(Cl, "PosicionJugador", function() return yo.c, yo.wx, yo.wy end)
rawset(Cl, "EnInstancia", function() return false end)
rawset(Cl, "Orientacion", function() return 0 end)
UnitPosition = function() return yo.wx, yo.wy, yo.z or 0, 0 end
GetPlayerFacing = function() return 0 end
GetUnitSpeed = function() return 0, 7, 7, 4.72 end
local adentro = false
IsIndoors = function() return adentro end
-- (pasados los 30 s de la entrada: las búsquedas largas ya van enteras)
NOW = NOW + 40

-- La red de antes (los caminos de los bots), armada: es el último recurso.
if VP and VP.PrepararCaminos then for _ = 1, 40 do if VP.PrepararCaminos() then break end RUN_TIMERS(1) end end

-- El mapa a pie simulado (V.Sendero): falla donde diga `sen.falla` y si no da un camino con un
-- rodeo (sale 200 yd al este y luego a la meta). Con `sen.recuerda` guarda lo que no tuvo camino
-- (como su memoria de fallos): preguntar otra vez, con o sin op.leer, no es otra búsqueda. Con
-- op.leer (preguntar sin buscar) y sin nada guardado dice «no sé» (sinCache), como el de verdad.
local sen = { busquedas = 0, falla = nil, recuerda = true, fallo = false }
local function senderoFalso(c, x1, y1, x2, y2, out, alTerminar, z2, op)
  local leer = type(op) == "table" and op.leer
  local motivo = sen.falla and sen.falla(x1, y1)
  if motivo and sen.recuerda and sen.fallo then return nil, motivo end
  if leer then return nil, "sinCache" end
  sen.busquedas = sen.busquedas + 1
  if motivo then sen.fallo = true return nil, motivo end
  local mx, my = (x1 + x2) / 2, (y1 + y2) / 2 + 200
  local pts = { x1, y1, mx, my, x2, y2 }
  local yd = sqrt((mx - x1) ^ 2 + (my - y1) ^ 2) + sqrt((x2 - mx) ^ 2 + (y2 - my) ^ 2)
  return pts, yd
end
local function cerca(x, y, p, r) return sqrt((x - p[1]) ^ 2 + (y - p[2]) ^ 2) <= r end

-- 1.5.8 (integración): el seguidor ya no pregunta a V.Sendero sino a V.PedirCamino (una búsqueda por
-- destino: docs/notas-1.5.8/buscador.md) y, cuando el mapa a pie falla, ya no sigue la red de los bots (que
-- en Elwynn mide 1,6 veces la recta o más) sino que va DERECHO y lo dice («sin camino a pie»), y vuelve a
-- preguntar cuando algo puede cambiar la respuesta. Este es el mismo mapa a pie simulado, como V.PedirCamino:
-- falla donde diga `sen.falla` y si no da el camino con su rodeo; con `sen.recuerda`, lo que no tuvo camino
-- se recuerda (preguntar otra vez desde ahí no es otra búsqueda) salvo que quien pregunta diga que algo
-- cambió sin moverse (op.otraVez: saliste del edificio, cambiaste de piso, pasó el rato de un fallo de paso).
-- Lo que la prueba cuida es lo mismo que en la 1.5.5 (NAV3): nunca quedarse con el respaldo todo el viaje,
-- volver a preguntar al moverte, al salir, al cambiar de piso y tras un fallo de paso, y nunca en bucle.
local function pedirFalso(c, x1, y1, x2, y2, op)
  op = type(op) == "table" and op or {}
  local function fallo(m)
    return { estado = "fallo", motivo = m, version = 1, reintento = NOW, c = c, tx = x2, ty = y2, desde = { x = x1, y = y1 } }
  end
  if op.leer then return nil, "sinCache" end
  local motivo = sen.falla and sen.falla(x1, y1)
  if motivo and sen.recuerda and sen.fallo and not op.otraVez then return fallo(motivo) end
  sen.busquedas = sen.busquedas + 1
  if motivo then sen.fallo = true return fallo(motivo) end
  local mx, my = (x1 + x2) / 2, (y1 + y2) / 2 + 200
  local pts = { x1, y1, mx, my, x2, y2 }
  local yd = sqrt((mx - x1) ^ 2 + (my - y1) ^ 2) + sqrt((x2 - mx) ^ 2 + (y2 - my) ^ 2)
  return { estado = "listo", version = 1, pts = pts, yardas = yd, fino = 3, fuente = "senderos", c = c, tx = x2, ty = y2,
    desde = { x = x1, y = y1 } }
end
-- La flecha va derecho porque el mapa a pie no tuvo camino («sin camino a pie»), nunca por la red de antes.
local function derecho()
  local g = V.CaminoFlecha and V.CaminoFlecha()
  return S.camino == false and g ~= nil and g.fuente == "recta" and g.estado == "sinCamino"
end

local function limpio()
  if VP.OlvidarDestino then VP.OlvidarDestino() end
  S.legs, S.para, S.camino, S.llego, S.sucio, S.ci = nil, nil, nil, nil, false, 1
  S.abordo, S.salioEn, S.caminoEn, S.red, S.reintentos = false, nil, nil, nil, nil
  if VP.Olvidar then VP.Olvidar() end
  if VP.OlvidarMuestra then VP.OlvidarMuestra() end
  sen.busquedas, sen.falla, sen.recuerda, sen.fallo = 0, nil, true, false
  adentro, yo.z = false, nil
end
local function muestra(seg)
  NOW = NOW + (seg or 3)
  return V.Muestra()
end
-- Un paso hacia la meta (yardas).
local META = { c = 0, wx = -8913, wy = -133 } -- la Abadía de Villanorte, desde Villadorada
local function hacia(yd)
  local dx, dy = META.wx - yo.wx, META.wy - yo.wy
  local l = sqrt(dx * dx + dy * dy)
  yo.wx, yo.wy = yo.wx + dx / l * yd, yo.wy + dy / l * yd
end
local function fuente() return S.camino and S.camino.fuente or tostring(S.camino) end
local function conSenderos(fn)
  CON(V, { Sendero = senderoFalso, PedirCamino = pedirFalso, SenderosPendiente = function() return false end }, fn)
end

---------------------------------------------------------------------------
-- NAV3: la red de antes, el último recurso
---------------------------------------------------------------------------
PASO("1. NAV3: el mapa a pie falla una vez y, al moverte, se vuelve a pedir y gana", function()
  limpio()
  conSenderos(function()
    local salida = { yo.wx, yo.wy }
    sen.falla = function(x, y) return cerca(x, y, salida, 50) and "sinCamino" or nil end
    V.Destino(1429, 50, 50, "La Abadía", { mundo = META })
    muestra() muestra()
    REVISA(derecho(), "sin el mapa a pie la flecha no fue derecho con «sin camino a pie»: " .. fuente())
    REVISA(sen.busquedas == 1, "se buscó " .. sen.busquedas .. " veces antes de moverte (una basta)")
    -- 30 yd: poco; el mapa a pie no se vuelve a pedir
    hacia(30) muestra()
    REVISA(sen.busquedas == 1 and derecho(), format("a 30 yd ya se volvió a buscar (%d búsquedas, %s)", sen.busquedas, fuente()))
    -- 70 yd: otra salida; se vuelve a pedir y el mapa a pie gana
    hacia(40) muestra() muestra()
    REVISA(fuente() == "senderos", "te moviste 70 yd y la flecha sigue por la red de antes: " .. fuente())
    REVISA(sen.busquedas == 2, "búsquedas al moverte: " .. sen.busquedas .. " (se esperaban 2)")
  end)
end)

PASO("2. NAV3: sin búsquedas en bucle (lo que el mapa a pie ya sabe, el tiempo, la pelea)", function()
  limpio()
  conSenderos(function()
    -- «lejos» que el mapa a pie recuerda: parado 10 min y caminando 200 yd, ni una búsqueda más
    sen.falla = function() return "lejos" end
    V.Destino(1429, 50, 50, "La Abadía", { mundo = META })
    muestra() muestra()
    REVISA(derecho(), "con «lejos» la flecha no fue derecho con «sin camino a pie»: " .. fuente())
    for _ = 1, 60 do muestra(10) end
    REVISA(sen.busquedas == 1, "parado 10 min con «lejos» se buscó " .. sen.busquedas .. " veces")
    for _ = 1, 20 do hacia(10) muestra(2) end
    REVISA(sen.busquedas == 1, "con «lejos» que el mapa a pie ya sabe, caminando se buscó " .. sen.busquedas .. " veces")
    REVISA(not V.UltimaMuestra or V.UltimaMuestra() ~= nil, "sin muestra de la flecha")
  end)
  limpio()
  yo.wx, yo.wy = -9465, 16.8
  conSenderos(function()
    -- «lejos» que el mapa a pie olvida: cada vez que vuelve a fallar, más yardas antes de volver a pedir
    sen.falla, sen.recuerda = function() return "lejos" end, false
    V.Destino(1429, 50, 50, "La Abadía", { mundo = META })
    muestra() muestra()
    for _ = 1, 7 do hacia(70) muestra(2) muestra(2) end
    REVISA(sen.busquedas >= 3 and sen.busquedas <= 5, "en 490 yd con «lejos» se buscó " .. sen.busquedas .. " veces (se esperaban 3 a 5: cada vez más espacio)")
    -- en pelea: nada
    local b = sen.busquedas
    CON(_G, { InCombatLockdown = function() return true end }, function()
      for _ = 1, 10 do hacia(-40) muestra(5) end
    end)
    REVISA(sen.busquedas == b, "en pelea se buscó el camino " .. (sen.busquedas - b) .. " veces")
  end)
  yo.wx, yo.wy = -9465, 16.8
end)

PASO("3. NAV3: al salir de un edificio o cambiar de piso se vuelve a pedir", function()
  limpio()
  conSenderos(function()
    adentro = true
    sen.falla = function() return adentro and "sinCamino" or nil end
    V.Destino(1429, 50, 50, "La Abadía", { mundo = META })
    muestra() muestra()
    REVISA(derecho(), "bajo techo, sin camino, la flecha no fue derecho con «sin camino a pie»: " .. fuente())
    adentro = false
    muestra() muestra()
    REVISA(fuente() == "senderos", "saliste del edificio y la flecha sigue sin camino: " .. fuente())
  end)
  limpio()
  yo.wx, yo.wy = -9465, 16.8
  conSenderos(function()
    yo.z = 59
    sen.falla = function() return (yo.z or 0) < 80 and "sinCamino" or nil end
    V.Destino(1429, 50, 50, "La Abadía", { mundo = META })
    muestra() muestra()
    REVISA(derecho(), "desde el piso de abajo, sin camino, la flecha no fue derecho con «sin camino a pie»: " .. fuente())
    yo.z = 103
    muestra() muestra()
    REVISA(fuente() == "senderos", "subiste al piso de arriba y la flecha sigue sin camino: " .. fuente())
  end)
end)

PASO("4. NAV3: un fallo de paso se vuelve a pedir a los pocos segundos, sin moverte", function()
  limpio()
  conSenderos(function()
    local una = true
    sen.falla = function() if una then una = false return "error" end return nil end
    sen.recuerda = false
    V.Destino(1429, 50, 50, "La Abadía", { mundo = META })
    muestra() muestra()
    REVISA(derecho(), "con un error del mapa a pie la flecha no fue derecho con «sin camino a pie»: " .. fuente())
    for _ = 1, 8 do muestra(4) end
    REVISA(fuente() == "senderos", "pasados 30 s la flecha sigue sin camino tras un fallo de paso: " .. fuente())
    REVISA(V.CaminoDeLaFlecha and V.CaminoDeLaFlecha() == "senderos", "/alfa viaje no sabe por dónde camina la flecha")
  end)
end)

---------------------------------------------------------------------------
-- NAV6: la flecha vuelve a la guía
---------------------------------------------------------------------------
local GUIA = "prueba155/seguir"
local function pasoVivo() local i = G and G.PasoVivo and G.PasoVivo() return i end
local function deLaGuia() local t = V.DestinoActual() return t ~= nil and G.EsMiDestino(t) end
local function llegarAMeta(wx, wy)
  yo.wx, yo.wy = wx, wy
  local GP = G._p
  if GP and GP.RevisarLlegada then GP.RevisarLlegada() end
  RUN_TIMERS(3)
end
local function etiqueta() local t = V.DestinoActual() return t and t.label or "(nada)" end

PASO("5. NAV6: la guía avanza y la flecha vuelve a ella tras un «Llévame» terminado", function()
  limpio()
  REVISA(G and G.Registrar, "no está el motor de guías de Alfa")
  if not (G and G.Registrar) then return end
  G.Registrar({ id = GUIA, esquema = 1, faccion = "A", niveles = { 1, 60 }, zona = 1429, categoria = "prueba",
    pasos = "I=0,-9400,0,10\nI=0,-9350,-40,10\nI=0,-9300,-60,10\nI=0,-9250,-80,10\nI=0,-9200,-100,10\nI=0,-9150,-120,10\n" })
  yo.wx, yo.wy = -9465, 16.8
  G.Abrir(GUIA)
  RUN_TIMERS(3)
  REVISA(pasoVivo() == 1 and deLaGuia(), "la guía no puso su flecha en el paso 1: " .. tostring(pasoVivo()) .. " " .. etiqueta())
  -- «Llévame» de otro módulo: la flecha va ahí
  local mano = V.Destino(1429, 40, 60, "Llévame (otro módulo)", { mundo = { c = 0, wx = -9440, wy = 60 } })
  RUN_TIMERS(1)
  REVISA(V.DestinoActual() == mano, "el «Llévame» no quedó en la flecha")
  -- llegas
  yo.wx, yo.wy = -9440, 60
  muestra(1)
  RUN_TIMERS(1)
  REVISA(V.DestinoActual() == mano, "al llegar, sin que la guía avance, el «Llévame» se fue (debía quedarse)")
  -- vas a la meta del paso 1: la guía pasa al paso 2 y la flecha vuelve a ella
  llegarAMeta(-9400, 0)
  REVISA(pasoVivo() == 2, "la guía no pasó al paso 2: " .. tostring(pasoVivo()))
  REVISA(deLaGuia(), "la guía avanzó y la flecha sigue en el «Llévame» que ya terminaste: " .. etiqueta())
end)

PASO("6. NAV6: un «Llévame» en curso no se pisa; al llegar, la flecha vuelve a la guía", function()
  if not (G and G.EsMiDestino) then return end
  local mano = V.Destino(1429, 60, 30, "Llévame en curso", { mundo = { c = 0, wx = -9000, wy = 300 } })
  RUN_TIMERS(1)
  muestra(1)
  llegarAMeta(-9350, -40)
  REVISA(pasoVivo() == 3, "la guía no pasó al paso 3: " .. tostring(pasoVivo()))
  REVISA(V.DestinoActual() == mano, "la guía avanzó y pisó un «Llévame» en curso: " .. etiqueta())
  REVISA(V.EnCamino and V.EnCamino(mano), "el «Llévame» recién puesto no cuenta como en camino")
  -- caminas hacia allá y llegas: termina y la flecha vuelve a la guía
  for _ = 1, 5 do
    yo.wx, yo.wy = yo.wx + (-9000 - yo.wx) * 0.4, yo.wy + (300 - yo.wy) * 0.4
    muestra(1)
    RUN_TIMERS(1)
  end
  yo.wx, yo.wy = -9000, 300
  muestra(1)
  RUN_TIMERS(3)
  REVISA(deLaGuia(), "llegaste al «Llévame» (la guía ya había avanzado) y la flecha no volvió a la guía: " .. etiqueta())
end)

PASO("7. NAV6: lo que dejaste de seguir se suelta; lo retenido (seguir a un lobo) no", function()
  if not (G and G.EsMiDestino) then return end
  -- puesto hace rato y sin acercarte: la guía avanza y se suelta
  local viejo = V.Destino(1429, 70, 20, "Un punto del mapa de hace rato", { mundo = { c = 0, wx = -8800, wy = 500 } })
  NOW = NOW + 200
  muestra(1)
  llegarAMeta(-9300, -60)
  REVISA(pasoVivo() == 4, "la guía no pasó al paso 4: " .. tostring(pasoVivo()))
  REVISA(deLaGuia(), "un punto de hace 3 min al que no ibas se quedó aunque la guía avanzó: " .. etiqueta())
  -- en camino cuando la guía avanza, pero luego dejas de ir: se suelta en el repaso
  local otro = V.Destino(1429, 70, 25, "Llévame que dejas", { mundo = { c = 0, wx = -8800, wy = 520 } })
  muestra(1)
  llegarAMeta(-9250, -80)
  REVISA(V.DestinoActual() == otro, "el «Llévame» recién puesto se soltó")
  for _ = 1, 14 do
    NOW = NOW + 10
    V.Muestra()
    if VP.SeguirMarcha then VP.SeguirMarcha() end
  end
  RUN_TIMERS(3)
  REVISA(deLaGuia(), "dejaste de ir al «Llévame» (2 min sin acercarte, la guía ya avanzó) y la flecha no volvió: " .. etiqueta())
  -- retenido: nunca se suelta así
  local lobo = V.Destino(1429, 72, 22, "Siguiendo a un lobo", { mundo = { c = 0, wx = -8790, wy = 510 } })
  V.Retener(lobo)
  NOW = NOW + 200
  muestra(1)
  llegarAMeta(-9200, -100)
  REVISA(V.DestinoActual() == lobo, "lo retenido (seguir a un lobo) se soltó al avanzar la guía")
  V.Soltar()
  -- los mensajes del motor viejo siguen soltando todo, como antes (prueba_150_flecha)
  local mano = V.Destino(1429, 41, 41, "A mano")
  B.Emitir("STEP_CHANGED", 9)
  REVISA(V.DestinoActual() ~= mano, "STEP_CHANGED ya no suelta lo puesto a mano")
  RUN_TIMERS(3)
  if G.CerrarPestana then while G.Pestanas and #G.Pestanas() > 0 do G.CerrarPestana(1, true) end end
  RUN_TIMERS(3)
end)

---------------------------------------------------------------------------
-- NAV4 y NAV12: Hoy y el mapa dicen lo que la flecha
---------------------------------------------------------------------------
PASO("8. NAV4: Hoy dice la misma distancia que la flecha (por el camino, no la recta)", function()
  limpio()
  yo.wx, yo.wy = -9465, 16.8
  local Arrow = V.Flecha and V.Flecha()
  REVISA(Arrow and Arrow.frame, "no está la flecha")
  if not (Arrow and Arrow.frame) then return end
  conSenderos(function()
    local t = V.Destino(1429, 50, 50, "La Abadía", { mundo = META })
    Arrow:OnTarget(t)
    local function cuadros(n)
      for _ = 1, n do
        NOW = NOW + 0.3
        if Arrow.frame:IsShown() then FIRE(Arrow.frame, "OnUpdate", 0.3) else Arrow:Refresh() end
      end
    end
    cuadros(12)
    local flecha = Arrow.distText:GetText() or ""
    local recta = sqrt((META.wx - yo.wx) ^ 2 + (META.wy - yo.wy) ^ 2)
    REVISA(fuente() == "senderos", "la flecha no va por el camino: " .. fuente())
    local hoy = AlfaInicio and AlfaInicio.Distancia and AlfaInicio.Distancia() or ""
    REVISA(flecha ~= "" and hoy:sub(1, #flecha) == flecha,
      format("la flecha dice «%s» y Hoy «%s» (la recta: %d yd)", flecha, hoy, floor(recta + 0.5)))
    -- la ficha del mapa: las mismas yardas y el mismo tiempo que la flecha
    local Mu = NS_OF("Alfa_Mundo")
    local Tr = Mu and Mu.Trayecto
    local eta = Arrow.etaText:IsShown() and Arrow.etaText:GetText() or ""
    if Tr and Tr.ComoLaFlecha then
      local yd, sg = Tr.ComoLaFlecha({})
      REVISA(yd and V.Distancia(floor(yd + 0.5)) == flecha, "la ficha del mapa dice " .. tostring(yd) .. " y la flecha " .. flecha)
      local dicho = sg and N.Duracion(sg, sg >= 120) or "(nada)"
      REVISA(sg and eta:find(dicho, 1, true), "la ficha del mapa dice " .. dicho .. " y la flecha «" .. eta .. "»")
    end
    -- te mueves: Hoy cambia con la flecha (al mismo ritmo, sin cuenta propia)
    hacia(60)
    cuadros(3)
    flecha = Arrow.distText:GetText() or ""
    hoy = AlfaInicio and AlfaInicio.Distancia and AlfaInicio.Distancia() or ""
    REVISA(flecha ~= "" and hoy:sub(1, #flecha) == flecha, format("tras moverte la flecha dice «%s» y Hoy «%s»", flecha, hoy))
    V.Soltar()
    Arrow:OnTarget(nil)
  end)
  -- Sin camino medido (derecho), parado: la flecha cuenta la recta × 1,25, como la ficha y el rastreador.
  -- (1.5.8, integración: derecho de verdad = «Caminar por caminos de verdad» apagado; antes se quitaba
  -- V.Camino, que el seguidor ya no usa, y mientras busca el tiempo sale de la caminata del plan)
  limpio()
  yo.wx, yo.wy = -9465, 16.8
  local rutear0 = B.Ajuste("nav.navRouting")
  B.PonerAjuste("nav.navRouting", false)
  CON(V, { Camino = function() return nil, "prueba" end }, function()
    local t = V.Destino(1429, 50, 50, "La Abadía", { mundo = META })
    Arrow:OnTarget(t)
    for _ = 1, 8 do
      NOW = NOW + 0.3
      if Arrow.frame:IsShown() then FIRE(Arrow.frame, "OnUpdate", 0.3) else Arrow:Refresh() end
    end
    local recta = sqrt((META.wx - yo.wx) ^ 2 + (META.wy - yo.wy) ^ 2)
    local quiere = floor(recta * V.RODEO / V.Velocidad() + 0.5)
    local eta = Arrow.etaText:IsShown() and Arrow.etaText:GetText() or ""
    REVISA(eta:find(N.Duracion(quiere, quiere >= 120), 1, true),
      format("derecho y parado la flecha dice «%s»; la recta × 1,25 a tu paso es %s", eta, N.Duracion(quiere, quiere >= 120)))
    local Mu = NS_OF("Alfa_Mundo")
    local Tr = Mu and Mu.Trayecto
    if Tr and Tr.ComoLaFlecha then
      local _, sg = Tr.ComoLaFlecha({})
      REVISA(sg == quiere, "derecho, la ficha del mapa dice " .. tostring(sg) .. " s y la flecha " .. quiere .. " s")
    end
    local Rs = NS_OF("Alfa_Rutas").Rastreador
    if Rs and Rs.ComoLaFlecha then
      local _, sg = Rs.ComoLaFlecha()
      REVISA(sg and abs(sg - quiere) <= 1, "derecho, el rastreador dice " .. tostring(sg) .. " s y la flecha " .. quiere .. " s")
    end
    V.Soltar()
    Arrow:OnTarget(nil)
  end)
  B.PonerAjuste("nav.navRouting", rutear0 ~= false)
  yo.wx, yo.wy = -9465, 16.8
end)

PASO("9. NAV11: una sola cuenta del tiempo (V.Segundos) y la flecha la usa", function()
  REVISA(type(V.Segundos) == "function" and type(V.SegundosEntre) == "function" and type(V.SegundosFlecha) == "function",
    "falta la cuenta del tiempo de N.Viaje (V.Segundos, V.SegundosEntre, V.SegundosFlecha)")
  if type(V.Segundos) ~= "function" then return end
  local pie = V.Velocidad("pie")
  REVISA(abs(V.Segundos(700, { estado = "pie" }) - 700 / pie) < 0.01, "V.Segundos a pie no es yardas / tu paso")
  REVISA(abs(V.Segundos(700, { estado = "pie", recta = true }) - 700 * V.RODEO / pie) < 0.01, "en recta no cuenta el rodeo (× 1,25)")
  local s, yd = V.SegundosEntre({ c = 0, wx = 0, wy = 0 }, { c = 0, wx = 700, wy = 0 }, { estado = "pie" })
  REVISA(yd and abs(yd - 700) < 0.01 and abs(s - 700 * V.RODEO / pie) < 0.01, "V.SegundosEntre no es la recta × 1,25 a tu paso")
  REVISA(V.SegundosEntre({ c = 0, wx = 0, wy = 0 }, { c = 1, wx = 0, wy = 0 }) == nil, "de un continente a otro no es nil")
  -- un solo dueño de la muestra: ni Trayecto ni el rastreador envuelven V.Muestra ni ponen su V.UltimaMuestra
  local function deDonde(fn) local i = debug.getinfo(fn, "S") return i and i.source or "?" end
  REVISA(deDonde(V.Muestra):find("Seguir", 1, true) and deDonde(V.UltimaMuestra):find("Seguir", 1, true),
    "V.Muestra / V.UltimaMuestra no son las de N.Viaje (doble envoltorio): " .. deDonde(V.Muestra) .. " / " .. deDonde(V.UltimaMuestra))
  -- la caminata de la flecha con ruta: por el camino sin rodeo, en recta con rodeo (lo mismo que antes)
  CON(S, { legs = { { kind = "walk", seconds = 0, rest = 0, from = {}, to = {} } }, ci = 1 }, function()
    REVISA(abs(S.Remaining(700, true) - V.Segundos(700)) < 0.01 and abs(S.Remaining(700, false) - V.Segundos(700, { recta = true })) < 0.01,
      "Seguimiento.Remaining no usa la cuenta de todo Alfa")
  end)
end)

PASO("10. Hoy, «¿Cuánto tiempo tienes?»: una guía de oficio no da minutos por misión", function()
  local Ini = NS_OF("Alfa_Inicio")
  local TM = Ini and Ini.Tiempo
  REVISA(TM and TM.MinPorMision, "no está el plan de tu rato de juego (M.Tiempo)")
  if not (TM and TM.MinPorMision and Ini.Sesion and rawget(_G, "AlfaRuta")) then return end
  local sinDiario = { Sesiones = function() return {} end, Estado = function() return {} end }
  CON(Ini.Sesion, sinDiario, function()
    CON(N, { Guia = { Avance = function() return 2, 20 end } }, function()
      -- una guía de misiones: 180 min para 18 pasos -> 30 min por misión (tope 20)
      CON(AlfaRuta, { Estimado = function() return 180 end, PorcentajeOficio = function() return nil end }, function()
        local m, fuente = TM.MinPorMision()
        REVISA(fuente == "guia", "con una guía de misiones el ritmo no sale de la guía: " .. tostring(fuente))
      end)
      -- una guía de oficio (Cocina al 40 %): su tiempo es de fabricar, no de misiones
      CON(AlfaRuta, { Estimado = function() return 180 end, PorcentajeOficio = function() return 40 end }, function()
        local m, fuente = TM.MinPorMision()
        REVISA(fuente == "normal" and m == TM.MIN_MISION,
          format("con una guía de oficio Hoy saca %s min por misión de su tiempo (%s)", tostring(m), tostring(fuente)))
      end)
    end)
  end)
end)

CM.GetMapPosFromWorldPos, CM.GetWorldPosFromMapPos, CM.GetBestMapForUnit, CM.GetPlayerMapPosition =
  viejoMapa[1], viejoMapa[2], viejoMapa[3], viejoMapa[4]

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
