-- banco: BANCO_FIEL=1
-- Prueba de aceptación de la 1.5.8 (equipo 7, banco): bajar de un barco en otro continente.
--
-- Lo que pasaba en la 1.5.7 (docs/notas-1.5.8/analisis-caso.md, b): Toxic tomó el barco de Menethil a
-- Theramore con la guía de Cocina hacia Dirge Hojágil. Tras la pantalla de carga del barco, ~10 s la
-- flecha derecho y ~30 s la red de los bots al noroeste («29 418 yd, ≈ 70 min»): caminó 200 yd hacia
-- Los Baldíos, luego la flecha dio media vuelta y el mapa se quedó con la red para siempre.
--
-- Aquí Toxic (Alianza, humano 35) en el muelle de Menethil con la flecha en Dirge: el viaje lleva el
-- barco; la pantalla de carga lo deja en el muelle de Theramore (PLAYER_ENTERING_WORLD sin /reload),
-- 15 s parado y 30 s detrás de la flecha, a 60 cuadros por segundo con el reloj fiel:
--   * tras el barco, el tramo de ahora es caminar a Dirge
--   * la flecha tiene su camino (no la red, no derecho) a los 10 s o antes de la pantalla de carga
--   * nunca un camino de más de 3 veces la recta (la red: 8,5 veces) ni la red de los bots
--   * la línea del mapa y el minimapa son lo que sigue la flecha (98 %)
--   * parada, no apunta a más de 90° del camino bueno más de 3 s; caminando, nunca hacia atrás
-- Mide tiempos: va en SOLAS de tools/prueba.py.
PRUEBA_AREA("1.5.8 barco")
local format, floor = string.format, math.floor

JUGADOR_TOXIC()
local MENETHIL_MUELLE = { c = 0, wx = -3898.3, wy = -597.7 }  -- el barco 176231 (Alfa_Viajes/Transportes.lua)
local THERAMORE_MUELLE = { c = 1, wx = -4007, wy = -4730.3 }
local DIRGE = { c = 1, wx = -7168.27, wy = -3850.27, nombre = "Dirge Hojágil", pnj = 8125 }

local cam = CAMINANTE({ c = MENETHIL_MUELLE.c, wx = MENETHIL_MUELLE.wx, wy = MENETHIL_MUELLE.wy, fps = 60, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = true })
local V = AlfaNucleo.Viaje
local RECTA_YD = RECTA(THERAMORE_MUELLE, DIRGE)

local function tramos()
  local legs, ci = V.Tramos()
  local s = {}
  for i, l in ipairs(legs or {}) do s[#s + 1] = format("%s%s", i == ci and "*" or "", tostring(l.kind)) end
  return table.concat(s, " "), legs and legs[ci]
end

PASO("en el muelle de Menethil: el viaje lleva el barco", function()
  cam:Destino(DIRGE)
  cam:Andar(5, "quieto")
  local s = tramos()
  print("PRUEBA: el viaje desde el muelle de Menethil: " .. s)
  REVISA(s:find("boat") ~= nil, "desde el muelle de Menethil el viaje a Dirge no lleva el barco: " .. s)
end)

PASO("bajas del barco en Theramore (pantalla de carga) y sigues la flecha", function()
  PANTALLA_DE_CARGA(THERAMORE_MUELLE.c, THERAMORE_MUELLE.wx, THERAMORE_MUELLE.wy)
  cam:Medir()
  cam:Andar(15, "quieto")
  local s, leg = tramos()
  print("PRUEBA: tras el barco, el viaje: " .. s)
  REVISA(leg and leg.kind == "walk", "tras el barco el tramo de ahora no es caminar a Dirge: " .. s)
  local m = cam:Informe("bajas del barco, parado")
  REVISA(m.primerCamino and m.primerCamino <= 10, format("tras la pantalla de carga la flecha tardó %s en tener su camino (tope 10 s)",
    m.primerCamino and format("%.1f s", m.primerCamino) or "más de 15 s"))
  REVISA((m.porFuente.red or 0) == 0, format("tras el barco la flecha siguió la red de los bots %.1f s", m.porFuente.red or 0))
  REVISA(m.maxFlecha <= 3 * RECTA_YD, format("tras el barco la flecha siguió un camino de %.0f yd (%.1f veces la recta)", m.maxFlecha,
    m.maxFlecha / RECTA_YD))
  REVISA(m.maxLinea <= 3 * RECTA_YD + 200, format("tras el barco la línea del mapa dibujó %.0f yd (%.1f veces la recta)", m.maxLinea,
    m.maxLinea / RECTA_YD))
  local nl = m.linea.igual + m.linea.recta + m.linea.otra + m.linea.nada
  REVISA(m.linea.otra + m.linea.nada <= 0.02 * nl, format("tras el barco la línea del mapa no es lo que sigue la flecha en %d de %d muestras",
    m.linea.otra + m.linea.nada, nl))
  local nm = m.mini.igual + m.mini.recta + m.mini.otra + m.mini.nada
  REVISA(m.mini.otra + m.mini.nada <= 0.02 * nm, format("tras el barco el minimapa no dibuja lo que sigue la flecha en %d de %d muestras",
    m.mini.otra + m.mini.nada, nm))
  cam:Medir()
  cam:Andar(30, "flecha")
  local m2 = cam:Informe("bajas del barco, caminando")
  local fin = FLECHA_CAMINO()
  REVISA(fin and fin.fuente ~= "red" and fin.fuente ~= "recta", format("tras 45 s la flecha no sigue un camino de los Senderos (%s)",
    tostring(fin and fin.fuente)))
  -- Los 15 s parado en el muelle, contra el camino bueno desde el muelle (pedido al final, sin cuadros)
  local ref = CAMINO_BUENO(THERAMORE_MUELLE, DIRGE)
  REVISA(ref, "no hay camino de los Senderos del muelle de Theramore a Dirge")
  if ref then
    local mal = SEGUNDOS_MAL(m.flechaT, ref, 90)
    print(format("PRUEBA: tras el barco, parado, la flecha apuntó %.1f s a más de 90° del camino bueno (%.0f yd)", mal, LARGO(ref)))
    REVISA(mal <= 3, format("tras el barco, parado, la flecha apuntó %.1f s a más de 90° del camino bueno (tope 3 s)", mal))
  end
  REVISA(#m2.errores > 0 and m2.atras <= 0.02 * #m2.errores, format("caminando tras el barco la flecha apuntó hacia atrás en %d de %d muestras",
    m2.atras, #m2.errores))
  REVISA((m2.porFuente.red or 0) == 0, format("caminando tras el barco la flecha siguió la red de los bots %.1f s", m2.porFuente.red or 0))
  local nl2 = m2.linea.igual + m2.linea.recta + m2.linea.otra + m2.linea.nada
  REVISA(m2.linea.otra + m2.linea.nada <= 0.02 * nl2, format("caminando tras el barco la línea del mapa no es lo que sigue la flecha en %d de %d muestras",
    m2.linea.otra + m2.linea.nada, nl2))
end)

PASO("el ratón sigue siendo del jugador", function() RATON_LIMPIO("al final") end)
PRUEBA_FIN("1.5.8 barco")
