-- Medida 1.5.6 (equipo mapa, R5): un jugador que ya usa el mapa de Alfa entra, juega 2 minutos y
-- lo abre. Con la 1.5.6 sus índices (peligros, servicios, misiones por color y los nodos de su
-- zona) se arman en un rato libre tras entrar; antes, con el mapa abierto. Mide la basura y el
-- tiempo de Alfa en el primer minuto con el mapa abierto, y la llamada más larga. (Juega 40 s, pide el rato
-- libre como el juego y sigue 4 min: en el banco los índices tardan más que en el juego.)
-- banco: BANCO_FIEL=1
--   ALFA_DIST=dist156-mapa python -I tools/escena.py medida156_mapa_usuario.lua
if WorldMapFrame and WorldMapFrame.Hide then WorldMapFrame:Hide() end
local db = rawget(_G, "AlfaNucleoDB")
if type(db) == "table" then
  db.mundo = type(db.mundo) == "table" and db.mundo or {}
  db.mundo.usaMapa = true
  db.mundo.atajosVistos = true
end
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")
local intro = rawget(_G, "AlfaIntro")
if intro and intro.Hide then intro:Hide() end
local clock = PERFIL_RELOJ or os.clock

-- 20 cuadros por segundo, con los relojes del juego a su paso.
local function jugar(seg, medir)
  local peor, total = 0, 0
  for c = 1, seg * 20 do
    NOW = (NOW or 0) + 0.05
    local t0 = clock()
    for _, f in ipairs(ALL_FRAMES()) do
      local s, h = rawget(f, "_scripts"), rawget(f, "_hooks")
      if ((s and s.OnUpdate) or (h and h.OnUpdate)) and f:IsVisible() then FIRE(f, "OnUpdate", 0.05) end
    end
    if c % 20 == 0 then RUN_TIMERS(1) NOW = NOW - 1 end
    local ms = (clock() - t0) * 1000
    total = total + ms
    if ms > peor then peor = ms end
  end
  return peor, total
end

local D = rawget(_G, "AlfaDatos")
print(string.format("MEDIDA al entrar: usas el mapa %s; datos de Alfa cargados %s", tostring(N.Datos("mundo").usaMapa),
  tostring(D and D.Listo and D.Listo())))
-- En el juego, el rato libre llega 40 s después de entrar (V.PrepararEnLibre, Ventana.lua); en el
-- banco los relojes de PRUEBA_ENTRAR corren todos de golpe (antes de que la guía cargue los datos):
-- aquí se pide a su hora.
jugar(40)
local pidio = Mu.Ventana.PrepararEnLibre and Mu.Ventana.PrepararEnLibre()
print("MEDIDA a los 40 s, el rato libre pidió los índices: " .. tostring(pidio))
jugar(240)
print(string.format("MEDIDA a los 4 min y medio: datos de Alfa cargados %s", tostring(D and D.Listo and D.Listo())))
local Pe, Sv, Mc2 = Mu.Peligros, Mu.Servicios, Mu.MisionesColor
print(string.format("MEDIDA antes de abrir: índices listos: peligros %s, servicios %s, misiones por color %s",
  tostring(Pe.Listo()), tostring(Sv.Listo()), tostring(Mc2.Listo())))
collectgarbage("collect")
collectgarbage("stop")
local m0 = collectgarbage("count")
local t0 = clock()
Mu.Ventana.Abrir()
local abrir = (clock() - t0) * 1000
local peor, total = jugar(60)
local kb = collectgarbage("count") - m0
collectgarbage("restart")
print(string.format("MEDIDA primer minuto con el mapa abierto: abrir %.1f ms; peor cuadro %.1f ms; %.0f ms en total; %.0f KB de basura (con lo del banco)",
  abrir, peor, total, kb))
print(string.format("MEDIDA al cerrar: índices listos: peligros %s, servicios %s, misiones por color %s",
  tostring(Pe.Listo()), tostring(Sv.Listo()), tostring(Mc2.Listo())))
Mu.Ventana.Cerrar()
print("errors: " .. #ERRORS)
