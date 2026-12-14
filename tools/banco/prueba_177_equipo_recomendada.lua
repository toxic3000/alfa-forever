-- Prueba de la 1.7.7: la mazmorra recomendada pesa lo que cae para ti (mejora 35).
--
-- «Para tu nivel ahora» elegía entre las mazmorras de tu nivel por nivel, distancia y misiones; el equipo no contaba
-- (ParaMi.lua sí lo sabía, pero no se hablaban). Ahora lo que cae para ti, ya contado con la firma de tu equipo, suma con el
-- mismo peso que las misiones (min(mejoras, 6) × 6), y Hoy lo dice. Pintar Hoy nunca carga el paquete del botín ni cuenta
-- nada: lo que falte se cuenta después, fuera de combate y en pedazos.
PRUEBA_AREA("1.7.7 la recomendada pesa tu equipo")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local MM = NS_OF("Alfa_Mazmorras")
local V, D, Pm = MM.V, MM.D, MM.ParaMi
local AD = AlfaDatos
AD.Cargar()

-- El banco no conoce el botín de las mazmorras (GetItemInfo da nil, como el juego antes de pedirlo): aquí el juego
-- «ya lo dio» (una cosa que no se equipa), para que la cuenta se pueda guardar.
local giBanco = C_Item.GetItemInfo
local function botinConocido(si)
  C_Item.GetItemInfo = si and function(x, ...)
    local r = { giBanco(x, ...) }
    if r[1] ~= nil then return unpack(r) end
    return "Cosa", "item:1", 1, 1, 1, "Tipo", "x", 1, "", 134400
  end or giBanco
  N.Equipo.Invalidar()
end

local function recomendada()
  V.memoRecomendada = nil
  return V.Recomendada()
end

PASO("con mejoras guardadas en otra del mismo nivel, gana esa", function()
  local d1, modo = recomendada()
  REVISA(d1 and modo == "nivel", "no hay una recomendada para tu nivel (" .. tostring(modo) .. ")")
  if not d1 then return end
  REVISA(type(Pm.Anotar) == "function" and type(Pm.CuentaGuardada) == "function", "ParaMi no guarda la cuenta de mejoras")
  if type(Pm.Anotar) ~= "function" then return end
  local nivel = D.Nivel()
  local otras = {}
  for _, d in ipairs(D.Lista()) do
    local lo, hi = d.minLevel or 1, d.maxLevel or d.minLevel or 60
    if d.kind == "dungeon" and d.key ~= d1.key and lo <= nivel and hi >= nivel then otras[#otras + 1] = d end
  end
  REVISA(#otras > 0, "no hay otra mazmorra de tu nivel para comparar")
  print("PRUEBA: recomendada " .. tostring(d1.key) .. "; otras de tu nivel: " .. #otras)
  Pm.Anotar(d1.key, 0)
  for _, d in ipairs(otras) do Pm.Anotar(d.key, 6) end
  local d2, modo2, mejoras = recomendada()
  REVISA(d2 and d2.key ~= d1.key, "con 6 mejoras para ti en otra de tu nivel, sigue ganando la que no te da nada (" .. tostring(d2 and d2.key) .. ")")
  REVISA(mejoras == 6, "la recomendada no dice cuántas mejoras hay para ti (" .. tostring(mejoras) .. ")")
  local t = AlfaMazmorras.Tarjeta and AlfaMazmorras.Tarjeta()
  REVISA(t and t.texto and t.texto:find("6", 1, true), "la tarjeta de Hoy no dice las mejoras para ti (" .. tostring(t and t.texto) .. ")")
end)

PASO("si cambia tu equipo, la cuenta vieja ya no vale", function()
  if type(Pm.CuentaGuardada) ~= "function" then return end
  local d = recomendada()
  local antes = d and Pm.CuentaGuardada(d.key)
  REVISA(antes ~= nil, "no hay cuenta guardada de la recomendada")
  local gil = GetInventoryItemID
  GetInventoryItemID = function(u, r) if r == 5 then return 12345 end return gil(u, r) end
  REVISA(d and Pm.CuentaGuardada(d.key) == nil, "con otro equipo usa la cuenta de antes")
  GetInventoryItemID = gil
end)

PASO("pintar la recomendada no carga el botín; lo que falta se cuenta después", function()
  if type(Pm.CuentaGuardada) ~= "function" then return end
  N.DatosPersonaje(MM.D.ID).paraMiCuenta = {}
  local listoAntes = AD.BotinListo and AD.BotinListo()
  local d = recomendada()
  REVISA((AD.BotinListo and AD.BotinListo()) == listoAntes, "pintar la recomendada cargó el paquete del botín")
  REVISA(d and Pm.CuentaGuardada(d.key) == nil, "contó el botín en el mismo cuadro que se pinta Hoy")
  botinConocido(true)
  RUN_TIMERS(3)
  for _ = 1, 20 do TIEMPO_CORTO(0.05) end
  REVISA(d and Pm.CuentaGuardada(d.key) ~= nil, "después de un rato fuera de combate, la cuenta no se hizo")
  botinConocido(false)
end)

PASO("si el juego aún no conoce el botín, la cuenta no se guarda (se vuelve a contar)", function()
  if type(Pm.CuentaGuardada) ~= "function" then return end
  local d = recomendada()
  if not d then return REVISA(false, "sin recomendada") end
  N.DatosPersonaje(MM.D.ID).paraMiCuenta = {}
  botinConocido(false)
  Pm.Resumen(d.key)
  REVISA(Pm.CuentaGuardada(d.key) == nil, "guardó una cuenta con objetos que el juego aún no daba (0 mejoras para siempre)")
  botinConocido(true)
  Pm.Resumen(d.key)
  REVISA(Pm.CuentaGuardada(d.key) ~= nil, "con el botín ya conocido no guardó la cuenta")
  botinConocido(false)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
