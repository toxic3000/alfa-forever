-- banco: BANCO_FIEL=1
-- Pruebas de la 1.7.2 (8): el mapa no llena de relojes la entrada.
--   1. Al entrar, los índices del mapa piden 20 temporizadores o menos entre todos (eran ~184: uno por cada pedazo), y
--      ningún otro lugar de Alfa pide más de 20.
--   2. Los índices del mapa quedan armados igual.
--   3. N.PorPedazos: uno por cuadro hasta acabar, sin duplicarse, espera si se lo dicen, y un error no lo repite sin fin.
PRUEBA_AREA("1.7.2 relojes")
JUGADOR_TOXIC()
local n, quien = 0, {}
Enum.AddOnProfilerMetric = { SessionAverageTime = 0, LastTime = 3, PeakTime = 4, CountTimeOver5Ms = 6, CountTimeOver10Ms = 7, CountTimeOver50Ms = 8 }
C_AddOnProfiler = { IsEnabled = function() return true end, GetOverallMetric = function() return 1 end, GetAddOnMetric = function() return 0 end }
debugstack = function(d, cuantas) -- (con alguien midiendo, cada temporizador lee la pila: así se cuentan)
  -- (como el juego: `cuantas` renglones desde `d`; se cuenta el primero que no es «(tail call)», el que Alfa nombra)
  n = n + 1
  local lineas, k = {}, nil
  for nivel = (tonumber(d) or 1) + 1, (tonumber(d) or 1) + math.max(1, tonumber(cuantas) or 1) do
    local i = debug.getinfo(nivel, "Sl")
    local l = i and (i.short_src:match("([%w_]+[/\\][%w_]+%.lua)") or i.short_src) .. ":" .. i.currentline or "?"
    lineas[#lineas + 1] = l
    if not k and not l:find("tail call", 1, true) then k = l end
  end
  k = k or lineas[1]
  quien[k] = (quien[k] or 0) + 1
  return table.concat(lineas, "\n")
end
ENTRAR_FIEL({ asentado = true })
CUADROS_JUEGO(8, 30)
local N = AlfaNucleo
local fmt = string.format

PASO("pocos relojes al entrar", function()
  local l, delMapa = {}, 0
  for k, v in pairs(quien) do
    l[#l + 1] = { k, v }
    for _, x in ipairs({ "Peligros", "Servicios", "MisionesColor", "Niveles", "Exploracion", "Entradas", "CercaMisiones" }) do
      if k:find(x .. ".lua", 1, true) then delMapa = delMapa + v end
    end
  end
  table.sort(l, function(a, b) return a[2] > b[2] end)
  print(fmt("RELOJES: %d al entrar, %d del mapa; el que más, %s (%d)", n, delMapa, l[1] and l[1][1] or "-", l[1] and l[1][2] or 0))
  REVISA(n > 0, "la prueba no está contando nada")
  REVISA(delMapa <= 20, fmt("los índices del mapa pidieron %d temporizadores", delMapa))
  REVISA(l[1] and l[1][2] <= 20, fmt("%s pidió %d temporizadores", l[1] and l[1][1] or "-", l[1] and l[1][2] or 0))
  -- (1.8.3: de 230 a 240: eran 230 y con lo nuevo de los frentes son 233, tres temporizadores más; sigue lejos de los 400 de antes de la 1.7.2)
  REVISA(n <= 240, fmt("al entrar se pidieron %d temporizadores en total", n))
end)

PASO("los índices del mapa quedan armados", function()
  local Mu = NS_OF("Alfa_Mundo")
  for _, x in ipairs({ "Peligros", "Servicios", "MisionesColor" }) do
    local m = Mu[x]
    if m and m.Indexar and m.Listo then
      local listo = m.Listo()
      if not listo then
        m.Indexar(function() listo = true end, true)
        CUADROS_JUEGO(20, 60)
      end
      REVISA(listo and m.Listo(), x .. ": su índice nunca quedó armado")
      -- otra vez, desde cero y pedido dos veces
      m.Olvidar()
      local veces = 0
      m.Indexar(function() veces = veces + 1 end, true)
      m.Indexar(nil, true)
      CUADROS_JUEGO(20, 60)
      REVISA(m.Listo() and veces == 1, x .. ": al rehacerlo avisó " .. veces .. " veces")
    end
  end
end)

PASO("por pedazos: uno por cuadro, sin duplicarse", function()
  REVISA(type(N.PorPedazos) == "function", "falta N.PorPedazos")
  local v = 0
  local function uno() v = v + 1 return v < 5 end
  N.PorPedazos(uno) N.PorPedazos(uno)
  CUADROS_JUEGO(2 / 60, 60)
  REVISA(v <= 3, "pedido dos veces, corre dos veces por cuadro: " .. v)
  CUADROS_JUEGO(0.5, 60)
  REVISA(v == 5, "corrió " .. v .. " veces, y eran 5")
  N.PorPedazos(uno) CUADROS_JUEGO(0.2, 60)
  REVISA(v == 6, "pedido otra vez, no volvió a correr: " .. v)
  -- espera lo que le dicen
  local t = {}
  N.PorPedazos(function() t[#t + 1] = GetTime() return #t == 1 and 1 or nil end)
  CUADROS_JUEGO(2, 60)
  REVISA(#t == 2 and t[2] - t[1] >= 0.95, "no esperó el segundo que pidió")
  -- pedido por él mismo, sigue
  local m = 0
  local function mismo() m = m + 1 if m == 1 then N.PorPedazos(mismo) end end
  N.PorPedazos(mismo) CUADROS_JUEGO(0.3, 60)
  REVISA(m == 2, "pedido desde adentro, corrió " .. m .. " veces")
  -- un error no lo deja dando vueltas
  local e = 0
  local errores = #ERRORS
  N.PorPedazos(function() e = e + 1 error("de la prueba") end)
  CUADROS_JUEGO(0.5, 60)
  REVISA(e == 1, "con un error corrió " .. e .. " veces")
  for i = #ERRORS, errores + 1, -1 do table.remove(ERRORS, i) end
end)
PRUEBA_FIN()
