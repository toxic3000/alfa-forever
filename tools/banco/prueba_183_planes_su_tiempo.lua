-- Prueba de la 1.8.3 (frente compañía, mejora 46): Planes con su tiempo real.
--
-- Planes se abrió 42 veces (la segunda página que más usa) y sus tiempos eran de un jugador cualquiera: el oro, con lo
-- ganado desde que entraste, y la experiencia, con los últimos 15 min (sin esos, no decía nada). Con «Su hora»
-- (N.SuHora, la única cuenta por actividad) cada plan dice cuánto le toma a TI, de los últimos días:
--   A  N.SuHora.RitmoTotal() junta todo lo que mediste (misiones, caza, mazmorra, oficio, viaje)
--   B  la meta de nivel dice «≈ 13 min para el 31» con tu experiencia por hora, aunque el ritmo de los últimos 15 min no exista
--   C  la meta de oro dice cuánto tardas con tu oro por hora
--   D  sin medir (menos de 10 min de juego) vuelve a lo de antes: sin promesa
-- Falla con el código de antes: sin ritmo de la sesión, ninguna de las dos metas decía tiempo.
PRUEBA_AREA("1.8.3 planes con su tiempo")
JUGADOR({ clase = "WARRIOR", nivel = 30 })
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Sh = N.SuHora
local R = NS_OF("Alfa_Rutas")
local Pl = R.Planes
local fmt = string.format

local function hoy() return tostring(date("%Y%m%d")) end
local function dia(atras) local h = hoy() return fmt("%04d%02d%02d", tonumber(h:sub(1, 4)), tonumber(h:sub(5, 6)), tonumber(h:sub(7, 8)) - atras) end
local function sembrar(dias)
  local d = N.DatosPersonaje("suhora")
  d.v = 1 d.dias = dias d.zonas = {}
end

PASO("A: tu ritmo de todo junto", function()
  REVISA(type(Sh.RitmoTotal) == "function", "falta N.SuHora.RitmoTotal")
  -- 2 h de misiones (36 000 XP, 20 de plata) y 1 h de viaje (nada): 12 000 XP y 6 666 de plata por hora
  sembrar({ [dia(1)] = { misiones = { s = 7200, x = 36000, c = 200000 }, viaje = { s = 3600, x = 0, c = 0 } } })
  local t = Sh.RitmoTotal and Sh.RitmoTotal()
  REVISA(t and t.medido, "no midió el ritmo total")
  REVISA(t and math.abs(t.xpHora - 12000) < 1, "la experiencia por hora no es 12 000: " .. tostring(t and t.xpHora))
  REVISA(t and math.abs(t.oroHora - 66666.7) < 1, "el oro por hora no es 66 667: " .. tostring(t and t.oroHora))
end)

PASO("B: la meta de nivel dice cuánto te toma a tu ritmo", function()
  CON(_G, { UnitXP = function() return 1000 end, UnitXPMax = function() return 5000 end, UnitLevel = function() return 30 end }, function()
    local seg = Pl.TiempoNivel()
    print(fmt("MEDIDA TIEMPO DE NIVEL A SU RITMO: %s", tostring(seg and N.Duracion(seg, true))))
    REVISA(seg and math.abs(seg - 1200) < 1, "4000 de 5000 a 12 000 por hora son 20 min (1200 s), dijo " .. tostring(seg))
    local hecha, _, _, txt, falta = Pl.Estado({ tipo = "nivel", nivel = 40 })
    REVISA(falta and falta:find("20 min", 1, true), "la meta no dice los 20 min: " .. tostring(falta))
    REVISA(txt and txt:find("a tu ritmo", 1, true) == nil and falta:find("31", 1, true), "la meta no dice para qué nivel: " .. tostring(falta))
  end)
end)

PASO("C: la meta de oro dice cuánto te toma", function()
  CON(_G, { GetMoney = function() return 100000 end }, function()
    local seg = Pl.TiempoOro(100000)
    print(fmt("MEDIDA TIEMPO DE ORO A SU RITMO: %s", tostring(seg and N.Duracion(seg, true))))
    REVISA(seg and math.abs(seg - 5400) < 1, "10 de oro a 6,67 de oro por hora son 90 min (5400 s), dijo " .. tostring(seg))
  end)
end)

PASO("D: sin medir, sin promesa", function()
  sembrar({ [dia(1)] = { misiones = { s = 300, x = 900, c = 1000 } } })
  CON(_G, { UnitXP = function() return 1000 end, UnitXPMax = function() return 5000 end }, function()
    REVISA(Pl.TiempoNivel() == nil, "con 5 min de juego prometió un tiempo de nivel")
    REVISA(Pl.TiempoOro(100000) == nil, "con 5 min de juego prometió un tiempo de oro")
  end)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
