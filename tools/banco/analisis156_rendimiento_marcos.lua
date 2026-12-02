-- Análisis 1.5.6 (rendimiento): cuántos marcos, texturas y textos arma Alfa (en el juego nunca se
-- borran: un marco creado vive hasta el /reload). Al entrar, al abrir cada página la primera vez y
-- al rehacer una página 10 veces (¿reusa sus piezas o arma nuevas?).
-- banco: BANCO_FIEL=1
if WorldMapFrame and WorldMapFrame.Hide then WorldMapFrame:Hide() end
local function contar()
  local n, porTipo = 0, {}
  for _, f in ipairs(ALL_FRAMES()) do
    n = n + 1
    local k = rawget(f, "_kind") or "?"
    porTipo[k] = (porTipo[k] or 0) + 1
  end
  return n, porTipo
end
local n0 = contar()
print("MARCOS del banco y de los archivos al cargar: " .. n0)
PRUEBA_ENTRAR()
for _ = 1, 10 do RUN_TIMERS(5) TIEMPO_CORTO(0.3) end
local n1, t1 = contar()
print(string.format("MARCOS tras entrar: %d (Frame %d, Texture %d, FontString %d, Button %d)", n1, t1.Frame or 0, t1.Texture or 0, t1.FontString or 0, t1.Button or 0))
local N = AlfaNucleo
local antes = n1
local filas = {}
for _, spec in ipairs(N.modulos or {}) do
  Alfa.Fire("SHOW_OPTIONS", spec.id)
  RUN_TIMERS(3)
  local n = contar()
  filas[#filas + 1] = { spec.id, n - antes }
  antes = n
end
table.sort(filas, function(a, b) return a[2] > b[2] end)
local suma = 0
for _, f in ipairs(filas) do suma = suma + f[2] end
print(string.format("MARCOS nuevos al ver cada página la primera vez: %d en total", suma))
for i = 1, math.min(10, #filas) do print(string.format("   %-14s %6d", filas[i][1], filas[i][2])) end
-- Rehacer la página (lo que pasa cuando algo cambia con la página a la vista)
local MODULO = { manada = "Alfa_Manada", inicio = "Alfa_Inicio", bolsas = "Alfa_Bolsas", comercio = "Alfa_Comercio", rutas = "Alfa_Rutas" }
for _, id in ipairs({ "manada", "inicio", "bolsas", "comercio", "rutas" }) do
  Alfa.Fire("SHOW_OPTIONS", id)
  RUN_TIMERS(3)
  local P = NS_OF(MODULO[id])
  local v = P and P.Pagina and P.Pagina.view
  local a = contar()
  for _ = 1, 10 do if v then N.RehacerPagina(v) end RUN_TIMERS(2) end
  print(string.format("REHACER %-10s 10 veces: %d marcos nuevos%s", id, contar() - a, v and "" or " (sin vista: no se probó)"))
end
-- Abrir y cerrar las ventanas grandes 5 veces
for _, c in ipairs({ "mapa", "enciclopedia", "bolsas", "ficha" }) do
  SlashCmdList.ALFA(c) RUN_TIMERS(3) SlashCmdList.ALFA(c) RUN_TIMERS(3)
  local a = contar()
  for _ = 1, 5 do SlashCmdList.ALFA(c) RUN_TIMERS(3) TIEMPO_CORTO(0.3) SlashCmdList.ALFA(c) RUN_TIMERS(3) end
  print(string.format("ABRIR/CERRAR %-12s 5 veces más: %d marcos nuevos", c, contar() - a))
end
print("errors: " .. #ERRORS)
