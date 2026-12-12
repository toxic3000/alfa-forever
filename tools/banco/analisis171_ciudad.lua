-- banco: BANCO_FIEL=1
-- Análisis (1.7.1, L3): «Llévame a… > Por ciudad» la primera vez: qué tarda. Solo mide.
PRUEBA_AREA("1.7.1 ciudad")
dofile("tools/banco/ruta170.lua")
local T = R170
debugprofilestop = function() return PERFIL_RELOJ() * 1000 end
local N = T.Entrar()
RELOJ_FIEL()
local Ru = T.Ru
local Ta = Ru.Tareas
local ms = debugprofilestop
local dentro = {}
local function anota(k, v) local p = dentro[k] or { 0, 0, 0 } dentro[k] = p p[2], p[3] = p[2] + 1, p[3] + v if v > p[1] then p[1] = v end end
local function espia(t, k, nombre)
  local f = t and t[k]
  if type(f) ~= "function" then return end
  local function fin(a, ...) anota(nombre, ms() - a) return ... end
  t[k] = function(...) return fin(ms(), f(...)) end
end
for _, k in ipairs({ "ConRol", "Pnj", "Each", "ObjetoMundo" }) do espia(Ru.BD, k, "BD." .. k) end
for _, k in ipairs({ "Cada", "Info", "Oficio", "CargarObjetos", "Cargar", "Pnj", "ObjetoMundo", "Instructores", "Lugares", "EnMapa", "AMapa" }) do espia(AlfaDatos, k, "AD." .. k) end
espia(Ru.Oficios, "Nombre", "Of.Nombre")
espia(N.Cliente, "RangoOficio", "Cp.RangoOficio")
espia(Ru, "Plegar", "M.Plegar")
local largos = {}
do
  local ult, desde
  local cede0 = Ta.Ceder
  local lanzar = Ta.Lanzar
  Ta.Lanzar = function(clave, fn, fin, av)
    return lanzar(clave, function()
      ult, desde = ms(), "(empieza)"
      local function cede()
        local a = ms()
        local d = debug.traceback("", 2):match("(Ciudades%.lua:%d+)") or "?"
        if a - ult > 2 then largos[#largos + 1] = string.format("%6.1f ms  %s -> %s", a - ult, desde, d) end
        cede0()
        ult, desde = ms(), d
      end
      local r = fn(cede)
      if ms() - ult > 2 then largos[#largos + 1] = string.format("%6.1f ms  %s -> (acaba)", ms() - ult, desde) end
      return r
    end, fin, av)
  end
end
for _, mapa in ipairs({ 1453, 1455 }) do
  Ru.Ciudades.Servicios(mapa, function(l) print("CIUDAD " .. mapa .. ": " .. #(l or {})) for _, s in ipairs(l or {}) do print("   ", s.tipo, s.nombre, s.quien, s.map, s.x, s.y) end end)
  for _ = 1, 400 do CUADROS_JUEGO(0.1, 60) if not Ta.Alguna() then break end end
  for _, l in ipairs(largos) do print("LARGO", mapa, l) end
  largos = {}
end
local l = {}
for k, p in pairs(dentro) do l[#l + 1] = { k, p[1], p[2], p[3] } end
table.sort(l, function(a, b) return a[4] > b[4] end)
for _, x in ipairs(l) do print(string.format("DENTRO %-18s peor %6.1f ms x%-6d %7.1f ms", x[1], x[2], x[3], x[4])) end
PRUEBA_FIN()
