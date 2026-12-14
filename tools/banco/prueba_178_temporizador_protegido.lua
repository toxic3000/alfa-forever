-- Prueba de la 1.7.8: los temporizadores del núcleo, protegidos y medidos (N.Despues).
--
-- El error del jugador (14/12) salió de la cola de nombres de PNJ (DatosPropios.lua, revisarPnj),
-- que corría con un C_Timer.After crudo: un error ahí llega como ventana roja CADA vez (y el tirón
-- sale sin nombre). Con N.Despues el error se anota en /alfa errores, la ventana sale una vez cada
-- 30 s (AlfaBase.Error) y la cola sigue atendiendo a los siguientes PNJ.
-- Se fuerza una falla dentro de la cola: InCombatLockdown truena solo cuando lo llama DatosPropios.lua.
PRUEBA_AREA("1.7.8 temporizador protegido")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local AD = rawget(_G, "AlfaDatos")

local original = InCombatLockdown
local romper = false
InCombatLockdown = function(...)
  if romper then
    local info = debug.getinfo(2, "S")
    if info and tostring(info.source):find("DatosPropios", 1, true) then error("Interface/AddOns/Alfa_Nucleo/DatosPropios.lua:3760: falla de prueba en la cola de PNJ", 0) end
  end
  return original(...)
end

local function ventanasDe(texto, desde)
  local n = 0
  for i = desde + 1, #ERRORS do if tostring(ERRORS[i]):find(texto, 1, true) then n = n + 1 end end
  return n
end
local function cuentaAnotada(texto)
  for _, e in ipairs(N.Errores and N.Errores() or {}) do
    if type(e) == "table" and tostring(e.msg):find(texto, 1, true) then return tonumber(e.n) or 1 end
  end
  return 0
end

PASO("una falla en la cola de PNJ: una ventana, cinco anotadas", function()
  if not REVISA(type(AD) == "table" and type(AD.PedirNombre) == "function", "no existe AlfaDatos.PedirNombre") then return end
  local antes = #ERRORS
  romper = true
  for i = 1, 5 do
    AD.PedirNombre("pnj", 910000 + i)
    RUN_TIMERS(2)
  end
  romper = false
  local ventanas = ventanasDe("falla de prueba en la cola de PNJ", antes)
  local anotadas = cuentaAnotada("falla de prueba en la cola de PNJ")
  print(("PRUEBA: %d ventanas rojas y %d anotadas en /alfa errores"):format(ventanas, anotadas))
  REVISA(ventanas == 1, "la misma falla sacó " .. ventanas .. " ventanas rojas en 10 s (debía ser 1: N.Despues + AlfaBase.Error)")
  REVISA(anotadas >= 5, "en /alfa errores la falla se contó " .. anotadas .. " veces (debían ser 5)")
  -- (las ventanas que esta escena provocó a propósito no cuentan como error de la escena)
  for i = #ERRORS, antes + 1, -1 do
    if tostring(ERRORS[i]):find("falla de prueba en la cola de PNJ", 1, true) then table.remove(ERRORS, i) end
  end
end)

PASO("la cola sigue: el siguiente PNJ recibe su nombre", function()
  local oido
  AD.AlNombre(function(tipo, id, nombre) if id == 920001 then oido = nombre end end)
  local T = rawget(_G, "C_TooltipInfo")
  C_TooltipInfo = { GetHyperlink = function(enlace)
    if tostring(enlace):find("920001", 1, true) then return { lines = { { leftText = "Lobo de prueba" } } } end
    return nil
  end }
  AD.PedirNombre("pnj", 920001)
  RUN_TIMERS(3)
  C_TooltipInfo = T
  REVISA(oido == "Lobo de prueba", "tras la falla, la cola no le dio su nombre al siguiente PNJ: " .. tostring(oido))
end)

InCombatLockdown = original
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
