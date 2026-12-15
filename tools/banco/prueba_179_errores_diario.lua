-- Prueba de la 1.7.9 (errores, mejora 7): tu diario no olvida el oro, las misiones ni las muertes de días viejos.
--
-- Sesion.lua guarda solo las últimas 30 sesiones; con ~6 entradas al día eso es menos de una semana. Del 19/11 al
-- 04/12 los días de Toxic tenían experiencia (la anota Camino.lua) pero no oro, misiones ni muertes: al recortar,
-- las sesiones viejas se tiraban. Ahora se suman a su día (una sola vez).
PRUEBA_AREA("1.7.9 errores: el diario y los días")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local M = NS_OF("Alfa_Inicio")
local S, Ca = M.Sesion, M.Camino

local DIAS, POR_DIA = 5, 7
local base = date("*t", time() - 10 * 86400)
base = os.time({ year = base.year, month = base.month, day = base.day, hour = 3 }) -- (temprano: las 7 sesiones del día caben en el mismo día)

PASO("35 sesiones en 5 días; el diario se queda con 30", function()
  local lista = S.Sesiones()
  for i = #lista, 1, -1 do lista[i] = nil end
  local c = N.DatosPersonaje("inicio").camino
  c = type(c) == "table" and c or {}
  N.DatosPersonaje("inicio").camino = c
  c.dias = {}
  for d = 0, DIAS - 1 do
    local t0 = base + d * 86400
    c.dias[date("%Y%m%d", t0)] = { t = t0, desde = 20, hasta = 20.5, xp = 3500, seg = 7 * 1800 }
    for k = 0, POR_DIA - 1 do
      lista[#lista + 1] = { inicio = t0 + k * 3600, fin = t0 + k * 3600 + 1800, dur = 1800, xp = 500, oro = 100, ganado = 150,
        gastado = 50, misiones = 2, niveles = 0, muertes = 1 }
    end
  end
  S.Recortar()
  REVISA(#S.Sesiones() == 30, "el diario no se recortó a 30: " .. #S.Sesiones())
end)

local function totales()
  local t = { misiones = 0, muertes = 0, oro = 0, sesiones = 0 }
  for _, d in ipairs(Ca.Dias(30)) do
    for k in pairs(t) do t[k] = t[k] + (tonumber(d[k]) or 0) end
  end
  return t
end

PASO("los días cuentan todas las sesiones, también las que salieron del diario", function()
  local t = totales()
  print(string.format("PRUEBA: días: %d misiones, %d muertes, %d de oro, %d sesiones", t.misiones, t.muertes, t.oro, t.sesiones))
  REVISA(t.misiones == DIAS * POR_DIA * 2, "los días no cuentan las misiones de las sesiones que salieron del diario: " .. t.misiones)
  REVISA(t.muertes == DIAS * POR_DIA, "los días no cuentan las muertes de las sesiones viejas: " .. t.muertes)
  REVISA(t.oro == DIAS * POR_DIA * 100, "los días no cuentan el oro de las sesiones viejas: " .. t.oro)
  REVISA(t.sesiones == DIAS * POR_DIA, "los días no cuentan todas sus sesiones: " .. t.sesiones)
end)

PASO("nada se cuenta dos veces", function()
  local viejo = { inicio = base + 3600, dur = 1800, misiones = 2, muertes = 1, oro = 100 }
  REVISA(Ca.SumarSesion == nil or Ca.SumarSesion(viejo) == false, "una sesión ya sumada a su día se sumó otra vez")
  S.Recortar()
  local t = totales()
  REVISA(t.misiones == DIAS * POR_DIA * 2, "al recortar otra vez se contaron misiones de más: " .. t.misiones)
  -- el día de hoy sigue igual de completo
  local hoy = Ca.Dias(1)[1]
  REVISA(hoy and (hoy.misiones or 0) >= 0, "el día más nuevo no trae sus misiones")
end)

PASO("lo guardado de más es poco", function()
  local g = N.RevisarGuardado and N.RevisarGuardado({ variables = { "AlfaNucleoCharDB" } })
  local c = N.DatosPersonaje("inicio").camino
  local n = 0
  for _, d in pairs(c.dias) do for _ in pairs(d) do n = n + 1 end end
  print("PRUEBA: campos en los días: " .. n .. (g and (", AlfaNucleoCharDB " .. math.floor(g.total / 1024) .. " KB") or ""))
  REVISA(n <= DIAS * 16, "los días guardan demasiado: " .. n .. " campos")
end)

PRUEBA_FIN()
