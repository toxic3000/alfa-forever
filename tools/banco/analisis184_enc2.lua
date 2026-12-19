-- banco: BANCO_FIEL=1
-- Análisis (1.8.4): en qué se va el cuadro tras cambiar a «objeto» en la Enciclopedia (muestreo del cuadro largo).
debugprofilestop = function() return PERFIL_RELOJ() * 1000 end
PRUEBA_AREA("1.8.4 enciclopedia 2")
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
CUADROS_JUEGO(5, 60)
local ms = debugprofilestop
local tipo = os.getenv("ALFA_TIPO") or "objeto"
AlfaEnciclopedia.Abrir(os.getenv("ALFA_ANTES") or "pnj")
for _ = 1, 400 do CUADROS_JUEGO(1 / 60, 60) end
local dentro, solo, total = {}, {}, 0
local function gancho()
  total = total + 1
  local visto = {}
  for nivel = 2, 70 do
    local i = debug.getinfo(nivel, "Sl")
    if not i then break end
    if i.what ~= "C" then
      local k = (i.short_src:match("([%w_]+[/\\][%w_]+%.lua)") or i.short_src) .. ":" .. tostring(i.linedefined)
      if nivel == 2 then solo[k] = (solo[k] or 0) + 1 end
      if not visto[k] then visto[k] = true dentro[k] = (dentro[k] or 0) + 1 end
    end
  end
end
local t0 = ms()
debug.sethook(gancho, "", 300)
AlfaEnciclopedia.Abrir(tipo)
debug.sethook()
print(string.format("Abrir %s: %.1f ms (con muestreo, %d muestras)", tipo, ms() - t0, total))
for _, par in ipairs({ { "DENTRO", dentro, 30 }, { "SOLO", solo, 12 } }) do
  local l = {}
  for k, v in pairs(par[2]) do l[#l + 1] = { k, v } end
  table.sort(l, function(x, y) return x[2] > y[2] end)
  for j = 1, math.min(par[3], #l) do print(string.format("  %s %5.1f %%  %s", par[1], l[j][2] * 100 / math.max(1, total), l[j][1])) end
end
PRUEBA_FIN()
