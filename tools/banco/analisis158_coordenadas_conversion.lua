-- banco: BANCO_FIEL=1
-- Análisis 1.5.8 (coordenadas): ¿se pierde algo al pasar del mundo al mapa y de vuelta?
--  1. Ida y vuelta (AlfaDatos.EnMapa -> N.Cliente.MapaAMundo) en cada mapa de tools/mapas.json: el error
--     es solo el redondeo a una décima de 0-100 (los marcos son los del juego: UiMapAssignment, 0,00 yd).
--  2. Los 17 comerciantes que Toxic visitó en Forever (WTF, comercio.comerciantesPos: el mapa y el lugar que
--     dio el juego al abrir su ventana) contra AlfaDatos.Lugares: distancia y zona. El banco fiel decide la
--     zona con la misma rejilla que el paquete, así que nunca ve una zona distinta de la del paquete.
-- Solo mide e imprime (no es prueba de tools/prueba.py).
-- Corre: ALFA_DIST=dist158-coordenadas python -I tools/escena.py analisis158_coordenadas_conversion.lua
PRUEBA_AREA("analisis 1.5.8 coordenadas: conversiones y comerciantes")
PRUEBA_ENTRAR()

local N = AlfaNucleo
local AD = AlfaDatos
local Cl = N.Cliente
local format, sqrt, abs, max = string.format, math.sqrt, math.abs, math.max
REVISA(AD and AD.Cargar and AD.Cargar() ~= false, "no cargó Alfa_Datos")

PASO("1. ida y vuelta mundo -> mapa -> mundo", function()
  local marcos = BANCO_MAPAS_MARCOS or {}
  local peor, n = 0, 0
  local filas = {}
  for id, m in pairs(marcos) do
    local ancho = abs((m.left or 0) - (m.right or 0))
    if (m.c == 0 or m.c == 1) and ancho > 0 and ancho < 15000 then -- (las zonas y ciudades; sin los continentes)
      local e = 0
      for _, f in ipairs({ { 0.13049, 0.27051 }, { 0.50051, 0.49949 }, { 0.71049, 0.33051 }, { 0.37051, 0.90949 } }) do
        local wx = m.top + (m.bottom - m.top) * f[2]
        local wy = m.left + (m.right - m.left) * f[1]
        local ui, x, y = AD.EnMapa(m.c, wx, wy, id)
        if ui then
          local c2, wx2, wy2 = Cl.MapaAMundo(ui, x, y)
          if c2 then
            local d = sqrt((wx2 - wx) ^ 2 + (wy2 - wy) ^ 2)
            e = max(e, d)
            n = n + 1
          end
        end
      end
      peor = max(peor, e)
      filas[#filas + 1] = { id = id, e = e }
    end
  end
  table.sort(filas, function(a, b) return a.e > b.e end)
  for i = 1, math.min(5, #filas) do print(format("MIDE   mapa %d: error máximo %.1f yd", filas[i].id, filas[i].e)) end
  print(format("MIDE ida y vuelta en %d puntos de %d zonas: el peor %.1f yd (solo el redondeo a 0,1)", n, #filas, peor))
end)

PASO("2. comerciantes de Forever (WTF) contra AlfaDatos", function()
  -- { npc, mapa del juego, x, y }: comercio.comerciantesPos del WTF de Toxic (02/12 20:57), solo números
  local VISTOS = {
    { 5108, 1455, 32.5, 58.1 }, { 1461, 1437, 11.4, 59.5 }, { 2682, 1437, 26.4, 25.7 }, { 3543, 1424, 51.3, 57.0 },
    { 5102, 1455, 36.2, 66.1 }, { 5512, 1453, 63.3, 37.7 }, { 5494, 1453, 55.2, 69.6 }, { 6298, 1439, 38.2, 41.2 },
    { 4187, 1439, 37.1, 41.3 }, { 5160, 1455, 60.0, 37.7 }, { 5100, 1455, 38.5, 73.7 }, { 2832, 1434, 27.1, 77.2 },
    { 2626, 1434, 27.4, 77.1 }, { 734, 1434, 37.9, 3.1 }, { 340, 1453, 77.4, 52.8 }, { 5483, 1453, 78.4, 52.9 },
  }
  local lejos, otraZona = 0, 0
  for _, v in ipairs(VISTOS) do
    local npc, mj, xj, yj = v[1], v[2], v[3], v[4]
    local c, wx, wy = Cl.MapaAMundo(mj, xj, yj)
    local mejor, dm
    for _, l in ipairs(AD.Lugares(npc)) do
      local d = (l.c == c) and sqrt((l.wx - wx) ^ 2 + (l.wy - wy) ^ 2) or nil
      if d and (not dm or d < dm) then mejor, dm = l, d end
    end
    local banco = C_Map.GetBestMapForUnit and (function()
      FIEL_POSICION(c, wx, wy)
      return C_Map.GetBestMapForUnit("player")
    end)()
    if dm and dm > 10 then lejos = lejos + 1 end
    if mejor and mejor.map ~= mj then otraZona = otraZona + 1 end
    print(format("MIDE   PNJ %5d: el juego dijo mapa %d; AlfaDatos a %4.1f yd, en el mapa %s; el banco fiel diría %s%s", npc, mj,
      dm or -1, tostring(mejor and mejor.map), tostring(banco), (mejor and mejor.map ~= mj) and "   <-- ZONA DISTINTA" or ""))
  end
  print(format("MIDE %d comerciantes: %d a más de 10 yd de donde el juego los puso; %d en otra zona que la del juego", #VISTOS, lejos, otraZona))
end)
