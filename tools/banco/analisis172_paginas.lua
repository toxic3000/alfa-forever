-- banco: BANCO_FIEL=1
-- Análisis (1.7.2, 4): en qué se va la primera vez de cada página: sus funciones, la página misma y los marcos que hace.
-- ALFA_PAGINA=<clave>: una muestra por dentro de esa. ALFA_PARTES=1: como con un clic (por partes), el cuadro más largo.
debugstack = function(ini) return debug.traceback("", (tonumber(ini) or 1) + 1) end
debugprofilestop = function() return PERFIL_RELOJ() * 1000 end
PRUEBA_AREA("1.7.2 páginas")
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
CUADROS_JUEGO(5, 60)
local ms = debugprofilestop
local O = Alfa.Options or Alfa.UI and Alfa.UI.Options
Alfa.Fire("SHOW_OPTIONS", "rutas")
CUADROS_JUEGO(1, 60)
local marcos, texturas, textos = 0, 0, 0
local cf = CreateFrame
CreateFrame = function(...) marcos = marcos + 1 return cf(...) end
local quiero = os.getenv("ALFA_PAGINA")
for _, p in ipairs(O.pages or O.Pages()) do
  if not quiero or quiero == p.key then
  marcos = 0
  collectgarbage() collectgarbage()
  local k0 = collectgarbage("count")
  collectgarbage("stop")
  local dentro, total = {}, 0
  if quiero then
    debug.sethook(function()
      total = total + 1
      local visto = {}
      for nivel = 2, 80 do
        local i = debug.getinfo(nivel, "S")
        if not i then break end
        if i.what ~= "C" then
          local k = (i.short_src:match("([%w_]+[/\\][%w_]+%.lua)") or i.short_src) .. ":" .. tostring(i.linedefined)
          if not visto[k] then visto[k] = true dentro[k] = (dentro[k] or 0) + 1 end
        end
      end
    end, "", 1000)
  end
  local a = ms()
  local d, cuadros = 0, 1
  if os.getenv("ALFA_PARTES") and O.ArmandoPagina then
    O.Select(p.key, nil, true)
    d = ms() - a
    while O.ArmandoPagina() do
      local b = ms()
      CUADROS_JUEGO(1 / 60, 60)
      d, cuadros = math.max(d, ms() - b), cuadros + 1
    end
  else
    Alfa.Fire("SHOW_OPTIONS", p.key)
    d = ms() - a
  end
  if quiero then
    debug.sethook()
    local l = {}
    for k, v in pairs(dentro) do l[#l + 1] = { k, v } end
    table.sort(l, function(x, y) return x[2] > y[2] end)
    for i = 1, math.min(60, #l) do print(string.format("MUESTRA %5.1f %%  %s", l[i][2] * 100 / math.max(1, total), l[i][1])) end
  end
  local kb = collectgarbage("count") - k0
  collectgarbage("restart")
  CUADROS_JUEGO(0.5, 60)
  local v = O.view
  local filas = 0
  for _ in pairs(v and v.cache or {}) do filas = filas + 1 end
  local tab = O.PestanaActual and select(2, O.PestanaActual())
  print(string.format("PAGINA %-14s %5.1f ms en %d  %-9s filas %3d  marcos %4d  %5.0f KB  alto %5.0f  pestaña «%s»", p.key, d, cuadros, (p.custom and tab == "") and "propia" or "ajustes", filas, marcos, kb, v and v:GetHeight() or 0, tostring(tab)))
  end
end
PRUEBA_FIN()
