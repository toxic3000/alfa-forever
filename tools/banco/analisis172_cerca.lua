-- banco: BANCO_FIEL=1
-- Análisis (1.7.2, 3): en qué se va armar la ruta con «Misiones cerca» la primera vez (muestreo dentro de las tareas).
-- ALFA_CLAVES="entregar,cerca,mandados"; ALFA_VENTANA=1: con las cuentas ya vistas, como con la ventana abierta.
debugprofilestop = function() return PERFIL_RELOJ() * 1000 end
PRUEBA_AREA("1.7.2 ruta con misiones cerca")
dofile("tools/banco/ruta170.lua")
local T = R170
local N = T.Entrar()
RELOJ_FIEL()
local ms = debugprofilestop
local Ru = T.Ru
local Ta, H = Ru.Tareas, AlfaRuta.Hacer
local function quieto() for _ = 1, 60 do CUADROS_JUEGO(0.5, 60) if not Ta.Alguna() then CUADROS_JUEGO(1, 60) if not Ta.Alguna() then return end end end end
H.Terminar(true)
T.Poner(T.REGISTRO) T.Ir(1417, 0.506, 0.450) T.Diario()
for _, k in ipairs({ "entregar", "cerca", "oro", "mandados" }) do H.Elegir(k, false) end
quieto()
for k in (os.getenv("ALFA_CLAVES") or "entregar,cerca"):gmatch("%a+") do H.Elegir(k, true) end
if os.getenv("ALFA_VENTANA") then for _ = 1, 8 do H.Resumen() CUADROS_JUEGO(0.5, 60) end quieto() end
local dentro, solo, total = {}, {}, 0
local function gancho()
  total = total + 1
  local visto = {}
  for nivel = 2, 60 do
    local i = debug.getinfo(nivel, "Sl")
    if not i then break end
    if i.what ~= "C" then
      local k = (i.short_src:match("([%w_]+[/\\][%w_]+%.lua)") or i.short_src) .. ":" .. tostring(i.linedefined)
      if nivel == 2 then solo[k] = (solo[k] or 0) + 1 end
      if not visto[k] then visto[k] = true dentro[k] = (dentro[k] or 0) + 1 end
    end
  end
end
local con = os.getenv("ALFA_PERFIL")
local crear = coroutine.create
if con then
  coroutine.create = function(fn) local c = crear(fn) debug.sethook(c, gancho, "", 1000) return c end
end
collectgarbage() collectgarbage("stop")
local abre, cuadros, cpu = false, 0, 0
local abrir = Ru.Guias.Abrir
Ru.Guias.Abrir = function(...) abre = true return abrir(...) end
local resumir = coroutine.resume
H.Empezar()
while not abre and cuadros < 1200 do
  N.Tarea.Reiniciar()
  CUADROS_JUEGO(1 / 60, 60)
  cuadros = cuadros + 1
  cpu = cpu + N.Tarea.Medidas().ms
end
print(string.format("RUTA: %d cuadros (%.2f s a 60), %.0f ms de fondo, %.1f ms por cuadro", cuadros, cuadros / 60, cpu, cpu / cuadros))
if con then
  for _, par in ipairs({ { "DENTRO", dentro, 50 }, { "SOLO", solo, 16 } }) do
    local l = {}
    for k, v in pairs(par[2]) do l[#l + 1] = { k, v } end
    table.sort(l, function(x, y) return x[2] > y[2] end)
    for i = 1, math.min(par[3], #l) do print(string.format("%s %5.1f %%  %s", par[1], l[i][2] * 100 / math.max(1, total), l[i][1])) end
  end
end
PRUEBA_FIN()
