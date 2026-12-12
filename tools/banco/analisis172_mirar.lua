-- banco: BANCO_FIEL=1
-- Análisis (1.7.2, 5): el pedazo más largo sin soltar el cuadro de cada tarea de «¿Qué quieres hacer?» (entre ceder y ceder),
-- con el renglón donde empezó y donde acabó. El juego corre ~2 veces más lento que el banco en esto.
debugprofilestop = function() return PERFIL_RELOJ() * 1000 end
PRUEBA_AREA("1.7.2 mirar")
dofile("tools/banco/ruta170.lua")
local T = R170
local N = T.Entrar()
RELOJ_FIEL()
local ms = debugprofilestop
local Ru = T.Ru
local Ta, H = Ru.Tareas, AlfaRuta.Hacer
local function donde()
  local out = {}
  for n = 3, 12 do
    local i = debug.getinfo(n, "Sl")
    if not i then break end
    if i.what ~= "C" then out[#out + 1] = i.short_src:match("([^/\\]+)$") .. ":" .. (i.currentline or 0) end
    if #out >= 4 then break end
  end
  return table.concat(out, " < ")
end
local lanzar = Ta.Lanzar
Ta.Lanzar = function(c, f, fin, av)
  return lanzar(c, function(ceder)
    local t, d = ms(), "inicio"
    local l = {}
    local function corte(ya)
      local x, aqui = ms() - t, donde()
      if x >= 1 then l[#l + 1] = { x, d .. "  ->  " .. aqui } end
      ceder(ya)
      t, d = ms(), aqui
    end
    local r = { f(corte) }
    local x = ms() - t
    if x >= 1 then l[#l + 1] = { x, d .. "  ->  fin" } end
    table.sort(l, function(a, b) return a[1] > b[1] end)
    print("TAREA " .. c .. ": " .. #l .. " pedazos de 1 ms o más sin ceder")
    for i = 1, math.min(8, #l) do print(string.format("   %5.1f ms  %s", l[i][1], l[i][2])) end
    return unpack(r)
  end, fin, av)
end
local LUGARES = { { 1417, 0.506, 0.450 }, { 1453, 0.6, 0.6 }, { 1437, 0.105, 0.59 } }
for _, p in ipairs(LUGARES) do
  T.Poner(T.REGISTRO) T.Ir(p[1], p[2], p[3]) T.Diario()
  CUADROS_JUEGO(3, 60)
  collectgarbage() 
  print("LUGAR " .. p[1])
  for _ = 1, 20 do H.Opciones() CUADROS_JUEGO(0.25, 60) end
end
PRUEBA_FIN()
