-- Análisis (1.7.2, punto 30): de dónde salen los cuadros largos mientras se aprenden los nombres.
-- Con ALFA_CASO=todos, en vez de 5 minutos, hasta conocerlos todos (para medir la versión de antes, con falla_antes.py --ver).
local src = io.open("tools/banco/prueba_172_enciclopedia_nombres.lua", "rb"):read("*a")
local corte = src:find("-- Otra vez desde cero", 1, true)
src = src:sub(1, corte - 1):gsub('PASO%("mientras buscas', [[
do
  local E = NS_OF("Alfa_Enciclopedia")
  local pila = {}
  LARGOS = {}
  local function medir(t, k, nombre)
    local f = t[k]
    if type(f) ~= "function" then return end
    t[k] = function(...)
      local a = PERFIL_RELOJ()
      local r = { f(...) }
      local ms = (PERFIL_RELOJ() - a) * 1000
      local l = LARGOS[nombre] or { 0, 0, 0 }
      l[1], l[2], l[3] = l[1] + 1, l[2] + ms, math.max(l[3], ms)
      LARGOS[nombre] = l
      return unpack(r)
    end
  end
  medir(E, "alNombres", "alNombres") medir(E, "alNombresOrden", "alNombresOrden") medir(E, "alHallado", "alHallado") medir(E, "Sigue", "Sigue")
  medir(E, "AlNombreLlego", "AlNombreLlego")
  for k in pairs(E.Cat) do medir(E.Cat, k, "Cat." .. k) end
  medir(E.V, "Filtrar", "V.Filtrar")
end
PASO("mientras buscas]])
-- cada cuadro de más de 12 ms: en qué funciones de Alfa se fue (muestreo cada 1000 instrucciones)
src = src:gsub('local a = PERFIL_RELOJ%(%)\n    TIEMPO_CORTO', [[local mu = {}
    debug.sethook(function() local i = debug.getinfo(2, "Sl") local j = debug.getinfo(3, "Sl") local k = i.short_src:match("[^/\\]+$") .. ":" .. i.currentline .. " < " .. (j and (j.short_src:match("[^/\\]+$") .. ":" .. j.currentline) or "") mu[k] = (mu[k] or 0) + 1 end, "", 1000)
    local a = PERFIL_RELOJ()
    TIEMPO_CORTO]])
src = src:gsub('peorCuadro, cuadros, cuadrosMs = math.max', [[debug.sethook()
    if ms > 12 then local l = {} for k, n in pairs(mu) do l[#l + 1] = { k, n } end table.sort(l, function(x, y) return x[2] > y[2] end)
      local t = {} for i = 1, math.min(5, #l) do t[i] = l[i][1] .. " x" .. l[i][2] end print(string.format("%%6.1f  %%5.1f ms  %%s", NOW, ms, table.concat(t, " | "))) end
    peorCuadro, cuadros, cuadrosMs = math.max]])
src = src .. [[
for k, l in pairs(LARGOS) do if l[3] > 3 then print(string.format("%-24s %5d veces %8.1f ms en total %6.1f ms la peor", k, l[1], l[2], l[3])) end end
PRUEBA_FIN()
]]
if ALFA_CASO == "todos" or os.getenv("ALFA_CASO") == "todos" then src = src:gsub("jugar%(300 %- 12", "jugar(2400") end
assert(loadstring(src, "nombres"))()
