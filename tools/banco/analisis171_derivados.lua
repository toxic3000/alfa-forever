-- banco: BANCO_FIEL=1
-- Análisis (1.7.1, L1): lo que cuesta cada índice que AlfaDatos arma la primera vez que alguien lo pide, y quién lo pide.
PRUEBA_AREA("1.7.1 derivados")
dofile("tools/banco/ruta170.lua")
local T = R170
debugprofilestop = function() return PERFIL_RELOJ() * 1000 end
local N = T.Entrar()
RELOJ_FIEL()
local AD, ms = AlfaDatos, debugprofilestop
local function vale(nombre, fn)
  AD.OlvidarDerivados()
  local a = ms()
  local ok, e = pcall(fn)
  print(string.format("%-22s %7.1f ms %s", nombre, ms() - a, ok and "" or tostring(e)))
end
collectgarbage("stop")
for k, fn in pairs({ Mazmorras = function() AD.Mazmorra(36) end, Bestias = function() AD.Bestias(1417) end, Desollables = function() if AD.Desollables then AD.Desollables(1417) end end,
  Rep = function() if AD.Reputaciones then AD.Reputaciones() end end, Fiestas = function() AD.Fiestas() end, Instructores = function() AD.Instructores(0, 1) end,
  Armas = function() AD.MaestrosArmas() end, Bolsas = function() AD.Bolsas() end }) do vale(k, fn) end
-- quién tarda dentro de «Tu ruta: todo» con todo olvidado
local Ta, H = T.Ru.Tareas, AlfaRuta.Hacer
local hecho = {}
for k, f in pairs(AD) do
  if type(f) == "function" and k ~= "OlvidarDerivados" then
    AD[k] = function(...)
      local a = ms()
      local function fin(...)
        local d = ms() - a
        if d > 5 then
          local donde = {}
          for s in debug.traceback("", 2):gmatch("([%w_]+%.lua:%d+)") do donde[#donde + 1] = s end
          print(string.format("AD.%-20s %7.1f ms  %s  <- %s", k, d, tostring(Ta.Actual()), table.concat(donde, " < ", 1, math.min(7, #donde))))
        end
        return ...
      end
      return fin(f(...))
    end
  end
end
AD.OlvidarDerivados()
T.Poner(T.REGISTRO) T.Ir(1417, 0.506, 0.450) T.Diario()
CUADROS_JUEGO(3, 60)
for _, k in ipairs({ "entregar", "cerca", "oro", "mandados" }) do H.Elegir(k, true) end
CUADROS_JUEGO(2, 60)
print("EMPEZAR")
H.Empezar()
for _ = 1, 20 do CUADROS_JUEGO(0.5, 60) if not Ta.Alguna() then break end end
print("MAX " .. N.Tarea.Medidas().max)
PRUEBA_FIN()
