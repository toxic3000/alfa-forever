-- banco: BANCO_FIEL=1
-- banco: BANCO_CUENTA_COPIA=cuenta_actual
-- 1.8.4 (momentos, b): ninguna página de Alfa tarda de más en abrirse, ni siquiera las que tú nunca abres (Bolsas, Juntar,
-- Pescar, Vender y subastar, Talentos, Lya, Combate, Para ti, Curación). PC lenta (todo cuesta x2), cuenta real.
--   Tope: 40 ms por cuadro en la segunda vez de cada página; en la primera, 40 salvo las que ya pasaban y se anotan abajo con
--   su razón (su tope es lo que medían más un margen: bajarlas es un trabajo aparte). Una página NUEVA no tiene excepción.
--   KPI: antes no había cuenta de ninguna; ahora las 32 páginas tienen tope (en la 1.9.0 Talentos, 66 ms, e Inicio, 44; desde la 1.9.1 los dos bajo 40).
PRUEBA_AREA("1.8.4 cada página en una PC lenta")
BANCO_MOMENTOS = true
dofile("tools/banco/lento.lua")
JUGADOR_TOXIC()
LENTO.Instalar()
ENTRAR_FIEL({ asentado = true })
local O = Alfa.Options or Alfa.UI and Alfa.UI.Options
local TOPE, TOPE2 = 40, 40
-- (medido en x2 el 19/12: primera apertura; la razón es lo que carga la primera vez)
local EXCEPCIONES = {
  combate = 75,     -- Combate: medidor y sus pestañas (60)
  oficios = 70,     -- Mis oficios: lee tus recetas (55)
  planes = 52,      -- Planes (40)
  mazmorras = 48,   -- (36)
  parati = 48,      -- Para ti (35)
  guide = 48,       -- (35)
  dia = 48,         -- Cómo voy (33)
}
local NUNCA = { "bolsas", "recoleccion", "pesca", "comercio", "builds", "lya", "combate", "curacion", "parati" }

Alfa.Fire("SHOW_OPTIONS", "guia")
CUADROS_JUEGO(1, 60)
local function abrir(k)
  LENTO.Reiniciar()
  LENTO.EnCuadro("Select " .. k, O.Select, k, nil, true)
  local i = 0
  while O.ArmandoPagina and O.ArmandoPagina() and i < 200 do CUADROS_JUEGO(1 / 60, 60) i = i + 1 end
  CUADROS_JUEGO(0.5, 60)
  return LENTO.Peor(0)
end
local paginas = {}
for _, p in ipairs(O.Pages()) do paginas[#paginas + 1] = p.key end
local hay = {}
for _, k in ipairs(paginas) do hay[k] = true end

PASO("las páginas que tú nunca abres están en la lista", function()
  for _, k in ipairs(NUNCA) do REVISA(hay[k], "la página «" .. k .. "» ya no existe: quítala de NUNCA") end
  for k in pairs(EXCEPCIONES) do REVISA(hay[k], "la excepción «" .. k .. "» ya no es una página") end
end)

-- (1.9.1: el catálogo de objetos lo carga «Para ti» de fondo, cuando le toca, en un cuadro suyo: caía encima de una página
-- distinta cada vez y salía como lentitud de ella. Es un paquete, no se parte: aquí va antes y con su propio tope)
PASO("el catálogo de objetos, en su cuadro", function()
  local AD = rawget(_G, "AlfaDatos")
  if not (AD and AD.CargarObjetos) or AD.ObjetosListos() then return end
  local t = LENTO.Ahora()
  REVISA(AD.CargarObjetos(), "no cargó el catálogo de objetos")
  local d = LENTO.Ahora() - t
  print(string.format("  el catálogo de objetos: %.1f ms (tope 52)", d))
  REVISA(d <= 52, string.format("el catálogo de objetos tardó %.0f ms (tope 52)", d))
  CUADROS_JUEGO(1, 60)
end)

PASO("primera apertura de cada página", function()
  for _, k in ipairs(paginas) do
    local peor, q = abrir(k)
    local tope = EXCEPCIONES[k] or TOPE
    print(string.format("  %-14s %6.1f ms (tope %d)", k, peor, tope))
    REVISA(peor <= tope, string.format("la página «%s» tardó %.0f ms en un cuadro al abrirse (tope %d, PC x%g): %s", k, peor, tope, LENTO.factor, q))
  end
end)

PASO("segunda apertura: todas, bajo el tope", function()
  for _, k in ipairs(paginas) do
    local peor, q = abrir(k)
    REVISA(peor <= TOPE2, string.format("la página «%s» tardó %.0f ms la segunda vez (tope %d): %s", k, peor, TOPE2, q))
  end
end)

PASO("la batería ve un tirón de verdad (si no, no sirve)", function()
  local real = O.Select
  O.Select = function(...)
    local t = os.clock() while os.clock() - t < 0.06 do end -- 60 ms de verdad
    return real(...)
  end
  local peor = abrir("about")
  O.Select = real
  REVISA(peor > TOPE2, string.format("con un tirón de 60 ms puesto a propósito, la batería midió solo %.0f ms", peor))
end)
PRUEBA_FIN()
