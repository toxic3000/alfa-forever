-- Análisis 1.5.6 (economia-mundo, mapa): dos capas para los mismos muelles. Con el mapa del juego
-- abierto, cada muelle sale en maps.docks (Alfa_Mundo/PinesViaje.lua, «Barco a X») y en
-- rutas.barcos (Alfa_Rutas/Barcos.lua, «Barco de X» con su cuenta atrás). Solo mide (no falla).
--   ALFA_DIST=dist156-economia-mundo BANCO_FIEL=1 python -I tools/escena.py analisis156_economia-mundo_mapa_duplicados.lua
PRUEBA_AREA("analisis 1.5.6 duplicados")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Pn = N.Pines
PASO("muelles en dos capas", function()
  if WorldMapFrame and WorldMapFrame.Show then WorldMapFrame:Show() end
  RUN_TIMERS(5)
  local a, b = Pn.Lista("maps.docks") or {}, Pn.Lista("rutas.barcos") or {}
  local function pos(p) local c, x, y = Pn.Mundo(p) return c, x, y end
  local juntos = 0
  for _, p in ipairs(b) do
    local c, x, y = pos(p)
    for _, q in ipairs(a) do
      local c2, x2, y2 = pos(q)
      if c and c == c2 and x and x2 and ((x - x2) ^ 2 + (y - y2) ^ 2) < 60 * 60 then juntos = juntos + 1 break end
    end
  end
  print(string.format("MUELLES: maps.docks %d pines, rutas.barcos %d pines; %d de rutas.barcos tienen otro de maps.docks a menos de 60 yd", #a, #b, juntos))
  print("   visibles en el mapa del juego: maps.docks=" .. tostring(Pn.EsVisible("maps.docks")) .. " rutas.barcos=" .. tostring(Pn.EsVisible("rutas.barcos")))
end)
PRUEBA_FIN()
