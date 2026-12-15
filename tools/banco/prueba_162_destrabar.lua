-- Prueba de la 1.6.2: Alfa se destraba solo.
--
-- Qué reportó Toxic tras jugar la 1.6.2: «de vez en cuando se buguea todo; me doy cuenta en el mapa o en las bolsas.
-- No me avisa nada, solo deja de funcionar; tengo que desactivarlo y volverlo a activar». Su registro de errores no
-- tenía nada desde el 24/11: no era un error de Alfa, era algo que se quedaba esperando.
--
-- Varias piezas esperan el fin de la pelea (PLAYER_REGEN_ENABLED) para seguir. Si ese aviso no llega (una pantalla
-- de carga en plena pelea, morir, un /reload), se quedaban así hasta recargar: la cola de N.FueraDeCombate (lo del
-- mapa y las bolsas que se deja para después de pelear), la tecla B con las bolsas del juego. Ahora, fuera de pelea,
-- Alfa revisa cada 2 s (N.Destrabar) y lo destraba, y lo anota en «/alfa errores». También se anotan los errores
-- del mapa y las bolsas DEL JUEGO (sin Alfa en la pila), que antes no quedaban en ningún lado.
PRUEBA_AREA("1.6.2 destrabar")
local enPelea = false
InCombatLockdown = function() return enPelea end
local uac = UnitAffectingCombat
UnitAffectingCombat = function(u, ...) if u == "player" then return enPelea end return uac(u, ...) end
PRUEBA_ENTRAR()
local N = AlfaNucleo

local function silencio(clave)
  local l = N.FallasEnSilencio and N.FallasEnSilencio() or {}
  for _, e in ipairs(l) do if e.clave == clave then return e end end
  -- (1.7.9, 12: «Alfa se destrabó solo» es un aviso del sistema: va en su propia lista)
  for _, e in ipairs(N.AvisosDelSistema and N.AvisosDelSistema() or {}) do if e.clave == clave then return e end end
  return nil
end

PASO("lo que espera el fin de la pelea corre aunque el juego no avise que terminó", function()
  REVISA(type(N.Destrabar) == "function", "no hay N.Destrabar")
  local corrio = false
  enPelea = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  N.FueraDeCombate("banco.destrabar", function() corrio = true end)
  TIEMPO(1)
  REVISA(not corrio, "corrió en plena pelea")
  -- la pelea acaba con una pantalla de carga: el juego no manda PLAYER_REGEN_ENABLED
  enPelea = false
  TIEMPO(6)
  REVISA(corrio, "lo que esperaba el fin de la pelea sigue esperando (hay que recargar)")
  REVISA(N.PendientesDeCombate() == 0, "la cola de después de la pelea sigue con " .. N.PendientesDeCombate())
  REVISA(silencio("destrabado: nucleo.fueraDeCombate"), "no quedó anotado en /alfa errores qué se destrabó")
end)

PASO("las bolsas vuelven a ser de Alfa aunque el juego no avise el fin de la pelea", function()
  local Bo = NS_OF("Alfa_Bolsas")
  local R = Bo and Bo.Reemplazo
  if not (R and R.DelJuegoEnPelea and R.Activo and R.Activo()) then
    print("MIDE [destrabar] sin el reemplazo de bolsas activo en esta escena: se salta")
    return
  end
  -- (1.7.1: las bolsas pasan al juego en pelea solo si él protege las casillas)
  local protegidas = Bo.Botones.Protegidas
  Bo.Botones.Protegidas = function() return true end
  enPelea = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  REVISA(R.DelJuegoEnPelea(), "en pelea, las bolsas no pasaron al juego")
  enPelea = false
  TIEMPO(6)
  REVISA(not R.DelJuegoEnPelea(), "la tecla B se quedó con las bolsas del juego (hay que recargar)")
  Bo.Botones.Protegidas = protegidas
end)

PASO("sin nada atorado, nada se toca ni se anota", function()
  local antes = 0
  for _, v in pairs(N.Destrabados()) do antes = antes + v end
  TIEMPO(10)
  local despues = 0
  for _, v in pairs(N.Destrabados()) do despues = despues + v end
  REVISA(despues == antes, "destrabó algo sin estar atorado")
  -- y la pelea normal, con su aviso, no cuenta como atorada
  local corrio = false
  enPelea = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  N.FueraDeCombate("banco.normal", function() corrio = true end)
  enPelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  TIEMPO(6)
  despues = 0
  for _, v in pairs(N.Destrabados()) do despues = despues + v end
  REVISA(corrio and despues == antes, "una pelea normal contó como atorada")
end)

PASO("un error del mapa o las bolsas del juego queda anotado (antes, en ningún lado)", function()
  N.AnotarError([[Interface/AddOns/Blizzard_WorldMap/Blizzard_WorldMap.lua:120: attempt to index a nil value]], "")
  REVISA(silencio("juego:mapa"), "el error del mapa del juego no quedó en /alfa errores")
  N.AnotarError([[Interface/AddOns/Blizzard_Container/ContainerFrame.lua:44: bad argument]], "")
  REVISA(silencio("juego:bolsas"), "el error de las bolsas del juego no quedó en /alfa errores")
  N.AnotarError([[Interface/AddOns/OtroAddon/x.lua:1: boom]], "")
  REVISA(not silencio("juego:otro"), "anotó un error de otro addon")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
