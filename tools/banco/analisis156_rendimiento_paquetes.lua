-- Análisis 1.5.6 (rendimiento): lo que cuesta cada paquete a pedido al cargarse (en el cuadro en que
-- se pide: leer, compilar y correr) y la memoria que deja viva. Sin entrar al mundo: solo cargarlos.
local reloj = PERFIL_RELOJ or os.clock
local function vivos() collectgarbage("collect") collectgarbage("collect") return collectgarbage("count") end
print(string.format("MEMORIA viva con lo que carga al entrar (sin entrar al mundo): %.1f MB", vivos() / 1024))
local PAQUETES = { "Alfa_Guias_Horda_2", "Alfa_Viajes", "Alfa_Datos", "Alfa_Datos_Objetos", "Alfa_Senderos_Kalimdor",
  "Alfa_Senderos_Este", "Alfa_Senderos_Zephras", "Alfa_Recoleccion_Nodos", "Alfa_Mazmorras_Consejos", "Alfa_Ingles", "Alfa_Textos_deDE" }
local CA = C_AddOns
for _, n in ipairs(PAQUETES) do
  local antes = vivos()
  collectgarbage("stop")
  local m0, t0 = collectgarbage("count"), reloj()
  local ok, e = pcall(CA.LoadAddOn, n)
  local ms, kb = (reloj() - t0) * 1000, collectgarbage("count") - m0
  collectgarbage("restart")
  print(string.format("PAQUETE %-24s %6.1f ms  %7.0f KB asignados  %7.0f KB vivos  %s", n, ms, kb, vivos() - antes, ok and "" or tostring(e)))
end
print(string.format("MEMORIA viva con todos: %.1f MB", vivos() / 1024))
print("errors: " .. #ERRORS)
