-- banco: BANCO_FIEL=1
-- banco: BANCO_RECARGA=2
-- Prueba de aceptación de la 1.5.8 (equipo 7, banco): el caso de Toxic, tal cual.
--
-- Lo que vio Toxic (02/12/2026, la 1.5.7 en el juego): humano guerrero de la Alianza, nivel 35,
-- Cocina 225, con la guía de Cocina hacia Dirge Hojágil (Gadgetzan). En el Marjal Revolcafango
-- 65,5 66,6 hizo /reload: la flecha marcaba «4395 yd · 10 min a pie» y la línea del mapa daba
-- una vuelta de 30 000 yd por media Kalimdor (la red de los bots), y así se quedó.
--
-- Aquí, con un /reload de verdad (BANCO_RECARGA=2: dos cargas de Alfa con lo guardado en medio)
-- y el reloj fiel a 60 cuadros por segundo, sin saltarse la ventana de entrada:
--   vuelta 1  abre la guía de Cocina, la flecha va a Dirge; sale del juego (se guarda todo)
--   vuelta 2  entra con /reload en el mismo lugar: la guía y el destino vuelven, 20 s parado y
--             40 s caminando detrás de la flecha
-- Lo que debe pasar (topes en docs/notas-1.5.8/banco.md):
--   * el destino vuelve solo tras el /reload y es Dirge
--   * la flecha tiene su camino de verdad (no la red de los bots ni derecho) a los 10 s o antes
--     (la 1.4.6 tardaba 3-4 s sin /reload; la 1.5.7, 30 s)
--   * ni la flecha ni la línea siguen un camino de más de 3 veces la recta (la red: 10,5 veces)
--   * la línea del mapa y lo que dibuja el minimapa son lo que sigue la flecha (98 % de las muestras)
--   * parada mientras busca, la flecha no apunta a más de 90° del camino bueno más de 3 s
--   * caminando, nunca hacia atrás de su camino, y en 40 s avanzas el 80 % de lo caminado por el camino bueno
PRUEBA_AREA("1.5.8 caso de Toxic")
local VUELTA = tonumber(rawget(_G, "BANCO_FASE_RECARGA")) or 1
local format, floor = string.format, math.floor

local CAPTURA = { mapa = 1445, x = 65.5, y = 66.6 }          -- Marjal Revolcafango 65,5 66,6
local DIRGE = { c = 1, wx = -7168.27, wy = -3850.27 }       -- Dirge Hojágil (PNJ 8125), Gadgetzan

JUGADOR_TOXIC()
local cam = CAMINANTE({ mapa = CAPTURA.mapa, x = CAPTURA.x, y = CAPTURA.y, fps = 60, vel = VEL_PIE })
local N = AlfaNucleo
local V = N.Viaje
local RECTA_YD = RECTA({ wx = cam.x, wy = cam.y }, DIRGE)

local function destinoEsDirge()
  local c, wx, wy = V.MundoDestino()
  if not (c and wx) then return false, "sin destino" end
  local d = math.sqrt((wx - DIRGE.wx) ^ 2 + (wy - DIRGE.wy) ^ 2)
  local t = V.DestinoActual()
  return c == 1 and d <= 30, format("%s a %.0f yd de Dirge", tostring(t and t.label), d)
end

if VUELTA == 1 then
  ENTRAR_FIEL({ asentado = true })
  PASO("vuelta 1: la guía de Cocina pone la flecha en Dirge Hojágil", function()
    local Ru = NS_OF("Alfa_Rutas")
    local Of = Ru.OficiosGuia
    local Gg = rawget(_G, "AlfaGuia")
    while Gg and Gg.Pestanas and #Gg.Pestanas() > 0 do Gg.CerrarPestana(1, true) end
    REVISA(Of.Abrir(185), "no se abrió la guía de Cocina")
    cam:Andar(3, "quieto")
    if Ru.GuiaP and Ru.GuiaP.Pedir then Ru.GuiaP.Pedir(true) end
    cam:Andar(5, "quieto")
    local si, que = destinoEsDirge()
    print("PRUEBA: vuelta 1, destino: " .. que)
    REVISA(si, "la guía de Cocina no manda a Dirge Hojágil: " .. que)
  end)
  PRUEBA_FIN("1.5.8 caso de Toxic (vuelta 1)")
  return
end

-- Vuelta 2: el /reload
ENTRAR_FIEL({ recarga = true })
cam:Medir()

PASO("tras el /reload vuelve el destino (Dirge)", function()
  cam:Andar(3, "quieto")
  local si, que = destinoEsDirge()
  print("PRUEBA: tras el /reload, destino: " .. que)
  REVISA(si, "tras el /reload la flecha no volvió a Dirge: " .. que)
end)

local quieto
PASO("parado 20 s donde hizo el /reload (la captura)", function()
  cam:Andar(17, "quieto")
  quieto = cam:Informe("captura tras /reload, parado")
  local m = quieto
  REVISA(m.primerCamino and m.primerCamino <= 10,
    format("la flecha tardó %s en tener su camino tras el /reload (tope 10 s; la 1.5.7: 30 s)",
      m.primerCamino and format("%.1f s", m.primerCamino) or "más de 20 s"))
  REVISA(m.maxFlecha <= 3 * RECTA_YD, format("la flecha siguió un camino de %.0f yd (%.1f veces la recta de %.0f yd): la red de los bots",
    m.maxFlecha, m.maxFlecha / RECTA_YD, RECTA_YD))
  REVISA(m.maxLinea <= 3 * RECTA_YD, format("la línea del mapa dibujó %.0f yd (%.1f veces la recta): la red de los bots",
    m.maxLinea, m.maxLinea / RECTA_YD))
  local nl = m.linea.igual + m.linea.recta + m.linea.otra + m.linea.nada
  REVISA(m.linea.otra + m.linea.nada <= 0.02 * nl, format("la línea del mapa no es lo que sigue la flecha en %d de %d muestras",
    m.linea.otra + m.linea.nada, nl))
  local nm = m.mini.igual + m.mini.recta + m.mini.otra + m.mini.nada
  REVISA(m.mini.otra + m.mini.nada <= 0.02 * nm, format("el minimapa no dibuja lo que sigue la flecha en %d de %d muestras",
    m.mini.otra + m.mini.nada, nm))
  REVISA((m.porFuente.red or 0) == 0, format("la flecha siguió la red de los bots %.1f s", m.porFuente.red or 0))
end)

PASO("caminando 40 s detrás de la flecha", function()
  cam:Medir()
  local x0, y0 = cam.x, cam.y
  cam:Andar(40, "flecha")
  local m = cam:Informe("captura tras /reload, caminando")
  local fin = FLECHA_CAMINO()
  REVISA(fin and fin.fuente ~= "red" and fin.fuente ~= "recta", format("a los 60 s la flecha no sigue un camino de los Senderos (%s)",
    tostring(fin and fin.fuente)))
  -- El camino bueno desde donde hizo el /reload (pedido al final, sin cuadros): ¿a dónde apuntó la flecha
  -- parada, y cuánto avanzaste por él detrás de la flecha?
  local ref = CAMINO_BUENO({ c = 1, wx = x0, wy = y0 }, DIRGE)
  REVISA(ref, "no hay camino de los Senderos de la captura a Dirge")
  if ref then
    local mal = SEGUNDOS_MAL(quieto.flechaT, ref, 90)
    print(format("PRUEBA: parada, la flecha apuntó %.1f s a más de 90° del camino bueno (%.0f yd)", mal, LARGO(ref)))
    REVISA(mal <= 3, format("parada tras el /reload, la flecha apuntó %.1f s a más de 90° del camino bueno (tope 3 s)", mal))
    local _, _, f0 = CONTRA_RUTA(ref, x0, y0, 0)
    local _, _, f1 = CONTRA_RUTA(ref, cam.x, cam.y, 0)
    print(format("PRUEBA: en 40 s detrás de la flecha avanzaste %.0f yd por el camino bueno", (f0 or 0) - (f1 or 0)))
    REVISA(f0 and f1 and f0 - f1 >= 0.8 * VEL_PIE * 40, format("en 40 s detrás de la flecha avanzaste %.0f yd por el camino bueno (tope: %d)",
      (f0 or 0) - (f1 or 0), 0.8 * VEL_PIE * 40))
  end
  REVISA(#m.errores > 0 and m.atras <= 0.02 * #m.errores, format("caminando detrás de la flecha, apuntó hacia atrás de su camino en %d de %d muestras",
    m.atras, #m.errores))
  REVISA((m.porFuente.red or 0) == 0, format("caminando, la flecha siguió la red de los bots %.1f s", m.porFuente.red or 0))
  local nl = m.linea.igual + m.linea.recta + m.linea.otra + m.linea.nada
  REVISA(m.linea.otra + m.linea.nada <= 0.02 * nl, format("caminando, la línea del mapa no es lo que sigue la flecha en %d de %d muestras",
    m.linea.otra + m.linea.nada, nl))
  local nm = m.mini.igual + m.mini.recta + m.mini.otra + m.mini.nada
  REVISA(m.mini.otra + m.mini.nada <= 0.02 * nm, format("caminando, el minimapa no dibuja lo que sigue la flecha en %d de %d muestras",
    m.mini.otra + m.mini.nada, nm))
end)

PASO("el ratón sigue siendo del jugador", function() RATON_LIMPIO("al final") end)
PRUEBA_FIN("1.5.8 caso de Toxic")
