-- banco: BANCO_FIEL=1
-- banco: BANCO_CUENTA_COPIA=cuenta_actual
-- Prueba de la 1.9.1 (18, 24 y 25): tocar la ventana de Alfa. Cuenta real, PC lenta (todo cuesta x2).
--
-- (18) En el juego, un clic en la ventana paró 35 ms y otro 25. Lo que se midió: al cambiar de página la barra se pintaba dos
--      veces en el mismo clic (la segunda, para el «‹») y Talentos se armaba entera de un jalón. Se mide el cuadro del clic.
-- (25) Talentos (66 ms) e Inicio (44), y (24) Mis misiones, por primera vez: su cuadro más largo, bajo 40.
--      Talentos se llenaba dentro de un pcall, donde Lua no deja parar; Inicio llenaba sin parar entre bloque y bloque, y Mis
--      misiones leía los datos de las mazmorras de una vez.
PRUEBA_AREA("1.9.1 ventana")
BANCO_MOMENTOS = true
dofile("tools/banco/lento.lua")
JUGADOR_TOXIC()
LENTO.Instalar()
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local O = Alfa.Options or Alfa.UI and Alfa.UI.Options
local CLIC, PAGINA = 10 * LENTO.factor, 20 * LENTO.factor
Alfa.Fire("SHOW_OPTIONS", "guia")
CUADROS_JUEGO(1, 60)

-- Un clic en una página -> ms del cuadro del clic, ms del cuadro más largo contando el clic y el que sigue juntos
local function tocar(k)
  LENTO.Reiniciar()
  local t = LENTO.Ahora()
  LENTO.EnCuadro("clic " .. k, O.Select, k, nil, true)
  local clic = LENTO.Ahora() - t
  local i = 0
  while O.ArmandoPagina() and i < 200 do CUADRO_JUEGO(1 / 60) i = i + 1 end
  CUADROS_JUEGO(0.4, 60)
  local peor, que = LENTO.Peor(0)
  return clic, peor, que
end

local primeras = {}
PASO("Inicio, Talentos y Mis misiones, por primera vez", function()
  for _, k in ipairs({ "inicio", "builds", "rutas" }) do
    local clic, peor, que = tocar(k)
    primeras[k] = clic
    print(string.format("MEDIDA 25: «%s» por primera vez, su cuadro más largo %.0f ms (tope %d, x%d)", k, peor, PAGINA, LENTO.factor))
    REVISA(peor <= PAGINA, string.format("la página «%s» tardó %.0f ms en un cuadro (tope %d): %s", k, peor, PAGINA, tostring(que)))
    REVISA(O.page and O.page.key == k and O.view and O.view:IsShown() and (O.view:GetHeight() or 0) > 50, "la página «" .. k .. "» no quedó completa")
  end
end)

PASO("el cuadro del clic, en cada página que usas", function()
  local peor, cual = 0, nil
  for k, c in pairs(primeras) do if c > peor then peor, cual = c, k end end
  for _ = 1, 2 do
    for _, k in ipairs({ "guide", "planes", "dia", "rutas", "inicio", "builds", "oficios" }) do
      local c = tocar(k)
      if c > peor then peor, cual = c, k end
    end
  end
  print(string.format("MEDIDA 18: el clic más largo, %.0f ms (tope %d, x%d): %s", peor, CLIC, LENTO.factor, tostring(cual)))
  REVISA(peor <= CLIC, string.format("tocar «%s» paró %.0f ms (tope %d)", tostring(cual), peor, CLIC))
end)

PASO("el «‹» sale, dice a dónde vuelve y vuelve", function()
  tocar("inicio") tocar("builds")
  local V = NS_OF("Alfa_Bienvenida").Ventana
  REVISA(V and V.Atras, "la ventana perdió su «volver»")
  if V and V.Atras then
    REVISA(tostring(V.textoVolver):find("Inicio", 1, true), "el «‹» no dice a dónde vuelve: " .. tostring(V.textoVolver))
    V.Atras()
    CUADROS_JUEGO(0.5, 60)
    REVISA(O.page and O.page.key == "inicio", "«‹» no volvió a Inicio: " .. tostring(O.page and O.page.key))
  end
end)
PRUEBA_FIN()
