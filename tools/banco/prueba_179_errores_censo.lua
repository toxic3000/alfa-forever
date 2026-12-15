-- Prueba de la 1.7.9 (errores, mejora 11): un envío de la manada no pisa a otro.
--
-- Censo.lua: al subir de nivel se programaba un envío forzado (5 s) y al cambiar de zona uno normal (15 s), con la
-- misma clave: si cambiabas de zona en esos 5 s, el normal reemplazaba al forzado; el normal respeta el freno de un
-- envío por minuto y tu nivel nuevo podía no compartirse.
PRUEBA_AREA("1.7.9 errores: el censo de la manada")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mn = NS_OF("Alfa_Manada")
local Ce = Mn.Censo

local enviados = 0
local R = AlfaManada and AlfaManada.Red
PASO("subes de nivel y enseguida cambias de zona: tu nivel nuevo se comparte", function()
  if not REVISA(R and R.EnviarHermandad, "no está la red de la manada") then return end
  N.PonerAjuste(Mn.ID .. ".censo", true)
  N.PonerAjuste(Mn.ID .. ".compartir", true)
  CON(R, { EnviarHermandad = function() enviados = enviados + 1 return true end }, function()
    RUN_TIMERS(30) -- (lo de entrar ya salió)
    Ce.Enviar(true) -- un envío hace nada: el freno de un minuto está puesto
    local antes = enviados
    FIRE_EVENT("PLAYER_LEVEL_UP", 38)
    FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
    TIEMPO(20)
    print("PRUEBA: envíos tras subir y cambiar de zona: " .. (enviados - antes))
    REVISA(enviados - antes >= 1, "al cambiar de zona tras subir de nivel, tu nivel nuevo no se compartió")
  end)
end)

PASO("cambiar de zona sin subir sigue respetando el freno", function()
  CON(R, { EnviarHermandad = function() enviados = enviados + 1 return true end }, function()
    Ce.Enviar(true)
    local antes = enviados
    FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
    TIEMPO(20)
    REVISA(enviados - antes == 0, "un cambio de zona se saltó el freno de un envío por minuto")
  end)
end)

PRUEBA_FIN()
