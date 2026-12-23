-- banco: BANCO_FIEL=1
-- banco: BANCO_CUENTA_COPIA=cuenta_actual
-- Prueba de la 1.9.1 (partida del 23/12): abrir Alfa en Planes desde el minimapa. Cuenta real, PC lenta (todo cuesta x2).
--
-- En el juego el clic del minimapa paró 32 ms (27, el primer pedazo de Planes) y se cargó Alfa_Mazmorras_Consejos: la idea
-- «Preparar la mazmorra» contaba los jefes de todas las de tu nivel de un jalón, dentro de un pcall, y contar pedía los consejos.
PRUEBA_AREA("1.9.1 partida")
BANCO_MOMENTOS = true
dofile("tools/banco/lento.lua")
JUGADOR_TOXIC()
LENTO.Instalar()
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local O = Alfa.Options or Alfa.UI and Alfa.UI.Options

local cargo = {}
local cp = N.CargarPaquete
N.CargarPaquete = function(n, ...) cargo[n] = true return cp(n, ...) end
-- el tramo más largo que «Preparar la mazmorra» corre sin poder soltar el cuadro
local largo, t0 = 0, nil
local function corta() if t0 then largo = math.max(largo, LENTO.Ahora() - t0) end t0 = nil end
local ep = N.EnPedazos
AlfaBase.EnPedazos = function(fn, op)
  op = op or {}
  local seguir, pausa, acaba = op.alSeguir, op.alPausar, op.alAcabar
  op.alSeguir = function() t0 = LENTO.Ahora() if seguir then seguir() end end
  op.alPausar = function() corta() if pausa then pausa() end end
  op.alAcabar = function(...) corta() if acaba then return acaba(...) end end
  return ep(fn, op)
end

PASO("abrir Planes desde el minimapa no para el juego ni carga los consejos", function()
  O.ultimaVista = "planes"
  local b = _G.AlfaMinimapButton
  LENTO.EnCuadro("clic", b:GetScript("OnClick"), b, "LeftButton")
  local i = 0
  while O.ArmandoPagina() and i < 200 do CUADRO_JUEGO(1 / 60) i = i + 1 end
  IGUAL(O.page and O.page.key, "planes", "se abrió en Planes")
  REVISA(largo > 0, "se midió algún pedazo")
  REVISA(largo <= 12 * LENTO.factor, string.format("un pedazo de Planes corrió %.0f ms sin soltar el cuadro (tope %d)", largo, 12 * LENTO.factor))
  REVISA(not cargo.Alfa_Mazmorras_Consejos, "abrir Planes no carga el paquete de consejos")
end)

PASO("y la idea de la mazmorra sigue saliendo", function()
  local R = NS_OF("Alfa_Rutas")
  local hay
  for _, p in ipairs(R.Planes.Plantillas()) do if p.clave == "mazmorra" then hay = p end end
  REVISA(hay and #hay.metas >= 4, "«Preparar la mazmorra» con sus metas")
end)

PASO("si algo cambia a media cuenta de la mazmorra, la respuesta vieja no se guarda", function()
  local V = NS_OF("Alfa_Mazmorras").V
  V.memoRecomendada = nil
  local r, una = N.Respiro, false
  N.Respiro = function(...) if not una then una = true FIRE_EVENT("QUEST_ACCEPTED", 1) end return r(...) end
  AlfaMazmorras.Recomendada()
  N.Respiro = r
  REVISA(una, "la cuenta pasó por un respiro")
  REVISA(V.memoRecomendada == nil, "se guardó la cuenta que empezó antes del cambio")
  AlfaMazmorras.Recomendada()
  REVISA(V.memoRecomendada ~= nil, "la siguiente sí se guarda")
end)

PASO("abrir una mazmorra en plena pelea: al salir, sus consejos llegan solos", function()
  local Mz = NS_OF("Alfa_Mazmorras")
  local key = AlfaMazmorras.Recomendada().key
  local icl, uac, pelea = InCombatLockdown, UnitAffectingCombat, true
  InCombatLockdown = function() return pelea end
  UnitAffectingCombat = function() return pelea end
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  AlfaMazmorras.Abrir(key, "jefes")
  CUADROS_JUEGO(15, 10) -- (que se asiente: los nombres que llegan también repintan)
  REVISA(not cargo.Alfa_Mazmorras_Consejos, "en pelea no se carga nada")
  REVISA(Mz.V.Visible(), "la página de la mazmorra está a la vista")
  pelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  CUADROS_JUEGO(0.5, 30)
  InCombatLockdown, UnitAffectingCombat = icl, uac
  REVISA(cargo.Alfa_Mazmorras_Consejos, "al salir de la pelea la página se llenó otra vez con los consejos")
end)

PASO("quien sí quiere los consejos los recibe después de contar", function()
  local D = NS_OF("Alfa_Mazmorras").D
  local key = AlfaMazmorras.Recomendada().key
  D.CuentaSiempre(key)
  local con = 0
  for _, j in ipairs(D.Jefes(key)) do if j.consejos then con = con + 1 end end
  REVISA(cargo.Alfa_Mazmorras_Consejos, "al pedir los jefes con todo, sí se cargan")
  REVISA(con > 0, "los jefes traen sus consejos")
end)
PRUEBA_FIN()
