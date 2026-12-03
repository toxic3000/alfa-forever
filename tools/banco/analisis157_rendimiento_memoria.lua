-- Análisis 1.5.7 (rendimiento): la memoria viva de Alfa, paso a paso, y lo que queda después de cerrar.
-- banco: BANCO_FIEL=1
--
-- Entrar, esperar, y abrir y CERRAR cada ventana grande: tras cada paso, la memoria viva (con dos
-- recolecciones completas) y los paquetes a pedido que se cargaron. Lo que sube y no baja al cerrar es
-- lo que Alfa guarda toda la sesión (datos, catálogos, piezas de interfaz).
local format = string.format
local function vivos() collectgarbage("collect") collectgarbage("collect") return collectgarbage("count") / 1024 end
local cargadosAntes = {}
local function nuevos()
  local l = {}
  for n in pairs(LOADED) do if not cargadosAntes[n] then l[#l + 1] = n cargadosAntes[n] = true end end
  table.sort(l)
  return table.concat(l, ", ")
end
for n in pairs(LOADED) do cargadosAntes[n] = true end
local antes = vivos()
print(format("PASO %-34s %6.1f MB", "al cargar (pantalla de carga)", antes))
local function paso(nombre, fn, seg)
  if fn then fn() end
  for _ = 1, (seg or 10) do RUN_TIMERS(1) TIEMPO_CORTO(0.2) end
  local m = vivos()
  local p = nuevos()
  print(format("PASO %-34s %6.1f MB  (%+.1f)%s", nombre, m, m - antes, p ~= "" and ("  paquetes: " .. p) or ""))
  antes = m
end
local function cerrarTodo()
  local o = Alfa and Alfa.UI and Alfa.UI.Options and Alfa.UI.Options.frame
  if o and o.Hide then o:Hide() end
  local N = AlfaNucleo
  if N and N.CerrarVentana then pcall(N.CerrarVentana) end
  for _, n in ipairs({ "AlfaEnciclopediaVentana", "AlfaMundoVentana", "AlfaBolsasVentana", "AlfaFichaVentana" }) do
    local w = rawget(_G, n)
    if w and w.Hide then w:Hide() end
  end
  if AlfaMundo and AlfaMundo.Cerrar then pcall(AlfaMundo.Cerrar) end
end
paso("entrar", function() PRUEBA_ENTRAR() local i = rawget(_G, "AlfaIntro") if i and i.Hide then i:Hide() end end, 20)
paso("60 s después", nil, 60)
paso("abrir Hoy", function() Alfa.Fire("SHOW_OPTIONS", "inicio") end)
paso("cerrar", cerrarTodo)
paso("abrir el mapa de Alfa", function() SlashCmdList.ALFA("mapa") end, 30)
paso("cerrar", cerrarTodo)
paso("abrir la Enciclopedia", function() SlashCmdList.ALFA("enciclopedia") end, 40)
paso("cerrar", cerrarTodo)
paso("abrir Bolsas", function() SlashCmdList.ALFA("bolsas") end)
paso("cerrar", cerrarTodo)
paso("abrir Manada", function() Alfa.Fire("SHOW_OPTIONS", "manada") end)
paso("cerrar", cerrarTodo)
paso("abrir Planes", function() Alfa.Fire("SHOW_OPTIONS", "planes") end)
paso("cerrar", cerrarTodo)
paso("5 min con todo cerrado", nil, 300)
-- por addon: lo que el juego diría (aquí, lo que guarda cada uno en sus tablas grandes)
local AD = rawget(_G, "AlfaDatos")
print(format("datos de Alfa listos: %s · índices armados en el juego: %s", tostring(AD and AD.Listo and AD.Listo()),
  tostring(AD and AD.IndicesArmados and AD.IndicesArmados())))
print("errors: " .. #ERRORS)
for i = 1, math.min(5, #ERRORS) do print("   " .. tostring(ERRORS[i]):sub(1, 300)) end
