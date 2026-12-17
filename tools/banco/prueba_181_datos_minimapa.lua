-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.1 (equipo de datos, punto 17): la misión que dan varios sale en todas sus zonas.
--
-- Con el mapa cerrado (el minimapa) Alfa arma solo el índice de tu zona (Alfa_Mundo/MisionesColor.lua, 1.7.9) con
-- AlfaDatos.MisionesDeZona(zona): las misiones cuya zona es la del PRIMER lugar del PRIMER PNJ que la da. Una misión
-- con varios PNJ en zonas distintas no salía en el minimapa de la zona del segundo (hasta abrir el mapa grande y
-- armar el índice entero). Ahora tools/datos.py escribe el campo 11 de «alreves» (las que también se toman ahí) y
-- el minimapa pide AD.MisionesDeZona(zona, true). La Enciclopedia sigue igual (cada misión en una zona).
-- Misión de verdad: 109 (nivel 10) la dan seis PNJ; su zona de arriba es Páramos de Poniente (1436) y también se toma
-- en Elwynn (1429).
PRUEBA_AREA("1.8.1 datos: varios que la dan, todas sus zonas")
dofile("tools/banco/ruta170.lua")
local T = R170
T.hechas[109] = nil
local N = T.Entrar()
local AD = rawget(_G, "AlfaDatos")
local MM = NS_OF("Alfa_Mundo")
local Mc = MM and MM.MisionesColor

local function tiene(l, q) for _, x in ipairs(l or {}) do if x == q then return true end end return false end
local function enLista(zona)
  for _, e in ipairs(Mc.Lista(zona, 36, { grises = true }) or {}) do if e.q == 109 then return e end end
  return nil
end
local function armar(zona)
  local listo
  Mc.Indexar(function() listo = true end, true, zona)
  for _ = 1, 600 do if listo then break end TIEMPO(0.1) RUN_TIMERS(1) end
  return listo
end

PASO("AlfaDatos: la zona de arriba y las otras donde se toma", function()
  REVISA(AD.Cargar(), "no cargó el paquete de datos")
  REVISA(tiene(AD.MisionesDeZona(1436), 109), "la 109 no es de Páramos de Poniente")
  REVISA(not tiene(AD.MisionesDeZona(1429), 109), "sin «true», la 109 ya sale en Elwynn (la Enciclopedia la vería dos veces)")
  local todas = AD.MisionesDeZona(1429, true)
  REVISA(tiene(todas, 109), "con «true», la 109 no sale en Elwynn: el minimapa de Elwynn no la ve")
  local vistas, repetidas = {}, 0
  for _, q in ipairs(todas) do if vistas[q] then repetidas = repetidas + 1 end vistas[q] = true end
  REVISA(repetidas == 0, "AD.MisionesDeZona(1429, true) repite misiones: " .. repetidas)
  local solo = AD.MisionesDeZona(1429)
  REVISA(#todas > #solo, "con «true» no salió ninguna de más")
  for i, q in ipairs(solo) do
    if todas[i] ~= q then REVISA(false, "con «true» cambió el orden de las de la zona") break end
  end
end)

PASO("el minimapa (índice de tu zona) la pone en Elwynn, donde la dan", function()
  REVISA(Mc and Mc.Indexar and Mc.Lista, "no está el mapa de misiones por color")
  if not (Mc and Mc.Indexar) then return end
  Mc.Olvidar()
  REVISA(armar(1429), "el índice de Elwynn no terminó de armarse")
  local e = enLista(1429)
  REVISA(e ~= nil, "la 109 no sale en el minimapa de Elwynn (solo la tenía Páramos de Poniente)")
  if e then
    REVISA(e.x and e.y and e.x > 0 and e.x < 100 and e.y > 0 and e.y < 100, "su punto no está dentro de Elwynn")
  end
end)

PASO("lo mismo que el índice entero (una sola verdad)", function()
  if not (Mc and Mc.Indexar) then return end
  local parcial = enLista(1429)
  Mc.Olvidar()
  REVISA(armar(nil), "el índice entero no terminó de armarse")
  local entero = enLista(1429)
  REVISA(entero ~= nil, "el índice entero no tiene la 109 en Elwynn")
  if parcial and entero then
    REVISA(math.abs(parcial.x - entero.x) < 0.01 and math.abs(parcial.y - entero.y) < 0.01 and parcial.ref == entero.ref,
      "el de tu zona y el entero la ponen en lugares distintos")
  end
  REVISA(enLista(1436) ~= nil, "la 109 ya no sale en Páramos de Poniente")
end)

PRUEBA_FIN()
