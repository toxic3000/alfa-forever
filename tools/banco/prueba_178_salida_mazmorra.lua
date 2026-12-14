-- Prueba de la 1.7.8: al salir de la mazmorra, una tarjeta y no una ráfaga.
--
-- Lo que esperó la pelea (y la calma de la mazmorra) salía de uno en uno al terminar, un aviso por
-- segundo. Ahora, al salir de la instancia con 3 o más avisos útiles esperando, sale UNA tarjeta
-- («Mientras cazabas adentro») que los cuenta, y cada uno queda en «Lo que me perdí» con su botón.
BANCO_MOMENTOS = true
PRUEBA_AREA("1.7.8 salida de la mazmorra")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local L = K.L

local dentro, pelea = false, false
local II, ICL, UAC = IsInInstance, InCombatLockdown, UnitAffectingCombat
IsInInstance = function() if dentro then return true, "party" end return false, "none" end
InCombatLockdown = function() return pelea end
UnitAffectingCombat = function(u) if u == "player" then return pelea end return UAC and UAC(u) end

local salieron = {}
N.Escuchar("ALFA_AVISO", function(o) if type(o) == "table" then salieron[#salieron + 1] = tostring(o.titulo) end end)
local function correr(n) for _ = 1, n do RUN_TIMERS(1) end end

PASO("seis avisos esperan dentro y sales: una tarjeta", function()
  dentro = true
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  correr(8)
  pelea = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  for i = 1, 6 do
    K.Aviso({ titulo = "Algo de la mazmorra " .. i, texto = "Para leer con calma.", lya = false,
      acciones = { { texto = "Ver", alClic = function() end } } })
  end
  correr(2)
  REVISA(#salieron == 0, "salieron avisos en plena pelea")
  -- acabas la pelea y sales en el mismo momento
  pelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  dentro = false
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  correr(30)
  local tarjetas, sueltos = 0, 0
  for _, t in ipairs(salieron) do
    if t == L["Mientras cazabas adentro"] then tarjetas = tarjetas + 1 end
    if t:find("^Algo de la mazmorra") then sueltos = sueltos + 1 end
  end
  print(("PRUEBA: al salir, %d marcos (%d tarjetas, %d sueltos)"):format(#salieron, tarjetas, sueltos))
  REVISA(sueltos == 0, "al salir salieron " .. sueltos .. " avisos de uno en uno (debía ser una tarjeta)")
  REVISA(tarjetas == 1, "al salir no salió la tarjeta «Mientras cazabas adentro» (" .. tarjetas .. ")")
  local enCampanita = 0
  for _, e in ipairs(N.Perdidos and N.Perdidos() or {}) do
    if type(e) == "table" and tostring(e.titulo):find("^Algo de la mazmorra") then
      enCampanita = enCampanita + 1
      REVISA(N.AccionPerdido and N.AccionPerdido(e) ~= nil, "«" .. tostring(e.titulo) .. "» perdió su botón en la campanita")
    end
  end
  REVISA(enCampanita == 6, "en «Lo que me perdí» quedaron " .. enCampanita .. " de 6")
end)

PASO("con menos de tres, salen solos", function()
  salieron = {}
  dentro = true
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  correr(8)
  pelea = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  K.Aviso({ titulo = "Uno de la mazmorra", texto = "Solo uno.", lya = false })
  pelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  dentro = false
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  correr(30)
  local visto = false
  for _, t in ipairs(salieron) do if t == "Uno de la mazmorra" then visto = true end end
  REVISA(visto, "un solo aviso que esperaba no salió al salir")
end)

IsInInstance, InCombatLockdown, UnitAffectingCombat = II, ICL, UAC
BANCO_MOMENTOS = nil
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
