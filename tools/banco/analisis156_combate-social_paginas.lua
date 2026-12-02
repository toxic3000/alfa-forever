-- Análisis 1.5.6 (combate-social): lo que cuesta abrir las páginas de mi área (la 2.ª vez, que es
-- la que el jugador repite) y dónde se va el tiempo, con un muestreo por línea (debug.sethook).
-- Solo mide (no falla).
local f = io.open("tools/banco/analisis156_combate-social_comun.lua", "rb") assert(loadstring(f:read("*a"), "@an156_comun.lua"))() f:close()
local S, A = SERIE, AN
PRUEBA_AREA("analisis 1.5.6 paginas")
IsInGuild = function() return true end
PRUEBA_ENTRAR()
local N = AlfaNucleo
local O = N.Ventana
RUN_TIMERS(5)

local function muestrear(fn)
  local cuenta, total = {}, 0
  local function gancho()
    local i = debug.getinfo(2, "Sl")
    if i then
      local k = (i.short_src or "?"):gsub("^.*[/\\](Alfa[%w_]*[/\\])", "%1") .. ":" .. tostring(i.currentline)
      cuenta[k] = (cuenta[k] or 0) + 1
      total = total + 1
    end
  end
  debug.sethook(gancho, "", 1000)
  local c0 = os.clock()
  local ok, e = pcall(fn)
  local ms = (os.clock() - c0) * 1000
  debug.sethook()
  if not ok then print("   (falló: " .. tostring(e) .. ")") end
  -- por archivo
  local porArch = {}
  for k, v in pairs(cuenta) do local a = k:gsub(":%d+$", "") porArch[a] = (porArch[a] or 0) + v end
  local l = {}
  for k, v in pairs(porArch) do l[#l + 1] = { k, v } end
  table.sort(l, function(a, b) return a[2] > b[2] end)
  local l2 = {}
  for k, v in pairs(cuenta) do l2[#l2 + 1] = { k, v } end
  table.sort(l2, function(a, b) return a[2] > b[2] end)
  return ms, total, l, l2
end

for _, pag in ipairs({ "manada", "combate", "builds", "lya", "inicio", "mazmorras", "curacion" }) do
  PASO("página " .. pag, function()
    pcall(O.Abrir, pag) TIEMPO_CORTO(0.3) O.Cerrar() TIEMPO_CORTO(0.3)
    collectgarbage("collect")
    local kb0 = collectgarbage("count")
    local ms, total, porArch, porLinea = muestrear(function() O.Abrir(pag) end)
    local kb = collectgarbage("count") - kb0
    print(("   %-10s 2.ª vez: %.1f ms, %.0f KB  (%d muestras)"):format(pag, ms, kb, total))
    for i = 1, math.min(5, #porArch) do print(("      %5.1f %%  %s"):format(100 * porArch[i][2] / math.max(1, total), porArch[i][1])) end
    for i = 1, math.min(5, #porLinea) do print(("         %5.1f %%  %s"):format(100 * porLinea[i][2] / math.max(1, total), porLinea[i][1])) end
    O.Cerrar() TIEMPO_CORTO(0.3)
  end)
end
PRUEBA_FIN()
