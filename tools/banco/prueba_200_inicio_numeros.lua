-- Prueba de la 2.0.0: en Inicio, la experiencia por hora, el nivel y el oro siguen a la vista con una guía y una ruta puestas.
--
-- Antes no cabían por 3 px y desaparecían siempre; y la primera vez que abrías Alfa la página se medía sin el pie de la
-- ventana, así que «Llévame a…» quedaba debajo de él. Ahora se compactan primero la guía y la ruta; con letra enorme los
-- números pasan a una línea. Nada obliga a bajar.
PRUEBA_AREA("2.0.0 números de Inicio")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Ini = NS_OF("Alfa_Inicio")
local Po, P, Mo = Ini.Portada, Ini.Pagina, Ini.Montura
AlfaInicio.Paso = function() return { num = 3, total = 40, titulo = "Vallefresno · 20-23", texto = "Completa «La amenaza de los furbolgs»" } end
local nivel, ul = 20, UnitLevel
UnitLevel = function(u) if u == "player" or u == nil then return nivel end return ul(u) end
Mo.Equitacion = function() return 0 end

local function estado(nombre)
  local ui = Po.ui
  local linea = false
  for _, x in ipairs(Po.vamosDe or {}) do if x.clave == "numeros" then linea = x end end
  local alto, cabe = Po.view:GetHeight(), N.AltoPagina()
  print(("   %s: %d de %d; números %s; guía %d, ruta %d"):format(nombre, alto, cabe, ui.numeros:IsShown() and "en tarjetas" or linea and "en una línea" or "NO SE VEN",
    ui.guia:GetHeight(), ui.ruta:GetHeight()))
  REVISA(ui.guia:IsShown() and ui.ruta:IsShown(), nombre .. ": se fue la guía o la ruta")
  REVISA(alto <= cabe + 0.5, nombre .. (": la página mide %d y solo caben %d"):format(alto, cabe))
  return ui.numeros:IsShown(), linea
end
local function abrir()
  if P.OlvidarAlertas then P.OlvidarAlertas() end
  N.Emitir("SHOW_OPTIONS", "inicio") RUN_TIMERS(3)
end

PASO("la primera vez que se abre Alfa cabe entera", function()
  abrir()
  local s = estado("primera vez")
  REVISA(s, "los números no están")
  -- (el pie de la ventana ya cuenta: la página no se mide con más lugar del que habrá)
  local antes = N.AltoPagina()
  abrir()
  REVISA(math.abs(N.AltoPagina() - antes) < 1, ("la primera vez se midió con %d y luego con %d"):format(antes, N.AltoPagina()))
end)
PASO("con guía y ruta, en cada letra", function()
  for _, letra in ipairs({ "normal", "grande", "enorme" }) do
    N.PonerAjuste("nucleo.letra", letra)
    for _, n in ipairs({ 20, 38 }) do
      nivel = n
      abrir() N.RehacerPagina(Po.view) RUN_TIMERS(2)
      local tarjetas, linea = estado(letra .. ", nivel " .. n)
      -- (enorme y del 36 al 39, con el renglón de la montura: es lo único que ya no cabe)
      if not (letra == "enorme" and n == 38) then REVISA(tarjetas or linea, letra .. ", nivel " .. n .. ": los números no se ven") end
      if letra == "normal" and n == 20 then REVISA(tarjetas, "con letra normal los números no están en sus tarjetas") end -- (al 38 el renglón de la montura toma ese lugar: salen en una línea)
      if linea then REVISA(linea.texto:find("·", 1, true) and linea.ayuda and linea.ayuda ~= "", "la línea de números va vacía") end
    end
  end
  N.PonerAjuste("nucleo.letra", "normal")
end)
PASO("la línea de números se pone al día sola", function()
  local d = P.LineaNumeros()
  REVISA(d.clave == "numeros" and type(d.texto) == "string" and #d.texto > 3, "sin línea")
  nivel = 20
  abrir() N.RehacerPagina(Po.view) RUN_TIMERS(2)
  TIEMPO(70)
end)
PASO("el ratón sigue siendo del jugador", function() RATON_LIMPIO("al final") end)
PRUEBA_FIN()
