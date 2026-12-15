-- Prueba de la 1.7.9 (mejora 42): el mapa suelta su terreno al cerrarlo.
-- banco: BANCO_FIEL=1
--
-- El mapa de Alfa guardaba hasta 440 mosaicos de terreno y no los soltaba al cerrarlo (Lienzo.lua): se
-- quedaban en memoria toda la sesión. Ahora, 2 min después de cerrarlo y fuera de pelea, se sueltan; al
-- reabrir se piden otra vez con su fundido. Reabrir antes de 2 min no cambia nada.
PRUEBA_AREA("1.7.9 mapa suelta el terreno")
PRUEBA_ENTRAR()
RELOJ_FIEL() -- (los 2 min se cuentan de verdad: sin esto el banco corre cada espera al instante)
local N = AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")
local V, Lz = Mu and Mu.Ventana, Mu and Mu.Lienzo
N.Datos("mundo").atajosVistos = true

local function mosaicos() return Lz and Lz.Mosaicos and Lz.Mosaicos() or 0 end
local lock = InCombatLockdown
local function pelea(si)
  if si then
    InCombatLockdown = function() return true end
    FIRE_EVENT("PLAYER_REGEN_DISABLED")
  else
    InCombatLockdown = lock
    FIRE_EVENT("PLAYER_REGEN_ENABLED")
  end
end

local function abrirCerca()
  V.Abrir()
  TIEMPO(1)
  V.IrAZona(1429) -- Bosque de Elwynn: de cerca, con su terreno
  TIEMPO(4)
end

PASO("abrir el mapa de cerca: el terreno se carga", function()
  if not REVISA(V and V.Abrir and Lz, "falta el mapa de Alfa") then return end
  abrirCerca()
  REVISA(mosaicos() > 0, "de cerca no se cargó ningún mosaico de terreno")
  print("DATO mosaicos con el mapa abierto: " .. mosaicos())
end)

PASO("cerrado menos de 2 min y reabierto: sin cambios", function()
  if not V then return end
  local antes = mosaicos()
  V.Cerrar()
  TIEMPO(60)
  REVISA(mosaicos() == antes, "a 1 min de cerrar ya se soltó el terreno")
  V.Abrir()
  TIEMPO(1)
  REVISA(mosaicos() > 0, "al reabrir pronto no está el terreno")
  V.Cerrar()
  TIEMPO(90)
  REVISA(mosaicos() > 0, "reabrir no volvió a contar los 2 min desde el último cierre")
end)

PASO("cerrado 2 min: se suelta todo", function()
  if not V then return end
  TIEMPO(40)
  REVISA(mosaicos() == 0, "5 min después de cerrar el mapa siguen " .. mosaicos() .. " mosaicos en memoria")
end)

PASO("al reabrir vuelve con su fundido", function()
  if not V then return end
  abrirCerca()
  REVISA(mosaicos() > 0, "al reabrir no volvió el terreno")
  local tapa = Lz.Tapa and Lz.Tapa()
  REVISA(tapa == nil or tapa >= 0, "la tapa quedó rota")
end)

PASO("en pelea no se suelta: espera a que termine", function()
  if not V then return end
  V.Cerrar()
  TIEMPO(100)
  pelea(true)
  TIEMPO(60)
  REVISA(mosaicos() > 0, "se soltó el terreno en plena pelea")
  pelea(false)
  TIEMPO(3)
  REVISA(mosaicos() == 0, "al terminar la pelea no se soltó el terreno")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
