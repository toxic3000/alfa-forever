-- Medir una pintada del rastreador (1.5.0, carga contra la 1.4.6): cuánta memoria asigna cada
-- función de Rutas y de AlfaGuia durante Rs.Pintar() (con lo de adentro incluido).
--   BANCO_FIEL=1 python -I tools/escena.py medir_rastreador.lua
BANCO_ELEGIR_GUIA = false
PRUEBA_ENTRAR()
for _ = 1, 40 do RUN_TIMERS(5) TIEMPO_CORTO(0.3) end
local Ru = NS_OF("Alfa_Rutas")
local Rs = Ru.Rastreador
local KB, VECES = {}, {}
local envueltas = {}
local function envolver(t, nombre)
  for k, f in pairs(t) do
    if type(f) == "function" and not envueltas[f] then
      local clave = nombre .. "." .. tostring(k)
      local w = function(...)
        local m0 = collectgarbage("count")
        local r = { f(...) }
        KB[clave] = (KB[clave] or 0) + (collectgarbage("count") - m0)
        VECES[clave] = (VECES[clave] or 0) + 1
        return unpack(r)
      end
      envueltas[w] = true
      t[k] = w
    end
  end
end
for k, t in pairs(Ru) do
  if type(t) == "table" and k ~= "Rastreador" and k ~= "L" and k ~= "N" and k ~= "K" and k ~= "EN" then envolver(t, "M." .. k) end
end
envolver(AlfaGuia, "G")
envolver(AlfaGuia._p, "P")
envolver(Rs, "Rs")
if AlfaDatos then envolver(AlfaDatos, "AD") end
if AlfaNucleo.Viaje then envolver(AlfaNucleo.Viaje, "V") end
collectgarbage("collect")
collectgarbage("stop")
local m0 = collectgarbage("count")
if os.getenv("MEDIR_FRIO") == "1" then
  -- en frío: abrir la guía sugerida (su paquete y los datos de Alfa) y dejar que todo se calme
  AlfaGuia.ElegirPorTi()
  for _ = 1, 40 do RUN_TIMERS(5) TIEMPO_CORTO(0.3) end
else
  AlfaGuia._p.vistas = {}
  Rs.Pintar()
end
local total = collectgarbage("count") - m0
collectgarbage("restart")
print(string.format("PINTAR %.0f KB (Alfa_Datos listo: %s)", total, tostring(AlfaDatos and AlfaDatos.Listo())))
local l = {}
for k, v in pairs(KB) do l[#l + 1] = { k, v } end
table.sort(l, function(a, b) return a[2] > b[2] end)
for i = 1, math.min(30, #l) do print(string.format("KB %8.0f x%-5d %s", l[i][2], VECES[l[i][1]], l[i][1])) end
print("errors: " .. #ERRORS)
