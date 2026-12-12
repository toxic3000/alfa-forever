-- banco: BANCO_FIEL=1
-- Análisis (1.7.2): qué corre en los cuadros pesados después de un clic. ALFA_OFICIOS=186,197: las guías de esos oficios
-- (o ALFA_HACER=<trozo de Lua>). Por cada cuadro de más de ALFA_TOPE ms (10): las funciones donde estaba (muestras).
debugprofilestop = function() return PERFIL_RELOJ() * 1000 end
PRUEBA_AREA("1.7.2 cuadros pesados")
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
RELOJ_FIEL()
CUADROS_JUEGO(5, 60)
local ms = debugprofilestop
Ru = NS_OF("Alfa_Rutas")
AlfaDatos.Cargar() AlfaDatos.CargarObjetos()
CUADROS_JUEGO(2, 60)
local TOPE = tonumber(os.getenv("ALFA_TOPE") or "10")
local acciones = {}
if os.getenv("ALFA_HACER") then acciones[1] = { "hacer", assert(loadstring(os.getenv("ALFA_HACER"))) }
else
  for w in (os.getenv("ALFA_OFICIOS") or "186,197,333,129,171"):gmatch("%d+") do
    acciones[#acciones + 1] = { w, function() AlfaRuta.GuiaOficio(tonumber(w)) end }
  end
end
local pilas
local function anotar(co)
  local vistas, fila = {}, {}
  local n = 2
  while true do
    local i = debug.getinfo(n, "Sln")
    if not i then break end
    if i.what ~= "C" then
      local k = i.short_src:match("([^/\\]+)$") .. ":" .. (i.currentline or 0) .. " " .. (i.name or "?")
      fila[#fila + 1] = k
    end
    n = n + 1
    if n > 40 then break end
  end
  pilas[#pilas + 1] = fila
end
local crudo = coroutine.create
coroutine.create = function(f) local co = crudo(f) debug.sethook(co, anotar, "", 2000) return co end
debug.sethook(anotar, "", 2000)
for _, a in ipairs(acciones) do
  pilas = {}
  a[2]()
  for i = 1, 150 do
    pilas = {}
    local b = ms()
    CUADROS_JUEGO(1 / 60, 60)
    local d = ms() - b
    if d >= TOPE then
      local cuenta = {}
      for _, f in ipairs(pilas) do
        local ya = {}
        for _, k in ipairs(f) do
          local s = k:gsub(":%d+ ", " ")
          if not ya[s] then ya[s] = true cuenta[s] = (cuenta[s] or 0) + 1 end
        end
      end
      local l = {}
      for k, n in pairs(cuenta) do l[#l + 1] = { k, n } end
      table.sort(l, function(x, y) return x[2] > y[2] end)
      print(string.format("CUADRO %s el %d: %.1f ms, %d muestras", a[1], i, d, #pilas))
      for j = 1, math.min(26, #l) do print(string.format("   %3d%%  %s", l[j][2] * 100 / math.max(1, #pilas), l[j][1])) end
    end
  end
end
debug.sethook()
PRUEBA_FIN()
