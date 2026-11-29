-- Prueba de la 1.4.8 (paquete C): Pesca al entrar (R30).
--
-- El juego se cerró de golpe pescando: no alcanzó a guardar lo de antes de
-- pescar, y al volver a entrar los clics seguían buscando objetos a 60 m
-- (SoftTargetInteract 3/2/60) y la música y el ambiente seguían mudos, hasta
-- escribir /alfa sonido. Ahora Pesca lo devuelve sola al entrar, y solo con esa
-- señal: el sonido que el jugador eligió no se toca.
PRUEBA_AREA("1.4.8 pesca al entrar")

-- Las variables del juego con su valor de fábrica (como prueba_140_control).
local FABRICA = {
  Sound_EnableAllSound = "1", Sound_MasterVolume = "1", Sound_EnableMusic = "1", Sound_MusicVolume = "0.4",
  Sound_EnableAmbience = "1", Sound_AmbienceVolume = "0.6", Sound_EnableSFX = "1", Sound_SFXVolume = "1",
  Sound_EnablePetSounds = "1", Sound_EnableSoundWhenGameIsInBG = "0",
  SoftTargetInteract = "1", SoftTargetInteractArc = "0", SoftTargetInteractRange = "10", SoftTargetIconGameObject = "0",
}
local cv, escritas = {}, {}
local function reiniciar() cv, escritas = {}, {} for k, v in pairs(FABRICA) do cv[k] = v end end
reiniciar()
local function leer(n) local v = cv[n] if v == nil then return "0" end return v end
local function escribe(n, v)
  cv[n] = v ~= nil and tostring(v) or nil
  escritas[#escritas + 1] = n
  FIRE_EVENT("CVAR_UPDATE", n, v)
  return true
end
C_CVar.GetCVar = function(n) return leer(n) end
C_CVar.SetCVar = escribe
C_CVar.GetCVarDefault = function(n) return FABRICA[n] end
GetCVar, SetCVar = C_CVar.GetCVar, escribe

-- Como quedó el juego tras el cierre de golpe: lo que pone la pesca, sin respaldo.
cv.SoftTargetInteract, cv.SoftTargetInteractArc, cv.SoftTargetInteractRange, cv.SoftTargetIconGameObject = "3", "2", "60", "1"
cv.Sound_MusicVolume, cv.Sound_EnableAmbience, cv.Sound_EnablePetSounds = "0", "0", "0"

PRUEBA_ENTRAR()
local P = NS_OF("Alfa_Pesca")

PASO("al entrar vuelven los clics y el sonido que dejó la pesca", function()
  TIEMPO(2)
  REVISA(cv.SoftTargetInteract == "1" and cv.SoftTargetInteractArc == "0" and cv.SoftTargetInteractRange == "10",
    ("al entrar los clics siguen como los deja la pesca: %s/%s/%s"):format(cv.SoftTargetInteract, cv.SoftTargetInteractArc, cv.SoftTargetInteractRange))
  REVISA(cv.SoftTargetIconGameObject == "0", "al entrar el ícono del corcho sigue prendido")
  REVISA(cv.Sound_MusicVolume ~= "0", "al entrar la música sigue muda")
  REVISA(cv.Sound_EnableAmbience == "1", "al entrar el ambiente sigue mudo")
  REVISA(cv.Sound_EnablePetSounds == "1", "al entrar las mascotas siguen mudas")
end)

PASO("sin la señal de la pesca, tu sonido no se toca", function()
  reiniciar()
  -- Tú callaste la música; los clics están como los tiene el juego.
  cv.Sound_MusicVolume = "0"
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, true)
  TIEMPO(2)
  REVISA(cv.Sound_MusicVolume == "0", "al entrar Alfa subió una música que tú callaste")
  REVISA(#escritas == 0, ("al entrar Alfa escribió %d variables sin que la pesca las dejara"):format(#escritas))
end)

PASO("en combate espera a que termine la pelea", function()
  reiniciar()
  cv.SoftTargetInteract, cv.SoftTargetInteractArc, cv.SoftTargetInteractRange = "3", "2", "60"
  BANCO_COMBATE = true
  local antes = InCombatLockdown
  InCombatLockdown = function() return true end
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, true)
  TIEMPO(1)
  REVISA(#escritas == 0, "en combate Alfa cambió variables del juego")
  InCombatLockdown = antes
  BANCO_COMBATE = nil
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  TIEMPO(2)
  REVISA(cv.SoftTargetInteract == "1", "al salir de combate los clics no volvieron")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN("148_c_pesca")
