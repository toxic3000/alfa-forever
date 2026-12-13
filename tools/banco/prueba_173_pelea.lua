-- banco: BANCO_FIEL=1
-- 1.7.3 (5): empezar una pelea sin tirón. En el juego de Toxic, 28 y 31 ms al entrar en combate («PLAYER_REGEN_DISABLED #37»,
-- 2,2 MB): si el enemigo te veía antes de que lo seleccionaras, todas las casillas de tus bolsas se creaban en ese cuadro.
-- Ahora se crean de a pocas unos segundos después de entrar.
PRUEBA_AREA("1.7.3 pelea")
assert(loadfile("tools/banco/mancha.lua"))()
local fmt = string.format
JUGADOR_TOXIC()
local pelea = false
InCombatLockdown = function() return pelea end
local TAM = { [0] = 16, [1] = 14, [2] = 14, [3] = 12, [4] = 10 }
local TODAS = 66
C_Container.GetContainerNumSlots = function(b) return TAM[b] or 0 end
C_Container.GetContainerNumFreeSlots = function(b) return TAM[b] or 0, 0 end
C_Container.GetContainerItemInfo = function() return nil end
C_Container.GetContainerItemLink = function() return nil end
C_Container.GetContainerItemID = function() return nil end
local marcos = 0
local cf = CreateFrame
CreateFrame = function(...) marcos = marcos + 1 return cf(...) end
local function hechas()
  local n, V = 0, NS_OF("Alfa_Bolsas").Ventana
  for _, fila in pairs(V.Ventana("bolsas").vivos or {}) do for _ in pairs(fila) do n = n + 1 end end
  return n
end
ENTRAR_FIEL({})
local entrada = hechas()

PASO("al entrar, ninguna; y luego, unas pocas por cuadro", function()
  REVISA(entrada == 0, fmt("en el cuadro de la entrada se crearon %d casillas", entrada))
  local antes, peor = entrada, 0
  for _ = 1, 30 * 20 do
    CUADRO_JUEGO(1 / 30)
    local n = hechas()
    peor, antes = math.max(peor, n - antes), n
  end
  REVISA(peor <= 6, fmt("se crean %d casillas en un mismo cuadro", peor))
  REVISA(antes == TODAS, fmt("a los 20 segundos de entrar hay %d casillas de %d", antes, TODAS))
end)

PASO("te ataca alguien que no tenías seleccionado: ese cuadro no crea nada", function()
  local a = marcos
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  REVISA(marcos - a <= 3, fmt("al empezar la pelea se crean %d marcos en ese cuadro", marcos - a))
  pelea = true
  REVISA(hechas() == TODAS, "la pelea empezó sin todas las casillas")
  CUADROS_JUEGO(2, 30)
  pelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
end)

PASO("una bolsa más grande, justo antes de otra pelea: no le falta ninguna", function()
  TAM[4] = 16
  FIRE_EVENT("BAG_UPDATE", 4) FIRE_EVENT("BAG_UPDATE_DELAYED")
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  REVISA(hechas() == TODAS + 6, fmt("la pelea empezó con %d casillas de %d", hechas(), TODAS + 6))
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
end)

PRUEBA_FIN("1.7.3 pelea")
