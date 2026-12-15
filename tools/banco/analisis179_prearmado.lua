-- banco: BANCO_FIEL=1
-- Análisis de la 1.7.9 (mejora 19): el prearmado de cada página (O.Prearmar), con el reloj de la máquina.
-- Dos sesiones de la 1.7.8 tuvieron 49-58 ms a los 21 s en «temporizador Alfa/Base/Pedazos.lua:108»: el trabajo
-- de la página que se arma de antemano, con un pedazo que no cedía. Aquí: cada página como «la última que viste»,
-- prearmada, y el cuadro más largo (ms de verdad) con la pila del pedazo que más tardó.
BANCO_PREARMAR = true
local reloj = PERFIL_RELOJ or os.clock
debugprofilestop = function() return reloj() * 1000 end
debugstack = function(ini) return debug.traceback("", (tonumber(ini) or 1) + 1) end
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
CUADROS_JUEGO(3, 60)
local O = Alfa.Options or Alfa.UI and Alfa.UI.Options
AlfaNucleo.PonerAjuste("bienvenida.modo", "completo")
local solo = os.getenv and os.getenv("BANCO_PAGINAS")
local claves = {}
for _, p in ipairs(O.Pages()) do
  if not solo or solo:find(p.key, 1, true) then claves[#claves + 1] = p.key end
end
-- (el hueco más largo entre dos respiros: el bloque que no cede, con la pila de donde acaba)
local B, N = AlfaBase, AlfaNucleo
local ultimo, hueco, pila = nil, 0, nil
local function envolver(f)
  return function(...)
    local t = reloj() * 1000
    if ultimo and t - ultimo > hueco then hueco, pila = t - ultimo, debug.traceback("", 2) end
    local r = f(...)
    ultimo = reloj() * 1000
    return r
  end
end
B.Respiro = envolver(B.Respiro)
N.Respiro = B.Respiro
B.OtroCuadro = envolver(B.OtroCuadro)
N.OtroCuadro = B.OtroCuadro
-- (primero el armazón de la ventana: la primera llamada solo arma eso)
O.Prearmar(1)
CUADROS_JUEGO(1, 60)
while O.ArmandoPagina() do CUADROS_JUEGO(1 / 60, 60) end
local res = {}
for _, k in ipairs(claves) do
  ultimo, hueco, pila = nil, 0, nil
  O.ultimaVista = k
  -- (sin la vista de antes: que se arme otra vez)
  local p
  for _, x in ipairs(O._paginas()) do if x.key == k then p = x end end
  if p then p.views = {} end
  local peor, cuadros = 0, 0
  local t0 = reloj()
  local r = O.Prearmar(1)
  if r ~= "espera" then print("PREARMAR " .. k .. " dio " .. tostring(r)) end
  peor = (reloj() - t0) * 1000
  while O.ArmandoPagina() and cuadros < 400 do
    local a = reloj()
    CUADROS_JUEGO(1 / 60, 60)
    local d = (reloj() - a) * 1000
    if d > peor then peor = d end
    cuadros = cuadros + 1
  end
  res[#res + 1] = { k, peor, cuadros }
  if peor > 12 then
    print(("HUECO %s: %.1f ms sin respiro; acaba en:"):format(k, hueco))
    for l in tostring(pila):gmatch("[^\n]+") do if l:find("Alfa") then print("   " .. l) end end
  end
end
table.sort(res, function(a, b) return a[2] > b[2] end)
for _, r in ipairs(res) do print(("PREARMADO %-14s peor cuadro %6.1f ms en %d cuadros"):format(r[1], r[2], r[3])) end
PRUEBA_FIN()
