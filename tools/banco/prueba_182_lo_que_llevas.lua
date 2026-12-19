-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.2 (mejora 15): lo que llevas para no morir.
--
-- Toxic (guerrero 38, solo) cayó 20 veces el 11/12 y 24 el 13/12. La cuenta de Inicio (Comida.lua) sabía de comida y
-- agua, pero no de pociones ni vendas. Ahora es una sola cuenta, «lo que llevas», con tres renglones (comida, agua y con
-- qué curarte); con menos de 2 pociones o vendas, «Listo para salir» lo dice con dónde comprar, y se cuenta cuántas
-- veces sales a otra zona o a una mazmorra sin ellas (el KPI). En la entrada de una mazmorra no se repite: ahí ya va
-- «Conviene llevar: Pociones de salud» (Mazmorras/Consumibles.lua).
-- Con el código de antes la cuenta no trae el tercer renglón: falla.
PRUEBA_AREA("1.8.2 lo que llevas")
-- Toxic: guerrero 38 de la Alianza, en el Puerto de Menethil.
JUGADOR({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = 38,
  vuelos = { 2, 4, 5, 6, 7, 8, 12, 14, 16, 19, 26, 27, 28, 32, 37, 80 },
  piedra = { c = 0, wx = -3809, wy = -829, nombre = "Mesón Aguahonda" } })
FIEL_POSICION(0, -3795, -836)
ENTRAR_FIEL({ asentado = true })
FIEL_POSICION(0, -3795, -836)
local N = AlfaNucleo
local K = N.Kit
local I = NS_OF("Alfa_Inicio")
local Co, Li = I.Comida, I.Listo

local function bolsa(t)
  BANCO_BOLSAS[0] = {}
  BANCO_TAM[0] = 16
  for s, x in ipairs(t) do
    BANCO_BOLSAS[0][s] = { itemID = x[1], stackCount = x[2], quality = 1, isLocked = false, isBound = false, iconFileID = 134400,
      hyperlink = "|cffffffff|Hitem:" .. x[1] .. "::::::::|h[Objeto " .. x[1] .. "]|h|r" }
  end
  FIRE_EVENT("BAG_UPDATE", 0) FIRE_EVENT("BAG_UPDATE_DELAYED")
end
local avisos = {}
local kAviso = K.Aviso
K.Aviso = function(o) if type(o) == "table" then avisos[#avisos + 1] = o end return kAviso(o) end
local function falta(clave)
  for _, f in ipairs(Li.Faltas()) do if f.clave == clave then return f end end
  return nil
end

PASO("una sola cuenta con tres renglones: comida, agua y con qué curarte", function()
  bolsa({ { 4599, 10 }, { 1710, 1 }, { 6450, 3 } })  -- filete, una poción de curación superior y 3 vendas de seda
  local comida, agua, curar = Co.Contar()
  REVISA(comida == 10 and agua == 0, "la comida y el agua cambiaron: " .. tostring(comida) .. " " .. tostring(agua))
  REVISA(curar == 4, "la cuenta no sabe de pociones ni vendas (curar = " .. tostring(curar) .. ", debía ser 4)")
  Co.Revisar(true)
  REVISA(Co.Estado().curar == 4, "el estado de Inicio no trae con qué curarte: " .. tostring(Co.Estado().curar))
  REVISA(falta("curar") == nil, "con 4 para curarte igual dice que te falta")
end)

PASO("con menos de 2: «Listo para salir» lo dice con dónde comprar", function()
  bolsa({ { 4599, 10 }, { 1710, 1 } })
  local f = falta("curar")
  if not REVISA(f, "con 1 sola poción «Listo para salir» no dice nada") then return end
  print("   " .. f.texto)
  REVISA(f.texto:find("1", 1, true), "no dice cuántas llevas: " .. f.texto)
  REVISA(f.texto:find("lo vende", 1, true), "no dice dónde comprarlas: " .. f.texto) -- («lo vende X en Y» o «lo venden en Y»)
  REVISA(#f.texto <= 200, "el renglón pasa de 200 letras")
  -- y la del comida no se repite (lo de la comida es otro renglón)
  REVISA(falta("comida") == nil, "con 10 de comida dice que te falta comida")
  avisos = {}
  Li.Revisar("boton")
  local a = avisos[#avisos]
  REVISA(a and a.texto and a.texto:find("Para curarte", 1, true), "el aviso de «Listo» no trae el renglón: " .. tostring(a and a.texto))
  REVISA(a and a.accion and a.accion.texto == "Llévame por pociones", "el aviso no lleva a comprar pociones: " .. tostring(a and a.accion and a.accion.texto))
  if a and a.accion and a.accion.alClic then
    if N.Viaje.Soltar then N.Viaje.Soltar() end
    a.accion.alClic()
    RUN_TIMERS(2)
    local t = N.Viaje.DestinoActual()
    REVISA(t ~= nil, "«Llévame por pociones» no puso la flecha")
    print("   la flecha va a " .. tostring(t and t.etiqueta or t and t.nombre) .. " (" .. tostring(t and BANCO_ZONAS[t.map]) .. ")")
  end
end)

PASO("sin nada: también lo dice; antes del nivel 10, no", function()
  bolsa({ { 4599, 10 } })
  local f = falta("curar")
  REVISA(f and f.texto:find("llevas 0", 1, true), "sin pociones no lo dice: " .. tostring(f and f.texto))
  local ul = UnitLevel
  UnitLevel = function(u, ...) if u == nil or u == "player" then return 8 end return ul(u, ...) end
  REVISA(falta("curar") == nil, "a nivel 8 ya pide pociones")
  UnitLevel = ul
end)

PASO("el KPI: salir a otra zona sin con qué curarte se cuenta", function()
  bolsa({ { 4599, 10 } })
  local d = N.DatosPersonaje("inicio")
  d.salidas = nil
  local gb = C_Map.GetBestMapForUnit
  local zona = 1437
  C_Map.GetBestMapForUnit = function(u) if u == "player" then return zona end return gb(u) end
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  zona = 1417
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA") -- (la misma zona: no es salir)
  bolsa({ { 4599, 10 }, { 1710, 3 } })
  zona = 1424
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  C_Map.GetBestMapForUnit = gb
  local s = d.salidas
  REVISA(s and s.n == 2 and s.sin == 1, "las salidas no se contaron: " .. tostring(s and s.n) .. " salidas, " .. tostring(s and s.sin) .. " sin pociones")
end)

PASO("en la entrada de una mazmorra no se repite con lo que conviene llevar", function()
  bolsa({ { 4599, 10 } })
  local Ct = NS_OF("Alfa_Mazmorras").Cotejo
  if not REVISA(Ct and Ct.Lista, "no encontré la lista de la entrada (Cotejo)") then return end
  local l = Ct.Lista("deadmines")
  local curar, conviene = 0, nil
  for _, x in ipairs(l or {}) do
    if x.clave == "falta:curar" then curar = curar + 1 end
    if x.clave == "consumibles" then conviene = x.texto end
  end
  print("   " .. tostring(conviene))
  REVISA(curar == 0, "la entrada de la mazmorra dice dos veces lo de las pociones")
  REVISA(conviene and conviene:find("Pociones de salud", 1, true), "la entrada ya no dice que conviene llevar pociones: " .. tostring(conviene))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
