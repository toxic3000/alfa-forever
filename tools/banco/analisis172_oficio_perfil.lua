-- banco: BANCO_FIEL=1
-- Análisis (1.7.2, 1): en qué se va abrir la guía de un oficio la primera vez (muestreo). ALFA_OFICIO = su línea.
debugprofilestop = function() return PERFIL_RELOJ() * 1000 end
PRUEBA_AREA("1.7.2 perfil de una guía de oficio")
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
CUADROS_JUEGO(5, 60)
local ms = debugprofilestop
local Ru = NS_OF("Alfa_Rutas")
local Of = Ru.OficiosGuia
AlfaDatos.Cargar() AlfaDatos.CargarObjetos()
CUADROS_JUEGO(2, 60)
local linea = tonumber(os.getenv("ALFA_OFICIO") or "185")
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
collectgarbage() collectgarbage("stop")
debug.sethook(gancho, "", 1000)
Of.Abrir(linea)
debug.sethook()
for _, par in ipairs({ { "DENTRO", dentro, 40 }, { "SOLO", solo, 14 } }) do
  local l = {}
  for k, v in pairs(par[2]) do l[#l + 1] = { k, v } end
  table.sort(l, function(x, y) return x[2] > y[2] end)
  for i = 1, math.min(par[3], #l) do print(string.format("%s %5.1f %%  %s", par[1], l[i][2] * 100 / math.max(1, total), l[i][1])) end
end
PRUEBA_FIN()
