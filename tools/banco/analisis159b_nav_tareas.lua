-- banco: BANCO_FIEL=1
-- Análisis (1.5.9b, navegación): quién se pasa en el trabajo de fondo (N.Tarea). Por cada pedazo (Abrir..Cerrar) los ms y su pila.
PRUEBA_AREA("1.5.9b tareas")
local format = string.format
JUGADOR_TOXIC()
local cam = CAMINANTE({ c = 0, wx = -3827.93, wy = -831.90, fps = 30, vel = 7 })
local peor, que = {}, "entrar"
local pila = {}
local function quien()
  local tb = debug.traceback("", 3)
  local l = {}
  for s in tb:gmatch("[^\n]+") do
    if not s:find("drive.lua") and not s:find("Reloj.lua") and not s:find("stack traceback") and not s:find("tail call") then
      local f = s:match("([%w_]+%.lua:%d+)")
      if f then l[#l + 1] = f end
    end
    if #l >= 5 then break end
  end
  return table.concat(l, " < ")
end
local function anota(ms, q)
  local k = que .. " | " .. q
  local p = peor[k]
  if not p then p = { 0, 0 } peor[k] = p end
  p[2] = p[2] + 1
  if ms > p[1] then p[1] = ms end
end
local function enganchar()
  local T = AlfaNucleo.Tarea
  local ab, ce = T.Abrir, T.Cerrar
  T.Abrir = function() local t = ab() pila[#pila + 1] = debugprofilestop() return t end
  T.Cerrar = function(t0)
    local t = table.remove(pila)
    if t0 then anota(debugprofilestop() - (t0 > 0 and t0 or t or 0), quien()) end
    return ce(t0)
  end
end
ENTRAR_FIEL()
enganchar()
do
  local cre = coroutine.resume
  coroutine.resume = cre
end
-- cargas de paquetes
local load = C_AddOns.LoadAddOn
C_AddOns.LoadAddOn = function(n, ...) local t = debugprofilestop() local a, b = load(n, ...) local ms = debugprofilestop() - t if ms > 2 then print(format("CARGA %-28s %.1f ms  (%s)", tostring(n), ms, que .. " | " .. quien())) end return a, b end
CUADROS_JUEGO(40, 30)
local function caso(nombre, fn, seg)
  que = nombre
  local ok, e = pcall(fn)
  if not ok then print("ERROR en " .. nombre .. ": " .. tostring(e):sub(1, 200)) end
  CUADROS_JUEGO(seg or 8, 30)
end
local N = AlfaNucleo
caso("inicio", function() SlashCmdList.ALFA("") end)
for _, p in ipairs({ "rutas", "oficios", "dia", "recoleccion", "comercio", "mazmorras", "manada" }) do caso("pagina " .. p, function() N.Abrir(p) end) end
caso("hacer todo", function()
  local H = AlfaRuta and AlfaRuta.Hacer
  print("Hacer:", H, type(H))
  if type(H) == "table" then for k, v in pairs(H) do io = io if type(v) == "function" then que = que end end end
end)
for _, c in ipairs({ "mapa", "enciclopedia", "conseguir", "mision", "companeros", "recoleccion llevame", "aldia", "datos", "ficha" }) do caso("/alfa " .. c, function() SlashCmdList.ALFA(c) end) end
caso("pelea y salir", function() FIRE_EVENT("PLAYER_REGEN_DISABLED") CUADROS_JUEGO(2, 30) FIRE_EVENT("PLAYER_REGEN_ENABLED") end)
caso("otro continente", function() PANTALLA_DE_CARGA(1, -3825.4, -4516.6) end, 15)
caso("de vuelta", function() PANTALLA_DE_CARGA(0, -8835, 490) end, 15)
caso("lejos", function() cam:Destino({ c = 1, wx = 6400, wy = 500, nombre = "lejos" }) end, 15)
caso("subir nivel", function() FIRE_EVENT("PLAYER_LEVEL_UP", 36) end)
local l = {}
for k, p in pairs(peor) do l[#l + 1] = { k, p[1], p[2] } end
table.sort(l, function(a, b) return a[2] > b[2] end)
for i = 1, math.min(45, #l) do print(format("TAREA %6.1f ms x%d  %s", l[i][2], l[i][3], l[i][1])) end
print("max", AlfaNucleo.Tarea.Medidas().max)
PRUEBA_FIN()
