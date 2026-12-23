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
