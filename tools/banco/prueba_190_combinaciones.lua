-- Prueba de la 1.9.0 (batería, una combinación que nadie probaba): LETRA GRANDE + COLORES PARA DALTONISMO + PC LENTA, y
-- (con tools/bateria.py) en un idioma largo (alemán, ruso).
--
-- Cada una se probaba sola: la PC lenta (prueba_184_pc_lenta/_paginas), la letra y los idiomas (prueba_letras, tools/lenguas.py).
-- Pero con la letra un escalón más grande todo se arma más ancho y más alto, y con un idioma largo, más todavía: es donde un
-- texto se corta o una página tarda de más. Aquí se abren las 30 y tantas páginas con la letra grande y el daltonismo prendidos,
-- en una PC lenta (todo cuesta x2), y se revisa:
--   * ninguna falla de Lua ni acción bloqueada (y las reglas de nunca.lua, como en toda escena);
--   * ninguna página pasa del tope de su primera apertura (el de prueba_184_paginas más un cuarto, por la letra grande);
--   * en cada página, ningún texto se corta ni se sale de su caja (el detector del banco: CORTADO/SALE, con tools/bateria.py o
--     con tools/lenguas.py --escenas prueba_190_combinaciones.lua).
-- Dos modos, porque el banco fiel (BANCO_FIEL=1) cambia las medidas de las letras y da «cortados» que no son:
--   sin BANCO_FIEL: la letra y el idioma (SNAP de cada página para el detector); tools/bateria.py lo corre en esMX, deDE y ruRU;
--   con BANCO_FIEL=1 (y BANCO_CUENTA_COPIA=cuenta_actual): la PC lenta, con los topes de milisegundos de cada página.
-- BANCO_FALLA_COMBINACIONES=1 pone a propósito un tirón de 90 ms en una página para ver que la prueba lo ve.
PRUEBA_AREA("1.9.0 letra grande, daltonismo y PC lenta")
BANCO_MOMENTOS = true
BANCO_LETRA = 0.64 -- (como vistas.lua: el ancho de la letra con que el detector de textos cortados mide)
-- (el cirílico en negrita mide ~0,69 em por letra con la letra de verdad: con 0,64 el título «Наборы» salía cortado solo en el
-- dibujo; igual que en prueba_190_paginas_letra. En el juego GetStringWidth mide con la letra real.)
do
  local loc = type(AlfaIdiomaDB) == "table" and AlfaIdiomaDB.idioma or ""
  if loc == "ruRU" then BANCO_LETRA = 0.7 end
end
SNAPSHOTS = {}
local function SNAP(nombre, raiz)
  local entries, l, b, w, h = DUMP(raiz)
  SNAPSHOTS[nombre] = { entries = entries, l = l, b = b, w = w, h = h }
end
dofile("tools/banco/lento.lua")
local FIEL = os.getenv and os.getenv("BANCO_FIEL") == "1"
if FIEL then
  JUGADOR_TOXIC()
  LENTO.Instalar()
  ENTRAR_FIEL({ asentado = true })
else
  JUGADOR({ nivel = 37, clase = "WARRIOR", bando = "Alianza", raza = "Enano" })
  PRUEBA_ENTRAR()
end
local N = AlfaNucleo
local O = Alfa.Options or Alfa.UI and Alfa.UI.Options
N.PonerAjuste("nucleo.letraGrande", true)
N.PonerAjuste("nucleo.daltonico", true)
Alfa.Fire("SHOW_OPTIONS", "guia")
CUADROS_JUEGO(2, 60)
local F = LENTO.factor / 2
local TOPE = 40 * 1.25 * F
local EXCEPCIONES = { builds = 95, combate = 75, oficios = 70, inicio = 65, planes = 52, mazmorras = 48, parati = 48, guide = 48, dia = 48 }
local FALLA = os.getenv and os.getenv("BANCO_FALLA_COMBINACIONES")

local function abrir(k)
  LENTO.Reiniciar()
  local real = O.Select
  if FALLA and k == "about" then O.Select = function(...) local t = os.clock() while os.clock() - t < 0.09 do end return real(...) end end
  LENTO.EnCuadro("Select " .. k, O.Select, k, nil, true)
  O.Select = real
  local i = 0
  while O.ArmandoPagina and O.ArmandoPagina() and i < 200 do CUADROS_JUEGO(1 / 60, 60) i = i + 1 end
  CUADROS_JUEGO(0.5, 60)
  return LENTO.Peor(0)
end

PASO("la letra grande y el daltonismo están prendidos", function()
  REVISA(N.Ajuste("nucleo.letraGrande") == true and N.Ajuste("nucleo.daltonico") == true, "los ajustes no quedaron prendidos")
  REVISA(AlfaNucleo.Kit.Daltonico() == true, "el Kit no ve el daltonismo")
end)

PASO("cada página, con la letra grande, en una PC lenta", function()
  local f, n = nil, 0
  for _, p in ipairs(O.Pages()) do
    local peor, q = abrir(p.key)
    local tope = (EXCEPCIONES[p.key] and EXCEPCIONES[p.key] * 1.25 or 40 * 1.25) * F
    if FIEL then REVISA(peor <= tope, string.format("la página «%s» tardó %.0f ms en un cuadro con la letra grande (tope %.0f, PC x%g): %s", p.key, peor, tope, LENTO.factor, q)) end
    f = O.frame or rawget(_G, "AlfaOptions")
    if not FIEL and f and f:IsShown() then SNAP("combinacion-" .. p.key, f) n = n + 1 end
    for t = 2, math.min(#(p.tabs or {}), 2) do
      if O.SelectTab then pcall(O.SelectTab, p.key, t) end
      CUADROS_JUEGO(0.5, 60)
    end
  end
  local abiertas = #O.Pages()
  print("COMBINACIONES páginas: " .. abiertas .. (FIEL and " con tope de milisegundos (PC x" .. LENTO.factor .. ")" or ", " .. n .. " fotografiadas"))
  REVISA(abiertas >= 25 and (FIEL or n >= 25), "se abrieron solo " .. n .. " páginas de " .. abiertas)
end)

PASO("la combinación ve un tirón de verdad (si no, no sirve)", function()
  if not FIEL then return end
  local real = O.Select
  O.Select = function(...) local t = os.clock() while os.clock() - t < 0.12 do end return real(...) end
  local peor = abrir("about")
  O.Select = real
  REVISA(peor > TOPE, string.format("con un tirón de 120 ms puesto a propósito, la prueba midió solo %.0f ms", peor))
end)
PRUEBA_FIN()
