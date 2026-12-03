-- Análisis 1.5.7 (contenido y pendientes): ECO-B11, «tres cuentas de XP/h».
-- Una tarde normal: 20 min cazando (300 XP por minuto) y 10 min de vuelo en
-- grifo (0 XP). ¿Qué número de XP por hora dice cada lugar de Alfa?
--   * la barra de información (Comodidades/Info.lua, I.XPHora: promedio de la sesión)
--   * /alfa xp y «≈ N a tu ritmo» de Rutas (Comodidades/Experiencia.lua: los últimos 15 min)
--   * Hoy (Inicio/Sesion.lua: los últimos 15 min de juego activo; el vuelo no cuenta)
-- También: «Empezar la sesión de cero» (Comodidades > Pantalla > Experiencia) ¿a cuál reinicia?
-- Solo mide: no falla.
--   ALFA_DIST=dist157-contenido python -I tools/escena.py analisis157_contenido_xph.lua
PRUEBA_AREA("análisis 1.5.7 tres cuentas de XP por hora")
local XP, enVuelo = 1000, false
UnitXP = function() return XP end
UnitXPMax = function() return 200000 end
GetXPExhaustion = function() return 0 end
UnitOnTaxi = function() return enVuelo end
-- Hoy cuenta con el reloj de pared (time()): que siga al reloj del banco.
local T0 = os.time()
time = function() return T0 + math.floor(NOW or 0) end
GetServerTime = time
PRUEBA_ENTRAR()
local Co = NS_OF("Alfa_Comodidades")
local In = NS_OF("Alfa_Inicio")
local function medir(cuando)
  local info = Co.Info and Co.Info.XPHora and Co.Info.XPHora()
  local d = Co.Experiencia and Co.Experiencia.Datos and Co.Experiencia.Datos()
  local e = In.Sesion and In.Sesion.Estado and In.Sesion.Estado()
  local f = function(v) return v and tostring(math.floor(v + 0.5)) or "—" end
  print(("%-34s barra %7s · /alfa xp %7s · Hoy %7s"):format(cuando, f(info), f(d and d.rate), f(e and e.ritmo)))
  return info, d and d.rate, e and e.ritmo
end
-- 30 s por vuelta (el latido de la sesión de Hoy es de 30 s).
local function jugar(min, xpPorMin, vuelo)
  enVuelo = vuelo
  for _ = 1, min * 2 do
    NOW = NOW + 30
    if xpPorMin > 0 then
      XP = XP + xpPorMin / 2
      FIRE_EVENT("PLAYER_XP_UPDATE", "player")
    end
    RUN_TIMERS(1)
  end
end

PASO("20 min cazando, 10 de vuelo", function()
  TIEMPO(2)
  jugar(20, 300, false)
  medir("tras 20 min cazando (18 000/h)")
  jugar(10, 0, true)
  local a, b, c = medir("tras 10 min más en grifo")
  enVuelo = false
  local vals = {}
  for _, v in ipairs({ a, b, c }) do if v then vals[#vals + 1] = math.floor(v + 0.5) end end
  table.sort(vals)
  print(("números distintos a la vez: %d (de %s a %s XP/h)"):format(#vals, tostring(vals[1]), tostring(vals[#vals])))
end)

PASO("«Empezar la sesión de cero»", function()
  if Co.Experiencia and Co.Experiencia.Reiniciar then Co.Experiencia.Reiniciar() end
  jugar(3, 300, false)
  medir("3 min después de reiniciar")
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(2) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
