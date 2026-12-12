-- banco: BANCO_FIEL=1
-- Análisis (1.7.1, L2): cuántos temporizadores pide Alfa al entrar y por segundo, caminando (cada uno lee un renglón de la pila).
PRUEBA_AREA("1.7.1 temporizadores")
JUGADOR_TOXIC()
Enum.AddOnProfilerMetric = { SessionAverageTime = 0, LastTime = 3, PeakTime = 4, CountTimeOver5Ms = 6, CountTimeOver10Ms = 7, CountTimeOver50Ms = 8 }
C_AddOnProfiler = { IsEnabled = function() return true end, GetOverallMetric = function() return 1 end, GetAddOnMetric = function() return 0 end }
local n, quien = 0, {}
debugstack = function(d)
  n = n + 1
  local i = debug.getinfo(d + 1, "Sl")
  local k = i and (i.short_src:match("([%w_]+[/\\][%w_]+%.lua)") or i.short_src) .. ":" .. i.currentline or "?"
  quien[k] = (quien[k] or 0) + 1
  return "[Interface/AddOns/Alfa_X/" .. k .. "]"
end
local cam = CAMINANTE({ c = 0, wx = -3827.93, wy = -831.90, fps = 30, vel = VEL_MONTADO })
ENTRAR_FIEL({ asentado = true })
print("TEMPORIZADORES al entrar (35 s):", n)
n, quien = 0, {}
CUADROS_JUEGO(120, 30)
print("TEMPORIZADORES por segundo:", n / 120)
local l = {}
for k, v in pairs(quien) do l[#l + 1] = { k, v } end
table.sort(l, function(a, b) return a[2] > b[2] end)
for i = 1, math.min(8, #l) do print("   ", l[i][2], l[i][1]) end
PRUEBA_FIN()
