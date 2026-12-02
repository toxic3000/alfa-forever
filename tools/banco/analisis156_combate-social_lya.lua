-- Análisis 1.5.6 (combate-social): cuánto habla Lya y cuántos avisos salen en una hora de juego.
-- Solo mide (no falla). Un guerrero de nivel 23 sube de nivel una hora: una pelea de 12 s cada
-- minuto, una misión tomada y una entregada cada 4 min, dos cambios de zona, una subida de nivel,
-- botín y bolsas. Con el reloj fiel (C_Timer a sus segundos), los Momentos y la entrada en
-- silencio como en el juego (BANCO_MOMENTOS, BANCO_ENTRADA).
--   Hora 1: como Toxic (lya.frecuencia = muchos, lya.aullidoMision = true).
--   Hora 2: lo de fábrica de una cuenta nueva (lya.frecuencia = importantes, sin aullido).
BANCO_MOMENTOS = true
BANCO_ENTRADA = true
local date0 = date
date = function(fmt, ...) if fmt == "%H" then return "16" end return date0(fmt, ...) end -- de tarde (de noche Lya espera 1,6 veces más)
local f = io.open("tools/banco/analisis156_combate-social_comun.lua", "rb") assert(loadstring(f:read("*a"), "@an156_comun.lua"))() f:close()
local S, A = SERIE, AN
PRUEBA_AREA("analisis 1.5.6 lya")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Ly = NS_OF("Alfa_Lya")
A.RelojFiel()
A.Contar()

N.Set("lya", "frecuencia", "muchos")
N.Set("lya", "aullidoMision", true)
local AL = rawget(_G, "AlfaLya")
if AL and AL.Mostrar then pcall(AL.Mostrar, true) end
print(("   Lya activa=%s visible=%s frecuencia=%s minutos=%s"):format(tostring(Ly.Cerebro.Activa()), tostring(Ly.UI.Visible()),
  tostring(N.Get("lya", "frecuencia")), tostring(N.Get("lya", "minutos"))))

local q = 70000
local nivel = 23
UnitLevel = function() return nivel end
local function hora(minutos, conNivel)
  local inicio = A.Ahora()
  local function cada(t)
    local s = t - inicio
    if s % 60 == 5 then S.Combate(true) FIRE_EVENT("PLAYER_TARGET_CHANGED") end
    if s % 60 >= 5 and s % 60 < 17 then FIRE_EVENT("UNIT_HEALTH", "target") end
    if s % 60 == 17 then S.Combate(false) FIRE_EVENT("CHAT_MSG_LOOT", "Recibes botín: |cffffffff|Hitem:2589::::::::1:::::::::|h[Paño de lino]|h|r.", "", "", "", "Lobato") FIRE_EVENT("BAG_UPDATE_DELAYED") end
    if s % 240 == 30 then q = q + 1 FIRE_EVENT("QUEST_ACCEPTED", q) FIRE_EVENT("QUEST_LOG_UPDATE") end
    if s % 240 == 200 then FIRE_EVENT("QUEST_TURNED_IN", q - 3, 1200, 50) FIRE_EVENT("QUEST_LOG_UPDATE") FIRE_EVENT("PLAYER_XP_UPDATE", "player") end
    if s == 1200 or s == 2400 then FIRE_EVENT("ZONE_CHANGED_NEW_AREA") FIRE_EVENT("ZONE_CHANGED") end
    if conNivel and s == 1800 then nivel = nivel + 1 FIRE_EVENT("PLAYER_LEVEL_UP", nivel) FIRE_EVENT("PLAYER_XP_UPDATE", "player") end
  end
  A.Seg(minutos * 60, cada)
  return inicio, A.Ahora()
end

PASO("hora 1: como Toxic (muchos, aullido al entregar)", function()
  local a, b = hora(60, true)
  A.Reporte("HORA 1 (muchos + aullidoMision)", a, b, true)
end)

PASO("hora 2: de fábrica de una cuenta nueva (importantes)", function()
  N.Set("lya", "frecuencia", "importantes")
  N.Set("lya", "aullidoMision", false)
  local a, b = hora(60, true)
  A.Reporte("HORA 2 (importantes, sin aullido)", a, b, true)
end)

PASO("hora 3: pocos", function()
  N.Set("lya", "frecuencia", "pocos")
  local a, b = hora(60, false)
  A.Reporte("HORA 3 (pocos)", a, b, false)
end)

print(("   errores de Lua: %d, bloqueos: %d"):format(#ERRORS, #S.bloqueos))
PRUEBA_FIN()
