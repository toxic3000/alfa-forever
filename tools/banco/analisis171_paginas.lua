-- banco: BANCO_FIEL=1
-- Análisis (1.7.1, L2): lo que tarda abrir cada página la primera vez y la segunda. Con la cuenta de verdad: BANCO_GUARDADAS=<copia>.
debugprofilestop = function() return PERFIL_RELOJ() * 1000 end
PRUEBA_AREA("1.7.1 páginas")
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
CUADROS_JUEGO(5, 60)
local ms = debugprofilestop
local O = Alfa.Options or Alfa.UI and Alfa.UI.Options
local claves = {}
for _, p in ipairs(O.pages or O.paginas or {}) do claves[#claves + 1] = p.key end
if #claves == 0 then
  for _, m in ipairs(AlfaNucleo.modulos or {}) do claves[#claves + 1] = m.id end
end
local out = {}
local function abrir(k)
  local a = ms()
  Alfa.Fire("SHOW_OPTIONS", k)
  local d = ms() - a
  local peor = 0
  for _ = 1, 120 do local b = ms() CUADROS_JUEGO(1 / 60, 60) peor = math.max(peor, ms() - b) end
  return d, peor
end
for _, k in ipairs(claves) do
  local d, p = abrir(k)
  out[#out + 1] = { d, p, k }
end
for _, x in ipairs(out) do x[4], x[5] = abrir(x[3]) end
table.sort(out, function(a, b) return math.max(a[1], a[2]) > math.max(b[1], b[2]) end)
for _, x in ipairs(out) do print(string.format("PAGINA %-16s abrir %6.1f ms, peor cuadro después %6.1f ms; otra vez %6.1f y %6.1f", x[3], x[1], x[2], x[4], x[5])) end
PRUEBA_FIN()
