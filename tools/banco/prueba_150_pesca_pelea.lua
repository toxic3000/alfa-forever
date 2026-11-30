-- Prueba de la 1.5.0: el botón seguro de la barra de Pesca (AlfaPescaSeguro) cuando la
-- pelea empieza.
-- En la serie (escenarios 4 y 5, con el vigía de marcos protegidos del banco) salió
-- «ADDON_ACTION_BLOCKED: Hide en un marco protegido en pelea (AlfaPescaSeguro)», desde el
-- oyente de PLAYER_REGEN_DISABLED (Alfa_Pesca/Barra.lua). El juego manda ese aviso justo
-- antes del candado de la pelea, así que lo normal es que todavía se pueda esconder; pero
-- si el aviso llega cuando el candado ya está puesto (un /reload en plena pelea, un
-- cuadro atrasado), esconderlo es una acción bloqueada. Ahora:
--   1. Con el candado ya puesto, el aviso no toca el botón seguro (ningún bloqueo).
--   2. Al salir de la pelea, el botón seguro se suelta solo.
--   3. Con el aviso a tiempo (antes del candado), se esconde como siempre.
PRUEBA_AREA("1.5.0 pesca en pelea")
PRUEBA_ENTRAR()
local P = NS_OF("Alfa_Pesca")
local B = AlfaBase
local enPelea = false
local icl = InCombatLockdown
InCombatLockdown = function() return enPelea end

local function bloqueos()
  local l = rawget(_G, "BLOQUEOS_BANCO")
  return type(l) == "table" and #l or 0
end

-- Un botón del Kit cualquiera bajo el ratón, cubierto por el botón seguro.
local dueno = CreateFrame("Button", nil, UIParent)
dueno:SetSize(40, 40)
dueno:SetPoint("CENTER")
dueno:Show()

PASO("con el candado ya puesto, el aviso de pelea no toca el botón seguro", function()
  REVISA(P and P.Cubrir, "falta Alfa_Pesca (M.Cubrir)")
  if not (P and P.Cubrir) then return end
  P.Cubrir(dueno, { type = "macro", macrotext = "/cast Pesca" })
  local seguro = rawget(_G, "AlfaPescaSeguro")
  REVISA(seguro and seguro:IsShown(), "el botón seguro no cubrió al botón")
  local antes = bloqueos()
  enPelea = true
  -- El aviso llega tarde: el candado ya está (directo al marco de eventos de Alfa, sin
  -- el «antes del candado» de FIRE_EVENT).
  local errores = #ERRORS
  FIRE(B.marcoEventos, "OnEvent", "PLAYER_REGEN_DISABLED")
  REVISA(bloqueos() == antes, "el aviso de pelea tocó el botón seguro con el candado puesto (" .. (bloqueos() - antes) .. " acciones bloqueadas)")
  local nuevos = {}
  for i = errores + 1, #ERRORS do
    local e = tostring(ERRORS[i])
    if e:find("ADDON_ACTION_BLOCKED", 1, true) then nuevos[#nuevos + 1] = e:match("[^\n]*") end
  end
  REVISA(#nuevos == 0, "acción bloqueada: " .. table.concat(nuevos, " | "))
end)

PASO("al salir de la pelea el botón seguro se suelta", function()
  enPelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  TIEMPO_CORTO(0.5)
  local seguro = rawget(_G, "AlfaPescaSeguro")
  REVISA(seguro and not seguro:IsShown(), "terminada la pelea, el botón seguro sigue encima del botón")
end)

PASO("con el aviso a tiempo, se esconde como siempre", function()
  P.Cubrir(dueno, { type = "macro", macrotext = "/cast Pesca" })
  local seguro = rawget(_G, "AlfaPescaSeguro")
  local antes = bloqueos()
  -- Como el juego: el aviso llega y luego se pone el candado.
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  enPelea = true
  REVISA(seguro and not seguro:IsShown(), "el aviso a tiempo no escondió el botón seguro")
  REVISA(bloqueos() == antes, "el aviso a tiempo dio una acción bloqueada")
  enPelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
end)

InCombatLockdown = icl
PRUEBA_FIN()
