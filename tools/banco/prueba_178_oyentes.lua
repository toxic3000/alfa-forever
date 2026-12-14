-- Prueba de la 1.7.8: N.Error, y los oyentes del núcleo sin ventana roja repetida.
--
-- En el núcleo y el motor había 27 `geterrorhandler()(err)` a mano: cada falla sacaba la ventana
-- roja del juego, sin freno (en una mazmorra, una por criatura). Ahora pasan por N.Error
-- (AlfaBase.Error): se anota cada vez en /alfa errores y la ventana sale una vez cada 30 s.
-- Aquí: un oyente de AlfaDatos.AlNombre que truena 10 veces da 1 ventana y 10 en la cuenta.
-- Y los oyentes de K.Llamar (todo el Kit) igual.
PRUEBA_AREA("1.7.8 oyentes")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local AD = rawget(_G, "AlfaDatos")

local function ventanasDe(texto, desde)
  local n = 0
  for i = desde + 1, #ERRORS do if tostring(ERRORS[i]):find(texto, 1, true) then n = n + 1 end end
  return n
end
local function quitar(texto, desde)
  for i = #ERRORS, desde + 1, -1 do if tostring(ERRORS[i]):find(texto, 1, true) then table.remove(ERRORS, i) end end
end
local function cuentaAnotada(texto)
  for _, e in ipairs(N.Errores and N.Errores() or {}) do
    if type(e) == "table" and tostring(e.msg):find(texto, 1, true) then return tonumber(e.n) or 1 end
  end
  return 0
end

PASO("N.Error existe (AlfaBase.Error publicado)", function()
  REVISA(type(N.Error) == "function", "no existe N.Error")
end)

PASO("un oyente de nombres que truena 10 veces: 1 ventana, 10 anotadas", function()
  if not REVISA(type(AD) == "table" and type(AD.AlNombre) == "function", "no existe AlfaDatos.AlNombre") then return end
  AD.AlNombre(function(tipo, id) if id and id >= 930000 and id < 930100 then error("Interface/AddOns/Alfa_Nucleo/Prueba.lua:1: oyente de prueba roto", 0) end end)
  local T = rawget(_G, "C_TooltipInfo")
  C_TooltipInfo = { GetHyperlink = function(enlace)
    local id = tostring(enlace):match("%-(93%d%d%d%d)%-")
    if id then return { lines = { { leftText = "Criatura " .. id } } } end
    return nil
  end }
  local antes = #ERRORS
  for i = 1, 10 do AD.PedirNombre("pnj", 930000 + i) end
  RUN_TIMERS(4)
  C_TooltipInfo = T
  local v, a = ventanasDe("oyente de prueba roto", antes), cuentaAnotada("oyente de prueba roto")
  print(("PRUEBA: oyente de nombres, %d ventanas y %d anotadas"):format(v, a))
  REVISA(v == 1, "un oyente roto sacó " .. v .. " ventanas rojas (debía ser 1)")
  REVISA(a >= 10, "en /alfa errores se contó " .. a .. " veces (debían ser 10)")
  quitar("oyente de prueba roto", antes)
end)

PASO("K.Llamar con una función rota: 1 ventana en 30 s", function()
  local antes = #ERRORS
  for _ = 1, 6 do K.Llamar(function() error("Interface/AddOns/Alfa_Nucleo/Prueba.lua:2: pieza de prueba rota", 0) end) RUN_TIMERS(1) end
  local v = ventanasDe("pieza de prueba rota", antes)
  REVISA(v == 1, "K.Llamar sacó " .. v .. " ventanas rojas por la misma falla (debía ser 1)")
  quitar("pieza de prueba rota", antes)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
