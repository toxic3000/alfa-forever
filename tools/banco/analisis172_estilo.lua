-- banco: BANCO_FIEL=1
-- Análisis (1.7.2, 2): lo que tarda cambiar de estilo con la ventana de Alfa abierta, por partes, y el peor cuadro.
debugprofilestop = function() return PERFIL_RELOJ() * 1000 end
PRUEBA_AREA("1.7.2 estilo")
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
RELOJ_FIEL()
CUADROS_JUEGO(8, 60)
local ms = debugprofilestop
local N = AlfaNucleo
local K = N.Kit
-- ALFA_TODAS=1: después de haber abierto todas las páginas (una sesión larga).
if os.getenv("ALFA_TODAS") then
  for _, p in ipairs(N.Ventana.pages or {}) do local id = type(p) == "table" and p.id or p Alfa.Fire("SHOW_OPTIONS", id) CUADROS_JUEGO(0.5, 60) end
  for _, id in ipairs({ "inicio", "dia", "rutas", "planes", "enciclopedia", "mundo", "mazmorras", "bolsas", "comercio", "oficios", "recoleccion", "pesca", "manada", "lya", "comodidades", "combate", "curacion", "talentos", "questing" }) do Alfa.Fire("SHOW_OPTIONS", id) CUADROS_JUEGO(0.5, 60) end
end
Alfa.Fire("SHOW_OPTIONS", "inicio") CUADROS_JUEGO(1, 60)
Alfa.Fire("SHOW_OPTIONS", "bienvenida") CUADROS_JUEGO(1, 60)
local n = 0 for _ in pairs(K.Pintores and K.Pintores() or {}) do n = n + 1 end
print("pintores", n, "dormidos", K.Dormidos(), "alRepintar", #K.alRepintar)
local partes = {}
if os.getenv("ALFA_PARTES") then
  for i, fn in ipairs(K.alRepintar) do
    local inf = debug.getinfo(fn, "S")
    local donde = inf.short_src:match("([^/\\]+)$") .. ":" .. inf.linedefined
    K.alRepintar[i] = function(...)
      local a = ms() fn(...) local d = ms() - a
      partes[donde] = (partes[donde] or 0) + d
    end
  end
  local pint = K.Repintar
end
local function cambiar(id)
  partes = {}
  collectgarbage()
  local a = ms()
  K.SetEstilo(id)
  local clic = ms() - a
  local peor, cual, suma = 0, 0, 0
  for i = 1, 90 do
    local b = ms()
    CUADROS_JUEGO(1 / 60, 60)
    local d = ms() - b
    suma = suma + d
    if d > peor then peor, cual = d, i end
  end
  print(string.format("ESTILO %-9s clic %6.1f ms, peor cuadro %6.1f (el %d), suma %6.1f", id, clic, peor, cual, suma))
  local l = {}
  for k, v in pairs(partes) do if v >= 1 then l[#l + 1] = { k, v } end end
  table.sort(l, function(x, y) return x[2] > y[2] end)
  for i = 1, math.min(12, #l) do print(string.format("     %6.1f  %s", l[i][2], l[i][1])) end
end
for _, id in ipairs({ "cristal", "nocturno", "clasico", "alfa", "fogata", "alfa" }) do cambiar(id) end
PRUEBA_FIN()
