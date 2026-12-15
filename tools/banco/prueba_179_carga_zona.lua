-- Prueba de la 1.7.9 (integración, carga al entrar): «Misiones que puedes aceptar» viene prendida de fábrica
-- (mejora 40) y, con los mapas cerrados (el minimapa y el mapa del juego), armaba el índice de las ~4 400
-- misiones al entrar: 13 MB apartados (prueba_150_carga_entrada pasó de 56 a 79 MB con la peligrosa del
-- minimapa). Ahora, con los mapas cerrados, se arma solo la zona que se pide (MM.Disponibles -> Mc2.Indexar
-- con zona), y con un mapa abierto, el entero, como antes.
--   1. la lista de una zona armada sola no trae nada que el índice entero no traiga, y le falta poco: los
--      datos ponen cada misión en la zona de su primer PNJ, así que una misión que dan varios PNJ en zonas
--      distintas (la 1505, de los instructores de guerrero) solo sale en la primera. Para el minimapa basta.
--   2. con los mapas cerrados, pedir las disponibles de tu zona no arma el índice entero
-- Falla con HEAD: Mc2.Indexar no sabe de zonas (arma el entero) y Mc2.Listo(zona) no existe.
-- banco: BANCO_FIEL=1
PRUEBA_AREA("1.7.9 carga por zona")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")
local Mc2 = Mu and Mu.MisionesColor
local MM = Mu and Mu.MisionesMapa
local AD = rawget(_G, "AlfaDatos")
local ZONA = 1411 -- Durotar (la del orco del banco)

local function cargar()
  if AD and AD.Cargar then AD.Cargar() end
  return AD and AD.Listo and AD.Listo()
end

local function lista()
  local out = {}
  for _, e in ipairs(Mc2.Lista(ZONA, 10, { ventana = 60, grises = true }) or {}) do out[#out + 1] = e.q end
  table.sort(out)
  return table.concat(out, ",")
end

PASO("1. la zona armada sola dice casi lo mismo que el índice entero, sin nada de más", function()
  if not REVISA(Mc2 and Mc2.Indexar and Mc2.Olvidar, "falta MisionesColor") then return end
  if not REVISA(cargar(), "no cargaron los datos de Alfa") then return end
  N.PonerAjuste("qol.availableQuests", true)
  -- (lo que el mapa pidió al cargarse los datos termina antes de olvidar: si no, su aviso se pierde)
  for _ = 1, 60 do RUN_TIMERS(5) TIEMPO_CORTO(0.1) end
  Mc2.Olvidar()
  local hecha = false
  Mc2.Indexar(function() hecha = true end, true, ZONA)
  for _ = 1, 30 do if hecha then break end RUN_TIMERS(5) TIEMPO_CORTO(0.1) end
  REVISA(hecha, "la zona no terminó de armarse")
  REVISA(not Mc2.Listo(), "armar una zona dejó el índice como si fuera el entero")
  REVISA(Mc2.Listo(ZONA), "la zona armada no se da por lista")
  local sola = lista()
  Mc2.Olvidar()
  hecha = false
  CON(Mu, { MapaAbierto = function() return true end }, function()
    Mc2.Indexar(function() hecha = true end)
    for _ = 1, 200 do if hecha then break end RUN_TIMERS(5) TIEMPO_CORTO(0.1) end
  end)
  REVISA(hecha and Mc2.Listo(), "el índice entero no terminó")
  local entera = lista()
  print("PRUEBA: misiones de la zona, sola / entera: " .. select(2, sola:gsub(",", "")) .. " / " .. select(2, entera:gsub(",", "")))
  REVISA(sola ~= "", "la zona salió vacía")
  local a, b, nb, falta, sobra = {}, {}, 0, 0, 0
  for q in sola:gmatch("%d+") do a[q] = true end
  for q in entera:gmatch("%d+") do b[q] = true nb = nb + 1 end
  for q in pairs(b) do if not a[q] then falta = falta + 1 print("PRUEBA: solo en la entera: " .. q) end end
  for q in pairs(a) do if not b[q] then sobra = sobra + 1 print("PRUEBA: solo en la sola: " .. q) end end
  REVISA(sobra == 0, "la zona sola trae misiones que el índice entero no pone ahí")
  REVISA(falta <= math.max(1, math.floor(nb / 10)), "a la zona sola le faltan " .. falta .. " de " .. nb)
end)

PASO("2. con los mapas cerrados, tu zona no arma el índice entero", function()
  if not REVISA(MM and MM.Disponibles, "falta MisionesMapa.Disponibles") then return end
  Mc2.Olvidar()
  local hecha = false
  CON(Mu, { MapaAbierto = function() return false end }, function()
    MM.Disponibles(ZONA, function() hecha = true end)
    for _ = 1, 30 do if hecha then break end RUN_TIMERS(5) TIEMPO_CORTO(0.1) end
  end)
  REVISA(hecha, "las disponibles de tu zona no llegaron")
  REVISA(Mc2.Listo(ZONA), "tu zona no quedó lista")
  REVISA(not Mc2.Listo(), "con los mapas cerrados se armó el índice entero (13 MB al entrar)")
  Mc2.Olvidar()
  N.PonerAjuste("qol.availableQuests", nil)
end)

PASO("el ratón sigue siendo del jugador", function() RATON_LIMPIO("al final") end)

PRUEBA_FIN()
